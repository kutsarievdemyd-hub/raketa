"""What stands in the yard and runs on the other track: a tank car, a hopper of rocks, a flat car, the
Island Line's railcar with seats for sixteen, and an old steam engine that's seen everything.
    cd pivot-game/tools; [ONLY=rail_tank] blender -b --python make_wagons.py
Then ONLY=rail_tank godot --headless --script ../tools/car_bake.gd. See rail_kit.py.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rail_kit import *  # noqa: E402,F401,F403

GREENP = mat("RailGreen", "#2F6B4A", 0.35, 0.1)
SEATB = mat("RailSeat", "#2F6E7E", 0.8)
SEATB2 = mat("RailSeat2", "#E2B04A", 0.8)
STAINLESS = mat("RailStainless", "#C7CDD3", 0.26, 0.85)
STAINLESS2 = mat("RailStainless2", "#AEB5BC", 0.3, 0.85)
LINO = mat("RailFloor0", "#8A6C4E", 0.85)
CARPET2 = mat("RailLino", "#5D6B70", 0.8)
ROCKS = [mat("RailRock%d" % i, c, 0.95) for i, c in enumerate(("#8B8378", "#7A736A", "#9A9286", "#6C665E"))]


def underframe(s, half, mount, r=0.45, base=0.85, w=1.38, z=1.12, colour=None):
    """A flat frame on two bogies, with everything that hangs under it."""
    m = colour or FRAMEM
    s.add("Body", box((w * 2, half * 2, 0.10), (0, 0, z - 0.05), m, bevel=0.0), box((0.40, half * 2 + 0.1, 0.30), (0, 0, z - 0.26), GRIME, bevel=0.0))
    for sx in (1, -1):
        s.add("Body", box((0.07, half * 2, 0.24), (sx * (w - 0.03), 0, z - 0.12), m, bevel=0.0))
        for sg in (1, -1):
            bar(s, "Body", curve([(sx * (w - 0.04), sg * (half - 0.12), z - 0.2), (sx * (w - 0.04), sg * (half - 0.12), 0.50), (sx * (w - 0.04), sg * (half - 0.54), 0.50), (sx * (w - 0.04), sg * (half - 0.54), z - 0.2)], 3), 0.018, IRON)
    s.small("Body", spin([(0.0, 0.42), (0.14, 0.40), (0.17, 0.32), (0.17, -0.32), (0.14, -0.40), (0.0, -0.42)], GRIME, axis="y", at=(0.55, 0.3, 0.74), steps=14, smooth=50), cyl(0.15, 0.40, (-0.55, 0.5, 0.76), GRIME, rot=(R90, 0, 0), verts=14))
    bogie(s, mount, r, base)
    bogie(s, -mount, r, base)
    for sg in (1, -1):
        coupling(s, (half + 0.06) * sg, sg)


def handbrake(s, x, y, z0, z1, sg=-1):
    if s.plain:
        return
    s.add("BrakeWheel", tube([(x + 0.20 * math.cos(2 * pi * i / 18), y + 0.20 * math.sin(2 * pi * i / 18), z1) for i in range(18)], 0.015, REDM, n=6, closed=True),
          *[tube([(x, y, z1 - 0.02), (x + 0.19 * math.cos(2 * pi * i / 5), y + 0.19 * math.sin(2 * pi * i / 5), z1)], 0.010, REDM, n=5) for i in range(5)])
    s.hinge["BrakeWheel"] = Vector((x, y, z1 - 0.02))
    s.add("Body", tube([(x, y, z0), (x, y, z1 - 0.02)], 0.016, IRON, n=7))
    s.notes["loose"]["BrakeWheel"] = [5.0, 6.0]


def tank(s):
    """Milk. Or it was, when it set off."""
    tone(PAINT, "#EDE7DA", 0.38, 0.1)
    tone(PAINT2, "#2F62B5", 0.4, 0.05)
    add = lambda *o: s.add("Body", *o)
    underframe(s, 4.9, 3.35)
    R, C, H = 1.18, 2.36, 4.55
    n = 14 if s.plain else 40
    prof = [(0.0, H + 0.02), (R * 0.45, H - 0.03), (R * 0.78, H - 0.13), (R * 0.95, H - 0.28), (R, H - 0.48)]
    t = spin(prof + [(q[0], -q[1]) for q in prof[::-1]], PAINT, axis="y", at=(0, 0, C), steps=n, smooth=50)
    stripe(t, [((0, 1.52, 0), (0, 1, 0)), ((0, -1.52, 0), (0, 1, 0)), ((0, 1.62, 0), (0, 1, 0)), ((0, -1.62, 0), (0, 1, 0)), ((0, 1.70, 0), (0, 1, 0)), ((0, -1.70, 0), (0, 1, 0))], lambda c, nn: PAINT2 if abs(c.y) < 1.52 or 1.62 < abs(c.y) < 1.70 else None)
    add(t)
    for y in (-4.05, 4.05):
        s.small("Body", spin([(R + 0.016, -0.02), (R + 0.016, 0.02)], PAINT, axis="y", at=(0, y, C), steps=36))
        rivets(s, "Body", [((R + 0.012) * math.cos(a), y + 0.05, C + (R + 0.012) * math.sin(a)) for a in [2 * pi * i / 40 for i in range(40)]], (0, 0.2, 0.0001) if False else (0, 1, 0), PAINT, 0.012, 0.004)
    for y in (-3.2, 0.0, 3.2):
        add(prism([(-1.05, 1.10), (1.05, 1.10), (0.98, 1.72), (0.6, 1.40), (0.0, 1.26), (-0.6, 1.40), (-0.98, 1.72)], "y", y - 0.10, y + 0.10, FRAMEM))
    # the dome with its hatch, a walk round it, ladders up to it
    add(spin([(0.52, 1.02), (0.52, 1.46), (0.46, 1.54), (0.0, 1.58)], PAINT2, axis="z", at=(0, 0, C), steps=8 if s.plain else 24, smooth=40))
    if not s.plain:
        add(spin([(0.30, 0.0), (0.30, 0.07), (0.26, 0.09), (0.0, 0.09)], GALV, axis="z", at=(0, 0, C + 1.555), steps=20, smooth=30))
        for i in range(8):
            a = 2 * pi * i / 8
            add(cyl(0.02, 0.06, (0.27 * math.cos(a), 0.27 * math.sin(a), C + 1.65), IRON, verts=6))
        add(cyl(0.05, 0.22, (0.36, 0.20, C + 1.62), BRASS, verts=10), cyl(0.05, 0.22, (-0.36, -0.20, C + 1.62), BRASS, verts=10))
        # the walk: a grating both sides of the dome, with a railing
        for sx in (1, -1):
            add(box((0.44, 4.3, 0.03), (sx * 0.98, 0, C + 0.98), DECKM, bevel=0.0), box((0.46, 0.02, 0.05), (sx * 0.98, 2.15, C + 0.98), YELLOW, bevel=0.0), box((0.46, 0.02, 0.05), (sx * 0.98, -2.15, C + 0.98), YELLOW, bevel=0.0))
            for y in (-1.6, 0.0, 1.6):
                add(sweep([(sx * 1.16, y, C + 0.97), (sx * 1.10, y, C + 0.44)], 0.04, 0.05, GALV, bev=0.0))
            bar(s, "Body", curve([(sx * 1.19, -2.12 if sx > 0 else -1.62, C + 0.98), (sx * 1.19, -2.12 if sx > 0 else -1.62, C + 1.62), (sx * 1.19, 1.62 if sx > 0 else 2.12, C + 1.62), (sx * 1.19, 1.62 if sx > 0 else 2.12, C + 0.98)], 4), 0.015, YELLOW)
            bar(s, "Body", [(sx * 1.19, -2.12 if sx > 0 else -1.62, C + 1.30), (sx * 1.19, 1.62 if sx > 0 else 2.12, C + 1.30)], 0.011, YELLOW)
            for y in (-0.85, 0.0, 0.85):
                bar(s, "Body", [(sx * 1.19, y, C + 0.98), (sx * 1.19, y, C + 1.62)], 0.012, YELLOW)
            ladder(s, "Body", (sx * 1.34, sx * 1.90, 1.10), (sx * 1.24, sx * 1.90, C + 1.0), (0, 0.17, 0), 8, GALV, 0.012)
        # the valve underneath
        add(cyl(0.14, 0.5, (0, 0, 0.98), GRIME, verts=14), cyl(0.17, 0.05, (0, 0, 0.74), GALV, verts=14), tube(curve([(0, 0, 0.72), (0, 0, 0.60), (0.5, 0, 0.58)], 4), 0.06, GALV, n=10))
        bar(s, "Body", curve([(1.30, -4.75, 1.5), (1.34, -4.75, 1.5), (1.34, 4.75, 1.5), (1.30, 4.75, 1.5)], 3), 0.016, YELLOW)
        bar(s, "Body", curve([(-1.30, -4.75, 1.5), (-1.34, -4.75, 1.5), (-1.34, 4.75, 1.5), (-1.30, 4.75, 1.5)], 3), 0.016, YELLOW)
        for sx in (1, -1):
            for y in (-4.7, -2.35, 2.35, 4.7):
                bar(s, "Body", [(sx * 1.33, y, 1.10), (sx * 1.33, y, 1.5)], 0.013, YELLOW)
    handbrake(s, 0.9, -4.72, 1.10, 2.05)

    def on_round(txt, y, z, size, m, sx, far=True):
        """Letters bent round the tank."""
        if s.plain and not far:
            return
        o = bake(text(txt, (0, 0, 0), size, m, rot=(R90, 0, R90 * sx), extrude=0.0))
        bpy.context.view_layer.update()
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix()
        bm = bmesh.new()
        bm.from_mesh(o.data)
        for i in range(-6, 7):
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, i * 0.09), plane_no=(0, 0, 1))
        bm.to_mesh(o.data)
        bm.free()
        rr = R + (0.07 if s.plain else 0.006)
        for v in o.data.vertices:
            a = (z + v.co.z - C) / R
            v.co = Vector((sx * rr * math.cos(a), y + v.co.y, C + rr * math.sin(a)))
        s.add("Body", o)
    for sx in (1, -1):
        on_round("OOPSIE", 3.05 * sx, C + 0.18, 0.62, PAINT2, sx)
        on_round("DAIRY CO.", -3.02 * sx, C + 0.18, 0.40, PAINT2, sx)
        on_round("MILKSHAKE", 0.0, C + 0.20, 0.52, PAINT, sx)
        on_round("(IT WAS MILK WHEN WE LEFT)", 0.0, C - 0.22, 0.15, PAINT, sx, False)
        on_round("DO NOT SHAKE. TOO LATE.", 3.05 * sx, C - 0.28, 0.115, HAZARD, sx, False)
    s.box((0, 0, 0.92), (2.76, 9.8, 0.42))
    s.box((0, 0, C), (1.70, 9.0, 2.30))
    s.box((0, 0, C), (2.34, 9.0, 1.40))
    s.box((0, 0, C + 1.0), (2.4, 4.3, 0.10))
    s.box((0, 0, C + 1.3), (1.0, 1.0, 0.6))
    s.notes.update(l=10.4, w=2.8, wr=0.45, front=-3.35, rear=3.35, body=3.6, roof=4.0)


def hopper(s):
    """Rocks, going from one quarry to another."""
    tone(PAINT, "#5C6670", 0.65, 0.2)
    tone(PAINT2, "#F4C542", 0.5, 0.05)
    add = lambda *o: s.add("Body", *o)
    underframe(s, 4.6, 3.05)
    W, z0, z1, L = 1.40, 1.16, 3.05, 4.5
    for sx in (1, -1):
        lo, hi = (W - 0.05, W) if sx > 0 else (-W, -W + 0.05)
        add(prism([(-L, z1), (L, z1), (L, z1 - 0.7), (2.3, z0), (-2.3, z0), (-L, z1 - 0.7)], "x", lo, hi, PAINT))
        add(box((0.12, 2 * L + 0.1, 0.10), (sx * W, 0, z1), PAINT, bevel=0.0), box((0.10, 4.8, 0.10), (sx * W, 0, z0 + 0.02), PAINT, bevel=0.0))
        for i, y in enumerate((-4.42, -3.3, -2.2, -1.1, 0.0, 1.1, 2.2, 3.3, 4.42)):
            zb = z0 if abs(y) < 2.4 else lerp(z0, z1 - 0.7, (abs(y) - 2.3) / (L - 2.3))
            add(box((0.07, 0.11, z1 - zb), (sx * (W + 0.03), y, (z1 + zb) / 2), PAINT, bevel=0.0))
            rivets(s, "Body", row((sx * (W + 0.066), y, zb + 0.08), (sx * (W + 0.066), y, z1 - 0.1), 9), (sx, 0, 0), PAINT, 0.012, 0.007)
        f = "x" if sx > 0 else "-x"
        x = sx * (W + (0.12 if s.plain else 0.004))
        # (a word to every bay: the ribs stay out of the way)
        for k, (t, h) in enumerate((("ROCK", 0.32), ("BOTTOM", 0.215), ("MINING", 0.23), ("CO.", 0.32))):
            flat_words(s, t, (x, (k * 1.1 - 1.65) * sx, 2.35), h, PAINT2, f, far=True)
        for k, t in enumerate(("WE CAN'T", "GET ANY", "LOWER")):
            flat_words(s, t, (x, (k * 1.1 - 1.65) * sx, 1.72), 0.165, PAINT2, f)
        ladder(s, "Body", (sx * (W + 0.14), -L * sx * 0.0 - 3.86, 1.5), (sx * (W + 0.14), -3.86, z1 + 0.05), (0, 0.17, 0), 5, GALV, 0.012, (sx * 0.08, 0, 0))
    for sg in (1, -1):
        lo, hi = (L - 0.05, L) if sg > 0 else (-L, -L + 0.05)
        add(prism([(-W, z1 - 0.72), (W, z1 - 0.72), (W, z1 + 0.05), (-W, z1 + 0.05)], "y", lo, hi, PAINT))
        # the floor slopes down to the gates
        p = [Vector((-W + 0.04, sg * (L - 0.02), z1 - 0.72)), Vector((W - 0.04, sg * (L - 0.02), z1 - 0.72)), Vector((W - 0.04, sg * 1.35, 0.80)), Vector((-W + 0.04, sg * 1.35, 0.80))]
        add(solid(p + [q - Vector((0, 0, 0.05)) for q in p], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], PAINT))
        for x in (-0.95, 0.95):
            s.small("Body", sweep([(x, sg * (L - 0.06), 1.12), (x, sg * (L - 0.06), z1 - 0.72)], 0.08, 0.08, PAINT, bev=0.0), sweep([(x, sg * (L - 0.1), 1.14), (x, sg * 3.0, z1 - 1.35)], 0.05, 0.06, PAINT, bev=0.0))
        for q in (-0.62, 0.62):
            s.small("Body", box((0.98, 0.70, 0.06), (q, sg * 0.90, 0.60), GRIME, bevel=0.0, rot=(0.5 * sg, 0, 0)), box((0.90, 0.05, 0.42), (q, sg * 1.18, 0.78), PAINT, bevel=0.0), box((0.16, 0.08, 0.10), (q, sg * 0.62, 0.50), YELLOW, bevel=0.0))
    # what's in it: a heap, with stones on top
    rnd = random.Random(4)
    nx, ny = (4, 10) if s.plain else (12, 40)
    grid = []
    for j in range(ny + 1):
        y = lerp(-L + 0.06, L - 0.06, j / ny)
        r = []
        for i in range(nx + 1):
            x = lerp(-W + 0.05, W - 0.05, i / nx)
            e = min(1.0, (1 - abs(x) / W) * 2.4) * min(1.0, (L - abs(y)) * 1.1)
            h = 0.34 * e * (0.72 + 0.28 * math.cos(y * 2.1)) - 0.14 + (0.0 if s.plain else rnd.uniform(-0.035, 0.035))
            r.append(Vector((x, y, z1 + h)))
        grid.append(r)
    o = cover(grid, ROCKS[0], "Heap", 0.0)
    if not s.plain:
        me = o.data
        for m in ROCKS[1:]:
            me.materials.append(m)
        for p in me.polygons:
            p.use_smooth = False
            p.material_index = rnd.randrange(4)
            if p.normal.z < 0:
                p.flip()
        for i in range(120):
            x, y = rnd.uniform(-1.2, 1.2), rnd.uniform(-4.3, 4.3)
            j, k = int((y + L - 0.06) / (2 * L - 0.12) * ny), int((x + W - 0.05) / (2 * W - 0.1) * nx)
            r = rnd.uniform(0.06, 0.17)
            b = sphere(r, (x, y, grid[j][k].z + r * 0.3), ROCKS[rnd.randrange(4)], scale=(1, rnd.uniform(0.7, 1.2), rnd.uniform(0.6, 0.9)), segs=6, rings=4, rot=(rnd.random() * 3, rnd.random() * 3, 0))
            for p in b.data.polygons:
                p.use_smooth = False
            s.add("Body", b)
    elif o.data.polygons[0].normal.z < 0:
        o.data.flip_normals()
    s.add("Body", o)
    handbrake(s, 0.8, -4.62, 1.12, 2.7)
    s.box((0, 0, 0.92), (2.7, 9.2, 0.45))
    s.box((0, 0, 2.15), (2.84, 9.0, 1.95))
    s.notes.update(l=9.8, w=3.0, wr=0.45, front=-3.05, rear=3.05, body=3.05, roof=3.4)


def flat(s):
    """A deck on wheels: whatever's on it, somebody tied it down. Probably."""
    tone(PAINT, "#C9692C" if False else "#B9402F", 0.6, 0.1)
    add = lambda *o: s.add("Body", *o)
    underframe(s, 6.2, 4.4, z=1.08, colour=PAINT)
    boards(s, "Body", (-1.32, -6.2, 1.08), (0, 1, 0), (1, 0, 0), (0, 0, 1), 12.4, 2.64, 0.21, FLOORS, 5, 0.045, 0.008)
    for sx in (1, -1):
        add(prism([(-6.2, 1.08), (6.2, 1.08), (6.2, 0.86), (2.4, 0.56), (-2.4, 0.56), (-6.2, 0.86)], "x", *((1.33, 1.38) if sx > 0 else (-1.38, -1.33)), PAINT))
        for i in range(13):
            s.small("Body", box((0.09, 0.12, 0.18), (sx * 1.41, -5.7 + i * 0.95, 0.98), PAINT, bevel=0.0), box((0.05, 0.07, 0.19), (sx * 1.415, -5.7 + i * 0.95, 0.985), HAZARD, bevel=0.0))
        flat_words(s, "FRAGILE MOVERS  FLAT NO. 7   IF YOU CAN READ THIS, THE LOAD FELL OFF", (sx * (1.384 + (0.06 if s.plain else 0)), 0, 0.76), 0.15, CREAM_, "x" if sx > 0 else "-x")
        for y in (-3.6, 0.0, 3.6):
            s.small("Body", spin([(0.07, -0.07), (0.07, 0.07)], YELLOW, axis="x", at=(sx * 1.42, y + 0.3, 0.80), steps=12))
    handbrake(s, 1.0, -6.05, 1.10, 1.95)
    s.box((0, 0, 0.90), (2.8, 12.4, 0.44))
    s.notes.update(l=13.0, w=2.9, wr=0.45, front=-4.4, rear=4.4, body=1.12, roof=1.3, deck=1.125)


# ---------------------------------------------------------------- the Island Line

def railcar(s):
    """A stainless railcar with a cab at both ends, seats for sixteen and two doors a side."""
    tone(PAINT, "#C8372D", 0.35, 0.1)
    tone(PAINT2, "#F4E9CF", 0.4, 0.05)
    add = lambda *o: s.add("Body", *o)
    F, T, W, L = 1.18, 3.30, 1.42, 8.0
    underframe(s, 7.7, 5.2, 0.45, 1.0, 1.36, F)
    for y, m in ((1.9, GALV), (-1.6, FRAMEM)):
        for sx in (1, -1):
            s.add("Body", box((0.5, 2.6, 0.46), (sx * 1.0, y, 0.72), m, bevel=0.0 if s.plain else 0.03, segments=1))
            for i in range(6):
                s.small("Body", box((0.012, 0.30, 0.30), (sx * 1.256, y - 1.05 + i * 0.42, 0.72), GRIME, bevel=0.0))
    # ---- the sides: fluted steel below, a red band, windows
    doors = (3.55, -3.55)
    wins = [(-5.95, -4.75)] + [(-2.62 + i * 1.32, -2.62 + i * 1.32 + 1.14) for i in range(4)] + [(4.75, 5.95)]
    for sx in (1, -1):
        lo, hi = (W - 0.07, W) if sx > 0 else (-W, -W + 0.07)
        tag = "R" if sx > 0 else "L"
        w = [([(a, 2.05), (b, 2.05), (b, 2.86), (a, 2.86)], "PaneW%d%s" % (i, tag)) for i, (a, b) in enumerate(wins)]
        dr = [([(y - 0.62, F), (y + 0.62, F), (y + 0.62, 3.12), (y - 0.62, 3.12)], None) for y in doors]
        o = wall(s, "x", lo, hi, [(-6.7, 0.92), (6.7, 0.92), (6.7, T), (-6.7, T)], STAINLESS, w + (dr if not s.plain else []), GALV, CREAM_, -sx, r=0.09, seal=0.035, proud=0.012)
        stripe(o, [((0, 0, 1.70), (0, 0, 1)), ((0, 0, 1.96), (0, 0, 1))], lambda c, n: PAINT if 1.70 < c.z < 1.96 and n.x * sx > 0.5 else None)
        if not s.plain:
            for i in range(8):
                z = 0.98 + i * 0.088
                for a, b in ((-6.68, -4.2), (-2.9, 2.9), (4.2, 6.68)):
                    add(prism([(sx * (W - 0.004), z - 0.036), (sx * (W + 0.022), z - 0.018), (sx * (W + 0.022), z + 0.018), (sx * (W - 0.004), z + 0.036)], "y", a, b, STAINLESS if i % 2 else STAINLESS2))
            for i in range(3):
                z = 3.02 + i * 0.09
                for a, b in ((-6.68, -4.2), (-2.9, 2.9), (4.2, 6.68)):
                    add(prism([(sx * (W - 0.004), z - 0.036), (sx * (W + 0.020), z - 0.018), (sx * (W + 0.020), z + 0.018), (sx * (W - 0.004), z + 0.036)], "y", a, b, STAINLESS2))
        # its doors: two leaves each, that slide
        for k, y in enumerate(doors):
            for q in (1, -1):
                nm = "Slide%d%s%s" % (k, tag, "A" if q > 0 else "B")
                x0 = sx * (W - 0.10)
                if s.plain:
                    s.add("Body", prism([(y + min(0, q) * 0.62, F), (y + max(0, q) * 0.62, F), (y + max(0, q) * 0.62, 3.12), (y + min(0, q) * 0.62, 3.12)], "x", *sorted((sx * (W - 0.02), sx * (W + 0.02))), PAINT))
                    continue
                ya, yb = sorted((y + q * 0.004, y + q * 0.64))
                lo2, hi2 = sorted((x0 - sx * 0.02, x0 + sx * 0.02))
                p = prism([(ya, F + 0.01), (yb, F + 0.01), (yb, 3.14), (ya, 3.14)], "x", lo2, hi2, PAINT)
                win = [(ya + 0.10, 1.75), (yb - 0.12, 1.75), (yb - 0.12, 2.90), (ya + 0.10, 2.90)] if q > 0 else [(ya + 0.12, 1.75), (yb - 0.10, 1.75), (yb - 0.10, 2.90), (ya + 0.12, 2.90)]
                cut(p, prism(rounded(win, 0.06, 3), "x", lo2 - 0.2, hi2 + 0.2))
                repaint(p, CUT, TRIM)
                s.add(nm, p, box((0.05, 0.02, 1.9), (x0, y + q * 0.012, 2.15), HOSE, bevel=0.0))
                s.add("Pane" + nm, prism(rounded(win, 0.06, 3), "x", x0 - 0.004, x0 + 0.004, GLASS))
                s.child["Pane" + nm] = nm
                s.hinge[nm] = Vector((x0, y, F))
                s.notes["moving"] += [nm, "Pane" + nm]
            s.small("Body", box((0.16, 1.30, 0.04), (sx * 1.40, y, F - 0.03), YELLOW, bevel=0.0), box((0.10, 1.40, 0.06), (sx * 1.44, y, 3.18), PAINT, bevel=0.0))
        flat_words(s, "ISLAND LINE", (sx * (W + (0.06 if s.plain else 0.004)), 0.0, 1.83), 0.235, PAINT2, "x" if sx > 0 else "-x", far=True)
        for e in (-5.35, 5.35):
            flat_words(s, "MIND THE SEA", (sx * (W + 0.004), e, 1.83), 0.125, PAINT2, "x" if sx > 0 else "-x")
    # ---- the ends: rounded, with a big window and a face
    for sg in (1, -1):
        def ringat(y, d, t):
            """A slice of the end: from the floor up over the roof."""
            return [Vector((x, sg * y, z)) for x, z in rounded([(-W + d, 0.92), (W - d, 0.92), (W - d, T - t), (W - d - 0.42, 3.72 - t), (-W + d + 0.42, 3.72 - t), (-W + d, T - t)], 0.22, 1 if s.plain else 4)]
        rows = [ringat(6.70, 0.0, 0.0), ringat(7.25, 0.03, 0.02), ringat(7.62, 0.12, 0.10), ringat(7.86, 0.30, 0.24), ringat(7.97, 0.52, 0.42)]
        if s.plain:
            e = hull(rows, PAINT, "End", 50)
            stripe(e, [((0, 0, 1.70), (0, 0, 1)), ((0, 0, 2.05), (0, 0, 1)), ((0, 0, 2.95), (0, 0, 1))], lambda c, n: GLASS if 2.05 < c.z < 2.95 and n.z < 0.5 and abs(c.y) > 7.0 else None)
            add(e)
            continue
        e = hull(rows, PAINT, "End", 50)
        inr = hull([[Vector((v.x * 0.955, v.y - sg * (0.12 if i else 0.2), 0.92 + 0.05 + (v.z - 0.92) * 0.965)) for v in r] for i, r in enumerate(rows)], CREAM_, "In", 50)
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
            # (only its outer skin)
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
        planes = [((0, 0, 1.24), (0, 0, 1)), ((0, 0, 1.70), (0, 0, 1)), ((0, 0, 1.96), (0, 0, 1))]
        stripe(e, planes, lambda c, n: (PAINT2 if 1.24 < c.z < 1.70 else None) if n.z < 0.9 and abs(c.y) > 6.72 and (n.x * c.x > 0 or n.y * sg > 0) else None)
        add(e)
        for g, nm in panes:
            s.add(nm, g)
        for sx in (1, -1):
            part = "TailLamp" if sg < 0 else "Headlamp"
            s.add(part, cyl(0.15, 0.30, (sx * 0.72, sg * 7.86, 1.47), GALV, rot=(R90, 0, 0), verts=18, bevel=0.02))
            lens(s, part, sx * 0.72, sg * 8.02, 1.47, 0.115, sg, HEAD)
            s.add("Body", spin([(0.055, -0.05), (0.055, 0.03), (0.0, 0.045)], TAIL, axis="y", at=(sx * 0.72, sg * 7.965, 1.83), steps=12, sx=sg, smooth=50))
            add(tube([(sx * 0.62, sg * 7.93, 2.02), (sx * 0.42, sg * 7.985, 2.62)], 0.008, HAZARD, n=5), box((0.018, 0.012, 0.46), (sx * 0.42, sg * 7.98, 2.42), HAZARD, bevel=0.0, rot=(0, 0.25 * sx, 0)))
        add(box((0.98, 0.05, 0.24), (0, sg * 7.80, 3.18), HAZARD, bevel=0.0))
        flat_words(s, "NOT IN SERVICE" if sg < 0 else "THE OTHER END", (0, sg * 7.83, 3.18), 0.105, WARM, "y" if sg > 0 else "-y")
        add(prism([(-1.0, 0.34), (1.0, 0.34), (1.15, 0.95), (-1.15, 0.95)], "y", *sorted((sg * 7.55, sg * 7.72)), HAZARD))
    # ---- the roof: ribs, two radiators, a horn
    ar = [(-W, T), (-W + 0.10, 3.44), (-W + 0.30, 3.60), (-W + 0.62, 3.70), (0.0, 3.76), (W - 0.62, 3.70), (W - 0.30, 3.60), (W - 0.10, 3.44), (W, T)]
    roofing_(s, "Body", [(-6.71, ar), (6.71, ar)], STAINLESS, CREAM_, 0.05)
    if not s.plain:
        for i in range(18):
            y = -6.5 + i * 0.765
            add(hull([[Vector((x * 1.002, yy, z + h)) for x, z in ar] for yy, h in ((y - 0.03, 0.0), (y - 0.018, 0.022), (y + 0.018, 0.022), (y + 0.03, 0.0))], STAINLESS2, "Rib", 20, caps=False))
        for y in (1.6, -1.6):
            add(box((1.30, 1.9, 0.30), (0, y, 3.86), STAINLESS2, bevel=0.06, segments=2))
            for q in (-0.45, 0.45):
                add(spin([(0.33, 0.0), (0.33, 0.05), (0.29, 0.05), (0.29, 0.0)], FRAMEM, axis="z", at=(0, y + q, 4.01), steps=22), spin([(0.29, 0.012), (0.0, 0.012)], BLACK, axis="z", at=(0, y + q, 4.01), steps=18))
                for i in range(4):
                    a = pi * i / 4
                    add(tube([(-0.30 * math.cos(a), y + q - 0.30 * math.sin(a), 4.05), (0.30 * math.cos(a), y + q + 0.30 * math.sin(a), 4.05)], 0.007, GALV, n=4))
        for x in (-0.2, 0.2):
            add(spin([(0.02, 0.0), (0.03, 0.2), (0.065, 0.34), (0.06, 0.34), (0.0, 0.2)], BRASS, axis="y", at=(x, 6.1, 3.84), steps=14, smooth=50), box((0.06, 0.06, 0.10), (x, 6.1, 3.79), IRON, bevel=0.0))
        # ---- inside: a floor, seats in pairs, poles, lamps, racks; a desk at each end
        L_ = "Lining"
        lin = lambda *o: s.add(L_, *o)
        lin(box((2.68, 13.4, 0.03), (0, 0, F + 0.005), CARPET2, bevel=0.0), box((0.60, 13.0, 0.006), (0, 0, F + 0.023), DECKM, bevel=0.0))
        for y in doors:
            lin(box((2.60, 1.30, 0.006), (0, y, F + 0.024), YELLOW, bevel=0.0), box((2.40, 1.10, 0.008), (0, y, F + 0.025), DECKM, bevel=0.0))
        def bench(x, y, way):
            """Two seats side by side, looking along `way`."""
            sx = 1 if x > 0 else -1
            lin(box((0.94, 0.44, 0.13), (x, y, F + 0.42), SEATB, bevel=0.05, segments=2), box((0.94, 0.12, 0.62), (x, y - way * 0.25, F + 0.76), SEATB, bevel=0.05, segments=2, rot=(way * 0.12, 0, 0)))
            lin(box((0.42, 0.10, 0.18), (x - 0.24, y - way * 0.27, F + 1.10), SEATB2, bevel=0.035, segments=2), box((0.42, 0.10, 0.18), (x + 0.24, y - way * 0.27, F + 1.10), SEATB2, bevel=0.035, segments=2))
            lin(box((0.84, 0.06, 0.34), (x, y, F + 0.18), GALV, bevel=0.0), tube(curve([(x - sx * 0.50, y - way * 0.24, F + 0.20), (x - sx * 0.50, y - way * 0.24, F + 1.14), (x - sx * 0.50, y - way * 0.10, F + 1.16)], 3), 0.014, BRASS, n=6))
            for q in (-0.24, 0.24):
                s.seat(x + q, y - way * 0.06, F + 0.50)
                s.notes.setdefault("ways", []).append(way)
        for x in (-0.88, 0.88):
            for y, way in ((-2.40, 1), (-1.05, -1), (0.45, 1), (1.80, -1)):
                bench(x, y, way)
            for a, b in ((-2.9, 2.9),):
                lin(tube([(x * 1.18, a, 3.06), (x * 1.18, b, 3.06)], 0.012, BRASS, n=6), tube([(x * 1.34, a, 3.06), (x * 1.34, b, 3.06)], 0.012, BRASS, n=6))
                for i in range(12):
                    y = a + (b - a) * (i + 0.5) / 12
                    lin(tube([(x * 1.18, y, 3.06), (x * 1.50, y, 3.10)], 0.006, BRASS, n=4))
            lin(box((0.34, 0.52, 0.24), (x * 1.28, 0.9, 3.20), BLANKET2, bevel=0.03, segments=1), box((0.30, 0.40, 0.20), (x * 1.28, -1.4, 3.18), GREENP, bevel=0.03, segments=1))
            for y in (-5.35, 5.35):
                # a long seat along the side, by the doors
                lin(box((0.46, 1.3, 0.13), (x * 1.22, y, F + 0.42), SEATB, bevel=0.05, segments=2), box((0.12, 1.3, 0.52), (x * 1.46, y, F + 0.72), SEATB, bevel=0.05, segments=2), box((0.38, 1.2, 0.34), (x * 1.24, y, F + 0.18), GALV, bevel=0.0))
        for y in (-4.35, -2.80, 2.80, 4.35):
            for x in (-0.42, 0.42):
                lin(tube([(x, y, F), (x, y, 3.62)], 0.017, YELLOW, n=8))
        for x in (-0.42, 0.42):
            lin(tube([(x, -6.2, 3.30), (x, 6.2, 3.30)], 0.013, GALV, n=6))
            for i in range(9):
                y = -5.6 + i * 1.4
                lin(box((0.03, 0.02, 0.17), (x, y, 3.20), HAZARD, bevel=0.0), tube([(x + 0.045 * math.cos(2 * pi * k / 8), y, 3.07 + 0.055 * math.sin(2 * pi * k / 8)) for k in range(8)], 0.010, WHITEM, n=4, closed=True, up=Vector((0, 1, 0))))
        for i in range(7):
            lin(box((0.26, 1.4, 0.03), (0, -5.4 + i * 1.8, 3.665), WARM, bevel=0.0))
        for sg in (1, -1):
            y = sg * 6.55
            lin(prism([(-1.30, F), (-0.42, F), (-0.42, 3.2), (-0.0, 3.2), (0.42, 3.2), (0.42, F), (1.30, F), (1.30, 3.5), (0.8, 3.64), (-0.8, 3.64), (-1.30, 3.5)], "y", y - 0.03, y + 0.03, CREAM_))
            lin(box((1.9, 0.42, 0.10), (0, sg * 7.36, F + 0.74), TRIM, bevel=0.02, segments=1), box((1.8, 0.36, 0.70), (0, sg * 7.40, F + 0.36), GREENP, bevel=0.0))
            for i in range(4):
                lin(spin([(0.07, 0.0), (0.07, 0.014), (0.0, 0.010)], PAPER, axis="z", at=(-0.72 + i * 0.18, sg * 7.36, F + 0.79), steps=14), box((0.007, 0.05, 0.004), (-0.72 + i * 0.18, sg * 7.36 + 0.02, F + 0.806), REDM, bevel=0.0, rot=(0, 0, i * 0.7)))
            lin(cyl(0.02, 0.16, (0.10, sg * 7.30, F + 0.86), GALV, verts=8), sphere(0.035, (0.10, sg * 7.30, F + 0.95), REDM, segs=10, rings=6))
            lin(box((0.44, 0.40, 0.09), (-0.48, sg * 6.98, F + 0.52), SEATB, bevel=0.035, segments=2), box((0.44, 0.09, 0.50), (-0.48, sg * 6.78, F + 0.80), SEATB, bevel=0.035, segments=2), cyl(0.05, 0.46, (-0.48, sg * 6.98, F + 0.24), IRON, verts=10))
            s.notes.setdefault("drivers", []).append([-0.48, F + 0.57, -sg * 7.04])
        lin(box((0.62, 0.02, 0.40), (0.86, 6.51, F + 1.35), PAPER, bevel=0.0), box((0.62, 0.02, 0.40), (-0.86, -6.51, F + 1.35), PAPER, bevel=0.0))
        flat_words(s, "NEXT STOP", (0.86, 6.498, F + 1.45), 0.07, REDM, "-y", L_)
        flat_words(s, "THE LAST STOP", (0.86, 6.498, F + 1.30), 0.06, HAZARD, "-y", L_)
        flat_words(s, "PLEASE KEEP YOUR FEET", (-0.86, -6.498, F + 1.44), 0.045, HAZARD, "y", L_)
        flat_words(s, "ATTACHED", (-0.86, -6.498, F + 1.31), 0.08, REDM, "y", L_)
    # what you bump into: the floor, the sides (open at the doors), the ends
    s.box((0, 0, F - 0.24), (2.8, 15.6, 0.50))
    for sx in (1, -1):
        for a, b in ((-6.7, -4.17), (-2.93, 2.93), (4.17, 6.7)):
            s.box((sx * 1.385, (a + b) / 2, 2.22), (0.10, b - a, 2.1))
        for y in doors:
            s.box((sx * 1.385, y, 3.22), (0.10, 1.24, 0.18))
        for y in (-2.40, -1.05, 0.45, 1.80):
            s.box((sx * 0.88, y, F + 0.24), (0.94, 0.50, 0.48))
        s.box((sx * 1.10, 5.35, F + 0.24), (0.50, 1.3, 0.48))
        s.box((sx * 1.10, -5.35, F + 0.24), (0.50, 1.3, 0.48))
    for sg in (1, -1):
        s.box((0, sg * 7.55, 1.6), (2.5, 0.8, 1.2))
        s.box((0, sg * 7.55, 3.3), (2.2, 0.7, 0.5))
        s.box((0, sg * 7.85, 2.5), (2.0, 0.12, 1.0))
    s.box((0, 0, 3.72), (2.7, 14.4, 0.16))
    s.box((0, 0, 3.95), (1.3, 5.2, 0.24))
    s.notes["doors"] = [[1 if t == "R" else -1, -y] for t in "RL" for y in doors]
    s.notes.update(l=16.0, w=2.9, wr=0.45, front=-5.2, rear=5.2, body=3.76, roof=4.1)


# ---------------------------------------------------------------- the old one

def steam(s):
    """A little saddle tank engine: green, brass, and retired since 1931."""
    tone(PAINT, "#2F6B4A", 0.32, 0.1)
    tone(PAINT2, "#B4322A", 0.45, 0.05)
    add = lambda *o: s.add("Body", *o)
    n = 14 if s.plain else 34
    # ---- frames, wheels with rods
    add(box((2.44, 6.4, 0.09), (0, -0.1, 1.20), PAINT2, bevel=0.0))
    for sx in (1, -1):
        add(box((0.06, 6.2, 0.44), (sx * 0.50, -0.1, 0.92), PAINT2, bevel=0.0), box((0.05, 6.4, 0.16), (sx * 1.21, -0.1, 1.16), PAINT2, bevel=0.0))
        s.small("Body", box((0.055, 6.3, 0.02), (sx * 1.21, -0.1, 1.246), YELLOW, bevel=0.0))
    k = 0
    for y in (1.15, -1.05):
        k += 1
        wheelset(s, "Axle%d" % k, y, 0.55, spokes=10)
        if not s.plain:
            s.parts["Axle%d" % k] += [cyl(0.05, 0.16, (sx * 0.86, y + (0.24 if sx > 0 else 0), 0.55 + (0 if sx > 0 else 0.24)), CHROME, rot=(0, R90, 0), verts=10) for sx in (1, -1)]
    if not s.plain:
        for sx, dy, dz in ((1, 0.24, 0.0), (-1, 0.0, 0.24)):
            # (each side's rod a quarter turn ahead of the other's: a part that goes round with its pins)
            nm = "Rod" + ("R" if sx > 0 else "L")
            s.add(nm, sweep([(sx * 0.92, 1.15 + dy, 0.55 + dz), (sx * 0.92, -1.05 + dy, 0.55 + dz)], 0.045, 0.12, CHROME, bev=0.2), cyl(0.10, 0.07, (sx * 0.92, 1.15 + dy, 0.55 + dz), CHROME, rot=(0, R90, 0), verts=16), cyl(0.10, 0.07, (sx * 0.92, -1.05 + dy, 0.55 + dz), CHROME, rot=(0, R90, 0), verts=16))
            s.hinge[nm] = Vector((sx * 0.92, 0.05 + dy, 0.55 + dz))
            s.notes["moving"].append(nm)
            # the cylinder and its slide bars
            add(cyl(0.27, 0.72, (sx * 0.98, 2.35, 0.72), PAINT, rot=(R90, 0, 0), verts=22, bevel=0.02), cyl(0.29, 0.05, (sx * 0.98, 2.72, 0.72), BRASS, rot=(R90, 0, 0), verts=22), cyl(0.29, 0.05, (sx * 0.98, 1.98, 0.72), GALV, rot=(R90, 0, 0), verts=22), cyl(0.17, 0.60, (sx * 0.92, 2.35, 1.06), PAINT, rot=(R90, 0, 0), verts=18))
            add(box((0.05, 0.98, 0.05), (sx * 0.98, 1.48, 0.86), CHROME, bevel=0.0), box((0.05, 0.98, 0.05), (sx * 0.98, 1.48, 0.60), CHROME, bevel=0.0), cyl(0.028, 1.2, (sx * 0.98, 1.6, 0.72), CHROME, rot=(R90, 0, 0), verts=8), box((0.12, 0.20, 0.22), (sx * 0.98, 1.30, 0.72), GALV, bevel=0.0))
    # ---- the boiler with its water on its back
    add(spin([(0.0, 3.02), (0.40, 3.02), (0.58, 2.98), (0.62, 2.92), (0.62, 1.30)], SOOT, axis="y", at=(0, 0, 1.98), steps=n, smooth=40))
    add(spin([(0.62, 2.32), (0.56, 2.32), (0.56, -1.7)], PAINT, axis="y", at=(0, 0, 1.98), steps=n, smooth=40))
    tk = [Vector((q[0], 0, q[1])) for q in rounded([(-0.66, 1.62), (-0.92, 1.70), (-0.96, 2.30), (-0.66, 2.74), (0.0, 2.86), (0.66, 2.74), (0.96, 2.30), (0.92, 1.70), (0.66, 1.62)], 0.12, 1 if s.plain else 3)]
    o = hull([[Vector((v.x * k_, y, 2.2 + (v.z - 2.2) * k_)) for v in tk] for y, k_ in ((-1.32, 0.975), (-1.28, 1.0), (1.98, 1.0), (2.02, 0.975))], PAINT, "Saddle", 45)
    stripe(o, [((0, -1.12, 0), (0, 1, 0)), ((0, -1.07, 0), (0, 1, 0)), ((0, 1.82, 0), (0, 1, 0)), ((0, 1.77, 0), (0, 1, 0)), ((0, 0, 1.84), (0, 0, 1)), ((0, 0, 1.89), (0, 0, 1)), ((0, 0, 2.36), (0, 0, 1)), ((0, 0, 2.41), (0, 0, 1))],
           lambda c, nn: BRASS if -1.12 < c.y < 1.82 and 1.84 < c.z < 2.41 and abs(nn.x) > 0.5 and (c.y < -1.07 or c.y > 1.77 or c.z < 1.89 or c.z > 2.36) else None)
    add(o)
    for sx in (1, -1):
        x = lambda yy, zz: sx * lerp(0.92, 0.96, min(max((zz - 1.70) / 0.6, 0), 1))
        flat_words(s, "OLD PIVOTER", (sx * (1.02 if s.plain else 0.955), 0.35, 2.125), 0.30, BRASS, "x" if sx > 0 else "-x", far=True, turn=0.0)
    # chimney, dome, bell, lamp, the door in its face
    add(spin([(0.24, 2.44), (0.19, 2.56), (0.17, 2.70), (0.185, 3.30), (0.24, 3.36), (0.25, 3.44), (0.20, 3.46), (0.16, 3.40), (0.15, 2.8), (0.0, 2.8)], SOOT, axis="z", at=(0, 2.55, 0), steps=n, smooth=45))
    s.small("Body", spin([(0.252, 3.36), (0.262, 3.40), (0.252, 3.44)], BRASS, axis="z", at=(0, 2.55, 0), steps=n, smooth=60))
    add(spin([(0.30, 2.74), (0.25, 2.86), (0.25, 3.06), (0.20, 3.20), (0.10, 3.28), (0.0, 3.30)], BRASS, axis="z", at=(0, 0.75, 0), steps=n, smooth=60))
    s.notes["pipes"] = [[0.0, 3.5, -2.55], [0.95, 0.75, -2.8]]
    if not s.plain:
        add(spin([(0.0, 0.10), (0.36, 0.09), (0.42, 0.04), (0.42, 0.0)], SOOT, axis="y", at=(0, 3.0, 1.98), steps=28, smooth=40), box((0.80, 0.03, 0.06), (0, 3.11, 1.90), GALV, bevel=0.0), box((0.80, 0.03, 0.06), (0, 3.11, 2.08), GALV, bevel=0.0), cyl(0.05, 0.10, (0, 3.13, 1.98), BRASS, rot=(R90, 0, 0), verts=12),
            sweep([(0, 3.17, 1.98), (0.16, 3.18, 2.10)], 0.03, 0.03, CHROME, bev=0.0), sweep([(0, 3.19, 1.98), (-0.10, 3.20, 1.80)], 0.03, 0.03, CHROME, bev=0.0))
        add(cyl(0.14, 0.02, (0, 3.115, 2.28) if False else (0, 3.02, 2.50), BRASS, rot=(R90, 0, 0), verts=20))
        flat_words(s, "1", (0, 3.032, 2.50), 0.18, REDM, "y")
        lens(s, "Headlamp", 0.0, 3.02, 2.86, 0.13, 1.0, HEAD, BRASS)
        s.add("Headlamp", spin([(0.0, -0.26), (0.10, -0.24), (0.15, -0.14), (0.15, -0.04)], SOOT, axis="y", at=(0, 3.02, 2.86), steps=18, smooth=50), box((0.12, 0.16, 0.10), (0, 2.90, 2.68), SOOT, bevel=0.0))
        s.hinge["Headlamp"] = Vector((0, 2.9, 2.68))
        s.add("Bell", spin([(0.0, 0.03), (0.05, 0.02), (0.075, -0.02), (0.09, -0.10), (0.125, -0.17), (0.115, -0.175), (0.08, -0.11), (0.0, -0.02)], BRASS, axis="z", at=(0, 1.62, 3.16), steps=20, smooth=40), tube(curve([(-0.17, 1.62, 2.80), (-0.17, 1.62, 3.20), (0.17, 1.62, 3.20), (0.17, 1.62, 2.80)], 4), 0.016, IRON, n=6))
        s.hinge["Bell"] = Vector((0, 1.62, 3.2))
        for y, b in ((-0.95, 0.0), (-0.75, 0.0)):
            add(cyl(0.035, 0.22, (0.10 if y < -0.8 else -0.10, y + 0.02, 2.92), BRASS, verts=10), sphere(0.045, (0.10 if y < -0.8 else -0.10, y + 0.02, 3.04), BRASS, segs=10, rings=6))
        for sx in (1, -1):
            add(tube(curve([(sx * 0.60, 2.9, 2.44), (sx * 0.78, 2.6, 2.50), (sx * 1.02, 1.9, 2.52), (sx * 1.02, -1.2, 2.52)], 4), 0.018, BRASS, n=7))
            add(tube(curve([(sx * 0.70, 2.1, 1.56), (sx * 0.76, 1.6, 1.52), (sx * 0.76, -1.2, 1.52)], 3), 0.028, COPPER, n=7), tube(curve([(sx * 0.60, 2.55, 1.60), (sx * 0.88, 2.5, 1.45), (sx * 0.92, 2.36, 1.20)], 4), 0.075, COPPER, n=9))
            add(box((0.40, 0.62, 0.30), (sx * 0.98, 0.3, 1.40), PAINT, bevel=0.03, segments=1), box((0.36, 0.02, 0.24), (sx * 0.98, 0.622, 1.40), BRASS, bevel=0.0))
    # ---- the cab
    c0, c1, T = -3.1, -1.55, 3.10
    for sx in (1, -1):
        lo, hi = (1.12, 1.17) if sx > 0 else (-1.17, -1.12)
        o = prism(rounded([(c0 + 0.45, 1.24), (c1, 1.24), (c1, T), (c0 + 0.45, T), (c0 + 0.45, 2.75), (c0 + 0.95, 2.62), (c0 + 0.95, 2.05), (c0 + 0.45, 1.98)], 0.10, 1 if s.plain else 3), "x", lo, hi, PAINT)
        add(o)
        s.small("Body", box((0.056, 0.05, 1.86), (sx * 1.145, c0 + 0.46, 2.17), BRASS, bevel=0.0))
        for y in (c0 + 0.05,):
            bar(s, "Body", [(sx * 1.10, y, 1.24), (sx * 1.10, y, T + 0.05)], 0.025, BRASS, 8, True)
        s.small("Body", box((0.30, 0.44, 0.03), (sx * 1.12, c0 + 0.24, 0.52), DECKM, bevel=0.0), box((0.30, 0.44, 0.03), (sx * 1.12, c0 + 0.24, 0.86), DECKM, bevel=0.0), box((0.02, 0.46, 0.72), (sx * 0.96, c0 + 0.24, 0.84), PAINT2, bevel=0.0))
    ar = arch_line(1.17, T, 3.42, 4 if s.plain else 8)
    wall(s, "y", c1 - 0.05, c1, [(-1.17, 1.24), (1.17, 1.24)] + ar[::-1], PAINT, [([(q * x, z) for x, z in ((0.34, 2.93), (0.70, 2.80), (0.98, 2.36), (1.00, 1.98), (1.09, 1.98), (1.09, 3.03), (0.70, 3.22), (0.34, 3.29))][::q], "PaneF%d" % (q + 1)) for q in (1, -1)], BRASS, CREAM_, -1.0, r=0.0, seal=0.03, proud=0.015)
    roofing_(s, "Body", [(c0 - 0.14, arch_line(1.32, T + 0.01, 3.50, 4 if s.plain else 10)), (c1 + 0.16, arch_line(1.32, T + 0.01, 3.50, 4 if s.plain else 10))], SOOT, CREAM_, 0.045)
    add(box((2.30, 0.05, 0.86), (0, c0 + 0.02, 1.66), PAINT, bevel=0.0), box((2.2, 0.50, 0.70), (0, c0 + 0.28, 1.60), SOOT, bevel=0.0))
    if not s.plain:
        rnd = random.Random(3)
        for i in range(70):
            r = rnd.uniform(0.05, 0.10)
            b = sphere(r, (rnd.uniform(-1.0, 1.0), c0 + rnd.uniform(0.08, 0.48), 1.95 + rnd.uniform(0.0, 0.10)), HAZARD, segs=6, rings=4, rot=(rnd.random() * 3, rnd.random() * 3, 0))
            for p in b.data.polygons:
                p.use_smooth = False
            add(b)
        # the backhead: a fire door, gauges, a forest of brass
        add(spin([(0.56, 0.0), (0.56, -0.12), (0.50, -0.16), (0.0, -0.18)], SOOT, axis="y", at=(0, c1 - 0.04, 1.98), steps=26, smooth=40), box((0.34, 0.04, 0.24), (0, c1 - 0.24, 1.78), IRON, bevel=0.01, segments=1), box((0.26, 0.02, 0.08), (0, c1 - 0.262, 1.78), FIRE2, bevel=0.0))
        for i, (x, z) in enumerate(((-0.30, 2.62), (0.0, 2.70), (0.30, 2.62))):
            add(spin([(0.10, 0.0), (0.10, -0.03), (0.088, -0.035), (0.085, -0.02), (0.0, -0.02)], BRASS, axis="y", at=(x, c1 - 0.08, z), steps=18, smooth=40), spin([(0.084, -0.022), (0.0, -0.022)], PAPER, axis="y", at=(x, c1 - 0.08, z), steps=16), box((0.01, 0.004, 0.07), (x, c1 - 0.106, z + 0.02), REDM, bevel=0.0, rot=(0, 0.6 - i * 0.7, 0)))
        for x in (-0.45, 0.45):
            add(cyl(0.02, 0.34, (x, c1 - 0.22, 2.12), CHROME, verts=8), cyl(0.034, 0.05, (x, c1 - 0.22, 2.30), BRASS, verts=8), cyl(0.034, 0.05, (x, c1 - 0.22, 1.94), BRASS, verts=8))
        add(sweep([(0.0, c1 - 0.24, 2.36), (-0.34, c1 - 0.28, 2.44)], 0.04, 0.03, CHROME, bev=0.2), tube([(0.80, c1 - 0.3, 1.24), (0.86, c1 - 0.62, 2.12)], 0.022, CHROME, n=7), sphere(0.035, (0.86, c1 - 0.62, 2.14), BRASS, segs=8, rings=6))
        for i in range(5):
            x = -0.40 + i * 0.2
            add(cyl(0.012, 0.12, (x, c1 - 0.14, 2.47), BRASS, rot=(R90, 0, 0), verts=6), tube([(x + 0.045 * math.cos(2 * pi * k / 10), c1 - 0.20, 2.47 + 0.045 * math.sin(2 * pi * k / 10)) for k in range(10)], 0.007, REDM, n=4, closed=True, up=Vector((0, 1, 0))))
        add(box((2.2, 1.0, 0.02), (0, -2.1, 1.255), FLOORS[1], bevel=0.0))
    # ---- buffer beams, buffers, hooks, steps
    for sg, y in ((1, 3.12), (-1, -3.32)):
        add(prism([(-1.24, 0.78), (1.24, 0.78), (1.24, 1.22), (-1.24, 1.22)], "y", y - 0.05, y + 0.05, PAINT2))
        for sx in (1, -1):
            add(spin([(0.13, 0.0), (0.11, 0.20), (0.055, 0.21), (0.055, 0.34), (0.20, 0.36), (0.19, 0.40), (0.0, 0.42)], SOOT if sg > 0 else SOOT, axis="y", at=(sx * 0.86, y + sg * 0.05, 1.0), steps=8 if s.plain else 20, sx=sg, smooth=40))
        s.small("Body", box((0.14, 0.20, 0.12), (0, y + sg * 0.10, 0.98), IRON, bevel=0.02, segments=1), tube(curve([(0.0, y + sg * 0.20, 1.04), (0.0, y + sg * 0.30, 0.98), (0.0, y + sg * 0.28, 0.62), (0.0, y + sg * 0.20, 0.60)], 3), 0.022, IRON, n=6))
        rivets(s, "Body", row((-1.18, y + sg * 0.05, 1.17), (1.18, y + sg * 0.05, 1.17), 18) + row((-1.18, y + sg * 0.05, 0.83), (1.18, y + sg * 0.05, 0.83), 18), (0, sg, 0), PAINT2)
    s.seat(-0.78, -2.25, 2.10)
    s.notes["seats"] = [[-0.78, 2.10, 2.25], [0.78, 2.10, 2.25]]
    s.box((0, -0.1, 0.92), (2.4, 6.6, 0.62))
    s.box((0, 0.8, 2.05), (1.9, 4.4, 1.62))
    s.box((0, 2.55, 3.0), (0.4, 0.4, 0.9))
    s.box((0, 0.75, 3.05), (0.5, 0.5, 0.5))
    for sx in (1, -1):
        s.box((sx * 1.15, -1.90, 2.17), (0.08, 0.72, 1.86))
        s.box((sx * 0.98, 2.35, 0.85), (0.56, 0.80, 0.8))
    s.box((0, -1.58, 2.3), (2.3, 0.08, 2.1))
    s.box((0, c0 + 0.28, 1.65), (2.3, 0.56, 0.86))
    s.box((0, (c0 + c1) / 2, 3.32), (2.6, 1.86, 0.30))
    s.notes.update(l=7.3, w=2.6, wr=0.55, front=-1.15, rear=1.05, body=2.9, roof=3.5)
    s.notes["loose"] = {"Headlamp": [6.0, 9.0], "Bell": [6.0, 9.0]}


FIRE2 = mat("RailFire", "#FF7A1E", 0.6, emit="#FF7A1E")

if __name__ == "__main__":
    run({"rail_tank": tank, "rail_hopper": hopper, "rail_flat": flat, "rail_railcar": railcar, "rail_steam": steam})
