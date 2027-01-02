## Bits flying about after something breaks: a hundred pieces of glass or brick in one draw, and
## nothing for the processor to do (shaders/burst.gdshader works out where each one is). Nobody
## can touch them; the few big pieces you can kick are real bodies (fx.gd, shell.gd).
extends MultiMeshInstance3D

const Art = preload("res://scripts/art.gd")
const SHADER = preload("res://shaders/burst.gdshader")
const MOST := 26

static var _all: Array = []
static var _meshes := {}
static var _mats := {}

var age := 0.0
var life := 16.0


static func reset() -> void:
	_all.clear()


## Throws pieces of `kind` ("glass", "brick", "chunk", "wood"): each is [where, basis (with its
## size), velocity, turns per second * 6.28, colour, how thick it is]. `floor_y`: where they land.
static func throw(parent: Node, kind: String, pieces: Array, floor_y: float, skin: Texture2D = null, secs: float = 16.0) -> void:
	if parent == null or not parent.is_inside_tree() or pieces.is_empty():
		return
	var b = new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mesh(kind)
	mm.instance_count = pieces.size()
	var mid := Vector3.ZERO
	for e in pieces:
		mid += e[0]
	mid /= pieces.size()
	for i in pieces.size():
		var e: Array = pieces[i]
		mm.set_instance_transform(i, Transform3D(e[1], (e[0] as Vector3) - mid))
		var v: Vector3 = e[2]
		mm.set_instance_custom_data(i, Color(v.x, v.y, v.z, e[3]))
		var c: Color = e[4]
		mm.set_instance_color(i, Color(c.r, c.g, c.b, clampf(float(e[5]) * 2.0, 0.0, 1.0)))
	b.multimesh = mm
	b.material_override = _mat(kind, floor_y, skin)
	# (out of an upper floor they've a long way down)
	var fall := maxf(mid.y - floor_y, 7.0) + 1.0
	b.custom_aabb = AABB(Vector3(-14, -fall, -14), Vector3(28, fall + 10.0, 28))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visibility_range_end = maxf(90.0, fall * 4.0)
	b.life = secs
	parent.add_child(b)
	b.global_position = mid
	b.set_instance_shader_parameter("life", secs)
	b.set_instance_shader_parameter("age", 0.0)
	_all.append(b)
	while _all.size() > MOST:
		var old = _all.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func _process(delta: float) -> void:
	age += delta
	if age > life:
		_all.erase(self)
		queue_free()
		return
	if age < 6.0 or age > life - 1.4:
		set_instance_shader_parameter("age", age)


static func _mesh(kind: String) -> Mesh:
	if not kind in ["glass", "brick", "wood"]:
		kind = "chunk"
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		"glass":
			# a flat splinter with five corners (each piece stretches it its own way)
			m = _slab_of(PackedVector2Array([Vector2(-0.5, -0.32), Vector2(0.12, -0.5), Vector2(0.5, -0.05), Vector2(0.2, 0.5), Vector2(-0.38, 0.22)]), 0.5)
		"brick":
			var b := Art.rounded_box(Vector3(1, 1, 1), 0.07, 1)
			m = b
		"wood":
			m = _slab_of(PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.38, -0.5), Vector2(0.5, 0.2), Vector2(0.3, 0.5), Vector2(-0.42, 0.44)]), 0.5)
		_:
			# a lump: a ball knocked about
			var vs := PackedVector3Array()
			var ix := PackedInt32Array()
			for j in 5:
				for i in 7:
					var up := PI * j / 4.0
					vs.append(Vector3(sin(TAU * i / 6.0) * sin(up), cos(up), cos(TAU * i / 6.0) * sin(up)) * 0.5)
					if j > 0 and i > 0:
						var k := j * 7 + i
						if j > 1:
							ix.append_array([k - 8, k - 7, k - 1])
						if j < 4:
							ix.append_array([k - 7, k, k - 1])
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
			for i in ix:
				var v := vs[i]
				var q := (v * 40.0).round()
				var k := 0.78 + 0.34 * fposmod(sin(q.x * 12.9 + q.y * 78.2 + q.z * 37.7) * 4375.5, 1.0)
				st.add_vertex(v * k)
			st.generate_normals()
			m = st.commit()
	_meshes[kind] = m
	return m


## A flat piece with outline `p`, lying down, `t` thick either way.
static func _slab_of(p: PackedVector2Array, t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := p.size()
	for i in range(1, n - 1):
		for v in [p[0], p[i], p[i + 1]]:
			st.add_vertex(Vector3(v.x, t, v.y))
		for v in [p[0], p[i + 1], p[i]]:
			st.add_vertex(Vector3(v.x, -t, v.y))
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		for v in [Vector3(a.x, t, a.y), Vector3(a.x, -t, a.y), Vector3(b.x, -t, b.y), Vector3(a.x, t, a.y), Vector3(b.x, -t, b.y), Vector3(b.x, t, b.y)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _mat(kind: String, floor_y: float, skin: Texture2D) -> ShaderMaterial:
	var key := "%s|%.2f|%d" % [kind, floor_y, skin.get_instance_id() if skin != null else 0]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("floor_y", floor_y)
	if skin != null:
		m.set_shader_parameter("skin", skin)
	match kind:
		"glass":
			m.set_shader_parameter("rough", 0.06)
			m.set_shader_parameter("shine", 1.0)
			m.set_shader_parameter("see", 0.62)
			m.set_shader_parameter("bounce", 0.2)
		"wood":
			m.set_shader_parameter("rough", 0.8)
			m.set_shader_parameter("bounce", 0.32)
		_:
			m.set_shader_parameter("rough", 0.95)
			m.set_shader_parameter("shine", 0.2)
	_mats[key] = m
	return m


# ------------------------------------------------------------------ what gets thrown

## The pane at `xf` (its middle; x across, y up, z out), `size` big, goes to pieces.
static func glass(parent: Node, xf: Transform3D, size: Vector2, vel: Vector3, floor_y: float = 0.03) -> void:
	var area := size.x * size.y
	var n := int(clampf(area * 34.0, 14.0, 130.0))
	var ps: Array = []
	var b := xf.basis.orthonormalized()
	for i in n:
		var p := xf * Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(-0.5, 0.5) * size.y, 0)
		var s := lerpf(0.035, 0.2, pow(randf(), 2.2))
		var q := b * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, randf() * TAU)
		var v := vel * randf_range(0.12, 0.62) + Vector3(randf_range(-0.9, 0.9), randf_range(-0.4, 1.7), randf_range(-0.9, 0.9)) + b.z * randf_range(-0.8, 0.8)
		ps.append([p, q.scaled_local(Vector3(s * randf_range(0.6, 1.5), 0.006, s)), v, randf_range(-9.0, 9.0),
			Color(0.78, 0.92, 0.97).lerp(Color.WHITE, randf() * 0.7), 0.006])
	throw(parent, "glass", ps, floor_y, null, 26.0)
