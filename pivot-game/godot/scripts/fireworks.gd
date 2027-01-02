## Fireworks over LAVALAND: every night a little show, over and over (worked out from the clock, so everybody sees the
## same one), and a salvo when somebody rings the bell on the striker. Half a dozen meshes, each drawn only while it burns.
extends Node3D

const Arch = preload("res://scripts/arch.gd")
const SHADER = preload("res://shaders/firework.gdshader")

const STARS := 190
const RISE := 1.6                 # s: from the ground to where it goes off (as in the shader)
const EVERY := 75.0               # s: from one show to the next
const LONG := 24.0                # so long it goes on
const SHELLS := 34                # how many go up in one
const POOL := 9
const FAR := 1500.0
const COLOURS := [["#FF3B30", "#FFD23F"], ["#39A9FF", "#F4FBFF"], ["#4DFF88", "#FFF3B0"], ["#FFC93C", "#FFF6E5"], ["#FF4F8B", "#39D0C8"], ["#F4FBFF", "#FFC93C"], ["#39D0C8", "#4DFF88"]]

static var _mesh: MultiMesh

var world: Node = null
var _pool: Array = []             # [its mesh, when it goes off (world time), how long it lives, has it banged?]
var _ears: Array[AudioStreamPlayer3D] = []
var _next := 0
var _slot := -1
var _show: Array = []             # what's still to go up in this show: [when, …]
var _wait := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless" and OS.get_environment("PIVOT_WOODS") == "":
		return
	if _mesh == null:
		_mesh = _stars()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for i in POOL:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-60, -140, -60), Vector3(120, 200, 120))
		mi.set_meta("keep", true)
		mi.set_meta("own_range", true)
		mi.visible = false
		add_child(mi)
		_pool.append([mi, 0.0, 2.4, true])
	for i in 4:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 70.0
		p.max_distance = 1100.0
		p.attenuation_filter_cutoff_hz = 5000.0
		add_child(p)
		_ears.append(p)


static func _stars() -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = STARS
	for i in STARS:
		# evenly over a ball, a little untidy
		var y := 1.0 - 2.0 * (i + 0.5) / STARS
		var a := i * 2.399963
		var r := sqrt(1.0 - y * y)
		var v := Vector3(r * cos(a), y, r * sin(a)) * rng.randf_range(0.86, 1.05)
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(v.x, v.y, v.z, rng.randf()))
	return mm


## One of them goes off at `at`, at `when` by the world's clock. `rng` decides what it's like.
func shell(at: Vector3, when: float, rng: RandomNumberGenerator, big := 1.0) -> void:
	var sort := [0, 0, 1, 2, 3][rng.randi() % 5] as int
	var pair: Array = COLOURS[rng.randi() % COLOURS.size()]
	var wide := rng.randf_range(22.0, 36.0) * big
	if _pool.is_empty():
		return
	var e: Array = _pool[_next]
	_next = (_next + 1) % _pool.size()
	var mi: MultiMeshInstance3D = e[0]
	mi.global_position = at
	mi.global_rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, 0) if sort == 2 else Vector3.ZERO
	e[1] = when
	e[2] = 3.6 if sort == 1 else 2.5
	e[3] = false
	mi.set_instance_shader_parameter("age", -9.0)
	mi.set_instance_shader_parameter("life", e[2])
	mi.set_instance_shader_parameter("wide", wide)
	mi.set_instance_shader_parameter("high", at.y - global_position.y)
	mi.set_instance_shader_parameter("sort", float(sort))
	mi.set_instance_shader_parameter("one", Color(pair[0]))
	mi.set_instance_shader_parameter("two", Color(pair[1]))
	mi.visible = true


## Somebody's rung the bell: `n` of them, one after another, over `at`.
func salvo(at: Vector3, n: int, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in n:
		_show.append([world.time + RISE + i * rng.randf_range(0.35, 0.7), at + Vector3(rng.randf_range(-26, 26), rng.randf_range(55, 85), rng.randf_range(-26, 26)), rng.randi(), 0.8])
	_show.sort_custom(func(a, b): return a[0] < b[0])


func _process(_delta: float) -> void:
	if world == null or _pool.is_empty():
		return
	var now: float = world.time
	if Arch._night:
		var slot := int(floor(now / EVERY))
		if slot != _slot:
			_slot = slot
			_plan(slot)
	elif _show.is_empty() and _slot != -1:
		_slot = -1
	var cam := get_viewport().get_camera_3d()
	while not _show.is_empty() and now > _show[0][0] - RISE:
		var s: Array = _show.pop_front()
		if now > s[0] or cam == null or cam.global_position.distance_to(s[1]) > FAR:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = s[2]
		shell(s[1], s[0], rng, s[3])
	for e: Array in _pool:
		var mi: MultiMeshInstance3D = e[0]
		if not mi.visible:
			continue
		var age: float = now - e[1]
		mi.set_instance_shader_parameter("age", age)
		if age > float(e[2]) or age < -RISE - 1.0:
			mi.visible = false
			continue
		if not e[3] and cam != null and age * 340.0 > cam.global_position.distance_to(mi.global_position):
			e[3] = true        # (you see it before you hear it)
			_bang(mi.global_position)
	
	
## The show number `slot`: what goes up when.
func _plan(slot: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + slot
	_show.clear()
	for i in SHELLS:
		# (it warms up, and everything that's left goes up at the end)
		var t := pow(float(i) / SHELLS, 0.72) * LONG + rng.randf_range(-0.3, 0.3)
		_show.append([slot * EVERY + RISE + 4.0 + t, global_position + Vector3(rng.randf_range(-70, 70), rng.randf_range(70, 125), rng.randf_range(-45, 45)), rng.randi(), 1.0 + 0.25 * float(i) / SHELLS])
	_show.sort_custom(func(a, b): return a[0] < b[0])


func _bang(at: Vector3) -> void:
	var p := _ears[randi() % _ears.size()]
	if p.stream == null:
		p.stream = world.sfx.stream("boom")
	p.global_position = at
	p.pitch_scale = randf_range(1.25, 1.75)
	p.volume_db = -7.0
	p.play()
