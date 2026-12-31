## THE FLEA MARKET on the lawn between the city and the harbour, round the Unknown Mover: puts up what tools/make_market.py
## made, with everything one can carry off (picks.gd) lying about, and runs the scales at the back of it, where somebody buys
## whatever's put on them. The host says what's sold and for how much; everybody in the crew gets paid.
extends Node

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Career = preload("res://scripts/career.gd")
const City = preload("res://scripts/city.gd")
const Fx = preload("res://scripts/fx.gd")
const Picks = preload("res://scripts/picks.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")

const AT := Vector3(313.0, 0.0, 43.0)
const MOVER := Vector3(313.0, 0.0, 25.0)
const BUYER := Vector3(313.0, 0.0, 67.0)
const PLATE := 1.85                  # half as wide as the scales are
const WAIT := 0.9                    # s it has to lie there
## The stalls along the aisle: what's sold there, who by, how they stand; and somebody who's looking.
const WEST := [["china", "ped_granny", "till"], ["books", "ped_nun", "reach"], ["records", "ped_punk", "cross"], ["hats", "ped_chef", "akimbo"], ["doors", "ped_mechanic", "phone2"]]
const EAST := [["clocks", "ped_grandpa", "clasp"], ["portraits", "ped_teacher", "cross"], ["lamps", "ped_lady", "akimbo"], ["toys", "ped_mime", "clasp"], ["shoes", "ped_sherpa", "till"]]
const LOOKING := [["ped_tourist", "point"], ["ped_business", "phone"], ["ped_mayor", "behind"], ["ped_student", "coffee"], ["ped_farmer", "akimbo"], ["ped_office", "lean"], ["ped_waiter", "tray"],
	["ped_parent", "bag"], ["ped_pilot", "cross"], ["ped_beach", "stand"]]

var world: Node = null
var buyer: Node3D
var plate := Vector3.ZERO
var dial: Node3D
var _hand := -130.0                  # degrees, and where it's going
var _hand_to := -130.0
var _hand_t := 0.0
var _lies := {}                      # host: item -> how long it's lain on the scales
var _told := -99.0
var _hello := -99.0


static func build(c: Dictionary) -> void:
	if not Arch.has("fm_buyer"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	# paving: across the lawn, round the statue, and down between the stalls
	for r: Rect2 in [Rect2(291.3, 22.0, 43.1, 6.0), Rect2(306.0, 18.0, 14.0, 14.0), Rect2(310.0, 32.0, 6.0, 4.0), Rect2(296.0, 36.0, 34.0, 26.6), Rect2(308.0, 62.6, 10.0, 7.0)]:
		City._flat(c, r, 0.02, c["paving"])
		Sites.clear(c, r.grow(0.8))
	var me := (load("res://scripts/market.gd") as GDScript).new() as Node
	me.name = "Market"
	Arch.put(c, "fm_mover", MOVER, 0.0)
	for e: Array in [[Vector3(292.6, 0, 25.0), PI / 2], [Vector3(333.4, 0, 25.0), -PI / 2]]:
		Arch.put(c, "fm_gate", e[0], e[1])
	var crowd: Dictionary = Airport._crowd(c, AT + Vector3(0, 0, 6), 30.0)
	for side in 2:
		var row: Array = [WEST, EAST][side]
		for i in row.size():
			var at := Vector3(309.0 if side == 0 else 317.0, 0.0, 39.2 + i * 4.3)
			var yaw := -PI / 2 if side == 0 else PI / 2
			var st: Dictionary = Arch.put(c, "fm_stall_" + String(row[i][0]), at, yaw)
			var who: Array = st["spots"]["who"][0]
			Airport._who(c, crowd, row[i][1], who[0], who[1], row[i][2], rng)
			var ask: Array = st["spots"]["ask"][0]
			var one: Array = LOOKING[i + side * WEST.size()]
			if one[1] != "lean":
				Airport._who(c, crowd, one[0], ask[0] + Vector3(0, 0, rng.randf_range(-0.7, 0.7)), float(ask[1]) + rng.randf_range(-0.3, 0.3), one[1], rng)
	for z: float in [37.2, 45.8, 54.4, 62.2]:
		Arch.put(c, "fm_lights", Vector3(313.0, 0, z), 0.0)
	for e: Array in [[Vector3(301.0, 0, 41.4), 0.0], [Vector3(301.0, 0, 50.2), 0.0], [Vector3(325.0, 0, 41.4), 0.0], [Vector3(325.0, 0, 50.2), 0.0]]:
		Arch.put(c, "fm_lights", e[0], e[1], {"far": 140.0})
	_yard(c, crowd, rng)
	# who buys it all
	var hut: Dictionary = Arch.put(c, "fm_buyer", BUYER, 0.0)
	var spot: Array = hut["spots"]["who"][0]
	Airport._who(c, crowd, "ped_biker", spot[0], spot[1], "cross", rng)
	me.plate = hut["spots"]["plate"][0][0]
	me.buyer = Node3D.new()
	me.buyer.name = "Buyer"
	me.buyer.position = spot[0]
	me.add_child(me.buyer)
	me._make_hand(hut["spots"]["dial"][0])
	# benches to look at him from, lamps, hedges along the way in
	for e: Array in [[Vector3(-6.2, 0, -5.4), -2.3], [Vector3(6.2, 0, -5.4), 2.3], [Vector3(-6.2, 0, 5.6), -0.85], [Vector3(6.2, 0, 5.6), 0.85]]:
		Precinct._put(c, "bench", MOVER + (e[0] as Vector3), e[1], 30.0)
	for x: float in [-1.0, 1.0]:
		City._prop(c, "street_lamp", MOVER + Vector3(x * 9.4, 0, -3.8), PI, Vector3(0.25, 4.0, 0.25), 160.0)
		City._prop(c, "street_lamp", Vector3(313.0 + x * 5.6, 0, 33.6), PI, Vector3(0.25, 4.0, 0.25), 160.0)
		City._hedge(c, Vector3(313.0 + x * 9.0, 0, 21.2), Vector3(313.0 + x * 19.0, 0, 21.2), 0.7)
		City._hedge(c, Vector3(313.0 + x * 9.0, 0, 28.8), Vector3(313.0 + x * 19.0, 0, 28.8), 0.7)
	for e: Array in [["ped_worker", Vector3(-2.2, 0, -4.4), "behind"], ["ped_worker", Vector3(-1.2, 0, -4.6), "clasp"], ["ped_tourist", Vector3(2.4, 0, -5.2), "film"], ["ped_kid", Vector3(3.4, 0, -4.8), "point"]]:
		var p: Vector3 = MOVER + (e[1] as Vector3)
		Airport._who(c, crowd, e[0], p, atan2(p.x - MOVER.x, p.z - MOVER.z), e[2], rng)
	(c["root"] as Node).add_child(me)
	c["market"] = me


## Either side of the stalls: what wouldn't fit on a table, and somewhere to sit down.
static func _yard(c: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator) -> void:
	for e: Array in [["fm_blanket", Vector3(304.6, 0, 60.2), 0.0, "ped_student", "sit"], ["fm_blanket", Vector3(321.4, 0, 60.4), 0.1, "ped_skater", "sit"], ["fm_blanket", Vector3(298.2, 0, 60.0), -0.12, "ped_beach", "sit"]]:
		var b: Dictionary = Arch.put(c, e[0], e[1], e[2])
		var w: Array = b["spots"]["who"][0]
		# (on something they aren't selling)
		Precinct._put(c, "stool", w[0], w[1], 4.0)
		Airport._who(c, crowd, e[3], w[0], w[1], e[4], rng, 0.46)
	# a living room, a bedroom and a bathroom, without the house
	var things := [
		["couch", 299.0, 39.0, PI, 45.0], ["armchair", 302.2, 39.4, PI - 0.5, 32.0], ["coffee_table", 299.2, 41.0, 0.0, 14.0], ["crt_tv", 299.4, 43.4, 0.0, 14.0], ["lamp", 297.2, 39.0, 0.0, 5.0], ["globe", 302.6, 41.2, 0.4, 5.0],
		["bed", 299.2, 47.4, -PI / 2, 55.0], ["nightstand", 297.6, 45.4, -PI / 2, 12.0], ["wardrobe", 303.4, 46.4, PI / 2, 60.0], ["dresser", 303.4, 49.0, PI / 2, 45.0], ["teddy", 299.2, 47.4, -1.2, 1.5],
		["bathtub", 299.4, 52.4, 0.0, 60.0], ["toilet", 302.4, 52.2, PI, 24.0], ["washing_machine", 303.6, 54.4, PI / 2, 55.0], ["grandfather_clock", 297.4, 55.2, -PI / 2, 38.0], ["piano", 300.6, 56.2, 0.0, 230.0], ["stool", 300.6, 55.0, 0.0, 4.0],
		["flamingo", 304.2, 57.0, 0.7, 1.5], ["flamingo", 304.9, 56.3, 1.4, 1.5], ["gnome", 297.0, 57.6, -0.8, 6.0], ["gnome", 297.6, 58.2, -0.4, 6.0], ["bust", 304.6, 43.4, PI / 2, 22.0],
		# (over there one eats)
		["popcorn", 328.2, 40.0, PI / 2, 40.0], ["coffee_machine", 328.4, 43.6, PI / 2, 12.0],
		["cafe_table", 322.6, 40.4, 0.0, 12.0], ["cafe_chair", 322.6, 39.3, PI, 5.0], ["cafe_chair", 322.6, 41.5, 0.0, 5.0], ["cafe_table", 325.6, 44.2, 0.0, 12.0], ["cafe_chair", 325.6, 43.1, PI, 5.0], ["cafe_chair", 325.6, 45.3, 0.0, 5.0],
		["cafe_table", 322.4, 47.8, 0.0, 12.0], ["cafe_chair", 322.4, 46.7, PI, 5.0], ["cafe_chair", 322.4, 48.9, 0.0, 5.0],
		["arcade", 328.6, 49.6, PI / 2, 70.0], ["jukebox", 328.6, 52.0, PI / 2, 80.0], ["vending_machine", 328.6, 54.6, PI / 2, 110.0], ["guitar", 325.2, 53.4, 0.3, 3.0], ["amp", 326.0, 53.2, 0.2, 18.0],
		["mannequin", 322.0, 53.6, 1.0, 9.0], ["mannequin", 322.9, 54.6, 2.0, 9.0], ["dino", 325.6, 57.6, PI / 2, 120.0], ["trash_can", 319.4, 36.8, 0.0, 9.0], ["trash_can", 306.6, 36.8, 0.0, 9.0], ["boxes", 0, 0, 0.0, 0.0]]
	for t: Array in things:
		if float(t[4]) > 0.0:
			var b := Precinct._put(c, t[0], Vector3(t[1], 0.02 if t[0] != "teddy" else 0.62, t[2]), float(t[3]), t[4])
			if t[0] == "crt_tv":
				b.position.y = 0.02
	for e: Array in [["ped_grandpa", Vector3(298.6, 0, 39.05), PI, "slouch", 0.42], ["ped_granny", Vector3(302.2, 0, 39.4), PI - 0.5, "eat", 0.42], ["ped_tourist", Vector3(322.6, 0, 39.3), PI, "eat", 0.46], ["ped_lady", Vector3(322.6, 0, 41.5), 0.0, "eat", 0.46],
			["ped_office", Vector3(325.6, 0, 45.3), 0.0, "eat", 0.46], ["ped_business", Vector3(301.0, 0, 50.2), 0.4, "phone", 0.0], ["ped_punk", Vector3(324.4, 0, 52.2), 0.0, "cheer", 0.0], ["ped_barista", Vector3(327.0, 0, 42.0), PI / 2, "tray", 0.0],
			["ped_worker", Vector3(326.6, 0, 50.0), -PI / 2, "work", 0.0], ["ped_kid", Vector3(323.2, 0, 57.4), -PI / 2, "point", 0.0], ["ped_doctor", Vector3(301.6, 0, 58.2), 0.2, "cross", 0.0]]:
		var pos: Vector3 = e[1]
		Airport._who(c, crowd, e[0], pos, e[2], e[3], rng, e[4])


func _make_hand(at: Array) -> void:
	dial = Node3D.new()
	dial.name = "Hand"
	var bar := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.035, 0.5, 0.012)
	bar.mesh = m
	bar.position = Vector3(0, 0.19, -0.02)
	bar.material_override = Art.flat(Color("#D8433B"), 0.5)
	bar.visibility_range_end = 90.0
	dial.add_child(bar)
	dial.transform = Transform3D(Basis(Vector3.UP, float(at[1])), at[0])
	add_child(dial)
	_turn_hand()


func _turn_hand() -> void:
	dial.rotation.z = deg_to_rad(_hand)


## Where the hand points for that much money.
static func _angle(much: int) -> float:
	var k := 0.0
	var marks := [0, 10, 50, 100, 500, 1200]
	for i in marks.size() - 1:
		k += clampf(inverse_lerp(marks[i], marks[i + 1], much), 0.0, 1.0)
	return -130.0 + 52.0 * k


func _process(delta: float) -> void:
	if world == null or dial == null:
		return
	_hand_t = maxf(0.0, _hand_t - delta)
	if _hand_t <= 0.0:
		_hand_to = -130.0
	if absf(_hand - _hand_to) > 0.05:
		_hand = lerpf(_hand, _hand_to, minf(1.0, delta * 5.0))
		_turn_hand()
	# (a word to whoever walks up)
	var me = world.local_player()
	if me != null and me.seat < 0 and world.is_playing() and world.time - _hello > 45.0 and me.global_position.distance_squared_to(plate) < 30.0:
		_hello = world.time
		world.voice.at(buyer, "fence_hello", world.voice.pick("fence_hello"), "", Color("#FFE7BF"), true)


# ------------------------------------------------------------------ business

func _physics_process(delta: float) -> void:
	if world == null or not world.multiplayer.is_server() or not world.is_playing() or world.picks == null:
		return
	for i in world.items.size():
		var it = world.items[i]
		if it.sold or not _on_plate(it):
			_lies.erase(i)
			continue
		if not world.holders_of(it).is_empty() or it.strapped or it.linear_velocity.length() > 0.5:
			_lies[i] = 0.0
			continue
		_lies[i] = float(_lies.get(i, 0.0)) + delta
		if float(_lies[i]) < WAIT:
			continue
		_lies.erase(i)
		if not it.junk:
			if world.time - _told > 12.0:
				_told = world.time
				world._event_all("sold", [-1, 0, "fence_cargo"])
			continue
		var much := worth(it)
		var line := "fence_junk" if it.is_broken() else "fence_dear" if much >= 200 else "fence_buys"
		world._event_all("sold", [i, much, line])


func _on_plate(it) -> bool:
	var d: Vector3 = it.global_position - plate
	return absf(d.x) < PLATE and absf(d.z) < PLATE and d.y > -0.2 and d.y < 2.2


## What he gives for it: more or less what it's worth, by how he's feeling and what's left of it.
func worth(it) -> int:
	var full := float(Picks.price(it.kind, it.mass))
	if it.is_broken():
		return maxi(1, roundi(full * 0.1))
	return maxi(1, roundi(full * lerpf(0.35, 1.0, it.condition / 100.0) * randf_range(0.8, 1.15)))


## Everybody: it's his now, and the crew's a little richer. `late`: it was, before we came.
func bought(slot: int, much: int, line: String, late := false) -> void:
	if slot >= 0 and slot < world.items.size():
		var it = world.items[slot]
		if not late:
			Fx.dust(world.level_root, it.global_position, 1.2, Color(0.93, 0.90, 0.80))
		var what: String = it.item_name
		world.picks.gone(slot)
		if not late:
			_hand_to = _angle(much)
			_hand_t = 5.0
			world.sfx.play_at("cash", plate + Vector3(0, 1.0, 0), 0.0, randf_range(0.95, 1.1))
			world.voice.note("Sold: %s, $%d" % [what, much], 3.5)
			if not Career.data.is_empty() or not world.test_mode:
				Career.earn(much)
				if not world.test_mode:
					Career.save()
	if not late:
		world.voice.at(buyer, line, world.voice.pick(line), "", Color("#FFE7BF"), true)
