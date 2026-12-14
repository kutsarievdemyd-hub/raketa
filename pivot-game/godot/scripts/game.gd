## PIVOT! — main game script.
## Builds the whole level from code, spawns the players, runs the rules
## (damage, client rage, chaos events, delivery) and handles restart.
## Run with `-- --autotest` to play a scripted check instead of waiting for keyboard input.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Controls = preload("res://scripts/controls.gd")
const MoverScript = preload("res://scripts/mover.gd")
const FurnitureScript = preload("res://scripts/furniture.gd")
const NpcScript = preload("res://scripts/npc.gd")
const BananaScript = preload("res://scripts/banana.gd")
const SfxScript = preload("res://scripts/sfx.gd")
const HudScript = preload("res://scripts/hud.gd")

enum State { INTRO, PLAYING, WON, LOST }

const PAR_TIME := 150.0
const ZONE_MIN := Vector3(-13.0, 2.6, 13.5)
const ZONE_MAX := Vector3(-9.0, 6.0, 16.5)

var state: State = State.INTRO
var time: float = 0.0
var rage: float = 0.0
var camera: Camera3D
var sfx: Node
var hud: Control
var level: Node3D
var movers: Array = []
var couch: RigidBody3D
var vase: RigidBody3D
var banana: RigidBody3D
var client_anchor: Node3D
var drill_anchor: Node3D
var stats: Dictionary = {}
var results: Dictionary = {}
var client_line: String = ""
var client_line_time: float = -10.0
var center_msg: String = ""
var center_msg_until: float = 0.0
var autotest: bool = false
var hint: String = ""
var _autotest_failed: bool = false

var _bubbles: Dictionary = {}  # Node3D -> {label, until, height}
var _shake: float = 0.0
var _cam_target: Vector3 = Vector3.ZERO
var _cam_zoom: float = 1.0
var _zone_timer: float = 0.0
var _next_drill: float = 0.0
var _drill_until: float = -1.0
var _drill_jolt: float = 0.0
var _next_sneeze: float = 0.0
var _voice_cd: float = 0.0
var _client_cd: float = 0.0
var _controls: Array = []

const CLIENT_HIT_LINES := [
	"That couch belonged to my late husband!",
	"CAREFUL!",
	"I'm writing a review. RIGHT NOW.",
	"Is that a SCRATCH?!",
	"My nephew is a lawyer, you know.",
	"I could hear that from up here!",
	"Do you people do this on purpose?",
]
const CLIENT_VASE_LINES := [
	"NOT THE VASE!",
	"That vase survived two wars!",
	"Grandma is rolling in her grave.",
]
const MOVER_HIT_LINES := [
	"That was already broken.",
	"Character! It adds character!",
	"Nobody saw that.",
	"Oops.",
	"The wall started it.",
]
const CLIENT_IDLE_LINES := [
	"I'm not getting any younger up here!",
	"The tea is getting cold.",
	"My last movers were faster. And they were drunk.",
	"Are you building the couch down there?",
]


func _ready() -> void:
	randomize()
	autotest = "--autotest" in OS.get_cmdline_user_args()
	sfx = SfxScript.new()
	add_child(sfx)
	_controls = [Controls.new(0), Controls.new(1)]
	_setup_environment()
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.far = 200.0
	add_child(camera)
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HudScript.new()
	hud.game = self
	layer.add_child(hud)
	build_level()
	if "--shots" in OS.get_cmdline_user_args():
		_run_shots()
	elif autotest:
		_run_autotest()


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Art.hex("#5B9BE0")
	psm.sky_horizon_color = Art.hex("#CFE3F5")
	psm.ground_horizon_color = Art.hex("#CFE3F5")
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -35.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)


# ---------------------------------------------------------------- level

func build_level() -> void:
	if level != null:
		level.free()
	_bubbles.clear()
	movers.clear()
	level = Node3D.new()
	level.name = "Level"
	add_child(level)
	state = State.INTRO
	time = 0.0
	rage = 0.0
	results = {}
	client_line = ""
	center_msg = ""
	hint = ""
	_zone_timer = 0.0
	_next_drill = randf_range(14.0, 22.0)
	_drill_until = -1.0
	_next_sneeze = randf_range(28.0, 40.0)
	stats = {"grip_breaks": 0, "slips": 0, "hits": 0, "drills": 0, "sneezes": 0, "fell": 0}

	var asphalt := Art.hex("#3A3F47")
	var fence := Art.hex("#6B7280")
	var brick := Art.hex("#B5583C")
	var lobby_wall := Art.hex("#E8E1D3")
	var rail := Art.hex("#5B6470")
	var wood := Art.hex("#9C7A5B")

	# --- street ---
	Art.solid(level, Vector3(0, -0.25, 0), Vector3(80, 0.5, 80), asphalt)
	Art.mesh_box(level, Vector3(0, 0.01, -1.5), Vector3(12, 0.02, 3), Art.hex("#8A8F98"))
	for i in 6:
		Art.mesh_box(level, Vector3(0, 0.012, -5.0 - i * 1.8), Vector3(0.15, 0.02, 0.9), Art.hex("#E9E4D4"))
	Art.wall(level, -6, -15, -6, 0, 0, 1.2, fence)
	Art.wall(level, 6, -15, 6, 0, 0, 1.2, fence)
	Art.wall(level, -6, -15, 6, -15, 0, 1.2, fence)
	# the truck
	Art.solid(level, Vector3(0, 1.5, -13.0), Vector3(3.2, 2.6, 4.0), Art.hex("#2E6FD8"))
	Art.mesh_box(level, Vector3(0, 0.25, -10.85), Vector3(3.0, 0.1, 0.6), Art.hex("#9AA3AF"))
	Art.label(level, Vector3(0, 3.3, -11.0), "FRAGILE MOVERS INC.\n★☆☆☆☆ 1.2", 72, Art.hex("#FFD23F"), true)
	# crate for the vase
	Art.solid(level, Vector3(4.2, 0.4, -6.5), Vector3(0.8, 0.8, 0.8), wood)

	# --- building front ---
	Art.wall(level, -6, 0, -0.9, 0, 0, 2.0, brick)
	Art.wall(level, 0.9, 0, 6, 0, 0, 2.0, brick)
	Art.mesh_box(level, Vector3(0, 2.15, 0), Vector3(2.1, 0.3, 0.35), brick.darkened(0.2))
	Art.label(level, Vector3(0, 3.2, 0.2), "ELEVATOR OUT OF ORDER\n(since 1997)", 48, Color.WHITE, true)

	# --- lobby ---
	Art.mesh_box(level, Vector3(0, 0.01, 3), Vector3(8, 0.02, 6), Art.hex("#C9B79C"))
	Art.wall(level, 4, 0, 4, 6, 0, 2.0, lobby_wall)
	Art.wall(level, -4, 0, -4, 3.2, 0, 2.0, lobby_wall)
	Art.wall(level, -4, 5.8, -4, 6, 0, 2.0, lobby_wall)
	Art.wall(level, -4, 6, 4, 6, 0, 2.0, lobby_wall)
	Art.solid(level, Vector3(3.7, 0.7, 1.4), Vector3(0.35, 1.4, 1.4), Art.hex("#8C939D"))  # mailboxes
	Art.mesh_cylinder(level, Vector3(3.4, 0.3, 5.4), 0.25, 0.2, 0.6, Art.hex("#8B5A2B"))
	Art.mesh_sphere(level, Vector3(3.4, 0.85, 5.4), 0.45, Art.hex("#3E8E41"))
	# dead elevator
	Art.mesh_box(level, Vector3(-1.5, 1.0, 5.8), Vector3(1.4, 2.0, 0.1), Art.hex("#B8BEC6"))
	Art.label(level, Vector3(-1.5, 2.4, 5.6), "OUT OF ORDER", 36, Art.hex("#FF6B6B"), true)
	# Drill Guy's door
	Art.mesh_box(level, Vector3(2.4, 1.0, 5.8), Vector3(1.0, 2.0, 0.1), Art.hex("#7A4E2D"))
	Art.label(level, Vector3(2.4, 2.4, 5.6), "1B", 40, Color.WHITE, true)
	drill_anchor = Node3D.new()
	drill_anchor.position = Vector3(2.4, 0.6, 5.4)
	level.add_child(drill_anchor)

	# --- stairs: a ramp from the lobby (x=-4, y=0) up to the landing (x=-12, y=3) ---
	var run := 8.0
	var rise := 3.0
	var length := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	var b := Basis(Vector3(0, 0, 1), -ang)
	var n := b.y
	var mid := Vector3(-8.0, 1.5, 4.5)
	Art.solid(level, mid - n * 0.15, Vector3(length, 0.3, 2.6), wood, b)
	for i in 16:
		var t := (i + 0.5) / 16.0
		var p := Vector3(-4.0 - run * t, rise * t, 4.5) + n * 0.02
		Art.mesh_box(level, p, Vector3(0.07, 0.04, 2.6), wood.darkened(0.35), b)
	Art.solid(level, mid + n * 0.55 + Vector3(0, 0, -1.45), Vector3(length, 1.1, 0.3), rail, b)
	Art.solid(level, mid + n * 0.55 + Vector3(0, 0, 1.45), Vector3(length, 1.1, 0.3), rail, b)

	# --- landing (y=3) ---
	Art.solid(level, Vector3(-14, 1.5, 6), Vector3(4, 3, 8), Art.hex("#A88B6A"))
	Art.wall(level, -12, 2, -12, 3.05, 3, 1.1, rail)
	Art.wall(level, -12, 5.95, -12, 10, 3, 1.1, rail)
	Art.wall(level, -16, 2, -12, 2, 3, 1.1, rail)
	Art.wall(level, -16, 2, -16, 10, 3, 1.1, rail)
	Art.label(level, Vector3(-14, 5.2, 4.0), "FLOOR 9\n(we renumbered)", 40, Color.WHITE, true)

	# --- apartment (y=3) ---
	Art.solid(level, Vector3(-13, 1.5, 14), Vector3(10, 3, 8), Art.hex("#D8C3A0"))
	var apt_wall := Art.hex("#F2E6D0")
	Art.wall(level, -18, 10, -14.9, 10, 3, 1.6, apt_wall)
	Art.wall(level, -13.1, 10, -8, 10, 3, 1.6, apt_wall)
	Art.wall(level, -18, 18, -8, 18, 3, 1.6, apt_wall)
	Art.wall(level, -18, 10, -18, 18, 3, 1.6, apt_wall)
	Art.wall(level, -8, 10, -8, 18, 3, 1.6, apt_wall)
	Art.solid(level, Vector3(-17.4, 3.4, 13.5), Vector3(0.8, 0.8, 2.0), Art.hex("#4A4E57"))  # TV stand
	Art.mesh_box(level, Vector3(-17.4, 4.2, 13.5), Vector3(0.1, 0.8, 1.4), Art.hex("#15181D"))
	Art.mesh_cylinder(level, Vector3(-9.0, 3.3, 17.2), 0.25, 0.2, 0.6, Art.hex("#8B5A2B"))
	Art.mesh_sphere(level, Vector3(-9.0, 3.85, 17.2), 0.45, Art.hex("#3E8E41"))
	# the delivery rug
	Art.mesh_box(level, (ZONE_MIN + ZONE_MAX) * 0.5 * Vector3(1, 0, 1) + Vector3(0, 3.01, 0),
		Vector3(ZONE_MAX.x - ZONE_MIN.x, 0.02, ZONE_MAX.z - ZONE_MIN.z), Art.hex("#4CAF50"))
	Art.label(level, Vector3(-11, 3.8, 15), "DROP\nHERE", 56, Art.hex("#C8FFB0"), true)
	# the client
	client_anchor = Node3D.new()
	client_anchor.position = Vector3(-16.2, 3.9, 16.4)
	level.add_child(client_anchor)
	Art.mesh_capsule(client_anchor, Vector3.ZERO, 0.38, 1.6, Art.hex("#8E7CC3"))
	Art.mesh_sphere(client_anchor, Vector3(0, 0.72, 0), 0.34, Art.hex("#F4F4F4"))
	Art.label(client_anchor, Vector3(0, 1.4, 0), "Mrs. Higgins", 36, Art.hex("#E2D6FF"), true)

	# --- things to deliver ---
	couch = _make_couch(Vector3(0, 0.5, -8.0))
	vase = _make_vase(Vector3(4.2, 1.15, -6.5))

	# --- movers ---
	var m1 = MoverScript.new()
	level.add_child(m1)
	m1.setup(self, _controls[0], "Chad", Art.hex("#FF7A1A"), Vector3(-2.4, 0.95, -8.0), Vector3(1, 0, 0))
	var m2 = MoverScript.new()
	level.add_child(m2)
	m2.setup(self, _controls[1], "Kevin", Art.hex("#3BA7FF"), Vector3(2.4, 0.95, -8.0), Vector3(-1, 0, 0))
	movers = [m1, m2]

	# --- neighbors and hazards ---
	var karen = NpcScript.new()
	level.add_child(karen)
	karen.setup(self, "karen", Vector3(-15.3, 3.95, 8.4))
	var cat = NpcScript.new()
	cat.area_min = Vector3(-3.3, 0, 0.6)
	cat.area_max = Vector3(3.3, 0, 5.4)
	level.add_child(cat)
	cat.setup(self, "cat", Vector3(1.5, 0.3, 3.0))
	banana = BananaScript.new()
	level.add_child(banana)
	banana.setup(self, Vector3(-2.6, 0.15, 4.4))

	_cam_target = _focus_point()
	_update_camera(1.0, true)


func _make_couch(pos: Vector3) -> RigidBody3D:
	var c = FurnitureScript.new()
	c.position = pos
	level.add_child(c)
	c.setup(self, "Couch", 8.0, 300.0, 1.0)
	c.half_extents = Vector3(1.2, 0.45, 0.475)
	var teal := Art.hex("#2A9D8F")
	Art.shape_box(c, Vector3(0, -0.2, -0.05), Vector3(2.0, 0.5, 0.85))
	Art.shape_box(c, Vector3(-1.1, -0.1, 0), Vector3(0.2, 0.7, 0.95))
	Art.shape_box(c, Vector3(1.1, -0.1, 0), Vector3(0.2, 0.7, 0.95))
	Art.shape_box(c, Vector3(0, 0.2, 0.35), Vector3(2.4, 0.5, 0.25))
	Art.mesh_box(c, Vector3(0, -0.2, -0.05), Vector3(2.0, 0.5, 0.85), teal)
	Art.mesh_box(c, Vector3(-1.1, -0.1, 0), Vector3(0.2, 0.7, 0.95), teal.darkened(0.15))
	Art.mesh_box(c, Vector3(1.1, -0.1, 0), Vector3(0.2, 0.7, 0.95), teal.darkened(0.15))
	Art.mesh_box(c, Vector3(0, 0.2, 0.35), Vector3(2.4, 0.5, 0.25), teal.darkened(0.15))
	Art.mesh_box(c, Vector3(-0.5, 0.1, -0.08), Vector3(0.95, 0.14, 0.7), Art.hex("#E9C46A"))
	Art.mesh_box(c, Vector3(0.5, 0.1, -0.08), Vector3(0.95, 0.14, 0.7), Art.hex("#E9C46A"))
	c.spawn = c.transform
	return c


func _make_vase(pos: Vector3) -> RigidBody3D:
	var v = FurnitureScript.new()
	v.position = pos
	level.add_child(v)
	v.setup(self, "Grandma's Vase", 1.0, 150.0, 5.0)
	v.half_extents = Vector3(0.18, 0.3, 0.18)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.18
	cyl.height = 0.6
	cs.shape = cyl
	v.add_child(cs)
	Art.mesh_cylinder(v, Vector3(0, -0.05, 0), 0.18, 0.14, 0.5, Art.hex("#E8F1FA"))
	Art.mesh_cylinder(v, Vector3(0, 0.25, 0), 0.08, 0.12, 0.12, Art.hex("#2F5FA7"))
	Art.mesh_box(v, Vector3(0, 0.0, 0), Vector3(0.37, 0.06, 0.37), Art.hex("#2F5FA7"))
	v.spawn = v.transform
	return v


# ---------------------------------------------------------------- state helpers

func can_play() -> bool:
	return state == State.PLAYING


func is_playing() -> bool:
	return state == State.PLAYING


func show_center(text: String, seconds: float = 2.0) -> void:
	center_msg = text
	center_msg_until = time + seconds


func client_says(text: String) -> void:
	client_line = text
	client_line_time = time
	say(client_anchor, text, Art.hex("#E2D6FF"), 3.0)


## Speech bubble above any node.
func say(node: Node3D, text: String, color: Color = Color.WHITE, seconds: float = 2.4) -> void:
	if node == null or not is_instance_valid(node):
		return
	var entry: Dictionary
	if _bubbles.has(node) and is_instance_valid(_bubbles[node]["label"]):
		entry = _bubbles[node]
	else:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
		l.font_size = 44
		l.outline_size = 14
		l.pixel_size = 0.011
		l.outline_modulate = Color(0.08, 0.1, 0.15)
		l.top_level = true
		level.add_child(l)
		entry = {"label": l, "until": 0.0}
		_bubbles[node] = entry
	var label: Label3D = entry["label"]
	label.text = text
	label.modulate = color
	label.visible = true
	entry["until"] = Time.get_ticks_msec() / 1000.0 + seconds
	label.global_position = node.global_position + Vector3(0, 1.6, 0)


# ---------------------------------------------------------------- events from objects

func on_grab(mover: Node, item: Node) -> void:
	if item.holders.size() == 2 and item == couch and randf() < 0.5:
		say(mover, ["On three!", "Got it!", "Lift with your legs!"].pick_random(), mover.color.lightened(0.5))


func on_furniture_hit(item: Node, dmg: float, speed: float) -> void:
	stats["hits"] += 1
	sfx.play("bonk", clampf(-14.0 + speed * 2.0, -14.0, 0.0), randf_range(0.85, 1.15) * (1.6 if item == vase else 1.0))
	_shake = minf(0.6, _shake + speed * 0.05)
	_spawn_fluff(item.global_position, mini(10, 2 + int(dmg / 3.0)), Color.WHITE if item == couch else Art.hex("#E8F1FA"))
	var mult := 1.6 if item == vase else 1.0
	rage = minf(100.0, rage + dmg * 0.9 * mult)
	if _client_cd <= 0.0:
		_client_cd = 2.5
		client_says((CLIENT_VASE_LINES if item == vase else CLIENT_HIT_LINES).pick_random())
	if dmg > 6.0 and randf() < 0.5 and item.holders.size() > 0:
		var h = item.holders.pick_random()
		say(h, MOVER_HIT_LINES.pick_random(), h.color.lightened(0.5))
	if item.is_broken() and item == vase and not stats.has("vase_broken"):
		stats["vase_broken"] = true
		show_center("THE VASE IS NOW A MOSAIC", 2.5)
	if rage >= 100.0:
		_lose()


func on_furniture_lost(item: Node) -> void:
	stats["fell"] += 1
	rage = minf(100.0, rage + 15.0)
	show_center("%s fell into the void.\n-30%% condition" % item.item_name, 2.5)
	client_says("Where did it GO?!")
	if rage >= 100.0:
		_lose()


func on_slip(mover: Node) -> void:
	stats["slips"] += 1
	sfx.play("slip", -4.0)
	say(mover, ["WHOA—BANANA!", "WHO LEFT A BANANA HERE?!", "My back!"].pick_random(), Art.hex("#FFE135"))


func _spawn_fluff(pos: Vector3, count: int, color: Color) -> void:
	for i in count:
		var rb := RigidBody3D.new()
		rb.mass = 0.05
		rb.collision_layer = 0
		rb.collision_mask = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3.ONE * 0.1
		cs.shape = sh
		rb.add_child(cs)
		Art.mesh_box(rb, Vector3.ZERO, Vector3.ONE * 0.1, color)
		rb.position = pos + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.4), randf_range(-0.4, 0.4))
		level.add_child(rb)
		rb.linear_velocity = Vector3(randf_range(-2, 2), randf_range(2, 4), randf_range(-2, 2))
		get_tree().create_timer(1.6).timeout.connect(rb.queue_free)


# ---------------------------------------------------------------- main loop

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SHIFT:
		var right: bool = event.location == KEY_LOCATION_RIGHT
		if right:
			Controls.right_shift_down = event.pressed
		else:
			Controls.left_shift_down = event.pressed
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			restart()
		elif state == State.INTRO and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			start()
		elif (state == State.WON or state == State.LOST) and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			restart()
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_BACK:
			restart()
		elif event.button_index == JOY_BUTTON_START or event.button_index == JOY_BUTTON_A:
			if state == State.INTRO:
				start()
			elif state == State.WON or state == State.LOST:
				restart()


func start() -> void:
	state = State.PLAYING
	time = 0.0
	sfx.play("ding", -6.0)
	show_center("GO! Get the couch upstairs!", 2.0)
	client_says("Hello? I'm up on the 9th floor, dear!")


func restart() -> void:
	for m in movers:
		m.release()
	build_level()


func _process(delta: float) -> void:
	var real_now := Time.get_ticks_msec() / 1000.0
	# speech bubbles follow their speakers
	for node in _bubbles.keys():
		var e: Dictionary = _bubbles[node]
		var label: Label3D = e["label"]
		if not is_instance_valid(node) or not is_instance_valid(label):
			_bubbles.erase(node)
			continue
		if real_now > e["until"]:
			label.visible = false
		else:
			label.global_position = node.global_position + Vector3(0, 1.6, 0)

	if state == State.PLAYING:
		time += delta
		_client_cd -= delta
		_voice_cd -= delta
		_update_rules(delta)

	_shake = maxf(0.0, _shake - delta * 1.5)
	_update_camera(delta, false)


func _update_rules(delta: float) -> void:
	# impatience
	if time > PAR_TIME:
		rage = minf(100.0, rage + delta * 0.6)
		if _client_cd <= 0.0 and randf() < delta * 0.1:
			_client_cd = 4.0
			client_says(CLIENT_IDLE_LINES.pick_random())
	if rage >= 100.0:
		_lose()
		return

	# chaos: Drill Guy
	if time > _next_drill and _drill_until < 0.0:
		_drill_until = time + 2.6
		stats["drills"] += 1
		sfx.play("drill", -6.0)
		say(drill_anchor, "BRRRRRRRRRRR", Art.hex("#FFB86B"), 2.6)
		show_center("Drill Guy is renovating.", 1.6)
	if _drill_until > 0.0:
		_shake = maxf(_shake, 0.12)
		_drill_jolt -= delta
		if _drill_jolt <= 0.0:
			_drill_jolt = 0.18
			for f in [couch, vase]:
				if f.holders.size() > 0:
					f.apply_central_impulse(Vector3(randf_range(-1, 1), randf_range(0, 0.5), randf_range(-1, 1)) * f.mass * 0.35)
		if time > _drill_until:
			_drill_until = -1.0
			_next_drill = time + randf_range(18.0, 28.0)

	# chaos: someone sneezes
	if time > _next_sneeze:
		var holding: Array = movers.filter(func(m): return m.held != null)
		if holding.size() > 0:
			stats["sneezes"] += 1
			sfx.play("achoo", -4.0)
			holding.pick_random().sneeze()
			_next_sneeze = time + randf_range(30.0, 45.0)
		else:
			_next_sneeze = time + 3.0

	# automatic shouting
	if _voice_cd <= 0.0 and couch.holders.size() > 0:
		if absf(couch.angular_velocity.y) > 1.8:
			_voice_cd = 4.0
			var m = couch.holders.pick_random()
			say(m, "PIVOT! PIVOT! PIVOOOT!", m.color.lightened(0.5))
		elif couch.holders.size() == 2:
			var a = couch.holders[0]
			var b2 = couch.holders[1]
			if a.global_position.distance_to(b2.global_position) > 3.6:
				_voice_cd = 4.0
				say(a, "To me!", a.color.lightened(0.5))
				say(b2, "No, MY me!", b2.color.lightened(0.5))

	# delivery check
	var in_zone := _in_zone(couch)
	hint = ""
	if in_zone:
		if couch.holders.size() > 0:
			hint = "Let go of the couch to deliver it!"
			_zone_timer = 0.0
		elif couch.linear_velocity.length() < 0.6:
			_zone_timer += delta
			hint = "Delivering..."
			if _zone_timer > 1.2:
				_win()
		else:
			_zone_timer = 0.0
	else:
		_zone_timer = 0.0


func _in_zone(item: Node3D) -> bool:
	var p := item.global_position
	return p.x > ZONE_MIN.x and p.x < ZONE_MAX.x and p.z > ZONE_MIN.z and p.z < ZONE_MAX.z and p.y > ZONE_MIN.y and p.y < ZONE_MAX.y


func _focus_point() -> Vector3:
	var sum := couch.global_position
	var count := 1.0
	for m in movers:
		sum += m.global_position
		count += 1.0
	return sum / count


func _update_camera(delta: float, snap: bool) -> void:
	if couch == null or movers.is_empty():
		return
	var focus := _focus_point()
	var spread := 0.0
	for m in movers:
		spread = maxf(spread, m.global_position.distance_to(focus))
	spread = maxf(spread, couch.global_position.distance_to(focus))
	var zoom := clampf(spread / 5.0, 1.0, 1.7)
	var k := 1.0 if snap else minf(1.0, delta * 3.0)
	_cam_target = _cam_target.lerp(focus, k)
	_cam_zoom = lerpf(_cam_zoom, zoom, k)
	var offset := Vector3(0, 11.0, -8.0) * _cam_zoom
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.4
	camera.global_position = _cam_target + offset + shake
	camera.global_basis = Basis.looking_at(-offset.normalized(), Vector3.UP)


# ---------------------------------------------------------------- endings

func _win() -> void:
	state = State.WON
	for m in movers:
		m.release()
	var vase_in := _in_zone(vase)
	var couch_pay: float = couch.value * couch.condition / 100.0
	var vase_pay: float = vase.value * vase.condition / 100.0 if vase_in else 0.0
	var time_bonus := maxf(0.0, PAR_TIME - time) * 0.5
	var total := couch_pay + vase_pay + time_bonus
	var quality: float = couch.condition / 100.0
	if vase_in:
		quality = (couch.condition * 0.7 + vase.condition * 0.3) / 100.0
	var stars := clampi(int(round(quality * 5.0 - rage / 35.0)), 1, 5)

	var achievements: Array = []
	if couch.condition < 5.0:
		achievements.append("We Still Got Paid — delivered a couch-shaped memory")
	if couch.condition >= 95.0:
		achievements.append("Zen Movers — barely a scratch")
	if time < 70.0:
		achievements.append("Express Delivery — under 70 seconds")
	if stats["slips"] > 0:
		achievements.append("Banana Victim — slipped %d time(s)" % stats["slips"])
	if stats["grip_breaks"] >= 8:
		achievements.append("Friendship Ended — lost grip %d times" % stats["grip_breaks"])
	if vase_in and vase.condition >= 90.0:
		achievements.append("Grandma Approves — the vase survived")
	if stats["fell"] > 0:
		achievements.append("Into the Void — something fell off the map")

	results = {
		"couch_cond": couch.condition,
		"vase_in": vase_in,
		"vase_cond": vase.condition,
		"couch_pay": couch_pay,
		"vase_pay": vase_pay,
		"time_bonus": time_bonus,
		"total": total,
		"stars": stars,
		"review": _review(stars, vase_in),
		"commentary": _commentary(),
		"achievements": achievements,
	}
	sfx.play("win", -3.0)
	client_says(["Finally.", "Well... it's here.", "I suppose that will do.", "Oh! It's lovely, dears!"][clampi(stars - 2, 0, 3)])


func _lose() -> void:
	if state != State.PLAYING:
		return
	state = State.LOST
	for m in movers:
		m.release()
	results = {
		"reason": "Mrs. Higgins called her nephew.\nHe's a lawyer.",
		"commentary": _commentary(),
	}
	sfx.play("lose", -3.0)
	client_says("THAT'S IT. I'm calling Bradley.")


func _review(stars: int, vase_in: bool) -> String:
	if couch.condition < 5.0:
		return "\"They delivered... something. It used to be a couch. 1/5\""
	if vase_in and vase.condition <= 0.0:
		return "\"Lovely boys. The vase is now a mosaic. I will be framing it. %d/5\"" % stars
	if stats["slips"] >= 2:
		return "\"One of them slipped on a banana. Twice. Where do they keep finding bananas? %d/5\"" % stars
	var by_stars := {
		1: "\"My cat now lives in the fridge. I don't know how that's related. 1/5\"",
		2: "\"Polite, but my walls look like a crime scene. 2/5\"",
		3: "\"The couch arrived. So did several new dents. 3/5\"",
		4: "\"Quick and only a little bit of screaming. 4/5\"",
		5: "\"Flawless. Suspiciously flawless. Are they even real movers? 5/5\"",
	}
	return by_stars[stars]


func _commentary() -> String:
	var hit: float = maxf(couch.biggest_hit, vase.biggest_hit)
	if hit > 7.0:
		return "\"AND THE COUCH MEETS THE WALL AT %d KM/H! UNBELIEVABLE! FOLKS, WE HAVE NEVER SEEN ANYTHING LIKE THIS!\"" % int(hit * 3.6)
	if stats["slips"] > 0:
		return "\"He steps on the banana... HE STEPS ON THE BANANA! A classic! A true classic!\""
	if stats["grip_breaks"] >= 4:
		return "\"They keep dropping it! %d times! Is this teamwork? I don't think this is teamwork!\"" % stats["grip_breaks"]
	if hit > 4.0:
		return "\"A solid bonk there. The client is not amused. The client is NEVER amused.\""
	return "\"Clean, careful, professional. Honestly? Boring. Fire them.\""


# ---------------------------------------------------------------- automated check

func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("PASS " if ok else "FAIL ") + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		_autotest_failed = true


func _run_autotest() -> void:
	await _wait_frames(10)
	start()
	await _wait_frames(30)
	var m1 = movers[0]
	var m2 = movers[1]

	# 1. walking
	var p0: Vector3 = m1.global_position
	m1.controls.force_move = Vector2(-1, 0)
	await _wait_frames(40)
	m1.controls.force_move = null
	_check("player 1 walks", m1.global_position.distance_to(p0) > 1.0, "moved %.2f m" % m1.global_position.distance_to(p0))
	m1.global_position = m1.spawn
	m1.linear_velocity = Vector3.ZERO
	await _wait_frames(20)

	# 2. jumping
	var y0: float = m1.global_position.y
	var top := y0
	m1.controls.force_jump = true
	for i in 30:
		await get_tree().physics_frame
		top = maxf(top, m1.global_position.y)
	m1.controls.force_jump = false
	_check("player 1 jumps", top > y0 + 0.6, "rose %.2f m" % (top - y0))
	await _wait_frames(40)

	# 3. one player cannot lift the couch alone
	couch.global_transform = couch.spawn
	couch.linear_velocity = Vector3.ZERO
	couch.angular_velocity = Vector3.ZERO
	m1.global_position = m1.spawn
	m2.global_position = m2.spawn
	await _wait_frames(20)
	m1.face_dir = Vector3(1, 0, 0)
	m1.controls.force_grab = true
	await _wait_frames(60)
	var one_hand_y: float = couch.global_position.y
	_check("player 1 grabs couch", couch.holders.size() == 1)
	_check("one player can't fully lift it", one_hand_y < 0.75, "couch y %.2f" % one_hand_y)

	# 4. two players lift it
	m2.face_dir = Vector3(-1, 0, 0)
	m2.controls.force_grab = true
	await _wait_frames(80)
	_check("both hold the couch", couch.holders.size() == 2)
	_check("two players lift it", couch.global_position.y > 0.65, "couch y %.2f" % couch.global_position.y)

	# 5. carry it toward the building together
	var cz: float = couch.global_position.z
	m1.controls.force_move = Vector2(0, 1)
	m2.controls.force_move = Vector2(0, 1)
	await _wait_frames(90)
	m1.controls.force_move = null
	m2.controls.force_move = null
	_check("carrying moves the couch", couch.global_position.z > cz + 1.5, "moved %.2f m" % (couch.global_position.z - cz))

	# 6. pulling apart breaks the grip
	m1.controls.force_move = Vector2(1, 0)
	m2.controls.force_move = Vector2(-1, 0)
	await _wait_frames(120)
	m1.controls.force_move = null
	m2.controls.force_move = null
	_check("pulling apart breaks a grip", stats["grip_breaks"] > 0, "breaks %d" % stats["grip_breaks"])
	m1.controls.force_grab = false
	m2.controls.force_grab = false
	await _wait_frames(60)

	# 7. a hard drop damages it
	var cond0: float = couch.condition
	couch.global_position = Vector3(0, 5.0, -5.0)
	couch.linear_velocity = Vector3.ZERO
	await _wait_frames(120)
	_check("hard drop damages couch", couch.condition < cond0, "%.1f -> %.1f, rage %.1f" % [cond0, couch.condition, rage])

	# 8. banana makes a player slip
	banana.global_position = Vector3(-2.6, 0.15, 4.4)
	banana.linear_velocity = Vector3.ZERO
	m2.global_position = Vector3(-2.6, 1.0, 3.0)
	m2.linear_velocity = Vector3.ZERO
	m2.controls.force_move = Vector2(0, 1)
	await _wait_frames(90)
	m2.controls.force_move = null
	_check("banana slip", stats["slips"] > 0, "slips %d" % stats["slips"])

	# 9. the vase: one player can lift it
	m1.global_position = Vector3(3.2, 0.95, -6.5)
	m1.linear_velocity = Vector3.ZERO
	m1.face_dir = Vector3(1, 0, 0)
	await _wait_frames(20)
	m1.controls.force_grab = true
	await _wait_frames(60)
	_check("one player lifts the vase", vase.holders.size() == 1 and vase.global_position.y > 0.9, "vase y %.2f" % vase.global_position.y)
	m1.controls.force_grab = false
	await _wait_frames(10)

	# 10. walk up the stairs
	m2.global_position = Vector3(-4.5, 1.2, 4.5)
	m2.linear_velocity = Vector3.ZERO
	await _wait_frames(20)
	var cam_left := Vector2(1, 0)  # camera looks toward +Z, so screen-right is world -X
	m2.controls.force_move = cam_left
	await _wait_frames(150)
	m2.controls.force_move = null
	_check("player climbs the stairs", m2.global_position.y > 2.0, "pos %s" % str(m2.global_position))

	# 11. delivery: place the couch on the rug
	rage = minf(rage, 40.0)
	couch.global_position = Vector3(-11, 3.6, 15)
	couch.global_basis = Basis()
	couch.linear_velocity = Vector3.ZERO
	couch.angular_velocity = Vector3.ZERO
	await _wait_frames(180)
	_check("couch on the rug wins the level", state == State.WON, "state %d" % state)
	if state == State.WON:
		print("RESULT total=$%d stars=%d review=%s" % [int(results["total"]), results["stars"], results["review"]])
		print("RESULT commentary=%s" % results["commentary"])

	# 12. restart works
	restart()
	await _wait_frames(30)
	_check("restart rebuilds the level", state == State.INTRO and couch.condition == 100.0)

	print("AUTOTEST " + ("FAILED" if _autotest_failed else "PASSED"))
	get_tree().quit(1 if _autotest_failed else 0)


# ---------------------------------------------------------------- screenshots (for the README)

func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("PIVOT_SHOTS_DIR")
	if dir == "":
		dir = "user://"
	get_viewport().get_texture().get_image().save_png(dir.path_join(file_name))
	print("saved " + file_name)


func _run_shots() -> void:
	await _wait_frames(30)
	await _shot("1_title.png")
	start()
	var m1 = movers[0]
	var m2 = movers[1]
	m1.face_dir = Vector3(1, 0, 0)
	m2.face_dir = Vector3(-1, 0, 0)
	m1.controls.force_grab = true
	m2.controls.force_grab = true
	await _wait_frames(60)
	m1.controls.force_move = Vector2(0, 1)
	m2.controls.force_move = Vector2(0, 1)
	await _wait_frames(70)
	m1.controls.force_move = Vector2(0.6, 1)
	m2.controls.force_move = Vector2(-0.6, 0.6)
	await _wait_frames(25)
	say(m1, "PIVOT! PIVOT!", m1.color.lightened(0.5), 5.0)
	say(m2, "To me! No, MY me!", m2.color.lightened(0.5), 5.0)
	client_says("CAREFUL! That couch belonged to my late husband!")
	await _wait_frames(10)
	await _shot("2_pivot.png")
	m1.controls.force_move = null
	m2.controls.force_move = null
	m1.controls.force_grab = false
	m2.controls.force_grab = false
	# stage a moment on the stairs
	for m in movers:
		m.release()
	await get_tree().physics_frame
	couch.global_transform = Transform3D(Basis(Vector3(0, 0, 1), -0.36), Vector3(-7.8, 2.2, 4.5))
	couch.linear_velocity = Vector3.ZERO
	couch.angular_velocity = Vector3.ZERO
	m1.global_position = Vector3(-10.2, 3.9, 4.5)
	m2.global_position = Vector3(-5.4, 1.9, 4.5)
	m1.face_dir = Vector3(1, 0, 0)
	m2.face_dir = Vector3(-1, 0, 0)
	await _wait_frames(4)
	m1.controls.force_grab = true
	m2.controls.force_grab = true
	await _wait_frames(40)
	_next_drill = time
	await _wait_frames(30)
	say(m2, "Lift with your legs!", m2.color.lightened(0.5), 4.0)
	await _shot("3_stairs.png")
	m1.controls.force_grab = false
	m2.controls.force_grab = false
	await _wait_frames(5)
	m1.global_position = Vector3(-12.5, 3.9, 13.0)
	m2.global_position = Vector3(-9.5, 3.9, 13.0)
	couch.global_position = Vector3(-11, 3.6, 15)
	couch.global_basis = Basis()
	couch.linear_velocity = Vector3.ZERO
	couch.condition = 64.0
	stats["slips"] = 1
	await _wait_frames(150)
	await _wait_frames(20)
	await _shot("4_results.png")
	get_tree().quit()
