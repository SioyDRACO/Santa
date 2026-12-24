"""Second batch: new traps, gag costumes, and the clutter that makes a house feel lived in.

blender -b --factory-startup -P art_source/models_extra.py -- traps2 cosy1 cosy2 outside
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import clay  # noqa: E402
from bl import ball, bow, box, cyl, dashes, fuse, join, lathe, mat, pillow, sheet, single, strip, tube  # noqa: E402
from models_characters import ring  # noqa: E402
from models_world import BULBS, bulb, gold, group, present, snowy, wood  # noqa: E402

Q = math.pi / 2


def snow():
    return mat("snow__cap", "#ffffff", .9)


def trousers():
    """What the vacuum runs off with."""
    r, f = mat("felt__trousers", "#a51a25", .9), mat("fur__white", "#fbf4e6", .95)
    b = clay.blend(.04, clay.limb([(0, -.08, .06), (-.3, -.16, .07), (-.62, -.1, .05)], [.11, .11, .1]), clay.limb([(0, .08, .06), (-.28, .17, .08), (-.6, .22, .05)], [.11, .11, .1]), clay.ball((.02, 0, .07), .15, (1.1, 1.3, .7)))
    clay.body("t", clay.creases(b, [((-.1, -.2, .16), (-.28, -.04, .17), .02), ((-.3, -.26, .13), (-.38, -.05, .15), .018), ((-.45, -.22, .12), (-.5, -.02, .13), .015), ((-.2, .06, .17), (-.36, .28, .14), .02), ((-.45, .1, .14), (-.5, .3, .12), .015)], .02), r, .015, 4200)
    for y in (-.1, .22):
        clay.body("f", clay.ball((-.66, y, .06), .1, (.5, 1, .85)), f, .018, 600)
    strip("bl", [(.1, -.2, .13), (.18, 0, .17), (.1, .2, .13)], (0, 0, 1), .06, .012, mat("leather", "#251d1d", .34))


def bigbauble():
    """Radius 1, rolls around the Y axis. The markings make the spin easy to see."""
    r, g, w = mat("bauble_red", "#c9202b", .08, .45), mat("bauble_gold", "#f0bf4c", .15, .85), mat("bauble_white", "#fff6e6", .25)
    ball("b", 1.0, r, u=48, v=32)
    for k in range(8):
        a = k * math.tau / 8
        for y in (-.62, .62):
            q = math.sqrt(1 - y * y)
            ball("d", .1, w, (q * math.cos(a), y, q * math.sin(a)), u=12, v=8)
        for j in range(5):
            b = a + j * math.tau / 40
            z = .3 * math.sin(j * math.pi / 2.5 + .3)
            q = math.sqrt(1 - z * z)
            ball("z", .07, g, (q * math.cos(b), z, q * math.sin(b)), u=10, v=8)
    lathe("cap", [(0, .96), (.2, .96), (.22, 1.14), (.12, 1.2), (0, 1.2)], g)
    ring("lp", .09, 0, .025, g).rotation_euler = (Q, 0, 0)
    o = [q for q in bpy.data.objects if q.name.startswith("lp")][0]
    o.location = (0, 0, 1.27)


def chute():
    """Cardboard launcher taped to the wall. Opening faces -X."""
    c, i, t = mat("felt__card", "#c69a63", .95), mat("felt__card_in", "#8a6238", .95), mat("tape", "#f1e3b4", .5)
    for y in (-.62, .62):
        box("s", (1.1, .06, 1.25), c, (0, y, 0), bevel=.012)
    for z in (-.6, .6):
        box("t", (1.1, 1.3, .06), c, (0, 0, z), bevel=.012)
    box("bk", (.05, 1.2, 1.2), i, (.5, 0, 0), bevel=0)
    for z, r in ((.72, -.55), (-.72, .55)):
        box("f", (.4, 1.24, .04), c, (-.68, 0, z), (0, r, 0), .01)
    for x in (-.25, .3):
        box("tp", (.13, .02, 1.27), t, (x, -.655, 0), bevel=0)
    k = mat("crayon_red", "#d0353b", .9)
    tube("a", [(.35, -.67, .1), (-.35, -.67, .1)], .03, k)
    tube("a2", [(-.15, -.67, .3), (-.38, -.67, .1), (-.15, -.67, -.1)], .03, k)


def cookie_bite():
    """What is left of a cookie."""
    c = cyl("c", .5, .16, mat("felt__cookie", "#d59a52", .9), (0, 0, 0), (Q, 0, 0), bevel=.05, segs=40)
    cut = [ball("x", r, None, p) for r, p in ((.3, (.34, 0, .3)), (.26, (.02, 0, .46)), (.28, (.52, 0, -.04)))]
    for o in cut:
        m = c.modifiers.new("b", "BOOLEAN")
        m.operation, m.object, m.solver = "DIFFERENCE", o, "EXACT"
    bpy.ops.object.select_all(action="DESELECT")
    c.select_set(True)
    bpy.context.view_layer.objects.active = c
    bpy.ops.object.convert(target="MESH")
    for o in cut:
        bpy.data.objects.remove(o)
    for x, z in ((-.25, .1), (-.1, -.25), (-.32, -.16), (.1, -.35), (-.05, -.02)):
        ball("ch", .06, mat("choc", "#4a2a18", .5), (x, -.08, z), (1, .6, 1), u=12, v=9)
    for x, z, r in ((.33, .22, .045), (.42, .36, .03), (.24, .4, .035), (.45, .1, .025)):
        ball("cr", r, mat("felt__cookie", "#d59a52", .9), (x, 0, z), u=8, v=6)


# ---------------------------------------------------------------- cosy clutter
def cocoa():
    m = mat("mug_red", "#c8403c", .25)
    lathe("m", [(0, 0), (.09, 0), (.1, .19), (.088, .19), (.082, .03), (0, .03)], m, segs=28)
    tube("h", [(.095, 0, .16), (.165, 0, .14), (.16, 0, .06), (.09, 0, .04)], .015, m)
    cyl("c", .086, .01, mat("cocoa", "#5a3018", .25), (0, 0, .165), bevel=0)
    for x, y in ((-.03, .02), (.035, -.02), (0, .045)):
        box("mm", (.045, .045, .035), mat("felt__marsh", "#fff8ee", .95), (x, y, .178), (0, 0, x * 20), .014, 3)


def poinsettia():
    lathe("p", [(0, 0), (.11, 0), (.15, .2), (.16, .21), (.13, .22), (0, .21)], mat("plaid_red__pot", "#ffffff", .9), segs=24)
    for ly, (n, L, z, c, up) in enumerate(((9, .3, .27, "#2c5a35", -.1), (8, .27, .33, "#a81f2a", .05), (7, .2, .38, "#bd2631", .3), (5, .12, .41, "#c8323a", .7))):
        for k in range(n):
            a = k * math.tau / n + ly * .5
            rows = []
            for i in range(7):
                t = i / 6
                w = L * .23 * math.sin(math.pi * min(1, t * .92 + .06)) ** .8
                r, h = L * t, z + L * (up * t - .55 * t * t)
                d, s_ = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
                rows.append([(d[0] * r + s_[0] * w * q, d[1] * r + s_[1] * w * q, h + abs(q) * w * .5) for q in (-1, 0, 1)])
            for flip in (rows, [q[::-1] for q in rows]):
                sheet("lf", flip, mat("velvet__leaf%d" % ly, c, .7), lambda i, j: (i * .05, j * .05), 20)
    for k in range(6):
        ball("y", .012, gold(), (.025 * math.cos(k * 1.1), .025 * math.sin(k * 1.1), .43), u=8, v=6)


def coatrack():
    """A board of hooks with winter things. Hangs on the wall."""
    box("b", (1.5, .06, .16), wood("#8a5230", "walnut"), (0, 0, 0), bevel=.02)
    for i, x in enumerate((-.55, -.18, .2, .56)):
        tube("h", [(x, -.03, -.02), (x, -.11, -.05), (x, -.12, .03)], .014, gold())
    tube("s1", [(-.59, -.12, 0), (-.63, -.12, -.35), (-.61, -.13, -.75)], .055, mat("knit__scarf", "#2f7d5a", .9))
    tube("s2", [(-.51, -.12, 0), (-.49, -.13, -.3), (-.5, -.13, -.58)], .055, mat("knit__scarf", "#2f7d5a", .9))
    lathe("ht", [(.15, -.3), (.16, -.27), (.13, -.12), (.05, -.03), (0, -.02)], mat("knit__hat_b", "#3f73b5", .9), (-.18, -.13, 0), segs=24)
    clay.body("pm", clay.ball((-.18, -.13, .02), .045), mat("fur__trim", "#f7f0e2", .95), .014, 300)
    fuse("ct", [box("c", (.34, .14, .62), mat("felt__coat", "#c8433c", .95), (.2, -.12, -.42), bevel=.06), tube("a", [(.04, -.12, -.16), (-.02, -.14, -.5)], .06, mat("felt__coat", "#c8433c", .95)), tube("a2", [(.36, -.12, -.16), (.42, -.14, -.5)], .06, mat("felt__coat", "#c8433c", .95))], mat("felt__coat", "#c8433c", .95), .025, 4, .5)
    for z in (-.25, -.42, -.58):
        ball("bt", .02, gold(), (.2, -.215, z), (1, .5, 1))
    for d in (-1, 1):
        ball("mt", .065, mat("knit__mitten", "#e8b04a", .9), (.56 + d * .055, -.13, -.2), (.8, .6, 1.4))


def boots():
    for x, y, r in ((-.13, 0, .1), (.13, -.03, -.2)):
        b = [ball("t", .1, mat("vinyl_red", "#cf2f34", .22), (0, -.09, .08), (.9, 1.4, .7)), cyl("s", .085, .26, mat("vinyl_red", "#cf2f34", .22), (0, 0, .17), bevel=.02), clay.body("f", clay.ring((0, 0, .3), .085, .02), mat("fur__trim", "#f7f0e2", .95), .014, 500)]
        o = join("bt", b)
        o.location, o.rotation_euler = (x, y, 0), (0, 0, r)


def paperstar():
    """A glowing paper star lantern on a string."""
    s = mat("starlamp", "#ffd98a", .8, 0, 1.9)
    for k in range(6):
        a = k * math.tau / 6
        tube("p", [(0, 0, 0), (.36 * math.sin(a), 0, .36 * math.cos(a))], .115, s, [1, .06], res=1)
    ball("c", .12, s, (0, 0, 0), (1, .8, 1))
    tube("st", [(0, 0, .3), (0, 0, .95)], .007, mat("wire", "#1f4a33", .6))


def snowflake():
    w = mat("felt__paperflake", "#fdfbf4", .95)
    for k in range(6):
        a = k * math.tau / 6
        d = lambda r, b=0: (r * math.sin(a + b), 0, r * math.cos(a + b))
        tube("a", [d(0), d(.26)], .016, w)
        for s in (-1, 1):
            tube("b", [d(.13), d(.21, s * .42)], .012, w)
        ball("t", .024, w, d(.27))
    ball("c", .045, w, (0, 0, 0), (1, .3, 1))
    tube("st", [(0, 0, .27), (0, 0, .7)], .004, w)


def cuckoo():
    w, d = wood("#8a5230", "walnut"), wood("#6b4427", "log")
    box("b", (.5, .22, .5), w, (0, 0, 0), bevel=.02)
    for s in (-1, 1):
        box("r", (.46, .34, .05), d, (s * .16, -.02, .33), (0, s * .72, 0), .015)
    cyl("f", .165, .03, mat("plate", "#f7f1e4", .25), (0, -.115, -.02), (Q, 0, 0), bevel=.008)
    for a, L in ((.5, .11), (2.4, .08)):
        tube("h", [(0, -.14, -.02), (L * math.sin(a), -.14, -.02 + L * math.cos(a))], .009, mat("eye_black", "#17130f", .08))
    box("dr", (.13, .02, .13), d, (0, -.11, .235), bevel=.012)
    ball("bd", .045, mat("bird", "#3f9be0", .5), (0, -.16, .235))
    lathe("bk", [(.014, 0), (0, .04)], gold(), (0, -.2, .235), (Q, 0, 0), segs=10)
    for x, z in ((-.12, -.62), (.12, -.5)):
        tube("ch", [(x, -.04, -.25), (x, -.04, z)], .006, gold())
        ball("wt", .045, mat("felt__cone", "#7a5230", .95), (x, -.04, z - .06), (.8, .8, 1.6))
    snowy("sn", [((q * .13, -.02, .42 - abs(q) * .02), .1, (1.4, 1.5, .4)) for q in (-1.3, -.5, .5, 1.2)], None, .02, 1200)


def gingerhouse():
    g, i = mat("felt__ginger", "#b8702f", .9), mat("icing", "#fffaf2", .5)
    box("b", (.42, .34, .28), g, (0, 0, .15), bevel=.012)
    for s in (-1, 1):
        box("r", (.32, .42, .035), g, (s * .12, 0, .36), (0, s * .75, 0), .01)
        tube("ic", [(s * .245, -.215, .24), (0, -.215, .475)], .018, i)
        for k in range(4):
            ball("gd", .028, mat("gum%d" % (k % 3), ["#e5484d", "#52c07a", "#f2b53a"][k % 3], .2), (s * (.05 + k * .055), -.22, .44 - k * .05))
        box("w", (.07, .02, .08), mat("warm_glass", "#ffc566", .4, 0, 1.7), (s * .13, -.172, .18), bevel=.005)
    box("d", (.09, .02, .15), mat("choc", "#4a2a18", .5), (0, -.172, .09), bevel=.01)
    cyl("pl", .36, .025, mat("plate", "#f7f1e4", .25), (0, 0, .0), bevel=.01)
    ball("sn", .3, i, (0, 0, .0), (1.05, 1.0, .09))


def logs():
    for i, (x, z) in enumerate(((-.2, .1), (0, .1), (.2, .1), (-.1, .27), (.1, .27), (0, .44))):
        cyl("l", .1, .5, wood("#6b4427", "log"), (x, 0, z), (Q, 0, 0), bevel=.012, segs=14)
        cyl("e", .082, .515, wood("#d9ac70", "logend"), (x, 0, z), (Q, 0, 0), bevel=.004, segs=14)


def yarn():
    b = mat("wood__basket", "#b98048", .85)
    for i in range(5):
        ring("w", .2 + i * .012, .04 + i * .045, .026, b)
    for x, y, z, c in ((-.08, -.04, .24, "#d2343c"), (.1, -.02, .25, "#e8b04a"), (.0, .09, .3, "#3f73b5")):
        ball("y", .12, mat("knit__y" + c.strip("#"), c, .95), (x, y, z))
    for s in (-1, 1):
        tube("n", [(0, 0, .26), (s * .16, -.04, .58)], .009, gold())
    tube("st", [(-.1, -.14, .24), (-.24, -.22, .03), (-.42, -.18, .02), (-.52, -.26, .02)], .009, mat("knit__yd2343c", "#d2343c", .95))


def throwrug():
    """A knitted blanket thrown over the back of a sofa."""
    k = mat("knit__throw", "#dcc8a0", .95)
    rows = []
    for i in range(26):
        t = i / 25 * .98
        y, z = (.2 - t, .035) if t < .36 else (-.16 - .06 * math.sin(min(1, (t - .36) / .1) * Q), .035 - max(0, t - .38))
        rows.append([(-.31 + j * .0443, y - .014 * math.sin(j * 1.05 + 1) * min(1, max(0, t - .3) * 4), z + .012 * math.sin(j * .9 + i * .3)) for j in range(15)])
    sheet("a", rows[::-1], k, lambda i, j: (j * .0443, i * .039), 70)
    for i in range(17):
        x = -.31 + i * .0388
        tube("f", [(x, -.222, -.555), (x + .006 * math.sin(i * 2), -.225, -.66)], .008, k, [1, .7], res=1)


def nutcracker():
    r, k, w, g = mat("paintwood_red", "#c33a37", .5), mat("leather", "#221d1f", .35), mat("plate", "#f7f1e4", .25), gold()
    box("bs", (.34, .26, .05), mat("train_green", "#2f7d5a", .3), (0, 0, .025), bevel=.012)
    for s in (-1, 1):
        cyl("bt", .06, .22, k, (s * .075, 0, .16), bevel=.012)
        cyl("tr", .062, .18, w, (s * .075, 0, .35), bevel=.01)
        tube("ar", [(s * .17, 0, .72), (s * .21, -.01, .56), (s * .19, -.03, .43)], .042, r)
        ball("hd", .04, mat("skin", "#f0b594", .55), (s * .19, -.035, .4))
        ball("ep", .07, g, (s * .16, 0, .75), (1, .8, .5))
        ball("ey", .018, mat("eye_black", "#17130f", .08), (s * .045, -.105, .94))
    cyl("bd", .14, .34, r, (0, 0, .6), bevel=.03)
    for z in (.5, .58, .66):
        tube("fr", [(-.09, -.135, z), (.09, -.135, z)], .012, g)
    cyl("fc", .11, .2, mat("skin", "#f0b594", .55), (0, 0, .9), bevel=.03)
    ball("ns", .02, mat("nose", "#dd5a4a", .4), (0, -.12, .9))
    box("jw", (.1, .04, .06), w, (0, -.1, .84), bevel=.01)
    clay.body("bd2", clay.ball((0, -.06, .8), .08, (1, .8, .9)), mat("fur__trim", "#f7f0e2", .95), .013, 500)
    cyl("ht", .125, .24, k, (0, 0, 1.1), bevel=.02)
    cyl("hb", .13, .035, g, (0, 0, 1.01), bevel=.008)


# ---------------------------------------------------------------- outside
def bench():
    w, k = wood("#a8693a", "oak"), mat("iron", "#25302f", .45, .5)
    for z, y in ((.46, -.12), (.46, .06), (.7, .2), (.88, .23)):
        box("s", (1.6, .14 if z < .6 else .04, .045 if z < .6 else .14), w, (0, y, z), bevel=.012)
    for x in (-.68, .68):
        tube("l", [(x, -.2, 0), (x, -.18, .44), (x, .16, .46), (x, .26, .98)], .028, k)
        tube("l2", [(x, .16, .46), (x, .24, 0)], .028, k)
    snowy("sn", [((x, -.03, .5), .15, (1.3, 1.2, .42)) for x in (-.6, -.35, -.1, .2, .45, .62)], .484, .026, 2400)
    present(.38, -.02, .55, .26, .2, .24, "#2f7d5a", "#f3e2b0")


def sled():
    w, r = wood("#c08a52", "butcher"), mat("paintwood_red", "#c33a37", .5)
    for y in (-.14, 0, .14):
        box("s", (1.0, .11, .03), w, (0, y, .24), bevel=.01)
    for s in (-1, 1):
        tube("rn", [(-.55, s * .19, .03), (.4, s * .19, .03), (.62, s * .19, .16), (.55, s * .19, .3)], .022, r)
        for x in (-.35, .25):
            tube("l", [(x, s * .19, .03), (x, s * .16, .23)], .018, r)
    tube("rp", [(.55, -.19, .3), (.85, -.05, .1), (.9, .1, .03), (.55, .19, .3)], .012, mat("felt__rope", "#e8d3a0", .9))
    snowy("sn", [((x, 0, .27), .12, (1.3, 1.1, .42)) for x in (-.4, -.2)], .256, .022, 900)


def lantern():
    k = mat("iron", "#25302f", .45, .5)
    box("b", (.26, .26, .05), k, (0, 0, .03), bevel=.012)
    box("t", (.28, .28, .04), k, (0, 0, .42), bevel=.012)
    lathe("r", [(.14, .44), (.04, .54), (0, .55)], k, segs=4)
    for x in (-.11, .11):
        for y in (-.11, .11):
            box("p", (.02, .02, .36), k, (x, y, .23), bevel=0)
    cyl("c", .055, .16, mat("wax", "#fbf1da", .5), (0, 0, .13))
    ball("f", .035, mat("flame", "#ffc85a", .5, 0, 6.0), (0, 0, .26), (1, 1, 1.9), u=10, v=7)
    ring("h", .07, 0, .012, k).rotation_euler = (Q, 0, 0)
    o = [q for q in bpy.data.objects if q.name.startswith("h")][0]
    o.location = (0, 0, .6)
    snowy("s", [((0, 0, .46), .13, (1.05, 1.05, .4)), ((.05, .02, .48), .08, (1, 1, .5))], .442, .02, 700)


GROUPS = {
    "traps2": group([("trousers", trousers), ("bigbauble", bigbauble), ("chute", chute), ("cookie_bite", cookie_bite)]),
    "cosy1": group([("cocoa", cocoa), ("poinsettia", poinsettia), ("coatrack", coatrack), ("boots", boots), ("paperstar", paperstar), ("snowflake", snowflake)]),
    "cosy2": group([("cuckoo", cuckoo), ("gingerhouse", gingerhouse), ("logs", logs), ("yarn", yarn), ("throwrug", throwrug), ("nutcracker", nutcracker), ("bench", bench), ("sled", sled), ("lantern", lantern)]),
}
if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        GROUPS[g]() if g in GROUPS else single(g, globals()[g])
