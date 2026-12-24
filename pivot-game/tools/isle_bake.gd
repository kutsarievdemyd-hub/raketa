## Turns what make_isles.py shaped (tools/isle_raw) into what the game loads (assets/isles/<name>.res):
##   cd pivot-game/godot; [ONLY=snow,cove] godot --headless --script ../tools/isle_bake.gd
extends SceneTree

const Book = preload("res://scripts/isle_book.gd")
const CELLS := 64            # a chunk of ground is so many squares across
const ROAD_BIT := 32         # a piece of road is so many of its line's points long


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/isle_raw")
	var only := OS.get_environment("ONLY").split(",", false)
	DirAccess.make_dir_recursive_absolute("res://assets/isles")
	if only.is_empty() or only.has("coast"):
		_coast(raw)
	for f in DirAccess.get_files_at(raw):
		if f.get_extension() == "json" and (only.is_empty() or only.has(f.get_basename())):
			_bake(raw.path_join(f.get_basename()))
	quit()


## The sea's chart: metres to the waterline, is it a beach, metres of water, is it a lake (sea.gd).
func _coast(raw: String) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raw.path_join("coast.txt")))
	var im := Image.create_from_data(int(info["size"][0]), int(info["size"][1]), false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(raw.path_join("coast.bin")))
	var x: Array = info["box"]
	im.set_meta("box", Rect2(x[0], x[1], x[2], x[3]))
	print("BAKED coast ", im.get_size(), " ", error_string(ResourceSaver.save(im, "res://assets/textures/coast.res", ResourceSaver.FLAG_COMPRESS)))


func _bake(base: String) -> void:
	var t := Time.get_ticks_msec()
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var b := Book.new()
	b.kind = info["name"]
	b.x0 = info["x0"]
	b.z0 = info["z0"]
	b.nx = int(info["nx"])
	b.nz = int(info["nz"])
	b.step = info["step"]
	b.heights = FileAccess.get_file_as_bytes(base + "_h.bin").to_float32_array()
	b.lie = _picture(base + "_lie.bin", b.nx, b.nz)
	b.sorts_a = _picture(base + "_a.bin", b.nx, b.nz)
	b.sorts_b = _picture(base + "_b.bin", b.nx, b.nz)
	for k in info["spots"]:
		var v: Array = info["spots"][k]
		b.spots[k] = Vector3(v[0], v[1], v[2])
	# the ground, chunk by chunk, many at a time
	var jobs: Array = []
	for j in (b.nz - 1) / CELLS:
		for i in (b.nx - 1) / CELLS:
			jobs.append(Vector2i(i, j))
	var made: Array = []
	made.resize(jobs.size())
	var work := func(k: int) -> void:
		made[k] = _chunk(b, jobs[k].x * CELLS, jobs[k].y * CELLS)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, jobs.size(), -1, true))
	var tris := 0
	for m in made:
		if m != null:
			b.chunks.append(_mesh(m))
			tris += (m[0][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	for r in info["roads"]:
		_road(b, r)
	b.rows = FileAccess.get_file_as_bytes(base + "_p.bin").to_float32_array()
	for g in info["groves"]:
		var tiles: Array = []
		for q in g[3]:
			var groups: Array = []
			for p in q[2]:
				groups.append([StringName(p[0]), int(p[1]), int(p[2])])
			tiles.append([Vector2(q[0], q[1]), groups])
		b.groves.append([Vector3(g[0][0], g[0][1], g[0][2]), int(g[1]), int(g[2]), tiles])
	if info.has("things"):
		b.things = info["things"]
	var path := "res://assets/isles/%s.res" % b.kind
	var err := ResourceSaver.save(b, path, ResourceSaver.FLAG_COMPRESS)
	print("BAKED %s: %d chunks, %d triangles, %d bits of road, %d spans, %.1f MB, %d ms, %s" % [b.kind, b.chunks.size(), tris, b.roads.size(), b.spans.size(),
		FileAccess.open(path, FileAccess.READ).get_length() / 1048576.0, Time.get_ticks_msec() - t, error_string(err)])


func _picture(path: String, w: int, h: int) -> Image:
	var im := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(path))
	im.generate_mipmaps()
	return im


## [arrays, smaller and smaller sets of triangles, its middle] of the squares from (i0, j0) on.
func _chunk(b: Book, i0: int, j0: int):
	var n := CELLS + 1
	var top := -INF
	var low := INF
	for j in n:
		for i in n:
			var h := b.heights[(j0 + j) * b.nx + i0 + i]
			top = maxf(top, h)
			low = minf(low, h)
	if top < -8.95:
		return null         # (nothing but sea floor)
	var mid := Vector3(b.x0 + (i0 + CELLS * 0.5) * b.step, (top + low) * 0.5, b.z0 + (j0 + CELLS * 0.5) * b.step)
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	v.resize(n * n)
	nr.resize(n * n)
	for j in n:
		for i in n:
			var k := (j0 + j) * b.nx + i0 + i
			v[j * n + i] = Vector3((i - CELLS * 0.5) * b.step, b.heights[k] - mid.y, (j - CELLS * 0.5) * b.step)
			var gx := b.heights[k + (1 if i0 + i < b.nx - 1 else 0)] - b.heights[k - (1 if i0 + i > 0 else 0)]
			var gz := b.heights[k + (b.nx if j0 + j < b.nz - 1 else 0)] - b.heights[k - (b.nx if j0 + j > 0 else 0)]
			nr[j * n + i] = Vector3(-gx, 2.0 * b.step, -gz).normalized()
	var ix := PackedInt32Array()
	for j in CELLS:
		for i in CELLS:
			var a := j * n + i
			# (front faces go round clockwise, seen from above)
			ix.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(80.0, 80.0, [])
	var lods := {}
	for k in im.get_surface_lod_count(0):
		lods[im.get_surface_lod_size(0, k)] = im.get_surface_lod_indices(0, k)
	var out := im.get_surface_arrays(0)
	out[Mesh.ARRAY_NORMAL] = null
	return [out, lods, mid]


func _mesh(m: Array) -> Array:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m[0], [], m[1])
	return [mesh, m[2]]


# ------------------------------------------------------------------ roads

func _road(b: Book, r: Dictionary) -> void:
	var line := PackedVector3Array()
	for p in r["line"]:
		line.append(Vector3(p[0], p[1], p[2]))
	var wide: float = r["wide"]
	b.lines.append({"name": r["name"], "sort": r["sort"], "wide": wide, "closed": r["closed"], "line": line})
	if r["sort"] == "piste":
		return
	var dirt: bool = r["sort"] == "dirt"
	var n := line.size()
	# across it: its two edges folded down into the ground, a bit higher in the middle
	var over: Array = [[-wide - 1.3, -0.55], [-wide - 0.35, -0.05], [-wide, 0.0], [-wide * 0.5, 0.045], [0.0, 0.06], [wide * 0.5, 0.045], [wide, 0.0], [wide + 0.35, -0.05], [wide + 1.3, -0.55]]
	if dirt:
		over = [[-wide - 0.9, -0.45], [-wide, -0.02], [-wide * 0.42, -0.05], [0.0, 0.03], [wide * 0.42, -0.05], [wide, -0.02], [wide + 0.9, -0.45]]
	var ways := PackedVector3Array()
	var along := PackedFloat32Array([0.0])
	for i in n:
		var d := line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]
		if r["closed"] and (i == 0 or i == n - 1):
			d = line[1] - line[n - 2]
		d.y = 0.0
		d = d.normalized()
		ways.append(Vector3(-d.z, 0.0, d.x))          # (to the right of the way it goes)
		if i > 0:
			along.append(along[i - 1] + Vector2(line[i].x - line[i - 1].x, line[i].z - line[i - 1].z).length())
	var w := over.size()
	var i0 := 0
	while i0 < n - 1:
		var i1 := mini(i0 + ROAD_BIT, n - 1)
		if n - 1 - i1 < ROAD_BIT / 3:
			i1 = n - 1
		var mid := line[(i0 + i1) / 2]
		var v := PackedVector3Array()
		var nr := PackedVector3Array()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in range(i0, i1 + 1):
			for q in over:
				v.append(line[i] + ways[i] * float(q[0]) + Vector3(0, float(q[1]), 0) - mid)
				uv.append(Vector2(q[0], along[i]))
		for i in i1 - i0:
			for q in w - 1:
				var a := i * w + q
				ix.append_array([a, a + w, a + w + 1, a, a + w + 1, a + 1])
		nr.resize(v.size())
		for k in range(0, ix.size(), 3):
			var f := (v[ix[k + 2]] - v[ix[k]]).cross(v[ix[k + 1]] - v[ix[k]])
			for e in 3:
				nr[ix[k + e]] += f
		for k in nr.size():
			nr[k] = nr[k].normalized()
		if nr[(w / 2)].y < 0.0:
			for k in nr.size():
				nr[k] = -nr[k]
			for k in range(0, ix.size(), 3):
				var s := ix[k + 1]
				ix[k + 1] = ix[k + 2]
				ix[k + 2] = s
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nr
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		b.roads.append([mesh, mid, 1 if dirt else 0, wide])
		# (what it's like to drive on: the same, without the finer points)
		for i in i1 - i0:
			for q in w - 1:
				if q % 2 == 1 and q != 1 and q != w - 3 and not dirt:
					continue
				var a := i * w + q
				var e := q + 1
				if not dirt and q != 1 and q != 0 and q != w - 3 and q != w - 2:
					e = mini(q + 2, w - 3)
				var a2 := i * w + e
				b.road_faces.append_array([v[a] + mid, v[a + w] + mid, v[a2 + w] + mid, v[a] + mid, v[a2 + w] + mid, v[a2] + mid])
		i0 = i1
	# where the ground falls away under it, it needs a bridge
	var from := -1
	for i in n:
		var gap := line[i].y - b.height(line[i].x, line[i].z)
		var open := gap > 1.1 and b.has(line[i].x, line[i].z)
		if open and from < 0:
			from = i
		elif not open and from >= 0:
			b.spans.append({"road": b.lines.size() - 1, "from": maxi(0, from - 2), "to": mini(n - 1, i + 1)})
			from = -1
