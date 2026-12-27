## Speech, as text. Nobody's voice is played. People out in the world get a comic speech
## bubble over their head (the HUD draws it: always readable, kept on screen and out of
## each other's way); Dot from dispatch and clients on the phone get a small message card in
## the bottom-left corner. System news ("Sam joined the crew") is a small note at the top.
## The crew never says a word: they're professionals.
extends Node

const Lines = preload("res://scripts/voice_lines.gd")
const RANGE := 26.0          # bubbles of people further away than this aren't drawn
const NEAR := 14.0           # a client this close talks to you in person, not on the phone
const MAX_BUBBLES := 4
const DOT := Color("#7FE0C8")
const CLIENT := Color("#FFC4E1")
const LAW := Color("#A9CBFF")

var world: Node
## speech bubbles: {"node", "who", "text", "color", "t0", "until", "h", "big"}
var bubbles: Array = []
## the cards in the corner, one per channel: "radio" (Dot), "phone" (the client) and "loud" (the police's helicopter)
## {"kind": "radio"|"phone"|"near"|"loud", "who", "text", "color", "t0", "until"}
var cards: Dictionary = {}
## small system notes at the top: {"text", "t0", "until"}
var notes: Array = []

var _queue: Array = []          # Dot's lines waiting for the radio
var _last: Dictionary = {}
var _said: Dictionary = {}      # group -> time last said (for cooldowns)
var _radio_free_at := 0.0


static func text(group: String, idx: int) -> String:
	var l: Array = Lines.LINES.get(group, [])
	return l[idx] if idx >= 0 and idx < l.size() else ""


static func count(group: String) -> int:
	return Lines.LINES.get(group, []).size()


## How long a line stays up: enough to read it twice, never forever.
static func read_time(line: String, lo: float = 2.2, hi: float = 7.0) -> float:
	return clampf(1.3 + line.length() * 0.062, lo, hi)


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


## Dot from dispatch, over the truck radio. Queued: Dot never talks over herself.
func radio(group: String, idx: int, urgent: bool = false) -> void:
	var line := text(group, idx)
	if line == "":
		return
	_said[group] = Net.now()
	var e := {"kind": "radio", "who": "DOT · DISPATCH", "text": line, "color": DOT}
	if urgent:
		_queue.push_front(e)
	else:
		_queue.append(e)
	while _queue.size() > 3:
		_queue.pop_back()


func radio_busy() -> bool:
	return cards.has("radio") or not _queue.is_empty()


## The client: in person if you're standing near them, otherwise on the phone.
func client(group: String, idx: int, who: String, node: Node3D) -> void:
	_said[group] = Net.now()
	var line := text(group, idx)
	if line == "":
		return
	var cam := get_viewport().get_camera_3d()
	if _valid(node) and cam != null and cam.global_position.distance_to(node.global_position) < NEAR:
		if on_screen(node.global_position + Vector3(0, _head(node), 0)):
			say(node, line, who, CLIENT, true)
			return
		_card("phone", {"kind": "near", "who": who.to_upper(), "text": line, "color": CLIENT})
		return
	_card("phone", {"kind": "phone", "who": who.to_upper(), "text": line, "color": CLIENT})


## Down from the police's helicopter, for the whole street to hear.
func loud(group: String, idx: int) -> void:
	_said[group] = Net.now()
	var line := text(group, idx)
	if line != "":
		_card("loud", {"kind": "loud", "who": "HELICOPTER", "text": line, "color": LAW})


## Someone out in the world says a line from a group. Returns how long the bubble stays up.
func at(node: Node3D, group: String, idx: int, who: String, color: Color, important: bool = false) -> float:
	_said[group] = Net.now()
	return say(node, text(group, idx), who, color, important)


## A bubble over `node` (a person, or an empty spot for someone behind a wall).
## Unimportant chatter respects Settings > Street chatter.
func say(node: Node3D, line: String, who: String, color: Color, important: bool = false) -> float:
	if line == "" or not _valid(node):
		return 0.0
	if not important and not Net.subtitles:
		return 0.0
	var secs := read_time(line)
	hide_bubble(node)
	if node.has_method("speak"):
		node.speak(secs * 0.7)       # (their mouth moves: folk.gd)
	var now := Net.now()
	bubbles.append({"node": node, "who": who, "text": line, "color": color, "t0": now,
		"until": now + secs, "h": _head(node), "big": important})
	while bubbles.size() > MAX_BUBBLES:
		var drop := 0
		for i in bubbles.size():
			if not bubbles[i]["big"]:
				drop = i
				break
		bubbles.remove_at(drop)
	var cam := get_viewport().get_camera_3d()
	if world != null and world.get("sfx") != null and cam != null \
			and cam.global_position.distance_to(node.global_position) < RANGE:
		world.sfx.play("pop", -15.0, randf_range(0.95, 1.12))
	return secs


func is_talking(node: Node) -> bool:
	for e in bubbles:
		if e["node"] == node:
			return true
	return false


func hide_bubble(node: Node) -> void:
	for i in range(bubbles.size() - 1, -1, -1):
		if bubbles[i]["node"] == node:
			bubbles.remove_at(i)


## News for the crew, not speech: a small note at the top of the screen.
func note(line: String, secs: float = 3.0) -> void:
	if line == "":
		return
	for e in notes:
		if e["text"] == line:
			e["until"] = Net.now() + secs
			return
	notes.append({"text": line, "t0": Net.now(), "until": Net.now() + secs})
	while notes.size() > 2:
		notes.pop_front()


## (the old name: system lines and anything without a speaker become notes)
func subtitle(_who: String, line: String, _color: Color, secs: float) -> void:
	note(line, secs)


func clear() -> void:
	_queue.clear()
	cards.clear()
	bubbles.clear()
	notes.clear()


func on_screen(pos: Vector3, margin: float = 30.0) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(pos):
		return false
	# (the screen centre, in whatever units unproject_position works in, is half its size)
	var full := cam.unproject_position(cam.global_position - cam.global_basis.z * 10.0) * 2.0
	return Rect2(Vector2.ZERO, full).grow(-margin).has_point(cam.unproject_position(pos))


func _card(channel: String, e: Dictionary) -> void:
	var now := Net.now()
	e["t0"] = now
	e["until"] = now + read_time(e["text"], 3.0, 9.5)
	cards[channel] = e
	if world != null and world.get("sfx") != null:
		world.sfx.play("buzz" if channel == "phone" else "radio_on", -13.0 if channel != "loud" else -7.0, randf_range(0.95, 1.05) * (0.6 if channel == "loud" else 1.0))


func _valid(node) -> bool:
	return node != null and is_instance_valid(node) and node.is_inside_tree()


## Where a bubble sits over someone (metres above their origin).
func _head(node: Node3D) -> float:
	if node.has_meta("bubble_h"):
		return float(node.get_meta("bubble_h"))
	if world != null and node == world.get("client_model"):
		return 2.25
	if node is RigidBody3D and node.get("kind") == "cat":
		return 0.8
	return 2.1


func _process(_delta: float) -> void:
	var now := Net.now()
	for i in range(bubbles.size() - 1, -1, -1):
		if now > float(bubbles[i]["until"]) or not _valid(bubbles[i]["node"]):
			bubbles.remove_at(i)
	for ch in cards.keys():
		if now > float(cards[ch]["until"]):
			cards.erase(ch)
			if ch == "radio":
				_radio_free_at = now + 0.35
	if not cards.has("radio") and not _queue.is_empty() and now >= _radio_free_at:
		_card("radio", _queue.pop_front())
	for i in range(notes.size() - 1, -1, -1):
		if now > float(notes[i]["until"]):
			notes.remove_at(i)
