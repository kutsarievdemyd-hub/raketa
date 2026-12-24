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
		_title.fallbacks = [load("res://assets/fonts/DejaVuSans-Bold.ttf")]
	return _title


static func _fredoka(weight: int) -> Font:
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Fredoka-Variable.ttf")
	fv.fallbacks = [load("res://assets/fonts/DejaVuSans-Bold.ttf")]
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


static var _label_font: Font

## The same bold Fredoka for signs and name tags out in the world, drawn from a multi-channel
## distance field: it stays crisp however close you walk up to it. (The wide pixel range leaves
## room for the thick outlines the signs use.)
static func label_font() -> Font:
	if _label_font == null:
		var base: FontFile = (load("res://assets/fonts/Fredoka-Variable.ttf") as FontFile).duplicate()
		base.multichannel_signed_distance_field = true
		base.msdf_pixel_range = 32
		base.msdf_size = 64
		base.generate_mipmaps = true
		var fv := FontVariation.new()
		fv.base_font = base
		fv.fallbacks = [load("res://assets/fonts/DejaVuSans-Bold.ttf")]
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 650}
		_label_font = fv
	return _label_font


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


const SLATE := Color("#1E2630")
const ACCENT := Color("#2BB3A3")


static func flat(fill: Color, radius: int = 10, border: int = 0, border_col: Color = Color(1, 1, 1, 0.1)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_col
	sb.anti_aliasing = true
	sb.corner_detail = 8
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## The theme used by every Control (menus, pause screen): dark glass, white text, one accent.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = bold()
	t.default_font_size = 20
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_constant("outline_size", "Label", 0)
	t.set_stylebox("normal", "Button", flat(Color(0.08, 0.11, 0.15, 0.82), 10, 1))
	t.set_stylebox("hover", "Button", flat(ACCENT, 10, 1, ACCENT.lightened(0.2)))
	t.set_stylebox("pressed", "Button", flat(ACCENT.darkened(0.2), 10, 1, ACCENT))
	t.set_stylebox("hover_pressed", "Button", flat(ACCENT.darkened(0.1), 10, 1, ACCENT))
	t.set_stylebox("disabled", "Button", flat(Color(0.08, 0.11, 0.15, 0.45), 10, 0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_constant("outline_size", "Button", 0)
	t.set_font("font", "Button", bold())
	t.set_font_size("font_size", "Button", 24)
	# job cards on the board: smaller text, left aligned, stay lit when chosen
	t.set_type_variation("JobCard", "Button")
	t.set_font_size("font_size", "JobCard", 17)
	t.set_stylebox("normal", "JobCard", flat(Color(1, 1, 1, 0.06), 10, 1))
	t.set_stylebox("pressed", "JobCard", flat(ACCENT, 10, 2, Color.WHITE))
	t.set_stylebox("hover_pressed", "JobCard", flat(ACCENT, 10, 2, Color.WHITE))
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", flat(ACCENT, 10, 1, ACCENT.lightened(0.2)))
	t.set_stylebox("hover", "Primary", flat(ACCENT.lightened(0.15), 10, 2, Color.WHITE))
	var le := flat(Color(1, 1, 1, 0.08), 10, 1)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", flat(Color(1, 1, 1, 0.12), 10, 1, ACCENT))
	t.set_color("font_color", "LineEdit", Color.WHITE)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.4))
	var panel := flat(Color(0.06, 0.08, 0.11, 0.84), 16, 1)
	panel.set_content_margin_all(24)
	t.set_stylebox("panel", "PanelContainer", panel)
	var track := flat(Color(1, 1, 1, 0.12), 6, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	var grab := flat(ACCENT, 6, 0)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	_theme = t
	return t
