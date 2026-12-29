"""The wooden cast: Santa, the children, Grandma and the cat. Every moving piece is its own part with its own joint.

blender -b --factory-startup -P art_source/toys_people.py -- [names]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wood import *  # noqa: E402,F403


def empty(name, at=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.location = at
    return o


Q_ = math.pi / 2


def ease(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


def tree(root, links):
    """Hangs parts on each other: {child: parent}, from the outside in."""
    bpy.context.view_layer.update()
    at = {o.name: o.matrix_world.translation.copy() for o in bpy.data.objects}
    for child, parent in links.items():
        c, p = bpy.data.objects[child], bpy.data.objects[parent] if isinstance(parent, str) else parent
        c.parent = p
        c.matrix_parent_inverse = Matrix.Identity(4)
        c.location = at[child] - at[p.name]
    bpy.context.view_layer.update()


def sit_flat(o, z=.012):
    """Planes the bottom off, so it stands."""
    for v in o.data.vertices:
        v.co.z = max(v.co.z, z)
    return o


def oval(a, b, n=40, k=2.0):
    return [(a * math.copysign(abs(math.cos(t)) ** (2 / k), math.cos(t)), b * math.copysign(abs(math.sin(t)) ** (2 / k), math.sin(t))) for t in np.arange(n) / n * TAU]


def star(r, inner=.48, n=5, turn=0.0):
    return [((r if i % 2 == 0 else r * inner) * math.sin(i * math.pi / n + turn), (r if i % 2 == 0 else r * inner) * math.cos(i * math.pi / n + turn)) for i in range(n * 2)]


def star_shape(t, n=5, inner=.5):
    q = ((t - math.pi / 2) / (TAU / n)) % 1.0
    q = min(q, 1 - q) * 2
    return 1 / (1 + q * (1 / inner - 1))


def bead_eye(name, R, az, el, c, scale, r=.036, tall=1.25):
    f = on_ball(R, az, el, c, scale)
    at = f(0, 0, -r * .18)
    a = math.radians(az)
    eye = ball("e", r, paint("ink", rough=.12), at, (.92, .55, tall), (0, 0, a), 24, 14)
    p = f(r * .32, r * .5, r * .34)
    return join(name, [eye, ball("g", r * .25, paint("white", rough=.3), p, (1, .5, 1), (0, 0, a), 12, 8)], at)


# ---------------------------------------------------------------- Santa
def santa():
    red, white, black, skin = paint("red"), paint("white", rough=.55), paint("black", rough=.34), face("skin", "santa")
    H = (0, -.01, 1.32)
    R, S = .335, (1.0, .96, .97)
    root = empty("Santa")

    # A big turned bell, painted in rings
    prof = curvy([(.30, .215), (.415, .235), (.485, .33), (.507, .46), (.49, .61), (.435, .77), (.345, .92), (.24, 1.02), (.13, 1.075)], 40)
    body = [turned("b", [(0, .215)] + prof + [(0, 1.09)], red, segs=64)]
    Z = np.array([p[1] for p in prof])
    rad = lambda z: float(np.interp(z, Z, [p[0] for p in prof]))
    body.append(hoop("hem", .425, .066, white, .95, 18, .09, 90, 14, (0, 0, .25)))
    f = on_lathe(prof, .645)
    body.append(pad("front", .058, .36, white, f, 9, .024, .22, 7, 60))
    belt = [(0, .455)] + rounded([(rad(.455) - .01, .455), (rad(.455) + .022, .455), (rad(.51) + .025, .51), (rad(.57) + .022, .57), (rad(.57) - .01, .57)], .012) + [(0, .57)]
    body.append(turned("belt", belt, black, segs=64))
    g = on_lathe([(r + .024, z) for r, z in prof], .512)
    body.append(pad("buckle", .098, .085, metal("brass"), g, 7, .026, .3, 9, 60, .62))
    body.append(pad("prong", .062, .011, metal("brass"), on_lathe([(r + .03, z) for r, z in prof], .512, 3), 4, .016, .6, 5, 24))
    for z in (.69, .80, .905):
        body.append(pad("btn", .024, .024, black, on_lathe([(r + .022, q) for r, q in prof], z), 2, .018, .8, 6, 24))
    body.append(hoop("collar", .235, .06, white, .9, 12, .09, 60, 12, (0, 0, 1.015)))
    join("Body", body, (0, 0, .24))

    # Legs: short, with somewhere to put a boot
    for s, n in ((1, "R"), (-1, "L")):
        x = .175 * s
        leg = [rod("t", [(x, 0, .30), (x, 0, .19)], [.128, .12], red)]
        leg.append(turned("shaft", rounded([(0, .03), (.108, .03), (.104, .12), (.112, .2), (0, .2)], .02), black, segs=40, loc=(x, .012, 0)))
        toe = ball("toe", .11, black, (0, 0, 0), (1.0, 1.55, .92))
        toe.location = (x, -.062, .088)
        leg.append(sit_flat(join("toe", [toe]), .022))
        leg.append(saw("sole", oval(.107, .172, 44, 2.3), .024, bare("walnut"), .006, (x, -.06, .013), (math.pi / 2, 0, 0)))
        leg.append(hoop("cuff", .112, .038, white, .85, 10, .1, 50, 12, (x, .012, .2)))
        join("Leg" + n, leg, (x, 0, .28))

    # Arms hang straight down from a pegged shoulder; the pose is up to the game
    for s, n in ((1, "R"), (-1, "L")):
        x, z = .385 * s, .915
        arm = [rod("u", [(x, 0, z + .005), (x, 0, z - .13), (x, 0, z - .235)], [.112, .108, .094], red)]
        join("Arm" + n, arm, (x, 0, z))
        e = z - .235
        fore = [rod("f", [(x, 0, e + .01), (x, -.004, e - .15)], [.093, .106], red)]
        fore.append(hoop("cuff", .083, .045, white, .85, 10, .1, 50, 12, (x, -.004, e - .165)))
        fore.append(rod("mitt", [(x, -.004, e - .2), (x, -.008, e - .27), (x, -.01, e - .305)], [.074, .1, .086], paint("mitt", rough=.6), .82, up=(1, 0, 0)))
        fore.append(rod("thumb", [(x - .045 * s, -.05, e - .205), (x - .062 * s, -.092, e - .255)], [.036, .038], paint("mitt", rough=.6), sides=14))
        join("Fore" + n, fore, (x, 0, e))

    # Head: painted, with a proper hole behind the beard
    on = lambda az, el, roll=0, up=0.0: on_ball(R + up, az, el, H, S, roll)
    head = [ball("h", R, skin, H, S, u=56, v=34)]
    head.append(ball("nose", .07, paint("nose", rough=.4), on(0, -2)(0, 0, .034), (1.05, .95, .9)))
    for s in (1, -1):
        head.append(pad("cheek", .062, .054, paint("blush", rough=.55), on(38 * s, -7), 2, .004, .9, 6, 36))
        head.append(ball("ear", .066, skin, (H[0] + s * .338, H[1] + .03, H[2] - .005), (.5, .8, 1.15), u=24, v=16))
    def nape(u, v):  # and the hair at the back, cut the same way
        th = math.pi + (u * 2 - 1) * 1.62
        lob = abs(math.sin(math.pi * u * 11)) ** .7
        el = math.radians(mix(30, -40 - 7 * lob, v))
        r = R + (.02 + .022 * lob) * (1 - .4 * v ** 5)
        return (H[0] + r * math.sin(th) * math.cos(el), H[1] - r * .96 * math.cos(th) * math.cos(el), H[2] + r * .97 * math.sin(el))
    head.append(shell("nape", nape, white, 11 * 12 + 1, 18, .02))
    join("Head", head, (0, .02, 1.07))

    for s, n in ((1, "R"), (-1, "L")):
        bead_eye("Eye" + n, R, 18.5 * s, 11, H, S, .037, 1.28)
        q = on(0, 0)
        pts = [on(az * s, el)(0, 0, .012) for az, el in ((9, 25), (17, 29.5), (27, 27), (34, 20.5))]
        join("Brow" + n, [rod("w", pts, [.022, .033, .03, .010], white, .8, 16, 16, up=(0, -1, 0))], on(19 * s, 27)(0, 0, 0))
        pts = [tuple(np.array(on(az * s, el)(0, 0, .03))) for az, el in ((3, -14), (12, -13.5), (25, -19), (38, -17), (47, -9))]
        join("Tache" + n, [rod("m", pts, [.03, .06, .056, .038, .012], white, .85, 24, 26, up=(0, -1, 0), grooves=4, deep=.16)], on(2 * s, -13)(0, 0, .02))

    # The mouth is its own part, so it can stretch
    join("Hole", [pad("hole", .165, .14, paint("mouth", rough=.8), on(0, -35), 2.7, .012, .25, 8, 60), pad("teeth", .105, .027, white, on(0, -21), 5, .03, .5, 6, 40)], on(0, -30)(0, 0, 0))

    # The beard is the jaw. It is carved in one piece, and drops like a nutcracker's.
    N = 9

    def beard(u, v):
        th = (u * 2 - 1) * 1.9
        s = abs(th) / 1.9
        lob = abs(math.sin(math.pi * (u * N + .24 * math.sin(v * 5.2 + 1.2 + th) * (1 - s * .6) * v))) ** .72
        top = mix(-.118, .10, ease(.25, .9, s))
        end = mix(-.52, -.03, s ** .82) - .062 * lob * (1 - s * .6)
        z = mix(top, end, v)
        r = float(np.interp(z, [-.62, -.5, -.4, -.28, -.15, 0, .1], [.50, .462, .425, .372, .345, .337, .318]))
        d = (.022 + .036 * lob) * (1 - .55 * v ** 5) * (.55 + .45 * ease(0, .12, v)) * mix(1, .55, s)
        return (H[0] + (r + d) * math.sin(th), H[1] - (r + d) * .97 * math.cos(th), H[2] + z)
    b = mesh("bd", [], [], None)
    bpy.data.objects.remove(b)
    jaw = [shell("beard", beard, white, 9 * 14 + 1, 30, .035)]
    jaw.append(pad("tongue", .085, .05, paint("tongue", rough=.35), on(0, -40), 2.4, .022, .8, 7, 36))
    join("Jaw", jaw, (0, .03, H[2] - .02))

    # Hat: the tip is a second piece, so it can flop
    tilt = Euler((math.radians(-9), 0, 0)).to_matrix()
    hc = Vector((H[0], H[1] + .012, H[2] + .165))
    brim = hoop("brim", .298, .074, white, .92, 20, .1, 100, 16, tuple(hc), (math.radians(-9), 0, 0), (1, .97))
    crown = turned("crown", [(.0, .0)] + curvy([(.30, .0), (.298, .07), (.27, .16), (.215, .255), (.165, .315)], 20) + [(.09, .345), (0, .352)], red, segs=56, loc=tuple(hc), rot=(math.radians(-9), 0, 0))
    join("Hat", [brim, crown], tuple(hc))
    p0 = hc + tilt @ Vector((0, 0, .30))
    pts = [p0 + tilt @ Vector(q) for q in ((0, 0, -.01), (.03, .02, .10), (.12, .04, .175), (.23, .045, .15), (.30, .04, .05))]
    tip = [rod("tip", [tuple(p) for p in pts], [.172, .137, .1, .07, .05], red, n=22, sides=26, up=(0, 1, 0)), ball("pom", .088, white, tuple(pts[-1] + Vector((.018, 0, -.06))), u=32, v=20)]
    join("HatTip", tip, tuple(p0))

    tree(root, {"Body": root, "LegR": root, "LegL": root, "ArmR": "Body", "ArmL": "Body", "ForeR": "ArmR", "ForeL": "ArmL", "Head": "Body", "Jaw": "Head", "Hole": "Head", "Hat": "Head", "HatTip": "Hat",
                "EyeR": "Head", "EyeL": "Head", "BrowR": "Head", "BrowL": "Head", "TacheR": "Head", "TacheL": "Head"})
    top = ["Hat", "HatTip", "TacheR", "TacheL"]
    export("santa", ground=False, near={"Head": top[2:], "TacheR": ["Head", "TacheL"], "TacheL": ["Head", "TacheR"], "BrowR": ["Head", "Hat"], "BrowL": ["Head", "Hat"], "Hat": ["HatTip", "Head"], "HatTip": ["Hat"], "ForeR": ["ArmR"], "ForeL": ["ArmL"], "ArmR": ["ForeR"], "ArmL": ["ForeL"]})


# ---------------------------------------------------------------- the children
def child(name, skin="skin", hair="#6b3f2a", night=("sky", "cream"), pattern="stripes", tall=1.0, wide=1.0, do="buns", slipper=("white", "rose"), bow="mustard"):
    sk = face(skin, name)
    h = paint(hair, name + "_hair", .38)
    a, b = paint(night[0], rough=.6), paint(night[1], rough=.6)
    lift = (tall - 1) * .55
    R, S = .268, (1.0, .96, .97)
    H = (0, -.006, .90 + lift)
    root = empty(name.capitalize())
    top = .69 + lift
    k = (top - .13) / .56
    prof = curvy([(w * wide, .13 + (z - .13) * k) for w, z in ((.2, .13), (.262, .15), (.283, .22), (.268, .36), (.225, .5), (.165, .615), (.10, .675))], 34)
    bands = []
    if pattern == "stripes":
        z, i = .13, 0
        while z < top:
            bands.append((z, z + .07, b if i % 2 else a))
            z, i = z + .07, i + 1
    body = [turned("b", [(0, .13)] + prof + [(0, top)], a, bands, segs=56)]
    if pattern == "dots":
        for q, (z, n) in enumerate(((.19, 11), (.27, 10), (.35, 10), (.43, 8), (.51, 7), (.58, 5))):
            for i in range(n):
                body.append(pad("dot", .02, .02, b, on_lathe(prof, .13 + (z - .13) * k, (i + .5 * (q % 2)) / n * 360 + 9), 2, .003, .7, 4, 18))
    if pattern == "checks":
        for z in (.2, .33, .46, .58):
            body.append(turned("ck", [(float(np.interp(.13 + (q - .13) * k, [p_[1] for p_ in prof], [p_[0] for p_ in prof])) + .0025, .13 + (q - .13) * k) for q in np.linspace(z - .018, z + .018, 5)], b, segs=56))
        for i in range(10):
            body.append(pad("ck", .012, .235, b, on_lathe(prof, .13 + (.39 - .13) * k, i / 10 * 360 + 18), 9, .003, .3, 9, 36))
    if pattern == "stars":
        q = 0
        for z, n in ((.215, 9), (.33, 8), (.445, 7), (.56, 5)):
            for i in range(n):
                q += 1
                body.append(pad("st", .032, .032, b, on_lathe(prof, .13 + (z - .13) * k, (i + .5 * (q % 2) + .25 * (n % 3)) / n * 360), 2, .004, .6, 4, 30, shape=star_shape))
    f = lambda z, d=.0: on_lathe([(r + d, q) for r, q in prof], .13 + (z - .13) * k)
    if pattern != "stripes":
        body.append(pad("front", .024, .235, b, f(.40), 8, .008, .3, 5, 40))
    for z in (.27, .38, .49):
        body.append(pad("btn", .017, .017, paint("white"), f(z, .006), 2, .012, .8, 5, 20))
    body.append(hoop("collar", .128, .026, b, .8, segs=44, sides=10, loc=(0, 0, top - .045)))
    join("Body", body, (0, 0, .15))

    for s, n in ((1, "R"), (-1, "L")):
        x = .108 * s
        shoe = ball("s", .092, paint(slipper[0], rough=.7), (0, 0, 0), (.95, 1.45, .85), u=30, v=18)
        shoe.location = (x, -.045, .07)
        leg = [rod("l", [(x, 0, .19), (x, 0, .09)], [.062, .058], a), sit_flat(join("s", [shoe]), .012)]
        if do == "curls":  # small dinosaurs
            for i, (y, z, r) in enumerate(((-.115, .125, .02), (-.065, .148, .026), (-.012, .15, .026), (.04, .13, .02))):
                leg.append(turned("spike", rounded([(0, -.01), (r, -.01), (0, r * 1.7)], .006), paint(slipper[1]), segs=14, loc=(x, y, z)))
        else:  # rabbits, with ears that have given up
            for e in (1, -1):
                leg.append(rod("ear", [(x + .028 * e, -.05, .135), (x + .04 * e, -.03, .19), (x + .062 * e, .015, .205)], [.014, .024, .016], paint(slipper[0], rough=.7), .55, 12, up=(0, -1, .4)))
                leg.append(rod("in", [(x + .032 * e, -.054, .15), (x + .043 * e, -.038, .185)], [.007, .012], paint(slipper[1]), .5, 10, up=(0, -1, .4)))
            leg.append(ball("n", .013, paint(slipper[1]), (x, -.176, .082), u=12, v=8))
        for e in (1, -1):
            leg.append(ball("i", .011, paint("ink", rough=.2), (x + .034 * e, -.158, .1), u=12, v=8))
        join("Leg" + n, leg, (x, 0, .17))
        ax, az = (.205 * wide) * s, top - .105
        arm = [rod("u", [(ax, 0, az + .005), (ax, 0, az - .1), (ax, 0, az - .205)], [.066, .064, .062], a)]
        if pattern == "stripes":
            for q in (.07, .15):
                arm.append(turned("ring", rounded([(0, -.018), (.0675, -.018), (.0665, .018), (0, .018)], .003, 2), b, segs=28, loc=(ax, 0, az - q)))
        arm.append(hoop("cuff", .052, .017, b, .9, segs=36, sides=10, loc=(ax, 0, az - .212)))
        arm.append(ball("hand", .058, sk, (ax, -.004, az - .262), (.95, .85, 1.05), u=26, v=16))
        arm.append(ball("thumb", .024, sk, (ax - .04 * s, -.032, az - .25), u=14, v=10))
        join("Arm" + n, arm, (ax, 0, az))

    on = lambda az, el, roll=0: on_ball(R, az, el, H, S, roll)
    head = [ball("h", R, sk, H, S, u=52, v=32), ball("nose", .03, paint("nose", name + "_nose"), on(0, -7)(0, 0, .012), (1.1, .9, .9), u=20, v=12)]
    for s in (1, -1):
        head.append(pad("cheek", .046, .04, paint("blush", name + "_blush", .55), on(37 * s, -14), 2, .003, .9, 6, 32))
        head.append(ball("ear", .05, sk, (H[0] + s * .268, H[1] + .02, H[2] - .015), (.5, .8, 1.1), u=20, v=14))
    ink = paint("ink", rough=.3)

    # Hair is a carved cap: V-grooves running from the crown to the hairline
    front = {"buns": 38, "curls": 34, "bob": 20, "tuft": 46, "braids": 40, "rollers": 44}[do]
    back = -52 if do == "bob" else -36

    def cap(u, v):
        a_ = u * TAU
        s = abs(((u + .5) % 1.0) - .5) * 2  # 0 at the front, 1 at the back
        low = math.radians(mix(front, back, ease(.12, .5 if do == "bob" else .62, s)) + (0 if do == "bob" else 5 * math.cos(a_ * 7) * (1 - s)))
        el = mix(math.pi / 2, low, v)
        g = abs(math.sin(a_ * 11 + v * 1.4)) ** .6
        d = (.026 + .011 * g * ease(.05, .4, v)) * (1 - .35 * v ** 6)
        r = R + d
        return (H[0] + r * S[0] * math.sin(a_) * math.cos(el), H[1] - r * S[1] * math.cos(a_) * math.cos(el), H[2] + r * S[2] * math.sin(el))
    if do == "curls":
        head.append(shell("cap", cap, h, 80, 18, .02, closed=True))
        n = 150
        for i in range(n):  # a lot of small turned knobs
            z = 1 - (i + .5) / n * 1.62
            a_ = i * 2.399963
            s = abs((a_ / TAU + .5) % 1.0 - .5) * 2
            low = math.sin(math.radians(mix(front + 2, -36, ease(.12, .62, s))))
            if z < low:
                continue
            q = math.sqrt(max(0, 1 - z * z))
            r = R + .028 + .012 * math.sin(i * 7.7)
            head.append(ball("k", .046 + .008 * math.sin(i * 3.1), h, (H[0] + r * q * math.sin(a_), H[1] - r * q * math.cos(a_) * .98, H[2] + r * z), u=14, v=9))
    else:
        head.append(shell("cap", cap, h, 144, 22, .02, closed=True))
    if do == "tuft":  # slept on it
        for az, el, dx, dz, w in ((-6, 74, -.05, .13, .05), (10, 70, .06, .15, .055), (24, 64, .12, .08, .045), (-24, 62, -.11, .07, .045), (4, 58, .02, .06, .05)):
            q = np.array(on(az, el)(0, 0, .02))
            head.append(rod("tuft", [tuple(q), tuple(q + [dx * .5, -.01, dz * .75]), tuple(q + [dx * 1.25, -.03, dz])], [w, w * .8, .008], h, .5, 14, 10, up=(0, -1, .3), grooves=2, deep=.12))
    if do == "braids":
        for s_ in (1, -1):
            for j in range(6):
                q = (H[0] + (.262 + .012 * j) * s_, H[1] - .02 - .008 * j, H[2] - .06 - .062 * j)
                head.append(ball("plait", .05 - .003 * j, h, q, (.9, .85, .95), (0, .5 * (-1) ** j, 0), u=18, v=12))
            head.append(hoop("tie", .03, .013, paint(bow, rough=.5), segs=20, sides=8, loc=(H[0] + .334 * s_, H[1] - .066, H[2] - .43)))
            head.append(rod("end", [(H[0] + .334 * s_, H[1] - .066, H[2] - .43), (H[0] + .35 * s_, H[1] - .07, H[2] - .52)], [.026, .008], h, sides=12, n=6, grooves=2))
    if do == "rollers":  # do not laugh
        for az, el, c in ((0, 60, "rose"), (40, 52, "sky"), (-40, 52, "sky"), (75, 40, "rose"), (-75, 40, "rose"), (0, 86, "sky"), (130, 45, "rose"), (-130, 45, "sky"), (180, 50, "rose")):
            q = on(az, el)(0, 0, .055)
            a = math.radians(az)
            head += [turned("roll", rounded([(0, -.085), (.05, -.085), (.05, .085), (0, .085)], .01), paint(c, rough=.4), segs=20, loc=q, rot=(0, Q_, a)), hoop("curl", .047, .013, h, segs=22, sides=8, loc=q, rot=(0, Q_, a)), hoop("curl", .047, .013, h, segs=22, sides=8, loc=tuple(np.array(q) + [.045 * math.cos(a), .045 * math.sin(a), 0]), rot=(0, Q_, a)), hoop("curl", .047, .013, h, segs=22, sides=8, loc=tuple(np.array(q) - [.045 * math.cos(a), .045 * math.sin(a), 0]), rot=(0, Q_, a))]
    if do in ("buns", "braids"):
        for az0, az1, el0, el1, w in ((14, -34, 52, 14, .046), (16, -12, 55, 21, .044), (8, 34, 54, 17, .042)):  # a fringe that was cut at home
            pts = [on(mix(az0, az1, t), mix(el0, el1, t ** 1.4))(0, 0, .034) for t in np.linspace(0, 1, 5)]
            head.append(rod("fr", pts, [.02, w, w * .9, w * .6, .008], h, .42, 16, 14, up=tuple(np.array(on((az0 + az1) / 2, 35)(0, 0, 1)) - np.array(H)), grooves=2, deep=.12))
    join("Head", head, (0, .015, H[2] - .235))
    links = {"Body": root, "LegR": root, "LegL": root, "ArmR": "Body", "ArmL": "Body", "Head": "Body"}

    if do == "rollers":  # a shawl, and glasses, asleep or not
        c = cloth("mustard", "shawl")

        def shawl(u, v):
            a_ = (u * 2 - 1) * 2.75 + math.pi
            z = top - .02 - v * (.23 + .05 * math.cos(a_ * 1.0 + math.pi))
            r = float(np.interp(z, [p_[1] for p_ in prof], [p_[0] for p_ in prof])) + .035 + .008 * math.sin(a_ * 13) * v
            return (r * math.sin(a_), -r * math.cos(a_), z)
        w = [shell("shawl", shawl, c, 60, 9, .02)] + [hoop("glass", .075, .009, metal("brass"), segs=30, sides=7, loc=on(22 * e, -2)(0, 0, .045), rot=(Q_, 0, math.radians(20 * e))) for e in (1, -1)]
        w += [rod("bridge", [on(6, -1)(0, 0, .06), on(0, 1)(0, 0, .066), on(-6, -1)(0, 0, .06)], [.007, .007], metal("brass"), sides=6, n=8)]
        join("Shawl", w[:1], (0, 0, top))
        join("Specs", w[1:], (0, 0, H[2]))
        links["Shawl"], links["Specs"] = "Body", "Head"
    if do == "buns":
        for s, n in ((1, "R"), (-1, "L")):
            at = (H[0] + .222 * s, H[1] + .045, H[2] + .205)
            bun = turned("bun", [(.112 * math.sin(i / 20 * math.pi), -.112 * math.cos(i / 20 * math.pi)) for i in range(21)], h, segs=60, loc=at, rot=(0, .7 * s, 0), wobble=lambda a_, z: .05 * abs(math.sin(a_ * 4 + z * 22)))
            join("Bun" + n, [bun, hoop("band", .066, .02, paint(bow, rough=.6), segs=32, sides=10, loc=(H[0] + .162 * s, H[1] + .035, H[2] + .155), rot=(0, .72 * s, 0))], (H[0] + .15 * s, H[1] + .035, H[2] + .145))
            links["Bun" + n] = "Head"

    shut, wide_ = [], []
    for s in (1, -1):
        f = on(21 * s, -1)
        shut.append(line_on("lid", [(-.047, .012), (-.022, -.013), (.022, -.013), (.047, .012)], .0098, ink, f, .003))
        for x, y, dx, dy in ((.047, .010, .02, -.012), (.024, -.012, .012, -.02), (-.002, -.0165, 0, -.02)):
            shut.append(line_on("lash", [(x * s, y), ((x + dx) * s, y + dy)], .0065, ink, f, .003, 5))
        shut.append(line_on("br", [(-.04, .078), (0, .09), (.04, .078)], .008, h, f, .003))
        wide_.append(pad("w", .058, .068, paint("white", rough=.3), on(20 * s, 1), 2, .012, .8, 7, 34))
        wide_.append(pad("p", .036, .043, ink, on_ball(R + .009, 19 * s, 1, H, S), 2, .01, .8, 6, 28))
        wide_.append(pad("g", .011, .012, paint("white", rough=.3), on_ball(R + .02, 19 * s + 2.6, 4, H, S), 2, .003, .8, 4, 16))
        wide_.append(line_on("br", [(-.046, .108), (0, .126), (.046, .108)], .0095, h, on(20 * s, 0), .003))
    join("Shut", shut, H)
    join("Open", wide_, H)
    join("Oh", [pad("o", .026, .032, paint("mouth"), on(0, -25), 2, .003, .8, 5, 28)], on(0, -25)(0, 0, 0))
    grin = lambda t: 1.0 if math.sin(t) <= .16 else .16 / math.sin(t)
    join("Grin", [pad("g", .098, .085, paint("mouth"), on(0, -20), 2, .004, .3, 7, 48, shape=grin), pad("t", .072, .015, paint("white"), on_ball(R + .003, 0, -20.6, H, S), 5, .005, .5, 4, 32), pad("q", .046, .024, paint("tongue"), on_ball(R + .003, 0, -33, H, S), 2, .005, .8, 5, 28)], on(0, -22)(0, 0, 0))
    for n in ("Shut", "Open", "Oh", "Grin"):
        links[n] = "Head"
    tree(root, links)
    export(name, ground=False, near={"Head": [q for q in ("BunR", "BunL") if q in links], "BunR": ["Head"], "BunL": ["Head"], "Body": ["Head"]})


def undressed():
    """What is under the coat. Same joints, so the game can swap the pieces."""
    skin, vest, shorts, heart = face("skin", "santa"), paint("cream", "vest", .7), paint("white", "shorts", .6), paint("rust", "heart", .5)
    prof = curvy([(.30, .215), (.415, .235), (.485, .33), (.507, .46), (.49, .61), (.435, .77), (.345, .92), (.24, 1.02), (.13, 1.075)], 40)
    body = [turned("b", [(0, .215)] + prof + [(0, 1.09)], vest, [(0, .505, shorts), (.505, .545, heart), (.99, 1.2, skin)], segs=64)]
    hs = lambda t: .62 + .38 * abs(math.sin(t)) ** .5 * (1.12 - .5 * math.sin(t)) if False else (1 - math.sin(t)) * .5 + .45 + .22 * math.sqrt(abs(math.cos(t))) * math.sin(t) / (math.sin(t) + 1.6)
    q = 0
    for z, n in ((.29, 9), (.41, 10)):
        for i in range(n):
            q += 1
            f = on_lathe(prof, z, (i + .5 * (q > 9)) / n * 360 + 12)
            body.append(pad("ht", .036, .036, heart, lambda u, v, d, f=f: f(u, v + .008, d), 2, .003, .7, 5, 30, shape=hs))
    for z in (.62, .72, .82, .91):
        body.append(turned("rib", [(float(np.interp(w, [p_[1] for p_ in prof], [p_[0] for p_ in prof])) + .003, w) for w in (z - .006, z, z + .006)], paint("sand", "rib", .7), segs=64))
    for z in (.68, .8, .9):
        body.append(pad("btn", .02, .02, paint("sand", "rib", .7), on_lathe([(r + .004, w) for r, w in prof], z), 2, .012, .8, 5, 20))
    join("Body", body, (0, 0, .24))
    for s, n in ((1, "R"), (-1, "L")):
        x, z = .385 * s, .915
        join("Arm" + n, [rod("u", [(x, 0, z + .005), (x, 0, z - .13), (x, 0, z - .235)], [.112, .1, .08], skin), turned("sl", rounded([(0, -.1), (.112, -.1), (.12, .0), (.09, .08), (0, .1)], .015), vest, segs=36, loc=(x, 0, z))], (x, 0, z))
        e = z - .235
        fore = [rod("f", [(x, 0, e + .01), (x, -.004, e - .19)], [.078, .066], skin)]
        fore += [rod("mitt", [(x, -.004, e - .19), (x, -.008, e - .27), (x, -.01, e - .305)], [.074, .1, .086], paint("mitt", rough=.6), .82, up=(1, 0, 0)), rod("thumb", [(x - .045 * s, -.05, e - .205), (x - .062 * s, -.092, e - .255)], [.036, .038], paint("mitt", rough=.6), sides=14)]
        join("Fore" + n, fore, (x, 0, e))
        x = .175 * s
        leg = [rod("t", [(x, 0, .30), (x, 0, .16)], [.1, .075], skin)]
        leg += [turned("sock", rounded([(0, .05), (.085, .05), (.082, .2), (0, .2)], .012), paint("leaf2", "sock", .7), [(.09, .12, paint("cream")), (.15, .18, paint("cream"))], segs=32, loc=(x, .012, 0))]
        toe = ball("toe", .098, paint("leaf2", "sock", .7), (0, 0, 0), (1.0, 1.5, .8))
        toe.location = (x, -.05, .068)
        leg.append(sit_flat(join("toe", [toe]), .006))
        join("Leg" + n, leg, (x, 0, .28))
    export("santa_vest", ground=False, near={"Body": [], "ArmR": ["ForeR"], "ArmL": ["ForeL"]})


KIDS = {
    "nils": lambda: child("nils", "#f0bd94", "#dcae5c", ("mustard", "cream"), "checks", 1.06, 1.0, "tuft", ("slate", "cream")),
    "yuki": lambda: child("yuki", "#eebf96", "#231f26", ("rose", "cream"), "dots", .94, .97, "bob", ("cream", "rose")),
    "ada": lambda: child("ada", "#f3c3a0", "#b4552b", ("#a99bc9", "cream"), "stripes", 1.14, .92, "braids", ("plum", "cream"), "teal"),
    "grandma": lambda: child("grandma", "#ecbb93", "#c9c6c4", ("plum", "rose"), "dots", 1.62, 1.28, "rollers", ("rose", "cream")),
    "mia": lambda: child("mia"),
    "leo": lambda: child("leo", "#9a6242", "#2b1d1f", ("mint", "cream"), "stars", 1.22, .9, "curls", ("olive", "mustard")),
}
if __name__ == "__main__":
    run({"santa": santa, "santa_vest": undressed, **KIDS})
