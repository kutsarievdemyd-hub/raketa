"""City props for Fragile Movers (street furniture, rooftop clutter).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_city_props.py
Model front is Blender +Y (Godot -Z).
"""
import math
import os
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, METAL, RUBBER, WHITE, box, cyl, export, finish, join, mat, reset, sphere, text, torus  # noqa: E402

R90 = math.radians(90)

DARK = mat("StreetDark", "#2B2F36", 0.5, 0.4)
GLOW = mat("LampGlow", "#FFE6B0", 0.3, emit="#FFE2A0")
RED = mat("Red", "#D62828", 0.45)
YELLOW = mat("Yellow", "#FFD23F", 0.5)
GREEN = mat("GreenLight", "#2DD36F", 0.3, emit="#2DD36F")
RED_L = mat("RedLight", "#FF3B3B", 0.3, emit="#FF3B3B")
GLASS = mat("ShelterGlass", "#BFE3F5", 0.05, 0.2)
GLASS.blend_method = "BLEND"
GLASS.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.3
WOOD_W = mat("FenceWhite", "#F4F1EA", 0.6)
BLUE = mat("MailBlue", "#2E5AAC", 0.4, 0.3)


def ftext(s, loc, size, material, extrude=0.006, name=None):
    return text(s, loc, size, material, rot=(R90, 0, math.pi), extrude=extrude, name=name)


def _join_all(name):
    """One object per model, one surface per material: a lamp post is drawn in 2 calls, not 9."""
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    return join(objs, name)


def _half_tube(radius, depth, loc, material, thick=0.012):
    """The top half of a hollow tube along Y: a signal light's visor."""
    bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=(0, 0, 0), rotation=(R90, 0, 0),
                                        vertices=20, end_fill_type="NOTHING")
    o = bpy.context.object
    bpy.ops.object.transform_apply(rotation=True)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.02], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    sol = o.modifiers.new("Solid", "SOLIDIFY")
    sol.thickness = thick
    o.location = loc
    return finish(o, material)


def street_lamp():
    reset()
    # base: an octagonal plinth, a tapered skirt with a little wiring door, and collars
    cyl(0.21, 0.12, (0, 0, 0.06), DARK, verts=8, bevel=0.02)
    cyl(0.17, 0.55, (0, 0, 0.395), DARK, r2=0.1, verts=24)
    torus(0.152, 0.022, (0, 0, 0.15), DARK)
    torus(0.1, 0.02, (0, 0, 0.68), DARK)
    box((0.11, 0.03, 0.2), (0, 0.137, 0.34), DARK, bevel=0.01, rot=(math.radians(-5), 0, 0))
    # the pole tapers up to a ball finial, with a ring halfway
    cyl(0.068, 4.1, (0, 0, 2.72), DARK, r2=0.05)
    torus(0.062, 0.016, (0, 0, 2.7), DARK)
    torus(0.054, 0.014, (0, 0, 4.5), DARK)
    sphere(0.075, (0, 0, 4.82), DARK, segs=20, rings=10)
    cyl(0.03, 0.14, (0, 0, 4.94), DARK, r2=0.004, verts=12)
    # the arm, a brace with a scroll in it, and a cobra-head lamp with the glowing lens under it
    cyl(0.036, 1.08, (0, 0.54, 4.62), DARK, rot=(-R90, 0, 0), r2=0.03)
    cyl(0.017, 0.8, (0, 0.33, 4.32), DARK, rot=(math.radians(-46), 0, 0), verts=12)
    torus(0.135, 0.014, (0, 0.3, 4.44), DARK, rot=(0, R90, 0))
    sphere(0.25, (0, 1.14, 4.61), DARK, scale=(0.74, 1.24, 0.38), segs=28, rings=14)
    sphere(0.205, (0, 1.16, 4.565), GLOW, scale=(0.74, 1.18, 0.3), segs=24, rings=12)
    _join_all("StreetLamp")
    export("street_lamp.glb")


RED_OFF = mat("RedOff", "#5A1714", 0.25)
AMBER_OFF = mat("AmberOff", "#5A4114", 0.25)
GREEN_OFF = mat("GreenOff", "#134A2C", 0.25)


def traffic_light():
    """It stands at the far right corner of a crossing: the arm (+Y) reaches out over the lane, and all its lamps
    look at whoever comes along it (-X). They're dark: what burns is up to the game (scripts/lights.gd, which knows
    where the lenses are: HEADS)."""
    reset()
    # plinth, a fat yellow base and the pole, with collars and a cap
    cyl(0.23, 0.14, (0, 0, 0.07), DARK, verts=8, bevel=0.02)
    cyl(0.145, 0.62, (0, 0, 0.45), YELLOW, r2=0.108, verts=24)
    cyl(0.1, 4.7, (0, 0, 3.05), YELLOW, r2=0.078)
    torus(0.104, 0.02, (0, 0, 0.78), YELLOW)
    torus(0.082, 0.018, (0, 0, 5.05), YELLOW)
    sphere(0.09, (0, 0, 5.42), YELLOW, segs=20, rings=10)
    box((0.03, 0.12, 0.24), (0.128, 0, 0.44), DARK, bevel=0.01)
    # the push-to-cross button, at hand height on the sidewalk side, and its little sign
    box((0.11, 0.08, 0.17), (0, -0.125, 1.12), YELLOW, bevel=0.02)
    cyl(0.03, 0.02, (0, -0.17, 1.1), DARK, rot=(R90, 0, 0), verts=16)
    box((0.16, 0.012, 0.2), (0, -0.115, 1.42), WHITE, bevel=0.004)
    # the mast arm, rising a little, held up by a tie rod from the top of the pole
    long, z0, z1 = 4.45, 4.72, 5.02
    tilt = math.atan2(z1 - z0, long)
    cyl(0.07, math.hypot(long, z1 - z0), (0, long / 2, (z0 + z1) / 2), YELLOW, rot=(-R90 + tilt, 0, 0), r2=0.045)
    a, c = (0.02, 5.36), (2.35, z0 + (z1 - z0) * 2.35 / long)
    cyl(0.014, math.hypot(c[0] - a[0], c[1] - a[1]), (0, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2), DARK,
        rot=(-R90 - math.atan2(a[1] - c[1], c[0] - a[0]), 0, 0), verts=10)
    cyl(0.055, 0.07, (0, long, z1), YELLOW, rot=(R90, 0, 0), verts=16)
    # its two heads: one over the lane, one at the pole for whoever stands right under the other
    for x, y, z, r in ((-0.2, 3.9, 4.86, 0.125), (-0.27, 0.0, 3.05, 0.105)):
        k = r / 0.125
        if y > 0:
            box((0.09, 0.12, 0.5), (-0.06, y, z), DARK, bevel=0.015)
        else:
            for dz in (-0.32, 0.32):
                box((0.24, 0.07, 0.05), (-0.14, y, z + dz * k), DARK, bevel=0.01)
        box((0.28 * k, 0.38 * k, 1.12 * k), (x, y, z), YELLOW, bevel=0.05)
        box((0.022, 0.62 * k, 1.36 * k), (x + 0.06, y, z), DARK, bevel=0.01)
        front = x - 0.14 * k
        for n, m in enumerate([RED_OFF, AMBER_OFF, GREEN_OFF]):
            q = z + (0.345 - n * 0.345) * k
            cyl(r + 0.018, 0.02, (front - 0.004, y, q), DARK, rot=(0, R90, 0), verts=24)
            sphere(r, (front - 0.01, y, q), m, scale=(0.3, 1, 1), segs=20, rings=10)
            v = _half_tube(r + 0.022, 0.2 * k, (0, 0, 0), DARK)
            v.rotation_euler = (0, 0, -R90)
            v.location = (front - 0.1 * k, y, q)
    _join_all("TrafficLight")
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


def _stripe(x, z, w, h, lean, t, material):
    """A slanted stripe painted right through a board (in the XZ plane), cut square with its
    top and bottom so that nothing sticks out."""
    me = bpy.data.meshes.new("Stripe")
    bm = bmesh.new()
    pts = [(x - (w + lean) / 2, z - h / 2), (x + (w - lean) / 2, z - h / 2),
           (x + (w + lean) / 2, z + h / 2), (x - (w - lean) / 2, z + h / 2)]
    f = [bm.verts.new((px, t, pz)) for px, pz in pts]
    b = [bm.verts.new((px, -t, pz)) for px, pz in pts]
    bm.faces.new(f)
    bm.faces.new(list(reversed(b)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((f[j], f[i], b[i], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Stripe", me)
    bpy.context.collection.objects.link(o)
    return finish(o, material, smooth=False)


def barrier():
    reset()
    for x in (-0.9, 0.9):
        box((0.08, 0.5, 0.06), (x, 0, 0.03), DARK, bevel=0.01)
        box((0.07, 0.07, 1.0), (x, 0, 0.5), DARK, bevel=0.01)
    for z in (0.55, 0.9):
        box((2.0, 0.05, 0.22), (0, 0, z), WHITE, bevel=0.02)
        for i in range(5):
            _stripe(-0.76 + i * 0.38, z, 0.19, 0.176, 0.17, 0.0262, RED)
    cyl(0.07, 0.06, (0.9, 0, 1.08), mat("BarrierLamp", "#FFA500", 0.2, emit="#FFA500"))
    export("barrier.glb")


def _width(o):
    xs = [(o.matrix_world @ v.co).x for v in o.data.vertices]
    return max(xs) - min(xs)


def post_sign(name, title, sub):
    """A park sign: three painted planks between two capped posts, lettered on both sides."""
    reset()
    wood = mat("SignWood", "#7A4E2E", 0.8)
    dark = mat("SignPost", "#5A3820", 0.85)
    cream = mat("SignCream", "#FFF1D0", 0.7)
    y = 0.045
    w = 0.0
    for s in (1, -1):
        rot = (R90, 0, math.pi if s > 0 else 0)
        for t, z, size in ((title, 1.52, 0.21), (sub, 1.23, 0.1)):
            o = text(t, (0, s * y, z), size, cream, rot=rot, extrude=0.007)
            w = max(w, _width(o))
    w += 0.34
    for k in range(3):
        box((w, 0.07, 0.215), (0, 0, 1.2 + 0.225 * k), wood, bevel=0.012)
    for sx in (-1, 1):
        x = sx * (w / 2 + 0.05)
        box((0.12, 0.12, 1.86), (x, 0, 0.93), dark, bevel=0.012)
        cyl(0.105, 0.09, (x, 0, 1.9), dark, r2=0.01, rot=(0, 0, math.radians(45)), verts=4)
    _join_all(name.title().replace("_", ""))
    export(name + ".glb")


def sign_works():
    """The yellow board where a road is being dug up, on folding legs, with its two lamps."""
    reset()
    face = mat("SignYellow", "#FFC93C", 0.45)
    lamp = mat("BarrierLamp", "#FFA500", 0.2, emit="#FFA500")
    z0, h = 1.06, 0.66
    w = 0.0
    for s in (1, -1):
        rot = (R90, 0, math.pi if s > 0 else 0)
        for t, z, size in (("ROAD WORK", z0 + 0.1, 0.23), ("on break since March", z0 - 0.16, 0.095)):
            w = max(w, _width(text(t, (0, s * 0.026, z), size, INK, rot=rot, extrude=0.004)))
    w += 0.28
    box((w + 0.07, 0.03, h + 0.07), (0, 0, z0), INK, bevel=0.012)
    box((w, 0.046, h), (0, 0, z0), face, bevel=0.012)
    for sx in (-1, 1):
        x = sx * (w / 2 - 0.12)
        for sy in (-1, 1):
            box((0.045, 0.03, 0.86), (x, sy * 0.19, 0.41), METAL, bevel=0.006, rot=(math.radians(-sy * 22), 0, 0))
        box((0.05, 0.66, 0.03), (x, 0, 0.025), RUBBER, bevel=0.008)
        cyl(0.02, 0.06, (x, 0, z0 + h / 2 + 0.05), INK, verts=12)
        cyl(0.065, 0.05, (x, 0, z0 + h / 2 + 0.13), lamp, rot=(R90, 0, 0), verts=24, bevel=0.01)
        torus(0.066, 0.01, (x, 0, z0 + h / 2 + 0.13), INK, rot=(R90, 0, 0))
    _join_all("SignWorks")
    export("sign_works.glb")


def sign_yard():
    """Cardboard on a stake, written with whatever was in the drawer."""
    reset()
    card = mat("SignCard", "#C79A63", 0.95)
    stake = mat("SignPost", "#5A3820", 0.85)
    tilt = math.radians(-4)
    box((1.05, 0.02, 0.62), (0, 0, 0.86), card, bevel=0.004, rot=(0, tilt, 0))
    box((0.05, 0.025, 1.1), (0.02, -0.022, 0.55), stake, bevel=0.004)
    for t, z, size in (("YARD SALE", 1.02, 0.15), ("everything 50c", 0.84, 0.09), ("(except the couch)", 0.7, 0.075)):
        text(t, (0, 0.011, z), size, INK, rot=(R90, tilt, math.pi), extrude=0.0015)
    _join_all("SignYard")
    export("sign_yard.glb")


SIGNS = [("sign_park", "PIVOT PARK", "no couches on the grass"), ("sign_lake", "DROPPIT LAKE", "no swimming, no couches"),
         ("sign_wheel", "THE BIG WHEEL", "smaller than it looks"), ("sign_skate", "SKATE PARK", "trucks at own risk")]


def signs():
    sign_works()
    sign_yard()
    for s in SIGNS:
        post_sign(*s)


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
    only = [n for n in os.environ.get("ONLY", "").split(",") if n]
    for f in [street_lamp, traffic_light, bus_stop, mailbox_blue, picket_fence, fountain, water_tank, ac_unit,
              barrier, signs, dumpster, pigeon, shop_awning]:
        if not only or f.__name__ in only:
            f()
    print("ALL CITY PROPS DONE")
