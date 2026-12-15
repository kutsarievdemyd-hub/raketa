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
var _help_until: float = 0.0
var _last_line: String = ""
var _line_pop: float = 0.0
var _last_msg: String = ""
var _msg_pop: float = 0.0
var _shown_rage: float = 0.0
var _shown_money: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme()
	_help_until = Net.now() + 14.0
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
		if world.center_msg != _last_msg:
			_last_msg = world.center_msg
			_msg_pop = 1.0
		# the floating PICKUP / DROP-OFF labels hide when you're right there
		var cam := get_viewport().get_camera_3d()
		if cam != null and world.anchors.has("markers"):
			for l in world.anchors["markers"]:
				if is_instance_valid(l):
					var flat := Vector2(cam.global_position.x - l.global_position.x, cam.global_position.z - l.global_position.z)
					l.visible = flat.length() > 26.0
	_line_pop = maxf(0.0, _line_pop - delta * 4.0)
	_msg_pop = maxf(0.0, _msg_pop - delta * 4.0)
	queue_redraw()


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


## Mrs. Higgins: a little drawn portrait that gets redder and shakier with rage.
func _portrait(c: Vector2, r: float, rage: float) -> void:
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * maxf(0.0, rage - 60.0) * 0.04
	c += shake
	draw_circle(c, r + 4, INK)
	draw_circle(c, r, Color("#A9C7D9"))
	# bun + hair
	draw_circle(c + Vector2(0, -r * 0.78), r * 0.32 + 3, INK)
	draw_circle(c + Vector2(0, -r * 0.78), r * 0.32, Color("#EDEDF2"))
	var skin := Color("#FFD2B8").lerp(Color("#FF5A5A"), clampf(rage / 100.0, 0.0, 1.0) * 0.8)
	draw_circle(c + Vector2(0, r * 0.08), r * 0.62 + 3, INK)
	draw_circle(c + Vector2(0, r * 0.08), r * 0.62, skin)
	draw_arc(c + Vector2(0, -r * 0.2), r * 0.6, PI + 0.3, TAU - 0.3, 16, Color("#EDEDF2"), r * 0.22)
	# glasses
	for s in [-1.0, 1.0]:
		var e := c + Vector2(s * r * 0.26, r * 0.02)
		draw_arc(e, r * 0.17, 0, TAU, 16, INK, 2.5)
		draw_circle(e, r * 0.06, INK)
		# angry brows
		var tilt := clampf(rage / 100.0, 0.0, 1.0) * 0.5
		draw_line(e + Vector2(-s * r * 0.2, -r * 0.24 - tilt * r * 0.12 * -1.0), e + Vector2(s * r * 0.15, -r * 0.24 + tilt * r * 0.2), INK, 3.0)
	draw_line(c + Vector2(-r * 0.09, r * 0.02), c + Vector2(r * 0.09, r * 0.02), INK, 2.0)
	# mouth: smile -> flat -> yelling
	var m := c + Vector2(0, r * 0.38)
	if rage < 30.0:
		draw_arc(m + Vector2(0, -r * 0.1), r * 0.18, 0.3, PI - 0.3, 10, INK, 3.0)
	elif rage < 65.0:
		draw_line(m + Vector2(-r * 0.15, 0), m + Vector2(r * 0.15, 0), INK, 3.0)
	else:
		draw_circle(m, r * 0.13 + 2, INK)
		draw_circle(m, r * 0.13, Color("#7A1F2B"))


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
	_t(title, Vector2(16, 38), "PIVOT!", 32, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	_t(bold, Vector2(130, 24), "FRAGILE MOVERS INC.", 13, CREAM)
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

	# --- top-right: Mrs. Higgins ---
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
	# her speech bubble hangs below the card
	if world.client_line != "" and world.time - world.client_line_time < 5.0:
		var s := 1.0 + _line_pop * 0.12
		_tilt(Vector2(px + 10, 162), -0.8, s)
		var txt: String = "\"" + world.client_line + "\""
		var lines: int = maxi(1, int(ceil(body.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 300.0)))
		var h := 22.0 + lines * 24.0
		draw_colored_polygon(PackedVector2Array([Vector2(36, -16), Vector2(64, 4), Vector2(30, 4)]), INK)
		draw_colored_polygon(PackedVector2Array([Vector2(39, -9), Vector2(58, 6), Vector2(34, 6)]), CREAM)
		_card(Rect2(0, 0, 340, h), CREAM, 16, 4, 5)
		_multi(body, Vector2(16, 30), txt, 18, INK, 310, HORIZONTAL_ALIGNMENT_LEFT)
		_untilt()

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
			var label: String = it.item_name
			var lw := bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var w := maxf(lw + 40.0, 230.0)
			var r := Rect2(c.x - w * 0.5, c.y + 70, w, 78)
			_card(r, CREAM, 14, 4, 5)
			_t(bold, Vector2(r.position.x, r.position.y + 28), label, 20, INK, HORIZONTAL_ALIGNMENT_CENTER, w)
			if it.heavy:
				_card(Rect2(r.end.x - 62, r.position.y - 14, 70, 24), UI.RED, 12, 3, 2)
				_t(title, Vector2(r.end.x - 62, r.position.y + 4), "HEAVY", 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 70)
			if it.junk:
				_t(body, Vector2(r.position.x, r.position.y + 56), "not ours · throw freely", 16, Color(INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER, w)
			else:
				_bar(Rect2(r.position.x + 14, r.position.y + 38, w - 28, 16), it.condition / 100.0, _cond_col(it.condition), 5)
			var ky := r.position.y + 100
			var kx := c.x - 150
			if not holding:
				kx = c.x - 60
				var can_strap: bool = world.truck != null and (it.strapped or world.truck.local_cargo_point(it.global_position))
				if can_strap:
					kx -= 70
				kx += _key(Vector2(kx, ky), "LMB") + 6
				_t(bold, Vector2(kx, ky), "hold to grab", 15, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
				if can_strap:
					kx += 110
					kx += _key(Vector2(kx, ky), "F") + 6
					_t(bold, Vector2(kx, ky), "unstrap" if it.strapped else "strap down", 15, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
			else:
				kx += _key(Vector2(kx, ky), "WHEEL") + 6
				_t(bold, Vector2(kx, ky), "closer/farther", 15, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
				kx += 120
				kx += _key(Vector2(kx, ky), "RMB") + 6
				_t(bold, Vector2(kx, ky), "YEET", 15, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)

	# --- big centre messages pop in ---
	if world.center_msg != "" and now < world.center_msg_until:
		var s := 1.0 + _msg_pop * 0.35
		_tilt(Vector2(c.x, sz.y * 0.26), -2.0, s)
		_multi(title, Vector2(-sz.x * 0.4, 0), world.center_msg, 44, UI.YELLOW, sz.x * 0.8, HORIZONTAL_ALIGNMENT_CENTER, 14)
		_untilt()
	if world.hint != "":
		var hw := bold.get_string_size(world.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
		var hr := Rect2(c.x - hw * 0.5, sz.y - 128, hw, 46)
		_card(hr, UI.TEAL, 23, 4, 5)
		_t(bold, Vector2(hr.position.x, hr.position.y + 32), world.hint, 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER, hw, 6)

	# --- controls help for the first seconds ---
	if now < _help_until and world.results.is_empty():
		var a := clampf(_help_until - now, 0.0, 1.0)
		var y := sz.y - 24.0 + (1.0 - a) * 80.0
		var goal := "Load the truck at 1 Maple Ln, drive (GENTLY) to 9 Higgins St, get the COUCH onto Mrs. Higgins' rug."
		if world.job_id != 0:
			goal = "JOB %d · %s:  load up at %s, drive (GENTLY) to %s, everything into the drop-off zone." % [world.job_id + 1, String(world.job.get("title", "")).to_upper(), world.pickup_name, world.drop_name]
		var gw := bold.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 40
		_card(Rect2(c.x - gw * 0.5, y - 92, gw, 40), UI.SLATE, 20, 4, 5)
		_t(bold, Vector2(c.x - gw * 0.5, y - 65), goal, 19, CREAM, HORIZONTAL_ALIGNMENT_CENTER, gw, 5)
		var keys := [["WASD", "move"], ["SHIFT", "sprint"], ["SPACE", "jump"], ["LMB", "grab"], ["RMB", "throw"], ["E", "truck"], ["F", "strap"], ["H", "honk"], ["Q", "shout"], ["P", "photo"], ["ESC", "menu"]]
		var total := 0.0
		for k in keys:
			total += bold.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14 + 6 + bold.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 22
		var kx2 := c.x - total * 0.5
		for k in keys:
			kx2 += _key(Vector2(kx2, y - 12), k[0]) + 6
			_t(bold, Vector2(kx2, y - 11), k[1], 16, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
			kx2 += bold.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 22

	if not world.results.is_empty():
		_draw_results(sz)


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
func _draw_truck(sz: Vector2, c: Vector2, me, now: float) -> void:
	if me == null or world.truck == null or not world.results.is_empty():
		return
	var truck = world.truck
	var bold := UI.bold()
	var title := UI.title()
	var pr: String = me.near_truck_prompt()
	var labels := {"enter_driver": "drive the truck", "enter_passenger": "ride shotgun", "flip": "flip the truck back"}
	if labels.has(pr):
		var txt: String = labels[pr]
		var w := bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 70
		var r := Rect2(c.x - w * 0.5, c.y + 190, w, 44)
		_card(r, UI.TEAL if pr != "flip" else UI.ORANGE, 22, 4, 5)
		_key(Vector2(r.position.x + 14, r.position.y + 29), "E", 17)
		_t(bold, Vector2(r.position.x + 46, r.position.y + 29), txt, 20, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	if me.seat < 0:
		return
	# speedometer
	var mph := absf(truck.speed) * 2.237
	var p := Vector2(c.x, sz.y - 70)
	_tilt(p, 1.2)
	var r2 := Rect2(-170, -70, 340, 104)
	_card(r2, CREAM, 20, 4, 6)
	draw_style_box(UI.card(INK, 16, 0, 0), Rect2(-160, -60, 120, 84))
	_t(title, Vector2(-160, 2), "%d" % int(mph), 46, UI.YELLOW if mph < 30 else UI.RED, HORIZONTAL_ALIGNMENT_CENTER, 120)
	_t(bold, Vector2(-160, 18), "MPH", 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120)
	var loaded := 0
	var total := 0
	for it in world.items:
		if it.junk or it.is_broken():
			continue
		total += 1
		if truck.local_cargo_point(it.global_position):
			loaded += 1
	_t(bold, Vector2(-26, -36), "CARGO  %d/%d" % [loaded, total], 18, INK)
	var lat := absf(truck.angular_velocity.y * truck.speed)
	var roll := absf(truck.global_basis.x.y)
	var warn := ""
	if roll > 0.22:
		warn = "TIPPING!!"
	elif lat > 6.0:
		warn = "EASY ON THE CORNERS!"
	elif mph > 35:
		warn = "THE VASE IS SCREAMING"
	if warn != "" and fmod(now, 0.5) < 0.32:
		_t(title, Vector2(-26, -6), warn, 18, UI.RED)
	elif me.seat == 0:
		_t(bold, Vector2(-26, -6), "WASD drive · SPACE brake", 15, Color(INK, 0.7))
	else:
		_t(bold, Vector2(-26, -6), "You're the passenger. Judge them.", 15, Color(INK, 0.7))
	var kx := -26.0
	kx += _key(Vector2(kx, 24), "E", 14) + 5
	_t(bold, Vector2(kx, 24), "get out", 15, INK)
	kx += 70
	if me.seat == 0:
		kx += _key(Vector2(kx, 24), "H", 14) + 5
		_t(bold, Vector2(kx, 24), "honk", 15, INK)
	_untilt()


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
