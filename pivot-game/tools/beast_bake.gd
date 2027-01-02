## Makes the meshes the game loads out of what make_beasts.py wrote:
##   cd pivot-game/godot; [ONLY=cow,hen] godot --headless --script ../tools/beast_bake.gd
extends SceneTree


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/folk_raw/beasts")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/beasts"))
	var only := OS.get_environment("ONLY").split(",", false)
	for f in DirAccess.get_files_at(raw):
		var n := f.get_basename()
		if f.get_extension() != "beast" or (not only.is_empty() and not only.has(n)):
			continue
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
		a[Mesh.ARRAY_INDEX] = fa.get_buffer(nt * 12).to_int32_array()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, n, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		im.generate_lods(25.0, 60.0, [])
		var lods := []
		for l in im.get_surface_lod_count(0):
			lods.append("%d@%.3f" % [im.get_surface_lod_indices(0, l).size() / 3, im.get_surface_lod_size(0, l)])
		var mesh := im.get_mesh()
		mesh.resource_name = n
		var pv := PackedVector3Array()
		for q in head["pivots"]:
			pv.append(Vector3(q[0], q[1], q[2]))
		var kn := PackedVector3Array()
		for q in head["knees"]:
			kn.append(Vector3(q[0], q[1], q[2]))
		mesh.set_meta("pivots", pv)
		mesh.set_meta("knees", kn)
		mesh.set_meta("beast", head["meta"])
		var err := ResourceSaver.save(mesh, "res://assets/beasts/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
		print("BAKED %-9s %d corners %d triangles, lods %s, %d kB, err %d" % [n, nv, nt, lods, FileAccess.get_file_as_bytes("res://assets/beasts/%s.res" % n).size() / 1024, err])
	quit()
