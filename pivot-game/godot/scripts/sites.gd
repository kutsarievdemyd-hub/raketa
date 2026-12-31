## What stands out in the country and on the islands, away from the towns: farms, wind turbines, a
## sawmill, a scrapyard, a camp by the lake, the world's largest couch... The models come from
## tools/make_country.py and make_farm.py; the ground's height comes from the land itself (isle.gd).
extends RefCounted

const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Airport = preload("res://scripts/airport.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Isle = preload("res://scripts/isle.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Smash = preload("res://scripts/smash.gd")

const SEA_Y := -1.2
const NORTH := 0.0
const SOUTH := PI
const EAST := -PI / 2
const WEST := PI / 2

## Who's at a spot: [kinds, poses].
const WHO := {
	"farmer": [["ped_farmer"], ["akimbo", "lean"]], "granny": [["ped_granny"], ["cook"]], "tourist": [["ped_tourist", "ped_kid", "ped_beach"], ["reach", "cheer", "map"]],
	"waiter": [["ped_waiter"], ["tray"]], "chef": [["ped_chef"], ["cook"]], "worker": [["ped_worker"], ["work", "carry"]], "hermit": [["ped_grandpa"], ["eat"]],
	"angler": [["ped_fisher"], ["cane", "stand"]], "scientist": [["ped_doctor"], ["work"]], "stargazer": [["ped_student"], ["reach"]],
}
## Who sits: [kinds, poses, the seat's height above the floor].
const SITS := {
	"rocker": [["ped_grandpa"], ["slouch"], 0.48], "porch": [["ped_hair", "ped_farmer"], ["slouch"], 0.48], "sitter": [["ped_kid", "ped_tourist"], ["sit"], 0.05],
	"booth": [["ped_farmer", "ped_grandpa", "ped_driver", "ped_granny", "ped_biker", "ped_lady"], ["eat", "sit", "eat"], 0.48], "drinker": [["ped_driver", "ped_biker", "ped_worker"], ["eat", "sit"], 0.77],
}
## What stands there: [model, its box, how far off it's drawn].
const THINGS := {
	"drum": ["oil_drum", Vector3(0.6, 0.9, 0.6), 130.0], "ladder": ["step_ladder", Vector3(0.6, 1.5, 0.9), 110.0], "jukebox": ["jukebox", Vector3(1.0, 1.6, 0.7), 110.0],
	"logs": ["log_pile", Vector3(3.6, 1.7, 4.4), 260.0], "planks": ["plank_pile", Vector3(1.35, 1.15, 3.5), 220.0],
}


static func ground(x: float, z: float) -> float:
	return Isle.height(x, z)


static func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, ground(x, z) + up, z)


## Takes the trees off a plot that something's about to be built on (the lawns had theirs long before).
static func clear(c: Dictionary, plot: Rect2) -> void:
	c["planted"] = (c["planted"] as Array).filter(func(e: Array) -> bool: return not plot.has_point(Vector2(e[1].x, e[1].z)))


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8181
	_farms(c, rng)
	_road_side(c, rng)
	_woods(c, rng)
	_lake(c, rng)
	_scrap(c, rng)
	_quarry(c, rng)


## A model on the ground, with somebody or something at each of its spots. `how` can say who that is
## in its own way ("who", "sits": as WHO and SITS; a fourth thing there: "on" - the spot's the seat, not
## the floor -, or the chair to put there).
static func put(c: Dictionary, name: String, p: Vector3, yaw: float, rng: RandomNumberGenerator, how := {}) -> Dictionary:
	var it := Arch.put(c, name, p, yaw, how)
	var crowd := Airport._crowd(c, p, 26.0)
	var spots: Dictionary = it["spots"]
	var who: Dictionary = how.get("who", {})
	var sits: Dictionary = how.get("sits", {})
	for n: String in spots:
		var all: Array = spots[n]
		for i in all.size():
			var q: Vector3 = all[i][0]
			var f: float = all[i][1]
			if who.has(n) or sits.has(n):
				var w: Array = who[n] if who.has(n) else sits[n]
				var h: float = w[2] if w.size() > 2 else 0.0
				var chair: String = w[3] if w.size() > 3 else ""
				if chair == "on":
					q.y -= h
				elif chair != "":
					City._prop(c, chair, q, f, Vector3(0.45, 0.9, 0.45), 70.0)
				Airport._who(c, crowd, w[0][(i + rng.randi() % 3) % (w[0] as Array).size()], q, f + (0.0 if h > 0.0 else rng.randf_range(-0.15, 0.15)), w[1][i % (w[1] as Array).size()], rng, h)
			elif WHO.has(n):
				var w: Array = WHO[n]
				Airport._who(c, crowd, w[0][i % (w[0] as Array).size()], q, f + rng.randf_range(-0.15, 0.15), w[1][i % (w[1] as Array).size()], rng)
			elif SITS.has(n):
				var w: Array = SITS[n]
				var h: float = w[2]
				if n in ["sitter", "drinker", "booth"]:
					q.y -= h
				if n in ["rocker", "porch"]:
					City._prop(c, "cafe_chair", q, f, Vector3(0.45, 0.9, 0.45), 70.0)
				Airport._who(c, crowd, w[0][(i + rng.randi() % 3) % (w[0] as Array).size()], q, f, w[1][i % (w[1] as Array).size()], rng, h)
			elif THINGS.has(n):
				var w: Array = THINGS[n]
				City._prop(c, w[0], q, f, w[1], w[2])
	return it


## How heavy the loose things are that a model's spots ask for (city.gd's KNOCKABLE knows more).
const WEIGHS := {
	"armchair": 32.0, "bed": 60.0, "wardrobe": 70.0, "dresser": 40.0, "bathtub": 80.0, "basin": 14.0, "toilet": 28.0, "dining_table": 22.0, "dining_chair": 6.0, "bookshelf": 45.0,
	"writing_desk": 40.0, "globe": 8.0, "tv_stand": 24.0, "kitchenette": 80.0, "fridge": 60.0, "laundry_basket": 3.0, "bust": 24.0, "easel": 7.0, "aquarium": 45.0, "nightstand": 14.0,
	"treadmill": 80.0, "dumbbell_rack": 90.0, "clothes_rack": 14.0, "cafe_table": 12.0, "cafe_chair": 5.0, "armor": 30.0, "grandfather_clock": 40.0, "harp": 34.0, "suitcase": 9.0,
	"rocking_chair": 12.0, "fireplace": 150.0, "organ": 260.0, "stove": 60.0, "sideboard": 45.0, "flamingo": 3.0, "jukebox": 90.0, "arcade": 80.0, "drinks_fridge": 70.0, "lava_lamp": 2.0,
	"mirror": 14.0, "drum_kit": 26.0, "amp": 18.0, "step_ladder": 7.0, "tool_chest": 48.0, "mop_bucket": 5.0, "trophy": 4.0, "pool_table": 180.0, "stool": 5.0, "umbrella_stand": 5.0,
	"display_case": 60.0, "notice_board": 14.0, "vending_machine": 160.0, "booth": 70.0, "gondola": 90.0, "lockers": 70.0, "campfire": 6.0, "oil_drum": 18.0, "rug": 6.0,
}
## Whoever sits on these looks the way the spot does; everything else has its back to the wall.
const CHAIRS := ["dining_chair", "office_chair", "cafe_chair"]


## What the names of a model's spots say (see tools/make_hills.py): "p:couch" something loose, "fix:couch"
## something that stays, "car:kind|kind:#colour", "who:kind|kind:pose|pose", "sit:kinds:poses:seat's height", "t:plant[:size]"
## a plant, "way:half its width" a path from there to the road. `road`: how far away that is.
static func fill(c: Dictionary, spots: Dictionary, at: Vector3, reach: float, rng: RandomNumberGenerator, road := 4.4, way: Material = null) -> void:
	var crowd := Airport._crowd(c, at, reach)
	for n: String in spots:
		var w := n.split(":")
		for q: Array in spots[n]:
			var p: Vector3 = q[0]
			var yaw: float = q[1]
			var one := Array(w[1].split("|")) if w.size() > 1 else []
			match w[0]:
				"p":
					var kg: float = WEIGHS.get(w[1], City.KNOCKABLE.get(w[1], 12.0))
					Precinct._put(c, w[1], p, yaw + (0.0 if w[1] in CHAIRS else PI), kg)
				"fix":
					City._prop(c, w[1], p, yaw + PI, Art.model_box(w[1]).size * 0.96, 150.0)
				"car":
					var kind: String = one[rng.randi() % one.size()]
					var col := Color(w[2]) if w.size() > 2 else Cars.COLORS[rng.randi() % Cars.COLORS.size()] as Color
					Cars.parked(c["root"], kind, col, p, yaw)
				"who":
					var how := w[2].split("|")
					Airport._who(c, crowd, one[rng.randi() % one.size()], p, yaw + rng.randf_range(-0.15, 0.15), how[rng.randi() % how.size()], rng)
				"sit":
					var how := w[2].split("|")
					Airport._who(c, crowd, one[rng.randi() % one.size()], p, yaw, how[rng.randi() % how.size()], rng, float(w[3]))
				"t":
					c["planted"].append([StringName(w[1]), p, rng.randf() * TAU, (float(w[2]) if w.size() > 2 else 1.0) * rng.randf_range(0.92, 1.08), Color(0.96, 1.0, 0.94)])
				"way":
					strip(c, p, p + Basis(Vector3.UP, yaw) * Vector3(0, 0, -road), float(w[1]), way if way != null else c["paving"])


## A path over whatever the ground does between two points.
static func strip(c: Dictionary, a: Vector3, b: Vector3, half: float, m: Material) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var long := d.length()
	if long < 0.2:
		return
	d /= long
	var side := Vector3(-d.z, 0, d.x)
	var n := maxi(1, ceili(long / 0.5))
	var k := maxi(1, ceili(half * 2.0 / 0.7))
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in n + 1:
		for j in k + 1:
			var p := a + d * (long * i / n) + side * (half * (2.0 * j / k - 1.0))
			p.y = maxf(maxf(ground(p.x, p.z), ground(p.x + 0.5, p.z + 0.5)), ground(p.x - 0.5, p.z - 0.5)) + 0.05
			v.append(p - a)
			nor.append(Vector3.UP)
			if i < n and j < k:
				var q := i * (k + 1) + j
				for o in [0, k + 1, 1, 1, k + 1, k + 2]:
					ix.append(q + o)
	# (clockwise from above, whichever way it runs)
	if (v[ix[1]] - v[ix[0]]).cross(v[ix[2]] - v[ix[0]]).y > 0.0:
		ix.reverse()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	Art.note_arrays(mesh, arrays)
	preload("res://scripts/meadow.gd").lay(a, atan2(-d.x, -d.z), PackedFloat32Array([-half, -long, half, 0.0]))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = a
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(c["root"] as Node3D).add_child(mi)


## A model in the way: `box` is what's solid about it. It may lean with the ground.
static func piece(c: Dictionary, model: String, xf: Transform3D, box: Vector3, fade: float) -> void:
	var root: Node3D = c["root"]
	var p := Art.prop(model)
	p.transform = xf
	root.add_child(p)
	City._fade(p, fade)
	var col := Art.solid(root, xf * Vector3(0, box.y * 0.5, 0), box, null, xf.basis, false)
	if Smash.KINDS.has(model):
		Smash.add(model, p, col)


## A fence from corner to corner, in pieces of 3 m that follow the ground. `gaps`: [where, how wide].
static func fence(c: Dictionary, model: String, pts: Array, high: float, fade := 170.0, gaps := [], closed := false) -> void:
	var n := pts.size() if closed else pts.size() - 1
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var k := maxi(1, roundi(a.distance_to(b) / 3.0))
		for j in k:
			var p := a.lerp(b, float(j) / k)
			var q := a.lerp(b, float(j + 1) / k)
			var m := (p + q) * 0.5
			var free := false
			for g in gaps:
				if m.distance_to(g[0]) < g[1]:
					free = true
			if free:
				continue
			var u := at(p.x, p.y)
			var v := at(q.x, q.y)
			var x := (v - u).normalized()
			var z := x.cross(Vector3.UP).normalized()
			var long := u.distance_to(v)
			piece(c, model, Transform3D(Basis(x * (long / 3.0), z.cross(x).normalized(), z), (u + v) * 0.5), Vector3(3.0, high, 0.16), fade)


static func _loose(c: Dictionary, model: String, x: float, z: float, yaw: float, box: Vector3, fade := 130.0) -> void:
	City._prop(c, model, at(x, z), yaw, box, fade)


static func _car(c: Dictionary, kind: String, col: String, x: float, z: float, yaw: float) -> void:
	Cars.parked(c["root"], kind, Color(col), at(x, z, 0.05), yaw)


# ------------------------------------------------------------------ farms

static func _farms(c: Dictionary, rng: RandomNumberGenerator) -> void:
	# Backache Farm: a red barn, two silos, the house looking down the lane
	_tractor(c, put(c, "cf_barn", at(-779.0, -45.0), EAST, rng), "#C23B2E")
	put(c, "cf_silo", at(-776.0, -58.5), EAST, rng)
	put(c, "cf_silo", at(-782.6, -59.5), EAST, rng)
	put(c, "cf_house", at(-733.0, -47.0), SOUTH, rng)
	put(c, "cf_pump", at(-721.5, -25.0), 0.5, rng)
	_car(c, "car_pickup", "#3E6B8E", -746.0, -34.0, 0.3)
	# the dairy over the river, blue barn
	_tractor(c, put(c, "cf_barn2", at(-826.0, 474.0), WEST, rng), "#2F6DB5")
	put(c, "cf_silo", at(-822.0, 488.5), WEST, rng)
	put(c, "cf_house2", at(-876.0, 470.0), SOUTH, rng)
	put(c, "cf_pump", at(-884.0, 501.0), 0.9, rng)
	_car(c, "car_pickup", "#C8322E", -858.0, 488.0, -0.3)
	_car(c, "truck_box", "#F1EDE2", -842.0, 486.0, 2.9)
	# the orchard
	_tractor(c, put(c, "cf_barn3", at(-697.0, 392.0), EAST, rng), "#2E8B4A")
	put(c, "cf_house3", at(-663.0, 380.0), SOUTH, rng)
	_car(c, "car_wagon", "#6B8E5A", -668.0, 403.0, 1.2)
	# pastures
	fence(c, "rail_fence", [Vector2(-712, -66), Vector2(-664, -66), Vector2(-664, -18), Vector2(-712, -18)], 1.15, 170.0, [[Vector2(-712, -40), 3.0]], true)
	fence(c, "rail_fence", [Vector2(-834, -72), Vector2(-802, -72), Vector2(-802, -20), Vector2(-834, -20)], 1.15, 170.0, [[Vector2(-802, -44), 3.0]], true)
	fence(c, "rail_fence", [Vector2(-900, 390), Vector2(-896, 446), Vector2(-838, 446), Vector2(-846, 392)], 1.15, 170.0, [[Vector2(-866, 446), 3.0]], true)
	fence(c, "rail_fence", [Vector2(-762, -14), Vector2(-764, 24), Vector2(-752, 72)], 1.15, 170.0)
	# hay: round ones out where they were made, square ones by the barns
	var hrng := RandomNumberGenerator.new()
	hrng.seed = 4412
	var fields: Array = []
	for land in ["country", "cove", "palm", "volcano", "home"]:
		fields.append_array(Isle.book(land).things.get("fields", []))
	for f: Array in fields:
		var on := Vector2.from_angle(float(f[4]))
		var spot := func(u: float, v: float) -> Vector2:
			return Vector2(f[2], f[3]) + on * u * float(f[5]) + on.orthogonal() * v * float(f[6])
		if f[0] == "hay":
			for i in 5:
				var p: Vector2 = spot.call(-0.8 + 0.4 * i + hrng.randf_range(-0.12, 0.12), hrng.randf_range(-0.85, 0.85))
				_loose(c, "hay_round", p.x, p.y, PI / 2 - float(f[4]) + hrng.randf_range(-0.2, 0.2), Vector3(1.25, 1.5, 1.5), 220.0)
		elif f[0] in ["wheat", "corn", "cabbage"] and hrng.randf() < 0.45:
			# he's outstanding in his field
			var p: Vector2 = spot.call(hrng.randf_range(-0.6, 0.6), hrng.randf_range(-0.6, 0.6))
			piece(c, "scarecrow", Transform3D(Basis(Vector3.UP, hrng.randf() * TAU), at(p.x, p.y)), Vector3(0.4, 2.0, 0.3), 170.0)
	for e in [[-767.0, -37.4], [-838.0, 465.0], [-686.0, 402.0]]:
		for i in 5:
			_loose(c, "hay_bale", e[0] + (i % 3) * 1.1, e[1] + (i / 3) * 0.62, rng.randf_range(-0.1, 0.1), Vector3(1.05, 0.42, 0.5))
		for i in 3:
			_loose(c, "milk_churn", e[0] + 0.3 + i * 0.5, e[1] - 1.6 + rng.randf_range(-0.1, 0.1), rng.randf() * TAU, Vector3(0.42, 0.76, 0.42), 90.0)
		_loose(c, "wheelbarrow", e[0] + 4.2, e[1] + 1.0, rng.randf() * TAU, Vector3(0.7, 0.7, 1.7), 100.0)
	for e in [[-738.6, 77.6, NORTH], [-826.2, 716.0, SOUTH], [-590.6, 393.4, WEST]]:
		_loose(c, "mailbox_farm", e[0], e[1], e[2], Vector3(0.24, 1.4, 0.5), 90.0)
	# and where the work's been left for today
	for e in [[-742.0, 178.0, 0.6, "#2E8B4A"], [-470.0, 176.0, 2.2, "#C23B2E"], [206.0, 802.0, 1.1, "#2F6DB5"], [-181.0, -554.0, -0.8, "#2E8B4A"], [842.0, 606.0, 2.6, "#C23B2E"], [729.0, -40.0, 0.3, "#2F6DB5"]]:
		_car(c, "tractor", e[3], e[0], e[1], e[2])
	# turbines on Windy Ridge
	for e in [[-944.0, 796.0], [-902.0, 812.0], [-858.0, 810.0], [-814.0, 806.0], [-770.0, 792.0], [-1010.0, 800.0], [-1062.0, 772.0]]:
		put(c, "cf_turbine", at(e[0], e[1], -0.15), PI - 0.55, rng)


## In the barn, nose to the door, the key in it.
static func _tractor(c: Dictionary, barn: Dictionary, col: String) -> void:
	for s: Array in barn["spots"].get("tractor", []):
		Cars.parked(c["root"], "tractor", Color(col), s[0], s[1])


# ------------------------------------------------------------------ along the highway

static func _road_side(c: Dictionary, rng: RandomNumberGenerator) -> void:
	put(c, "cf_diner", at(-474.0, 306.0), -2.74, rng)
	put(c, "cf_eat", at(-450.0, 343.0), -2.74 + PI / 2, rng)
	for e in [["car_muscle", "#C8322E", -462.0, 316.0], ["car_wagon", "#8FB0A0", -458.8, 314.4], ["car_pickup", "#E9B83A", -468.6, 319.0], ["bus", "#D9DEE2", -484.0, 326.0]]:
		_car(c, e[0], e[1], e[2], e[3], -2.74 + (0.0 if e[0] != "bus" else 1.57))
	# billboards: how far along Route 66 and a half, on which side
	var way := Isle.way("country", "Route 66 and a half")
	if way.is_empty():
		return
	var s := PackedFloat32Array([0.0])
	for i in range(1, way.size()):
		s.append(s[i - 1] + way[i].distance_to(way[i - 1]))
	for e in [[1, 760.0, 1], [2, 210.0, 1], [3, 470.0, 1], [4, 1480.0, -1], [5, 2880.0, -1], [6, 2140.0, -1], [7, 2500.0, 1], [8, 3260.0, 1], [6, 1010.0, 1], [2, 1840.0, 1]]:
		var i := clampi(s.bsearch(e[1]), 4, way.size() - 5)
		var on := (way[i + 4] - way[i - 4]).normalized()
		var side := Vector3(-on.z, 0, on.x) * float(e[2])      # (to the right of whoever drives that way, if it's 1)
		var p := way[i] + side * 13.0
		# it looks back at whoever's coming, turned in a little to the road
		var look := (-on * float(e[2]) * 0.92 - side * 0.38).normalized()
		put(c, "cf_board%d" % e[0], at(p.x, p.z), atan2(-look.x, -look.z), rng)
	# posts where the road bends
	var next := 60.0
	for i in range(6, way.size() - 6):
		if s[i] < next:
			continue
		var on := (way[i + 3] - way[i - 3]).normalized()
		var a := (way[i + 6] - way[i]).normalized()
		var b := (way[i] - way[i - 6]).normalized()
		next = s[i] + (12.0 if a.dot(b) < 0.996 else 36.0)
		for k in [-1.0, 1.0]:
			var p: Vector3 = way[i] + Vector3(-on.z, 0, on.x) * k * 5.9
			var h := ground(p.x, p.z)
			if h < 0.0 or absf(h - way[i].y) > 1.0:
				continue
			piece(c, "road_post", Transform3D(Basis(Vector3.UP, atan2(on.x, on.z)), Vector3(p.x, h, p.z)), Vector3(0.14, 1.0, 0.1), 110.0)


## A hole with steps in it that somebody's still digging. Nobody remembers what for.
static func _quarry(c: Dictionary, rng: RandomNumberGenerator) -> void:
	_car(c, "excavator", "#F2B21C", -1330.0, 24.0, 1.2)
	_car(c, "excavator", "#F2B21C", -1318.0, 50.0, 2.6)
	_car(c, "truck_box", "#3E6B4E", -1313.0, 30.0, 0.4)
	_car(c, "car_pickup", "#E9E4D8", -1302.0, 38.0, -0.5)
	for e in [[-1334.5, 27.0], [-1335.5, 21.0], [-1322.0, 54.5], [-1316.5, 55.5], [-1325.0, 12.0], [-1308.0, 14.0]]:
		City._prop(c, "cone", at(e[0], e[1]), rng.randf() * TAU, Vector3(0.36, 0.7, 0.36), 130.0)
	for e in [[-1306.0, 46.0, 0.3], [-1304.5, 47.5, 0.1]]:
		City._prop(c, "oil_drum", at(e[0], e[1]), e[2], Vector3(0.6, 0.9, 0.6), 130.0)
	City._prop(c, "porta_potty", at(-1300.5, 44.0), 1.4, Vector3(1.1, 2.3, 1.1), 170.0)
	var crew := Airport._crowd(c, at(-1318.0, 36.0), 34.0)
	Airport._who(c, crew, "ped_worker", at(-1323.0, 28.5), 0.9, "point", rng)
	Airport._who(c, crew, "ped_worker", at(-1321.6, 27.4), 2.5, "akimbo", rng)
	Airport._who(c, crew, "ped_driver", at(-1304.0, 40.4), -0.6, "coffee", rng)


# ------------------------------------------------------------------ up in the woods

static func _woods(c: Dictionary, rng: RandomNumberGenerator) -> void:
	put(c, "cf_mill", at(-1024.0, -177.0), SOUTH, rng)
	for e in [[-1049.0, -160.0, 0.1], [-1044.6, -160.6, 0.02], [-1040.0, -160.0, -0.05]]:
		City._prop(c, "log_pile", at(e[0], e[1]), e[2], Vector3(3.6, 1.7, 4.4), 260.0)
	for e in [[-1000.0, -160.0, 0.0], [-997.6, -160.2, 0.06], [-995.0, -159.6, -0.04], [-1003.0, -161.0, 1.6]]:
		City._prop(c, "plank_pile", at(e[0], e[1]), e[2], Vector3(1.35, 1.15, 3.5), 220.0)
	_car(c, "forklift", "#3C9A5B", -1006.0, -156.0, 0.7)
	_car(c, "truck_box", "#3E6B4E", -1026.0, -156.0, 1.45)
	put(c, "cf_couch", at(-926.0, -245.0), NORTH, rng)
	_car(c, "car_wagon", "#C98A4A", -911.0, -262.0, 2.4)
	put(c, "cf_observ", at(-1292.0, -402.0), -2.36, rng)
	_car(c, "car_van", "#E9E4D8", -1281.0, -389.0, 0.8)


# ------------------------------------------------------------------ the lake

static func _lake(c: Dictionary, rng: RandomNumberGenerator) -> void:
	put(c, "cf_cabin", at(-1100.0, 73.0), SOUTH, rng)
	put(c, "cf_pier", Vector3(-1078.0, SEA_Y + 0.35, 97.5), SOUTH, rng)
	var fire := at(-1054.0, 79.0)
	piece(c, "campfire", Transform3D(Basis.IDENTITY, fire), Vector3(1.1, 0.35, 1.1), 170.0)
	var glow := OmniLight3D.new()
	glow.position = fire + Vector3(0, 0.9, 0)
	glow.light_color = Color("#FF9A40")
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 60.0
	glow.distance_fade_length = 15.0
	(c["root"] as Node3D).add_child(glow)
	var camp := Airport._crowd(c, fire, 24.0)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		var p := fire + Vector3(cos(a), 0, sin(a)) * 2.2
		var yaw := atan2(cos(a), sin(a))
		p.y = ground(p.x, p.z)
		piece(c, "log_seat", Transform3D(Basis(Vector3.UP, yaw), p), Vector3(1.7, 0.45, 0.42), 110.0)
		Airport._who(c, camp, ["ped_kid", "ped_student", "ped_hair"][i], p + Vector3(cos(a), 0, sin(a)) * 0.0, yaw, ["eat", "sit", "sit"][i], rng, 0.46)
	for e in [["tent_yellow", -1061.0, 71.5], ["tent_blue", -1052.0, 70.0], ["tent_green", -1045.0, 75.5], ["tent_yellow", -1046.0, 84.0]]:
		var p := at(e[1], e[2])
		var d := fire - p
		piece(c, e[0], Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p), Vector3(1.9, 1.15, 2.8), 190.0)
	_loose(c, "bbq", -1057.6, 84.2, 0.4, Vector3(0.6, 0.93, 0.6), 90.0)
	Airport._who(c, camp, "ped_chef", at(-1057.0, 85.1), 0.5, "cook", rng)
	_car(c, "car_van", "#6FA8B8", -1070.0, 68.0, 0.9)
	# boats on the water, and one that came ashore
	for e in [["rowboat", -1080.2, 104.0, 0.1], ["rowboat_blue", -1075.8, 108.0, PI + 0.1], ["rowboat_green", -1080.2, 112.0, -0.08], ["rowboat", -1040.0, 168.0, 1.1], ["rowboat_blue", -1112.0, 205.0, 2.4], ["rowboat_green", -1000.0, 214.0, 0.4]]:
		piece(c, e[0], Transform3D(Basis(Vector3.UP, e[3]), Vector3(e[1], SEA_Y - 0.16, e[2])), Vector3(1.3, 0.6, 3.5), 260.0)
	piece(c, "rowboat", Transform3D(Basis(Vector3.UP, 0.7), at(-1062.0, 91.0)), Vector3(1.3, 0.6, 3.5), 200.0)


# ------------------------------------------------------------------ the scrapyard

static func _scrap(c: Dictionary, rng: RandomNumberGenerator) -> void:
	put(c, "cf_gate", at(-505.0, -148.5), NORTH, rng)
	fence(c, "tin_fence", [Vector2(-511.5, -147.0), Vector2(-539.0, -147.0), Vector2(-539.0, -98.0), Vector2(-471.5, -98.0), Vector2(-471.5, -147.0), Vector2(-498.5, -147.0)], 2.3, 260.0)
	put(c, "cf_scrap", at(-519.0, -112.0), -1.1, rng)
	put(c, "cf_cubes", at(-486.0, -102.5), NORTH, rng)
	put(c, "cf_cubes", at(-475.0, -114.0), EAST, rng)
	put(c, "cf_cubes", at(-486.0, -118.0), 0.25, rng)
	put(c, "cf_cubes", at(-533.0, -126.0), WEST, rng)
	var cols := ["#8E5A3E", "#7E8A8E", "#A04A34", "#6E7A5E", "#4E6A7E", "#B08A4A"]
	var kinds := ["car_sedan", "car_wagon", "car", "car_pickup", "car_muscle", "car_van", "car_suv"]
	for i in 7:
		_car(c, kinds[i], cols[i % 6], -496.0 + (i % 4) * 5.4, -136.0 + (i / 4) * 7.5, 0.1 + rng.randf_range(-0.3, 0.3))
	_car(c, "excavator", "#F2B21C", -508.0, -121.0, -1.1)
	for e in [[-520.0, -140.0], [-526.0, -141.0], [-513.0, -138.0], [-500.0, -104.0]]:
		City._prop(c, "tyre_stack", at(e[0], e[1]), rng.randf() * TAU, Vector3(0.7, 0.8, 0.7), 130.0)
	for i in 5:
		City._prop(c, "oil_drum", at(-528.0 + i * 0.8, -103.0 + rng.randf_range(-0.6, 0.6)), rng.randf() * TAU, Vector3(0.6, 0.9, 0.6), 130.0)
	var crew := Airport._crowd(c, at(-505.0, -125.0), 30.0)
	Airport._who(c, crew, "ped_mechanic", at(-509.0, -136.0), 0.6, "akimbo", rng)
	Airport._who(c, crew, "ped_biker", at(-493.0, -131.0), 2.0, "work", rng)
	Airport._who(c, crew, "dog_poodle" if false else "ped_dog", at(-502.0, -141.0), 0.2, "leash", rng)
