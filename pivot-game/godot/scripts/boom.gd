## Fire and explosions. A car that has taken too much steams, then smokes, then burns; a few
## seconds of that and it goes up, and whatever stands round it goes with it: windows, walls,
## lamp posts, people, the car next to it (which had enough already...). The host keeps the
## count and says when; everybody sees the same.
## What burns goes by a short name: "v3" is vehicle 3 of the fleet, "s1012" body 1012 of the street
## (street.gd), "" nothing in particular (a petrol pump).
extends Node3D

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Smash = preload("res://scripts/smash.gd")
const Cars = preload("res://scripts/cars.gd")
const CarBody = preload("res://scripts/car_body.gd")
const Planes = preload("res://scripts/planes.gd")

## What it takes till it steams, smokes and burns.
const LIMITS := {"street": [10.0, 18.0, 27.0], "car": [12.0, 24.0, 38.0], "truck": [40.0, 80.0, 130.0], "plane": [16.0, 30.0, 44.0]}
const REACH := 9.0            # metres: how far an ordinary car's explosion throws things
const MAX_MARKS := 14

var world
var _on := {}                 # what's burning: name -> {"stage", "fx", "t"}
var _roofs := {}              # host: name -> how long it has lain on its roof
var _tick := 0
var _later: Array = []        # host: what a blast still has to do to the houses round it
var _marks: Array = []
static var _puff: Shader
static var _mats := {}
static var _procs := {}
static var _quad: QuadMesh
static var _streak: BoxMesh


func clear() -> void:
	_on.clear()
	_roofs.clear()
	_marks.clear()
	_later.clear()
	for ch in get_children():
		ch.queue_free()


## The thing itself (null: it's gone).
func thing(key: String) -> Node3D:
	if key.begins_with("v"):
		return world._vehicle_at(int(key.substr(1)))
	if key.begins_with("s"):
		return world.street.body_no(int(key.substr(1)))
	return null


func stage_of(key: String) -> int:
	return int(_on[key]["stage"]) if _on.has(key) else 0


# ---------------------------------------------------------------- the host keeps count

## Host: `key` has taken `sum` in all by now.
func hurt(key: String, sum: float) -> void:
	if not multiplayer.is_server():
		return
	var n = thing(key)
	if n == null or n.burnt:
		return
	var lim: Array = LIMITS.get("street" if key.begins_with("s") else n.kind, [])
	if lim.is_empty():
		return
	var k := 0.85 + 0.3 * fposmod(hash(key) * 0.01, 1.0)     # (some are tougher)
	if key.begins_with("s") and n.kind.begins_with("air_"):
		lim = LIMITS["plane"]
	if n.get("tough") != null:
		k *= float(n.tough)
	var st := 0
	for i in 3:
		if sum > float(lim[i]) * k:
			st = i + 1
	if st > stage_of(key):
		light(key, st)


## Host: `key` burns this much from now on (3: it's going to go up, in so many seconds).
func light(key: String, stage: int, secs := -1.0) -> void:
	world._event_all("burn", [key, stage])
	if stage >= 3 and _on.has(key):
		_on[key]["t"] = secs if secs >= 0.0 else randf_range(6.0, 9.0)


## Host: whatever burns on `key` is out (it's in the sea).
func drench(key: String) -> void:
	if _on.has(key):
		_on[key].erase("t")
		world._event_all("douse", [key])


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "boom tick", 6.0)


func _do_physics_process(delta: float) -> void:
	if world == null or not multiplayer.is_server():
		return
	_tick += 1
	if not _later.is_empty() and _tick % 2 == 0:
		(_later.pop_front() as Callable).call()
	for key in _on.keys():
		var e: Dictionary = _on[key]
		if not e.has("t"):
			continue
		e["t"] = float(e["t"]) - delta
		if float(e["t"]) <= 0.0:
			e.erase("t")
			var n = thing(key)
			if n != null and not n.burnt:
				set_off(key, n.global_transform * Vector3(0, maxf(0.6, n.center_of_mass.y * 0.7), 0), size_of(n))
	if _tick % 30 == 0:
		_on_their_roofs()


## How big a bang it makes.
static func size_of(n) -> float:
	if n.get("kind") == "truck":
		return 1.35
	return clampf(0.9 + sqrt(float(n.mass) / 1000.0) * 0.27, 1.0, 2.5) if n.is_in_group("planes") else 1.0


## Host: a car that lies on its roof for a while catches fire. Everybody knows that.
func _on_their_roofs() -> void:
	var list := {}
	for i in range(1, world.vehicles.size()):
		var v = world.vehicles[i]
		if v != null and v.kind == "car":
			list["v%d" % i] = v
	for b in get_tree().get_nodes_in_group("cars_moved"):
		if b is CarBody and b.no >= 0:
			list["s%d" % b.no] = b
	for key in list:
		var n = list[key]
		if n.burnt or stage_of(key) >= 3 or n.global_basis.y.y > -0.2:
			_roofs.erase(key)
			continue
		_roofs[key] = float(_roofs.get(key, 0.0)) + 0.5
		if float(_roofs[key]) > 5.0 + fposmod(hash(key) * 0.013, 4.0):
			_roofs.erase(key)
			light(key, 3)


## Host: up it goes. (Everything it does to things only the host moves is done here.)
func set_off(key: String, at: Vector3, size: float) -> void:
	var seed := randi()
	var n = thing(key)
	# whoever's in it is out of it
	if key.begins_with("v") and n != null:
		var vi := int(key.substr(1))
		for k in n.seats.size():
			var id: int = n.seats[k]
			if id < 0 and world.police != null:
				world.police.blown(vi, k)      # (an officer)
			if id <= 0:
				continue
			var side := -1.0 if (n.door_spots[k] as Vector3).x < 0.0 else 1.0
			var out: Vector3 = n.global_transform * Vector3(side * (n.hull_e.x + 1.1), 0.0, (n.door_spots[k] as Vector3).z)
			out.y = maxf(out.y, n.global_position.y) + 0.8
			world._event_all("seat", [id, -1, vi])
			world._event_to(id, "teleport", [out, world.players[id].yaw if world.players.has(id) else 0.0])
			world._event_to(id, "bonk", [(n.global_basis.x * side * 7.0) + Vector3(0, 4.5, 0), 2.6])
			world._event_all("soot", [id])
		n.throttle = 0.0
		n.steer_input = 0.0
	world._event_all("boom", [key, at, size, seed])
	var r := REACH * size
	for id in world.players:
		var p = world.players[id]
		if p.seat >= 0:
			continue
		var d: Vector3 = p.global_position + Vector3(0, 0.9, 0) - at
		var k := 1.0 - d.length() / (r * 1.15)
		if k > 0.0 and not (key.begins_with("v") and k > 0.8 and p.stunned):
			d.y = 0.0
			world._event_to(id, "bonk", [d.normalized() * (3.0 + 9.0 * k) + Vector3(0, 1.0 + 3.5 * k, 0), 0.8 + 1.8 * k])
			if k > 0.45:
				world._event_all("soot", [id])
				for more in 2:
					world.parts.hit(id, d.normalized() * 12.0 * k, k)
	for it in world.items:
		if not is_instance_valid(it) or it.freeze:
			continue
		var d: Vector3 = it.global_position - at
		var k := 1.0 - d.length() / r
		if k > 0.0:
			it.sleeping = false
			it.linear_velocity += (d.normalized() + Vector3(0, 0.5, 0)) * lerpf(2.0, 13.0, k) * clampf(30.0 / it.mass, 0.35, 1.0)
	for i in world.vehicles.size():
		var v = world.vehicles[i]
		if v == null or v == n or v.kind == "ship":
			continue
		var near: Vector3 = v.global_transform * v.into_hull(v.global_transform.affine_inverse() * at)
		var d := near - at
		var k := 1.0 - d.length() / r
		if k <= 0.05 or v.mass > 9000.0:
			continue
		var dir: Vector3 = (v.global_transform * v.hull_c - at)
		dir.y = 0.0
		dir = dir.normalized()
		var dv := lerpf(1.0, 9.0, k) * clampf(1500.0 / v.mass, 0.4, 1.2)
		v.linear_velocity += dir * dv + Vector3(0, dv * 0.35, 0)
		v.angular_velocity += dir.cross(Vector3.UP) * -dv * 0.12
		v._forget_speed()
		world._truck_dent(3.0 + 12.0 * k, dir, near, v)
		v.hurt += 34.0 * k * k
		hurt("v%d" % i, v.hurt)
	if world.anchors.has("air"):
		world.anchors["air"].blast(at, r)
	if world.anchors.has("woods"):
		world.anchors["woods"].blast(at, r)
	var tr = world.anchors.get("traffic")
	if tr != null:
		for car in tr.cars.duplicate():
			var body: Node3D = car.body
			var d: Vector3 = body.global_position - at
			var k := 1.0 - (d.length() - 1.6) / r
			if k <= 0.12 or absf(d.y) > 4.0:
				continue
			d.y = 0.0
			var dir := d.normalized()
			var spec: Dictionary = Cars.KINDS[car.kind]
			var hit: Vector3 = body.global_position - dir * minf(float(spec["w"]) * 0.5, d.length()) + Vector3(0, 0.6, 0)
			var dv := lerpf(2.0, 11.0, clampf(k, 0.0, 1.0))
			world.wreck_traffic(car.id, body.global_transform, dir * dv * 0.8 + Vector3(0, dv * 0.4, 0), dir.cross(Vector3.UP) * -dv * randf_range(0.1, 0.3) + Vector3(0, randf_range(-1, 1), 0),
				hit, dir, dv + 2.0, randi())
	for e in _in_ball(at, r):
		# (the street's cars: everybody's own are pushed by go(); how much they've had is ours to know)
		if e[0] is CarBody and e[0].no >= 0 and e[0] != n:
			e[0].damage += 30.0 * e[1] * e[1]
			hurt("s%d" % e[0].no, e[0].damage)
	for idx in Smash.within(at, r * 0.72):
		var pos: Vector3 = Smash.items[idx]["pos"]
		var d := pos - at
		d.y = 0.0
		Smash.smash(world, idx, d.normalized() * lerpf(6.0, 15.0, 1.0 - d.length() / r))
	if world.shells != null:
		# (one floor of a house at a time: opening one takes a moment)
		var walls: Array = world.shells.floors(Vector2(at.x, at.z), r * 1.25, at.y - r, at.y + r)
		walls.sort_custom(func(a, b): return a[1] < b[1])
		for e in walls:
			# (much the same hole from right against the wall as from the kerb; none from across the road)
			var hole := minf(float(e[1]) * 0.75 + 1.7, 6.2) * size
			if float(e[1]) < hole:
				_later.append(func() -> void: world.shells.blast(at, hole, 9.0, e[0], true))
			_later.append(func() -> void: world.shells.shatter(e[0], at, r * 1.25))


## What the physics has within `r` of `at`: [[body, how close (0..1)], ...].
func _in_ball(at: Vector3, r: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	q.shape = ball
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = 1 | 2 | 16 | 64
	var out: Array = []
	var seen := {}
	for h in get_world_3d().direct_space_state.intersect_shape(q, 96):
		var b = h["collider"]
		if b is RigidBody3D and not seen.has(b):
			seen[b] = true
			out.append([b, clampf(1.0 - (b as Node3D).global_position.distance_to(at) / r, 0.03, 1.0)])
	return out


# ---------------------------------------------------------------- what everybody sees

## `key` steams (1), smokes (2) or burns (3).
func burn(key: String, stage: int) -> void:
	var n = thing(key)
	if n == null:
		return
	var e: Dictionary = _on.get(key, {"stage": 0})
	if int(e["stage"]) >= stage:
		return
	if e.has("fx") and is_instance_valid(e["fx"]):
		_let_go(e["fx"])
	e["stage"] = stage
	e["fx"] = _smoulder(n, stage)
	_on[key] = e
	if stage >= 2 and multiplayer.is_server():
		_call_for_help(key, n.global_position)
	if stage >= 3 and n is CarBody:
		n.alarm = 0.0
		var ppl = world.anchors.get("people")
		if ppl != null:
			ppl.scare(n.global_position, 16.0, 9.0)


## Host: "Fire!"
func _call_for_help(key: String, at: Vector3) -> void:
	var tr = world.anchors.get("traffic")
	if tr != null:
		tr.rescue.wanted("truck_fire", at, "hose", key, 3.0)


## Where under the skin it burns: [where, how much room there is].
func _hearth(n: Node3D) -> Array:
	var k: String = n.get("car_kind") if n.get("car_kind") != null else n.get("plane_kind") if n.get("plane_kind") != null else n.get("kind")
	if Planes.has(k):
		# (an engine; the bigger it is, the bigger the fire)
		var b: Dictionary = Planes.notes(k)
		var pr: Array = b.get("props", [])
		var big := clampf(float(b["l"]) * 0.06, 0.5, 1.5)
		if not pr.is_empty():
			return [Vector3(pr[0][1], float(pr[0][2]) + 0.1, float(pr[0][3]) + 0.9), big]
		if b.has("burner"):
			return [Vector3(0, 2.4, 0), 0.7]
		return [Vector3(0, 2.4, 1.2), 0.6]
	if Cars.KINDS.has(k):
		var spec: Dictionary = Cars.KINDS[k]
		return [Vector3(0, float(spec["body"]) - 0.12, -float(spec["l"]) * 0.5 + 0.75), 0.45]
	return [Vector3(0, 1.5, -4.0), 0.6]


func _smoulder(n: Node3D, stage: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Smoulder"
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.add_child(root)
	var h := _hearth(n)
	root.position = h[0]
	match stage:
		1:
			_emit(root, "steam", 12, 2.4, h[1] * 0.6)
		2:
			_emit(root, "smoke", 18, 3.2, h[1] * 0.7)
		_:
			_emit(root, "flame", 26, 0.75, h[1])
			_emit(root, "smoke", 24, 3.6, h[1])
			_glow(root, 2.6, 8.0)
			_crackle(root)
	return root


## It stops, but what's in the air stays there till it's gone.
func _let_go(root: Node3D) -> void:
	if root.has_meta("tween"):
		(root.get_meta("tween") as Tween).kill()
	for p in root.get_children():
		if p is GPUParticles3D:
			p.emitting = false
		elif p is OmniLight3D or p is AudioStreamPlayer3D:
			p.queue_free()
	var w: WeakRef = weakref(root)
	get_tree().create_timer(5.0).timeout.connect(func() -> void:
		if w.get_ref() != null:
			w.get_ref().queue_free())


func _glow(root: Node3D, power: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.52, 0.18)
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.position = Vector3(0, 0.7, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	root.add_child(l)
	var tw := l.create_tween().set_loops()
	for i in 7:
		tw.tween_property(l, "light_energy", power * randf_range(0.6, 1.25), randf_range(0.05, 0.13))
	return l


func _crackle(root: Node3D) -> void:
	if world.sfx == null:
		return
	var s = world.sfx.stream("fire")
	if s == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = s
	a.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	a.unit_size = 6.0
	a.max_distance = 55.0
	a.volume_db = 0.0
	root.add_child(a)
	a.play(randf() * 2.0)
	a.finished.connect(a.play)


## Boom.
func go(key: String, at: Vector3, size: float, seed: int, late := false) -> void:
	var n = thing(key)
	if _on.has(key) and key != "":
		if _on[key].has("fx") and is_instance_valid(_on[key]["fx"]):
			_let_go(_on[key]["fx"])
		_on.erase(key)
	if n != null and n.has_method("burn_out"):
		n.burn_out(late, seed)
	if late:
		_mark(at, size, seed)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_fireball(at, size)
	_mark(at, size, seed)
	if n != null:
		_afterburn(n, size)
	var r := REACH * size
	# everybody's own loose things: rubble, bins, bits of cars, whoever's lying about
	for e in _in_ball(at, r):
		var b: RigidBody3D = e[0]
		if b == n or b.freeze or b.is_in_group("items") or b.is_in_group("truck") or b.collision_layer & 2 != 0:
			continue
		var k: float = e[1]
		var d := b.global_position - at
		var dir := (d.normalized() + Vector3(0, 0.45, 0)).normalized()
		var dv := lerpf(1.5, 15.0, k) * clampf(60.0 / b.mass, 0.0, 1.0) + lerpf(0.5, 7.5, k) * clampf(1400.0 / b.mass, 0.0, 1.0) * (1.0 if b.mass >= 60.0 else 0.0)
		b.sleeping = false
		if b is CarBody:
			var side := Vector3(d.x, 0, d.z).normalized()
			b.hit(b.global_position - side * 0.9 + Vector3(0, 0.6, 0), side * dv, 2.0 + 10.0 * k, seed + b.no)
			b.shove(b.linear_velocity + dir * dv, b.angular_velocity + side.cross(Vector3.UP) * -dv * 0.22)
		else:
			b.linear_velocity += dir * dv
			b.angular_velocity += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * dv * 0.5
	if n is CarBody:
		n.shove(n.linear_velocity + Vector3(rng.randf_range(-1, 1), rng.randf_range(5.0, 7.0), rng.randf_range(-1, 1)), Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(-0.8, 0.8), rng.randf_range(-2.8, 2.8)))
	elif n != null and n.is_host:
		var light := clampf(1500.0 / n.mass, 0.5, 1.0)
		n.linear_velocity += Vector3(rng.randf_range(-1, 1), rng.randf_range(4.5, 6.0) * light, rng.randf_range(-1, 1))
		n.angular_velocity += Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.6, 0.6), rng.randf_range(-2.2, 2.2)) * light
		n._forget_speed()
	var ppl = world.anchors.get("people")
	if ppl != null:
		ppl.blast(at, r, seed)
	get_tree().call_group("flocks", "scare_from", at)
	var herds = world.anchors.get("herds")
	if herds != null:
		herds.blast(at, r)
	var me = world.local_player()
	var ear: Vector3 = me.global_position if me != null else at
	var away := ear.distance_to(at)
	world._shake = maxf(world._shake, clampf(1.5 - away / 34.0, 0.0, 1.2))
	if world.sfx != null:
		world.sfx.play_at("boom", at, 12.0, rng.randf_range(0.88, 1.08))
		world.sfx.play_at("crash", at, 6.0, 0.5)
	# every alarm in the street
	for b in get_tree().get_nodes_in_group("parked_cars"):
		var d: float = (b as Node3D).global_position.distance_to(at)
		if d < 30.0 and d > r and not b.burnt and hash(b.no + seed) % 3 != 0:
			b.alarm = maxf(b.alarm, 5.0 + (hash(b.no) % 40) * 0.1)
			b.sleeping = false
			b.set_physics_process(true)
	if multiplayer.is_server():
		world.on_boom(key, at)


func _fireball(at: Vector3, size: float) -> void:
	var root := Node3D.new()
	root.name = "Fireball"
	add_child(root)
	root.global_position = at
	var few: float = [0.45, 0.7, 1.0, 1.0][Net.gfx]
	_burst(root, "blast", int(26 * few), 1.5, size, Vector3.ZERO)
	_burst(root, "pillar", int(26 * few), 5.5, size, Vector3(0, 0.4, 0), 0.75)
	_burst(root, "ring", int(30 * few), 1.9, size, Vector3(0, -0.35, 0))
	_sparks(root, int(46 * few), size)
	# the flash, and the glow of the fire
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = 26.0 * size
	l.omni_range = 30.0 * size
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	l.position = Vector3(0, 1.8, 0)
	root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 6.0 * size, 0.12)
	tw.parallel().tween_property(l, "light_color", Color(1.0, 0.46, 0.14), 0.25)
	tw.tween_property(l, "light_energy", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# the front of the blast
	var s := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 48
	ball.rings = 24
	s.mesh = ball
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shock.gdshader")
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(s)
	var t2 := s.create_tween().set_parallel()
	t2.tween_property(s, "scale", Vector3.ONE * 26.0 * size, 0.32).from(Vector3.ONE * 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t2.tween_method(func(k: float) -> void: m.set_shader_parameter("fade", k), 0.45, 0.0, 0.3)
	t2.chain().tween_callback(s.queue_free)
	Fx.shards(self, at, [Color("#1B1B1D"), Color("#2C2A29"), Color("#55585E"), Color("#3A2A20")], 22, 0.09, 9.0 * size)
	get_tree().create_timer(8.0).timeout.connect(root.queue_free)


## What's left burns for a while yet, less and less.
func _afterburn(n: Node3D, size: float) -> void:
	var root := Node3D.new()
	root.name = "Afterburn"
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.add_child(root)
	root.position = Vector3(0, 0.75, 0)
	var fl := _emit(root, "flame", 34, 0.85, 0.9 * size)
	var sm := _emit(root, "smoke", 26, 4.2, 0.8 * size)
	var l := _glow(root, 3.2, 10.0)
	_crackle(root)
	var w: WeakRef = weakref(root)
	var tw := root.create_tween()
	root.set_meta("tween", tw)
	tw.tween_interval(34.0)          # (unless the fire brigade gets there first: rescue.gd)
	tw.tween_property(fl, "amount_ratio", 0.15, 13.0)
	tw.parallel().tween_property(sm, "amount_ratio", 0.45, 13.0)
	tw.tween_callback(func() -> void:
		fl.emitting = false
		l.queue_free())
	tw.tween_property(sm, "amount_ratio", 0.1, 14.0)
	tw.tween_callback(func() -> void:
		if w.get_ref() != null:
			_let_go(w.get_ref()))


# ---------------------------------------------------------------- the puffs

## Each kind of puff: [heat, how fast it cools, density, raggedness, colour from, colour to, opaque when,
## [least speed, most], spread, upward pull, drag, [smallest, largest], [size when born, when gone]].
const PUFFS := {
	"steam": [0.0, 1.0, 0.55, 0.9, Color(0.93, 0.95, 0.97), Color(1, 1, 1), 0.12, [0.5, 1.1], 14.0, 0.7, 0.4, [0.7, 1.1], [0.35, 1.7]],
	"smoke": [0.0, 1.0, 0.85, 0.85, Color(0.075, 0.07, 0.068), Color(0.3, 0.29, 0.28), 0.1, [0.8, 1.6], 12.0, 1.5, 0.35, [0.8, 1.35], [0.45, 2.7]],
	"flame": [1.5, 1.25, 0.95, 0.95, Color(0.1, 0.085, 0.075), Color(0.08, 0.07, 0.065), 0.06, [0.4, 1.3], 20.0, 3.6, 0.5, [0.55, 1.05], [0.75, 0.5]],
	"blast": [1.75, 1.9, 1.0, 0.75, Color(0.11, 0.095, 0.085), Color(0.16, 0.15, 0.145), 0.0, [3.0, 13.0], 85.0, 2.2, 7.5, [1.7, 3.1], [0.55, 1.75]],
	"pillar": [1.1, 9.0, 0.9, 0.85, Color(0.085, 0.08, 0.077), Color(0.36, 0.35, 0.34), 0.03, [2.2, 6.0], 16.0, 1.4, 0.9, [1.5, 2.6], [0.6, 3.0]],
	"ring": [0.0, 1.0, 0.5, 0.85, Color(0.56, 0.5, 0.43), Color(0.7, 0.66, 0.6), 0.02, [8.0, 15.0], 90.0, 0.3, 6.5, [1.0, 1.7], [0.45, 2.3]],
	"trail": [0.0, 1.0, 0.9, 0.9, Color(0.96, 0.97, 1.0), Color(1, 1, 1), 0.01, [0.05, 0.5], 180.0, 0.12, 0.2, [1.0, 1.5], [0.55, 3.4]],
	"fumes": [0.0, 1.0, 0.34, 0.9, Color(0.34, 0.33, 0.33), Color(0.66, 0.66, 0.67), 0.05, [0.7, 1.7], 13.0, 0.55, 1.1, [0.34, 0.6], [0.4, 2.6]],
	"stove": [0.0, 1.0, 0.42, 0.95, Color(0.62, 0.62, 0.64), Color(0.86, 0.87, 0.9), 0.06, [0.4, 0.8], 8.0, 0.42, 0.3, [0.42, 0.7], [0.4, 2.8]],
	"chuff": [0.0, 1.0, 0.8, 0.9, Color(0.86, 0.87, 0.89), Color(1, 1, 1), 0.04, [2.4, 4.6], 9.0, 0.8, 1.2, [0.7, 1.2], [0.45, 3.2]],
	"wash": [0.0, 1.0, 0.4, 0.9, Color(0.72, 0.67, 0.58), Color(0.8, 0.77, 0.7), 0.12, [7.0, 13.0], 90.0, 0.5, 5.0, [1.1, 1.9], [0.4, 2.2]],
}


## Smoke that stays where it was made, behind something quick (`on`, at `at` on it).
func trail(on: Node3D, at: Vector3, n := 110, life := 5.5, size := 1.0) -> GPUParticles3D:
	var few: float = [0.5, 0.75, 1.0, 1.0][Net.gfx]
	var p := _puffs("trail", int(n * few), life, size, 0.12)
	p.position = at
	p.interpolate = true
	p.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 420))
	p.emitting = false
	on.add_child(p)
	return p


## What comes out of a pipe or a chimney of something that moves: "fumes", "stove" or "chuff".
func plume(kind: String, on: Node3D, at: Vector3, n := 24, life := 1.7, size := 1.0) -> GPUParticles3D:
	var few: float = [0.5, 0.75, 1.0, 1.0][Net.gfx]
	var p := _puffs(kind, int(n * few), life, size, 0.05 * size)
	p.position = at
	p.interpolate = true
	p.visibility_aabb = AABB(Vector3(-24, -6, -24), Vector3(48, 40, 60))
	p.visibility_range_end = 60.0 + 90.0 * size
	p.emitting = false
	on.add_child(p)
	return p


## What a rotor blows out from under it.
func wash(on: Node3D) -> GPUParticles3D:
	var p := _puffs("wash", int(46 * [0.4, 0.7, 1.0, 1.0][Net.gfx]), 1.5, 1.0, 2.4)
	p.top_level = true
	p.emitting = false
	p.visibility_range_end = 160.0
	on.add_child(p)
	return p


static func _look_of(kind: String) -> ShaderMaterial:
	if not _mats.has(kind):
		if _puff == null:
			_puff = load("res://shaders/puff.gdshader")
		var s: Array = PUFFS[kind]
		var m := ShaderMaterial.new()
		m.shader = _puff
		m.set_shader_parameter("lumps", load("res://assets/textures/puff.png"))
		m.set_shader_parameter("heat", s[0])
		m.set_shader_parameter("cool", s[1])
		m.set_shader_parameter("dense", s[2])
		m.set_shader_parameter("fray", s[3])
		_mats[kind] = m
	return _mats[kind]


## How they fly (the same list of features for all of them, so that it's one program for the card).
static func _way_of(kind: String, size: float, wide: float) -> ParticleProcessMaterial:
	var key := "%s %.2f %.2f" % [kind, size, wide]
	if _procs.has(key):
		return _procs[key]
	var s: Array = PUFFS[kind]
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = wide
	p.direction = Vector3.UP
	p.spread = s[8]
	p.flatness = 0.93 if kind in ["ring", "wash"] else 0.0
	if kind in ["ring", "wash"]:
		p.direction = Vector3(1, 0.05, 0)
		p.spread = 180.0
	p.initial_velocity_min = float(s[7][0]) * sqrt(size)
	p.initial_velocity_max = float(s[7][1]) * sqrt(size)
	p.gravity = Vector3(0.35, s[9], 0.15)
	p.damping_min = float(s[10]) * 0.8
	p.damping_max = float(s[10]) * 1.2
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -22.0
	p.angular_velocity_max = 22.0
	p.scale_min = float(s[11][0]) * size
	p.scale_max = float(s[11][1]) * size
	var c := Curve.new()
	c.max_value = 4.0
	c.add_point(Vector2(0, s[12][0]))
	c.add_point(Vector2(0.3, lerpf(s[12][0], s[12][1], 0.6)))
	c.add_point(Vector2(1, s[12][1]))
	var ct := CurveTexture.new()
	ct.curve = c
	p.scale_curve = ct
	var g := Gradient.new()
	var from: Color = s[4]
	var to: Color = s[5]
	var born: float = s[6]
	g.offsets = PackedFloat32Array([0.0, maxf(born, 0.001), 0.55, 1.0])
	g.colors = PackedColorArray([Color(from, 0.0 if born > 0.0 else 1.0), Color(from, 1.0), Color(from.lerp(to, 0.6), 0.62), Color(to, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	gt.use_hdr = false
	p.color_ramp = gt
	p.lifetime_randomness = 0.35
	_procs[key] = p
	return p


static func _puffs(kind: String, n: int, life: float, size: float, wide: float) -> GPUParticles3D:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	var p := GPUParticles3D.new()
	p.amount = maxi(n, 1)
	p.lifetime = life
	p.local_coords = false
	p.process_material = _way_of(kind, size, wide)
	p.draw_pass_1 = _quad
	p.material_override = _look_of(kind)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-14, -3, -14), Vector3(28, 26, 28))
	p.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	p.fixed_fps = 0 if Net.gfx > 0 else 30
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return p


## A steady stream of them.
func _emit(root: Node3D, kind: String, n: int, life: float, wide: float) -> GPUParticles3D:
	var few: float = [0.5, 0.75, 1.0, 1.0][Net.gfx]
	var p := _puffs(kind, int(n * few), life, 1.0, wide)
	p.visibility_range_end = 220.0
	root.add_child(p)
	p.emitting = true
	return p


## One lot of them, all at once (`spill`: over how much of their life they start).
func _burst(root: Node3D, kind: String, n: int, life: float, size: float, at: Vector3, spill := 0.0) -> void:
	var p := _puffs(kind, n, life, size, (0.5 if kind != "pillar" else 0.7) * size)
	p.one_shot = true
	p.explosiveness = 1.0 - spill * 0.45
	p.position = at
	root.add_child(p)
	p.emitting = true


## Glowing bits on their way out, each drawing a streak.
func _sparks(root: Node3D, n: int, size: float) -> void:
	if _streak == null:
		_streak = BoxMesh.new()
		_streak.size = Vector3(0.035, 0.75, 0.035)
	var p := GPUParticles3D.new()
	p.amount = maxi(n, 1)
	p.lifetime = 1.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	var key := "sparks %.2f" % size
	if not _procs.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.4
		pm.particle_flag_align_y = true
		pm.direction = Vector3.UP
		pm.spread = 80.0
		pm.initial_velocity_min = 8.0 * sqrt(size)
		pm.initial_velocity_max = 24.0 * sqrt(size)
		pm.gravity = Vector3(0, -13.0, 0)
		pm.damping_min = 1.5
		pm.damping_max = 4.0
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		var c := Curve.new()
		c.add_point(Vector2(0, 1))
		c.add_point(Vector2(1, 0))
		var ct := CurveTexture.new()
		ct.curve = c
		pm.scale_curve = ct
		pm.lifetime_randomness = 0.6
		_procs[key] = pm
	p.process_material = _procs[key]
	p.draw_pass_1 = _streak
	if not _mats.has("spark"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.62, 0.2)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.12)
		m.emission_energy_multiplier = 6.0
		_mats["spark"] = m
	p.material_override = _mats["spark"]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-30, -6, -30), Vector3(60, 40, 60))
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(p)
	p.emitting = true


static var _scorch: Texture2D

## The picture of a burnt spot (kept: it took a third of a second to fetch, right when the first car blew up).
static func scorch() -> Texture2D:
	if _scorch == null:
		_scorch = load("res://assets/textures/scorch.png")
	return _scorch


## The black star it leaves on the ground.
func _mark(at: Vector3, size: float, seed: int) -> void:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.5, 0), at - Vector3(0, 6.0, 0), 1)
	var skip: Array[RID] = []
	var hit := {}
	for i in 5:
		q.exclude = skip
		hit = get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not hit["collider"] is RigidBody3D:
			break
		skip.append(hit["rid"])
	if hit.is_empty():
		return
	var d := Decal.new()
	d.texture_albedo = scorch()
	d.size = Vector3(1, 0, 1) * lerpf(7.5, 9.5, fposmod(seed * 0.001, 1.0)) * size + Vector3(0, 1.1, 0)
	d.normal_fade = 0.55
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	d.distance_fade_enabled = true
	d.distance_fade_begin = 90.0
	d.distance_fade_length = 20.0
	add_child(d)
	d.global_position = hit["position"]
	d.rotation.y = fposmod(seed * 0.7, TAU)
	_marks.append(d)
	if _marks.size() > MAX_MARKS:
		var old = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## One of everything, out of sight, so that the card has compiled it all before the first one goes
## off (while the loading card's up).
func warm() -> void:
	await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_inside_tree():
		return
	var root := Node3D.new()
	add_child(root)
	root.global_position = cam.global_transform * Vector3(0, 0, -3.0)
	for k in PUFFS:
		_burst(root, k, 1, 0.3, 0.02, Vector3.ZERO)
	_sparks(root, 1, 0.02)
	var s := MeshInstance3D.new()
	s.mesh = SphereMesh.new()
	s.scale = Vector3.ONE * 0.02
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shock.gdshader")
	s.material_override = m
	root.add_child(s)
	get_tree().create_timer(1.0).timeout.connect(root.queue_free)


## That one's gone for good (street.gd's tow()).
## The fire brigade's been: it's out.
func douse(key: String) -> void:
	var n = thing(key)
	if _on.has(key):
		if _on[key].has("fx") and is_instance_valid(_on[key]["fx"]):
			_let_go(_on[key]["fx"])
		_on.erase(key)
	if n == null:
		return
	for ch in n.get_children():
		if String(ch.name).begins_with("Afterburn"):
			_let_go(ch)
	if not multiplayer.is_server() or n.burnt:
		return
	# (and what it's been through is forgotten)
	var lim: Array = LIMITS.get("street" if key.begins_with("s") else n.kind, [])
	if lim.is_empty():
		return
	if key.begins_with("s"):
		n.damage = minf(n.damage, float(lim[0]) * 0.6)
	else:
		n.hurt = minf(n.hurt, float(lim[0]) * 0.6)


func forget(key: String) -> void:
	if _on.has(key):
		if _on[key].has("fx") and is_instance_valid(_on[key]["fx"]):
			_on[key]["fx"].queue_free()
		_on.erase(key)
	_roofs.erase(key)


# ---------------------------------------------------------------- good as new

## The movers' truck gets replaced (dispatch has a spare one; nobody asks where they come from).
func mend(vi: int, at: Vector3, yaw: float) -> void:
	var v = world._vehicle_at(vi)
	if v == null:
		return
	var key := "v%d" % vi
	if _on.has(key):
		if _on[key].has("fx") and is_instance_valid(_on[key]["fx"]):
			_on[key]["fx"].queue_free()
		_on.erase(key)
	for ch in v.get_children():
		if String(ch.name).begins_with("Afterburn") or String(ch.name).begins_with("Smoulder"):
			ch.queue_free()
	Fx.dust(self, v.global_position + Vector3(0, 1, 0), 3.0)
	v.mend()
	if v.is_host:
		v.place(at, yaw)
	Fx.dust(self, at + Vector3(0, 1, 0), 3.0)
	if world.sfx != null:
		world.sfx.play_at("ding", at + Vector3(0, 2, 0), 0.0, 0.8)
