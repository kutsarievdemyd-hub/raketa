## A forklift somebody drives (CHUCK). It steers with its back wheels, so its tail swings out and it turns
## nearly on the spot. The left button raises the forks, the right one lowers them. Whatever stands over
## them goes up with them (a crate, a piano, somebody's car), rides along, and stays where it's put down.
## The host works it out; everybody else is told how high the forks are.
## The model: tools/make_machines.py.
extends "res://scripts/machine.gd"

const FLAT_OUT := 6.4                  # m/s
const BACKWARDS := 5.0
const LOCK := 1.2                      # rad: how far the back wheels turn
const TURNING := 1.9                   # rad/s, at most
const SIDEWAYS := 5.5                  # m/s²: faster round a corner and it'd be on its side
const HIGHEST := 2.9                   # m
const RISING := 0.95                   # m/s
const SINKING := 1.25
const LEANS := 0.075                   # rad: how far back the mast leans with the forks off the ground
const STRONG := 2400.0                 # kg

var rises := false                     # host: the driver's left button
var sinks := false                     # ...and the right one
var lift := 0.0                        # how high the forks are
var lean := 0.0                        # how far back the mast leans
var loads: Array = []                  # host: {a thing on the forks: "body", where on them: "at", how far off them it was: "gap", still to settle: "off", last wanted: "was"}

var forks_at := 0.055                  # how high they are when they're down
var reach := Vector2(1.13, 2.20)       # from where to where, in front of its middle
var axle := 0.55                       # how far in front its front wheels are (it turns round a point between them)
var base := 1.27                       # from the front wheels to the back ones
var _pivot := Vector3.ZERO             # what the mast leans about

var _v_lift := 0.0
var _go := 0.0
var _was := Vector2.ZERO               # the forks a step ago: how high, how far they lean
var _net := Vector2.INF
var _fork_was := Transform3D.IDENTITY
var _fork_moved := Transform3D.IDENTITY
var _under := {}                       # what the forks are under, or could be: nothing they push about
var _rest_b: AnimatableBody3D          # what's behind the forks
var _forks_b: AnimatableBody3D
var _rear_spin := 0.0


func _build() -> void:
	super()
	var n: Dictionary = model.book.notes
	var own: Dictionary = n["lift"]
	_pivot = Vector3(0, own["pivot"][1], -float(own["pivot"][0]))
	forks_at = own["forks"]
	reach = Vector2(own["reach"][0], own["reach"][1])
	axle = -float(n["front"])
	base = float(n["rear"]) - float(n["front"])
	# (as heavy behind as what it's meant to lift in front)
	center_of_mass = Vector3(0, 0.42, 0.28)
	angular_damp = 1.2
	_stiff()
	top_speed = FLAT_OUT
	c_reverse = BACKWARDS
	gear_top = [2.2, 4.4, 99.0]
	horn_sound = "honk"
	horn_pitch = 1.45
	chase_cam = true
	chase_back = 5.6
	smashes = true
	skid_spots = [Vector3(-0.5, 0, -axle), Vector3(0.5, 0, -axle)]
	for h in _headlights:
		if h is Node3D:
			h.position = Vector3(signf(h.position.x) * 0.40, 2.045, -0.56)
	_rest_b = _limb("Carriage")
	Art.shape_box(_rest_b, Vector3(0, 0.66, -reach.x + 0.035), Vector3(1.04, 1.1, 0.08))
	_forks_b = _limb("Forks")
	Art.shape_box(_forks_b, Vector3(0, forks_at - 0.02, -(reach.x + reach.y) * 0.5), Vector3(0.76, 0.045, reach.y - reach.x - 0.03))
	_make_tool(Vector3(0.80, 0.34, reach.y - reach.x), 3200.0)


func _shapes_on(body: Node) -> void:
	Cars._slab(body, Crash.plan(car_kind), 0.12, 1.06)
	# the cage, the mast
	Art.shape_box(body, Vector3(0, 1.6, 0.12), Vector3(0.98, 1.08, 1.16))
	Art.shape_box(body, Vector3(0, 1.07, -0.98), Vector3(0.84, 2.0, 0.18))


func setup(w: Node, host: bool) -> void:
	super(w, host)
	name = "Lifter"


func levers(_at: Vector3, _up: Vector3, keys: int) -> void:
	rises = keys & 1 != 0
	sinks = keys & 2 != 0


func place(p: Vector3, yaw: float) -> void:
	for e in loads.duplicate():
		_drop(e)
	super(p, yaw)
	_mid_was = Vector3.INF
	_fork_was = Transform3D.IDENTITY
	if is_inside_tree():
		_put_limbs(true)


## The forks' own frame: the machine's, leaning with the mast and as high up as they are.
func forks(h := INF, a := INF) -> Transform3D:
	var tilt := Basis(Vector3.RIGHT, lean if a == INF else a)
	return global_transform * Transform3D(tilt, _pivot - tilt * _pivot) * Transform3D(Basis(), Vector3(0, lift if h == INF else h, 0))


func _mid_of(f: Transform3D) -> Transform3D:
	return f * Transform3D(Basis(), Vector3(0, forks_at + 0.28, -(reach.x + reach.y) * 0.5))


func _do_physics_process(delta: float) -> void:
	frame_delta = _own_moved
	super(delta)
	_own_moved = frame_delta
	if world == null or not is_inside_tree():
		return
	if loads.is_empty() and _dozing():
		return
	_was = Vector2(lift, lean)
	if is_host:
		_work(delta)
	elif _net != Vector2.INF:
		lift = lerpf(lift, _net.x, 0.35)
		lean = lerpf(lean, _net.y, 0.35)
		_v_lift = (lift - _was.x) / maxf(delta, 0.001)
		if Engine.get_physics_frames() % 3 == 0:
			_look_under()
		if _v_lift > 0.05:
			_pick_up()
		_carry(delta)
	var f := forks()
	_fork_moved = f * _fork_was.affine_inverse() if _fork_was != Transform3D.IDENTITY else Transform3D.IDENTITY
	_fork_was = f
	var mid := _mid_of(f).origin
	tool_vel = (mid - _mid_was) / delta if _mid_was != Vector3.INF else Vector3.ZERO
	if tool_vel.length() > 30.0:
		tool_vel = Vector3.ZERO
	_mid_was = mid
	_put_limbs()
	effort = lerpf(effort, clampf(absf(lift - _was.x) / maxf(delta, 0.001) / RISING, 0.0, 1.0) * (0.75 if has_hold else 0.5), 0.2)
	if tool_vel.length() > 2.5:
		_among_people(mid, tool_vel)


func _put_limbs(at_once := false) -> void:
	var f := forks()
	for b in [_rest_b, _forks_b]:
		if at_once:
			Art.put_down(b, f)
		else:
			(b as Node3D).global_transform = f


## Can it still lift? (The whole lot can be knocked off its front.)
func _fit_for_work() -> bool:
	return not burnt and not (model.pieces and model.bit("Carriage") == null)


## Host: one step of it.
func _work(dt: float) -> void:
	_clang = maxf(0.0, _clang - dt)
	var want := 0.0
	if not _fit_for_work() or not is_upright():
		want = -0.5
	elif driver() != 0:
		want = (RISING if rises else 0.0) - (SINKING if sinks else 0.0)
		if want > 0.0 and has_hold:
			want *= 0.8
	_v_lift = move_toward(_v_lift, want, dt * 5.0)
	var h0 := lift
	lift = clampf(lift + _v_lift * dt, 0.0, HIGHEST)
	if lift == 0.0 and _v_lift < 0.0 or lift == HIGHEST and _v_lift > 0.0:
		if lift == HIGHEST and h0 < HIGHEST:
			world._event_all("sfx", ["clink", _mid_of(forks()).origin, -6.0, 0.6, 0.0])
		_v_lift = 0.0
	lean = move_toward(lean, LEANS * clampf(lift / 0.5, 0.0, 1.0), dt * 0.25)
	var at := _mid_of(forks())
	var vel := (at.origin - _mid_was) / dt if _mid_was != Vector3.INF else Vector3.ZERO
	if vel.length() > 1.5 and vel.length() < 30.0:
		_breaks(at, vel, dt)
	var n := _stopped_by(at, vel)
	if n != Vector3.ZERO:
		# something that doesn't give way: up or down, or the whole of it
		if n.y * _v_lift < -0.05:
			lift = h0
			_v_lift = 0.0
		var f := Vector3(n.x, 0, n.z)
		if f.length() > 0.3:
			f = f.normalized()
			var into := linear_velocity.dot(-f)
			if into > 0.0:
				if into > 2.0 and _clang <= 0.0:
					_clang = 0.5
					world._event_all("sfx", ["clang", at.origin, -3.0, 0.95, 0.3])
					world._event_all("spark", [at.origin - n * 0.5, n])
				linear_velocity += f * into
				_prev_vel = linear_velocity
				_go = 0.0
	if Engine.get_physics_frames() % 3 == 0:
		_look_under()
	if _v_lift > 0.05 and _fit_for_work():
		_pick_up()
	_carry(dt)


# ---------------------------------------------------------------- what's on them

## How far down something goes, seen from the forks (their own frame).
static func lowest(f: Transform3D, b: Node3D, box: AABB) -> float:
	var to := f.affine_inverse() * b.global_transform
	var y := INF
	for i in 8:
		y = minf(y, (to * box.get_endpoint(i)).y)
	return y


## The forks slide in under what stands about as high as they are. What's higher up or further down
## than that they run into.
func _look_under() -> void:
	var f := forks()
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 0.8, reach.y - reach.x + 0.9)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = f * Transform3D(Basis(), Vector3(0, forks_at + 0.2, -(reach.x + reach.y) * 0.5 - 0.35))
	q.collision_mask = 1 | 2 | 16
	q.exclude = _ray_exclude
	var now := {}
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var b := hit["collider"] as RigidBody3D
		if b == null or b == self:
			continue
		if absf(lowest(f, b, extent(b)) - forks_at) < 0.26 or _holds(b):
			now[b.get_instance_id()] = b
			if not _under.has(b.get_instance_id()):
				b.add_collision_exception_with(_forks_b)
	for id in _under:
		var b = _under[id]
		if not now.has(id) and is_instance_valid(b) and not _holds(b):
			(b as PhysicsBody3D).remove_collision_exception_with(_forks_b)
	for e in loads:
		if is_instance_valid(e["body"]):
			now[(e["body"] as Object).get_instance_id()] = e["body"]
	_under = now


## Going up: whatever has its middle over the forks comes along.
func _pick_up() -> void:
	var f := forks()
	var inv := f.affine_inverse()
	var weighs := 0.0
	for e in loads:
		weighs += (e["body"] as RigidBody3D).mass if is_instance_valid(e["body"]) else 0.0
	for id in _under:
		var b = _under[id]
		if not is_instance_valid(b) or _holds(b) or not _pickable(b, STRONG):
			continue
		var box := extent(b)
		var c := inv * ((b as Node3D).global_transform * box.get_center())
		if absf(c.x) > 0.8 or c.z > -reach.x + 0.15 or c.z < -reach.y - 0.55:
			continue
		var gap := lowest(f, b, box) - forks_at
		if gap > 0.04:
			continue       # (not there yet)
		if weighs + float(b.mass) > STRONG:
			continue
		weighs += b.mass
		loads.append({"body": b, "at": inv * (b as Node3D).global_transform, "gap": gap - 0.006, "off": gap - 0.006, "was": Transform3D.IDENTITY})
		_take_on(b)
		if is_host:
			world._event_all("sfx", ["clink", f * Vector3(0, forks_at, -reach.x - 0.5), -7.0, 0.75, 0.0])
	if is_host:
		has_hold = not loads.is_empty()


func _carry(dt: float) -> void:
	if is_host:
		has_hold = not loads.is_empty()
	if loads.is_empty():
		return
	var f := forks()
	var down := lift <= 0.012 and _v_lift <= 0.0
	for e in loads.duplicate():
		var b = e["body"]
		if not is_instance_valid(b) or not b.is_inside_tree() or b.freeze or _taken(b):
			_forget(b)
			continue
		# (it settles on them, rather than jumping up)
		e["off"] = move_toward(float(e["off"]), 0.0, dt * 0.35)
		var at: Transform3D = f * ((e["at"] as Transform3D).translated(Vector3(0, float(e["off"]) - float(e["gap"]), 0)))
		var was: Transform3D = e["was"] if (e["was"] as Transform3D) != Transform3D.IDENTITY else at
		e["was"] = at
		if down or _v_lift < -0.05 and (b as Node3D).global_position.y - at.origin.y > 0.05 or not is_upright() or not _bring(b, at, was, dt):
			# it stands on something again (or it's stuck fast)
			_drop(e)


## (never by what's in the entry: two of those can be alike)
func _forget(b) -> void:
	for i in range(loads.size() - 1, -1, -1):
		if is_same(loads[i]["body"], b):
			loads.remove_at(i)
	if is_host:
		has_hold = not loads.is_empty()


func _drop(e: Dictionary) -> void:
	var b = e["body"]
	_forget(b)
	# (the forks are still under it: they let it alone until they're out: _look_under)
	_let(b, 0.3, [_rest_b, self, _proxy])


func _holds(b) -> bool:
	for e in loads:
		if is_same(e["body"], b):
			return true
	return false


# ---------------------------------------------------------------- driving it

## The front wheels pull and always point ahead; the back ones steer.
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var go := 0.0
	var turned := 0.0
	if driver() != 0 and not burnt:
		go = throttle * (FLAT_OUT if throttle > 0.0 else BACKWARDS) * (1.0 - limp)
		if lift > 1.2:
			go *= 0.6       # (nobody goes flat out with a piano over their head. Well.)
		turned = steer_input * LOCK
		if handbrake:
			go = 0.0
	_go = move_toward(_go, go, dt * (3.4 if absf(go) > absf(_go) and go * _go >= 0.0 else 8.0))
	steer = move_toward(steer, turned, dt * 3.4)
	var most := minf(TURNING, SIDEWAYS / maxf(absf(_go), 0.1))
	_crawl(state, _go, clampf(-_go * tan(steer) / base, -most, most), axle)


func hud_info() -> Dictionary:
	return {"enter": "drive", "keys": [["WASD", "drive"], ["LMB", "forks up"], ["RMB", "forks down"], ["E", "get out"]], "horn": "honk",
		"value": absf(speed) * 2.237, "unit": "mph", "max": 20.0, "danger": absf(global_basis.x.y) > 0.25 or absf(global_basis.z.y) > 0.3, "extra": ""}


## Somebody's on the forks, or on what's on them (there's a sign about that): they go up with them.
func carries(p: Vector3) -> bool:
	var q := forks().affine_inverse() * p
	if absf(q.x) < 0.85 and q.z < -reach.x + 0.15 and q.z > -reach.y - 0.5 and q.y > -0.15 and q.y < 2.6:
		frame_delta = _fork_moved
		return true
	frame_delta = _own_moved
	return super(p)


# ---------------------------------------------------------------- what you see of it

func _animate(delta: float) -> void:
	var driving := driver() != 0
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var h := lerpf(_was.x, lift, f)
	model.turn("Mast", Basis(Vector3.RIGHT, lerpf(_was.y, lean, f)))
	model.turn("MastIn", Basis(), Vector3(0, h * 0.5, 0))
	model.turn("Carriage", Basis(), Vector3(0, h, 0))
	_spin = fposmod(_spin + speed * delta, TAU * 1000.0)
	for e in model.wheels:
		var w: Node3D = e[0]
		if not is_instance_valid(w) or w.has_meta("detached"):
			continue
		var sits: Transform3D = e[1]
		var b := Basis(Vector3.RIGHT, -fposmod(_spin / float(e[4]), TAU)) * sits.basis
		if not e[2]:
			b = Basis(Vector3.UP, steer) * b
		if w.has_meta("bent_by"):
			b = (w.get_meta("bent_by") as Basis) * b
		w.transform = Transform3D(b, sits.origin)
	if _steering_wheel != null and is_instance_valid(_steering_wheel):
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.UP, -steer * 2.4), Vector3.ZERO)
	model.lights(driving and throttle == 0.0 and absf(speed) < 0.3, driving and throttle < 0.0, 0)
	if _exhaust != null:
		_exhaust.emitting = driving and is_upright()
		_exhaust.speed_scale = 1.0 + maxf(absf(throttle), effort) * 0.7
		_exhaust.amount_ratio = 0.2 + maxf(absf(throttle), effort) * 0.4
	_sound_engine(delta, driving)
	_hum(driving)
	_beep(delta, driving)


func burn_out(late := false, seed := 0) -> void:
	for e in loads.duplicate():
		_drop(e)
	super(late, seed)


func snapshot() -> Array:
	var s := super()
	s.append_array([Vector2(lift, lean), has_hold])
	return s


func apply_snapshot(s: Array) -> void:
	super(s)
	if s.size() > 9:
		if _net == Vector2.INF:
			lift = (s[8] as Vector2).x
			lean = (s[8] as Vector2).y
			_was = s[8]
		_net = s[8]
		has_hold = s[9]
