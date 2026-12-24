"""More cargo for Fragile Movers (on top of make_cargo.py): the odd things clients own.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_cargo_more.py
Writes .glb files into pivot-game/godot/assets/models/. Blender +Y is the front.
The game centres each item on its bounding box, so origins don't matter much.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, METAL, WHITE, box, cyl, export, join, lathe, mat, reset, sphere, text, torus  # noqa: E402

R90 = math.radians(90)

WOOD = mat("CargoWood", "#9C6B3F", 0.55)
WOOD_D = mat("CargoWoodDark", "#5E3B22", 0.5)
GOLD = mat("CargoGold", "#E0B24A", 0.3, 0.9)
CHROME = mat("CargoChrome", "#D5DAE0", 0.15, 1.0)
PORCELAIN = mat("Porcelain", "#F7F5EF", 0.15)


def rod(a, b, r, material, verts=8):
    ax, ay, az = a
    bx, by, bz = b
    dx, dy, dz = bx - ax, by - ay, bz - az
    ln = math.sqrt(dx * dx + dy * dy + dz * dz)
    mid = ((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2)
    rx = math.acos(max(-1.0, min(1.0, dz / ln)))
    rz = math.atan2(dx, -dy) if (abs(dx) + abs(dy)) > 1e-6 else 0.0
    return cyl(r, ln, mid, material, rot=(rx, 0, rz), verts=verts)


def arc(cx, cz, r, a0, a1, y, thick, material, n=8, width=0.04):
    """Box segments along an arc in the XZ plane (rockers, harp necks)."""
    parts = []
    for k in range(n):
        t0 = a0 + (a1 - a0) * k / n
        t1 = a0 + (a1 - a0) * (k + 1) / n
        p0 = (cx + r * math.cos(t0), y, cz + r * math.sin(t0))
        p1 = (cx + r * math.cos(t1), y, cz + r * math.sin(t1))
        mid = ((p0[0] + p1[0]) / 2, y, (p0[2] + p1[2]) / 2)
        ln = math.dist(p0, p1) * 1.08
        ang = math.atan2(p1[2] - p0[2], p1[0] - p0[0])
        parts.append(box((ln, width, thick), mid, material, bevel=0.005, rot=(0, -ang, 0)))
    return parts


def cactus():
    reset()
    green = mat("Cactus", "#3E8E4E", 0.7)
    rib = mat("CactusRib", "#2F6B3B", 0.75)
    pot = mat("Terracotta", "#C8643C", 0.8)
    lathe([(0.2, 0.0), (0.24, 0.02), (0.3, 0.38), (0.33, 0.4), (0.33, 0.46), (0.28, 0.46)], pot, name="Pot")
    cyl(0.27, 0.04, (0, 0, 0.42), mat("Soil", "#4A3020", 0.95), verts=24)
    cyl(0.17, 1.25, (0, 0, 1.06), green, verts=16)
    sphere(0.17, (0, 0, 1.68), green, segs=16, rings=8)
    for k in range(8):
        a = k / 8 * math.tau
        box((0.03, 0.03, 1.25), (math.cos(a) * 0.165, math.sin(a) * 0.165, 1.06), rib, bevel=0.0, rot=(0, 0, a))
    for s, h, l in ((1, 0.95, 0.3), (-1, 1.15, 0.24)):
        cyl(0.1, l, (s * (0.17 + l / 2), 0, h), green, rot=(0, R90, 0), verts=12)
        cyl(0.1, 0.38, (s * (0.17 + l), 0, h + 0.19), green, verts=12)
        sphere(0.1, (s * (0.17 + l), 0, h + 0.38), green, segs=12, rings=6)
    spine = mat("Spine", "#F4F1EA", 0.5)
    for k in range(40):
        a = k * 2.399
        z = 0.55 + (k % 20) * 0.06
        sphere(0.012, (math.cos(a) * 0.18, math.sin(a) * 0.18, z), spine, segs=6, rings=3)
    sphere(0.06, (0, 0, 1.86), mat("CactusFlower", "#FF6B9A", 0.5), scale=(1, 1, 0.6), segs=12, rings=6)
    export("cactus.glb")


def disco_ball():
    reset()
    mirror = mat("DiscoMirror", "#DDE3EA", 0.08, 1.0)
    import bpy
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.26, location=(0, 0, 0.3), segments=24, ring_count=12)
    o = bpy.context.object
    o.data.materials.append(mirror)
    for p in o.data.polygons:
        p.use_smooth = False
    cyl(0.03, 0.05, (0, 0, 0.58), INK, verts=12)
    torus(0.03, 0.008, (0, 0, 0.63), METAL, rot=(R90, 0, 0))
    for k in range(4):
        torus(0.022, 0.006, (0, 0, 0.68 + k * 0.035), METAL, rot=(R90, 0, k * R90))
    export("disco_ball.glb")


def moose_head():
    reset()
    fur = mat("MooseFur", "#6B4A2F", 0.85)
    snout = mat("MooseSnout", "#4E3522", 0.8)
    antler = mat("Antler", "#E2D3B0", 0.6)
    lathe([(0.0, 0.0), (0.32, 0.0), (0.36, 0.04), (0.36, 0.08), (0.0, 0.08)], WOOD_D, name="Plaque")
    import bpy
    p = bpy.context.object
    p.rotation_euler = (R90, 0, 0)
    p.location = (0, -0.08, 0.6)
    sphere(0.2, (0, 0.12, 0.62), fur, scale=(1.0, 1.2, 1.1))
    sphere(0.14, (0, 0.38, 0.52), fur, scale=(0.9, 1.6, 0.9))
    sphere(0.12, (0, 0.6, 0.47), snout, scale=(1.0, 0.8, 0.85))
    for s in (-1, 1):
        sphere(0.025, (s * 0.05, 0.69, 0.47), INK)
        sphere(0.035, (s * 0.12, 0.3, 0.66), mat("MooseEye", "#15161A", 0.1))
        sphere(0.07, (s * 0.2, 0.08, 0.8), fur, scale=(0.5, 0.3, 1.0), rot=(0, s * 0.6, 0))
        # palmate antlers with a few tines
        sphere(0.2, (s * 0.42, 0.05, 0.92), antler, scale=(1.4, 0.25, 0.8), rot=(0, s * -0.4, 0))
        rod((s * 0.12, 0.05, 0.78), (s * 0.3, 0.05, 0.88), 0.035, antler)
        for k in range(4):
            tx = s * (0.36 + k * 0.1)
            rod((tx, 0.05, 1.0), (tx + s * 0.03, 0.05, 1.12 + (k % 2) * 0.04), 0.02, antler)
    sphere(0.1, (0, 0.3, 0.32), fur, scale=(0.6, 0.6, 1.2))  # the dewlap
    box((0.24, 0.02, 0.07), (0, -0.03, 0.22), GOLD, bevel=0.005)
    text("GERALD SR.", (0, -0.015, 0.22), 0.035, INK, rot=(R90, 0, math.pi), extrude=0.002)
    export("moose_head.glb")


def rocking_chair():
    reset()
    parts = []
    for s in (-1, 1):
        parts += arc(0.0, 1.2, 1.15, math.radians(-118), math.radians(-62), s * 0.27, 0.05, WOOD, n=8, width=0.04)
    # the arc helper works in XZ; turn the runners to run front-to-back
    rockers = join(parts, "Rockers")
    rockers.rotation_euler = (0, 0, R90)
    for (x, y) in [(-0.25, -0.28), (0.25, -0.28), (-0.25, 0.22), (0.25, 0.22)]:
        box((0.045, 0.045, 0.42), (x, y, 0.27), WOOD, bevel=0.008)
    box((0.58, 0.55, 0.05), (0, -0.03, 0.47), WOOD, bevel=0.015)
    for x in (-0.25, 0.25):
        box((0.05, 0.05, 0.62), (x, -0.32, 0.8), WOOD, bevel=0.01, rot=(-0.15, 0, 0))
        box((0.06, 0.5, 0.04), (x * 1.08, -0.05, 0.7), WOOD, bevel=0.012)
        box((0.04, 0.04, 0.22), (x * 1.08, 0.18, 0.59), WOOD, bevel=0.008)
    box((0.58, 0.05, 0.1), (0, -0.37, 1.1), WOOD, bevel=0.015, rot=(-0.15, 0, 0))
    for k in range(5):
        box((0.03, 0.025, 0.55), (-0.2 + k * 0.1, -0.34, 0.8), WOOD_D, bevel=0.005, rot=(-0.15, 0, 0))
    box((0.5, 0.45, 0.06), (0, -0.02, 0.52), mat("ChairCushion", "#C0504D", 0.85), bevel=0.025)
    export("rocking_chair.glb")


def lava_lamp():
    reset()
    lathe([(0.0, 0.0), (0.11, 0.0), (0.08, 0.16), (0.06, 0.17)], CHROME, name="Base")
    glass = mat("LavaGlass", "#FF3D6E", 0.05, emit="#FF3D6E")
    glass.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.2
    lathe([(0.06, 0.17), (0.075, 0.2), (0.055, 0.42), (0.035, 0.44)], glass, name="Glass")
    blob = mat("LavaBlob", "#FFB020", 0.3, emit="#FFB020")
    sphere(0.035, (0, 0, 0.24), blob, scale=(1, 1, 1.4))
    sphere(0.025, (0.01, 0, 0.33), blob)
    sphere(0.02, (-0.01, 0.01, 0.39), blob, scale=(1, 1, 1.5))
    lathe([(0.035, 0.44), (0.03, 0.5), (0.0, 0.5)], CHROME, name="Cap")
    export("lava_lamp.glb")


def toilet():
    reset()
    lathe([(0.0, 0.0), (0.15, 0.0), (0.12, 0.2), (0.18, 0.34), (0.22, 0.4), (0.0, 0.4)], PORCELAIN, name="Bowl")
    import bpy
    b = bpy.context.object
    b.scale = (1.0, 1.25, 1.0)
    b.location = (0, 0.05, 0)
    torus(0.18, 0.03, (0, 0.06, 0.42), PORCELAIN, rot=(0, 0, 0))
    bpy.context.object.scale = (1.0, 1.25, 1.0)
    box((0.42, 0.04, 0.5), (0, -0.2, 0.68), PORCELAIN, bevel=0.03, rot=(-0.15, 0, 0))  # the lid, up
    box((0.46, 0.2, 0.4), (0, -0.3, 0.6), PORCELAIN, bevel=0.03)
    box((0.48, 0.22, 0.04), (0, -0.3, 0.82), PORCELAIN, bevel=0.015)
    box((0.08, 0.03, 0.02), (0.16, -0.19, 0.74), CHROME, bevel=0.005)
    box((0.3, 0.2, 0.4), (0, -0.12, 0.2), PORCELAIN, bevel=0.04)
    export("toilet.glb")


def armor():
    reset()
    steel = mat("ArmorSteel", "#B9C1CA", 0.25, 0.9)
    dark = mat("ArmorDark", "#5B626B", 0.35, 0.8)
    cyl(0.32, 0.08, (0, 0, 0.04), WOOD_D, verts=24)
    for s in (-1, 1):
        box((0.12, 0.24, 0.08), (s * 0.12, 0.04, 0.12), steel, bevel=0.03)
        cyl(0.07, 0.42, (s * 0.12, 0, 0.36), steel, verts=16)
        sphere(0.075, (s * 0.12, 0.02, 0.58), dark)
        cyl(0.08, 0.38, (s * 0.12, 0, 0.78), steel, verts=16)
        sphere(0.13, (s * 0.25, 0, 1.38), steel, scale=(1, 1, 0.75))
        cyl(0.06, 0.3, (s * 0.3, 0, 1.18), steel, verts=16, rot=(0, s * 0.15, 0))
        sphere(0.06, (s * 0.32, 0.0, 1.02), dark)
        cyl(0.055, 0.26, (s * 0.33, 0.05, 0.87), steel, verts=16, rot=(0.3, 0, 0))
        box((0.09, 0.1, 0.12), (s * 0.33, 0.12, 0.73), dark, bevel=0.03)
    box((0.38, 0.24, 0.16), (0, 0, 0.98), steel, bevel=0.06)
    box((0.42, 0.26, 0.42), (0, 0, 1.24), steel, bevel=0.1)
    box((0.06, 0.02, 0.3), (0, 0.13, 1.25), dark, bevel=0.01)
    cyl(0.06, 0.08, (0, 0, 1.5), dark, verts=16)
    sphere(0.14, (0, 0, 1.66), steel, scale=(1, 1.1, 1.15))
    for k in range(3):
        box((0.16, 0.02, 0.012), (0, 0.15, 1.66 + k * 0.03 - 0.03), INK, bevel=0.0)
    sphere(0.06, (0, -0.02, 1.84), mat("Plume", "#D62828", 0.8), scale=(0.6, 1.8, 1.2))
    rod((0.42, 0.1, 0.1), (0.42, 0.1, 2.05), 0.02, WOOD_D)
    box((0.04, 0.24, 0.2), (0.42, 0.18, 1.88), steel, bevel=0.01)
    export("armor.glb")


def cake():
    reset()
    icing = mat("Icing", "#FFF8EE", 0.45)
    pink = mat("IcingPink", "#FF9EC2", 0.4)
    cyl(0.36, 0.02, (0, 0, 0.01), CHROME, verts=32)
    for k, (r, h) in enumerate([(0.3, 0.2), (0.22, 0.17), (0.15, 0.15)]):
        z = 0.02 + sum([0.2, 0.17, 0.15][:k])
        cyl(r, h, (0, 0, z + h / 2), icing, verts=32, bevel=0.01)
        torus(r, 0.018, (0, 0, z + h), pink)
        torus(r, 0.014, (0, 0, z + 0.01), pink)
        for j in range(10 - k * 2):
            a = j / (10 - k * 2) * math.tau
            sphere(0.022, (math.cos(a) * r, math.sin(a) * r, z + h * 0.5), mat("Rose", "#FF5C8A", 0.5), segs=8, rings=4)
    top = 0.02 + 0.52
    for s, col in ((-1, "#1E2A3A"), (1, "#FFFFFF")):
        cyl(0.025, 0.09, (s * 0.035, 0, top + 0.045), mat("Topper" + col, col, 0.4), verts=10, r2=0.012)
        sphere(0.018, (s * 0.035, 0, top + 0.105), mat("ToperHead", "#F2C9A0", 0.6), segs=8, rings=4)
    export("cake.glb")


def flamingo():
    reset()
    pink = mat("FloatPink", "#FF7FB0", 0.25)
    torus(0.42, 0.17, (0, 0, 0.17), pink)
    neck = []
    for k in range(22):
        t = k / 21
        # an S: up out of the ring, back, then forward again at the head
        y = 0.4 - 0.22 * math.sin(t * math.pi * 1.15) + 0.05 * t
        z = 0.28 + t * 0.85
        neck.append(sphere(0.08 - t * 0.02, (0, y, z), pink, segs=12, rings=6))
    join(neck, "Neck")
    hy = 0.4 - 0.22 * math.sin(math.pi * 1.15) + 0.05
    sphere(0.1, (0, hy + 0.04, 1.17), pink, scale=(0.9, 1.3, 0.9))
    cyl(0.045, 0.16, (0, hy + 0.19, 1.12), mat("Beak", "#F4F1EA", 0.4), rot=(1.9, 0, 0), r2=0.02, verts=10)
    cyl(0.02, 0.05, (0, hy + 0.26, 1.09), INK, rot=(1.9, 0, 0), r2=0.005, verts=8)
    for s in (-1, 1):
        sphere(0.018, (s * 0.06, hy + 0.1, 1.21), INK, segs=8, rings=4)
    sphere(0.16, (0, -0.42, 0.3), pink, scale=(0.6, 1.0, 1.0))  # tail
    export("flamingo.glb")


def chandelier():
    reset()
    crystal = mat("Crystal", "#E6F4FF", 0.02, 0.1)
    crystal.blend_method = "BLEND"
    crystal.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.55
    bulb = mat("CandleBulb", "#FFF4D6", 0.2, emit="#FFE9B0")
    cyl(0.1, 0.06, (0, 0, 0.92), GOLD, verts=20, r2=0.04)
    for k in range(4):
        torus(0.025, 0.007, (0, 0, 0.84 - k * 0.04), GOLD, rot=(R90, 0, k * R90))
    rod((0, 0, 0.72), (0, 0, 0.2), 0.02, GOLD)
    sphere(0.07, (0, 0, 0.3), GOLD)
    torus(0.3, 0.012, (0, 0, 0.32), GOLD)
    for k in range(6):
        a = k / 6 * math.tau
        x, y = math.cos(a) * 0.3, math.sin(a) * 0.3
        rod((0, 0, 0.3), (x, y, 0.36), 0.012, GOLD)
        cyl(0.03, 0.03, (x, y, 0.37), GOLD, verts=12)
        cyl(0.012, 0.08, (x, y, 0.42), WHITE, verts=8)
        sphere(0.025, (x, y, 0.48), bulb, segs=8, rings=4, scale=(1, 1, 1.5))
        for j in range(2):
            b = a + math.pi / 6 + j * 0.25
            cyl(0.02, 0.08, (math.cos(b) * 0.27, math.sin(b) * 0.27, 0.25), crystal, verts=6, r2=0.0, rot=(math.pi, 0, 0))
    for k in range(10):
        a = k / 10 * math.tau
        cyl(0.025, 0.1, (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.13), crystal, verts=6, r2=0.0, rot=(math.pi, 0, 0))
    sphere(0.045, (0, 0, 0.08), crystal, segs=8, rings=4, scale=(1, 1, 1.5))
    export("chandelier.glb")


def treadmill():
    reset()
    body = mat("TreadGrey", "#3A3F48", 0.5, 0.3)
    belt = mat("TreadBelt", "#15161A", 0.9)
    box((0.78, 1.7, 0.16), (0, -0.1, 0.12), body, bevel=0.04)
    box((0.56, 1.6, 0.02), (0, -0.12, 0.21), belt, bevel=0.0)
    for s in (-1, 1):
        box((0.08, 1.6, 0.04), (s * 0.33, -0.12, 0.21), mat("TreadSide", "#C9CED6", 0.4, 0.4), bevel=0.01)
        rod((s * 0.33, 0.68, 0.2), (s * 0.3, 0.8, 1.2), 0.035, body)
        rod((s * 0.3, 0.6, 1.0), (s * 0.3, 0.25, 1.0), 0.025, CHROME)
    box((0.7, 0.3, 0.14), (0, 0.78, 1.25), body, bevel=0.04, rot=(-0.5, 0, 0))
    box((0.36, 0.02, 0.1), (0, 0.69, 1.27), mat("TreadScreen", "#7CFC8A", 0.3, emit="#5BD96A"), bevel=0.0, rot=(-0.5, 0, 0))
    rod((-0.3, 0.6, 1.0), (0.3, 0.6, 1.0), 0.025, CHROME)
    box((0.3, 0.02, 0.06), (0, -0.92, 0.2), mat("TreadSticker", "#FFD23F", 0.5), bevel=0.0)
    export("treadmill.glb")


def harp():
    reset()
    parts = []
    cyl(0.05, 1.55, (0, 0.32, 0.85), GOLD, verts=16)
    sphere(0.08, (0, 0.32, 1.66), GOLD)
    cyl(0.09, 0.08, (0, 0.32, 0.08), GOLD, verts=16)
    box((0.34, 0.5, 0.1), (0, 0.05, 0.05), WOOD, bevel=0.02)
    # the soundboard leans back; the neck curves over the top
    box((0.18, 0.08, 1.35), (0, -0.2, 0.78), WOOD, bevel=0.03, rot=(0.25, 0, 0))
    for k in range(9):
        t = k / 8
        y = -0.35 + t * 0.67
        z = 1.42 + 0.14 * math.sin(t * math.pi) + t * 0.2
        parts.append(sphere(0.05, (0, y, z), WOOD_D, segs=10, rings=5))
    join(parts, "Neck")
    string = mat("HarpString", "#F4F1EA", 0.4)
    for k in range(14):
        t = (k + 0.5) / 14
        ys = -0.36 + t * 0.32
        zs = 0.16 + t * 1.22
        yn = -0.35 + t * 0.65
        zn = 1.42 + 0.14 * math.sin(t * math.pi) + t * 0.2 - 0.04
        rod((0, ys + 0.03, zs), (0, yn, zn), 0.004, string, verts=4)
    export("harp.glb")


if __name__ == "__main__":
    for f in [cactus, disco_ball, moose_head, rocking_chair, lava_lamp, toilet, armor, cake, flamingo, chandelier,
              treadmill, harp]:
        f()
    print("ALL CARGO DONE")
