"""What the aircraft of Fragile Movers are made with (make_planes.py), on top of the cars' kit: round
fuselages (Tube), wings with flaps and ailerons, propellers, jets, landing gear.

Model front is Blender +Y (Godot -Z), the ground is z = 0, the pilot sits on the left (-x).

Every aircraft is built twice by the same lines: once as it is, and once `plain`, for a long way off
(few corners, no small stuff, all in one mesh).
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

import car_kit
import quick_kit
# (the cars' own functions, wheels and seats, use the quick ones too)
for _n in ("box", "cyl", "bake", "join"):
    setattr(car_kit, _n, getattr(quick_kit, _n))
from car_kit import *  # noqa: E402,F401,F403
from car_kit import R90, _along  # noqa: E402
from make_models import srgb  # noqa: E402
from quick_kit import bake, box, cyl, sphere, join as kit_join  # noqa: E402,F401

AIR_WHITE = mat("AirWhite", "#F3F2EC", 0.32, 0.05)
AIR_GREY = mat("AirGrey", "#AEB6BE", 0.4, 0.35)
AIR_METAL = mat("AirMetal", "#C4CAD1", 0.24, 0.85)
AIR_RED = mat("AirRed", "#C8352B", 0.35, 0.1)
AIR_BLUE = mat("AirBlue", "#2E5AAC", 0.35, 0.1)
AIR_YELLOW = mat("AirYellow", "#FFC93C", 0.4, 0.05)
AIR_GREEN = mat("AirGreen", "#4E6B4A", 0.6, 0.05)
AIR_DARK = mat("AirDark", "#23262C", 0.55, 0.2)
SEAL = mat("AirSeal", "#2A2D33", 0.7)
CABIN = mat("AirCabin", "#D9DDE2", 0.75)
CABIN2 = mat("AirCabin2", "#8B939C", 0.75)
PORT = mat("AirPort", "#1B2733", 0.08, 0.3)             # a cabin window: dark, and it shines
BLADE = mat("AirBlade", "#26292F", 0.4, 0.4)
NAV_RED = mat("NavRed", "#FF2A2A", 0.2, emit="#FF2A2A")
NAV_GREEN = mat("NavGreen", "#25E065", 0.2, emit="#25E065")
NAV_WHITE = mat("NavWhite", "#FFFFFF", 0.2, emit="#FFFFFF")
SCREEN = mat("AirScreen", "#4FE3A0", 0.3, emit="#4FE3A0")
CANVAS = mat("AirCanvas", "#B3302B", 0.85)
LEATHER = mat("AirLeather", "#7A4A2C", 0.7)
STEEL = mat("AirSteel", "#7C838B", 0.35, 0.8)


def lerp(a, b, t):
    return a + (b - a) * t


def tone(m, hexstr, rough=None, metal=None):
    """A material in another colour (the paint this kind comes in)."""
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*srgb(hexstr), 1.0)
    if rough is not None:
        b.inputs["Roughness"].default_value = rough
    if metal is not None:
        b.inputs["Metallic"].default_value = metal
    return m


def solid(verts, faces, material, name="Made", smooth=0.0, out=True):
    """A mesh from its corners and faces."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if out:
        bm = bmesh.new()
        bm.from_mesh(me)
        outward(bm)
        bm.to_mesh(me)
        bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    set_mat(o, material)
    if smooth > 0.0:
        for p in me.polygons:
            p.use_smooth = True
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(smooth)
    return o


def cover(rows, material, name="Skin", smooth=40.0, both=False):
    """A sheet stretched over rows of points (all of them with as many)."""
    m = len(rows[0])
    verts = [p for r in rows for p in r]
    faces = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(len(rows) - 1) for j in range(m - 1)]
    return solid(verts, faces, material, name, smooth, out=False)


class Tube(Loft):
    """A fuselage: rings from the tail (y0) to the nose (y1), drawn together at both ends. wid, bot, top
    (and mid, the height it's widest at) as for a Loft; pw: 2 a circle, more and more of a box. nose and
    tail: (how long the end is that's drawn together, the height its tip is at)."""

    def __init__(s, y0, y1, wid, bot, top, mid=None, pw=2.0, nose=(0.8, None), tail=(0.5, None), step=0.2, keys=(), n=16):
        s.y0, s.y1, s.step, s.keys, s.n = y0, y1, step, list(keys), n
        s.W, s.B, s.T, s.pw = pchip(wid), pchip(bot), pchip(top), pchip(pw)
        s.M = pchip(mid) if mid is not None else (lambda y: (s.B(y) + s.T(y)) / 2)
        s.nz, s.tz = nose, tail
        s.bow, s.nose, s.tail, s.nosev, s.tailv = 0.0, 0.05, 0.05, 0.05, 0.05
        s._bvh = None
        s.memo = {}
        s.wid = lambda y: s.W(y) * s.pull(y)[0]
        s.top = lambda y: s.at(y)[1]
        s.bot = lambda y: s.at(y)[2]
        s.mid = lambda y: s.at(y)[0]

    def pull(s, y):
        """How much of its size is left at y (1 but for the ends), and how far towards the tip that is."""
        for end, sg, (ln, _) in ((s.y1, 1.0, s.nz), (s.y0, -1.0, s.tz)):
            t = (y - (end - sg * ln)) * sg / ln
            if t > 0.0:
                t = min(t, 1.0)
                return math.sqrt(max(1.0 - t * t, 0.0)), t, sg
        return 1.0, 0.0, 0.0

    def at(s, y):
        k, t, sg = s.pull(y)
        m = s.M(y)
        c = m
        tip = s.nz[1] if sg > 0 else s.tz[1]
        if t > 0.0 and tip is not None:
            c = lerp(m, tip, t * t)
        return c, c + (s.T(y) - m) * k, c - (m - s.B(y)) * k

    def section(s, y, d=0.0, down=0.0):
        c, t, b = s.at(y)
        sl = (s.top(min(y + 0.02, s.y1)) - s.top(max(y - 0.02, s.y0))) / 0.04
        w = max(s.wid(y) - d * math.sqrt(1.0 + min(sl * sl, 9.0)), 0.012)
        t = max(t - d * math.sqrt(1.0 + min(sl * sl, 9.0)), c + 0.012)
        b = min(b + d, c - 0.012) - down
        e = 2.0 / s.pw(y)
        out = []
        for i in range(s.n + 1):
            a = -R90 + math.pi * i / s.n
            cs, sn = max(math.cos(a), 0.0) ** e, abs(math.sin(a)) ** e
            out.append((w * cs if 0 < i < s.n else 0.0, c + (t - c) * sn if a > 0 else c - (c - b) * sn))
        return out

    def _along_it(s, d, step, turn=10.0):
        k = (d, step, turn, s.step)
        if k not in s.memo:
            s.memo[k] = s._pace(d, step, turn)
        return list(s.memo[k])

    def _pace(s, d, step, turn):
        a, b, n = s.y0 + d, s.y1 - d, 500
        # (finer steps towards the ends, where it closes in)
        q = [a + (b - a) * (0.5 - 0.5 * math.cos(math.pi * i / n)) for i in range(n + 1)]
        v = [(s.top(y), s.bot(y), s.wid(y)) for y in q]
        lean = []
        for i in range(n):
            dy = max(q[i + 1] - q[i], 1e-6)
            lean.append([math.atan2(v[i + 1][k] - v[i][k], dy) for k in range(3)])
        acc = [0.0]
        for i in range(n):
            t = max(abs(lean[i][k] - lean[i - 1][k]) for k in range(3)) if i > 0 else 0.0
            acc.append(acc[-1] + (q[i + 1] - q[i]) / step + math.degrees(t) / turn)
        m = max(4, int(round(acc[-1])))
        ys, j = [], 0
        for i in range(m + 1):
            w = acc[-1] * i / m
            while j < n - 1 and acc[j + 1] < w:
                j += 1
            f = 0.0 if acc[j + 1] - acc[j] < 1e-9 else (w - acc[j]) / (acc[j + 1] - acc[j])
            ys.append(q[j] + (q[j + 1] - q[j]) * min(max(f, 0.0), 1.0))
        return ys

    def stations(s, d=0.0):
        """The same rings however far in or out: what's painted on lies flat on what's under it."""
        lo, hi = s.y0 + d + 0.0045, s.y1 - d - 0.0045
        if s.clip:
            # (its ends move with d: two skins one inside the other mustn't share a face)
            lo, hi = max(lo, s.clip[0] + d), min(hi, s.clip[1] - d)
        ys = (s.whole if s.clip else s)._places()
        out = [lo] + [y for y in ys if lo + 0.0025 < y < hi - 0.0025] + [hi]
        return out

    def _places(s):
        if "places" not in s.memo:
            s.memo["places"] = s._stations(0.0)
        return s.memo["places"]

    def _stations(s, d=0.0):
        if s.clip:
            ys = [y for y in s.whole.stations(d) if s.clip[0] + 0.03 < y < s.clip[1] - 0.03]
            # (its ends move with d too: two skins one inside the other mustn't share a face)
            return [max(s.clip[0] + d, s.y0 + d + 0.0045)] + ys + [min(s.clip[1] - d, s.y1 - d - 0.0045)]
        a, b = s.y0 + d, s.y1 - d
        ys = s._along_it(d, s.step * 3.0)
        for y in s.keys:
            if a + 0.02 < y < b - 0.02:
                ys = [v for v in ys if abs(v - y) > s.step * 0.2] + [y]
        ys = sorted(ys)
        e = 0.0015
        ys[0], ys[-1] = a + e * 3, b - e * 3
        out = [ys[0]]
        for y in ys[1:]:
            if y - out[-1] > 0.0025:
                out.append(y)
        return out

    clip = None

    def part(s, a, b):
        """Only what's between a and b (closed at both ends): quicker to cut things out of."""
        import copy as _c
        a, b = max(a, s.y0), min(b, s.y1)
        if s.plain or b - a > (s.y1 - s.y0) * 0.7:
            return s
        c = _c.copy(s)
        c.whole, c.clip, c._bvh = s.whole if s.clip else s, (a, b), None
        c.wid = lambda y: c.W(y) * c.pull(y)[0]
        c.top, c.bot, c.mid = (lambda y: c.at(y)[1]), (lambda y: c.at(y)[2]), (lambda y: c.at(y)[0])
        return c

    def _few(s, d):
        ys = s._along_it(d, (s.y1 - s.y0) / 5.0, 26.0)
        ys[0], ys[-1] = s.y0 + d + 0.01, s.y1 - d - 0.01
        for y in s.keys:
            if min(abs(v - y) for v in ys) > 0.12:
                ys.append(y)
        return sorted(ys)

    def coarse(s):
        import copy as _c
        c = _c.copy(s)
        c.plain, c._bvh, c.n = True, None, 6
        # (the curves have to look at the copy)
        c.wid = lambda y: c.W(y) * c.pull(y)[0]
        c.top, c.bot, c.mid = (lambda y: c.at(y)[1]), (lambda y: c.at(y)[2]), (lambda y: c.at(y)[0])
        return c

    def rings(s, d=0.0, down=0.0):
        out = []
        for y in (s._few(d) if s.plain else s.stations(d)):
            half = s.section(y, d, down)
            ring = half + [(-x, z) for x, z in reversed(half[1:-1])]
            out.append([Vector((x, y, z)) for x, z in ring])
        return out

    def inner(s, d, material=INNER, name="Inner"):
        k = (s.step, s.n)
        s.step, s.n = s.step * 1.8, max(8, s.n // 2 * 2 - 4)
        o = s.mesh(d, material, name=name)
        s.step, s.n = k
        return o

    def bvh(s):
        # (a car is at home between two walls; a fuselage may be anywhere)
        return Loft.bvh(s)

    def side(s, y, z, sx=1.0):
        return s.ray((sx * 12.0, y, z), (-sx, 0, 0))[0].x

    def over(s, x, y):
        return s.ray((x, y, 30.0), (0, 0, -1))[0].z

    def under(s, x, y):
        return s.ray((x, y, -10.0), (0, 0, 1))[0].z


# ---------------------------------------------------------------- wings

def _half_thick(t, f):
    f = min(max(f, 0.0), 1.0)
    return max(5.0 * t * (0.2969 * math.sqrt(f) - 0.1260 * f - 0.3516 * f * f + 0.2843 * f ** 3 - 0.1036 * f ** 4), 0.0)


FINE = [0.0, 0.006, 0.03, 0.08, 0.17, 0.30, 0.46, 0.60, 0.72, 0.86, 1.0]
ROUGH = [0.0, 0.05, 0.3, 1.0]


def _at_span(st, x):
    """The station at span x, between the given ones."""
    if x <= st[0][0]:
        return (x,) + tuple(st[0][1:])
    for a, b in zip(st, st[1:]):
        if x <= b[0] + 1e-9:
            t = (x - a[0]) / max(b[0] - a[0], 1e-9)
            return tuple(lerp(p, q, t) for p, q in zip(a, b))
    return (x,) + tuple(st[-1][1:])


def foil(st, material, name="Foil", f0=0.0, f1=1.0, fin=False, camber=0.018, tip=0.0, root_cap=True, plain=False):
    """A wing (or, with `fin`, something upright): `st` = [(span, y of its leading edge, chord, height
    (a fin's: sideways), thickness as a part of the chord), ...] from the root out. f0..f1: which part of
    the chord. tip: how far the tip is drawn out, rounded."""
    fs = [f for f in (ROUGH if plain else FINE) if f0 < f < f1]
    fs = [f0] + fs + [f1]
    if fin:
        camber = 0.0
    rows = [tuple(s) for s in st]
    if tip > 0.0:
        x, le, ch, z, th = rows[-1]
        a = rows[-2]
        slope = (le - a[1]) / max(x - a[0], 1e-6)
        up = (z - a[3]) / max(x - a[0], 1e-6)
        for k in ((1.0,) if plain else (0.35, 0.7, 0.93, 1.0)):
            c = math.sqrt(max(1.0 - k * k, 0.0))
            s = 0.45 + 0.55 * c
            nx = x + tip * k
            rows.append((nx, le + slope * tip * k - ch * (1 - s) * 0.42, ch * s, z + up * tip * k, th * max(c, 0.12)))
    verts, faces = [], []
    per = 0
    for x, le, ch, z, th in rows:
        ring = []
        for f in reversed(fs):
            h = _half_thick(th, f) + (0.0022 if f >= 0.999 else 0.0)
            ring.append((le - f * ch, z + (4 * camber * f * (1 - f) + h) * ch))
        for f in fs:
            if f <= 0.0:
                continue
            h = _half_thick(th, f) + (0.0022 if f >= 0.999 else 0.0)
            ring.append((le - f * ch, z + (4 * camber * f * (1 - f) - h) * ch))
        per = len(ring)
        verts += [((zz, y, x) if fin else (x, y, zz)) for y, zz in ring]
    n = len(rows)
    for i in range(n - 1):
        for j in range(per):
            k = (j + 1) % per
            faces.append((i * per + j, i * per + k, (i + 1) * per + k, (i + 1) * per + j))
    faces.append(tuple(range((n - 1) * per, n * per)))
    if root_cap:
        faces.append(tuple(reversed(range(per))))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    outward(bm)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    set_mat(o, material)
    for p in me.polygons:
        p.use_smooth = True
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(38)
    return o


def on_fin(st, sx=1.0):
    """Where the side of a fin is (x at y, z), for what's painted on it."""
    def f(y, z):
        r = _at_span(st, z)
        k = (r[1] - y) / r[2]
        return r[3] + sx * _half_thick(r[4], k) * r[2]
    return f


def on_wing(st, top=True):
    """The same for a wing: z at (x, y)."""
    def f(x, y):
        r = _at_span(st, abs(x))
        k = (r[1] - y) / r[2]
        return r[3] + (4 * 0.018 * k * (1 - k) + (1 if top else -1) * _half_thick(r[4], k)) * r[2]
    return f


def flip(o, name=None):
    """The same on the other side (x to -x)."""
    c = copy(o, name)
    c.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)) @ o.matrix_basis)
    c.matrix_basis = Matrix()
    c.data.flip_normals()
    return c


def blade(r0, r1, c0, c1, t0, t1, thick, material, tipmat=None, tip=0.12, n=6, fat=0.5):
    """One blade of a propeller, pointing up (+z) from the hub; it turns round y."""
    verts, faces = [], []
    m = 8
    for i in range(n + 1):
        k = i / n
        r = lerp(r0, r1, k)
        ch = lerp(c0, c1, k) * (0.62 + 0.38 * math.sin(min(k / fat, 1.0) * R90)) * (0.55 if i == n else 1.0)
        th = thick * (1.0 - 0.75 * k)
        tw = lerp(t0, t1, k ** 0.7)
        for j in range(m):
            a = 2 * math.pi * j / m
            u, v = ch / 2 * math.cos(a), th / 2 * math.sin(a)
            verts.append((u * math.cos(tw) - v * math.sin(tw), u * math.sin(tw) + v * math.cos(tw), r))
    for i in range(n):
        for j in range(m):
            q = (j + 1) % m
            faces.append((i * m + j, i * m + q, (i + 1) * m + q, (i + 1) * m + j))
    faces += [tuple(reversed(range(m))), tuple(range(n * m, (n + 1) * m))]
    me = bpy.data.meshes.new("Blade")
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    outward(bm)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Blade", me)
    bpy.context.collection.objects.link(o)
    set_mat(o, material)
    for p in me.polygons:
        p.use_smooth = True
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(60)
    if tipmat is not None:
        z = r1 - (r1 - r0) * tip
        stripe(o, [((0, 0, z), (0, 0, 1))], lambda c, nn: tipmat if c.z > z else None)
    return o


def turned(o, a, axis="Y", at=(0, 0, 0)):
    """Turns a thing by `a` round an axis through `at` (for good)."""
    m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(a, 4, axis) @ Matrix.Translation(-Vector(at))
    o.data.transform(m @ o.matrix_basis)
    o.matrix_basis = Matrix()
    return o


def moved(o, d):
    o.data.transform(Matrix.Translation(Vector(d)) @ o.matrix_basis)
    o.matrix_basis = Matrix()
    return o


# ---------------------------------------------------------------- an aircraft

class Air:
    def __init__(s, kind, plain=False):
        s.kind, s.plain = kind, plain
        s.parts, s.hinge, s.child, s.smooth = {}, {}, {}, {}
        s.lofts = []
        s.holes = {}
        s.notes = {"wheels": [], "props": [], "seats": [], "moving": [], "shapes": [], "pipes": [], "loose": {}}

    def add(s, name, *objs):
        s.parts.setdefault(name, []).extend(o for o in objs if o is not None)
        return objs[0] if objs else None

    def small(s, name, *objs):
        """Something you only see from near by."""
        if s.plain:
            kill(*[o for o in objs if o is not None and o.name in bpy.data.objects])
            return None
        return s.add(name, *objs)

    # ------------------------------------------------ the hull

    def tube(s, thick=0.03, material=PAINT, name="Body", lining=INNER, **k):
        """A fuselage, hollow. Returns (its shape, the thing itself)."""
        t = Tube(**k)
        s.lofts.append(t)
        shape = t.coarse() if s.plain else t
        o = shape.mesh(0.0, material, name=name)
        if thick and not s.plain:
            cut(o, t.inner(thick, lining))
        s.add(name, o)
        return t, o

    def within(s, t, d, b, material):
        """What of a solid is inside the hull, `d` short of its skin: a floor, a bulkhead, a panel."""
        k = (t.step, t.n)
        t.step, t.n = t.step * 2.0, max(8, t.n // 2)
        a = t.mesh(d, material, name="Inside")
        t.step, t.n = k
        boolean(b, a, "INTERSECT")
        kill(a)
        for i in range(len(b.data.materials)):
            b.data.materials[i] = material
        return b

    def look(s, t):
        return t.coarse() if s.plain else t

    def window(s, t, hull, pts, name, axis="x", span=(0.0, 9.0), seal=0.028, on="Body", sealmat=SEAL, corner=0.05):
        """A real window: cut out, with a rubber seal round it and a pane in it."""
        p = rounded(pts, corner, 3) if corner > 0.0 and not s.plain else pts
        full = t
        # (a piece of the hull is closed at its ends: those mustn't lie in the way of the cutter)
        t = t.part(*((span[0] - 0.3, span[1] + 0.3) if axis == "y" else (min(q[0] for q in pts) - 0.25, max(q[0] for q in pts) + 0.25)))
        if s.plain:
            s.add("Body", patch(s.look(full), -0.012, prism(pts, axis, *span), GLASS, "Far"))
            return
        ring = patch(t, -0.007, prism(grow(p, seal), axis, *span), sealmat, "Seal", thin=0.02)
        cut(ring, prism(p, axis, *span))
        repaint(ring, CUT, sealmat)
        c = prism(p, axis, *span)
        for h in hull if isinstance(hull, (list, tuple)) else [hull]:
            s.holes.setdefault(h.name, [h, []])[1].append(copy(c))
        pane = patch(t, 0.012, c, GLASS, name)
        s.add(on, ring)
        s.add(name, pane)
        if on != "Body":
            s.child[name] = on
        return pane

    def mark(s, t, pts, material, axis="x", span=(0.0, 9.0), d=0.004, on="Body", far=True):
        """A piece of the skin in another colour (a stripe, a port, a door's outline)."""
        if s.plain and not far:
            return None
        if not s.plain:
            t = t.part(*((span[0] - 0.3, span[1] + 0.3) if axis == "y" else (min(q[0] for q in pts) - 0.05, max(q[0] for q in pts) + 0.05)))
        return s.add(on, patch(s.look(t), -d * (3.0 if s.plain else 1.0), prism(pts, axis, *span), material, "Mark"))

    def line(s, t, y, material=SEAL, w=0.008, d=0.0025, on="Body"):
        """A joint in the skin, all the way round at y."""
        if s.plain:
            return None
        return s.band(t, y - w / 2, y + w / 2, material, d, on, 1)

    def door_line(s, t, pts, sx, on="Body", w=0.014, handle=True, material=SEAL):
        """The outline of a door that never opens, with its handle."""
        if s.plain:
            return
        span = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        p = rounded(pts, 0.09, 3)
        o = patch(t.part(min(q[0] for q in pts) - 0.1, max(q[0] for q in pts) + 0.1), -0.004, prism(p, "x", *span), material, "DoorLine", thin=0.006)
        cut(o, prism(grow(p, -w), "x", *span))
        repaint(o, CUT, material)
        s.add(on, o)
        if handle:
            ys = [q[0] for q in pts]
            zs = [q[1] for q in pts]
            y, z = min(ys) + 0.14, lerp(min(zs), max(zs), 0.46)
            x = t.side(y, z, sx)
            s.add(on, box((0.03, 0.14, 0.045), (x + sx * 0.008, y, z), STEEL, bevel=0.01, segments=1))

    # ------------------------------------------------ wings

    def wing(s, part, st, material, hinge=0.74, moving=(), tip=0.0, fin=False, paint=None, camber=0.018, both=True, thin_gap=0.01, join_to=None):
        """A pair of wings (or one fin): `moving` = [(from, to, name), ...] along the span are flaps and
        ailerons, with a gap round them; a name that isn't None makes it a part of its own (L and R)."""
        sides = [("R", 1.0), ("L", -1.0)] if both and not fin else [("", 1.0)]
        for tag, sx in sides:
            to = (join_to or part) + (tag if join_to is None else "")
            objs = []
            if s.plain:
                objs.append(foil(st, material, tip=tip, fin=fin, plain=True, camber=camber))
            else:
                objs.append(foil(st, material, f1=hinge if moving else 1.0, tip=tip, fin=fin, camber=camber))
                if moving:
                    cuts = sorted([st[0][0], st[-1][0]] + [q for m in moving for q in m[:2]])
                    for a, b in zip(cuts, cuts[1:]):
                        if b - a < 0.02:
                            continue
                        name = None
                        own = False
                        for m in moving:
                            if m[0] - 1e-6 <= a and b <= m[1] + 1e-6:
                                own, name = True, m[2]
                        gap = thin_gap if own else 0.0
                        seg = [_at_span(st, a + gap)] + [r for r in st if a + gap < r[0] < b - gap] + [_at_span(st, b - gap)]
                        o = foil(seg, material, f0=hinge + (0.014 if own else -0.01), f1=1.0, fin=fin, camber=camber)
                        if own and name:
                            if sx < 0:
                                o2 = flip(o)
                                kill(o)
                                o = o2
                            m = _at_span(st, (a + b) / 2)
                            y, z = m[1] - m[2] * hinge, m[3]
                            at = Vector((z, y, m[0])) if fin else Vector((sx * m[0], y, z))
                            s.add(name + tag, o)
                            s.hinge[name + tag] = at
                            s.child[name + tag] = to
                            s.notes["moving"].append(name + tag)
                        else:
                            objs.append(o)
            if paint is not None:
                for o in objs:
                    paint(o)
            for o in objs:
                if sx < 0:
                    o2 = flip(o)
                    kill(o)
                    o = o2
                s.add(to, o)

    def lamp(s, part, x, y, z, m, r=0.045, flat=1.0):
        if s.plain:
            s.add(part, box((r * 3, r * 3, r * 2.4), (x, y, z), m, bevel=0.0))
        else:
            s.add(part, sphere(r, (x, y, z), m, scale=(1.0, 1.5 * flat, 0.8), segs=10, rings=6))

    # ------------------------------------------------ engines

    def prop(s, name, x, y, z, r, blades=3, chord=0.17, colour=AIR_RED, spinner=0.2, long=0.34, tipmat=AIR_YELLOW, disc=True, way=1.0):
        """A propeller with its spinner: a part of its own that turns round y through (x, y, z)."""
        if s.plain:
            s.add("Body", spin([(0.0, long), (spinner * 0.8, long * 0.3), (spinner, 0.0)], colour, axis="y", at=(x, y, z), steps=8))
            for i in range(blades):
                s.add("Body", moved(turned(blade(0.05, r, chord, chord * 0.8, 0.9, 0.3, 0.03, BLADE, n=1), 2 * math.pi * i / blades), (x, y + long * 0.2, z)))
            return
        o = [spin([(0.0, long), (spinner * 0.3, long * 0.96), (spinner * 0.62, long * 0.75), (spinner * 0.88, long * 0.42), (spinner, long * 0.05), (spinner, -0.03), (0.0, -0.03)],
                  colour, axis="y", at=(x, y, z), steps=24, smooth=50)]
        o.append(spin([(spinner + 0.003, long * 0.05), (spinner + 0.003, 0.0)], CHROME, axis="y", at=(x, y, z), steps=24))
        for i in range(blades):
            b = blade(spinner * 0.4, r, chord, chord * 0.72, 1.0 * way, 0.28 * way, 0.05, BLADE, tipmat)
            o.append(moved(turned(b, 2 * math.pi * i / blades), (x, y + long * 0.2, z)))
        s.add(name, *o)
        s.hinge[name] = Vector((x, y, z))
        s.notes["moving"].append(name)
        s.notes["props"].append([name, x, z, -y, r if disc else 0.0, way])

    def jet(s, part, x, y, z, r, long, material, name=None, blades=14, cone=True, lipmat=None):
        """A turbofan: y is its lip, long how far back it goes. name: its fan, which turns."""
        n = 10 if s.plain else 28
        outer = [(r * 0.84, 0.0), (r * 0.93, -0.03 * r), (r * 0.985, -0.18 * r), (r, -0.5 * r), (r * 0.985, -long * 0.55), (r * 0.86, -long * 0.84), (r * 0.76, -long)]
        s.add(part, spin(outer, material, axis="y", at=(x, y, z), steps=n, smooth=50))
        lip = [(r * 0.80, -0.16 * r), (r * 0.805, -0.03 * r), (r * 0.84, 0.004), (r * 0.935, -0.027 * r), (r * 0.99, -0.19 * r)]
        s.add(part, spin(lip, lipmat or CHROME, axis="y", at=(x, y + 0.002, z), steps=n, smooth=60))
        s.add(part, spin([(r * 0.80, -0.15 * r), (r * 0.78, -long * 0.42)], AIR_DARK, axis="y", at=(x, y, z), steps=n))
        s.add(part, spin([(r * 0.78, -long * 0.42), (0.0, -long * 0.42)], BLACK, axis="y", at=(x, y, z), steps=n))
        s.add(part, spin([(r * 0.755, -long + 0.01), (r * 0.7, -long * 0.8), (r * 0.42, -long * 0.8)], BLACK, axis="y", at=(x, y, z), steps=n))
        if cone:
            s.add(part, spin([(r * 0.44, -long * 0.8), (r * 0.42, -long * 1.05), (r * 0.2, -long * 1.2), (0.0, -long * 1.27)], STEEL, axis="y", at=(x, y, z), steps=n, smooth=50))
        if s.plain:
            return
        fy = y - 0.34 * r
        fan = [spin([(0.0, 0.3 * r), (r * 0.12, 0.2 * r), (r * 0.24, 0.0), (r * 0.24, -0.1 * r)], AIR_DARK, axis="y", at=(x, fy, z), steps=16, smooth=60)]
        for i in range(blades):
            b = blade(r * 0.22, r * 0.775, r * 0.2, r * 0.3, 0.75, 1.15, 0.012, AIR_METAL, n=3, fat=0.2)
            fan.append(moved(turned(b, 2 * math.pi * i / blades), (x, fy, z)))
        # (a white swirl, so you can see it turn)
        fan.append(sweep([(x + r * 0.02, fy + 0.31 * r, z + r * 0.03), (x + r * 0.1, fy + 0.235 * r, z + r * 0.02), (x + r * 0.13, fy + 0.17 * r, z - r * 0.08)], 0.03 * r + 0.008, 0.012, AIR_WHITE))
        if name:
            s.add(name, *fan)
            s.hinge[name] = Vector((x, fy, z))
            s.notes["moving"].append(name)
            s.notes["props"].append([name, x, z, -fy, 0.0, 1.0])
        else:
            s.add(part, *fan)

    def radial(s, part, x, y, z, r, cyls=9, material=None):
        """The front of a radial engine: a ring of finned cylinders round a crankcase (it faces +y)."""
        if s.plain:
            s.add(part, spin([(0.0, 0.0), (r * 0.95, -0.02)], AIR_DARK, axis="y", at=(x, y, z), steps=10))
            return
        o = [spin([(0.0, 0.10), (r * 0.2, 0.09), (r * 0.3, 0.03), (r * 0.34, -0.1), (r * 0.34, -0.3)], AIR_GREY, axis="y", at=(x, y, z), steps=18, smooth=50)]
        for i in range(cyls):
            a = 2 * math.pi * i / cyls
            c = []
            for k in range(6):
                c.append(cyl(r * (0.135 if k % 2 == 0 else 0.165), r * 0.09, (x, y - 0.16, z + r * (0.40 + k * 0.085)), STEEL if k % 2 else AIR_DARK, verts=10))
            c.append(cyl(r * 0.12, r * 0.12, (x, y - 0.16, z + r * 0.92), AIR_DARK, verts=8))
            for e in (-0.09, 0.09):
                c.append(cyl(0.011, r * 0.6, (x + e * r, y - 0.06, z + r * 0.62), CHROME, verts=5))
            for q in c:
                o.append(turned(q, a, at=(x, y, z)))
        s.add(part, *o)

    # ------------------------------------------------ what it stands on

    def leg(s, name, x, y, r, top, wide=0.16, twin=0.0, steer=False, strut=0.05, part="Body", style="steel", fork=False, z=None, lean=(0.0, 0.0), fold=None):
        """A wheel (or two side by side) with its leg up to height `top`. The wheel's a part of its own.
        `fold`: it goes away in flight: ("x" or "z", how far it swings round its top end, in Godot's
        axes) or ("up", metres). The leg's a part too then, with the wheel on it."""
        zc = r if z is None else z
        if fold and not s.plain:
            part = "Leg" + name[4:]
            s.hinge[part] = Vector((x + lean[0], y + lean[1], top))
            s.notes["moving"].append(part)
            s.notes.setdefault("folds", {})[part] = list(fold)
            s.child[name] = part
        xs = [x - twin / 2, x + twin / 2] if twin else [x]
        w = []
        for q in xs:
            if s.plain:
                h = wide / 2
                s.add("Body", spin([(0.0, -h), (r, -h), (r, h), (0.0, h)], RUBBER, at=(q, y, zc), steps=10))
            else:
                w.append(wheel(r, q if abs(q) > 1e-4 else 1e-4, y, "W", style=style, wide=wide, z=zc, tyre=0.42))
        if not s.plain:
            o = kit_join(w, name, origin=(x, y, zc)) if len(w) > 1 else w[0]
            o.name = name
            s.parts[name] = [o]
            s.hinge[name] = None
            s.notes["moving"].append(name)
        s.notes["wheels"].append([name, x, zc, -y, r, steer])
        up = Vector((x + lean[0], y + lean[1], top))
        if fork or (len(xs) == 1 and abs(x) < 0.01):
            for e in (-1, 1):
                s.small(part, sweep([(x + e * (wide / 2 + 0.03), y, zc), (x + e * (wide / 2 + 0.03), y + 0.02, zc + r * 1.12), (x, y + 0.03, zc + r * 1.25)], 0.03, 0.05, STEEL))
            s.add(part, tube([(x, y + 0.03, zc + r * 1.2), up], strut, AIR_WHITE, n=5 if s.plain else 10))
        elif twin:
            s.small(part, cyl(0.035, twin, (x, y, zc), STEEL, rot=(0, R90, 0), verts=8))
            s.add(part, tube([(x, y, zc), up], strut, AIR_WHITE, n=5 if s.plain else 10))
        else:
            sg = 1.0 if x > 0 else -1.0
            s.add(part, tube([(x - sg * (wide / 2 + 0.03), y, zc), (x - sg * (wide / 2 + 0.05), y, zc + r * 0.9), up], strut, AIR_WHITE, n=5 if s.plain else 8))
        if top - zc > r * 2.0:
            foot = Vector((x - (0.0 if twin or abs(x) < 0.01 else (1.0 if x > 0 else -1.0) * (wide / 2 + 0.05)), y, zc + r * 0.9))
            d = (up - foot)
            a = foot + d * 0.42
            s.small(part, tube([a, a + d.normalized() * 0.12], strut * 1.35, STEEL, n=10))

    # ------------------------------------------------ letters

    def band(s, t, y0, y1, material, d=0.004, on="Body", n=None):
        """A piece of the skin all the way round, from y0 to y1, `d` further out."""
        l = s.look(t)
        n = n or max(1, int(abs(y1 - y0) / (0.9 if s.plain else 0.3)))
        rows = []
        for i in range(n + 1):
            y = lerp(y0, y1, i / n)
            half = l.section(y, -d * (3.0 if s.plain else 1.0))
            ring = half + [(-x, z) for x, z in reversed(half[1:-1])]
            rows.append([Vector((x, y, z)) for x, z in ring + ring[:1]])
        o = cover(rows, material, "Band")
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0001)
        bm.normal_update()
        # (all of it looking out)
        for f in bm.faces:
            c = f.calc_center_median()
            m = l.at(max(min(c.y, l.y1), l.y0))[0]
            if f.normal.dot(Vector((c.x, 0.0, c.z - m))) < 0.0:
                f.normal_flip()
        bm.to_mesh(o.data)
        bm.free()
        return s.add(on, o)

    def hoop(s, t, y, d, w, h, material, on="Body", a0=0.0, a1=1.0):
        """A rib: a bar along the inside of the skin at y, `d` further in. a0..a1: from the floor (0) up to
        the ridge (1)."""
        if s.plain:
            return None
        half = t.section(y, d)
        k0, k1 = int(round(a0 * (len(half) - 1))), int(round(a1 * (len(half) - 1)))
        half = half[k0:k1 + 1]
        path = [(x, y, z) for x, z in half] + [(-x, y, z) for x, z in reversed(half[:-1] if a1 >= 1.0 else half)]
        if a1 >= 1.0:
            return s.add(on, sweep(path, h, w, material, up=Vector((0, 1, 0)), bev=0.0))
        n = len(half)
        return s.add(on, sweep(path[:n], h, w, material, up=Vector((0, 1, 0)), bev=0.0), sweep(path[n:], h, w, material, up=Vector((0, 1, 0)), bev=0.0))

    def ports(s, t, ys, z, w, h, material=None, rim=None, sides=(1, -1), on="Body", n=3, out=0.006):
        """Cabin windows you can't see through: dark ovals lying on the skin, each in its frame."""
        material = material or PORT
        for sx in sides:
            for y in ys:
                for m, g, d in (((rim, 0.035, out), (material, 0.0, out * 1.8)) if rim and not s.plain else ((material, 0.0, out * (3.0 if s.plain else 1.5)),)):
                    pts = [(-w / 2 - g, -h / 2 - g), (w / 2 + g, -h / 2 - g), (w / 2 + g, h / 2 + g), (-w / 2 - g, h / 2 + g)]
                    if not s.plain:
                        pts = rounded(pts, min(w, h) * 0.45, n)
                    v = []
                    for u, q in pts:
                        x = t.side(y + u, z + q, sx)
                        v.append((x + sx * d, y + u, z + q))
                    c = Vector((t.side(y, z, sx) + sx * d, y, z))
                    k = len(v)
                    o = solid([c] + v, [(0, i + 1, (i + 1) % k + 1) for i in range(k)], m, "Port", 60.0, out=False)
                    if o.data.polygons[0].normal.x * sx < 0:
                        o.data.flip_normals()
                    s.add(on, o)

    def words(s, t, txt, y, z, size, material, sides=(1, -1), on="Body", out=0.006, far=True, align="CENTER", x=None):
        """Painted along the side: each letter laid on the skin."""
        if s.plain and not far:
            return
        for sx in sides:
            o = text(txt, (0, 0, 0), size, material, rot=(R90, 0, R90 * sx), extrude=0.0, align=align)
            o = bake(o)
            bpy.context.view_layer.update()
            o.data.transform(o.matrix_world)
            o.matrix_world = Matrix()
            if x is None:
                # (cut into strips, or a big letter would go straight through a round hull)
                bm = bmesh.new()
                bm.from_mesh(o.data)
                h = max(size * 0.13, 0.05)
                for i in range(-8, 9):
                    if abs(i * h) < size * 0.62:
                        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, i * h), plane_no=(0, 0, 1))
                bm.to_mesh(o.data)
                bm.free()
            for v in o.data.vertices:
                yy, zz = v.co.y + y, v.co.z + z
                xx = x(yy, zz) if callable(x) else x * sx if x is not None else t.side(yy, zz, sx)
                v.co = Vector((xx + sx * out * (2.5 if s.plain else 1.0), yy, zz))
            # (single-sided and flat: only the front of the letters)
            s.add(on, o)

    def wing_words(s, st, txt, x, y, size, material, top=True, on="Wing", far=True):
        """Across the wings: read from above, or (top=False) from the ground."""
        if s.plain and not far:
            return
        sg = 1.0 if top else -1.0
        o = bake(text(txt, (0, 0, 0), size, material, rot=(0, 0, 0), extrude=0.0))
        f = on_wing(st, top)
        o.data.transform(Matrix.Diagonal((sg, 1, 1, 1)) @ o.matrix_basis)
        o.matrix_basis = Matrix()
        # (each half goes with its own wing)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.translate(bm, vec=(x, y, 0), verts=bm.verts[:])
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0))
        for v in bm.verts:
            v.co.z = f(v.co.x, v.co.y) + sg * 0.008 * (2.5 if s.plain else 1.0)
        bm.normal_update()
        for q in bm.faces:
            if q.normal.z * sg < 0:
                q.normal_flip()
        bm.to_mesh(o.data)
        bm.free()
        for tag, side in (("R", 1.0), ("L", -1.0)):
            c = copy(o)
            bm = bmesh.new()
            bm.from_mesh(c.data)
            bmesh.ops.delete(bm, geom=[q for q in bm.faces if q.calc_center_median().x * side < 0], context="FACES")
            n = len(bm.faces)
            bm.to_mesh(c.data)
            bm.free()
            if n:
                s.add(on + tag, c)
            else:
                kill(c)
        kill(o)

    # ------------------------------------------------ done

    def box(s, c, size):
        """A box to bump into, as (x, y, z) in the model's axes."""
        s.notes["shapes"].append([c[0], c[2], -c[1], size[0], size[2], size[1]])

    def seat(s, x, y, z):
        """Where somebody's hips go."""
        s.notes["seats"].append([x, z, -y])

    def cut_holes(s):
        for h, cs in s.holes.values():
            c = cs[0] if len(cs) == 1 else kit_join(cs, "Holes")
            cut(h, c)
            repaint(h, CUT, INNER)
        s.holes = {}

    def finish(s):
        done = {}
        s.cut_holes()
        if s.plain:
            objs = [o for l in s.parts.values() for o in l]
            o = kit_join(objs, s.kind + "_far")
            o.data.use_auto_smooth = True
            o.data.auto_smooth_angle = math.radians(42)
            return shade(o, s.lofts, loose=0.10)
        for name, objs in s.parts.items():
            at = s.hinge.get(name, Vector((0, 0, 0)))
            if at is None:
                o = objs[0]
                o.name = name
                o.data.name = name
            else:
                o = kit_join(objs, name, at)
            if s.lofts and (name in ("Body", "Roof", "Nose") or name.startswith(("Door", "Pane"))):
                shade(o, s.lofts, loose=0.05)
            done[name] = o
        for name, up in s.child.items():
            if name in done and up in done:
                bpy.context.view_layer.update()
                done[name].parent = done[up]
                done[name].matrix_parent_inverse = done[up].matrix_world.inverted()
        return done
