## Title screen + session flow. The title screen shows the real level in the background.
extends Node

const Art = preload("res://scripts/art.gd")
const Level = preload("res://scripts/level.gd")
const WorldScript = preload("res://scripts/world.gd")
const AutotestScript = preload("res://scripts/autotest.gd")

var world: Node3D
var _menu_scene: Node3D
var _menu_cam: Camera3D
var _ui: Control
var _status: Label
var _name_edit: LineEdit
var _ip_edit: LineEdit
var _t := 0.0


func _ready() -> void:
	Net.session_started.connect(_start_world)
	Net.session_failed.connect(func(reason): _show_menu(reason))
	Net.session_ended.connect(func(reason): _show_menu(reason))
	if Net.has_arg("--autotest") or Net.has_arg("--shots") or Net.has_arg("--trailer"):
		Net.player_name = "Tester"
		Net.play_solo()
		return
	if Net.has_arg("--host"):
		Net.player_name = "Host"
		Net.host()
		return
	if Net.has_arg("--join"):
		Net.player_name = "Guest"
		Net.join(Net.arg_value("--join", "127.0.0.1"))
		return
	_show_menu("")


# ---------------------------------------------------------------- world

func _start_world() -> void:
	_clear_menu()
	if world != null:
		world.free()
	world = WorldScript.new()
	add_child(world)
	world.leave_requested.connect(func(): Net.end_session(""))
	if Net.has_arg("--autotest") or Net.has_arg("--shots") or Net.has_arg("--trailer") or Net.has_arg("--net-test"):
		var t = AutotestScript.new()
		t.world = world
		add_child(t)


# ---------------------------------------------------------------- menu

func _clear_menu() -> void:
	if _menu_scene != null:
		_menu_scene.queue_free()
		_menu_scene = null
	if _ui != null:
		_ui.queue_free()
		_ui = null


func _show_menu(message: String) -> void:
	if world != null:
		world.queue_free()
		world = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_menu()
	_build_menu_scene()
	_build_menu_ui(message)


func _build_menu_scene() -> void:
	_menu_scene = Node3D.new()
	add_child(_menu_scene)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color("#3D7BD9")
	psm.sky_horizon_color = Color("#F6C89F")
	psm.ground_horizon_color = Color("#F6C89F")
	sky.sky_material = psm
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
	Level.build(_menu_scene)
	# a little scene: two movers wrestling the couch out of the truck, the cat watching
	var couch := Art.model("couch")
	couch.position = Vector3(1.6, 1.0, 5.2)
	couch.rotation = Vector3(deg_to_rad(-12), deg_to_rad(25), deg_to_rad(8))
	_menu_scene.add_child(couch)
	for spec in [[Vector3(0.6, 0, 4.4), 0, 0.6], [Vector3(2.9, 0.55, 6.0), 1, -2.4], [Vector3(-1.6, 0, 3.0), 2, 2.2]]:
		var m := Art.model("mover")
		m.position = spec[0]
		m.rotation.y = spec[2]
		Art.recolor(m, "Body", Net.COLORS[spec[1]])
		_menu_scene.add_child(m)
	var cat := Art.model("cat")
	cat.position = Vector3(-0.6, 0, 1.6)
	cat.rotation.y = 0.8
	_menu_scene.add_child(cat)
	var banana := Art.model("banana")
	banana.position = Vector3(0.2, 0, 3.4)
	_menu_scene.add_child(banana)
	_menu_cam = Camera3D.new()
	_menu_cam.fov = 55
	_menu_scene.add_child(_menu_cam)
	_menu_cam.current = true


func _build_menu_ui(message: String) -> void:
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ui)
	_ui.theme = load("res://scripts/ui.gd").theme()
	var panel := PanelContainer.new()
	panel.rotation_degrees = -1.2
	panel.position = Vector2(60, 60)
	panel.custom_minimum_size = Vector2(460, 0)
	_ui.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var title := Label.new()
	title.text = "PIVOT!"
	title.add_theme_font_override("font", load("res://scripts/ui.gd").title())
	title.add_theme_font_size_override("font_size", 110)
	title.add_theme_color_override("font_color", Color("#FF7A1A"))
	title.add_theme_color_override("font_outline_color", Color("#1E2A3A"))
	title.add_theme_constant_override("outline_size", 26)
	v.add_child(title)
	var sub := Label.new()
	sub.text = "A Fragile Movers Inc. game  ·  rated 1.2 on Yelp"
	sub.add_theme_color_override("font_color", Color("#FFD23F"))
	sub.add_theme_font_size_override("font_size", 18)
	v.add_child(sub)
	var blurb := Label.new()
	blurb.text = "Carry the couch up to Mrs. Higgins. With friends. The elevator is broken."
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_font_size_override("font_size", 16)
	v.add_child(blurb)
	v.add_child(HSeparator.new())

	var nl := Label.new()
	nl.text = "Your name"
	v.add_child(nl)
	_name_edit = LineEdit.new()
	_name_edit.text = Net.player_name
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(0, 40)
	v.add_child(_name_edit)

	_button(v, "PLAY SOLO", func():
		_apply_name()
		_status.text = "Loading..."
		Net.play_solo())
	_button(v, "HOST ONLINE GAME", func():
		_apply_name()
		_status.text = "Starting server..."
		Net.host())
	var h := HBoxContainer.new()
	v.add_child(h)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "Host IP, e.g. 192.168.1.20"
	_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ip_edit.custom_minimum_size = Vector2(0, 44)
	h.add_child(_ip_edit)
	var jb := Button.new()
	jb.text = "JOIN"
	jb.custom_minimum_size = Vector2(110, 44)
	jb.add_theme_font_size_override("font_size", 20)
	jb.pressed.connect(func():
		_apply_name()
		if _ip_edit.text.strip_edges() == "":
			_status.text = "Type the host's IP first."
			return
		_status.text = "Connecting to %s..." % _ip_edit.text
		Net.join(_ip_edit.text))
	h.add_child(jb)
	_button(v, "QUIT", func(): get_tree().quit())

	_status = Label.new()
	_status.text = message
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", Color("#FFB3B3"))
	v.add_child(_status)
	var tip := Label.new()
	tip.text = "Online play: the host shares their IP (port %d, UDP).\nSame Wi-Fi works right away. Over the internet use port forwarding or a free virtual LAN (Radmin VPN, ZeroTier)." % Net.PORT
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.75, 0.8, 0.86))
	v.add_child(tip)


func _button(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(cb)
	parent.add_child(b)


func _apply_name() -> void:
	var n := _name_edit.text.strip_edges()
	Net.player_name = n if n != "" else "Mover"


func _process(delta: float) -> void:
	if _menu_cam != null and is_instance_valid(_menu_cam):
		_t += delta * 0.12
		var center := Vector3(0.8, 1.2, 3.5)
		var pos := center + Vector3(sin(_t) * 7.0 + 2.0, 2.4 + sin(_t * 0.7) * 0.4, 8.0 + cos(_t) * 2.0)
		_menu_cam.look_at_from_position(pos, center, Vector3.UP)
