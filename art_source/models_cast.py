"""Santa and the kids: tailored cloth, real hair and proper leather on bones.

blender -b --factory-startup -P art_source/models_cast.py -- santa kid
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from bl import ball as orb, bow, box, dashes, export, join, lathe, locks, mat, pivot, reset, strip, tube, unit  # noqa: E402
from clay import Rig, aim, ball, between, blend, body, creases, cut, front, grow, limb, lumpy, meet, reach, ring, side, slab, strap  # noqa: E402

LR = ((-1, "R"), (1, "L"))
Q = math.pi / 2


def finish(name, rig, parts):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    rig.o.parent = root
    for p in parts:
        p.parent = root
    export(name)


def glow(*spots):
    """Colour in cheeks and noses, fading out softly. Each spot is (centre, size, strength)."""
    return lambda P: np.max([k * np.exp(-((P - np.array(c)) ** 2).sum(1) / (r * r)) for c, r, k in spots], axis=0)


def eye(at, r, look, skin, colour, big=.62, lid=.42, tilt=0.0, wide=.92):
    """An eye with an iris, a pupil and lids, not a bead."""
    white, edge, iris, pupil, glint = mat("eye_white", "#f8f3ea", .12), mat("iris_edge", "#2a1c15", .1), mat("iris_" + colour.strip("#"), colour, .08), mat("eye_black", "#0d0a09", .05), mat("glint", "#ffffff", .1, 0, 1.0)
    c = np.array(at, float)
    e = ball(c, r, (wide, .62, 1.12))
    lx, lz = c[0] + look[0], c[2] + look[1]
    y = front(e, lx, lz)
    disc = lambda up, k, m, h, t: body("i", meet(.0015, grow(e, up), ball((lx, y, lz), r * k, (.94, 1.2, 1.06))), m, h, t)
    P = [body("e", e, white, r * .12, 900), disc(.0018, big, edge, r * .075, 700), disc(.003, big * .86, iris, r * .075, 600), disc(.0042, big * .5, pupil, r * .06, 400)]
    for dx, dz, k in ((.24, .3, .2), (-.2, -.26, .1)):
        gx, gz = lx + r * dx * big * 1.4, lz + r * dz * big * 1.4
        P.append(body("g", meet(.002, grow(e, .0062), ball((gx, front(e, gx, gz), gz), r * k, (1, 2, 1))), glint, r * .035, 160))
    P.append(body("lid", meet(.003, grow(e, .0085), side((c[0], c[1], c[2] + r * lid), (tilt, 0, -1))), skin, r * .1, 700))
    P.append(body("low", meet(.003, grow(e, .005), side((c[0], c[1], c[2] - r * .82), (0, 0, 1))), skin, r * .1, 300))
    return P


def santa_coat():
    torso = blend(.16, ball((0, -.04, .53), .475, (1, .96, .8)), ball((0, .015, .86), .285, (1.08, .92, .82)), ball((0, 0, .3), .45, (1, .95, .5)))
    arms = {}
    for s, n in LR:
        arms["Arm" + n] = limb([(s * .2, .01, .86), (s * .34, .005, .865), (s * .47, 0, .855)], [.135, .124, .116])
        arms["Fore" + n] = limb([(s * .47, 0, .855), (s * .56, -.015, .85), (s * .645, -.04, .845)], [.116, .112, .108])
    whole = blend(.055, torso, arms["ArmR"], arms["ArmL"], arms["ForeR"], arms["ForeL"])
    return torso, arms, meet(.02, whole, side((0, 0, .2), (0, 0, -1)))


def santa():
    reset()
    red, fur, beard_m = mat("felt__santa_red", "#ad1c27", .9), mat("fur__white", "#fbf4e6", .95), mat("fur__beard", "#fffcf6", .95)
    skin = mat("skin", "#efb393", .5)
    black, sole = mat("leather", "#251d1d", .34), mat("leather__sole", "#4f3524", .75)
    gold, green, thread = mat("gold", "#dba645", .26, 1.0), mat("knit__mitten", "#2b6b4d", .95), mat("felt__thread", "#8d7a58", .9)

    torso, arms, coat = santa_coat()
    rig = Rig({"Body": (0, 0, .3), "ArmR": (-.27, .01, .86), "ArmL": (.27, .01, .86), "ForeR": (-.47, 0, .855), "ForeL": (.47, 0, .855),
               "Hips": (0, 0, .3), "LegR": (-.18, 0, .32), "LegL": (.18, 0, .32)})
    pull = {"Body": torso, **arms}
    folds, rnd = [], random.Random(3)
    out = lambda a, z, f=torso: reach(f, (0, 0, z), (math.sin(a), -math.cos(a), 0))
    for i in range(17):  # cloth gathers above the belt, and flares below it
        a = i * math.tau / 17 + rnd.uniform(-.1, .1)
        folds.append((out(a, .5), out(a + rnd.uniform(-.2, .2), rnd.uniform(.6, .72)), .013))
        folds.append((out(a + .18, .4), out(a + .18 + rnd.uniform(-.08, .08), .27), .017))
    for s, _ in LR:
        for dx, t, d in ((-.07, .05, .012), (-.02, -.05, .016), (.03, .04, .013), (.1, -.03, .008)):  # elbows
            folds.append(((s * (.47 + dx - t), -.115, .92), (s * (.47 + dx + t), -.085, .765), d))
        for q in ((.3, -.1, .755, .13, -.33, .66, .014), (.26, -.14, .8, .1, -.31, .77, .011), (.25, .12, .78, .1, .3, .66, .012), (.24, -.13, .9, .13, -.23, .93, .008)):  # armpits and shoulders
            folds.append(((s * q[0], q[1], q[2]), (s * q[3], q[4], q[5]), q[6]))
        for k in range(10):  # the seam where the sleeve is sewn in
            a, b = k * math.tau / 10, (k + 1) * math.tau / 10
            folds.append(((s * .235, .01 + .15 * math.cos(a), .865 + .145 * math.sin(a)), (s * .235, .01 + .15 * math.cos(b), .865 + .145 * math.sin(b)), .005))
    suit = [rig.skin(body("coat", creases(coat, folds, .017), red, .0135, 19000), pull, .028)]
    on_body = lambda *o: [suit.append(rig.skin(q, "Body")) for q in o]
    on_body(body("hem", meet(.05, grow(torso, .035), between(2, .175, .27)), fur, .02, 2600))
    on_body(body("strip", meet(.03, grow(torso, .018), between(0, -.045, .045), side((0, 0, 0), (0, 1, 0)), between(2, .24, .98)), fur, .017, 1100))
    on_body(body("collar", ring((0, -.005, 1.0), .225, .055, s=(1.06, 1), tall=.95), fur, .02, 1700))
    # A leather belt with stitched edges and a buckle you could cut your thumb on
    on_body(strap("belt", torso, (0, 0, .455), (0, 0, 1), .054, .05, black, 104, 4, .9, tuck=.03))
    A = np.linspace(0, math.tau, 121)
    for h in (-.042, .042):
        d = [np.array([math.sin(a), -math.cos(a), 0]) for a in A]
        on_body(dashes("st", [reach(torso, (0, 0, .455 + h), q) + q * .051 for q in d], d, thread, .02, .016, .006, .004))
    y = front(torso, 0, .455) - .062
    tilt = (.1, 0, 0)
    for dx, dz, w, h in ((0, .082, .25, .034), (0, -.082, .25, .034), (-.108, 0, .034, .17), (.108, 0, .034, .17)):
        on_body(box("buckle", (w, .03, h), gold, (dx, y - .006 - dz * .1, .455 + dz), tilt, .012))
    on_body(box("prong", (.128, .014, .017), gold, (.05, y - .024, .455), tilt, .008), box("loop", (.022, .022, .13), black, (.17, y + .012, .455), (0, 0, .35), .006))
    for z in (.62, .74, .86):
        on_body(lathe("btn", [(0, .016), (.012, .015), (.02, .008), (.027, .012), (.034, .008), (.036, 0), (0, -.01)], gold, (0, front(grow(torso, .018), 0, z) - .034, z), (Q, 0, 0), segs=22))
    for s, n in LR:
        d, w = np.array([s * .103, -.032, -.006]), np.array([s * .645, -.04, .845])
        suit.append(rig.skin(body("cuff", ball(w + d * .1, .12, (1, 1, .45), aim(d)), fur, .017, 1000), "Fore" + n))
        c = w + d * 1.15
        mitt = blend(.02, ball(c, .1, (.88, 1.02, 1.05), aim(d)), ball(c + d * .55, .083, (.95, 1.05, 1), aim(d)), limb([c + (-s * .02, -.06, .02), c + (s * .005, -.12, .035)], [.042, .036]))
        suit.append(rig.skin(body("mitt", creases(mitt, [(c + (s * .0, -.05, .075), c + (s * .09, -.06, .05), .008), (c + (-s * .03, -.085, -.02), c + (s * .05, -.07, -.05), .007)], .012), green, .0105, 2800), "Fore" + n))
    # Trousers and boots
    lim = {"Leg" + n: limb([(s * .17, 0, .34), (s * .18, 0, .2)], [.155, .13]) for s, n in LR}
    pel = ball((0, 0, .36), .34, (1, .9, .5))
    suit.append(rig.skin(body("trousers", blend(.04, pel, lim["LegR"], lim["LegL"]), mat("felt__trousers", "#a51a25", .9), .015, 4000), {"Hips": pel, **lim}, .02))
    for s, n in LR:
        boot = blend(.03, limb([(s * .185, .015, .22), (s * .19, .01, .1)], [.116, .11]), ball((s * .195, -.085, .08), .135, (.9, 1.32, .68)))
        boot = meet(.004, boot, side((0, 0, .028), (0, 0, -1)))
        ank = [((s * .185 - .09, -.09, .15), (s * .185 + .09, -.09, .135), .014), ((s * .185 - .08, -.1, .125), (s * .185 + .1, -.1, .115), .01), ((s * .195 - .1, -.2, .075), (s * .195 + .1, -.2, .075), .006)]
        c = (s * .194, -.05, .02)
        P = [reach(boot, (c[0], c[1], .034), (math.sin(a), -math.cos(a), 0), .5) for a in np.linspace(0, math.tau, 60)]
        suit += [rig.skin(o, "Leg" + n) for o in (body("boot", creases(boot, ank, .014), black, .0115, 3400), strap("welt", boot, c, (0, 0, 1), .017, .015, sole, 56, 2, .5, tuck=.09), body("sole", meet(.003, grow(boot, .01), side((0, 0, .034), (0, 0, 1)), side((0, 0, .004), (0, 0, -1))), sole, .012, 700),
                                                          box("heel", (.17, .1, .034), sole, (s * .19, .055, .016), bevel=.01), dashes("st", [p + unit(p - np.array([c[0], c[1], p[2]])) * .008 + (0, 0, .004) for p in P], [(0, 0, 1)] * 60, thread, .016, .012, .005, .004),
                                                          body("bcuff", ring((s * .185, .01, .2), .112, .032, tall=.9), fur, .016, 900))]
    rig.wear("Suit", suit)

    # Head
    skull = blend(.09, ball((0, 0, 1.22), .29, (1, .95, .96)), ball((-.15, -.17, 1.13), .115), ball((.15, -.17, 1.13), .115), ball((0, -.05, 1.08), .22, (1, 1, .8)))
    ears = [cut(.012, blend(.02, ball((s * .29, .02, 1.2), .078, (.5, .85, 1.1)), ball((s * .3, .02, 1.16), .04, (.6, .8, 1))), ball((s * .345, -.03, 1.205), .042, (.7, 1, 1.25))) for s, _ in LR]
    nose = blend(.03, ball((0, -.32, 1.175), .08, (1.1, .95, .94)), *[ball((s * .062, -.29, 1.155), .042) for s, _ in LR])
    face = blend(.012, blend(.03, skull, *ears), nose)
    wrinkles = [((s * .185, -.24, 1.27 + k * .022), (s * (.235 + .01 * k), -.18, 1.262 + k * .036), .004) for s, _ in LR for k in (-1, 0, 1)] + [((s * .075, -.32, 1.12), (s * .17, -.3, 1.075), .008) for s, _ in LR]
    face = creases(face, wrinkles, .008)
    rosy = glow(((-.19, -.25, 1.13), .085, .75), ((.19, -.25, 1.13), .085, .75), ((0, -.38, 1.17), .085, .85), ((-.31, .02, 1.2), .07, .5), ((.31, .02, 1.2), .07, .5))
    head = [body("face", face, skin, .0115, 9000, blush=rosy)]
    # White hair round the back, and sideburns that run up under the hat
    back = cut(.03, meet(.04, grow(skull, .02), side((0, .0, 1.2), (0, -1, 0)), between(2, 1.02, 1.5)), grow(blend(.02, *ears), .004))
    burns = [limb([(s * .235, -.075, 1.42), (s * .28, -.085, 1.29), (s * .285, -.095, 1.17), (s * .25, -.13, 1.05)], [.03, .034, .046, .06]) for s, _ in LR]
    head.append(body("hair", blend(.03, back, *burns), beard_m, .016, 2400))
    parts = [pivot(join("Head", head), (0, 0, 1.02))]
    # Beard: long combed locks over a full base
    base = blend(.07, ball((0, -.15, 1.02), .225, (1.08, .74, .72)), *[limb([(s * .27, -.07, 1.13), (s * .22, -.14, 1.0)], [.06, .08]) for s, _ in LR])
    lk = []
    for i, (x, z, r) in enumerate([(-.25, .93, .055), (.25, .93, .055), (-.19, .82, .062), (.19, .82, .062), (-.1, .72, .066), (.1, .72, .066), (0, .64, .07)]):
        curl = .035 * (1 if x > 0 else -1 if x < 0 else .6)
        y = min(front(grow(torso, .02), x * .8, z + .03), -.2)
        lk.append(limb([(x * .8, -.2 + abs(x) * .3, 1.04), (x * 1.02, min(-.27 + abs(x) * .35, y - .03), (1.04 + z) / 2 + .02), (x * .86, y - .035, z + .05), (x * .86 + curl, y - .055, z)], [r * 1.1, r * 1.05, r * .7, r * .16]))
    parts.append(pivot(join("Beard", [body("beard", blend(.02, base, *lk), beard_m, .0145, 5200)]), (0, -.1, 1.06)))
    must = [limb([(s * .012, -.315, 1.1), (s * .1, -.355, 1.07), (s * .205, -.31, 1.06), (s * .285, -.235, 1.11), (s * .295, -.22, 1.165)], [.04, .052, .042, .024, .008], 26) for s, _ in LR]
    parts.append(pivot(join("Tache", [body("must", blend(.008, *must), mat("fur__tache", "#ffffff", .95), .011, 2300)]), (0, -.3, 1.09)))
    mouth = ball((0, -.31, 1.02), .062, (1.05, .62, .9))
    parts.append(pivot(join("Mouth", [body("m", mouth, mat("mouth", "#6d1f22", .4), .008, 900), body("t", meet(.008, grow(mouth, .003), ball((0, -.35, .985), .042, (1.1, 1, .8))), mat("tongue", "#dd7a74", .35), .006, 400),
                                      body("teeth", meet(.004, grow(mouth, .002), slab((0, -.35, 1.062), (.045, .06, .02), .006)), mat("eye_white", "#f8f3ea", .12), .006, 260)]), (0, -.31, 1.02)))
    for s, n in LR:
        parts.append(pivot(join("Eye" + n, eye((s * .1, -.238, 1.268), .069, (-s * .008, -.004), skin, "#4d7fa6", .64, .56, s * -.1)), (s * .1, -.23, 1.268)))
        brow = limb([(s * .03, -.29, 1.352), (s * .1, -.315, 1.388), (s * .185, -.272, 1.375), (s * .245, -.21, 1.33)], [.022, .03, .025, .006])
        parts.append(pivot(join("Brow" + n, [body("b", brow, mat("fur__tache", "#ffffff", .95), .01, 700)]), (s * .12, -.26, 1.385)))
    # Hat: heavy felt that slumps over and creases where it bends
    cone = limb([(0, .02, 1.45), (-.005, .03, 1.61), (.05, .06, 1.78), (.2, .08, 1.865), (.345, .07, 1.78), (.4, .05, 1.65)], [.262, .225, .165, .11, .072, .045], 30)
    lines = [((-.2, -.12, 1.66), (.12, -.17, 1.6), .016), ((-.14, -.1, 1.79), (.12, -.12, 1.69), .018), ((-.03, -.08, 1.9), (.17, -.07, 1.75), .018), ((.12, -.05, 1.95), (.22, -.03, 1.77), .014), ((.24, -.03, 1.92), (.29, -.01, 1.78), .012),
             ((-.21, -.1, 1.56), (.02, -.24, 1.53), .01), ((.05, -.21, 1.56), (.2, -.12, 1.58), .01), ((-.18, .16, 1.68), (.12, .22, 1.62), .015), ((-.1, .15, 1.8), (.14, .19, 1.7), .015)]
    hat = [body("cone", creases(meet(.01, cone, side((0, 0, 1.41), (0, 0, -1))), lines, .018), red, .0125, 7500), body("brim", ring((0, .02, 1.462), .25, .058, s=(1.04, 1), tall=.92), fur, .02, 2000), body("pom", ball((.408, .045, 1.58), .078), fur, .018, 700)]
    parts.append(pivot(join("Hat", hat), (0, 0, 1.45)))
    # Sack: rough cloth, tied with rope, patched more than once
    bag = blend(.1, ball((.03, .52, .6), .37, (1, .82, .92)), ball((0, .47, .86), .24, (1, .85, .9)))
    neck = blend(.03, ball((-.02, .43, 1.09), .1), ring((-.02, .43, 1.17), .085, .045, tall=.8))
    gather = []
    for i in range(15):
        a = i * math.tau / 15
        d = np.array([math.cos(a), math.sin(a), 0])
        gather.append((reach(blend(.06, bag, neck), (-.02, .43, 1.03), d), reach(bag, (.01, .48, .84 - .05 * (i % 3)), d), .02))
        gather.append((np.array([-.02, .43, 1.08]) + d * .1, np.array([-.02, .43, 1.22]) + d * .13, .016))
    for a, b in (((-.28, .74, .62), (-.05, .82, .5)), ((.12, .8, .75), (.32, .68, .6)), ((-.3, .45, .45), (-.2, .72, .36)), ((.38, .5, .7), (.36, .62, .48))):
        gather.append((a, b, .018))
    P = [(.05, .8, .45), (.27, .8, .45), (.27, .8, .66), (.05, .8, .66), (.05, .8, .45)]
    edge = [reach(bag, (.16, .3, .55), np.array([p[0] - .16, .5, p[2] - .55]) * (.86, 1, .86)) + (0, .012, 0) for a, b in zip(P, P[1:]) for p in np.linspace(a, b, 8)]
    sack = [body("bag", creases(blend(.06, bag, neck), gather, .02), mat("burlap__sack", "#a77a4a", .95), .0165, 7600),
            tube("tie", [(-.02 + .118 * math.cos(a), .43 + .118 * math.sin(a), 1.06 + .008 * math.sin(a * 2)) for a in np.linspace(0, math.tau, 13)], .02, mat("burlap__rope", "#e0c893", .9), res=3),
            tube("tie2", [(-.02 + .121 * math.cos(a), .43 + .121 * math.sin(a), 1.028) for a in np.linspace(0, math.tau, 13)], .018, mat("burlap__rope", "#e0c893", .9), res=3),
            body("patch", meet(.003, grow(bag, .009), slab((.16, .82, .555), (.115, .3, .11), .004, (0, .12, 0))), mat("plaid_green__patch", "#ffffff", .9), .009, 1300), dashes("ps", edge, [(0.1, 1, 0)] * len(edge), mat("felt__stitch", "#f0dfb8", .9), .03, .022, .009, .009)]
    parts.append(pivot(join("Sack", sack), (0, .3, .75)))
    finish("santa", rig, parts)


def boxers():
    """Exactly the shape of his behind, because it is made from it."""
    reset()
    torso = santa_coat()[0]
    legs = [limb([(s * .18, 0, .36), (s * .185, 0, .17)], [.2, .185]) for s, _ in LR]
    short = meet(.008, grow(blend(.05, meet(.05, torso, side((0, 0, .27), (0, 0, -1))), *legs), .052), between(2, .125, .41))
    rnd = random.Random(2)
    fold = []
    for i in range(18):
        a = i * math.tau / 18
        d = (math.sin(a), -math.cos(a), 0)
        fold.append((reach(short, (0, 0, .385), d), reach(short, (0, 0, .24 + rnd.uniform(-.05, .05)), d), .014))
    parts = [body("b", creases(short, fold, .016), mat("hearts__boxers", "#ffffff", .9), .013, 6500), strap("w", grow(torso, .055), (0, 0, .41), (0, 0, 1), .026, .012, mat("knit__band", "#b8303b", .9), 90, 3, .9, tuck=.03)]
    join("boxers", parts)
    export("boxers")


def kid():
    """One kid with three hairstyles. The game shows one, and tints pyjamas, hair and skin."""
    reset()
    pj, trim, cream = mat("stripe__pajama", "#ffffff", .9), mat("fur__trim", "#fbf3e2", .95), mat("canvas__collar", "#f7eedb", .9)
    skin, hair = mat("kid_skin", "#f2c1a0", .5), mat("hair__kid", "#6b3f22", .45)
    dark, pink = mat("eye_black", "#0d0a09", .05), mat("felt__pink", "#e58f86", .9)
    torso = blend(.09, ball((0, -.01, .36), .2, (1, .92, .9)), ball((0, 0, .26), .205, (1, .92, .5)), ball((0, 0, .53), .135, (1.05, .92, .85)))
    arms = {"Arm" + n: limb([(s * .08, 0, .54), (s * .2, 0, .545), (s * .31, -.02, .535)], [.078, .07, .066]) for s, n in LR}
    top = meet(.008, blend(.035, torso, *arms.values()), side((0, 0, .215), (0, 0, -1)))
    legs = {"Leg" + n: limb([(s * .095, 0, .27), (s * .1, 0, .1)], [.092, .08]) for s, n in LR}
    pel = ball((0, 0, .27), .165, (1, .88, .6))
    rig = Rig({"Body": (0, 0, .24), "ArmR": (-.14, 0, .54), "ArmL": (.14, 0, .54), "Hips": (0, 0, .24), "LegR": (-.1, 0, .26), "LegL": (.1, 0, .26)})
    folds, rnd = [], random.Random(5)
    for s, _ in LR:
        folds += [((s * .15, -.05, .47), (s * .06, -.17, .41), .009), ((s * .16, .04, .47), (s * .07, .16, .4), .008)] + [((s * (.2 + k * .045 - .02), -.06, .59), (s * (.2 + k * .045 + .02), -.055, .5), .008) for k in range(3)]
    for i in range(9):
        a = i * math.tau / 9 + .3
        d = (math.sin(a), -math.cos(a), 0)
        folds.append((reach(torso, (0, 0, .235), d), reach(torso, (0, 0, rnd.uniform(.31, .38)), d), .009))
    suit = [rig.skin(body("top", creases(top, folds, .011), pj, .0095, 9000), {"Body": torso, **arms}, .02),
            rig.skin(body("legs", creases(blend(.02, pel, *legs.values()), [((s * .1 - .07, -.06, .13 + k * .035), (s * .1 + .07, -.06, .14 + k * .03), .007) for s, _ in LR for k in range(3)], .01), pj, .01, 4200), {"Hips": pel, **legs}, .014),
            rig.skin(strap("hem", torso, (0, 0, .226), (0, 0, 1), .013, .006, cream, 60, 2, .4), "Body"), rig.skin(body("neck", ball((0, 0, .63), .085, (1, 1, 1.3)), skin, .012, 600, blush=lambda P: 0 * P[:, 0]), "Body")]
    chest = blend(.05, torso, ball((0, 0, .6), .11))
    for s, _ in LR:  # a proper pyjama collar, with corners
        flap = meet(.002, grow(chest, .012), slab((s * .068, -.12, .578), (.056, .14, .04), .003, (0, s * .55, 0)), side((s * .012, 0, .56), (-s, 0, -.25)))
        suit.append(rig.skin(body("lapel", flap, cream, .006, 1500), "Body"))
    x = front(torso, 0, .4)
    suit.append(rig.skin(strip("placket", [(.0, front(torso, 0, z) - .004, z) for z in (.55, .47, .39, .31, .235)], (1, 0, 0), .042, .006, cream, 12), "Body"))
    for z in (.29, .37, .45, .525):
        suit.append(rig.skin(lathe("btn", [(0, .004), (.007, .004), (.011, .009), (.016, .008), (.018, .002), (.016, -.004), (0, -.004)], mat("btn", "#d9a441", .3), (0, front(torso, 0, z) - .01, z), (Q, 0, 0), segs=16), "Body"))
    for s, n in LR:
        w, d = np.array([s * .31, -.02, .535]), np.array([s * .068, -.012, -.004])
        suit.append(rig.skin(strap("cuff", arms["Arm" + n], w - d * .12, d, .018, .008, cream, 32, 2, .2), "Arm" + n))
        c = w + d * 1.0
        hand = blend(.012, ball(c, .054, (.9, 1, 1.1), aim(d)), ball(c + d * .4, .045), limb([c + (-s * .012, -.035, .008), c + (s * .002, -.07, .014)], [.022, .019]))
        suit.append(rig.skin(body("hand", hand, skin, .0075, 1400, blush=glow((c + d * .8, .05, .4))), "Arm" + n))
        foot = blend(.03, ball((s * .105, -.045, .05), .078, (.95, 1.45, .66)), ball((s * .1, .0, .09), .075, (1, 1, .6)))
        ears = [limb([(s * .105 + q * .033, -.09, .1), (s * .105 + q * .042, -.075, .165), (s * .105 + q * .05, -.03, .205)], [.013, .018, .011]) for q in (-1, 1)]
        suit.append(rig.skin(body("bunny", meet(.01, blend(.008, foot, *ears), side((0, 0, .02), (0, 0, -1))), trim, .0115, 1500), "Leg" + n))
        suit.append(rig.skin(body("sl", meet(.003, grow(foot, .006), side((0, 0, .02), (0, 0, 1)), side((0, 0, .001), (0, 0, -1))), mat("felt__sole", "#c9a98a", .95), .009, 500), "Leg" + n))
        suit.append(rig.skin(orb("bn", .015, pink, (s * .105, front(foot, s * .105, .07) - .022, .07), (1.2, .8, .8), u=10, v=7), "Leg" + n))
        for q in (-1, 1):
            x = s * .105 + q * .036
            suit.append(rig.skin(orb("be", .0115, dark, (x, front(foot, x, .087) - .018, .09), u=10, v=7), "Leg" + n))
            suit.append(rig.skin(body("ie", limb([(s * .105 + q * .034, -.106, .12), (s * .105 + q * .041, -.098, .165), (s * .105 + q * .047, -.06, .195)], [.006, .011, .006]), pink, .006, 200), "Leg" + n))
    rig.wear("Suit", suit)
    # Head
    skull = blend(.09, ball((0, 0, .92), .3, (1.03, .95, .93)), ball((-.14, -.15, .82), .135), ball((.14, -.15, .82), .135))
    ears = [cut(.01, ball((s * .305, .02, .87), .07, (.5, .85, 1.05)), ball((s * .35, -.02, .875), .038, (.7, 1, 1.2))) for s, _ in LR]
    nub = ball((0, front(skull, 0, .862) - .004, .862), .034, (1.1, .9, .92))
    face = blend(.012, blend(.02, skull, *ears), nub)
    rosy = glow(((-.19, -.24, .81), .07, .62), ((.19, -.24, .81), .07, .62), ((0, -.33, .86), .042, .5), ((-.33, .02, .87), .06, .5), ((.33, .02, .87), .06, .5))
    head = [body("face", face, skin, .0105, 8000, blush=rosy)]
    for s, _ in LR:
        for q in range(4):
            fx, fz = s * (.1 + .034 * q), .872 - .017 * (q % 2) - .008 * q
            head.append(body("freckle", meet(.002, grow(skull, .0022), ball((fx, front(skull, fx, fz), fz), .0065 + .0015 * (q % 2))), mat("freckle", "#b9744f", .6), .003, 80))
        head.append(body("brow", limb([(s * .06, front(skull, s * .06, 1.045) - .004, 1.045), (s * .115, front(skull, s * .115, 1.062) - .004, 1.062), (s * .17, front(skull, s * .17, 1.04) - .002, 1.04)], [.008, .013, .005]), hair, .005, 420))
    parts = [pivot(join("Head", head), (0, 0, .64))]
    for s, n in LR:
        cx = s * .115
        y = front(skull, cx, .935)
        parts.append(pivot(join("Eye" + n, eye((cx, y + .022, .935), .064, (-s * .008, -.006), skin, "#7b5130", .74, .66, s * -.05, .94)), (cx, y, .935)))
        e = ball((cx, y + .024, .932), .06, (.92, .58, 1.0))
        lid = [(cx + q * .056, front(blend(.01, skull, e), cx + q * .056, z) - .003, z) for q, z in ((-1, .935), (-.45, .908), (.45, .908), (1, .935))]
        lash = [limb([lid[i], (lid[i][0] + dx, lid[i][1] - .014, lid[i][2] - .022)], [.0055, .002], 6) for i, dx in ((0, -.014 if s < 0 else -.008), (1, -.004), (2, .004), (3, .008 if s < 0 else .014))]
        parts.append(join("Shut" + n, [body("lid", e, skin, .009, 700, blush=lambda P: 0 * P[:, 0] + .2), body("s", blend(.003, limb(lid, [.005, .0075, .0075, .005]), *lash), hair, .004, 900)]))
    my = front(skull, 0, .77)
    # A grin laid on the skin, so the cheeks cannot swallow its lower lip
    grin = cut(.004, ball((0, -.25, .803), .072, (1.12, 4, .95)), ball((0, -.25, .874), .08, (1.6, 5, .92)))
    smile = cut(.003, meet(.003, grow(skull, .006), grin), grow(skull, -.03))
    parts.append(pivot(join("Mouth", [body("m", smile, mat("mouth", "#76262a", .35), .006, 800), body("t", meet(.004, grow(smile, .003), ball((0, my - .02, .738), .036, (1.15, 2, .7))), mat("tongue", "#dd7a74", .35), .005, 300),
                                      *[body("tooth", meet(.002, grow(smile, .004), slab((x, my - .02, .792), (.013, .08, .013), .003)), mat("eye_white", "#f8f3ea", .12), .0032, 160) for x in (-.012, .017)]]), (0, my, .785)))
    # Hair in locks, over a close cap
    c = np.array([0, .01, .93])
    opening = ball((0, -.36, .84), .275, (1, 1, .84))
    cap = cut(.02, grow(ball((0, .012, .935), .3, (1.05, .98, .94)), .02), opening)
    cap = cut(.02, cap, slab((0, -.2, .62), (.5, .33, .16), .05))
    whole = grow(ball((0, .012, .935), .3, (1.05, .98, .94)), .02)
    on = lambda d, lift=0.0: reach(whole, c, d, .6) + unit(d) * lift
    paths, bunch = [], []
    for s, _ in LR:
        tie = unit((s * .95, .1, .36))
        for i in range(17):
            a = -1.02 + i * .185
            d0 = unit((s * .05, math.sin(a), math.cos(a)))
            w = [unit(d0 * (1 - t) + tie * t + np.array([0, 0, .0])) for t in (0, .28, .55, .8, 1)]
            paths.append(([on(q, l) for q, l in zip(w, (.004, .02, .026, .02, .006 + .006 * (i % 3)))], [.03, .05, .054, .044, .02]))
        for x, z, x2, z2 in ((.28, .66, .8, .16), (.2, .6, .66, .34), (.14, .58, .5, .42), (.08, .57, .3, .48)):  # fringe, swept to the side
            paths.append(([on((s * .05, -.45, .9), .01), on((s * x * .7, -.62, .8), .034), on((s * x2 * .72, -.75, (z + z2) / 2 + .1), .036), on((s * x2, -.86, z2), .02)], [.03, .058, .05, .006]))
        T = on(tie, .01)
        rnd = random.Random(9 + s)
        for k in range(16):  # bunches
            j = lambda q: rnd.uniform(-q, q)
            a = k * math.tau / 16
            o = np.array([0, math.cos(a), math.sin(a) * .7]) * .055
            bunch.append(([T, T + (s * .07, o[1] * .8, .03 + o[2]), T + (s * (.13 + j(.01)), o[1] * 1.25, -.07 + o[2]), T + (s * (.135 + j(.02)), o[1] * 1.1, -.2 + o[2] * .6), T + (s * (.1 + j(.04)), o[1] * .5 + j(.02), -.33 + j(.03))], [.022, .046, .054, .044, .004]))
    under = lambda: body("cap", cap, hair, .0115, 3200)
    red = mat("ribbon__red", "#b3242f", .42)
    ha = [under()] + locks("lk", paths, hair, c) + locks("bn", bunch, hair, c, flat=.5) + [q for s, _ in LR for q in bow(tuple(on((s * .95, .1, .36), .012) + (s * .012, -.05, .035)), red, .52, False, (s * .5, -1, 0))]
    parts.append(pivot(join("HairA", ha), (0, 0, .64)))
    rnd, spikes = random.Random(21), []
    for i in range(230):  # slept on it
        z = 1 - 1.62 * (i + .5) / 230
        t = i * 2.39996
        d = np.array([math.sqrt(1 - z * z) * math.cos(t), math.sqrt(1 - z * z) * math.sin(t), z])
        root = c + d * .3
        if opening(root[None])[0] < .02 or (d[1] < -.2 and d[2] < .3) or d[2] < -.42:
            continue
        clump = np.array([math.sin(d[0] * 9 + 1) * .5 - .1, math.cos(d[1] * 8) * .4 - .1, .3 + .5 * max(0, d[2]) + .3 * math.sin(d[0] * 7 + d[1] * 5)])
        way = unit(d + clump + np.array([rnd.uniform(-.2, .2), rnd.uniform(-.2, .2), 0]))
        L = rnd.uniform(.12, .2) * (1 if d[2] > .1 else .6)
        spikes.append(([on(d, -.012), on(d, .014) + way * L * .3, on(d, .02) + way * L * .7 + (0, 0, .006), on(d, .012) + way * L + (rnd.uniform(-.02, .02), 0, .014)], [.026, .034, .024, .002]))
    for i in range(17):
        x = -.68 + i * .085 + rnd.uniform(-.02, .02)
        spikes.append(([on((x * .7, -.45, .85), .0), on((x * .8, -.62, .74), .026), on((x, -.8, .56), .032), on((x * 1.1 + .1, -.88, .44 - abs(x) * .22 + rnd.uniform(-.04, .06)), .026)], [.026, .036, .028, .002]))
    parts.append(pivot(join("HairB", [under()] + locks("sp", spikes, hair, c, sides=5, n=6, flat=.55)), (0, 0, .64)))
    parts.append(pivot(join("HairC", [body("c", cut(.03, grow(cap, .022), grow(opening, .012)), mat("fur__curls", "#2b2024", .95), .017, 2600)]), (0, 0, .64)))
    finish("kid", rig, parts)


if __name__ == "__main__":
    for g in sys.argv[sys.argv.index("--") + 1:]:
        {"santa": santa, "boxers": boxers, "kid": kid}[g]()
