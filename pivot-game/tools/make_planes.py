"""Everything that flies over Fragile Movers, modelled part by part (plane_kit.py): the job's twin-boom
freighter, a little high-wing, a stunt biplane, a business jet, airliners, a flying boat, helicopters, a
four-engined cargo plane, balloons and the company's airship.

    cd pivot-game/tools; ONLY=air_prop blender -b --python make_planes.py     (-> tools/car_raw)
    cd ../godot; ONLY=air_prop godot --headless --script ../tools/car_bake.gd  (-> assets/cars/air_prop.res)

+y is ahead, z up, the wheels stand on z = 0. Everything is built twice: whole, and plain for far away.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from plane_kit import *  # noqa: E402,F401,F403
from quick_kit import bake, box, cyl, sphere, join as kit_join  # noqa: E402
from plane_kit import _along, lerp, tone, solid, cover, on_fin, on_wing  # noqa: E402

pi = math.pi


# ---------------------------------------------------------------- bits more than one of them has

def pod(s, part, x, material, on_far=True, **k):
    """A streamlined body beside the middle (a nacelle, a boom, a float)."""
    if s.plain and not on_far:
        return None
    t = Tube(**k)
    o = s.look(t).mesh(0.0, material)
    o.data.transform(Matrix.Translation((x, 0, 0)))
    s.add(part, o)
    return t


def yoke(s, x, y, z, w=0.36, m=None):
    """The pilot's wheel, on a column from the panel (the left one turns)."""
    if s.plain:
        return
    m = m or TRIM
    bits = [tube([(-w / 2, 0.0, 0.10), (-w / 2, 0.0, -0.03), (-w * 0.28, 0.0, -0.075), (w * 0.28, 0.0, -0.075), (w / 2, 0.0, -0.03), (w / 2, 0.0, 0.10)], 0.021, m),
            box((0.12, 0.04, 0.07), (0, 0.0, -0.05), m, bevel=0.012, segments=1),
            box((0.03, 0.02, 0.03), (-w / 2, -0.02, 0.1), AIR_RED, bevel=0.004, segments=1)]
    if x < 0:
        o = kit_join(bits, "SteeringWheel")
        # (drawn standing up facing back; the game turns it round its own upright, so it lies on its back)
        o.data.transform(Matrix.Rotation(-R90, 4, "X"))
        o.rotation_euler = (R90, 0, 0)
        o.location = (x, y, z)
        s.parts["SteeringWheel"] = [o]
        s.hinge["SteeringWheel"] = None
        s.notes["moving"].append("SteeringWheel")
    else:
        for b in bits:
            s.add("Body", moved(b, (x, y, z)))
    s.add("Body", tube([(x, y, z - 0.05), (x, y + 0.32, z - 0.07)], 0.018, STEEL))


def dials(s, x0, x1, z0, z1, y, n, on="Body", face=None, tilt=0.0):
    """Round instruments in a row or two, in the plane y (seen from behind)."""
    if s.plain:
        return
    rows = max(1, int(round((z1 - z0) / ((x1 - x0) / n))))
    r = min((x1 - x0) / n, (z1 - z0) / rows) * 0.42
    for i in range(n):
        for j in range(rows):
            x, z = lerp(x0, x1, (i + 0.5) / n), lerp(z0, z1, (j + 0.5) / rows)
            s.add(on, spin([(r * 1.12, 0.0), (r * 1.12, -0.012), (r, -0.014), (r * 0.97, -0.006), (0.0, -0.006)], TRIM, axis="y", at=(x, y, z), steps=14, smooth=40))
            s.add(on, spin([(r * 0.95, -0.0075), (0.0, -0.0075)], BLACK, axis="y", at=(x, y, z), steps=14))
            a = (i * 2.4 + j * 1.7) % 6.28
            s.add(on, sweep([(x - math.cos(a) * r * 0.2, y - 0.010, z - math.sin(a) * r * 0.2), (x + math.cos(a) * r * 0.75, y - 0.010, z + math.sin(a) * r * 0.75)], r * 0.12, 0.003,
                            AIR_WHITE if (i + j) % 3 else AIR_YELLOW, up=Vector((0, 1, 0)), bev=0.0))
            for k in range(6):
                q = 2 * pi * k / 6
                s.add(on, box((r * 0.1, 0.003, r * 0.1), (x + math.cos(q) * r * 0.78, y - 0.009, z + math.sin(q) * r * 0.78), AIR_WHITE, bevel=0.0))


def screens(s, xs, y, z, w=0.34, h=0.26, on="Body", colours=None):
    """Glass-cockpit screens facing back: a frame, and a picture (sky and ground, or a map)."""
    if s.plain:
        return
    for i, x in enumerate(xs):
        s.add(on, box((w + 0.05, 0.03, h + 0.05), (x, y, z), TRIM, bevel=0.012, segments=1))
        if i % 2 == 0:
            s.add(on, box((w, 0.004, h * 0.5), (x, y - 0.017, z + h * 0.25), SKYSCR, bevel=0.0))
            s.add(on, box((w, 0.004, h * 0.5), (x, y - 0.017, z - h * 0.25), GROUNDSCR, bevel=0.0))
            s.add(on, box((w * 0.5, 0.004, 0.008), (x, y - 0.020, z), AIR_WHITE, bevel=0.0))
            for k in (-1, 1):
                s.add(on, box((w * 0.2, 0.004, 0.005), (x, y - 0.020, z + k * h * 0.2), AIR_WHITE, bevel=0.0))
        else:
            s.add(on, box((w, 0.004, h), (x, y - 0.017, z), BLACK, bevel=0.0))
            s.add(on, tube([(x + math.cos(2 * pi * k / 16) * h * 0.4, y - 0.020, z - h * 0.1 + math.sin(2 * pi * k / 16) * h * 0.4) for k in range(16)], 0.003, SCREEN, n=4, closed=True, up=Vector((0, 1, 0))))
            s.add(on, sweep([(x, y - 0.020, z - h * 0.35), (x + w * 0.12, y - 0.020, z + h * 0.15), (x - w * 0.1, y - 0.020, z + h * 0.42)], 0.008, 0.003, AIR_YELLOW, up=Vector((0, 1, 0)), bev=0.0))


def pilots(s, x, y, z, w=0.5, m=None, m2=None, rows=(), belts=True, h=0.66):
    """Two seats at the front (hips at z), and the rest: rows = [(y, [x, ...], z)]."""
    for sx in (-1, 1):
        s.seat(sx * x, y, z)
        if not s.plain:
            s.add("Body", *seat(sx * x, y + 0.2, z, w=w, h=h, mat_=m or SEAT, mat2=m2 or SEAT2))
            if belts:
                for e in (-1, 1):
                    s.add("Body", sweep([(sx * x + e * w * 0.2, y - 0.17, z + 0.02), (sx * x + e * w * 0.17, y - 0.245, z + 0.42)], 0.045, 0.006, AIR_GREY, bev=0.0, up=Vector((0, 1, 0))))
    for yy, xs, zz in rows:
        for xx in xs:
            s.seat(xx, yy, zz)
            if not s.plain:
                s.add("Body", *seat(xx, yy + 0.2, zz, w=w, h=h, mat_=m or SEAT, mat2=m2 or SEAT2))


def nav(s, part, span, y, z, left=NAV_RED, right=NAV_GREEN, r=0.05, joined=False):
    """Red on the left wingtip, green on the right."""
    s.lamp(part + ("" if joined else "L"), -span, y, z, left, r)
    s.lamp(part + ("" if joined else "R"), span, y, z, right, r)


def beacon(s, x, y, z, part="Body", r=0.07, m=None):
    """The red light on top (it flashes while an engine runs)."""
    if s.plain:
        s.add(part, box((r * 2, r * 2, r * 1.6), (x, y, z + r * 0.5), m or BEACON, bevel=0.0))
        return
    s.add(part, spin([(r * 1.15, -0.01), (r * 1.15, 0.018), (r * 0.98, 0.022)], STEEL, axis="z", at=(x, y, z), steps=14))
    s.add(part, sphere(r, (x, y, z + 0.02), m or BEACON, scale=(1, 1, 1.15), segs=12, rings=8))


def aerial(s, x, y, z, h=0.28, on="Body"):
    s.small(on, foil([(z, y + 0.10, 0.2, x, 0.12), (z + h, y - h * 0.45, 0.09, x, 0.10)], AIR_WHITE, fin=True))


BEACON = mat("SirenRed", "#FF2020", 0.2, emit="#FF2020")
STROBE = mat("SirenBlue", "#FFFFFF", 0.2, emit="#FFFFFF")
SKYSCR = mat("ScreenSky", "#3E9BE8", 0.3, emit="#3E9BE8")
GROUNDSCR = mat("ScreenGround", "#9C6A2E", 0.3, emit="#9C6A2E")


# ---------------------------------------------------------------- the job's freighter: two engines, two booms, a ramp

def freighter(s):
    tone(PAINT, "#F3F2EC")
    tone(PAINT2, "#2E5AAC")
    hy0, hy1, fl = -4.6, 4.8, 1.25          # the hold, front and back, and its floor
    t, body = s.tube(thick=0.05, lining=CABIN, y0=-7.35, y1=7.45,
                     wid=[(-7.35, 1.30), (-4.6, 1.5), (4.8, 1.5), (7.45, 1.46)],
                     bot=[(-7.35, 3.46), (-6.8, 3.36), (-5.75, 2.24), (-4.7, 1.10), (-4.45, 1.0), (4.9, 1.0), (7.45, 1.02)],
                     top=[(-7.35, 3.86), (-4.0, 3.9), (5.0, 3.9), (7.45, 3.66)], pw=[(-7.35, 5.0), (-4.6, 7.0), (4.4, 7.0), (6.2, 3.6), (7.45, 2.5)],
                     nose=(2.45, 1.95), tail=(0.55, 3.66), step=0.22, keys=[-4.6, 4.8], n=20)
    if not s.plain:
        # the way in, over the ramp
        cut(body, prism([(-4.60, 0.4), (-4.60, 1.27), (-6.62, 3.50), (-7.0, 3.30), (-7.0, 0.4)], "x", -1.375, 1.375))
        repaint(body, CUT, AIR_GREY)
    else:
        s.add("Body", solid([(-1.37, -4.66, 1.1), (1.37, -4.66, 1.1), (1.37, -6.6, 3.2), (-1.37, -6.6, 3.2)], [(0, 1, 2, 3)], AIR_DARK, out=False))
    # what's painted: a grey belly, the stripe with a thin green one under it
    stripe(body, [((0, 0, 1.36), (0, 0, 1))], lambda c, n: AIR_GREY if c.z < 1.36 and n.z < 0.6 and c.y > -4.7 else None)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        s.mark(t, [(-5.50, 2.10), (6.6, 2.10), (7.02, 2.38), (-5.76, 2.38)], PAINT2, "x", sp)
        s.mark(t, [(-5.42, 2.00), (6.5, 2.00), (6.58, 2.055), (-5.47, 2.055)], GREENLINE, "x", sp, far=False)
    s.words(t, "FRAGILE AIR", 0.1, 2.72, 0.62, PAINT2, out=0.007)
    if not s.plain:
        # windows: two big ones in front, two at each side, one in the roof over each pilot
        for sx in (1, -1):
            front = [(sx * 0.055, 2.66), (sx * 1.02, 2.66), (sx * 0.86, 3.36), (sx * 0.055, 3.48)]
            s.window(t, body, front, "PaneF" + ("R" if sx > 0 else "L"), "y", (5.4, 9.0), corner=0.09)
            sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
            s.window(t, body, [(5.72, 2.62), (6.62, 2.62), (6.28, 3.36), (5.72, 3.42)], "PaneS" + ("R" if sx > 0 else "L"), "x", sp, corner=0.1)
            s.window(t, body, [(5.02, 2.62), (5.62, 2.62), (5.62, 3.42), (5.02, 3.42)], "PaneT" + ("R" if sx > 0 else "L"), "x", sp, corner=0.1)
            # round ones along the hold
            for i, y in enumerate((3.4, 1.8, 0.2, -1.4, -3.0)):
                r = 0.2
                p = [(y + r * math.cos(2 * pi * k / 14), 3.32 + r * math.sin(2 * pi * k / 14)) for k in range(14)]
                s.window(t, body, p, "PaneH%d%s" % (i, "R" if sx > 0 else "L"), "x", sp, corner=0.0, seal=0.04, sealmat=STEEL)
        for y in (4.8, 2.6, 1.0, -0.6, -2.2, -4.45):
            s.line(t, y)
    else:
        for sx in (1, -1):
            s.mark(t, [(sx * 0.055, 2.66), (sx * 1.06, 2.66), (sx * 1.0, 3.40), (sx * 0.055, 3.50)], GLASS, "y", (5.4, 9.0))
            s.mark(t, [(5.02, 2.62), (6.62, 2.62), (6.28, 3.36), (5.02, 3.42)], GLASS, "x", (0.0, 9.0) if sx > 0 else (-9.0, 0.0))
        s.ports(t, (3.4, 1.8, 0.2, -1.4, -3.0), 3.32, 0.4, 0.4)
    # the pilots' doors
    for sx in (1, -1):
        s.door_line(t, [(4.98, 1.40), (6.3, 1.40), (6.3, 2.0), (4.98, 2.0)], sx, handle=True)
        s.small("Body", box((0.10, 0.5, 0.035), (sx * 1.56, 5.6, 1.02), STEEL, bevel=0.01, segments=1))
    if not s.plain:
        freighter_hold(s, t, hy0, hy1, fl)
        freighter_cockpit(s, t)
    # the wing goes right over the top
    wst = [(0.0, 2.25, 2.75, 4.12, 0.155), (3.7, 2.25, 2.75, 4.12, 0.155), (10.2, 1.62, 1.62, 4.36, 0.12)]

    def tips(o):
        stripe(o, [((9.3, 0, 0), (1, 0, 0))], lambda c, n: AIR_RED if c.x > 9.3 else None)
    s.wing("Wing", wst, PAINT, hinge=0.74, moving=[(1.6, 3.1, None), (4.3, 6.9, None), (7.0, 9.9, "Aileron")], tip=0.42, paint=tips)
    nav(s, "Wing", 10.55, 1.0, 4.385)
    # it sits in a fairing
    s.small("Body", pod_at(Tube(-1.35, 3.0, wid=[(-1.35, 0.5), (0.8, 1.05), (3.0, 0.6)], bot=3.875, top=[(-1.35, 3.95), (0.9, 4.36), (3.0, 4.0)], pw=2.6, nose=(0.9, 3.9), tail=(1.4, 3.89), step=0.3, n=10), PAINT))
    beacon(s, 0, 0.6, 4.36)
    for sx, tag in ((1, "R"), (-1, "L")):
        x = sx * 3.7
        # the engine in its cowl, and the boom that starts behind it
        n = 10 if s.plain else 30
        cowl = [(0.40, 3.56), (0.47, 3.62), (0.555, 3.55), (0.61, 3.30), (0.625, 2.9), (0.60, 2.45)]
        s.add("Body", spin([(r, y) for r, y in cowl], AIR_RED, axis="y", at=(x, 0, 3.70), steps=n, smooth=60))
        s.add("Body", spin([(0.41, 3.56), (0.42, 3.1), (0.0, 3.1)], BLACK, axis="y", at=(x, 0, 3.70), steps=n))
        s.radial("Body", x, 3.42, 3.70, 0.43)
        s.small("Body", spin([(0.605, 2.5), (0.635, 2.44), (0.62, 2.3)], STEEL, axis="y", at=(x, 0, 3.70), steps=n, smooth=60))
        # (gills round the back of it)
        if not s.plain:
            for k in range(14):
                a = 2 * pi * (k + 0.5) / 14
                g = box((0.19, 0.30, 0.012), (0, 2.36, 0.635), AIR_RED, bevel=0.0, rot=(math.radians(-7), 0, 0))
                s.add("Body", moved(turned(g, a), (x, 0, 3.70)))
        pod(s, "Body", x, PAINT, y0=-9.15, y1=2.75, wid=[(-9.15, 0.10), (-6.5, 0.17), (-2.0, 0.33), (1.2, 0.52), (2.75, 0.56)],
            bot=[(-9.15, 3.62), (-6.0, 3.50), (-1.6, 3.28), (1.2, 3.12), (2.75, 3.14)], top=[(-9.15, 3.86), (-6.0, 3.98), (-1.6, 4.06), (1.6, 4.18), (2.75, 4.26)],
            pw=2.3, nose=(0.3, 3.7), tail=(0.5, 3.74), step=0.5, n=12)
        s.small("Body", box((0.42, 1.0, 0.24), (x, 2.0, 3.06), PAINT, bevel=0.1), box((0.34, 0.03, 0.15), (x, 2.51, 3.05), BLACK, bevel=0.0))      # (its oil cooler)
        for e in (-1, 1):
            s.small("Body", tube([(x + e * 0.50, 1.9, 3.36), (x + e * 0.62, 1.55, 3.30), (x + e * 0.63, 1.15, 3.28)], 0.055, STEEL, n=8))   # exhausts
            s.notes["pipes"].append([x + e * 0.63, 3.28, -1.1])
        s.prop("Prop" + tag, x, 3.68, 3.70, 1.42, blades=3, chord=0.24, colour=AIR_RED, spinner=0.23, long=0.42, way=sx)
        # fin and rudder on the end of the boom
        fst = [(2.95, -7.55, 1.25, x, 0.09), (3.75, -7.10, 1.95, x, 0.10), (5.25, -7.75, 1.35, x, 0.09)]
        s.wing("Fin" + tag, fst, AIR_RED, hinge=0.62, moving=[(3.05, 5.2, "Rudder" + tag)], tip=0.34, fin=True)
        for sd in (1, -1):
            s.words(t, "FM-AIR", -7.98, 4.45, 0.31, AIR_WHITE, sides=(sd,), on="Fin" + tag, x=on_fin(fst, sd), far=False)
        s.child.pop("Rudder" + tag, None)
        s.child["Rudder" + tag] = "Fin" + tag
        # the main wheel under a fat fairing at the side
        pod(s, "Body", sx * 1.88, PAINT, y0=-2.6, y1=0.95, wid=[(-2.6, 0.25), (-0.9, 0.40), (0.95, 0.30)], bot=[(-2.6, 1.05), (-0.9, 0.78), (0.95, 0.95)],
            top=[(-2.6, 1.45), (-0.9, 1.72), (0.95, 1.5)], pw=2.8, nose=(0.9, 1.2), tail=(1.5, 1.35), step=0.24, n=12)
        s.leg("Gear%d" % (1 if sx < 0 else 2), sx * 1.95, -0.9, 0.45, 1.2, wide=0.30, strut=0.07)
        # a strut from there up to the wing
        s.add("Body", strut((sx * 1.95, -0.55, 1.45), (sx * 5.2, 0.55, 4.08), 0.09, 0.26, PAINT))
        s.small("Body", *lamp_in(s, sx * 2.35, 2.24, 4.12))
    # the tailplane joins the booms
    s.wing("Tail", [(0.0, -7.35, 1.55, 3.80, 0.10), (3.7, -7.35, 1.55, 3.80, 0.10)], PAINT, hinge=0.66, moving=[(0.25, 3.45, "Elevator")])
    s.lamp("Body", 0, -8.86, 3.80, NAV_WHITE, 0.05)
    s.leg("Gear0", 0.0, 5.7, 0.45, 1.3, wide=0.30, steer=True, strut=0.07)
    s.small("Body", box((0.62, 1.2, 0.02), (0, 5.7, 1.005), BLACK, bevel=0.0))
    aerial(s, 0, 4.2, 3.88)
    aerial(s, 0.4, 3.4, 3.87, 0.2)
    # what you bump into (the hold's a real box you can stand in)
    zm, zl = (hy0 + hy1) / 2, hy1 - hy0
    s.box((0, zm, 1.125), (3.0, zl, 0.25))
    for sx in (1, -1):
        s.box((sx * 1.44, zm, 2.45), (0.12, zl, 2.9))
        s.box((sx * 1.44, -5.5, 3.3), (0.12, 1.8, 1.2))
        s.box((sx * 3.7, 2.55, 3.70), (1.15, 2.4, 1.15))
        s.box((sx * 3.7, -3.6, 3.72), (0.5, 10.0, 0.6))
        s.box((sx * 3.7, -8.05, 4.25), (0.18, 1.7, 2.7))
        s.box((sx * 1.78, -0.8, 1.25), (0.8, 3.2, 0.85))
    s.box((0, zm, 3.84), (3.0, zl, 0.12))
    s.box((0, 5.72, 2.45), (3.0, 1.9, 2.9))
    s.box((0, 7.0, 1.85), (2.5, 0.8, 1.6))
    s.box((0, -5.9, 3.70), (2.8, 2.7, 0.36))
    s.box((0, -8.1, 3.80), (7.4, 1.5, 0.16))
    s.box((0, 0.9, 4.14), (21.2, 2.2, 0.28))
    s.notes.update(l=16.6, w=21.2, wr=0.45, front=-5.7, rear=0.9, body=3.9, roof=4.3)
    s.notes["loose"] = {"WingL": [11.0, 260.0], "WingR": [11.0, 260.0], "PropL": [5.0, 60.0], "PropR": [5.0, 60.0], "FinL": [6.5, 40.0], "FinR": [6.5, 40.0],
                        "TailL": [8.0, 50.0], "TailR": [8.0, 50.0]}


def pod_at(t, material):
    return t.mesh(0.0, material)


def strut(a, b, w, d, material):
    """A streamlined strut: w thick, d deep (front to back)."""
    n = 10
    prof = [(w / 2 * math.cos(2 * pi * i / n), d / 2 * math.sin(2 * pi * i / n)) for i in range(n)]
    return _along([Vector(a), Vector(b)], prof, material, "Strut", False, Vector((0, 1, 0)), True)


def lamp_in(s, x, y, z, r=0.11):
    """A landing light in the wing's nose."""
    if s.plain:
        return []
    s.notes.setdefault("beams", []).append([x, z, -y])
    return [spin([(r * 1.2, -0.10), (r * 1.2, 0.0), (r, 0.012)], STEEL, axis="y", at=(x, y, z), steps=14), spin([(r, 0.004), (r * 0.6, 0.02), (0.0, 0.026)], HEAD, axis="y", at=(x, y, z), steps=14, smooth=60)]


def freighter_hold(s, t, y0, y1, fl):
    """Ribs, a floor with rollers, benches of red canvas, a net, a bulkhead that says no."""
    zm, zl = (y0 + y1) / 2, y1 - y0
    add = lambda *o: s.add("Body", *o)
    add(box((2.84, zl, 0.05), (0, zm, fl - 0.025), FLOORM, bevel=0.0))
    for x in (-0.95, -0.35, 0.35, 0.95):
        add(box((0.16, zl - 0.1, 0.012), (x, zm, fl + 0.003), STEEL, bevel=0.0))
        for k in range(24):
            add(cyl(0.028, 0.13, (x, y0 + 0.25 + k * (zl - 0.5) / 23, fl - 0.012), AIR_METAL, rot=(0, R90, 0), verts=8))
    for k in range(7):
        s.hoop(t, y0 + 0.35 + k * (zl - 0.7) / 6, 0.075, 0.09, 0.06, CABIN2, a0=0.12)
    for z in (2.05, 2.75):
        for sx in (1, -1):
            add(box((0.03, zl - 0.15, 0.05), (sx * 1.415, zm, z), CABIN2, bevel=0.0))
    for sx in (1, -1):
        # the benches, folded up against the wall (nobody trips over them)
        add(box((0.05, 5.2, 0.42), (sx * 1.375, 0.2, fl + 0.72), CANVAS, bevel=0.015, segments=1))
        for k in range(6):
            add(box((0.06, 0.05, 0.5), (sx * 1.37, -2.3 + k * 1.0, fl + 0.72), AIR_GREY, bevel=0.0))
            add(box((0.02, 0.05, 0.62), (sx * 1.395, -2.3 + k * 1.0, fl + 1.24), AIR_GREY, bevel=0.0))
        # lamps along the ceiling
        for y in (3.4, 0.2, -3.0):
            add(box((0.14, 0.7, 0.03), (sx * 0.72, y, 3.80), AIR_WHITE, bevel=0.01, segments=1), box((0.10, 0.62, 0.012), (sx * 0.72, y, 3.782), LAMPON, bevel=0.0))
        # tie-down rings
        for k in range(6):
            add(tube([(sx * 1.25 + 0.04 * math.cos(a), y0 + 0.8 + k * 1.55 + 0.04 * math.sin(a), fl + 0.012) for a in [2 * pi * i / 8 for i in range(8)]], 0.008, STEEL, n=3, closed=True))
    # the bulkhead, its little door, the net over it
    b = s.within(t, 0.045, box((4, 0.05, 4), (0, y1 + 0.03, 2.4), CABIN, bevel=0.0), CABIN)
    add(b)
    add(box((0.72, 0.03, 1.72), (0.0, y1 - 0.01, fl + 0.90), CABIN2, bevel=0.012, segments=1), box((0.62, 0.02, 1.62), (0.0, y1 - 0.028, fl + 0.90), AIR_GREY, bevel=0.01, segments=1))
    add(box((0.05, 0.05, 0.12), (0.24, y1 - 0.06, fl + 0.95), STEEL, bevel=0.01, segments=1))
    add(text("NO SKYDIVING", (0.0, y1 - 0.045, fl + 1.40), 0.085, AIR_RED, rot=(R90, 0, 0), extrude=0.001), text("(WE MEAN IT)", (0.0, y1 - 0.045, fl + 1.28), 0.055, AIR_RED, rot=(R90, 0, 0), extrude=0.001))
    for k in range(5):
        for sx in (1, -1):
            add(box((0.022, 0.012, 1.9), (sx * (0.50 + k * 0.2), y1 - 0.02, fl + 1.05), NET, bevel=0.0))
    for k in range(9):
        for sx in (1, -1):
            add(box((0.88, 0.012, 0.022), (sx * 0.90, y1 - 0.024, fl + 0.12 + k * 0.23), NET, bevel=0.0))
    # a fire extinguisher, a first-aid box, the parachute that isn't one
    add(cyl(0.07, 0.36, (-1.28, y1 - 0.16, fl + 0.5), AIR_RED, verts=12, bevel=0.02), cyl(0.025, 0.08, (-1.28, y1 - 0.16, fl + 0.72), TRIM, verts=8))
    add(box((0.05, 0.34, 0.26), (1.37, y1 - 0.5, fl + 1.35), AIR_WHITE, bevel=0.015, segments=1), box((0.006, 0.05, 0.16), (1.343, y1 - 0.5, fl + 1.35), AIR_RED, bevel=0.0), box((0.006, 0.16, 0.05), (1.343, y1 - 0.5, fl + 1.35), AIR_RED, bevel=0.0))


def freighter_cockpit(s, t):
    add = lambda *o: s.add("Body", *o)
    # a floor up here, the panel under the windscreen, a pedestal between the seats
    fz = 1.80
    add(s.within(t, 0.045, box((4, 2.6, 0.05), (0, 6.1, fz - 0.03), CABIN2, bevel=0.0), CABIN2))
    pilots(s, 0.55, 5.52, 2.26, w=0.52, m=AIR_BLUE, m2=SEAT2)
    for sx in (-1, 1):
        add(box((0.36, 0.42, 0.42), (sx * 0.55, 5.46, fz + 0.12), CABIN2, bevel=0.03, segments=1))
    p = s.within(t, 0.055, prism([(6.44, 1.8), (6.40, 2.52), (6.33, 2.60), (6.98, 2.64), (7.4, 2.4), (7.4, 1.8)], "x", -1.6, 1.6), TRIM)
    add(p)
    screens(s, (-0.86, -0.42, 0.42, 0.86), 6.395, 2.30, 0.33, 0.26)
    dials(s, -0.20, 0.20, 2.14, 2.46, 6.415, 3)
    add(box((0.30, 1.0, 0.46), (0, 5.92, 2.02), TRIM, bevel=0.03, segments=1))
    for k, (x, m) in enumerate(((-0.08, AIR_RED), (-0.03, AIR_RED), (0.04, AIR_WHITE), (0.09, AIR_WHITE))):
        add(tube([(x, 6.0, 2.25), (x, 6.06 + 0.01 * k, 2.40)], 0.008, STEEL, n=6), sphere(0.024, (x, 6.06 + 0.01 * k, 2.41), m, segs=10, rings=6))
    for k in range(8):
        add(box((0.03, 0.03, 0.012), (-0.09 + (k % 4) * 0.06, 5.62 + (k // 4) * 0.07, 2.258), (AIR_YELLOW, SCREEN, AIR_RED, AIR_WHITE)[k % 4], bevel=0.0))
    yoke(s, -0.55, 6.02, 2.44)
    yoke(s, 0.55, 6.02, 2.44)
    # pedals, the panel overhead, sun visors, a fan, a mug holder with a mug
    for sx in (-1, 1):
        for e in (-0.11, 0.11):
            add(box((0.09, 0.03, 0.15), (sx * 0.55 + e, 6.36, 1.92), STEEL, bevel=0.008, segments=1, rot=(math.radians(-24), 0, 0)))
        add(box((0.42, 0.02, 0.15), (sx * 0.55, 6.12, 3.50), AIR_GREEN, bevel=0.01, segments=1, rot=(math.radians(24), 0, 0)))
    add(box((0.72, 0.72, 0.07), (0, 5.55, 3.80), TRIM, bevel=0.02, segments=1))
    for i in range(6):
        for j in range(4):
            add(box((0.028, 0.02, 0.03), (-0.27 + i * 0.108, 5.30 + j * 0.16, 3.755), (AIR_WHITE, AIR_YELLOW, AIR_WHITE, AIR_RED, SCREEN, AIR_WHITE)[(i * 2 + j * 3) % 6], bevel=0.0))
    add(cyl(0.05, 0.10, (-1.17, 5.95, 2.60), AIR_RED, verts=14, bevel=0.006), tube([(-1.12, 5.95, 2.63), (-1.075, 5.95, 2.60), (-1.12, 5.95, 2.57)], 0.009, AIR_RED, n=6))
    add(box((0.2, 0.7, 0.03), (-1.26, 5.75, 2.53), CABIN2, bevel=0.01, segments=1), box((0.2, 0.7, 0.03), (1.26, 5.75, 2.53), CABIN2, bevel=0.01, segments=1))
    add(box((0.16, 0.22, 0.008), (1.24, 5.7, 2.55), AIR_WHITE, bevel=0.0, rot=(0, 0, 0.2)))      # (the flight plan)


GREENLINE = mat("AirLime", "#3DDC84", 0.5)
FLOORM = mat("AirFloor", "#8E959D", 0.5, 0.6)
LAMPON = mat("TaxiSign", "#FFF1D0", 0.3, emit="#FFF1D0")
NET = mat("AirNet", "#3A3D44", 0.95)


# ---------------------------------------------------------------- the little high-wing everybody learns on

def light(s, reg="FM-2GO"):
    tone(PAINT, "#F4F1EA")
    tone(PAINT2, "#D23B3B")
    t, body = s.tube(thick=0.03, lining=CABIN, y0=-5.0, y1=2.62,
                     wid=[(-5.0, 0.08), (-3.0, 0.26), (-1.3, 0.56), (0.0, 0.62), (1.0, 0.60), (1.7, 0.54), (2.62, 0.45)],
                     bot=[(-5.0, 1.46), (-3.0, 1.10), (-1.3, 0.74), (0.3, 0.66), (1.7, 0.72), (2.62, 0.84)],
                     top=[(-5.0, 1.78), (-3.0, 1.82), (-1.95, 1.90), (-1.15, 2.24), (-0.6, 2.30), (0.42, 2.30), (0.72, 2.20), (1.34, 1.76), (1.7, 1.70), (2.62, 1.58)],
                     pw=[(-5.0, 2.0), (-2.5, 2.4), (-1.0, 3.8), (1.0, 3.8), (2.62, 2.8)], nose=(0.32, 1.22), tail=(0.25, 1.62), step=0.16, keys=[1.36, 0.70, -1.2], n=16)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        s.mark(t, [(2.45, 1.02), (2.45, 1.20), (0.9, 1.32), (-4.75, 1.70), (-4.75, 1.62), (0.9, 1.12)], PAINT2, "x", sp)
        s.mark(t, [(2.40, 0.93), (2.40, 0.975), (0.9, 1.07), (-4.4, 1.565), (-4.4, 1.545), (0.9, 1.03)], AIR_BLUE, "x", sp, far=False)
        s.window(t, body, [(-0.34, 1.62), (1.06, 1.62), (0.72, 2.13), (-0.34, 2.16)], "PaneD" + ("R" if sx > 0 else "L"), "x", sp, corner=0.08)
        s.window(t, body, [(-1.28, 1.66), (-0.46, 1.62), (-0.46, 2.16), (-1.02, 2.12)], "PaneB" + ("R" if sx > 0 else "L"), "x", sp, corner=0.08)
        s.door_line(t, [(-0.42, 0.80), (0.98, 0.80), (0.98, 1.58), (-0.42, 1.58)], sx)
        # the intakes beside the propeller
        c = [(sx * 0.21 + 0.10 * math.cos(2 * pi * k / 12), 1.30 + 0.075 * math.sin(2 * pi * k / 12)) for k in range(12)]
        s.mark(t, c, BLACK, "y", (2.2, 9.0), far=False)
    s.window(t, body, [(-0.51, 1.80), (0.51, 1.80), (0.43, 2.20), (-0.43, 2.20)], "PaneF", "y", (0.55, 1.6), corner=0.07, seal=0.016)
    s.window(t, body, [(-0.36, 1.98), (0.36, 1.98), (0.33, 2.19), (-0.33, 2.19)], "PaneR", "y", (-2.2, -1.05), corner=0.05)
    s.line(t, 1.52)
    s.words(t, reg, -2.75, 1.30, 0.25, AIR_BLUE, far=False)
    s.prop("Prop", 0, 2.60, 1.24, 0.98, blades=2, chord=0.17, colour=PAINT2, spinner=0.17, long=0.36)
    s.small("Body", tube([(0.2, 2.02, 0.98), (0.2, 1.98, 0.76), (0.2, 1.9, 0.68), (0.2, 1.7, 0.64)], 0.035, STEEL, n=8))
    s.notes["pipes"].append([0.2, 0.60, -1.7])
    wst = [(0.0, 0.92, 1.55, 2.35, 0.13), (2.6, 0.92, 1.55, 2.39, 0.13), (5.35, 0.72, 1.12, 2.47, 0.11)]

    def tips(o):
        stripe(o, [((4.7, 0, 0), (1, 0, 0))], lambda c, n: PAINT2 if c.x > 4.7 else None)
    s.wing("Wing", wst, PAINT, hinge=0.73, moving=[(0.72, 2.55, None), (2.65, 5.1, "Aileron")], tip=0.2, paint=tips)
    nav(s, "Wing", 5.56, 0.28, 2.475, r=0.035)
    for sx in (1, -1):
        s.add("Body", strut((sx * 0.58, 0.36, 0.86), (sx * 2.55, 0.42, 2.33), 0.05, 0.15, PAINT))
        s.leg("Gear%d" % (2 if sx > 0 else 1), sx * 1.22, -0.36, 0.23, 0.80, wide=0.15, strut=0.035, lean=(-sx * 0.72, 0.0))
        pod(s, "Body", sx * 1.22, PAINT, on_far=False, y0=-0.92, y1=0.02, wid=[(-0.92, 0.03), (-0.4, 0.115), (0.02, 0.09)], bot=[(-0.92, 0.30), (-0.4, 0.15), (0.02, 0.16)],
            top=[(-0.92, 0.36), (-0.4, 0.53), (0.02, 0.46)], pw=2.4, nose=(0.2, 0.27), tail=(0.2, 0.33), step=0.12, n=8)
    s.leg("Gear0", 0.0, 1.78, 0.20, 0.80, wide=0.14, steer=True, strut=0.032)
    pod(s, "Body", 0.0, PAINT, on_far=False, y0=1.32, y1=2.10, wid=[(1.32, 0.03), (1.75, 0.11), (2.10, 0.08)], bot=[(1.32, 0.27), (1.75, 0.13), (2.10, 0.14)],
        top=[(1.32, 0.32), (1.75, 0.46), (2.10, 0.40)], pw=2.4, nose=(0.18, 0.24), tail=(0.18, 0.29), step=0.12, n=8)
    fst = [(1.66, -3.62, 1.46, 0, 0.09), (2.95, -4.50, 0.80, 0, 0.09)]

    def red(o):
        stripe(o, [((0, 0, 2.62), (0, 0, 1))], lambda c, n: PAINT2 if c.z > 2.62 else None)
    s.wing("Fin", fst, PAINT, hinge=0.58, moving=[(1.80, 2.92, "Rudder")], tip=0.10, fin=True, paint=red)
    s.add("Body", foil([(1.70, -2.55, 1.5, 0, 0.05), (2.02, -3.78, 0.3, 0, 0.12)], PAINT, fin=True, plain=s.plain))
    s.wing("Tail", [(0.0, -4.02, 1.02, 1.62, 0.09), (1.78, -4.26, 0.74, 1.62, 0.09)], PAINT, hinge=0.56, moving=[(0.16, 1.72, "Elevator")], tip=0.12)
    beacon(s, 0, -4.86, 3.04, part="Fin", r=0.045)
    s.lamp("Body", 0, -5.0, 1.62, NAV_WHITE, 0.028)
    aerial(s, 0, -0.4, 2.36, 0.22)
    s.small("Body", *lamp_in(s, -0.95, 0.915, 2.36, 0.06))
    if not s.plain:
        s.add("Body", s.within(t, 0.028, box((2, 2.9, 0.03), (0, -0.05, 0.80), CABIN2, bevel=0.0), CABIN2))
        pilots(s, 0.29, 0.25, 1.17, w=0.44, m=SEAT, m2=SEAT2, rows=[(-0.68, [-0.29, 0.29], 1.17)], h=0.56)
        s.add("Body", s.within(t, 0.035, prism([(0.96, 0.95), (0.93, 1.58), (0.86, 1.65), (1.24, 1.715), (1.5, 1.6), (1.5, 0.95)], "x", -1, 1), TRIM))
        dials(s, -0.50, -0.06, 1.30, 1.58, 0.925, 3)
        screens(s, (0.12,), 0.925, 1.45, 0.24, 0.18)
        dials(s, 0.30, 0.50, 1.36, 1.54, 0.925, 1)
        yoke(s, -0.29, 0.70, 1.42, w=0.28)
        yoke(s, 0.29, 0.70, 1.42, w=0.28)
        for k in range(3):
            s.add("Body", tube([(-0.05 + k * 0.05, 0.94, 1.22), (-0.05 + k * 0.05, 0.84, 1.22)], 0.006, STEEL, n=6), sphere(0.017, (-0.05 + k * 0.05, 0.83, 1.22), (BLACK, AIR_RED, AIR_BLUE)[k], segs=8, rings=6))
        # a cardboard box on the back seat's shelf
        s.add("Body", box((0.40, 0.34, 0.30), (0.1, -1.28, 1.15), CARDBOARD, bevel=0.01, segments=1), box((0.41, 0.05, 0.305), (0.1, -1.28, 1.15), TAPE, bevel=0.0))
    s.box((0, 0.0, 1.45), (1.16, 2.7, 1.5))
    s.box((0, 1.98, 1.22), (0.95, 1.3, 0.85))
    s.box((0, -3.2, 1.5), (0.55, 3.7, 0.62))
    s.box((0, 0.22, 2.40), (11.0, 1.3, 0.16))
    s.box((0, -4.55, 1.62), (3.7, 0.8, 0.10))
    s.box((0, -4.6, 2.35), (0.10, 0.9, 1.3))
    s.notes.update(l=8.1, w=11.1, wr=0.23, front=-1.78, rear=0.36, body=2.3, roof=2.5)
    s.notes["loose"] = {"WingL": [8.0, 60.0], "WingR": [8.0, 60.0], "Prop": [4.0, 15.0], "Fin": [6.0, 12.0], "TailL": [6.0, 10.0], "TailR": [6.0, 10.0]}


CARDBOARD = mat("AirCardboard", "#B98A54", 0.9)
TAPE = mat("AirTape", "#E3D3A6", 0.5)


# ---------------------------------------------------------------- the stunt biplane: two open cockpits, a lot of wire

def biplane(s):
    tone(PAINT, "#C8352B")
    tone(PAINT2, "#F4E9CF")
    t, body = s.tube(thick=0.025, lining=LEATHER, y0=-4.15, y1=1.60,
                     wid=[(-4.15, 0.05), (-2.6, 0.24), (-0.9, 0.42), (0.9, 0.49), (1.60, 0.50)], bot=[(-4.15, 1.36), (-2.0, 1.02), (-0.5, 0.88), (1.60, 0.86)],
                     top=[(-4.15, 1.62), (-2.3, 1.76), (-1.85, 1.86), (-1.62, 1.75), (-0.2, 1.74), (0.5, 1.82), (1.60, 1.86)],
                     pw=[(-4.15, 2.2), (-1.0, 2.7), (0.6, 2.4), (1.60, 2.0)], nose=(0.12, 1.36), tail=(0.2, 1.5), step=0.16, keys=[-1.62], n=16)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        s.mark(t, [(1.35, 1.30), (1.35, 1.46), (-2.0, 1.50), (-4.0, 1.56), (-4.0, 1.52), (-2.0, 1.40)], PAINT2, "x", sp)
    s.words(t, "AIR CIRCUS", -2.05, 1.60, 0.15, PAINT2, far=False)
    holes = [(-1.28, 0.33, "P"), (-0.10, 0.31, "F")]
    for y, r, tag in holes:
        ring = [(r * 0.86 * math.cos(2 * pi * k / 18), y + r * 1.12 * math.sin(2 * pi * k / 18)) for k in range(18)]
        if s.plain:
            s.add("Body", patch(s.look(t), -0.012, prism(ring, "z", 1.5, 3.0), BLACK, "Far"))
            continue
        s.holes.setdefault(body.name, [body, []])[1].append(prism(ring, "z", 1.56, 3.0))
        s.add("Body", tube([(x, yy, t.over(x, yy) + 0.004) for x, yy in ring], 0.026, LEATHER, closed=True, n=8))
        # its little windscreen: three panes
        zz, yf = t.over(0, y + r * 1.12) + 0.01, y + r * 1.15
        p = [(-0.26, yf - 0.16), (-0.13, yf + 0.03), (0.13, yf + 0.03), (0.26, yf - 0.16)]
        for (xa, ya), (xb, yb) in zip(p, p[1:]):
            za, zb = t.over(xa, ya), t.over(xb, yb)
            o = solid([(xa, ya, za), (xb, yb, zb), (xb * 0.9, yb - 0.10, zz + 0.24), (xa * 0.9, ya - 0.10, zz + 0.24)], [(0, 1, 2, 3)], GLASS, "Pane", out=False)
            s.add("Pane" + tag, o)
            s.add("Body", tube([(xa, ya, za), (xa * 0.9, ya - 0.10, zz + 0.24), (xb * 0.9, yb - 0.10, zz + 0.24), (xb, yb, zb)], 0.007, CHROME, n=5))
    # the engine, bare, with a ring round it
    s.radial("Body", 0, 1.95, 1.36, 0.60, cyls=7)
    n = 10 if s.plain else 32
    s.add("Body", spin([(0.60, 1.52), (0.66, 1.62), (0.675, 1.80), (0.65, 1.96), (0.615, 1.99), (0.605, 1.93), (0.625, 1.80), (0.615, 1.62), (0.60, 1.52)], PAINT2, axis="y", at=(0, 0, 1.36), steps=n, smooth=60))
    s.prop("Prop", 0, 2.16, 1.36, 1.18, blades=2, chord=0.20, colour=AIR_METAL, spinner=0.12, long=0.22, tipmat=AIR_YELLOW)
    if not s.plain:
        for sx in (1, -1):
            s.add("Body", tube([(sx * 0.28, 1.72, 0.98), (sx * 0.34, 1.3, 0.84), (sx * 0.34, 0.5, 0.80)], 0.035, STEEL, n=8))
    s.notes["pipes"] += [[0.34, 0.80, -0.5], [-0.34, 0.80, -0.5]]
    up = [(0.0, 1.22, 1.42, 2.70, 0.10), (4.55, 1.10, 1.42, 2.82, 0.10)]
    lo = [(0.0, 0.52, 1.38, 1.00, 0.10), (4.25, 0.40, 1.38, 1.20, 0.10)]

    def rays(st):
        def f(o):
            c0 = Vector((-0.6, st[0][1] - 0.2, 0))
            ang = [math.radians(a) for a in (-24, -13.5, -5.5, 1.5, 9)]
            planes = [((c0.x, c0.y, 0), (-math.sin(a), math.cos(a), 0)) for a in ang]

            def pick(c, nn):
                a = math.atan2(c.y - c0.y, c.x - c0.x)
                k = sum(1 for q in ang if a > q)
                return PAINT2 if k % 2 == 1 else None
            stripe(o, planes, pick)
        return f
    s.wing("Wing", up, PAINT, hinge=0.76, moving=[(2.4, 4.4, "Aileron")], tip=0.34, paint=rays(up))
    s.wing("Lower", lo, PAINT, hinge=0.76, moving=[(2.2, 4.1, "Flap")], tip=0.34, paint=rays(lo))
    s.wing_words(lo, "PIVOT", 0.0, -0.18, 1.0, AIR_DARK, top=False, on="Lower")
    nav(s, "Wing", 4.88, 0.5, 2.83, r=0.035)
    WIRE = STEEL
    for sx in (1, -1):
        x = sx * 3.05
        part = "Wing" + ("R" if sx > 0 else "L")
        zl, zu = 1.18, 2.74
        s.add(part, strut((x, 0.18, zl), (x, 0.88, zu), 0.045, 0.12, PAINT2), strut((x, -0.52, zl), (x, 0.10, zu), 0.045, 0.12, PAINT2))
        s.small(part, strut((x, -0.52, zl), (x, 0.88, zu), 0.03, 0.08, PAINT2))
        s.add("Body", strut((sx * 0.33, 0.52, 1.72), (sx * 0.52, 0.86, 2.66), 0.035, 0.10, PAINT2), strut((sx * 0.33, -0.02, 1.70), (sx * 0.52, 0.10, 2.66), 0.035, 0.10, PAINT2))
        if not s.plain:
            for on, a, b in ((part, (sx * 0.4, 0.1, 0.98), (x, 0.88, zu)), (part, (sx * 0.4, 0.0, 0.98), (x, 0.10, zu)), (part, (sx * 0.52, 0.86, 2.68), (x, 0.18, zl)), (part, (sx * 0.52, 0.10, 2.68), (x, -0.52, zl)),
                             ("Tail" + part[4:], (sx * 0.02, -3.6, 2.3), (sx * 1.2, -3.55, 1.60)), ("Tail" + part[4:], (sx * 0.05, -3.4, 1.42), (sx * 1.2, -3.55, 1.60))):
                s.add(on, tube([a, b], 0.006, WIRE, n=4))
        # wheels on a braced axle, with spats
        s.leg("Gear%d" % (2 if sx > 0 else 1), sx * 0.92, 0.72, 0.33, 0.95, wide=0.15, strut=0.035, lean=(-sx * 0.55, 0.12))
        s.add("Body", strut((sx * 0.78, 0.68, 0.38), (sx * 0.36, 0.05, 0.92), 0.03, 0.07, PAINT))
        pod(s, "Body", sx * 0.92, PAINT, on_far=False, y0=0.02, y1=1.18, wid=[(0.02, 0.03), (0.62, 0.125), (1.18, 0.10)], bot=[(0.02, 0.42), (0.62, 0.24), (1.18, 0.26)],
            top=[(0.02, 0.48), (0.62, 0.74), (1.18, 0.62)], pw=2.4, nose=(0.28, 0.42), tail=(0.25, 0.45), step=0.14, n=8)
    s.small("Body", tube([(-0.80, 0.70, 0.33), (0.80, 0.70, 0.33)], 0.025, STEEL, n=8))
    s.leg("Gear0", 0.0, -3.74, 0.12, 1.44, wide=0.08, steer=True, strut=0.022, z=0.76)
    fst = [(1.52, -3.02, 1.22, 0, 0.08), (2.35, -3.46, 0.92, 0, 0.08)]
    s.wing("Fin", fst, PAINT, hinge=0.50, moving=[(1.60, 2.33, "Rudder")], tip=0.28, fin=True, paint=lambda o: stripe(o, [((0, 0, 2.0), (0, 0, 1)), ((0, 0, 2.28), (0, 0, 1))], lambda c, nn: PAINT2 if 2.0 < c.z < 2.28 else None))
    s.wing("Tail", [(0.0, -3.05, 1.05, 1.55, 0.08), (1.35, -3.20, 0.90, 1.55, 0.08)], PAINT, hinge=0.52, moving=[(0.14, 1.32, "Elevator")], tip=0.26)
    s.seat(0.0, -1.32, 1.14)
    s.seat(0.0, -0.14, 1.14)
    if not s.plain:
        for y in (-1.32, -0.14):
            s.add("Body", *seat(0.0, y + 0.18, 1.14, w=0.44, h=0.50, mat_=LEATHER, mat2=LEATHER, head=False))
            s.add("Body", s.within(t, 0.03, box((1.2, 0.05, 0.66), (0, y + 0.48, 1.44), TRIM, bevel=0.0), TRIM))
            dials(s, -0.27, 0.27, 1.42, 1.60, y + 0.455, 3)
        s.add("Body", s.within(t, 0.024, box((2, 2.6, 0.03), (0, -0.6, 0.94), CABIN2, bevel=0.0), CABIN2))
        o = kit_join([tube([(0, 0, 0), (0, 0.03, 0.30), (0, 0.0, 0.42)], 0.013, STEEL, n=8), cyl(0.024, 0.12, (0, -0.005, 0.44), TRIM, verts=10, bevel=0.008)], "SteeringWheel")
        o.location = (0, -1.05, 0.98)
        s.parts["SteeringWheel"], s.hinge["SteeringWheel"] = [o], None
        s.notes["moving"].append("SteeringWheel")
        s.notes["stick"] = True
    s.box((0, -0.2, 1.32), (0.9, 3.6, 0.85))
    s.box((0, 1.85, 1.36), (1.2, 0.5, 1.2))
    s.box((0, -3.0, 1.5), (0.4, 2.2, 0.4))
    s.box((0, 0.5, 2.78), (9.5, 1.3, 0.14))
    s.box((0, -0.2, 1.1), (8.9, 1.3, 0.14))
    s.box((0, -3.6, 1.55), (3.1, 0.9, 0.1))
    s.box((0, -3.6, 2.0), (0.1, 1.0, 1.0))
    s.notes.update(l=6.6, w=9.8, wr=0.33, front=-0.72, rear=3.74, body=1.8, roof=2.85, tilt=math.atan2(0.64, 4.46))
    s.notes["loose"] = {"WingL": [7.0, 40.0], "WingR": [7.0, 40.0], "LowerL": [6.0, 30.0], "LowerR": [6.0, 30.0], "Prop": [4.0, 15.0], "Fin": [6.0, 8.0], "TailL": [6.0, 7.0], "TailR": [6.0, 7.0]}


# ---------------------------------------------------------------- somebody important's jet

def bizjet(s):
    tone(PAINT, "#F6F5F0")
    tone(PAINT2, "#1F3A5F")
    t, body = s.tube(thick=0.045, lining=CABIN, y0=-6.4, y1=7.1,
                     wid=[(-6.4, 0.18), (-4.2, 0.62), (-2.2, 0.97), (4.2, 0.98), (5.6, 0.86), (7.1, 0.58)],
                     bot=[(-6.4, 2.20), (-4.2, 1.50), (-2.2, 1.04), (4.6, 1.02), (7.1, 1.30)],
                     top=[(-6.4, 2.74), (-4.2, 2.95), (-2.2, 3.02), (3.75, 3.02), (4.45, 2.92), (5.30, 2.46), (6.0, 2.26), (7.1, 2.02)],
                     pw=2.15, nose=(2.0, 1.60), tail=(0.7, 2.50), step=0.24, keys=[4.4, 5.3], n=18)
    stripe(body, [((0, 0, 1.55), (0, 0, 1))], lambda c, n: PAINT2 if c.z < 1.55 and c.y > -5.2 and n.z < 0.8 else None)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        s.mark(t, [(6.8, 1.60), (6.8, 1.66), (2.0, 1.72), (-5.8, 2.35), (-5.8, 2.31), (2.0, 1.62)], GOLD, "x", sp)
        s.window(t, body, [(sx * 0.045, 2.50), (sx * 0.62, 2.47), (sx * 0.44, 2.80), (sx * 0.045, 2.88)], "PaneF" + ("R" if sx > 0 else "L"), "y", (4.0, 6.2), corner=0.06)
        s.window(t, body, [(3.80, 2.36), (4.78, 2.40), (4.42, 2.76), (3.80, 2.78)], "PaneS" + ("R" if sx > 0 else "L"), "x", sp, corner=0.08)
        for i, y in enumerate((2.2, 1.35, 0.5, -0.35, -1.2)):
            if s.plain:
                continue
            p = [(y - 0.15, 2.10), (y + 0.15, 2.10), (y + 0.15, 2.54), (y - 0.15, 2.54)]
            s.window(t, body, p, "PaneC%d%s" % (i, "R" if sx > 0 else "L"), "x", sp, corner=0.14, seal=0.03, sealmat=STEEL)
        if s.plain:
            s.ports(t, (2.2, 1.35, 0.5, -0.35, -1.2), 2.32, 0.3, 0.42, sides=(sx,))
    if not s.plain:
        # the door's a stair: it folds down out of the left side
        p = rounded([(2.70, 1.28), (3.44, 1.28), (3.44, 2.80), (2.70, 2.80)], 0.12, 3)
        q = t.part(2.4, 3.8)
        d = patch(q, 0.0, prism(p, "x", -9.0, 0.0), PAINT, "Door", thin=0.055)
        repaint(d, CUT, CABIN)
        stripe(d, [((0, 0, 1.55), (0, 0, 1))], lambda c, n: PAINT2 if c.z < 1.55 and n.x < -0.3 else None)
        s.holes.setdefault(body.name, [body, []])[1].append(prism(grow(p, 0.008), "x", -9.0, 0.0))
        s.add("DoorFL", d)
        s.hinge["DoorFL"] = Vector((t.side(3.07, 1.30, -1) + 0.03, 3.07, 1.29))
        for k in range(5):
            z = 1.45 + k * 0.29
            s.add("DoorFL", box((0.20, 0.60, 0.035), (t.side(3.07, z, -1) + 0.15, 3.07, z), STEEL, bevel=0.006, segments=1))
        for e in (-0.31, 0.31):
            s.add("DoorFL", tube([(t.side(3.07, 1.4, -1) + 0.2, 3.07 + e, 1.42), (t.side(3.07, 1.9, -1) + 0.32, 3.07 + e, 1.95), (t.side(3.07, 2.6, -1) + 0.12, 3.07 + e, 2.6)], 0.014, CHROME, n=6))
        s.notes["stairs"] = {"DoorFL": 2.25}
    s.line(t, 5.55)
    s.line(t, -3.3)
    s.words(t, "V.I.PIVOT", -3.35, 2.62, 0.24, PAINT2, far=False)
    wst = [(0.0, 1.95, 3.7, 1.16, 0.12), (0.95, 1.45, 3.0, 1.18, 0.12), (6.3, -1.75, 1.05, 1.70, 0.10)]
    s.wing("Wing", wst, PAINT, hinge=0.76, moving=[(1.15, 3.9, None), (4.0, 6.0, "Aileron")], tip=0.10)
    for sx in (1, -1):
        tag = "R" if sx > 0 else "L"
        part = "Wing" + tag
        w = foil([(1.70, -1.80, 0.98, 6.36, 0.08), (2.55, -2.45, 0.42, 6.62, 0.08)], PAINT2, fin=True, plain=s.plain)
        s.add(part, w if sx > 0 else flip(w))
        if sx < 0:
            kill(w)
        s.jet("Body", sx * 1.56, -1.95, 2.52, 0.46, 1.95, PAINT2, name="Fan" + tag)
        o = foil([(0.55, -2.3, 1.45, 2.50, 0.10), (1.15, -2.3, 1.35, 2.50, 0.10)], PAINT, plain=s.plain)
        s.add("Body", o if sx > 0 else flip(o))
        if sx < 0:
            kill(o)
        s.leg("Gear%d" % (2 if sx > 0 else 1), sx * 1.62, -0.55, 0.26, 1.2, wide=0.14, twin=0.24, strut=0.05, fold=("z", -1.5 * sx))
        s.child["Leg%d" % (2 if sx > 0 else 1)] = part     # (it goes with the wing, if that goes)
        s.small(part, *lamp_in(s, sx * 1.35, 1.10, 1.22, 0.07))
    nav(s, "Wing", 6.42, -2.0, 1.72, r=0.035)
    s.leg("Gear0", 0.0, 5.0, 0.19, 1.25, wide=0.11, twin=0.17, steer=True, strut=0.04, fold=("x", 1.5))
    fst = [(2.75, -3.75, 2.45, 0, 0.10), (5.05, -5.55, 1.42, 0, 0.09)]
    s.wing("Fin", fst, PAINT2, hinge=0.70, moving=[(3.0, 4.95, "Rudder")], fin=True)
    s.wing("Tail", [(0.0, -5.45, 1.35, 5.08, 0.09), (2.45, -6.15, 0.70, 5.08, 0.09)], PAINT, hinge=0.66, moving=[(0.12, 2.4, "Elevator")], tip=0.10)
    s.add("Tail" + "R", sphere(0.12, (0, -5.95, 5.10), PAINT, scale=(1.0, 6.5, 1.0), segs=6 if s.plain else 14, rings=6 if s.plain else 10))
    beacon(s, 0, -0.5, 3.01, r=0.05)
    s.lamp("Body", 0, -6.42, 2.5, NAV_WHITE, 0.035)
    aerial(s, 0, 1.8, 3.0, 0.24)
    if not s.plain:
        # inside: two up front, four armchairs behind, a carpet, little tables
        s.add("Body", s.within(t, 0.045, box((3, 7.2, 0.03), (0, 1.35, 1.36), CARPET, bevel=0.0), CARPET))
        pilots(s, 0.36, 4.02, 1.80, w=0.46, m=CREAM, m2=LEATHER, rows=[(2.05, [0.56], 1.66), (0.75, [-0.56, 0.56], 1.66), (-0.75, [-0.56, 0.56], 1.66)], h=0.60)
        for x, y in ((0.56, 1.45), (-0.56, 0.15), (0.56, 0.15)):
            s.add("Body", box((0.42, 0.34, 0.025), (x * 1.18, y, 1.92), WALNUT, bevel=0.006, segments=1), cyl(0.028, 0.09, (x * 1.18, y, 1.975), CHROME, verts=10))
        s.add("Body", s.within(t, 0.05, prism([(4.86, 1.4), (4.80, 2.30), (4.72, 2.39), (5.2, 2.44), (5.5, 2.2), (5.5, 1.4)], "x", -2, 2), TRIM))
        screens(s, (-0.52, -0.18, 0.18, 0.52), 4.795, 2.12, 0.27, 0.22)
        s.add("Body", box((0.22, 0.8, 0.35), (0, 4.35, 1.62), TRIM, bevel=0.03, segments=1))
        for k in (-0.03, 0.03):
            s.add("Body", tube([(k, 4.4, 1.80), (k, 4.45, 1.93)], 0.01, STEEL, n=6), box((0.05, 0.03, 0.035), (k, 4.455, 1.94), AIR_WHITE, bevel=0.008, segments=1))
        yoke(s, -0.36, 4.52, 2.03, w=0.30)
        yoke(s, 0.36, 4.52, 2.03, w=0.30)
        # a wall behind the pilots (with a way through)
        for sx in (1, -1):
            s.add("Body", s.within(t, 0.045, box((0.62, 0.04, 2.2), (sx * 0.62, 3.58, 2.2), WALNUT, bevel=0.0), WALNUT))
        s.add("Body", s.within(t, 0.045, box((3, 0.04, 2.6), (0, -1.75, 2.2), WALNUT, bevel=0.0), WALNUT))
        s.add("Body", box((0.5, 0.03, 0.34), (0, -1.71, 2.35), BLACK, bevel=0.01, segments=1), box((0.44, 0.012, 0.28), (0, -1.692, 2.35), SKYSCR, bevel=0.0))
    s.box((0, 1.3, 2.02), (1.9, 6.6, 1.95))
    s.box((0, 5.8, 1.72), (1.3, 2.6, 1.1))
    s.box((0, -4.0, 2.35), (1.2, 4.2, 1.2))
    for sx in (1, -1):
        s.box((sx * 2.3, -0.2, 1.28), (2.8, 2.3, 0.26))
        s.box((sx * 5.0, -1.55, 1.58), (2.8, 1.4, 0.2))
        s.box((sx * 1.56, -2.9, 2.52), (0.95, 2.0, 0.95))
    s.box((0, -5.4, 3.95), (0.16, 1.9, 2.4))
    s.box((0, -6.2, 5.08), (5.0, 1.0, 0.12))
    s.notes.update(l=13.5, w=13.2, wr=0.26, front=-5.0, rear=0.55, body=3.0, roof=5.1)
    s.notes["loose"] = {"WingL": [11.0, 120.0], "WingR": [11.0, 120.0], "Fin": [9.0, 40.0], "TailL": [8.0, 20.0], "TailR": [8.0, 20.0], "DoorFL": [5.0, 25.0]}


GOLD = mat("AirGold", "#D9A93A", 0.3, 0.8)
CREAM = mat("AirCream", "#EFE4CC", 0.6)
WALNUT = mat("AirWalnut", "#6B4327", 0.35)
CARPET = mat("AirCarpet", "#5A6B85", 0.95)


# ---------------------------------------------------------------- the big ones at the terminal

def liner(s, name="PIVOT AIR", tail="#C8352B", second="#F4B43A", logo="P", under="PIVOT"):
    tone(PAINT, "#F6F6F2")
    tone(PAINT2, tail)
    tone(ACCENT, second)
    t, body = s.tube(thick=0.07, lining=CABIN, y0=-16.5, y1=15.5,
                     wid=[(-16.5, 0.22), (-12.0, 1.15), (-7.5, 1.95), (11.0, 1.95), (13.4, 1.72), (15.5, 1.35)],
                     bot=[(-16.5, 4.25), (-12.0, 2.75), (-7.0, 1.50), (11.5, 1.50), (15.5, 1.85)],
                     top=[(-16.5, 4.95), (-12.0, 5.30), (-7.5, 5.45), (11.2, 5.45), (12.3, 5.12), (13.45, 4.02), (15.5, 3.32)],
                     pw=2.08, nose=(3.0, 2.55), tail=(0.8, 4.62), step=0.5, keys=[12.2, 13.45], n=20)

    def pick(c, n):
        k = c.y + 0.55 * (c.z - 3.2)
        if k < -10.0:
            return PAINT2
        if k < -9.3:
            return ACCENT
        return AIR_GREY if c.z < 2.05 and n.z < 0.5 else None
    d = Vector((0, 1.0, 0.55)).normalized()
    stripe(body, [((0, -10.0 - 0.55 * -3.2, 0.0), d), ((0, -9.3 - 0.55 * -3.2, 0.0), d), ((0, 0, 2.05), (0, 0, 1))], pick)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        tag = "R" if sx > 0 else "L"
        s.window(t, body, [(sx * 0.05, 4.16), (sx * 0.84, 4.12), (sx * 0.60, 4.70), (sx * 0.05, 4.80)], "PaneF" + tag, "y", (12.0, 15.5), corner=0.08, seal=0.045)
        s.window(t, body, [(12.42, 4.10), (13.30, 4.10), (12.98, 4.62), (12.42, 4.72)], "PaneS" + tag, "x", sp, corner=0.09, seal=0.04)
        s.window(t, body, [(11.72, 4.12), (12.30, 4.10), (12.30, 4.74), (11.86, 4.72)], "PaneT" + tag, "x", sp, corner=0.09, seal=0.04)
        ys = [9.2 - i * 0.62 for i in range(31) if not (13 <= i <= 14)]
        s.ports(t, ys, 4.06, 0.25, 0.37, rim=AIR_GREY, sides=(sx,))
        # doors: front, over the wing, back
        for y in (10.35, -9.85):
            s.door_line(t, [(y - 0.42, 3.10), (y + 0.42, 3.10), (y + 0.42, 4.95), (y - 0.42, 4.95)], sx, w=0.03)
        y = 9.2 - 13.5 * 0.62
        s.door_line(t, [(y - 0.27, 3.45), (y + 0.27, 3.45), (y + 0.27, 4.50), (y - 0.27, 4.50)], sx, w=0.025, handle=False)
        s.ports(t, [y], 4.06, 0.25, 0.37, sides=(sx,))
        # holds in the belly
        if sx > 0:
            for y in (6.6, -5.2):
                s.door_line(t, [(y - 0.8, 1.85), (y + 0.8, 1.85), (y + 0.8, 2.85), (y - 0.8, 2.85)], sx, w=0.025)
    s.words(t, name, 5.6, 4.72, 0.98, PAINT2, out=0.012)
    s.words(t, "FM-%s" % name.replace(" ", "")[:4], -7.9, 3.45, 0.36, AIR_DARK, far=False)
    for y in (12.0, 7.9, 3.4, -1.2, -5.8):
        s.line(t, y, w=0.014)
    # the fairing the wing goes through
    s.add("Body", s.look(Tube(-5.6, 6.6, wid=[(-5.6, 1.0), (-1.0, 1.75), (3.0, 1.78), (6.6, 1.0)], bot=[(-5.6, 1.45), (0.0, 1.12), (3.5, 1.12), (6.6, 1.45)], top=2.7, pw=2.6,
                              nose=(2.2, 1.9), tail=(2.6, 1.9), step=0.6, n=12)).mesh(0.0, AIR_GREY))
    wst = [(0.0, 5.0, 8.0, 2.10, 0.12), (1.95, 3.75, 6.35, 2.16, 0.12), (6.0, 0.95, 3.75, 2.62, 0.11), (15.6, -5.45, 1.45, 3.72, 0.10)]
    s.wing("Wing", wst, AIR_GREY, hinge=0.77, moving=[(2.4, 5.7, None), (6.2, 11.2, None), (11.4, 14.9, "Aileron")], tip=0.0)
    s.wing_words(wst, under, 0.0, -0.4, 2.6, PAINT2, top=False)
    for sx in (1, -1):
        tag = "R" if sx > 0 else "L"
        part = "Wing" + tag

        def side(o):
            if sx > 0:
                return s.add(part, o)
            q = flip(o)
            kill(o)
            return s.add(part, q)
        # the wingtips turn up
        rows = [(15.6, -5.45, 1.45, 3.72, 0.10), (15.95, -5.62, 1.30, 3.80, 0.10), (16.25, -5.85, 1.12, 4.05, 0.10), (16.45, -6.10, 0.95, 4.45, 0.09), (16.72, -6.75, 0.52, 5.60, 0.09)]
        side(curl(rows, PAINT2, s.plain))
        # the flaps' tracks
        if not s.plain:
            for x in (4.2, 7.6, 10.2):
                r = [q for q in wst if q[0] <= x][-1]
                yy = lerp(3.75, -5.45, (x - 1.95) / 13.65)
                side(moved(Tube(-1.5, 1.1, wid=[(-1.5, 0.05), (0.0, 0.13), (1.1, 0.10)], bot=[(-1.5, -0.10), (0.0, -0.26), (1.1, -0.16)], top=0.05, pw=2.0, nose=(0.6, 0.0), tail=(0.9, 0.0), step=0.3, n=8).mesh(0.0, AIR_GREY),
                           (x, yy - 2.9 + 0.08 * x, lerp(2.16, 3.72, (x - 1.95) / 13.65) + 0.02)))
        x = sx * 5.5
        s.jet("Nacelle" + tag, x, 5.55, 1.55, 1.04, 3.9, PAINT2, name="Fan" + tag, blades=20)
        # the pylon
        py = solid([(x + e * 0.13, yy, z) for e in (-1, 1) for yy, z in ((4.5, 2.52), (0.9, 2.95), (-1.0, 2.72), (1.7, 2.30), (4.0, 2.38))],
                   [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, 5 + i, 5 + (i + 1) % 5, (i + 1) % 5) for i in range(5)], AIR_GREY, "Pylon")
        s.add(part, py)
        s.child["Nacelle" + tag] = part
        s.child["Fan" + tag] = "Nacelle" + tag
        s.child["Leg%d" % (2 if sx > 0 else 1)] = part
        s.leg("Gear%d" % (2 if sx > 0 else 1), sx * 3.0, -1.3, 0.56, 2.1, wide=0.34, twin=0.72, strut=0.12, fold=("z", -1.45 * sx))
        s.small("Body", box((0.05, 1.5, 0.95), (sx * 3.62, -1.3, 1.42), AIR_GREY, bevel=0.02, segments=1, rot=(0, sx * 0.12, 0)))
        s.small(part, *lamp_in(s, sx * 2.5, 3.33, 2.22, 0.13))
    nav(s, "Wing", 16.0, -5.6, 3.80, r=0.07)
    s.leg("Gear0", 0.0, 11.6, 0.40, 1.9, wide=0.24, twin=0.42, steer=True, strut=0.09, fold=("x", 1.5))
    for sx in (1, -1):
        s.small("Body", box((0.03, 1.4, 0.55), (sx * 0.34, 11.6, 1.32), AIR_GREY, bevel=0.01, segments=1))
    fst = [(4.95, -10.2, 5.7, 0, 0.11), (10.7, -14.6, 2.35, 0, 0.10)]
    s.wing("Fin", fst, PAINT2, hinge=0.70, moving=[(5.4, 10.5, "Rudder")], tip=0.10, fin=True)
    s.add("Fin", foil([(5.25, -7.9, 3.2, 0, 0.03), (5.95, -10.55, 0.6, 0, 0.08)], PAINT2, fin=True, plain=s.plain))
    for sd in (1, -1):
        s.words(t, logo, -13.35, 7.6, 2.3, ACCENT, sides=(sd,), on="Fin", x=on_fin(fst, sd), out=0.012)
    s.wing("Tail", [(0.0, -11.9, 3.7, 4.62, 0.10), (6.0, -14.9, 1.35, 4.98, 0.09)], AIR_GREY, hinge=0.68, moving=[(0.7, 5.8, "Elevator")], tip=0.12)
    beacon(s, 0, 1.0, 5.45, r=0.09)
    s.lamp("Body", 0, -16.55, 4.6, NAV_WHITE, 0.06)
    s.small("Body", sphere(0.07, (0, -1.0, 1.10), STROBE, segs=10, rings=6))
    aerial(s, 0, 4.4, 5.43, 0.32)
    aerial(s, 0, -2.6, 5.43, 0.32)
    # up front there's a flight deck
    s.seat(-0.56, 12.15, 3.56)
    s.seat(0.56, 12.15, 3.56)
    if not s.plain:
        s.notes["seats"] = []
        add = lambda *o: s.add("Body", *o)
        add(s.within(t, 0.065, box((4.2, 3.6, 0.05), (0, 12.8, 3.10), CARPET, bevel=0.0), CARPET))
        add(s.within(t, 0.065, box((4.2, 0.06, 4.0), (0, 11.2, 3.5), CABIN2, bevel=0.0), CABIN2))
        add(box((0.72, 0.03, 1.75), (0, 11.24, 3.98), CABIN, bevel=0.012, segments=1), box((0.05, 0.05, 0.12), (0.27, 11.28, 3.95), STEEL, bevel=0.01, segments=1))
        pilots(s, 0.56, 12.15, 3.56, w=0.54, m=CARPET, m2=SEAT2)
        for sx in (-1, 1):
            add(box((0.40, 0.42, 0.34), (sx * 0.56, 12.1, 3.28), CABIN2, bevel=0.03, segments=1))
        add(s.within(t, 0.07, prism([(13.02, 3.1), (12.95, 3.92), (12.84, 4.02), (13.5, 4.10), (14.2, 3.7), (14.2, 3.1)], "x", -3, 3), TRIM))
        screens(s, (-0.92, -0.50, 0.0, 0.50, 0.92), 12.945, 3.72, 0.35, 0.28)
        add(box((0.36, 1.35, 0.40), (0, 12.35, 3.34), TRIM, bevel=0.03, segments=1))
        for k in (-0.05, 0.05):
            add(tube([(k, 12.45, 3.52), (k, 12.52, 3.70)], 0.013, STEEL, n=6), box((0.075, 0.04, 0.05), (k, 12.525, 3.715), AIR_WHITE, bevel=0.01, segments=1))
        for k in range(12):
            add(box((0.035, 0.035, 0.014), (-0.12 + (k % 4) * 0.08, 11.86 + (k // 4) * 0.10, 3.547), (AIR_YELLOW, SCREEN, AIR_RED, AIR_WHITE)[(k * 3) % 4], bevel=0.0))
        yoke(s, -0.56, 12.62, 3.74, w=0.36)
        yoke(s, 0.56, 12.62, 3.74, w=0.36)
        add(s.within(t, 0.10, box((1.3, 1.1, 0.08), (0, 12.05, 5.02), TRIM, bevel=0.0), TRIM))
        for i in range(8):
            for j in range(4):
                add(box((0.035, 0.03, 0.03), (-0.42 + i * 0.12, 11.7 + j * 0.19, 4.965), (AIR_WHITE, AIR_YELLOW, AIR_WHITE, SCREEN, AIR_WHITE, AIR_RED)[(i * 2 + j * 3) % 6], bevel=0.0))
    s.box((0, 1.8, 3.48), (3.75, 19.0, 3.9))
    s.box((0, 13.0, 3.0), (2.9, 3.8, 2.7))
    s.box((0, -10.6, 3.95), (2.8, 6.2, 2.5))
    s.box((0, -14.9, 4.6), (1.0, 3.2, 1.0))
    s.box((0, 0.5, 1.95), (3.5, 11.0, 1.5))
    for sx in (1, -1):
        s.box((sx * 4.0, 0.7, 2.35), (4.2, 5.2, 0.5))
        s.box((sx * 8.6, -2.2, 2.85), (5.2, 3.6, 0.35))
        s.box((sx * 13.5, -5.0, 3.50), (5.0, 2.6, 0.28))
        s.box((sx * 5.5, 3.6, 1.55), (2.0, 4.0, 2.0))
        s.box((sx * 3.0, -13.9, 4.8), (6.0, 2.2, 0.25))
    s.box((0, -14.6, 7.9), (0.35, 4.0, 5.8))
    s.notes.update(l=33.0, w=33.4, wr=0.5, front=-11.6, rear=1.3, body=5.4, roof=5.5)
    s.notes["loose"] = {"WingL": [16.0, 1500.0], "WingR": [16.0, 1500.0], "NacelleL": [8.0, 700.0], "NacelleR": [8.0, 700.0], "Fin": [13.0, 400.0], "TailL": [11.0, 250.0], "TailR": [11.0, 250.0]}


def curl(rows, material, plain):
    """A wingtip that turns upwards: rows of (x, leading edge, chord, z, thickness), each at right angles to
    the way the wing goes there."""
    fs = [0.0, 0.05, 0.3, 1.0] if plain else [0.0, 0.02, 0.08, 0.2, 0.4, 0.65, 1.0]
    from plane_kit import _half_thick
    verts, faces = [], []
    n = len(rows)
    per = 0
    for i, (x, le, ch, z, th) in enumerate(rows):
        a, b = rows[max(i - 1, 0)], rows[min(i + 1, n - 1)]
        d = Vector((b[0] - a[0], 0, b[3] - a[3])).normalized()
        up = Vector((-d.z, 0, d.x))
        ring = [(f, _half_thick(th, f) + (0.003 if f == 1.0 else 0.0)) for f in reversed(fs)] + [(f, -_half_thick(th, f) - (0.003 if f == 1.0 else 0.0)) for f in fs if f > 0]
        per = len(ring)
        verts += [Vector((x, le - f * ch, z)) + up * (h * ch) for f, h in ring]
    for i in range(n - 1):
        for j in range(per):
            k = (j + 1) % per
            faces.append((i * per + j, i * per + k, (i + 1) * per + k, (i + 1) * per + j))
    faces += [tuple(range((n - 1) * per, n * per)), tuple(reversed(range(per)))]
    return solid(verts, faces, material, "Curl", 45.0)


ACCENT = mat("AirAccent", "#F4B43A", 0.35, 0.1)


def liner2(s):
    liner(s, "SOFA JET", "#1F6FB5", "#FFD23F", "S", "SOFA")


# ---------------------------------------------------------------- the flying boat

def flyboat(s):
    tone(PAINT, "#FFC93C")
    tone(PAINT2, "#23407A")
    t, body = s.tube(thick=0.04, lining=CABIN, y0=-6.4, y1=5.1,
                     wid=[(-6.4, 0.10), (-3.6, 0.42), (-1.2, 0.86), (2.4, 0.90), (3.7, 0.80), (5.1, 0.62)],
                     bot=[(-6.4, 1.86), (-3.6, 1.30), (-1.36, 0.80), (-1.30, 0.56), (1.8, 0.46), (3.6, 0.62), (5.1, 1.02)],
                     top=[(-6.4, 2.24), (-3.6, 2.36), (-1.2, 2.62), (0.6, 2.70), (2.55, 2.70), (3.05, 2.60), (3.72, 2.08), (4.2, 1.92), (5.1, 1.76)],
                     pw=[(-6.4, 2.0), (-1.5, 2.4), (2.4, 2.6), (5.1, 2.2)], nose=(1.3, 1.42), tail=(0.35, 2.08), step=0.2, keys=[-1.33, 3.0, 3.72], n=18)
    stripe(body, [((0, 0, 1.22), (0, 0, 1))], lambda c, n: PAINT2 if c.z < 1.22 and n.z < 0.7 and c.y > -4.6 else None)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        tag = "R" if sx > 0 else "L"
        s.mark(t, [(4.95, 1.22), (4.95, 1.30), (-4.2, 1.34), (-4.6, 1.22)], AIR_WHITE, "x", sp)
        s.window(t, body, [(sx * 0.045, 2.12), (sx * 0.58, 2.10), (sx * 0.42, 2.48), (sx * 0.045, 2.55)], "PaneF" + tag, "y", (2.7, 4.1), corner=0.07)
        s.window(t, body, [(2.42, 1.98), (3.52, 1.98), (3.14, 2.44), (2.42, 2.50)], "PaneS" + tag, "x", sp, corner=0.09)
        for i, y in enumerate((1.35, 0.35, -0.65)):
            if s.plain:
                continue
            s.window(t, body, [(y - 0.27, 1.92), (y + 0.27, 1.92), (y + 0.27, 2.34), (y - 0.27, 2.34)], "PaneC%d%s" % (i, tag), "x", sp, corner=0.12)
        if s.plain:
            s.ports(t, (1.35, 0.35, -0.65), 2.13, 0.54, 0.42, sides=(sx,))
        # the rail along the hull that throws the spray down
        path = [(t.side(y, 1.0, sx) + sx * 0.03, y, 0.98 + 0.02 * max(0.0, y - 2.0) ** 2) for y in (-1.35, -0.6, 0.4, 1.4, 2.4, 3.2, 3.9)]
        s.small("Body", sweep(path, 0.10, 0.035, AIR_WHITE, bev=0.2))
    s.words(t, "ISLAND HOPPER", 0.35, 1.60, 0.30, PAINT2, out=0.007)
    s.words(t, "FM-H2O", -4.0, 1.98, 0.26, PAINT2, far=False)
    # the wing over the top, two radials on it, floats on struts near the ends
    s.add("Body", s.look(Tube(-0.9, 2.5, wid=[(-0.9, 0.3), (0.8, 0.5), (2.5, 0.35)], bot=2.67, top=[(-0.9, 2.85), (0.8, 3.12), (2.5, 2.9)], pw=2.6, nose=(0.6, 2.72), tail=(1.2, 2.74), step=0.3, n=10)).mesh(0.0, PAINT))
    wst = [(0.0, 1.95, 2.15, 2.98, 0.14), (2.6, 1.95, 2.15, 3.02, 0.14), (7.1, 1.55, 1.25, 3.28, 0.11)]

    def tips(o):
        stripe(o, [((6.2, 0, 0), (1, 0, 0))], lambda c, n: PAINT2 if c.x > 6.2 else None)
    s.wing("Wing", wst, PAINT, hinge=0.75, moving=[(1.1, 3.9, None), (4.0, 6.7, "Aileron")], tip=0.3, paint=tips)
    nav(s, "Wing", 7.36, 1.0, 3.30, r=0.04)
    n = 10 if s.plain else 28
    for sx in (1, -1):
        tag = "R" if sx > 0 else "L"
        part = "Wing" + tag
        x = sx * 2.25
        s.child["Prop" + tag] = part
        s.add(part, spin([(0.34, 2.92), (0.41, 2.98), (0.49, 2.92), (0.535, 2.68), (0.54, 2.35), (0.50, 1.95)], PAINT2, axis="y", at=(x, 0, 3.05), steps=n, smooth=60))
        s.add(part, spin([(0.35, 2.92), (0.36, 2.5), (0.0, 2.5)], BLACK, axis="y", at=(x, 0, 3.05), steps=n))
        s.radial(part, x, 2.80, 3.05, 0.37)
        pod(s, part, x, PAINT, y0=-0.75, y1=2.2, wid=[(-0.75, 0.10), (0.8, 0.36), (2.2, 0.47)], bot=[(-0.75, 2.86), (0.8, 2.62), (2.2, 2.58)], top=[(-0.75, 3.05), (0.8, 3.36), (2.2, 3.52)],
            pw=2.1, nose=(0.2, 3.05), tail=(0.5, 2.94), step=0.3, n=10)
        s.prop("Prop" + tag, x, 3.02, 3.05, 1.22, blades=3, chord=0.20, colour=PAINT2, spinner=0.19, long=0.36, way=sx)
        s.small(part, tube([(x + sx * 0.40, 2.0, 2.72), (x + sx * 0.52, 1.7, 2.66), (x + sx * 0.52, 1.3, 2.64)], 0.045, STEEL, n=8))
        s.notes["pipes"].append([x + sx * 0.52, 2.64, -1.3])
        fx = sx * 5.7
        pod(s, part, fx, PAINT, y0=-0.85, y1=1.85, wid=[(-0.85, 0.06), (0.4, 0.27), (1.85, 0.20)], bot=[(-0.85, 1.30), (0.35, 1.02), (1.1, 0.98), (1.85, 1.14)], top=[(-0.85, 1.44), (0.4, 1.56), (1.85, 1.46)],
            pw=2.2, nose=(0.6, 1.34), tail=(0.7, 1.40), step=0.26, n=10)
        s.add(part, strut((fx, 1.05, 1.5), (fx, 1.25, 3.18), 0.05, 0.15, PAINT2), strut((fx, 0.25, 1.5), (fx, 0.75, 3.18), 0.05, 0.15, PAINT2))
        if not s.plain:
            s.add(part, tube([(fx, 0.6, 1.55), (fx - sx * 1.2, 0.9, 3.10)], 0.012, STEEL, n=5), tube([(fx, 0.6, 1.55), (fx + sx * 0.9, 0.9, 3.20)], 0.012, STEEL, n=5))
        s.leg("Gear%d" % (2 if sx > 0 else 1), sx * 1.24, -0.25, 0.32, 1.15, wide=0.17, strut=0.05, lean=(-sx * 0.42, 0.0), fold=("z", 1.5 * sx))
        s.small(part, *lamp_in(s, sx * 3.6, 1.83, 3.06, 0.08))
        # an eye: it's a duck of a plane
        if not s.plain:
            for r, m, d in ((0.17, AIR_WHITE, 0.0), (0.085, AIR_DARK, 0.003)):
                yy, zz = 4.45, 1.60
                p = [(yy + r * math.cos(2 * pi * k / 16) + (0.05 if d else 0.0), zz + r * math.sin(2 * pi * k / 16) + (0.02 if d else 0.0)) for k in range(16)]
                s.mark(t, p, m, "x", (0.0, 9.0) if sx > 0 else (-9.0, 0.0), d=0.005 + d)
    s.leg("Gear0", 0.0, 3.75, 0.24, 1.05, wide=0.15, steer=True, strut=0.04, fold=("x", 1.5))
    fst = [(2.10, -3.95, 2.45, 0, 0.10), (4.35, -5.25, 1.30, 0, 0.10)]
    s.wing("Fin", fst, PAINT2, hinge=0.58, moving=[(2.55, 4.2, "Rudder")], tip=0.24, fin=True)
    s.add("Fin", foil([(2.30, -2.5, 1.9, 0, 0.04), (2.80, -4.2, 0.4, 0, 0.10)], PAINT2, fin=True, plain=s.plain))
    s.wing("Tail", [(0.0, -4.55, 1.45, 2.72, 0.10), (2.55, -4.85, 0.95, 2.72, 0.09)], PAINT, hinge=0.60, moving=[(0.16, 2.45, "Elevator")], tip=0.16)
    beacon(s, 0, 0.7, 3.12, r=0.05)
    s.lamp("Body", 0, -6.42, 2.08, NAV_WHITE, 0.032)
    aerial(s, 0, 2.2, 2.68, 0.22)
    if not s.plain:
        # a cleat on the nose, for the rope
        z = t.over(0, 4.5)
        s.add("Body", box((0.05, 0.05, 0.08), (0, 4.5, z + 0.02), STEEL, bevel=0.01, segments=1), box((0.05, 0.22, 0.03), (0, 4.5, z + 0.065), STEEL, bevel=0.012, segments=1))
        s.add("Body", s.within(t, 0.038, box((3, 4.9, 0.03), (0, 1.3, 1.04), CABIN2, bevel=0.0), CABIN2))
        pilots(s, 0.40, 2.62, 1.55, w=0.46, m=PAINT2, m2=SEAT2, rows=[(1.15, [-0.42, 0.42], 1.46), (0.0, [-0.42, 0.42], 1.46)], h=0.56)
        s.add("Body", s.within(t, 0.045, prism([(3.32, 1.1), (3.28, 1.92), (3.20, 2.00), (3.70, 2.06), (4.0, 1.8), (4.0, 1.1)], "x", -2, 2), TRIM))
        dials(s, -0.60, -0.16, 1.62, 1.90, 3.275, 3)
        screens(s, (0.06,), 3.275, 1.76, 0.28, 0.20)
        dials(s, 0.28, 0.60, 1.66, 1.88, 3.275, 2)
        yoke(s, -0.40, 3.02, 1.76, w=0.30)
        yoke(s, 0.40, 3.02, 1.76, w=0.30)
        s.add("Body", s.within(t, 0.04, box((3, 0.04, 2.4), (0, -1.15, 1.7), WALNUT, bevel=0.0), WALNUT))
    s.box((0, 1.1, 1.62), (1.7, 4.8, 2.05))
    s.box((0, 4.2, 1.35), (1.3, 1.6, 0.85))
    s.box((0, -3.5, 2.0), (0.8, 4.6, 0.9))
    s.box((0, 0.95, 3.12), (14.4, 1.8, 0.24))
    for sx in (1, -1):
        s.box((sx * 2.25, 1.5, 3.05), (1.0, 2.8, 1.0))
        s.box((sx * 5.7, 0.5, 1.3), (0.5, 2.5, 0.55))
    s.box((0, -5.2, 2.72), (5.2, 1.2, 0.12))
    s.box((0, -5.3, 3.4), (0.16, 1.6, 2.1))
    s.notes.update(l=11.6, w=14.8, wr=0.32, front=-3.75, rear=0.25, body=2.7, roof=3.3, floats=0.86)
    s.notes["loose"] = {"WingL": [9.0, 150.0], "WingR": [9.0, 150.0], "PropL": [5.0, 30.0], "PropR": [5.0, 30.0], "Fin": [7.0, 40.0], "TailL": [7.0, 25.0], "TailR": [7.0, 25.0]}


ROPE = mat("AirRope", "#C9A66B", 0.95)


# ---------------------------------------------------------------- helicopters

def heli(s, name="PIVOT TOURS", paint="#C8352B", second="#F4F1EA", police=False):
    tone(PAINT, paint)
    tone(PAINT2, second)
    t, body = s.tube(thick=0.03, lining=INNER, y0=-1.85, y1=2.25,
                     wid=[(-1.85, 0.40), (-0.6, 0.78), (0.8, 0.83), (2.25, 0.68)], bot=[(-1.85, 1.10), (-0.7, 0.64), (0.9, 0.56), (2.25, 0.74)],
                     top=[(-1.85, 2.10), (-0.6, 2.42), (0.35, 2.44), (0.95, 2.28), (1.55, 1.82), (2.25, 1.40)], pw=[(-1.85, 2.2), (-0.4, 3.2), (0.8, 3.2), (2.25, 2.4)],
                     nose=(0.95, 1.02), tail=(0.5, 1.7), step=0.16, keys=[], n=18)
    stripe(body, [((0, 0, 1.02), (0, 0, 1))], lambda c, n: PAINT2 if c.z < 1.02 and n.z < 0.7 else None)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        tag = "R" if sx > 0 else "L"
        s.window(t, body, [(sx * 0.035, 1.22), (sx * 0.60, 1.26), (sx * 0.60, 2.06), (sx * 0.035, 2.30)], "PaneF" + tag, "y", (0.6, 3.0), corner=0.09, seal=0.024)
        s.window(t, body, [(sx * 0.12, 0.76), (sx * 0.46, 0.78), (sx * 0.44, 1.05), (sx * 0.12, 1.05)], "PaneN" + tag, "y", (1.2, 3.0), corner=0.07, seal=0.02)
        s.window(t, body, [(0.28, 1.24), (1.42, 1.18), (1.18, 1.72), (0.84, 2.16), (0.28, 2.20)], "PaneD" + tag, "x", sp, corner=0.09, seal=0.024)
        s.window(t, body, [(-0.72, 1.28), (0.12, 1.24), (0.12, 2.20), (-0.60, 2.12)], "PaneB" + tag, "x", sp, corner=0.09, seal=0.024)
        s.door_line(t, [(0.20, 0.74), (1.30, 0.74), (1.30, 1.12), (0.20, 1.14)], sx)
        s.door_line(t, [(-0.76, 0.76), (0.16, 0.74), (0.16, 1.14), (-0.76, 1.18)], sx)
        # skids
        p = [(sx * 1.05, 1.95, 0.40), (sx * 1.05, 1.80, 0.20), (sx * 1.05, 1.55, 0.075), (sx * 1.05, 1.30, 0.05), (sx * 1.05, 0.2, 0.05), (sx * 1.05, -1.25, 0.05), (sx * 1.05, -1.45, 0.07)]
        s.add("Body", tube(p, 0.045, AIR_DARK, n=5 if s.plain else 10))
        for y in (0.95, -0.65):
            s.add("Body", tube([(sx * 1.05, y, 0.07), (sx * 0.98, y, 0.30), (sx * 0.72, y, 0.55), (sx * 0.4, y, 0.66)], 0.035, AIR_DARK, n=5 if s.plain else 8))
        s.small("Body", box((0.16, 0.55, 0.02), (sx * 1.0, 0.75, 0.36), STEEL, bevel=0.006, segments=1))
    # the works on the roof
    s.add("Body", s.look(Tube(-2.3, 0.75, wid=[(-2.3, 0.18), (-0.8, 0.44), (0.75, 0.34)], bot=[(-2.3, 2.0), (0.0, 2.2), (0.75, 2.25)], top=[(-2.3, 2.30), (-0.7, 2.86), (0.75, 2.70)], pw=2.5,
                              nose=(0.7, 2.42), tail=(0.7, 2.16), step=0.2, n=10)).mesh(0.0, PAINT))
    if not s.plain:
        for sx in (1, -1):
            s.add("Body", box((0.03, 0.5, 0.22), (sx * 0.42, -0.15, 2.60), BLACK, bevel=0.0), *[box((0.045, 0.50, 0.014), (sx * 0.425, -0.15, 2.52 + 0.04 * k), STEEL, bevel=0.0) for k in range(5)])
            s.add("Body", tube([(sx * 0.18, -1.7, 2.52), (sx * 0.26, -2.05, 2.60), (sx * 0.30, -2.25, 2.62)], 0.085, STEEL, n=12, cap=False))
    s.notes["pipes"] += [[0.3, 2.62, 2.3], [-0.3, 2.62, 2.3]]
    # the boom, fin and stabiliser
    boom = Tube(-6.55, -1.15, wid=[(-6.55, 0.10), (-1.15, 0.30)], bot=[(-6.55, 1.80), (-1.15, 1.30)], top=[(-6.55, 2.04), (-1.15, 2.02)], pw=2.0, nose=(0.3, 1.66), tail=(0.25, 1.92), step=0.6, n=10)
    b = s.look(boom).mesh(0.0, PAINT)
    stripe(b, [((0, -3.0, 0), (0, 1, 0.5)), ((0, -3.7, 0), (0, 1, 0.5)), ((0, -4.0, 0), (0, 1, 0.5)), ((0, -4.25, 0), (0, 1, 0.5))], lambda c, n: PAINT2 if -3.7 < c.y + 0.5 * c.z < -3.0 or -4.25 < c.y + 0.5 * c.z < -4.0 else None)
    s.add("Boom", b)
    s.wing("Fin", [(1.92, -5.65, 1.05, 0, 0.12), (3.10, -6.38, 0.60, 0, 0.12)], PAINT2, fin=True, tip=0.06)
    s.add("Fin", foil([(1.35, -6.25, 0.42, 0, 0.12), (1.92, -5.80, 0.90, 0, 0.12)], PAINT2, fin=True, plain=s.plain))
    s.wing("Tail", [(0.05, -4.55, 0.55, 1.92, 0.12), (1.05, -4.55, 0.50, 1.92, 0.12)], PAINT)
    for sx in (1, -1):
        s.add("Tail" + ("R" if sx > 0 else "L"), foil([(1.62, -4.42, 0.70, sx * 1.07, 0.09), (2.32, -4.62, 0.50, sx * 1.07, 0.09)], PAINT2, fin=True, plain=s.plain))
    s.words(t, name, -0.62 if not police else -0.55, 0.88, 0.17 if len(name) > 8 else 0.24, PAINT if not police else AIR_WHITE, far=False)
    # rotors
    mast = 3.18
    s.add("Body", cyl(0.055, 0.62, (0, -0.05, 2.9), STEEL, verts=8 if s.plain else 14))
    R = 5.0
    if s.plain:
        for k in range(4):
            s.add("Body", moved(turned(box((0.26, R - 0.3, 0.03), (0, (R + 0.3) / 2, 0), BLADE, bevel=0.0), pi / 2 * k + 0.4, "Z"), (0, -0.05, mast)))
        s.add("Body", box((0.02, 1.5, 0.12), (-0.20, -6.2, 2.05), BLADE, bevel=0.0, rot=(0.7, 0, 0)))
    else:
        o = [cyl(0.17, 0.10, (0, -0.05, mast), STEEL, verts=18, bevel=0.02), cyl(0.09, 0.14, (0, -0.05, mast + 0.10), PAINT, verts=16, bevel=0.03)]
        for k in range(4):
            c = [box((0.10, 0.44, 0.06), (0, 0.34, 0), STEEL, bevel=0.015, segments=1), box((0.27, R - 0.55, 0.030), (-0.03, (R + 0.55) / 2, 0.0), BLADE, bevel=0.012, segments=1, rot=(0, 0.07, 0)),
                 box((0.272, 0.32, 0.034), (-0.03, R - 0.18, 0.0), AIR_YELLOW, bevel=0.012, segments=1, rot=(0, 0.07, 0)), cyl(0.018, 0.3, (0.085, 0.2, -0.11), CHROME, rot=(0.5, 0, 0), verts=6)]
            o += [moved(turned(q, pi / 2 * k + 0.4, "Z"), (0, -0.05, mast)) for q in c]
        s.add("Rotor", *o)
        s.hinge["Rotor"] = Vector((0, -0.05, mast))
        s.notes["moving"].append("Rotor")
        o = [cyl(0.06, 0.10, (-0.18, -6.2, 2.05), STEEL, rot=(0, R90, 0), verts=12)]
        for k in range(2):
            for e in (1, -1):
                q = box((0.016, 0.74, 0.11), (0, 0, 0), BLADE, bevel=0.006, segments=1)
                q = moved(q, (0, e * 0.44, 0))
                w = box((0.018, 0.10, 0.112), (0, e * 0.76, 0), AIR_YELLOW, bevel=0.006, segments=1)
                o += [moved(turned(z, k * R90 + 0.5, "X"), (-0.21, -6.2, 2.05)) for z in (q, w)]
        s.add("TailRotor", *o)
        s.hinge["TailRotor"] = Vector((-0.21, -6.2, 2.05))
        s.notes["moving"].append("TailRotor")
        s.child["TailRotor"] = "Boom"
    s.notes["rotor"] = [0, mast, 0.05, R, -0.21, 2.05, 6.2, 0.82]
    s.child["Fin"] = "Boom"
    s.child["TailL"], s.child["TailR"] = "Boom", "Boom"
    # lamps
    s.lamp("Body", -0.84, 0.0, 0.95, NAV_RED, 0.03)
    s.lamp("Body", 0.84, 0.0, 0.95, NAV_GREEN, 0.03)
    s.lamp("Fin", 0, -6.98, 3.05, NAV_WHITE, 0.03)
    beacon(s, 0, -1.55, 2.62, r=0.05)
    s.small("Body", cyl(0.10, 0.10, (0, 1.52, 0.58), TRIM, rot=(R90 * 0.8, 0, 0), verts=14, bevel=0.01))
    s.small("Body", spin([(0.085, 0.0), (0.05, 0.014), (0.0, 0.02)], HEAD, axis="y", at=(0, 1.585, 0.565), steps=14, smooth=60))
    s.notes.setdefault("beams", []).append([0, 0.56, -1.6])
    if police:
        s.add("Body", box((0.16, 0.12, 0.07), (-0.16, 1.1, 0.53), BEACON, bevel=0.0 if s.plain else 0.02), box((0.16, 0.12, 0.07), (0.16, 1.1, 0.53), BLUEFLASH, bevel=0.0 if s.plain else 0.02))
        s.small("Body", sphere(0.15, (0.62, 1.05, 0.50), AIR_DARK, segs=16, rings=10), sphere(0.06, (0.62, 1.17, 0.46), HEAD, segs=10, rings=6))
    if not s.plain:
        s.add("Body", s.within(t, 0.028, box((2, 3.2, 0.03), (0, 0.4, 0.80), CABIN2, bevel=0.0), CABIN2))
        pilots(s, 0.38, 0.62, 1.12, w=0.46, m=TRIM, m2=PAINT, rows=[(-0.46, [-0.45, 0.0, 0.45], 1.14)], h=0.62)
        s.add("Body", box((0.50, 0.22, 0.46), (0, 1.52, 1.02), TRIM, bevel=0.04, segments=2), box((0.62, 0.34, 0.03), (0, 1.55, 1.27), TRIM, bevel=0.01, segments=1))
        dials(s, -0.22, 0.22, 1.00, 1.22, 1.405, 4)
        screens(s, (0.0,), 1.405, 0.90, 0.22, 0.14)
        # cyclic (it turns), collective, pedals
        o = kit_join([tube([(0, 0.10, 0), (0, 0.04, 0.20), (0, -0.04, 0.34), (0, -0.03, 0.42)], 0.013, STEEL, n=8), cyl(0.023, 0.12, (0, -0.03, 0.44), TRIM, verts=10, bevel=0.008)], "SteeringWheel")
        o.location = (-0.38, 0.98, 0.84)
        s.parts["SteeringWheel"], s.hinge["SteeringWheel"] = [o], None
        s.notes["moving"].append("SteeringWheel")
        s.notes["stick"] = True
        s.add("Body", tube([(-0.12, 0.35, 0.90), (-0.12, 0.72, 1.18)], 0.014, STEEL, n=8), cyl(0.024, 0.14, (-0.12, 0.76, 1.21), TRIM, rot=(-0.95, 0, 0), verts=10))
        for sx in (-1, 1):
            for e in (-0.1, 0.1):
                s.add("Body", box((0.08, 0.025, 0.13), (sx * 0.38 + e, 1.62, 0.98), STEEL, bevel=0.006, segments=1, rot=(-0.5, 0, 0)))
    s.notes["wheels"] = [["", 0.0, 0.10, -1.45, 0.10, False], ["", -1.05, 0.10, 1.05, 0.10, False], ["", 1.05, 0.10, 1.05, 0.10, False]]
    s.box((0, 0.2, 1.5), (1.55, 3.4, 1.75))
    s.box((0, -0.6, 2.6), (0.8, 2.3, 0.5))
    s.box((0, -3.9, 1.8), (0.4, 5.2, 0.45))
    s.box((0, -6.3, 2.2), (0.12, 0.9, 1.7))
    for sx in (1, -1):
        s.box((sx * 1.05, 0.2, 0.08), (0.12, 3.2, 0.12))
    s.notes.update(l=9.2, w=2.3, wr=0.1, front=-1.4, rear=1.0, body=2.4, roof=3.2)
    s.notes["loose"] = {"Boom": [6.0, 60.0], "Rotor": [5.0, 70.0], "TailRotor": [4.0, 8.0], "Fin": [7.0, 8.0]}


BLUEFLASH = mat("SirenBlue", "#2A6BFF", 0.2, emit="#2A6BFF")


def heli_police(s):
    heli(s, "POLICE", "#22304A", "#F4F1EA", True)


# ---------------------------------------------------------------- the beast: four engines, a hold you can drive a van into

def hauler(s):
    tone(PAINT, "#9AA5AE")
    tone(PAINT2, "#C8352B")
    fl = 1.35
    hy0, hy1 = -5.8, 6.6
    t, body = s.tube(thick=0.09, lining=CABIN, y0=-14.6, y1=12.4,
                     wid=[(-14.6, 0.30), (-10.5, 1.35), (-6.0, 2.30), (7.2, 2.30), (12.4, 1.75)],
                     bot=[(-14.6, 4.75), (-10.2, 4.15), (-9.55, 3.90), (-6.05, 0.96), (-5.6, 0.80), (7.4, 0.80), (12.4, 1.25)],
                     top=[(-14.6, 5.55), (-10.5, 5.55), (-6.0, 5.55), (7.6, 5.55), (9.4, 5.28), (12.4, 4.35)], pw=[(-14.6, 2.2), (-6.0, 3.4), (7.0, 3.4), (12.4, 2.3)],
                     nose=(4.2, 2.45), tail=(1.4, 5.1), step=0.45, keys=[hy0, hy1], n=22)
    if not s.plain:
        cut(body, prism([(hy0, 0.3), (hy0, fl + 0.02), (-9.05, 4.04), (-9.7, 3.6), (-9.7, 0.3)], "x", -1.86, 1.86))
        repaint(body, CUT, AIR_GREY)
    else:
        s.add("Body", solid([(-1.86, hy0 - 0.1, 0.95), (1.86, hy0 - 0.1, 0.95), (1.86, -9.5, 3.80), (-1.86, -9.5, 3.80)], [(0, 1, 2, 3)], AIR_DARK, out=False))
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        tag = "R" if sx > 0 else "L"
        s.mark(t, [(11.2, 2.95), (11.0, 3.25), (-9.0, 4.35), (-13.6, 4.95), (-13.6, 4.85), (-8.9, 4.05)], PAINT2, "x", sp)
        s.window(t, body, [(sx * 0.06, 4.28), (sx * 0.94, 4.22), (sx * 0.70, 4.84), (sx * 0.06, 4.94)], "PaneF" + tag, "y", (8.4, 12.4), corner=0.10, seal=0.045)
        s.window(t, body, [(9.35, 4.16), (10.42, 4.10), (10.05, 4.66), (9.35, 4.82)], "PaneS" + tag, "x", sp, corner=0.11, seal=0.04)
        s.window(t, body, [(8.45, 4.20), (9.20, 4.17), (9.20, 4.84), (8.45, 4.88)], "PaneT" + tag, "x", sp, corner=0.11, seal=0.04)
        s.window(t, body, [(sx * 0.35, 3.05), (sx * 1.05, 3.12), (sx * 1.05, 3.45), (sx * 0.35, 3.45)], "PaneN" + tag, "y", (9.0, 12.4), corner=0.10, seal=0.04)
        s.door_line(t, [(6.9, 1.5), (7.8, 1.5), (7.8, 3.3), (6.9, 3.3)], sx, w=0.03)
        if not s.plain:
            for i, y in enumerate((5.4, 2.4, -0.6, -3.6)):
                r = 0.24
                s.window(t, body, [(y + r * math.cos(2 * pi * k / 14), 3.55 + r * math.sin(2 * pi * k / 14)) for k in range(14)], "PaneH%d%s" % (i, tag), "x", sp, corner=0.0, seal=0.05, sealmat=STEEL)
        # the wheels live in long bulges
        pod(s, "Body", sx * 2.76, PAINT, y0=-4.7, y1=3.1, wid=[(-4.7, 0.30), (-0.9, 0.50), (3.1, 0.40)], bot=[(-4.7, 1.0), (-0.9, 0.62), (3.1, 0.72)], top=[(-4.7, 1.9), (-0.9, 2.25), (3.1, 2.05)],
            pw=3.0, nose=(1.5, 1.35), tail=(2.0, 1.5), step=0.4, n=12)
    s.words(t, "WE CARRY ANYTHING", 0.4, 2.62, 0.72, AIR_WHITE, out=0.012)
    for y in (8.2, 4.0, 0.9, -2.1, -5.4):
        s.line(t, y, w=0.014)
    s.add("Body", s.look(Tube(-2.2, 4.8, wid=[(-2.2, 0.9), (1.3, 1.95), (4.8, 1.2)], bot=5.50, top=[(-2.2, 5.7), (1.5, 6.46), (4.8, 5.8)], pw=2.6, nose=(1.6, 5.56), tail=(2.0, 5.56), step=0.5, n=12)).mesh(0.0, PAINT))
    wst = [(0.0, 3.55, 4.6, 5.82, 0.14), (2.3, 3.45, 4.4, 5.80, 0.14), (15.6, 0.75, 1.85, 5.55, 0.11)]
    s.wing("Wing", wst, PAINT, hinge=0.76, moving=[(2.5, 6.4, None), (6.5, 10.6, None), (10.8, 14.9, "Aileron")], tip=0.35,
           paint=lambda o: stripe(o, [((14.4, 0, 0), (1, 0, 0))], lambda c, n: PAINT2 if c.x > 14.4 else None))
    nav(s, "Wing", 15.9, 0.0, 5.55, r=0.07)
    k = 0
    for sx in (1, -1):
        tag = "R" if sx > 0 else "L"
        part = "Wing" + tag
        for i, (x, dy) in enumerate(((5.0, 0.0), (9.6, -0.95))):
            z = 5.42 - 0.05 * i
            pod(s, part, sx * x, PAINT, y0=0.2 + dy, y1=5.35 + dy, wid=[(0.2 + dy, 0.18), (2.2 + dy, 0.52), (5.35 + dy, 0.46)], bot=[(0.2 + dy, z - 0.12), (2.2 + dy, z - 0.72), (5.35 + dy, z - 0.60)],
                top=[(0.2 + dy, z + 0.12), (2.2 + dy, z + 0.42), (5.35 + dy, z + 0.40)], pw=2.4, nose=(0.55, z), tail=(1.4, z), step=0.4, n=12)
            s.small(part, box((0.34, 0.04, 0.20), (sx * x, 5.18 + dy, z - 0.42), BLACK, bevel=0.0))
            s.prop("Prop%d%s" % (i + 1, tag), sx * x, 5.38 + dy, z, 2.05, blades=6, chord=0.30, colour=PAINT2, spinner=0.30, long=0.62, way=sx)
            s.child["Prop%d%s" % (i + 1, tag)] = part
            s.notes["pipes"].append([sx * (x + 0.5), z, -(2.0 + dy)])
        for j, y in enumerate((1.15, -0.55, -2.25)):
            k += 1
            s.leg("Gear%d" % k, sx * 2.66, y, 0.50, 1.0, wide=0.28, twin=0.56, strut=0.12, fold=("up", 0.72))
        s.small(part, *lamp_in(s, sx * 3.6, 3.15, 5.80, 0.13))
    s.leg("Gear0", 0.0, 8.3, 0.44, 1.55, wide=0.24, twin=0.44, steer=True, strut=0.10, fold=("x", 1.5))
    # (the game counts its legs from the nose: front, left back, right back, the others after them)
    w = {q[0]: q for q in s.notes["wheels"]}
    s.notes["wheels"] = [w["Gear0"], w["Gear5"], w["Gear2"], w["Gear4"], w["Gear1"], w["Gear6"], w["Gear3"]]
    fst = [(5.35, -9.0, 5.0, 0, 0.12), (10.3, -12.6, 3.3, 0, 0.11)]
    s.wing("Fin", fst, PAINT, hinge=0.70, moving=[(5.9, 10.1, "Rudder")], fin=True)
    for sd in (1, -1):
        s.words(t, "FM", -12.5, 7.7, 1.7, PAINT2, sides=(sd,), on="Fin", x=on_fin(fst, sd), out=0.012)
    s.wing("Tail", [(0.0, -12.2, 3.3, 10.42, 0.10), (6.0, -14.1, 1.5, 10.36, 0.09)], PAINT, hinge=0.66, moving=[(0.3, 5.8, "Elevator")], tip=0.2)
    s.add("TailR", s.look(Tube(-15.9, -11.4, wid=0.26, bot=10.18, top=10.62, pw=2.0, nose=(1.2, 10.4), tail=(1.2, 10.4), step=0.5, n=8)).mesh(0.0, PAINT))
    beacon(s, 0, 1.5, 6.44, r=0.09)
    s.lamp("Body", 0, -14.65, 5.1, NAV_WHITE, 0.06)
    aerial(s, 0, 6.6, 5.52, 0.36)
    s.seat(-0.72, 8.85, 3.68)
    s.seat(0.72, 8.85, 3.68)
    if not s.plain:
        s.notes["seats"] = []
        add = lambda *o: s.add("Body", *o)
        zm, zl = (hy0 + hy1) / 2, hy1 - hy0
        add(box((3.86, zl, 0.06), (0, zm, fl - 0.03), FLOORM, bevel=0.0))
        for x in (-1.35, -0.55, 0.55, 1.35):
            add(box((0.20, zl - 0.1, 0.014), (x, zm, fl + 0.003), STEEL, bevel=0.0))
            for q in range(24):
                add(cyl(0.032, 0.17, (x, hy0 + 0.3 + q * (zl - 0.6) / 23, fl - 0.014), AIR_METAL, rot=(0, R90, 0), verts=8))
        for q in range(9):
            s.hoop(t, hy0 + 0.4 + q * (zl - 0.8) / 8, 0.12, 0.13, 0.09, CABIN2, a0=0.13)
        for z in (2.3, 3.1, 4.0):
            for sx in (1, -1):
                add(box((0.04, zl - 0.2, 0.06), (sx * 2.12, zm, z), CABIN2, bevel=0.0))
        for sx in (1, -1):
            add(box((0.06, 8.6, 0.46), (sx * 2.06, 0.6, fl + 0.72), CANVAS, bevel=0.015, segments=1))
            for q in range(9):
                add(box((0.07, 0.05, 0.54), (sx * 2.055, -3.7 + q * 1.07, fl + 0.72), AIR_GREY, bevel=0.0))
            for y in (5.0, 2.0, -1.0, -4.0):
                add(box((0.18, 0.9, 0.04), (sx * 0.95, y, 5.28), AIR_WHITE, bevel=0.01, segments=1), box((0.13, 0.82, 0.014), (sx * 0.95, y, 5.255), LAMPON, bevel=0.0))
            for q in range(7):
                add(tube([(sx * 1.72 + 0.05 * math.cos(a), hy0 + 1.0 + q * 1.7 + 0.05 * math.sin(a), fl + 0.012) for a in [2 * pi * i / 8 for i in range(8)]], 0.010, STEEL, n=3, closed=True))
        add(s.within(t, 0.085, box((6, 0.07, 6), (0, hy1 + 0.04, 3.2), CABIN, bevel=0.0), CABIN))
        add(box((0.86, 0.03, 1.86), (-0.9, hy1 - 0.01, fl + 0.96), CABIN2, bevel=0.012, segments=1), box((0.76, 0.02, 1.76), (-0.9, hy1 - 0.028, fl + 0.96), AIR_GREY, bevel=0.01, segments=1))
        add(text("MAX LOAD: YES", (0.75, hy1 - 0.02, fl + 1.7), 0.17, AIR_RED, rot=(R90, 0, 0), extrude=0.001))
        # the flight deck
        fz = 3.12
        add(s.within(t, 0.085, box((6, 5.0, 0.06), (0, 9.1, fz - 0.03), CABIN2, bevel=0.0), CABIN2))
        pilots(s, 0.72, 8.85, 3.68, w=0.58, m=AIR_GREEN, m2=SEAT2)
        for sx in (-1, 1):
            add(box((0.42, 0.44, 0.40), (sx * 0.72, 8.8, fz + 0.18), CABIN2, bevel=0.03, segments=1))
        add(s.within(t, 0.09, prism([(9.86, 3.1), (9.80, 4.04), (9.68, 4.14), (10.5, 4.22), (11.4, 3.7), (11.4, 3.5), (10.2, 3.1)], "x", -3, 3), TRIM))
        screens(s, (-1.05, -0.60, 0.0, 0.60, 1.05), 9.79, 3.80, 0.36, 0.30)
        add(box((0.44, 1.5, 0.44), (0, 9.15, fz + 0.28), TRIM, bevel=0.03, segments=1))
        for q in range(4):
            add(tube([(-0.105 + q * 0.07, 9.3, 3.62), (-0.105 + q * 0.07, 9.38, 3.82)], 0.012, STEEL, n=6), box((0.05, 0.045, 0.055), (-0.105 + q * 0.07, 9.385, 3.84), AIR_WHITE, bevel=0.01, segments=1))
        yoke(s, -0.72, 9.36, 3.86, w=0.38)
        yoke(s, 0.72, 9.36, 3.86, w=0.38)
    zm, zl = (hy0 + hy1) / 2, hy1 - hy0
    s.box((0, zm, 1.05), (4.4, zl, 0.60))
    for sx in (1, -1):
        s.box((sx * 2.20, zm, 3.2), (0.20, zl, 4.2))
        s.box((sx * 1.98, -7.4, 4.3), (0.20, 3.2, 2.0))
        s.box((sx * 2.72, -0.8, 1.42), (1.0, 7.2, 1.5))
        s.box((sx * 8.9, 1.2, 5.68), (13.6, 2.9, 0.38))
        s.box((sx * 5.0, 3.0, 5.35), (1.0, 4.8, 1.1))
        s.box((sx * 9.6, 2.1, 5.30), (1.0, 4.8, 1.1))
    s.box((0, zm, 5.45), (4.4, zl, 0.24))
    s.box((0, 8.3, 3.2), (4.2, 3.4, 4.6))
    s.box((0, 11.0, 2.7), (2.8, 2.2, 2.6))
    s.box((0, -8.8, 5.25), (3.2, 6.2, 0.55))
    s.box((0, -12.6, 5.1), (1.5, 3.6, 1.0))
    s.box((0, 1.3, 5.95), (4.6, 3.6, 0.5))
    s.box((0, -13.0, 7.9), (0.4, 4.0, 5.0))
    s.box((0, -13.7, 10.4), (12.4, 2.4, 0.24))
    s.notes.update(l=28.0, w=32.0, wr=0.5, front=-8.3, rear=2.25, body=5.5, roof=6.2)
    s.notes["loose"] = {"WingL": [15.0, 1200.0], "WingR": [15.0, 1200.0], "Fin": [12.0, 500.0], "TailL": [10.0, 200.0], "TailR": [10.0, 200.0]}
    for tag in "LR":
        for i in (1, 2):
            s.notes["loose"]["Prop%d%s" % (i, tag)] = [6.0, 120.0]


# ---------------------------------------------------------------- lighter than air

def balloon(s, look="stripes"):
    """A hot-air balloon: 24 gores, a wicker basket, a burner that roars now and then (the game does that)."""
    cols = {"stripes": ["#D23B3B", "#F4F1EA", "#F4B43A", "#F4F1EA"], "check": ["#1F6FB5", "#FFD23F"], "box": ["#C08A4E", "#B27C42"]}[look]
    m = [mat("Silk%d" % i, c, 0.55, 0.0) for i, c in enumerate(cols)]
    G = 12 if s.plain else 24
    H, z0 = 17.5, 3.0
    # half its width at every height (0 the mouth, 1 the crown)
    prof = [(0.0, 1.05), (0.06, 1.75), (0.14, 2.75), (0.24, 4.05), (0.36, 5.45), (0.48, 6.55), (0.60, 7.15), (0.70, 7.15), (0.80, 6.45), (0.88, 5.15), (0.94, 3.55), (0.98, 1.85), (1.0, 0.0)]
    if s.plain:
        prof = [prof[i] for i in (0, 2, 4, 6, 8, 10, 12)]
    else:
        # (rounder: more rows than were drawn, closer together where it turns over at the top)
        c = pchip(prof)
        ks = [i / 22.0 * 0.80 for i in range(23)] + [0.84, 0.88, 0.91, 0.94, 0.96, 0.98, 0.992, 1.0]
        prof = [(k, max(c(k), 0.0) if k < 1.0 else 0.0) for k in ks]
        prof[-2] = (0.992, 1.05)
    sub = 1 if s.plain else 3
    n = G * sub
    verts, faces, ids = [], [], []
    for k, r in prof:
        for i in range(n):
            a = 2 * pi * i / n
            f = (i % sub) / sub
            bulge = 1.0 + 0.030 * math.sin(pi * f) if sub > 1 else 1.0
            verts.append((r * bulge * math.cos(a), r * bulge * math.sin(a), z0 + H * k))
    for j in range(len(prof) - 1):
        k = (prof[j][0] + prof[j + 1][0]) / 2
        for i in range(n):
            q = (i + 1) % n
            faces.append((j * n + i, j * n + q, (j + 1) * n + q, (j + 1) * n + i))
            g = i // sub * (24 // G)
            if look == "stripes":
                c = (g // 2 + (1 if 0.42 < k < 0.62 else 0)) % 4
            elif look == "check":
                c = (g // 3 + int(k * 6.5)) % 2
            else:
                c = g // 12 % 2
            ids.append(c)
    me = bpy.data.meshes.new("Envelope")
    me.from_pydata(verts, [], faces)
    for q in m:
        me.materials.append(q)
    me.polygons.foreach_set("material_index", ids)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(60)
    me.update()
    e = bpy.data.objects.new("Envelope", me)
    bpy.context.collection.objects.link(e)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.001)
    outward(bm)
    bm.to_mesh(me)
    bm.free()
    s.add("Envelope", e)
    # how far out the cloth really is, at any height and any angle (its facets, not the ideal shape)
    hs = [z0 + H * k for k, _ in prof]
    rs = [q for _, q in prof]

    def rad(z, a=None):
        i = max(0, min(len(hs) - 2, next((k for k in range(len(hs) - 1) if z <= hs[k + 1]), len(hs) - 2)))
        q = lerp(rs[i], rs[i + 1], (z - hs[i]) / (hs[i + 1] - hs[i]))
        if a is None:
            return q * (1.03 if sub > 1 else 1.0)
        f = (a / (2 * pi) * n) % n
        j = int(f)
        k = [1.0 + 0.030 * math.sin(pi * ((m % sub) / sub)) if sub > 1 else 1.0 for m in (j, j + 1)]
        d = 2 * pi / n
        e = (f - j) * d
        return q * k[0] * k[1] * math.sin(d) / (k[0] * math.sin(e) + k[1] * math.sin(d - e))
    if look == "box":
        # a cardboard box that got ideas: tape round it, THIS WAY UP
        for (a, b), mm in (((0.60, 0.655), TAPE),):
            rows = [[Vector(((rad(z0 + H * k, q) + 0.02) * math.cos(q), (rad(z0 + H * k, q) + 0.02) * math.sin(q), z0 + H * k)) for q in [2 * pi * i / n for i in range(n + 1)]] for k in (a, (a + b) / 2, b)]
            s.add("Envelope", cover(rows, mm, "Tape"))
        for k in range(3):
            around(s, "FRAGILE", 1.55, z0 + H * 0.50, k * 2 * pi / 3, rad, AIR_RED)
            around(s, "THIS WAY UP", 0.85, z0 + H * 0.405, k * 2 * pi / 3, rad, AIR_DARK)
    if look == "check":
        for k in range(2):
            around(s, "PIVOT!", 2.3, z0 + H * 0.56, k * pi + pi / 2, rad, AIR_WHITE)
    # the skirt, the ropes, the burner
    n2 = 12 if s.plain else 32
    s.add("Envelope", spin([(1.05, z0), (0.95, z0 - 0.75)], m[0], axis="z", at=(0, 0, 0), steps=n2))
    for i in range(4 if s.plain else 8):
        a = 2 * pi * (i + 0.5) / (4 if s.plain else 8)
        c, d = math.cos(a), math.sin(a)
        s.add("Body", tube([(1.0 * c, 1.0 * d, z0 - 0.35), (0.62 * (1 if c > 0 else -1) * min(1, abs(c) * 1.4), 0.55 * (1 if d > 0 else -1) * min(1, abs(d) * 1.4), 1.98)], 0.012 if not s.plain else 0.03, STEEL, n=4))
    for sx in (1, -1):
        for sy in (1, -1):
            s.add("Body", tube([(sx * 0.62, sy * 0.55, 1.05), (sx * 0.62, sy * 0.55, 2.0)], 0.03, LEATHER, n=6 if not s.plain else 4))
        s.small("Body", tube([(sx * 0.62, -0.55, 2.0), (sx * 0.62, 0.55, 2.0)], 0.02, STEEL, n=6), tube([(-0.62, sx * 0.55, 2.0), (0.62, sx * 0.55, 2.0)], 0.02, STEEL, n=6))
        s.small("Body", cyl(0.09, 0.22, (sx * 0.16, 0, 2.02), STEEL, verts=14, bevel=0.02), tube([(sx * 0.16 + 0.08 * math.cos(a), 0.08 * math.sin(a), 2.16 + 0.02 * (k // 8)) for k in range(17) for a in [2 * pi * k / 8]], 0.012, IRON, n=5))
        s.small("Body", tube([(sx * 0.62, 0, 2.0), (0, 0, 2.0)], 0.018, STEEL, n=6))
    # the basket: woven, with a leather rim and a floor
    w, l, h, z1 = 0.70, 0.62, 1.05, 0.06
    if s.plain:
        s.add("Body", box((w * 2, l * 2, h), (0, 0, z1 + h / 2), WICKER, bevel=0.0))
    else:
        ring = rounded([(w, l), (-w, l), (-w, -l), (w, -l)], 0.16, 4)
        rows = 13
        per = []
        for a, b in zip(ring, ring[1:] + ring[:1]):
            m2 = max(1, int(round(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.11)))
            per += [(lerp(a[0], b[0], q / m2), lerp(a[1], b[1], q / m2)) for q in range(m2)]
        if len(per) % 2:
            per.append(((per[-1][0] + per[0][0]) / 2, (per[-1][1] + per[0][1]) / 2))
        k = len(per)
        for j in range(rows):
            z = z1 + 0.04 + (h - 0.08) * j / (rows - 1)
            f = 1.0 - 0.06 * (1.0 - j / (rows - 1))
            path = []
            for i, (x, y) in enumerate(per):
                q = f * (1.0 + (0.022 if (i + j) % 2 else -0.012))
                path.append((x * q, y * q, z))
            s.add("Body", sweep(path, 0.035, 0.082, WICKER if j % 4 else WICKER2, closed=True, bev=0.25))
        s.add("Body", box((w * 2 - 0.06, l * 2 - 0.06, 0.05), (0, 0, z1 + 0.03), WICKER2, bevel=0.0))
        s.add("Body", tube([(x * 1.0, y * 1.0, z1 + h) for x, y in per], 0.048, LEATHER, closed=True, n=8))
        for sx in (1, -1):
            s.add("Body", box((0.06, l * 1.2, 0.04), (sx * 0.45, 0, 0.03), WOODS, bevel=0.0))
        for x, y in ((0.78, 0.3), (0.78, -0.3), (-0.78, 0.0)):       # sandbags
            s.add("Body", sphere(0.14, (x, y, z1 + 0.62), CANVAS2, scale=(0.7, 0.9, 1.35), segs=12, rings=8), cyl(0.05, 0.08, (x, y, z1 + 0.82), ROPE, verts=8))
        for sx in (1, -1):
            s.add("Body", cyl(0.13, 0.60, (sx * 0.50, 0.42, z1 + 0.36), AIR_GREY, verts=16, bevel=0.05))
    s.notes["seats"] = [[-0.25, 0.10, 0.1], [0.3, 0.10, -0.15]]
    s.notes["burner"] = [0, 2.2, 0]
    if not s.plain:
        # (the cloth hangs behind when it moves)
        s.notes["moving"].append("Envelope")
        s.hinge["Envelope"] = Vector((0, 0, 2.0))
    s.box((0, 0, 0.55), (1.4, 1.24, 1.05))
    s.notes.update(l=1.3, w=1.45, wr=0.1, front=-0.4, rear=0.4, body=1.1, roof=20.5)


def around(s, txt, size, z, a, rad, material):
    """Letters round a balloon: they bend with it."""
    if s.plain and size < 1.0:
        return
    o = bake(text(txt, (0, 0, 0), size, material, rot=(0, 0, 0), extrude=0.0))
    o.data.transform(o.matrix_basis)
    o.matrix_basis = Matrix()
    bm = bmesh.new()
    bm.from_mesh(o.data)
    x0, x1 = min(v.co.x for v in bm.verts), max(v.co.x for v in bm.verts)
    st = size * 0.45 if s.plain else 0.12
    for i in range(int((x1 - x0) / st) + 1):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x0 + i * st, 0, 0), plane_no=(1, 0, 0))
    for i in range(-8, 9):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, i * size * 0.09, 0), plane_no=(0, 1, 0))
    for v in bm.verts:
        zz = z + v.co.y
        # (seen from outside it reads left to right)
        q = a + v.co.x / max(rad(zz), 1.0)
        r = rad(zz, q) + 0.022
        v.co = Vector((r * math.cos(q), r * math.sin(q), zz))
    bm.normal_update()
    bm.to_mesh(o.data)
    bm.free()
    s.add("Envelope", o)


WICKER = mat("AirWicker", "#B88A4C", 0.9)
WICKER2 = mat("AirWicker2", "#8F6432", 0.9)
CANVAS2 = mat("AirSand", "#D8C9A0", 0.95)
WOODS = mat("AirPlank", "#8A5A34", 0.8)


def balloon2(s):
    balloon(s, "check")


def balloon3(s):
    balloon(s, "box")


def blimp(s):
    """The company's airship: 40 metres of advertising."""
    tone(PAINT, "#E9ECEF")
    tone(PAINT2, "#C8352B")
    C = 8.6
    R = 5.2
    env = [(-20.0, 0.9), (-16.0, 2.6), (-9.0, 4.45), (0.0, R), (8.0, R * 0.985), (14.0, 4.35), (18.0, 3.2), (20.0, 2.4)]
    t = Tube(-20.0, 20.0, wid=env, bot=[(y, C - r) for y, r in env], top=[(y, C + r) for y, r in env], pw=2.0, nose=(5.2, C), tail=(1.6, C), step=1.0, keys=[], n=16 if s.plain else 26)
    s.lofts.append(t)
    e = s.look(t).mesh(0.0, PAINT)

    def pick(c, n):
        if c.y > 17.2:
            return PAINT2
        if c.y < -13.6:
            return PAINT2 if c.y < -14.6 else AIR_WHITE
        return None
    stripe(e, [((0, y, 0), (0, 1, 0)) for y in (17.2, -13.6, -14.6)], pick)
    s.add("Envelope", e)
    for sx in (1, -1):
        sp = (0.0, 20.0) if sx > 0 else (-20.0, 0.0)
        s.mark(t, [(15.0, C - 1.86), (15.4, C - 1.52), (-12.2, C - 1.52), (-12.0, C - 1.86)], PAINT2, "x", sp, d=0.02, on="Envelope")
        s.mark(t, [(14.6, C - 2.16), (14.8, C - 2.0), (-11.9, C - 2.0), (-11.8, C - 2.16)], NAVY, "x", sp, d=0.02, on="Envelope")
    s.words(t, "FRAGILE MOVERS", 1.6, C + 0.15, 2.9, LAMPTEXT, on="Envelope", out=0.05)
    s.words(t, "WE DROP BY", 1.6, C - 2.92, 1.05, NAVY, on="Envelope", out=0.05)
    if not s.plain:
        for i in range(8):      # the battens on its nose
            a = 2 * pi * (i + 0.5) / 8
            p = []
            for k in range(8):
                y = 19.96 - k * 0.62
                r = t.wid(y)
                p.append((math.cos(a) * (r + 0.03), y, C + math.sin(a) * (r + 0.03)))
            s.add("Envelope", sweep(p, 0.09, 0.05, AIR_GREY, up=Vector((math.cos(a), 0, math.sin(a))), bev=0.2))
        s.add("Envelope", cyl(0.35, 0.3, (0, 19.98, C), AIR_DARK, rot=(R90, 0, 0), verts=16, bevel=0.05))
        for y in (12.5, 7.0, 1.5, -4.0, -9.5):
            s.band(t, y - 0.03, y + 0.03, AIR_GREY, 0.012, "Envelope", 1)
    # four fins
    for i, a in enumerate((pi / 4, 3 * pi / 4, 5 * pi / 4, 7 * pi / 4)):
        st = [(2.0, -11.8, 5.2, 0, 0.09), (5.2, -14.6, 3.9, 0, 0.08)]
        o = [foil(st, PAINT, f1=0.72, fin=True, tip=0.0, plain=s.plain), foil([(2.4, -11.9, 5.1, 0, 0.09), (5.2, -14.6, 3.9, 0, 0.08)], PAINT2, f0=0.735, f1=1.0, fin=True, plain=s.plain)]
        for q in o:
            s.add("Envelope", moved(turned(q, a - R90), (0, 0, C)))
    # the gondola, with real windows
    g, body = s.tube(thick=0.04, lining=CABIN, name="Body", y0=-1.2, y1=6.2, wid=[(-1.2, 0.75), (2.0, 1.05), (6.2, 0.8)], bot=[(-1.2, 1.35), (1.0, 0.85), (6.2, 1.0)], top=[(-1.2, 3.75), (6.2, 3.65)],
                     pw=[(-1.2, 3.2), (6.2, 2.6)], nose=(1.5, 1.95), tail=(0.9, 2.5), step=0.24, n=16)
    stripe(body, [((0, 0, 1.5), (0, 0, 1))], lambda c, n: PAINT2 if c.z < 1.5 else None)
    for sx in (1, -1):
        sp = (0.0, 9.0) if sx > 0 else (-9.0, 0.0)
        tag = "R" if sx > 0 else "L"
        s.window(g, body, [(sx * 0.05, 1.75), (sx * 0.60, 1.75), (sx * 0.56, 2.75), (sx * 0.05, 2.80)], "PaneF" + tag, "y", (3.5, 9.0), corner=0.1)
        s.window(g, body, [(4.30, 1.72), (5.32, 1.75), (5.12, 2.75), (4.30, 2.80)], "PaneS" + tag, "x", sp, corner=0.12)
        for i, y in enumerate((3.55, 2.45, 1.35, 0.25)):
            s.window(g, body, [(y - 0.40, 1.80), (y + 0.40, 1.80), (y + 0.40, 2.65), (y - 0.40, 2.65)], "PaneC%d%s" % (i, tag), "x", sp, corner=0.14)
        # an engine on a boom at each side
        x = sx * 2.35
        s.add("Body", strut((sx * 0.8, 0.9, 1.9), (x, 0.9, 2.1), 0.10, 0.30, AIR_GREY), strut((sx * 0.75, 0.9, 2.9), (x, 0.9, 2.3), 0.07, 0.2, AIR_GREY))
        pod(s, "Body", x, PAINT2, y0=-0.35, y1=1.85, wid=[(-0.35, 0.2), (0.9, 0.36), (1.85, 0.28)], bot=[(-0.35, 2.0), (0.9, 1.80), (1.85, 1.92)], top=[(-0.35, 2.36), (0.9, 2.58), (1.85, 2.46)], pw=2.2,
            nose=(0.45, 2.18), tail=(0.3, 2.18), step=0.2, n=12)
        s.prop("Prop" + tag, x, -0.42, 2.18, 1.05, blades=3, chord=0.16, colour=AIR_GREY, spinner=0.14, long=-0.24, way=sx)
    s.leg("Gear0", 0.0, 2.2, 0.34, 1.0, wide=0.2, twin=0.4, strut=0.08)
    s.lamp("Envelope", 0, -20.0, C, NAV_WHITE, 0.1)
    s.lamp("Body", -1.0, 3.0, 1.3, NAV_RED, 0.05)
    s.lamp("Body", 1.0, 3.0, 1.3, NAV_GREEN, 0.05)
    beacon(s, 0, 0.0, C + R, part="Envelope", r=0.16)
    if not s.plain:
        s.add("Body", s.within(g, 0.038, box((4, 6.6, 0.04), (0, 2.5, 1.10), CARPET, bevel=0.0), CARPET))
        pilots(s, 0.40, 4.35, 1.55, w=0.48, m=PAINT2, m2=SEAT2, rows=[(3.0, [-0.55, 0.55], 1.5), (1.8, [-0.55, 0.55], 1.5), (0.6, [-0.55, 0.55], 1.5)], h=0.56)
        s.add("Body", s.within(g, 0.05, prism([(4.96, 1.1), (4.92, 1.68), (4.86, 1.74), (5.3, 1.78), (5.7, 1.5), (5.7, 1.1)], "x", -2, 2), TRIM))
        dials(s, -0.6, 0.6, 1.40, 1.66, 4.90, 5)
        yoke(s, -0.40, 4.72, 1.66, w=0.3)
    s.box((0, 2.5, 2.2), (2.0, 7.0, 2.6))
    s.box((0, 0.0, C), (7.4, 26.0, 7.4))
    s.box((0, 14.5, C), (5.0, 7.0, 5.0))
    s.box((0, -15.5, C), (3.6, 8.0, 3.6))
    s.notes.update(l=40.0, w=10.4, wr=0.3, front=-2.2, rear=0.0, body=13.8, roof=13.8)


NAVY = mat("AirNavy", "#1E2B45", 0.5)
LAMPTEXT = mat("TaxiSign", "#C8352B", 0.4, emit="#C8352B")


KINDS = {"air_freighter": freighter, "air_light": light, "air_biplane": biplane, "air_bizjet": bizjet, "air_liner": liner, "air_liner2": liner2, "air_flyboat": flyboat,
         "air_heli": heli, "air_heli_police": heli_police, "air_hauler": hauler, "air_balloon": balloon, "air_balloon2": balloon2, "air_balloon3": balloon3, "air_blimp": blimp}


def main():
    only = [k for k in os.environ.get("ONLY", "").split(",") if k]
    for kind, make in KINDS.items():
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


if __name__ == "__main__":
    main()
