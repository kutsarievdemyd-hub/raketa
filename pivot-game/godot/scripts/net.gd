## Networking + shared settings (autoload "Net").
## Solo play uses Godot's offline peer, so the same code runs alone or online:
## the host (peer 1) simulates furniture and NPCs; every player moves their own mover.
extends Node

const Pace = preload("res://scripts/pace.gd")
const Meet = preload("res://scripts/meet.gd")

signal session_started
signal session_failed(reason: String)
signal session_ended(reason: String)
signal roster_changed
signal player_joined(id: int)
signal player_left(id: int)

## Everybody in a game needs the same one: the town is built on each computer by itself.
const VERSION := "2027.1.7"
const PORT := 7777
const MAX_PLAYERS := 4
const FAR := 18000.0       # how far the cameras see (the sea goes on past the horizon)

const COLORS := [
	Color("#2F7FD6"),  # blue, like the truck
	Color("#F2B01E"),  # yellow
	Color("#4FAE4A"),  # green
	Color("#D8453B"),  # red
]

var player_name: String = "Mover"
## which career job is being played (the host picks; clients get it when they join)
var job_id: int = 0
var free_roam := false  # no job: drive (or take) anything, go anywhere
var opening_again := false   # (somebody would like to see how the story began once more: opening.gd)
var mouse_sensitivity: float = 0.0022
var sfx_volume: float = 0.8
var music_volume: float = 0.6
var subtitles: bool = true
## graphics quality: 0 low, 1 medium, 2 high, 3 ultra (Settings; --low or PIVOT_GFX override it)
var gfx: int = 2
const GFX_NAMES := ["Low", "Medium", "High", "Ultra"]
var gfx_auto := true             # the game picks it, by what the card can do (pace.gd)...
var gfx_for := ""                # ... and this is the card it was picked for
## the 3D picture is drawn at this share of the window's pixels and sharpened back up (FSR);
## by itself (pace.gd) unless the player picks a size
var auto_res: bool = true
var auto_step: int = -1         # where pace.gd left off
var parts := true                # arms, legs and heads come off when one's hit hard (parts.gd; the host's word goes)
var steady := true              # every picture's put together with the ones before it (FSR 2): nothing flickers far off
var render_scale: float = 1.0
var pace: Node = null
var meet: Node = null            # how friends find each other (meet.gd)
var warm: Node = null            # what gets things ready ahead of time (warm.gd)
var vsync: bool = true
var show_fps: bool = false
## what Dot from dispatch has already taught this player (she only explains things once)
var tutorial: Dictionary = {}
const SETTINGS := "user://settings.cfg"
## peer id -> {"name": String, "color": int}
var roster: Dictionary = {}

var _args: PackedStringArray

## Game clock in seconds (sums frame deltas, so it also runs right in a fixed-fps recording).
var clock := 0.0


func now() -> float:
	return clock


func _ready() -> void:
	# the physics runs 60 times a second and a laptop's screen draws 144 pictures or more: what moves
	# with the physics is drawn in between (Art.smooth turns it on for each of those things)
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# (a machine that can't keep up goes slow for a moment, instead of falling further and further behind)
	Engine.max_physics_steps_per_frame = 4 if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--autotest") else 8
	if not _find_surfaces():
		return
	get_tree().auto_accept_quit = false
	_args = OS.get_cmdline_user_args()
	_setup_input()
	_load_settings()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail(NOBODY))
	multiplayer.server_disconnected.connect(func(): end_session("The host left the game."))
	warm = preload("res://scripts/warm.gd").new()
	add_child(warm)
	meet = Meet.new()
	meet.name = "Meet"
	add_child(meet)


## The town's surfaces are most of the game's size and hardly ever change, so they may come in a
## file of their own (tools/surfaces_pack.gd; the number goes up when they do change): beside the
## game, or wherever else a browser may have left it.
const SURFACES := "SendAnyone_Textures_2"
const SURFACES_TOO := "FragileMovers_Textures_2"        # (the same, from before the game had its name)

func _find_surfaces() -> bool:
	var there := "res://assets/textures/town_skins.res"
	if ResourceLoader.exists(there) or OS.has_feature("editor"):
		return true
	var here := OS.get_executable_path().get_base_dir()
	for dir: String in [OS.get_environment("PIVOT_SURFACES"), here, here.get_base_dir(), here.get_base_dir().get_base_dir(),
			OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP), OS.get_user_data_dir()]:
		if dir == "" or not DirAccess.dir_exists_absolute(dir):
			continue
		for f in DirAccess.get_files_at(dir):
			# (a second download is called "… (1).pck")
			if (f.begins_with(SURFACES) or f.begins_with(SURFACES_TOO)) and f.ends_with(".pck") and ProjectSettings.load_resource_pack(dir.path_join(f), false) and ResourceLoader.exists(there):
				return true
	OS.alert("The file %s.pck is missing (or didn't download completely).\n\nPut it in the same folder as SendAnyone.exe and start the game again:\n%s" % [SURFACES, here], "Send Anyone!")
	OS.shell_open(here)
	OS.kill(OS.get_process_id())
	return false


func has_arg(a: String) -> bool:
	return a in _args


## A test, a screenshot tour or a trailer recording: not a person playing (keep the window as
## the command line set it, don't touch the player's settings).
func automated() -> bool:
	for a in ["--autotest", "--shots", "--jobshots", "--steamshots", "--trailer", "--trailer2", "--trailer3", "--net-test",
			"--menushot", "--look"]:
		if a in _args:
			return true
	return false


func arg_value(a: String, default: String = "") -> String:
	var i := _args.find(a)
	if i >= 0 and i + 1 < _args.size():
		return _args[i + 1]
	return default


# ---------------------------------------------------------------- input map

func _key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventMouseButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)


func _pad_button(action: String, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)


func _pad_axis(action: String, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)


func _setup_input() -> void:
	_key("move_forward", [KEY_W, KEY_UP])
	_key("move_back", [KEY_S, KEY_DOWN])
	_key("move_left", [KEY_A, KEY_LEFT])
	_key("move_right", [KEY_D, KEY_RIGHT])
	_key("jump", [KEY_SPACE])
	_key("dive", [KEY_CTRL, KEY_C])
	_key("sprint", [KEY_SHIFT])
	_key("shout", [KEY_Q])
	_key("pause", [KEY_ESCAPE])
	_key("restart", [KEY_F5])
	_key("interact", [KEY_E])
	_key("hand_over", [KEY_G])
	_key("gun", [KEY_R])
	_key("honk", [KEY_H])
	_key("strap", [KEY_F])
	_key("view", [KEY_V])
	_key("seat", [KEY_C])
	_key("tune", [KEY_T])
	_key("map", [KEY_M])
	_key("photo", [KEY_F12, KEY_P])
	# in the air: the throttle and the rudder on one side, the stick on the other (push it, and down goes the nose)
	_key("fly_power", [KEY_W])
	_key("fly_slow", [KEY_S])
	_key("fly_rudder_left", [KEY_A])
	_key("fly_rudder_right", [KEY_D])
	_key("fly_nose_down", [KEY_UP, KEY_KP_8])
	_key("fly_nose_up", [KEY_DOWN, KEY_KP_5, KEY_KP_2])
	_key("fly_left", [KEY_LEFT, KEY_KP_4])
	_key("fly_right", [KEY_RIGHT, KEY_KP_6])
	_mouse("grab", MOUSE_BUTTON_LEFT)
	_mouse("throw", MOUSE_BUTTON_RIGHT)
	_mouse("pull", MOUSE_BUTTON_WHEEL_UP)
	_mouse("push", MOUSE_BUTTON_WHEEL_DOWN)
	_pad_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_pad_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_pad_button("jump", JOY_BUTTON_A)
	_pad_button("dive", JOY_BUTTON_DPAD_LEFT)
	_pad_button("shout", JOY_BUTTON_Y)
	_pad_button("pause", JOY_BUTTON_START)
	_pad_button("interact", JOY_BUTTON_X)
	_pad_button("honk", JOY_BUTTON_B)
	_pad_button("strap", JOY_BUTTON_DPAD_UP)
	_pad_button("view", JOY_BUTTON_RIGHT_STICK)
	_pad_button("seat", JOY_BUTTON_DPAD_RIGHT)
	_pad_button("tune", JOY_BUTTON_DPAD_DOWN)
	_pad_button("map", JOY_BUTTON_BACK)
	_pad_button("sprint", JOY_BUTTON_LEFT_STICK)
	_pad_axis("grab", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_pad_axis("throw", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_pad_button("pull", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_button("push", JOY_BUTTON_LEFT_SHOULDER)
	_pad_axis("fly_power", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_pad_axis("fly_slow", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_pad_button("fly_rudder_left", JOY_BUTTON_LEFT_SHOULDER)
	_pad_button("fly_rudder_right", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_axis("fly_nose_down", JOY_AXIS_LEFT_Y, -1.0)
	_pad_axis("fly_nose_up", JOY_AXIS_LEFT_Y, 1.0)
	_pad_axis("fly_left", JOY_AXIS_LEFT_X, -1.0)
	_pad_axis("fly_right", JOY_AXIS_LEFT_X, 1.0)


# ---------------------------------------------------------------- sessions

func play_solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	roster = {1: {"name": player_name, "color": 0}}
	session_started.emit()


func host(port: int = PORT) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := FAILED
	for i in 8:          # (another game on this computer may have the first one)
		# (a few seats more than there are: whoever's too many gets told so)
		err = peer.create_server(port + i, MAX_PLAYERS + 3)
		if err == OK:
			port += i
			break
	if err != OK:
		_fail("Could not host on port %d (is another game already running?)." % port)
		return
	multiplayer.multiplayer_peer = peer
	roster = {1: {"name": player_name, "color": 0}}
	_coming.clear()
	if not automated() or OS.has_environment("PIVOT_MEET"):
		meet.open(port)
	session_started.emit()


const NOBODY := "Nobody answers there. Is your friend in the game already, hosting? If you're far away from each other, ask what it says in their pause menu (Escape)."

var _trying := 0          # msec: since when we've been knocking at somebody's door (0: we aren't)
var _coming := {}         # let in, but still building their town


func join(ip: String, port: int = PORT) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip.strip_edges(), port)
	if err != OK:
		_fail("Could not start connecting to %s." % ip)
		return
	multiplayer.multiplayer_peer = peer
	_trying = Time.get_ticks_msec()


func end_session(reason: String = "") -> void:
	meet.shut()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	roster.clear()
	session_ended.emit(reason)


func is_online() -> bool:
	return not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func player_count() -> int:
	return maxi(1, roster.size())


func _fail(reason: String) -> void:
	_trying = 0
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_failed.emit(reason)


func _on_connected() -> void:
	# say hello; the host answers with the job, then we build the world and get put in it
	_trying = 0
	_hello.rpc_id(1, VERSION)


@rpc("any_peer", "reliable")
func _hello(version: String = "?") -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_turn_away.rpc_id(id, "Your friend plays version %s and you have %s. You both need the same one." % [VERSION, version.left(12)])
	elif roster.size() + _coming.size() >= MAX_PLAYERS and not _coming.has(id):
		_turn_away.rpc_id(id, "The truck is full: no more than %d movers fit in." % MAX_PLAYERS)
	else:
		_coming[id] = true
		_welcome.rpc_id(id, job_id, free_roam)


@rpc("authority", "reliable")
func _turn_away(reason: String) -> void:
	_fail(reason)


@rpc("authority", "reliable")
func _welcome(job: int, free: bool = false) -> void:
	job_id = job
	free_roam = free
	await curtain(town_title())
	if not is_online() or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return   # (the host went home in the meantime)
	session_started.emit()
	_register.rpc_id(1, player_name)


## Building the town takes a computer several seconds, and it answers nobody meanwhile. ENet gives
## up on a silent player after about five, so a friend with a slower laptop never got in. While
## anyone may be building they get a minute or two; in the game, up to half a minute.
var _calm_at := 0   # msec: when whoever was building should be long done (0: nobody is)

func _on_peer_connected(id: int) -> void:
	_patience(id, true)
	_calm_at = Time.get_ticks_msec() + 90000


## The town is about to be built (again): here, and at everyone else's.
func town_coming() -> void:
	for id in multiplayer.get_peers():
		_patience(id, true)
	_calm_at = Time.get_ticks_msec() + 90000


func _patience(id: int, building: bool) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or (id != 1 and not multiplayer.is_server()):
		return   # (a guest only has the host on the line)
	enet.get_peer(id).set_timeout(32, 60000 if building else 15000, 120000 if building else 30000)


## Sends what's waiting right now (before a few seconds of building, not after).
func flush() -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.host != null:
		enet.host.flush()


# ---------------------------------------------------------------- the loading card

var _curtain: CanvasLayer

## Covers the screen while a town gets built. Await it: it comes back once the card has been drawn.
func curtain(title: String = "") -> void:
	if automated():
		return
	if _curtain == null:
		_curtain = preload("res://scripts/curtain.gd").new()
		add_child(_curtain)
	_curtain.up(title)
	_card_no += 1
	_lifting = false      # (whoever was about to take the last one away leaves this one alone)
	var n := _card_no
	await get_tree().process_frame
	await get_tree().process_frame
	# (nobody sees the town now: no point in drawing half of it over and over)
	if n == _card_no and not _lifting:
		get_viewport().disable_3d = true


## PIVOT_SLOW=1: says what took long. `t0` = Time.get_ticks_usec() when it began.
var _slow := OS.has_environment("PIVOT_SLOW")

var spent := {}           # what -> microseconds so far

func slow(t0: int, what: String, least := 6.0) -> void:
	if _slow:
		spent[what] = spent.get(what, 0) + Time.get_ticks_usec() - t0
	if _slow and Time.get_ticks_usec() - t0 > least * 1000.0:
		print("SLOW %6.1f ms  %s  (tick %d)" % [(Time.get_ticks_usec() - t0) / 1000.0, what, Engine.get_physics_frames()])


## Is the card up (and nobody can see, or do, anything yet)?
func covered() -> bool:
	return _curtain != null and _curtain.visible and not _curtain._going


## The builders of a town call this as they go: `k` of the way (0..1). The card's truck drives on,
## and the window goes on answering (Windows calls a window that doesn't "not responding").
var _step_at := 0
var _drawn_at := 0
var _lifting := false
var _card_no := 0        # counts how often it was put up
var _steps_told := -1.0
var _steps := OS.has_environment("PIVOT_STEPS")

func step(k: float, what: String = "") -> void:
	var now := Time.get_ticks_msec()
	if _steps:
		print("STEP %7d ms  +%5d  %.2f  %s" % [now, now - _step_at, k, what])
		_step_at = now
	if _curtain == null or not _curtain.visible or now - _drawn_at < 24:
		return
	_drawn_at = now
	_curtain.at(k)
	if not get_viewport().disable_3d:
		return      # (it's finished, and frames are going by again)
	DisplayServer.force_process_and_drop_events()
	RenderingServer.force_draw(true, 0.0)


## The town's there. The card goes once everything else is ready too: what the menu hadn't come to
## yet, and the graphics card, which sees all this for the first time.
func lift_curtain() -> void:
	if _curtain == null or not _curtain.visible or _lifting:
		return
	_lifting = true
	var n := _card_no
	get_viewport().disable_3d = false
	var world = get_tree().get_first_node_in_group("world")
	if world != null and warm != null:
		var t0 := Time.get_ticks_msec()
		while not warm.work(14.0) and Time.get_ticks_msec() - t0 < 20000:
			_curtain.at(0.92 + 0.03 * warm.done())
			await get_tree().process_frame
			if n != _card_no:
				return
		await warm.look_round(world, 9.0)
		if n == _card_no and is_instance_valid(world) and pace != null and gfx_auto and gfx_for != RenderingServer.get_video_adapter_name():
			await pace.tune(world)
			if n != _card_no:
				return
			if Pace.small_card():
				_toast("!", "ON THE SMALL GRAPHICS CARD", RenderingServer.get_video_adapter_name(), "Has this computer got a big one? Windows Settings, System, Display,\nGraphics: add Send Anyone! and pick High performance.", 14.0)
		if is_instance_valid(world) and world.opening != null:
			await world.opening.rehearse()
			if n != _card_no:
				return
	else:
		for i in 5:
			await get_tree().process_frame
	var t1 := Time.get_ticks_msec()
	while n == _card_no and not _curtain.arrived() and Time.get_ticks_msec() - t1 < 700:
		await get_tree().process_frame
	if n != _card_no:
		return      # (there's a new one up)
	_lifting = false
	_curtain.fade()


func _on_peer_disconnected(id: int) -> void:
	_coming.erase(id)
	if multiplayer.is_server() and roster.has(id):
		roster.erase(id)
		_sync_roster.rpc(roster)
		player_left.emit(id)


## A client tells the host its name; the host assigns a color and shares the roster.
@rpc("any_peer", "reliable")
func _register(pname: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	_coming.erase(id)
	var used: Array = []
	for v in roster.values():
		used.append(v["color"])
	var color := 0
	while color in used and color < COLORS.size() - 1:
		color += 1
	roster[id] = {"name": pname.substr(0, 16), "color": color}
	_sync_roster.rpc(roster)
	player_joined.emit(id)


@rpc("authority", "reliable", "call_local")
func _sync_roster(r: Dictionary) -> void:
	roster = r
	roster_changed.emit()


## What the loading card calls the town being built.
func town_title(job: int = job_id) -> String:
	return "Free roam" if free_roam else String(preload("res://scripts/jobs.gd").get_job(job)["title"])


func _process(delta: float) -> void:
	clock += delta
	if _trying > 0 and Time.get_ticks_msec() - _trying > 25000:
		_fail(NOBODY)
	if _calm_at > 0 and Time.get_ticks_msec() > _calm_at:
		_calm_at = 0
		for id in multiplayer.get_peers():
			_patience(id, false)
	if Input.is_action_just_pressed("photo") and not has_arg("--autotest"):
		var f := get_viewport().gui_get_focus_owner()
		if not (f is LineEdit or f is TextEdit):
			take_photo()


# ---------------------------------------------------------------- photo mode

## Saves a clean screenshot (the frame before the flash) to user://screenshots,
## with a camera flash and a "click" so it feels like a real snapshot.
func take_photo() -> void:
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var t := Time.get_datetime_dict_from_system()
	var path := "user://screenshots/send_anyone_%04d-%02d-%02d_%02d-%02d-%02d.png" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	img.save_png(path)
	_shutter()
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(flash)
	var thumb := TextureRect.new()
	thumb.texture = ImageTexture.create_from_image(img)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var vs := get_viewport().get_visible_rect().size
	thumb.size = Vector2(260, 146)
	thumb.position = Vector2(vs.x - 290, vs.y - 200)
	thumb.rotation_degrees = -3.0
	thumb.pivot_offset = thumb.size * 0.5
	var frame := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FBF7EF")
	sb.set_corner_radius_all(6)
	sb.shadow_size = 10
	sb.shadow_color = Color(0, 0, 0, 0.35)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size = thumb.size + Vector2(16, 44)
	frame.position = Vector2(-8, -8)
	frame.show_behind_parent = true
	thumb.add_child(frame)
	var lbl := Label.new()
	lbl.text = "Saved! (P / F12)"
	lbl.add_theme_color_override("font_color", Color("#232A33"))
	lbl.position = Vector2(0, thumb.size.y + 4)
	thumb.add_child(lbl)
	layer.add_child(thumb)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	tw.parallel().tween_property(thumb, "scale", Vector2.ONE, 0.25).from(Vector2(1.6, 1.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(thumb, "position:y", vs.y + 40, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(layer.queue_free)
	print("photo saved: ", ProjectSettings.globalize_path(path))


## A trophy slides in from the top-right corner for a few seconds.
func achievement_toast(title: String, desc: String) -> void:
	_toast("★", "ACHIEVEMENT UNLOCKED", title, desc, 3.6)
	_chime()


## The host's friends need this one (the pause menu has it too).
func code_toast(label: String, code: String) -> void:
	_toast("☎", label.to_upper() + " JOIN WITH", code, "Copied. Escape shows it again.", 9.0)


func _toast(icon: String, over: String, title: String, desc: String, secs: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 121
	add_child(layer)
	var vs := get_viewport().get_visible_rect().size
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FBF7EF")
	sb.border_color = Color("#F5B700")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 18
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_size = 12
	sb.shadow_color = Color(0, 0, 0, 0.3)
	card.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var cup := Label.new()
	cup.text = icon
	cup.add_theme_font_size_override("font_size", 46)
	cup.add_theme_color_override("font_color", Color("#F5B700"))
	cup.add_theme_color_override("font_outline_color", Color("#232A33"))
	cup.add_theme_constant_override("outline_size", 6)
	var dv = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	if dv != null:
		cup.add_theme_font_override("font", dv)
	row.add_child(cup)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	var head := Label.new()
	head.text = over
	head.add_theme_font_size_override("font_size", 13)
	head.add_theme_color_override("font_color", Color("#2BB3A3"))
	col.add_child(head)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color("#232A33"))
	var lilita = load("res://assets/fonts/LilitaOne-Regular.ttf")
	if lilita != null:
		t.add_theme_font_override("font", lilita)
	col.add_child(t)
	var d := Label.new()
	d.text = desc
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", Color("#232A33", 0.7))
	col.add_child(d)
	layer.add_child(card)
	card.reset_size()
	var w := card.get_combined_minimum_size().x
	card.position = Vector2(vs.x + 20, 24 + _toasts * 100)
	_toasts += 1
	var tw := create_tween()
	tw.tween_property(card, "position:x", vs.x - w - 24, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_property(card, "position:x", vs.x + 20, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_toasts = maxi(0, _toasts - 1)
		layer.queue_free())


var _toasts := 0


func _chime() -> void:
	var rate := 22050
	var notes := [784.0, 988.0, 1175.0, 1568.0]
	var n := int(rate * 0.75)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for k in notes.size():
			var st: float = k * 0.08
			if t >= st:
				var tt := t - st
				v += sin(TAU * notes[k] * tt) * exp(-tt * 6.0) * 0.22
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	var p := AudioStreamPlayer.new()
	p.stream = w
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _shutter() -> void:
	var rate := 22050
	var n := int(rate * 0.18)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		# two quick mechanical clicks
		var v := randf_range(-1.0, 1.0) * (exp(-t * 90.0) + 0.7 * exp(-maxf(0.0, t - 0.07) * 70.0) * float(t > 0.07))
		data.encode_s16(i * 2, int(clampf(v * 0.5, -1.0, 1.0) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	var p := AudioStreamPlayer.new()
	p.stream = w
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


# ---------------------------------------------------------------- settings

func _load_settings() -> void:
	var c := ConfigFile.new()
	var fullscreen := true  # the first time: the whole screen, whatever its size
	if c.load(SETTINGS) == OK:
		player_name = c.get_value("player", "name", player_name)
		mouse_sensitivity = c.get_value("input", "mouse", mouse_sensitivity)
		sfx_volume = c.get_value("audio", "sfx", sfx_volume)
		music_volume = c.get_value("audio", "music", music_volume)
		subtitles = c.get_value("audio", "subtitles", subtitles)
		tutorial = c.get_value("player", "tutorial", tutorial)
		gfx = clampi(int(c.get_value("video", "quality", gfx)), 0, GFX_NAMES.size() - 1)
		# (a file from before there was "Auto": the levels cost something else now, so it's measured once;
		# whoever picks one from then on keeps it)
		gfx_auto = bool(c.get_value("video", "quality_auto", true))
		gfx_for = String(c.get_value("video", "quality_on", ""))
		render_scale = clampf(float(c.get_value("video", "render_scale", render_scale)), 0.5, 1.0)
		auto_res = bool(c.get_value("video", "auto_res", auto_res))
		auto_step = int(c.get_value("video", "auto_step", auto_step))
		steady = bool(c.get_value("video", "steady", steady))
		parts = bool(c.get_value("game", "parts", parts))
		vsync = bool(c.get_value("video", "vsync", vsync))
		show_fps = bool(c.get_value("video", "show_fps", show_fps))
		fullscreen = bool(c.get_value("video", "fullscreen", fullscreen))
	if not automated():
		set_fullscreen(fullscreen)
	# tests run on a software renderer: keep them quick unless they're there to take pictures
	if has_arg("--low") or (has_arg("--autotest") and not has_arg("--look") and not has_arg("--menushot")):
		gfx = 0
	if OS.get_environment("PIVOT_GFX") != "":
		gfx = clampi(OS.get_environment("PIVOT_GFX").to_int(), 0, GFX_NAMES.size() - 1)
	apply_audio()
	if DisplayServer.get_name() != "headless":
		pace = Pace.new()
		pace.name = "Pace"
		add_child(pace)
		if not automated():
			apply_video()


func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, sfx_volume)))


## Is FSR 2 at work? Not on Low, nor on the little card that's built into a processor (there it costs more than it
## saves), nor in tests, unless they ask for it.
func steadied() -> bool:
	if automated() and OS.get_environment("PIVOT_STEADY") == "":
		return false
	return steady and gfx > 0 and (automated() or not Pace.small_card())


## V-Sync and the 3D resolution (FSR brings a smaller picture back up to the window).
func apply_video() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if not auto_res:
		set_scale(render_scale)
	if pace != null:
		pace.start(auto_res)


func set_scale(k: float) -> void:
	var vp := get_tree().root
	var steadies := steadied()
	# (FSR 2 at full size too: there it only steadies the picture, and nothing new has to be got ready in between)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if steadies else Viewport.SCALING_3D_MODE_FSR if k < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = k
	vp.fsr_sharpness = 0.25 if steadies else 0.35
	# (that a smaller picture needs sharper textures the engine knows by itself; any more, and far away they glitter)
	vp.texture_mipmap_bias = -0.4 if steadies else 0.0
	set_detail()


## How many pixels off a simpler version of something may be before the better one's drawn. (Pixels of the
## picture as it's drawn, not of the window it's blown up to: the engine only knows the window.)
func set_detail() -> void:
	var vp := get_tree().root
	vp.mesh_lod_threshold = [2.2, 1.6, 1.2, 1.0][gfx] / clampf(vp.scaling_3d_scale, 0.5, 1.0)


## Out of the game, at once: the engine's own tidying up can take its time, or never come to an
## end (its worker threads wait for each other now and then), and leave a frozen window behind.
func quit_game() -> void:
	save_settings()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		meet.shut()
		await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		while meet.busy() and Time.get_ticks_msec() - t0 < 1500:      # (the router shuts its door again)
			await get_tree().process_frame
	if OS.has_feature("template") and not automated():
		OS.kill(OS.get_process_id())
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


## Fullscreen is a borderless window over the whole screen; windowed always fits on the screen
## (a 1600x900 window on a laptop at 150 % scaling would have its bottom under the taskbar).
func set_fullscreen(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	fit_window()


func fit_window() -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	if usable.size.x < 200 or usable.size.y < 200:
		return
	var deco: Vector2i = DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var room: Vector2i = usable.size - deco - Vector2i(32, 32)
	var want := Vector2(1600, 900)
	var k := minf(1.0, minf(room.x / want.x, room.y / want.y))
	var sz := Vector2i(int(want.x * k), int(want.y * k))
	# (told to the window, not to the system behind its back: on Linux it never found out, went on
	# drawing for the old size, and the bottom of every picture was cut off)
	var win := get_window()
	win.size = sz
	# centre the whole window, title bar included, in the part of the screen the taskbar leaves
	var outer: Vector2i = sz + deco
	var top_left: Vector2i = usable.position + (usable.size - outer) / 2
	var inset: Vector2i = DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
	win.position = top_left + inset


func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("player", "name", player_name)
	c.set_value("input", "mouse", mouse_sensitivity)
	c.set_value("audio", "sfx", sfx_volume)
	c.set_value("audio", "music", music_volume)
	c.set_value("audio", "subtitles", subtitles)
	c.set_value("player", "tutorial", tutorial)
	c.set_value("video", "fullscreen", DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN])
	c.set_value("video", "quality", gfx)
	c.set_value("video", "quality_auto", gfx_auto)
	c.set_value("video", "quality_on", gfx_for)
	c.set_value("video", "render_scale", render_scale)
	c.set_value("video", "auto_res", auto_res)
	c.set_value("video", "auto_step", auto_step)
	c.set_value("video", "steady", steady)
	c.set_value("game", "parts", parts)
	c.set_value("video", "vsync", vsync)
	c.set_value("video", "show_fps", show_fps)
	c.save(SETTINGS)
