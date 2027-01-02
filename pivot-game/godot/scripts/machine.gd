## What the machines have in common that work rather than drive (digger.gd, lifter.gd): they crawl about, they've
## something on the front that goes through walls, bends cars and picks things up, and it can be heard.
extends "res://scripts/car_vehicle.gd"

const HOLD := 1.15                     # how well they stand
const SINK := 0.06                     # how far their springs are in when they stand

var works := true                      # (player.gd: the mouse buttons are levers)
var effort := 0.0                      # how hard it's working
var has_hold := false                  # everybody: does it have hold of something?
var tool_box := Vector3.ONE            # how big what it works with is...
var behind_it := 7500.0                # ...and how heavy a blow with that weighs, kg
var tool_at := Transform3D.IDENTITY    # where the middle of it is
var tool_vel := Vector3.ZERO           # how fast that goes

var _mid_was := Vector3.INF
var _own_moved := Transform3D.IDENTITY
var _told := {}                        # who (and which car) has had it lately -> when
var _query: PhysicsShapeQueryParameters3D     # the tool, a bit slimmer than it is (what stops it)
var _feels: PhysicsShapeQueryParameters3D     # ...and a bit fatter (what it hits)
var _limbs: Array = []                 # the bodies of what sticks out of it
var _clang := 0.0
var _whine: AudioStreamPlayer3D


class Tool extends RefCounted:
	var linear_velocity := Vector3.ZERO
	var global_transform := Transform3D.IDENTITY
	var sweep_lo := Vector3.ZERO
	var sweep_hi := Vector3.ZERO
	var mass := 1000.0

var _tool := Tool.new()


## The driver's levers (world.gd send_dig): what they look at, which way that faces, 1: left button, 2: right one.
func levers(_at: Vector3, _up: Vector3, _keys: int) -> void:
	pass


func _make_tool(size: Vector3, heavy: float) -> void:
	tool_box = size
	behind_it = heavy
	_tool.sweep_lo = size * -0.5
	_tool.sweep_hi = size * 0.5
	_tool.mass = heavy
	var box := BoxShape3D.new()
	box.size = size * Vector3(0.86, 0.72, 0.76)
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = box
	_query.collision_mask = 1
	var more := BoxShape3D.new()
	more.size = size + Vector3(0.1, 0.16, 0.26)
	_feels = PhysicsShapeQueryParameters3D.new()
	_feels.shape = more
	_feels.collision_mask = 1 | 2 | 8


## A part of it that moves by itself, for whatever's in its way.
func _limb(n: String) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.name = "Arm" + n
	b.sync_to_physics = false
	b.top_level = true
	b.collision_layer = 2 | 4
	b.collision_mask = 0
	b.set_meta("arm", true)
	add_child(b)
	add_collision_exception_with(b)
	b.add_collision_exception_with(self)
	_limbs.append(b)
	return b


func setup(w: Node, host: bool) -> void:
	super(w, host)
	for b in _limbs:
		_ray_exclude.append((b as CollisionObject3D).get_rid())
	_ray_exclude.append(_proxy.get_rid())
	if _query != null:
		_query.exclude = _ray_exclude
		_feels.exclude = _ray_exclude


## Springs that hardly give (the weight of it does the rest).
func _stiff() -> void:
	c_susp = 0.25
	c_spring = mass * 9.8 / (4.0 * SINK)
	c_damp = 0.75 * 2.0 * sqrt(c_spring * mass / 4.0)


# ---------------------------------------------------------------- how it gets about

## Four springs, and wherever they touch the ground they'd like it to go by at `go` (m/s) while it turns at `turn`
## (rad/s) round `about` (how far in front of its middle). So it stands still on a slope, goes round on the
## spot if it's meant to, and slides when it's asked for too much.
func _crawl(state: PhysicsDirectBodyState3D, go: float, turn: float, about: float) -> void:
	var dt := state.step
	var xf := state.transform
	var up := xf.basis.y
	var fwd := -xf.basis.z
	speed = state.linear_velocity.dot(fwd)
	var space := state.get_space_state()
	var com := xf * center_of_mass
	var mid := xf * Vector3(0, 0, -about)
	# (what would make it creep down a slope: the wheels hold that much without having to slip for it)
	var g := state.total_gravity
	g -= up * g.dot(up)
	_grounded = 0
	for i in c_wheels.size():
		var mount := xf * ((c_wheels[i] as Vector3) + Vector3(0, c_susp - SINK, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (c_susp + c_wheel_r), 1 | 2)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			continue
		_grounded += 1
		var x: float = c_susp - (mount.distance_to(hit["position"]) - c_wheel_r)
		_comp[i] = x
		var p: Vector3 = hit["position"]
		var on := _carrier(hit["collider"])
		var v := state.linear_velocity + state.angular_velocity.cross(p - com) - _carried(on, p)
		var push := maxf(0.0, c_spring * x - c_damp * v.dot(up))
		state.apply_force(up * push, mount - xf.origin)
		var want := fwd * go + up.cross(p - mid) * turn
		var slip := want - v
		slip -= up * slip.dot(up)
		var hold := HOLD * (ICE if (hit["collider"] as Object).has_meta("ice") else 1.0) * (0.3 if _rough > 0.0 else 1.0)
		var f := ((slip / dt * 0.22 - g) * mass * 0.25).limit_length(push * hold)
		state.apply_force(f, p - xf.origin)
		_press(on, up * push + f, p)


# ---------------------------------------------------------------- what it does to things

## Is something solid that won't break in the tool's way? Then which way it faces.
func _stopped_by(at: Transform3D, vel: Vector3) -> Vector3:
	_query.transform = at
	var hit := get_world_3d().direct_space_state.get_rest_info(_query)
	if hit.is_empty():
		return Vector3.ZERO
	var c := instance_from_id(int(hit["collider_id"]))
	if not c is StaticBody3D or c is AnimatableBody3D:
		return Vector3.ZERO
	var n: Vector3 = hit["normal"]
	# (the ground's another matter)
	if n.y > 0.75 or vel.dot(n) > -0.05:
		return Vector3.ZERO
	return n


## Host: walls, floors, roofs, lamp posts, trees, cars. How much of its speed that cost it (0..1).
func _breaks(at: Transform3D, vel: Vector3, dt: float) -> float:
	var half := tool_box * 0.5
	var cost := 0.0
	if world.shells != null:
		var slow: Vector3 = world.shells.plough(self, -half, half, dt, {"vel": vel, "heavy": behind_it, "xf": at})
		if slow.length() > 1.0:
			cost = clampf(slow.length() / maxf(vel.length(), 0.1) * 0.6, 0.0, 0.8)
	Smash.sweep(world, at, -half, half, vel, behind_it)
	var woods = world.anchors.get("woods")
	if woods != null and vel.length() > 2.5:
		_tool.linear_velocity = vel
		_tool.global_transform = at
		woods.ram(_tool, dt)
	# cars that go by or stand there, and movers
	if vel.length() < 2.5:
		return cost
	_feels.transform = Transform3D(at.basis, at.origin + vel * dt * 1.5)
	for hit in get_world_3d().direct_space_state.intersect_shape(_feels, 8):
		var c = hit["collider"]
		if not c is Node or _holds(c):
			continue
		if (c as Node).has_meta("traffic") and world.anchors.has("traffic"):
			_off_the_road(c, at.origin, vel)
			continue
		if Engine.get_physics_frames() - int(_told.get(c.get_instance_id(), -999)) < 45:
			continue
		_told[c.get_instance_id()] = Engine.get_physics_frames()
		if c.get("peer_id") != null:
			if int(c.peer_id) != driver():
				world._event_to(int(c.peer_id), "bonk", [vel * 0.8 + Vector3(0, 2.5, 0), 1.2])
		elif c is RigidBody3D and (c.get("hull_e") != null or c.get("no") != null and c.get("model") != null):
			_dents(c, at.origin, vel)
	return cost


## Host: does it have hold of that?
func _holds(_b) -> bool:
	return false


## Host: a parked car, a wreck or something somebody drives gets it.
func _dents(b: RigidBody3D, at: Vector3, vel: Vector3) -> void:
	var n := vel.normalized()
	var he := Vector3(1.0, 1.4, 2.2)
	if b.get("hull_e") != null:
		he = Vector3(b.hull_e.x, b.hull_c.y + b.hull_e.y, b.hull_e.z)
	elif Cars.KINDS.has(b.kind):
		var spec: Dictionary = Cars.KINDS[b.kind]
		he = Vector3(float(spec["w"]) * 0.5, (spec["cab"] as Vector4).y, float(spec["l"]) * 0.5)
	var l := b.global_transform.affine_inverse() * (at + n * 0.45)
	l = Vector3(clampf(l.x, -he.x, he.x), clampf(l.y, 0.3, he.y), clampf(l.z, -he.z, he.z))
	var hit := b.global_transform * l
	var hard := vel.length()
	var f := behind_it / (behind_it + b.mass)
	var go := Vector3(vel.x, maxf(vel.y, 0.0), vel.z) * f * 0.75
	var spin := Vector3(0, clampf((hit - b.global_position).cross(go).y * 0.25, -2.5, 2.5), 0)
	Crash._hurt(world, b, b.linear_velocity + go, b.angular_velocity + spin, hit, n, hard * f, clampf(hard * 0.055 * f, 0.08, 0.5), 1.0, hard)


## A car of the traffic gets it: that was its last trip.
func _off_the_road(body: Node3D, at: Vector3, vel: Vector3) -> void:
	var tr = world.anchors["traffic"]
	for car in tr.cars:
		if car.body != body:
			continue
		var bx := body.global_transform
		var f := Vector3(vel.x, 0, vel.z)
		var dv := clampf(vel.length() * 0.9, 3.0, 9.0)
		var spin := Vector3(0, signf((at - bx.origin).cross(f).y) * 1.2, 0)
		world.wreck_traffic(car.id, bx, -bx.basis.z * float(car.v) * 0.5 + f * 0.55 + Vector3(0, 0.8, 0), spin, at, vel.normalized(), dv, randi(), self, 0.35, 0.5)
		return


## Everybody's own passers-by: something that comes along at head height.
func _among_people(mid: Vector3, vel: Vector3) -> void:
	var ppl = world.anchors.get("people")
	if ppl == null or mid.y - global_position.y > 2.1:
		return
	if Engine.get_physics_frames() % 4 == 0:
		ppl.bricks(mid, vel, 0.8)


# ---------------------------------------------------------------- having hold of things

## Host: `b` goes where it's meant to be (`want`, and `was` a step ago), as far as whatever's in its way lets it.
## False when it's stuck fast.
func _bring(b: RigidBody3D, want: Transform3D, was: Transform3D, dt: float) -> bool:
	var off := want.origin - b.global_position
	if off.length() > 3.0:
		return false
	b.sleeping = false
	b.linear_velocity = ((want.origin - was.origin) / dt).limit_length(12.0) + (off / dt * 0.5).limit_length(9.0)
	var turn := (want.basis.orthonormalized() * b.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	var a := wrapf(turn.get_angle(), -PI, PI)
	b.angular_velocity = (turn.get_axis() * a / dt * 0.4).limit_length(7.0) if absf(a) > 0.002 else Vector3.ZERO
	# (and that's a weight at the end of it)
	if not is_host:
		return true
	apply_force(Vector3.DOWN * b.mass * 9.8 * 0.7, b.global_position - global_position)
	return true


## (all of it that has a shape: the double the crew walk on as well)
func _mine() -> Array:
	return _limbs + [self, _proxy]


func _take_on(b: RigidBody3D) -> void:
	for m in _mine():
		b.add_collision_exception_with(m)
	if b.is_in_group("parked_cars") or b.is_in_group("cars"):
		b.add_to_group("cars_moved")


## It's on its own again (a moment later, or it'd be squeezed out of whatever it's still in).
func _let(b, secs := 0.5, mine := _mine()) -> void:
	if not is_instance_valid(b):
		return
	get_tree().create_timer(secs).timeout.connect(func() -> void:
		if not is_instance_valid(b):
			return
		for m in mine:
			if is_instance_valid(m) and (not is_instance_valid(self) or not _holds(b)):
				(b as PhysicsBody3D).remove_collision_exception_with(m))


## The box round everything a body's made of, in its own frame.
static func extent(b: CollisionObject3D) -> AABB:
	var out := AABB()
	var first := true
	for c in b.get_children():
		if not c is CollisionShape3D or (c as CollisionShape3D).shape == null or (c as CollisionShape3D).disabled:
			continue
		var s: Shape3D = (c as CollisionShape3D).shape
		var box := AABB()
		if s is BoxShape3D:
			box = AABB((s as BoxShape3D).size * -0.5, (s as BoxShape3D).size)
		elif s is SphereShape3D:
			box = AABB(Vector3.ONE * -(s as SphereShape3D).radius, Vector3.ONE * (s as SphereShape3D).radius * 2.0)
		elif s is CylinderShape3D:
			var r := (s as CylinderShape3D).radius
			box = AABB(Vector3(-r, (s as CylinderShape3D).height * -0.5, -r), Vector3(r * 2.0, (s as CylinderShape3D).height, r * 2.0))
		elif s is CapsuleShape3D:
			var r := (s as CapsuleShape3D).radius
			box = AABB(Vector3(-r, (s as CapsuleShape3D).height * -0.5, -r), Vector3(r * 2.0, (s as CapsuleShape3D).height, r * 2.0))
		elif s is ConvexPolygonShape3D:
			var pts := (s as ConvexPolygonShape3D).points
			if pts.is_empty():
				continue
			box = AABB(pts[0], Vector3.ZERO)
			for p in pts:
				box = box.expand(p)
		else:
			continue
		box = (c as CollisionShape3D).transform * box
		out = box if first else out.merge(box)
		first = false
	return out


## Can it be picked up at all?
func _pickable(b, most: float) -> bool:
	return b is RigidBody3D and b != self and not b.freeze and b.mass <= most and not _taken(b) and (is_host or not _told_of(b))


## It's in somebody's hands, or tied down in the back of a truck.
static func _taken(b: Node) -> bool:
	return not (b.get_meta("holders", []) as Array).is_empty() or b.get("strapped") == true


## Does the host say where that is? What lies about in the streets isn't like that: everybody has their own,
## so everybody's own copy of the machine picks it up.
static func _told_of(b: Node) -> bool:
	return b.is_in_group("items") or b.is_in_group("parked_cars") or b.is_in_group("cars") or b.is_in_group("cars_moved") or b.get("hull_e") != null or b.get("no") != null


# ---------------------------------------------------------------- the noise of it

## Oil under pressure: the arm can be heard.
func _hum(driving: bool) -> void:
	var on := driving and effort > 0.06
	if _whine == null:
		if not on:
			return
		var sfx = get_tree().get_first_node_in_group("sfx")
		if sfx == null:
			return
		_whine = AudioStreamPlayer3D.new()
		_whine.stream = sfx.stream("hydraulic")
		_whine.unit_size = 6.0
		_whine.max_distance = 70.0
		_whine.volume_db = -40.0
		_whine.position = Vector3(0, 1.8, 0)
		sfx.clear_air(_whine)
		add_child(_whine)
	if on and not _whine.playing:
		_whine.play()
	_whine.volume_db = lerpf(_whine.volume_db, lerpf(-16.0, -5.0, effort) if on else -46.0, 0.2)
	_whine.pitch_scale = lerpf(_whine.pitch_scale, 0.75 + effort * 0.6, 0.15)
	if not on and _whine.volume_db < -44.0 and _whine.playing:
		_whine.stop()


var _beeps := 0.0

## Going backwards: it tells everybody.
func _beep(delta: float, driving: bool) -> void:
	if not driving or throttle > -0.05 or speed > -0.25:
		_beeps = 0.0
		return
	_beeps -= delta
	if _beeps <= 0.0:
		_beeps = 0.78
		var sfx = get_tree().get_first_node_in_group("sfx")
		if sfx != null:
			sfx.play_at("beeper", global_position + global_basis * Vector3(0, 1.0, 1.0), -7.0, 1.0)


## (it's plate: what would fold a car up only dents it)
func dent(p: Vector3, push: Vector3, radius: float, dv: float, seed: int, wide := 0.0) -> void:
	super(p, push * 0.45, radius * 0.8, dv * 0.7, seed, wide)
