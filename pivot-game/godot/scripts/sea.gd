## The sheet of water that goes along with the camera. Where its shores are it knows from a picture
## (assets/textures/coast.res, made by tools/make_isles.py and isle_bake.gd whenever land moves): how
## far it is to the waterline, whether that's a beach, how deep it is, whether it's a lake.
extends RefCounted

const COAST := "res://assets/textures/coast.res"
const FAR := 15000.0

static var _sheet: ArrayMesh = null
static var last: ShaderMaterial = null      # (wake.gd lies on the same waves)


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
