## Materials, models and geometry helpers.
extends RefCounted

static var _mats: Dictionary = {}
static var _scenes: Dictionary = {}


static func model(name: String) -> Node3D:
	if not _scenes.has(name):
		_scenes[name] = load("res://assets/models/%s.glb" % name)
	var ps: PackedScene = _scenes[name]
	return ps.instantiate()


## Textured material with world-space triplanar mapping, so boxes of any size tile nicely.
## `tile` = how many meters one texture repeat covers.
static func surface(tex: String, tile: float = 2.0, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [tex, tile, tint.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.set_meta("tex", tex)
	_load_maps(m)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_scale = 0.8
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0  # no smeared mix of two projections on slanted faces
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.metallic = METALLIC.get(tex, 0.0)
	_mats[key] = m
	return m


const METALLIC := {"metal": 0.55, "glass": 0.35}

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


static func mesh_box(parent: Node, pos: Vector3, size: Vector3, m: Material, b: Basis = Basis()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var smallest := minf(size.x, minf(size.y, size.z))
	if smallest >= 0.04:
		mi.mesh = rounded_box(size, clampf(smallest * 0.3, 0.015, 0.09))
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
static func solid(parent: Node, pos: Vector3, size: Vector3, m: Material, b: Basis = Basis(), visible: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.transform = Transform3D(b, pos)
	shape_box(sb, Vector3.ZERO, size)
	if visible and m != null:
		mesh_box(sb, Vector3.ZERO, size, m)
	parent.add_child(sb)
	return sb


## Static box spanning from corner a to corner b (min/max), handy for room shells.
static func block(parent: Node, a: Vector3, b: Vector3, m: Material) -> StaticBody3D:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	return solid(parent, (lo + hi) * 0.5, hi - lo, m)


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
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
