"""Paints the flat patterns: papers, plaids, quilt, tiles. Needs numpy and Pillow. build_surfaces.py makes the materials with depth.

Run: python art_source/build_textures.py
Colour maps are mostly greyscale so the game can tint them; patterns with two colours are painted.
"""
import math
import os
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(ROOT, "assets", "textures")
N = 512


def fbm(seed, octaves=5, base=4, sx=1.0, sy=1.0, fall=0.5):
    """Tiling noise in 0..1, by summing smooth random lattices."""
    rng = np.random.default_rng(seed)
    out, amp, tot = np.zeros((N, N)), 1.0, 0.0
    for o in range(octaves):
        cx, cy = max(1, int(base * sx * 2 ** o)), max(1, int(base * sy * 2 ** o))
        if max(cx, cy) > N // 2:
            break
        g = rng.random((cy, cx))
        x, y = np.arange(N) / N * cx, np.arange(N) / N * cy
        xi, yi = x.astype(int), y.astype(int)
        fx, fy = x - xi, y - yi
        fx, fy = fx * fx * (3 - 2 * fx), (fy * fy * (3 - 2 * fy))[:, None]
        a = g[yi % cy][:, xi % cx] * (1 - fx) + g[yi % cy][:, (xi + 1) % cx] * fx
        b = g[(yi + 1) % cy][:, xi % cx] * (1 - fx) + g[(yi + 1) % cy][:, (xi + 1) % cx] * fx
        out += (a * (1 - fy) + b * fy) * amp
        tot += amp
        amp *= fall
    return out / tot


def save(name, img):
    os.makedirs(TEX, exist_ok=True)
    if img.ndim == 2:
        img = np.repeat(img[..., None], 3, axis=2)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(os.path.join(TEX, name + ".png"))


def normal(name, h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    save(name + "_n", n * 0.5 + 0.5)


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def knit():
    """Rows of V stitches, like a chunky jumper."""
    cols, rows = 16, 20
    y, x = np.mgrid[0:N, 0:N] / N
    u = (x * cols) % 1 - 0.5
    v = y * rows + np.abs(u) * 1.5
    vv = v % 1 - 0.5
    d = np.sqrt((np.abs(np.abs(u) - 0.25) / 0.27) ** 2 + (vv / 0.55) ** 2)
    h = np.clip(1 - d ** 2, 0, 1) ** 0.6
    h = h * 0.9 + 0.1 * fbm(3, 5, 16)
    save("knit", 0.6 + 0.4 * h)
    normal("knit", h, 3.0)


def stripe():
    """Soft flannel with wide pyjama stripes."""
    h = 0.5 * fbm(8, 5, 12) + 0.5 * fbm(9, 3, 90)
    y = np.arange(N) / N * 4 % 1
    k = np.clip((np.abs(y - 0.5) - 0.25) * 30 + 0.5, 0, 1)[:, None]
    save("stripe", (0.88 + 0.12 * h) * (0.66 + 0.34 * k))
    normal("stripe", h, 1.6)


def hazard():
    """The kids' craft tape: mustard and cream, cut by hand. Only the traps wear it."""
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    wob = (fbm(21, 3, 3)[:n, :n] - .5) * .05
    k = ((x + y) / n * 2 + wob) % 1.0
    e = np.clip(np.minimum(np.abs(k - .5), np.minimum(k, 1 - k)) * n / 2 / 1.5, 0, 1)[..., None]
    w = np.where((k < .5)[..., None], rgb("e0a02c"), rgb("fbf1da"))
    w = w * (.9 + .16 * fbm(9, 5, 24)[:n, :n, None])
    save("hazard", w * (.86 + .14 * e))


def crinkle(name, bg, draw, seed):
    """Wrapping paper: a printed pattern, creased where it was folded round something awkward."""
    k = 2
    im = Image.new("RGB", (N * k, N * k), tuple(int(c * 255) for c in rgb(bg)))
    d = ImageDraw.Draw(im)
    for ox in (-1, 0, 1):
        for oy in (-1, 0, 1):
            draw(d, ox * N * k, oy * N * k, k)
    img = np.asarray(im.resize((N, N), Image.LANCZOS)) / 255.0
    a = fbm(seed, 4, 5)
    folds = np.abs(a - .5) * 2
    folds = np.clip(folds * 3.2, 0, 1) ** .7 * .7 + .3 * fbm(seed + 1, 4, 14)
    save(name, img * (.84 + .18 * folds)[..., None])
    normal(name, folds, 2.6)


def wrap_red():
    def f(d, x, y, k):
        for i in range(4):
            for j in range(4):
                cx, cy = x + (i + .5 * (j % 2)) * 128 * k + 40 * k, y + j * 128 * k + 60 * k
                r = 30 * k if (i + j) % 2 else 17 * k
                star(d, cx, cy, r, (246, 227, 184))
    crinkle("wrap_red", "a62b36", f, 31)


def wrap_green():
    def f(d, x, y, k):
        for i in range(4):
            for j in range(4):
                cx, cy = x + (i + .5 * (j % 2)) * 128 * k + 30 * k, y + j * 128 * k + 64 * k
                for q in range(3):  # little fir trees
                    w, t = (16 + q * 8) * k, cy + (q * 15 - 32) * k
                    d.polygon([(cx, t), (cx - w, t + 24 * k), (cx + w, t + 24 * k)], fill=(232, 199, 120))
                d.rectangle([cx - 4 * k, cy + 20 * k, cx + 4 * k, cy + 30 * k], fill=(232, 199, 120))
    crinkle("wrap_green", "2c5a43", f, 37)


def wrap_blue():
    def f(d, x, y, k):
        for i in range(8):
            c = (163, 48, 58) if i % 2 else (52, 84, 128)
            d.rectangle([x + i * 64 * k + 10 * k, y, x + i * 64 * k + (30 if i % 2 else 22) * k, y + N * k], fill=c)
    crinkle("wrap_blue", "f0e2c2", f, 41)


def felt():
    h = 0.5 * fbm(5, 6, 8) + 0.5 * fbm(6, 4, 48)
    save("felt", 0.86 + 0.14 * h)
    normal("felt", h, 3.2)


def fur():
    h = 0.35 * fbm(8, 3, 6) + 0.65 * fbm(9, 3, 40, 1.0, 0.45)
    save("fur", 0.78 + 0.26 * h)
    normal("fur", h, 5.0)


def wood():
    """Planks, running along U."""
    rng = np.random.default_rng(2)
    out, h, row = np.zeros((N, N)), np.ones((N, N)), N // 8
    grain = fbm(11, 5, 3, 1, 14)
    fine = fbm(12, 3, 6, 1, 26)
    for i in range(8):
        s = slice(i * row, (i + 1) * row)
        g = np.roll(grain, rng.integers(N), 1)[s] * 0.6 + np.roll(fine, rng.integers(N), 1)[s] * 0.4
        tone = rng.uniform(0.78, 1.0)
        out[s] = tone * (0.72 + 0.38 * g)
        h[s] = 0.7 + 0.3 * g
        cut = rng.integers(N)
        for k in range(2):
            c = (cut + k * N // 2) % N
            out[s, c:c + 2] *= 0.45
            h[s, c:c + 2] = 0
        out[i * row:i * row + 2] *= 0.45
        h[i * row:i * row + 3] = 0
    save("wood", out)
    normal("wood", h, 1.8)


def snow():
    h = 0.75 * fbm(21, 4, 3) + 0.25 * fbm(22, 3, 40)
    rng = np.random.default_rng(4)
    s = 0.93 + 0.07 * h
    img = np.dstack([s * 0.965, s * 0.985, s])
    pts = rng.integers(0, N, (260, 2))
    img[pts[:, 0], pts[:, 1]] = 1.0
    save("snow", img)
    normal("snow", h, 4.0)


def brick():
    rng = np.random.default_rng(5)
    img, h = np.zeros((N, N)), np.zeros((N, N))
    rows, cols = 10, 5
    n = fbm(31, 5, 12)
    for r in range(rows):
        for c in range(cols):
            x0 = int((c + 0.5 * (r % 2)) * N / cols) + 5
            y0 = int(r * N / rows) + 5
            w, t = int(N / cols) - 9, int(N / rows) - 9
            xs = np.arange(x0, x0 + w) % N
            ys = np.arange(y0, y0 + t) % N
            tone = rng.uniform(0.68, 1.0)
            ex = np.minimum(1, np.minimum(np.arange(w), np.arange(w)[::-1]) / 8)
            ey = np.minimum(1, np.minimum(np.arange(t), np.arange(t)[::-1]) / 8)
            e = np.minimum(ex[None], ey[:, None])
            img[np.ix_(ys, xs)] = tone * (0.75 + 0.25 * n[np.ix_(ys, xs)])
            h[np.ix_(ys, xs)] = np.sqrt(e) * 0.8 + 0.2 * n[np.ix_(ys, xs)]
    img = np.where(img == 0, 0.42, img)
    save("brick", img)
    normal("brick", h, 2.6)


def shingle():
    """Rounded roof tiles."""
    rows, cols = 10, 10
    y, x = np.mgrid[0:N, 0:N] / N
    r = np.floor(y * rows)
    u = (x * cols + 0.5 * (r % 2)) % 1 - 0.5
    v = (y * rows) % 1
    edge = 0.62 + 0.36 * np.sqrt(np.clip(1 - (u / 0.5) ** 2, 0, 1))
    inside = v < edge
    ids = (np.floor(x * cols + 0.5 * (r % 2)) % cols * 7 + r * 13) % 11 / 11
    h = np.where(inside, 0.35 + 0.65 * v / edge, 0.1)
    h *= np.where(np.abs(u) > 0.47, 0.6, 1)
    save("shingle", np.where(inside, 0.72 + 0.28 * ids, 0.4) * (0.9 + 0.1 * fbm(41, 4, 10)))
    normal("shingle", h, 3.0)


def siding():
    v = (np.mgrid[0:N, 0:N][0] / N * 8) % 1
    n = fbm(51, 4, 3, 1, 12)
    save("siding", (0.88 + 0.12 * n) * np.where(v > 0.94, 0.55, 1.0) * (0.92 + 0.08 * v))
    normal("siding", v + n * 0.12, 1.6)


def tiles():
    y, x = np.mgrid[0:N, 0:N] / N * 8
    d = np.minimum(np.minimum(x % 1, 1 - x % 1), np.minimum(y % 1, 1 - y % 1))
    chk = ((np.floor(x) + np.floor(y)) % 2)[..., None]
    base = chk * rgb("f6efe0") + (1 - chk) * rgb("d8604f")
    save("tiles", base * np.where(d < 0.035, 0.72, 1.0)[..., None] * (0.95 + 0.05 * fbm(61, 4, 6))[..., None])
    normal("tiles", np.clip(d / 0.08, 0, 1), 2.4)


def plaid(name, base, a, b):
    y, x = np.mgrid[0:N, 0:N] / N * 4
    img = np.ones((N, N, 3)) * rgb(base)
    for lo, hi, col, k in ((0.1, 0.45, a, 0.5), (0.62, 0.68, b, 0.75), (0.8, 0.86, b, 0.75)):
        for ax in (x % 1, y % 1):
            m = ((ax > lo) & (ax < hi))[..., None] * k
            img = img * (1 - m) + rgb(col) * m
    weave = 0.94 + 0.06 * (((np.mgrid[0:N, 0:N][0] + np.mgrid[0:N, 0:N][1]) // 3) % 2)
    save(name, img * weave[..., None])


def wallpaper(name, bg, fg, fg2, motif):
    """Painted at 4x and shrunk, so small motifs stay smooth."""
    S = N * 2
    im = Image.new("RGB", (S, S), "#" + bg)
    d = ImageDraw.Draw(im)
    f, f2 = "#" + fg, "#" + fg2
    if motif == "stripe":
        for i in range(8):
            x = i * S // 8
            d.rectangle([x, 0, x + S // 16, S], fill=f)
            d.rectangle([x + S // 16 + 14, 0, x + S // 16 + 20, S], fill=f2)
        cells = 4
    else:
        cells = 5
    for r in range(cells * 2):
        for c in range(cells):
            x = (c + 0.5 * (r % 2) + (0.375 if motif == "stripe" else 0.25)) * S / cells
            y = (r + 0.5) * S / (cells * 2)
            for ox in (-S, 0, S):
                X = x + ox
                if motif == "tree":
                    if (r + c) % 2:
                        for k, w in enumerate((18, 26, 34)):
                            d.polygon([(X, y - 38 + k * 18), (X - w, y - 8 + k * 18), (X + w, y - 8 + k * 18)], fill=f)
                    else:
                        star(d, X, y, 15, f2)
                elif motif == "star":
                    star(d, X, y, 26 if (r + c) % 2 else 12, f if (r + c) % 2 else f2)
                elif motif == "flower":
                    for k in range(5):
                        a = k * math.tau / 5
                        d.ellipse([X + 14 * math.cos(a) - 12, y + 14 * math.sin(a) - 12, X + 14 * math.cos(a) + 12, y + 14 * math.sin(a) + 12], fill=f)
                    d.ellipse([X - 8, y - 8, X + 8, y + 8], fill=f2)
                elif motif == "stripe" and r % 2 == 0:
                    d.ellipse([X - 11, y - 11, X + 11, y + 11], fill=f2)
                elif motif == "duck":
                    d.ellipse([X - 24, y - 6, X + 18, y + 24], fill=f)
                    d.ellipse([X + 2, y - 26, X + 28, y], fill=f)
                    d.polygon([(X + 26, y - 16), (X + 42, y - 10), (X + 26, y - 6)], fill=f2)
    img = np.asarray(im.resize((N, N), Image.LANCZOS)) / 255.0
    save(name, img * (0.96 + 0.04 * fbm(71, 4, 20))[..., None])


def star(d, x, y, r, fill):
    d.polygon([(x + (r if i % 2 == 0 else r * 0.45) * math.sin(i * math.pi / 5), y - (r if i % 2 == 0 else r * 0.45) * math.cos(i * math.pi / 5)) for i in range(10)], fill=fill)


def quilt():
    rng = np.random.default_rng(9)
    cols = ["c8433c", "2f6f5e", "f0c36a", "f3e7d0", "5f86b3", "d98452"]
    img, h = np.zeros((N, N, 3)), np.zeros((N, N))
    k = 4
    s = N // k
    yy, xx = np.mgrid[0:s, 0:s] / s
    prev = None
    for r in range(k):
        for c in range(k):
            a, b = rng.choice(len(cols), 2, replace=False)
            m = [(xx + yy) % 0.5 < 0.25, np.hypot((xx * 4) % 1 - .5, (yy * 4) % 1 - .5) < 0.25, (xx * 6) % 1 < .5, xx > yy][rng.integers(4)][..., None]
            sl = (slice(r * s, r * s + s), slice(c * s, c * s + s))
            img[sl] = m * rgb(cols[a]) + (1 - m) * rgb(cols[b])
            e = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy))
            h[sl] = np.clip(e / 0.16, 0, 1) ** 0.5
            stitch = (np.abs(e - 0.07) < 0.012) & (((xx + yy) * 18) % 1 < 0.6)
            img[sl][stitch] = rgb("fff6e2")
    save("quilt", img)
    normal("quilt", h, 5.0)


def candy():
    y, x = np.mgrid[0:N, 0:N] / N
    v = (x * 2 + y * 2) % 1
    m = (np.clip(np.minimum(v, 1 - v) * 40 - 10, 0, 1))[..., None]
    save("candy", m * rgb("d8262f") + (1 - m) * rgb("fbf4ea"))


def paper():
    n = fbm(81, 5, 6) * 0.5 + fbm(82, 3, 60) * 0.5
    img = (0.93 + 0.07 * n)[..., None] * rgb("fbf3dc")
    y = np.mgrid[0:N, 0:N][0]
    img[(y % 64) < 2] = img[(y % 64) < 2] * 0.7 + rgb("8db4d8") * 0.3
    save("paper", img)


def flake():
    """Soft snowflake and glow sprites with alpha."""
    y, x = np.mgrid[0:128, 0:128] / 63.5 - 1
    a = np.clip(1 - np.hypot(x, y), 0, 1)
    for name, p in (("dot", 0.8), ("glow", 2.2)):
        out = np.ones((128, 128, 4))
        out[..., 3] = a ** p
        os.makedirs(TEX, exist_ok=True)
        Image.fromarray((out * 255).astype(np.uint8)).save(os.path.join(TEX, name + ".png"))


# ------------------------------------------------------------------ font
# Each letter is a set of strokes on a 0..1 wide, 0..1 tall grid (y down). ("a", cx, cy, rx, ry, from, to) is an arc in turns.
def hearts():
    N = 512
    im = Image.new("RGB", (N * 2, N * 2), "#fffaf2")
    d = ImageDraw.Draw(im)
    for r in range(6):
        for c in range(5):
            x, y = (c + .5 * (r % 2) + .25) * N * 2 / 5, (r + .5) * N * 2 / 6
            for ox in (-N * 2, 0, N * 2):
                X, s = x + ox, 46
                d.ellipse([X - s, y - s * .8, X + 2, y + s * .25], fill="#e0303c")
                d.ellipse([X - 2, y - s * .8, X + s, y + s * .25], fill="#e0303c")
                d.polygon([(X - s * .94, y - s * .06), (X + s * .94, y - s * .06), (X, y + s)], fill="#e0303c")
    im.resize((N, N), Image.LANCZOS).save(os.path.join(TEX, "hearts.png"))


def newsprint():
    """Cheap grey-cream paper with short fibres in the pulp."""
    rng = np.random.default_rng(4)
    v = .93 + .035 * (fbm(41, 2, 6) - .5) + .03 * (fbm(42, 2, 24) - .5) + .045 * (rng.random((N, N)) - .5)
    fib = np.zeros((N, N))
    for _ in range(900):
        x, y, a, n = rng.integers(N), rng.integers(N), rng.random() * np.pi, rng.integers(4, 14)
        for k in range(n):
            fib[int(y + np.sin(a) * k) % N, int(x + np.cos(a) * k) % N] -= .05 * rng.random()
    v = np.clip(v + fib, 0, 1)
    im = Image.fromarray((np.stack([v, v * .965, v * .88], 2) * 255).astype(np.uint8))
    im.filter(ImageFilter.GaussianBlur(.5)).save(os.path.join(TEX, "newsprint.png"))


JOBS = [(shingle, ()), (siding, ()), (tiles, ()), (quilt, ()),
        (candy, ()), (paper, ()), (flake, ()), (hearts, ()), (newsprint, ()),
        (plaid, ("plaid_red", "b9332f", "7f1f25", "f3e2b8")), (plaid, ("plaid_green", "2f6a55", "1d4a3e", "f0d9a0")),
        (wallpaper, ("paper_living", "2f5d50", "3b6f5f", "d9b56a", "stripe")), (wallpaper, ("paper_kitchen", "f4e3b9", "e58a5b", "c9473d", "flower")),
        (wallpaper, ("paper_bed", "3c4f7d", "f2d27a", "8ea6d8", "star")), (wallpaper, ("paper_play", "a9d3cf", "f4c542", "ee7b30", "duck")),
        (wallpaper, ("paper_hall", "8d3b3f", "a9504f", "ecc98a", "tree"))]


def run(j):
    f, a = j
    f(*a)
    return f.__name__


if __name__ == "__main__":
    with ProcessPoolExecutor(5) as ex:
        print(len(list(ex.map(run, JOBS))), "textures painted")
