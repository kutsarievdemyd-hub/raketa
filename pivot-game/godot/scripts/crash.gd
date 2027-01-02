## Two cars meet. Real ones don't spring apart half a metre before they've met: the metal goes in, and
## then they stay together, pushing and scraping along.
##  - A car that's about to be run into isn't solid for the one that's coming, until the two are as
##    deep in each other as a crash that hard folds them up (`give`).
##  - Then they share the speed they had between them (`share`), each gets its dent, and what the physics
##    knows them by gets shorter by as much (`fold`): what you see touching is what touches.
## The host works it out: `sweep`, every tick, for every vehicle somebody drives and every wreck on its
## way; the others are told (world.gd, "wreck", "shunt", "tdent").
extends RefCounted

const SOFT := 1.6            # m/s: slower than that they just lean on each other, and the physics sees to it
const HARD := 4.2            # m/s: from here on a car of the traffic is off its rails for good
const AHEAD := 0.14          # s: so long before they touch they stop being solid to each other

static var _armed := {}      # [id, id] -> [weakref, weakref]: pairs that aren't solid to each other just now
static var _swept := {}      # who -> [when, the parked cars and wrecks near it]
static var _about := {}      # who -> [when, how many cars there were in the traffic, the numbers of those near it]
static var _Cars = null      # (cars.gd: loaded when it is first needed, it needs this one itself)


## How deep two of them go into each other (both dents together, m) when they meet at `vn` m/s.
static func give(vn: float) -> float:
	return clampf((vn - 1.8) * 0.032, 0.0, 0.75)


## How much of that is the first one's: the lighter one gets the most of it.
static func part(m1: float, m2: float) -> float:
	return clampf(m2 / (m1 + m2), 0.2, 0.8)


## Is there a tyre round it? (Then it bounces: no dents, no sticking together.)
static func rubber(b: Object) -> bool:
	return b.get("rubber") == true or str(b.get("kind")) == "dodgem"


# ---------------------------------------------------------------- their outlines

static var _plans := {}

## What a car of this kind looks like from above at the height of its bumpers: a dozen corners, round it
## in order, x and z.
static func plan(kind: String) -> PackedVector2Array:
	if _plans.has(kind):
		return _plans[kind]
	var book: Resource = load("res://scripts/car_model.gd").book_of(kind)
	var top: float = float(load("res://scripts/cars.gd").spec(kind)["body"])
	var pts := PackedVector2Array()
	var moves: Array = book.notes.get("movers", [])
	for e in book.parts:
		var n: String = e[0]
		if e[3] == null or n.begins_with("Mirror") or n.begins_with("Wheel") or n.begins_with("Antenna") or n.begins_with("Pane"):
			continue
		if (n in moves or n in ["Link", "Engine"]) and not n.begins_with("Track") and not moves.is_empty():
			continue      # (an arm swings about: that's not its outline)
		var at: Transform3D = e[2]
		var up := int(e[1])
		while up >= 0:
			at = (book.parts[up][2] as Transform3D) * at
			up = int(book.parts[up][1])
		for p in at * (e[3][Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if p.y > 0.24 and p.y < top + 0.03:
				pts.append(Vector2(p.x, p.z))
	_plans[kind] = _corners(Geometry2D.convex_hull(pts))
	return _plans[kind]


## The farthest points in sixteen directions, in order.
static func _corners(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		# (a car's long: evenly round an ellipse, or it'd all be corners at its ends)
		var d := Vector2(cos(a), sin(a) * 0.55).normalized()
		var best := -INF
		var at := Vector2.ZERO
		for p in pts:
			var q := p.dot(d)
			if q > best:
				best = q
				at = p
		if out.is_empty() or out[out.size() - 1].distance_to(at) > 0.04 and out[0].distance_to(at) > 0.04:
			out.append(at)
	return out


static func box_plan(c: Vector3, e: Vector3) -> PackedVector2Array:
	return PackedVector2Array([Vector2(c.x + e.x, c.z + e.z), Vector2(c.x - e.x, c.z + e.z), Vector2(c.x - e.x, c.z - e.z), Vector2(c.x + e.x, c.z - e.z)])


## The outline it had when it was new: of a vehicle somebody drives, a parked car or a wreck.
static func new_plan(body: Node) -> PackedVector2Array:
	var k = body.get("car_kind")
	if k == null:
		k = body.get("kind")
	if k is String and load("res://scripts/cars.gd").KINDS.has(k):
		return plan(k)
	if k is String and k == "truck":
		return box_plan(Vector3(0, 0, -0.95), Vector3(1.15, 0, 3.23))
	if body.get("hull_e") != null:
		return box_plan(body.hull_c, body.hull_e)
	return PackedVector2Array()


## ...and the way it is now.
static func plan_of(body: Node) -> PackedVector2Array:
	return pressed(new_plan(body), body.get_meta("folds", []))


## An outline (or any other shape with corners in order) with what's been pushed in cut off: `by` is
## [[which way out, how far from the middle], ...].
static func pressed(p: PackedVector2Array, by: Array) -> PackedVector2Array:
	for f in by:
		var n: Vector2 = f[0]
		var d: float = f[1]
		var out := PackedVector2Array()
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			var da := a.dot(n) - d
			var db := b.dot(n) - d
			if da <= 0.0:
				out.append(a)
			if (da > 0.0) != (db > 0.0):
				out.append(a.lerp(b, da / (da - db)))
		p = out
		if p.size() < 3:
			return PackedVector2Array()
	return p


static func _lay(xf: Transform3D, p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		var w := xf * Vector3(q.x, 0, q.y)
		out.append(Vector2(w.x, w.z))
	return out


## How `a` is in `b`, `rel` being how fast it's going into it (all seen from above): {"n" the way it
## pushes, "deep" m, "vn" how fast along that, "at" the middle of it, "wide" how far to either side of
## that, "a", "b" how far along n the first one comes and the second one begins}; nothing if they don't touch.
static func touch(qa: PackedVector2Array, qb: PackedVector2Array, rel: Vector3) -> Dictionary:
	var both := Geometry2D.intersect_polygons(qa, qb)
	if both.is_empty() or (both[0] as PackedVector2Array).size() < 3:
		return {}
	# the side they met on: the one they've been in each other the shortest time across, at this speed
	var way := Vector2(rel.x, rel.z)
	var best := INF
	var n := Vector2.ZERO
	var to := Vector2.ZERO
	for q: PackedVector2Array in [qa, qb]:
		for i in q.size():
			var e := q[(i + 1) % q.size()] - q[i]
			if e.length_squared() < 0.0004:
				continue
			var m := Vector2(e.y, -e.x).normalized()
			if way.dot(m) < 0.0:
				m = -m
			var v := way.dot(m)
			if v < 0.05:
				continue
			var most := -INF
			for p in qa:
				most = maxf(most, p.dot(m))
			var least := INF
			for p in qb:
				least = minf(least, p.dot(m))
			var over := most - least
			if over > 0.0 and over / v < best:
				best = over / v
				n = m
				to = Vector2(most, least)
	if n == Vector2.ZERO:
		return {}
	var c := Vector2.ZERO
	var along := Vector2(-n.y, n.x)
	var lo := INF
	var hi := -INF
	for p in both[0]:
		c += p
		lo = minf(lo, p.dot(along))
		hi = maxf(hi, p.dot(along))
	c /= both[0].size()
	return {"n": Vector3(n.x, 0, n.y), "deep": to.x - to.y, "vn": way.dot(n), "at": along * (lo + hi) * 0.5 + n * c.dot(n), "wide": (hi - lo) * 0.5, "a": to.x, "b": to.y}


# ---------------------------------------------------------------- not solid till it's time

static func _key(a: Object, b: Object) -> Array:
	var i := a.get_instance_id()
	var j := b.get_instance_id()
	return [i, j] if i < j else [j, i]


static func arm(a: PhysicsBody3D, b: PhysicsBody3D) -> void:
	var key := _key(a, b)
	if not _armed.has(key):
		_armed[key] = [weakref(a), weakref(b), Engine.get_physics_frames()]
		a.add_collision_exception_with(b)


static func disarm(a: PhysicsBody3D, b: PhysicsBody3D) -> void:
	var key := _key(a, b)
	if _armed.has(key):
		_armed.erase(key)
		a.remove_collision_exception_with(b)


## Whoever isn't solid to each other though they've parted (or one of them has gone).
static func _tidy() -> void:
	for key in _armed.keys():
		var a = _armed[key][0].get_ref()
		var b = _armed[key][1].get_ref()
		if a == null or b == null:
			_armed.erase(key)
		elif Engine.get_physics_frames() - int(_armed[key][2]) > 40 and (a as Node3D).global_position.distance_to((b as Node3D).global_position) > 14.0:
			_armed.erase(key)
			a.remove_collision_exception_with(b)


# ---------------------------------------------------------------- who meets whom

## What somebody driving weighs in a crash (the truck, with all that's in it, more than it says on the plate).
static func weight(b) -> float:
	if b.get("hull_e") != null:
		return b.mass * float({"truck": 2.2, "bike": 1.0, "car": 1.0, "plane": 2.0, "boat": 1.0}.get(b.kind, 12.0))
	return b.mass


## Every tick, for `me`: a vehicle somebody drives, or a wreck on its way. Who does it run into, or who
## into it? (`told`: a guest's, who hears from the host when it's happened.)
static func sweep(world, me: RigidBody3D, dt: float, told := false) -> void:
	var frame := Engine.get_physics_frames()
	if frame % 32 == 0 and not _armed.is_empty():
		_tidy()
	var tr = world.anchors.get("traffic")
	var xf := me.global_transform
	var vel: Vector3 = me.linear_velocity if not told else me.seen_velocity
	var car: bool = me.get("hull_e") == null
	if _Cars == null:
		_Cars = load("res://scripts/cars.gd")
	var hc := Vector3.ZERO
	var he := Vector3.ZERO
	if car:
		var s: Dictionary = _Cars.spec(me.kind)
		var tall: float = (s["cab"] as Vector4).y
		hc.y = tall * 0.5
		he = Vector3(float(s["w"]) * 0.5, tall * 0.5, float(s["l"]) * 0.5)
	else:
		hc = me.hull_c
		he = me.hull_e
	var mid := xf * hc
	var reach := Vector2(he.x, he.z).length()
	var ground := mid.y - he.y
	var mine := PackedVector2Array()
	# the cars on their rounds
	if tr != null and not told:
		var count: int = tr.cars.size()
		var about: Array = _about.get(me.get_instance_id(), [-99, 0, []])
		if frame - int(about[0]) >= 8 or about[1] != count:
			# (whoever could be here within the next few steps)
			var list: Array = []
			var spots: PackedVector3Array = tr._car_pos
			var r := 34.0 + vel.length() * 0.2
			for i in range(mini(count, spots.size()) - 1, -1, -1):
				var far := spots[i] - mid
				if far.x * far.x + far.z * far.z < r * r:
					list.append(i)
			about = [frame, count, list]
			if _about.size() > 60:
				_about.clear()
			_about[me.get_instance_id()] = about
		for i: int in about[2]:
			if i >= tr.cars.size():
				continue
			var c = tr.cars[i]
			var body: AnimatableBody3D = c.body
			var bx := body.global_transform
			var to := bx.origin - mid
			var cv: Vector3 = -bx.basis.z * float(c.v)
			var rel := vel - cv
			rel.y = 0.0
			var gap: float = reach + float(c.reach) + 0.3 + rel.length() * AHEAD
			if to.x * to.x + to.z * to.z > gap * gap:
				continue
			var spec: Dictionary = tr.Cars.KINDS[c.kind]
			if rel.length() < SOFT or c.bumped > tr._tick or ground > bx.origin.y + (spec["cab"] as Vector4).y - 0.1 or mid.y + he.y < bx.origin.y + 0.2:
				disarm(me, body)
				continue
			if mine.is_empty():
				mine = _lay(xf, plan_of(me))
			var met := _near(me, body, mine, _lay(bx, plan(c.kind)), rel, dt, false)
			if not met.is_empty():
				_with_traffic(world, me, mid, he, c, bx, cv, rel, met)
				vel = me.linear_velocity
				mine = PackedVector2Array()
	# the ones that are parked, and what's left of others; and whoever else is driving about
	if vel.length() < SOFT and car:
		return
	# (standing still, it can only be run into by what's been set going: that's few. Looked up again as soon as it moves)
	var rests := vel.length() < SOFT
	var near: Array = _swept.get(me.get_instance_id(), [-99, [], false])
	if frame - int(near[0]) >= 10 or near[2] and not rests:
		near = [frame, [], rests]
		var r := reach + 6.0 + vel.length() * 0.35
		for b in (world.get_tree().get_nodes_in_group("cars_moved") if rests else world.street._bodies.values()):
			if is_instance_valid(b) and (b as Node3D).global_position.distance_squared_to(mid) < r * r and b != me and _Cars.KINDS.has(b.kind):
				near[1].append(b)
		if _swept.size() > 60:
			_swept.clear()
		_swept[me.get_instance_id()] = near
	for b in near[1]:
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			_rigid(world, me, mid, he, vel, reach, b, dt, told)
	if not car and me.get_index() >= 0:
		for v in world.vehicles:
			# (each pair once)
			if v != null and v != me and is_instance_valid(v) and v.kind in ["car", "truck", "bike"] and me.kind in ["car", "truck", "bike"] and v.get_instance_id() > me.get_instance_id():
				_rigid(world, me, mid, he, vel, reach, v, dt, told)


static func _rigid(world, me: RigidBody3D, mid: Vector3, he: Vector3, vel: Vector3, reach: float, b: RigidBody3D, dt: float, told: bool) -> void:
	var driven: bool = b.get("hull_e") != null
	var bx := b.global_transform
	var to := bx.origin - mid
	var half: float = 0.0
	var tall := 0.0
	if driven:
		half = Vector2(b.hull_e.x, absf(b.hull_c.z) + b.hull_e.z).length()
		tall = b.hull_c.y + b.hull_e.y
	else:
		var s: Dictionary = _Cars.spec(b.kind)
		half = Vector2(float(s["w"]), float(s["l"])).length() * 0.5
		tall = (s["cab"] as Vector4).y
	var bv: Vector3 = b.linear_velocity if not (told and driven) else b.seen_velocity
	var rel := vel - bv
	rel.y = 0.0
	var gap := reach + half + 0.3 + rel.length() * AHEAD
	if to.x * to.x + to.z * to.z > gap * gap:
		return
	if rel.length() < SOFT or mid.y - he.y > bx.origin.y + tall - 0.1 or mid.y + he.y < bx.origin.y + 0.2 or bx.basis.y.y < 0.75 or me.global_basis.y.y < 0.75:
		disarm(me, b)
		return
	var met := _near(me, b, _lay(me.global_transform, plan_of(me)), _lay(bx, plan_of(b)), rel, dt, told)
	if met.is_empty():
		return
	# what each of them gets out of it
	var n: Vector3 = met["n"]
	var vn: float = met["vn"]
	var at := Vector3((met["at"] as Vector2).x, bx.origin.y + randf_range(0.45, 0.7), (met["at"] as Vector2).y)
	var m1 := weight(me)
	var m2 := weight(b)
	var boing := rubber(me) or rubber(b)
	var got := share(at, n, vn, mid, m1, Vector2(he.x, he.z), bx * b.center_of_mass, m2, Vector2(half * 0.4, half * 0.92), 0.8 if boing else -1.0)
	var j: float = got[0]
	var hers := part(m1, m2)
	disarm(me, b)
	var pa := at + n * (float(met["a"]) - Vector2(at.x, at.z).dot(Vector2(n.x, n.z)))
	var pb := at + n * (float(met["b"]) - Vector2(at.x, at.z).dot(Vector2(n.x, n.z)))
	var deep := minf(float(met["deep"]), 0.8) if not boing else 0.0
	if boing:
		world.on_bounced(at, vn)
	var v1 := me.linear_velocity - n * (j / m1)
	var s1 := me.angular_velocity + Vector3(0, float(got[1]) * 0.8, 0)
	var v2 := b.linear_velocity + n * (j / m2) + (rel - n * vn) * 0.12 * m1 / (m1 + m2) + (_hop(vn, m1, m2) if not boing else Vector3.ZERO)
	var s2 := b.angular_velocity + Vector3(0, float(got[2]) * 0.8, 0) + (n.cross(Vector3.UP) * -vn * randf_range(0.0, 0.05) if not boing else Vector3.ZERO)
	_hurt(world, me, v1, s1, pa, -n, j / m1, deep * hers, met["wide"], vn)
	_hurt(world, b, v2, s2, pb, n, j / m2, deep * (1.0 - hers), met["wide"], vn)


## One of the two after they've met: on it goes at `vel`, with a dent of `deep` at `at`, pushed along `n`.
static func _hurt(world, b: RigidBody3D, vel: Vector3, spin: Vector3, at: Vector3, n: Vector3, dv: float, deep: float, wide: float, vn: float) -> void:
	var tyre := rubber(b)
	if b.get("hull_e") != null:
		b.linear_velocity = vel
		b.angular_velocity = spin if not tyre else spin.limit_length(3.5)
		b._prev_vel = vel
		if tyre:
			return
		world.on_rammed(b, dv, n, at, deep, wide)
	else:
		world._event_all("shunt", [b.no, b.global_transform, vel, spin, at, n, maxf(dv, vn * 0.45) if not tyre else 0.3, deep, wide, randi()])


## A hard one lifts the light one off its wheels for a moment.
static func _hop(vn: float, m1: float, m2: float) -> Vector3:
	return Vector3(0, 0.15 + maxf(0.0, vn - 8.0) * 0.15 * randf_range(0.5, 1.2) * clampf(m1 / m2 * 0.5, 0.2, 1.0), 0)


## Are they about to meet? Then they aren't solid to each other from now on. Have they, and gone as deep into
## each other as that takes? Then here's how (see `touch`).
static func _near(a: PhysicsBody3D, b: PhysicsBody3D, qa: PackedVector2Array, qb: PackedVector2Array, rel: Vector3, dt: float, told: bool) -> Dictionary:
	var met := touch(qa, qb, rel)
	if met.is_empty():
		var on := qa.duplicate()
		for p in qa:
			on.append(p + Vector2(rel.x, rel.z) * AHEAD)
		if Geometry2D.intersect_polygons(Geometry2D.convex_hull(on), qb).is_empty():
			disarm(a, b)
		else:
			arm(a, b)
		return {}
	var vn: float = met["vn"]
	if vn < SOFT:
		disarm(a, b)       # (scraping along)
		return {}
	if not _armed.has(_key(a, b)) and float(met["deep"]) > 0.25 + vn * dt * 1.5:
		return {}          # (one stands in the other for some other reason: that's for the physics)
	if float(met["deep"]) + vn * dt * 0.5 < give(vn) and not (rubber(a) or rubber(b)):
		arm(a, b)
		return {}
	if told:
		# (the host's word is on its way; if it isn't, that's that)
		if Engine.get_physics_frames() - int(_armed.get(_key(a, b), [0, 0, 0])[2]) > 30:
			disarm(a, b)
		return {}
	return met


## `me` and a car of the traffic: these run on rails, and the physics would stop anything that hits one like a
## wall does. Hard enough, and it's off its rails for good.
static func _with_traffic(world, me: RigidBody3D, mid: Vector3, he: Vector3, car, bx: Transform3D, cv: Vector3, rel: Vector3, met: Dictionary) -> void:
	var tr = world.anchors["traffic"]
	var spec: Dictionary = tr.Cars.KINDS[car.kind]
	var n: Vector3 = met["n"]
	var vn: float = met["vn"]
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var top: float = minf(mid.y + he.y - bx.origin.y, float(spec["body"]))
	var c: Vector2 = met["at"]
	var at := Vector3(c.x, bx.origin.y + clampf(rng.randf_range(0.45, 0.75), 0.3, maxf(0.35, top - 0.1)), c.y)
	var m1 := weight(me)
	var m2: float = spec["mass"]
	var got := share(at, n, vn, mid, m1, Vector2(he.x, he.z), bx.origin, m2, Vector2(float(spec["w"]), float(spec["l"])) * 0.5)
	var j: float = got[0]
	var seed := rng.randi()
	var hers := part(m1, m2)
	var deep := minf(float(met["deep"]), 0.8)
	var along := Vector2(at.x, at.z).dot(Vector2(n.x, n.z))
	var pa := at + n * (float(met["a"]) - along)
	var pb := at + n * (float(met["b"]) - along)
	disarm(me, car.body)
	var v1 := me.linear_velocity - n * (j / m1)
	var s1 := me.angular_velocity + Vector3(0, float(got[1]) * 0.8, 0)
	if vn < HARD or me.mass < 300.0:
		# a bump: a dent and a word or two
		tr.nudge(car, n * minf(j / m2, 4.0))
		world._event_all("bump", [car.id, bx.affine_inverse() * pb, bx.basis.inverse() * n, vn, seed])
		if me.get("hull_e") != null and me.driver() > 0 and car.kind != "go_kart":
			tr.complain(car, me.driver())
		_hurt(world, me, v1, s1, pa, -n, j / m1, deep, met["wide"], vn)
		return
	var tangent := rel - n * vn
	var out := cv * 0.92 + n * (j / m2) + tangent * 0.12 * m1 / (m1 + m2) + _hop(vn, m1, m2)
	var spin := Vector3(rng.randf_range(-0.4, 0.4), float(got[2]) * 0.8, 0.0) + n.cross(Vector3.UP) * -vn * rng.randf_range(0.0, 0.05)
	world.wreck_traffic(car.id, bx, out, spin, pb, n, clampf(j / m2 * 1.1, 3.0, 24.0), seed, me, deep * (1.0 - hers), met["wide"])
	_hurt(world, me, v1, s1, pa, -n, j / m1, deep * hers, met["wide"], vn)


# ---------------------------------------------------------------- what they get out of it

## Two bodies, places `a` and `b` of their middles, masses, sizes (half, x and z), meeting at `at` along `n`
## at `vn` m/s: [how much push changes hands, the turn (rad/s) the first gets, and the second].
static func share(at: Vector3, n: Vector3, vn: float, a: Vector3, m1: float, e1: Vector2, b: Vector3, m2: float, e2: Vector2, springy := -1.0) -> Array:
	var r1 := at - a
	var r2 := at - b
	var i1 := m1 * (e1.x * e1.x + e1.y * e1.y) / 3.0
	var i2 := m2 * (e2.x * e2.x + e2.y * e2.y) / 3.0
	var c1 := r1.z * n.x - r1.x * n.z
	var c2 := r2.z * n.x - r2.x * n.z
	var back := springy if springy >= 0.0 else 0.15 if vn < 5.0 else 0.03
	var j := (1.0 + back) * vn / (1.0 / m1 + 1.0 / m2 + c1 * c1 / i1 + c2 * c2 / i2)
	return [j, -c1 * j / i1, c2 * j / i2]


# ---------------------------------------------------------------- shorter from now on

## `body` was pushed in by `deep` at `p`, along `push` (both in its own frame): what the physics takes for
## its body ends there from now on. `more`: other bodies with the same shapes.
static func fold(body: Node, p: Vector3, push: Vector3, deep: float, more: Array = []) -> void:
	var out := -Vector2(push.x, push.z)
	if deep < 0.015 or out.length() < 0.5 * push.length() or push == Vector3.ZERO:
		return       # (from above or below)
	out = out.normalized()
	var was := new_plan(body)
	if was.size() < 3:
		return
	var folds: Array = body.get_meta("folds", []).duplicate()
	var now := pressed(was, folds)
	var most := -INF
	for q in now:
		most = maxf(most, q.dot(out))
	var full := -INF
	for q in was:
		full = maxf(full, q.dot(out))
	# (a box van's cargo has to stay in it: only its nose gives)
	var soft: bool = body.get("car_kind") != null or body.get("hull_e") == null
	var least: float = full - (lerpf(0.36, 0.65, absf(out.y)) if soft else 0.45 if out.y < -0.8 else 0.05)
	var d := maxf(minf(most, p.x * out.x + p.z * out.y) - deep, least)
	if d >= most - 0.01:
		return
	for i in range(folds.size() - 1, -1, -1):
		if (folds[i][0] as Vector2).dot(out) > 0.97 and float(folds[i][1]) >= d:
			folds.remove_at(i)
	folds.append([out, d])
	body.set_meta("folds", folds)
	for b in [body] + more:
		if b != null:
			_shorten(b, folds)


static func unfold(body: Node, more: Array = []) -> void:
	if not body.has_meta("folds"):
		return
	body.remove_meta("folds")
	for b in [body] + more:
		if b != null:
			_shorten(b, [])


static func _shorten(body: Node, folds: Array) -> void:
	for cs in body.get_children():
		if not cs is CollisionShape3D or cs.shape == null:
			continue
		var sh: Shape3D = cs.get_meta("was")[0] if cs.has_meta("was") else cs.shape
		var xf: Transform3D = cs.get_meta("was")[1] if cs.has_meta("was") else cs.transform
		if not xf.basis.is_equal_approx(Basis()):
			continue
		var y0 := 0.0
		var y1 := 0.0
		var foot := PackedVector2Array()
		if sh is BoxShape3D:
			var e: Vector3 = (sh as BoxShape3D).size * 0.5
			y0 = xf.origin.y - e.y
			y1 = xf.origin.y + e.y
			foot = box_plan(xf.origin, e)
		elif sh is ConvexPolygonShape3D and (sh as ConvexPolygonShape3D).points.size() % 2 == 0:
			# (cars.gd makes these: every corner twice, at the bottom and at the top)
			var pts: PackedVector3Array = (sh as ConvexPolygonShape3D).points
			y0 = xf.origin.y + pts[0].y
			y1 = xf.origin.y + pts[1].y
			for i in range(0, pts.size(), 2):
				foot.append(Vector2(pts[i].x + xf.origin.x, pts[i].z + xf.origin.z))
		else:
			continue
		var cut := pressed(foot, folds)
		if cut == foot or cut.size() < 3 or _area(cut) < _area(foot) * 0.35:
			if cs.has_meta("was"):
				cs.shape = sh
				cs.transform = xf
				cs.remove_meta("was")
			continue
		if not cs.has_meta("was"):
			cs.set_meta("was", [cs.shape, cs.transform])
		var pts := PackedVector3Array()
		for q in cut:
			pts.append(Vector3(q.x, y0, q.y))
			pts.append(Vector3(q.x, y1, q.y))
		var n := ConvexPolygonShape3D.new()
		n.points = pts
		cs.shape = n
		cs.transform = Transform3D.IDENTITY


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return absf(a) * 0.5
