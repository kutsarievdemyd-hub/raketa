"""The parts every car, bus and van of Fragile Movers is made with (see make_cars.py).

A body is a skin stretched over a row of cross-sections (Loft): hollow, a few centimetres thick.
Wheel arches, windows, doors, bonnet and boot are really cut out of it, so there's a seat behind
the door that fell off and an engine under the bonnet; panes, lamps and stripes are pieces of the
same skin a little further in or out, so they follow its curves exactly.

Model front is Blender +Y (Godot -Z), the ground is z = 0, the driver sits on the left (-x).
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, RUBBER, box, cyl, export, finish, mat, reset, text  # noqa: E402,F401

R90 = math.radians(90)

PAINT = mat("CarPaint", "#7FC8A9", 0.28, 0.25)
PAINT2 = mat("CarPaint2", "#F4F1EA", 0.3, 0.1)          # the second colour of a two-tone
GLASS = mat("CarGlass", "#8FB8D6", 0.06, 0.3)
GLASS.blend_method = "BLEND"
GLASS.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.30
CHROME = mat("Chrome", "#E7EBEF", 0.15, 1.0)
TRIM = mat("CarTrim", "#26282E", 0.6)
INNER = mat("CarInner", "#3A3C42", 0.85)
HUB = mat("Hubcap", "#C9CED6", 0.3, 0.85)
HEAD = mat("Headlight", "#FFF7D6", 0.1, emit="#FFF2C0")
TAIL = mat("TailLight", "#E63946", 0.2, emit="#B01020")
for lamp, power in ((HEAD, 0.55), (TAIL, 0.5)):
    lamp.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = power
AMBER = mat("CarAmber", "#FFB020", 0.3)
PLATE = mat("Plate", "#FFFDF4", 0.5)
SEAT = mat("CarSeat", "#7D6B5D", 0.9)
SEAT2 = mat("CarSeat2", "#A8927C", 0.9)
MIRROR = mat("MirrorGlass", "#CFE6F2", 0.05, 0.9)
IRON = mat("CarIron", "#565B63", 0.5, 0.7)
BRAKE = mat("CarBrake", "#C8352B", 0.45)
LAMPBACK = mat("LampBack", "#8A929B", 0.2, 0.75)          # the bowl behind a headlamp's glass
TAILDARK = mat("TailDark", "#6A0F18", 0.12, 0.1)
CUT = mat("CarCut", "#FF00FF", 0.9)                     # what a cutter leaves on what it's only used to shape
BLACK = mat("CarDark", "#101114", 0.9)                  # the gaps between the panels


def outward(bm):
    """All faces looking out (Blender's own idea of it is sometimes inside out)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bm.calc_volume(signed=True) < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])


def set_mat(o, *mats):
    o.data.materials.clear()
    for m in mats:
        o.data.materials.append(m)


def pchip(pts):
    """A smooth curve through [(y, value), ...] that never overshoots."""
    if callable(pts):
        return pts
    if not isinstance(pts, (list, tuple)):
        return lambda y: float(pts)
    pts = sorted(pts)
    x = np.array([p[0] for p in pts], float)
    v = np.array([p[1] for p in pts], float)
    if len(x) == 1:
        return lambda y: float(v[0])
    h = np.diff(x)
    d = np.diff(v) / h
    m = np.zeros(len(x))
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(y):
        if y <= x[0]:
            return float(v[0])
        if y >= x[-1]:
            return float(v[-1])
        i = int(np.searchsorted(x, y) - 1)
        t = (y - x[i]) / h[i]
        a, b = 2 * t ** 3 - 3 * t ** 2 + 1, t ** 3 - 2 * t ** 2 + t
        c, e = -2 * t ** 3 + 3 * t ** 2, t ** 3 - t ** 2
        return float(a * v[i] + b * h[i] * m[i] + c * v[i + 1] + e * h[i] * m[i + 1])
    return f


class Loft:
    """A closed skin over cross-sections from y0 (the tail) to y1 (the nose). Everything that
    changes along the car is a number, a list of (y, value) or a function of y:
    wid (half the width, at height mid), bot, top, low/high (how much of that width is left at the
    bottom and at the shoulder), crown (how much the top bulges), r (the shoulder's rounding).
    nose/tail: how round the ends are seen from above, nosev/tailv: seen from the side.
    bow: how far the middle of both ends stands out. crease: (height, depth) of a line along the side."""

    def __init__(s, y0, y1, wid, bot, top, mid=0.58, low=0.93, high=0.96, crown=0.04, r=0.07, nose=0.12, tail=0.12,
                 nosev=0.08, tailv=0.08, step=0.13, bow=0.0, keys=(), rb=0.05, deck=5, crease=None, bow_pow=2.2):
        s.y0, s.y1 = y0, y1
        s.wid, s.bot, s.top, s.mid = pchip(wid), pchip(bot), pchip(top), pchip(mid)
        s.low, s.high, s.crown, s.r = pchip(low), pchip(high), pchip(crown), pchip(r)
        s.nose, s.tail, s.nosev, s.tailv = nose, tail, nosev, tailv
        s.step, s.bow, s.bow_pow, s.keys, s.rb, s.deck = step, bow, bow_pow, list(keys), rb, deck
        s.crz, s.crd = (pchip(crease[0]), pchip(crease[1])) if crease else (None, None)
        s._bvh = None

    def _round(s, y, d, a, b):
        """How much an end's rounding (radius a at the tail, b at the nose) takes off at y."""
        out = 0.0
        for end, r in ((s.y1 - d, b), (s.y0 + d, a)):
            r = max(r - d * 0.6, 0.012)
            k = r - abs(end - y)
            if k > 0.0:
                out = max(out, r - math.sqrt(max(r * r - k * k, 0.0)))
        return out

    def section(s, y, d=0.0, down=0.0):
        e, ev = s._round(y, d, s.tail, s.nose), s._round(y, d, s.tailv, s.nosev)
        slope = (s.top(y + 0.02) - s.top(y - 0.02)) / 0.04
        w = max(s.wid(y) - d - e, 0.03)
        zt = s.top(y) - d * math.sqrt(1.0 + slope * slope) - ev
        zb = s.bot(y) + d + ev - down
        zt = max(zt, zb + 0.04)
        r = min(max(s.r(y) - d, 0.012), (zt - zb) * 0.45, w * 0.8)
        rb = min(max(s.rb - d, 0.01), (zt - zb) * 0.3)
        zs = min(max(s.mid(y), zb + rb + 0.004), zt - r - 0.004)
        wb, wt = max(w * s.low(y), 0.02), max(w * s.high(y), 0.02)
        r = min(r, wt * 0.9)
        cr = s.crown(y)
        pts = [(0.0, zb), (wb * 0.5, zb), (wb - rb, zb), (wb - rb * 0.293, zb + rb * 0.293), (wb, zb + rb)]
        for t in (0.35, 0.7, 1.0):
            pts.append((wb + (w - wb) * math.sin(t * R90), zb + rb + (zs - zb - rb) * t))
        # up the side, with the line along it (two rows close together) if there is one
        room = zt - r - zs
        if s.crz and room > 0.06:
            zc = min(max(s.crz(y), zs + 0.016), zt - r - 0.016)
            za, zb_ = zc - 0.011, zc + 0.011
        else:
            zc, za, zb_ = zs + room * 0.45, zs + room * 0.3, zs + room * 0.6
        cd = min(max(s.crd(y) if s.crd else 0.0, 0.0), max(w - wt, 0.0)) if room > 0.06 else 0.0

        def side(z):
            t = 0.0 if zt - r - zs < 1e-6 else (z - zs) / (zt - r - zs)
            return cd * (1.0 if z > zc else 0.0) + (w - wt - cd) * (1.0 - math.cos(min(max(t, 0.0), 1.0) * R90))
        for z in (za, zb_):
            pts.append((w - side(z), z))
        z2 = zb_ + (zt - r - zb_) * 0.5
        pts += [(w - side(z2), z2), (wt, zt - r)]
        for a in (22.5, 45.0, 67.5, 90.0):
            a = math.radians(a)
            pts.append((wt - r + r * math.cos(a), zt - r + r * math.sin(a)))
        n = s.deck
        for i in range(1, n + 1):
            x = (wt - r) * (1.0 - i / n)
            pts.append((x, zt + cr * (1.0 - (x / max(wt - r, 1e-4)) ** 2)))
        return pts

    TOP = 16   # the first of a section's points that's on the deck

    def stations(s, d=0.0):
        a, b = s.y0 + d, s.y1 - d
        rt, rn = max(max(s.tail, s.tailv) - d * 0.6, 0.012), max(max(s.nose, s.nosev) - d * 0.6, 0.012)
        ys = []
        for lo, r in ((True, s.tail), (True, s.tailv), (False, s.nose), (False, s.nosev)):
            r = max(r - d * 0.6, 0.012)
            for i in range(5):
                off = r - r * math.cos(math.radians(i * 22.5))
                ys.append(a + off if lo else b - off)
        # in between: evenly along the line of the roof, so a steep window gets its share
        n = 240
        q = [a + rt + (b - rn - a - rt) * i / n for i in range(n + 1)]
        acc = [0.0]
        for i in range(n):
            acc.append(acc[-1] + math.hypot(q[i + 1] - q[i], min(abs(s.top(q[i + 1]) - s.top(q[i])), 4.0 * (q[i + 1] - q[i]))))
        m = max(2, int(round(acc[-1] / s.step)))
        for i in range(1, m):
            ys.append(float(np.interp(acc[-1] * i / m, acc, q)))
        for y in s.keys:
            if a + rt < y < b - rn:
                ys = [v for v in ys if abs(v - y) > s.step * 0.35] + [y]
        ys = sorted(ys)
        out = [ys[0]]
        for y in ys[1:]:
            if y - out[-1] > 0.0025:
                out.append(y)
        return out

    def shift(s, y, x):
        """A windscreen bows forward in the middle, a rear window backward."""
        if not s.bow:
            return y
        mid, half = (s.y0 + s.y1) / 2, (s.y1 - s.y0) / 2
        f = max(-1.0, min(1.0, (y - mid) / half))
        k = 1.0 - min(1.0, abs(x) / max(s.wid(y), 0.01)) ** 2
        return y + s.bow * math.copysign(abs(f) ** s.bow_pow, f) * k

    plain = False      # True: few corners

    def coarse(s):
        """The same skin with few corners, for cars a long way off."""
        import copy as _c
        c = _c.copy(s)
        c.plain, c._bvh, c.step, c.deck = True, None, max(s.step * 3.0, (s.y1 - s.y0) / 11.0), 2
        return c

    def _few(s, d):
        a, b = s.y0 + d, s.y1 - d
        rt, rn = max(s.tail, s.tailv, 0.05), max(s.nose, s.nosev, 0.05)
        ys = [a, a + rt * 0.3, a + rt] + [b, b - rn * 0.3, b - rn]
        mid = [y for y in s.stations(d) if a + rt + 0.1 < y < b - rn - 0.1]
        return sorted(ys + mid)

    def rings(s, d=0.0, down=0.0):
        out = []
        for y in (s._few(d) if s.plain else s.stations(d)):
            half = s.section(y, d, down)
            if s.plain:
                half = [half[i] for i in (0, 3, 7, 11, 13, 15, len(half) - 1)]
            ring = half + [(-x, z) for x, z in reversed(half[1:-1])]
            out.append([Vector((x, s.shift(y, x), z)) for x, z in ring])
        return out

    def inner(s, d, material=INNER, name="Inner"):
        """The skin's inside, d further in, with fewer corners."""
        k = (s.step, s.deck)
        s.step, s.deck = s.step * 2.2, 2
        o = s.mesh(d, material, name=name)
        s.step, s.deck = k
        return o

    def mesh(s, d=0.0, material=PAINT, down=0.0, name="Loft"):
        rings = s.rings(d, down)
        m = len(rings[0])
        verts = [v for r in rings for v in r]
        faces = []
        for i in range(len(rings) - 1):
            for j in range(m):
                k = (j + 1) % m
                faces.append((i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j))
        # the ends: rings drawn together towards the middle, as bowed as the rest
        ys = s._few(d) if s.plain else s.stations(d)
        for idx, flip in ((0, True), (len(rings) - 1, False)):
            ring = rings[idx]
            c = sum(ring, Vector()) / m
            c.y = s.shift(ys[idx], c.x)
            prev = [idx * m + j for j in range(m)]
            for k in ((0.5,) if s.plain else (0.8, 0.6, 0.4, 0.2)):
                base = len(verts)
                now = []
                for v in ring:
                    p = c + (v - c) * k
                    p.y = s.shift(ys[idx], p.x)
                    verts.append(p)
                    now.append(len(verts) - 1)
                for j in range(m):
                    q = (j + 1) % m
                    f = (prev[j], prev[q], now[q], now[j])
                    faces.append(f if not flip else tuple(reversed(f)))
                prev = now
            verts.append(c)
            for j in range(m):
                f = (prev[j], prev[(j + 1) % m], len(verts) - 1)
                faces.append(f if not flip else tuple(reversed(f)))
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in verts], [], faces)
        me.update()
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        bm = bmesh.new()
        bm.from_mesh(me)
        outward(bm)
        loose = sum(1 for e in bm.edges if len(e.link_faces) != 2)
        if loose:
            print("CAR a skin isn't closed: %d edges" % loose)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = True
        set_mat(o, material)
        return o

    def bvh(s):
        """The skin's surface with its smooth normals, to shade whatever is cut out of it."""
        if s._bvh is None:
            o = s.mesh(0.0)
            me = o.data
            me.calc_loop_triangles()
            v = [x.co.copy() for x in me.vertices]
            n = [x.normal.copy() for x in me.vertices]
            tris = [tuple(t.vertices) for t in me.loop_triangles]
            s._bvh = (BVHTree.FromPolygons(v, tris), v, n, tris)
            kill(o)
        return s._bvh

    def ray(s, frm, d):
        """Where a line from outside meets the skin: (point, normal)."""
        h = s.bvh()[0].ray_cast(Vector(frm), Vector(d).normalized())
        if h[0] is None:
            h = s.bvh()[0].find_nearest(Vector(frm))
        return h[0], h[1]

    def side(s, y, z, sx=1.0):
        """x of the side (sx 1 right, -1 left) at height z."""
        return s.ray((sx * 4.0, y, z), (-sx, 0, 0))[0].x

    def over(s, x, y):
        """z of the top at (x, y)."""
        return s.ray((x, y, 6.0), (0, 0, -1))[0].z

    def end(s, x, z, front=True):
        """y of the nose (or the tail) at (x, z)."""
        sg = 1.0 if front else -1.0
        return s.ray((x, sg * 20.0, z), (0, -sg, 0))[0].y

    def plan(s, z, front=True, d=0.0, back=0.7, x0=None):
        """The outline seen from above at height z, round the nose (or the tail), from the right
        side to the left. d: how far out. x0: only as far as this to either side."""
        sgn = 1.0 if front else -1.0
        yc = (s.y1 if front else s.y0) - sgn * back
        pts = []
        # fanned out from a point inside, so that corners and flats both get enough of them
        n = 36
        for i in range(n + 1):
            a = math.pi * i / n
            o = Vector((0, yc, z))
            v = Vector((math.cos(a), sgn * math.sin(a), 0))
            h = s.bvh()[0].ray_cast(o, v)
            if h[0] is None:
                continue
            nn = Vector((h[1].x, h[1].y, 0))
            if nn.length < 1e-5:
                nn = v.copy()
            nn.normalize()
            if nn.dot(v) < 0:
                nn = -nn
            p = h[0] + nn * d
            if x0 is None or abs(p.x) <= x0:
                pts.append(p)
        return pts


# ---------------------------------------------------------------- solids

def kill(*objs):
    for o in objs:
        if o is None:
            continue
        me = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)


def copy(o, name=None):
    c = o.copy()
    c.data = o.data.copy()
    bpy.context.collection.objects.link(c)
    if name:
        c.name = name
    return c


def volume(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    v = bm.calc_volume(signed=True)
    bm.free()
    return v


def _boolean(me, b, op, own=False, holes=False, shift=None):
    """One go at it: what's left of mesh `me` (a new mesh)."""
    o = bpy.data.objects.new("Op", me.copy())
    bpy.context.collection.objects.link(o)
    if shift is not None:
        b.location = b.location + shift
        bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("Cut", "BOOLEAN")
    m.object = b
    m.operation = op
    m.solver = "EXACT"
    m.material_mode = "TRANSFER"
    m.use_self = own
    m.use_hole_tolerant = holes
    dg = bpy.context.evaluated_depsgraph_get()
    r = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    if shift is not None:
        b.location = b.location - shift
    old = o.data
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.meshes.remove(old)
    r.validate()
    return r


BAD = []


def boolean(a, b, op="DIFFERENCE"):
    """Cuts b out of a (or keeps only what's in both). The exact solver loses its way now and then
    (a roof gone, a cutter left lying there), so every cut is checked: what's taken away and what's
    left must add up to what there was. If not, it's tried again a hair's breadth to the side."""
    bpy.context.view_layer.update()
    whole = volume(a.data)
    other = "INTERSECT" if op == "DIFFERENCE" else "DIFFERENCE"
    tries = [dict(), dict(shift=Vector((0.0003, 0.0002, -0.00025))), dict(shift=Vector((-0.0004, 0.00035, 0.0003))), dict(own=True),
             dict(holes=True), dict(shift=Vector((0.0007, -0.0006, 0.0005)), own=True), dict(shift=Vector((-0.0008, 0.0009, -0.0007)), holes=True)]
    best = None
    for t in tries:
        r = _boolean(a.data, b, op, **t)
        c = _boolean(a.data, b, other, **t)
        vr, vc = volume(r), volume(c)
        bpy.data.meshes.remove(c)
        off = abs(vr + vc - whole) + max(0.0, -vr) + max(0.0, -vc)
        if best is None or off < best[0]:
            if best is not None:
                bpy.data.meshes.remove(best[1])
            best = (off, r)
        else:
            bpy.data.meshes.remove(r)
        if off < abs(whole) * 0.004 + 2e-6:
            break
    else:
        BAD.append("%s %s %s: off by %.5f of %.5f" % (a.name, op, b.name, best[0], whole))
        print("CAR cut went wrong:", BAD[-1])
    old = a.data
    a.data = best[1]
    if old.users == 0:
        bpy.data.meshes.remove(old)
    return a


def cut(a, *cutters, keep=False):
    for c in cutters:
        boolean(a, c, "DIFFERENCE")
        if not keep:
            kill(c)
    return a


def both(a, b, keep=False, name=None):
    """What's in a and in b (a new object)."""
    c = copy(a, name)
    boolean(c, b, "INTERSECT")
    if not keep:
        kill(b)
    return c


def rounded(pts, r, n=4):
    """A polygon with its corners rounded."""
    out = []
    m = len(pts)
    for i in range(m):
        p, a, b = Vector(pts[i]), Vector(pts[i - 1]), Vector(pts[(i + 1) % m])
        u, v = (a - p), (b - p)
        lu, lv = u.length, v.length
        if lu < 1e-6 or lv < 1e-6:
            continue
        u, v = u / lu, v / lv
        ang = math.acos(max(-1.0, min(1.0, u.dot(v))))
        if ang > math.radians(168):
            out.append(tuple(p))
            continue
        t = min(r / math.tan(ang / 2), lu * 0.45, lv * 0.45)
        p0, p1 = p + u * t, p + v * t
        for k in range(n + 1):
            f = k / n
            q = p0 * (1 - f) ** 2 + p * 2 * f * (1 - f) + p1 * f ** 2
            out.append(tuple(q))
    return out


def grow(pts, d):
    """A polygon made bigger (d > 0) by d all round. Any winding."""
    m = len(pts)
    area = sum(pts[i][0] * pts[(i + 1) % m][1] - pts[(i + 1) % m][0] * pts[i][1] for i in range(m))
    sg = 1.0 if area > 0 else -1.0
    out = []
    for i in range(m):
        p, a, b = Vector(pts[i]), Vector(pts[i - 1]), Vector(pts[(i + 1) % m])
        e0, e1 = (p - a), (b - p)
        if e0.length < 1e-7 or e1.length < 1e-7:
            out.append(tuple(p))
            continue
        e0.normalize()
        e1.normalize()
        n0, n1 = Vector((e0.y, -e0.x)) * sg, Vector((e1.y, -e1.x)) * sg
        n = n0 + n1
        if n.length < 1e-6:
            n = n0
        n.normalize()
        k = d / max(0.45, n.dot(n0))
        out.append(tuple(p + n * k))
    return out


AX = {
    "x": Matrix(((0, 0, 1), (1, 0, 0), (0, 1, 0))),   # (u, v, along) -> (y, z) drawn, pushed along x
    "y": Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0))),   # (x, z) drawn, pushed along y
    "z": Matrix(((1, 0, 0), (0, 1, 0), (0, 0, 1))),   # (x, y) drawn, pushed along z
}


def prism(pts, axis, lo, hi, material=CUT, name="Prism"):
    """A drawing pushed through: `pts` in the two other axes, from lo to hi along `axis`."""
    b = AX[axis]
    n = len(pts)
    verts = [tuple(b @ Vector((p[0], p[1], lo))) for p in pts] + [tuple(b @ Vector((p[0], p[1], hi))) for p in pts]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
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
    return o


def slab(corners, thick, material=CUT, name="Slab"):
    """A window cutter: a polygon somewhere in space (corners in order), `thick` metres to either side of it."""
    c = [Vector(p) for p in corners]
    mid = sum(c, Vector()) / len(c)
    nrm = Vector()
    for i in range(len(c)):
        nrm += (c[i] - mid).cross(c[(i + 1) % len(c)] - mid)
    nrm.normalize()
    n = len(c)
    verts = [tuple(p - nrm * thick) for p in c] + [tuple(p + nrm * thick) for p in c]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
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
    return o


def flat_poly(corners, r, d=0.0):
    """Rounds (and grows by d) a flat polygon in space given by its corners."""
    c = [Vector(p) for p in corners]
    u = (c[1] - c[0]).normalized()
    n = (c[1] - c[0]).cross(c[2] - c[0]).normalized()
    v = n.cross(u)
    pts = [((p - c[0]).dot(u), (p - c[0]).dot(v)) for p in c]
    if d:
        pts = grow(pts, d)
    pts = rounded(pts, r)
    return [c[0] + u * p[0] + v * p[1] for p in pts]


def patch(loft, d, cutter, material, name, keep=False, thin=None):
    """The piece of the skin (d further in, or out if negative) that's inside `cutter`: a sheet
    without a back, unless it's `thin` metres thick."""
    if thin:
        a = loft.mesh(d, material)
        b = loft.mesh(d + thin, material)
        boolean(a, b, "DIFFERENCE")
        kill(b)
        boolean(a, cutter, "INTERSECT")
        a.name = name
        if not keep:
            kill(cutter)
        repaint(a, CUT, material)
        return a
    o = loft.mesh(d, material)
    boolean(o, cutter, "INTERSECT")
    if not keep:
        kill(cutter)
    me = o.data
    ids = [i for i, m in enumerate(me.materials) if m == material]
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index not in ids], context="FACES")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.material_index = 0
    set_mat(o, material)
    o.name = name
    return o


def repaint(o, was, now):
    for i, m in enumerate(o.data.materials):
        if m == was:
            o.data.materials[i] = now


def stripe(o, planes, pick):
    """Paints parts of a skin another colour: cut along `planes` [(point, normal)], then `pick`
    (centre, normal) says which material a face gets (None: leave it)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for co, no in planes:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    bm.normal_update()
    mats = list(o.data.materials)
    for f in bm.faces:
        m = pick(f.calc_center_median(), f.normal)
        if m is None:
            continue
        if m not in mats:
            mats.append(m)
            o.data.materials.append(m)
        f.material_index = mats.index(m)
    bm.to_mesh(o.data)
    bm.free()
    return o


def bake(o):
    """Applies whatever modifiers a thing still has."""
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH")
    return bpy.context.object


def sharpen(o):
    """Marks the edges a thing's own angle makes sharp: joined to something with normals of its own
    (whatever had a bevel), that angle would be forgotten and every corner rounded off."""
    me = o.data
    if me.has_custom_normals or not me.use_auto_smooth or len(o.modifiers):
        return
    a = me.auto_smooth_angle
    bm = bmesh.new()
    bm.from_mesh(me)
    for e in bm.edges:
        if len(e.link_faces) != 2 or e.calc_face_angle(0.0) > a:
            e.smooth = False
    bm.to_mesh(me)
    bm.free()


def join(objs, name, origin=None):
    objs = [o for o in objs if o is not None]
    for o in objs:
        sharpen(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        if hasattr(o.data, "use_auto_smooth"):
            o.data.use_auto_smooth = True
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    o.data.name = name
    o.data.validate()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if origin is not None:
        bpy.context.scene.cursor.location = origin
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return o


def shade(o, lofts, loose=0.075):
    """What's left of a skin after all that cutting is lit as if nobody had cut it."""
    me = o.data
    me.use_auto_smooth = True
    me.calc_normals_split()
    nrm = [l.normal.copy() for l in me.loops]
    m = o.matrix_world
    trees = [l.bvh() for l in lofts]
    for p in me.polygons:
        c = m @ p.center
        for tree, v, n, tris in trees:
            hit = tree.find_nearest(c, 0.12 + loose)
            if hit[0] is None:
                continue
            # (thickness and offset pieces count too, as long as they lie along the skin)
            f = p.normal
            if abs(f.dot(hit[1])) < 0.8 or hit[3] > loose:
                continue
            sg = 1.0 if f.dot(hit[1]) > 0 else -1.0
            for li in p.loop_indices:
                w = m @ me.vertices[me.loops[li].vertex_index].co
                h = tree.find_nearest(w, 0.2)
                if h[0] is None:
                    continue
                a, b, q = tris[h[2]]
                va, vb, vq = v[a], v[b], v[q]
                # barycentric weights of the nearest point
                e0, e1, e2 = vb - va, vq - va, h[0] - va
                d00, d01, d11 = e0.dot(e0), e0.dot(e1), e1.dot(e1)
                d20, d21 = e2.dot(e0), e2.dot(e1)
                den = d00 * d11 - d01 * d01
                if abs(den) < 1e-12:
                    nn = n[a]
                else:
                    y = (d11 * d20 - d01 * d21) / den
                    z = (d00 * d21 - d01 * d20) / den
                    nn = n[a] * (1 - y - z) + n[b] * y + n[q] * z
                if nn.length > 1e-6 and nn.normalized().dot(f * sg) > 0.55:
                    nrm[li] = nn.normalized() * sg
            break
    me.normals_split_custom_set([tuple(x) for x in nrm])
    me.update()
    return o


# ---------------------------------------------------------------- bits and pieces

def sweep(path, w, h, material, name=None, closed=False, up=Vector((0, 0, 1)), bev=0.3, cap=True):
    """A bar w wide (sideways) and h high along a path."""
    path = [Vector(p) for p in path]
    if bev <= 0.0:
        return _along(path, [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], material, name, closed, up, cap)
    b = min(w, h) * bev
    prof = [(-w / 2 + b, -h / 2), (w / 2 - b, -h / 2), (w / 2, -h / 2 + b), (w / 2, h / 2 - b),
            (w / 2 - b, h / 2), (-w / 2 + b, h / 2), (-w / 2, h / 2 - b), (-w / 2, -h / 2 + b)]
    return _along(path, prof, material, name, closed, up, cap)


def tube(path, r, material, name=None, n=8, closed=False, up=Vector((0, 0, 1)), cap=True):
    prof = [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    return _along([Vector(p) for p in path], prof, material, name, closed, up, cap)


def _along(path, prof, material, name, closed, up, cap):
    n, m = len(path), len(prof)
    verts, faces = [], []
    for i, p in enumerate(path):
        a = path[i - 1] if i > 0 or closed else p
        b = path[(i + 1) % n] if i < n - 1 or closed else p
        t = b - a
        if t.length < 1e-7:
            t = Vector((0, 1, 0))
        t.normalize()
        side = t.cross(up)
        if side.length < 1e-4:
            side = t.cross(Vector((1, 0, 0)))
        side.normalize()
        v = side.cross(t)
        verts += [tuple(p + side * q[0] + v * q[1]) for q in prof]
    for i in range(n if closed else n - 1):
        k = (i + 1) % n
        for j in range(m):
            q = (j + 1) % m
            faces.append((i * m + j, i * m + q, k * m + q, k * m + j))
    if cap and not closed:
        faces += [tuple(range(m)), tuple(range(n * m - 1, (n - 1) * m - 1, -1))]
    me = bpy.data.meshes.new(name or "Bar")
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    outward(bm)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name or "Bar", me)
    bpy.context.collection.objects.link(o)
    set_mat(o, material)
    for p in me.polygons:
        p.use_smooth = True
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(50)
    return o


def beam(p0, p1, t, material, name=None):
    """A square bar from p0 to p1."""
    return sweep([p0, p1], t, t, material, name)


def spin(profile, material, name=None, axis="x", at=(0, 0, 0), steps=32, sx=1.0, smooth=35.0):
    """A turned part: [(radius, along)] spun round an axis."""
    verts, faces = [], []
    n, m = steps, len(profile)
    for i in range(n):
        a = 2 * math.pi * i / n
        for r, h in profile:
            u, v = r * math.cos(a), r * math.sin(a)
            p = (h * sx, u, v) if axis == "x" else (u, h * sx, v) if axis == "y" else (u, v, h * sx)
            verts.append((p[0] + at[0], p[1] + at[1], p[2] + at[2]))
    for i in range(n):
        k = (i + 1) % n
        for j in range(m - 1):
            faces.append((i * m + j, k * m + j, k * m + j + 1, i * m + j + 1))
    me = bpy.data.meshes.new(name or "Turned")
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0002)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=0.0001)
    outward(bm)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name or "Turned", me)
    bpy.context.collection.objects.link(o)
    set_mat(o, material)
    for p in me.polygons:
        p.use_smooth = True
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(smooth)
    return o


def wheel(r, x, y, name, style="five", wide=0.21, z=None, tyre=0.33, colour=HUB):
    """A wheel: a tyre with grooves, a rim of some style, the brake behind it. Its origin is the hub."""
    z = r if z is None else z
    sx = 1.0 if x > 0 else -1.0
    h = wide / 2
    ri = r * (1.0 - tyre)                       # where the rim meets the rubber
    g = min(0.012, r * 0.03)
    prof = [(ri, -h * 0.86), (ri + (r - ri) * 0.5, -h * 1.02), (r * 0.965, -h * 0.86), (r, -h * 0.62)]
    for k in (-0.3, 0.0, 0.3):
        prof += [(r, h * (k - 0.07)), (r - g, h * (k - 0.055)), (r - g, h * (k + 0.055)), (r, h * (k + 0.07))]
    prof += [(r, h * 0.62), (r * 0.965, h * 0.86), (ri + (r - ri) * 0.5, h * 1.02), (ri, h * 0.86)]
    at = (x, y, z)
    parts = [spin(prof, RUBBER, at=at, sx=sx, steps=30, smooth=40)]
    if style == "off":
        for i in range(18):   # knobbles
            a = 2 * math.pi * i / 18
            for e in (-1, 1):
                parts.append(box((wide * 0.36, r * 0.17, r * 0.05), (x + e * wide * 0.33, y + math.cos(a + e * 0.09) * r * 0.99, z + math.sin(a + e * 0.09) * r * 0.99),
                                 RUBBER, bevel=0.0, rot=(a + e * 0.09 + R90, 0, 0)))
    face = h * 0.62
    # the barrel, dark inside, and its bright edge
    parts.append(spin([(ri * 0.985, -h * 0.8), (ri * 0.9, -h * 0.6), (ri * 0.9, h * 0.55), (ri * 0.95, h * 0.86), (ri * 1.01, h * 0.9), (ri * 1.01, h * 0.8)], colour, at=at, sx=sx))
    if style in ("steel", "cap", "off"):
        if style == "cap":
            parts.append(spin([(ri * 0.93, h * 0.74), (ri * 0.78, h * 0.98), (ri * 0.5, h * 1.0), (ri * 0.36, h * 1.2), (0.0, h * 1.28)], CHROME, at=at, sx=sx))
            for i in range(20):
                a = 2 * math.pi * i / 20
                parts.append(box((0.006, 0.012, ri * 0.24), (x + sx * h * 0.99, y + math.cos(a) * ri * 0.64, z + math.sin(a) * ri * 0.64), IRON, bevel=0.0, rot=(a - R90, 0, 0)))
        else:
            parts.append(spin([(ri * 0.92, h * 0.55), (ri * 0.74, h * 0.42), (ri * 0.52, h * 0.74), (ri * 0.3, h * 0.76), (ri * 0.27, h * 0.98), (0.0, h * 1.02)], colour, at=at, sx=sx))
            for i in range(8):
                a = 2 * math.pi * i / 8
                parts.append(cyl(ri * 0.085, 0.02, (x + sx * h * 0.55, y + math.cos(a) * ri * 0.66, z + math.sin(a) * ri * 0.66), BLACK, rot=(0, R90 - sx * 0.55 * 0, 0), verts=10))
    else:
        n, w0, w1, metal = {"five": (5, 0.32, 0.2, colour), "muscle": (5, 0.4, 0.3, colour), "multi": (10, 0.13, 0.09, colour), "sport": (7, 0.2, 0.1, colour)}[style]
        parts.append(spin([(ri * 0.9, -h * 0.2), (0.0, -h * 0.2)], BLACK, at=at, sx=sx))
        parts.append(spin([(ri * 0.62, -h * 0.1), (ri * 0.62, h * 0.05), (ri * 0.2, h * 0.05)], IRON, at=at, sx=sx, steps=28))   # the disc
        parts.append(box((wide * 0.24, ri * 0.5, ri * 0.24), (x + sx * h * 0.02, y - ri * 0.02, z + ri * 0.52), BRAKE, bevel=0.012))
        for i in range(n):
            a = 2 * math.pi * i / n + R90
            c, s = math.cos(a), math.sin(a)
            r0, r1 = ri * 0.16, ri * 0.95
            verts = []
            for rr, ww, x0, x1 in ((r0, w0, h * 0.42, h * 0.74), (r1, w1, h * 0.35, h * 0.82)):
                hw = ri * ww * 0.5
                for e in (-1, 1):
                    for xx, kk in ((x0, 1.0), (x1, 0.72)):
                        verts.append((x + sx * xx, y + c * rr - s * hw * e * kk, z + s * rr + c * hw * e * kk))
            me = bpy.data.meshes.new("Spoke")
            me.from_pydata(verts, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3), (0, 2, 6, 4)])
            bm = bmesh.new()
            bm.from_mesh(me)
            outward(bm)
            bm.to_mesh(me)
            bm.free()
            o = bpy.data.objects.new("Spoke", me)
            bpy.context.collection.objects.link(o)
            parts.append(finish(o, metal, bevel=ri * 0.03, segments=2))
        parts.append(spin([(ri * 0.27, h * 0.3), (ri * 0.25, h * 0.78), (ri * 0.14, h * 0.84), (ri * 0.12, h * 0.92), (0.0, h * 0.95)], metal, at=at, sx=sx, steps=20))
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3
            parts.append(cyl(ri * 0.026, 0.012, (x + sx * h * 0.83, y + math.cos(a) * ri * 0.19, z + math.sin(a) * ri * 0.19), CHROME, rot=(0, R90, 0), verts=6))
    return join(parts, name, origin=at)


def arch_cut(loft, y, r, zc, deep=0.34, wide=None):
    """What a wheel needs out of the body, on one side: (cutter for the right, for the left)."""
    w = wide or loft.wid(y) + 0.15
    out = []
    for sx in (1, -1):
        n = 28
        pts = [(y + r * math.cos(2 * math.pi * i / n), zc + r * math.sin(2 * math.pi * i / n)) for i in range(n)]
        lo, hi = sorted((sx * (loft.wid(y) - deep), sx * w))
        out.append(prism(pts, "x", lo, hi, BLACK, "Arch"))
    return out


def well(loft, y, r, zc, sx, deep=0.34, material=BLACK):
    """The dark inside of a wheel arch."""
    n = 18
    zb = loft.bot(y) + 0.01
    x1 = loft.side(y, max(zc, loft.bot(y) + 0.1), sx) - sx * deep
    a0 = math.asin(max(-1.0, min(1.0, (zb - zc) / r)))
    verts, faces = [], []
    for i in range(n + 1):
        a = a0 + (math.pi - 2 * a0) * i / n
        yy, zz = y + r * math.cos(a), zc + r * math.sin(a)
        verts.append((loft.side(yy, max(zz, zb), sx) - sx * 0.012, yy, zz))
        verts.append((x1, yy, zz))
    for i in range(n):
        faces.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    faces.append(tuple(2 * i + 1 for i in range(n + 1)))
    me = bpy.data.meshes.new("Well")
    me.from_pydata(verts, [], faces)
    # (it's looked at from the wheel's side)
    bm = bmesh.new()
    bm.from_mesh(me)
    c = Vector((x1 + sx * 0.1, y, zc))
    for f in bm.faces:
        f.normal_update()
        if f.normal.dot(c - f.calc_center_median()) < 0:
            f.normal_flip()
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Well", me)
    bpy.context.collection.objects.link(o)
    set_mat(o, material)
    return o


def lip(loft, y, r, zc, sx, material=TRIM, w=0.05, out=0.012, h=0.035, ends=0.02):
    """The edge round a wheel arch, following the side of the body."""
    n = 22
    zb = loft.bot(y) + ends
    a0 = math.asin(max(-1.0, min(1.0, (zb - zc) / r)))
    verts, faces = [], []
    for i in range(n + 1):
        a = a0 + (math.pi - 2 * a0) * i / n
        c, s = math.cos(a), math.sin(a)
        for rr, o_ in ((r - 0.004, -0.03), (r - 0.004, out), (r + w * 0.45, out + h * 0.35), (r + w, 0.002), (r + w, -0.02)):
            yy, zz = y + rr * c, zc + rr * s
            verts.append((loft.side(yy, max(min(zz, loft.top(yy) - 0.02), loft.bot(yy) + 0.02), sx) + sx * o_, yy, zz))
    for i in range(n):
        for j in range(4):
            faces.append((i * 5 + j, i * 5 + j + 1, (i + 1) * 5 + j + 1, (i + 1) * 5 + j))
    me = bpy.data.meshes.new("Lip")
    me.from_pydata(verts, [], faces if sx > 0 else [tuple(reversed(f)) for f in faces])
    o = bpy.data.objects.new("Lip", me)
    bpy.context.collection.objects.link(o)
    me.update()
    # (facing out)
    mid = me.polygons[len(me.polygons) // 2 + 2]
    if mid.normal.x * sx < 0:
        me.flip_normals()
    set_mat(o, material)
    for p in me.polygons:
        p.use_smooth = True
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(60)
    return o


def seat(x, y, z, w=0.5, h=0.62, mat_=SEAT, mat2=SEAT2, head=True, deep=0.46, lean=13.0):
    """A seat whose cushion's top is at z, its back at y - deep."""
    a = math.radians(lean)
    p = [box((w, deep, 0.16), (x, y - deep / 2 + 0.04, z - 0.08), mat_, bevel=0.05, segments=2, rot=(math.radians(4), 0, 0)),
         box((w * 0.6, deep * 0.82, 0.03), (x, y - deep / 2 + 0.05, z + 0.0), mat2, bevel=0.014, segments=1, rot=(math.radians(4), 0, 0))]
    c, s = math.cos(a), math.sin(a)
    by, bz = y - deep + 0.02, z - 0.03
    p.append(box((w, 0.13, h), (x, by - s * h / 2, bz + c * h / 2), mat_, bevel=0.05, segments=2, rot=(a, 0, 0)))
    p.append(box((w * 0.6, 0.03, h * 0.78), (x, by - s * h / 2 + 0.062, bz + c * h / 2 + 0.012), mat2, bevel=0.014, segments=1, rot=(a, 0, 0)))
    if head:
        n = 1 if w < 0.75 else 2 if w < 1.35 else 3
        for i in range(n):
            hx = x + (0.0 if n == 1 else (i / (n - 1) - 0.5) * w * 0.62)
            p.append(box((0.26, 0.09, 0.16), (hx, by - s * (h + 0.11), bz + c * (h + 0.11)), mat_, bevel=0.04, segments=2, rot=(a, 0, 0)))
            for e in (-0.06, 0.06):
                p.append(cyl(0.007, 0.09, (hx + e, by - s * (h + 0.01), bz + c * (h + 0.01)), CHROME, rot=(a, 0, 0), verts=6))
    return p


def steering(x, y, z, r=0.175, tilt=62.0):
    """The steering wheel (a part of its own, its origin at the hub, so it turns as you drive)."""
    t = math.radians(tilt)
    rim = spin([(r + 0.018 * math.cos(2 * math.pi * i / 8), 0.018 * math.sin(2 * math.pi * i / 8)) for i in range(9)], TRIM, axis="z", steps=26, smooth=80)
    bits = [rim, spin([(0.052, -0.02), (0.052, 0.012), (0.03, 0.02), (0.0, 0.02)], INNER, axis="z", steps=16)]
    for a in (0.0, math.pi, -R90):
        bits.append(sweep([(0.03 * math.cos(a), 0.03 * math.sin(a), 0.004), (r * math.cos(a), r * math.sin(a), 0.0)], 0.03, 0.014, TRIM))
    o = join(bits, "SteeringWheel")
    # (drawn lying down, then tipped towards the driver: it turns round its own upright)
    o.rotation_euler = (t, 0, 0)
    o.location = (x, y, z)
    return o


def plate(s, x, y, z, front, w=0.5, h=0.12):
    rz = math.pi if front else 0.0
    sg = 1.0 if front else -1.0
    return [box((w, 0.012, h), (x, y, z), PLATE, bevel=0.004, segments=1),
            box((w + 0.03, 0.01, h + 0.03), (x, y - sg * 0.004, z), TRIM, bevel=0.004, segments=1),
            text(s, (x, y + sg * 0.008, z), h * 0.62, INK, rot=(R90, 0, rz), extrude=0.002)]


def save(kind, far, notes):
    """Writes the car, what the game has to know about it (`notes`) and `far`, its plain double for a long way off (car_bake.gd makes what the
    game loads out of them)."""
    n = 0
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o != far:
            n += sum(len(p.vertices) - 2 for p in o.data.polygons)
    m = sum(len(p.vertices) - 2 for p in far.data.polygons)
    hold = [o for o in bpy.context.scene.objects if o != far]
    for o in hold:
        o.hide_set(True)
        o.select_set(False)
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "car_raw")
    os.makedirs(out, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    far.select_set(True)
    bpy.context.view_layer.objects.active = far
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, kind + "_far.glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    kill(far)
    for o in hold:
        o.hide_set(False)
    export(os.path.join(out, kind + ".glb"))
    with open(os.path.join(out, kind + ".json"), "w") as f:
        json.dump(notes, f, indent=1)
    print("CAR %s: %d triangles, far %d" % (kind, n, m))
