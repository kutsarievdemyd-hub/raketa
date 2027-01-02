## Materials, models and geometry helpers.
extends RefCounted

const Tones = preload("res://scripts/tones.gd")
const Skins = preload("res://scripts/skins.gd")

static var _mats: Dictionary = {}
static var _scenes: Dictionary = {}


static func model(name: String) -> Node3D:
	var first := not _scenes.has(name)
	if first:
		_scenes[name] = load("res://assets/models/%s.glb" % name)
	var ps: PackedScene = _scenes[name]
	var root: Node3D = ps.instantiate()
	if first:   # (every copy shares its materials)
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			for s in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).mesh.surface_get_material(s) as BaseMaterial3D
				if m != null and m.resource_name in ["Windshield", "CarGlass"] and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					clear_near(m)
	return root


## Glass to look out through: the closer it is to your eyes, the less there is of its tint and of
## the sky in it. (From behind the wheel the whole street was in a blue haze.)
static func clear_near(m: BaseMaterial3D, dist: float = 4.5) -> void:
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.0
	m.distance_fade_max_distance = dist


static var _merged: Dictionary = {}


## A thing for the town: one mesh (a bench from Blender is a dozen of them).
static func prop(name: String) -> Node3D:
	return folded(name)


## `name`'s model as one mesh, whatever it is: all its plain colours in one go (they're in the
## vertices, see skins.gd), and only what's glass, or glows, or has a colour of its own per copy
## besides. For things whose parts never move on their own.
static func folded(name: String) -> Node3D:
	if name.begins_with("limb_"):
		var r: Array = load("res://scripts/parts.gd").read(name)
		return load("res://scripts/parts.gd").limb(r[0], r[1], r[2])
	var e: Array = _merged.get(name, [])
	if e.is_empty():
		e = _from_book(name)
		_merged[name] = e
	if e.is_empty():
		var src := model(name)
		var cols: Array = []
		for g in src.find_children("*", "MeshInstance3D", true, false):
			for s in (g as MeshInstance3D).mesh.get_surface_count():
				var b := (g as MeshInstance3D).mesh.surface_get_material(s) as BaseMaterial3D
				if b != null and not cols.has(b.albedo_color):
					cols.append(b.albedo_color)
		e = [merge_mesh(src), src.transform, cols, null]
		src.free()
		_merged[name] = e
	var root := Node3D.new()
	root.name = name
	root.transform = e[1]
	root.set_meta("prop", name)
	root.set_meta("cols", e[2])   # (what flies off it when it breaks)
	add_merged(root, e[0], e[3])
	return root


## A small thing made of a few boxes right here in the code (`make` puts it together): one mesh like
## the ones from Blender, however many of them there are. `key` is its name from now on.
static func made(key: String, make: Callable) -> Node3D:
	if not _merged.has(key):
		var src: Node3D = make.call()
		_merged[key] = [merge_mesh(src, [], false), Transform3D.IDENTITY, [], null]
		# (from afar its rounded edges are sharp ones, and its slats and ribs are gone; they don't cast either)
		var some := 0
		for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			var s: Vector3 = mi.mesh.get_aabb().size
			if mi.mesh.has_meta("box"):
				s = mi.mesh.get_meta("box")[0]
				var bm := BoxMesh.new()
				bm.size = s
				mi.mesh = bm
			if s.x + s.y + s.z - maxf(s.x, maxf(s.y, s.z)) - minf(s.x, minf(s.y, s.z)) < MADE_LEAST:
				mi.set_meta("slat", true)
			else:
				some += 1
		var p := plain(merge_mesh(src, [], false))
		if p[0] != null:
			var a: Array = p[0]
			var looks := (a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			_fars[key] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], looks, ix, ix]
			_shades[key] = [a[Mesh.ARRAY_VERTEX], ix]
			if some > 0:
				for mi in src.find_children("*", "MeshInstance3D", true, false):
					if mi.has_meta("slat"):
						mi.free()
				var b: Array = plain(merge_mesh(src, [], false))[0]
				_shades[key] = [b[Mesh.ARRAY_VERTEX], b[Mesh.ARRAY_INDEX]]
				# (both levels' corners in one list)
				var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var less := PackedInt32Array()
				for i: int in b[Mesh.ARRAY_INDEX]:
					less.append(n + i)
				_fars[key] = [(a[Mesh.ARRAY_VERTEX] as PackedVector3Array) + (b[Mesh.ARRAY_VERTEX] as PackedVector3Array),
					(a[Mesh.ARRAY_NORMAL] as PackedVector3Array) + (b[Mesh.ARRAY_NORMAL] as PackedVector3Array),
					(a[Mesh.ARRAY_COLOR] as PackedColorArray) + (b[Mesh.ARRAY_COLOR] as PackedColorArray),
					looks + (b[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array(), ix, less]
		src.free()
	return folded(key)


const MADE_LEAST := 0.15      # (m: from further off a made thing's thinner bits aren't there)


static var _fars := {}
static var _shades := {}

## Thing `name` from afar: [corners, normals, colours, looks, triangles, those for further off still], or nothing.
static func far_of(name: String) -> Array:
	return _book.fars[_number[name]] if props().has(name) else _fars.get(name, [])


## What thing `name` casts in its block's one shadow: [corners, triangles], or nothing.
static func shade_of(name: String) -> Array:
	return _book.shades[_number[name]] if props().has(name) else _shades.get(name, [])


## All of `mesh` that isn't glass as one surface whose colours are in its vertices (a picture on it is
## just a colour from afar): [its arrays, or null].
static func plain(mesh: ArrayMesh) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var looks := PackedInt32Array()
	var idx := PackedInt32Array()
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s)
		var bm := m as BaseMaterial3D
		if bm != null and bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var a := fetch(mesh, s)
		var base := verts.size()
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		verts.append_array(pv)
		norms.append_array(a[Mesh.ARRAY_NORMAL])
		if m != null and m.has_meta("town"):
			cols.append_array(a[Mesh.ARRAY_COLOR])
			looks.append_array((a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array())
		else:
			var c := Color(0.6, 0.6, 0.6, 0.6)
			var look: int = Skins._pack(Skins.PLAIN, 1.0, bm.metallic if bm != null else 0.0, bm.metallic_specular if bm != null else 0.5, 0.0, false)
			var code: Array = Skins.code(m) if bm == null else []
			if bm != null:
				c = bm.albedo_color
				c.a = bm.roughness
			elif not code.is_empty():
				# (one of the town's own surfaces: the same tin from afar as from close by)
				c = code[0]
				look = int(code[1])
			var pc := PackedColorArray()
			pc.resize(pv.size())
			pc.fill(c)
			cols.append_array(pc)
			var pl := PackedInt32Array()
			pl.resize(pv.size())
			pl.fill(look)
			looks.append_array(pl)
		var at := idx.size()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		idx.resize(at + ix.size())
		for i in ix.size():
			idx[at + i] = base + ix[i]
	if idx.is_empty():
		return [null]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_CUSTOM0] = looks.to_byte_array()
	out[Mesh.ARRAY_INDEX] = idx
	return [out]


static var _dyed := {}

## This copy of a small thing (`p`, from folded()) has colour `now` where the others have `was`: an
## awning's stripes. All of one colour share their mesh.
static func dye(p: Node3D, was: Color, now: Color) -> void:
	var name: String = p.get_meta("prop")
	var key := "%s %s" % [name, now.to_html()]
	if not _dyed.has(key):
		var mesh: ArrayMesh = _merged[name][0]
		var levels: Array = _book.lods.get(name, []) if props().has(name) else []
		var out := ArrayMesh.new()
		var all: Array = []
		for s in mesh.get_surface_count():
			var a := fetch(mesh, s).duplicate()
			if a[Mesh.ARRAY_COLOR] != null:
				a[Mesh.ARRAY_COLOR] = dyed(a[Mesh.ARRAY_COLOR], [was, now])
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], levels[s] if s < levels.size() else {},
				Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if a[Mesh.ARRAY_CUSTOM0] != null else 0)
			out.surface_set_material(s, mesh.surface_get_material(s))
			all.append(a)
		_arrays[out.get_instance_id()] = all
		_kept.append(out)
		_dyed[key] = out
	(p.get_node("Merged") as MeshInstance3D).mesh = _dyed[key]
	p.set_meta("dye", [was, now])
	p.set_meta("cols", (p.get_meta("cols") as Array).map(func(c: Color) -> Color: return now if c.to_rgba32() >> 8 == was.to_rgba32() >> 8 else c))


static func dyed(cols: PackedColorArray, dye_: Array) -> PackedColorArray:
	var was := (dye_[0] as Color).to_rgba32() >> 8
	var now: Color = dye_[1]
	var out := cols.duplicate()
	for i in out.size():
		if out[i].to_rgba32() >> 8 == was:
			out[i] = Color(now, out[i].a)
	return out


const PROPS := "res://assets/props.res"
static var _book: Resource = null
static var _number := {}               # name -> which one it is in there
static var unbaked := false            # (tools/prop_bake.gd: never mind what was baked before)

## What tools/prop_bake.gd made of `name`: [mesh, transform, colours, shadow], or nothing.
static func _from_book(name: String) -> Array:
	if not props().has(name):
		return []
	var i: int = _number[name]
	return [_book.meshes[i], _book.roots[i], Array(_book.cols[i]), _book.shadows[i]]


## Which small things are ready made: name -> number.
static func props() -> Dictionary:
	if _book == null and not unbaked and ResourceLoader.exists(PROPS):
		_book = load(PROPS)
		for i in _book.names.size():
			_number[_book.names[i]] = i
			var mesh: ArrayMesh = _book.meshes[i]
			for s in mesh.get_surface_count():
				if _book.looks[i][s] != "":
					mesh.surface_set_material(s, Skins.town(_book.looks[i][s] == "thin"))
			for s in _book.shadows[i].get_surface_count():
				_book.shadows[i].surface_set_material(s, shadow_look())
			_shadow_meshes[mesh.get_instance_id()] = _book.shadows[i]
			_boxes[_book.names[i]] = _book.boxes[i]
	return _number


static var _boxes := {}

## A model's bounding box, at its own origin. Where a mesh is turned (not by a quarter turn) the box
## is taken from its vertices: the box of a turned box is much too big.
static func model_box(name: String) -> AABB:
	if not _boxes.has(name) and props().is_empty():
		pass
	if name.begins_with("limb_"):
		return load("res://scripts/parts.gd").box(name)
	if _boxes.has(name):
		return _boxes[name]
	var m := model(name)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != m and p != null:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		if _square(xf.basis) or not mesh is ArrayMesh:
			var ab: AABB = xf * mesh.get_aabb()
			lo = lo.min(ab.position)
			hi = hi.max(ab.end)
			continue
		for si in mesh.get_surface_count():
			for v in fetch(mesh, si)[Mesh.ARRAY_VERTEX]:
				var wv: Vector3 = xf * (v as Vector3)
				lo = lo.min(wv)
				hi = hi.max(wv)
	m.free()
	_boxes[name] = AABB(lo, hi - lo) if lo.x <= hi.x else AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 0.6, 0.6))
	return _boxes[name]


## A basis that only swaps and scales the axes (its box is still tight).
static func _square(b: Basis) -> bool:
	for c in [b.x, b.y, b.z]:
		var v: Vector3 = (c as Vector3).abs()
		if v.length() > 0.0 and maxf(v.x, maxf(v.y, v.z)) < v.length() * 0.9999:
			return false
	return true


## `mesh` under `root`, with its shadow cast by a twin of a single surface (see shadow_mesh).
static func add_merged(root: Node3D, mesh: Mesh, shadow: Mesh = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Merged"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var sh := MeshInstance3D.new()
	sh.name = "Shadow"
	sh.mesh = shadow if shadow != null else shadow_mesh(mesh)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sh.lod_bias = 0.5   # (a shadow can do with half the detail)
	sh.set_meta("no_dent", true)
	root.add_child(sh)
	return mi


## Puts `b` where `xf` says at once. (A body that's moved about by us is otherwise pushed there through
## everything on the way, faster than any bullet: new ones used to come flying from the middle of the
## map and knocked over whatever stood there.)
static func put_down(b: Node3D, xf: Transform3D) -> void:
	var room := RID()
	if b is PhysicsBody3D and b.is_inside_tree():
		room = PhysicsServer3D.body_get_space(b.get_rid())
		PhysicsServer3D.body_set_space(b.get_rid(), RID())
	b.transform = xf
	if b.is_inside_tree():
		b.force_update_transform()
	if room.is_valid():
		PhysicsServer3D.body_set_space(b.get_rid(), room)
	b.reset_physics_interpolation()


## Whatever is under `root` in one mesh from now on, with one shadow: for things put together in the
## code that move as one. `but`: nodes that stay as they are (they turn by themselves).
static func weld(root: Node3D, but: Array = []) -> MeshInstance3D:
	var seen: Array = []
	for n: Node3D in but:
		seen.append(n.visible)
		n.visible = false
	var mesh := merge_mesh(root)
	var old: Array = []
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var on := mi.mesh != null
		var n: Node = mi
		while on and n != root:
			on = not n is Node3D or (n as Node3D).visible
			n = n.get_parent()
		if on:
			old.append(mi)
	for mi in old:
		if is_instance_valid(mi):
			mi.free()
	for i in but.size():
		but[i].visible = seen[i]
	var out := add_merged(root, mesh)
	out.set_meta("keep", true)
	root.get_node("Shadow").set_meta("keep", true)
	return out


## What the lamps indoors cast shadows of: the walk-up, and whatever goes in and out of it.
## (They'd draw half the town otherwise: all its balconies are one multimesh.)
const INDOORS := 1 << 2

## What stands in a room, though, is no business of the sun's: the house itself casts that shadow, and a
## street has hundreds of chairs behind its windows. (world.gd: the sun only looks at them on Ultra.)
## (And there only at what stands about near by: nobody has ever seen the shadow of a light switch.)
const SUN_INDOORS := 24.0
static func inside_only(root: Node) -> void:
	var up := Transform3D.IDENTITY
	if root is Node3D and root.is_inside_tree():
		up = (root as Node3D).global_transform.affine_inverse()
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		g.layers = INDOORS
		if g.name == "Shadow" and g is MeshInstance3D and g.mesh != null and g.is_inside_tree():
			var box: AABB = up * g.global_transform * g.mesh.get_aabb()
			if box.get_longest_axis_size() < 0.6 or box.position.y > 1.0:
				g.visible = false
			else:
				g.visibility_range_end = SUN_INDOORS
				g.visibility_range_end_margin = 3.0


## Until it's knocked out into the street.
static func outside(root: Node) -> void:
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		g.layers = INDOORS | 1
		if g.name == "Shadow":
			g.visible = true
			if g.visibility_range_end == SUN_INDOORS:
				g.visibility_range_end = 0.0
	if root is GeometryInstance3D:
		root.layers = INDOORS | 1


static func indoors(root: Node) -> void:
	for gi in root.find_children("*", "GeometryInstance3D", true, false):
		gi.layers |= INDOORS
	if root is GeometryInstance3D:
		root.layers |= INDOORS


static var _whole: Dictionary = {}   # model name -> its shadow in one piece

## `root` (a copy of model `name` that keeps its parts) casts one shadow, not one per part.
static func one_shadow(root: Node3D, name: String) -> void:
	if not _whole.has(name):
		_whole[name] = shadow_mesh(merge_mesh(root, [], false))
	set_shadows(root, false)
	var sh := MeshInstance3D.new()
	sh.name = "Shadow"
	sh.mesh = _whole[name]
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sh.lod_bias = 0.5
	sh.set_meta("no_dent", true)
	root.add_child(sh)


## Shadow-only meshes, one surface each, of everything in `parts`: [[mesh, transform], ...].
## `off`: how far (m) it may stray from the real thing.
static func shadow_of(parts: Array, off: float) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for p in parts:
		var mesh: Mesh = p[0]
		var xf: Transform3D = p[1]
		var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
		var flip := xf.basis.determinant() < 0.0
		for s in mesh.get_surface_count():
			var a := fetch(mesh, s)
			var base := verts.size()
			var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			verts.append_array(xf * pv)
			norms.append_array(nb * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pv.size()))
			var at := idx.size()
			idx.resize(at + pi.size())
			for i in range(0, pi.size() - 2, 3):
				idx[at + i] = base + pi[i]
				idx[at + i + 1] = base + (pi[i + 2] if flip else pi[i + 1])
				idx[at + i + 2] = base + (pi[i + 1] if flip else pi[i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mi := MeshInstance3D.new()
	mi.mesh = _thinned(arrays, off, shadow_look())
	mi.material_override = shadow_look()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return mi


## `gi` casts no shadow from now on (a shadow twin has nothing else to do, so it goes).
static func no_shadow(gi: GeometryInstance3D) -> void:
	if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		gi.free()
	else:
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _shadow_meshes: Dictionary = {}   # mesh id -> its shadow twin
static var _shadow_mat: StandardMaterial3D

## What's only there for its shadow (from both sides: thin things cast from either).
static func shadow_look() -> StandardMaterial3D:
	if _shadow_mat == null:
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _shadow_mat


## All of `mesh` that blocks light (so not the glass), as one surface: into the shadow maps it
## goes in one draw, where the mesh itself would take one per material, in every cascade.
static func shadow_mesh(mesh: Mesh) -> ArrayMesh:
	var id := mesh.get_instance_id()
	if _shadow_meshes.has(id):
		return _shadow_meshes[id]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat != null and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var a := fetch(mesh, s)
		var base := verts.size()
		verts.append_array(a[Mesh.ARRAY_VERTEX])
		norms.append_array(a[Mesh.ARRAY_NORMAL])
		var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var at := idx.size()
		idx.resize(at + pi.size())
		for i in pi.size():
			idx[at + i] = base + pi[i]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := _thinned(arrays, 0.012, shadow_look())
	_shadow_meshes[id] = out
	return out


## A mesh of `arrays` whose finest level is the one that's off by `off` metres at most. (With a
## centimetre a car's shadow takes half its triangles, a pedestrian's an eighth, and it's all
## drawn again for every cascade.)
static func _thinned(arrays: Array, off: float, mat: Material) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat)
	im.generate_lods(60.0, 25.0, [])
	var lods := {}
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_size(0, l) <= off:
			arrays[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, l)
		else:
			lods[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
	im = ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, mat)
	return im.get_mesh()


## `mesh` (with other materials on some of its surfaces: `over`) with its plain colours in one go.
static func fold_mesh(mesh: Mesh, over: Array = [], lods: bool = true) -> ArrayMesh:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for s in over.size():
		if over[s] != null:
			mi.set_surface_override_material(s, over[s])
	root.add_child(mi)
	var out := merge_mesh(root, [], lods)
	root.free()
	return out


## Models often carry the same material several times over (one per part they were built
## from): equal for equal looks.
static func _same_look(m: Material) -> Variant:
	if m == null:
		return 0
	var b := m as BaseMaterial3D
	if b == null:
		return m.get_instance_id()
	var tex := ""
	for k in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_EMISSION]:
		var t := b.get_texture(k)
		tex += "%d," % (t.get_instance_id() if t != null else 0)
	return "%s|%s|%.3f|%.3f|%s|%.2f|%d|%d|%s" % [b.resource_name, b.albedo_color.to_html(), b.metallic, b.roughness,
		b.emission.to_html() if b.emission_enabled else "-", b.emission_energy_multiplier, b.transparency, b.cull_mode, tex]


## Every visible mesh under `src` (which needn't be in the tree) as one mesh in `src`'s frame:
## one surface per material, with levels of detail. `fold`: material name -> [group, roughness,
## metallic (, alpha)], for the ones whose colours can go into the vertices of one shared surface.
static func merge_mesh(src: Node3D, skip: Array = [], lods: bool = true) -> ArrayMesh:
	var groups := {}     # material id -> [material, [[arrays, transform, colour, look], ...]]
	var order: Array = []
	for node in src.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.visible or mi.name in skip:
			continue
		var xf := mi.transform
		var shown := true
		var n := mi.get_parent()
		while n != null and n != src:
			if n is Node3D:
				shown = shown and (n as Node3D).visible
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		if not shown:
			continue
		for s in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.material_override
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			_put_in(groups, order, mi.mesh, s, xf, mat)
	return _merged_of(groups, order, lods)


## The same of a list of pieces: [[mesh, which surface, where it goes, its material], ...].
static func merge_parts(list: Array, lods: bool = true, note := false) -> ArrayMesh:
	var groups := {}
	var order: Array = []
	for e in list:
		_put_in(groups, order, e[0], e[1], e[2], e[3])
	return _merged_of(groups, order, lods, note)


static func _put_in(groups: Dictionary, order: Array, mesh: Mesh, s: int, xf: Transform3D, mat: Material) -> void:
	var id: Variant = _same_look(mat)
	var tint: Variant = null
	var look := 0
	var code: Array = Skins.code(mat) if mat is BaseMaterial3D else []
	if not code.is_empty():
		id = "town%s" % code[2]
		tint = code[0]
		look = int(code[1]) & 0xFFFFFF     # (clean: it may get about, and dirt goes by the spot)
		mat = Skins.town(code[2])
	elif mat != null and mat.has_meta("town"):
		id = "town%s" % (mat == Skins.town(true))
	if not groups.has(id):
		groups[id] = [mat, []]
		order.append(id)
	groups[id][1].append([fetch(mesh, s), xf, tint, look])


static func _merged_of(groups: Dictionary, order: Array, lods: bool, note := false) -> ArrayMesh:
	var im := ImporterMesh.new()
	var all: Array = []
	for id in order:
		var mat: Material = groups[id][0]
		var parts: Array = groups[id][1]
		var want_uv := false
		var want_col := false
		var want_tan := true
		for p in parts:
			var a: Array = p[0]
			want_uv = (want_uv or a[Mesh.ARRAY_TEX_UV] != null) and p[2] == null   # (plain colours need neither)
			want_col = want_col or a[Mesh.ARRAY_COLOR] != null or p[2] != null
			want_tan = want_tan and a[Mesh.ARRAY_TANGENT] != null and p[2] == null
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var tans := PackedFloat32Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var looks := PackedInt32Array()
		var idx := PackedInt32Array()
		for p in parts:
			var a: Array = p[0]
			var xf: Transform3D = p[1]
			var base := verts.size()
			var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var count := pv.size()
			verts.append_array(xf * pv)
			var nb := xf.basis.inverse().transposed()
			var uniform := xf.basis.get_scale().is_equal_approx(Vector3.ONE)
			if a[Mesh.ARRAY_NORMAL] != null:
				var pn: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
				if not uniform:
					for i in pn.size():
						pn[i] = pn[i].normalized()
				norms.append_array(pn)
			else:
				var up := PackedVector3Array()
				up.resize(count)
				up.fill(Vector3.UP)
				norms.append_array(up)
			if want_tan:
				var pt: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
				for i in count:
					var t := (xf.basis * Vector3(pt[i * 4], pt[i * 4 + 1], pt[i * 4 + 2])).normalized()
					tans.append(t.x)
					tans.append(t.y)
					tans.append(t.z)
					tans.append(pt[i * 4 + 3])
			if want_uv:
				if a[Mesh.ARRAY_TEX_UV] != null:
					uvs.append_array(a[Mesh.ARRAY_TEX_UV])
				else:
					var z := PackedVector2Array()
					z.resize(count)
					uvs.append_array(z)
			if want_col:
				if p[2] != null:
					var c := PackedColorArray()
					c.resize(count)
					c.fill(p[2])
					cols.append_array(c)
					var l := PackedInt32Array()
					l.resize(count)
					l.fill(p[3])
					looks.append_array(l)
				elif a[Mesh.ARRAY_COLOR] != null:
					cols.append_array(a[Mesh.ARRAY_COLOR])
					if a[Mesh.ARRAY_CUSTOM0] != null:
						looks.append_array((a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array())
				else:
					var w := PackedColorArray()
					w.resize(count)
					w.fill(Color.WHITE)
					cols.append_array(w)
			var pi: PackedInt32Array
			if a[Mesh.ARRAY_INDEX] != null:
				pi = a[Mesh.ARRAY_INDEX]
			else:
				pi = PackedInt32Array(range(count))
			var flip := xf.basis.determinant() < 0.0   # a mirrored part: keep its faces facing out
			for t in range(0, pi.size() - 2, 3):
				idx.append(base + pi[t])
				idx.append(base + (pi[t + 2] if flip else pi[t + 1]))
				idx.append(base + (pi[t + 1] if flip else pi[t + 2]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		if want_tan:
			arrays[Mesh.ARRAY_TANGENT] = tans
		if want_uv:
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		if want_col:
			arrays[Mesh.ARRAY_COLOR] = cols
		if not looks.is_empty():
			arrays[Mesh.ARRAY_CUSTOM0] = looks.to_byte_array()
		arrays[Mesh.ARRAY_INDEX] = idx
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat, mat.resource_name if mat != null else "",
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		all.append(arrays)
	if lods:
		im.generate_lods(60.0, 25.0, [])
	var out := im.get_mesh()
	if note:      # (somebody's going to weld it into something bigger yet)
		_arrays[out.get_instance_id()] = all
		_kept.append(out)
	return out


## A textured surface, laid on in the world's own directions, so that boxes of any size tile nicely
## and one wall goes on where another ends (shaders/town_body.gdshaderinc).
## `tile`: how many metres one repeat of the texture covers. `more`: "grime" (how much weather and
## street it has seen: 0 indoors), "rough" (times the texture's own), "thin" (seen from both sides),
## "rides" (it's on something that moves), "own_uv" (the mesh says how it's laid on).
## In which order the solid things of a picture are drawn. The engine sorts them by what they're made of, not by how
## far away they are; so what hides a lot comes first, and what's mostly hidden, or costs a lot by the dot, last.
enum { FIRST = 0, LEAVES = 20, GRASS = 24, GROUND = 30, SIMPLE = 40, FAR_TREES = 50 }


static func surface(tex: String, tile: float = 2.0, tint: Color = Color.WHITE, more: Dictionary = {}) -> ShaderMaterial:
	var key := "%s_%s_%s_%s" % [tex, tile, tint.to_html(), "" if more.is_empty() else str(more)]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/surface_thin.gdshader" if more.has("thin") else "res://shaders/surface.gdshader")
	Skins.outfit(m)
	var sixteenths := clampf(roundf(tile * 16.0), 1.0, 255.0)     # (as finely as the merged town knows it)
	var look := {"tex": tex, "tile": sixteenths / 16.0, "tint": tint, "metal": METALLIC.get(tex, 0.0),
		"shine": SHINE.get(tex, MATTE), "rough": more.get("rough", 1.0), "grime": more.get("grime", 0.8)}
	for k in look:
		m.set_meta(k, look[k])
	m.set_shader_parameter("layer", float(Skins.layer(tex) + (64 if more.has("slabs") else 0)))
	m.set_shader_parameter("repeats", 16.0 / sixteenths)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("metal", look["metal"])
	m.set_shader_parameter("shine", look["shine"])
	m.set_shader_parameter("roughness", look["rough"])
	m.set_shader_parameter("grime", look["grime"])
	for k in ["thin", "rides", "own_uv", "slabs"]:     # (slabs: cast in pieces, for quays and the like)
		if more.has(k):
			m.set_meta(k, true)
			if k != "thin" and k != "slabs":
				m.set_shader_parameter(k, true)
	_mats[key] = m
	return m


## The same surface indoors: no rain, no street.
static func inside(tex: String, tile: float = 2.0, tint: Color = Color.WHITE) -> ShaderMaterial:
	return surface(tex, tile, tint, {"grime": 0.0})


## `m` (from surface()) for something that moves about: the texture goes along with it.
static func riding(m: Material) -> Material:
	if not m is ShaderMaterial or not m.has_meta("tex"):
		return m
	return surface(m.get_meta("tex"), m.get_meta("tile"), m.get_meta("tint"), {"rides": true, "grime": 0.15, "rough": m.get_meta("rough")})


## `m` as it's seen from both sides.
static func both_sides(m: Material) -> Material:
	if m is ShaderMaterial and m.has_meta("tex"):
		var more := {"thin": true, "grime": m.get_meta("grime"), "rough": m.get_meta("rough")}
		for k in ["rides", "own_uv"]:
			if m.has_meta(k):
				more[k] = true
		return surface(m.get_meta("tex"), m.get_meta("tile"), m.get_meta("tint"), more)
	var b: BaseMaterial3D = m.duplicate()
	b.cull_mode = BaseMaterial3D.CULL_DISABLED
	return b


const METALLIC := {"metal": 0.55, "glass": 0.35}
# How much sky the textured surfaces give back at a glance along them. Brick, tarmac, render and
# shingles hardly any: with the usual 0.5 every roof and road went pale in the distance.
const MATTE := 0.18
const SHINE := {"metal": 0.5, "glass": 0.5, "tiles": 0.5, "wood": 0.35, "bathtile": 0.5, "parquet": 0.4, "marble": 0.5, "checker": 0.45}


## What `m` is painted with (never mind the texture).
static func colour(m: Material) -> Color:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).albedo_color
	if m != null and m.has_meta("tint"):
		return m.get_meta("tint")
	return Color(0.8, 0.78, 0.74)


## The colour `m` is on the whole (its texture's average, or just its colour).
static func tone(m: Material) -> Color:
	var c := colour(m)
	if m != null and m.has_meta("tex"):
		c *= Tones.OF.get(m.get_meta("tex"), Color.WHITE) as Color
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))


## Does `m` keep light out all over, and stay where it is? (Then something plain can cast its shadow.)
static func opaque(m: Material) -> bool:
	if m is ShaderMaterial:
		return m.has_meta("tex")
	return m == null or m is BaseMaterial3D and (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED


static func flat(c: Color, rough: float = 0.7, metal: float = 0.0) -> StandardMaterial3D:
	var key := "flat_%s_%s_%s" % [c.to_html(), rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


static func glow(c: Color, energy: float = 2.0) -> StandardMaterial3D:
	var key := "glow_%s_%s" % [c.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


## A lamp's glass, or a pane over a door with the light on behind it: it glows at night only
## (by day it's just glass). set_night() switches them all.
static var _lamps: Array = []
static var _night := false

static func lamp(c: Color, energy: float = 1.6, by_day: Color = Color("#D9DEDF")) -> StandardMaterial3D:
	var key := "lamp_%s_%s_%s" % [c.to_html(), energy, by_day.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = c
	m.set_meta("lamp", [c, energy, by_day])
	_mats[key] = m
	_lamps.append(m)
	_switch(m)
	return m


static func set_night(on: bool) -> void:
	_night = on
	for m in _lamps:
		_switch(m)


static func _switch(m: StandardMaterial3D) -> void:
	var l: Array = m.get_meta("lamp")
	m.albedo_color = l[0] if _night else l[2]
	m.emission_energy_multiplier = float(l[1]) * (1.0 if _night else 0.05)


static var _round_cache: Dictionary = {}


## What a mesh's surface is made of. Asking the mesh itself means fetching it back from the card,
## which has to stop for that: so whoever makes a mesh here notes it down (see note_arrays).
static var _arrays: Dictionary = {}     # mesh id -> [its surfaces' arrays]
static var _kept: Array = []            # (those meshes: an id must not come round again)

## Before a town is built: whatever only we still hold on to from the last one can go (on the card, too). Without
## this every job left some seven thousand meshes behind.
static func tidy() -> void:
	# (what somebody else has counts for more than one that's only in a list)
	var alone: Array = [ArrayMesh.new()]
	var only_us := 0
	for m in alone:
		only_us = m.get_reference_count()
	alone.clear()
	var still: Array = []
	var gone: Array = []
	for m in _kept:
		if m.get_reference_count() > only_us:
			still.append(m)
		else:
			gone.append(m.get_instance_id())
	for id in gone:
		_arrays.erase(id)
	_kept = still
	for notes: Dictionary in [_shadow_meshes, load("res://scripts/tiles.gd")._shapes, Skins._codes]:
		for id in notes.keys():
			if not is_instance_id_valid(id):
				notes.erase(id)


static func arrays_of(mesh: Mesh, s: int) -> Array:
	var id := mesh.get_instance_id()
	if not _arrays.has(id):
		var all: Array = []
		if mesh is BoxMesh:
			all.append(_sharp_box((mesh as BoxMesh).size))
		else:
			for k in mesh.get_surface_count():
				all.append(fetch(mesh, k))
		_arrays[id] = all
		_kept.append(mesh)
	return _arrays[id][s]


## The same, but not kept if it wasn't known.
static func fetch(mesh: Mesh, s: int) -> Array:
	var id := mesh.get_instance_id()
	if _arrays.has(id):
		return _arrays[id][s]
	if mesh is BoxMesh:
		return _sharp_box((mesh as BoxMesh).size)
	if watch:
		var who := []
		for f in get_stack().slice(1, 7):
			who.append("%s:%d" % [String(f["source"]).get_file().trim_suffix(".gd"), f["line"]])
		print("READ BACK %s [%s] from %s" % [mesh.resource_path if mesh.resource_path != "" else mesh.get_class(), mesh.surface_get_name(s) if mesh is ArrayMesh else "", " < ".join(who)])
	return mesh.surface_get_arrays(s)


static var watch := false      # (tests: say so whenever something has to be fetched from the card)


static func note_arrays(mesh: Mesh, arrays: Array) -> void:
	_arrays[mesh.get_instance_id()] = [arrays]
	_kept.append(mesh)


static func _sharp_box(size: Vector3) -> Array:
	return _bevelled(size * 0.5, 0.0)


## A box of half size `h` whose edges and corners are cut off at `r`. The normals stay the faces',
## so across a cut edge the light turns the corner softly: it looks rounded, with 44 triangles
## (12 if there's nothing to cut off).
static func _bevelled(h: Vector3, r: float) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	# four corners a face: which = face * 4 + (u > 0) + 2 * (v > 0)
	for n in 3:
		var ua := (n + 1) % 3
		var va := (n + 2) % 3
		for sgn: float in [-1.0, 1.0]:
			var fn := Vector3.ZERO
			fn[n] = sgn
			var base := verts.size()
			for k in 4:
				var v := Vector3.ZERO
				v[n] = sgn * h[n]
				v[ua] = (h[ua] - r) * (1.0 if k & 1 else -1.0)
				v[va] = (h[va] - r) * (1.0 if k & 2 else -1.0)
				verts.append(v)
				norms.append(fn)
				uvs.append(Vector2(v[ua], v[va]))
			_quad(idx, verts, base, base + 1, base + 3, base + 2)
	if r > 0.0:
		var face := func(n: int, s: Vector3) -> int:
			var ua := (n + 1) % 3
			var va := (n + 2) % 3
			return (n * 2 + (1 if s[n] > 0.0 else 0)) * 4 + (1 if s[ua] > 0.0 else 0) + (2 if s[va] > 0.0 else 0)
		# the twelve edges: along `e`, between the faces of the other two axes
		for e in 3:
			var p := (e + 1) % 3
			var q := (e + 2) % 3
			for k in 4:
				var s := Vector3.ONE
				s[p] = 1.0 if k & 1 else -1.0
				s[q] = 1.0 if k & 2 else -1.0
				var a := s
				a[e] = -1.0
				var b := s
				b[e] = 1.0
				_quad(idx, verts, face.call(p, a), face.call(p, b), face.call(q, b), face.call(q, a))
		for k in 8:
			var s := Vector3(1.0 if k & 1 else -1.0, 1.0 if k & 2 else -1.0, 1.0 if k & 4 else -1.0)
			_tri(idx, verts, face.call(0, s), face.call(1, s), face.call(2, s))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


## (whichever way round has it facing out: the middle of these boxes is the middle of the world)
static func _tri(idx: PackedInt32Array, v: PackedVector3Array, a: int, b: int, c: int) -> void:
	if (v[b] - v[a]).cross(v[c] - v[a]).dot(v[a] + v[b] + v[c]) > 0.0:
		var t := b
		b = c
		c = t
	idx.append(a)
	idx.append(b)
	idx.append(c)


static func _quad(idx: PackedInt32Array, v: PackedVector3Array, a: int, b: int, c: int, d: int) -> void:
	_tri(idx, v, a, b, c)
	_tri(idx, v, a, c, d)


## A box with softly rounded edges and corners (radius `r`), so nothing looks like a raw cube.
## `seg` 1: the edges are just cut off, which looks nearly the same for a tenth of the triangles.
static func rounded_box(size: Vector3, r: float, seg: int = 1) -> Mesh:
	var key := "%.3f_%.3f_%.3f_%.3f_%d" % [size.x, size.y, size.z, r, seg]
	if _round_cache.has(key):
		return _round_cache[key]
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
	if seg <= 1:
		var arr := _bevelled(h, r)
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.set_meta("box", [size, r])
		note_arrays(out, arr)
		_round_cache[key] = out
		return out
	var lists: Array = []
	for a in 3:
		var l: Array = [-h[a]]
		for k in range(1, seg + 1):
			l.append(-h[a] + r * k / float(seg))
		for k in range(seg, -1, -1):
			l.append(h[a] - r * k / float(seg))
		lists.append(l)
	var inner := h - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for n in 3:
		var ua := (n + 1) % 3
		var va := (n + 2) % 3
		for sgn in [-1.0, 1.0]:
			var fn := Vector3.ZERO
			fn[n] = sgn
			var lu: Array = lists[ua]
			var lv: Array = lists[va]
			for j in lv.size():
				for i in lu.size():
					var v := Vector3.ZERO
					v[n] = sgn * h[n]
					v[ua] = lu[i]
					v[va] = lv[j]
					var c := v.clamp(-inner, inner)
					var d := v - c
					var nrm := fn
					var pos := v
					if d.length() > 0.00001:
						nrm = d.normalized()
						pos = c + nrm * r
					st.set_normal(nrm)
					st.set_uv(Vector2(lu[i], lv[j]))
					st.add_vertex(pos)
			var w: int = lu.size()
			for j in lv.size() - 1:
				for i in w - 1:
					var a0 := base + j * w + i
					var a1 := a0 + 1
					var b0 := a0 + w
					var b1 := b0 + 1
					# Godot front faces are clockwise as seen from outside
					if sgn > 0:
						st.add_index(a0); st.add_index(b0); st.add_index(a1)
						st.add_index(a1); st.add_index(b0); st.add_index(b1)
					else:
						st.add_index(a0); st.add_index(a1); st.add_index(b0)
						st.add_index(a1); st.add_index(b1); st.add_index(b0)
			base += lu.size() * lv.size()
	st.generate_tangents()
	var mesh := st.commit()
	mesh.set_meta("box", [size, r])
	_round_cache[key] = mesh
	return mesh


## A rounded box with its middle taken out (a plinth round a building): one mesh, four sides
## `wall` thick. A solid one would show its top inside any room broken into the building.
static func ring_box(parent: Node, pos: Vector3, size: Vector3, wall: float, m: Material) -> MeshInstance3D:
	var key := "ring_%.3f_%.3f_%.3f_%.3f" % [size.x, size.y, size.z, wall]
	var mesh: Mesh = _round_cache.get(key)
	if mesh == null:
		var st := SurfaceTool.new()
		var r := clampf(minf(wall, size.y) * 0.3, 0.015, 0.09)
		var fb := rounded_box(Vector3(size.x, size.y, wall), r)
		var lr := rounded_box(Vector3(wall, size.y, size.z - wall * 2.0 + 0.04), r)
		for k in 4:
			var at := Vector3(0, 0, (size.z - wall) * 0.5) if k < 2 else Vector3((size.x - wall) * 0.5, 0, 0)
			st.append_from(fb if k < 2 else lr, 0, Transform3D(Basis(), at if k % 2 == 0 else -at))
		mesh = st.commit()
		_round_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## `r`: the radius of its edges (by itself it follows the size; 0 is sharp, for pieces of one wall).
static func mesh_box(parent: Node, pos: Vector3, size: Vector3, m: Material, b: Basis = Basis(), r: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var smallest := minf(size.x, minf(size.y, size.z))
	if smallest >= 0.04 and r != 0.0:
		mi.mesh = rounded_box(size, r if r > 0.0 else clampf(smallest * 0.3, 0.015, 0.09))
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
	mi.material_override = m
	mi.transform = Transform3D(b, pos)
	parent.add_child(mi)
	return mi


static func shape_box(body: Node, pos: Vector3, size: Vector3, b: Basis = Basis()) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = Transform3D(b, pos)
	body.add_child(cs)
	return cs


## A static, visible box (walls, floors, steps).
static func solid(parent: Node, pos: Vector3, size: Vector3, m: Material, b: Basis = Basis(), visible: bool = true, r: float = -1.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.transform = Transform3D(b, pos)
	shape_box(sb, Vector3.ZERO, size)
	if visible and m != null:
		mesh_box(sb, Vector3.ZERO, size, m, Basis(), r)
	parent.add_child(sb)
	return sb


## Static box spanning from corner a to corner b (min/max), handy for room shells.
static func block(parent: Node, a: Vector3, b: Vector3, m: Material, r: float = -1.0) -> StaticBody3D:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	return solid(parent, (lo + hi) * 0.5, hi - lo, m, Basis(), true, r)


static func label(parent: Node, pos: Vector3, text: String, font_size: int = 48, c: Color = Color.WHITE, billboard: bool = true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://scripts/ui.gd").label_font()
	l.font_size = font_size
	l.outline_size = int(font_size / 4.0)
	l.modulate = c
	l.outline_modulate = Color(0.08, 0.1, 0.15)
	l.pixel_size = 0.005
	l.position = pos
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		l.double_sided = false   # (lettering on a wall or a board: no mirror writing from behind)
	parent.add_child(l)
	return l


## Recolors every surface of a model whose material is named `mat_name`.
static func recolor(root: Node, mat_name: String, c: Color) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var sm := mesh.surface_get_material(i)
			if sm != null and sm.resource_name == mat_name:
				var copy: StandardMaterial3D = sm.duplicate()
				copy.albedo_color = c
				mi.set_surface_override_material(i, copy)


static func set_shadows(root: Node, on: bool) -> void:
	for gi in root.find_children("*", "GeometryInstance3D", true, false):
		if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			gi.visible = on   # (a shadow twin)
			continue
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Online: a guest's copy of something the host moves goes exactly where it's put. (The axes a body
## is locked on stay locked when it's kinematic, too: the guests' train stood skew across the
## rails, and Karen never turned round.)
static func follow(b: RigidBody3D) -> void:
	b.freeze = true
	b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	for axis in [PhysicsServer3D.BODY_AXIS_LINEAR_X, PhysicsServer3D.BODY_AXIS_LINEAR_Y, PhysicsServer3D.BODY_AXIS_LINEAR_Z,
			PhysicsServer3D.BODY_AXIS_ANGULAR_X, PhysicsServer3D.BODY_AXIS_ANGULAR_Y, PhysicsServer3D.BODY_AXIS_ANGULAR_Z]:
		b.set_axis_lock(axis, false)


## Something the physics moves, 60 times a second: it's drawn in between as well, so it glides on
## a screen that shows 144 pictures a second. Call it once the thing is where it belongs. What's
## inside goes along with it; a part that's animated every frame (a wheel) is its own business.
static func smooth(b: Node3D) -> void:
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for ch in b.get_children():
		if ch is Node3D and ch.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_INHERIT:
			ch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if b.is_inside_tree():
		b.reset_physics_interpolation()


## Where something is on the screen right now (its global_transform is where the last step of the
## physics left it: up to half a metre further on, in a fast car).
static func shown(n: Node3D) -> Transform3D:
	return n.get_global_transform_interpolated()


## Camera3D.unproject_position() with the camera where it really is this frame.
static func on_screen(cam: Camera3D, p: Vector3) -> Vector2:
	return cam.unproject_position(cam.global_transform * shown(cam).affine_inverse() * p)
