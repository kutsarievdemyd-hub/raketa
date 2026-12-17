## The title menu: one solid window over the 3D street. Tabs on the left (Jobs, Online,
## Settings, Quit), the page on the right. Everything reacts: buttons pop and tick when
## you point at them, picking a job makes the movers outside hop, music plays.
extends Control

const UI = preload("res://scripts/ui.gd")
const Jobs = preload("res://scripts/jobs.gd")
const Career = preload("res://scripts/career.gd")
const SfxScript = preload("res://scripts/sfx.gd")
const Achievements = preload("res://scripts/achievements.gd")

const PAPER := Color("#FBF7EF")
const PAPER2 := Color("#F1EADC")
const TEXT := Color("#232A33")
const MUTED := Color("#6B7380")
const ACCENT := Color("#2BB3A3")
const ACCENT_DARK := Color("#1F8C80")
const STAR := Color("#F5B700")
const LOCK := Color("#B9B2A4")
const BY_TAG := {"ship": "BOAT", "train": "TRAIN", "plane": "PLANE"}
const BY_CHIP := {"ship": "By boat: sail it over", "train": "By train: all aboard", "plane": "By plane: fly it in"}
const TWIST_TEXT := {"drill": "A neighbour is drilling", "sneeze": "Dusty: everyone sneezes", "karen": "Karen is on the stairs",
	"rush": "Rush job: less time", "fragile": "Everything is extra fragile", "heavy": "Heavy stuff needs two movers",
	"neighbour": "A nosy neighbour", "night": "Night shift"}

var main: Node            # main.gd: hop(), start_solo(), start_host(), join(ip)
var message := ""
var sfx: Node
var music: AudioStreamPlayer

var _window: PanelContainer
var _page_holder: Control
var _page: Control
var _tabs: Dictionary = {}
var _tab := ""
var _job_rows: Array = []
var _detail: VBoxContainer
var _status: Label
var _host_mode := false
var _theme: Theme


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (the anchors size it to the window)
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	_theme = _make_theme()
	theme = _theme
	sfx = SfxScript.new()
	add_child(sfx)
	_music()
	_build()
	_open_tab("jobs", false)
	# the window drops in
	_window.pivot_offset = _window.size * 0.5
	_window.modulate.a = 0.0
	_window.scale = Vector2(0.94, 0.94)
	var tw := create_tween().set_parallel()
	tw.tween_property(_window, "modulate:a", 1.0, 0.35)
	tw.tween_property(_window, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _music() -> void:
	music = AudioStreamPlayer.new()
	var s: AudioStream = load("res://assets/audio/lobby.ogg")
	if s is AudioStreamOggVorbis:
		s.loop = true
	music.stream = s
	music.volume_db = -40.0
	add_child(music)
	if Net.has_arg("--menushot"):
		return
	music.play()
	create_tween().tween_property(music, "volume_db", _music_db(), 1.5)


func _music_db() -> float:
	return linear_to_db(maxf(0.0001, Net.music_volume)) - 6.0


## Fade the music out (starting a game).
func fade_out() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(music, "volume_db", -40.0, 0.6)
	tw.tween_property(_window, "modulate:a", 0.0, 0.3)
	tw.tween_property(_window, "scale", Vector2(0.96, 0.96), 0.3)


# ---------------------------------------------------------------- layout

func _build() -> void:
	# a gentle dim over the 3D scene so the window stands out
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.1, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_window = PanelContainer.new()
	_window.theme_type_variation = "MenuWindow"
	_window.anchor_left = 0.5
	_window.anchor_right = 0.5
	_window.anchor_top = 0.5
	_window.anchor_bottom = 0.5
	_window.offset_left = -640
	_window.offset_right = 640
	_window.offset_top = -380
	_window.offset_bottom = 380
	add_child(_window)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_window.add_child(v)

	# header: logo + your career at a glance
	var head := HBoxContainer.new()
	head.custom_minimum_size = Vector2(0, 150)
	head.add_theme_constant_override("separation", 16)
	v.add_child(head)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(210, 150)
	head.add_child(logo)
	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	hv.add_child(_label("Fragile Movers Inc.", 30, TEXT, UI.title()))
	hv.add_child(_label("Rated 1.2 on Yelp  ·  co-op for 1-4 movers", 17, MUTED))
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_theme_constant_override("separation", 10)
	head.add_child(chips)
	chips.add_child(_chip("★  %d / %d" % [Career.total_stars(), Jobs.count() * 5], STAR))
	chips.add_child(_chip("$%d" % Career.money(), ACCENT))
	chips.add_child(_chip("Trophies %d / %d" % [Achievements.count(), Achievements.LIST.size()], TEXT))
	var sep := ColorRect.new()
	sep.color = Color(TEXT, 0.1)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	v.add_child(body)
	# the tabs
	var nav := VBoxContainer.new()
	nav.custom_minimum_size = Vector2(230, 0)
	nav.add_theme_constant_override("separation", 8)
	var navm := MarginContainer.new()
	navm.add_theme_constant_override("margin_top", 22)
	navm.add_theme_constant_override("margin_right", 22)
	navm.add_child(nav)
	body.add_child(navm)
	for spec in [["jobs", "Jobs"], ["online", "Play online"], ["trophies", "Trophies"], ["settings", "Settings"]]:
		var b := _button(spec[1], "Tab")
		var id: String = spec[0]
		b.pressed.connect(func(): _open_tab(id))
		nav.add_child(b)
		_tabs[id] = b
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav.add_child(fill)
	var quit := _button("Quit", "Tab")
	quit.pressed.connect(func(): get_tree().quit())
	nav.add_child(quit)
	var vsep := ColorRect.new()
	vsep.color = Color(TEXT, 0.1)
	vsep.custom_minimum_size = Vector2(2, 0)
	body.add_child(vsep)
	var pm := MarginContainer.new()
	pm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pm.add_theme_constant_override("margin_left", 24)
	pm.add_theme_constant_override("margin_top", 22)
	body.add_child(pm)
	_page_holder = MarginContainer.new()
	_page_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_holder.clip_contents = true
	pm.add_child(_page_holder)


func _open_tab(id: String, with_sound: bool = true) -> void:
	if id == _tab:
		return
	_tab = id
	for k in _tabs:
		_tabs[k].theme_type_variation = "TabOn" if k == id else "Tab"
	if with_sound:
		sfx.play("whoosh", -14.0, 1.6)
	if _page != null:
		var old := _page
		var tw := create_tween().set_parallel()
		tw.tween_property(old, "modulate:a", 0.0, 0.12)
		tw.tween_property(old, "position:x", -30.0, 0.12)
		tw.chain().tween_callback(old.queue_free)
		old.top_level = false
	match id:
		"jobs": _page = _page_jobs()
		"online": _page = _page_online()
		"settings": _page = _page_settings()
		"trophies": _page = _page_trophies()
	_page_holder.add_child(_page)
	_page.modulate.a = 0.0
	_page.position.x = 40.0
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(_page, "modulate:a", 1.0, 0.22).set_delay(0.06)
	tw2.tween_property(_page, "position:x", 0.0, 0.3).set_delay(0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- pages

func _page_jobs() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(390, 0)
	row.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	_job_rows.clear()
	_job_rows.resize(Jobs.count())
	var shown := 0
	for i: int in Jobs.order():
		var j: Dictionary = Jobs.get_job(i)
		shown += 1
		var open := Career.unlocked(i)
		var b := _button("", "JobRow")
		b.custom_minimum_size = Vector2(0, 52)
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 14
		h.offset_right = -12
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var num := _label("%d" % shown, 16, MUTED if open else LOCK)
		num.custom_minimum_size = Vector2(28, 0)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(num)
		var nm := _label(j["title"] if open else j["title"], 18, TEXT if open else LOCK)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.clip_text = true
		h.add_child(nm)
		# boat, train and plane jobs say so
		var by: String = BY_TAG.get(String(j.get("transport", "")), "")
		if by != "":
			var tagl := _label(by, 13, Color("#2E86AB") if open else LOCK)
			tagl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			h.add_child(tagl)
		var st := Career.stars(i)
		var right := _label("★".repeat(st) + "☆".repeat(5 - st) if open else "needs %d★" % j["need"], 16, STAR if open else LOCK)
		right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(right)
		for c in h.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx := i
		b.pressed.connect(func(): _pick_job(idx))
		list.add_child(b)
		_job_rows[i] = b

	var card := PanelContainer.new()
	card.theme_type_variation = "Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10)
	card.add_child(_detail)
	if not Career.unlocked(Net.job_id):
		Net.job_id = 0
	_fill_detail(Net.job_id)
	_mark_rows(Net.job_id)
	return row


func _mark_rows(i: int) -> void:
	for k in _job_rows.size():
		_job_rows[k].theme_type_variation = "JobRowOn" if k == i else "JobRow"


func _pick_job(i: int) -> void:
	if not Career.unlocked(i):
		# locked: the row shakes, a dull bonk
		var b: Button = _job_rows[i]
		var x0 := b.position.x
		var tw := create_tween()
		for k in 4:
			tw.tween_property(b, "position:x", x0 + (8.0 if k % 2 == 0 else -8.0), 0.04)
		tw.tween_property(b, "position:x", x0, 0.04)
		sfx.play("bonk", -10.0, 1.4)
		_set_status("Locked: earn %d★ on earlier jobs first." % Jobs.get_job(i)["need"])
		return
	if i == Net.job_id:
		return
	Net.job_id = i
	_mark_rows(i)
	sfx.play("ding", -12.0, 1.0 + 0.04 * (i % 6))
	if main != null and main.has_method("hop"):
		main.hop()
	_fill_detail(i)
	_detail.modulate.a = 0.0
	_detail.position.y += 14.0
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(_detail, "modulate:a", 1.0, 0.2)
	tw2.tween_property(_detail, "position:y", _detail.position.y - 14.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _fill_detail(i: int) -> void:
	for c in _detail.get_children():
		c.queue_free()
	var j: Dictionary = Jobs.get_job(i)
	var tag := _label("JOB %d" % (Jobs.order().find(i) + 1), 15, ACCENT_DARK)
	_detail.add_child(tag)
	_detail.add_child(_label(j["title"], 40, TEXT, UI.title()))
	var who := _label("%s  ·  %s" % [j["client"], j["tag"]], 17, MUTED)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(who)
	var blurb := _label(j["blurb"], 20, TEXT)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(blurb)
	# cargo as little chips
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	_detail.add_child(flow)
	var counts := {}
	for key in j["items"]:
		counts[key] = counts.get(key, 0) + 1
	for key in counts:
		var nm: String = Jobs.CATALOG[key][0]
		flow.add_child(_chip(("%d× " % counts[key] if counts[key] > 1 else "") + nm, Color("#8A7F6E"), 15))
	var info := HFlowContainer.new()
	info.add_theme_constant_override("h_separation", 6)
	info.add_theme_constant_override("v_separation", 6)
	_detail.add_child(info)
	info.add_child(_chip("Time %d:%02d" % [int(j["par"]) / 60, int(j["par"]) % 60], ACCENT, 15))
	if j.has("transport"):
		info.add_child(_chip(BY_CHIP.get(String(j["transport"]), ""), Color("#2E86AB"), 15))
	for t in j["twists"]:
		info.add_child(_chip(TWIST_TEXT.get(t, t), Color("#D9534F") if t in ["rush", "fragile", "heavy"] else Color("#5B6B85"), 15))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(fill)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	_detail.add_child(bottom)
	var seg := HBoxContainer.new()
	seg.add_theme_constant_override("separation", 0)
	bottom.add_child(seg)
	var solo := _button("Solo", "SegOn" if not _host_mode else "Seg")
	var host := _button("Host online", "SegOn" if _host_mode else "Seg")
	solo.pressed.connect(func():
		_host_mode = false
		solo.theme_type_variation = "SegOn"
		host.theme_type_variation = "Seg")
	host.pressed.connect(func():
		_host_mode = true
		solo.theme_type_variation = "Seg"
		host.theme_type_variation = "SegOn")
	seg.add_child(solo)
	seg.add_child(host)
	var go := _button("Start job  ▶", "Primary")
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size = Vector2(0, 58)
	go.pressed.connect(func():
		sfx.play("honk", -8.0, 1.1)
		_set_status("Starting server..." if _host_mode else "Loading...")
		if main != null:
			if _host_mode:
				main.start_host()
			else:
				main.start_solo())
	bottom.add_child(go)
	_status = _label(message, 15, Color("#C0392B"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_status)


func _page_online() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(_label("Play online", 40, TEXT, UI.title()))
	var t := _label("Up to 4 movers. One of you hosts (pick the job on the Jobs tab and press \"Host online\"), the others join with the host's IP.", 18, MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(_label("Your name", 16, MUTED))
	var name_edit := LineEdit.new()
	name_edit.text = Net.player_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(420, 50)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_edit.text_changed.connect(func(s): Net.player_name = s.strip_edges() if s.strip_edges() != "" else "Mover")
	v.add_child(name_edit)
	v.add_child(_label("Host's IP", 16, MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var ip := LineEdit.new()
	ip.placeholder_text = "e.g. 192.168.1.20"
	ip.custom_minimum_size = Vector2(420, 50)
	h.add_child(ip)
	var jb := _button("Join  ▶", "Primary")
	jb.custom_minimum_size = Vector2(150, 50)
	h.add_child(jb)
	var host := _button("Host a game instead", "Seg")
	host.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	host.pressed.connect(func():
		_host_mode = true
		_open_tab("jobs"))
	v.add_child(host)
	_status = _label(message, 15, Color("#C0392B"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	jb.pressed.connect(func():
		if ip.text.strip_edges() == "":
			sfx.play("bonk", -10.0, 1.4)
			_set_status("Type the host's IP first.")
			return
		_set_status("Connecting to %s..." % ip.text)
		if main != null:
			main.join(ip.text.strip_edges()))
	var tip := _label("Same Wi-Fi works right away (port %d, UDP). Over the internet: port forwarding, or a free virtual LAN like Radmin VPN or ZeroTier." % Net.PORT, 15, MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip)
	return v


func _page_settings() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(_label("Settings", 40, TEXT, UI.title()))
	_slider(v, "Sound volume", Net.sfx_volume, func(x):
		Net.sfx_volume = x
		Net.apply_audio()
		sfx.play("clink", -14.0))
	_slider(v, "Music volume", Net.music_volume, func(x):
		Net.music_volume = x
		music.volume_db = _music_db())
	_slider(v, "Mouse sensitivity", inverse_lerp(0.0008, 0.006, Net.mouse_sensitivity), func(x):
		Net.mouse_sensitivity = lerpf(0.0008, 0.006, x))
	var fs := CheckButton.new()
	fs.text = "Fullscreen"
	fs.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fs.add_theme_color_override("font_color", TEXT)
	fs.add_theme_color_override("font_hover_color", TEXT)
	fs.add_theme_color_override("font_pressed_color", TEXT)
	fs.add_theme_font_size_override("font_size", 20)
	fs.toggled.connect(func(on):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		Net.save_settings())
	v.add_child(fs)
	# graphics quality: Low / Medium / High, the chosen one lit
	var gq := HBoxContainer.new()
	gq.add_theme_constant_override("separation", 8)
	var gl := _label("Graphics", 20, TEXT)
	gl.custom_minimum_size.x = 120
	gq.add_child(gl)
	var gbs: Array = []
	for qi in 3:
		var gb := _button(["Low", "Medium", "High"][qi], "SegOn" if Net.gfx == qi else "Seg")
		gq.add_child(gb)
		gbs.append(gb)
	for qi in 3:
		gbs[qi].pressed.connect(func():
			Net.gfx = qi
			for k in 3:
				gbs[k].theme_type_variation = "SegOn" if k == qi else "Seg"
			Net.save_settings()
			get_tree().call_group("world", "apply_gfx"))
	v.add_child(gq)
	var gh := _label("High: sunbeams, soft far shadows, thick grass (from the next job). Low runs on anything.", 14, MUTED)
	gh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(gh)
	var st := CheckButton.new()
	st.text = "Street chatter (what passers-by say, in bubbles)"
	st.button_pressed = Net.subtitles
	st.add_theme_color_override("font_color", TEXT)
	st.add_theme_color_override("font_hover_color", TEXT)
	st.add_theme_color_override("font_pressed_color", TEXT)
	st.add_theme_font_size_override("font_size", 20)
	st.toggled.connect(func(on):
		Net.subtitles = on
		Net.save_settings())
	v.add_child(st)
	var tut := _button("Show Dot's tips again", "Seg")
	tut.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tut.pressed.connect(func():
		Net.tutorial = {}
		Net.save_settings()
		tut.text = "Dot will explain everything again"
		sfx.play("clink", -12.0))
	v.add_child(tut)
	var reset := _button("Reset career progress", "Seg")
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var armed := [false]
	reset.pressed.connect(func():
		if not armed[0]:
			armed[0] = true
			reset.text = "Really? Click again to wipe all stars"
			sfx.play("bonk", -10.0)
			return
		Career.reset()
		reset.text = "Career wiped. Fresh start!"
		sfx.play("crash", -12.0))
	v.add_child(reset)
	return v


func _page_trophies() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(_label("Trophies", 40, TEXT, UI.title()))
	v.add_child(_label("%d of %d unlocked. Some for doing it right, most for doing it wrong." % [Achievements.count(), Achievements.LIST.size()], 17, MUTED))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	var dv = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	for id in Achievements.LIST:
		var got := Achievements.has(id)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _flat(Color.WHITE if got else PAPER2, 14, 3, STAR if got else Color(TEXT, 0.08)))
		var m := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			m.add_theme_constant_override("margin_" + side, 10)
		card.add_child(m)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		m.add_child(row)
		var icon := _label("★" if got else "?", 34, STAR if got else LOCK, dv)
		icon.custom_minimum_size = Vector2(40, 0)
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(icon)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		col.add_child(_label(Achievements.LIST[id][0], 21, TEXT if got else MUTED, UI.title()))
		col.add_child(_label(Achievements.LIST[id][1], 15, MUTED))
		card.mouse_entered.connect(func():
			if got:
				sfx.play("clink", -20.0, 1.4)
				var tw := create_tween()
				tw.tween_property(icon, "scale", Vector2(1.25, 1.25), 0.08)
				tw.tween_property(icon, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK))
		icon.pivot_offset = Vector2(20, 22)
		grid.add_child(card)
	return v


func _slider(parent: Node, text: String, value: float, cb: Callable) -> void:
	parent.add_child(_label(text, 17, MUTED))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = value
	s.custom_minimum_size = Vector2(460, 28)
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	s.value_changed.connect(cb)
	s.drag_ended.connect(func(_c): Net.save_settings())
	parent.add_child(s)


# ---------------------------------------------------------------- widgets

func _set_status(t: String) -> void:
	message = t
	if _status != null and is_instance_valid(_status):
		_status.text = t


func _label(text: String, size: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


func _chip(text: String, col: Color, size: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	var l := _label(text, size, Color.WHITE)
	p.add_child(l)
	return p


## Every button reacts: grows a little and ticks on hover, squashes when pressed.
func _button(text: String, variation: String) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		sfx.play("step", -16.0, 2.2)
		create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func():
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.button_down.connect(func():
		sfx.play("grab", -10.0, 1.3)
		create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.05))
	b.button_up.connect(func():
		create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	return b


func _flat(fill: Color, radius: int = 12, border: int = 0, border_col: Color = Color.TRANSPARENT) -> StyleBoxFlat:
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


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = UI.bold()
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_constant("outline_size", "Label", 0)
	var win := _flat(PAPER, 22)
	win.shadow_color = Color(0, 0, 0, 0.35)
	win.shadow_size = 28
	win.shadow_offset = Vector2(0, 10)
	win.set_content_margin_all(26)
	t.set_type_variation("MenuWindow", "PanelContainer")
	t.set_stylebox("panel", "MenuWindow", win)
	t.set_type_variation("Card", "PanelContainer")
	var card := _flat(Color.WHITE, 16, 2, Color(TEXT, 0.08))
	card.set_content_margin_all(24)
	t.set_stylebox("panel", "Card", card)
	# base button
	t.set_stylebox("normal", "Button", _flat(PAPER2, 12))
	t.set_stylebox("hover", "Button", _flat(PAPER2.darkened(0.05), 12))
	t.set_stylebox("pressed", "Button", _flat(PAPER2.darkened(0.1), 12))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _flat(PAPER2, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "Button", TEXT)
	t.set_font_size("font_size", "Button", 20)
	# tabs
	t.set_type_variation("Tab", "Button")
	var tab := _flat(Color.TRANSPARENT, 12)
	tab.content_margin_left = 20
	t.set_stylebox("normal", "Tab", tab)
	var tabh := _flat(PAPER2, 12)
	tabh.content_margin_left = 20
	t.set_stylebox("hover", "Tab", tabh)
	t.set_stylebox("pressed", "Tab", tabh)
	t.set_constant("h_separation", "Tab", 8)
	t.set_font_size("font_size", "Tab", 22)
	t.set_type_variation("TabOn", "Button")
	var on := _flat(TEXT, 12)
	on.content_margin_left = 20
	for st in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "TabOn", on)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "TabOn", Color.WHITE)
	t.set_font_size("font_size", "TabOn", 22)
	# job rows
	t.set_type_variation("JobRow", "Button")
	t.set_stylebox("normal", "JobRow", _flat(Color.WHITE, 10, 2, Color(TEXT, 0.06)))
	t.set_stylebox("hover", "JobRow", _flat(Color.WHITE, 10, 2, ACCENT))
	t.set_stylebox("pressed", "JobRow", _flat(Color.WHITE, 10, 2, ACCENT))
	t.set_type_variation("JobRowOn", "Button")
	for st in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "JobRowOn", _flat(Color("#E3F5F2"), 10, 3, ACCENT))
	# segmented solo / host
	t.set_type_variation("Seg", "Button")
	t.set_stylebox("normal", "Seg", _flat(PAPER2, 10))
	t.set_stylebox("hover", "Seg", _flat(PAPER2.darkened(0.06), 10))
	t.set_stylebox("pressed", "Seg", _flat(PAPER2.darkened(0.1), 10))
	t.set_font_size("font_size", "Seg", 18)
	t.set_type_variation("SegOn", "Button")
	for st in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "SegOn", _flat(TEXT, 10))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "SegOn", Color.WHITE)
	t.set_font_size("font_size", "SegOn", 18)
	# the big green-blue go button
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", _flat(ACCENT, 12))
	t.set_stylebox("hover", "Primary", _flat(ACCENT.lightened(0.1), 12))
	t.set_stylebox("pressed", "Primary", _flat(ACCENT_DARK, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "Primary", Color.WHITE)
	t.set_font("font", "Primary", UI.title())
	t.set_font_size("font_size", "Primary", 26)
	# inputs
	t.set_stylebox("normal", "LineEdit", _flat(Color.WHITE, 10, 2, Color(TEXT, 0.12)))
	t.set_stylebox("focus", "LineEdit", _flat(Color.WHITE, 10, 2, ACCENT))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.35))
	var track := _flat(PAPER2.darkened(0.08), 6)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", _flat(ACCENT, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", _flat(ACCENT, 6))
	return t
