"""Sculpting with clay: shapes are distance functions, blend() melts them into one skin with no seams.

Everything here is Z-up and faces -Y, like bl.py. body() turns a shape into a mesh, and skin() ties it to bones.
"""
import math
import random

import bpy
import numpy as np
from mathutils import Euler, Vector

import bl


def _len(v):
    return np.sqrt((v * v).sum(1))


def _basis(rot):
    return np.array(Euler(rot).to_matrix())


# ---------------------------------------------------------------- shapes
def ball(c, r, s=(1, 1, 1), rot=(0, 0, 0)):
    c, rad, R = np.array(c, float), np.array(s, float) * r, _basis(rot)

    def f(p):
        q = (p - c) @ R
        a, b = _len(q / rad), _len(q / (rad * rad))
        return np.where(b < 1e-9, -rad.min(), a * (a - 1) / np.maximum(b, 1e-9))
    return f


def curve(pts, n=16):
    """Points along a smooth line through pts, with where each one falls (0 to len-1)."""
    P = [np.array(p, float) for p in pts]
    if len(P) == 2:
        t = np.linspace(0, 1, n)
        return np.array([P[0] + (P[1] - P[0]) * k for k in t]), t
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out, at = [], []
    seg = len(P) - 3
    for i in range(seg):
        a, b, c, d = P[i:i + 4]
        m = max(4, n // seg)
        for t in np.linspace(0, 1, m, endpoint=i == seg - 1):
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
            at.append(i + t)
    return np.array(out), np.array(at)


def limb(pts, radii, n=18):
    """A tapering sausage along a smooth line."""
    P, at = curve(pts, n)
    r = np.interp(at, np.linspace(0, at[-1], len(radii)), radii)

    def f(p):
        d = np.full(len(p), 1e9)
        for a, b, ra, rb in zip(P, P[1:], r, r[1:]):
            ab = b - a
            t = np.clip((p - a) @ ab / max(1e-9, ab @ ab), 0, 1)
            d = np.minimum(d, _len(p - a - t[:, None] * ab) - (ra + (rb - ra) * t))
        return d
    return f


def ring(c, R, r, rot=(0, 0, 0), s=(1, 1), tall=1.0):
    c, B = np.array(c, float), _basis(rot)

    def f(p):
        q = (p - c) @ B
        return np.hypot(np.hypot(q[:, 0] / s[0], q[:, 1] / s[1]) - R, q[:, 2] / tall) - r
    return f


def slab(c, half, r=.02, rot=(0, 0, 0)):
    c, h, B = np.array(c, float), np.array(half, float) - r, _basis(rot)

    def f(p):
        q = np.abs((p - c) @ B) - h
        return _len(np.maximum(q, 0)) + np.minimum(q.max(1), 0) - r
    return f


def puck(c, R, h, r=.03, rot=(0, 0, 0)):
    """A short round drum with soft edges; h is half its height."""
    c, B = np.array(c, float), _basis(rot)

    def f(p):
        q = (p - c) @ B
        a, b = np.hypot(q[:, 0], q[:, 1]) - R + r, np.abs(q[:, 2]) - h + r
        return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r
    return f


def side(at, out):
    """Everything behind a flat cut. out points away from the part that is kept."""
    at, n = np.array(at, float), np.array(out, float) / np.linalg.norm(out)
    return lambda p: (p - at) @ n


def between(axis, lo, hi):
    return lambda p: np.maximum(lo - p[:, axis], p[:, axis] - hi)


# ---------------------------------------------------------------- putting shapes together
def blend(k, *fs):
    def f(p):
        d = fs[0](p)
        for g in fs[1:]:
            e = g(p)
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.minimum(d, e) - h * h * k * .25
        return d
    return f


def meet(k, *fs):
    def f(p):
        d = fs[0](p)
        for g in fs[1:]:
            e = g(p)
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.maximum(d, e) + h * h * k * .25
        return d
    return f


def cut(k, a, b):
    return meet(k, a, lambda p: -b(p))


def grow(f, by):
    return lambda p: f(p) - by


def lumpy(f, amp, freq, seed=1):
    """Soft bumps, for wool and fur."""
    rng = random.Random(seed)
    dirs = []
    for _ in range(9):
        v = np.array([rng.gauss(0, 1) for _ in range(3)])
        dirs.append((v / np.linalg.norm(v) * freq * rng.uniform(.7, 1.3), rng.uniform(0, 6.3)))

    def g(p):
        return f(p) - amp * sum(np.sin(p @ d + o) for d, o in dirs) / 3.0
    return g


def strands(f, amp, count, c, up=(0, 0, 1)):
    """Fine grooves running from a crown outwards, for combed hair."""
    c = np.array(c, float)

    def g(p):
        q = p - c
        a = np.arctan2(q[:, 1], q[:, 0])
        return f(p) - amp * np.sin(a * count + 3.0 * np.sin(a * 3 + q[:, 2] * 9)) * np.clip(np.hypot(q[:, 0], q[:, 1]) / .12, 0, 1)
    return g


def front(f, x, z, y0=-1.4, y1=.4):
    """The y where a shape's front surface is."""
    ys = np.linspace(y0, y1, 900)
    d = f(np.stack([np.full(900, x), ys, np.full(900, z)], 1))
    i = int(np.argmax(d < 0))
    return float(ys[i]) if d[i] < 0 else y1


# ---------------------------------------------------------------- meshes
def _nets(f, lo, hi, h):
    n = [int(math.ceil((hi[i] - lo[i]) / h)) + 1 for i in range(3)]
    ax = [lo[i] + h * np.arange(n[i]) for i in range(3)]
    P = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
    v = np.concatenate([f(c) for c in np.array_split(P, max(1, len(P) // 150000))]).reshape(n)
    s = v < 0
    m = tuple(k - 1 for k in n)
    acc, cnt = np.zeros(m + (3,)), np.zeros(m)
    corner = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    at = lambda g, c: g[c[0]:c[0] + m[0], c[1]:c[1] + m[1], c[2]:c[2] + m[2]]
    for a in corner:
        for ax_ in range(3):
            if a[ax_]:
                continue
            b = tuple(1 if i == ax_ else a[i] for i in range(3))
            on = at(s, a) != at(s, b)
            va, vb = at(v, a)[on], at(v, b)[on]
            pos = np.tile(np.array(a, float), (len(va), 1))
            pos[:, ax_] += va / (va - vb)
            acc[on] += pos
            cnt[on] += 1
    act = cnt > 0
    idx = np.full(m, -1)
    idx[act] = np.arange(act.sum())
    V = (np.argwhere(act) + acc[act] / cnt[act][:, None]) * h + np.array(lo)
    F = []
    for x in range(3):
        u, w = (x + 1) % 3, (x + 2) % 3
        lo_ = [slice(None)] * 3
        hi_ = [slice(None)] * 3
        lo_[x], hi_[x] = slice(0, n[x] - 1), slice(1, n[x])
        e = np.argwhere(s[tuple(lo_)] != s[tuple(hi_)])
        e = e[(e[:, u] > 0) & (e[:, w] > 0) & (e[:, u] < n[u] - 1) & (e[:, w] < n[w] - 1)]
        inside = s[tuple(e.T)]
        q = []
        for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            c = e.copy()
            c[:, u] += du
            c[:, w] += dw
            q.append(idx[tuple(c.T)])
        q = np.stack(q, 1)
        q[~inside] = q[~inside][:, ::-1]
        F.append(q)
    return V, np.concatenate(F)


def _grad(f, p, e=.0015):
    return np.stack([(f(p + d) - f(p - d)) / (2 * e) for d in np.eye(3) * e], 1)


def _settle(f, V, F, rounds=4):
    """Evens out the mesh, then puts every point exactly on the surface."""
    e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 3]], F[:, [3, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    n = np.bincount(e[:, 0], minlength=len(V))[:, None]
    for _ in range(rounds):
        s = np.stack([np.bincount(e[:, 0], V[e[:, 1], k], minlength=len(V)) for k in range(3)], 1)
        V = V + (s / np.maximum(n, 1) - V) * .6
        g = _grad(f, V)
        step = f(V)[:, None] * g / np.maximum((g * g).sum(1), .05)[:, None]
        V = V - np.clip(step, -.02, .02)
    return V


def body(name, f, material, h=.014, tris=6000, box=None, blush=None):
    """Turns a shape into a smooth closed mesh. blush(points) puts colour in cheeks; everything else gets shade in its folds."""
    if box is None:
        g = np.arange(-1.3, 2.4, .05)
        P = np.stack(np.meshgrid(g[g < 1.31], g[g < 1.31], g, indexing="ij"), -1).reshape(-1, 3)
        near = P[f(P) < .06]
        lo, hi = near.min(0) - .06, near.max(0) + .06
    else:
        lo, hi = box
    V, F = _nets(f, lo, hi, h)
    V = _settle(f, V, F)
    me = bpy.data.meshes.new(name)
    me.from_pydata(V.tolist(), [], F.tolist())
    o = bl.add(name, me, material)
    have = len(F) * 2
    if tris and have > tris:
        m = o.modifiers.new("d", "DECIMATE")
        m.ratio = tris / have
    bl.finish(o, angle=180, uv=None)
    P = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get("co", P)
    P = P.reshape(-1, 3)
    return rest(o, blush(P) if blush else hollows(f, P))


rest = bl.rest


def hollows(f, V):
    """How tucked away each point is, so folds and joins sit in soft shade."""
    n = _grad(f, V)
    n /= np.maximum(_len(n), 1e-6)[:, None]
    a = np.zeros(len(V))
    for r, w in ((.02, .3), (.05, .4), (.11, .3)):
        a += w * np.clip(1.06 - f(V + n * r) / r, 0, 1)
    return np.clip(a * 1.5, 0, 1)


def facets(f, amp, seed=1, waves=((.31, 1.0), (.23, .8), (.15, .5), (.1, .35))):
    """Paper pulled tight: flat faces that meet in sharp ridges."""
    rng = np.random.default_rng(seed)
    D = [(d / np.linalg.norm(d) / L, o, a) for L, a in waves for d, o in zip(rng.normal(0, 1, (2, 3)), rng.random(2))]

    def g(p):
        v = f(p)
        near = np.abs(v) < .05
        q = p[near]
        v[near] -= amp * sum(a * (np.abs((q @ d + o) % 1 - .5) * 4 - 1) for d, o, a in D)
        return v
    return g


def reach(f, c, d, R=1.2, n=420):
    """The outermost point of a shape, going from c in direction d."""
    c, d = np.array(c, float), np.array(d, float)
    d = d / np.linalg.norm(d)
    r = np.linspace(R, 0, n)
    v = f(c + r[:, None] * d)
    k = int(np.argmax(v < 0))
    return c + d * (r[k] + (r[k - 1] - r[k]) * v[k] / (v[k] - v[k - 1]) if k else 0)


def creases(f, lines, sharp=.016):
    """Pulls narrow valleys into cloth along lines of (from, to, depth)."""
    L = [(np.array(a, float), np.array(b, float), d) for a, b, d in lines]

    def g(p):
        v = f(p)
        near = np.abs(v) < .08
        q = p[near]
        for a, b, d in L:
            ab = b - a
            t = np.clip((q - a) @ ab / max(1e-9, ab @ ab), 0, 1)
            v[near] += d * np.exp(-_len(q - a - t[:, None] * ab) / sharp) * np.sin(np.pi * (.12 + .76 * t))
        return v
    return g


def strap(name, f, c, axis, half, lift, material, n=88, cols=4, reach=1.2, arc=None, tuck=.004):
    """A flat band pulled tight round a shape, with proper edges. axis is the way its width points."""
    c, z = np.array(c, float), np.array(axis, float) / np.linalg.norm(axis)
    x = np.cross(z, (0, 0, 1) if abs(z[2]) < .8 else (0, 1, 0))
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    loop = arc is None
    T = np.linspace(0, math.tau, n + 1) if loop else np.linspace(arc[0], arc[1], n + 1)
    H = np.linspace(-half, half, cols)
    R = np.linspace(reach, 0, 420)
    rows, run = [], [0.0]
    hug = np.zeros((n + 1, cols))
    for i, t in enumerate(T):
        d = x * math.cos(t) + y * math.sin(t)
        for j, h in enumerate(H):
            v = f(c + z * h + R[:, None] * d)
            k = int(np.argmax(v < 0))
            hug[i, j] = R[k] + (R[k - 1] - R[k]) * v[k] / (v[k] - v[k - 1]) if k else 0
    for i, t in enumerate(T):
        d = x * math.cos(t) + y * math.sin(t)
        out = [c + z * h + d * (hug[i, j] + lift) for j, h in enumerate(H)]
        under = [c + z * h + d * (hug[i, j] - tuck) for j, h in enumerate(H)]
        rows.append(out + under[::-1])
        if i:
            run.append(run[-1] + np.linalg.norm(rows[i][1] - rows[i - 1][1]))
    if loop:
        rows[-1] = rows[0]
    m = 2 * cols
    return bl.sheet(name, rows, material, lambda i, j: (run[i], (j % m if j % m < cols else m - 1 - j % m) * 2 * half / (cols - 1)), 38, True)


# ---------------------------------------------------------------- bones
class Rig:
    """Bones that stand on their own, so the game can move each one directly."""
    def __init__(self, spots):
        self.spots = spots
        a = bpy.data.armatures.new("Bones")
        self.o = bpy.data.objects.new("Bones", a)
        bpy.context.collection.objects.link(self.o)
        bpy.context.view_layer.objects.active = self.o
        bpy.ops.object.mode_set(mode="EDIT")
        for n, p in spots.items():
            b = a.edit_bones.new(n)
            b.head, b.tail = p, Vector(p) + Vector((0, .1, 0))
        bpy.ops.object.mode_set(mode="OBJECT")

    def skin(self, o, pull, soft=.03):
        """pull is one bone name, or {bone: shape}: the nearer the shape, the stronger the pull."""
        bpy.context.view_layer.update()
        V = np.array([o.matrix_world @ v.co for v in o.data.vertices])
        if isinstance(pull, str):
            W = {pull: np.ones(len(V))}
        else:
            d = np.stack([g(V) for g in pull.values()], 1)
            e = np.exp(-(d - d.min(1, keepdims=True)) / soft)
            e = np.where(e < .02, 0, e)
            e /= e.sum(1, keepdims=True)
            W = {n: e[:, i] for i, n in enumerate(pull)}
        for n, w in W.items():
            g = o.vertex_groups.new(name=n)
            for i in np.flatnonzero(w > 0):
                g.add([int(i)], float(w[i]), "REPLACE")
        return o if "Rest" in o.data.uv_layers else rest(o)

    def wear(self, name, parts):
        o = bl.join(name, parts)
        o.parent = self.o
        m = o.modifiers.new("Bones", "ARMATURE")
        m.object = self.o
        return o


def aim(v):
    """Rotation that turns +Z towards v."""
    return tuple(Vector(v).to_track_quat("Z", "Y").to_euler())
