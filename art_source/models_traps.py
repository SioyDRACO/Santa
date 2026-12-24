"""The kids' traps: things from around the house with googly eyes stuck on and craft tape round the dangerous bits.

blender -b --factory-startup -P art_source/models_traps.py -- jackbox glove toaster syrup marbles cushion tripwire gift_trap
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from bl import ball as orb, bow, box, cyl, dashes, dented, export, join, lathe, mat, reset, sheet, strip, tube  # noqa: E402
from clay import ball, between, blend, body, creases, cut, front, grow, limb, meet, puck, reach, ring, side, slab, strap  # noqa: E402

LR = (-1, 1)
Q = math.pi / 2


def paint():
    """The shared colours."""
    return dict(red=mat("paintwood_red", "#b92c33", .45), yel=mat("cardboard__yellow", "#e2a62e", .85), haz=mat("hazard__tape", "#ffffff", .5), ink=mat("marker", "#17120f", .55),
                white=mat("vinyl_eye", "#f8f5ee", .16), glint=mat("glint", "#ffffff", .1, 0, 1.0), tin=mat("tin", "#bcc7cf", .28, 1.0), wood=mat("wood__trapbox", "#c98c4e", .6), dark=mat("soot", "#1d1412", .95))


def googly(P, x, y, z, r, angry=.5, brow=None):
    """Stuck-on googly eyes with cut-out card eyebrows."""
    out = []
    rnd = random.Random(int((x + z) * 1000))
    for s in LR:
        c = (x + s * r * 1.06, y, z + rnd.uniform(-.06, .06) * r)
        out += [orb("e", r, P["white"], c, (1, .32, 1), u=26, v=14), cyl("rim", r * 1.04, r * .16, P["white"], (c[0], y + r * .06, c[2]), (Q, 0, 0), bevel=.004, segs=30)]
        px, pz = -s * r * .2, -r * .2
        out += [orb("p", r * .53, mat("vinyl_pupil", "#0e0c0c", .1), (c[0] + px, y - r * .15, c[2] + pz), (1, .32, 1), u=20, v=10), orb("g", r * .15, P["glint"], (c[0] + px + r * .2, y - r * .31, c[2] + pz + r * .24), (1, .3, 1), u=8, v=6)]
        out.append(box("brow", (r * 1.75, .012, r * .42), brow or P["yel"], (c[0] - s * r * .06, y - r * .3, c[2] + r * .88), (-.35, -s * angry, 0), .002, 1))
    return out


def tape(P, at, size, rot=(0, 0, 0), m=None):
    """A strip of craft tape, not quite straight."""
    return box("tape", size, m or P["haz"], at, rot, 0)


def frown(P, x, y, z, w, up=.05, teeth=4):
    """Drawn on with a marker, with paper teeth."""
    out = [tube("m", [(x - w, y, z), (x - w * .4, y - .004, z + up), (x + w * .4, y - .004, z + up), (x + w, y, z)], .014, P["ink"], res=2)]
    for k in range(teeth):
        t = (k + .5) / teeth * 1.5 - .75
        out.append(box("t", (w * .24, .006, w * .26), mat("paper__teeth", "#f6efdd", .9), (x + t * w, y - .012, z + up * (1 - t * t * .9) - w * .1), (0, t * .3, 0), 0))
    return out


def single(name, parts):
    join(name, parts)
    export(name)


def jackbox():
    """A crate off the back of a van, with a face. The glove comes out of its side."""
    reset()
    P = paint()
    p = [box("core", (.84, .78, .88), P["dark"], (0, 0, .5), bevel=0)]
    rnd = random.Random(4)
    for i in range(5):
        z = .13 + i * .185
        for s in LR:
            p.append(box("f", (.9, .035, .176), P["wood"], (rnd.uniform(-.004, .004), s * .415, z), (0, rnd.uniform(-.008, .008), 0)))
            p.append(box("sd", (.035, .8, .176), P["wood"], (s * .455, 0, z)))
            for e in LR:
                p.append(orb("nail", .009, P["tin"], (e * .33, s * .435, z + .04), (1, .5, 1), u=8, v=5))
    for i in range(5):
        p.append(box("top", (.176, .86, .035), P["wood"], (-.37 + i * .185, 0, .975)))
    for x in LR:
        for y in LR:
            p.append(box("post", (.085, .085, 1.0), P["red"], (x * .465, y * .425, .5)))
    for y in LR:
        p += [tape(P, (0, y * .472, .915), (1.05, .006, .115), (0, .012 * y, 0)), tape(P, (0, y * .472, .085), (1.03, .006, .115), (0, -.01, 0))]
    for x in LR:
        p += [tape(P, (x * .512, 0, .915), (.006, .95, .115)), tape(P, (x * .512, 0, .085), (.006, .94, .115))]
        p += [lathe("hole", [(.2, 0), (.275, 0), (.275, .016), (.262, .024), (.2, .024), (.2, 0)], mat("brass", "#b98a45", .3, 1.0), (x * .474, 0, .52), (0, x * Q, 0)), cyl("dark", .2, .012, P["dark"], (x * .48, 0, .52), (0, Q, 0), bevel=0)]
        for k in range(8):
            a = k * math.tau / 8
            p.append(orb("rv", .012, P["tin"], (x * .5, .238 * math.cos(a), .52 + .238 * math.sin(a)), (.5, 1, 1), u=8, v=5))
    p += googly(P, 0, -.445, .64, .125, .5, P["red"]) + frown(P, 0, -.445, .34, .17)
    p += [tube("cr", [(0, .42, .62), (0, .58, .62), (0, .58, .86)], .02, P["tin"], res=3), lathe("kn", [(0, -.05), (.03, -.05), (.045, 0), (.03, .06), (0, .065)], P["red"], (0, .58, .9), segs=18)]
    single("jackbox", p)


def glove():
    """A boxing glove. Points along +X. The spring is separate so it can stretch."""
    reset()
    P = paint()
    r = mat("leather__glove", "#b3222c", .32)
    fist = blend(.05, ball((.27, 0, .0), .24, (1.12, 1, 1.0)), ball((.36, 0, -.06), .18, (1.1, 1.05, .95)), ball((.1, 0, 0), .16))
    thumb = limb([(.12, -.19, .06), (.24, -.25, .09), (.35, -.235, .06)], [.08, .092, .075])
    lines = [((.1, -.2, -.05), (.47, -.21, -.06), .016), ((.12, -.12, .19), (.42, -.14, .19), .008), ((.05, -.17, .1), (.06, -.17, -.1), .01), ((.1, -.17, .1), (.1, -.17, -.11), .008), ((.52, -.05, .1), (.55, -.06, -.12), .008), ((.12, .2, 0), (.45, .22, 0), .012)]
    f = blend(.008, fist, thumb)
    seam = [reach(f, (.24, 0, 0), (math.cos(a), -.55, math.sin(a)), .6) for a in np.linspace(-.9, 1.9, 40)]
    g = join("Glove", [body("f", creases(f, lines, .016), r, .0125, 9000), strap("cuff", puck((-.02, 0, 0), .15, .12, .02, (0, Q, 0)), (-.03, 0, 0), (1, 0, 0), .055, .02, mat("canvas__cuff", "#f1e8d4", .9), 48, 3, .3, tuck=.02), strap("cy", blend(.03, fist, puck((-.02, 0, 0), .15, .12, .02, (0, Q, 0))), (.055, 0, 0), (1, 0, 0), .026, .014, P["haz"], 48, 2, .3, tuck=.02),
                       dashes("st", seam, [q - np.array([.24, 0, 0]) for q in seam], mat("felt__thread", "#e8c88c", .9), .02, .014, .008, .006), *[tube("lace", [(-.07 + k * .03, -.168, .035 * q), (-.055 + k * .03, -.176, 0), (-.04 + k * .03, -.168, -.035 * q)], .006, mat("canvas__cuff", "#f1e8d4", .9), res=1) for k in range(3) for q in LR]])
    pts = [(i / 60, .11 * math.cos(i * math.tau / 7.5), .11 * math.sin(i * math.tau / 7.5)) for i in range(61)]
    sp = join("Spring", [tube("s", pts, .017, P["tin"], res=3)])
    for o in (g, sp):
        o.select_set(True)
    root = bpy.data.objects.new("glove", None)
    bpy.context.collection.objects.link(root)
    g.parent = sp.parent = root
    export("glove")


def toaster():
    """An old chrome toaster, furious about breakfast."""
    reset()
    P = paint()
    en, ch, bk = mat("vinyl_enamel", "#a8242e", .2), mat("tin", "#bcc7cf", .28, 1.0), mat("vinyl_dark", "#1e1c1d", .4)
    b = blend(.02, slab((0, 0, .3), (.42, .235, .235), .1), slab((0, 0, .13), (.43, .25, .09), .05))
    b = cut(.004, cut(.004, b, slab((0, -.09, .56), (.29, .04, .16), .006)), slab((0, .09, .56), (.29, .04, .16), .006))
    mid = lambda q: np.abs(q[:, 0]) - .325
    p = [body("b", meet(.003, b, mid), ch, .0125, 6000), body("cap", meet(.003, grow(b, .012), lambda q: .318 - np.abs(q[:, 0])), en, .0125, 4200), box("base", (.9, .54, .05), bk, (0, 0, .035), bevel=.03)]
    for x in LR:
        for y in LR:
            p.append(cyl("ft", .035, .03, bk, (x * .36, y * .2, .012), bevel=.004, segs=16))
    p += [tape(P, (0, -.262, .088), (.92, .006, .075), (0, .01, 0)), tape(P, (0, .262, .088), (.92, .006, .075)), tape(P, (.452, 0, .088), (.006, .52, .075)), tape(P, (-.452, 0, .088), (.006, .52, .075))]
    for y in (-.09, .09):
        p.append(box("s", (.56, .07, .02), mat("heat", "#ff8a2a", .5, 0, 3.0), (0, y, .42), bevel=0))
        t = slab((0, y, .5), (.2, .024, .13), .016)
        t = blend(.03, t, *[ball((s * .1, y, .61), .09, (1, .26, .5)) for s in LR])
        p += [body("tst", t, mat("crumb__crust", "#8f5526", .9), .01, 900), body("in", meet(.003, grow(t, .004), slab((0, y, .5), (.17, .2, .105), .02)), mat("crumb__bread", "#e0b06a", .9), .01, 700)]
    p += [box("slot", (.012, .03, .26), bk, (.437, 0, .28), bevel=0), box("lv", (.075, .1, .03), bk, (.47, 0, .37), bevel=.02), cyl("kn", .045, .03, bk, (.38, -.265, .2), (Q, 0, 0), bevel=.008, segs=22), box("mk", (.006, .004, .03), P["white"], (.38, -.283, .215), bevel=0)]
    p += googly(P, -.02, -.245, .39, .1, .55, P["yel"]) + frown(P, -.02, -.24, .185, .13, .035, 3)
    p.append(tube("cord", [(-.44, .1, .06), (-.62, .16, .02), (-.75, .05, .015), (-.95, .12, .015), (-1.1, .3, .02)], .014, bk, res=2))
    single("toaster", p)


def syrup():
    """A shining amber puddle, 2.4 m wide, with the bottle that did it lying at the back."""
    reset()
    P = paint()
    a = mat("syrup", "#a84c08", .04)
    f = blend(.12, ball((0, 0, 0), 1.0, (.92, .55, .05)), ball((.78, .1, 0), .36, (1.1, .9, .12)), ball((-.8, -.08, 0), .38, (1.1, .85, .12)), ball((.42, -.42, 0), .22, (1.3, .8, .18)), ball((-.35, -.45, 0), .2, (1.2, .8, .18)), ball((-.5, .4, 0), .3, (1.2, .9, .14)))
    p = [body("p", f, a, .03, 4200)]
    for x, y, r in ((-.45, -.22, .05), (.2, .1, .07), (.7, -.15, .04), (-.8, .1, .035), (.05, -.3, .03), (.5, .2, .045)):
        p.append(orb("bub", r, mat("syrup_hi", "#d8801c", .05), (x, y, .048), (1, 1, .45), u=16, v=10))
    rot, at = (0, Q, -.28), (-.62, .72, .2)
    p += [lathe("bt", [(0, 0), (.17, 0), (.19, .02), (.195, .06), (.18, .22), (.195, .38), (.17, .5), (.08, .64), (.07, .72), (0, .72)], mat("syrup_bottle", "#7a3a0c", .1), at, rot), lathe("cp", [(0, .7), (.085, .7), (.09, .72), (.09, .8), (.08, .815), (0, .815)], mat("tin", "#bcc7cf", .28, 1.0), at, rot),
          lathe("lb", [(.186, .12), (.187, .12), (.182, .22), (.19, .32), (.189, .32)], P["haz"], at, rot)]
    p.append(body("dr", blend(.05, limb([(.2, .5, .2), (.3, .4, .09), (.35, .25, .02)], [.03, .045, .08]), ball((.3, .2, 0), .2, (1, 1, .22))), a, .018, 900))
    single("syrup", p)


def marbles():
    """Spilled right across the floor, with the jar still rolling."""
    reset()
    P = paint()
    rnd = random.Random(7)
    cols = ["#c8323a", "#2f77b8", "#3c9a5f", "#e0a02c", "#8a56b0", "#e8e2d4"]
    p, at = [], []
    while len(at) < 26:
        r = rnd.uniform(.07, .105)
        x, y = rnd.uniform(-.95, .95), rnd.uniform(-.42, .34)
        if all((x - a) ** 2 + (y - b) ** 2 > (r + q) ** 2 for a, b, q in at):
            at.append((x, y, r))
    for i, (x, y, r) in enumerate(at):
        p.append(orb("m", r, mat("marble%d" % (i % 6), cols[i % 6], .06), (x, y, r), u=20, v=14))
        w = rnd.uniform(0, 3)
        for k in range(2):  # the twist of colour inside
            pts = [(x + r * 1.003 * math.sin(t) * math.cos(w + t * 1.4 + k * 1.6), y + r * 1.003 * math.sin(t) * math.sin(w + t * 1.4 + k * 1.6), r + r * 1.003 * math.cos(t)) for t in np.linspace(.35, 2.6, 8)]
            p.append(tube("tw", pts, r * .1, mat("marble%d" % ((i + 3 + k) % 6), cols[(i + 3 + k) % 6], .06), [.3, 1, 1.2, 1.3, 1.2, 1, .8, .3], res=1))
        p.append(orb("g", r * .2, P["glint"], (x - r * .35, y - r * .74, r * 1.55), (1.2, .5, .8), u=8, v=6))
    jar = mat("jar_glass", "#cfe3e6", .06)
    p += [lathe("j", [(0, 0), (.24, 0), (.26, .04), (.26, .42), (.2, .5), (.2, .56), (.17, .56), (.17, .5), (.22, .42), (.22, .05), (0, .05)], jar, (-.75, .62, .27), (0, Q, .25)), lathe("jl", [(.263, .12), (.266, .12), (.266, .34), (.263, .34)], P["haz"], (-.75, .62, .27), (0, Q, .25))]
    single("marbles", p)


def cushion():
    """A whoopee cushion: two sheets of pink rubber, badly concealed."""
    reset()
    P = paint()
    k = mat("vinyl_pink", "#d8637f", .42)
    b = blend(.05, ball((0, 0, .2), .56, (1, .8, .34)), limb([(.46, 0, .2), (.66, 0, .23), (.86, 0, .22)], [.12, .06, .085]))
    b = meet(.05, b, side((0, 0, .015), (0, 0, -1)))
    pk = []
    for i in range(34):
        a = i * math.tau / 34
        q = reach(b, (0, 0, .2), (math.cos(a), math.sin(a), 0), 1.0)
        pk += [(q + (0, 0, .015), q * (.8, .8, 1) + (0, 0, .1), .008), (q - (0, 0, .015), q * (.85, .85, 1) - (0, 0, .08), .008)]
    p = [body("b", creases(b, pk, .014), k, .0165, 8000), strap("fl", b, (0, 0, .2), (0, 0, 1), .007, .045, k, 110, 2, 1.1, tuck=.02), lathe("nz", [(.05, 0), (.075, .0), (.09, .02), (.075, .04), (.05, .04), (.05, 0)], P["red"], (.93, 0, .22), (0, Q, 0), segs=26),
         strap("tp", b, (.02, 0, .2), (.25, 0, 1), .045, .006, P["haz"], 110, 3, 1.1, arc=(math.pi * .62, math.pi * 1.38), tuck=.004)]
    y = front(b, -.06, .32)
    p += googly(P, -.06, y + .01, .335, .085, -.05, k)
    single("cushion", p)


def tripwire():
    """Red wool between two taped-up posts, hung with bells and tin cans."""
    reset()
    P = paint()
    p = []
    for s in LR:
        p += [cyl("p", .055, .42, P["wood"], (0, s * .72, .23), bevel=.01, segs=20), cyl("tp", .0565, .1, P["haz"], (0, s * .72, .34), bevel=0, segs=20), cyl("tp2", .0565, .1, P["haz"], (0, s * .72, .12), bevel=0, segs=20), lathe("k", [(0, .5), (.04, .49), (.062, .45), (.05, .42), (0, .42)], P["red"], (0, s * .72, 0), segs=20), cyl("ft", .13, .035, P["wood"], (0, s * .72, .018), bevel=.01, segs=24)]
        p.append(tube("knot", [(.06, s * .72, .27), (0, s * .655, .28), (-.06, s * .72, .27), (0, s * .785, .26), (.06, s * .72, .275)], .018, mat("knit__wool", "#b3222c", .95), res=2))
    p.append(tube("w", [(0, -.72, .27), (0, -.36, .225), (0, 0, .21), (0, .36, .225), (0, .72, .27)], .02, mat("knit__wool", "#b3222c", .95), res=3))
    for y, can in ((-.48, 1), (-.24, 0), (.02, 1), (.26, 0), (.5, 1)):
        if can:
            p += [cyl("can", .055, .13, P["tin"], (0, y, .125), (.12, .1, 0), bevel=.006, segs=22), cyl("lbl", .0562, .08, mat("paper__label", "#cf5b32", .8), (0, y, .125), (.12, .1, 0), bevel=0, segs=22)]
        else:
            p.append(orb("bl", .045, mat("gold", "#dba645", .26, 1.0), (0, y, .165), u=16, v=12))
    single("tripwire", p)


def gift_trap():
    """Definitely just a present."""
    reset()
    P = paint()
    g, lid = mat("wrap_green__paper", "#ffffff", .5), mat("wrap_red__paper", "#ffffff", .5)
    p = [dented("b", (.84, .8, .72), g, (0, 0, .36), .02, 3), dented("lid", (.94, .9, .17), lid, (0, 0, .79), .014, 5)]
    for a, b in (((-.4225, 0), (0, .2)), ((.4225, 0), (0, .2))):
        p.append(box("v", (.006, .17, .71), P["haz"], (a[0], 0, .36), bevel=0))
    for s in LR:
        p += [box("v", (.17, .006, .71), P["haz"], (0, s * .4025, .36), bevel=0), box("vl", (.17, .006, .165), P["haz"], (0, s * .4525, .79), bevel=0), box("hl", (.006, .17, .165), P["haz"], (s * .4725, 0, .79), bevel=0)]
    p += [box("tp", (.17, .9, .006), P["haz"], (0, 0, .8775), bevel=0), box("tp", (.94, .17, .006), P["haz"], (0, 0, .879), bevel=0)]
    p += bow((0, -.04, .9), mat("ribbon__gold", "#d29a35", .4), 1.45, tails=False)
    # somebody is looking out from under the lid
    p.append(box("gap", (.6, .01, .1), P["dark"], (0, -.4, .645), bevel=0))
    for s in LR:
        p += [orb("e", .047, P["white"], (s * .1, -.405, .645), (1, .4, .95), u=18, v=12), orb("pp", .022, mat("vinyl_pupil", "#0e0c0c", .1), (s * .1 + .014, -.422, .64), (1, .4, 1.1), u=12, v=8)]
    single("gift_trap", p)


if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        globals()[g]()
