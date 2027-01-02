## LAVALAND: the amusement park at the foot of the volcano, as it stands there - rides, stalls, a stage,
## a haunted house, the car park, and who's about. What moves and who can ride on what is park.gd's
## business. The ground plan is tools/park_plan.py's, the models come from tools/make_park.py,
## make_park2.py, make_park3.py and make_coaster.py.
extends RefCounted

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Dodgems = preload("res://scripts/dodgems.gd")
const Strikers = preload("res://scripts/strikers.gd")
const Fireworks = preload("res://scripts/fireworks.gd")
const Isle = preload("res://scripts/isle.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")

const HUB := Vector3(752.0, 0.0, 716.0)      # what the big flat models are measured from
const NORTH := 0.0
const SOUTH := PI
const EAST := -PI / 2
const WEST := PI / 2

const VISITORS := ["ped_tourist", "ped_kid", "ped_girl", "ped_parent", "ped_hair", "ped_beach", "ped_punk", "ped_lady", "ped_student", "ped_skater", "ped_grandpa", "ped_nun", "ped_kid", "ped_biker"]
## Who's at the spots of a model: [kinds, poses].
const WHO := {
	"queue": [VISITORS, ["stand", "phone2", "cross", "akimbo", "stand", "behind", "scared"]], "visitor": [VISITORS, ["map", "akimbo", "stand", "phone2"]],
	"minder": [["ped_steward", "ped_worker"], ["akimbo", "clipboard"]], "keeper": [["ped_waiter", "ped_chef", "ped_steward"], ["till", "cook"]],
	"seller": [["ped_steward", "ped_clerk"], ["till"]], "customer": [VISITORS, ["reach", "sip", "stand", "phone2"]], "watcher": [["ped_parent", "ped_grandpa", "ped_kid", "ped_granny", "ped_tourist"], ["cheer", "clasp", "phone2"]],
	"thrower": [["ped_kid", "ped_punk"], ["punch", "cheer"]], "fisher": [["ped_kid", "ped_girl", "ped_fisher"], ["cane", "reach"]], "striker": [["ped_biker"], ["akimbo"]],
	"snapper": [["ped_tourist"], ["phone2"]], "head": [["ped_lady", "ped_tourist"], ["behind"]], "singer": [["ped_punk"], ["cheer"]], "bass": [["ped_biker"], ["guard"]],
	"guitar": [["ped_hair"], ["guard"]], "fan": [["ped_punk", "ped_student", "ped_hair", "ped_girl", "ped_skater", "ped_beach", "ped_nun"], ["cheer", "phone2", "cheer", "akimbo", "cheer"]],
	"driver": [["ped_worker"], ["till"]], "sheriff": [["ped_police"], ["coffee"]],
}
const SITS := {"rim": [["ped_beach", "ped_tourist", "ped_student", "ped_lady", "ped_granny"], ["sit", "slouch", "sit"], 0.02]}
const RIDES := ["wheel", "tower", "carousel", "swings", "ship"]

const CARS := ["car", "car_sedan", "car_wagon", "car_van", "car_suv", "car_pickup", "car_wagon", "car_van", "car_sport", "car_muscle", "car_taxi", "car_limo"]


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9393
	var was: String = c.get("town", "")
	c["town"] = "lava"
	# what park.gd has to know: where each ride stands, and which parts of what keep it going
	var p := {"at": {}, "feet": [], "spots": {}}
	c["park"] = p
	var spots: Dictionary = Arch.put(c, "vp_ground", HUB)["spots"]
	Arch.put(c, "vp_fence", HUB)
	for n: String in spots:
		var name := "vp_" + n
		if not Arch.has(name):
			continue
		var at: Vector3 = spots[n][0][0]
		var yaw: float = spots[n][0][1]
		p["at"][n] = Transform3D(Basis(Vector3.UP, yaw), at)
		var from := Smash.items.size()
		if n == "striker":
			p["spots"][n] = Strikers.add(c, at, yaw)["spots"]
		elif n in ["dodgem", "haunt", "stage", "smash", "wc", "fountain"]:
			p["spots"][n] = Arch.put(c, name, at, yaw)["spots"]
		else:
			Sites.put(c, name, at, yaw, rng, {"who": WHO, "sits": SITS})
		if n in RIDES or n == "dodgem":
			for i in range(from, Smash.items.size()):
				for part in _parts(i):
					if part.begins_with("Legs") or part.begins_with("Mast") or part.begins_with("Frame") or part in ["Axle", "Roof", "Base"]:
						p["feet"].append([i, n, part])
	_coaster(c, p, rng)
	_street(c, spots, rng)
	_lot(c, spots, rng)
	for n in ["dodgem", "fountain", "striker"]:
		_folk(c, p["spots"][n], p["at"][n].origin, rng)
	Dodgems.build(c, p["spots"]["dodgem"], p["at"]["dodgem"])
	var fun := Fireworks.new()
	fun.name = "Fireworks"
	fun.position = p["at"]["dodgem"].origin + Vector3(40.0, 0, 40.0)
	(c["root"] as Node).add_child(fun)
	c["fireworks"] = fun
	c["strikers"].fun = fun
	_stage(c, p["spots"]["stage"], p["at"]["stage"].origin, rng)
	_smash(c, p["spots"]["smash"], p["at"]["smash"].origin, rng)
	_haunt(c, p["spots"]["haunt"], p["at"]["haunt"].origin, rng)
	_throne(c, p["spots"]["wc"])
	c["walks"] = [spots["walk0"], spots["walk1"], spots["walk2"], spots["walk3"]]
	c["town"] = was


## What the number `i` in the book of what breaks is made of (the names of its parts).
static func _parts(i: int) -> Array:
	var out: Array = []
	for b in Smash.items[i]["bits"]:
		if b.has("arch"):
			out.append(String((b["arch"] as RefCounted).book.parts[b["part"]]["name"]))
	return out


static func _folk(c: Dictionary, spots: Dictionary, at: Vector3, rng: RandomNumberGenerator, reach := 26.0) -> void:
	var crowd := Airport._crowd(c, at, reach)
	for n: String in spots:
		if WHO.has(n):
			for i in (spots[n] as Array).size():
				_one(c, crowd, WHO[n], i, spots[n][i], rng)
		elif SITS.has(n):
			for i in (spots[n] as Array).size():
				if rng.randf() < 0.6:
					var w: Array = SITS[n]
					var q: Vector3 = spots[n][i][0]
					q.y -= 0.46
					Airport._who(c, crowd, w[0][rng.randi() % (w[0] as Array).size()], q, spots[n][i][1], w[1][i % (w[1] as Array).size()], rng, 0.46)


static func _one(c: Dictionary, crowd: Dictionary, w: Array, i: int, e: Array, rng: RandomNumberGenerator, hold := "") -> void:
	var kinds: Array = w[0]
	Airport._who(c, crowd, kinds[(i + rng.randi() % 3) % kinds.size()] if kinds.size() > 3 else kinds[i % kinds.size()], e[0], float(e[1]) + rng.randf_range(-0.2, 0.2), w[1][i % (w[1] as Array).size()], rng, 0.0, hold)


# ------------------------------------------------------------------ the big one

static func _coaster(c: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> void:
	var from := Smash.items.size()
	var it := Arch.put(c, "vp_track", HUB)
	for i in range(from, Smash.items.size()):
		for part in _parts(i):
			if part.begins_with("Track"):
				p["feet"].append([i, "coaster", part])
	var s: Dictionary = it["spots"]
	_folk(c, {"driver": s["driver"], "queue": s["queue"], "sheriff": s["sheriff"]}, (s["queue"][4][0] as Vector3), rng)


# ------------------------------------------------------------------ paths, lamps, benches

static func _street(c: Dictionary, spots: Dictionary, rng: RandomNumberGenerator) -> void:
	var i := 0
	for e in spots["lamp"]:
		Arch.put(c, "vp_lamp%d" % (1 if i % 3 == 0 else 2 + i % 2), e[0], e[1], {"far": 420.0})
		i += 1
	for e in spots["bench"]:
		City._prop(c, "bench", e[0], e[1], Vector3(1.6, 0.85, 0.55), 130.0)
	for e in spots["bin"]:
		City._prop(c, "trash_can", e[0], e[1], Vector3(0.6, 1.0, 0.6), 120.0)
	# flags over Main Street
	for z in [664.5, 675.0, 686.0, 696.5]:
		Arch.put(c, "vp_bunting", Vector3(740.0, 0.0, z), NORTH, {"far": 260.0})
	# tables with chairs round them
	i = 0
	for e in spots["table"]:
		var at: Vector3 = e[0]
		var cr := Airport._crowd(c, at, 4.0)
		City._prop(c, "cafe_table", at, rng.randf() * TAU, Vector3(0.8, 0.75, 0.8), 120.0)
		var a0 := rng.randf() * TAU
		for k in 3:
			var a := a0 + k * TAU / 3.0
			var q := at + Vector3(sin(a), 0.0, cos(a)) * 0.92
			City._prop(c, "cafe_chair", q, a, Vector3(0.45, 0.9, 0.45), 90.0)
			if rng.randf() < 0.6:
				Airport._who(c, cr, VISITORS[(i * 5 + k * 3 + rng.randi() % 3) % VISITORS.size()], q, a, ["eat", "sit", "eat", "slouch"][(i + k) % 4], rng, 0.46)
		i += 1
	for e in [[731.6, 662.0, 0.6], [748.6, 700.5, 2.1], [711.0, 757.5, -0.4], [775.5, 772.0, 1.0]]:
		City._prop(c, "fruit_stand", Vector3(e[0], 0.0, e[1]), e[2], Vector3(1.9, 1.9, 1.1), 150.0)


# ------------------------------------------------------------------ the car park

static func _lot(c: Dictionary, spots: Dictionary, rng: RandomNumberGenerator) -> void:
	var all: Array = spots["car"]
	for i in all.size():
		# (fuller towards the gate)
		var e: Array = all[i]
		var near := 1.0 - clampf(((e[0] as Vector3).z - 660.0) / 60.0, 0.0, 1.0)
		if rng.randf() > 0.34 + 0.36 * near:
			continue
		var kind: String = CARS[rng.randi() % CARS.size()]
		if kind == "car_limo" and rng.randf() < 0.7:
			kind = "car_van"
		Cars.parked(c["root"], kind, Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), (e[0] as Vector3) + Vector3(0.0, 0.03, 0.0), float(e[1]) + (PI if rng.randf() < 0.3 else 0.0) + rng.randf_range(-0.05, 0.05))
	Cars.parked(c["root"], "bus", Color("#2FA39A"), Vector3(622.0, 0.05, 690.0), 0.1)
	Cars.parked(c["root"], "ice_cream", Color("#F6E7C8"), Vector3(720.5, 0.05, 641.0), WEST)


# ------------------------------------------------------------------ the stage

static func _stage(c: Dictionary, s: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	for e in [["drums", "drum_kit", Vector3(1.9, 1.2, 1.5)], ["piano", "piano", Vector3(1.5, 1.2, 0.7)]]:
		City._prop(c, e[1], s[e[0]][0][0], s[e[0]][0][1], e[2], 150.0)
	for q in s["amp"]:
		City._prop(c, "amp", q[0], q[1], Vector3(0.7, 0.9, 0.4), 130.0)
	_folk(c, {"singer": s["singer"], "bass": s["bass"], "guitar": s["guitar"], "fan": s["fan"]}, at, rng, 24.0)


# ------------------------------------------------------------------ SMASH HITS: vases on shelves

static func _smash(c: Dictionary, s: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	for q in s["vase"]:
		City._prop(c, "vase", q[0], rng.randf() * TAU, Vector3(0.26, 0.46, 0.26), 90.0)
	_folk(c, {"keeper": s["keeper"], "thrower": s["thrower"]}, at, rng, 20.0)


# ------------------------------------------------------------------ THE DEPOSIT (nobody gets it back)

static func _haunt(c: Dictionary, s: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	for e in [["clock", "grandfather_clock", Vector3(0.6, 2.0, 0.45)], ["suitcase", "suitcase", Vector3(0.46, 0.9, 0.26)], ["lamp", "lamp", Vector3(0.4, 1.5, 0.4)], ["rack", "coat_rack", Vector3(0.5, 1.7, 0.5)],
			["mirror", "mirror_oval", Vector3(0.7, 1.7, 0.4)], ["desk", "writing_desk", Vector3(1.3, 0.8, 0.65)], ["safe", "filing_cabinet", Vector3(0.5, 1.3, 0.6)], ["armchair", "armchair", Vector3(1.0, 1.0, 0.85)]]:
		for q in s[e[0]]:
			City._prop(c, e[1], q[0], q[1], e[2], 60.0)
	var i := 0
	for q in s["boxes"]:
		City._prop(c, "box", (q[0] as Vector3), float(q[1]) + rng.randf_range(-0.3, 0.3), Vector3(0.6, 0.5, 0.6), 60.0)
		if i % 2 == 0:
			City._prop(c, "box", (q[0] as Vector3) + Vector3(rng.randf_range(-0.05, 0.05), 0.52, 0.0), rng.randf() * TAU, Vector3(0.6, 0.5, 0.6), 60.0)
		i += 1
	for q in s["sheet"]:
		Arch.put(c, "vp_sheet", q[0], q[1], {"far": 60.0})
	for q in s["bones_sit"]:
		Arch.put(c, "vp_bones1", q[0], q[1], {"far": 70.0})
	for q in s["landlord"]:
		Arch.put(c, "vp_bones1", q[0], q[1], {"far": 70.0})
	# two who are still carrying it (the couch between them)
	var a: Vector3 = s["bones_carry"][0][0]
	var b: Vector3 = s["bones_carry"][1][0]
	for q in s["bones_carry"]:
		Arch.put(c, "vp_bones2", q[0], q[1], {"far": 70.0})
	City._prop(c, "couch", (a + b) * 0.5 + Vector3(0, 1.0, 0), atan2(-(b - a).x, -(b - a).z) + PI / 2, Vector3.ZERO, 60.0)
	_folk(c, {"queue": s["queue"], "keeper": s["keeper"]}, at, rng)


static func _throne(c: Dictionary, s: Dictionary) -> void:
	for q in s["toilet"]:
		City._prop(c, "toilet", q[0], q[1], Vector3(0.48, 0.9, 0.7), 60.0)
	for q in s["sink"]:
		City._prop(c, "sink_unit", q[0], q[1], Vector3(0.9, 0.9, 0.5), 60.0)
