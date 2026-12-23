## The card over the screen while a town gets built: the logo between two strips of parcel tape,
## what's being loaded, and a word of advice. Net owns it (it outlives the world and the menu):
## `await Net.curtain("Moving Day")` puts it up, Net.lift_curtain() takes it away again.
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
]

const BACK := Color("#1E2A3A")       # (the same as the window's colour before the game has drawn anything)
const TAPE := Color("#FFF6E5")
const TAPE_RED := Color("#D9413A")

static var _logo: Texture2D
static var _last_tip := -1

var _card: Control
var _title := ""
var _tip := ""


func _init() -> void:
	layer = 119


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.draw.connect(_paint)
	add_child(_card)
	visible = false


func up(title: String) -> void:
	if _logo == null:
		_logo = load("res://assets/ui/logo.png")
	var i := randi() % TIPS.size()
	if i == _last_tip:
		i = (i + 1) % TIPS.size()
	_last_tip = i
	_title = title
	_tip = TIPS[i]
	_card.modulate.a = 1.0
	visible = true
	_card.queue_redraw()


func fade() -> void:
	if not visible:
		return
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_card, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): visible = false)


func _paint() -> void:
	var sz := _card.size
	_card.draw_rect(Rect2(Vector2.ZERO, sz), BACK)
	_tape(Vector2(sz.x * 0.5, sz.y * 0.12), -0.055, "FRAGILE", 52.0)
	_tape(Vector2(sz.x * 0.5, sz.y * 0.9), 0.035, "THIS SIDE UP", 52.0)
	# the logo
	var ts := _logo.get_size()
	var h := minf(sz.y * 0.44, sz.x * 0.5 * ts.y / ts.x)
	var w := h * ts.x / ts.y
	var top := sz.y * 0.2
	_card.draw_texture_rect(_logo, Rect2(sz.x * 0.5 - w * 0.5, top, w, h), false)
	var y := top + h + 50.0
	var font := UI.title()
	_card.draw_string(font, Vector2(0, y), _title if _title != "" else "Loading...", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 38, TAPE)
	if _title != "":
		y += 28.0
		_card.draw_string(UI.bold(), Vector2(0, y), "loading...", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 18, Color(TAPE, 0.6))
	# the advice, wrapped to a comfortable width
	var fsize := 20
	var tw := minf(sz.x - 80.0, 760.0)
	_card.draw_multiline_string(UI.body(), Vector2(sz.x * 0.5 - tw * 0.5, y + 46.0), _tip, HORIZONTAL_ALIGNMENT_CENTER, tw, fsize, 2, Color(TAPE, 0.85))


## A strip of printed parcel tape right across the screen.
func _tape(at: Vector2, tilt: float, words: String, high: float) -> void:
	var long := _card.size.x * 1.2
	var bold := UI.title()
	var fs := int(high * 0.62)
	_card.draw_set_transform(at, tilt)
	_card.draw_rect(Rect2(-long * 0.5, -high * 0.5 + 5.0, long, high), Color(0, 0, 0, 0.25))
	_card.draw_rect(Rect2(-long * 0.5, -high * 0.5, long, high), TAPE)
	# (its edges again as smooth lines: a tilted rectangle has steps)
	for y in [-high * 0.5, high * 0.5]:
		_card.draw_line(Vector2(-long * 0.5, y), Vector2(long * 0.5, y), TAPE, 1.5, true)
	for y in [-high * 0.5 + 5.0, high * 0.5 - 5.0]:
		_card.draw_line(Vector2(-long * 0.5, y), Vector2(long * 0.5, y), TAPE_RED, 2.5, true)
	var ww := bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var step := ww + high * 1.5
	var base := (bold.get_ascent(fs) - bold.get_descent(fs)) * 0.5
	var n := int(long / step) + 2
	for i in range(-n / 2, n / 2 + 1):
		var x := i * step
		_card.draw_string(bold, Vector2(x - ww * 0.5, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TAPE_RED)
		# (an arrow that says which way is up, between the words)
		var a := Vector2(x + step * 0.5, 0)
		var k := high * 0.26
		_card.draw_colored_polygon(PackedVector2Array([a + Vector2(-k, 0), a + Vector2(0, -k * 1.1), a + Vector2(k, 0)]), TAPE_RED)
		_card.draw_rect(Rect2(a + Vector2(-k * 0.38, -0.5), Vector2(k * 0.76, k * 1.05)), TAPE_RED)
	_card.draw_set_transform(Vector2.ZERO, 0.0)
