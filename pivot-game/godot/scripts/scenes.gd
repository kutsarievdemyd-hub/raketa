## What happens in the streets: somebody looks at their phone and drives into whoever's in front of them, and
## they get out and argue about it; an engine boils over; somebody runs a red light once too often; a taxi lets
## people off, the garbage is collected, the ice cream van is besieged. The host thinks it up, near enough for one
## of the movers to see it; everybody plays it for themselves (the people in it are people.gd's).
extends Node

const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const Fx = preload("res://scripts/fx.gd")
const Roads = preload("res://scripts/roads.gd")
const Lights = preload("res://scripts/lights.gd")
const Crash = preload("res://scripts/crash.gd")
const City = preload("res://scripts/city.gd")

const WHO := 4000000        # the numbers of those in them: this + 16 for every car
const EXTRA := 4100000      # and of those who only turn up

var traffic                 # traffic.gd
var world
var last: Array = []        # host: what it was
var _next := 14.0           # host: when to think of something else
var _last := {}             # ...and when each kind was last seen
var _on := {}               # car number -> [its crowd, what else has to go when it's over (nodes)]


func _people():
	return world.anchors.get("people")


# ---------------------------------------------------------------- the host thinks something up

## (twice a second)
func direct(now: float) -> void:
	if now < _next or world.players.is_empty() or _people() == null:
		return
	var ids: Array = world.players.keys()
	var one: Node3D = world.players[ids[randi() % ids.size()]]
	var at := one.global_position
	var near: Array = []
	for car in traffic.cars:
		var d: Vector3 = car.body.position - at
		var l := d.length()
		if l > 24.0 and l < 150.0 and not car.stands and car.out.is_empty() and not car.urgent and car.way.cross < 0 and car.tap == null and car.blind <= 0.0 and car.way.half > 2.5:
			near.append(car)
	near.shuffle()
	var kinds := {"argue": 40.0, "boil": 70.0, "red": 110.0, "drop": 35.0, "bins": 25.0, "cones": 60.0}
	var names: Array = kinds.keys()
	names.shuffle()
	for k: String in names:
		if now - float(_last.get(k, -60.0)) < kinds[k]:
			continue
		if call("_find_" + k, near, now):
			_last[k] = now
			_next = now + (randf_range(9.0, 22.0) if world.free_roam else randf_range(20.0, 40.0))
			return
	_next = now + 1.5


## (for the tests: this one, as soon as it can be)
func now_please(kind: String, near: Array) -> bool:
	return call("_find_" + kind, near, world.time)


func _tell(args: Array) -> void:
	last = args
	world._event_all("scene", args)


## Somebody isn't looking.
func _find_argue(near: Array, now: float) -> bool:
	for a in near:
		if a.big or a.v < 3.0:
			continue
		var b = null
		var gap := 32.0
		for o in traffic._on[a.way.no]:
			var d: float = o.u - o.reach - a.u - a.reach
			if o != a and not o.stands and d > 1.0 and d < gap and absf(o.off - a.off) < 0.7:
				gap = d
				b = o
		if b == null or b.big:
			continue
		a.tap = b
		a.till = now + 14.0
		return true
	return false


## Host: `a` has just rolled into `b`.
func tapped(a, b) -> void:
	var dv := clampf(a.v - b.v, 1.5, 3.8)
	var f: Vector3 = -a.body.basis.z
	var seed := randi()
	traffic.nudge(b, f * dv * 0.6)
	traffic.nudge(a, -f * dv * 0.7)
	world._event_all("bump", [b.id, Vector3(0.25, 0.55, b.reach), Vector3(0, 0, -1), dv + 0.6, seed, true])
	world._event_all("bump", [a.id, Vector3(-0.25, 0.55, -a.reach), Vector3(0, 0, 1), dv + 0.6, seed + 1, true])
	a.till = world.time + 34.0
	b.till = world.time + 34.0
	_tell(["argue", a.id, b.id, seed])


func _find_boil(near: Array, now: float) -> bool:
	for a in near:
		if a.big or a.kind == "car_police" or a.u < 18.0 or a.u > a.way.long - 24.0:
			continue
		var close := false
		for o in traffic._on[a.way.no]:
			close = close or o != a and absf(o.u - a.u) < 14.0
		if close:
			continue
		a.stands = true
		a.till = now + 46.0
		_tell(["boil", a.id, randi()])
		return true
	return false


## Somebody's late, the light's red, and somebody else has green.
func _find_red(near: Array, now: float) -> bool:
	for a in near:
		if a.big or a.kind in ["car_police", "car_limo"] or a.way.to < 0 or a.tour.size() < 2:
			continue
		var x: Roads.Cross = Roads.crosses[a.way.to]
		if x.lit < 0.0 or traffic._dead.has(x.no) or absf(Roads.ways[a.tour[(a.leg + 1) % a.tour.size()]].turn) > 0.5:
			continue
		var to: float = a.way.long - a.u
		var ta: float = (to + x.stop) / 13.0
		if to < 14.0 or Lights.shows(x.lit, a.way.ew, now + to / 13.0) != 0:
			continue
		var clear := true
		for o in traffic._on[a.way.no]:
			clear = clear and (o == a or o.u < a.u)
		if not clear:
			continue
		for i in x.into:
			var w: Roads.Way = Roads.ways[i]
			if w.ew == a.way.ew:
				continue
			for b in traffic._on[i]:
				if b.v < 5.0 or b.stands or b.big or absf(Roads.ways[b.tour[(b.leg + 1) % b.tour.size()]].turn) > 0.5:
					continue
				var tb: float = (w.long - b.u + x.stop) / b.v
				if absf(ta - tb) < 0.3 and Lights.shows(x.lit, w.ew, now + tb * 0.6) == 2:
					a.blind = 7.0
					return true
	return false


func _find_drop(near: Array, now: float) -> bool:
	for a in near:
		if a.kind != "car_taxi" or not _room(a):
			continue
		a.stands = true
		a.till = now + 8.0
		_tell(["drop", a.id, randi()])
		return true
	return false


func _find_bins(near: Array, now: float) -> bool:
	for a in near:
		if a.kind != "truck_garbage" or not _room(a):
			continue
		a.stands = true
		a.till = now + 15.0
		_tell(["bins", a.id, randi()])
		return true
	return false


func _find_cones(near: Array, now: float) -> bool:
	for a in near:
		if a.kind != "ice_cream" or not _room(a) or _people()._near(a.body.position, 26.0).size() < 2:
			continue
		a.stands = true
		a.till = now + 26.0
		_tell(["cones", a.id, randi()])
		return true
	return false


## (on a street with a pavement, and not right at a crossing)
func _room(a) -> bool:
	return a.way.name == "" and a.way.no < Roads.lanes and a.u > 9.0 and a.u < a.way.long - 15.0


## Host: a mover's bumped into it: out they get.
func complain(car, id: int) -> void:
	if car.out.is_empty() and not car.big:
		car.till = world.time + 13.0
		_tell(["yell", car.id, randi(), id])


# ---------------------------------------------------------------- everybody plays it

func play(args: Array) -> void:
	var a = traffic.car_of(int(args[1]))
	if a == null or _people() == null:
		return
	match String(args[0]):
		"argue":
			var b = traffic.car_of(int(args[2]))
			if b != null:
				_argue(a, b, int(args[3]))
		"boil":
			_boil(a, int(args[2]))
		"yell":
			_yell(a, int(args[2]), world.players.get(int(args[3])))
		"drop":
			_drop(a, int(args[2]))
		"bins":
			_bins(a, int(args[2]))
		"cones":
			_cones(a, int(args[2]))
		"bus":
			_bus(a, int(args[2]), args[3])


func _spot(car, x: float, z: float) -> Vector3:
	return car.body.global_transform * Vector3(x, 0.0, z)


## Whoever sits in seat `i` gets out: beside their door, for now.
func _out(car, i: int, acts: Array, then := "in"):
	var ppl = _people()
	var crew: Array = traffic.crew_of(car.id, car.kind)
	if i >= crew.size() or car.out.has(i):
		return null
	if not _on.has(car.id):
		_on[car.id] = [ppl.add_place(car.body.position, 30.0), []]
	var seat: int = traffic.seat_of(crew, i)
	var door: Vector3 = Cars.door(car.kind, seat)
	door.x = signf(door.x) * maxf(absf(door.x), car.wide + 0.42)
	var p = ppl.step_out(_on[car.id][0], WHO + car.id * 16 + i, crew[i][0], crew[i][1], _spot(car, door.x, door.z), car.body.global_rotation.y + signf(door.x) * -PI * 0.5, acts, then)
	car.out[i] = p
	if i < car.who.size():
		car.who[i].visible = false
	if world.sfx != null:
		world.sfx.play_at("door", car.body.position + Vector3(0, 0.8, 0), -8.0, randf_range(0.95, 1.1))
	return p


## [the way from the driver's door to the front (or the back) of it, and back in]
func _home(car, i := 0) -> Array:
	var seat: int = traffic.seat_of(traffic.crew_of(car.id, car.kind), i)
	var door: Vector3 = Cars.door(car.kind, seat)
	return [_spot(car, signf(door.x) * maxf(absf(door.x), car.wide + 0.42), door.z), 1.9, "", 0.0, "", null]


func _argue(a, b, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var la: float = -a.wide - 0.75
	var lb: float = -b.wide - 0.75
	# the one in front has a look at the damage first
	var q = _out(b, 0, [
		[_spot(b, lb, b.reach * 0.75), 2.4, "shock", 1.5, "argue_see", null],
		[_spot(b, lb, b.reach + 0.35), 1.6, "fist", 2.4, "argue_hit", null],
		[Vector3.INF, 0.0, "akimbo", 2.6, "", null],
		[Vector3.INF, 0.0, "point", 2.2, "argue_hit", null],
		[Vector3.INF, 0.0, "cross", 2.8, "", null],
		[Vector3.INF, 0.0, "fist", 2.0, "argue_hit" if rng.randf() < 0.6 else "", null],
		_home(b)])
	var p = _out(a, 0, [
		[Vector3.INF, 0.0, "scared", 1.8, "", null],
		[_spot(a, la, -a.reach * 0.55), 1.5, "clasp", 2.3, "argue_did", null],
		[Vector3.INF, 0.0, "akimbo", 2.4, "", null],
		[Vector3.INF, 0.0, "wave", 1.8, "argue_did", null],
		[Vector3.INF, 0.0, "akimbo", 2.6, "", null],
		[Vector3.INF, 0.0, "cross", 2.2, "argue_did" if rng.randf() < 0.5 else "", null],
		_home(a)])
	if p != null and q != null:
		p.other = q.node
		q.other = p.node


func _boil(car, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var l: float = -car.wide - 0.6
	var f: float = -car.reach - 0.75
	_out(car, 0, [
		[_spot(car, l, f), 2.0, "", 0.0, "", null],
		[_spot(car, 0.0, f), 1.6, "shock", 1.6, "boil", car.body],
		[Vector3.INF, 0.0, "akimbo", 3.5, "", car.body],
		[Vector3.INF, 0.0, "fist", 2.0, "boil", car.body],
		[_spot(car, 0.4, f - 0.5), 1.0, "phone", 9.0, "boil_phone", null],
		[_spot(car, -0.2, f), 1.0, "reach", 2.6, "", car.body],
		[Vector3.INF, 0.0, "cross", 4.0, "", car.body],
		[Vector3.INF, 0.0, "reach", 2.2, "boil_done", car.body],
		[_spot(car, l, f), 1.8, "", 0.0, "", null],
		_home(car)])
	if not _on.has(car.id):
		return
	var n: int = car.body.get_child_count()
	Fx.steam(car.body, Vector3(0.0, 0.95, -car.reach + 0.65))
	if car.body.get_child_count() > n:
		_on[car.id][1].append(car.body.get_child(n))
	car.model.apart()
	car.model.swing("Hood", 1.0, 0.7)
	if world.sfx != null:
		world.sfx.play_at("hydraulic", car.body.position, -14.0, 1.7)


func _yell(car, seed: int, by) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var l: float = -car.wide - 0.8
	var p = _out(car, 0, [
		[_spot(car, l, -0.2), 1.6, "fist", 2.0, "yell", by],
		[Vector3.INF, 0.0, "point", 1.8, "", by],
		[Vector3.INF, 0.0, "akimbo", 1.8, "yell" if rng.randf() < 0.6 else "", by],
		[Vector3.INF, 0.0, "fist", 1.4, "", by],
		_home(car)])
	if p != null and by != null:
		p.other = by


## Where the pavement is, from the car's middle: a lane is 2.6 m from the middle of the street, the kerb 6.
func _kerb(car) -> float:
	return City.HW - Roads.LANE - car.off + 1.5


func _drop(car, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var ppl = _people()
	if not _on.has(car.id):
		_on[car.id] = [ppl.add_place(car.body.position, 40.0), []]
	var who: String = ["ped_tourist", "ped_lady", "ped_business", "ped_office", "ped_student", "ped_granny", "ped_beach", "ped_pilot"][rng.randi() % 8]
	var side := _kerb(car)
	var way := 1.0 if rng.randf() < 0.5 else -1.0
	var p = ppl.step_out(_on[car.id][0], EXTRA + seed % 90000, who, rng.randi() & 0xFFFFF | 1, _spot(car, car.wide + 0.4, 0.75), car.body.global_rotation.y - PI * 0.5, [
		[_spot(car, side, 0.9), 1.4, "wave", 1.6, "taxi_out", car.body],
		[_spot(car, side + 0.4, 0.9 + way * 14.0), 1.35, "", 0.0, "", null]], "off")
	p.leap = car.body.global_basis * Vector3(0, 0, way)
	if world.sfx != null:
		world.sfx.play_at("door", car.body.position + Vector3(0, 0.8, 0), -8.0, 1.0)


func _bins(car, seed: int) -> void:
	var side := _kerb(car)
	var z: float = car.reach + 0.9
	var n := 1 if traffic.crew_of(car.id, car.kind).size() > 1 else 0
	_out(car, n, [
		[_spot(car, side, z - 0.5), 2.0, "reach", 1.2, "", null],
		[_spot(car, 0.7, z), 2.0, "carry", 0.5, "bins" if seed % 3 == 0 else "", null],
		[Vector3.INF, 0.0, "reach", 1.0, "", car.body],
		[_spot(car, side, z + 0.7), 2.0, "reach", 1.0, "", null],
		[_spot(car, 0.6, z), 2.0, "carry", 0.9, "", car.body],
		[_spot(car, car.wide + 0.5, z), 2.0, "", 0.0, "", null],
		_home(car, n)])


## Whoever's near comes running.
func _cones(car, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var ppl = _people()
	var side: float = car.wide + 0.75
	var k := 0
	var near: Array = ppl._near(car.body.position, 26.0)
	near.sort_custom(func(a, b): return (0 if a.kind in ["ped_kid", "ped_girl"] else 1) < (0 if b.kind in ["ped_kid", "ped_girl"] else 1))
	for p in near:
		if k >= 5 or not p.path or p.errand != "" or p.mood_t > 0.0 or p.panic > 0.0 or p.kind in ["ped_jogger", "ped_dog"]:
			continue
		# (round behind the van, not through it)
		var acts: Array = []
		if (car.body.global_transform.affine_inverse() * p.at).x < 0.0:
			acts.append([_spot(car, -side, car.reach + 0.9), 3.2, "", 0.0, "", null])
			acts.append([_spot(car, side, car.reach + 0.9), 3.2, "", 0.0, "", null])
		acts.append([_spot(car, side + 0.62 * k, 0.6 + 0.35 * (k % 2)), 3.2, "cheer" if k % 2 == 0 else "stand", rng.randf_range(1.5, 3.0), "cones" if k < 2 else "", car.body])
		acts.append([Vector3.INF, 0.0, "reach" if k == 0 else "stand", 3.0 + k * 1.2, "", car.body])
		acts.append([Vector3.INF, 0.0, "sip", 3.0, "", car.body])
		ppl.do_acts(p, acts, "back")
		k += 1


## At its stop. Somebody gets off; those who wait there wait for another one.
func _bus(car, seed: int, at: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var ppl = _people()
	if not _on.has(car.id):
		_on[car.id] = [ppl.add_place(car.body.position, 40.0), []]
	if world.sfx != null:
		world.sfx.play_at("hydraulic", car.body.position, -12.0, 2.2)
	var door: Vector3 = Cars.door(car.kind, 1)
	var side := _kerb(car)
	for i in 1 + rng.randi() % 3:
		var way := 1.0 if rng.randf() < 0.5 else -1.0
		var p = ppl.step_out(_on[car.id][0], EXTRA + (seed + i) % 90000, ppl.pick(traffic.RIDERS, rng), rng.randi() & 0xFFFFF | 1, _spot(car, car.wide + 0.45, door.z), car.body.global_rotation.y - PI * 0.5, [
			[Vector3.INF, 0.0, "stand", 0.3 + i * 1.5, "", null],
			[_spot(car, side - 0.4 + i * 0.5, door.z - 0.4 * i), 1.3, "", 0.0, "", null],
			[_spot(car, side + 0.4, door.z + way * 16.0), 1.35, "", 0.0, "", null]], "off")
		p.leap = car.body.global_basis * Vector3(0, 0, way)
	for p in ppl._near(at, 4.0):
		if p.id < EXTRA and not p.path and p.mood_t <= 0.0:
			p.foe = car.body
			ppl._say(p, "bus_wait")
			break


# ---------------------------------------------------------------- and it goes on

## (every tick) Is everybody back in? Then that's that.
func tick() -> void:
	if _on.is_empty():
		return
	for id: int in _on.keys():
		var car = traffic.car_of(id)
		var e: Array = _on[id]
		if car == null:
			_end(id)
			continue
		for i in car.out.keys():
			var p = car.out[i]
			if p.gone_for_good or p.errand == "run" or p.errand == "" and p.state != 1:
				car.out.erase(i)
				if i < car.who.size() and is_instance_valid(car.who[i]):
					car.who[i].visible = true
				if world.sfx != null:
					world.sfx.play_at("door", car.body.position + Vector3(0, 0.8, 0), -9.0, randf_range(0.9, 1.05))
		if car.v > 1.2 and not car.out.is_empty() and not car.stands:
			# (off without them: they'll have to run)
			for i in car.out.keys():
				var p = car.out[i]
				p.errand = "run"
				p.mood_t = 0.0
				p.clock = 0.0
				p.leap = -car.body.basis.z
		if car.out.is_empty() and not car.stands:
			_end(id)
			if car.model.pieces and car.model.bit("Hood") != null and not (car.model.bit("Hood") as Node).has_meta("detached"):
				car.model.swing("Hood", 0.0, 0.3)
		elif (e[0].people as Array).is_empty() and not car.stands:
			_end(id)


## Its car has been taken, or is a wreck: whoever's outside takes it badly.
func over(car) -> void:
	if not _on.has(car.id):
		return
	for i in car.out:
		var p = car.out[i]
		if p.gone_for_good or p.state == 1:
			continue
		p.acts = []
		p.errand = "angry"
		p.clock = 0.0
		p.mood = "shock"
		p.mood_t = 1.4
		p.foe = world.local_player()
		_people()._say(p, "driver_crash")
	_end(car.id)


func _end(id: int) -> void:
	var e: Array = _on[id]
	_on.erase(id)
	for n in e[1]:
		if is_instance_valid(n):
			n.emitting = false
			get_tree().create_timer(4.0).timeout.connect(n.queue_free)
	# (its people are still about: they go when they're out of sight)
	_people().let_go(e[0])
