## The sea's own things: the sheet of water that goes along with the camera, and where its shores
## are. The coast lives in a small picture (assets/textures/coast.res, made by tools/coast_bake.gd
## whenever an island moves): how far it is to the waterline, whether that's a beach, how deep it is.
extends RefCounted

const REACH := 96.0        # as far out as the picture tells distances (metres)
const IN := 16.0           # and as far in
const DEEPEST := 30.0
const PER_PIXEL := 2.0
const BEACH_IN := 13.8     # a beach's waterline lies this far out from the land's edge (islands.gd _beach_slope)
const COAST := "res://assets/textures/coast.res"
const FAR := 15000.0

static var _sheet: ArrayMesh = null


## The edges of the land, for `shore`: [from, to, is it a beach]. `lands`: Rect2s; `beaches`: the
## edges with sand, [from, to].
static func edges(lands: Array, beaches: Array) -> Array:
	var out: Array = []
	for r in lands:
		var o: Rect2 = r
		var at := [o.position, Vector2(o.end.x, o.position.y), o.end, Vector2(o.position.x, o.end.y)]
		for k in 4:
			var a: Vector2 = at[k]
			var b: Vector2 = at[(k + 1) % 4]
			var sandy := false
			for s in beaches:
				if (a.is_equal_approx(s[0]) and b.is_equal_approx(s[1])) or (a.is_equal_approx(s[1]) and b.is_equal_approx(s[0])):
					sandy = true
			out.append([a, b, sandy])
	return out


## How far `p` is from the waterline (negative: on land), how much of a beach the nearest shore
## is (0..1), and how deep the water is. `lagoons`: [Rect2, how far out it's shallow, a noise].
static func shore(p: Vector2, lands: Array, rim: Array, lagoons: Array = []) -> Vector3:
	var d := INF
	for r in lands:
		var o: Rect2 = r
		var q := (p - o.get_center()).abs() - o.size * 0.5
		d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0))
	var wall := 1e6
	var sand := 1e6
	for e in rim:
		var a: Vector2 = e[0]
		var along: Vector2 = e[1] - a
		var far := (p - a - along * clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)).length()
		if e[2]:
			sand = minf(sand, far)
		else:
			wall = minf(wall, far)
	# (where a beach ends at a quay the one turns into the other, the wider the further out)
	var beach := smoothstep(-0.5, 0.5, (wall - sand) / (5.0 + maxf(d, 0.0) * 0.8))
	d -= BEACH_IN * beach
	var deep := lerpf(5.0 + maxf(d, 0.0) * 0.12, maxf(d, 0.0) * 0.16, beach)
	for l in lagoons:
		var o: Rect2 = l[0]
		var q := (p - o.get_center()).abs() - o.size * 0.5
		var off := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
		var w: float = l[1]
		# sandbars and holes, coral here and there, then the edge where it drops off
		var n: FastNoiseLite = l[2]
		var bar := n.get_noise_2d(p.x, p.y)
		var edge := w * (1.0 + 0.45 * n.get_noise_2d(p.x * 0.35 + 900.0, p.y * 0.35))
		var flat := 1.5 + 1.1 * bar + 2.2 * maxf(0.0, n.get_noise_2d(p.x * 2.6, p.y * 2.6 + 400.0))
		var k := smoothstep(edge, edge * 0.72, off)
		deep = lerpf(deep, minf(deep, maxf(flat, 0.35)), k)
	return Vector3(d, beach, minf(deep, DEEPEST))


## What the coast's picture covers.
static func chart_box(lands: Array, lagoons: Array = [], per := PER_PIXEL) -> Rect2:
	var box: Rect2 = lands[0]
	for r in lands:
		box = box.merge(r)
	for l in lagoons:
		box = box.merge((l[0] as Rect2).grow(l[1] * 0.6))
	box = box.grow(REACH + 8.0)
	return Rect2(box.position, (box.size / per).ceil() * per)


## The picture itself: [Image, Rect2 it covers].
static func chart(lands: Array, beaches: Array, lagoons: Array = [], per := PER_PIXEL) -> Array:
	var rim := edges(lands, beaches)
	var box := chart_box(lands, lagoons, per)
	var w := roundi(box.size.x / per)
	var h := roundi(box.size.y / per)
	var rows: Array = []
	rows.resize(h)
	var job := func(y: int) -> void:
		var out := PackedByteArray()
		out.resize(w * 8)
		for x in w:
			var s := shore(box.position + Vector2(x + 0.5, y + 0.5) * per, lands, rim, lagoons)
			out.encode_half(x * 8, clampf(s.x, -IN, REACH))
			out.encode_half(x * 8 + 2, s.y)
			out.encode_half(x * 8 + 4, s.z)
			out.encode_half(x * 8 + 6, 1.0)
		rows[y] = out
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, h, -1, true))
	var all := PackedByteArray()
	for r in rows:
		all.append_array(r)
	return [Image.create_from_data(w, h, false, Image.FORMAT_RGBAH, all), box]


static func material(coast: Texture2D, box: Rect2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("waves", load("res://assets/textures/waves.png"))
	m.set_shader_parameter("foam", load("res://assets/textures/foam.png"))
	m.set_shader_parameter("coast", coast)
	m.set_shader_parameter("coast_box", Vector4(box.position.x, box.position.y, box.size.x, box.size.y))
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
