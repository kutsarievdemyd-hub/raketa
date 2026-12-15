## Networking + shared settings (autoload "Net").
## Solo play uses Godot's offline peer, so the same code runs alone or online:
## the host (peer 1) simulates furniture and NPCs; every player moves their own mover.
extends Node

signal session_started
signal session_failed(reason: String)
signal session_ended(reason: String)
signal roster_changed
signal player_joined(id: int)
signal player_left(id: int)

const PORT := 7777
const MAX_PLAYERS := 4

const COLORS := [
	Color("#FF7A1A"),  # orange
	Color("#3BA7FF"),  # blue
	Color("#7ED957"),  # green
	Color("#C77DFF"),  # purple
]

var player_name: String = "Mover"
## which career job is being played (the host picks; clients get it when they join)
var job_id: int = 0
var mouse_sensitivity: float = 0.0022
var sfx_volume: float = 0.8
var music_volume: float = 0.6
const SETTINGS := "user://settings.cfg"
## peer id -> {"name": String, "color": int}
var roster: Dictionary = {}

var _args: PackedStringArray

## Game clock in seconds (sums frame deltas, so it also runs right in a fixed-fps recording).
var clock := 0.0


func now() -> float:
	return clock


func _ready() -> void:
	_args = OS.get_cmdline_user_args()
	_setup_input()
	_load_settings()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("Could not connect. Check the IP and that the host is running."))
	multiplayer.server_disconnected.connect(func(): end_session("The host left the game."))


func has_arg(a: String) -> bool:
	return a in _args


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
	_key("sprint", [KEY_SHIFT])
	_key("shout", [KEY_Q])
	_key("pause", [KEY_ESCAPE])
	_key("restart", [KEY_F5])
	_key("interact", [KEY_E])
	_key("hand_over", [KEY_G])
	_key("honk", [KEY_H])
	_key("strap", [KEY_F])
	_mouse("grab", MOUSE_BUTTON_LEFT)
	_mouse("throw", MOUSE_BUTTON_RIGHT)
	_mouse("pull", MOUSE_BUTTON_WHEEL_UP)
	_mouse("push", MOUSE_BUTTON_WHEEL_DOWN)
	_pad_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_pad_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_pad_button("jump", JOY_BUTTON_A)
	_pad_button("shout", JOY_BUTTON_Y)
	_pad_button("pause", JOY_BUTTON_START)
	_pad_button("interact", JOY_BUTTON_X)
	_pad_button("honk", JOY_BUTTON_B)
	_pad_button("strap", JOY_BUTTON_DPAD_UP)
	_pad_button("sprint", JOY_BUTTON_LEFT_STICK)
	_pad_axis("grab", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_pad_axis("throw", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_pad_button("pull", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_button("push", JOY_BUTTON_LEFT_SHOULDER)


# ---------------------------------------------------------------- sessions

func play_solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	roster = {1: {"name": player_name, "color": 0}}
	session_started.emit()


func host(port: int = PORT) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		_fail("Could not host on port %d (is another game already running?)." % port)
		return
	multiplayer.multiplayer_peer = peer
	roster = {1: {"name": player_name, "color": 0}}
	session_started.emit()


func join(ip: String, port: int = PORT) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip.strip_edges(), port)
	if err != OK:
		_fail("Could not start connecting to %s." % ip)
		return
	multiplayer.multiplayer_peer = peer


func end_session(reason: String = "") -> void:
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
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_failed.emit(reason)


func _on_connected() -> void:
	# say hello; the host answers with the job, then we build the world and get put in it
	_hello.rpc_id(1)


@rpc("any_peer", "reliable")
func _hello() -> void:
	if multiplayer.is_server():
		_welcome.rpc_id(multiplayer.get_remote_sender_id(), job_id)


@rpc("authority", "reliable")
func _welcome(job: int) -> void:
	job_id = job
	session_started.emit()
	_register.rpc_id(1, player_name)


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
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


func _process(delta: float) -> void:
	clock += delta


# ---------------------------------------------------------------- settings

func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		player_name = c.get_value("player", "name", player_name)
		mouse_sensitivity = c.get_value("input", "mouse", mouse_sensitivity)
		sfx_volume = c.get_value("audio", "sfx", sfx_volume)
		music_volume = c.get_value("audio", "music", music_volume)
		if c.get_value("video", "fullscreen", false) and not has_arg("--autotest"):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	apply_audio()


func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, sfx_volume)))


func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("player", "name", player_name)
	c.set_value("input", "mouse", mouse_sensitivity)
	c.set_value("audio", "sfx", sfx_volume)
	c.set_value("audio", "music", music_volume)
	c.set_value("video", "fullscreen", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	c.save(SETTINGS)
