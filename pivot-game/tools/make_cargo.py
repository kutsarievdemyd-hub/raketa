"""Cargo for the career jobs: the things people hire movers for (and regret it).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_cargo.py
Origin at the floor, in the middle. Model front is Blender +Y (Godot -Z).
"""
import math
import os
import random
import sys

import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import (INK, METAL, RUBBER, WHITE, WOOD_DARK, box, cyl, export, lathe, mat,  # noqa: E402
                         reset, sphere, text, torus)

R90 = math.radians(90)
random.seed(21)

BLACK_GLOSS = mat("PianoBlack", "#16161C", 0.12)
IVORY = mat("Ivory", "#F7F3E8", 0.3)
GOLD = mat("Gold", "#D4AF37", 0.25, 0.9)
FRIDGE = mat("FridgeMint", "#BDE7DA", 0.25)
CHROME = mat("Chrome2", "#E7EBEF", 0.12, 1.0)
APPLIANCE = mat("ApplianceWhite", "#F4F6F8", 0.3)
GLASS = mat("TankGlass", "#BFE8F5", 0.05, 0.1)
WATER = mat("TankWater", "#3FB7E0", 0.1)
SAND = mat("Sand", "#E8D19A", 0.95)
FISH = [mat("FishA", "#FF7A1A", 0.4), mat("FishB", "#FFD23F", 0.4), mat("FishC", "#FF6B9A", 0.4)]
PLASTIC_BEIGE = mat("Beige", "#D9CDB4", 0.5)
SCREEN = mat("Screen", "#25343F", 0.15)
SCREEN_GLOW = mat("ScreenGlow", "#7FE0FF", 0.2, emit="#4FC3F7")
MIRROR = mat("MirrorSilver", "#DDE6EE", 0.02, 1.0)
FRAME_W = mat("FrameWood", "#8A5A35", 0.55)
GUITAR = mat("GuitarBody", "#E26D2C", 0.3)
GUITAR_TOP = mat("GuitarTop", "#F2C27B", 0.35)
GNOME_RED = mat("GnomeRed", "#D62828", 0.5)
GNOME_BLUE = mat("GnomeBlue", "#2E86AB", 0.5)
SKIN = mat("GnomeSkin", "#F5C9A6", 0.6)
BEARD = mat("Beard", "#FAFAF5", 0.9)
MARBLE = mat("Marble", "#ECEAE6", 0.25)
MATTRESS = mat("Mattress", "#F1F3F8", 0.9)
MATTRESS_B = mat("MattressBand", "#7FA7D9", 0.9)
ARCADE = mat("ArcadePurple", "#5B2A86", 0.4)
ARCADE_P = mat("ArcadePink", "#FF4FA3", 0.4)
DRUM_RED = mat("DrumRed", "#C1272D", 0.25)
GLOBE_SEA = mat("GlobeSea", "#2F6FB0", 0.4)
GLOBE_LAND = mat("GlobeLand", "#7ED957", 0.5)
TROPHY = mat("TrophyGold", "#F2C94C", 0.2, 1.0)


def piano():
    reset()
    w, d, h = 1.5, 0.6, 1.3
    box((w, d, h - 0.1), (0, 0, 0.1 + (h - 0.1) / 2), BLACK_GLOSS, bevel=0.03)
    # keyboard shelf and keys
    box((w - 0.1, 0.32, 0.08), (0, 0.42, 0.72), BLACK_GLOSS, bevel=0.01)
    box((w - 0.2, 0.18, 0.03), (0, 0.5, 0.775), IVORY, bevel=0.003)
    for i in range(36):
        if i % 7 in (2, 6):
            continue
        x = -0.6 + i * 0.034
        box((0.018, 0.1, 0.025), (x, 0.46, 0.8), INK, bevel=0.002)
    # music stand, candle holders, a metronome
    box((0.7, 0.04, 0.25), (0, 0.22, 1.05), BLACK_GLOSS, bevel=0.01, rot=(math.radians(-15), 0, 0))
    for sx in (-0.62, 0.62):
        cyl(0.03, 0.2, (sx, 0.1, 1.4), GOLD)
        cyl(0.02, 0.12, (sx, 0.1, 1.55), IVORY)
    cyl(0.07, 0.18, (0.4, 0.0, 1.39), WOOD_DARK, r2=0.03, verts=4)
    # castors
    for sx in (-0.65, 0.65):
        for sy in (-0.2, 0.2):
            sphere(0.05, (sx, sy, 0.05), GOLD)
    text("PLAYEL", (0, 0.31, 1.2), 0.07, GOLD, rot=(R90, 0, math.pi))
    export("piano.glb")


def fridge():
    reset()
    w, d, h = 0.75, 0.7, 1.75
    box((w, d, h - 0.05), (0, 0, 0.05 + (h - 0.05) / 2), FRIDGE, bevel=0.06, segments=4)
    box((w - 0.02, 0.01, 0.01), (0, d / 2 + 0.002, 1.15), mat("FridgeLine", "#8FBFB2", 0.4))
    for z in (1.35, 0.85):
        box((0.04, 0.05, 0.3), (0.28, d / 2 + 0.03, z), CHROME, bevel=0.015)
    # magnets and a kid's drawing
    for i, c in enumerate(["#FF6B9A", "#FFD23F", "#3BA7FF", "#7ED957"]):
        sphere(0.025, (-0.25 + i * 0.09, d / 2 + 0.02, 1.5 + (i % 2) * 0.06), mat("Mag%d" % i, c, 0.4))
    box((0.24, 0.005, 0.3), (-0.12, d / 2 + 0.006, 1.32), mat("Drawing", "#FFFDF4", 0.9), bevel=0.0)
    sphere(0.05, (-0.12, d / 2 + 0.012, 1.36), mat("Sun", "#FFD23F", 0.6), scale=(1, 0.1, 1))
    for sx in (-0.3, 0.3):
        box((0.06, 0.06, 0.05), (sx, 0.25, 0.025), RUBBER)
    export("fridge.glb")


def washing_machine():
    reset()
    s = 0.62
    box((s, s, 0.85), (0, 0, 0.425), APPLIANCE, bevel=0.03)
    torus(0.19, 0.035, (0, s / 2 + 0.01, 0.42), CHROME, rot=(R90, 0, 0))
    cyl(0.17, 0.02, (0, s / 2 + 0.005, 0.42), mat("Porthole", "#7FB8D8", 0.05, 0.2), rot=(R90, 0, 0))
    sphere(0.12, (0.04, s / 2 - 0.08, 0.4), mat("Sock", "#FF6B9A", 0.9), scale=(1.2, 0.6, 0.5))
    box((s - 0.02, 0.1, 0.12), (0, s / 2 - 0.04, 0.78), mat("Panel", "#DCE2E8", 0.4), bevel=0.01)
    for i in range(3):
        cyl(0.025, 0.03, (-0.18 + i * 0.1, s / 2 + 0.02, 0.78), INK, rot=(R90, 0, 0))
    export("washing_machine.glb")


def aquarium():
    reset()
    w, d, h = 1.0, 0.42, 0.55
    box((w + 0.04, d + 0.04, 0.06), (0, 0, 0.03), INK, bevel=0.01)
    box((w + 0.04, d + 0.04, 0.05), (0, 0, h + 0.06), INK, bevel=0.01)
    box((w, d, h * 0.82), (0, 0, 0.06 + h * 0.41), WATER, bevel=0.0)
    box((w + 0.012, d + 0.012, h), (0, 0, 0.06 + h / 2), GLASS, bevel=0.0)
    box((w - 0.02, d - 0.02, 0.06), (0, 0, 0.09), SAND, bevel=0.0)
    # weed, a castle, fish
    for i in range(5):
        x = random.uniform(-0.4, 0.4)
        cyl(0.012, random.uniform(0.15, 0.3), (x, -0.1, 0.25), mat("Weed", "#3E8E41", 0.6), r2=0.004)
    box((0.12, 0.1, 0.14), (0.3, 0.0, 0.18), mat("Castle", "#B8BEC6", 0.7), bevel=0.01)
    for i in range(4):
        sphere(0.035, (random.uniform(-0.35, 0.35), random.uniform(-0.1, 0.1), random.uniform(0.22, 0.45)),
               FISH[i % 3], scale=(1.6, 0.6, 1.0))
    export("aquarium.glb")


def crt_tv():
    reset()
    box((0.6, 0.5, 0.48), (0, -0.05, 0.24), PLASTIC_BEIGE, bevel=0.05, segments=4)
    box((0.42, 0.04, 0.34), (-0.05, 0.21, 0.26), SCREEN, bevel=0.04, segments=4)
    for i in range(2):
        cyl(0.025, 0.03, (0.23, 0.21, 0.32 - i * 0.09), INK, rot=(R90, 0, 0))
    for a in (-0.4, 0.4):
        cyl(0.006, 0.45, (0.05 * a, -0.1, 0.65), METAL, rot=(0, a, 0))
    export("crt_tv.glb")


def mirror():
    reset()
    box((0.7, 0.06, 1.7), (0, 0, 0.9), FRAME_W, bevel=0.03)
    box((0.58, 0.02, 1.56), (0, 0.025, 0.9), MIRROR, bevel=0.0)
    for sx in (-0.3, 0.3):
        box((0.06, 0.45, 0.05), (sx, -0.1, 0.025), FRAME_W, bevel=0.01)
    export("mirror.glb")


def guitar():
    reset()
    sphere(0.2, (0, 0, 0.22), GUITAR, scale=(1, 0.35, 1.05))
    sphere(0.16, (0, 0, 0.5), GUITAR, scale=(1, 0.35, 1.0))
    cyl(0.055, 0.02, (0, 0.075, 0.42), INK, rot=(R90, 0, 0))
    box((0.06, 0.03, 0.55), (0, 0.04, 0.88), WOOD_DARK, bevel=0.005)
    box((0.09, 0.035, 0.16), (0, 0.04, 1.2), WOOD_DARK, bevel=0.01)
    for i in range(6):
        cyl(0.002, 0.95, (-0.02 + i * 0.008, 0.06, 0.7), METAL)
    export("guitar.glb")


def gnome():
    reset()
    sphere(0.17, (0, 0, 0.2), GNOME_BLUE, scale=(1, 1, 1.15))
    sphere(0.12, (0, 0, 0.45), SKIN)
    sphere(0.07, (0, 0.11, 0.43), mat("Nose", "#F29E8E", 0.5))
    cyl(0.13, 0.34, (0, 0, 0.68), GNOME_RED, r2=0.0, verts=24)
    sphere(0.12, (0, 0.06, 0.32), BEARD, scale=(1, 0.8, 1.3))
    for sx in (-0.05, 0.05):
        sphere(0.018, (sx, 0.11, 0.49), INK)
    for sx in (-0.08, 0.08):
        sphere(0.06, (sx, 0.05, 0.04), mat("Boots", "#5B3A22", 0.6), scale=(1, 1.5, 0.6))
    export("gnome.glb")


def bust():
    reset()
    box((0.36, 0.36, 0.9), (0, 0, 0.45), MARBLE, bevel=0.02)
    sphere(0.22, (0, 0, 1.05), MARBLE, scale=(1.2, 0.8, 0.6))
    sphere(0.13, (0, 0, 1.3), MARBLE, scale=(1, 1.05, 1.2))
    sphere(0.03, (0, 0.12, 1.3), MARBLE)
    for sx in (-0.045, 0.045):
        sphere(0.015, (sx, 0.115, 1.34), mat("Eyes", "#C9C6C0", 0.3))
    # a stick-on moustache somebody added
    sphere(0.035, (0, 0.125, 1.26), INK, scale=(1.7, 0.4, 0.4))
    export("bust.glb")


def mattress():
    reset()
    box((1.4, 1.95, 0.24), (0, 0, 0.12), MATTRESS, bevel=0.08, segments=4)
    box((1.42, 1.97, 0.04), (0, 0, 0.12), MATTRESS_B, bevel=0.02)
    for i in range(5):
        for j in range(7):
            sphere(0.02, (-0.56 + i * 0.28, -0.84 + j * 0.28, 0.245), MATTRESS_B, scale=(1, 1, 0.4))
    text("DO NOT REMOVE\nTHIS TAG", (0.6, 0.98, 0.1), 0.02, INK, rot=(R90, 0, math.pi))
    export("mattress.glb")


def microwave():
    reset()
    box((0.5, 0.36, 0.3), (0, 0, 0.15), APPLIANCE, bevel=0.02)
    box((0.32, 0.01, 0.22), (-0.06, 0.18, 0.15), SCREEN, bevel=0.005)
    box((0.08, 0.01, 0.04), (0.18, 0.181, 0.24), SCREEN_GLOW, bevel=0.0)
    text("12:00", (0.18, 0.186, 0.24), 0.022, INK, rot=(R90, 0, math.pi))
    export("microwave.glb")


def trophy():
    reset()
    box((0.22, 0.22, 0.08), (0, 0, 0.04), WOOD_DARK, bevel=0.01)
    cyl(0.03, 0.18, (0, 0, 0.17), TROPHY)
    lathe([(0.02, 0.26), (0.11, 0.32), (0.14, 0.44), (0.15, 0.52)], TROPHY, name="Cup")
    for sx in (-1, 1):
        torus(0.05, 0.012, (sx * 0.15, 0, 0.44), TROPHY, rot=(R90, 0, 0))
    text("WORLD'S\nOKAYEST", (0, 0.112, 0.04), 0.022, GOLD, rot=(R90, 0, math.pi))
    export("trophy.glb")


def arcade():
    reset()
    box((0.7, 0.75, 1.8), (0, 0, 0.9), ARCADE, bevel=0.03)
    box((0.62, 0.3, 0.12), (0, 0.42, 1.0), ARCADE_P, bevel=0.02, rot=(math.radians(15), 0, 0))
    box((0.5, 0.05, 0.42), (0, 0.33, 1.38), SCREEN_GLOW, bevel=0.01, rot=(math.radians(-12), 0, 0))
    box((0.66, 0.1, 0.2), (0, 0.33, 1.7), ARCADE_P, bevel=0.02)
    text("BOX-MAN", (0, 0.39, 1.7), 0.08, mat("Marquee", "#FFF4DC", 0.3), rot=(R90, 0, math.pi))
    cyl(0.025, 0.08, (-0.15, 0.48, 1.1), INK)
    sphere(0.035, (-0.15, 0.48, 1.15), RED_B)
    for i in range(3):
        cyl(0.025, 0.02, (0.05 + i * 0.08, 0.5, 1.08), mat("Btn%d" % i, ["#FFD23F", "#3BA7FF", "#7ED957"][i], 0.4))
    export("arcade.glb")


RED_B = mat("BallRed", "#E63946", 0.4)


def drum():
    reset()
    cyl(0.32, 0.36, (0, 0, 0.34), DRUM_RED, rot=(R90, 0, 0), bevel=0.01)
    for y in (-0.18, 0.18):
        torus(0.32, 0.02, (0, y, 0.34), CHROME, rot=(R90, 0, 0))
        cyl(0.3, 0.005, (0, y, 0.34), mat("DrumSkin", "#F7F3E8", 0.6), rot=(R90, 0, 0))
    text("THE MOVERS", (0, 0.19, 0.34), 0.07, INK, rot=(R90, 0, math.pi))
    for sx in (-0.2, 0.2):
        cyl(0.012, 0.25, (sx, 0.1, 0.06), CHROME, rot=(0.5, 0, 0))
    export("drum.glb")


def globe():
    reset()
    cyl(0.13, 0.04, (0, 0, 0.02), WOOD_DARK)
    cyl(0.02, 0.4, (0, 0, 0.22), WOOD_DARK)
    # one ball, some of its faces raised a little and painted as land (or as ice, at the poles)
    from mathutils import noise
    o = sphere(0.24, (0, 0, 0), GLOBE_SEA, segs=72, rings=36)
    o.data.materials.append(GLOBE_LAND)
    o.data.materials.append(mat("GlobeIce", "#F4FAFF", 0.4))
    bm = bmesh.new()
    bm.from_mesh(o.data)
    off = Vector((3.7, 1.9, 8.3))
    land = []
    for f in bm.faces:
        d = f.calc_center_median().normalized()
        n = noise.noise(d * 1.7 + off) + 0.45 * noise.noise(d * 3.9 + off)
        if abs(d.z) > 0.93 + 0.05 * noise.noise(d * 5.0):
            f.material_index = 2
            land.append(f)
        elif n > 0.1:
            f.material_index = 1
            land.append(f)
    out = bmesh.ops.extrude_face_region(bm, geom=land)
    for v in out["geom"]:
        if isinstance(v, bmesh.types.BMVert):
            v.co *= 1.022
    bmesh.ops.delete(bm, geom=[f for f in land if f.is_valid], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    for p in o.data.polygons:
        p.use_smooth = True
    o.rotation_euler = (0.0, 0.41, 0.0)     # it leans, like the real one
    o.location = (0, 0, 0.62)
    torus(0.275, 0.011, (0, 0, 0.62), GOLD, rot=(R90, 0, 0))
    for s in (1, -1):
        cyl(0.012, 0.05, (s * 0.262 * math.sin(0.41), 0, 0.62 + s * 0.262 * math.cos(0.41)), GOLD, rot=(0, 0.41, 0), verts=12)
    export("globe.glb")


if __name__ == "__main__":
    for f in [piano, fridge, washing_machine, aquarium, crt_tv, mirror, guitar, gnome, bust, mattress, microwave,
              trophy, arcade, drum, globe]:
        f()
    print("ALL CARGO DONE")
