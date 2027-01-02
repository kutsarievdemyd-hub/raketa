## Turns what make_leaves.py and make_plants.py left in tools/plant_raw into assets/isles/plants.res.
##   godot --headless --script ../tools/plant_bake.gd
## With SHADES=1 only what they throw their shadows with is made anew (make_shades.py).
extends SceneTree

const Book = preload("res://scripts/plant_book.gd")


func _shades(b: Book, raw: String) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raw.path_join("shades.json")))
	var bin := FileAccess.get_file_as_bytes(raw.path_join("shades.bin"))
	b.shades = {}
	for k in info:
		var at := int(info[k][0])
		var n := int(info[k][1])
		var v := bin.slice(at, at + n * 12).to_float32_array()
		var c := bin.slice(at + n * 12, at + n * 28).to_float32_array()
		var p := PackedVector3Array()
		var col := PackedColorArray()
		for i in n:
			p.append(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
			col.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_INDEX] = bin.slice(at + n * 28, at + n * 28 + int(info[k][2]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.resource_name = k
		b.shades[StringName(k)] = m


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/plant_raw")
	if OS.get_environment("SHADES") != "":
		var was: Book = load("res://assets/isles/plants.res")
		_shades(was, raw)
		print("BAKED %d shades, %s" % [was.shades.size(), error_string(ResourceSaver.save(was, "res://assets/isles/plants.res", ResourceSaver.FLAG_COMPRESS))])
		quit()
		return
	var b := Book.new()
	_shades(b, raw)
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
