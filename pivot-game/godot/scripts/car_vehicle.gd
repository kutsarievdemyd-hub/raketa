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
var c_lies := false                # you lie in it more than you sit
var c_alat := Vector2(6.0, 12.0)   # how hard it may corner: slow, fast (m/s²)
var _wheel_vis: Array = []         # (the bicycle's) [node, base transform, front?]
var c_drop := 0.0                  # how much lower the wheels sit on it than they came (raised springs, other wheels)
var c_lift := 0.0                  # ...and how much higher that makes it stand
var _came := Color.WHITE           # the colour it came in
var _lean := 0.0
var _pedal := 0.0
var _given: Node3D


## Before setup(): what it is and what colour, and, if it's one off the street that has been
## knocked about already, how it looks (it stays the car it was).
func configure(k: String, col: Color, had: Node3D = null) -> void:
	car_kind = k
	paint = col
	bike = k == "bicycle"
	_given = had


func _build() -> void:
	if bike:
		_build_bike()
	else:
		_build_car()


func _build_car() -> void:
	kind = "car"
	var spec: Dictionary = Cars.spec(car_kind)
	var w: float = spec["w"]
	var l: float = spec["l"]
	var top: float = spec["body"]
	var cab: Vector4 = spec["cab"]
	var fast: float = spec.get("fast", 1.0)
	mass = spec["mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.42, 0)
	linear_damp = 0.05
	angular_damp = 0.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	rubber = spec.has("rubber")
	pm.bounce = 0.05 if not rubber else 0.85
	physics_material_override = pm
	if _given != null and _given.pieces:
		model = _given
		model.rolls = true
		model.transform = Transform3D.IDENTITY
	else:
		model = Cars.proxy(car_kind, paint, true)
		if _given != null:
			# (nothing the matter with it: the same again, with wheels that turn)
			model.tint(_given._tint)
			_given.queue_free()
	model.set_range(220.0)
	add_child(model)
	_came = model.colour
	_steering_wheel = model.steering
	_steering_base = model.steering_at
	grip_r = 0.16
	grip_turn = 0.4   # (it's close to your nose in a car: whole mittens would hide the road)
	mitten = 0.42
	rider_scale = Cars.rider(car_kind)
	# the physics wheels sit where the model's wheels are
	c_wheel_r = spec["wr"]
	c_wheelbase = spec["wb"]
	c_wheels = []
	for i in 4:
		var n: String = model.WHEELS[i]
		var at: Vector3 = (model.book.parts[model.book.index[n]][2] as Transform3D).origin
		c_wheels.append(Vector3(at.x, c_wheel_r, at.z))
		wheel_off[i] = model.pieces and model.bit(n) == null
	# springs that hold it at 0.15 m, damped a bit firmer than the truck's
	c_susp = 0.3
	c_spring = mass * 9.8 / (4.0 * 0.15)
	c_damp = 0.65 * 2.0 * sqrt(c_spring * mass / 4.0)
	c_arb = c_spring * 0.9
	c_lat = mass * 2.7
	c_roll = mass * 0.012
	c_mu = 1.2
	c_engine = mass * 5.6 * fast
	c_brake = mass * 9.0
	c_lies = spec.has("lies")
	if rubber:
		# (a bumper car turns on the spot, or as good as)
		center_of_mass = Vector3(0, 0.16, 0.0)
		c_mu = 1.3
		c_alat = Vector2(9.0, 9.0)
		c_engine = mass * 4.2
		c_reverse = 4.5
	if c_lies:
		# (a kart: all of it's a hand above the road, and it goes where it's told)
		center_of_mass = Vector3(0, 0.22, 0.05)
		c_mu = 1.9
		c_lat = mass * 3.6
		c_alat = Vector2(15.0, 13.0)
		c_engine = mass * 7.0
	top_speed = spec.get("top", lerpf(32.0, 25.0, clampf((mass - 950.0) / 950.0, 0.0, 1.0)) * (0.6 + 0.4 * fast))
	c_reverse = 8.0
	gear_top = [top_speed * 0.22, top_speed * 0.4, top_speed * 0.58, top_speed * 0.78, 99.0]
	# bodywork, a bit off the ground (the wheels hold it up, not the box)
	for body in [self, _proxy]:
		_shapes_on(body)
	# the driver behind the windscreen, on the left like the truck's; whoever else, by their own door
	seat_spots = []
	door_spots = []
	seats = []
	for i in Cars.seats(car_kind):
		seat_spots.append(Cars.seat(car_kind, i))
		door_spots.append(Cars.door(car_kind, i))
		seats.append(0)
	cargo_lo = Vector3(0, -100, 0)
	cargo_hi = Vector3(0, -100, 0)
	if spec.has("bed"):
		# (what's in the back of a pickup rides along)
		var b: Array = spec["bed"]
		cargo_lo = Vector3(-float(b[2]), float(b[3]) - 0.1, float(b[0]))
		cargo_hi = Vector3(float(b[2]), float(b[3]) + 2.2, float(b[1]))
	hull_c = Vector3(0, cab.y * 0.5, 0)
	hull_e = Vector3(w * 0.5, cab.y * 0.5, l * 0.5)
	sweep_lo = Vector3(-w * 0.5 - 0.05, 0.15, -l * 0.5 - 0.3)
	sweep_hi = Vector3(w * 0.5 + 0.05, cab.y, l * 0.5 + 0.1)
	engine_kind = "car" if not rubber else "hum"
	var big: bool = spec.has("big")
	var at_back: bool = model.book.notes.get("rear_engine", false)
	engine_pos = Vector3(0, 0.6, l * 0.5 - 0.7 if at_back else -l * 0.5 + 0.7)
	horn_sound = "chimes" if car_kind == "ice_cream" else "airhorn" if big and l > 6.0 else "honk"
	horn_pitch = 1.0 if car_kind == "ice_cream" else randf_range(0.8, 0.9) if big else randf_range(0.92, 1.12)
	nose_point = Vector3(0, 0.6, -l * 0.5 - 0.05)
	var ez := l * 0.5 - 0.3 if at_back else -l * 0.5 + 0.5
	steam_spots = [Vector3(0, top, ez), Vector3(-0.3, top, ez + 0.2), Vector3(0.3, top, ez + 0.2)]
	skid_spots = [Vector3(c_wheels[2].x, 0, c_wheels[2].z), Vector3(c_wheels[3].x, 0, c_wheels[3].z)]
	chase_cam = true
	for sx in [-1.0, 1.0]:
		_add_headlight(Vector3(sx * (w * 0.5 - 0.3), 0.92 if big else 0.66, -l * 0.5 - 0.03), false, 26.0, false)
	var pipe: Array = model.book.notes["pipes"][0] if big and not (model.book.notes["pipes"] as Array).is_empty() else [-w * 0.5 + 0.35, 0.26, l * 0.5 + 0.08]
	_add_exhaust(Vector3(pipe[0], pipe[1], pipe[2]), Vector3(0, 1, 0.1) if float(pipe[1]) > 1.5 else Vector3(0, 0.2, 1), 1.0 if big else 0.6)


func _shapes_on(body: Node) -> void:
	Cars.shapes(body, car_kind, 0.3)


func came_in() -> Color:
	return _came


func paint_now(col: Color) -> void:
	paint = col


## Other springs, other wheels: it stands `higher` (m) than it came, on wheels so many times as big.
func stands(higher: float, wheels: float) -> void:
	if bike or kind != "car":
		return
	var spec: Dictionary = Cars.spec(car_kind)
	var was := c_lift
	c_lift = higher
	c_wheel_r = float(spec["wr"]) * wheels
	c_drop = c_wheel_r - float(spec["wr"]) - higher
	center_of_mass = Vector3(0, 0.42 - maxf(0.0, higher) * 0.7 + minf(0.0, higher) * 0.5, 0)
	c_arb = c_spring * (0.9 if higher >= 0.0 else 1.3)
	for i in 2:
		skid_spots[i] = Vector3(c_wheels[i + 2].x * (1.0 + (wheels - 1.0) * 0.25), -higher, c_wheels[i + 2].z)
	for i in door_spots.size():
		door_spots[i] = Vector3(door_spots[i].x, -higher, door_spots[i].z)
	if model != null and model._far != null:
		model._far.position.y = -higher     # (its plain double's wheels don't come off it)
	# (it's stood up, not shot up)
	if is_host and is_inside_tree() and absf(higher - was) > 0.001:
		var f := -global_basis.z
		place(global_position - Vector3(0, was, 0), atan2(-f.x, -f.z))


func place(pos: Vector3, yaw: float) -> void:
	super(pos + Vector3(0, c_lift, 0), yaw)


func _pipes() -> Array:
	var w: float = hull_e.x
	var l: float = hull_e.z
	if Tuning.at(tune, "pipes") > 0:
		var k := w / 0.9
		var y := 0.27 if w < 1.1 else 0.42
		return [Vector3(-0.12 * k, y, l + 0.16), Vector3(0.12 * k, y, l + 0.16), Vector3(-0.255 * k, y, l + 0.16), Vector3(0.255 * k, y, l + 0.16)]
	var own: Array = model.book.notes.get("pipes", [])
	var out: Array = []
	for p in own:
		if float(p[1]) < 1.2:
			out.append(Vector3(p[0], p[1], maxf(float(p[2]), l - 0.1)))
	return out if not out.is_empty() else [Vector3(-w + 0.35, 0.26, l + 0.05), Vector3(w - 0.35, 0.26, l + 0.05)]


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


func can_exit() -> bool:
	return true


func wear() -> float:
	return minf(0.7, super() + 0.2 * wheel_off.count(true))


## On a bicycle you lean with it, and hold the handlebars.
func rider_frame() -> Transform3D:
	return Art.shown(model) if bike else Art.shown(self)


func grips() -> Array:
	if not bike:
		return super()
	var bar: Transform3D = Art.shown(model) * Transform3D(Basis(Vector3.UP, -steer * 1.4), Vector3(0, 0.89, -0.4))
	return [bar * Vector3(-0.22, 0.0, 0.03), bar * Vector3(0.22, 0.0, 0.03)]


func hud_info() -> Dictionary:
	var mph := absf(speed) * 2.237
	if bike:
		return {"enter": "ride", "keys": [["WASD", "pedal"], ["E", "get off"]], "horn": "ring", "value": mph, "unit": "mph",
			"max": 25.0, "danger": false, "extra": ""}
	var keys := [["WASD", "drive"], ["Space", "handbrake"], ["E", "get out"]]
	if t_tank > 0.0:
		keys.insert(1, ["Shift", "nitro"])
	return {"enter": "drive your " + String(Tuning.CALLS.get(car_kind, "car")) if bay >= 0 else "drive", "keys": keys, "horn": "siren" if has_siren() else "jingle" if car_kind == "ice_cream" else "honk",
		"value": mph, "unit": "mph", "max": 80.0, "danger": mph > 55.0, "extra": "", "tank": nitro / t_tank if t_tank > 0.0 else -1.0}


## Raycast wheels with this car's numbers (the truck's _drive, but nothing hard-wired).
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd_body := -xf.basis.z
	speed = state.linear_velocity.dot(fwd_body)
	_squirt(dt)
	var push := t_push * (NITRO_PUSH if boosting else 1.0)
	var top := top_speed * t_top * (NITRO_TOP if boosting else 1.0)
	var v_abs := absf(speed)
	var a_lat := lerpf(c_alat.x, c_alat.y * t_grip * (1.0 + 0.14 * t_hand), clampf((v_abs - 8.0) / 10.0, 0.0, 1.0))
	var max_steer := clampf(atan(c_wheelbase * a_lat / maxf(v_abs * v_abs, 0.01)), 0.1, 0.62)
	var target := steer_input * max_steer
	var rate := lerpf(2.4, 1.1, clampf(v_abs / top_speed, 0.0, 1.0)) * (1.0 if t_tail > 0.9 else 1.5)
	if absf(target) < absf(steer) or signf(target) != signf(steer):
		rate = 3.2
	steer = move_toward(steer, target, dt * rate)
	var space := state.get_space_state()
	var com := xf * center_of_mass
	_grounded = 0
	var hits: Array = []
	for i in c_wheels.size():
		var wl: Vector3 = c_wheels[i]
		var wr := c_wheel_r if not wheel_off[i] else c_wheel_r * 0.45   # (down on the hub)
		var mount := xf * (wl + Vector3(0, c_susp - 0.15 + c_drop, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (c_susp + wr), 1 | 2)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			hits.append(null)
			continue
		var spring_len: float = mount.distance_to(hit["position"]) - wr
		_comp[i] = c_susp - spring_len
		hits.append([hit["position"], mount, _carrier(hit["collider"]), ICE * (3.2 if t_studs else 1.0) if (hit["collider"] as Object).has_meta("ice") else c_mu * t_grip * (1.0 + 0.14 * t_hand)])
	var drive_scale := 1.0 - limp
	for i in c_wheels.size():
		if hits[i] == null:
			continue
		_grounded += 1
		var p: Vector3 = hits[i][0]
		var mount: Vector3 = hits[i][1]
		var x: float = _comp[i]
		var r := p - com
		var v := state.linear_velocity + state.angular_velocity.cross(r) - _carried(hits[i][2], p)
		var other := i ^ 1
		var arb: float = c_arb * (x - float(_comp[other])) if hits[other] != null else 0.0
		var load := maxf(0.0, c_spring * x - c_damp * v.dot(up) + arb)
		state.apply_force(up * load, mount - xf.origin)
		_press(hits[i][2], up * load, p)
		var front := i < 2
		var fwd := fwd_body.rotated(up, -steer) if front else fwd_body
		var side := fwd.cross(up)
		var v_side := v.dot(side)
		var v_fwd := v.dot(fwd)
		var lat := c_lat * t_side * (0.25 if (handbrake and not front) else 1.0) * (1.0 if front else t_tail)
		var f_lat := -v_side * lat
		var f_long := -v_fwd * c_roll
		if wheel_off[i]:
			# metal on tarmac: it drags, and it neither steers nor drives
			f_lat *= 0.35
			f_long = -signf(v_fwd) * minf(load * 0.5, absf(v_fwd) * mass * 0.25 / dt)
			state.apply_force(side * f_lat + fwd * f_long, p - xf.origin)
			continue
		var share := t_front if front else 1.0 - t_front
		if share > 0.0:
			if throttle > 0.0 and speed < top * (1.0 - limp * 0.5):
				# a bit less shove near the top (it's a city car, not a rocket)
				var fade := 1.0 - clampf((speed / top - 0.7) / 0.3, 0.0, 1.0) * 0.6
				f_long += throttle * c_engine * 0.5 * push * share * drive_scale * fade * uphill(fwd_body.y) * (1.0 if _rough <= 0.0 or t_studs else 0.15)
			elif throttle < 0.0 and speed > -c_reverse and speed < 1.0:
				f_long += throttle * c_engine * 0.3
		if (throttle < 0.0 and speed > 1.0) or (throttle > 0.0 and speed < -1.0):
			f_long += -signf(v_fwd) * c_brake * t_brake * 0.25
		if handbrake and not front:
			f_long += -signf(v_fwd) * minf(c_brake * 0.4, absf(v_fwd) * mass * 0.25 / dt)
		if driver() != 0 and throttle == 0.0 and not handbrake:
			# foot off: it slows down by itself and stops (it used to creep on for ten seconds)
			var drag := (0.4 if bike else 1.7) if absf(v_fwd) < 5.0 else 0.4
			f_long += -signf(v_fwd) * minf(mass * 0.25 * drag, absf(v_fwd) * mass * 0.25 / dt * 0.5)
		if driver() == 0 and absf(v_fwd) < 3.0:
			f_long += -v_fwd * mass * 0.25 / dt * 0.5
		var f := side * f_lat + fwd * f_long
		var max_f: float = float(hits[i][3]) * load
		if f.length() > max_f:
			f = f.normalized() * max_f
		state.apply_force(f, p - xf.origin)
	if rubber:
		# (nor does anybody turn over a bumper car, or drive up another one's back)
		state.apply_torque(up.cross(Vector3.UP) * mass * 70.0 - state.angular_velocity * Vector3(1, 0, 1) * mass * 7.0)
		if state.linear_velocity.y > 0.5:
			state.linear_velocity.y = 0.5
	if bike and _grounded >= 2:
		# nobody tips a bicycle over by turning: it stays (nearly) upright on its own
		var tilt := up.cross(Vector3.UP)
		state.apply_torque(tilt * mass * 30.0 - state.angular_velocity * Vector3(1, 0, 1) * mass * 2.0)


var _airbag: Node3D

func _animate(delta: float) -> void:
	_spin += speed * delta / c_wheel_r
	if not bike:
		for i in 4:
			_lifts[i] = lerpf(_lifts[i], (clampf(float(_comp[i]) - 0.15, -0.12, 0.11) if is_host else 0.0) + c_drop, minf(1.0, delta * 25.0))
		model.roll(_spin, steer, _lifts)
		_show_lights(delta, siren != null or flash)
		if _lamp != null and is_instance_valid(_lamp):
			var on := (siren != null or flash) and fposmod(world.time * 2.6, 1.0) < 0.5
			(_lamp.get_child(1) as MeshInstance3D).material_override.emission_energy_multiplier = 5.0 if on else 0.0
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
		_exhaust.speed_scale = 1.0 + absf(throttle) * 0.9
		_exhaust.amount_ratio = 0.3 + absf(throttle) * 0.7
	_sound_engine(delta, driving)


## The siren (police, ambulance, firemen): the horn button turns it on and off.
var siren: AudioStreamPlayer3D
var flash := false                 # only the blue lights, not a sound
var _lamp: Node3D                  # (the police have borrowed it, and stuck one of theirs on the roof)

func has_siren() -> bool:
	return (car_kind in Cars.SIRENS or _lamp != null) and not burnt


func wail(on: bool, lights := false) -> void:
	flash = lights and has_siren()
	if not on or not has_siren():
		if siren != null:
			siren.queue_free()
			siren = null
		return
	if siren == null:
		siren = Cars.siren(self) if car_kind != "ice_cream" else Cars.jingle(self)


## Theirs for now: a blue lamp with a magnet under it, a bit crooked.
func lend() -> void:
	if _lamp != null or car_kind in Cars.SIRENS:
		return
	var cab: Vector4 = Cars.spec(car_kind)["cab"]
	_lamp = Node3D.new()
	_lamp.name = "Borrowed"
	_lamp.position = Vector3(-cab.x * 0.22, cab.y + 0.01, cab.w - cab.z * 0.5 + minf(cab.z * 0.3, 1.0))
	_lamp.rotation = Vector3(0.0, 0.4, 0.07)
	var foot := CylinderMesh.new()
	foot.top_radius = 0.12
	foot.bottom_radius = 0.15
	foot.height = 0.07
	foot.radial_segments = 16
	var dome := SphereMesh.new()
	dome.radius = 0.11
	dome.height = 0.26
	dome.radial_segments = 16
	dome.rings = 8
	for e in [[foot, Art.flat(Color("#1C1E24"), 0.6), 0.03], [dome, StandardMaterial3D.new(), 0.1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = e[1]
		mi.position.y = e[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 180.0
		_lamp.add_child(mi)
	var m: StandardMaterial3D = (_lamp.get_child(1) as MeshInstance3D).material_override
	m.albedo_color = Color("#1B57D6")
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color("#2F78FF")
	m.emission_energy_multiplier = 0.0
	add_child(_lamp)


## A knock (every peer, from the same seed): panels, bits, lamps and glass are the model's
## business; what that does to the driving is ours.
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int, wide := 0.0) -> void:
	if model == null:
		return
	if bike:
		# a bicycle just gets bent (and rattles)
		model.rotation.x = clampf(model.rotation.x + randf_range(-0.04, 0.04), -0.08, 0.08)
		dents += push.length()
		return
	if c_lies:
		dv *= 0.45      # (a kart is a bumper with a seat on it)
	var parent := get_parent()
	var at := global_transform * p
	var did: Dictionary = model.knock(self, p, push * 1.3, dv, seed, linear_velocity if is_host else seen_velocity, wide)
	_steering_wheel = model.steering
	dents += push.length()
	for i in did["wheels"]:
		wheel_off[i] = true
		limp = minf(0.6, limp + 0.2)
	if (did["dark"] as Array).has(true):
		for i in 2:
			_lights_out[i] = _lights_out[i] or did["dark"][i]
		_apply_lights()
	Fx.dust(parent, at - Vector3(0, 0.2, 0), 0.7 + dv * 0.08)
	Fx.shards(parent, at, [paint, Color("#C9CED6"), Color("#2A2D33")], 5 + mini(int(dv), 9), 0.05, 3.0)
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null and int(did["glass"]) >= 2:
		sfx.play_at("shatter", global_position + Vector3(0, 1.0, 0), -2.0, randf_range(1.05, 1.25))
	_knock_out(model.panes, seed)
	if extras != null:
		Tuning.knocked(self, p, dv, seed, linear_velocity if is_host else seen_velocity)
	if dv > 9.5 and p.z < 0.0 and _airbag == null and driver() != 0:
		_pop_airbag()


## Bang: a big white cushion, just when you wanted to see where you're going.
func _pop_airbag() -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 28
	s.rings = 14
	m.mesh = s
	m.material_override = Art.flat(Color("#EFEBE2"), 0.92)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.05), _steering_base.origin)
	_airbag = m
	var up := _steering_base.basis.y.normalized()
	if up.z < 0.0:
		up = -up
	var at := _steering_base.origin + up * 0.13
	var full := Basis(Quaternion(Vector3.BACK, up)).scaled_local(Vector3(0.52, 0.52, 0.3))
	var tw := m.create_tween()
	tw.tween_property(m, "transform", Transform3D(full, at), 0.06)
	tw.tween_interval(1.1)
	tw.tween_property(m, "transform", Transform3D(Basis(Quaternion(Vector3.BACK, up)).scaled_local(Vector3(0.3, 0.42, 0.05)), at + Vector3(0, -0.16, 0.02)), 1.6).set_trans(Tween.TRANS_SINE)
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		sfx.play_at("bonk", global_transform * at, 0.0, 0.6)


## It blew up.
func burn_out(late := false, seed := 0) -> void:
	burnt = true
	limp = 1.0
	if bike:
		return
	model.burn_out(self, late, seed)
	if extras != null:
		if late:
			extras.queue_free()
			extras = null
		else:
			for e in extras.find_children("Glow", "", true, false) + extras.find_children("Tubes", "", true, false) + extras.find_children("NeonLight", "", true, false):
				e.queue_free()
			Tuning.knocked(self, Vector3.ZERO, 40.0, seed, Vector3(0, 4.0, 0))
	_steering_wheel = model.steering
	for i in 4:
		wheel_off[i] = model.bit(model.WHEELS[i]) == null
	_lights_out = [true, true]
	_apply_lights()
	if _airbag != null:
		_airbag.queue_free()
		_airbag = null


func mend() -> void:
	if bike:
		return
	Crash.unfold(self, [_proxy])
	remove_child(model)
	model.queue_free()
	burnt = false
	dents = 0.0
	hurt = 0.0
	limp = 0.0
	wheel_off = [false, false, false, false]
	_damage_shown = crashes
	_lights_out = [false, false]
	model = Cars.proxy(car_kind, paint, true)
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	model.set_range(220.0)
	add_child(model)
	_steering_wheel = model.steering
	_steering_base = model.steering_at
	_apply_lights()
	if not tune.is_empty():
		Tuning.put_on(self, tune)
