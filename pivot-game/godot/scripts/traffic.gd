## City traffic: little cars driving loops around blocks, always turning right, so no two
## loops ever cross. Where a car is comes from the (synced) game clock, so every peer sees
## about the same traffic; a car that has to brake for something falls a bit behind.
## Cars are kinematic: they shove the truck, players and loose stuff out of the way
## (politely, after waiting and honking first).
extends Node3D

const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const CarBody = preload("res://scripts/car_body.gd")
const Fx = preload("res://scripts/fx.gd")
const Folk = preload("res://scripts/folk.gd")
const LANE := 3.4  # lane centre, from the block's curb
const SPEED := 7.0
const LOOK := 7.5  # how far ahead a car looks for things in its way

var world: Node
var bumps: Array = []  # [position, across-x?] of the speed bumps: cars hop over them
var cars: Array = []  # {id, body, model, kind, color, path:Array[Vector3], cum:Array[float], len, s0, lag, wait, honk_cd}
var _next_id := 0      # every peer numbers the cars the same way (the city is built the same everywhere)
var _by_id: Dictionary = {}


func add_loop(block: Rect2, count: int, rng: RandomNumberGenerator) -> void:
	var path := _rounded_rect(block)
	var cum: Array = [0.0]
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = cum[cum.size() - 1]
	for k in count:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = true
		body.collision_layer = 1
		body.collision_mask = 0
		var kind := Cars.pick(rng)
		Cars.shapes(body, kind)
		var col := Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()])
		var m := Cars.proxy(kind, col, true)
		body.add_child(m)
		add_child(body)
		cars.append({
			"id": _next_id, "color": col,
			"body": body, "model": m, "kind": kind, "wr": float(Cars.KINDS[kind]["wr"]), "path": path, "cum": cum, "len": total,
			"s0": total * (k + rng.randf_range(0.1, 0.6)) / count, "lag": 0.0, "wait": 0.0, "honk_cd": 0.0,
			"speed": SPEED * rng.randf_range(0.85, 1.1),
		})
		_by_id[_next_id] = cars[cars.size() - 1]
		_next_id += 1
		_place(cars[cars.size() - 1], 0.0)


# ---------------------------------------------------------------- who's at the wheel

const DRIVERS := {"ped_driver": 2.0, "ped_hair": 2.0, "ped_teacher": 2.0, "ped_doctor": 1.0, "ped_business": 2.0, "ped_lady": 2.0, "ped_office": 2.0,
	"ped_granny": 1.5, "ped_grandpa": 1.5, "ped_student": 1.5, "ped_punk": 1.0, "ped_mechanic": 1.0, "ped_farmer": 1.0, "ped_nun": 0.7, "ped_beach": 1.0,
	"ped_barista": 1.0, "ped_clerk": 1.0, "ped_mayor": 0.4, "ped_pilot": 0.4, "ped_fisher": 0.5, "ped_mime": 0.4, "ped_steward": 0.5, "ped_biker": 0.5}
const RIDERS := {"ped_girl": 2.0, "ped_kid": 1.0, "ped_granny": 1.0, "ped_grandpa": 1.0, "ped_lady": 1.0, "ped_student": 1.5, "ped_hair": 1.0, "ped_skater": 1.0}

## Everybody in car `id`: [kind, looks] of the driver and perhaps of a passenger; the same everywhere.
static func crew_of(id: int, car_kind: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 104729 + 71
	var out: Array = [["ped_driver" if car_kind == "car_taxi" else Folk.pick(DRIVERS, rng), rng.randi() & 0xFFFFF | 1]]
	if rng.randf() < 0.3:
		out.append([Folk.pick(RIDERS, rng), rng.randi() & 0xFFFFF | 1])
	return out


## They're only there while somebody's near enough to see them.
func _crew(car: Dictionary, near: bool) -> void:
	if near == car.has("who"):
		return
	if not near:
		for f in car["who"]:
			f.queue_free()
		car.erase("who")
		return
	var who: Array = []
	var crew := crew_of(car["id"], car["kind"])
	for i in crew.size():
		var f: Node3D = Folk.make(crew[i][0], crew[i][1])
		f.seat_at(Cars.seat(car["kind"], i), "drive" if i == 0 else "along", Cars.RIDER)
		f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		(car["body"] as Node3D).add_child(f)
		who.append(f)
	car["who"] = who


## The car's a wreck: whoever was in it is thrown out at once if it was bad, or climbs out in a
## moment, and has a word to say either way.
func _bail_out(id: int, kind: String, rb: RigidBody3D, who: Array, push: Vector3, rng: RandomNumberGenerator) -> void:
	var ppl = world.anchors.get("people")
	if ppl == null:
		return
	var crew := crew_of(id, kind)
	var line := rng.randi()
	for i in crew.size():
		var hard := push.length() > 13.0 and i == 0
		var wait := 0.05 if hard else rng.randf_range(1.3, 2.6)
		var f = who[i] if i < who.size() else null
		if f != null:
			f.act("scared")
			f.open_wide(wait + 0.5)
		var side := -1.0 if i == 0 else 1.0
		var fly := push * 0.7 + Vector3(0, 4.5, 0) if hard else Vector3.ZERO
		var body: WeakRef = weakref(rb)
		var fig: WeakRef = weakref(f)
		get_tree().create_timer(wait).timeout.connect(func() -> void:
			var b = body.get_ref()
			if b == null or world == null or not b.is_inside_tree():
				return
			if fig.get_ref() != null:
				fig.get_ref().queue_free()
			var spec: Dictionary = Cars.KINDS.get(kind, Cars.KINDS["car"])
			var at: Vector3 = b.global_transform * Vector3(side * (float(spec["w"]) * 0.5 + 0.5), 0.35, 0.0)
			at.y = maxf(at.y, b.global_position.y + 0.1)
			var out: Vector3 = fly if hard else (at - b.global_position).normalized() * 1.6 + Vector3(0, 1.2, 0)
			if hard:
				at = b.global_position + Vector3(0, 1.5, 0) + push.normalized() * 1.2
			ppl.throw_out(1000000 + id * 2 + i, crew[i][0], crew[i][1], Transform3D(Basis(Vector3.UP, b.global_rotation.y), at), out, "driver_crash" if i == 0 else "", line, world.truck))


# ---------------------------------------------------------------- online

## Host: what the guests have to know: [number, lag, braking?] of the cars that are braking or have
## lost time since the last call, and some of the others in turn (in case an update got lost).
func lags(turn: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in cars.size():
		var car: Dictionary = cars[i]
		var held: bool = car.get("held", false)
		var lag: float = car["lag"]
		if i % 24 != turn % 24 and held == car.get("told_held", false) and absf(lag - float(car.get("told", 0.0))) < 0.02:
			continue
		car["told"] = lag
		car["told_held"] = held
		out.append_array([float(car["id"]), lag, 1.0 if held else 0.0])
		if out.size() >= 180:
			break
	return out


## Host: somebody joined: every car again.
func tell_all() -> void:
	for car in cars:
		car["told"] = -1000.0


## Guest: the host's numbers.
func take_lags(a: PackedFloat32Array) -> void:
	for k in range(0, a.size() - 2, 3):
		var car = _by_id.get(int(a[k]))
		if car != null:
			car["lag_to"] = a[k + 1]
			car["host_held"] = a[k + 2] > 0.5


## Guest: a car drifts to where the host has it: it slows down or hurries a little, and only one
## that's standing rolls back (slowly).
func _keep_up(car: Dictionary, dt: float) -> void:
	var v: float = car["speed"]
	if car.get("host_held", false):
		car["lag_to"] += v * dt
	var d: float = car["lag_to"] - car["lag"]
	if absf(d) > 15.0:
		car["lag"] = car["lag_to"]
	else:
		car["lag"] += clampf(d * 2.0 * dt, -v * 0.7 * dt, (0.5 if car.get("held", false) else v * 0.7) * dt)


## The loop: a rectangle LANE metres outside the block's curb, corners rounded, clockwise
## seen from above with the block on the driver's right.
func _rounded_rect(r: Rect2) -> Array:
	var pts: Array = []
	var corners := [
		[Vector2(r.end.x, r.position.y), -PI / 2],  # NE: arrive going +x, leave going +z
		[Vector2(r.end.x, r.end.y), 0.0],  # SE
		[Vector2(r.position.x, r.end.y), PI / 2],  # SW
		[Vector2(r.position.x, r.position.y), PI],  # NW
	]
	for c in corners:
		var ctr: Vector2 = c[0]
		var a0: float = c[1]
		for i in 7:
			var a := a0 + (PI / 2) * i / 6.0
			pts.append(Vector3(ctr.x + cos(a) * LANE, 0.0, ctr.y + sin(a) * LANE))
	pts.append(pts[0])
	return pts


func _sample(car: Dictionary, s: float) -> Vector3:
	var total: float = car["len"]
	s = fposmod(s, total)
	var cum: Array = car["cum"]
	var path: Array = car["path"]
	# binary search the segment
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg: float = cum[hi] - cum[lo]
	var f: float = 0.0 if seg <= 0.0 else (s - cum[lo]) / seg
	return (path[lo] as Vector3).lerp(path[hi], f)


func _s(car: Dictionary, t: float) -> float:
	return car["s0"] + t * car["speed"] - car["lag"]


func _place(car: Dictionary, t: float, roll: bool = false) -> void:
	var s := _s(car, t)
	var p := _sample(car, s)
	var ahead := _sample(car, s + 2.0)
	var d := ahead - p
	var body: AnimatableBody3D = car["body"]
	var yaw := atan2(-d.x, -d.z)
	var lift := 0.01
	for b in bumps:
		var bp: Vector3 = b[0]
		var off := absf(p.x - bp.x) if b[1] else absf(p.z - bp.z)
		var across := absf(p.z - bp.z) if b[1] else absf(p.x - bp.x)
		if across < 6.0 and off < 2.2:
			lift += 0.12 * (1.0 - off / 2.2)
	body.global_transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, lift, 0))
	if roll:
		Cars.spin_wheels(car["model"], s / float(car["wr"]))


var _tick := 0
var _ob_pos := PackedVector3Array()  # this tick: things a car brakes for, and how wide they are
var _ob_r := PackedFloat32Array()
var _car_pos := PackedVector3Array()


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var t: float = world.time
	var host: bool = world.multiplayer.is_server()
	_tick += 1
	# who could see a car or get in its way: the movers and the camera
	var eyes := PackedVector3Array()
	for id in world.players:
		eyes.append((world.players[id] as Node3D).global_position)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		eyes.append(cam.global_position)
	var far: float = 160.0 * [1.0, 1.5, 2.0, 2.6][Net.gfx]  # a bit past where cars are drawn
	var far2 := far * far
	var roll2 := pow(Cars.near_range() + 8.0, 2.0)
	_gather()
	for i in cars.size():
		var car: Dictionary = cars[i]
		var body: AnimatableBody3D = car["body"]
		var at: Vector3 = _car_pos[i]
		var near2 := INF
		for e in eyes:
			near2 = minf(near2, e.distance_squared_to(at))
		# (up close it's drawn between the steps as well; from further off nobody can tell)
		if (near2 < 3600.0) != car.get("smooth", false) and (near2 < 3000.0 or near2 > 4200.0):
			car["smooth"] = near2 < 3600.0
			if car["smooth"]:
				Art.smooth(body)
			else:
				body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if near2 > far2:
			# out of sight: it just keeps time (the clock says where it is), moved now and then
			car["held"] = false
			if not host and car.has("lag_to"):
				car["lag"] = car["lag_to"]
			if (_tick + i) % 8 == 0:
				_place(car, t)
			continue
		var dt := delta
		if near2 > 8100.0:
			# 90 m off: every other tick will do
			if (_tick + i) % 2 != 0:
				continue
			dt = delta * 2.0
		# (each looks ahead every fourth tick, taking turns: a hundred cars all watching each other
		# was the dearest script in the game, and nobody's reactions are that quick)
		if (_tick + i) % 4 == 0:
			car["held"] = _blocked(car, i, at, -body.global_basis.z)
		if car.get("held", false):
			car["lag"] += car["speed"] * dt
			car["wait"] += dt
			car["honk_cd"] -= dt
			if car["wait"] > 1.5 and car["honk_cd"] <= 0.0 and world.sfx != null:
				car["honk_cd"] = randf_range(2.5, 4.5)
				world.sfx.play_at("honk", body.global_position + Vector3(0, 1, 0), -6.0, randf_range(0.92, 1.18))
			if car["wait"] > 8.0:
				# patience gone: it just pushes through (kinematic, so things get shoved)
				car["lag"] -= car["speed"] * dt * 0.4
		else:
			car["wait"] = 0.0
		if not host and car.has("lag_to"):
			_keep_up(car, dt)
		if car.get("alarm", 0.0) > 0.0:
			car["alarm"] -= dt
			car["beep"] = car.get("beep", 0.0) - dt
			if car["beep"] <= 0.0 and world.sfx != null:
				car["beep"] = 0.4
				car["hi"] = not car.get("hi", false)
				world.sfx.play_at("honk", body.global_position + Vector3(0, 1, 0), -8.0, 1.26 if car["hi"] else 1.0)
			# the car rocks on its springs while it whines
			car["model"].rotation.z = sin(car["alarm"] * 22.0) * 0.025 * minf(1.0, car["alarm"])
		elif car["model"].rotation.z != 0.0:
			car["model"].rotation.z = 0.0
		_place(car, t, near2 < roll2)
		_crew(car, near2 < (roll2 * 0.75 if car.has("who") else roll2 * 0.6))


## The driver has opinions about your driving (out loud).
func _driver_yells(body: Node3D) -> void:
	if world == null or world.get("voice") == null or body == null:
		return
	body.set_meta("bubble_h", 1.9)
	world.voice.at(body, "driver_crash", world.voice.pick("driver_crash"), "Driver", Color("#FF9A8A"))

var wrecks: Array = []

## The truck just crashed near here: the nearest car's alarm goes off and its driver yells.
## If the truck actually hit it, the car stops being traffic and becomes a real physics
## object: it gets shoved, spins, maybe rolls, and stays there steaming.
func on_truck_crash(pos: Vector3, push: Vector3 = Vector3.ZERO, by: Node3D = null) -> void:
	var best: Dictionary = {}
	var best_d := 7.0
	for car in cars:
		var d: float = car["body"].global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = car
	if best.is_empty():
		return
	if best_d < 4.6 and push.length() > 3.0:
		# (the host says which one, so that it's the same one for everybody)
		if world.multiplayer.is_server():
			world.wreck_traffic(int(best["id"]), (best["body"] as Node3D).global_transform, push, by)
		return
	best["alarm"] = 6.0
	if world.multiplayer.is_server():
		best["lag"] += 2.0
	_driver_yells(best["body"])


## Once a tick, everything a car might have to brake for (not per car: that was the costly part).
func _gather() -> void:
	_ob_pos.clear()
	_ob_r.clear()
	_car_pos.resize(cars.size())
	for i in cars.size():
		_car_pos[i] = (cars[i]["body"] as Node3D).global_position
	for v in world.vehicles:
		if v == null:
			continue
		var vx: Transform3D = v.global_transform
		var he: Vector3 = v.hull_e
		_ob_pos.append(vx * Vector3(0, 0, v.hull_c.z))
		_ob_r.append(he.x + 0.1)
		if he.z > 1.6:
			# long things: their nose too
			_ob_pos.append(vx * Vector3(0, 0, v.hull_c.z - he.z + 1.2))
			_ob_r.append(he.x)
	for id in world.players:
		var pl = world.players[id]
		if pl.seat < 0:
			_ob_pos.append(pl.global_position)
			_ob_r.append(0.4)
	for it in world.items:
		if not it.junk:
			_ob_pos.append(it.global_position)
			_ob_r.append(0.6)
	# wrecks and shoved parked cars in the lane
	for other in get_tree().get_nodes_in_group("cars_moved"):
		_ob_pos.append((other as Node3D).global_position)
		_ob_r.append(0.9)


## Something in the lane, between 1 m and LOOK ahead and within the car's width (plus its own)?
func _blocked(car: Dictionary, me: int, pos: Vector3, fwd: Vector3) -> bool:
	if car["wait"] > 8.0:
		return false
	var fx := fwd.x
	var fz := fwd.z
	var reach2 := (LOOK + 2.5) * (LOOK + 2.5)
	for k in _ob_pos.size():
		var d: Vector3 = _ob_pos[k] - pos
		if d.x * d.x + d.z * d.z > reach2:
			continue
		var along := d.x * fx + d.z * fz
		if along >= 1.0 and along <= LOOK and absf(d.x * -fz + d.z * fx) < 1.2 + _ob_r[k]:
			return true
	for k in _car_pos.size():
		if k == me:
			continue
		var d: Vector3 = _car_pos[k] - pos
		if d.x * d.x + d.z * d.z > reach2:
			continue
		var along := d.x * fx + d.z * fz
		if along >= 1.0 and along <= LOOK and absf(d.x * -fz + d.z * fx) < 2.1:
			return true
	return false


## Every peer: car `id` was hit at `xf` and is a wreck from now on. No push: it has been one for a
## while (we just joined).
func wreck(id: int, xf: Transform3D, push: Vector3, by: Node3D = null) -> void:
	var car = _by_id.get(id)
	if car == null:
		return
	_by_id.erase(id)
	cars.erase(car)
	var old: AnimatableBody3D = car["body"]
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 7919 + 13   # (it spins the same way for everybody)
	var kind: String = car.get("kind", "car")
	# from now on it's a real car body: it flies, rolls, dents where it lands
	var rb := CarBody.new()
	rb.name = "Wreck"
	var m: Node3D = car["model"]
	m.rotation = Vector3.ZERO
	old.remove_child(m)
	rb.setup(m, kind)
	rb._counted = true  # billed below, once
	add_child(rb)
	rb.global_transform = xf
	Art.smooth(rb)
	world.street.add_wreck(id, rb)
	rb.add_to_group("cars_moved")
	wrecks.append(rb)
	var who: Array = car.get("who", [])
	for f in who:
		old.remove_child(f)
		if push == Vector3.ZERO:
			f.queue_free()
		else:
			rb.add_child(f)
	old.queue_free()
	if push == Vector3.ZERO:
		rb.full_model()
		return
	var truck = by if by != null else (world.truck if world != null else null)
	if truck != null:
		rb.add_collision_exception_with(truck)
		var wr: WeakRef = weakref(rb)
		var wt: WeakRef = weakref(truck)
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			var a = wr.get_ref()
			var b = wt.get_ref()
			if a != null and b != null:
				a.remove_collision_exception_with(b))
	var side := rng.randf_range(-1.0, 1.0)
	rb.linear_velocity = push * 0.9 + Vector3(0, 2.0 + push.length() * 0.12, 0)
	rb.angular_velocity = Vector3(rng.randf_range(-1.5, 1.5), side * 3.0, rng.randf_range(-2.5, 2.5)) * clampf(push.length() / 8.0, 0.5, 1.6)
	# the truck's grille, right in the door: a proper dent where it hit
	var tp: Vector3 = truck.global_transform * (truck.nose_point + Vector3(0, -0.4, 0.2)) if truck != null else xf.origin
	var spec: Dictionary = Cars.KINDS[kind]
	var lp := xf.affine_inverse() * tp
	lp = Vector3(clampf(lp.x, -spec["w"] * 0.5, spec["w"] * 0.5), clampf(lp.y, 0.35, float(spec["body"])), clampf(lp.z, -spec["l"] * 0.5, spec["l"] * 0.5))
	rb.hit(xf * lp, push * 0.9, clampf(push.length() * 0.9, 4.0, 11.0))
	Fx.steam(rb, Vector3(0, 1.0, -float(spec["l"]) * 0.5 + 0.5))
	if world != null and world.sfx != null:
		world.sfx.play_at("crash", xf.origin, 2.0, 0.75)
	_bail_out(id, kind, rb, who, push, rng)
	if world != null and world.has_method("on_city_damage"):
		world.on_city_damage("cars")
		world.on_car_wrecked(rb)


func car_color(m: Node3D) -> Color:
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mat = mi.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			return mat.albedo_color
	return Color("#FF8FB1")


## Free roam: somebody took this car. It leaves the traffic (every peer, by its id); returns
## where it was, or Vector3.INF if this peer has no such car any more.
func take_car(id: int) -> Vector3:
	for car in cars:
		if int(car["id"]) == id:
			cars.erase(car)
			_by_id.erase(id)
			var body: Node3D = car["body"]
			var at := body.global_position
			body.queue_free()
			return at
	return Vector3.INF


## The traffic car nearest `pos` that's within `reach` of its side: [car dict, distance].
func car_near(pos: Vector3, reach: float) -> Array:
	var best: Dictionary = {}
	var best_d := INF
	for car in cars:
		var body: Node3D = car["body"]
		var l: Vector3 = body.global_transform.affine_inverse() * pos
		var spec: Dictionary = Cars.KINDS.get(car["kind"], Cars.KINDS["car"])
		var dx := maxf(0.0, absf(l.x) - float(spec["w"]) * 0.5)
		var dz := maxf(0.0, absf(l.z) - float(spec["l"]) * 0.5)
		var d := Vector2(dx, dz).length()
		if d < reach and d < best_d and absf(l.y) < 2.5:
			best_d = d
			best = car
	return [best, best_d]
