"""Santa, kids, cat, reindeer, and the silly things that get stuck to Santa.

blender -b --factory-startup -P art_source/models_characters.py -- santa kid animals stuck
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from bl import ball, box, cyl, export, finish, fuse, join, lathe, mat, pivot, reset, single, tube  # noqa: E402

Q = math.pi / 2


def rig(name, parts):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for p in parts:
        p.parent = root
    export(name)


def ring(name, r, z, th, m, sy=1.0, segs=48, y=0.0):
    pts = [(r + th * math.cos(a), z + th * 0.9 * math.sin(a)) for a in [i * math.tau / 10 for i in range(11)]]
    return lathe(name, pts, m, (0, y, 0), segs=segs, scale=(1, sy, 1), angle=180)


# ---------------------------------------------------------------- stuck to Santa
def bucket():
    m = mat("tin", "#9fb4c4", .35, .7)
    lathe("b", [(.17, 0), (.24, .36), (.255, .375), (.262, .36), (.185, -.015), (0, -.015)], m)
    lathe("bin", [(.0, .02), (.165, .02), (.232, .355)], mat("tin_in", "#6d7f8c", .5, .5))
    ring("rim", .25, .365, .014, m)
    ring("band", .225, .24, .008, m)
    tube("hd", [(-.25, 0, .33), (-.2, -.2, .45), (0, -.3, .5), (.2, -.2, .45), (.25, 0, .33)], .011, m)
    ball("flour", .2, mat("snow__flour", "#fffaf0", .95), (0, 0, .27), (1.05, 1.05, .35))


def carrot():
    o = mat("carrot", "#ef7a24", .55)
    tube("c", [(0, 0, 0), (0, -.16, .012), (0, -.34, -.005)], .062, o, [1.1, .75, .12])
    for i, y in enumerate((-.05, -.12, -.2)):
        lathe("r", [(.058 - i * .012, -.004), (.066 - i * .013, 0), (.058 - i * .012, .004)], mat("carrot_d", "#c95c14", .6), (0, y, .008), (Q, 0, 0), 20)


def toast():
    c, b = mat("felt__crust", "#a4632c", .9), mat("felt__bread", "#efc788", .9)
    box("t", (.34, .055, .3), c, (0, 0, .15), bevel=.02)
    for s in (-1, 1):
        ball("e", .1, c, (s * .085, 0, .3), (1, .32, .62))
    box("i", (.28, .062, .245), b, (0, 0, .16), bevel=.02)
    for x, z, r in ((-.05, .15, .06), (.05, .19, .05), (.02, .1, .045)):
        ball("jam", r, mat("jam", "#b3202f", .15), (x, -.034, z), (1.2, .25, 1))


def plaster():
    m = mat("felt__plaster", "#e9b083", .8)
    for r in (.7, -.7):
        box("p", (.24, .02, .075), m, (0, 0, 0), (0, r, 0), .009)
        box("d", (.075, .024, .06), mat("felt__pad", "#f6dcc0", .9), (0, 0, 0), (0, r, 0), .008)


def lights_wrap():
    """The string of lights Santa is tied up in when he is caught."""
    w = mat("wire", "#1f4a33", .6)
    pts = [((.5 - .05 * abs(i / 40 - .5)) * math.cos(i * math.tau / 11), (.48 - .05 * abs(i / 40 - .5)) * math.sin(i * math.tau / 11), .28 + i * .0155) for i in range(41)]
    tube("w", pts, .013, w, res=2)
    cols = ["#ff4d42", "#ffd25a", "#53d67a", "#5ab8ff", "#ff7ad0"]
    for i in range(0, 41, 2):
        x, y, z = pts[i]
        c = cols[i // 2 % 5]
        ball("bu", .04, mat("bulb%d" % (i // 2 % 5), c, .3, 0, 3.0), (x * 1.06, y * 1.06, z), (1, 1, 1.35), u=12, v=8)


def snowcap():
    s = mat("snow__cap", "#ffffff", .9)
    fuse("c", [ball("a", .17, s, (0, 0, .03), (1.2, 1.1, .55)), ball("b", .1, s, (.12, -.05, .02), (1, 1, .6)), ball("c", .09, s, (-.13, -.04, .02), (1, 1, .6))], s, .018, 4, .5)


GROUPS = {
    "stuck": lambda: [single(n, f) for n, f in (("bucket", bucket), ("carrot", carrot), ("toast", toast), ("plaster", plaster), ("lights_wrap", lights_wrap), ("snowcap", snowcap))],
}
if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        GROUPS[g]()
