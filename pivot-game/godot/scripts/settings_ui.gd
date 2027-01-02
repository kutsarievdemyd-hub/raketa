## The settings page (sound, mouse, screen, graphics) and the paper-style theme it is drawn in.
## The same page is in the main menu and in the pause menu, so you never have to leave a job to
## turn the graphics down. It scrolls when the screen is short (a laptop at 150 % scaling), so
## no button ever ends up below the edge.
extends RefCounted

const UI = preload("res://scripts/ui.gd")
const Career = preload("res://scripts/career.gd")

const PAPER := Color("#FBF7EF")
const PAPER2 := Color("#F1EADC")
const TEXT := Color("#232A33")
const MUTED := Color("#6B7380")
const ACCENT := Color("#2BB3A3")
const ACCENT_DARK := Color("#1F8C80")

const RES_STEPS := [0.0, 1.0, 0.85, 0.7, 0.5]      # (0: by itself, see pace.gd)
const RES_NAMES := ["Auto", "100%", "85%", "70%", "50%"]


static func flat(fill: Color, radius: int = 12, border: int = 0, border_col: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_col
	sb.anti_aliasing = true
	sb.corner_detail = 8
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## A switch: a round knob in a pill, teal when it's on. (Drawn at twice the size, for big screens.)
static func _switch(on: bool) -> ImageTexture:
	var track := ACCENT if on else Color("#B9B3A6")
	return _drawn(Vector2(46, 26), func(p: Vector2) -> Color:
		var x := clampf(p.x, 13.0, 33.0)
		var col := Color(track, _edge(12.0 - p.distance_to(Vector2(x, 13.0))))
		var knob := _edge(9.0 - p.distance_to(Vector2(33.0 if on else 13.0, 13.0)))
		return col.lerp(Color(1, 1, 1, maxf(col.a, knob)), knob))


## The slider's handle: white, with a teal ring.
static func _knob(size: float) -> ImageTexture:
	return _drawn(Vector2(size, size), func(p: Vector2) -> Color:
		var d := p.distance_to(Vector2(size, size) * 0.5)
		var r := size * 0.5 - 1.0
		return Color(ACCENT.lerp(Color.WHITE, _edge(r - 3.5 - d)), _edge(r - d)))


static func _edge(inside: float) -> float:
	return clampf(inside * 2.0 + 0.5, 0.0, 1.0)


static func _drawn(size: Vector2, at: Callable) -> ImageTexture:
	var img := Image.create(int(size.x * 2.0), int(size.y * 2.0), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, at.call(Vector2(x + 0.5, y + 0.5) * 0.5))
	var tex := ImageTexture.create_from_image(img)
	tex.set_size_override(Vector2i(size))
	return tex


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = UI.bold()
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_constant("outline_size", "Label", 0)
	var win := flat(PAPER, 22)
	win.shadow_color = Color(0, 0, 0, 0.35)
	win.shadow_size = 28
	win.shadow_offset = Vector2(0, 10)
	win.set_content_margin_all(26)
	t.set_type_variation("MenuWindow", "PanelContainer")
	t.set_stylebox("panel", "MenuWindow", win)
	t.set_type_variation("Card", "PanelContainer")
	var card := flat(Color.WHITE, 16, 2, Color(TEXT, 0.08))
	card.set_content_margin_all(24)
	t.set_stylebox("panel", "Card", card)
	# base button
	t.set_stylebox("normal", "Button", flat(PAPER2, 12))
	t.set_stylebox("hover", "Button", flat(PAPER2.darkened(0.05), 12))
	t.set_stylebox("pressed", "Button", flat(PAPER2.darkened(0.1), 12))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", flat(PAPER2, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(TEXT, 0.4))
	t.set_font_size("font_size", "Button", 20)
	# tabs
	t.set_type_variation("Tab", "Button")
	var tab := flat(Color.TRANSPARENT, 12)
	tab.content_margin_left = 20
	t.set_stylebox("normal", "Tab", tab)
	var tabh := flat(PAPER2, 12)
	tabh.content_margin_left = 20
	t.set_stylebox("hover", "Tab", tabh)
	t.set_stylebox("pressed", "Tab", tabh)
	t.set_constant("h_separation", "Tab", 8)
	t.set_font_size("font_size", "Tab", 22)
	t.set_type_variation("TabOn", "Button")
	var on := flat(TEXT, 12)
	on.content_margin_left = 20
	for st in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "TabOn", on)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "TabOn", Color.WHITE)
	t.set_font_size("font_size", "TabOn", 22)
	# job rows
	t.set_type_variation("JobRow", "Button")
	t.set_stylebox("normal", "JobRow", flat(Color.WHITE, 10, 2, Color(TEXT, 0.06)))
	t.set_stylebox("hover", "JobRow", flat(Color.WHITE, 10, 2, ACCENT))
	t.set_stylebox("pressed", "JobRow", flat(Color.WHITE, 10, 2, ACCENT))
	t.set_type_variation("JobRowOn", "Button")
	for st in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "JobRowOn", flat(Color("#E3F5F2"), 10, 3, ACCENT))
	# segmented choices
	t.set_type_variation("Seg", "Button")
	t.set_stylebox("normal", "Seg", flat(PAPER2, 10))
	t.set_stylebox("hover", "Seg", flat(PAPER2.darkened(0.06), 10))
	t.set_stylebox("pressed", "Seg", flat(PAPER2.darkened(0.1), 10))
	t.set_font_size("font_size", "Seg", 18)
	t.set_type_variation("SegOn", "Button")
	for st in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "SegOn", flat(TEXT, 10))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "SegOn", Color.WHITE)
	t.set_font_size("font_size", "SegOn", 18)
	# the big green-blue go button
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", flat(ACCENT, 12))
	t.set_stylebox("hover", "Primary", flat(ACCENT.lightened(0.1), 12))
	t.set_stylebox("pressed", "Primary", flat(ACCENT_DARK, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "Primary", Color.WHITE)
	t.set_font("font", "Primary", UI.title())
	t.set_font_size("font_size", "Primary", 26)
	# inputs
	t.set_stylebox("normal", "LineEdit", flat(Color.WHITE, 10, 2, Color(TEXT, 0.12)))
	t.set_stylebox("focus", "LineEdit", flat(Color.WHITE, 10, 2, ACCENT))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.35))
	var track := flat(PAPER2.darkened(0.08), 6)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", flat(ACCENT, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(ACCENT, 6))
	# check buttons read as rows
	var row := flat(PAPER2, 10)
	row.content_margin_top = 8
	row.content_margin_bottom = 8
	for st in ["normal", "pressed"]:
		t.set_stylebox(st, "CheckButton", row)
	t.set_stylebox("hover", "CheckButton", flat(PAPER2.darkened(0.06), 10))
	t.set_stylebox("hover_pressed", "CheckButton", flat(PAPER2.darkened(0.06), 10))
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckButton", TEXT)
	t.set_font_size("font_size", "CheckButton", 19)
	for st in ["checked", "checked_disabled"]:
		t.set_icon(st, "CheckButton", _switch(true))
	for st in ["unchecked", "unchecked_disabled"]:
		t.set_icon(st, "CheckButton", _switch(false))
	for st in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(st, "HSlider", _knob(24.0 if st == "grabber_highlight" else 22.0))
	# scroll bars: thin and quiet
	var grab := flat(Color(TEXT, 0.25), 6)
	grab.set_content_margin_all(4)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", flat(Color(TEXT, 0.4), 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", flat(Color(TEXT, 0.5), 6))
	var sc := flat(Color(TEXT, 0.06), 6)
	sc.set_content_margin_all(4)
	t.set_stylebox("scroll", "VScrollBar", sc)
	return t


static func label(text: String, size: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


## Every button reacts: grows a little and ticks on hover, squashes when pressed.
static func button(text: String, variation: String, sfx: Node) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		if sfx != null:
			sfx.play("step", -16.0, 2.2)
		b.create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.button_down.connect(func():
		if sfx != null:
			sfx.play("grab", -10.0, 1.3)
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.05))
	b.button_up.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	return b


static func slider(parent: Node, text: String, value: float, cb: Callable) -> HSlider:
	parent.add_child(label(text, 17, MUTED))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = value
	s.custom_minimum_size = Vector2(420, 28)
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	s.value_changed.connect(cb)
	s.drag_ended.connect(func(_c): Net.save_settings())
	parent.add_child(s)
	return s


static func check(parent: Node, text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.toggled.connect(cb)
	parent.add_child(c)
	return c


## A row of choices, the chosen one lit: [title] [a] [b] [c]...
static func segmented(parent: Node, title: String, names: Array, current: int, sfx: Node, cb: Callable) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	var tl := label(title, 19, TEXT)
	tl.custom_minimum_size.x = 150
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tl)
	var bs: Array = []
	for i in names.size():
		var b := button(String(names[i]), "SegOn" if i == current else "Seg", sfx)
		row.add_child(b)
		bs.append(b)
	for i in names.size():
		bs[i].pressed.connect(func():
			for k in bs.size():
				bs[k].theme_type_variation = "SegOn" if k == i else "Seg"
			cb.call(i))
	parent.add_child(row)


static func hint(parent: Node, text: String) -> Label:
	var l := label(text, 14, MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


## How fast it's running and what's holding it back, while you watch.
static func _speed(parent: Node) -> void:
	if Net.pace == null:
		return
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", flat(PAPER2, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	box.add_child(col)
	var say := label("", 17, TEXT)
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(say)
	var nums := hint(col, "")
	parent.add_child(box)
	var tell := func() -> void:
		if Net.pace != null:
			say.text = Net.pace.verdict()
			nums.text = Net.pace.report()
	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.timeout.connect(tell)
	box.add_child(t)
	tell.call()


## The page itself, in a scroll box that fills whatever it is put in.
## in_game: leaves out what only makes sense between jobs (wiping the career).
static func build(sfx: Node, in_game: bool, music: AudioStreamPlayer = null) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 18)  # room for the scroll bar
	pad.add_theme_constant_override("margin_bottom", 8)
	sc.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	pad.add_child(v)
	if not in_game:
		v.add_child(label("Settings", 40, TEXT, UI.title()))

	v.add_child(label("Sound", 24, TEXT, UI.title()))
	slider(v, "Sound volume", Net.sfx_volume, func(x):
		Net.sfx_volume = x
		Net.apply_audio()
		if sfx != null:
			sfx.play("clink", -14.0))
	slider(v, "Music volume", Net.music_volume, func(x):
		Net.music_volume = x
		if music != null:
			music.volume_db = linear_to_db(maxf(0.0001, x)) - 6.0)
	slider(v, "Mouse sensitivity", inverse_lerp(0.0008, 0.006, Net.mouse_sensitivity), func(x):
		Net.mouse_sensitivity = lerpf(0.0008, 0.006, x))

	v.add_child(label("Screen", 24, TEXT, UI.title()))
	check(v, "Fullscreen", DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN],
		func(on):
			Net.set_fullscreen(on)
			Net.save_settings())
	check(v, "V-Sync (no tearing; off can feel snappier)", Net.vsync, func(on):
		Net.vsync = on
		Net.apply_video()
		Net.save_settings())
	check(v, "Show FPS", Net.show_fps, func(on):
		Net.show_fps = on
		Net.save_settings())

	v.add_child(label("Graphics", 24, TEXT, UI.title()))
	# (left on Auto, the first button says what it came to)
	var auto_name := "Auto" if not Net.gfx_auto or Net.gfx_for == "" else "Auto: " + String(Net.GFX_NAMES[Net.gfx])
	segmented(v, "Quality", [auto_name] + Net.GFX_NAMES, 0 if Net.gfx_auto else Net.gfx + 1, sfx, func(i):
		Net.gfx_auto = i == 0
		if i > 0:
			Net.gfx = i - 1
		else:
			Net.gfx_for = ""      # (it measures again behind the next loading card)
		Net.save_settings()
		Net.apply_video()
		if Engine.get_main_loop() != null:
			(Engine.get_main_loop() as SceneTree).call_group("world", "apply_gfx"))
	hint(v, "Auto measures your graphics card behind the loading screen and picks what runs smoothly. Low runs on anything. High: thick grass, far shadows, reflections. Ultra adds sunbeams and bounce light (a strong card). Grass changes from the next job.")
	var ri := 0
	if not Net.auto_res:
		for i in range(1, RES_STEPS.size()):
			if ri == 0 or absf(RES_STEPS[i] - Net.render_scale) < absf(RES_STEPS[ri] - Net.render_scale):
				ri = i
	segmented(v, "Resolution", RES_NAMES, ri, sfx, func(i):
		Net.auto_res = i == 0
		if i > 0:
			Net.render_scale = RES_STEPS[i]
		Net.apply_video()
		Net.save_settings())
	hint(v, "Auto watches your graphics card and draws as many pixels as it can manage smoothly, sharpened back up (AMD FSR). Pick a number to fix it yourself.")
	segmented(v, "Edges", ["Steady", "Crisp"], 0 if Net.steady else 1, sfx, func(i):
		Net.steady = i == 0
		Net.auto_step = -1
		Net.save_settings()
		Net.apply_video()
		if Engine.get_main_loop() != null:
			(Engine.get_main_loop() as SceneTree).call_group("world", "apply_gfx"))
	hint(v, "Steady puts every picture together with the ones before it (AMD FSR 2): nothing flickers in the distance, and the game runs faster. Crisp draws each one by itself. (On Low it's always Crisp.)")
	_speed(v)

	v.add_child(label("Game", 24, TEXT, UI.title()))
	check(v, "Arms, legs and heads come off (friends bandage them back on; in co-op the host decides)", Net.parts, func(on):
		Net.parts = on
		Net.save_settings())
	check(v, "Street chatter (what passers-by say, in bubbles)", Net.subtitles, func(on):
		Net.subtitles = on
		Net.save_settings())
	var tut := button("Show Dot's tips again", "Seg", sfx)
	tut.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tut.pressed.connect(func():
		Net.tutorial = {}
		Net.save_settings()
		tut.text = "Dot will explain everything again"
		if sfx != null:
			sfx.play("clink", -12.0))
	v.add_child(tut)
	if not in_game:
		var reset := button("Reset career progress", "Seg", sfx)
		reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var armed := [false]
		reset.pressed.connect(func():
			if not armed[0]:
				armed[0] = true
				reset.text = "Really? Click again to wipe all stars"
				if sfx != null:
					sfx.play("bonk", -10.0)
				return
			Career.reset()
			reset.text = "Career wiped. Fresh start!"
			if sfx != null:
				sfx.play("crash", -12.0))
		v.add_child(reset)
	return sc
