## The snow island's own: the village square with its rink and its tree, the lift up the mountain, the
## restaurant on top, two pistes, the ski jump, the frozen lake with igloos and people who fish through
## holes. The models come from tools/make_alps.py and make_snow.py.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
const Isle = preload("res://scripts/isle.gd")
const Lift = preload("res://scripts/lift.gd")
const Sites = preload("res://scripts/sites.gd")
const Cars = preload("res://scripts/cars.gd")

const NORTH := 0.0
const SOUTH := PI
const EAST := -PI / 2
const WEST := PI / 2

const WHO := {
	"keeper": [["ped_woolly", "ped_sherpa", "ped_woolly"], ["till", "cook"]], "customer": [["ped_skier", "ped_snowkid", "ped_skier2"], ["coffee", "reach", "sip"]],
	"minder": [["ped_sherpa"], ["akimbo"]], "skier": [["ped_skier", "ped_skier2", "ped_snowkid"], ["akimbo", "coffee", "stand"]], "barkeeper": [["ped_waiter"], ["till"]],
	"jumper": [["ped_skier", "ped_skier2"], ["scared", "akimbo"]], "angler": [["ped_sherpa", "ped_fisher"], ["cane", "behind"]], "tourist": [["ped_tourist", "ped_snowkid", "ped_woolly"], ["reach", "cheer", "map"]],
}
const SITS := {
	"diner": [["ped_skier", "ped_skier2", "ped_woolly", "ped_lady"], ["eat", "sit", "eat"], 0.46, "on"], "guest": [["ped_woolly", "ped_grandpa", "ped_skier2", "ped_skier"], ["eat", "slouch", "sit"], 0.48, "cafe_chair"],
	"skater": [[], [], 0.0],
}


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9191
	Lift.place(c, func(n: String, p: Vector3, yaw: float) -> void: _put(c, n, p, yaw, rng))
	_square(c, rng)
	_summit(c, rng)
	_pistes(c, rng)
	_lake(c, rng)


static func _put(c: Dictionary, name: String, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> Dictionary:
	return Sites.put(c, name, p, yaw, rng, {"who": WHO, "sits": SITS})


static func _prop(c: Dictionary, model: String, x: float, z: float, yaw: float, box: Vector3, fade := 150.0) -> void:
	City._prop(c, model, Sites.at(x, z), yaw, box, fade)


# ------------------------------------------------------------------ the square

static func _square(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var rink := Arch_of(c, "sn_rink", Vector3(706.0, 0.0, -546.0), NORTH)
	_slippery(rink)
	_put(c, "sn_tree", Vector3(738.0, 0.0, -546.0), NORTH, rng)
	_put(c, "sn_snowman", Vector3(766.0, 0.0, -548.0), NORTH, rng)
	# the market: two rows of stalls with the tree between them
	var i := 0
	for e in [[726.0, -532.5, NORTH], [733.2, -532.0, NORTH], [742.8, -532.0, NORTH], [750.0, -532.5, NORTH], [724.0, -560.5, SOUTH], [731.2, -561.0, SOUTH], [745.0, -561.0, SOUTH], [752.2, -560.5, SOUTH]]:
		_put(c, "sn_stall%d" % (1 + i % 3), Vector3(e[0], 0.0, e[1]), float(e[2]) + rng.randf_range(-0.05, 0.05), rng)
		i += 1
	_put(c, "sn_sign", Vector3(760.5, 0.0, -563.0), NORTH, rng)
	for e in [[722.0, -546.0], [754.5, -541.0], [738.0, -537.0], [785.0, -551.0]]:
		_prop(c, "fire_bowl", e[0], e[1], rng.randf() * TAU, Vector3(0.95, 0.75, 0.95), 170.0)
		for k in 2:
			var a := rng.randf() * TAU
			City._prop(c, "log_seat", Sites.at(float(e[0]) + sin(a) * 1.9, float(e[1]) + cos(a) * 1.9), a + PI, Vector3(1.6, 0.42, 0.42), 130.0)
	for e in [[720.5, -556.5, 0.0], [720.5, -535.5, 0.0], [757.5, -556.5, 0.0], [757.5, -535.5, 0.0], [778.0, -546.0, PI / 2], [691.5, -536.5, 0.0], [691.5, -555.5, 0.0]]:
		City._prop(c, "street_lamp", Vector3(e[0], 0.0, e[1]), e[2], Vector3(0.3, 4.4, 0.3), 260.0)
	for e in [[700.0, -536.6, SOUTH], [712.0, -536.6, SOUTH], [700.0, -555.6, NORTH], [712.0, -555.6, NORTH]]:
		City._prop(c, "bench", Vector3(e[0], 0.0, e[1]), e[2], Vector3(1.6, 0.85, 0.55), 130.0)
	for e in [[694.0, -531.0], [716.0, -529.5], [763.0, -531.0], [774.0, -560.0], [781.0, -533.0]]:
		_prop(c, "snow_heap", e[0], e[1], rng.randf() * TAU, Vector3(1.7, 0.7, 1.0), 200.0)
	for e in [[719.0, -550.5, 0.4], [747.0, -551.5, 2.0], [769.5, -541.0, 1.1], [717.5, -541.5, -0.8]]:
		_prop(c, "sledge", e[0], e[1], e[2], Vector3(0.46, 0.3, 1.1), 110.0)
	# the skis, by the lift
	for e in [[776.0, -646.8, SOUTH], [804.5, -646.8, SOUTH]]:
		_prop(c, "ski_rack", e[0], e[1], e[2], Vector3(2.7, 1.3, 0.7), 170.0)


## (a model with nobody at its spots)
static func Arch_of(c: Dictionary, name: String, p: Vector3, yaw: float) -> Dictionary:
	return preload("res://scripts/arch.gd").put(c, name, p, yaw)


## Ice: what's called that in the model lets go of shoes and tyres (player.gd, truck.gd).
static func _slippery(it: Dictionary) -> void:
	var b := (it["root"] as Node3D).get_node_or_null("Ice")
	if b != null:
		b.set_meta("ice", true)


# ------------------------------------------------------------------ the summit

static func _summit(c: Dictionary, rng: RandomNumberGenerator) -> void:
	_put(c, "sn_house", Vector3(846.0, 128.0, -951.0), SOUTH, rng)
	_put(c, "sn_view", Vector3(859.0, 128.0, -933.0), NORTH, rng)
	_prop(c, "ski_rack", 834.0, -940.5, EAST, Vector3(2.7, 1.3, 0.7), 170.0)
	_prop(c, "ski_rack", 862.5, -951.0, WEST, Vector3(2.7, 1.3, 0.7), 170.0)
	_prop(c, "fire_bowl", 836.0, -933.0, 0.3, Vector3(0.95, 0.75, 0.95), 170.0)
	_prop(c, "sledge", 838.5, -936.0, 0.9, Vector3(0.46, 0.3, 1.1), 110.0)
	# a net where it goes straight down
	Sites.fence(c, "snow_net", [Vector2(829.0, -962.5), Vector2(891.0, -962.5), Vector2(891.0, -940.0)], 1.3, 210.0)
	Sites.fence(c, "snow_net", [Vector2(862.0, -927.0), Vector2(876.5, -927.0)], 1.3, 210.0)


# ------------------------------------------------------------------ the pistes

static func _pistes(c: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 2:
		var line := Isle.way("snow", ["Regret Run", "The Granny Slope"][i])
		var s := 0.0
		var due := 34.0
		var k := 0
		for j in range(1, line.size() - 1):
			s += line[j].distance_to(line[j - 1])
			if s < due:
				continue
			due += 24.0 if i == 0 else 38.0
			var d := line[j + 1] - line[j - 1]
			d.y = 0.0
			d = d.normalized()
			var side := Vector3(-d.z, 0, d.x)
			var yaw := atan2(-d.x, -d.z)
			if i == 0:
				# the slalom: gates left and right of the middle, in turn
				var p := line[j] + side * (2.6 if k % 2 == 0 else -2.6)
				City._prop(c, "slalom_red" if k % 2 == 0 else "slalom_blue", Sites.at(p.x, p.z, -0.02), yaw, Vector3(0.7, 1.6, 0.06), 260.0)
			for q in [-1.0, 1.0]:
				# markers along the edges
				var e: Vector3 = line[j] + side * (8.4 * float(q))
				if k % 2 == 0:
					City._prop(c, "road_post", Sites.at(e.x, e.z), yaw, Vector3(0.12, 1.0, 0.12), 190.0)
			k += 1
		var a := line[0]
		var b := line[line.size() - 1]
		var name := "piste_black" if i == 0 else "piste_blue"
		var ax := -7.0 if i == 0 else 8.0
		City._prop(c, name, Sites.at(a.x + ax, a.z + 1.0), NORTH, Vector3(1.15, 2.2, 0.16), 260.0)
		City._prop(c, name, Sites.at(b.x - ax * 1.3, b.z - 4.0), SOUTH, Vector3(1.15, 2.2, 0.16), 260.0)
		# nets on the outside of the steep bends
		for r in ([[0.30, 0.42, 1.0], [0.60, 0.70, -1.0]] if i == 0 else [[0.26, 0.40, 1.0], [0.66, 0.78, 1.0]]):
			var pts: Array = []
			for q in 6:
				var j := int(lerpf(float(r[0]), float(r[1]), q / 5.0) * (line.size() - 2)) + 1
				var d := line[j + 1] - line[j - 1]
				var side := Vector3(-d.z, 0, d.x).normalized()
				var p := line[j] + side * 9.4 * float(r[2])
				pts.append(Vector2(p.x, p.z))
			Sites.fence(c, "snow_net", pts, 1.3, 210.0)


# ------------------------------------------------------------------ the lake

static func _lake(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var ice := Arch_of(c, "sn_lake", Vector3(974.0, 4.0, -658.0), NORTH)
	_slippery(ice)
	_put(c, "sn_jump", Vector3(930.0, 4.0, -655.0), EAST, rng)
	for e in [[958.0, -674.0, 0.7], [992.0, -642.0, -2.2], [990.5, -671.0, 2.4]]:
		_put(c, "sn_fish", Vector3(e[0], 4.05, e[1]), e[2], rng)
	for e in [[934.5, -691.0, -2.2], [942.0, -696.5, -2.6], [931.5, -681.0, -1.8]]:
		_put(c, "sn_igloo", Sites.at(e[0], e[1]), e[2], rng)
	_prop(c, "fire_bowl", 940.5, -686.0, 0.2, Vector3(0.95, 0.75, 0.95), 170.0)
	_prop(c, "sledge", 936.5, -685.5, 0.4, Vector3(0.46, 0.3, 1.1), 110.0)
	_prop(c, "sledge", 947.0, -690.5, 1.8, Vector3(0.46, 0.3, 1.1), 110.0)
	Cars.parked(c["root"], "car_suv", Color("#2F6B4F"), Sites.at(1000.0, -623.5, 0.05), 0.9)
