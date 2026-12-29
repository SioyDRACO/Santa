"""The village outside: turned firs, half-timbered houses, a lamp and a fence, all standing in cotton snow.

blender -b --factory-startup -P art_source/toys_street.py -- [names]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wood import *  # noqa: E402,F403


def snowy(prof, m, z, loc=(0, 0, 0), n=40, seed=1):
    """A drift sitting on something round."""
    r = random.Random(seed)
    k = [r.uniform(0, TAU) for _ in range(3)]
    return turned("snow", prof, m, segs=n, loc=loc, wobble=lambda a, q: .07 * math.sin(a * 3 + k[0]) + .05 * math.sin(a * 5 + k[1]) + .03 * math.sin(a * 8 + k[2]))


def pine():
    """Four stacked cones on a stick, like the ones that come in a bag."""
    white = paint("snow", rough=.85)
    p = [turned("stem", rounded([(0, 0), (.1, 0), (.08, .5), (0, .5)], .01), bare("walnut"), segs=18)]
    p.append(turned("foot", rounded([(0, 0), (.3, 0), (.31, .05), (.26, .08), (0, .08)], .014), bare("oak"), segs=30))
    for i, (z, r, h) in enumerate(((.36, .74, .72), (.82, .60, .66), (1.24, .46, .6), (1.62, .32, .62))):
        p.append(turned("cone", rounded([(0, z), (r, z), (r * 1.02, z + .05), (r * .22, z + h), (0, z + h)], .022), paint("leaf" if i % 2 else "#2f6b4a", "pine%d" % (i % 2), .6), segs=44))
        p.append(snowy([(0, z + h * .60), (r * .52, z + h * .42), (r * .60, z + h * .40), (r * .56, z + h * .50), (r * .28, z + h * .9), (0, z + h * .93)], white, z, seed=i))
    p.append(snowy([(0, 2.06), (.12, 2.02), (.1, 2.14), (.03, 2.3), (0, 2.31)], white, 2, seed=9))
    whole("pine", p, rays=24)


def cottage(name, wall, roof, seed, w=2.6, d=2.2, h=1.7, tall=1.6):
    """Painted board, dark beams nailed on top, and somebody still up."""
    r = random.Random(seed)
    beam, white, lit = bare("walnut"), paint("snow", rough=.85), glow("#ffc266", 2.4, "window")
    p = [block("body", (w, d, h), paint(wall, rough=.6), .02, (0, 0, 0))]
    top = saw("gable", [(-w / 2, 0), (w / 2, 0), (0, tall)], d, paint(wall, rough=.6), .01, (0, 0, h))
    p.append(top)
    f = -d / 2 - .015
    for x in np.linspace(-w / 2 + .06, w / 2 - .06, 5):
        p.append(block("post", (.1, .05, h), beam, .01, (x, f, 0), segs=2))
    for z in (0, h * .5, h - .05):
        p.append(block("beam", (w, .055, .1), beam, .01, (0, f, z), segs=2))
    for s in (-1, 1):
        p.append(rod("brace", [(s * (w / 2 - .1), f, .1), (s * (w / 4), f, h * .5)], [.045, .045], beam, .6, 8, 3, blunt=True))
        p.append(rod("brace", [(s * (w / 2 - .06), f, h + .08), (s * .04, f, h + tall * .88)], [.05, .05], beam, .6, 8, 3, blunt=True))
    p.append(block("king", (.1, .05, tall * .86), beam, .01, (0, f, h), segs=2))

    def win(x, z, a, b):
        q = [block("lit", (a, .03, b), lit, .004, (x, f - .006, z), segs=1)]
        q += [block("fr", (a + .08, .06, .045), paint("white"), .008, (x, f - .015, k), segs=2) for k in (z - .03, z + b - .01)]
        q += [block("fr", (.045, .06, b + .06), paint("white"), .008, (x + e * (a / 2 + .01), f - .015, z - .03), segs=2) for e in (-1, 1)]
        q += [block("bar", (.025, .045, b), paint("white"), .004, (x, f - .015, z), segs=1), block("bar", (a, .045, .025), paint("white"), .004, (x, f - .015, z + b / 2), segs=1)]
        q.append(cushion("drift", (a + .1, .12, .06), white, (x, f - .03, z - .0), k=4))
        return q
    p += win(-w * .27, h * .58, .36, .42) + win(w * .27, h * .58, .36, .42) + win(0, h + tall * .22, .34, .38)
    p.append(block("door", (.52, .06, .92), paint(roof, rough=.5), .02, (0, f - .01, .02)))
    p.append(ball("knob", .03, metal("brass"), (.17, f - .06, .46), u=12, v=8))
    p.append(hoop("wreath", .12, .035, paint("leaf", rough=.7), 1, 12, .25, 40, 8, (0, f - .06, .68), (math.pi / 2, 0, 0)))
    p.append(block("step", (.8, .3, .07), paint("#8b919c", "stone", .8), .015, (0, f - .15, 0)))
    a = math.atan2(tall, w / 2)
    L = math.hypot(tall, w / 2) + .34
    for s in (-1, 1):
        n = 6
        for i in range(n):  # shingles, in rows
            k = (i + .5) / n
            q = block("row", (L / n + .05, d + .46, .05), paint(roof, rough=.6), .012, (0, 0, 0), segs=2)
            c = Vector((s * (w / 2 + .17 - (w / 2 + .17) * k), 0, h - .16 + (tall + .24) * k))
            p += move(q, c, 0, tip=(0, s * (a - .07)))
        # A thick duvet of snow, hanging over the edge

        def f_(u, v, s=s):
            k = u
            x = s * ((w / 2 + .24) * (1 - k))
            z = h - .20 + (tall + .30) * k + .09
            y = (v - .5) * (d + .56)
            puff = .10 * (1 - (2 * v - 1) ** 8) * (1 - .9 * max(0, .12 - k) / .12) + .02 * math.sin(y * 5 + s) * math.sin(k * 9 + 1)
            drip = -.06 * abs(math.sin(y * 4.1 + s * 2)) * (k < .06)
            return (x + s * puff * math.sin(a), y, z + puff * math.cos(a) + drip)
        join("SnowR" if s > 0 else "SnowL", [shell("snow", f_, white, 26, 26, .05)], (s * w * .3, 0, h + tall * .4))
    p.append(rod("ridge", [(0, -(d / 2 + .28), h + tall + .2), (0, d / 2 + .28, h + tall + .2)], [.13, .13], white, .8, 14, 6))
    p += [block("chim", (.34, .34, .8), paint("#a3523a", "brick", .75), .02, (w * .24, .3, h + tall * .5)), cushion("cs", (.44, .44, .16), white, (w * .24, .3, h + tall * .5 + .84), k=5)]
    join("House", p, (0, 0, 0))
    export(name, rays=20, reach=.5)


def lamppost():
    dark = paint("#2c3440", "iron", .45)
    p = [turned("post", rounded([(0, 0), (.16, 0), (.17, .05), (.1, .12), (.06, .2), (.05, .3), (.035, .36), (.032, 1.7), (.055, 1.74), (.04, 1.8), (0, 1.8)], .012), dark, segs=24)]
    p.append(turned("glass", rounded([(0, 1.8), (.08, 1.8), (.13, 2.08), (0, 2.08)], .006), glow("#ffd68c", 3.2, "lamp"), segs=6))
    p.append(turned("roof", rounded([(0, 2.06), (.18, 2.06), (.05, 2.2), (.02, 2.28), (0, 2.28)], .01), dark, segs=6))
    p.append(snowy([(0, 2.13), (.13, 2.115), (.11, 2.17), (.03, 2.24), (0, 2.245)], paint("snow", rough=.85), 2, n=24))
    p.append(rod("bar", [(-.16, 0, 1.55), (.16, 0, 1.55)], [.014, .014], dark, sides=8, n=3))
    whole("lamppost", p, rays=20)


def fence():
    w = paint("cream", rough=.7)
    white, p = paint("snow", rough=.85), []
    for z in (.2, .48):
        p.append(block("rail", (2.0, .035, .07), w, .008, (0, .02, z), segs=2))
    for i in range(8):
        x = -.875 + i * .25
        p.append(saw("pale", [(-.06, 0), (.06, 0), (.06, .62), (0, .72), (-.06, .62)], .035, w, .008, (x, -.015, 0), segs=2))
        p.append(cushion("s", (.11, .08, .05), white, (x, -.01, .69), k=3))
    whole("fence", p, rays=16)


def snowfield():
    """Cotton wool, pulled about until it looked right."""
    r = random.Random(3)
    waves = [(r.uniform(.05, .5), r.uniform(.05, .5), r.uniform(0, 6), r.uniform(.03, .14)) for _ in range(14)]

    def f(u, v):
        x, y = (u - .5) * 64, (v - .5) * 44
        z = sum(a * math.sin(kx * x + ky * y + q) for kx, ky, q, a in waves)
        away = min(1, max(0, (max(abs(x) / 8.5, abs(y) / 6.2) - 1) / .5))  # flat where the house stands
        return (x, y, z * away * 1.2 + .22 * away)
    o = mesh("Snow", [f(i / 120, j / 90) for j in range(91) for i in range(121)], [(j * 121 + i, j * 121 + i + 1, (j + 1) * 121 + i + 1, (j + 1) * 121 + i) for j in range(90) for i in range(120)], paint("snow", "ground", .95))
    whole("snowfield", [o], ground=False, rays=8, reach=1.5)


W, FRONT, TALL, K = 12.0, -5.0, 4.1, .16  # the same house as in toys_room.py


def front():
    """The front of the dolls' house, in two halves on hinges."""
    from toys_play import text
    beam, white, snow, lit = bare("walnut"), paint("white", rough=.6), paint("snow", rough=.85), glow("#ffbe62", 1.7, "frontwin")
    y, mid = FRONT - .09, W / 2
    for name, x0, x1 in (("FrontL", -K, mid), ("FrontR", mid, W + K)):
        p = [block("wall", (x1 - x0 - .008, .14, TALL + .3), paint("cream", "plaster", .75), .012, ((x0 + x1) / 2, y, -.25))]
        p.append(block("inside", (x1 - x0 - .1, .02, TALL), bare("birch"), 0, ((x0 + x1) / 2, y + .075, 0)))
        f = y - .09
        n = 5
        for i in range(n):
            x = x0 + .14 + (x1 - x0 - .28) * i / (n - 1)
            p.append(block("post", (.2, .1, TALL + .02), beam, .016, (x, f, 0), segs=2))
        for z, h in ((-.24, .3), (TALL * .5 - .1, .18), (TALL - .16, .22)):
            p.append(block("beam", (x1 - x0 - .02, .12, h), beam, .016, ((x0 + x1) / 2, f, z), segs=2))
        s = 1 if name == "FrontR" else -1
        out = x1 if s > 0 else x0
        for z0, z1 in ((.1, TALL * .5 - .1), (TALL * .5 + .1, TALL - .18)):
            a, b = out - s * .2, out - s * 1.55
            p.append(rod("brace", [(a, f, z0), (b, f, z1)] if z0 < 1 else [(b, f, z0), (a, f, z1)], [.09, .09], beam, .5, 8, 3, blunt=True))

        def win(x, z, w, h):
            q = [block("lit", (w, .03, h), lit, .004, (x, f - .012, z), segs=1)]
            q += [block("fr", (w + .2, .13, .1), white, .012, (x, f - .03, k), segs=2) for k in (z - .07, z + h - .03)]
            q += [block("fr", (.1, .13, h + .1), white, .012, (x + e * (w / 2 + .04), f - .03, z - .05), segs=2) for e in (-1, 1)]
            q += [block("bar", (.045, .07, h), white, .006, (x, f - .03, z), segs=1), block("bar", (w, .07, .045), white, .006, (x, f - .03, z + h * .55), segs=1)]
            q.append(block("sill", (w + .34, .26, .07), bare("oak"), .014, (x, f - .08, z - .13)))
            q.append(cushion("drift", (w + .28, .24, .13), snow, (x, f - .1, z - .035), k=6))
            for e in (-1, 1):
                q.append(block("shut", (w * .42, .05, h + .06), paint("teal", rough=.6), .014, (x + e * (w * .5 + .1 + w * .22), f - .035, z - .03)))
                q += [block("slat", (w * .32, .03, .035), paint("#4d9a97", "slat", .6), .006, (x + e * (w * .5 + .1 + w * .22), f - .065, z + .1 + j * (h - .1) / 6), segs=1) for j in range(6)]
            return q
        p += win(mid + s * 3.95, .55, 1.15, 1.1) + win(mid + s * 3.95, 2.45, 1.0, 1.05) + win(mid + s * 1.75, 2.45, 1.0, 1.05)
        if s > 0:
            p += win(mid + 1.95, .55, .9, 1.1)
        # Half of the front door, wreath and all
        d = mid + s * .5
        p.append(block("door", (.99, .1, 1.85), paint("leaf", rough=.4), .014, (d, f - .02, .0)))
        p.append(block("glass", (.55, .03, .5), lit, .006, (d, f - .065, 1.12), segs=1))
        for z, h in ((.15, .75),):
            p.append(saw("panel", rounded([(-.3, 0), (.3, 0), (.3, h), (-.3, h)], .02), .05, paint("leaf", rough=.4), .012, (d, f - .07, z), holes=[rounded([(-.22, .08), (.22, .08), (.22, h - .08), (-.22, h - .08), (-.22, .08)], .02)[:-1]]))
        p.append(block("jamb", (.16, .2, 2.0), white, .02, (mid + s * 1.07, f - .03, 0)))
        p.append(block("head", (1.2, .22, .18), white, .02, (mid + s * .6, f - .04, 1.92)))
        p.append(cushion("cap", (1.24, .34, .16), snow, (mid + s * .6, f - .08, 2.15), k=6))
        if s > 0:
            p.append(ball("knob", .05, metal("brass"), (mid + .14, f - .12, .92), u=20, v=14))
        p.append(turned("lamp", rounded([(0, 0), (.07, 0), (.1, .2), (.05, .28), (0, .3)], .01), glow("#ffd68c", 3.0, "doorlamp"), segs=8, loc=(mid + s * 1.32, f - .14, 1.45)))
        p.append(turned("lampcap", rounded([(0, .2), (.13, .2), (.04, .33), (0, .35)], .01), paint("#2c3440", "iron", .45), segs=8, loc=(mid + s * 1.32, f - .14, 1.45)))
        for i in range(9):  # lights along the eaves
            x = x0 + (x1 - x0) * (i + .5) / 9
            c = ("#ffd27a", "#ff9a4a", "#7fc6a0", "#8fb8ff")[i % 4]
            p.append(ball("bulb", .06, glow(c, 3.2, "eave%d" % (i % 4)), (x, f - .16, TALL - .14 - .06 * math.sin((i % 3) * 1.5)), (.8, .8, 1.25), u=14, v=10))
        join(name, p, (x0 if s < 0 else x1, y, 0))
    export("front", rays=12, reach=.4, ground=False)


def roof():
    """Lifts off in one piece, snow and all."""
    r = random.Random(4)
    tiles = ["#7d4a3a", "#8a5443", "#734234"]
    D0, D1, ridge, top = FRONT - .55, 3.0 + K + .45, -1.0, TALL + 3.0
    white, p = paint("snow", rough=.85), []
    for y0, s in ((D0, 1), (D1, -1)):
        L = math.hypot(ridge - y0, top - TALL)
        a = math.atan2(top - TALL, abs(ridge - y0))
        rows = 9
        p.append(move(block("board", (W + 1.3, L, .12), bare("birch"), .02, (0, 0, 0)), (W / 2, (y0 + ridge) / 2, (TALL + top) / 2 - .04), 0, tip=(s * a, 0))[0])
        for i in range(rows):
            for j in range(24):
                w = (W + 1.3) / 24
                k = (i + .5) / rows
                if i > 5:
                    continue
                t = block("tile", (w - .02, L / rows + .1, .07), paint(tiles[r.randrange(3)], rough=.7), .02, (0, 0, 0), segs=2)
                p += move(t, (-.65 + w * (j + .5 + .25 * (i % 2)), y0 + (ridge - y0) * k, TALL + (top - TALL) * k + .09), 0, tip=(s * (a - .045), 0))

        def duvet(u, v, s=s, y0=y0, a=a, L=L):
            low = .30 + .05 * math.sin(u * 17) + .04 * math.sin(u * 41 + 1) + .06 * math.sin(u * 7 + s)
            k = low + (1.03 - low) * v
            puff = .20 * min(1, (k - low) / .07 + .02) ** .5 + .03 * math.sin(u * 30) * math.sin(k * 14)
            edge = min(1, min(u, 1 - u) / .02) ** .5
            return (-.7 + (W + 1.4) * u, y0 + (ridge - y0) * k - s * math.sin(a) * puff * edge, TALL + (top - TALL) * k + .1 + math.cos(a) * puff * edge)
        join("SnowF" if s > 0 else "SnowB", [shell("duvet", duvet, white, 90, 20, .08)], (W / 2, (y0 + ridge) / 2, (TALL + top) / 2))
    p.append(rod("ridge", [(-.7, ridge, top + .2), (W + .7, ridge, top + .2)], [.2, .2], white, .8, 16, 20))
    for x in (-K / 2, W + K / 2):  # the gable ends
        g = saw("gable", [(FRONT - .1, 0), (3.0 + K, 0), (ridge, top - TALL - .1)], K, paint("cream", "plaster", .75), .01)
        p += move(g, (x, 0, TALL), Q)
    from toys_room import bricks
    c = bricks(-.62, .62, 0, 3.6, 0, 1.1, .3, .17, 5)
    c.append(block("cap", (1.5, 1.36, .14), paint("#8b919c", "stone", .8), .03, (0, 0, 3.6)))
    c.append(block("hole", (.9, .75, .02), paint("ink", "sootdark", .9), 0, (0, 0, 3.745)))
    for x, y, w, d in ((0, -.55, 1.5, .3), (0, .55, 1.5, .3), (-.6, 0, .3, 1.0), (.6, 0, .3, 1.0)):
        c.append(cushion("cs", (w, d, .24), white, (x, y, 3.8), k=6))
    p += move(c, (2.75, 1.35, TALL + 1.2))
    for i in range(16):
        x, l = -.4 + i * .82 + r.uniform(-.2, .2), r.uniform(.18, .5)
        p.append(rod("ice", [(x, D0 - .02, TALL - .02), (x, D0 - .02, TALL - .02 - l)], [.035, .004], mat("paint__ice", "#dff0fb", .08), sides=8, n=5))
    join("Roof", p, (W / 2, 3.0 + K, TALL))
    export("roof", rays=10, reach=.5, ground=False)


Q = math.pi / 2


def yardwall():
    """The outside of the wall with the window in it, for when he needs some air."""
    beam, snow, pl = bare("walnut"), paint("snow", rough=.85), paint("cream", "plaster", .75)
    w, z0, z1, p = .85, .96, 2.71, []
    for x0, x1, a, b in ((-4, -w - .1, -.3, 4.1), (w + .1, 4, -.3, 4.1), (-w - .1, w + .1, -.3, z0 - .06), (-w - .1, w + .1, z1 + .1, 4.1)):
        p.append(block("wall", (x1 - x0, .16, b - a), pl, .004, ((x0 + x1) / 2, .1, a), segs=1))
    for x in (-3.6, -1.35, 1.35, 3.6):
        p.append(block("post", (.2, .1, 4.4), beam, .016, (x, -.02, -.3), segs=2))
    for z in (-.3, 2.95, 3.95):
        p.append(block("beam", (8, .12, .2), beam, .016, (0, -.03, z), segs=2))
    p.append(block("below", (2.6, .11, .14), beam, .014, (0, -.02, .55), segs=2))
    for s in (-1, 1):
        p.append(rod("brace", [(s * 1.45, -.02, 3.1), (s * 3.5, -.02, 3.9)], [.09, .09], beam, .5, 8, 3, blunt=True))
        p.append(rod("brace", [(s * 1.45, -.02, .7), (s * 3.5, -.02, 2.8)], [.09, .09], beam, .5, 8, 3, blunt=True))
    p.append(cushion("drift", (2.2, .34, .17), snow, (0, -.17, .97), k=8))
    p.append(cushion("eave", (8.6, .7, .4), snow, (0, -.15, 4.3), k=12))
    r = random.Random(2)
    for i in range(18):
        x, l = -4 + i * .47 + r.uniform(-.1, .1), r.uniform(.15, .5)
        p.append(rod("ice", [(x, -.32, 4.16), (x, -.32, 4.16 - l)], [.035, .004], mat("paint__ice", "#dff0fb", .08), sides=8, n=5))
    p.append(block("room", (2.2, .04, 2.4), glow("#ffc27a", .55, "roomglow"), 0, (0, 1.5, .7), segs=1))
    whole("yardwall", p, ground=False, rays=12, reach=.4)


def sign():
    """The sort of sign that hangs outside a shop that has been there for ever."""
    from toys_play import text
    b, gold, cream = metal("brass"), metal("#e2b45c", "goldleaf", .34), paint("cream", rough=.45)
    line = [(q[0], q[1]) for q in smooth([(-2.05, -.62, 0), (0, -.70, 0), (2.05, -.62, 0), (2.2, -.4, 0), (2.1, 0, 0), (2.2, .4, 0), (2.05, .62, 0), (1.0, .70, 0), (0, .92, 0), (-1.0, .70, 0), (-2.05, .62, 0), (-2.2, .4, 0), (-2.1, 0, 0), (-2.2, -.4, 0), (-2.05, -.62, 0)], 100)][:-1]
    p = [saw("board", line, .12, paint("#1f3f3a", "signboard", .45), .03)]
    p.append(saw("rim", [(x * .955, z * .9 + .008) for x, z in line], .135, gold, .006, segs=1, holes=[[(x * .94, z * .87 + .010) for x, z in line]]))
    p.append(text("Bad Day", .80, .05, paint("#f3c468", "signgold", .4), (0, -.075, .28), bevel=.008))
    p.append(text("to be", .42, .04, cream, (-1.30, -.075, -.25), (Q, -.1, 0), "Caveat", bevel=.004))
    p.append(text("Santa", .84, .05, paint("#d8332c", "signred", .35), (.42, -.075, -.29), bevel=.008))
    for x in (-1.5, 1.5):
        for i in range(8):
            p.append(hoop("link", .055, .013, b, 1.45, segs=20, sides=7, loc=(x, 0, .72 + i * .115), rot=(Q, 0, Q * (i % 2))))
    whole("sign", p, rays=16, reach=.2, ground=False)


def deer():
    """Turned body, four pegs, and antlers off a hazel bush."""
    b, d, c = bare("#b07a48", "deer"), bare("walnut"), paint("cream", rough=.6)
    p = [ball("body", .30, b, (0, 0, .98), (.88, 1.6, .92), u=44, v=28), ball("chest", .24, c, (0, -.24, .95), (.86, .98, .92), u=34, v=22), ball("rump", .12, c, (0, .42, 1.02), (1, .55, 1), u=22, v=14)]
    for s in (-1, 1):
        for y, k in ((-.26, -.02), (.28, .05)):
            p += [turned("leg", rounded([(0, 0), (.042, 0), (.046, .1), (.03, .4), (.066, .78), (.05, .86), (0, .86)], .01), b, [(-.1, .1, paint("ink", "hoof", .4))], segs=20, loc=(s * .15, y, 0), rot=(k, s * -.05, 0))]
    join("Body", p, (0, 0, .95))
    h = [rod("neck", [(0, -.36, 1.08), (0, -.52, 1.34), (0, -.55, 1.5)], [.14, .1, .095], b, sides=20, n=10), ball("ruff", .135, c, (0, -.46, 1.17), (.9, .7, 1.1), u=24, v=16)]
    h += [ball("head", .135, b, (0, -.62, 1.62), (.9, 1.15, .95), u=32, v=20), rod("snout", [(0, -.68, 1.60), (0, -.86, 1.55)], [.095, .078], b, sides=20, n=6), ball("nose", .05, paint("rust", "deernose", .25), (0, -.955, 1.575), u=20, v=14)]
    for s in (-1, 1):
        h += [ball("eye", .026, paint("ink", rough=.12), (s * .098, -.72, 1.67), u=14, v=10), rod("ear", [(s * .11, -.56, 1.7), (s * .24, -.55, 1.77), (s * .30, -.56, 1.76)], [.03, .045, .012], b, .5, 12, 8, up=(0, -1, 0))]
        h.append(rod("ant", [(s * .06, -.58, 1.73), (s * .15, -.55, 1.92), (s * .30, -.52, 2.08), (s * .33, -.5, 2.28)], [.026, .022, .018, .009], d, sides=10, n=16))
        h += [rod("tine", [(s * .15, -.55, 1.92), (s * .09, -.6, 2.08)], [.017, .007], d, sides=8, n=5), rod("tine", [(s * .27, -.525, 2.05), (s * .41, -.56, 2.12)], [.016, .007], d, sides=8, n=5), rod("tine", [(s * .21, -.54, 1.98), (s * .20, -.6, 2.16)], [.016, .007], d, sides=8, n=5)]
    h += [hoop("collar", .118, .026, paint("leaf", rough=.5), segs=34, sides=10, loc=(0, -.5, 1.33), rot=(.5, 0, 0)), ball("bell", .038, metal("brass"), (0, -.63, 1.27), u=16, v=12)]
    join("Head", h, (0, -.42, 1.12))
    export("deer", rays=20, ground=False)


def sled():
    g, b, w = paint("leaf", rough=.4), metal("brass"), bare("oak")
    p = []
    for s in (-1, 1):
        line = smooth([(-1.0, .05, 0), (.7, .05, 0), (1.05, .12, 0), (1.28, .36, 0), (1.2, .58, 0), (1.05, .56, 0)], 30)
        p += move(rod("run", [(q[0], 0, q[1]) for q in line], [.035, .035, .02], b, sides=10, n=40), (s * .45, 0, 0), -Q)
        side = [(q[0], q[1]) for q in smooth([(-1.05, .32, 0), (.55, .32, 0), (.95, .55, 0), (1.02, .86, 0), (.72, .72, 0), (.2, .62, 0), (-.4, .78, 0), (-.86, 1.18, 0), (-1.12, 1.24, 0), (-1.1, .8, 0), (-1.05, .32, 0)], 60)][:-1]
        p += move(saw("side", side, .07, g, .016), (s * .5, 0, 0), -Q)
        for y in (-.35, .6):
            p.append(rod("st", [(s * .47, y, .06), (s * .47, y, .34)], [.028, .028], b, sides=8, n=3))
    p += [block("floor", (.96, 1.7, .07), w, .012, (0, .18, .32)), block("back", (.96, .08, .78), g, .016, (0, 1.02, .36), (-.08, 0, 0)), cushion("seat", (.86, .5, .2), cloth("mustard", "sledseat"), (0, .7, .56), puff=.3, k=6), cushion("rest", (.86, .16, .5), cloth("mustard", "sledseat"), (0, .92, .85), (-.1, 0, 0), k=6)]
    whole("sled", p, rays=20)


def snowman():
    s, k = paint("snow", rough=.85), paint("ink", rough=.4)
    join("Body", [ball("a", .46, s, (0, 0, .42), (1, 1, .92)), ball("b", .33, s, (0, 0, 1.02), (1, 1, .95))] + [ball("c", .035, k, (0, -.325 + .02 * i, .92 + .13 * i), u=12, v=8) for i in range(3)] + [rod("arm", [(e * .28, 0, 1.08), (e * .56, -.04, 1.2), (e * .72, -.06, 1.36)], [.022, .018, .008], bare("walnut"), sides=8, n=10) for e in (-1, 1)] + [hoop("scarf", .235, .06, cloth("mustard", "sm_scarf"), .8, segs=40, sides=10, loc=(0, 0, 1.3)), strip("tail", [(.12, -.24, 1.29), (.16, -.33, 1.1), (.14, -.36, .9)], (1, 0, 0), [.13, .13, .14], .03, cloth("mustard", "sm_scarf"), 10)], (0, 0, 0))
    h = [ball("h", .245, s, (0, 0, 1.52)), rod("nose", [(0, -.22, 1.5), (0, -.48, 1.47)], [.045, .006], paint("#e2793a", "carrot", .5), sides=12, n=6)]
    h += [ball("e", .03, k, (e * .085, -.222, 1.58), u=12, v=8) for e in (-1, 1)] + [ball("m", .016, k, (.026 * i, -.236 + abs(i) * .008, 1.40 + .008 * i * i), u=10, v=6) for i in range(-3, 4)]
    h += [turned("hat", rounded([(0, 1.7), (.27, 1.7), (.27, 1.735), (.17, 1.74), (.18, 2.02), (0, 2.03)], .012), paint("black", rough=.5), [(1.75, 1.81, paint("mustard"))], segs=36)]
    join("Head", h, (0, 0, 1.3))
    tree_ = bpy.data.objects
    export("snowman", rays=20)


def moon():
    """Hangs on two strings, trying to sleep."""
    from toys_play import text
    m, k = glow("#f3dca8", .62, "moonface"), paint("ink", rough=.4)
    p = [turned("disc", rounded([(0, -.07), (1.15, -.07), (1.15, .07), (0, .07)], .03), m, segs=80, rot=(Q, 0, 0)), turned("ply", rounded([(0, -.05), (1.2, -.05), (1.2, .05), (0, .05)], .02), bare("birch", "ply_a", .6), segs=80, loc=(0, .05, 0), rot=(Q, 0, 0))]
    p += [rod("string", [(s * .55, .02, .95), (s * .55, .02, 9)], [.012, .012], bare("oak"), sides=6, n=3) for s in (-1, 1)]
    p += [turned("cheek", rounded([(0, 0), (.19, 0), (.19, .02), (0, .02)], .008), glow("#e8a07c", .5, "mooncheek"), segs=36, loc=(s * .56, -.07, -.17), rot=(Q, 0, 0)) for s in (-1, 1)]
    p.append(rod("nose", [(0, -.07, .10), (.10, -.12, -.12), (-.02, -.09, -.16)], [.04, .06, .035], m, .6, 12, 14))
    join("Moon", p, (0, 0, 0))
    join("Shut", [rod("lid", [(s * .40 - .17, -.085, .20), (s * .40, -.085, .11), (s * .40 + .17, -.085, .20)], [.018, .024, .018], k, .6, 10, 14) for s in (-1, 1)] + [rod("m", [(-.14, -.085, -.42), (0, -.085, -.48), (.14, -.085, -.42)], [.018, .024, .018], k, .6, 10, 14)], (0, 0, 0))
    o = [turned("white", rounded([(0, 0), (.20, 0), (.20, .02), (0, .02)], .008), paint("white", rough=.4), segs=36, loc=(s * .40, -.07, .16), rot=(Q, 0, 0)) for s in (-1, 1)]
    o += [turned("pupil", rounded([(0, 0), (.06, 0), (.06, .02), (0, .02)], .008), k, segs=24, loc=(s * .40 + .05, -.09, .12), rot=(Q, 0, 0)) for s in (-1, 1)]
    o += [rod("brow", [(s * .62, -.09, .47), (s * .20, -.09, .33)], [.026, .034], k, .6, 10, 8) for s in (-1, 1)]
    o.append(rod("m", [(-.18, -.085, -.50), (0, -.085, -.40), (.18, -.085, -.50)], [.02, .026, .02], k, .6, 10, 14))
    join("Open", o, (0, 0, 0))
    export("moon", rays=12, ground=False)


if __name__ == "__main__":
    run(dict(moon=moon, yardwall=yardwall, front=front, roof=roof, sign=sign, deer=deer, sled=sled, snowman=snowman, pine=pine, lamppost=lamppost, fence=fence, snowfield=snowfield,
             cottage_a=lambda: cottage("cottage_a", "cream", "#7d4a3a", 1),
             cottage_b=lambda: cottage("cottage_b", "#d9a25a", "#3f5a55", 2, 2.2, 2.0, 1.9, 1.7),
             cottage_c=lambda: cottage("cottage_c", "#8fa9b5", "#5a3f4a", 3, 3.0, 2.2, 1.6, 1.5)))
