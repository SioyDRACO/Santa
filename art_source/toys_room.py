"""The dolls' house living room: everything in it is turned, sawn, sewn or carved.

blender -b --factory-startup -P art_source/toys_room.py -- [names]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wood import *  # noqa: E402,F403

Q = math.pi / 2
BRICKS = ["#a3523a", "#96472f", "#b0604a", "#8d4431"]


def bricks(x0, x1, z0, z1, y, d, w=.235, h=.118, seed=1, stand=False):
    """Little painted blocks, laid the way a bricklayer would."""
    r, out = random.Random(seed), []
    if stand:
        n = round((x1 - x0) / h)
        s = (x1 - x0) / n
        return [block("br", (s - .01, d, z1 - z0 - .008), paint(r.choice(BRICKS), rough=.7), .012, (x0 + s * (i + .5), y, z0 + .004), segs=2) for i in range(n)]
    rows = round((z1 - z0) / h)
    hh = (z1 - z0) / rows
    n = max(1, round((x1 - x0) / w))
    ww = (x1 - x0) / n
    for j in range(rows):
        edges = [x0 + ww * i for i in range(n + 1)] if j % 2 == 0 else [x0] + [x0 + ww * (i + .5) for i in range(n)] + [x1]
        for a, b in zip(edges, edges[1:]):
            out.append(block("br", (b - a - .01, d + r.uniform(-.006, .012), hh - .01), paint(r.choice(BRICKS), rough=.7), .012, ((a + b) / 2, y, z0 + hh * j + .005), segs=2))
    return out


def fireplace():
    p = [block("slab", (2.62, 1.2, .07), paint("#7f8790", "slab", .8), .02, (0, -.14, 0))]
    p.append(block("dark", (1.3, .06, 1.1), paint("#241a1c", "soot", .95), 0, (0, .4, .07)))
    for s in (-1, 1):
        p.append(block("side", (.05, .66, 1.1), paint("#3a2a28", "soot2", .95), 0, (s * .64, .08, .07)))
        p += bricks(*sorted((s * .64, s * 1.14)), .07, 1.13, .02, .78, seed=3 + s)
    p.append(block("top", (1.3, .7, .05), paint("#3a2a28", "soot2", .95), 0, (0, .05, 1.08)))
    p += bricks(-1.14, 1.14, 1.13, 1.36, .02, .78, seed=9, stand=True)
    oak = bare("oak")
    p.append(block("shelf", (2.66, .98, .095), oak, .022, (0, -.02, 1.40)))
    p.append(block("mould", (2.48, .88, .05), oak, .02, (0, .0, 1.355)))
    for s in (-1, 1):
        line = [(-.0, 0), (.0, -.26), (-.07, -.24), (-.13, -.15), (-.2, -.06), (-.24, 0)]
        c = saw("corbel", rounded(line, .02, 3), .13, oak, .01, segs=2)
        p += move(c, (s * .94, -.37, 1.36), Q * -1)
    # The chimney breast: panelled and painted
    cream = paint("cream", rough=.6)
    p.append(block("breast", (2.16, .7, 2.5), cream, .015, (0, .07, 1.49)))
    p.append(saw("panel", rounded([(-.82, 0), (.82, 0), (.82, 1.62), (-.82, 1.62)], .03), .04, cream, .012, (0, -.285, 1.72), holes=[rounded([(-.72, .1), (.72, .1), (.72, 1.52), (-.72, 1.52), (-.72, .1)], .03)[:-1]]))
    # Logs, with their ends showing
    bark, end = paint("#6b4a35", "bark", .9), bare("birch")
    for x, y, z, r, a, l in ((-.17, .02, .16, .075, .06, .74), (.16, .05, .155, .07, -.08, .7), (.0, .0, .28, .068, .25, .66)):
        o = [turned("log", rounded([(0, -l / 2), (r, -l / 2), (r * 1.04, 0), (r, l / 2), (0, l / 2)], .012), bark, [(-l, -l / 2 + .004, end), (l / 2 - .004, l, end)], segs=20)]
        p += move(o, (x, y, z), a, tip=(0, Q))
    iron = metal("#4a4650", "iron", .55)
    for s in (-1, 1):
        p.append(block("iron", (.035, .5, .035), iron, .01, (s * .3, .02, .075)))
        p.append(turned("dog", rounded([(0, .07), (.03, .07), (.018, .12), (.018, .26), (.04, .3), (0, .345)], .01), iron, segs=18, loc=(s * .3, -.24, 0)))
    whole("fireplace", p)


def flame():
    """Three sawn flames, one behind the other."""
    reset()
    for i, (c, w, h, y, x) in enumerate((("#ff4d0c", .46, .66, .05, 0), ("#ff8a1a", .33, .48, .0, .03), ("#ffd25e", .19, .29, -.05, -.02))):
        line = curvy([(-.5, 0), (-.62, .22), (-.42, .5), (-.5, .72), (-.18, .6), (-.05, 1.0), (.16, .66), (.34, .8), (.36, .52), (.6, .3), (.5, 0)], 40)
        line = [(a * w, b * h) for a, b in smooth([(-.5, 0, 0), (-.62, .22, 0), (-.42, .5, 0), (-.5, .72, 0), (-.18, .6, 0), (-.05, 1.0, 0), (.16, .66, 0), (.34, .8, 0), (.36, .52, 0), (.6, .3, 0), (.5, 0, 0)], 44) for a, b in [(a[0], a[1])]] if False else [(q[0] * w, q[1] * h) for q in smooth([(-.5, 0, 0), (-.62, .22, 0), (-.42, .5, 0), (-.5, .72, 0), (-.18, .6, 0), (-.05, 1.0, 0), (.16, .66, 0), (.34, .8, 0), (.36, .52, 0), (.6, .3, 0), (.5, 0, 0)], 44)]
        join("Flame%d" % (i + 1), [saw("f", line, .03, glow(c, 1.25), .008, (x, y, 0), segs=2)], (x, y, 0))
    export("flame", ground=False)


def window():
    """Two casements that swing open, because somebody is going to need them open."""
    cream, w, h = paint("cream", rough=.55), 1.7, 1.75
    p = []
    for s in (-1, 1):
        p.append(block("jamb", (.13, .16, h + .24), cream, .018, (s * (w / 2 + .06), 0, -.12)))
    p.append(block("head", (w + .42, .2, .15), cream, .022, (0, -.01, h + .06)))
    p.append(block("cap", (w + .52, .26, .05), cream, .018, (0, -.02, h + .2)))
    p.append(block("sill", (w + .3, .42, .075), bare("oak"), .02, (0, -.09, -.12)))
    p.append(block("apron", (w + .2, .1, .12), cream, .018, (0, .0, -.24)))
    join("Frame", p, (0, 0, 0))
    for s, n in ((1, "R"), (-1, "L")):
        q, x = [], s * w / 4
        a = w / 2
        for dx in (-1, 1):
            q.append(block("st", (.07, .07, h), cream, .014, (x + dx * (a / 2 - .035), 0, 0), segs=2))
        for z in (0, h / 2 - .02, h - .07):
            q.append(block("ra", (a - .1, .06, .07 if z != h / 2 - .02 else .04), cream, .012, (x, 0, z), segs=2))
        q.append(ball("knob", .026, metal("brass"), (x - s * (a / 2 - .035), -.055, h * .46), u=16, v=10))
        join("Case" + n, q, (s * w / 2, 0, 0))
        g = block("glass", (a - .1, .008, h - .1), mat("glass__pane", "#9fc4e8", .05), 0, (x, 0, .05))
        join("Glass" + n, [g], (s * w / 2, 0, 0))
        tree_({"Glass" + n: "Case" + n})
    export("window", ground=False)


def tree_(links):
    bpy.context.view_layer.update()
    at = {o.name: o.matrix_world.translation.copy() for o in bpy.data.objects}
    for child, parent in links.items():
        c, p = bpy.data.objects[child], bpy.data.objects[parent]
        c.parent = p
        c.matrix_parent_inverse = Matrix.Identity(4)
        c.location = at[child] - at[parent]
    bpy.context.view_layer.update()


def curtain():
    """One side. Gathered, tied back, and long enough to touch the floor."""
    m, w, h = cloth("#e2c188", "curtain"), .62, 2.55

    def f(u, v):
        tie = math.exp(-((v - .56) / .2) ** 2)
        k = 1 - .58 * tie - .05 * v
        x = (u - .5) * w * k - .13 * tie * w
        fold = math.sin(u * TAU * 5.5) * (.045 + .012 * math.sin(v * 9 + u * 7)) * (1 - .35 * tie)
        return (x, fold - .02, h * (1 - v) + .012 * math.sin(u * 19) * (v > .97))
    p = [shell("c", f, m, 100, 30, .012)]
    p.append(hoop("tie", .105, .028, cloth("rust", "tie"), .8, segs=30, sides=10, loc=(-.08, 0, h * .44), rot=(.1, .18, 0), squash=(1.12, .72)))
    for i in range(6):
        p.append(hoop("ring", .035, .008, metal("brass"), segs=18, sides=8, loc=((i - 2.5) * w / 5.6, 0, h + .03), rot=(0, Q, 0)))
    whole("curtain", p, ground=False)


def rail():
    p = [rod("rail", [(-1.55, 0, 0), (1.55, 0, 0)], [.024, .024], bare("walnut"), sides=16)]
    p += [ball("end", .055, bare("walnut"), (s * 1.58, 0, 0), u=22, v=14) for s in (-1, 1)]
    p += [block("arm", (.05, .16, .05), bare("walnut"), .01, (s * 1.36, .07, -.03)) for s in (-1, 1)]
    whole("rail", p, ground=False)


def fir():
    """A tree the way they make them in the mountains: every branch is a curled wood shaving."""
    r = random.Random(4)
    greens = [paint("leaf", rough=.55), paint("#3b7a50", "leaf_b", .55), paint("leaf2", rough=.55)]
    H, R, tiers = 2.62, .98, 10
    p = [turned("trunk", rounded([(0, 0), (.085, 0), (.07, .8), (.02, 2.6), (0, 2.6)], .01), bare("walnut"), segs=20)]
    p.append(turned("stand", rounded([(0, 0), (.36, 0), (.37, .05), (.33, .1), (.16, .13), (.12, .2), (0, .2)], .018), bare("oak"), segs=44))
    tips = []
    for i in range(tiers):
        k = i / (tiers - 1)
        z, rad = .56 + (H - .74) * k, R * (1 - k) ** .92 + .11
        n = int(8 + 24 * rad / R)
        for j in range(n):
            a = (j + .5 * (i % 2) + r.uniform(-.12, .12)) / n * TAU
            L = rad * r.uniform(.93, 1.05)
            drop = .30 * L * (1 - .25 * k)
            c = .052 + .03 * L  # how tight it curls
            path = [(.04, .05), (L * .4, .03 - drop * .25), (L * .74, -drop * .72), (L * .93, -drop), (L * .93 + c * .85, -drop + c * .5), (L * .93 + c * .75, -drop + c * 1.55), (L * .93 - c * .15, -drop + c * 1.75), (L * .93 - c * .5, -drop + c * 1.05)]
            pts = [(q * math.sin(a), -q * math.cos(a), z + h) for q, h in path]
            w = .115 * (.55 + .5 * rad / R)
            p.append(strip("curl", pts, (math.cos(a), math.sin(a), 0), [w * .5, w, w * 1.1, w, w * .92, w * .8, w * .6, w * .3], .007, greens[(j + i) % 3], 17))
            tips.append((i, a, L * .93 + c * .2, z - drop - .01))
    p.append(turned("top", rounded([(0, H - .22), (.05, H - .2), (.012, H + .06), (0, H + .06)], .01), greens[0], segs=16))
    join("Tree", p, (0, 0, 0))
    colours = ["mustard", "cream", "sky", "rust", "mint"]
    balls = []
    for i in range(tiers - 1):
        row = [t for t in tips if t[0] == i]
        for t in ([] if i == 0 else row[i % 2::4 if i < 5 else 3]):
            c = r.choice(colours)
            q, z = t[2], t[3] - .055
            at = (q * math.sin(t[1]), -q * math.cos(t[1]), z)
            s = r.uniform(.042, .06)
            kind_ = r.random()
            if kind_ < .7:
                balls.append(turned("b", curvy([(0, -s), (s * .72, -s * .7), (s, 0), (s * .72, s * .7), (.2 * s, s)], 14) + [(0, s * 1.05)], paint(c, rough=.3), [(-s * .16, s * .16, paint("white", rough=.4))] if kind_ < .35 else (), segs=18, loc=at))
            else:
                balls += move(saw("s", star_line(s * 1.2), .02, paint(c, rough=.4), .005, segs=1), at, t[1])
            balls.append(turned("cap", [(0, s * .98), (.012, s * .98), (.012, s * 1.22), (0, s * 1.22)], metal("brass"), segs=8, loc=at))
    join("Baubles", balls, (0, 0, 0))
    # Lights in five groups, from the bottom up: one for each step of the work
    warm = glow("#ffd48a", 5.0, "bulb")
    for g in range(5):
        q = []
        for i in (g * 2, g * 2 + 1):
            rad = R * (1 - i / (tiers - 1)) ** .92 + .11
            m = max(4, int(13 * rad / R))
            for j in range(m):
                a = (j + .37 * i) / m * TAU
                z = .56 + (H - .74) * i / (tiers - 1) - .11 * rad
                q.append(rod("l", [(rad * .86 * math.sin(a), -rad * .86 * math.cos(a), z + .03), (rad * .88 * math.sin(a), -rad * .88 * math.cos(a), z + .075)], [.013, .010], warm, sides=8, n=5))
        join("Lights%d" % (g + 1), q, (0, 0, 0))
    star = [saw("star", star_line(.21, .42), .05, metal("brass", rough=.28), .012, (0, 0, H + .22)), saw("star2", star_line(.13, .42), .085, paint("#ffe08a", "star_in", .4), .012, (0, 0, H + .22))]
    join("Star", star, (0, 0, H + .22))
    export("fir", rays=20, reach=.3)


def curls(pts, m, n, L=.13, w=.05, seed=1, drop=0.0):
    """Greenery: shavings standing out all round a line."""
    r, out = random.Random(seed), []
    P = [np.array(q) for q in smooth(pts, n)]
    for i in range(n):
        t = unit(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
        s_ = unit(np.cross(t, (0, 0, 1.0)))
        u = np.cross(s_, t)
        for j in range(5):
            a = j / 5 * TAU + i * .63 + r.uniform(-.2, .2)
            d = s_ * math.cos(a) + u * math.sin(a)
            l, c = L * r.uniform(.8, 1.15), .035
            at = lambda k, h: tuple(P[i] + d * k + t * h)
            out.append(strip("c", [at(.0, 0), at(l * .5, .01), at(l * .9, .03), at(l * .92 + c * .5, .03 + c), at(l * .8, .03 + c * 1.7), at(l * .7, .03 + c)], tuple(np.cross(d, t)), [w * .5, w, w, w * .9, w * .7, w * .4], .005, m[(i + j) % len(m)], 9))
    return out


GREEN = [("leaf", None), ("#3b7a50", "leaf_b"), ("leaf2", None)]


def greens():
    return [paint(c, n, .55) for c, n in GREEN]


def stocking(c, cuff, mark):
    line = [(q[0], q[1]) for q in smooth([(-.12, 0, 0), (-.12, -.24, 0), (-.125, -.40, 0), (-.11, -.50, 0), (0, -.545, 0), (.15, -.54, 0), (.235, -.49, 0), (.21, -.41, 0), (.12, -.375, 0), (.105, -.25, 0), (.105, 0, 0)], 40)]
    p = [saw("sock", line, .085, cloth(c, "sock_" + mark), .035, segs=4), cushion("cuff", (.29, .14, .13), cloth(cuff, "cuff_" + mark), (-.005, 0, -.01), n=4, k=6)]
    p.append(rod("loop", [(-.1, .0, .05), (-.11, .01, .11), (-.08, .02, .13), (-.06, .01, .05)], [.009, .009], cloth(cuff, "cuff_" + mark), sides=6, n=12))
    if mark == "a":
        p += [move(saw("st", star_line(.055), .012, cloth("cream", "sockstar"), .003, segs=1), (0, -.045, -.24), 0)]
    elif mark == "b":
        p += [saw("band", [(-.126, -.0), (.108, -.0), (.108, -.05), (-.126, -.05)], .094, cloth("cream", "sockband"), .01, (0, 0, z), segs=2) for z in (-.13, -.25)]
    else:
        p += [pad("dot", .018, .018, cloth("cream", "sockdot"), flat((x, -.043, z)), 2, .008, .8, 4, 14) for x, z in ((-.06, -.12), (.04, -.17), (-.06, -.23), (.04, -.29), (-.06, -.35), (0, -.44), (.1, -.46))]
    return p


def mantel():
    """Hangs on the front of the shelf: greenery, socks, candles and a clock that is always nearly midnight."""
    p = []
    for a, b in ((-1.24, 0), (0, 1.24)):
        m = (a + b) / 2
        p += curls([(a, -.47, 1.43), (a + .2, -.5, 1.34), (m, -.52, 1.27), (b - .2, -.5, 1.34), (b, -.47, 1.43)], greens(), 26, .12, .05, int(a * 10) + 20)
    for x in (-1.2, 0, 1.2):
        p += [ball("berry", .034, paint("mustard", rough=.3), (x + .05 * math.cos(q), -.58, 1.42 + .05 * math.sin(q)), u=14, v=10) for q in (0, 2.1, 4.2)]
    for x, c, f, k in ((-.86, "teal", "cream", "a"), (-.30, "mustard", "cream", "b"), (.62, "plum", "cream", "c")):
        p += move(stocking(c, f, k), (x, -.60, 1.24), 0, 1.0)
    b = metal("brass")
    for x, h in ((-1.12, .24), (-.93, .17), (1.1, .26)):
        p.append(turned("stick", rounded([(0, 1.495), (.07, 1.495), (.07, 1.51), (.025, 1.525), (.025, 1.56), (.04, 1.575), (0, 1.575)], .005), b, segs=24, loc=(x, -.28, 0)))
        p.append(turned("wax", rounded([(0, 1.57), (.028, 1.57), (.026, 1.57 + h), (0, 1.57 + h)], .006), paint("cream", "wax", .5), segs=18, loc=(x, -.28, 0)))
        p.append(turned("fire", curvy([(0, 1.575 + h), (.014, 1.6 + h), (.012, 1.63 + h), (0, 1.67 + h)], 10), glow("#ffb84a", 6.0, "candle"), segs=12, loc=(x, -.28, 0)))
    c = [turned("case", rounded([(0, 0), (.17, 0), (.17, .1), (0, .1)], .02), bare("walnut"), segs=44, rot=(Q, 0, 0), loc=(0, 0, .19)), turned("rim", rounded([(.13, .095), (.15, .095), (.15, .115), (.13, .115)], .005), b, segs=44, rot=(Q, 0, 0), loc=(0, 0, .19)), turned("face", rounded([(0, .1), (.135, .1), (.135, .105), (0, .105)], .002), paint("cream", rough=.5), segs=40, rot=(Q, 0, 0), loc=(0, 0, .19))]
    k = paint("ink", rough=.4)
    c += [rod("hand", [(0, -.112, .19), (math.sin(a) * l, -.112, .19 + math.cos(a) * l)], [.007, .005], k, .5, 6, 3) for a, l in ((-.16, .08), (-.5, .115))]
    c += [ball("t", .006, k, (.112 * math.sin(i / 12 * TAU), -.106, .19 + .112 * math.cos(i / 12 * TAU)), u=8, v=6) for i in range(12)]
    c.append(saw("foot", [(-.24, 0), (.24, 0), (.2, .06), (-.2, .06)], .13, bare("walnut"), .012))
    p += move(c, (.0, -.22, 1.495))
    whole("mantel", p, rays=14, reach=.2, ground=False)


def wreath():
    p = curls([(.34 * math.sin(a), 0, .34 * math.cos(a)) for a in np.linspace(0, TAU * .985, 13)], greens(), 44, .13, .055, 3)
    r = random.Random(2)
    for i in range(9):
        a = i / 9 * TAU + .3
        p += [ball("b", .032, paint("mustard", rough=.3), ((.34 + r.uniform(-.06, .06)) * math.sin(a + q), -.13, (.34 + r.uniform(-.05, .05)) * math.cos(a + q)), u=12, v=8) for q in (-.07, .06)]
    m = paint("cream", "bow", .4)
    for k in (-1, 1):
        p.append(strip("loop", [(0, -.15, -.33), (k * .1, -.2, -.24), (k * .2, -.18, -.27), (k * .19, -.17, -.37), (k * .08, -.17, -.37), (0, -.15, -.34)], (0, 1, .1), [.07, .1, .11, .11, .09, .06], .008, m, 20))
        p.append(strip("tail", [(0, -.16, -.34), (k * .07, -.17, -.46), (k * .12, -.15, -.6)], (1, 0, 0), [.05, .075, .09], .006, m, 10))
    p.append(ball("knot", .045, m, (0, -.17, -.335), u=16, v=10))
    whole("wreath", p, ground=False, rays=14, reach=.2)


def door():
    """The way out for people who are not Santa. Four panels, a brass knob and a scuffed kick plate."""
    w, h, c, brass = 1.46, 2.70, paint("leaf", "door", .38), metal("brass")
    p = [block("board", (w, .04, h), c, .006, (0, .03, .02), segs=1)]
    for x in (-w / 2 + .11, w / 2 - .11):
        p.append(block("stile", (.22, .085, h), c, .014, (x, 0, .02)))
    p.append(block("stile", (.17, .08, h - .3), c, .012, (0, .003, .2)))
    for z, k in ((.02, .34), (1.18, .24), (h - .2, .22)):
        p.append(block("rail", (w - .06, .083, k), c, .013, (0, .001, z)))
    for x in (-.31, .31):
        for z0, z1 in ((.36, 1.18), (1.42, h - .2)):
            p.append(block("raised", (.36, .05, z1 - z0 - .12), c, .026, (x, .012, z0 + .06), segs=3))
    p.append(block("kick", (w - .16, .012, .20), brass, .005, (0, -.047, .07), segs=2))
    for x in (-w / 2 + .14, w / 2 - .14):
        p.append(ball("screw", .014, metal("#b9b4ac", "steel"), (x, -.055, .17), (1, .5, 1), u=10, v=6))
    p.append(block("plate", (.09, .014, .26), brass, .006, (w / 2 - .12, -.05, 1.17), segs=2))
    p.append(turned("neck", rounded([(0, 0), (.022, 0), (.02, .05), (.05, .075), (.058, .105), (.04, .135), (0, .14)], .008), brass, segs=22, loc=(w / 2 - .12, -.05, 1.33), rot=(math.pi / 2, 0, 0)))
    p.append(block("slot", (.34, .016, .085), brass, .008, (0, -.046, 1.255), segs=2))
    p.append(block("dark", (.27, .02, .03), paint("ink"), .004, (0, -.05, 1.283), segs=1))
    for z in (.38, 2.2):
        p.append(rod("hinge", [(-w / 2 - .012, -.03, z), (-w / 2 - .012, -.03, z + .2)], [.022, .022], brass, 1, 12, 3, blunt=True))
    whole("door", p, ground=False, rays=20, reach=.25)


def picture(name, w, h, frame):
    def f():
        p = []
        for x0, x1, z0, z1 in ((-w / 2 - .06, w / 2 + .06, -h / 2 - .06, -h / 2 + .01), (-w / 2 - .06, w / 2 + .06, h / 2 - .01, h / 2 + .06), (-w / 2 - .06, -w / 2 + .01, -h / 2, h / 2), (w / 2 - .01, w / 2 + .06, -h / 2, h / 2)):
            p.append(block("fr", (x1 - x0, .06, z1 - z0), frame(), .014, ((x0 + x1) / 2, -.03, z0)))
        o = mesh("art", [(-w / 2, -.02, -h / 2), (w / 2, -.02, -h / 2), (w / 2, -.02, h / 2), (-w / 2, -.02, h / 2)], [(0, 1, 2, 3)], mat("art__" + name, "#ffffff", .8))
        uv = o.data.uv_layers.new(name="UVMap")
        for i, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
            uv.data[i].uv = c
        ink = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        ink.data.foreach_set("color", np.tile([1.0, 0, .5, 1], 4))
        o["laid"] = 1
        whole("art_" + name, p + [o], ground=False, rays=10)
    return f


def tent():
    """Where they were going to stay awake all night."""
    p, a, b = [], cloth("cream", "tent_a"), cloth("#d9a25a", "tent_b")
    n, H, R = 6, 1.75, 1.0
    top = np.array((0, 0, H))
    foot = [np.array((R * math.sin(q), -R * math.cos(q), 0)) for q in (np.arange(n) + .5) / n * TAU]
    for i, f in enumerate(foot):
        e = top + (top - f) * .16
        p.append(rod("pole", [tuple(f), tuple(top), tuple(e)], [.026, .022, .018], bare("pine"), sides=10, n=5))
        g = foot[(i + 1) % n]
        if i == n - 1:  # the front: two flaps, tied back
            for s, q in ((0, f), (1, g)):
                o = foot[0] if s == 0 else foot[n - 1]

                def flap(u, v, q=q, o=o):
                    k = v ** .85
                    base = q * (1 - k) + top * k * .985 + np.array((0, 0, .0))
                    wide = (o - q) * (1 - k) * (.40 * u * (1 - .55 * math.exp(-((v - .42) / .2) ** 2)))
                    return tuple(base + wide + np.array((0, -.05 - .04 * math.sin(u * 9) * u, 0)))
                p.append(shell("flap", flap, a, 10, 14, .012))
            continue

        def side(u, v, f=f, g=g):
            q = f * (1 - u) + g * u
            sag = -.06 * math.sin(u * math.pi) * (1 - v)
            w = np.array((q[0], q[1], 0)) * (1 - v) * (1 + sag) + top * v * .985
            return (w[0], w[1], max(.01, w[2]))
        p.append(shell("side", side, a if i % 2 else b, 12, 12, .012))
    p.append(cushion("pil", (.5, .32, .14), cloth("teal", "tent_pil"), (.1, -.05, .1), (0, 0, .4), 3.5, k=5))
    warm, k = glow("#ffd48a", 4.0, "bulb"), 0
    for i in range(n - 1):
        f, g = foot[i], foot[i + 1]
        for j in range(5):
            t = .12 + .76 * j / 4
            q = (f * (1 - t) + g * t) * (.55 + .04 * math.sin(t * math.pi)) * 1.06 + top * (.45 - .07 * math.sin(t * math.pi))
            p.append(ball("bulb", .024, warm, tuple(q), u=8, v=6))
    p.append(strip("flag", [(.0, 0, H + .24), (.13, .0, H + .27), (.28, 0, H + .22)], (0, 0, 1), [.17, .1, .012], .006, cloth("rust", "flag"), 8))
    whole("tent", p, rays=20, reach=.5)


def sideboard():
    w, b, p = bare("walnut"), metal("brass"), []
    p += [block("body", (1.7, .5, .62), w, .016, (0, 0, .16)), block("top", (1.8, .56, .05), bare("oak"), .016, (0, 0, .78))]
    for x in (-.55, 0, .55):
        p.append(saw("door", rounded([(-.25, 0), (.25, 0), (.25, .5), (-.25, .5)], .02), .03, w, .008, (x, -.255, .22), holes=[rounded([(-.18, .07), (.18, .07), (.18, .43), (-.18, .43), (-.18, .07)], .02)[:-1]]))
        p.append(ball("knob", .022, b, (x + .19, -.29, .47), u=14, v=10))
    for x in (-.75, .75):
        for y in (-.18, .18):
            p.append(leg((x, y, 0), .17, .045))
    # The gramophone
    p.append(block("box", (.42, .38, .16), bare("oak"), .02, (-.5, 0, .83)))
    p.append(turned("plate", rounded([(0, .99), (.16, .99), (.16, 1.005), (0, 1.005)], .004), paint("black", rough=.3), segs=40, loc=(-.52, -.02, 0)))
    p.append(turned("label", rounded([(0, 1.0), (.05, 1.0), (.05, 1.008), (0, 1.008)], .002), paint("rust"), segs=24, loc=(-.52, -.02, 0)))
    p.append(rod("neck", [(-.36, .12, .98), (-.36, .14, 1.2), (-.42, .08, 1.3)], [.022, .026, .035], b, sides=12, n=14))
    horn = turned("horn", curvy([(.03, 0), (.045, .12), (.09, .26), (.18, .36), (.27, .40)], 24) + curvy([(.262, .405), (.17, .37), (.08, .27), (.03, .14)], 18), b, segs=48, wobble=lambda a, z: .06 * abs(math.sin(a * 5)) * max(0, z / .4) ** 2)
    p += move([horn], (-.41, .1, 1.27), .5, tip=(1.15, 0))
    whole("sideboard", p, rays=20)


def pyramid():
    """Candles underneath, blades on top, and everybody goes round."""
    o, p = bare("birch"), []
    p.append(turned("base", rounded([(0, 0), (.3, 0), (.31, .03), (.27, .05), (0, .05)], .01), bare("oak"), segs=44))
    for i in range(4):
        a = (i + .5) / 4 * TAU
        x, y = .23 * math.sin(a), -.23 * math.cos(a)
        p += [rod("post", [(x, y, .04), (x, y, .62), (0, 0, .74)], [.012, .012, .01], o, sides=8, n=12), turned("wax", rounded([(0, .05), (.017, .05), (.016, .17), (0, .17)], .004), paint("cream", "wax", .5), segs=12, loc=(x * 1.15, y * 1.15, 0)), turned("fire", curvy([(0, .172), (.01, .19), (.008, .215), (0, .24)], 8), glow("#ffb84a", 6.0, "candle"), segs=8, loc=(x * 1.15, y * 1.15, 0))]
    join("Stand", p, (0, 0, 0))
    q = [rod("axle", [(0, 0, .05), (0, 0, .8)], [.01, .01], bare("walnut"), sides=8, n=3)]
    for z, r, n in ((.12, .17, 5), (.4, .12, 4)):
        q.append(turned("disc", rounded([(0, z), (r, z), (r, z + .018), (0, z + .018)], .005), o, segs=36))
        for i in range(n):
            a = i / n * TAU
            x, y = r * .7 * math.sin(a), -r * .7 * math.cos(a)
            c = paint(("teal", "mustard", "plum", "leaf2", "sky")[i % 5], rough=.4)
            q += [turned("fig", rounded([(0, z + .018), (.026, z + .018), (.012, z + .1), (0, z + .1)], .006), c, segs=14, loc=(x, y, 0)), ball("hd", .019, face("skin", "tiny"), (x, y, z + .118), u=12, v=8)]
    for i in range(8):
        a = i / 8 * TAU
        q += move(block("blade", (.075, .22, .006), o, .002, (0, -.17, 0), (0, .5, 0), segs=1), (0, 0, .79), a)
    q.append(ball("hub", .03, bare("walnut"), (0, 0, .795), u=16, v=10))
    join("Spin", q, (0, 0, 0))
    export("pyramid", rays=12, reach=.2)


def arch():
    """The arch of candles for the window."""
    o, p = bare("birch"), [block("foot", (.98, .13, .05), bare("oak"), .012)]
    a = np.linspace(0, math.pi, 30)
    line = [(.46 * math.cos(q), .04 + .42 * math.sin(q)) for q in a] + [(.40 * math.cos(q), .04 + .36 * math.sin(q)) for q in reversed(a)]
    p.append(saw("arch", line, .03, o, .005, segs=1))
    for i in range(7):
        q = math.pi * (i + .0) / 6
        x, z = .43 * math.cos(q), .06 + .42 * math.sin(q)
        z = max(z, .06) + (.02 if i in (0, 6) else 0)
        p += [turned("wax", rounded([(0, z), (.015, z), (.014, z + .1), (0, z + .1)], .003), paint("cream", "wax", .5), segs=12, loc=(x, 0, 0)), turned("fire", curvy([(0, z + .1), (.011, z + .12), (.009, z + .145), (0, z + .17)], 8), glow("#ffb84a", 6.0, "candle"), segs=8, loc=(x, 0, 0))]
    p += [saw("tree", [(-.06, 0), (.06, 0), (0, .2)], .02, paint("leaf"), .003, (x, 0, .05), segs=1) for x in (-.24, .24)]
    p += [saw("house", [(-.08, 0), (.08, 0), (.08, .11), (0, .19), (-.08, .11)], .02, paint("rust"), .003, (0, 0, .05), segs=1), block("w", (.04, .026, .04), glow("#ffcf7a", 2.0, "tinywin"), .002, (0, 0, .09), segs=1)]
    whole("arch", p, rays=10, reach=.15)


def horse():
    w, c, d = paint("cream", rough=.45), paint("plum", rough=.45), bare("walnut")
    p = []
    for s in (-1, 1):
        a = np.linspace(-.72, .72, 24)
        line = [(q * .86, .62 - .62 * math.cos(q) - .0) for q in a] + [(q * .86, .62 - .55 * math.cos(q)) for q in reversed(a)]
        p += move(saw("rock", line, .05, c, .012), (s * .17, 0, 0), Q)
        for y, k in ((-.24, -.06), (.24, .06)):
            p.append(rod("leg", [(s * .13, y, .5), (s * .15, y + k, .3), (s * .17, y + k * 1.8, .1)], [.062, .048, .042], w, sides=16, n=9))
    p.append(ball("body", .2, w, (0, 0, .56), (.9, 1.75, .95), u=40, v=24))
    p.append(rod("neck", [(0, -.22, .6), (0, -.36, .82), (0, -.38, .95)], [.14, .115, .1], w, sides=22, n=12))
    p.append(rod("head", [(0, -.32, .99), (0, -.47, .93), (0, -.58, .85)], [.105, .09, .068], w, .85, 20, 12, up=(1, 0, 0)))
    for s in (-1, 1):
        p += [ball("eye", .02, paint("ink", rough=.15), (s * .078, -.43, .99), u=12, v=8), rod("ear", [(s * .05, -.31, 1.05), (s * .06, -.32, 1.14)], [.032, .01], w, .6, 10, 5)]
        p.append(rod("rein", [(s * .06, -.55, .88), (s * .13, -.4, .82), (s * .1, -.12, .76)], [.01, .01], c, sides=6, n=14))
    p += [ball("mane", .06, cloth("mustard", "mane"), (0, -.24 - .045 * i + .03 * (i == 0), .74 + .085 * i), (.55, 1, 1), u=16, v=10) for i in range(5)]
    p.append(rod("tail", [(0, .33, .62), (0, .47, .62), (0, .52, .42)], [.03, .06, .02], cloth("mustard", "mane"), sides=14, n=12, grooves=3))
    p.append(cushion("saddle", (.34, .32, .1), c, (0, .03, .75), n=3, k=6))
    p.append(rod("bar", [(-.17, -.34, .88), (.17, -.34, .88)], [.018, .018], d, sides=10, n=3))
    whole("horse", p, rays=24)


def blocks():
    r, p = random.Random(6), []
    from toys_play import text
    for i, (x, y, z, t, ch) in enumerate(((0, 0, 0, .3, "S"), (.24, .05, 0, -.2, "N"), (-.22, .08, 0, .5, "H"), (.12, .03, .19, .1, "O"), (-.11, .05, .19, .55, "O"), (.02, .04, .38, -.15, "P"), (.42, -.18, 0, .9, "Z"))):
        c = ("teal", "mustard", "rose", "sky", "leaf2", "plum", "rust")[i]
        q = [block("cube", (.18, .18, .18), bare("birch"), .016, (0, 0, 0)), pad("sq", .076, .076, paint(c, rough=.5), flat((0, -.0905, .09)), 9, .004, .3, 4, 36), text(ch, .15, .006, paint("cream", rough=.5), (0, -.096, .09)), pad("sq", .076, .076, paint(c, rough=.5), lambda u, v, d: (u, v, .1805 + d), 9, .004, .3, 4, 36)]
        p += move(q, (x, y, z), t)
    whole("blocks", p, rays=16)


def basket():
    w, p = bare("oak"), []
    for i in range(9):
        z = .02 + i * .036
        p.append(hoop("row", .23 + .05 * i / 8, .021, w, 1, 22, .25, 88, 8, (0, 0, z + .02)))
    p.append(turned("in", rounded([(0, .0), (.21, 0), (.25, .3), (0, .22)], .01), paint("#6b4a30", "basketdark", .9), segs=30))
    for x, y, z, r, c in ((-.09, -.07, .31, .13, "teal"), (.11, -.02, .32, .12, "mustard"), (0, .11, .33, .125, "rose")):
        k = cloth(c, "yarn_" + c)
        p.append(ball("yarn", r, k, (x, y, z), u=30, v=20))
        for j in range(7):
            p.append(hoop("th", r * .985 * math.cos((j - 3) * .19), .009, k, segs=36, sides=5, loc=(x + r * .985 * math.sin((j - 3) * .19) * .0, y, z), rot=(.5 + j * .3, .4 * j, 0)))
    p += [rod("ndl", [(-.05, -.02, .3), (-.26, -.1, .62)], [.009, .008], bare("birch"), sides=8, n=3), rod("ndl", [(.02, -.02, .3), (.2, -.16, .6)], [.009, .008], bare("birch"), sides=8, n=3)]
    whole("basket", p, rays=16)


def boots():
    p = []
    for k, (x, c, s, t) in enumerate(((-.14, "mustard", 1, .1), (.06, "mustard", 1, -.12), (.3, "sky", .78, .25), (.46, "sky", .78, .0))):
        m = paint(c, rough=.25)
        q = [turned("shaft", rounded([(0, .05), (.085, .05), (.085, .34), (.07, .34), (.07, .2), (0, .2)], .012), m, segs=26), ball("toe", .085, m, (0, -.07, .075), (1, 1.5, .85), u=24, v=14), saw("sole", [(.088 * math.cos(a), .15 * math.sin(a)) for a in np.arange(26) / 26 * TAU], .03, paint("cream", rough=.6), .006, (0, -.05, .016), (Q, 0, 0), 2)]
        p += move(q, (x, 0, 0), t, s)
    whole("boots", p, rays=16)


def mat_():
    m, e = cloth("#8a6a45", "mat"), cloth("navy", "matedge")
    from toys_play import text
    p = [block("mat", (1.3, .7, .03), e, .012), block("in", (1.16, .56, .034), m, .008), text("NOT SANTA", .19, .004, paint("cream", rough=.8), (0, 0, .036), (0, 0, 0))]
    whole("doormat", p, rays=8)


def star_line(r, inner=.45, n=5):
    return [((r if i % 2 == 0 else r * inner) * math.sin(i * math.pi / n), (r if i % 2 == 0 else r * inner) * math.cos(i * math.pi / n)) for i in range(n * 2)]


def sofa():
    c, dark, oak = cloth("#6f8ea8", "sofa"), cloth("#46617a", "sofa_dark"), bare("oak")
    L, p = 2.3, []
    p.append(block("base", (L - .2, .84, .17), oak, .02, (0, .02, .15)))
    for s in (-1, 1):
        arm = curvy([(-.42, .14), (-.44, .4), (-.43, .56), (-.34, .66), (-.2, .665), (.1, .69), (.34, .82), (.43, .92), (.46, .84), (.46, .14)], 40)
        line = smooth([(a, b, 0) for a, b in ((-.42, .14), (-.445, .4), (-.43, .57), (-.33, .665), (-.15, .67), (.1, .7), (.3, .84), (.42, .94), (.475, .86), (.47, .14))], 44)
        a = saw("arm", [(q[0], q[1]) for q in line], .13, oak, .022)
        p += move(a, (s * (L / 2 - .065), 0, 0), Q)
        for y in (-.34, .36):
            p.append(leg((s * (L / 2 - .1), y, 0), .16, .05))
    for s in (-1, 1):
        p.append(cushion("seat", (L / 2 - .15, .84, .24), c, (s * (L / 4 - .068), -.04, .42), puff=.25, piping=dark, k=8))
        p.append(cushion("back", (L / 2 - .15, .26, .56), c, (s * (L / 4 - .068), .29, .74), (-.16, 0, 0), puff=.0, piping=None, buttons=((-.42, .15), (.42, .15)), k=11))
    p.append(block("rear", (L - .2, .07, .56), oak, .02, (0, .43, .3), (-.1, 0, 0)))
    p.append(cushion("pil", (.42, .15, .42), cloth("mustard", "pil"), (-.82, .1, .76), (-.3, .1, .25), 3.2, k=7))
    p.append(cushion("pil", (.38, .14, .38), cloth("rust", "pil2"), (.80, .12, .74), (-.32, -.1, -.3), 3.2, k=7))
    # A knitted blanket, dropped over the back
    b = cloth("#dcc7a0", "throw")

    def f(u, v):
        t = v * 1.25
        path = [(-.17, .62), (-.02, .82), (.2, 1.045), (.4, 1.05), (.5, .9), (.52, .6), (.53, .36)]
        k = np.linspace(0, 1, len(path))
        y, z = float(np.interp(v, k, [q[0] for q in path])), float(np.interp(v, k, [q[1] for q in path]))
        return (.32 + (u - .5) * .74 + .02 * math.sin(v * 8), y + .012 * math.sin(u * 23), z + .02 + .012 * math.sin(u * 17 + v * 6))
    s = shell("throw", f, b, 40, 44, .025)
    ids = [1 if (q // 39) % 11 in (2, 3) else 0 for q in range(len(s.data.polygons))]
    p.append(s)
    for x in np.linspace(-.35, .35, 15):
        p.append(rod("fr", [(.32 + x, .53, .37), (.32 + x + .008, .535, .28)], [.011, .006], b, sides=6, n=4))
    whole("sofa", p, rays=30)


def armchair():
    c, dark, w = cloth("mustard", "chair"), cloth("#b57f2a", "chair_dark"), bare("walnut")
    p = [block("base", (.82, .74, .15), w, .02, (0, .0, .15))]
    for x in (-.35, .35):
        for y in (-.3, .3):
            p.append(leg((x, y, 0), .16, .05))
    p.append(cushion("seat", (.66, .74, .24), c, (0, -.05, .43), puff=.3, piping=dark))
    line = smooth([(a, b, 0) for a, b in ((-.40, .28), (-.42, .8), (-.45, 1.12), (-.33, 1.34), (0, 1.42), (.33, 1.34), (.45, 1.12), (.42, .8), (.40, .28))], 50)
    p.append(saw("back", [(q[0], q[1]) for q in line], .17, c, .06, (0, .33, 0), (-.13, 0, 0), 5))
    p.append(cushion("pad", (.66, .2, .84), c, (0, .19, .9), (-.13, 0, 0), 4, buttons=((-.45, .45), (.45, .45), (0, .05), (-.45, -.35), (.45, -.35)), k=13))
    for s in (-1, 1):
        p.append(cushion("arm", (.17, .72, .34), c, (s * .41, -.03, .5), n=4, k=6))
        p.append(rod("roll", [(s * .425, -.37, .69), (s * .425, .28, .72)], [.095, .09], c, sides=22, n=6, blunt=True))
        p.append(turned("disc", rounded([(0, 0), (.096, 0), (.096, .02), (.05, .035), (0, .035)], .012), dark, segs=30, loc=(s * .425, -.365, .69), rot=(Q, 0, 0)))
        wing = smooth([(a, b, 0) for a, b in ((-.02, .72), (-.2, .86), (-.23, 1.08), (-.12, 1.26), (.06, 1.3), (.1, 1.0), (.1, .72))], 30)
        p += move(saw("wing", [(q[0], q[1]) for q in wing], .1, c, .035, segs=4), (s * .41, .2, 0), Q, tip=(0, 0))
    p.append(cushion("pil", (.36, .13, .36), cloth("cream", "pil3"), (.05, .02, .74), (-.38, 0, .1), 3.2, k=7))
    whole("armchair", p, rays=30)


def table():
    oak = bare("oak")
    p = [turned("top", rounded([(0, .42), (.52, .42), (.545, .45), (.545, .475), (.52, .49), (0, .49)], .014), oak, segs=64)]
    p.append(turned("apron", rounded([(.0, .35), (.4, .35), (.4, .43), (0, .43)], .012), oak, segs=50))
    for i in range(3):
        a = i / 3 * TAU + .5
        p.append(rod("leg", [(.28 * math.sin(a), -.28 * math.cos(a), .38), (.36 * math.sin(a), -.36 * math.cos(a), .2), (.42 * math.sin(a), -.42 * math.cos(a), .012)], [.045, .036, .024], oak, sides=16))
    plate = paint("white", rough=.25)
    p.append(turned("plate", rounded([(0, .492), (.12, .492), (.2, .525), (.205, .532), (.12, .505), (0, .505)], .006), plate, [(.526, .54, paint("sky", rough=.3))], segs=44, loc=(-.1, -.04, 0)))
    r = random.Random(2)
    for x, y, z, tip in ((-.16, -.02, .508, 0), (-.04, -.07, .508, 0), (-.09, .04, .515, .25)):
        c = [turned("cookie", rounded([(0, 0), (.07, 0), (.075, .012), (.065, .024), (0, .028)], .01), bare("#c98a4b", "cookie", .8), segs=24)]
        c += [ball("chip", .011, paint("#4a2c20", "choc", .5), (.045 * math.cos(i * 2.4) * (i % 3) / 2, .045 * math.sin(i * 2.4) * (i % 3) / 2, .025), u=8, v=6) for i in range(7)]
        p += move(c, (x, y, z), r.random() * 6, tip=(tip, 0))
    p.append(turned("glass", rounded([(0, .49), (.055, .49), (.062, .66), (.056, .66), (.052, .505), (0, .505)], .004), mat("glass__cup", "#d8ecf5", .05), segs=28, loc=(.2, .1, 0)))
    p.append(turned("milk", rounded([(0, .5), (.051, .5), (.055, .62), (0, .62)], .004), paint("white", rough=.4), segs=24, loc=(.2, .1, 0)))
    p += move(block("card", (.17, .12, .005), paint("cream", "card", .9), .001, segs=1), (.12, -.2, .492), .3)
    whole("table", p)


def rug():
    """Braided out of old jumpers, one ring at a time."""
    colours = ["cream", "rust", "cream", "navy", "navy", "mustard", "cream", "teal", "teal", "cream", "rust", "rust", "mustard", "cream", "navy", "navy"]
    p, R = [turned("mid", rounded([(0, 0), (.09, 0), (.1, .02), (.08, .034), (0, .036)], .01), cloth("rust", "rug_rust"), segs=24)], .09
    p[0].scale = (1.35, 1, 1)
    for i, c in enumerate(colours):
        R += .088
        segs = max(40, int(R * 130))
        V, sides, n = [], 7, max(10, int(R * 34))
        for k in range(segs):
            a = k / segs * TAU
            for j in range(sides):
                b = j / sides * TAU
                q = .046 * (1 + .16 * math.cos(a * n + b * 2))
                rr = R + q * math.cos(b)
                V.append((rr * 1.35 * math.sin(a), -rr * math.cos(a), max(.002, .016 + q * .46 * math.sin(b))))
        F = [(k * sides + j, (k + 1) % segs * sides + j, (k + 1) % segs * sides + (j + 1) % sides, k * sides + (j + 1) % sides) for k in range(segs) for j in range(sides)]
        p.append(outward(mesh("ring", V, F, cloth({"cream": "#dcc8a2"}.get(c, c), "rug_" + c))))
    whole("rug", p, rays=16, reach=.12)


def lamp():
    w = bare("walnut")
    p = [turned("foot", rounded([(0, 0), (.21, 0), (.215, .03), (.15, .06), (.05, .08), (.035, .16), (.05, .2), (.03, .25), (.022, .7), (.034, .74), (.022, .78), (.02, 1.5), (0, 1.5)], .012), w, segs=36)]
    join("Stand", p, (0, 0, 0))
    shade = [turned("shade", [(.29, 1.4), (.292, 1.41), (.175, 1.83), (.165, 1.83), (.28, 1.4)], glow("#ffdca0", 1.5, "shade"), segs=48)]
    shade += [hoop("trim", r, .011, cloth("rust", "trim"), segs=48, sides=8, loc=(0, 0, z)) for r, z in ((.291, 1.405), (.174, 1.828))]
    shade.append(rod("pull", [(.12, -.1, 1.42), (.12, -.1, 1.26)], [.004, .004], metal("brass"), sides=6, n=3))
    shade.append(ball("bob", .016, metal("brass"), (.12, -.1, 1.25), u=12, v=8))
    join("Shade", shade, (0, 0, 1.4))
    export("lamp")


def bookcase():
    """Books that have been read, and put back anyhow."""
    w, back = bare("walnut"), paint("#5d3b27", "case_back", .7)
    W, D, H, p = 1.5, .36, 2.3, []
    for s in (-1, 1):
        p.append(block("side", (.06, D, H), w, .012, (s * (W / 2 - .03), 0, 0)))
    p.append(block("back", (W - .08, .02, H - .05), back, 0, (0, D / 2 - .02, .02)))
    p.append(saw("crown", rounded([(-W / 2 - .03, 0), (W / 2 + .03, 0), (W / 2 + .03, .06), (.3, .08), (0, .17), (-.3, .08), (-W / 2 - .03, .06)], .05, 6), D + .05, w, .014, (0, -.01, H)))
    r = random.Random(8)
    tones = ["#8c4632", "#3f6b63", "#c08a35", "#4d6478", "#e8d9b8", "#6d4a5c", "#7f8a4c", "#2f4d5c"]
    for i, z in enumerate((.1, .56, 1.0, 1.42, 1.84)):
        p.append(block("shelf", (W - .1, D - .02, .045), w, .01, (0, 0, z - .045)))
        x = -W / 2 + .08
        stop = W / 2 - .09 - (0 if i % 2 else .42)
        while x < stop:
            t, h, d = r.uniform(.035, .075), r.uniform(.22, .35), r.uniform(.2, .26)
            tilt = 0
            if r.random() < .12 and x > -W / 2 + .3:
                tilt = -.22
                x += .05
            m = paint(r.choice(tones), rough=.7)
            b = [block("book", (t, d, h), m, .008, (t / 2, 0, 0), segs=2), block("pages", (t * .7, d - .02, h - .03), paint("cream", "pages", .95), 0, (t / 2, .012, .025))]
            if r.random() < .6:
                b.append(block("band", (t + .004, .02, .018), metal("brass", rough=.45), 0, (t / 2, -d / 2 + .008, h * r.uniform(.6, .8))))
            for q in b:
                q.location = Vector(q.location)
            p += move(b, (x, -.03, z), 0, tip=(0, tilt))
            x += t + .006 + (.03 if tilt else 0)
        if i == 0:
            p += move(ball("globe", .14, paint("sky", rough=.4), (0, 0, .2), u=30, v=18), (.42, -.02, z))
            p.append(turned("gs", rounded([(0, 0), (.09, 0), (.03, .03), (.02, .07), (0, .07)], .01), metal("brass"), segs=24, loc=(.42, -.02, z)))
        elif i == 2:  # a little boat
            hull = saw("hull", rounded([(-.17, .07), (-.12, 0), (.12, 0), (.18, .08)], .02), .09, paint("rust"), .012)
            p += move([hull, block("mast", (.012, .012, .24), bare("oak"), .003, (0, 0, .06)), saw("sail", [(.012, .1), (.13, .1), (.012, .29)], .008, paint("cream", "sail", .9), .002), saw("sail", [(-.012, .1), (-.09, .1), (-.012, .25)], .008, paint("cream", "sail", .9), .002)], (.44, -.02, z))
        elif i == 4:
            p.append(turned("vase", rounded([(0, 0), (.05, 0), (.085, .08), (.07, .17), (.035, .22), (.045, .25), (0, .25)], .02), paint("teal", rough=.3), segs=30, loc=(.45, -.02, z)))
    whole("bookcase", p, rays=24)


def shell_():
    """The house itself: boards, papered walls, and the cut edge you see on a dolls' house."""
    W, B, F_, T, k = 12.0, 3.0, -5.0, 4.1, .16  # wide, back wall, front, tall, thick
    r = random.Random(6)
    tones = ["#a8764b", "#9d6d45", "#b27f53", "#a2714a", "#96683f"]
    p, z, wide = [], F_, .4
    while z < B - .01:
        x = 0.0
        while x < W - .01:
            l = min(W - x, r.uniform(2.2, 4.4))
            if W - x - l < 1.0:
                l = W - x
            p.append(block("board", (l - .008, wide - .008, .05), bare(r.choice(tones), rough=.55), .007, (x + l / 2, z + wide / 2, -.05), segs=1))
            x += l
        z += wide
    join("Floor", p, (0, 0, 0))
    ply = [bare("birch", "ply_a"), bare("#a87a4d", "ply_b")]
    walls = [((W / 2, B + k / 2), (W + 2 * k, k)), ((-k / 2, (B + F_) / 2), (k, B - F_)), ((W + k / 2, (B + 1.0) / 2 - .5 + .0), (k, 0))]
    q = []

    def wall(x0, x1, y0, y1, z0=0.0, z1=T):
        """Five thin layers, so the cut top looks like plywood."""
        long_x = (x1 - x0) > (y1 - y0)
        n = 5
        for i in range(n):
            a, b = i / n, (i + 1) / n
            box_ = (x0, x1, y0 + (y1 - y0) * a, y0 + (y1 - y0) * b) if long_x else (x0 + (x1 - x0) * a, x0 + (x1 - x0) * b, y0, y1)
            q.append(block("ply", (box_[1] - box_[0], box_[3] - box_[2], z1 - z0), ply[i % 2], .003, ((box_[0] + box_[1]) / 2, (box_[2] + box_[3]) / 2, z0), segs=1))
    d0, d1, dh = -2.9, -1.4, 2.75  # the doorway, in this file's back-to-front
    wx0, wx1, wz0, wz1 = 5.18, 7.02, .92, 2.86
    wall(-k, wx0, B, B + k)
    wall(wx1, W + k, B, B + k)
    wall(wx0, wx1, B, B + k, 0, wz0)
    wall(wx0, wx1, B, B + k, wz1, T)
    wall(-k, 0, F_, B)
    wall(W, W + k, d1, B)
    wall(W, W + k, F_, d0)
    wall(W, W + k, d0, d1, dh, T)
    for i in range(3):
        q.append(block("sub", (W + 2 * k, B - F_ + k + .12, .05), ply[i % 2], .004, (W / 2, (B + k + F_ - .12) / 2, -.1 - .05 * i), segs=1))
    join("Ply", q, (0, 0, 0))
    paper = mat("print__wall", "#2f6467", .95)
    h = []

    def sheet(x0, y0, x1, y1, z0, z1):
        V = [(x0, y0, z0), (x1, y1, z0), (x1, y1, z1), (x0, y0, z1)]
        o = mesh("paper", V, [(0, 1, 2, 3)], paper)
        L = math.hypot(x1 - x0, y1 - y0)
        s = x0 + y0
        uv = o.data.uv_layers.new(name="UVMap")
        for i, c in enumerate(((s, z0), (s + L, z0), (s + L, z1), (s, z1))):
            uv.data[i].uv = c
        ink = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        ink.data.foreach_set("color", np.tile([1.0, 0, .5, 1], 4))
        o["laid"] = 1
        h.append(o)
    e = .004
    sheet(0, B - e, wx0, B - e, 0, T)
    sheet(wx1, B - e, W, B - e, 0, T)
    sheet(wx0, B - e, wx1, B - e, 0, wz0)
    sheet(wx0, B - e, wx1, B - e, wz1, T)
    sheet(e, F_, e, B, 0, T)
    sheet(W - e, B, W - e, d1, 0, T)
    sheet(W - e, d0, W - e, F_, 0, T)
    sheet(W - e, d1, W - e, d0, dh, T)
    join("Paper", h, (0, 0, 0))
    cream = paint("cream", rough=.55)
    t = []
    runs = [((0, B), (W, B)), ((0, F_), (0, B)), ((W, d1 + .1), (W, B)), ((W, F_), (W, d0 - .1))]
    for (x0, y0), (x1, y1) in runs:
        for z0, hh, out in ((0, .2, .05), (.2, .035, .035), (T - .42, .07, .06)):
            if x0 == x1:
                s = 1 if x0 == 0 else -1
                t.append(block("rail", (out, abs(y1 - y0), hh), cream, .012, (x0 + s * out / 2, (y0 + y1) / 2, z0), segs=2))
            else:
                t.append(block("rail", (x1 - x0, out, hh), cream, .012, ((x0 + x1) / 2, y0 - out / 2, z0), segs=2))
    for y in (d0 - .06, d1 + .06):
        t.append(block("case", (.26, .14, dh + .06), cream, .016, (W + .06, y, 0)))
    t.append(block("case", (.28, d1 - d0 + .34, .15), cream, .018, (W + .06, (d0 + d1) / 2, dh)))
    join("Trim", t, (0, 0, 0))
    export("house", rays=14, reach=.5, ground=False)


if __name__ == "__main__":
    run(dict(fireplace=fireplace, flame=flame, window=window, curtain=curtain, rail=rail, fir=fir, sofa=sofa, armchair=armchair, table=table, rug=rug, lamp=lamp, bookcase=bookcase, house=shell_, mantel=mantel, wreath=wreath, tent=tent, sideboard=sideboard, pyramid=pyramid, arch=arch, horse=horse, blocks=blocks, basket=basket, boots=boots, doormat=mat_, door=door,
             art_plan=picture("plan", .92, .69, lambda: bare("pine")), art_hill=picture("hill", .8, .6, lambda: metal("brass")), art_grandfather=picture("grandfather", .56, .69, lambda: bare("walnut"))))
