"""What the big things that stay put are made with: towers, hangars, piers, roofs, rides (make_airport.py
and the like). They're modelled in parts; every part that's solid is a body of its own in the game, so
it can be knocked down on its own. Surfaces aren't painted here: a material's name says which of the
town's own textures it gets, how big and in what colour (T), or that it's a plain colour (F), a light
that's always on (G), one that comes on at night (L) or glass (W).

    a = Arch("ap_tower")
    a.part("Shaft", [objects], col=[(cx, cy, cz, sx, sy, sz), ...], made="stone")
    a.save()

writes tools/arch_raw/<name>.glb and .json; tools/arch_bake.gd makes assets/arch/<name>.res of them.
The model's front is Blender +Y (Godot -Z), the ground is z = 0.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import (CUT, R90, _along, beam, both, boolean, copy, cut, flat_poly, grow, join, kill, pchip, prism, repaint, rounded, set_mat, slab,  # noqa: E402,F401
                     spin, sweep, tube)
from make_models import box, cyl, export, finish, lathe, mat, reset, sphere, text, torus  # noqa: E402,F401

RAW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "arch_raw")


def rad(a):
    return math.radians(a)


def T(tex, tile, col="#FFFFFF", rough=1.0, thin=False, grime=0.8):
    """One of the town's textures: a repeat of it is `tile` metres, times a colour."""
    c = col.lstrip("#").upper()
    return mat("T_%s_%g_%s_%g_%g%s" % (tex, tile, c, rough, grime, "_thin" if thin else ""), "#" + c, 0.8)


def F(col, rough=0.6, metal=0.0, thin=False):
    c = col.lstrip("#").upper()
    return mat("F_%s_%g_%g%s" % (c, rough, metal, "_thin" if thin else ""), "#" + c, rough, metal)


def G(col, energy=2.0):
    c = col.lstrip("#").upper()
    return mat("G_%s_%g" % (c, energy), "#" + c, 0.5, emit="#" + c)


def L(col, energy=1.6, day="#D9DEDF"):
    c = col.lstrip("#").upper()
    return mat("L_%s_%g_%s" % (c, energy, day.lstrip("#").upper()), "#" + c, 0.3, emit="#" + c)


def B(col, energy=3.0, how="blink", when=0.0):
    """A light that blinks, or flashes ("flash"), `when` in its turn."""
    c = col.lstrip("#").upper()
    return mat("B_%s_%g_%d_%g" % (c, energy, 3 if how == "flash" else 2, when), "#" + c, 0.5, emit="#" + c)


def V(energy=1.0):
    """Lava: it creeps, with a crust that tears and closes."""
    return mat("V_%g" % energy, "#FF5A10", 0.6, emit="#FF5A10")


def W(kind="clear"):
    """Glass: "clear" (you look in and out), "dark" (a pane with the sky in it: nothing behind it)."""
    m = mat("W_" + kind, "#9CC4DC" if kind == "clear" else "#223344", 0.05, 0.3)
    return m


def _godot(v):
    return [round(v[0], 4), round(v[2], 4), round(-v[1], 4)]


class Arch:
    def __init__(s, name):
        reset()
        s.name = name
        s.parts = []
        s.info = {"parts": {}, "lights": [], "spots": {}}

    def part(s, name, objs, col=None, made=None, fixed=False, at=None, walk=None, on=None, spec=None, turns=None, ghost=False):
        """`col`: "box" (its own box), or a list of boxes (cx, cy, cz, sx, sy, sz[, (rx, ry, rz)]).
        `walk`: objects whose faces you walk on just as they are (stairs that wind, a mound); they
        aren't drawn. `made`: stone, metal, wood or glass (how it breaks). `fixed`: it never does.
        `on`: the parts that hold it up (it comes down when half of them are gone). `spec`: how it
        gives way (solids.gd: [how, from what speed, mass, pieces]), if not as its box says.
        `turns`: [x, y, z axis, turns a second] for a radar. `ghost`: nothing's solid about it, but
        it goes when what it's `on` goes."""
        o = join(objs, name, origin=at)
        org = Vector(at) if at is not None else Vector()
        e = {"boxes": []}
        if col == "box":
            lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]
            hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
            col = [tuple((lo[i] + hi[i]) / 2 + org[i] for i in range(3)) + tuple(max(hi[i] - lo[i], 0.02) for i in range(3))]
        for b in col or []:
            c = Vector(b[:3]) - org
            q = Euler(b[6] if len(b) > 6 else (0, 0, 0)).to_quaternion()
            e["boxes"].append(_godot(c) + [round(q.x, 5), round(q.z, 5), round(-q.y, 5), round(q.w, 5)] + [round(b[3], 4), round(b[5], 4), round(b[4], 4)])
        if made:
            e["made"] = made
        if fixed:
            e["fixed"] = True
        if on:
            e["on"] = [on] if isinstance(on, str) else list(on)
        if spec:
            e["spec"] = spec
        if turns:
            e["turns"] = _godot(turns[:3]) + [turns[3]]
        if ghost:
            e["ghost"] = True
        if walk:
            w = join(walk, "WALK_" + name)
            if at is not None:
                w.data.transform(Matrix.Translation(-org))
        s.info["parts"][name] = e
        s.parts.append(o)
        return o

    def light(s, x, y, z, col="#FFF1DC", energy=1.0, reach=6.0, night=False, spot=None):
        """A lamp: `spot` (direction, angle) for a floodlight."""
        e = {"at": _godot((x, y, z)), "col": col, "energy": energy, "reach": reach, "night": night}
        if spot:
            e["dir"], e["angle"] = _godot(spot[0]), spot[1]
        s.info["lights"].append(e)

    def spot(s, name, x, y, z=0.0, face=(0, 1)):
        """Somewhere the game puts somebody or something: where, and which way they look."""
        s.info["spots"].setdefault(name, []).append(_godot((x, y, z)) + [round(math.atan2(-face[0], face[1]), 4)])

    def save(s):
        n = sum(len(p.vertices) - 2 for o in s.parts for p in o.data.polygons)
        os.makedirs(RAW, exist_ok=True)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=os.path.join(RAW, s.name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
        with open(os.path.join(RAW, s.name + ".json"), "w") as f:
            json.dump(s.info, f, indent=1)
        print("ARCH %s: %d parts, %d triangles" % (s.name, len(s.parts), n))


# ------------------------------------------------------------------ shapes that come up again and again

def bx(x0, x1, y0, y1, z0, z1, m, bevel=0.0, segments=1):
    """A box from corner to corner."""
    return box((x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), m, bevel=bevel, segments=segments)


def bars(path, posts, h, m, r=0.025, rails=(1.0, 0.5), step=1.2, closed=False):
    """A railing along a path: posts every `step`, rails at these parts of its height."""
    out = []
    pts = [Vector(p) for p in path]
    for k in rails:
        out.append(tube([p + Vector((0, 0, h * k)) for p in pts], r, m, n=6, closed=closed))
    segs = list(zip(pts, pts[1:] + (pts[:1] if closed else [])))
    if not closed:
        segs = segs[:len(pts) - 1]
    for a, b in segs:
        d = (b - a).length
        n = max(1, int(round(d / step)))
        for i in range(n + (0 if closed else 1)):
            p = a + (b - a) * (i / n)
            out.append(cyl(posts, h, (p.x, p.y, p.z + h / 2), m, verts=6))
    return out


def ring(r0, r1, z0, z1, m, a0=0.0, a1=360.0, n=48, name="Ring"):
    """A flat ring (or a piece of one) with some thickness."""
    whole = abs(a1 - a0) >= 359.9
    k = n if whole else n + 1
    v, f = [], []
    for i in range(k):
        a = rad(a0 + (a1 - a0) * i / n)
        c, s = math.cos(a), math.sin(a)
        for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1)):
            v.append((r * c, r * s, z))
    for i in range(n):
        j = (i + 1) % k
        for q in range(4):
            p = (q + 1) % 4
            f.append((i * 4 + q, i * 4 + p, j * 4 + p, j * 4 + q))
    if not whole:
        f += [(3, 2, 1, 0), tuple(n * 4 + q for q in range(4))]
    return raw(v, f, m, name)


def raw(verts, faces, m, name="Raw", smooth=False, angle=35.0, out=True):
    import bmesh
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if out:
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        if bm.calc_volume(signed=True) < 0.0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        bm.to_mesh(me)
        bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    set_mat(o, m)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
        me.use_auto_smooth = True
        me.auto_smooth_angle = rad(angle)
    return o


def quad(a, b, c, d, m, name="Quad"):
    return raw([a, b, c, d], [(0, 1, 2, 3)], m, name, out=False)


def lathe_shell(prof, m, steps=48, smooth=35.0, at=(0, 0, 0), name="Turned"):
    """A turned thing with walls: prof [(r, z), ...] is its outline, round and back again."""
    return spin(prof + [prof[0]], m, name=name, axis="z", steps=steps, smooth=smooth, at=at)


def letters(s, at, size, m, face=(0, 1), extrude=0.02, align="CENTER", res=2):
    """Writing that stands on a wall, read by whoever looks at it from the side `face`."""
    bpy.ops.object.text_add(location=at, rotation=(R90, 0, math.atan2(-face[0], face[1]) + math.pi))
    o = bpy.context.object
    o.data.body = s
    o.data.size = size
    o.data.resolution_u = res
    o.data.extrude = extrude
    o.data.align_x = align
    o.data.align_y = "CENTER"
    bpy.ops.object.convert(target="MESH")
    return finish(bpy.context.object, m, smooth=False)


def wall(axis, at, thick, u0, u1, z0, z1, m, holes=(), inner=None, skin=0.03):
    """A straight wall along "x" (its middle at y = `at`) or "y" (its middle at x = `at`), from u0 to u1, with
    rectangular holes [(u0, u1, z0, z1), ...]: ([objects], [solid boxes]). `inner`: what it's lined with
    on its + side (or, if it's a pair, on - and +)."""
    cuts = sorted({u0, u1} | {h[0] for h in holes} | {h[1] for h in holes})
    boxes = []
    for a, b in zip(cuts, cuts[1:]):
        mid = (a + b) / 2
        mine = sorted([(h[2], h[3]) for h in holes if h[0] < mid < h[1]])
        z = z0
        for lo, hi in mine:
            if lo > z + 1e-4:
                boxes.append((a, b, z, lo))
            z = max(z, hi)
        if z < z1 - 1e-4:
            boxes.append((a, b, z, z1))
    # (pieces side by side with the same foot and head are one)
    grown = []
    for bx_ in boxes:
        if grown and abs(grown[-1][1] - bx_[0]) < 1e-4 and abs(grown[-1][2] - bx_[2]) < 1e-4 and abs(grown[-1][3] - bx_[3]) < 1e-4:
            grown[-1] = (grown[-1][0], bx_[1], bx_[2], bx_[3])
        else:
            grown.append(bx_)
    objs, cols = [], []
    sides = (None, None) if inner is None else inner if isinstance(inner, (tuple, list)) else (None, inner)
    for a, b, lo, hi in grown:
        def one(t0, t1, mm):
            if axis == "x":
                return bx(a, b, at + t0, at + t1, lo, hi, mm)
            return bx(at + t0, at + t1, a, b, lo, hi, mm)
        t0, t1 = -thick / 2, thick / 2
        if sides[0]:
            objs.append(one(t0, t0 + skin, sides[0]))
            t0 += skin
        if sides[1]:
            objs.append(one(t1 - skin, t1, sides[1]))
            t1 -= skin
        objs.append(one(t0, t1, m))
        c = ((a + b) / 2, at, (lo + hi) / 2, b - a, thick, hi - lo) if axis == "x" else (at, (a + b) / 2, (lo + hi) / 2, thick, b - a, hi - lo)
        cols.append(c)
    return objs, cols


def frame(axis, at, u0, u1, z0, z1, m, w=0.07, deep=0.1, glass=True, bars_u=0, bars_z=0, thin=0.045):
    """A window: its frame, its bars, its pane."""
    out = []

    def one(a, b, lo, hi, d):
        return bx(a, b, at - d / 2, at + d / 2, lo, hi, m) if axis == "x" else bx(at - d / 2, at + d / 2, a, b, lo, hi, m)
    out += [one(u0, u1, z0, z0 + w, deep), one(u0, u1, z1 - w, z1, deep), one(u0, u0 + w, z0 + w, z1 - w, deep), one(u1 - w, u1, z0 + w, z1 - w, deep)]
    for i in range(bars_u):
        u = u0 + (u1 - u0) * (i + 1) / (bars_u + 1)
        out.append(one(u - thin / 2, u + thin / 2, z0 + w, z1 - w, deep * 0.7))
    for i in range(bars_z):
        z = z0 + (z1 - z0) * (i + 1) / (bars_z + 1)
        out.append(one(u0 + w, u1 - w, z - thin / 2, z + thin / 2, deep * 0.7))
    if glass:
        p = [(u0 + w, z0 + w), (u1 - w, z0 + w), (u1 - w, z1 - w), (u0 + w, z1 - w)]
        m2 = W() if glass is True else glass
        if m2.name.startswith("W_dark"):
            # (drawn from one side only: one pane for each)
            for k, q in ((0.004, p), (-0.004, p[::-1])) if axis == "y" else ((-0.004, p), (0.004, p[::-1])):
                out.append(quad(*[(u, at + k, z) if axis == "x" else (at + k, u, z) for u, z in q], m2))
        else:
            out.append(quad(*[(u, at, z) if axis == "x" else (at, u, z) for u, z in p], m2))
    return out


def words(s, at, size, m, face=(0, 1), res=1, extrude=0.0, align="CENTER"):
    """Small writing: flat, few corners."""
    return letters(s, at, size, m, face=face, extrude=extrude, align=align, res=res)


def ribbed(p0, p1, z0, z1, m, pitch=0.3, deep=0.045):
    """A wall of corrugated sheet from p0 to p1 (x, y): one skin, seen from both sides (give it a thin one)."""
    a, b = Vector((p0[0], p0[1], 0)), Vector((p1[0], p1[1], 0))
    d = b - a
    n = max(1, int(round(d.length / pitch)))
    t = d / n
    side = Vector((-d.y, d.x, 0)).normalized() * deep
    pts = []
    for i in range(n):
        o = a + t * i
        pts += [o, o + t * 0.35, o + t * 0.5 + side, o + t * 0.85 + side]
    pts.append(b)
    top = z1 if callable(z1) else (lambda x, y: z1)
    v = [(p.x, p.y, z0) for p in pts] + [(p.x, p.y, top(p.x, p.y)) for p in pts]
    k = len(pts)
    return raw(v, [(i, i + 1, k + i + 1, k + i) for i in range(k - 1)], m, "Ribbed", out=False)


def roofing(prof, x0, x1, m, pitch=0.6, deep=0.05):
    """A curved roof of corrugated sheet: `prof` [(y, z), ...] pushed along x."""
    n = max(1, int(round((x1 - x0) / pitch)))
    t = (x1 - x0) / n
    xs = []
    for i in range(n):
        xs += [(x0 + t * i, 0.0), (x0 + t * (i + 0.6), 0.0), (x0 + t * (i + 0.7), deep), (x0 + t * (i + 0.9), deep)]
    xs.append((x1, 0.0))
    v = [(x, y, z + dz) for x, dz in xs for y, z in prof]
    k = len(prof)
    f = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(len(xs) - 1) for j in range(k - 1)]
    return raw(v, f, m, "Roofing", out=False, smooth=True, angle=25)


def curved(prof, x0, x1, m, thick=None, name="Shell"):
    """A curved slab: `prof` [(y, z), ...] is its upper side, `thick` what's under it (or a list)."""
    k = len(prof)
    th = thick if isinstance(thick, (list, tuple)) else [thick] * k
    ring_ = [(y, z) for y, z in prof] + [(y, z - t) for (y, z), t in reversed(list(zip(prof, th)))]
    return prism(ring_, "x", x0, x1, m, name)


def underside(o, m, below=-0.3):
    """The faces of `o` that look down get another material."""
    if m.name not in [q.name for q in o.data.materials]:
        o.data.materials.append(m)
    i = [q.name for q in o.data.materials].index(m.name)
    for p in o.data.polygons:
        if p.normal.z < below:
            p.material_index = i
    return o


def turned(o, a=90.0, at=(0, 0, 0)):
    """The thing turned round its foot (and put somewhere)."""
    for q in o if isinstance(o, list) else [o]:
        q.data.transform(Matrix.Translation(at) @ Matrix.Rotation(rad(a), 4, "Z") @ q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
    return o


def hbeam(p0, p1, w, h, m, up=Vector((0, 0, 1)), t=0.03):
    """A steel girder: two flanges and a web."""
    a, b = Vector(p0), Vector(p1)
    d = (b - a).normalized()
    side = d.cross(up)
    if side.length < 1e-3:
        side = d.cross(Vector((1, 0, 0)))
    side.normalize()
    v = side.cross(d)
    prof = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, -h / 2 + t), (t / 2, -h / 2 + t), (t / 2, h / 2 - t), (w / 2, h / 2 - t), (w / 2, h / 2), (-w / 2, h / 2),
            (-w / 2, h / 2 - t), (-t / 2, h / 2 - t), (-t / 2, -h / 2 + t), (-w / 2, -h / 2 + t)]
    n = len(prof)
    vs = [tuple(p + side * q[0] + v * q[1]) for p in (a, b) for q in prof]
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    caps = [(0, 1, 2, 11), (3, 4, 9, 10), (5, 6, 7, 8)]
    fs += caps + [tuple(n + i for i in reversed(c)) for c in caps]
    return raw(vs, fs, m, "Girder")


def arcp(r, a, z=0.0):
    """A point on a circle (degrees)."""
    return Vector((r * math.cos(rad(a)), r * math.sin(rad(a)), z))


def tier(r0, r1, z0, z1, n=12, gaps=(), a0=0.0):
    """Solid boxes that make a round wall between radius r0 and r1; `gaps`: which of the n are missing."""
    out = []
    step = 360.0 / n
    rm = (r0 + r1) / 2
    for i in range(n):
        if i in gaps:
            continue
        a = a0 + step * i
        w = 2 * r1 * math.tan(rad(step / 2))
        p = arcp(rm, a)
        out.append((p.x, p.y, (z0 + z1) / 2, r1 - r0, w, z1 - z0, (0, 0, rad(a))))
    return out


def helix(r0, r1, a0, a1, z0, z1, m, n=8, name="Helix", thick=0.0):
    """The slope a winding stair makes (what you walk on): n pieces a turn's eighth."""
    k = max(2, int(abs(a1 - a0) / 45.0 * n / 2))
    v, f = [], []
    for i in range(k + 1):
        t = i / k
        a = a0 + (a1 - a0) * t
        z = z0 + (z1 - z0) * t
        v += [arcp(r0, a, z), arcp(r1, a, z)]
        if thick:
            v += [arcp(r0, a, z - thick), arcp(r1, a, z - thick)]
    s = 4 if thick else 2
    for i in range(k):
        q = i * s
        f.append((q, q + 1, q + s + 1, q + s))
        if thick:
            f.append((q + 3, q + 2, q + s + 2, q + s + 3))
            f.append((q + 1, q + 3, q + s + 3, q + s + 1))
            f.append((q + 2, q, q + s, q + s + 2))
    o = raw(v, f, m, name, out=False)
    # (what you stand on faces up)
    up = sum(p.normal.z * p.area for p in o.data.polygons if True)
    if not thick and up < 0:
        o.data.flip_normals()
    if thick:
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.to_mesh(o.data)
        bm.free()
        if o.data.polygons[0].normal.z < 0:
            o.data.flip_normals()
    return o


def main(all_, prefix=""):
    only = [k for k in os.environ.get("ONLY", "").split(",") if k]
    for k, f in all_.items():
        if not only or k in only:
            f()
