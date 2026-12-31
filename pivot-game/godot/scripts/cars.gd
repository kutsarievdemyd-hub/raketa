## The town's cars: a dozen kinds (tools/make_cars.py models them, car_model.gd is how one looks).
## Parked cars are real physics bodies that sleep until something hits them; traffic cars become
## one after a crash.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const CarBody = preload("res://scripts/car_body.gd")
const CarModel = preload("res://scripts/car_model.gd")
const Crash = preload("res://scripts/crash.gd")

## The lower body's box (width, its top, length); cab = the box round the glass house (width, top,
## length, centre z); mass in kg; wr = a wheel's radius; wb = from axle to axle. own: it keeps the
## paint it was made with. bed: what's open at the back (front, back, half its width, floor, rim).
const KINDS := {
	"car": {"w": 1.70, "body": 0.93, "l": 3.66, "cab": Vector4(1.35, 1.5, 2.1, 0.42), "mass": 950.0, "wr": 0.30, "wb": 2.33},
	"car_sedan": {"w": 1.80, "body": 0.94, "l": 4.5, "cab": Vector4(1.46, 1.44, 1.88, 0.27), "mass": 1250.0, "wr": 0.325, "wb": 2.72},
	"car_wagon": {"w": 1.80, "body": 0.94, "l": 4.5, "cab": Vector4(1.48, 1.48, 2.82, 0.79), "mass": 1350.0, "wr": 0.325, "wb": 2.72},
	"car_van": {"w": 1.88, "body": 1.0, "l": 4.56, "cab": Vector4(1.62, 1.86, 3.29, 0.61), "mass": 1650.0, "wr": 0.34, "wb": 2.84},
	"car_suv": {"w": 1.92, "body": 1.04, "l": 4.62, "cab": Vector4(1.65, 1.78, 2.95, 0.79), "mass": 1900.0, "wr": 0.375, "wb": 2.78},
	"car_pickup": {"w": 1.94, "body": 1.05, "l": 5.12, "cab": Vector4(1.63, 1.76, 1.46, -0.11), "mass": 1800.0, "wr": 0.385, "wb": 3.14,
		"bed": [0.56, 2.40, 0.755, 0.70, 1.06]},
	"car_sport": {"w": 1.96, "body": 0.79, "l": 4.42, "cab": Vector4(1.38, 1.18, 1.84, 0.39), "mass": 1150.0, "wr": 0.335, "wb": 2.68, "fast": 1.5},
	"car_muscle": {"w": 1.90, "body": 0.91, "l": 4.86, "cab": Vector4(1.45, 1.33, 1.7, 0.37), "mass": 1450.0, "wr": 0.345, "wb": 2.88, "fast": 1.35},
	"car_taxi": {"w": 1.80, "body": 0.94, "l": 4.5, "cab": Vector4(1.46, 1.44, 1.88, 0.27), "mass": 1250.0, "wr": 0.325, "wb": 2.72, "own": true},
	"car_police": {"w": 1.80, "body": 0.94, "l": 4.5, "cab": Vector4(1.46, 1.44, 1.88, 0.27), "mass": 1350.0, "wr": 0.325, "wb": 2.72, "own": true, "fast": 1.25},
	"car_limo": {"w": 1.80, "body": 0.94, "l": 7.5, "cab": Vector4(1.46, 1.44, 4.86, 0.24), "mass": 2300.0, "wr": 0.325, "wb": 5.72},
	# the big ones and the vans with a job (tools/make_big_cars.py)
	"bus": {"w": 2.44, "body": 1.15, "l": 10.2, "cab": Vector4(2.36, 2.95, 10.0, 0.0), "mass": 5600.0, "wr": 0.47, "wb": 5.35, "paint": "#CF3530", "fast": 0.75, "big": true},
	"bus_school": {"w": 2.40, "body": 1.66, "l": 10.4, "cab": Vector4(2.30, 3.1, 8.1, 1.02), "mass": 5200.0, "wr": 0.48, "wb": 6.8, "own": true, "fast": 0.75, "big": true},
	"truck_fire": {"w": 2.42, "body": 1.5, "l": 8.0, "cab": Vector4(2.36, 2.72, 7.6, 0.05), "mass": 6000.0, "wr": 0.53, "wb": 4.07, "own": true, "fast": 1.05, "big": true},
	"truck_garbage": {"w": 2.44, "body": 1.4, "l": 7.5, "cab": Vector4(2.36, 3.02, 7.2, 0.05), "mass": 5400.0, "wr": 0.50, "wb": 4.17, "own": true, "fast": 0.75, "big": true},
	"truck_box": {"w": 2.44, "body": 1.3, "l": 6.5, "cab": Vector4(2.36, 3.1, 6.2, 0.05), "mass": 3400.0, "wr": 0.44, "wb": 3.95, "paint": "#2C8F63", "fast": 0.85, "big": true},
	"ambulance": {"w": 2.08, "body": 1.2, "l": 5.9, "cab": Vector4(2.0, 2.52, 4.6, -0.65), "mass": 2400.0, "wr": 0.38, "wb": 3.7, "own": true, "fast": 1.2, "big": true},
	# what digs and what lifts (tools/make_machines.py, digger.gd): not in the traffic, just about
	"excavator": {"w": 2.72, "body": 1.0, "l": 3.9, "cab": Vector4(2.48, 2.8, 3.1, 0.35), "mass": 12000.0, "wr": 0.40, "wb": 2.8, "paint": "#F2B21C", "fast": 0.4, "big": true, "digs": true},
	"forklift": {"w": 1.24, "body": 1.06, "l": 2.4, "cab": Vector4(1.0, 2.15, 1.16, 0.12), "mass": 3200.0, "wr": 0.32, "wb": 1.27, "fast": 0.3, "big": true, "digs": true},
	"ice_cream": {"w": 1.98, "body": 1.15, "l": 5.0, "cab": Vector4(1.9, 2.40, 3.9, -0.5), "mass": 2100.0, "wr": 0.34, "wb": 3.12, "own": true, "fast": 0.8, "big": true},
	# what the farms and the golf course get about on (tools/make_tractors.py). top: they're only that fast (m/s)
	"tractor": {"w": 1.90, "body": 0.72, "l": 3.36, "cab": Vector4(1.2, 2.48, 1.44, 0.48), "mass": 2600.0, "wr": 0.42, "wb": 1.94, "fast": 0.9, "big": true, "digs": true, "top": 12.5},
	"golf_cart": {"w": 1.24, "body": 0.62, "l": 2.56, "cab": Vector4(1.22, 1.87, 1.62, 0.05), "mass": 420.0, "wr": 0.225, "wb": 1.54, "fast": 0.7, "digs": true, "top": 11.0},
	# (and what TURN! TURN! TURN! made out of lawnmowers. lies: whoever drives it has their legs out in front)
	"go_kart": {"w": 1.30, "body": 0.32, "l": 1.96, "cab": Vector4(0.62, 0.60, 0.60, 0.12), "mass": 240.0, "wr": 0.155, "wb": 1.16, "fast": 1.0, "digs": true, "top": 17.0, "lies": true},
	# (LAVALAND's bumper cars. rubber: there's a tyre round it)
	"dodgem": {"w": 1.36, "body": 0.40, "l": 2.08, "cab": Vector4(0.9, 0.80, 0.90, 0.28), "mass": 260.0, "wr": 0.10, "wb": 1.08, "fast": 1.0, "digs": true, "top": 6.2, "rubber": true},
}
## What you take when it isn't just a car.
const CALLED := {"bus": "bus", "bus_school": "school bus", "truck_fire": "fire engine", "truck_garbage": "garbage truck", "truck_box": "box truck",
	"ambulance": "ambulance", "ice_cream": "ice cream van", "excavator": "excavator", "forklift": "forklift", "car_taxi": "taxi",
	"car_police": "police car", "car_limo": "limo", "car_pickup": "pickup", "car_van": "van", "tractor": "tractor", "golf_cart": "golf cart", "go_kart": "go-kart", "dodgem": "bumper car"}
## Who has a siren.
const SIRENS := ["car_police", "ambulance", "truck_fire"]
const WEIGHTED := ["car", "car", "car", "car", "car_sedan", "car_sedan", "car_sedan", "car_sedan", "car_wagon", "car_wagon", "car_van", "car_van",
	"car_suv", "car_suv", "car_suv", "car_pickup", "car_pickup", "car_sport", "car_muscle", "car_taxi", "car_taxi", "car_police"]
const COLORS := ["#7FC8A9", "#D8455A", "#F2C230", "#3F7FD6", "#B3202C", "#F1EEE6", "#2F3E6B", "#E98AA6", "#33363C", "#2C7A4B", "#B9C0C7", "#15171C",
	"#F1EEE6", "#7A8791", "#D8CDB8", "#5B1F2A", "#8FB7D9", "#B9C0C7", "#33363C", "#4C6B5A"]


static func pick(rng: RandomNumberGenerator) -> String:
	return WEIGHTED[rng.randi() % WEIGHTED.size()]


static func spec(kind: String) -> Dictionary:
	return KINDS.get(kind, KINDS["car"])


## All the books, ahead of time (on whatever thread the loading's done).
static func preload_all() -> void:
	for k in KINDS:
		CarModel.book_of(k)


## Every car's lamps: bright lenses by day, properly on at night.
static func night(on: bool) -> void:
	CarModel.night(on)


## A car as you see it: whole till something knocks it. `wheels`: they'll have to turn.
static func proxy(kind: String, col: Color, wheels: bool = false) -> Node3D:
	if not KINDS.has(kind):
		kind = "car"
	if KINDS[kind].has("paint"):
		col = Color(KINDS[kind]["paint"])
	var m := CarModel.make(kind, null if KINDS[kind].has("own") else col, wheels)
	m.set_meta("proxy", true)
	m.set_meta("color", col)
	m.set_range(150.0 * [1.0, 1.5, 2.0, 2.6][Net.gfx])
	return m


## The same with its doors and lids and engine, each on its own.
static func model(kind: String, col: Color) -> Node3D:
	var m := proxy(kind, col, true)
	m.apart()
	return m


## A siren going on `on` (one that isn't heard from everywhere at once).
static func siren(on: Node3D) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var sfx = on.get_tree().get_first_node_in_group("sfx") if on.is_inside_tree() else null
	if sfx != null:
		p.stream = sfx.stream("siren")
		sfx.clear_air(p)
	p.unit_size = 7.0
	p.max_distance = 130.0
	p.volume_db = -9.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	p.position = Vector3(0, 2.0, 0)
	p.autoplay = true
	on.add_child(p)
	return p


## The ice cream van's idea of a siren: the same eight notes, in a hurry, over and over.
static func jingle(on: Node3D) -> AudioStreamPlayer3D:
	var p := siren(on)
	var sfx = on.get_tree().get_first_node_in_group("sfx") if on.is_inside_tree() else null
	if sfx != null:
		p.stream = sfx.stream("chimes")
		p.pitch_scale = 1.55
		p.finished.connect(p.play)
		p.play()
	return p


static func near_range() -> float:
	return CarModel.near_range()


static func set_range(car: Node3D, dist: float, margin: float = 6.0) -> void:
	car.set_range(dist, margin)


static func spin_wheels(m: Node3D, angle: float) -> void:
	m.roll(angle)


## What the physics takes for a car of `kind` (on `body`, in the car's own frame), `up` off the ground:
## up to the bonnet its outline as it is, round corners and all, and a box round the glass house.
static func shapes(body: Node, kind: String, up := 0.0) -> void:
	var k: Dictionary = spec(kind)
	var top: float = k["body"]
	var w: float = k["w"]
	var l: float = k["l"]
	var plan := Crash.plan(kind if KINDS.has(kind) else "car")
	if k.has("bed"):
		# (you can put things in the back of it, or sit there)
		var b: Array = k["bed"]
		var z0 := -l * 0.5
		_slab(body, Geometry2D.intersect_polygons(plan, PackedVector2Array([Vector2(-3, z0 - 1), Vector2(3, z0 - 1), Vector2(3, float(b[0])), Vector2(-3, float(b[0]))]))[0], up, top)
		Art.shape_box(body, Vector3(0, (up + float(b[3])) * 0.5, (float(b[0]) + l * 0.5) * 0.5), Vector3(w, float(b[3]) - up, l * 0.5 - float(b[0])))
		var side := w * 0.5 - float(b[2])
		for sx in [-1.0, 1.0]:
			Art.shape_box(body, Vector3(sx * (w * 0.5 - side * 0.5), (float(b[3]) + float(b[4])) * 0.5, (float(b[0]) + l * 0.5) * 0.5),
				Vector3(side, float(b[4]) - float(b[3]), l * 0.5 - float(b[0])))
		Art.shape_box(body, Vector3(0, (float(b[3]) + float(b[4])) * 0.5, (float(b[1]) + l * 0.5) * 0.5), Vector3(float(b[2]) * 2.0, float(b[4]) - float(b[3]), l * 0.5 - float(b[1])))
	else:
		_slab(body, plan, up, top)
	if k.has("digs"):
		# (what stands on it and sticks out of it, as it's parked)
		for b in CarModel.book_of(kind).notes["boxes"]:
			Art.shape_box(body, Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Basis(Vector3.RIGHT, float(b[6])))
		return
	var cab: Vector4 = k["cab"]
	Art.shape_box(body, Vector3(0, (top + cab.y) * 0.5, cab.w), Vector3(cab.x, cab.y - top, cab.z))


static func _slab(body: Node, plan: PackedVector2Array, y0: float, y1: float) -> void:
	var pts := PackedVector3Array()
	for p in plan:
		pts.append(Vector3(p.x, y0, p.y))
		pts.append(Vector3(p.x, y1, p.y))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)


## A parked car: a sleeping rigid body (so the truck can shove it, dent it, flip it).
static func parked(root: Node3D, kind: String, col: Color, pos: Vector3, yaw: float) -> RigidBody3D:
	var b := CarBody.new()
	b.name = "Parked_" + kind
	b.add_to_group("parked_cars")
	b.set_meta("base", pos)    # where it was parked (the same on every peer: free roam finds it by this)
	b.set_meta("color", col)
	b.position = pos + Vector3(0, 0.02, 0)
	b.rotation.y = yaw
	b.setup(proxy(kind, col), kind)
	Art.smooth(b)
	root.add_child(b)
	b.sleeping = true
	return b


# ---------------------------------------------------------------- who sits where

## How big people are in a car (it's a squeeze; on a bus there's room).
const RIDER := 0.86

static func rider(kind: String) -> float:
	return 0.94 if spec(kind).has("big") else RIDER

## How whoever's in seat `i` sits there.
static func pose(kind: String, i := 0) -> String:
	return ("kart" if spec(kind).has("lies") else "drive") if i == 0 else "along"

static func seats(kind: String) -> int:
	return (CarModel.book_of(kind if KINDS.has(kind) else "car").notes["seats"] as Array).size()


## Where the eyes are of whoever's in seat `i` (0 at the wheel, 1 beside, then the back).
static func seat(kind: String, i := 0) -> Vector3:
	var s: Array = CarModel.book_of(kind if KINDS.has(kind) else "car").notes["seats"]
	var c: Array = s[mini(i, s.size() - 1)]
	return Vector3(c[0], float(c[1]) + 0.76 * rider(kind), float(c[2]) - 0.03)


## Where somebody stands who's just got out of seat `i` (or is about to get in).
static func door(kind: String, i := 0) -> Vector3:
	var s := seat(kind, i)
	var n: Dictionary = CarModel.book_of(kind if KINDS.has(kind) else "car").notes
	if n.has("door"):
		var d: Array = n["door2"] if n.has("door2") and i > 0 and s.z > float(n["door"][1]) * 0.5 else n["door"]
		return Vector3(d[0], 0.0, d[1])
	return Vector3((-1.0 if s.x < -0.05 else 1.0) * (float(spec(kind)["w"]) * 0.5 + 0.55), 0.0, s.z)
