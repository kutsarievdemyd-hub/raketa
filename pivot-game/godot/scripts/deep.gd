## Your head under water: going down with a truck, or off the pier. The sea's sheet is only drawn from above, so
## from below there was nothing at all, just a dry sea bed. Now it's green and murky down there, with the sun in
## shafts, bubbles, and everything one hears gone dull.
extends MeshInstance3D

const Sea = preload("res://scripts/sea.gd")
const TOP := -1.2          # the sea (islands.gd SEA_Y)
const LIGHT := {"day": 1.0, "gold": 0.72, "night": 0.16}

var world
var _m := ShaderMaterial.new()
var _age := 0.0


static func sheet(m: ShaderMaterial) -> void:
	m.shader = load("res://shaders/deep.gdshader")
	m.set_shader_parameter("waves", load("res://assets/textures/waves.png"))
	m.render_priority = 127


func _init() -> void:
	name = "Deep"
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mesh = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	visible = false
	sheet(_m)
	material_override = _m


## Where the water ends above `p` (-INF: it's in the dry).
func over(p: Vector3) -> float:
	if p.y < TOP:
		return TOP
	var pool = world.anchors.get("lido") if world != null else null
	if pool != null and pool.depth(p) > 0.0:
		return pool.WATER
	return -INF


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		Sea.tend(cam.global_position)
	var top := over(cam.global_position) if cam != null else -INF
	var under := top > -INF
	if under:
		global_position = cam.global_position
		_age += delta
		_m.set_shader_parameter("age", _age)
	if under == visible:
		return
	visible = under
	if world != null:
		world.sfx.muffle(under)
	if not under:
		return
	_m.set_shader_parameter("top", top)
	_age = 0.0
	_m.set_shader_parameter("age", 0.0)
	_m.set_shader_parameter("light", LIGHT.get(world.hour if world != null else "day", 1.0))
	_m.set_shader_parameter("thick", 0.13 if top == TOP else 0.10)
	if world != null:
		world.sfx.play("glug", -6.0, randf_range(0.92, 1.08))


func _exit_tree() -> void:
	if visible and world != null and is_instance_valid(world) and is_instance_valid(world.sfx):
		world.sfx.muffle(false)
