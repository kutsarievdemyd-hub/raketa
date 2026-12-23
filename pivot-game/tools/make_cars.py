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
GLASS.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.34
CHROME = mat("Chrome", "#E7EBEF", 0.15, 1.0)
TRIM = mat("CarTrim", "#2A2D33", 0.55)
HUB = mat("Hubcap", "#C9CED6", 0.3, 0.8)
HEAD = mat("Headlight", "#FFF7D6", 0.1, emit="#FFF2C0")
TAIL = mat("TailLight", "#E63946", 0.2, emit="#B01020")
for lamp, power in ((HEAD, 0.55), (TAIL, 0.5)):
    lamp.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = power
AMBER = mat("CarAmber", "#FFB020", 0.3)
PLATE = mat("Plate", "#FFFDF4", 0.5)
SEAT = mat("CarSeat", "#7D6B5D", 0.9)
CHECK = mat("Checker", "#15161A", 0.5)
BED = mat("BedLiner", "#33363C", 0.85)

# kind: length, width, body height, body bottom, cabin (length, offset, height, top inset front/back),
# wheel radius, wheelbase, hood drop, plate text
KINDS = {
    "car": dict(flap=-0.56, L=3.7, W=1.72, bh=0.6, bz=0.3, cl=2.05, co=-0.3, ch=0.62, tif=0.62, tib=0.28, wr=0.31, wb=2.35, drop=0.12, plate="OOPS 1"),
    "car_sedan": dict(flap=-1.87, L=4.35, W=1.78, bh=0.56, bz=0.3, cl=2.2, co=-0.15, ch=0.56, tif=0.62, tib=0.55, wr=0.32, wb=2.7, drop=0.1, plate="NOT ME"),
    "car_van": dict(flap=-1.98, L=4.5, W=1.86, bh=0.75, bz=0.3, cl=3.3, co=-0.45, ch=0.82, tif=0.7, tib=0.06, wr=0.34, wb=2.9, drop=0.16, plate="MOM BUS"),
    "car_taxi": dict(flap=-1.87, L=4.35, W=1.78, bh=0.56, bz=0.3, cl=2.2, co=-0.15, ch=0.56, tif=0.62, tib=0.55, wr=0.32, wb=2.7, drop=0.1, plate="TAXI 7"),
    "car_pickup": dict(flap=-0.74, L=4.8, W=1.86, bh=0.68, bz=0.34, cl=1.55, co=0.55, ch=0.66, tif=0.5, tib=0.08, wr=0.36, wb=3.0, drop=0.12, plate="HAUL IT"),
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


TUCK = 0.04   # how much narrower the body is at the top of the doors than at the sills


def side_x(k, z):
    """Where the body's side is at height z (half the width there)."""
    return k["W"] / 2 * (1.0 - TUCK * min(1.0, max(0.0, (z - k["bz"]) / k["bh"])))


def cut(o, axis, step):
    """Cuts the mesh across one axis into slices of about `step` metres."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    lo = min(v.co[axis] for v in bm.verts)
    hi = max(v.co[axis] for v in bm.verts)
    n = int((hi - lo) / step)
    for i in range(1, n + 1):
        co, no = [0.0] * 3, [0.0] * 3
        co[axis] = lo + (hi - lo) * i / (n + 1)
        no[axis] = 1.0
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()


def shaped_body(k, paint):
    """The lower body: a rounded slab with a sloping bonnet and a softer tail."""
    L, W, bh, bz = k["L"], k["W"], k["bh"], k["bz"]
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, bz + bh / 2))
    o = bpy.context.object
    o.scale = (W, L, bh)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    cut(o, 0, 0.16)
    cut(o, 1, 0.16)
    cut(o, 2, 0.24)
    hood = 0.9
    for v in o.data.vertices:
        x, y, z = v.co
        # the whole panel follows the slope, not just its top edge: the bonnet runs down to the
        # nose, the tail is a bit lower than the doors
        drop = 0.0
        if y > L / 2 - hood:
            drop = k["drop"] * ((y - (L / 2 - hood)) / hood) ** 2
        elif y < -L / 2 + 0.35:
            drop = 0.06 * ((-L / 2 + 0.35 - y) / 0.35) ** 2
        f = (z - bz) / bh  # 0 at the sills, 1 at the top
        v.co.z = bz + f * (bh - drop)
        # the sides lean in a little towards the windows (tumblehome)
        v.co.x = x * (1.0 - TUCK * f)
    o.data.update()
    return finish(o, paint, bevel=0.14, segments=4, name="Body")


def cabin(k, paint, glass_mat):
    """Glass greenhouse with a painted roof and pillars."""
    L, W, bh, bz = k["L"], k["W"], k["bh"], k["bz"]
    cl, co, ch = k["cl"], k["co"], k["ch"]
    z0 = bz + bh - 0.04
    cw = W - 0.14
    tw = W - 0.34
    # the panes run from pillar to pillar, from inside the body (`low` under its shoulder)
    # up into the roof: no gap anywhere round the glass
    low = 0.06
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, co, z0 + (ch - low) / 2))
    g = bpy.context.object
    g.scale = (cw, cl, ch + low)
    # (only the scale: the shaping below works round the middle of the cabin. It used to apply
    # the position too, which left the glass short of the pillars all round)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    grid_cut(g, 0.2)
    yf, yb = cl / 2, -cl / 2
    for v in g.data.vertices:
        h = (v.co.z + (ch + low) / 2 - low) / ch  # 0 at the bottom of the windows, 1 at the roof
        if v.co.y > 0:
            v.co.y -= k["tif"] * h * (v.co.y / yf)
        else:
            v.co.y += k["tib"] * h * (v.co.y / yb)
        v.co.x *= 1.0 - (1.0 - tw / cw) * h
    # four panes, no lid and no floor
    bm = bmesh.new()
    bm.from_mesh(g.data)
    ztop, zbot = max(v.co.z for v in bm.verts), min(v.co.z for v in bm.verts)
    flat = [f for f in bm.faces if all(v.co.z > ztop - 1e-4 for v in f.verts) or all(v.co.z < zbot + 1e-4 for v in f.verts)]
    bmesh.ops.delete(bm, geom=flat, context="FACES")
    bm.to_mesh(g.data)
    bm.free()
    g.data.update()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    finish(g, glass_mat, bevel=0.05, segments=3, name="Cabin")
    # roof slab
    top_len = cl - k["tif"] - k["tib"]
    top_mid = co + (k["tib"] - k["tif"]) / 2
    roof = box((tw + 0.1, top_len + 0.14, 0.07), (0, top_mid, z0 + ch + 0.02), paint, bevel=0.03, grid=0.2)
    parts = [roof]
    # pillars: A (windshield), B (middle), C (back), each with its foot down inside the body
    zt = z0 + ch

    def pillar(x0, y0, x1, y1, t):
        p0, p1 = Vector((x0, y0, z0)), Vector((x1, y1, zt))
        parts.append(beam(p0 + (p0 - p1) * (0.07 / ch), p1, t, paint))

    for sx in (-1, 1):
        pillar(sx * cw / 2, co + yf, sx * tw / 2, co + yf - k["tif"], 0.07)
        pillar(sx * cw / 2, co + yb, sx * tw / 2, co + yb + k["tib"], 0.09)
        bmid = co + (yf - k["tif"] * 0.5 + yb + k["tib"] * 0.5) / 2
        pillar(sx * (cw / 2 + 0.005), bmid, sx * (tw / 2 + 0.005), bmid, 0.08)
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


def arch(k, sx, y):
    """A dark plastic arch over a wheel, and the dark of the wheel well inside it."""
    r = k["wr"] + 0.07
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.035, location=(sx * (k["W"] / 2 - 0.02), y, k["wr"]),
                                     rotation=(0, R90, 0), major_segments=28, minor_segments=8)
    ring = bpy.context.object
    bm = bmesh.new()
    bm.from_mesh(ring.data)
    doomed = [v for v in bm.verts if v.co.x > 0.02]  # local +x is world -z here: the lower half
    bmesh.ops.delete(bm, geom=doomed, context="VERTS")
    bm.to_mesh(ring.data)
    bm.free()
    finish(ring, TRIM)
    # the well: a half disc lying on the side of the body, just proud of the paint
    n = 16
    pts = [(y, k["bz"])] + [(y + math.cos(math.pi * i / n) * r, max(k["bz"], k["wr"] + math.sin(math.pi * i / n) * r)) for i in range(n + 1)]
    me = bpy.data.meshes.new("Well")
    verts = [(sx * (side_x(k, z) + 0.004), yy, z) for yy, z in pts]
    faces = [(0, i, i + 1) if sx > 0 else (0, i + 1, i) for i in range(1, n + 1)]
    me.from_pydata(verts, [], faces)
    me.update()
    well = bpy.data.objects.new("Well", me)
    bpy.context.collection.objects.link(well)
    finish(well, TRIM, smooth=False)
    return [ring, well]


def interior(k, kind, z0, cw):
    """What you see through the windows: seats with headrests, the dashboard, the steering
    wheel, a mirror; and the wipers lying at the bottom of the windscreen."""
    co, cl, ch, tif, tib = k["co"], k["cl"], k["ch"], k["tif"], k["tib"]
    yf, yb = co + cl / 2, co - cl / 2
    # a dark floor: the body is a solid slab, and its paint would show through the windows
    parts = [box((cw - 0.05, cl - 0.05, 0.03), (0, co, z0 + 0.045), TRIM, bevel=0.0)]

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
    # (a part of its own, its origin at the hub, so it turns when you drive)
    tilt = math.radians(58)
    rim = finish(bpy.context.object, TRIM)
    join_named([rim, box((0.3, 0.03, 0.02), (-sx, wy, wz), TRIM, bevel=0.006, rot=(tilt, 0, 0)),
                cyl(0.045, 0.03, (-sx, wy, wz), SEAT, rot=(tilt, 0, 0), verts=20, bevel=0.008)], "SteeringWheel")
    parts.append(beam((-sx, wy + 0.012, wz - 0.012), (-sx, dy - 0.05, z0 - 0.04), 0.045, TRIM))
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
    arches = []
    for (y, tag) in ((yf, "F"), (yr, "R")):
        for sx in (-1, 1):
            x = sx * (W / 2 - 0.1)
            wheel(k, x, y, "Wheel%s%s" % (tag, "L" if sx < 0 else "R"))
            arches += arch(k, sx, y)
    # between the arches: a dark sill along the bottom and a rub strip along the doors
    ya, yb = yf - wr - 0.09, yr + wr + 0.09
    for sx in (-1, 1):
        arches.append(box((0.05, ya - yb, 0.09), (sx * (side_x(k, bz + 0.03) - 0.012), (ya + yb) / 2, bz + 0.035), TRIM, bevel=0.015))
        if kind == "car_taxi":
            continue  # (it has its checkers there)
        zs = bz + bh * 0.46
        arches.append(box((0.025, ya - yb - 0.06, 0.035), (sx * (side_x(k, zs) + 0.002), (ya + yb) / 2, zs), TRIM, bevel=0.008))
    join_named(arches, "Arches")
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
        arm = box((0.2, 0.05, 0.04), (sx * (W / 2 - 0.01), my, z0 + 0.12), TRIM, bevel=0.01)
        head = box((0.08, 0.13, 0.11), (sx * (W / 2 + 0.11), my, z0 + 0.17), paint, bevel=0.03)
        mg = box((0.005, 0.1, 0.08), (sx * (W / 2 + 0.11), my - 0.066, z0 + 0.17), mat("MirrorGlass", "#CFE6F2", 0.05, 0.9),
                 bevel=0.0, rot=(0, 0, R90))
        join_named([arm, head, mg], "Mirror" + side)
    # door seams and handles, lying on the side of the body (which leans in towards the windows)
    seams = []
    doors = [k["co"] + k["cl"] / 2 - 0.05, k["co"] + 0.05] if kind != "car_van" else [k["co"] + k["cl"] / 2 - 0.05, k["co"] + 0.6]
    if kind in ("car", "car_pickup"):
        doors = doors[:1]
    zlo, zhi, zhan = bz + 0.07, bz + bh - 0.1, bz + bh - 0.15
    for sx in (-1, 1):
        ys = doors + [doors[-1] - (1.0 if kind != "car_van" else 1.3)]
        for y in ys:
            seams.append(beam((sx * (side_x(k, zlo) - 0.003), y, zlo), (sx * (side_x(k, zhi) - 0.003), y, zhi), 0.012, TRIM))
        for y in ys[:-1]:
            seams.append(box((0.04, 0.16, 0.035), (sx * (side_x(k, zhan) + 0.008), y - 0.28, zhan), CHROME, bevel=0.012))
    # a bright strip along the bottom of the side windows, and the fuel filler flap
    for sx in (-1, 1):
        seams.append(box((0.016, k["cl"] - 0.3, 0.025), (sx * (cw / 2 + 0.004), k["co"] - 0.05, z0 + 0.05), CHROME, bevel=0.0))
    # (the flap is in the car's colour with a dark line round it, on the wing behind the doors)
    fy, fz = k["flap"], bz + bh - 0.18
    seams.append(box((0.008, 0.15, 0.13), (side_x(k, fz) + 0.001, fy, fz), TRIM, bevel=0.0))
    seams.append(box((0.012, 0.136, 0.116), (side_x(k, fz) + 0.001, fy, fz), paint, bevel=0.0))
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
        for sx in (-1, 1):
            ztrack = bz + bh - 0.17
            box((0.014, 0.85, 0.025), (sx * (side_x(k, ztrack) + 0.002), k["co"] - 0.95, ztrack), TRIM, bevel=0.0, name="DoorTrack")
    if kind == "car_taxi":
        sign = box((0.62, 0.22, 0.2), (0, k["co"] - 0.1, zt + 0.13), mat("TaxiSign", "#FFF6D8", 0.4, emit="#FFE9A8"), bevel=0.05)
        t1 = text("TAXI", (0, k["co"] - 0.1 + 0.112, zt + 0.13), 0.13, INK, rot=(R90, 0, math.pi))
        t2 = text("TAXI", (0, k["co"] - 0.1 - 0.112, zt + 0.13), 0.13, INK, rot=(R90, 0, 0))
        join_named([sign, t1, t2], "TaxiSign")
        checks = []
        for sx in (-1, 1):
            for i in range(14):
                y = -L / 2 + 0.5 + i * 0.24
                checks.append(box((0.012, 0.12, 0.06), (sx * (W / 2 - 0.001), y, bz + 0.2 + (0.06 if i % 2 else 0.0)), CHECK, bevel=0.0))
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
