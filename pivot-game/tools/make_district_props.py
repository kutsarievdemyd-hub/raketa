"""Props for the outer districts of Fragile Movers: the building site, Mega Mart, the gas
station, the self-storage yard and the school.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_district_props.py
Model front is Blender +Y (Godot -Z). Origins sit on the ground.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, METAL, RUBBER, WHITE, box, cyl, export, join, lathe, mat, reset, sphere, text  # noqa: E402

R90 = math.radians(90)

CHROME = mat("CartChrome", "#C9D0D8", 0.25, 0.9)
RED = mat("PlasticRed", "#D62828", 0.4)
SITE_YELLOW = mat("SiteYellow", "#FFB81C", 0.45, 0.2)
DARK = mat("DistrictDark", "#2B2F36", 0.5, 0.4)
GLASS = mat("CabGlass", "#9FC9E0", 0.05, 0.3)
CONCRETE = mat("SiteConcrete", "#A8A49C", 0.9)
WOOD = mat("PalletWood", "#C49A6C", 0.8)


def ftext(s, loc, size, material, extrude=0.006, rot_z=math.pi, name=None):
    """Text standing up, facing +Y when rot_z is pi (Blender text faces -Y by default)."""
    return text(s, loc, size, material, rot=(R90, 0, rot_z), extrude=extrude, name=name)


def rod(a, b, r, material, verts=6):
    """A thin cylinder from point a to point b."""
    ax, ay, az = a
    bx, by, bz = b
    dx, dy, dz = bx - ax, by - ay, bz - az
    ln = math.sqrt(dx * dx + dy * dy + dz * dz)
    if ln < 1e-5:
        return None
    mid = ((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2)
    # a cylinder points along +Z: tilt it by the angle from Z, then turn it round Z
    rx = math.acos(max(-1.0, min(1.0, dz / ln)))
    rz = math.atan2(dx, -dy) if (abs(dx) + abs(dy)) > 1e-6 else 0.0
    return cyl(r, ln, mid, material, rot=(rx, 0, rz), verts=verts)


def lattice(a, b, w, material, step=2.0, r=0.06):
    """A square lattice column from a to b (vertical only), w wide: corner posts and zigzags."""
    objs = []
    ax, ay, az = a
    h = b[2] - az
    c = [(-w / 2, -w / 2), (w / 2, -w / 2), (w / 2, w / 2), (-w / 2, w / 2)]
    for (x, y) in c:
        objs.append(box((r * 2, r * 2, h), (ax + x, ay + y, az + h / 2), material, bevel=0.0))
    n = int(h / step)
    for k in range(n):
        z0 = az + k * step
        z1 = z0 + step
        for i in range(4):
            p, q = c[i], c[(i + 1) % 4]
            objs.append(rod((ax + p[0], ay + p[1], z0), (ax + q[0], ay + q[1], z1), r * 0.6, material))
            objs.append(rod((ax + p[0], ay + p[1], z0), (ax + q[0], ay + q[1], z0), r * 0.6, material))
    return objs


# ------------------------------------------------------------------ Mega Mart

def shopping_cart():
    reset()
    parts = []
    # wire basket: wider at the back (handle end, -Y), narrower at the nose (+Y)
    z0, z1 = 0.48, 0.98
    yb, yf = -0.42, 0.45
    wb, wf = 0.29, 0.24
    for k in range(13):
        t = k / 12
        y = yb + (yf - yb) * t
        w = wb + (wf - wb) * t
        for s in (-1, 1):
            parts.append(rod((s * w, y, z0), (s * (w + 0.02), y + 0.03, z1), 0.006, CHROME))
    for k in range(9):
        x = -wf + 2 * wf * k / 8
        parts.append(rod((x, yf, z0), (x * 1.08, yf + 0.03, z1), 0.006, CHROME))
        xb = -wb + 2 * wb * k / 8
        parts.append(rod((xb, yb, z0 + 0.12), (xb * 1.05, yb + 0.03, z1), 0.006, CHROME))
    for z in (z0, z0 + 0.25, z1):
        parts.append(rod((-wb, yb, z), (-wf, yf, z), 0.009, CHROME))
        parts.append(rod((wb, yb, z), (wf, yf, z), 0.009, CHROME))
        parts.append(rod((-wf, yf, z), (wf, yf, z), 0.009, CHROME))
    parts.append(rod((-wb, yb, z1), (wb, yb, z1), 0.009, CHROME))
    for k in range(7):
        y = yb + (yf - yb) * k / 6
        parts.append(rod((-0.27, y, z0), (0.27, y, z0), 0.006, CHROME))
    # frame, bottom tray, legs
    for s in (-1, 1):
        parts.append(rod((s * 0.22, -0.5, 0.14), (s * 0.18, 0.5, 0.14), 0.014, CHROME))
        parts.append(rod((s * 0.24, -0.48, 0.14), (s * 0.27, -0.44, z0), 0.014, CHROME))
        parts.append(rod((s * 0.18, 0.46, 0.14), (s * 0.22, 0.4, z0), 0.014, CHROME))
        parts.append(rod((s * 0.28, -0.44, z1), (s * 0.29, -0.6, 1.02), 0.012, CHROME))
    for k in range(6):
        y = -0.4 + k * 0.16
        parts.append(rod((-0.2, y, 0.16), (0.2, y, 0.16), 0.005, CHROME))
    basket = join([p for p in parts if p is not None], "Cart")
    # red handle and the flip-down child seat
    cyl(0.022, 0.62, (0, -0.6, 1.02), RED, rot=(0, R90, 0), verts=16)
    box((0.5, 0.04, 0.2), (0, -0.4, 0.86), RED, bevel=0.01, rot=(0.25, 0, 0))
    # casters
    for x in (-0.2, 0.2):
        for y in (-0.44, 0.44):
            cyl(0.055, 0.03, (x, y, 0.058), RUBBER, rot=(0, R90, 0), verts=16)
            box((0.03, 0.05, 0.08), (x, y, 0.11), CHROME, bevel=0.0)
    export("shopping_cart.glb")


# ------------------------------------------------------------------ building site

def porta_potty():
    reset()
    blue = mat("PottyBlue", "#2E6FD6", 0.45)
    white = mat("PottyWhite", "#F1F1EC", 0.5)
    box((1.1, 1.1, 2.15), (0, 0, 1.1), blue, bevel=0.05)
    box((1.18, 1.18, 0.1), (0, 0, 0.05), blue, bevel=0.02)
    sphere(0.62, (0, 0, 2.17), white, scale=(1.0, 1.0, 0.28))
    cyl(0.06, 0.4, (0.35, -0.35, 2.35), white, verts=12)
    # the door: a slightly raised panel with a latch and the famous sign
    box((0.86, 0.04, 1.85), (0, 0.565, 1.05), mat("PottyDoor", "#2860C0", 0.45), bevel=0.02)
    box((0.04, 0.06, 0.18), (0.32, 0.6, 1.05), METAL, bevel=0.01)
    box((0.26, 0.02, 0.08), (0.12, 0.6, 1.3), RED, bevel=0.0)
    ftext("OCCUPIED", (0.12, 0.612, 1.3), 0.045, WHITE, extrude=0.002)
    for k in range(5):
        box((0.5, 0.02, 0.025), (0, 0.6, 1.72 + k * 0.05), INK, bevel=0.0)
    ftext("PORTA-JOHN", (0, 0.6, 0.55), 0.09, WHITE, extrude=0.003)
    export("porta_potty.glb")


def crane():
    """Tower crane: lattice mast, cab, jib toward +Y with a hanging couch."""
    reset()
    H = 38.0
    box((5.0, 5.0, 1.2), (0, 0, 0.6), CONCRETE, bevel=0.05)
    m = lattice((0, 0, 1.2), (0, 0, H), 1.8, SITE_YELLOW, step=2.0, r=0.08)
    join(m, "Mast")
    # slewing ring, cab, apex
    box((2.4, 2.4, 0.6), (0, 0, H + 0.3), SITE_YELLOW, bevel=0.05)
    box((1.4, 1.6, 1.8), (1.4, 1.2, H - 0.6), SITE_YELLOW, bevel=0.08)
    box((1.3, 0.05, 1.0), (1.4, 2.02, H - 0.4), GLASS, bevel=0.0)
    box((0.05, 1.4, 1.0), (2.11, 1.2, H - 0.4), GLASS, bevel=0.0)
    apex = []
    for (x, y) in [(-0.9, -0.9), (0.9, -0.9), (0.9, 0.9), (-0.9, 0.9)]:
        apex.append(rod((x, y, H + 0.6), (0, 0, H + 7.0), 0.09, SITE_YELLOW))
    join(apex, "Apex")
    # jib: a triangular lattice 42 m long
    L = 42.0
    jib = []
    for s in (-1, 1):
        jib.append(rod((s * 0.7, 0.9, H + 0.7), (s * 0.7, L, H + 0.7), 0.08, SITE_YELLOW))
    jib.append(rod((0, 0.9, H + 2.0), (0, L, H + 1.1), 0.08, SITE_YELLOW))
    n = int((L - 1) / 2.0)
    for k in range(n):
        y0 = 0.9 + k * 2.0
        y1 = y0 + 2.0
        ztop0 = H + 2.0 - 0.9 * (y0 / L)
        ztop1 = H + 2.0 - 0.9 * (y1 / L)
        for s in (-1, 1):
            jib.append(rod((s * 0.7, y0, H + 0.7), (0, y1, ztop1), 0.05, SITE_YELLOW))
            jib.append(rod((0, y0, ztop0), (s * 0.7, y1, H + 0.7), 0.05, SITE_YELLOW))
        jib.append(rod((-0.7, y0, H + 0.7), (0.7, y0, H + 0.7), 0.04, SITE_YELLOW))
    join(jib, "Jib")
    # counter-jib with concrete weights, tie bars from the apex
    cj = [rod((s * 0.8, -0.9, H + 0.7), (s * 0.8, -13.0, H + 0.7), 0.09, SITE_YELLOW) for s in (-1, 1)]
    for k in range(6):
        y = -1.0 - k * 2.4
        cj.append(rod((-0.8, y, H + 0.7), (0.8, y, H + 0.7), 0.05, SITE_YELLOW))
    cj.append(rod((0, 0, H + 7.0), (0, L * 0.55, H + 1.6), 0.04, DARK))
    cj.append(rod((0, 0, H + 7.0), (0, -12.5, H + 1.0), 0.04, DARK))
    join(cj, "CounterJib")
    for k in range(4):
        box((1.9, 0.6, 1.6), (0, -9.0 - k * 0.8, H - 0.2), CONCRETE, bevel=0.04)
    box((0.12, 13.0, 0.9), (0.95, -6.5, H + 1.1), WHITE, bevel=0.0)
    ftext("OOPS CONSTRUCTION", (1.02, -6.5, H + 1.1), 0.55, RED, rot_z=R90)
    ftext("OOPS CONSTRUCTION", (-1.02, -6.5, H + 1.1), 0.55, RED, rot_z=-R90)
    # trolley, cable, hook block and a couch hanging off it
    hy = 27.0
    box((1.4, 1.2, 0.35), (0, hy, H + 0.45), DARK, bevel=0.04)
    hz = 15.0
    for s in (-0.15, 0.15):
        rod((s, hy, H + 0.3), (s, hy, hz + 1.0), 0.018, INK)
    box((0.5, 0.35, 0.6), (0, hy, hz + 0.7), SITE_YELLOW, bevel=0.05)
    cyl(0.08, 0.4, (0, hy, hz + 0.25), DARK, verts=12)
    for (dx, dy) in [(-1.1, -0.4), (1.1, -0.4), (-1.1, 0.4), (1.1, 0.4)]:
        rod((0, hy, hz + 0.1), (dx, hy + dy, hz - 1.1), 0.012, INK)
    couch_c = mat("CraneCouch", "#C0504D", 0.85)
    box((2.3, 0.9, 0.45), (0, hy, hz - 1.4), couch_c, bevel=0.1)
    box((2.3, 0.25, 0.75), (0, hy - 0.4, hz - 0.95), couch_c, bevel=0.1)
    for s in (-1, 1):
        box((0.25, 0.9, 0.6), (s * 1.08, hy, hz - 1.1), couch_c, bevel=0.1)
    export("crane.glb")


def cement_mixer():
    reset()
    orange = mat("MixerOrange", "#F07B1E", 0.45)
    d = lathe([(0.08, -0.55), (0.35, -0.5), (0.48, -0.2), (0.5, 0.1), (0.4, 0.4), (0.22, 0.6), (0.2, 0.66)], orange,
              name="Drum", loc=(0, 0.1, 1.05))
    d.rotation_euler = (math.radians(-35), 0, 0)
    for s in (-1, 1):
        box((0.06, 0.06, 1.0), (s * 0.55, 0, 0.6), DARK, bevel=0.0)
        cyl(0.22, 0.1, (s * 0.65, -0.3, 0.22), RUBBER, rot=(0, R90, 0), verts=20)
    box((1.2, 0.08, 0.08), (0, 0, 1.05), DARK, bevel=0.0)
    box((0.06, 1.2, 0.06), (0, -0.2, 0.3), DARK, bevel=0.0, rot=(0.35, 0, 0))
    box((0.4, 0.3, 0.3), (0.45, -0.35, 0.75), DARK, bevel=0.03)
    export("cement_mixer.glb")


def excavator():
    reset()
    body_c = SITE_YELLOW
    for s in (-1, 1):
        box((0.7, 4.2, 0.85), (s * 1.25, 0, 0.45), RUBBER, bevel=0.3, segments=4)
        for k in range(5):
            cyl(0.22, 0.72, (s * 1.25, -1.6 + k * 0.8, 0.32), DARK, rot=(0, R90, 0), verts=16)
    box((1.6, 1.6, 0.35), (0, 0, 0.95), DARK, bevel=0.04)
    box((2.6, 3.2, 1.1), (0, -0.4, 1.65), body_c, bevel=0.12)
    box((2.5, 0.8, 1.0), (0, -2.0, 1.6), body_c, bevel=0.2)
    box((1.0, 1.2, 1.5), (-0.75, 0.6, 2.9), body_c, bevel=0.08)
    box((0.92, 0.05, 1.1), (-0.75, 1.22, 3.0), GLASS, bevel=0.0)
    box((0.05, 1.0, 1.0), (-1.26, 0.6, 3.0), GLASS, bevel=0.0)
    cyl(0.07, 0.8, (0.8, -1.4, 2.6), DARK, verts=12)
    # boom and stick, the bucket resting on the dirt
    boom = [rod((0.4, 1.0, 2.0), (0.4, 3.8, 4.4), 0.22, body_c, verts=10),
            rod((0.4, 3.8, 4.4), (0.4, 5.6, 1.6), 0.18, body_c, verts=10)]
    join(boom, "Boom")
    rod((0.4, 1.2, 1.6), (0.4, 3.2, 3.9), 0.08, METAL, verts=8)
    box((1.0, 0.9, 0.7), (0.4, 5.9, 0.9), DARK, bevel=0.1)
    for k in range(4):
        cyl(0.05, 0.18, (0.05 + k * 0.23, 6.35, 0.56), METAL, rot=(R90, 0, 0), r2=0.01, verts=8)
    ftext("DIG-O-MATIC", (-0.3, 1.215, 1.5), 0.2, INK, rot_z=math.pi)
    export("excavator.glb")


# ------------------------------------------------------------------ gas station

def gas_pump():
    reset()
    white = mat("PumpWhite", "#F4F4F0", 0.4)
    box((0.95, 0.55, 0.25), (0, 0, 0.12), CONCRETE, bevel=0.03)
    box((0.8, 0.45, 1.55), (0, 0, 1.0), white, bevel=0.05)
    box((0.84, 0.49, 0.28), (0, 0, 1.9), RED, bevel=0.05)
    ftext("GAS", (0, 0.25, 1.9), 0.16, WHITE, extrude=0.004)
    box((0.5, 0.02, 0.32), (0, 0.23, 1.42), INK, bevel=0.0)
    ftext("9.99", (0, 0.245, 1.45), 0.11, mat("PumpDigits", "#7CFC8A", 0.3, emit="#7CFC8A"), extrude=0.002)
    for k in range(3):
        box((0.12, 0.02, 0.07), (-0.2 + k * 0.2, 0.235, 1.12), [RED, mat("PumpYellow", "#FFD23F", 0.4), mat("PumpGreen", "#2DA44E", 0.4)][k], bevel=0.0)
    # nozzle in its holster and a hose that loops down
    box((0.1, 0.16, 0.22), (0.45, 0.05, 1.05), DARK, bevel=0.02)
    box((0.06, 0.24, 0.08), (0.48, 0.12, 1.12), INK, bevel=0.01, rot=(0.6, 0, 0))
    hose = [rod((0.45, 0.0, 1.6), (0.62, 0.05, 1.1), 0.025, INK, verts=8),
            rod((0.62, 0.05, 1.1), (0.58, 0.1, 0.55), 0.025, INK, verts=8),
            rod((0.58, 0.1, 0.55), (0.48, 0.1, 0.95), 0.025, INK, verts=8)]
    join(hose, "Hose")
    export("gas_pump.glb")


# ------------------------------------------------------------------ storage yard

def container(name, hexcol):
    """A 20 ft shipping container, doors at the -Y end."""
    reset()
    c = mat("Container_" + name, hexcol, 0.55, 0.25)
    dark = mat("ContainerEdge_" + name, hexcol, 0.6, 0.2)
    L, W, H = 6.06, 2.44, 2.59
    box((W - 0.12, L - 0.1, H - 0.1), (0, 0, H / 2), c, bevel=0.0)
    # corner posts and rails
    for x in (-W / 2 + 0.06, W / 2 - 0.06):
        for y in (-L / 2 + 0.06, L / 2 - 0.06):
            box((0.13, 0.13, H), (x, y, H / 2), dark, bevel=0.01)
        for z in (0.07, H - 0.07):
            box((0.14, L, 0.14), (x, 0, z), dark, bevel=0.01)
    # corrugation ribs on both long sides
    ribs = []
    n = 26
    for k in range(n):
        y = -L / 2 + 0.25 + k * (L - 0.5) / (n - 1)
        for s in (-1, 1):
            ribs.append(box((0.05, 0.1, H - 0.3), (s * (W / 2 - 0.04), y, H / 2), c, bevel=0.0))
    join(ribs, "Ribs")
    # doors with locking bars
    box((W - 0.2, 0.05, H - 0.25), (0, -L / 2 - 0.02, H / 2), c, bevel=0.0)
    for x in (-0.8, -0.35, 0.35, 0.8):
        cyl(0.025, H - 0.35, (x, -L / 2 - 0.08, H / 2), METAL, verts=8)
        box((0.08, 0.04, 0.18), (x + 0.06, -L / 2 - 0.08, 1.1), METAL, bevel=0.0)
    box((0.03, 0.06, H - 0.3), (0, -L / 2 - 0.06, H / 2), INK, bevel=0.0)
    for s, rz in ((1, R90), (-1, -R90)):
        ftext("FRAGILE FREIGHT", (s * (W / 2 + 0.03), 0.4, 1.75), 0.34, WHITE, extrude=0.004, rot_z=rz)
        ftext("THIS SIDE UP", (s * (W / 2 + 0.03), -1.2, 0.9), 0.2, WHITE, extrude=0.004, rot_z=rz)
        # ...with the arrow pointing down, of course
        cyl(0.13, 0.26, (s * (W / 2 + 0.03), 0.4, 0.9), WHITE, rot=(math.pi, 0, 0), r2=0.0, verts=3)
        box((0.02, 0.06, 0.3), (s * (W / 2 + 0.03), 0.4, 1.17), WHITE, bevel=0.0)
    export(name + ".glb")


def forklift():
    reset()
    orange = mat("ForkOrange", "#F28C28", 0.45)
    box((1.15, 1.9, 0.75), (0, -0.2, 0.62), orange, bevel=0.1)
    box((1.1, 0.5, 0.8), (0, -1.05, 0.95), DARK, bevel=0.12)
    box((0.5, 0.5, 0.12), (0, -0.4, 1.06), INK, bevel=0.04)
    box((0.5, 0.1, 0.5), (0, -0.62, 1.32), INK, bevel=0.04)
    cyl(0.16, 0.03, (0, 0.2, 1.4), INK, rot=(0.9, 0, 0), verts=16)
    # overhead guard
    for (x, y) in [(-0.5, -0.7), (0.5, -0.7), (-0.5, 0.5), (0.5, 0.5)]:
        box((0.07, 0.07, 1.3), (x, y, 1.6), DARK, bevel=0.0)
    for k in range(6):
        box((1.06, 0.05, 0.05), (0, -0.7 + k * 0.24, 2.25), DARK, bevel=0.0)
    # mast and forks
    for x in (-0.35, 0.35):
        box((0.09, 0.12, 2.6), (x, 0.85, 1.3), DARK, bevel=0.0)
        box((0.1, 1.15, 0.05), (x * 0.8, 1.45, 0.08), METAL, bevel=0.0)
        box((0.1, 0.05, 0.6), (x * 0.8, 0.9, 0.35), METAL, bevel=0.0)
    box((0.9, 0.06, 0.5), (0, 0.92, 0.45), DARK, bevel=0.0)
    for x, r in ((-0.6, 0.3), (0.6, 0.3)):
        cyl(r, 0.25, (x, 0.45, r), RUBBER, rot=(0, R90, 0), verts=20)
        cyl(0.24, 0.22, (x, -0.85, 0.24), RUBBER, rot=(0, R90, 0), verts=20)
    box((0.3, 0.04, 0.2), (0, -1.31, 1.05), mat("ForkPlate", "#FFD23F", 0.5), bevel=0.0)
    export("forklift.glb")


def pallet_boxes():
    reset()
    for y in (-0.42, 0.0, 0.42):
        box((1.2, 0.1, 0.1), (0, y, 0.05), WOOD, bevel=0.005)
    for k in range(7):
        box((0.14, 1.0, 0.025), (-0.53 + k * 0.177, 0, 0.115), WOOD, bevel=0.0)
    card = mat("PalletCardboard", "#B5835A", 0.85)
    for (x, y, z, s) in [(-0.3, -0.25, 0.33, 0.4), (0.3, -0.25, 0.33, 0.4), (-0.3, 0.25, 0.33, 0.4), (0.3, 0.25, 0.33, 0.4),
                         (-0.15, 0.0, 0.73, 0.4), (0.3, 0.1, 0.73, 0.4)]:
        box((0.58, 0.48, s), (x, y, z), card, bevel=0.01)
        box((0.1, 0.49, 0.01), (x, y, z + s / 2 + 0.002), mat("PalletTape", "#D8C08A", 0.4), bevel=0.0)
    wrap = mat("ShrinkWrap", "#E8F4FF", 0.1, 0.0)
    wrap.blend_method = "BLEND"
    wrap.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.25
    box((1.22, 1.02, 0.85), (0, 0, 0.56), wrap, bevel=0.03)
    export("pallet_boxes.glb")


# ------------------------------------------------------------------ school

def school_bus():
    reset()
    yel = mat("BusYellow", "#FFC20E", 0.45, 0.1)
    roof = mat("BusRoof", "#FFF2C2", 0.5)
    glass = mat("BusGlass", "#2C3A47", 0.1, 0.3)
    L = 10.4
    box((2.45, L - 1.6, 2.4), (0, -0.8, 1.75), yel, bevel=0.12)
    box((2.35, L - 1.7, 0.15), (0, -0.8, 3.0), roof, bevel=0.07)
    # the nose: hood, grille, bumper, lights
    box((2.2, 1.7, 1.0), (0, L / 2 - 0.95, 1.15), yel, bevel=0.18)
    box((1.3, 0.05, 0.6), (0, L / 2 - 0.08, 1.1), DARK, bevel=0.0)
    box((2.45, 0.22, 0.28), (0, L / 2 + 0.02, 0.55), INK, bevel=0.04)
    for s in (-1, 1):
        cyl(0.13, 0.05, (s * 0.85, L / 2 - 0.08, 1.25), mat("BusLamp", "#FFF6D0", 0.2, emit="#FFF2C0"), rot=(R90, 0, 0), verts=16)
        box((0.3, 0.05, 0.16), (s * 0.9, L / 2 - 1.66, 3.02), mat("BusAmber", "#FF9F1C", 0.3, emit="#FF9F1C"), bevel=0.0)
    box((2.2, 0.05, 1.0), (0, L / 2 - 1.66, 2.35), glass, bevel=0.0)
    box((2.3, 0.08, 0.36), (0, L / 2 - 1.66, 3.15), INK, bevel=0.02)
    ftext("SCHOOL BUS", (0, L / 2 - 1.6, 3.15), 0.22, mat("BusSignText", "#FFC20E", 0.4), extrude=0.004)
    # side windows, black rub rails, the stop arm
    for s, rz in ((1, R90), (-1, -R90)):
        x = s * 1.23
        for k in range(9):
            box((0.05, 0.8, 0.75), (x, 2.9 - k * 0.95, 2.35), glass, bevel=0.0)
        for z in (1.25, 1.65, 0.85):
            box((0.05, L - 1.7, 0.08), (x, -0.8, z), INK, bevel=0.0)
        ftext("SCHOOL DISTRICT 404", (x + s * 0.03, -1.0, 1.45), 0.2, INK, extrude=0.003, rot_z=rz)
    cyl(0.25, 0.04, (-1.33, 2.6, 1.9), RED, rot=(0, R90, 0), verts=8)
    ftext("STOP", (-1.36, 2.6, 1.9), 0.11, WHITE, extrude=0.003, rot_z=-R90)
    box((0.06, 1.8, 2.0), (0, -L / 2 + 0.81, 1.9), yel, bevel=0.0)
    box((1.0, 0.05, 1.6), (0, -L / 2 + 0.78, 1.95), mat("BusDoor", "#F2B400", 0.45), bevel=0.0)
    box((0.7, 0.04, 0.6), (0, -L / 2 + 0.76, 2.35), glass, bevel=0.0)
    for (y, r) in ((L / 2 - 1.2, 0.5), (-L / 2 + 2.2, 0.5)):
        for s in (-1, 1):
            cyl(r, 0.35, (s * 1.08, y, r), RUBBER, rot=(0, R90, 0), verts=24)
            cyl(r * 0.5, 0.37, (s * 1.08, y, r), METAL, rot=(0, R90, 0), verts=16)
    export("school_bus.glb")


def soccer_goal():
    reset()
    W, H, D = 7.32, 2.44, 1.8
    for x in (-W / 2, W / 2):
        cyl(0.06, H, (x, 0, H / 2), WHITE, verts=12)
        rod((x, 0, H), (x, -D, 0.0), 0.03, WHITE, verts=8)
        rod((x, -D, 0.0), (x, 0, 0.0), 0.03, WHITE, verts=8)
    cyl(0.06, W + 0.12, (0, 0, H), WHITE, rot=(0, R90, 0), verts=12)
    rod((-W / 2, -D, 0.0), (W / 2, -D, 0.0), 0.03, WHITE, verts=8)
    net = mat("GoalNet", "#FFFFFF", 0.6)
    net.blend_method = "BLEND"
    net.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.35
    strands = []
    for k in range(25):
        x = -W / 2 + W * k / 24
        strands.append(rod((x, 0, H), (x, -D, 0.0), 0.008, net, verts=4))
    for k in range(9):
        t = k / 8
        strands.append(rod((-W / 2, -D * t, H * (1 - t)), (W / 2, -D * t, H * (1 - t)), 0.008, net, verts=4))
    join(strands, "Net")
    export("soccer_goal.glb")


if __name__ == "__main__":
    for f in [shopping_cart, porta_potty, crane, cement_mixer, excavator, gas_pump, forklift, pallet_boxes,
              school_bus, soccer_goal]:
        f()
    container("container_red", "#B83A2E")
    container("container_blue", "#2E5A8C")
    container("container_green", "#3F7D4E")
    container("container_orange", "#E07A2E")
    print("ALL DISTRICT PROPS DONE")
