## What the town's surfaces look like: every texture is a layer of the same two arrays (colours,
## and bumps with roughness), so that a wall, a road and a painted railing can all be drawn with one
## material, in one go. tools/town_layers.py and town_bake.gd make the arrays out of the jpgs.
extends RefCounted

const LAYERS := ["asphalt", "brick", "cardboard", "carpet", "concrete", "fabric", "glass", "grass", "metal", "paving",
	"plaster", "shingles", "siding", "stone", "stucco", "tiles", "wallpaper", "wood", "rug", "bathtile", "parquet",
	"marble", "checker", "sand", "rock", "snow", "litter", "dirt", "gravel", "basalt", "cobble", "planks", "ice", "thatch", "bark"]
const PLAIN := 255          # (no texture: just a colour)
const GLOWS := 254          # (nor this: a lamp, of that colour)
const LAMP := "LampGlow"    # (the ones that are on at night only)
const DIR := "res://assets/textures/"

static var _skins: Texture2DArray
static var _reliefs: Texture2DArray
static var _grunge: Texture2D
static var _town: Dictionary = {}     # cull mode -> the material of everything that's merged


static func layer(tex: String) -> int:
	var i := LAYERS.find(tex)
	return i if i >= 0 else PLAIN


## Gives `m` (a material of town.gdshader or surface.gdshader) the textures.
static func outfit(m: ShaderMaterial) -> void:
	if _skins == null:
		_skins = _stack("skin", "albedo")
		_reliefs = _stack("relief", "normal")
		_grunge = load(DIR + "grunge.png")
	m.set_shader_parameter("skins", _skins)
	m.set_shader_parameter("reliefs", _reliefs)
	m.set_shader_parameter("grunge", _grunge)


static func _stack(kind: String, file: String) -> Texture2DArray:
	var path := DIR + "town_%ss.res" % kind
	if ResourceLoader.exists(path):
		var of: Array[Image] = []
		of.assign(ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE).get_meta("layers"))
		var stack := Texture2DArray.new()
		stack.create_from_images(of)
		return stack
	# a fresh copy of the project, before anybody ran the tools: the jpgs will do
	push_warning("%s isn't there (tools/town_layers.py, town_bake.gd): made from the jpgs" % path)
	var all: Array[Image] = []
	for tex in LAYERS:
		var im := Image.load_from_file(ProjectSettings.globalize_path(DIR + "%s_%s.jpg" % [tex, file]))
		im.convert(Image.FORMAT_RGB8)
		im.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps()
		im.compress(Image.COMPRESS_S3TC)
		all.append(im)
	var arr := Texture2DArray.new()
	arr.create_from_images(all)
	return arr


## The material of the town's merged meshes: everything about a piece is in its vertices.
static func town(two_sided: bool) -> ShaderMaterial:
	if not _town.has(two_sided):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/town_thin.gdshader" if two_sided else "res://shaders/town.gdshader")
		outfit(m)
		m.set_meta("town", true)
		_town[two_sided] = m
	return _town[two_sided]


## How a piece of material `m` goes into a merged mesh: [colour (its alpha: how rough), the other
## four bytes, both sides?, its own uv?], or nothing if it can't: glass, lamps, leaves, pictures.
static var _codes: Dictionary = {}

static func code(m: Material) -> Array:
	if m == null:
		return []
	if m.has_meta("town"):
		return [null, 0, m == _town.get(true), false]     # (it's in its vertices already)
	var id := m.get_instance_id()
	if not _codes.has(id):
		_codes[id] = _code(m)
	return _codes[id]


static var with_lamps := false      # (tools/prop_bake.gd: what glows goes in with the rest)

static func _code(m: Material) -> Array:
	if m is ShaderMaterial:
		if not m.has_meta("tex") or m.has_meta("rides"):
			return []
		var t: Color = m.get_meta("tint")
		t.a = float(m.get_meta("rough", 1.0))
		return [t, _pack(layer(m.get_meta("tex")) + (64 if m.has_meta("slabs") else 0), m.get_meta("tile"), m.get_meta("metal"), m.get_meta("shine"), m.get_meta("grime"), m.has_meta("own_uv")),
			m.has_meta("thin"), m.has_meta("own_uv")]
	var b := m as BaseMaterial3D
	if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL \
			or b.emission_enabled and not (with_lamps and b.emission_texture == null) or b.next_pass != null or b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
			or b.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED or b.clearcoat_enabled or b.rim_enabled or b.vertex_color_use_as_albedo \
			or b.albedo_texture != null or b.normal_texture != null or b.roughness_texture != null or b.metallic_texture != null \
			or b.grow or b.no_depth_test or b.cull_mode == BaseMaterial3D.CULL_FRONT:
		return []
	var c := b.emission if b.emission_enabled else b.albedo_color
	c.a = b.roughness
	if b.emission_enabled:
		return [c, GLOWS | clampi(roundi(b.emission_energy_multiplier * 16.0), 1, 255) << 8 | (0xF0 if b.resource_name == LAMP else 0) << 16,
			b.cull_mode == BaseMaterial3D.CULL_DISABLED, false]
	return [c, _pack(PLAIN, 1.0, b.metallic, b.metallic_specular, 0.35, false), b.cull_mode == BaseMaterial3D.CULL_DISABLED, false]


## (as town.gdshader reads it: which layer, how many sixteenths of a metre a repeat is long, how
## metallic and how shiny in half a byte each, how dirty and whether it has a uv of its own)
static func _pack(l: int, tile: float, metal: float, shine: float, grime: float, own_uv: bool) -> int:
	return l | clampi(roundi(tile * 16.0), 1, 255) << 8 | (clampi(roundi(metal * 15.0), 0, 15) << 4 | clampi(roundi(shine * 14.0), 0, 15)) << 16 \
		| (clampi(roundi(grime * 127.0), 0, 127) | (128 if own_uv else 0)) << 24
