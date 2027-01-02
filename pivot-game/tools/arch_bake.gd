## Makes what the game loads of the big things (assets/arch/<name>.res) out of what make_airport.py
## and the like modelled (tools/arch_raw):
##   cd pivot-game/godot; [ONLY=ap_tower] godot --headless --script ../tools/arch_bake.gd
extends SceneTree

const Book = preload("res://scripts/arch_book.gd")
const Skins = preload("res://scripts/skins.gd")
const Art = preload("res://scripts/art.gd")
const SORTS := ["town", "thin", "lights", "dark", "clear"]
const STEPS := [0.03, 0.08, 0.2, 0.45, 0.9, 1.8]       # the levels of detail: how far off each may be (m)
var Shade = load(ProjectSettings.globalize_path("res://").path_join("../tools/shade.gd"))


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/arch_raw")
	var only := OS.get_environment("ONLY").split(",", false)
	DirAccess.make_dir_recursive_absolute("res://assets/arch")
	for f in DirAccess.get_files_at(raw):
		var n := f.get_basename()
		if f.get_extension() == "glb" and (only.is_empty() or only.has(n)):
			_bake(raw, n)
	quit()


func _bake(raw: String, n: String) -> void:
	var t := Time.get_ticks_msec()
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(raw.path_join(n + ".glb"), st) != OK:
		push_error("can't read " + n)
		return
	var src := doc.generate_scene(st, 30.0, false, false) as Node3D
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raw.path_join(n + ".json")))
	var b := Book.new()
	b.kind = n
	b.lights = info["lights"]
	b.spots = info["spots"]
	var walks := {}
	var meshes := {}
	for node in src.find_children("*", "Node3D", true, false):
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is ImporterMeshInstance3D:
			mesh = (node as ImporterMeshInstance3D).mesh.get_mesh()
		if mesh == null:
			continue
		var nm := String(node.name)
		if nm.begins_with("WALK_"):
			var v := PackedVector3Array()
			for s in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(s)
				for i in a[Mesh.ARRAY_INDEX]:
					v.append((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i])
			walks[nm.trim_prefix("WALK_")] = v
		else:
			meshes[nm] = [mesh, (node as Node3D).transform]
	var all := {}
	var shade := {"v": PackedVector3Array(), "i": PackedInt32Array()}
	for nm: String in info["parts"]:
		var how: Dictionary = info["parts"][nm]
		var sort := {}
		var at := Transform3D()
		if meshes.has(nm):
			at = meshes[nm][1]
			var mesh: Mesh = meshes[nm][0]
			for s in mesh.get_surface_count():
				_pour(sort, mesh.surface_get_arrays(s), mesh.surface_get_material(s).resource_name)
		else:
			push_warning("%s: part %s has nothing to it" % [n, nm])
		var p := {"name": nm, "at": at.origin, "made": how.get("made", "metal"), "sorts": PackedStringArray(), "boxes": []}
		for k in ["fixed", "on", "spec", "turns", "ghost"]:
			if how.has(k):
				p[k] = how[k]
		for e in how["boxes"]:
			p["boxes"].append([Transform3D(Basis(Quaternion(e[3], e[4], e[5], e[6]).normalized()), Vector3(e[0], e[1], e[2])), Vector3(e[7], e[8], e[9])])
		if walks.has(nm):
			p["walk"] = walks[nm]
		var arrays: Array = []
		for s in SORTS:
			if sort.has(s):
				p["sorts"].append(s)
				arrays.append(_arrays(sort[s], s))
				if not how.has("turns"):       # (what turns is drawn on its own)
					_carry(all, s, sort[s], at)
				if s != "clear" and s != "lights" and not how.has("turns"):
					var base: int = shade["v"].size()
					shade["v"].append_array(at * (sort[s]["v"] as PackedVector3Array))
					var si: PackedInt32Array = shade["i"]
					for i in sort[s]["i"]:
						si.append(base + i)
					shade["i"] = si
		p["mesh"] = _mesh(arrays, p["sorts"])
		var box := AABB()
		for k in arrays.size():
			for i in 1:
				var ab := _bounds(arrays[k][Mesh.ARRAY_VERTEX])
				box = ab if k == 0 else box.merge(ab)
		p["box"] = box
		b.parts.append(p)
	src.free()
	var whole: Array = []
	var fine: Array = []
	b.sorts = PackedStringArray()
	b.fine_sorts = PackedStringArray()
	for s in SORTS:
		if all.has(s) and s in ["lights", "clear"] and all.has("town"):
			b.fine_sorts.append(s)
			fine.append(_arrays(all[s], s))
		elif all.has(s):
			b.sorts.append(s)
			whole.append(_arrays(all[s], s))
	b.whole = _mesh(whole, b.sorts)
	b.fine = null if fine.is_empty() else _mesh(fine, b.fine_sorts)
	b.floor = _floor(all)
	if not (shade["i"] as PackedInt32Array).is_empty():
		var w: Array = Shade.weld(shade["v"], shade["i"], 0.004)
		# (thin()'s error is a share of the whole thing's size: in metres, please. A roof 90 m long
		# lay in its own shadow because that share was a metre.)
		var big: float = maxf(_bounds(w[0]).get_longest_axis_size(), 1.0)
		b.shadow = Shade.build(w[0], Shade.thin(w[0], w[1], 0.10 / big), {0.35: Shade.thin(w[0], w[1], 0.35 / big), 1.0: Shade.thin(w[0], w[1], 1.0 / big)})
	var path := "res://assets/arch/%s.res" % n
	var err := ResourceSaver.save(b, path, ResourceSaver.FLAG_COMPRESS)
	var lods := ""
	for m: Array in [[b.whole, b.sorts], [b.fine, b.fine_sorts]]:
		for s in (m[1] as PackedStringArray).size():
			lods += "  %s %d" % [m[1][s], m[0].surface_get_array_index_len(s) / 3]
			for l in RenderingServer.mesh_get_surface(m[0].get_rid(), s).get("lods", []):
				lods += "/%d" % ((l["index_data"] as PackedByteArray).size() / (12 if m[0].surface_get_array_len(s) > 65536 else 6))
	print("BAKED %-16s %d parts,%s, shadow %d, %d kB, %d ms, err %d" % [n, b.parts.size(), lods, b.shadow.surface_get_array_index_len(0) / 3 if b.shadow != null else 0,
		FileAccess.get_file_as_bytes(path).size() / 1024, Time.get_ticks_msec() - t, err])


## Where there's something lying flat on the ground (paths, steps, floors), in squares of a quarter of a metre.
func _floor(all: Dictionary) -> PackedFloat32Array:
	const CELL := 0.25
	var on := {}
	for s: String in all:
		var v: PackedVector3Array = all[s]["v"]
		var ix: PackedInt32Array = all[s]["i"]
		for k in range(0, ix.size(), 3):
			var a := v[ix[k]]
			var b := v[ix[k + 1]]
			var c := v[ix[k + 2]]
			var up := (b - a).cross(c - a)
			var lo := minf(a.y, minf(b.y, c.y))
			var hi := maxf(a.y, maxf(b.y, c.y))
			if absf(up.y) < up.length() * 0.7 or hi > 1.0 or lo < -0.3 or absf(up.y) < 0.02:
				continue
			for x in range(floori(minf(a.x, minf(b.x, c.x)) / CELL), ceili(maxf(a.x, maxf(b.x, c.x)) / CELL)):
				for z in range(floori(minf(a.z, minf(b.z, c.z)) / CELL), ceili(maxf(a.z, maxf(b.z, c.z)) / CELL)):
					if not on.has(Vector2i(z, x)) and Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, z + 0.5) * CELL, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)):
						on[Vector2i(z, x)] = true
	var keys := on.keys()
	keys.sort()
	# (in rows; a row like the one before it makes that one deeper)
	var rows := {}
	var out: Array = []
	var i := 0
	while i < keys.size():
		var k: Vector2i = keys[i]
		var n := 1
		while i + n < keys.size() and keys[i + n] == Vector2i(k.x, k.y + n):
			n += 1
		i += n
		var key := Vector2i(k.y, n)
		if rows.has(key) and out[rows[key]][3] == k.x:
			out[rows[key]][3] = k.x + 1
		else:
			rows[key] = out.size()
			out.append([k.y, k.x, k.y + n, k.x + 1])
	var f := PackedFloat32Array()
	for e in out:
		for q in e:
			f.append(q * CELL)
	return f


func _bounds(v: PackedVector3Array) -> AABB:
	var ab := AABB(v[0], Vector3.ZERO)
	for p in v:
		ab = ab.expand(p)
	return ab


## What a material's name says (arch_kit.py): [sort, colour (its alpha: how rough), the four bytes
## town.gdshader goes by or what a lamp is by day, a lamp's uv].
func _said(m: String) -> Array:
	var w := m.split("_")
	match w[0]:
		"T":
			var c := Color("#" + w[3])
			c.a = float(w[4])
			return ["thin" if w[-1] == "thin" else "town", c,
				Skins._pack(Skins.layer(w[1]), float(w[2]), Art.METALLIC.get(w[1], 0.0), Art.SHINE.get(w[1], Art.MATTE), float(w[5]), false), Vector2.ZERO]
		"F":
			var c := Color("#" + w[1])
			c.a = float(w[2])
			return ["thin" if w[-1] == "thin" else "town", c, Skins._pack(Skins.PLAIN, 1.0, float(w[3]), 0.5, 0.35, false), Vector2.ZERO]
		"V":
			return ["lights", Color(1.0, 0.35, 0.05, clampf(float(w[1]) / 8.0, 0.0, 1.0)), 0, Vector2(4.0, 0.0)]
		"G", "L", "B":
			var c := Color("#" + w[1])
			c.a = clampf(float(w[2]) / 8.0, 0.0, 1.0)
			var day := Color("#" + w[3]) if w[0] == "L" else Color("#" + w[1])
			return ["lights", c, day.to_abgr32(), Vector2(0.0 if w[0] == "G" else 1.0 if w[0] == "L" else float(w[3]), float(w[4]) if w[0] == "B" else 0.0)]
		"W":
			return [w[1], Color.WHITE, 0, Vector2.ZERO]
	push_warning("what's %s made of?" % m)
	return ["town", Color("#FF00FF"), Skins._pack(Skins.PLAIN, 1.0, 0.0, 0.5, 0.0, false), Vector2.ZERO]


func _pour(sort: Dictionary, a: Array, m: String) -> void:
	var said := _said(m)
	if not sort.has(said[0]):
		sort[said[0]] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "k": PackedInt32Array(), "u": PackedVector2Array(), "i": PackedInt32Array()}
	var d: Dictionary = sort[said[0]]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var base: int = d["v"].size()
	d["v"].append_array(v)
	d["n"].append_array(a[Mesh.ARRAY_NORMAL])
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(said[1])
	d["c"].append_array(c)
	var k := PackedInt32Array()
	k.resize(v.size())
	k.fill(said[2])
	d["k"].append_array(k)
	var u := PackedVector2Array()
	u.resize(v.size())
	u.fill(said[3])
	d["u"].append_array(u)
	var out: PackedInt32Array = d["i"]
	for i in a[Mesh.ARRAY_INDEX]:
		out.append(base + i)
	d["i"] = out


func _carry(all: Dictionary, s: String, d: Dictionary, xf: Transform3D) -> void:
	if not all.has(s):
		all[s] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "k": PackedInt32Array(), "u": PackedVector2Array(), "i": PackedInt32Array()}
	var to: Dictionary = all[s]
	var base: int = to["v"].size()
	to["v"].append_array(xf * (d["v"] as PackedVector3Array))
	to["n"].append_array(Transform3D(xf.basis, Vector3.ZERO) * (d["n"] as PackedVector3Array))
	for k in ["c", "k", "u"]:
		to[k].append_array(d[k])
	var out: PackedInt32Array = to["i"]
	for i in d["i"]:
		out.append(base + i)
	to["i"] = out


func _arrays(d: Dictionary, s: String) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	if s in ["town", "thin", "lights"]:
		a[Mesh.ARRAY_COLOR] = d["c"]
		a[Mesh.ARRAY_CUSTOM0] = (d["k"] as PackedInt32Array).to_byte_array()
	if s == "lights":
		a[Mesh.ARRAY_TEX_UV] = d["u"]
	a[Mesh.ARRAY_INDEX] = d["i"]
	return a


## Its levels of detail: {how far off: triangles} (tools/steps.py).
func _steps(a: Array, small: float) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if ix.size() < 40 * 3:
		return {}
	var key := PackedInt64Array()
	key.resize(v.size())
	if a[Mesh.ARRAY_COLOR] != null:
		var own := (a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array()
		for i in v.size():
			key[i] = (a[Mesh.ARRAY_COLOR][i] as Color).to_rgba32() * 1000003 + own[i]
	var dir := OS.get_environment("THIN_TMP") if OS.has_environment("THIN_TMP") else OS.get_user_data_dir()
	var there := dir.path_join("steps_%d" % OS.get_process_id())
	var f := FileAccess.open(there + ".in", FileAccess.WRITE)
	f.store_32(v.size())
	f.store_32(ix.size())
	f.store_buffer(v.to_byte_array())
	f.store_buffer((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
	f.store_buffer(key.to_byte_array())
	f.store_buffer(ix.to_byte_array())
	f.close()
	var said := []
	if OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/steps.py"), there + ".in", there + ".out", str(small)] + STEPS.map(func(e: float) -> String: return str(e)), said, true) != 0:
		push_error("no levels of detail: " + said[0])
		return {}
	if OS.has_environment("WHY") and ix.size() > 9000:
		print(said[0])
	var out := {}
	f = FileAccess.open(there + ".out", FileAccess.READ)
	while true:
		var e := f.get_float()
		var ks := f.get_buffer(f.get_32() * 4).to_int32_array()
		if e > 0.0:
			out[e] = ks
			continue
		# (a few corners that only the simpler ones use)
		var ns := f.get_buffer(ks.size() * 12).to_vector3_array()
		var own: PackedByteArray = a[Mesh.ARRAY_CUSTOM0] if a[Mesh.ARRAY_CUSTOM0] != null else PackedByteArray()
		for i in ks.size():
			for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
				if a[what] != null:
					a[what].append(ns[i] if what == Mesh.ARRAY_NORMAL else a[what][ks[i]])
			if not own.is_empty():
				own.append_array(own.slice(ks[i] * 4, ks[i] * 4 + 4))
		if not own.is_empty():
			a[Mesh.ARRAY_CUSTOM0] = own
		break
	f.close()
	DirAccess.remove_absolute(there + ".in")
	DirAccess.remove_absolute(there + ".out")
	return out


func _mesh(surfs: Array, sorts: PackedStringArray) -> ArrayMesh:
	var im := ImporterMesh.new()
	for k in surfs.size():
		var steps := _steps(surfs[k], 0.3 if sorts[k] == "lights" else 1.0)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, surfs[k], [], steps, null, sorts[k],
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if surfs[k][Mesh.ARRAY_CUSTOM0] != null else 0)
	return im.get_mesh()
