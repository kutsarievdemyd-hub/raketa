## The foam a boat draws behind it over the water (shaders/wake.gdshader): it remembers where the stern has been for the
## last few seconds, and one ribbon lies along that. Whoever has it tells it every frame where the stern is now.
extends MeshInstance3D

const N := 44                      # (as in the shader)
const ACROSS := [-1.0, -0.86, -0.5, 0.0, 0.5, 0.86, 1.0]
const SEEN := 420.0                # m

static var _ribbon: ArrayMesh = null

var life := 5.5
var _pts := PackedVector4Array()
var _now := 0.0
var _last := 0.0                   # when there was something to see last
var _mat: ShaderMaterial = null


## `beam`: how wide the boat is, `spread`: how fast its two lines run apart (m/s), `secs`: how long it lasts.
static func make(beam: float, spread: float, secs := 5.5) -> MeshInstance3D:
	var me := (load("res://scripts/wake.gd") as GDScript).new() as MeshInstance3D
	me.life = secs
	me.mesh = _strip()
	me.top_level = true
	me.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	me.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	me.set_meta("keep", true)
	me.set_meta("own_range", true)
	me.visible = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wake.gdshader")
	m.render_priority = 1
	m.set_shader_parameter("beam", beam)
	m.set_shader_parameter("spread", spread)
	m.set_shader_parameter("life", secs)
	m.set_shader_parameter("foam", load("res://assets/textures/foam.png"))
	var sea: ShaderMaterial = (load("res://scripts/sea.gd") as GDScript).get("last")
	if sea != null:
		for k in ["coast", "coast_box"]:
			m.set_shader_parameter(k, sea.get_shader_parameter(k))
	me.material_override = m
	me._mat = m
	me._pts.resize(N)
	me._pts.fill(Vector4(0, 0, -99, 0))
	return me


static func _strip() -> ArrayMesh:
	if _ribbon != null:
		return _ribbon
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var w := ACROSS.size()
	for i in N:
		for x: float in ACROSS:
			v.append(Vector3(x, 0, i))
			uv.append(Vector2(x, i))
		if i > 0:
			for k in w - 1:
				var a := (i - 1) * w + k
				ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	_ribbon = ArrayMesh.new()
	_ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _ribbon


## Every frame: the stern is at `at`, and churns the water up so much (0..1; 0: it isn't in it, or lies still).
func follow(at: Vector3, strong: float, delta: float) -> void:
	_now += delta
	if strong > 0.02:
		_last = _now
	if _now - _last > life:
		visible = false
		return
	var cam := get_viewport().get_camera_3d()
	visible = cam != null and cam.global_position.distance_squared_to(at) < SEEN * SEEN
	var head := Vector4(at.x, at.z, _now, strong)
	var far := Vector2(head.x - _pts[1].x, head.y - _pts[1].y).length()
	if far > 25.0:
		_pts.fill(Vector4(at.x, at.z, _now, 0.0))      # (it's been put somewhere else)
	elif far > 0.35 and _now - _pts[1].z > life / (N - 3):
		_pts.insert(1, head)
		_pts.resize(N)
	_pts[0] = head
	if not visible:
		return
	_mat.set_shader_parameter("pts", _pts)
	_mat.set_shader_parameter("now", _now)
	var box := AABB(Vector3(at.x, -1.6, at.z), Vector3(0, 1.4, 0))
	for i in range(1, N, 6):
		if _now - _pts[i].z < life:
			box = box.expand(Vector3(_pts[i].x, -1.2, _pts[i].y))
	custom_aabb = box.grow(9.0)
