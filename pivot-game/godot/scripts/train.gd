## Everything on rails that you can drive. The Fragile Express: a diesel engine, a boxcar and a
## caboose, on the line from Pivot Central over the bridge to Crate Island; the Island Line's
## railcar; and Old Pivoter, who came out of the museum for this.
## They run on rails, so they only go forwards and backwards (W and S), and they stop where the
## line does, at the buffers. Hard, if you let them.
## The boxcar's sliding door opens onto the platform when nobody's driving; a little plate folds
## down over the gap. Walk about in it (or on it) while it goes: it takes you along.
extends "res://scripts/truck.gd"

const CarModel = preload("res://scripts/car_model.gd")

## What's coupled to what, front to back: [kind, where its middle is, which way round it is (1, -1; 0: whichever puts its door on the platform's side)]
const CONSISTS := {
	"express": [["rail_engine", -11.02, 1], ["rail_boxcar", 0.0, 0], ["rail_caboose", 9.78, 1]],
	"railcar": [["rail_railcar", 0.0, 1]],
	"steam": [["rail_steam", 0.0, 1]],
}
const ENDS := {"rail_engine": [5.76, 5.76], "rail_boxcar": [5.26, 5.26], "rail_caboose": [4.52, 4.52], "rail_railcar": [8.12, 8.12], "rail_steam": [3.6, 3.8]}
## How they go: [weight, m/s², braking, top speed]
const GOES := {"express": [62000.0, 1.5, 3.0, 18.0], "railcar": [38000.0, 1.7, 3.4, 24.0], "steam": [24000.0, 1.1, 2.4, 13.0]}
const RIDER := 0.94
const CAR_HW := 1.45        # the boxcar's half width, outside
const CAR_FLOOR := 1.12     # its floor (a platform's height)
const CAR_TOP := 3.75
const DOOR_W := 3.6

var consist := "express"
var x_min := -INF           # where the buffers are, at each end of the line (world x)
var x_max := INF
var side := 1.0             # which side the boxcar's door (and the way into the cab) is on: +1 right, -1 left
var front := -16.8          # its nose and its tail (local z)
var back := 14.3
var cars: Array = []        # [the model, its z, which way round it is, its kind, its boxes' AABB]
var hulls: Array = []
var given: Node3D = null    # the model of one that somebody took as it stood there
var _line_y := 0.0
var _line_z := 0.0
var _basis0 := Basis()
var _dirx := 1.0            # +1 if "forward" is +x
var _joint := 0.0
var _open := -1.0
var _spun := 0.0
var _blade := 0.0
var _stove: GPUParticles3D
var _was_lamps := -1
var _notch := 0.0


## Another train than the movers' own: "railcar" or "steam".
func configure(c: String, model_of_it: Node3D = null) -> void:
	consist = c
	given = model_of_it


func _build() -> void:
	kind = "train"
	var goes: Array = GOES[consist]
	mass = goes[0]
	gravity_scale = 0.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.2, -2.0 if consist == "express" else 0.0)
	collision_mask = 0          # it follows the rails, through everything (the rail gate included)
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	axis_lock_linear_y = true
	linear_damp = 0.0
	angular_damp = 0.0
	top_speed = goes[3]
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	physics_material_override = pm

	front = INF
	back = -INF
	for e: Array in CONSISTS[consist]:
		var way := float(e[2]) if int(e[2]) != 0 else side
		var ends: Array = ENDS[e[0]]
		front = minf(front, float(e[1]) - float(ends[0]))
		back = maxf(back, float(e[1]) + float(ends[1]))
		cars.append([null, float(e[1]), way, String(e[0]), AABB()])
	_couple()
	for c in cars:
		var at := Transform3D(Basis(Vector3.UP, 0.0 if float(c[2]) > 0.0 else PI), Vector3(0, 0, c[1]))
		var all := AABB()
		for s: Array in CarModel.book_of(c[3]).notes["shapes"]:
			var p := at * Vector3(s[0], s[1], s[2])
			var size := Vector3(s[3], s[4], s[5])
			Art.shape_box(self, p, size)
			Art.shape_box(_proxy, p, size)
			var box := AABB(p - size * 0.5, size)
			hulls.append(box)
			all = box if all.size == Vector3.ZERO else all.merge(box)
		c[4] = all
	hull_c = Vector3(0, 2.45, (front + back) * 0.5)
	hull_e = Vector3(CAR_HW, 1.4, (back - front) * 0.5)
	sweep_lo = Vector3(-1.6, 0.3, front - 0.2)
	sweep_hi = Vector3(1.6, 4.0, back + 0.2)
	nose_point = Vector3(0, 1.6, front)
	engine_kind = "train"
	horn_pitch = 1.33
	cargo_lo = Vector3(0, -100, 0)
	cargo_hi = Vector3(0, -100, 0)
	rider_scale = RIDER
	chase_back = 17.0 if consist == "express" else 14.0
	chase_high = 1.6
	match consist:
		"express":
			_build_express()
		"railcar":
			_build_railcar()
		"steam":
			_build_steam()
	seats = []
	for s in seat_spots:
		seats.append(0)


## The models, on their places (again after they've been mended).
func _couple() -> void:
	model = Node3D.new()
	model.name = "TrainModel"
	add_child(model)
	for c in cars:
		var m: Node3D = given if given != null and cars.size() == 1 else CarModel.make(c[3], null, true)
		if m == given:
			given = null
			if m.get_parent() != null:
				m.get_parent().remove_child(m)
		m.transform = Transform3D(Basis(Vector3.UP, 0.0 if float(c[2]) > 0.0 else PI), Vector3(0, 0, c[1]))
		model.add_child(m)
		m.set_range(4000.0)
		c[0] = m
	_open = -1.0
	_was_lamps = -1


func _eyes(car: int, i: int) -> Vector3:
	var s: Array = CarModel.book_of(cars[car][3]).notes["seats"][i]
	return Vector3(s[0], float(s[1]) + 0.76 * RIDER, float(s[2]) - 0.03 + float(cars[car][1]))


func _build_express() -> void:
	cargo_lo = Vector3(-CAR_HW + 0.05, CAR_FLOOR - 0.3, -4.9)
	cargo_hi = Vector3(CAR_HW - 0.05, CAR_TOP, 4.9)
	# two in the cab, two up in the lookout on the caboose's roof
	seat_spots = [_eyes(0, 0), _eyes(0, 1), _eyes(2, 2), _eyes(2, 3)]
	door_spots = [Vector3(2.3 * side, 1.14, -8.3), Vector3(2.3 * side, 1.14, -6.9), Vector3(2.3 * side, 1.14, 6.0), Vector3(2.3 * side, 1.14, 13.4)]
	ramp_frame = Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(CAR_HW * side, CAR_FLOOR, 0.0))
	ramp_size = Vector2(DOOR_W - 0.2, 0.75)
	ramp_open_angle = deg_to_rad(1.0)
	ramp_closed_angle = deg_to_rad(-90.0)
	ramp_angle = ramp_open_angle
	ramp_fits_ground = true
	engine_pos = Vector3(0, 2.0, -12.5)
	steam_spots = [Vector3(0, 3.1, -12.2), Vector3(0.8, 2.2, front + 1.2), Vector3(-0.8, 2.9, -10.5)]
	# the shut door
	var wy := (CAR_FLOOR + CAR_TOP) * 0.5
	var wh := CAR_TOP - CAR_FLOOR
	_tailgate = Art.shape_box(self, Vector3(side * (CAR_HW - 0.06), wy, 0.0), Vector3(0.12, wh, DOOR_W))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(side * (CAR_HW - 0.06), wy, 0.0), Vector3(0.12, wh, DOOR_W))
	_make_ramp(Art.flat(Color("#9AA3AD"), 0.4, 0.7), 2, 0.3)
	_add_exhaust(Vector3(0.0, 3.4, -12.57), Vector3(0, 1, 0.2), 1.8)
	for sx in [-0.17, 0.17]:
		_add_headlight(Vector3(sx, 2.7, -15.9), sx < 0.0, 80.0, false)
	if world != null and world.get("boom") != null:
		# (the caboose's stove is always on: somebody's making soup)
		_stove = world.boom.plume("stove", self, Vector3(0.98, 4.95, 9.78 - 1.95), 22, 3.6, 1.0)
		_stove.emitting = true
	for l in [[Vector3(0, 3.5, 0.0), 0.9, 6.5], [Vector3(0, 3.2, 9.6), 0.8, 5.0], [Vector3(0, 3.7, -7.6), 0.25, 2.6]]:
		_lamp(l[0], l[1], l[2])


func _build_railcar() -> void:
	var n: Dictionary = CarModel.book_of("rail_railcar").notes
	var d: Array = n["drivers"][0]
	seat_spots = [Vector3(d[0], float(d[1]) + 0.76 * RIDER, d[2]), _eyes(0, 8), _eyes(0, 12), _eyes(0, 0)]
	door_spots = [Vector3(2.2 * side, 1.14, -4.6), Vector3(2.2 * side, 1.14, -3.3), Vector3(2.2 * side, 1.14, 3.3), Vector3(2.2 * side, 1.14, 4.6)]
	engine_pos = Vector3(0, 1.0, 0.0)
	horn_pitch = 1.6
	steam_spots = [Vector3(0, 4.0, -1.6), Vector3(0.8, 1.6, front + 0.6), Vector3(0, 4.0, 1.6)]
	for sx in [-0.72, 0.72]:
		_add_headlight(Vector3(sx, 1.47, front - 0.1), sx < 0.0, 70.0, false)
	for z in [-4.5, 0.0, 4.5]:
		_lamp(Vector3(0, 3.4, z), 0.8, 5.5)


func _build_steam() -> void:
	seat_spots = [_eyes(0, 0), _eyes(0, 1)]
	door_spots = [Vector3(2.0 * side, 0.1, 2.9), Vector3(-2.0 * side, 0.1, 2.9)]
	engine_pos = Vector3(0, 1.6, -1.0)
	horn_sound = "airhorn"
	horn_pitch = 2.1
	steam_spots = [Vector3(0, 3.5, -2.55), Vector3(0.9, 0.8, -2.6), Vector3(-0.9, 0.8, -2.6)]
	if world != null and world.get("boom") != null:
		_exhaust = world.boom.plume("chuff", self, Vector3(0.0, 3.5, -2.55), 40, 2.6, 1.5)
	_add_headlight(Vector3(0, 2.86, -3.15), true, 60.0, false)
	_headlights.append(null)
	_headlights.append(null)


func _lamp(at: Vector3, energy: float, reach: float) -> void:
	var o := OmniLight3D.new()
	o.light_color = Color("#FFE2B4")
	o.light_energy = energy
	o.omni_range = reach
	o.shadow_enabled = false
	o.distance_fade_enabled = true
	o.distance_fade_begin = 45.0
	o.distance_fade_length = 15.0
	o.position = at
	add_child(o)


func place(pos: Vector3, yaw: float) -> void:
	_line_y = pos.y
	_line_z = pos.z
	_basis0 = Basis(Vector3.UP, yaw)
	_dirx = signf((_basis0 * Vector3.FORWARD).x)
	if _dirx == 0.0:
		_dirx = 1.0
	super(pos, yaw)


## Anywhere aboard: in the boxcar, the caboose, on the walkways, on the roof.
func carries(p: Vector3) -> bool:
	var l := global_transform.affine_inverse() * p
	return absf(l.x) < 1.56 and l.y > 0.9 and l.y < 6.4 and l.z > front - 0.1 and l.z < back + 0.1


## Host: the rails decide where it goes; W and S speed it up or slow it down (and back it up).
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var goes: Array = GOES[consist]
	var pulls: float = goes[1]
	var brakes: float = goes[2]
	var pilot := driver() != 0
	var th := throttle if pilot else 0.0
	var v := speed
	if not pilot or handbrake:
		v = move_toward(v, 0.0, brakes * dt * (1.4 if handbrake else 0.5))
	elif th > 0.0:
		v = v + pulls * th * (1.0 - limp) * dt if v >= -0.2 else move_toward(v, 0.0, brakes * th * dt)
	elif th < 0.0:
		v = v + pulls * th * (1.0 - limp) * dt if v <= 0.2 else move_toward(v, 0.0, brakes * -th * dt)
	else:
		v = move_toward(v, 0.0, 0.1 * dt)
	v = clampf(v, -top_speed, top_speed)
	# the buffers at the ends of the line: the front can't pass one, nor can the back
	var x := state.transform.origin.x
	var lo := x_min + back if _dirx > 0.0 else x_min - front
	var hi := x_max + front if _dirx > 0.0 else x_max - back
	var vx := v * _dirx
	if x <= lo and vx < 0.0:
		x = lo
		v = 0.0
	elif x >= hi and vx > 0.0:
		x = hi
		v = 0.0
	x = clampf(x, lo, hi)
	speed = v
	state.transform = Transform3D(_basis0, Vector3(x, _line_y, _line_z))
	state.linear_velocity = Vector3(v * _dirx, 0, 0)
	state.angular_velocity = Vector3.ZERO
	steer = 0.0
	_grounded = 4


func _physics_process(delta: float) -> void:
	super(delta)
	if consist == "express":
		# the door slides back along its rail as it opens
		var open := clampf((ramp_angle - ramp_closed_angle) / (ramp_open_angle - ramp_closed_angle + 0.0001), 0.0, 1.0)
		if not is_equal_approx(open, _open):
			_open = open
			cars[1][0].turn("Door", Basis(), Vector3(0, 0, open * (DOOR_W + 0.13)))


## What moves on it: the wheels, the driver's lever, the fan, the lamps, the smoke; and the noise.
func _animate(delta: float) -> void:
	_spun += speed * delta
	for c in cars:
		if speed != 0.0 or _spun == 0.0:
			var r: float = CarModel.book_of(c[3]).notes["wr"]
			c[0].roll(fposmod(_spun / r, TAU) * float(c[2]))
	var driving := driver() != 0
	var lead: Node3D = cars[0][0]
	if consist == "express":
		_notch = move_toward(_notch, throttle, delta * 3.0)
		lead.turn("Lever", Basis(Vector3.RIGHT, -_notch * 0.55))
		_blade += delta * (0.6 + (6.0 if driving else 0.0) + absf(throttle) * 14.0)
		lead.turn("Fan", Basis(Vector3.UP, fposmod(_blade, TAU)))
	elif consist == "steam":
		# the rods go round with their pins, one side a quarter turn ahead of the other
		var a := _spun / 0.55
		for sx in [1.0, -1.0]:
			var pin := Vector3(0, 0, -0.24) if sx > 0.0 else Vector3(0, 0.24, 0)
			lead.turn("RodR" if sx > 0.0 else "RodL", Basis(), Basis(Vector3.RIGHT, -a) * pin - pin)
	var braking := driving and (handbrake or throttle * speed < -0.05)
	var lamps := (1 if braking else 0) + (2 if speed < -0.3 else 0) + (4 if driving and consist == "express" else 0)
	if lamps != _was_lamps:
		_was_lamps = lamps
		for c in cars:
			c[0].lights(braking, speed < -0.3, 3 if lamps & 4 != 0 else 0)
	if _exhaust != null:
		_exhaust.emitting = driving and not burnt
		_exhaust.speed_scale = 1.0 + absf(throttle) * 0.9
		_exhaust.amount_ratio = 0.4 + absf(throttle) * 0.6
	_sound_engine(delta, driving)
	# clickety-clack over the rail joints
	_joint += absf(speed) * delta
	if _joint > 9.0:
		_joint = 0.0
		var sfx = get_tree().get_first_node_in_group("sfx")
		if sfx != null:
			sfx.play_at("thud", global_transform * Vector3(0, 0.5, front * 0.5), -14.0, randf_range(1.5, 1.8))


# ---------------------------------------------------------------- broken

## A knock lands on whatever of it is nearest.
func into_hull(p: Vector3) -> Vector3:
	var best := hull_c
	var d := INF
	for box: AABB in hulls:
		var q := p.clamp(box.position, box.end)
		if q.distance_squared_to(p) < d:
			d = q.distance_squared_to(p)
			best = q
	return best


func hull_point(d: Vector3) -> Vector3:
	return into_hull(super(d))


func wear() -> float:
	return clampf((dents - 0.8) * 0.3, 0.0, 0.35)


## A knock (every peer, from the same seed): on the wagon it happened to.
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int, _wide := 0.0) -> void:
	if model == null:
		return
	var c: Array = cars[0]
	var d := INF
	for e in cars:
		var box: AABB = e[4]
		var q := p.clamp(box.position, box.end).distance_squared_to(p)
		if q < d:
			d = q
			c = e
	var m: Node3D = c[0]
	var parent := get_parent()
	var at := global_transform * p
	var there := m.transform.affine_inverse()
	var did: Dictionary = m.knock(m, there * p, there.basis * push * 1.4, dv, seed, linear_velocity if is_host else seen_velocity)
	dents += push.length()
	if c == cars[0] and ((did["dark"] as Array).has(true) or m.bit("Headlamp") == null and m.pieces):
		_lights_out = [true, true]
		_apply_lights()
	if c[3] == "rail_boxcar":
		_open = -1.0
	Fx.dust(parent, at - Vector3(0, 0.2, 0), 0.8 + dv * 0.1)
	Fx.shards(parent, at, [Color("#A33B2B"), Color("#C9CED6"), Color("#2A2D33")], 6 + mini(int(dv), 14), 0.07, 4.0)
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		if int(did["glass"]) >= 2:
			sfx.play_at("shatter", at, 0.0, randf_range(0.95, 1.15))
		for g: String in did["gone"]:
			sfx.play_at("clang", at, 3.0, randf_range(0.6, 0.85))
	_was_lamps = -1


func burn_out(late := false, seed := 0) -> void:
	burnt = true
	limp = 1.0
	hurt = 0.0
	throttle = 0.0
	steer_input = 0.0
	for c in cars:
		c[0].burn_out(c[0], late, seed)
	_lights_out = [true, true]
	_apply_lights()
	if _stove != null:
		_stove.emitting = false


func mend() -> void:
	remove_child(model)
	model.queue_free()
	burnt = false
	dents = 0.0
	hurt = 0.0
	limp = 0.0
	_steaming = 0
	_damage_shown = crashes
	_lights_out = [false, false]
	_couple()
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _stove != null:
		_stove.emitting = true
	_apply_lights()


func _show_damage(_level: int) -> void:
	pass


func hud_info() -> Dictionary:
	var mph := absf(speed) * 2.237
	return {"enter": {"express": "drive the train", "railcar": "drive the railcar", "steam": "fire her up"}[consist],
		"keys": [["W/S", "faster / slower"], ["SPACE", "brake"], ["E", "get out"]],
		"horn": "whistle" if consist == "steam" else "horn", "value": mph, "unit": "mph", "max": 60.0 if consist == "railcar" else 45.0, "danger": mph > 32.0, "extra": ""}
