"""What hangs on the walls: the children's plan, a hill in winter, and somebody's great-grandfather."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures")
r = random.Random(7)
K = 2


def crayon(d, pts, c, w=9):
    """A line drawn by somebody who is six."""
    for k in range(2):
        q = [(x + r.uniform(-3, 3) * K, y + r.uniform(-3, 3) * K) for x, y in pts]
        d.line(q, fill=c, width=int(w * K * r.uniform(.7, 1.1)), joint="curve")


def ring(cx, cy, a, b=None, n=22, turn=0.0):
    b = b or a
    return [(cx + a * math.cos(i / n * math.tau + turn), cy + b * math.sin(i / n * math.tau + turn)) for i in range(n + 2)]


def scribble(d, cx, cy, a, b, c, w=8, rows=9):
    pts = []
    for i in range(rows):
        y = cy - b + 2 * b * i / (rows - 1)
        s = a * math.sqrt(max(0, 1 - ((y - cy) / b) ** 2))
        pts += [(cx - s, y), (cx + s, y + b / rows)] if i % 2 == 0 else [(cx + s, y), (cx - s, y + b / rows)]
    crayon(d, pts, c, w)


def plan():
    W, H = 640 * K, 480 * K
    im = Image.new("RGB", (W, H), (246, 238, 220))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "Caveat.ttf"), 92 * K)
    d.text((W * .5, 14 * K), "THE PLAN", font=f, fill=(190, 72, 40), anchor="ma")
    k = K
    red, brown, blue, green, black, gold = (200, 44, 40), (150, 96, 52), (66, 120, 178), (70, 140, 84), (52, 44, 48), (226, 160, 46)
    scribble(d, 128 * k, 300 * k, 58 * k, 66 * k, red, 10, 11)
    crayon(d, ring(128 * k, 208 * k, 34 * k), black, 6)
    crayon(d, [(92 * k, 184 * k), (128 * k, 118 * k), (166 * k, 184 * k), (92 * k, 184 * k)], red, 10)
    crayon(d, [(100 * k, 218 * k), (112 * k, 262 * k), (128 * k, 230 * k), (144 * k, 262 * k), (158 * k, 218 * k)], (170, 170, 176), 9)
    for x in (116, 141):
        crayon(d, ring(x * k, 204 * k, 3 * k), black, 6)
    for x in (104, 150):
        crayon(d, [(x * k, 362 * k), (x * k, 410 * k), ((x - 18) * k, 412 * k)], black, 9)
    crayon(d, [(204 * k, 306 * k), (300 * k, 296 * k)], blue, 9)
    crayon(d, [(276 * k, 274 * k), (304 * k, 296 * k), (278 * k, 320 * k)], blue, 9)
    scribble(d, 392 * k, 316 * k, 48 * k, 34 * k, gold, 9, 7)
    for x, y in ((376, 306), (398, 322), (410, 300), (384, 328)):
        crayon(d, ring(x * k, y * k, 4 * k), brown, 7)
    crayon(d, [(330 * k, 366 * k), (462 * k, 366 * k)], brown, 13)
    crayon(d, [(338 * k, 360 * k), (346 * k, 236 * k), (446 * k, 236 * k), (454 * k, 360 * k)], black, 7)
    crayon(d, [(480 * k, 306 * k), (520 * k, 306 * k)], blue, 9)
    for i in range(9):
        a = i / 9 * math.tau
        crayon(d, [((560 + 26 * math.cos(a)) * k, (300 + 26 * math.sin(a)) * k), ((560 + 52 * math.cos(a)) * k, (300 + 52 * math.sin(a)) * k)], red if i % 2 else gold, 9)
    f2 = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "Caveat.ttf"), 54 * K)
    for x, t in ((128, "santa"), (396, "cooky"), (560, "HA HA")):
        d.text((x * k, 420 * k), t, font=f2, fill=black, anchor="ma")
    return im.resize((640, 480), Image.LANCZOS)


def hill():
    W, H = 640 * K, 480 * K
    im = Image.new("RGB", (W, H), (58, 82, 108))
    d = ImageDraw.Draw(im)
    for i in range(60):
        t = i / 60
        d.rectangle((0, H * .7 * t, W, H * .7 * (t + .02)), fill=tuple(int(a + (b - a) * t) for a, b in zip((44, 66, 96), (196, 170, 142))))
    d.ellipse((W * .68, H * .12, W * .68 + 74 * K, H * .12 + 74 * K), fill=(246, 230, 190))
    for y, c, a in ((.56, (120, 138, 152), 40), (.68, (176, 190, 198), 26), (.8, (232, 234, 230), 18)):
        d.polygon([(0, H)] + [(W * i / 40, H * (y + a / 480 * math.sin(i * .21 + y * 9) + .02 * math.sin(i * .5))) for i in range(41)] + [(W, H)], fill=c)
    for x, y, s in ((90, 330, 1.0), (140, 350, .8), (520, 340, 1.1), (566, 366, .8), (470, 362, .7), (44, 372, .9)):
        for k in range(3):
            w, b = 30 * s * (1 - k * .24), y - k * 26 * s
            d.polygon([((x - w) * K, b * K), ((x + w) * K, b * K), (x * K, (b - 44 * s) * K)], fill=(44, 74, 66))
    x, y = 300, 372
    d.polygon([((x + a) * K, (y + b) * K) for a, b in ((0, 0), (0, -34), (30, -56), (60, -34), (60, 0))], fill=(150, 74, 52))
    d.polygon([((x + a) * K, (y + b) * K) for a, b in ((-8, -30), (30, -62), (68, -30), (60, -34), (30, -52), (0, -34))], fill=(240, 240, 236))
    d.rectangle(((x + 20) * K, (y - 26) * K, (x + 38) * K, (y - 8) * K), fill=(255, 214, 130))
    return im.filter(ImageFilter.GaussianBlur(1.6 * K)).filter(ImageFilter.ModeFilter(9)).resize((640, 480), Image.LANCZOS)


def grandfather():
    W, H = 420 * K, 520 * K
    im = Image.new("RGB", (W, H), (74, 58, 46))
    d = ImageDraw.Draw(im)
    d.ellipse((30 * K, 20 * K, 390 * K, 470 * K), fill=(104, 84, 62))
    d.ellipse((60 * K, 330 * K, 360 * K, 700 * K), fill=(40, 44, 54))
    d.polygon([(210 * K, 400 * K), (180 * K, 340 * K), (240 * K, 340 * K)], fill=(228, 214, 186))
    d.ellipse((128 * K, 130 * K, 292 * K, 346 * K), fill=(206, 158, 122))
    d.pieslice((120 * K, 104 * K, 300 * K, 280 * K), 180, 360, fill=(196, 190, 180))
    d.ellipse((132 * K, 156 * K, 288 * K, 250 * K), fill=(206, 158, 122))
    for x in (178, 242):
        d.ellipse(((x - 8) * K, 208 * K, (x + 8) * K, 226 * K), fill=(44, 36, 36))
        d.arc(((x - 24) * K, 180 * K, (x + 24) * K, 216 * K), 200, 340, fill=(180, 172, 162), width=8 * K)
    d.ellipse((194 * K, 224 * K, 226 * K, 262 * K), fill=(196, 128, 98))
    for s in (-1, 1):
        d.polygon([(210 * K, 262 * K), ((210 + s * 52) * K, 258 * K), ((210 + s * 92) * K, 232 * K), ((210 + s * 78) * K, 276 * K), ((210 + s * 30) * K, 290 * K)], fill=(214, 208, 196))
    return im.filter(ImageFilter.GaussianBlur(1.2 * K)).resize((420, 520), Image.LANCZOS)


for n, fn in dict(plan=plan, hill=hill, grandfather=grandfather).items():
    fn().save(os.path.join(OUT, f"art_{n}.png"))
