## Folds every small model (assets/models/*.glb) into one mesh with its shadow and its box, once and for
## all (scripts/prop_book.gd), with simpler versions of itself for further off (thin.py). Run it after a
## model has been changed or added:
##   cd pivot-game/godot; godot --headless --script ../tools/prop_bake.gd
## (needs python3 with: pip install meshoptimizer numpy; and a C compiler)
extends SceneTree

const Art = preload("res://scripts/art.gd")
const Skins = preload("res://scripts/skins.gd")
const Book = preload("res://scripts/prop_book.gd")
const NOT := ["mover", "client", "karen"]     # (people)
const OFF := [0.006, 0.016, 0.035]     # how far (m) its simpler versions may be off: a pixel, seen from 5, 12 and 27 m
const FAR_OFF := [0.035, 0.1]          # what stands in for it in its block's one mesh (tiles.gd): from 50 m on, and from 130
const SHADE_OFF := [0.018, 0.03, 0.045]  # and in the block's shadow: the first of these with
const SHADE_MOST := 140                # no more triangles than that (or else the last)
const DYED := ["shop_awning"]          # (what comes in different colours: Art.dye)


func _init() -> void:
	var t := Time.get_ticks_msec()
	Art.unbaked = true
	var b := Book.new()
	var dir := OS.get_cache_dir().path_join("prop_bake_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var work: Array = []
	for f in DirAccess.get_files_at("res://assets/models"):
		if f.get_extension() != "glb" or f.get_basename() in NOT:
			continue
		var n := f.get_basename()
		var node := Art.folded(n)
		var mesh: ArrayMesh = (node.get_node("Merged") as MeshInstance3D).mesh
		var e := {"name": n, "mesh": mesh, "arrays": [], "asked": {}}
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			e["arrays"].append(a)
			if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 600:
				_ask(dir, "%s_%d" % [n, s], a, OFF)
				e["asked"][s] = true
		e["plain"] = Art.plain(mesh)[0]
		if e["plain"] != null:
			_ask(dir, n + "_far", e["plain"], FAR_OFF)
			var shade: Array = (e["plain"] as Array).duplicate()
			var up := PackedVector3Array()
			up.resize((shade[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			up.fill(Vector3.UP)
			shade[Mesh.ARRAY_NORMAL] = up
			shade[Mesh.ARRAY_COLOR] = null
			_ask(dir, n + "_shade", shade, SHADE_OFF)
		b.shadows.append((node.get_node("Shadow") as MeshInstance3D).mesh)
		b.boxes.append(Art.model_box(n))
		b.roots.append(node.transform)
		b.cols.append(PackedColorArray(node.get_meta("cols")))
		node.free()
		work.append(e)
	print("folded in %d ms" % (Time.get_ticks_msec() - t))
	var said: Array = []
	if OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/thin.py"), dir], said, true) != 0:
		push_error("thin.py: " + "".join(said))
		quit(1)
		return
	print("".join(said).strip_edges(), " by %d ms" % (Time.get_ticks_msec() - t))
	var tris := [0, 0, 0, 0, 0, 0, 0]
	for e in work:
		var n: String = e["name"]
		var mesh: ArrayMesh = e["mesh"]
		var out := ArrayMesh.new()
		var how := PackedStringArray()
		var all: Array = []
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s)
			how.append("thin" if m == Skins.town(true) else "town" if m == Skins.town(false) else "")
			var a: Array = e["arrays"][s]
			var lods := {}
			var last := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			tris[0] += last / 3
			if e["asked"].has(s):
				var got := _answer(dir, "%s_%d" % [n, s], OFF.size(), a)
				for i in OFF.size():
					if got[i].size() < last * 0.8 and got[i].size() > 0:
						lods[float(OFF[i])] = got[i]
						last = got[i].size()
					tris[1 + i] += last / 3
			else:
				for i in OFF.size():
					tris[1 + i] += last / 3
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if a[Mesh.ARRAY_CUSTOM0] != null else 0)
			out.surface_set_name(s, mesh.surface_get_name(s))
			all.append(lods)
			if how[s] == "":
				out.surface_set_material(s, m)
		b.names.append(n)
		b.meshes.append(out)
		b.looks.append(how)
		if n in DYED:
			b.lods[n] = all
		var far := []
		var shade := []
		if e["plain"] != null:
			var p: Array = e["plain"]
			var use := PackedInt32Array()
			for l: PackedInt32Array in _answer(dir, n + "_shade", SHADE_OFF.size(), []):
				if not l.is_empty() and (use.is_empty() or use.size() > SHADE_MOST * 3):
					use = l
			use = _flat(p[Mesh.ARRAY_VERTEX], use)
			var sh := _only(p, [use])
			shade = [sh[0], sh[4]]
			far = _only(p, _answer(dir, n + "_far", FAR_OFF.size(), p))
			tris[4] += (far[4] as PackedInt32Array).size() / 3
			tris[5] += (far[5] as PackedInt32Array).size() / 3
			tris[6] += (shade[1] as PackedInt32Array).size() / 3
			if OS.has_environment("SAY"):
				print("%-22s %6d  far %5d %5d  shade %5d" % [n, (p[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, (far[4] as PackedInt32Array).size() / 3, (far[5] as PackedInt32Array).size() / 3, (shade[1] as PackedInt32Array).size() / 3])
		b.fars.append(far)
		b.shades.append(shade)
	for sh in b.shadows:
		for s in sh.get_surface_count():
			sh.surface_set_material(s, null)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	var err := ResourceSaver.save(b, "res://assets/props.res", ResourceSaver.FLAG_COMPRESS)
	print("BAKED %d props, %s triangles (far %d and %d, shade %d), %.1f MB, err %d, %d ms" % [b.names.size(), " / ".join(tris.slice(0, 4)), tris[4], tris[5], tris[6],
		FileAccess.get_file_as_bytes("res://assets/props.res").size() / 1048576.0, err, Time.get_ticks_msec() - t])
	quit()


## A slat, a rod or a pole casts the same shadow when it's only two crossed strips, and a thin board when it's one:
## of each piece that hangs together and has more triangles than that, these are kept instead. (Shadows are drawn
## from both sides.) Made of the corners that are there.
func _flat(v: PackedVector3Array, ix: PackedInt32Array) -> PackedInt32Array:
	var of := {}
	var up := PackedInt32Array()         # each corner's place, welded -> the piece it belongs to
	var at := PackedInt32Array()
	at.resize(v.size())
	for i in ix:
		var q := Vector3i((v[i] * 2000.0).round())
		if not of.has(q):
			of[q] = up.size()
			up.append(up.size())
		at[i] = of[q]
	for t in range(0, ix.size(), 3):
		for e in [[0, 1], [1, 2]]:
			var a := _top(up, at[ix[t + e[0]]])
			var b := _top(up, at[ix[t + e[1]]])
			up[a] = b
	var pieces := {}
	for t in range(0, ix.size(), 3):
		var k := _top(up, at[ix[t]])
		if not pieces.has(k):
			pieces[k] = PackedInt32Array()
		var list: PackedInt32Array = pieces[k]
		list.append_array([ix[t], ix[t + 1], ix[t + 2]])
		pieces[k] = list
	var out := PackedInt32Array()
	for k in pieces:
		var list: PackedInt32Array = pieces[k]
		out.append_array(_strips(v, list))
	return out


func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


func _strips(v: PackedVector3Array, ix: PackedInt32Array) -> PackedInt32Array:
	if ix.size() <= 12:
		return ix
	# which way does it lie? (its long way, then the next)
	var mid := Vector3.ZERO
	for i in ix:
		mid += v[i]
	mid /= ix.size()
	var m := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	for i in ix:
		var d := v[i] - mid
		m.x += d * d.x
		m.y += d * d.y
		m.z += d * d.z
	var a := _long_way(m, Vector3(0.31, 0.89, 0.37))
	var b := _long_way(Basis(m.x - a * (m * a).dot(Vector3.RIGHT), m.y - a * (m * a).dot(Vector3.UP), m.z - a * (m * a).dot(Vector3.BACK)), Vector3(0.83, -0.2, 0.51))
	b = (b - a * a.dot(b)).normalized()
	var c := a.cross(b)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in ix:
		var p := Vector3(v[i].dot(a), v[i].dot(b), v[i].dot(c))
		lo = lo.min(p)
		hi = hi.max(p)
	var s := hi - lo
	if s.y < 0.12 and s.x > s.y * 4.0 or s.y < 0.24 and s.x > s.y * 9.0:
		# (a rod: two strips, crossed)
		return _strip(v, ix, a, b) + _strip(v, ix, a, c)
	if s.z < 0.05:
		# (a board, if it has four corners)
		var one := _strip(v, ix, a, b)
		var area := 0.0
		for t in range(0, one.size(), 3):
			area += (v[one[t + 1]] - v[one[t]]).cross(v[one[t + 2]] - v[one[t]]).length() * 0.5
		var full := 0.0
		for t in range(0, ix.size(), 3):
			full += absf((v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).dot(c)) * 0.25
		if area > full * 0.9 and area < full * 1.1:
			return one
	return ix


func _long_way(m: Basis, from: Vector3) -> Vector3:
	var d := from.normalized()
	for i in 40:
		var n := m * d
		if n.length() < 1e-9:
			return d
		d = n.normalized()
	return d


## The four corners furthest out in the plane of `a` and `b`, as two triangles.
func _strip(v: PackedVector3Array, ix: PackedInt32Array, a: Vector3, b: Vector3) -> PackedInt32Array:
	var best := [-INF, -INF, -INF, -INF]
	var who := [0, 0, 0, 0]
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in ix:
		var p := Vector2(v[i].dot(a), v[i].dot(b))
		lo = lo.min(p)
		hi = hi.max(p)
	var s := (hi - lo).maxf(0.0001)
	for i in ix:
		var p := (Vector2(v[i].dot(a), v[i].dot(b)) - lo) / s * 2.0 - Vector2.ONE
		for k in 4:
			var w: float = p.dot([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k])
			if w > best[k]:
				best[k] = w
				who[k] = i
	return PackedInt32Array([who[0], who[1], who[2], who[0], who[2], who[3]])


## Only the corners those triangles use: [corners, normals, colours, looks, each list of triangles...].
func _only(a: Array, lists: Array) -> Array:
	var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var pn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var pc: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var pl: PackedInt32Array = (a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array()
	var used := PackedByteArray()
	used.resize(pv.size())
	for ids: PackedInt32Array in lists:
		for i in ids:
			used[i] = 1
	var now := PackedInt32Array()
	now.resize(pv.size())
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var looks := PackedInt32Array()
	for i in pv.size():
		if used[i] == 1:
			now[i] = verts.size()
			verts.append(pv[i])
			norms.append(pn[i])
			cols.append(pc[i])
			looks.append(pl[i])
	var out: Array = [verts, norms, cols, looks]
	for ids: PackedInt32Array in lists:
		var idx := PackedInt32Array()
		idx.resize(ids.size())
		for i in ids.size():
			idx[i] = now[ids[i]]
		out.append(idx)
	return out


func _ask(dir: String, name: String, a: Array, off: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n := v.size()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var key := PackedInt32Array()
	key.resize(n)
	var tone := PackedVector3Array()
	tone.resize(n)
	if a[Mesh.ARRAY_COLOR] != null:
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var look: PackedInt32Array = (a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array() if a[Mesh.ARRAY_CUSTOM0] != null else PackedInt32Array()
		var had := {}
		for i in n:
			var k := [col[i], look[i] if not look.is_empty() else 0]
			if not had.has(k):
				had[k] = had.size()
			key[i] = had[k]
			tone[i] = Vector3(col[i].r, col[i].g, col[i].b)
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var f := FileAccess.open(dir.path_join(name + ".in"), FileAccess.WRITE)
	f.store_buffer(PackedInt32Array([off.size()]).to_byte_array())
	f.store_buffer(PackedFloat32Array(off).to_byte_array())
	f.store_buffer(PackedFloat32Array([0.012]).to_byte_array())
	f.store_buffer(PackedInt32Array([n, ix.size()]).to_byte_array())
	f.store_buffer(v.to_byte_array())
	f.store_buffer(nr.to_byte_array())
	f.store_buffer(tone.to_byte_array())
	f.store_buffer(key.to_byte_array())
	f.store_buffer(ix.to_byte_array())
	f.close()


## The triangles of each level. The corners they need that weren't there yet are added to `a`.
func _answer(dir: String, name: String, levels: int, a: Array) -> Array:
	var raw := FileAccess.get_file_as_bytes(dir.path_join(name + ".out"))
	var got := raw.to_int32_array()
	var out: Array = []
	var at := 0
	for l in levels:
		out.append(got.slice(at + 1, at + 1 + got[at]))
		at += 1 + got[at]
	if a.is_empty() or got[at] == 0:
		return out
	var n := got[at]
	var num := raw.to_float32_array()
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in n:
		var like := got[at + 1 + i * 4]
		verts.append(verts[like])
		norms.append(Vector3(num[at + 2 + i * 4], num[at + 3 + i * 4], num[at + 4 + i * 4]))
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	for k in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[k] != null:
			var x: Variant = a[k]
			for i in n:
				x.append(x[got[at + 1 + i * 4]])
			a[k] = x
	if a[Mesh.ARRAY_CUSTOM0] != null:
		var x := (a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array()
		for i in n:
			x.append(x[got[at + 1 + i * 4]])
		a[Mesh.ARRAY_CUSTOM0] = x.to_byte_array()
	if a[Mesh.ARRAY_TANGENT] != null:
		var x: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for i in n:
			var like := got[at + 1 + i * 4]
			for j in 4:
				x.append(x[like * 4 + j])
		a[Mesh.ARRAY_TANGENT] = x
	return out
