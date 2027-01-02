## BODGE & DODGE's counter: the car on the turntable, from all round, and everything that can be done to it.
## Whatever's picked is on the car at once, for the eye and on this machine only (Tuning.dress); once it's paid for it's
## on for everybody (garage.gd). Esc, or driving off, and what wasn't paid for is gone again.
extends Control

const SettingsUI = preload("res://scripts/settings_ui.gd")
const UI = preload("res://scripts/ui.gd")
const Tuning = preload("res://scripts/tuning.gd")
const Achievements = preload("res://scripts/achievements.gd")
const Cars = preload("res://scripts/cars.gd")

const WIDE := 560.0
const BARS := ["Flat out", "Shove", "Grip", "Brakes"]
const RED := Color("#C8362F")

var garage: Node
var v: Node
var me: Node

var _w: Node
var _shelf := 0
var _slot := ""            # what they've picked...
var _pick := -1            # ...and which one of it
var _cam: Camera3D
var _turn := 0.75
var _rise := 0.2
var _zoom := 1.0
var _idle := 99.0          # since they last turned it themselves (s): it goes round by itself after a while
var _drag := false
var _eye := Vector3.INF
var _panel: PanelContainer
var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _money: Label
var _word: Label
var _go: Button
var _fix: Button
var _sell: Button
var _today: Label
var _bars: Control
var _sure := 0.0           # until when "Sell" means it
var _told := []            # what's on the screen goes by this; when it's something else, it's drawn afresh
var _bar_now: Array = [0.0, 0.0, 0.0, 0.0]
var _over := Vector2i(-1, -1)


func _ready() -> void:
	_w = garage.world
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SettingsUI.make_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cam = Camera3D.new()
	_cam.name = "TuneCamera"
	_cam.fov = 58.0
	_cam.near = me.camera.near
	_cam.far = me.camera.far
	_cam.cull_mask = me.camera.cull_mask
	_cam.attributes = me.camera.attributes
	_w.add_child(_cam)
	_turn = float(v.global_rotation.y) + 0.75
	_look(1.0)
	_cam.make_current()
	_shy(2.5)
	_build()
	_bar_now = Tuning.figures(Tuning.kind_of(v), v.tune)
	if not _w.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_w.sfx.play("ding", -8.0, 1.4)


## (the mechanic stands about where the camera wants to be)
func _shy(d: float) -> void:
	var ppl = _w.anchors.get("people")
	if ppl != null and is_instance_valid(ppl):
		ppl.shy = d


## Done. What wasn't paid for comes off again.
func close() -> void:
	_shy(0.0)
	if _w.hud.tuner == self:
		_w.hud.tuner = null
		_w.hud.tuner_gone = Engine.get_physics_frames() + 3
	if is_instance_valid(v) and _pick >= 0:
		Tuning.put_on(v, v.tune)
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(me):
		me.camera.make_current()
	if not _w.test_mode and not _w.hud.paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


# ---------------------------------------------------------------- the panel

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.theme_type_variation = "MenuWindow"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_panel.offset_left = 26
	_panel.offset_top = 26
	_panel.offset_right = 26 + WIDE
	_panel.offset_bottom = -26
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	var name_ := SettingsUI.label("BODGE & DODGE", 36, SettingsUI.TEXT, UI.title())
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_)
	_money = SettingsUI.label("", 32, SettingsUI.ACCENT_DARK, UI.title())
	top.add_child(_money)
	var kind := Tuning.kind_of(v)
	var sub := SettingsUI.label("One %s, and what we could do about it." % Tuning.CALLS.get(kind, "car"), 16, SettingsUI.MUTED)
	col.add_child(sub)

	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	col.add_child(_tabs)
	for i in Tuning.SHELVES.size():
		var b := SettingsUI.button(Tuning.SHELVES[i][0], "Seg", _w.sfx)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(_show_shelf.bind(i))
		_tabs.add_child(b)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

	_word = SettingsUI.label("", 16, SettingsUI.MUTED)
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.custom_minimum_size = Vector2(0, 24)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_word)
	_go = SettingsUI.button("", "Primary", _w.sfx)
	_go.custom_minimum_size = Vector2(0, 58)
	_go.pressed.connect(_buy)
	col.add_child(_go)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 8)
	col.add_child(low)
	_fix = SettingsUI.button("", "Seg", _w.sfx)
	_fix.pressed.connect(func() -> void: garage.ask(v, "fix"))
	_sell = SettingsUI.button("", "Seg", _w.sfx)
	_sell.pressed.connect(_sell_it)
	var done := SettingsUI.button("Done", "Seg", _w.sfx)
	done.pressed.connect(close)
	for b: Button in [_fix, _sell, done]:
		b.custom_minimum_size = Vector2(0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		low.add_child(b)
	_today = SettingsUI.label("", 14, SettingsUI.MUTED)
	_today.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_today)

	_bars = Control.new()
	_bars.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_bars.offset_left = -356
	_bars.offset_top = -216
	_bars.offset_right = -26
	_bars.offset_bottom = -26
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_show_shelf(0)


func _show_shelf(i: int) -> void:
	_shelf = i
	for k in _tabs.get_child_count():
		(_tabs.get_child(k) as Button).theme_type_variation = "SegOn" if k == i else "Seg"
	if _pick >= 0:
		# (what's only been tried on stays on the hanger)
		_pick = -1
		_slot = ""
		Tuning.put_on(v, v.tune)
	_scroll.scroll_vertical = 0
	_fill()


## The shelf as it is now: every slot with its options, what's on, what's theirs already and what the rest costs.
func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var kind := Tuning.kind_of(v)
	for s: Array in Tuning.SHELVES[_shelf][1]:
		var slot: String = s[0]
		if not Tuning.can(kind, slot) or slot == "wrap2" and Tuning.at(_wearing(), "wrap") == 0 \
				or slot == "rimcol" and not Tuning.at(_wearing(), "rims") in [1, 2, 3, 4, 5, 6]:
			continue
		var head := SettingsUI.label(s[1], 20, SettingsUI.TEXT)
		_list.add_child(head)
		if Tuning.is_colour(slot):
			head.text = "%s  -  $%d a coat" % [s[1], int(s[2])]
			_list.add_child(_rack(slot))
			continue
		for i in (s[2] as Array).size():
			_list.add_child(_row(slot, i, s[2][i]))


func _row(slot: String, i: int, o: Array) -> Button:
	var on := Tuning.at(v.tune, slot) == i
	var picked := _slot == slot and _pick == i
	var b := SettingsUI.button("", "JobRowOn" if picked or on and _slot != slot else "JobRow", _w.sfx)
	b.custom_minimum_size = Vector2(0, 54)
	b.set_meta("what", [slot, i])
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", -4)
	left.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left.offset_left = 14
	left.offset_top = 4
	left.offset_right = -120
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(SettingsUI.label(o[0], 18, SettingsUI.TEXT))
	left.add_child(SettingsUI.label(o[2], 13, SettingsUI.MUTED))
	b.add_child(left)
	var right := SettingsUI.label("", 18, SettingsUI.TEXT)
	right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right.offset_right = -14
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on:
		right.text = "on it"
		right.add_theme_color_override("font_color", SettingsUI.ACCENT_DARK)
	elif Tuning.has_paid(v.tune, slot, i):
		right.text = "yours" if i > 0 else "free"
		right.add_theme_color_override("font_color", SettingsUI.MUTED)
	else:
		right.text = "$%s" % cash(int(o[1]))
		if int(o[1]) > garage.bank():
			right.add_theme_color_override("font_color", Color(RED, 0.75))
	b.add_child(right)
	b.pressed.connect(_choose.bind(slot, i))
	return b


func _rack(slot: String) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 10
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for i in Tuning.how_many(slot):
		var c := Color(Tuning.RIM_COLOURS[i][0]) if slot == "rimcol" else Color(Tuning.COLOURS[i])
		var on := Tuning.at(v.tune, slot) == i
		var picked := _slot == slot and _pick == i
		var b := SettingsUI.button("✓" if on else "", "Seg", _w.sfx)
		b.custom_minimum_size = Vector2(43, 43)
		b.tooltip_text = Tuning.RIM_CALLED[i] if slot == "rimcol" else Tuning.CALLED[i]
		var ink := Color.WHITE if c.get_luminance() < 0.45 else SettingsUI.TEXT
		for st: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, SettingsUI.flat(c if st != "hover" else c.lightened(0.08), 10, 4 if picked else 1, SettingsUI.TEXT if picked else Color(SettingsUI.TEXT, 0.18)))
		for f: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(f, ink)
		b.pressed.connect(_choose.bind(slot, i))
		g.add_child(b)
	return g


## What the car has on for the eye: what's paid for, and what's being tried.
func _wearing() -> Dictionary:
	return Tuning.with(v.tune, _slot, _pick) if _pick >= 0 else v.tune


func _choose(slot: String, i: int) -> void:
	_slot = slot
	_pick = i
	var t := _wearing()
	if slot == "ride":
		v.stands(Tuning.HIGHER[Tuning.at(t, "ride")], Tuning.BIGGER[Tuning.at(t, "ride")])
	Tuning.dress(v, t)
	if slot == "horn":
		_w.sfx.play_at(v.horn_sound, v.global_position + Vector3(0, 1, 0), 0.0, v.horn_pitch)
	_told = []


func _buy() -> void:
	if _pick >= 0 and Tuning.at(v.tune, _slot) != _pick:
		garage.ask(v, "buy", [_slot, _pick])


func _sell_it() -> void:
	if Time.get_ticks_msec() * 0.001 < _sure:
		garage.ask(v, "sell")
		return
	_sure = Time.get_ticks_msec() * 0.001 + 3.0
	_told = []


static func cash(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Prices, buttons, marks: as things stand.
func _refresh() -> void:
	if String(Tuning.TOPS[clampi(Tuning.at(v.tune, "top"), 1, Tuning.TOPS.size() - 1)][0]) == "couch":
		Achievements.unlock("extra_seating")
	_money.text = "$" + cash(garage.bank())
	var keep := _scroll.scroll_vertical
	_fill()
	_scroll.set_deferred("scroll_vertical", keep)
	var ready_ := false
	if _pick < 0:
		_word.text = "Pick something. Looking is free."
		_go.text = "NOTHING PICKED"
	else:
		var o: Array = Tuning.options(_slot)
		if Tuning.is_colour(_slot):
			_word.text = "%s. %s" % [Tuning.RIM_CALLED[_pick] if _slot == "rimcol" else Tuning.CALLED[_pick], "Two coats and a prayer." if _slot == "paint" else "It'll be dry by the time you crash."]
		else:
			_word.text = o[_pick][2]
		var cost := 0 if Tuning.has_paid(v.tune, _slot, _pick) else Tuning.price(_slot, _pick)
		if Tuning.at(v.tune, _slot) == _pick:
			_go.text = "IT'S ON IT"
		elif cost > garage.bank():
			_go.text = "$%s SHORT" % cash(cost - garage.bank())
		else:
			ready_ = true
			_go.text = ("TAKE IT OFF" if _pick == 0 and not Tuning.is_colour(_slot) else "PUT IT BACK ON") if cost == 0 else ("SPRAY IT   $%s" if Tuning.is_colour(_slot) else "FIT IT   $%s") % cash(cost)
	_go.disabled = not ready_
	_go.modulate = Color.WHITE if ready_ else Color(1, 1, 1, 0.45)
	var bill: int = garage.bill_for(v)
	_fix.text = "Straighten it   $%d" % bill if bill > 0 else "Nothing bent"
	_fix.disabled = bill == 0 or bill > garage.bank()
	var much: int = garage.offer(v)
	_sell.visible = much > 0
	_sell.text = "Sure?   $%s" % cash(much) if Time.get_ticks_msec() * 0.001 < _sure else "Sell it   $%s" % cash(much)
	_today.text = "Today we pay double for a %s. Don't ask." % Tuning.CALLS.get(garage.wish, "car") if garage.wish != "" else "We don't ask where it's from."
	if v.kind == "truck":
		_today.text = "The truck isn't for sale. Mrs. Higgins would never forgive us."


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if not is_instance_valid(v) or not is_instance_valid(me) or me.vehicle != v or me.seat != 0 or not garage.on_table(v):
		close()
		return
	var now := Time.get_ticks_msec() * 0.001
	var tell := [garage.bank(), v.tune.hash(), garage.bill_for(v), garage.offer(v), garage.wish, _slot, _pick, now < _sure]
	if tell != _told:
		_told = tell
		_refresh()
	var want: Array = Tuning.figures(Tuning.kind_of(v), _wearing())
	for i in 4:
		_bar_now[i] = lerpf(_bar_now[i], want[i], minf(1.0, delta * 7.0))
	_bars.queue_redraw()
	_idle += delta
	if _idle > 4.0:
		_turn += delta * 0.16 * minf(1.0, (_idle - 4.0) * 0.5)
	_look(delta)


## Round the car, never through the wall; it stands in the middle of what the panel leaves free.
func _look(delta: float) -> void:
	var long: float = v.hull_e.z * 2.0
	var mid: Vector3 = v.global_position + Vector3(0, v.hull_c.y * 0.82, 0)
	var back := (2.35 + long * 0.55) * _zoom
	var b := Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, -_rise)
	var free := 1.0 - (WIDE + 26.0) / maxf(get_viewport_rect().size.x, 900.0) if is_inside_tree() else 0.63
	var aside := (1.0 - free) * tan(deg_to_rad(_cam.fov * 0.5)) * (get_viewport_rect().size.x / maxf(get_viewport_rect().size.y, 1.0)) if is_inside_tree() else 0.3
	var want := mid + b * Vector3(-aside * back, 0, back)
	want.y = maxf(want.y, v.global_position.y + 0.35)
	var q := PhysicsRayQueryParameters3D.create(mid, want, 1)
	q.exclude = v._ray_exclude + [v._proxy.get_rid(), me.get_rid()]
	var hit: Dictionary = v.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = mid + ((hit["position"] as Vector3) - mid) * 0.93
	_eye = want if _eye == Vector3.INF else _eye.lerp(want, minf(1.0, delta * 9.0))
	_cam.global_transform = Transform3D(b, _eye)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(0.6, _zoom * 0.92)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(1.35, _zoom * 1.08)
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		_turn -= event.relative.x * 0.006
		_rise = clampf(_rise + event.relative.y * 0.004, -0.05, 1.1)
		_idle = 0.0
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("tune") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_buy()


## What it can do, and what it could.
func _draw_bars() -> void:
	var sz := _bars.size
	_bars.draw_style_box(UI.flat(Color(UI.INK, 0.72), 18), Rect2(Vector2.ZERO, sz))
	var kind := Tuning.kind_of(v)
	if kind == "":
		return
	var has: Array = Tuning.figures(kind, v.tune)
	var bold := UI.bold()
	_bars.draw_string(UI.title(), Vector2(20, 36), String(Tuning.CALLS.get(kind, "car")).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 40, 26, UI.CREAM)
	for i in 4:
		var y := 62.0 + i * 31.0
		_bars.draw_string(bold, Vector2(20, y + 11), BARS[i], HORIZONTAL_ALIGNMENT_LEFT, 90, 16, Color(UI.CREAM, 0.85))
		var r := Rect2(112, y, sz.x - 132, 13)
		_bars.draw_style_box(UI.flat(Color(UI.CREAM, 0.16), 6), r)
		var a := clampf(minf(has[i], _bar_now[i]), 0.03, 1.0)
		var b := clampf(maxf(has[i], _bar_now[i]), 0.03, 1.0)
		if b - a > 0.004:
			_bars.draw_style_box(UI.flat(UI.GREEN if _bar_now[i] > has[i] else UI.RED, 6), Rect2(r.position, Vector2(r.size.x * b, r.size.y)))
		_bars.draw_style_box(UI.flat(UI.CREAM, 6), Rect2(r.position, Vector2(r.size.x * a, r.size.y)))
