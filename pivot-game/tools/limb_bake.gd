## What can come off one of the crew (scripts/parts.gd): the head, the arms and the legs out of their baked meshes, each
## of them a mesh of its own, standing as it stands on them, its joint at the origin.
##   cd pivot-game/godot; godot --headless --script ../tools/limb_bake.gd      (after folk_bake.gd)
extends SceneTree

const KINDS := ["mover", "mover2", "mover3", "mover4"]
## name: [the bone it hangs by, the bones it's made of]
const PARTS := {"head": [2, [2, 3, 4, 5]], "arm_l": [6, [6, 7, 8]], "arm_r": [9, [9, 10, 11]], "leg_l": [12, [12, 13, 14]], "leg_r": [15, [15, 16, 17]]}


func _init() -> void:
	for kind in KINDS:
		var mesh: ArrayMesh = load("res://assets/folk/%s.res" % kind)
		var a := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var per := bones.size() / verts.size()
		for part: String in PARTS:
			var of: Array = PARTS[part][1]
			var at: Array = mesh.get_meta("bones")[PARTS[part][0]][2]
			var joint := Vector3(at[0], at[1], at[2])
			var much := PackedFloat32Array()
			much.resize(verts.size())
			for i in verts.size():
				for k in per:
					if of.has(bones[i * per + k]):
						much[i] += weights[i * per + k]
			var keep := {}
			var out := PackedInt32Array()
			var order := PackedInt32Array()
			for t in idx.size() / 3:
				var q := [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]]
				if much[q[0]] < 0.5 or much[q[1]] < 0.5 or much[q[2]] < 0.5:
					continue
				for v in q:
					if not keep.has(v):
						keep[v] = order.size()
						order.append(v)
					out.append(keep[v])
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			for s in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]:
				if a[s] == null:
					continue
				var n: int = a[s].size() / verts.size()
				var dst = a[s].duplicate()
				dst.resize(order.size() * n)
				for i in order.size():
					for j in n:
						dst[i * n + j] = a[s][order[i] * n + j]
				b[s] = dst
			for i in order.size():
				b[Mesh.ARRAY_VERTEX][i] -= joint
			b[Mesh.ARRAY_INDEX] = out
			var im := ImporterMesh.new()
			var n := "limb_%s_%s" % [kind, part]
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, null, n, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			im.generate_lods(25.0, 60.0, [])
			var done := im.get_mesh()
			done.resource_name = n
			var err := ResourceSaver.save(done, "res://assets/limbs/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
			print("BAKED %s: %d corners, %d triangles, box %s, %d kB, err %d" % [n, order.size(), out.size() / 3, done.get_aabb(), FileAccess.get_file_as_bytes("res://assets/limbs/%s.res" % n).size() / 1024, err])
	quit()
