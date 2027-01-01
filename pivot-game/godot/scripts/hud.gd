## On-screen interface: crosshair, grab prompts, the job ticket (time, money, items),
## Mrs. Higgins' rage card, messages, the pause menu and the results screen.
## Everything is drawn as chunky, slightly tilted "sticker" cards.
extends Control

const Art = preload("res://scripts/art.gd")
const UI = preload("res://scripts/ui.gd")
const Planes = preload("res://scripts/planes.gd")
const Cars = preload("res://scripts/cars.gd")
const SettingsUI = preload("res://scripts/settings_ui.gd")
const Career = preload("res://scripts/career.gd")
const Skills = preload("res://scripts/skills.gd")
const AirTraffic = preload("res://scripts/air_traffic.gd")
const Chart = preload("res://scripts/chart.gd")
const Roads = preload("res://scripts/roads.gd")
const Picks = preload("res://scripts/picks.gd")
const INK := UI.INK
const CREAM := UI.CREAM

var world: Node
var paused: bool = false

var tuner: Control = null       # BODGE & DODGE's counter, while one's standing at it (tune_ui.gd), or the map (chart.gd)
var mark := Vector3.INF         # where they've put a mark on the map (nowhere),
var mark_name := ""             # what's there,
var _mark_beam: Array = []      # and the light over it
var tuner_gone := 0             # (till which tick what one does with the keys isn't for the game yet)
var _menu: PanelContainer
var _pause_root: Control
var _menu_body: Control
var _in_settings := false
var _fps_label: Label
var _fps_t := 0.0
var _session_start: float = 0.0
var _hint_seen := ""
var _last_line: String = ""
var _line_pop: float = 0.0
var _shown_rage: float = 0.0
var _shown_money: float = 0.0
var _seen_bill := 0          # the city's bill so far, and the bits of it still floating up: [dollars, since]
var _bill_pops: Array = []


func _ready() -> void:
	# anchors AND offsets: anchors alone keep the zero size the control was born with, which
	# left the pause window and the FPS counter pinned to the top-left corner
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme()
	_session_start = Net.now()
	_build_menu()
	# Settings > Show FPS: a small counter at the top, out of the way of the cards
	_fps_label = Label.new()
	_fps_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_fps_label.offset_left = -330
	_fps_label.offset_right = 330
	_fps_label.offset_top = 4
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_label.add_theme_font_size_override("font_size", 14)
	_fps_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_fps_label.add_theme_constant_override("outline_size", 6)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fps_label)


func _build_menu() -> void:
	# the pause menu ("coffee break"): the main menu's paper window, centred whatever the screen,
	# with the settings one click away. Too short a screen and it scrolls; nothing hides past the edge.
	_pause_root = Control.new()
	_pause_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_root.theme = SettingsUI.make_theme()
	add_child(_pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(center)
	_menu = PanelContainer.new()
	_menu.theme_type_variation = "MenuWindow"
	center.add_child(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_menu.add_child(v)
	var t := SettingsUI.label("Coffee break", 44, SettingsUI.TEXT, UI.title())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := SettingsUI.label("(unpaid, as always)", 16, SettingsUI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var info := SettingsUI.label("", 16, SettingsUI.MUTED)
	info.name = "Info"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	_codes = VBoxContainer.new()
	_codes.add_theme_constant_override("separation", 6)
	v.add_child(_codes)
	Net.meet.changed.connect(_door_news)
	_menu_body = Control.new()
	_menu_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_menu_body)
	_show_pause_main()
	get_viewport().size_changed.connect(_fit_pause)
	_pause_root.visible = false


var _codes: VBoxContainer
var _told_code := ""

## The host's codes for the friends, each with a button that copies it.
func _show_codes() -> void:
	for c in _codes.get_children():
		_codes.remove_child(c)
		c.queue_free()
	if not Net.is_online() or not multiplayer.is_server() or Net.meet.state == "":
		return
	for q in Net.meet.codes():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var who := SettingsUI.label(q[0], 16, SettingsUI.MUTED)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		row.add_child(SettingsUI.label(q[1], 30, SettingsUI.ACCENT_DARK, UI.title()))
		var b := SettingsUI.button("Copy", "Seg", world.sfx if world != null else null)
		b.custom_minimum_size = Vector2(92, 40)
		b.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(q[1])
			b.text = "Copied")
		row.add_child(b)
		_codes.add_child(row)


## The router has answered: the best code there is goes on the screen for a moment, and into the clipboard.
func _door_news() -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	if paused:
		_menu.find_child("Info", true, false).text = _session_info()
		_show_codes()
	if Net.meet.state in ["", "asking"]:
		return
	var all: Array = Net.meet.codes()
	if all.is_empty() or _told_code == all[0][1]:
		return
	_told_code = all[0][1]
	while Net.covered():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if not Net.automated():
		DisplayServer.clipboard_set(all[0][1])
	Net.code_toast(all[0][0], all[0][1])


## The list of buttons (what Escape shows).
func _show_pause_main() -> void:
	for c in _menu_body.get_children():
		c.queue_free()
	_in_settings = false
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 10)
	_menu_body.add_child(col)
	var specs := [["Back to work", _resume, "Primary"], ["The map", _open_chart, "Seg"], ["What you're good at", _show_pause_skills, "Seg"], ["Settings", _show_pause_settings, "Seg"]]
	if multiplayer.is_server():
		specs.append(["Restart job", _restart, "Seg"])
	specs.append(["Leave to menu", _leave, "Seg"])
	specs.append(["Quit game", func(): Net.quit_game(), "Seg"])
	for spec in specs:
		var b := SettingsUI.button(spec[0], spec[2], world.sfx if world != null else null)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(spec[1])
		col.add_child(b)
	_fit_pause()


## Sound, mouse, screen and graphics, without leaving the job.
func _show_pause_settings() -> void:
	_pause_page().add_child(SettingsUI.build(world.sfx if world != null else null, true))
	_fit_pause()


## An empty page of the pause window, with a way back.
func _pause_page() -> VBoxContainer:
	for c in _menu_body.get_children():
		c.queue_free()
	_in_settings = true
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 10)
	_menu_body.add_child(col)
	var back := SettingsUI.button("<  Back", "Seg", world.sfx if world != null else null)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_show_pause_main)
	col.add_child(back)
	return col


## What they've got better at by doing it, and how far it is to the next bit.
func _show_pause_skills() -> void:
	var page := _pause_page()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for k: String in Skills.ALL:
		var card := PanelContainer.new()
		var look := SettingsUI.flat(Color.WHITE, 12, 2, Color(SettingsUI.TEXT, 0.07))
		look.content_margin_top = 10
		look.content_margin_bottom = 12
		look.content_margin_left = 18
		look.content_margin_right = 18
		card.add_theme_stylebox_override("panel", look)
		list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)
		var top := HBoxContainer.new()
		v.add_child(top)
		var name_ := SettingsUI.label(Skills.ALL[k][0], 22, SettingsUI.TEXT)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_)
		top.add_child(SettingsUI.label("%d of %d" % [Skills.level(k), Skills.MOST], 20, SettingsUI.ACCENT_DARK))
		v.add_child(SettingsUI.label(Skills.ALL[k][2], 15, SettingsUI.MUTED))
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(0, 18)
		bar.draw.connect(_draw_level.bind(bar, k))
		v.add_child(bar)
	_fit_pause()


## Ten boxes, the full ones filled, the next one as far as they've got.
func _draw_level(bar: Control, k: String) -> void:
	var n := Skills.level(k)
	var w := (bar.size.x + 6.0) / Skills.MOST
	for i in Skills.MOST:
		var r := Rect2(i * w, 7, w - 6.0, 10)
		bar.draw_style_box(UI.flat(SettingsUI.PAPER2.darkened(0.04), 5), r)
		var much := 1.0 if i < n else Skills.on_the_way(k) if i == n else 0.0
		if much > 0.06:
			bar.draw_style_box(UI.flat(SettingsUI.ACCENT if i < n else Color(SettingsUI.ACCENT, 0.5), 5), Rect2(r.position, Vector2(r.size.x * much, r.size.y)))


## However short the window: the panel takes at most the screen less a margin, and its
## inside scrolls.
func _fit_pause() -> void:
	if _menu_body == null:
		return
	var vp := get_viewport_rect().size
	var w := 460.0 if not _in_settings else minf(760.0, vp.x - 80.0)
	var want_h := 392.0 if not _in_settings else 720.0
	var h := minf(want_h, vp.y - 260.0)
	_menu_body.custom_minimum_size = Vector2(w, maxf(200.0, h))


func _resume() -> void:
	paused = false
	_pause_root.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Net.save_settings()


func _restart() -> void:
	if multiplayer.is_server():
		world.again()
	_resume()


func _leave() -> void:
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.leave_requested.emit()


## The map, over everything (M; chart.gd).
func _open_chart() -> void:
	if world == null or tuner != null or world.local_player() == null or not world.results.is_empty():
		return
	if paused:
		_resume()
	var ui := Chart.new()
	ui.world = world
	tuner = ui
	add_child(ui)


## A mark somewhere on the map: the way there is shown till they've come to it.
func set_mark(p: Vector3, what: String) -> void:
	unmark()
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 400.0, p.z), Vector3(p.x, -3.0, p.z), 1)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
	p.y = maxf(hit["position"].y, -1.2) if not hit.is_empty() else -1.2
	mark = p
	mark_name = what
	_mark_beam = load("res://scripts/city.gd").make_marker(world.level_root, p, UI.BLUE)
	world.sfx.play("pop", -10.0, 1.2)


func unmark() -> void:
	mark = Vector3.INF
	for b in _mark_beam:
		if is_instance_valid(b):
			b.queue_free()
	_mark_beam = []


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and not paused and tuner == null and not Net.covered() and world.opening == null:
		get_viewport().set_input_as_handled()
		_open_chart()
	elif event.is_action_pressed("pause") and tuner != null:
		get_viewport().set_input_as_handled()
		tuner.close()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if paused and _in_settings:
			# Escape in the settings: back to the list, not straight back to work
			Net.save_settings()
			_show_pause_main()
			return
		paused = not paused
		_pause_root.visible = paused
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
		if paused:
			_show_pause_main()
			var info: Label = _menu.find_child("Info", true, false)
			info.text = _session_info()
			_show_codes()
		else:
			Net.save_settings()
	elif event.is_action_pressed("restart") and multiplayer.is_server():
		world.again()
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not world.results.is_empty() and multiplayer.is_server():
		world.again()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_N and not world.results.is_empty() and multiplayer.is_server():
		world.again(Career.next_job(world.job_id))
	elif event is InputEventMouseButton and event.pressed and not paused and tuner == null and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not world.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _session_info() -> String:
	if not Net.is_online():
		return "Solo job. Nobody to blame but yourself."
	if multiplayer.is_server():
		return "You're hosting: %d of %d movers. %s" % [Net.roster.size(), Net.MAX_PLAYERS, Net.meet.advice()]
	return "Connected. %d movers on the job." % Net.roster.size()


func _process(delta: float) -> void:
	if _dip_t >= 0.0:
		_tick_dip(delta)
	if world != null:
		_shown_rage = lerpf(_shown_rage, world.rage, minf(1.0, delta * 6.0))
		var est := 0.0
		for it in world.items:
			if it.junk:
				continue
			est += it.value * it.condition / 100.0
		_shown_money = lerpf(_shown_money, est, minf(1.0, delta * 5.0))
		if world.city_bill > _seen_bill:
			_bill_pops.append([world.city_bill - _seen_bill, Net.now()])
		_seen_bill = world.city_bill
		if world.client_line != _last_line:
			_last_line = world.client_line
			_line_pop = 1.0
		_voice_triggers()
		# the PICKUP / DROP-OFF light columns hide when you're right there
		var cam := get_viewport().get_camera_3d()
		if mark != Vector3.INF and tuner == null:
			var p = world.local_player()
			if p != null and Vector2(p.global_position.x - mark.x, p.global_position.z - mark.z).length() < (11.0 if p.seat < 0 else 17.0):
				unmark()
				world.sfx.play("ding", -8.0, 1.25)
		if cam != null and world.anchors.has("markers"):
			for l in world.anchors["markers"]:
				if is_instance_valid(l):
					var flat := Vector2(cam.global_position.x - l.global_position.x, cam.global_position.z - l.global_position.z)
					l.visible = flat.length() > 26.0
	_line_pop = maxf(0.0, _line_pop - delta * 4.0)
	_fps_label.visible = Net.show_fps
	if Net.show_fps:
		_fps_t -= delta
		if _fps_t <= 0.0:
			_fps_t = 0.25
			_fps_label.text = Net.pace.report() if Net.pace != null else "%d FPS" % Engine.get_frames_per_second()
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
		elif me.near_truck_prompt() == "enter_driver" and me.prompt_vehicle != null and me.prompt_vehicle.kind in ["truck", "ship", "train", "plane"]:
			_tutorial("tut_truck" if me.prompt_vehicle.kind == "truck" else "tut_" + String(me.prompt_vehicle.kind))
		elif world.truck != null and world.anchors.has("dropoff") and world.truck.global_position.distance_to(world.anchors.get("arrive", world.anchors["dropoff"])) < 35.0:
			_tutorial("tut_couch" if world.job_id == 0 else "tut_zone")
		elif world.time > 100.0:
			_tutorial("tut_shout")
	if me.seat == 0 and me.vehicle != null and me.vehicle == world.truck and world.truck.kind == "truck":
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

## The clock at the kart track, under the ticket: how long this lap's been going on; for a moment, how long the last one was.
func _draw_lap(k, y: float) -> void:
	if not k.on:
		return
	var shows: bool = k.ago < 3.0
	var secs: float = k.last if shows else k.time
	_tilt(Vector2(24, y), 1.0)
	_card(Rect2(0, 0, 214, 46), CREAM if not shows else UI.YELLOW)
	_clock(Vector2(24, 23), 12, secs)
	_t(UI.title(), Vector2(46, 34), "%d:%04.1f" % [int(secs) / 60, fmod(secs, 60.0)], 27, INK)
	var b: float = k.best()
	_t(UI.bold(), Vector2(152, 20), "BEST", 11, Color(INK, 0.6))
	_t(UI.bold(), Vector2(152, 36), "%.1f" % b if b > 0.0 else "--", 15, INK)
	_untilt()


const MEDAL := [Color("#8B93A7"), Color("#C98A55"), Color("#CBD5E1"), Color("#FFC93C")]


## A race (races.gd): the clock and how far behind Dash; three, two, one; and at the end how it went.
func _draw_race(r, sz: Vector2) -> void:
	var title := UI.title()
	var bold := UI.bold()
	var c := sz * 0.5
	if r.on >= 0:
		var n: String = r.COURSES[r.on][1]
		_tilt(Vector2(24, 200), 1.0)
		_card(Rect2(0, 0, 306, 78), CREAM)
		_t(bold, Vector2(16, 23), n.to_upper(), 14, Color(INK, 0.65))
		_clock(Vector2(28, 52), 13, maxf(0.0, r.time))
		_t(title, Vector2(52, 64), r.clock(maxf(0.0, r.time)), 32, INK)
		var m := 0
		for k: int in [1, 2, 3]:
			if r.time <= r.par(r.on, k):
				m = k
		draw_circle(Vector2(186, 52), 11, INK)
		draw_circle(Vector2(186, 52), 8, MEDAL[m])
		_t(bold, Vector2(204, 58), r.clock(r.par(r.on, maxi(m, 1))), 17, INK)
		_untilt()
		if r.phase == "count":
			var t: float = -r.time
			var k := 1.0 - fmod(t, 1.0)
			var px := int(150.0 * (1.0 + 0.5 * maxf(0.0, 1.0 - k * 5.0)))
			var s := str(ceili(t))
			_t(title, Vector2(c.x - 200, c.y - 40), s, px, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 400, 26)
			if r.late > 0.0:
				_t(title, Vector2(c.x - 300, c.y + 24), "TOO EARLY!  +3 s", 36, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, 600, 10)
		elif r.time - r.late < 0.9 and r.time >= r.late and r.gate == 0 and r.COURSES[r.on][2] != "air":
			var a: float = 1.0 - maxf(0.0, (r.time - r.late - 0.5) / 0.4)
			_t(title, Vector2(c.x - 300, c.y - 40), "GO!", 170, Color(UI.GREEN, a), HORIZONTAL_ALIGNMENT_CENTER, 600, 26 if a >= 1.0 else 0)
		elif r.time - r.split_t < 1.8:
			var a: float = clampf((1.8 - (r.time - r.split_t)) / 0.4, 0.0, 1.0)
			var s := "%+.1f" % r.split
			_t(title, Vector2(c.x - 200, 118), s, 46, Color(UI.GREEN if r.split <= 0.0 else UI.RED, a), HORIZONTAL_ALIGNMENT_CENTER, 400, 12 if a >= 1.0 else 0)
			_t(bold, Vector2(c.x - 200, 142), "ahead of Dash" if r.split <= 0.0 else "behind Dash", 17, Color(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER, 400, 6 if a >= 1.0 else 0)
		return
	var age: float = r._age - r.result_t
	if not r.result.is_empty() and age < 8.0:
		var e: Dictionary = r.result
		var m: int = e["medal"]
		var slide := 1.0 - pow(1.0 - clampf(age / 0.35, 0.0, 1.0), 3.0)
		if age > 7.6:
			slide = (8.0 - age) / 0.4
		_tilt(Vector2(c.x - 215, lerpf(-240.0, 84.0, slide)), -1.2)
		_card(Rect2(0, 0, 430, 204), CREAM)
		draw_style_box(UI.card(UI.SLATE, 18, 4, 0), Rect2(0, 0, 430, 48))
		_t(title, Vector2(18, 36), r.COURSES[e["k"]][1], 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
		draw_circle(Vector2(76, 126), 50, INK)
		draw_circle(Vector2(76, 126), 45, MEDAL[m])
		draw_circle(Vector2(76, 126), 36, Color(MEDAL[m].lightened(0.35)))
		_t(title, Vector2(26, 144), str(4 - m) if m > 0 else ":(", 50, INK, HORIZONTAL_ALIGNMENT_CENTER, 100)
		_t(title, Vector2(148, 104), r.clock(e["secs"]), 44, INK)
		_t(bold, Vector2(150, 128), ["NOT TODAY", "BRONZE  ·  SORRY WE MISSED YOU", "SILVER  ·  NEXT-DAY DELIVERY", "GOLD  ·  SAME-DAY DELIVERY"][m], 15, INK)
		var small: String = "Dash: %s" % r.clock(r.par(e["k"], 3))
		if e["best"] and e["was"] > 0.0:
			small += "     your best, by %.1f s" % (e["was"] - e["secs"])
		elif not e["best"]:
			small += "     your best: %s" % r.clock(e["was"])
		_t(bold, Vector2(150, 152), small, 15, Color(INK, 0.65))
		if e["pay"] > 0:
			_t(title, Vector2(150, 187), "+$%d" % e["pay"], 28, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
		else:
			_t(bold, Vector2(150, 182), "The next one's %s" % r.clock(r.par(e["k"], mini(3, m + 1))) if m < 3 else "There's nothing left to win here. Again?", 15, Color(INK, 0.65))
		_untilt()
	elif r.box >= 0:
		var k: int = r.box
		_key_row(Vector2(c.x, c.y + 52), [["H", "race Dash"]])
		_t(title, Vector2(c.x - 300, c.y + 104), r.COURSES[k][1], 28, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 600, 8)
		_t(bold, Vector2(c.x - 300, c.y + 128), "%.1f km   ·   gold %s   silver %s   bronze %s" % [float(r.way(k)["long"]) / 1000.0, r.clock(r.par(k, 3)), r.clock(r.par(k, 2)), r.clock(r.par(k, 1))], 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 600, 6)


func _draw() -> void:
	if world == null or world.items.is_empty():
		return
	var sz := get_viewport_rect().size
	if world.opening != null:
		_draw_bubbles(sz, world.voice)      # (at the pictures: only what they say)
		return
	var c := sz * 0.5
	var me = world.local_player()
	var now := Net.now()
	var title := UI.title()
	var bold := UI.bold()
	var body := UI.body()
	if tuner != null:
		# (at the counter: only what Dot has to say about it)
		_draw_cards(sz, world.voice)
		return

	# --- top-left: the job ticket ---
	var free: bool = world.free_roam
	_tilt(Vector2(22, 18), -1.5)
	_card(Rect2(0, 0, 340, 112 if free else 150), CREAM)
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
	var late: bool = t > world.par_time and not free
	_t(title, Vector2(52, 98), "%d:%02d" % [int(t) / 60, int(t) % 60], 28, UI.RED if late else INK)
	# cash pill (on a day off: what the town will want for the damage)
	var cash := "$%d" % int(_shown_money)
	if free:
		cash = "DAY OFF" if world.city_bill == 0 else "CITY BILL $%d" % world.city_bill
	var csz := 20 if free else 26
	var cw := title.get_string_size(cash, HORIZONTAL_ALIGNMENT_LEFT, -1, csz).x + 26
	_card(Rect2(326 - cw, 70, cw, 36), UI.GREEN if not free else (UI.TEAL if world.city_bill == 0 else UI.RED), 18, 3, 3)
	_t(title, Vector2(339 - cw, 98 if not free else 95), cash, csz, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	# couch condition + every item as a little chip
	var couch = world.items[0]
	if not free:
		var main_name: String = String(couch.item_name).to_upper().split(" (")[0].split(":")[0]
		var ns := 14
		while ns > 9 and bold.get_string_size(main_name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x > 53.0:
			ns -= 1
		while main_name.length() > 3 and bold.get_string_size(main_name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x > 53.0:
			main_name = main_name.left(-1)
		_t(bold, Vector2(14, 129 - (14 - ns) * 0.4), main_name, ns, INK)
		_bar(Rect2(70, 113, 140, 22), couch.condition / 100.0, _cond_col(couch.condition), 5)
	var x := 220.0
	var chips := 0
	for i in range(1, world.items.size() if not free else 0):
		chips += 0 if world.items[i].junk else 1
	var pitch := minf(23.0, 108.0 / maxf(1.0, chips))   # (they get narrower rather than run off the ticket)
	for i in range(1, world.items.size() if not free else 0):
		var it = world.items[i]
		if it.junk:
			continue
		var rc := Rect2(x, 113, pitch - minf(5.0, pitch * 0.25), 22)
		var mx := minf(4.0, rc.size.x * 0.25)
		_card(rc, _cond_col(it.condition) if not it.is_broken() else Color("#5B5F78"), 5, 2, 2)
		if it.is_broken():
			draw_line(rc.position + Vector2(mx, 5), rc.end - Vector2(mx, 5), INK, 2.5)
			draw_line(Vector2(rc.end.x - mx, rc.position.y + 5), Vector2(rc.position.x + mx, rc.end.y - 5), INK, 2.5)
		x += pitch
	_untilt()
	# something of the town's got broken: what it costs floats up beside the ticket
	for k in range(_bill_pops.size() - 1, -1, -1):
		var age: float = now - _bill_pops[k][1]
		if age > 1.8:
			_bill_pops.remove_at(k)
			continue
		var fade := clampf((1.8 - age) / 0.6, 0.0, 1.0)
		var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - age * 6.0)
		_t(title, Vector2(376, 108 - age * 34.0 - 24.0 * (_bill_pops.size() - 1 - k)), "-$%d" % _bill_pops[k][0], int(24 * pop), Color(UI.RED, fade),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 7 if fade >= 1.0 else 0)

	if world.anchors.get("laps") != null:
		_draw_lap(world.anchors["laps"], 144.0 if free else 182.0)
	_draw_objective(me)
	if world.anchors.get("races") != null:
		_draw_race(world.anchors["races"], sz)
	_draw_truck(sz, c, me, now)
	if me != null and world.parts != null and world.results.is_empty():
		var line: String = world.parts.prompt()
		if line != "":
			_key_row(Vector2(c.x, c.y + 52), [["E", line]])
			if world.parts.how_far > 0.0:
				_bar(Rect2(c.x - 90, c.y + 70, 180, 14), world.parts.how_far, Color("#F4F1E8"), 5)
	if world.anchors.get("guns") != null and me != null and world.results.is_empty():
		_draw_arms(sz, c, me, world.anchors["guns"])
	if not free:
		_draw_client(sz, now)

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
		elif me.hover_loose() != null:
			_loose_tag(c, me.hover_loose())
		if world.hint == "Delivering...":
			# a little ring fills while it settles into place
			var f := fmod(now * 0.9, 1.0)
			draw_arc(c, 20.0, -PI / 2, -PI / 2 + TAU * f, 32, Color(UI.GREEN, 0.9), 4.0)

	_draw_wanted(sz, me, now, free)
	if me != null:
		_draw_swim(sz, me, now)
	_draw_speech(sz)
	_draw_icing(sz, now)
	_draw_sheet(sz, me, now)

	_draw_dip(sz)
	if not world.results.is_empty():
		_draw_results(sz)


# ---------------------------------------------------------------- in the water (swim.gd)

var _air_seen := -9.0            # when the breath was last short of full
var _swum := 0.0                 # s of swimming so far (the keys are shown to begin with)

func _draw_swim(sz: Vector2, me, now: float) -> void:
	var s = me.swim
	if not s.on:
		return
	_swum += get_process_delta_time()
	var c := Vector2(sz.x * 0.5, sz.y - 96.0)
	if s.under or s.breath < 0.98:
		_air_seen = now
	if now - _air_seen < 0.8:
		# a row of bubbles: they pop one after the other
		var n := 9
		for i in n:
			var left: float = clampf(s.breath * n - i, 0.0, 1.0)
			var at := c + Vector2((i - (n - 1) * 0.5) * 30.0, sin(now * 2.6 + i * 0.9) * 2.5)
			draw_arc(at, 11.5, 0, TAU, 28, Color(INK, 0.35), 3.0)
			if left <= 0.0:
				continue
			var r := 10.5 * (0.45 + 0.55 * left)
			var col := Color("#7FD4F2") if s.breath > 0.28 or fmod(now, 0.4) < 0.2 else UI.RED
			draw_circle(at, r + 2.5, INK)
			draw_circle(at, r, col)
			draw_circle(at + Vector2(-r * 0.32, -r * 0.34), r * 0.26, Color(1, 1, 1, 0.9))
	if me.hover_item() != null or me.near_truck_prompt() != "":
		return
	if s.far and s.t > 5.0:
		_key_row(Vector2(sz.x * 0.5, sz.y - 30), [["H", "whistle for the coastguard"]], _cards_right + 18.0)
	elif _swum < 45.0:
		_key_row(Vector2(sz.x * 0.5, sz.y - 30), [["Ctrl", "dive"], ["Space", "up, and out of it"], ["Shift", "faster"]], _cards_right + 18.0)


# ---------------------------------------------------------------- a moment of black (somebody's brought somewhere)

var _dip_t := -1.0
var _dip_says := ""
var _dip_do := Callable()

## Everything goes dark, `what` is done, and it's light again. Nobody is ever moved without it.
func dip(says: String, what: Callable) -> void:
	_dip_t = 0.0
	_dip_says = says
	_dip_do = what


func dipped() -> bool:
	return _dip_t >= 0.0


func _draw_dip(sz: Vector2) -> void:
	if _dip_t < 0.0:
		return
	var k := smoothstep(0.0, 0.45, _dip_t) * (1.0 - smoothstep(1.7, 2.2, _dip_t))
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.04, 0.06, k))
	_t(UI.title(), Vector2(0, sz.y * 0.5 + 10.0), _dip_says, 40, Color(CREAM, k), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 0)


func _tick_dip(delta: float) -> void:
	_dip_t += minf(delta, 0.05)
	if _dip_t > 0.5 and _dip_do.is_valid():
		var go := _dip_do
		_dip_do = Callable()
		go.call()
	if _dip_t > 2.2:
		_dip_t = -1.0


# ---------------------------------------------------------------- the law (police.gd)

var _stars_seen := 0
var _stars_at := -9.0            # when there was one more of them
var _sheet := {}                 # what's on the charge sheet: {"charges", "fine", "seed", "jail", "t"}
var _icing: Array = []           # doughnuts in the face: [when, seed, how much of one]

const SHEET_NOTES := ["You have the right to remain silent. You never say a word anyway.", "One phone call. You called the office. Dot laughed.",
	"The cell door sticks. Not enough, though.", "They kept your belt. You don't wear a belt.", "The officer who drew this wanted to be an artist.",
	"Breakfast is at seven. It's doughnuts.", "Your lawyer is Mrs. Higgins' nephew. Good luck.", "Please leave the cell as you found it."]


## Five stars, as many of them lit as the police mean it. They blink while nobody knows where you are.
func _draw_wanted(sz: Vector2, me, now: float, free: bool) -> void:
	if me == null or world.police == null:
		return
	var w: Array = world.police.wanted.get(me.peer_id, [])
	var n: int = w[0] if not w.is_empty() else 0
	if n > _stars_seen:
		_stars_at = now
	_stars_seen = n
	if n == 0:
		return
	var lost: bool = w[1]
	var px := sz.x - 286.0
	var y := 20.0 if free else 166.0
	_tilt(Vector2(px, y), 1.0)
	_card(Rect2(0, 0, 268, 60), UI.SLATE)
	# a blue lamp and a red one
	var beat := fmod(now * 2.4, 1.0)
	for i in 2:
		var c := Vector2(24.0 + i * 220.0, 30.0)
		var col := Color("#3E8BFF") if i == 0 else Color("#FF4343")
		var on := (beat < 0.5) == (i == 0) and not lost
		if on:
			draw_circle(c, 17.0, Color(col, 0.28))
		draw_circle(c, 11.0, INK)
		draw_circle(c, 8.5, col if on else col.darkened(0.6))
	for i in 5:
		var pop := 1.0 + 0.7 * maxf(0.0, 1.0 - (now - _stars_at) * 3.0) if i == n - 1 else 1.0
		var lit := i < n and not (lost and fmod(now * 2.0, 1.0) < 0.45)
		_star(Vector2(60.0 + i * 37.0, 31.0), 14.0 * pop, UI.YELLOW if lit else Color("#465062"))
	_untilt()
	if lost:
		_t(UI.bold(), Vector2(px, y + 82), "They've lost you. Stay lost.", 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 268, 6)


## You've been had: that's what for. (`jail`: and you'll wake up in a cell.)
func show_sheet(charges: Array, fine: int, seed: int, jail: bool) -> void:
	_sheet = {"charges": charges, "fine": fine, "seed": seed, "jail": jail, "t": Net.now()}


func splat(seed: int, much := 1.0) -> void:
	_icing.append([Net.now(), seed, much])


func _draw_icing(sz: Vector2, now: float) -> void:
	for k in range(_icing.size() - 1, -1, -1):
		var age: float = now - _icing[k][0]
		if age > 3.6:
			_icing.remove_at(k)
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = _icing[k][1]
		var big: float = sz.y * 0.15 * float(_icing[k][2])
		var c := sz * Vector2(rng.randf_range(0.36, 0.64), rng.randf_range(0.32, 0.5))
		# it sits there, runs a bit, and then the whole lot slides off
		c.y += pow(maxf(0.0, age - 2.3), 2.0) * sz.y * 0.85
		var blobs: Array = []
		for i in 15:
			var far := sqrt(rng.randf())
			blobs.append([c + Vector2.from_angle(rng.randf() * TAU) * far * big * Vector2(2.4, 1.5), lerpf(0.8, 0.2, far) * big * rng.randf_range(0.8, 1.15), rng.randf_range(12.0, 85.0)])
		for coat in 3:
			for b: Array in blobs:
				var r: float = b[1] * minf(1.0, age * 14.0)
				var at: Vector2 = b[0]
				var run := minf(age * float(b[2]), sz.y * 0.22)
				if coat == 2:
					draw_arc(at, r * 0.66, -2.75, -1.75, 9, Color(1, 1, 1, 0.6), r * 0.13, true)
					continue
				var col := Color("#C9577F") if coat == 0 else Color("#F792B8")
				var o := Vector2(0, 5) if coat == 0 else Vector2.ZERO
				var w := 3.0 if coat == 0 else 0.0
				draw_circle(at + o, r + w, col, true, -1.0, true)
				draw_line(at + o, at + o + Vector2(0, r * 0.6 + run), col, (r * 0.24 + w) * 2.0)
				draw_circle(at + o + Vector2(0, r * 0.6 + run), r * 0.24 + w, col, true, -1.0, true)
		for i in 26:
			var b: Array = blobs[i % blobs.size()]
			var at: Vector2 = b[0] + Vector2.from_angle(rng.randf() * TAU) * float(b[1]) * rng.randf_range(0.1, 0.8)
			var d := Vector2.from_angle(rng.randf() * TAU) * 7.0
			draw_line(at - d, at + d, [Color("#FFFFFF"), UI.YELLOW, UI.BLUE, UI.GREEN][i % 4], 6.0, true)
		# and what's left of the doughnut goes first
		var fell := pow(maxf(0.0, age - 0.45), 2.0) * sz.y * 1.1
		if fell < sz.y:
			var r := big * 0.62
			var at := c + Vector2(sin(age * 3.0) * 6.0, fell)
			draw_arc(at + Vector2(0, 6), r * 0.7, 0.0, TAU, 40, Color("#8A5A33"), r * 0.68, true)
			draw_arc(at, r * 0.7, 0.0, TAU, 40, Color("#D9A25F"), r * 0.62, true)
			draw_arc(at, r * 0.7, 0.0, TAU, 40, Color("#E86F9C"), r * 0.44, true)
			for i in 11:
				var q := at + Vector2.from_angle(i * 0.571 + age * 0.4) * r * (0.6 + 0.2 * (i % 2))
				var d := Vector2.from_angle(i * 2.3) * 5.0
				draw_line(q - d, q + d, [Color("#FFFFFF"), UI.YELLOW, UI.BLUE, UI.GREEN][i % 4], 5.0, true)


func _draw_sheet(sz: Vector2, me, now: float) -> void:
	if _sheet.is_empty():
		return
	var t: float = now - _sheet["t"]
	var jail: bool = _sheet["jail"]
	var last := 8.5 if jail else 6.0
	if t > last:
		_sheet = {}
		return
	var title := UI.title()
	var bold := UI.bold()
	var body := UI.body()
	var charges: Array = _sheet["charges"]
	var a := clampf((last - t) / 0.35, 0.0, 1.0)
	var in_ := 1.0 - pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 3.0)
	if not jail:
		# a ticket, handed over from the right
		var h := 118.0 + mini(charges.size(), 3) * 22.0
		_tilt(Vector2(sz.x - 372.0 * in_ * a, sz.y * 0.42), -2.0)
		_card(Rect2(0, 0, 340, h), CREAM)
		draw_style_box(UI.card(UI.BLUE, 18, 4, 0), Rect2(0, 0, 340, 46))
		_t(title, Vector2(16, 34), "TICKET", 28, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
		_t(title, Vector2(16, 34), "-$%d" % int(_sheet["fine"]), 26, UI.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 308, 7)
		_charges(Vector2(16, 72), charges, 3, 308.0, 16)
		_t(body, Vector2(16, h - 14.0), "It comes out of your pay. Drive safely!", 14, Color(INK, 0.65))
		_untilt()
		return
	# the lights go out, and come on again in the cell
	var dark := clampf(t / 1.6, 0.0, 1.0) * clampf((3.6 - t) / 0.9, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.03, 0.06, 0.25 * a + 0.74 * dark))
	var w := 660.0
	var hh := 392.0
	var k := minf(1.0, minf(sz.x / 720.0, sz.y / 470.0))
	_tilt(Vector2(sz.x * 0.5 - w * 0.5 * k, sz.y * 0.5 - hh * 0.5 * k - (1.0 - in_) * sz.y * 0.8 - (1.0 - a) * sz.y * 0.8), -1.6, k)
	_card(Rect2(0, 0, w, hh), CREAM, 20, 5, 9)
	# the photo: against the wall with the feet and inches on it
	var ph := Rect2(24, 24, 224, 300)
	draw_rect(ph.grow(4.0), INK)
	draw_rect(ph, Color("#C9D6DF"))
	for i in 9:
		var y := ph.position.y + 18.0 + i * 33.0
		draw_line(Vector2(ph.position.x, y), Vector2(ph.end.x, y), Color(INK, 0.35 if i % 2 == 0 else 0.15), 2.0)
		if i % 2 == 0 and i < 8:
			_t(bold, Vector2(ph.position.x + 5, y - 3), "%d'%d" % [6 - i / 4, 6 if i % 4 == 0 else 0], 12, Color(INK, 0.6))
	_mugshot(ph, me, int(_sheet["seed"]))
	_t(body, Vector2(24, 350), ["Side profile not available.", "Third best photo of three.", "Said \"cheese\". Got doughnuts."][int(_sheet["seed"]) % 3], 14, Color(INK, 0.65), HORIZONTAL_ALIGNMENT_CENTER, 224)
	_t(title, Vector2(272, 78), "BUSTED!", 60, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	_t(bold, Vector2(274, 108), "THE CHARGES", 15, Color(INK, 0.55))
	_charges(Vector2(274, 134), charges, 6, 360.0, 17)
	draw_line(Vector2(274, 292), Vector2(636, 292), INK, 3.0)
	_t(title, Vector2(274, 324), "FINE", 26, INK)
	_t(title, Vector2(274, 326), "-$%d" % int(_sheet["fine"]), 32, UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, 362)
	_multi(body, Vector2(272, 352), SHEET_NOTES[(int(_sheet["seed"]) >> 4) % SHEET_NOTES.size()], 15, Color(INK, 0.7), 366.0, HORIZONTAL_ALIGNMENT_LEFT)
	_untilt()
	# the stamp comes down on it
	if t > 0.9:
		var s := 1.0 + 1.4 * maxf(0.0, 1.0 - (t - 0.9) * 7.0)
		var c := Vector2(sz.x * 0.5 + 232.0 * k, sz.y * 0.5 - 138.0 * k - (1.0 - a) * sz.y * 0.8)
		draw_set_transform(c, deg_to_rad(12.0), Vector2.ONE * s * k)
		var red := Color(UI.RED, 0.85)
		draw_rect(Rect2(-84, -27, 168, 54), red, false, 5.0)
		_t(title, Vector2(-84, 14), "BOOKED", 36, red, HORIZONTAL_ALIGNMENT_CENTER, 168)
		_untilt()
	if t < 0.5 and t > 0.3:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, (0.5 - t) * 4.0))      # (say cheese)


func _charges(at: Vector2, charges: Array, most: int, wide: float, size: int) -> void:
	var body := UI.body()
	for i in mini(charges.size(), most):
		var s := String(charges[i][0])
		if i == most - 1 and charges.size() > most:
			s = "...and %d more things" % (charges.size() - most + 1)
		elif int(charges[i][1]) > 1:
			s += "  x%d" % int(charges[i][1])
		var fs := size
		while fs > 11 and body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide - 16.0:
			fs -= 1
		draw_circle(at + Vector2(4, i * 25.0 * size / 17.0 - 6.0), 3.0, UI.RED)
		_t(body, at + Vector2(16, i * 25.0 * size / 17.0), s, fs, INK)


## One of the crew, from the front, looking as if they had nothing to do with it.
func _mugshot(r: Rect2, me, seed: int) -> void:
	var col: Color = me.color if me != null else UI.TEAL
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.46)
	var skin := Color("#F0BE94")
	# shoulders, in overalls
	var y1 := r.end.y
	_blob(PackedVector2Array([Vector2(c.x - 86, y1), Vector2(c.x - 78, y1 - 78), Vector2(c.x - 34, y1 - 104), Vector2(c.x + 34, y1 - 104), Vector2(c.x + 78, y1 - 78), Vector2(c.x + 86, y1)]), Color("#F4EFE3"))
	_blob(PackedVector2Array([Vector2(c.x - 48, y1), Vector2(c.x - 46, y1 - 62), Vector2(c.x + 46, y1 - 62), Vector2(c.x + 48, y1)]), col)
	for sx in [-1.0, 1.0]:
		draw_line(Vector2(c.x + sx * 38, y1 - 60), Vector2(c.x + sx * 44, y1 - 100), INK, 17.0)
		draw_line(Vector2(c.x + sx * 38, y1 - 58), Vector2(c.x + sx * 44, y1 - 99), col, 11.0)
	draw_line(Vector2(c.x, y1 - 118), Vector2(c.x, y1 - 96), INK, 34.0)
	draw_line(Vector2(c.x, y1 - 120), Vector2(c.x, y1 - 98), skin.darkened(0.12), 28.0)
	# the head
	for sx in [-1.0, 1.0]:
		draw_circle(c + Vector2(sx * 52, 4), 14.0, INK)
		draw_circle(c + Vector2(sx * 52, 4), 11.0, skin)
	draw_circle(c, 56.0, INK)
	draw_circle(c, 52.5, skin)
	# a black eye, or a plaster
	if seed % 3 == 0:
		draw_circle(c + Vector2(20, -2), 19.0, Color("#6F8596", 0.55))
	for sx in [-1.0, 1.0]:
		draw_circle(c + Vector2(sx * 20, -2), 13.0, INK)
		draw_circle(c + Vector2(sx * 20, -2), 10.5, Color.WHITE)
		draw_circle(c + Vector2(sx * 20 + 3.5, 0), 4.8, INK)
	draw_line(c + Vector2(-34, -20), c + Vector2(-8, -24), INK, 6.0)
	draw_line(c + Vector2(34, -26), c + Vector2(8, -22), INK, 6.0)
	draw_circle(c + Vector2(0, 14), 9.5, INK)
	draw_circle(c + Vector2(0, 13), 7.5, skin.lerp(Color("#E8806A"), 0.35))
	match (seed >> 2) % 3:
		0:
			draw_line(c + Vector2(-15, 33), c + Vector2(15, 33), INK, 5.0)
		1:
			draw_arc(c + Vector2(0, 44), 15.0, PI + 0.5, TAU - 0.5, 12, INK, 5.0)
		2:
			draw_arc(c + Vector2(2, 24), 15.0, 0.4, PI - 0.4, 12, INK, 5.0)
	if seed % 3 == 1:
		draw_line(c + Vector2(-42, 16), c + Vector2(-26, 28), Color("#FFE0B8"), 11.0)
	# the cap
	_blob(_dome(c + Vector2(0, -24), 55.0, 46.0), col)
	_blob(PackedVector2Array([c + Vector2(-60, -24), c + Vector2(60, -24), c + Vector2(52, -13), c + Vector2(-52, -13)]), col.darkened(0.25))
	# the board with the number on it
	var b := Rect2(c.x - 74, y1 - 52, 148, 44)
	draw_rect(b.grow(3.5), INK)
	draw_rect(b, Color("#23282F"))
	_t(UI.bold(), Vector2(b.position.x, b.position.y + 17), "FRAGILE MOVERS", 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
	_t(UI.title(), Vector2(b.position.x, b.position.y + 39), "No. %06d" % (absi(seed) % 1000000), 20, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)


## Top right: the client's face, name, and how close they are to calling a lawyer.
func _draw_client(sz: Vector2, now: float) -> void:
	var title := UI.title()
	var bold := UI.bold()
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
	# on the phone: little sound waves come off the portrait (the words are in the corner card)
	if world.client_line != "" and world.time - world.client_line_time < 2.6:
		# (off the left of the portrait, clear of the name)
		var pc := Vector2(px + 56 - 40, 20 + 64 - 26)
		for k in 3:
			var ph := fmod(now * 2.2 + k * 0.33, 1.0)
			draw_arc(pc, 8.0 + ph * 16.0, PI - 0.9, PI + 0.9, 10, Color(UI.YELLOW, 1.0 - ph), 3.0)


## The thing under the crosshair: its name, how broken it is, and (early on) which keys do what.
## Something that isn't cargo, but nothing's nailed down in this town (picks.gd).
func _loose_tag(c: Vector2, b: RigidBody3D) -> void:
	var bold := UI.bold()
	var kind: String = b.get_meta("kind", "")
	draw_arc(c, 9.0, 0, TAU, 24, Color(INK, 0.6), 4.0)
	draw_arc(c, 9.0, 0, TAU, 24, Color(CREAM, 0.8), 1.8)
	_t(bold, Vector2(c.x - 160, c.y + 44.0), Picks.title(kind), 15, Color(CREAM, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 320, 5)
	if _show_keys():
		_key_row(Vector2(c.x, c.y + 66.0), [["LMB", "pick it up"]])


func _item_tag(c: Vector2, it, holding: bool) -> void:
	var bold := UI.bold()
	var label: String = it.item_name
	var y := c.y + 44.0
	var lw := bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_t(bold, Vector2(c.x - lw * 0.5, y), label, 17, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	if it.heavy:
		_t(UI.title(), Vector2(c.x + lw * 0.5 + 8, y), "HEAVY", 13, Color("#FF8A80"), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	if it.junk:
		_t(UI.body(), Vector2(c.x - 160, y + 20), "not ours" if not it.picked or it.is_broken() else "not ours. Worth $%d to somebody" % Picks.price(it.kind, it.mass), 14, Color(CREAM, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 320, 4)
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


## `min_x`: where the row may start at the earliest (it moves over for the message card).
func _key_row(center: Vector2, keys: Array, min_x: float = 0.0) -> void:
	var bold := UI.bold()
	var total := 0.0
	for k in keys:
		total += bold.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12 + 5 + bold.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16
	var x := maxf(center.x - total * 0.5, min_x)
	for k in keys:
		x += _key(Vector2(x, center.y), k[0], 13) + 5
		_t(bold, Vector2(x, center.y + 1), k[1], 14, Color(CREAM, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
		x += bold.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16


## A rod in your hands (fishing.gd): how far back it is, that it's biting, how near the line is to snapping.
func _draw_rod(c: Vector2, sea) -> void:
	var at := Vector2(c.x, c.y + 52)
	var bar := Rect2(c.x - 95, c.y + 66, 190, 22)
	match sea.st if sea.mine >= 0 else "":
		"":
			_key_row(at, [["RMB", "hold, and let go to cast"]])
		"swing":
			_key_row(at, [["RMB", "let go!"]])
			_bar(bar, sea.power(), UI.YELLOW, 4)
		"wait":
			_key_row(at, [["RMB", "wind it in"]])
		"bite":
			var k := 1.0 + 0.12 * sin(Net.now() * 22.0)
			_t(UI.title(), Vector2(c.x - 200, c.y + 40), "NOW!", int(46 * k), UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 400, 10)
			_key_row(Vector2(c.x, c.y + 68), [["RMB", "strike"]])
		"reel":
			_key_row(at, [["RMB", "LET GO, it's pulling!" if sea.running else "hold to wind it in"]])
			_bar(bar, sea.strain, UI.RED if sea.strain > 0.7 else UI.YELLOW if sea.strain > 0.4 or sea.running else Color("#2AA79B"), 5)
			_t(UI.bold(), Vector2(c.x - 100, c.y + 108), "%.0f m" % sea.far, 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 200, 5)


const ARMS := preload("res://assets/ui/guns.webp")      # (tools/gun_icons.gd: nine of them, side by side)
var _belt_t := -99.0                                    # when the belt last changed
var _belt_was := ""

## What's in your hands out of the army's cellar (guns.gd), and the rest of the belt beside it; the prompt at the
## stall and at the cannon; what the keys do in the barrel.
func _draw_arms(sz: Vector2, c: Vector2, me, guns) -> void:
	var at := Vector2(c.x, c.y + 52)
	if guns.inside >= 0:
		_key_row(at, [["LMB", "FIRE!"], ["E", "climb out"]])
		return
	if guns.near >= 0 and me.hover_item() == null:
		var g: Dictionary = guns.GUNS[guns.pegs[guns.near]["kind"]]
		_t(UI.title(), Vector2(c.x - 260, c.y + 92), g["name"], 26, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 520, 7)
		_t(UI.bold(), Vector2(c.x - 260, c.y + 114), g["note"], 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 520, 5)
		_key_row(at, [["E", "take it, it's free" if guns.mine != guns.pegs[guns.near]["kind"] else "you've got one"]])
	elif guns.near_cannon >= 0 and me.hover_item() == null:
		_key_row(at, [["E", "climb into the cannon"]])
	if guns.mine != _belt_was:
		_belt_was = guns.mine
		_belt_t = Net.now()
	if guns.mine == "" or me.seat >= 0 and me.vehicle != null and me.vehicle.kind == "ride":
		return
	# the belt: small ones in a row at the bottom right, the one in your hands bigger and first
	var bold := UI.bold()
	var low := sz.y - (26.0 if me.seat < 0 else 190.0)
	var spec: Dictionary = guns.GUNS[guns.mine]
	var big := Rect2(sz.x - 236, low - 108, 212, 106)
	draw_style_box(UI.flat(Color(INK, 0.55), 16), big)
	draw_texture_rect_region(ARMS, Rect2(big.position + Vector2(14, 2), Vector2(184, 92)), Rect2(224 * guns.ORDER.find(guns.mine), 0, 224, 112))
	_t(UI.title(), big.position + Vector2(8, 98), spec["name"], 18, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 196, 6)
	var wait: float = guns.wait_left()
	if wait > 0.0:
		_bar(Rect2(big.position.x + 20, big.end.y + 4, 172, 7), 1.0 - wait, UI.YELLOW, 3)
	if Net.now() - _belt_t < 4.0 and guns.belt.size() > 1:
		var x := big.position.x - 8.0
		for i in range(guns.belt.size() - 1, -1, -1):
			var k: String = guns.belt[i]
			var r := Rect2(x - 78, low - 42, 74, 40)
			x -= 80.0
			draw_style_box(UI.flat(Color(UI.YELLOW if k == guns.mine else INK, 0.9 if k == guns.mine else 0.5), 9), r)
			draw_texture_rect_region(ARMS, Rect2(r.position + Vector2(4, 4), Vector2(66, 33)), Rect2(224 * guns.ORDER.find(k), 0, 224, 112))
			if i < 9:
				_t(bold, r.position + Vector2(5, 13), str(i + 1), 12, CREAM if k != guns.mine else INK, HORIZONTAL_ALIGNMENT_LEFT, -1, 3 if k != guns.mine else 0)
	if guns.ropes.has(me.peer_id):
		_key_row(at, [["RMB", "let go"]])
	elif _show_keys() or Net.now() - _belt_t < 6.0:
		var keys: Array = [["LMB", "fire" if guns.mine != "hiccup" else "ask it nicely"], ["R", "put it away"]]
		if guns.belt.size() > 1:
			keys.append(["1-%d" % mini(guns.belt.size(), 9), "another one"])
		if me.seat < 0:
			_key_row(Vector2(c.x, sz.y - 30), keys, _cards_right + 18.0)


## Key hints only for new movers: the first job, or the first few minutes of a session.
func _show_keys() -> bool:
	return world.job_id == 0 or Net.now() - _session_start < 240.0


# ---------------------------------------------------------------- speech

const BUBBLE := Color("#FFFDF8")
var _wraps: Dictionary = {}


## People talking (see voice.gd): a comic bubble over each speaker's head, the cards in the
## bottom-left corner (Dot on the radio, the client on the phone), small notes at the top.
func _draw_speech(sz: Vector2) -> void:
	var v = world.voice
	if v == null:
		return
	_draw_bubbles(sz, v)
	_draw_cards(sz, v)
	_draw_notes(sz, v)


## Word-wraps a line once (cached), so typing it out letter by letter never reflows it.
func _wrap(font: Font, text: String, fsize: int, maxw: float) -> PackedStringArray:
	var key := "%s|%d|%d" % [text, fsize, int(maxw)]
	if _wraps.has(key):
		return _wraps[key]
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var tryl: String = word if line == "" else line + " " + word
		if line != "" and font.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > maxw:
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	if _wraps.size() > 300:
		_wraps.clear()
	_wraps[key] = out
	return out


func _lines_width(font: Font, lines: PackedStringArray, fsize: int) -> float:
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
	return w


## Draws wrapped lines, only the first `chars` letters (typed out as they appear).
func _typed(font: Font, pos: Vector2, lines: PackedStringArray, fsize: int, lh: float, color: Color, chars: int) -> void:
	var left := chars
	for i in lines.size():
		if left <= 0:
			return
		var l: String = lines[i]
		draw_string(font, pos + Vector2(0, i * lh), l.substr(0, left), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, color)
		left -= l.length() + 1


static func _ease_back(a: float) -> float:
	var b := a - 1.0
	return 1.0 + 2.70158 * b * b * b + 1.70158 * b * b


func _draw_bubbles(sz: Vector2, v) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or v.bubbles.is_empty():
		return
	var now := Net.now()
	var font := UI.bold()
	# unproject_position's units -> the HUD's (the screen centre is half the screen)
	var eye: Transform3D = Art.shown(cam)
	var c0: Vector2 = Art.on_screen(cam, eye * Vector3(0, 0, -10.0))
	var k := Vector2(sz.x * 0.5 / maxf(c0.x, 1.0), sz.y * 0.5 / maxf(c0.y, 1.0))
	var list: Array = []
	for e in v.bubbles:
		var node = e["node"]
		if not is_instance_valid(node):
			continue
		var head: Vector3 = Art.shown(node).origin + Vector3(0, float(e["h"]), 0)
		var d := eye.origin.distance_to(head)
		if d > v.RANGE or cam.is_position_behind(head):
			continue
		var tip: Vector2 = Art.on_screen(cam, head) * k
		# chatter from someone well off to the side isn't worth a bubble at the edge
		if not e["big"] and (tip.x < -sz.x * 0.1 or tip.x > sz.x * 1.1 or tip.y > sz.y * 1.1):
			continue
		list.append({"d": d, "e": e, "tip": tip})
	# the nearest speaker gets the best spot; the others move up out of the way
	list.sort_custom(func(a, b): return a["d"] < b["d"])
	var taken: Array = []
	for b in list:
		var e: Dictionary = b["e"]
		var s := clampf(1.0 - (float(b["d"]) - 4.0) / 45.0, 0.8, 1.0) * (1.4 if world.opening != null else 1.0)
		var fsize := int(round(20.0 * s))
		var lh := fsize * 1.22
		var lines := _wrap(font, e["text"], fsize, 300.0 * s)
		var pad := Vector2(15.0, 10.0) * s
		var tag := 0.0 if e["who"] == "" else 13.0 * s
		var bsize := Vector2(_lines_width(font, lines, fsize) + pad.x * 2.0, lines.size() * lh + pad.y * 2.0 + 2.0)
		var tip: Vector2 = b["tip"]
		var r := Rect2(tip.x - bsize.x * 0.5, tip.y - 15.0 * s - bsize.y, bsize.x, bsize.y)
		r.position.x = clampf(r.position.x, 14.0, sz.x - 14.0 - r.size.x)
		r.position.y = clampf(r.position.y, 14.0 + tag, sz.y - 120.0 - r.size.y)
		for guard in 6:
			var hit := false
			for o in taken:
				if (o as Rect2).grow(6.0).intersects(r):
					r.position.y = (o as Rect2).position.y - 8.0 - r.size.y - tag
					hit = true
			if not hit:
				break
		taken.append(Rect2(r.position - Vector2(0, tag), r.size + Vector2(0, tag)))
		b["r"] = r
		b["s"] = s
		b["fsize"] = fsize
		b["lh"] = lh
		b["lines"] = lines
	# far ones first, so the nearest bubble is drawn on top
	for n in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[n]
		if not b.has("r"):
			continue
		var e: Dictionary = b["e"]
		var r: Rect2 = b["r"]
		var s: float = b["s"]
		var age := now - float(e["t0"])
		var alpha := clampf((float(e["until"]) - now) / 0.25, 0.0, 1.0) * clampf((v.RANGE - float(b["d"])) / 4.0, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		var tip: Vector2 = b["tip"]
		# the tail: from the bottom edge, leaning towards the speaker
		var bx := clampf(tip.x, r.position.x + 20.0 * s, r.end.x - 20.0 * s)
		var tx := bx + clampf(tip.x - bx, -12.0 * s, 12.0 * s)
		var ty := minf(r.end.y + 15.0 * s, maxf(r.end.y + 6.0, tip.y))
		var pop := 0.62 + 0.38 * _ease_back(clampf(age / 0.17, 0.0, 1.0))
		var anchor := Vector2(tx, ty)
		draw_set_transform(anchor * (1.0 - pop), 0.0, Vector2(pop, pop))
		var bw := 2.6 * s
		var rad := int(14.0 * s)
		# shadow, ink outline, paper
		draw_style_box(UI.flat(Color(0, 0, 0, 0.22 * alpha), rad + 2), Rect2(r.position + Vector2(0, 4.0 * s), r.size).grow(bw))
		draw_style_box(UI.flat(Color(INK, alpha), rad + 2), r.grow(bw))
		var tail := PackedVector2Array([Vector2(bx - 10.0 * s, r.end.y - 1.0), Vector2(bx + 10.0 * s, r.end.y - 1.0), Vector2(tx, ty)])
		var tail_out := PackedVector2Array([Vector2(bx - 10.0 * s - bw * 1.4, r.end.y - 1.0), Vector2(bx + 10.0 * s + bw * 1.4, r.end.y - 1.0), Vector2(tx, ty + bw * 1.8)])
		draw_colored_polygon(tail_out, Color(INK, alpha))
		draw_style_box(UI.flat(Color(BUBBLE, alpha), rad), r)
		draw_colored_polygon(PackedVector2Array([tail[0] + Vector2(0, -3), tail[1] + Vector2(0, -3), tail[2]]), Color(BUBBLE, alpha))
		var chars := int(age * 75.0) + 1
		_typed(font, r.position + Vector2(15.0 * s, 10.0 * s + b["fsize"] * 0.98), b["lines"], b["fsize"], b["lh"], Color(INK, alpha), chars)
		# who's talking, on a little tab over the top-left corner
		if e["who"] != "":
			var tsize := int(round(13.0 * s))
			var label := String(e["who"]).to_upper()
			var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x + 16.0 * s
			var tr := Rect2(r.position.x + 10.0 * s, r.position.y - 13.0 * s, tw, 21.0 * s)
			draw_style_box(UI.flat(Color(INK, alpha), int(10.0 * s)), tr.grow(2.0 * s))
			draw_style_box(UI.flat(Color(e["color"], alpha), int(9.0 * s)), tr)
			draw_string(font, tr.position + Vector2(8.0 * s, 15.5 * s), label, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize, Color(INK, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Dot on the radio and the client on the phone: small cards in the bottom-left corner.
var _cards_right := 0.0   # how far the message cards reach from the left

func _draw_cards(sz: Vector2, v) -> void:
	_cards_right = 0.0
	if v.cards.is_empty():
		return
	var now := Net.now()
	var y := sz.y - 24.0
	for ch in ["radio", "phone", "loud"]:
		if not v.cards.has(ch):
			continue
		var e: Dictionary = v.cards[ch]
		var h := _draw_card(Vector2(618.0 if tuner != null and tuner.get("is_map") != true else 24.0, y), e, now, sz)
		y -= h + 12.0


func _draw_card(bottom_left: Vector2, e: Dictionary, now: float, sz: Vector2) -> float:
	var body := UI.body()
	var bold := UI.bold()
	var age := now - float(e["t0"])
	var a := clampf(age / 0.22, 0.0, 1.0)
	var alpha := a * clampf((float(e["until"]) - now) / 0.3, 0.0, 1.0)
	if alpha <= 0.0:
		return 0.0
	var slide := (1.0 - a) * (1.0 - a) * -40.0
	var maxw := minf(sz.x * 0.33, 460.0)
	var fsize := 18
	var lh := 23.0
	var lines := _wrap(body, e["text"], fsize, maxw)
	var who: String = e["who"]
	var sub: String = {"radio": "", "phone": "  ·  ON THE PHONE", "near": "  ·  BEHIND YOU", "loud": "  ·  LOUDSPEAKER"}.get(e["kind"], "")
	var w := maxf(_lines_width(body, lines, fsize), bold.get_string_size(who + sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 92.0
	var h := 44.0 + lines.size() * lh
	var r := Rect2(bottom_left.x + slide, bottom_left.y - h, w, h)
	_cards_right = maxf(_cards_right, r.end.x)
	var col: Color = e["color"]
	draw_style_box(UI.flat(Color(0, 0, 0, 0.25 * alpha), 16), Rect2(r.position + Vector2(0, 4), r.size))
	draw_style_box(UI.flat(Color(UI.SLATE, 0.93 * alpha), 14, 2, Color(1, 1, 1, 0.08 * alpha)), r)
	draw_style_box(UI.flat(Color(col, alpha), 2), Rect2(r.position + Vector2(0, 12), Vector2(4, r.size.y - 24)))
	# who: Dot's radio, or the client's face
	var ic := r.position + Vector2(40, 34)
	if e["kind"] == "radio":
		draw_circle(ic, 22, Color(INK, alpha))
		draw_circle(ic, 19, Color(col, alpha))
		var body_r := Rect2(ic + Vector2(-7, -8), Vector2(14, 20))
		draw_style_box(UI.flat(Color(INK, alpha), 4), body_r)
		draw_line(ic + Vector2(4, -8), ic + Vector2(4, -16), Color(INK, alpha), 3.0)
		for g in 3:
			draw_line(ic + Vector2(-4, -3 + g * 4), ic + Vector2(4, -3 + g * 4), Color(col, alpha), 1.5)
		# little waves while she's talking
		if age < float(e["until"]) - float(e["t0"]) - 0.5:
			for q in 2:
				var ph := fmod(now * 2.0 + q * 0.5, 1.0)
				draw_arc(ic + Vector2(4, -16), 5.0 + ph * 8.0, -PI * 0.85, -PI * 0.15, 8, Color(CREAM, alpha * (1.0 - ph)), 2.0)
	elif e["kind"] == "loud":
		# a loudspeaker, and what comes out of it
		draw_circle(ic, 22, Color(INK, alpha))
		draw_circle(ic, 19, Color(col, alpha))
		draw_colored_polygon(PackedVector2Array([ic + Vector2(-11, -4), ic + Vector2(-4, -4), ic + Vector2(6, -11), ic + Vector2(6, 11), ic + Vector2(-4, 4), ic + Vector2(-11, 4)]), Color(INK, alpha))
		if age < float(e["until"]) - float(e["t0"]) - 0.5:
			for q in 2:
				var ph := fmod(now * 2.4 + q * 0.5, 1.0)
				draw_arc(ic + Vector2(5, 0), 5.0 + ph * 10.0, -0.75, 0.75, 8, Color(INK, alpha * (1.0 - ph)), 2.5)
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_portrait(ic, 19, _shown_rage)
	_t(bold, r.position + Vector2(78, 25), who, 13, Color(col, alpha))
	if sub != "":
		var ww := bold.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_t(bold, r.position + Vector2(78 + ww, 25), sub, 13, Color(CREAM, 0.55 * alpha))
	_typed(body, r.position + Vector2(78, 49), lines, fsize, lh, Color(CREAM, alpha), int(age * 70.0) + 1)
	return h


## Crew news ("Sam joined the crew"): a small note at the top, in the middle.
func _draw_notes(sz: Vector2, v) -> void:
	if v.notes.is_empty():
		return
	var now := Net.now()
	var font := UI.bold()
	var y := 22.0
	for e in v.notes:
		var a := clampf((now - float(e["t0"])) / 0.2, 0.0, 1.0) * clampf((float(e["until"]) - now) / 0.3, 0.0, 1.0)
		var tw := font.get_string_size(e["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var r := Rect2(sz.x * 0.5 - tw * 0.5 - 16.0, y - 6.0 * (1.0 - a), tw + 32.0, 34.0)
		draw_style_box(UI.flat(Color(UI.SLATE, 0.88 * a), 17), r)
		_t(font, r.position + Vector2(16, 23), e["text"], 16, Color(CREAM, a))
		y += 42.0


## What to do next, with a distance and an arrow that points the way.
func _objective(me) -> Array:
	var truck = world.truck
	if truck == null or not world.anchors.has("dropoff"):
		return []
	var races = world.anchors.get("races")
	if races != null and races.on >= 0:
		var gates: Array = races.way(races.on)["gates"]
		var last: bool = races.gate >= gates.size() - 1
		return ["The finish!" if last else "Gate %d of %d" % [races.gate + 1, gates.size()], (gates[races.gate][0] as Vector3) + Vector3(0, 2.0, 0), UI.GREEN if last else UI.YELLOW]
	if world.free_roam and mark != Vector3.INF:
		return [mark_name, mark, UI.BLUE]
	if world.free_roam and world.anchors.get("favours") != null:
		var on: Array = world.anchors["favours"].aim()
		if not on.is_empty():
			return [on[0], on[1], UI.YELLOW]
	if world.free_roam:
		# no job: the sticker just says so, and points back at the company truck
		if me != null and me.seat >= 0:
			return []
		return ["Free roam  ·  E: get in anything with wheels", truck.global_position + Vector3(0, 1.5, 0), UI.TEAL]
	var stop: int = world.next_stop()
	var drop: Vector3 = world.stops[stop]["at"]
	var to: String = world.stops[stop]["name"]
	var real: Array = []
	var loaded := 0
	for it in world.items:
		if it.junk or it.is_broken():
			continue
		real.append(it)
		if truck.local_cargo_point(it.global_position):
			loaded += 1
	if world.anchors.has("arrive"):
		return _objective_by(truck, me, real, loaded, drop)
	if truck.global_position.distance_to(drop) > 35.0:
		var waiting := false
		for it in real:
			if not truck.local_cargo_point(it.global_position) and it.global_position.distance_to(truck.global_position) < 40.0:
				waiting = true
		if waiting:
			return ["Load the truck  %d/%d" % [loaded, real.size()], truck.global_transform * Vector3(0, 1.0, 3.6), UI.YELLOW]
		if me != null and me.seat == 0:
			return ["Drive to %s. Gently." % to, drop, UI.GREEN]
		if loaded < real.size():
			return ["Find the rest of the stuff  %d/%d" % [loaded, real.size()], world.anchors["pickup"], UI.YELLOW]
		return ["Hop in! Next stop: %s" % to, truck.door_position(0), UI.GREEN]
	if world.job_id == 0:
		return ["Up to Apt 9 · couch on the rug", drop, UI.ACCENT]
	var inside := 0
	if world.stops.size() > 1:
		var here := 0
		for it in real:
			if it.stop == stop:
				here += 1
				inside += 1 if world.is_delivered(it) else 0
		return ["Sticker %s into the drop-off zone  %d/%d" % [char(65 + stop), inside, here], drop, UI.ACCENT]
	for it in real:
		if world.is_delivered(it):
			inside += 1
	if world.drop_rect.size == Vector3.ZERO:
		return ["Up to Apt 9 · everything inside  %d/%d" % [inside, real.size()], drop, UI.ACCENT]
	return ["Into the drop-off zone  %d/%d   ·  G hand over" % [inside, real.size()], drop, UI.ACCENT]


const GO_TO := {"ship": "Sail to %s", "train": "Take the train to %s", "plane": "Fly to %s. Land gently."}
const NOUN := {"ship": "boat", "train": "train", "plane": "plane"}


## Boat (train, plane) jobs: load it up, get it to the dock by the drop-off, and carry
## everything the last bit of the way.
func _objective_by(truck, me, real: Array, loaded: int, drop: Vector3) -> Array:
	var noun: String = NOUN.get(truck.kind, "truck")
	var stop: Dictionary = world.stops[world.next_stop()]
	var dest: String = stop["berth_name"]
	var dock: Vector3 = stop["berth"]
	var inside := 0
	var left := 0  # still sitting where it started
	for it in real:
		if world.is_delivered(it):
			inside += 1
		elif not truck.local_cargo_point(it.global_position) and it.global_position.distance_to(world.anchors["pickup"]) < 60.0:
			left += 1
	if truck.global_position.distance_to(dock) > 45.0:
		if left > 0 and truck.global_position.distance_to(world.anchors["truck_pos"]) < 60.0:
			return ["Load the %s  %d/%d" % [noun, loaded, real.size()], truck.load_point(), UI.YELLOW]
		if me != null and me.seat == 0:
			return [String(GO_TO.get(truck.kind, "Drive to %s")) % dest, dock, UI.GREEN]
		if loaded < real.size() and left > 0:
			return ["Find the rest of the stuff  %d/%d" % [loaded, real.size()], world.anchors["pickup"], UI.YELLOW]
		return ["All aboard! Next stop: %s" % dest, truck.door_position(0), UI.GREEN]
	if inside == 0 and loaded == 0 and left > 0:
		return ["You forgot the stuff. Back to %s!" % world.pickup_name, world.anchors["pickup"], UI.YELLOW]
	if world.stops.size() > 1:
		var k: int = world.next_stop()
		return ["Sticker %s goes ashore at %s  %d/%d" % [char(65 + k), stop["name"], inside, real.size()], stop["at"], stop["col"]]
	return ["Carry it all to %s  %d/%d   ·  G hand over" % [world.drop_name, inside, real.size()], drop, UI.ACCENT]


var _road := PackedVector3Array()      # the way to `_road_to`, as it was at `_road_at`
var _road_to := Vector3.INF
var _road_at := -10.0


## At the wheel of something that keeps to the roads: [a spot a little further along the way there, how far it is by
## road]. Anybody else: [straight there, -1].
func _lead(me, target: Vector3) -> Array:
	if me == null or me.seat < 0 or me.vehicle == null or not me.vehicle.kind in ["truck", "car", "bike"]:
		return [target, -1.0]
	var here: Vector3 = me.vehicle.global_position
	if here.distance_to(target) < 45.0:
		return [target, -1.0]
	if Net.now() - _road_at > 0.8 or _road_to.distance_to(target) > 1.0:
		_road_at = Net.now()
		_road_to = target
		_road = Roads.path(here, target, -me.vehicle.global_basis.z)
	if _road.size() < 2:
		return [target, -1.0]
	# (where on it they've got to since)
	var at := 0
	var best := INF
	for i in mini(_road.size(), 40):
		var d := _road[i].distance_squared_to(here)
		if d < best:
			best = d
			at = i
	var ahead := Vector3.INF
	var far := 0.0
	for i in range(at + 1, _road.size()):
		far += _road[i].distance_to(_road[i - 1])
		if ahead == Vector3.INF and far > 32.0:
			ahead = _road[i]
	far += _road[_road.size() - 1].distance_to(target)
	return [ahead if ahead != Vector3.INF else target, far]


func _draw_objective(me) -> void:
	var o := _objective(me)
	if o.is_empty() or not world.results.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var target: Vector3 = o[1]
	var dist := 0.0
	var ang := 0.0
	if cam != null:
		var way := _lead(me, target)
		dist = way[1] if way[1] >= 0.0 else cam.global_position.distance_to(target)
		var lp: Vector3 = cam.global_transform.affine_inverse() * (way[0] as Vector3)
		ang = atan2(lp.x, -lp.z)
	var bold := UI.bold()
	var title := UI.title()
	var txt: String = o[0]
	var dtxt := "%d m" % int(dist)
	var w := bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + title.get_string_size(dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 92
	_tilt(Vector2(26, 148 if world.free_roam else 186), -1.0)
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


## Truck (boat, train, plane) prompts: get in / flip it back; while driving, a speedometer
## sticker with a little note on top (the altitude, "DOCKED").
func _draw_truck(sz: Vector2, c: Vector2, me, _now: float) -> void:
	if me == null or world.truck == null or not world.results.is_empty():
		return
	var pr: String = me.near_truck_prompt()
	var truck = me.prompt_vehicle if me.prompt_vehicle != null else world.truck
	var info: Dictionary = truck.hud_info()
	var bold := UI.bold()
	var title := UI.title()
	var labels := {"enter_driver": info["enter"], "enter_passenger": "ride along", "aboard": "climb aboard", "enter_ride": info["enter"], "handle": "pull the emergency handle", "flip": "flip it back",
		"steal": "take the car", "steal_bike": "ride the bike", "evict": "drag the officer out"}
	if pr == "steal" and Planes.has(me._steal.get("kind", "")):
		labels["steal"] = "take the " + String(Planes.KINDS[me._steal["kind"]]["name"])
	elif pr == "steal" and me._steal["type"] == "boat":
		labels["steal"] = "take the " + String(world.BoatScript.KINDS[me._steal["kind"]]["called"])
	elif pr == "steal":
		labels["steal"] = "take the " + String(Cars.CALLED.get(me._steal.get("kind", ""), "car"))
	var fair = world.anchors.get("strikers")
	if fair != null and fair.near >= 0 and not labels.has(pr):
		_key_row(Vector2(c.x, c.y + 52), [["RMB", "lift the carpet" if fair.lift < 0.0 else "let go when the puck's up"]])
	var sea = world.anchors.get("fishing")
	if sea != null and (sea.near >= 0 or sea.mine >= 0) and not labels.has(pr):
		_draw_rod(c, sea)
	var resort = world.anchors.get("resort")
	if resort != null and resort.near_bell and not labels.has(pr) and me.hover_item() == null:
		_key_row(Vector2(c.x, c.y + 52), [["E", "ring the bell"]])
	var cape = world.anchors.get("headland")
	if cape != null and cape.near_lever and cape.full() and not labels.has(pr) and me.hover_item() == null:
		_key_row(Vector2(c.x, c.y + 52), [["E", "pull the lever"]])
	var dig = world.anchors.get("treasure")
	if dig != null and dig.near >= 0 and not labels.has(pr):
		_key_row(Vector2(c.x, c.y + 52), [["E", "hold to dig" if dig.how_far() <= 0.0 else "digging... %d%%" % roundi(dig.how_far() * 100.0)]])
	var ask = world.anchors.get("favours")
	if ask != null and ask.near >= 0 and not labels.has(pr) and me.hover_item() == null:
		_key_row(Vector2(c.x, c.y + 52), [["E", "what was it again?" if ask.state[ask.near] == 1 else "got a minute?"]])
	if labels.has(pr) and me.hover_item() == null:
		_key_row(Vector2(c.x, c.y + 52), [["E", labels[pr]]])
	if me.seat < 0:
		return
	# the dial: red when you're asking for trouble
	var value: float = info["value"]
	var danger: bool = info["danger"]
	var dc := Vector2(sz.x - 92, sz.y - 92)
	draw_circle(dc, 62, Color(INK, 0.55))
	draw_arc(dc, 54, PI * 0.75, PI * 2.25, 40, Color(CREAM, 0.25), 6.0)
	var f := clampf(value / float(info["max"]), 0.0, 1.0)
	draw_arc(dc, 54, PI * 0.75, PI * 0.75 + PI * 1.5 * f, 40, UI.RED if danger else UI.YELLOW, 6.0)
	_t(title, Vector2(dc.x - 60, dc.y + 10), "%d" % int(value), 34, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120, 6)
	_t(bold, Vector2(dc.x - 60, dc.y + 30), String(info["unit"]), 13, Color(CREAM, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 120)
	var tank: float = info.get("tank", -1.0)
	if tank >= 0.0:
		# the bottle: a blue band round the dial, white while it's burning
		draw_arc(dc, 68, PI * 0.75, PI * 2.25, 40, Color(INK, 0.55), 9.0)
		if tank > 0.01:
			draw_arc(dc, 68, PI * 0.75, PI * 0.75 + PI * 1.5 * tank, 40, Color("#F4FBFF") if truck.boosting else Color("#39A9FF"), 5.0)
	var extra: String = info["extra"]
	if extra != "":
		var ew := bold.get_string_size(extra, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
		var er := Rect2(dc.x - ew * 0.5, dc.y - 98, ew, 26)
		draw_style_box(UI.flat(Color(UI.RED if danger else UI.SLATE, 0.9), 13), er)
		_t(bold, Vector2(er.position.x, er.position.y + 18), extra, 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, ew)
	if info.has("flight"):
		_draw_flight(sz, dc, info["flight"], truck, me)
	var home: Array = world.garage.hint(me)
	if not home.is_empty() and tuner == null:
		_key_row(Vector2(c.x, c.y + 52), home)
	if _show_keys() or (truck.kind == "plane" and _flown < 90.0):
		var keys: Array = [["E", "get out"]]
		if me.seat == 0:
			keys = (info["keys"] as Array).duplicate()
			if String(info["horn"]) != "":
				keys.append(["H", info["horn"]])
		if truck.kind == "ride":
			if truck.place != 0 or me.seat != 0:
				keys = [["E", "get up" if truck.ride == "train" else "get off" if truck.open else "jump off"]]
		else:
			if truck.seats.size() > 1:
				keys.append(["C", "other seat"])
			keys.append(["V", "camera"])
			keys.append(["M", "map"])
		_key_row(Vector2(c.x, sz.y - 30), keys, _cards_right + 18.0)


var _flown := 0.0       # seconds at the controls of something that flies (the hints stay up for the first ones)

## What a pilot needs beside the speed: which way up it is, the throttle, the wheels; where it would touch
## down going on like this; and where the runway is.
func _draw_flight(sz: Vector2, dc: Vector2, fl: Dictionary, v, me) -> void:
	if me.seat == 0 and bool(fl["flying"]):
		_flown += get_process_delta_time()
	var c := dc + Vector2(-126, 12)
	var r := 42.0
	draw_circle(c, r + 8.0, Color(INK, 0.55))
	# the horizon: the ground's share of the circle
	var bank: float = fl["bank"]
	var off := clampf(float(fl["pitch"]) / 0.7, -0.93, 0.93) * r
	var down := Vector2(sin(bank), cos(bank))
	var along := Vector2(down.y, -down.x)
	draw_circle(c, r, Color("#6DB7E0"))
	var half := sqrt(maxf(r * r - off * off, 0.0))
	var a0 := atan2(off, half)
	var pts := PackedVector2Array()
	for i in 25:
		var a := lerpf(a0, PI - a0, i / 24.0)
		pts.append(c + (along * cos(a) + down * sin(a)) * r)
	if half > 3.0:
		draw_colored_polygon(pts, Color("#7DA35A"))
		draw_line(c + down * off - along * half, c + down * off + along * half, CREAM, 2.5, true)
	draw_arc(c, r, 0, TAU, 48, Color(CREAM, 0.9), 3.0, true)
	for s: float in [-1.0, 1.0]:
		draw_line(c + Vector2(9 * s, 0), c + Vector2(24 * s, 0), INK, 7.0)
		draw_line(c + Vector2(9 * s, 0), c + Vector2(23 * s, 0), UI.YELLOW, 4.0)
	draw_circle(c, 4.5, INK)
	draw_circle(c, 3.0, UI.YELLOW)
	# the throttle
	var t := Rect2(c.x - r - 36.0, c.y - 40.0, 14.0, 80.0)
	draw_style_box(UI.flat(Color(INK, 0.55), 8), t.grow(4.0))
	var p: float = clampf(fl["power"], -1.0, 1.0)
	var h := t.size.y * absf(p)
	if h > 1.0:
		draw_style_box(UI.flat(UI.RED if p < -0.02 else UI.GREEN, 5), Rect2(t.position.x, t.end.y - h, t.size.x, h))
	var ly := t.end.y - t.size.y * clampf(float(fl["lever"]), 0.0, 1.0)
	draw_line(Vector2(t.position.x - 5, ly), Vector2(t.end.x + 5, ly), INK, 8.0)
	draw_line(Vector2(t.position.x - 4, ly), Vector2(t.end.x + 4, ly), CREAM, 5.0)
	if bool(fl["folds"]):
		for i in 3:
			var g := Vector2(c.x + (i - 1) * 13.0, c.y + r + 17.0 - (3.0 if i == 1 else 0.0))
			draw_circle(g, 5.5, INK)
			draw_circle(g, 4.0, UI.GREEN if bool(fl["wheels"]) else Color(CREAM, 0.25))
	if not bool(fl["flying"]) or not bool(fl["winged"]):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye: Transform3D = Art.shown(cam)
	var c0: Vector2 = Art.on_screen(cam, eye * Vector3(0, 0, -10.0))
	var k := Vector2(sz.x * 0.5 / maxf(c0.x, 1.0), sz.y * 0.5 / maxf(c0.y, 1.0))
	var spot: Array = v.landing_spot() if v.has_method("landing_spot") else []
	if not spot.is_empty():
		var at: Vector3 = spot[0]
		_spot_seen = at if _spot_seen == Vector3.INF else _spot_seen.lerp(at, 1.0 - exp(-get_process_delta_time() * 9.0))
		at = _spot_seen
		var wide := 2.5 + eye.origin.distance_to(at) * 0.035
		var ring := PackedVector2Array()
		for i in 33:
			var q := at + Vector3(cos(TAU * i / 32.0) * wide, 0.2, sin(TAU * i / 32.0) * wide)
			if eye.basis.z.dot(q - eye.origin) > -1.0:
				ring.clear()
				break
			ring.append(Art.on_screen(cam, q) * k)
		if ring.size() > 2:
			draw_polyline(ring, Color(INK, 0.6), 7.0, true)
			draw_polyline(ring, UI.GREEN if bool(spot[1]) else UI.RED, 3.5, true)
	else:
		_spot_seen = Vector3.INF
	# the runway (the one the job leads to, or the nearest)
	if v.altitude < 6.0:
		return
	var aim: Vector3 = v.global_position
	if not world.free_roam and v == world.truck and world.anchors.has("dropoff"):
		aim = world.stops[world.next_stop()]["at"]
	var best := Vector3.INF
	for s: Array in AirTraffic.STRIPS.values():
		var mid := Vector3(float(s[0]), 0.0, (float(s[2]) + float(s[3])) * 0.5)
		if best == Vector3.INF or aim.distance_to(mid) < aim.distance_to(best):
			best = mid
	var far := Vector2(best.x - v.global_position.x, best.z - v.global_position.z).length()
	if far > 330.0:
		_marker(sz, cam, eye, k, best + Vector3(0, 12, 0), "RUNWAY  %s" % (("%d m" % (int(far / 10.0) * 10)) if far < 1000.0 else "%.1f km" % (far * 0.001)), UI.SLATE)


var _spot_seen := Vector3.INF

## A little sign over a place in the world; when that's off the screen it sits at the edge and points there.
func _marker(sz: Vector2, cam: Camera3D, eye: Transform3D, k: Vector2, at: Vector3, text: String, col: Color) -> void:
	var rel := eye.affine_inverse() * at
	var mid := sz * 0.5
	var p: Vector2
	if rel.z < -0.5:
		p = Art.on_screen(cam, at) * k
	else:
		p = mid + Vector2(rel.x, -rel.y).normalized() * sz.length()
	var room := Rect2(Vector2(110, 150), sz - Vector2(220, 330))
	var out := not room.has_point(p)
	var dir := (p - mid).normalized()
	if out:
		var s := minf((room.size.x * 0.5) / maxf(absf(dir.x), 0.001), (room.size.y * 0.5) / maxf(absf(dir.y), 0.001))
		p = room.get_center() + dir * s
	var bold := UI.bold()
	var w := bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 26.0
	draw_style_box(UI.flat(Color(col, 0.9), 13), Rect2(p.x - w * 0.5, p.y - 30, w, 26))
	_t(bold, Vector2(p.x - w * 0.5, p.y - 12), text, 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, w)
	var a := dir.angle() + PI * 0.5 if out else PI
	draw_colored_polygon(Transform2D(a, p + (dir * 26.0 if out else Vector2(0, 4))) * PackedVector2Array([Vector2(0, -8), Vector2(8, 5), Vector2(-8, 5)]), CREAM)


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
		if r.has("fines"):
			_t(bold, Vector2(x0 + 140, y), "Police: %d ticket%s" % [r["fines"][0], "s" if int(r["fines"][0]) > 1 else ""], 19, INK)
			_t(bold, Vector2(x0 + 140, y), "-$%d" % r["fines"][1], 19, Color("#E5484D"), HORIZONTAL_ALIGNMENT_RIGHT, w - 280)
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
