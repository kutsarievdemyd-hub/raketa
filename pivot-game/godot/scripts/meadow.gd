## Grass: squares of 16 metres that go along with whoever is looking. The shader stands each tuft on the
## ground wherever it finds itself, and leaves out the ones on roads, sand and rock.
extends Node3D

const Isle = preload("res://scripts/isle.gd")
const Skins = preload("res://scripts/skins.gd")
const SIZE := 16.0

static var _meshes: Array = []
static var _mats := {}

var _near: MultiMeshInstance3D = null
var _far: MultiMeshInstance3D = null
var _at := Vector2i(1 << 20, 0)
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


static func _mat(kind: String) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var b := Isle.book(kind)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/meadow.gdshader")
	Skins.outfit(m)
	var g := Isle.ground(kind)
	for k in ["lie", "sorts_a", "sorts_b", "box"]:
		m.set_shader_parameter(k, g.get_shader_parameter(k))
	m.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(b.nx, b.nz, false, Image.FORMAT_RF, b.heights.to_byte_array())))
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
		_near.material_override = _mat(kind)
		_far.material_override = _mat(kind)
	if k != _k:
		_k = k
		_far.visible = k >= 0.99
	var c := Vector2i(floori(eye.x / SIZE), floori(eye.z / SIZE))
	if c == _at:
		return
	_at = c
	var n := 0
	var f := 0
	for i in range(-3, 4):
		for j in range(-3, 4):
			var h := hash(Vector2i(c.x + i, c.y + j))
			var x := Transform3D(Basis(Vector3.UP, (h % 4) * PI * 0.5), Vector3((c.x + i + 0.5) * SIZE, 0, (c.y + j + 0.5) * SIZE))
			if absi(i) < 2 and absi(j) < 2:
				_near.multimesh.set_instance_transform(n, x)
				n += 1
			else:
				_far.multimesh.set_instance_transform(f, x)
				f += 1


func bend(who: PackedVector4Array) -> void:
	if _kind != "":
		(_mats[_kind] as ShaderMaterial).set_shader_parameter("bent", who)
