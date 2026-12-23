"""Small set-dressing props for Fragile Movers (the "lived-in" details).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_details.py
Uses the helpers of make_models.py. Model front is Blender +Y (Godot -Z).
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import (INK, METAL, RUBBER, WHITE, WOOD_DARK, box, cyl, export, finish, lathe, mat,  # noqa: E402
                         reset, sphere, text, torus)

R90 = math.radians(90)
random.seed(7)


def ftext(s, loc, size, material, extrude=0.006, name=None, align="CENTER"):
    """Text standing upright and readable from the model's front (+Y)."""
    return text(s, loc, size, material, rot=(R90, 0, math.pi), extrude=extrude, name=name, align=align)


def toptext(s, loc, size, material, name=None):
    """Text lying flat, readable from above with the model's front at the bottom."""
    return text(s, loc, size, material, rot=(0, 0, 0), extrude=0.004, name=name)


PAPER = mat("Paper", "#FFFDF4", 0.9)
PAPER_Y = mat("PaperYellow", "#FFE680", 0.9)
PAPER_P = mat("PaperPink", "#FFB8D9", 0.9)
PAPER_B = mat("PaperBlue", "#BFE3FF", 0.9)
CORK = mat("Cork", "#B98A57", 0.95)
WOOD = mat("Wood", "#A0683D", 0.6)
WOOD_L = mat("WoodLight", "#D9A86C", 0.55)
GREEN_METAL = mat("GreenMetal", "#2F6B4F", 0.4, 0.5)
ORANGE = mat("Orange", "#FF7A1A", 0.5)
YELLOW = mat("Yellow", "#FFD23F", 0.5)
RED = mat("Red", "#D62828", 0.45)
BLUE = mat("Blue", "#3FA9F5", 0.45)
TEAL = mat("Teal", "#21A88F", 0.5)
PINK = mat("Pink", "#FF8FC7", 0.6)
PURPLE = mat("Purple", "#7E5BEF", 0.6)
CREAM = mat("Cream", "#F6EAD2", 0.6)
BLACK_BAG = mat("BinBag", "#24262C", 0.36)
LEAF = mat("Leaf", "#3E8E41", 0.6)
LEAF2 = mat("Leaf2", "#5DB65F", 0.6)
BARK = mat("Bark", "#6B4A2F", 0.9)
GLASS = mat("CarGlass", "#9FD3F0", 0.1, 0.2)
CHROME = mat("Chrome", "#E7EBEF", 0.15, 1.0)
FABRIC_R = mat("FabricRed", "#B5443B", 0.9)
FABRIC_M = mat("FabricMustard", "#D9A21B", 0.9)
YARN = [mat("YarnA", "#FF6B9A", 0.95), mat("YarnB", "#6BC5FF", 0.95), mat("YarnC", "#FFD23F", 0.95)]
BOOKS = [mat("Book%d" % i, c, 0.7) for i, c in enumerate(
    ["#C1272D", "#2E86AB", "#F6AE2D", "#3E8E41", "#7E5BEF", "#F26419", "#2B2D42", "#E8D5B7"])]


# ------------------------------------------------------------------ street

def trash_can():
    reset()
    lathe([(0.25, 0.0), (0.27, 0.05), (0.29, 0.8), (0.3, 0.85), (0.0, 0.85)], GREEN_METAL, name="Can")
    for z in (0.2, 0.45, 0.7):
        torus(0.285 + z * 0.02, 0.012, (0, 0, z), GREEN_METAL)
    lathe([(0.32, 0.85), (0.33, 0.88), (0.25, 0.95), (0.0, 0.97)], GREEN_METAL, name="Lid", loc=(0.05, 0, 0.02))
    # a banana peel hanging out, obviously
    sphere(0.12, (0.25, 0.05, 0.88), YELLOW, scale=(0.35, 1.0, 0.18), rot=(0.4, 0.3, 0))
    sphere(0.08, (0.33, 0.0, 0.78), YELLOW, scale=(0.3, 0.9, 0.18), rot=(1.3, 0, 0))
    export("trash_can.glb")


def _bin_bag(x, y, s, seed, tie):
    """A full bin bag: it slumps on the pavement, bulges where the rubbish pokes, creases gather
    at the neck, and the ends stick up above the string."""
    from mathutils import noise
    prof = [(0.0, 0.0), (0.17, 0.0), (0.265, 0.018), (0.315, 0.07), (0.33, 0.14), (0.315, 0.215), (0.275, 0.29),
            (0.21, 0.355), (0.135, 0.405), (0.07, 0.44), (0.034, 0.462), (0.03, 0.475), (0.052, 0.495), (0.088, 0.53),
            (0.105, 0.565), (0.06, 0.56), (0.0, 0.535)]
    steps = 36
    off = Vector((seed * 5.1, seed * 2.7, seed * 3.9))
    me = bpy.data.meshes.new("Bag")
    bm = bmesh.new()
    rings = []
    for (r, z) in prof:
        ring = []
        for i in range(steps):
            a = 2 * math.pi * i / steps
            q = r
            if 0.0 < z < 0.44:
                d = Vector((math.cos(a), math.sin(a), z * 4.0))
                q *= 1.0 + 0.2 * noise.noise(d * 1.5 + off) + 0.07 * noise.noise(d * 4.0 + off)
            neck = min(1.0, max(0.0, (z - 0.2) / 0.2))      # the folds run up into the knot
            q *= 1.0 + 0.13 * neck * (0.6 * math.sin(9 * a + seed) + 0.4 * math.sin(14 * a + 2.0 * seed))
            ring.append(bm.verts.new((x + s * q * math.cos(a), y + s * q * math.sin(a) * 0.93, s * z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(steps):
            j = (i + 1) % steps
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Bag", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(BLACK_BAG)
    for p in me.polygons:
        p.use_smooth = True
    torus(0.036 * s, 0.011 * s, (x, y, 0.468 * s), tie)


def trash_bags():
    reset()
    for (x, y, s, seed, tie) in [(0, 0, 1.05, 1.0, RED), (0.5, 0.1, 0.88, 2.0, YELLOW), (0.2, 0.46, 0.82, 3.0, RED)]:
        _bin_bag(x, y, s, seed, tie)
    export("trash_bags.glb")


def cone():
    reset()
    box((0.42, 0.42, 0.04), (0, 0, 0.02), ORANGE, bevel=0.015)
    cyl(0.17, 0.66, (0, 0, 0.37), ORANGE, r2=0.03, bevel=0.0)
    cyl(0.125, 0.12, (0, 0, 0.36), WHITE, r2=0.095)
    export("cone.glb")


def bench():
    reset()
    for i in range(4):
        box((1.7, 0.1, 0.04), (0, -0.2 + i * 0.12, 0.45), WOOD, bevel=0.012)
    for i in range(3):
        box((1.7, 0.04, 0.1), (0, -0.28, 0.62 + i * 0.13), WOOD, bevel=0.012, rot=(math.radians(-12), 0, 0))
    for sx in (-0.7, 0.7):
        box((0.06, 0.5, 0.06), (sx, 0, 0.42), INK, bevel=0.01)
        box((0.06, 0.06, 0.45), (sx, 0.18, 0.22), INK, bevel=0.01)
        box((0.06, 0.06, 0.88), (sx, -0.24, 0.44), INK, bevel=0.01)
    export("bench.glb")


def lumpy(radius, loc, material, seed, scale=(1, 1, 1), segs=18, rings=11, amp=0.11):
    """A clump of leaves: a ball with a bumpy, cauliflower surface."""
    from mathutils import noise
    o = sphere(radius, loc, material, scale=scale, segs=segs, rings=rings)
    off = Vector((seed * 7.31, seed * 3.17, seed * 5.53))
    for v in o.data.vertices:
        n = v.co.normalized()
        bump = noise.noise(v.co * 1.8 + off) * 0.75 + noise.noise(v.co * 3.6 + off) * 0.25
        v.co += n * radius * amp * bump
    o.data.update()
    return o


def tree():
    """A street tree: a planter with soil and a root flare, a trunk that forks into branches,
    and a crown of a dozen bumpy leaf clumps in two greens ("Leaf", "Leaf2": the game tints
    them by season and makes them sway)."""
    reset()
    rnd = random.Random(42)
    box((1.1, 1.1, 0.3), (0, 0, 0.15), mat("Planter", "#9A9184", 0.8), bevel=0.03)
    box((0.95, 0.95, 0.04), (0, 0, 0.29), mat("Soil", "#3B2A1E", 1.0), bevel=0.0)
    cyl(0.26, 0.22, (0, 0, 0.41), BARK, r2=0.14, verts=14)   # the root flare
    cyl(0.14, 2.3, (0, 0, 1.4), BARK, r2=0.085, verts=14)
    # branches out of the top of the trunk, toward the clumps
    clumps = [(0, 0, 3.05, 0.9, LEAF), (0.62, 0.22, 2.7, 0.62, LEAF2), (-0.58, -0.25, 2.75, 0.66, LEAF2),
              (0.12, 0.6, 3.45, 0.58, LEAF2), (-0.22, -0.4, 3.6, 0.55, LEAF), (0.45, -0.45, 3.2, 0.52, LEAF),
              (-0.5, 0.42, 3.15, 0.55, LEAF), (0.05, 0.05, 3.85, 0.5, LEAF2), (0.75, -0.1, 3.3, 0.42, LEAF2),
              (-0.78, 0.05, 3.25, 0.44, LEAF), (0.3, 0.55, 2.55, 0.42, LEAF), (-0.25, -0.62, 2.6, 0.42, LEAF2)]
    for (x, y, z, r, m) in clumps[1:7]:
        d = Vector((x, y, z - 2.35))
        mid = Vector((0, 0, 2.35)) + d * 0.5
        bpy.ops.mesh.primitive_cone_add(radius1=0.06, radius2=0.025, depth=d.length * 0.9, location=mid, vertices=7)
        o = bpy.context.object
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
        finish(o, BARK)
    for i, (x, y, z, r, m) in enumerate(clumps):
        lumpy(r, (x, y, z), m, i + 1, scale=(1.0, 1.0, 0.86 + rnd.random() * 0.2))
    export("tree.glb")
def bicycle():
    reset()
    paint = RED
    for y in (-0.52, 0.52):
        torus(0.33, 0.025, (0, y, 0.35), RUBBER, rot=(0, R90, 0))
        cyl(0.03, 0.06, (0, y, 0.35), METAL, rot=(0, R90, 0))
    cyl(0.02, 0.75, (0, 0, 0.6), paint, rot=(R90, 0, 0))
    cyl(0.02, 0.62, (0, -0.25, 0.5), paint, rot=(math.radians(-50), 0, 0))
    cyl(0.02, 0.5, (0, 0.33, 0.48), paint, rot=(math.radians(25), 0, 0))
    cyl(0.02, 0.5, (0, -0.36, 0.48), paint, rot=(math.radians(-25), 0, 0))
    box((0.1, 0.25, 0.05), (0, -0.25, 0.8), INK, bevel=0.02)
    cyl(0.015, 0.5, (0, 0.42, 0.85), METAL, rot=(0, R90, 0))
    # basket with a baguette
    box((0.32, 0.25, 0.2), (0, 0.6, 0.78), WOOD_L, bevel=0.02)
    cyl(0.04, 0.5, (0.02, 0.6, 0.95), mat("Bread", "#D9A35A", 0.8), rot=(math.radians(70), 0, 0.4))
    export("bicycle.glb")


def news_box():
    reset()
    grey = mat("NewsPhoto", "#8F969E", 0.9)
    box((0.55, 0.45, 0.9), (0, 0, 0.55), BLUE, bevel=0.03)
    # the window in its frame, and today's front page behind it
    box((0.47, 0.016, 0.45), (0, 0.226, 0.63), INK, bevel=0.006)
    box((0.41, 0.006, 0.39), (0, 0.233, 0.63), PAPER, bevel=0.0)
    ftext("MOVERS\nDROP COUCH", (0, 0.2365, 0.745), 0.058, INK, extrude=0.0008)
    box((0.17, 0.002, 0.13), (0.1, 0.2365, 0.585), grey, bevel=0.0)
    box((0.11, 0.002, 0.03), (0.1, 0.2375, 0.56), RED, bevel=0.0)      # the couch, a moment later
    box((0.11, 0.002, 0.03), (0.105, 0.2375, 0.59), RED, bevel=0.0, rot=(0, 0.25, 0))
    for k in range(7):
        box((0.15 if k % 3 != 2 else 0.1, 0.002, 0.008), (-0.095 + (0.0 if k % 3 != 2 else 0.025), 0.2365, 0.645 - k * 0.02),
            grey, bevel=0.0)
    for k in range(3):
        box((0.36, 0.002, 0.008), (0, 0.2365, 0.495 - k * 0.02), grey, bevel=0.0)
    # the coin box and the handle
    box((0.13, 0.05, 0.1), (-0.15, 0.24, 0.915), CHROME, bevel=0.008)
    box((0.006, 0.004, 0.04), (-0.15, 0.266, 0.925), INK, bevel=0.0)
    box((0.2, 0.025, 0.022), (0.08, 0.245, 0.89), CHROME, bevel=0.006)
    # its name on top, readable from both sides, and what it's worth on the sides and the back
    box((0.5, 0.045, 0.18), (0, 0, 1.08), YELLOW, bevel=0.012)
    for s in (1, -1):
        text("DAILY GOSSIP", (0, s * 0.0235, 1.08), 0.068, INK, rot=(R90, 0, math.pi if s > 0 else 0), extrude=0.0015)
        text("GOSSIP", (s * 0.2755, 0, 0.68), 0.115, WHITE, rot=(R90, 0, s * R90), extrude=0.0015)
        text("fresh daily-ish", (s * 0.2755, 0, 0.585), 0.045, WHITE, rot=(R90, 0, s * R90), extrude=0.0015)
        box((0.002, 0.4, 0.02), (s * 0.2755, 0, 0.52), YELLOW, bevel=0.0)
    text("WE HEARD\nEVERYTHING", (0, -0.2255, 0.66), 0.075, WHITE, rot=(R90, 0, 0), extrude=0.0015)
    box((0.45, 0.002, 0.02), (0, -0.2255, 0.52), YELLOW, bevel=0.0)
    for sx in (-0.2, 0.2):
        box((0.05, 0.05, 0.12), (sx, 0, 0.06), INK, bevel=0.01)
    export("news_box.glb")


def hydrant():
    reset()
    lathe([(0.16, 0.0), (0.16, 0.06), (0.12, 0.08), (0.12, 0.55), (0.14, 0.58), (0.13, 0.62), (0.09, 0.72),
           (0.0, 0.76)], RED, name="Body")
    for sx in (-1, 1):
        cyl(0.05, 0.1, (0.15 * sx, 0, 0.42), RED, rot=(0, R90, 0))
        cyl(0.03, 0.02, (0.2 * sx, 0, 0.42), METAL, rot=(0, R90, 0))
    cyl(0.07, 0.1, (0, 0.15, 0.38), RED, rot=(R90, 0, 0))
    export("hydrant.glb")


def wet_floor():
    reset()
    for s in (1, -1):
        box((0.42, 0.03, 0.62), (0, 0.11 * s, 0.31), YELLOW, bevel=0.01, rot=(math.radians(-10 * s), 0, 0))
    # the words lie on the front board's face and lean with it, a few mm proud of the paint (upright
    # text through a leaning board half-sank into it and shimmered as you walked past)
    a = math.radians(-10)
    for words, zl, size in (("CAUTION", 0.17, 0.07), ("WET\nFLOOR", 0.02, 0.06), ("(it's not)", -0.135, 0.035)):
        off = 0.015 + 0.006
        y = 0.11 + off * math.cos(a) - zl * math.sin(a)
        z = 0.31 + off * math.sin(a) + zl * math.cos(a)
        text(words, (0, y, z), size, INK, rot=(R90 - a, 0, math.pi), extrude=0.002)
    export("wet_floor.glb")


def pizza_boxes():
    reset()
    for i in range(4):
        box((0.42, 0.42, 0.045), (random.uniform(-0.02, 0.02), random.uniform(-0.02, 0.02), 0.025 + i * 0.048),
            mat("PizzaBox", "#E9D6B4", 0.9), bevel=0.004, rot=(0, 0, random.uniform(-0.15, 0.15)))
    cyl(0.12, 0.002, (0, 0, 0.19), RED)
    toptext("PIZZA", (0, 0, 0.192), 0.06, CREAM)
    export("pizza_boxes.glb")


# ------------------------------------------------------------------ lobby / corridor

def doormat(label, name, color):
    reset()
    box((0.9, 0.55, 0.02), (0, 0, 0.01), mat("Mat" + name, color, 1.0), bevel=0.008)
    toptext(label, (0, 0, 0.022), 0.08, INK)
    export(name)


def notice_board():
    reset()
    box((1.0, 0.04, 0.7), (0, 0, 0), WOOD, bevel=0.01)
    box((0.9, 0.02, 0.6), (0, 0.02, 0), CORK, bevel=0.0)
    notes = [
        ("LOST CAT\n(it's fine,\nI found\nanother)", PAPER, (-0.28, 0.12)),
        ("BAND\nPRACTICE\n3 AM\nSorry!", PAPER_Y, (0.05, 0.14)),
        ("WHO ATE\nMY\nYOGURT", PAPER_P, (0.3, 0.1)),
        ("Elevator\nfix ETA:\n???", PAPER_B, (-0.25, -0.17)),
        ("FREE\nPIANO\n(4th floor,\ncome get it)", PAPER, (0.1, -0.15)),
    ]
    for (txt, m, (x, z)) in notes:
        rz = random.uniform(-0.12, 0.12)
        box((0.24, 0.005, 0.24), (x, 0.035, z), m, bevel=0.0, rot=(0, rz, 0))
        text(txt, (x, 0.04, z), 0.032, INK, rot=(R90, rz, math.pi), extrude=0.002)
        sphere(0.012, (x, 0.045, z + 0.1), RED)
    export("notice_board.glb")


def umbrella_stand():
    reset()
    lathe([(0.14, 0), (0.15, 0.5), (0.16, 0.52), (0.0, 0.52)], mat("Brass", "#B08D57", 0.35, 0.8))
    for i, m in enumerate([RED, BLUE, YELLOW]):
        a = i * 2.1
        x, y = math.cos(a) * 0.05, math.sin(a) * 0.05
        cyl(0.012, 0.9, (x, y, 0.75), INK, rot=(0.12 * math.cos(a), 0.12 * math.sin(a), 0))
        cyl(0.05, 0.5, (x * 1.5, y * 1.5, 0.65), m, r2=0.015, rot=(0.12 * math.cos(a), 0.12 * math.sin(a), 0))
        torus(0.035, 0.01, (x * 2.4, y * 2.4, 1.2), INK, rot=(R90, 0, a))
    export("umbrella_stand.glb")


def wall_clock():
    reset()
    cyl(0.2, 0.05, (0, 0, 0), INK, rot=(R90, 0, 0), bevel=0.01)
    cyl(0.17, 0.052, (0, 0.002, 0), CREAM, rot=(R90, 0, 0))
    for i in range(12):
        a = i / 12 * 2 * math.pi
        box((0.012, 0.01, 0.03), (math.sin(a) * 0.14, 0.03, math.cos(a) * 0.14), INK, bevel=0.0, rot=(0, -a, 0))
    box((0.012, 0.01, 0.12), (0.03, 0.035, 0.05), INK, bevel=0.0, rot=(0, -0.6, 0))
    box((0.01, 0.01, 0.15), (-0.06, 0.04, -0.03), RED, bevel=0.0, rot=(0, 2.0, 0))
    export("wall_clock.glb")


def extinguisher():
    reset()
    lathe([(0.0, 0), (0.08, 0.0), (0.09, 0.02), (0.09, 0.48), (0.06, 0.55), (0.0, 0.56)], RED)
    cyl(0.025, 0.08, (0, 0, 0.6), INK)
    box((0.14, 0.03, 0.03), (0.04, 0, 0.66), INK, bevel=0.008)
    cyl(0.012, 0.35, (0.09, 0, 0.42), INK, rot=(0, 0.3, 0))
    box((0.1, 0.01, 0.12), (0, 0.09, 0.3), PAPER, bevel=0.0)
    export("extinguisher.glb")


def shoes():
    """A messy pile of shoes and one rubber boot."""
    reset()
    cols = [RED, BLUE, INK, PINK, YELLOW]
    for i in range(6):
        x = random.uniform(-0.35, 0.35)
        y = random.uniform(-0.15, 0.15)
        rz = random.uniform(0, math.pi)
        m = cols[i % len(cols)]
        sphere(0.13, (x, y, 0.05), m, scale=(0.45, 1.0, 0.4), rot=(0, 0, rz))
        sphere(0.06, (x + math.sin(-rz) * 0.05, y + math.cos(rz) * 0.05, 0.09), m, scale=(1, 1, 0.8))
    cyl(0.07, 0.32, (0.4, 0.2, 0.16), mat("Boot", "#F6C21C", 0.4))
    export("shoes.glb")


def parcels():
    reset()
    card = mat("Parcel", "#C9965B", 0.85)
    tape = mat("ParcelTape", "#8C6A3F", 0.5)
    for (x, y, z, w, d, h, r) in [(0, 0, 0, 0.5, 0.4, 0.35, 0.0), (0.05, 0.02, 0.35, 0.36, 0.3, 0.25, 0.25),
                                  (0.55, 0.05, 0, 0.3, 0.3, 0.22, -0.3), (0.0, 0.0, 0.6, 0.2, 0.2, 0.15, 0.6)]:
        box((w, d, h), (x, y, z + h / 2), card, bevel=0.01, rot=(0, 0, r))
        box((0.06, d + 0.004, h + 0.004), (x, y, z + h / 2), tape, bevel=0.0, rot=(0, 0, r))
    export("parcels.glb")


# ------------------------------------------------------------------ Mrs. Higgins' flat

def armchair():
    reset()
    box((0.9, 0.85, 0.42), (0, 0, 0.32), FABRIC_R, bevel=0.1, segments=4)
    box((0.9, 0.25, 0.75), (0, -0.33, 0.75), FABRIC_R, bevel=0.1, segments=4)
    for sx in (-0.42, 0.42):
        box((0.2, 0.85, 0.32), (sx, 0, 0.62), FABRIC_R, bevel=0.08, segments=4)
    box((0.62, 0.6, 0.12), (0, 0.05, 0.58), FABRIC_M, bevel=0.05, segments=3)
    for sx in (-0.35, 0.35):
        for sy in (-0.32, 0.32):
            cyl(0.03, 0.14, (sx, sy, 0.07), WOOD_DARK, r2=0.02)
    # crochet doily on the back, of course
    cyl(0.16, 0.005, (0, -0.2, 1.13), PAPER, rot=(math.radians(-70), 0, 0), verts=12)
    export("armchair.glb")


def bookshelf():
    reset()
    w, d, h = 1.1, 0.32, 1.9
    box((0.04, d, h), (-w / 2, 0, h / 2), WOOD, bevel=0.005)
    box((0.04, d, h), (w / 2, 0, h / 2), WOOD, bevel=0.005)
    box((w, 0.02, h), (0, -d / 2, h / 2), WOOD_DARK, bevel=0.0)
    for i in range(5):
        z = 0.05 + i * 0.45
        box((w, d, 0.03), (0, 0, z), WOOD, bevel=0.005)
        if i < 4:
            x = -w / 2 + 0.06
            while x < w / 2 - 0.12:
                bw = random.uniform(0.035, 0.07)
                bh = random.uniform(0.26, 0.38)
                lean = random.choice([0, 0, 0, 0.18])
                box((bw, 0.22, bh), (x + bw / 2, 0.02, z + 0.015 + bh / 2), random.choice(BOOKS), bevel=0.004,
                    rot=(0, lean, 0))
                x += bw + 0.005 + (0.06 if lean else 0)
    # a tiny cat figurine and a framed photo on top
    sphere(0.06, (0.3, 0, h + 0.1), mat("Figurine", "#FF9F45", 0.4), scale=(1, 1, 1.2))
    box((0.2, 0.03, 0.25), (-0.25, 0, h + 0.14), mat("Frame", "#D4AF37", 0.3, 0.8), bevel=0.01,
        rot=(math.radians(-10), 0, 0))
    export("bookshelf.glb")


def coffee_table():
    reset()
    box((1.0, 0.55, 0.05), (0, 0, 0.42), WOOD_L, bevel=0.015)
    for sx in (-0.42, 0.42):
        for sy in (-0.2, 0.2):
            cyl(0.025, 0.4, (sx, sy, 0.2), WOOD_DARK, r2=0.018)
    # teapot + cups + biscuits
    pot = mat("Teapot", "#F4F1EA", 0.2)
    lathe([(0.0, 0), (0.08, 0), (0.11, 0.05), (0.1, 0.12), (0.06, 0.15), (0.0, 0.16)], pot, loc=(-0.25, 0, 0.445))
    cyl(0.015, 0.1, (-0.13, 0, 0.53), pot, rot=(0, math.radians(55), 0))
    torus(0.04, 0.01, (-0.36, 0, 0.53), pot, rot=(R90, 0, 0))
    sphere(0.02, (-0.25, 0, 0.62), PINK)
    for x in (0.05, 0.22):
        lathe([(0.0, 0), (0.035, 0), (0.045, 0.07), (0.0, 0.07)], pot, loc=(x, 0.1, 0.445))
        cyl(0.05, 0.01, (x, 0.1, 0.45), pot)
    cyl(0.1, 0.01, (0.15, -0.12, 0.45), pot)
    for i in range(4):
        cyl(0.025, 0.01, (0.12 + (i % 2) * 0.06, -0.14 + (i // 2) * 0.05, 0.46), mat("Biscuit", "#D9A35A", 0.8))
    export("coffee_table.glb")


def grandfather_clock():
    reset()
    box((0.5, 0.3, 2.0), (0, 0, 1.0), WOOD_DARK, bevel=0.02)
    box((0.42, 0.02, 0.42), (0, 0.15, 1.65), CREAM, bevel=0.0)
    cyl(0.18, 0.02, (0, 0.161, 1.65), CREAM, rot=(R90, 0, 0))
    for i in range(12):
        a = i / 12 * 2 * math.pi
        box((0.012, 0.01, 0.03), (math.sin(a) * 0.15, 0.17, 1.65 + math.cos(a) * 0.15), INK, bevel=0.0, rot=(0, -a, 0))
    box((0.012, 0.01, 0.12), (0.02, 0.175, 1.69), INK, bevel=0.0, rot=(0, -0.4, 0))
    box((0.3, 0.02, 0.9), (0, 0.15, 0.8), GLASS, bevel=0.01)
    cyl(0.008, 0.6, (0, 0.13, 1.0), mat("Brass", "#B08D57", 0.35, 0.8))
    cyl(0.07, 0.02, (0, 0.13, 0.68), mat("Brass", "#B08D57", 0.35, 0.8), rot=(R90, 0, 0))
    box((0.56, 0.34, 0.12), (0, 0, 2.06), WOOD_DARK, bevel=0.03)
    export("grandfather_clock.glb")


def coat_rack():
    reset()
    cyl(0.025, 1.8, (0, 0, 0.9), WOOD_DARK)
    for i in range(3):
        a = i * 2.1
        cyl(0.02, 0.45, (math.cos(a) * 0.15, math.sin(a) * 0.15, 0.15), WOOD_DARK,
            rot=(math.sin(a) * 0.8, -math.cos(a) * 0.8, 0))
    for i in range(4):
        a = i * math.pi / 2
        cyl(0.015, 0.2, (math.cos(a) * 0.07, math.sin(a) * 0.07, 1.72), WOOD_DARK,
            rot=(math.sin(a) * 1.0, -math.cos(a) * 1.0, 0))
    # a flowery hat and a long scarf
    cyl(0.17, 0.02, (0.12, 0, 1.78), PURPLE)
    sphere(0.1, (0.12, 0, 1.82), PURPLE, scale=(1, 1, 0.7))
    sphere(0.03, (0.18, 0.08, 1.86), PINK)
    box((0.12, 0.03, 0.9), (-0.12, 0, 1.3), mat("Scarf", "#3FA9F5", 0.9), bevel=0.02)
    export("coat_rack.glb")


def knitting_basket():
    reset()
    lathe([(0.0, 0), (0.18, 0), (0.22, 0.2), (0.0, 0.2)], WOOD_L)
    torus(0.22, 0.015, (0, 0, 0.2), WOOD_DARK)
    for i, m in enumerate(YARN):
        a = i * 2.1
        sphere(0.09, (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.24), m, segs=16, rings=10)
    cyl(0.006, 0.4, (0.05, 0, 0.35), METAL, rot=(0.5, 0.3, 0))
    cyl(0.006, 0.4, (-0.03, 0, 0.35), METAL, rot=(0.4, -0.5, 0))
    export("knitting_basket.glb")


def side_table_phone():
    reset()
    cyl(0.25, 0.03, (0, 0, 0.6), WOOD, bevel=0.008)
    cyl(0.03, 0.6, (0, 0, 0.3), WOOD_DARK)
    cyl(0.18, 0.03, (0, 0, 0.015), WOOD_DARK)
    phone = mat("Phone", "#E63946", 0.35)
    box((0.22, 0.2, 0.1), (0, 0, 0.665), phone, bevel=0.04)
    cyl(0.06, 0.012, (0, 0.03, 0.72), CREAM, rot=(math.radians(-25), 0, 0))
    box((0.26, 0.06, 0.05), (0, -0.04, 0.75), phone, bevel=0.02)
    sphere(0.035, (-0.13, -0.04, 0.75), phone)
    sphere(0.035, (0.13, -0.04, 0.75), phone)
    box((0.08, 0.1, 0.005), (0.15, 0.12, 0.618), PAPER_Y, bevel=0.0)
    export("side_table_phone.glb")


def cat_tree():
    reset()
    carpet = mat("CatCarpet", "#C9B79C", 1.0)
    box((0.6, 0.6, 0.06), (0, 0, 0.03), carpet, bevel=0.02)
    cyl(0.07, 1.0, (0, 0, 0.55), mat("Sisal", "#D9C18E", 1.0))
    box((0.45, 0.45, 0.05), (0.05, 0, 0.7), carpet, bevel=0.02)
    box((0.5, 0.4, 0.05), (-0.05, 0.05, 1.08), carpet, bevel=0.02)
    sphere(0.05, (0.2, 0.15, 0.62), PINK)
    cyl(0.004, 0.08, (0.2, 0.15, 0.68), INK)
    export("cat_tree.glb")


def curtains():
    reset()
    fab = mat("Curtain", "#E8A0A0", 0.9)
    cyl(0.015, 1.9, (0, 0, 2.4), mat("Brass", "#B08D57", 0.35, 0.8), rot=(0, R90, 0))
    for side in (-1, 1):
        for i in range(5):
            cyl(0.05, 2.3, (side * (0.85 - i * 0.07), 0, 1.22), fab, verts=12)
    export("curtains.glb")


def photo_frames():
    reset()
    gold = mat("Frame", "#D4AF37", 0.3, 0.8)
    for (x, z, w, h, pic) in [(-0.35, 0.1, 0.28, 0.36, BLUE), (0.0, 0.2, 0.22, 0.22, PINK),
                              (0.3, 0.05, 0.3, 0.24, TEAL), (0.05, -0.15, 0.2, 0.16, YELLOW)]:
        box((w, 0.03, h), (x, 0, z), gold, bevel=0.008)
        box((w - 0.06, 0.005, h - 0.06), (x, 0.016, z), pic, bevel=0.0)
        sphere(0.035, (x, 0.02, z), mat("PhotoFace", "#FFD2B8", 0.6), scale=(1, 0.3, 1.1))
    export("photo_frames.glb")


def light_switch():
    reset()
    box((0.08, 0.012, 0.12), (0, 0, 0), CREAM, bevel=0.004)
    box((0.02, 0.02, 0.04), (0, 0.01, 0), CREAM, bevel=0.004)
    export("light_switch.glb")


if __name__ == "__main__":
    for f in [trash_can, trash_bags, cone, bench, tree, bicycle, news_box, hydrant, wet_floor, pizza_boxes,
              notice_board, umbrella_stand, wall_clock, extinguisher, shoes, parcels,
              armchair, bookshelf, coffee_table, grandfather_clock, coat_rack, knitting_basket, side_table_phone,
              cat_tree, curtains, photo_frames, light_switch]:
        f()
    doormat("WELCOME\n(ish)", "doormat_lobby.glb", "#C0673A")
    doormat("LIVE LAUGH\nCOMPLAIN", "doormat_karen.glb", "#E8B4C8")
    doormat("WIPE\nYOUR\nPAWS", "doormat_higgins.glb", "#7FB069")
    print("ALL DETAILS DONE")
