## Makes the meshes the game loads out of what make_folk.py wrote:
##   cd pivot-game/godot; [ONLY=ped_business,karen] godot --headless --script ../tools/folk_bake.gd
extends SceneTree

var Shade = load(ProjectSettings.globalize_path("res://").path_join("../tools/shade.gd"))


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/folk_raw")
	var only := OS.get_environment("ONLY").split(",", false)
	for f in DirAccess.get_files_at(raw):
		var n := f.get_basename()
		if f.get_extension() != "folk" or (not only.is_empty() and not only.has(n)):
			continue
		var t := Time.get_ticks_msec()
		var fa := FileAccess.open(raw.path_join(f), FileAccess.READ)
		var head: Dictionary = JSON.parse_string(fa.get_buffer(fa.get_32()).get_string_from_utf8())
		var nv := int(head["verts"])
		var nt := int(head["tris"])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = fa.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = fa.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = fa.get_buffer(nv * 16).to_color_array()
		a[Mesh.ARRAY_TEX_UV] = fa.get_buffer(nv * 8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = fa.get_buffer(nv * 8).to_vector2_array()
		var p := fa.get_buffer(nv * 16).to_float32_array()
		var pb := PackedByteArray()
		pb.resize(nv * 4)
		for i in nv * 4:
			pb[i] = clampi(roundi(p[i] * 255.0), 0, 255)
		a[Mesh.ARRAY_CUSTOM0] = pb
		a[Mesh.ARRAY_BONES] = fa.get_buffer(nv * 16).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = fa.get_buffer(nv * 16).to_float32_array()
		a[Mesh.ARRAY_INDEX] = fa.get_buffer(nt * 12).to_int32_array()
		var im := _mesh(a, n)
		var lods := []
		var far := -1
		for l in im.get_surface_lod_count(0):
			var k := im.get_surface_lod_indices(0, l).size() / 3
			lods.append("%d@%.3f" % [k, im.get_surface_lod_size(0, l)])
			if far < 0 and k < nt * 0.17:
				far = l
		var mesh := im.get_mesh()
		mesh.resource_name = n
		# for whoever is further away: a mesh with a fraction of the corners to move about
		var fm := _mesh(_only(a, im.get_surface_lod_indices(0, far)), n + "_far").get_mesh()
		fm.resource_name = n + "_far"
		mesh.set_meta("far", fm)
		var w: Array = Shade.weld(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX])
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for i in w[2]:
			for j in 4:
				bones.append(a[Mesh.ARRAY_BONES][i * 4 + j])
				weights.append(a[Mesh.ARRAY_WEIGHTS][i * 4 + j])
		var near: PackedInt32Array = Shade.thin(w[0], w[1], 0.009)
		var away: PackedInt32Array = Shade.thin(w[0], w[1], 0.03)
		var shade: ArrayMesh = Shade.build(w[0], near, {0.024: away}, {Mesh.ARRAY_BONES: bones, Mesh.ARRAY_WEIGHTS: weights})
		shade.resource_name = n + "_shade"
		mesh.set_meta("shade", shade)
		mesh.set_meta("bones", head["bones"])
		mesh.set_meta("folk", head["meta"])
		# (the box grows with the arms: somebody lying down or waving is still in it)
		var b := mesh.get_aabb()
		mesh.custom_aabb = AABB(b.get_center() - Vector3(1.1, 1.1, 1.1), Vector3(2.2, 2.2, 2.2))
		fm.custom_aabb = mesh.custom_aabb
		shade.custom_aabb = mesh.custom_aabb
		var err := ResourceSaver.save(mesh, "res://assets/folk/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
		print("BAKED %-14s %d verts %d tris, far %d verts, shadow %d / %d tris, lods %s, %d kB, %d ms, err %d" % [n, nv, nt, fm.surface_get_array_len(0), near.size() / 3, away.size() / 3, ", ".join(lods),
			FileAccess.get_file_as_bytes("res://assets/folk/%s.res" % n).size() / 1024, Time.get_ticks_msec() - t, err])
	quit()


func _mesh(a: Array, n: String) -> ImporterMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, n, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	im.generate_lods(25.0, 60.0, [])
	return im


## The arrays with nothing in them but the corners `idx` uses.
func _only(a: Array, idx: PackedInt32Array) -> Array:
	var at := {}
	var keep := PackedInt32Array()
	var out := PackedInt32Array()
	out.resize(idx.size())
	for i in idx.size():
		var k := idx[i]
		if not at.has(k):
			at[k] = keep.size()
			keep.append(k)
		out[i] = at[k]
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	for t in Mesh.ARRAY_MAX:
		if a[t] == null or t == Mesh.ARRAY_INDEX:
			continue
		var per: int = a[t].size() / a[Mesh.ARRAY_VERTEX].size()
		var src = a[t]
		var dst = src.duplicate()
		dst.resize(keep.size() * per)
		for i in keep.size():
			for j in per:
				dst[i * per + j] = src[keep[i] * per + j]
		r[t] = dst
	r[Mesh.ARRAY_INDEX] = out
	return r
