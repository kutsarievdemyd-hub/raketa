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
## Every so often it's something bigger (where there's room for it to turn).
const BIG := ["bus", "truck_box", "ambulance", "truck_garbage", "bus", "ice_cream", "bus_school", "truck_fire"]

var world: Node
var bumps: Array = []  # [position, across-x?] of the speed bumps: cars hop over them
var cars: Array = []  # {id, body, model, kind, color, path:Array[Vector3], cum:Array[float], len, s0, lag, wait, honk_cd}
var _next_id := 0      # every peer numbers the cars the same way (the city is built the same everywhere)
var _by_id: Dictionary = {}


func add_loop(block: Rect2, count: int, rng: RandomNumberGenerator) -> void:
	# (wide ones keep a bit further from what's parked)
	_send([_way(block, LANE), _way(block, LANE + 0.45)], count, rng, minf(block.size.x, block.size.y))


## Cars on a road that leads somewhere: `line` is its middle, `half` how far from it they keep. They go out on
## the right-hand side, round `there` (more points, on the right side already), and back on the other, round
## `here`. Out of town they go `pace` times as fast.
func add_way(line: PackedVector3Array, half: float, there: Array, here: Array, pace: float, count: int, rng: RandomNumberGenerator) -> void:
	var pts: Array = []
	var quick: Array = []
	for back in 2:
		var n := line.size()
		for i in n:
			var k := i if back == 0 else n - 1 - i
			var d := (line[mini(k + 1, n - 1)] - line[maxi(k - 1, 0)]).normalized() * (1.0 if back == 0 else -1.0)
			pts.append(line[k] + Vector3(-d.z, 0, d.x).normalized() * half)
			quick.append(lerpf(1.0, pace, smoothstep(0.0, 1.0, minf(k, n - 1 - k) * line[0].distance_to(line[1]) / 60.0)))
		for p in there if back == 0 else here:
			pts.append(p)
			quick.append(1.0)
	pts.append(pts[0])
	quick.append(1.0)
	# round the corners off
	var path: Array = [pts[0]]
	var cum: Array = [0.0]
	var put := func(p: Vector3, q: float) -> void:
		var last: Vector3 = path[path.size() - 1]
		if p.distance_to(last) > 0.05:
			cum.append(float(cum[cum.size() - 1]) + p.distance_to(last) / q)
			path.append(p)
	for i in range(1, pts.size() - 1):
		var a: Vector3 = pts[i - 1] - pts[i]
		var b: Vector3 = pts[i + 1] - pts[i]
		var bend := PI - a.angle_to(b)
		var r := minf(minf(a.length(), b.length()) * 0.5, 6.5 * tan(bend * 0.5)) if bend > 0.35 else 0.0
		if r < 0.5:
			put.call(pts[i], quick[i])
			continue
		for k in 7:
			var t := k / 6.0
			var p0: Vector3 = pts[i] + a.normalized() * r
			var p1: Vector3 = pts[i] + b.normalized() * r
			put.call(p0.lerp(pts[i], t).lerp((pts[i] as Vector3).lerp(p1, t), t), quick[i])
	put.call(pts[pts.size() - 1], 1.0)
	_send([[path, cum], [path, cum]], count, rng, 60.0, true)


func _send(ways: Array, count: int, rng: RandomNumberGenerator, room: float, far := false) -> void:
	for k in count:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = true
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta("traffic", _next_id)
		var kind := Cars.pick(rng)
		if _next_id % 6 == 2:
			var other: String = BIG[(_next_id / 6) % BIG.size()]
			if room > float(Cars.KINDS[other]["l"]) + 5.0:
				kind = other
		Cars.shapes(body, kind)
		var col := Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()])
		var m := Cars.proxy(kind, col, true)
		body.add_child(m)
		add_child(body)
		var half: float = float(Cars.KINDS[kind]["l"]) * 0.5
		var way: Array = ways[1 if Cars.KINDS[kind].has("big") else 0]
		var total: float = way[1][way[1].size() - 1]
		cars.append({
			"id": _next_id, "color": col,
			"body": body, "model": m, "kind": kind, "wr": float(Cars.KINDS[kind]["wr"]), "reach": half, "more": maxf(0.0, half - 2.4),
			"fore": -m.book.axle("WheelFL"), "aft": m.book.axle("WheelRL"), "path": way[0], "cum": way[1], "len": total,
			"s0": total * (k + rng.randf_range(0.1, 0.6)) / count, "lag": 0.0, "wait": 0.0, "honk_cd": 0.0,
			"speed": SPEED * (rng.randf_range(0.85, 1.1) if not far else 1.0), "pace": 1.0, "far": far,
		})
		_by_id[_next_id] = cars[cars.size() - 1]
		_next_id += 1
		_place(cars[cars.size() - 1], 0.0)


# ---------------------------------------------------------------- who's at the wheel

const DRIVERS := {"ped_driver": 2.0, "ped_hair": 2.0, "ped_teacher": 2.0, "ped_doctor": 1.0, "ped_business": 2.0, "ped_lady": 2.0, "ped_office": 2.0,
	"ped_granny": 1.5, "ped_grandpa": 1.5, "ped_student": 1.5, "ped_punk": 1.0, "ped_mechanic": 1.0, "ped_farmer": 1.0, "ped_nun": 0.7, "ped_beach": 1.0,
	"ped_barista": 1.0, "ped_clerk": 1.0, "ped_mayor": 0.4, "ped_pilot": 0.4, "ped_fisher": 0.5, "ped_mime": 0.4, "ped_steward": 0.5, "ped_biker": 0.5}
const RIDERS := {"ped_girl": 2.0, "ped_kid": 1.0, "ped_granny": 1.0, "ped_grandpa": 1.0, "ped_lady": 1.0, "ped_student": 1.5, "ped_hair": 1.0, "ped_skater": 1.0}
const PUPILS := {"ped_girl": 3.0, "ped_kid": 3.0, "ped_student": 1.0}
const AT_WORK := {"car_taxi": ["ped_driver"], "car_police": ["ped_police"], "bus": ["ped_driver"], "bus_school": ["ped_driver"], "ambulance": ["ped_doctor", "ped_doctor"],
	"truck_fire": ["ped_fire", "ped_fire", "ped_fire", "ped_fire"], "truck_garbage": ["ped_worker", "ped_worker"], "truck_box": ["ped_worker", "ped_courier"], "ice_cream": ["ped_waiter"]}

## Everybody in car `id`: [kind, looks] of the driver and perhaps of a passenger; the same everywhere.
static func crew_of(id: int, car_kind: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 104729 + 71
	var at_work: Array = AT_WORK.get(car_kind, [])
	var out: Array = [[at_work[0] if not at_work.is_empty() else Folk.pick(DRIVERS, rng), rng.randi() & 0xFFFFF | 1]]
	if car_kind.begins_with("bus"):
		# (every seat its own number: the third thing said about somebody)
		var free: Array = range(1, mini(Cars.seats(car_kind), 25))
		for i in rng.randi_range(4, 7):
			var who := Folk.pick(PUPILS if car_kind == "bus_school" else RIDERS, rng)
			out.append([who, rng.randi() & 0xFFFFF | 1, free.pop_at(rng.randi() % free.size())])
	elif at_work.size() > 1:
		for i in range(1, at_work.size()):
			out.append([at_work[i], rng.randi() & 0xFFFFF | 1])
	elif rng.randf() < 0.3:
		out.append([Folk.pick(RIDERS, rng), rng.randi() & 0xFFFFF | 1])
	return out


static func seat_of(crew: Array, i: int) -> int:
	return crew[i][2] if crew[i].size() > 2 else i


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
		f.seat_at(Cars.seat(car["kind"], seat_of(crew, i)), "drive" if i == 0 else "sit" if crew[i].size() > 2 else "along", Cars.rider(car["kind"]))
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
		var wait := 0.05 if hard else rng.randf_range(1.3, 2.6) + maxf(0.0, i - 1.0) * 0.8
		var f = who[i] if i < who.size() else null
		if f != null:
			f.act("scared")
			f.open_wide(wait + 0.5)
		var seat := seat_of(crew, i)
		var fly := push * 0.7 + Vector3(0, 4.5, 0) if hard else Vector3.ZERO
		var body: WeakRef = weakref(rb)
		var fig: WeakRef = weakref(f)
		get_tree().create_timer(wait).timeout.connect(func() -> void:
			var b = body.get_ref()
			if b == null or world == null or not b.is_inside_tree():
				return
			if fig.get_ref() != null:
				fig.get_ref().queue_free()
			if not hard:
				b.model.use_door(seat)
			var at: Vector3 = b.global_transform * (Cars.door(kind, seat) + Vector3(0, 0.35, 0))
			at.y = maxf(at.y, b.global_position.y + 0.1)
			var out: Vector3 = fly if hard else (at - b.global_position).normalized() * 1.6 + Vector3(0, 1.2, 0)
			if hard:
				at = b.global_position + Vector3(0, 1.5, 0) + push.normalized() * 1.2
			ppl.throw_out(1000000 + id * 16 + i, crew[i][0], crew[i][1], Transform3D(Basis(Vector3.UP, b.global_rotation.y), at), out, "driver_crash" if i == 0 else "", line, world.truck))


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
			if not car.has("lag_to"):
				car["lag"] = a[k + 1]        # (we've only just come: that's where it is)
			car["lag_to"] = a[k + 1]
			car["host_held"] = a[k + 2] > 0.5


## Guest: a car drifts to where the host has it: it slows down or hurries a little, and only one
## that's standing rolls back (slowly, unless it's a long way off).
func _keep_up(car: Dictionary, dt: float) -> void:
	var v: float = car["speed"]
	var stands: bool = car.get("host_held", false)
	if stands:
		car["lag_to"] += v * dt
	var d: float = car["lag_to"] - car["lag"]
	if absf(d) > (3.0 if stands else 15.0):
		car["lag"] = car["lag_to"]
		return
	var back := 0.6 + maxf(0.0, d - 1.0)
	var most: float = back if car.get("held", false) else v + back if stands else v * 0.7
	car["lag"] += clampf(d * 2.0 * dt, -v * 0.7 * dt, most * dt)


## A loop round a block and how far along it each of its points is.
func _way(block: Rect2, lane: float) -> Array:
	var path := _rounded_rect(block, lane)
	var cum: Array = [0.0]
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + (path[i] as Vector3).distance_to(path[i - 1]))
	return [path, cum]


## The loop: a rectangle `lane` metres outside the block's curb, corners rounded, clockwise
## seen from above with the block on the driver's right.
func _rounded_rect(r: Rect2, lane: float) -> Array:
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
			pts.append(Vector3(ctr.x + cos(a) * lane, 0.0, ctr.y + sin(a) * lane))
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
	# its front axle and its back one are both on the line: a long one cuts the corner a little
	var s := _s(car, t)
	var fore: float = car["fore"]
	var aft: float = car["aft"]
	var nose := _sample(car, s + fore)
	var tail := _sample(car, s - aft)
	var d := (nose - tail).normalized()
	var p := (nose + tail) * 0.5 + d * (aft - fore) * 0.5
	var body: AnimatableBody3D = car["body"]
	var yaw := atan2(-d.x, -d.z)
	var lift := 0.01
	if car["far"]:
		# (how fast it really goes, and uphill and down)
		car["pace"] = nose.distance_to(tail) / maxf(fore + aft, 0.1)
		p = tail + d * aft + Vector3(0, 0.02, 0)
		body.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, asin(clampf(d.y, -0.5, 0.5))), p)
		if roll:
			var to := _sample(car, s + fore + 0.7) - nose
			car["model"].roll(s * 2.0 / float(car["wr"]), -d.signed_angle_to(to, Vector3.UP) if to.length_squared() > 0.01 else 0.0)
		return
	for b in bumps:
		var bp: Vector3 = b[0]
		var off := absf(p.x - bp.x) if b[1] else absf(p.z - bp.z)
		var across := absf(p.z - bp.z) if b[1] else absf(p.x - bp.x)
		if across < 6.0 and off < 2.2:
			lift += 0.12 * (1.0 - off / 2.2)
	body.global_transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, lift, 0))
	if roll:
		var on := _sample(car, s + fore + 0.7) - nose
		car["model"].roll(s / float(car["wr"]), -d.signed_angle_to(on, Vector3.UP) if on.length_squared() > 0.01 else 0.0)


var _tick := 0
var _ob_pos := PackedVector3Array()  # this tick: things a car brakes for, and how wide they are
var _ob_r := PackedFloat32Array()
var _car_pos := PackedVector3Array()
var _car_more := PackedFloat32Array()


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "traffic tick", 6.0)


func _do_physics_process(delta: float) -> void:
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
			var stop := _blocked(car, i, at, -body.global_basis.z)
			if car.has("host_held"):
				# (a guest: the host's word counts, our own eyes only bridge the moment till it comes)
				car["own"] = int(car.get("own", 0)) + 1 if stop else 0
				stop = car["host_held"] or (stop and int(car["own"]) < 10)
			car["held"] = stop
			if near2 < roll2 * 3.0:
				# brake lamps, and the indicator before a corner
				var here := -body.global_basis.z
				var then := _sample(car, _s(car, t) + 11.0) - _sample(car, _s(car, t) + 9.0)
				var turning := here.cross(then.normalized()).y < -0.3 or _sample(car, _s(car, t) - 1.0).direction_to(_sample(car, _s(car, t))).dot(here) < 0.985
				car["model"].lights(car["held"], false, 3 if car.get("alarm", 0.0) > 0.0 else 2 if turning else 0, _on_call(car, t))
		if car.get("held", false):
			car["lag"] += car["speed"] * dt
			car["wait"] += dt
			car["honk_cd"] -= dt
			if car["wait"] > 1.5 and car["honk_cd"] <= 0.0 and world.sfx != null:
				car["honk_cd"] = randf_range(2.5, 4.5)
				world.sfx.play_at("honk", body.global_position + Vector3(0, 1, 0), -6.0, randf_range(0.92, 1.18))
			if car["wait"] > 8.0 and host:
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
		if near2 < 4900.0 or car.has("voice"):
			_sing(car, t, near2)
		_crew(car, near2 < (roll2 * 0.75 if car.has("who") else roll2 * 0.6))


## Blue lights: the police when somebody's in their way, the others whenever they're called.
func _on_call(car: Dictionary, t: float) -> bool:
	match car["kind"]:
		"car_police":
			return car.get("held", false)
		"ambulance", "truck_fire":
			return int(t / 24.0 + float(car["id"])) % 3 == 0
	return false


## What you hear of it coming: a siren, or the same eight notes all summer.
func _sing(car: Dictionary, t: float, near2: float) -> void:
	if car["kind"] == "ice_cream":
		var round := int(t / 17.0 + float(car["id"]) * 0.37)
		if near2 < 2500.0 and car.get("round", -1) != round and world.sfx != null:
			car["round"] = round
			world.sfx.play_at("chimes", (car["body"] as Node3D).global_position + Vector3(0, 2.6, 0), -7.0, 1.0)
		return
	if not car["kind"] in Cars.SIRENS:
		return
	var on: bool = near2 < 4900.0 and _on_call(car, t) and car["kind"] != "car_police"
	if on and not car.has("voice"):
		car["voice"] = Cars.siren(car["body"])
	elif not on and car.has("voice"):
		if is_instance_valid(car["voice"]):
			car["voice"].queue_free()
		car.erase("voice")


## The driver has opinions about your driving (out loud).
func _driver_yells(body: Node3D) -> void:
	if world == null or world.get("voice") == null or body == null:
		return
	body.set_meta("bubble_h", 1.9)
	world.voice.at(body, "driver_crash", world.voice.pick("driver_crash"), "Driver", Color("#FF9A8A"))

var wrecks: Array = []

## Host: vehicle `v` is about to run into cars of the traffic, or they into it. That's worked out
## here, a step ahead and from where exactly they meet: these cars run on rails, and the physics
## would stop anything that hits one like a wall does. Hard enough, and it's off its rails for good.
func ram(v, dt: float) -> void:
	var xf: Transform3D = v.global_transform
	var he: Vector3 = v.hull_e
	var mid: Vector3 = xf * (v.hull_c as Vector3)
	var reach := Vector2(he.x, he.z).length()
	var vel: Vector3 = v.linear_velocity
	for i in range(cars.size() - 1, -1, -1):
		var car: Dictionary = cars[i]
		var body: AnimatableBody3D = car["body"]
		var bx := body.global_transform
		var gap: float = reach + float(car["reach"]) + 1.6
		var to := bx.origin - mid
		if to.x * to.x + to.z * to.z > gap * gap or absf(to.y) > he.y + 2.0:
			continue
		var cv := Vector3.ZERO if car.get("held", false) else -bx.basis.z * float(car["speed"]) * float(car["pace"])
		var rel := vel - cv
		rel.y = 0.0
		if rel.length() < 1.6 or car.get("bumped", 0) > _tick:
			continue
		var spec: Dictionary = Cars.KINDS[car["kind"]]
		var ce := Vector2(float(spec["w"]) * 0.5, float(spec["l"]) * 0.5)
		var ax := xf.translated(vel * dt * 1.6)
		var cx := bx.translated(cv * dt * 1.6)
		var a := _footprint(ax, v.hull_c, Vector2(he.x, he.z))
		var both := Geometry2D.intersect_polygons(a, _footprint(cx, Vector3.ZERO, ce))
		if both.is_empty():
			continue
		var c2 := Vector2.ZERO
		for p in both[0]:
			c2 += p
		c2 /= both[0].size()
		var n := _apart(ax, v.hull_c, Vector2(he.x, he.z), cx, ce)
		var vn := rel.dot(n)
		if vn < 1.6:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = randi()
		var top: float = minf(he.y + v.hull_c.y, float(spec["body"]))
		var at := Vector3(c2.x, bx.origin.y + clampf(rng.randf_range(0.45, 0.75), 0.3, maxf(0.35, top - 0.1)), c2.y)
		# what each of them gets out of it: the lighter one the most
		var m1: float = v.mass * {"truck": 2.2, "bike": 1.0, "car": 1.0}.get(v.kind, 12.0)
		var m2: float = spec["mass"]
		var r2 := at - bx.origin
		var i2 := m2 * (pow(float(spec["w"]), 2.0) + pow(float(spec["l"]), 2.0)) / 12.0
		var arm := r2.x * n.z - r2.z * n.x
		var j := 1.15 * vn / (1.0 / m1 + 1.0 / m2 + arm * arm / i2)
		var seed := rng.randi()
		v.linear_velocity -= n * (j / m1)
		var r1 := at - mid
		v.angular_velocity.y += (r1.z * -n.x - r1.x * -n.z) * j / (m1 * (he.x * he.x + he.z * he.z) / 3.0) * 0.55
		v._prev_vel = v.linear_velocity     # (that crash has been seen to)
		if vn < 4.2 or v.mass < 300.0:
			# a bump: a dent and a word or two
			car["bumped"] = _tick + 40
			car["lag"] += 3.0 * vn
			world._event_all("bump", [int(car["id"]), bx.affine_inverse() * at, bx.basis.inverse() * n, vn, seed])
		else:
			var tangent := rel - n * vn
			var out := cv * 0.85 + n * (j / m2) + tangent * 0.3 + Vector3(0, 0.5 + vn * 0.11 * rng.randf_range(0.6, 1.3), 0)
			var spin := Vector3(rng.randf_range(-0.5, 0.5), arm * -j / i2 * 1.0, 0.0) + n.cross(Vector3.UP) * -vn * rng.randf_range(0.02, 0.13)
			world.wreck_traffic(int(car["id"]), bx, out, spin, at, n, clampf(j / m2 * 1.15, 3.0, 24.0), seed, v)
		world.on_rammed(v, j / m1 if v.kind != "truck" else j / v.mass * 0.7, -n, at)


static func _footprint(xf: Transform3D, c: Vector3, e: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := xf * (c + Vector3(k.x * e.x, 0, k.y * e.y))
		out.append(Vector2(p.x, p.z))
	return out


## Which way two boxes lying on the ground push each other apart (from the first to the second):
## along whichever of their sides they overlap the least.
static func _apart(a: Transform3D, ac: Vector3, ae: Vector2, b: Transform3D, be: Vector2) -> Vector3:
	var d := b.origin - a * ac
	d.y = 0.0
	var best := INF
	var out := Vector3.FORWARD
	for ax: Vector3 in [a.basis.x, a.basis.z, b.basis.x, b.basis.z]:
		var n := Vector3(ax.x, 0, ax.z).normalized()
		var ra := absf(a.basis.x.dot(n)) * ae.x + absf(a.basis.z.dot(n)) * ae.y
		var rb := absf(b.basis.x.dot(n)) * be.x + absf(b.basis.z.dot(n)) * be.y
		var over := ra + rb - absf(d.dot(n))
		if over < best:
			best = over
			out = n * (1.0 if d.dot(n) >= 0.0 else -1.0)
	return out


## Every peer: car `id` got a bump: it stands there with a dent and its alarm on, and its driver
## has something to say about it.
func bump(id: int, p: Vector3, n: Vector3, dv: float, seed: int) -> void:
	var car = _by_id.get(id)
	if car == null:
		return
	var body: Node3D = car["body"]
	car["model"].knock(body, p, n * clampf(0.03 + (dv - 1.4) * 0.05, 0.04, 0.2), dv + 0.8, seed, Vector3.ZERO)
	car["alarm"] = 5.0
	if world.sfx != null:
		world.sfx.play_at("crunch", body.global_transform * p, -7.0 + dv, randf_range(0.95, 1.2))
	Fx.dust(self, body.global_transform * p, 0.6)
	_driver_yells(body)


## Every peer: a crash right next to it: the nearest car's alarm goes off.
func upset(pos: Vector3) -> void:
	var best: Dictionary = {}
	var best_d := 7.0
	for car in cars:
		var d: float = car["body"].global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = car
	if best.is_empty():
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
	_car_more.resize(cars.size())
	for i in cars.size():
		_car_pos[i] = (cars[i]["body"] as Node3D).global_position
		_car_more[i] = cars[i]["more"]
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
		if he.z > 3.2:
			_ob_pos.append(vx * Vector3(0, 0, v.hull_c.z + he.z - 1.2))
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
	var more: float = car["more"]
	var look := LOOK + more
	var reach2 := (look + 2.5) * (look + 2.5)
	for k in _ob_pos.size():
		var d: Vector3 = _ob_pos[k] - pos
		if d.x * d.x + d.z * d.z > reach2:
			continue
		var along := d.x * fx + d.z * fz
		if along >= 1.0 + more and along <= look and absf(d.x * -fz + d.z * fx) < 1.2 + _ob_r[k]:
			return true
	for k in _car_pos.size():
		if k == me:
			continue
		var d: Vector3 = _car_pos[k] - pos
		if d.x * d.x + d.z * d.z > reach2 + _car_more[k] * 40.0:
			continue
		var along := d.x * fx + d.z * fz
		if along >= 1.0 and along <= look + _car_more[k] and absf(d.x * -fz + d.z * fx) < 2.1:
			return true
	return false


## Every peer: car `id` was hit while it was at `xf`, and is a wreck from now on: a real car body,
## flying off at `vel`, spinning by `spin`, with a dent at `at` where it was pushed along `n` by
## `dv`. Only the first two: that's what we find when we come later.
func wreck(id: int, xf: Transform3D, vel := Vector3.ZERO, spin := Vector3.ZERO, at := Vector3.INF, n := Vector3.ZERO, dv := 0.0, seed := 0, by: Node3D = null) -> void:
	var car = _by_id.get(id)
	if car == null:
		return
	_by_id.erase(id)
	cars.erase(car)
	var old: AnimatableBody3D = car["body"]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kind: String = car["kind"]
	var rb := CarBody.new()
	rb.name = "Wreck"
	var m: Node3D = car["model"]
	m.rotation = Vector3.ZERO
	old.remove_child(m)
	m.lights(false)
	m.rolls = false
	rb.setup(m, kind)
	rb._counted = true  # billed below, once
	rb.set_meta("color", car["color"])
	add_child(rb)
	rb.global_transform = xf
	Art.smooth(rb)
	world.street.add_wreck(id, rb)
	rb.add_to_group("cars_moved")
	wrecks.append(rb)
	var late := at == Vector3.INF
	var who: Array = car.get("who", [])
	for f in who:
		old.remove_child(f)
		if late:
			f.queue_free()
		else:
			rb.add_child(f)
	old.collision_layer = 0   # (gone right now: several physics steps can run before queue_free does)
	old.queue_free()
	if late:
		m.knock(rb, Vector3(0.4, 0.6, -float(Cars.KINDS[kind]["l"]) * 0.5), Vector3(0, 0, 0.3), 6.0, id, Vector3.ZERO)
		return
	if by != null:
		# (they've parted already, on paper: not once more by the physics)
		rb.add_collision_exception_with(by)
		var wr: WeakRef = weakref(rb)
		var wt: WeakRef = weakref(by)
		get_tree().create_timer(0.2).timeout.connect(func() -> void:
			var a = wr.get_ref()
			var b = wt.get_ref()
			if a != null and b != null:
				a.remove_collision_exception_with(b))
	rb.hit(at, n * dv, dv, seed)
	rb.shove(vel, spin)
	if world.sfx != null:
		world.sfx.play_at("crash", at, clampf(-6.0 + dv, -3.0, 4.0), randf_range(0.68, 0.85))
	_bail_out(id, kind, rb, who, vel, rng)
	if world.has_method("on_city_damage"):
		world.on_city_damage("cars")
		world.on_car_wrecked(rb)


## Free roam: somebody took this car. It leaves the traffic (every peer, by its id); returns how it
## looks (null if this peer has no such car any more).
func take_car(id: int) -> Node3D:
	var car = _by_id.get(id)
	if car == null:
		return null
	cars.erase(car)
	_by_id.erase(id)
	var body: AnimatableBody3D = car["body"]
	var m: Node3D = car["model"]
	m.rotation = Vector3.ZERO
	m.lights(false)
	body.remove_child(m)
	body.collision_layer = 0
	body.queue_free()
	return m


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
