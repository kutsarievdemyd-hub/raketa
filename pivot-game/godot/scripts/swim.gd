## A mover in deep water: floats, swims, dives, runs out of breath and climbs out again, over the edge of a quay, onto a
## jetty or into a boat (player.gd asks every step). Where the water's only chest deep they walk.
extends RefCounted

const SEA := -1.2
const FLOAT := 1.30         # feet this far under the surface: the eyes are a hand above it
const DEEP := 1.18          # with their feet this far down they've let go of the ground...
const SHALLOW := 1.02       # ...and from here on they stand again
const PACE := 2.5
const FAST := 4.3
const LUNGS := 50.0         # s under water
const EDGE := 2.0           # m: how far above the water something may be for them to get hold of it
const FAR_OUT := 25.0       # m from the nearest shore: from here on they may call for a lift

var p                       # the mover (player.gd)
var on := false
var under := false          # the eyes, too
var breath := 1.0
var spent := false          # out of breath: up, whatever they want
var t := 0.0                # s in the water
var climbing := 0.0         # 0..1: on the way up over an edge
var shore := Vector3.INF    # the nearest place to get out (looked up now and then)
var far := false            # ...and that's a long way
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _onto: Node3D = null    # (a boat: it moves meanwhile)
var _pushing := 0.0
var _look := 0.0
var _stroke := 0.0


func _init(who) -> void:
	p = who


## One step. `input`: where they want to go (x, z), `up`/`down`: Space and Ctrl held, `hop`: Space just now. True: it
## was us who moved them.
func step(delta: float, input: Vector2, runs: bool, able: bool, up: bool, down: bool, hop: bool) -> bool:
	if climbing > 0.0:
		return _climb(delta)
	var deep: float = SEA - p.global_position.y
	if not on:
		if deep < DEEP:
			breath = minf(1.0, breath + delta * 0.4)
			return false
		_in()
	elif deep < SHALLOW:
		_out()
		return false
	t += delta
	_breathe(delta)
	var held = p.world.item_by_id(p.grab_item) if p.grab_item >= 0 else null
	var pace: float = (FAST if runs else PACE) * (1.0 + 0.25 * p._good("legs"))
	if held != null:
		pace *= clampf(1.0 - held.mass / 90.0, 0.35, 0.9)
	var v: Vector3 = p.velocity
	v *= exp(-delta * (0.9 + 0.32 * v.length()))
	var eyes: Basis = Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, p.pitch)
	var dive: bool = under or p.pitch < -0.55 and input.y < -0.3
	var want: Vector3 = (eyes if dive else Basis(Vector3.UP, p.yaw)) * Vector3(input.x, 0.0, input.y) * pace
	if not able:
		want = Vector3.ZERO
	var lift := 0.0
	if able and up:
		lift += 1.0
	if able and down:
		lift -= 1.0
	want.y += lift * pace * 0.8
	if spent:
		want = Vector3(want.x * 0.4, 3.4, want.z * 0.4)
	elif lift == 0.0 and input.length() < 0.2 or not able:
		want.y = 1.1                                    # (left alone one comes up, slowly)
	var line := (deep - FLOAT) * 5.0                    # the surface: no higher than that...
	if not under and lift >= 0.0 and not dive:
		want.y = clampf(line, -1.6, 1.6)                # ...and there one stays
	else:
		want.y = minf(want.y, maxf(line, -1.6))
	v = v.move_toward(want, delta * (9.0 if want.length() > 0.3 else 5.0))
	p.velocity = v
	p.move_and_slide()
	var wall := false
	for k in p.get_slide_collision_count():
		var n: Vector3 = p.get_slide_collision(k).get_normal()
		if n.y > 0.5:
			p.velocity.y = maxf(p.velocity.y, 0.0)      # (the sand slopes up under them: along it, not into it)
			if want.y < 0.0 and deep < FLOAT + 0.3:
				p.global_position.y += 0.35 * delta
		elif absf(n.y) < 0.4:
			wall = true
	# out of it: Space at an edge, or just keep swimming at it
	_pushing = _pushing + delta if wall and able and input.y < -0.5 else 0.0
	if able and not spent and deep < FLOAT + 0.7 and (hop or _pushing > 0.35):
		_pushing = 0.0
		_grab_edge()
	_stroke += Vector2(v.x, v.z).length() * delta
	if _stroke > (2.1 if runs else 1.6) and not under:
		_stroke = 0.0
		p.world.sfx.play("paddle", -13.0, randf_range(0.85, 1.15))
	_look -= delta
	if _look <= 0.0 and t > 3.0:
		_look = 2.5
		shore = p._shore(Vector3.INF)
		far = shore == Vector3.INF or Vector2(shore.x - p.global_position.x, shore.z - p.global_position.z).length() > FAR_OUT
	return true


func _in() -> void:
	on = true
	t = 0.0
	_look = 0.0
	far = false
	_stroke = 0.0
	p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	p._flung = -1.0
	p.stun_left = minf(p.stun_left, 0.8)
	if p.velocity.y < -3.0:
		p.world.report_splash(Vector3(p.global_position.x, SEA, p.global_position.z), p.velocity.length())
		p.shake = maxf(p.shake, clampf(-p.velocity.y * 0.035, 0.1, 0.5))
		if p.grab_item >= 0:
			p.release(false)
	else:
		p.world.sfx.play("paddle", -9.0, 0.8)


func _out() -> void:
	on = false
	under = false
	spent = false
	far = false
	p.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED


## Out of the water by other means (into a boat, a lift ashore).
func leave() -> void:
	climbing = 0.0
	_onto = null
	if on:
		_out()


func _breathe(delta: float) -> void:
	var eyes: float = p.global_position.y + p.EYE
	under = eyes < SEA - 0.06
	if under:
		breath -= delta / (LUNGS * (1.0 + 0.5 * p._good("legs")))
		if breath <= 0.0 and not spent:
			spent = true
			breath = 0.0
			p.world.sfx.play("glug", -2.0, 1.3)
	else:
		if spent and p.shake < 0.3:
			p.shake = 0.35
			p.world.sfx.play("glug", -6.0, 0.7)
			spent = false
		breath = minf(1.0, breath + delta / 3.5)


## On dry land, Space against something too high to jump onto or over: a wall up to their shoulders, a crate, a car, a
## railing (over it, and down the other side).
func vault() -> bool:
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var at: Vector3 = p.global_position
	var dir: Vector3 = Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	# (only if something's there, at the height of their knees or their belt)
	var near := false
	for h: float in [0.45, 1.0]:
		near = near or not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, h, 0), at + Vector3(0, h, 0) + dir * 0.95, 1 | 2 | 4, [p.get_rid()])).is_empty()
	if not near or not _grab_edge(at.y, 0.55, 1.75):
		return false
	# a railing: one step on there's nothing under it
	var there: Vector3 = _to if _onto == null else _onto.global_transform * _to
	var on: Vector3 = there + Vector3(0, 0.3, 0) + dir * 0.85
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(on, on - Vector3(0, 0.75, 0), 1 | 2 | 4, [p.get_rid()])).is_empty() \
			and space.intersect_ray(PhysicsRayQueryParameters3D.create(there + Vector3(0, 0.4, 0), on + Vector3(0, 0.1, 0), 1 | 2 | 4, [p.get_rid()])).is_empty():
		_to = there + dir * 0.85
		_onto = null
		_from = at
	return true


## Is there an edge in front of them to get up on, between `low` and `high` above `base`?
func _grab_edge(base := SEA, low := -0.45, high := EDGE) -> bool:
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var at: Vector3 = p.global_position
	var ahead: Vector3 = Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	var cap := CapsuleShape3D.new()
	cap.radius = 0.31
	cap.height = 1.45
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = cap
	room.collision_mask = 1 | 2 | 4
	room.exclude = [p.get_rid()]
	var best := {}
	for turn: float in [0.0, 0.45, -0.45]:
		var dir := ahead.rotated(Vector3.UP, turn)
		for far_: float in [0.55, 0.8, 1.1, 1.5, 1.9]:
			var q := Vector3(at.x, base, at.z) + dir * far_
			var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, high + 0.1, 0), q + Vector3(0, low, 0), 1 | 2 | 4, [p.get_rid()])
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.72:
				continue
			room.transform = Transform3D(Basis(), hit["position"] + Vector3(0, 0.12 + cap.height * 0.5, 0))
			if not space.intersect_shape(room, 1).is_empty():
				continue
			if best.is_empty():
				best = hit
			elif absf(float(hit["position"].y) - float(best["position"].y)) < 0.15:
				# the same quay a step further in: behind the railing, if there's one
				var a: Vector3 = best["position"] + Vector3(0, 0.55, 0)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, hit["position"] + Vector3(0, 0.55, 0), 1 | 2 | 4, [p.get_rid()])).is_empty():
					best = hit
					break
		if not best.is_empty():
			break
	if best.is_empty():
		return false
	_from = at
	_to = best["position"] + Vector3(0, 0.04, 0)
	_onto = best["collider"] as RigidBody3D
	if _onto == null and best["collider"] is AnimatableBody3D:
		_onto = best["collider"]
	if _onto != null:
		_from = _onto.global_transform.affine_inverse() * _from
		_to = _onto.global_transform.affine_inverse() * _to
	climbing = 0.001
	p.velocity = Vector3.ZERO
	p.world.sfx.play("paddle", -6.0, 0.7)
	return true


func _climb(delta: float) -> bool:
	climbing += delta / 0.6
	var fr := Transform3D()
	if _onto != null:
		if not is_instance_valid(_onto):
			climbing = 0.0
			_onto = null
			return true
		fr = _onto.global_transform
	var a := fr * _from
	var b := fr * _to
	var k := minf(climbing, 1.0)
	var rise := smoothstep(0.0, 0.72, k)
	var over := smoothstep(0.45, 1.0, k)
	p.global_position = Vector3(lerpf(a.x, b.x, over), lerpf(a.y, b.y + 0.12 * sin(PI * over), rise), lerpf(a.z, b.z, over))
	p.velocity = Vector3.ZERO
	if climbing >= 1.0:
		leave()
		p.shake = maxf(p.shake, 0.06)
		p.world.sfx.play("land", -12.0, 1.2)
	return true
