## What has lost the thing it stood on. It comes down the way it was put together - a control tower's
## head, glass, desks and all - and goes to bits where it lands, from below upwards, a part at a
## time. What's in its way gives way too; what's left when it has settled lies there.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Smash = preload("res://scripts/smash.gd")
const Solids = preload("res://scripts/solids.gd")

const TOUGH := {"glass": 1.6, "wood": 3.2, "metal": 4.6, "stone": 3.6}
const HEAVY := {"glass": 260.0, "wood": 180.0, "metal": 220.0, "stone": 700.0}

var world: Node
var parts: Array = []        # [{"e": what it was, "model", "shapes", "mass", "at": its middle}] (null: gone)
var left := 0
var _v := Vector3.ZERO
var _w := Vector3.ZERO
var _hits: Dictionary = {}   # shape -> [where, how hard, what it hit]
var _age := 0.0
var _still := 0.0
var _said := -1.0
var _hurt: Dictionary = {}   # buildings it has already put a hole in


## Item `idx` has just gone: everything that stood on it comes down. (Whoever was up there, too.)
static func come_down(world: Node, idx: int, vel: Vector3) -> void:
	var items := Smash.items
	var from: Dictionary = items[idx]
	if not from.has("base"):
		return
	var base: int = from["base"]
	var all: Array = []
	var todo: Array = [idx]
	while not todo.is_empty():
		for h in items[todo.pop_back()].get("holds", []):
			var j := base + int(h)
			var o: Dictionary = items[j]
			if not o["broken"] and not Solids.hangs(o, items, base):
				o["broken"] = true      # (as far as whatever's on top of it is concerned)
				all.append(j)
				todo.append(j)
	if all.is_empty():
		return
	for j in all:
		items[j]["broken"] = false
	# what belongs together: a part and what it stands on
	var group := {}
	for j in all:
		group[j] = j
	var root := func(a: int) -> int:
		while group[a] != a:
			a = group[a]
		return a
	for j in all:
		for h in items[j].get("hold", []):
			var k := base + int(h)
			if group.has(k):
				var a: int = root.call(j)
				var b: int = root.call(k)
				if a != b:
					group[maxi(a, b)] = mini(a, b)
	var sets := {}
	for j in all:
		var r: int = root.call(j)
		if not sets.has(r):
			sets[r] = []
		sets[r].append(j)
	var node: Node3D = from["node"]
	for r in sets:
		var those: Array = sets[r]
		var up: AABB = items[those[0]]["wb"]
		for j in those:
			up = up.merge(items[j]["wb"])
		if those.size() == 1 and Solids._how_held((items[those[0]]["box"] as AABB).size, items[those[0]]["made"])[0] == "fall":
			# just a sign or a lamp: that drops by itself, in a moment
			var j: int = those[0]
			var o: Dictionary = items[j]
			node.get_tree().create_timer(randf_range(0.03, 0.2)).timeout.connect(func() -> void:
				if not items.is_empty() and is_instance_valid(node) and node.is_inside_tree() and items.size() > j and items[j] == o:
					Smash.smash(world, j, vel * 0.12 + Vector3(0, -0.5, 0)))
			continue
		var ruin = load("res://scripts/ruin.gd").new()
		ruin._gather(world, node, those, up, vel, idx)
		var ppl = world.anchors.get("people") if world != null and world.get("anchors") != null else null
		if ppl != null:
			ppl.floor_gone(up, vel * 0.1)
		# (whatever stood on it asleep hasn't noticed yet)
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := BoxShape3D.new()
		sh.size = up.size + Vector3(0.6, 1.6, 0.6)
		q.shape = sh
		q.transform = Transform3D(Basis(), up.get_center() + Vector3(0, 0.4, 0))
		q.collision_mask = 16
		for hit in node.get_world_3d().direct_space_state.intersect_shape(q, 64):
			if hit["collider"] is RigidBody3D:
				(hit["collider"] as RigidBody3D).sleeping = false


func _gather(w: Node, parent: Node3D, those: Array, up: AABB, vel: Vector3, seed: int) -> void:
	world = w
	name = "Ruin"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 13        # (it falls the same way for everybody)
	var b := (Smash.items[those[0]]["xf"] as Transform3D).basis.orthonormalized()
	transform = Transform3D(b, up.get_center())
	var inv := transform.affine_inverse()
	var sum := 0.0
	var mid := Vector3.ZERO
	for j in those:
		var e: Dictionary = Smash.items[j]
		var model := Solids.copy(e)
		var at: Transform3D = inv * (e["xf"] as Transform3D)
		model.transform = at
		add_child(model)
		var shapes: Array = []
		var k := parts.size()
		for col in e["cols"]:
			if not is_instance_valid(col):
				continue
			var rel: Transform3D = inv * (col as Node3D).global_transform
			for cs in (col as Node).get_children():
				if cs is CollisionShape3D and cs.shape is BoxShape3D:
					shapes.append(_shape((cs.shape as BoxShape3D).size, rel * (cs as Node3D).transform, k))
		if shapes.is_empty():
			var bx: AABB = e["box"]
			shapes.append(_shape(bx.size.max(Vector3.ONE * 0.05), at * Transform3D(Basis(), bx.get_center()), k))
		e["broken"] = true
		Smash._hide(e)
		for col in e["cols"]:
			if is_instance_valid(col):
				(col as CollisionObject3D).collision_layer = 0
				(col as CollisionObject3D).collision_mask = 0
				(col as Node).queue_free()
		if world != null and world.get("street") != null:
			world.street.smashed(j, vel * 0.12)
		var size: Vector3 = (e["box"] as AABB).size
		var m := clampf(size.x * size.y * size.z * float(HEAVY[e["made"]]) * 0.25, 20.0, 9000.0)
		var c: Vector3 = at * (e["box"] as AABB).get_center()
		parts.append({"e": e, "model": model, "shapes": shapes, "mass": m, "at": c})
		sum += m
		mid += c * m
	left = parts.size()
	collision_layer = 16
	collision_mask = 1 | 2 | 16
	mass = clampf(sum, 60.0, 30000.0)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = mid / sum
	linear_damp = 0.02
	angular_damp = 0.05
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.02
	physics_material_override = pm
	contact_monitor = true
	max_contacts_reported = 16
	can_sleep = false
	parent.add_child(self)
	Art.smooth(self)
	# over it goes: mostly towards where the leg was taken from
	var push := Vector3(vel.x, 0, vel.z)
	push = push.normalized() if push.length() > 0.3 else Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
	push = push.rotated(Vector3.UP, rng.randf_range(-0.5, 0.5)) * (-1.0 if rng.randf() < 0.65 else 1.0)
	var tall := clampf(up.size.y / maxf(minf(up.size.x, up.size.z), 1.0), 0.0, 3.0)
	var lean := rng.randf_range(0.10, 0.20) * (0.5 + tall)
	angular_velocity = Vector3.UP.cross(push) * lean + Vector3(0, rng.randf_range(-0.08, 0.08), 0)
	linear_velocity = push * lean * up.size.y * 0.35 + Vector3(0, -0.4, 0)
	_v = linear_velocity
	_w = angular_velocity
	if parts.size() > 2 and world != null and world.get("sfx") != null:
		world.sfx.play_at("crash", up.get_center(), 5.0, 0.42)
	Fx.dust(parent, up.get_center() - Vector3(0, up.size.y * 0.5, 0), clampf(up.size.length() * 0.25, 1.0, 3.2), Color(0.8, 0.77, 0.7))
	Smash._keep(self)


func _shape(size: Vector3, at: Transform3D, k: int) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (size * 0.97).max(Vector3.ONE * 0.05)
	cs.shape = sh
	cs.transform = at.orthonormalized()
	cs.set_meta("part", k)
	add_child(cs)
	return cs


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var com := state.transform.origin + state.center_of_mass
	for i in state.get_contact_count():
		var p := state.get_contact_local_position(i)
		var n := state.get_contact_local_normal(i)
		var hard := absf((_v + _w.cross(p - com)).dot(n))
		if hard < 0.9:
			continue
		var s := state.get_contact_local_shape(i)
		if not _hits.has(s) or float(_hits[s][1]) < hard:
			_hits[s] = [p, hard, state.get_contact_collider_object(i), _v, _w]
	_v = state.linear_velocity
	_w = state.angular_velocity


func _physics_process(delta: float) -> void:
	_age += delta
	if not _hits.is_empty():
		var hits := _hits
		_hits = {}
		var soft := 0.0
		var was := Vector3.ZERO
		var turn := Vector3.ZERO
		for s in hits:
			var h: Array = hits[s]
			var cs = shape_owner_get_owner(shape_find_owner(s)) if s < _shapes() else null
			if cs == null or not is_instance_valid(cs) or not cs.has_meta("part"):
				continue
			was = h[3]
			turn = h[4]
			var gave := false
			if is_instance_valid(h[2]):
				gave = _strike(h[2], h[0], h[1], was)
			if crush(int(cs.get_meta("part")), h[0], h[1], was + turn.cross((h[0] as Vector3) - global_position)) or gave:
				soft = maxf(soft, 0.72)
		if soft > 0.0 and left > 0:
			# (what gave way didn't stop the rest of it)
			linear_velocity = linear_velocity.lerp(was, soft)
			angular_velocity = angular_velocity.lerp(turn, soft)
			_v = linear_velocity
			_w = angular_velocity
	_still = _still + delta if linear_velocity.length() < 0.25 and angular_velocity.length() < 0.2 else 0.0
	if _still > 1.2 or _age > 16.0 or left == 0:
		contact_monitor = false
		can_sleep = true
		set_physics_process(false)
		if left == 0:
			queue_free()


func _shapes() -> int:
	var n := 0
	for o in get_shape_owners():
		n += shape_owner_get_shape_count(o)
	return n


## It comes down on something: says whether that gave way.
func _strike(on: Object, p: Vector3, hard: float, vel: Vector3) -> bool:
	if not on is CollisionObject3D or world == null:
		return false
	var idx := Smash.whose(on)
	if idx >= 0:
		# (tons of concrete needn't be fast)
		var spec := Smash.spec_of(Smash.items[idx])
		var need := minf(float(spec[1]) * 0.7, 6.0) * clampf(3.0 * float(spec[2]) / mass, 0.2, 1.0)
		if hard > need and mass > float(spec[2]) * 0.3:
			Smash.smash(world, idx, vel * 0.5)
			return true
		return false
	if on.has_meta("building") and hard > 3.0 and world.get("shells") != null and world.multiplayer.is_server():
		var bi := int(on.get_meta("building"))
		if not _hurt.has(bi) or p.distance_to(_hurt[bi]) > 3.0:
			_hurt[bi] = p
			world.shells.blast(p, clampf(1.4 + mass * 0.0002, 1.4, 3.2), 5.0, bi)
	return false


## Part `k` was hit at `p`, this hard (m/s): does it break? Then it's rubble, and the rest goes on.
func crush(k: int, p: Vector3, hard: float, vel: Vector3) -> bool:
	if parts[k] == null:
		return false
	var part: Dictionary = parts[k]
	var e: Dictionary = part["e"]
	var made: String = e["made"]
	var box: AABB = e["box"]
	var size := box.size
	var big := clampf(size.length() / 8.0, 0.0, 1.0)
	if hard < float(TOUGH[made]) * lerpf(1.25, 0.75, big):
		return false
	var model: Node3D = part["model"]
	var parent := get_parent()
	var xf := model.global_transform.orthonormalized()
	var cells := Vector3i(clampi(roundi(size.x / 2.4), 1, 3), clampi(roundi(size.y / 2.4), 1, 2), clampi(roundi(size.z / 2.4), 1, 3))
	if cells.x * cells.y * cells.z == 1 and size.length() > 1.6:
		cells[size.max_axis_index()] = 2
	if made == "glass":
		Fx.shards(parent, xf * box.get_center(), [Color("#DDF2FF"), Color("#FFFFFF"), Color("#BFE3F5")], 18, 0.09, 4.0, true)
	if not Solids.busy(cells.x * cells.y * cells.z):
		Fx.fracture(parent, model, xf, box, cells, vel * 0.7, 1.4, 22.0)
	Fx.dust(parent, Vector3(p.x, p.y + 0.3, p.z), lerpf(1.0, 3.0, big), Color(0.82, 0.79, 0.72))
	if _age - _said > 0.09:
		_said = _age
		Smash._noise(world, parent, e, Smash._colors(model), p, vel * 0.3)
	for cs in part["shapes"]:
		cs.disabled = true
		cs.queue_free()
	model.queue_free()
	parts[k] = null
	left -= 1
	# (it weighs less now, and hangs differently)
	var sum := 0.0
	var mid := Vector3.ZERO
	for q in parts:
		if q != null:
			sum += float(q["mass"])
			mid += (q["at"] as Vector3) * float(q["mass"])
	if sum > 0.0:
		mass = clampf(sum, 60.0, 30000.0)
		center_of_mass = mid / sum
	if world != null and world.get("anchors") != null and world.anchors.get("people") != null:
		world.anchors["people"].crushed(xf * box, vel)
	return true
