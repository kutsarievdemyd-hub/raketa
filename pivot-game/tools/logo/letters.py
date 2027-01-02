"""The letters of the game's name, one mesh each, for logo.gd.

    blender -b --python tools/logo/letters.py -- OUT.glb
"""
import math
import os
import sys

import bpy
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "godot", "assets", "fonts", "LilitaOne-Regular.ttf")
OUT = sys.argv[sys.argv.index("--") + 1]

bpy.ops.wm.read_factory_settings(use_empty=True)
font = bpy.data.fonts.load(FONT)
for n, ch in enumerate("SENDANYONE!"):
    cu = bpy.data.curves.new("L%d" % n, "FONT")
    cu.body = ch
    cu.font = font
    cu.size = 1.0
    cu.extrude = 0.13
    cu.bevel_depth = 0.032
    cu.bevel_resolution = 5
    cu.offset = -0.004
    cu.resolution_u = 24
    cu.align_x = "CENTER"
    o = bpy.data.objects.new("L%d" % n, cu)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.object
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.use_auto_smooth = True
    o.data.auto_smooth_angle = math.radians(38)
    o.data.transform(Matrix.Rotation(math.radians(90), 4, "X"))      # (standing up)
    o.select_set(False)
    xs = [v.co.x for v in o.data.vertices]
    ys = [v.co.z for v in o.data.vertices]
    print("LETTER", ch, round(min(xs), 3), round(max(xs), 3), round(min(ys), 3), round(max(ys), 3))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_materials="NONE")
