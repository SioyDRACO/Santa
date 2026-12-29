"""Tools for a world of painted wooden toys: shapes turned on a lathe, sawn from board or carved, rounded at every edge.

Z-up, facing -Y; the exporter makes that Godot's Y-up, +Z front. Everything goes to assets/toys.
Material names say what a thing is made of: "paint__red", "bare__oak", "cloth__rug" (see scripts/doll/toy.gd).
Each point also carries, in its colour: r how open it is to the light, g how worn the edge is, b a little tone of its own.
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl import ROOT, mat, reset, smooth, srgb, unit  # noqa: E402

TOYS = os.path.join(ROOT, "assets", "toys")
os.makedirs(TOYS, exist_ok=True)
TAU = math.tau
rnd = random.Random(11)

# One palette for everything. Red belongs to Santa, and to nothing else that is big.
C = dict(
    red="#c22a25", cream="#f3e7cf", white="#f7f1e4", black="#2a2426", skin="#ecb48c", blush="#de7f63", nose="#d8694f", mitt="#2c6b57", brass="#cf9c45",
    oak="#c98f56", pine="#e2b57d", walnut="#7d5236", birch="#ecd0a2", teal="#2f6f74", sky="#86b9d8", mint="#8cc29a", mustard="#dca13a", rust="#b9592f", plum="#7a4a66", slate="#4d6478",
    leaf="#2f6b45", leaf2="#4b8a57", ink="#33292b", tongue="#d86a62", mouth="#4a1519", snow="#f4f6fa", rose="#d98b8f", sand="#d9c19a", olive="#7f8a4c", navy="#2b3d5c",
)


def paint(c, name=None, rough=.42):
    return mat("paint__" + (name or c), C.get(c, c), rough)


def bare(c="oak", name=None, rough=.62):
    return mat("bare__" + (name or c), C.get(c, c), rough)


def face(c, name):
    """The faces are bare wood with a little wax on them."""
    return mat("face__" + name, C.get(c, c), .5)


def cloth(c, name=None):
    return mat("cloth__" + (name or c), C.get(c, c), .95)


def metal(c="brass", name=None, rough=.32):
    return mat("metal__" + (name or c), C.get(c, c), rough, 1.0)


def glow(c, power=2.0, name=None):
    return mat("glow__" + (name or c), C.get(c, c), .5, 0, power)


# ---------------------------------------------------------------- making meshes
def mesh(name, V, F, m, loc=(0, 0, 0), rot=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(float(q) for q in v) for v in V], [], [tuple(f) for f in F])
    me.validate()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location, o.rotation_euler = loc, rot
    if m:
        for q in (m if isinstance(m, (list, tuple)) else [m]):
            me.materials.append(q)
    return o


def solve(o):
    """Applies modifiers and makes every face look outwards."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me
    return o


def outward(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def soften(o, r, segs=3, angle=30):
    """Rounds off every edge, as sandpaper would."""
    if r:
        m = o.modifiers.new("b", "BEVEL")
        m.width, m.segments, m.limit_method, m.angle_limit = r, segs, "ANGLE", math.radians(angle)
        m.use_clamp_overlap = True
        solve(o)
    return o


def rounded(pts, r=.012, n=4):
    """A line with its corners rounded off. A point can bring its own radius as a third number."""
    out = []
    for i, p in enumerate(pts):
        q = np.array(p[:2], float)
        R = p[2] if len(p) > 2 else r
        if i in (0, len(pts) - 1) or R <= 0:
            out.append(tuple(q))
            continue
        a, b = np.array(pts[i - 1][:2], float) - q, np.array(pts[i + 1][:2], float) - q
        la, lb = np.linalg.norm(a), np.linalg.norm(b)
        ang = math.acos(max(-1, min(1, float(a @ b) / (la * lb))))
        if ang > 3.0:
            out.append(tuple(q))
            continue
        d = min(R / math.tan(ang / 2), la * .49, lb * .49)
        s, e = q + a / la * d, q + b / lb * d
        for k in range(n + 1):
            t = k / n
            out.append(tuple((1 - t) ** 2 * s + 2 * t * (1 - t) * q + t * t * e))
    return out


def curvy(pts, n=28):
    """A smooth line through a few points."""
    return [tuple(p) for p in smooth([(a, b, 0) for a, b in pts], n)] and [(max(0.0, float(p[0])), float(p[1])) for p in smooth([(a, b, 0) for a, b in pts], n)]


def turned(name, prof, m, bands=(), segs=52, loc=(0, 0, 0), rot=(0, 0, 0), wobble=None):
    """Turned on a lathe: (radius, height) from the bottom up. bands are painted rings: (from, to, material)."""
    P = [(max(0.0, r), z) for r, z in prof]
    cuts = sorted({z for b in bands for z in b[:2]})
    Q = [P[0]]
    for (r0, z0), (r1, z1) in zip(P, P[1:]):
        for z in cuts if z1 >= z0 else cuts[::-1]:
            if min(z0, z1) + 1e-5 < z < max(z0, z1) - 1e-5:
                t = (z - z0) / (z1 - z0)
                Q.append((r0 + (r1 - r0) * t, z))
        Q.append((r1, z1))
    V, rings = [], []
    for r, z in Q:
        if r < 1e-4:
            rings.append([len(V)])
            V.append((0, 0, z))
        else:
            rings.append(list(range(len(V), len(V) + segs)))
            for i in range(segs):
                a = i / segs * TAU
                k = r * (1 + (wobble(a, z) if wobble else 0))
                V.append((k * math.sin(a), -k * math.cos(a), z))
    mats = [m] + [b[2] for b in bands if b[2] is not m]
    F, ids = [], []
    for (a, b), (r0, z0), (r1, z1) in zip(zip(rings, rings[1:]), Q, Q[1:]):
        mid = (z0 + z1) / 2
        use = next((mats.index(q) for x, y, q in bands if x <= mid <= y), 0)
        for i in range(segs):
            j = (i + 1) % segs
            if len(a) == 1 and len(b) == 1:
                continue
            F.append((a[0], b[j], b[i]) if len(a) == 1 else (a[i], a[j], b[0]) if len(b) == 1 else (a[i], a[j], b[j], b[i]))
            ids.append(use)
    o = mesh(name, V, F, mats, loc, rot)
    o.data.polygons.foreach_set("material_index", ids)
    return outward(o)


def hoop(name, R, r, m, tall=1.0, lumps=0, deep=.07, segs=60, sides=14, loc=(0, 0, 0), rot=(0, 0, 0), squash=(1, 1)):
    """A ring. lumps carve it into soft tufts, like fur on a carved Santa."""
    V = []
    for i in range(segs):
        a = i / segs * TAU
        k = 1 + (deep * abs(math.cos(a * lumps / 2)) - deep * .6 if lumps else 0)
        for j in range(sides):
            b = j / sides * TAU
            q = R + r * k * math.cos(b)
            V.append((q * math.sin(a) * squash[0], -q * math.cos(a) * squash[1], r * k * tall * math.sin(b)))
    F = [(i * sides + j, (i + 1) % segs * sides + j, (i + 1) % segs * sides + (j + 1) % sides, i * sides + (j + 1) % sides) for i in range(segs) for j in range(sides)]
    return outward(mesh(name, V, F, m, loc, rot))


def rod(name, pts, radii, m, flat=1.0, sides=18, n=None, up=(0, 0, 1), loc=(0, 0, 0), rot=(0, 0, 0), grooves=0, deep=.12, blunt=False):
    """Anything long and round: arms, tails, moustaches. flat squashes it across `up`. grooves are carved along it."""
    n = n or max(8, len(pts) * 6)
    P = np.array(smooth(pts, n))
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    R = np.interp(run / run[-1], np.linspace(0, 1, len(radii)), radii) if len(radii) != n else np.array(radii)
    if len(radii) > 2:  # a smooth swell instead of a kink at each point
        R = np.array([p[1] for p in smooth([(i, q, 0) for i, q in enumerate(radii)], n)])
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    u = np.array(up, float)
    rows = []
    frames = []
    for i in range(n):
        u = u - T[i] * (u @ T[i])
        u = unit(u) if np.linalg.norm(u) > 1e-6 else unit(np.cross(T[i], (1, .3, .2)))
        frames.append((np.cross(T[i], u), u.copy()))
    ang = np.arange(sides) / sides * TAU

    def ring(c, r, f):
        k = r * (1 - deep * (.5 + .5 * np.cos(ang * grooves)) ** 3) if grooves else np.full(sides, r)
        return [c + f[0] * math.cos(a) * q + f[1] * math.sin(a) * q * flat for a, q in zip(ang, k)]
    caps = [0.0] if blunt else [math.sin(q) for q in np.linspace(math.pi / 2, 0, 6)[1:-1]]
    if not blunt:
        rows += [ring(P[0] - T[0] * R[0] * s * min(1, flat + .3), R[0] * math.sqrt(1 - s * s), frames[0]) for s in caps]
    rows += [ring(P[i], R[i], frames[i]) for i in range(n)]
    if not blunt:
        rows += [ring(P[-1] + T[-1] * R[-1] * s * min(1, flat + .3), R[-1] * math.sqrt(1 - s * s), frames[-1]) for s in caps[::-1]]
    V = [v for r in rows for v in r]
    k = len(rows)
    F = [(i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j) for i in range(k - 1) for j in range(sides)]
    V += [P[0] - T[0] * (0 if blunt else R[0] * min(1, flat + .3)), P[-1] + T[-1] * (0 if blunt else R[-1] * min(1, flat + .3))]
    F += [(j, len(V) - 2, (j + 1) % sides) for j in range(sides)] + [((k - 1) * sides + j, (k - 1) * sides + (j + 1) % sides, len(V) - 1) for j in range(sides)]
    return outward(mesh(name, V, F, m, loc, rot))


def ball(name, r, m, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), u=36, v=22):
    prof = [(r * math.sin(i / v * math.pi), -r * math.cos(i / v * math.pi)) for i in range(v + 1)]
    o = turned(name, prof, m, segs=u, loc=loc, rot=rot)
    for q in o.data.vertices:
        q.co = Vector((q.co.x * scale[0], q.co.y * scale[1], q.co.z * scale[2]))
    return o


def block(name, size, m, r=.02, loc=(0, 0, 0), rot=(0, 0, 0), top=(1, 1), segs=3, shear=(0, 0)):
    """Sawn from a plank. top narrows it upwards; loc is the middle of its underside."""
    w, d, h = size
    V = []
    for z in (0, 1):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            t = top if z else (1, 1)
            V.append((x * w / 2 * t[0] + shear[0] * z, y * d / 2 * t[1] + shear[1] * z, h * z))
    F = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return soften(mesh(name, V, F, m, loc, rot), min(r, w * .45, d * .45, h * .45), segs)


def saw(name, line, thick, m, r=.012, loc=(0, 0, 0), rot=(0, 0, 0), segs=3, holes=()):
    """Sawn out of a board along a line of (x, z) points, facing the viewer."""
    bm = bmesh.new()
    loops = []
    for q in (line, *holes):
        vs = [bm.verts.new((x, -thick / 2, z)) for x, z in q]
        loops += [bm.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
    if holes:
        bmesh.ops.triangle_fill(bm, edges=loops, use_beauty=True)
    else:
        bm.faces.new(bm.verts[:])
    back = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    for v in back["geom"]:
        if isinstance(v, bmesh.types.BMVert):
            v.co.y += thick
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if holes:
        bmesh.ops.dissolve_limit(bm, angle_limit=.01, verts=bm.verts, edges=bm.edges)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(m)
    o.location, o.rotation_euler = loc, rot
    return soften(o, r, segs, 40)


# ---------------------------------------------------------------- things that lie on a curved surface
def on_ball(R, az=0.0, el=0.0, c=(0, 0, 0), scale=(1, 1, 1), roll=0.0):
    """Puts (across, up, out) on a ball. az turns to the viewer's right, el goes up, both in degrees."""
    a0, e0, ro = math.radians(az), math.radians(el), math.radians(roll)

    def f(u, v, d):
        u, v = u * math.cos(ro) - v * math.sin(ro), u * math.sin(ro) + v * math.cos(ro)
        n = np.array([math.sin(a0) * math.cos(e0), -math.cos(a0) * math.cos(e0), math.sin(e0)])
        x = np.array([math.cos(a0), math.sin(a0), 0.0])
        y = np.cross(n, x) * -1
        y = y if y[2] >= 0 else -y
        t = math.hypot(u, v) / R
        w = (x * u + y * v) / max(1e-9, math.hypot(u, v))
        p = (n * math.cos(t) + w * math.sin(t)) * (R + d)
        return (c[0] + p[0] * scale[0], c[1] + p[1] * scale[1], c[2] + p[2] * scale[2])
    return f


def on_lathe(prof, z0, az=0.0, c=(0, 0, 0)):
    """Puts (across, up, out) on something that was turned."""
    Z, R = zip(*sorted((z, r) for r, z in prof))
    a0 = math.radians(az)

    def f(u, v, d):
        z = z0 + v
        r = float(np.interp(z, Z, R)) + d
        a = a0 + u / max(.05, float(np.interp(z0, Z, R)))
        return (c[0] + r * math.sin(a), c[1] - r * math.cos(a), c[2] + z)
    return f


def flat(at=(0, 0, 0)):
    return lambda u, v, d: (at[0] + u, at[1] - d, at[2] + v)


def pad(name, a, b, m, at, n=2.0, thick=.01, edge=.6, rings=9, spokes=44, hole=0.0, shape=None):
    """A rounded piece lying on a surface: a cheek, a button, a patch. n=2 is an oval, 6 a rounded square."""
    V, F = [], []
    levels = list(np.linspace(hole, 1, rings)) + [1.0]
    for k, q in enumerate(levels):
        out = k == len(levels) - 1
        lift = -thick * .35 if out else thick * min(1.0, max(0.0, (1 - q) / edge)) ** .5 * (min(1.0, (q - hole) / edge / .8 + .001) ** .5 if hole else 1)
        for i in range(spokes):
            t = i / spokes * TAU
            c, s = math.cos(t), math.sin(t)
            g = shape(t) if shape else 1.0
            V.append(at(a * q * g * math.copysign(abs(c) ** (2 / n), c), b * q * g * math.copysign(abs(s) ** (2 / n), s), lift))
    for k in range(len(levels) - 1):
        for i in range(spokes):
            j = (i + 1) % spokes
            F.append((k * spokes + i, k * spokes + j, (k + 1) * spokes + j, (k + 1) * spokes + i))
    if not hole:
        V.append(at(0, 0, thick))
        F = F[spokes:] + [(len(V) - 1, spokes + (i + 1) % spokes, spokes + i) for i in range(spokes)]
    o = mesh(name, V, F, m)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    return face_out(o)


def face_out(o, c=None):
    """Turns a thin piece the right way round: away from c, or from the middle of the world's axis."""
    me = o.data
    N = np.empty(len(me.polygons) * 3)
    me.polygons.foreach_get("normal", N)
    P = np.empty(len(me.polygons) * 3)
    me.polygons.foreach_get("center", P)
    N, P = N.reshape(-1, 3), P.reshape(-1, 3)
    away = P - (np.array(c) if c is not None else np.array([0, 0, 0]))
    if c is None:
        away = np.tile([0, -1.0, .15], (len(P), 1)) + away * [2, 1, .2]
    if (N * away).sum() < 0:
        me.flip_normals()
    return o


def line_on(name, pts, r, m, at, d=0.0, n=None, taper=True):
    """A painted line, slightly raised: a mouth, a closed eye. pts are (across, up) on the surface."""
    P = smooth([(a, b, 0) for a, b in pts], n or 14)
    k = len(P)
    rad = [r * (.45 + .55 * math.sin(math.pi * i / (k - 1)) if taper else 1.0) for i in range(k)]
    Q = [at(p[0], p[1], d) for p in P]
    return rod(name, Q, rad, m, sides=8, n=k)


def shell(name, f, m, nu=60, nv=30, thick=.03, u=(0, 1), v=(0, 1), closed=False):
    """A carved sheet: f(u, v) gives each point. thick gives it a back and an edge."""
    U = np.linspace(u[0], u[1], nu, endpoint=not closed)
    W = np.linspace(v[0], v[1], nv)
    V = [f(a, b) for b in W for a in U]
    F = [(i * nu + j, i * nu + (j + 1) % nu, (i + 1) * nu + (j + 1) % nu, (i + 1) * nu + j) for i in range(nv - 1) for j in range(nu if closed else nu - 1)]
    o = mesh(name, V, F, m)
    face_out(o, (0, 0, 0))
    if thick:
        q = o.modifiers.new("s", "SOLIDIFY")
        q.thickness, q.offset, q.use_rim = thick, -1, True
        solve(o)
    return o


# ---------------------------------------------------------------- putting it together
def join(name, parts, pivot=None):
    """Glues pieces into one part that moves together, turning about pivot."""
    parts = [p for q in parts for p in (q if isinstance(q, (list, tuple)) else [q])]
    for p in parts:
        lay(p)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.update()
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(parts) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    if pivot is not None:
        p = Vector(pivot)
        for v in o.data.vertices:
            v.co -= p
        o.location = p
    return o


def lay(o):
    """Grain along the longest side, and never the same piece of wood twice."""
    me = o.data
    if "UVMap" in me.uv_layers and me.uv_layers["UVMap"].data and "laid" in o:
        return o
    n = len(me.loops)
    V = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", V)
    V = V.reshape(-1, 3)
    vi = np.empty(n, int)
    me.loops.foreach_get("vertex_index", vi)
    P = V[vi]
    total = np.empty(len(me.polygons), int)
    me.polygons.foreach_get("loop_total", total)
    N = np.empty(len(me.polygons) * 3)
    me.polygons.foreach_get("normal", N)
    dom = np.abs(N.reshape(-1, 3)).argmax(1)[np.repeat(np.arange(len(total)), total)]
    size = np.ptp(V, axis=0)
    order = list(np.argsort(-size))
    if size[order[0]] < size[2] * 1.35:  # nothing is clearly the long side: the grain stands up
        order = [2, 0, 1]
    uv = np.zeros((n, 2))
    for axis in range(3):
        a, b = [q for q in order if q != axis]
        uv = np.where((dom == axis)[:, None], P[:, [a, b]], uv)
    uv = uv + [rnd.random() * 3, rnd.random() * 3]
    layer = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", uv.ravel())
    ink = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    big = sorted(size)[1]  # nobody wears down a button
    ink.data.foreach_set("color", np.tile([1.0, min(1.0, (big / .16) ** 2), rnd.random(), 1.0], len(me.vertices)))
    o["laid"] = 1
    return o


def under(child, parent):
    """child moves with parent."""
    bpy.context.view_layer.update()
    child.parent = parent
    child.matrix_parent_inverse = Matrix.Identity(4)
    child.location = Vector(child.location) - Vector(parent.matrix_world.translation)
    bpy.context.view_layer.update()
    return child


def _hemisphere(n):
    out = []
    for i in range(n):  # evenly spread, and more of them straight up
        r = math.sqrt((i + .5) / n)
        a = i * 2.399963
        out.append((r * math.cos(a), r * math.sin(a), math.sqrt(max(0.0, 1 - r * r))))
    return out


def spread(o, longest=.42):
    """Splits long edges, so that shade in a corner does not run across a whole board."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for _ in range(6):
        far = [e for e in bm.edges if e.calc_length() > longest]
        if not far:
            break
        bmesh.ops.subdivide_edges(bm, edges=far, cuts=1, use_grid_fill=True)
    bm.to_mesh(o.data)
    bm.free()


def bake(rays=36, reach=.42, ground=True, worn=(15, 42), near=None):
    """Works out where light has trouble getting in, and which edges hands have rubbed.
    near says which other parts shade each part; without it, everything shades everything."""
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    for o in objs:
        lay(o)
        spread(o)
    trees = {}

    def shade(names):
        if names in trees:
            return trees[names]
        V, F = [], []
        for o in objs:
            if o.name in names:
                k, M = len(V), o.matrix_world
                V += [M @ v.co for v in o.data.vertices]
                F += [[i + k for i in p.vertices] for p in o.data.polygons]
        if ground:
            k, s = len(V), 30
            V += [Vector((x, y, -.002)) for x, y in ((-s, -s), (s, -s), (s, s), (-s, s))]
            F.append([k, k + 1, k + 2, k + 3])
        trees[names] = BVHTree.FromPolygons(V, F, epsilon=0.0)
        return trees[names]
    H = _hemisphere(rays)
    every = frozenset(o.name for o in objs)
    for o in objs:
        tree = shade(every if near is None else frozenset([o.name, *near.get(o.name, ())]))
        me, M = o.data, o.matrix_world
        R = M.to_3x3()
        n = len(me.vertices)
        area = np.zeros(n * 3).reshape(-1, 3)
        share = np.zeros(n)
        for p in me.polygons:  # big flat faces decide how their edges are lit, so flat stays flat
            q = np.array(p.normal) * p.area
            for i in p.vertices:
                area[i] += q
                share[i] += p.area / len(p.vertices)
        ln = np.linalg.norm(area, axis=1, keepdims=True)
        normal = np.where(ln > 1e-12, area / np.maximum(ln, 1e-12), [0, 0, 1])
        open_ = np.ones(n)
        for i, v in enumerate(me.vertices):
            nn = (R @ Vector(normal[i])).normalized()
            at = M @ v.co + nn * .004
            t = nn.orthogonal().normalized()
            b = nn.cross(t)
            lost = 0.0
            for x, y, z in H:
                hit = tree.ray_cast(at, t * x + b * y + nn * z, reach)
                if hit[0] is not None:
                    lost += 1 - (hit[3] / reach) ** 1.5
            open_[i] = 1 - lost / rays
        bm = bmesh.new()
        bm.from_mesh(me)
        bend = np.zeros(n)
        for e in bm.edges:  # how sharply the surface turns at each point
            if len(e.link_faces) == 2:
                a = e.calc_face_angle_signed(0)
                if a > .04:
                    for w in e.verts:
                        bend[w.index] += a * e.calc_length()
        bm.free()
        ink = me.color_attributes["Col"]
        c = np.empty(n * 4)
        ink.data.foreach_get("color", c)
        c = c.reshape(-1, 4)
        rub = np.clip((bend / np.maximum(4 * share, 1e-9) - worn[0]) / (worn[1] - worn[0]), 0, 1)
        c[:, 0], c[:, 1] = open_, rub * c[:, 1]
        ink.data.foreach_set("color", c.ravel())
        me.color_attributes.active_color = ink
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.normals_split_custom_set_from_vertices([tuple(q) for q in normal])


def export(name, **kw):
    bake(**kw)
    path = os.path.join(TOYS, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=False, export_yup=True, export_animations=False,
                              export_vertex_color="ACTIVE", export_extras=False)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print(f"EXPORTED {name} tris={tris}")


def whole(name, parts, **kw):
    join(name, parts)
    export(name, **kw)


def run(table):
    """blender -b -P thisfile.py -- [names]"""
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name, fn in table.items():
        if not want or name in want:
            reset()
            fn()


# ---------------------------------------------------------------- pieces that furniture is made of
def cushion(name, size, m, loc=(0, 0, 0), rot=(0, 0, 0), n=5.0, puff=.0, piping=None, buttons=(), k=9):
    """Stuffed and sewn. loc is its middle. puff makes the top belly out."""
    w, d, h = (q / 2 for q in size)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=k, use_grid_fill=True)
    for v in bm.verts:
        q = np.array([math.sin(c * math.pi / 2) for c in v.co])
        q /= max(1e-6, (np.abs(q) ** n).sum() ** (1 / n))
        q[2] *= 1 + puff * (1 - q[0] ** 2) * (1 - q[1] ** 2)
        for a, b in buttons:
            q[1] += .55 * math.exp(-((q[0] - a) ** 2 * (w / h) ** 2 + (q[2] - b) ** 2) * 22) * (1 if q[1] < 0 else 0)
        v.co = (q[0] * w, q[1] * d, q[2] * h)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(m)
    o.location, o.rotation_euler = loc, rot
    if not piping:
        return o
    edge = []
    for i in range(45):
        t = i / 44 * TAU
        c, s = math.sin(t), math.cos(t)
        g = (abs(c) ** n + abs(s) ** n) ** (-1 / n)
        edge.append((c * g * w * 1.0, s * g * d * 1.0, 0))
    p = rod("pipe", edge, [.011, .011], piping, n=90, sides=6, blunt=True)
    p.location, p.rotation_euler = loc, rot
    return [o, p]


def leg(at, h, r=.045, m=None, lean=(0, 0)):
    """A little turned foot."""
    m = m or bare("walnut")
    return turned("leg", rounded([(0, 0), (r * .62, 0), (r * .55, h * .1), (r * .8, h * .45), (r * 1.15, h * .72), (r * .8, h * .8), (r * 1.1, h * .86), (r * 1.1, h), (0, h)], .008), m, segs=20, loc=at, rot=(lean[0], lean[1], 0))


def move(parts, loc=(0, 0, 0), turn=0.0, scale=1.0, tip=(0, 0)):
    """Picks up a finished piece and puts it somewhere else."""
    parts = [p for q in parts for p in (q if isinstance(q, (list, tuple)) else [q])] if isinstance(parts, (list, tuple)) else [parts]
    bpy.context.view_layer.update()
    M = Matrix.Translation(loc) @ Euler((tip[0], tip[1], turn)).to_matrix().to_4x4() @ Matrix.Scale(scale, 4)
    for p in parts:
        p.matrix_world = M @ p.matrix_world
    bpy.context.view_layer.update()
    return parts


def strip(name, pts, across, width, thick, m, n=16):
    """A ribbon, a strap or a wood shaving."""
    P = [np.array(p) for p in smooth(pts, n)]
    W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(width)), width) if hasattr(width, "__len__") else np.full(n, float(width))
    a = np.array(across, float)
    V = []
    for i in range(n):
        t = unit(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
        s = unit(a - t * (a @ t))
        u = np.cross(s, t) * thick / 2
        h = s * W[i] / 2
        V += [P[i] - h + u, P[i] + h + u, P[i] + h - u, P[i] - h - u]
    F = [(i * 4 + j, i * 4 + (j + 1) % 4, (i + 1) * 4 + (j + 1) % 4, (i + 1) * 4 + j) for i in range(n - 1) for j in range(4)]
    F += [(3, 2, 1, 0), tuple((n - 1) * 4 + j for j in range(4))]
    return outward(mesh(name, V, F, m))
