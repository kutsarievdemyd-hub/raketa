## Everything that flies. What each kind weighs and how it handles is here; what it looks like, and
## where its wheels, seats, propellers and doors are, is in its book (tools/make_planes.py models
## them, tools/car_bake.gd bakes them, car_model.gd is how one looks).
extends RefCounted

const Art = preload("res://scripts/art.gd")
const CarModel = preload("res://scripts/car_model.gd")
const AirBody = preload("res://scripts/air_body.gd")

## way: how it flies: "wing" (needs a runway), "sea" (the same, and it swims), "heli", "ship" (an
## airship) or "balloon". v: [stalls below, properly flying from, cruises at] m/s; for what hovers
## [ahead, back]. push: m/s² flat out. bank (rad) and turn (rad/s): what A and D do. climb and sink (m/s): what
## hovers. roll (rad/s) and g: how quickly it rolls, and how hard it can be pulled round. com: its
## centre of mass. tough: how much of a beating it takes next to the freighter. engine: what it
## sounds like. own: it keeps the paint it was made with.
const KINDS := {
	"air_freighter": {"name": "freighter", "way": "wing", "mass": 5000.0, "v": [16.0, 26.0, 42.0], "push": 3.2, "bank": 0.6, "turn": 0.36, "climb": 7.0, "sink": 6.0, "roll": 0.95, "g": 2.3,
		"com": Vector3(0, 1.9, -0.4), "tough": 1.0, "engine": "plane", "own": true},
	"air_light": {"name": "little plane", "way": "wing", "mass": 1100.0, "v": [12.0, 19.0, 36.0], "push": 4.0, "bank": 0.75, "turn": 0.6, "climb": 6.5, "sink": 5.0, "roll": 1.7, "g": 3.0,
		"com": Vector3(0, 1.35, -0.05), "tough": 0.55, "engine": "plane", "pitch": 1.25},
	"air_biplane": {"name": "stunt plane", "way": "wing", "mass": 900.0, "v": [11.0, 17.0, 38.0], "push": 6.0, "bank": 1.0, "turn": 0.6, "climb": 10.0, "sink": 9.0, "roll": 3.4, "g": 5.0,
		"com": Vector3(0, 1.4, -0.3), "tough": 0.5, "engine": "plane", "pitch": 1.1, "own": true, "stunts": true},
	"air_bizjet": {"name": "private jet", "way": "wing", "mass": 7000.0, "v": [20.0, 32.0, 72.0], "push": 5.5, "bank": 0.8, "turn": 0.42, "climb": 15.0, "sink": 10.0, "roll": 1.6, "g": 3.2,
		"com": Vector3(0, 1.7, -0.3), "tough": 0.9, "engine": "jet", "pitch": 1.15, "own": true},
	"air_liner": {"name": "airliner", "way": "wing", "mass": 38000.0, "v": [24.0, 38.0, 68.0], "push": 3.6, "bank": 0.5, "turn": 0.24, "climb": 10.0, "sink": 7.0, "roll": 0.75, "g": 2.0,
		"com": Vector3(0, 3.0, -0.6), "tough": 1.9, "engine": "jet", "own": true},
	"air_liner2": {"name": "airliner", "way": "wing", "mass": 38000.0, "v": [24.0, 38.0, 68.0], "push": 3.6, "bank": 0.5, "turn": 0.24, "climb": 10.0, "sink": 7.0, "roll": 0.75, "g": 2.0,
		"com": Vector3(0, 3.0, -0.6), "tough": 1.9, "engine": "jet", "own": true},
	"air_flyboat": {"name": "flying boat", "way": "sea", "mass": 3200.0, "v": [13.0, 21.0, 36.0], "push": 3.8, "bank": 0.6, "turn": 0.45, "climb": 6.5, "sink": 5.5, "roll": 1.05, "g": 2.4,
		"com": Vector3(0, 1.75, -0.35), "tough": 0.85, "engine": "plane", "own": true},
	"air_hauler": {"name": "heavy hauler", "way": "wing", "mass": 36000.0, "v": [18.0, 30.0, 48.0], "push": 3.2, "bank": 0.45, "turn": 0.26, "climb": 7.0, "sink": 6.0, "roll": 0.65, "g": 2.1,
		"com": Vector3(0, 3.0, -0.35), "tough": 2.2, "engine": "plane", "pitch": 0.8, "own": true},
	"air_heli": {"name": "helicopter", "way": "heli", "mass": 1700.0, "v": [38.0, 12.0], "push": 7.0, "bank": 0.42, "turn": 1.15, "climb": 9.0, "sink": 7.0,
		"com": Vector3(0, 1.45, -0.1), "tough": 0.55, "engine": "heli", "own": true},
	"air_heli_police": {"name": "police helicopter", "way": "heli", "mass": 1700.0, "v": [42.0, 12.0], "push": 8.0, "bank": 0.45, "turn": 1.25, "climb": 10.0, "sink": 8.0,
		"com": Vector3(0, 1.45, -0.1), "tough": 0.6, "engine": "heli", "own": true},
	"air_balloon": {"name": "balloon", "way": "balloon", "mass": 700.0, "v": [6.0, 0.0], "push": 0.6, "bank": 0.0, "turn": 0.35, "climb": 3.4, "sink": 2.8,
		"com": Vector3(0, 0.6, 0), "tough": 0.6, "engine": "", "own": true},
	"air_balloon2": {"name": "balloon", "way": "balloon", "mass": 700.0, "v": [6.0, 0.0], "push": 0.6, "bank": 0.0, "turn": 0.35, "climb": 3.4, "sink": 2.8,
		"com": Vector3(0, 0.6, 0), "tough": 0.6, "engine": "", "own": true},
	"air_balloon3": {"name": "balloon", "way": "balloon", "mass": 700.0, "v": [6.0, 0.0], "push": 0.6, "bank": 0.0, "turn": 0.35, "climb": 3.4, "sink": 2.8,
		"com": Vector3(0, 0.6, 0), "tough": 0.6, "engine": "", "own": true},
	"air_blimp": {"name": "airship", "way": "ship", "mass": 3500.0, "v": [17.0, 6.0], "push": 1.3, "bank": 0.08, "turn": 0.28, "climb": 4.0, "sink": 4.0,
		"com": Vector3(0, 2.2, -1.0), "tough": 0.8, "engine": "plane", "pitch": 0.7, "own": true},
}

## The way in at the back, for the ones with a hold: hinge, width and length, how far it leans when
## it's shut, and the hold itself (from, to).
const HOLDS := {
	"air_freighter": {"hinge": Vector3(0, 1.25, 4.6), "size": Vector2(2.7, 3.0), "shut": -47.0, "from": Vector3(-1.42, 0.95, -4.7), "to": Vector3(1.42, 3.85, 4.75), "top": 3.45},
	"air_hauler": {"hinge": Vector3(0, 1.35, 5.8), "size": Vector2(3.72, 4.2), "shut": -39.4, "from": Vector3(-2.05, 1.05, -6.6), "to": Vector3(2.05, 5.1, 6.0), "top": 4.9},
}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func book(kind: String) -> Resource:
	return CarModel.book_of(kind)


static func notes(kind: String) -> Dictionary:
	return CarModel.book_of(kind).notes


static func preload_all() -> void:
	for k in KINDS:
		CarModel.book_of(k)


## How far off you can still see one standing about.
static func reach(kind: String) -> float:
	var n := notes(kind)
	return clampf(maxf(float(n["l"]), float(n["roof"])) * 42.0, 420.0, 1500.0) * [1.0, 1.4, 1.8, 2.2][Net.gfx]


## One as you see it: whole till something knocks it. `moves`: its propellers and rudders will turn.
static func proxy(kind: String, col = null, moves := false) -> Node3D:
	var m := CarModel.make(kind, null if KINDS[kind].has("own") or col == null else col, moves)
	m.set_meta("proxy", true)
	m.set_meta("color", col if col != null else Color.WHITE)
	m.set_range(reach(kind))
	return m


## One that stands about, for anybody to take: a sleeping body, like a parked car (and counted
## with them: street.gd keeps the guests' ones where the host's are).
static func parked(root: Node3D, kind: String, pos: Vector3, yaw: float, col = null) -> RigidBody3D:
	var b := AirBody.new()
	b.name = "Parked_" + kind
	b.add_to_group("parked_cars")
	b.set_meta("base", pos)
	b.set_meta("color", col if col != null else Color.WHITE)
	b.transform = Transform3D(Basis(Vector3.UP, yaw), pos + Vector3(0, 0.02, 0)) * rest(kind)
	b.setup(proxy(kind, col), kind)
	Art.smooth(b)
	root.add_child(b)
	b.sleeping = true
	return b


## How it stands when it stands (one with a tail wheel sits on its tail).
static func rest(kind: String) -> Transform3D:
	var tilt: float = notes(kind).get("tilt", 0.0)
	if tilt == 0.0:
		return Transform3D.IDENTITY
	var b := Basis(Vector3.RIGHT, tilt)
	var low := INF
	for w in notes(kind)["wheels"]:
		low = minf(low, (b * Vector3(0, w[2], w[3])).y - float(w[4]))
	return Transform3D(b, Vector3(0, -low, 0))


## How far `p` (in its own space) is from the part of it you'd climb into: metres, on the ground.
static func away(kind: String, p: Vector3) -> float:
	var best := INF
	for s in notes(kind)["shapes"]:
		if absf(float(s[0])) > 0.1 or float(s[1]) - float(s[4]) * 0.5 > 2.4 or float(s[3]) < 0.4 or float(s[3]) > 7.0:
			continue
		best = minf(best, Vector2(maxf(0.0, absf(p.x) - float(s[3]) * 0.5), maxf(0.0, absf(p.z - float(s[2])) - float(s[5]) * 0.5)).length())
	return best


## Its collision boxes, on `body`.
static func shapes(body: Node, kind: String) -> void:
	for s in notes(kind)["shapes"]:
		Art.shape_box(body, Vector3(s[0], s[1], s[2]), Vector3(s[3], s[4], s[5]))
	# (what it stands on, for one that's parked: a body doesn't roll on rays)
	if body.has_meta("legs"):
		for w in notes(kind)["wheels"]:
			var r: float = w[4]
			var c := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(maxf(r * 0.7, 0.16), float(w[2]) + 0.45, r * 1.5)
			c.shape = b
			c.position = Vector3(w[1], b.size.y * 0.5, w[3])
			body.add_child(c)


## How hard it is to turn it round (kg m²): about its three axes.
static func inertia(kind: String) -> Vector3:
	var n := notes(kind)
	var m: float = KINDS[kind]["mass"]
	var l: float = maxf(float(n["l"]), 4.0)
	var w: float = maxf(float(n["w"]), 4.0)
	return Vector3(pow(l * 0.304, 2.0), pow(Vector2(l, w).length() * 0.224, 2.0), pow(w * 0.206, 2.0)) * m


## Where the eyes are of whoever's in seat `i`.
static func seat(kind: String, i := 0) -> Vector3:
	var s: Array = notes(kind)["seats"]
	var c: Array = s[mini(i, s.size() - 1)]
	if KINDS[kind]["way"] == "balloon":
		return Vector3(c[0], float(c[1]) + 1.6 * RIDER, c[2])     # (they stand)
	return Vector3(c[0], float(c[1]) + 0.76 * RIDER, float(c[2]) - 0.03)


const RIDER := 0.94

## Where you stand to get into seat `i` (and where you land when you get out).
static func door(kind: String, i := 0) -> Vector3:
	var s := seat(kind, i)
	var n := notes(kind)
	if KINDS[kind]["way"] == "balloon":
		return Vector3(-1.35 if s.x < 0.0 else 1.35, 0.0, 0.0)
	if n.has("stairs"):
		return Vector3(-1.95, 0.0, -2.9)     # (its door is a flight of steps)
	var half := 0.0
	for b in n["shapes"]:
		# (the hull beside the seat)
		if absf(float(b[2]) - s.z) < float(b[5]) * 0.5 + 0.2 and float(b[3]) < 6.0 and float(b[1]) - float(b[4]) * 0.5 < 2.2:
			half = maxf(half, absf(float(b[0])) + float(b[3]) * 0.5)
	return Vector3((-1.0 if s.x < 0.01 else 1.0) * (maxf(half, 0.5) + 0.65), 0.0, s.z)
