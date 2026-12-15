## Voices: people say their lines out loud (clips made by tools/make_voice.py) instead of
## popping text over the game. Dispatch talks over the truck radio (2D, one line at a time),
## the client phones in (2D through a phone filter, or in person when you're close), and
## everybody else is positional. Subtitles are optional and sit small at the bottom.
extends Node

const Lines = preload("res://scripts/voice_lines.gd")
const MOVERS := ["mover1", "mover2", "mover3", "mover4"]
const SUB_RANGE := 24.0         # subtitles for people further away than this aren't shown

var world: Node
## subtitles on screen: {"who", "text", "color", "until"}; the HUD draws them
var subs: Array = []
## who is talking right now (node -> until): the HUD/world can show a little speech icon
var talking: Dictionary = {}

var _radio: AudioStreamPlayer
var _phone: AudioStreamPlayer
var _queue: Array = []          # dispatch lines waiting: [group, idx]
var _p3d: Array = []
var _follow: Dictionary = {}    # 3D player -> node it follows
var _n3 := 0
var _last: Dictionary = {}
var _cache: Dictionary = {}
var _said: Dictionary = {}      # group -> time last said (for cooldowns)


func _ready() -> void:
	_radio = AudioStreamPlayer.new()
	_radio.volume_db = -1.0
	add_child(_radio)
	_radio.finished.connect(_next_radio)
	_phone = AudioStreamPlayer.new()
	_phone.bus = _phone_bus()
	add_child(_phone)
	for i in 8:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 48.0
		p.volume_db = 2.0
		add_child(p)
		_p3d.append(p)


static func _phone_bus() -> StringName:
	if AudioServer.get_bus_index("Phone") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Phone")
		AudioServer.set_bus_send(i, "Master")
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 380.0
		AudioServer.add_bus_effect(i, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 3100.0
		AudioServer.add_bus_effect(i, lp)
		var d := AudioEffectDistortion.new()
		d.mode = AudioEffectDistortion.MODE_CLIP
		d.drive = 0.12
		d.post_gain = -2.0
		AudioServer.add_bus_effect(i, d)
	return &"Phone"


static func text(group: String, idx: int) -> String:
	var l: Array = Lines.LINES.get(group, [])
	return l[idx] if idx >= 0 and idx < l.size() else ""


static func count(group: String) -> int:
	return Lines.LINES.get(group, []).size()


static func has_voice(group: String, voice: String) -> bool:
	return voice in Lines.VOICES.get(group, [])


## A random line from a group, never the same one twice in a row.
func pick(group: String) -> int:
	var n := count(group)
	if n <= 1:
		return 0
	var i := randi() % n
	if i == _last.get(group, -1):
		i = (i + 1 + randi() % (n - 1)) % n
	_last[group] = i
	return i


## Seconds since this group was last said (by anyone, on this machine).
func since(group: String) -> float:
	return Net.now() - float(_said.get(group, -999.0))


func clip(voice: String, group: String, idx: int) -> AudioStream:
	var path := "res://assets/voice/%s/%s_%d.ogg" % [voice, group, idx]
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## Dispatch, over the truck radio. Queued: Dot never talks over herself.
func radio(group: String, idx: int, urgent: bool = false) -> void:
	if text(group, idx) == "":
		return
	_said[group] = Net.now()
	if urgent:
		_queue.push_front([group, idx])
	else:
		_queue.append([group, idx])
	while _queue.size() > 3:
		_queue.pop_back()
	if not _radio.playing:
		_next_radio()


func radio_busy() -> bool:
	return _radio.playing or not _queue.is_empty()


func _next_radio() -> void:
	if _queue.is_empty():
		return
	var e: Array = _queue.pop_front()
	var s := clip("dot", e[0], e[1])
	var secs := 2.5
	if world != null and world.sfx != null:
		world.sfx.play("radio_on", -12.0, randf_range(0.95, 1.05))
	if s != null:
		_radio.stream = s
		_radio.play()
		secs = s.get_length()
	else:
		# no clip: still show the line for a moment, then move on
		get_tree().create_timer(2.5).timeout.connect(_next_radio)
	subtitle("Dot (dispatch)", text(e[0], e[1]), Color("#7FE0C8"), secs)


## The client, on the phone (or right there, if you're standing next to them).
func client(voice: String, group: String, idx: int, who: String, node: Node3D) -> void:
	_said[group] = Net.now()
	var cam := get_viewport().get_camera_3d()
	if node != null and is_instance_valid(node) and node.is_inside_tree() and cam != null \
			and cam.global_position.distance_to(node.global_position) < 14.0:
		at(node, voice, group, idx, who, Color("#FFC4E1"), true)
		return
	var s := clip(voice, group, idx)
	var secs := 2.5
	if s != null:
		_phone.stream = s
		_phone.play()
		secs = s.get_length()
	subtitle(who + " (phone)", text(group, idx), Color("#FFC4E1"), secs)


## Someone out in the world says a line where they stand (and keeps saying it as they move).
func at(node: Node3D, voice: String, group: String, idx: int, who: String, color: Color, always_sub: bool = false) -> float:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return 0.0
	_said[group] = Net.now()
	var s := clip(voice, group, idx)
	var secs := 1.8
	if s != null:
		var p: AudioStreamPlayer3D = _p3d[_n3]
		_n3 = (_n3 + 1) % _p3d.size()
		p.stream = s
		p.pitch_scale = 1.0
		p.global_position = node.global_position + Vector3(0, 1.5, 0)
		p.play()
		_follow[p] = node
		secs = s.get_length()
	talking[node] = Net.now() + secs
	if world != null and world.has_method("_bubble") and node != world.get("client_model"):
		world._bubble(node, world.SPEAKING, color, secs)
	var cam := get_viewport().get_camera_3d()
	if always_sub or (cam != null and cam.global_position.distance_to(node.global_position) < SUB_RANGE):
		subtitle(who, text(group, idx), color, secs)
	return secs


func subtitle(who: String, line: String, color: Color, secs: float) -> void:
	if line == "":
		return
	# the same speaker saying something new replaces their old line
	for i in range(subs.size() - 1, -1, -1):
		if subs[i]["who"] == who:
			subs.remove_at(i)
	subs.append({"who": who, "text": line, "color": color, "until": Net.now() + secs + 1.2})
	while subs.size() > 3:
		subs.pop_front()


func clear() -> void:
	_queue.clear()
	_radio.stop()
	_phone.stop()
	for p in _p3d:
		p.stop()
	_follow.clear()
	subs.clear()
	talking.clear()


func _process(_delta: float) -> void:
	var now := Net.now()
	for p in _follow.keys():
		var n = _follow[p]
		if not p.playing or n == null or not is_instance_valid(n) or not n.is_inside_tree():
			_follow.erase(p)
			continue
		p.global_position = n.global_position + Vector3(0, 1.5, 0)
	for i in range(subs.size() - 1, -1, -1):
		if now > subs[i]["until"]:
			subs.remove_at(i)
	for n in talking.keys():
		if now > talking[n] or not is_instance_valid(n):
			talking.erase(n)
