## The Fragile Movers truck: a raycast-suspension vehicle. Simulated on the host only;
## clients get its transform from snapshots. It has a high center of mass, so taking a
## corner too fast tips it over (and everything in the back with it).
## The tailgate closes while someone drives and becomes a loading ramp when parked.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const W := 2.3
const L := 4.4
const FLOOR_Y := 0.81
const WHEEL_R := 0.45
const SUSP_MAX := 0.45          # spring travel from full droop
const SPRING_K := 29400.0       # holds the empty truck at 0.15 m compression
const DAMP_C := 2600.0
const MU := 1.05                # tyre grip (times the load on that wheel)
const LAT_K := 4200.0           # sideways grip stiffness per wheel
const ENGINE := 7000.0
const BRAKE := 14000.0
const MAX_SPEED := 19.0         # m/s, about 68 km/h
const MAX_REVERSE := 6.0
const RAMP_OPEN := deg_to_rad(19.7)
const RAMP_CLOSED := deg_to_rad(-90.0)
const HINGE := Vector3(0, FLOOR_Y, L / 2)

## Physics wheels (local): front pair steers, rear pair drives.
const WHEELS := [
	Vector3(-1.05, 0.45, -3.2), Vector3(1.05, 0.45, -3.2),
	Vector3(-1.05, 0.45, 0.1), Vector3(1.05, 0.45, 0.1),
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

## transform change during the last physics step (players standing in the back ride along)
var frame_delta := Transform3D.IDENTITY
var _prev_xform: Transform3D

var net_xform: Transform3D
var _wheel_nodes: Array = []   # [node, base transform, is_front]
var _spin := 0.0
var _grounded := 0
var _parked_time := 0.0
var _prev_vel := Vector3.ZERO
var _ramp_pivot: Node3D
var _ramp_body: AnimatableBody3D
var _ramp_shape: CollisionShape3D
var _tailgate: CollisionShape3D
var _tailgate_proxy: CollisionShape3D
var _proxy: AnimatableBody3D
var _engine: AudioStreamPlayer3D
var _steering_wheel: Node3D
var _steering_base: Transform3D
var _ray_exclude: Array[RID] = []
var _damage_shown := 0


func setup(w: Node, host: bool) -> void:
	world = w
	is_host = host
	name = "Truck"
	mass = 1800.0
	add_to_group("truck")
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.65, -1.5)
	can_sleep = false
	linear_damp = 0.05
	angular_damp = 0.4
	contact_monitor = true
	max_contacts_reported = 4
	process_physics_priority = -10
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	physics_material_override = pm

	model = Art.model("truck")
	add_child(model)
	for n in ["WheelF_L", "WheelF_R", "WheelM_L", "WheelM_R", "WheelR_L", "WheelR_R"]:
		var wn: Node3D = model.find_child(n, true, false)
		if wn != null:
			_wheel_nodes.append([wn, wn.transform, n.begins_with("WheelF")])
	_steering_wheel = model.find_child("SteeringWheel", true, false)
	if _steering_wheel != null:
		_steering_base = _steering_wheel.transform

	# Collision layers: 1 world/items, 2 truck body, 4 truck proxy, 8 players.
	# Players never touch the dynamic truck body (a character would shove 1.8 tonnes around);
	# they walk on a kinematic proxy with the same shapes that follows the truck exactly.
	collision_layer = 2
	collision_mask = 1
	_proxy = AnimatableBody3D.new()
	_proxy.sync_to_physics = false
	_proxy.top_level = true
	_proxy.collision_layer = 4
	_proxy.collision_mask = 0
	add_child(_proxy)
	for body in [self, _proxy]:
		Art.shape_box(body, Vector3(0, 0.75, 0), Vector3(W, 0.12, L))
		Art.shape_box(body, Vector3(-W / 2, 1.95, 0), Vector3(0.1, 2.4, L))
		Art.shape_box(body, Vector3(W / 2, 1.95, 0), Vector3(0.1, 2.4, L))
		Art.shape_box(body, Vector3(0, 1.95, -L / 2), Vector3(W, 2.4, 0.1))
		Art.shape_box(body, Vector3(0, 3.15, 0), Vector3(W + 0.1, 0.1, L + 0.1))
		Art.shape_box(body, Vector3(0, 1.45, -3.2), Vector3(W, 1.95, 1.8))
		Art.shape_box(body, Vector3(0, 0.52, -0.6), Vector3(2.0, 0.34, 6.2))
	_tailgate = Art.shape_box(self, Vector3(0, FLOOR_Y + 1.2, L / 2 + 0.05), Vector3(W, 2.4, 0.08))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(0, FLOOR_Y + 1.2, L / 2 + 0.05), Vector3(W, 2.4, 0.08))

	# the ramp / tailgate panel (visual), hinged at the cargo floor edge
	_ramp_pivot = Node3D.new()
	_ramp_pivot.position = HINGE
	add_child(_ramp_pivot)
	Art.mesh_box(_ramp_pivot, Vector3(0, -0.04, 1.2), Vector3(W - 0.04, 0.08, 2.4), Art.flat(Color("#C9CED6"), 0.35, 0.7))
	for i in 6:
		Art.mesh_box(_ramp_pivot, Vector3(0, 0.005, 0.3 + i * 0.38), Vector3(W - 0.3, 0.02, 0.05), Art.flat(Color("#8E949C"), 0.5, 0.6))
	var sign := Art.label(_ramp_pivot, Vector3(0, -0.09, 1.2), "HOW'S MY DRIVING?\nCALL 1-800-OOPS", 64, Color("#1B1F3B"), false)
	sign.outline_size = 0
	sign.rotation = Vector3(PI / 2, 0, PI)
	Art.mesh_box(_ramp_pivot, Vector3(0, -0.085, 1.2), Vector3(1.9, 0.01, 0.6), Art.flat(Color("#FFD23F"), 0.6))

	# the ramp's walkable collider lives on its own kinematic body (it only exists while parked)
	_ramp_body = AnimatableBody3D.new()
	_ramp_body.sync_to_physics = false
	_ramp_body.top_level = true
	_ramp_shape = Art.shape_box(_ramp_body, Vector3(0, -0.04, 1.2), Vector3(W - 0.04, 0.08, 2.4))
	add_child(_ramp_body)
	add_collision_exception_with(_ramp_body)
	_ray_exclude = [get_rid(), _ramp_body.get_rid()]

	_engine = AudioStreamPlayer3D.new()
	_engine.stream = world.sfx._sounds.get("engine")
	_engine.volume_db = -8.0
	_engine.unit_size = 6.0
	_engine.position = Vector3(0, 1.0, -3.6)
	add_child(_engine)

	if not is_host:
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		contact_monitor = false


func place(pos: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	net_xform = global_transform
	_prev_xform = global_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_place_ramp_body()


func driver() -> int:
	return seats[0]


func seat_of(peer: int) -> int:
	return seats.find(peer)


func seat_transform(i: int) -> Transform3D:
	return global_transform * Transform3D(Basis(), SEATS[i])


func door_position(i: int) -> Vector3:
	return global_transform * DOORS[i]


func is_upright() -> bool:
	return global_basis.y.dot(Vector3.UP) > 0.5


func local_cargo_point(p: Vector3) -> bool:
	var l: Vector3 = global_transform.affine_inverse() * p
	return absf(l.x) < W / 2 and l.z > -L / 2 and l.z < L / 2 + 0.2 and l.y > 0.4 and l.y < 3.1


# ---------------------------------------------------------------- physics (host)

func _physics_process(delta: float) -> void:
	if not is_host:
		global_transform = global_transform.interpolate_with(net_xform, 0.4)
	frame_delta = global_transform * _prev_xform.affine_inverse()
	_prev_xform = global_transform

	# ramp: open when parked with nobody driving, closed (tailgate) otherwise
	if is_host:
		var parked := driver() == 0 and absf(speed) < 0.6 and is_upright()
		_parked_time = _parked_time + delta if parked else 0.0
		ramp_open = _parked_time > 0.6
		flipped = not is_upright() and linear_velocity.length() < 3.0
		# crashes: a big change in velocity
		var dv := (linear_velocity - _prev_vel).length()
		_prev_vel = linear_velocity
		if dv > 4.0 and world.is_playing():
			crashes += 1
			world.on_truck_crash(dv)
	var target := RAMP_OPEN if ramp_open else RAMP_CLOSED
	ramp_angle = move_toward(ramp_angle, target, delta * 2.2)
	_ramp_pivot.rotation.x = ramp_angle
	_tailgate.disabled = ramp_angle > RAMP_CLOSED + 0.3
	_tailgate_proxy.disabled = _tailgate.disabled
	_ramp_shape.disabled = ramp_angle < RAMP_OPEN - 0.05
	_place_ramp_body()


func _place_ramp_body() -> void:
	if _proxy != null:
		_proxy.global_transform = global_transform
	if _ramp_body != null:
		_ramp_body.global_transform = global_transform * Transform3D(Basis(Vector3.RIGHT, ramp_angle), HINGE)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not is_host:
		return
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd_body := -xf.basis.z
	speed = state.linear_velocity.dot(fwd_body)
	var max_steer := lerpf(0.6, 0.2, clampf(absf(speed) / MAX_SPEED, 0.0, 1.0))
	steer = move_toward(steer, steer_input * max_steer, dt * 1.8)
	var space := state.get_space_state()
	var com := xf * center_of_mass
	_grounded = 0
	for i in WHEELS.size():
		var wl: Vector3 = WHEELS[i]
		var mount := xf * (wl + Vector3(0, SUSP_MAX - 0.15, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (SUSP_MAX + WHEEL_R), 1)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		_grounded += 1
		var p: Vector3 = hit["position"]
		var spring_len: float = mount.distance_to(p) - WHEEL_R
		var x := SUSP_MAX - spring_len
		var r := p - com
		var v := state.linear_velocity + state.angular_velocity.cross(r)
		var load := maxf(0.0, SPRING_K * x - DAMP_C * v.dot(up))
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
			if throttle > 0.0 and speed < MAX_SPEED:
				f_long += throttle * ENGINE * 0.5
			elif throttle < 0.0 and speed > -MAX_REVERSE and speed < 1.0:
				f_long += throttle * ENGINE * 0.35
		if (throttle < 0.0 and speed > 1.0) or (throttle > 0.0 and speed < -1.0):
			f_long += -signf(v_fwd) * BRAKE * 0.25
		if handbrake and not front:
			f_long += -signf(v_fwd) * minf(BRAKE * 0.4, absf(v_fwd) * mass * 0.25 / dt)
		if driver() == 0 and absf(v_fwd) < 3.0:
			# parking brake: nobody in the seat, the truck stays put
			f_long += -v_fwd * mass * 0.25 / dt * 0.5
		var f := side * f_lat + fwd * f_long
		var max_f := MU * load
		if f.length() > max_f:
			f = f.normalized() * max_f
		state.apply_force(f, p - xf.origin)


# ---------------------------------------------------------------- visuals

func _process(delta: float) -> void:
	if crashes > _damage_shown:
		_damage_shown += 1
		_show_damage(_damage_shown)
	_spin += speed * delta / WHEEL_R
	for e in _wheel_nodes:
		var n: Node3D = e[0]
		var base: Transform3D = e[1]
		var b := base.basis
		if e[2]:
			b = Basis(Vector3.UP, steer) * b
		n.transform = Transform3D(b * Basis(Vector3.RIGHT, -_spin), base.origin)
	if _steering_wheel != null:
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.UP, -steer * 4.0), Vector3.ZERO)
	var driving := driver() != 0
	if driving and not _engine.playing:
		_engine.play()
	elif not driving and _engine.playing:
		_engine.stop()
	_engine.pitch_scale = 0.6 + clampf(absf(speed) / 12.0, 0.0, 1.4) + absf(throttle) * 0.15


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
		crashes = s[7]


## Host: put a tipped truck back on its wheels.
func unflip() -> void:
	var yaw := atan2(-global_basis.z.x, -global_basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3(0, 1.2, 0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


# ---------------------------------------------------------------- dents and bits falling off

## Every crash leaves a mark (every peer does this from the synced crash count).
func _show_damage(level: int) -> void:
	var front := global_transform * Vector3(0, 0.9, -4.3)
	Fx.shards(get_parent(), front, [Color("#2E5AAC"), Color("#C9CED6"), Color("#FFF6D8")], 6 + mini(level, 4) * 2, 0.07, 3.0)
	Fx.dust(get_parent(), front - Vector3(0, 0.6, 0), 1.3)
	match level:
		1:
			_bend("Bumper", Vector3(0.0, 0.0, 0.12))
		2:
			_bend("Mirror", Vector3(0.9, 0.0, 0.4))
		3:
			for h in model.find_children("Headlight*", "MeshInstance3D", true, false):
				h.material_override = Art.flat(Color("#3A3D44"), 0.3)
				break
		4:
			# the "repair"
			for sx in [-1.0, 1.0]:
				var tape := Art.mesh_box(self, Vector3(sx * (W / 2 + 0.07), 1.6, 0.6), Vector3(0.02, 0.12, 1.2), Art.flat(Color("#B8BEC6"), 0.8), Basis(Vector3.RIGHT, 0.6 * sx))
				var tape2 := Art.mesh_box(self, Vector3(sx * (W / 2 + 0.075), 1.6, 0.6), Vector3(0.02, 0.12, 1.2), Art.flat(Color("#B8BEC6"), 0.8), Basis(Vector3.RIGHT, -0.6 * sx))
		5:
			_bend("Bumper", Vector3(0.0, 0.3, 0.25))
			for h in model.find_children("Headlight*", "MeshInstance3D", true, false):
				h.material_override = Art.flat(Color("#3A3D44"), 0.3)
		_:
			model.rotation.z = clampf(model.rotation.z + randf_range(-0.01, 0.01), -0.03, 0.03)  # the frame is bent now


func _bend(node_prefix: String, rot: Vector3) -> void:
	for n in model.find_children(node_prefix + "*", "Node3D", true, false):
		n.rotation += rot
		break
