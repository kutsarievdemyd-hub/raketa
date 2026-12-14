## On-screen interface: condition bars, client rage meter, messages, title and results screens.
extends Control

var game: Node

const INK := Color(0.08, 0.1, 0.15)
const ORANGE := Color("#FF7A1A")
const YELLOW := Color("#FFD23F")
const PANEL := Color(0.08, 0.1, 0.15, 0.78)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(pos: Vector2, s: String, font_size: int, color: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, outline: int = 0) -> void:
	var f := _font()
	if outline > 0:
		draw_string_outline(f, pos, s, align, width, font_size, outline, INK)
	draw_string(f, pos, s, align, width, font_size, color)


func _multiline(pos: Vector2, s: String, font_size: int, color: Color, width: float, align: int = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 0) -> void:
	var f := _font()
	if outline > 0:
		draw_multiline_string_outline(f, pos, s, align, width, font_size, -1, outline, INK)
	draw_multiline_string(f, pos, s, align, width, font_size, -1, color)


func _bar(rect: Rect2, frac: float, fill: Color, label: String) -> void:
	draw_rect(rect.grow(3), INK)
	draw_rect(rect, Color(0.25, 0.27, 0.32))
	var r := rect
	r.size.x *= clampf(frac, 0.0, 1.0)
	draw_rect(r, fill)
	_text(rect.position + Vector2(8, rect.size.y - 7), label, 18, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)


func _cond_color(c: float) -> Color:
	return Color("#E63946").lerp(Color("#57CC99"), clampf(c / 100.0, 0.0, 1.0))


func _draw() -> void:
	if game == null or game.couch == null:
		return
	var sz := get_viewport_rect().size

	# --- top-left: job status ---
	draw_rect(Rect2(14, 14, 330, 138), PANEL)
	_text(Vector2(28, 46), "PIVOT!", 30, ORANGE, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	var t: float = game.time
	_text(Vector2(150, 44), "%d:%02d" % [int(t) / 60, int(t) % 60], 24, Color.WHITE)
	var est: float = game.couch.value * game.couch.condition / 100.0
	_text(Vector2(232, 44), "$%d" % int(est), 24, YELLOW)
	_bar(Rect2(28, 64, 300, 28), game.couch.condition / 100.0, _cond_color(game.couch.condition), "Couch  %d%%" % int(game.couch.condition))
	_bar(Rect2(28, 106, 300, 28), game.vase.condition / 100.0, _cond_color(game.vase.condition), "Grandma's Vase (bonus)  %d%%" % int(game.vase.condition))

	# --- top-right: the client ---
	var px := sz.x - 14 - 360
	draw_rect(Rect2(px, 14, 360, 136), PANEL)
	_text(Vector2(px + 14, 44), "Client: Mrs. Higgins", 22, Color("#E2D6FF"))
	var rage_col := Color("#57CC99").lerp(Color("#E63946"), game.rage / 100.0)
	_bar(Rect2(px + 14, 58, 332, 26), game.rage / 100.0, rage_col, "RAGE  %d%%" % int(game.rage))
	if game.client_line != "" and game.time - game.client_line_time < 4.0:
		_multiline(Vector2(px + 14, 108), "\"" + game.client_line + "\"", 17, Color.WHITE, 332, HORIZONTAL_ALIGNMENT_LEFT)

	# --- bottom: controls ---
	if game.state == game.State.PLAYING:
		var c1 = game.movers[0].controls
		var c2 = game.movers[1].controls
		var line := "CHAD: %s move · %s grab (hold) · %s jump · %s shout        KEVIN: %s move · %s grab (hold) · %s jump · %s shout        R restart" % [
			c1.move_name(), c1.grab_name(), c1.jump_name(), c1.shout_name(),
			c2.move_name(), c2.grab_name(), c2.jump_name(), c2.shout_name()]
		draw_rect(Rect2(0, sz.y - 34, sz.x, 34), PANEL)
		_text(Vector2(0, sz.y - 11), line, 16, Color(0.85, 0.88, 0.92), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	# --- center messages ---
	if game.center_msg != "" and game.time < game.center_msg_until and game.state == game.State.PLAYING:
		_multiline(Vector2(0, sz.y * 0.3), game.center_msg, 40, YELLOW, sz.x, HORIZONTAL_ALIGNMENT_CENTER, 10)
	if game.hint != "" and game.state == game.State.PLAYING:
		_text(Vector2(0, sz.y - 60), game.hint, 28, Color("#C8FFB0"), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8)

	match game.state:
		game.State.INTRO:
			_draw_intro(sz)
		game.State.WON:
			_draw_results(sz)
		game.State.LOST:
			_draw_lost(sz)


func _draw_intro(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.1, 0.15, 0.92))
	var cx := sz.x * 0.5
	var y := sz.y * 0.5 - 300
	_text(Vector2(0, y + 110), "PIVOT!", 110, ORANGE, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 18)
	_text(Vector2(0, y + 152), "A Fragile Movers Inc. game  ·  ★☆☆☆☆ 1.2 on Yelp", 22, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	var story := [
		"Carry the COUCH up to Mrs. Higgins on the \"9th\" floor and drop it on the green rug.",
		"The elevator is broken. It's always broken.",
		"One mover can only lift one end, so work together. Grandma's vase is a bonus.",
	]
	for i in story.size():
		_text(Vector2(0, y + 205 + i * 30), story[i], 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# controls table
	var box := Rect2(cx - 380, y + 315, 760, 150)
	draw_rect(box, Color(1, 1, 1, 0.06))
	_text(Vector2(box.position.x + 30, box.position.y + 36), "CHAD (orange)", 24, ORANGE)
	_text(Vector2(box.position.x + 400, box.position.y + 36), "KEVIN (blue)", 24, Color("#3BA7FF"))
	var rows := [["Move", "W A S D", "Arrow keys"], ["Grab (hold)", "Left Shift", "Right Shift"], ["Jump", "Space", "Enter"], ["Shout", "Q", "/"]]
	for i in rows.size():
		var ry: float = box.position.y + 66 + i * 22
		_text(Vector2(box.position.x + 30, ry), rows[i][0] + ":  " + rows[i][1], 18, Color.WHITE)
		_text(Vector2(box.position.x + 400, ry), rows[i][0] + ":  " + rows[i][2], 18, Color.WHITE)
	_text(Vector2(0, y + 500), "Gamepads work too.   R = restart", 18, Color(0.75, 0.8, 0.85), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	var blink := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
	_text(Vector2(0, y + 550), "Press SPACE or ENTER to start", 30, Color(1, 1, 1, blink), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8)


func _draw_results(sz: Vector2) -> void:
	var r: Dictionary = game.results
	if r.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.1, 0.15, 0.9))
	var cx := sz.x * 0.5
	var y := sz.y * 0.5 - 250
	_text(Vector2(0, y + 50), "DELIVERED!", 64, Color("#57CC99"), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 12)
	var stars := ""
	for i in 5:
		stars += "★" if i < r["stars"] else "☆"
	_text(Vector2(0, y + 105), stars, 48, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8)
	var lines := [
		"Couch (%d%%):  $%d" % [int(r["couch_cond"]), int(r["couch_pay"])],
		("Grandma's Vase (%d%%):  $%d" % [int(r["vase_cond"]), int(r["vase_pay"])]) if r["vase_in"] else "Grandma's Vase:  not delivered  ($0)",
		"Time bonus:  $%d" % int(r["time_bonus"]),
	]
	for i in lines.size():
		_text(Vector2(0, y + 150 + i * 28), lines[i], 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	_text(Vector2(0, y + 245), "TOTAL:  $%d" % int(r["total"]), 34, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 6)
	_multiline(Vector2(cx - 420, y + 290), "Mrs. Higgins wrote:  " + r["review"], 22, Color("#E2D6FF"), 840)
	_multiline(Vector2(cx - 420, y + 360), "Commentator:  " + r["commentary"], 20, ORANGE, 840)
	var ach: Array = r["achievements"]
	if ach.size() > 0:
		_text(Vector2(0, y + 440), "ACHIEVEMENTS", 20, Color("#C8FFB0"), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		for i in ach.size():
			_text(Vector2(0, y + 466 + i * 22), "🏆 " + ach[i], 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	_text(Vector2(0, sz.y - 30), "Press SPACE / ENTER to play again", 22, Color(0.8, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER, sz.x)


func _draw_lost(sz: Vector2) -> void:
	var r: Dictionary = game.results
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.2, 0.05, 0.05, 0.86))
	var cx := sz.x * 0.5
	var y := sz.y * 0.5 - 140
	_text(Vector2(0, y + 40), "FIRED.", 90, Color("#E63946"), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 14)
	_multiline(Vector2(cx - 400, y + 110), r.get("reason", ""), 32, Color.WHITE, 800)
	_multiline(Vector2(cx - 400, y + 220), "Commentator:  " + r.get("commentary", ""), 20, ORANGE, 800)
	_text(Vector2(0, sz.y - 30), "Press SPACE / ENTER to try again", 22, Color(0.9, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
