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
const LANE := 3.4  # lane centre, from the block's curb
const SPEED := 7.0
const LOOK := 7.5  # how far ahead a car looks for things in its way

var world: Node
var bumps: Array = []  # [position, across-x?] of the speed bumps: cars hop over them
var cars: Array = []  # {body, path:Array[Vector3], cum:Array[float], len, s0, lag, wait, honk_cd}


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
		var m := Cars.model(kind, Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]))
		body.add_child(m)
		add_child(body)
		cars.append({
			"body": body, "model": m, "kind": kind, "wr": float(Cars.KINDS[kind]["wr"]), "path": path, "cum": cum, "len": total,
			"s0": total * (k + rng.randf_range(0.1, 0.6)) / count, "lag": 0.0, "wait": 0.0, "honk_cd": 0.0,
			"speed": SPEED * rng.randf_range(0.85, 1.1),
		})
		_place(cars[cars.size() - 1], 0.0)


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


func _place(car: Dictionary, t: float) -> void:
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
	Cars.spin_wheels(car["model"], s / float(car["wr"]))


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var t: float = world.time
	for car in cars:
		var body: AnimatableBody3D = car["body"]
		var fwd := -body.global_basis.z
		if _blocked(car, body.global_position, fwd):
			car["lag"] += car["speed"] * delta
			car["wait"] += delta
			car["honk_cd"] -= delta
			if car["wait"] > 1.5 and car["honk_cd"] <= 0.0 and world.sfx != null:
				car["honk_cd"] = randf_range(2.5, 4.5)
				world.sfx.play_at("honk", body.global_position + Vector3(0, 1, 0), -6.0, randf_range(1.2, 1.5))
			if car["wait"] > 8.0:
				# patience gone: it just pushes through (kinematic, so things get shoved)
				car["lag"] -= car["speed"] * delta * 0.4
		else:
			car["wait"] = 0.0
		if car.get("alarm", 0.0) > 0.0:
			car["alarm"] -= delta
			car["beep"] = car.get("beep", 0.0) - delta
			if car["beep"] <= 0.0 and world.sfx != null:
				car["beep"] = 0.4
				car["hi"] = not car.get("hi", false)
				world.sfx.play_at("honk", body.global_position + Vector3(0, 1, 0), -8.0, 1.9 if car["hi"] else 1.5)
			# the car rocks on its springs while it whines
			car["model"].rotation.z = sin(car["alarm"] * 22.0) * 0.025 * minf(1.0, car["alarm"])
		elif car["model"].rotation.z != 0.0:
			car["model"].rotation.z = 0.0
		_place(car, t)


## The driver has opinions about your driving (out loud).
func _driver_yells(body: Node3D) -> void:
	if world == null or world.get("voice") == null or body == null:
		return
	var v: String = "ped_m" if (body.get_instance_id() % 2) == 0 else "ped_f"
	world.voice.at(body, v, "driver_crash", world.voice.pick("driver_crash"), "Driver", Color("#FF9A8A"))

var wrecks: Array = []

## The truck just crashed near here: the nearest car's alarm goes off and its driver yells.
## If the truck actually hit it, the car stops being traffic and becomes a real physics
## object: it gets shoved, spins, maybe rolls, and stays there steaming.
func on_truck_crash(pos: Vector3, push: Vector3 = Vector3.ZERO) -> void:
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
		_wreck(best, push)
		return
	best["alarm"] = 6.0
	best["lag"] += 2.0
	_driver_yells(best["body"])


func _blocked(car: Dictionary, pos: Vector3, fwd: Vector3) -> bool:
	if car["wait"] > 8.0:
		return false
	var check := func(p: Vector3, r: float) -> bool:
		var d := p - pos
		d.y = 0.0
		var along := d.dot(fwd)
		if along < 1.0 or along > LOOK:
			return false
		var side := absf(d.dot(fwd.cross(Vector3.UP)))
		return side < 1.2 + r
	if world.truck != null and check.call(world.truck.global_position, 1.3):
		return true
	if world.truck != null and check.call(world.truck.global_transform * Vector3(0, 0, -3.0), 1.2):
		return true
	for id in world.players:
		var pl = world.players[id]
		if pl.seat < 0 and check.call(pl.global_position, 0.4):
			return true
	for it in world.items:
		if not it.junk and check.call(it.global_position, 0.6):
			return true
	for other in cars:
		if other != car and check.call((other["body"] as Node3D).global_position, 0.9):
			return true
	# wrecks and shoved parked cars in the lane
	for other in get_tree().get_nodes_in_group("cars_moved"):
		if check.call((other as Node3D).global_position, 0.9):
			return true
	return false


func _wreck(car: Dictionary, push: Vector3) -> void:
	cars.erase(car)
	var old: AnimatableBody3D = car["body"]
	var xf := old.global_transform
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
	old.queue_free()
	var truck = world.truck if world != null else null
	if truck != null:
		rb.add_collision_exception_with(truck)
		var wr: WeakRef = weakref(rb)
		var wt: WeakRef = weakref(truck)
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			var a = wr.get_ref()
			var b = wt.get_ref()
			if a != null and b != null:
				a.remove_collision_exception_with(b))
	var side := randf_range(-1.0, 1.0)
	rb.linear_velocity = push * 0.9 + Vector3(0, 2.0 + push.length() * 0.12, 0)
	rb.angular_velocity = Vector3(randf_range(-1.5, 1.5), side * 3.0, randf_range(-2.5, 2.5)) * clampf(push.length() / 8.0, 0.5, 1.6)
	# the truck's grille, right in the door: a proper dent where it hit
	var tp: Vector3 = truck.global_transform * Vector3(0, 0.8, -4.2) if truck != null else xf.origin
	var spec: Dictionary = Cars.KINDS[kind]
	var lp := xf.affine_inverse() * tp
	lp = Vector3(clampf(lp.x, -spec["w"] * 0.5, spec["w"] * 0.5), clampf(lp.y, 0.35, float(spec["body"])), clampf(lp.z, -spec["l"] * 0.5, spec["l"] * 0.5))
	rb.hit(xf * lp, push * 0.9, clampf(push.length() * 0.9, 4.0, 11.0))
	rb.add_to_group("cars_moved")
	Fx.steam(rb, Vector3(0, 1.0, -float(spec["l"]) * 0.5 + 0.5))
	if world != null and world.sfx != null:
		world.sfx.play_at("crash", xf.origin, 2.0, 0.75)
	_driver_yells(rb)
	if world != null and world.has_method("on_city_damage"):
		world.on_city_damage("cars")
		world.on_car_wrecked(rb)
	wrecks.append(rb)


func car_color(m: Node3D) -> Color:
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mat = mi.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			return mat.albedo_color
	return Color("#FF8FB1")
