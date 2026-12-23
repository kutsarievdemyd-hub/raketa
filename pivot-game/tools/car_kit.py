"""The parts every car, bus and van of Fragile Movers is made with (see make_cars.py).

A body is a skin stretched over a row of cross-sections (Loft): hollow, a few centimetres thick.
Wheel arches, windows, doors, bonnet and boot are really cut out of it, so there's a seat behind
the door that fell off and an engine under the bonnet; panes, lamps and stripes are pieces of the
same skin a little further in or out, so they follow its curves exactly.

Model front is Blender +Y (Godot -Z), the ground is z = 0, the driver sits on the left (-x).
"""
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
CUT = mat("CarCut", "#FF00FF", 0.9)                     # what a cutter leaves on what it's only used to shape
BLACK = mat("CarDark", "#101114", 0.9)                  # the gaps between the panels


def set_mat(o, *mats):
    o.data.materials.clear()
    for m in mats:
        o.data.materials.append(m)


def pchip(pts):
    """A smooth curve through [(y, value), ...] that never overshoots."""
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
    """A closed skin over cross-sections from y0 (the tail) to y1 (the nose)."""

    def __init__(s, y0, y1, wid, bot, top, mid=0.58, low=0.93, high=0.96, crown=0.04, r=0.07, nose=0.12, tail=0.12,
                 step=0.13, bow=0.0, keys=(), rb=0.05, deck=5):
        s.y0, s.y1 = y0, y1
        s.wid, s.bot, s.top, s.mid = pchip(wid), pchip(bot), pchip(top), pchip(mid)
        s.low, s.high, s.crown, s.r = pchip(low), pchip(high), pchip(crown), pchip(r)
        s.nose, s.tail, s.step, s.bow, s.keys, s.rb, s.deck = nose, tail, step, bow, list(keys), rb, deck
        s._bvh = None

    def _ends(s, y, d):
        """How much the ends' rounding takes off all round at y."""
        out = 0.0
        for end, r in ((s.y1 - d, s.nose), (s.y0 + d, s.tail)):
            r = max(r - d * 0.6, 0.012)
            k = r - abs(end - y)
            if k > 0.0:
                out = max(out, r - math.sqrt(max(r * r - k * k, 0.0)))
        return out

    def section(s, y, d=0.0, down=0.0):
        e = s._ends(y, d)
        slope = (s.top(y + 0.02) - s.top(y - 0.02)) / 0.04
        w = max(s.wid(y) - d - e, 0.03)
        zt = s.top(y) - d * math.sqrt(1.0 + slope * slope) - e
        zb = s.bot(y) + d + e - down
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
        for t in (0.35, 0.7, 1.0):
            pts.append((w - (w - wt) * (1.0 - math.cos(t * R90)), zs + (zt - r - zs) * t))
        for a in (22.5, 45.0, 67.5, 90.0):
            a = math.radians(a)
            pts.append((wt - r + r * math.cos(a), zt - r + r * math.sin(a)))
        n = s.deck
        for i in range(1, n + 1):
            x = (wt - r) * (1.0 - i / n)
            pts.append((x, zt + cr * (1.0 - (x / max(wt - r, 1e-4)) ** 2)))
        return pts

    def stations(s, d=0.0):
        a, b = s.y0 + d, s.y1 - d
        rt, rn = max(s.tail - d * 0.6, 0.012), max(s.nose - d * 0.6, 0.012)
        ys = []
        for i in range(5):
            t = math.radians(i * 22.5)
            ys.append(a + rt * (1.0 - math.cos(t)) if False else a + rt - rt * math.cos(t))
            ys.append(b - rn + rn * math.cos(t))
        n = max(2, int(round((b - rn - a - rt) / s.step)))
        for i in range(1, n):
            ys.append(a + rt + (b - rn - a - rt) * i / n)
        for y in s.keys:
            if a + rt < y < b - rn:
                ys = [q for q in ys if abs(q - y) > s.step * 0.35] + [y]
        ys = sorted(ys)
        out = [ys[0]]
        for y in ys[1:]:
            if y - out[-1] > 0.0025:
                out.append(y)
        return out

    def _shift(s, y, x):
        """A windscreen bows forward in the middle, a rear window backward."""
        if not s.bow:
            return y
        mid, half = (s.y0 + s.y1) / 2, (s.y1 - s.y0) / 2
        f = max(-1.0, min(1.0, (y - mid) / half))
        k = 1.0 - min(1.0, abs(x) / max(s.wid(y), 0.01)) ** 2
        return y + s.bow * math.copysign(abs(f) ** 1.6, f) * k

    def rings(s, d=0.0, down=0.0):
        out = []
        for y in s.stations(d):
            half = s.section(y, d, down)
            ring = half + [(-x, z) for x, z in reversed(half[1:-1])]
            out.append([Vector((x, s._shift(y, x), z)) for x, z in ring])
        return out

    def mesh(s, d=0.0, material=PAINT, down=0.0, name="Loft"):
        rings = s.rings(d, down)
        m = len(rings[0])
        verts = [v for r in rings for v in r]
        faces = []
        for i in range(len(rings) - 1):
            for j in range(m):
                k = (j + 1) % m
                faces.append((i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j))
        # the ends: rings drawn together towards the middle
        for idx, flip in ((0, True), (len(rings) - 1, False)):
            ring = rings[idx]
            c = sum(ring, Vector()) / m
            prev = [idx * m + j for j in range(m)]
            for k in (0.6, 0.25):
                base = len(verts)
                verts += [c + (v - c) * k for v in ring]
                now = [base + j for j in range(m)]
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
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0008)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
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

    def side(s, y, z, d=0.0):
        """x of the right side at height z."""
        pts = s.section(y, d)
        best = 0.0
        for (x0, z0), (x1, z1) in zip(pts[2:], pts[3:]):
            if min(z0, z1) - 1e-6 <= z <= max(z0, z1) + 1e-6:
                t = 0.0 if abs(z1 - z0) < 1e-9 else (z - z0) / (z1 - z0)
                best = max(best, x0 + (x1 - x0) * t)
        return best if best > 0.0 else pts[8][0]

    def deck_z(s, y, x=0.0, d=0.0):
        """z of the top at (x, y)."""
        pts = s.section(y, d)[11:]
        x = abs(x)
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            if min(x0, x1) - 1e-6 <= x <= max(x0, x1) + 1e-6:
                t = 0.0 if abs(x1 - x0) < 1e-9 else (x - x0) / (x1 - x0)
                return z0 + (z1 - z0) * t
        return pts[0][1]

    def plan(s, z, front=True, d=0.0, back=0.7, n=22):
        """The outline seen from above at height z, round the nose (or the tail), from the right side to the left."""
        end = s.y1 - d if front else s.y0 + d
        r = s.nose if front else s.tail
        sgn = 1.0 if front else -1.0
        ys = [end - sgn * back + sgn * (back - r) * i / 8 for i in range(8)]
        ys += [end - sgn * r + sgn * r * math.sin(math.radians(i * 10)) for i in range(10)]
        right = []
        for y in ys:
            pts = s.section(y, d)
            lo, hi = pts[4][1], pts[10][1]
            right.append(Vector((s.side(y, min(max(z, lo), hi), d), y, z)))
        x = right[-1].x
        mid = [Vector((x * (1 - 2 * i / 7), right[-1].y, z)) for i in range(1, 7)]
        return right + mid + [Vector((-v.x, v.y, v.z)) for v in reversed(right)]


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


def boolean(a, b, op="DIFFERENCE"):
    bpy.context.view_layer.objects.active = a
    m = a.modifiers.new("Cut", "BOOLEAN")
    m.object = b
    m.operation = op
    m.solver = "EXACT"
    m.material_mode = "TRANSFER"
    bpy.ops.object.modifier_apply(modifier=m.name)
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
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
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
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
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


def join(objs, name, origin=None):
    objs = [o for o in objs if o is not None]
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
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if origin is not None:
        bpy.context.scene.cursor.location = origin
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return o


def shade(o, lofts, near=0.009):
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
            hit = tree.find_nearest(c, 0.12)
            if hit[0] is None:
                continue
            # (thickness and offset pieces count too, as long as they lie along the skin)
            f = p.normal
            if abs(f.dot(hit[1])) < 0.8 or hit[3] > 0.075:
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
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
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
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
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
    parts = [spin(prof, RUBBER, at=at, sx=sx, steps=36, smooth=40)]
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
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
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
    x1 = sx * (loft.wid(y) - deep)
    a0 = math.asin(max(-1.0, min(1.0, (zb - zc) / r)))
    verts, faces = [], []
    for i in range(n + 1):
        a = a0 + (math.pi - 2 * a0) * i / n
        yy, zz = y + r * math.cos(a), zc + r * math.sin(a)
        verts.append((sx * (loft.side(yy, max(zz, zb), 0.012)), yy, zz))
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
            verts.append((sx * (loft.side(yy, max(min(zz, loft.top(yy) - 0.02), loft.bot(yy) + 0.02)) + o_), yy, zz))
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
    # (drawn lying down, then tipped towards the driver)
    o.data.transform(Matrix.Rotation(t, 4, "X"))
    o.location = (x, y, z)
    return o


def plate(s, x, y, z, front, w=0.5, h=0.12):
    rz = math.pi if front else 0.0
    sg = 1.0 if front else -1.0
    return [box((w, 0.012, h), (x, y, z), PLATE, bevel=0.004, segments=1),
            box((w + 0.03, 0.01, h + 0.03), (x, y - sg * 0.004, z), TRIM, bevel=0.004, segments=1),
            text(s, (x, y + sg * 0.008, z), h * 0.62, INK, rot=(R90, 0, rz), extrude=0.002)]


def far_copy(kind, tris=1500, drop=("Interior", "SteeringWheel", "Engine", "Junk", "Driver")):
    """The same car for when it's a long way off: one plain mesh of about `tris` triangles."""
    src = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.split(".")[0] in drop]
    cps = []
    for o in src:
        c = copy(o)
        c.matrix_world = o.matrix_world.copy()
        me = c.data
        names = [m.name for m in me.materials]
        bad = [i for i, n in enumerate(names) if n in ("CarInner", "Ink", "CarBrake", "CarIron", "CarDark") and not o.name.startswith("Wheel")]
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in bad], context="FACES")
        bm.to_mesh(me)
        bm.free()
        if len(me.polygons):
            cps.append(c)
        else:
            kill(c)
    o = join(cps, kind + "_far")
    if o.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.004)
    bm.to_mesh(o.data)
    bm.free()
    d = o.modifiers.new("Less", "DECIMATE")
    d.ratio = min(1.0, tris / max(n, 1))
    d.use_symmetry = False
    bpy.ops.object.modifier_apply(modifier=d.name)
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.use_auto_smooth = True
    o.data.auto_smooth_angle = math.radians(48)
    return o


def save(kind, tris=1500):
    """Writes the car and its plain far-off double."""
    n = 0
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            n += sum(len(p.vertices) - 2 for p in o.data.polygons)
    far = far_copy(kind, tris)
    m = len(far.data.polygons)
    hold = [o for o in bpy.context.scene.objects if o != far]
    for o in hold:
        o.hide_set(True)
        o.select_set(False)
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "models")
    bpy.ops.object.select_all(action="DESELECT")
    far.select_set(True)
    bpy.context.view_layer.objects.active = far
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, kind + "_far.glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    kill(far)
    for o in hold:
        o.hide_set(False)
    export(kind + ".glb")
    print("CAR %s: %d triangles, far %d" % (kind, n, m))
