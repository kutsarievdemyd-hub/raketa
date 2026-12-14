## Shared look of the interface: fonts, colours and the rounded "sticker" theme.
## Fonts: Lilita One (titles) and Fredoka (everything else), both SIL OFL.
extends RefCounted

const INK := Color("#1B1F3B")
const CREAM := Color("#FFF6E5")
const ORANGE := Color("#FF7A1A")
const YELLOW := Color("#FFD23F")
const GREEN := Color("#3DDC84")
const RED := Color("#FF4757")
const PURPLE := Color("#8E6BFF")
const PINK := Color("#FF8FC7")
const BLUE := Color("#3FA9F5")
const TEAL := Color("#21C7A8")

static var _title: Font
static var _body: Font
static var _bold: Font
static var _theme: Theme


static func title() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/LilitaOne-Regular.ttf")
	return _title


static func _fredoka(weight: int) -> Font:
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Fredoka-Variable.ttf")
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return fv


static func body() -> Font:
	if _body == null:
		_body = _fredoka(500)
	return _body


static func bold() -> Font:
	if _bold == null:
		_bold = _fredoka(650)
	return _bold


static func card(fill: Color, radius: int = 18, border: int = 4, shadow: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = INK
	sb.shadow_color = Color(INK, 0.55)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, shadow)
	if shadow > 0:
		sb.shadow_size = 1
	sb.anti_aliasing = true
	sb.corner_detail = 10
	return sb


## The theme used by every Control (menus, pause screen).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = bold()
	t.default_font_size = 20
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 6)
	var normal := card(ORANGE, 14, 4, 5)
	normal.set_content_margin_all(10)
	var hover := card(YELLOW, 14, 4, 5)
	hover.set_content_margin_all(10)
	var pressed := card(Color("#E85D00"), 14, 4, 1)
	pressed.set_content_margin_all(10)
	pressed.content_margin_top = 14
	var disabled := card(Color("#8A8FA3"), 14, 4, 2)
	disabled.set_content_margin_all(10)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", CREAM)
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 6)
	t.set_font("font", "Button", title())
	t.set_font_size("font_size", "Button", 24)
	var le := card(CREAM, 12, 4, 0)
	le.set_content_margin_all(10)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", ORANGE)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.45))
	var panel := card(Color("#2B2F5C"), 24, 5, 10)
	panel.set_content_margin_all(26)
	t.set_stylebox("panel", "PanelContainer", panel)
	var track := card(Color("#14172E"), 8, 3, 0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	var grab := card(YELLOW, 8, 3, 0)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	_theme = t
	return t
