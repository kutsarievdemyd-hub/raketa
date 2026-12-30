## Title screen + session flow. The title screen shows the real level in the background.
extends Node

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Pet = preload("res://scripts/pet.gd")
const Level = preload("res://scripts/level.gd")
const WorldScript = preload("res://scripts/world.gd")
const AutotestScript = preload("res://scripts/autotest.gd")
const Jobs = preload("res://scripts/jobs.gd")
const Heaven = preload("res://scripts/heaven.gd")
const Career = preload("res://scripts/career.gd")
const MenuScript = preload("res://scripts/menu.gd")
const TWIST_TEXT := {"drill": "a neighbour is drilling", "sneeze": "dusty: everyone sneezes", "karen": "Karen is on the stairs",
	"rush": "RUSH: much less time", "fragile": "everything is extra fragile", "heavy": "heavy stuff needs two people",
	"neighbour": "a nosy neighbour", "night": "night shift", "haunted": "the cargo is haunted",
	"hot": "the police want it back", "melts": "it's melting"}

var world: Node3D
var _menu_scene: Node3D
var _menu_cam: Camera3D
var _ui: Node
var _status: Label
var _name_edit: LineEdit
var _ip_edit: LineEdit
var _t := 0.0
var _shot_t := 0.0
var _job_info: Label
var _job_title: Label
var _job_buttons: Array = []
var _menu_movers: Array = []
var _menu_cat: Node3D
var _town := {}                  # the town behind the menu: the next game moves into it


func _ready() -> void:
	Net.session_started.connect(_start_world)
	Net.session_failed.connect(func(reason): _show_menu(reason))
	Net.session_ended.connect(func(reason): _show_menu(reason))
	Net.free_roam = Net.has_arg("--freeroam")
	if Net.has_arg("--autotest") or Net.has_arg("--shots") or Net.has_arg("--jobshots") or Net.has_arg("--steamshots") or Net.has_arg("--trailer") or Net.has_arg("--trailer2") or Net.has_arg("--trailer3"):
		Net.player_name = "Tester"
		Net.play_solo()
		return
	if Net.has_arg("--job"):
		Net.job_id = clampi(int(Net.arg_value("--job", "0")), 0, Jobs.count() - 1)
	if Net.has_arg("--host"):
		Net.player_name = "Host"
		Net.host()
		return
	if Net.has_arg("--join"):
		Net.player_name = "Guest"
		var to := Net.Meet.read(Net.arg_value("--join", "127.0.0.1"))
		Net.join(to.get("ip", "127.0.0.1"), to.get("port", Net.PORT))
		return
	await Net.curtain("")
	_show_menu("")


# ---------------------------------------------------------------- world

func _start_world() -> void:
	var town := _town
	_town = {}
	if town.get("root") != null and is_instance_valid(town["root"]):
		town["root"].get_parent().remove_child(town["root"])
	_clear_menu()
	if world != null:
		world.free()
	world = WorldScript.new()
	world.spare_town = town
	add_child(world)
	Net.lift_curtain()
	world.leave_requested.connect(func(): Net.end_session(""))
	if Net.has_arg("--autotest") or Net.has_arg("--shots") or Net.has_arg("--jobshots") or Net.has_arg("--steamshots") or Net.has_arg("--trailer") or Net.has_arg("--trailer2") or Net.has_arg("--trailer3") or Net.has_arg("--net-test"):
		var t = AutotestScript.new()
		t.name = "Autotest"
		t.world = world
		add_child(t)


# ---------------------------------------------------------------- menu

func _clear_menu() -> void:
	if _menu_scene != null:
		# out of the tree right away, so its town's physics bodies are gone before the game's town
		# is built: two whole towns at once is more bodies than the physics engine holds
		remove_child(_menu_scene)
		_menu_scene.queue_free()
		_menu_scene = null
	_town = {}
	if _ui != null:
		_ui.queue_free()
		_ui = null


func _show_menu(message: String) -> void:
	var left := world != null
	if not left and _ui != null and not _ui.leaving:
		_ui._set_status(message)   # (we didn't get anywhere: the menu is still up)
		Net.lift_curtain()         # (the host went home while our card was coming down)
		return
	if world != null:
		world.queue_free()
		world = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_menu()
	if left:
		# the town the game was in goes at the end of this frame (we may be inside one of its own
		# buttons, so it can't just be pulled out): build the menu's town after that
		await get_tree().process_frame
		await Net.curtain("Back to the office")
	_build_menu_scene()
	_build_menu_ui(message)
	Net.lift_curtain()


func _build_menu_scene() -> void:
	_menu_movers.clear()
	_menu_scene = Node3D.new()
	add_child(_menu_scene)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = Heaven.material()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	_menu_scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32.0, 145.0, 0.0)
	sun.light_color = Color("#FFE0B8")
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	_menu_scene.add_child(sun)
	var town := Node3D.new()
	town.name = "Level"
	_menu_scene.add_child(town)
	_town = {"root": town, "anchors": Level.build(town), "gfx": Net.gfx}
	# a little scene: two movers wrestling the couch out of the truck, the cat watching
	var couch := Art.model("couch")
	couch.position = Vector3(1.6, 1.0, 5.2)
	couch.rotation = Vector3(deg_to_rad(-12), deg_to_rad(25), deg_to_rad(8))
	_menu_scene.add_child(couch)
	for spec in [[Vector3(0.6, 0, 4.4), 0, 0.6, "carry"], [Vector3(2.9, 0.55, 6.0), 1, -2.4, "carry"], [Vector3(-1.6, 0, 3.0), 2, 2.2, "akimbo"]]:
		var m := Folk.make(["mover", "mover2", "mover3"][spec[1]], 0)
		m.position = spec[0]
		m.rotation.y = spec[2]
		m.colour(Net.COLORS[spec[1]])
		_menu_scene.add_child(m)
		m.act(spec[3])
		_menu_movers.append(m)
	_menu_cat = Pet.make("cat_grey", 0)
	_menu_cat.position = Vector3(-0.6, 0, 1.6)
	_menu_cat.rotation.y = 0.8
	_menu_cat.act("sit")
	_menu_scene.add_child(_menu_cat)
	var banana := Art.model("banana")
	banana.position = Vector3(0.2, 0, 3.4)
	_menu_scene.add_child(banana)
	_menu_cam = Camera3D.new()
	_menu_cam.far = Net.FAR
	_menu_cam.fov = 55
	_menu_scene.add_child(_menu_cam)
	_menu_cam.current = true


func _build_menu_ui(message: String) -> void:
	_ui = MenuScript.new()
	_ui.main = self
	_ui.message = message
	add_child(_ui)


func start_solo() -> void:
	Net.save_settings()
	_ui.fade_out()
	await Net.curtain(Net.town_title())
	Net.play_solo()


func start_host() -> void:
	Net.save_settings()
	_ui.fade_out()
	await Net.curtain(Net.town_title())
	Net.host()


func join(ip: String, port: int = Net.PORT) -> void:
	Net.save_settings()
	Net.join(ip, port)


## A job was picked: the movers outside the window hop, the cat looks up.
func hop() -> void:
	for i in _menu_movers.size():
		var m: Node3D = _menu_movers[i]
		if not is_instance_valid(m):
			continue
		var y0: float = m.get_meta("y0", m.position.y)
		m.set_meta("y0", y0)
		var tw := create_tween()
		tw.tween_interval(i * 0.07)
		m.act("cheer")
		tw.tween_property(m, "position:y", y0 + 0.45, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "position:y", y0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.2)
		tw.tween_callback(m.act.bind("carry" if i < 2 else "akimbo"))


func _process(delta: float) -> void:
	if is_instance_valid(_menu_scene) and is_instance_valid(_menu_cam) and _menu_cam.current:
		Folk.tick(delta, _menu_cam.global_position)
		_menu_cat.step(delta)
	if Net.has_arg("--menushot") and _ui != null:
		if _shot_t == 0.0:
			match OS.get_environment("PIVOT_MENU_SCREEN"):
				"online": _ui._open_tab("online")
				"settings": _ui._open_tab("settings")
				"trophies": _ui._open_tab("trophies")
				"photo":
					Net.achievement_toast("Insurance Fraud", "Tip the truck over.")
		_shot_t += delta
		if _shot_t > 4.0 and _shot_t < 100.0:
			_shot_t = 1000.0
			var dir := OS.get_environment("PIVOT_SHOTS_DIR")
			var tag := OS.get_environment("PIVOT_MENU_SCREEN")
			get_viewport().get_texture().get_image().save_png((dir if dir != "" else ".") + "/00_menu%s.png" % tag)
			get_tree().quit()
	if _menu_cam != null and is_instance_valid(_menu_cam):
		_t += delta * 0.12
		var center := Vector3(0.8, 1.2, 3.5)
		var pos := center + Vector3(sin(_t) * 7.0 + 2.0, 2.4 + sin(_t * 0.7) * 0.4, 8.0 + cos(_t) * 2.0)
		_menu_cam.look_at_from_position(pos, center, Vector3.UP)
