## The sky over the town and the light that comes from it: a clear day, a golden evening, a night
## with a moon. (What it looks like is worked out in tools/make_sky.py and shaders/sky.gdshader.)
extends RefCounted

const SHADER := preload("res://shaders/sky.gdshader")
const DIR := "res://assets/sky/"

const KINDS := {
	"day": {
		"turn": Vector3(-32.0, 145.0, 0.0), "sun": Color("#FFE2BC"), "strength": 2.7,
		"sunlit": Vector3(1.02, 0.94, 0.83), "shade": Vector3(0.30, 0.39, 0.55), "disc": Vector3(1.0, 0.9, 0.74),
		"ground": Vector3(0.24, 0.225, 0.20), "ambient": 0.54, "blue": 0.44, "tint": Color("#FFECDA"), "exposure": 1.12,
		"glow": 0.6, "bloom": 0.02, "glow_from": 1.6, "fog": Color("#C9DDF4"), "haze": 0.00042, "daylight": 1.0,
	},
	"gold": {
		"turn": Vector3(-14.0, 145.0, 0.0), "sun": Color("#FFC184"), "strength": 2.5,
		"sunlit": Vector3(1.10, 0.80, 0.54), "shade": Vector3(0.30, 0.33, 0.46), "disc": Vector3(1.0, 0.74, 0.44),
		"ground": Vector3(0.20, 0.16, 0.13), "ambient": 0.53, "blue": 0.60, "tint": Color("#FFDCC0"), "exposure": 1.18,
		"glow": 0.7, "bloom": 0.03, "glow_from": 1.5, "fog": Color("#EBCFB4"), "haze": 0.00055, "daylight": 0.55,
	},
	"night": {
		"turn": Vector3(-48.0, 70.0, 0.0), "sun": Color("#A8BCFF"), "strength": 0.62,
		"sunlit": Vector3(0.085, 0.098, 0.150), "shade": Vector3(0.020, 0.026, 0.050), "disc": Vector3(0.0, 0.0, 0.0),
		"ground": Vector3(0.030, 0.032, 0.045), "ambient": 0.95, "blue": 0.72, "tint": Color("#8EA2E8"), "exposure": 1.5,
		"glow": 1.1, "bloom": 0.22, "glow_from": 1.0, "fog": Color("#1E2648"), "haze": 0.0019, "daylight": 0.0,
	},
}


## What the sky is like on a job (everybody in the game works it out alike).
static func of_job(job: Dictionary, id: int) -> String:
	if OS.has_environment("PIVOT_HOUR"):
		return OS.get_environment("PIVOT_HOUR")      # (pictures of one and the same place)
	if "night" in job.get("twists", []):
		return "night"
	return "gold" if id > 0 and id % 4 == 2 else "day"


static func material(kind: String = "day") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("moon", load(DIR + "moon.png"))
	paint(m, kind)
	return m


static func paint(m: ShaderMaterial, kind: String) -> void:
	var k: Dictionary = KINDS[kind]
	m.set_shader_parameter("air", load(DIR + kind + "_air.hdr"))
	m.set_shader_parameter("clouds", load(DIR + kind + "_clouds.png"))
	m.set_shader_parameter("night", 1.0 if kind == "night" else 0.0)
	m.set_shader_parameter("sunlit", k["sunlit"])
	m.set_shader_parameter("shade", k["shade"])
	m.set_shader_parameter("sun_color", k["disc"])
	m.set_shader_parameter("ground", k["ground"])


## Sun or moon, the light of the sky, the haze: everything but what glows by itself.
static func light(env: Environment, sun: DirectionalLight3D, kind: String) -> void:
	var k: Dictionary = KINDS[kind]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# (the rest is the street's own: sunlit walls and pavements throw a warm light into the shade. With more of the blue
	# sky in it the tarmac in the shade looked like ink)
	env.ambient_light_sky_contribution = k["blue"]
	env.ambient_light_energy = k["ambient"]
	env.ambient_light_color = k["tint"]
	env.tonemap_exposure = k["exposure"]
	env.glow_intensity = k["glow"]
	# (by day only real highlights glow: white awnings and signs in the sun used to burn out)
	env.glow_bloom = k["bloom"]
	env.glow_hdr_threshold = k["glow_from"]
	env.fog_light_color = k["fog"]
	env.fog_density = k["haze"]
	env.fog_aerial_perspective = 0.65
	env.fog_sky_affect = 0.0
	sun.light_color = k["sun"]
	sun.light_energy = k["strength"]
	sun.rotation_degrees = k["turn"]


## The clouds' slow drift (see the shader).
static func drift(t: float) -> void:
	RenderingServer.global_shader_parameter_set(&"sky_clock", t)
