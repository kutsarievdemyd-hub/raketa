"""The big ones for Fragile Movers: a city bus and a school bus you can see through and sit in,
a fire engine, a garbage truck, a mover's truck of the competition, an ambulance, an ice-cream van.

Run (Blender 4.x):
    ONLY=bus,bus_school blender -b --python pivot-game/tools/make_big_cars.py
Same parts, same names and same places as in make_cars.py; car_bake.gd makes what the game loads.
"""
import math
import os
import sys
import time

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *  # noqa: E402,F401,F403
from car_kit import R90  # noqa: E402
import make_cars as mc  # noqa: E402
from make_cars import CARPET, GAP, SIGN, SIREN_B, SIREN_R, T, Car  # noqa: E402

LINING = mat("BusLining", "#C9CDD2", 0.75)
CLOTH = mat("BusSeat", "#2F5D8C", 0.95)
VINYL = mat("BusVinyl", "#6E3B2A", 0.55)
POLE = mat("BusPole", "#FFCB3D", 0.35)
FLOOR = mat("BusFloor", "#5B6068", 0.8)
WHITE = mat("BigWhite", "#F6F4EE", 0.4)
SCHOOL = mat("SchoolPaint", "#FFC20E", 0.35, 0.1)
FIRE = mat("FirePaint", "#C81E1E", 0.25, 0.2)
GREEN = mat("TrashPaint", "#2E7D4F", 0.4, 0.15)
AMBUL = mat("AmbulancePaint", "#F3F4F0", 0.3, 0.05)
MINT = mat("IcePaint", "#8FE3CB", 0.35, 0.1)
RED = mat("BigRed", "#D3222A", 0.4)
CREAM = mat("BigCream", "#FFF3DC", 0.5)
STEEL = mat("BigSteel", "#B9C0C6", 0.35, 0.85)
HAZARD = mat("BigHazard", "#FFD23F", 0.5)
HOSE = mat("BigHose", "#E8DDC0", 0.9)


def rect(a, b, c, d):
    return [(a, c), (b, c), (b, d), (a, d)]


class Big(Car):
    """Any number of skins, with doors and windows wherever they're wanted."""

    def __init__(s, kind, k):
        s.kind, s.k = kind, k
        s.L_, s.W = k["L"], k["W"]
        s.paint = k.get("paint", PAINT)
        s.wr, s.yf, s.yr = k["wr"], k["yf"], k["yr"]
        s.parts, s.hinge, s.child = {}, {}, {}
        s.skins, s.lofts = [], []
        s.seen = []             # [loft, outline, axis, side, material]: what's to be seen of it from afar
        s.blocks = []           # plain boxes for the same

    # ---------------------------------------------------- skins

    def skin(s, loft, part="Body", t=T, deep=0.06, paint=None, inner=LINING, bands=None, far=True):
        """bands: ([(height), ...], pick(z, end?) -> material or None)."""
        paint = paint or s.paint
        e = dict(L=loft, part=part, paint=paint, bands=bands, far=far)
        for n, d in (("o", t), ("thick", deep)):
            o = loft.mesh(0.0, paint)
            s.bands(o, e)
            cut(o, loft.inner(d, inner))
            e[n] = o
        s.skins.append(e)
        s.lofts.append(loft)
        return e

    @staticmethod
    def bands(o, e):
        if not e["bands"]:
            return
        zs, pick = e["bands"]
        stripe(o, [((0, 0, z), (0, 0, 1)) for z in zs], lambda c, n: pick(c, n) if n.z > -0.75 else TRIM)

    @staticmethod
    def through(L, axis, side):
        if axis == "x":
            return sorted((side * 0.25, side * 3.0))
        return (L.y1 - 0.75, L.y1 + 1.0) if side > 0 else (L.y0 - 1.0, L.y0 + 0.75)

    def window(s, e, name, pts, axis, side=1, r=0.06, lap=0.016, up=None, d=0.012, span=None):
        L = e["L"]
        lo, hi = span or s.through(L, axis, side)
        cut(e["o"], prism(rounded(pts, r), axis, lo, hi, TRIM))
        s.add(name, patch(L, d, prism(rounded(grow(pts, lap), r), axis, lo, hi), GLASS, name))
        if up:
            s.child[name] = up
        s.seen.append([L, pts, axis, side, GLASS, span])

    def leaf(s, e, name, side, pts, win=None, front=True, all_=None, wr=0.05, r=0.03, card=None):
        """A door out of a side; its hinge at the front edge (or at the back one)."""
        L = e["L"]
        lo, hi = s.through(L, "x", side)
        ys, zs = [p[0] for p in pts], [p[1] for p in pts]
        hole = prism(rounded(pts, r, 3), "x", lo, hi, BLACK)
        o = both(e["thick"], prism(rounded(grow(pts, -2 * GAP), r, 3), "x", lo, hi, BLACK))
        if all_:
            stripe(o, [], lambda c, n: all_ if abs(n.x) > 0.4 else None)
        for i, w in enumerate(win if win and isinstance(win[0], list) else [win] if win else []):
            cut(o, prism(rounded(w, wr), "x", lo, hi, TRIM))
            pane = "Pane" + name[4:] + ("" if i == 0 else "abc"[i])
            s.add(pane, patch(L, 0.014, prism(rounded(grow(w, 0.014), wr), "x", lo, hi), GLASS, pane))
            s.child[pane] = name
            s.seen.append([L, w, "x", side, GLASS])
        s.add(name, o)
        y = max(ys) if front else min(ys)
        zm = min(max((min(zs) + max(zs)) / 2, L.bot(y) + 0.1), L.top(y) - 0.2)
        s.hinge[name] = Vector((L.side(y, zm, side) - side * 0.03, y + (-0.01 if front else 0.01), zm))
        ring = prism(rounded(grow(pts, 0.02), 0.04, 3), "x", lo, hi)
        cut(ring, prism(rounded(grow(pts, -0.028), 0.03, 3), "x", lo - 0.1, hi + 0.1))
        s.add(e["part"], patch(L, 0.064, ring, BLACK, "Seal"))
        cut(e["o"], hole)
        if card:
            # the handle outside, a pocket and an armrest inside
            hy, hz = card
            hx = L.side(hy, hz, side)
            s.add(name, box((0.014, 0.17, 0.055), (hx - side * 0.003, hy, hz), BLACK, bevel=0.005, segments=1),
                  sweep([(hx, hy - 0.08, hz), (hx + side * 0.028, hy - 0.06, hz), (hx + side * 0.03, hy + 0.06, hz), (hx, hy + 0.08, hz)], 0.026, 0.018, CHROME),
                  box((0.03, (max(ys) - min(ys)) * 0.6, 0.24), (hx - side * 0.08, (max(ys) + min(ys)) / 2, hz - 0.12), INNER, bevel=0.01, segments=1))
        return o

    def arches(s, e, y, r=None, deep=0.42, lips=TRIM, out=0.012):
        """Room for the wheels at y in both sides of a skin."""
        L = e["L"]
        r = r or s.wr + 0.07
        zc = s.wr + 0.012
        for c in arch_cut(L, y, r, zc, deep=deep):
            cut(e["o"], c, keep=True)
            cut(e["thick"], c)
        for sx in (1, -1):
            s.add("Arches", well(L, y, r, zc, sx, deep=deep))
            if lips:
                s.add("Arches", lip(L, y, r, zc, sx, lips, w=0.045, out=out, h=0.022))
            s.seen.append([L, [(y + r * math.cos(math.pi * i / 7), max(zc + r * math.sin(math.pi * i / 7), L.bot(y) - 0.02)) for i in range(8)], "x", sx, BLACK])

    def wheels(s, x, wide=0.28, style="steel", tyre=0.38, rear=None, colour=HUB):
        rear = rear or (x, wide)
        for t, y, (xx, w) in (("F", s.yf, (x, wide)), ("R", s.yr, rear)):
            for sx, sd in ((1, "R"), (-1, "L")):
                s.add("Wheel" + t + sd, wheel(s.wr, sx * xx, y, "W", style, w, tyre=tyre, colour=colour))
                s.hinge["Wheel" + t + sd] = None
                s.blocks.append(("wheel", sx, xx, y, w, colour))
            s.add("Arches", tube([(-xx, y, s.wr), (xx, y, s.wr)], 0.06, IRON, n=8),
                  finish(spin([(0.0, -0.17), (0.12, -0.12), (0.16, 0.0), (0.12, 0.12), (0.0, 0.17)], IRON, axis="y", at=(0, y, s.wr), steps=14)))

    def lamps_on(s, L, specs):
        """[(part, front, material, shape, options)...], as in make_cars.py."""
        s.L, s.body = L, None
        k, s.k = s.k, dict(s.k, lamps=specs)
        Car.lamps(s)
        s.k = k
        for part, front, m, shape, *o in specs:
            if m in (LAMPBACK, HEAD) and front and part.startswith("Head"):
                m = HEAD
            elif part.startswith("Tail") and m in (TAILDARK, TAIL):
                m = TAIL
            else:
                continue
            pts = shape[1] if shape[0] == "poly" else [(shape[1] + shape[3] * math.cos(math.pi * i / 4), shape[2] + shape[3] * math.sin(math.pi * i / 4)) for i in range(8)]
            for sx in (1, -1):
                s.seen.append([L, [(x * sx, z) for x, z in pts], "y", 1 if front else -1, m])

    def grille_on(s, L, specs, badge=None):
        s.L = L
        k, s.k = s.k, dict(s.k, grilles=specs, badge=badge)
        Car.grille(s)
        s.k = k
        for g in specs:
            s.seen.append([L, g["pts"], "y", 1 if g.get("front", True) else -1, TRIM])

    def bumper(s, e, front, y, z, dark=None):
        """The end of a skin below z, as a part of its own."""
        L = e["L"]
        name = "BumperF" if front else "BumperR"
        end = (L.y1 + 0.6) if front else (L.y0 - 0.6)
        lo, hi = sorted((y, end))
        g = 2 * GAP
        o = both(e["o"], prism(rect(lo + (g if front else 0), hi - (0 if front else g), -0.2, z - g), "x", -1.8, 1.8, BLACK))
        cut(e["o"], prism(rect(lo, hi, -0.2, z), "x", -1.8, 1.8, BLACK))
        if dark:
            stripe(o, [((0, 0, dark), (0, 0, 1))], lambda c, n: TRIM if c.z < dark else None)
        s.add(name, o)

    def plates(s, words, at, on="BumperR"):
        """at: ((loft, z) in front, (loft, z) behind)."""
        for (L, z), front, part in ((at[0], True, "BumperF"), (at[1], False, on)):
            y = L.end(0, z, front) + (0.014 if front else -0.014)
            s.add(part, *plate(words, 0, y, z, front))
            s.blocks.append(((0.5, 0.012, 0.12), (0, y + (0.01 if front else -0.01), z), PLATE))

    def words(s, part, what, L, axis, side, at, size, m, off=0.008, spin_=0.0):
        """Lettering on a skin: at = (y, z) on a side, (x, z) on an end."""
        if axis == "x":
            x = L.side(at[0], at[1], side) + side * off
            o = text(what, (x, at[0], at[1]), size, m, rot=(R90, spin_, R90 * side), extrude=0.002)
        else:
            y = L.end(at[0], at[1], side > 0) + side * off
            o = text(what, (at[0], y, at[1]), size, m, rot=(R90, spin_, math.pi if side > 0 else 0.0), extrude=0.002)
        s.add(part, o)
        return o

    def panel(s, part, L, pts, axis, side, m, d=-0.004, r=0.03):
        lo, hi = s.through(L, axis, side)
        s.add(part, patch(L, d, prism(rounded(pts, r) if r else pts, axis, lo, hi), m, "Panel"))
        s.seen.append([L, pts, axis, side, m])

    def arm_mirror(s, at, out, head, hz=0.42, m=None, down=0.24):
        """A big vehicle's mirror: an arm from `at` (x, y, z) to `out`, the glass hanging from it."""
        for sx, sd in ((1, "R"), (-1, "L")):
            a, b = Vector((sx * at[0], at[1], at[2])), Vector((sx * out[0], out[1], out[2]))
            c = b + Vector((0, 0, -down))
            s.add("Mirror" + sd, tube([a, a.lerp(b, 0.5) + Vector((0, 0.02, 0.02)), b, b + Vector((0, 0, -0.08))], 0.016, TRIM, n=6),
                  box((head, 0.09, hz), c, m or TRIM, bevel=0.035, segments=2, rot=(0, 0, sx * -0.18)),
                  box((head - 0.035, 0.006, hz - 0.04), c + Vector((sx * 0.008, -0.047, 0)), MIRROR, bevel=0.0, rot=(0, 0, sx * -0.18)))
            s.blocks.append(((head, 0.08, hz), tuple(c), m or TRIM))

    def wipers(s, L, rows):
        """[((x, z) of the pivot, (x, z) of the tip), ...] on the front."""
        for (x0, z0), (x1, z1) in rows:
            pts = []
            for i in range(7):
                t = i / 6
                x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
                pts.append(Vector((x, L.end(x, z, True) + 0.018, z)))
            side = Vector((z1 - z0, 0, x0 - x1)).normalized() * 0.02
            s.add("Wipers", sweep(pts[2:], 0.014, 0.02, BLACK), sweep([pts[0], pts[0] + Vector((0, 0.02, 0)), pts[4] + Vector((0, 0.016, 0))], 0.016, 0.012, TRIM, bev=0.0))

    # ---------------------------------------------------- inside

    def driver(s, x, y, zf, seat_z, dash_y, dash_z, wd, r=0.22, tilt=38.0, w=0.52):
        """A seat, a dashboard and a big wheel lying rather flat."""
        p = seat(x, y, seat_z, w, 0.62, mat_=CLOTH if s.kind == "bus" else SEAT)
        p.append(box((0.3, 0.34, seat_z - 0.16 - zf), (x, y - 0.2, (seat_z - 0.16 + zf) / 2), INNER, bevel=0.03, segments=1))
        x0, x1 = wd
        p.append(box((x1 - x0, 0.42, 0.26), ((x0 + x1) / 2, dash_y + 0.06, dash_z - 0.13), TRIM, bevel=0.07, segments=3))
        p.append(box((x1 - x0 - 0.1, 0.05, dash_z - 0.3 - zf), ((x0 + x1) / 2, dash_y + 0.16, (dash_z - 0.3 + zf) / 2), INNER, bevel=0.0))
        p.append(box((0.56, 0.2, 0.1), (x, dash_y - 0.05, dash_z + 0.03), INNER, bevel=0.035, segments=2))
        for dx in (-0.14, 0.0, 0.14):
            rr = 0.055 if dx else 0.04
            p.append(spin([(rr + 0.008, 0.004), (rr + 0.008, -0.008), (rr, -0.01), (rr - 0.002, -0.002), (0.0, -0.002)], CHROME, axis="y", at=(x + dx, dash_y - 0.15, dash_z + 0.02), steps=16))
            p.append(cyl(rr - 0.002, 0.004, (x + dx, dash_y - 0.152, dash_z + 0.02), PLATE, rot=(R90, 0, 0), verts=16))
            p.append(box((0.005, 0.004, rr * 0.9), (x + dx + 0.01, dash_y - 0.156, dash_z + 0.03), BRAKE, bevel=0.0, rot=(0, 0.7, 0)))
        for i in range(6):
            p.append(box((0.03, 0.014, 0.022), (x + 0.36 + (i % 3) * 0.045, dash_y - 0.152, dash_z - 0.05 - (i // 3) * 0.04), [BRAKE, HUB, POLE][i % 3], bevel=0.004, segments=1))
        for j, dx in enumerate((-0.1, 0.1)):
            p.append(box((0.08, 0.02, 0.14), (x + dx, dash_y + 0.02, zf + 0.12), BLACK, bevel=0.006, segments=1, rot=(-0.7, 0, 0)))
        wy, wz = dash_y - 0.3, dash_z + 0.1
        s.add("SteeringWheel", steering(x, wy, wz, r, tilt))
        s.hinge["SteeringWheel"] = None
        p.append(tube([(x, wy + 0.02, wz - 0.02), (x, dash_y + 0.05, dash_z - 0.2)], 0.035, TRIM, n=8))
        s.add("Interior", *p)
        s.dash = [dash_y - 0.15, dash_z]

    def engine_at(s, y, z, w=0.7, l=0.8, h=0.5):
        e = [box((w, l, h), (0, y, z), IRON, bevel=0.03, segments=1), box((w * 0.6, l * 0.9, 0.12), (0, y, z + h / 2 + 0.05), BRAKE, bevel=0.03, segments=2)]
        for i in range(5):
            e.append(box((w * 0.62, 0.02, 0.02), (0, y - l * 0.36 + i * l * 0.18, z + h / 2 + 0.115), IRON, bevel=0.0))
        e.append(cyl(0.14, 0.1, (w * 0.38, y - l * 0.3, z + h / 2 + 0.05), TRIM, verts=18, bevel=0.012))
        e.append(tube([(w * 0.38, y - l * 0.3, z + h / 2 + 0.05), (w * 0.2, y - l * 0.1, z + h / 2 + 0.14), (0, y, z + h / 2 + 0.1)], 0.04, TRIM, n=8))
        for px, pz, pr in ((0.0, -0.05, 0.1), (0.2, 0.12, 0.06), (-0.2, 0.1, 0.07)):
            e.append(cyl(pr, 0.04, (px, y + l * 0.55, z + pz), HUB, rot=(R90, 0, 0), verts=16, bevel=0.006))
        s.add("Engine", *e)

    # ---------------------------------------------------- all of it

    def notes(s):
        k = s.k
        out = dict(l=k["L"], w=k["W"], wr=s.wr, front=-s.yf, rear=-s.yr, body=k["belt"], roof=k["H"], seats=[[x, z, -y] for x, y, z in s.seats],
                   dash=[-s.dash[0], s.dash[1]], tail=[k["belt"], k["L"] / 2], pipes=[[x, z, -y] for x, y, z in k.get("pipes", [])], cab=k["cab"])
        out.update(k.get("notes", {}))
        return out

    def far(s):
        out = []
        for e in s.skins:
            if not e["far"]:
                continue
            c = e["L"].coarse()
            o = c.mesh(0.0, e["paint"])
            s.bands(o, e)
            out.append(o)
            for j, (L, pts, axis, side, m, *span) in enumerate(s.seen):
                if L is not e["L"]:
                    continue
                few = pts if len(pts) <= 8 else pts[::max(1, len(pts) // 7)]
                lo, hi = span[0] if span and span[0] else s.through(L, axis, side)
                out.append(patch(c, -0.006 - 0.0006 * j, prism(few, axis, lo, hi), m, "Far"))
        for b in s.blocks:
            if b[0] == "wheel":
                _, sx, x, y, w, colour = b
                h = w / 2
                out.append(spin([(0.0, -h), (s.wr, -h), (s.wr, h * 0.9), (s.wr * 0.66, h)], RUBBER, at=(sx * x, y, s.wr), sx=sx, steps=12))
                out.append(spin([(s.wr * 0.66, h), (s.wr * 0.3, h * 0.8), (0.0, h * 0.95)], colour, at=(sx * x, y, s.wr), sx=sx, steps=12))
            elif b[0] == "obj":
                out.append(b[1]())
            else:
                size, at, m, *rot = b
                out.append(box(size, at, m, bevel=0.0, rot=rot[0] if rot else (0, 0, 0)))
        o = join(out, s.kind + "_far")
        o.data.use_auto_smooth = True
        o.data.auto_smooth_angle = math.radians(40)
        return shade(o, s.lofts, loose=0.12)

    def build(s):
        reset()
        s.k["make"](s)
        for e in s.skins:
            kill(e["thick"])
            s.add(e["part"], e["o"])
        done = {}
        for name, objs in s.parts.items():
            at = s.hinge.get(name, Vector((0, 0, 0)))
            if at is None:
                o = objs[0]
                o.name = name
                o.data.name = name
            else:
                o = join(objs, name, at)
            if name in ("Body", "Roof", "Hood", "Trunk", "BumperF", "BumperR") or name.startswith(("Door", "Pane", "Headlight", "TailLight", "Grille")):
                shade(o, s.lofts)
            done[name] = o
        for name, up in s.child.items():
            if name in done and up in done:
                bpy.context.view_layer.update()
                done[name].parent = done[up]
                done[name].matrix_parent_inverse = done[up].matrix_world.inverted()
        return done


# ------------------------------------------------------------------ the city bus

def perch(x, y, z, zf, w=0.42, cloth=CLOTH):
    """A bus seat: a plastic shell with a bit of cloth on it. y: its front edge, z: the top of its cushion."""
    return [box((w, 0.4, 0.05), (x, y - 0.2, z - 0.06), INNER, bevel=0.018, segments=1),
            box((w - 0.05, 0.36, 0.05), (x, y - 0.19, z - 0.022), cloth, bevel=0.018, segments=1),
            box((w, 0.04, 0.62), (x, y - 0.44, z + 0.27), INNER, bevel=0.016, segments=1, rot=(math.radians(9), 0, 0)),
            box((w - 0.06, 0.03, 0.46), (x, y - 0.412, z + 0.28), cloth, bevel=0.012, segments=1, rot=(math.radians(9), 0, 0)),
            box((0.05, 0.28, z - 0.08 - zf), (x, y - 0.24, (z - 0.08 + zf) / 2), IRON, bevel=0.0)]


def pair(s, x, y, z, zf, rail=True):
    """Two seats side by side, with a handle along the top of their backs."""
    sg = 1 if x > 0 else -1
    p = perch(x - 0.215, y, z, zf) + perch(x + 0.215, y, z, zf)
    if rail:
        a, b = x - 0.42, x + 0.42
        p.append(tube([(a, y - 0.49, z + 0.5), (a, y - 0.51, z + 0.62), (b, y - 0.51, z + 0.62), (b, y - 0.49, z + 0.5)], 0.014, POLE, n=6))
    for e in (-0.215, 0.215):
        s.seats.append((x + e, y - 0.16, z))
    return p


def bus(s):
    L = Loft(-5.1, 5.1, wid=1.22, bot=[(-5.1, 0.42), (-4.7, 0.34), (4.6, 0.34), (5.1, 0.40)], top=2.95, mid=1.15, low=0.975, high=0.945, crown=0.05, r=0.14,
             nose=0.30, tail=0.16, nosev=0.16, tailv=0.08, bow=0.10, step=0.42, deck=4)

    def look(c, n):
        if n.z > 0.75 and c.z > 2.6:
            return WHITE
        if 1.13 < c.z < 2.45:
            return TRIM
        if 0.93 < c.z < 0.99 or 0.86 < c.z < 0.895:
            return PAINT2
        return None
    e = s.skin(L, bands=([0.86, 0.895, 0.93, 0.99, 1.13, 2.45], look))
    for y in (s.yf, s.yr):
        s.arches(e, y)
    z0, z1 = 1.20, 2.36
    # the windscreen, the back window, the ones along the sides
    s.window(e, "PaneF", [(-1.03, 1.08), (1.03, 1.08), (1.03, 2.40), (-1.03, 2.40)], "y", 1, r=0.10)
    s.window(e, "PaneB", [(-0.86, 1.56), (0.86, 1.56), (0.86, 2.34), (-0.86, 2.34)], "y", -1, r=0.09)
    left = [(3.72, 4.70, 1.02), (2.28, 3.60, z0), (0.86, 2.18, z0), (-0.56, 0.76, z0), (-1.98, -0.66, z0), (-3.40, -2.08, z0), (-4.80, -3.50, z0)]
    right = [(2.20, 3.50, z0), (0.78, 2.10, z0), (-1.98, -0.74, z0), (-3.40, -2.08, z0), (-4.80, -3.50, z0)]
    for sx, sd, rows in ((-1, "L", left), (1, "R", right)):
        for i, (a, b, zz) in enumerate(rows):
            s.window(e, "PaneS%d%s" % (i, sd), rect(a, b, zz, z1), "x", sx, r=0.07)
            if i and zz == z0:
                # the little ones at the top that open
                x = L.side((a + b) / 2, 2.08, sx)
                s.add("Body", sweep([(x + sx * 0.004, a + 0.01, 2.08), (x + sx * 0.004, b - 0.01, 2.08)], 0.02, 0.028, TRIM, bev=0.0),
                      box((0.02, 0.09, 0.02), (x - sx * 0.02, (a + b) / 2, 2.11), HUB, bevel=0.004, segments=1))
    # two doors of two leaves each
    for tag, a, b in (("F", 3.62, 4.66), ("M", -0.60, 0.64)):
        m = (a + b) / 2
        s.leaf(e, "Door" + tag + "R", 1, rect(m, b, 0.375, 2.42), rect(m + 0.055, b - 0.06, 0.60, 2.32), True, TRIM)
        s.leaf(e, "Door" + tag + "R2", 1, rect(a, m, 0.375, 2.42), rect(a + 0.06, m - 0.055, 0.60, 2.32), False, TRIM)
        for y in (m + 0.03, m - 0.03):
            x = L.side(y, 1.3, 1) - 0.10
            s.add("Door%sR%s" % (tag, "" if y > m else "2"), tube([(x + 0.05, y, 1.0), (x, y, 1.03), (x, y, 1.75), (x + 0.05, y, 1.78)], 0.014, POLE, n=6),
                  box((0.03, 0.03, 1.95), (L.side(y, 1.3, 1) - 0.012, y - 0.012 * (1 if y > m else -1), 1.4), BLACK, bevel=0.0))
    # the engine's lid at the back
    lid = rect(-0.88, 0.88, 0.66, 1.40)
    s.add("Trunk", both(e["thick"], prism(rounded(grow(lid, -2 * GAP), 0.05, 3), "y", L.y0 - 0.5, L.y0 + 0.4, BLACK)))
    cut(e["o"], prism(rounded(lid, 0.05, 3), "y", L.y0 - 0.5, L.y0 + 0.4, BLACK))
    s.hinge["Trunk"] = Vector((0, L.y0 + 0.05, 1.37))
    s.bumper(e, True, 4.45, 0.70, 0.46)
    s.bumper(e, False, -4.62, 0.62, 0.46)
    s.grille_on(L, [dict(part="Trunk", front=False, pts=[(-0.74, 0.74), (0.74, 0.74), (0.74, 1.04), (-0.74, 1.04)], bars=8, barmat=TRIM, bar_h=0.018),
                    dict(pts=[(-0.62, 0.74), (0.62, 0.74), (0.58, 0.92), (-0.58, 0.92)], bars=4, barmat=TRIM, bar_h=0.014)], badge=None)
    s.words("Trunk", "ENGINE. PROBABLY.", L, "y", -1, (0, 1.2), 0.1, WHITE)
    s.words("Grille", "FRAGILE TRANSIT", L, "y", 1, (0, 1.0), 0.085, CHROME)
    s.lamps_on(L, [
        ("Headlight", True, LAMPBACK, ("poly", [(0.66, 0.72), (1.14, 0.75), (1.14, 0.93), (0.70, 0.93)], 0.05), dict(deep=0.4, bulbs=[(0.78, 0.825, 0.062), (0.95, 0.84, 0.055)])),
        ("Headlight", True, AMBER, ("poly", [(1.03, 0.77), (1.14, 0.775), (1.14, 0.91), (1.035, 0.91)], 0.02), dict(rim=0, d=0.006, deep=0.4)),
        ("BumperF", True, LAMPBACK, ("round", 0.86, 0.54, 0.055), dict(rim=0.02, bulbs=[(0.86, 0.54, 0.04)])),
        ("TailLight", False, TAILDARK, ("poly", [(0.97, 0.80), (1.14, 0.80), (1.14, 1.48), (0.97, 1.48)], 0.04), dict(deep=0.25)),
        ("TailLight", False, TAIL, ("poly", [(0.985, 1.22), (1.13, 1.22), (1.13, 1.455), (0.985, 1.455)], 0.03), dict(rim=0, d=0.006, deep=0.25)),
        ("TailLight", False, AMBER, ("poly", [(0.985, 1.02), (1.13, 1.02), (1.13, 1.18), (0.985, 1.18)], 0.02), dict(rim=0, d=0.006, deep=0.25)),
        ("TailLight", False, HEAD, ("poly", [(0.985, 0.84), (1.13, 0.84), (1.13, 0.98), (0.985, 0.98)], 0.02), dict(rim=0, d=0.006, deep=0.25)),
        ("TailLight", False, TAIL, ("poly", [(0.62, 2.60), (0.90, 2.60), (0.90, 2.66), (0.62, 2.66)], 0.015), dict(rim=0.006)),
    ])
    # where it's going
    s.panel("Body", L, rect(-0.80, 0.80, 2.50, 2.77), "y", 1, BLACK)
    s.words("Body", "42  SOFA ST", L, "y", 1, (0, 2.635), 0.2, SIGN, off=0.012)
    s.panel("Body", L, rect(2.25, 3.45, 2.49, 2.70), "x", 1, BLACK)
    s.words("Body", "42  SOFA ST", L, "x", 1, (2.85, 2.595), 0.14, SIGN, off=0.012)
    s.panel("Body", L, rect(-0.2, 0.2, 2.44, 2.70), "y", -1, BLACK)
    s.words("Body", "42", L, "y", -1, (0, 2.57), 0.18, SIGN, off=0.012)
    # what it's paid for with
    s.panel("Body", L, rect(-1.55, 1.75, 0.44, 0.84), "x", -1, WHITE)
    s.words("Body", "PIVOT! FURNITURE", L, "x", -1, (0.1, 0.705), 0.2, BRAKE, off=0.012)
    s.words("Body", "it fits. probably.", L, "x", -1, (0.1, 0.53), 0.12, INK, off=0.012)
    s.words("Body", "FRAGILE TRANSIT", L, "x", 1, (-3.95, 0.6), 0.15, WHITE)
    s.words("Body", "LATE? SO ARE WE.", L, "y", -1, (0, 1.485), 0.085, WHITE)
    s.plates("BUS 42", ((L, 0.56), (L, 0.52)))
    s.wheels(1.22 - 0.155, 0.28, rear=(1.22 - 0.27, 0.5))
    # on the roof
    zt = L.top(0) + 0.05
    for y, w, l, h in ((-2.3, 1.7, 2.3, 0.24), (1.9, 1.3, 1.1, 0.14)):
        s.add("RoofBox", box((w, l, h), (0, y, zt + h / 2 - 0.03), WHITE, bevel=0.05, segments=2))
        s.blocks.append(((w, l, h), (0, y, zt + h / 2 - 0.03), WHITE))
        for i in range(int(l / 0.16)):
            s.add("RoofBox", box((w * 0.7, 0.05, 0.012), (0, y - l / 2 + 0.12 + i * 0.16, zt + h - 0.026), TRIM, bevel=0.0))
    for y in (0.4, -4.2):
        s.add("RoofBox", box((0.7, 0.7, 0.07), (0, y, zt), TRIM, bevel=0.03, segments=1))
    s.arm_mirror((0.95, 4.98, 2.62), (1.36, 5.28, 2.50), 0.22, 0.40)
    s.wipers(L, [((-0.10, 1.12), (-0.86, 1.75)), ((0.62, 1.12), (0.10, 1.85))])
    s.add("Exhaust", tube([(-0.8, -4.0, 0.36), (-0.8, -4.9, 0.36), (-0.8, -5.12, 0.33)], 0.045, IRON, n=8))
    bus_inside(s, L)


def bus_inside(s, L):
    zf, zr = 0.44, 0.78       # the floor, and the higher one at the back
    s.seats = []
    x = -0.70
    s.seats.append((x, 3.98 - 0.30, 1.06))
    s.driver(x, 3.98, zf + 0.12, 1.06, 4.62, 1.14, (-1.12, 0.10))
    p = [box((2.32, 9.75, 0.05), (0, 0, zf - 0.025), FLOOR, bevel=0.0), box((2.3, 3.35, zr - zf), (0, -3.24, (zr + zf) / 2), FLOOR, bevel=0.0),
         box((0.8, 0.3, 0.17), (0, -1.44, zf + 0.085), FLOOR, bevel=0.0), box((0.8, 0.03, 0.03), (0, -1.29, zf + 0.165), POLE, bevel=0.0),
         box((0.8, 0.03, 0.03), (0, -1.57, zr - 0.005), POLE, bevel=0.0), box((1.0, 1.5, 0.12), (-0.66, 4.05, zf + 0.06), FLOOR, bevel=0.0)]
    # the boxes over the wheels
    for y, zz in ((s.yf, zf), (s.yr, zr)):
        for sx in (-1, 1):
            p.append(box((0.5, 1.22, 1.14 - zz), (sx * 0.92, y, (1.14 + zz) / 2), INNER, bevel=0.05, segments=1))
    # who sits where
    for y in (2.98,):
        p += pair(s, -0.72, y, 1.36, 1.10)
    for y in (1.62, 0.84, 0.06, -0.72):
        p += pair(s, -0.72, y, 0.90, zf)
    p += pair(s, 0.72, 1.72, 0.90, zf)
    p += pair(s, 0.72, -0.86, 0.90, zf)
    for y in (-1.80, -3.72):
        for sx in (-1, 1):
            p += pair(s, sx * 0.72, y, 1.24, zr)
    for sx in (-1, 1):
        p += pair(s, sx * 0.72, -2.78, 1.36, 1.10)
    for i in range(5):
        p += perch(-0.86 + i * 0.43, -4.42, 1.26, zr)
    # somewhere to put the big suitcase
    p.append(box((0.62, 1.1, 0.05), (0.84, 2.6, 1.17), INNER, bevel=0.01, segments=1))
    for y in (2.08, 3.12):
        p.append(tube([(0.56, y, 1.16), (0.56, y, 1.5), (1.1, y, 1.5)], 0.014, POLE, n=6))
    # poles, rails along the ceiling, straps to hang on to
    zc = 2.74
    for x, y in ((-0.30, 3.42), (0.34, 3.46), (0.42, 0.78), (0.42, -0.72), (-0.30, 1.14), (-0.30, -0.42), (0.30, -2.36), (-0.30, -3.3), (0.5, 0.02)):
        p.append(tube([(x, y, zf if y > -1.5 else zr), (x, y, zc)], 0.017, POLE, n=7))
    for x in (-0.32, 0.36):
        p.append(tube([(x, 3.45, zc), (x, 3.42, 2.44), (x, -4.2, 2.44), (x, -4.23, zc)], 0.015, POLE, n=6))
        for i in range(9):
            y = 2.9 - i * 0.78
            p.append(box((0.03, 0.006, 0.2), (x, y, 2.35), INNER, bevel=0.0))
            p.append(sweep([(x, y - 0.055, 2.17), (x, y - 0.03, 2.26), (x, y + 0.03, 2.26), (x, y + 0.055, 2.17), (x, y - 0.055, 2.17)], 0.018, 0.018, INNER, bev=0.0))
    # the wall behind the driver, and the thing that eats your ticket
    p += [box((0.86, 0.03, 1.15), (-0.76, 3.46, zf + 0.6), INNER, bevel=0.01, segments=1), box((0.8, 0.012, 0.5), (-0.76, 3.46, zf + 1.45), MIRROR, bevel=0.0),
          tube([(0.06, 4.05, zf), (0.06, 4.05, 1.12)], 0.025, IRON, n=8), box((0.18, 0.15, 0.24), (0.06, 4.05, 1.22), POLE, bevel=0.03, segments=2),
          box((0.012, 0.1, 0.09), (0.155, 4.05, 1.27), SIGN, bevel=0.0)]
    # the ceiling with its lights
    p.append(box((2.1, 9.7, 0.02), (0, -0.05, 2.80), LINING, bevel=0.0))
    for sx in (-1, 1):
        p.append(box((0.34, 9.6, 0.02), (sx * 0.955, -0.05, 2.70), LINING, bevel=0.0, rot=(0, sx * 0.62, 0)))
        p.append(box((0.14, 8.4, 0.02), (sx * 0.66, -0.4, 2.785), SIGN, bevel=0.0))
        for i in range(5):     # adverts
            p.append(box((0.24, 0.62, 0.006), (sx * 0.945, 2.6 - i * 1.55, 2.685), [BRAKE, CLOTH, POLE, WHITE, GREEN][i], bevel=0.0, rot=(0, sx * 0.62, 0)))
    s.add("Interior", *p)
    s.engine_at(-4.62, 0.62, 0.9, 0.5, 0.3)


KINDS = {}
KINDS["bus"] = dict(make=bus, L=10.2, W=2.44, H=2.95, wr=0.47, yf=2.60, yr=-2.75, belt=1.15, cab=[2.36, 2.95, 10.0, 0.0], pipes=[(-0.8, -5.1, 0.33)],
                    notes=dict(rear_engine=True, doors=[["DoorFR", "DoorFR2"], ["DoorMR", "DoorMR2"]], door=[1.75, -4.14], door2=[1.75, -0.02]))


# ------------------------------------------------------------------ the school bus

def bench(x, y, z, zf, w=0.92):
    return [box((w, 0.44, 0.13), (x, y - 0.2, z - 0.065), VINYL, bevel=0.035, segments=2),
            box((w, 0.13, 0.78), (x, y - 0.46, z + 0.30), VINYL, bevel=0.045, segments=2, rot=(math.radians(8), 0, 0)),
            box((0.05, 0.3, z - 0.13 - zf), (x - w * 0.36, y - 0.22, (z - 0.13 + zf) / 2), IRON, bevel=0.0),
            box((0.05, 0.3, z - 0.13 - zf), (x + w * 0.36, y - 0.22, (z - 0.13 + zf) / 2), IRON, bevel=0.0)]


def bus_school(s):
    B = Loft(-5.1, 3.05, wid=1.20, bot=0.72, top=[(-5.1, 2.98), (-4.6, 3.05), (2.6, 3.05), (3.05, 2.98)], mid=1.3, low=0.99, high=0.95, crown=0.13, r=0.26,
             nose=0.12, tail=0.10, nosev=0.10, tailv=0.10, bow=0.05, step=0.42, deck=5)
    N = Loft(2.75, 5.1, wid=[(2.75, 1.05), (4.2, 1.0), (5.1, 0.86)], bot=[(2.75, 0.62), (5.1, 0.62)], top=[(2.75, 1.66), (3.4, 1.62), (4.6, 1.50), (5.1, 1.38)], mid=1.05,
             low=0.96, high=[(2.75, 0.9), (5.1, 0.86)], crown=0.07, r=0.16, nose=0.22, tail=0.05, nosev=0.12, tailv=0.04, bow=0.08, step=0.2)

    def look(c, n):
        if n.z > 0.75 and c.z > 2.8:
            return WHITE
        for z in (0.92, 1.30, 1.66):
            if abs(c.z - z) < 0.045 and abs(n.x) > 0.5:
                return BLACK
        return None
    e = s.skin(B, bands=(sum(([z - 0.045, z + 0.045] for z in (0.92, 1.30, 1.66)), []), look))
    f = s.skin(N, inner=INNER)
    # the skirt round the wheels
    s.arches(e, s.yr, deep=0.45)
    s.arches(f, s.yf, deep=0.42, lips=BLACK, out=0.05)
    # the windscreen in two halves, a row of windows with sashes on either side
    for name, a, b in (("PaneF", -1.02, -0.03), ("PaneF2", 0.03, 1.02)):
        s.window(e, name, rect(a, b, 1.76, 2.62), "y", 1, r=0.06)
    for sx, sd in ((1, "R"), (-1, "L")):
        for i in range(8 if sx > 0 else 9):
            b = (1.98 if sx > 0 else 2.90) - i * 0.86
            a = b - 0.76
            if a < -4.98:
                continue
            s.window(e, "PaneS%d%s" % (i, sd), rect(a, b, 1.78, 2.60), "x", sx, r=0.05)
            x = B.side((a + b) / 2, 2.2, sx)
            s.add("Body", sweep([(x - sx * 0.004, a, 2.2), (x - sx * 0.004, b, 2.2)], 0.03, 0.035, HUB, bev=0.0))
    # the way in, by the driver; the way out, at the back
    s.leaf(e, "DoorFR", 1, rect(2.50, 2.92, 0.76, 2.62), [rect(2.55, 2.87, 1.75, 2.54), rect(2.55, 2.87, 0.92, 1.62)], True, BLACK)
    s.leaf(e, "DoorFR2", 1, rect(2.08, 2.50, 0.76, 2.62), [rect(2.13, 2.45, 1.75, 2.54), rect(2.13, 2.45, 0.92, 1.62)], False, BLACK)
    door = rect(-0.46, 0.46, 0.86, 2.62)
    o = both(e["thick"], prism(rounded(grow(door, -2 * GAP), 0.05, 3), "y", B.y0 - 0.5, B.y0 + 0.35, BLACK))
    for i, w in enumerate((rect(-0.36, 0.36, 1.80, 2.50), rect(-0.36, 0.36, 1.05, 1.52))):
        cut(o, prism(rounded(w, 0.05), "y", B.y0 - 0.5, B.y0 + 0.35, TRIM))
        n = "PaneB" + ("" if i == 0 else "2")
        s.add(n, patch(B, 0.014, prism(rounded(grow(w, 0.014), 0.05), "y", B.y0 - 0.5, B.y0 + 0.35), GLASS, n))
        s.child[n] = "DoorB"
        s.seen.append([B, w, "y", -1, GLASS])
    s.add("DoorB", o, box((0.32, 0.05, 0.04), (-0.2, B.y0 - 0.03, 1.64), CHROME, bevel=0.012, segments=1))
    s.hinge["DoorB"] = Vector((0.45, B.y0 + 0.02, 1.6))
    cut(e["o"], prism(rounded(door, 0.05, 3), "y", B.y0 - 0.5, B.y0 + 0.35, BLACK))
    for i, sx in enumerate((-1, 1)):
        s.window(e, "PaneB%d" % (3 + i), rect(*sorted((sx * 0.56, sx * 1.0)), 1.80, 2.50), "y", -1, r=0.05)
    # the bonnet: the upper half of the nose
    y0, y1, zs = 3.08, 5.3, 1.24
    s.add("Hood", both(f["o"], prism(rect(y0 + 0.01, y1, zs + 0.01, 2.2), "x", -1.4, 1.4, BLACK), keep=False))
    cut(f["o"], prism(rect(y0, y1, zs, 2.2), "x", -1.4, 1.4, BLACK))
    s.hinge["Hood"] = Vector((0, y0 + 0.04, 1.6))
    s.words("Hood", "SLOW", N, "y", 1, (0, 1.315), 0.09, INK)
    s.engine_at(3.95, 0.98, 0.7, 0.9, 0.5)
    s.grille_on(N, [dict(pts=[(-0.46, 0.80), (0.46, 0.80), (0.46, 1.18), (-0.46, 1.18)], bars=7, frame=0.012, bar_h=0.02)])
    s.lamps_on(N, [
        ("Headlight", True, HEAD, ("round", 0.66, 1.03, 0.105), dict(rim=0.03, deep=0.5)),
        ("Headlight", True, AMBER, ("round", 0.66, 0.84, 0.05), dict(rim=0.015, deep=0.5)),
    ])
    s.lamps_on(B, [
        ("TailLight", False, TAIL, ("round", 0.96, 1.48, 0.085), dict(rim=0.02, deep=0.3)),
        ("TailLight", False, AMBER, ("round", 0.72, 1.48, 0.075), dict(rim=0.02, deep=0.3)),
        ("TailLight", False, HEAD, ("round", 0.96, 1.10, 0.06), dict(rim=0.02, deep=0.3)),
        ("TailLight", False, TAIL, ("round", 0.72, 1.10, 0.06), dict(rim=0.02, deep=0.3)),
    ])
    # bumpers of plain black steel
    for y, front, w in ((5.16, True, 1.12), (-5.2, False, 1.18)):
        sg = 1 if front else -1
        s.add("BumperF" if front else "BumperR", sweep([(-w, y - sg * 0.28, 0.62), (-w + 0.08, y - sg * 0.02, 0.62), (0, y + sg * 0.02, 0.62), (w - 0.08, y - sg * 0.02, 0.62), (w, y - sg * 0.28, 0.62)], 0.05, 0.26, BLACK))
        s.blocks.append(((2 * w, 0.1, 0.26), (0, y, 0.62), BLACK))
    s.add("BumperF", *plate("ABC 123", 0, 5.21, 0.62, True))
    s.add("BumperR", *plate("ABC 123", 0, -5.25, 0.62, False))
    # signs and warning lamps over the windows
    for side, y in ((1, 3.05), (-1, -5.1)):
        s.panel("Body", B, rect(-0.62, 0.62, 2.68, 2.90), "y", side, BLACK)
        s.words("Body", "SCHOOL BUS", B, "y", side, (0, 2.79), 0.175, SCHOOL, off=0.012)
        for x, m in ((0.74, AMBER), (0.93, TAIL)):
            for sx in (1, -1):
                yy = B.end(x, 2.78, side > 0) + side * 0.02
                s.add("Body", box((0.17, 0.03, 0.17), (sx * x, yy - side * 0.012, 2.78), BLACK, bevel=0.01, segments=1),
                      finish(spin([(0.066, 0.0), (0.055, 0.02), (0.03, 0.032), (0.0, 0.036)], m, axis="y", sx=side, at=(sx * x, yy, 2.78), steps=16, smooth=80)))
                s.blocks.append(((0.13, 0.03, 0.13), (sx * x, yy, 2.78), m))
    for sx in (1, -1):
        s.words("Body", "SCHOOL DISTRICT 404 · BUS NOT FOUND", B, "x", sx, (-1.2, 1.11), 0.17, INK)
        s.words("Body", "13", B, "x", sx, (-4.6, 2.78), 0.17, INK)
    # the arm that stops everybody
    sx = -1
    x = B.side(1.9, 1.48, -1) - 0.05
    s.add("StopArm", box((0.05, 0.12, 0.3), (x + 0.02, 2.05, 1.48), BLACK, bevel=0.01, segments=1), cyl(0.24, 0.02, (x - 0.02, 1.78, 1.48), BRAKE, rot=(math.radians(22.5), R90, 0), verts=8),
          cyl(0.215, 0.024, (x - 0.02, 1.78, 1.48), PLATE, rot=(math.radians(22.5), R90, 0), verts=8), cyl(0.2, 0.028, (x - 0.02, 1.78, 1.48), BRAKE, rot=(math.radians(22.5), R90, 0), verts=8),
          text("STOP", (x - 0.037, 1.78, 1.48), 0.14, PLATE, rot=(R90, 0, -R90), extrude=0.002))
    s.blocks.append(((0.03, 0.42, 0.42), (x - 0.02, 1.78, 1.48), BRAKE))
    s.wheels(1.0, 0.27, rear=(0.95, 0.5), colour=STEEL)
    # hooped mirrors out on the nose, others by the doors
    s.arm_mirror((0.86, 4.55, 1.45), (1.18, 4.86, 1.98), 0.2, 0.24, down=0.12)
    s.wipers(B, [((-0.2, 1.72), (-0.82, 2.2)), ((0.8, 1.72), (0.2, 2.2))])
    s.add("Exhaust", tube([(0.7, -3.4, 0.55), (0.7, -5.0, 0.55), (0.7, -5.26, 0.52)], 0.05, IRON, n=8))
    for x in (-0.4, 0.4):
        s.add("Arches", box((0.1, 9.4, 0.18), (x, -0.2, 0.62), IRON, bevel=0.0))
    for y in (0.9, -4.0):
        s.add("RoofBox", box((0.6, 0.6, 0.08), (0, y, 3.2), WHITE, bevel=0.03, segments=1))
    # inside: benches, benches, benches
    zf = 0.98
    s.seats = [(-0.62, 2.42 - 0.3, 1.52)]
    s.driver(-0.62, 2.42, zf, 1.52, 2.82, 1.60, (-1.05, 0.62), tilt=45.0)
    p = [box((2.3, 7.7, 0.05), (0, -1.15, zf - 0.025), FLOOR, bevel=0.0), box((0.7, 0.62, 0.05), (0.75, 2.55, 0.80), FLOOR, bevel=0.0),
         box((0.95, 0.04, 0.75), (0.66, 1.90, zf + 0.4), VINYL, bevel=0.015, segments=1), box((2.2, 7.6, 0.02), (0, -1.1, 3.0), LINING, bevel=0.0)]
    y = 1.35
    while y > -4.5:
        for x in (-0.66, 0.66):
            p += bench(x, y, 1.45, zf)
            for e_ in (-0.22, 0.22):
                s.seats.append((x + e_, y - 0.18, 1.45))
        y -= 0.86
    for sx in (-1, 1):
        p.append(box((0.12, 6.8, 0.02), (sx * 0.5, -1.4, 2.985), SIGN, bevel=0.0))
        p.append(box((0.5, 1.2, 0.2), (sx * 0.9, s.yr, zf + 0.06), INNER, bevel=0.04, segments=1))
    # somebody forgot these
    p += [box((0.3, 0.18, 0.36), (0.75, -0.22, 1.63), BRAKE, bevel=0.06, segments=2), box((0.22, 0.05, 0.16), (0.75, -0.11, 1.56), CLOTH, bevel=0.02, segments=1),
          box((0.3, 0.2, 0.05), (-0.7, -2.0, 1.475), WHITE, bevel=0.0)]
    s.add("Interior", *p)


KINDS["bus_school"] = dict(make=bus_school, L=10.4, W=2.40, H=3.15, wr=0.48, yf=4.05, yr=-2.75, belt=1.7, paint=SCHOOL, cab=[2.26, 3.1, 8.1, 1.02],
                           pipes=[(0.7, -5.26, 0.52)], notes=dict(doors=[["DoorFR", "DoorFR2"]], door=[1.75, -2.5]))

# ------------------------------------------------------------------ cabs that sit over their engine

def cab_over(s, y0, y1, top, doors, wind, zsill, wid=1.13, bot=0.52, wtop=None, arch=True, inner=INNER, bands=None, step=0.25):
    """A cab with a flat face. doors: [(tag, back, front, its foot)], wind: (half width, z, z) of the windscreen."""
    wtop = wtop or top - 0.32
    L = Loft(y0, y1, wid=wid, bot=[(y0, bot), (y1 - 0.35, bot), (y1, bot + 0.05)], top=[(y0, top), (y1 - 0.5, top), (y1, top - 0.07)], mid=bot + 0.75, low=0.98, high=0.925,
             crown=0.05, r=0.14, nose=0.22, tail=0.06, nosev=0.14, tailv=0.05, bow=0.08, step=step, deck=4)
    e = s.skin(L, inner=inner, bands=bands)
    if arch:
        s.arches(e, s.yf, deep=0.45)
    x, z0, z1 = wind
    s.window(e, "PaneF", rect(-x, x, z0, z1), "y", 1, r=0.09)
    for tag, a, b, foot in doors:
        for sx, sd in ((1, "R"), (-1, "L")):
            w = [(a + 0.09, zsill), (b - 0.08, zsill - (0.06 if tag == "F" else 0.0)), (b - 0.08, wtop - 0.07), (a + 0.09, wtop - 0.07)]
            s.leaf(e, "Door" + tag + sd, sx, rect(a, b, foot, wtop), w, True, card=(a + 0.16, zsill - 0.14))
    return e, L


def frame(s, y0, y1, z=0.78, x=0.42):
    """What everything's bolted to."""
    for sx in (-1, 1):
        s.add("Arches", box((0.09, y1 - y0, 0.2), (sx * x, (y0 + y1) / 2, z), IRON, bevel=0.0))
    for i in range(int((y1 - y0) / 0.9)):
        s.add("Arches", box((2 * x, 0.08, 0.14), (0, y0 + 0.3 + i * 0.9, z), IRON, bevel=0.0))
    s.blocks.append(((2 * x + 0.1, y1 - y0, 0.2), (0, (y0 + y1) / 2, z), IRON))


def flaps(s, y, x, w, zt):
    """Mudguards over wheels that stand free, and the rubber behind them."""
    r = s.wr + 0.09
    for sx in (-1, 1):
        pts = [(sx * x, y + r * math.cos(a), s.wr + r * math.sin(a)) for a in (math.radians(12 + 12 * i) for i in range(14))]
        s.add("Arches", sweep(pts, w, 0.02, TRIM, bev=0.0, up=Vector((0, 0, 1))))
        s.add("Arches", box((w, 0.012, 0.42), (sx * x, y - r - 0.03, s.wr - 0.02), BLACK, bevel=0.0))


def lamp_box(s, part, x, y, z, w, h, m, front=False):
    sg = 1 if front else -1
    for sx, sd in ((1, "R"), (-1, "L")):
        s.add(part + sd, box((w, 0.05, h), (sx * x, y, z), m, bevel=0.012, segments=1))
        if m in (TAIL, HEAD, AMBER):
            s.blocks.append(((w, 0.05, h), (sx * x, y + sg * 0.004, z), m))


def beacons(s, y, z, w, reds=True):
    """The bar on the roof that makes everybody pull over."""
    s.add("Siren", box((w, 0.3, 0.07), (0, y, z), BLACK, bevel=0.02, segments=1), box((0.34, 0.26, 0.13), (0, y, z + 0.08), HUB, bevel=0.03, segments=2))
    n = 2
    ww = (w - 0.4) / 2 / n
    for sx in (-1, 1):
        for i in range(n):
            m = SIREN_R if (i + (0 if sx > 0 else 1)) % 2 == 0 else SIREN_B
            s.add("Siren", box((ww - 0.02, 0.27, 0.14), (sx * (0.19 + ww * (i + 0.5)), y, z + 0.085), m, bevel=0.045, segments=2))
        s.blocks.append(((w / 2, 0.28, 0.18), (sx * w / 4, y, z + 0.06), SIREN_R if sx < 0 else SIREN_B))
    for x in (-w * 0.36, w * 0.36):
        s.add("Siren", box((0.06, 0.2, 0.1), (x, y, z - 0.06), BLACK, bevel=0.0))


def shutter(s, L, side, a, b, z0, z1):
    """A roller shutter in the side of a truck, with its handle."""
    s.panel("Body", L, rect(a, b, z0, z1), "x", side, STEEL, r=0.02)
    n = int((z1 - z0) / 0.075)
    for i in range(1, n):
        z = z0 + (z1 - z0) * i / n
        x = L.side((a + b) / 2, z, side) + side * 0.005
        s.add("Body", box((0.006, b - a - 0.02, 0.012), (x, (a + b) / 2, z), IRON, bevel=0.0))
    x = L.side((a + b) / 2, z0 + 0.1, side)
    s.add("Body", box((0.03, (b - a) * 0.5, 0.03), (x + side * 0.018, (a + b) / 2, z0 + 0.09), CHROME, bevel=0.008, segments=1))
    for y in (a, b):
        s.add("Body", box((0.02, 0.03, z1 - z0 + 0.04), (x + side * 0.004, y, (z0 + z1) / 2), HUB, bevel=0.0))


def truck_fire(s):
    white = ([1.02, 1.24], lambda c, n: WHITE if 1.02 < c.z < 1.24 and abs(n.z) < 0.7 else None)
    e, L = cab_over(s, 0.55, 3.75, 2.72, [("F", 2.86, 3.58, 0.66), ("R", 0.70, 1.48, 0.66)], (0.98, 1.52, 2.44), 1.52, wid=1.18, bands=white)
    for sx, sd in ((1, "R"), (-1, "L")):
        s.window(e, "PaneS0" + sd, rect(1.72, 2.62, 1.52, 2.33), "x", sx)
    # everything there's room for, behind shutters
    B = Loft(-3.85, 0.50, wid=1.2, bot=0.52, top=2.42, mid=1.4, low=0.995, high=0.99, crown=0.01, r=0.05, nose=0.05, tail=0.05, nosev=0.05, tailv=0.05, step=0.5, deck=2)
    f = s.skin(B, inner=INNER, bands=white)
    s.arches(f, s.yr, deep=0.5)
    for sx in (1, -1):
        shutter(s, B, sx, -3.70, -2.62, 0.68, 2.20)
        shutter(s, B, sx, -2.50, -1.30, 1.30, 2.20)
        shutter(s, B, sx, -1.18, -0.30, 0.68, 2.20)
        # the pump: gauges, taps and things to screw a hose to
        s.panel("Body", B, rect(-0.20, 0.42, 0.68, 2.20), "x", sx, STEEL)
        x = B.side(0.1, 1.5, sx) + sx * 0.006
        for i in range(3):
            for j in range(2):
                y, z = -0.06 + i * 0.17, 1.98 - j * 0.2
                s.add("Body", spin([(0.066, 0.0), (0.066, 0.02), (0.056, 0.022), (0.054, 0.012), (0.0, 0.012)], CHROME, axis="x", sx=sx, at=(x, y, z), steps=14),
                      cyl(0.054, 0.004, (x + sx * 0.013, y, z), PLATE, rot=(0, R90, 0), verts=14), box((0.004, 0.005, 0.05), (x + sx * 0.017, y, z + 0.015), BRAKE, bevel=0.0, rot=(0.7 * i, 0, 0)))
            y = -0.06 + i * 0.17
            s.add("Body", cyl(0.055, 0.12, (x + sx * 0.05, y, 1.42 - (i % 2) * 0.22), [BRAKE, HUB, POLE][i], rot=(0, R90, 0), verts=12, bevel=0.01),
                  cyl(0.075, 0.05, (x + sx * 0.02, y, 1.42 - (i % 2) * 0.22), CHROME, rot=(0, R90, 0), verts=12),
                  tube([(x, y, 1.62), (x + sx * 0.05, y, 1.63), (x + sx * 0.06, y, 1.72)], 0.012, CHROME, n=6),
                  finish(spin([(0.0, -0.02), (0.018, -0.012), (0.022, 0.0), (0.018, 0.012), (0.0, 0.02)], BRAKE, axis="z", at=(x + sx * 0.06, y, 1.735), steps=10)))
        s.words("Body", "POLITE FIRE DEPT.", B, "x", sx, (-2.0, 2.31), 0.16, WHITE)
        s.words("DoorF" + ("R" if sx > 0 else "L"), "7", L, "x", sx, (3.24, 1.13), 0.2, INK)
        # steps under the doors
        for y in (3.2, 1.1):
            s.add("Arches", box((0.22, 0.6, 0.035), (sx * 1.06, y, 0.50), STEEL, bevel=0.0))
    s.words("Body", "FIRE", L, "y", 1, (0, 1.36), 0.17, WHITE)
    s.words("Body", "KEEP BACK 2 SOFAS", B, "y", -1, (0, 1.13), 0.15, INK)
    # a bumper you could sit on
    s.add("BumperF", sweep([(-1.15, 3.42, 0.62), (-1.10, 3.86, 0.62), (0, 3.96, 0.62), (1.10, 3.86, 0.62), (1.15, 3.42, 0.62)], 0.10, 0.30, CHROME, bev=0.3),
          box((0.5, 0.05, 0.12), (0.55, 3.98, 0.63), PLATE, bevel=0.01, segments=1), text("SORRY!", (0.55, 4.008, 0.63), 0.1, INK, rot=(R90, 0, math.pi), extrude=0.002),
          cyl(0.1, 0.2, (-0.55, 3.98, 0.64), CHROME, rot=(R90, 0, 0), verts=18, bevel=0.015), cyl(0.075, 0.22, (-0.55, 3.98, 0.64), BLACK, rot=(R90, 0, 0), verts=16))
    s.blocks.append(((2.24, 0.16, 0.3), (0, 3.9, 0.62), CHROME))
    s.add("BumperR", box((2.3, 0.4, 0.06), (0, -4.0, 0.52), STEEL, bevel=0.0), box((2.3, 0.05, 0.16), (0, -4.18, 0.5), HAZARD, bevel=0.0))
    for i in range(8):
        s.add("BumperR", box((0.14, 0.052, 0.162), (-1.0 + i * 0.288, -4.181, 0.5), BRAKE, bevel=0.0))
    s.blocks.append(((2.3, 0.4, 0.16), (0, -4.0, 0.5), HAZARD))
    s.grille_on(L, [dict(pts=[(-0.55, 0.86), (0.55, 0.86), (0.55, 1.20), (-0.55, 1.20)], bars=5, frame=0.014, bar_h=0.025)])
    s.lamps_on(L, [("Headlight", True, HEAD, ("round", 0.76, 1.00, 0.095), dict(rim=0.03, deep=0.4)), ("Headlight", True, HEAD, ("round", 0.97, 1.00, 0.075), dict(rim=0.02, deep=0.5)),
                   ("Headlight", True, AMBER, ("poly", [(0.72, 0.82), (1.02, 0.82), (1.02, 0.87), (0.72, 0.87)], 0.02), dict(rim=0.01, deep=0.5))])
    s.lamps_on(B, [("TailLight", False, TAIL, ("round", 1.02, 1.55, 0.085), dict(rim=0.02, deep=0.3)), ("TailLight", False, AMBER, ("round", 1.02, 1.34, 0.075), dict(rim=0.02, deep=0.3)),
                   ("TailLight", False, HEAD, ("round", 1.02, 0.86, 0.065), dict(rim=0.02, deep=0.3)), ("TailLight", False, SIREN_R, ("round", 1.02, 2.2, 0.09), dict(rim=0.02, deep=0.3))])
    s.panel("Body", B, rect(-0.78, 0.78, 1.30, 2.20), "y", -1, STEEL)
    for i in range(1, 11):
        s.add("Body", box((1.5, 0.008, 0.012), (0, B.y0 - 0.006, 1.30 + i * 0.082), IRON, bevel=0.0))
    s.add("BumperF", *plate("HOT 911", 0, 3.99, 0.42, True, w=0.42))
    s.add("BumperR", *plate("HOT 911", 0.6, -4.215, 0.5, False, w=0.42))
    beacons(s, 3.05, 2.86, 1.9)
    s.arm_mirror((1.08, 3.58, 2.2), (1.36, 3.72, 2.22), 0.2, 0.4, CHROME, down=0.24)
    s.wipers(L, [((-0.12, 1.56), (-0.8, 2.1)), ((0.7, 1.56), (0.1, 2.15))])
    # the ladder, and hoses in the bed under it
    for x in (-0.30, 0.30):
        for k, (dx, y0, y1, z) in enumerate(((0.0, -3.9, 2.3, 2.94), (0.06, -3.3, 2.7, 3.05))):
            xx = x + (dx if x < 0 else -dx)
            s.add("Ladder", box((0.05, y1 - y0, 0.09), (xx, (y0 + y1) / 2, z), STEEL, bevel=0.0))
    for i in range(20):
        s.add("Ladder", cyl(0.016, 0.56, (0, -3.7 + i * 0.31, 2.95), HUB, rot=(0, R90, 0), verts=6))
    s.blocks.append(((0.62, 6.4, 0.16), (0, -0.7, 3.0), STEEL))
    for y in (-3.2, -1.2, 0.3):
        s.add("Ladder", box((0.9, 0.09, 0.09), (0, y, 2.84), IRON, bevel=0.0), box((0.06, 0.06, 0.36), (-0.4, y, 2.62), IRON, bevel=0.0), box((0.06, 0.06, 0.36), (0.4, y, 2.62), IRON, bevel=0.0))
    for sx in (-1, 1):
        for i in range(3):
            s.add("Junk", spin([(0.10, -0.05), (0.30, -0.05), (0.32, 0.0), (0.30, 0.05), (0.10, 0.05)], HOSE, axis="x", at=(sx * (0.62 + i * 0.13), -2.6 + i * 0.5, 2.75), steps=20))
        s.add("Junk", box((0.07, 4.1, 0.16), (sx * 1.12, -1.68, 2.5), CHROME, bevel=0.02, segments=1))
    frame(s, -3.8, 2.6, 0.62)
    s.wheels(1.18 - 0.17, 0.32, rear=(1.2 - 0.3, 0.54), colour=CHROME)
    s.add("Exhaust", tube([(1.0, -0.9, 0.42), (1.1, -0.75, 0.42), (1.24, -0.7, 0.42)], 0.05, CHROME, n=8))
    # inside: two in front, three behind
    zf = 0.98
    s.seats = [(-0.66, 2.62 - 0.3, 1.40), (0.66, 2.62 - 0.3, 1.40)]
    s.driver(-0.66, 2.62, zf, 1.40, 3.22, 1.46, (-1.05, 1.05), tilt=42.0)
    p = seat(0.66, 2.62, 1.40, 0.52, 0.62) + [box((2.2, 3.0, 0.05), (0, 2.1, zf - 0.03), FLOOR, bevel=0.0), box((0.9, 1.1, 0.4), (0, 2.1, zf + 0.2), INNER, bevel=0.05, segments=1),
         box((2.1, 2.7, 0.02), (0, 2.0, 2.60), LINING, bevel=0.0), box((0.34, 0.34, 0.4), (0.66, 2.42, 1.2), INNER, bevel=0.0)]
    for x in (-0.66, 0.0, 0.66):
        p += seat(x, 1.22, 1.40, 0.5, 0.6)
        s.seats.append((x, 1.22 - 0.3, 1.40))
        p.append(finish(spin([(0.0, 0.16), (0.09, 0.13), (0.14, 0.05), (0.15, 0.0), (0.21, -0.03), (0.21, -0.045), (0.0, -0.03)], [BRAKE, POLE, BRAKE][int(x * 1.6) + 1], axis="z", at=(x, 0.72, 2.32), steps=16)))
    s.add("Interior", *p)
    s.engine_at(2.1, 0.75, 0.7, 0.8, 0.4)


def truck_garbage(s):
    e, L = cab_over(s, 1.85, 3.70, 2.48, [("F", 2.06, 3.26, 1.14)], (0.96, 1.44, 2.20), 1.44, wid=1.14)
    # what it's all about: a big tin on wheels with a mouth at the back
    B = Loft(-2.75, 1.62, wid=1.2, bot=0.92, top=[(-2.75, 3.02), (0.9, 3.02), (1.62, 2.75)], mid=1.9, low=0.97, high=0.93, crown=0.06, r=0.24, nose=0.06, tail=0.04, nosev=0.10, tailv=0.03, step=0.5, deck=3)
    f = s.skin(B, inner=IRON)
    for i in range(7):
        y = -2.55 + i * 0.66
        for sx in (1, -1):
            pts = [Vector((B.side(y, z, sx) + sx * 0.01, y, z)) for z in (0.98, 1.4, 1.9, 2.3, 2.62)]
            s.add("Body", sweep(pts, 0.09, 0.07, s.paint, up=Vector((0, 1, 0)), bev=0.2))
    for sx in (1, -1):
        s.add("Body", sweep([(sx * (abs(B.side(0, 1.0, sx)) + 0.02), -2.7, 1.0), (sx * (abs(B.side(0, 1.0, sx)) + 0.02), 1.5, 1.0)], 0.06, 0.10, TRIM))
        s.panel("Body", B, rect(-1.52, 0.72, 1.62, 2.20), "x", sx, WHITE, d=-0.075, r=0.05)
        x = B.side(-0.4, 1.95, sx)
        s.add("Body", text("ONE MAN'S TRASH", (x + sx * 0.088, -0.4, 2.0), 0.235, GREEN, rot=(R90, 0, R90 * sx), extrude=0.002),
              text("is our Tuesday", (x + sx * 0.088, -0.4, 1.76), 0.13, INK, rot=(R90, 0, R90 * sx), extrude=0.002))
    prof = [(-2.70, 0.72), (-3.45, 0.72), (-3.78, 1.02), (-3.78, 1.36), (-3.30, 2.25), (-2.95, 2.86), (-2.70, 2.98)]
    h = prism(prof, "x", -1.16, 1.16, s.paint)
    cut(h, prism([(-4.0, 1.20), (-4.0, 2.05), (-3.10, 2.05), (-2.86, 1.62), (-3.0, 1.10), (-3.5, 0.95), (-3.62, 1.20)], "x", -1.0, 1.0, BLACK))
    s.add("Body", finish(h, None, bevel=0.02, segments=1, smooth=False))
    s.add("Body", box((1.98, 0.05, 0.75), (0, -3.05, 1.68), STEEL, bevel=0.0, rot=(-0.5, 0, 0)), box((1.98, 0.09, 0.09), (0, -3.24, 1.36), IRON, bevel=0.0))
    s.blocks.append(((2.3, 0.95, 1.5), (0, -3.2, 1.45), GREEN))
    for i in range(10):
        s.add("Body", box((0.232, 0.03, 0.11), (-1.044 + i * 0.232, -3.80, 1.28), HAZARD if i % 2 else BLACK, bevel=0.0))
    for sx in (1, -1):
        s.add("Body", tube([(sx * 1.2, -3.35, 1.35), (sx * 1.27, -3.4, 1.4), (sx * 1.27, -3.2, 1.95), (sx * 1.2, -3.12, 2.0)], 0.02, POLE, n=6),
              box((0.34, 0.42, 0.04), (sx * 1.15, -3.62, 0.50), STEEL, bevel=0.0), box((0.05, 0.05, 0.3), (sx * 1.05, -3.5, 0.63), IRON, bevel=0.0),
              tube([(sx * 1.19, -2.62, 2.72), (sx * 1.19, -3.05, 2.0)], 0.045, CHROME, n=8), tube([(sx * 1.19, -2.62, 2.72), (sx * 1.19, -2.85, 2.34)], 0.06, IRON, n=8))
    # today's catch
    bag = mat("BinBag", "#17191E", 0.28)
    for i, (x, y, z, r) in enumerate(((-0.6, -3.35, 1.32, 0.26), (-0.1, -3.42, 1.28, 0.23), (0.42, -3.34, 1.34, 0.27), (0.78, -3.5, 1.26, 0.18), (0.15, -3.2, 1.55, 0.22))):
        s.add("Junk", finish(spin([(0.0, -r * 0.8), (r * 0.8, -r * 0.62), (r, -r * 0.1), (r * 0.82, r * 0.5), (r * 0.3, r * 0.86), (r * 0.14, r * 1.05), (r * 0.24, r * 1.25), (0.0, r * 1.2)], bag, axis="z", at=(x, y, z), steps=11)))
    s.add("Junk", box((0.5, 0.06, 0.4), (-0.75, -3.5, 1.6), mat("BigCard", "#B98A5A", 0.9), bevel=0.0, rot=(0.4, 0.5, 0.2)))
    lamp_box(s, "TailLight", 1.02, -3.80, 1.10, 0.14, 0.12, TAIL)
    lamp_box(s, "TailLight", 0.84, -3.80, 1.10, 0.14, 0.12, AMBER)
    s.add("BumperR", box((2.2, 0.1, 0.14), (0, -3.72, 0.62), IRON, bevel=0.015, segments=1), *plate("STINK 1", 0, -3.785, 0.62, False, w=0.42))
    s.add("BumperR", text("HONK IF IT SMELLS", (0, -3.80, 0.86), 0.13, WHITE, rot=(R90, 0, 0), extrude=0.002))
    s.bumper(e, True, 3.2, 0.80, 0.62)
    s.grille_on(L, [dict(pts=[(-0.7, 0.90), (0.7, 0.90), (0.7, 1.22), (-0.7, 1.22)], bars=5, barmat=TRIM, bar_h=0.03)])
    s.words("Grille", "GRUMBLE", L, "y", 1, (0, 1.32), 0.1, CHROME)
    s.lamps_on(L, [("BumperF", True, LAMPBACK, ("poly", [(0.62, 0.62), (1.05, 0.64), (1.05, 0.75), (0.62, 0.75)], 0.03), dict(deep=0.45, bulbs=[(0.74, 0.69, 0.042), (0.88, 0.695, 0.036)])),
                   ("Headlight", True, HEAD, ("round", 0.86, 1.06, 0.09), dict(rim=0.03, deep=0.45)), ("Headlight", True, AMBER, ("poly", [(1.0, 1.0), (1.07, 1.0), (1.07, 1.14), (1.0, 1.14)], 0.02), dict(rim=0.008, deep=0.5))])
    s.add("BumperF", *plate("STINK 1", 0, L.end(0, 0.7, True) + 0.014, 0.70, True, w=0.42))
    for x, m in ((-0.7, AMBER), (0.7, AMBER)):
        s.add("Siren", finish(spin([(0.09, 0.0), (0.085, 0.09), (0.06, 0.13), (0.0, 0.14)], m, axis="z", at=(x, 2.6, 2.53), steps=14)), cyl(0.1, 0.03, (x, 2.6, 2.52), BLACK, verts=14))
        s.blocks.append(((0.16, 0.16, 0.14), (x, 2.6, 2.59), AMBER))
    s.arm_mirror((1.03, 3.42, 2.1), (1.34, 3.60, 2.12), 0.2, 0.4)
    s.wipers(L, [((-0.12, 1.48), (-0.78, 1.95)), ((0.68, 1.48), (0.08, 2.0))])
    frame(s, -3.4, 2.4, 0.74)
    for sx in (1, -1):
        s.add("Arches", box((0.4, 0.9, 0.36), (sx * 0.94, 0.95, 0.62), IRON, bevel=0.05, segments=1))
    flaps(s, s.yr, 0.92, 0.6, 0)
    s.wheels(1.14 - 0.16, 0.30, rear=(1.18 - 0.29, 0.54))
    s.add("Exhaust", tube([(1.02, 1.74, 0.8), (1.02, 1.74, 2.8), (1.02, 1.70, 2.9)], 0.055, CHROME, n=10))
    s.blocks.append(((0.1, 0.1, 2.0), (1.02, 1.74, 1.85), CHROME))
    zf = 1.06
    s.seats = [(-0.60, 2.90 - 0.42, 1.36), (0.60, 2.90 - 0.42, 1.36)]
    s.driver(-0.60, 2.78, zf, 1.36, 3.22, 1.40, (-1.0, 1.0), tilt=42.0)
    s.add("Interior", *seat(0.60, 2.78, 1.36, 0.52, 0.6), box((2.1, 1.6, 0.05), (0, 2.76, zf - 0.03), FLOOR, bevel=0.0), box((0.5, 0.9, 0.24), (0, 2.6, zf + 0.12), INNER, bevel=0.04, segments=1),
          box((2.0, 1.4, 0.02), (0, 2.7, 2.36), LINING, bevel=0.0), box((0.3, 0.3, 0.3), (0.60, 2.55, 1.15), INNER, bevel=0.0),
          finish(spin([(0.0, -0.05), (0.045, -0.05), (0.05, 0.05), (0.04, 0.052), (0.0, 0.03)], WHITE, axis="z", at=(0.3, 3.2, 1.48), steps=12)))
    s.engine_at(2.6, 0.78, 0.7, 0.8, 0.36)


def truck_box(s):
    e, L = cab_over(s, 1.45, 3.15, 2.32, [("F", 1.64, 2.76, 1.06)], (0.93, 1.34, 2.06), 1.34, wid=1.08, bot=0.46)
    B = Loft(-3.15, 1.30, wid=1.2, bot=0.92, top=3.10, mid=2.0, low=1.0, high=1.0, crown=0.012, r=0.04, nose=0.04, tail=0.035, nosev=0.04, tailv=0.03, rb=0.02, step=0.5, deck=2)
    f = s.skin(B, inner=LINING, paint=WHITE, deep=0.05)
    # its door at the back, and what there is behind it
    door = rect(-1.08, 1.08, 1.06, 2.92)
    s.add("Trunk", both(f["thick"], prism(rounded(grow(door, -2 * GAP), 0.02, 2), "y", B.y0 - 0.5, B.y0 + 0.25, BLACK)))
    cut(f["o"], prism(rounded(door, 0.02, 2), "y", B.y0 - 0.5, B.y0 + 0.25, BLACK))
    s.hinge["Trunk"] = Vector((0, B.y0 + 0.03, 2.90))
    for i in range(1, 6):
        s.add("Trunk", box((2.12, 0.012, 0.014), (0, B.y0 - 0.004, 1.06 + i * 0.31), IRON, bevel=0.0))
    s.add("Trunk", box((0.3, 0.05, 0.05), (0, B.y0 - 0.02, 1.16), CHROME, bevel=0.012, segments=1),
          text("OBJECTS IN THIS TRUCK\nWERE ONCE LARGER", (0, B.y0 - 0.012, 2.15), 0.14, BRAKE, rot=(R90, 0, 0), extrude=0.002))
    for z0, z1 in ((0.94, 1.05), (2.94, 3.05)):
        s.add("Body", box((2.36, 0.03, z1 - z0), (0, B.y0 - 0.006, (z0 + z1) / 2), HUB, bevel=0.0))
    for sx in (1, -1):
        s.add("Body", box((0.09, 0.03, 2.1), (sx * 1.14, B.y0 - 0.006, 2.0), HUB, bevel=0.0))
        # the competition
        s.panel("Body", B, [(-3.10, 0.95), (-0.9, 0.95), (1.25, 1.75), (1.25, 2.15), (-0.9, 1.35), (-3.10, 1.35)], "x", sx, s.paint, r=0.0)
        s.words("Body", "HEAVE & HOPE", B, "x", sx, (-0.95, 2.42), 0.46, s.paint)
        s.words("Body", "MOVERS · we aim for the door", B, "x", sx, (-0.95, 2.02), 0.19, INK)
    lamp_box(s, "TailLight", 1.0, B.y0 + 0.02, 0.80, 0.26, 0.11, TAIL)
    lamp_box(s, "TailLight", 0.74, B.y0 + 0.02, 0.80, 0.18, 0.11, AMBER)
    s.add("BumperR", box((2.2, 0.34, 0.05), (0, B.y0 - 0.16, 0.56), STEEL, bevel=0.0), box((2.2, 0.06, 0.12), (0, B.y0 - 0.32, 0.55), HAZARD, bevel=0.0),
          *plate("OOF 404", 0, B.y0 - 0.36, 0.56, False, w=0.42))
    s.blocks.append(((2.2, 0.34, 0.12), (0, B.y0 - 0.16, 0.55), HAZARD))
    for x in (-0.6, 0.6):
        s.add("Arches", box((0.07, 0.5, 0.09), (x, B.y0 + 0.05, 0.62), IRON, bevel=0.0))
    s.bumper(e, True, 2.70, 0.74, 0.56)
    s.grille_on(L, [dict(pts=[(-0.62, 0.84), (0.62, 0.84), (0.62, 1.08), (-0.62, 1.08)], bars=4, barmat=TRIM, bar_h=0.026)])
    s.words("Grille", "TWICE AS HEAVY", L, "y", 1, (0, 1.18), 0.075, CHROME)
    s.lamps_on(L, [("Headlight", True, LAMPBACK, ("poly", [(0.66, 0.82), (1.02, 0.84), (1.02, 1.06), (0.70, 1.06)], 0.04), dict(deep=0.45, bulbs=[(0.79, 0.94, 0.065)])),
                   ("Headlight", True, AMBER, ("poly", [(0.92, 0.86), (1.02, 0.865), (1.02, 1.04), (0.925, 1.04)], 0.02), dict(rim=0, d=0.006, deep=0.45)),
                   ("BumperF", True, LAMPBACK, ("round", 0.76, 0.60, 0.05), dict(rim=0.02, bulbs=[(0.76, 0.60, 0.036)]))])
    s.add("BumperF", *plate("OOF 404", 0, L.end(0, 0.62, True) + 0.014, 0.62, True, w=0.42))
    s.arm_mirror((0.98, 2.90, 1.95), (1.30, 3.05, 1.98), 0.19, 0.36)
    s.wipers(L, [((-0.12, 1.38), (-0.75, 1.82)), ((0.66, 1.38), (0.08, 1.86))])
    # the spoiler over the cab
    s.add("Spoiler", finish(prism([(1.46, 2.36), (2.62, 2.36), (2.44, 2.50), (1.62, 3.00), (1.46, 3.02)], "x", -0.92, 0.92, s.paint), None, bevel=0.05, segments=2, smooth=True))
    s.blocks.append(((1.84, 0.9, 0.5), (0, 1.95, 2.58), s.paint))
    frame(s, -3.1, 2.0, 0.76)
    for sx in (1, -1):
        s.add("Arches", box((0.05, 1.9, 0.09), (sx * 1.1, 0.15, 0.58), HUB, bevel=0.0), box((0.05, 1.9, 0.09), (sx * 1.1, 0.15, 0.80), HUB, bevel=0.0))
        for y in (-0.7, 1.0):
            s.add("Arches", box((0.04, 0.06, 0.5), (sx * 1.08, y, 0.70), IRON, bevel=0.0))
    flaps(s, s.yr, 0.9, 0.5, 0)
    s.wheels(1.08 - 0.15, 0.25, rear=(1.16 - 0.24, 0.44))
    s.add("Exhaust", tube([(-0.8, 0.9, 0.5), (-0.8, -0.2, 0.5), (-1.12, -0.3, 0.48)], 0.045, IRON, n=8))
    zf = 0.98
    s.seats = [(-0.56, 2.38 - 0.42, 1.27), (0.56, 2.38 - 0.42, 1.27)]
    s.driver(-0.56, 2.28, zf, 1.27, 2.70, 1.30, (-0.95, 0.95), tilt=44.0, r=0.2)
    s.add("Interior", *seat(0.56, 2.28, 1.27, 0.5, 0.58), box((2.0, 1.5, 0.05), (0, 2.28, zf - 0.03), FLOOR, bevel=0.0), box((0.4, 0.8, 0.22), (0, 2.1, zf + 0.11), INNER, bevel=0.04, segments=1),
          box((1.9, 1.3, 0.02), (0, 2.25, 2.21), LINING, bevel=0.0), box((0.3, 0.3, 0.26), (0.56, 2.05, 1.1), INNER, bevel=0.0))
    # somebody's sofa (upside down) and what used to be a wardrobe
    card = mat("BigCard", "#B98A5A", 0.9)
    s.add("Junk", box((2.3, 4.3, 0.04), (0, -0.92, 1.0), WOODFLOOR, bevel=0.0), box((0.9, 0.8, 0.7), (-0.6, 0.6, 1.37), card, bevel=0.01, segments=1), box((0.7, 0.7, 0.6), (-0.65, 0.6, 2.03), card, bevel=0.01, segments=1, rot=(0, 0, 0.2)),
          box((0.6, 0.6, 0.5), (0.5, 0.7, 1.27), card, bevel=0.01, segments=1), box((1.7, 0.75, 0.3), (0.1, -1.5, 1.62), CLOTH, bevel=0.07, segments=2), box((1.7, 0.22, 0.75), (0.1, -1.2, 1.4), CLOTH, bevel=0.07, segments=2),
          box((0.2, 0.75, 0.5), (-0.7, -1.5, 1.35), CLOTH, bevel=0.06, segments=2), box((0.2, 0.75, 0.5), (0.9, -1.5, 1.35), CLOTH, bevel=0.06, segments=2))
    s.engine_at(2.4, 0.72, 0.6, 0.7, 0.34)


WOODFLOOR = mat("BigPlank", "#A87B4E", 0.85)
KINDS["truck_fire"] = dict(make=truck_fire, L=8.0, W=2.42, H=3.05, wr=0.53, yf=2.17, yr=-1.90, belt=1.45, paint=FIRE, cab=[2.36, 2.72, 7.6, 0.05], pipes=[(1.24, -0.7, 0.42)], notes=dict(siren=True))
KINDS["truck_garbage"] = dict(make=truck_garbage, L=7.5, W=2.44, H=3.05, wr=0.50, yf=2.62, yr=-1.55, belt=1.4, paint=GREEN, cab=[2.36, 3.02, 7.2, 0.05], pipes=[(1.02, 1.70, 2.95)])
KINDS["truck_box"] = dict(make=truck_box, L=6.5, W=2.44, H=3.10, wr=0.44, yf=2.20, yr=-1.75, belt=1.3, cab=[2.36, 3.1, 6.2, 0.05], pipes=[(-1.12, -0.3, 0.48)])


# ------------------------------------------------------------------ vans with a job

def high_van(s, y0, y1, top, wid, bot, inner=LINING, bands=None, step=0.16, high=0.95):
    L = Loft(y0, y1, wid=wid, bot=bot, top=top, mid=0.95, low=0.97, high=high, crown=0.05, r=0.11, nose=0.26, tail=0.08, nosev=0.12, tailv=0.06, bow=0.09, step=step, deck=4)
    e = s.skin(L, inner=inner, bands=bands)
    for y in (s.yf, s.yr):
        s.arches(e, y, deep=0.4)
    return e, L


def back_doors(s, e, x, z0, z1, win, words=None, colour=INK):
    """Two doors at the back that swing outwards."""
    L = e["L"]
    lo, hi = L.y0 - 0.6, L.y0 + 0.3
    for sx, name in ((1, "DoorB"), (-1, "DoorB2")):
        pts = rect(*sorted((0.0, sx * x)), z0, z1)
        o = both(e["thick"], prism(rounded(grow(pts, -2 * GAP), 0.03, 3), "y", lo, hi, BLACK))
        w = rect(*sorted((sx * 0.10, sx * (x - 0.12))), win[0], win[1])
        cut(o, prism(rounded(w, 0.05), "y", lo, hi, TRIM))
        pane = "PaneB" + ("" if sx > 0 else "2")
        s.add(pane, patch(L, 0.014, prism(rounded(grow(w, 0.014), 0.05), "y", lo, hi), GLASS, pane))
        s.child[pane] = name
        s.seen.append([L, w, "y", -1, GLASS])
        s.add(name, o, box((0.03, 0.03, 0.22), (sx * 0.05, L.y0 - 0.012, (z0 + win[0]) / 2 + 0.1), TRIM, bevel=0.01, segments=1))
        s.hinge[name] = Vector((sx * (x - 0.01), L.y0 + 0.03, (z0 + z1) / 2))
    hole = prism(rounded(rect(-x, x, z0, z1), 0.03, 3), "y", lo, hi, BLACK)
    cut(e["o"], hole)


def ambulance(s):
    def look(c, n):
        return RED if 0.98 < c.z < 1.20 and abs(n.z) < 0.5 and c.y < 2.62 else None
    top = [(-2.95, 2.50), (-2.7, 2.56), (0.75, 2.56), (1.10, 2.44), (1.98, 1.32), (2.42, 1.20), (2.95, 1.00)]
    e, L = high_van(s, -2.95, 2.95, top, [(-2.95, 1.02), (1.1, 1.03), (2.3, 0.98), (2.95, 0.86)], [(-2.95, 0.42), (-2.5, 0.36), (2.4, 0.36), (2.95, 0.42)], bands=([0.98, 1.20], look))
    s.window(e, "PaneF", [(-0.88, 1.40), (0.88, 1.40), (0.80, 2.26), (-0.80, 2.26)], "y", 1, r=0.09, span=(0.7, 3.4))
    front = [(0.52, 0.52), (1.44, 0.52), (1.62, 0.78), (1.76, 1.08), (1.76, 1.40), (1.24, 2.06), (0.52, 2.16)]
    for sx, sd in ((1, "R"), (-1, "L")):
        s.leaf(e, "DoorF" + sd, sx, front, [(0.60, 1.36), (1.64, 1.33), (1.16, 1.97), (0.60, 2.05)], True, card=(0.68, 1.12))
    s.leaf(e, "DoorRR", 1, rect(-0.86, 0.42, 0.52, 2.20), rect(-0.70, 0.26, 1.40, 2.02), True, card=(-0.70, 1.12))
    s.window(e, "PaneS0L", rect(-0.70, 0.26, 1.40, 2.02), "x", -1)
    back_doors(s, e, 0.86, 0.55, 2.28, (1.42, 2.08))
    s.words("DoorB", "WE'VE SEEN", L, "y", -1, (0.44, 1.30), 0.13, INK, off=0.012)
    s.words("DoorB2", "WORSE.", L, "y", -1, (-0.44, 1.30), 0.13, INK, off=0.012)
    s.bumper(e, True, 2.35, 0.68, 0.50)
    s.bumper(e, False, -2.72, 0.53, 0.0)
    s.grille_on(L, [dict(pts=[(-0.50, 0.76), (0.50, 0.76), (0.54, 0.94), (-0.54, 0.94)], bars=3, frame=0.01)])
    s.lamps_on(L, [("Headlight", True, LAMPBACK, ("poly", [(0.60, 0.74), (0.98, 0.78), (0.98, 0.98), (0.66, 0.96)], 0.04), dict(deep=0.5, bulbs=[(0.73, 0.86, 0.06), (0.86, 0.875, 0.045)])),
                   ("Headlight", True, AMBER, ("poly", [(0.90, 0.80), (0.98, 0.81), (0.98, 0.95), (0.90, 0.95)], 0.02), dict(rim=0, d=0.006, deep=0.5)),
                   ("TailLight", False, TAILDARK, ("poly", [(0.89, 0.84), (0.99, 0.84), (0.99, 1.42), (0.89, 1.42)], 0.03), dict(deep=0.2)),
                   ("TailLight", False, TAIL, ("poly", [(0.90, 1.20), (0.985, 1.20), (0.985, 1.40), (0.90, 1.40)], 0.02), dict(rim=0, d=0.006, deep=0.2)),
                   ("TailLight", False, AMBER, ("poly", [(0.90, 1.04), (0.985, 1.04), (0.985, 1.17), (0.90, 1.17)], 0.02), dict(rim=0, d=0.006, deep=0.2)),
                   ("TailLight", False, HEAD, ("poly", [(0.90, 0.87), (0.985, 0.87), (0.985, 1.00), (0.90, 1.00)], 0.02), dict(rim=0, d=0.006, deep=0.2)),
                   ("TailLight", False, SIREN_R, ("round", 0.80, 2.42, 0.055), dict(rim=0.015, deep=0.3))])
    # written the wrong way round, for people looking into their mirrors
    y = 2.22
    o = text("AMBULANCE", (0, 0, 0), 0.21, RED, rot=(0, 0, math.pi), extrude=0.002)
    o.data.transform(__import__("mathutils").Matrix.Scale(-1, 4, (1, 0, 0)))
    o.data.flip_normals()
    a, b = L.over(0, y - 0.1), L.over(0, y + 0.1)
    o.data.transform(__import__("mathutils").Matrix.Translation((0, y, (a + b) / 2 + 0.012)) @ __import__("mathutils").Matrix.Rotation(math.atan2(b - a, 0.2), 4, "X"))
    s.add("Body", o)
    for sx in (1, -1):
        s.words("Body", "AMBULANCE", L, "x", sx, (-1.85, 1.62), 0.26, RED)
        s.words("Body", "walk it off", L, "x", sx, (-1.85, 1.40), 0.11, INK)
        s.words("Body", "OOPSIE COUNTY", L, "x", sx, (-1.85, 1.09), 0.12, WHITE)
        # a cross, or two plasters
        for rot in (math.radians(45), math.radians(-45)):
            x = L.side(-1.85, 2.08, sx) + sx * 0.006
            s.add("Body", box((0.012, 0.46, 0.15), (x, -1.85, 2.08), RED, bevel=0.0, rot=(rot, 0, 0)), box((0.016, 0.13, 0.12), (x, -1.85, 2.08), WHITE, bevel=0.0, rot=(rot, 0, 0)))
    s.words("Body", "IF YOU CAN READ THIS, YOU'RE PROBABLY FINE", L, "y", -1, (0, 2.38), 0.075, INK)
    beacons(s, 0.86, 2.60, 1.6)
    for x in (-0.7, 0.7):
        s.add("Siren", box((0.2, 0.1, 0.09), (x, -2.72, 2.60), SIREN_B, bevel=0.03, segments=2))
    s.plates("OUCH 1", ((L, 0.60), (L, 0.47)))
    s.wheels(1.03 - 0.13, 0.22, colour=HUB)
    s.arm_mirror((0.99, 1.62, 1.44), (1.18, 1.68, 1.62), 0.18, 0.28, AMBUL, down=0.02)
    s.wipers(L, [((-0.10, 1.38), (-0.66, 1.80)), ((0.62, 1.38), (0.06, 1.84))])
    s.add("Exhaust", tube([(-0.7, -2.2, 0.32), (-0.7, -2.96, 0.32)], 0.035, IRON, n=8))
    s.panel("Body", L, rect(-0.80, 0.80, 2.30, 2.44), "y", 1, SIGN) if False else None
    zf = 0.62
    s.seats = [(-0.50, 0.86 - 0.3, 1.06), (0.50, 0.86 - 0.3, 1.06)]
    s.driver(-0.50, 0.90, zf, 1.06, 1.52, 1.20, (-0.90, 0.90), tilt=48.0, r=0.19)
    p = seat(0.50, 0.90, 1.06, 0.5, 0.6) + [box((1.94, 4.6, 0.05), (0, -0.7, zf - 0.03), FLOOR, bevel=0.0), box((1.9, 0.03, 1.3), (0, 0.02, zf + 0.62), INNER, bevel=0.0),
         box((1.8, 3.6, 0.02), (0, -1.1, 2.44), LINING, bevel=0.0), box((0.1, 2.6, 0.02), (0.4, -1.3, 2.425), SIGN, bevel=0.0),
         # the stretcher with somebody's teddy on it
         box((0.56, 1.85, 0.10), (-0.42, -1.55, 1.02), CLOTH, bevel=0.03, segments=2), box((0.60, 1.9, 0.05), (-0.42, -1.55, 0.95), HUB, bevel=0.01, segments=1),
         box((0.5, 0.35, 0.10), (-0.42, -0.86, 1.10), WHITE, bevel=0.04, segments=2), box((0.57, 1.0, 0.03), (-0.42, -1.95, 1.085), WHITE, bevel=0.01, segments=1),
         box((0.03, 1.9, 0.04), (-0.13, -1.55, 1.16), CHROME, bevel=0.01, segments=1),
         # cupboards full of plasters
         box((0.34, 1.7, 0.55), (0.80, -1.85, 0.92), LINING, bevel=0.01, segments=1), box((0.30, 1.7, 0.42), (0.80, -1.85, 2.02), LINING, bevel=0.01, segments=1)]
    for i in range(4):
        p += [box((0.012, 0.40, 0.36), (0.644, -2.48 + i * 0.42, 2.02), [CLOTH, POLE, CLOTH, RED][i], bevel=0.0), box((0.012, 0.40, 0.48), (0.624, -2.48 + i * 0.42, 0.92), WHITE, bevel=0.0),
              box((0.02, 0.1, 0.02), (0.615, -2.48 + i * 0.42, 1.10), CHROME, bevel=0.0)]
    for dx, dz in ((-0.66, 0.0), (-0.18, 0.0)):
        for y in (-0.8, -2.3):
            p.append(tube([(dx, y, zf + 0.02), (dx + 0.1, y - 0.3, 0.94)], 0.014, CHROME, n=6))
    p += [cyl(0.075, 0.6, (0.78, -0.72, 1.30), GREEN, verts=14, bevel=0.03), finish(spin([(0.0, -0.09), (0.09, 0.0), (0.0, 0.09)], mat("BigCard", "#B98A5A", 0.9), axis="z", at=(-0.42, -1.0, 1.24), steps=12))]
    s.add("Interior", *p)
    s.engine_at(2.25, 0.82, 0.6, 0.6, 0.3)


def ice_cream(s):
    def look(c, n):
        if c.z < 0.98 and abs(n.z) < 0.8:
            return CREAM
        if 0.98 < c.z < 1.03 and abs(n.z) < 0.8:
            return RED
        return None
    top = [(-2.5, 2.36), (-2.2, 2.42), (0.95, 2.42), (1.30, 2.28), (1.86, 1.34), (2.12, 1.22), (2.5, 1.04)]
    e, L = high_van(s, -2.5, 2.5, top, [(-2.5, 0.96), (1.0, 0.98), (2.0, 0.93), (2.5, 0.80)], [(-2.5, 0.40), (-2.0, 0.32), (2.0, 0.32), (2.5, 0.40)], bands=([0.98, 1.03], look))
    s.window(e, "PaneF", [(-0.84, 1.40), (0.84, 1.40), (0.78, 2.14), (-0.78, 2.14)], "y", 1, r=0.10, span=(0.8, 3.0))
    front = [(0.66, 0.50), (1.24, 0.50), (1.42, 0.72), (1.62, 1.00), (1.62, 1.42), (1.28, 2.0), (0.66, 2.06)]
    for sx, sd in ((1, "R"), (-1, "L")):
        s.leaf(e, "DoorF" + sd, sx, front, [(0.74, 1.34), (1.50, 1.32), (1.18, 1.90), (0.74, 1.95)], True, card=(0.80, 1.14))
    # the hatch that it's all about: no glass, a counter, a striped awning over it
    lo, hi = s.through(L, "x", 1)
    hatch = rect(-1.62, 0.36, 1.22, 2.02)
    cut(e["o"], prism(rounded(hatch, 0.05), "x", lo, hi, WHITE))
    s.seen.append([L, hatch, "x", 1, INNER])
    x = L.side(-0.6, 1.2, 1)
    s.add("Body", box((0.30, 2.0, 0.045), (x + 0.10, -0.63, 1.20), STEEL, bevel=0.012, segments=1))
    n = 9
    for i in range(n):
        y = -1.68 + (i + 0.5) * 2.1 / n
        m = RED if i % 2 == 0 else WHITE
        s.add("Awning", box((0.40, 2.1 / n, 0.018), (x + 0.17, y, 2.03), m, bevel=0.0, rot=(0, math.radians(28), 0)),
              finish(spin([(0.0, -0.01), (2.1 / n / 2, -0.01), (2.1 / n / 2, 0.01), (0.0, 0.01)], m, axis="x", at=(x + 0.345, y, 1.937), steps=14)))
    s.blocks.append(((0.40, 2.1, 0.02), (x + 0.17, -0.63, 2.03), RED, (0, math.radians(28), 0)))
    s.window(e, "PaneS0L", rect(-1.50, 0.20, 1.42, 1.98), "x", -1)
    s.window(e, "PaneB", rect(-0.62, 0.62, 1.50, 2.02), "y", -1)
    # what there is, and what it does to you
    y0 = -2.06
    s.panel("Body", L, rect(-2.36, -1.76, 1.16, 2.0), "x", 1, WHITE)
    for i, (m, m2) in enumerate(((RED, CREAM), (MINT, POLE), (POLE, RED))):
        z = 1.80 - i * 0.24
        xx = L.side(-2.2, z, 1) + 0.008
        s.add("Body", spin([(0.0, 0.0), (0.055, 0.0), (0.05, 0.006), (0.0, 0.006)], m, axis="x", at=(xx, -2.24, z + 0.03), steps=14),
              box((0.008, 0.05, 0.10), (xx, -2.24, z - 0.05), mat("Waffle", "#D9A45B", 0.8), bevel=0.0), text(["1 lick", "2 licks", "the works"][i], (xx, -1.96, z), 0.075, INK, rot=(R90, 0, R90), extrude=0.001))
    s.words("Body", "BRAIN FREEZE", L, "x", 1, (-0.62, 2.20), 0.21, RED)
    s.words("Body", "BRAIN FREEZE", L, "x", -1, (-0.62, 1.18), 0.27, RED)
    s.words("Body", "it only hurts for a minute", L, "x", -1, (-0.55, 0.80), 0.13, INK)
    s.words("Body", "MIND THE CHILDREN", L, "y", -1, (0, 1.28), 0.13, RED)
    s.words("Body", "they bite", L, "y", -1, (0, 1.13), 0.09, INK)
    s.words("Body", "ICE CREAM", L, "y", -1, (0, 2.17), 0.18, RED)
    s.bumper(e, True, 1.95, 0.62, 0.44)
    s.bumper(e, False, -2.25, 0.60, 0.44)
    s.grille_on(L, [dict(pts=[(-0.42, 0.74), (0.42, 0.74), (0.46, 0.96), (-0.46, 0.96)], bars=4, frame=0.012, bar_h=0.018)])
    s.lamps_on(L, [("Headlight", True, HEAD, ("round", 0.66, 0.86, 0.10), dict(rim=0.03, deep=0.5)), ("Headlight", True, AMBER, ("round", 0.66, 0.69, 0.045), dict(rim=0.012, deep=0.5)),
                   ("TailLight", False, TAIL, ("round", 0.80, 0.98, 0.07), dict(rim=0.02, deep=0.3)), ("TailLight", False, AMBER, ("round", 0.80, 0.81, 0.055), dict(rim=0.015, deep=0.3)),
                   ("TailLight", False, HEAD, ("round", 0.80, 0.68, 0.045), dict(rim=0.012, deep=0.3))])
    s.plates("SCOOP 1", ((L, 0.53), (L, 0.52)))
    s.wheels(0.98 - 0.12, 0.2, colour=CREAM, style="cap")
    s.arm_mirror((0.94, 1.52, 1.46), (1.10, 1.58, 1.60), 0.15, 0.22, MINT, down=0.02)
    s.wipers(L, [((-0.10, 1.38), (-0.60, 1.74)), ((0.58, 1.38), (0.08, 1.78))])
    s.add("Exhaust", tube([(-0.6, -2.0, 0.28), (-0.6, -2.52, 0.28)], 0.03, IRON, n=8))
    # the advert nobody can drive under a bridge with
    waffle, straw, vanilla, choc = mat("Waffle", "#D9A45B", 0.8), mat("Strawberry", "#F48BA0", 0.55), mat("Vanilla", "#FFF0C2", 0.55), mat("Chocolate", "#5B3524", 0.5)
    zt, yc = 2.44, 0.2
    cone = [(0.05, 0.0), (0.09, 0.02), (0.34, 0.80), (0.37, 0.80), (0.37, 0.90), (0.30, 0.90), (0.0, 0.88)]
    s.add("Cone", finish(spin(cone, waffle, axis="z", at=(0, yc, zt), steps=22, smooth=50)))
    for i in range(9):      # the waffle's grid
        for d in (1, -1):
            pts = []
            for j in range(6):
                t = j / 5
                a = 2 * math.pi * i / 9 + d * t * 1.0
                r = 0.10 + 0.245 * t
                pts.append((r * math.cos(a), yc + r * math.sin(a), zt + 0.05 + 0.74 * t))
            s.add("Cone", sweep(pts, 0.012, 0.014, mat("WaffleDark", "#B67F3C", 0.85), bev=0.0))
    def ball(x, y, z, r, m, lump=0.05):
        prof = [(0.0, -r * 0.7), (r * 0.72, -r * 0.62), (r * 1.08, -r * 0.46), (r * 1.11, -r * 0.36), (r * 1.05, -r * 0.22)]
        prof += [(r * math.cos(a), r * math.sin(a)) for a in (math.radians(-6 + 12 * i) for i in range(8))] + [(0.0, r)]
        return spin(prof, m, axis="z", at=(x, y, z), steps=26, smooth=100)
    s.add("Cone", ball(-0.16, yc, zt + 1.02, 0.27, straw), ball(0.17, yc + 0.04, zt + 1.03, 0.26, vanilla), ball(0.0, yc, zt + 1.33, 0.25, choc),
          finish(spin([(0.0, -0.07), (0.05, -0.05), (0.07, 0.0), (0.05, 0.05), (0.0, 0.07)], RED, axis="z", at=(0.0, yc, zt + 1.63), steps=12, smooth=80)),
          tube([(0.0, yc, zt + 1.69), (0.04, yc, zt + 1.78), (0.1, yc, zt + 1.82)], 0.008, GREEN, n=5), box((0.09, 0.02, 0.4), (0.26, yc - 0.1, zt + 1.36), waffle, bevel=0.0, rot=(0.15, 0.4, 0)))
    s.add("Arches", box((0.5, 0.5, 0.05), (0, yc, zt), WHITE, bevel=0.015, segments=1))
    s.blocks.append(("obj", lambda: spin([(0.05, 0.0), (0.35, 0.82), (0.0, 0.88)], waffle, axis="z", at=(0, yc, zt), steps=10)))
    for (x, z, r, m) in ((-0.16, 1.02, 0.28, straw), (0.17, 1.03, 0.27, vanilla), (0.0, 1.33, 0.26, choc)):
        s.blocks.append(("obj", lambda x=x, z=z, r=r, m=m: spin([(0.0, -r * 0.7), (r, 0.0), (r * 0.7, r * 0.7), (0.0, r)], m, axis="z", at=(x, yc, zt + z), steps=10)))
    # the horn that plays the same eight notes all summer
    s.add("RoofBox", spin([(0.03, 0.0), (0.04, 0.12), (0.10, 0.24), (0.115, 0.25), (0.09, 0.235), (0.0, 0.1)], STEEL, axis="y", sx=1.0, at=(0.42, 0.72, 2.52), steps=16), box((0.05, 0.16, 0.1), (0.42, 0.74, 2.46), IRON, bevel=0.0))
    zf = 0.58
    s.seats = [(-0.48, 0.98 - 0.3, 1.02), (0.48, 0.98 - 0.3, 1.02)]
    s.driver(-0.48, 1.02, zf, 1.02, 1.50, 1.18, (-0.86, 0.86), tilt=48.0, r=0.19)
    s.add("Interior", *seat(0.48, 1.02, 1.02, 0.48, 0.58), box((1.84, 4.0, 0.05), (0, -0.5, zf - 0.03), FLOOR, bevel=0.0), box((1.7, 3.0, 0.02), (0, -0.9, 2.30), LINING, bevel=0.0),
          box((0.1, 2.2, 0.02), (0.0, -0.9, 2.285), SIGN, bevel=0.0),
          # freezer, machine, a shelf of cones, sprinkles
          box((0.5, 1.7, 0.62), (-0.66, -1.1, zf + 0.31), WHITE, bevel=0.03, segments=2), box((0.44, 0.8, 0.02), (-0.66, -0.68, zf + 0.635), MIRROR, bevel=0.0), box((0.44, 0.8, 0.02), (-0.66, -1.52, zf + 0.635), MIRROR, bevel=0.0),
          box((0.42, 0.42, 0.80), (0.30, -2.12, zf + 0.92), STEEL, bevel=0.03, segments=2), box((0.44, 0.44, 0.52), (0.30, -2.12, zf + 0.26), WHITE, bevel=0.0),
          cyl(0.022, 0.12, (0.20, -1.88, zf + 0.98), CHROME, verts=8), cyl(0.022, 0.12, (0.40, -1.88, zf + 0.98), CHROME, verts=8),
          box((0.22, 1.9, 0.02), (-0.82, -0.7, 1.36), WHITE, bevel=0.0))
    for i in range(7):
        s.add("Interior", finish(spin([(0.0, 0.0), (0.012, 0.0), (0.05, 0.2), (0.045, 0.2), (0.0, 0.05)], waffle, axis="z", at=(0.66, 0.16 - i * 0.12, 1.24), steps=9)))
        s.add("Interior", cyl(0.04, 0.13, (0.68, -0.86 - i * 0.1, 1.29), [straw, vanilla, choc, MINT, POLE, RED, WHITE][i], verts=10, bevel=0.01))
    s.engine_at(2.0, 0.76, 0.5, 0.5, 0.26)


KINDS["ambulance"] = dict(make=ambulance, L=5.9, W=2.08, H=2.56, wr=0.38, yf=1.98, yr=-1.72, belt=1.2, paint=AMBUL, cab=[2.0, 2.52, 4.6, 0.65], pipes=[(-0.7, -2.96, 0.32)], notes=dict(siren=True))
KINDS["ice_cream"] = dict(make=ice_cream, L=5.0, W=1.98, H=2.42, wr=0.34, yf=1.62, yr=-1.50, belt=1.15, paint=MINT, cab=[1.9, 2.40, 3.9, 0.5], pipes=[(-0.6, -2.52, 0.28)])


if __name__ == "__main__":
    only = [n for n in os.environ.get("ONLY", "").split(",") if n]
    for kind in only or KINDS:
        t = time.time()
        c = (Big if "make" in KINDS[kind] else Car)(kind, KINDS[kind])
        c.build()
        save(kind, c.far(), c.notes())
        print("CAR %s took %.1f s" % (kind, time.time() - t))
