"""Real materials: wood grain, wool, leather, brushed metal, creased paper, fur strands and fir boughs.

Run: python art_source/build_surfaces.py [names]
Each surface is up to three tiling maps: colour (mostly grey, so the game can tint it), _n bumps and _r roughness.
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TEX = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures")


def soften(img, r):
    """A blur that wraps round the edges."""
    n = img.shape[0]
    f = np.fft.rfftfreq(n), np.fft.fftfreq(n)[:, None]
    return np.fft.irfft2(np.fft.rfft2(img) * np.exp(-2 * (np.pi * r) ** 2 * (f[0] ** 2 + f[1] ** 2)), s=img.shape)


def nearest(p, q, k=1):
    """Distance from each q to the k nearest points of p on a wrapping square, and which ones they are."""
    g = max(3, int(math.sqrt(len(p) / 2)))
    cell = np.floor(p * g).astype(int) % g
    slots = [[] for _ in range(g * g)]
    for i, (cx, cy) in enumerate(cell):
        slots[cy * g + cx].append(i)
    m = max(len(z) for z in slots)
    table = np.full((g * g, m), -1)
    for i, z in enumerate(slots):
        table[i, :len(z)] = z
    qc = np.floor(q * g).astype(int) % g
    d = np.full((len(q), k), 9.0)
    ix = np.zeros((len(q), k), int)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            t = table[(qc[:, 1] + oy) % g * g + (qc[:, 0] + ox) % g]
            for j in range(m):
                c = t[:, j]
                v = (q - p[c] + .5) % 1 - .5
                e = np.where(c < 0, 9.0, np.sqrt((v * v).sum(1)))
                for a in range(k):  # keep the k smallest, in order
                    low = e < d[:, a]
                    d[:, a], e = np.where(low, e, d[:, a]), np.where(low, d[:, a], e)
                    ix[:, a], c = np.where(low, c, ix[:, a]), np.where(low, ix[:, a], c)
    return d, ix


def grid(n):
    y, x = np.mgrid[0:n, 0:n] / n
    return x, y


def fbm(n, seed, base=4, octaves=5, sx=1.0, sy=1.0, fall=.5):
    """Tiling noise, 0 to 1. sx and sy stretch it by using more or fewer cells that way."""
    rng = np.random.default_rng(seed)
    out, amp, tot = np.zeros((n, n)), 1.0, 0.0
    for o in range(octaves):
        cx, cy = max(1, int(base * sx * 2 ** o)), max(1, int(base * sy * 2 ** o))
        if max(cx, cy) > n // 2:
            break
        g = rng.random((cy, cx))
        x, y = np.arange(n) / n * cx, np.arange(n) / n * cy
        xi, yi = x.astype(int), y.astype(int)
        fx, fy = x - xi, y - yi
        fx, fy = fx * fx * (3 - 2 * fx), (fy * fy * (3 - 2 * fy))[:, None]
        a = g[yi % cy][:, xi % cx] * (1 - fx) + g[yi % cy][:, (xi + 1) % cx] * fx
        b = g[(yi + 1) % cy][:, xi % cx] * (1 - fx) + g[(yi + 1) % cy][:, (xi + 1) % cx] * fx
        out += (a * (1 - fy) + b * fy) * amp
        tot += amp
        amp *= fall
    return out / tot


def warp(img, dx, dy):
    """Slides a tiling picture about by dx, dy pixels."""
    n = img.shape[0]
    y, x = np.mgrid[0:n, 0:n].astype(float)
    x, y = x + dx, y + dy
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    at = lambda b, a: img[(yi + b) % n, (xi + a) % n]
    return (at(0, 0) * (1 - fx) + at(0, 1) * fx) * (1 - fy) + (at(1, 0) * (1 - fx) + at(1, 1) * fx) * fy


def cells(n, count, seed, k=2):
    """Distance to the k nearest of some scattered points, wrapping round the edges, and which point is nearest."""
    rng = np.random.default_rng(seed)
    p = rng.random((count, 2))
    x, y = grid(n)
    d, i = nearest(p, np.stack([x.ravel(), y.ravel()], 1), k)
    return d.reshape(n, n, k), i.reshape(n, n, k), p


def save(name, img):
    if img.ndim == 2:
        img = np.repeat(img[..., None], 3, axis=2)
    Image.fromarray((np.clip(img, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(TEX, name + ".png"))


def bumps(name, h, deep):
    """deep is how tall 0-to-1 is, as a share of the picture's width."""
    n = h.shape[0]
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5 * n * deep
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5 * n * deep
    v = np.dstack([-dx, dy, np.ones_like(h)])
    save(name + "_n", v / np.linalg.norm(v, axis=2, keepdims=True) * .5 + .5)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def lines(n, count, seed, long, bend=.4, wide=1, turn=None):
    """Lots of short hairs or scratches, light on black, wrapping round the edges."""
    rng = np.random.default_rng(seed)
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rng.random(2) * n
        a = rng.uniform(0, math.tau) if turn is None else turn + rng.normal(0, .06)
        L, c = long * n * rng.uniform(.5, 1.4), rng.normal(0, bend)
        pts = []
        for k in range(6):
            pts.append((x, y))
            x += math.cos(a) * L / 5
            y += math.sin(a) * L / 5
            a += c / 5
        v = int(rng.uniform(70, 255))
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                q = [(px + ox, py + oy) for px, py in pts]
                if any(-9 < px < n + 9 and -9 < py < n + 9 for px, py in q):
                    d.line(q, fill=v, width=wide)
    return np.asarray(im) / 255.0


# ---------------------------------------------------------------- cloth
def knit():
    """Stocking stitch: each row's loops tuck behind the row above, and the yarn is visibly twisted."""
    n, cols, rows = 1024, 14, 18
    x, y = grid(n)
    x = x + (fbm(n, 2, 3, 3) - .5) * .008
    u, v = x * cols, y * rows
    h, shade = np.zeros((n, n)), np.zeros((n, n))
    for side in (-1, 1):
        for dv in (-1, 0, 1):
            cu = np.floor(u) + .5 + side * .235
            cv = np.floor(v) + .5 + dv
            du, dw = u - cu, (v - cv)
            a = side * .5
            p, q = du * math.cos(a) + dw * math.sin(a) * .8, -du * math.sin(a) + dw * math.cos(a)
            d = np.sqrt((p / .29) ** 2 + (q / .78) ** 2)
            top = np.sqrt(np.clip(1 - d * d, 0, 1)) * (1 - .3 * np.clip(q + .4, 0, 1))
            twist = .5 + .5 * np.sin((q * 3.1 + p * side * 2.6) * math.tau)
            m = top > h
            shade = np.where(m, twist, shade)
            h = np.where(m, top, h)
    fibre = soften(lines(n, 9000, 5, .03), .8)
    full = h * (1 + .16 * shade) + .12 * fibre
    save("knit", (.2 + .8 * step(.05, .75, h)) * (.86 + .14 * shade) + .1 * fibre)
    bumps("knit", soften(full, .8), .017)


def stripe():
    """Brushed flannel with woven pyjama stripes."""
    n = 512
    x, y = grid(n)
    weave = .5 + .25 * np.sin(x * math.tau * 96) * np.sin(y * math.tau * 96) + .25 * np.sin((x + y) * math.tau * 64)
    fuzz = soften(lines(n, 6000, 9, .03), .7)
    k = step(.0, .04, np.abs((y * 4) % 1 - .5) - .25)
    pin = step(.018, .006, np.abs(np.abs((y * 4) % 1 - .5) - .205))
    save("stripe", (.8 + .1 * weave + .16 * fuzz) * (.62 + .38 * k) * (1 - .22 * pin))
    bumps("stripe", weave * .5 + fuzz, .004)


def felt():
    """Pressed wool: thousands of tangled hairs."""
    n = 512
    a = lines(n, 14000, 11, .05, 1.2)
    b = soften(lines(n, 9000, 12, .07, 1.4), 1.0)
    h = .55 * a + .45 * b / b.max()
    save("felt", .72 + .1 * fbm(n, 13, 3, 3) + .24 * h)
    bumps("felt", soften(h, .7), .006)


def velvet():
    """Upholstery nap, brushed one way here and another way there."""
    n = 512
    m = warp(fbm(n, 21, 3, 4), 40 * (fbm(n, 22, 3, 3) - .5), 40 * (fbm(n, 23, 3, 3) - .5))
    g = np.random.default_rng(4).random((n, n))
    save("velvet", .82 + .1 * step(.3, .7, m) + .1 * g)
    bumps("velvet", .5 * soften(g, .7) + .3 * m, .004)


def _weave(name, count, wide, rough, deep, dark, seed):
    n = 1024 if count < 40 else 512
    x, y = grid(n)
    wx, wy = (fbm(n, seed, 6, 4) - .5) * rough, (fbm(n, seed + 1, 6, 4) - .5) * rough
    u, v = (x + wx) * count, (y + wy) * count
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    rng = np.random.default_rng(seed)
    tu, tv = rng.uniform(.75, 1.15, count), rng.uniform(.75, 1.15, count)
    cu, cv = rng.uniform(.82, 1.0, count), rng.uniform(.82, 1.0, count)
    fu, fv = u % 1 - .5, v % 1 - .5
    over = (iu + iv) % 2 == 0
    a = np.sqrt(np.clip(1 - (fu / (wide * tu[iu % count])) ** 2, 0, 1)) * (.62 + .38 * np.cos(fv * math.pi) * np.where(over, 1, -1))
    b = np.sqrt(np.clip(1 - (fv / (wide * tv[iv % count])) ** 2, 0, 1)) * (.62 + .38 * np.cos(fu * math.pi) * np.where(over, -1, 1))
    h = np.maximum(a, b)
    c = np.where(a > b, cu[iu % count], cv[iv % count])
    fib = soften(lines(n, 5000, seed + 2, .03), .7)
    save(name, (dark + (1 - dark) * step(.05, .8, h)) * c + .1 * fib)
    bumps(name, h + .1 * fib, deep)


def burlap():
    _weave("burlap", 30, .47, .02, .016, .22, 31)


def canvas():
    _weave("canvas", 72, .5, .006, .005, .55, 37)


def folds():
    """Creases in hanging cloth: soft swells that meet in tight valleys. Laid over the weave."""
    n = 512
    h = np.zeros((n, n))
    for i, (a, b, amp) in enumerate(((3, 1.4, 1.0), (5, 3.0, .6), (9, 5.0, .3))):
        v = warp(fbm(n, 211 + i, a, 2, 1.0, b / a), 70 * (fbm(n, 221 + i, 3, 3) - .5), 50 * (fbm(n, 231 + i, 3, 3) - .5))
        h += amp * np.abs(v - .5) ** .75
    bumps("folds", soften(h, 1.4), .05)


def ribbon():
    """Satin: fine threads all running one way."""
    n = 512
    x, y = grid(n)
    t = fbm(n, 41, 2, 4, 1.0, 60.0)
    save("ribbon", .84 + .16 * t)
    bumps("ribbon", t, .004)
    save("ribbon_r", .62 + .38 * fbm(n, 42, 3, 4))


# ---------------------------------------------------------------- wood, metal, leather, stone
def _grain(n, seed, knots=2):
    """Growth rings cut along the trunk. Runs along x."""
    x, y = grid(n)
    v = y + (fbm(n, seed, 1, 5, 1.0, 3.0) - .5) * .16
    rng = np.random.default_rng(seed)
    for _ in range(knots):
        kx, ky, s = rng.random(), rng.random(), rng.uniform(.02, .036)
        dx, dy = (x - kx + .5) % 1 - .5, (y - ky + .5) % 1 - .5
        r = np.sqrt((dx / 2.4) ** 2 + dy ** 2)
        v = v + np.sign(dy) * s * np.exp(-(r / (s * 1.5)) ** 2)
    ring = (v * 21 + (fbm(n, seed + 7, 2, 3) - .5) * 1.6) % 1
    late = step(.35, .94, ring) * step(1.0, .95, ring)
    fine = fbm(n, seed + 1, 2, 5, 1.0, 40.0)
    pores = soften(lines(n, 2600, seed + 2, .022, .02, 1, 0.0), .5)
    return late, fine, pores


def wood():
    n = 1024
    late, fine, pores = _grain(n, 51)
    save("wood", (1.0 - .2 * late) * (.84 + .18 * fine) - .2 * pores)
    bumps("wood", -.35 * late + .3 * fine - .8 * pores, .0022)
    save("wood_r", .62 + .2 * fine + .3 * pores + .1 * late)


def planks():
    """Old floorboards, twelve across, with gaps, nails and a polish worn in the middle."""
    n, count = 1024, 12
    x, y = grid(n)
    rng = np.random.default_rng(61)
    late, fine, pores = _grain(n, 62, 5)
    base = (1.0 - .28 * late) * (.8 + .22 * fine) - .22 * pores
    row = np.floor(y * count).astype(int)
    slide = rng.integers(0, n, count)[row]
    yy, xx = np.mgrid[0:n, 0:n]
    img = base[yy, (xx + slide) % n]
    bump = (-.35 * late + .3 * fine - .8 * pores)[yy, (xx + slide) % n]
    cutx = rng.random(count)[row]
    dx = np.minimum(np.abs(x - cutx), 1 - np.abs(x - cutx))
    half = ((x - cutx) % 1 > .5).astype(int)
    dx = np.minimum(dx, np.abs(((x - cutx) % 1) - .5))
    tone = rng.uniform(.76, 1.06, (count, 2))[row, half]
    fy = (y * count) % 1
    edge = np.minimum(np.minimum(fy, 1 - fy) / count, dx)
    gap = step(.0012, .0042, edge)
    nail = np.zeros((n, n))
    for q in (.3, .7):
        d = np.sqrt((dx - .012) ** 2 + ((fy - q) / count) ** 2)
        nail = np.maximum(nail, step(.0032, .0022, d))
    save("planks", (img * tone) * (.16 + .84 * gap) * (1 - .6 * nail))
    bumps("planks", bump * .3 + step(.0, .007, edge) * 1.6 - nail, .0034)
    save("planks_r", np.clip(.45 + .22 * fine + .25 * pores + .3 * (1 - gap) + .22 * fbm(n, 66, 3, 4), 0, 1))


def paintwood():
    """Painted boards: brush marks, a little grain underneath, a few old knocks."""
    n = 512
    late, fine, pores = _grain(n, 71)
    brush = fbm(n, 73, 2, 5, 1.0, 34.0)
    knock = step(.78, .84, fbm(n, 74, 9, 4))
    save("paintwood", .9 + .1 * brush - .09 * late * fine - .14 * knock)
    bumps("paintwood", brush * .8 - .5 * late - .7 * knock, .0024)
    save("paintwood_r", .62 + .3 * brush + .2 * knock)


def metal():
    n = 512
    s = lines(n, 1500, 81, .16, .05)
    fine = soften(lines(n, 6000, 82, .05, .1), .6)
    blot = fbm(n, 83, 3, 5)
    save("metal", .84 + .16 * blot - .06 * s)
    bumps("metal", -s - .5 * fine, .0008)
    save("metal_r", .5 + .55 * step(.3, .75, blot) + .25 * s)


def gloss():
    """Enamel, glaze and plastic: nearly smooth, but handled. The smears only show in the shine."""
    n = 512
    peel = soften(np.random.default_rng(6).random((n, n)), 5)
    peel = (peel - peel.min()) / np.ptp(peel)
    blot = warp(fbm(n, 91, 3, 5), 60 * (fbm(n, 92, 3, 3) - .5), 60 * (fbm(n, 93, 3, 3) - .5))
    s = soften(lines(n, 500, 94, .1, .1), .5)
    save("gloss", .955 + .045 * blot)
    bumps("gloss", peel - .4 * s, .0016)
    save("gloss_r", .66 + .3 * step(.3, .85, blot) + .2 * s)


def leather():
    n = 512
    d, i, _ = cells(n, 2600, 101)
    peb = step(.0, .0095, d[..., 1] - d[..., 0])
    crease = 1 - step(.0, .06, np.abs(fbm(n, 102, 3, 5) - .5))
    worn = fbm(n, 103, 3, 4)
    save("leather", (.72 + .28 * peb) * (.82 + .3 * worn) - .14 * crease)
    bumps("leather", peb - .7 * crease, .006)
    save("leather_r", .6 + .35 * (1 - peb) + .3 * worn)


def brick():
    n, rows, cols = 1024, 10, 5
    x, y = grid(n)
    x = x + (fbm(n, 111, 9, 4) - .5) * .012
    y2 = y + (fbm(n, 112, 9, 4) - .5) * .012
    r = np.floor(y2 * rows).astype(int) % rows
    u = x * cols + .5 * (r % 2)
    c = np.floor(u).astype(int) % cols
    fu, fv = np.abs(u % 1 - .5), np.abs((y2 * rows) % 1 - .5)
    e = np.minimum((.5 - fu) / cols, (.5 - fv) / rows)
    rng = np.random.default_rng(113)
    tone = rng.uniform(.78, 1.04, (rows, cols))[r, c]
    warm = rng.uniform(-.05, .05, (rows, cols))[r, c]
    face = step(.0055, .0115, e + (fbm(n, 114, 24, 3) - .5) * .006)
    grit, pits = fbm(n, 115, 40, 4), step(.66, .74, fbm(n, 116, 30, 3))
    a = tone * (.78 + .34 * grit) - .13 * pits
    col = np.dstack([a * (1 + warm), a, a * (1 - warm)])
    mort = (.62 + .22 * grit)[..., None] * np.array([1.0, 1.02, 1.0])
    save("brick", col * face[..., None] + mort * (1 - face[..., None]))
    bumps("brick", face * 1.0 + .16 * grit - .3 * pits * face, .009)
    save("brick_r", .82 + .18 * grit)


def stone():
    n = 512
    a, b = fbm(n, 121, 4, 6), fbm(n, 122, 26, 4)
    pits = step(.62, .72, fbm(n, 123, 22, 3))
    save("stone", .66 + .28 * a + .16 * b - .2 * pits)
    bumps("stone", .7 * a + .35 * b - .5 * pits, .008)


def cardboard():
    n = 512
    x, y = grid(n)
    rib = .5 + .5 * np.sin(x * math.tau * 34)
    fib = soften(lines(n, 5000, 131, .03), .6)
    save("cardboard", .86 + .05 * rib + .1 * fib - .08 * fbm(n, 132, 4, 5))
    bumps("cardboard", rib + .4 * fib, .0016)


def crumb():
    """Anything baked."""
    n = 512
    d, _, _ = cells(n, 700, 141)
    pits = 1 - step(.004, .012, d[..., 0] + .004 * fbm(n, 142, 20, 3))
    g = fbm(n, 143, 14, 5)
    save("crumb", .74 + .32 * g - .3 * pits)
    bumps("crumb", g - .8 * pits, .013)


def snow():
    """Packed grains with small hollows. The sparkle is done by the shader."""
    n = 512
    g = soften(np.random.default_rng(9).random((n, n)), 1.1)
    g = (g - g.min()) / np.ptp(g)
    lump = fbm(n, 151, 7, 5)
    save("snow", .9 + .06 * lump + .06 * g)
    bumps("snow", .4 * g + .9 * lump, .012)


def skin():
    n = 512
    d, _, _ = cells(n, 5200, 161)
    save("skin", .94 + .08 * fbm(n, 162, 5, 5))
    bumps("skin", step(.0, .006, d[..., 1] - d[..., 0]) * .5 + fbm(n, 163, 10, 4), .0012)


# ---------------------------------------------------------------- paper
def creases(n, seed, sizes=((9, 1.0), (21, .42), (40, .17))):
    """Flat facets meeting in sharp folds, which is what paper does and clay does not."""
    out = np.zeros((n, n))
    for z, (g, amp) in enumerate(sizes):
        rng = np.random.default_rng(seed + z)
        j, h = rng.uniform(-.4, .4, (g, g, 2)), rng.random((g, g))
        flip = rng.random((g, g)) < .5
        layer = np.zeros((n, n))
        spot = lambda a, b: (a + j[b % g, a % g, 0], b + j[b % g, a % g, 1], h[b % g, a % g])
        for b in range(g):
            for a in range(g):
                c = [spot(a, b), spot(a + 1, b), spot(a + 1, b + 1), spot(a, b + 1)]
                for t in (((0, 1, 2), (0, 2, 3)) if flip[b, a] else ((0, 1, 3), (1, 2, 3))):
                    P = np.array([c[i] for i in t])
                    X, Y = P[:, 0] * n / g, P[:, 1] * n / g
                    x0, x1, y0, y1 = int(X.min()), int(X.max()) + 2, int(Y.min()), int(Y.max()) + 2
                    yy, xx = np.mgrid[y0 - 1:y1, x0 - 1:x1]
                    det = (Y[1] - Y[2]) * (X[0] - X[2]) + (X[2] - X[1]) * (Y[0] - Y[2])
                    if abs(det) < 1e-6:
                        continue
                    u = ((Y[1] - Y[2]) * (xx - X[2]) + (X[2] - X[1]) * (yy - Y[2])) / det
                    v = ((Y[2] - Y[0]) * (xx - X[2]) + (X[0] - X[2]) * (yy - Y[2])) / det
                    m = (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1 + 1e-4)
                    layer[yy[m] % n, xx[m] % n] = (u * P[0, 2] + v * P[1, 2] + (1 - u - v) * P[2, 2])[m]
        out += layer * amp * 9 / g
    return out


def _wrap(name, bg, draw, seed):
    n, k = 1024, 2
    im = Image.new("RGB", (n * k, n * k), tuple(int(c * 255) for c in rgb(bg)))
    d = ImageDraw.Draw(im)
    for ox in (-1, 0, 1):
        for oy in (-1, 0, 1):
            draw(d, ox * n * k, oy * n * k, 2 * k)
    img = np.asarray(im.resize((n, n), Image.LANCZOS)) / 255.0
    h = creases(n, seed)
    dx, dy = np.roll(h, -1, 1) - h, np.roll(h, -1, 0) - h
    bend = np.abs(np.roll(dx, 1, 1) - dx) + np.abs(np.roll(dy, 1, 0) - dy)
    worn = np.clip(soften(bend, .8) / np.percentile(bend, 99.5), 0, 1)
    save(name, img * (1 - .06 * worn[..., None]) + .1 * worn[..., None])
    bumps(name, h, .05)
    save(name + "_r", .75 + .35 * worn)


def _star(d, x, y, r, fill):
    d.polygon([(x + math.sin(i * math.pi / 5) * r * (1 if i % 2 == 0 else .42), y - math.cos(i * math.pi / 5) * r * (1 if i % 2 == 0 else .42)) for i in range(10)], fill=fill)


def wrap_red():
    def f(d, x, y, k):
        for i in range(4):
            for j in range(4):
                cx, cy = x + (i + .5 * (j % 2)) * 128 * k + 40 * k, y + j * 128 * k + 60 * k
                if (i + j) % 2:
                    _star(d, cx, cy, 27 * k, (240, 214, 160))
                else:
                    d.ellipse([cx - 7 * k, cy - 7 * k, cx + 7 * k, cy + 7 * k], fill=(240, 214, 160))
    _wrap("wrap_red", "9c2430", f, 31)


def wrap_green():
    def f(d, x, y, k):
        for i in range(4):
            for j in range(4):
                cx, cy = x + (i + .5 * (j % 2)) * 128 * k + 30 * k, y + j * 128 * k + 64 * k
                for q in range(3):
                    w, t = (13 + q * 8) * k, cy + (q * 15 - 32) * k
                    d.polygon([(cx, t), (cx - w, t + 22 * k), (cx + w, t + 22 * k)], fill=(222, 190, 112))
                d.rectangle([cx - 3 * k, cy + 19 * k, cx + 3 * k, cy + 28 * k], fill=(222, 190, 112))
    _wrap("wrap_green", "1f4a37", f, 37)


def wrap_blue():
    def f(d, x, y, k):
        for i in range(8):
            c = (156, 40, 50) if i % 2 else (44, 74, 116)
            d.rectangle([x + i * 64 * k + 10 * k, y, x + i * 64 * k + (28 if i % 2 else 20) * k, y + 512 * k], fill=c)
    _wrap("wrap_blue", "efe3c8", f, 41)


def wrap_kraft():
    def f(d, x, y, k):
        for i in range(4):
            for j in range(4):
                cx, cy = x + (i + .5 * (j % 2)) * 128 * k + 30 * k, y + j * 128 * k + 64 * k
                for a in range(6):
                    q = a * math.pi / 3
                    e = (cx + math.cos(q) * 24 * k, cy + math.sin(q) * 24 * k)
                    d.line([(cx, cy), e], fill=(250, 244, 230), width=int(4 * k))
                    for s in (-.5, .5):
                        m = (cx + math.cos(q) * 14 * k, cy + math.sin(q) * 14 * k)
                        d.line([m, (m[0] + math.cos(q + s) * 9 * k, m[1] + math.sin(q + s) * 9 * k)], fill=(250, 244, 230), width=int(3 * k))
    _wrap("wrap_kraft", "b98a58", f, 47)


def hazard():
    """The kids' craft tape: mustard and cream paper strips, stuck down by hand. Only the traps wear it."""
    n = 512
    x, y = grid(n)
    k = (x * 2 + y * 2 + (fbm(n, 171, 3, 3) - .5) * .05) % 1.0
    e = np.clip(np.minimum(np.abs(k - .5), np.minimum(k, 1 - k)) * n / 2 / 1.5, 0, 1)[..., None]
    h = creases(n, 172, ((7, 1.0), (17, .5)))
    fib = soften(lines(n, 4000, 173, .03), .6)[..., None]
    save("hazard", np.where((k < .5)[..., None], rgb("d9952a"), rgb("f6ead0")) * (.88 + .12 * e) * (.93 + .1 * fib))
    bumps("hazard", h, .02)


# ---------------------------------------------------------------- fur and fir
def fur():
    """Red: how tall each strand stands. Green: its own shade. Blue: big soft tufts. Used in layers by fur.gdshader."""
    n = 512
    x, y = grid(n)
    q = np.stack([x.ravel(), y.ravel()], 1)
    rng = np.random.default_rng(181)
    p = rng.random((9500, 2))
    tuft = rng.random((150, 2))
    dt = nearest(tuft, p)[0][:, 0]
    tall = np.clip(1.08 - dt / .075, .18, 1) * rng.uniform(.62, 1.0, len(p))
    d, i = (z[:, 0] for z in nearest(p, q))
    r = .0078
    h = (tall[i] * np.clip(1 - d / r, 0, 1) ** .55).reshape(n, n)
    shade = rng.random(len(p))[i].reshape(n, n)
    dq = nearest(tuft, q)[0][:, 0]
    save("fur", np.dstack([h, shade, np.clip(1 - dq.reshape(n, n) / .075, 0, 1)]))
    bumps("fur", soften(h, 1.0), .02)


def hair():
    """Combed strands running down the picture, gathered into locks."""
    n = 512
    lock = fbm(n, 191, 9, 3, 1.0, .12)
    s1, s2 = fbm(n, 192, 60, 2, 1.0, .05), fbm(n, 193, 128, 1, 1.0, .03)
    h = np.clip(.45 * step(.25, .75, lock) + .4 * step(.3, .7, s1) + .3 * s2, 0, 1)
    save("hair", .62 + .3 * h + .16 * (s2 - .5))
    bumps("hair", .6 * lock + .5 * s1 + .3 * s2, .02)


def fir():
    """One fir bough on a clear background, growing upwards, and the same bough after a night of snow."""
    n, k = 512, 3
    N = n * k
    rng = np.random.default_rng(201)
    im = Image.new("RGBA", (N, N), (38, 74, 44, 0))
    hi = Image.new("L", (N, N), 0)
    sn = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d, dh, ds = ImageDraw.Draw(im), ImageDraw.Draw(hi), ImageDraw.Draw(sn)

    def twig(x, y, a, L, r):
        """a is the way it grows, 0 being up."""
        steps = int(L / (3.1 * k))
        pts = []
        for i in range(steps + 1):
            t = i / steps
            pts.append((x + math.sin(a) * L * t, y - math.cos(a) * L * t))
        d.line(pts, fill=(92, 66, 42, 255), width=int(4 * k * r + 1))
        dh.line(pts, fill=120, width=int(4 * k * r + 1))
        for layer in (0, 1, 2):
            for i, (px, py) in enumerate(pts):
                t = i / steps
                for s in (-1, 1):
                    for _ in range(2):
                        b = a + s * rng.uniform(.5, 1.05) * (1 - .45 * t) * (1 - .22 * layer)
                        l = rng.uniform(17, 25) * k * (1 - .38 * t) * (.7 + .3 * r)
                        ex, ey = px + math.sin(b) * l, py - math.cos(b) * l
                        v = rng.uniform(.62, 1.0) * (.62 + .2 * layer)
                        w = rng.uniform(1.7, 2.6) * k * .72
                        nx, ny = math.cos(b) * w * .5, math.sin(b) * w * .5
                        mx, my = px + (ex - px) * .55, py + (ey - py) * .55
                        c = (int((70 + 44 * t) * v), int((134 + 34 * t) * v), int((72 + 14 * t) * v), 255)
                        d.polygon([(px, py), (mx + nx, my + ny), (ex, ey), (mx - nx, my - ny)], fill=c)
                        dh.polygon([(px, py), (mx + nx, my + ny), (ex, ey), (mx - nx, my - ny)], fill=int(90 + 70 * layer + 25 * v))
                if layer == 2 and rng.random() < .8:
                    q = rng.uniform(5, 12.5) * k * (1 - .4 * t) * (.6 + .4 * r)
                    ox, oy = rng.normal(0, 3.4 * k), rng.normal(0, 3 * k)
                    ds.ellipse([px + ox - q, py + oy - q * .85, px + ox + q, py + oy + q * .85], fill=(238, 243, 252, 255))

    cx = N / 2
    for i in range(7):
        t = i / 7
        y = N * (.96 - .7 * t)
        L = N * (.43 * math.sin((.24 + .76 * (1 - t)) * math.pi * .62) + .03)
        for s in (-1, 1):
            twig(cx, y + rng.uniform(-6, 6) * k, s * (1.02 - .34 * t) + rng.normal(0, .05), L * rng.uniform(.88, 1.06), .7)
    twig(cx, N * .99, 0, N * .9, 1.0)
    a = np.asarray(im.resize((n, n), Image.LANCZOS)).astype(float) / 255
    h = np.asarray(hi.resize((n, n), Image.LANCZOS)) / 255.0
    solid = a[..., 3:] > .02
    # Carry the green out past the edges, so far-off boughs do not get pale outlines
    blur = np.dstack([soften(a[..., c] * a[..., 3], 9) for c in range(3)]) / np.maximum(soften(a[..., 3], 9), 1e-3)[..., None]
    col = np.where(solid, a[..., :3], np.clip(blur, 0, 1))
    out = np.dstack([col, a[..., 3]])
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(os.path.join(TEX, "fir.png"))
    bumps("fir", soften(h, .8), .016)
    s = np.asarray(sn.resize((n, n), Image.LANCZOS)).astype(float) / 255
    m = np.clip(s[..., 3] * 1.0 - .55 * fbm(n, 203, 26, 3) + .22, 0, 1)
    m = step(.45, .62, m)[..., None]
    white = (np.array([.93, .95, 1.0]) * (.86 + .14 * soften(m[..., 0], 2.0))[..., None])
    al = np.maximum(a[..., 3], m[..., 0])
    Image.fromarray((np.clip(np.dstack([col * (1 - m) + white * m, al]), 0, 1) * 255).astype(np.uint8)).save(os.path.join(TEX, "fir_snow.png"))


ALL = [knit, stripe, folds, felt, velvet, burlap, canvas, ribbon, wood, planks, paintwood, metal, gloss, leather, brick, stone, cardboard, crumb, snow, skin, wrap_red, wrap_green, wrap_blue, wrap_kraft, hazard, fur, hair, fir]


def run(name):
    globals()[name]()
    return name


if __name__ == "__main__":
    want = sys.argv[1:] or [f.__name__ for f in ALL]
    with ProcessPoolExecutor(8) as ex:
        print(len(list(ex.map(run, want))), "surfaces painted")
