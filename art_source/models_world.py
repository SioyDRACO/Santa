"""Furniture, traps, house parts and street dressing.

blender -b --factory-startup -P art_source/models_world.py -- living kitchen bedroom traps house street
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import clay  # noqa: E402
from bl import ball, boughs, box, bow, cyl, dashes, export, fuse, garland_of, join, lathe, mat, parcel, pillow, pivot, reset, sheet, single, strip, tube  # noqa: E402
from models_characters import rig, ring  # noqa: E402

Q = math.pi / 2
LR = (-1, 1)
FIR = lambda: mat("fir__green", "#ffffff", .7)
BULBS = ["#ff4d42", "#ffd25a", "#53d67a", "#5ab8ff", "#ff7ad0"]


def wood(c="#a8693a", n="oak"):
    return mat("wood__" + n, c, .6)


def bulb(p, i, r=.035):
    ball("bu", r, mat("bulb%d" % (i % 5), BULBS[i % 5], .3, 0, 3.0), p, (1, 1, 1.3), u=10, v=7)


def snowy(name, blobs, top=None, h=.026, tris=2600):
    """Settled snow: soft on top, with a real edge where it stops."""
    f = clay.blend(.09, *[clay.ball(c, r, sc) for c, r, sc in blobs])
    if top is not None:
        f = clay.meet(.012, f, clay.side((0, 0, top), (0, 0, -1)))
    f = clay.lumpy(f, .006, 9, len(blobs))
    lo = np.min([np.array(c) - r * np.array(k) for c, r, k in blobs], axis=0) - .08
    hi = np.max([np.array(c) + r * np.array(k) for c, r, k in blobs], axis=0) + .08
    return clay.body(name, f, mat("snow__cap", "#ffffff", .9), h, tris, (lo, hi))


def wreath(at, R, size, bow_s=.9, berries=True):
    x, y, z = at
    pts = [(x + R * math.cos(a), y, z + R * math.sin(a)) for a in np.linspace(0, math.tau, 13)]
    garland_of("wr", pts, size, FIR(), .035, 5, 4)
    tube("wc", pts, size * .12, wood("#5b3a24", "log"), res=1)
    if berries:
        for i in range(9):
            a = i * math.tau / 9 + .2
            ball("br", .02 * size / .13, mat("berry", "#b3222c", .25), (x + (R + .02 * (i % 2)) * math.cos(a), y - size * .55, z + R * math.sin(a)), u=12, v=8)
    bow((x, y - size * .75, z - R * .92), mat("ribbon__red", "#a8242f", .42), bow_s)


def gold():
    return mat("gold", "#e2ad45", .25, .9)


def present(x, y, z, w, h, d, c, r, turn=0.0):
    parcel(x, y, z, w, h, d, c, r, turn)


# ---------------------------------------------------------------- living room
def fireplace():
    b, st = mat("brick__hearth", "#a05448", .9), mat("stone", "#978c7c", .85)
    w = wood("#7d4b2b", "walnut")
    for x in (-.88, .88):
        box("leg", (.46, .7, 1.35), b, (x, 0, .675), bevel=.02)
        box("plinth", (.54, .78, .16), st, (x, 0, .16), bevel=.03)
        box("corb", (.16, .34, .22), w, (x, -.4, 1.62), bevel=.03)
    box("top", (2.22, .7, .42), b, (0, 0, 1.5), bevel=.02)
    box("key", (.2, .74, .3), st, (0, -.01, 1.42), bevel=.02)
    box("back", (1.3, .06, 1.3), mat("brick__soot", "#33241f", .95), (0, .3, .65), bevel=0)
    box("base", (2.5, 1.0, .1), st, (0, -.1, .05), bevel=.03)
    box("mantel", (2.7, .98, .11), w, (0, -.05, 1.79), bevel=.03)
    box("mantel2", (2.5, .86, .05), w, (0, -.05, 1.71), bevel=.02)
    box("breast", (1.75, .5, 1.3), b, (0, .1, 2.45), bevel=.02)
    k = mat("iron", "#25231f", .5, .8)
    for x in (-.36, -.12, .12, .36):
        box("bar", (.025, .4, .025), k, (x, -.02, .19), bevel=.004)
    for i, (x, r) in enumerate(((-.2, .3), (.15, -.25), (0, 1.3))):
        cyl("log", .075, .7, wood("#5c3b27", "log"), (x * .6, -.02, .28 + .11 * (i == 2)), (Q, 0, r + Q * .9), bevel=.012, segs=14)
    pts = [(-1.32, -.5, 1.8), (-.66, -.56, 1.63), (0, -.52, 1.85), (.66, -.56, 1.63), (1.32, -.5, 1.8)]
    garland_of("gar", pts, .15, FIR(), .042, 5, 1)
    for i in range(13):
        t = i / 12
        bulb((-1.25 + 2.5 * t, -.63, 1.8 - .16 * abs(math.sin(t * math.tau))), i, .027)
    for x in (-1.32, 0, 1.32):
        bow((x, -.62, 1.82), mat("ribbon__red", "#a8242f", .42), .8)
    for i, (x, c) in enumerate(((-.62, "#9a2630"), (.02, "#2f6a4f"), (.62, "#38598f"))):
        leg = clay.limb([(x, -.6, 1.6), (x, -.6, 1.33), (x + .02, -.61, 1.2), (x + .14, -.62, 1.15)], [.078, .078, .082, .07])
        clay.body("sock", clay.meet(.004, leg, clay.side((0, 0, 1.6), (0, 0, 1))), mat("knit__sock_%d" % i, c, .95), .012, 1300)
        clay.body("cuff", clay.ring((x, -.6, 1.6), .075, .022, tall=1.3), mat("fur__cuff", "#f4ead6", .95), .014, 500)
    for x, h in ((-1.05, .3), (-.86, .2), (1.02, .25)):
        lathe("dish", [(0, 1.845), (.075, 1.845), (.09, 1.868), (.04, 1.856), (0, 1.856)], mat("brass", "#b98a45", .3, 1.0), (x, -.1, 0), segs=20)
        cyl("cand", .036, h, mat("wax", "#f3e6c8", .5), (x, -.1, 1.855 + h / 2), bevel=.006, segs=16)
        ball("fl", .02, mat("flame", "#ffc85a", .5, 0, 6.0), (x, -.1, 1.885 + h), (1, 1, 1.9), u=10, v=7)
    wreath((0, -.22, 2.5), .27, .15, .8)


def tree():
    """A real fir: boughs in rings, thinning to the top, hung with everything the house owns."""
    cyl("trunk", .05, 2.4, wood("#5b3a24", "log"), (0, 0, 1.3), r2=.012, segs=10)
    lathe("core", [(.42, .5), (.3, 1.1), (.16, 1.9), (0, 2.7)], mat("felt__core", "#1c3622", 1.0), segs=14, angle=180)
    lathe("pot", [(0, 0), (.24, 0), (.3, .26), (.32, .28), (.3, .3), (0, .3)], mat("plaid_red__pot", "#ffffff", .9))
    rnd = random.Random(4)
    spots, R = [], lambda z: .98 * max(0, (2.82 - z) / 2.42) ** .88 + .035
    for i in range(15):
        z = .42 + i * .157
        r = R(z)
        n = max(5, int(19 * r + 4))
        for k in range(n):
            a = (k + rnd.uniform(-.25, .25)) * math.tau / n + i * 1.1
            d = np.array([math.cos(a), math.sin(a), rnd.uniform(.05, .3) + (.5 if i > 12 else 0)])
            L = r * rnd.uniform(.88, 1.1)
            spots.append(((0, 0, z), d, (rnd.uniform(-.25, .25), rnd.uniform(-.25, .25), 1), L, L * .72 + .06, L * rnd.uniform(.28, .42)))
    spots += [((0, 0, 2.5), (math.cos(a) * .25, math.sin(a) * .25, 1), (math.cos(a), math.sin(a), 0), .32, .2, 0) for a in (0, 2.1, 4.2)]
    boughs("fir", spots, FIR(), lambda p: (p[0], p[1], .35 * math.hypot(p[0], p[1]) + .1))
    cols, g = ["#b3222c", "#d29a35", "#e9e2d2", "#2f6596"], mat("gold", "#dba645", .26, 1.0)
    for i in range(44):  # baubles, hanging off the ends on little gold caps
        z = .42 + (i + .5) / 44 * 2.15
        a, r = i * 2.39996, R(z) * .94
        x, y, q = r * math.cos(a), r * math.sin(a), rnd.uniform(.045, .068)
        zz = z - R(z) * .27 - q
        c = cols[i % 4]
        ball("bau", q, mat("bauble" + c.strip("#"), c, .12, .55 if i % 4 != 2 else .0), (x, y, zz), u=18, v=12)
        cyl("cap", q * .24, q * .3, g, (x, y, zz + q * 1.02), bevel=0, segs=10)
    for i in range(58):
        z = .45 + i / 58 * 2.1
        a, r = i * 1.93 + .7, R(z) * .97
        bulb((r * math.cos(a), r * math.sin(a), z - R(z) * .2), i, .024)
    beads = [(R(.6 + t * 1.9) * .99 * math.cos(t * 26), R(.6 + t * 1.9) * .99 * math.sin(t * 26), .6 + t * 1.9 - R(.6 + t * 1.9) * .24 - .05 * abs(math.sin(t * 90))) for t in np.linspace(0, 1, 190)]
    for q in beads:
        ball("bd", .013, g, q, u=6, v=4)
    for i in range(7):
        z = .7 + i * .27
        a = i * 2.2 - 1.6
        bow((R(z) * math.cos(a) * .98, R(z) * math.sin(a) * .98, z - R(z) * .22), mat("ribbon__red", "#a8242f", .42), .62, True, (math.cos(a), math.sin(a), 0))
    st = mat("starglow", "#ffd863", .3, .2, 2.2)
    out = [(.2 * (1 if i % 2 == 0 else .42) * math.sin(i * math.pi / 5), .2 * (1 if i % 2 == 0 else .42) * math.cos(i * math.pi / 5)) for i in range(11)]
    for s in LR:
        rows = [[(x, 0, 2.93 + z) for x, z in out], [(0, s * .055, 2.93)] * 11]
        sheet("star", rows if s < 0 else rows[::-1], st, lambda i, j: (i, j), 10)
    present(-.6, -.5, 0, .36, .3, .34, "#c4242b", "#f1dfb6", .2)
    present(.55, -.52, 0, .3, .42, .3, "#3d6fb3", "#a8242f", -.3)
    present(.0, -.78, 0, .42, .2, .3, "#e0a93f", "#a8242f", .08)
    present(-.2, -.95, 0, .24, .16, .2, "#2f7d5a", "#d29a35", -.25)


def sofa():
    """Deep, squashy and older than the kids."""
    p, w = mat("plaid_red__sofa", "#ffffff", .95), wood("#5b3a24", "log")
    pipe = mat("canvas__pipe", "#7d1f26", .9)
    box("base", (2.24, .9, .26), p, (0, .02, .31), bevel=.03)
    for s in LR:
        pillow("seat", .99, .86, .3, p, (s * .485, -.07, .53), piping=pipe)
        pillow("bk", 1.0, .72, .36, p, (s * .485, .29, .9), (Q - .16, 0, 0), pipe, tufts=((-.45, .1), (.45, .1), (0, .1)))
        for u in (-.45, 0, .45):
            ball("tb", .018, pipe, (s * .485 + u * .5, .165, .94), (1, .5, 1), u=10, v=7)
        box("arm", (.24, .92, .44), p, (s * 1.11, .0, .44), bevel=.03)
        cyl("roll", .165, .95, p, (s * 1.13, .0, .69), (Q, 0, 0), bevel=.03, segs=30)
        cyl("face", .13, .02, pipe, (s * 1.13, -.478, .69), (Q, 0, 0), bevel=.006, segs=26)
        tube("pp", [(s * 1.13 + .166 * math.cos(a), -.475, .69 + .166 * math.sin(a)) for a in np.linspace(0, math.tau, 13)], .009, pipe, res=2)
        for y in (-.34, .36):
            lathe("ft", [(0, 0), (.028, 0), (.04, .05), (.028, .09), (.05, .15), (.05, .19), (0, .19)], w, (s * 1.02, y, 0), segs=18)
    box("back", (2.2, .22, .86), p, (0, .42, .62), (-.1, 0, 0), .05)
    pillow("cu", .46, .46, .2, mat("knit__cushion", "#d59c3c", .95), (-.74, .02, .86), (Q - .32, .1, .12), mat("knit__piping", "#b5792a", .95), 14)
    pillow("cu2", .44, .44, .2, mat("quilt__cushion", "#ffffff", .95), (.76, .02, .85), (Q - .3, -.12, -.12), pipe, 14)


def armchair():
    """Grandad's wing chair, with buttons."""
    p, w = mat("velvet__armchair", "#2f6a5f", .85), wood("#5b3a24", "log")
    pipe = mat("velvet__pipe", "#1f4a42", .85)
    box("base", (1.0, .84, .26), p, (0, .02, .33), bevel=.03)
    pillow("seat", .78, .8, .3, p, (0, -.08, .54), piping=pipe)
    t = [(-.5, .55), (0, .55), (.5, .55), (-.25, .12), (.25, .12), (-.5, -.3), (0, -.3), (.5, -.3)]
    pillow("bk", .84, 1.05, .34, p, (0, .27, .98), (Q - .14, 0, 0), pipe, 22, .02, t)
    for u, v in t:
        ball("tb", .02, pipe, (u * .42, .15 + v * .06, .98 + v * .52), (1, .5, 1), u=10, v=7)
    box("back", (.92, .2, 1.2), p, (0, .4, .92), (-.1, 0, 0), .06)
    for s in LR:
        box("arm", (.17, .84, .4), p, (s * .47, .0, .46), bevel=.03)
        cyl("roll", .125, .86, p, (s * .485, .0, .68), (Q, 0, 0), bevel=.03, segs=26)
        cyl("face", .095, .02, pipe, (s * .485, -.434, .68), (Q, 0, 0), bevel=.006, segs=24)
        clay.body("wing", clay.blend(.05, clay.slab((s * .455, .26, 1.12), (.055, .2, .3), .045, (-.1, 0, s * -.12)), clay.ball((s * .46, .16, 1.24), .09, (.7, 1, 1.4))), p, .018, 1800)
        for y in (-.32, .36):
            lathe("ft", [(0, 0), (.026, 0), (.04, .06), (.028, .1), (.046, .17), (.046, .2), (0, .2)], w, (s * .4, y, 0), segs=18)


def bookshelf():
    w = wood("#8a5230", "walnut")
    box("bk", (1.5, .05, 2.2), w, (0, .2, 1.1), bevel=.01)
    for x in (-.74, .74):
        box("sd", (.07, .45, 2.2), w, (x, 0, 1.1), bevel=.015)
    rnd = random.Random(3)
    cols = ["#a33a35", "#2f6f5e", "#d9a441", "#3f5f92", "#e8dcc0", "#8a4f7d", "#c96f3b"]
    for i in range(5):
        z = .05 + i * .53
        box("sh", (1.5, .45, .06), w, (0, 0, z), bevel=.012)
        if i == 4:
            break
        x = -.66
        while x < .52:
            t, h = rnd.uniform(.05, .1), rnd.uniform(.28, .42)
            if rnd.random() < .12:
                ball("orn", .09, mat("bauble3f7fc0", "#3f7fc0", .12, .35), (x + .1, -.02, z + .12))
                x += .24
                continue
            c = rnd.choice(cols)
            box("bo", (t, .28, h), mat("felt__book" + c.strip("#"), c, .8), (x + t / 2, .02, z + .03 + h / 2), (0, rnd.choice([0, 0, 0, .12]), 0), .008, 2)
            x += t + .012


def lamp():
    b = mat("brass", "#b98a45", .3, .8)
    lathe("ba", [(0, 0), (.2, 0), (.2, .03), (.04, .07), (.022, .12), (.022, 1.5), (0, 1.5)], b)
    lathe("sh", [(.3, 1.38), (.2, 1.78), (.19, 1.78), (.29, 1.38)], mat("lampshade", "#ffe2a6", .8, 0, 1.6))
    ring("tr", .3, 1.385, .014, mat("felt__trim", "#c4242b", .9))


def picture():
    box("f", (.78, .06, .62), wood("#8a5230", "walnut"), (0, 0, 0), bevel=.02)
    box("m", (.66, .065, .5), mat("felt__mount", "#f4ead2", .9), (0, -.006, 0), bevel=.004)
    box("sky", (.54, .07, .38), mat("pic_sky", "#7fb2d6", .8), (0, -.009, 0), bevel=.002)
    ball("hill", .22, mat("pic_hill", "#f4f7fa", .8), (-.06, -.04, -.16), (1.1, .06, .45))
    lathe("tr", [(.09, 0), (0, .24)], mat("pic_tree", "#2c5a41", .8), (.12, -.045, -.1), segs=16, scale=(1, .1, 1))


def curtain(d, c, z0=.82, z1=-.8, wide=.42, tie=.0, y=-.1):
    """Heavy cloth in pleats, held back by a tie."""
    rows, n = [], 25
    for i in range(n):
        z = z0 + (z1 - z0) * i / (n - 1)
        k = math.exp(-((z - tie) / .22) ** 2)
        w, row = wide * (1 - .62 * k) * (1 + .12 * (z0 - z)), []
        for j in range(49):
            u = j / 48
            row.append((d * (.6 + .24 * k + (u if d > 0 else u) * w), y + (.036 * (1 - .4 * k)) * math.sin(u * math.tau * 6 + .6 * math.sin(z * 4)) - .04 * k * math.sin(u * math.pi), z))
        rows.append(row if d < 0 else row[::-1])
    sheet("cu", rows, c, lambda i, j: (j * .018, -i * (z0 - z1) / (n - 1)), 80)


def window():
    """Inside window: frosty panes, curtains, a little snow on the sill."""
    w = mat("paintwood", "#efe6d2", .5)
    box("gl", (1.3, .04, 1.3), mat("night_glass", "#24406e", .1, 0, .35), (0, .04, 0), bevel=0)
    for x in (-.67, 0, .67):
        box("v", (.08 if x else .045, .1, 1.4), w, (x, 0, 0), bevel=.012)
    for z in (-.67, 0, .67):
        box("h", (1.42, .1, .08 if z else .045), w, (0, 0, z), bevel=.012)
    box("sill", (1.6, .26, .06), w, (0, -.08, -.74), bevel=.02)
    box("apron", (1.44, .05, .1), w, (0, -.01, -.82), bevel=.01)
    s = mat("snow__cap", "#ffffff", .9)
    for x, z, r in ((-.55, -.63, .13), (-.3, -.63, .08), (.52, -.63, .12), (-.58, .04, .06), (.1, .04, .07), (.6, .04, .05)):
        ball("fr", r, s, (x, .02, z), (1.6, .1, .55))
    c = mat("canvas__curtain", "#9c2b32", .95)
    for d in LR:
        curtain(d, c)
        tube("ti", [(d * .8, -.15, .02), (d * .93, -.18, -.02), (d * 1.02, -.12, .04)], .016, gold(), res=2)
        ball("fin", .045, mat("brass", "#b98a45", .3, 1.0), (d * 1.16, -.1, .86))
        for k in range(6):
            tube("rg", [(d * (.62 + k * .08), -.135, .86), (d * (.62 + k * .08), -.1, .895), (d * (.62 + k * .08), -.065, .86), (d * (.62 + k * .08), -.1, .825)], .006, mat("brass", "#b98a45", .3, 1.0), res=1)
    tube("rod", [(-1.15, -.1, .86), (1.15, -.1, .86)], .02, mat("brass", "#b98a45", .3, 1.0), res=3)


def rug():
    for i, (r, c) in enumerate(((1.0, "#a8353a"), (.84, "#f0dfbd"), (.68, "#2f6f5e"), (.5, "#f0dfbd"), (.34, "#a8353a"))):
        cyl("r", r, .03 + i * .006, mat("knit__rug%d" % i, c, .95), (0, 0, .015 + i * .003), bevel=.01, segs=48).scale = (1.35, .8, 1)


def garland():
    """Two metres of fir, lights and berries for the top of a wall."""
    pts = [(-1, 0, 0), (-.5, 0, -.16), (0, 0, -.21), (.5, 0, -.16), (1, 0, 0)]
    garland_of("g", pts, .13, FIR(), .045, 5, 2)
    for i in range(9):
        t = i / 8 * 1.84 - .92
        bulb((t, -.085, -.21 * (1 - t * t) - .02), i, .022)
    for i in range(12):
        t = i / 11 * 1.8 - .9
        ball("br", .015, mat("berry", "#b3222c", .25), (t + .03, -.08, -.21 * (1 - t * t) + .035), u=8, v=6)
    bow((-1, -.09, .0), mat("ribbon__red", "#a8242f", .42), .85)


# ---------------------------------------------------------------- kitchen
def counter():
    c, t = mat("paintwood_green", "#6f9c86", .55), wood("#c08a52", "butcher")
    box("b", (3.0, .75, .82), c, (0, 0, .46), bevel=.02)
    box("k", (3.0, .7, .08), mat("soot", "#1c1513", .95), (0, .02, .04), bevel=0)
    box("t", (3.12, .85, .08), t, (0, 0, .91), bevel=.025)
    for i in range(4):
        x = -1.12 + i * .75
        if i == 2:
            box("ov", (.66, .04, .56), mat("oven", "#e9e3d6", .3), (x, -.385, .45), bevel=.02)
            box("og", (.46, .045, .26), mat("ovenglow", "#ff9b45", .4, 0, 1.3), (x, -.39, .42), bevel=.02)
            tube("oh", [(x - .24, -.44, .66), (x + .24, -.44, .66)], .016, mat("brass", "#b98a45", .3, .8))
            continue
        box("d", (.66, .035, .64), mat("paintwood_green2", "#7fae96", .55), (x, -.385, .46), bevel=.02)
        ball("kn", .03, mat("brass", "#b98a45", .3, .8), (x + .24, -.42, .56))
    box("sk", (.6, .46, .03), mat("tin", "#9fb4c4", .35, .7), (-1.1, 0, .945), bevel=.01)
    box("ski", (.5, .36, .02), mat("tin_in", "#6d7f8c", .5, .5), (-1.1, 0, .96), bevel=.01)
    tube("tap", [(-1.1, .24, .95), (-1.1, .24, 1.2), (-1.1, .12, 1.26), (-1.1, .02, 1.18)], .022, mat("brass", "#b98a45", .3, .8))
    lathe("jar", [(0, .95), (.1, .95), (.11, 1.12), (.08, 1.17), (.08, 1.2), (0, 1.22)], mat("jar", "#d9573f", .3), (-.45, .15, 0))
    lathe("jar2", [(0, .95), (.085, .95), (.09, 1.06), (.06, 1.1), (.06, 1.13), (0, 1.15)], mat("jar2", "#e8b64c", .3), (-.22, .17, 0))
    ring("gb", 0.0001, 0, .0001, c)
    ball("gm", .07, mat("felt__ginger", "#b8702f", .9), (1.25, -.05, 1.12), (1, .4, 1))
    tube("gb1", [(1.13, -.05, 1.0), (1.25, -.05, 1.06), (1.37, -.05, 1.0)], .032, mat("felt__ginger", "#b8702f", .9))


def shelf():
    w = wood("#c08a52", "butcher")
    for z in (0, .5):
        box("s", (2.2, .32, .05), w, (0, 0, z), bevel=.015)
        for i in range(6):
            x = -.92 + i * .37
            if (i + int(z * 2)) % 3 == 0:
                cyl("pl", .15, .02, mat("plate", "#f7f1e4", .25), (x, .08, z + .18), (Q - .2, 0, 0), bevel=.006)
                cyl("pl2", .09, .022, mat("plate_b", "#5b86b8", .25), (x, .074, z + .18), (Q - .2, 0, 0), bevel=.006)
            else:
                c = ["#d9573f", "#e8b64c", "#6f9c86", "#f7f1e4"][i % 4]
                lathe("mg", [(0, .025), (.065, .025), (.07, .14), (.062, .14), (.058, .04), (0, .04)], mat("mug" + c.strip("#"), c, .3), (x, -.02, z), segs=20)
                tube("hn", [(x + .065, -.02, z + .12), (x + .115, -.02, z + .1), (x + .065, -.02, z + .05)], .011, mat("mug" + c.strip("#"), c, .3))
    for s in (-1, 1):
        box("br", (.04, .3, .55), w, (s * .95, .02, .2), bevel=.01)


def fridge():
    c = mat("fridge", "#f0d9a8", .3)
    box("b", (.95, .8, 1.95), c, (0, 0, 1.0), bevel=.12, segs=6)
    box("gap", (.97, .02, .025), mat("soot", "#1c1513", .95), (0, -.4, 1.42), bevel=0)
    for z in (1.25, 1.58):
        tube("h", [(-.36, -.42, z - .1), (-.36, -.47, z), (-.36, -.42, z + .1)], .02, mat("tin", "#9fb4c4", .35, .7))
    for x, z, w, h, col, r in ((.1, 1.05, .34, .26, "#fffaf0", .08), (-.05, .7, .28, .34, "#fffaf0", -.1)):
        box("dr", (w, .008, h), mat("drawing", col, .9), (x, -.408, z), (0, r, 0), .002, 1)
        ball("mag", .022, mat("jar", "#d9573f", .3), (x, -.415, z + h * .42))
    for x, z, s, col in ((.05, 1.04, .05, "#d8323a"), (.17, 1.06, .04, "#2f7d5a"), (-.08, .7, .06, "#d8323a"), (-.02, .78, .03, "#e8b64c")):
        ball("sc", s, mat("crayon" + col.strip("#"), col, .9), (x, -.411, z), (1, .06, 1.2), u=10, v=8)


def table():
    w = wood("#c08a52", "butcher")
    cyl("t", .62, .06, w, (0, 0, .7), bevel=.02, segs=40)
    cyl("cl", .5, .012, mat("plaid_green__cloth", "#ffffff", .9), (0, 0, .735), bevel=.004, segs=40)
    lathe("leg", [(0, .0), (.32, 0), (.3, .05), (.08, .1), (.06, .3), (.09, .5), (.07, .68), (0, .68)], w)
    lathe("bowl", [(0, .745), (.1, .745), (.2, .86), (.19, .865), (.1, .77), (0, .765)], mat("bowl", "#4f86c0", .25), (-.05, -.1, 0))
    cyl("milk", .17, .01, mat("milk", "#fffaf0", .2), (-.05, -.1, .835), bevel=0)
    rnd = random.Random(8)
    for i in range(18):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(.02, .15)
        c = ["#e8a13c", "#d8323a", "#53a86a"][i % 3]
        ring("lo", .018, 0, .009, mat("loop" + c.strip("#"), c, .8), segs=12).location = (-.05 + r * math.cos(a), -.1 + r * math.sin(a), .848)
    box("cb", (.24, .1, .36), mat("cerealbox", "#e7552f", .7), (.32, .15, .92), (0, 0, .3), .012)
    ball("cbs", .08, mat("cerealstar", "#ffd863", .7), (.305, .095, .95), (1, .1, 1), (0, 0, .3))


def chair():
    w = wood("#a8693a", "oak")
    box("s", (.46, .44, .06), w, (0, 0, .46), bevel=.025)
    box("cu", (.4, .38, .07), mat("knit__seat", "#c4242b", .95), (0, 0, .51), bevel=.03, segs=4)
    for x in (-.18, .18):
        for y in (-.17, .17):
            tube("l", [(x, y, .45), (x * 1.15, y * 1.15, 0)], .026, w)
        tube("b", [(x, .19, .46), (x * 1.05, .26, 1.05)], .026, w)
    for z in (.72, .88, 1.02):
        box("r", (.4, .035, .075), w, (0, .225 + (z - .72) * .1, z), bevel=.015)


def milk_cookies():
    cyl("pl", .2, .025, mat("plate", "#f7f1e4", .25), (0, 0, .015), bevel=.01)
    for x, y, z in ((-.07, -.02, .045), (.06, .04, .045), (0, -.05, .085)):
        cyl("ck", .085, .035, mat("felt__cookie", "#c98a45", .9), (x, y, z), bevel=.012, segs=20)
        for k in range(4):
            ball("ch", .014, mat("choc", "#4a2a18", .5), (x + .045 * math.cos(k * 1.7), y + .045 * math.sin(k * 1.7), z + .018), u=8, v=6)
    lathe("gl", [(0, 0), (.062, 0), (.075, .22), (.068, .22), (.058, .015), (0, .015)], mat("glass", "#dff0f7", .05), (.27, 0, 0), segs=24)
    cyl("mk", .06, .15, mat("milk", "#fffaf0", .2), (.27, 0, .09), r2=.066, bevel=0)


# ---------------------------------------------------------------- bedroom and playroom
def bed():
    w = wood("#a9713f", "butcher")
    box("f", (2.1, 1.02, .16), w, (0, 0, .3), bevel=.02)
    for x, h in ((-1.05, 1.15), (1.05, .72)):
        box("hb", (.055, 1.0, h - .12), w, (x, 0, h / 2 + .06), bevel=.02)
        box("cap", (.09, 1.1, .06), w, (x, 0, h + .02), bevel=.02)
        for y in (-.52, .52):
            lathe("po", [(0, 0), (.04, 0), (.05, .1), (.04, .16), (.052, .22), (.05, h - .06), (.036, h), (.05, h + .05), (.062, h + .11), (.045, h + .17), (0, h + .19)], w, (x, y, 0), segs=20)
    box("m", (1.98, .94, .2), mat("canvas__sheet", "#f4ecdc", .95), (0, 0, .48), bevel=.05, segs=5)
    rows, sag = [], random.Random(3)
    N = 61
    for i in range(33):  # a patchwork quilt, thrown on by somebody in a hurry
        x, row = -.44 + i * .0455, []
        for j in range(N):
            t = (j / (N - 1) - .5) * 1.72
            drop = max(0, abs(t) - .49)
            y = math.copysign(min(abs(t), .49) + (.03 + .022 * math.sin(x * 15 + math.copysign(1, t))) * min(1, drop * 6) + drop * .1, t)
            row.append((x + .02 * math.sin(t * 5), y, .655 - drop * .98 - .05 * min(1, drop * 14) * (drop > 0) + .016 * math.sin(x * 9 + t * 7) + .012 * math.sin(x * 23 - t * 13) - (.03 if i in (0, 32) else 0)))
        rows.append(row)
    sheet("q", rows[::-1], mat("quilt__bed", "#ffffff", .95), lambda i, j: (-i * .0455, j * .029), 70)
    box("fold", (.24, 1.12, .035), mat("canvas__sheet", "#f4ecdc", .95), (-.42, 0, .675), bevel=.016)
    pillow("pi", .46, .76, .24, mat("canvas__pillow", "#fbf5e8", .95), (-.77, 0, .69), (0, -.14, .05), mat("canvas__pipe2", "#c9b48a", .9))


def nightstand():
    w = wood("#c08a52", "butcher")
    box("b", (.5, .42, .5), w, (0, 0, .27), bevel=.03)
    box("d", (.4, .03, .17), wood("#a8693a", "oak"), (0, -.21, .33), bevel=.015)
    ball("k", .024, mat("brass", "#b98a45", .3, .8), (0, -.235, .33))
    lathe("lb", [(0, .52), (.09, .52), (.06, .58), (.02, .62), (.02, .74), (0, .74)], mat("jar", "#d9573f", .3))
    lathe("ls", [(.15, .7), (.09, .9), (.085, .9), (.145, .7)], mat("lampshade", "#ffe2a6", .8, 0, 1.6))


def toyshelf():
    w = mat("paintwood", "#f3ead8", .5)
    for z in (.04, .5, .96):
        box("s", (1.7, .42, .06), w, (0, 0, z), bevel=.015)
    for x in (-.84, 0, .84):
        box("v", (.06, .42, .98), w, (x, 0, .5), bevel=.015)
    cols = ["#d8323a", "#3f7fc0", "#e8b64c", "#53a86a"]
    for i, (x, z) in enumerate(((-.6, .16), (-.42, .16), (-.51, .33), (.25, 1.08), (.42, 1.08))):
        box("bl", (.17, .17, .17), mat("wood__block%d" % (i % 4), cols[i % 4], .5), (x, -.02, z), (0, 0, i * .3), .02)
    ball("bal", .16, mat("ball_a", "#d8323a", .3), (.45, 0, .23))
    ring("bst", .15, .23, .02, mat("plate", "#f7f1e4", .25)).location = (.45, 0, 0)
    lathe("rk", [(0, .53), (.09, .53), (.1, .7), (.08, .82), (0, .93)], mat("plate", "#f7f1e4", .25), (-.45, 0, 0), segs=20)
    for k in range(3):
        a = k * math.tau / 3
        box("fin", (.09, .02, .1), mat("ball_a", "#d8323a", .3), (-.45 + .11 * math.cos(a), .11 * math.sin(a), .58), (0, 0, a), .008)
    box("bus", (.36, .18, .17), mat("bus", "#e8a13c", .35), (.42, -.02, .66), bevel=.04)
    for x in (.3, .54):
        cyl("wh", .045, .2, mat("leather", "#221d1f", .35), (x, -.02, .575), (Q, 0, 0))
    ring("rg", .1, 1.03, .03, mat("rg1", "#53a86a", .4)).location = (-.5, 0, 0)
    ring("rg2", .075, 1.08, .028, mat("rg2", "#e8b64c", .4)).location = (-.5, 0, 0)
    ring("rg3", .05, 1.13, .026, mat("rg3", "#d8323a", .4)).location = (-.5, 0, 0)


def tent():
    """Blanket teepee with a string of lights."""
    c = mat("quilt__tent", "#ffffff", .95)
    lathe("t", [(.8, .02), (.76, .02), (.1, 1.72), (.08, 1.72)], c, segs=7, angle=20)
    lathe("in", [(.72, .015), (.2, 1.3)], mat("felt__tent_in", "#e9c98e", .95), segs=7, angle=20)
    box("door", (.5, .4, .95), mat("tentdark", "#5b3a2a", .95, 0, .1), (0, -.55, .45), (-.42, 0, 0), .14, 5)
    for k in range(4):
        a = k * math.tau / 4 + .4
        tube("p", [(.06 * math.cos(a), .06 * math.sin(a), 1.6), (-.16 * math.cos(a), -.16 * math.sin(a), 1.98)], .022, wood("#c08a52", "butcher"))
    for i in range(9):
        t = i / 8
        bulb((-.5 + t, -.62 + .0 * t, 1.05 - .22 * (1 - (2 * t - 1) ** 2) + .06), i, .032)
    box("pil", (.5, .4, .14), mat("knit__cushion", "#e9b54d", .95), (.0, -.95, .08), (0, 0, .3), .06, 5)


def horse():
    """Carved, painted and ridden bald in places."""
    f, r, th = mat("paintwood_horse", "#d8b27a", .5), mat("paintwood_red", "#b92c33", .45), mat("leather__saddle", "#7a2a2a", .45)
    b = clay.blend(.07, clay.ball((0, 0, .62), .185, (1.6, .8, .92)), clay.limb([(.22, 0, .7), (.34, 0, .86), (.4, 0, .98)], [.13, .095, .08]), clay.limb([(.38, 0, .99), (.5, 0, .96), (.6, 0, .92)], [.085, .066, .055]))
    b = clay.blend(.02, b, *[clay.limb([(.39, s * .04, 1.05), (.385, s * .055, 1.13)], [.026, .008]) for s in LR], *[clay.limb([(x, s * .1, .56), (x * 1.3, s * .125, .34), (x * 1.5, s * .15, .13)], [.075, .045, .04]) for x in (-.2, .2) for s in LR])
    clay.body("b", b, f, .015, 6000)
    for x in (-.3, .3):
        for s in LR:
            box("hf", (.1, .07, .05), mat("paintwood_dark", "#3a2a22", .5), (x, s * .15, .105), bevel=.01)
        cyl("bar", .02, .36, r, (x, 0, .075), (Q, 0, 0), bevel=0, segs=12)
    for s in LR:
        rows = []
        for i in range(21):
            t = i / 20 * 2 - 1
            z = .025 + .17 * t * t
            rows.append([(t * .68, s * .16 + a, z + c) for a, c in ((-.02, 0), (.02, 0), (.02, .05), (-.02, .05))])
        sheet("rk", rows, r, lambda i, j: (i * .07, j * .04), 40, True)
        ball("e", .02, mat("eye_black", "#0d0a09", .05), (.47, s * .068, 1.0), (1, .6, 1.1))
        clay.strap("rein%d" % s, b, (.52, 0, .95), (1, 0, -.3), .009, .006, th, 30, 2, .2) if s > 0 else None
        tube("rn", [(.52, s * .066, .95), (.36, s * .12, .88), (.12, s * .1, .86)], .008, th, res=1)
    clay.body("sd", clay.meet(.004, clay.grow(b, .018), clay.slab((-.02, 0, .8), (.14, .3, .2), .03), clay.side((0, 0, .6), (0, 0, -1))), th, .011, 1600)
    m = mat("fur__mane", "#5a3820", .95)
    clay.body("mn", clay.limb([(.4, 0, 1.12), (.33, 0, 1.02), (.23, 0, .9), (.13, 0, .8)], [.028, .034, .034, .025]), m, .013, 600)
    clay.body("tl", clay.limb([(-.29, 0, .7), (-.42, 0, .66), (-.47, 0, .5), (-.44, 0, .36)], [.022, .034, .034, .01]), m, .013, 500)


def train():
    """Drives along +X."""
    r, g, y, k = mat("train_red", "#cf3a36", .3), mat("train_green", "#2f7d5a", .3), mat("train_yellow", "#efbd48", .3), mat("leather", "#221d1f", .35)
    side = (0, Q, 0)
    box("ch", (.95, .4, .1), k, (0, 0, .17), bevel=.02)
    cyl("bo", .17, .56, g, (.14, 0, .4), side, bevel=.03)
    for x in (-.02, .26):
        cyl("bd", .177, .035, y, (x, 0, .4), side, bevel=.006)
    cyl("fr", .15, .05, k, (.43, 0, .4), side)
    ball("li", .065, mat("headlight", "#fff0b8", .2, 0, 4.0), (.46, 0, .43), (.6, 1, 1))
    box("cab", (.34, .4, .46), r, (-.29, 0, .45), bevel=.03)
    box("wn", (.18, .42, .17), mat("cabglow", "#ffd98a", .4, 0, 1.2), (-.29, 0, .53), bevel=.02)
    box("rf", (.44, .5, .06), y, (-.29, 0, .71), bevel=.025)
    lathe("st", [(0, .5), (.05, .5), (.045, .66), (.085, .74), (.07, .75), (.03, .68), (0, .68)], r, (.3, 0, 0), segs=20)
    ball("dm", .06, y, (.08, 0, .58))
    lathe("cow", [(.2, .05), (.1, .22)], r, (.42, 0, 0), segs=4, scale=(.7, 1, 1))
    for x, w in ((-.3, .13), (.0, .1), (.24, .1)):
        for s in (-1, 1):
            cyl("wh", w, .05, r, (x, s * .21, w), (Q, 0, 0), bevel=.01, segs=22)
            cyl("hb", w * .4, .06, y, (x, s * .215, w), (Q, 0, 0), bevel=.006, segs=14)
    # one wagon full of toys behind
    box("wg", (.62, .4, .08), k, (-.95, 0, .17), bevel=.02)
    box("wb", (.6, .4, .22), mat("train_blue", "#3f7fc0", .3), (-.95, 0, .32), bevel=.03)
    ball("t1", .11, mat("ball_a", "#d8323a", .3), (-1.08, 0, .47))
    ball("t2", .1, y, (-.86, .05, .47))
    box("t3", (.13, .13, .13), g, (-.76, -.08, .48), (0, .3, .4), .015)
    tube("cp", [(-.62, 0, .18), (-.45, 0, .18)], .02, mat("brass", "#b98a45", .3, .8))
    for x in (-1.12, -.78):
        for s in (-1, 1):
            cyl("wh", .09, .05, r, (x, s * .21, .09), (Q, 0, 0), bevel=.01, segs=20)


def track():
    """One metre of wooden track."""
    w = wood("#c08a52", "butcher")
    for i in range(5):
        box("s", (.09, .56, .035), wood("#8a5230", "walnut"), (-.4 + i * .2, 0, .018), bevel=.008)
    for y in (-.19, .19):
        box("r", (1.0, .045, .05), w, (0, y, .055), bevel=.01)


# ---------------------------------------------------------------- house parts
def ext_window():
    """Outside window, lit from within, with shutters and a snowy sill."""
    w = mat("paintwood", "#efe6d2", .5)
    box("gl", (1.0, .04, 1.15), mat("warm_glass", "#ffc566", .4, 0, 1.7), (0, .03, 0), bevel=0)
    for x in (-.52, 0, .52):
        box("v", (.09 if x else .04, .12, 1.26), w, (x, 0, 0), bevel=.014)
    for z in (-.6, .02, .6):
        box("h", (1.14, .12, .09 if abs(z) > .1 else .04), w, (0, 0, z), bevel=.014)
    box("si", (1.3, .28, .07), w, (0, -.07, -.68), bevel=.02)
    box("hd", (1.3, .2, .08), w, (0, -.03, .69), bevel=.02)
    snowy("sn", [((x, -.09, -.62), .13, (1.9, .9, .5 + .12 * math.sin(x * 9))) for x in (-.5, -.25, 0, .25, .5)], -.645)
    snowy("sn2", [((x, -.03, .74), .1, (1.9, 1, .5)) for x in (-.5, -.2, .15, .45)], .73)
    sh = mat("paintwood_shutter", "#2c5f52", .6)
    for d in LR:
        for x in (-.15, .15):
            box("st", (.06, .05, 1.24), sh, (d * .78 + x, 0, 0), bevel=.01)
        for z in (-.59, 0, .59):
            box("rl", (.3, .05, .06), sh, (d * .78, 0, z), bevel=.01)
        for k in range(15):
            z = -.52 + k * .0745
            if abs(z) > .035:
                box("sl", (.25, .012, .07), sh, (d * .78, 0, z), (.6, 0, 0), .002, 1)
        box("hg", (.05, .02, .03), mat("iron", "#25231f", .5, .8), (d * .6, -.05, .4), bevel=.003)
    wreath((0, -.12, .06), .19, .12, .6)


def door():
    d, w = mat("paintwood_door", "#97262e", .5), mat("paintwood", "#efe6d2", .5)
    for s in LR:
        box("j", (.16, .2, 2.2), w, (s * .6, 0, 1.1), bevel=.02)
        box("jb", (.19, .23, .24), w, (s * .6, 0, .16), bevel=.02)
    box("l", (1.5, .26, .16), w, (0, -.02, 2.27), bevel=.03)
    box("l2", (1.6, .32, .05), w, (0, -.03, 2.37), bevel=.02)
    box("d", (1.05, .08, 2.12), d, (0, .02, 1.08), bevel=.02)
    for x in (-.24, .24):
        for z, h in ((.5, .62),):
            for dx, dz, a, b in ((0, h / 2, .38, .03), (0, -h / 2, .38, .03), (.175, 0, .03, h), (-.175, 0, .03, h)):
                box("m", (a, .03, b), d, (x + dx, -.03, z + dz), bevel=.012)
            box("p", (.27, .03, h - .1), d, (x, -.03, z), bevel=.03)
        box("p2", (.36, .1, .42), mat("warm_glass", "#ffc566", .4, 0, 1.7), (x, .005, 1.72), bevel=.0)
        box("mu", (.025, .11, .42), d, (x, .0, 1.72), bevel=.004)
        box("mu", (.36, .11, .025), d, (x, .0, 1.72), bevel=.004)
    br = mat("brass", "#b98a45", .3, 1.0)
    ball("kn", .045, br, (.42, -.09, 1.02))
    cyl("rs", .05, .015, br, (.42, -.03, 1.02), (Q, 0, 0), bevel=.004)
    box("mail", (.26, .015, .07), br, (0, -.03, .98), bevel=.006)
    wreath((0, -.09, 1.38), .25, .16, 1.05)
    st = mat("stone", "#978c7c", .85)
    box("st1", (1.7, .9, .14), st, (0, -.5, .0), bevel=.035)
    box("mt", (.9, .5, .03), mat("burlap__mat", "#8d5a34", .95), (0, -.4, .085), bevel=.006)


def chimney():
    b = mat("brick__hearth", "#a05448", .9)
    box("b", (1.2, 1.0, 1.5), b, (0, 0, .75), bevel=.02)
    for z, k in ((1.4, 1.08), (1.5, 1.17), (1.59, 1.1)):
        box("t", (1.2 * k, 1.0 * k, .1), b, (0, 0, z), bevel=.02)
    box("h", (.86, .66, .04), mat("soot", "#1c1513", .95), (0, 0, 1.63), bevel=0)
    snowy("s", [((x, y, 1.66), .16, (1.35, 1, .55)) for x, y in ((-.55, -.42), (-.3, -.45), (.05, -.45), (.4, -.44), (.55, -.35), (-.56, 0), (.56, 0), (-.52, .4), (0, .44), (.52, .4))], 1.64, .03, 3600)


def eave_snow():
    """Two metres of snow hanging over a roof edge, with icicles."""
    rnd = random.Random(6)
    snowy("s", [((-1 + i * .2, -.02 + rnd.uniform(-.03, .03), rnd.uniform(-.03, .05)), .17, (1.15, 1.2, rnd.uniform(.75, 1.15))) for i in range(11)] + [((x, .25, .06), .35, (1.2, .8, .36)) for x in (-.8, -.3, .3, .8)], None, .03, 3600)
    ic = mat("ice", "#dbeef6", .05)
    for i in range(14):
        L, x = rnd.uniform(.1, .42), -.94 + i * .145 + rnd.uniform(-.03, .03)
        tube("i", [(x, -.13, -.1), (x + .004, -.13, -.11 - L * .4), (x, -.13, -.12 - L)], .024, ic, [1, .62, .05], res=2)


def roof_snow():
    """Rounded snow slab for a ridge or wall top, two metres long."""
    rnd = random.Random(12)
    snowy("s", [((-1 + i * .222, rnd.uniform(-.08, .08), 0), .28, (1, 1.25, rnd.uniform(.42, .6))) for i in range(10)], -.06, .032, 3000)


# ---------------------------------------------------------------- street
def snowman():
    """Rolled by hand, by people with small hands. The throwing arm and the nose are their own parts."""
    reset()
    k, tw, sn = mat("coal", "#1d1b1e", .7), wood("#5b3a24", "log"), mat("snow__man", "#ffffff", .9)
    f = clay.blend(.035, clay.ball((0, 0, .45), .55, (1, .95, .88)), clay.ball((0, 0, 1.12), .4, (1, .95, .92)), clay.ball((0, 0, 1.64), .29))
    parts = [clay.body("b", clay.lumpy(clay.lumpy(f, .012, 7, 3), .005, 24, 5), sn, .024, 9000)]
    rnd = random.Random(8)

    def lump(x, y, z, r):
        o = ball("c", r, k, (x, y, z), u=7, v=5)
        for v in o.data.vertices:
            v.co *= rnd.uniform(.78, 1.12)
        o.data.set_sharp_from_angle(angle=.2)
        return o
    parts += [lump(0, clay.front(f, 0, z) - .012, z, .04) for z in (1.3, 1.12, .92)]
    for d in LR:
        parts.append(lump(d * .1, clay.front(f, d * .1, 1.72) - .008, 1.72, .042))
        parts.append(tube("br", [(d * .04, clay.front(f, d * .04, 1.785) - .012, 1.79), (d * .17, clay.front(f, d * .17, 1.83) - .012, 1.835)], .014, tw, res=1))
    parts += [lump(-.11 + i * .044, clay.front(f, -.11 + i * .044, 1.56) - .004, 1.545 + (.02 if 1 <= i <= 4 else 0), .021) for i in range(6)]
    sc = mat("knit__scarf", "#2c6a4c", .95)
    parts += [clay.strap("sc", f, (0, 0, 1.4), (0, .06, 1), .075, .05, sc, 70, 5, .6, tuck=.05), clay.body("sc2", clay.creases(clay.limb([(.12, -.3, 1.42), (.2, -.42, 1.2), (.19, -.45, .95)], [.07, .072, .075]), [((.12, -.42, 1.3), (.2, -.5, 1.02), .02), ((.2, -.4, 1.32), (.26, -.48, 1.05), .02)], .02), sc, .014, 1500)]
    for i in range(6):
        parts.append(tube("fr", [(.125 + i * .026, -.46, .9), (.12 + i * .029, -.47, .8)], .011, sc, [1, .7], res=1))
    h = mat("felt__tophat", "#211e25", .95)
    parts += [lathe("ht", [(.3, 1.862), (.37, 1.87), (.375, 1.885), (.36, 1.892), (.235, 1.885), (.215, 1.93), (.2, 2.2), (.21, 2.245), (.19, 2.252), (0, 2.246)], h, segs=48), lathe("hb", [(.224, 1.895), (.227, 1.9), (.218, 1.97), (.212, 1.97)], mat("ribbon__red", "#a8242f", .42), segs=48)]
    parts += [tube("ar", [(-.36, 0, 1.2), (-.62, -.05, 1.38), (-.8, -.05, 1.32)], .024, tw, [1.2, 1, .6], res=2), tube("ar2", [(-.62, -.05, 1.38), (-.7, -.05, 1.52)], .014, tw, [1, .5], res=1), tube("ar3", [(-.7, -.05, 1.36), (-.84, -.1, 1.44)], .012, tw, [1, .5], res=1)]
    c = [tube("ns", [(0, -.27, 1.65), (0, -.45, 1.655), (0, -.62, 1.64)], .048, mat("carrot", "#d9691c", .6), [1.1, .75, .1])]
    for y, r in ((-.36, .045), (-.43, .037), (-.5, .027)):
        c.append(lathe("r", [(r - .003, -.004), (r + .002, 0), (r - .003, .004)], mat("carrot_d", "#a8490f", .7), (0, y, 1.654), (Q, 0, 0), 20))
    nose = pivot(join("Nose", c), (0, -.28, 1.65))
    arm = pivot(join("Arm", [tube("a", [(.36, 0, 1.2), (.62, -.03, 1.36), (.84, -.03, 1.52)], .026, tw, [1.2, 1, .7], res=2), tube("f", [(.78, -.03, 1.48), (.92, -.03, 1.47)], .013, tw, [1, .5], res=1), tube("f2", [(.8, -.03, 1.5), (.8, -.03, 1.64)], .013, tw, [1, .5], res=1), tube("f3", [(.84, -.03, 1.52), (.95, -.03, 1.6)], .012, tw, [1, .5], res=1)]), (.36, 0, 1.2))
    rig("snowman", [join("Body", parts), nose, arm])


def lamppost():
    k = mat("iron", "#22292a", .45, .7)
    lathe("p", [(0, 0), (.2, 0), (.2, .06), (.17, .1), (.12, .13), (.11, .3), (.13, .34), (.09, .4), (.07, .6), (.085, .64), (.055, .7), (.045, 3.05), (.08, 3.1), (.05, 3.16), (.1, 3.2), (0, 3.2)], k, segs=24)
    lathe("g", [(.1, 3.2), (.17, 3.55), (0, 3.56)], mat("lampglow", "#ffdc94", .4, 0, 5.0), segs=6, angle=20)
    for i in range(6):
        a = i * math.tau / 6
        tube("rb", [(.1 * math.cos(a), .1 * math.sin(a), 3.2), (.175 * math.cos(a), .175 * math.sin(a), 3.55)], .01, k, res=1)
    lathe("t", [(.23, 3.55), (.24, 3.57), (.06, 3.72), (.04, 3.78), (.02, 3.86), (0, 3.87)], k, segs=6, angle=20)
    snowy("s", [((0, 0, 3.68), .17, (1.1, 1.1, .6)), ((.1, 0, 3.62), .1, (1.1, 1.1, .5))], 3.6, .024, 700)
    pts = [(.07 * math.cos(i * 1.1), .07 * math.sin(i * 1.1), .75 + i * .054) for i in range(42)]
    garland_of("r", pts, .1, FIR(), .05, 4, 5)
    for i in range(2, 42, 3):
        bulb((pts[i][0] * 1.9, pts[i][1] * 1.9, pts[i][2]), i // 3, .026)
    bow((0, -.12, 2.85), mat("ribbon__red", "#a8242f", .42), 1.5)


def pine():
    """A garden fir after a night of snow."""
    cyl("t", .11, .9, wood("#5b3a24", "log"), (0, 0, .4), r2=.07, segs=12)
    lathe("core", [(.55, .6), (.36, 1.4), (.18, 2.3), (0, 3.2)], mat("felt__core", "#16301f", 1.0), segs=14, angle=180)
    rnd = random.Random(9)
    a_, b_, R = [], [], lambda z: 1.22 * max(0, (3.45 - z) / 3.05) ** .86 + .04
    for i in range(14):
        z = .5 + i * .2
        r = R(z)
        n = max(5, int(15 * r + 3))
        for k in range(n):
            a = (k + rnd.uniform(-.25, .25)) * math.tau / n + i * 1.3
            L = r * rnd.uniform(.88, 1.1)
            for out, lift, m in ((a_, .0, 1.0), (b_, .035, .95)):
                if out is b_ and rnd.random() < .18:
                    continue
                out.append(((0, 0, z + lift), (math.cos(a), math.sin(a), rnd.uniform(.0, .14)), (rnd.uniform(-.15, .15), rnd.uniform(-.15, .15), 1), L * m, L * .72 + .06, L * .42))
    for q in range(4):
        b_.append(((0, 0, 3.05), (math.cos(q * 1.57) * .3, math.sin(q * 1.57) * .3, 1), (math.cos(q * 1.57), math.sin(q * 1.57), 0), .42, .24, 0))
    nrm = lambda p: (p[0], p[1], .5 * math.hypot(p[0], p[1]) + .12)
    boughs("fir", a_, mat("fir__out", "#c9d6d2", .7), nrm)
    boughs("snow", b_, mat("fir_snow__out", "#ffffff", .85), nrm)


def fence():
    w = mat("paintwood", "#efe6d2", .5)
    for z in (.25, .55):
        box("r", (2.0, .035, .09), w, (0, .03, z), bevel=.012)
    for i in range(8):
        x = -.875 + i * .25
        rows = [[(x - .065, y, 0), (x + .065, y, 0), (x + .065, y, .76), (x, y, .86), (x - .065, y, .76)] for y in (-.035, -.0)]
        sheet("p", rows, w, lambda i, j: (j * .3, i * .05), 20, True)
        sheet("pf", [[rows[0][0], rows[0][1]], [(x - .065, -.035, .76), (x + .065, -.035, .76)], [(x - .001, -.035, .86), (x + .001, -.035, .86)]], w, lambda i, j: (i * .76, j * .13), 20)
        for z in (.25, .55):
            ball("nl", .009, mat("tin", "#bcc7cf", .28, 1.0), (x, -.037, z), (1, .5, 1), u=6, v=4)
        snowy("s", [((x, -.015, .845), .07, (1.1, .75, .62)), ((x + .02 * (i % 3 - 1), -.02, .885), .045, (1, .8, .6))], None, .02, 260)


def mailbox():
    r = mat("vinyl_red", "#ad232c", .3)
    box("p", (.1, .1, 1.0), wood("#7d4b2b", "walnut"), (0, 0, .5), bevel=.02)
    box("p2", (.06, .4, .06), wood("#7d4b2b", "walnut"), (0, .02, .95), bevel=.01)
    rows = [[(.145 * math.cos(a) if t < 1 else .145 * math.cos(a), y, 1.13 + (.145 * math.sin(a) if a >= 0 and a <= math.pi else -.12)) for t, a in [(0, a) for a in np.linspace(0, math.pi, 15)] + [(1, math.pi + .01), (1, math.tau - .01)]] for y in (-.25, -.24, .24, .25)]
    sheet("b", rows, r, lambda i, j: (i * .2, j * .04), 40, True)
    for y in (-.251, .251):
        cyl("e", .143, .012, r, (0, y, 1.13), (Q, 0, 0), bevel=.003, segs=30)
        box("e2", (.286, .012, .13), r, (0, y, 1.075), bevel=.003)
    box("fl", (.01, .05, .2), gold(), (.158, .06, 1.24), bevel=.004)
    box("fl2", (.012, .12, .06), gold(), (.158, .03, 1.32), bevel=.004)
    snowy("s", [((0, y, 1.27), .12, (1.15, 1.2, .5)) for y in (-.16, 0, .15)], 1.235, .022, 900)
    for i, (x, h) in enumerate(((-.05, .14), (.05, .1))):
        box("lt", (.13, .004, h), mat("paper__letter", "#fbf5e6", .9), (x, -.262, 1.12 + h / 2), (.12, .1 * (i * 2 - 1), 0), 0, 1)


def candycane():
    tube("c", [(0, 0, 0), (0, 0, .5), (0, 0, .95), (.1, 0, 1.18), (.28, 0, 1.18), (.36, 0, .98)], .06, mat("candy__cane", "#ffffff", .22))
    bow((0, -.07, .7), mat("ribbon__green", "#2c6a4c", .42), .8)


def bush():
    """Clipped box with a string of lights, half buried."""
    rnd = random.Random(5)
    f = clay.blend(.12, *[clay.ball((x, y, .2), r, (1.1, 1, .95)) for x, y, r in ((-.5, .0, .29), (-.2, .03, .34), (.12, -.03, .33), (.42, .02, .31))])
    clay.body("in", clay.grow(f, -.05), mat("felt__core", "#1b3524", 1.0), .04, 900)
    spots = []
    for i in range(300):
        d = np.array([rnd.gauss(0, 1), rnd.gauss(0, 1), abs(rnd.gauss(0, 1)) * .8])
        c = np.array([rnd.uniform(-.55, .47), 0, .2])
        q = clay.reach(f, c, d, .8, 120)
        n = clay._grad(f, q[None])[0]
        spots.append((q - n * .07, n + np.array([rnd.uniform(-.6, .6), rnd.uniform(-.6, .6), rnd.uniform(-.1, .6)]), (rnd.random(), rnd.random(), rnd.random()), rnd.uniform(.15, .21), .13, .01))
    boughs("lf", spots, mat("fir__out", "#c9d6d2", .7), lambda p: clay._grad(f, p[None])[0])
    snowy("s", [((x, y, .47 + rnd.uniform(-.02, .03)), .21, (1.25, 1.15, .5)) for x, y in ((-.52, 0), (-.22, .02), (.12, -.02), (.42, 0))], None, .028, 2400)
    for i in range(15):
        x = -.72 + i * .1
        q = clay.reach(f, (max(-.55, min(.47, x)), 0, .2), (x * .5, -1, .1 + .45 * math.sin(i * 1.9)), .8, 120)
        bulb((q[0], q[1] - .03, q[2]), i, .027)


def car():
    c = mat("car_paint", "#4f9a8f", .2)
    box("b", (2.5, 1.2, .48), c, (0, 0, .55), bevel=.16, segs=6)
    box("t", (1.35, 1.08, .5), c, (-.1, 0, .98), bevel=.2, segs=6)
    for y in (-.545, .545):
        box("w", (1.05, .02, .27), mat("night_glass", "#24406e", .1, 0, .35), (-.1, y, 1.0), bevel=.008)
    for x in (-.8, .8):
        for y in (-.56, .56):
            cyl("wh", .29, .2, mat("leather", "#221d1f", .35), (x, y, .29), (Q, 0, 0), bevel=.04)
            cyl("hb", .15, .22, mat("tin", "#9fb4c4", .35, .7), (x, y, .29), (Q, 0, 0), bevel=.02)
    for y in (-.38, .38):
        ball("hl", .1, mat("headlight", "#fff0b8", .2, 0, 4.0), (1.24, y, .6), (.5, 1, 1))
    s = mat("snow__cap", "#ffffff", .9)
    snowy("s", [((x, y, 1.24), .27, (1.15, 1.1, .42)) for x in (-.6, -.25, .1, .42) for y in (-.3, .3)] + [((x, y, .8), .24, (1.1, 1.2, .35)) for x in (.85, 1.05) for y in (-.3, .3)], None, .034, 3600)
    rnd = random.Random(2)
    spots = [((.45 - t * .95, 0, 1.42), (-.8, math.cos(a), math.sin(a) * .7), (0, math.cos(a + 1), math.sin(a + 1)), .34 * (1 - t) + .1, .26 * (1 - t) + .08, .03) for t in np.linspace(0, .95, 12) for a in np.linspace(0, math.tau, 8)[:-1]]
    boughs("tr", spots, FIR(), lambda p: (0, p[1], p[2] - 1.42))
    tube("tk", [(.62, 0, 1.42), (-.4, 0, 1.42)], .04, wood("#5b3a24", "log"), res=1)


def sleigh():
    r = mat("sleigh_red", "#b9252c", .25)
    box("fl", (1.9, .85, .1), r, (0, 0, .38), bevel=.04)
    for s in (-1, 1):
        box("sd", (1.7, .07, .5), r, (-.05, s * .42, .62), bevel=.03, segs=4)
        tube("trm", [(-1.05, s * .43, 1.18), (-.85, s * .43, .95), (-.3, s * .43, .88), (.4, s * .43, .9), (.95, s * .43, 1.0)], .035, gold())
        tube("rn", [(-1.1, s * .36, .06), (-.4, s * .36, .05), (.7, s * .36, .05), (1.2, s * .36, .2), (1.32, s * .36, .5), (1.15, s * .36, .62)], .04, gold())
        for x in (-.7, 0, .6):
            tube("st", [(x, s * .36, .06), (x, s * .36, .4)], .028, gold())
    box("bk", (.12, .85, .95), r, (-.95, 0, .8), (0, -.2, 0), .05, 4)
    box("fr", (.1, .85, .55), r, (.88, 0, .65), (0, .4, 0), .04, 4)
    pillow("se", .66, .8, .24, mat("velvet__seat", "#c98f34", .9), (-.1, 0, .66), piping=mat("velvet__pipe", "#8a5a1c", .85))
    present(-.62, -.15, .62, .34, .42, .34, "#3d6fb3", "#f7f3ea")
    present(-.62, .2, .7, .3, .3, .3, "#2f7d5a", "#e8b64c")
    present(-.42, 0, 1.0, .26, .22, .26, "#e0a93f", "#b3262d")
    lathe("ln", [(0, .0), (.07, .0), (.08, .16), (.05, .2), (0, .2)], mat("lampglow", "#ffdc94", .4, 0, 5.0), (1.0, 0, .95), segs=8, angle=20)


def gifts():
    present(0, 0, 0, .4, .34, .4, "#c4242b", "#f3e2b0")


gift_a = gifts


def gift_b():
    present(0, 0, 0, .34, .44, .34, "#2f7d5a", "#e8b64c")


def gift_c():
    present(0, 0, 0, .46, .26, .36, "#3d6fb3", "#f7f3ea")


def mound():
    snowy("m", [((x, 0, .02), .5, (1.2, 1.1, h)) for x, h in ((-.5, .4), (0, .62), (.45, .48))], .0, .04, 3000)


def signpost():
    w = wood("#96622f", "oak")
    box("p", (.1, .1, 1.5), w, (0, 0, .75), bevel=.02)
    for z, r in ((1.38, .02), (1.18, .05)):
        box("s", (1.15, .045, .19), w, (.1, -.07, z), (0, r, 0), .012)
    for x in (-.02, .04):
        for z in (1.38, 1.18):
            ball("nl", .012, mat("tin", "#bcc7cf", .28, 1.0), (x, -.095, z), (1, .5, 1), u=8, v=5)
    snowy("n", [((x, -.05, 1.49), .1, (1.5, .75, .55)) for x in (-.4, -.15, .15, .4, .6)], 1.475, .024, 1500)


def cookie():
    cyl("c", .5, .16, mat("felt__cookie", "#d59a52", .9), (0, 0, 0), (Q, 0, 0), bevel=.06, segs=40)
    rnd = random.Random(3)
    for i in range(9):
        a, r = i * 2.4, .1 + .035 * i
        ball("ch", .065, mat("choc", "#4a2a18", .5), (r * math.cos(a), -.08, r * math.sin(a)), (1, .6, 1), u=12, v=9)


def group(items):
    return lambda: [single(n, f) for n, f in items]


GROUPS = {
    "living": group([("fireplace", fireplace), ("tree", tree), ("sofa", sofa), ("armchair", armchair), ("bookshelf", bookshelf), ("lamp", lamp), ("picture", picture), ("window", window), ("rug", rug), ("garland", garland)]),
    "kitchen": group([("counter", counter), ("shelf", shelf), ("fridge", fridge), ("table", table), ("chair", chair), ("milk_cookies", milk_cookies), ("bed", bed), ("nightstand", nightstand), ("toyshelf", toyshelf), ("tent", tent), ("horse", horse)]),
    "traps": lambda: (group([("train", train), ("track", track), ("cookie", cookie)])(),),
    "street": lambda: (group([("ext_window", ext_window), ("door", door), ("chimney", chimney), ("eave_snow", eave_snow), ("roof_snow", roof_snow), ("lamppost", lamppost), ("pine", pine), ("fence", fence), ("mailbox", mailbox),
                              ("candycane", candycane), ("bush", bush), ("car", car), ("sleigh", sleigh), ("gift_a", gifts), ("gift_b", gift_b), ("gift_c", gift_c), ("mound", mound), ("signpost", signpost)])(), snowman()),
    "snowman": snowman,
}
if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        GROUPS[g]() if g in GROUPS else single(g, globals()[g])
