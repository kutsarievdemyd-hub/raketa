## THE ALLOTMENTS, on the lawn between the city and the yacht club: four gardens with a path between them. One belongs to
## Brenda, one to the gnomes, one to the third-best pumpkin of 1998, and one to somebody who'll be back in five minutes. The
## models are made in tools/make_allotments.py.
extends RefCounted

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")

const X := 313.0                     # where the paths meet
const Z := 172.5


static func build(c: Dictionary) -> void:
	if not Arch.has("al_green"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1998
	Sites.clear(c, Rect2(292.0, 149.0, 41.6, 47.0))
	var path: Material = Art.surface("gravel", 2.0, Color(1.12, 1.06, 0.95))
	for r: Rect2 in [Rect2(291.3, Z - 1.6, 43.1, 3.2), Rect2(X - 1.1, 150.4, 2.2, Z - 1.6 - 150.4), Rect2(X - 1.1, Z + 1.6, 2.2, 21.0)]:
		City._flat(c, r, 0.02, path)
	Arch.put(c, "al_gate", Vector3(292.6, 0, Z), PI / 2)
	Arch.put(c, "al_gate", Vector3(333.4, 0, Z), -PI / 2)
	Arch.put(c, "al_board", Vector3(294.6, 0, Z - 3.0), PI / 2 + 0.5)
	# a white fence all round, a hedge along the paths
	for i in 10:
		for z: float in [149.6, 195.6]:
			City._prop(c, "picket_fence", Vector3(294.6 + i * 4.06, 0, z), 0.0, Vector3(4.0, 0.95, 0.12), 90.0)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			for x: float in [292.5, 333.5]:
				City._prop(c, "picket_fence", Vector3(x, 0, Z + side * (4.6 + i * 4.06)), PI / 2, Vector3(4.0, 0.95, 0.12), 90.0)
		for s: float in [-1.0, 1.0]:
			City._hedge(c, Vector3(X + s * 5.4, 0, Z + side * 2.3), Vector3(X + s * 15.6, 0, Z + side * 2.3), 0.55)
	var crowd: Dictionary = Airport._crowd(c, Vector3(X, 0, Z), 30.0)
	_brenda(c, crowd, rng)
	_gnomes(c, crowd, rng)
	_pumpkin(c, crowd, rng)
	_five_minutes(c, crowd, rng)
	for e: Array in [[&"apple_a", 309.2, 152.4, 1.0], [&"apple_a", 294.8, 168.0, 0.9], [&"apple_a", 331.2, 152.0, 1.0], [&"apple_a", 309.4, 193.2, 0.95], [&"lime_b", 294.4, 193.6, 0.9], [&"birch_b", 331.4, 193.4, 1.0], [&"apple_a", 331.0, 177.6, 0.85]]:
		if c.has("planted"):
			c["planted"].append([e[0], Vector3(e[1], 0, e[2]), rng.randf() * TAU, float(e[3]) * rng.randf_range(0.95, 1.05), Color(rng.randf_range(0.95, 1.05), 1.0, 0.95)])
	for e: Array in [[X - 1.9, 160.0], [X + 1.9, 184.0]]:
		City._prop(c, "street_lamp", Vector3(e[0], 0, e[1]), PI / 2 if e[0] < X else -PI / 2, Vector3(0.25, 4.0, 0.25), 160.0)


static func _loose(c: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator, things: Array, folk: Array) -> void:
	for t: Array in things:
		Precinct._put(c, t[0], Vector3(t[1], 0.02, t[2]), float(t[3]), t[4])
	for w: Array in folk:
		Airport._who(c, crowd, w[0], Vector3(w[1], 0, w[2]), w[3], w[4], rng, w[5] if w.size() > 5 else 0.0)


## North-west: rows and rows, and nobody looks at them without a reason.
static func _brenda(c: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator) -> void:
	var rows := ["cabbage", "carrot", "cabbage", "leek", "cabbage"]
	for i in rows.size():
		Arch.put(c, "al_bed_" + String(rows[i]), Vector3(296.2, 0, 152.2 + i * 2.6), PI)
		Arch.put(c, "al_bed_cabbage" if i % 2 else "al_bed_tomato", Vector3(302.2, 0, 152.2 + i * 2.6), PI)
	Arch.put(c, "al_green", Vector3(307.6, 0, 160.4), PI)
	Arch.put(c, "al_shed_green", Vector3(306.6, 0, 168.0), PI / 2 + PI)
	Arch.put(c, "al_hive", Vector3(299.4, 0, 167.6), PI)
	_loose(c, crowd, rng, [["scarecrow", 299.2, 157.4, PI, 12.0], ["wheelbarrow", 304.6, 165.0, 0.7, 14.0], ["bench", 303.2, 169.0, PI, 26.0], ["milk_churn", 305.4, 154.2, 0.0, 9.0]],
		[["ped_granny", 299.2, 159.2, PI / 2, "akimbo"], ["ped_mayor", 299.4, 153.4, -PI / 2, "film"], ["ped_farmer", 304.9, 156.4, 0.4, "lean"], ["ped_grandpa", 303.2, 169.0, 0.0, "sleep", 0.44]])


## North-east: it's been going on for years. Nobody's ever seen one of them move.
static func _gnomes(c: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator) -> void:
	var at := Vector3(323.6, 0, 160.2)
	Arch.put(c, "al_front", at, PI / 2)
	for s: float in [-1.0, 1.0]:
		for i in 12:
			var row := i / 6
			var p := at + Vector3(s * (1.42 + row * 0.62), 0.03, (i % 6 - 2.5) * 0.88 + row * 0.4 + rng.randf_range(-0.08, 0.08))
			if s < 0.0 and absf(p.z - at.z - 1.6) < 0.45 and row == 0:
				p.x -= 0.35                  # (the cannon's there)
			var b := Precinct._put(c, "gnome", p, (PI / 2 if s < 0.0 else -PI / 2) + rng.randf_range(-0.25, 0.25), 6.0)
			b.sleeping = true
	# one of them has had enough
	Precinct._put(c, "gnome", at + Vector3(0.0, 0.03, 4.6), 0.0, 6.0)
	for x: float in [317.2, 322.0, 326.8]:
		Arch.put(c, "al_sunflowers", Vector3(x, 0, 151.4), PI)
	Arch.put(c, "al_shed_blue", Vector3(330.8, 0, 160.4), PI / 2)
	Arch.put(c, "al_bed_berry", Vector3(318.0, 0, 168.0), PI)
	Arch.put(c, "al_bed_berry", Vector3(323.4, 0, 168.0), PI)
	_loose(c, crowd, rng, [["step_ladder", 329.8, 157.2, 0.3, 8.0], ["step_ladder", 330.9, 163.4, 1.8, 8.0], ["step_ladder", 329.2, 164.2, 2.6, 8.0], ["wheelbarrow", 316.2, 164.6, -0.9, 14.0], ["cafe_chair", 317.4, 157.6, PI / 2, 5.0], ["cafe_chair", 317.4, 158.8, PI / 2, 5.0]],
		[["ped_office", 317.4, 157.6, -PI / 2, "film", 0.46], ["ped_grandpa", 317.4, 158.8, -PI / 2, "eat", 0.46], ["ped_kid", 318.6, 163.6, -PI / 2 - 0.5, "point"], ["ped_business", 328.6, 158.4, PI / 2, "phone"], ["ped_nun", 326.6, 166.4, PI, "clasp"]])


## South-west: the pumpkin, who guards it, and who looks after those who guard it.
static func _pumpkin(c: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator) -> void:
	var at := Vector3(301.8, 0, 183.6)
	Arch.put(c, "al_pumpkin", at, 0.0)
	for i in 8:
		var t := i * TAU / 8.0 + PI / 8.0
		City._prop(c, "rope_post", at + Vector3(3.1 * cos(t), 0, 3.1 * sin(t)), -t + PI / 2, Vector3(0.3, 1.0, 0.3), 60.0)
	var bar: Dictionary = Arch.put(c, "al_shed_bar", Vector3(307.8, 0, 177.6), PI + 0.35)
	var w: Array = bar["spots"]["who"][0]
	Airport._who(c, crowd, "ped_waiter", w[0], w[1], "till", rng)
	for i in 3:
		Arch.put(c, "al_bed_red" if i < 2 else "al_bed_leek", Vector3(296.4 + i * 5.2, 0, 192.6), 0.0)
	Arch.put(c, "al_compost", Vector3(294.6, 0, 178.0), -PI / 2)
	_loose(c, crowd, rng, [["cafe_table", 307.6, 182.0, 0.0, 12.0], ["cafe_chair", 307.6, 183.1, 0.0, 5.0], ["cafe_chair", 306.5, 182.0, -PI / 2, 5.0], ["stool", 306.8, 179.6, 0.0, 4.0], ["stool", 308.4, 179.8, 0.0, 4.0], ["wheelbarrow", 298.0, 188.4, 2.2, 14.0], ["trash_can", 310.4, 178.8, 0.0, 9.0], ["gnome", 299.4, 180.2, 0.7, 6.0]],
		[["ped_guard", 299.4, 185.6, 0.0, "guard"], ["ped_guard", 304.2, 185.4, 0.3, "coffee"], ["ped_farmer", 301.8, 179.2, PI, "behind"], ["ped_teacher", 303.0, 179.3, PI + 0.2, "clipboard"], ["ped_lady", 307.6, 183.1, 0.0, "eat", 0.46], ["ped_worker", 306.5, 182.0, -PI / 2, "eat", 0.46], ["ped_grandpa", 308.4, 179.8, 0.0, "eat", 0.62]])


## South-east: the owner's popped out.
static func _five_minutes(c: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator) -> void:
	Arch.put(c, "al_sofa", Vector3(319.6, 0, 180.4), 0.0)
	Arch.put(c, "al_green", Vector3(330.2, 0, 184.6), PI / 2 + PI / 2)
	Arch.put(c, "al_shed_red", Vector3(317.0, 0, 193.0), 0.0)
	for i in 3:
		Arch.put(c, ["al_bed_tomato", "al_bed_carrot", "al_bed_red"][i], Vector3(324.8, 0, 184.6 + i * 2.6), PI)
	Arch.put(c, "al_compost", Vector3(323.6, 0, 193.6), 0.0)
	_loose(c, crowd, rng, [["bathtub", 326.0, 179.2, 0.2, 60.0], ["flamingo", 326.2, 178.0, 2.4, 1.5], ["flamingo", 325.4, 177.8, 0.4, 1.5], ["rocking_chair", 319.8, 192.6, PI, 12.0], ["crt_tv", 319.8, 189.8, 0.0, 14.0], ["wheelbarrow", 328.2, 191.6, 0.2, 14.0]],
		[["ped_parent", 319.6, 176.6, PI, "akimbo"], ["ped_mechanic", 319.8, 192.6, 0.0, "slouch", 0.42], ["ped_beach", 327.6, 186.2, PI / 2, "work"], ["ped_student", 321.8, 187.4, 0.9, "phone2"]])
