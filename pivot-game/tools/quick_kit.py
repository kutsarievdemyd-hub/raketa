"""Boxes, drums, balls and joining without Blender's operators (each of which updates the whole scene:
with a few hundred things in it that's most of the time a model takes). Same looks as make_models.py's:
a bevelled thing's flat sides stay flat to the light, only its edges are round.
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector


def _new(bm, material, name, weighted):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    nrm = None
    if weighted:
        nrm = []
        for v in bm.verts:
            n = Vector()
            for f in v.link_faces:
                n += f.normal * f.calc_area()
            nrm.append(tuple(n.normalized()) if n.length > 1e-12 else (0.0, 0.0, 1.0))
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material)
    if nrm:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.use_auto_smooth = True
        me.normals_split_custom_set_from_vertices(nrm)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def box(size, loc, material, bevel=0.02, name=None, rot=(0, 0, 0), subdiv=0, segments=3, grid=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    b = min(bevel, min(size) * 0.49)
    if b > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, offset_type="OFFSET", segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts[:])
    return _new(bm, material, name or "Box", b > 0.0)


def _round(prof, n, material, name, loc, rot, scale=(1, 1, 1), smooth=40.0):
    """Turned round z: [(radius, z)] from the bottom up."""
    verts, faces = [], []
    rows = []
    for r, z in prof:
        if r < 1e-6:
            rows.append([len(verts)])
            verts.append((0.0, 0.0, z))
        else:
            rows.append(list(range(len(verts), len(verts) + n)))
            verts += [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z) for i in range(n)]
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            k = (i + 1) % n
            q = [a[i % len(a)], a[k % len(a)], b[k % len(b)], b[i % len(b)]]
            q = [v for j, v in enumerate(q) if v != q[j - 1]]
            if len(q) > 2:
                faces.append(tuple(q))
    if len(rows[0]) > 1:
        faces.append(tuple(reversed(rows[0])))
    if len(rows[-1]) > 1:
        faces.append(tuple(rows[-1]))
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1.0))
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(m @ Vector(v)) for v in verts], [], faces)
    me.materials.append(material)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(smooth)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def cyl(radius, depth, loc, material, rot=(0, 0, 0), name=None, verts=32, bevel=0.0, r2=None):
    r2 = radius if r2 is None else r2
    h = depth / 2
    b = min(bevel, h * 0.9, radius * 0.9) if bevel > 0.0 else 0.0
    prof = [(radius - b, -h), (radius, -h + b), (r2, h - b), (r2 - b, h)] if b > 0.0 else [(radius, -h), (r2, h)]
    return _round([(max(r, 0.0), z) for r, z in prof], verts, material, name or "Drum", loc, rot)


def sphere(radius, loc, material, scale=(1, 1, 1), name=None, segs=32, rings=16, rot=(0, 0, 0)):
    prof = [(radius * math.sin(math.pi * i / rings), -radius * math.cos(math.pi * i / rings)) for i in range(rings + 1)]
    prof[0], prof[-1] = (0.0, -radius), (0.0, radius)
    return _round(prof, segs, material, name or "Ball", loc, rot, scale, 80.0)


def plain_mesh(o):
    """Its mesh with whatever modifiers it has applied (and whether that's a copy)."""
    if not o.modifiers:
        return o.data, False
    dg = bpy.context.evaluated_depsgraph_get()
    return bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg), True


def bake(o):
    if o.type != "MESH":
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
        n = bpy.data.objects.new(o.name, me)
        bpy.context.collection.objects.link(n)
        n.matrix_world = o.matrix_world
        bpy.data.objects.remove(o, do_unlink=True)
        return n
    if o.modifiers:
        me, _ = plain_mesh(o)
        o.modifiers.clear()
        o.data = me
    return o


def join(objs, name, origin=None):
    """All of them in one, lit exactly as they were."""
    objs = [o for o in objs if o is not None]
    if any(o.modifiers for o in objs) or any(o.type != "MESH" for o in objs):
        bpy.context.view_layer.update()
    V, L, S, M, N = [], [], [], [], []
    mats = []
    base = 0
    for o in objs:
        me, own = plain_mesh(o)
        nv, nl, np_ = len(me.vertices), len(me.loops), len(me.polygons)
        if np_ == 0:
            continue
        me.calc_normals_split()
        v = np.empty(nv * 3, np.float32)
        me.vertices.foreach_get("co", v)
        ix = np.empty(nl, np.int32)
        me.loops.foreach_get("vertex_index", ix)
        nn = np.empty(nl * 3, np.float32)
        me.loops.foreach_get("normal", nn)
        tot = np.empty(np_, np.int32)
        me.polygons.foreach_get("loop_total", tot)
        mi = np.empty(np_, np.int32)
        me.polygons.foreach_get("material_index", mi)
        m = np.array(o.matrix_basis if o.parent is None else o.matrix_world, np.float64)
        v = v.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]
        inv = np.linalg.inv(m[:3, :3])
        nn = nn.reshape(-1, 3) @ inv
        nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]
        if np.linalg.det(m[:3, :3]) < 0:
            print("CAR %s is mirrored" % o.name)
        remap = []
        for q in (me.materials[:] or [None]):
            if q not in mats:
                mats.append(q)
            remap.append(mats.index(q))
        V.append(v)
        L.append(ix + base)
        S.append(tot)
        M.append(np.array(remap)[np.clip(mi, 0, len(remap) - 1)])
        N.append(nn)
        base += nv
        if own:
            bpy.data.meshes.remove(me)
    v, l, s, m, n = np.concatenate(V), np.concatenate(L), np.concatenate(S), np.concatenate(M), np.concatenate(N)
    at = Vector(origin) if origin is not None else Vector(objs[0].location)
    v = v - np.array(at)
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me.loops.add(len(l))
    me.loops.foreach_set("vertex_index", l)
    me.polygons.add(len(s))
    me.polygons.foreach_set("loop_start", np.concatenate(([0], np.cumsum(s)[:-1])).astype(np.int32))
    me.polygons.foreach_set("loop_total", s)
    for q in mats:
        me.materials.append(q)
    me.polygons.foreach_set("material_index", m.astype(np.int32))
    me.polygons.foreach_set("use_smooth", np.ones(len(s), bool))
    me.update(calc_edges=True)
    nl = len(me.loops)
    if not me.validate():
        me.use_auto_smooth = True
        me.normals_split_custom_set(n)
    else:
        # (faces that aren't any were thrown out, so the corners don't match any more: by angle, then)
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(38)
        print("CAR %s: %d corners thrown out" % (name, nl - len(me.loops)))
    names = [o for o in objs]
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = at
    o.matrix_basis = Matrix.Translation(at)
    for q in names:
        d = q.data
        bpy.data.objects.remove(q, do_unlink=True)
        if d is not None and d.users == 0 and isinstance(d, bpy.types.Mesh):
            bpy.data.meshes.remove(d)
    o.name = name
    return o
