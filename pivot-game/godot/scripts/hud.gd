## On-screen interface: crosshair, grab prompts, the job ticket (time, money, items),
## Mrs. Higgins' rage card, messages, the pause menu and the results screen.
## Everything is drawn as chunky, slightly tilted "sticker" cards.
extends Control

const UI = preload("res://scripts/ui.gd")
const Career = preload("res://scripts/career.gd")
const INK := UI.INK
const CREAM := UI.CREAM

var world: Node
var paused: bool = false

var _menu: PanelContainer
var _session_start: float = 0.0
var _hint_seen := ""
var _last_line: String = ""
var _line_pop: float = 0.0
var _shown_rage: float = 0.0
var _shown_money: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme()
	_session_start = Net.now()
	_build_menu()


func _build_menu() -> void:
	_menu = PanelContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.custom_minimum_size = Vector2(440, 0)
	_menu.position = Vector2(-220, -250)
	add_child(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_menu.add_child(v)
	var t := Label.new()
	t.text = "COFFEE BREAK"
	t.add_theme_font_override("font", UI.title())
	t.add_theme_font_size_override("font_size", 46)
	t.add_theme_color_override("font_color", UI.YELLOW)
	t.add_theme_constant_override("outline_size", 12)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := Label.new()
	sub.text = "(unpaid, as always)"
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", UI.PINK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var info := Label.new()
	info.name = "Info"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 16)
	v.add_child(info)
	var sl := Label.new()
	sl.text = "Mouse sensitivity"
	sl.add_theme_font_size_override("font_size", 17)
	v.add_child(sl)
	var slider := HSlider.new()
	slider.min_value = 0.0006
	slider.max_value = 0.006
	slider.step = 0.0001
	slider.value = Net.mouse_sensitivity
	slider.value_changed.connect(func(x): Net.mouse_sensitivity = x)
	v.add_child(slider)
	for spec in [["Back to work", _resume], ["Restart job (host)", _restart], ["Leave to menu", _leave], ["Quit game", func(): get_tree().quit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 50)
		b.pressed.connect(spec[1])
		v.add_child(b)
	_menu.visible = false


func _resume() -> void:
	paused = false
	_menu.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	if multiplayer.is_server():
		world.restart()
	_resume()


func _leave() -> void:
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.leave_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		paused = not paused
		_menu.visible = paused
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
		if paused:
			var info: Label = _menu.find_child("Info", true, false)
			info.text = _session_info()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and multiplayer.is_server():
		world.restart()
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not world.results.is_empty() and multiplayer.is_server():
		world.restart()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_N and not world.results.is_empty() and multiplayer.is_server():
		world.load_job(Career.next_job(world.job_id))
	elif event is InputEventMouseButton and event.pressed and not paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not world.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _session_info() -> String:
	if not Net.is_online():
		return "Solo job. Nobody to blame but yourself."
	if multiplayer.is_server():
		var ips: Array = []
		for a in IP.get_local_addresses():
			if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254"):
				ips.append(a)
		return "Hosting on port %d.\nFriends join with your IP: %s\n(%d movers)" % [Net.PORT, ", ".join(ips) if not ips.is_empty() else "?", Net.roster.size()]
	return "Connected. %d movers on the job." % Net.roster.size()


func _process(delta: float) -> void:
	if world != null:
		_shown_rage = lerpf(_shown_rage, world.rage, minf(1.0, delta * 6.0))
		var est := 0.0
		for it in world.items:
			if it.junk:
				continue
			est += it.value * it.condition / 100.0
		_shown_money = lerpf(_shown_money, est, minf(1.0, delta * 5.0))
		if world.client_line != _last_line:
			_last_line = world.client_line
			_line_pop = 1.0
		_voice_triggers()
		# the floating PICKUP / DROP-OFF labels hide when you're right there
		var cam := get_viewport().get_camera_3d()
		if cam != null and world.anchors.has("markers"):
			for l in world.anchors["markers"]:
				if is_instance_valid(l):
					var flat := Vector2(cam.global_position.x - l.global_position.x, cam.global_position.z - l.global_position.z)
					l.visible = flat.length() > 26.0
	_line_pop = maxf(0.0, _line_pop - delta * 4.0)
	queue_redraw()


# ---------------------------------------------------------------- the radio

## Dot from dispatch explains things the first time they come up (saved, so she only
## teaches you once), says the hints the host decides on, and yells about your driving.
func _voice_triggers() -> void:
	var v = world.voice
	var me = world.local_player()
	if v == null or me == null or not world.results.is_empty() or world.test_mode and not Net.has_arg("--voice-test"):
		return
	if world.hint != _hint_seen:
		_hint_seen = world.hint
		match world.hint:
			"Let go of the couch to deliver it!", "Let go to deliver it!":
				_radio_once("let_go", 20.0)
			"Put everything in the drop-off zone!":
				_radio_once("put_in_zone", 45.0)
			"Press G to hand over what's here":
				if not _tutorial("tut_handover"):
					_radio_once("hand_over", 60.0)
			"Tip: look at cargo and press F to strap it down":
				if not _tutorial("tut_strap"):
					_radio_once("strap_tip", 90.0)
	if world.time > 5.0 and not v.radio_busy():
		if me.grab_item >= 0:
			_tutorial("tut_hold")
		elif me.hover_item() != null:
			_tutorial("tut_grab")
		elif me.seat == 0:
			_tutorial("tut_arrow")
		elif me.near_truck_prompt() == "enter_driver":
			_tutorial("tut_truck")
		elif world.truck != null and world.anchors.has("dropoff") and world.truck.global_position.distance_to(world.anchors["dropoff"]) < 35.0:
			_tutorial("tut_couch" if world.job_id == 0 else "tut_zone")
		elif world.time > 100.0:
			_tutorial("tut_shout")
	if me.seat == 0 and world.truck != null:
		var t = world.truck
		if absf(t.angular_velocity.y * t.speed) > 6.2 or absf(t.global_basis.x.y) > 0.2:
			_radio_once("corners", 25.0)


func _radio_once(group: String, cooldown: float) -> void:
	if world.voice.since(group) > cooldown:
		world.voice.radio(group, world.voice.pick(group))


func _tutorial(id: String) -> bool:
	if Net.tutorial.has(id):
		return false
	Net.tutorial[id] = true
	Net.save_settings()
	world.voice.radio(id, 0)
	return true


# ---------------------------------------------------------------- drawing helpers

func _t(font: Font, pos: Vector2, s: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, outline: int = 0) -> void:
	if outline > 0:
		draw_string_outline(font, pos, s, align, width, size, outline, INK)
	draw_string(font, pos, s, align, width, size, color)


func _multi(font: Font, pos: Vector2, s: String, size: int, color: Color, width: float, align: int = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 0) -> void:
	if outline > 0:
		draw_multiline_string_outline(font, pos, s, align, width, size, -1, outline, INK)
	draw_multiline_string(font, pos, s, align, width, size, -1, color)


func _card(rect: Rect2, fill: Color, radius: int = 18, border: int = 4, shadow: int = 6) -> void:
	draw_style_box(UI.card(fill, radius, border, shadow), rect)


## Rotates everything drawn until _untilt() around `pivot`.
func _tilt(pivot: Vector2, deg: float, s: float = 1.0) -> void:
	draw_set_transform(pivot, deg_to_rad(deg), Vector2(s, s))


func _untilt() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _key(pos: Vector2, label: String, size: int = 15) -> float:
	var f := UI.bold()
	var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 14.0
	var r := Rect2(pos.x, pos.y - size - 3, w, size + 10)
	_card(r, CREAM, 6, 2, 3)
	_t(f, Vector2(pos.x + 7, pos.y + 1), label, size, INK)
	return w


func _cond_col(c: float) -> Color:
	if c > 66.0:
		return UI.GREEN
	if c > 33.0:
		return UI.YELLOW
	return UI.RED


## A chunky bar with tick marks and a highlight stripe.
func _bar(rect: Rect2, frac: float, fill: Color, segments: int = 10) -> void:
	_card(rect, Color("#14172E"), 8, 3, 0)
	var inner := rect.grow(-5)
	var w := inner.size.x * clampf(frac, 0.0, 1.0)
	if w > 2.0:
		draw_style_box(UI.card(fill, 5, 0, 0), Rect2(inner.position, Vector2(w, inner.size.y)))
		draw_rect(Rect2(inner.position + Vector2(4, 3), Vector2(maxf(0.0, w - 8), 3)), Color(1, 1, 1, 0.45))
	for i in range(1, segments):
		var x := inner.position.x + inner.size.x * i / float(segments)
		draw_line(Vector2(x, inner.position.y + 2), Vector2(x, inner.end.y - 2), Color(INK, 0.35), 2.0)


func _clock(c: Vector2, r: float, t: float) -> void:
	draw_circle(c, r + 2.5, INK)
	draw_circle(c, r, CREAM)
	var a := t / 60.0 * TAU
	draw_line(c, c + Vector2(sin(a), -cos(a)) * (r - 3), UI.RED, 2.5)
	draw_line(c, c + Vector2(sin(a / 12.0), -cos(a / 12.0)) * (r - 6), INK, 3.0)
	draw_circle(c, 2.5, INK)


## Who wears what on the client card (everyone else gets hair and glasses from their name).
const FACES := {
	"Mrs. Higgins": {"style": "bun", "hair": "#EDEDF2", "glasses": "round", "bg": "#A9C7D9", "skin": 0},
	"Dave": {"style": "short", "hat": "beanie", "hat_col": "#3E7CB1", "glasses": "square"},
	"Mr. Pebble": {"style": "bald", "hat": "gnome", "hat_col": "#E04B3A", "beard": "#EDEDF2", "glasses": "round"},
	"The Patels": {"style": "short", "hair": "#2B211C", "stache": true},
	"Captain Gill": {"style": "short", "hat": "captain", "hat_col": "#F4F1E8", "beard": "#8A8F99"},
	"Valentina": {"style": "long", "hair": "#C7893F", "lashes": true},
	"Lars": {"style": "long", "hair": "#E8C66A", "hat": "headband", "hat_col": "#E04B3A"},
	"Professor Tock": {"style": "bald", "hair": "#B7B7BD", "glasses": "round", "stache": true},
	"Madame Beaux": {"style": "bob", "hair": "#1F1A1A", "hat": "beret", "hat_col": "#C8323C", "lashes": true},
	"Kevin's Cousin": {"style": "short", "hair": "#6B4A2F", "hat": "cap", "hat_col": "#2E9E6A"},
	"Maestro Fortissimo": {"style": "wild", "hair": "#EDEDF2", "stache": true},
	"Yard Sale Yolanda": {"style": "bun", "hair": "#B98A6A", "glasses": "round"},
	"Nina": {"style": "bob", "hair": "#3A2A22", "hat": "nurse", "hat_col": "#F4F1E8"},
	"Mr. Grimsby": {"style": "short", "hair": "#4A4038", "glasses": "square", "stache": true, "sweat": true},
	"The Mayor": {"style": "short", "hair": "#8A8F99", "hat": "tophat", "hat_col": "#22262E", "stache": true},
	"Sly Sid": {"style": "short", "hat": "beanie", "hat_col": "#22262E", "glasses": "shades"},
	"The Strikers": {"style": "short", "hair": "#2B211C", "hat": "headband", "hat_col": "#2E9E6A"},
	"Mrs. Whiskers": {"style": "bun", "hair": "#B7B7BD", "hat": "catears", "hat_col": "#22262E", "glasses": "round"},
	"Bubbles McGee": {"style": "curly", "hair": "#E86A9A"},
	"Lady Featherstonehaugh": {"style": "bun", "hair": "#B7B7BD", "hat": "feather", "hat_col": "#3E7CB1", "lashes": true},
	"Chef Boulanger": {"style": "short", "hair": "#2B211C", "hat": "toque", "hat_col": "#FFFFFF", "stache": true},
	"Gary & Linda": {"style": "short", "hair": "#6B4A2F", "glasses": "square"},
	"Dr. Dusty": {"style": "bald", "hair": "#B7B7BD", "glasses": "round", "beard": "#B7B7BD"},
	"DJ Funkmeister": {"style": "afro", "hair": "#2B211C", "hat": "headphones", "hat_col": "#E04B3A", "glasses": "shades", "skin": 3},
	"Chad": {"style": "short", "hair": "#E8C66A", "hat": "headband", "hat_col": "#3E7CB1"},
	"Big Earl": {"style": "short", "hair": "#8A5A3A", "hat": "cap", "hat_col": "#C8323C", "beard": "#8A5A3A"},
	"Señora Espina": {"style": "bun", "hair": "#2B211C", "hat": "flower", "hat_col": "#E04B3A", "skin": 2},
	"Tiffany": {"style": "long", "hair": "#E8C66A", "hat": "veil", "hat_col": "#FFFFFF", "lashes": true},
	"Lord Fancypants III": {"style": "bald", "hair": "#EDEDF2", "hat": "tophat", "hat_col": "#22262E", "glasses": "monocle", "stache": true},
	"Brody": {"style": "short", "hair": "#C7893F", "hat": "cap", "hat_col": "#3E7CB1", "glasses": "shades"},
}
const FACE_BG := ["#A9C7D9", "#BFD8B8", "#F2D7A6", "#C9D6EA", "#E8C4C4", "#BEE3DB"]
const FACE_SKIN := ["#FFD2B8", "#F1C09A", "#D99B72", "#A8714F"]
const FACE_HAIR := ["#2B211C", "#6B4A2F", "#C7893F", "#E8C66A", "#B7B7BD", "#8A5A3A"]
var _face_for := "-"
var _face := {}


## The current client's face, worked out once per job (always the same for the same name).
func _client_face() -> Dictionary:
	var cname: String = world.job.get("client", "Mrs. Higgins")
	if cname == _face_for:
		return _face
	_face_for = cname
	var h := absi(cname.hash())
	var f: Dictionary = {"style": ["short", "long", "bob", "curly", "bald"][h % 5], "glasses": "",
		"hair": FACE_HAIR[(h / 7) % FACE_HAIR.size()], "hat": "", "hat_col": "#3E7CB1", "stache": false,
		"beard": "", "lashes": false, "sweat": false}
	f.merge(FACES.get(cname, {}), true)
	f["bg"] = Color(f.get("bg", FACE_BG[(h / 3) % FACE_BG.size()]))
	f["skin"] = Color(FACE_SKIN[int(f.get("skin", (h / 11) % FACE_SKIN.size()))])
	f["hair"] = Color(f["hair"])
	f["hat_col"] = Color(f["hat_col"])
	_face = f
	return f


## The client: a little drawn portrait that gets redder and shakier with rage.
func _portrait(c: Vector2, r: float, rage: float) -> void:
	var f := _client_face()
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * maxf(0.0, rage - 60.0) * 0.04
	c += shake
	var hair: Color = f["hair"]
	var hat: String = f["hat"]
	var hc: Color = f["hat_col"]
	var style: String = f["style"]
	var face := c + Vector2(0, r * 0.08)
	var fr := r * 0.62
	draw_circle(c, r + 4, INK)
	draw_circle(c, r, f["bg"])
	# behind the head: long hair, a veil, an afro, a bun on top
	if hat == "veil":
		_blob(_arch(face + Vector2(0, -fr * 0.2), fr * 1.3, fr * 1.1), Color(hc, 0.9))
	if style == "long":
		_blob(_arch(face, fr * 1.08, fr * 0.95), hair)
	elif style == "afro" or style == "wild":
		for k in 7:
			var a := PI + k * PI / 6.0
			var q := face + Vector2(cos(a), sin(a)) * fr * (0.95 if style == "afro" else 0.85)
			draw_circle(q, fr * (0.5 if style == "afro" else 0.36) + 3, INK)
		for k in 7:
			var a := PI + k * PI / 6.0
			var q := face + Vector2(cos(a), sin(a)) * fr * (0.95 if style == "afro" else 0.85)
			draw_circle(q, fr * (0.5 if style == "afro" else 0.36), hair)
	elif style == "bun" and hat != "feather" and hat != "catears":
		draw_circle(c + Vector2(0, -r * 0.78), r * 0.32 + 3, INK)
		draw_circle(c + Vector2(0, -r * 0.78), r * 0.32, hair)
	if hat == "headphones":
		draw_arc(face + Vector2(0, -fr * 0.05), fr * 1.08, PI + 0.15, TAU - 0.15, 20, INK, 9.0)
		draw_arc(face + Vector2(0, -fr * 0.05), fr * 1.08, PI + 0.15, TAU - 0.15, 20, hc, 5.0)
	# the head (redder with rage)
	var skin: Color = (f["skin"] as Color).lerp(Color("#FF5A5A"), clampf(rage / 100.0, 0.0, 1.0) * 0.8)
	draw_circle(face, fr + 3, INK)
	draw_circle(face, fr, skin)
	# hair on top
	match style:
		"bun", "short":
			draw_arc(c + Vector2(0, -r * 0.2), r * 0.6, PI + 0.3, TAU - 0.3, 16, hair, r * 0.22)
		"long", "bob":
			draw_arc(c + Vector2(0, -r * 0.16), r * 0.6, PI + 0.15, TAU - 0.15, 16, hair, r * 0.3)
			if style == "bob":
				for s in [-1.0, 1.0]:
					draw_circle(face + Vector2(s * fr * 0.92, fr * 0.1), fr * 0.3, hair)
		"curly":
			for k in 6:
				var a := PI + 0.3 + k * (PI - 0.6) / 5.0
				draw_circle(face + Vector2(cos(a), sin(a)) * fr * 0.88, fr * 0.27, hair)
		"bald":
			for s in [-1.0, 1.0]:
				draw_circle(face + Vector2(s * fr * 0.95, -fr * 0.05), fr * 0.22, hair)
	if f["beard"] != "":
		var bc := Color(f["beard"])
		draw_arc(face + Vector2(0, fr * 0.05), fr * 0.82, 0.25, PI - 0.25, 16, bc, fr * 0.36)
	if f["sweat"] and rage > 20.0:
		var sp := face + Vector2(fr * 0.85, -fr * 0.55 + fmod(Time.get_ticks_msec() * 0.0004, 0.5) * fr)
		draw_circle(sp, 3.5, Color("#7CC6F2"))
	# eyes / glasses + brows that tilt with rage
	var tilt := clampf(rage / 100.0, 0.0, 1.0) * 0.5
	var gl: String = f["glasses"]
	for s in [-1.0, 1.0]:
		var e := c + Vector2(s * r * 0.26, r * 0.02)
		if gl == "round" or gl == "square" or (gl == "monocle" and s > 0.0):
			if gl == "square":
				draw_rect(Rect2(e - Vector2(r * 0.17, r * 0.13), Vector2(r * 0.34, r * 0.26)), INK, false, 2.5)
			else:
				draw_arc(e, r * 0.17, 0, TAU, 16, INK if gl != "monocle" else Color("#D9A93C"), 2.5)
			draw_circle(e, r * 0.06, INK)
		elif gl == "shades":
			draw_rect(Rect2(e - Vector2(r * 0.19, r * 0.1), Vector2(r * 0.38, r * 0.2)), INK)
		else:
			draw_circle(e, r * 0.07, INK)
			if f["lashes"]:
				draw_line(e + Vector2(s * r * 0.06, -r * 0.05), e + Vector2(s * r * 0.13, -r * 0.11), INK, 2.0)
		draw_line(e + Vector2(-s * r * 0.2, -r * 0.24 + tilt * r * 0.12), e + Vector2(s * r * 0.15, -r * 0.24 + tilt * r * 0.2), INK, 3.0)
	if gl == "round" or gl == "square":
		draw_line(c + Vector2(-r * 0.09, r * 0.02), c + Vector2(r * 0.09, r * 0.02), INK, 2.0)
	if gl == "shades":
		draw_line(c + Vector2(-r * 0.1, -r * 0.01), c + Vector2(r * 0.1, -r * 0.01), INK, 3.0)
	if gl == "monocle":
		draw_line(c + Vector2(r * 0.26, r * 0.19), c + Vector2(r * 0.34, r * 0.5), Color("#D9A93C"), 1.5)
	# moustache
	var m := c + Vector2(0, r * 0.38)
	if f["stache"]:
		var sc: Color = hair if f["beard"] == "" else Color(f["beard"])
		for s in [-1.0, 1.0]:
			draw_circle(m + Vector2(s * r * 0.1, -r * 0.13), r * 0.1 + 1.5, INK)
			draw_circle(m + Vector2(s * r * 0.1, -r * 0.13), r * 0.1, sc)
	# mouth: smile -> flat -> yelling
	if rage < 30.0:
		draw_arc(m + Vector2(0, -r * 0.1), r * 0.18, 0.3, PI - 0.3, 10, INK, 3.0)
	elif rage < 65.0:
		draw_line(m + Vector2(-r * 0.15, 0), m + Vector2(r * 0.15, 0), INK, 3.0)
	else:
		draw_circle(m, r * 0.13 + 2, INK)
		draw_circle(m, r * 0.13, Color("#7A1F2B"))
	# hats on top
	var top := face + Vector2(0, -fr)
	match hat:
		"cap":
			_blob(_dome(top + Vector2(0, fr * 0.32), fr * 0.92, fr * 0.62), hc)
			_blob(PackedVector2Array([top + Vector2(fr * 0.2, fr * 0.22), top + Vector2(fr * 1.35, fr * 0.3),
				top + Vector2(fr * 1.3, fr * 0.46), top + Vector2(fr * 0.2, fr * 0.42)]), hc.darkened(0.2))
		"beanie":
			_blob(_dome(top + Vector2(0, fr * 0.34), fr * 0.95, fr * 0.72), hc)
			draw_rect(Rect2(top + Vector2(-fr * 0.98, fr * 0.16), Vector2(fr * 1.96, fr * 0.26)), INK)
			draw_rect(Rect2(top + Vector2(-fr * 0.95, fr * 0.18), Vector2(fr * 1.9, fr * 0.2)), hc.lightened(0.2))
		"gnome":
			_blob(PackedVector2Array([top + Vector2(-fr * 0.95, fr * 0.36), top + Vector2(fr * 0.95, fr * 0.36),
				top + Vector2(fr * 0.35, -fr * 1.3)]), hc)
		"toque":
			draw_rect(Rect2(top + Vector2(-fr * 0.7, -fr * 0.2), Vector2(fr * 1.4, fr * 0.5)), INK)
			draw_rect(Rect2(top + Vector2(-fr * 0.66, -fr * 0.18), Vector2(fr * 1.32, fr * 0.46)), hc)
			for k in 3:
				var q := top + Vector2((k - 1) * fr * 0.5, -fr * 0.45)
				draw_circle(q, fr * 0.42 + 3, INK)
			for k in 3:
				draw_circle(top + Vector2((k - 1) * fr * 0.5, -fr * 0.45), fr * 0.42, hc)
		"tophat":
			draw_rect(Rect2(top + Vector2(-fr * 1.0, fr * 0.1), Vector2(fr * 2.0, fr * 0.22)), INK)
			draw_rect(Rect2(top + Vector2(-fr * 0.62, -fr * 1.0), Vector2(fr * 1.24, fr * 1.15)), INK)
			draw_rect(Rect2(top + Vector2(-fr * 0.58, -fr * 0.96), Vector2(fr * 1.16, fr * 1.08)), hc)
			draw_rect(Rect2(top + Vector2(-fr * 0.58, -fr * 0.2), Vector2(fr * 1.16, fr * 0.16)), Color("#C8323C"))
		"captain":
			_blob(_dome(top + Vector2(0, fr * 0.3), fr * 0.98, fr * 0.5), hc)
			draw_rect(Rect2(top + Vector2(-fr * 0.9, fr * 0.14), Vector2(fr * 1.8, fr * 0.18)), Color("#22262E"))
			draw_circle(top + Vector2(0, -fr * 0.02), fr * 0.12, Color("#D9A93C"))
		"beret":
			_blob(_dome(top + Vector2(fr * 0.15, fr * 0.3), fr * 0.9, fr * 0.42), hc)
			draw_line(top + Vector2(fr * 0.15, -fr * 0.12), top + Vector2(fr * 0.2, -fr * 0.3), INK, 3.0)
		"headband":
			draw_rect(Rect2(face + Vector2(-fr * 1.0, -fr * 0.62), Vector2(fr * 2.0, fr * 0.24)), INK)
			draw_rect(Rect2(face + Vector2(-fr * 0.98, -fr * 0.6), Vector2(fr * 1.96, fr * 0.18)), hc)
		"nurse":
			_blob(PackedVector2Array([top + Vector2(-fr * 0.6, fr * 0.2), top + Vector2(fr * 0.6, fr * 0.2),
				top + Vector2(fr * 0.5, -fr * 0.3), top + Vector2(-fr * 0.5, -fr * 0.3)]), hc)
			draw_rect(Rect2(top + Vector2(-fr * 0.06, -fr * 0.22), Vector2(fr * 0.12, fr * 0.34)), Color("#C8323C"))
			draw_rect(Rect2(top + Vector2(-fr * 0.17, -fr * 0.11), Vector2(fr * 0.34, fr * 0.12)), Color("#C8323C"))
		"catears":
			for s in [-1.0, 1.0]:
				_blob(PackedVector2Array([top + Vector2(s * fr * 0.25, fr * 0.2), top + Vector2(s * fr * 0.85, fr * 0.35),
					top + Vector2(s * fr * 0.75, -fr * 0.45)]), hc)
		"flower":
			var fl := face + Vector2(fr * 0.75, -fr * 0.75)
			for k in 5:
				var a := k * TAU / 5.0
				draw_circle(fl + Vector2(cos(a), sin(a)) * fr * 0.2, fr * 0.17 + 2, INK)
			for k in 5:
				var a := k * TAU / 5.0
				draw_circle(fl + Vector2(cos(a), sin(a)) * fr * 0.2, fr * 0.17, hc)
			draw_circle(fl, fr * 0.1, UI.YELLOW)
		"feather":
			_blob(_dome(top + Vector2(0, fr * 0.3), fr * 1.25, fr * 0.55), hc)
			draw_line(top + Vector2(fr * 0.3, -fr * 0.1), top + Vector2(fr * 1.1, -fr * 1.1), INK, 7.0)
			draw_line(top + Vector2(fr * 0.3, -fr * 0.1), top + Vector2(fr * 1.1, -fr * 1.1), Color("#F4F1E8"), 4.0)
		"veil":
			draw_arc(top + Vector2(0, fr * 0.3), fr * 0.75, PI + 0.4, TAU - 0.4, 12, Color("#D9A93C"), 4.0)


## A filled shape with an ink outline.
func _blob(pts: PackedVector2Array, col: Color) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, INK, 5.0, true)
	draw_colored_polygon(pts, col)


## A round top that comes straight down to `drop` below the middle (long hair, a veil).
func _arch(c: Vector2, rad: float, drop: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 13:
		var a := PI + k * PI / 12.0
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	pts.append(c + Vector2(rad * 0.98, drop))
	pts.append(c + Vector2(-rad * 0.98, drop))
	return pts


## The top half of an ellipse (hat crowns).
func _dome(base: Vector2, w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 13:
		var a := PI + k * PI / 12.0
		pts.append(base + Vector2(cos(a) * w, sin(a) * h))
	return pts


func _mood(rage: float) -> String:
	if rage < 15.0:
		return "Delighted"
	if rage < 35.0:
		return "Tutting"
	if rage < 55.0:
		return "Clutching pearls"
	if rage < 75.0:
		return "Fuming"
	if rage < 90.0:
		return "Dialing nephew"
	return "NEPHEW IS A LAWYER"


# ---------------------------------------------------------------- the HUD

func _draw() -> void:
	if world == null or world.items.is_empty():
		return
	var sz := get_viewport_rect().size
	var c := sz * 0.5
	var me = world.local_player()
	var now := Net.now()
	var title := UI.title()
	var bold := UI.bold()
	var body := UI.body()

	# --- top-left: the job ticket ---
	_tilt(Vector2(22, 18), -1.5)
	_card(Rect2(0, 0, 340, 150), CREAM)
	draw_style_box(UI.card(UI.SLATE, 18, 4, 0), Rect2(0, 0, 340, 50))
	draw_rect(Rect2(4, 40, 332, 10), UI.SLATE)
	draw_line(Vector2(4, 50), Vector2(336, 50), INK, 4.0)
	_t(title, Vector2(16, 38), "FRAGILE", 30, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	_t(bold, Vector2(138, 24), "MOVERS INC.", 13, CREAM)
	for i in 5:
		_star(Vector2(138 + i * 14, 36), 5, UI.YELLOW if i == 0 else Color(CREAM, 0.3))
	_t(bold, Vector2(214, 41), "1.2 on Yelp", 13, CREAM)
	# perforation dots
	for i in 14:
		draw_circle(Vector2(14 + i * 24, 58), 2.0, Color(INK, 0.25))
	var t: float = world.time
	_clock(Vector2(30, 88), 14, t)
	var late: bool = t > world.par_time
	_t(title, Vector2(52, 98), "%d:%02d" % [int(t) / 60, int(t) % 60], 28, UI.RED if late else INK)
	# cash pill
	var cash := "$%d" % int(_shown_money)
	var cw := title.get_string_size(cash, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 26
	_card(Rect2(326 - cw, 70, cw, 36), UI.GREEN, 18, 3, 3)
	_t(title, Vector2(339 - cw, 98), cash, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	# couch condition + every item as a little chip
	var couch = world.items[0]
	var main_name: String = String(couch.item_name).to_upper().split(" (")[0].split(":")[0]
	_t(bold, Vector2(14, 128), main_name.left(7), 14, INK)
	_bar(Rect2(70, 113, 140, 22), couch.condition / 100.0, _cond_col(couch.condition), 5)
	var x := 220.0
	for i in range(1, world.items.size()):
		var it = world.items[i]
		if it.junk:
			continue
		var rc := Rect2(x, 113, 18, 22)
		_card(rc, _cond_col(it.condition) if not it.is_broken() else Color("#5B5F78"), 5, 2, 2)
		if it.is_broken():
			draw_line(rc.position + Vector2(4, 5), rc.end - Vector2(4, 5), INK, 2.5)
			draw_line(Vector2(rc.end.x - 4, rc.position.y + 5), Vector2(rc.position.x + 4, rc.end.y - 5), INK, 2.5)
		x += 23.0
	_untilt()

	_draw_objective(me)
	_draw_truck(sz, c, me, now)

	# --- top-right: the client ---
	var px := sz.x - 368.0
	_tilt(Vector2(px, 20), 1.2)
	_card(Rect2(0, 0, 350, 132), UI.SLATE)
	_portrait(Vector2(56, 64), 38, _shown_rage)
	var cname := String(world.job.get("client", "Mrs. Higgins")).to_upper()
	var csize := 26
	while csize > 14 and title.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, csize).x > 228:
		csize -= 1
	_t(title, Vector2(108, 34), cname, csize, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	_t(bold, Vector2(108, 54), String(world.job.get("tag", "")), 13, Color("#C9D3DE"), HORIZONTAL_ALIGNMENT_LEFT, 236)
	var rage: float = _shown_rage
	var rc2 := Color("#3DDC84").lerp(UI.YELLOW, clampf(rage / 50.0, 0.0, 1.0)).lerp(UI.RED, clampf((rage - 50.0) / 50.0, 0.0, 1.0))
	_bar(Rect2(108, 64, 226, 28), rage / 100.0, rc2, 10)
	_t(title, Vector2(116, 86), "RAGE", 18, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	_t(title, Vector2(108, 86), "%d%%" % int(rage), 18, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 220, 5)
	var mood := _mood(rage)
	var mw := bold.get_string_size(mood, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20
	_card(Rect2(108, 98, mw, 24), INK if rage < 90.0 else UI.RED, 12, 0, 0)
	_t(bold, Vector2(118, 116), mood, 15, UI.YELLOW if rage < 90.0 else CREAM)
	_untilt()
	# on the phone: little sound waves come off the portrait (the words are spoken)
	if world.client_line != "" and world.time - world.client_line_time < 2.6:
		# (off the left of the portrait, clear of the name)
		var pc := Vector2(px + 56 - 40, 20 + 64 - 26)
		for k in 3:
			var ph := fmod(now * 2.2 + k * 0.33, 1.0)
			draw_arc(pc, 8.0 + ph * 16.0, PI - 0.9, PI + 0.9, 10, Color(UI.YELLOW, 1.0 - ph), 3.0)

	# --- crosshair + grab prompt ---
	if me != null and world.results.is_empty():
		var hover = me.hover_item()
		var holding: bool = me.grab_item >= 0
		if holding:
			draw_arc(c, 11, 0, TAU, 24, INK, 5.0)
			draw_arc(c, 11, 0, TAU, 24, UI.YELLOW, 2.5)
		elif hover != null:
			var p := 9.0 + sin(now * 8.0) * 1.5
			draw_arc(c, p, 0, TAU, 24, INK, 5.0)
			draw_arc(c, p, 0, TAU, 24, UI.YELLOW, 2.5)
		draw_circle(c, 4.0, INK)
		draw_circle(c, 2.6, UI.YELLOW if (hover != null or holding) else CREAM)
		var it = hover if not holding else world.item_by_id(me.grab_item)
		if it != null:
			_item_tag(c, it, holding)
		if world.hint == "Delivering...":
			# a little ring fills while it settles into place
			var f := fmod(now * 0.9, 1.0)
			draw_arc(c, 20.0, -PI / 2, -PI / 2 + TAU * f, 32, Color(UI.GREEN, 0.9), 4.0)

	_draw_subtitles(sz)

	if not world.results.is_empty():
		_draw_results(sz)


## The thing under the crosshair: its name, how broken it is, and (early on) which keys do what.
func _item_tag(c: Vector2, it, holding: bool) -> void:
	var bold := UI.bold()
	var label: String = it.item_name
	var y := c.y + 44.0
	var lw := bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_t(bold, Vector2(c.x - lw * 0.5, y), label, 17, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	if it.heavy:
		_t(UI.title(), Vector2(c.x + lw * 0.5 + 8, y), "HEAVY", 13, Color("#FF8A80"), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	if it.junk:
		_t(UI.body(), Vector2(c.x - 60, y + 20), "not ours", 14, Color(CREAM, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 120, 4)
	else:
		var bw := clampf(lw, 70.0, 150.0)
		var r := Rect2(c.x - bw * 0.5, y + 8, bw, 6)
		draw_rect(r.grow(2), Color(INK, 0.7))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(it.condition / 100.0, 0.0, 1.0), r.size.y)), _cond_col(it.condition))
	if not _show_keys():
		return
	# key hints, small, only while you're new
	var ky := y + 38.0
	var keys: Array = []
	if holding:
		keys = [["WHEEL", "closer"], ["RMB", "throw"]]
	else:
		keys = [["LMB", "grab"]]
		if world.truck != null and (it.strapped or world.truck.local_cargo_point(it.global_position)):
			keys.append(["F", "unstrap" if it.strapped else "strap"])
	_key_row(Vector2(c.x, ky), keys)


func _key_row(center: Vector2, keys: Array) -> void:
	var bold := UI.bold()
	var total := 0.0
	for k in keys:
		total += bold.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12 + 5 + bold.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16
	var x := center.x - total * 0.5
	for k in keys:
		x += _key(Vector2(x, center.y), k[0], 13) + 5
		_t(bold, Vector2(x, center.y + 1), k[1], 14, Color(CREAM, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
		x += bold.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16


## Key hints only for new movers: the first job, or the first few minutes of a session.
func _show_keys() -> bool:
	return world.job_id == 0 or Net.now() - _session_start < 240.0


## What people just said, small, at the bottom (Settings: Subtitles).
func _draw_subtitles(sz: Vector2) -> void:
	if world.voice == null or not Net.subtitles:
		return
	var subs: Array = world.voice.subs
	if subs.is_empty():
		return
	var bold := UI.bold()
	var body := UI.body()
	var now := Net.now()
	var y := sz.y - 34.0
	# in the cab while the key hints are still up, sit above them
	var me = world.local_player()
	if me != null and me.seat >= 0 and _show_keys():
		y -= 34.0
	var maxw := minf(sz.x * 0.62, 860.0)
	for i in range(subs.size() - 1, -1, -1):
		var e: Dictionary = subs[i]
		var a := clampf((float(e["until"]) - now) / 0.4, 0.0, 1.0)
		var who: String = e["who"]
		var name_txt := (who + ":  ") if who != "" else ""
		var nw := bold.get_string_size(name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var line: String = e["text"]
		var tw := body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var lines := 1 if nw + tw <= maxw else 2
		var w := minf(nw + tw, maxw) + 28.0
		var h := 12.0 + lines * 24.0
		var r := Rect2(sz.x * 0.5 - w * 0.5, y - h, w, h)
		draw_style_box(UI.card(Color(0.05, 0.06, 0.09, 0.55 * a), 10, 0, 0), r)
		var tx := r.position.x + 14.0
		var ty := r.position.y + 25.0
		if name_txt != "":
			_t(bold, Vector2(tx, ty), name_txt, 17, Color(e["color"], a))
		if lines == 1:
			_t(body, Vector2(tx + nw, ty), line, 18, Color(CREAM, a))
		else:
			draw_multiline_string(body, Vector2(tx, ty), " ".repeat(int(nw / 4.6)) + line, HORIZONTAL_ALIGNMENT_LEFT, w - 28.0, 18, 2, Color(CREAM, a))
		y = r.position.y - 6.0


## What to do next, with a distance and an arrow that points the way.
func _objective(me) -> Array:
	var truck = world.truck
	if truck == null or not world.anchors.has("dropoff"):
		return []
	var drop: Vector3 = world.anchors["dropoff"]
	var real: Array = []
	var loaded := 0
	for it in world.items:
		if it.junk or it.is_broken():
			continue
		real.append(it)
		if truck.local_cargo_point(it.global_position):
			loaded += 1
	if truck.global_position.distance_to(drop) > 35.0:
		var waiting := false
		for it in real:
			if not truck.local_cargo_point(it.global_position) and it.global_position.distance_to(truck.global_position) < 40.0:
				waiting = true
		if waiting:
			return ["Load the truck  %d/%d" % [loaded, real.size()], truck.global_transform * Vector3(0, 1.0, 3.6), UI.YELLOW]
		if me != null and me.seat == 0:
			return ["Drive to %s. Gently." % world.drop_name, drop, UI.GREEN]
		if loaded < real.size():
			return ["Find the rest of the stuff  %d/%d" % [loaded, real.size()], world.anchors["pickup"], UI.YELLOW]
		return ["Hop in! Next stop: %s" % world.drop_name, truck.door_position(0), UI.GREEN]
	if world.job_id == 0:
		return ["Up to Apt 9 · couch on the rug", drop, UI.ACCENT]
	var inside := 0
	for it in real:
		if world.is_delivered(it):
			inside += 1
	if world.drop_rect.size == Vector3.ZERO:
		return ["Up to Apt 9 · everything inside  %d/%d" % [inside, real.size()], drop, UI.ACCENT]
	return ["Into the drop-off zone  %d/%d   ·  G hand over" % [inside, real.size()], drop, UI.ACCENT]


func _draw_objective(me) -> void:
	var o := _objective(me)
	if o.is_empty() or not world.results.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var target: Vector3 = o[1]
	var dist := 0.0
	var ang := 0.0
	if cam != null:
		dist = cam.global_position.distance_to(target)
		var lp: Vector3 = cam.global_transform.affine_inverse() * target
		ang = atan2(lp.x, -lp.z)
	var bold := UI.bold()
	var title := UI.title()
	var txt: String = o[0]
	var dtxt := "%d m" % int(dist)
	var w := bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + title.get_string_size(dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 92
	_tilt(Vector2(26, 186), -1.0)
	_card(Rect2(0, 0, w, 44), o[2], 22, 4, 5)
	# arrow in a little circle
	var ac := Vector2(24, 22)
	draw_circle(ac, 15, INK)
	var pts := PackedVector2Array([Vector2(0, -10), Vector2(7, 6), Vector2(0, 2), Vector2(-7, 6)])
	var rot := Transform2D(ang, ac)
	draw_colored_polygon(rot * pts, CREAM)
	_t(bold, Vector2(46, 29), txt, 19, INK)
	_t(title, Vector2(w - 14 - title.get_string_size(dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, 30), dtxt, 20, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	_untilt()


## Truck prompts (get in / flip it back) and, while driving, a speedometer sticker.
func _draw_truck(sz: Vector2, c: Vector2, me, _now: float) -> void:
	if me == null or world.truck == null or not world.results.is_empty():
		return
	var truck = world.truck
	var bold := UI.bold()
	var title := UI.title()
	var pr: String = me.near_truck_prompt()
	var labels := {"enter_driver": "drive", "enter_passenger": "ride along", "flip": "flip it back"}
	if labels.has(pr) and me.hover_item() == null:
		_key_row(Vector2(c.x, c.y + 52), [["E", labels[pr]]])
	if me.seat < 0:
		return
	# speedometer: a little dial in the corner, red when you're asking for trouble
	var mph := absf(truck.speed) * 2.237
	var lat := absf(truck.angular_velocity.y * truck.speed)
	var danger: bool = mph > 30.0 or lat > 6.0 or absf(truck.global_basis.x.y) > 0.2
	var dc := Vector2(sz.x - 92, sz.y - 92)
	draw_circle(dc, 62, Color(INK, 0.55))
	draw_arc(dc, 54, PI * 0.75, PI * 2.25, 40, Color(CREAM, 0.25), 6.0)
	var f := clampf(mph / 45.0, 0.0, 1.0)
	draw_arc(dc, 54, PI * 0.75, PI * 0.75 + PI * 1.5 * f, 40, UI.RED if danger else UI.YELLOW, 6.0)
	_t(title, Vector2(dc.x - 60, dc.y + 10), "%d" % int(mph), 34, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120, 6)
	_t(bold, Vector2(dc.x - 60, dc.y + 30), "mph", 13, Color(CREAM, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 120)
	if _show_keys():
		var keys: Array = [["WASD", "drive"], ["E", "get out"]]
		if me.seat == 0:
			keys.append(["H", "honk"])
		_key_row(Vector2(c.x, sz.y - 30), keys)


func _draw_results(sz: Vector2) -> void:
	var r: Dictionary = world.results
	var title := UI.title()
	var bold := UI.bold()
	var body := UI.body()
	draw_rect(Rect2(Vector2.ZERO, sz), Color(INK, 0.72))
	var won: bool = r["state"] == world.State.WON
	var w := 860.0
	var x0 := sz.x * 0.5 - w * 0.5
	var card := Rect2(x0, 40, w, sz.y - 120)
	_tilt(card.get_center(), -0.6)
	_card(Rect2(-card.size * 0.5, card.size), CREAM, 26, 5, 12)
	_untilt()
	var cx := sz.x * 0.5
	var y := 70.0
	# stamp
	_tilt(Vector2(cx, y + 40), -4.0)
	var stamp := "DELIVERED!" if won else "FIRED."
	var sw := title.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x + 60
	_card(Rect2(-sw * 0.5, -48, sw, 96), UI.GREEN if won else UI.RED, 20, 5, 8)
	_t(title, Vector2(-sw * 0.5, 26), stamp, 72, CREAM, HORIZONTAL_ALIGNMENT_CENTER, sw, 14)
	_untilt()
	y += 120
	if won:
		for i in 5:
			var sc := Vector2(cx - 120 + i * 60, y)
			var on: bool = i < r["stars"]
			_star(sc, 26, UI.YELLOW if on else Color("#D8D2C4"))
		y += 44
		for l in r["lines"]:
			var nm: String = "%s  (%d%%)" % [l[0], l[1]]
			_t(bold, Vector2(x0 + 140, y), nm, 19, INK if l[2] else Color(INK, 0.45))
			_t(bold, Vector2(x0 + 140, y), ("$%d" % l[3]) if l[2] else "not delivered", 19, UI.TEAL if l[2] else Color(INK, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, w - 280)
			draw_line(Vector2(x0 + 140, y + 7), Vector2(x0 + w - 140, y + 7), Color(INK, 0.12), 2.0)
			y += 27
		if r.has("city_bill"):
			_t(bold, Vector2(x0 + 140, y), "City damages: " + str(r["city_bill"][0]), 19, INK)
			_t(bold, Vector2(x0 + 140, y), "-$%d" % r["city_bill"][1], 19, Color("#E5484D"), HORIZONTAL_ALIGNMENT_RIGHT, w - 280)
			y += 27
		_t(bold, Vector2(x0 + 140, y), "Time bonus", 19, INK)
		_t(bold, Vector2(x0 + 140, y), "$%d" % r["time_bonus"], 19, UI.TEAL, HORIZONTAL_ALIGNMENT_RIGHT, w - 280)
		y += 44
		var tot := "TOTAL  $%d" % r["total"]
		var tw := title.get_string_size(tot, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 44
		_card(Rect2(cx - tw * 0.5, y - 36, tw, 52), UI.GREEN, 26, 4, 5)
		_t(title, Vector2(cx - tw * 0.5, y + 2), tot, 36, CREAM, HORIZONTAL_ALIGNMENT_CENTER, tw, 8)
		y += 40
	else:
		_multi(bold, Vector2(x0 + 60, y), r.get("reason", ""), 28, INK, w - 120)
		y += 80
	# review + commentary as two little cards
	_card(Rect2(x0 + 40, y, w - 80, 64), Color("#E3ECF2"), 14, 3, 3)
	_t(title, Vector2(x0 + 58, y + 24), "%s WROTE:" % String(world.job.get("client", "Mrs. Higgins")).to_upper(), 16, UI.SLATE)
	_multi(body, Vector2(x0 + 58, y + 48), r["review"], 18, INK, w - 120, HORIZONTAL_ALIGNMENT_LEFT)
	y += 74
	_card(Rect2(x0 + 40, y, w - 80, 84), Color("#FFE7D1"), 14, 3, 3)
	_t(title, Vector2(x0 + 58, y + 24), "LIVE COMMENTARY:", 16, UI.SLATE)
	_multi(body, Vector2(x0 + 58, y + 48), r["commentary"], 17, INK, w - 120, HORIZONTAL_ALIGNMENT_LEFT)
	y += 98
	var aw: Array = r["awards"]
	if not aw.is_empty():
		var cols := [UI.PINK, UI.BLUE, UI.YELLOW, UI.TEAL, UI.ORANGE]
		var bw := (w - 80 - 10 * (aw.size() - 1)) / float(aw.size())
		for i in aw.size():
			var a: Array = aw[i]
			var br := Rect2(x0 + 40 + i * (bw + 10), y, bw, 74)
			_card(br, cols[i % cols.size()], 14, 3, 4)
			_t(title, Vector2(br.position.x, br.position.y + 24), a[0], 17, CREAM, HORIZONTAL_ALIGNMENT_CENTER, bw, 5)
			_t(bold, Vector2(br.position.x, br.position.y + 46), a[1], 17, INK, HORIZONTAL_ALIGNMENT_CENTER, bw)
			_t(body, Vector2(br.position.x, br.position.y + 65), a[2], 13, INK, HORIZONTAL_ALIGNMENT_CENTER, bw)
	var foot := ("ENTER  play again   ·   N  next job   ·   ESC  menu" if won else "ENTER  try again   ·   ESC  menu") if multiplayer.is_server() else "Waiting for the host to restart...   ·   ESC  menu"
	_t(bold, Vector2(0, sz.y - 34), foot, 20, CREAM, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 6)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	var outline := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := (r + 2.5) if i % 2 == 0 else (r * 0.45 + 2.0)
		outline.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(outline, INK)
	draw_colored_polygon(pts, col)
