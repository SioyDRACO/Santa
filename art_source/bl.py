"""Modelling helpers for background Blender. Z-up, facing -Y; the exporter makes that Godot's Y-up, +Z front.

Material names carry a texture: "knit__red" becomes a red knitted material in the game (scripts/world/mats.gd).
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models")
os.makedirs(OUT, exist_ok=True)
MATS = {}


# ---------------------------------------------------------------- helpers
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def srgb(h):
    h = h.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def mat(name, color, rough=0.5, metal=0.0, emit=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = srgb(color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = srgb(color)
        b.inputs["Emission Strength"].default_value = emit
    MATS[name] = m
    return m


def add(name, mesh, material=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    o.location, o.rotation_euler, o.scale = loc, rot, scale
    if material:
        mesh.materials.clear()
        mesh.materials.append(material)
    return o


HARD = ("wood", "planks", "paintwood", "metal", "brick", "stone", "gloss", "gold", "brass", "iron", "tin", "oven", "sleigh", "cardboard", "train", "trap", "wrap", "logend")
UPRIGHT = ("brick", "shingle", "siding", "tiles", "plaid", "quilt", "hearts", "wrap", "stripe", "hazard", "canvas", "velvet", "felt", "burlap", "drawing", "paper")
LENGTHWAYS = ("knit", "fur", "hair")  # their pattern runs up the picture, not along it
_rnd = random.Random(7)


def kind(material):
    return material.name.split("__")[0] if material else ""


def lay(o, how="box"):
    """Texture coordinates in metres. Grain runs along the longest side, and no two planks get the same piece of wood."""
    me = o.data
    if not len(me.polygons) or "Rest" in me.uv_layers:
        return o
    k = kind(me.materials[0] if me.materials else None)
    n = len(me.loops)
    V = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", V)
    V = V.reshape(-1, 3) * np.array(o.scale)
    vi = np.empty(n, int)
    me.loops.foreach_get("vertex_index", vi)
    P = V[vi]
    start, total = np.empty(len(me.polygons), int), np.empty(len(me.polygons), int)
    me.polygons.foreach_get("loop_start", start)
    me.polygons.foreach_get("loop_total", total)
    N = np.empty(len(me.polygons) * 3)
    me.polygons.foreach_get("normal", N)
    face = np.repeat(np.arange(len(start)), total)
    dom = np.abs(N.reshape(-1, 3)).argmax(1)[face]
    size = np.ptp(V, axis=0)
    uv = np.zeros((n, 2))
    if how == "round":
        r = max(size[0], size[1]) / 2
        a = np.arctan2(P[:, 1], P[:, 0])
        first = a[start][face]
        a = np.where(a - first > math.pi, a - math.tau, np.where(a - first < -math.pi, a + math.tau, a))
        cap = np.abs(N.reshape(-1, 3))[face][:, 2] > .92
        uv = np.where(cap[:, None], P[:, :2], np.stack([P[:, 2], a * r], 1))
        if k.startswith(UPRIGHT):
            uv = np.where(cap[:, None], uv, uv[:, ::-1])
    elif k.startswith(UPRIGHT):
        for axis, (u, v) in enumerate(((1, 2), (0, 2), (0, 1))):
            uv = np.where((dom == axis)[:, None], P[:, [u, v]], uv)
        if k == "brick":
            uv = uv + np.where(dom[:, None] == 0, [o.location[1], o.location[2]], np.where(dom[:, None] == 1, [o.location[0], o.location[2]], [o.location[0], o.location[1]]))
    else:
        order = list(np.argsort(-size))
        for axis in range(3):
            u, v = [q for q in order if q != axis]
            uv = np.where((dom == axis)[:, None], P[:, [u, v]], uv)
    if k.startswith(LENGTHWAYS):
        uv = uv[:, ::-1]
    if k != "brick":
        uv = uv + [_rnd.random() * 3, _rnd.random() * 3]
    return stamp(o, uv, _rnd.uniform(.84, 1.08) if k in ("wood", "planks") else _rnd.uniform(.95, 1.03))


def stamp(o, uv, tone=1.0):
    """Stores the coordinates, and marks this part as having its own (see surface.gdshader)."""
    me = o.data
    a = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    b = me.uv_layers.get("Rest") or me.uv_layers.new(name="Rest")
    a, b = me.uv_layers["UVMap"], me.uv_layers["Rest"]
    a.data.foreach_set("uv", np.asarray(uv, float).ravel())
    b.data.foreach_set("uv", np.tile([tone, 0.0], len(me.loops)))
    return o


def finish(o, bevel=0.0, segs=3, subsurf=0, angle=40, uv="box"):
    """Apply modifiers, then smooth shading with sharp creases."""
    if bevel and o.data.materials and kind(o.data.materials[0]).startswith(HARD):
        bevel, segs = min(bevel * .45, .014), min(segs, 2)  # wood, tin and brick have edges you could cut yourself on
    if bevel:
        m = o.modifiers.new("b", "BEVEL")
        m.width, m.segments, m.limit_method = bevel, segs, "ANGLE"
    if subsurf:
        m = o.modifiers.new("s", "SUBSURF")
        m.levels = m.render_levels = subsurf
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(angle))
    return lay(o, uv) if uv else o


def bm_mesh(name, fn):
    bm = bmesh.new()
    fn(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return me


def box(name, size, material, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.02, segs=3):
    def f(bm):
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return finish(add(name, bm_mesh(name, f), material, loc, rot), bevel, segs)


def ball(name, r, material, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), u=28, v=18):
    me = bm_mesh(name, lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r))
    return finish(add(name, me, material, loc, rot, scale), angle=80, uv="round")


def cyl(name, r, h, material, loc=(0, 0, 0), rot=(0, 0, 0), r2=None, bevel=0.01, segs=32):
    me = bm_mesh(name, lambda bm: bmesh.ops.create_cone(
        bm, cap_ends=True, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=h))
    return finish(add(name, me, material, loc, rot), bevel, 2, uv="round")


def lathe(name, profile, material, loc=(0, 0, 0), rot=(0, 0, 0), segs=40, scale=(1, 1, 1), angle=40):
    """Spin a list of (radius, z) points around Z."""
    def f(bm):
        rings = []
        for r, z in profile:
            if r < 1e-5:
                rings.append([bm.verts.new((0, 0, z))])
            else:
                rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / segs),
                                            r * math.sin(2 * math.pi * i / segs), z)) for i in range(segs)])
        for a, b in zip(rings, rings[1:]):
            for i in range(segs):
                j = (i + 1) % segs
                if len(a) == 1 and len(b) == 1:
                    continue
                if len(a) == 1:
                    bm.faces.new((a[0], b[j], b[i]))
                elif len(b) == 1:
                    bm.faces.new((a[i], a[j], b[0]))
                else:
                    bm.faces.new((a[i], a[j], b[j], b[i]))
    return finish(add(name, bm_mesh(name, f), material, loc, rot, scale), angle=angle, uv="round")


def tube(name, pts, r, material, radii=None, loc=(0, 0, 0), rot=(0, 0, 0), res=6):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", r, res, True
    cu.resolution_u = 10 if len(pts) < 5 else 5 if len(pts) < 9 else 3
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        bp = sp.bezier_points[i]
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = "AUTO"
        bp.radius = radii[i] if radii else 1.0
    tmp = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(tmp)
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(tmp)
    o = finish(add(name, me, material, loc, rot), angle=50, uv=None)
    # Along the tube, and round it
    P = np.array(smooth(pts, max(8, len(pts) * 6)))
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    me = o.data
    V = np.array([v.co for v in me.vertices])
    near = np.linalg.norm(V[:, None] - P[None], axis=2).argmin(1)
    T = np.gradient(P, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    A = np.cross(T, [0.31, 0.92, 0.22])
    A /= np.maximum(np.linalg.norm(A, axis=1, keepdims=True), 1e-9)
    B = np.cross(T, A)
    d = V - P[near]
    ang = np.arctan2((d * B[near]).sum(1), (d * A[near]).sum(1))
    vi = np.empty(len(me.loops), int)
    me.loops.foreach_get("vertex_index", vi)
    start, total = np.empty(len(me.polygons), int), np.empty(len(me.polygons), int)
    me.polygons.foreach_get("loop_start", start)
    me.polygons.foreach_get("loop_total", total)
    a = ang[vi]
    first = np.repeat(a[start], total)
    a = np.where(a - first > math.pi, a - math.tau, np.where(a - first < -math.pi, a + math.tau, a))
    uv = np.stack([run[near][vi], a * r], 1)
    k = kind(material)
    return stamp(o, uv[:, ::-1] if k.startswith(LENGTHWAYS) else uv + [_rnd.random() * 3, 0], _rnd.uniform(.88, 1.06) if k == "wood" else 1.0)


def fuse(name, parts, material, voxel=0.03, smooth=8, decimate=0.5):
    """Melt overlapping parts into one soft surface."""
    o = join(name, parts)
    o.data.materials.clear()
    o.data.materials.append(material)
    m = o.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size = "VOXEL", voxel
    m = o.modifiers.new("s", "SMOOTH")
    m.factor, m.iterations = 0.5, smooth
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = decimate
    finish(o, angle=180, uv=None)
    for n in ("UVMap", "Rest"):
        if n in o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers[n])
    rest(o)
    o.data.materials.clear()
    o.data.materials.append(material)
    o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))
    return o


def join(name, parts):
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
    return o


def pivot(o, p):
    """Move an object's origin without moving its geometry."""
    p = Vector(p)
    for v in o.data.vertices:
        v.co -= p
    o.location = Vector(o.location) + p
    return o


def export(name):
    for o in bpy.data.objects:
        if o.type == "MESH" and "Rest" not in o.data.uv_layers:
            lay(o)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              export_yup=True, export_animations=False)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print(f"EXPORTED {name} tris={tris}")


# ---------------------------------------------------------------- cloth, ribbon, hair and leaves
def smooth(pts, n=16):
    """Points along a smooth line through pts."""
    P = [np.array(p, float) for p in pts]
    if len(P) == 2:
        return [P[0] + (P[1] - P[0]) * t for t in np.linspace(0, 1, n)]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    seg, out = len(P) - 3, []
    for i, t in ((min(int(k), seg - 1), k - min(int(k), seg - 1)) for k in np.linspace(0, seg, n)):
        a, b, c, d = P[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def unit(v):
    v = np.array(v, float)
    return v / max(1e-9, np.linalg.norm(v))


def sheet(name, rows, material, uv, angle=40, closed=False, normals=None, tone=1.0, raw=False):
    """A mesh from rows of points. uv has the same layout. closed joins each row's end to its start."""
    R, C = len(rows), len(rows[0])
    V = [tuple(p) for r in rows for p in r]
    F = [(i * C + j, i * C + (j + 1) % C, (i + 1) * C + (j + 1) % C, (i + 1) * C + j) for i in range(R - 1) for j in range(C if closed else C - 1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(V, [], F)
    o = add(name, me, material)
    U = np.array([[uv(i + a, j + b) for a, b in ((0, 0), (0, 1), (1, 1), (1, 0))] for i in range(R - 1) for j in range(C if closed else C - 1)]).reshape(-1, 2)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    stamp(o, U, tone)
    if closed:
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
    if not raw:
        me.set_sharp_from_angle(angle=math.radians(angle))
    return o


def rest(o, amount=None):
    """Remembers where each point sits, so a pattern stays put when the body bends. amount (0 to 1 for each point)
    is how much shade, or blush on skin, the game should add there."""
    me = o.data
    V = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", V)
    vi = np.empty(len(me.loops), int)
    me.loops.foreach_get("vertex_index", vi)
    P = V.reshape(-1, 3)[vi]
    for n in ("UVMap", "Rest"):
        if n not in me.uv_layers:
            me.uv_layers.new(name=n)
    a, b = me.uv_layers["UVMap"], me.uv_layers["Rest"]
    a.data.foreach_set("uv", np.stack([P[:, 0], 1 - P[:, 2]], 1).ravel())
    b.data.foreach_set("uv", np.stack([-P[:, 1], 1 - (0 if amount is None else np.clip(amount, 0, 1)[vi] * .45) * np.ones(len(P))], 1).ravel())
    return o


def dashes(name, pts, ups, material, long=.022, gap=.017, wide=.007, tall=.006):
    """Thread along a line: a row of tiny stitches. ups says which way is out of the cloth."""
    P, N = np.array(pts, float), np.array(ups, float)
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    at = lambda q: np.array([np.interp(q, run, P[:, i]) for i in range(3)])
    up = lambda q: unit([np.interp(q, run, N[:, i]) for i in range(3)])
    V, F, d = [], [], gap / 2
    while d + long <= run[-1]:
        a, b, u = at(d), at(d + long), up(d + long / 2)
        t = unit(b - a)
        s, k = np.cross(t, u) * wide / 2, len(V)
        for e, h in ((a, 0), (a + t * long * .2, 1), (b - t * long * .2, 1), (b, 0)):
            V += [tuple(e - s * (1 if h else .6) + u * tall * (h - .3)), tuple(e + s * (1 if h else .6) + u * tall * (h - .3))]
        F += [(k + i * 2, k + i * 2 + 1, k + i * 2 + 3, k + i * 2 + 2) for i in range(3)]
        d += long + gap
    me = bpy.data.meshes.new(name)
    me.from_pydata(V, [], F)
    o = add(name, me, material)
    N2 = np.empty(len(me.polygons) * 3)
    me.polygons.foreach_get("normal", N2)
    if (N2.reshape(-1, 3)[1] @ up(gap / 2 + long / 2)) < 0:
        me.flip_normals()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return lay(o)


def tag(at, turn=.25, s=1.0):
    """A luggage-label gift tag on a bit of string."""
    x, y, z = at
    c = box("tag", (.1 * s, .003, .062 * s), mat("cardboard__tag", "#e6cfa0", .85), (x + .07 * s, y, z - .055 * s), (.12, turn, 0), .0, 1)
    return [c, tube("str", [(x, y + .012, z), (x + .012 * s, y - .012, z - .012), (x + .03 * s, y - .006, z - .035 * s)], .0028, mat("burlap__string", "#d9c39a", .9), res=1),
            ball("eye", .008 * s, mat("brass", "#b98a45", .3, .8), (x + .032 * s, y - .002, z - .036 * s), (1, .5, 1), u=8, v=6)]


def strip(name, pts, across, width, thick, material, n=18, notch=0.0):
    """Flat ribbon along a line. across says which way its width points; width can change along the way."""
    P = smooth(pts, n)
    W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(width)), width) if hasattr(width, "__len__") else np.full(n, float(width))
    X = [unit(a) for a in smooth(across, n)] if hasattr(across[0], "__len__") else [unit(across)] * n
    run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])])
    rows = []
    for i in range(n):
        t = unit(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
        s = unit(X[i] - t * (X[i] @ t))
        u = np.cross(s, t) * thick / 2
        h = s * W[i] / 2
        back = t * (notch if i == n - 1 else 0)
        rows.append([P[i] - h + u, P[i] + u - back, P[i] + h + u, P[i] + h - u, P[i] - u - back, P[i] - h - u])
    v = (0, .5, 1, 1, .5, 0, 0)
    return sheet(name, rows, material, lambda i, j: (run[i], v[j] * W[i]), 50, True)


def bow(at, material, s=1.0, tails=True, face=(0, -1, 0)):
    """A proper ribbon bow: flat loops pinched at a knot, seen from the front."""
    c, parts = np.array(at, float), []
    f = unit(face)
    up = np.array([0, 0, 1.0]) if abs(f[2]) < .7 else np.array([0, 1.0, 0])
    x = np.cross(f, up) * -1
    at_ = lambda a, b, d: tuple(c + (x * a + up * b + f * d) * s)
    for k in (-1, 1):
        for big, lift, deep in ((1.0, .34, .0), (.72, 1.0, .028)):
            L = .17 * big
            pts = [at_(k * .012, .0, deep), at_(k * L * .55, L * lift * .42, .052 + deep), at_(k * L, L * lift * .95, .03 + deep), at_(k * L * 1.02, L * lift * 1.0, .0 + deep), at_(k * L * .55, L * lift * .5, -.02 + deep), at_(k * .012, .0, -.008 + deep)]
            across = [tuple(up - x * k * lift * .9)] * 6
            parts.append(strip("bow", pts, across, np.array([.022, .066, .082, .082, .066, .022]) * s, .005 * s, material, 22))
        if tails:
            pts = [at_(k * .006, 0, .012), at_(k * .05, -.05, .03), at_(k * .085, -.12, .016), at_(k * (.14 if k < 0 else .125), -.19 - .02 * k, .034)]
            parts.append(strip("tail", pts, [tuple(x), tuple(x), tuple(x * 1.0 + up * .25 * k), tuple(x + up * .3 * k)], np.array([.02, .042, .046, .048]) * s, .004 * s, material, 14, notch=.022 * s))
    parts.append(strip("knot", [at_(-.0, .03, .005), at_(0, .028, .045), at_(0, -.028, .045), at_(0, -.03, .005)], tuple(x), np.array([.03, .036, .036, .03]) * s, .006 * s, material, 10))
    return parts


def dented(name, size, material, loc, deep=.006, seed=1, cuts=9, angle=28):
    """A paper box: crisp edges with small dents, flat faces that are not quite flat."""
    rnd = random.Random(seed)

    def f(bm):
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
        for v in bm.verts:
            on = sum(abs(abs(q) - .5) < 1e-4 for q in v.co)
            p = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            pull = rnd.random() ** 3 * deep * (1.0 if on == 1 else .7)
            v.co = p - p.normalized() * pull
    return finish(add(name, bm_mesh(name, f), material, loc), angle=angle)


WRAPS = {"c4242b": "red", "2f7d5a": "green", "3d6fb3": "blue", "e0a93f": "kraft"}


def parcel(x, y, z, w, h, d, c, r, turn=0.0, ribbon=True):
    """A wrapped present: creased paper folded over at the ends, flat satin ribbon and a real bow."""
    p = mat("wrap_%s__paper" % WRAPS.get(c.strip("#"), c.strip("#")), "#ffffff", .5)
    k = mat("ribbon__" + r.strip("#"), r, .42)
    before = set(bpy.data.objects)
    dented("p", (w, d, h), p, (0, 0, h / 2), min(w, d, h) * .018, int(w * 997 + h * 313))
    for s in (-1, 1):  # the folded ends
        for z0, z1, dr in ((.0, .56, 0), (1.0, .5, .002)):
            e = (w / 2 + .0035 + dr) * s
            rows = [[(e, -d * .49, h * z0), (e, d * .49, h * z0)], [(e, -d * .1, h * z1), (e, d * .1, h * z1)]]
            sheet("fold", rows if s * (z1 - z0) > 0 else [q[::-1] for q in rows], p, lambda i, j: (j * d * .9, i * h * .5), raw=True)
    if ribbon:
        t, b = .0035, min(w, d, h) * .2
        q = .004
        for along, a, half in ((True, w / 2 + q, d / 2 + q), (False, d / 2 + q, w / 2 + q)):
            up = h + q
            pts = [(-1, 0), (-1, up), (1, up), (1, 0)]
            for (s0, z0), (s1, z1) in zip(pts, pts[1:]):
                A = (s0 * a, 0, z0) if along else (0, s0 * a, z0)
                B = (s1 * a, 0, z1) if along else (0, s1 * a, z1)
                strip("rb", [A, B], (0, 1, 0) if along else (1, 0, 0), b, t, k, 2)
        bow((0, -min(d, .3) * .06, h + .02), k, min(1.5, max(.62, w * 2.1)), tails=False)
        for s in (-1, 1):
            strip("tl", [(s * .01, -d * .08, h + .012), (s * w * .16, -d * .3, h + .014), (s * w * .2, -d * .5 - .012, h * .98), (s * w * .25, -d * .5 - .014, h * .74)], (1, 0, 0), b * .7, t, k, 12, notch=b * .3)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, "Z") @ o.matrix_basis
    return new


def locks(name, paths, material, c, sides=6, n=11, flat=.42):
    """Hair in separate locks. Each path is (points, widths); they lie flat, facing away from c."""
    c, out = np.array(c, float), []
    for pts, width in paths:
        P = smooth(pts, n)
        W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(width)), width)
        run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])])
        rows = []
        for i in range(n):
            t = unit(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
            up = unit(P[i] - c)
            s = unit(np.cross(t, up))
            up = np.cross(s, t)
            rows.append([P[i] + (s * math.cos(a) + up * math.sin(a) * flat) * max(W[i], .0012) for a in np.arange(sides) * math.tau / sides])
        o, wide = _rnd.random() * 2, max(W)
        out.append(sheet(name, rows, material, lambda i, j, o=o, wide=wide, run=run: (o + j / sides * wide * 5, o + run[i]), 75, True, tone=_rnd.uniform(.8, 1.12)))
    return out


def boughs(name, spots, material, normal):
    """Fir branches as cards. Each spot is (base, direction, up, length, width, how far the tip drops).
    normal(p) says which way the light should think the surface faces."""
    V, F, U, k = [], [], [], 4
    for base, way, up, L, w, drop in spots:
        base, t = np.array(base, float), unit(way)
        s = unit(np.cross(t, up))
        u = np.cross(s, t)
        at = len(V)
        for i in range(k + 1):
            q = i / k
            c = base + t * L * q - np.array([0, 0, 1]) * drop * q * q
            cup = u * w * .16
            V += [tuple(c - s * w / 2 + cup), tuple(c), tuple(c + s * w / 2 + cup)]
        for i in range(k):
            for j in (0, 1):
                a = at + i * 3 + j
                F.append((a, a + 1, a + 4, a + 3))
                U += [(j / 2, i / k), ((j + 1) / 2, i / k), ((j + 1) / 2, (i + 1) / k), (j / 2, (i + 1) / k)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(V, [], F)
    o = add(name, me, material)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    stamp(o, U)
    me.normals_split_custom_set_from_vertices([tuple(unit(normal(np.array(v)))) for v in V])
    return o


def garland_of(name, pts, size, material, every=.055, round_=5, seed=2, n=None):
    """Fir sprigs all the way round a line."""
    rnd = random.Random(seed)
    P = smooth(pts, 60)
    run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])])
    spots, count = [], n or max(3, int(run[-1] / every))
    mid = []
    for i in range(count):
        d = run[-1] * (i + .5) / count
        j = int(np.searchsorted(run, d).clip(1, len(P) - 1))
        c, t = P[j], unit(P[j] - P[j - 1])
        a0 = unit(np.cross(t, (.2, .9, .3)))
        b0 = np.cross(t, a0)
        mid.append(c)
        for q in range(round_):
            a = (q + rnd.random() * .7) / round_ * math.tau + i * 1.3
            r = a0 * math.cos(a) + b0 * math.sin(a)
            spots.append((c, r + t * rnd.uniform(.5, 1.1), np.cross(r, t) + r * .4, size * rnd.uniform(.75, 1.15), size * .8, size * .18))
    M = np.array(mid)
    return boughs(name, spots, material, lambda p: p - M[np.linalg.norm(M - p, axis=1).argmin()] + np.array([0, 0, 1e-4]))


def pillow(name, w, d, h, material, loc=(0, 0, 0), rot=(0, 0, 0), piping=None, n=18, ears=.03, tufts=()):
    """Two puffed sheets sewn together along an edge you can see."""
    def top(k):
        rows, uv = [], {}
        for i in range(n + 1):
            row = []
            for j in range(n + 1):
                a, b = 2 * j / n - 1, 2 * i / n - 1
                a, b = math.sin(a * Q2), math.sin(b * Q2)
                e = 1 - ears * ((1 - a * a) if abs(b) > abs(a) else (1 - b * b))
                z = h / 2 * (max(0, (1 - a ** 4) * (1 - b ** 4)) ** .5) * (1 + .05 * math.sin(a * 5 + b * 3))
                z *= 1 - sum(.62 * math.exp(-(((a - p) * w / 2) ** 2 + ((b - q) * d / 2) ** 2) / .0032) for p, q in tufts)
                row.append((a * w / 2 * e, b * d / 2 * e, z * k))
            rows.append(row if k > 0 else row[::-1])
        return sheet(name, rows, material, lambda i, j: (rows[i][j][0], rows[i][j][1]), 60)
    o = [top(1), top(-1)]
    if piping:
        edge = []
        for a0, b0, a1, b1 in ((-1, -1, 1, -1), (1, -1, 1, 1), (1, 1, -1, 1), (-1, 1, -1, -1)):
            for t in np.linspace(0, 1, 7)[:-1]:
                a, b = a0 + (a1 - a0) * t, b0 + (b1 - b0) * t
                e = 1 - ears * ((1 - a * a) if abs(b) > abs(a) else (1 - b * b))
                edge.append((a * w / 2 * e, b * d / 2 * e, 0))
        o.append(tube("pipe", edge + [edge[0]], .008, piping, res=2))
    o = join(name, o)
    o.location, o.rotation_euler = loc, rot
    return o


def stitches(name, pts, material, r=.0045, long=.024, gap=.02):
    """Thread along a line."""
    P = smooth(pts, 50)
    run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])])
    P, out, d = np.array(P), [], 0.0
    at = lambda q: np.array([np.interp(q, run, P[:, i]) for i in range(3)])
    while d + long <= run[-1] + 1e-6:
        out.append(tube(name, [at(d), at(d + long)], r, material, res=1))
        d += long + gap
    return out


Q2 = math.pi / 2


def single(name, fn):
    reset()
    fn()
    parts = [o for o in bpy.data.objects if o.type == "MESH"]
    join(name, parts)
    export(name)


