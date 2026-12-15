## The Fragile Movers truck: a raycast-suspension vehicle. Simulated on the host only;
## clients get its transform from snapshots. It has a high center of mass, so taking a
## corner too fast tips it over (and everything in the back with it).
## The tailgate closes while someone drives and becomes a loading ramp when parked.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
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

	_add_toys()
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
		var hl := SpotLight3D.new()
		hl.light_color = Color("#FFF1D6")
		hl.light_energy = 0.0
		hl.spot_range = 32.0
		hl.spot_angle = 34.0
		hl.spot_attenuation = 0.7
		hl.shadow_enabled = sx < 0.0
		hl.position = Vector3(sx, 1.05, -4.25)
		hl.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
		add_child(hl)
		_headlights.append(hl)
		var bulb := Art.mesh_box(self, Vector3(sx, 1.05, -4.2), Vector3(0.36, 0.2, 0.04), Art.glow(Color("#FFF4DC"), 3.0))
		bulb.visible = false
		_headlights.append(bulb)

	# the ramp / tailgate panel (visual), hinged at the cargo floor edge
	_ramp_pivot = Node3D.new()
	_ramp_pivot.position = HINGE
	add_child(_ramp_pivot)
	Art.mesh_box(_ramp_pivot, Vector3(0, -0.04, 1.2), Vector3(W - 0.04, 0.08, 2.4), Art.flat(Color("#C9CED6"), 0.35, 0.7))
	for i in 6:
		Art.mesh_box(_ramp_pivot, Vector3(0, 0.005, 0.3 + i * 0.38), Vector3(W - 0.3, 0.02, 0.05), Art.flat(Color("#8E949C"), 0.5, 0.6))
	var sign := Art.label(_ramp_pivot, Vector3(0, -0.09, 1.2), "HOW'S MY DRIVING?\nCALL 1-800-OOPS", 64, Color("#1B1F3B"), false)
	sign.outline_size = 0
	sign.rotation = Vector3(PI / 2, 0, 0)  # reads upright when the tailgate is closed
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
	_skids(delta)
	_swing_toys(delta)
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
		last_dv = dv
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
	sm.radius = 0.04
	sm.height = 0.08
	head.mesh = sm
	head.material_override = Art.flat(Color("#F2C9A0"), 0.6)
	head.position = Vector3(0, 0.04, 0)
	neck.add_child(head)
	var cap := MeshInstance3D.new()
	var cap_m := SphereMesh.new()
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


var _exhaust: CPUParticles3D

func _add_exhaust() -> void:
	var pipe := Art.mesh_box(self, Vector3(-0.85, 0.42, L / 2 + 0.05), Vector3(0.09, 0.09, 0.3), Art.flat(Color("#55585E"), 0.4, 0.6))
	pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 1.2
	p.local_coords = false
	p.direction = Vector3(0, 0.4, 1)
	p.spread = 18.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.5, 0)
	p.damping_min = 0.5
	p.damping_max = 1.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curve
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	sm.radial_segments = 8
	sm.rings = 4
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	p.material_override = m
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.55, 0.58, 0.45))
	g.set_color(1, Color(0.8, 0.8, 0.82, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(-0.85, 0.42, L / 2 + 0.22)
	p.emitting = false
	add_child(p)
	_exhaust = p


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
	if delta <= 0.0 or not is_inside_tree():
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
		var local := Vector3(-0.85 if side == 0 else 0.85, 0.0, 1.3)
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


func _process(delta: float) -> void:
	if crashes > _damage_shown:
		_damage_shown += 1
		_show_damage(_damage_shown)
		var tr = world.anchors.get("traffic") if world != null else null
		if tr != null:
			tr.on_truck_crash(global_transform * Vector3(0, 0, -3.5), -global_basis.z * signf(speed if speed != 0.0 else 1.0) * maxf(absf(speed), 4.0))
		get_tree().call_group("flocks", "scare_from", global_position)
		if world != null and world.anchors.has("shops"):
			City.smash_shop(world, world.anchors["shops"], global_transform * Vector3(0, 1.2, -4.4))
			City.bend_pole(world, world.anchors["bendables"], global_transform * Vector3(0, 0, -4.3), -global_basis.z)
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
	if _exhaust != null:
		_exhaust.emitting = driving and is_upright()
		_exhaust.speed_scale = 1.0 + absf(throttle) * 1.5
		_exhaust.initial_velocity_max = 1.4 + absf(throttle) * 1.6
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
	if level == 2 or level == 5 or level == 7:
		_crack_windshield(level)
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


## A spider-web crack in the windshield, seen from the driver's seat.
func _crack_windshield(level: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = level * 7919
	var m := Art.flat(Color(1, 1, 1, 0.85), 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var hit := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(1.65, 2.05), -4.06)
	var root := Node3D.new()
	root.position = hit
	model.add_child(root)
	var n := 7 + level
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.25, 0.25)
		var length := rng.randf_range(0.12, 0.38)
		var seg := Art.mesh_box(root, Vector3(cos(a), sin(a), 0) * length * 0.5, Vector3(length, 0.006, 0.004), m, Basis(Vector3.BACK, a))
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# a kink halfway
		var b := a + rng.randf_range(-0.6, 0.6)
		var l2 := length * rng.randf_range(0.4, 0.8)
		var tip := Vector3(cos(a), sin(a), 0) * length
		var seg2 := Art.mesh_box(root, tip + Vector3(cos(b), sin(b), 0) * l2 * 0.5, Vector3(l2, 0.005, 0.004), m, Basis(Vector3.BACK, b))
		seg2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# rings of the web
	for r in [0.06, 0.15]:
		for i in 10:
			var a := TAU * (i + 0.5) / 10.0
			var seg := Art.mesh_box(root, Vector3(cos(a), sin(a), 0) * r, Vector3(r * 0.6, 0.004, 0.004), m, Basis(Vector3.BACK, a + PI / 2))
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		sfx.play_at("shatter", global_transform * hit, -6.0, 1.4)


func _bend(node_prefix: String, rot: Vector3) -> void:
	for n in model.find_children(node_prefix + "*", "Node3D", true, false):
		n.rotation += rot
		break


## The inside of the cargo box: plywood floor, wooden rub rails, tie-down tracks and
## a stack of moving blankets in the front corner (it's a movers' truck, after all).
func _line_cargo_box() -> void:
	var ply := StandardMaterial3D.new()
	ply.albedo_color = Color("#D9BD93")
	ply.normal_enabled = true
	ply.normal_texture = load("res://assets/textures/wood_normal.png")
	ply.normal_scale = 0.5
	ply.roughness = 0.8
	ply.uv1_triplanar = true  # object space: the grain rides along with the truck
	ply.uv1_scale = Vector3.ONE / 1.6
	var inner := W / 2 - 0.06
	Art.mesh_box(self, Vector3(0, FLOOR_Y + 0.006, -0.02), Vector3(W - 0.14, 0.012, L - 0.16), ply)
	var slat := StandardMaterial3D.new()
	slat.albedo_color = Color("#A9825A")
	slat.normal_enabled = true
	slat.normal_texture = ply.normal_texture
	slat.roughness = 0.75
	slat.uv1_triplanar = true
	slat.uv1_scale = Vector3.ONE / 1.2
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
	var blanket := Art.surface("fabric", 0.6, Color("#4A6FA5"))
	blanket = blanket.duplicate()
	blanket.uv1_world_triplanar = false
	for b in 4:
		var bb := Basis(Vector3.UP, randf_range(-0.12, 0.12))
		Art.mesh_box(self, Vector3(-inner + 0.42 + randf_range(-0.03, 0.03), FLOOR_Y + 0.05 + b * 0.09, -L / 2 + 0.4), Vector3(0.75, 0.085, 0.55), blanket, bb)
	var roll := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 1.6
	roll.mesh = cm
	roll.material_override = Art.flat(Color("#C9B79C"), 0.9)  # a roll of bubble wrap's sad cousin: brown paper
	roll.position = Vector3(inner - 0.15, FLOOR_Y + 0.8, -L / 2 + 0.2)
	roll.rotation = Vector3(0.0, 0.0, 0.12)
	add_child(roll)


func headlights(on: bool) -> void:
	for h in _headlights:
		if h is SpotLight3D:
			h.light_energy = 5.0 if on else 0.0
			h.visible = on
		else:
			h.visible = on
