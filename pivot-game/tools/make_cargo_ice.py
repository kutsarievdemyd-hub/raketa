"""Cargo that melts: the ice swan.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_cargo_ice.py
Writes ice_swan.glb into pivot-game/godot/assets/models/. Blender +Y is the front.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import box, export, mat, reset, sphere  # noqa: E402

ICE = mat("Ice", "#CFEBF7", 0.06, 0.0)
SNOW = mat("IceFrost", "#EEF8FC", 0.45)
TRAY = mat("IceTray", "#C9CED6", 0.3, 0.9)


def sweep(pts, name):
    """A tube through [(x, y, z, radius), ...]."""
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions = "3D"
    c.bevel_depth = 1.0
    c.bevel_resolution = 4
    c.resolution_u = 6
    c.use_fill_caps = True
    s = c.splines.new("NURBS")
    s.points.add(len(pts) - 1)
    for p, q in zip(s.points, pts):
        p.co = (q[0], q[1], q[2], 1.0)
        p.radius = q[3]
    s.use_endpoint_u = True
    s.order_u = 4
    ob = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.view_layer.objects.active
    return ob


def swan():
    reset()
    o = []
    body = sphere(1.0, (0, -0.04, 0.44), ICE, segs=24, rings=14)
    body.scale = (0.25, 0.42, 0.235)
    o.append(body)
    chest = sphere(1.0, (0, 0.23, 0.47), ICE, segs=20, rings=12)
    chest.scale = (0.19, 0.20, 0.22)
    o.append(chest)
    tail = sweep([(0, -0.34, 0.50, 0.16), (0, -0.50, 0.60, 0.10), (0, -0.60, 0.70, 0.015)], "Tail")
    neck = sweep([(0, 0.24, 0.46, 0.13), (0, 0.43, 0.62, 0.10), (0, 0.42, 0.84, 0.072), (0, 0.24, 0.98, 0.060), (0, 0.22, 1.16, 0.056),
                  (0, 0.34, 1.26, 0.062), (0, 0.44, 1.21, 0.066), (0, 0.50, 1.15, 0.040), (0, 0.60, 1.08, 0.012)], "Neck")
    o += [tail, neck]
    for s in (-1, 1):
        for k in range(5):
            a = 0.30 + k * 0.17
            o.append(sweep([(s * 0.17, 0.16 - k * 0.03, 0.50, 0.07), (s * (0.27 + 0.02 * k), -0.10 - k * 0.02, 0.60 + 0.05 * k, 0.075 - 0.006 * k),
                            (s * (0.24 + 0.015 * k), -0.30 - 0.06 * k * math.cos(a), 0.70 + 0.10 * k * math.sin(a) + 0.05 * k, 0.045),
                            (s * 0.20, -0.44 - 0.05 * k, 0.76 + 0.075 * k, 0.012)], "Feather"))
    bpy.ops.object.select_all(action="DESELECT")
    for q in o:
        q.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = ob.modifiers.new("R", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = 0.016
    m.use_smooth_shade = True
    k = ob.modifiers.new("S", "CORRECTIVE_SMOOTH")
    k.iterations = 6
    k.use_only_smooth = True
    d = ob.modifiers.new("D", "DECIMATE")
    d.ratio = 0.2
    for q in ("R", "S", "D"):
        bpy.ops.object.modifier_apply(modifier=q)
    ob.data.materials.clear()
    ob.data.materials.append(ICE)
    ob.name = "Swan"
    box((0.62, 0.92, 0.16), (0, 0.02, 0.17), SNOW, bevel=0.05)
    box((0.74, 1.06, 0.06), (0, 0.02, 0.05), TRAY, bevel=0.02)
    box((0.68, 1.0, 0.03), (0, 0.02, 0.085), SNOW, bevel=0.01)
    print("SWAN", len(ob.data.polygons), "faces")
    export("ice_swan.glb")


if __name__ == "__main__":
    swan()
