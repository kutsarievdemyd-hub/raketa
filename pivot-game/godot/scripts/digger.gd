## An excavator somebody drives (DOUG). It has tracks, and each goes its own way, so it turns on the
## spot. What stands on them turns to where you look, and the bucket goes there as well: a bite out of
## the ground, a punch through a wall, a slap on the roof of a car. What it has hold of goes where it goes.
## The host works out where the arm is and what it breaks; everybody else is told where the arm is.
## The model and the places of all its pins: tools/make_machines.py.
extends "res://scripts/machine.gd"

const Burst = preload("res://scripts/burst.gd")

const FLAT_OUT := 5.2                  # m/s, forwards
const BACKWARDS := 3.6
const TURNING := 0.95                  # rad/s, on its tracks
const SWINGING := 1.3                  # rad/s, on its turntable
const BOOM := Vector2(-0.6, 1.08)      # how far down and up the boom goes
const STICK := Vector2(-2.72, -0.1)    # the stick, from the line of the boom
const CURL := Vector2(-2.3, 0.72)      # the bucket, from the line of the stick
const NEAREST := 2.5                   # how near and how far from its pin the end of the stick gets
const FARTHEST := 6.6
## The bucket from the side (along to its teeth, out over its back), and the middle of it.
const EDGE := [Vector2(1.18, -0.08), Vector2(0.90, 0.22), Vector2(0.70, 0.44), Vector2(0.46, 0.58), Vector2(0.20, 0.60), Vector2(-0.02, 0.50), Vector2(-0.15, 0.30), Vector2(-0.17, 0.10), Vector2(-0.13, -0.02)]
const MID := Vector2(0.48, 0.24)
const PHASES := 16
const EARTH := Color("#5A4431")

var aims := true                       # (player.gd: what you look at is where it reaches; the view doesn't turn with it)
var chase_side := 1.7                  # how far to the left of it you look past it from behind
var aim := Vector3.INF                 # host: what the driver looks at
var aim_up := Vector3.UP               # ...and which way that faces
var strikes := false                   # the driver's left button
var grips_it := false                  # ...and the right one

var pins: Dictionary
var pivot := Vector2.ZERO              # the boom's pin: how far forward, how high up
var l1 := 1.0
var l2 := 1.0
var rest := Vector3.ZERO               # how it's modelled (and parked): where boom, stick and bucket point
var across := 0.0                      # how far to the right of the middle the arm is

var swing := 0.0                       # how far round (to the left) the top of it is
var pin := Vector2.ZERO                # the bucket's pin, in the plane of the arm
var tip := 0.0                         # where the bucket points
var bends := Vector2.ZERO              # ...and what that makes of the boom and the stick
var heap := 0.0                        # how much earth it has in its bucket (0..1)
var held: RigidBody3D = null           # host: what it has hold of

var _v_swing := 0.0
var _v_pin := Vector2.ZERO
var _was: Array = [0.0, Vector2.ZERO, 0.0]    # the pose a step ago (what's drawn is in between)
var _net: Array = []
var _blow := {}                        # host: {"how", "at" in the plane, "t", "done"} while it strikes
var _gripped := false
var _grip := Transform3D.IDENTITY
var _want_was := Transform3D.IDENTITY
var _bucket_was := Transform3D.IDENTITY
var _bucket_moved := Transform3D.IDENTITY
var _go := 0.0
var _turn_v := 0.0

var _boom_b: AnimatableBody3D
var _stick_b: AnimatableBody3D
var _bucket_b: AnimatableBody3D
var _turret: Node3D                    # what's not the model's but turns with the top of it (lamps, exhaust)
var _belts: Array = []                 # [the links of a track, how far round they are]
var _fitted: Node3D = null
var _in_pieces := false
var _yaw_was := 0.0
var _ring: MeshInstance3D
var _heap_mi: MeshInstance3D

static var _loops: Array = []          # the links' places, a sixteenth of a link further on each


static func dir(a: float) -> Vector2:
	return Vector2(cos(a), sin(a))


static func bent(p: Vector2, a: float) -> Vector2:
	return p.rotated(a)


static func v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


# ---------------------------------------------------------------- putting it together

func _build() -> void:
	_turret = Node3D.new()
	_turret.name = "Turret"
	super()
	add_child(_turret)
	var n: Dictionary = model.book.notes
	pins = n["arm"]
	pivot = v2(pins["pivot"])
	l1 = pins["long"][0]
	l2 = pins["long"][1]
	rest = Vector3(pins["rest"][0], pins["rest"][1], pins["rest"][2])
	across = pins["x"]
	bends = Vector2(rest.x, rest.y)
	pin = _end(bends)
	tip = rest.z
	_was = [swing, pin, tip]
	center_of_mass = Vector3(0, 0.62, 0)
	angular_damp = 1.0
	_stiff()
	top_speed = FLAT_OUT
	c_reverse = BACKWARDS
	rider_scale = 0.94
	mitten = 0.5
	grip_r = 0.0
	engine_kind = "truck"
	engine_pos = Vector3(0, 1.4, 0.9)
	horn_sound = "airhorn"
	horn_pitch = 1.25
	chase_cam = true
	chase_back = 8.2
	chase_high = 3.7
	smashes = true
	skid_spots = [Vector3(-1.1, 0, 0), Vector3(1.1, 0, 0)]
	steam_spots = [Vector3(0, 2.0, 0.8), Vector3(-0.5, 2.0, 1.0), Vector3(0.5, 2.0, 1.0)]
	# what lights up and smokes is on the top half
	for h in _headlights:
		if h is Node3D:
			(h as Node3D).get_parent().remove_child(h)
			_turret.add_child(h)
			h.position = Vector3(signf(h.position.x) * 0.3 - 0.77, 2.85, -0.8)
	if _exhaust != null:
		_exhaust.get_parent().remove_child(_exhaust)
		_turret.add_child(_exhaust)
	# the arm, for whatever's in its way
	var f := func(p: Vector2) -> Vector3: return Vector3(0, p.y, -p.x)
	_boom_b = _limb("Boom")
	for e in [[Vector2(-0.1, 0.0), Vector2(1.95, 0.55), 0.5], [Vector2(1.75, 0.57), Vector2(4.35, 0.02), 0.42]]:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		Art.shape_box(_boom_b, f.call((a + b) * 0.5), Vector3(0.36, e[2], a.distance_to(b)), Basis(Vector3.RIGHT, (b - a).angle()))
	_stick_b = _limb("Stick")
	Art.shape_box(_stick_b, f.call(Vector2(0.9, 0.02)), Vector3(0.3, 0.42, 3.0))
	_bucket_b = _limb("Bucket")
	for e in [[EDGE[0], EDGE[2]], [EDGE[2], EDGE[4]], [EDGE[4], EDGE[7]]]:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		Art.shape_box(_bucket_b, f.call((a + b) * 0.5), Vector3(1.0, 0.09, a.distance_to(b) + 0.06), Basis(Vector3.RIGHT, (b - a).angle()))
	for sx in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for p: Vector2 in EDGE:
			pts.append(Vector3(sx * 0.5, p.y, -p.x))
			pts.append(Vector3(sx * 0.44, p.y, -p.x))
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = sh
		_bucket_b.add_child(cs)
	_make_tool(Vector3(1.0, 0.72, 1.24), 7500.0)
	_fit()


## (the crew's own shapes: a turntable is round, so nothing changes when it turns)
func _shapes_on(body: Node) -> void:
	Cars._slab(body, Crash.plan(car_kind), 0.12, 1.0)
	for e in [[1.62, 1.0, 1.98, 0.35], [1.12, 1.98, 2.8, -0.2]]:
		var cy := CylinderShape3D.new()
		cy.radius = e[0]
		cy.height = float(e[2]) - float(e[1])
		var cs := CollisionShape3D.new()
		cs.shape = cy
		cs.position = Vector3(0, (float(e[1]) + float(e[2])) * 0.5, 0)
		body.add_child(cs)


func setup(w: Node, host: bool) -> void:
	super(w, host)
	name = "Digger"
	if _engine != null:
		_engine.volume_db = 0.0


func levers(at: Vector3, up: Vector3, keys: int) -> void:
	aim = at
	aim_up = up
	strikes = keys & 1 != 0
	grips_it = keys & 2 != 0


func place(p: Vector3, yaw: float) -> void:
	super(p, yaw)
	_mid_was = Vector3.INF
	if is_inside_tree():
		_put_limbs(true)


## A new model, or the old one has come apart: the tracks that stand still make way for the ones that run.
func _fit() -> void:
	for n in ["TrackL", "TrackR"]:
		var e = model.movers.get(n)
		if e != null and is_instance_valid(e[0]):
			(e[0] as Node3D).visible = false
	if _fitted != model:
		_belts.clear()
		if _loops.is_empty():
			_loops = _all_loops(pins["track"])
		var links: Mesh = model.book.meshes[model.book.index["Link"]]
		for sx in [-1.0, 1.0]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = links
			mm.instance_count = int(pins["track"][4])
			mm.buffer = _loops[0]
			var mi := MultiMeshInstance3D.new()
			mi.name = "BeltL" if sx < 0.0 else "BeltR"
			mi.multimesh = mm
			mi.position = Vector3(sx * float(pins["track"][0]), 0, 0)
			mi.set_meta("keep", true)
			model.add_child(mi)
			model._dress(mi)
			_belts.append([mm, 0.0, 0])
	model.set_range(220.0)
	_fitted = model
	_in_pieces = model.pieces


## Where each link is, for sixteen steps from one to the next (going round is always the same sixteen).
static func _all_loops(t: Array) -> Array:
	var half: float = t[1]
	var up: float = t[2]
	var r: float = t[3]
	var n: int = int(t[4])
	var whole := 4.0 * half + TAU * r
	var out: Array = []
	for k in PHASES:
		var buf := PackedFloat32Array()
		for i in n:
			var d := fposmod((i + k / float(PHASES)) * whole / n, whole)
			var y := 0.0
			var z := 0.0
			var a := 0.0
			if d < half:
				y = d
				z = up + r
			elif d < half + PI * r:
				a = -(d - half) / r
				y = half + sin(-a) * r
				z = up + cos(-a) * r
			elif d < 3.0 * half + PI * r:
				a = -PI
				y = half - (d - half - PI * r)
				z = up - r
			elif d < 3.0 * half + TAU * r:
				var b := (d - 3.0 * half - PI * r) / r
				a = -PI - b
				y = -half - sin(b) * r
				z = up - cos(b) * r
			else:
				y = -half + (d - 3.0 * half - TAU * r)
				z = up + r
			var ca := cos(a)
			var sa := sin(a)
			buf.append_array([1.0, 0.0, 0.0, 0.0, 0.0, ca, -sa, z, 0.0, sa, ca, -y])
		out.append(buf)
	return out


# ---------------------------------------------------------------- the arm

func _end(b: Vector2) -> Vector2:
	return pivot + dir(b.x) * l1 + dir(b.y) * l2


## How the boom and the stick have to be for the bucket's pin to get to `p`, as near as they can.
func _solve(p: Vector2) -> Vector2:
	var d := p - pivot
	var r := clampf(d.length(), NEAREST, FARTHEST)
	var b := clampf(d.angle() + acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)), BOOM.x, BOOM.y)
	var k := (p - pivot - dir(b) * l1).angle()
	return Vector2(b, b + clampf(wrapf(k - b, -PI - 0.6, PI - 0.6), STICK.x, STICK.y))


## Where the rocker's end is, in the stick's frame (`c`: the bucket's angle to the stick).
func _link(c: float) -> Vector2:
	var r := v2(pins["pins"]["rocker"])
	var q := Vector2(l2, 0.0) + bent(v2(pins["pins"]["ear"]), c)
	var d := q - r
	var a: float = pins["pins"]["rock"]
	var b: float = pins["pins"]["tie"]
	var x := (a * a - b * b + d.length_squared()) / (2.0 * d.length())
	var h := sqrt(maxf(a * a - x * x, 0.0))
	var u := d.normalized()
	return r + u * x + Vector2(-u.y, u.x) * h


## The top half's frame in the world (its turntable, on the ground).
func _top(s := INF) -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, swing if s == INF else s), Vector3.ZERO)


## The bucket's: its pin, -z along to its teeth, +y out over its back.
func bucket() -> Transform3D:
	return _top() * Transform3D(Basis(Vector3.RIGHT, tip), Vector3(across, pin.y, -pin.x))


func _mid_of(b: Transform3D) -> Transform3D:
	return b * Transform3D(Basis(), Vector3(0, MID.y, -MID.x))


## The lowest bit of it, from its pin.
static func _lowest(t: float) -> float:
	var y := INF
	for p: Vector2 in EDGE:
		y = minf(y, p.rotated(t).y)
	return y


func _do_physics_process(delta: float) -> void:
	frame_delta = _own_moved
	super(delta)
	_own_moved = frame_delta
	if world == null or not is_inside_tree():
		return
	if held == null and _dozing():
		return
	_was = [swing, pin, tip]
	if is_host:
		if driver() != 0 or held != null or _v_pin != Vector2.ZERO or _v_swing != 0.0 or _mid_was == Vector3.INF or linear_velocity.length_squared() > 0.01:
			_work(delta)
	elif not _net.is_empty():
		swing = lerp_angle(swing, _net[0], 0.35)
		pin = pin.lerp(_net[1], 0.35)
		tip = lerpf(tip, _net[2], 0.35)
		bends = _solve(pin)
		heap = _net[3]
		has_hold = int(_net[4]) > 0
		_hold_mine(int(_net[4]) == 2, delta)
	var b := bucket()
	_bucket_moved = b * _bucket_was.affine_inverse() if _bucket_was != Transform3D.IDENTITY else Transform3D.IDENTITY
	_bucket_was = b
	var mid := _mid_of(b).origin
	tool_vel = (mid - _mid_was) / delta if _mid_was != Vector3.INF else Vector3.ZERO
	if tool_vel.length() > 30.0:
		tool_vel = Vector3.ZERO
	_mid_was = mid
	_put_limbs()
	effort = lerpf(effort, clampf((tool_vel - seen_velocity if not is_host else tool_vel - linear_velocity).length() / 3.0, 0.0, 1.0), 0.2)
	if tool_vel.length() > 2.5:
		_among_people(mid, tool_vel)


func _put_limbs(at_once := false) -> void:
	var top := _top()
	var elbow := pivot + dir(bends.x) * l1
	for e in [[_boom_b, bends.x, pivot], [_stick_b, bends.y, elbow], [_bucket_b, tip, pin]]:
		var p: Vector2 = e[2]
		var xf := top * Transform3D(Basis(Vector3.RIGHT, e[1]), Vector3(across, p.y, -p.x))
		if at_once:
			Art.put_down(e[0], xf)
		else:
			(e[0] as Node3D).global_transform = xf


## Host: one step of it.
func _work(dt: float) -> void:
	var s0 := swing
	var p0 := pin
	var t0 := tip
	_clang = maxf(0.0, _clang - dt)
	var quick := 3.4        # m/s
	var hard := 11.0        # m/s²
	var want := pin
	var to_swing := swing
	var to_tip := tip
	var sinks := 0.0
	if burnt or not is_upright():
		want = Vector2(pin.x, 0.3)
		quick = 0.7
		_let_go()
	elif driver() != 0 and aim != Vector3.INF:
		var q := global_transform.affine_inverse() * aim
		var d := Vector2(q.x, q.z).length()
		if d > 0.8:
			to_swing = swing + wrapf(atan2(-q.x, -q.z) + asin(clampf(across / d, -0.5, 0.5)) - swing, -PI, PI)
		var there := Vector2(d, q.y)
		var how := _how(there)
		if strikes and _blow.is_empty() and absf(to_swing - swing) < 0.3 and d < 8.4:
			_blow = {"how": how, "at": Vector2(clampf(d, 2.9, 7.2), clampf(q.y, -1.0, 7.0)), "t": 0.0, "done": false}
		var m: Vector2
		if _blow.is_empty():
			var e := _waits(how, there)
			m = e[0]
			to_tip = e[1]
		else:
			_blow["t"] += dt
			var e := _strikes()
			if e.is_empty():
				_blow = {}
				e = _waits(how, there)
				e.append_array([quick, 0.0])
			m = e[0]
			to_tip = e[1]
			quick = e[2]
			sinks = e[3]
			hard = 70.0 if quick > 6.0 else 26.0
		tip = move_toward(tip, to_tip, dt * (2.6 if _blow.is_empty() else 5.0))
		want = m - bent(MID, tip)
	# there, as fast as it can be and still stop
	_v_swing = move_toward(_v_swing, clampf((to_swing - swing) * 4.5, -SWINGING, SWINGING), dt * 4.5)
	swing += _v_swing * dt
	var way := want - pin
	var v := way.normalized() * minf(quick, sqrt(2.0 * hard * 0.6 * way.length())) if way.length() > 0.004 else Vector2.ZERO
	_v_pin = _v_pin.move_toward(v, hard * dt)
	if _v_pin.length() * dt > way.length() and way.length() < 0.05:
		_v_pin = way / dt
	pin += _v_pin * dt
	bends = _solve(pin)
	pin = _end(bends)
	tip = bends.y + clampf(wrapf(tip - bends.y, -PI - 0.3, PI - 0.3), CURL.x, CURL.y)
	# what's there gives way, or it doesn't
	var at := _mid_of(bucket())
	var vel := (at.origin - _mid_was) / dt if _mid_was != Vector3.INF else Vector3.ZERO
	if vel.length() > 1.5 and vel.length() < 30.0:
		var cost := _breaks(at, vel, dt)
		_v_pin *= 1.0 - cost
		_v_swing *= 1.0 - cost
	var n := _stopped_by(at, vel)
	if n != Vector3.ZERO:
		swing = s0
		pin = p0
		tip = t0
		bends = _solve(pin)
		if vel.length() > 3.0 and _clang <= 0.0:
			_clang = 0.45
			world._event_all("sfx", ["clang", at.origin, -2.0, 0.75, 0.35])
			world._event_all("spark", [at.origin - n * 0.4, n])
		_v_pin *= -0.12
		_v_swing *= -0.12
		if not _blow.is_empty():
			_blow["t"] = maxf(_blow["t"], 0.4)
		var into := linear_velocity.dot(-n)
		if into > 0.0:
			# (it's the whole of it that's leaning on that: it folds up, and then that's as far as it goes)
			var f := Vector3(n.x, 0, n.z).normalized()
			linear_velocity += f * linear_velocity.dot(-f) if linear_velocity.dot(-f) > 0.0 else Vector3.ZERO
			_prev_vel = linear_velocity
			pin.x = maxf(pin.x - into * dt * 1.2, 2.7)
			bends = _solve(pin)
			pin = _end(bends)
	_on_the_ground(sinks)
	_hold(dt)


## What the driver's looking at, for the bucket: the ground, the top of something, the front of
## something, or nothing it can get at.
func _how(p: Vector2) -> String:
	if p.x > 7.6 or p.y > 7.4:
		return "far"
	if aim_up.y > 0.7:
		return "dig" if p.y < 0.55 else "slap"
	return "punch"


## Where the middle of the bucket waits, and where it points, before it does something about that.
func _waits(how: String, p: Vector2) -> Array:
	if held != null:
		return [Vector2(clampf(p.x, 3.6, 6.4), clampf(p.y + 1.9, 1.6, 6.0)), deg_to_rad(-100.0)]
	match how:
		"dig":
			return [Vector2(clampf(p.x + 0.2, 3.2, 6.7), p.y + 1.35), deg_to_rad(-112.0 if heap < 0.1 else -176.0)]
		"slap":
			return [Vector2(clampf(p.x, 2.9, 6.6), p.y + 1.7), deg_to_rad(-104.0)]
		"punch":
			return [Vector2(clampf(p.x - 1.5, 2.7, 6.0), clampf(p.y + 0.1, 0.7, 6.6)), deg_to_rad(-18.0)]
	# (it points at it, at least)
	var k := 5.2 / maxf(p.x, 5.2)
	return [Vector2(5.0, clampf(lerpf(2.1, p.y, k), 1.3, 6.4)), deg_to_rad(-60.0)]


## In the middle of a blow: [where to, how the bucket points, how fast, how far into the ground], or nothing: it's over.
func _strikes() -> Array:
	var p: Vector2 = _blow["at"]
	var t: float = _blow["t"]
	match _blow["how"]:
		"dig":
			if t < 0.32:
				return [p + Vector2(0.25, 0.22), deg_to_rad(-106.0), 7.5, 0.25]
			if not _blow["done"]:
				_blow["done"] = true
				heap = 1.0
				var g := _top() * Vector3(across, p.y, -p.x)
				world._event_all("dig", [g, _top().basis.get_euler().y, randi()])
			if t < 0.95:
				return [Vector2(maxf(p.x - 1.5, 3.0), p.y + 0.2), deg_to_rad(-176.0), 3.2, 0.25]
			if t < 1.45:
				return [Vector2(maxf(p.x - 1.3, 3.2), p.y + 1.7), deg_to_rad(-180.0), 3.6, 0.0]
		"slap":
			if t < 0.36:
				return [p + Vector2(0, -1.0), deg_to_rad(-96.0), 9.0, 0.0]
			if t < 0.85:
				return [p + Vector2(0, 1.7), deg_to_rad(-104.0), 3.8, 0.0]
		"punch":
			if t < 0.40:
				return [Vector2(minf(p.x + 1.3, 7.3), p.y), deg_to_rad(-6.0), 9.0, 0.0]
			if t < 0.9:
				return [Vector2(maxf(p.x - 1.5, 2.7), p.y + 0.1), deg_to_rad(-18.0), 4.2, 0.0]
		_:
			if t < 0.4:
				return [Vector2(6.6, clampf(p.y, 0.8, 6.6)), deg_to_rad(-20.0), 8.0, 0.0]
			if t < 0.85:
				return [Vector2(5.0, clampf(p.y, 1.3, 6.4)), deg_to_rad(-60.0), 4.0, 0.0]
	return []


## It doesn't go through the ground (into it, when it digs: `sinks`), nor through the roof of a car.
func _on_the_ground(sinks: float) -> void:
	var at := _mid_of(bucket()).origin
	var up := global_basis.y
	var q := PhysicsRayQueryParameters3D.create(at + up * 0.8, at - up * 3.5, 1 | 2)
	q.exclude = _ray_exclude
	var space := get_world_3d().direct_space_state
	for k in 5:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return
		var on = hit["collider"]
		if on is AnimatableBody3D or on is RigidBody3D and (on == held or (on as RigidBody3D).mass < 300.0):
			q.exclude = q.exclude + [hit["rid"]]
			continue
		var g: float = (global_transform.affine_inverse() * (hit["position"] as Vector3)).y - (sinks if not on is RigidBody3D else 0.12)
		var low := pin.y + _lowest(tip)
		if low < g:
			pin.y += minf(g - low, 0.5)
			_v_pin.y = maxf(_v_pin.y, 0.0)
			bends = _solve(pin)
			pin = _end(bends)
		return


# ---------------------------------------------------------------- what it has hold of

func _hold(dt: float) -> void:
	var asked := grips_it and not _gripped
	_gripped = grips_it
	has_hold = held != null
	if asked and driver() != 0:
		if held != null:
			_let_go()
		elif heap > 0.1:
			heap = 0.0
			world._event_all("tip", [_mid_of(bucket()).origin, randi()])
		else:
			_take()
	if held == null:
		return
	if not is_instance_valid(held) or not held.is_inside_tree() or held.freeze or _taken(held):
		held = null
	else:
		var want := bucket() * _grip
		if not _bring(held, want, _want_was if _want_was != Transform3D.IDENTITY else want, dt):
			_let_go()       # (it's stuck fast somewhere)
		_want_was = want


## A guest's: the host has hold of something that everybody has their own of (a bin, a cone): so take our own.
func _hold_mine(on: bool, dt: float) -> void:
	if not on:
		_let_go()
		_looks_for = 0.5
		return
	if held == null and _looks_for > 0.0:
		_looks_for -= dt
		_take()
	if held == null:
		return
	if not is_instance_valid(held) or not held.is_inside_tree() or held.freeze:
		held = null
		return
	var want := bucket() * _grip
	if not _bring(held, want, _want_was if _want_was != Transform3D.IDENTITY else want, dt):
		_let_go()
	_want_was = want


var _looks_for := 0.5


func _holds(b) -> bool:
	return b != null and b == held


func _take() -> void:
	var at := _mid_of(bucket())
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.5
	q.shape = ball
	q.transform = Transform3D(Basis(), at.origin)
	q.collision_mask = 1 | 2 | 16
	q.exclude = _ray_exclude
	var best: RigidBody3D = null
	var best_d := INF
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var b := hit["collider"] as RigidBody3D
		if not _pickable(b, 4000.0):
			continue
		# (rather the car than the bin beside it)
		var d := b.global_position.distance_to(at.origin) - clampf(b.mass / 400.0, 0.0, 2.0)
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		if is_host:
			world._event_all("sfx", ["clink", at.origin, -4.0, 0.7, 0.0])
		return
	held = best
	_want_was = Transform3D.IDENTITY
	_grip = bucket().affine_inverse() * best.global_transform
	_take_on(best)
	if is_host:
		world._event_all("sfx", ["clang", at.origin, -5.0, 0.9, 0.1])


func _let_go() -> void:
	if held == null:
		return
	var b = held
	held = null
	_let(b)


# ---------------------------------------------------------------- driving it

## Two tracks: each goes as fast as it's told.
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	steer = 0.0
	var go := 0.0
	var turn := 0.0
	if driver() != 0 and not burnt:
		go = throttle * (FLAT_OUT if throttle > 0.0 else BACKWARDS) * (1.0 - limp)
		turn = -steer_input * TURNING * (1.0 - limp * 0.5)
		if throttle < -0.1:
			turn = -turn      # (backing up, it goes the way a car would)
		if handbrake:
			go = 0.0
			turn = 0.0
	_go = move_toward(_go, go, dt * (3.6 if absf(go) > absf(_go) else 7.0))
	_turn_v = move_toward(_turn_v, turn, dt * 3.0)
	_crawl(state, _go, _turn_v, 0.0)


func hud_info() -> Dictionary:
	var keys: Array = [["WASD", "drive"], ["Mouse", "aim the bucket"], ["LMB", "dig, smash"]]
	keys.append(["RMB", "tip it out" if heap > 0.1 else "grab, drop"])
	keys.append(["E", "get out"])
	return {"enter": "drive", "keys": keys, "horn": "honk", "value": absf(speed) * 2.237, "unit": "mph", "max": 15.0,
		"danger": absf(global_basis.x.y) > 0.3 or absf(global_basis.z.y) > 0.4, "extra": ""}


## Which way the top of it looks (for the crew's heads, and the view when you get in).
func facing() -> float:
	var z := (global_basis * Basis(Vector3.UP, swing)).z
	return atan2(z.x, z.z)


func seat_transform(i: int) -> Transform3D:
	return _top() * Transform3D(Basis(), seat_spots[i])


func door_position(i: int) -> Vector3:
	return _top() * (door_spots[i] as Vector3)


var _seen_swing := 0.0

func rider_frame() -> Transform3D:
	return Art.shown(self) * Transform3D(Basis(Vector3.UP, _seen_swing), Vector3.ZERO)


## On its two joysticks (they go with what the arm does).
func grips() -> Array:
	var t := rider_frame()
	var a := Vector3(_v_swing * -0.03, 0, clampf(_v_pin.x * -0.012, -0.05, 0.05))
	var b := Vector3(0, 0, clampf(_v_pin.y * 0.012, -0.05, 0.05))
	return [t * (Vector3(-1.105, 1.955, -0.446) + a), t * (Vector3(-0.435, 1.955, -0.446) + b)]


## Is that part of what the bucket has hold of?
func in_hand(p: Vector3) -> bool:
	return p.distance_to(_mid_of(bucket()).origin) < 3.2


## Somebody's standing in the bucket: they go where it goes.
func carries(p: Vector3) -> bool:
	var q := bucket().affine_inverse() * p
	if absf(q.x) < 0.62 and q.z < 0.3 and q.z > -1.15 and q.y > -0.9 and q.y < 0.7:
		frame_delta = _bucket_moved
		return true
	frame_delta = _own_moved
	return super(p)


# ---------------------------------------------------------------- what you see of it

func _animate(delta: float) -> void:
	if _fitted != model or _in_pieces != model.pieces:
		_fit()
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var s: float = lerp_angle(_was[0], swing, f)
	var p: Vector2 = (_was[1] as Vector2).lerp(pin, f)
	var t: float = lerpf(_was[2], tip, f)
	_seen_swing = s
	_turret.transform = Transform3D(Basis(Vector3.UP, s), Vector3.ZERO)
	_pose(s, p, t)
	_run_tracks(delta)
	var driving := driver() != 0
	model.lights(driving and throttle == 0.0 and absf(speed) < 0.3, driving and throttle < 0.0, 0)
	if _exhaust != null:
		_exhaust.emitting = driving and is_upright()
		_exhaust.speed_scale = 1.0 + maxf(absf(throttle), effort) * 0.9
		_exhaust.amount_ratio = 0.35 + maxf(absf(throttle), effort) * 0.65
	_sound_engine(delta, driving)
	_hum(driving)
	_beep(delta, driving)
	_show_heap()
	_show_ring()


func _pose(s: float, p: Vector2, t: float) -> void:
	var ang := _solve(p)
	var b := ang.x
	var k := ang.y
	var db := b - rest.x
	var dk := k - rest.y
	var dc := t - rest.z
	model.turn("House", Basis(Vector3.UP, s))
	model.turn("Boom", Basis(Vector3.RIGHT, db))
	model.turn("Stick", Basis(Vector3.RIGHT, dk - db))
	model.turn("Bucket", Basis(Vector3.RIGHT, dc - dk))
	var now := _pins_at(b, k, t)
	if _pins0.is_empty():
		_pins0 = _pins_at(rest.x, rest.y, rest.z)
	# [the bit, which of the turned things it's on, from which pin it looks to which]
	for e in [["RamBoomA", 0.0, 0, 1], ["RamBoomB", db, 1, 0], ["RamStickA", db, 2, 3], ["RamStickB", dk, 3, 2], ["RamBucketA", dk, 4, 5], ["Rocker", dk, 6, 5], ["Tie", dc, 7, 5]]:
		var was: float = (_pins0[e[3]] - _pins0[e[2]]).angle()
		model.turn(e[0], Basis(Vector3.RIGHT, (now[e[3]] - now[e[2]]).angle() - was - float(e[1])))
	# (the last ram's rod is on the rocker's end)
	var rocks: float = (now[5] - now[6]).angle() - (_pins0[5] - _pins0[6]).angle()
	model.turn("RamBucketB", Basis(Vector3.RIGHT, (now[4] - now[5]).angle() - (_pins0[4] - _pins0[5]).angle() - rocks))


var _pins0: Array = []

## All its pins in the plane of the arm, with boom, stick and bucket pointing that way.
func _pins_at(b: float, k: float, c: float) -> Array:
	var pp: Dictionary = pins["pins"]
	var elbow := pivot + dir(b) * l1
	var wrist := elbow + dir(k) * l2
	return [v2(pp["boom"][0]), pivot + bent(v2(pp["boom"][1]), b), pivot + bent(v2(pp["stick"][0]), b), elbow + bent(v2(pp["stick"][1]), k),
		elbow + bent(v2(pp["bucket"][0]), k), elbow + bent(_link(c - k), k), elbow + bent(v2(pp["rocker"]), k), wrist + bent(v2(pp["ear"]), c)]


func _run_tracks(delta: float) -> void:
	if delta <= 0.0:
		return
	var yaw := atan2(global_basis.z.x, global_basis.z.z)
	var w := wrapf(yaw - _yaw_was, -PI, PI) / delta if is_host == false else _turn_v
	_yaw_was = yaw
	var v := speed if absf(speed) > 0.04 else 0.0
	var tr: Array = pins["track"]
	var pitch := (4.0 * float(tr[1]) + TAU * float(tr[3])) / float(tr[4])
	for i in _belts.size():
		var e: Array = _belts[i]
		var run := v + w * float(tr[0]) * (1.0 if i == 1 else -1.0)
		if absf(run) < 0.02:
			continue
		e[1] = float(e[1]) + run * delta
		var ph := int(floorf(fposmod(float(e[1]) / pitch, 1.0) * PHASES)) % PHASES
		if ph != int(e[2]):
			e[2] = ph
			(e[0] as MultiMesh).buffer = _loops[ph]
	for e in model.wheels:
		var n: Node3D = e[0]
		if is_instance_valid(n) and not n.has_meta("detached") and _belts.size() == 2:
			var sits: Transform3D = e[1]
			n.transform = Transform3D(Basis(Vector3.RIGHT, -fposmod(float(_belts[int(e[3]) % 2][1]) / float(tr[3]), TAU)) * sits.basis, sits.origin)


func engine_rpm(delta: float) -> float:
	var work := clampf(maxf(effort, maxf(absf(throttle), absf(steer_input)) * 0.8), 0.0, 1.0)
	_rpm = lerpf(_rpm, lerpf(820.0, 1750.0, work), minf(1.0, delta * 3.0))
	return _rpm


func _show_heap() -> void:
	if heap <= 0.05:
		if _heap_mi != null:
			_heap_mi.visible = false
		return
	if _heap_mi == null:
		_heap_mi = MeshInstance3D.new()
		_heap_mi.mesh = mound(3)
		_heap_mi.material_override = dirt()
		_heap_mi.visibility_range_end = 120.0
		_turret.add_child(_heap_mi)
	_heap_mi.visible = true
	# (it lies level, whichever way the bucket's turned)
	var m := pin + bent(Vector2(0.42, 0.34), tip)
	_heap_mi.transform = Transform3D(Basis.from_scale(Vector3(0.44, 0.9, 0.46) * lerpf(0.6, 1.0, heap)), Vector3(across, m.y - 0.06, -m.x))


## A yellow ring where the bucket's going to go (only the one who's driving sees it).
func _show_ring() -> void:
	var mine: bool = driver() != 0 and driver() == multiplayer.get_unique_id() and not burnt
	var me = world.local_player() if mine and world.has_method("local_player") else null
	if me == null or me.tool_at == Vector3.INF:
		if _ring != null:
			_ring.visible = false
		return
	if _ring == null:
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.40
		tm.outer_radius = 0.46
		tm.rings = 40
		tm.ring_segments = 6
		_ring.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.0, 0.80, 0.10, 0.85)
		_ring.material_override = m
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ring.top_level = true
		_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_ring)
	var there: Vector3 = me.tool_at
	var n: Vector3 = me.tool_up
	var q := global_transform.affine_inverse() * there
	var ok := Vector2(q.x, q.z).length() < 7.6 and q.y < 7.4
	_ring.visible = ok
	var side := n.cross(Vector3.RIGHT if absf(n.x) < 0.7 else Vector3.UP).normalized()
	_ring.global_transform = Transform3D(Basis(side, n, side.cross(n)), there + n * 0.05)


# ---------------------------------------------------------------- earth

static var _mounds := {}
static var _dirt: StandardMaterial3D

static func dirt() -> StandardMaterial3D:
	if _dirt == null:
		_dirt = StandardMaterial3D.new()
		_dirt.vertex_color_use_as_albedo = true
		_dirt.vertex_color_is_srgb = true
		_dirt.roughness = 1.0
	return _dirt


## A heap of earth, a metre across the middle (`k`: which), or, with a negative one, the ring of it round a hole.
static func mound(k: int) -> ArrayMesh:
	if _mounds.has(k):
		return _mounds[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + k
	var prof: Array = [[0.0, 0.42], [0.35, 0.38], [0.7, 0.2], [1.0, 0.03], [1.12, -0.05]]
	if k < 0:
		# (how far out, how high, how dark: flat in the middle, you don't see in from the side)
		prof = [[0.0, 0.02], [0.45, 0.025], [0.62, 0.10], [0.86, 0.24], [1.08, 0.13], [1.32, 0.0], [1.4, -0.05]]
	var n := 18
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for r in prof.size():
		for i in n:
			var a := TAU * i / n
			var wob := rng.randf_range(0.86, 1.14)
			var y: float = prof[r][1]
			v.append(Vector3(cos(a) * float(prof[r][0]) * wob, y * rng.randf_range(0.6, 1.3) if y > 0.05 else y, sin(a) * float(prof[r][0]) * wob))
			var dark := 0.0 if k >= 0 else clampf(1.0 - r / 2.5, 0.0, 1.0) * 0.72
			c.append(EARTH.lightened(rng.randf_range(0.0, 0.14)).darkened(dark + rng.randf_range(0.0, 0.12)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in prof.size() - 1:
		for i in n:
			var j := (i + 1) % n
			for q in [r * n + i, r * n + n + i, r * n + n + j, r * n + i, r * n + n + j, r * n + j]:
				st.set_color(c[q])
				st.set_smooth_group(-1)
				st.add_vertex(v[q])
	st.generate_normals()
	_mounds[k] = st.commit()
	return _mounds[k]


static var _pits: Array = []

static func forget() -> void:
	_pits.clear()


## Everybody: it took a bite out of the ground there.
static func dug(world: Node, at: Vector3, yaw: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_leave(world, mound(-1 - seed % 3), Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(0.8, 0.9, 1.05) * rng.randf_range(0.9, 1.1)), at))
	clods(world, at + Vector3(0, 0.3, 0), 26, 3.6, rng)
	world.sfx.play_at("crunch", at, 1.0, rng.randf_range(0.62, 0.75))
	world.sfx.play_at("thud", at, 0.0, 0.7)


## ...and tipped it out there.
static func tipped(world: Node, at: Vector3, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	clods(world, at, 34, 1.2, rng)
	world.sfx.play_at("thud", at, -3.0, 0.8)
	var q := PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 9, 0), 1)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var on = hit["collider"]
	if on is StaticBody3D and (hit["normal"] as Vector3).y > 0.8:
		_leave(world, mound(seed % 3), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(0.95, 1.0, 0.95)), hit["position"]))
	# whoever stood under it
	for p in world.players.values():
		if is_instance_valid(p) and p.is_local:
			var d: Vector3 = p.global_position - (hit["position"] as Vector3)
			if Vector2(d.x, d.z).length() < 1.2 and p.global_position.y < at.y:
				p.sooty()


static func _leave(world: Node, m: Mesh, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = dirt()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 140.0
	world.level_root.add_child(mi)
	mi.global_transform = xf
	_pits.append(mi)
	while _pits.size() > 60:
		var old = _pits.pop_front()
		if is_instance_valid(old):
			old.queue_free()


static func clods(world: Node, at: Vector3, count: int, speed: float, rng: RandomNumberGenerator) -> void:
	var bits: Array = []
	for i in count:
		var a := rng.randf() * TAU
		var size := rng.randf_range(0.04, 0.17)
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)).scaled_local(Vector3(size, size * rng.randf_range(0.5, 1.0), size * rng.randf_range(0.6, 1.0)))
		var v := Vector3(cos(a) * speed * rng.randf_range(0.2, 0.8), speed * rng.randf_range(0.5, 1.25), sin(a) * speed * rng.randf_range(0.2, 0.8))
		bits.append([at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.5), b, v, rng.randf_range(2.0, 9.0), EARTH.lightened(rng.randf_range(0.0, 0.18)).darkened(rng.randf_range(0.0, 0.3)), size])
	var floor_y := at.y - 0.3
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 12, 0), 1))
	if not hit.is_empty():
		floor_y = (hit["position"] as Vector3).y
	Burst.throw(world.level_root, "chunk", bits, floor_y)
	Fx.dust(world.level_root, at, 1.3, Color(0.42, 0.33, 0.25))


# ---------------------------------------------------------------- the rest

func burn_out(late := false, seed := 0) -> void:
	_let_go()
	super(late, seed)


func mend() -> void:
	super()
	heap = 0.0
	_fit()


func snapshot() -> Array:
	var s := super()
	# (2: what it has hold of is something everybody has their own of)
	s.append_array([swing, pin, tip, heap, 0 if not is_instance_valid(held) else (1 if _told_of(held) else 2)])
	return s


func apply_snapshot(s: Array) -> void:
	super(s)
	if s.size() > 12:
		if _net.is_empty():
			swing = s[8]
			pin = s[9]
			tip = s[10]
			bends = _solve(pin)
			_was = [swing, pin, tip]
		_net = [s[8], s[9], s[10], s[11], s[12]]
