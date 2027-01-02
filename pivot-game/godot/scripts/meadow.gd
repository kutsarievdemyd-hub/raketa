## Grass: squares of 16 metres that go along with whoever is looking. The shader stands each tuft on the
## ground wherever it finds itself, and leaves out the ones on roads, sand and rock.
extends Node3D

const Isle = preload("res://scripts/isle.gd")
const Art = preload("res://scripts/art.gd")
const Skins = preload("res://scripts/skins.gd")
const SIZE := 16.0

static var _meshes: Array = []
static var _mats := {}
static var _some := {}         # isle -> {square: whether anything grows there}
static var _bare := {}         # isle -> [bytes, how many across, how many deep]: where something's been laid

var _near: MultiMeshInstance3D = null
var _far: MultiMeshInstance3D = null
var _at := Vector2i(1 << 20, 0)
var _view := Vector3i(-1, 0, 0)          # (roughly) where whoever looks is looking
var _kind := ""
var _k := 0.0


## A square of it with `n` x `n` tufts, each two pictures crossed.
static func _patch(n: int, seed: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var more := PackedFloat32Array()
	var ix := PackedInt32Array()
	var cell := SIZE / n
	for i in n:
		for j in n:
			var at := Vector3((i + r.randf()) * cell - SIZE * 0.5, 0, (j + r.randf()) * cell - SIZE * 0.5)
			var a := r.randf() * TAU
			var rank := r.randf()
			for q in 2:
				var side := Vector3(cos(a + q * 1.5), 0, sin(a + q * 1.5)) * 0.5
				var k := v.size()
				for c in [[-1.0, 0.0], [1.0, 0.0], [1.0, 1.0], [-1.0, 1.0]]:
					v.append(at)
					uv.append(Vector2(c[0] * 0.5 + 0.5, 1.0 - c[1]))
					more.append_array([side.x * c[0], c[1], side.z * c[0], rank])
				ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = more
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-9, -40, -9), Vector3(18, 200, 18))
	return m


## Nothing grows there from now on: `rects` = x0, z0, x1, z1 and so on, as seen from `at`.
static func lay(at: Vector3, yaw: float, rects: PackedFloat32Array) -> void:
	const CELL := 0.5
	var kind := ""
	for q in Isle.KINDS:
		if q != "snow" and Isle.book(q).has(at.x, at.z) and Isle.book(q).height(at.x, at.z) > -8.9:
			kind = q
	if kind == "":
		return
	var b := Isle.book(kind)
	if not _bare.has(kind):
		var w := roundi(b.nx * b.step / CELL)
		var d := roundi(b.nz * b.step / CELL)
		var none := PackedByteArray()
		none.resize(w * d)
		_bare[kind] = [none, w, d]
	var bytes: PackedByteArray = _bare[kind][0]
	_bare[kind][0] = null            # (or every one of them would cost a copy of the whole island)
	var wide: int = _bare[kind][1]
	var deep: int = _bare[kind][2]
	var ex := Vector2(cos(yaw), -sin(yaw))
	var ez := Vector2(sin(yaw), cos(yaw))
	var o := Vector2(at.x - b.x0 + b.step * 0.5, at.z - b.z0 + b.step * 0.5) / CELL
	for k in range(0, rects.size(), 4):
		var size := Vector2(rects[k + 2] - rects[k], rects[k + 3] - rects[k + 1])
		var nx := ceili(size.x / 0.3)
		var nz := ceili(size.y / 0.3)
		for j in nz + 1:
			var v := o + ez * ((rects[k + 1] + size.y * j / nz) / CELL) + ex * (rects[k] / CELL)
			var step := ex * (size.x / nx / CELL)
			for i in nx + 1:
				var x := floori(v.x)
				var z := floori(v.y)
				if x >= 0 and z >= 0 and x < wide and z < deep:
					bytes[z * wide + x] = 255
				v += step
	_bare[kind][0] = bytes


static func _mat(kind: String) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var b := Isle.book(kind)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/meadow.gdshader")
	m.render_priority = Art.GRASS
	Skins.outfit(m)
	var g := Isle.ground(kind)
	for k in ["lie", "sorts_a", "sorts_b", "box"]:
		m.set_shader_parameter(k, g.get_shader_parameter(k))
	m.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(b.nx, b.nz, false, Image.FORMAT_RF, b.heights.to_byte_array())))
	if _bare.has(kind):
		m.set_shader_parameter("bare", ImageTexture.create_from_image(Image.create_from_data(_bare[kind][1], _bare[kind][2], false, Image.FORMAT_R8, _bare[kind][0])))
	if b.parcels != null:
		var tall := PackedFloat32Array()
		tall.resize(128)
		tall.fill(1.0)
		for e: Array in b.things["fields"]:
			tall[int(e[1])] = {"mown": 0.5, "hay": 0.55, "pasture": 0.8, "hedge": 1.3}.get(e[0], 1.0)
		for k in ["farmed", "parcels", "crops"]:
			m.set_shader_parameter(k, g.get_shader_parameter(k))
		m.set_shader_parameter("tufts", tall)
	m.set_shader_parameter("sheet", load("res://scripts/woods.gd")._sheet())
	var its: Array = (Isle.LOOKS[kind] as Dictionary).get(0, Isle.SORTS[0])
	m.set_shader_parameter("green", its[2])
	m.set_shader_parameter("yellow", its[3])
	_mats[kind] = m
	return m


func _make() -> void:
	if _meshes.is_empty():
		_meshes = [_patch(52, 5), _patch(22, 6)]
	for i in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _meshes[i]
		mm.instance_count = 9 if i == 0 else 40
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if i == 0:
			_near = mi
		else:
			_far = mi


func follow(eye: Vector3, k: float) -> void:
	var kind := ""
	for q in Isle.KINDS:
		var b := Isle.book(q)
		if q != "snow" and b.has(eye.x, eye.z):
			var h := b.height(eye.x, eye.z)
			if eye.y - h < 70.0 and (kind == "" or h > -8.9):
				kind = q
	visible = kind != "" and Net.gfx > 0
	if not visible:
		return
	if _near == null:
		_make()
	if kind != _kind:
		_kind = kind
		_at = Vector2i(1 << 20, 0)
		_near.material_override = _mat(kind)
		_far.material_override = _mat(kind)
	if k != _k:
		_k = k
		_far.visible = k >= 0.99
	var c := Vector2i(floori(eye.x / SIZE), floori(eye.z / SIZE))
	# only the squares in the picture, the nearest first: in all there are a third of a million corners to them,
	# and what's in front hides what's behind
	var cam := get_viewport().get_camera_3d()
	var b := cam.global_basis
	var tip := asin(clampf(-b.z.y, -1.0, 1.0))
	var view := Vector3i(roundi(atan2(-b.z.x, -b.z.z) / TAU * 24.0) % 24, roundi(tip * 8.0), ceili(cam.fov / 8.0))
	if c == _at and view == _view:
		return
	_at = c
	_view = view
	var turn := view.x * TAU / 24.0
	var ahead := Vector2(sin(turn), cos(turn))
	var ty := tan(deg_to_rad(view.z * 4.0))
	var size := get_viewport().get_visible_rect().size
	var on := cos(tip) - absf(sin(tip)) * ty - 0.07
	# (how far to the side the picture reaches, seen from above, and a bit for turning)
	var wide := atan2(ty * maxf(1.0, size.x / maxf(size.y, 1.0)), on) + 0.3 if on > 0.05 and absf(b.x.y) < 0.2 else PI
	var squares: Array = []
	for i in range(-3, 4):
		for j in range(-3, 4):
			if not _grows(kind, c + Vector2i(i, j)):
				continue
			var to := Vector2((c.x + i + 0.5) * SIZE - eye.x, (c.y + j + 0.5) * SIZE - eye.z)
			var d := to.length()
			if d > 14.0 and absf(ahead.angle_to(to)) > wide + asin(13.0 / d):
				continue
			squares.append([d, i, j])
	squares.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var n := 0
	var f := 0
	for s: Array in squares:
		var i: int = s[1]
		var j: int = s[2]
		var h := hash(Vector2i(c.x + i, c.y + j))
		var x := Transform3D(Basis(Vector3.UP, (h % 4) * PI * 0.5), Vector3((c.x + i + 0.5) * SIZE, 0, (c.y + j + 0.5) * SIZE))
		if absi(i) < 2 and absi(j) < 2:
			_near.multimesh.set_instance_transform(n, x)
			n += 1
		else:
			_far.multimesh.set_instance_transform(f, x)
			f += 1
	_near.multimesh.visible_instance_count = n
	_far.multimesh.visible_instance_count = f


## Whether there's a place for grass anywhere in square `q` (on tarmac, sand and in town there's no need to
## ask every tuft of it, every frame).
static func _grows(kind: String, q: Vector2i) -> bool:
	if not _some.has(kind):
		_some[kind] = {}
	var known: Dictionary = _some[kind]
	if known.has(q):
		return known[q]
	var b := Isle.book(kind)
	var im: Image = b.sorts_a
	var there := false
	for i in 9:
		for j in 9:
			var x := roundi(((q.x + i / 8.0) * SIZE - b.x0) / b.step * im.get_width() / b.nx)
			var z := roundi(((q.y + j / 8.0) * SIZE - b.z0) / b.step * im.get_height() / b.nz)
			if x < 0 or z < 0 or x >= im.get_width() or z >= im.get_height():
				continue
			var s := im.get_pixel(x, z)
			if s.r > 0.12 or s.g > 0.05:
				there = true
				break
		if there:
			break
	known[q] = there
	return there


func bend(who: PackedVector4Array) -> void:
	if _kind != "":
		(_mats[_kind] as ShaderMaterial).set_shader_parameter("bent", who)
