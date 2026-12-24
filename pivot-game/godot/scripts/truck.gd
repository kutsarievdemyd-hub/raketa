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
var _wheel_nodes: Array = []   # [node, base transform, is_front]
var _spin := 0.0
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
var _skid_prev_v := Vector3.ZERO
var _skid_lat_acc := 0.0
var _grounded := 0
var _parked_time := 0.0
var _prev_vel := Vector3.ZERO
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
var _sunk := 0.0
var _steaming := 0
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
		_engine.volume_db = {"truck": -2.0, "car": -2.0, "train": 0.0, "ship": 0.0, "plane": 1.0}.get(engine_kind, 0.0)

	if not is_host:
		Art.follow(self)
		contact_monitor = false
	Art.smooth(self)
	for t in _toys:
		(t[0] as Node3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if _ramp_pivot != null:
		_ramp_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON


## The truck itself: its model and shapes, the cargo box, the lights and the ramp.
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

	_add_exhaust()
	# a dome light in the cargo box, so you can see what you're strapping down
	var dome := OmniLight3D.new()
	dome.light_color = Color("#FFE9C7")
	dome.light_energy = 0.9
	dome.omni_range = 4.5
	dome.shadow_enabled = false
	dome.position = Vector3(0, 2.9, 0.2)
	add_child(dome)
	Art.mesh_box(self, Vector3(0, 3.07, 0.2), Vector3(0.35, 0.04, 0.2), Art.glow(Color("#FFF4DC"), 1.2))

	_line_cargo_box()
	# headlights: dark by day, on for night jobs
	for sx in [-0.78, 0.78]:
		_add_headlight(Vector3(sx, 1.05, -4.25), sx < 0.0)
	_make_ramp(Art.flat(Color("#C9CED6"), 0.35, 0.7), 6, 0.38)


## Its looks: the model with its wheels, and the toys in the cab.
func _dress() -> void:
	model = Art.model("truck")
	add_child(model)
	_plain_shadow()
	_wheel_nodes.clear()
	for n in ["WheelF_L", "WheelF_R", "WheelM_L", "WheelM_R", "WheelR_L", "WheelR_R"]:
		var wn: Node3D = model.find_child(n, true, false)
		if wn != null:
			_wheel_nodes.append([wn, wn.transform, n.begins_with("WheelF")])
	_steering_wheel = model.find_child("SteeringWheel", true, false)
	if _steering_wheel != null:
		_steering_base = _steering_wheel.transform
		grip_r = 0.2
	_panes.clear()
	for n in ["Windshield", "SideWindow", "SideWindow_001"]:
		var g := model.find_child(n, true, false) as MeshInstance3D
		if g != null:
			g.set_meta("far", 3.4 if n == "Windshield" else 5.8)
			_panes.append(g)
	_toys.clear()
	_add_toys()


var _panes: Array = []       # the windows of the cab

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
	_steaming = 0
	_damage_shown = crashes
	_lights_out = [false, false]
	_dress()
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for t in _toys:
		(t[0] as Node3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_apply_lights()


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
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var parent := get_parent()
	for nm in ["Windshield", "SideWindow", "SideWindow_001"]:
		var g := model.find_child(nm, true, false) as MeshInstance3D
		if g != null:
			g.visible = false
			g.set_meta("gone", true)
	for g in [["Hood"], ["Door"], ["Door_001"], ["Bumper", "PlateF", "PlateText"], ["RearBumper"], ["Visor"], ["Step"], ["Step_001"], ["MudFlap"], ["MudFlap_001"], ["Ladder"],
			["MirrorHead", "MirrorGlass", "MirrorArm", "Mirror"], ["MirrorHead_001", "MirrorGlass_001", "MirrorArm_001", "Mirror_001"], ["CargoRoof"]]:
		var luck := rng.randf()
		var up := rng.randf()
		var parts: Array = []
		for nm in g[0].split(",") if g.size() == 1 else g:
			var n := model.find_child(nm, true, false) as Node3D
			if n != null and not n.has_meta("detached"):
				parts.append(n)
		if parts.is_empty() or luck > 0.85:
			continue
		var c := _part_center(parts[0])
		if late:
			for n in parts:
				n.visible = false
				n.set_meta("detached", true)
			continue
		var piece: Node3D = parts[0] if parts.size() == 1 else _group(parts, c)
		var out := Vector3(signf(c.x) * (1.0 if absf(c.x) > 0.4 else 0.2) + luck - 0.4, 1.1 + up * 1.4, signf(c.z + 1.0) * 0.8)
		if parts.size() > 1:
			piece.remove_meta("detached")
		Crumple.detach(piece, parent, global_basis * out.normalized() * lerpf(6.0, 12.0, up), {"CargoRoof": 60.0, "Hood": 20.0, "Door": 25.0, "Door_001": 25.0}.get(String(g[0]), 6.0), 60.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/burnt.gdshader")
	for g in model.find_children("*", "MeshInstance3D", true, false):
		(g as MeshInstance3D).material_override = m
	if not late:
		var tw := model.create_tween()
		tw.tween_method(func(h: float) -> void: m.set_shader_parameter("glow", h), 0.85, 0.0, 22.0)
	else:
		m.set_shader_parameter("glow", 0.0)


## The parts that make the truck's shadow. The other eighty (lamps, handles, lettering, seals,
## slats) lie on these and only cost: every caster is drawn again for every shadow map it's in.
const CASTS := ["ChassisRail", "CargoRoof", "CargoWallL", "CargoWallR", "CargoFloor", "CargoFront", "CabRoof", "CabFloor",
	"CabBack", "Attic", "Hood", "Visor", "CornerPost", "Bumper", "RearBumper", "Ladder", "Dash", "Seat", "SeatBack", "Door",
	"SideGuard", "Fender", "GrilleBack", "FuelTank", "BatteryBox", "APillar", "BPillar", "MirrorHead", "MirrorArm",
	"SteeringWheel", "Step", "WheelF_L", "WheelF_R", "WheelM_L", "WheelM_R", "WheelR_L", "WheelR_R"]

func _plain_shadow() -> void:
	for g in model.find_children("*", "MeshInstance3D", true, false):
		if not String(g.name).get_slice("_00", 0) in CASTS:
			(g as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	_ramp_body = AnimatableBody3D.new()
	_ramp_body.sync_to_physics = false
	_ramp_body.top_level = true
	_ramp_shape = Art.shape_box(_ramp_body, Vector3(0, -0.04, ramp_size.y * 0.5), Vector3(ramp_size.x, 0.08, ramp_size.y))
	add_child(_ramp_body)
	add_collision_exception_with(_ramp_body)


func place(pos: Vector3, yaw: float) -> void:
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
	_place_ramp_body()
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
	return {"enter": "drive", "keys": [["WASD", "drive"], ["E", "get out"]], "horn": "honk",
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


func door_position(i: int) -> Vector3:
	return global_transform * (door_spots[i] as Vector3)


func is_upright() -> bool:
	return global_basis.y.dot(Vector3.UP) > 0.5


## Is somebody standing at `p` standing on it (so that it takes them along)?
func carries(p: Vector3) -> bool:
	return local_cargo_point(p)


func local_cargo_point(p: Vector3) -> bool:
	return in_cargo(global_transform, p)


## The same with the vehicle somewhere else (where the host has it).
func in_cargo(at: Transform3D, p: Vector3) -> bool:
	var l: Vector3 = at.affine_inverse() * p
	return l.x > cargo_lo.x and l.x < cargo_hi.x and l.z > cargo_lo.z and l.z < cargo_hi.z and l.y > cargo_lo.y and l.y < cargo_hi.y


# ---------------------------------------------------------------- physics (host)

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "truck tick", 6.0)


func _do_physics_process(delta: float) -> void:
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
	if is_host and kind != "ship" and not (get("floats") == true and not burnt and is_upright()):
		# in the sea: it sinks, slowly, and then the tow boat fishes it out
		if global_position.y < SEA_LEVEL - 0.6:
			_sunk += delta
			linear_velocity *= 0.94
			angular_velocity *= 0.9
			if _sunk > 2.5:
				_sunk = 0.0
				world.on_vehicle_sunk(self)
		else:
			_sunk = 0.0
	if ramp_fits_ground and _ramp_pivot != null and ramp_open:
		_fit_ramp()
	if _ramp_pivot != null:
		var target := ramp_open_angle if ramp_open else ramp_closed_angle
		ramp_angle = move_toward(ramp_angle, target, delta * 2.2)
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
		_ramp_body.global_transform = global_transform * ramp_frame * Transform3D(Basis(Vector3.RIGHT, ramp_angle), Vector3.ZERO)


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
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd_body := -xf.basis.z
	speed = state.linear_velocity.dot(fwd_body)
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
		var mount := xf * (wl + Vector3(0, SUSP_MAX - 0.15, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (SUSP_MAX + WHEEL_R), 1 | 2)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			hits.append(null)
			continue
		var spring_len: float = mount.distance_to(hit["position"]) - WHEEL_R
		_comp[i] = SUSP_MAX - spring_len
		hits.append([hit["position"], mount, _carrier(hit["collider"]), ICE if (hit["collider"] as Object).has_meta("ice") else MU])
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
		var lat_k := LAT_K * (0.3 if (handbrake and not front) else 1.0)
		var f_lat := -v_side * lat_k
		var f_long := -v_fwd * 25.0
		if not front:
			if throttle > 0.0 and speed < MAX_SPEED * (1.0 - limp * 0.5):
				f_long += throttle * ENGINE * 0.5 * (1.0 - limp) * (1.0 if _rough <= 0.0 else 0.15)
			elif throttle < 0.0 and speed > -MAX_REVERSE and speed < 1.0:
				f_long += throttle * ENGINE * 0.35
		if (throttle < 0.0 and speed > 1.0) or (throttle > 0.0 and speed < -1.0):
			f_long += -signf(v_fwd) * BRAKE * 0.25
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
	return clampf((dents - 0.5) * 0.4, 0.0, 0.35)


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

## A pine-tree air freshener under the roof and a bobblehead mover on the dashboard.
func _add_toys() -> void:
	# air freshener: pivot at the roof, hangs down
	var hang := Node3D.new()
	hang.position = Vector3(0.3, 2.2, -3.95)
	hang.scale = Vector3.ONE * 0.6
	model.add_child(hang)
	var string_m := Art.flat(Color("#F4F1EA"), 0.9)
	Art.mesh_box(hang, Vector3(0, -0.09, 0), Vector3(0.006, 0.18, 0.006), string_m)
	var tree := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.09, 0.14, 0.008)
	tree.mesh = pm
	tree.material_override = Art.flat(Color("#2FA35B"), 0.8)
	tree.position = Vector3(0, -0.25, 0)
	hang.add_child(tree)
	Art.mesh_box(hang, Vector3(0, -0.335, 0), Vector3(0.018, 0.03, 0.008), Art.flat(Color("#7A4A2B"), 0.8))
	_toys.append([hang, Vector2.ZERO, Vector2.ZERO, 30.0, 0.6, 0.25])
	# bobblehead: a little mover with a big head on a spring
	var base := Node3D.new()
	base.position = Vector3(0.62, 1.5, -3.85)
	base.scale = Vector3.ONE * 0.75
	model.add_child(base)
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 16
	cm.rings = 1
	cm.top_radius = 0.022
	cm.bottom_radius = 0.03
	cm.height = 0.07
	body.mesh = cm
	body.material_override = Art.flat(Color("#FF8A3D"), 0.6)
	body.position = Vector3(0, 0.035, 0)
	base.add_child(body)
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.075, 0)
	base.add_child(neck)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 20
	sm.rings = 10
	sm.radius = 0.04
	sm.height = 0.08
	head.mesh = sm
	head.material_override = Art.flat(Color("#F2C9A0"), 0.6)
	head.position = Vector3(0, 0.04, 0)
	neck.add_child(head)
	var cap := MeshInstance3D.new()
	var cap_m := SphereMesh.new()
	cap_m.radial_segments = 20
	cap_m.rings = 6
	cap_m.radius = 0.042
	cap_m.height = 0.042
	cap_m.is_hemisphere = true
	cap.mesh = cap_m
	cap.material_override = Art.flat(Color("#2E6BFF"), 0.6)
	cap.position = Vector3(0, 0.055, 0)
	neck.add_child(cap)
	for sx in [-1, 1]:
		# eyes on the driver's side
		Art.mesh_box(head, Vector3(sx * 0.014, 0.008, 0.037), Vector3(0.008, 0.012, 0.004), Art.flat(Color("#1B1F2A"), 0.5))
	# inverted: a stiff spring holding the head up
	_toys.append([neck, Vector2.ZERO, Vector2.ZERO, 140.0, 0.25, -0.08])


var _exhaust: GPUParticles3D

func _add_exhaust(at := Vector3(-0.85, 0.42, L / 2 + 0.22), _dir := Vector3(0, 0.4, 1), big := 1.0) -> void:
	if kind == "truck":
		var pipe := Art.mesh_box(self, Vector3(-0.85, 0.42, L / 2 + 0.05), Vector3(0.09, 0.09, 0.3), Art.flat(Color("#55585E"), 0.4, 0.6))
		pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	if kind != "ship":
		Crash.sweep(world, self, get_physics_process_delta_time())
	var v := linear_velocity
	var lost := Smash.sweep(world, global_transform, sweep_lo, sweep_hi, v, mass, Crash.plan_of(self) if kind in ["car", "truck"] else PackedVector2Array())
	if lost > 0.0:
		linear_velocity -= v.normalized() * lost
		_prev_vel = linear_velocity
		if lost > 0.5 and Smash.hit_at != Vector3.INF:
			# (a post leaves a deep narrow dent, right where it went in)
			world.on_ploughed(self, clampf(lost * 2.6 + 1.5, 3.0, 9.0), -v.normalized() * lost, Smash.hit_at, clampf(Smash.hit_r + 0.45, 0.55, 1.3))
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
	_animate(delta)


## The wheels turning, the steering wheel, the exhaust and the engine's sound.
func _animate(delta: float) -> void:
	_spin += speed * delta / WHEEL_R
	for e in _wheel_nodes:
		var n: Node3D = e[0]
		var base: Transform3D = e[1]
		# roll around the axle (the truck's x axis), steer around the vertical: both in the
		# truck's frame, so the wheel model's own rotation can't tip the spin axis over
		var roll := Basis(Vector3.RIGHT, -_spin)
		if e[2]:
			roll = Basis(Vector3.UP, -steer) * roll  # same way the physics turns them
		# wheels follow the springs: 0.15 m is the resting compression
		var k: int = (0 if e[2] else 2) + (0 if base.origin.x < 0.0 else 1)
		var lift := clampf(float(_comp[k]) - 0.15, -0.15, 0.06) if is_host else 0.0
		n.transform = Transform3D(roll * base.basis, base.origin + Vector3(0, lift, 0))
	if _steering_wheel != null:
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.UP, -steer * wheel_turn), Vector3.ZERO)
	var driving := driver() != 0
	if _exhaust != null:
		_exhaust.emitting = driving and is_upright()
		_exhaust.speed_scale = 1.0 + absf(throttle) * 0.9
		_exhaust.amount_ratio = 0.4 + absf(throttle) * 0.6
	_sound_engine(delta, driving)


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
	"jet": [25.0, 100.0, 1.2], "heli": [150.0, 400.0, 1.6]}
var _rpm := 650.0
var _box_gear := 0
var _shift_t := 0.0


func engine_rpm(delta: float) -> float:
	var spec: Array = ENGINE_RPM.get(engine_kind, ENGINE_RPM["truck"])
	var idle: float = spec[0]
	var top: float = spec[1]
	var want := idle
	var rate: float = spec[2]
	var v := absf(speed)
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
	else:
		want = lerpf(idle, top, clampf(maxf(absf(throttle), v / 40.0 * 0.6), 0.0, 1.0))
	_rpm = lerpf(_rpm, want, minf(1.0, delta * rate))
	return _rpm


# ---------------------------------------------------------------- network

func snapshot() -> Array:
	return [global_transform, speed, steer, seats.duplicate(), ramp_open, flipped, throttle, crashes]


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
		for sx in [-1.0, 1.0]:
			for k in [-1.0, 1.0]:
				Art.mesh_box(model, Vector3(sx * (W / 2 + 0.07), 1.6, 0.6), Vector3(0.02, 0.12, 1.2), Art.flat(Color("#B8BEC6"), 0.8), Basis(Vector3.RIGHT, 0.6 * sx * k))
	elif level >= 6:
		model.rotation.z = clampf(model.rotation.z + randf_range(-0.01, 0.01), -0.03, 0.03)  # the frame is bent now


const LIGHTS := ["Headlight", "Headlight_001", "TurnSignal", "TurnSignal_001", "TailLight", "TailLight_001", "RearSignal", "RearSignal_001"]
## Bits that can come off: [nodes (moved as one piece), chance, mass].
const PARTS := [
	[["Bumper", "PlateF", "PlateText"], 0.7, 25.0],
	[["RearBumper"], 0.6, 20.0],
	[["MirrorHead", "MirrorGlass", "MirrorArm", "Mirror"], 0.85, 3.0],
	[["MirrorHead_001", "MirrorGlass_001", "MirrorArm_001", "Mirror_001"], 0.85, 3.0],
	[["MudFlap"], 0.5, 2.0],
	[["MudFlap_001"], 0.5, 2.0],
	[["Step"], 0.35, 4.0],
	[["Step_001"], 0.35, 4.0],
]


## Every peer: a crash dents the truck at `p` (truck-local), pushing the panels by `push`
## (local; its length is how deep). Big ones also break lights, crack the windshield and
## knock the bumper or a mirror off. `seed`: every peer loses the same bits.
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int, wide := 0.0) -> void:
	if model == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	Crumple.dent(model, self, p, push * 1.2, radius, ["Wheel", "SteeringWheel", "Column", "Cup", "FuzzyDie", "Seat"], seed, hull_c, maxf(0.0, minf(wide, 1.15) - radius * 0.3))
	dents += push.length()
	var parent := get_parent()
	var at := global_transform * p
	if not _panes.is_empty():
		var worst: int = Crumple.knock_glass(_panes, self, p, dv, seed, linear_velocity)
		var noise = get_tree().get_first_node_in_group("sfx")
		if worst > 0 and noise != null:
			noise.play_at("shatter", global_transform * Vector3(0, 1.8, -3.9), -8.0 + 4.0 * worst, 1.4 - 0.15 * worst)
		_knock_out(_panes, seed)
	Fx.shards(parent, at, [Color("#2E5AAC"), Color("#C9CED6"), Color("#FFF6D8")], 6 + mini(int(dv), 10), 0.07, 3.0)
	Fx.dust(parent, at - Vector3(0, 0.3, 0), 0.8 + dv * 0.08)
	var sfx = get_tree().get_first_node_in_group("sfx")
	# lights near the hit pop
	for nm in LIGHTS:
		var l := model.find_child(nm, true, false) as MeshInstance3D
		if l == null or l.has_meta("broken") or _part_center(l).distance_to(p) > radius * 0.9:
			continue
		l.set_meta("broken", true)
		l.material_override = Art.flat(Color("#3A3D44"), 0.3)
		var head: bool = nm.begins_with("Headlight")
		Fx.shards(parent, l.global_position, [Color("#FFF7D6") if head else Color("#E63946"), Color("#FFFFFF")], 6, 0.04, 2.5)
		if head:
			_lights_out[0 if nm == "Headlight" else 1] = true
			_apply_lights()
	# bits come off
	if dv > 6.0:
		var vel := linear_velocity if is_host else Vector3.ZERO
		for g in PARTS:
			var parts: Array = []
			for nm in g[0]:
				var n := model.find_child(nm, true, false) as Node3D
				if n != null and not n.has_meta("detached"):
					parts.append(n)
			if parts.is_empty():
				continue
			var c := _part_center(parts[0])
			var roll := rng.randf()
			if c.distance_to(p) > radius + 0.3 or roll > float(g[1]) * clampf((dv - 5.0) / 4.0, 0.3, 1.0):
				continue
			var piece: Node3D = parts[0] if parts.size() == 1 else _group(parts, c)
			var away := global_basis * Vector3(signf(c.x) * 0.6, 0.7, signf(c.z + 1.0) * 0.8).normalized()
			Crumple.detach(piece, parent, vel * 0.6 + away * rng.randf_range(2.0, 4.0), g[2], 60.0)
			if sfx != null:
				sfx.play_at("clang", global_transform * c, -3.0, rng.randf_range(0.9, 1.2))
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


## The middle of a part, in the truck's frame.
func _part_center(n: Node3D) -> Vector3:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return to_local(n.global_transform * (n as MeshInstance3D).get_aabb().get_center())
	return to_local(n.global_position)


## Several nodes that come off as one piece (a mirror: head, glass and arm).
func _group(parts: Array, centre: Vector3) -> Node3D:
	var g := Node3D.new()
	g.name = String(parts[0].name) + "Piece"
	model.add_child(g)
	g.global_transform = Transform3D(global_basis, global_transform * centre)
	for n in parts:
		(n as Node).reparent(g, true)
		n.set_meta("detached", true)
	return g


func _bend(node_prefix: String, rot: Vector3) -> void:
	for n in model.find_children(node_prefix + "*", "Node3D", true, false):
		n.rotation += rot
		break


## The inside of the cargo box: plywood floor, wooden rub rails, tie-down tracks and
## a stack of moving blankets in the front corner (it's a movers' truck, after all).
func _line_cargo_box() -> void:
	var ply := Art.surface("wood", 1.6, Color(0.98, 0.9, 0.78), {"rides": true, "grime": 0.2, "rough": 1.6})
	var inner := W / 2 - 0.06
	Art.mesh_box(self, Vector3(0, FLOOR_Y + 0.006, -0.02), Vector3(W - 0.14, 0.012, L - 0.16), ply)
	var slat := Art.surface("wood", 1.2, Color(0.76, 0.6, 0.46), {"rides": true, "grime": 0.2, "rough": 1.5})
	var track := Art.flat(Color("#5B6169"), 0.4, 0.7)
	for side in [-1.0, 1.0]:
		var x: float = side * inner
		for k in 4:
			Art.mesh_box(self, Vector3(x - side * 0.015, FLOOR_Y + 0.3 + k * 0.42, -0.05), Vector3(0.03, 0.15, L - 0.3), slat)
		# a steel tie-down track with a row of slots
		Art.mesh_box(self, Vector3(x - side * 0.02, FLOOR_Y + 1.98, -0.05), Vector3(0.025, 0.11, L - 0.3), track)
		var slots := MultiMesh.new()
		slots.transform_format = MultiMesh.TRANSFORM_3D
		var sb := BoxMesh.new()
		sb.size = Vector3(0.01, 0.05, 0.1)
		slots.mesh = sb
		slots.instance_count = 16
		for i in 16:
			slots.set_instance_transform(i, Transform3D(Basis(), Vector3(x - side * 0.035, FLOOR_Y + 1.98, -L / 2 + 0.35 + i * 0.25)))
		var smi := MultiMeshInstance3D.new()
		smi.multimesh = slots
		smi.material_override = Art.flat(Color("#1E2126"), 0.8)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smi)
	# folded blue moving blankets, slightly messy
	var blanket := Art.riding(Art.surface("fabric", 0.6, Color("#4A6FA5")))
	for b in 4:
		var bb := Basis(Vector3.UP, randf_range(-0.12, 0.12))
		Art.mesh_box(self, Vector3(-inner + 0.42 + randf_range(-0.03, 0.03), FLOOR_Y + 0.05 + b * 0.09, -L / 2 + 0.4), Vector3(0.75, 0.085, 0.55), blanket, bb)
	var roll := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 24
	cm.rings = 1
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 1.6
	roll.mesh = cm
	roll.material_override = Art.flat(Color("#C9B79C"), 0.9)  # a roll of bubble wrap's sad cousin: brown paper
	roll.position = Vector3(inner - 0.15, FLOOR_Y + 0.8, -L / 2 + 0.2)
	roll.rotation = Vector3(0.0, 0.0, 0.12)
	add_child(roll)


var _lights_on := false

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
