## Turns what make_leaves.py and make_plants.py left in tools/plant_raw into assets/isles/plants.res.
##   godot --headless --script ../tools/plant_bake.gd
extends SceneTree

const Book = preload("res://scripts/plant_book.gd")


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/plant_raw")
	var b := Book.new()
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raw.path_join("plants.json")))
	var bin := FileAccess.get_file_as_bytes(raw.path_join("plants.bin"))
	for k in info:
		var its: Dictionary = info[k]
		var two: Array = []
		for l in its["lods"]:
			var v := bin.slice(int(l[0]), int(l[0]) + int(l[1]) * 48).to_float32_array()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			var p := PackedVector3Array()
			var n := PackedVector3Array()
			var uv := PackedVector2Array()
			var c := PackedColorArray()
			for i in int(l[1]):
				var q := i * 12
				p.append(Vector3(v[q], v[q + 1], v[q + 2]))
				n.append(Vector3(v[q + 3], v[q + 4], v[q + 5]))
				uv.append(Vector2(v[q + 6], v[q + 7]))
				c.append(Color(v[q + 8], v[q + 9], v[q + 10], v[q + 11]))
			arr[Mesh.ARRAY_VERTEX] = p
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_INDEX] = bin.slice(int(l[2]), int(l[2]) + int(l[3]) * 4).to_int32_array()
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.resource_name = k
			two.append(m)
		its.erase("lods")
		b.meshes[StringName(k)] = two
		b.info[StringName(k)] = its
	var t := Time.get_ticks_msec()
	var jobs := [["leaves.raw", 4096, Image.COMPRESS_SOURCE_SRGB], ["far.raw", 2048, Image.COMPRESS_SOURCE_SRGB], ["farway.raw", 2048, Image.COMPRESS_SOURCE_GENERIC]]
	var done: Array = [null, null, null]
	for i in 3:
		var im := Image.create_from_data(jobs[i][1], jobs[i][1], true, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(raw.path_join(jobs[i][0])))
		var err := im.compress(Image.COMPRESS_BPTC, jobs[i][2])
		done[i] = im
		print("SQUEEZED ", jobs[i][0], " ", error_string(err), " ", im.get_format(), " ", Time.get_ticks_msec() - t, " ms")
	b.sheet = done[0]
	b.far = done[1]
	b.far_way = done[2]
	var path := "res://assets/isles/plants.res"
	print("BAKED plants: %d kinds, %s, %.1f MB" % [b.meshes.size(), error_string(ResourceSaver.save(b, path, ResourceSaver.FLAG_COMPRESS)), FileAccess.open(path, FileAccess.READ).get_length() / 1048576.0])
	quit()
