"""What the trains of Fragile Movers are made with (make_rail.py, make_wagons.py), on top of the
aircraft's kit: walls with windows in them, boards, bogies, couplers, ladders and rivets.

Model front is Blender +Y (Godot -Z), z = 0 is the top of the rails, the origin is the middle.
Everything's built twice by the same lines, as it is and `plain` (for a long way off).
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

from plane_kit import *  # noqa: F401,F403
from plane_kit import Air, kit_join  # noqa: F401
from make_models import text  # noqa: F401

pi = math.pi
R90 = pi / 2

GRIME = mat("RailGrime", "#2C2A29", 0.8, 0.2)              # what hangs under everything
FRAMEM = mat("RailFrame", "#3B3C40", 0.62, 0.35)
WHEELM = mat("RailWheel", "#4A4643", 0.6, 0.6)
TREAD = mat("RailTread", "#C6CACF", 0.2, 0.95)
SPRINGM = mat("RailSpring", "#5E4B41", 0.7, 0.4)
YELLOW = mat("RailYellow", "#FFC93C", 0.45, 0.05)
HAZARD = mat("RailHazard", "#1B1C1F", 0.55)
CREAM_ = mat("RailCream", "#F3E8CF", 0.45, 0.05)
REDM = mat("RailRed", "#B4322A", 0.5, 0.05)
WHITEM = mat("RailWhite", "#F3F1EA", 0.5)
MINT = mat("RailMint", "#A9C4AF", 0.7)
MINT2 = mat("RailMint2", "#7E9C88", 0.7)
DECKM = mat("RailDeck", "#565A60", 0.6, 0.45)
GALV = mat("RailGalv", "#A9B0B7", 0.42, 0.7)
BRASS = mat("RailBrass", "#D8A73B", 0.25, 0.9)
COPPER = mat("RailCopper", "#B5673A", 0.3, 0.9)
WARM = mat("TaxiSign", "#FFE7BE", 0.3, emit="#FFE2B0")
FIRE = mat("ScreenGround", "#FF7A1E", 0.6, emit="#FF7A1E")
HOSE = mat("RailHose", "#17181A", 0.75)
SOOT = mat("RailSoot", "#1A1918", 0.95)
ROOFM = mat("RailRoof", "#4C5057", 0.7, 0.3)
PLANKS = [mat("RailPlank%d" % i, c, 0.82) for i, c in enumerate(("#A9794C", "#9C6E44", "#B28457", "#8F6440"))]
FLOORS = [mat("RailFloor%d" % i, c, 0.85) for i, c in enumerate(("#8A6C4E", "#7E6147", "#957757", "#71563E"))]
PANELS = [mat("RailPanel%d" % i, c, 0.6) for i, c in enumerate(("#C59A64", "#BB9059", "#CDA570", "#B48850"))]
BLANKET = mat("RailBlanket", "#3E6FA8", 0.95)
BLANKET2 = mat("RailBlanket2", "#B7523F", 0.95)
PILLOW = mat("RailPillow", "#EFEAE0", 0.95)
PAPER = mat("RailPaper", "#F6F2E6", 0.9)


def soft(o, angle=40):
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.use_auto_smooth = True
    o.data.auto_smooth_angle = math.radians(angle)
    return o


def hull(rows, material, name="Hull", smooth=40.0, caps=True):
    """A closed skin over rings of points (each with as many)."""
    m = len(rows[0])
    verts = [p for r in rows for p in r]
    faces = [(i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j) for i in range(len(rows) - 1) for j in range(m)]
    if caps:
        faces += [tuple(range(m)), tuple(reversed(range((len(rows) - 1) * m, len(rows) * m)))]
    return solid(verts, faces, material, name, smooth)


def pick_side(o, axis, sign, material):
    """Its faces that look along `sign` x axis get another material."""
    k = "xyz".index(axis)
    stripe(o, [], lambda c, n: material if n[k] * sign > 0.7 else None)
    return o


def wall(s, axis, lo, hi, pts, material, wins=(), frame=None, lining=None, inside=-1.0, part="Body", seal=0.035, proud=0.014, r=0.05, sink=0.5):
    """A flat wall: the drawing `pts` pushed through from lo to hi along `axis`, with real windows
    (wins: [(corners, name of its pane), ...], no name: an open hole). `inside`: the way it's lined."""
    frame = frame or TRIM
    o = prism(pts, axis, lo, hi, material, "Wall")
    if s.plain:
        s.add(part, o)
        for w, n in wins:
            s.add(part, prism(w, axis, lo - 0.02, hi + 0.02, GLASS if n else BLACK, "Far"))
        return o
    holes = [(rounded(w, r, 3) if r > 0.0 else w, n, w) for w, n in wins]
    for p, n, w in holes:
        cut(o, prism(p, axis, lo - 0.2, hi + 0.2))
    repaint(o, CUT, frame)
    if lining is not None:
        pick_side(o, axis, inside, lining)
    s.add(part, o)
    for p, n, w in holes:
        ring = prism(rounded(grow(w, seal), r + seal, 3) if r > 0.0 else grow(w, seal), axis, lo - proud, hi + proud, frame, "Rim")
        cut(ring, prism(p, axis, lo - 0.3, hi + 0.3))
        repaint(ring, CUT, frame)
        s.add(part, ring)
        if n:
            mid = lerp(lo, hi, sink)
            s.add(n, prism(p, axis, mid - 0.005, mid + 0.005, GLASS, n))
            if part != "Body":
                s.child[n] = part
    return o


def boards(s, part, at, du, dv, dn, wide, long, w, mats, seed=1, t=0.012, c=0.009, holes=(), far=None):
    """Boards side by side over a rectangle that starts at `at`: `wide` along du (boards about w wide),
    each `long` along dv, looking along dn. holes: [(u0, u1, v0, v1), ...] left open."""
    at, du, dv, dn = Vector(at), Vector(du), Vector(dv), Vector(dn)
    if s.plain:
        k = at + dn * t
        return s.add(part, solid([k, k + du * wide, k + du * wide + dv * long, k + dv * long], [(0, 1, 2, 3)] if du.cross(dv).dot(dn) > 0 else [(3, 2, 1, 0)], far or mats[0], "Boards", out=False))
    n = max(1, int(round(wide / w)))
    w = wide / n
    verts, faces, which = [], [], []
    for i in range(n):
        u0, u1 = i * w, (i + 1) * w
        cuts = [(0.0, long)]
        for h in holes:
            if h[0] < (u0 + u1) / 2 < h[1]:
                cuts = [q for a, b in cuts for q in ((a, min(b, h[2])), (max(a, h[3]), b)) if q[1] - q[0] > 0.004]
        m = (i * 7919 + seed * 104729 + (i * i * 31)) % 97 % len(mats)
        for a, b in cuts:
            k = len(verts)
            for v in (a, b):
                for u, q in ((u0, 0.0), (u0 + c, t), (u1 - c, t), (u1, 0.0)):
                    verts.append(at + du * u + dv * v + dn * q)
            faces += [(k + j, k + j + 1, k + j + 5, k + j + 4) for j in range(3)] + [(k, k + 3, k + 2, k + 1), (k + 4, k + 5, k + 6, k + 7)]
            which += [m] * 5
    me = bpy.data.meshes.new("Boards")
    me.from_pydata([tuple(v) for v in verts], [], faces)
    for q in mats:
        me.materials.append(q)
    for f, m in zip(me.polygons, which):
        f.material_index = m
    flip_ = du.cross(dv).dot(dn) < 0
    if flip_:
        me.flip_normals()
    o = bpy.data.objects.new("Boards", me)
    bpy.context.collection.objects.link(o)
    return s.add(part, o)


def rivets(s, part, pts, dn, material, r=0.014, h=0.008):
    """Little heads in a row (or wherever `pts` are), looking along dn."""
    if s.plain:
        return
    dn = Vector(dn).normalized()
    a = dn.orthogonal().normalized()
    b = dn.cross(a)
    verts, faces = [], []
    for p in pts:
        p = Vector(p)
        k = len(verts)
        verts += [p + (a * math.cos(2 * pi * i / 5) + b * math.sin(2 * pi * i / 5)) * r for i in range(5)]
        verts.append(p + dn * h)
        faces += [(k + i, k + (i + 1) % 5, k + 5) for i in range(5)]
    s.add(part, solid(verts, faces, material, "Rivets", 80.0, out=False))


def row(a, b, n):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / max(n - 1, 1)) for i in range(n)]


def bar(s, part, pts, r, material, n=7, far=False):
    """A round bar along a path; from far off you don't see it (or a square one, `far`)."""
    if s.plain:
        return s.add(part, tube(pts, r * 1.3, material, n=3)) if far else None
    return s.add(part, tube(pts, r, material, n=n))


def curve(pts, n=4, closed=False):
    """Rounds the corners of a path."""
    pts = [Vector(p) for p in pts]
    out = [pts[0]]
    for a, b, c in zip(pts, pts[1:], pts[2:]):
        d = min((b - a).length, (c - b).length) * 0.42
        p, q = b + (a - b).normalized() * d, b + (c - b).normalized() * d
        for i in range(n + 1):
            t = i / n
            out.append((p.lerp(b, t)).lerp(b.lerp(q, t), t))
    out.append(pts[-1])
    return out


def ladder(s, part, a, b, side, n, material, r=0.014, stand=(0, 0, 0)):
    """Rungs between two uprights from a up to b; `side`: from the middle to an upright."""
    a, b, side, stand = Vector(a), Vector(b), Vector(side), Vector(stand)
    if s.plain:
        return
    for q in (-1, 1):
        s.add(part, sweep([a + side * q - stand, a + side * q, b + side * q, b + side * q - stand] if stand.length > 0 else [a + side * q, b + side * q], r * 2.6, r * 1.1, material, up=side.normalized(), bev=0.0))
    for i in range(n):
        p = a.lerp(b, (i + 0.5) / n)
        s.add(part, tube([p - side, p + side], r, material, n=6))


def louvers(s, part, sx, x, y0, y1, z0, z1, n, material, back=None):
    """Slanted slats in the side of something (x: where its skin is)."""
    if s.plain:
        return
    s.add(part, box((0.006, y1 - y0 + 0.03, z1 - z0 + 0.03), (x + sx * 0.002, (y0 + y1) / 2, (z0 + z1) / 2), back or HAZARD, bevel=0.0))
    h = (z1 - z0) / n
    for i in range(n):
        z = z0 + h * i
        p = [(x, z + h * 0.98), (x + sx * 0.004, z + h * 1.0), (x + sx * 0.030, z + h * 0.18), (x + sx * 0.022, z + h * 0.10)]
        s.add(part, prism(p, "y", y0, y1, material, "Slat"))


# ---------------------------------------------------------------- what they run on

def wheelset(s, name, y, r, wide=0.72, spokes=0):
    """Two wheels on their axle: a part of its own that turns."""
    if s.plain:
        for sx in (-1, 1):
            s.add("Body", spin([(0.0, -0.05), (r, -0.05), (r, 0.06), (0.0, 0.06)], WHEELM, at=(sx * wide, y, r), steps=10))
        return
    o = [cyl(0.075, wide * 2, (0, y, r), WHEELM, rot=(0, R90, 0), verts=10)]
    for sx in (-1, 1):
        at = (sx * wide, y, r)
        o.append(spin([(r + 0.030, -0.062), (r + 0.030, -0.040), (r + 0.002, -0.020), (r, 0.066), (r * 0.94, 0.072)], TREAD, at=at, steps=30, sx=sx, smooth=30))
        o.append(spin([(r + 0.030, -0.062), (r * 0.84, -0.062), (r * 0.80, -0.03), (0.15, -0.055), (0.13, -0.09), (0.0, -0.09)], WHEELM, at=at, steps=22, sx=sx, smooth=30))
        if spokes:
            o.append(spin([(r * 0.94, 0.072), (r * 0.80, 0.060), (r * 0.80, -0.03)], REDM, at=at, steps=30, sx=sx, smooth=30))
            o.append(spin([(0.17, -0.03), (0.17, 0.075), (0.10, 0.09), (0.0, 0.09)], REDM, at=at, steps=20, sx=sx, smooth=30))
            for i in range(spokes):
                a = 2 * pi * i / spokes
                d = Vector((0, math.cos(a), math.sin(a)))
                o.append(sweep([Vector(at) + d * 0.14 + Vector((sx * 0.03, 0, 0)), Vector(at) + d * r * 0.83 + Vector((sx * 0.03, 0, 0))], 0.055, 0.07, REDM, up=Vector((1, 0, 0)), bev=0.2))
        else:
            o.append(spin([(r * 0.94, 0.072), (r * 0.84, 0.064), (r * 0.78, 0.018), (0.17, 0.045), (0.14, 0.095), (0.0, 0.10)], WHEELM, at=at, steps=22, sx=sx, smooth=30))
            # (a dab of chalk on each, or you'd never see them turn)
            o.append(box((0.006, 0.05, r * 0.30), (at[0] + sx * 0.040, y, r + r * 0.50), WHITEM, bevel=0.0))
            for i in range(3):
                a = 2 * pi * (i / 3 + 0.08)
                o.append(cyl(r * 0.075, 0.012, (at[0] + sx * 0.034, y + math.cos(a) * r * 0.48, r + math.sin(a) * r * 0.48), HAZARD, rot=(0, R90, 0), verts=8))
    s.add(name, *o)
    s.hinge[name] = Vector((0, y, r))
    s.notes["moving"].append(name)
    s.notes["wheels"].append([name, 0.0, r, -y, r, False])


def coil(x, y, z0, z1, r, material=SPRINGM, turns=5):
    pr = []
    n = turns * 2
    for i in range(n + 1):
        pr.append((r if i % 2 else r * 0.72, z0 + (z1 - z0) * i / n))
    return spin(pr, material, axis="z", at=(x, y, 0), steps=9, smooth=20)





def bogie(s, y, r=0.45, base=0.85, style="freight", x=0.98, colour=None):
    """Two axles in a frame, round (0, y)."""
    m = colour or FRAMEM
    part = "Body"
    for q in (1, -1):
        s.notes.setdefault("axles", 0)
        s.notes["axles"] += 1
        wheelset(s, "Axle%d" % s.notes["axles"], y + q * base, r)
    if s.plain:
        for sx in (-1, 1):
            s.add(part, box((0.14, base * 2 + 0.5, 0.40), (sx * x, y, r + 0.06), m, bevel=0.0))
        s.add(part, box((x * 2, 0.4, 0.3), (0, y, r + 0.2), GRIME, bevel=0.0))
        return
    b = base
    for sx in (-1, 1):
        lo, hi = (sx * (x - 0.055), sx * (x + 0.055)) if sx > 0 else (sx * (x + 0.055), sx * (x - 0.055))
        if style == "freight":
            out = [(-b - 0.20, r - 0.09), (-b - 0.20, r + 0.13), (-b + 0.14, r + 0.17), (-0.44, r + 0.33), (0.44, r + 0.33), (b - 0.14, r + 0.17), (b + 0.20, r + 0.13), (b + 0.20, r - 0.09),
                   (b - 0.12, r - 0.11), (0.38, r - 0.27), (-0.38, r - 0.27), (-b + 0.12, r - 0.11)]
            o = prism(rounded(out, 0.05, 2), "x", lo, hi, m)
            for h in ([(-0.24, r - 0.15), (0.24, r - 0.15), (0.24, r + 0.17), (-0.24, r + 0.17)],
                      [(-0.33, r - 0.15), (-0.33, r + 0.20), (-b + 0.24, r + 0.05), (-b + 0.24, r - 0.03)], [(0.33, r - 0.15), (0.33, r + 0.20), (b - 0.24, r + 0.05), (b - 0.24, r - 0.03)]):
                cut(o, prism([(p[0], p[1]) for p in rounded(h, 0.04, 2)], "x", lo - 0.1, hi + 0.1))
            repaint(o, CUT, m)
            moved(o, (0, y, 0))
            s.add(part, soft(o, 30))
            for q in (-0.13, 0.0, 0.13):
                s.add(part, coil(sx * (x + (0.02 if q else -0.01)), y + q, r - 0.15, r + 0.10, 0.062))
            s.add(part, box((0.20, 0.42, 0.09), (sx * x, y, r + 0.145), m, bevel=0.02, segments=1))
        else:
            o = prism(rounded([(-b - 0.42, r + 0.20), (-b - 0.42, r + 0.40), (b + 0.42, r + 0.40), (b + 0.42, r + 0.20), (b + 0.20, r + 0.14), (b + 0.18, r - 0.14), (b - 0.18, r - 0.14), (b - 0.20, r + 0.14),
                               (0.30, r + 0.10), (0.26, r - 0.12), (-0.26, r - 0.12), (-0.30, r + 0.10), (-b + 0.20, r + 0.14), (-b + 0.18, r - 0.14), (-b - 0.18, r - 0.14), (-b - 0.20, r + 0.14)], 0.035, 2), "x", lo, hi, m)
            moved(o, (0, y, 0))
            s.add(part, soft(o, 30))
            for q in (-0.56, 0.56):
                s.add(part, coil(sx * (x + 0.02), y + q, r - 0.16, r + 0.15, 0.085, turns=6))
                s.add(part, box((0.17, 0.24, 0.03), (sx * (x + 0.01), y + q, r - 0.17), m, bevel=0.0))
            # brake cylinders on top of it, and pipes that blow sand under the wheels
            for q in (-1, 1):
                s.add(part, cyl(0.085, 0.30, (sx * (x + 0.10), y + q * 0.36, r + 0.32), GRIME, rot=(R90, 0, 0), verts=12), cyl(0.10, 0.04, (sx * (x + 0.10), y + q * 0.52, r + 0.32), m, rot=(R90, 0, 0), verts=12))
                s.add(part, tube(curve([(sx * (x + 0.08), y + q * (b + 0.52), r + 0.50), (sx * (x + 0.08), y + q * (b + 0.54), r + 0.10), (sx * 0.74, y + q * (b + r * 0.86), 0.07)], 3), 0.022, GRIME, n=6))
        for q in (-1, 1):
            # the box at the end of the axle, with its lid
            s.add(part, box((0.20, 0.25, 0.24), (sx * (x + 0.05), y + q * b, r), m, bevel=0.03, segments=1))
            s.add(part, box((0.03, 0.19, 0.19), (sx * (x + 0.165), y + q * b, r), GRIME if style == "freight" else GALV, bevel=0.012, segments=1))
            s.add(part, box((0.05, 0.10, 0.03), (sx * (x + 0.16), y + q * b, r + 0.115), m, bevel=0.0))
            # a brake shoe on every wheel
            s.add(part, box((0.09, 0.05, 0.24), (sx * 0.72, y + q * (b - r - 0.04), r + 0.02), GRIME, bevel=0.0))
            s.add(part, box((0.03, 0.03, 0.50), (sx * 0.72, y + q * (b - r - 0.075), r + 0.20), GRIME, bevel=0.0))
    s.add(part, box((x * 2 - 0.1, 0.34, 0.22), (0, y, r + 0.22), GRIME, bevel=0.02, segments=1), cyl(0.24, 0.10, (0, y, r + 0.36), GRIME, verts=14))
    for q in (-1, 1):
        s.add(part, box((1.62, 0.07, 0.07), (0, y + q * (b - r - 0.085), r - 0.02), GRIME, bevel=0.0))


def coupling(s, y, sg, z=0.88, hose=True):
    """A knuckle coupler at the end of it (sg: 1 the front, -1 the back), with the brake's air hose."""
    if s.plain:
        s.add("Body", box((0.24, 0.5, 0.26), (0, y + sg * 0.16, z), GRIME, bevel=0.0))
        return
    pts = [(-0.07, -0.30), (-0.07, 0.12), (-0.17, 0.19), (-0.18, 0.35), (-0.09, 0.40), (-0.01, 0.31), (0.01, 0.24), (0.06, 0.23), (0.11, 0.31), (0.17, 0.27), (0.15, 0.14), (0.07, 0.09), (0.07, -0.30)]
    o = prism([(p[0], y + sg * p[1]) for p in rounded(pts, 0.025, 2)], "z", z - 0.13, z + 0.13, GRIME)
    s.add("Body", soft(o, 30), cyl(0.026, 0.34, (-0.135 if sg > 0 else -0.135, y + sg * 0.245, z), IRON, verts=8))
    s.add("Body", box((0.40, 0.05, 0.36), (0, y - sg * 0.02, z), GRIME, bevel=0.02, segments=1))
    # the lever that lets go
    s.add("Body", tube(curve([(0.06, y + sg * 0.16, z + 0.16), (0.10, y + sg * 0.10, z + 0.24), (1.05, y + sg * 0.10, z + 0.24), (1.18, y + sg * 0.12, z + 0.02)], 3), 0.014, IRON, n=6))
    if hose:
        s.add("Body", tube(curve([(-0.42, y - sg * 0.05, z - 0.02), (-0.42, y + sg * 0.12, z - 0.02), (-0.40, y + sg * 0.24, z - 0.42), (-0.30, y + sg * 0.36, z - 0.50)], 5), 0.026, HOSE, n=8),
              cyl(0.035, 0.07, (-0.29, y + sg * 0.37, z - 0.50), GALV, rot=(0, R90, 0.4), verts=8))


def roofing_(s, part, rows, material, under=None, thick=0.05):
    """A bent roof: rows = [(y, [(x, z), ...]), ...], with a skin underneath."""
    top = [[Vector((x, y, z)) for x, z in pr] for y, pr in rows]
    low = [[Vector((x, y, z - thick)) for x, z in pr] for y, pr in rows]
    ring = [t + list(reversed(l)) for t, l in zip(top, low)]
    o = hull(ring, material, "Roof", 30.0)
    if under is not None and not s.plain:
        k = len(rows[0][1])
        stripe(o, [], lambda c, n: under if n.z < -0.6 else None)
    return s.add(part, o)


def arch_line(hw, z0, z1, n=8):
    """From -hw to hw, z0 at the eaves and z1 in the middle."""
    return [(lerp(-hw, hw, i / n), z0 + (z1 - z0) * (1 - (2 * i / n - 1) ** 2)) for i in range(n + 1)]


def lens(s, part, x, y, z, r, sg, material, ringm=None):
    """A lamp that shines forwards (sg 1) or backwards."""
    if s.plain:
        s.add(part, box((r * 2, 0.05, r * 2), (x, y, z), material, bevel=0.0))
        return
    s.add(part, spin([(r * 1.18, -0.05), (r * 1.18, 0.02), (r * 1.02, 0.03), (r, 0.0)], ringm or CHROME, axis="y", at=(x, y, z), steps=18, sx=sg, smooth=30))
    s.add(part, spin([(r, 0.0), (r * 0.6, 0.018), (0.0, 0.026)], material, axis="y", at=(x, y, z), steps=18, sx=sg, smooth=60))


def flat_words(s, txt, at, size, material, face="x", part="Body", far=False, align="CENTER", turn=0.0):
    """Letters painted flat on something that looks along `face` (x, -x, y, -y)."""
    if s.plain and not far:
        return
    yaw = {"x": R90, "-x": -R90, "y": pi, "-y": 0.0}[face]
    o = bake(text(txt, (0, 0, 0), size, material, rot=(R90, turn, yaw) if turn == 0.0 else (R90, 0, yaw), extrude=0.0, align=align))
    bpy.context.view_layer.update()
    m = Matrix.Translation(Vector(at)) @ (Matrix.Rotation(turn, 4, {"x": "X", "-x": "X", "y": "Y", "-y": "Y"}[face]) if turn else Matrix())
    o.data.transform(m @ o.matrix_world)
    o.matrix_world = Matrix()
    return s.add(part, o)


def hazard(o, step=0.24, up=1.0, a=None, b=None):
    """Yellow and black chevrons over a flat plate that looks along y."""
    a, b = a or YELLOW, b or HAZARD
    planes = [((0, 0, 0), (1, 0, 0))]
    v = o.data.vertices
    hi = max(abs(q.co.x) + abs(q.co.z) for q in v)
    k = -hi
    while k < hi:
        q = math.floor(k / step) * step
        planes += [((0, 0, q), (1, 0, up)), ((0, 0, q), (-1, 0, up))]
        k += step
    stripe(o, planes, lambda c, n: a if math.floor((abs(c.x) + up * c.z) / step + 1e-6) % 2 == 0 else b)
    return o


def run(kinds):
    import os
    only = [k for k in os.environ.get("ONLY", "").split(",") if k]
    for kind, make in kinds.items():
        if only and kind not in only:
            continue
        reset()
        f = Air(kind, True)
        make(f)
        far = f.finish()
        s = Air(kind)
        make(s)
        s.finish()
        save(kind, far, s.notes)
