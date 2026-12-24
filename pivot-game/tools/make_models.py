"""Builds every 3D model of Fragile Movers in Blender and exports them as .glb files.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_models.py
Writes into pivot-game/godot/assets/models/.

Conventions: meters, Blender +Y is the model's front (it becomes Godot's -Z forward).
Objects whose names Godot code looks up (Body, PupilL, ...) are named explicitly.
"""
import math
import os

import bpy
import bmesh
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "models")
os.makedirs(OUT, exist_ok=True)

_mats = {}


# ------------------------------------------------------------------ helpers

def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.curves):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def mat(name, rgb, rough=0.6, metal=0.0, emit=None):
    key = name
    if key in _mats and _mats[key].name in bpy.data.materials:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*srgb(rgb), 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = (*srgb(emit), 1.0)
        bsdf.inputs["Emission Strength"].default_value = 3.0
    _mats[key] = m
    return m


def srgb(hexstr):
    h = hexstr.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    # Blender stores linear values; convert from sRGB
    return tuple((v / 12.92) if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


def finish(obj, material=None, bevel=0.0, segments=3, subdiv=0, smooth=True, name=None):
    if name:
        obj.name = name
    if material is not None:
        obj.data.materials.clear()
        obj.data.materials.append(material)
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = segments
        b.limit_method = "ANGLE"
    if subdiv > 0:
        s = obj.modifiers.new("Subd", "SUBSURF")
        s.levels = subdiv
        s.render_levels = subdiv
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
        if bevel > 0 or subdiv == 0:
            w = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
            w.keep_sharp = True
            if hasattr(obj.data, "use_auto_smooth"):
                obj.data.use_auto_smooth = True
    return obj


def grid_cut(obj, step):
    """Cuts the mesh into a grid of about `step` metres (flat cuts, so it looks the same),
    so that the game can dent it: a dent needs vertices in the middle of a panel too."""
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    for axis in range(3):
        lo = min(v.co[axis] for v in bm.verts)
        hi = max(v.co[axis] for v in bm.verts)
        n = int((hi - lo) / step)
        for k in range(1, n + 1):
            co = [0.0, 0.0, 0.0]
            no = [0.0, 0.0, 0.0]
            co[axis] = lo + (hi - lo) * k / (n + 1)
            no[axis] = 1.0
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    bm.to_mesh(me)
    bm.free()
    me.update()


def box(size, loc, material, bevel=0.02, name=None, rot=(0, 0, 0), subdiv=0, segments=3, grid=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if grid > 0.0:
        grid_cut(o, grid)
    return finish(o, material, bevel=bevel, segments=segments, subdiv=subdiv, name=name)


def sphere(radius, loc, material, scale=(1, 1, 1), name=None, segs=32, rings=16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, location=loc, segments=segs, ring_count=rings, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, material, name=name)


def cyl(radius, depth, loc, material, rot=(0, 0, 0), name=None, verts=32, bevel=0.0, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=loc, rotation=rot, vertices=verts)
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=radius, radius2=r2, depth=depth, location=loc, rotation=rot, vertices=verts)
    o = bpy.context.object
    return finish(o, material, bevel=bevel, name=name)


def torus(major, minor, loc, material, rot=(0, 0, 0), name=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot,
                                     major_segments=32 if major > 0.09 else 24 if major > 0.05 else 16,
                                     minor_segments=12 if minor > 0.012 else 8 if minor > 0.006 else 6)
    return finish(bpy.context.object, material, name=name)


def lathe(profile, material, name=None, loc=(0, 0, 0), steps=40):
    """Spins a list of (radius, z) points around Z."""
    me = bpy.data.meshes.new(name or "lathe")
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        ring = []
        for i in range(steps):
            a = 2 * math.pi * i / steps
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(steps):
            j = (i + 1) % steps
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    bottom = bm.faces.new(list(reversed(rings[0])))
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name or "lathe", me)
    bpy.context.collection.objects.link(o)
    o.location = loc
    bpy.context.view_layer.objects.active = o
    return finish(o, material)


def text(s, loc, size, material, rot=(math.radians(90), 0, 0), extrude=0.01, name=None, align="CENTER"):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    o = bpy.context.object
    o.data.body = s
    o.data.size = size
    o.data.resolution_u = 2 if size < 0.05 else 3 if size < 0.2 else 5  # (12 by default: 500 triangles for an S)
    o.data.extrude = extrude
    o.data.align_x = align
    o.data.align_y = "CENTER"
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.object
    return finish(o, material, smooth=False, name=name)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")  # applies modifiers
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    return o


def export(filename):
    path = os.path.join(OUT, filename)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    print("exported", filename)


# ------------------------------------------------------------------ colors

INK = mat("Ink", "#15161A", 0.4)
WHITE = mat("EyeWhite", "#FAFAF5", 0.25)
WOOD_DARK = mat("WoodDark", "#5B3A22", 0.55)
METAL = mat("Metal", "#B8BEC6", 0.35, 0.8)
RUBBER = mat("Rubber", "#1C1D21", 0.85)


# ------------------------------------------------------------------ characters

def eyes(z, y, spread, r, pupil_r, prefix=""):
    """Big googly eyes. Pupils are separate objects so the game can jiggle them."""
    sphere(r, (-spread, y, z), WHITE, scale=(1, 0.75, 1), name=prefix + "EyeL")
    sphere(r, (spread, y, z), WHITE, scale=(1, 0.75, 1), name=prefix + "EyeR")
    sphere(pupil_r, (-spread, y + r * 0.62, z), INK, scale=(1, 0.5, 1), name=prefix + "PupilL")
    sphere(pupil_r, (spread, y + r * 0.62, z), INK, scale=(1, 0.5, 1), name=prefix + "PupilR")


def bean(name, material, height=1.55, radius=0.42):
    """A soft bean-shaped body standing on z=0."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=40, ring_count=24, location=(0, 0, 0))
    o = bpy.context.object
    me = o.data
    for v in me.vertices:
        z = v.co.z  # -1..1
        t = (z + 1) / 2  # 0 bottom .. 1 top
        # wider bottom, slightly narrower top
        k = 1.0 + 0.12 * (1 - t) - 0.08 * t
        v.co.x *= radius * k
        v.co.y *= radius * k * 0.92
        v.co.z = t * height
        # flatten the very bottom so it stands
        if t < 0.06:
            v.co.z = max(v.co.z, 0.02)
    return finish(o, material, subdiv=1, name=name)


def mover():
    reset()
    body = mat("Body", "#FF7A1A", 0.55)  # the game recolors this per player
    vest = mat("Vest", "#FFD23F", 0.5)
    stripe = mat("Reflective", "#E8EEF2", 0.2, 0.3)
    cap = mat("Cap", "#24324A", 0.6)
    bean("Body", body)
    # hi-vis vest: a slightly bigger band around the belly
    bpy.ops.mesh.primitive_cylinder_add(radius=0.47, depth=0.55, location=(0, 0, 0.62), vertices=40)
    v = finish(bpy.context.object, vest, bevel=0.03, name="Vest")
    for zz in (0.5, 0.72):
        torus(0.472, 0.022, (0, 0, zz), stripe, name="VestStripe")
    # cap + visor
    sphere(0.36, (0, 0, 1.42), cap, scale=(1, 1, 0.55), name="Cap")
    box((0.42, 0.34, 0.04), (0, 0.32, 1.42), cap, bevel=0.015, name="Visor")
    cyl(0.04, 0.04, (0, 0, 1.62), cap, name="CapButton")
    eyes(1.12, 0.3, 0.14, 0.13, 0.055)
    # mustache, because why not
    m = sphere(0.09, (-0.07, 0.38, 0.92), INK, scale=(1.3, 0.5, 0.45), name="MustacheL")
    m = sphere(0.09, (0.07, 0.38, 0.92), INK, scale=(1.3, 0.5, 0.45), name="MustacheR")
    mover_gear(cap)
    export("mover.glb")


def mover_gear(cap):
    """Work boots, a tool belt, a pocket with a pencil and a logo on the cap: small things
    the other movers notice when you walk past them carrying a fridge."""
    leather = mat("BootLeather", "#8A5A32", 0.65)
    sole = mat("BootSole", "#2A2420", 0.9)
    lace = mat("BootLace", "#E9DCC2", 0.8)
    belt = mat("ToolBelt", "#6B4423", 0.6)
    tape = mat("TapeMeasure", "#FFC21A", 0.4)
    pocket = mat("VestPocket", "#24324A", 0.6)
    parts = []
    for sx in (-1, 1):
        x = sx * 0.19
        parts.append(box((0.2, 0.36, 0.16), (x, 0.24, 0.08), leather, bevel=0.06))       # boot
        parts.append(box((0.22, 0.38, 0.045), (x, 0.245, 0.022), sole, bevel=0.015))     # sole
        parts.append(sphere(0.1, (x, 0.38, 0.075), leather, scale=(1.0, 0.75, 0.62)))   # round toe
        for k in range(3):  # laces across the tongue
            parts.append(box((0.11, 0.018, 0.012), (x, 0.26 + 0.045 * k, 0.163 - 0.012 * k), lace, bevel=0.004,
                             rot=(math.radians(-14), 0, 0)))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    bpy.context.object.name = "Boots"
    # tool belt worn over the vest, with a pouch, a tape measure and a hammer hanging off it
    b = torus(0.47, 0.035, (0, 0, 0.405), belt, name="ToolBelt")
    b.scale = (1.0, 1.0, 1.3)
    bpy.ops.object.transform_apply(scale=True)
    box((0.12, 0.04, 0.085), (0, 0.5, 0.405), METAL, bevel=0.012, name="Buckle")
    box((0.18, 0.1, 0.2), (-0.37, 0.34, 0.35), belt, bevel=0.035, name="Pouch", rot=(0, 0, math.radians(47)))
    box((0.19, 0.03, 0.07), (-0.385, 0.355, 0.43), belt, bevel=0.012, name="PouchFlap", rot=(0, 0, math.radians(47)))
    cyl(0.072, 0.06, (0.52, 0.02, 0.38), tape, rot=(0, math.radians(90), 0), name="TapeMeasure")
    box((0.03, 0.05, 0.03), (0.54, 0.07, 0.33), INK, bevel=0.008, name="TapeTab")
    box((0.05, 0.17, 0.05), (-0.37, -0.37, 0.405), METAL, bevel=0.012, name="HammerHead", rot=(0, 0, math.radians(-135)))
    cyl(0.017, 0.27, (-0.37, -0.37, 0.26), WOOD_DARK, name="HammerHandle")
    # chest pocket on the vest, with a pencil in it
    box((0.15, 0.04, 0.13), (0.17, 0.445, 0.75), pocket, bevel=0.02, name="Pocket", rot=(0, 0, math.radians(21)))
    cyl(0.011, 0.16, (0.15, 0.452, 0.83), mat("Pencil", "#FFB627", 0.5), name="Pencil")
    cyl(0.011, 0.025, (0.15, 0.452, 0.922), mat("Eraser", "#F28AA0", 0.6), name="Eraser")
    # a tiny company logo on the cap
    text("FM", (0, 0.322, 1.5), 0.08, mat("CapLogo", "#FFD23F", 0.5), rot=(math.radians(68), 0, math.radians(180)),
         extrude=0.006, name="CapLogo")


def hand():
    reset()
    glove = mat("Glove", "#F5F0E6", 0.7)
    sphere(0.11, (0, 0, 0), glove, scale=(1, 1.25, 0.7), name="Palm")
    sphere(0.05, (0.1, 0.05, 0.02), glove, scale=(1, 1.3, 0.9), name="Thumb")
    cyl(0.085, 0.07, (0, -0.15, 0), glove, rot=(math.radians(90), 0, 0), name="Cuff")
    export("hand.glb")


def client():
    reset()
    cardigan = mat("Cardigan", "#8E7CC3", 0.85)
    skin = mat("Skin", "#F2C9A8", 0.6)
    hair = mat("Hair", "#F1F1F1", 0.9)
    bean("Body", cardigan, height=1.4, radius=0.4)
    sphere(0.3, (0, 0.02, 1.2), skin, scale=(1, 0.95, 0.9), name="Face")
    sphere(0.33, (0, -0.06, 1.36), hair, scale=(1.05, 1, 0.7), name="Hair")
    sphere(0.15, (0, -0.12, 1.6), hair, name="Bun")
    eyes(1.22, 0.26, 0.11, 0.07, 0.03)
    torus(0.075, 0.012, (-0.11, 0.32, 1.22), METAL, rot=(math.radians(90), 0, 0), name="GlassL")
    torus(0.075, 0.012, (0.11, 0.32, 1.22), METAL, rot=(math.radians(90), 0, 0), name="GlassR")
    sphere(0.05, (0, 0.3, 1.12), skin, name="Nose")
    # pearl necklace
    pearl = mat("Pearl", "#FFF8EE", 0.2)
    for i in range(14):
        a = math.pi * (0.15 + 0.7 * i / 13)
        sphere(0.025, (0.3 * math.cos(a) - 0.0, 0.3 * math.sin(a) * 0.9, 0.98), pearl, name="Pearl")
    # cane
    cyl(0.025, 1.0, (0.45, 0.15, 0.5), WOOD_DARK, name="Cane")
    torus(0.07, 0.025, (0.45, 0.22, 1.0), WOOD_DARK, rot=(math.radians(90), 0, math.radians(90)), name="CaneHook")
    export("client.glb")


def karen():
    reset()
    suit = mat("Blazer", "#B04A8C", 0.7)
    skin = mat("Skin", "#F2C9A8", 0.6)
    hair = mat("Bob", "#E8C26A", 0.6)
    bean("Body", suit, height=1.6, radius=0.42)
    sphere(0.31, (0, 0.03, 1.32), skin, scale=(1, 0.95, 0.95), name="Face")
    # the legendary asymmetric bob
    sphere(0.36, (0.05, -0.05, 1.45), hair, scale=(1.1, 1.05, 0.75), name="BobTop")
    box((0.22, 0.3, 0.42), (-0.28, 0.05, 1.3), hair, bevel=0.08, name="BobSide", rot=(0, math.radians(-12), 0))
    box((0.16, 0.25, 0.28), (0.3, 0.0, 1.38), hair, bevel=0.06, name="BobShort")
    eyes(1.34, 0.28, 0.11, 0.075, 0.032)
    # angry eyebrows
    box((0.12, 0.02, 0.025), (-0.11, 0.35, 1.45), INK, bevel=0.005, rot=(0, math.radians(-20), 0), name="BrowL")
    box((0.12, 0.02, 0.025), (0.11, 0.35, 1.45), INK, bevel=0.005, rot=(0, math.radians(20), 0), name="BrowR")
    # phone, ready to call the manager
    box((0.08, 0.02, 0.15), (0.38, 0.25, 1.1), INK, bevel=0.01, name="Phone")
    export("karen.glb")


def cat():
    reset()
    fur = mat("Fur", "#F28C28", 0.9)
    belly = mat("Belly", "#FFE2C2", 0.9)
    pink = mat("Pink", "#F4A6B8", 0.6)
    sphere(0.17, (0, 0, 0.2), fur, scale=(1, 1.7, 0.95), name="Body")
    sphere(0.13, (0, -0.02, 0.15), belly, scale=(0.9, 1.5, 0.8), name="Belly")
    sphere(0.13, (0, 0.3, 0.33), fur, scale=(1.1, 1, 0.95), name="Head")
    for sx in (-1, 1):
        cyl(0.06, 0.1, (0.07 * sx, 0.3, 0.46), fur, r2=0.0, rot=(0, math.radians(15 * sx), 0), name="Ear")
        cyl(0.032, 0.18, (0.08 * sx, 0.18, 0.09), fur, name="Leg")
        cyl(0.032, 0.18, (0.08 * sx, -0.2, 0.09), fur, name="Leg")
    sphere(0.02, (0, 0.42, 0.33), pink, name="Nose")
    eyes(0.37, 0.39, 0.055, 0.04, 0.018)
    # tail: a bent tube
    bpy.ops.curve.primitive_bezier_curve_add(location=(0, -0.3, 0.25))
    c = bpy.context.object
    c.data.bevel_depth = 0.03
    c.data.bevel_resolution = 4
    pts = c.data.splines[0].bezier_points
    pts[0].co = Vector((0, 0, 0))
    pts[0].handle_left = Vector((0, 0.1, -0.05))
    pts[0].handle_right = Vector((0, -0.1, 0.05))
    pts[1].co = Vector((0, -0.12, 0.3))
    pts[1].handle_left = Vector((0, -0.2, 0.1))
    pts[1].handle_right = Vector((0, -0.05, 0.4))
    bpy.ops.object.convert(target="MESH")
    finish(bpy.context.object, fur, name="Tail")
    export("cat.glb")


# ------------------------------------------------------------------ deliverables

def couch():
    reset()
    fabric = mat("CouchFabric", "#2A9D8F", 0.95)
    cushion = mat("Cushion", "#E9C46A", 0.95)
    # total size ~2.0 x 0.9 x 0.82, origin at the center of the bounding box
    zc = -0.41
    box((1.6, 0.8, 0.3), (0, 0.0, zc + 0.27), fabric, bevel=0.06, name="Base")
    for sx in (-1, 1):
        box((0.22, 0.88, 0.58), (0.89 * sx, 0.0, zc + 0.41), fabric, bevel=0.09, name="Arm")
        for sy in (-1, 1):
            cyl(0.035, 0.12, (0.85 * sx, 0.34 * sy, zc + 0.06), WOOD_DARK, r2=0.025, name="Leg")
    box((1.98, 0.24, 0.5), (0, -0.33, zc + 0.57), fabric, bevel=0.1, name="Back")
    for sx in (-1, 1):
        box((0.78, 0.66, 0.17), (0.4 * sx, 0.08, zc + 0.5), cushion, bevel=0.07, segments=4, name="Seat")
        box((0.76, 0.2, 0.42), (0.4 * sx, -0.18, zc + 0.68), cushion, bevel=0.08, segments=4,
            rot=(math.radians(-10), 0, 0), name="BackCushion")
    # a sad little throw pillow
    box((0.32, 0.12, 0.3), (-0.62, -0.02, zc + 0.72), mat("Pillow", "#E76F51", 0.95), bevel=0.06, segments=4,
        rot=(math.radians(-15), 0, math.radians(20)), name="Pillow")
    export("couch.glb")


def vase():
    reset()
    porcelain = mat("Porcelain", "#EEF3F8", 0.2)
    blue = mat("CobaltBlue", "#2F5FA7", 0.25)
    prof = [(0.1, -0.3), (0.15, -0.28), (0.2, -0.2), (0.22, -0.1), (0.2, 0.0), (0.14, 0.1), (0.075, 0.18), (0.07, 0.24), (0.11, 0.3)]
    lathe(prof, porcelain, name="Vase")
    torus(0.218, 0.012, (0, 0, -0.1), blue, name="Band")
    torus(0.2, 0.01, (0, 0, -0.2), blue, name="Band")
    torus(0.11, 0.012, (0, 0, 0.3), blue, name="Lip")
    for i in range(6):
        a = i / 6 * 2 * math.pi
        sphere(0.035, (0.205 * math.cos(a), 0.205 * math.sin(a), -0.03), blue, scale=(0.4, 0.4, 1), name="Flower")
    export("vase.glb")


def cardboard_box():
    reset()
    card = mat("Cardboard", "#B98A55", 0.9)
    tape = mat("Tape", "#D8B46A", 0.35)
    label = mat("Label", "#F4F1EA", 0.8)
    red = mat("RedInk", "#C1272D", 0.7)
    ink = mat("BoxInk", "#4A3420", 0.9)
    front = (math.radians(90), 0, math.pi)  # readable from the front (+Y)
    back = (math.radians(90), 0, 0)
    box((0.55, 0.42, 0.4), (0, 0, 0), card, bevel=0.01, name="Box")
    box((0.12, 0.425, 0.003), (0, 0, 0.2), tape, bevel=0.0, name="Tape")
    for s in (1, -1):
        box((0.12, 0.003, 0.13), (0, s * 0.2105, 0.136), tape, bevel=0.0, name="Tape")
    box((0.22, 0.003, 0.12), (0.13, 0.2105, -0.06), label, bevel=0.0, name="Label")
    text("FRAGILE", (0.13, 0.2125, -0.045), 0.05, red, rot=front, extrude=0.001, name="Fragile")
    text("(probably)", (0.13, 0.2125, -0.092), 0.025, red, rot=front, extrude=0.001, name="Fragile2")
    # the other side: which way is up, printed on the cardboard
    for x in (-0.19, 0.19):
        box((0.022, 0.002, 0.075), (x, -0.2105, -0.055), ink, bevel=0.0)
        cyl(0.036, 0.002, (x, -0.2105, 0.0), ink, rot=(math.radians(90), 0, 0), verts=3)
        box((0.075, 0.002, 0.012), (x, -0.2105, -0.108), ink, bevel=0.0)
    text("THIS WAY UP", (0, -0.2105, -0.05), 0.036, ink, rot=back, extrude=0.001)
    text("(we'll see)", (0, -0.2105, -0.092), 0.024, ink, rot=back, extrude=0.001)
    join([o for o in bpy.context.scene.objects if o.type == "MESH"], "Box")
    export("box.glb")


def banana():
    reset()
    yellow = mat("Banana", "#FFE135", 0.5)
    green = mat("BananaNeck", "#C9CF45", 0.55)
    brown = mat("Stem", "#5A3B1C", 0.8)
    # swept along an arc: a woody stem, a greenish neck, a five-sided body, a blunt dark tip
    prof = [(0.0, 0.0), (0.0, 0.010), (0.05, 0.0095), (0.09, 0.0095), (0.14, 0.013), (0.17, 0.018), (0.2, 0.023),
            (0.235, 0.0275), (0.27, 0.031), (0.315, 0.034), (0.36, 0.036), (0.42, 0.0376), (0.48, 0.0385), (0.54, 0.0388),
            (0.6, 0.0385), (0.66, 0.0376), (0.72, 0.036), (0.765, 0.0338), (0.81, 0.031), (0.845, 0.0279), (0.88, 0.024),
            (0.93, 0.0165), (0.965, 0.0105), (1.0, 0.0095), (1.0, 0.0)]
    R, m = 0.15, 20
    a0, a1 = math.radians(-80), math.radians(66)
    me = bpy.data.meshes.new("Banana")
    bm = bmesh.new()
    rings = []
    for (t, r) in prof:
        a = a0 + (a1 - a0) * t
        c = Vector((R * math.sin(a), 0, R - R * math.cos(a) + 0.038))
        out = Vector((math.sin(a), 0, -math.cos(a)))
        ridge = 0.07 * min(1.0, r / 0.03)
        ring = []
        for i in range(m):
            th = 2 * math.pi * i / m
            q = r * (1.0 + ridge * math.cos(5 * th))
            ring.append(bm.verts.new(c + out * (q * math.cos(th)) + Vector((0, q * math.sin(th), 0))))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(m):
            j = (i + 1) % m
            f = bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
            t = prof[k + 1][0]
            f.material_index = 2 if t <= 0.05 or t > 0.965 else 1 if t <= 0.14 else 0
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Banana", me)
    bpy.context.collection.objects.link(o)
    for mm in (yellow, green, brown):
        me.materials.append(mm)
    for p in me.polygons:
        p.use_smooth = True
    export("banana.glb")


# ------------------------------------------------------------------ props

def plant():
    reset()
    pot = mat("Terracotta", "#C0673A", 0.8)
    soil = mat("Soil", "#3B2A1E", 1.0)
    leaf = mat("Leaf", "#3E8E41", 0.6)
    cyl(0.22, 0.42, (0, 0, 0.21), pot, r2=0.17, rot=(math.radians(180), 0, 0), bevel=0.01, name="Pot")
    cyl(0.2, 0.02, (0, 0, 0.41), soil, name="Soil")
    for i in range(9):
        a = i / 9 * 2 * math.pi
        tilt = math.radians(35 + (i % 3) * 12)
        L = 0.45 + (i % 2) * 0.15
        x = math.cos(a) * math.sin(tilt) * L * 0.5
        y = math.sin(a) * math.sin(tilt) * L * 0.5
        z = 0.42 + math.cos(tilt) * L * 0.5
        sphere(L * 0.5, (x, y, z), leaf, scale=(0.28, 1.0, 0.07),
               rot=(tilt, 0, a + math.pi / 2), name="Leaf")
    export("plant.glb")


def lamp():
    reset()
    shade = mat("LampShade", "#F3E3C3", 0.7, emit="#FFD9A0")
    cyl(0.18, 0.04, (0, 0, 0.02), METAL, bevel=0.01, name="Base")
    cyl(0.018, 1.45, (0, 0, 0.75), METAL, name="Pole")
    cyl(0.25, 0.3, (0, 0, 1.55), shade, r2=0.15, name="Shade")
    export("lamp.glb")


def ceiling_lamp():
    reset()
    glass = mat("Glass", "#FFF4DC", 0.2, emit="#FFE0A8")
    cyl(0.06, 0.04, (0, 0, -0.02), METAL, name="Mount")
    sphere(0.16, (0, 0, -0.14), glass, scale=(1, 1, 0.6), name="Globe")
    export("ceiling_lamp.glb")


def tv_stand():
    reset()
    cab = mat("Cabinet", "#7A5233", 0.6)
    screen = mat("Screen", "#101318", 0.15)
    box((1.4, 0.45, 0.5), (0, 0, 0.25), cab, bevel=0.02, name="Cabinet")
    box((1.1, 0.08, 0.66), (0, -0.05, 0.85), INK, bevel=0.02, name="TV")
    box((1.02, 0.01, 0.58), (0, -0.0, 0.85), screen, bevel=0.0, name="Screen")
    for sx in (-1, 1):
        box((0.6, 0.01, 0.36), (0.33 * sx, 0.226, 0.25), cab, bevel=0.005, name="Door")
        sphere(0.02, (0.08 * sx, 0.235, 0.27), METAL, name="Knob")
    export("tv_stand.glb")


def mailboxes():
    reset()
    m = mat("Brass", "#B08D57", 0.35, 0.8)
    box((1.0, 0.18, 0.8), (0, 0, 0.4), METAL, bevel=0.01, name="Frame")
    for r in range(3):
        for c in range(4):
            box((0.22, 0.02, 0.22), (-0.36 + c * 0.24, 0.1, 0.13 + r * 0.26), m, bevel=0.005, name="Door")
    export("mailboxes.glb")


def radiator():
    reset()
    paint = mat("RadiatorPaint", "#E6E2DA", 0.4, 0.2)
    for i in range(10):
        box((0.06, 0.12, 0.6), (-0.3 + i * 0.066, 0, 0.35), paint, bevel=0.02, name="Fin")
    cyl(0.03, 0.72, (0, 0, 0.08), paint, rot=(0, math.radians(90), 0), name="Pipe")
    export("radiator.glb")


def door():
    """Door frame + door leaf (leaf is a separate object called Leaf, hinge at x=-0.5)."""
    reset()
    frame = mat("DoorFrame", "#EDE6D6", 0.5)
    leaf = mat("DoorLeaf", "#6E3B23", 0.55)
    box((0.1, 0.16, 2.2), (-0.6, 0, 1.1), frame, bevel=0.01, name="FrameL")
    box((0.1, 0.16, 2.2), (0.6, 0, 1.1), frame, bevel=0.01, name="FrameR")
    box((1.3, 0.16, 0.1), (0, 0, 2.25), frame, bevel=0.01, name="FrameTop")
    export("door_frame.glb")
    reset()
    box((1.08, 0.05, 2.12), (0.54, 0, 1.06), leaf, bevel=0.01, name="Leaf")
    for zz in (0.55, 1.5):
        box((0.8, 0.012, 0.7), (0.54, 0.03, zz), leaf, bevel=0.02, name="Panel")
    sphere(0.035, (0.98, 0.06, 1.0), mat("Brass", "#B08D57", 0.35, 0.8), name="Knob")
    export("door_leaf.glb")


def painting():
    reset()
    frame = mat("GoldFrame", "#C9A24A", 0.35, 0.8)
    canvas = mat("Canvas", "#7FA7C9", 0.9)
    box((0.9, 0.05, 0.7), (0, 0, 0), frame, bevel=0.02, name="Frame")
    box((0.78, 0.01, 0.58), (0, 0.025, 0), canvas, bevel=0.0, name="Canvas")
    # a very serious portrait of a cat
    sphere(0.12, (0, 0.035, 0.02), mat("Fur", "#F28C28", 0.9), scale=(1, 0.2, 1), name="CatFace")
    eyes(0.05, 0.05, 0.045, 0.03, 0.013, prefix="Portrait")
    export("painting.glb")


def cord(points, radius, material, sides=6):
    """A round cord through a list of points."""
    pts = [Vector(p) for p in points]
    me = bpy.data.meshes.new("Cord")
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
        b = d.cross(a)
        rings.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / sides) + b * math.sin(2 * math.pi * k / sides)) * radius)
                      for k in range(sides)])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Cord", me)
    bpy.context.collection.objects.link(o)
    return finish(o, material)


def cab_inside(W, cy0, cy1):
    """Everything the driver looks at all day: trim over the bare blue steel, dials, a radio,
    a CB with a curly cord, the gear stick, and a steering wheel that faces the driver."""
    cyc = (cy0 + cy1) / 2
    rad = math.radians
    dash = mat("Dashboard", "#2B2F36", 0.6)
    lower = mat("DashLower", "#3B4048", 0.75)
    liner = mat("Headliner", "#BDB7AA", 0.95)
    card = mat("DoorCard", "#4B5059", 0.85)
    cloth = mat("DoorCloth", "#8A5A4C", 0.95)
    chrome = mat("Grille", "#C9CED6", 0.3, 0.8)
    face = mat("DialFace", "#F7F1E0", 0.6, emit="#F7E9C0")
    lcd = mat("RadioLcd", "#7FE0B0", 0.4, emit="#58D69A")
    warn = mat("WarnLamp", "#FFB020", 0.4, emit="#FFA020")
    for m, k in ((face, 0.22), (lcd, 0.9), (warn, 1.2)):
        m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k
    needle = mat("Needle", "#D7263D", 0.5)
    paper = mat("NotePaper", "#F6F2E4", 0.9)
    sticker = mat("StickerYellow", "#FFD23F", 0.6)
    b = []

    # trim: headliner, back wall, door cards, floor mat, and a knee panel under the dash
    b.append(box((W - 0.2, cy1 - cy0 - 0.2, 0.02), (0, cyc - 0.02, 2.288), liner, bevel=0.0, grid=0.2))
    b.append(box((W - 0.2, 0.02, 1.72), (0, cy0 + 0.095, 1.42), liner, bevel=0.0, grid=0.22))
    b.append(box((W - 0.12, cy1 - cy0 - 0.6, 0.02), (0, cyc - 0.2, 0.562), RUBBER, bevel=0.0, grid=0.3))
    b.append(box((W - 0.16, 0.03, 0.75), (0, cy1 - 0.565, 0.935), lower, bevel=0.0, grid=0.2))
    b.append(box((W - 0.2, 0.2, 0.05), (0, cy1 - 0.66, 1.29), lower, bevel=0.02, grid=0.2))
    for sx in (-1, 1):
        x = sx * (W / 2 - 0.083)
        b.append(box((0.026, 1.6, 0.78), (x, cyc, 0.965), card, bevel=0.008, grid=0.18))
        b.append(box((0.012, 1.1, 0.26), (x - sx * 0.016, cyc - 0.05, 1.2), cloth, bevel=0.004, grid=0.2))
        b.append(box((0.075, 0.52, 0.055), (x - sx * 0.045, cyc - 0.1, 1.03), dash, bevel=0.018))
        b.append(box((0.02, 0.13, 0.03), (x - sx * 0.026, cyc + 0.36, 1.26), chrome, bevel=0.008))
        # the window winder, and a speaker down by the feet
        b.append(cyl(0.028, 0.03, (x - sx * 0.03, cyc + 0.28, 1.03), chrome, rot=(0, rad(90), 0), verts=16))
        b.append(box((0.012, 0.022, 0.13), (x - sx * 0.05, cyc + 0.31, 1.085), chrome, bevel=0.004, rot=(rad(-28), 0, 0)))
        b.append(sphere(0.02, (x - sx * 0.065, cyc + 0.337, 1.14), INK, segs=12, rings=8))
        b.append(cyl(0.095, 0.012, (x - sx * 0.016, cyc + 0.38, 0.75), INK, rot=(0, rad(90), 0), verts=24))
        for k in range(3):
            b.append(torus(0.03 + 0.024 * k, 0.003, (x - sx * 0.023, cyc + 0.38, 0.75), chrome, rot=(0, rad(90), 0)))

    # the dials, under a hood, on the driver's side of the dash
    yf = cy1 - 0.625   # the dash's face
    dx, dz = -0.5, 1.44
    b.append(box((0.54, 0.22, 0.045), (dx, yf + 0.06, 1.562), dash, bevel=0.018, rot=(rad(6), 0, 0), grid=0.18))
    for sx in (-1, 1):
        b.append(box((0.035, 0.2, 0.13), (dx + sx * 0.253, yf + 0.055, 1.505), dash, bevel=0.014))
    b.append(box((0.47, 0.012, 0.165), (dx, yf - 0.008, dz + 0.015), INK, bevel=0.004))
    for k, (ox, label, turn) in enumerate(((-0.115, "MPH", 38.0), (0.115, "FUEL", 118.0))):
        cx, cz = dx + ox, dz + 0.018
        b.append(cyl(0.068, 0.008, (cx, yf - 0.018, cz), face, rot=(rad(90), 0, 0), verts=36))
        b.append(torus(0.069, 0.005, (cx, yf - 0.022, cz), chrome, rot=(rad(90), 0, 0)))
        for i in range(9):
            a = rad(210 - i * 30)
            b.append(box((0.012, 0.003, 0.0035), (cx + math.cos(a) * 0.056, yf - 0.0235, cz + math.sin(a) * 0.056), INK, bevel=0.0, rot=(0, -a, 0)))
        a = rad(turn)
        b.append(box((0.052, 0.003, 0.005), (cx + math.cos(a) * 0.024, yf - 0.026, cz + math.sin(a) * 0.024), needle, bevel=0.0, rot=(0, -a, 0)))
        b.append(cyl(0.007, 0.008, (cx, yf - 0.026, cz), INK, rot=(rad(90), 0, 0), verts=12))
        b.append(text(label, (cx, yf - 0.0235, cz - 0.034), 0.018, INK, rot=(rad(90), 0, 0), extrude=0.0005))
    b.append(cyl(0.006, 0.006, (dx, yf - 0.017, dz + 0.055), warn, rot=(rad(90), 0, 0), verts=12))   # check engine. always.
    b.append(cyl(0.006, 0.006, (dx, yf - 0.017, dz + 0.03), needle, rot=(rad(90), 0, 0), verts=12))

    # air vents, the radio, the glove box
    for vx in (-0.93, -0.12, 0.40, 0.96):
        b.append(box((0.15, 0.012, 0.075), (vx, yf - 0.004, 1.435), INK, bevel=0.004))
        for i in range(4):
            b.append(box((0.135, 0.014, 0.006), (vx, yf - 0.01, 1.409 + i * 0.0175), lower, bevel=0.0, rot=(rad(25), 0, 0)))
    b.append(box((0.27, 0.014, 0.085), (0.13, yf - 0.005, 1.432), INK, bevel=0.005))
    b.append(box((0.12, 0.006, 0.036), (0.13, yf - 0.013, 1.446), lcd, bevel=0.0))
    b.append(text("FM 99.PIVOT", (0.13, yf - 0.0165, 1.446), 0.017, INK, rot=(rad(90), 0, 0), extrude=0.0005))
    for sx in (-1, 1):
        b.append(cyl(0.016, 0.022, (0.13 + sx * 0.1, yf - 0.02, 1.435), chrome, rot=(rad(90), 0, 0), verts=18))
    for i in range(5):
        b.append(box((0.018, 0.008, 0.01), (0.082 + i * 0.024, yf - 0.014, 1.412), chrome, bevel=0.002))
    b.append(box((0.36, 0.01, 0.12), (0.68, yf - 0.003, 1.425), lower, bevel=0.004))
    b.append(box((0.05, 0.012, 0.016), (0.68, yf - 0.012, 1.468), chrome, bevel=0.004))
    b.append(box((0.17, 0.002, 0.045), (0.68, yf - 0.0095, 1.41), sticker, bevel=0.0, rot=(0, rad(3), 0)))
    b.append(text("NAPKINS ONLY", (0.68, yf - 0.011, 1.41), 0.019, INK, rot=(rad(90), rad(3), 0), extrude=0.0005))

    # the job sheet lying on the dash
    b.append(box((0.17, 0.24, 0.008), (0.16, cy1 - 0.42, 1.506), cloth, bevel=0.002, rot=(0, 0, rad(-14))))
    b.append(box((0.15, 0.2, 0.004), (0.163, cy1 - 0.43, 1.512), paper, bevel=0.0, rot=(0, 0, rad(-14))))
    b.append(box((0.06, 0.02, 0.012), (0.137, cy1 - 0.325, 1.515), chrome, bevel=0.003, rot=(0, 0, rad(-14))))

    # sun visors folded up, and the CB radio the boss calls on, with its curly cord
    for sx in (-1, 1):
        b.append(box((0.62, 0.17, 0.022), (sx * 0.62, cy1 - 0.24, 2.262), card, bevel=0.009, rot=(rad(-9), 0, 0)))
    b.append(box((0.24, 0.15, 0.06), (0, cy1 - 0.27, 2.246), INK, bevel=0.01))
    b.append(box((0.07, 0.004, 0.028), (-0.05, cy1 - 0.347, 2.247), lcd, bevel=0.0))
    b.append(text("19", (-0.05, cy1 - 0.3495, 2.247), 0.026, INK, rot=(rad(90), 0, 0), extrude=0.0005))
    for ox in (0.03, 0.075):
        b.append(cyl(0.011, 0.014, (ox, cy1 - 0.351, 2.245), chrome, rot=(rad(90), 0, 0), verts=14))
    b.append(box((0.05, 0.034, 0.075), (0.155, cy1 - 0.3, 2.17), INK, bevel=0.012))
    b.append(cyl(0.015, 0.004, (0.155, cy1 - 0.319, 2.18), chrome, rot=(rad(90), 0, 0), verts=16))
    curl = []
    for i in range(121):
        t = i / 120.0
        a = t * 2 * math.pi * 11
        # from the handset down and back up to the radio
        cx = 0.155 - 0.11 * t
        cz = 2.13 - 0.1 * math.sin(math.pi * t) + 0.085 * t
        curl.append((cx + math.cos(a) * 0.009, cy1 - 0.3 + math.sin(a) * 0.009, cz))
    b.append(cord(curl, 0.0026, INK, 5))

    # the gear stick between the seats, with a rubber boot
    b.append(cyl(0.075, 0.09, (0.02, cy0 + 1.02, 0.6), INK, r2=0.025, verts=20))
    b.append(cyl(0.011, 0.5, (0.02, cy0 + 1.045, 0.86), chrome, rot=(rad(-6), 0, 0), verts=12))
    b.append(sphere(0.031, (0.02, cy0 + 1.072, 1.125), INK, segs=18, rings=12))
    join(b, "CabInside")

    # the steering wheel faces the driver; its column runs down into the panel. Its origin is
    # the hub and it keeps its tilt, so the game can turn it round its own axis.
    tilt = rad(38)
    hub = Vector((-0.5, cy1 - 0.85, 1.41))
    axis = Vector((0, -math.sin(tilt), math.cos(tilt)))    # towards the driver
    up = Vector((0, math.cos(tilt), math.sin(tilt)))       # across the wheel, away from the driver
    wheel = [torus(0.2, 0.0175, hub, INK, rot=(tilt, 0, 0))]
    wheel.append(cyl(0.055, 0.045, hub - axis * 0.012, dash, rot=(tilt, 0, 0), bevel=0.012, verts=28))
    wheel.append(cyl(0.03, 0.006, hub + axis * 0.0125, sticker, rot=(tilt, 0, 0), verts=24))
    for a in (rad(8), rad(172), rad(270)):
        d = Vector((math.cos(a), 0, 0)) + up * math.sin(a)
        o = box((0.155, 0.028, 0.012), (0, 0, 0), chrome, bevel=0.004)
        o.matrix_world = Matrix.Translation(hub + d * 0.122 - axis * 0.008) @ Matrix.Rotation(tilt, 4, "X") @ Matrix.Rotation(a, 4, "Z")
        wheel.append(o)
    join(wheel, "SteeringWheel")
    col = [cyl(0.024, 0.44, hub - axis * 0.24, INK, rot=(tilt, 0, 0), verts=16),
           box((0.095, 0.1, 0.17), hub - axis * 0.13, lower, bevel=0.02, rot=(tilt, 0, 0))]
    for sx in (-1, 1):
        col.append(cyl(0.006, 0.17, hub - axis * 0.075 + Vector((sx * 0.1, 0, 0)), INK, rot=(0, rad(90), 0), verts=10))
        col.append(cyl(0.01, 0.035, hub - axis * 0.075 + Vector((sx * 0.185, 0, 0)), dash, rot=(0, rad(90), 0), verts=12))
    join(col, "Column")


def truck():
    reset()
    blue = mat("TruckBlue", "#2E6FD8", 0.4, 0.3)
    white = mat("TruckWhite", "#F4F4F0", 0.45)
    glass = mat("Windshield", "#9CC7E8", 0.05, 0.5)
    yellow = mat("SignYellow", "#FFD23F", 0.5)
    # cargo box: open at the back (+Y side is the front of the truck, so back is -Y)
    L, W, H = 4.4, 2.3, 2.4
    z0 = 0.75
    box((W, L, 0.12), (0, 0, z0), white, bevel=0.02, name="CargoFloor")
    box((0.1, L, H), (-W / 2, 0, z0 + H / 2), white, bevel=0.03, name="CargoWallL", grid=0.22)
    box((0.1, L, H), (W / 2, 0, z0 + H / 2), white, bevel=0.03, name="CargoWallR", grid=0.22)
    box((W, 0.1, H), (0, L / 2, z0 + H / 2), white, bevel=0.03, name="CargoFront", grid=0.22)
    box((W + 0.1, L + 0.1, 0.1), (0, 0, z0 + H), white, bevel=0.03, name="CargoRoof", grid=0.25)
    # blue stripe + logo on both sides
    for sx in (-1, 1):
        box((0.02, L, 0.4), (sx * (W / 2 + 0.05), 0, z0 + 0.9), blue, bevel=0.0, name="Stripe", grid=0.22)
        # (painted on: thicker than this and the small print is all sides, no letters)
        text("FRAGILE MOVERS INC.", (sx * (W / 2 + 0.053), 0, z0 + 1.6), 0.32, blue,
             rot=(math.radians(90), 0, math.radians(90 if sx > 0 else -90)), extrude=0.003, name="Logo")
        text("1.2 stars on Yelp", (sx * (W / 2 + 0.053), 0, z0 + 1.25), 0.16, INK,
             rot=(math.radians(90), 0, math.radians(90 if sx > 0 else -90)), extrude=0.003, name="Rating")
    # cab: hollow, so the driver sees a real cabin from inside
    cy0, cy1 = L / 2 + 0.1, L / 2 + 1.9  # cab spans y 2.3 .. 4.1
    cyc = (cy0 + cy1) / 2
    glass = mat("Windshield", "#BFE3F5", 0.05, 0.3)
    glass.blend_method = "BLEND"
    glass.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.22
    dash = mat("Dashboard", "#2B2F36", 0.6)
    seat = mat("SeatFabric", "#8C3B2E", 0.9)
    box((W, 1.8, 0.1), (0, cyc, 0.5), blue, bevel=0.03, name="CabFloor")
    box((W, 0.55, 1.0), (0, cy1 - 0.27, 0.95), blue, bevel=0.12, segments=4, name="Hood", grid=0.16)
    for sx in (-1, 1):
        box((0.07, 1.8, 0.95), (sx * (W / 2 - 0.035), cyc, 0.95), blue, bevel=0.03, name="Door", grid=0.18)
        # the side glass fills the whole frame: from pillar to pillar, from the door up into the
        # roof (it used to stop short, leaving open slits round it you could see the street through)
        box((0.03, 1.66, 0.95), (sx * (W / 2 - 0.02), cyc, 1.865), glass, bevel=0.005, name="SideWindow", grid=0.2)
        box((0.1, 0.1, 1.0), (sx * (W / 2 - 0.05), cy1 - 0.05, 1.86), blue, bevel=0.03, name="APillar", grid=0.2)
        box((0.1, 0.1, 1.0), (sx * (W / 2 - 0.05), cy0 + 0.05, 1.86), blue, bevel=0.03, name="BPillar", grid=0.2)
        # a rubber seal along the top of the door glass, under the roof's rounded edge
        box((0.08, 1.8, 0.05), (sx * (W / 2 - 0.04), cyc, 2.31), INK, bevel=0.01, name="WindowSeal", grid=0.2)
        cyl(0.13, 0.05, (sx * 0.8, cy1 + 0.01, 1.0), mat("Headlight", "#FFF6D8", 0.1, emit="#FFF2C0"),
            rot=(math.radians(90), 0, 0), name="Headlight")
        box((0.06, 0.25, 0.18), (sx * (W / 2 + 0.08), cy1 - 0.2, 2.0), INK, bevel=0.02, name="Mirror")
    box((W + 0.04, 1.9, 0.12), (0, cyc, 2.36), blue, bevel=0.06, name="CabRoof", grid=0.2)
    box((W, 0.08, 1.0), (0, cy0 + 0.04, 1.85), blue, bevel=0.02, name="CabBack", grid=0.22)
    # the windshield runs into the pillars, the hood and the roof: no gap round its edges
    box((W - 0.16, 0.03, 0.93), (0, cy1 - 0.02, 1.865), glass, bevel=0.005, name="Windshield", grid=0.15)
    box((W - 0.1, 0.07, 0.05), (0, cy1 - 0.04, 2.31), INK, bevel=0.01, name="WindshieldSeal", grid=0.2)
    # inside: bench seat, dashboard, steering wheel, a fuzzy die and a coffee cup
    box((W - 0.25, 0.55, 0.22), (0, cy0 + 0.45, 0.75), seat, bevel=0.06, name="Seat")
    box((W - 0.25, 0.15, 0.7), (0, cy0 + 0.17, 1.15), seat, bevel=0.06, name="SeatBack")
    box((W - 0.15, 0.45, 0.2), (0, cy1 - 0.4, 1.4), dash, bevel=0.05, name="Dash", grid=0.2)
    cab_inside(W, cy0, cy1)
    sphere(0.05, (0.2, cy1 - 0.3, 2.05), PINK if "PINK" in globals() else mat("Fuzzy", "#FF8FC7", 0.95), name="FuzzyDie")
    cyl(0.04, 0.1, (0.5, cy1 - 0.45, 1.55), mat("Cup", "#F4F1EA", 0.3), name="Cup")
    chrome = mat("Grille", "#C9CED6", 0.3, 0.8)
    dark = mat("Chassis", "#2A2D33", 0.7, 0.2)
    amber = mat("Amber", "#FFB020", 0.3, emit="#FF9A00")
    red = mat("TailRed", "#D7263D", 0.3, emit="#FF2030")
    box((W, 0.12, 0.3), (0, cy1 + 0.02, 0.6), chrome, bevel=0.04, name="Bumper", grid=0.12)
    # front: dark grille with chrome slats, turn signals, a plate
    box((1.25, 0.04, 0.5), (0, cy1 + 0.01, 1.0), dark, bevel=0.02, name="GrilleBack", grid=0.12)
    for k in range(5):
        box((1.3, 0.05, 0.045), (0, cy1 + 0.035, 0.8 + k * 0.1), chrome, bevel=0.01, name="GrilleSlat", grid=0.12)
    for sx in (-1, 1):
        box((0.14, 0.05, 0.1), (sx * 1.0, cy1 + 0.01, 1.0), amber, bevel=0.01, name="TurnSignal")
    box((0.5, 0.02, 0.14), (0, cy1 + 0.09, 0.6), mat("Plate", "#FFF7E0", 0.5), bevel=0.01, name="PlateF", grid=0.1)
    text("OOPS 1", (0, cy1 + 0.105, 0.6), 0.085, INK, rot=(math.radians(90), 0, math.radians(180)), name="PlateText")
    # roof marker lights on the cab
    for k in (-1, 0, 1):
        box((0.12, 0.06, 0.05), (k * 0.3, cy1 - 0.12, 2.44), amber, bevel=0.01, name="RoofMarker")
    # "mom's attic": the cargo box reaches over the cab, like every rental moving truck
    box((W, 1.15, 0.72), (0, L / 2 + 0.55, z0 + H - 0.32), white, bevel=0.1, segments=4, name="Attic", grid=0.2)
    for sx in (-1, 1):
        box((0.02, 1.0, 0.22), (sx * (W / 2 + 0.01), L / 2 + 0.55, z0 + H - 0.3), blue, bevel=0.0, name="AtticStripe", grid=0.2)
    # mirrors on arms
    for sx in (-1, 1):
        cyl(0.018, 0.32, (sx * (W / 2 + 0.12), cy1 - 0.25, 1.75), chrome, rot=(0, math.radians(90), 0), name="MirrorArm")
        box((0.05, 0.18, 0.34), (sx * (W / 2 + 0.28), cy1 - 0.25, 1.9), INK, bevel=0.03, name="MirrorHead")
        box((0.01, 0.15, 0.3), (sx * (W / 2 + 0.25), cy1 - 0.22, 1.9), mat("MirrorGlass", "#CFE6F2", 0.05, 0.9), bevel=0.0, name="MirrorGlass")
        # step under the door, behind the front wheel
        box((0.26, 0.34, 0.05), (sx * (W / 2 - 0.08), L / 2 + 0.42, 0.4), chrome, bevel=0.01, name="Step")
    # chassis rails, fuel tank, battery box, side guard rails
    for sx in (-1, 1):
        box((0.14, 6.2, 0.2), (sx * 0.5, 0.9, 0.52), dark, bevel=0.01, name="ChassisRail")
    cyl(0.25, 0.95, (-0.86, 1.6, 0.5), chrome, rot=(math.radians(90), 0, 0), name="FuelTank", bevel=0.02)
    for k in (-1, 1):
        cyl(0.262, 0.04, (-0.86, 1.6 + k * 0.3, 0.5), dark, rot=(math.radians(90), 0, 0), name="TankStrap")
    box((0.42, 0.6, 0.38), (0.86, 1.6, 0.5), dark, bevel=0.03, name="BatteryBox")
    for zz in (0.42, 0.62):
        box((0.04, 1.5, 0.05), (1.1, 1.6, zz), chrome, bevel=0.01, name="SideGuard")
    # side marker lights + a rub rail along the bottom of the box
    for sx in (-1, 1):
        box((0.04, L, 0.1), (sx * (W / 2 + 0.06), 0, z0 + 0.12), mat("RubRail", "#8E949C", 0.4, 0.6), bevel=0.01, name="RubRail", grid=0.25)
        for yy in (-1.9, 0.0, 1.9):
            box((0.03, 0.12, 0.06), (sx * (W / 2 + 0.08), yy, z0 + 0.26), amber, bevel=0.005, name="SideMarker")
    # back: chrome corner posts, red tail lights, amber indicators, top markers (no signs)
    for sx in (-1, 1):
        box((0.12, 0.08, 2.4), (sx * (W / 2 - 0.02), -L / 2 - 0.02, z0 + H / 2), chrome, bevel=0.02, name="CornerPost", grid=0.25)
        box((0.16, 0.06, 0.26), (sx * (W / 2 - 0.14), -L / 2 - 0.06, 0.95), red, bevel=0.02, name="TailLight")
        box((0.16, 0.06, 0.1), (sx * (W / 2 - 0.14), -L / 2 - 0.06, 1.15), amber, bevel=0.01, name="RearSignal")
        box((0.08, 0.05, 0.05), (sx * 0.9, -L / 2 - 0.04, z0 + H - 0.08), red, bevel=0.005, name="TopMarker")
    # wheels: two in front, a tandem pair of axles at the back (four wheels), each with
    # its origin at the wheel centre so the game can spin them; mudflaps behind
    rims = {-1.55: "R", -0.55: "M", L / 2 + 1.0: "F"}
    for wy in (-1.55, -0.55, L / 2 + 1.0):
        for sx in (-1, 1):
            wx = sx * (W / 2 - 0.1)
            t = cyl(0.45, 0.32, (wx, wy, 0.45), RUBBER, rot=(0, math.radians(90), 0), bevel=0.07, verts=40)
            h = cyl(0.25, 0.34, (wx, wy, 0.45), METAL, rot=(0, math.radians(90), 0), bevel=0.02)
            cap = cyl(0.09, 0.37, (wx, wy, 0.45), chrome, rot=(0, math.radians(90), 0))
            parts = [t, h, cap]
            for k in range(6):
                a = k * math.pi / 3
                parts.append(cyl(0.025, 0.36, (wx, wy + math.cos(a) * 0.16, 0.45 + math.sin(a) * 0.16), dark,
                                 rot=(0, math.radians(90), 0), verts=8))
            join(parts, "Wheel%s_%s" % (rims[wy], "L" if sx < 0 else "R"))
            bpy.context.scene.cursor.location = (wx, wy, 0.45)
            bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    for sx in (-1, 1):
        box((0.36, 0.02, 0.42), (sx * (W / 2 - 0.1), -2.1, 0.42), INK, bevel=0.01, name="MudFlap")
    box((W, 0.1, 0.25), (0, -L / 2 - 0.02, 0.6), yellow, bevel=0.02, name="RearBumper", grid=0.12)

    # ---- the little things that make it a real rental truck ----
    tape_r = mat("TapeRed", "#D7263D", 0.35)
    tape_w = mat("TapeWhite", "#F7F7F2", 0.3)
    # red/white reflective tape along the bottom of the box and up the back corners
    tape = []
    n_seg = 14
    for sx in (-1, 1):
        for k in range(n_seg):
            yy = -L / 2 + 0.16 + (L - 0.32) * (k + 0.5) / n_seg
            tape.append(box((0.012, (L - 0.32) / n_seg - 0.01, 0.06), (sx * (W / 2 + 0.056), yy, z0 + 0.4),
                            tape_r if k % 2 == 0 else tape_w, bevel=0.0))
        for k in range(8):
            tape.append(box((0.07, 0.012, 0.24), (sx * (W / 2 - 0.02), -L / 2 - 0.065, z0 + 0.2 + k * 0.28),
                            tape_r if k % 2 == 0 else tape_w, bevel=0.0))
    join(tape, "ReflectTape")
    # rear plate on the bumper
    box((0.5, 0.02, 0.14), (0.62, -L / 2 - 0.08, 0.6), mat("Plate", "#FFF7E0", 0.5), bevel=0.01, name="PlateR")
    text("OOPS 1", (0.62, -L / 2 - 0.095, 0.6), 0.085, INK, rot=(math.radians(90), 0, 0), name="PlateRText")
    # wipers resting on the windshield
    for wx in (-0.45, 0.25):
        box((0.62, 0.02, 0.025), (wx, cy1 + 0.005, 1.52), INK, bevel=0.005, rot=(0, math.radians(-8), 0), name="Wiper")
    # door handles, grab bars by the doors, a sun visor
    for sx in (-1, 1):
        box((0.03, 0.17, 0.045), (sx * (W / 2 + 0.005), cy0 + 0.35, 1.28), chrome, bevel=0.01, name="DoorHandle")
        cyl(0.016, 0.55, (sx * (W / 2 + 0.035), cy0 + 0.09, 1.3), chrome, name="GrabBar")
        text("USDOT 0000001  FRAGILE MOVERS INC.", (sx * (W / 2 + 0.003), cyc + 0.15, 0.62), 0.05, INK,
             rot=(math.radians(90), 0, math.radians(90 if sx > 0 else -90)), name="DoorText")
    # (the sun visor wraps round the corners: end plates close the slits of sky beside it)
    visor = mat("Visor", "#1F2A38", 0.4, 0.2)
    box((W + 0.1, 0.28, 0.035), (0, cy1 + 0.1, 2.36), visor, bevel=0.01, rot=(math.radians(-10), 0, 0), name="Visor", grid=0.2)
    for sx in (-1, 1):
        box((0.03, 0.28, 0.13), (sx * (W / 2 + 0.035), cy1 + 0.1, 2.31), visor, bevel=0.01, rot=(math.radians(-10), 0, 0), name="VisorEnd")
    # air horns and a CB antenna on the cab roof
    for hx in (-0.55, -0.35):
        cyl(0.035, 0.34, (hx, cy1 - 0.55, 2.47), chrome, rot=(math.radians(90), 0, 0), r2=0.06, name="AirHorn")
    cyl(0.03, 0.06, (W / 2 - 0.15, cy1 - 0.5, 2.45), INK, name="AntennaBase")
    cyl(0.007, 1.0, (W / 2 - 0.15, cy1 - 0.5, 2.98), INK, verts=8, name="Antenna")
    # fenders over the front wheels
    fender = mat("Fender", "#24272D", 0.6)
    for sx in (-1, 1):
        arc = []
        for k in range(9):
            a = math.radians(8 + k * 20.5)
            arc.append(box((0.36, 0.2, 0.045), (sx * (W / 2 - 0.1), L / 2 + 1.0 + math.cos(a) * 0.55, 0.45 + math.sin(a) * 0.55),
                           fender, bevel=0.01, rot=(a - math.pi / 2, 0, 0)))
        join(arc, "Fender")
    # fuel cap, a roof vent, a ladder up the back left corner
    cyl(0.06, 0.04, (-0.86, 1.95, 0.76), chrome, name="FuelCap")
    box((0.5, 0.4, 0.12), (0, L / 2 - 0.6, z0 + H + 0.1), mat("Vent", "#D9DCE0", 0.5), bevel=0.04, name="RoofVent")
    lad = []
    for ly in (-L / 2 + 0.25, -L / 2 + 0.6):
        lad.append(cyl(0.018, 2.2, (-W / 2 - 0.09, ly, z0 + 1.25), chrome, verts=10))
    for k in range(7):
        lad.append(cyl(0.014, 0.35, (-W / 2 - 0.09, -L / 2 + 0.425, z0 + 0.35 + k * 0.32), chrome, rot=(math.radians(90), 0, 0), verts=8))
    for ly in (-L / 2 + 0.25, -L / 2 + 0.6):
        for lz in (z0 + 0.3, z0 + 2.2):
            lad.append(box((0.1, 0.025, 0.025), (-W / 2 - 0.04, ly, lz), chrome, bevel=0.0))
    join(lad, "Ladder")
    export("truck.glb")


def sign_out_of_order():
    reset()
    paper = mat("Paper", "#FFFDF4", 0.9)
    red = mat("RedInk", "#C1272D", 0.7)
    box((0.42, 0.01, 0.3), (0, 0, 0), paper, bevel=0.0, name="Paper")
    # readable from the front (+Y), where the paper is
    front = (math.radians(90), 0, math.radians(180))
    text("OUT OF\nORDER", (0, 0.007, 0.02), 0.08, red, rot=front, name="Text")
    text("since 1997", (0, 0.007, -0.1), 0.035, INK, rot=front, name="Since")
    export("sign_ooo.glb")


if __name__ == "__main__":
    mover()
    hand()
    client()
    karen()
    cat()
    couch()
    vase()
    cardboard_box()
    banana()
    plant()
    lamp()
    ceiling_lamp()
    tv_stand()
    mailboxes()
    radiator()
    door()
    painting()
    truck()
    sign_out_of_order()
    print("ALL MODELS DONE")
