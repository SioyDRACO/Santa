"""Hand-blocked wallpaper, and the soft round lights behind the dolls' house."""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures")
rng = np.random.default_rng(3)
N, K = 1024, 2
M = N * K


def layer():
    return Image.new("L", (M * 3, M * 3), 0)


def sprig(d, x, y, s, turn, mirror=1):
    """A twig: one bent stem, leaves in pairs, a berry on top."""
    def at(u, v):
        u *= mirror
        c, q = math.cos(turn), math.sin(turn)
        return x + (u * c - v * q) * s, y + (u * q + v * c) * s
    stem = [at(.10 * math.sin(t * 2.4), .5 - t) for t in np.linspace(0, 1, 24)]
    d.line(stem, fill=255, width=int(s * .034), joint="curve")
    for i, t in enumerate(np.linspace(.08, .86, 6)):
        px, py = .10 * math.sin(t * 2.4), .5 - t
        for side in (-1, 1):
            L, a = .27 * (1 - t * .5), side * (.95 - t * .25)
            leaf = []
            for k in np.linspace(0, 1, 14):
                leaf.append((k, .13 * math.sin(k * math.pi) ** .8 * (1 - .3 * k)))
            pts = [(k, w) for k, w in leaf] + [(k, -w) for k, w in reversed(leaf)]
            d.polygon([at(px + L * (k * math.sin(a) + w * math.cos(a)), py - L * (k * math.cos(a) - w * math.sin(a))) for k, w in pts], fill=255)


def dot(d, x, y, r):
    d.ellipse((x - r, y - r, x + r, y + r), fill=255)


def ink(im, shift=(0, 0)):
    """Printed by hand: the block never quite lands in the same place, and the ink is thin in spots."""
    im = im.crop((M + shift[0], M + shift[1], 2 * M + shift[0], 2 * M + shift[1])).filter(ImageFilter.GaussianBlur(1.4)).resize((N, N), Image.LANCZOS)
    k = np.asarray(im, float) / 255
    fx, fy = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N))
    def soft(s):
        q = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-2 * math.pi ** 2 * (fx ** 2 + fy ** 2) * s * s)).real
        return q / q.std()
    thin = np.clip(.80 + .10 * soft(2.2) + .10 * soft(22), .35, 1)
    return k * thin




def every(fn, half=True):
    """Prints something on every repeat, and again halfway between."""
    im = layer()
    d_ = ImageDraw.Draw(im)
    for ox in range(3):
        for oy in range(3):
            for u, v, m in (((.25, .25, 1), (.75, .75, -1)) if half else ((.5, .5, 1),)):
                fn(d_, (ox + u) * M, (oy + v) * M, m)
    return im


def flower(d_, x, y, r_, dots=6, at=.036):
    for i in range(dots):
        q = i / dots * math.tau
        dot(d_, x + math.sin(q) * M * at, y - math.cos(q) * M * at, M * r_)


def heart(d_, x, y, s_):
    d_.polygon([(x + s_ * 16 * math.sin(t) ** 3 / 17, y - s_ * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17) for t in np.arange(60) / 60 * math.tau], fill=255)


def flake(d_, x, y, s_):
    for i in range(6):
        q = i / 6 * math.tau
        c_, k_ = math.sin(q), -math.cos(q)
        d_.line([(x, y), (x + c_ * s_, y + k_ * s_)], fill=255, width=int(s_ * .11))
        for f in (.5, .75):
            for e in (-.75, .75):
                d_.line([(x + c_ * s_ * f, y + k_ * s_ * f), (x + c_ * s_ * f + math.sin(q + e) * s_ * .27, y + k_ * s_ * f - math.cos(q + e) * s_ * .27)], fill=255, width=int(s_ * .09))


def fir(d_, x, y, s_):
    for k in range(4):
        w, b_ = s_ * (.46 - k * .09), y + s_ * (.42 - k * .24)
        d_.polygon([(x - w, b_), (x + w, b_), (x, b_ - s_ * .42)], fill=255)
    d_.rectangle((x - s_ * .05, y + s_ * .42, x + s_ * .05, y + s_ * .56), fill=255)


def stripes(im):
    d_ = ImageDraw.Draw(im)
    for i in range(12):
        x = (i + .5) * M / 4
        d_.rectangle((x - M * .052, 0, x + M * .052, M * 3), fill=255)
    return im


def sprigs(d_, x, y, m):
    sprig(d_, x, y, M * .40, .16 * m, m)


def berries(d_, x, y, m):
    for q in ((-.03 * m, -.235), (.055 * m, -.205), (-.075 * m, -.19)):
        dot(d_, x + q[0] * M, y + q[1] * M, M * .0165)
    dot(d_, x + .5 * M, y, M * .014)


def between(fn):
    return lambda d_, x, y, m: fn(d_, x + M * .5, y, m)


PRINTS = {  # paper, first colour, second colour
    "teal": ((47, 100, 103), [(every(sprigs), (96, 146, 138)), (every(between(lambda d_, x, y, m: flower(d_, x, y, .0135))), (96, 146, 138)), (every(berries), (226, 172, 88))]),
    "ochre": ((201, 146, 70), [(stripes(layer()), (212, 163, 92)), (every(lambda d_, x, y, m: sprig(d_, x, y, M * .26, 0, m)), (246, 226, 184)), (every(between(lambda d_, x, y, m: dot(d_, x, y, M * .017))), (176, 88, 52))]),
    "plum": ((104, 58, 82), [(every(lambda d_, x, y, m: heart(d_, x, y, M * .085)), (190, 120, 128)), (every(between(lambda d_, x, y, m: flower(d_, x, y, .015, 8, .05))), (150, 94, 116)), (every(between(lambda d_, x, y, m: dot(d_, x, y, M * .018))), (232, 186, 110))]),
    "navy": ((40, 58, 92), [(every(lambda d_, x, y, m: flake(d_, x, y, M * .15)), (132, 160, 196)), (every(between(lambda d_, x, y, m: flower(d_, x, y, .010, 4, .03))), (206, 176, 112))]),
    "sage": ((132, 146, 108), [(every(lambda d_, x, y, m: fir(d_, x, y, M * .24)), (88, 110, 82)), (every(between(lambda d_, x, y, m: heart(d_, x, y, M * .035))), (206, 112, 82)), (every(between(lambda d_, x, y, m: flower(d_, x, y, .008, 9, .072))), (226, 222, 188))]),
}
for name, (base, inks) in PRINTS.items():
    img = np.tile(np.array(base, float), (N, N, 1))
    for i, (im, c) in enumerate(inks):
        k = ink(im, (0, 0) if i == 0 else (7, -5))
        img = img * (1 - k[..., None]) + np.array(c, float) * k[..., None]
    img += rng.normal(0, 1.6, (N, N, 1))
    Image.fromarray(np.clip(img, 0, 255).astype("uint8")).save(os.path.join(OUT, f"wall_{name}.png"))

y, x = np.mgrid[0:256, 0:256] / 127.5 - 1
r = np.hypot(x, y)
disc = np.clip((.93 - r) / .035, 0, 1) * (.72 + .28 * np.clip(r / .93, 0, 1) ** 5)
Image.fromarray((np.stack([np.ones_like(disc)] * 3 + [disc], 2) * 255).astype("uint8")).save(os.path.join(OUT, "bokeh.png"))
