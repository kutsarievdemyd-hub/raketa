## Whatever flies, with somebody at the controls: planes, a flying boat, helicopters, balloons and
## an airship (planes.gd has their numbers, their books say where everything on them is).
## With wings: taxi like a truck (the nose wheel steers), hold W down the runway and she lifts off.
## In the air W climbs, S descends (and slows down: that's how you land), A/D bank and turn. Below
## stall speed she just drops. She sits on raycast landing gear legs, like the truck's springs.
## What hovers goes ahead and back with W and S, up with Space and down with Shift.
## Every one of them can lose a wing, a propeller or its tail, and then it flies like it.
extends "res://scripts/truck.gd"

const Planes = preload("res://scripts/planes.gd")
const Rig = preload("res://scripts/plane_rig.gd")

const G_SUSP := 0.5
const CEILING := 420.0
const EDGE := 3400.0        # metres from the middle of the map: here it turns round by itself

var plane_kind := "air_freighter"
var paint = null            # its colour, for the ones that come in more than one
var spec: Dictionary = {}
var way := "wing"           # how it flies (planes.gd)
var rig: RefCounted
var floats := false         # it swims
var tough := 1.0
var legs: Array = []        # [where the wheel is, its radius, does it steer, spring, damping]
var hulls: Array = []       # its boxes (AABB): where on it a knock can land
var _whole_hulls: Array = []    # the same while it was in one piece,
var _boxes: Array = []          # and its shapes in the physics to them, its own and its proxy's
var power := 0.0            # the throttle the engines are actually at (0..1)
var air_k := 0.0            # 0 on the wheels, 1 flying
var altitude := 0.0         # above the ground (or the sea)
var over_sea := false
var lift_input := 0.0       # the stick: +1 pulled (nose up), -1 pushed (nose down)
var yaw_input := 0.0        # the rudder: A and D
var lever := 0.6            # with wings, in the air: where the throttle's lever is (0..1)
var climb := 0.0            # rad: the way up or down it keeps to while nobody touches the stick
var stalled := 0.0          # it's falling because it was too slow
var flaps := 0.0            # 0..1: wheels and flaps out
var spoiler := 0.0          # 0..1: the brakes on the wings
var _loose := 0.0           # 0 on its wheels, 1 off them
var _corner := 0.0
var _insists := 0.0
var _planes := 0.0
var trick := false          # showing off (it leaves smoke)
var v_stall := 16.0         # m/s: no lift below this
var v_fly := 26.0           # full lift from here
var v_cruise := 42.0
var _air_t := 0.0
var _inertia := Vector3.ONE
var _grip := 0.6            # its brakes
var _alt_tick := 0
var _was_wet := false
var _wing := [1.0, 1.0]     # what's left of the left one and the right one
var _tail := 1.0
var _engines := 1.0
var _stunt := {}
var _stunt_cd := 0.0
var _t := 0.0
var _smoke: GPUParticles3D
var _wash: GPUParticles3D
var _given: Node3D


## Before setup(): which one, what colour, and, if it's one that stood about somewhere, how it
## looks by now.
func configure(k: String, col = null, had: Node3D = null) -> void:
	plane_kind = k
	paint = col
	if had != null and not had.pieces:
		had.free()      # (as good as new: one whose propellers turn takes its place)
		had = null
	_given = had


func _build() -> void:
	kind = "plane"
	spec = Planes.KINDS[plane_kind]
	way = spec["way"]
	floats = way == "sea"
	tough = spec["tough"]
	var n := Planes.notes(plane_kind)
	mass = spec["mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = spec["com"]
	_inertia = Planes.inertia(plane_kind)
	inertia = _inertia
	# (no hidden air brake: the project's default damping would add to ours and cap the speed)
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.05
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	physics_material_override = pm
	var v: Array = spec["v"]
	if way == "wing" or way == "sea":
		v_stall = v[0]
		v_fly = v[1]
		v_cruise = v[2]
	else:
		v_stall = 0.0
		v_fly = 1.0
		v_cruise = v[0]
	_make_legs(n)

	model = _given if _given != null else Planes.proxy(plane_kind, paint, true)
	if _given != null:
		model.transform = Transform3D.IDENTITY
		_given = null
	add_child(model)
	model.set_range(4000.0)
	rig = Rig.new(model)
	_bind()
	rider_scale = Planes.RIDER
	seat_spots = []
	door_spots = []
	seats = []
	for i in (n["seats"] as Array).size():
		seat_spots.append(Planes.seat(plane_kind, i))
		door_spots.append(Planes.door(plane_kind, i))
		seats.append(0)

	# its boxes: the body's own (the camera, dents and walls go by it) out of the ones down its middle
	var body := AABB()
	for s in n["shapes"]:
		var box := AABB(Vector3(s[0], s[1], s[2]) - Vector3(s[3], s[4], s[5]) * 0.5, Vector3(s[3], s[4], s[5]))
		hulls.append(box)
		if absf(float(s[0])) < 0.1 and float(s[3]) > 0.3 and float(s[3]) < 5.0 and float(s[1]) < 7.0:
			body = box if body.size == Vector3.ZERO else body.merge(box)
	hull_c = body.get_center()
	hull_e = body.size * 0.5
	var l: float = n["l"]
	var w: float = n["w"]
	nose_point = Vector3(0, hull_c.y, body.position.z)
	sweep_lo = Vector3(-w * 0.5, 0.2, body.position.z)
	sweep_hi = Vector3(w * 0.5, float(n["roof"]), body.end.z)
	for b in [self, _proxy]:
		var had: int = (b as Node).get_child_count()
		Planes.shapes(b, plane_kind)
		_boxes.append((b as Node).get_children().slice(had, had + hulls.size()))
	if way == "balloon":
		# (the cloth bumps into things as well, softly)
		var ball := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 6.4
		ball.shape = sp
		ball.position = Vector3(0, 12.6, 0)
		add_child(ball)
		pm.friction = 0.15
		pm.bounce = 0.2

	cargo_lo = Vector3(0, -100, 0)
	cargo_hi = Vector3(0, -100, 0)
	if Planes.HOLDS.has(plane_kind):
		_make_hold(Planes.HOLDS[plane_kind])
	engine_kind = spec["engine"]
	engine_pos = Vector3(0, hull_c.y + 1.0, hull_c.z * 0.5)
	horn_sound = "honk" if l < 12.0 else "airhorn"
	horn_pitch = 1.5 if way != "balloon" else 2.4
	var pipes: Array = n.get("pipes", [])
	var hot: Array = pipes if not pipes.is_empty() else n.get("props", [])
	steam_spots = []
	for i in 3:
		if hot.is_empty():
			steam_spots.append(Vector3(0, hull_c.y + hull_e.y, hull_c.z))
		else:
			var h: Array = hot[i % hot.size()]
			var off := 0 if hot == pipes else 1
			steam_spots.append(Vector3(h[off], float(h[off + 1]) + 0.3, h[off + 2]))
	chase_cam = true
	chase_back = clampf(maxf(l, float(n["roof"])) * 0.8 + 5.0, 10.0, 34.0)
	if way == "balloon":
		chase_high = 7.5
	var beams: Array = n.get("beams", [])
	for i in mini(beams.size(), 2):
		var at := Vector3(beams[i][0], beams[i][1], beams[i][2])
		_add_headlight(at + Vector3(0, 0, -0.1), i == 0, 90.0, false)
	if beams.size() == 1:
		_headlights.append(null)
		_headlights.append(null)
	add_to_group("planes")


## The landing gear springs hold her at 0.15 m compression, each leg its share of the weight.
func _make_legs(n: Dictionary) -> void:
	var front: Array = []
	var back: Array = []
	for e in n.get("wheels", []):
		(front if (bool(e[5]) and way != "heli") or (way == "heli" and float(e[3]) < 0.0) else back).append(e)
	var cz := center_of_mass.z
	var zf := 0.0
	var zb := 0.0
	for e in front:
		zf += float(e[3]) / front.size()
	for e in back:
		zb += float(e[3]) / back.size()
	var share := clampf((zb - cz) / (zb - zf), 0.05, 0.6) if not front.is_empty() and not back.is_empty() and absf(zb - zf) > 0.1 else 1.0
	for e in n.get("wheels", []):
		var first: bool = e in front
		var s: float = (share / front.size() if first else (1.0 - share) / back.size()) if not front.is_empty() and not back.is_empty() else 1.0 / (front.size() + back.size())
		var k: float = s * mass * 9.8 / 0.15
		legs.append([Vector3(e[1], e[2], e[3]), float(e[4]), bool(e[5]), k, 2.0 * 0.6 * sqrt(k * s * mass), false])     # (the last: it's gone)
	# (one with a tail wheel goes on its nose if you're rough with the brakes)
	_grip = 0.62 if front.is_empty() or back.is_empty() or zf < zb else clampf((cz - zb) / maxf(center_of_mass.y, 0.5) * 0.85, 0.15, 0.62)
	_comp = []
	for i in legs.size():
		_comp.append(0.0)


## The hold: a ramp at the back, a light, and whatever's in it rides along.
func _make_hold(h: Dictionary) -> void:
	cargo_lo = h["from"]
	cargo_hi = h["to"]
	var hinge: Vector3 = h["hinge"]
	ramp_frame = Transform3D(Basis(), hinge)
	ramp_size = h["size"]
	ramp_open_angle = deg_to_rad(24.0)
	ramp_closed_angle = deg_to_rad(h["shut"])
	ramp_angle = ramp_open_angle
	ramp_fits_ground = true
	var top: float = h["top"]
	var wide := ramp_size.x + 0.3
	_tailgate = Art.shape_box(self, Vector3(0, (hinge.y + top) * 0.5, hinge.z + 0.06), Vector3(wide, top - hinge.y, 0.12))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(0, (hinge.y + top) * 0.5, hinge.z + 0.06), Vector3(wide, top - hinge.y, 0.12))
	_make_ramp(Art.flat(Color("#B8BEC6"), 0.4, 0.7), int(ramp_size.y / 0.36), 0.34)
	var dome := OmniLight3D.new()
	dome.light_color = Color("#FFE9C7")
	dome.light_energy = 0.8 if ramp_size.x < 3.0 else 1.6
	dome.omni_range = 6.5 if ramp_size.x < 3.0 else 11.0
	dome.shadow_enabled = false
	dome.distance_fade_enabled = true
	dome.distance_fade_begin = 40.0
	dome.distance_fade_length = 15.0
	dome.position = Vector3(0, cargo_hi.y - 0.4, (cargo_lo.z + cargo_hi.z) * 0.5)
	add_child(dome)


## The parts of the model we turn ourselves (again after it has come apart).
func _bind() -> void:
	_steering_wheel = model.steering
	_steering_base = model.steering_at
	grip_r = 0.17 if way != "balloon" else 0.0
	grip_turn = 0.5
	mitten = 0.5


func place(pos: Vector3, yaw: float) -> void:
	super(pos, yaw)
	var r := Planes.rest(plane_kind)
	if r != Transform3D.IDENTITY:
		global_transform = global_transform * r
		PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
		net_xform = global_transform
		_prev_xform = global_transform
		if is_inside_tree():
			reset_physics_interpolation()
	_stunt = {}


## Off it goes at `v`. (Put up in the air like that it flies on by itself, the throttle at the middle.)
func launch(v: Vector3) -> void:
	super(v)
	_forget_speed()
	if (way == "wing" or way == "sea") and v.length() > v_fly * 0.8:
		air_k = 1.0
		_air_t = 1.0
		_loose = 1.0
		power = 0.58
		lever = 0.58
		climb = 0.0
		stalled = 0.0
		altitude = maxf(altitude, 12.0)


# ---------------------------------------------------------------- physics (host)

## The invisible walls in the shallows keep trucks and people out of the sea, not planes: she
## flies (and lands, and rolls) through them, wheels and all.
func _ready() -> void:
	for w in get_tree().get_nodes_in_group("sea_wall"):
		if w is PhysicsBody3D:
			add_collision_exception_with(w)
			_ray_exclude.append((w as PhysicsBody3D).get_rid())


func can_exit() -> bool:
	if _soaked > 0.0 and global_position.y < SEA_LEVEL + 1.5:
		return true
	if way == "wing" or way == "sea":
		return _air_t < 0.2 and absf(speed) < 8.0
	return altitude < 2.2 and linear_velocity.length() < 6.0


func _drive(state: PhysicsDirectBodyState3D) -> void:
	_t += state.step
	speed = state.linear_velocity.dot(-state.transform.basis.z)
	if way == "wing" or way == "sea":
		_fly(state)
	else:
		_hover(state)


## The legs: springs, tyres (or skids), the steerable nose wheel, brakes. How many stand on something.
func _stand(state: PhysicsDirectBodyState3D, braking: bool, skids := false) -> void:
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd := -xf.basis.z
	var v := state.linear_velocity
	var w := state.angular_velocity
	var com := xf * center_of_mass
	var space := state.get_space_state()
	_grounded = 0
	for i in legs.size():
		var g: Vector3 = legs[i][0]
		var r: float = legs[i][1]
		if legs[i][5] or (rig.gear > 0.4 and rig.notes.has("folds")):
			_comp[i] = 0.0
			continue
		var mount := xf * (g + Vector3(0, G_SUSP - 0.15, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (G_SUSP + r), 1)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			continue
		var x: float = G_SUSP - (mount.distance_to(hit["position"]) - r)
		_comp[i] = x
		_grounded += 1
		var p: Vector3 = hit["position"]
		var pv := v + w.cross(p - com)
		# (stiffer the further it's pressed in: she doesn't bury her nose when she brakes)
		var load := maxf(0.0, float(legs[i][3]) * (x + 3.5 * maxf(0.0, x - 0.17)) - float(legs[i][4]) * pv.dot(up))
		# (the ground pushes straight up, however it's sitting: one on its tail doesn't creep backwards)
		var n: Vector3 = hit["normal"]
		state.apply_force((n if n.dot(up) > 0.7 else up) * load, mount - xf.origin)
		var turns: bool = legs[i][2]
		var wf := fwd.rotated(up, -steer) if turns else fwd
		var ws := wf.cross(up)
		var vf := pv.dot(wf)
		var f_lat := -pv.dot(ws) * mass * 7.2 / legs.size()
		var f_long := -vf * mass * 0.005
		if skids:
			f_long = -vf * mass * 7.2 / legs.size()
		elif braking and not turns:
			f_long += -signf(vf) * minf(load * _grip, absf(vf) * mass * 0.4 / maxi(1, legs.size() - 1) / dt)
		var f := ws * f_lat + wf * f_long
		var cap := 0.95 * load
		if f.length() > cap:
			f = f.normalized() * cap
		state.apply_force(f, p - xf.origin)
	if _grounded > 0 and _air_t > 0.4 and v.y < -4.6 - tough - 1.5 * t_hand and is_host:
		_touched.call_deferred(-v.y)
	_air_t = _air_t + dt if _grounded == 0 else 0.0
	air_k = move_toward(air_k, 1.0 if _air_t > 0.25 else 0.0, dt * 2.0)


const BACKS := 6.0         # m/s: how fast it goes backwards
const CARRY := 0.14        # rad: how far above the way it's going the nose has to be, to carry its weight at v_fly
const TEARS := 0.3         # rad: further than this and the air comes off the wing

## With wings. The stick asks for lift: pull, and the way it's going bends up (or round the corner, if it's
## leaning over); let go, and it keeps to the way it was going. The throttle is a lever that stays where you put it.
func _fly(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var b := xf.basis
	var up := b.y
	var fwd := -b.z
	var v := state.linear_velocity
	var w := state.angular_velocity
	var fast := v.length()
	var pilot := driver() != 0 and not burnt
	var th := throttle if pilot else 0.0
	var roll := steer_input if pilot else 0.0
	var pull := lift_input if pilot else 0.0
	var turn := yaw_input if pilot else 0.0
	var brake := handbrake and pilot
	# S backs it up as soon as it stands, and so does pulling the stick: the arrow down is "back" to most people
	var slow := speed < 2.5 and air_k < 0.5
	var back := pilot and slow and (th < -0.05 or (pull > 0.3 and absf(th) < 0.05 and power < 0.1))
	var wet := xf.origin.y < SEA_LEVEL + 0.3 and not floats
	var home_dir := _turn_back(xf.origin, fwd)
	if home_dir != 0.0:
		turn = home_dir
		roll = 0.0

	# --- on its wheels (or its hull)
	var st := clampf(turn + roll, -1.0, 1.0)
	steer = move_toward(steer, st * clampf(0.55 - absf(speed) * 0.018, 0.08, 0.55), dt * 1.8)
	_stand(state, not pilot or ((brake or ((th < 0.0 or back) and speed > 0.3)) and air_k < 0.5))
	var swims := _swim(state, pilot, st) if floats else 0.0
	if swims > 0.0:
		_air_t = 0.0
		air_k = move_toward(air_k, 0.0, dt * 2.0)
	if not _stunt.is_empty():
		_do_stunt(state)
		climb = 0.0
		return
	var down := _grounded > 0 or swims > 0.0
	_loose = move_toward(_loose, 0.0 if down else 1.0, dt * 7.0)

	# --- the engines
	var want := 0.0
	var spoil := 0.0
	if pilot and not wet:
		if air_k < 0.5 and (down or altitude < 1.5):
			# (S on the way down the runway: the engines blow the other way; standing: it backs up)
			want = th if th > 0.05 else ((-0.75 if speed > 9.0 else -0.25 if speed < 0.5 else 0.0) if th < -0.05 or back else 0.0)
			lever = maxf(want, 0.0)
		else:
			lever = clampf(lever + th * dt * 0.55, 0.0, 1.0)
			want = lever
			if (brake and not spec.has("stunts")) or (th < -0.05 and lever <= 0.0):
				spoil = 1.0
	elif not pilot:
		lever = 0.0
	power = move_toward(power, want, dt * 0.9)
	var push: float = spec["push"]
	var q := pow(maxf(speed, 0.0) / v_fly, 2.0)      # how hard the air blows: 1 is what it takes to fly
	flaps = move_toward(flaps, 1.0 if pilot and lever < 0.5 and fast < v_fly * 1.5 and altitude < 130.0 and not down else 0.0, dt * 0.5)
	# (the brakes on the wings go in again before it gets too slow to fly)
	spoiler = move_toward(spoiler, spoil * clampf((fast / v_fly - 1.12) / 0.3, 0.0, 1.0), dt * 3.0)
	var acc := fwd * power * push * _engines * (1.0 - limp * 0.6)
	if back and down and speed < 0.5 and not brake:
		# (at a good walking pace, and quickly: nobody waits for a plane to make up its mind)
		acc = fwd * clampf((-BACKS - speed) * 1.6, -3.4, 1.0) * (0.0 if burnt else 1.0)

	# --- the wings
	var left: float = _wing[0]
	var right: float = _wing[1]
	var wings := (left + right) * 0.5 * (1.0 + 0.25 * flaps)
	var vd := v / maxf(fast, 0.01)
	var vl := b.inverse() * v
	var ahead := maxf(-vl.z, 0.01)
	var alpha := atan2(-vl.y, ahead) if fast > 3.0 else 0.0      # how far the nose is above the way it's going...
	var beta := atan2(vl.x, ahead) if fast > 3.0 else 0.0        # ...and how far it slips to the right
	# (a hull planes along with its nose up all by itself, and comes unstuck)
	_planes = move_toward(_planes, 1.0 if swims > 0.0 and th > 0.05 and (pull > 0.08 or q > 1.7) else 0.0, dt * 1.6)
	alpha += 0.14 * _planes
	var top := TEARS / CARRY
	var cl := alpha / CARRY
	if absf(alpha) > TEARS:
		cl = signf(alpha) * lerpf(top, top * 0.45, clampf((absf(alpha) - TEARS) / 0.3, 0.0, 1.0))
	var most_g: float = spec.get("g", 2.4)
	var n := clampf(q * cl * wings, -most_g, most_g * 1.15)
	if wet or burnt:
		n = 0.0
	if down and th <= 0.05 and lever < 0.3:
		n = minf(n, 0.55 if th > -0.05 else 0.15)      # (down is down)
	var ld := up - vd * up.dot(vd)
	if ld.length() > 0.05:
		acc += ld.normalized() * n * 9.8
	if left != right:
		# (the one that's left goes up, and over she goes)
		state.apply_torque(b * Vector3(0, 0, (right - left) * _inertia.z * 2.6 * minf(q, 1.6)))
	# it goes where its nose points, and round the corner a bit quicker than a real one
	var blows := minf(q * 1.5, 1.0) * _loose
	acc -= b.x * vl.x * 2.4 * blows
	_corner = move_toward(_corner, turn, dt * 2.2)
	var flat := Vector3(vd.x, 0, vd.z)
	if flat.length() > 0.2 and _corner != 0.0:
		acc += flat.normalized().cross(Vector3.UP) * _corner * minf(fast, v_cruise * 1.1) * float(spec["turn"]) * 0.55 * blows
	# what holds it back: the air, the lift it makes, the wheels and flaps, the brakes
	var drag := push * 0.58 / (v_cruise * v_cruise) * fast * fast + 0.28 * n * n / maxf(q, 0.3) * minf(q, 1.0) \
		+ 0.4 * flaps * minf(q, 2.0) + spoiler * minf(0.8 + fast * 0.06, 3.4) + maxf(0.0, fast - v_cruise * 1.5) * 0.6
	if not down and altitude < 9.0:
		drag *= lerpf(0.45, 1.0, altitude / 9.0)      # (it floats a bit on the air between the wings and the ground)
	if fast > 0.5:
		acc -= vd * drag
	state.apply_central_force(acc * mass)

	# --- where the nose goes
	var gam := asin(clampf(vd.y, -1.0, 1.0)) if fast > 3.0 else 0.0
	var bank := -asin(clampf(b.x.y, -1.0, 1.0))
	if up.y < 0.0:
		bank = (PI if bank >= 0.0 else -PI) - bank
	var most := minf(most_g, q * wings * top * 0.93)
	# (what keeps it level, however it leans; past leaning a lot it just goes down)
	var hold := lerpf(cos(gam) / maxf(cos(bank), 0.4), cos(gam) * cos(bank), smoothstep(1.05, 1.45, absf(bank)))
	hold = minf(hold, most)
	var asks := hold
	if absf(pull) > 0.08:
		climb = clampf(gam + pull * 0.05, -0.9, 0.75)
		if absf(climb) < 0.045:
			climb = 0.0
		asks = hold + (pull * maxf(most - hold, 0.3) if pull > 0.0 else pull * 1.6)
	else:
		var to := climb
		if xf.origin.y > CEILING:
			to = minf(to, (CEILING - xf.origin.y) * 0.01)
		# (never up so steeply that it gets too slow to fly: it trades some height for speed instead)
		if fast < v_fly * 1.6:
			to = minf(to, maxf((power * push * _engines - drag) / 9.8 + (fast / v_fly - 1.15) * 1.5, -0.5))
		if left + right < 1.9 or _tail < 0.5:
			to = minf(to, -0.12)
		# (close to the ground it comes down gently)
		var close := altitude < 14.0 and pilot and v.y < 0.0
		if close:
			to = maxf(to, -(0.8 + 0.34 * altitude) / maxf(fast, 6.0))
		asks = hold + clampf((to - gam) * fast * (0.34 if close else 0.2), -1.2, 1.2 if to - gam < 0.3 else maxf(1.2, minf(most - hold, 2.4))) * clampf(cos(bank) * 1.5, -1.0, 1.0)
	var nose := clampf(CARRY * minf(asks, most_g) / maxf(q * wings, 0.05), -0.16, TEARS * 0.95)
	if _loose > 0.9 and fast < v_fly * 0.72 and stalled <= 0.0 and altitude > 3.0:
		stalled = 0.6
	if stalled > 0.0:
		# the nose drops, and it falls until it's fast enough again
		stalled = maxf(0.0 if fast > v_fly * 0.95 or down else 0.05, stalled - dt)
		nose = minf(nose, 0.07)
	var auth := clampf(fast / (v_fly * 0.6), 0.12, 1.0) * lerpf(0.2, 1.0, _tail) * (1.0 if left == right else 0.35)
	if burnt:
		auth = 0.0
	var lw := b.inverse() * w
	if down:
		# rolling: the nose comes up when it's fast enough and you pull (or much too fast not to)
		var enough := speed > v_fly * 0.7 and pull > 0.08 or speed > v_fly * 1.32 and th > 0.05
		if enough and swims < 0.9:
			var tilt := asin(clampf(fwd.y, -1.0, 1.0))
			var goal := 0.17 if pull > 0.08 else 0.09
			state.apply_torque(b * Vector3(_inertia.x * clampf(9.0 * (goal - tilt) - 4.0 * lw.x, -0.5, 3.0) * auth, 0, 0))
			climb = 0.07
	if _loose > 0.0 and auth > 0.0:
		var spin: float = spec.get("roll", 1.0) * (1.0 + 0.3 * t_hand)
		var quick := 1.4 + spin * 0.25
		var stiff := clampf(sqrt(q), 1.0, 2.0)
		var lean := -1.5 * bank
		# (a steep turn is easy; over on its back only if you insist)
		_insists = _insists + dt if absf(roll) > 0.08 and bank * roll > 0.95 * absf(roll) and up.y > 0.0 else 0.0
		if absf(roll) > 0.08:
			lean = roll * spin * (0.12 if _insists > 0.0 and _insists < 0.7 and bank * signf(roll) < 1.25 and not spec.has("stunts") else 1.0)
		elif absf(turn) > 0.05:
			lean = 2.6 * (turn * float(spec["bank"]) - bank)
		lean = clampf(lean, -spin, spin) if absf(roll) > 0.08 or absf(turn) > 0.05 else clampf(lean, -spin * 0.6, spin * 0.6)
		if absf(fwd.y) > 0.96:
			lean *= 0.2
		if stalled > 0.0:
			lean = lean * 0.4 + sin(_t * 2.3) * 0.5
		if _tail < 0.5:
			nose = sin(_t * 1.9) * 0.3 - 0.1
		var bends := b.inverse() * (v.cross(acc + Vector3(0, -9.8, 0)) / maxf(fast * fast, 80.0))
		var wish := Vector3(clampf(bends.x + 5.0 * stiff * (nose - alpha), -quick, quick),
			clampf(bends.y - 2.5 * beta, -1.5, 1.5) + (1.0 - _tail) * sin(_t * 1.3) * 0.8,
			clampf(bends.z, -1.0, 1.0) - lean)
		state.apply_torque(b * (_inertia * Vector3(8.0 * stiff * (wish.x - lw.x), 6.0 * (wish.y - lw.y), 8.0 * (wish.z - lw.z))) * auth * _loose)

	# --- showing off
	_stunt_cd -= dt
	if brake and spec.has("stunts") and air_k > 0.9 and altitude > 9.0 and fast > v_fly and _stunt_cd <= 0.0 and left + right > 1.9 and _tail > 0.5:
		_begin_stunt(clampf(roll + turn, -1.0, 1.0), th)

	# --- the sea: hitting it hurts, then she sinks
	if wet and not _was_wet:
		_ditch(v)
		state.linear_velocity = v * 0.35
		state.angular_velocity = w * 0.4
	_was_wet = wet


## Too far out to sea: which way it turns round by itself (0: it's fine where it is).
func _turn_back(at: Vector3, fwd: Vector3) -> float:
	var flat := Vector3(at.x, 0, at.z)
	if flat.length() < EDGE or air_k < 0.5:
		return 0.0
	var to := -flat.normalized()
	if fwd.dot(to) > 0.8:
		return 0.0
	return -1.0 if fwd.cross(to).y > 0.0 else 1.0


# ---------------------------------------------------------------- a flying boat on the water

## The sea's surface here (the same gentle swell the boat rides).
func _wave(x: float, z: float) -> float:
	return SEA_LEVEL + 0.06 * sin(0.23 * x + 1.2 * _t) + 0.045 * sin(0.19 * z - 0.9 * _t + 1.7)


## Holds her up at the waterline her book gives, and lets her steer like a boat. How wet she is (0..1).
func _swim(state: PhysicsDirectBodyState3D, pilot: bool, st: float) -> float:
	var xf := state.transform
	if xf.origin.y > SEA_LEVEL + 1.0 or burnt:
		return 0.0
	var b := xf.basis
	var v := state.linear_velocity
	var w := state.angular_velocity
	var com := xf * center_of_mass
	var line: float = rig.notes.get("floats", 0.8)
	var wet := 0.0
	var k := mass * 9.8 / (2.0 * 0.36)
	for f: Array in [[Vector3(0, line - 0.36, hull_c.z - hull_e.z * 0.62), 1.0], [Vector3(0, line - 0.36, 1.35), 1.0], [Vector3(-5.7, line + 0.12, -0.5), 0.22], [Vector3(5.7, line + 0.12, -0.5), 0.22]]:
		var p: Vector3 = xf * (f[0] as Vector3)
		var depth := clampf(_wave(p.x, p.z) - p.y, 0.0, 1.4)
		if depth <= 0.0:
			continue
		wet += 0.5 * float(f[1])
		var pv := v + w.cross(p - com)
		var c := 2.0 * 0.45 * sqrt(k * float(f[1]) * mass * 0.5)
		state.apply_force(Vector3.UP * maxf(0.0, k * float(f[1]) * depth - c * pv.y), p - xf.origin)
	wet = clampf(wet, 0.0, 1.0)
	if wet <= 0.0:
		return 0.0
	var lv := b.inverse() * v
	# (up on the step at speed she hardly touches it)
	var back := (0.35 + 0.05 * absf(lv.z)) if absf(lv.z) > 0.3 else absf(lv.z)
	state.apply_central_force(b * Vector3(-lv.x * 1.6, 0.0, -signf(lv.z) * back) * mass * wet)
	var lw := b.inverse() * w
	state.apply_torque(b * Vector3(-lw.x * _inertia.x * 1.6, 0.0, -lw.z * _inertia.z * 1.6) * wet)
	var yaw_t := -st * clampf(0.25 + absf(speed) * 0.05, 0.25, 0.6) if pilot else 0.0
	state.apply_torque(Vector3(0, _inertia.y * 2.2 * (yaw_t - w.y), 0) * wet)
	if not pilot:
		state.apply_central_force(-Vector3(v.x, 0, v.z) * mass * 0.6 * wet)
	return wet


# ---------------------------------------------------------------- stunts

## Space in the stunt plane: a loop, or with A or D held a barrel roll.
func _begin_stunt(st: float, _th: float) -> void:
	var roll := absf(st) > 0.3
	_stunt = {"roll": roll, "t": 0.0, "for": 1.35 if roll else 3.3, "way": signf(st), "v": maxf(speed, v_cruise * 0.85),
		"from": global_basis.orthonormalized(), "contacts": crashes}
	world._event_all("sfx", ["whoosh", global_position, 2.0, 0.6, 0.0])


func _do_stunt(state: PhysicsDirectBodyState3D) -> void:
	var s := _stunt
	s["t"] = float(s["t"]) + state.step
	var k := clampf(float(s["t"]) / float(s["for"]), 0.0, 1.0)
	if k >= 1.0 or crashes > int(s["contacts"]) or _grounded > 0 or _wing[0] + _wing[1] < 1.9:
		if k >= 1.0:
			state.angular_velocity *= 0.1
		_stunt = {}
		_stunt_cd = 0.35
		return
	power = 1.0
	var from: Basis = s["from"]
	var fwd := -from.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	var level := Basis(side, Vector3.UP, -fwd)
	var rate := TAU / float(s["for"])
	var to: Basis
	var vel: Vector3
	var spin: Vector3
	if s["roll"]:
		# (ease in and out of it)
		var a := TAU * (k - sin(TAU * k) / TAU * 0.6)
		to = Basis(fwd, a * float(s["way"])) * level
		vel = fwd * float(s["v"]) + Vector3(0, 3.0 * cos(PI * k), 0)
		spin = fwd * float(s["way"]) * rate * (1.0 - 0.6 * cos(TAU * k))
	else:
		var a := TAU * k
		to = Basis(side, a) * level
		vel = -to.z * float(s["v"]) * lerpf(1.0, 0.72, (1.0 - cos(a)) * 0.5)
		spin = side * rate
	# (turned towards where it should be by now, not put there: what it hits on the way still counts)
	var now := state.transform.basis.orthonormalized().get_rotation_quaternion()
	var off := (to.get_rotation_quaternion() * now.inverse()).normalized()
	if off.w < 0.0:
		off = -off
	var ang := off.get_angle()
	state.angular_velocity = spin + (off.get_axis() * ang * 9.0 if ang > 0.002 else Vector3.ZERO)
	state.linear_velocity = state.linear_velocity.lerp(vel, 0.25)


# ---------------------------------------------------------------- what hovers

## A helicopter, a balloon, an airship.
func _hover(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var b := xf.basis
	var up := b.y
	var fwd := -b.z
	var v := state.linear_velocity
	var w := state.angular_velocity
	var pilot := driver() != 0 and not burnt
	var heli := way == "heli"
	# W and S: up and down; the stick: which way it leans, and so where it goes; A and D: round
	var rise := clampf(throttle + (1.0 if handbrake else 0.0), -1.0, 1.0) if pilot else 0.0
	var th := -lift_input if pilot else 0.0
	var aside := steer_input if pilot and heli else 0.0
	var st := yaw_input if pilot else 0.0
	if way == "ship":
		# (an airship: propellers, and a nose to point up and down)
		th = throttle if pilot else 0.0
		rise = clampf(lift_input + (1.0 if handbrake else 0.0), -1.0, 1.0) if pilot else 0.0
	elif way == "balloon":
		# (one burner, one string; the rest is up to the wind)
		rise = clampf(rise + th, -1.0, 1.0)
		th = 1.0 if altitude > 1.5 else 0.0
	if not heli and pilot:
		st = clampf(st + steer_input, -1.0, 1.0)
	var home_dir := _turn_back(xf.origin, fwd)
	if home_dir != 0.0:
		st = home_dir
		aside = 0.0
	steer = move_toward(steer, st * 0.5, dt * 2.0)
	if legs.is_empty():
		_grounded = 1 if altitude < 0.12 else 0
		_air_t = _air_t + dt if _grounded == 0 else 0.0
		air_k = move_toward(air_k, 1.0 if _air_t > 0.25 else 0.0, dt * 2.0)
	else:
		_stand(state, true, heli)
	var wet := xf.origin.y < SEA_LEVEL + 0.1
	# --- the rotor has to get going first
	power = move_toward(power, (0.72 + 0.28 * maxf(maxf(rise, absf(th)), 0.0)) if pilot and not wet else 0.0, dt * (0.42 if heli else 0.8))
	var holds := smoothstep(0.45, 0.72, power) * _engines if heli else (0.0 if burnt else 1.0)
	if heli and not pilot and air_k > 0.5:
		holds = maxf(holds, 0.55)      # (it comes down by itself, more or less)
	if wet and way != "ship":
		holds = 0.0
	if heli and _tail < 0.5 and air_k > 0.2:
		# no tail rotor: round and round it goes
		state.apply_torque(Vector3(0, _inertia.y * 2.2 * (6.5 - w.y), 0) * holds)
		rise = -0.6
	var vy := rise * float(spec["climb"] if rise > 0.0 else spec["sink"])
	if vy < 0.0 and altitude < 5.0:
		vy = maxf(vy, -1.2 - altitude * 0.6)
	if not pilot:
		vy = -1.6 if way != "ship" else 0.0
	if xf.origin.y > CEILING:
		vy = minf(vy, (CEILING - xf.origin.y) * 0.5)
	if _grounded > 0 and vy <= 0.0:
		holds *= 0.4                    # it stands
	var ay := clampf(2.2 * (vy - v.y), -7.0, 7.0)
	state.apply_central_force(Vector3.UP * mass * (9.8 + ay) * holds)
	var hf := Vector3(fwd.x, 0, fwd.z)
	if hf.length() < 0.05:
		return
	hf = hf.normalized()
	var side := hf.cross(Vector3.UP)
	var top: float = spec["v"][0]
	var want := th * (top if th > 0.0 else float(spec["v"][1]))
	if way == "balloon":
		want = clampf(0.6 + altitude * 0.055, 0.0, top) if air_k > 0.5 else 0.0
	var ahead := v.dot(hf)
	var push: float = spec["push"]
	var a := clampf((want - ahead) * (0.9 if heli else 0.5), -push, push) * air_k * holds
	state.apply_central_force(hf * a * mass)
	# (leaning over: sideways when it's slow, round the corner when it isn't)
	var going := clampf(absf(ahead) / 16.0, 0.0, 1.0)
	var slip := v.dot(side) - aside * top * 0.42 * (1.0 - going)
	state.apply_central_force(-side * clampf(slip, -7.0, 7.0) * mass * (1.6 if heli else 0.6) * air_k * holds)
	if _grounded > 0 and legs.is_empty():
		state.apply_central_force(-Vector3(v.x, 0, v.z) * mass * 3.0)
	# --- which way up
	var lw := b.inverse() * w
	var pitch_now := asin(clampf(fwd.y, -1.0, 1.0))
	var bank_now := -asin(clampf(b.x.y, -1.0, 1.0))
	if up.y < 0.0:
		bank_now = signf(bank_now) * PI - bank_now
	var bank: float = spec["bank"]
	var pitch_t := -clampf(a / 9.8 * 0.9 + 0.16 * ahead / top, -bank, bank) if heli else (0.12 * v.y / 4.0 if way == "ship" else 0.0)
	var bank_t := st * bank * clampf(absf(ahead) / 14.0, 0.12, 1.0) + aside * bank * lerpf(0.75, 1.0, going)
	bank_t = clampf(bank_t, -bank * 1.25, bank * 1.25)
	var hold := maxf(holds, 0.3) if heli else 1.0
	if _grounded > 1 and heli:
		hold *= 0.15
	var yaw_t := -(st * lerpf(1.0, 0.62, clampf(absf(ahead) / top, 0.0, 1.0)) + aside * going * 0.6 * (1.0 if ahead > -1.0 else -1.0)) * float(spec["turn"])
	if _grounded > 0 and heli:
		yaw_t *= smoothstep(0.6, 0.8, power) * 0.6
	var lt := b.inverse() * Vector3(0, yaw_t, 0)
	state.apply_torque(b * Vector3(_inertia.x * (7.0 * (pitch_t - pitch_now) - 5.0 * (lw.x - lt.x)), 0.0, _inertia.z * (-7.0 * (bank_t - bank_now) - 5.0 * (lw.z - lt.z))) * hold)
	if heli and _tail < 0.5:
		return
	state.apply_torque(Vector3(0, _inertia.y * (4.0 if heli else 1.4) * (yaw_t - w.y), 0) * hold)


# ---------------------------------------------------------------- every frame

func _do_physics_process(delta: float) -> void:
	super(delta)
	if not is_host:
		_t += delta
	else:
		stick = Vector3(clampf(steer_input + yaw_input * 0.7, -1.0, 1.0), lift_input, yaw_input) if driver() != 0 else Vector3.ZERO
	var vy := linear_velocity.y if is_host else seen_velocity.y
	sinks = lerpf(sinks, -vy, minf(1.0, delta * 6.0))
	# how high (every few frames, on every peer): above the ground, or the sea
	_alt_tick += 1
	if _alt_tick % 4 == 0 and is_inside_tree():
		var aq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position - Vector3(0, 500.0, 0), 1)
		aq.exclude = _ray_exclude
		var ah := get_world_3d().direct_space_state.intersect_ray(aq)
		over_sea = ah.is_empty() or float(ah["position"].y) < SEA_LEVEL
		var ground_y := SEA_LEVEL if ah.is_empty() else maxf(float(ah["position"].y), SEA_LEVEL)
		altitude = maxf(0.0, global_position.y - ground_y + (float(rig.notes.get("floats", 0.0)) if over_sea and floats else 0.0))


var _sway := Vector3.ZERO
var stick := Vector3.ZERO   # what the pilot's doing (every peer knows): leaning, pulling, the rudder
var sinks := 0.0            # m/s: how fast it's going down
var wheels_up := false
var _seen_yaw := 0.0

func _animate(delta: float) -> void:
	if model == null or burnt:
		_sound_engine(delta, false)
		return
	var there := driver() != 0
	var flying := altitude > 1.5 or air_k > 0.5
	var want := 0.0
	if there:
		want = (0.42 + 0.58 * clampf(maxf(power, absf(speed) / v_cruise * 0.8), 0.0, 1.0)) if way != "heli" else maxf(0.5, power)
	elif flying:
		want = 0.6
	rig.run(delta, want * (1.0 if _engines > 0.0 else 0.4), 0.3 if way == "heli" else 0.5)
	# (what the pilot's doing shows on the tail; everybody else knows how it leans)
	var yaw_now := atan2(global_basis.z.x, global_basis.z.z)
	var turning := clampf(wrapf(yaw_now - _seen_yaw, -PI, PI) / maxf(delta, 0.001) * -1.4, -1.0, 1.0)
	_seen_yaw = yaw_now
	_sway = _sway.lerp(Vector3(stick.x, stick.y, stick.z) if there else Vector3.ZERO, 1.0 - exp(-delta * 7.0))
	rig.steer(_sway.x, _sway.y, clampf(_sway.z + turning * 0.3, -1.0, 1.0), flaps)
	# the wheels come out by themselves when it's slow and low
	if flying and altitude > 14.0 and (altitude > 90.0 or absf(speed) > v_fly * 1.5 or sinks < -1.0):
		wheels_up = true
	elif not flying or (altitude < 75.0 and absf(speed) < v_fly * 1.42 and sinks > 0.3) or altitude < 9.0:
		wheels_up = false
	rig.fold(delta, wheels_up or (floats and over_sea and altitude < 7.0))
	_roll += speed * delta if altitude < 3.0 else speed * delta * 0.4
	var press: Array = []
	for i in legs.size():
		press.append(clampf(float(_comp[i]) - 0.15, -0.15, 0.08) if is_host else 0.0)
	rig.roll(_roll, steer if altitude < 3.0 else 0.0, press)
	if way == "balloon":
		var hot := clampf(throttle - stick.y, 0.0, 1.0) if there else 0.0
		if there and hot < 0.1 and flying and fposmod(_t, 5.0) < 0.9:
			hot = 0.7
		var lv := global_basis.inverse() * (linear_velocity if is_host else seen_velocity)
		rig.burn(delta, hot, Vector2(sin(_t * 0.7) * 0.012, cos(_t * 0.53) * 0.012 - clampf(lv.z, -6.0, 6.0) * 0.004))
		_roar(hot)
	model.lights(there and throttle < 0.0, false, 0, there or flying)
	_puff_smoke(trick or not _stunt.is_empty())
	_blow(delta, flying)
	_sound_engine(delta, there or flying)


var _roll := 0.0

## A stunt pilot's smoke.
func _puff_smoke(on: bool) -> void:
	if not spec.has("stunts"):
		return
	if is_host:
		trick = not _stunt.is_empty()
	if on and _smoke == null:
		_smoke = world.boom.trail(self, Vector3(0, hull_c.y - 0.4, hull_c.z + 1.0))
	if _smoke != null:
		_smoke.emitting = on


## A helicopter low over the ground blows the dust about (over the sea: the water).
func _blow(_delta: float, _flying: bool) -> void:
	if way != "heli":
		return
	var k := smoothstep(0.55, 0.9, rig.rev) * (1.0 - smoothstep(2.0, 13.0, altitude))
	if k > 0.05 and _wash == null:
		_wash = world.boom.wash(self)
	if _wash == null:
		return
	_wash.emitting = k > 0.05
	_wash.amount_ratio = clampf(k, 0.05, 1.0)
	_wash.global_transform = Transform3D(Basis(), Vector3(global_position.x, global_position.y - altitude + 0.25, global_position.z))


var _gas: AudioStreamPlayer3D

## The burner's roar.
func _roar(k: float) -> void:
	if _gas == null:
		if k < 0.05 or world.sfx == null:
			return
		_gas = AudioStreamPlayer3D.new()
		_gas.stream = world.sfx.stream("burner")
		_gas.unit_size = 12.0
		_gas.max_distance = 260.0
		_gas.position = Vector3(0, 2.4, 0)
		add_child(_gas)
	if k > 0.05 and not _gas.playing:
		_gas.play()
	_gas.volume_db = linear_to_db(clampf(k, 0.001, 1.0)) + 2.0
	if k <= 0.05 and _gas.playing:
		_gas.stop()


func engine_rpm(delta: float) -> float:
	var s: Array = ENGINE_RPM.get(engine_kind, ENGINE_RPM["plane"])
	var k := clampf((rig.rev - 0.42) / 0.58, 0.0, 1.0) if way != "heli" else clampf(rig.rev, 0.0, 1.0)
	_rpm = lerpf(_rpm, lerpf(float(s[0]), float(s[1]), k), minf(1.0, delta * float(s[2])))
	return _rpm * float(spec.get("pitch", 1.0))


## Trees, lamp posts and fences in the way: what's in front of the body, and, higher up, of the wings.
func _smash_sweep() -> void:
	if world == null or not is_host:
		return
	var v := linear_velocity
	_bashed = maxf(0.0, _bashed - get_physics_process_delta_time() * 8.0)
	if v.length() < 1.5:
		return
	if altitude < 14.0 or global_position.y < 14.0:
		super()
		return
	# (what stands on the roofs)
	var lost := Smash.sweep(world, global_transform, sweep_lo, sweep_hi, v, mass)
	if lost > 0.0:
		linear_velocity -= v.normalized() * lost
		_prev_vel = linear_velocity
	if world.shells != null:
		v = linear_velocity
		var slow: Vector3 = world.shells.plough(self, hull_c - hull_e, hull_c + hull_e, get_physics_process_delta_time())
		if slow != Vector3.ZERO:
			linear_velocity -= slow
			_prev_vel = linear_velocity
			_through(v, slow.length())


var _bashed := 0.0        # what the walls it's just gone through have cost it (m/s)
var _doomed := false      # it's gone into a house, and it'll go up any moment

## Host: it's gone through a wall or a roof, which cost it `slow` m/s. The body may well fit through the hole; the wings
## don't. That's a crash, whatever's left of the speed: it goes up inside.
func _through(v: Vector3, slow: float) -> void:
	_bashed += slow
	var f := v.normalized()
	if not burnt and not _doomed and way != "balloon" and _bashed + v.length() * 0.35 > 8.0 + 5.0 * tough:
		var at := global_transform * hull_point(global_basis.inverse() * f)
		if smash_up(_bashed + v.length() * 0.35, -f * (_bashed + 1.0), at, true):
			_doomed = true
			linear_velocity *= 0.72
			_prev_vel = linear_velocity
			_bashed = 0.0
			_ploughed = 0.0
			return
	super(v, slow)


# ---------------------------------------------------------------- crashing

## Host: down it came, on its wheels, at `v` m/s. (A bit much and it's a thump; more, and the wheels stay behind.)
func _touched(v: float) -> void:
	if burnt or world == null:
		return
	world._event_all("sfx", ["thud", global_position, 4.0, 0.6, clampf(v * 0.05, 0.2, 0.7)])
	if v > 6.4 + tough * 1.4:
		crashes += 1
		_damage_shown = crashes
		world._truck_dent(v, Vector3.UP * v, global_transform * Vector3(0, 0.3, center_of_mass.z), self, 0.0, 0.1)
		world.dispatch("hard_landing", 12.0)
	else:
		world.dispatch("hard_landing", 45.0)


## Host: it hit something hard, which changed its speed by `dv` at once. A bump is a dent; much more than that and
## the wings come off and it burns; more still and there it goes (`inside` of what it flew into: a moment later).
## (False: just a dent, like anybody's.)
func smash_up(dv: float, dvec: Vector3, at: Vector3, inside := false) -> bool:
	if burnt or way == "balloon":
		return false
	var limit := 8.0 + 5.0 * tough
	var inv := global_transform.affine_inverse()
	var p: Vector3 = inv * at if at != Vector3.INF else hull_c
	if absf(p.x) > hull_e.x + 1.2 and way != "heli":
		# (only the wing hit something: that's enough for a wing)
		if dv > limit * 0.35:
			world._truck_dent(dv + limit, dvec, at, self, 0.0, 0.3)
			crashes += 1
			return true
		return false
	if dv < limit:
		return false
	world.stats["crashes"] += 1
	world._event_all("sfx", ["crash", global_position, 9.0, 0.55, 1.0])
	world._truck_dent(dv, dvec, at, self, 0.0, 0.62)
	var key := "v%d" % world.vehicles.find(self)
	if dv > limit * 1.4 and not inside:
		world.boom.set_off(key, global_transform * hull_c, world.boom.size_of(self))
	else:
		# whatever sticks out goes with the jolt
		var side := 1.0 if p.x > 0.0 else -1.0
		for s: float in [side, -side]:
			if way != "heli" and (s == side or dv > limit * 1.15):
				world._truck_dent(dv + limit * 0.6, dvec, global_transform * Vector3(s * (hull_e.x + 2.2), hull_c.y, center_of_mass.z), self, 0.0, 0.2)
		world.boom.light(key, 3, randf_range(1.5, 4.0) if not inside or dv < limit * 1.4 else randf_range(0.25, 0.5))
	world.dispatch("plane_down", 6.0, true)
	return true


## Host: into the sea with something that doesn't swim (or too hard with something that does), going `v`.
func _ditch(v: Vector3) -> void:
	var hard := absf(v.y) * 1.35 + maxf(0.0, v.length() - v_fly * 1.15) * 0.55
	world.on_splash.call_deferred(global_position, clampf(hard * 0.3, 1.5, 4.0))
	if hard > 11.0 + 5.0 * tough:
		_drowned.call_deferred(hard, v)


func _drowned(hard: float, v: Vector3) -> void:
	if not burnt:
		smash_up(hard * 1.2, -v.normalized() * hard, global_transform * (hull_c + Vector3(0, -hull_e.y, -hull_e.z)))


# ---------------------------------------------------------------- broken

## A knock lands on whatever of it is nearest: a wing tip is a long way from the body.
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
	return clampf((dents - 0.5) * 0.4, 0.0, 0.35)


## A knock (every peer, from the same seed): panels, wings, propellers and glass are the model's
## business; what that does to the flying is ours.
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int, _wide := 0.0) -> void:
	if model == null:
		return
	var parent := get_parent()
	var at := global_transform * p
	var vel := linear_velocity if is_host else seen_velocity
	var did: Dictionary = model.knock(self, p, push * 1.5, dv, seed, vel)
	_bind()
	if push.normalized().y > 0.7 and dv > 5.0:
		# down too hard: the wheels go their own way
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		for e in rig.notes.get("wheels", []):
			var out := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(-0.6, 0.6)) * 3.0
			if String(e[0]) != "" and rig.has(e[0]) and model.pieces and rng.randf() < clampf((dv - 4.0) * 0.16, 0.2, 0.95):
				model.shed(e[0], self, vel * 0.9 + out)
				(did["gone"] as Array).append(e[0])
	dents += push.length()
	_count()
	if (did["dark"] as Array).has(true) or dv > 9.0:
		_lights_out = [true, _lights_out[1]] if p.x < 0.0 else [_lights_out[0], true]
		_apply_lights()
	Fx.dust(parent, at - Vector3(0, 0.2, 0), 0.8 + dv * 0.1)
	Fx.shards(parent, at, [Color("#E9E7E0"), Color("#C9CED6"), Color("#2A2D33")], 6 + mini(int(dv), 14), 0.07, 4.0)
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		if int(did["glass"]) >= 2:
			sfx.play_at("shatter", global_position + Vector3(0, hull_c.y, 0), 0.0, randf_range(0.95, 1.15))
		for g: String in did["gone"]:
			sfx.play_at("crash" if g.begins_with("Wing") or g.begins_with("Fin") or g.begins_with("Boom") else "clang", at, 3.0, randf_range(0.6, 0.85))
	_knock_out(model.panes, seed)


## What's come off isn't in the way any more.
func _slim() -> void:
	if _whole_hulls.is_empty():
		_whole_hulls = hulls.duplicate()
	var most := hull_e.x + 0.15
	var back := hull_c.z + hull_e.z * 0.55
	var off := {}
	for sd: String in ["L", "R"]:
		off["wing" + sd] = way != "heli" and model.book.index.has("Wing" + sd) and not rig.has("Wing" + sd)
		off["tail" + sd] = model.book.index.has("Tail" + sd) and not rig.has("Tail" + sd)
	for i in _whole_hulls.size():
		var box: AABB = _whole_hulls[i]
		var x0 := box.position.x
		var x1 := box.end.x
		var what := "wing" if box.get_center().z < back else "tail"
		if x0 < -most and off[what + "L"]:
			x0 = minf(-most, x1)
		if x1 > most and off[what + "R"]:
			x1 = maxf(most, x0)
		if box.size.x < 0.4 and absf(box.get_center().x) < 0.3 and what == "tail" and model.book.index.has("Fin") and not rig.has("Fin"):
			x1 = x0
		hulls[i] = AABB(Vector3(x0, box.position.y, box.position.z), Vector3(maxf(x1 - x0, 0.0), box.size.y, box.size.z))
		for list: Array in _boxes:
			var cs := list[i] as CollisionShape3D
			if cs == null:
				continue
			var gone := x1 - x0 < 0.05
			if cs.disabled != gone:
				cs.set_deferred("disabled", gone)
			if not gone and absf((cs.shape as BoxShape3D).size.x - (x1 - x0)) > 0.01:
				var sh := BoxShape3D.new()
				sh.size = (hulls[i] as AABB).size
				cs.shape = sh
				cs.position = (hulls[i] as AABB).get_center()


## What it still has to fly with.
func _count() -> void:
	_slim()
	if not model.pieces:
		return
	var feet: Array = rig.notes.get("wheels", [])
	for i in legs.size():
		legs[i][5] = String(feet[i][0]) != "" and not rig.has(feet[i][0])
	_wing = [1.0 if rig.has("WingL") else 0.0, 1.0 if rig.has("WingR") else 0.0]
	if way == "heli":
		_wing = [1.0, 1.0]
		_engines = 1.0 if rig.has("Rotor") else 0.0
		_tail = 1.0 if rig.has("TailRotor") and rig.has("Boom") else 0.0
		return
	var n: Dictionary = rig.notes
	var all := 0
	var left := 0
	for e in n.get("props", []):
		all += 1
		if rig.has(e[0]):
			left += 1
	_engines = float(left) / all if all > 0 else 1.0
	var bits := 0
	var there := 0
	for t in ["TailL", "TailR", "Fin", "FinL", "FinR"]:
		if model.book.index.has(t):
			bits += 1
			there += 1 if rig.has(t) else 0
	_tail = float(there) / bits if bits > 0 else 1.0


## It blew up.
func burn_out(late := false, seed := 0) -> void:
	burnt = true
	limp = 1.0
	hurt = 0.0
	throttle = 0.0
	steer_input = 0.0
	lift_input = 0.0
	yaw_input = 0.0
	stalled = 0.0
	_stunt = {}
	model.burn_out(self, late, seed)
	_bind()
	_count()
	_lights_out = [true, true]
	_apply_lights()
	if _smoke != null:
		_smoke.emitting = false
	if _wash != null:
		_wash.emitting = false
	if _gas != null:
		_gas.stop()


func mend() -> void:
	remove_child(model)
	model.queue_free()
	for ch in get_children():
		if String(ch.name).begins_with("Blur") or String(ch.name).begins_with("Flame"):
			ch.queue_free()
	burnt = false
	_doomed = false
	_bashed = 0.0
	dents = 0.0
	hurt = 0.0
	limp = 0.0
	power = 0.0
	lever = 0.0
	climb = 0.0
	stalled = 0.0
	flaps = 0.0
	_steaming = 0
	_stunt = {}
	for l in legs:
		l[5] = false
	_wing = [1.0, 1.0]
	_tail = 1.0
	_engines = 1.0
	_damage_shown = crashes
	_lights_out = [false, false]
	model = Planes.proxy(plane_kind, paint, true)
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(model)
	model.set_range(4000.0)
	rig = Rig.new(model)
	_bind()
	_slim()
	_apply_lights()


func _show_damage(_level: int) -> void:
	pass


# ---------------------------------------------------------------- network, HUD

## (clients need this for the HUD too)
func snapshot() -> Array:
	var s := super()
	s.append(air_k)
	s.append(power)
	s.append(trick)
	s.append(stick)
	s.append(Vector3(lever, flaps, stalled))
	return s


func apply_snapshot(s: Array) -> void:
	super(s)
	if s.size() > 9:
		air_k = s[8]
		power = s[9]
	if s.size() > 12:
		trick = s[10]
		stick = s[11]
		lever = s[12].x
		flaps = s[12].y
		stalled = s[12].z


func hud_info() -> Dictionary:
	var kts := absf(speed) * 1.944
	var flying := altitude > 1.5 or air_k > 0.5
	var keys: Array
	var alt := "ALT %d ft" % int(altitude * 3.28)
	var b := Art.shown(self).basis
	var dials := {"pitch": asin(clampf(-b.z.y, -1.0, 1.0)), "bank": -asin(clampf(b.x.y, -1.0, 1.0)) if b.y.y > 0.0 else PI + asin(clampf(b.x.y, -1.0, 1.0)),
		"power": power, "lever": lever if way == "wing" or way == "sea" else absf(power), "up": -sinks, "folds": rig.notes.has("folds"), "wheels": rig.gear < 0.5,
		"flying": flying, "winged": way == "wing" or way == "sea"}
	match way:
		"heli":
			keys = [["W/S", "up / down"], ["↑/↓", "forward / back"], ["←/→", "lean"], ["A/D", "turn"], ["E", "get out"]]
			return {"enter": "fly", "keys": keys, "horn": "", "value": kts, "unit": "knots", "max": 90.0, "flight": dials,
				"danger": flying and (global_basis.y.y < 0.75 or _tail < 0.5 or _engines < 0.5), "extra": alt + ("   MAYDAY!" if _tail < 0.5 or _engines < 0.5 else "")}
		"ship":
			keys = [["W/S", "ahead / back"], ["↑", "nose down"], ["↓", "nose up"], ["A/D", "turn"], ["E", "get out"]]
			return {"enter": "fly", "keys": keys, "horn": "", "value": kts, "unit": "knots", "max": 50.0, "flight": dials, "danger": false, "extra": alt}
		"balloon":
			keys = [["W", "burner"], ["S", "let some out"], ["A/D", "find another wind"], ["E", "get out"]]
			return {"enter": "climb in", "keys": keys, "horn": "", "value": kts, "unit": "knots", "max": 20.0, "danger": false, "extra": alt}
	keys = [["W/S", "faster / slower"], ["↑", "nose down"], ["↓", "nose up"], ["←/→", "roll"], ["A/D", "turn"]] if flying \
		else [["W", "power"], ["S", "brake"], ["A/D", "steer"], ["↓", "take off"], ["E", "get out"]]
	if flying:
		keys.append(["SPACE", "loop (with A/D: roll)"] if spec.has("stunts") else ["SPACE", "air brake"])
	var hurt_bad: bool = _wing[0] + _wing[1] < 1.9 or _tail < 0.5
	var says := alt
	if hurt_bad:
		says += "   MAYDAY!"
	elif stalled > 0.0 and flying:
		says = "STALL! nose down  ↑"
	elif flying and absf(speed) < v_fly * 0.86 and altitude > 4.0 and _stunt.is_empty():
		says = "TOO SLOW!  W"
	elif not flying and speed > v_fly * 0.88 and power > 0.5:
		says = "PULL UP!  ↓"
	return {"enter": "fly", "keys": keys, "horn": "", "value": kts, "unit": "knots", "max": maxf(110.0, v_cruise * 2.7), "flight": dials,
		"danger": hurt_bad or (flying and stalled > 0.0) or (flying and altitude < 60.0 and sinks > 9.0), "extra": says}


## Where it would come down, going on like this: [where, is that a good place] ([]: nowhere in sight). Every peer.
var _spot_at := Vector3.INF
var _spot_t := 0
var _spot_ok := false

func landing_spot() -> Array:
	if way != "wing" or altitude < 1.5 or altitude > 160.0 or sinks < 0.6:
		_spot_at = Vector3.INF
		return []
	var now := Engine.get_physics_frames()
	if now >= _spot_t:
		_spot_t = now + 5
		var v := linear_velocity if is_host else seen_velocity
		var from := global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + v.normalized() * minf(v.length() * 30.0, 1500.0), 1)
		q.exclude = _ray_exclude
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or float(hit["position"].y) < SEA_LEVEL + 0.05 or (hit["normal"] as Vector3).y < 0.9:
			var t := (from.y - SEA_LEVEL) / maxf(-v.y, 0.1)
			_spot_ok = false
			_spot_at = hit["position"] if not hit.is_empty() else from + v * t
		else:
			_spot_at = hit["position"]
			_spot_ok = true
	return [_spot_at, _spot_ok] if _spot_at != Vector3.INF else []
