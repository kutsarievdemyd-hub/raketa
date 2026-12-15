"""City props for Fragile Movers (street furniture, houses, rooftop clutter).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_city_props.py
Model front is Blender +Y (Godot -Z).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, METAL, RUBBER, WHITE, box, cyl, export, join, mat, reset, sphere, text, torus  # noqa: E402

R90 = math.radians(90)

DARK = mat("StreetDark", "#2B2F36", 0.5, 0.4)
GLOW = mat("LampGlow", "#FFE6B0", 0.3, emit="#FFE2A0")
RED = mat("Red", "#D62828", 0.45)
YELLOW = mat("Yellow", "#FFD23F", 0.5)
GREEN = mat("GreenLight", "#2DD36F", 0.3, emit="#2DD36F")
RED_L = mat("RedLight", "#FF3B3B", 0.3, emit="#FF3B3B")
AMBER = mat("AmberOff", "#5A4A1A", 0.4)
GLASS = mat("ShelterGlass", "#BFE3F5", 0.05, 0.2)
GLASS.blend_method = "BLEND"
GLASS.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.3
WOOD_W = mat("FenceWhite", "#F4F1EA", 0.6)
BLUE = mat("MailBlue", "#2E5AAC", 0.4, 0.3)


def ftext(s, loc, size, material, extrude=0.006, name=None):
    return text(s, loc, size, material, rot=(R90, 0, math.pi), extrude=extrude, name=name)


def street_lamp():
    reset()
    cyl(0.16, 0.3, (0, 0, 0.15), DARK, r2=0.1)
    cyl(0.06, 4.6, (0, 0, 2.4), DARK)
    cyl(0.04, 1.2, (0, 0.5, 4.75), DARK, rot=(R90, 0, 0))
    box((0.35, 0.5, 0.12), (0, 1.05, 4.75), DARK, bevel=0.04)
    box((0.28, 0.4, 0.04), (0, 1.05, 4.68), GLOW, bevel=0.01)
    export("street_lamp.glb")


def traffic_light():
    reset()
    cyl(0.08, 4.2, (0, 0, 2.1), YELLOW)
    cyl(0.05, 2.4, (0, 1.2, 4.1), YELLOW, rot=(R90, 0, 0))
    for y in (1.6, 2.4):
        box((0.36, 0.3, 1.0), (0, y, 3.6), YELLOW, bevel=0.06)
        for k, m in enumerate([RED_L, AMBER, GREEN]):
            cyl(0.1, 0.05, (0, y - 0.16, 3.92 - k * 0.32), m if k != 1 else AMBER, rot=(R90, 0, 0))
            box((0.26, 0.12, 0.03), (0, y - 0.2, 4.03 - k * 0.32), INK, bevel=0.0)
    export("traffic_light.glb")


def bus_stop():
    reset()
    box((3.2, 1.4, 0.1), (0, 0, 2.55), DARK, bevel=0.03)
    for x in (-1.5, 1.5):
        box((0.08, 0.08, 2.5), (x, -0.6, 1.25), DARK, bevel=0.02)
        box((0.04, 1.2, 2.0), (x, 0, 1.3), GLASS, bevel=0.01)
    box((3.0, 0.04, 2.0), (0, -0.62, 1.3), GLASS, bevel=0.01)
    box((2.4, 0.45, 0.06), (0, -0.35, 0.5), mat("BenchWood", "#A0683D", 0.6), bevel=0.02)
    # ad poster
    box((1.2, 0.03, 1.7), (1.0, -0.58, 1.3), mat("Poster", "#FF7A1A", 0.6), bevel=0.0)
    ftext("FRAGILE\nMOVERS\nINC.\n\nWe try.", (1.0, -0.56, 1.35), 0.13, mat("PosterInk", "#FFF6E5", 0.6))
    box((0.6, 0.06, 0.25), (-1.0, 0.68, 2.3), YELLOW, bevel=0.02)
    ftext("BUS 9\n(eventually)", (-1.0, 0.72, 2.3), 0.07, INK)
    export("bus_stop.glb")


def mailbox_blue():
    reset()
    box((0.5, 0.5, 0.8), (0, 0, 0.6), BLUE, bevel=0.05)
    cyl(0.25, 0.5, (0, 0, 1.0), BLUE, rot=(0, R90, 0))
    for x in (-0.2, 0.2):
        box((0.06, 0.06, 0.2), (x, 0, 0.1), DARK, bevel=0.01)
    box((0.3, 0.02, 0.05), (0, 0.26, 0.95), DARK, bevel=0.0)
    export("mailbox_blue.glb")


def house(name, wall_hex, roof_hex, door_hex):
    """A small suburban house, front (+Y) with a porch. 8 x 7 m, origin at front-center ground."""
    reset()
    wall = mat("HouseWall" + name, wall_hex, 0.8)
    roofm = mat("HouseRoof" + name, roof_hex, 0.7)
    trim = mat("Trim", "#FFFDF4", 0.5)
    door = mat("HouseDoor" + name, door_hex, 0.5)
    win = mat("HouseWindow", "#FFE2A8", 0.2, emit="#FFD58A")
    D = 7.0
    box((8.0, D, 3.0), (0, -D / 2, 1.5), wall, bevel=0.05)
    # pitched roof: two slabs
    for s in (-1, 1):
        box((8.6, 4.2, 0.18), (0, -D / 2 + s * 1.75, 3.95), roofm, bevel=0.05,
            rot=(math.radians(-32 * s), 0, 0))
    # gable triangles (approximated with a rotated box clipped by the roof)
    box((7.9, 0.2, 2.0), (0, -0.12, 3.4), wall, bevel=0.02, rot=(0, 0, 0))
    box((7.9, 0.2, 2.0), (0, -D + 0.12, 3.4), wall, bevel=0.02)
    cyl(0.35, 1.6, (2.8, -D / 2 - 1.0, 5.0), mat("Chimney", "#8C4B3A", 0.8), verts=4)
    # porch, steps, railing, door, windows
    box((3.2, 1.8, 0.3), (0, 0.9, 0.15), mat("Porch", "#B98A57", 0.7), bevel=0.03)
    box((1.4, 0.4, 0.15), (0, 1.95, 0.075), mat("Porch", "#B98A57", 0.7), bevel=0.02)
    for x in (-1.5, 1.5):
        cyl(0.07, 2.4, (x, 1.7, 1.5), trim)
    box((3.4, 2.0, 0.1), (0, 0.9, 2.7), roofm, bevel=0.03)
    box((1.0, 0.08, 2.0), (0, 0.02, 1.3), door, bevel=0.02)
    sphere(0.05, (0.35, 0.08, 1.25), METAL)
    for x in (-2.6, 2.6):
        box((1.3, 0.06, 1.1), (x, 0.01, 1.6), win, bevel=0.01)
        box((1.5, 0.1, 0.12), (x, 0.05, 1.0), trim, bevel=0.02)
        box((0.08, 0.08, 1.1), (x, 0.06, 1.6), trim, bevel=0.0)
        # flower box
        box((1.3, 0.25, 0.2), (x, 0.15, 0.95), mat("FlowerBox", "#7A4B2A", 0.7), bevel=0.02)
        for k in range(5):
            sphere(0.08, (x - 0.5 + k * 0.25, 0.15, 1.1), mat("Flower%d" % (k % 3), ["#FF6B9A", "#FFD23F", "#B388FF"][k % 3], 0.6))
    export(name + ".glb")


def picket_fence():
    """4 m section, centered."""
    reset()
    for i in range(17):
        x = -2.0 + i * 0.25
        box((0.09, 0.03, 0.9), (x, 0, 0.45), WOOD_W, bevel=0.01)
        box((0.064, 0.03, 0.064), (x, 0, 0.92), WOOD_W, bevel=0.0, rot=(0, math.radians(45), 0))
    for z in (0.25, 0.7):
        box((4.1, 0.04, 0.08), (0, -0.03, z), WOOD_W, bevel=0.01)
    export("picket_fence.glb")


def fountain():
    reset()
    stone = mat("Stone", "#C9C2B2", 0.8)
    water = mat("Water", "#5AB3E6", 0.05, 0.1)
    cyl(3.0, 0.6, (0, 0, 0.3), stone, verts=48, bevel=0.06)
    cyl(2.75, 0.62, (0, 0, 0.32), water, verts=48)
    cyl(0.4, 1.6, (0, 0, 1.0), stone, verts=24, bevel=0.04)
    cyl(1.0, 0.2, (0, 0, 1.8), stone, verts=32, bevel=0.04)
    cyl(0.9, 0.21, (0, 0, 1.82), water, verts=32)
    # a fish statue spitting water, of course
    sphere(0.35, (0, 0, 2.3), mat("FishGold", "#F2A541", 0.3, 0.6), scale=(1, 0.6, 0.8))
    sphere(0.08, (0.12, 0.2, 2.4), WHITE)
    sphere(0.04, (0.12, 0.25, 2.4), INK)
    cyl(0.03, 0.8, (0, 0.5, 2.3), water, rot=(math.radians(60), 0, 0))
    export("fountain.glb")


def water_tank():
    reset()
    wood = mat("TankWood", "#8A5A36", 0.8)
    for x in (-0.8, 0.8):
        for y in (-0.8, 0.8):
            cyl(0.06, 1.5, (x, y, 0.75), DARK)
    cyl(1.2, 2.2, (0, 0, 2.6), wood, verts=24, bevel=0.03)
    for z in (1.8, 2.6, 3.4):
        torus(1.21, 0.03, (0, 0, z), DARK)
    cyl(1.3, 0.6, (0, 0, 4.0), DARK, r2=0.1, verts=24)
    export("water_tank.glb")


def ac_unit():
    reset()
    box((1.2, 0.8, 0.9), (0, 0, 0.45), mat("ACGrey", "#C9CED6", 0.5, 0.3), bevel=0.05)
    cyl(0.32, 0.05, (0, 0.41, 0.5), DARK, rot=(R90, 0, 0))
    for k in range(3):
        box((0.6, 0.02, 0.05), (0, 0.44, 0.4 + k * 0.1), METAL, bevel=0.0, rot=(0, 0, 0.5))
    export("ac_unit.glb")


def barrier():
    reset()
    for x in (-0.9, 0.9):
        box((0.08, 0.5, 0.06), (x, 0, 0.03), DARK, bevel=0.01)
        box((0.07, 0.07, 1.0), (x, 0, 0.5), DARK, bevel=0.01)
    for z in (0.55, 0.9):
        box((2.0, 0.05, 0.22), (0, 0, z), WHITE, bevel=0.02)
        for i in range(5):
            box((0.2, 0.06, 0.22), (-0.8 + i * 0.4, 0, z), RED, bevel=0.0, rot=(0, math.radians(30), 0))
    cyl(0.07, 0.06, (0.9, 0, 1.08), mat("BarrierLamp", "#FFA500", 0.2, emit="#FFA500"))
    export("barrier.glb")


def dumpster():
    reset()
    g = mat("Dumpster", "#2F6B4F", 0.5, 0.4)
    box((2.0, 1.2, 1.2), (0, 0, 0.75), g, bevel=0.05)
    box((2.1, 1.3, 0.08), (0, -0.1, 1.42), g, bevel=0.03, rot=(math.radians(-14), 0, 0))
    for x in (-0.8, 0.8):
        for y in (-0.45, 0.45):
            cyl(0.08, 0.06, (x, y, 0.1), RUBBER, rot=(0, R90, 0))
    # a mattress sticking out (someone else's moving day)
    box((0.9, 0.2, 1.4), (0.3, 0.2, 1.6), mat("Mattress", "#E9E3F5", 0.9), bevel=0.08, rot=(0.6, 0.3, 0))
    export("dumpster.glb")


def pigeon():
    reset()
    grey = mat("Pigeon", "#8E95A3", 0.7)
    sphere(0.11, (0, 0, 0.13), grey, scale=(0.8, 1.2, 0.8))
    sphere(0.06, (0, 0.11, 0.24), grey)
    sphere(0.045, (0, 0.06, 0.2), mat("PigeonNeck", "#5D8A84", 0.4, 0.3), scale=(1.2, 1, 1))
    cyl(0.012, 0.04, (0, 0.17, 0.24), mat("Beak", "#E0A030", 0.6), rot=(R90, 0, 0), r2=0.002)
    for s in (-1, 1):
        sphere(0.018, (s * 0.04, 0.15, 0.26), mat("PigeonEye", "#FF8C1A", 0.3))
        cyl(0.008, 0.08, (s * 0.04, 0, 0.03), mat("Feet", "#E06C6C", 0.6))
    sphere(0.06, (0, -0.15, 0.13), grey, scale=(0.6, 1.0, 0.3))
    export("pigeon.glb")


def shop_awning():
    """3 m striped awning, origin at the wall top-center, sticks out toward +Y."""
    reset()
    cols = [mat("AwnA", "#E63946", 0.7), mat("AwnB", "#FFF6E5", 0.7)]
    for i in range(10):
        box((0.3, 1.3, 0.04), (-1.35 + i * 0.3, 0.6, -0.35), cols[i % 2], bevel=0.0, rot=(math.radians(-25), 0, 0))
    for i in range(10):
        sphere(0.15, (-1.35 + i * 0.3, 1.18, -0.62), cols[i % 2], scale=(1, 0.4, 1))
    export("shop_awning.glb")


if __name__ == "__main__":
    for f in [street_lamp, traffic_light, bus_stop, mailbox_blue, picket_fence, fountain, water_tank, ac_unit,
              barrier, dumpster, pigeon, shop_awning]:
        f()
    house("house_a", "#9AD1D4", "#5B4B8A", "#E63946")
    house("house_b", "#F7D08A", "#7A3B2E", "#2E5AAC")
    house("house_c", "#F4B6C2", "#3E5C76", "#2DA44E")
    house("house_old", "#E9E3F5", "#6B4E9B", "#7E5BEF")
    print("ALL CITY PROPS DONE")
