"""Things Santa carries, and the fireside he starts from.

blender -b --factory-startup -P art_source/models_hands.py -- wrap_guitar wrap_dino wrap_bike yarnball stocking hearth candle plate
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
from bl import ball as orb, bow, box, cyl, dashes, export, join, lathe, mat, reset, sheet, tag, tube, unit  # noqa: E402
from clay import ball, between, blend, body, creases, cut, facets, front, grow, limb, lumpy, meet, puck, ring, side, slab, strap  # noqa: E402

LR = (-1, 1)
Q = math.pi / 2


def paper(f, seed):
    return facets(f, .0042, seed)


def wrap_guitar():
    """Fooling nobody."""
    reset()
    p, r = mat("wrap_red__paper", "#ffffff", .5), mat("ribbon__cream", "#f1dfb6", .42)
    f = blend(.05, ball((0, 0, .27), .27, (1, .4, .98)), ball((0, 0, .57), .2, (1, .42, .95)), limb([(0, 0, .6), (0, -.01, .9), (0, 0, 1.14)], [.07, .055, .052]), slab((0, 0, 1.2), (.075, .04, .1), .012))
    f = meet(.004, f, side((0, 0, .012), (0, 0, -1)))
    parts = [body("g", paper(f, 3), p, .0115, 7000), strap("r1", f, (0, 0, .43), (0, 0, 1), .028, .007, r, reach=.5), strap("r2", f, (0, 0, .98), (0, 0, 1), .02, .007, r, 48, reach=.3)]
    export_one("wrap_guitar", parts + bow((0, -.135, .43), r, 1.0) + bow((0, -.075, .98), r, .55, tails=False) + tag((.06, -.12, .36)))


def wrap_dino():
    """A tyrannosaurus. In paper."""
    reset()
    p, r = mat("wrap_green__paper", "#ffffff", .5), mat("ribbon__red", "#a8242f", .42)
    legs = [blend(.05, limb([(s * .13, .03, .34), (s * .15, .02, .16), (s * .15, -.01, .06)], [.13, .085, .07]), ball((s * .15, -.05, .05), .085, (.9, 1.4, .6))) for s in LR]
    trunk = blend(.1, ball((0, .04, .4), .22, (.9, 1.15, 1)), ball((0, -.06, .6), .16), limb([(0, .16, .38), (0, .42, .26), (0, .66, .16)], [.16, .09, .03]))
    head = blend(.035, ball((0, -.16, .83), .15, (.92, 1.1, .85)), ball((0, -.32, .84), .11, (.95, 1.25, .62)), limb([(0, -.14, .72), (0, -.34, .73)], [.08, .06]))
    arms = [limb([(s * .13, -.16, .58), (s * .15, -.25, .53), (s * .13, -.3, .56)], [.045, .036, .03]) for s in LR]
    f = blend(.04, trunk, head, *legs, *arms)
    spikes = [slab((0, .03 + i * .1, .74 - i * .085), (.016, .045 - i * .004, .06 - i * .006), .004, (.8, 0, 0)) for i in range(5)]
    f = meet(.004, blend(.012, f, *spikes), side((0, 0, .01), (0, 0, -1)))
    parts = [body("d", paper(f, 7), p, .0115, 9000), strap("r", f, (0, -.1, .69), (0, .42, 1), .024, .008, r, 64, reach=.3)]
    export_one("wrap_dino", parts + bow((0, -.245, .64), r, .92) + tag((.07, -.22, .58)))


def wrap_bike():
    """Nobody has ever been fooled by a wrapped bicycle."""
    reset()
    p, r = mat("wrap_blue__paper", "#ffffff", .5), mat("ribbon__gold", "#cf9a45", .38)
    wheels = [puck((x, 0, .25), .25, .042, .012, (Q, 0, 0)) for x in (-.38, .38)]
    f = blend(.03, *wheels, limb([(-.38, 0, .25), (-.12, 0, .52), (.27, 0, .55), (.38, 0, .25)], [.045, .045, .045, .042]), limb([(-.12, 0, .52), (.02, 0, .25), (.27, 0, .55)], [.042, .042, .042]),
              limb([(-.12, 0, .5), (-.15, 0, .64)], [.038, .038]), ball((-.17, 0, .68), .1, (1.35, .7, .42)), limb([(.28, 0, .54), (.25, 0, .74)], [.042, .04]),
              limb([(.21, -.24, .75), (.25, -.08, .76), (.25, .08, .76), (.21, .24, .75)], [.042, .038, .038, .042]))
    f = meet(.004, f, side((0, 0, .008), (0, 0, -1)))
    parts = [body("b", paper(f, 5), p, .0115, 10000), strap("r", f, (.07, 0, .535), (1, 0, 0), .024, .007, r, 40, reach=.16), strap("r2", f, (.25, .15, .757), (0, 1, 0), .02, .006, r, 32, reach=.12)]
    export_one("wrap_bike", parts + bow((.25, -.06, .8), r, 1.05) + tag((-.1, -.06, .5)))


def yarnball():
    """Wound by hand, one strand at a time."""
    reset()
    y = mat("knit__yarn", "#d99a32", .95)
    rnd = random.Random(4)
    p = [orb("b", .155, y, (0, 0, .17), u=16, v=10)]
    for i in range(52):
        ax = unit([rnd.gauss(0, 1) for _ in range(3)])
        x = unit(np.cross(ax, (.3, .5, .8)))
        z = np.cross(ax, x)
        off, R = ax * rnd.uniform(-.05, .05), .164 + .004 * (i % 4)
        rows = []
        for k in range(23):
            t = k / 22 * math.tau
            d = x * math.cos(t) + z * math.sin(t)
            c = np.array([0, 0, .17]) + off + d * math.sqrt(R * R - off @ off)
            rows.append([c + (d * math.cos(a) + ax * math.sin(a)) * .0105 for a in (0, 1.57, 3.14, 4.71)])
        p.append(sheet("s", rows, y, lambda i, j: (j * .02, i * .045), 80, True, tone=rnd.uniform(.82, 1.08)))
    p.append(tube("tail", [(.1, -.1, .06), (.25, -.14, .015), (.36, -.05, .013), (.5, -.12, .013)], .0105, y, res=2))
    export_one("yarnball", p)


def stocking():
    """Hangs from its loop at the origin. The toe points to the right."""
    reset()
    k, f, t = mat("knit__sock", "#9a2630", .95), mat("fur__cuff", "#f4ead6", .95), mat("knit__toe", "#e2cfa6", .95)
    leg = limb([(0, 0, -.12), (0, 0, -.42), (.015, 0, -.66), (.17, -.01, -.8), (.33, -.015, -.79)], [.17, .165, .172, .155, .13], 26)
    flat = lambda p: leg(p * np.array([1, 1.75, 1])) * .62
    sock = creases(meet(.004, flat, side((0, 0, -.1), (0, 0, 1))), [((-.16, -.1, -.6), (.02, -.12, -.67), .012), ((-.1, -.12, -.5), (.12, -.1, -.55), .009), ((.05, -.12, -.72), (.16, -.1, -.62), .01), ((-.14, -.1, -.28), (.05, -.12, -.33), .008), ((.02, -.12, -.2), (.15, -.08, -.26), .007)], .02)
    heel, toe = ball((-.13, 0, -.74), .16, (1, 1.4, 1)), ball((.42, 0, -.8), .2, (1, 1.4, 1))
    parts = [body("sock", sock, k, .012, 7000), body("heel", meet(.003, grow(sock, .006), heel), t, .008, 2400), body("toe", meet(.003, grow(sock, .006), toe), t, .008, 2400),
             body("cuff", slab((0, 0, -.115), (.215, .125, .1), .05), f, .016, 1500), tube("loop", [(-.17, .02, -.03), (-.21, .02, .05), (-.17, .02, .09), (-.13, .02, .05), (-.17, .02, -.03)], .011, mat("ribbon__red", "#a8242f", .42), res=2)]
    th = mat("felt__thread", "#7d1c26", .9)
    for c, r, a0, a1 in (((-.13, -.74), .148, -.15, 1.7), ((.42, -.8), .188, 1.9, 4.0)):
        A = np.linspace(a0, a1, 24)
        P = [(c[0] + r * math.cos(a), c[1] + r * math.sin(a)) for a in A]
        parts.append(dashes("st", [(x, front(grow(sock, .008), x, z), z) for x, z in P], [(0, -1, 0)] * 24, th))
    export_one("stocking", parts)


def hearth():
    """The big fireplace on the title screen. Its opening is 2.5 wide."""
    reset()
    b, b2 = mat("brick__hearth", "#9c5247", .9), mat("brick__inner", "#5a332c", .95)
    w, w2, st = mat("wood__beam", "#7a4a2b", .55), mat("wood__beam2", "#6a3f25", .6), mat("stone", "#8f8576", .85)
    p = []
    for s in LR:
        p.append(box("leg", (.62, .9, 1.4), b, (s * 1.56, 0, .82), bevel=.025))
        p.append(box("plinth", (.74, 1.02, .2), st, (s * 1.56, 0, .2), bevel=.03))
        p.append(box("corb", (.2, .5, .34), w2, (s * 1.62, -.42, 1.86), bevel=.05, segs=5))
        p.append(box("in", (.06, .8, 1.3), b2, (s * 1.24, .05, .75), bevel=.0))
    p += [box("lintel", (3.74, .9, .48), b, (0, 0, 1.64), bevel=.025), box("arch", (2.5, .94, .12), st, (0, -.01, 1.36), bevel=.03), box("back", (2.6, .1, 1.5), b2, (0, .42, .75), bevel=0),
          box("beam", (4.5, 1.16, .2), w, (0, -.1, 2.06), bevel=.05, segs=5), box("beam2", (4.2, 1.02, .08), w2, (0, -.06, 1.93), bevel=.03),
          box("breast", (3.2, .6, 3.2), b, (0, .15, 3.75), bevel=.02), box("base", (4.9, 1.75, .13), st, (0, -.35, .065), bevel=.045)]
    iron = mat("iron", "#25231f", .5, .6)
    for x in (-.7, -.35, 0, .35, .7):
        p.append(box("bar", (.04, .55, .04), iron, (x, -.02, .27), bevel=.01))
    p += [box("front", (1.7, .04, .04), iron, (0, -.3, .3), bevel=.01)]
    for s in LR:
        p += [box("dog", (.05, .06, .42), iron, (s * .82, -.3, .3), bevel=.015), orb("kn", .055, mat("brass", "#b98a45", .3, .8), (s * .82, -.3, .55))]
    lg, ends = mat("wood__log", "#5c3b27", .95), mat("logend", "#c79763", .9)
    for x, y, z, r, L in ((-.12, .06, .36, .05, 1.3), (.16, -.12, .37, -.12, 1.15), (.02, -.02, .52, .28, 1.05)):
        p.append(cyl("log", .09, L, lg, (x, y, z), (0, Q, r), bevel=.02, segs=18))
        for s in LR:
            p.append(cyl("le", .078, .012, ends, (x + s * L / 2 * math.cos(r), y + s * L / 2 * math.sin(r), z), (0, Q, r), bevel=.003, segs=18))
    export_one("hearth", p)


def candle():
    reset()
    wax, brass = mat("wax", "#f3e4c4", .45), mat("brass", "#b98a45", .3, .85)
    f = blend(.02, puck((0, 0, .2), .075, .17, .018), *[limb([(math.cos(a) * .075, math.sin(a) * .075, .36), (math.cos(a) * .083, math.sin(a) * .083, z)], [.016, .022]) for a, z in ((-1.2, .24), (-2.0, .17), (-.3, .28), (.9, .2), (2.4, .26))])
    p = [body("wax", cut(.012, f, ball((0, 0, .385), .055, (1, 1, .5))), wax, .008, 3200), lathe("dish", [(0, 0), (.13, 0), (.17, .035), (.175, .045), (.16, .042), (.1, .022), (0, .022)], brass, segs=36),
         tube("wick", [(0, 0, .35), (.004, 0, .4), (.012, 0, .425)], .006, mat("soot", "#1c1513", .95), res=3), body("ear", ring((.2, 0, .045), .045, .012, (Q, 0, 0)), brass, .007, 400)]
    export_one("candle", p)


def plate():
    reset()
    c = mat("plate", "#f7f1e4", .2)
    export_one("plate", [lathe("p", [(0, 0), (.42, 0), (.46, .02), (.84, .1), (.86, .115), (.83, .118), (.45, .05), (0, .04)], c, segs=64),
                         lathe("rim", [(.74, .1), (.79, .1105), (.79, .114), (.74, .103)], mat("rimred", "#a3303a", .3), segs=64)])


def export_one(name, parts):
    join(name, parts)
    export(name)


if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        globals()[g]()
