## Free roam: a car taken off the street (from the traffic or a parking space) or a bicycle
## from a rack. The truck's raycast wheels with a car's numbers: lighter, quicker, grippier,
## and low enough not to fall over in every corner. Simulated on the host like the truck;
## the other peers follow the snapshots. There's no cab to sit in, so the camera follows
## from behind.
extends "res://scripts/truck.gd"

const Cars = preload("res://scripts/cars.gd")

var car_kind := "car"         # a Cars.KINDS key, or "bicycle"
var paint := Color.WHITE
var bike := false

# the car's numbers (from Cars.KINDS and its mass)
var c_wheels: Array = []
var c_wheel_r := 0.32
var c_susp := 0.3
var c_spring := 0.0
var c_damp := 0.0
var c_arb := 0.0
var c_wheelbase := 2.6
var c_mu := 1.15
var c_lat := 0.0
var c_roll := 0.0
var c_engine := 0.0
var c_brake := 0.0
var c_reverse := 8.0
var c_alat := Vector2(6.0, 12.0)   # how hard it may corner: slow, fast (m/s²)
var _wheel_vis: Array = []         # [node, base transform, front?]
var _lean := 0.0
var _pedal := 0.0


## Before setup(): what it is and what colour.
func configure(k: String, col: Color) -> void:
	car_kind = k
	paint = col
	bike = k == "bicycle"


func _build() -> void:
	if bike:
		_build_bike()
	else:
		_build_car()


func _build_car() -> void:
	kind = "car"
	var spec: Dictionary = Cars.KINDS.get(car_kind, Cars.KINDS["car"])
	var w: float = spec["w"]
	var l: float = spec["l"]
	var top: float = spec["body"]
	var cab: Vector4 = spec["cab"]
	mass = spec["mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.42, 0)
	linear_damp = 0.05
	angular_damp = 0.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	pm.bounce = 0.05
	physics_material_override = pm
	model = Cars.model(car_kind, paint)
	add_child(model)
	_steering_wheel = model.find_child("SteeringWheel", true, false)
	if _steering_wheel != null:
		_steering_base = _steering_wheel.transform
		grip_r = 0.16
		grip_turn = 0.4   # (it's close to your nose in a car: whole mittens would hide the road)
		mitten = 0.42
	rider_scale = 0.8
	# the physics wheels sit where the model's wheels are
	c_wheel_r = spec["wr"]
	c_wheelbase = spec["wb"]
	c_wheels = []
	for n in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wn: Node3D = model.find_child(n, true, false)
		var at := _in_model(wn) if wn != null else Vector3(
			(-1.0 if n.ends_with("L") else 1.0) * (w * 0.5 - 0.1), c_wheel_r, (-0.5 if n.begins_with("WheelF") else 0.5) * c_wheelbase)
		c_wheels.append(Vector3(at.x, c_wheel_r, at.z))
		if wn != null:
			_wheel_vis.append([wn, wn.transform, n.begins_with("WheelF")])
	# springs that hold it at 0.15 m, damped a bit firmer than the truck's
	c_susp = 0.3
	c_spring = mass * 9.8 / (4.0 * 0.15)
	c_damp = 0.65 * 2.0 * sqrt(c_spring * mass / 4.0)
	c_arb = c_spring * 0.9
	c_lat = mass * 2.7
	c_roll = mass * 0.012
	c_mu = 1.2
	c_engine = mass * 5.6
	c_brake = mass * 9.0
	top_speed = lerpf(32.0, 25.0, clampf((mass - 950.0) / 750.0, 0.0, 1.0))
	c_reverse = 8.0
	gear_top = [top_speed * 0.22, top_speed * 0.4, top_speed * 0.58, top_speed * 0.78, 99.0]
	# bodywork, a bit off the ground (the wheels hold it up, not the box)
	for body in [self, _proxy]:
		Art.shape_box(body, Vector3(0, (0.3 + top) * 0.5, 0), Vector3(w, top - 0.3, l))
		Art.shape_box(body, Vector3(0, (top + cab.y) * 0.5, cab.w), Vector3(cab.x, cab.y - top, cab.z))
	# the driver behind the windscreen, on the left like the truck's
	var eye_z: float = cab.w - cab.z * 0.5 + 0.72
	var eye_y: float = lerpf(top, cab.y, 0.62)
	seat_spots = [Vector3(-0.36, eye_y, eye_z), Vector3(0.36, eye_y, eye_z)]
	door_spots = [Vector3(-(w * 0.5 + 0.55), 0.0, eye_z), Vector3(w * 0.5 + 0.55, 0.0, eye_z)]
	seats = [0, 0]
	cargo_lo = Vector3(0, -100, 0)
	cargo_hi = Vector3(0, -100, 0)
	hull_c = Vector3(0, cab.y * 0.5, 0)
	hull_e = Vector3(w * 0.5, cab.y * 0.5, l * 0.5)
	sweep_lo = Vector3(-w * 0.5 - 0.05, 0.15, -l * 0.5 - 0.3)
	sweep_hi = Vector3(w * 0.5 + 0.05, cab.y, l * 0.5 + 0.1)
	engine_kind = "car"
	engine_pos = Vector3(0, 0.6, -l * 0.5 + 0.7)
	horn_sound = "honk"
	horn_pitch = randf_range(0.92, 1.12)
	nose_point = Vector3(0, 0.6, -l * 0.5 - 0.05)
	steam_spots = [Vector3(0, top, -l * 0.5 + 0.5), Vector3(-0.3, top, -l * 0.5 + 0.7), Vector3(0.3, top, -l * 0.5 + 0.7)]
	skid_spots = [Vector3(c_wheels[2].x, 0, c_wheels[2].z), Vector3(c_wheels[3].x, 0, c_wheels[3].z)]
	chase_cam = true
	for sx in [-1.0, 1.0]:
		_add_headlight(Vector3(sx * (w * 0.5 - 0.3), 0.66, -l * 0.5 - 0.03), false, 26.0)
	_add_exhaust(Vector3(-w * 0.5 + 0.35, 0.26, l * 0.5 + 0.08), Vector3(0, 0.2, 1), 0.6)
	_exhaust.amount = 12


## A bicycle: four narrow raycast wheels hold it up (nobody wants to balance in a game);
## the frame leans into the corners for the look of it. Pedal power, no engine.
func _build_bike() -> void:
	kind = "bike"
	mass = 95.0  # the bike and whoever is on it
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.3, 0)
	linear_damp = 0.05
	angular_damp = 1.2
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	physics_material_override = pm
	model = Node3D.new()
	var frame := Art.model("bicycle")
	model.add_child(frame)
	add_child(model)
	for n in ["Torus", "Torus.001", "Cylinder", "Cylinder.001"]:
		var wn: Node3D = frame.find_child(n, true, false)
		if wn != null:
			_wheel_vis.append([wn, wn.transform, wn.transform.origin.z < 0.0])
	c_wheel_r = 0.35
	c_wheelbase = 1.04
	c_wheels = [Vector3(-0.3, 0.35, -0.52), Vector3(0.3, 0.35, -0.52), Vector3(-0.3, 0.35, 0.52), Vector3(0.3, 0.35, 0.52)]
	c_susp = 0.25
	c_spring = mass * 9.8 / (4.0 * 0.12)
	c_damp = 0.8 * 2.0 * sqrt(c_spring * mass / 4.0)
	c_arb = c_spring * 1.5
	c_lat = mass * 3.0
	c_roll = mass * 0.01
	c_mu = 1.1
	c_engine = mass * 4.4
	c_brake = mass * 8.0
	top_speed = 10.0
	c_reverse = 1.5
	c_alat = Vector2(5.0, 7.0)
	for body in [self, _proxy]:
		Art.shape_box(body, Vector3(0, 0.75, 0), Vector3(0.3, 0.6, 1.5))
	seat_spots = [Vector3(0, 1.62, 0.12)]
	door_spots = [Vector3(-0.85, 0.0, 0.0)]
	seats = [0]
	cargo_lo = Vector3(0, -100, 0)
	cargo_hi = Vector3(0, -100, 0)
	hull_c = Vector3(0, 0.6, 0)
	hull_e = Vector3(0.3, 0.6, 0.8)
	engine_kind = ""
	horn_pitch = 2.6   # a bell, more or less
	nose_point = Vector3(0, 0.7, -0.85)
	steam_spots = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	smashes = false
	chase_cam = true


## Where a node of the model is, in the car's frame (the model isn't in the tree yet).
func _in_model(n: Node3D) -> Vector3:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != model:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return model.transform * xf.origin


func can_exit() -> bool:
	return true


## On a bicycle you lean with it, and hold the handlebars.
func rider_frame() -> Transform3D:
	return model.global_transform if bike else global_transform


func grips() -> Array:
	if not bike:
		return super()
	var bar: Transform3D = model.global_transform * Transform3D(Basis(Vector3.UP, -steer * 1.4), Vector3(0, 0.89, -0.4))
	return [bar * Vector3(-0.22, 0.0, 0.03), bar * Vector3(0.22, 0.0, 0.03)]


func hud_info() -> Dictionary:
	var mph := absf(speed) * 2.237
	if bike:
		return {"enter": "ride", "keys": [["WASD", "pedal"], ["E", "get off"]], "horn": "ring", "value": mph, "unit": "mph",
			"max": 25.0, "danger": false, "extra": ""}
	return {"enter": "drive", "keys": [["WASD", "drive"], ["Space", "handbrake"], ["E", "get out"]], "horn": "honk",
		"value": mph, "unit": "mph", "max": 80.0, "danger": mph > 55.0, "extra": ""}


## Raycast wheels with this car's numbers (the truck's _drive, but nothing hard-wired).
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd_body := -xf.basis.z
	speed = state.linear_velocity.dot(fwd_body)
	var v_abs := absf(speed)
	var a_lat := lerpf(c_alat.x, c_alat.y, clampf((v_abs - 8.0) / 10.0, 0.0, 1.0))
	var max_steer := clampf(atan(c_wheelbase * a_lat / maxf(v_abs * v_abs, 0.01)), 0.1, 0.62)
	var target := steer_input * max_steer
	var rate := lerpf(2.4, 1.1, clampf(v_abs / top_speed, 0.0, 1.0))
	if absf(target) < absf(steer) or signf(target) != signf(steer):
		rate = 3.2
	steer = move_toward(steer, target, dt * rate)
	var space := state.get_space_state()
	var com := xf * center_of_mass
	_grounded = 0
	var hits: Array = []
	for i in c_wheels.size():
		var wl: Vector3 = c_wheels[i]
		var mount := xf * (wl + Vector3(0, c_susp - 0.15, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (c_susp + c_wheel_r), 1)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			hits.append(null)
			continue
		var spring_len: float = mount.distance_to(hit["position"]) - c_wheel_r
		_comp[i] = c_susp - spring_len
		hits.append([hit["position"], mount])
	var drive_scale := 1.0 - limp
	for i in c_wheels.size():
		if hits[i] == null:
			continue
		_grounded += 1
		var p: Vector3 = hits[i][0]
		var mount: Vector3 = hits[i][1]
		var x: float = _comp[i]
		var r := p - com
		var v := state.linear_velocity + state.angular_velocity.cross(r)
		var other := i ^ 1
		var arb: float = c_arb * (x - float(_comp[other])) if hits[other] != null else 0.0
		var load := maxf(0.0, c_spring * x - c_damp * v.dot(up) + arb)
		state.apply_force(up * load, mount - xf.origin)
		var front := i < 2
		var fwd := fwd_body.rotated(up, -steer) if front else fwd_body
		var side := fwd.cross(up)
		var v_side := v.dot(side)
		var v_fwd := v.dot(fwd)
		var lat := c_lat * (0.25 if (handbrake and not front) else 1.0)
		var f_lat := -v_side * lat
		var f_long := -v_fwd * c_roll
		if not front:
			if throttle > 0.0 and speed < top_speed * (1.0 - limp * 0.5):
				# a bit less shove near the top (it's a city car, not a rocket)
				var fade := 1.0 - clampf((speed / top_speed - 0.7) / 0.3, 0.0, 1.0) * 0.6
				f_long += throttle * c_engine * 0.5 * drive_scale * fade
			elif throttle < 0.0 and speed > -c_reverse and speed < 1.0:
				f_long += throttle * c_engine * 0.3
		if (throttle < 0.0 and speed > 1.0) or (throttle > 0.0 and speed < -1.0):
			f_long += -signf(v_fwd) * c_brake * 0.25
		if handbrake and not front:
			f_long += -signf(v_fwd) * minf(c_brake * 0.4, absf(v_fwd) * mass * 0.25 / dt)
		if driver() != 0 and throttle == 0.0 and not handbrake:
			# foot off: it slows down by itself and stops (it used to creep on for ten seconds)
			var drag := (0.4 if bike else 1.7) if absf(v_fwd) < 5.0 else 0.4
			f_long += -signf(v_fwd) * minf(mass * 0.25 * drag, absf(v_fwd) * mass * 0.25 / dt * 0.5)
		if driver() == 0 and absf(v_fwd) < 3.0:
			f_long += -v_fwd * mass * 0.25 / dt * 0.5
		var f := side * f_lat + fwd * f_long
		var max_f := c_mu * load
		if f.length() > max_f:
			f = f.normalized() * max_f
		state.apply_force(f, p - xf.origin)
	if bike and _grounded >= 2:
		# nobody tips a bicycle over by turning: it stays (nearly) upright on its own
		var tilt := up.cross(Vector3.UP)
		state.apply_torque(tilt * mass * 30.0 - state.angular_velocity * Vector3(1, 0, 1) * mass * 2.0)


func _animate(delta: float) -> void:
	_spin += speed * delta / c_wheel_r
	for e in _wheel_vis:
		var n: Node3D = e[0]
		if not is_instance_valid(n) or n.has_meta("detached"):
			continue
		var base: Transform3D = e[1]
		var roll := Basis(Vector3.RIGHT, -_spin)
		if e[2]:
			roll = Basis(Vector3.UP, -steer * (1.4 if bike else 1.0)) * roll
		n.transform = Transform3D(roll * base.basis, base.origin)
	if _steering_wheel != null and is_instance_valid(_steering_wheel):
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.UP, -steer * wheel_turn), Vector3.ZERO)
	var driving := driver() != 0
	if bike:
		# lean into the turn, more the faster it goes; pedal while there's throttle
		var want := clampf(-steer * absf(speed) * 0.09, -0.45, 0.45)
		_lean = lerpf(_lean, want, minf(1.0, delta * 6.0))
		model.rotation.z = _lean
		_pedal += absf(throttle) * delta * 7.0
	if _exhaust != null:
		_exhaust.emitting = driving and is_upright()
		_exhaust.speed_scale = 1.0 + absf(throttle) * 1.5
	_sound_engine(delta, driving)


## A dent in a car's panels; the bumpers and mirrors near it come off, lights and the
## glass break (every peer does this, from the same seed).
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int) -> void:
	if model == null:
		return
	if bike:
		# a bicycle just gets bent (and rattles)
		model.rotation.x = clampf(model.rotation.x + randf_range(-0.04, 0.04), -0.08, 0.08)
		dents += push.length()
		return
	super(p, push, radius, dv, seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var parent := get_parent()
	if dv > 4.0:
		for part_name in ["BumperF", "BumperR", "MirrorL", "MirrorR"]:
			var part: Node3D = model.find_child(part_name, true, false)
			if part == null or part.has_meta("detached"):
				continue
			var pl := to_local(part.global_position)
			if part_name.begins_with("Bumper"):
				pl = Vector3(0, 0.45, (-1.0 if part_name == "BumperF" else 1.0) * hull_e.z)
			if pl.distance_to(p) < radius + 0.35 and rng.randf() < clampf((dv - 3.0) / 4.0, 0.3, 0.9):
				var away := global_basis * Vector3(signf(pl.x) * 0.5, 0.6, signf(pl.z))
				Crumple.detach(part, parent, linear_velocity * 0.6 + away * rng.randf_range(1.5, 3.5),
					8.0 if part_name.begins_with("Bumper") else 1.5, 45.0)
		for light in ["HeadlightL", "HeadlightR", "TailLightL", "TailLightR"]:
			var l: MeshInstance3D = model.find_child(light, true, false) as MeshInstance3D
			if l != null and not l.has_meta("broken") and to_local(l.global_position).distance_to(p) < radius:
				l.set_meta("broken", true)
				l.material_override = Art.flat(Color("#3A3D44"), 0.3)
				Fx.shards(parent, l.global_position, [Color("#FFF7D6") if light.begins_with("Head") else Color("#E63946"), Color("#FFFFFF")], 6, 0.04, 2.5)
				if light.begins_with("Head"):
					_lights_out[0 if light.ends_with("L") else 1] = true
					_apply_lights()
	var glass: MeshInstance3D = model.find_child("Cabin", true, false) as MeshInstance3D
	if glass != null and dv > 3.0:
		Cars.crack_glass(glass, self, p, dv, seed)
	if dv > 9.0 or (dv > 5.0 and p.y > hull_e.y):
		if glass != null and not glass.has_meta("smashed"):
			Crumple.smash_glass(glass, parent, global_position + Vector3(0, 1.2, 0))
			var sfx = get_tree().get_first_node_in_group("sfx")
			if sfx != null:
				sfx.play_at("shatter", global_position + Vector3(0, 1.0, 0), -2.0, 1.15)
