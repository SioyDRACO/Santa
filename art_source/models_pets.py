"""The cat, the reindeer, the lawn penguin and the robot vacuum, sculpted in one piece each.

blender -b --factory-startup -P art_source/models_pets.py -- cat reindeer puppy teddy penguin vacuum
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from bl import ball as orb, box, cyl, dashes, export, join, lathe, mat, pivot, reset, tube, unit  # noqa: E402
from clay import ball, between, blend, body, creases, cut, front, grow, limb, meet, puck, reach, ring, side, slab, strap  # noqa: E402

LR = (-1, 1)
Q = math.pi / 2


def finish(name, parts):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for p in parts:
        p.parent = root
    export(name)


def bead(x, y, z, r, k=1.0):
    """A wet animal eye with a light in it."""
    return [orb("e", r, mat("eye_black", "#0d0a09", .05), (x, y, z), (.9, .6, 1.12 * k), u=18, v=12), orb("g", r * .28, mat("glint", "#ffffff", .1, 0, 1.0), (x + r * .26, y - r * .52, z + r * .4), (1, .5, 1), u=8, v=6)]


def cat():
    """Sitting, unimpressed."""
    reset()
    f, w, d = mat("fur__cat", "#868c9b", .95), mat("fur__cat_white", "#fbf6ec", .95), mat("fur__cat_dark", "#4c5262", .95)
    pink, k = mat("cat_nose", "#e08a84", .4), mat("eye_black", "#0d0a09", .05)
    b = blend(.07, ball((0, .06, .17), .16, (1, 1.08, .98)), ball((0, -.02, .32), .115, (1, .95, 1.25)), *[ball((s * .11, .02, .1), .09, (.8, 1.25, 1)) for s in LR],
              *[limb([(s * .06, -.09, .3), (s * .062, -.135, .16), (s * .062, -.15, .05)], [.047, .038, .032]) for s in LR])
    b = meet(.02, b, side((0, 0, .012), (0, 0, -1)))
    parts = [body("b", b, f, .014, 3400), body("bib", meet(.02, grow(b, .004), ball((0, -.2, .33), .115, (.75, 1.2, 1.1))), w, .013, 900)]
    for s in LR:
        parts += [body("paw", meet(.01, blend(.006, *[ball((s * .062 + q * .022, -.185, .03), .021, (1, 1.2, 1)) for q in (-1, 0, 1)], ball((s * .062, -.16, .034), .036)), side((0, 0, .006), (0, 0, -1))), w, .009, 600),
                  body("hind", meet(.01, ball((s * .15, -.12, .03), .037, (1, 1.5, .75)), side((0, 0, .006), (0, 0, -1))), w, .01, 350)]
    for i, z in enumerate((.36, .27, .18)):
        parts.append(body("st", meet(.008, grow(b, .003), slab((0, .26, z), (.2, .13, .017), .01, (.35, 0, 0))), d, .011, 420))
    whole = [pivot(join("Body", parts), (0, 0, .1))]
    h = blend(.04, ball((0, -.07, .54), .152, (1.12, .94, .9)), *[ball((s * .1, -.1, .49), .076) for s in LR])
    ears = [cut(.006, limb([(s * .105, -.045, .62), (s * .14, -.035, .735), (s * .15, -.03, .775)], [.062, .026, .003]), ball((s * .125, -.13, .7), .07, (.55, 1, 1.0))) for s in LR]
    muzz = blend(.018, *[ball((s * .036, -.215, .492), .046, (1.05, .85, .82)) for s in LR])
    head = [body("h", blend(.012, h, *ears), f, .0125, 3200), body("mz", muzz, w, .009, 600), body("n", ball((0, -.268, .522), .019, (1.25, .8, .8)), pink, .005, 200), body("jaw", ball((0, -.205, .458), .028), w, .008, 200),
            body("nl", limb([(0, -.272, .51), (0, -.268, .49)], [.0035, .0035]), k, .003, 90)]
    for s in LR:
        e = ball((s * .074, -.205, .572), .046, (1, .55, .95))
        rimm = meet(.002, grow(e, .003), ball((s * .073, front(e, s * .073, .568), .568), .041, (1, 1, 1)))
        head += [body("e", e, k, .006, 600), body("i", rimm, mat("cat_eye", "#d9c93c", .05), .0045, 500), body("p", meet(.0015, grow(e, .0048), ball((s * .073, front(e, s * .073, .566), .566), .034, (.3, 1, 1.05))), k, .0035, 260),
                 body("g", meet(.001, grow(e, .0065), ball((s * .073 + .012, front(e, s * .073 + .012, .582), .582), .008, (1, 2, 1))), mat("glint", "#ffffff", .1, 0, 1.0), .0022, 110),
                 body("lid", meet(.003, grow(e, .009), side((s * .074, -.2, .58), (s * .28, 0, -1))), mat("felt__catlid", "#6d7382", .9), .005, 500), body("in", meet(.004, grow(ears[0 if s < 0 else 1], .002), ball((s * .127, -.09, .69), .046, (.6, 1, 1.1))), mat("skin", "#d99a92", .6), .006, 300, blush=lambda P: 0 * P[:, 0])]
        for q in (.0, .013, .026):
            head.append(tube("wh", [(s * .07, -.25, .487 + q * .8), (s * .16, -.262, .492 + q * 1.5), (s * .25, -.245, .478 + q * 2.9)], .0016, mat("eye_white", "#f8f3ea", .12), [1, .8, .3], res=1))
    for x in (-.045, 0, .045):
        head.append(body("fs", meet(.004, grow(h, .003), limb([(x, -.2, .635 - abs(x) * .2), (x * 1.5, -.1, .7)], [.011, .012])), d, .007, 200))
    whole.append(pivot(join("Head", head), (0, -.06, .43)))
    neck = blend(.05, b, h)
    whole.append(join("Collar", [strap("c", grow(neck, .012), (0, -.05, .425), (0, .2, 1), .013, .012, mat("leather__collar", "#a8232c", .45), 48, 2, .3, tuck=.03), orb("bell", .03, mat("gold", "#dba645", .26, 1.0), (0, -.2, .395)), box("slot", (.034, .01, .006), k, (0, -.228, .388), bevel=0)]))
    t = limb([(0, .2, .1), (.13, .28, .09), (.24, .24, .16), (.25, .14, .34), (.2, .08, .47)], [.036, .036, .034, .031, .025], 30)
    tl = [body("t", t, f, .012, 1500), body("tt", meet(.01, grow(t, .003), side((.2, .1, .41), (0, 0, -1))), w, .011, 300)]
    for z in (.2, .3):
        tl.append(body("tr", meet(.006, grow(t, .003), between(2, z - .018, z + .018), side((.1, 0, 0), (-1, 0, 0))), d, .01, 220))
    whole.append(pivot(join("Tail", tl), (0, .2, .1)))
    finish("cat", whole)


def reindeer():
    reset()
    f, l, a = mat("fur__deer", "#8f5c35", .95), mat("fur__deer_light", "#e6cba2", .95), mat("wood__antler", "#8a6a4a", .7)
    k, red, gold = mat("eye_black", "#0d0a09", .05), mat("leather__harness", "#9c2029", .45), mat("gold", "#dba645", .26, 1.0)
    legs = [limb([(s * .13, y, .8), (s * .14, y + .02, .48), (s * .14, y, .1)], [.108, .058, .046]) for s in LR for y in (-.2, .42)]
    b = blend(.09, ball((0, .13, .87), .28, (.86, 1.42, .86)), ball((0, -.2, .92), .22, (.95, .9, 1.05)), limb([(0, -.25, 1.0), (0, -.38, 1.2), (0, -.44, 1.36)], [.17, .125, .115]), *legs, ball((0, .55, 1.0), .075, (.8, 1, 1.3)))
    p = [body("b", b, f, .02, 6500), body("bel", meet(.03, grow(b, .003), ball((0, .1, .66), .27, (.75, 1.5, .55))), l, .018, 1100), body("ch", meet(.03, grow(b, .003), ball((0, -.5, .98), .2, (.8, 1, 1.2))), l, .017, 800),
         strap("har", b, (0, -.07, .93), (0, 1, -.18), .032, .022, red, 60, 3, .6, tuck=.03), strap("nk", b, (0, -.36, 1.13), (0, -.55, 1), .028, .022, red, 48, 3, .5, tuck=.03)]
    for i in range(9):
        q = -1.1 + i * .275
        at = reach(b, (0, -.07, .93), (math.sin(q), 0, -math.cos(q)), .6)
        p.append(orb("bell", .03, gold, tuple(at + unit(at - np.array([0, -.07, .93])) * .04), u=12, v=8))
    y = front(b, 0, .99)
    p.append(orb("bell", .055, gold, (0, y - .06, .95)))
    p += [body("hf", meet(.004, grow(g, .012), side((0, 0, .1), (0, 0, 1)), side((0, 0, .004), (0, 0, -1))), mat("hoof", "#33241b", .4), .009, 700) for g in legs]
    parts = [join("Body", p)]
    h = blend(.06, ball((0, -.5, 1.46), .175, (.98, 1.02, .98)), ball((0, -.68, 1.39), .115, (1.05, 1.1, .88)))
    ears = [cut(.01, limb([(s * .15, -.44, 1.52), (s * .28, -.42, 1.545), (s * .36, -.41, 1.51)], [.04, .056, .008]), ball((s * .27, -.5, 1.53), .06, (1.5, .8, .6))) for s in LR]
    hd = [body("h", blend(.02, h, *ears), f, .014, 3000), body("mz", meet(.02, grow(h, .003), ball((0, -.76, 1.37), .16, (1.05, 1, .9))), l, .013, 800), orb("nose", .066, mat("nose_glow", "#ff3b30", .2, 0, 2.5), (0, -.825, 1.43), (1.15, .9, .9)),
          body("sm", limb([(-.06, front(h, -.06, 1.335) - .016, 1.335), (0, front(h, 0, 1.318) - .018, 1.318), (.06, front(h, .06, 1.335) - .016, 1.335)], [.004, .007, .004]), k, .005, 260)]
    for s in LR:
        hd += bead(s * .1, front(h, s * .1, 1.51) - .006, 1.51, .046, 1.1)
        an = blend(.012, limb([(s * .07, -.45, 1.62), (s * .17, -.42, 1.8), (s * .3, -.4, 1.94), (s * .33, -.4, 2.08)], [.034, .03, .025, .012]), limb([(s * .15, -.42, 1.77), (s * .29, -.48, 1.8), (s * .35, -.5, 1.88)], [.025, .022, .009]), limb([(s * .26, -.41, 1.9), (s * .19, -.45, 2.02), (s * .19, -.45, 2.09)], [.023, .02, .009]))
        hd.append(body("an", creases(an, [((s * .07, -.5, 1.6), (s * .2, -.46, 1.83), .006), ((s * .2, -.46, 1.83), (s * .31, -.43, 2.02), .005), ((s * .09, -.4, 1.62), (s * .3, -.36, 1.95), .005)], .008), a, .009, 2600))
    parts.append(pivot(join("Head", hd), (0, -.42, 1.3)))
    finish("reindeer", parts)


def puppy():
    """Asleep in a basket, in a nightcap."""
    reset()
    b, f, l = mat("wood__basket", "#b98048", .85), mat("fur__puppy", "#b97a42", .95), mat("fur__puppy_l", "#f1dcbc", .95)
    p = []
    for i in range(6):  # woven round posts
        for q in range(2):
            pts = [((.5 + i * .012 + .014 * math.sin(k * math.pi / 2 + (i + q) * math.pi)) * math.cos(k * math.tau / 40), (.5 + i * .012 + .014 * math.sin(k * math.pi / 2 + (i + q) * math.pi)) * math.sin(k * math.tau / 40) * .74, .05 + i * .05 + q * .024) for k in range(41)]
            p.append(tube("w", pts[::2] if q else pts[1::2] + [pts[1]], .017, b, res=1))
    for k in range(20):
        a = k * math.tau / 20
        p.append(tube("po", [(.5 * math.cos(a), .37 * math.sin(a), .02), (.575 * math.cos(a), .425 * math.sin(a), .35)], .014, b, res=1))
    p += [orb("bl", .48, mat("plaid_green__bed", "#ffffff", .95), (0, 0, .2), (1, .72, .34)), body("p", blend(.05, ball((.08, 0, .38), .25, (1.35, .95, .72)), ball((-.28, -.12, .4), .155, (1.1, 1, .85)), ball((.3, -.1, .3), .1)), f, .017, 3200),
          body("mz", blend(.02, ball((-.38, -.21, .36), .075, (1.2, 1, .75)), ball((-.18, -.27, .29), .052, (1.5, .9, .7))), l, .011, 900), orb("n", .028, mat("eye_black", "#0d0a09", .05), (-.475, -.27, .385), (1, .9, .8), u=14, v=10)]
    for s in LR:
        p.append(body("er", limb([(-.22 + s * .09, -.13 + s * .05, .53), (-.22 + s * .15, -.16 + s * .06, .45), (-.22 + s * .15, -.18 + s * .05, .36)], [.03, .045, .03]), mat("fur__puppy_d", "#7a4c26", .95), .012, 500))
    for x in (-.36, -.27):
        p.append(tube("e", [(x - .03, -.295, .425), (x, -.305, .412), (x + .03, -.295, .425)], .006, mat("eye_black", "#0d0a09", .05), res=2))
    cap = limb([(-.24, -.08, .52), (-.16, -.03, .66), (.02, .02, .68), (.13, 0, .58)], [.12, .09, .055, .025], 22)
    p += [body("cp", creases(cap, [((-.24, -.14, .66), (-.08, -.12, .58), .012), ((-.12, -.1, .74), (0, -.07, .63), .012)], .014), mat("knit__cap", "#ab2530", .95), .011, 2200),
          body("cr", ring((-.25, -.09, .525), .115, .026), mat("fur__trim", "#f7f0e2", .95), .014, 900), body("pm", ball((.15, 0, .55), .04), mat("fur__trim", "#f7f0e2", .95), .012, 260)]
    join("puppy", p)
    export("puppy")


def teddy():
    """Well loved."""
    reset()
    f, l, th = mat("fur__teddy", "#a96a34", .95), mat("fur__teddy_light", "#e6c896", .95), mat("felt__thread", "#4a2d18", .9)
    b = blend(.018, ball((0, 0, .19), .15, (1, .88, 1.05)), ball((0, -.02, .43), .136, (1.06, .95, .95)), *[limb([(s * .12, -.02, .27), (s * .2, -.12, .26), (s * .16, -.22, .28)], [.046, .045, .043]) for s in LR], *[limb([(s * .09, -.03, .1), (s * .15, -.17, .08)], [.055, .056]) for s in LR],
              *[cut(.006, ball((s * .115, 0, .54), .05, (1, .6, 1)), ball((s * .117, -.05, .54), .034)) for s in LR])
    p = [body("b", b, f, .012, 3800), body("mz", ball((0, -.145, .405), .056, (1.1, .75, .85)), l, .009, 420), orb("n", .02, mat("leather", "#251d1d", .34), (0, -.21, .425), (1.35, .7, .85), u=12, v=8), orb("bt", .021, mat("leather", "#251d1d", .34), (-.055, -.158, .47), (1, .5, 1), u=12, v=8),
         lathe("bb", [(0, .006), (.012, .005), (.019, .009), (.024, .006), (.024, 0), (0, -.004)], mat("bobble", "#3e6ea8", .3), (.055, -.163, .47), (math.pi / 2, 0, 0), segs=16)]
    for s in LR:
        p.append(body("ft", ball((s * .163, -.228, .078), .042, (1, .35, 1)), mat("felt__toe", "#dcc190", .95), .007, 300))
    p.append(dashes("sm", [(-.03, -.198, .392), (0, -.205, .384), (.03, -.198, .392)], [(0, -1, 0)] * 3, th, .012, .006, .005, .005))
    p.append(dashes("seam", [(0, front(b, 0, z), z) for z in (.32, .27, .22, .17, .12)], [(0, -1, .1)] * 5, th, .012, .012, .006, .022))
    q = mat("ribbon__red", "#a8242f", .42)
    from bl import bow
    p += [strap("nk", b, (0, -.01, .315), (0, .1, 1), .015, .018, q, 40, 2, .2, tuck=.03)] + bow((0, -.155, .32), q, .55, tails=True)
    join("teddy", p)
    export("teddy")


def penguin():
    """An inflatable lawn penguin: shiny vinyl, welded seams, and an air valve."""
    reset()
    n, w, o, r = mat("vinyl_navy", "#25407f", .28), mat("vinyl_white", "#f4f1e8", .28), mat("vinyl_orange", "#e88f2c", .28), mat("vinyl_red", "#b82a34", .3)
    b = blend(.3, ball((0, 0, .6), .8, (1, .94, .76)), ball((0, -.01, 1.24), .5, (1, .95, .98)))
    b = meet(.08, b, side((0, 0, .03), (0, 0, -1)))
    rnd = np.random.default_rng(4)
    puck_ = []
    for i in range(46):  # puckers along the welded seam
        t = i * math.tau / 46
        d = np.array([math.sin(t), 0, math.cos(t)])
        q = reach(b, (0, .05, .85), d, 1.4)
        puck_.append((q + (0, -.05, 0), q + (0, -.05 - rnd.uniform(.12, .3), 0) - d * .05, .012))
    face = blend(.05, *[ball((s * .16, -.5, 1.33), .21, (1, 1, 1.1)) for s in LR], ball((0, -.5, 1.16), .2, (1.5, 1, .7)))
    whole = blend(.02, b, *[limb([(s * .66, 0, 1.0), (s * .88, -.02, .8), (s * .98, -.03, .55)], [.13, .16, .07]) for s in LR])
    p = [body("b", creases(whole, puck_, .02), n, .024, 14000), strap("weld", b, (0, .05, .85), (0, 1, 0), .008, .03, n, 100, 2, 1.4, tuck=.03),
         body("bl", meet(.006, grow(b, .008), ball((0, -.62, .58), .58, (1, 1, .88))), w, .017, 5200), body("fc", meet(.006, grow(b, .008), face), w, .014, 3600)]
    y = front(b, 0, 1.24)
    p += [body("bk", blend(.006, ball((0, y - .03, 1.23), .12, (1.15, 1.25, .5)), ball((0, y - .03, 1.19), .09, (1, 1.05, .45))), o, .01, 1500), lathe("valve", [(.05, 0), (.05, .02), (.03, .025), (.03, .05), (0, .05)], w, (.62, -.36, .33), (Q, 0, .9), segs=16)]
    for s in LR:
        p += bead(s * .165, front(b, s * .165, 1.38) - .012, 1.38, .075, 1.1)
        p += [body("ck", meet(.004, grow(b, .012), ball((s * .33, -.42, 1.24), .085, (1, 1.6, .75))), mat("vinyl_pink", "#e58a86", .3), .011, 700), body("ft", meet(.02, blend(.03, *[ball((s * .34 + q * .1, -.72, .085), .1, (1, 1.5, .8)) for q in (-1, 0, 1)], ball((s * .34, -.55, .09), .2, (1, 1, .5))), side((0, 0, .008), (0, 0, -1))), o, .016, 1800)]
    k = mat("knit__scarf_red", "#a8242f", .95)
    p += [strap("sc", b, (0, 0, 1.02), (0, 0, 1), .085, .06, k, 90, 5, .9, tuck=.05), body("se", creases(limb([(.42, -.47, 1.0), (.5, -.63, .82), (.47, -.71, .56)], [.08, .085, .09]), [((.4, -.6, .95), (.5, -.72, .7), .02), ((.48, -.56, .92), (.56, -.7, .68), .02)], .02), k, .014, 2000)]
    for i in range(6):
        p.append(tube("fr", [(.4 + i * .03, -.72, .5), (.39 + i * .033, -.74, .38)], .013, k, [1, .8], res=2))
    cap = [body("cp", creases(meet(.006, grow(b, .045), side((0, .02, 1.56), (0, -.12, -1))), [((math.sin(t) * .1, math.cos(t) * .1, 1.8), (math.sin(t) * .42, math.cos(t) * .42, 1.6), .02) for t in np.linspace(0, math.tau, 12)[:-1]], .025), k, .014, 3200),
           body("cb", ring((0, .015, 1.575), .39, .055, (.08, 0, 0), (1.02, .97)), mat("fur__white", "#fbf4e6", .95), .024, 1500), body("pm", ball((0, .02, 1.84), .105), mat("fur__white", "#fbf4e6", .95), .02, 600)]
    join("penguin", p + cap)
    export("penguin")


def vacuum():
    """A robot vacuum that the kids have given a face. Drives along +X; the cat sits on top."""
    reset()
    from models_traps import googly, paint
    P = paint()
    t, dark = mat("vinyl_teal", "#1f8f88", .3), mat("vinyl_dark", "#26282c", .4)
    d = puck((0, 0, .15), .56, .11, .022)
    p = [body("d", cut(.003, d, cut(.001, puck((0, 0, .26), .425, .012, .004), puck((0, 0, .26), .415, .03, .004))), t, .0125, 7000), strap("bm", d, (0, 0, .125), (0, 0, 1), .05, .035, P["haz"], 90, 4, .9, tuck=.05), strap("rb", d, (0, 0, .062), (0, 0, 1), .012, .04, dark, 90, 2, .9, tuck=.05),
         body("cu", creases(puck((0, 0, .29), .33, .045, .04), [((.1 * math.cos(a), .1 * math.sin(a), .335), (.34 * math.cos(a), .34 * math.sin(a), .31), .012) for a in np.linspace(0, math.tau, 14)[:-1]], .015), mat("knit__vaccush", "#a8242f", .95), .012, 3000)]
    p += googly(P, .26, -.47, .33, .115, .45, P["yel"])
    for i in range(9):
        p.append(tube("br", [(.5, -.24 + i * .06, .04), (.62, -.26 + i * .065, .05), (.72, -.29 + i * .073, .012)], .009, P["red"], [1, .9, .4], res=1))
    p += [orb("led", .03, mat("led", "#ff5a4a", .3, 0, 4.0), (-.3, -.36, .262), (1, 1, .5)), cyl("sen", .07, .05, dark, (.44, 0, .27), bevel=.008, segs=20), cyl("on", .045, .02, mat("tin", "#b9c4cc", .3, 1.0), (-.46, .02, .262), bevel=.005, segs=20)]
    join("vacuum", p)
    export("vacuum")


if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        globals()[g]()
