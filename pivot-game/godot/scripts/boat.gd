## Free roam: a small boat somebody has taken from where it was tied up (boats.gd): a speedboat, a bathtub with an
## outboard, a swan with pedals, a couch on a raft. They float on springs like the ship (ship.gd), only far more
## lightly: the bow comes up with speed, they lean into the turns, slide a little and jump off whatever's shaped like
## a ramp. Enough knocks and it comes apart (boats.gd: that's the one from the quay, in pieces), and the crew swims.
## Simulated on the host like all the others.
extends "res://scripts/ship.gd"

const Arch = preload("res://scripts/arch.gd")
const Sea = preload("res://scripts/sea.gd")
const Folk = preload("res://scripts/folk.gd")

## w, l: how wide, how long; keel/floor/rim: heights over the waterline. seats: [where one sits (on what), pose].
## top: m/s. push: m/s² at the most. turn: rad/s at the most. lean: into a turn, bow: up with speed (rad).
## tough: how much of a jolt (m/s) it takes in one go. petrol: it goes up with a bang.
const KINDS := {
	"bt_speed": {"called": "speedboat", "mass": 950.0, "w": 2.1, "l": 5.7, "keel": -0.42, "floor": 0.14, "rim": 0.76,
		"seats": [[Vector3(-0.45, 0.49, 0.60), "drive"], [Vector3(0.45, 0.49, 0.60), "along"]], "deck": Vector3(0.0, 0.16, 1.7),
		"top": 19.0, "push": 6.5, "turn": 0.95, "lean": 0.34, "bow": 0.13, "slide": 1.5, "tough": 13.0, "petrol": true,
		"engine": "car", "loud": -3.0, "horn": "honk", "pitch": 1.25, "foam": 1.0},
	"bt_raft": {"called": "couch", "mass": 520.0, "w": 2.4, "l": 3.7, "keel": -0.37, "floor": 0.26, "rim": 0.28,
		"seats": [[Vector3(-0.375, 0.74, 0.0), "drive"], [Vector3(0.375, 0.74, 0.0), "sit"]], "deck": Vector3(0.0, 0.28, -1.2),
		"top": 8.5, "push": 3.0, "turn": 0.9, "lean": -0.05, "bow": 0.05, "slide": 0.9, "tough": 10.0, "petrol": true,
		"engine": "putt", "loud": -5.0, "horn": "doorbell", "pitch": 1.0, "foam": 0.8},
	"bt_tub": {"called": "bathtub", "mass": 260.0, "w": 1.05, "l": 2.05, "keel": -0.32, "floor": 0.14, "rim": 0.50,
		"seats": [[Vector3(0.0, 0.16, 0.42), "kart"]], "deck": Vector3(0.0, 0.16, 0.0),
		"top": 10.5, "push": 4.2, "turn": 1.25, "lean": 0.22, "bow": 0.20, "slide": 1.1, "tough": 9.0,
		"engine": "putt", "loud": -7.0, "horn": "quack", "pitch": 1.25, "foam": 0.75},
	"bt_swan": {"called": "swan", "mass": 300.0, "w": 1.75, "l": 3.0, "keel": -0.34, "floor": 0.13, "rim": 0.52,
		"seats": [[Vector3(-0.36, 0.50, 0.30), "sit"], [Vector3(0.36, 0.50, 0.30), "sit"]], "deck": Vector3(0.0, 0.15, -0.55),
		"top": 5.0, "push": 1.6, "turn": 0.95, "lean": -0.05, "bow": 0.0, "slide": 1.6, "tough": 8.0,
		"engine": "", "loud": 0.0, "horn": "goose", "pitch": 0.75, "foam": 0.55},
}
const WAVES := 1.7                  # how much livelier the sea is for something this small
const ASHORE := 1.0                 # m/s: how fast it's shoved off a beach

var boat_kind := "bt_speed"
var no := -1                        # which of boats.gd's it is
var floats := true                  # (truck.gd: as long as it's the right way up)
var poses: Array = []
var spec := {}
var _bottom: Array = []             # where it floats from
var _deep := 0.35
var _hit_t := 0.0
var _air_t := 0.0
var _squeak := 0.0
var _slips := false


func configure(k: String, _col: Color, _had: Node3D = null) -> void:
	boat_kind = k
	spec = KINDS[k]


func _build() -> void:
	kind = "boat"
	mass = spec["mass"]
	var w: float = spec["w"]
	var l: float = spec["l"]
	var keel: float = spec["keel"]
	var fl: float = spec["floor"]
	var rim: float = spec["rim"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.08, 0.0)
	_inertia = Vector3(mass * (1.0 + l * l) / 12.0, mass * (w * w + l * l) / 12.0, mass * (w * w + 1.0) / 12.0)
	inertia = _inertia
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	pm.bounce = 0.1
	physics_material_override = pm
	_deep = -keel * 0.86
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.42, 0.0, 0.42]:
			_bottom.append(Vector3(sx * w * 0.42, -_deep, sz * l))
	# what one sees
	model = Node3D.new()
	model.name = "Boat"
	add_child(model)
	var b := Arch.book(boat_kind)
	var whole := MeshInstance3D.new()
	whole.mesh = b.whole
	if b.shadow != null:
		whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := MeshInstance3D.new()
		shade.mesh = b.shadow
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		model.add_child(shade)
	model.add_child(whole)
	Sea.keep_out(whole, boat_kind)
	var fine := Arch.fine(b)
	if fine != null:
		model.add_child(fine)
	for lamp in b.lights:
		Arch._lamp(model, lamp)
	# what one bumps into: a hull that slopes up to the bow (it rides up a beach, or a ramp), and a rim round the inside
	for body in [self, _proxy]:
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for sx: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * w * 0.36, keel, -l * 0.20))
			pts.append(Vector3(sx * w * 0.36, keel, l * 0.49))
			pts.append(Vector3(sx * w * 0.5, fl, l * 0.5))
			pts.append(Vector3(sx * w * 0.5, fl, -l * 0.15))
			pts.append(Vector3(sx * w * 0.16, fl, -l * 0.5))
		cv.points = pts
		cs.shape = cv
		body.add_child(cs)
		if rim - fl > 0.1:
			var h := rim - fl
			for sx: float in [-1.0, 1.0]:
				Art.shape_box(body, Vector3(sx * (w * 0.5 - 0.05), fl + h * 0.5, l * 0.12), Vector3(0.1, h, l * 0.76))
			Art.shape_box(body, Vector3(0, fl + h * 0.5, l * 0.5 - 0.05), Vector3(w, h, 0.1))
			Art.shape_box(body, Vector3(0, fl + h * 0.5, -l * 0.34), Vector3(w * 0.62, h, l * 0.28))
	seat_spots = []
	door_spots = []
	seats = []
	poses = []
	for e: Array in spec["seats"]:
		var p: String = e[1]
		var at: Vector3 = e[0]
		# (where the hips are in that pose, and the eyes from there)
		seat_spots.append(at + Vector3(0, 0.10, 0) + Folk.eyes_in(p) - Folk.hips_in(p))
		door_spots.append(Vector3(signf(at.x) * w * 0.5 if at.x != 0.0 else -w * 0.5, 0.5, at.z))
		seats.append(0)
		poses.append(p)
	cargo_lo = Vector3(-w * 0.5, fl - 0.1, -l * 0.5)
	cargo_hi = Vector3(w * 0.5, fl + 2.2, l * 0.5)
	hull_c = Vector3(0, (keel + rim) * 0.5, 0)
	hull_e = Vector3(w * 0.5, (rim - keel) * 0.5, l * 0.5)
	sweep_lo = Vector3(-w * 0.5, keel, -l * 0.5 - 0.1)
	sweep_hi = Vector3(w * 0.5, rim + 0.6, l * 0.5)
	engine_kind = spec["engine"]
	engine_pos = Vector3(0, 0.4, l * 0.5 + 0.2)
	horn_sound = spec["horn"]
	horn_pitch = spec["pitch"]
	nose_point = Vector3(0, 0.3, -l * 0.5)
	steam_spots = [Vector3(0, 0.6, l * 0.5), Vector3(0, 0.5, 0), Vector3(0, 0.5, l * 0.3)]
	top_speed = spec["top"]
	gear_top = [99.0]                   # (it hasn't got any: it only gets louder)
	chase_cam = true
	chase_high = 0.35
	chase_back = 3.0 + l * 0.62
	_ramp_body = null
	if boat_kind == "bt_speed":
		for sx: float in [-0.3, 0.3]:
			_add_headlight(Vector3(sx, 0.75, -l * 0.5 + 0.1), false, 45.0, false)
	_add_wake()
	_stern = Vector3(0, 0, l * 0.5 - 0.1)
	_spray.position = Vector3(0, 0.05, -l * 0.22)
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(w * 0.5, 0.02, l * 0.12)
	_spray.direction = Vector3(0, 1.0, 0.25)
	_spray.amount = 36
	(_spray.mesh as SphereMesh).radius = 0.045
	(_spray.mesh as SphereMesh).height = 0.09


func _add_wake() -> void:
	super()
	_wake.queue_free()
	_wake = Wake.make(float(spec["w"]), 0.55 + 0.045 * float(spec["top"]), 5.0)
	add_child(_wake)


func setup(w: Node, host: bool) -> void:
	super(w, host)
	name = "SmallBoat"
	if _engine != null:
		_engine.volume_db = spec["loud"]


## One steps into it from wherever one stands beside it, a quay a man's height up included.
func door_distance(i: int, pos: Vector3) -> float:
	return reach(global_transform, spec, pos) + 0.01 * i


static func reach(xf: Transform3D, s: Dictionary, pos: Vector3) -> float:
	var l := xf.affine_inverse() * pos
	if l.y < -1.9 or l.y > 2.9:            # (from the water one climbs in over the side)
		return 99.0
	return Vector2(maxf(0.0, absf(l.x) - float(s["w"]) * 0.5), maxf(0.0, absf(l.z) - float(s["l"]) * 0.5)).length() + 0.3 * maxf(0.0, l.y - 1.6)


## As flat as the sea there is, for something this small.
func _wave(x: float, z: float) -> float:
	return SEA_LEVEL + WAVES * (0.06 * sin(0.23 * x + 1.2 * _t) + 0.045 * sin(0.19 * z - 0.9 * _t + 1.7)) + 0.03 * sin(0.7 * x - 0.5 * z + 2.1 * _t)


func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	_t += dt
	_hit_t -= dt
	var xf := state.transform
	var b := xf.basis
	var fwd := -b.z
	var v := state.linear_velocity
	var w := state.angular_velocity
	speed = v.dot(fwd)
	steer = move_toward(steer, steer_input * 0.5, dt * 2.2)
	var com := xf * center_of_mass
	var n := _bottom.size()
	var k := mass * 9.8 / (n * _deep)
	var c := mass / n * 2.0 * 0.32 * sqrt(9.8 / _deep)
	var wet := 0
	var zz := 0.0
	var xx := 0.0
	for f: Vector3 in _bottom:
		var p: Vector3 = xf * f
		var depth := clampf(_wave(p.x, p.z) - p.y, 0.0, _deep + float(spec["rim"]))
		zz += f.z * f.z
		xx += f.x * f.x
		if depth <= 0.0:
			continue
		wet += 1
		var pv := v + w.cross(p - com)
		state.apply_force(Vector3.UP * maxf(0.0, k * depth - c * pv.y), xf * Vector3(f.x, center_of_mass.y, f.z) - xf.origin)
	_grounded = wet
	var aground := state.get_contact_count() > 0 and v.length() < ASHORE * 1.5
	var slippery := throttle != 0.0 and aground and driver() != 0
	if slippery != _slips:
		_slips = slippery
		physics_material_override.friction = 0.05 if slippery else 0.5
	if hurt > float(spec["tough"]) * 2.6 and not burnt and world.anchors.get("boats") != null:
		world.anchors["boats"].break_up.call_deferred(self, Vector3.ZERO, Vector3.INF, 0.0)
	if wet == 0:
		_air_t += dt
		if aground and driver() != 0 and throttle != 0.0 and absf(speed) < ASHORE:
			# (high and dry: somebody gets out and pushes)
			state.apply_central_force(fwd * signf(throttle) * mass * 2.6)
		return
	if _air_t > 0.35 and is_inside_tree():
		_landed.call_deferred(_air_t)
	_air_t = 0.0
	var wk := float(wet) / n
	var top: float = top_speed * (1.0 - limp * 0.5)
	var x := clampf(absf(speed) / top_speed, 0.0, 1.2)
	# the water: it slides a bit sideways before it bites; forwards it's what keeps it to its top speed
	var lv := b.inverse() * v
	var a: float = spec["push"]
	var drag := Vector3(-lv.x * (float(spec["slide"]) + 0.35 * absf(lv.x)), 0.0, -lv.z * (0.10 * a / top_speed + 0.90 * a * absf(lv.z) / (top_speed * top_speed)))
	state.apply_central_force(b * drag * mass * wk)
	# rolling and pitching: it leans into a turn, and the bow comes up (most of all while it's getting going)
	var lw := b.inverse() * w
	var lean: float = spec["lean"]
	var up: float = float(spec["bow"]) * (x * 0.65 + 0.9 * x * exp(-x * 2.2) * 2.0) * (1.0 if speed > 0.0 else -0.3)
	var tq := Vector3(k * zz * up - lw.x * _inertia.x * 2.2, 0.0, k * xx * -steer * 2.0 * lean * minf(1.0, x * 1.6) - lw.z * _inertia.z * 2.6)
	state.apply_torque(b * tq * wk)
	var pilot := driver() != 0
	var th := throttle if pilot else 0.0
	var thrust := 0.0
	if pilot and handbrake:
		thrust = -clampf(speed * 0.8, -1.0, 1.0) * a * 1.1
	elif th > 0.0 and speed < top:
		thrust = th * a * (1.0 - limp)
	elif th < 0.0 and speed > -top_speed * 0.3:
		thrust = th * a * (0.55 if speed < 0.5 else 1.0)
	if thrust != 0.0:
		var push := Vector3(fwd.x, clampf(fwd.y, -0.1, 0.1), fwd.z).normalized()
		state.apply_central_force(push * thrust * mass * wk)
	# the motor turns with the tiller: it steers best with the throttle open, and hardly at all adrift
	var st := steer_input if pilot else 0.0
	var bite := clampf(absf(speed) / (top_speed * 0.28), 0.0, 1.0)
	bite = maxf(bite, 0.55 * absf(th)) * lerpf(1.0, 0.72, clampf(x - 0.5, 0.0, 0.5) * 2.0)
	var want := -st * float(spec["turn"]) * bite * (-1.0 if speed < -0.6 else 1.0)
	state.apply_torque(Vector3(0, _inertia.y * 3.2 * (want - w.y), 0) * wk)
	if not pilot:
		state.apply_central_force(-Vector3(v.x, 0, v.z) * mass * 0.7 * wk)
	var flat := Vector3(xf.origin.x, 0, xf.origin.z)
	if flat.length() > 1700.0:
		state.apply_central_force(-flat.normalized() * mass * 3.0)


## Host: down again, after so long in the air.
func _landed(air: float) -> void:
	if world != null and is_instance_valid(world):
		world.on_splash(global_position, clampf(air * 1.3, 0.6, 2.2))


## Host: it ran into something. True: that was the end of it (world.gd leaves it to us).
func smash_up(dv: float, dvec: Vector3, at: Vector3) -> bool:
	if burnt or _hit_t > 0.0:
		return burnt
	_hit_t = 0.35
	if dvec.y > dv * 0.75 and dv < 9.0:
		# (onto a ramp, onto the sand: that's what it's got a bottom for)
		if world != null:
			world._event_all("sfx", ["bonk", at if at != Vector3.INF else global_position, -4.0, 0.7, 0.0])
		return true
	hurt += dv
	var most: float = spec["tough"]
	if dv < most and hurt < most * 2.6:
		return false
	if world.anchors.get("boats") != null and no >= 0:
		world.anchors["boats"].break_up(self, dvec, at, dv)
		return true
	return false


## A bump: splinters, and it lies a bit deeper in the water from then on.
func dent(p: Vector3, push: Vector3, _radius: float, dv: float, seed: int, _wide := 0.0) -> void:
	dents += push.length()
	var at := global_transform * p
	Fx.shards(get_parent(), at, [Color("#F7F6F1"), Color("#C9CED6"), Color("#D9A766")], 6 + mini(int(dv), 10), 0.06, 3.0)
	model.rotation.z = clampf(model.rotation.z + (0.03 if seed % 2 == 0 else -0.03), -0.09, 0.09)


func wear() -> float:
	return clampf(hurt / (float(spec["tough"]) * 2.6) * 0.35, 0.0, 0.35)


func _show_damage(_level: int) -> void:
	pass


func burn_out(_late := false, _seed := 0) -> void:
	burnt = true


func _process(delta: float) -> void:
	super(delta)
	if _spray != null:
		_spray.emitting = speed > top_speed * 0.4 and global_position.y < SEA_LEVEL + 0.5
		_spray.initial_velocity_max = 1.6 + absf(speed) * 0.14
	if boat_kind == "bt_swan" and driver() != 0 and absf(throttle) > 0.3 and world != null and world.sfx != null:
		# (somebody's pedalling)
		_squeak -= delta
		if _squeak <= 0.0:
			_squeak = 0.62
			world.sfx.play_at("splash", global_position, -20.0, randf_range(1.5, 1.8))


func _churn() -> float:
	return float(spec["foam"]) * clampf((absf(speed) - 0.5) / (top_speed * 0.45), 0.0, 1.0) if global_position.y < SEA_LEVEL + 0.45 else 0.0


func hud_info() -> Dictionary:
	var kts := absf(speed) * 1.944
	return {"enter": "take the " + String(spec["called"]), "keys": [["W/S", "pedal" if boat_kind == "bt_swan" else "throttle"], ["A/D", "steer"], ["SPACE", "stop"], ["E", "get out"]],
		"horn": {"bt_tub": "quack", "bt_swan": "honk", "bt_raft": "ring the bell"}.get(boat_kind, "horn"), "value": kts, "unit": "knots", "max": 45.0, "danger": kts > 32.0, "extra": ""}


func unflip() -> void:
	super()
	global_position.y = maxf(global_position.y, SEA_LEVEL + 0.3)
