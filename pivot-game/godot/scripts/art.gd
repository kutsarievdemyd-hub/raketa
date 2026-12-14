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
	m.albedo_texture = load("res://assets/textures/%s_albedo.png" % tex)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s_normal.png" % tex)
	m.normal_scale = 0.8
	m.roughness_texture = load("res://assets/textures/%s_rough.png" % tex)
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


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
	l.font = load("res://scripts/ui.gd").bold()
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
