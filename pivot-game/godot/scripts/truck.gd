## The Fragile Movers truck: a raycast-suspension vehicle. Simulated on the host only;
## clients get its transform from snapshots. It has a high center of mass, so taking a
## corner too fast tips it over (and everything in the back with it).
## The tailgate closes while someone drives and becomes a loading ramp when parked.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")
const EngineSound = preload("res://scripts/engine_sound.gd")
const City = preload("res://scripts/city.gd")
const Fx = preload("res://scripts/fx.gd")
const Crumple = preload("res://scripts/crumple.gd")
const Smash = preload("res://scripts/smash.gd")
const Crash = preload("res://scripts/crash.gd")
const CarModel = preload("res://scripts/car_model.gd")
const Tuning = preload("res://scripts/tuning.gd")

const W := 2.3
const L := 4.4
const FLOOR_Y := 0.81
const WHEEL_R := 0.45
const SUSP_MAX := 0.45          # spring travel from full droop
const SPRING_K := 29400.0       # holds the empty truck at 0.15 m compression
const DAMP_C := 4300.0          # ~0.7 of critical: settles after a bump instead of wobbling
const ARB_K := 20000.0          # anti-roll bar: leans into corners, doesn't flop over
const WHEELBASE := 4.25
const MU := 1.05                # tyre grip (times the load on that wheel)
const ICE := 0.13               # and on ice
const LAT_K := 4200.0           # sideways grip stiffness per wheel
const ENGINE := 7000.0
const BRAKE := 14000.0
const MAX_SPEED := 19.0         # m/s, about 68 km/h
const MAX_REVERSE := 6.0
const RAMP_OPEN := deg_to_rad(19.7)
const RAMP_CLOSED := deg_to_rad(-90.0)
const HINGE := Vector3(0, FLOOR_Y, L / 2)

## Physics wheels (local): front pair steers, rear pair drives. The model has a tandem
## of two rear axles (z 0.55 and 1.55); physics treats them as one axle in the middle.
## (tools/make_mover.py is where the model's from, tools/car_bake.gd where it's baked.)
const WHEELS := [
	Vector3(-1.05, 0.45, -3.2), Vector3(1.05, 0.45, -3.2),
	Vector3(-1.05, 0.45, 1.05), Vector3(1.05, 0.45, 1.05),
]
## Seats (local eye positions): 0 = driver, 1 = passenger.
const SEATS := [Vector3(-0.5, 1.75, -2.95), Vector3(0.5, 1.75, -2.95)]
const DOORS := [Vector3(-1.9, 0.0, -3.2), Vector3(1.9, 0.0, -3.2)]

var world: Node
var model: Node3D
var is_host := true

# driver input (set on the host)
var throttle := 0.0
var steer_input := 0.0
var handbrake := false

var steer := 0.0
var speed := 0.0               # forward speed, m/s
var seats: Array = [0, 0]      # peer id in each seat (0 = empty)
var ramp_open := true
var ramp_angle := RAMP_OPEN
var flipped := false
var crashes := 0
var _headlights: Array = []

## transform change during the last physics step (players standing in the back ride along)
var frame_delta := Transform3D.IDENTITY
var _prev_xform: Transform3D

var net_xform: Transform3D
var _spin := 0.0
var _lifts: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # how far up its arch each of the model's wheels is
var wheel_off := [false, false, false, false]         # physics wheels it has lost (at the back: both of a side)
var _lost := 0                                         # wheels that have come off
var _ramp_seen := RAMP_OPEN                            # the model's ramp, between the physics' steps
# dashboard toys that swing with the truck's motion: [node, angle (x,z), angular vel, stiffness, damping, length]
var _toys: Array = []
var _toy_prev_vel := Vector3.ZERO
var _toy_last_pos := Vector3.ZERO
# skid marks: one multimesh in the world, used as a ring buffer
const SKID_MAX := 600
var _skid_mm: MultiMesh
var _skid_next := 0
var _skid_last: Array = [Vector3.INF, Vector3.INF]
var _skid_prev_pos := Vector3.ZERO
var _skid_prev_speed := 0.0
var _squeal := 0.0
var _skid_prev_v := Vector3.ZERO
var _skid_lat_acc := 0.0
var _grounded := 0
var _parked_time := 0.0
var _prev_vel := Vector3.ZERO
var rubber := false                # there's a tyre round it: it bounces, and it doesn't get dents (a bumper car)
var last_dv := 0.0  # host: this step's change in velocity (straps snap on big ones)
var _ramp_pivot: Node3D
var _ramp_body: AnimatableBody3D
var _ramp_shape: CollisionShape3D
var _tailgate: CollisionShape3D
var _tailgate_proxy: CollisionShape3D
var _proxy: AnimatableBody3D
var _engine: Node3D   # EngineSound
var _steering_wheel: Node3D
var _steering_base: Transform3D
var _ray_exclude: Array[RID] = []
var _damage_shown := 0
var _heard := false   # guest: the host has told us about this vehicle
var _comp: Array = [0.0, 0.0, 0.0, 0.0]   # spring compression per physics wheel (for the visuals)
# crashes: what the body (not the wheels) last bumped into sideways, and where
var _hit_obj: Object = null
var _hit_pos := Vector3.INF
var _hit_frame := -100
var _pend_dv := 0.0            # a crash waiting a frame for the physics to say what it hit
var _pend_vel := Vector3.ZERO
var _pend_dvec := Vector3.ZERO
var _pend_frame := 0
var _crash_cd := 0.0
var _rough := 0.0                # host: seconds of rubble under its wheels (it hardly gets any grip on it)
var _ploughed := 0.0             # host: speed left behind in walls since the last dent
var seen_velocity := Vector3.ZERO   # guest: how fast the host's one is going, from where it was
var dents := 0.0               # how bent the truck is (all the dents' depths added up)
var limp := 0.0                # host: engine power lost to crashes (0 .. 0.35)
var burnt := false             # blew up (boom.gd): it's a wreck, nobody drives it any more
var hurt := 0.0                # host: how much it has taken (boom.gd: enough of it, and it burns)

## What this vehicle is and how big. These are the truck's; the ship, the train and the
## plane (scripts that extend this one) set their own in _build().
var kind := "truck"
var cargo_lo := Vector3(-W / 2, 0.4, -L / 2)       # the cargo space, in the vehicle's frame
var cargo_hi := Vector3(W / 2, 3.1, L / 2 + 0.2)
var seat_spots: Array = SEATS
var door_spots: Array = DOORS
var hull_c := HULL_C
var hull_e := HULL_E
var sweep_lo := Vector3(-W * 0.5 - 0.08, 0.15, -4.5)   # what it ploughs through (Smash)
var sweep_hi := Vector3(W * 0.5 + 0.08, 3.25, L * 0.5 + 0.15)
var ramp_frame := Transform3D(Basis(), HINGE)        # the ramp's hinge; its +z points out
var ramp_size := Vector2(W - 0.04, 2.4)
var ramp_open_angle := RAMP_OPEN
var ramp_closed_angle := RAMP_CLOSED
var engine_kind := "truck"   # which engine it sounds like (EngineSound.LOOPS); "" = none (a bicycle)
var chase_back := 0.0         # how far behind it the camera is (0: by the size of its body)
var chase_high := 0.0         # ...and how much higher up it looks
var chase_cam := false        # the view you start with: from behind (a car off the street, a bicycle) or from the seat (V changes it)
var rider_scale := 1.0        # how big the crew look in the seats (a small car is a squeeze)
var grip_r := 0.0             # the steering wheel's radius, if there are hands to put on it
var grip_turn := 0.7          # how far round the hands go with it before they slide
var mitten := 0.62            # the size of your own hands as you see them from the seat
var wheel_turn := 4.0         # how far it turns for the front wheels' angle
var smashes := true           # ploughs through lamp posts and fences (a bicycle doesn't)
var skid_spots: Array = [Vector3(-1.05, 0.0, 1.55), Vector3(1.05, 0.0, 1.55)]   # the driven wheels (skid marks)
var gear_top: Array = GEAR_TOP
var top_speed := MAX_SPEED
var home := Transform3D.IDENTITY   # where it's put back if it ends up in the sea
var last_active := 0.0             # host: when it last moved or had someone in it (snapshots)
var engine_pos := Vector3(0, 1.0, -3.6)
var horn_sound := "airhorn"
var horn_pitch := 1.0
var nose_point := Vector3(0, 1.2, -4.4)   # the front (what it smashes shop windows and poles with)
var steam_spots: Array = [Vector3(0.3, 1.4, -4.0), Vector3(-0.4, 1.2, -4.0), Vector3(0, 2.4, -3.0)]
## The open ramp rests on whatever is under its far end (the ship's and the plane's do).
var ramp_fits_ground := false
var _steaming := 0

## What the workshop's done to it (tuning.gd). On one that's never been there everything's 1.
var tune := {}
var extras: Node3D            # what's screwed to its outside
var t_push := 1.0             # the engine: how hard it pushes,
var t_top := 1.0              # how fast it goes,
var t_front := 0.0            # and how much of that the front wheels do
var t_brake := 1.0
var t_hand := 0.0             # host: how good whoever's driving is at it, 0..1
var t_grip := 1.0             # the tyres: how much they hold,
var t_side := 1.0             # how stiffly, sideways,
var t_tail := 1.0             # and at the back
var t_studs := false          # (ice and rubble don't bother them)
var t_tank := 0.0             # nitro: seconds of it,
var nitro := 0.0              # what's left,
var gas := false              # (host input: they're asking for it)
var boosting := false         # and there it goes
var bay := -1                 # it's theirs, and lives in this bay of the depot (garage.gd)
var _jets: Node3D
var _lights_out: Array = [false, false]   # headlights smashed (left, right)

const SEA_LEVEL := -1.2    # the water (islands.gd SEA_Y)

## The outside of the truck (local): centre and half size, bumpers and mirrors aside.
const HULL_C := Vector3(0, 1.775, -0.95)
const HULL_E := Vector3(1.2, 1.425, 3.25)


func setup(w: Node, host: bool) -> void:
	world = w
	is_host = host
	name = "Truck"
	add_to_group("truck")
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 8
	process_physics_priority = -10
	# Collision layers: 1 world/items, 2 truck body, 4 truck proxy, 8 players.
	# Players never touch the dynamic truck body (a character would shove 1.8 tonnes around);
	# they walk on a kinematic proxy with the same shapes that follows the truck exactly.
	collision_layer = 2
	collision_mask = 1 | 2 | 32  # 2: each other, 32: walls only trucks run into (the rail gate)
	_proxy = AnimatableBody3D.new()
	_proxy.sync_to_physics = false
	_proxy.top_level = true
	_proxy.collision_layer = 4
	_proxy.collision_mask = 0
	add_child(_proxy)
	_build()
	_ray_exclude = [get_rid()]
	if _ramp_body != null:
		_ray_exclude.append(_ramp_body.get_rid())

	if engine_kind != "":
		_engine = EngineSound.new()
		_engine.position = engine_pos
		add_child(_engine)
		_engine.setup(engine_kind, {"truck": 6.0, "car": 4.5}.get(engine_kind, 10.0))
		_engine.volume_db = {"truck": -2.0, "car": -2.0, "hum": -10.0, "train": 0.0, "ship": 0.0, "plane": 1.0}.get(engine_kind, 0.0)

	if not is_host:
		Art.follow(self)
		contact_monitor = false
	Art.smooth(self)
	for t in _toys:
		(t[0] as Node3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if _ramp_pivot != null:
		_ramp_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON


## The truck itself: its model and shapes, the lights and the ramp.
func _build() -> void:
	mass = 1800.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.65, -1.0)
	linear_damp = 0.05
	angular_damp = 0.4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	physics_material_override = pm

	_dress()
	_add_toys()
	for body in [self, _proxy]:
		Art.shape_box(body, Vector3(0, 0.75, 0), Vector3(W, 0.12, L))
		Art.shape_box(body, Vector3(-W / 2, 1.95, 0), Vector3(0.1, 2.4, L))
		Art.shape_box(body, Vector3(W / 2, 1.95, 0), Vector3(0.1, 2.4, L))
		Art.shape_box(body, Vector3(0, 1.95, -L / 2), Vector3(W, 2.4, 0.1))
		Art.shape_box(body, Vector3(0, 3.15, 0), Vector3(W + 0.1, 0.1, L + 0.1))
		Art.shape_box(body, Vector3(0, 1.45, -3.2), Vector3(W, 1.95, 1.8))
		Art.shape_box(body, Vector3(0, 0.52, -0.6), Vector3(2.0, 0.34, 6.2))
		Art.shape_box(body, Vector3(0, 2.83, -2.75), Vector3(W, 0.72, 1.15))  # the box over the cab
	_tailgate = Art.shape_box(self, Vector3(0, FLOOR_Y + 1.2, L / 2 + 0.05), Vector3(W, 2.4, 0.08))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(0, FLOOR_Y + 1.2, L / 2 + 0.05), Vector3(W, 2.4, 0.08))

	_add_exhaust(Vector3(-0.52, 0.34, 2.6))
	# a dome light in the cargo box, so you can see what you're strapping down
	var dome := OmniLight3D.new()
	dome.light_color = Color("#FFE9C7")
	dome.light_energy = 0.9
	dome.omni_range = 4.5
	dome.shadow_enabled = false
	dome.position = Vector3(0, 2.9, 0.2)
	add_child(dome)
	# headlights: dark by day, on for night jobs
	for sx in [-0.8, 0.8]:
		_add_headlight(Vector3(sx, 1.02, -4.25), sx < 0.0, 32.0, false)
	_ramp_collider()


## Its looks: the model, in one piece till the first knock.
func _dress() -> void:
	model = CarModel.make("truck_movers", null, true)
	model.set_range(220.0)
	add_child(model)
	_steering_wheel = model.steering
	_steering_base = model.steering_at
	grip_r = 0.2


## Nobody can drive behind a windscreen that's white all over: whoever's at the wheel knocks it out.
func _knock_out(panes: Array, seed: int) -> void:
	for g in panes:
		if not is_instance_valid(g) or not g.has_meta("smashed") or g.has_meta("gone") or g.has_meta("going"):
			continue
		g.set_meta("going", true)
		var pane: WeakRef = weakref(g)
		var me: WeakRef = weakref(self)
		get_tree().create_timer(0.9 + 0.1 * (absi(seed) % 13)).timeout.connect(func() -> void:
			var it = pane.get_ref()
			var v = me.get_ref()
			if it != null and v != null and it.is_inside_tree():
				Crumple.drop_glass(it, v.linear_velocity * 0.6, seed))


## As good as new (the wreck's towed away, and there's another one).
func mend() -> void:
	Crash.unfold(self, [_proxy])
	if model != null:
		remove_child(model)
		model.queue_free()
	burnt = false
	dents = 0.0
	hurt = 0.0
	limp = 0.0
	wheel_off = [false, false, false, false]
	_lost = 0
	_steaming = 0
	_damage_shown = crashes
	_lights_out = [false, false]
	_dress()
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for t in _toys:
		(t[0] as Node3D).visible = true
	_apply_lights()
	if not tune.is_empty():
		Tuning.dress(self, tune)


## It blew up: black, no glass, and a good deal of it lying about.
func burn_out(late := false, seed := 0) -> void:
	burnt = true
	limp = 1.0
	hurt = 0.0
	throttle = 0.0
	steer_input = 0.0
	_lights_out = [true, true]
	_apply_lights()
	if kind != "truck":
		return
	model.burn_out(self, late, seed)
	_steering_wheel = model.steering
	_count_wheels()
	for t in _toys:
		(t[0] as Node3D).visible = false


## Which of its physics wheels still have a wheel on.
func _count_wheels() -> void:
	if not model.pieces:
		return
	var on := func(n: String) -> bool: return model.bit(n) != null
	wheel_off = [not on.call("WheelFL"), not on.call("WheelFR"), not on.call("WheelRL") and not on.call("WheelML"), not on.call("WheelRR") and not on.call("WheelMR")]


## A headlight (a spot that's dark by day) and its glowing lens.
func _add_headlight(at: Vector3, shadow: bool, energy_range := 32.0, lens := true) -> void:
	var hl := SpotLight3D.new()
	hl.light_color = Color("#FFF1D6")
	hl.light_energy = 0.0
	hl.spot_range = energy_range
	hl.spot_angle = 34.0
	hl.spot_attenuation = 0.7
	hl.shadow_enabled = shadow
	hl.position = at
	hl.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	add_child(hl)
	_headlights.append(hl)
	if not lens:
		_headlights.append(null)   # (the model's own lamps light up)
		return
	var bulb := Art.mesh_box(self, at + Vector3(0, 0, 0.05), Vector3(0.36, 0.2, 0.04), Art.glow(Color("#FFF4DC"), 3.0))
	bulb.visible = false
	_headlights.append(bulb)


## The loading ramp (down when parked, up as the tailgate when driving): a panel on a hinge
## at ramp_frame, and, while it's down, a walkable collider on a kinematic body of its own.
func _make_ramp(m: Material, slats: int, slat_gap: float) -> void:
	_ramp_pivot = Node3D.new()
	_ramp_pivot.transform = ramp_frame
	add_child(_ramp_pivot)
	Art.mesh_box(_ramp_pivot, Vector3(0, -0.04, ramp_size.y * 0.5), Vector3(ramp_size.x, 0.08, ramp_size.y), m)
	for i in slats:
		Art.mesh_box(_ramp_pivot, Vector3(0, 0.005, 0.3 + i * slat_gap), Vector3(ramp_size.x - 0.26, 0.02, 0.05), Art.flat(Color("#8E949C"), 0.5, 0.6))
	_ramp_collider()


func _ramp_collider() -> void:
	_ramp_body = AnimatableBody3D.new()
	_ramp_body.sync_to_physics = false
	_ramp_body.top_level = true
	_ramp_shape = Art.shape_box(_ramp_body, Vector3(0, -0.04, ramp_size.y * 0.5), Vector3(ramp_size.x, 0.08, ramp_size.y))
	add_child(_ramp_body)
	add_collision_exception_with(_ramp_body)


func place(pos: Vector3, yaw: float) -> void:
	_soaked = 0.0
	_under_t = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	# straight to the physics server as well: the node's own update waits for the next
	# transform flush, and a teleport made after a frame is drawn (a screenshot, say) would lose
	# the race with the body's state sync and snap back where it was
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
	net_xform = global_transform
	_prev_xform = global_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_forget_speed()
	if _proxy != null:
		Art.put_down(_proxy, global_transform)
	if _ramp_body != null:
		Art.put_down(_ramp_body, _ramp_at())
	if is_inside_tree():
		reset_physics_interpolation()


## A teleport (or a flip back onto the wheels) is not a crash: the sudden stop doesn't count.
func _forget_speed() -> void:
	_prev_vel = Vector3.ZERO
	_pend_dv = 0.0
	_crash_cd = 0.2


## Tests and trailer shots: send the truck off at `v` without the kick counting as a crash.
func launch(v: Vector3) -> void:
	linear_velocity = v
	_prev_vel = v
	_pend_dv = 0.0


func driver() -> int:
	return seats[0]


## Can whoever is in it get out right now? (Not out of a plane in the air.)
func can_exit() -> bool:
	return true


## For the HUD: what getting in is called, the keys while seated, and the dial.
func hud_info() -> Dictionary:
	var mph := absf(speed) * 2.237
	var lat := absf(angular_velocity.y * speed)
	var keys := [["WASD", "drive"], ["E", "get out"]]
	if t_tank > 0.0:
		keys.insert(1, ["Shift", "nitro"])
	return {"enter": "drive", "keys": keys, "horn": "honk", "tank": nitro / t_tank if t_tank > 0.0 else -1.0,
		"value": mph, "unit": "mph", "max": 45.0, "danger": mph > 30.0 or lat > 6.0 or absf(global_basis.x.y) > 0.2, "extra": ""}


## Where the cargo goes in: the top of the ramp (the HUD's arrow points here).
func load_point() -> Vector3:
	return global_transform * (ramp_frame.origin + Vector3(0, 0.8, 0))


func seat_of(peer: int) -> int:
	return seats.find(peer)


func seat_transform(i: int) -> Transform3D:
	return global_transform * Transform3D(Basis(), seat_spots[i])


## The frame a rider moves with: the vehicle's own (a bicycle's leans into the corners).
func rider_frame() -> Transform3D:
	return Art.shown(self)


## Where the driver's hands go (left, right; world space): on the rim of the steering wheel,
## going round with it a little way before they slide.
func grips() -> Array:
	if _steering_wheel == null or grip_r <= 0.0:
		return []
	var parent := _steering_wheel.get_parent() as Node3D
	var t: Transform3D = Art.shown(parent) * _steering_base
	var turn := clampf(-steer * wheel_turn, -grip_turn, grip_turn)
	var out: Array = []
	for a in [PI - 0.35 + turn, 0.35 + turn]:
		out.append(t * Vector3(cos(a) * grip_r, 0.012, -sin(a) * grip_r))
	return out


## How far somebody at `pos` is from getting in at door `i`.
func door_distance(i: int, pos: Vector3) -> float:
	return pos.distance_to(door_position(i))


func door_position(i: int) -> Vector3:
	return global_transform * (door_spots[i] as Vector3)


func is_upright() -> bool:
	return global_basis.y.dot(Vector3.UP) > 0.5


## A swimmer at `p`: how far from its side (where a rope ladder would be)? Only ships have one.
func ladder(p: Vector3) -> float:
	if kind != "ship" or p.y > SEA_LEVEL or p.y < SEA_LEVEL - 2.5:
		return INF
	var l: Vector3 = global_transform.affine_inverse() * p - hull_c
	return Vector2(maxf(0.0, absf(l.x) - hull_e.x), maxf(0.0, absf(l.z) - hull_e.z)).length()


## Is somebody standing at `p` standing on it (so that it takes them along)?
func carries(p: Vector3) -> bool:
	return local_cargo_point(p)


func local_cargo_point(p: Vector3) -> bool:
	return in_cargo(global_transform, p)


## The same with the vehicle somewhere else (where the host has it).
func in_cargo(at: Transform3D, p: Vector3) -> bool:
	var l: Vector3 = at.affine_inverse() * p
	return l.x > cargo_lo.x and l.x < cargo_hi.x and l.z > cargo_lo.z and l.z < cargo_hi.z and l.y > cargo_lo.y and l.y < cargo_hi.y


# ---------------------------------------------------------------- in the sea (host)

var _soaked := 0.0          # how full of water it is, 0..1
var _under_t := 0.0         # s since it was full
var _dry: Array = []        # where it was on its wheels lately, the oldest first
var _dry_t := 0.0
var _inside_t := 0.0        # s with somebody still in it under water

## How many seconds it stays afloat.
func _buoyant() -> float:
	return 1.2 if kind == "bike" else 10.0 if kind == "plane" else clampf(11.0 - mass / 1500.0, 6.0, 10.0)


## It floats for a while, nose down where the engine is, fills up and sinks to the bottom. Whoever's in it can get out at
## any time, and is let out at last. Once nobody's about, the tow boat has it (world.gd: on_vehicle_sunk).
func _mind_the_sea(delta: float) -> void:
	var c: Vector3 = global_transform * hull_c
	if c.y - hull_e.y > SEA_LEVEL - 0.1:
		_soaked = maxf(0.0, _soaked - delta * 0.2)
		_under_t = 0.0
		_dry_t += delta
		if _dry_t > 1.0 and is_upright() and _on_wheels():
			_dry_t = 0.0
			if _dry.is_empty() or (_dry[-1] as Transform3D).origin.distance_to(global_position) > 2.5:
				_dry.append(global_transform)
				if _dry.size() > 7:
					_dry.pop_front()
		return
	var tall := maxf(0.5, hull_e.y * 2.0)
	var wet := clampf((SEA_LEVEL - c.y + hull_e.y) / tall, 0.0, 1.0)
	if _soaked <= 0.0 and linear_velocity.length() > 2.0 and kind != "plane":
		world.on_splash(Vector3(c.x, SEA_LEVEL, c.z), clampf(linear_velocity.length() * 0.2, 0.8, 3.0))
	var before := _soaked
	_soaked = minf(1.0, maxf(0.001, _soaked) + delta * (1.0 if wet > 0.2 else 0.3) / _buoyant())
	var half := mass * 9.8 * 0.25
	for sx: float in [-0.8, 0.8]:
		for sz: float in [-0.8, 0.8]:
			var p: Vector3 = global_transform * (hull_c + Vector3(hull_e.x * sx, -hull_e.y, hull_e.z * sz))
			var d := clampf((SEA_LEVEL - p.y) / tall, 0.0, 1.0)
			var full := clampf(_soaked * (1.35 if sz < 0.0 else 1.0), 0.0, 1.0)
			apply_force(Vector3.UP * half * d * lerpf(2.4, 0.55, full), p - global_position)
	linear_velocity *= exp(-delta * wet * (lerpf(1.5, 2.6, _soaked) + 0.10 * linear_velocity.length()))
	angular_velocity *= exp(-delta * wet * lerpf(2.2, 1.3, _soaked))
	if _soaked > 0.8:
		apply_torque(global_basis.y.cross(Vector3.UP) * mass * 3.5 * hull_e.z * 0.5)      # (it settles on its wheels, not on its nose)
	if before < 0.12 and _soaked >= 0.12:
		world.boom.drench("v%d" % world.vehicles.find(self))
	if before < 0.55 and _soaked >= 0.55 and not burnt:
		world.on_vehicle_sinking(self)
	# whoever's still in there when it's over their heads
	var held := false
	for k in seats.size():
		if seats[k] > 0 and (global_transform * (seat_spots[k] as Vector3)).y < SEA_LEVEL - (0.8 if kind != "bike" else 0.1):
			held = true
	_inside_t = _inside_t + delta if held else 0.0
	if _inside_t > (4.0 if kind != "bike" else 0.4):
		_inside_t = 0.0
		world.float_out(self)
	if _soaked < 1.0:
		return
	_under_t += delta
	if int(_under_t / 1.3) != int((_under_t - delta) / 1.3) and _under_t < 9.0:
		world.on_splash(Vector3(c.x + randf_range(-0.8, 0.8), SEA_LEVEL, c.z + randf_range(-0.8, 0.8)), 0.25)      # (bubbles)
	if _under_t < 12.0 or burnt or seats.any(func(id: int) -> bool: return id > 0):
		return
	for p in world.players.values():
		if _under_t < 45.0 and is_instance_valid(p) and (p as Node3D).global_position.distance_to(global_position) < 9.0:
			return
	var back := _way_back()
	_soaked = 0.0
	_under_t = 0.0
	_dry.clear()
	world.on_vehicle_sunk(self, back)


func _on_wheels() -> bool:
	return kind in ["truck", "car", "bike"] and global_position.y > -0.9 and absf(linear_velocity.y) < 1.5


## Where it left the road, if there's room there now.
func _way_back() -> Transform3D:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = hull_e * 1.8
	q.shape = box
	q.collision_mask = 2 | 8
	q.exclude = [get_rid()]
	for t: Transform3D in _dry:
		q.transform = t * Transform3D(Basis(), hull_c + Vector3(0, 0.3, 0))
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return Transform3D(t.basis, t.origin + Vector3(0, 0.25, 0))
	return Transform3D.IDENTITY


# ---------------------------------------------------------------- physics (host)

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "truck tick", 6.0)


## Parked, nobody in it and nobody anywhere near: then now and then is often enough for it.
var _alone := false
var _alone_t := 0
var _dozed := 0.0

func _dozing() -> bool:
	if world == null or not is_host or linear_velocity.length_squared() > 0.02 or crashes > _damage_shown \
			or seats.any(func(id: int) -> bool: return id != 0):
		return false
	var now := Engine.get_physics_frames()
	if now >= _alone_t:
		_alone_t = now + 20
		_alone = true
		for p in world.players.values():
			if is_instance_valid(p) and (p as Node3D).global_position.distance_squared_to(global_position) < 6400.0:
				_alone = false
	return _alone


func _do_physics_process(delta: float) -> void:
	if (Engine.get_physics_frames() + get_index()) % 6 != 0 and _dozing():
		return
	_skids(delta)
	_swing_toys(delta)
	if not is_host:
		var far := global_position.distance_to(net_xform.origin) > 12.0   # (fished out of the sea, put back)
		var was := global_position
		global_transform = net_xform if far else global_transform.interpolate_with(net_xform, 0.4)
		if far:
			reset_physics_interpolation()
		else:
			seen_velocity = seen_velocity.lerp((global_position - was) / maxf(delta, 0.001), 0.3)
	frame_delta = global_transform * _prev_xform.affine_inverse()
	_prev_xform = global_transform
	if is_host:
		t_hand = world.skill(driver(), "wheel" if kind != "plane" else "wings")
	_smash_sweep()

	# ramp: open when parked with nobody driving, closed (tailgate) otherwise
	if is_host:
		var parked := driver() == 0 and absf(speed) < 0.6 and is_upright()
		_parked_time = _parked_time + delta if parked else 0.0
		ramp_open = _parked_time > 0.6
		flipped = not is_upright() and linear_velocity.length() < 3.0
		# crashes: a big change in velocity
		var dvec := linear_velocity - _prev_vel
		var dv := dvec.length()
		last_dv = dv
		var pre := _prev_vel
		_prev_vel = linear_velocity
		_crash_cd -= delta
		_rough = maxf(0.0, _rough - delta)
		if dv > 4.0 and world.is_playing() and _pend_dv <= 0.0 and _crash_cd <= 0.0:
			crashes += 1
			_crash_cd = 0.3
			_pend_dv = dv
			_pend_vel = pre
			_pend_dvec = dvec
			_pend_frame = Engine.get_physics_frames()
		if _pend_dv > 0.0 and (_hit_frame >= _pend_frame or Engine.get_physics_frames() - _pend_frame >= 2):
			var near := _hit_frame >= _pend_frame - 1 and is_instance_valid(_hit_obj)
			var cdv := _pend_dv
			_pend_dv = 0.0
			world.on_truck_crash(cdv, _pend_vel, _pend_dvec, _hit_obj if near else null, _hit_pos if near else Vector3.INF, self)
			_prev_vel = linear_velocity  # it may have been sent on through a wall
	if is_host and not kind in ["ship", "boat", "train", "ride"] and not (get("floats") == true and not burnt and is_upright()):
		_mind_the_sea(delta)
	if ramp_fits_ground and _ramp_pivot != null and ramp_open:
		_fit_ramp()
	if _ramp_shape != null:
		var target := ramp_open_angle if ramp_open else ramp_closed_angle
		ramp_angle = move_toward(ramp_angle, target, delta * 2.2)
		if _ramp_pivot != null:
			_ramp_pivot.transform = ramp_frame * Transform3D(Basis(Vector3.RIGHT, ramp_angle), Vector3.ZERO)
		_ramp_shape.disabled = ramp_angle < ramp_open_angle - 0.05
		if _tailgate != null:
			_tailgate.disabled = ramp_angle > ramp_closed_angle + 0.3
			_tailgate_proxy.disabled = _tailgate.disabled
	_place_ramp_body()


## The open ramp's angle: down to whatever is under its far end (a quay, a platform, the
## tarmac), or hanging down over open water.
func _fit_ramp() -> void:
	var hinge: Vector3 = global_transform * ramp_frame.origin
	var out: Vector3 = (global_basis * ramp_frame.basis * Vector3(0, 0, 1))
	out.y = 0.0
	if out.length() < 0.1:
		return
	out = out.normalized()
	var tip := hinge + out * ramp_size.y * 0.97
	var q := PhysicsRayQueryParameters3D.create(tip + Vector3(0, 1.2, 0), tip - Vector3(0, 4.0, 0), 1)
	q.exclude = _ray_exclude
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(q)
	# a thing carried over its end (or dropped on it) isn't the ground: the ramp would swing up
	# into it and knock it flying. Look past loose things for the quay underneath.
	var past: Array[RID] = _ray_exclude.duplicate()
	var tries := 0
	while not hit.is_empty() and hit["collider"] is RigidBody3D and tries < 6:
		past.append(hit["rid"])
		q.exclude = past
		hit = space.intersect_ray(q)
		tries += 1
	var want := deg_to_rad(65.0)
	if not hit.is_empty():
		var drop: float = hinge.y - float(hit["position"].y) - 0.02
		want = asin(clampf(drop / ramp_size.y, -0.5, 0.97))
	ramp_open_angle = lerpf(ramp_open_angle, want, 0.2)


func _place_ramp_body() -> void:
	if _proxy != null:
		_proxy.global_transform = global_transform
	if _ramp_body != null:
		_ramp_body.global_transform = _ramp_at()


func _ramp_at() -> Transform3D:
	return global_transform * ramp_frame * Transform3D(Basis(Vector3.RIGHT, ramp_angle), Vector3.ZERO)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not is_host:
		return
	_contacts(state)
	_drive(state)


## What a wheel stands on, if that's something that may move itself: the deck of a ship, the floor
## of a big plane, somebody else's roof.
func _carrier(on: Object) -> RigidBody3D:
	var b := on as RigidBody3D
	return b if b != null and not b.freeze else null


## How fast the ground under a wheel is going.
static func _carried(b: RigidBody3D, p: Vector3) -> Vector3:
	return b.linear_velocity + b.angular_velocity.cross(p - b.global_transform * b.center_of_mass) if b != null else Vector3.ZERO


## It feels our weight.
static func _press(b: RigidBody3D, f: Vector3, p: Vector3) -> void:
	if b != null and b.mass > 400.0:
		b.apply_force(-f, p - b.global_position)


## The truck's driving: springs and tyres on six raycast wheels, engine, brakes, steering.
## Slowly up something steep: that's what the first gear's for. (`up`: how the nose points.)
func uphill(up: float) -> float:
	return 1.0 + 0.8 * clampf(up * 5.0 - 0.4, 0.0, 1.0) * clampf(1.5 - speed / 5.0, 0.0, 1.0)


func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd_body := -xf.basis.z
	speed = state.linear_velocity.dot(fwd_body)
	_squirt(dt)
	var push := t_push * (NITRO_PUSH if boosting else 1.0)
	var top := MAX_SPEED * t_top * (NITRO_TOP if boosting else 1.0)
	# Keyboard steering is all-or-nothing, so the lock shrinks with speed: at town speeds a
	# full turn stays a sane ~0.4 g. Floor it past ~45 km/h and yank the wheel, though,
	# and the corner asks for more than a tall box truck can give. Over she goes.
	var v_abs := absf(speed)
	var a_lat := lerpf(4.0, 10.0, clampf((v_abs - 10.0) / 4.0, 0.0, 1.0))
	var max_steer := clampf(atan(WHEELBASE * a_lat / maxf(v_abs * v_abs, 0.01)), 0.12, 0.6)
	var target := steer_input * max_steer
	# turning in is gradual (slower at speed), letting go snaps back to centre
	var rate := lerpf(1.6, 0.7, clampf(v_abs / MAX_SPEED, 0.0, 1.0))
	if absf(target) < absf(steer) or signf(target) != signf(steer):
		rate = 2.6
	steer = move_toward(steer, target, dt * rate)
	var space := state.get_space_state()
	var com := xf * center_of_mass
	_grounded = 0
	var hits: Array = []
	for i in WHEELS.size():
		var wl: Vector3 = WHEELS[i]
		var wr := WHEEL_R if not wheel_off[i] else WHEEL_R * 0.45   # (down on the hub)
		var mount := xf * (wl + Vector3(0, SUSP_MAX - 0.15, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (SUSP_MAX + wr), 1 | 2)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			hits.append(null)
			continue
		var spring_len: float = mount.distance_to(hit["position"]) - wr
		_comp[i] = SUSP_MAX - spring_len
		hits.append([hit["position"], mount, _carrier(hit["collider"]), ICE * (3.2 if t_studs else 1.0) if (hit["collider"] as Object).has_meta("ice") else MU * t_grip * (1.0 + 0.14 * t_hand)])
	for i in WHEELS.size():
		if hits[i] == null:
			continue
		_grounded += 1
		var p: Vector3 = hits[i][0]
		var mount: Vector3 = hits[i][1]
		var x: float = _comp[i]
		var r := p - com
		var v := state.linear_velocity + state.angular_velocity.cross(r) - _carried(hits[i][2], p)
		# anti-roll bar: the wheel on the other end of the axle pushes back
		var other := i ^ 1
		var arb: float = ARB_K * (x - float(_comp[other])) if hits[other] != null else 0.0
		var load := maxf(0.0, SPRING_K * x - DAMP_C * v.dot(up) + arb)
		state.apply_force(up * load, mount - xf.origin)
		# tyre
		var front := i < 2
		var fwd := fwd_body.rotated(up, -steer) if front else fwd_body
		var side := fwd.cross(up)
		var v_side := v.dot(side)
		var v_fwd := v.dot(fwd)
		var lat_k := LAT_K * t_side * (0.3 if (handbrake and not front) else 1.0) * (1.0 if front else t_tail)
		var f_lat := -v_side * lat_k
		var f_long := -v_fwd * 25.0
		if wheel_off[i]:
			# metal on tarmac: it drags, and it neither steers nor drives
			f_long = -signf(v_fwd) * minf(load * 0.5, absf(v_fwd) * mass * 0.25 / dt)
			state.apply_force(side * f_lat * 0.35 + fwd * f_long, p - xf.origin)
			continue
		var share := t_front if front else 1.0 - t_front
		if share > 0.0:
			if throttle > 0.0 and speed < top * (1.0 - limp * 0.5):
				f_long += throttle * ENGINE * 0.5 * push * share * (1.0 - limp) * uphill(fwd_body.y) * (1.0 if _rough <= 0.0 or t_studs else 0.15)
			elif throttle < 0.0 and speed > -MAX_REVERSE and speed < 1.0:
				f_long += throttle * ENGINE * 0.35
		if (throttle < 0.0 and speed > 1.0) or (throttle > 0.0 and speed < -1.0):
			f_long += -signf(v_fwd) * BRAKE * t_brake * 0.25
		if handbrake and not front:
			f_long += -signf(v_fwd) * minf(BRAKE * 0.4, absf(v_fwd) * mass * 0.25 / dt)
		if driver() != 0 and throttle == 0.0 and not handbrake and absf(v_fwd) < 0.4:
			# hill hold: stopped with no pedals, it stays stopped instead of creeping
			f_long += -v_fwd * mass * 0.25 / dt * 0.5
		if driver() == 0 and absf(v_fwd) < 3.0:
			# parking brake: nobody in the seat, the truck stays put
			f_long += -v_fwd * mass * 0.25 / dt * 0.5
		var f := side * f_lat + fwd * f_long
		var max_f: float = float(hits[i][3]) * load
		if f.length() > max_f:
			f = f.normalized() * max_f
		state.apply_force(f, p - xf.origin)
		_press(hits[i][2], up * load + f, p)


## Remembers what the body is touching sideways (the ground and the cargo don't count):
## the thing it pushes on hardest, and roughly the middle of that contact.
func _contacts(state: PhysicsDirectBodyState3D) -> void:
	var n := state.get_contact_count()
	if n == 0:
		return
	var best := -1.0
	var obj: Object = null
	for ci in n:
		if absf(state.get_contact_local_normal(ci).y) > 0.75:
			continue
		var co := state.get_contact_collider_object(ci)
		if co is Node and (co as Node).is_in_group("items") or co is CollisionObject3D and (co as CollisionObject3D).collision_layer & collision_mask == 0:
			continue      # (what's lying about gives way to it, not it to that)
		var imp := state.get_contact_impulse(ci).length()
		if imp > best:
			best = imp
			obj = co
	if obj == null:
		return
	var sum := Vector3.ZERO
	var wsum := 0.0
	for ci in n:
		if state.get_contact_collider_object(ci) != obj or absf(state.get_contact_local_normal(ci).y) > 0.75:
			continue
		var w := state.get_contact_impulse(ci).length() + 0.001
		sum += state.get_contact_collider_position(ci) * w
		wsum += w
	_hit_obj = obj
	_hit_pos = sum / wsum
	_hit_frame = Engine.get_physics_frames()


## How much of its engine it has lost by now.
func wear() -> float:
	return clampf((dents - 0.5) * 0.4, 0.0, 0.35) + 0.05 * _lost


## The point on the outside of the truck (local) in direction `d` from its middle.
func hull_point(d: Vector3) -> Vector3:
	var t := INF
	for i in 3:
		if absf(d[i]) > 0.0001:
			t = minf(t, hull_e[i] / absf(d[i]))
	return hull_c + d * t if t != INF else hull_c


## A local point brought inside the hull's box.
func into_hull(p: Vector3) -> Vector3:
	return hull_c + (p - hull_c).clamp(-hull_e, hull_e)


# ---------------------------------------------------------------- visuals

static var _made := {}       # small things made in code: name -> their one mesh
static var _tints: StandardMaterial3D

## Something small out of several bits, as one mesh with its colours in the corners.
static func _one(key: String, make: Callable) -> MeshInstance3D:
	if not _made.has(key):
		if _tints == null:
			_tints = StandardMaterial3D.new()
			_tints.vertex_color_use_as_albedo = true
			_tints.vertex_color_is_srgb = true
			_tints.roughness = 0.65
		var src: Node3D = make.call()
		var m := Art.merge_mesh(src, [], false)
		src.free()
		for s in m.get_surface_count():
			m.surface_set_material(s, _tints)
		_made[key] = m
	var mi := MeshInstance3D.new()
	mi.mesh = _made[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 14.0
	return mi


static func _turned(on: Node3D, m: PrimitiveMesh, col: Color, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Art.flat(col, 0.7)
	mi.position = at
	on.add_child(mi)


## A pine-tree air freshener under the roof and a bobblehead mover on the dashboard.
func _add_toys() -> void:
	# air freshener: pivot at the roof, hangs down
	var hang := Node3D.new()
	hang.position = Vector3(0.3, 2.22, -3.8)
	hang.scale = Vector3.ONE * 0.6
	add_child(hang)
	hang.add_child(_one("freshener", func() -> Node3D:
		var on := Node3D.new()
		Art.mesh_box(on, Vector3(0, -0.09, 0), Vector3(0.006, 0.18, 0.006), Art.flat(Color("#F4F1EA"), 0.9), Basis(), 0.0)
		for k in 3:
			var pm := PrismMesh.new()
			pm.size = Vector3(0.062 + 0.018 * k, 0.07, 0.008)
			_turned(on, pm, Color("#2FA35B").darkened(0.08 * k), Vector3(0, -0.21 - 0.042 * k, 0))
		Art.mesh_box(on, Vector3(0, -0.342, 0), Vector3(0.018, 0.03, 0.008), Art.flat(Color("#7A4A2B"), 0.8), Basis(), 0.0)
		return on))
	_toys.append([hang, Vector2.ZERO, Vector2.ZERO, 30.0, 0.6, 0.25])
	# bobblehead: a little mover with a big head on a spring
	var base := Node3D.new()
	base.position = Vector3(0.8, 1.325, -3.8)
	base.scale = Vector3.ONE * 0.75
	add_child(base)
	base.add_child(_one("bobble", func() -> Node3D:
		var on := Node3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 16
		cm.rings = 1
		cm.top_radius = 0.022
		cm.bottom_radius = 0.03
		cm.height = 0.07
		_turned(on, cm, Color("#2E6BFF"), Vector3(0, 0.035, 0))
		var foot := CylinderMesh.new()
		foot.radial_segments = 16
		foot.rings = 1
		foot.top_radius = 0.036
		foot.bottom_radius = 0.038
		foot.height = 0.008
		_turned(on, foot, Color("#26282E"), Vector3(0, 0.004, 0))
		return on))
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.075, 0)
	base.add_child(neck)
	neck.add_child(_one("bobble head", func() -> Node3D:
		var on := Node3D.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 20
		sm.rings = 10
		sm.radius = 0.04
		sm.height = 0.08
		_turned(on, sm, Color("#F2C9A0"), Vector3(0, 0.04, 0))
		var cap := SphereMesh.new()
		cap.radial_segments = 20
		cap.rings = 6
		cap.radius = 0.042
		cap.height = 0.042
		cap.is_hemisphere = true
		_turned(on, cap, Color("#2E5AAC"), Vector3(0, 0.055, 0))
		for sx in [-1, 1]:
			# eyes on the driver's side
			Art.mesh_box(on, Vector3(sx * 0.014, 0.048, 0.037), Vector3(0.008, 0.012, 0.004), Art.flat(Color("#1B1F2A"), 0.5), Basis(), 0.0)
		return on))
	# inverted: a stiff spring holding the head up
	_toys.append([neck, Vector2.ZERO, Vector2.ZERO, 140.0, 0.25, -0.08])


var _exhaust: GPUParticles3D

func _add_exhaust(at: Vector3, _dir := Vector3(0, 0.4, 1), big := 1.0) -> void:
	if world == null or world.get("boom") == null:
		return
	_exhaust = world.boom.plume("fumes", self, at, int(20 + big * 6.0), 1.4 + big * 0.4, big)


func _swing_toys(delta: float) -> void:
	if delta <= 0.0:
		return
	var v := linear_velocity if is_host else Vector3.ZERO
	if not is_host:
		v = (global_position - _toy_last_pos) / delta
		_toy_last_pos = global_position
	var acc := (v - _toy_prev_vel) / delta
	_toy_prev_vel = v
	acc = acc.limit_length(40.0)
	# felt acceleration in the truck's frame (gravity included, so tipping shows too)
	var local := global_basis.inverse() * (acc + Vector3(0, 9.8, 0))
	for t in _toys:
		var ang: Vector2 = t[1]
		var av: Vector2 = t[2]
		var k: float = t[3]
		var damp: float = t[4]
		var length: float = t[5]
		# x = pitch (forward/back), y = roll (left/right)
		var push := Vector2(local.z, -local.x) / 9.8 * signf(length) * (1.0 if length > 0.0 else 1.6)
		av += (-(ang - push) * k - av * damp * sqrt(k) * 2.0) * delta
		ang += av * delta
		ang = ang.clamp(Vector2(-0.9, -0.9), Vector2(0.9, 0.9))
		t[1] = ang
		t[2] = av
		var n: Node3D = t[0]
		n.rotation = Vector3(ang.x, 0, ang.y)


func _skids(delta: float) -> void:
	if delta <= 0.0 or not is_inside_tree() or not (kind == "truck" or kind == "car"):
		return
	var v := (global_position - _skid_prev_pos) / delta
	_skid_prev_pos = global_position
	if v.length() > 30.0:
		# teleported (placed / respawned): start over
		_skid_prev_v = Vector3.ZERO
		_skid_lat_acc = 0.0
		_skid_prev_speed = 0.0
		_skid_last = [Vector3.INF, Vector3.INF]
		return
	var fwd_speed := v.dot(-global_basis.z)
	var lat := absf(v.dot(global_basis.x))
	var decel := (absf(_skid_prev_speed) - absf(fwd_speed)) / delta
	_skid_prev_speed = fwd_speed
	var acc := ((v - _skid_prev_v) / delta).limit_length(30.0)
	_skid_prev_v = v
	_skid_lat_acc = lerpf(_skid_lat_acc, absf(acc.dot(global_basis.x)), minf(1.0, delta * 8.0))
	var on_ground := _grounded >= 2 if is_host else global_basis.y.y > 0.8
	var skidding := global_basis.y.y > 0.6 and on_ground and v.length() > 3.0 and v.length() < 30.0 \
			and (lat > 1.8 or decel > 6.0 or _skid_lat_acc > 5.0)
	_squeal -= delta
	if skidding and _squeal <= 0.0 and (lat > 2.6 or decel > 6.5 and decel < 25.0 or _skid_lat_acc > 6.5) and is_instance_valid(world) and world.get("sfx") != null:
		_squeal = 0.95
		world.sfx.play_at("screech", global_position, clampf(-15.0 + v.length() * 0.55, -13.0, -4.0), randf_range(0.93, 1.07) * (0.84 if kind == "truck" else 1.0))
	if not skidding:
		_skid_last = [Vector3.INF, Vector3.INF]
		return
	if _skid_mm == null:
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "SkidMarks"
		_skid_mm = MultiMesh.new()
		_skid_mm.transform_format = MultiMesh.TRANSFORM_3D
		_skid_mm.use_colors = true
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 1.0)
		qm.orientation = PlaneMesh.FACE_Y
		_skid_mm.mesh = qm
		_skid_mm.instance_count = SKID_MAX
		_skid_mm.visible_instance_count = 0
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.08, 0.09, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.95
		mmi.multimesh = _skid_mm
		mmi.material_override = m
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(mmi)
		mmi.global_transform = Transform3D.IDENTITY
	for side in 2:
		var local: Vector3 = skid_spots[side]
		var p := global_transform * local
		p.y = 0.018 + side * 0.001
		var last: Vector3 = _skid_last[side]
		if last == Vector3.INF:
			_skid_last[side] = p
			continue
		var d := p - last
		d.y = 0.0
		if d.length() < 0.25:
			continue
		var dir := d.normalized()
		var b := Basis(dir.cross(Vector3.UP).normalized(), Vector3.UP, -dir).orthonormalized()
		b = b.scaled(Vector3(1, 1, d.length() + 0.05))
		var mid := (p + last) * 0.5
		mid.y = p.y
		_skid_mm.set_instance_transform(_skid_next, Transform3D(b, mid))
		_skid_mm.set_instance_color(_skid_next, Color(1, 1, 1, clampf(maxf(maxf(lat / 4.0, decel / 12.0), _skid_lat_acc / 9.0), 0.35, 1.0)))
		_skid_next = (_skid_next + 1) % SKID_MAX
		_skid_mm.visible_instance_count = maxi(_skid_mm.visible_instance_count, _skid_next if _skid_mm.visible_instance_count < SKID_MAX else SKID_MAX)
		_skid_last[side] = p


## Host: trees, lamp posts, fences, bus stops... in the way at speed give way (the guests hear
## which ones, see street.gd); the truck loses the speed it took to plough through.
func _smash_sweep() -> void:
	if world == null or not smashes:
		return
	if not is_host:
		if kind in ["car", "truck"]:
			Crash.sweep(world, self, get_physics_process_delta_time(), true)
		return
	world.not_us = driver() < 0        # (what the police knock down, they pay for)
	_sweep_up()
	world.not_us = false


## Standing against a post with the foot down: after a moment it's the post that gives.
const PUSH_FOR := 0.8                  # s
const PUSH_LIKE := 9.0                 # m/s: ...as if it had been hit this fast
var _push_t := 0.0

func _push_on(delta: float) -> void:
	if not kind in ["car", "truck"] or absf(throttle) < 0.6 or driver() == 0 or linear_velocity.length() > 0.9 or not is_upright():
		_push_t = 0.0
		return
	_push_t += delta
	if _push_t < PUSH_FOR:
		return
	_push_t = PUSH_FOR * 0.5
	Smash.sweep(world, global_transform, sweep_lo, sweep_hi, -global_basis.z * signf(throttle) * PUSH_LIKE * minf(1.0, mass / 1500.0), mass, Crash.plan_of(self))


func _sweep_up() -> void:
	if kind != "ship" and kind != "boat":
		Crash.sweep(world, self, get_physics_process_delta_time())
	var v := linear_velocity
	if rubber and v.length() < 8.0:
		return         # (it only bounces off things)
	var lost := Smash.sweep(world, global_transform, sweep_lo, sweep_hi, v, mass, Crash.plan_of(self) if kind in ["car", "truck"] else PackedVector2Array())
	if lost > 0.0:
		linear_velocity -= v.normalized() * lost
		_prev_vel = linear_velocity
		if lost > 0.5 and Smash.hit_at != Vector3.INF:
			# (a post leaves a deep narrow dent, right where it went in)
			world.on_ploughed(self, clampf(lost * 2.6 + 1.5, 3.0, 9.0), -v.normalized() * lost, Smash.hit_at, clampf(Smash.hit_r + 0.45, 0.55, 1.3))
	_push_on(get_physics_process_delta_time())
	# trees: the same, if it's fast enough
	var woods = world.anchors.get("woods")
	if woods != null and kind != "ship":
		v = linear_velocity
		var cost: float = woods.ram(self, get_physics_process_delta_time())
		if cost > 0.0:
			linear_velocity -= v.normalized() * cost
			_prev_vel = linear_velocity
			if cost > 0.4:
				world.on_ploughed(self, clampf(cost * 2.4 + 2.0, 3.0, 9.0), -v.normalized() * cost, woods.hit_at, clampf(woods.hit_r + 0.4, 0.5, 1.2))
	# walls: they come apart where it goes through them, just before it does
	if world.shells != null and kind != "ship":
		v = linear_velocity
		var slow: Vector3 = world.shells.plough(self, hull_c - hull_e, hull_c + hull_e, get_physics_process_delta_time())
		if slow != Vector3.ZERO:
			linear_velocity -= slow
			_prev_vel = linear_velocity   # (that's not a crash: it went through)
			_through(v, slow.length())


## Went through a wall, `slow` m/s slower for it: the nose gets it, and you feel it.
func _through(v: Vector3, slow: float) -> void:
	if slow < 0.5:
		return
	_rough = clampf(slow * 0.22, 0.25, 1.1)
	_ploughed += slow
	if _crash_cd > 0.0 or _ploughed < 1.6:
		return
	_crash_cd = 0.25
	var f := v.normalized()
	var at := global_transform * hull_point(global_basis.inverse() * f)
	world.on_ploughed(self, clampf(_ploughed * 1.8, 3.0, 9.0), -f * _ploughed, at)
	_ploughed = 0.0


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_process(delta)
	Net.slow(t0, "truck frame", 6.0)


func _do_process(delta: float) -> void:
	if crashes > _damage_shown:
		_damage_shown += 1
		_show_damage(_damage_shown)
		get_tree().call_group("flocks", "scare_from", global_position)
	_dozed += delta
	if (Engine.get_process_frames() + get_index()) % 8 != 0 and _dozing():
		return
	_animate(_dozed)
	if extras != null:
		Tuning.alive(self, _dozed, world.time if world != null else 0.0)
	if t_tank > 0.0:
		_blaze(_dozed)
	_dozed = 0.0


## The wheels turning, the steering wheel, the exhaust and the engine's sound.
func _animate(delta: float) -> void:
	if kind == "truck":
		_spin += speed * delta / 0.42
		for i in 6:
			# wheels follow the springs: 0.15 m is the resting compression (the two behind one another share one)
			var x: float = _comp[i if i < 4 else i - 2]
			_lifts[i] = lerpf(_lifts[i], clampf(x - 0.15, -0.15, 0.06) if is_host else 0.0, minf(1.0, delta * 25.0))
		model.roll(_spin, steer, _lifts)
		_ramp_seen = move_toward(_ramp_seen, ramp_angle, delta * 2.6)
		model.turn("Ramp", Basis(Vector3.RIGHT, _ramp_seen))
		_show_lights(delta)
	if _steering_wheel != null and is_instance_valid(_steering_wheel):
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.UP, -steer * wheel_turn), Vector3.ZERO)
	var driving := driver() != 0
	if _exhaust != null:
		_exhaust.emitting = driving and is_upright()
		_exhaust.speed_scale = 1.0 + absf(throttle) * 0.9
		_exhaust.amount_ratio = 0.4 + absf(throttle) * 0.6
	_sound_engine(delta, driving)


## Brake lights, the reversing light and the indicators.
func _show_lights(delta: float, siren := false) -> void:
	var there := driver() != 0 and not burnt
	var back := throttle < 0.0 and speed < 0.6
	model.lights(there and not back and (throttle < 0.0 or handbrake or (throttle == 0.0 and absf(speed) < 0.3)), there and back, _blink(delta) if there else 0, siren)


var _blinks := 0
var _blink_t := 0.0

## The indicators: on when it's turning off somewhere, and for a moment after.
func _blink(delta: float) -> int:
	if absf(steer) > 0.3 and absf(speed) < 9.0 and absf(speed) > 0.5:
		_blinks = 1 if steer < 0.0 else 2
		_blink_t = 0.8
	else:
		_blink_t -= delta
		if _blink_t <= 0.0:
			_blinks = 0
	return _blinks


func _sound_engine(delta: float, driving: bool) -> void:
	if _engine == null:
		return
	_engine.running = driving
	_engine.aboard = seats.has(multiplayer.get_unique_id())
	_engine.rpm = engine_rpm(delta)
	_engine.effort = clampf(absf(throttle) * (1.0 if signf(throttle) == signf(speed) or absf(speed) < 1.0 else 0.4), 0.0, 1.0)


## Gearbox for the truck: where each gear runs out (m/s). The rpm climbs through a gear and
## drops at the shift, like the real thing; the boat, the train and the plane have no gears:
## their rpm follows the throttle (ENGINE_RPM: idle, flat out, how quickly it gets there).
const GEAR_TOP := [3.4, 6.8, 10.6, 14.8, 99.0]
const ENGINE_RPM := {"truck": [650.0, 1950.0, 4.0], "car": [850.0, 5200.0, 6.0], "train": [400.0, 900.0, 0.7], "ship": [320.0, 800.0, 0.9], "plane": [1100.0, 2600.0, 1.4],
	"jet": [25.0, 100.0, 1.2], "heli": [150.0, 400.0, 1.6], "hum": [42.0, 230.0, 5.0],
	"putt": [700.0, 3500.0, 2.2]}
var _rpm := 650.0
var _box_gear := 0
var _shift_t := 0.0


func engine_rpm(delta: float) -> float:
	var spec: Array = ENGINE_RPM.get(engine_kind, ENGINE_RPM["truck"])
	var idle: float = spec[0]
	var top: float = spec[1]
	var want := idle
	var rate: float = spec[2]
	var v := absf(speed) / t_top
	if engine_kind == "truck" or engine_kind == "car":
		var g := _box_gear
		while g < gear_top.size() - 1 and v > float(gear_top[g]):
			g += 1
		while g > 0 and v < float(gear_top[g - 1]) * 0.8:
			g -= 1
		if g != _box_gear:
			_box_gear = g
			_shift_t = 0.3
		var lo := 0.0 if _box_gear == 0 else float(gear_top[_box_gear - 1]) * 0.8
		var hi := top_speed * 1.05 if _box_gear == gear_top.size() - 1 else float(gear_top[_box_gear])
		var x := clampf((v - lo) / maxf(0.1, hi - lo), 0.0, 1.0)
		var floor_rpm := idle if _box_gear == 0 else lerpf(idle, top, 0.32)
		want = lerpf(floor_rpm, top, x)
		# foot down at a standstill (or the wheels spinning on the spot): it revs
		want = maxf(want, idle + absf(throttle) * (top - idle) * (0.38 if v < 1.0 else 0.12))
		_shift_t -= delta
		if _shift_t > 0.0:
			rate = 10.0  # the drop at a shift is quick
		elif want < _rpm:
			rate = 2.5
	elif engine_kind == "hum":
		want = lerpf(idle, top, clampf(v / maxf(1.0, top_speed) * 0.85 + absf(throttle) * 0.15, 0.0, 1.0))
	else:
		want = lerpf(idle, top, clampf(maxf(absf(throttle), v / 40.0 * 0.6), 0.0, 1.0))
	_rpm = lerpf(_rpm, want, minf(1.0, delta * rate))
	return _rpm


# ---------------------------------------------------------------- network

func snapshot() -> Array:
	var s: Array = [global_transform, speed, steer, seats.duplicate(), ramp_open, flipped, throttle, crashes]
	if t_tank > 0.0:
		s.append(boosting)
		s.append(snappedf(nitro, 0.01))
	return s


func apply_snapshot(s: Array) -> void:
	net_xform = s[0]
	speed = s[1]
	steer = s[2]
	seats = s[3]
	ramp_open = s[4]
	flipped = s[5]
	throttle = s[6]
	if s.size() > 7:
		if not _heard:
			_heard = true
			_damage_shown = int(s[7])   # (we've just joined: those are old crashes)
			if _damage_shown >= 4:
				_show_damage(4)
		crashes = s[7]
	if t_tank > 0.0 and s.size() > 9:
		boosting = s[8]
		nitro = s[9]


## Host: put a tipped truck back on its wheels.
func unflip() -> void:
	var yaw := atan2(-global_basis.z.x, -global_basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3(0, 1.2, 0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	_forget_speed()
	_crash_cd = 1.2  # and neither is the drop back onto the road


# ---------------------------------------------------------------- dents and bits falling off

## Every crash leaves a mark (every peer does this from the synced crash count). The dents
## and the bits that fall off come from dent(); this is the movers' "repair" and the frame.
func _show_damage(level: int) -> void:
	if level == 4 and kind == "truck":
		# the "repair": duct tape, crossed, on both sides
		var tape := _one("tape", func() -> Node3D:
			var on := Node3D.new()
			for sx in [-1.0, 1.0]:
				for k in [-1.0, 1.0]:
					Art.mesh_box(on, Vector3(sx * 1.222, 1.75, 0.6), Vector3(0.012, 0.12, 1.2), Art.flat(Color("#B8BEC6") if k < 0.0 else Color("#AEB4BD"), 0.8), Basis(Vector3.RIGHT, 0.6 * sx * k), 0.0)
			return on)
		tape.set_meta("no_dent", true)
		tape.visibility_range_end = 90.0
		var holder := Node3D.new()        # (what's a mesh on the model itself goes when it comes apart)
		holder.name = "Tape"
		holder.add_child(tape)
		model.add_child(holder)
	elif level >= 6:
		model.rotation.z = clampf(model.rotation.z + randf_range(-0.01, 0.01), -0.03, 0.03)  # the frame is bent now


## Every peer: a crash dents the truck at `p` (truck-local), pushing the panels by `push`
## (local; its length is how deep). What comes off, which lamps go and what happens to the glass
## is the model's business. `seed`: every peer loses the same bits.
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int, wide := 0.0) -> void:
	if model == null:
		return
	dents += push.length()
	var parent := get_parent()
	var at := global_transform * p
	var sfx = get_tree().get_first_node_in_group("sfx")
	if kind == "truck":
		var did: Dictionary = model.knock(self, p, push * 1.2, dv, seed, linear_velocity if is_host else seen_velocity, wide)
		_steering_wheel = model.steering
		_lost += (did["wheels"] as Array).size()
		_count_wheels()
		if (did["dark"] as Array).has(true):
			for i in 2:
				_lights_out[i] = _lights_out[i] or did["dark"][i]
			_apply_lights()
		if sfx != null:
			if int(did["glass"]) > 0:
				sfx.play_at("shatter", global_transform * Vector3(0, 1.8, -3.9), -8.0 + 4.0 * int(did["glass"]), 1.4 - 0.15 * int(did["glass"]))
			if not (did["gone"] as Array).is_empty():
				sfx.play_at("clang", at, -2.0, 0.85 + 0.3 * fposmod(seed * 0.137, 1.0))
		_knock_out(model.panes, seed)
		if extras != null:
			Tuning.knocked(self, p, dv, seed, linear_velocity if is_host else seen_velocity)
	else:
		Crumple.dent(model, self, p, push * 1.2, radius, ["Wheel", "SteeringWheel", "Seat"], seed, hull_c, maxf(0.0, minf(wide, 1.15) - radius * 0.3))
	Fx.shards(parent, at, [Color("#2E5AAC"), Color("#C9CED6"), Color("#FFF6D8")], 6 + mini(int(dv), 10), 0.07, 3.0)
	Fx.dust(parent, at - Vector3(0, 0.3, 0), 0.8 + dv * 0.08)
	# it's had enough: steam from the front (what has a petrol tank does worse than that: boom.gd)
	if kind == "truck" or kind == "car":
		return
	if dents > 0.45 and _steaming == 0:
		_steaming = 1
		Fx.steam(self, steam_spots[0])
	elif dents > 1.1 and _steaming == 1:
		_steaming = 2
		Fx.steam(self, steam_spots[1])
		Fx.steam(self, steam_spots[2])


var _lights_on := false

## The workshop asks: the colour it came in, that it's another one now, its own horn, and how high it stands on what wheels.
func came_in() -> Color:
	return model.book.paint if model != null else Color.WHITE


func paint_now(_col: Color) -> void:
	pass


var _horn: Array = []

func own_horn() -> void:
	if _horn.is_empty():
		_horn = [horn_sound, horn_pitch]
	horn_sound = _horn[0]
	horn_pitch = _horn[1]


func stands(_higher: float, _wheels: float) -> void:
	pass


const NITRO_PUSH := 1.9
const NITRO_TOP := 1.3

## Host, every step: are they asking for it, and is there any?
func _squirt(dt: float) -> void:
	if t_tank <= 0.0:
		return
	boosting = gas and throttle > 0.1 and nitro > (0.0 if boosting else 0.3) and not burnt and driver() > 0
	nitro = maxf(0.0, nitro - dt) if boosting else minf(t_tank, nitro + dt * t_tank / 16.0)


## Fire out of the pipes, and the noise that goes with it.
func _blaze(delta: float) -> void:
	if _jets == null:
		if not boosting:
			return
		_jets = _make_jets()
	var up: float = _jets.get_meta("up", 0.0)
	up = move_toward(up, 1.0 if boosting else 0.0, delta * (9.0 if boosting else 5.0))
	_jets.set_meta("up", up)
	_jets.visible = up > 0.01
	for j in _jets.get_children():
		if j is MeshInstance3D:
			(j as Node3D).scale = Vector3(0.6 + 0.4 * up, (0.55 + 0.45 * up) * randf_range(0.8, 1.15), 0.6 + 0.4 * up)
		elif j is OmniLight3D:
			(j as OmniLight3D).light_energy = up * randf_range(1.2, 2.0)
		elif j is AudioStreamPlayer3D:
			var s := j as AudioStreamPlayer3D
			s.volume_db = linear_to_db(maxf(0.001, up)) - 1.0
			if up > 0.01 and not s.playing:
				s.play()
			elif up <= 0.01 and s.playing:
				s.stop()


## Where its exhausts end (in its own frame).
func _pipes() -> Array:
	return [Vector3(-0.52, 0.34, 2.62)]


func _make_jets() -> Node3D:
	var root := Node3D.new()
	root.name = "Jets"
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.075
	c.height = 0.95
	c.radial_segments = 12
	c.rings = 5
	c.cap_bottom = false
	c.cap_top = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flame.gdshader")
	var mid := Vector3.ZERO
	var from: Array = _pipes()
	for p: Vector3 in from:
		var pivot := MeshInstance3D.new()
		pivot.mesh = c
		pivot.material_override = m
		pivot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.visibility_range_end = 220.0
		pivot.set_meta("no_dent", true)
		root.add_child(pivot)
		pivot.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0, 0.44))
		mid += p / from.size()
	var o := OmniLight3D.new()
	o.light_color = Color(0.55, 0.7, 1.0)
	o.light_energy = 0.0
	o.omni_range = 4.5
	o.shadow_enabled = false
	o.position = mid + Vector3(0, 0.2, 0.7)
	root.add_child(o)
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		var s := AudioStreamPlayer3D.new()
		s.stream = sfx.stream("burner")
		s.unit_size = 6.0
		s.max_distance = 160.0
		s.pitch_scale = 1.35
		s.position = mid
		root.add_child(s)
	add_child(root)
	Art.smooth(self)
	return root


func headlights(on: bool) -> void:
	_lights_on = on
	_apply_lights()


## Night jobs: lights on (the ones that aren't smashed: _headlights is [left spot, left
## bulb, right spot, right bulb]).
func _apply_lights() -> void:
	for i in _headlights.size():
		var lit: bool = _lights_on and not _lights_out[0 if i < 2 else 1]
		var h = _headlights[i]
		if h == null:
			continue
		if h is SpotLight3D:
			h.light_energy = 5.0 if lit else 0.0
		h.visible = lit
