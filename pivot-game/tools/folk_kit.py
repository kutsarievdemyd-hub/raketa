"""The kit make_folk.py builds people from: heads, hair, hands, clothes, shoes, hats.

Everything is in the game's own axes: x to the figure's right (it looks along -z), y up, metres,
feet at y = 0. A figure is one mesh; every vertex has a colour (square-rooted, so the dark ones
keep their hue in eight bits), a baked occlusion, metric UVs (the shader weaves the cloth along
them), a roughness and a kind of stuff, a pattern, and up to two bones.
"""
import math

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# name, parent, where it turns
BONES = [
    ("Hips", -1, (0.0, 0.86, 0.0)), ("Chest", 0, (0.0, 1.02, 0.0)), ("Head", 1, (0.0, 1.31, 0.0)),
    ("Lids", 2, (0.0, 1.512, -0.128)), ("Look", 2, (0.0, 1.512, -0.128)), ("Mouth", 2, (0.0, 1.405, -0.16)),
    ("ArmL", 1, (-0.176, 1.182, 0.0)), ("ForeL", 6, (-0.236, 0.945, 0.0)), ("HandL", 7, (-0.290, 0.722, 0.0)),
    ("ArmR", 1, (0.176, 1.182, 0.0)), ("ForeR", 9, (0.236, 0.945, 0.0)), ("HandR", 10, (0.290, 0.722, 0.0)),
    ("LegL", 0, (-0.09, 0.82, 0.0)), ("ShinL", 12, (-0.095, 0.455, 0.0)), ("FootL", 13, (-0.097, 0.085, 0.015)),
    ("LegR", 0, (0.09, 0.82, 0.0)), ("ShinR", 15, (0.095, 0.455, 0.0)), ("FootR", 16, (0.097, 0.085, 0.015)),
    ("Root", -1, (0.0, 0.0, 0.0)),      # what goes along without moving: a pram
    ("Tail", 0, (0.0, 0.86, 0.1)),      # (pets only: folk_pets.py)
]
B = {b[0]: i for i, b in enumerate(BONES)}
AT = {b[0]: np.array(b[2]) for b in BONES}


def stance(bd):
    """Moves the arms out as far as the body needs."""
    k, w = 0.012 * bd.fat + 0.014 * bd.broad - 0.006 * bd.fem, 0.052 * max(bd.fat, 0.0) + 0.012 * bd.broad
    for s, n in ((-1, "L"), (1, "R")):
        AT["Arm" + n] = np.array([s * (0.176 + k), 1.182, 0.0])
        AT["Fore" + n] = np.array([s * (0.236 + k + w), 0.945 + 0.2 * w, 0.0])
        AT["Hand" + n] = np.array([s * (0.290 + k + w * 1.25), 0.722 + 0.25 * w, 0.0])

SKIN, CLOTH, KNIT, DENIM, HAIR, PLAIN, METAL, EYE, FUR, WOOD = range(10)   # what it's made of
TOP, BOTTOM = 1, 2   # which cloth the game may dye
NONE, STRIPES, PINS, PLAID, DOTS, FLOWERS, CHECKS, ZIGZAG, CAMO = range(9)   # patterns

HEAD_C = np.array([0.0, 1.5, 0.0])


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def lin(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def shade(h, k):
    """A colour lightened (k > 0) or darkened (k < 0)."""
    c = hexc(h) if isinstance(h, str) else np.asarray(h, float)
    c = c + (1.0 - c) * k if k > 0 else c * (1.0 + k)
    return "#%02X%02X%02X" % tuple(int(round(v * 255)) for v in np.clip(c, 0, 1))


def mixc(a, b, t):
    return (hexc(a) if isinstance(a, str) else a) * (1 - t) + (hexc(b) if isinstance(b, str) else b) * t


def ss(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def rot(axis, a):
    x, y, z = unit(axis)
    c, s = math.cos(a), math.sin(a)
    C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


class Part:
    def __init__(self, v, f, uv):
        self.v, self.f, self.uv = np.asarray(v, float), f, np.asarray(uv, float)
        self._tree = None

    def tree(self):
        if self._tree is None:
            self._tree = BVHTree.FromPolygons([Vector(p) for p in self.v], [tuple(q) for q in self.f])
        return self._tree


class Fig:
    """Collects parts into one mesh."""

    def __init__(self):
        self.v, self.f, self.c, self.uv, self.m, self.p, self.w = [], [], [], [], [], [], []
        self.n = 0
        self.base = {}      # what the game multiplies away when it dyes something

    def add(self, part, colour, stuff, weight, rough=0.8, slot=0, pattern=NONE, second="#FFFFFF", grain=1.0):
        """`colour`: a hex string, or one colour per vertex. `weight`: a bone's name, or a
        function of the vertices giving [(bone, weights), ...]."""
        k = len(part.v)
        if slot and isinstance(colour, str):
            self.base.setdefault(("", "top", "bottom")[slot], colour)
        c = np.tile(hexc(colour), (k, 1)) if isinstance(colour, str) else np.asarray(colour, float)
        self.v.append(part.v)
        self.uv.append(part.uv * grain)
        self.c.append(np.sqrt(lin(np.clip(c, 0, 1))))
        self.m.append(np.tile([rough, (stuff + 10 * slot) / 32.0], (k, 1)))
        self.p.append(np.tile(np.append(np.sqrt(lin(hexc(second))), pattern / 16.0), (k, 1)))
        W = np.zeros((k, len(BONES)))
        if isinstance(weight, str):
            W[:, B[weight]] = 1.0
        else:
            for name, w in weight(part.v):
                W[:, B[name]] += w
        self.w.append(W)
        self.f.extend([tuple(i + self.n for i in q) for q in part.f])
        self.n += k
        return part


# ------------------------------------------------------------------ shapes

def _signpow(x, p):
    return np.sign(x) * np.abs(x) ** p


def loft(path, rx, rz, n=16, power=2.0, front=(0, 0, -1), bulge=None, cap0=True, cap1=True, seam=math.pi):
    """A tube along `path`; rx across, rz front to back at every point of it. `bulge(k, a)` adds
    to the radius (folds), a = 0 at the front. The ends are rounded off."""
    path = np.asarray(path, float)
    K = len(path)
    rx = np.broadcast_to(np.asarray(rx, float), (K,)).copy()
    rz = np.broadcast_to(np.asarray(rz, float), (K,)).copy()
    pts, X, Z, tag = [], [], [], []
    for k in range(K):
        pts.append(path[k]); X.append(rx[k]); Z.append(rz[k]); tag.append(k)
    d0 = unit(path[1] - path[0])
    d1 = unit(path[-1] - path[-2])
    def ends(c, d, x, z, k, flat):
        out = []
        h = min(x, z) * flat
        for a in (30, 58, 80):
            a = math.radians(a)
            out.append((c + d * h * math.sin(a), x * math.cos(a), z * math.cos(a), k))
        out.append((c + d * h, 1e-5, 1e-5, k))
        return out
    rows = [(pts[k], X[k], Z[k], tag[k]) for k in range(K)]
    if cap0:
        rows = ends(path[0], -d0, rx[0], rz[0], 0, 0.45 if cap0 is True else cap0)[::-1] + rows
    if cap1:
        rows = rows + ends(path[-1], d1, rx[-1], rz[-1], K - 1, 0.45 if cap1 is True else cap1)
    R = len(rows)
    C = np.array([r[0] for r in rows])
    T = np.gradient(C, axis=0)
    # (at a cap the centres can stand still: keep the direction)
    for i in range(R):
        if np.linalg.norm(T[i]) < 1e-7:
            T[i] = T[i - 1] if i else d0
    front = np.asarray(front, float)
    V, U = [], []
    ang = np.linspace(0, 2 * math.pi, n + 1) + seam
    run = 0.0
    girth = max(0.5 * float(np.mean(rx) + np.mean(rz)), 0.004)     # (one for all of it: patterns run straight)
    for i in range(R):
        t = unit(T[i])
        fr = front - t * front.dot(t)
        if np.linalg.norm(fr) < 0.05:
            fr = np.array([0.0, 1.0, 0.0]) - t * t[1]
        fr = unit(fr)
        side = np.cross(fr, t)
        ca, sa = _signpow(np.cos(ang), 2.0 / power), _signpow(np.sin(ang), 2.0 / power)
        b = np.zeros(n + 1)
        if bulge is not None:
            b = np.array([bulge(rows[i][3], (a + math.pi) % (2 * math.pi) - math.pi) for a in ang])
            if rows[i][1] < 1e-4:
                b[:] = 0
        ring = rows[i][0] + np.outer(ca * (rows[i][2] + b), fr) + np.outer(sa * (rows[i][1] + b), side)
        V.append(ring)
        if i:
            run += np.linalg.norm(rows[i][0] - rows[i - 1][0]) + 0.3 * abs(rows[i][1] - rows[i - 1][1])
        U.append(np.stack([(ang - seam) * girth, np.full(n + 1, run)], 1))
    V, U = np.concatenate(V), np.concatenate(U)
    F = []
    for i in range(R - 1):
        for j in range(n):
            a, b2 = i * (n + 1) + j, i * (n + 1) + j + 1
            F.append((a, a + n + 1, b2 + n + 1, b2))
    return Part(V, _outward(V, F), U)


def _outward(V, F):
    """Turns the faces so the volume comes out positive (they look outwards)."""
    vol = 0.0
    for q in F:
        for t in range(1, len(q) - 1):
            vol += np.dot(V[q[0]], np.cross(V[q[t]], V[q[t + 1]]))
    return F if vol > 0 else [tuple(reversed(q)) for q in F]


def grid_dirs(nu, nv, lo=-1.0, hi=1.0):
    """Unit directions: v up from the south pole, u round from the back over the left."""
    az = np.linspace(0, 2 * math.pi, nu + 1) + math.pi
    el = np.linspace(math.asin(lo), math.asin(hi), nv + 1)
    D, U = [], []
    for e in el:
        D.append(np.stack([np.sin(az) * math.cos(e), np.full(nu + 1, math.sin(e)), -np.cos(az) * math.cos(e)], 1))
        U.append(np.stack([(az - math.pi) * math.cos(e), np.full(nu + 1, e)], 1))
    F = []
    for i in range(nv):
        for j in range(nu):
            a = i * (nu + 1) + j
            F.append((a, a + 1, a + nu + 2, a + nu + 1))
    return np.concatenate(D), np.concatenate(U), F


def ball(c, r, nu=16, nv=10, R=None, lo=-1.0, hi=1.0, deform=None):
    r = np.broadcast_to(np.asarray(r, float), (3,))
    D, U, F = grid_dirs(nu, nv, lo, hi)
    P = D * r
    if deform is not None:
        P = deform(D, P)
    if R is not None:
        P = P @ np.asarray(R).T
    V = P + np.asarray(c, float)
    return Part(V, F if lo > -1 or hi < 1 else _outward(V, F), U * r.mean())


def rbox(c, size, r=0.01, R=None, seg=2, taper=None):
    """A box with round edges."""
    s = np.asarray(size, float) / 2
    r = min(r, s.min() * 0.98)
    V, U, F = [], [], []
    n = 0
    k = seg + 1
    for ax in range(3):
        for sg in (-1, 1):
            u_ax, v_ax = (ax + 1) % 3, (ax + 2) % 3
            def ticks(half):
                a = [-half + r * (1 - math.cos(math.radians(45) * i / seg) * 1.0) for i in range(0, 1)]
                e = [-half + r * (1 - math.tan(math.radians(45) * (1 - i / seg))) for i in range(seg + 1)]
                return np.array(e + [-x for x in reversed(e)])
            tu, tv = ticks(s[u_ax]), ticks(s[v_ax])
            for a in tu:
                for b in tv:
                    p = np.zeros(3)
                    p[ax], p[u_ax], p[v_ax] = sg * s[ax], a, b
                    core = np.clip(p, -(s - r), s - r)
                    d = p - core
                    q = core + unit(d) * r if np.linalg.norm(d) > 1e-9 else p
                    if taper is not None:
                        q = taper(q)
                    V.append(q)
                    U.append((a, b))
            m, l = len(tu), len(tv)
            for i in range(m - 1):
                for j in range(l - 1):
                    a = n + i * l + j
                    q = (a, a + l, a + l + 1, a + 1)
                    F.append(q if sg > 0 else tuple(reversed(q)))
            n += m * l
    V = np.array(V)
    if R is not None:
        V = V @ np.asarray(R).T
    V = V + np.asarray(c, float)
    return Part(V, _outward(V, F), np.array(U))


def disc(c, normal, r, thick, n=16):
    normal = unit(normal)
    return loft([np.asarray(c, float) - normal * thick * 0.5, np.asarray(c, float) + normal * thick * 0.5], r, r, n,
                front=(0, 1, 0) if abs(normal[1]) < 0.9 else (0, 0, -1), cap0=0.3, cap1=0.3)


def ring(c, normal, R, r, n=24, m=8, squash=1.0):
    normal = unit(normal)
    a = unit(np.cross(normal, (0, 1, 0) if abs(normal[1]) < 0.9 else (1, 0, 0)))
    b = np.cross(normal, a)
    V, U, F = [], [], []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        d = a * math.cos(t) + b * math.sin(t) * squash
        for j in range(m + 1):
            s = 2 * math.pi * j / m
            V.append(np.asarray(c, float) + d * (R + r * math.cos(s)) + normal * r * math.sin(s))
            U.append((t * R, s * r))
    for i in range(n):
        for j in range(m):
            q = i * (m + 1) + j
            F.append((q, q + m + 1, q + m + 2, q + 1))
    V = np.array(V)
    return Part(V, _outward(V, F), np.array(U))


def bezier(pts, n):
    pts = [np.asarray(p, float) for p in pts]
    out = []
    for t in np.linspace(0, 1, n):
        q = pts
        while len(q) > 1:
            q = [q[i] * (1 - t) + q[i + 1] * t for i in range(len(q) - 1)]
        out.append(q[0])
    return np.array(out)


def strand(pts, w, t, n=9, m=8, front=(0, 0, -1), tip=0.15, root=0.6):
    """A lock of hair (or anything that tapers): along a curve, w wide, t thick."""
    path = bezier(pts, n)
    s = np.linspace(0, 1, n)
    prof = np.where(s < 0.25, root + (1 - root) * ss(0, 0.25, s), 1 - (1 - tip) * ss(0.45, 1.0, s))
    return loft(path, w * prof * 0.5, t * prof * 0.5, m, front=front)


# ------------------------------------------------------------------ on the surface of things

def hit(part, o, d, far=1.0):
    """Where a ray from o along d meets a part: (point, outward normal)."""
    p, nrm, _, _ = part.tree().ray_cast(Vector(o), Vector(d), far)
    if p is None:
        return None, None
    nrm = np.array(nrm)
    if nrm.dot(np.asarray(d)) > 0:
        nrm = -nrm
    return np.array(p), nrm


def front_of(part, x, y, back=False, out=0.0):
    """The point on the part's front (or back) at (x, y), `out` metres off it."""
    s = 1.0 if back else -1.0
    p, nrm = hit(part, (x, y, s), (0, 0, -s), 2.0)
    if p is None:
        return np.array([x, y, 0.0]), np.array([0.0, 0.0, s])
    return p + nrm * out, nrm


def patch(part, corners, nu, nv, thick=0.004, out=0.0, back=False, round_=0.0):
    """A flat piece of something sewn on: the four corners (x, y) in order round it, laid on the
    part's front. `round_`: how much the bottom corners are rounded off (0..1)."""
    c = [np.asarray(p, float) for p in corners]
    top, bot, U = [], [], []
    for j in range(nv + 1):
        v = j / nv
        for i in range(nu + 1):
            u = i / nu
            q = (c[0] * (1 - u) + c[1] * u) * (1 - v) + (c[3] * (1 - u) + c[2] * u) * v
            if round_ > 0:
                e = abs(u - 0.5) * 2
                q = q + (c[0] - c[3]) * (round_ * v * e ** 3)
            p, nrm = front_of(part, q[0], q[1], back)
            top.append(p + nrm * (out + thick))
            bot.append(p + nrm * (out - 0.004))
            U.append(q)
    V = np.array(top + bot)
    m = (nu + 1) * (nv + 1)
    F = []
    for j in range(nv):
        for i in range(nu):
            a = j * (nu + 1) + i
            F.append((a, a + 1, a + nu + 2, a + nu + 1))
    edge = [i for i in range(nu + 1)] + [(j + 1) * (nu + 1) - 1 for j in range(1, nv + 1)] + \
        [nv * (nu + 1) + i for i in range(nu - 1, -1, -1)] + [j * (nu + 1) for j in range(nv - 1, 0, -1)]
    for k in range(len(edge)):
        a, b = edge[k], edge[(k + 1) % len(edge)]
        F.append((a, a + m, b + m, b))
    # make the top face away from the body
    s = 1.0 if back else -1.0
    n0 = np.cross(V[F[0][1]] - V[F[0][0]], V[F[0][2]] - V[F[0][0]])
    if n0[2] * s < 0:
        F = [tuple(reversed(q)) for q in F]
    # hard rim: its own vertices
    V2, F2, U2 = list(V[:m]), [], list(U)
    for q in F:
        if all(i < m for i in q):
            F2.append(q)
        else:
            base = len(V2)
            V2.extend(V[i] for i in q)
            U2.extend(U[i % m] for i in q)
            F2.append(tuple(range(base, base + 4)))
    return Part(np.array(V2), F2, np.array(U2))


def band(part, y, h, thick, n=40, tilt=0.0, x0=None):
    """A belt round a part at height y: found by looking in from outside."""
    V, U, F = [], [], []
    ys = [y - h / 2, y - h / 2 + 0.003, y + h / 2 - 0.003, y + h / 2]
    outs = [-0.004, thick, thick, -0.004]
    c = part.v[:, [0, 2]].mean(0) if x0 is None else x0
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        d = np.array([math.sin(a), 0.0, -math.cos(a)])
        for (yy, o) in zip(ys, outs):
            yy = yy + tilt * d[2]
            p, _ = hit(part, np.array([c[0], yy, c[1]]) + d * 1.0, -d, 1.0)
            if p is None:
                p = np.array([c[0], yy, c[1]]) + d * 0.1
            V.append(p + d * o)
            U.append((a * 0.16, yy))
    for i in range(n):
        for j in range(3):
            q = i * 4 + j
            F.append((q, q + 4, q + 5, q + 1))
    V = np.array(V)
    n0 = np.cross(V[F[1][1]] - V[F[1][0]], V[F[1][2]] - V[F[1][0]])
    if n0.dot(V[F[1][0]] - np.array([c[0], y, c[1]])) < 0:
        F = [tuple(reversed(q)) for q in F]
    return Part(V, F, np.array(U))


# ------------------------------------------------------------------ the head

class Look:
    """What a person's head is like."""

    def __init__(self, **kw):
        self.skin = "#F0C3A0"
        self.jaw = 0.24         # how much narrower at the chin
        self.wide = 1.0
        self.long = 1.0
        self.chin = 0.0
        self.cheek = 0.4
        self.nose = "button"    # button, long, wide, hook, small
        self.eyes = "#5A3A22"
        self.eye = 1.0
        self.brow = None        # colour; None: the hair's
        self.brow_t = 1.0
        self.mood = 0.0         # brows: -1 cross .. 1 surprised
        self.lashes = False
        self.lips = None
        self.smile = 0.6
        self.blush = 0.35
        self.beard = None       # stubble, full, goatee, moustache, handlebar, long
        self.hair = "short"
        self.hair_c = "#4A2F1D"
        self.age = 0.0
        self.freckles = False
        self.ear = 1.0
        for k, v in kw.items():
            setattr(self, k, v)


def head_shape(L):
    hw, hh, hd = 0.152 * L.wide, 0.195 * L.long, 0.168

    def shape(D, P=None):
        x, y, f = D[:, 0], D[:, 1], -D[:, 2]
        t = np.clip(-y, 0, 1)
        k = 1 - L.jaw * t ** 1.6 - 0.05 * np.clip(y, 0, 1) ** 2
        X = x * hw * k * (1 + 0.06 * np.exp(-((np.abs(x) - 0.62) ** 2 + (y + 0.28) ** 2) / 0.07) * L.cheek * 2)
        Y = y * hh
        Z = f * hd * (1 - 0.1 * t ** 2 * (f > 0))
        # flat-ish face, round back of the head, a chin
        Z = np.where(f > 0, Z * (1 - 0.07 * f * (1 - np.abs(y))), Z * (1.0 + 0.1 * np.clip(y + 0.35, 0, 1)))
        Z += (0.012 + 0.012 * L.chin) * np.exp(-((x / 0.3) ** 2 + ((y + 0.86) / 0.2) ** 2)) * (f > -0.2)
        # the sockets
        Z -= 0.012 * np.exp(-(((np.abs(x) - 0.42) / 0.26) ** 2 + ((y - 0.07) / 0.2) ** 2)) * (f > 0.3)
        return np.stack([X, Y, -Z], 1)
    return shape


def head(F, L):
    """The skull and the face; returns the head Part (hair and hats look for its surface)."""
    shape = head_shape(L)
    F.base["skin"], F.base["hair"] = L.skin, L.hair_c
    D, U, faces = grid_dirs(48, 34)
    V = shape(D) + HEAD_C
    skin = np.tile(hexc(L.skin), (len(V), 1))
    x, y, f = D[:, 0], D[:, 1], -D[:, 2]
    warm = mixc(L.skin, "#E0573F", 0.42)
    k = L.blush * np.exp(-(((np.abs(x) - 0.55) / 0.2) ** 2 + ((y + 0.22) / 0.17) ** 2)) * (f > 0)
    skin = skin * (1 - k[:, None]) + warm * k[:, None]
    # under the brows and round the eyes it's a touch darker
    k = 0.22 * np.exp(-(((np.abs(x) - 0.4) / 0.22) ** 2 + ((y - 0.08) / 0.17) ** 2)) * (f > 0)
    skin = skin * (1 - k[:, None]) + mixc(L.skin, "#7A3E2A", 0.5) * k[:, None]
    if L.beard in ("stubble", "goatee"):
        k = 0.34 * ss(-0.12, -0.42, y) * ss(-0.35, 0.05, f)
        k *= 1 - 0.8 * np.exp(-((x / 0.22) ** 2 + ((y + 0.52) / 0.07) ** 2))
        skin = skin * (1 - k[:, None]) + hexc(L.hair_c) * k[:, None]
    part = Part(V, _outward(V, faces), U * 0.16)
    F.add(part, skin, SKIN, "Head", 0.62)
    # the neck
    F.add(loft([(0, 1.2, 0.012), (0, 1.27, 0.008), (0, 1.36, 0.0), (0, 1.42, -0.004)], [0.07, 0.062, 0.062, 0.07], [0.068, 0.06, 0.062, 0.07], 18, cap0=False, cap1=False),
          shade(L.skin, -0.05), SKIN, lambda v: [("Chest", 1 - ss(1.27, 1.33, v[:, 1])), ("Head", ss(1.27, 1.33, v[:, 1]))], 0.65)
    # ears
    for s in (-1, 1):
        p, _ = hit(part, (s * 0.5, 1.495, 0.012), (-s, 0, 0))
        R = rot((0, 1, 0), s * 0.35) @ rot((0, 0, 1), -s * 0.12)
        e = 0.95 * L.ear
        F.add(ball(p + (s * 0.008, 0, 0), (0.014 * e, 0.036 * e, 0.024 * e), 14, 9, R), mixc(L.skin, "#D9705A", 0.12) * np.ones((15 * 10, 3)), SKIN, "Head", 0.62)
        F.add(ball(p + (s * 0.017, 0.001, -0.004), (0.007 * e, 0.024 * e, 0.014 * e), 10, 6, R), shade(L.skin, -0.28), SKIN, "Head", 0.7)
    # eyes: the balls, irises and pupils that look about, lids that blink
    ex, ey, er = 0.0585, 1.512, 0.0415 * L.eye
    c0 = AT["Lids"]
    for s in (-1, 1):
        p, _ = front_of(part, s * ex, ey)
        c = np.array([s * ex, ey, p[2] + er * 0.52])
        F.add(ball(c, er, 22, 14), "#FCFAF4", EYE, "Head", 0.12)
        toe = rot((0, 1, 0), s * 0.055) @ rot((1, 0, 0), -0.03)
        def cap(r0, r1, out, col0, col1, n=20, rings=3):
            V, F2, C = [], [], []
            for i in range(rings + 1):
                a = math.asin(min(1.0, (r0 + (r1 - r0) * i / rings) / er))
                for j in range(n + 1):
                    b = 2 * math.pi * j / n
                    d = np.array([math.sin(a) * math.sin(b), math.sin(a) * math.cos(b), -math.cos(a)])
                    V.append(c + (toe @ d) * (er + out))
                    C.append(mixc(col0, col1, (i / rings) ** 1.5))
            for i in range(rings):
                for j in range(n):
                    q = i * (n + 1) + j
                    F2.append((q, q + 1, q + n + 2, q + n + 1))
            V = np.array(V)
            nn = np.cross(V[F2[-1][1]] - V[F2[-1][0]], V[F2[-1][2]] - V[F2[-1][0]])
            if nn[2] > 0:
                F2 = [tuple(reversed(q)) for q in F2]
            return Part(V, F2, V[:, :2]), np.array(C)
        ir = er * 0.56
        q, col = cap(0.0, ir, 0.0006, shade(L.eyes, 0.25), L.eyes)
        F.add(q, col, EYE, "Look", 0.1)
        q, col = cap(ir, ir * 1.12, 0.0004, shade(L.eyes, -0.65), "#1B1512", rings=1)
        F.add(q, col, EYE, "Look", 0.1)
        q, col = cap(0.0, ir * 0.52, 0.0013, "#0B0908", "#0B0908", rings=2)
        F.add(q, col, EYE, "Look", 0.08)
        g = c + (toe @ np.array([-0.3, 0.36, -0.884])) * (er + 0.0016)
        F.add(ball(g, er * 0.12, 8, 5), "#FFFFFF", EYE, "Look", 0.05)
        # the lids: a shell round the top of the ball, and a thinner one below
        lid = mixc(L.skin, "#B8674F", 0.18)
        droop = 0.10 + 0.28 * L.age + (0.12 if L.mood < -0.3 else 0.0)
        for (up, a0, R2) in ((True, math.radians(68 - 52 * droop), er + 0.0028), (False, math.radians(56), er + 0.0024)):
            V, F2 = [], []
            m, n = 7, 18
            for i in range(m + 1):
                for j in range(n + 1):
                    az = math.pi * (j / n)            # from the outer corner to the inner one
                    el = a0 + (math.pi * 0.62 - a0 + 0.5) * i / m
                    d = np.array([math.cos(az) , math.sin(el) * math.sin(az), -math.cos(el) * math.sin(az)])
                    if not up:
                        d[1] = -d[1]
                    tilt = rot((0, 0, 1), -s * (0.1 + 0.08 * L.mood) * (1 if up else -0.4))
                    V.append(c + (tilt @ d) * R2)
            for i in range(m):
                for j in range(n):
                    q0 = i * (n + 1) + j
                    F2.append((q0, q0 + 1, q0 + n + 2, q0 + n + 1))
            V = np.array(V)
            mid = F2[(m // 2) * n + n // 2]
            nn = np.cross(V[mid[1]] - V[mid[0]], V[mid[2]] - V[mid[0]])
            if nn.dot(V[mid[0]] - c) < 0:
                F2 = [tuple(reversed(q)) for q in F2]
            F.add(Part(V, F2, V[:, :2]), lid * np.ones((len(V), 3)), SKIN, "Lids" if up else "Head", 0.55)
            if up:
                rim = V[: n + 1]
                sel = rim[2:-2]
                ln = "#2A1A14" if L.lashes else shade(L.skin, -0.55)
                F.add(loft(sel, 0.0019 if not L.lashes else 0.0032, 0.0019 if not L.lashes else 0.0028, 6), ln, HAIR, "Lids", 0.6)
                if L.lashes:
                    o = rim[2] if (rim[2] - rim[-3])[0] * s > 0 else rim[-3]
                    for (dx, dy) in ((0.012, 0.007), (0.010, 0.012), (0.006, 0.014)):
                        F.add(strand([o, o + (s * dx * 0.5, dy * 0.3, -0.004), o + (s * dx, dy, -0.004)], 0.0036, 0.003, 4, 5), ln, HAIR, "Lids", 0.6)
    # eyebrows
    bc = L.brow if L.brow is not None else shade(L.hair_c, -0.25)
    for s in (-1, 1):
        pts = []
        for (u, dy) in ((0.024, -0.004 + 0.012 * L.mood), (0.05, 0.010), (0.078, 0.008), (0.099, -0.006 - 0.004 * L.mood)):
            p, nrm = front_of(part, s * u, ey + 0.052 + dy + 0.006 * L.mood, out=0.003)
            pts.append(p)
        F.add(strand(pts, 0.017 * L.brow_t, 0.010 * L.brow_t, 9, 8, tip=0.35, root=0.7), bc, HAIR, "Head", 0.85)
    _nose(F, L, part)
    _mouth(F, L, part)
    if L.freckles:
        r = np.random.default_rng(3)
        for k in range(16):
            s = 1 if k % 2 else -1
            p, nrm = front_of(part, s * r.uniform(0.03, 0.085), 1.455 + r.uniform(-0.012, 0.02), out=0.0)
            F.add(ball(p, (0.0026, 0.0026, 0.0012), 6, 4), shade(L.skin, -0.3), SKIN, "Head", 0.7)
    _beard(F, L, part)
    return part


def _nose(F, L, part):
    sk = mixc(L.skin, "#D9604A", 0.16)
    p, _ = front_of(part, 0, 1.452)
    z = p[2]
    if L.nose == "button":
        F.add(ball((0, 1.452, z - 0.012), (0.022, 0.019, 0.022), 16, 10), sk * np.ones((17 * 11, 3)), SKIN, "Head", 0.5)
        return
    if L.nose == "small":
        F.add(ball((0, 1.452, z - 0.008), (0.016, 0.014, 0.018), 14, 9), sk * np.ones((15 * 10, 3)), SKIN, "Head", 0.5)
        return
    W, D, H = {"long": (0.017, 0.046, 0.072), "wide": (0.029, 0.03, 0.05), "hook": (0.018, 0.05, 0.08)}[L.nose]
    top, _ = front_of(part, 0, 1.452 + H)
    pts = [top + (0, 0, 0.006), (0, 1.452 + H * 0.45, z - D * (0.62 if L.nose != "hook" else 0.95)), (0, 1.452 - 0.002, z - D * 0.85), (0, 1.452 - 0.010, z - D * 0.35)]
    path = bezier(pts, 9)
    F.add(loft(path, [W * k for k in (0.42, 0.46, 0.52, 0.62, 0.75, 0.9, 1.0, 1.0, 0.8)], [W * k for k in (0.5, 0.55, 0.62, 0.72, 0.85, 0.98, 1.05, 1.0, 0.8)], 14), sk * np.ones(((9 + 8) * 15, 3)), SKIN, "Head", 0.5)
    for s in (-1, 1):
        F.add(ball((s * W * 0.8, 1.449, z - D * 0.32), (W * 0.52, W * 0.46, W * 0.6), 10, 7), sk * np.ones((11 * 8, 3)), SKIN, "Head", 0.5)


def _mouth(F, L, part):
    y0 = 1.404
    w = 0.05
    n = 11
    def curve(k, out=0.0, wd=w, dy=0.0):
        u = -1 + 2 * k / (n - 1)
        y = y0 + dy + L.smile * 0.022 * (u * u) - 0.004
        p, nrm = front_of(part, u * wd, y, out=out)
        return p
    if L.lips:
        up = np.array([curve(k, 0.0015, w * 0.86) for k in range(n)])
        s = np.linspace(-1, 1, n)
        F.add(loft(up + np.outer(0.004 * (1 - s ** 2) , (0, 1, 0)), 0.0075 * (1 - s ** 2) ** 0.5 + 0.0012, 0.005 * (1 - s ** 2) ** 0.5 + 0.001, 8), L.lips, SKIN, "Head", 0.35)
        F.add(loft(up - np.outer(0.006 * (1 - s ** 2), (0, 1, 0)), 0.0088 * (1 - s ** 2) ** 0.5 + 0.0012, 0.006 * (1 - s ** 2) ** 0.5 + 0.001, 8), shade(L.lips, 0.08), SKIN, "Head", 0.32)
    line = np.array([curve(k, 0.0006) for k in range(n)])
    F.add(loft(line, 0.0026, 0.0024, 6), shade(L.lips, -0.5) if L.lips else mixc(L.skin, "#5A1E18", 0.72) * np.ones(((n + 8) * 7, 3)), SKIN, "Head", 0.7)
    for s in (-1, 1):   # the corners tuck in
        p = curve(0 if s < 0 else n - 1, 0.0004)
        F.add(ball(p, (0.0045, 0.0055, 0.003), 8, 6), mixc(L.skin, "#7A2E22", 0.5) * np.ones((9 * 7, 3)), SKIN, "Head", 0.7)
    # what shows when it opens (the bone keeps it shut)
    c = curve(n // 2, 0.0)
    F.add(ball(c + (0, -0.002, 0.004), (w * 0.62, 0.03, 0.009), 18, 10), "#5A1A1C", EYE, "Mouth", 0.5)
    F.add(ball(c + (0, -0.014, 0.0), (w * 0.4, 0.013, 0.008), 12, 7), "#D86A68", EYE, "Mouth", 0.4)
    F.add(rbox(c + (0, 0.017, 0.0), (w * 0.86, 0.011, 0.012), 0.004), "#FBF7EC", EYE, "Mouth", 0.2)


def _beard(F, L, part):
    if L.beard in (None, "stubble"):
        return
    c = shade(L.hair_c, -0.08)
    if L.beard in ("moustache", "handlebar", "full", "long", "goatee"):
        for s in (-1, 1):
            q = [front_of(part, s * x, y, out=o)[0] for (x, y, o) in ((0.002, 1.429, 0.008), (0.028, 1.428, 0.012), (0.056, 1.416, 0.008), (0.066, 1.4 if L.beard != "handlebar" else 1.418, 0.004))]
            if L.beard == "handlebar":
                q.append(q[-1] + (s * 0.022, 0.03, -0.008))
            F.add(strand(q, 0.026, 0.02, 11, 9, tip=0.25, root=0.8), c, HAIR, "Head", 0.85)
    if L.beard == "goatee":
        F.add(ball(front_of(part, 0, 1.335, out=0.004)[0], (0.026, 0.034, 0.018), 12, 8), c, HAIR, "Head", 0.85)
    if L.beard in ("full", "long"):
        shape = head_shape(L)
        D, U, faces = grid_dirs(48, 34)
        V0 = shape(D)
        x, y, f = D[:, 0], D[:, 1], -D[:, 2]
        line = 0.02 - 0.50 * ss(0.25, 0.85, f)      # up to the ears at the sides, below the mouth in front
        t = ss(0.0, 0.16, line - y) * ss(-0.15, 0.2, f)
        grow = 0.026 if L.beard == "full" else 0.05
        lump = 0.004 * np.sin(np.arctan2(x, f) * 17 + y * 6)
        off = -0.006 + t * (grow * (0.7 + 0.5 * np.clip(-y, 0, 1)) + lump + 0.006)
        P = V0 + D * off[:, None]
        if L.beard == "long":
            down = ss(-0.45, -0.95, y) * ss(0.0, 0.6, f)
            P[:, 1] -= 0.13 * down
            P[:, 2] -= 0.02 * down
        F.add(Part(P + HEAD_C, _outward(P, faces), U * 0.16), c, HAIR, "Head", 0.9)


# ------------------------------------------------------------------ hair

def _az(x, f):
    return np.abs(np.arctan2(x, f)) * 180 / math.pi     # 0 in front, 180 behind


def _hairline(az, front=0.52, temple=0.36, ear=0.05, nape=-0.52):
    return np.interp(az, [0, 38, 62, 82, 104, 135, 180], [front, front - 0.05, temple, ear + 0.05, ear - 0.32, nape + 0.05, nape])


def cap_of_hair(F, L, thick, line, colour=None, waves=None, lift=None, stuff=HAIR, out=0.0):
    """Hair that lies on the skull: `thick(D)` metres where y is above the line."""
    shape = head_shape(L)
    D, U, faces = grid_dirs(56, 36)
    x, y, f = D[:, 0], D[:, 1], -D[:, 2]
    az = _az(x, f)
    h = y - (line(az) if callable(line) else line)
    t = np.clip(h / 0.13, -1, 1)
    e = np.where(t > 0, np.sqrt(np.clip(t * (2 - t), 0, 1)), t * 1.5)
    T = thick(D) if callable(thick) else np.full(len(D), thick)
    w = waves(D) if waves is not None else 0.0
    off = np.where(e > 0, e * T + w * e, e * 0.012) + out * (e > 0)
    P = shape(D) + D * off[:, None]
    if lift is not None:
        P = lift(D, P, np.clip(e, 0, 1))
    c = colour or L.hair_c
    col = np.tile(hexc(c), (len(P), 1))
    if waves is not None:   # lighter on the ridges
        k = np.clip(np.asarray(w) / (np.abs(w).max() + 1e-6), -1, 1) * 0.16
        col = np.clip(col * (1 + k[:, None]), 0, 1)
    return F.add(Part(P + HEAD_C, _outward(P, faces), U * 0.17), col, stuff, "Head", 0.75)


def combed(k=26, amp=0.0035, turn=5.0, seed=0.0):
    return lambda D: amp * (np.sin(np.arctan2(D[:, 0], -D[:, 2]) * k + D[:, 1] * turn + seed) + 0.5 * np.sin(np.arctan2(D[:, 0], -D[:, 2]) * k * 1.7 - D[:, 1] * turn * 2 + seed * 2))


def hair(F, L, part, under=False):
    """`under`: there's a hat on: only what shows below it."""
    s = L.hair
    c = L.hair_c
    r = np.random.default_rng(abs(hash(s)) % 1000 if False else len(s) * 7 + 1)
    line = lambda az: _hairline(az)
    if s == "bald":
        return
    if s == "sides":      # what's left of it
        cap_of_hair(F, L, lambda D: 0.022 * ss(0.62, 0.36, D[:, 1]), lambda az: np.interp(az, [0, 55, 70, 90, 110, 180], [9, 9, 0.3, 0.0, -0.3, -0.48]), waves=combed(30, 0.003))
        return
    if s == "buzz":
        cap_of_hair(F, L, 0.008, line)
        return
    if s == "short":
        cap_of_hair(F, L, lambda D: 0.016 + 0.018 * np.clip(D[:, 1], 0, 1), line, waves=combed())
        if not under:
            for k in range(9):
                a = math.radians(-46 + k * 11.5)
                o = HEAD_C + np.array([math.sin(a) * 0.115, 0.172, -math.cos(a) * 0.09])
                q = HEAD_C + np.array([math.sin(a) * 0.152 + 0.012, 0.128 + 0.012 * (k % 2), -math.cos(a) * 0.176])
                F.add(strand([o + (0, 0.02, 0.03), o + (0, 0.038, -0.02), q], 0.05, 0.026, 8, 8), shade(c, 0.06 if k % 2 else -0.05), HAIR, "Head", 0.75)
        return
    if s == "side":       # a parting, combed across
        cap_of_hair(F, L, lambda D: 0.018 + 0.026 * np.clip(D[:, 1], 0, 1) * (1 + 0.5 * np.tanh((D[:, 0] + 0.3) * 6)), line, waves=combed(22, 0.003, 9.0))
        if not under:
            for k in range(8):
                z = -0.148 + k * 0.034
                o = HEAD_C + np.array([-0.066, 0.172 - 0.05 * (k == 0), z])
                F.add(strand([o, o + (0.05, 0.075 - 0.006 * k, -0.012), o + (0.15, 0.035, 0.0), o + (0.212, -0.075, 0.012)], 0.062, 0.028, 11, 8, front=(0, 1, 0)),
                      shade(c, 0.07 if k % 2 else -0.04), HAIR, "Head", 0.7)
        return
    if s == "quiff":
        cap_of_hair(F, L, lambda D: 0.012 + 0.02 * np.clip(D[:, 1], 0, 1), line, waves=combed(30, 0.002))
        if not under:
            for k in range(9):
                x = -0.096 + k * 0.024
                o = HEAD_C + np.array([x, 0.13 - 1.6 * x * x, -0.128 + 2.2 * x * x])
                F.add(strand([o, o + (0, 0.075, -0.055), o + (0.012, 0.14, -0.01), o + (0.02, 0.09, 0.11), o + (0.01, 0.035, 0.2)], 0.046, 0.044, 12, 9, tip=0.3), shade(c, 0.08 if k % 2 else -0.05), HAIR, "Head", 0.6)
        return
    if s in ("curly", "afro", "granny"):
        big = {"curly": (0.028, 0.030, 120), "afro": (0.062, 0.034, 210), "granny": (0.034, 0.033, 130)}[s]
        ln = (lambda az: _hairline(az, 0.5, 0.34, 0.1, -0.35)) if s != "afro" else (lambda az: _hairline(az, 0.48, 0.3, 0.0, -0.4))
        cap_of_hair(F, L, big[0], ln)
        shape = head_shape(L)
        k = 0
        i = 0
        N = int(big[2] * 1.9)
        while i < N:
            i += 1
            yy = 1 - 2 * (i - 0.5) / N
            a = i * 2.399963
            rr = math.sqrt(max(0.0, 1 - yy * yy))
            D = np.array([[rr * math.sin(a), yy, -rr * math.cos(a)]])
            if yy < ln(_az(D[:, 0], -D[:, 2]))[0] + 0.05 or (under and yy > 0.3):
                continue
            p = shape(D)[0] + D[0] * (big[0] * r.uniform(0.75, 1.05)) + HEAD_C
            F.add(ball(p, big[1] * r.uniform(0.7, 1.1), 9, 6), shade(c, r.uniform(-0.12, 0.1)), HAIR, "Head", 0.85)
            k += 1
        return
    if s == "mohawk":
        cap_of_hair(F, L, 0.005, line)
        if not under:
            for k in range(9):
                a = math.radians(-58 + k * 24)
                d = np.array([0, math.cos(a), math.sin(a)])
                o = HEAD_C + d * (0.165, 0.185, 0.165)
                F.add(strand([o - d * 0.02, o + d * 0.07 + (0, 0, 0.01), o + d * 0.17 + (0.006 * (-1) ** k, 0, 0.04)], 0.036, 0.09, 8, 9, tip=0.06, root=0.9), shade(c, 0.1 if k % 2 else -0.05), HAIR, "Head", 0.7)
        return
    # the long ones: locks that run from the crown over the skull and hang
    smooth = combed(24, 0.0028, 3.0)
    if s in ("bob", "long", "wavy", "karen"):
        cap_of_hair(F, L, lambda D: 0.02 + 0.014 * np.clip(D[:, 1], 0, 1), lambda az: _hairline(az, 0.5, 0.3, 0.0, -0.5), waves=smooth)
        drop = {"bob": 1.375, "long": 1.13, "wavy": 1.17, "karen": 1.36}[s]
        n = 21
        for k in range(n):
            a = math.radians(48 + (360 - 96) * k / (n - 1))
            x, f = math.sin(a), math.cos(a)
            up = HEAD_C + np.array([x * 0.06, 0.196 if not under else 0.1, -f * 0.05 + 0.01])
            mid = HEAD_C + np.array([x * 0.205, 0.10, -f * 0.21 + 0.004])
            ear = HEAD_C + np.array([x * 0.188, -0.03, -f * 0.196 + 0.008])
            y1 = drop + 0.012 * ((k * 5) % 3 - 1)
            if s == "karen":
                y1 += 0.05 * (1 - abs(a - math.pi) / math.pi * 1.6) + (0.03 if x > 0 else -0.02)
            r1 = 0.158 if s in ("bob", "karen") else 0.175
            end = np.array([x * r1, y1, -f * r1 * 0.95 + 0.012])
            pts = [up, mid, ear, end + (0, 0.05, 0), end * (1, 1, 1) + (-x * 0.028, 0, f * 0.028) if s in ("bob", "karen") else end]
            if s == "wavy":
                w = 0.02 * (-1) ** k
                pts = [up, mid, ear + (w, 0, w), ear * (1, 0, 1) + (0, (ear[1] + y1) / 2, 0) - (w * 2, 0, w * 2), end + (w, 0.03, 0), end]
            F.add(strand(pts, 0.062, 0.03, 15, 8, front=(x, 0, -f), tip=0.35), shade(c, (0.07, -0.05, 0.02)[k % 3]), HAIR,
                  (lambda v: [("Head", 1.0 - 0.0 * v[:, 1])]) if y1 > 1.25 else (lambda v: [("Head", ss(1.12, 1.34, v[:, 1])), ("Chest", 1 - ss(1.12, 1.34, v[:, 1]))]), 0.68)
        if not under:   # a fringe, swept to the side
            for k in range(7):
                x = -0.10 + k * 0.03
                o = HEAD_C + np.array([x * 0.4 - 0.03, 0.198, -0.06])
                e = HEAD_C + np.array([x * 1.25 + 0.03, 0.088 - 0.5 * abs(x) + 0.008 * (k % 2), -0.152 + 2.4 * x * x])
                F.add(strand([o, (o + e) / 2 + (0, 0.048, -0.05), e + (0, 0.02, -0.012), e], 0.052, 0.024, 9, 8, tip=0.3), shade(c, 0.07 if k % 2 else -0.04), HAIR, "Head", 0.68)
        return
    if s in ("bun", "pony", "pigtails", "topknot"):
        cap_of_hair(F, L, lambda D: 0.016 + 0.012 * np.clip(D[:, 1], 0, 1), lambda az: _hairline(az, 0.5, 0.32, 0.02, -0.5), waves=combed(34, 0.0026, -8.0))
        if s in ("bun", "topknot"):
            o = HEAD_C + (np.array([0, 0.10, 0.19]) if s == "bun" else np.array([0, 0.25, 0.03]))
            if not (under and s == "topknot"):
                F.add(ball(o, (0.075, 0.07, 0.066) if s == "bun" else (0.05, 0.05, 0.05), 24, 14,
                      deform=lambda D, P: P * (1 + 0.05 * np.sin(np.arctan2(D[:, 0], D[:, 1]) * 5 + 9 * D[:, 2]))[:, None]), shade(c, 0.04), HAIR, "Head", 0.75)
                F.add(ring(o - (0, 0.02, 0.05) if s == "bun" else o - (0, 0.045, 0), (0, 0.4, 1) if s == "bun" else (0, 1, 0), 0.036, 0.011, 18, 7), "#D94F5C", CLOTH, "Head", 0.8)
        elif s == "pony":
            o = HEAD_C + np.array([0, 0.09, 0.185])
            F.add(ring(o, (0, -0.1, 1), 0.026, 0.012, 16, 7), "#F2C14E", CLOTH, "Head", 0.8)
            for k in range(5):
                x = (k - 2) * 0.013
                F.add(strand([o, o + (x, 0.03, 0.07), o + (x * 2.4, -0.09, 0.10), o + (x * 1.5 + 0.01 * (-1) ** k, -0.24, 0.075)], 0.044, 0.044, 12, 8, tip=0.12), shade(c, 0.07 if k % 2 else -0.04), HAIR, "Head", 0.7)
        else:
            for sx in (-1, 1):
                o = HEAD_C + np.array([sx * 0.15, 0.06, 0.05])
                F.add(ring(o + (sx * 0.012, 0, 0), (1, 0.1, 0), 0.022, 0.011, 16, 7), "#F2C14E", CLOTH, "Head", 0.8)
                for k in range(4):
                    a = k * math.pi / 2
                    dx, dz = 0.014 * math.cos(a), 0.014 * math.sin(a)
                    F.add(strand([o, o + (sx * 0.06 + dx, 0.03 + dz, dz), o + (sx * 0.085 + dx, -0.06, dz * 2), o + (sx * 0.06, -0.16, dz)], 0.04, 0.036, 10, 8, tip=0.15), shade(c, 0.07 if k % 2 else -0.04), HAIR, "Head", 0.7)
        if not under:
            for k in range(5):
                x = -0.07 + k * 0.035
                o = HEAD_C + np.array([x * 0.6, 0.19, -0.075])
                e = HEAD_C + np.array([x * 1.5, 0.105 - 0.9 * abs(x), -0.15 + 2.0 * x * x])
                F.add(strand([o, (o + e) / 2 + (0, 0.035, -0.04), e], 0.05, 0.02, 8, 8, tip=0.3), shade(c, 0.06 if k % 2 else -0.03), HAIR, "Head", 0.72)


# ------------------------------------------------------------------ hats and what goes on a face

def dome(L, out, lo, F, colour, stuff, rough, slot=0, tall=1.0, back=0.0, n=40, weight="Head", pattern=NONE, second="#FFFFFF"):
    shape = head_shape(L)
    D, U, faces = grid_dirs(n, 14, lo, 1.0)
    P = shape(D) + D * out
    P[:, 1] = np.where(P[:, 1] > 0, P[:, 1] * tall, P[:, 1])
    y0 = P[: n + 1, 1].mean()
    inner = P[: n + 1] * (0.94, 1.0, 0.94)
    V = np.concatenate([P, inner])
    m = len(P)
    faces = _outward(np.concatenate([P, [[0, y0, 0]]]), faces) if False else faces
    # make them look outwards
    q = faces[len(faces) // 2]
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]).dot(V[q[0]] - (0, 0.05, 0)) < 0:
        faces = [tuple(reversed(k)) for k in faces]
    rim = []
    for j in range(n):
        rim.append((m + j, j, j + 1, m + j + 1))
    q = rim[0]
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])[1] > 0:
        rim = [tuple(reversed(k)) for k in rim]
    V = V + HEAD_C + (0, 0, back)
    return F.add(Part(V, faces + rim, np.concatenate([U * 0.18, U[: n + 1] * 0.18])), colour, stuff, weight, rough, slot, pattern, second)


def brim(F, y, inner, width, colour, stuff=CLOTH, curl=0.0, n=44, thick=0.006, only=None, droop=0.0, z=0.0, rough=0.8, slot=0):
    """A hat's brim: `inner` = (rx, rz) of the hole, `width` a number or a function of the angle
    (0 in front). `only`: half the angle it spans (a peak)."""
    V, U, faces = [], [], []
    span = math.pi if only is None else only
    m = 5
    for i in range(n + 1):
        a = -span + 2 * span * i / n
        d = np.array([math.sin(a), 0, -math.cos(a)])
        w = width(a) if callable(width) else width
        for (sg, ks) in ((1, range(m + 1)), (-1, range(m, -1, -1))):
            for k in ks:
                t = k / m
                rx, rz = inner[0] + w * t, inner[1] + w * t
                yy = y + curl * t * t * abs(math.sin(a)) ** 2 - droop * t * t + sg * thick * 0.5 * (1 - 0.6 * t)
                V.append((d[0] * rx, yy, d[2] * rz + z))
                U.append((a * 0.16, t * w))
    L2 = 2 * (m + 1)
    for i in range(n):
        for k in range(L2):
            q, q2 = i * L2 + k, i * L2 + (k + 1) % L2
            faces.append((q, q + L2, q2 + L2, q2))
    V = np.array(V)
    if only is not None:
        faces.append(tuple(range(0, L2)))
        faces.append(tuple(range(n * L2, n * L2 + L2))[::-1])
    return F.add(Part(V, _outward(V, faces), np.array(U)), colour, stuff, "Head", rough, slot)


def lathe(prof, c=(0, 0, 0), n=32, oval=1.0):
    """[(radius, y), ...] spun round; closed at the ends if the radius gets to nothing."""
    V, U, faces = [], [], []
    run = 0.0
    for i, (r, y) in enumerate(prof):
        if i:
            run += math.hypot(r - prof[i - 1][0], y - prof[i - 1][1])
        for j in range(n + 1):
            a = 2 * math.pi * j / n + math.pi
            V.append((math.sin(a) * r, y, -math.cos(a) * r * oval))
            U.append((j / n * 2 * math.pi * max(r, 0.03), run))
    for i in range(len(prof) - 1):
        for j in range(n):
            q = i * (n + 1) + j
            faces.append((q, q + 1, q + n + 2, q + n + 1))
    V = np.array(V)
    return Part(V + np.asarray(c, float), _outward(V, faces), np.array(U))


def tilted(part, R, about):
    part.v = (part.v - about) @ np.asarray(R).T + about
    return part


def hat(F, L, kind, colour, second=None):
    n = len(F.v)
    _hat(F, L, kind, colour, second)
    up, tip = {"headband": (0.004, 0.0), "headphones": (0.0, 0.0), "helmet": (0.012, 0.04), "scarf": (0.0, 0.0), "beret": (0.0, 0.05)}.get(kind, (0.016, 0.075))
    R = rot((1, 0, 0), tip)
    for i in range(n, len(F.v)):
        F.v[i] = (F.v[i] - HEAD_C) @ R.T + HEAD_C + (0, up, 0)


def _hat(F, L, kind, colour, second=None):
    second = second or shade(colour, -0.35)
    top = HEAD_C[1]
    if kind in ("cap", "capback"):
        dome(L, 0.030, 0.30, F, colour, CLOTH, 0.85, TOP if colour == "tint" else 0)
        z = 1 if kind == "capback" else -1
        def w(a):
            return 0.105 * (1 - (a / 1.05) ** 4 * 0.55)
        b = brim(F, top + 0.066, (0.168, 0.186), w, second, CLOTH, only=1.02, droop=0.022, thick=0.009)
        if kind == "capback":
            b.v[:, 2] *= -1
            b.f[:] = [tuple(reversed(q)) for q in b.f]
        F.add(ball((0, top + 0.232, 0.004), (0.014, 0.008, 0.014), 12, 6), second, CLOTH, "Head", 0.8)
        for k in range(3):   # the seams
            a = k * math.pi / 3
            pts = []
            shape = head_shape(L)
            for e in np.linspace(math.radians(20), math.radians(160), 18):
                d = np.array([[math.cos(e) * math.sin(a), math.sin(e), -math.cos(e) * math.cos(a)]])
                pts.append(shape(d)[0] + d[0] * 0.0305 + HEAD_C)
            F.add(loft(pts, 0.0016, 0.0016, 5), shade(colour, -0.25), CLOTH, "Head", 0.9)
        return
    if kind == "beanie":
        dome(L, 0.034, 0.22, F, colour, KNIT, 0.95, tall=1.1)
        F.add(loft([(0, top + 0.03, 0), (0, top + 0.05, 0), (0, top + 0.085, 0), (0, top + 0.1, 0)], [0.186, 0.194, 0.192, 0.18], [0.205, 0.213, 0.211, 0.198], 40, cap0=False, cap1=False,
                   bulge=lambda k, a: 0.003 * math.sin(a * 30)), second, KNIT, "Head", 0.95)
        F.add(ball((0, top + 0.27, 0), 0.042, 16, 10, deform=lambda D, P: P * (1 + 0.12 * np.sin(D[:, 0] * 17) * np.sin(D[:, 1] * 15) * np.sin(D[:, 2] * 16))[:, None]), second, KNIT, "Head", 1.0)
        return
    if kind == "hardhat":
        dome(L, 0.036, 0.26, F, colour, PLAIN, 0.35, tall=1.08)
        brim(F, top + 0.052, (0.176, 0.196), lambda a: 0.026 + 0.05 * max(0.0, math.cos(a)) ** 2, colour, PLAIN, thick=0.008, rough=0.35)
        shape = head_shape(L)
        for x in (-0.05, 0.0, 0.05):
            pts = []
            for e in np.linspace(math.radians(32), math.radians(150), 16):
                d = np.array([[x * 1.6, math.sin(e), -math.cos(e)]])
                d /= np.linalg.norm(d)
                q = shape(d)[0] + d[0] * 0.036
                q[1] *= 1.08
                pts.append(q + HEAD_C)
            F.add(loft(pts, 0.012, 0.007, 8), colour, PLAIN, "Head", 0.35)
        return
    if kind == "toque":     # a cook's
        F.add(loft([(0, top + 0.055, 0.004), (0, top + 0.1, 0.004), (0, top + 0.16, 0.004)], [0.176, 0.178, 0.178], [0.194, 0.196, 0.196], 40, cap0=False, cap1=False), colour, CLOTH, "Head", 0.9)
        F.add(loft([(0, top + 0.15, 0.004), (0, top + 0.2, 0.006), (0.006, top + 0.27, 0.012), (0.014, top + 0.33, 0.02), (0.02, top + 0.36, 0.026)], [0.17, 0.2, 0.225, 0.2, 0.12], [0.188, 0.215, 0.235, 0.205, 0.12], 48,
                   bulge=lambda k, a: 0.007 * math.sin(a * 12) * (k / 4)), colour, CLOTH, "Head", 0.95)
        return
    if kind in ("fedora", "straw", "bowler", "cowboy", "sunhat", "boater", "bucket"):
        stuff = {"straw": KNIT, "sunhat": KNIT, "boater": KNIT}.get(kind, CLOTH)
        p = {"fedora": [(0.172, 0.05), (0.172, 0.14), (0.162, 0.20), (0.142, 0.246), (0.08, 0.252), (0, 0.244)],
             "straw": [(0.172, 0.05), (0.172, 0.13), (0.158, 0.19), (0.115, 0.23), (0, 0.244)],
             "bowler": [(0.172, 0.05), (0.178, 0.11), (0.170, 0.17), (0.138, 0.222), (0.075, 0.25), (0, 0.256)],
             "cowboy": [(0.172, 0.05), (0.174, 0.14), (0.164, 0.22), (0.138, 0.272), (0.07, 0.268), (0, 0.252)],
             "sunhat": [(0.174, 0.05), (0.174, 0.13), (0.160, 0.19), (0.115, 0.23), (0, 0.244)],
             "boater": [(0.174, 0.05), (0.174, 0.212), (0.166, 0.22), (0, 0.22)],
             "bucket": [(0.180, 0.04), (0.176, 0.16), (0.168, 0.214), (0.155, 0.228), (0, 0.23)]}[kind]
        lp = lathe([(r, top + y) for r, y in p], n=40, oval=1.09)
        if kind in ("fedora", "cowboy"):   # pinched
            d = np.exp(-((lp.v[:, 0] / 0.05) ** 2)) * ss(top + 0.16, top + 0.25, lp.v[:, 1]) * 0.024
            lp.v[:, 1] -= d
            sx = 1 - 0.16 * ss(top + 0.1, top + 0.2, lp.v[:, 1]) * ss(0.02, -0.12, lp.v[:, 2])
            lp.v[:, 0] *= sx
        F.add(lp, colour, stuff, "Head", 0.9)
        w, curl, droop = {"fedora": (0.062, 0.02, 0.006), "straw": (0.10, 0.02, 0.02), "bowler": (0.045, 0.028, 0.0), "cowboy": (0.10, 0.075, 0.0),
                          "sunhat": (0.17, 0.0, 0.05), "boater": (0.06, 0.0, 0.0), "bucket": (0.06, 0.0, 0.045)}[kind]
        brim(F, top + 0.05, (0.166, 0.182), w, colour, stuff, curl=curl, droop=droop)
        F.add(loft([(0, top + 0.055, 0), (0, top + 0.09, 0)], [0.1765, 0.1755], [0.1925, 0.1915], 40, cap0=False, cap1=False), second, CLOTH, "Head", 0.7)
        return
    if kind in ("peaked", "conductor", "pilot"):
        F.add(lathe([(0.172, top + 0.052), (0.174, top + 0.1), (0.2, top + 0.158), (0.214, top + 0.185), (0.202, top + 0.204), (0.1, top + 0.22), (0, top + 0.224)] if kind != "conductor" else
                    [(0.174, top + 0.052), (0.174, top + 0.19), (0.170, top + 0.21), (0.155, top + 0.218), (0, top + 0.22)], n=40, oval=1.08), colour, CLOTH, "Head", 0.8)
        F.add(loft([(0, top + 0.06, 0), (0, top + 0.092, 0)], [0.1765, 0.1775], [0.1895, 0.1905], 40, cap0=False, cap1=False), second, CLOTH, "Head", 0.6)
        brim(F, top + 0.058, (0.168, 0.182), lambda a: 0.062 * (1 - (a / 1.05) ** 4 * 0.6), "#15161A", PLAIN, only=1.0, droop=0.026, thick=0.006, rough=0.2)
        F.add(ball((0, top + 0.128, -0.204), (0.022, 0.024, 0.008), 14, 8), "#E8C24A", METAL, "Head", 0.3)
        return
    if kind == "beret":
        b = ball((0.03, top + 0.165, 0.01), (0.2, 0.058, 0.205), 32, 14)
        F.add(tilted(b, rot((0, 0, 1), -0.22), HEAD_C), colour, CLOTH, "Head", 0.95)
        F.add(tilted(ball((0.03, top + 0.226, 0.01), (0.006, 0.014, 0.006), 8, 6), rot((0, 0, 1), -0.22), HEAD_C), colour, CLOTH, "Head", 0.95)
        return
    if kind == "helmet":
        dome(L, 0.045, 0.12, F, colour, PLAIN, 0.3, tall=1.03)
        for x in (-0.075, 0.0, 0.075):
            pts = []
            shape = head_shape(L)
            for e in np.linspace(math.radians(40), math.radians(140), 12):
                d = np.array([[x * 3.2, math.sin(e), -math.cos(e)]])
                d /= np.linalg.norm(d)
                pts.append(shape(d)[0] + d[0] * 0.0455 + HEAD_C)
            F.add(loft(pts, 0.013, 0.003, 8, front=(x, 1, 0)), "#1C1E24", PLAIN, "Head", 0.6)
        for s in (-1, 1):
            F.add(loft([(s * 0.168, top + 0.02, 0.0), (s * 0.158, top - 0.07, -0.012), (s * 0.1, top - 0.17, -0.05), (0, top - 0.205, -0.07)], 0.009, 0.003, 7, front=(s, 0, 0)), "#22242A", CLOTH, "Head", 0.8)
        return
    if kind == "headband":
        F.add(loft([(0, top + 0.072, 0), (0, top + 0.082, 0), (0, top + 0.108, 0), (0, top + 0.118, 0)], [0.17, 0.176, 0.173, 0.164], [0.192, 0.198, 0.195, 0.186], 40, cap0=False, cap1=False), colour, KNIT, "Head", 0.95)
        return
    if kind == "headphones":
        for s in (-1, 1):
            F.add(ball((s * 0.178, top - 0.004, 0.012), (0.026, 0.05, 0.044), 18, 12), "#22242A", PLAIN, "Head", 0.6)
            F.add(ball((s * 0.196, top - 0.004, 0.012), (0.018, 0.038, 0.034), 18, 12), colour, PLAIN, "Head", 0.35)
        F.add(loft(bezier([(-0.185, top + 0.03, 0.012), (-0.2, top + 0.2, 0.012), (0, top + 0.31, 0.012), (0.2, top + 0.2, 0.012), (0.185, top + 0.03, 0.012)], 22), 0.008, 0.017, 10, front=(0, 0, -1)), "#22242A", PLAIN, "Head", 0.5)
        return
    if kind == "scarf":     # tied under the chin
        dome(L, 0.030, -0.28, F, colour, CLOTH, 0.9, pattern=DOTS, second=second)
        for s in (-1, 1):
            F.add(strand([(s * 0.012, top - 0.2, -0.12), (s * 0.05, top - 0.22, -0.14), (s * 0.075, top - 0.27, -0.13)], 0.05, 0.016, 7, 8), colour, CLOTH, "Head", 0.9, 0, DOTS, second)
        return
    if kind == "firehat":
        dome(L, 0.036, 0.24, F, colour, PLAIN, 0.3, tall=1.16)
        brim(F, top + 0.052, (0.176, 0.196), lambda a: 0.03 + 0.085 * max(0.0, -math.cos(a)) ** 2 + 0.02 * max(0.0, math.cos(a)), colour, PLAIN, thick=0.008, droop=0.02, rough=0.3)
        F.add(rbox((0, top + 0.15, -0.2), (0.085, 0.1, 0.012), 0.005, rot((1, 0, 0), 0.32)), "#E8C24A", METAL, "Head", 0.3)
        return


def glasses(F, part, kind="round", colour="#2A2420", dark=False):
    r = {"round": 0.040, "square": 0.040, "sun": 0.046, "small": 0.034}[kind]
    for s in (-1, 1):
        p, _ = front_of(part, s * 0.0585, 1.507)
        c = np.array([s * 0.0600, 1.507, p[2] - 0.038])
        nrm = unit((s * 0.16, 0.02, -1))
        if kind == "square":
            R = rot((0, 1, 0), -s * 0.16)
            for (dx, dy, w, h) in ((0, r * 0.86, 2 * r, 0.007), (0, -r * 0.86, 2 * r, 0.006), (-r, 0, 0.006, r * 1.75), (r, 0, 0.006, r * 1.75)):
                F.add(rbox(c + R @ np.array([dx, dy, 0]), (w, h, 0.007), 0.0028, R, 1), colour, PLAIN, "Head", 0.3)
        else:
            F.add(ring(c, nrm, r, 0.0042, 26, 7, 1.0 if kind != "sun" else 0.86), colour, PLAIN if colour != "#C9A24A" else METAL, "Head", 0.3)
        if dark:
            F.add(ball(c, (r * 0.96, r * (0.96 if kind != "sun" else 0.84), 0.005), 18, 8, rot((0, 1, 0), -s * 0.16)), "#1A1C22", EYE, "Head", 0.08)
        q, _ = hit(part, (s * 0.5, 1.51, -0.01), (-s, 0, 0))
        F.add(loft([c + (s * r * 0.98, 0.006, 0.0), c + (s * (r + 0.02), 0.006, 0.02), np.array([q[0] + s * 0.004, 1.512, -0.05]), np.array([q[0] + s * 0.004, 1.51, 0.015])], 0.0028, 0.0034, 6), colour, PLAIN, "Head", 0.3)
    p, _ = front_of(part, 0, 1.507)
    F.add(loft(bezier([(-0.022, 1.512, p[2] - 0.028), (0, 1.522, p[2] - 0.034), (0.022, 1.512, p[2] - 0.028)], 7), 0.0032, 0.0032, 6), colour, PLAIN, "Head", 0.3)


# ------------------------------------------------------------------ bodies

class Build:
    """How somebody is built: everything a width in metres, half of it."""

    def __init__(self, fat=0.0, broad=0.0, fem=0.0, chest=0.0):
        self.fat, self.broad, self.fem = fat, broad, fem
        #          y      half width                                       front      back
        self.rows = [
            (0.80, 0.142 + 0.03 * fat + 0.012 * fem, 0.105 + 0.045 * fat, 0.112 + 0.02 * fat),
            (0.86, 0.150 + 0.045 * fat + 0.014 * fem, 0.110 + 0.075 * fat, 0.116 + 0.025 * fat),
            (0.92, 0.147 + 0.058 * fat + 0.004 * fem, 0.110 + 0.100 * fat, 0.106 + 0.03 * fat),
            (0.99, 0.142 + 0.060 * fat - 0.012 * fem, 0.107 + 0.105 * fat, 0.098 + 0.03 * fat),
            (1.06, 0.151 + 0.045 * fat + 0.012 * broad - 0.010 * fem, 0.112 + 0.075 * fat + 0.02 * chest, 0.103 + 0.02 * fat),
            (1.13, 0.166 + 0.026 * fat + 0.022 * broad - 0.010 * fem, 0.117 + 0.035 * fat + 0.034 * chest, 0.110 + 0.012 * fat),
            (1.185, 0.173 + 0.012 * fat + 0.028 * broad - 0.012 * fem, 0.110 + 0.012 * fat + 0.012 * chest, 0.107),
            (1.225, 0.158 + 0.01 * fat + 0.026 * broad - 0.012 * fem, 0.094, 0.098),
            (1.255, 0.122 + 0.012 * broad, 0.080, 0.088), (1.278, 0.085, 0.070, 0.076)]

    def at(self, y):
        a = np.array(self.rows)
        return [np.interp(y, a[:, 0], a[:, k]) for k in (1, 2, 3)]


def body_w(v):
    """Hips and chest, the seam at the waist."""
    t = ss(0.93, 1.08, v[:, 1])
    return [("Hips", 1 - t), ("Chest", t)]


def torso(bd, y0=0.80, out=0.0, n=40, step=0.022, flare=0.0, folds=0.0025, top=1.278, hem=None, seed=0.0):
    ys = np.append(np.arange(y0, top, step), top)
    path, rx, rz = [], [], []
    for y in ys:
        w, f, b = bd.at(y)
        k = out + flare * max(0.0, 0.92 - y)
        path.append((0, y, (b - f) * 0.5))
        rx.append(w + k)
        rz.append((f + b) * 0.5 + k)
    if hem:     # it gathers at the bottom
        for i, y in enumerate(ys):
            g = hem * math.exp(-((y - y0 - 0.05) / 0.035) ** 2)
            rx[i] += g
            rz[i] += g

    def bulge(k, a):
        y = ys[k]
        w1 = math.exp(-((y - 0.97) / 0.06) ** 2)
        w2 = math.exp(-((y - 1.15) / 0.05) ** 2) * abs(math.sin(a)) ** 3
        return folds * (w1 * math.sin(y * 150 + 2.2 * math.sin(a * 2 + seed)) + 0.8 * w2 * math.sin(y * 170 + a * 3 + seed))
    return loft(path, rx, rz, n, power=2.25, bulge=bulge, cap0=0.05, cap1=False)


ARM_U = 0.2445      # (whoever is wider has the same arms, near enough)
ARM_F = 0.2294


def _side(s):
    return "R" if s > 0 else "L"


def arm_path(s, a, b, step=0.016):
    """Points along the arm from a to b metres down it from the shoulder."""
    S, E, H = AT["Arm" + _side(s)], AT["Fore" + _side(s)], AT["Hand" + _side(s)]
    u = np.append(np.arange(a, b, step), b)
    out = []
    for t in u:
        out.append(S + (E - S) * (t / ARM_U) if t <= ARM_U else E + (H - E) * ((t - ARM_U) / ARM_F))
    return np.array(out), u


def arm_w(s):
    S, E, H = AT["Arm" + _side(s)], AT["Fore" + _side(s)], AT["Hand" + _side(s)]

    def w(v):
        u = (v - S) @ unit(E - S)
        f = (v - E) @ unit(H - E)
        t = ss(-0.045, 0.045, f)
        c = 1 - ss(-0.045, 0.03, u)
        return [("Chest", c), ("Arm" + _side(s), (1 - c) * (1 - t)), ("Fore" + _side(s), (1 - c) * t)]
    return w


def sleeve(F, s, bd, b, r0, r1, colour, stuff, slot=0, pattern=NONE, second="#FFFFFF", rough=0.88, folds=0.004, flare=0.0, seed=0.0, n=20):
    """A sleeve from the shoulder to b metres down the arm."""
    path, u = arm_path(s, 0.028, b)
    k = u / max(b, 1e-6)
    r = r0 + (r1 - r0) * np.clip(k, 0, 1) + flare * np.clip(k, 0, 1) ** 4
    r = r * (1 - 0.09 * np.exp(-((u - 0.028) / 0.03) ** 2)) + bd.fat * 0.008
    # the shoulder: it comes out of the body and turns down
    S = AT["Arm" + _side(s)]
    path = np.concatenate([[S + (-s * 0.066, 0.026, 0), S + (-s * 0.036, 0.020, 0), S + (-s * 0.008, 0.0045, 0)], path])
    r = np.concatenate([[r[0] * 0.70, r[0] * 0.86, r[0] * 0.965], r])
    u = np.concatenate([[-0.066, -0.036, -0.004], u])

    def bulge(i, a):
        t = u[i]
        e = math.exp(-((t - ARM_U) / 0.05) ** 2)
        g = math.exp(-((t - b) / 0.06) ** 2) * (1 if b > 0.4 else 0)
        h = math.exp(-((t - 0.05) / 0.04) ** 2)
        return folds * ((e + 0.8 * g) * math.sin(t * 210 + 1.6 * math.sin(a + seed) + seed) + 0.6 * h * math.sin(t * 160 + 2 * math.sin(a)))
    F.add(loft(path, r, r, n, bulge=bulge, cap1=0.12), colour, stuff, arm_w(s), rough, slot, pattern, second)
    return path[-1], unit(path[-1] - path[-2]), r[-1]


def bare_arm(F, s, a, skin, r0=0.043, r1=0.031, tattoo=None):
    path, u = arm_path(s, a, ARM_U + ARM_F + 0.012)
    r = np.interp(u, [0, ARM_U * 0.6, ARM_U, ARM_U + 0.07, ARM_U + ARM_F], [r0, r0 * 1.0, r0 * 0.88, r0 * 0.98, r1])
    F.add(loft(path, r, r, 16), skin, SKIN, arm_w(s), 0.62)


def hand(F, s, skin, glove=None, curl=0.45, big=1.0, stuff=SKIN, rough=0.62, only=None):
    """A hand that hangs: the palm facing the thigh, four fingers and a thumb."""
    c = glove or skin
    H = AT["Hand" + _side(s)]
    down = unit(H - AT["Fore" + _side(s)])
    fwd = np.array([0, 0, -1.0])
    inw = unit(np.cross(fwd, down)) * s          # towards the body
    inw = inw if inw[0] * s < 0 else -inw
    k = big
    M = np.stack([inw, down, fwd], 1)            # palm's own axes: in, down, forward
    def P(i, d, f):
        return H + M @ (np.array([i, d, f]) * k)
    bone = "Hand" + _side(s)
    st = PLAIN if glove and stuff == SKIN else stuff
    F.add(loft([P(0, -0.012, 0), P(0, 0.018, 0.0), P(0.002, 0.045, 0.0), P(0.004, 0.074, 0.0)], [0.019 * k, 0.0175 * k, 0.018 * k, 0.0155 * k], [0.027 * k, 0.035 * k, 0.041 * k, 0.038 * k], 16, power=2.5, front=fwd),
          c, st, bone, rough)
    tips = (0.058, 0.066, 0.061, 0.048)
    for j in range(4):
        f = (0.029 - j * 0.0195)
        L = tips[j]
        a = curl * (1.0 + 0.12 * j)
        p0 = np.array([0.004, 0.068 - 0.004 * abs(j - 1.2), f])
        p1 = p0 + np.array([math.sin(a * 0.4), math.cos(a * 0.4), -0.05 * (j - 1.5)]) * L * 0.45
        p2 = p1 + np.array([math.sin(a * 1.25), math.cos(a * 1.25), 0]) * L * 0.36
        p3 = p2 + np.array([math.sin(a * 2.1), math.cos(a * 2.1), 0]) * L * 0.28
        F.add(loft(bezier([P(*p0), P(*p1), P(*p2), P(*p3)], 7), np.linspace(0.0105, 0.0085, 7) * k, np.linspace(0.0105, 0.0085, 7) * k, 9, cap1=0.9, front=fwd), c, st, bone, rough)
    F.add(loft(bezier([P(0.004, 0.012, 0.026), P(0.012, 0.03, 0.047), P(0.02, 0.054, 0.052), P(0.026, 0.07, 0.047)], 7), np.linspace(0.014, 0.0095, 7) * k, np.linspace(0.014, 0.0095, 7) * k, 10, cap1=0.9, front=inw), c, st, bone, rough)
    if glove:
        F.add(loft([P(0, -0.052, 0), P(0, -0.03, 0), P(0, -0.004, 0)], [0.046 * k, 0.041 * k, 0.034 * k], [0.046 * k, 0.041 * k, 0.036 * k], 18, cap0=0.05, cap1=False), shade(glove, -0.18), st, bone, rough)


LEG_T = AT["LegL"][1] - AT["ShinL"][1]
LEG_S = AT["ShinL"][1] - AT["FootL"][1]


def leg_w(s):
    n = _side(s)

    def w(v):
        y = v[:, 1]
        h = ss(0.74, 0.88, y)
        k = ss(0.505, 0.405, y)
        return [("Hips", h), ("Leg" + n, (1 - h) * (1 - k)), ("Shin" + n, (1 - h) * k)]
    return w


def leg(F, s, bd, y1, r0, r1, colour, stuff, slot=0, pattern=NONE, second="#FFFFFF", rough=0.88, folds=0.004, crease=0.0, flare=0.0, seed=0.0, n=22, cuff=None):
    """A trouser leg from the hip down to y1."""
    ys = np.append(np.arange(0.845, y1, -0.017), y1)
    n_ = _side(s)
    A, K, T = AT["Leg" + n_], AT["Shin" + n_], AT["Foot" + n_]
    xs = np.interp(-ys, [-A[1], -K[1], -T[1]], [A[0], K[0], T[0]])
    k = (0.845 - ys) / (0.845 - y1)
    r = np.interp(k, [0, 0.12, 0.5, 0.62, 1.0], [r0 * 0.92, r0, r0 * 0.40 + r1 * 0.60, r1 * 1.03 + 0.1 * (r0 - r1), r1]) + flare * np.clip(k * 2 - 1, 0, 1) ** 2 + bd.fat * 0.016 * (1 - k)
    zs = 0.004 + 0.008 * np.sin(np.clip(k, 0, 1) * math.pi)

    def bulge(i, a):
        y = ys[i]
        e = math.exp(-((y - K[1]) / 0.05) ** 2)
        g = math.exp(-((y - y1) / 0.055) ** 2) * (1 if y1 < 0.3 else 0)
        h = math.exp(-((y - 0.76) / 0.04) ** 2) * max(0.0, math.cos(a))
        b = folds * ((0.7 * e + g) * math.sin(y * 190 + 1.8 * math.sin(a + seed) + seed) + 0.7 * h * math.sin(y * 120 + a * 2.5))
        if crease:
            b += crease * (math.exp(-(a / 0.16) ** 2) + math.exp(-((abs(a) - math.pi) / 0.16) ** 2)) * min(1.0, k[i] * 4)
        return b
    F.add(loft(np.stack([xs, ys, zs], 1), r, r * 1.05, n, bulge=bulge, cap0=False, cap1=0.1), colour, stuff, leg_w(s), rough, slot, pattern, second)
    if cuff:
        F.add(loft([(xs[-1], y1 + 0.03, zs[-1]), (xs[-1], y1 + 0.027, zs[-1]), (xs[-1], y1 + 0.002, zs[-1]), (xs[-1], y1 - 0.002, zs[-1])], [r1, r1 + 0.007, r1 + 0.008, r1], [r1 * 1.05, r1 * 1.05 + 0.007, r1 * 1.05 + 0.008, r1 * 1.05], n, cap0=False, cap1=False),
              cuff, stuff, "Shin" + n_, rough)
    return xs[-1], r[-1]


def bare_leg(F, s, y0, skin, r0=0.068, r1=0.036, y1=0.075):
    n_ = _side(s)
    A, K, T = AT["Leg" + n_], AT["Shin" + n_], AT["Foot" + n_]
    ys = np.append(np.arange(y0, y1, -0.02), y1)
    xs = np.interp(-ys, [-A[1], -K[1], -T[1]], [A[0], K[0], T[0]])
    r = np.interp(-ys, [-0.8, -0.5, -K[1], -0.36, -0.2, -0.08], [r0, r0 * 0.78, r0 * 0.72, r0 * 0.8, r1 * 1.12, r1])
    z = np.interp(-ys, [-0.8, -K[1], -0.34, -0.1], [0, 0.0, 0.012, 0.012])
    F.add(loft(np.stack([xs, ys, z], 1), r, r, 16), skin, SKIN, leg_w(s), 0.62)


def shoe(F, s, kind, colour, sole="#F4F1EA", second=None, lace="#FFFFFF"):
    n_ = _side(s)
    bone = "Foot" + n_
    x = AT[bone][0] + s * 0.004
    turn = rot((0, 1, 0), -s * 0.12)
    c0 = np.array([x, 0, 0.0])
    second = second or shade(colour, -0.3)
    def put(part, c, stuff=PLAIN, rough=0.5, slot=0):
        part.v = (part.v - c0) @ turn.T + c0
        F.add(part, c, stuff, bone, rough, slot)
    zs = np.array([0.070, 0.060, 0.035, 0.0, -0.045, -0.09, -0.135, -0.168, -0.182])
    w = np.array([0.026, 0.036, 0.042, 0.043, 0.0455, 0.05, 0.05, 0.040, 0.022])
    if kind == "heel":
        zs = zs * 0.96
        w = w * 0.84
    h = {"sneaker": [0.045, 0.082, 0.098, 0.100, 0.086, 0.064, 0.050, 0.042, 0.030], "dress": [0.040, 0.072, 0.086, 0.088, 0.072, 0.050, 0.040, 0.034, 0.024],
         "boot": [0.06, 0.1, 0.116, 0.12, 0.1, 0.076, 0.064, 0.052, 0.036], "heel": [0.04, 0.066, 0.06, 0.042, 0.034, 0.034, 0.034, 0.03, 0.022],
         "slipper": [0.03, 0.045, 0.045, 0.05, 0.066, 0.066, 0.058, 0.046, 0.032], "sandal": [0.012] * 9}[kind]
    h = np.array(h)
    st = {"sneaker": 0.026, "dress": 0.016, "boot": 0.032, "heel": 0.012, "slipper": 0.014, "sandal": 0.02}[kind]
    lift = np.zeros(9)
    if kind == "heel":
        lift = np.array([0.045, 0.045, 0.043, 0.034, 0.018, 0.005, 0, 0, 0])
    # the sole
    out = 0.005 if kind != "dress" else 0.003
    path = [(x, st * 0.5 + lift[i], zs[i]) for i in range(9)]
    put(loft(path, w + out, np.full(9, st * 0.5), 16, power=4.0, front=(0, 1, 0)), sole, PLAIN, 0.8)
    if kind == "heel":
        put(loft([(x, 0.05, 0.05), (x, 0.0, 0.054)], [0.018, 0.01], [0.018, 0.01], 10), sole, PLAIN, 0.6)
    if kind == "sandal":
        return
    path = [(x, st + lift[i] + h[i] * 0.5 - 0.004, zs[i]) for i in range(9)]
    put(loft(path, w, h * 0.5 + 0.002, 18, power=2.6, front=(0, 1, 0)), colour, CLOTH if kind == "slipper" else PLAIN, {"dress": 0.22, "heel": 0.25, "boot": 0.6, "sneaker": 0.65, "slipper": 0.95}[kind])
    if kind == "slipper":
        put(ball((x, st + 0.07, -0.10), 0.02, 10, 7), "#FFFFFF", KNIT, 1.0)
        return
    if kind in ("sneaker", "boot", "dress"):
        put(loft([(x, st + h[2] - 0.004, 0.03), (x, st + h[2] + 0.02, 0.028)] if kind != "boot" else [(x, 0.13, 0.022), (x, 0.17, 0.02), (x, 0.215, 0.018)], 0.043 if kind != "boot" else [0.047, 0.05, 0.053], 0.047 if kind != "boot" else [0.05, 0.052, 0.055], 18, cap1=0.15),
            colour if kind != "sneaker" else second, PLAIN, 0.6)
        for i in range(3 if kind != "boot" else 5):
            z = -0.062 + i * 0.022
            y = np.interp(-z, -zs, h) + st + 0.001
            if kind == "boot" and i > 2:
                z, y = -0.038, 0.13 + (i - 3) * 0.032
            put(loft([(x - 0.02, y, z + 0.004), (x, y + 0.006, z), (x + 0.02, y, z + 0.004)], 0.0036, 0.0036, 6), lace, CLOTH, 0.9)
    if kind == "sneaker":
        put(loft([(x, st + 0.02, -0.148), (x, st + 0.018, -0.168), (x, st + 0.012, -0.183)], [0.046, 0.039, 0.022], [0.018, 0.017, 0.012], 14, front=(0, 1, 0)), sole, PLAIN, 0.6)
        for sx in (-1, 1):
            for k in range(3):
                put(loft([(x + sx * 0.0475, st + 0.012, -0.05 + k * 0.02), (x + sx * 0.043, st + 0.05, -0.036 + k * 0.02)], 0.0035, 0.004, 6, front=(sx, 0, 0)), second, PLAIN, 0.6)


# ------------------------------------------------------------------ finishing it

def finish(F, scale=1.0, rays=28, reach=0.22):
    """Joins it all up: smooth normals, baked occlusion. Returns the arrays."""
    v = np.concatenate(F.v)
    c = np.concatenate(F.c)
    uv, m, p, w = (np.concatenate(a) for a in (F.uv, F.m, F.p, F.w))
    tris = []
    for q in F.f:
        for t in range(1, len(q) - 1):
            tris.append((q[0], q[t], q[t + 1]))
    tris = np.array(tris, int)
    # drop what has no area (the poles)
    a, b, d = v[tris[:, 0]], v[tris[:, 1]], v[tris[:, 2]]
    cr = np.cross(b - a, d - a)
    keep = np.linalg.norm(cr, axis=1) > 1e-11
    tris, cr = tris[keep], cr[keep]
    # smooth normals within a part, across its seams (the same place, the same part)
    part_id = np.concatenate([np.full(len(x), i) for i, x in enumerate(F.v)])
    key = np.concatenate([np.round(v * 20000).astype(np.int64), part_id[:, None]], 1)
    _, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    N = np.zeros((inv.max() + 1, 3))
    for k in range(3):
        np.add.at(N, inv[tris[:, k]], cr)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    n = N[inv]
    # occlusion
    # (the mouth is shut: what's behind it casts nothing on the lips; nor do things far off the body)
    solid = w[tris[:, 0], B["Mouth"]] < 0.5
    # (an arm that hangs beside the body doesn't stay there: they shade each other only a little)
    limb = w[:, [B[s] for s in ("ArmL", "ForeL", "HandL", "ArmR", "ForeR", "HandR")]].sum(1) > 0.55
    of_arm = limb[tris[:, 0]]
    vv = [Vector(x) for x in v]
    trees = {k: BVHTree.FromPolygons(vv, [tuple(t) for t in tris[solid & (of_arm == k)].tolist()]) for k in (False, True) if (solid & (of_arm == k)).any()}
    g = (1 + 5 ** 0.5) / 2
    dirs = []
    for i in range(rays):
        z = 1 - (i + 0.5) / rays
        z = math.sqrt(z)      # weighted towards the normal
        r = math.sqrt(max(0, 1 - z * z))
        a_ = 2 * math.pi * i / g
        dirs.append((r * math.cos(a_), r * math.sin(a_), z))
    ao = np.ones(len(v))
    done = {}
    for i in range(len(v)):
        j = inv[i]
        if j in done:
            ao[i] = done[j]
            continue
        nn = n[i]
        t = unit(np.cross(nn, (0, 1, 0) if abs(nn[1]) < 0.9 else (1, 0, 0)))
        b_ = np.cross(nn, t)
        o = Vector(v[i] + nn * 0.004)
        s = 0.0
        for d_ in dirs:
            ray = Vector(t * d_[0] + b_ * d_[1] + nn * d_[2])
            most = 0.0
            for k, tree in trees.items():
                h = tree.ray_cast(o, ray, reach)
                if h[0] is not None:
                    most = max(most, (1.0 - h[3] / reach) * (1.0 if k == bool(limb[i]) else 0.3))
            s += most
        ao[i] = done[j] = 1.0 - s / rays
    # what's hidden for good (deep inside something else) needn't be drawn
    ao = np.clip(0.26 + ao * 0.84, 0, 1)
    ao[w[:, B["Mouth"]] > 0.5] = 0.7
    v = v * scale
    # up to two bones a vertex... four slots, as the engine wants
    order = np.argsort(-w, axis=1)[:, :4]
    ww = np.take_along_axis(w, order, 1)
    ww[ww < 0.004] = 0
    ww /= np.maximum(ww.sum(1, keepdims=True), 1e-9)
    order = np.where(ww > 0, order, 0)
    tan = np.cross(n, np.tile([0, 1, 0], (len(v), 1)))
    return dict(v=v, n=n, c=np.concatenate([np.clip(c, 0, 1), ao[:, None]], 1), uv=uv, uv2=m, p=p, bi=order, bw=ww, t=tris)


def write(path, A, scale, meta=None):
    """header line, then the arrays one after the other (little endian)."""
    import json
    head = dict(verts=len(A["v"]), tris=len(A["t"]), bones=[[b[0], b[1], [float(x) * scale for x in AT[b[0]]]] for b in BONES], meta=meta or {})
    with open(path, "wb") as f:
        h = json.dumps(head).encode()
        f.write(len(h).to_bytes(4, "little"))
        f.write(h)
        for k in ("v", "n", "c", "uv", "uv2", "p"):
            f.write(A[k].astype("<f4").tobytes())
        f.write(A["bi"].astype("<i4").tobytes())
        f.write(A["bw"].astype("<f4").tobytes())
        f.write(A["t"][:, ::-1].astype("<i4").tobytes())   # (the engine's front faces go clockwise)
