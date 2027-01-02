## The map (M): the whole world from above, with the railways, who's where, where the job goes, and a mark one can put
## anywhere to be shown the way (hud.gd points at it, along the roads if there are any).
## The picture is what the game itself looks like from straight above (PIVOT_LOOK=chart, tools/make_chart.py).
extends Control

const City = preload("res://scripts/city.gd")
const Rails = preload("res://scripts/rails.gd")
const Roads = preload("res://scripts/roads.gd")
const SettingsUI = preload("res://scripts/settings_ui.gd")
const UI = preload("res://scripts/ui.gd")

const PICTURE := "res://assets/ui/chart.webp"
const WORLD := Rect2(-1780.0, -1240.0, 3000.0, 2520.0)      # what's on it (x, z)
const SEA := Color("#2F7FA6")
const CLOSEST := 3.2                                         # pixels a metre
const LINES := {"palm": Color("#FFD23F"), "snow": Color("#7FD4FF"), "crate": Color("#C9CFD6"), "volcano": Color("#F0504A"), "cove": Color("#5FCB6B")}

## Names that lie across the land: [what, x, z, how big].
const LANDS := [["PIVOT CITY", 20, 105, 34], ["CRATE ISLAND", 700, 100, 24], ["CLAMSHELL COVE", 30, 850, 26], ["PALM ISLE", -330, -800, 28],
	["CHILLBLAINE", 800, -700, 28], ["LAVALAND ISLAND", 900, 850, 28], ["UPPER CRUST", 520, 265, 22], ["THE MAINLAND", -1000, 60, 32],
	["LOWER BACKACHE", -592, 90, 18]]

## [sort, what, x, z, from how close up it has its name (pixels a metre)].
const PLACES := [
	["depot", "The movers' depot", -195, 202, 0.0], ["police", "13th Precinct", -197, 148, 0.7], ["train", "Pivot Central", 316, 108, 0.3],
	["train", "Crate Island station", 640, 108, 0.7], ["train", "Palm Point", -88, -690, 0.5], ["train", "Numb Toe Halt", 704, -517, 0.5],
	["train", "Hot Foot Station", 762, 621, 0.5], ["train", "The Cove", 231, 877, 0.5],
	["plane", "Pivot International", -290, 60, 0.3], ["plane", "Palm Isle airstrip", -330, -640, 0.5],
	["boat", "Pier 9", 60, 372, 0.5], ["boat", "Cove quay", 62, 772, 0.6], ["boat", "Chillblaine landing", 730, -480, 0.7], ["boat", "Lava landing", 604, 688, 0.6],
	["wheel", "LAVALAND", 752, 712, 0.0], ["wheel", "Fairly Fun Fair", 186, 105, 0.6], ["star", "Droppit Lake", 58, 233, 0.8], ["star", "The skate park", 186, 41, 0.9],
	["star", "Granny's kart track", 312, 267, 0.6], ["star", "The drive-in", -200, 277, 0.7], ["star", "The Deep End", 313, -59, 0.6], ["star", "The flea market", 313, 45, 0.6], ["star", "The allotments", 313, 172, 0.5], ["star", "Box Town", 620, 10, 0.6], ["star", "The Claw", 605, 150, 0.6], ["star", "The Biggest Crate", 638, 163, 0.6], ["star", "The All-Exclusive", -20, -800, 0.6], ["star", "The Tortoise Derby", -62, -706, 0.5],
	["star", "Faulty Towers", 405, 340, 0.5], ["flag", "Crusty Country Club", 530, 340, 0.5], ["star", "The Ever Given Up", 690, 262, 0.4],
	["star", "Mount Returnmore", 868, 40, 0.4], ["boat", "Yacht Sea Club", 316, 140, 0.8], ["star", "The Pier Pressure", 154, -205, 0.6],
	["star", "Backache Farm", -758, -40, 0.5], ["star", "Stiff Neck Dairy", -849, 482, 0.5], ["star", "Sore Thumb Orchard", -680, 396, 0.5],
	["star", "The roadside diner", -472, 301, 0.5], ["star", "The sawmill", -1024, -165, 0.5], ["star", "The camp site", -1074, 79, 0.5],
	["star", "The scrapyard", -505, -123, 0.6], ["star", "The Giant Couch", -920, -251, 0.0], ["star", "The quarry", -1310, 45, 0.5],
	["star", "The observatory", -1290, -400, 0.0], ["star", "The square", 742, -575, 0.8], ["star", "The ski lift", 787, -630, 0.7],
	["star", "The summit", 866, -942, 0.0], ["star", "The igloos", 934, -655, 0.6], ["star", "The crater", 948, 946, 0.0],
	["star", "The jungle temple", 1070, 736, 0.0], ["star", "The lighthouse", 321, 721, 0.0], ["star", "The lookout", -535, -700, 0.5],
	["star", "Barnacle Row", -52, 735, 0.5], ["star", "Bridge Over Troubled Cargo", 562, 235, 0.6],
	["star", "Stoolhenge", -155, 836, 0.5], ["star", "The foghorn", 139, 1055, 0.5], ["star", "The Uninsured", 22, 1101, 0.6],
	["boat", "What Floats Your Boat", 57, -232, 0.6], ["boat", "Boaty McBorrowed", -20, -777, 0.7], ["boat", "Boat Voyage", 564, 672, 0.6],
	["boat", "Cold Feet Marina", 702, -444, 0.6], ["boat", "Sink or Swan", -200, -430, 0.6]]
const PAINT := {"depot": Color("#FFD23F"), "police": Color("#3FA9F5"), "train": Color("#2BB3A3"), "plane": Color("#5B8DEF"), "boat": Color("#2E6FBF"),
	"wheel": Color("#F0504A"), "flag": Color("#5FCB6B"), "star": Color("#FFF6E5")}

var world: Node
var is_map := true             # (hud.gd: Dot's cards stay where they are)
var mid := Vector2.ZERO        # what's in the middle of it
var k := 0.6                   # pixels a metre
var _k := 0.6                  # ...on its way there
var _hold := Vector2.INF       # where that keeps still on the screen while it's zooming, and
var _spot := Vector2.ZERO      # what's there
var _down := Vector2.INF
var _drag := false
var _pic: Texture2D
var _way := PackedVector3Array()
var _way_t := 0.0
var _all: Array = []           # (_places)
var _keys := false             # (moved with the stick: the middle's the pointer)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SettingsUI.make_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ResourceLoader.load_threaded_request(PICTURE)
	var p := _me()
	mid = Vector2(p.x, p.z)
	k = 0.9
	_k = k
	if not world.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.sfx.play("whoosh", -14.0, 1.4)


func close() -> void:
	if world.hud.tuner == self:
		world.hud.tuner = null
		world.hud.tuner_gone = Engine.get_physics_frames() + 1
	if not world.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


## Where they are: what they sit in, or they themselves.
func _me() -> Vector3:
	var p = world.local_player()
	return p.global_position if p != null else Vector3.ZERO


## The least it's zoomed out to: all of it, and a little sea round it.
func _least() -> float:
	return minf(size.x / (WORLD.size.x + 200.0), size.y / (WORLD.size.y + 200.0))


func _to(x: float, z: float) -> Vector2:
	return (Vector2(x, z) - mid) * k + size * 0.5


func _from(p: Vector2) -> Vector2:
	return (p - size * 0.5) / k + mid


func _zoom(by: float, at: Vector2) -> void:
	_k = clampf(_k * by, _least(), CLOSEST)
	_hold = at
	_spot = _from(at)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		_keys = false
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom(1.25, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom(0.8, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_down = e.position
				_drag = false
			else:
				if not _drag and _down != Vector2.INF:
					put_mark(e.position)
				_down = Vector2.INF
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			world.hud.unmark()
			_way = PackedVector3Array()
		accept_event()
	elif e is InputEventMouseMotion:
		_keys = false
		if _down != Vector2.INF and (_drag or e.position.distance_to(_down) > 6.0):
			_drag = true
			mid -= e.relative / k
			_hold = Vector2.INF
		accept_event()
	elif e is InputEventMagnifyGesture:
		_zoom(e.factor, e.position)
	elif e is InputEventPanGesture:
		mid += e.delta * 12.0 / k


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		close()
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_A:
			put_mark(size * 0.5)
		elif e.button_index == JOY_BUTTON_B:
			close()
		elif e.button_index == JOY_BUTTON_X:
			world.hud.unmark()
			_way = PackedVector3Array()
		else:
			return
		get_viewport().set_input_as_handled()


## A click: the mark goes there (onto the place it's nearly on), or away, if that's where it was.
func put_mark(at: Vector2) -> void:
	var hud = world.hud
	if hud.mark != Vector3.INF and _to(hud.mark.x, hud.mark.z).distance_to(at) < 16.0:
		hud.unmark()
		_way = PackedVector3Array()
		return
	var w := _from(at)
	if not WORLD.has_point(w):
		return
	var p := _nearby(at)
	var name := "Your mark"
	if not p.is_empty():
		w = Vector2(p[2], p[3])
		name = p[1]
	hud.set_mark(Vector3(w.x, 0.0, w.y), name)
	_way_t = 0.0


## The place whose badge is there (on the screen).
func _nearby(at: Vector2) -> Array:
	var best: Array = []
	var d := 18.0
	for e: Array in _places():
		var q := _to(e[2], e[3]).distance_to(at)
		if q < d and _badged(e):
			d = q
			best = e
	return best


func _badged(e: Array) -> bool:
	if e[0] == "favour" and world.anchors["favours"].state[e[5]] == 2:
		return false
	return not e[0] in ["star", "race", "favour"] or k > float(e[4]) * 0.6


## All there is on it: the places, and on a day off where the races start (races.gd).
func _places() -> Array:
	var r = world.anchors.get("races") if world.get("anchors") != null else null
	if r == null or not world.free_roam:
		return PLACES
	if _all.is_empty():
		_all = PLACES.duplicate()
		for i in r.COURSES.size():
			var at: Vector3 = r.start(i)[0]
			var b: Array = r.book(i)
			_all.append(["race", r.COURSES[i][1], at.x, at.z, 0.5, i, b[1]])
		var f = world.anchors.get("favours")
		if f != null:
			for i in f.LIST.size():
				_all.append(["favour", f.LIST[i]["title"], f.LIST[i]["at"][0], f.LIST[i]["at"][1], 0.7, i])
	return _all


func _process(delta: float) -> void:
	if world == null or not is_instance_valid(world):
		return
	var stick := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	stick = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) if stick == Vector2.ZERO else stick
	if stick.length() > 0.2:
		_keys = true
		_hold = Vector2.INF
		mid += stick * delta * 900.0 / k
	var closer := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if absf(closer) > 0.1:
		_zoom(1.0 + closer * delta * 2.5, size * 0.5)
	_k = clampf(_k, _least(), CLOSEST)
	if absf(_k - k) > 0.0005:
		k = lerpf(k, _k, 1.0 - exp(-delta * 16.0))
		if _hold != Vector2.INF:
			mid = _spot - (_hold - size * 0.5) / k
	mid = mid.clamp(WORLD.position, WORLD.end)
	if _pic == null and ResourceLoader.load_threaded_get_status(PICTURE) == ResourceLoader.THREAD_LOAD_LOADED:
		_pic = ResourceLoader.load_threaded_get(PICTURE)
	_way_t -= delta
	if _way_t <= 0.0:
		_way_t = 1.0
		var to := _goal()
		_way = PackedVector3Array()
		if to != Vector3.INF:
			_way = Roads.path(_me(), to)
	queue_redraw()


## Where they're going: their mark, or where the job wants them.
func _goal() -> Vector3:
	if world.hud.mark != Vector3.INF:
		return world.hud.mark
	if world.free_roam and world.anchors.get("favours") != null:
		var on: Array = world.anchors["favours"].aim()
		return on[1] if not on.is_empty() else Vector3.INF
	if world.free_roam or world.truck == null or not world.anchors.has("dropoff"):
		return Vector3.INF
	return world.stops[world.next_stop()]["at"]


# ---------------------------------------------------------------- what it looks like

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	var a := _to(WORLD.position.x, WORLD.position.y)
	if _pic != null:
		draw_texture_rect(_pic, Rect2(a, WORLD.size * k), false)
	if world == null or not is_instance_valid(world) or world.hud == null:
		return
	_draw_rails()
	_draw_way()
	_draw_names()
	_draw_crosses()
	_draw_places()
	_draw_job()
	_draw_who()
	_draw_mark()
	_draw_frame()


func _draw_rails() -> void:
	var wide := clampf(k * 3.2, 2.0, 6.0)
	for l: String in LINES:
		var ps: PackedVector3Array = Rails.dense(l)[0]
		var step := 6 if k > 1.2 else 12
		var out := PackedVector2Array()
		for i in range(0, ps.size() + step - 1, step):
			var p := ps[mini(i, ps.size() - 1)]
			out.append(_to(p.x, p.z))
		draw_polyline(out, Color(UI.INK, 0.85), wide + 2.5, true)
		draw_polyline(out, LINES[l], wide, true)
	var r = world.anchors.get("trains")
	if r == null or not is_instance_valid(r):
		return
	for t in r.trains:
		if t.line == r.shut:
			continue
		var p: Vector3 = Rails.at(t.line, clampf(t.s - t.long * 0.5, 0.0, Rails.length(t.line)))[0]
		_badge(_to(p.x, p.z), "train", LINES[t.line], 9.0)


func _draw_way() -> void:
	var to := _goal()
	if to == Vector3.INF:
		return
	var here := _me()
	if _way.size() < 2:
		draw_dashed_line(_to(here.x, here.z), _to(to.x, to.z), UI.CREAM, 3.0, 12.0)
		return
	var out := PackedVector2Array()
	for p in _way:
		out.append(_to(p.x, p.z))
	draw_polyline(out, UI.INK, clampf(k * 7.0, 6.0, 13.0), true)
	draw_polyline(out, UI.BLUE, clampf(k * 7.0, 6.0, 13.0) - 3.0, true)
	# (the last bit, off the road)
	draw_dashed_line(out[out.size() - 1], _to(to.x, to.z), UI.CREAM, 3.0, 10.0)


func _word(font: Font, at: Vector2, text: String, px: int, col: Color, round := 6) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	at.x -= w * 0.5
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, round, Color(UI.INK, col.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw_names() -> void:
	var f := UI.title()
	var fade := clampf((2.1 - k) / 0.7, 0.0, 1.0)      # (close up they're in the way)
	for e: Array in LANDS:
		if fade > 0.0 and (int(e[3]) >= 22 or k > 0.5):
			_word(f, _to(e[1], e[2]), e[0], int(clampf(float(e[3]) * (0.55 + k * 0.7), 13.0, 46.0)), Color(UI.CREAM, fade), 9)
	# the streets of the town
	if k > 1.05:
		var b := UI.bold()
		var px := int(clampf(k * 9.0, 12.0, 20.0))
		var see := Rect2(_from(Vector2.ZERO), size / k).grow(20.0)
		for i in City.ROAD_Z.size():
			var z := float(City.ROAD_Z[i])
			if z > see.position.y and z < see.end.y:
				for x: float in [-134.0, 58.0, 250.0]:
					_word(b, _to(x, z) + Vector2(0, px * 0.35), City.NAMES_X[i], px, Color(1, 1, 1, 0.92), 5)
		for i in City.ROAD_X.size():
			var x := float(City.ROAD_X[i])
			if x > see.position.x and x < see.end.x:
				for z: float in [-86.0, 105.0, 297.0]:
					draw_set_transform(_to(x, z), -PI / 2, Vector2.ONE)
					_word(b, Vector2(0, px * 0.35), City.NAMES_Z[i], px, Color(1, 1, 1, 0.92), 5)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## X marks the spot (treasure.gd): until somebody's been there with a shovel.
func _draw_crosses() -> void:
	var t = world.anchors.get("treasure") if world.get("anchors") != null else null
	if t == null or k < 0.3:
		return
	var r := clampf(k * 6.0, 4.0, 9.0)
	for q: Vector3 in t.left():
		var p := _to(q.x, q.z)
		for turn in 2:
			for how: Array in [[r * 0.75 + 2.0, Color(0.12, 0.10, 0.10, 0.75)], [r * 0.45, Color("#E8402F")]]:
				var a := Vector2(r, r * 0.9) if turn == 0 else Vector2(r * 0.95, -r)
				draw_line(p - a, p + a, how[1], how[0], true)


func _draw_places() -> void:
	var b := UI.bold()
	var over := _nearby(get_local_mouse_position() if not _keys else size * 0.5)
	for e: Array in _places():
		if not _badged(e):
			continue
		var p := _to(e[2], e[3])
		if p.x < -80.0 or p.y < -40.0 or p.x > size.x + 80.0 or p.y > size.y + 40.0:
			continue
		var on := not over.is_empty() and over == e
		if e[0] == "race":
			if on:
				_draw_course(int(e[5]))
			_badge(p, "race", world.anchors["races"].PAINT[e[6]], 14.0 if on else 10.0)
		elif e[0] == "favour":
			_badge(p, "favour", UI.YELLOW if world.anchors["favours"].state[e[5]] == 1 else UI.CREAM, 14.0 if on else 9.0)
		else:
			_badge(p, e[0], PAINT[e[0]], 14.0 if on else 11.0)
		if on or k > maxf(float(e[4]), 0.45):
			_word(b, p + Vector2(0, 28), e[1], 15, UI.CREAM, 6)


## The way of a race, while the pointer's on where it starts.
func _draw_course(i: int) -> void:
	var w: Dictionary = world.anchors["races"].way(i)
	if w.is_empty():
		return
	var line: PackedVector3Array = w["line"]
	var out := PackedVector2Array()
	for j in range(0, line.size(), 3):
		out.append(_to(line[j].x, line[j].z))
	out.append(_to(line[line.size() - 1].x, line[line.size() - 1].z))
	draw_polyline(out, UI.INK, clampf(k * 7.0, 6.0, 12.0), true)
	draw_polyline(out, UI.YELLOW, clampf(k * 7.0, 6.0, 12.0) - 3.0, true)
	var e := out[out.size() - 1]
	draw_circle(e, 8.0, UI.INK, true, -1.0, true)
	draw_circle(e, 5.0, UI.CREAM, true, -1.0, true)


func _draw_job() -> void:
	if world.free_roam or world.truck == null or not world.anchors.has("dropoff"):
		return
	var b := UI.bold()
	var pick: Vector3 = world.anchors["pickup"]
	_pin(_to(pick.x, pick.z), UI.YELLOW, "")
	_word(b, _to(pick.x, pick.z) + Vector2(0, 18), "PICKUP", 14, UI.YELLOW)
	for i in world.stops.size():
		var s: Dictionary = world.stops[i]
		_pin(_to(s["at"].x, s["at"].z), s["col"], char(65 + i) if world.stops.size() > 1 else "")
		_word(b, _to(s["at"].x, s["at"].z) + Vector2(0, 18), String(s["name"]).to_upper(), 14, UI.CREAM)


func _draw_who() -> void:
	var b := UI.bold()
	var t = world.truck
	if t != null and is_instance_valid(t):
		_badge(_to(t.global_position.x, t.global_position.z), {"ship": "boat", "boat": "boat", "plane": "plane", "train": "train"}.get(t.kind, "truck"), UI.YELLOW, 12.0)
	for id in world.players:
		var p = world.players[id]
		if not is_instance_valid(p):
			continue
		var on = p.vehicle if p.seat >= 0 and p.vehicle != null else null
		var at := _to(p.global_position.x, p.global_position.z)
		var yaw: float = on.global_rotation.y if on != null else p.yaw
		if p == world.local_player():
			var beat := 0.5 + 0.5 * sin(Net.now() * 4.0)
			draw_circle(at, 17.0 + beat * 5.0, Color(UI.CREAM, 0.28 * (1.0 - beat * 0.6)))
			_arrow(at, yaw, 15.0, UI.INK)
			_arrow(at, yaw, 11.0, UI.CREAM)
		else:
			_arrow(at, yaw, 13.0, UI.INK)
			_arrow(at, yaw, 9.5, p.color)
			_word(b, at + Vector2(0, -16), p.pname, 15, UI.CREAM)


func _draw_mark() -> void:
	var m: Vector3 = world.hud.mark
	if m == Vector3.INF:
		return
	_pin(_to(m.x, m.z), UI.RED, "")


func _arrow(at: Vector2, yaw: float, r: float, col: Color) -> void:
	# (yaw 0 is north, up; it turns to the left)
	draw_colored_polygon(Transform2D(-yaw, at) * PackedVector2Array([Vector2(0, -r * 1.25), Vector2(r * 0.85, r * 0.9), Vector2(0, r * 0.45), Vector2(-r * 0.85, r * 0.9)]), col)


func _pin(at: Vector2, col: Color, letter: String) -> void:
	for e: Array in [[2.5, UI.INK], [0.0, col]]:
		var g: float = e[0]
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, g * 1.6), at + Vector2(-9.0 - g, -15.0), at + Vector2(9.0 + g, -15.0)]), e[1])
		draw_circle(at + Vector2(0, -20), 11.0 + g, e[1], true, -1.0, true)
	if letter == "":
		draw_circle(at + Vector2(0, -20), 4.5, UI.INK, true, -1.0, true)
	else:
		draw_string(UI.bold(), at + Vector2(-11, -14), letter, HORIZONTAL_ALIGNMENT_CENTER, 22, 17, UI.INK)


## A round badge with a little picture in it.
func _badge(at: Vector2, sort: String, col: Color, r: float) -> void:
	if at.x < -20.0 or at.y < -20.0 or at.x > size.x + 20.0 or at.y > size.y + 20.0:
		return
	if sort == "star":
		r *= 0.62
	draw_circle(at, r + 2.0, UI.INK, true, -1.0, true)
	draw_circle(at, r, col, true, -1.0, true)
	var s := r / 11.0
	var m := Transform2D(0.0, Vector2(s, s), 0.0, at)
	var ink := UI.INK
	match sort:
		"train":
			_box(m, -5, -6, 10, 10, ink)
			_box(m, -3.5, -4.5, 3, 3.4, col)
			_box(m, 0.5, -4.5, 3, 3.4, col)
			_box(m, -5.5, 5, 3, 2, ink)
			_box(m, 2.5, 5, 3, 2, ink)
		"plane":
			draw_colored_polygon(m * PackedVector2Array([Vector2(0, -8), Vector2(1.5, -4), Vector2(1.5, -1.5), Vector2(8, 2), Vector2(8, 3.8), Vector2(1.5, 2), Vector2(1.1, 5), Vector2(3.4, 6.8),
				Vector2(3.4, 8), Vector2(-3.4, 8), Vector2(-3.4, 6.8), Vector2(-1.1, 5), Vector2(-1.5, 2), Vector2(-8, 3.8), Vector2(-8, 2), Vector2(-1.5, -1.5), Vector2(-1.5, -4)]), ink)
		"boat":
			draw_colored_polygon(m * PackedVector2Array([Vector2(-7.5, 1.5), Vector2(7.5, 1.5), Vector2(4.5, 6), Vector2(-5, 6)]), ink)
			draw_colored_polygon(m * PackedVector2Array([Vector2(-0.6, -7.5), Vector2(-0.6, 0.2), Vector2(-5.5, 0.2)]), ink)
			draw_colored_polygon(m * PackedVector2Array([Vector2(0.8, -6), Vector2(4.8, 0.2), Vector2(0.8, 0.2)]), ink)
		"truck":
			_box(m, -7, -4.5, 8.5, 7.5, ink)
			_box(m, 2.3, -2, 4.7, 5, ink)
			draw_circle(m * Vector2(-4, 4), 2.0 * s, ink)
			draw_circle(m * Vector2(4.2, 4), 2.0 * s, ink)
		"depot":
			draw_colored_polygon(m * PackedVector2Array([Vector2(-7.5, -1), Vector2(0, -7), Vector2(7.5, -1)]), ink)
			_box(m, -5.5, -1, 11, 6.5, ink)
			_box(m, -3, 1, 6, 4.5, col)
		"police":
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(Vector2.from_angle(-PI / 2 + i * PI / 5) * (7.6 if i % 2 == 0 else 3.3))
			draw_colored_polygon(m * pts, ink)
		"wheel":
			draw_arc(at, 6.5 * s, 0.0, TAU, 20, ink, 1.8 * s, true)
			for i in 4:
				var d := Vector2.from_angle(i * PI / 4 + 0.2) * 6.5 * s
				draw_line(at - d, at + d, ink, 1.4 * s, true)
		"race":
			_box(m, -5.5, -7, 1.6, 13.5, ink)
			for i in 12:
				if (i % 4 + i / 4) % 2 == 0:
					_box(m, -3.9 + 2.5 * (i % 4), -7 + 2.5 * (i / 4), 2.5, 2.5, ink)
		"favour":
			_box(m, -6.5, -6.0, 13, 8.5, ink)
			draw_colored_polygon(m * PackedVector2Array([Vector2(-3.5, 2.4), Vector2(1.5, 2.4), Vector2(-4.0, 6.5)]), ink)
			_box(m, -1.0, -4.8, 2, 3.6, col)
			_box(m, -1.0, -0.4, 2, 1.8, col)
		"flag":
			_box(m, -3.5, -7, 1.6, 13.5, ink)
			draw_colored_polygon(m * PackedVector2Array([Vector2(-2, -7), Vector2(6, -4), Vector2(-2, -1)]), ink)


func _box(m: Transform2D, x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_colored_polygon(m * PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), col)


func _draw_frame() -> void:
	var t := UI.title()
	var b := UI.bold()
	draw_style_box(UI.card(UI.CREAM, 18, 4, 6), Rect2(22, 18, 330, 92))
	draw_string_outline(t, Vector2(42, 58), "THE MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 9, UI.INK)
	draw_string(t, Vector2(42, 58), "THE MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.YELLOW)
	draw_string(b, Vector2(42, 90), "Not to scale. Nothing here is.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.INK)
	# what the pointer's at
	var ptr := size * 0.5 if _keys else get_local_mouse_position()
	if _keys:
		draw_arc(ptr, 9.0, 0.0, TAU, 24, UI.INK, 5.0, true)
		draw_arc(ptr, 9.0, 0.0, TAU, 24, UI.CREAM, 2.5, true)
	var w := _from(ptr)
	var what := _what(ptr, w)
	var here := _me()
	var far := Vector2(here.x, here.z).distance_to(w)
	var line := "%s   %s" % [what, "%d m" % int(far) if far < 1000.0 else "%.1f km" % (far / 1000.0)]
	var tw := b.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_style_box(UI.flat(Color(UI.SLATE, 0.92), 16), Rect2(size.x * 0.5 - tw * 0.5 - 18, 22, tw + 36, 36))
	draw_string(b, Vector2(size.x * 0.5 - tw * 0.5, 46), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.CREAM)
	# the keys
	var keys := [["Click", "mark a place"], ["Drag", "look around"], ["Wheel", "closer"], ["M", "fold it up"]]
	if _keys:
		keys = [["A", "mark a place"], ["Stick", "look around"], ["Triggers", "closer"], ["B", "fold it up"]]
	if world.hud.mark != Vector3.INF and not _keys:
		keys.insert(1, ["Right click", "take it off"])
	var x := 0.0
	for e: Array in keys:
		x += b.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + b.get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 52.0
	draw_style_box(UI.flat(Color(UI.SLATE, 0.92), 18), Rect2(size.x * 0.5 - x * 0.5 - 6, size.y - 58, x + 4, 40))
	x = size.x * 0.5 - x * 0.5 + 6.0
	for e: Array in keys:
		var kw := b.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0
		draw_style_box(UI.flat(UI.CREAM, 8), Rect2(x, size.y - 51, kw, 26))
		draw_string(b, Vector2(x + 8, size.y - 32), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.INK)
		draw_string(b, Vector2(x + kw + 8, size.y - 32), e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.CREAM)
		x += kw + b.get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 36.0
	# the railways
	var y := size.y - 58.0 - LINES.size() * 24.0
	draw_style_box(UI.flat(Color(UI.SLATE, 0.92), 16), Rect2(22, y - 16, 178, LINES.size() * 24.0 + 28.0))
	for l: String in LINES:
		draw_line(Vector2(38, y + 9), Vector2(68, y + 9), LINES[l], 5.0, true)
		draw_string(b, Vector2(78, y + 15), {"palm": "Palm Isle", "snow": "Chillblaine", "crate": "Crate Island", "volcano": "LAVALAND", "cove": "The Cove"}[l], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.CREAM)
		y += 24.0


## What's there, in a word or two.
func _what(at: Vector2, w: Vector2) -> String:
	var p := _nearby(at)
	if not p.is_empty():
		if p[0] == "race":
			var r = world.anchors["races"]
			var b: Array = r.book(p[5])
			return "%s  (%s, %.1f km%s)" % [p[1], {"road": "a race", "sea": "a race for boats", "air": "a race for planes"}[r.COURSES[p[5]][2]], float(r.way(p[5]).get("long", 0.0)) / 1000.0, ", best %s" % r.clock(b[0]) if b[0] > 0.0 else ""]
		if p[0] == "favour":
			var f: Dictionary = world.anchors["favours"].LIST[p[5]]
			return "%s  (%s wants a favour, $%d)" % [p[1], f["name"] if f["name"] != "" else "Somebody", f["pay"]]
		return p[1]
	if Rect2(-172.0, -124.7, 460.0, 460.0).has_point(w):
		for i in City.ROAD_Z.size():
			if absf(w.y - float(City.ROAD_Z[i])) < 6.0:
				return City.NAMES_X[i]
		for i in City.ROAD_X.size():
			if absf(w.x - float(City.ROAD_X[i])) < 6.0:
				return City.NAMES_Z[i]
	if Roads.ready():
		var n := Roads.nearest(Vector3(w.x, Roads.Isle.height(w.x, w.y), w.y), 7.0)
		if not n.is_empty() and n[0].name != "":
			return n[0].name
	return "Somewhere"
