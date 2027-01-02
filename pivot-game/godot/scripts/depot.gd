## The movers' own place, west of the town and (the rent was low) next door to the police: six bays that keep
## whatever's been left in them, a workshop, and the rooms at the back. The house is tools/make_depot.py's; what
## stands about in it, who's in, and the yard are here. Built after everything else in the islands, from a
## random stream of its own. What the bays do is garage.gd's business.
extends RefCounted

const Airport = preload("res://scripts/airport.gd")
const Art = preload("res://scripts/art.gd")
const Career = preload("res://scripts/career.gd")
const City = preload("res://scripts/city.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")

const AT := Vector3(-195.0, 0.0, 202.0)
const EAST := -PI / 2
const WALK := -175.2                 # where the pavement begins
const EDGE := -172.0                 # and where the road does
const WHO := {
	"mechanic": [["ped_mechanic"], ["work"]], "boss": [["ped_mechanic"], ["clipboard"]], "smoker": [["mover2"], ["coffee"]],
	"eater": [["mover3"], ["eat"]], "darter": [["mover4"], ["point"]], "phoner": [["mover2"], ["phone"]],
}
## What stands at the model's spots: [model, mass, turned round?]
const THINGS := {
	"toilet": ["toilet", 28.0, true], "basin": ["basin", 14.0, true], "lockers": ["lockers", 70.0, true], "weights": ["weight_bench", 45.0, true],
	"treadmill": ["treadmill", 80.0, true], "dumbbells": ["dumbbell_rack", 90.0, true], "couch": ["couch", 45.0, true], "tv": ["tv_stand", 24.0, true],
	"table": ["dining_table", 22.0, false], "kitchen": ["kitchenette", 80.0, true], "fridge": ["fridge", 60.0, true], "chair": ["office_chair", 9.0, false],
	"cabinet": ["filing_cabinet", 38.0, true], "plant": ["plant", 7.0, false], "shelf": ["goods_shelf", 45.0, false], "rack": ["pallet_rack", 160.0, true],
	"heap": ["pallet_boxes", 40.0, false], "lost": ["parcels", 8.0, true], "mannequin": ["mannequin", 9.0, true], "chest": ["tool_chest", 48.0, true],
	"stack": ["tyre_stack", 36.0, false], "jack": ["step_ladder", 7.0, false], "vending": ["vending_machine", 160.0, true], "cooler": ["water_cooler", 16.0, true],
	"bin": ["trash_can", 9.0, false],
}


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2468
	var was: String = c.get("town", "")
	c["town"] = "outer"
	Sites.clear(c, Rect2(AT.x - 13.0, AT.z - 28.5, WALK + 1.0 - AT.x + 13.0, 50.5))
	var s: Dictionary = Sites.put(c, "cv_depot", AT, EAST, rng, {"who": WHO})["spots"]
	c["garage"] = {"bays": s["bay"], "shop": s["shop"][0], "start": [], "yaw": PI / 2}
	for i in 4:
		c["garage"]["start"].append(_in(3.4 - i * 1.5, -15.4, 0.1))
	c["garage"]["truck"] = [_in(-23.9, -9.6, 0.02), EAST]
	_furnish(c, s, rng)
	_yard(c, rng)
	c["town"] = was


## From the house's own frame (x along its front, z negative in front of it, positive behind) to the world.
static func _in(x: float, z: float, y := 0.06) -> Vector3:
	return AT + Basis(Vector3.UP, EAST) * Vector3(x, y, z)


static func _furnish(c: Dictionary, s: Dictionary, rng: RandomNumberGenerator) -> void:
	for n: String in s:
		if n == "treadmill":
			# (this one works: whoever stands on it had better run, see player.gd)
			for q in s[n]:
				var yaw := float(q[1]) + PI
				City._prop(c, "treadmill", q[0], yaw, Vector3.ONE, 40.0)
				(c["root"] as Node).get_child(-1).set_meta("belt", Basis(Vector3.UP, yaw) * Vector3.BACK)
			continue
		if THINGS.has(n):
			var w: Array = THINGS[n]
			for q in s[n]:
				Precinct._put(c, w[0], q[0], float(q[1]) + (PI if w[2] else 0.0) + (rng.randf_range(-0.12, 0.12) if n in ["lost", "stack", "chair", "heap", "jack"] else 0.0), w[1])
	var crowd: Dictionary = Airport._crowd(c, AT, 26.0)
	# the one who's always asleep, on the one thing here that's never been moved
	var q: Array = s["sleeper"][0]
	Airport._who(c, crowd, "mover4", (q[0] as Vector3) + Basis(Vector3.UP, q[1]) * Vector3(0.05, 0, -0.06), float(q[1]) + PI / 2, "sleep", rng)
	for q2 in s["table"]:
		for e in [[-0.75, PI / 2], [0.8, -PI / 2]]:
			Precinct._put(c, "dining_chair", (q2[0] as Vector3) + Basis(Vector3.UP, EAST) * Vector3(e[0], 0, 0.1), EAST + float(e[1]), 6.0)
	for q2 in s["drums"]:
		Precinct._put(c, "oil_drum", q2[0], 0.4, 18.0)
		Precinct._put(c, "oil_drum", (q2[0] as Vector3) + Basis(Vector3.UP, EAST) * Vector3(0.08, 0, -0.75), 1.4, 18.0)
	# what never got to where it was going
	var k := 0
	for q2 in s["loft"]:
		var p: Vector3 = q2[0]
		var side := Basis(Vector3.UP, EAST)
		for e in [[["piano", 230.0, 0.0, 0.0], ["box", 7.0, 1.4, 0.3], ["box", 7.0, 1.5, -0.6]], [["mattress", 14.0, 0.0, 0.0], ["lamp", 5.0, 1.3, 0.2]], [["harp", 22.0, 0.0, 0.0], ["parcels", 8.0, -1.2, 0.5], ["box", 7.0, 0.9, 0.7]],
				[["grandfather_clock", 40.0, 0.0, 0.0], ["globe", 6.0, 1.1, 0.0], ["box", 7.0, -1.0, 0.2]], [["parcels", 8.0, 0.0, 0.0], ["barber_chair", 60.0, 1.6, 0.0], ["cactus", 6.0, -1.4, 0.4], ["box", 7.0, 0.2, 1.0]]][k % 5]:
			Precinct._put(c, e[0], p + side * Vector3(e[2], 0, e[3]), EAST + rng.randf_range(-0.5, 0.5) + (PI if e[0] in ["piano", "grandfather_clock"] else 0.0), e[1])
		k += 1
	_prizes(c, s["prizes"][0][0])


## One cup for every trophy this player's got: they're only for show, and everybody sees their own.
static func _prizes(c: Dictionary, from: Vector3) -> void:
	for i in mini((Career.data.get("ach", {}) as Dictionary).size(), 23):
		var cup: Node3D = Art.prop("trophy")
		cup.scale = Vector3.ONE * 0.36
		cup.position = from + Basis(Vector3.UP, EAST) * Vector3(-0.172 * i, 0, 0)
		cup.rotation.y = EAST + PI + 0.3 * sin(i * 2.3)
		cup.set_meta("keep", true)
		City._fade(cup, 26.0)
		c["root"].add_child(cup)


static func _yard(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var front := AT.x + 8.2
	# the forecourt, the way out to the crossing, and the truck's own place on the side of the police
	City._flat(c, Rect2(front, AT.z - 18.2, WALK - front, 36.4), 0.02, c["asphalt"])
	City._flat(c, Rect2(WALK, AT.z - 13.0, EDGE - WALK, 26.0), 0.02, c["asphalt"])
	City._flat(c, Rect2(front - 3.2, AT.z - 28.0, WALK - front + 3.2, 9.0), 0.018, c["asphalt"])
	City._flat(c, Rect2(WALK, AT.z - 27.0, EDGE - WALK, 7.0), 0.02, c["asphalt"])
	for e in [[-19.6, -5.2, -19.6, -19.0], [-27.6, -5.2, -27.6, -19.0], [-19.6, -5.2, -27.6, -5.2]]:
		_line(c, _in(e[0], e[1], 0.0), _in(e[2], e[3], 0.0), 0.12)
	# hedges, trees that keep their distance, light
	City._hedge(c, _in(-18.6, 6.0, 0.0), _in(-18.6, -4.6, 0.0), 0.9)
	City._hedge(c, _in(18.9, 7.6, 0.0), _in(18.9, -5.0, 0.0), 0.9)
	for e in [Vector2(-24.0, 6.0), Vector2(25.5, 5.0), Vector2(26.5, -8.0), Vector2(9.0, 16.5), Vector2(-8.0, 16.0), Vector2(-17.0, 17.5)]:
		City._prop(c, "tree", _in(e.x, e.y, 0.0), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)
	for x in [-14.6, 19.6]:
		City._prop(c, "street_lamp", _in(x, -19.0, 0.0), EAST + PI, Vector3(0.25, 4.0, 0.25), 160.0)
	# what's come out of the gates and not gone back in
	for e in [["pallet_boxes", 19.4, -9.6, 40.0], ["oil_drum", 19.2, -11.2, 18.0], ["oil_drum", 19.9, -11.5, 18.0], ["tyre_stack", 19.4, -8.0, 36.0], ["cone", 9.6, -9.2, 2.0], ["cone", 16.1, -9.2, 2.0], ["cone", -18.6, -12.6, 2.0],
			["pallet_boxes", -21.6, -4.2, 40.0], ["trash_can", -18.3, -8.9, 9.0], ["wheelbarrow", -26.4, -4.4, 14.0]]:
		Precinct._put(c, e[0], _in(e[1], e[2], 0.02), rng.randf() * TAU, e[3])
	City._prop(c, "dumpster", _in(21.4, 1.0, 0.0), EAST + PI / 2, Vector3(1.9, 1.3, 1.1), 110.0)


## A painted line from here to there.
static func _line(c: Dictionary, a: Vector3, b: Vector3, wide: float) -> void:
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z)) - Vector2.ONE * wide * 0.5
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z)) + Vector2.ONE * wide * 0.5
	City._flat(c, Rect2(lo, hi - lo), 0.024, c["yellow"])
