## Materials, models and geometry helpers.
extends RefCounted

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


## Street things whose parts never move on their own. The city puts thousands of them down,
## and a bench from Blender is a dozen meshes: drawn as they come, that's a dozen draw calls
## (and as many shadow ones) per bench. `prop()` gives the same look as one mesh with one
## surface per material, plus levels of detail for the far ones.
## NOT here: anything whose parts something looks up by name (cars, bicycles, the truck...).
const MERGED := {
	"tree": 1, "bench": 1, "shop_awning": 1, "mailbox_blue": 1, "trash_can": 1, "news_box": 1,
	"pallet_boxes": 1, "picket_fence": 1, "trash_bags": 1, "hydrant": 1, "shopping_cart": 1,
	"bus_stop": 1, "gnome": 1, "water_tank": 1, "barrier": 1, "dumpster": 1, "porta_potty": 1,
	"ac_unit": 1, "cone": 1, "gas_pump": 1, "cement_mixer": 1, "soccer_goal": 1, "pigeon": 1,
	"fountain": 1, "street_lamp": 1, "traffic_light": 1, "stroller": 1, "plant": 1, "flamingo": 1,
	"oil_drum": 1, "tyre_stack": 1, "parcels": 1, "pizza_boxes": 1, "suitcase": 1, "umbrella_stand": 1,
	"container_blue": 1, "container_green": 1, "container_orange": 1, "container_red": 1,
	"cactus": 1, "vending_machine": 1, "school_bus": 1, "forklift": 1, "excavator": 1,
	"crane": 1, "piano": 1, "couch": 1, "lamp": 1, "drum": 1, "coffee_table": 1, "coat_rack": 1,
	"cat_tree": 1, "box": 1,
}
static var _merged: Dictionary = {}


## `name`'s model as one mesh (see MERGED); anything else comes back as the plain model.
static func prop(name: String) -> Node3D:
	if not MERGED.has(name):
		return model(name)
	var e: Array = _merged.get(name, [])
	if e.is_empty():
		var src := model(name)
		e = [merge_mesh(src), src.transform]
		src.free()
		_merged[name] = e
	var root := Node3D.new()
	root.name = name
	root.transform = e[1]
	add_merged(root, e[0])
	return root


static var _folded: Dictionary = {}

## `name`'s model as one mesh of at most three surfaces (matt, shiny, metal) with the colours in
## its vertices: for things of plain colours whose parts never move on their own. (A pedestrian
## from Blender is a dozen meshes, a client with a pearl necklace is twenty-seven.)
static func folded(name: String) -> Node3D:
	var e: Array = _folded.get(name, [])
	if e.is_empty():
		var src := model(name)
		var fold := {}
		for g in src.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (g as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				var b := mesh.surface_get_material(s) as BaseMaterial3D
				if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.emission_enabled \
						or b.albedo_texture != null or b.normal_texture != null:
					continue
				if b.metallic >= 0.5:
					fold[b.resource_name] = ["FoldMetal", 0.3, 0.8]
				elif b.roughness < 0.45:
					fold[b.resource_name] = ["FoldShiny", 0.3, 0.0]
				else:
					fold[b.resource_name] = ["FoldMatt", 0.65, 0.0]
		var cols: Array = []
		for g in src.find_children("*", "MeshInstance3D", true, false):
			for s in (g as MeshInstance3D).mesh.get_surface_count():
				var b := (g as MeshInstance3D).mesh.surface_get_material(s) as BaseMaterial3D
				if b != null and not cols.has(b.albedo_color):
					cols.append(b.albedo_color)
		e = [merge_mesh(src, [], fold), src.transform, cols]
		src.free()
		_folded[name] = e
	var root := Node3D.new()
	root.name = name
	root.transform = e[1]
	root.set_meta("cols", e[2])   # (what flies off it when it breaks: its materials are white)
	add_merged(root, e[0])
	return root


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


## What the lamps indoors cast shadows of: the walk-up, and whatever goes in and out of it.
## (They'd draw half the town otherwise: all its balconies are one multimesh.)
const INDOORS := 1 << 2

static func indoors(root: Node) -> void:
	for gi in root.find_children("*", "GeometryInstance3D", true, false):
		gi.layers |= INDOORS
	if root is GeometryInstance3D:
		root.layers |= INDOORS


static var _whole: Dictionary = {}   # model name -> its shadow in one piece

## `root` (a copy of model `name` that keeps its parts) casts one shadow, not one per part.
static func one_shadow(root: Node3D, name: String) -> void:
	if not _whole.has(name):
		_whole[name] = shadow_mesh(merge_mesh(root, [], {}, false))
	set_shadows(root, false)
	var sh := MeshInstance3D.new()
	sh.name = "Shadow"
	sh.mesh = _whole[name]
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sh.lod_bias = 0.5
	sh.set_meta("no_dent", true)
	root.add_child(sh)


## Shadow-only meshes, one surface each, of everything in `parts`: [[mesh, transform], ...].
## `wall`: with the walls' material, so the holes knocked into those let the light through.
## `off`: how far (m) it may stray from the real thing.
static func shadow_of(parts: Array, wall: bool, off: float) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for p in parts:
		var mesh: Mesh = p[0]
		var xf: Transform3D = p[1]
		var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
		var flip := xf.basis.determinant() < 0.0
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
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
	if _shadow_mat == null:
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = _thinned(arrays, off, _shadow_mat)
	mi.material_override = holed(_shadow_mat) if wall else _shadow_mat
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
		var a := mesh.surface_get_arrays(s)
		var base := verts.size()
		verts.append_array(a[Mesh.ARRAY_VERTEX])
		norms.append_array(a[Mesh.ARRAY_NORMAL])
		var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var at := idx.size()
		idx.resize(at + pi.size())
		for i in pi.size():
			idx[at + i] = base + pi[i]
	if _shadow_mat == null:
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED  # (as the models': thin things cast from both sides)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := _thinned(arrays, 0.012, _shadow_mat)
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


static var _fold_mats: Dictionary = {}

## A material shared by several of a model's (see merge_mesh's `fold`): their colours go into
## the vertices, only how shiny it is is shared.
static func _fold_mat(group: String, rough: float, metal: float) -> StandardMaterial3D:
	if not _fold_mats.has(group):
		var m := StandardMaterial3D.new()
		m.resource_name = group
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = rough
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_fold_mats[group] = m
	return _fold_mats[group]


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
static func merge_mesh(src: Node3D, skip: Array = [], fold: Dictionary = {}, lods: bool = true) -> ArrayMesh:
	var groups := {}     # material id (or fold group) -> [material, [[arrays, transform, colour], ...]]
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
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.material_override
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var id: Variant = _same_look(mat)
			var tint: Variant = null
			if mat != null and fold.has(mat.resource_name) and mat is BaseMaterial3D:
				var f: Array = fold[mat.resource_name]
				id = f[0]
				tint = (mat as BaseMaterial3D).albedo_color
				if f.size() > 3:
					tint.a = f[3]
				mat = _fold_mat(f[0], f[1], f[2])
			if not groups.has(id):
				groups[id] = [mat, []]
				order.append(id)
			groups[id][1].append([mi.mesh.surface_get_arrays(s), xf, tint])
	var im := ImporterMesh.new()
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
				elif a[Mesh.ARRAY_COLOR] != null:
					cols.append_array(a[Mesh.ARRAY_COLOR])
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
		arrays[Mesh.ARRAY_INDEX] = idx
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat, mat.resource_name if mat != null else "")
	if lods:
		im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()


## Textured material with world-space triplanar mapping, so boxes of any size tile nicely.
## `tile` = how many meters one texture repeat covers.
static func surface(tex: String, tile: float = 2.0, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [tex, tile, tint.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.set_meta("tex", tex)
	_load_maps(m)
	m.albedo_color = tint * TONE.get(tex, Color.WHITE)
	m.normal_enabled = true
	m.normal_scale = 0.8
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0  # no smeared mix of two projections on slanted faces
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.metallic = METALLIC.get(tex, 0.0)
	m.metallic_specular = SHINE.get(tex, MATTE)
	_mats[key] = m
	return m


const METALLIC := {"metal": 0.55, "glass": 0.35}
# The tarmac's stones are warm and so is the sun: together a road looked like a dirt track, and in
# the shade it was all but black.
const TONE := {"asphalt": Color(1.43, 1.5, 1.6)}
# How much sky the textured surfaces give back at a glance along them. Brick, tarmac, render and
# shingles hardly any: with the usual 0.5 every roof and road went pale in the distance.
const MATTE := 0.18
const SHINE := {"metal": 0.5, "glass": 0.5, "tiles": 0.5, "wood": 0.35, "bathtile": 0.5, "parquet": 0.4, "marble": 0.5, "checker": 0.45}

## The 2048 maps, or the 1024 ones in textures/lo (Settings > Graphics > Low).
static var _lo_tex := false


static func tex_path(tex: String, kind: String) -> String:
	return "res://assets/textures/%s%s_%s.jpg" % ["lo/" if _lo_tex else "", tex, kind]


static func _load_maps(m: StandardMaterial3D) -> void:
	var tex: String = m.get_meta("tex")
	m.albedo_texture = load(tex_path(tex, "albedo"))
	m.normal_texture = load(tex_path(tex, "normal"))
	m.roughness_texture = load(tex_path(tex, "rough"))


## Switches every textured material (and its copy that can have holes) to the small or
## the big maps. Called when the graphics setting changes.
static func set_texture_quality(lo: bool) -> void:
	if lo == _lo_tex:
		return
	_lo_tex = lo
	for m in _mats.values():
		if m is StandardMaterial3D and m.has_meta("tex"):
			_load_maps(m)
	for h in _holed.values():
		var sm: Material = h.get_meta("solid", null)
		if sm is StandardMaterial3D and sm.has_meta("tex") and sm.albedo_texture != null:
			h.set_shader_parameter("albedo_tex", sm.albedo_texture)
			h.set_shader_parameter("normal_tex", sm.normal_texture)
			h.set_shader_parameter("rough_tex", sm.roughness_texture)


# ------------------------------------------------------------ holes in walls
# Materials that can have holes knocked into them (the truck went through the wall).
# They all share the same list of holes: set_holes() updates every one of them.
static var _holed: Dictionary = {}     # original material's instance id -> holed copy
static var _hole_mats: Array = []      # every material that takes the hole list
static var _holes: Array = []          # [centre on the wall, outward normal, radius, depth]
static var _wall_shader: Shader
const MAX_HOLES := 16


## The same look as `m` (a flat colour or world-triplanar textures, maybe glowing), but it
## can have holes knocked into it. One copy per material, so batching still works.
static func holed(m: Material) -> Material:
	if m == null:
		return null
	if m is ShaderMaterial:
		register_holed(m)
		return m
	var id := m.get_instance_id()
	if _holed.has(id):
		return _holed[id]
	var sm := m as StandardMaterial3D
	if sm == null:
		return m
	if _wall_shader == null:
		_wall_shader = load("res://shaders/wall.gdshader")
	var h := ShaderMaterial.new()
	h.shader = _wall_shader
	h.resource_name = sm.resource_name
	var tex := sm.albedo_texture != null
	h.set_shader_parameter("textured", tex)
	h.set_shader_parameter("tint", sm.albedo_color)
	h.set_shader_parameter("roughness", sm.roughness)
	h.set_shader_parameter("metallic", sm.metallic)
	h.set_shader_parameter("shine", sm.metallic_specular)
	if tex:
		h.set_shader_parameter("albedo_tex", sm.albedo_texture)
		h.set_shader_parameter("normal_tex", sm.normal_texture)
		h.set_shader_parameter("rough_tex", sm.roughness_texture)
		h.set_shader_parameter("normal_scale", sm.normal_scale)
		h.set_shader_parameter("tile", 1.0 / maxf(sm.uv1_scale.x, 0.001))
	if sm.emission_enabled:
		h.set_shader_parameter("emission", sm.emission)
		h.set_shader_parameter("emission_energy", sm.emission_energy_multiplier)
	h.set_meta("solid", sm)  # the plain version: for chunks of rubble (they must not vanish)
	_holed[id] = h
	register_holed(h)
	return h


## The plain material behind a holed one (or the material itself).
static func solid_of(m: Material) -> Material:
	if m != null and m.has_meta("solid"):
		return m.get_meta("solid")
	return m


static func register_holed(m: ShaderMaterial) -> void:
	if not _hole_mats.has(m):
		_hole_mats.append(m)
		_apply_holes(m)


static func set_holes(list: Array) -> void:
	_holes = list.slice(maxi(0, list.size() - MAX_HOLES))
	for m in _hole_mats:
		_apply_holes(m)


static func clear_holes() -> void:
	set_holes([])


static func _apply_holes(m: ShaderMaterial) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MAX_HOLES)
	b.resize(MAX_HOLES)
	for i in _holes.size():
		var h: Array = _holes[i]
		var c: Vector3 = h[0]
		var n: Vector3 = h[1]
		a[i] = Vector4(c.x, c.y, c.z, h[2])
		b[i] = Vector4(n.x, n.y, n.z, h[3])
	m.set_shader_parameter("holes", a)
	m.set_shader_parameter("hole_n", b)
	m.set_shader_parameter("hole_count", _holes.size())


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
	var h: ShaderMaterial = _holed.get(m.get_instance_id())
	if h != null:
		h.set_shader_parameter("tint", m.albedo_color)
		h.set_shader_parameter("emission_energy", m.emission_energy_multiplier)


static var _round_cache: Dictionary = {}


## A box with softly rounded edges and corners (radius `r`), so nothing looks like a raw cube.
static func rounded_box(size: Vector3, r: float, seg: int = 3) -> Mesh:
	var key := "%.3f_%.3f_%.3f_%.3f_%d" % [size.x, size.y, size.z, r, seg]
	if _round_cache.has(key):
		return _round_cache[key]
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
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
