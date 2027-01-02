extends MultiMeshInstance3D
## A few birds wheeling high over the city, flapping now and then and gliding the rest of the time.
## All of a flock's in one drawing; the shader (birds.gdshader) moves them, so they cost next to
## nothing. Cosmetic and local.

static var _bird: ArrayMesh = null


func setup(centers: Array, rng: RandomNumberGenerator) -> void:
	var list: Array = []
	var box := AABB(centers[0], Vector3.ZERO)
	for c: Vector3 in centers:
		var n := rng.randi_range(3, 6)
		for k in n:
			var r := rng.randf_range(14.0, 30.0)
			var h := rng.randf_range(32.0, 48.0)
			var sp := rng.randf_range(0.18, 0.3) * (1.0 if rng.randf() < 0.7 else -1.0)
			var ph := rng.randf() * TAU
			var _flap := rng.randf() * 10.0      # (the town's stream of numbers stays as it was)
			list.append([c, Color(ph, sp, r, h)])
			box = box.merge(AABB(c + Vector3(-r - 1.0, h - 4.0, -r - 1.0), Vector3(r * 2.0 + 2.0, 8.0, r * 2.0 + 2.0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _shape()
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis(), list[i][0]))
		mm.set_instance_custom_data(i, list[i][1])
	mm.custom_aabb = box
	multimesh = mm
	custom_aabb = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("keep", true)
	set_meta("landmark", true)


## A gull: body, tail, and two wings of two halves each. UV.x says how far out along a wing a corner
## is (0 at the shoulder), UV.y on which side.
static func _shape() -> ArrayMesh:
	if _bird != null:
		return _bird
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color("#3A3F4B")
	var pale := Color("#C9CDD3")
	# the body: rings of six from beak to tail, going along +z (it flies towards -z)
	var rings := [[-0.34, 0.012, 0.0], [-0.27, 0.05, 0.005], [-0.12, 0.085, 0.0], [0.08, 0.08, 0.0], [0.24, 0.035, 0.01]]
	for i in rings.size() - 1:
		for k in 6:
			var q: Array = []
			for e in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var rr: Array = rings[e[0]]
				var a: float = TAU * float(e[1]) / 6.0
				q.append(Vector3(cos(a) * rr[1], sin(a) * rr[1] * 0.9 + rr[2], rr[0]))
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(pale if q[j].y < 0.0 else dark)
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3(q[j].x, q[j].y, 0.0).normalized())
				st.add_vertex(q[j])
	# the tail
	for tri in [[Vector3(-0.02, 0.01, 0.2), Vector3(0.02, 0.01, 0.2), Vector3(0.1, 0.0, 0.42)], [Vector3(-0.02, 0.01, 0.2), Vector3(0.1, 0.0, 0.42), Vector3(-0.1, 0.0, 0.42)]]:
		for p in tri:
			st.set_color(dark)
			st.set_uv(Vector2.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	# the wings: narrower outwards, swept back
	var ribs := [[0.05, -0.13, 0.14], [0.36, -0.17, 0.09], [0.62, -0.09, 0.11], [0.88, 0.1, 0.16]]    # how far out, front edge, back edge
	for side: float in [-1.0, 1.0]:
		for i in ribs.size() - 1:
			var a: Array = ribs[i]
			var b: Array = ribs[i + 1]
			var q := [Vector3(a[0] * side, 0.03, a[1]), Vector3(b[0] * side, 0.03, b[1]), Vector3(b[0] * side, 0.03, b[2]), Vector3(a[0] * side, 0.03, a[2])]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(dark if i < 2 else Color("#1F232B"))
				st.set_uv(Vector2(absf(q[j].x), side))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[j])
	st.index()
	_bird = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/birds.gdshader")
	_bird.surface_set_material(0, m)
	return _bird
