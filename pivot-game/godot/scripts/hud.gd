## On-screen interface: crosshair, grab prompts, money/time/rage, messages,
## the pause menu and the results screen.
extends Control

var world: Node
var paused: bool = false

const INK := Color(0.08, 0.1, 0.15)
const ORANGE := Color("#FF7A1A")
const YELLOW := Color("#FFD23F")
const GREEN := Color("#57CC99")
const RED := Color("#E63946")
const PANEL := Color(0.08, 0.1, 0.15, 0.72)

var _menu: PanelContainer
var _help_until: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_until = Time.get_ticks_msec() / 1000.0 + 14.0
	_build_menu()


func _build_menu() -> void:
	_menu = PanelContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.position = Vector2(-210, -200)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.15, 0.94)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(24)
	_menu.add_theme_stylebox_override("panel", sb)
	add_child(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_menu.add_child(v)
	var t := Label.new()
	t.text = "PAUSED"
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", ORANGE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var info := Label.new()
	info.name = "Info"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 16)
	v.add_child(info)
	var sl := Label.new()
	sl.text = "Mouse sensitivity"
	v.add_child(sl)
	var slider := HSlider.new()
	slider.min_value = 0.0006
	slider.max_value = 0.006
	slider.step = 0.0001
	slider.value = Net.mouse_sensitivity
	slider.value_changed.connect(func(x): Net.mouse_sensitivity = x)
	v.add_child(slider)
	for spec in [["Resume", _resume], ["Restart level (host)", _restart], ["Leave to menu", _leave], ["Quit game", func(): get_tree().quit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 20)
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
	elif event is InputEventMouseButton and event.pressed and not paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not world.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _session_info() -> String:
	if not Net.is_online():
		return "Solo game."
	if multiplayer.is_server():
		var ips: Array = []
		for a in IP.get_local_addresses():
			if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254"):
				ips.append(a)
		return "Hosting on port %d.\nFriends join with your IP: %s\n(%d players)" % [Net.PORT, ", ".join(ips) if not ips.is_empty() else "?", Net.roster.size()]
	return "Connected. %d players." % Net.roster.size()


func _process(_delta: float) -> void:
	queue_redraw()


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(pos: Vector2, s: String, size: int, color: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, outline: int = 0) -> void:
	var f := _font()
	if outline > 0:
		draw_string_outline(f, pos, s, align, width, size, outline, INK)
	draw_string(f, pos, s, align, width, size, color)


func _multi(pos: Vector2, s: String, size: int, color: Color, width: float, align: int = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 0) -> void:
	var f := _font()
	if outline > 0:
		draw_multiline_string_outline(f, pos, s, align, width, size, -1, outline, INK)
	draw_multiline_string(f, pos, s, align, width, size, -1, color)


func _bar(rect: Rect2, frac: float, fill: Color, label: String) -> void:
	draw_rect(rect.grow(2), INK)
	draw_rect(rect, Color(0.25, 0.27, 0.32))
	var r := rect
	r.size.x *= clampf(frac, 0.0, 1.0)
	draw_rect(r, fill)
	_text(rect.position + Vector2(8, rect.size.y - 6), label, 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)


func _cond(c: float) -> Color:
	return RED.lerp(GREEN, clampf(c / 100.0, 0.0, 1.0))


func _draw() -> void:
	if world == null or world.items.is_empty():
		return
	var sz := get_viewport_rect().size
	var c := sz * 0.5
	var me = world.local_player()

	# --- top-left: the job ---
	draw_rect(Rect2(16, 16, 300, 74), PANEL)
	_text(Vector2(30, 48), "PIVOT!", 26, ORANGE, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	var t: float = world.time
	_text(Vector2(128, 46), "%d:%02d" % [int(t) / 60, int(t) % 60], 22, Color.WHITE)
	var est := 0.0
	for it in world.items:
		est += it.value * it.condition / 100.0
	_text(Vector2(210, 46), "$%d" % int(est), 22, YELLOW)
	var couch = world.items[0]
	_bar(Rect2(30, 60, 272, 20), couch.condition / 100.0, _cond(couch.condition), "Couch  %d%%" % int(couch.condition))

	# --- top-right: the client ---
	var px := sz.x - 16 - 330
	draw_rect(Rect2(px, 16, 330, 104), PANEL)
	_text(Vector2(px + 14, 42), "Mrs. Higgins  ·  Apt \"9\"", 18, Color("#E2D6FF"))
	_bar(Rect2(px + 14, 52, 302, 22), world.rage / 100.0, GREEN.lerp(RED, world.rage / 100.0), "RAGE  %d%%" % int(world.rage))
	if world.client_line != "" and world.time - world.client_line_time < 5.0:
		_multi(Vector2(px + 14, 96), "\"" + world.client_line + "\"", 15, Color.WHITE, 302, HORIZONTAL_ALIGNMENT_LEFT)

	# --- crosshair + grab prompt ---
	if me != null and world.results.is_empty():
		var hover = me.hover_item()
		var holding: bool = me.grab_item >= 0
		var col := Color(1, 1, 1, 0.85)
		if hover != null or holding:
			col = YELLOW
		draw_circle(c, 3.5 if not holding else 6.0, INK)
		draw_circle(c, 2.5 if not holding else 5.0, col)
		if hover != null and not holding:
			_text(Vector2(0, c.y + 44), "[LMB] grab  " + hover.grab_label(), 20, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 5)
			_bar(Rect2(c.x - 70, c.y + 56, 140, 14), hover.condition / 100.0, _cond(hover.condition), "")
		elif holding:
			var it = world.item_by_id(me.grab_item)
			if it != null:
				_text(Vector2(0, c.y + 44), it.item_name + "  %d%%" % int(it.condition), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 5)
				_text(Vector2(0, c.y + 68), "[Wheel] closer / farther   [RMB] throw", 15, Color(0.85, 0.88, 0.92), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 4)

	# --- messages ---
	var now := Time.get_ticks_msec() / 1000.0
	if world.center_msg != "" and now < world.center_msg_until:
		_multi(Vector2(0, sz.y * 0.28), world.center_msg, 34, YELLOW, sz.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
	if world.hint != "":
		_text(Vector2(0, sz.y - 90), world.hint, 26, Color("#C8FFB0"), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 7)

	# --- controls help for the first seconds ---
	if now < _help_until and world.results.is_empty():
		var a := clampf(_help_until - now, 0.0, 1.0)
		var lines := [
			"Get the COUCH up to Mrs. Higgins and drop it on her rug. The elevator is broken.",
			"WASD move · Mouse look · Shift sprint · Space jump · LMB (hold) grab · Wheel distance · RMB throw · Q shout · Esc menu",
		]
		draw_rect(Rect2(0, sz.y - 70, sz.x, 62), Color(0.08, 0.1, 0.15, 0.6 * a))
		_text(Vector2(0, sz.y - 44), lines[0], 19, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_text(Vector2(0, sz.y - 18), lines[1], 16, Color(0.85, 0.88, 0.92, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	if not world.results.is_empty():
		_draw_results(sz)


func _draw_results(sz: Vector2) -> void:
	var r: Dictionary = world.results
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.1, 0.15, 0.88))
	var cx := sz.x * 0.5
	var y := 70.0
	var won: bool = r["state"] == world.State.WON
	_text(Vector2(0, y + 40), "DELIVERED!" if won else "FIRED.", 70, GREEN if won else RED, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 12)
	y += 70
	if won:
		var stars := ""
		for i in 5:
			stars += "★" if i < r["stars"] else "☆"
		_text(Vector2(0, y + 40), stars, 46, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8)
		y += 60
		for l in r["lines"]:
			var s: String = "%s (%d%%):  %s" % [l[0], l[1], ("$%d" % l[3]) if l[2] else "not delivered"]
			_text(Vector2(0, y + 22), s, 19, Color.WHITE if l[2] else Color(0.6, 0.62, 0.66), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			y += 24
		_text(Vector2(0, y + 24), "Time bonus:  $%d" % r["time_bonus"], 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		y += 30
		_text(Vector2(0, y + 34), "TOTAL:  $%d" % r["total"], 32, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 6)
		y += 50
	else:
		_multi(Vector2(cx - 400, y + 30), r.get("reason", ""), 30, Color.WHITE, 800)
		y += 90
	_multi(Vector2(cx - 450, y + 24), "Mrs. Higgins wrote:  " + r["review"], 20, Color("#E2D6FF"), 900)
	y += 56
	_multi(Vector2(cx - 450, y + 24), "Commentator:  " + r["commentary"], 18, ORANGE, 900)
	y += 60
	var aw: Array = r["awards"]
	if not aw.is_empty():
		_text(Vector2(0, y + 20), "AWARDS", 20, Color("#C8FFB0"), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		y += 26
		for a in aw:
			_text(Vector2(0, y + 20), "🏆 %s: %s (%s)" % [a[0], a[1], a[2]], 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			y += 24
	var foot := "Press ENTER to play again · Esc for menu" if multiplayer.is_server() else "Waiting for the host to restart... · Esc for menu"
	_text(Vector2(0, sz.y - 30), foot, 20, Color(0.8, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
