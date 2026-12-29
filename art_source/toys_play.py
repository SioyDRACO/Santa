"""What you carry, what you must not step on, and what children leave lying about.

blender -b --factory-startup -P art_source/toys_play.py -- [names]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wood import *  # noqa: E402,F403

Q = math.pi / 2


def text(s, size, thick, m, at=(0, 0, 0), rot=(Q, 0, 0), font="Fraunces", align="CENTER", bevel=.0):
    """Letters cut out of thin wood. By default they stand up and face the viewer."""
    cu = bpy.data.curves.new("text", "FONT")
    cu.font = bpy.data.fonts.load(os.path.join(ROOT, "assets", "fonts", font + ".ttf"), check_existing=True)
    cu.body, cu.size, cu.extrude, cu.align_x, cu.align_y = s, size, thick / 2, align, "CENTER"
    cu.bevel_depth, cu.bevel_resolution, cu.resolution_u = bevel, 1, 5
    o = bpy.data.objects.new("text", cu)
    bpy.context.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    n = bpy.data.objects.new("text", me)
    bpy.context.collection.objects.link(n)
    me.materials.clear()
    me.materials.append(m)
    n.location, n.rotation_euler = at, rot
    return n


def cookie(r=.2, loc=(0, 0, 0), tip=0.0, seed=1):
    q = random.Random(seed)
    c = [turned("cookie", rounded([(0, 0), (r * .92, 0), (r, r * .15), (r * .86, r * .33), (0, r * .4)], r * .1), bare("#cd8f4e", "cookie", .8), segs=40, wobble=lambda a, z: .025 * math.sin(a * 5 + seed) + .015 * math.sin(a * 9))]
    for i in range(9):
        a, k = i * 2.4 + seed, r * (.16 + .62 * math.sqrt(i / 9))
        c.append(ball("chip", r * q.uniform(.09, .14), paint("#3d231b", "choc", .4), (k * math.cos(a), k * math.sin(a), r * .36), (1, 1, .7), u=10, v=7))
    return move(c, loc, tip=(tip, 0))


def bow(at, m, s=1.0, turn=0.0):
    p = []
    for k in (-1, 1):
        p.append(strip("loop", [(0, 0, .01), (k * .07, -.03, .085), (k * .15, -.01, .09), (k * .17, .01, .045), (k * .1, .02, .012), (0, 0, .015)], (0, 1, 0), [.05, .085, .1, .1, .08, .05], .008, m, 20))
        p.append(strip("tail", [(0, 0, .012), (k * .08, -.05, .03), (k * .15, -.12, .004)], (k * .6, .8, 0), [.05, .06, .075], .006, m, 8))
    p.append(ball("knot", .032, m, (0, 0, .025), (1, 1.1, .8), u=16, v=10))
    return move(p, at, turn, s)


def ribbon(w, d, h, m, b=.055):
    """Round a box, both ways."""
    t = .006
    return [block("r", (b, d + t * 2, h + t), m, .004, (0, 0, 0), segs=1), block("r", (w + t * 2, b, h + t), m, .004, (0, 0, 0), segs=1)]


def gift(i):
    def f():
        gold, cream = paint("#e0b04a", "ribbon_gold", .3), paint("cream", "ribbon_cream", .35)
        p = []
        if i == 1:
            p = [block("box", (.56, .5, .4), paint("mustard", rough=.5), .02), block("lid", (.6, .54, .12), paint("mustard", rough=.5), .02, (0, 0, .38))]
            p += [block("r", (.07, .552, .505), cream, .004, segs=1), block("r", (.612, .07, .505), cream, .004, segs=1)] + bow((0, 0, .5), cream, 1.35, .3)
        elif i == 2:  # a drum, probably
            p = [turned("tin", rounded([(0, 0), (.25, 0), (.25, .5), (0, .5)], .02), paint("plum", rough=.5), [(.07, .13, gold), (.37, .43, gold)], segs=48)]
            for k in range(8):
                a = k / 8 * TAU
                p.append(rod("z", [(.256 * math.sin(a), -.256 * math.cos(a), .12), (.256 * math.sin(a + TAU / 16), -.256 * math.cos(a + TAU / 16), .38)], [.008, .008], cream, sides=6, n=3))
            p += bow((0, 0, .5), gold, 1.2, -.2)
        elif i == 3:  # a ball, no question
            p = [turned("ball", [(.29 * math.sin(k / 26 * math.pi), .28 - .28 * math.cos(k / 26 * math.pi)) for k in range(27)], paint("sky", rough=.5), segs=56, wobble=lambda a, z: .03 * abs(math.sin(a * 7)) * max(0, z / .3 - .5))]
            p.append(turned("twist", curvy([(.10, .52), (.045, .58), (.055, .62), (.13, .72), (.15, .76)], 16) + [(0, .72)], paint("sky", rough=.5), segs=40, wobble=lambda a, z: .16 * math.sin(a * 9) * max(0, (z - .6) / .16)))
            p.append(hoop("tie", .05, .016, gold, segs=24, sides=8, loc=(0, 0, .585)))
            p += bow((0, -.05, .58), gold, .8)
        elif i == 4:
            p = [block("flat", (.74, .52, .22), paint("teal", rough=.5), .018)] + ribbon(.74, .52, .22, paint("rust", rough=.4), .07) + bow((0, 0, .222), paint("rust", rough=.4), 1.35, .5)
        elif i == 5:  # nobody is fooled by this one
            g, st = paint("leaf2", rough=.55), paint("sand", rough=.7)
            crumple = lambda a, z: .025 * math.sin(a * 6 + z * 30) + .015 * math.sin(a * 11)
            p = [turned("body", [(.27 * math.sin(k / 22 * math.pi) ** .9, .0 + .2 - .2 * math.cos(k / 22 * math.pi)) for k in range(23)], g, segs=44, wobble=crumple)]
            p[0].scale = (.85, 1.25, 1)
            p.append(turned("head", [(.155 * math.sin(k / 18 * math.pi), .155 - .155 * math.cos(k / 18 * math.pi)) for k in range(19)], g, segs=36, loc=(0, -.17, .34), wobble=crumple))
            p.append(ball("beak", .07, g, (0, -.35, .47), (1.15, 1.5, .5), u=22, v=12))
            p.append(rod("tail", [(0, .26, .26), (0, .37, .36), (0, .4, .42)], [.1, .07, .02], g, .6, 14, 8))
            p += [hoop("s", .16, .009, st, segs=40, sides=6, loc=(0, -.12, .36), rot=(.5, 0, 0)), hoop("s", .285, .009, st, segs=50, sides=6, loc=(0, 0, .2), rot=(0, Q, 0), squash=(.72, 1.21))]
            p += bow((0, .02, .395), st, .85)
        else:
            p = [saw("stick", [(-.05, 0), (.05, 0), (.05, .74), (.2, .86), (.16, 1.0), (0, 1.03), (-.2, .95), (-.24, .82), (-.05, .76)], .13, paint("rose", rough=.5), .03)]
            p += [hoop("s", .06, .012, cream, segs=26, sides=6, loc=(0, 0, z), squash=(1, 1.25)) for z in (.18, .45)] + bow((0, -.07, .72), cream, .95)
            p = move(p, (0, 0, .03), 0, tip=(-.0, 0))
        whole("gift%d" % i, p, rays=24)
    return f


def sack():
    b = cloth("#a98458", "sack")

    def f(u, v):
        a = u * TAU
        r = float(np.interp(v, [0, .1, .3, .55, .75, .86, .93, 1], [.30, .45, .52, .47, .35, .33, .38, .43]))
        z = float(np.interp(v, [0, .1, .3, .55, .75, .86, .93, 1], [0, .02, .22, .54, .78, .88, .95, .99]))
        r *= 1 + .045 * math.sin(a * 3 + 1) * math.sin(v * 3) + .03 * math.sin(a * 7) * (v > .5) * (v - .5) * 2 + .02 * math.sin(a * 5 + v * 9)
        return (r * math.sin(a), -r * math.cos(a), z + .02 * math.sin(a * 4) * v)
    p = [shell("sack", f, b, 60, 26, .03, closed=True), turned("bottom", rounded([(0, 0), (.32, 0), (.3, .02), (0, .02)], .005), b, segs=30)]
    p.append(turned("dark", [(0, .74), (.33, .74), (.33, .76), (0, .76)], paint("#3b2a20", "sackdark", .95), segs=30))
    p.append(rod("rope", [(.37 * math.sin(a), -.37 * math.cos(a), .865 + .01 * math.sin(a * 3)) for a in np.linspace(0, TAU, 30)], [.018, .018], paint("cream", "rope", .8), sides=8, n=70))
    p.append(cushion("patch", (.2, .03, .2), cloth("rust", "patch"), (.16, -.47, .36), (.0, .1, .33), k=4))
    join("Sack", p, (0, 0, 0))
    gold, cream = paint("#e0b04a", "ribbon_gold", .3), paint("cream", "ribbon_cream", .35)
    for i, (c, r, x, y, z, t, s) in enumerate((("mustard", cream, -.14, -.06, .74, .3, .30), ("plum", gold, .16, -.1, .72, -.4, .27), ("teal", paint("rust", rough=.4), .03, .14, .74, .8, .32))):
        q = [block("g", (s, s, s), paint(c, rough=.5), .012, (0, 0, 0), segs=2)] + ribbon(s, s, s, r, .045) + bow((0, 0, s), r, .75)
        join("Peek%d" % (i + 1), move(q, (x, y, z), t, tip=(.16 - .1 * i, .2 * (i - 1))), (x, y, z))
    export("sack", rays=24)


def mousetrap():
    """Exactly what it looks like."""
    oak, steel = bare("pine"), metal("#b9b4ac", "steel", .3)
    p = [block("base", (1.5, 1.1, .085), oak, .02)]
    p += [block("edge", (1.5, .09, .088), paint("mustard", rough=.6), .012, (0, y, 0), segs=2) for y in (-.5, .5)]
    p.append(text("for SANTA", .2, .006, paint("rust", rough=.6), (0, -.375, .087), (0, 0, .03), "Caveat"))
    for s in (-1, 1):
        a, n = np.linspace(0, TAU * 7, 150), 150
        p.append(rod("spring", [(s * (.14 + .40 * i / (n - 1)), .08 + .062 * math.cos(q), .155 + .062 * math.sin(q)) for i, q in enumerate(a)], [.011, .011], steel, sides=7, n=n))
        p.append(rod("staple", [(s * .62, .02, .06), (s * .62, .04, .16), (s * .62, .12, .16), (s * .62, .14, .06)], [.012, .012], steel, sides=7, n=14))
    p.append(rod("axle", [(-.66, .08, .155), (.66, .08, .155)], [.016, .016], steel, sides=8, n=3))
    join("Base", p, (0, 0, 0))
    bar = [(-.6, .08), (-.6, .3), (-.6, .47), (-.585, .52), (-.54, .535), (-.3, .535), (0, .535), (.3, .535), (.54, .535), (.585, .52), (.6, .47), (.6, .3), (.6, .08)]
    join("Bar", [rod("bar", [(x, y, .155) for x, y in bar], [.022, .022], steel, sides=10, n=60)], (0, .08, .155))
    join("Latch", [rod("latch", [(.02, .52, .12), (.02, .4, .2), (.02, .1, .2), (.02, -.04, .14)], [.011, .011], steel, sides=7, n=18)], (.02, .52, .1))
    join("Pedal", [block("pedal", (.42, .3, .018), metal("brass"), .006, (0, -.14, .1), (-.08, 0, 0), segs=2)], (0, .02, .1))
    join("Cookie", cookie(.21, (0, -.14, .125), -.08), (0, -.14, .12))
    export("mousetrap", rays=24)


def jack():
    """A present for Santa. It has been waiting all evening."""
    y_, o = paint("mustard", rough=.5), paint("rust", rough=.5)
    W, D, H = .9, .82, .86
    p = [block("floor", (W, D, .05), y_, .012), block("roof", (W + .04, D + .04, .06), o, .016, (0, 0, H)), block("back", (W, .05, H), y_, .012, (0, D / 2 - .025, 0))]
    for s in (-1, 1):
        p.append(block("side", (.05, D, H), y_, .012, (s * (W / 2 - .025), 0, 0)))
        p.append(saw("star", star_(.17), .02, paint("cream", rough=.5), .005, (0, 0, 0)))
        move(p[-1], (s * (W / 2 + .006), 0, H * .5), Q)
        for z in (.0, H - .07):
            p.append(block("trim", (.03, D + .02, .07), o, .008, (s * (W / 2 + .005), 0, z), segs=2))
    p.append(block("dark", (W - .1, .02, H - .1), paint("#3a2320", "jackdark", .9), 0, (0, D / 2 - .06, .06)))
    p += [rod("crank", [(W / 2, .1, .42), (W / 2 + .1, .1, .42), (W / 2 + .1, .1, .56), (W / 2 + .18, .1, .56)], [.018, .018], metal("brass"), sides=8, n=24), ball("grip", .04, o, (W / 2 + .2, .1, .56), (1.3, 1, 1), u=16, v=10)]
    p += [block("r", (.09, D + .06, .015), paint("cream", "ribbon_cream", .35), .003, (0, 0, H + .058), segs=1)] + bow((0, -.05, H + .06), paint("cream", "ribbon_cream", .35), 1.7, .15)
    join("Box", p, (0, 0, 0))
    lid = [block("lid", (W - .02, .05, H - .02), y_, .014, (0, -D / 2, .02)), text("?", .62, .02, o, (0, -D / 2 - .03, .43), bevel=.006)]
    lid += [block("trim", (W - .02, .02, .06), o, .006, (0, -D / 2 - .028, z), segs=2) for z in (.03, H - .07)]
    join("Lid", lid, (0, -D / 2, .02))
    a, n = np.linspace(0, TAU * 11, 230), 230
    join("Spring", [rod("sp", [(.13 * math.cos(q), .3 - i / (n - 1), .44 + .13 * math.sin(q)) for i, q in enumerate(a)], [.016, .016], metal("#b9b4ac", "steel", .3), sides=7, n=n)], (0, .3, .44))
    g, w = paint("#d8582c", "glove", .3), paint("cream", rough=.5)
    gl = [ball("fist", .25, g, (0, -.33, .46), (1.0, 1.05, .92), u=40, v=26), ball("knuckle", .19, g, (0, -.40, .53), (1.12, .9, .8), u=36, v=22)]
    gl.append(rod("thumb", [(.2, -.12, .46), (.27, -.27, .5), (.21, -.41, .53)], [.075, .085, .07], g, sides=18, n=14))
    gl += [turned("cuff", rounded([(0, 0), (.155, 0), (.17, .13), (0, .13)], .02), w, segs=36, loc=(0, -.02, .44), rot=(Q, 0, 0)), hoop("band", .163, .02, g, segs=36, sides=8, loc=(0, -.09, .44), rot=(Q, 0, 0))]
    gl += [rod("lace", [(-.05, -.16 - .05 * i, .665 - .003 * i), (.05, -.19 - .05 * i, .667 - .003 * i)], [.009, .009], w, sides=6, n=3) for i in range(3)]
    join("Glove", gl, (0, 0, .44))
    export("jack", rays=24, near={"Box": [], "Lid": [], "Spring": [], "Glove": []}, ground=False)


def star_(r, inner=.48, n=5):
    return [((r if i % 2 == 0 else r * inner) * math.sin(i * math.pi / n), (r if i % 2 == 0 else r * inner) * math.cos(i * math.pi / n)) for i in range(n * 2)]


def bait():
    """A plate on the floor. Who puts a plate on the floor?"""
    p = [turned("plate", rounded([(0, 0), (.2, 0), (.33, .045), (.34, .055), (.32, .058), (.2, .018), (0, .018)], .006), paint("cream", rough=.3), [(.036, .2, paint("mustard", rough=.4))], segs=52)]
    join("Plate", p, (0, 0, 0))
    join("Cookie", cookie(.21, (0, 0, .025), 0, 4), (0, 0, .02))
    export("bait", rays=24)


def engine():
    t, m, k, b = paint("teal", rough=.35), paint("mustard", rough=.4), paint("black", rough=.4), metal("brass")
    p = [block("chassis", (.4, 1.06, .1), k, .015, (0, 0, .13))]
    p.append(turned("boiler", rounded([(0, 0), (.19, 0), (.19, .66), (.165, .69), (0, .69)], .02), t, [(.1, .13, b), (.34, .37, b), (.58, .61, b)], segs=44, loc=(0, .1, .43), rot=(Q, 0, 0)))
    p.append(turned("face", rounded([(0, .69), (.13, .69), (.13, .71), (0, .72)], .008), k, segs=36, loc=(0, .1, .43), rot=(Q, 0, 0)))
    p.append(ball("eye", .055, glow("#ffe2a0", 3.0, "headlight"), (0, -.62, .5), (1, .6, 1), u=22, v=14))
    p.append(hoop("rim", .058, .013, b, segs=28, sides=8, loc=(0, -.62, .5), rot=(Q, 0, 0)))
    p.append(turned("stack", rounded([(0, .58), (.05, .58), (.045, .74), (.1, .88), (.1, .92), (.07, .92), (.06, .86), (0, .86)], .008), k, segs=30, loc=(0, -.42, 0)))
    p += [turned("dome", rounded([(0, .58), (.07, .58), (.07, .64), (.04, .7), (0, .71)], .015), b, segs=28, loc=(0, -.14, 0)), turned("bell", rounded([(0, .59), (.02, .59), (.02, .64), (.045, .645), (.02, .7), (0, .71)], .006), b, segs=20, loc=(0, .03, 0))]
    p += [block("cab", (.46, .36, .5), t, .016, (0, .32, .23)), block("roof", (.54, .5, .05), m, .02, (0, .31, .75), top=(.96, .96))]
    for s in (-1, 1):
        p.append(block("win", (.012, .2, .2), glow("#ffcf7a", .9, "cabwin"), .003, (s * .232, .32, .48), segs=1))
        p.append(rod("rod", [(s * .245, -.3, .16), (s * .245, .3, .16)], [.014, .014], b, sides=8, n=3))
    p.append(saw("cow", [(-.24, 0), (.24, 0), (.13, .17), (-.13, .17)], .06, m, .01, (0, -.58, .04), (-.35, 0, 0)))
    join("Engine", p, (0, 0, 0))
    for i, y in enumerate((-.3, 0, .3)):
        q = [rod("ax", [(-.2, y, .15), (.2, y, .15)], [.02, .02], k, sides=8, n=3)]
        for s in (-1, 1):
            q.append(turned("wheel", rounded([(0, 0), (.14, 0), (.15, .02), (.14, .045), (.05, .05), (0, .055)], .008), m, segs=30, loc=(s * .2, y, .15), rot=(0, s * Q, 0)))
            q += [move([turned("hole", rounded([(0, .035), (.028, .035), (.028, .052), (0, .052)], .003), k, segs=10, loc=(.085 * math.cos(a), .085 * math.sin(a), 0))], (s * .2, y, .15), 0, tip=(0, s * Q))[0] for a in np.arange(5) / 5 * TAU]
        join("Wheels%d" % (i + 1), q, (0, y, .15))
    export("engine", rays=20)


def wagon():
    r, k, m, p = paint("rust", rough=.4), paint("black", rough=.4), paint("mustard", rough=.4), []
    p.append(block("bed", (.42, .8, .07), k, .012, (0, 0, .15)))
    for s in (-1, 1):
        p += [block("side", (.03, .78, .2), r, .01, (s * .2, 0, .21), segs=2), block("end", (.4, .03, .2), r, .01, (0, s * .375, .21), segs=2)]
        for y in (-.26, .26):
            p.append(turned("wheel", rounded([(0, 0), (.115, 0), (.125, .02), (.115, .04), (.04, .045), (0, .05)], .008), m, segs=26, loc=(s * .19, y, .125), rot=(0, s * Q, 0)))
    p.append(rod("hook", [(0, -.4, .17), (0, -.54, .17)], [.018, .018], k, sides=8, n=3))
    q = random.Random(4)
    for i, (x, y) in enumerate(((-.09, -.24), (.09, -.2), (-.08, .02), (.1, .06), (-.02, .25))):
        p += move([block("cube", (.17, .17, .17), paint(("sky", "cream", "leaf2", "plum", "mustard")[i], rough=.45), .015)], (x, y, .22), q.uniform(-.5, .5), tip=(0, 0))
    p += move([block("cube", (.17, .17, .17), paint("rose", rough=.45), .015)], (0, -.08, .385), .5)
    whole("wagon", p, rays=20)


LOOP = (4.3, 3.7, 1.35)  # wide, deep, corner


def lap(t, w, d, r):
    """A point and its direction on a rounded square, t metres along."""
    a, b, c = w - 2 * r, d - 2 * r, math.pi / 2 * r
    t %= 2 * (a + b) + 4 * c
    x, y, h = -a / 2, -d / 2, 0.0
    for L in (a, c, b, c, a, c, b, c):
        curve = L == c
        if t <= L:
            if not curve:
                return x + math.cos(h) * t, y + math.sin(h) * t, h
            q = t / r
            cx, cy = x - math.sin(h) * r, y + math.cos(h) * r
            return cx + math.sin(h + q) * r, cy - math.cos(h + q) * r, h + q
        t -= L
        if not curve:
            x, y = x + math.cos(h) * L, y + math.sin(h) * L
        else:
            cx, cy = x - math.sin(h) * r, y + math.cos(h) * r
            h += Q
            x, y = cx + math.sin(h) * r, cy - math.cos(h) * r
    return x, y, h


def track():
    w, d, r = LOOP
    total = 2 * (w + d - 4 * r) + TAU * r
    n, p = round(total / .25), []
    for i in range(n):
        x, y, h = lap(i / n * total, w, d, r)
        p.append(block("tie", (.1, .6, .03), bare("walnut"), .006, (x, y, 0), (0, 0, h), segs=1))
    for s in (-.19, .19):
        q = []
        for i in range(161):
            x, y, h = lap(i / 160 * total, w, d, r)
            q.append((x - math.sin(h) * s, y + math.cos(h) * s, .045))
        p.append(rod("rail", q, [.017, .017], metal("brass", "railway", .35), sides=6, n=320, blunt=True))
    whole("track", p, rays=12, reach=.15)


def tin():
    p = [turned("tin", rounded([(0, 0), (.2, 0), (.2, .44), (.185, .44), (.185, .03), (0, .03)], .008), paint("teal", rough=.35), [(.03, .06, metal("brass")), (.38, .42, metal("brass"))], segs=44, loc=(0, 0, .2), rot=(Q, 0, 0))]
    p.append(text("MARBLES", .1, .004, paint("cream", rough=.5), (0, -.22, .403), (0, 0, 0)))
    whole("tin", p, rays=20)


def marble():
    whole("marble", [ball("m", .075, paint("white", "marble", .08), (0, 0, .075), u=22, v=14)], ground=False)


def teddy():
    f, c, k = cloth("#b9834e", "teddy"), cloth("cream", "teddy2"), paint("ink", rough=.2)
    p = [ball("body", .19, f, (0, 0, .2), (1, .9, 1.05)), ball("tum", .13, c, (0, -.075, .2), (.95, .85, 1.05), u=26, v=16), ball("head", .175, f, (0, -.02, .50), (1.05, .95, .95)), ball("snout", .08, c, (0, -.17, .46), (1.1, .8, .85), u=24, v=14), ball("nose", .026, k, (0, -.235, .485), (1.3, .8, .9), u=14, v=10)]
    for s in (-1, 1):
        p += [ball("ear", .068, f, (s * .14, 0, .64), (1, .6, 1), u=20, v=14), ball("in", .042, c, (s * .14, -.03, .64), (1, .5, 1), u=16, v=10), ball("eye", .02, k, (s * .07, -.175, .54), u=12, v=8)]
        p += [rod("arm", [(s * .15, -.02, .33), (s * .24, -.08, .24), (s * .25, -.13, .19)], [.06, .062, .06], f, sides=16, n=9), rod("leg", [(s * .1, -.05, .1), (s * .15, -.2, .075), (s * .16, -.27, .08)], [.07, .075, .078], f, sides=16, n=9), ball("pad", .052, c, (s * .163, -.335, .085), (1, .35, 1), u=18, v=10)]
    p.append(line_on("m", [(-.03, .0), (0, -.02), (.03, .0)], .006, k, lambda u, v, d: (u, -.238 - d, .45 + v)))
    p += bow((0, -.15, .345), paint("teal", rough=.5), .8)
    whole("teddy", p, rays=24)


def lantern():
    b = metal("brass")
    p = [turned("base", rounded([(0, 0), (.13, 0), (.13, .04), (.09, .07), (0, .07)], .01), b, segs=30), turned("top", rounded([(0, .34), (.12, .34), (.12, .37), (.05, .44), (.03, .47), (0, .47)], .01), b, segs=30)]
    p += [rod("bar", [(.1 * math.sin(a), -.1 * math.cos(a), .06), (.1 * math.sin(a), -.1 * math.cos(a), .35)], [.008, .008], b, sides=6, n=3) for a in np.arange(4) / 4 * TAU]
    p.append(turned("light", curvy([(0.0, .08), (.05, .1), (.06, .17), (.035, .25), (0, .31)], 14), glow("#ffc45e", 5.0, "lanternlight"), segs=20))
    p.append(rod("grip", [(-.1, 0, .4), (-.09, 0, .53), (0, 0, .58), (.09, 0, .53), (.1, 0, .4)], [.009, .009], b, sides=6, n=20))
    whole("lantern", p, rays=16)


def word(s_, c, size=.62, edge="#3a2a22"):
    """Shouted in plywood."""
    def f():
        n, r = len(s_), random.Random(len(s_) * 7 + ord(s_[0]))
        back, front, x = [], [], 0.0
        for i, ch in enumerate(s_):
            o = text(ch, size * (1 + .10 * math.sin(i * 2.1)), .09, paint(c, rough=.4), bevel=.012)
            w = o.dimensions.x
            b = text(ch, size * (1 + .10 * math.sin(i * 2.1)), .05, bare("birch", "ply_a", .6), bevel=.055)
            t = r.uniform(-.13, .13)
            for q, y in ((o, -.05), (b, .03)):
                q.location = (x + w / 2, y, .06 * math.sin(i * 1.7))
                q.rotation_euler = (Q, t, 0)
            front.append(o), back.append(b)
            x += w + size * .10
        for q in front + back:
            q.location.x -= x / 2
        whole("word_" + "".join(k for k in s_.lower() if k.isalnum()), front + back, ground=False, rays=12, reach=.2)
    return f


def mark(name, s_, c, size=1.0):
    def f():
        whole(name, [text(s_, size, .12, paint(c, rough=.4), (0, -.05, 0), bevel=.014), text(s_, size, .06, bare("birch", "ply_a", .6), (0, .04, 0), bevel=.07)], ground=False, rays=12, reach=.2)
    return f


def bubble():
    """A thought, sawn out of plywood. The cookie goes in front."""
    line = []
    lumps = [(0, .30, .34), (.33, .20, .28), (.44, -.05, .24), (.22, -.22, .25), (-.12, -.25, .27), (-.42, -.10, .25), (-.35, .19, .28)]
    for i in range(140):
        a = i / 140 * TAU
        d = np.array((math.sin(a), math.cos(a)))
        best = .1
        for x, y, r in lumps:
            k = d @ (x, y)
            q = r * r - (x * x + y * y - k * k)
            if q > 0:
                best = max(best, k + math.sqrt(q))
        line.append((d[0] * best, d[1] * best))
    p = [saw("cloud", line, .05, paint("cream", "bubble", .6), .012, segs=2), saw("edge", [(x * 1.07, z * 1.08) for x, z in line], .03, bare("birch", "ply_a", .6), .006, (0, .03, 0), segs=1)]
    p += [turned("dot", rounded([(0, -.02), (r, -.02), (r, .02), (0, .02)], .006), paint("cream", "bubble", .6), segs=26, loc=(x, 0, z), rot=(Q, 0, 0)) for x, z, r in ((-.34, -.60, .085), (-.44, -.77, .05))]
    whole("bubble", p, ground=False, rays=10, reach=.15)


def arrow():
    g = metal("#e8b850", "arrowgold", .3)
    whole("arrow", [saw("a", [(-.10, .75), (.10, .75), (.10, .36), (.30, .36), (0, 0), (-.30, .36), (-.10, .36)], .17, g, .035, segs=4)], ground=False, rays=12, reach=.2)


def heart():
    line = [(16 * math.sin(t) ** 3 / 17 * .2, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17 * .2) for t in np.arange(50) / 50 * TAU]
    whole("heart", [saw("h", line, .07, paint("rose", rough=.35), .02)], ground=False, rays=10)


def cube():
    c = [block("cube", (.24, .24, .24), bare("birch"), .02)]
    for k, (n, ch) in enumerate((("teal", "A"), ("mustard", "B"), ("rose", "C"), ("sky", "D"))):
        c += move([pad("sq", .098, .098, paint(n, rough=.5), flat((0, -.1205, .12)), 9, .004, .3, 4, 36), text(ch, .19, .006, paint("cream", rough=.5), (0, -.126, .12))], (0, 0, 0), k * Q)
    for v in (lambda u, w, d: (u, w, .2405 + d), ):
        c.append(pad("sq", .098, .098, paint("plum", rough=.5), v, 9, .004, .3, 4, 36))
    c = move(c, (0, 0, -.12))
    whole("cube", c, ground=False, rays=12)


def yarn():
    k = cloth("rose", "ballyarn")
    p = [ball("y", .17, k, u=30, v=20)]
    for j in range(16):
        p.append(hoop("t", .168, .012, k, segs=44, sides=5, loc=(0, 0, 0), rot=(j * .7, j * 1.3, 0)))
    whole("yarn", p, ground=False, rays=12)


def menuboard():
    b, gold = metal("brass"), metal("#e2b45c", "goldleaf", .34)
    line = rounded([(-1.35, -1.25), (1.35, -1.25), (1.35, 1.0), (.75, 1.12), (0, 1.32), (-.75, 1.12), (-1.35, 1.0)], .14, 6)
    p = [saw("board", line, .1, paint("#1f3f3a", "signboard", .5), .025)]
    p.append(saw("rim", [(x * .945, z * .945 + .004) for x, z in line], .112, gold, .004, segs=1, holes=[[(x * .925, z * .925 + .005) for x, z in line]]))
    for x in (-.8, .8):
        p += [hoop("link", .05, .012, b, 1.45, segs=20, sides=7, loc=(x, 0, 1.17 + i * .105), rot=(Q, 0, Q * (i % 2))) for i in range(16)]
    whole("menuboard", p, ground=False, rays=12, reach=.2)


WORDS = {"word_snap": word("SNAP!", "rust"), "word_boing": word("BOING!", "mustard"), "word_choo": word("CHOO!", "teal"), "word_whoops": word("WHOOPS!", "sky"), "word_santa": word("SANTA!!", "red"), "word_aaargh": word("AAARGH!", "red", .7),
         "word_shh": word("shh", "cream", .4), "word_phew": word("phew", "cream", .42), "word_caught": word("CAUGHT!", "red", .7), "word_zz": word("z", "sky", .5), "mark_bang": mark("mark_bang", "!", "red"), "mark_what": mark("mark_what", "?", "mustard")}
if __name__ == "__main__":
    run({**WORDS, **dict(bubble=bubble, arrow=arrow, heart=heart, cube=cube, yarn=yarn, menuboard=menuboard), **{"gift%d" % i: gift(i) for i in range(1, 7)}, **dict(sack=sack, mousetrap=mousetrap, jack=jack, bait=bait, engine=engine, wagon=wagon, track=track, tin=tin, marble=marble, teddy=teddy, lantern=lantern)})
