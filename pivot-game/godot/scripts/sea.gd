## The sheet of water that goes along with the camera. Where its shores are it knows from a picture
## (assets/textures/coast.res, made by tools/make_isles.py and isle_bake.gd whenever land moves): how
## far it is to the waterline, whether that's a beach, how deep it is, whether it's a lake.
extends RefCounted

const COAST := "res://assets/textures/coast.res"
const FAR := 15000.0

static var _sheet: ArrayMesh = null
static var last: ShaderMaterial = null      # (wake.gd lies on the same waves)


## Open boats: half as wide and half as long as what's inside the hull, how blunt the bow is and the stern.
const INSIDE := {"bt_speed": Vector4(0.90, 2.62, 2.2, 30.0), "bt_tub": Vector4(0.44, 0.92, 2.2, 2.2), "bt_swan": Vector4(0.74, 1.38, 2.0, 12.0),
	"fv_skiff_a": Vector4(0.74, 2.1, 2.2, 14.0), "fv_skiff_b": Vector4(0.74, 2.1, 2.2, 14.0), "fv_skiff_c": Vector4(0.74, 2.1, 2.2, 14.0)}
const HULLS := 8
const NEAR := 90.0
static var _open: Array = []                # [the node that floats there, its INSIDE]
static var _shown := 0


## `node` is an open boat of that kind: the sea keeps out of it from now on.
static func keep_out(node: Node3D, kind: String) -> void:
	if INSIDE.has(kind):
		_open.append([node, INSIDE[kind]])


## Every frame: the nearest open boats to the eye (deep.gd).
static func tend(eye: Vector3) -> void:
	if last == null:
		return
	last.set_shader_parameter("eye", eye)
	var near: Array = []
	var stale := false
	for e: Array in _open:
		if not is_instance_valid(e[0]):
			stale = true
			continue
		var n: Node3D = e[0]
		if not n.is_visible_in_tree():
			continue
		var d := n.global_position.distance_squared_to(eye)
		if d < NEAR * NEAR:
			near.append([d, n, e[1]])
	if stale:
		_open = _open.filter(func(e: Array) -> bool: return is_instance_valid(e[0]))
	if near.is_empty() and _shown == 0:
		return
	if near.size() > HULLS:
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		near.resize(HULLS)
	var at := PackedVector4Array()
	var is_ := PackedVector4Array()
	for e: Array in near:
		var xf := (e[1] as Node3D).get_global_transform_interpolated()
		var back := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
		at.append(Vector4(xf.origin.x, xf.origin.z, back.x, back.y))
		is_.append(e[2])
	at.resize(HULLS)
	is_.resize(HULLS)
	_shown = near.size()
	last.set_shader_parameter("hull_at", at)
	last.set_shader_parameter("hull_is", is_)
	last.set_shader_parameter("hulls", _shown)


static func material(chart: Image) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var box: Rect2 = chart.get_meta("box")
	m.shader = load("res://shaders/water.gdshader")
	# (after everything else: it goes on under the town and beyond the horizon, and whatever stands in
	# front of it must have been drawn by then, or all of it gets worked out for nothing)
	m.render_priority = 100
	m.set_shader_parameter("waves", load("res://assets/textures/waves.png"))
	m.set_shader_parameter("foam", load("res://assets/textures/foam.png"))
	m.set_shader_parameter("coast", ImageTexture.create_from_image(chart))
	m.set_shader_parameter("coast_box", Vector4(box.position.x, box.position.y, box.size.x, box.size.y))
	last = m
	return m


## The sheet: rings round the camera, close together near it, out past the horizon.
static func sheet(m: Material) -> MeshInstance3D:
	if _sheet == null:
		var spokes := 144
		var pts := PackedVector3Array([Vector3.ZERO])
		var ix := PackedInt32Array()
		var r := 0.7
		var rings := 0
		while true:
			for k in spokes:
				# (every other ring half a step on: the triangles stay even)
				var a := TAU * (k + (0.5 if rings % 2 == 1 else 0.0)) / spokes
				pts.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
			rings += 1
			if r >= FAR:
				break
			r = minf(FAR, r + clampf(r * 0.045, 0.55, 1e9) if r < 220.0 else r * 1.25)
		for k in spokes:
			ix.append_array([0, 1 + k, 1 + (k + 1) % spokes])
		for j in rings - 1:
			var a := 1 + j * spokes
			var b := a + spokes
			for k in spokes:
				var k2 := (k + 1) % spokes
				if j % 2 == 0:
					ix.append_array([a + k, b + k, a + k2, a + k2, b + k, b + k2])
				else:
					ix.append_array([a + k, b + k, b + k2, a + k, b + k2, a + k2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_INDEX] = ix
		_sheet = ArrayMesh.new()
		_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	mi.mesh = _sheet
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-FAR, -3, -FAR), Vector3(FAR * 2, 6, FAR * 2))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	return mi
