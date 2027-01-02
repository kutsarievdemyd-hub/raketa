## What moves on something that flies: propellers and rotors (and the blur they turn into), the
## ailerons, elevators and rudders, wheels that fold away, its lamps, a balloon's flame. Works on
## the model of a plane somebody flies (plane.gd) and on the ones in the sky (air_traffic.gd).
extends RefCounted

const Art = preload("res://scripts/art.gd")

var model: Node3D             # a CarModel, made so that its parts can move
var notes: Dictionary
var rev := 0.0                # how fast its engines go round (0..1)
var gear := 0.0               # its wheels: 0 down, 1 folded away
var _angle := 0.0
var _discs: Array = []        # [the disc, which part it belongs to, blades, hub, round which axis, which way]
var _whole := true
var _flame: MeshInstance3D
var _light: OmniLight3D
var _heat := 0.0
var _shown := 0.0
static var _blur: ShaderMaterial
static var _fire: ShaderMaterial


func _init(m: Node3D) -> void:
	model = m
	notes = m.book.notes
	_whole = not m.pieces
	for p in notes.get("props", []):
		if float(p[4]) > 0.0:
			var blades := 6 if float(p[4]) > 1.9 else 3 if notes["props"].size() > 1 else 2
			_disc(String(p[0]), Vector3(p[1], p[2], float(p[3]) - 0.05), float(p[4]), Basis(), blades, 0.16, float(p[5]))
	if notes.has("rotor"):
		var r: Array = notes["rotor"]
		_disc("Rotor", Vector3(r[0], float(r[1]) + 0.02, r[2]), r[3], Basis(Vector3.RIGHT, -PI / 2), 4, 0.1, 1.0)
		_disc("TailRotor", Vector3(r[4], r[5], r[6]), r[7], Basis(Vector3.UP, PI / 2), 2, 0.12, 1.0)
	if notes.has("burner"):
		_burner()


func _disc(part: String, at: Vector3, r: float, b: Basis, blades: int, hub: float, turns: float) -> void:
	if _blur == null:
		_blur = ShaderMaterial.new()
		_blur.shader = load("res://shaders/blades.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(r, r) * 2.04
	var d := MeshInstance3D.new()
	d.name = "Blur" + part
	d.mesh = q
	d.material_override = _blur
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.transform = Transform3D(b, at)
	d.visible = false
	d.visibility_range_end = 60.0 + r * 160.0
	d.set_meta("no_dent", true)
	d.set_instance_shader_parameter("how", Vector4(blades, hub, 0.0, 0.0))
	# (not on the model: that throws out what it doesn't know when it comes apart)
	model.get_parent().add_child(d) if model.get_parent() != null else model.add_child(d)
	_discs.append([d, part, blades, hub, turns])


## One of its parts, or null if it's gone.
func has(part: String) -> bool:
	return not model.pieces or model.bit(part) != null


## A frame of it. `want`: how fast its engines should go round.
func run(delta: float, want: float, spool := 0.45) -> void:
	rev = move_toward(rev, want, delta * spool)
	_angle = fmod(_angle + delta * rev * 34.0, TAU * 12.0)
	for p in notes.get("props", []):
		var way: float = p[5]
		model.turn(p[0], Basis(Vector3.BACK, _angle * way * (1.0 if float(p[4]) > 0.0 else 0.6)))
	if notes.has("rotor"):
		model.turn("Rotor", Basis(Vector3.UP, _angle * 0.75))
		model.turn("TailRotor", Basis(Vector3.RIGHT, _angle * 1.5))
	var k := smoothstep(0.22, 0.75, rev)
	for e in _discs:
		var d: MeshInstance3D = e[0]
		if not is_instance_valid(d):
			continue
		d.visible = k > 0.01 and has(e[1])
		if d.visible:
			d.set_instance_shader_parameter("how", Vector4(e[2], e[3], k, -_angle * 0.31 * float(e[4])))


## The surfaces that steer it: each -1..1 (roll to the right, nose up, tail to the right), and how
## far the flaps are down.
func steer(roll: float, nose: float, yaw: float, flaps := 0.0) -> void:
	for n: String in model.movers:
		if n.begins_with("Aileron"):
			model.turn(n, Basis(Vector3.RIGHT, -0.42 * roll * (1.0 if n.ends_with("R") else -1.0) + flaps * 0.15))
		elif n.begins_with("Elevator"):
			model.turn(n, Basis(Vector3.RIGHT, -0.42 * nose))
		elif n.begins_with("Rudder"):
			model.turn(n, Basis(Vector3.UP, 0.45 * yaw))
		elif n.begins_with("Flap"):
			model.turn(n, Basis(Vector3.RIGHT, flaps * 0.6))
	if model.steering != null and is_instance_valid(model.steering):
		if notes.has("stick"):
			model.turn("SteeringWheel", Basis(Vector3.RIGHT, nose * 0.24) * Basis(Vector3.BACK, -roll * 0.28))
		else:
			model.turn("SteeringWheel", Basis(Vector3.UP, -roll * 0.9), Vector3(0, 0, nose * 0.07))


## The wheels: folds them away (up) or lets them down.
func fold(delta: float, up: bool) -> void:
	var f: Dictionary = notes.get("folds", {})
	if f.is_empty() or gear == (1.0 if up else 0.0):
		return
	gear = move_toward(gear, 1.0 if up else 0.0, delta * 0.55)
	set_gear(gear)


func set_gear(k: float) -> void:
	gear = k
	var f: Dictionary = notes.get("folds", {})
	for leg: String in f:
		var how: Array = f[leg]
		# (the nose wheel first, then the others: they never go all at once)
		var g := smoothstep(0.0, 0.7, k) if leg.ends_with("0") else smoothstep(0.3, 1.0, k)
		match String(how[0]):
			"x":
				model.turn(leg, Basis(Vector3.RIGHT, float(how[1]) * g))
			"z":
				model.turn(leg, Basis(Vector3.BACK, float(how[1]) * g))
			"up":
				model.turn(leg, Basis(), Vector3(0, float(how[1]) * g, 0))


## Its wheels on the ground: rolled by `metres` more, the front ones turned by `turn`, each pressed
## up by so much.
func roll(metres: float, turn: float, press: Array = []) -> void:
	for e in model.wheels:
		var n: Node3D = e[0]
		if not is_instance_valid(n) or n.has_meta("detached"):
			continue
		var sits: Transform3D = e[1]
		var b := Basis(Vector3.RIGHT, -metres / maxf(float(e[4]), 0.05))
		if e[2]:
			b = Basis(Vector3.UP, -turn) * b
		var i: int = e[3]
		n.transform = Transform3D(b * sits.basis, sits.origin + Vector3(0, press[i] if i < press.size() else 0.0, 0))


# ---------------------------------------------------------------- balloons

func _burner() -> void:
	var at := Vector3(notes["burner"][0], notes["burner"][1], notes["burner"][2])
	if _fire == null:
		_fire = ShaderMaterial.new()
		_fire.shader = load("res://shaders/flame.gdshader")
	var c := CylinderMesh.new()
	c.top_radius = 0.02
	c.bottom_radius = 0.16
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 6
	c.cap_bottom = false
	c.cap_top = false
	_flame = MeshInstance3D.new()
	_flame.name = "Flame"
	_flame.mesh = c
	_flame.material_override = _fire
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.position = at + Vector3(0, 0.75, 0)
	_flame.visible = false
	_flame.visibility_range_end = 400.0
	_flame.set_meta("no_dent", true)
	var on: Node = model.get_parent() if model.get_parent() != null else model
	on.add_child(_flame)
	_light = OmniLight3D.new()
	_light.name = "FlameLight"
	_light.light_color = Color(1.0, 0.62, 0.28)
	_light.light_energy = 0.0
	_light.omni_range = 9.0
	_light.shadow_enabled = false
	_light.position = at + Vector3(0, 0.6, 0)
	_light.visible = false
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 90.0
	_light.distance_fade_length = 30.0
	on.add_child(_light)


## The burner: how hard it's going (0..1); the cloth glows with it, and at night you see it for miles.
func burn(delta: float, on: float, sway := Vector2.ZERO) -> void:
	if _flame == null:
		return
	_heat = lerpf(_heat, on, 1.0 - exp(-delta * (14.0 if on > _heat else 3.0)))
	var there := _heat > 0.03
	_flame.visible = there
	_light.visible = there
	if there:
		var f := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.031) * sin(Time.get_ticks_msec() * 0.047)
		_flame.scale = Vector3(1.0, 0.4 + 1.9 * _heat * f, 1.0)
		_flame.position.y = float(notes["burner"][1]) + 0.18 + 0.5 * _flame.scale.y
		_light.light_energy = 3.2 * _heat * f
	if absf(_heat - _shown) > 0.02:
		_shown = _heat
		var env = model.movers.get("Envelope")
		for g in [env[0] if env != null else null, model._far]:
			if g != null and is_instance_valid(g):
				(g as GeometryInstance3D).set_instance_shader_parameter("paint2", Color(1, 1, 1, 1.0 - 0.9 * _heat))
	if sway != Vector2.ZERO or _whole:
		model.turn("Envelope", Basis(Vector3.RIGHT, sway.y) * Basis(Vector3.BACK, sway.x))
