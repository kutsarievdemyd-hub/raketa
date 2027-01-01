"""The trains that run by themselves, one for every island (scripts/rail_traffic.gd): the snow line's red railcar
with antlers, the volcano's bullet train (it's slow) and the wooden carriages Old Pivoter pulls to the Cove.
The palm line has the railcar from make_wagons.py.
    cd pivot-game/tools; [ONLY=rail_alpine] blender -b --python make_trains.py
Then ONLY=rail_alpine godot --headless --script ../tools/car_bake.gd. See rail_kit.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rail_kit import *  # noqa: E402,F401,F403
from make_wagons import CARPET2, GREENP, LINO, STAINLESS2, handbrake, underframe  # noqa: E402,F401

SEATR = mat("RailSeatR", "#8E2F2A", 0.8)
SEATR2 = mat("RailSeatR2", "#E8DCC0", 0.8)
SEATG = mat("RailSeatG", "#3A4F6B", 0.8)
SEATG2 = mat("RailSeatG2", "#F0F2F4", 0.8)
WOODL = mat("RailWoodL", "#C08A52", 0.6)
VISOR = mat("RailVisor", "#14171C", 0.07, 0.3)
ANTLER = mat("RailAntler", "#8A6844", 0.8)
SILVER = mat("RailSilver", "#D9DEE3", 0.3, 0.6)
GOLDL = mat("RailGoldLeaf", "#E3B64B", 0.3, 0.7)

F, T, W = 1.18, 3.30, 1.42                      # the floor, the eaves, half a car's width


def slides(s, sx, y, k, leaf, tag):
    """A door of two leaves that slide."""
    for q in (1, -1):
        nm = "Slide%d%s%s" % (k, tag, "A" if q > 0 else "B")
        x0 = sx * (W - 0.10)
        if s.plain:
            s.add("Body", prism([(y + min(0, q) * 0.62, F), (y + max(0, q) * 0.62, F), (y + max(0, q) * 0.62, 3.12), (y + min(0, q) * 0.62, 3.12)], "x", *sorted((sx * (W - 0.02), sx * (W + 0.02))), leaf))
            continue
        ya, yb = sorted((y + q * 0.004, y + q * 0.64))
        lo, hi = sorted((x0 - sx * 0.02, x0 + sx * 0.02))
        p = prism([(ya, F + 0.01), (yb, F + 0.01), (yb, 3.14), (ya, 3.14)], "x", lo, hi, leaf)
        win = [(ya + 0.10, 1.75), (yb - 0.12, 1.75), (yb - 0.12, 2.90), (ya + 0.10, 2.90)] if q > 0 else [(ya + 0.12, 1.75), (yb - 0.10, 1.75), (yb - 0.10, 2.90), (ya + 0.12, 2.90)]
        cut(p, prism(rounded(win, 0.06, 3), "x", lo - 0.2, hi + 0.2))
        repaint(p, CUT, TRIM)
        s.add(nm, p, box((0.05, 0.02, 1.9), (x0, y + q * 0.012, 2.15), HOSE, bevel=0.0))
        s.add("Pane" + nm, prism(rounded(win, 0.06, 3), "x", x0 - 0.004, x0 + 0.004, GLASS))
        s.child["Pane" + nm] = nm
        s.hinge[nm] = Vector((x0, y, F))
        s.notes["moving"] += [nm, "Pane" + nm]
    s.small("Body", box((0.16, 1.30, 0.04), (sx * 1.40, y, F - 0.03), YELLOW, bevel=0.0))


def flank(s, sx, y0, y1, doors, wins, skin, paint, words_=(), leaf=PAINT, frame=GALV, sill=2.05, head=2.86, r=0.09):
    """One side of a car from y0 to y1. paint: (planes, what colour where)."""
    lo, hi = (W - 0.07, W) if sx > 0 else (-W, -W + 0.07)
    tag = "R" if sx > 0 else "L"
    w = [([(a, sill), (b, sill), (b, head), (a, head)], "PaneW%d%s" % (i, tag)) for i, (a, b) in enumerate(wins)]
    dr = [([(y - 0.62, F), (y + 0.62, F), (y + 0.62, 3.12), (y - 0.62, 3.12)], None) for y in doors]
    o = wall(s, "x", lo, hi, [(y0, 0.92), (y1, 0.92), (y1, T), (y0, T)], skin, w + (dr if not s.plain else []), frame, CREAM_, -sx, r=r, seal=0.03, proud=0.010)
    if paint:
        stripe(o, paint[0], lambda c, n: paint[1](c) if n.x * sx > 0.5 else None)
    for k, y in enumerate(doors):
        slides(s, sx, y, k, leaf, tag)
    for txt, y, z, size, m in words_:
        flat_words(s, txt, (sx * (W + (0.06 if s.plain else 0.004)), y, z), size, m, "x" if sx > 0 else "-x", far=size > 0.2)


ROOF = [(-W, T), (-W + 0.10, 3.44), (-W + 0.30, 3.60), (-W + 0.62, 3.70), (0.0, 3.76), (W - 0.62, 3.70), (W - 0.30, 3.60), (W - 0.10, 3.44), (W, T)]


def inside(s, y0, y1, doors, rows, seat, seat2, floor, poles=YELLOW, strap=True):
    """A floor, seats in pairs, racks, lamps, poles. rows: [(y, which way it looks)]"""
    mid, half = (y0 + y1) / 2, (y1 - y0) / 2
    if not s.plain:
        lin = lambda *o: s.add("Lining", *o)
        lin(box((2.68, half * 2, 0.03), (0, mid, F + 0.005), floor, bevel=0.0), box((0.60, half * 2 - 0.4, 0.006), (0, mid, F + 0.023), DECKM, bevel=0.0))
        for y in doors:
            lin(box((2.60, 1.30, 0.006), (0, y, F + 0.024), YELLOW, bevel=0.0), box((2.40, 1.10, 0.008), (0, y, F + 0.025), DECKM, bevel=0.0))
            for sx in (1, -1):
                # (the handle that stops it all)
                lin(box((0.02, 0.15, 0.24), (sx * 1.338, y + 0.76, F + 1.30), YELLOW, bevel=0.0), box((0.05, 0.10, 0.035), (sx * 1.30, y + 0.76, F + 1.34), REDM, bevel=0.01, segments=1), box((0.05, 0.03, 0.10), (sx * 1.315, y + 0.76, F + 1.28), REDM, bevel=0.0))
            if poles is not None:
                for x in (-0.42, 0.42):
                    for d in (-0.85, 0.85):
                        lin(tube([(x, y + d, F), (x, y + d, 3.62)], 0.017, poles, n=8))
        for x in (-0.88, 0.88):
            sx = 1 if x > 0 else -1
            for y, way in rows:
                lin(box((0.94, 0.44, 0.13), (x, y, F + 0.42), seat, bevel=0.05, segments=2), box((0.94, 0.12, 0.62), (x, y - way * 0.25, F + 0.76), seat, bevel=0.05, segments=2, rot=(way * 0.12, 0, 0)))
                lin(box((0.42, 0.10, 0.18), (x - 0.24, y - way * 0.27, F + 1.10), seat2, bevel=0.035, segments=2), box((0.42, 0.10, 0.18), (x + 0.24, y - way * 0.27, F + 1.10), seat2, bevel=0.035, segments=2))
                lin(box((0.84, 0.06, 0.34), (x, y, F + 0.18), GALV, bevel=0.0), tube(curve([(x - sx * 0.50, y - way * 0.24, F + 0.20), (x - sx * 0.50, y - way * 0.24, F + 1.14), (x - sx * 0.50, y - way * 0.10, F + 1.16)], 3), 0.014, BRASS, n=6))
                for q in (-0.24, 0.24):
                    s.seat(x + q, y - way * 0.06, F + 0.50)
                    s.notes.setdefault("ways", []).append(way)
        ys = [q[0] for q in rows]
        a, b = min(ys) - 0.4, max(ys) + 0.4
        for x in (-0.88, 0.88):
            lin(tube([(x * 1.18, a, 3.06), (x * 1.18, b, 3.06)], 0.012, BRASS, n=6), tube([(x * 1.34, a, 3.06), (x * 1.34, b, 3.06)], 0.012, BRASS, n=6))
            n = int((b - a) / 0.5)
            for i in range(n):
                y = a + (b - a) * (i + 0.5) / n
                lin(tube([(x * 1.18, y, 3.06), (x * 1.50, y, 3.10)], 0.006, BRASS, n=4))
            lin(box((0.34, 0.52, 0.24), (x * 1.28, lerp(a, b, 0.7), 3.20), BLANKET2 if x > 0 else BLANKET, bevel=0.03, segments=1), box((0.30, 0.40, 0.20), (x * 1.28, lerp(a, b, 0.3), 3.18), GREENP, bevel=0.03, segments=1))
        n = max(2, int(half / 1.1))
        for i in range(n):
            lin(box((0.26, 1.3, 0.03), (0, y0 + (i + 0.5) * 2 * half / n, 3.665), WARM, bevel=0.0))
        if strap:
            for x in (-0.42, 0.42):
                lin(tube([(x, y0 + 0.3, 3.30), (x, y1 - 0.3, 3.30)], 0.013, GALV, n=6))
    for x in (-0.88, 0.88):
        for y, _ in rows:
            s.box((x, y, F + 0.24), (0.94, 0.50, 0.48))


def solid_car(s, y0, y1, doors):
    """What you bump into: the floor, the sides (open at the doors), the roof."""
    s.box((0, (y0 + y1) / 2, F - 0.24), (2.8, y1 - y0 + 1.6, 0.50))
    cuts = [y0] + [v for y in sorted(doors) for v in (y - 0.62, y + 0.62)] + [y1]
    for sx in (1, -1):
        for a, b in zip(cuts[::2], cuts[1::2]):
            s.box((sx * 1.385, (a + b) / 2, 2.22), (0.10, b - a, 2.1))
        for y in doors:
            s.box((sx * 1.385, y, 3.22), (0.10, 1.24, 0.18))
    s.box((0, (y0 + y1) / 2, 3.72), (2.7, y1 - y0 + 1.0, 0.16))
    s.notes["doors"] = [[1 if t == "R" else -1, -y] for t in "RL" for y in doors]


def gangway(s, y, sg, m):
    """A flat end with a way through to the next car."""
    if s.plain:
        s.add("Body", prism([(-W, 0.92), (W, 0.92), (W, T), (W - 0.42, 3.70), (-W + 0.42, 3.70), (-W, T)], "y", *sorted((y, y + sg * 0.05)), m), box((1.2, 0.5, 2.2), (0, y + sg * 0.25, F + 1.1), HOSE, bevel=0.0))
        return
    o = prism([(-W, 0.92), (W, 0.92), (W, T), (W - 0.10, 3.44), (W - 0.30, 3.60), (W - 0.62, 3.70), (-W + 0.62, 3.70), (-W + 0.30, 3.60), (-W + 0.10, 3.44), (-W, T)], "y", *sorted((y - sg * 0.02, y + sg * 0.05)), m)
    cut(o, prism([(-0.45, F), (0.45, F), (0.45, F + 2.05), (-0.45, F + 2.05)], "y", y - 1, y + 1))
    repaint(o, CUT, TRIM)
    pick_side(o, "y", -sg, CREAM_)
    s.add("Body", o)
    for i in range(5):
        g = 0.05 if i % 2 else 0.0
        k = prism([(-0.62 + g, F - 0.10 + g), (0.62 - g, F - 0.10 + g), (0.62 - g, F + 2.18 - g), (-0.62 + g, F + 2.18 - g)], "y", *sorted((y + sg * (0.05 + i * 0.07), y + sg * (0.12 + i * 0.07))), HOSE)
        cut(k, prism([(-0.47, F - 0.02), (0.47, F - 0.02), (0.47, F + 2.06), (-0.47, F + 2.06)], "y", y - 1, y + 1))
        repaint(k, CUT, HOSE)
        s.add("Body", k)
    s.add("Body", box((0.92, 0.5, 0.04), (0, y + sg * 0.22, F - 0.02), DECKM, bevel=0.0))
    for sx in (1, -1):
        bar(s, "Body", curve([(sx * 1.2, y + sg * 0.05, 1.2), (sx * 1.2, y + sg * 0.11, 1.25), (sx * 1.2, y + sg * 0.11, 2.6), (sx * 1.2, y + sg * 0.05, 2.65)], 3), 0.014, GALV)


# ------------------------------------------------------------------ the snow line

def cab(s, sg, skin, stripes, board, desk=True):
    """A rounded end with two windows and a face. stripes: [(z0, z1, colour), ...]"""
    add = lambda *o: s.add("Body", *o)

    def ringat(y, d, t):
        return [Vector((x, sg * y, z)) for x, z in rounded([(-W + d, 0.92), (W - d, 0.92), (W - d, T - t), (W - d - 0.42, 3.72 - t), (-W + d + 0.42, 3.72 - t), (-W + d, T - t)], 0.22, 1 if s.plain else 4)]
    rows = [ringat(6.70, 0.0, 0.0), ringat(7.25, 0.03, 0.02), ringat(7.62, 0.12, 0.10), ringat(7.86, 0.30, 0.24), ringat(7.97, 0.52, 0.42)]
    e = hull(rows, skin, "End", 50)
    marks = [((0, 0, z), (0, 0, 1)) for z in sorted({q for a, b, _ in stripes for q in (a, b)})]

    def paint(c, n):
        if n.z > 0.9 or abs(c.y) < 6.72 or not (n.x * c.x > 0 or n.y * sg > 0):
            return None
        for a, b, m in stripes:
            if a < c.z < b:
                return m
        return None
    if s.plain:
        stripe(e, marks + [((0, 0, 2.05), (0, 0, 1)), ((0, 0, 2.95), (0, 0, 1))], lambda c, n: GLASS if 2.05 < c.z < 2.95 and n.z < 0.5 and abs(c.y) > 7.0 else paint(c, n))
        add(e)
        return
    inr = hull([[Vector((v.x * 0.955, v.y - sg * (0.12 if i else 0.2), 0.97 + (v.z - 0.92) * 0.965)) for v in r] for i, r in enumerate(rows)], CREAM_, "In", 50)
    cut(e, inr)
    repaint(e, CUT, CREAM_)
    wn = [([(-1.22, 1.90), (-0.03, 1.90), (-0.03, 3.04), (-1.04, 3.04)], 0), ([(0.03, 1.90), (1.22, 1.90), (1.04, 3.04), (0.03, 3.04)], 1)]
    lo, hi = sorted((sg * 7.3, sg * 8.6))
    panes = []
    for p, k in wn:
        c = prism(rounded(p, 0.09, 3), "y", lo, hi)
        g = copy(e)
        boolean(g, c, "INTERSECT")
        kill(c)
        for i in range(len(g.data.materials)):
            g.data.materials[i] = GLASS
        bm = bmesh.new()
        bm.from_mesh(g.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y * sg < 0.05 or f.calc_center_median().y * sg < 7.45], context="FACES")
        bm.to_mesh(g.data)
        bm.free()
        moved(g, (0, -sg * 0.03, 0))
        panes.append((g, "PaneN%d%d" % (sg + 1, k)))
    for p, k in wn:
        cut(e, prism(rounded(p, 0.09, 3), "y", lo, hi))
    repaint(e, CUT, TRIM)
    for sx in (1, -1):
        q = [(sg * 6.86, 2.10), (sg * 7.38, 2.10), (sg * 7.30, 2.86), (sg * 6.86, 2.86)]
        cut(e, prism(rounded(q, 0.08, 3), "x", *((0.6, 2.2) if sx > 0 else (-2.2, -0.6))))
        repaint(e, CUT, TRIM)
        s.add("PaneO%d%d" % (sg + 1, sx + 1), prism(rounded(q, 0.08, 3), "x", *sorted((sx * (W - 0.045), sx * (W - 0.038))), GLASS))
    stripe(e, marks, paint)
    add(e)
    for g, nm in panes:
        s.add(nm, g)
    for sx in (1, -1):
        part = "TailLamp" if sg < 0 else "Headlamp"
        s.add(part, cyl(0.17, 0.30, (sx * 0.74, sg * 7.86, 1.47), GALV, rot=(R90, 0, 0), verts=18, bevel=0.02))
        lens(s, part, sx * 0.74, sg * 8.02, 1.47, 0.13, sg, HEAD)
        s.add("Body", spin([(0.055, -0.05), (0.055, 0.03), (0.0, 0.045)], TAIL, axis="y", at=(sx * 0.74, sg * 7.965, 1.83), steps=12, sx=sg, smooth=50))
        add(tube([(sx * 0.62, sg * 7.93, 2.02), (sx * 0.42, sg * 7.985, 2.62)], 0.008, HAZARD, n=5), box((0.018, 0.012, 0.46), (sx * 0.42, sg * 7.98, 2.42), HAZARD, bevel=0.0, rot=(0, 0.25 * sx, 0)))
    add(box((0.98, 0.05, 0.24), (0, sg * 7.80, 3.18), HAZARD, bevel=0.0))
    flat_words(s, board, (0, sg * 7.83, 3.18), 0.105, WARM, "y" if sg > 0 else "-y")
    if desk:
        lin = lambda *o: s.add("Lining", *o)
        y = sg * 6.55
        lin(prism([(-1.30, F), (-0.42, F), (-0.42, 3.2), (0.42, 3.2), (0.42, F), (1.30, F), (1.30, 3.5), (0.8, 3.64), (-0.8, 3.64), (-1.30, 3.5)], "y", y - 0.03, y + 0.03, CREAM_))
        lin(box((1.9, 0.42, 0.10), (0, sg * 7.36, F + 0.74), TRIM, bevel=0.02, segments=1), box((1.8, 0.36, 0.70), (0, sg * 7.40, F + 0.36), GREENP, bevel=0.0))
        for i in range(4):
            lin(spin([(0.07, 0.0), (0.07, 0.014), (0.0, 0.010)], PAPER, axis="z", at=(-0.72 + i * 0.18, sg * 7.36, F + 0.79), steps=14), box((0.007, 0.05, 0.004), (-0.72 + i * 0.18, sg * 7.36 + 0.02, F + 0.806), REDM, bevel=0.0, rot=(0, 0, i * 0.7)))
        lin(cyl(0.02, 0.16, (0.10, sg * 7.30, F + 0.86), GALV, verts=8), sphere(0.035, (0.10, sg * 7.30, F + 0.95), REDM, segs=10, rings=6))
        lin(box((0.44, 0.40, 0.09), (-0.48, sg * 6.98, F + 0.52), SEATR, bevel=0.035, segments=2), box((0.44, 0.09, 0.50), (-0.48, sg * 6.78, F + 0.80), SEATR, bevel=0.035, segments=2), cyl(0.05, 0.46, (-0.48, sg * 6.98, F + 0.24), IRON, verts=10))
        s.notes.setdefault("drivers", []).append([-0.48, F + 0.57, -sg * 7.04])


def alpine(s):
    """The snow line's: red, with a plough at its front end, skis on its roof and antlers on its nose."""
    tone(PAINT, "#C2242B", 0.32, 0.1)
    tone(PAINT2, "#F5F1E6", 0.4, 0.05)
    add = lambda *o: s.add("Body", *o)
    underframe(s, 7.7, 5.2, 0.45, 1.0, 1.36, F)
    for y in (1.9, -1.6):
        for sx in (1, -1):
            s.add("Body", box((0.5, 2.6, 0.46), (sx * 1.0, y, 0.72), GRIME, bevel=0.0 if s.plain else 0.03, segments=1))
    doors = (2.95, -2.95)
    wins = [(-6.45, -3.85), (-2.05, -0.10), (0.10, 2.05), (3.85, 6.45)]
    marks = [((0, 0, z), (0, 0, 1)) for z in (1.42, 1.52, 3.05, 3.15)]
    for sx in (1, -1):
        flank(s, sx, -6.7, 6.7, doors, wins, PAINT, (marks, lambda c: PAINT2 if 1.42 < c.z < 1.52 or 3.05 < c.z < 3.15 else None),
              [("THE SLIPPERY SLOPE", 0.0, 1.72, 0.26, PAINT2), ("RAILWAY", 5.2, 1.72, 0.16, PAINT2), ("RAILWAY", -5.2, 1.72, 0.16, PAINT2), ("EST. AVALANCHE", 0.0, 1.24, 0.12, PAINT2)], leaf=PAINT2, frame=TRIM, sill=1.92, head=2.98, r=0.12)
    for sg in (1, -1):
        cab(s, sg, PAINT, [(1.42, 1.52, PAINT2), (3.05, 3.15, PAINT2)], "MOSTLY UPHILL" if sg > 0 else "WHEEEEEEE")
    # the plough at its nose, a cow... no, a snow catcher at its tail
    for sg in (1, -1):
        v = [(-1.45, 7.55, 0.30), (0.0, 8.75 if sg > 0 else 8.25, 0.24), (1.45, 7.55, 0.30), (-1.40, 7.60, 1.18), (0.0, 8.42 if sg > 0 else 8.05, 1.12), (1.40, 7.60, 1.18), (-1.2, 7.5, 0.30), (1.2, 7.5, 0.30), (-1.2, 7.5, 1.18), (1.2, 7.5, 1.18)]
        p = solid([(x, y * sg, z) for x, y, z in v], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 5, 9, 8), (1, 0, 6, 7, 2), (0, 3, 8, 6), (2, 7, 9, 5), (6, 8, 9, 7)], YELLOW, "Plough", 20.0)
        add(p)
        if not s.plain:
            add(sweep([(-1.46, sg * 7.55, 0.27), (0.0, sg * (8.77 if sg > 0 else 8.27), 0.21), (1.46, sg * 7.55, 0.27)], 0.05, 0.10, HAZARD, bev=0.0))
    ar = ROOF
    roofing_(s, "Body", [(-6.71, ar), (6.71, ar)], SILVER, CREAM_, 0.05)
    if not s.plain:
        for i in range(12):
            y = -6.3 + i * 1.145
            add(hull([[Vector((x * 1.002, yy, z + h)) for x, z in ar] for yy, h in ((y - 0.03, 0.0), (y - 0.018, 0.022), (y + 0.018, 0.022), (y + 0.03, 0.0))], STAINLESS2, "Rib", 20, caps=False))
    # skis in a rack on the roof, a sledge, somebody's cheese
    for y in (-1.4, 1.4):
        s.small("Body", box((1.9, 0.08, 0.08), (0, y, 3.86), FRAMEM, bevel=0.0), box((0.08, 0.08, 0.16), (-0.85, y, 3.78), FRAMEM, bevel=0.0), box((0.08, 0.08, 0.16), (0.85, y, 3.78), FRAMEM, bevel=0.0))
    for i, m in enumerate((BLANKET, YELLOW, REDM, MINT, WHITEM, BLANKET2, COPPER)):
        x = -0.80 + i * 0.17
        s.small("Body", *[sweep([(x + d, -1.95 + 0.1 * (i % 3), 3.93), (x + d, 1.75 + 0.1 * (i % 3), 3.93), (x + d, 1.98 + 0.1 * (i % 3), 4.03)], 0.055, 0.02, m, bev=0.0) for d in (-0.035, 0.035)])
    if s.plain:
        add(box((1.3, 3.8, 0.10), (-0.25, 0.0, 3.94), BLANKET, bevel=0.0))
    s.small("Body", spin([(0.0, 0.0), (0.30, 0.0), (0.33, 0.06), (0.33, 0.16), (0.30, 0.22), (0.0, 0.22)], YELLOW, axis="z", at=(0.66, 0.4, 3.90), steps=20, smooth=40))
    # antlers, a red nose, two horns
    for sx in (1, -1):
        p = [(sx * 0.42, 7.05, 3.70), (sx * 0.62, 7.10, 3.98), (sx * 1.02, 7.05, 4.22), (sx * 1.20, 7.05, 4.62)]
        o = [tube(curve(p, 4), 0.055, ANTLER, n=7 if not s.plain else 4)]
        for a, b in (((sx * 0.66, 7.10, 4.02), (sx * 0.60, 7.22, 4.42)), ((sx * 0.98, 7.06, 4.21), (sx * 0.88, 7.16, 4.62)), ((sx * 1.10, 7.05, 4.38), (sx * 1.42, 7.1, 4.55))):
            o.append(tube([a, b], 0.038, ANTLER, n=6 if not s.plain else 4))
        s.add("Antler" + ("R" if sx > 0 else "L"), *o)
        s.notes["loose"]["Antler" + ("R" if sx > 0 else "L")] = [6.0, 5.0]
        s.small("Body", spin([(0.02, 0.0), (0.03, 0.2), (0.065, 0.34), (0.06, 0.34), (0.0, 0.2)], BRASS, axis="y", at=(sx * 0.18, 6.0, 3.84), steps=14, smooth=50))
    s.add("Body", sphere(0.17, (0, 8.02, 1.98), REDM, segs=16 if not s.plain else 8, rings=10 if not s.plain else 5))
    inside(s, -6.5, 6.5, doors, [(-6.0, 1), (-4.45, -1), (-1.65, 1), (-0.45, -1), (0.55, 1), (1.75, -1), (4.45, 1), (6.0, -1)], SEATR, SEATR2, LINO)
    if not s.plain:
        s.add("Lining", box((0.62, 0.02, 0.40), (0.86, 6.51, F + 1.35), PAPER, bevel=0.0))
        flat_words(s, "IN CASE OF AVALANCHE", (0.86, 6.498, F + 1.46), 0.045, REDM, "-y", "Lining")
        flat_words(s, "EAT THE CHEESE", (0.86, 6.498, F + 1.30), 0.06, HAZARD, "-y", "Lining")
    solid_car(s, -6.7, 6.7, doors)
    for sg in (1, -1):
        s.box((0, sg * 7.55, 1.6), (2.5, 0.8, 1.9))
        s.box((0, sg * 7.55, 3.3), (2.2, 0.7, 0.5))
        s.box((0, sg * 7.85, 2.5), (2.0, 0.12, 1.0))
    s.notes.update(l=16.0, w=2.9, wr=0.45, front=-5.2, rear=5.2, body=3.76, roof=4.1)


# ------------------------------------------------------------------ the volcano line

def bullet(s):
    """THE SLOWKANSEN. It looks like it does three hundred. It looks like that for ages."""
    tone(PAINT, "#F4F6F8", 0.22, 0.1)
    tone(PAINT2, "#E2562B", 0.3, 0.1)
    add = lambda *o: s.add("Body", *o)
    underframe(s, 6.6, 4.9, 0.45, 1.0, 1.30, F)
    y0, y1 = -7.7, 3.4
    doors = (-6.7,)
    wins = [(-5.55 + i * 0.98, -5.55 + i * 0.98 + 0.62) for i in range(9)]
    marks = [((0, 0, z), (0, 0, 1)) for z in (1.22, 1.78, 1.86, 1.92)]

    def where(c):
        return PAINT2 if 1.22 < c.z < 1.78 else BLACK if 1.86 < c.z < 1.92 else None
    for sx in (1, -1):
        flank(s, sx, y0, y1, doors, wins, PAINT, (marks, where), [("SLOWKANSEN", -1.6, 1.50, 0.36, PAINT), ("TOP SPEED: EVENTUALLY", -1.6, 1.07, 0.14, PAINT2)], leaf=PAINT, frame=TRIM, sill=2.08, head=2.72, r=0.13)
        # skirts, right down to the rails
        s.add("Body", prism([(y0, 0.42), (3.5, 0.42), (3.5, 0.95), (y0, 0.95)], "x", *sorted((sx * (W - 0.05), sx * (W - 0.01))), PAINT))
        s.small("Body", *[box((0.02, 0.9, 0.03), (sx * W, -6.6 + i * 1.5, 0.60), GRIME, bevel=0.0) for i in range(6)])

    # the nose: nine rings, lower and lower
    def ringat(y, d, t, low):
        top = 3.72 - t
        eave = min(T - t * 0.9, top - 0.16)
        return [Vector((x, y, z)) for x, z in rounded([(-W + d, low), (W - d, low), (W - d, max(eave, low + 0.3)), (max(0.12, W - d - 0.42), top), (-max(0.12, W - d - 0.42), top), (-W + d, max(eave, low + 0.3))], 0.16, 1 if s.plain else 4)]
    rows = [ringat(y, d, t, low) for y, d, t, low in ((3.38, 0.0, 0.0, 0.42), (4.4, 0.0, 0.06, 0.42), (5.4, 0.03, 0.30, 0.42), (6.4, 0.08, 0.76, 0.42), (7.4, 0.17, 1.26, 0.42), (8.4, 0.31, 1.66, 0.44), (9.3, 0.50, 1.98, 0.48), (10.0, 0.75, 2.24, 0.56), (10.4, 1.02, 2.50, 0.68))]
    e = hull(rows, PAINT, "Nose", 60)
    # a windscreen like an aeroplane's, from over the driver's head nearly down to the nose, and a window each side
    front = [(-1.16, 5.45), (1.16, 5.45), (1.00, 7.55), (-1.00, 7.55)]
    flanks = [(4.15, 2.12), (6.25, 2.12), (6.10, 2.46), (4.35, 2.90)]
    panes = []
    if not s.plain:
        inr = []
        for y, d, t, low in ((3.20, 0.0, 0.0, F), (4.4, 0.0, 0.06, F), (5.4, 0.03, 0.30, F), (6.4, 0.08, 0.76, F), (7.4, 0.17, 1.26, F), (8.0, 0.25, 1.50, F)):
            r = ringat(y, d + 0.06, t + 0.08, low)
            inr.append([Vector((v.x, y, v.z)) for v in r])
        cut(e, hull(inr, CREAM_, "In", 50))
        repaint(e, CUT, CREAM_)
        c = prism(rounded(front, 0.16, 4), "z", 2.0, 4.2)
        g = copy(e)
        boolean(g, c, "INTERSECT")
        kill(c)
        for i in range(len(g.data.materials)):
            g.data.materials[i] = GLASS
        bm = bmesh.new()
        bm.from_mesh(g.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < 0.05], context="FACES")
        bm.to_mesh(g.data)
        bm.free()
        moved(g, (0, 0, -0.03))
        panes.append((g, "PaneN20"))
        cut(e, prism(rounded(front, 0.16, 4), "z", 2.0, 4.2))
        repaint(e, CUT, TRIM)
        for sx in (1, -1):
            cut(e, prism(rounded(flanks, 0.08, 3), "x", *((0.9, 2.2) if sx > 0 else (-2.2, -0.9))))
            repaint(e, CUT, TRIM)
            s.add("PaneO2%d" % (sx + 1), prism(rounded(flanks, 0.08, 3), "x", *sorted((sx * (W - 0.085), sx * (W - 0.078))), GLASS))
    planes = marks + [((0, v, 0), (0, 1, 0)) for v in (5.30, 7.72, 4.02, 6.40)] + [((v, 0, 0), (1, 0, 0)) for v in (1.12, -1.12)] + [((0, 0, v), (0, 0, 1)) for v in (2.04, 2.28, 2.96)]

    def skin(c, n):
        if c.y < 3.5 or c.z < 1.1 and abs(c.x) < 1.2:
            return None
        if n.z > 0.18 and 5.30 < c.y < 7.72 and c.z > 2.28:
            return VISOR
        if n.x * c.x > 0 and abs(n.x) > 0.5 and 2.04 < c.z < 2.96 and 4.02 < c.y < 6.40:
            return VISOR
        return where(c) if n.x * c.x > 0 and abs(n.x) > 0.25 or c.y > 9.2 and n.z < 0.6 else None
    stripe(e, planes, skin)
    add(e)
    for g, nm in panes:
        s.add(nm, g)
    if not s.plain:
        lin = lambda *o: s.add("Lining", *o)
        lin(box((2.5, 4.6, 0.02), (0, 5.6, F + 0.01), CARPET2, bevel=0.0))
        # the desk: a big one, for a train that has two speeds
        lin(box((2.1, 0.62, 0.08), (0, 6.98, F + 0.76), TRIM, bevel=0.02, segments=1), box((2.0, 0.50, 0.72), (0, 7.02, F + 0.37), SILVER, bevel=0.0), box((1.1, 0.06, 0.30), (0, 7.22, F + 0.90), HAZARD, bevel=0.01, segments=1, rot=(-0.5, 0, 0)))
        for i, r in enumerate((0.07, 0.12, 0.07)):
            lin(spin([(r, 0.0), (r, 0.012), (0.0, 0.012)], PAPER, axis="z", at=(-0.24 + i * 0.24, 6.86, F + 0.80), steps=18), box((0.010, r * 0.8, 0.004), (-0.24 + i * 0.24, 6.86 + r * 0.3, F + 0.816), REDM, bevel=0.0))
        # a red button the size of a plate, and a teapot in a holder of its own
        lin(spin([(0.15, 0.0), (0.15, 0.03), (0.11, 0.03), (0.11, 0.07), (0.0, 0.085)], REDM, axis="z", at=(0.55, 6.86, F + 0.80), steps=20, smooth=40))
        flat_words(s, "FASTER (A BIT)", (0.55, 6.765, F + 0.60), 0.08, HAZARD, "-y", "Lining")
        lin(sphere(0.10, (-0.62, 6.88, F + 0.90), WHITEM, segs=14, rings=9), cyl(0.03, 0.03, (-0.62, 6.88, F + 1.01), REDM, verts=10), tube([(-0.54, 6.88, F + 0.89), (-0.46, 6.88, F + 0.95), (-0.43, 6.88, F + 0.99)], 0.018, WHITEM, n=6), tube(curve([(-0.71, 6.88, F + 0.95), (-0.79, 6.88, F + 0.93), (-0.78, 6.88, F + 0.84), (-0.71, 6.88, F + 0.84)], 3), 0.012, WHITEM, n=5))
        # up on a step, to see over the nose
        lin(box((1.0, 0.9, 0.34), (0, 5.55, F + 0.17), SILVER, bevel=0.02, segments=1), cyl(0.06, 0.55, (0, 5.60, F + 0.60), IRON, verts=10), box((0.52, 0.46, 0.10), (0, 5.62, F + 0.91), SEATG, bevel=0.04, segments=2), box((0.52, 0.10, 0.60), (0, 5.36, F + 1.22), SEATG, bevel=0.04, segments=2), box((0.30, 0.09, 0.18), (0, 5.35, F + 1.60), SEATG2, bevel=0.035, segments=2))
    # its eyes and what it says on it
    for sx in (1, -1):
        s.add("Headlamp", *([box((0.34, 0.5, 0.12), (sx * 0.62, 8.55, 1.98), HEAD, bevel=0.0)] if s.plain else [spin([(0.17, 0.0), (0.12, 0.05), (0.0, 0.07)], HEAD, axis="z", at=(sx * 0.60, 8.45, 2.02), steps=18, smooth=60), spin([(0.21, -0.03), (0.21, 0.02), (0.17, 0.03), (0.17, -0.03)], CHROME, axis="z", at=(sx * 0.60, 8.45, 2.01), steps=18, smooth=30)]))
        s.small("Body", box((0.05, 0.02, 0.04), (sx * 0.4, 10.25, 1.1), FRAMEM, bevel=0.0))
    if not s.plain:
        # a smile, painted on by somebody at the depot
        add(tube([(0.62 * math.sin(a), 10.07 + 0.36 * math.cos(a) * 0.95, 0.92 + 0.10 * math.sin(a) ** 2) for a in [(-1.0 + i * 0.2) for i in range(11)]], 0.022, HAZARD, n=6))
    ar = ROOF
    roofing_(s, "Body", [(y0, ar), (3.40, ar)], PAINT, CREAM_, 0.05)
    add(box((1.7, 3.0, 0.20), (0, -1.0, 3.80), SILVER, bevel=0.0 if s.plain else 0.07, segments=2), box((1.7, 2.0, 0.20), (0, -5.2, 3.80), SILVER, bevel=0.0 if s.plain else 0.07, segments=2))
    s.small("Body", *[box((1.4, 0.05, 0.02), (0, -2.2 + i * 0.3, 3.905), GRIME, bevel=0.0) for i in range(9)])
    # a spoiler: it came with the sticker set
    add(box((2.2, 0.42, 0.06), (0, -7.2, 4.28), PAINT2, bevel=0.0 if s.plain else 0.02, segments=1), *[box((0.06, 0.34, 0.56), (sx * 0.8, -7.2, 4.0), PAINT2, bevel=0.0) for sx in (1, -1)])
    gangway(s, y0, -1, PAINT)
    inside(s, -7.6, 3.36, doors, [(-5.2 + i * 1.0, 1) for i in range(9)], SEATG, SEATG2, CARPET2, poles=None, strap=False)
    if not s.plain:
        s.add("Lining", prism([(-1.36, F), (-0.45, F), (-0.45, 2.80), (0.45, 2.80), (0.45, F), (1.36, F), (1.36, 3.4), (0.8, 3.66), (-0.8, 3.66), (-1.36, 3.4)], "y", 3.36, 3.40, CREAM_), box((1.5, 0.03, 0.44), (0, 3.345, 3.05), HAZARD, bevel=0.0))
        flat_words(s, "NOW: 41 KM/H", (0, 3.32, 3.12), 0.15, WARM, "-y", "Lining")
        flat_words(s, "HOLD ON TO YOUR TEA", (0, 3.32, 2.94), 0.085, WARM, "-y", "Lining")
    s.notes.setdefault("drivers", []).append([0.0, F + 0.97, -5.62])
    solid_car(s, y0, 3.4, doors)
    for sx in (1, -1):
        s.box((sx * 0.90, 3.38, 2.25), (0.90, 0.08, 2.1))
        s.box((sx * 1.36, 4.5, 2.22), (0.10, 2.2, 2.1))
        s.box((sx * 1.30, 6.6, 1.85), (0.10, 2.0, 1.4))
    s.box((0, 5.5, 0.82), (2.8, 4.2, 0.72))
    s.box((0, 4.7, 3.72), (2.7, 1.6, 0.16))
    s.box((0, 5.95, 3.36), (2.5, 1.0, 0.14))
    s.box((0, 6.95, 2.88), (2.3, 1.1, 0.14))
    s.box((0, 6.45, 3.12), (2.3, 0.10, 0.44))
    s.box((0, 7.15, 1.60), (2.5, 0.9, 0.86))
    s.box((0, 5.55, F + 0.17), (1.0, 0.9, 0.34))
    for a, b, z in ((7.4, 9.4, 1.9), (9.4, 10.4, 1.4)):
        s.box((0, (a + b) / 2, (0.45 + z) / 2), (2.6 if a < 8 else 1.6, b - a, z - 0.45))
    s.box((0, y0, 3.2), (2.6, 0.1, 0.5))
    s.notes.update(l=18.2, w=2.9, wr=0.45, front=-4.9, rear=4.9, body=3.76, roof=4.1)


def bulletm(s):
    """The one in the middle: more seats, and a buffet that's closed."""
    tone(PAINT, "#F4F6F8", 0.22, 0.1)
    tone(PAINT2, "#E2562B", 0.3, 0.1)
    add = lambda *o: s.add("Body", *o)
    underframe(s, 7.3, 5.2, 0.45, 1.0, 1.30, F)
    doors = (6.5, -6.5)
    wins = [(-5.35 + i * 0.98, -5.35 + i * 0.98 + 0.62) for i in range(11)]
    marks = [((0, 0, z), (0, 0, 1)) for z in (1.22, 1.78, 1.86, 1.92)]
    for sx in (1, -1):
        flank(s, sx, -7.6, 7.6, doors, wins, PAINT, (marks, lambda c: PAINT2 if 1.22 < c.z < 1.78 else BLACK if 1.86 < c.z < 1.92 else None),
              [("QUIET CARRIAGE (IT ISN'T)", 0.0, 1.50, 0.28, PAINT), ("BUFFET: CLOSED SINCE LUNCH", 0.0, 1.07, 0.14, PAINT2)], leaf=PAINT, frame=TRIM, sill=2.08, head=2.72, r=0.13)
        s.add("Body", prism([(-7.6, 0.42), (7.6, 0.42), (7.6, 0.95), (-7.6, 0.95)], "x", *sorted((sx * (W - 0.05), sx * (W - 0.01))), PAINT))
    for sg in (1, -1):
        gangway(s, sg * 7.6, sg, PAINT)
        add(box((1.7, 3.0, 0.20), (0, sg * 3.6, 3.80), SILVER, bevel=0.0 if s.plain else 0.07, segments=2))
    roofing_(s, "Body", [(-7.61, ROOF), (7.61, ROOF)], PAINT, CREAM_, 0.05)
    # the thing that ought to be touching a wire
    s.small("Body", tube([(-0.6, 0.6, 3.82), (0.0, -0.5, 4.20), (-0.6, 0.6, 3.82)], 0.022, REDM, n=5), tube([(0.6, 0.6, 3.82), (0.0, -0.5, 4.20)], 0.022, REDM, n=5), tube([(0.0, -0.5, 4.20), (0, 0.5, 4.42)], 0.022, REDM, n=5), tube([(-0.8, 0.5, 4.44), (0.8, 0.5, 4.44)], 0.02, IRON, n=5), box((1.5, 1.6, 0.06), (0, 0.1, 3.79), FRAMEM, bevel=0.0))
    inside(s, -7.5, 7.5, doors, [(-5.0 + i * 1.0, 1) for i in range(5)] + [(1.0 + i * 1.0, -1) for i in range(5)], SEATG, SEATG2, CARPET2, poles=None, strap=False)
    solid_car(s, -7.6, 7.6, doors)
    s.notes.update(l=15.4, w=2.9, wr=0.45, front=-5.2, rear=5.2, body=3.76, roof=4.1)


# ------------------------------------------------------------------ the Cove's

def coach(s):
    """Wood and brass, a balcony at each end, a stove, and a rule about spitting."""
    tone(PAINT, "#7C2E2A", 0.4, 0.05)
    tone(PAINT2, "#F0E3C0", 0.45, 0.05)
    add = lambda *o: s.add("Body", *o)
    TEAK = [mat("RailTeak%d" % i, c, 0.5) for i, c in enumerate(("#8C5A32", "#96623A", "#825230", "#A06A40"))]
    L, B = 4.6, 5.7                             # the saloon, the balconies
    underframe(s, B - 0.1, 3.7, 0.45, 0.85, 1.34, F - 0.04)
    add(box((2.72, B * 2, 0.05), (0, 0, F - 0.03), FLOORS[1], bevel=0.0))
    n = 6
    p = 2 * L / n
    wins = [(-L + p * (i + 0.5) - 0.48, -L + p * (i + 0.5) + 0.48) for i in range(n)]
    for sx in (1, -1):
        lo, hi = (W - 0.10, W - 0.03) if sx > 0 else (-W + 0.03, -W + 0.10)
        tag = "R" if sx > 0 else "L"
        w = [([(a, 2.0), (b, 2.0), (b, 2.78), ((a + b) / 2, 2.95), (a, 2.78)], "PaneW%d%s" % (i, tag)) for i, (a, b) in enumerate(wins)]
        wall(s, "x", lo, hi, [(-L, F - 0.05), (L, F - 0.05), (L, T), (-L, T)], PAINT2 if s.plain else TEAK[0], w, GOLDL, PANELS[0], -sx, r=0.05, seal=0.03, proud=0.012)
        x = sx * (W - 0.03)
        if s.plain:
            add(prism([(-L, F), (L, F), (L, 1.86), (-L, 1.86)], "x", *sorted((x, x + sx * 0.02)), PAINT))
        else:
            boards(s, "Body", (x, -L, F - 0.04), (0, 1, 0), (0, 0, 1), (sx, 0, 0), 2 * L, 0.70, 0.105, TEAK, 5 + sx, 0.014, 0.010)
            for z, m in ((1.36, PAINT), (1.92, PAINT)):
                add(box((0.05, 2 * L + 0.04, 0.05), (x + sx * 0.012, 0, z), GOLDL, bevel=0.0))
            add(box((0.034, 2 * L, 0.50), (x, 0, 1.64), PAINT, bevel=0.0), box((0.05, 2 * L + 0.04, 0.09), (x + sx * 0.008, 0, 3.17), PAINT, bevel=0.0))
            for i in range(n + 1):
                add(box((0.05, 0.07, T - 1.92), (x + sx * 0.010, -L + p * i, (T + 1.92) / 2), TEAK[2], bevel=0.0))
        flat_words(s, "OLD PIVOTER & SONS", (x + sx * (0.06 if s.plain else 0.0185), 0.0, 1.64), 0.30, GOLDL, "x" if sx > 0 else "-x", far=True)
        for y in (-3.6, 3.6):
            flat_words(s, "3RD CLASS", (x + sx * 0.0185, y, 1.68), 0.15, GOLDL, "x" if sx > 0 else "-x")
            flat_words(s, "(2ND HAND)", (x + sx * 0.0185, y, 1.52), 0.09, GOLDL, "x" if sx > 0 else "-x")
    for sg in (1, -1):
        y = sg * L
        tag = "F" if sg > 0 else "B"
        wall(s, "y", *sorted((y - sg * 0.04, y + sg * 0.03)), [(-W + 0.05, F - 0.04), (W - 0.05, F - 0.04), (W - 0.05, T), (0.7, 3.56), (-0.7, 3.56), (-W + 0.05, T)], PAINT, [([(-0.42, F), (0.42, F), (0.42, F + 1.98), (-0.42, F + 1.98)], None if not s.plain else None),
             ([(-1.12, 2.0), (-0.62, 2.0), (-0.62, 2.78), (-1.12, 2.78)], "PaneE0" + tag), ([(0.62, 2.0), (1.12, 2.0), (1.12, 2.78), (0.62, 2.78)], "PaneE1" + tag)], GOLDL, PANELS[1], -sg, r=0.04, seal=0.03, proud=0.012)
        flat_words(s, "MIND YOUR HAT", (0, y + sg * 0.036, F + 2.14), 0.10, GOLDL, "y" if sg > 0 else "-y")
        # the balcony: rails with a gate, two steps down either side, lamps
        for sx in (1, -1):
            bar(s, "Body", curve([(sx * 0.45, sg * (B - 0.05), F), (sx * 0.45, sg * (B - 0.05), F + 1.0), (sx * 1.30, sg * (B - 0.05), F + 1.0), (sx * 1.30, sg * (B - 0.05), F)], 4), 0.022, GOLDL, 8, True)
            for i in range(5):
                bar(s, "Body", [(sx * (0.58 + i * 0.145), sg * (B - 0.05), F), (sx * (0.58 + i * 0.145), sg * (B - 0.05), F + 1.0)], 0.011, IRON, 6)
            bar(s, "Body", [(sx * 1.31, sg * (B - 0.05), F), (sx * 1.31, sg * (B - 0.05), 3.34)], 0.030, IRON, 8, True)
            bar(s, "Body", curve([(sx * 1.34, sg * (L + 0.08), F + 0.1), (sx * 1.42, sg * (L + 0.08), F + 0.15), (sx * 1.42, sg * (L + 0.08), F + 1.15), (sx * 1.34, sg * (L + 0.08), F + 1.2)], 3), 0.016, GOLDL)
            for k in range(2):
                s.add("Body", box((0.30, 0.86, 0.04), (sx * (1.22 + 0.05 * k), sg * (L + 0.55), F - 0.34 * (k + 1)), FLOORS[2], bevel=0.0))
            s.small("Body", box((0.03, 0.06, 0.74), (sx * 1.34, sg * (L + 0.14), F - 0.38), IRON, bevel=0.0), box((0.03, 0.06, 0.74), (sx * 1.34, sg * (L + 0.96), F - 0.38), IRON, bevel=0.0))
        handbrake(s, -0.92, sg * (B - 0.20), F, F + 1.02)
        s.small("Body", cyl(0.085, 0.20, (0.95, sg * (L + 0.12), 2.95), BRASS, verts=12), cyl(0.065, 0.13, (0.95, sg * (L + 0.12), 2.95), WARM, verts=12), cyl(0.05, 0.04, (0.95, sg * (L + 0.12), 3.07), BRASS, verts=10))
    # the roof: a lower part all round and a raised one down the middle, with little windows
    low = [(-W - 0.10, 3.24), (-W + 0.12, 3.42), (-0.86, 3.58), (0.86, 3.58), (W - 0.12, 3.42), (W + 0.10, 3.24)]
    roofing_(s, "Body", [(-B - 0.12, low), (B + 0.12, low)], ROOFM, CREAM_, 0.05)
    if s.plain:
        add(box((1.6, 2 * L, 0.42), (0, 0, 3.75), PAINT2, bevel=0.0), box((1.8, 2 * L + 0.4, 0.08), (0, 0, 3.98), ROOFM, bevel=0.0))
    else:
        for sx in (1, -1):
            add(box((0.05, 2 * L, 0.36), (sx * 0.80, 0, 3.74), PAINT, bevel=0.0))
            for i in range(14):
                add(box((0.062, 0.44, 0.20), (sx * 0.80, -L + (i + 0.5) * 2 * L / 14, 3.76), WARM if i % 3 else MINT, bevel=0.0))
        for sg in (1, -1):
            add(box((1.62, 0.05, 0.36), (0, sg * L, 3.74), PAINT, bevel=0.0))
        roofing_(s, "Body", [(-L - 0.2, [(-1.0, 3.90), (-0.6, 3.99), (0.0, 4.03), (0.6, 3.99), (1.0, 3.90)]), (L + 0.2, [(-1.0, 3.90), (-0.6, 3.99), (0.0, 4.03), (0.6, 3.99), (1.0, 3.90)])], ROOFM, CREAM_, 0.04)
        for y in (-2.6, 0.6, 3.0):
            s.small("Body", spin([(0.0, 0.30), (0.17, 0.26), (0.17, 0.22), (0.08, 0.20), (0.08, 0.0)], ROOFM, axis="z", at=(0, y, 4.02), steps=14, smooth=40))
    s.add("Body", cyl(0.09, 0.95, (0.98, -4.05, 3.85), SOOT, verts=10 if not s.plain else 6), cyl(0.15, 0.05, (0.98, -4.05, 4.34), SOOT, verts=10 if not s.plain else 6))
    # ---- inside: benches of slats, a stove, oil lamps
    rows = [(-2.9, 1), (-1.55, -1), (-0.25, 1), (1.10, -1), (2.40, 1), (3.75, -1)]
    if not s.plain:
        lin = lambda *o: s.add("Lining", *o)
        boards(s, "Lining", (-1.32, -L + 0.04, F), (1, 0, 0), (0, 1, 0), (0, 0, 1), 2.64, 2 * L - 0.08, 0.16, FLOORS, 4, 0.010, 0.006)
        for x in (-0.86, 0.86):
            for y, way in rows:
                for i in range(4):
                    lin(box((0.94, 0.085, 0.035), (x, y - 0.17 + i * 0.112, F + 0.47), PANELS[i % 4], bevel=0.0))
                for i in range(5):
                    lin(box((0.94, 0.03, 0.095), (x, y - way * (0.24 + i * 0.018), F + 0.60 + i * 0.125), PANELS[(i + 1) % 4], bevel=0.0))
                for q in (-0.44, 0.44):
                    lin(box((0.05, 0.42, 0.46), (x + q, y, F + 0.23), IRON, bevel=0.0), sweep([(x + q, y - way * 0.21, F + 0.40), (x + q, y - way * 0.33, F + 1.18)], 0.04, 0.05, IRON, bev=0.0))
                for q in (-0.24, 0.24):
                    s.seat(x + q, y - way * 0.04, F + 0.50)
                    s.notes.setdefault("ways", []).append(way)
        lin(cyl(0.24, 0.62, (0.98, -4.05, F + 0.42), SOOT, verts=14), cyl(0.28, 0.05, (0.98, -4.05, F + 0.75), SOOT, verts=14), cyl(0.085, 1.65, (0.98, -4.05, F + 1.55), SOOT, verts=10), box((0.20, 0.02, 0.16), (0.98, -3.80, F + 0.36), FIRE, bevel=0.0), box((0.62, 0.62, 0.04), (0.98, -4.05, F + 0.03), GALV, bevel=0.0))
        for y in (-2.2, 0.4, 3.0):
            lin(tube([(0, y, 3.90), (0, y, 3.42)], 0.010, BRASS, n=5), cyl(0.11, 0.05, (0, y, 3.42), BRASS, verts=12), cyl(0.06, 0.14, (0, y, 3.33), WARM, verts=10))
        lin(box((0.02, 0.62, 0.30), (-1.29, 0.0, 3.02), PAPER, bevel=0.0))
        flat_words(s, "NO SPITTING", (-1.278, 0.0, 3.07), 0.085, REDM, "x", "Lining")
        flat_words(s, "(the seagulls do that)", (-1.278, 0.0, 2.95), 0.05, HAZARD, "x", "Lining")
    # ---- what you bump into
    s.box((0, 0, F - 0.24), (2.72, 2 * B, 0.46))
    for sx in (1, -1):
        s.box((sx * (W - 0.07), 0, 2.25), (0.10, 2 * L, 2.1))
        for sg in (1, -1):
            s.box((sx * 0.92, sg * L, 2.25), (0.92, 0.10, 2.1))
            s.box((sx * 0.88, sg * (B - 0.05), F + 0.5), (0.88, 0.08, 1.0))
        for y, _ in rows:
            s.box((sx * 0.86, y, F + 0.24), (0.94, 0.50, 0.48))
    s.box((0.98, -4.05, F + 0.40), (0.5, 0.5, 0.8))
    s.box((0, 0, 3.52), (2.7, 2 * B + 0.2, 0.16))
    s.box((0, 0, 3.80), (1.7, 2 * L, 0.42))
    s.notes["doors"] = [[1, -(L + 0.55)], [1, L + 0.55], [-1, -(L + 0.55)], [-1, L + 0.55]]
    s.notes.update(l=11.6, w=2.8, wr=0.45, front=-3.7, rear=3.7, body=3.6, roof=4.05)


if __name__ == "__main__":
    run({"rail_alpine": alpine, "rail_bullet": bullet, "rail_bulletm": bulletm, "rail_coach": coach})
