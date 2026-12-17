"""The city's cars for Fragile Movers: five kinds, with real parts the game can knock off.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_cars.py
Writes car.glb (hatchback), car_sedan.glb, car_van.glb, car_taxi.glb and car_pickup.glb.

Model front is Blender +Y (Godot -Z), ground at z = 0. Part names the game looks up:
Body, Roof, Cabin, BumperF, BumperR, MirrorL/R, HeadlightL/R, TailLightL/R, PlateF,
WheelFL/FR/RL/RR (origin at the wheel centre, so they can spin). "CarPaint" is the material
the game recolours. Body panels are cut into a grid so crashes can dent them.
The windows are tinted glass you can see through: inside are the seats, the dashboard and
the steering wheel (the driver sits on the left).
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import RUBBER, INK, box, cyl, export, finish, grid_cut, mat, reset, sphere, text  # noqa: E402

R90 = math.radians(90)

PAINT = mat("CarPaint", "#7FC8A9", 0.28, 0.25)
TAXI = mat("TaxiPaint", "#FFC72C", 0.3, 0.2)
GLASS = mat("CarGlass", "#8FB8D6", 0.06, 0.3)
GLASS.blend_method = "BLEND"
GLASS.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.55
CHROME = mat("Chrome", "#E7EBEF", 0.15, 1.0)
TRIM = mat("CarTrim", "#2A2D33", 0.55)
HUB = mat("Hubcap", "#C9CED6", 0.3, 0.8)
HEAD = mat("Headlight", "#FFF7D6", 0.1, emit="#FFF2C0")
TAIL = mat("TailLight", "#E63946", 0.2, emit="#B01020")
AMBER = mat("CarAmber", "#FFB020", 0.3)
PLATE = mat("Plate", "#FFFDF4", 0.5)
SEAT = mat("CarSeat", "#7D6B5D", 0.9)
CHECK = mat("Checker", "#15161A", 0.5)
BED = mat("BedLiner", "#33363C", 0.85)

# kind: length, width, body height, body bottom, cabin (length, offset, height, top inset front/back),
# wheel radius, wheelbase, hood drop, plate text
KINDS = {
    "car": dict(L=3.7, W=1.72, bh=0.6, bz=0.3, cl=2.05, co=-0.3, ch=0.62, tif=0.62, tib=0.28, wr=0.31, wb=2.35, drop=0.12, plate="OOPS 1"),
    "car_sedan": dict(L=4.35, W=1.78, bh=0.56, bz=0.3, cl=2.2, co=-0.15, ch=0.56, tif=0.62, tib=0.55, wr=0.32, wb=2.7, drop=0.1, plate="NOT ME"),
    "car_van": dict(L=4.5, W=1.86, bh=0.75, bz=0.3, cl=3.3, co=-0.45, ch=0.82, tif=0.7, tib=0.06, wr=0.34, wb=2.9, drop=0.16, plate="MOM BUS"),
    "car_taxi": dict(L=4.35, W=1.78, bh=0.56, bz=0.3, cl=2.2, co=-0.15, ch=0.56, tif=0.62, tib=0.55, wr=0.32, wb=2.7, drop=0.1, plate="TAXI 7"),
    "car_pickup": dict(L=4.8, W=1.86, bh=0.68, bz=0.34, cl=1.55, co=0.55, ch=0.66, tif=0.5, tib=0.08, wr=0.36, wb=3.0, drop=0.12, plate="HAUL IT"),
}


def beam(p0, p1, t, material, name=None):
    """A square bar from p0 to p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    bpy.ops.mesh.primitive_cube_add(size=1, location=(p0 + p1) / 2)
    o = bpy.context.object
    o.scale = (t, t, d.length)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, material, bevel=t * 0.3, name=name)


def join_named(objs, name, origin=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    if origin is not None:
        bpy.context.scene.cursor.location = origin
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return o


def shaped_body(k, paint):
    """The lower body: a rounded slab with a sloping bonnet and a softer tail."""
    L, W, bh, bz = k["L"], k["W"], k["bh"], k["bz"]
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, bz + bh / 2))
    o = bpy.context.object
    o.scale = (W, L, bh)
    bpy.ops.object.transform_apply(scale=True)
    grid_cut(o, 0.16)
    hood = 0.9
    for v in o.data.vertices:
        x, y, z = v.co
        top = z > bh / 2 - 0.02
        # bonnet slopes down to the nose
        if top and y > L / 2 - hood:
            f = (y - (L / 2 - hood)) / hood
            v.co.z -= k["drop"] * f * f
        # a softer tail
        if top and y < -L / 2 + 0.35:
            f = (-L / 2 + 0.35 - y) / 0.35
            v.co.z -= 0.06 * f * f
        # the sides tuck in a little at the top (tumblehome)
        if z > 0:
            v.co.x *= 1.0 - 0.03 * (z / (bh / 2))
    o.data.update()
    return finish(o, paint, bevel=0.14, segments=4, name="Body")


def cabin(k, paint, glass_mat):
    """Glass greenhouse with a painted roof and pillars."""
    L, W, bh, bz = k["L"], k["W"], k["bh"], k["bz"]
    cl, co, ch = k["cl"], k["co"], k["ch"]
    z0 = bz + bh - 0.04
    cw = W - 0.14
    tw = W - 0.34
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, co, z0 + ch / 2))
    g = bpy.context.object
    g.scale = (cw, cl, ch)
    bpy.ops.object.transform_apply(scale=True)
    grid_cut(g, 0.2)
    yf, yb = cl / 2, -cl / 2
    for v in g.data.vertices:
        h = (v.co.z + ch / 2) / ch  # 0 at the bottom, 1 at the top
        if v.co.y > 0:
            v.co.y -= k["tif"] * h * (v.co.y / yf)
        else:
            v.co.y += k["tib"] * h * (v.co.y / yb)
        v.co.x *= 1.0 - (1.0 - tw / cw) * h
    g.data.update()
    finish(g, glass_mat, bevel=0.06, segments=3, name="Cabin")
    # roof slab
    top_len = cl - k["tif"] - k["tib"]
    top_mid = co + (k["tib"] - k["tif"]) / 2
    roof = box((tw + 0.06, top_len + 0.1, 0.07), (0, top_mid, z0 + ch + 0.02), paint, bevel=0.03, grid=0.2)
    parts = [roof]
    # pillars: A (windshield), B (middle), C (back)
    zt = z0 + ch
    for sx in (-1, 1):
        parts.append(beam((sx * cw / 2, co + yf, z0 + 0.02), (sx * tw / 2, co + yf - k["tif"], zt), 0.07, paint))
        parts.append(beam((sx * cw / 2, co + yb, z0 + 0.02), (sx * tw / 2, co + yb + k["tib"], zt), 0.09, paint))
        bmid = co + (yf - k["tif"] * 0.5 + yb + k["tib"] * 0.5) / 2
        parts.append(beam((sx * (cw / 2 + 0.005), bmid, z0 + 0.02), (sx * (tw / 2 + 0.005), bmid, zt), 0.08, paint))
    join_named(parts, "Roof")
    return z0, zt, cw, tw


def wheel(k, x, y, name):
    r = k["wr"]
    tyre = cyl(r, 0.24, (x, y, r), RUBBER, rot=(0, R90, 0), bevel=0.06, verts=32)
    sx = 1 if x > 0 else -1
    rim = cyl(r * 0.6, 0.02, (x + sx * 0.115, y, r), HUB, rot=(0, R90, 0), verts=24, bevel=0.01)
    cap = cyl(r * 0.18, 0.03, (x + sx * 0.13, y, r), CHROME, rot=(0, R90, 0), verts=12)
    parts = [tyre, rim, cap]
    for i in range(5):
        a = i * 2 * math.pi / 5
        parts.append(box((0.02, 0.05, r * 0.5), (x + sx * 0.122, y + math.cos(a) * r * 0.3, r + math.sin(a) * r * 0.3), CHROME,
                         bevel=0.0, rot=(-a + R90, 0, 0)))
    join_named(parts, name, origin=(x, y, r))


def arch(k, x, y):
    """A dark plastic arch over a wheel."""
    r = k["wr"] + 0.07
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.035, location=(x, y, k["wr"]),
                                     rotation=(0, R90, 0), major_segments=28, minor_segments=8)
    o = bpy.context.object
    bm = bmesh.new()
    bm.from_mesh(o.data)
    doomed = [v for v in bm.verts if v.co.x > 0.02]  # local +x is world -z here: the lower half
    bmesh.ops.delete(bm, geom=doomed, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    return finish(o, TRIM)


def interior(k, kind, z0, cw):
    """What you see through the windows: seats with headrests, the dashboard, the steering
    wheel, a mirror; and the wipers lying at the bottom of the windscreen."""
    co, cl, ch, tif, tib = k["co"], k["cl"], k["ch"], k["tif"], k["tib"]
    yf, yb = co + cl / 2, co - cl / 2
    parts = []

    def seat(x, y, w):
        # (only the backrest shows: the cushion would be inside the body)
        lean = math.radians(14)
        parts.append(box((w, 0.11, 0.55), (x, y, z0 + 0.06), SEAT, bevel=0.045, rot=(lean, 0, 0)))
        if w < 0.7:
            parts.append(box((w * 0.52, 0.08, 0.15), (x, y - 0.07, z0 + 0.42), SEAT, bevel=0.035, rot=(lean, 0, 0)))
        else:
            for hx in (-w * 0.3, w * 0.3):
                parts.append(box((0.24, 0.08, 0.14), (x + hx, y - 0.07, z0 + 0.41), SEAT, bevel=0.035, rot=(lean, 0, 0)))

    front = yf - tif - 0.28
    sx = cw / 4 + 0.03
    seat(-sx, front, 0.48)
    seat(sx, front, 0.48)
    rows = []
    if kind == "car_van":
        rows = [front - 0.8, front - 1.6]
    elif kind != "car_pickup":
        rows = [front - 0.68]
    for y in rows:
        if y - 0.2 > yb + tib * 0.5:
            seat(0.0, y, cw - 0.3)
    # the dashboard under the windscreen, with a hood over the dials
    dy = yf - 0.32
    parts.append(box((cw - 0.1, 0.34, 0.16), (0, dy, z0 + 0.06), TRIM, bevel=0.05))
    parts.append(box((0.42, 0.14, 0.06), (-sx, dy - 0.12, z0 + 0.17), TRIM, bevel=0.025))
    # the steering wheel (on a column out of the dash)
    wy, wz = dy - 0.3, z0 + 0.16
    bpy.ops.mesh.primitive_torus_add(major_radius=0.16, minor_radius=0.022, location=(-sx, wy, wz),
                                     rotation=(math.radians(58), 0, 0), major_segments=24, minor_segments=6)
    parts.append(finish(bpy.context.object, TRIM))
    parts.append(beam((-sx, wy, wz), (-sx, dy - 0.05, z0 - 0.04), 0.045, TRIM))
    parts.append(box((0.26, 0.03, 0.025), (-sx, wy, wz), TRIM, bevel=0.008, rot=(math.radians(58), 0, 0)))
    # the rear-view mirror, hanging from the top of the windscreen
    my = yf - tif * 0.88 - 0.04
    parts.append(box((0.22, 0.03, 0.07), (0, my, z0 + ch * 0.86), TRIM, bevel=0.015))
    parts.append(beam((0, my + 0.01, z0 + ch * 0.86), (0, my + 0.03, z0 + ch - 0.02), 0.015, TRIM))
    # wipers, resting on the glass
    for x0, x1 in ((-cw * 0.42, -0.08), (0.02, cw * 0.34)):
        h0, h1 = 0.06, 0.13
        parts.append(beam((x0, yf - tif * h0 / ch + 0.015, z0 + h0), (x1, yf - tif * h1 / ch + 0.015, z0 + h1), 0.018, TRIM))
    join_named(parts, "Interior")


def car(kind):
    reset()
    k = KINDS[kind]
    L, W, bh, bz, wr = k["L"], k["W"], k["bh"], k["bz"], k["wr"]
    paint = TAXI if kind == "car_taxi" else PAINT
    shaped_body(k, paint)
    z0, zt, cw, tw = cabin(k, paint, GLASS)
    interior(k, kind, z0, cw)
    # wheels and arches
    yf, yr = k["wb"] / 2, -k["wb"] / 2
    for (y, tag) in ((yf, "F"), (yr, "R")):
        for sx in (-1, 1):
            x = sx * (W / 2 - 0.1)
            wheel(k, x, y, "Wheel%s%s" % (tag, "L" if sx < 0 else "R"))
            arch(k, sx * (W / 2 - 0.02), y)
    # bumpers (dark plastic, chrome strip), grille, lights, plate
    zb = bz + 0.12
    bf = box((W - 0.02, 0.18, 0.22), (0, L / 2 + 0.02, zb), TRIM, bevel=0.07, grid=0.14)
    sf = box((W - 0.3, 0.02, 0.04), (0, L / 2 + 0.115, zb + 0.04), CHROME, bevel=0.0, grid=0.14)
    plate = box((0.5, 0.02, 0.13), (0, L / 2 + 0.12, zb - 0.02), PLATE, bevel=0.01, grid=0.1)
    pt = text(k["plate"], (0, L / 2 + 0.133, zb - 0.02), 0.075, INK, rot=(R90, 0, math.pi))
    join_named([bf, sf, plate, pt], "BumperF")
    br = box((W - 0.02, 0.18, 0.22), (0, -L / 2 - 0.02, zb), TRIM, bevel=0.07, grid=0.14)
    sr = box((W - 0.3, 0.02, 0.04), (0, -L / 2 - 0.115, zb + 0.04), CHROME, bevel=0.0, grid=0.14)
    rp = box((0.5, 0.02, 0.13), (0, -L / 2 - 0.12, zb - 0.02), PLATE, bevel=0.01, grid=0.1)
    rpt = text(k["plate"], (0, -L / 2 - 0.133, zb - 0.02), 0.075, INK, rot=(R90, 0, 0))
    join_named([br, sr, rp, rpt], "BumperR")
    nose_z = bz + bh - k["drop"] - 0.12
    grille = box((W * 0.42, 0.04, 0.16), (0, L / 2 + 0.005, nose_z - 0.04), TRIM, bevel=0.03, grid=0.12)
    slats = [grille]
    for i in range(3):
        slats.append(box((W * 0.4, 0.02, 0.018), (0, L / 2 + 0.03, nose_z - 0.09 + i * 0.05), CHROME, bevel=0.0))
    join_named(slats, "Grille")
    for sx in (-1, 1):
        side = "L" if sx < 0 else "R"
        hl = box((0.34, 0.05, 0.13), (sx * (W / 2 - 0.27), L / 2 - 0.005, nose_z), HEAD, bevel=0.04)
        ind = box((0.1, 0.05, 0.06), (sx * (W / 2 - 0.06), L / 2 - 0.03, nose_z - 0.02), AMBER, bevel=0.02)
        join_named([hl, ind], "Headlight" + side)
        tl = box((0.3, 0.05, 0.12), (sx * (W / 2 - 0.22), -L / 2 + 0.01, bz + bh - 0.2), TAIL, bevel=0.035)
        join_named([tl], "TailLight" + side)
        # side mirror: a little arm and a painted head with glass
        my = k["co"] + k["cl"] / 2 - 0.15
        arm = box((0.14, 0.05, 0.04), (sx * (W / 2 + 0.02), my, z0 + 0.12), TRIM, bevel=0.01)
        head = box((0.08, 0.13, 0.11), (sx * (W / 2 + 0.11), my, z0 + 0.17), paint, bevel=0.03)
        mg = box((0.005, 0.1, 0.08), (sx * (W / 2 + 0.11), my - 0.066, z0 + 0.17), mat("MirrorGlass", "#CFE6F2", 0.05, 0.9),
                 bevel=0.0, rot=(0, 0, R90))
        join_named([arm, head, mg], "Mirror" + side)
    # door seams and handles (they stay on the body when it dents: same grid of the body)
    seams = []
    doors = [k["co"] + k["cl"] / 2 - 0.05, k["co"] + 0.05] if kind != "car_van" else [k["co"] + k["cl"] / 2 - 0.05, k["co"] + 0.6]
    if kind in ("car", "car_pickup"):
        doors = doors[:1]
    for sx in (-1, 1):
        x = sx * (W / 2 - 0.005)
        ys = doors + [doors[-1] - (1.0 if kind != "car_van" else 1.3)]
        for y in ys:
            seams.append(box((0.012, 0.012, bh - 0.12), (x, y, bz + bh / 2 + 0.02), TRIM, bevel=0.0))
        for y in ys[:-1]:
            seams.append(box((0.04, 0.16, 0.035), (x + sx * 0.01, y - 0.28, bz + bh - 0.13), CHROME, bevel=0.012))
    # a bright strip along the bottom of the side windows, and the fuel filler flap
    for sx in (-1, 1):
        seams.append(box((0.016, k["cl"] - 0.3, 0.025), (sx * (cw / 2 + 0.004), k["co"] - 0.05, z0 + 0.05), CHROME, bevel=0.0))
    seams.append(cyl(0.075, 0.012, (W / 2 - 0.003, -L / 2 + 0.75, bz + bh - 0.2), TRIM, rot=(0, R90, 0), verts=16))
    join_named(seams, "DoorLines")
    # exhaust
    cyl(0.04, 0.22, (W / 2 - 0.35, -L / 2 - 0.05, bz + 0.02), CHROME, rot=(R90, 0, 0), name="Exhaust", verts=12)
    # kind extras
    if kind == "car":
        cyl(0.008, 0.5, (W / 2 - 0.3, -0.9, zt + 0.25), INK, rot=(0.25, 0, 0), name="Antenna", verts=6)
    if kind == "car_van":
        rails = []
        for sx in (-1, 1):
            rails.append(box((0.04, k["cl"] - 0.9, 0.04), (sx * (tw / 2 - 0.08), k["co"] - 0.25, zt + 0.08), CHROME, bevel=0.01))
        join_named(rails, "RoofRails")
        # sliding door track
        box((0.02, 1.2, 0.02), (W / 2 - 0.004, k["co"] - 0.2, z0 + 0.25), TRIM, bevel=0.0, name="DoorTrack")
    if kind == "car_taxi":
        sign = box((0.62, 0.22, 0.2), (0, k["co"] - 0.1, zt + 0.13), mat("TaxiSign", "#FFF6D8", 0.4, emit="#FFE9A8"), bevel=0.05)
        t1 = text("TAXI", (0, k["co"] - 0.1 + 0.112, zt + 0.13), 0.13, INK, rot=(R90, 0, math.pi))
        t2 = text("TAXI", (0, k["co"] - 0.1 - 0.112, zt + 0.13), 0.13, INK, rot=(R90, 0, 0))
        join_named([sign, t1, t2], "TaxiSign")
        checks = []
        for sx in (-1, 1):
            for i in range(14):
                y = -L / 2 + 0.5 + i * 0.24
                checks.append(box((0.01, 0.12, 0.06), (sx * (W / 2 - 0.004), y, bz + 0.26 + (0.06 if i % 2 else 0.0)), CHECK, bevel=0.0))
        join_named(checks, "Checkers")
    if kind == "car_pickup":
        # the open bed behind the cab
        by0 = k["co"] - k["cl"] / 2 - 0.05
        blen = by0 - (-L / 2 + 0.05)
        bmid = (by0 + (-L / 2 + 0.05)) / 2
        # a dark liner over the body's top, inside the bed walls
        box((W - 0.2, blen - 0.1, 0.02), (0, bmid, bz + bh + 0.005), BED, bevel=0.0, name="BedLiner")
        walls = []
        for sx in (-1, 1):
            walls.append(box((0.06, blen, 0.38), (sx * (W / 2 - 0.03), bmid, bz + bh + 0.17), paint, bevel=0.02, grid=0.2))
        walls.append(box((W, 0.06, 0.38), (0, -L / 2 + 0.06, bz + bh + 0.17), paint, bevel=0.02, grid=0.2))
        join_named(walls, "BedWalls")
        # stuff in the back: a mattress and a lamp somebody is moving themselves (badly)
        box((1.2, 1.0, 0.18), (0, bmid, bz + bh + 0.1), mat("Mattress", "#E9E3F5", 0.9), bevel=0.06, rot=(0, 0.18, 0.1), name="Junk")
    export(kind + ".glb")


if __name__ == "__main__":
    for kind in KINDS:
        car(kind)
