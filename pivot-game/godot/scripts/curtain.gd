## The card over the screen while a town gets built: a picture from the town, what's being loaded,
## a word of advice, and the truck on its way to the client along the bottom: when it's there, so
## are you. Net owns it (it outlives the world and the menu): `await Net.curtain("Moving Day")`
## puts it up, Net.step(0.4) says how far the town has got, Net.lift_curtain() takes it away.
## No frames go by while a town is being built: what moves here are the transforms and the colours
## of things that have been drawn already, which the renderer takes straight away (Net.step).
extends CanvasLayer

const UI = preload("res://scripts/ui.gd")

const TIPS := [
	"Hold the left mouse button to carry something. Right mouse button: throw it. Karen will remember.",
	"F straps a load down in the truck. Taped, strapped, prayed over: pick at least two.",
	"The roll of the mouse wheel brings what you're holding closer, or puts it further away.",
	"V changes the camera when you drive. The view of the damage is better from outside.",
	"Speed bumps are not a suggestion. Ask the vase.",
	"Free roam: walk up to any car and press E. The driver will want a word.",
	"Two movers lift a couch better than one. Four movers argue better than two.",
	"The elevator is out of order. It has been since 1998.",
	"Tight corner on the stairs? Turn the couch on its side. You know the word.",
	"G hands over whatever is already in the drop-off zone.",
	"A truck on its side goes back on its wheels with E. We don't talk about it.",
	"Brake early. The piano doesn't.",
	"The boat, the train and the plane all have cargo doors. They open when you stop.",
	"Bananas are slippery. This has cost the company more than fuel.",
	"Q whistles. It doesn't help, but it feels like leadership.",
	"Driving through a shop is faster. It's also itemised on the bill.",
	"P takes a photo. Insurance likes photos.",
	"C changes seats. Nobody has to know who was driving.",
	"A car that smokes is a warning. A car that burns is a deadline.",
]

## What's going on, from this far on.
const DOING := [[0.0, "Unrolling the streets"], [0.06, "Putting up the houses"], [0.26, "Filling the sea"], [0.36, "Hanging the doors (some of them straight)"],
	[0.5, "Hiding the good vases"], [0.62, "Watering the lawns"], [0.78, "Waking up the traffic"], [0.86, "Measuring the staircase. Again"],
	[0.9, "Loading the truck"], [0.95, "Wiping the windows"]]

const BACK := Color("#1E2A3A")       # (the same as the window's colour before the game has drawn anything)
const TAPE := Color("#FFF6E5")
const TAPE_RED := Color("#D9413A")
const GOLD := Color("#FFC93C")
const ROAD := 74.0                   # how high the road along the bottom is
const TRUCK := 250.0                 # how long the truck is on it
const FRONT_R := 0.42                # (m) the wheel in the picture
const WORDS := 208.0                 # and how high above it the words are (the truck goes by below)
const PICS := "res://assets/ui/load"

static var _logo: Texture2D
static var _last_tip := -1
static var _last_pic := -1

var _card: Control
var _pic: TextureRect
var _words: Control
var _truck: Node2D
var _body: Sprite2D
var _wheels: Array = []
var _client: Sprite2D
var _glad: Sprite2D
var _says: Array = []
var _title := ""
var _tip := ""
var _k := 0.0            # how far along the road the truck is
var _to := 0.0           # how far it may go
var _going := false      # it's being taken away
var _t := 0.0


func _init() -> void:
	layer = 119
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # (no ticks go by while a town is built)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.clip_contents = true
	_card.draw.connect(func(): _card.draw_rect(Rect2(Vector2.ZERO, _card.size), BACK))
	add_child(_card)
	_pic = TextureRect.new()
	_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_card.add_child(_pic)
	_words = Control.new()
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.draw.connect(_paint)
	_card.add_child(_words)
	for e in DOING:
		var l := Label.new()
		l.text = e[1] + "..."
		l.add_theme_font_override("font", UI.bold())
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color(TAPE, 0.78))
		l.self_modulate.a = 0.0
		_card.add_child(l)
		_says.append(l)
	_client = _sprite("client", 0.42)
	_glad = _sprite("client_yes", 0.42)
	_glad.self_modulate.a = 0.0
	_truck = Node2D.new()
	_card.add_child(_truck)
	_body = _sprite("truck", 0.36, _truck)
	for z in [-3.2, 0.55, 1.55]:      # (as in the model's notes: where they are, how big)
		var w := _sprite("wheel", 1.0, _truck)
		w.set_meta("z", z)
		w.set_meta("r", FRONT_R if z < 0.0 else 0.36)
		_wheels.append(w)
	_card.resized.connect(_lay)
	visible = false


func _sprite(file: String, k: float, under: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/ui/card/%s.png" % file)
	s.scale = Vector2(k, k)
	(under if under != null else _card).add_child(s)
	return s


func up(title: String) -> void:
	var i := randi() % TIPS.size()
	if i == _last_tip:
		i = (i + 1) % TIPS.size()
	_last_tip = i
	_title = title
	_tip = TIPS[i]
	_pick_picture()
	_card.modulate.a = 1.0
	_k = 0.0
	_to = 0.0
	_t = 0.0
	_going = false
	_glad.self_modulate.a = 0.0
	_client.self_modulate.a = 1.0
	visible = true
	_lay()
	_words.queue_redraw()


func _pick_picture() -> void:
	var files: Array = []
	if DirAccess.dir_exists_absolute(PICS) or ResourceLoader.exists(PICS + "/1.jpg"):
		var n := 1
		while ResourceLoader.exists("%s/%d.jpg" % [PICS, n]):
			files.append("%s/%d.jpg" % [PICS, n])
			n += 1
	if files.is_empty():
		_pic.texture = null
		return
	var i := randi() % files.size()
	if i == _last_pic:
		i = (i + 1) % files.size()
	_last_pic = i
	_pic.texture = load(files[i])


# ------------------------------------------------------------------ on the way

## How far the town has got (0..1). Works without a frame going by.
func at(k: float) -> void:
	_to = maxf(_to, k)
	_k = lerpf(_k, _to, 0.5)
	_move()


## All there: the truck pulls up. True once it has.
func arrived() -> bool:
	_to = 1.0
	return _k > 0.995


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_k = move_toward(_k, _to, delta * maxf(0.25, (_to - _k) * 6.0))
	_move()


func _move() -> void:
	var w := _card.size.x
	var from := TRUCK * 0.62
	var to := w - 350.0
	var x := lerpf(from, to, _k)
	var gone := x - from
	_truck.position = Vector2(x, _card.size.y - ROAD * 0.4 + sin(gone * 0.06) * 0.7)
	_body.position.y = -2.75 * _metre() + sin(gone * 0.11) * 1.1
	for s in _wheels:
		s.rotation = gone / (float(s.get_meta("r")) * _metre())
	# (the picture creeps closer all the while)
	_pic.scale = Vector2.ONE * (1.03 + 0.05 * _k)
	var now := 0
	for i in DOING.size():
		if _k >= DOING[i][0]:
			now = i
	for i in _says.size():
		_says[i].self_modulate.a = 1.0 if i == now else 0.0
	if _k > 0.99 and _glad.self_modulate.a == 0.0:
		_glad.self_modulate.a = 1.0
		_client.self_modulate.a = 0.0


func _metre() -> float:
	return TRUCK / 8.35      # (the truck's a bit over eight metres long)


## Where everything goes, for this size of window.
func _lay() -> void:
	var sz := _card.size
	_pic.pivot_offset = sz * Vector2(0.5, 0.42)
	var m := _metre()
	# (the truck's picture: 5.8 m from top to bottom, its middle at 2.75 m; a wheel's: 1.12 m)
	var k := 5.8 * m / _body.texture.get_height()
	_body.scale = Vector2(k, k)
	_body.position = Vector2(0, -2.75 * m)
	for s in _wheels:
		var r: float = s.get_meta("r")
		var wk: float = 1.12 * m / s.texture.get_height() * r / FRONT_R
		s.scale = Vector2(wk, wk)
		s.position = Vector2(-float(s.get_meta("z")) * m, -r * m)
	# (the client's: 2.25 m, its middle at 1.05 m)
	for s in [_client, _glad]:
		var ck: float = 2.25 * m * 1.55 / s.texture.get_height()
		s.scale = Vector2(ck, ck)
		s.position = Vector2(sz.x - 120.0, sz.y - ROAD - 1.05 * m * 1.55 + 10.0)
	for l in _says:
		l.position = Vector2(60.0, sz.y - ROAD - WORDS - 86.0)
	_words.queue_redraw()
	_move()


func fade() -> void:
	if not visible or _going:
		return
	_going = true
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_card, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): visible = false)


# ------------------------------------------------------------------ what doesn't move

func _paint() -> void:
	var sz := _words.size
	var c := _words
	# dark towards the words, at the top and at the bottom
	if _pic.texture != null:
		_veil(sz)
	else:
		_tape(Vector2(sz.x * 0.5, sz.y * 0.42), -0.055, "FRAGILE", 52.0)
	if _logo == null:
		_logo = load("res://assets/ui/logo.png")
	var h := 168.0
	c.draw_texture_rect(_logo, Rect2(44, 26, h * _logo.get_width() / _logo.get_height(), h), false)
	# what it is
	var font := UI.title()
	var y := sz.y - ROAD - WORDS
	c.draw_string(font, Vector2(60, y + 3), _title if _title != "" else "Fragile Movers", HORIZONTAL_ALIGNMENT_LEFT, sz.x * 0.6, 58, Color(0, 0, 0, 0.35))
	c.draw_string(font, Vector2(60, y), _title if _title != "" else "Fragile Movers", HORIZONTAL_ALIGNMENT_LEFT, sz.x * 0.6, 58, TAPE)
	# the advice, wrapped to a comfortable width
	var tw := minf(sz.x * 0.42, 620.0)
	var tx := 60.0
	var ty := y + 34.0
	c.draw_multiline_string(UI.body(), Vector2(tx, ty), _tip, HORIZONTAL_ALIGNMENT_LEFT, maxf(tw, sz.x - 460.0), 20, 2, Color(TAPE, 0.86))
	# the road, with its kerb
	var top := sz.y - ROAD
	c.draw_rect(Rect2(0, top, sz.x, ROAD), Color("#33363D"))
	c.draw_rect(Rect2(0, top, sz.x, 9), Color("#B9B4A8"))
	c.draw_rect(Rect2(0, top + 9, sz.x, 3), Color("#7E7A72"))
	var x := -20.0
	while x < sz.x:
		c.draw_rect(Rect2(x, sz.y - ROAD * 0.24, 44, 5), Color("#F2EEE3", 0.8))
		x += 88.0


## Dark behind the logo and the words, and down towards the road; the rest of the picture stays as
## it is. (In a fine mesh: a soft edge in both directions.)
func _veil(sz: Vector2) -> void:
	var nx := 24
	var ny := 24
	var dark := func(ix: int, iy: int) -> Color:
		var x := float(ix) / nx
		var y := float(iy) / ny
		var words := (1.0 - smoothstep(0.16, 0.60, x)) * smoothstep(0.40, 0.60, y) * 0.86
		var logo := (1.0 - smoothstep(0.05, 0.34, x)) * (1.0 - smoothstep(0.10, 0.34, y)) * 0.6
		var road := smoothstep(0.70, 0.96, y) * 0.8
		return Color(BACK, maxf(words, maxf(logo, road)))
	for iy in ny:
		for ix in nx:
			var a := Vector2(sz.x * ix / nx, sz.y * iy / ny)
			var b := Vector2(sz.x * (ix + 1) / nx, sz.y * (iy + 1) / ny)
			_words.draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
				PackedColorArray([dark.call(ix, iy), dark.call(ix + 1, iy), dark.call(ix + 1, iy + 1), dark.call(ix, iy + 1)]))


## A strip of printed parcel tape right across the screen.
func _tape(at_: Vector2, tilt: float, words: String, high: float) -> void:
	var c := _words
	var long := c.size.x * 1.2
	var bold := UI.title()
	var fs := int(high * 0.62)
	c.draw_set_transform(at_, tilt)
	c.draw_rect(Rect2(-long * 0.5, -high * 0.5 + 5.0, long, high), Color(0, 0, 0, 0.25))
	c.draw_rect(Rect2(-long * 0.5, -high * 0.5, long, high), TAPE)
	# (its edges again as smooth lines: a tilted rectangle has steps)
	for y in [-high * 0.5, high * 0.5]:
		c.draw_line(Vector2(-long * 0.5, y), Vector2(long * 0.5, y), TAPE, 1.5, true)
	for y in [-high * 0.5 + 5.0, high * 0.5 - 5.0]:
		c.draw_line(Vector2(-long * 0.5, y), Vector2(long * 0.5, y), TAPE_RED, 2.5, true)
	var ww := bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var step := ww + high * 1.5
	var base := (bold.get_ascent(fs) - bold.get_descent(fs)) * 0.5
	var n := int(long / step) + 2
	for i in range(-n / 2, n / 2 + 1):
		var x := i * step
		c.draw_string(bold, Vector2(x - ww * 0.5, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TAPE_RED)
		# (an arrow that says which way is up, between the words)
		var a := Vector2(x + step * 0.5, 0)
		var k := high * 0.26
		c.draw_colored_polygon(PackedVector2Array([a + Vector2(-k, 0), a + Vector2(0, -k * 1.1), a + Vector2(k, 0)]), TAPE_RED)
		c.draw_rect(Rect2(a + Vector2(-k * 0.38, -0.5), Vector2(k * 0.76, k * 1.05)), TAPE_RED)
	c.draw_set_transform(Vector2.ZERO, 0.0)
