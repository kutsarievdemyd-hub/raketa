## The town, laid out in big tiles. It's put up out of tens of thousands of pieces (walls, kerbs,
## sills, windows, benches, lamps), and every piece that's drawn by itself costs the processor as
## much as a whole street does. So once it stands, all that stays put is welded together:
##
##  - walls, roads, frames: into one mesh per tile, in four sorts, by how far off they're worth
##    drawing (skins.gd: what a piece is made of goes along in its corners);
##  - the panes of the windows, the same way (shaders/panes.gdshader);
##  - whatever casts a shadow, into a mesh of nothing but corners that's only drawn into the sun's
##    shadow maps: a rounded box is a box there;
##  - small things (Art.prop): each stands there by itself for whoever's near. From some way off its
##    tile takes over, with a simple version of everything in it (tools/prop_bake.gd), and from
##    further off still a bigger tile with even simpler ones. So a street is never empty from afar,
##    and nothing pops up as you drive along it.
##
## A piece that can go (a wall somebody drives through, a bench) remembers its places in the tiles
## as "bits": Solids.show_bit takes it out of them, and loose() a small thing that's been moved.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Skins = preload("res://scripts/skins.gd")
const Solids = preload("res://scripts/solids.gd")

const ORIGIN := Vector2(-166.0, -118.7)      # (the tiles lie along the streets: city.gd ROAD_X, ROAD_Z)

## The sorts of pieces: [drawn up to this far on Low, the size of a tile, and how far the tile is
## drawn: so many metres and so many more per step of draw distance (0: always)].
const SORTS := [[36.0, 32.0, 20.0, 26.0], [75.0, 64.0, 32.0, 60.0], [160.0, 128.0, 64.0, 150.0], [INF, 128.0, 0.0, 0.0]]
const ALWAYS := 3
const WIDE := 96.0            # (a piece longer than this has a tile of a coarser sort: roads, quays)
const WIDE_TILE := 512.0

## Small things: the size of the tiles, and from where on they take over (up to where, the far ones).
## (Half a pixel or so: up close they're off by 3 cm, the far ones by 10.)
const MID := [32.0, 14.0, 8.0]
const FAR := [64.0, 30.0, 26.0, 45.0, 165.0]
const FAR_LEAST := 0.7        # what's smaller than this isn't in the far tiles

const SHADE := [128.0, 64.0, 32.0, 40.0]     # big shadows' tiles; small ones', and how far those are drawn
const SHADE_BIG := 0.5        # (a big one is at least so wide)
const SHADE_WIDE := 2.2       # what's narrower than this (a lamp post, a length of fence) goes into tiles as small as the
const SHADE_MID := [40.0, 45.0]     # small ones', drawn up to here: a hair's breadth of shadow isn't seen any further off


## Lays everything under `root` that won't move by itself into tiles. `batches`: what the houses have
## a lot of, key -> [mesh, material, places, casts, how far it's drawn, bits by number] (city.gd _mm).
static func lay(root: Node3D, k: float, batches: Dictionary) -> void:
	var main := {}        # sort, sides, tile -> its pieces
	var shade := {}
	var glass := {}
	var things: Array = []
	var shops := {}
	for g in root.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.has_meta("room"):
			_shop(mi, root, shops)
			continue
		if mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.has_meta("keep") \
				or not mi.get_groups().is_empty() or mi.get_script() != null:
			continue
		var up: Node = mi.get_parent()
		if up.has_meta("prop"):
			if mi.name == "Merged":
				things.append(up)
			continue
		var ok := true
		var xf := mi.transform
		while up != root:
			if up == null or up.get_script() != null or not up.get_groups().is_empty() \
					or not (up.get_class() == "Node3D" or up.get_class() == "StaticBody3D") or not (up as Node3D).visible:
				ok = false
				break
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		if ok:
			_piece(mi, xf, k, main, shade)
	Net.step(0.57, "  pieces sorted")
	for key: String in batches:
		_batch(batches[key], main, shade, glass)
	Net.step(0.58, "  windows sorted")
	var mids := {}
	var fars := {}
	for p: Node3D in things:
		_thing(root, p, mids, fars, shade)
	Net.step(0.59, "  small things sorted")

	# (the welding is only sums: every core of the processor takes a part of town)
	var jobs: Array = []
	for q in main:
		var own_uv := false
		for e in main[q]:
			own_uv = own_uv or e[3][3]
		jobs.append({"q": q, "list": main[q], "how": 1 if own_uv else 0})
	for q in glass:
		jobs.append({"q": q, "list": glass[q], "how": 2})
	for q in shops:
		jobs.append({"q": q, "list": shops[q], "how": 6})
	for q in shade:
		jobs.append({"q": q, "list": shade[q], "how": 3})
	for q in mids:
		jobs.append({"q": q, "list": mids[q], "how": 4})
	for q in fars:
		jobs.append({"q": q, "list": fars[q], "how": 5})
	jobs.sort_custom(func(a, b): return (a["list"] as Array).size() > (b["list"] as Array).size())
	var weld := func(i: int) -> void:
		var j: Dictionary = jobs[i]
		var how: int = j["how"]
		j["out"] = _weld(j["list"], how == 1) if how < 2 else _weld_panes(j["list"]) if how == 2 else _weld_shade(j["list"]) if how == 3 \
			else _weld_shops(j["list"]) if how == 6 else _weld_things(j["list"])
	var id := WorkerThreadPool.add_group_task(weld, jobs.size(), -1, true, "welding the town")
	while not WorkerThreadPool.is_group_task_completed(id):
		Net.step(0.6)
		OS.delay_msec(2)
	WorkerThreadPool.wait_for_group_task_completion(id)
	Net.step(0.65, "  welded, %d tiles" % jobs.size())

	var at := 0
	var far_at := {}
	var mid_at := {}
	for j in jobs:
		at += 1
		if at % 60 == 0:
			Net.step(0.66 + 0.08 * at / jobs.size())
		var q: Vector4i = j["q"]
		var w: Array = j["out"]
		if (w[0][Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			continue      # (nothing but manhole lids: there's nothing of them to see from that far)
		var mi: MeshInstance3D
		match j["how"]:
			0, 1:
				mi = _mesh(w, "Town", Skins.town(q.y & 1 == 1), true)
				if q.x < ALWAYS:
					reach(mi, 0.0, 0.0, SORTS[q.x][2], SORTS[q.x][3], k)
			2:
				mi = _mesh(w, "Panes", panes_look(), false)
			3:
				mi = _mesh(w, "Shade", Art.shadow_look(), false)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				if q.x == 1:      # (small ones)
					reach(mi, 0.0, 0.0, SHADE[2], SHADE[3], k)
				elif q.x == 3:
					reach(mi, 0.0, 0.0, SHADE_MID[0], SHADE_MID[1], k)
			4:
				mi = _mesh(w, "Things", Skins.town(true), true)
				reach(mi, MID[1], MID[2], 0.0, 0.0, k)
				mid_at[q] = mi
			5:
				mi = _mesh(w, "Far", Skins.town(true), true)
				reach(mi, FAR[1], FAR[2], FAR[3], FAR[4], k)
				far_at[q] = mi
			6:
				mi = _mesh(w, "Shops", _shop_look, false, true)
		mi.set_meta("sort", "%s %d" % [mi.name, q.x if j["how"] in [0, 1, 3] else 0])
		root.add_child(mi)
	if OS.has_environment("PIVOT_STEPS"):
		_tell(jobs)
	# who takes over from whom
	for q: Vector4i in mid_at:
		var by: Vector4i = _far_of(q)
		if far_at.has(by):
			RenderingServer.instance_set_visibility_parent((mid_at[q] as MeshInstance3D).get_instance(), (far_at[by] as MeshInstance3D).get_instance())
			if Net.automated():
				(mid_at[q] as MeshInstance3D).set_meta("under", far_at[by])      # (for the looks that count)
		else:
			reach(mid_at[q], MID[1], MID[2], FAR[1] + MID[1], FAR[2], k)
		for e in mids[q]:
			var one := (e[2] as Node3D).get_node("Merged") as MeshInstance3D
			RenderingServer.instance_set_visibility_parent(one.get_instance(), (mid_at[q] as MeshInstance3D).get_instance())
			if Net.automated():
				one.set_meta("under", mid_at[q])


## (with PIVOT_STEPS: what there is of each sort)
static func _tell(jobs: Array) -> void:
	var by := {}
	for j in jobs:
		var q: Vector4i = j["q"]
		var how: int = j["how"]
		var key: String = ["town %d%s" % [q.x, [" ", " both sides", " wide", " wide, both sides"][q.y & 3]], "", "panes", "shadows %d" % q.x, "things", "far things", "shops"][0 if how == 1 else how]
		if not by.has(key):
			by[key] = [0, 0, 0, 0, 0]
		var t: int = (j["out"][0][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		by[key][0] += 1
		by[key][1] += (j["list"] as Array).size()
		by[key][2] += t
		by[key][3] = maxi(by[key][3], t)
		by[key][4] += (j["out"][2] as Array).size()
	if OS.has_environment("PIVOT_FUSE_TELL"):
		var of := {}
		for j in jobs:
			for e in j["list"]:
				var how: int = j["how"]
				var name := ""
				var t := 0
				match how:
					0, 1:
						t = (e[5][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if e[5][Mesh.ARRAY_INDEX] != null else 0
						name = "town%d %s #%d %s" % [j["q"].x, (e[0] as Mesh).get_class(), (e[0] as Mesh).get_instance_id() % 100000, (e[0] as Mesh).get_aabb().size.snappedf(0.01)]
					3:
						t = (e[0][1] as PackedInt32Array).size() / 3
						name = "shade%d %s" % [j["q"].x, (e[3] as AABB).size.snappedf(0.1) if t > 12 else "box"]
					4, 5:
						t = (e[0][4] as PackedInt32Array).size() / 3
						name = "%s %s" % ["mid" if how == 4 else "far", e[2].get_meta("prop")]
				if name != "":
					if not of.has(name):
						of[name] = [0, 0, t]
					of[name][0] += 1
					of[name][1] += t
		var ks := of.keys()
		ks.sort_custom(func(a, b): return of[a][1] > of[b][1])
		for k in ks.slice(0, 90):
			print("MOST %8d triangles %5d x %5d  %s" % [of[k][1], of[k][0], of[k][2], k])
	var keys := by.keys()
	keys.sort()
	for key in keys:
		print("TILES %-22s %5d tiles %6d pieces %8d triangles (at most %6d) %6d bits" % ([key] + by[key]))


## How far off `gi` is drawn, on every setting: from `b0` + `b1` metres per step of draw distance on,
## up to `e0` + `e1`. (City.rescale_ranges asks again when the setting changes.)
static func reach(gi: GeometryInstance3D, b0: float, b1: float, e0: float, e1: float, k: float) -> void:
	gi.set_meta("reach", [b0, b1, e0, e1])
	stretch(gi, k)


static func stretch(gi: GeometryInstance3D, k: float) -> void:
	var r: Array = gi.get_meta("reach")
	gi.visibility_range_begin = r[0] + r[1] * k
	gi.visibility_range_begin_margin = 1.5 if r[1] > 0.0 else 0.0
	gi.visibility_range_end = r[2] + r[3] * k
	gi.visibility_range_end_margin = 4.0 if r[3] > 0.0 else 0.0


static func _tile(o: Vector3, size: float) -> Vector2i:
	return Vector2i(floori((o.x - ORIGIN.x) / size), floori((o.z - ORIGIN.y) / size))


static func _put(cells: Dictionary, q: Vector4i, e: Array) -> void:
	if not cells.has(q):
		cells[q] = []
	(cells[q] as Array).append(e)


# ------------------------------------------------------------------ who goes where

## One mesh of the town: its look into the main tiles, its shadow into the shadows'.
static func _piece(mi: MeshInstance3D, xf: Transform3D, k: float, main: Dictionary, shade: Dictionary) -> void:
	var mesh := mi.mesh
	var only_shade := mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var codes: Array = []
	var solid := true
	for s in mesh.get_surface_count():
		var m := mi.material_override
		if m == null:
			m = mi.get_surface_override_material(s)
		if m == null:
			m = mesh.surface_get_material(s)
		var code := Skins.code(m)
		if code.is_empty() or mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			codes.clear()
			solid = solid and Art.opaque(m)
			break
		codes.append(code)
	if codes.is_empty() and not solid:
		return
	var ab: AABB = xf * mesh.get_aabb()
	var bit = mi.get_meta("bit") if mi.has_meta("bit") else null
	if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		_shade(ab, shape_of(mesh, codes.is_empty()), xf, bit, shade)
		if only_shade:
			if bit != null:
				bit.erase("node")
			mi.free()
			return
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if codes.is_empty():
		return
	_look(mesh, xf, ab, codes, bit, 0.0 if mi.visibility_range_end <= 0.0 else mi.visibility_range_end / k, main)
	if bit != null:
		bit.erase("node")
	mi.free()


static func _look(mesh: Mesh, xf: Transform3D, ab: AABB, codes: Array, bit, far: float, main: Dictionary) -> void:
	var sort := ALWAYS if far <= 0.0 else 0
	while far > float(SORTS[sort][0]):
		sort += 1
	var size: float = SORTS[sort][1]
	var wide := 0
	if ab.get_longest_axis_size() > WIDE:
		size = WIDE_TILE
		sort = ALWAYS
		wide = 2
	var t := _tile(ab.get_center(), size)
	for s in codes.size():
		_put(main, Vector4i(sort, int(codes[s][2]) + wide, t.x, t.y), [mesh, s, xf, codes[s], bit, Art.arrays_of(mesh, s), ab])


static func _shade(ab: AABB, shape: Array, xf: Transform3D, bit, shade: Dictionary) -> void:
	if shape.is_empty():
		return
	var s := ab.size
	var long := maxf(s.x, maxf(s.y, s.z))
	var wide := s.x + s.y + s.z - long - minf(s.x, minf(s.y, s.z))
	var sort := 2 if long > WIDE else 1 if wide < SHADE_BIG else 3 if wide < SHADE_WIDE else 0
	var t := _tile(ab.get_center(), WIDE_TILE if sort == 2 else SHADE[0] if sort == 0 else SHADE[1])
	_put(shade, Vector4i(sort, 0, t.x, t.y), [shape, xf, bit, ab])


static var _shapes := {}

## What a mesh casts: [corners, triangles]. Boxes are plain boxes, however round their edges are.
static func shape_of(mesh: Mesh, mixed := false) -> Array:
	var id := mesh.get_instance_id()
	if _shapes.has(id):
		return _shapes[id]
	var out: Array
	if mesh is BoxMesh:
		out = _box((mesh as BoxMesh).size)
	elif mesh.has_meta("box"):
		out = _box(mesh.get_meta("box")[0])
	else:
		var verts := PackedVector3Array()
		var idx := PackedInt32Array()
		for s in mesh.get_surface_count():
			if mixed and not Art.opaque(mesh.surface_get_material(s)):
				continue
			var a := Art.arrays_of(mesh, s)
			var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var base := verts.size()
			verts.append_array(pv)
			var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pv.size()))
			var from := idx.size()
			idx.resize(from + pi.size())
			for i in pi.size():
				idx[from + i] = base + pi[i]
		out = [verts, idx] if idx.size() < 1200 else _simpler(verts, idx)
	_shapes[id] = out
	return out


static func _box(size: Vector3) -> Array:
	var h := size * 0.5
	var verts := PackedVector3Array()
	for i in 8:
		verts.append(Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	return [verts, BOX]


const BOX: PackedInt32Array = [0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4, 2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5]


## A shape with thousands of triangles, for a shadow: as few as will do at two centimetres.
static func _simpler(verts: PackedVector3Array, idx: PackedInt32Array) -> Array:
	var no := {}
	var kept := PackedVector3Array()
	var now := PackedInt32Array()
	now.resize(verts.size())
	for i in verts.size():
		var key := Vector3i((verts[i] * 4000.0).round())
		if not no.has(key):
			no[key] = kept.size()
			kept.append(verts[i])
		now[i] = no[key]
	var ix := PackedInt32Array()
	ix.resize(idx.size())
	for i in idx.size():
		ix[i] = now[idx[i]]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = kept
	arrays[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(180.0, 180.0, [])
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_size(0, l) <= 0.02:
			ix = im.get_surface_lod_indices(0, l)
	return [kept, ix]


## A batch of equal pieces (city.gd _mm: window frames, sills, balconies): `b` is [mesh, material (for
## window panes: how they look), places, casts, draw distance on Low, number -> bit].
static func _batch(b: Array, main: Dictionary, shade: Dictionary, glass: Dictionary) -> void:
	var mesh: Mesh = b[0]
	var pane := b[1] is Color
	var codes: Array = []
	if not pane:
		var code := Skins.code(b[1])
		for s in mesh.get_surface_count():
			codes.append(code)
	var box := PANE if pane else mesh.get_aabb()
	var shape: Array = shape_of(mesh) if b[3] else []
	var xs: Array = b[2]
	for i in xs.size():
		var xf: Transform3D = xs[i]
		if xf.basis.x == Vector3.ZERO:
			continue
		var bit = b[5].get(i)
		var ab: AABB = xf * box
		if pane:
			var t := _tile(ab.get_center(), SORTS[ALWAYS][1])
			_put(glass, Vector4i(0, 0, t.x, t.y), [xf, b[1], bit, ab])
			continue
		_look(mesh, xf, ab, codes, bit, b[4], main)
		if b[3]:
			_shade(ab, shape, xf, bit, shade)


const PANE := AABB(Vector3(-0.6, -0.75, 0.0), Vector3(1.2, 1.5, 0.0))
static var _panes: ShaderMaterial

## The look of all the windows there are (shaders/panes.gdshader).
static func panes_look() -> ShaderMaterial:
	if _panes == null:
		_panes = ShaderMaterial.new()
		_panes.shader = load("res://shaders/panes.gdshader")
	return _panes


## Some windows by themselves, as one mesh: [[where, how they look (City.pane)], ...].
static func panes(list: Array) -> MeshInstance3D:
	for e: Array in list:
		e.append_array([null, (e[0] as Transform3D) * PANE])
	return _mesh(_weld_panes(list), "Panes", panes_look(), false)


## A small thing (`p`, from Art.prop): its simple versions go into the tiles, and its shadow. It may
## be standing on a body of its own, asleep: as soon as that has moved it's on its own (tick).
static func _thing(root: Node3D, p: Node3D, mids: Dictionary, fars: Dictionary, shade: Dictionary) -> void:
	var name: String = p.get_meta("prop")
	var far := Art.far_of(name)
	if far.is_empty():
		return
	var xf := p.transform
	var up: Node = p.get_parent()
	var body: RigidBody3D = null
	while up != root:
		if up == null or not (up as Node3D).visible or up.get_script() != null:
			return
		if up is RigidBody3D and body == null and up.has_meta("base"):
			body = up
		elif not (up.get_class() == "Node3D" or up.get_class() == "StaticBody3D") or not up.get_groups().is_empty():
			return
		xf = (up as Node3D).transform * xf
		up = up.get_parent()
	var one := p.get_node("Merged") as MeshInstance3D
	var ab: AABB = xf * one.mesh.get_aabb()
	var bits: Array = []
	var dye: Array = p.get_meta("dye") if p.has_meta("dye") else []
	var t := _tile(ab.get_center(), MID[0])
	var q := Vector4i(t.x, t.y, 0, 0)
	bits.append({})
	_put(mids, q, [_far_look(name, 0, dye), xf, p, bits[0], ab])
	if ab.get_longest_axis_size() > FAR_LEAST:
		bits.append({})
		_put(fars, _far_of(q), [_far_look(name, 1, dye), xf, p, bits[1], ab])
	var sh := p.get_node_or_null("Shadow") as MeshInstance3D
	if sh != null:
		var bit := {}
		_shade(ab, Art.shade_of(name), xf, bit, shade)
		bits.append(bit)
		sh.visible = false
	p.set_meta("tiles", bits)
	one.set_meta("keep", true)
	if sh != null:
		sh.set_meta("keep", true)
	if body != null:
		body.sleeping_state_changed.connect(_awake.bind(body, p, body.transform))
	# whoever takes it away takes it out of the tiles too
	if one.has_meta("bit"):
		var b: Dictionary = one.get_meta("bit")
		if not b.has("more"):
			b["more"] = []
		b["more"].append_array(bits)
	if sh != null and sh.has_meta("bit"):
		(sh.get_meta("bit") as Dictionary).erase("node")


static func _far_of(q: Vector4i) -> Vector4i:
	var n := int(FAR[0] / MID[0])
	return Vector4i(floori(float(q.x) / n), floori(float(q.y) / n), 0, 0)


static var _looks := {}

## Thing `name` as it is in the tiles, `level` 0 or 1: [corners, normals, colours, looks, triangles].
static func _far_look(name: String, level: int, dye: Array) -> Array:
	var key := "%s %d %s" % [name, level, dye[1].to_html() if not dye.is_empty() else ""]
	if not _looks.has(key):
		var f := Art.far_of(name)
		var cols: PackedColorArray = f[2] if dye.is_empty() else Art.dyed(f[2], dye)
		# (only the corners this one has)
		var now := {}
		var out: Array = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array(), PackedInt32Array()]
		for i: int in f[4 + level]:
			if not now.has(i):
				now[i] = out[0].size()
				out[0].append(f[0][i])
				out[1].append(f[1][i])
				out[2].append(cols[i])
				out[3].append(f[3][i])
			out[4].append(now[i])
		_looks[key] = out
	return _looks[key]


## Bodies that are awake just now: id -> [body, its small thing, where it stood].
static var _up := {}

static func _awake(body: RigidBody3D, p: Node3D, stood: Transform3D) -> void:
	if not body.sleeping and is_instance_valid(p) and p.has_meta("tiles"):
		_up[body.get_instance_id()] = [body, p, stood]


## Every physics tick: whoever of them has been moved leaves the tiles. (Not whoever just wakes up:
## the whole town does that when it's put into the world, settles by a millimetre and goes back to sleep.)
static func tick() -> void:
	if _up.is_empty():
		return
	for id in _up.keys().slice(0, 400):
		var e: Array = _up[id]
		if is_instance_valid(e[0]) and is_instance_valid(e[1]) and (e[1] as Node).has_meta("tiles"):
			var now: Transform3D = (e[0] as RigidBody3D).transform
			var was: Transform3D = e[2]
			if now.origin.distance_squared_to(was.origin) < MOVED * MOVED and now.basis.y.dot(was.basis.y) > TURNED and now.basis.x.dot(was.basis.x) > TURNED:
				if (e[0] as RigidBody3D).sleeping:
					_up.erase(id)
				continue
			loose(e[1])
		_up.erase(id)


const MOVED := 0.03           # m
const TURNED := 0.9995        # (the cosine of about 2 degrees)


## Small thing `p` won't stay where it is: out of the tiles with it, it's drawn by itself from now on.
static func loose(p: Node) -> void:
	if not p.has_meta("tiles"):
		return
	for bit: Dictionary in p.get_meta("tiles"):
		if not bit.has("lost") and bit.has("rid"):
			Solids.show_bit(bit, false)
		bit["lost"] = true
	p.remove_meta("tiles")
	RenderingServer.instance_set_visibility_parent((p.get_node("Merged") as MeshInstance3D).get_instance(), RID())
	var sh := p.get_node_or_null("Shadow") as Node3D
	if sh != null:
		sh.visible = true


## The same for whatever stands on `body`, before that's taken away or broken up.
static func let_go(body: Node) -> void:
	for ch in body.get_children():
		loose(ch)
		for g in ch.get_children():
			loose(g)


# ------------------------------------------------------------------ the welding (on any thread)

static func _middle(list: Array, at: int) -> Vector3:
	var box: AABB = list[0][at]
	for e in list:
		box = box.merge(e[at])
	return box.get_center()


## `pi`'s triangles, which start at corner `base` now, the other way round if they've been mirrored.
static func _add(idx: PackedInt32Array, pi: PackedInt32Array, base: int, flip: bool) -> void:
	var from := idx.size()
	var m := pi.size()
	idx.resize(from + m)
	if flip:
		for i in range(0, m - 2, 3):
			idx[from + i] = base + pi[i]
			idx[from + i + 1] = base + pi[i + 2]
			idx[from + i + 2] = base + pi[i + 1]
	else:
		for i in m:
			idx[from + i] = base + pi[i]


static func _turned(pn: PackedVector3Array, b: Basis) -> PackedVector3Array:
	var out: PackedVector3Array = Transform3D(b.inverse().transposed(), Vector3.ZERO) * pn
	if not b.get_scale().is_equal_approx(Vector3.ONE):
		for i in out.size():
			out[i] = out[i].normalized()
	return out


## Pieces [mesh, surface, where, code, bit, arrays, box] in one: [arrays, middle, bits [bit, from, n]].
static func _weld(list: Array, own_uv: bool) -> Array:
	var center := _middle(list, 6)
	var off := Transform3D(Basis(), -center)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var looks := PackedInt32Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var bits: Array = []
	for e in list:
		var a: Array = e[5]
		var xf: Transform3D = off * (e[2] as Transform3D)
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := pv.size()
		var base := verts.size()
		verts.append_array(xf * pv)
		norms.append_array(_turned(a[Mesh.ARRAY_NORMAL], xf.basis))
		if e[3][0] == null:
			cols.append_array(a[Mesh.ARRAY_COLOR])
			looks.append_array((a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array())
		else:
			var pc := PackedColorArray()
			pc.resize(n)
			pc.fill(e[3][0])
			cols.append_array(pc)
			var pl := PackedInt32Array()
			pl.resize(n)
			pl.fill(e[3][1])
			looks.append_array(pl)
		if own_uv:
			if a[Mesh.ARRAY_TEX_UV] != null:
				uvs.append_array(a[Mesh.ARRAY_TEX_UV])
			else:
				uvs.resize(base + n)
		var from := idx.size()
		_add(idx, a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n)), base, xf.basis.determinant() < 0.0)
		if e[4] != null:
			bits.append([e[4], from, idx.size() - from])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_CUSTOM0] = looks.to_byte_array()
	if own_uv:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, bits]


## Shadows [shape, where, bit, box] in one.
static func _weld_shade(list: Array) -> Array:
	var center := _middle(list, 3)
	var off := Transform3D(Basis(), -center)
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var bits: Array = []
	for e in list:
		var xf: Transform3D = off * (e[1] as Transform3D)
		var base := verts.size()
		verts.append_array(xf * (e[0][0] as PackedVector3Array))
		var from := idx.size()
		_add(idx, e[0][1], base, xf.basis.determinant() < 0.0)
		if e[2] != null:
			bits.append([e[2], from, idx.size() - from])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, bits]


## Small things [look, where, node, bit, box] in one.
static func _weld_things(list: Array) -> Array:
	var center := _middle(list, 4)
	var off := Transform3D(Basis(), -center)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var looks := PackedInt32Array()
	var idx := PackedInt32Array()
	var bits: Array = []
	for e in list:
		var xf: Transform3D = off * (e[1] as Transform3D)
		var base := verts.size()
		verts.append_array(xf * (e[0][0] as PackedVector3Array))
		norms.append_array(_turned(e[0][1], xf.basis))
		cols.append_array(e[0][2])
		looks.append_array(e[0][3])
		var from := idx.size()
		_add(idx, e[0][4], base, xf.basis.determinant() < 0.0)
		bits.append([e[3], from, idx.size() - from])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_CUSTOM0] = looks.to_byte_array()
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, bits]


## Window panes [where, how they look, bit, box] in one: four corners each, that know how big their
## window is (its frame's 1.2 by 1.5 metres, stretched) and which way it faces.
static func _weld_panes(list: Array) -> Array:
	var center := _middle(list, 3)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tangs := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var sizes := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var bits: Array = []
	for e in list:
		var xf: Transform3D = e[0]
		var o := xf.origin - center
		var sc := Vector2(xf.basis.x.length(), xf.basis.y.length())
		var n := xf.basis.z.normalized()
		var side := xf.basis.x / sc.x
		var base := verts.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			verts.append(o + xf.basis.x * (c.x - 0.5) * 1.2 + xf.basis.y * (0.5 - c.y) * 1.5)
			norms.append(n)
			tangs.append_array(PackedFloat32Array([side.x, side.y, side.z, 1.0]))
			uvs.append(c)
			sizes.append(sc)
			cols.append(e[1])
		if e[2] != null:
			bits.append([e[2], idx.size(), 6])
		idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TANGENT] = tangs
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = sizes
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, bits]


## A shop window with a room painted behind it (city.gd: _room_behind).
static var _shop_look: Material
static var shop_list: Array = []      # (tests only: [where, what's behind it], ...)

static func _shop(mi: MeshInstance3D, root: Node3D, shops: Dictionary) -> void:
	var xf := mi.transform
	var up: Node = mi.get_parent()
	while up != root:
		if not up is Node3D:
			return
		xf = (up as Node3D).transform * xf
		up = up.get_parent()
	_shop_look = mi.material_override
	if Net.automated():
		shop_list.append([xf, mi.get_meta("room")])
	var ab := mi.mesh.get_aabb()
	var bit = mi.get_meta("bit") if mi.has_meta("bit") else null
	var t := _tile(xf.origin, 128.0)
	_put(shops, Vector4i(ALWAYS, 0, t.x, t.y), [xf, ab.size, mi.get_meta("room"), bit, xf * ab])
	if bit != null:
		bit.erase("node")
	mi.free()


static func _weld_shops(list: Array) -> Array:
	var center := _middle(list, 4)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tangs := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var what := PackedVector2Array()
	var dims := PackedFloat32Array()
	var idx := PackedInt32Array()
	var bits: Array = []
	for e in list:
		var xf: Transform3D = e[0]
		var size: Vector3 = e[1]
		var room: Array = e[2]
		var b := xf.basis.orthonormalized()
		var mid := xf * Vector3(0, 0, size.z * 0.5) - center
		var base := verts.size()
		for c: Vector2 in [Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
			var p := c * Vector2(size.x, size.y)
			verts.append(mid + b.x * p.x + b.y * p.y)
			norms.append(b.z)
			tangs.append_array(PackedFloat32Array([b.x.x, b.x.y, b.x.z, 1.0]))
			uvs.append(p)
			what.append(Vector2(room[0], room[1]))
			dims.append_array(PackedFloat32Array([room[2].x, room[2].y, room[2].z, 0.0]))
		if e[3] != null:
			bits.append([e[3], idx.size(), 6])
		idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TANGENT] = tangs
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = what
	arrays[Mesh.ARRAY_CUSTOM0] = dims
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, bits]


## What came out of the welding, as a mesh in its place; the bits learn where they are in it.
static func _mesh(w: Array, name: String, look: Material, coded: bool, rooms := false) -> MeshInstance3D:
	var am := ArrayMesh.new()
	var ix: PackedInt32Array = w[0][Mesh.ARRAY_INDEX]
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, w[0], [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if coded \
		else Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if rooms else 0)
	var wide := (w[0][Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 65536
	var was := {}            # (a whole row of windows is one bit: what lies side by side goes in one piece)
	var last := {}
	for e in w[2]:
		var bit: Dictionary = e[0]
		if is_same(bit, was) and int(last["from"]) + int(last["n"]) == int(e[1]):
			last["n"] = int(last["n"]) + int(e[2])
			continue
		was = bit
		if bit.has("rid"):
			# (a piece of several surfaces, or its shadow: they go and come with the first)
			var twin := {}
			if not bit.has("more"):
				bit["more"] = []
			(bit["more"] as Array).append(twin)
			bit = twin
		bit["rid"] = am.get_rid()
		bit["keep"] = am
		bit["ix"] = ix          # (shared: nobody writes to it)
		bit["from"] = e[1]
		bit["n"] = e[2]
		bit["wide"] = wide
		last = bit
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = am
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = w[1]
	mi.set_meta("keep", true)
	return mi
