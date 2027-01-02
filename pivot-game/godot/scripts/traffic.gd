## Everybody else on the road. Each has a car, a temper and somewhere to be: a drive over the whole net of roads
## (roads.gd) that ends where it began. They keep their distance, brake for what's in front of them, wait for
## green, let others go first, drive round whatever blocks their lane, and tell you what they think of you.
## The host works out what they do; the others are told where they are a few times a second, and roll on in between.
## The cars are kinematic: nothing pushes them, till something hits them hard enough to make a wreck of them.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const Karting = preload("res://scripts/karting.gd")
const Isle = preload("res://scripts/isle.gd")
const CarBody = preload("res://scripts/car_body.gd")
const Fx = preload("res://scripts/fx.gd")
const Folk = preload("res://scripts/folk.gd")
const Roads = preload("res://scripts/roads.gd")
const Lights = preload("res://scripts/lights.gd")
const Scenes = preload("res://scripts/scenes.gd")
const Rescue = preload("res://scripts/rescue.gd")
const EngineSound = preload("res://scripts/engine_sound.gd")
const Crash = preload("res://scripts/crash.gd")

## Every so often it's something bigger.
const BIG := ["bus", "truck_box", "ambulance", "truck_garbage", "bus", "ice_cream", "bus_school", "truck_fire"]
## Who drives where: [town, how many, how many crossings before they think of going home].
const HOMES := [["city", 66, 16], ["country", 7, 9], ["ring", 9, 3], ["crate", 4, 8], ["cove", 5, 8], ["palm", 7, 10], ["snow", 4, 7], ["volcano", 4, 2], ["hills", 8, 6]]
## Who's on the road there besides, in no hurry: [the how manyeth of them, what in].
const SLOW := {"country": [[3, "tractor"], [6, "tractor"]], "cove": [[4, "tractor"]], "hills": [[2, "golf_cart"], [5, "golf_cart"]]}
const FARM_PAINT := ["#2E8B4A", "#C23B2E", "#2F6DB5"]
## And who's at work off it: round and round on [island, x, z] of a field, till it's done or he is.
const FIELD_WORK := [["country", -710.0, 272.0], ["country", -846.0, -182.0], ["country", -806.0, 634.0]]
const NAMED := {"ring": "Route 66 and a half", "volcano": "Hot Foot Rd"}          # (no streets there, but a road)
## How fast they'd like to go, against what's allowed.
const TEMPER := {"ped_granny": 0.7, "ped_grandpa": 0.74, "ped_nun": 0.84, "ped_farmer": 0.86, "ped_mime": 0.82, "ped_beach": 0.9, "ped_teacher": 0.93, "ped_mayor": 0.95,
	"ped_driver": 1.12, "ped_doctor": 1.12, "ped_business": 1.2, "ped_student": 1.15, "ped_biker": 1.26, "ped_punk": 1.34, "ped_pilot": 1.16, "ped_police": 1.05}

const PUSH := 2.0         # m/s2: how somebody in no hurry pulls away...
const BRAKE := 2.8        # ...and brakes
const HARDEST := 8.5      # (for you, when you jump out in front of them)
const GAP := 2.0          # m to the one in front when everybody stands...
const HEADWAY := 1.05     # ...and s when they drive
const BESIDE := 1.9       # cars whose middles are this far apart sideways don't touch
const MIDDLE := -2.6      # blue lights drive down the middle of the street, between the rest of us
const THING := 0
const VEHICLE := 1
const SOMEBODY := 2
const STANDS := 3         # (one of us, who's in the way)
const WALKS := 4          # somebody on the zebra crossing: nobody honks at them, and nobody goes round them
const NEWS := 8           # bytes about each car


class Car extends RefCounted:
	var id := 0
	var kind := "car"
	var color := Color.WHITE
	var body: AnimatableBody3D
	var model: Node3D
	var wr := 0.34
	var reach := 2.2              # half its length, half its width
	var wide := 0.95
	var fore := 1.3               # its axles, from the middle
	var aft := 1.3
	var big := false
	# the drive
	var tour := PackedInt32Array()
	var at := PackedFloat32Array()        # where each of its ways begins, metres into the drive
	var long := 0.0
	var s := 0.0
	var leg := 0
	var way: Roads.Way
	var u := 0.0                  # how far along that way its middle is
	var kn := 0                   # (between which of the way's points its axles are: a guess)
	var kt := 0
	# how it goes
	var v := 0.0
	var a := 0.0
	var gone := 0.0               # metres its wheels have rolled
	var off := 0.0                # to the right of the lane's middle: its front wheels...
	var off_b := 0.0              # ...and the back ones, which come after
	var off_to := 0.0
	var keep := 0.0
	var mood := 1.0               # how much of a hurry
	var push := PUSH
	var top := 40.0
	var speed := 0.0              # (the same as v: for those who ask)
	var held := false             # it's standing (or about to) because of something
	var cause := -1               # ...of that: THING.., or -1: the lights, or another in front of it
	var wait := 0.0
	var patience := 2.0
	var stops := false            # a bus: where it has stopped last
	var stopped := -1.0
	var stands := false           # it isn't going anywhere for now: the others go round it
	var till := 0.0               # (until then, by the clock)
	var let_ := -1                # the way across a crossing it's been let on
	var urgent := false           # blue lights, and everybody out of the way
	var called := false           # (somebody's sent for it: rescue.gd)
	var goal := -1                # ...and wants it there: on this way, so far along it
	var goal_u := 0.0
	var sent := false             # ...and it wasn't one of us before
	var scared := 0.0
	var blind := 0.0              # it doesn't look, for so long
	var tap: Car = null           # ...and that's who it's going to run into
	var bumped := 0
	# looks and noise
	var who: Array = []
	var crewed := false
	var out := {}                 # seat -> whoever has got out of it for a moment (people.gd's Person)
	var changed := false          # it isn't on the drive it had at first
	var smooth := false
	var lean := Vector2.ZERO
	var yaw := 0.0
	var alarm := 0.0
	var beep := 0.0
	var hi := false
	var honk_cd := 0.0
	var horn := 0
	var squeal := 0.0
	var voice: Node = null
	var round_ := -1
	# online
	var told := -999.0
	var v_to := 0.0               # a guest: how fast the host's goes, and how far it is ahead of ours
	var ds := 0.0
	var flags := 0


var world: Node
var bumps: Array = []             # [position, across-x?] of the speed bumps: cars hop over them
var cars: Array[Car] = []
var lights: Lights
var all_seen := false             # (for the tests: as if somebody were watching each of them)
var _next_id := 0                 # every peer numbers the cars the same way (the town is built the same everywhere)
var _by_id: Dictionary = {}
var _on: Array = []               # who's on each way
var _busy: Array = []             # and on each crossing, or has been let on: [car, way, since when]
var _dead := {}                   # crossings whose lights are out
var _bump_at := {}                # way -> where on it the bumps are
var _stops := {}                  # way -> [how far along it a bus stop is, where that is]


## Puts everybody on the road. `loop`: round the car park at the airport; `lamps`: the traffic lights (lights.gd);
## `stops`: where the bus stops are.
func build(loop: Rect2, lamps: Array, stops: Array) -> void:
	for i in Roads.ways.size():
		_on.append([])
	for i in Roads.crosses.size():
		_busy.append([])
	for b in bumps:
		for w in Roads.ways:
			if w.line.size() == 2:
				var t := (b[0] as Vector3 - w.line[0]).dot(w.d)
				if t > 0.0 and t < w.long and absf((b[0] as Vector3 - w.line[0]).dot(w.side)) < 6.0:
					if not _bump_at.has(w.no):
						_bump_at[w.no] = []
					_bump_at[w.no].append(t)
	for p in stops:
		var near := Roads.nearest(p, 9.0)
		if not near.is_empty() and (near[0] as Roads.Way).no < Roads.lanes:
			var w: Roads.Way = near[0]
			var u: float = near[1]
			# (the lane on that side of the street)
			if (p - w.at(u)).dot(w.side) < 0.0 and w.twin >= 0:
				w = Roads.ways[w.twin]
				u = w.long - u
			if u > 4.0 and w.long - u > 8.0:
				if not _stops.has(w.no):
					_stops[w.no] = []
				_stops[w.no].append([u, p])
	var of := {}
	for x in Roads.crosses:
		of[Vector2(x.at.x, x.at.z).round()] = x.lit
	lights = Lights.new()
	lights.build(lamps, of)
	add_child(lights)
	_scenes = Scenes.new()
	_scenes.traffic = self
	_scenes.name = "Scenes"
	add_child(_scenes)
	rescue = Rescue.new()
	rescue.traffic = self
	rescue.scenes = _scenes
	rescue.name = "Rescue"
	add_child(rescue)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	for e in HOMES:
		var from: Array = Roads.lanes_of("", NAMED[e[0]]) if NAMED.has(e[0]) else Roads.lanes_of(e[0])
		if from.is_empty():
			continue
		for k in e[1]:
			var kind := Cars.pick(rng)
			if _next_id % 6 == 2:
				kind = BIG[(_next_id / 6) % BIG.size()]
			for s: Array in SLOW.get(e[0], []):
				if s[0] == k:
					kind = s[1]
			var start: int = from[(k * 7 + rng.randi() % 5) % from.size()]
			var tour := Roads.tour(start, int(e[2]) + rng.randi() % 7, rng, Cars.KINDS[kind].has("big"))
			if tour.is_empty():
				continue
			var col: String = Cars.COLORS[rng.randi() % Cars.COLORS.size()]
			_add(kind, Color(col if kind != "tractor" else FARM_PAINT[(k / 3) % 3]), tour, rng.randf(), rng)
	# and three who go round and round before the airport, looking for somebody
	var pts := PackedVector3Array()
	for p in _rounded_rect(loop, 3.4):
		pts.append(p)
	var ring := Roads.ring(pts, 6.0)
	while _on.size() < Roads.ways.size():
		_on.append([])
	for k in 3:
		var kind: String = ["car_taxi", "bus", "car_taxi"][k]
		_add(kind, Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), PackedInt32Array([ring]), (k + rng.randf_range(0.1, 0.6)) / 3.0, rng)
	for i in FIELD_WORK.size():
		var e: Array = FIELD_WORK[i]
		var line := _furrow(e[0], Vector2(e[1], e[2]))
		if line.is_empty():
			continue
		var way := Roads.ring(line, 2.6)
		while _on.size() < Roads.ways.size():
			_on.append([])
		_add("tractor", Color(FARM_PAINT[i % 3]), PackedInt32Array([way]), rng.randf(), rng)
	# and three who've been told it's a race
	var laps := Karting.route()
	if not laps.is_empty():
		laps.append(laps[0])
		var way := Roads.ring(laps, 13.0, 9.0)
		while _on.size() < Roads.ways.size():
			_on.append([])
		for k in 3:
			_add("go_kart", Color(["#D3222A", "#2E6FD8", "#FFC93C"][k]), PackedInt32Array([way]), 0.1 + 0.3 * k, rng)
	_apart()


## Round a field, a few metres inside its edge.
func _furrow(land: String, near: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	for f: Array in Isle.book(land).things.get("fields", []):
		if Vector2(f[2], f[3]).distance_to(near) > 6.0:
			continue
		var on := Vector2.from_angle(float(f[4]))
		var half := Vector2(maxf(float(f[5]) * 0.78, 6.5), maxf(float(f[6]) * 0.78, 6.5))
		for p: Vector3 in _rounded_rect(Rect2(-half + Vector2.ONE * 5.5, (half - Vector2.ONE * 5.5) * 2.0), 5.5):
			var q := Vector2(f[2], f[3]) + on * p.x + on.orthogonal() * p.z
			out.append(Vector3(q.x, Isle.height(q.x, q.y), q.y))
		# (the ground isn't flat: a point every few metres on the straight bits too)
		var fine := PackedVector3Array()
		for i in out.size() - 1:
			var n := maxi(1, int(out[i].distance_to(out[i + 1]) / 4.0))
			for k in n:
				var q := out[i].lerp(out[i + 1], float(k) / n)
				fine.append(Vector3(q.x, Isle.height(q.x, q.z), q.z))
		fine.append(fine[0])
		return fine
	return out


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


func _add(kind: String, col: Color, tour: PackedInt32Array, where: float, rng: RandomNumberGenerator) -> Car:
	var car := Car.new()
	car.id = _next_id
	_next_id += 1
	car.kind = kind
	car.color = col
	var spec: Dictionary = Cars.KINDS[kind]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("traffic", car.id)
	Cars.shapes(body, kind)
	var m := Cars.proxy(kind, col, true)
	body.add_child(m)
	car.body = body
	car.model = m
	car.wr = spec["wr"]
	car.reach = float(spec["l"]) * 0.5
	car.wide = float(spec["w"]) * 0.5
	car.fore = -m.book.axle("WheelFL")
	car.aft = m.book.axle("WheelRL")
	car.big = spec.has("big")
	car.keep = -0.5 if car.big else -0.25          # (what's parked along the kerb leaves no more room than that)
	# its driver, and what the car's good for
	var fast: float = spec.get("fast", 1.0)
	var who: String = crew_of(car.id, kind)[0][0]
	car.mood = clampf(float(TEMPER.get(who, 1.0)) * rng.randf_range(0.93, 1.07) * lerpf(1.0, fast, 0.35), 0.62, 1.5)
	car.push = PUSH * clampf(fast, 0.6, 1.5) * lerpf(0.8, 1.25, clampf(car.mood - 0.5, 0.0, 1.0)) * (0.7 if car.big else 1.0)
	if kind == "go_kart":
		car.mood = rng.randf_range(0.88, 0.99)      # (whatever Granny's like at home)
		car.push = 5.0
	car.patience = clampf(3.6 - car.mood * 1.7, 0.8, 3.0) * rng.randf_range(0.8, 1.2)
	car.top = minf(34.0 * fast, float(spec.get("top", 99.0)) * 0.72)
	car.tour = tour
	for w in tour:
		car.at.append(car.long)
		car.long += Roads.ways[w].long
	car.stops = kind == "bus"
	cars.append(car)
	_by_id[car.id] = car
	_set_at(car, car.long * where)
	car.v = car.way.fast * car.mood * 0.8
	car.speed = car.v
	car.off = car.keep if car.way.half > 2.5 else 0.0
	car.off_b = car.off
	car.off_to = car.off
	_place(car, 0.0, false)
	add_child(body)      # (once it's where it belongs)
	return car


## Nobody begins inside anybody else, or in the middle of a crossing.
func _apart() -> void:
	for turn in 12:
		var moved := false
		for w in _on.size():
			var list: Array = _on[w]
			for i in list.size():
				var a: Car = list[i]
				if a.way.cross >= 0:
					_set_at(a, a.s + a.way.long - a.u + a.reach)
					moved = true
					break
				for j in i:
					var b: Car = list[j]
					if absf(a.u - b.u) < a.reach + b.reach + 2.0:
						_set_at(a, a.s + a.reach + b.reach + 3.0)
						moved = true
						break
				if moved:
					break
		if not moved:
			break
	for car in cars:
		_place(car, 0.0, false)


# ---------------------------------------------------------------- who's at the wheel

const DRIVERS := {"ped_driver": 2.0, "ped_hair": 2.0, "ped_teacher": 2.0, "ped_doctor": 1.0, "ped_business": 2.0, "ped_lady": 2.0, "ped_office": 2.0,
	"ped_granny": 1.5, "ped_grandpa": 1.5, "ped_student": 1.5, "ped_punk": 1.0, "ped_mechanic": 1.0, "ped_farmer": 1.0, "ped_nun": 0.7, "ped_beach": 1.0,
	"ped_barista": 1.0, "ped_clerk": 1.0, "ped_mayor": 0.4, "ped_pilot": 0.4, "ped_fisher": 0.5, "ped_mime": 0.4, "ped_steward": 0.5, "ped_biker": 0.5}
const RIDERS := {"ped_girl": 2.0, "ped_kid": 1.0, "ped_granny": 1.0, "ped_grandpa": 1.0, "ped_lady": 1.0, "ped_student": 1.5, "ped_hair": 1.0, "ped_skater": 1.0}
const PUPILS := {"ped_girl": 3.0, "ped_kid": 3.0, "ped_student": 1.0}
const AT_WORK := {"car_taxi": ["ped_driver"], "car_police": ["ped_police"], "bus": ["ped_driver"], "bus_school": ["ped_driver"], "ambulance": ["ped_doctor", "ped_doctor"],
	"truck_fire": ["ped_fire", "ped_fire", "ped_fire", "ped_fire"], "truck_garbage": ["ped_worker", "ped_worker"], "truck_box": ["ped_worker", "ped_courier"], "ice_cream": ["ped_waiter"],
	"tractor": ["ped_farmer"], "golf_cart": ["ped_grandpa", "ped_business"], "go_kart": ["ped_granny"]}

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
func _crew(car: Car, near: bool) -> void:
	if near == car.crewed:
		return
	car.crewed = near
	if not near:
		for f in car.who:
			f.queue_free()
		car.who = []
		return
	var crew := crew_of(car.id, car.kind)
	for i in crew.size():
		var f: Node3D = Folk.make(crew[i][0], crew[i][1])
		f.seat_at(Cars.seat(car.kind, seat_of(crew, i)), Cars.pose(car.kind) if i == 0 else "sit" if crew[i].size() > 2 else "along", Cars.rider(car.kind))
		f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		f.visible = not car.out.has(i)
		car.body.add_child(f)
		car.who.append(f)


## The car's a wreck: whoever was in it is thrown out at once if it was bad, or climbs out in a
## moment, and has a word to say either way.
func _bail_out(id: int, kind: String, rb: RigidBody3D, who: Array, push: Vector3, rng: RandomNumberGenerator, but: Dictionary) -> void:
	var ppl = world.anchors.get("people")
	if ppl == null:
		return
	var crew := crew_of(id, kind)
	var line := rng.randi()
	for i in crew.size():
		var hard := push.length() > 13.0 and i == 0
		var wait := 0.05 if hard else rng.randf_range(1.3, 2.6) + maxf(0.0, i - 1.0) * 0.8
		if but.has(i):
			continue         # (they weren't in it)
		var f = who[i] if i < who.size() else null
		if f != null:
			f.act("crash")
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


# ---------------------------------------------------------------- where they are

func _set_at(car: Car, s: float) -> void:
	if car.way != null:
		_on[car.way.no].erase(car)
	car.s = fposmod(s, car.long)
	var i := car.at.size() - 1
	while i > 0 and car.at[i] > car.s:
		i -= 1
	car.leg = i
	car.way = Roads.ways[car.tour[i]]
	car.u = car.s - car.at[i]
	car.kn = car.way.seg(car.u)
	car.kt = car.kn
	_on[car.way.no].append(car)


## On it goes, `d` metres.
func _go(car: Car, d: float) -> void:
	car.u += d
	if car.u < 0.0 or car.u >= car.way.long:
		_on[car.way.no].erase(car)
		var n := car.tour.size()
		while car.u >= car.way.long:
			car.u -= car.way.long
			car.leg = (car.leg + 1) % n
			car.way = Roads.ways[car.tour[car.leg]]
			car.kn = 0
			car.kt = 0
		while car.u < 0.0:
			car.leg = (car.leg + n - 1) % n
			car.way = Roads.ways[car.tour[car.leg]]
			car.u += car.way.long
			car.kn = car.way.line.size()
			car.kt = car.kn
		_on[car.way.no].append(car)
	car.s = car.at[car.leg] + car.u


## The point `d` metres before its middle (or behind it), `off` to the right of the road's line.
func _along(car: Car, d: float, off: float, k := -1) -> Vector3:
	var w := car.way
	var u := car.u + d
	if u > w.long or u < 0.0:
		var leg := car.leg
		var n := car.tour.size()
		while u > w.long:
			u -= w.long
			leg = (leg + 1) % n
			w = Roads.ways[car.tour[leg]]
			k = 0
		while u < 0.0:
			leg = (leg + n - 1) % n
			w = Roads.ways[car.tour[leg]]
			u += w.long
			k = w.line.size()
	if w.d != Vector3.ZERO:
		return w.line[0] + w.d * u + w.side * off
	k = w.seg(u, k)
	_k = k
	var t := (u - w.cum[k]) / maxf(w.cum[k + 1] - w.cum[k], 0.0001)
	return (w.line[k] + w.sides[k] * off).lerp(w.line[k + 1] + w.sides[k + 1] * off, t)

var _k := 0


## Puts it where it is: both its axles on their line, so a long one cuts the corner a little.
func _place(car: Car, dt: float, near: bool) -> void:
	var nose := _along(car, car.fore, car.off, car.kn)
	car.kn = _k
	var tail := _along(car, -car.aft, car.off_b, car.kt)
	car.kt = _k
	var d := (nose - tail).normalized()
	var yaw := atan2(-d.x, -d.z)
	var p := tail + d * car.aft
	p.y += 0.01
	if _bump_at.has(car.way.no):
		for at: float in _bump_at[car.way.no]:
			var off := absf(car.u - at)
			if off < 2.2:
				p.y += 0.12 * (1.0 - off / 2.2)
	var b := Basis(Vector3.UP, yaw)
	if absf(d.y) > 0.002:
		b = b * Basis(Vector3.RIGHT, asin(clampf(d.y, -0.5, 0.5)))
	car.body.transform = Transform3D(b, p)
	if near:
		var on := _along(car, car.fore + 0.8, car.off, car.kn) - nose
		var steer := -d.signed_angle_to(on, Vector3.UP) if on.length_squared() > 0.01 else 0.0
		car.model.roll(car.gone / car.wr, clampf(steer + (car.off_to - car.off) * 0.12 * minf(1.0, car.v), -0.6, 0.6))
		if dt > 0.0 and car.alarm <= 0.0:
			# down with its nose when it brakes, and leaning out of the bends
			var turn := wrapf(yaw - car.yaw, -PI, PI) / dt
			var a := car.a if car.v > 0.3 else 0.0
			car.lean = car.lean.lerp(Vector2(clampf(a * 0.0062, -0.042, 0.022), clampf(-car.v * turn * 0.008, -0.05, 0.05)), minf(1.0, dt * 6.0))
			car.model.lean(car.lean.x, car.lean.y)
	car.yaw = yaw


# ---------------------------------------------------------------- the round

var _tick := 0
var _car_pos := PackedVector3Array()


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "traffic tick", 6.0)


func _process(delta: float) -> void:
	if lights != null and world != null:
		for x: Vector2 in lights.tick(world.time, delta):
			for y in Roads.crosses:
				if Vector2(y.at.x, y.at.z).distance_to(x) < 2.0:
					_dead[y.no] = true


func _do_physics_process(delta: float) -> void:
	if world == null:
		return
	var now: float = world.time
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
	_car_pos.resize(cars.size())
	for i in cars.size():
		_car_pos[i] = cars[i].body.position
	if host and _tick % 2 == 0:
		_gather()
	var hum: Array = []
	rescue.world = world
	for i in cars.size():
		if i >= cars.size():
			break                # (somebody's just left us: a crash)
		var car := cars[i]
		var at := _car_pos[i]
		var near2 := INF
		for e in eyes:
			near2 = minf(near2, e.distance_squared_to(at))
		# (up close it's drawn between the steps as well; from further off nobody can tell)
		if (near2 < 3600.0) != car.smooth and (near2 < 3000.0 or near2 > 4200.0):
			car.smooth = near2 < 3600.0
			if car.smooth:
				Art.smooth(car.body)
			else:
				car.body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if near2 > far2 and not all_seen:
			# nobody's there to see it: it only keeps rolling, now and then
			if (_tick + i) % 8 == 0:
				_unseen(car, delta * 8.0, host, now)
			continue
		var every := 1 if near2 < 8100.0 else 2 if near2 < 32400.0 else 4
		if (_tick + i) % every != 0:
			continue
		var dt := delta * every
		if host and (_tick + i) % 4 == 0:
			_think(car, now, delta * 4.0)
		_drive(car, dt, host)
		_place(car, dt, near2 < roll2)
		if near2 < roll2 * 3.0:
			if (_tick + i) % 4 == 0:
				var f := car.flags
				car.model.lights(f & 1 == 1, false, 3 if car.alarm > 0.0 or f & 16 else (f >> 1) & 3, f & 8 == 8)
			_noise(car, dt, near2, now)
			if near2 < 3600.0 and car.v > 0.5 or near2 < 400.0:
				hum.append([near2, car])
		elif car.voice != null:
			_sing(car, now, near2)
		_crew(car, near2 < (roll2 * 0.75 if car.crewed else roll2 * 0.6) or not car.out.is_empty())
	_hum(hum, delta)
	_scenes.world = world
	_scenes.tick()
	rescue.tick(delta)
	if host and _tick % 30 == 0:
		_scenes.direct(now)
		rescue.direct(now, eyes)
		_keep_going(now, eyes, far)


## Out of everybody's sight a car keeps its pace, and its place behind the one in front, and that's all.
func _unseen(car: Car, dt: float, host: bool, now: float) -> void:
	if host:
		_leave_crossing(car, true)
		car.flags = car.flags & 32
		car.blind = 0.0
		car.tap = null
		if car.stands and now > car.till:
			car.stands = false
		var want := (car.way.fast if car.way.pace.is_empty() else car.way.pace[car.way.seg(car.u, car.kn)]) * car.mood * 0.8
		if car.stands:
			want = 0.0
		for o: Car in _on[car.way.no]:
			if o.u > car.u and o.u - car.u < o.reach + car.reach + 4.0 + car.v:
				want = minf(want, o.v * 0.9)
		car.a = 0.0
		car.held = false
		car.wait = 0.0
		car.v = move_toward(car.v, want, 3.0 * dt)
		car.off_to = car.keep if car.way.half > 2.5 else 0.0
	_drive(car, dt, host)
	_place(car, 0.0, false)


func _drive(car: Car, dt: float, host: bool) -> void:
	var d: float
	if host:
		var was := car.v
		if was < 0.0:
			car.v = minf(0.0, was + 6.0 * dt)          # (it's been pushed back)
		else:
			car.v = clampf(was + car.a * dt, 0.0, 42.0)
			if car.v < 0.15 and car.a <= 0.0:
				car.v = 0.0
		d = (was + car.v) * 0.5 * dt
	else:
		car.a = clampf((car.v_to - car.v) * 4.0, -HARDEST, 4.0)
		car.v = move_toward(car.v, car.v_to, 9.0 * dt)
		d = car.v * dt
		if absf(car.ds) > 16.0:
			d += car.ds
			car.ds = 0.0
		else:
			var more := clampf(car.ds * 2.5 * dt, -d * 0.9 - 0.25 * dt, maxf(2.5, car.v * 0.8) * dt)
			d += more
			car.ds -= more
	car.speed = car.v
	car.gone += d
	if d != 0.0:
		_go(car, d)
	# (one that stands: the host said where, news(); a guest's may still have a bit to go)
	var late := 0.0 if host or car.v_to != 0.0 else 0.7
	if car.off != car.off_to:
		car.off = move_toward(car.off, car.off_to, dt * clampf(car.v * 0.75, late, 2.6))
	if car.off_b != car.off:
		# (the back wheels come after the front ones)
		car.off_b = lerpf(car.off_b, car.off, clampf(maxf(absf(d) * 1.4 / (car.fore + car.aft), late * dt), 0.0, 1.0))
		if absf(car.off_b - car.off) < 0.005:
			car.off_b = car.off


# ---------------------------------------------------------------- what's in the way

const CELL := 64.0
var _ob_pos := PackedVector3Array()    # whatever a car brakes for...
var _ob_r := PackedFloat32Array()      # ...how wide it is, where it's going, what it is and whose
var _ob_vel := PackedVector3Array()
var _ob_kind := PackedByteArray()
var _ob_own := PackedInt32Array()
var _ob_in := {}                       # Vector2i -> which of them are there
var _sirens: Array[Car] = []
var blue: Array[Car] = []          # ...and those that aren't ours: the police after somebody (police.gd)
var _wide: Array[Car] = []         # whoever's on the wrong side of the road, going round something
var _hit_v := 0.0                      # what _look found: how fast it's going my way, what it is and which
var _hit_kind := 0
var _hit := -1


func _put(p: Vector3, r: float, vel: Vector3, kind: int, own := -1) -> void:
	var k := _ob_pos.size()
	_ob_pos.append(p)
	_ob_r.append(r)
	_ob_vel.append(vel)
	_ob_kind.append(kind)
	_ob_own.append(own)
	var m := r + 4.0
	var x0 := floori((p.x - m) / CELL)
	var x1 := floori((p.x + m) / CELL)
	var z0 := floori((p.z - m) / CELL)
	var z1 := floori((p.z + m) / CELL)
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var q := Vector2i(x, z)
			if _ob_in.has(q):
				_ob_in[q].append(k)
			else:
				_ob_in[q] = [k]


## Every other tick, everything somebody might have to brake for (once for all of them).
func _gather() -> void:
	_ob_pos.clear()
	_ob_r.clear()
	_ob_vel.clear()
	_ob_kind.clear()
	_ob_own.clear()
	_ob_in.clear()
	for v in world.vehicles:
		if v == null:
			continue
		var vx: Transform3D = v.global_transform
		if vx.origin.y > 60.0:
			continue
		var he: Vector3 = v.hull_e
		var vel: Vector3 = v.linear_velocity
		var n := clampi(ceili(he.z / maxf(he.x, 0.5)), 1, 7)
		for i in n:
			_put(vx * Vector3(0, 0, v.hull_c.z + (0.0 if n == 1 else lerpf(-1.0, 1.0, float(i) / (n - 1)) * (he.z - he.x))), he.x + 0.1, vel, VEHICLE)
		if vel.length_squared() > 9.0:
			# (and where it's going to be in a moment)
			_put(vx * Vector3(0, 0, v.hull_c.z - he.z) + vel * 0.7, he.x, vel, VEHICLE)
	for id in world.players:
		var pl = world.players[id]
		if pl.seat < 0:
			_put(pl.global_position, 0.45, pl.velocity, SOMEBODY)
	for it in world.items:
		if not it.junk:
			_put(it.global_position, 0.6, Vector3.ZERO, THING)
	# wrecks and shoved parked cars in the lane
	for other in get_tree().get_nodes_in_group("cars_moved"):
		var ox: Transform3D = (other as Node3D).global_transform
		for z in [-1.3, 0.0, 1.3]:
			_put(ox * Vector3(0, 0, z), 0.95, Vector3.ZERO, STANDS)
	# and people lying there
	if world.anchors.get("people") != null:
		for q in world.anchors["people"].in_the_road():
			_put(q, 0.7, Vector3.ZERO, SOMEBODY)
		# (and people crossing, where they are and where they'll be in a moment)
		for q in world.anchors["people"].crossing():
			_put(q[0], 0.55, q[1], WALKS)
			_put(q[0] + q[1] * 0.9, 0.5, q[1], WALKS)
	# those of us who are in the way of the rest
	_sirens.assign(blue)
	_wide.clear()
	for car in cars:
		if car.urgent:
			_sirens.append(car)
		if car.off_to < -1.0:
			_wide.append(car)
		if car.stands or car.off_to < -1.0 or car.way.cross >= 0 and car.wait > 4.0:
			var f := -car.body.basis.z
			var n := 3 if car.reach < 3.0 else 5
			for i in n:
				_put(car.body.position + f * lerpf(-1.0, 1.0, float(i) / (n - 1)) * (car.reach - car.wide), car.wide, f * car.v, STANDS, car.id)


## How far ahead (from its middle) the first thing in its way is, if it keeps `off` beside its line: INF if there's
## nothing between `from` and `to`.
func _look(car: Car, off: float, from: float, to: float) -> float:
	var at := car.body.position
	var f := -car.body.basis.z
	var end := at + f * to
	var near: Array = []
	var lo := INF
	var hi := -INF
	var seen := {}
	for q in [Vector2i(floori(at.x / CELL), floori(at.z / CELL)), Vector2i(floori(end.x / CELL), floori(end.z / CELL)),
			Vector2i(floori(at.x / CELL), floori(end.z / CELL)), Vector2i(floori(end.x / CELL), floori(at.z / CELL))]:
		if seen.has(q) or not _ob_in.has(q):
			continue
		seen[q] = true
		for k: int in _ob_in[q]:
			if _ob_own[k] == car.id:
				continue
			# (in a race nobody brakes for the others: that's what the bumpers are for)
			if car.kind == "go_kart" and _ob_kind[k] == VEHICLE and _ob_vel[k].length_squared() > 2.0:
				continue
			var d := _ob_pos[k] - at
			var l := Vector2(d.x, d.z).length()
			if l > to + 3.0 or absf(d.y) > 3.0 or near.has(k):
				continue
			var fwd := d.dot(f)
			if fwd < from - 2.5:
				continue
			near.append(k)
			lo = minf(lo, fwd * 0.7 - 2.0)
			hi = maxf(hi, l * 1.25 + 2.0)
	if near.is_empty():
		return INF
	var x := maxf(from, lo)
	to = minf(to, hi)
	while x <= to:
		var p := _along(car, x, off, car.kn)
		for k: int in near:
			var q := _ob_pos[k]
			var r := car.wide + _ob_r[k] + 0.22
			var dx := p.x - q.x
			var dz := p.z - q.z
			if dx * dx + dz * dz < r * r and absf(p.y - q.y) < 2.6:
				var d := (_along(car, x + 0.5, off, car.kn) - p).normalized()
				_hit_v = maxf(0.0, _ob_vel[k].dot(d))
				_hit_kind = _ob_kind[k]
				_hit = k
				return maxf(from, x - _ob_r[k] * 0.6)
		x += 1.3
	return INF


# ---------------------------------------------------------------- what they make of it

## Host: some fifteen times a second each of them looks up from the phone.
func _think(car: Car, now: float, dt: float) -> void:
	var w := car.way
	var v := car.v
	var mine := car.reach
	var street := w.half > 2.5
	var usual := car.keep if street else 0.0
	var blue := car.urgent and (street or w.cross >= 0) and car.off_to < -0.6
	if blue and car.off_to > MIDDLE - 0.3:
		usual = MIDDLE
	var round_it := car.off_to < usual - 0.6            # (it's going round something)
	if car.let_ >= 0:
		_leave_crossing(car, false)
	car.urgent = (car.called or car.kind in ["ambulance", "truck_fire"]) and not car.stands and _on_call(car, now)
	if car.blind > 0.0:
		_blindly(car, dt)
		return
	var mood := car.mood
	if car.scared > 0.0:
		car.scared -= dt
		mood = 1.7
	elif car.urgent:
		mood = maxf(mood, 1.45)
	var want := minf((w.fast if w.pace.is_empty() else w.pace[w.seg(car.u, car.kn)]) * mood, car.top)
	if car.stands:
		if now > car.till and (car.out.is_empty() or now > car.till + 15.0):
			car.stands = false
		else:
			want = 0.0
	elif car.goal >= 0:
		var d := _to_goal(car, w)
		if d > -4.0 and d < 60.0:
			want = minf(want, sqrt(0.05 + 2.0 * Roads.EASE * maxf(d, 0.0)))
			if d < 0.9 and v < 1.0:
				rescue.arrived(car)
		if car.goal >= 0 and v < 0.4 and car.wait > 2.5 and rescue.close_by(car):
			rescue.arrived(car)          # (no way through: the rest on foot)
	if _bump_at.has(w.no):
		for at: float in _bump_at[w.no]:
			var d := at - car.u - car.fore
			if d > -car.fore - car.aft - 0.5 and d < 30.0:
				want = minf(want, sqrt(8.0 * mood + 2.0 * Roads.EASE * maxf(d - 1.0, 0.0)))
	if car.stops and _stops.has(w.no) and not car.stands:
		for e: Array in _stops[w.no]:
			var d: float = float(e[0]) - car.u - mine + 1.6        # (its front door at the shelter)
			if d < -4.0 or absf(car.stopped - float(e[0])) < 0.1:
				continue
			want = minf(want, sqrt(0.05 + 2.0 * Roads.EASE * maxf(d, 0.0)))
			if d < 0.8 and v < 0.8:
				car.stopped = e[0]
				car.stands = true
				car.till = now + 7.5
				world._event_all("scene", ["bus", car.id, randi(), e[1]])
	var side := car.off_to
	# who's in front of me on this stretch?
	var gap := INF
	var gv := 0.0
	var who: Car = null
	for o: Car in _on[w.no]:
		if o != car and o.u > car.u and absf(o.off - side) < (BESIDE if not blue else car.wide + o.wide + 0.1):
			var d := o.u - o.reach - car.u - mine
			if d < gap:
				gap = d
				gv = o.v
				who = o
	if car.tap != null and _taps(car, want):
		return
	# and further on: crossings, bends, and whoever's there
	var see := clampf(v * v * 0.2 + v * 1.3 + 9.0, 14.0, 115.0)
	var line := INF
	var blink := 0
	if w.cross >= 0 and absf(w.turn) > 0.5:
		blink = 2 if w.turn > 0.0 else 1
	var d0 := w.long - car.u
	var leg := car.leg
	var prev := w
	var n := car.tour.size()
	if n > 1:
		while d0 - mine < see and d0 < gap:
			leg = (leg + 1) % n
			var nx := Roads.ways[car.tour[leg]]
			var to := d0 - mine
			if nx.cross >= 0:
				if absf(nx.turn) > 0.5 and to < 30.0 and blink == 0:
					blink = 2 if nx.turn > 0.0 else 1
				if car.let_ == nx.no and to > 0.5 and not car.urgent and v * v < 8.0 * to and (_make_way(nx.cross, prev) or Roads.crosses[nx.cross].lit >= 0.0 \
						and not _dead.has(nx.cross) and Lights.shows(Roads.crosses[nx.cross].lit, prev.ew, now) == 0):
					_leave_crossing(car, true)        # (it's turned red meanwhile, and there's still room to stop)
				if car.let_ != nx.no and not _may(car, prev, nx, to, now) or blue and to > -0.5 and _cut_off(car, prev, nx):
					line = to
					break
				for l in prev.links:
					if l != nx.no:
						# (somebody who's off another way, but hasn't got out of ours yet)
						for o: Car in _on[l]:
							if o.u - o.reach < 1.5 and o != car:
								var d := d0 + o.u - o.reach - mine
								if d < gap:
									gap = d
									gv = o.v * 0.7
									who = o
				var fast := nx.fast * minf(mood, 1.2)
				if fast < want:
					want = minf(want, sqrt(fast * fast + 2.0 * Roads.EASE * maxf(to - 1.0, 0.0)))
				if Roads.crosses[nx.cross].lit < 0.0 and prev.half > 2.5 and prev.fast < 12.0 and Roads.crosses[nx.cross].arms > 2:
					want = minf(want, sqrt(30.0 * mood + 2.0 * Roads.EASE * maxf(to, 0.0)))
			elif not nx.pace.is_empty() and nx.pace[0] * mood < want:
				want = minf(want, sqrt(pow(nx.pace[0] * mood, 2.0) + 2.0 * Roads.EASE * maxf(to, 0.0)))
			for o: Car in _on[nx.no]:
				if o != car and (nx.cross >= 0 or absf(o.off - side) < (BESIDE if not blue else car.wide + o.wide + 0.1)):
					var d := d0 + o.u - o.reach - mine
					if d < gap:
						gap = d
						gv = o.v
						who = o
			d0 += nx.long
			prev = nx
	car.cause = -1
	var close := GAP
	if who != null and gap < line and (who.stands or car.urgent and who.v < 4.0):
		car.cause = STANDS
		close = 4.6
	# and everything else that can be in the way of a car
	if not _ob_pos.is_empty():
		var most := minf(minf(see, 62.0), minf(gap, line))
		var d := _look(car, side, mine + 0.3, mine + most)
		if d < INF and d - mine < gap:
			gap = d - mine
			gv = _hit_v
			who = null
			car.cause = _hit_kind
			close = 4.6 if gv < 1.0 else 3.0
	# somebody with a siren wants past: to the side, and slowly
	if car.urgent:
		# (down the middle; back to its own side once it's nearly there)
		if street and not round_it and not car.stands:
			var mid := w.twin >= 0 if w.cross < 0 else absf(w.turn) < 0.5 and Roads.ways[w.to].twin >= 0
			if car.goal == w.no and car.goal_u - car.u < 22.0:
				mid = false
			for o in _wide:
				# (somebody's coming down the middle the other way: one of us, perhaps)
				var d := o.body.position - car.body.position
				var f := -car.body.basis.z
				if o != car and d.dot(f) > -4.0 and d.dot(f) < 60.0 and absf(d.cross(f).y) < 6.0 and (-o.body.basis.z).dot(f) < -0.6:
					mid = false
			usual = MIDDLE if mid else car.keep
	elif w.cross < 0 and not _sirens.is_empty() and not round_it:
		for o in _sirens:
			var d := o.body.position - car.body.position
			var f := -car.body.basis.z
			var on := d.dot(f)
			if absf(on) > 48.0 or absf(d.cross(f).y) > 9.0 or absf(d.y) > 3.0:
				continue
			var with_us := (-o.body.basis.z).dot(f)
			if with_us > 0.6 and on < 5.0 or with_us < -0.6 and on > -3.0:
				want = minf(want, 2.2 if with_us > 0.0 else 4.0)
				usual += 0.25
				break
	# round it, if it won't move
	if round_it:
		want = minf(want, 9.0 if car.urgent else 5.2 * minf(mood, 1.2))
		blink = 1
		if not _next_to(car) and _look(car, usual, -mine - 1.0, mine + 6.5) == INF:
			car.off_to = usual
	elif car.off_to != usual and not car.stands and not (blue and usual > car.off_to + 0.5 and _next_to(car)):
		car.off_to = usual
	if car.cause == WALKS and gap < 11.0:
		pass
	elif car.cause >= 0 and gap < 11.0 and v < 3.0 and gv < 0.8 and not car.stands:
		car.wait += dt
		if car.wait > (car.patience if not car.urgent else 0.3) and w.cross < 0 and street and not round_it:
			_go_round(car, gap)
	elif line < 3.0 and v < 0.4:
		car.wait += dt
	else:
		car.wait = maxf(0.0, car.wait - dt * 2.0)
	# (Treiber's way of putting it: as fast as you like, but never closer than you can brake)
	var ease_ := 2.0 * sqrt(car.push * BRAKE)
	var a := car.push * (1.0 - pow(v / maxf(want, 0.2), 4.0))
	a = maxf(a, -BRAKE - 1.0)
	if want <= 0.0:
		a = -4.5
	if gap < INF:
		var g := close + maxf(0.0, v * HEADWAY / clampf(mood, 0.8, 1.3) + v * (v - gv) / ease_)
		a = minf(a, car.push * (1.0 - pow(v / maxf(want, 0.2), 4.0) - pow(g / maxf(gap, 0.1), 2.0)))
	if line < INF:
		var g := 0.7 + maxf(0.0, v * 0.4 + v * v / ease_)
		a = minf(a, car.push * (1.0 - pow(g / maxf(line, 0.1), 2.0)))
	car.a = clampf(a, -HARDEST, car.push)
	car.held = v < 0.6 and (gap < 6.0 or line < 4.0 or car.stands)
	car.flags = (1 if car.a < -0.7 or v < 0.3 else 0) | blink << 1 | (8 if car.urgent or car.called or car.kind == "car_police" and car.cause >= 0 and car.held else 0) \
		| (16 if car.stands else 0) | (car.flags & 32) | (64 if car.urgent else 0)
	if v < 1.0 and car.cause >= 0 and car.wait > 1.4:
		car.honk_cd -= dt
		if car.honk_cd <= 0.0:
			car.honk_cd = randf_range(2.2, 5.0) / clampf(mood, 0.7, 1.3)
			car.flags ^= 32


## "It was green!" Through a red light, foot down.
func _blindly(car: Car, dt: float) -> void:
	car.blind -= dt
	car.a = clampf((13.5 - car.v) * 3.0, 0.0, 5.5)
	car.held = false
	car.cause = -1
	car.flags = car.flags & 32
	car.off_to = car.keep
	if car.way.cross < 0 and car.u < car.way.long * 0.5 and car.blind < 4.0:
		car.blind = 0.0        # (that was close)
		return
	# whom does it hit?
	var bx := car.body.transform
	var mine: PackedVector2Array = Crash._lay(bx, Crash.plan(car.kind))
	for o in cars:
		if o == car or o.body.position.distance_squared_to(bx.origin) > pow(o.reach + car.reach + 0.5, 2.0):
			continue
		var ox := o.body.transform
		var rel := -bx.basis.z * car.v + ox.basis.z * o.v
		var met: Dictionary = Crash.touch(mine, Crash._lay(ox, Crash.plan(o.kind)), rel)
		if not met.is_empty():
			_crash(car, o, met, rel)
			return


## Host: two of us in the same place: neither will drive on.
func _crash(a: Car, b: Car, met: Dictionary, rel: Vector3) -> void:
	var n: Vector3 = met["n"]
	var vn := maxf(rel.dot(n), 4.0)
	var c: Vector2 = met["at"]
	var ax := a.body.transform
	var bx := b.body.transform
	var at := Vector3(c.x, bx.origin.y + 0.6, c.y)
	var sa: Dictionary = Cars.KINDS[a.kind]
	var sb: Dictionary = Cars.KINDS[b.kind]
	var got: Array = Crash.share(at, n, vn, ax.origin, sa["mass"], Vector2(a.wide, a.reach), bx.origin, sb["mass"], Vector2(b.wide, b.reach))
	var j: float = got[0]
	var va := -ax.basis.z * a.v * 0.85 - n * (j / float(sa["mass"]))
	var vb := -bx.basis.z * b.v * 0.85 + n * (j / float(sb["mass"]))
	world.wreck_traffic(a.id, ax, va + Vector3(0, 0.6, 0), Vector3(0, float(got[1]) * 0.8, 0), at, -n, clampf(j / float(sa["mass"]) * 1.1, 3.0, 16.0), randi(), null, 0.35, 0.8)
	world.wreck_traffic(b.id, bx, vb + Vector3(0, 0.8, 0), Vector3(0, float(got[2]) * 0.8, 0), at, n, clampf(j / float(sb["mass"]) * 1.1, 3.0, 16.0), randi(), null, 0.35, 0.8)
	world._event_all("upset", [at])


## It hasn't noticed that `car.tap` in front of it brakes, till it's nearly too late. True: that's all it thinks about.
func _taps(car: Car, want: float) -> bool:
	var o := car.tap
	if not o in cars or o.way != car.way or world.time > car.till or o.stands:
		car.tap = null
		return false
	var gap := o.u - o.reach - car.u - car.reach
	var v := car.v
	if gap < 0.12:
		car.tap = null
		if v - o.v > 0.5:
			_scenes.tapped(car, o)
			return true
		return false
	var hit := o.v + 2.7
	car.a = car.push * 1.2 if v < maxf(want, o.v + 3.2) else 0.0
	if v > hit and (v * v - hit * hit) / (2.0 * gap) > 6.0:
		car.a = -minf((v * v - hit * hit) / (2.0 * gap), HARDEST)
	car.held = false
	car.flags = (1 if car.a < -0.7 else 0) | (car.flags & 32)
	return true


## Is one of the others level with it, so that it can't get back into its lane?
func _next_to(car: Car) -> bool:
	for o: Car in _on[car.way.no]:
		if o != car and absf(o.off - car.off_to) >= BESIDE and absf(o.u - car.u) < o.reach + car.reach + 2.5:
			return true
	return false


func _go_round(car: Car, gap: float) -> void:
	var mine := car.reach
	for off: float in [-1.3, -2.3, -3.3, -4.3]:
		if off > car.keep - 0.5 or _look(car, off, mine - 0.6, mine + gap + 9.0) < INF:
			continue
		if off < -1.0 and not _oncoming_free(car, gap + 13.0 + mine):
			return
		car.off_to = off
		return


## Nobody coming the other way for the next `d` metres?
func _oncoming_free(car: Car, d: float) -> bool:
	if car.way.twin < 0:
		return false
	var t := Roads.ways[car.way.twin]
	var me := t.long - car.u
	for o: Car in _on[t.no]:
		if o.u < me + car.reach and o.u > me - d - o.v * 4.0 - o.reach:
			return false
	if me - d < 10.0:
		for e in _busy[t.from]:
			if Roads.ways[e[1]].to == t.no:
				return false
	var at := car.body.position
	var f := -car.body.basis.z
	for k in _ob_pos.size():
		if _ob_vel[k].dot(f) < -2.0:
			var o := _ob_pos[k] - at
			if o.dot(f) > 0.0 and o.dot(f) < d + 30.0 and absf(o.cross(f).y) < 7.0:
				return false
	return true


## How far it still has to go to where it's wanted, if that's on this way or on one of the next two (else INF).
func _to_goal(car: Car, w: Roads.Way) -> float:
	var l := -car.u
	for k in 3:
		var o := w if k == 0 else Roads.ways[car.tour[(car.leg + k) % car.tour.size()]]
		if o.no == car.goal:
			return l + car.goal_u
		l += o.long
	return INF


## Blue lights, down the middle: is somebody beside it on the lane about to turn left, right across its way?
func _cut_off(car: Car, lane: Roads.Way, link: Roads.Way) -> bool:
	if car.way != lane:
		return false
	for o: Car in _on[lane.no]:
		if o != car and o.let_ >= 0 and o.let_ != link.no and o.u > car.u - o.reach - 2.0 and Roads.ways[o.let_].turn < link.turn - 0.3:
			return true
	return false


## Is there a siren on its way to that crossing? (On a wide road it gets past those who wait in front of it.)
func _make_way(x: int, lane: Roads.Way) -> bool:
	for o in _sirens:
		if o.way.cross < 0 and o.way.to == x and o.way.long - o.u < 50.0 and (o.way != lane or lane.twin >= 0 and lane.half > 2.5):
			return true
	return false


## May it go across, `to` metres from the line?
func _may(car: Car, lane: Roads.Way, link: Roads.Way, to: float, now: float) -> bool:
	var x := Roads.crosses[link.cross]
	var lit := x.lit >= 0.0 and not _dead.has(x.no)
	if link.foes.is_empty() and not lit:
		return true
	var v := car.v
	if to > -1.2:
		if lit and not car.urgent:
			var c := Lights.shows(x.lit, lane.ew, now)
			if c == 0:
				return false
			if c == 1 and to > v * v / 9.0 and (car.mood < 1.18 or to > v * (Lights.left(x.lit, lane.ew, now) + 0.3)):
				return false
		if to > v * v / (2.0 * BRAKE) + v * 0.4 + 5.0:
			return true          # (it's a while yet)
		# is there somewhere to go?
		if not car.urgent or lane.half <= 2.5:
			for o: Car in _on[link.to]:
				if o.u - o.reach < car.reach * 2.0 + 1.6 and o.v < 3.0:
					return false
		# a siren goes before everybody
		if not car.urgent and _make_way(x.no, lane):
			return false
	var busy: Array = _busy[x.no]
	for e in busy:
		if e[0] != car and link.foes.has(e[1]):
			if now - float(e[2]) > 15.0 and (e[0] as Car).way.no != e[1]:
				continue         # (whoever that is, they've been asleep)
			if to > -1.2 or now - float(e[2]) > 2.0:
				return false
	if lit and link.turn < -0.5 and to > -1.2 and car.wait < 14.0 and not car.urgent:
		# across the others' way: they go first
		for i in x.into:
			var l := Roads.ways[i]
			if i == lane.no or l.ew != lane.ew:
				continue
			for o: Car in _on[i]:
				var od := l.long - o.u - o.reach
				if od < 5.0 + o.v * 3.0 and not o.stands and o.wait < 6.0 and link.foes.has(o.tour[(o.leg + 1) % o.tour.size()]):
					return false
	if not lit and not car.urgent and to > -1.2:
		# no lights: the bigger road first, then whoever's been waiting longest
		for i in x.into:
			if i == lane.no:
				continue
			var l := Roads.ways[i]
			for o: Car in _on[i]:
				var od := l.long - o.u - o.reach
				if od > o.v * 3.2 + 3.0 or o.let_ >= 0 and Roads.ways[o.let_].cross == x.no:
					continue
				var on: int = o.tour[(o.leg + 1) % o.tour.size()]
				if not link.foes.has(on) or o.wait > 9.0:
					continue
				if l.fast > lane.fast + 3.0 or od < 3.0 and o.wait > car.wait + 0.8:
					return false
	if car.let_ >= 0:
		_leave_crossing(car, true)
	busy.append([car, link.no, now])
	car.let_ = link.no
	return true


## Its tail is off the crossing: the next, please.
func _leave_crossing(car: Car, anyway: bool) -> void:
	if car.let_ < 0:
		return
	var l := Roads.ways[car.let_]
	if not anyway and (car.way.no == l.no or car.way.no == l.from or car.u < car.reach + 0.4 and car.way.no == l.to):
		return
	var busy: Array = _busy[l.cross]
	for i in range(busy.size() - 1, -1, -1):
		if busy[i][0] == car:
			busy.remove_at(i)
	car.let_ = -1


# ---------------------------------------------------------------- what you hear of them

func _noise(car: Car, dt: float, near2: float, now: float) -> void:
	var at := car.body.position + Vector3(0, 1, 0)
	if car.alarm > 0.0:
		car.alarm -= dt
		car.beep -= dt
		if car.beep <= 0.0 and world.sfx != null:
			car.beep = 0.4
			car.hi = not car.hi
			world.sfx.play_at("honk", at, -8.0, 1.26 if car.hi else 1.0)
		# the car rocks on its springs while it whines
		car.model.lean(0.0, sin(car.alarm * 22.0) * 0.025 * minf(1.0, maxf(car.alarm, 0.0)))
	# the horn: that bit changes with every honk
	if car.flags & 32 != car.horn:
		car.horn = car.flags & 32
		if near2 < 10000.0 and world.sfx != null:
			if car.big:
				world.sfx.play_at("airhorn", at + Vector3(0, 1, 0), -13.0, 1.12 + (car.id % 7) * 0.03)
			else:
				world.sfx.play_at("honk", at, -6.0, 0.9 + (car.id % 11) * 0.03)
	# brakes, slammed on
	car.squeal -= dt
	if car.a < -6.2 and car.v > 4.5 and car.squeal <= 0.0 and near2 < 6400.0 and world.sfx != null:
		car.squeal = 1.6
		world.sfx.play_at("screech", at, -9.0 + minf(5.0, car.v * 0.3), randf_range(0.9, 1.1) * (0.8 if car.big else 1.0))
	if near2 < 4900.0 or car.voice != null:
		_sing(car, now, near2)


## Blue lights: whoever's been called somewhere.
func _on_call(car: Car, now: float) -> bool:
	return car.called or int(now / 24.0 + float(car.id)) % 3 == 0


## What you hear of it coming: a siren, or the same eight notes all summer.
func _sing(car: Car, now: float, near2: float) -> void:
	if car.kind == "ice_cream":
		var round_ := int(now / 17.0 + float(car.id) * 0.37)
		if near2 < 2500.0 and car.round_ != round_ and world.sfx != null:
			car.round_ = round_
			world.sfx.play_at("chimes", car.body.global_position + Vector3(0, 2.6, 0), -7.0, 1.0)
		return
	if not car.kind in Cars.SIRENS:
		return
	var on := near2 < 10000.0 and car.flags & 64 == 64
	if on and car.voice == null:
		car.voice = Cars.siren(car.body)
	elif not on and car.voice != null:
		if is_instance_valid(car.voice):
			car.voice.queue_free()
		car.voice = null


## The engines of the few that are nearest: a handful of them, lent to whoever drives by.
var _engines: Array = []       # [EngineSound, for big ones?, whose]
const GEARS := [0.0, 4.5, 8.5, 13.5, 19.5, 27.0, 40.0]

func _hum(near: Array, dt: float) -> void:
	if world.sfx == null:
		return
	if _engines.is_empty():
		if near.is_empty():
			return
		for big: bool in [false, false, false, true]:
			var e := EngineSound.new()
			add_child(e)
			e.setup("truck" if big else "car", 2.6 if big else 2.0, 55.0)
			e.volume_db = -7.0
			_engines.append([e, big, null])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var free: Array = []
	var taken := {}
	for e in _engines:
		var c: Car = e[2]
		var still := false
		if c != null and is_instance_valid(c.body):
			for q in near:
				if q[1] == c and q[0] < 4200.0:
					still = true
					break
		if still:
			taken[c] = true
			var n: EngineSound = e[0]
			n.position = c.body.position + Vector3(0, 0.6, 0)
			var g := 1
			while g < GEARS.size() - 1 and c.v > GEARS[g]:
				g += 1
			var lo: float = GEARS[g - 1]
			var x := (c.v - lo) / (float(GEARS[g]) - lo)
			var want := lerpf(1500.0 if g > 1 else 900.0, 3100.0, x) if not e[1] else lerpf(950.0 if g > 1 else 650.0, 1750.0, x)
			n.rpm = lerpf(n.rpm, want * (1.0 + 0.1 * clampf(c.a, -0.5, 1.0)), minf(1.0, dt * 7.0))
			n.effort = clampf(0.35 + c.a * 0.4, 0.0, 1.0)
			n.running = true
		else:
			(e[0] as EngineSound).running = false
			if (e[0] as EngineSound).quiet():
				e[2] = null
				free.append(e)
	for e in free:
		for q in near:
			var c: Car = q[1]
			if c.big == e[1] and not taken.has(c):
				taken[c] = true
				e[2] = c
				break


## The driver has opinions about your driving (out loud).
func _driver_yells(body: Node3D, group := "driver_crash") -> void:
	if world == null or world.get("voice") == null or body == null:
		return
	body.set_meta("bubble_h", 1.9)
	world.voice.at(body, group, world.voice.pick(group), "Driver", Color("#FF9A8A"))


# ---------------------------------------------------------------- when somebody hits them

var wrecks: Array = []


## Host: car `car` has been given a push of `dv` (m/s, a direction), but not enough to knock it off the road.
func nudge(car: Car, dv: Vector3) -> void:
	var f := -car.body.basis.z
	car.bumped = _tick + 40
	car.v = clampf(car.v + dv.dot(f), -3.0, 30.0)
	car.off_to = clampf(car.off + dv.dot(car.body.basis.x) * 0.12, -4.0, 1.2)
	car.off = car.off_to
	car.stands = true
	# (a bit of pushing is what karts are for)
	car.till = maxf(car.till, world.time + (0.7 if car.kind == "go_kart" else 7.0))
	car.a = 0.0


## Every peer: car `id` got a bump: it stands there with a dent and its alarm on, and its driver
## has something to say about it.
func bump(id: int, p: Vector3, n: Vector3, dv: float, seed: int, quietly := false) -> void:
	var car: Car = _by_id.get(id)
	if car == null:
		return
	var body := car.body
	car.model.lean(0.0, 0.0)
	if car.kind == "go_kart":
		quietly = true
		dv *= 0.4
		if randf() < 0.35:
			_driver_yells(body)
	car.model.knock(body, p, n * clampf(0.03 + (dv - 1.4) * 0.05, 0.04, 0.2), dv + 0.8, seed, Vector3.ZERO)
	if not quietly:
		car.alarm = 4.0
	if world.sfx != null:
		world.sfx.play_at("crunch", body.global_transform * p, -7.0 + dv, randf_range(0.95, 1.2))
	Fx.dust(self, body.global_transform * p, 0.6)
	if not quietly:
		_driver_yells(body)


## Every peer: a crash right next to it: the nearest car's alarm goes off, and the others get out of there.
func upset(pos: Vector3) -> void:
	var best: Car = null
	var best_d := 7.0
	for car in cars:
		var d := car.body.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = car
		if d < 45.0:
			car.scared = maxf(car.scared, 5.0)
	if best == null:
		return
	best.alarm = 6.0
	_driver_yells(best.body)


## Every peer: car `id` was hit while it was at `xf`, and is a wreck from now on: a real car body,
## flying off at `vel`, spinning by `spin`, with a dent at `at` where it was pushed along `n` by
## `dv`, `deep` metres, by something that reached `wide` to either side (crash.gd). Only the first two: that's
## what we find when we come later.
func wreck(id: int, xf: Transform3D, vel := Vector3.ZERO, spin := Vector3.ZERO, at := Vector3.INF, n := Vector3.ZERO, dv := 0.0, seed := 0, _by: Node3D = null, deep := -1.0, wide := 0.0) -> void:
	var car: Car = _by_id.get(id)
	if car == null:
		return
	_off_the_list(car)
	var old := car.body
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kind := car.kind
	var rb := CarBody.new()
	rb.name = "Wreck"
	var m := car.model
	m.lean(0.0, 0.0)
	old.remove_child(m)
	m.lights(false)
	m.rolls = false
	rb.setup(m, kind)
	rb._counted = true  # billed below, once
	rb.set_meta("color", car.color)
	if car.sent:
		rb.set_meta("sent", [id, kind, car.tour, car.s])      # (street.gd: whoever comes late has never heard of this one)
	add_child(rb)
	rb.global_transform = xf
	Art.smooth(rb)
	world.street.add_wreck(id, rb)
	rb.add_to_group("cars_moved")
	wrecks.append(rb)
	var late := at == Vector3.INF
	var who := car.who
	for i in who.size():
		old.remove_child(who[i])
		if late or car.out.has(i):
			who[i].queue_free()
		else:
			rb.add_child(who[i])
	old.collision_layer = 0   # (gone right now: several physics steps can run before queue_free does)
	old.queue_free()
	if late:
		m.knock(rb, Vector3(0.4, 0.6, -float(Cars.KINDS[kind]["l"]) * 0.5), Vector3(0, 0, 0.3), 6.0, id, Vector3.ZERO)
		return
	rb.hit(at, n * dv, dv, seed, deep, wide)
	rb.shove(vel, spin)
	if world.sfx != null:
		world.sfx.play_at("crash", at, clampf(-6.0 + dv, -3.0, 4.0), randf_range(0.68, 0.85))
	_bail_out(id, kind, rb, who, vel, rng, car.out)
	if world.multiplayer.is_server():
		if rng.randf() < 0.7:
			rescue.wanted("car_police", xf.origin, "report", "", 7.0)
		if dv > 6.0 and rng.randf() < 0.5:
			rescue.wanted("ambulance", xf.origin, "medic", "", 3.0)
	if world.has_method("on_city_damage"):
		world.on_city_damage("cars")
		world.on_car_wrecked(rb)


## It's no longer one of us. (How it was made is kept: there'll be another like it one day.)
func _off_the_list(car: Car) -> void:
	_leave_crossing(car, true)
	_by_id.erase(car.id)
	var i := cars.find(car)
	cars.remove_at(i)
	if i < _car_pos.size():
		_car_pos.remove_at(i)
	_on[car.way.no].erase(car)
	_sirens.erase(car)
	_wide.erase(car)
	if _gone.size() < 200 and not car.sent:
		_gone.append(car.id)
		_made[car.id] = [car.kind, car.color, car.tour, world.time if world != null else 0.0]
	_scenes.over(car)
	_were_out[car.id] = car.out.keys()


## Which of those in it weren't in it when it left us (seats).
func were_out(id: int) -> Array:
	return _were_out.get(id, [])

var _were_out := {}


## Free roam: somebody took this car. It leaves the traffic (every peer, by its id); returns how it
## looks (null if this peer has no such car any more).
func take_car(id: int) -> Node3D:
	var car: Car = _by_id.get(id)
	if car == null:
		return null
	_off_the_list(car)
	var m := car.model
	m.lean(0.0, 0.0)
	m.lights(false)
	car.body.remove_child(m)
	car.body.collision_layer = 0
	car.body.queue_free()
	return m


## The traffic car nearest `pos` that's within `reach` of its side: [Car or null, distance].
func car_near(pos: Vector3, reach: float) -> Array:
	var best: Car = null
	var best_d := INF
	for car in cars:
		if car.body.position.distance_squared_to(pos) > 100.0:
			continue
		var l := car.body.global_transform.affine_inverse() * pos
		var d := Vector2(maxf(0.0, absf(l.x) - car.wide), maxf(0.0, absf(l.z) - car.reach)).length()
		if d < reach and d < best_d and absf(l.y) < 2.5:
			best_d = d
			best = car
	return [best, best_d]


## Whoever's within `r` of `p` is somewhere else now (for the tests, and for whoever needs the road to themselves).
func clear(p: Vector3, r: float) -> void:
	for car in cars:
		if car.body.position.distance_to(p) < r:
			_leave_crossing(car, true)
			_set_at(car, car.s + r * 2.5)
			_place(car, 0.0, false)
			car.told = -999.0


func car_of(id: int) -> Car:
	return _by_id.get(id)


# ---------------------------------------------------------------- it goes on

var _gone: Array = []          # cars that have left us, one after another
var _made := {}                # id -> [kind, colour, tour, when it left]
var _scenes: Scenes            # what happens to them (scenes.gd)
var rescue: Rescue             # and who comes then (rescue.gd)


## Host, twice a second: nobody waits for ever, and for everyone who's gone somebody new comes, where nobody sees it.
func _keep_going(now: float, eyes: PackedVector3Array, far: float) -> void:
	for car in cars:
		if car.wait > 24.0 and not car.stands and _unwatched(car.body.position, eyes, 75.0) and not car.called:
			var s := _free_place(car.tour, car.at, car.long, eyes, maxf(110.0, far * 0.6), car.reach)
			if s >= 0.0:
				_leave_crossing(car, true)
				_set_at(car, s)
				car.wait = 0.0
				car.v = 4.0
				car.off_to = car.keep
				car.off = car.keep
				car.told = -999.0
				break
	# (what's left of the old ones goes when nobody's looking, some time later)
	if not _gone.is_empty() and _tick % 120 == 0:
		var id: int = _gone[0]
		var e: Array = _made[id]
		if now - float(e[3]) > 75.0:
			var left: Node3D = world.street.body_no(world.street.WRECK + id)
			if left != null and is_instance_valid(left) and not _unwatched(left.global_position, eyes, 95.0):
				_gone.append(_gone.pop_front())
				return
			var tour: PackedInt32Array = e[2]
			var at := PackedFloat32Array()
			var long := 0.0
			for w in tour:
				at.append(long)
				long += Roads.ways[w].long
			var s := _free_place(tour, at, long, eyes, far * 1.05, 3.0)
			if s >= 0.0:
				world._event_all("newcar", [id, s])


static func _unwatched(p: Vector3, eyes: PackedVector3Array, d: float) -> bool:
	for e in eyes:
		if e.distance_squared_to(p) < d * d:
			return false
	return true


## Somewhere on that drive with nobody near who could see it, and no other car there: metres into it, or -1.
func _free_place(tour: PackedInt32Array, at: PackedFloat32Array, long: float, eyes: PackedVector3Array, d: float, reach: float) -> float:
	for i in 10:
		var s := randf() * long
		var k := at.size() - 1
		while k > 0 and at[k] > s:
			k -= 1
		var w := Roads.ways[tour[k]]
		if w.cross >= 0:
			continue
		var u := s - at[k]
		if not _unwatched(w.at(u), eyes, d):
			continue
		var free := true
		for o: Car in _on[w.no]:
			if absf(o.u - u) < o.reach + reach + 6.0:
				free = false
		if free:
			return s
	return -1.0


## Every peer: another car like the one that's gone joins in, `s` metres into its drive.
func new_car(id: int, s: float) -> void:
	if not _made.has(id) or _by_id.has(id):
		return
	var e: Array = _made[id]
	_made.erase(id)
	_gone.erase(id)
	if world != null:
		world.street.tow(world.street.WRECK + id)
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 7919 + 3
	var was := _next_id
	_next_id = id
	var car := _add(e[0], e[1], e[2], 0.0, rng)
	_next_id = was
	_set_at(car, s)
	_place(car, 0.0, false)


# ---------------------------------------------------------------- online

## Every peer: from now on car `id` drives this way (`s` metres into it, by now).
func new_tour(id: int, tour: PackedInt32Array, s: float) -> void:
	var car: Car = _by_id.get(id)
	if car == null:
		return
	_leave_crossing(car, true)
	car.changed = true
	car.tour = tour
	car.at = PackedFloat32Array()
	car.long = 0.0
	for w in tour:
		car.at.append(car.long)
		car.long += Roads.ways[w].long
	_set_at(car, s)
	car.told = -999.0


## Every peer: somebody's been sent for, and there was nobody about: here comes another one (rescue.gd).
func sent(id: int, kind: String, tour: PackedInt32Array, s: float) -> void:
	if _by_id.has(id):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 7919 + 3
	var was := _next_id
	_next_id = id
	var car := _add(kind, Color.WHITE, tour, 0.0, rng)
	_next_id = was
	car.sent = true
	_set_at(car, s)
	_place(car, 0.0, false)


func unsent(id: int) -> void:
	var car: Car = _by_id.get(id)
	if car != null:
		_off_the_list(car)
		car.body.queue_free()


## Host: what somebody who comes late has to know: [[event, what's said with it]...].
func changed() -> Array:
	var out: Array = []
	for car in cars:
		if car.sent:
			out.append(["sent", [car.id, car.kind, car.tour, car.s]])
		elif car.changed:
			out.append(["tour", [car.id, car.tour, car.s]])
	return out


## Host: mover `id` has bumped into it: its driver has something to say about that.
func complain(car: Car, id: int) -> void:
	_scenes.world = world
	_scenes.complain(car, id)


## Every peer: something's going on in the street (scenes.gd).
func scene(args: Array) -> void:
	_scenes.world = world
	rescue.world = world
	if args[0] in ["medic", "hose", "report"]:
		rescue.play(args)
	else:
		_scenes.play(args)


## Host, for the others: where the cars are, those near somebody every time and the rest in turn.
func news(turn: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(cars.size() * NEWS)
	var eyes := PackedVector3Array()
	for id in world.players:
		if id != 1:
			eyes.append((world.players[id] as Node3D).global_position)
	var n := 0
	for i in cars.size():
		var car := cars[i]
		if (i + turn) % 6 != 0 and car.told != -999.0 and _unwatched(car.body.position, eyes, 190.0):
			continue
		car.told = 0.0
		out.encode_u16(n, car.id)
		out.encode_u32(n + 2, (int(car.s * 100.0) & 0xFFFFFF) | clampi(roundi((car.v + 3.0) / 0.18), 0, 255) << 24)
		out.encode_s8(n + 6, clampi(roundi((car.off_to if absf(car.v) > 0.1 else car.off) * 25.0), -127, 127))
		out.encode_u8(n + 7, car.flags & 0xFF)
		n += NEWS
	out.resize(n)
	return out


## Host: somebody joined: every car again.
func tell_all() -> void:
	for car in cars:
		car.told = -999.0


## Guest: the host's numbers.
func take_news(b: PackedByteArray) -> void:
	for n in range(0, b.size() - NEWS + 1, NEWS):
		var car: Car = _by_id.get(b.decode_u16(n))
		if car == null:
			continue
		var a := b.decode_u32(n + 2)
		var s := float(a & 0xFFFFFF) * 0.01
		car.v_to = float(a >> 24) * 0.18 - 3.0
		if absf(car.v_to) < 0.1:
			car.v_to = 0.0
		car.off_to = float(b.decode_s8(n + 6)) / 25.0
		car.flags = b.decode_u8(n + 7)
		car.stands = car.flags & 16 == 16
		if car.told == -999.0:
			# (we've only just come: that's where it is)
			_set_at(car, s)
			car.v = car.v_to
			car.off = car.off_to
		car.told = 0.0
		# (it's been on its way for a moment)
		car.ds = wrapf(s + car.v_to * 0.05 - car.s, -car.long * 0.5, car.long * 0.5)
