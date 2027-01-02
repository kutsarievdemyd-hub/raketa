## The open city around 9 Higgins St.: a grid of streets, blocks of shops and flats, two parks,
## and the suburb on Maple Lane where Mrs. Higgins' old house (the pickup) is.
## Everything is generated from a fixed seed, so host and clients build the same city.
## Axes as in level.gd: y up, the Higgins building's front at z = 0, Higgins St. runs along x at z = 9.3.
extends RefCounted

const Airport = preload("res://scripts/airport.gd")
const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Roads = preload("res://scripts/roads.gd")
const AirTraffic = preload("res://scripts/air_traffic.gd")
const Woods = preload("res://scripts/woods.gd")
const Lift = preload("res://scripts/lift.gd")
const RailTraffic = preload("res://scripts/rail_traffic.gd")
const Skiers = preload("res://scripts/skiers.gd")
const Park = preload("res://scripts/park.gd")
const People = preload("res://scripts/people.gd")
const Fx = preload("res://scripts/fx.gd")
const Birds = preload("res://scripts/birds.gd")
const Litter = preload("res://scripts/litter.gd")
const Shells = preload("res://scripts/shells.gd")
const Smash = preload("res://scripts/smash.gd")
const Islands = preload("res://scripts/islands.gd")
const Cars = preload("res://scripts/cars.gd")
const Rides = preload("res://scripts/rides.gd")
const Interiors = preload("res://scripts/interiors.gd")
const Skins = preload("res://scripts/skins.gd")
const Tarmac = preload("res://scripts/tarmac.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Letters = preload("res://scripts/letters.gd")
const Herds = preload("res://scripts/herds.gd")

const ROAD_X := [-166.0, -102.0, -38.0, 26.0, 90.0, 154.0, 218.0, 282.0]  # centres of the roads that run along z
const ROAD_Z := [-118.7, -54.7, 9.3, 73.3, 137.3, 201.3, 265.3, 329.3]  # centres of the roads that run along x
## The town grew twice. Its first roads were the first OLD_ROADS of each list: whatever was
## generated from those keeps being generated the same way, so the old streets stay as they were.
const OLD_ROADS := 6
const HW := 6.0  # half a road's width
const SW := 3.2  # sidewalk width
const HOLE := Rect2(-12.3, -15.3, 17.6, 15.3)  # the Higgins building has its own floor here

const NAMES_X := ["Bubble Wrap Blvd", "Left Turn Only Rd", "Higgins St", "Maple Ln", "Nope Ave", "Overtime Ave",
	"Box Spring Blvd", "Packing Peanut Pl"]  # roads at ROAD_Z
const NAMES_Z := ["Detour Dr", "Pivot Ave", "Shortcut St", "Couch Ct", "Ramp Rd", "Last Exit Rd",
	"Dolly Pkwy", "This Side Up St"]  # roads at ROAD_X
## The old town is the first 4x4 blocks. These districts were added round it later: they're
## built after it with their own random stream, so the old town keeps its exact layout.
const NEW_BLOCKS := [[4, 0, "works"], [4, 1, "city"], [4, 2, "market"], [4, 3, "suburb"], [0, 4, "suburb"],
	[1, 4, "school"], [2, 4, "gas"], [3, 4, "city"], [4, 4, "storage"]]
## The outer ring, two more streets each way: built last, with a random stream of its own.
const OUTER_BLOCKS := [
	[5, 0, "city"], [6, 0, "park"], [5, 1, "market"], [6, 1, "suburb"], [5, 2, "skate"], [6, 2, "suburb"],
	[5, 3, "fair"], [6, 3, "works"], [5, 4, "city"], [6, 4, "storage"],
	[0, 5, "works"], [1, 5, "city"], [2, 5, "suburb"], [3, 5, "lake"], [4, 5, "city"], [5, 5, "gas"], [6, 5, "suburb"],
	[0, 6, "storage"], [1, 6, "suburb"], [2, 6, "market"], [3, 6, "suburb"], [4, 6, "school"], [5, 6, "city"], [6, 6, "suburb"],
]

## Mrs. Higgins' old house: front-centre of the house, it faces -z (toward Maple Ln).
const PICKUP := Vector3(-139.7, 0.0, 91.5)
const TRUCK_POS := Vector3(-133.5, 0.02, 76.2)
const TRUCK_YAW := -PI / 2  # nose toward +x (east, toward Higgins St.)
const DROPOFF := Vector3(-0.5, 0.0, 1.6)
## Speed bumps on the way (position, runs across a road that goes along x?).
const BUMPS := [
	[Vector3(-84.0, 0.0, 73.3), true], [Vector3(-58.0, 0.0, 73.3), true],
	[Vector3(-38.0, 0.0, 42.0), false], [Vector3(-20.0, 0.0, 9.3), true],
]
## The way from the pickup to the drop-off, keeping right (used by the tests' autopilot).
const ROUTE := [
	Vector3(-60.0, 0, 75.0), Vector3(-41.0, 0, 73.5), Vector3(-36.3, 0, 64.0), Vector3(-36.3, 0, 20.0),
	Vector3(-32.0, 0, 12.0), Vector3(-20.0, 0, 11.0), Vector3(-3.0, 0, 11.0),
]

const SHOPS := [
	["BREAD PITT", "bakery"], ["WOK THIS WAY", "noodles"], ["CURL UP & DYE", "hair salon"],
	["THE CODFATHER", "fish & chips"], ["LETTUCE EAT", "salads (sadly)"], ["PIZZA MY HEART", "since 1999"],
	["TACO 'BOUT IT", "tacos"], ["BEAN THERE", "coffee"], ["SEW WHAT?", "tailor"],
	["GLASS ACT", "window repair"], ["COUCH POTATO", "furniture"], ["OOPS! INSURANCE", "we cover pianos"],
	["THAI TANIC", "it's sinking good"], ["SPLIT ENDS", "barber"], ["THE BIG CHEESE", "deli"],
	["DONUT WORRY", "be happy"], ["PLANET OF THE GRAPES", "fruit"], ["HAIR FORCE ONE", "barber"],
	["SECOND-HAND VASES", "slightly glued"], ["ALL BOXED UP", "storage"], ["BRAKE-UP AUTO", "it's not you"],
	["NEW YOU LAUNDRY", "same you, cleaner"], ["PIVOT PHYSIO", "backs fixed"], ["NOT A FRONT", "legit business"],
]
## Shop names for the newer districts.
const SHOPS2 := [
	["SOFA SO GOOD", "furniture"], ["LOAF & ORDER", "bakery"], ["WOK & ROLL", "noodles"], ["BOX OFFICE", "cardboard boxes"],
	["LIFT & SHIFT GYM", "use your legs"], ["THE GREASY SPOON", "diner"], ["CHAIR-ITY SHOP", "everything must go"],
	["BREW-HA-HA", "coffee & chaos"], ["BEST BUY-ED", "gently used"], ["THE CHIPPING FORECAST", "fish & chips"],
	["MOVE IT MOVE IT", "dance studio"], ["CTRL+ALT+DELI", "sandwiches"], ["BUBBLE TROUBLE", "bubble wrap & tea"],
	["DENT & BUCKLE", "body shop"], ["SCOTCH & TAPE", "office supplies"], ["NO REFUNDS", "electronics"],
]
## ...and for the outer ring.
const SHOPS3 := [
	["FLOOR & MORE", "carpets"], ["THE UPPER CRUST", "pies"], ["NICE ICE BABY", "ice cream"], ["DOUGH RE MI", "bakery"],
	["PANE IN THE GLASS", "windows"], ["FIT HAPPENS", "gym"], ["BOOKED SOLID", "books"], ["THE LOST SOCK", "laundry"],
	["CURRY ON", "curry house"], ["PHO SHO", "noodle soup"], ["DESK JOCKEY", "office chairs"], ["TOOL TIME", "hardware"],
	["LAMP SHADY", "lighting"], ["BED HEAD", "mattresses"], ["CLOCK WORK", "watch repair"], ["ROLL WITH IT", "sushi"],
	["BARK AVENUE", "dog groomer"], ["URBAN LEGEND", "comics"], ["SPACE INVADERS", "self storage"], ["HANDLE IT", "door knobs"],
]
const SIGN_COLORS := ["#E63946", "#2A9D8F", "#3D5A80", "#FF7A1A", "#8E6BFF", "#F26CA7", "#2DA44E", "#1B1F3B"]


static func build(root: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	Shells.reset()
	Smash.reset()
	# the last town's mesh variants and window materials went with it: let go of them too (a
	# new game is built for every job, and holding on cost ~30 MB a job)
	_variant_meshes.clear()
	var c := {
		"rng": rng,
		"root": root,
		"paving": Art.surface("paving", 2.4),
		"grass": Art.surface("grass", 3.0, LAWN),
		"grass_dark": Art.surface("grass", 3.0, Color(0.82, 0.73, 0.70)),
		"asphalt": Art.surface("asphalt", 6.0),
		"curb": Art.flat(Color("#C9C4B8"), 0.8),
		"paint": Art.flat(Color("#F2EEE3"), 0.6),
		"yellow": Art.flat(Color("#FFC93C"), 0.5),
		"dark": Art.flat(Color("#2B2F36"), 0.6),
		"trim": Art.flat(Color("#F4F1EA"), 0.6),
		"hedge": Art.surface("grass", 1.2, Color(0.55, 0.85, 0.5)),
		"roof": Art.surface("concrete", 2.0, Color(0.62, 0.62, 0.66)),
		"walls": [
			Art.surface("plaster", 3.0, Color(0.78, 0.86, 0.95)), Art.surface("plaster", 3.0, Color(0.98, 0.85, 0.7)),
			Art.surface("plaster", 3.0, Color(0.95, 0.75, 0.78)), Art.surface("plaster", 3.0, Color(0.8, 0.92, 0.78)),
			Art.surface("plaster", 3.0, Color(1.0, 0.95, 0.8)), Art.surface("brick", 2.0, Color(1, 1, 1)),
			Art.surface("brick", 2.0, Color(0.85, 0.85, 0.9)), Art.surface("brick", 2.0, Color(1.0, 0.8, 0.7)),
			Art.surface("plaster", 3.0, Color(0.85, 0.8, 0.95)), Art.surface("concrete", 3.0, Color(0.95, 0.95, 0.95)),
		],
		# multimesh batches: name -> Array[Transform3D]
		"win_frame": [], "win_lit": [], "win_dark": [], "win_sky": [], "win_curtain": [],
		"lwin_frame": [], "lwin_lit": [], "lwin_dark": [], "lwin_sky": [], "lwin_curtain": [],
		"mwin_frame": [], "mwin_lit": [], "mwin_dark": [], "mwin_sky": [], "mwin_curtain": [],
		"lintel": [], "spandrel": [], "bracket": [], "bulb": [], "solar": [], "gbal_slab": [], "gbal_glass": [],
		"town": "old", "landmarks_used": {}, "landmark_spots": [], "planted": [],
		"blocks": {}, "seats": [],
		"streets": [], "corners": [], "lamps": [], "quiet": [TRUCK_POS, Vector3(-6.0, 0.0, 9.3)], "closed": [Vector3(-26.0, 0.0, 6.7)], "road_words": [], "potholes": [], "tuft": [], "lawns": [], "no_grass": [], "no_grass_round": [],
		"sill": [], "ac": [], "flower": [], "bal_slab": [], "bal_rail": [], "bal_side": [],
		"fe_plat": [], "fe_rail": [], "fe_stair": [], "fe_ladder": [], "line": [],
		"no_props": [
			Rect2(-150.0, 72.0, 22.0, 11.0),  # the truck and the pickup lawn
			Rect2(-150.0, 73.3, 60.0, 6.0),  # no parked cars right in front of the truck
			Rect2(-34.0, -2.0, 54.0, 20.0),  # the Higgins front (level.gd dresses it)
		],
		"shop_i": 0,
		"shop_windows": [],
		"batches": {},    # (the same, on their way into the tiles: _mm)
		"markers": [],
		"houses": [],
		"buildings": [],  # everything with walls (shells.gd)
	}
	Net.step(0.0, "start")
	_ground(c)
	_roads(c)
	Net.step(0.03, "ground, roads")
	for i in 4:
		for j in 4:
			_block(c, i, j)
			Net.step(0.04 + 0.006 * (i * 4 + j))
	Net.step(0.14, "old town")
	# the newer districts: own random stream and shop names, so the old town stays as it was
	var main_rng := rng
	var drng := RandomNumberGenerator.new()
	drng.seed = 4242
	c["rng"] = drng
	c["shops"] = SHOPS2
	c["town"] = "new"
	var old_shop_i: int = c["shop_i"]
	c["shop_i"] = 0
	for e in NEW_BLOCKS:
		_block(c, e[0], e[1], e[2])
		Net.step(0.18)
	Net.step(0.2, "new blocks")
	# and the outer ring
	var orng := RandomNumberGenerator.new()
	orng.seed = 6464
	c["rng"] = orng
	c["shops"] = SHOPS3
	c["town"] = "outer"
	c["shop_i"] = 0
	for e in OUTER_BLOCKS:
		_block(c, e[0], e[1], e[2])
		Net.step(0.23)
	Net.step(0.25, "outer blocks")
	c["rng"] = main_rng
	c.erase("shops")
	c["shop_i"] = old_shop_i
	_outskirts(c)
	_route_details(c)
	_pickup(c)
	_markers(c)
	Net.step(0.27, "outskirts")
	# the sea, the waterfront and the islands (their own random streams: the city's stays put)
	Islands.build(c)
	Net.step(0.35, "islands")
	Shells.sort_out(c)
	Net.step(0.4, "shells")
	Smash.claim(root, func(p: Vector2) -> bool: return not Shells.near(p, 0.25).is_empty())
	if OS.get_environment("PIVOT_MISSED") != "":
		Shells.tell_missed(root)
	Net.step(0.45, "smash")
	_flush(c)
	Net.step(0.5, "flush")
	_lod_pass(root)
	Net.step(0.55, "lod pass")
	if not loose:
		Tiles.lay(root, draw_k(), c["batches"])
	Net.step(0.74, "tiles")
	_instance_pass(root)
	Net.step(0.78, "instance pass")
	Letters.gather(root, draw_k())
	Net.step(0.8, "letters")
	_occluders(c)
	# everybody else on the road
	Roads.lay(c)
	var tr := Traffic.new()
	tr.name = "Traffic"
	tr.bumps = BUMPS
	root.add_child(tr)
	var halts: Array = []
	for e in c["seats"]:
		if e[0] == "bus_stop":
			halts.append(e[1])
	tr.build(Airport.LOOP, c["lamps"], halts)
	Net.step(0.83, "traffic")
	var air := AirTraffic.new()
	root.add_child(air)
	air.build()
	Net.step(0.84, "air traffic")
	var woods := Woods.new()
	woods.planted = c["planted"]
	Smash.woods = woods
	root.add_child(woods)
	Net.step(0.845, "woods")
	# what goes round by the clock: the lift, the skiers
	var lift := Lift.new()
	root.add_child(lift)
	lift.setup(c["lift_feet"])
	var skiers := Skiers.new()
	root.add_child(skiers)
	skiers.setup()
	Net.step(0.847, "lift")
	var park := Park.new()
	root.add_child(park)
	park.setup(c["park"])
	var trains := RailTraffic.new()
	root.add_child(trains)
	trains.setup()
	var herds := Herds.new()
	root.add_child(herds)
	herds.setup()
	Net.step(0.849, "rides")
	# newspapers blowing down the sidewalks
	var lit := Litter.new()
	lit.name = "Litter"
	root.add_child(lit)
	var lrng := RandomNumberGenerator.new()
	lrng.seed = 77
	var lspots: Array = []
	for i in 4:
		for j in 4:
			var br := _block_rect(i, j)
			for k in 2:
				var z := br.position.y + SW * 0.5 if k == 0 else br.end.y - SW * 0.5
				lspots.append(Vector3(br.position.x + lrng.randf_range(1.0, maxf(2.0, br.size.x - 28.0)), 0, z + lrng.randf_range(-0.6, 0.6)))
	for e in NEW_BLOCKS:
		var br := _block_rect(e[0], e[1])
		lspots.append(Vector3(br.position.x + lrng.randf_range(1.0, maxf(2.0, br.size.x - 28.0)), 0, br.position.y + SW * 0.5))
	var lrng2 := RandomNumberGenerator.new()
	lrng2.seed = 7373
	for e in OUTER_BLOCKS:
		var br := _block_rect(e[0], e[1])
		lspots.append(Vector3(br.position.x + lrng2.randf_range(1.0, maxf(2.0, br.size.x - 28.0)), 0, br.end.y - SW * 0.5))
	lit.setup(lspots, lrng)
	# birds circling over the park, the pickup and downtown
	var birds := Birds.new()
	birds.name = "Birds"
	root.add_child(birds)
	birds.setup([Vector3(-58.0, 0, 105.0), Vector3(-134.0, 0, 92.0), Vector3(-6.0, 0, -20.0), Vector3(60.0, 0, 40.0)], rng)
	var birds2 := Birds.new()
	birds2.name = "Birds2"
	root.add_child(birds2)
	var brng := RandomNumberGenerator.new()
	brng.seed = 3131
	birds2.setup([Vector3(112.0, 0, 40.0), Vector3(-70.0, 0, 170.0), Vector3(125.0, 0, 175.0)], brng)
	var birds3 := Birds.new()
	birds3.name = "Birds3"
	root.add_child(birds3)
	var brng3 := RandomNumberGenerator.new()
	brng3.seed = 3232
	var spots3: Array = []
	for b in [[6, 0], [3, 5], [5, 3], [6, 6]]:
		var bc := _block_rect(b[0], b[1]).get_center()
		spots3.append(Vector3(bc.x, 0, bc.y))
	birds3.setup(spots3, brng3)
	# people on every block's sidewalk
	var ppl := People.new()
	ppl.name = "People"
	root.add_child(ppl)
	for i in 4:
		for j in 4:
			_people_round(c, ppl, _block_rect(i, j), 2 + (rng.randi() % 2), rng)
	var prng := RandomNumberGenerator.new()
	prng.seed = 6161
	for e in NEW_BLOCKS:
		_people_round(c, ppl, _block_rect(e[0], e[1]), 2 + (prng.randi() % 2), prng)
	var prng2 := RandomNumberGenerator.new()
	prng2.seed = 6262
	for e in OUTER_BLOCKS:
		_people_round(c, ppl, _block_rect(e[0], e[1]), 2 + (prng2.randi() % 2), prng2)
	# and on the islands
	var prng3 := RandomNumberGenerator.new()
	prng3.seed = 6363
	for r in c["isle_blocks"]:
		_people_round(c, ppl, r, 1 + (prng3.randi() % 2), prng3)
	Airport.people(c, ppl)
	ppl.settle(c["seats"])
	prng3.seed = 6464
	for w in c["walks"]:
		ppl.add_way(w, 9, prng3, "lava")
	# and some who cross the street now and then
	prng3.seed = 6565
	for i in 7:
		for j in 7:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var on := Vector2i(i, j) + d
				if (i + j + d.y) % 2 == 0 and on.x < 7 and on.y < 7:
					ppl.add_crossers(_block_rect(i, j), _block_rect(on.x, on.y), 2, prng3, c["blocks"].get(Vector2i(_block_rect(i, j).position.round()), ["city", ""])[0])
	# (in the small towns there are no lights: they look left and right)
	var isles: Array = c["isle_blocks"]
	for i in isles.size():
		for k in isles.size():
			var a: Rect2 = isles[i]
			var b: Rect2 = isles[k]
			var beside := absf(b.position.x - a.end.x - 2.0 * HW) < 0.5 and absf(a.position.y - b.position.y) < 0.5 and absf(a.end.y - b.end.y) < 0.5
			var behind := absf(b.position.y - a.end.y - 2.0 * HW) < 0.5 and absf(a.position.x - b.position.x) < 0.5 and absf(a.end.x - b.end.x) < 0.5
			if (beside or behind) and (i + k) % 3 == 0:
				var is_: Array = c["blocks"].get(Vector2i(a.position.round()), ["city", ""])
				ppl.add_crossers(a, b, 2, prng3, is_[0], is_[1])
	Net.step(0.86, "people")
	return {"markers": c["markers"], "houses": c["houses"], "traffic": tr, "air": air, "woods": woods, "lift": lift, "skiers": skiers, "park": park, "trains": trains, "herds": herds, "laps": c.get("laps"), "film": c.get("film"), "lido": c.get("lido"), "market": c.get("market"), "crates": c.get("crates"), "resort": c.get("resort"), "fishing": c.get("fishing"), "headland": c.get("headland"), "treasure": c.get("treasure"), "boats": c.get("boats"), "races": c.get("races"), "favours": c.get("favours"), "guns": c.get("guns"), "dodgems": c.get("dodgems"), "strikers": c.get("strikers"), "fireworks": c.get("fireworks"), "people": ppl, "shops": c["shop_windows"],
		"buildings": c["buildings"], "landmarks": c["landmark_spots"], "transport": c["transport"], "isle_houses": c["isle_houses"], "main_houses": c["main_houses"],
		"cell": c.get("cell", []), "garage": c.get("garage", {})}


static func _people_round(c: Dictionary, ppl: Node3D, r: Rect2, n: int, rng: RandomNumberGenerator) -> void:
	var b: Array = c["blocks"].get(Vector2i(r.position.round()), ["city", ""])
	ppl.add_loop(r, n, rng, b[0], b[1])


## Buildings hide what's behind them: a box occluder inside each one lets the renderer skip
## all of that (the street behind the street, most of the town from down at street level).
## Kept well inside the walls, so a camera grazing a wall is never in it. None in the parking
## garage, whose floors are open. While a building's open only what's above its ground floor hides
## anything (shells.gd).
static func _occluders(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	for b in c["buildings"]:
		if b["kind"] != "city" or b.get("interior", "") == "parking":
			continue
		var r: Rect2 = b["rect"]
		var h: float = b["h"]
		if r.size.x < 4.0 or r.size.y < 4.0 or h < 3.5:
			continue
		var box := BoxOccluder3D.new()
		box.size = Vector3(r.size.x - 1.6, h - 1.4, r.size.y - 1.6)
		var occ := OccluderInstance3D.new()
		occ.occluder = box
		occ.position = Vector3(r.get_center().x, 0.6 + box.size.y * 0.5, r.get_center().y)
		root.add_child(occ)
		b["occ"] = occ


## A building the truck can drive into: its collider box, footprint and wall material.
static func _register(c: Dictionary, body: StaticBody3D, rect: Rect2, h: float, kind: String, wall: Material, n := Vector3.ZERO) -> Dictionary:
	var e := {"rect": rect, "lo": Vector3(rect.position.x, 0.0, rect.position.y), "hi": Vector3(rect.end.x, h, rect.end.y),
		"body": body, "kind": kind, "wall": wall, "h": h}
	body.set_meta("building", c["buildings"].size())
	if n != Vector3.ZERO:
		e["n"] = n
	c["buildings"].append(e)
	return e


## The walls of a building as you see them from afar: the ground floor's (it opens up: shells.gd)
## and the rest. `size`: across x, high, across z; `foot`: the middle of its foot.
static func _hull(parent: Node, foot: Vector3, size: Vector3, m: Material, ring: float = Shells.RING, b: Basis = Basis()) -> void:
	var low := minf(ring, size.y)
	Art.mesh_box(parent, foot + Vector3(0, low * 0.5, 0), Vector3(size.x, low, size.z), m, b, 0.0).set_meta("wall", true)
	if size.y > low + 0.02:
		Art.mesh_box(parent, foot + Vector3(0, (low + size.y) * 0.5, 0), Vector3(size.x, size.y - low, size.z), m, b, 0.0).set_meta("upper", true)


## Marks a door, a window or a gate stuck on a wall: there's a real opening there once the
## building's open. `how`: {"kind": "door" (or "shop", "win", "gate"), "style", ...} (shells.gd _gap).
static func _gap(mi: Node, kind: String, style: String = "", more: Dictionary = {}) -> void:
	var how := {"kind": kind, "style": style}
	how.merge(more)
	mi.set_meta("gap", how)


## Marks something that's only there while the building's shut (what's painted behind a window,
## the bars on it: the real ones are made when it opens).
static func _shut(mi: Node) -> void:
	mi.set_meta("closed", true)


# ------------------------------------------------------------------ helpers

static func _block_rect(i: int, j: int) -> Rect2:
	var x0: float = ROAD_X[i] + HW
	var z0: float = ROAD_Z[j] + HW
	return Rect2(x0, z0, ROAD_X[i + 1] - HW - x0, ROAD_Z[j + 1] - HW - z0)


static func _v(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _yaw_model(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


static func _yaw_face(d: Vector3) -> float:
	return atan2(d.x, d.z)


static func _free_spot(c: Dictionary, p: Vector3) -> bool:
	for r in c["no_props"]:
		if (r as Rect2).has_point(Vector2(p.x, p.z)):
			return false
	return true


## Fades `node`'s meshes out beyond `dist` metres (keeps the far city cheap).
## Thousands of identical boxes and props (same mesh, same material) become one MultiMesh per
## chunk (10-48 m, by how far the thing is visible): far fewer draw calls, no extra vertex memory. Only plain static geometry is
## touched: nothing with a script, a group, a physics body that moves, or a "keep" tag.
static var _variant_meshes := {}

static var loose := OS.has_environment("PIVOT_ZF")   # (for autotest's _look_zfight: nothing batched)

static func _instance_pass(root: Node) -> void:
	if loose:
		return
	var groups := {}
	for g in root.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.has_meta("keep") \
				or not mi.get_groups().is_empty() or mi.get_script() != null:
			continue
		var ok := true
		var xf := mi.transform
		var n: Node = mi.get_parent()
		while n != root:
			if n == null or n.get_script() != null or not n.get_groups().is_empty() \
					or not (n.get_class() == "Node3D" or n.get_class() == "StaticBody3D") or not (n as Node3D).visible:
				ok = false
				break
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		if not ok:
			continue
		# per-surface overrides (tinted trees): bake them into a cached copy of the mesh
		var ov_key := ""
		for k in mi.get_surface_override_material_count():
			var om := mi.get_surface_override_material(k)
			if om != null:
				ov_key += "%d:%d," % [k, om.get_instance_id()]
		if ov_key != "":
			var vkey := "%d|%s" % [mi.mesh.get_instance_id(), ov_key]
			if not _variant_meshes.has(vkey):
				var over: Array = []
				for k in mi.get_surface_override_material_count():
					over.append(mi.get_surface_override_material(k))
				_variant_meshes[vkey] = Art.fold_mesh(mi.mesh, over)
			for k in mi.get_surface_override_material_count():
				mi.set_surface_override_material(k, null)
			mi.mesh = _variant_meshes[vkey]
		# small, short-range things get small chunks so they don't pop in and out as a block
		var csize := 48.0 if mi.visibility_range_end <= 0.0 else clampf(mi.visibility_range_end * 0.35, 10.0, 48.0)
		var cx := int(floor(xf.origin.x / csize))
		var cz := int(floor(xf.origin.z / csize))
		var mat_id := mi.material_override.get_instance_id() if mi.material_override != null else 0
		var key := "%d|%d|%d|%d|%d|%d" % [mi.mesh.get_instance_id(), mat_id, cx, cz, mi.cast_shadow, int(mi.visibility_range_end)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append([mi, xf])
	var merged := 0
	var leftovers: Array = []
	Net.step(0.57, "  grouped")
	_fuse(root, groups)
	Net.step(0.7, "  fused")
	for key in groups:
		var list: Array = groups[key]
		if list.size() < 3 and (list.size() < 2 or (list[0][0] as MeshInstance3D).mesh.get_surface_count() < 2):
			leftovers.append_array(list)
			continue
		var first: MeshInstance3D = list[0][0]
		var center := Vector3.ZERO
		for e in list:
			center += (e[1] as Transform3D).origin
		center /= list.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first.mesh
		mm.instance_count = list.size()
		var off := Transform3D(Basis(), center)
		var inv := off.affine_inverse()
		for i in list.size():
			mm.set_instance_transform(i, inv * (list[i][1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		for i in list.size():
			if (list[i][0] as Node).has_meta("smash"):
				Smash.merged((list[i][0] as Node).get_meta("smash"), mmi, i)
				mmi.set_meta("smash", -1)   # (something in here can go)
			if (list[i][0] as Node).has_meta("bit"):
				var bit: Dictionary = (list[i][0] as Node).get_meta("bit")
				bit.erase("node")
				bit["mm"] = mm
				bit["i"] = i
				bit["x"] = inv * (list[i][1] as Transform3D)
		mmi.material_override = first.material_override
		mmi.cast_shadow = first.cast_shadow
		mmi.lod_bias = first.lod_bias
		mmi.visibility_range_end = first.visibility_range_end
		mmi.visibility_range_end_margin = first.visibility_range_end_margin
		mmi.transform = off
		root.add_child(mmi)
		for e in list:
			(e[0] as Node).free()
		merged += list.size()
	Net.step(0.75, "  multimeshes")
	# the rest are mostly one-of-a-kind boxes (each building has its own sizes): bake them
	# together per material and chunk. Their vertices existed once anyway, so memory stays put.
	var bakes := {}
	for e in leftovers:
		var mi: MeshInstance3D = e[0]
		if mi.mesh.get_surface_count() != 1 or mi.has_meta("smash"):
			continue
		var mat: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		if mat == null:
			continue
		var xf: Transform3D = e[1]
		var cx := int(floor(xf.origin.x / 48.0))
		var cz := int(floor(xf.origin.z / 48.0))
		var key := "%d|%d|%d|%d|%d" % [mat.get_instance_id(), cx, cz, mi.cast_shadow, int(mi.visibility_range_end)]
		if not bakes.has(key):
			bakes[key] = []
		bakes[key].append(e)
	var baked := 0
	var indexed := {}
	var index_len := {}
	for key in bakes:
		var list: Array = bakes[key]
		if list.size() < 2:
			continue
		var first: MeshInstance3D = list[0][0]
		var center := Vector3.ZERO
		for e in list:
			center += (e[1] as Transform3D).origin
		center /= list.size()
		var inv := Transform3D(Basis(), center).affine_inverse()
		var st := SurfaceTool.new()
		var at_ix := 0
		var bits: Array = []   # [what, its first index, how many]
		for e in list:
			var src := _with_index((e[0] as MeshInstance3D).mesh, indexed)
			st.append_from(src, 0, inv * (e[1] as Transform3D))
			var id := src.get_instance_id()
			if not index_len.has(id):
				index_len[id] = (Art.fetch(src, 0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			if (e[0] as Node).has_meta("bit"):
				bits.append([(e[0] as Node).get_meta("bit"), at_ix, index_len[id]])
			at_ix += index_len[id]
		if OS.has_environment("PIVOT_DEBUG_LOD"):
			_report_unindexed(list, first)
		var mi2 := MeshInstance3D.new()
		var arrays := st.commit_to_arrays()
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mi2.mesh = am
		_note_bits(am, arrays, bits, at_ix)
		mi2.material_override = first.material_override if first.material_override != null else first.mesh.surface_get_material(0)
		mi2.cast_shadow = first.cast_shadow
		mi2.visibility_range_end = first.visibility_range_end
		mi2.visibility_range_end_margin = first.visibility_range_end_margin
		mi2.position = center
		root.add_child(mi2)
		for e in list:
			(e[0] as Node).free()
		baked += list.size()
	if OS.has_environment("PIVOT_DEBUG_LOD"):
		print("instance pass: %d meshes -> multimeshes, %d baked into %d" % [merged, baked, bakes.size()])


const FUSE_TRIS := 700     # a piece with more than this that comes in numbers stays a multimesh

## Everything that's just a shape with a surface or a colour on it (walls, kerbs, sills, railings,
## roads) becomes a part of one big mesh for its bit of town: what it's made of goes along in its
## vertices (skins.gd, shaders/town.gdshader). Each used to be a draw call per material. Takes what
## it uses out of `groups`.
static func _fuse(root: Node, groups: Dictionary) -> void:
	var cells := {}       # bit of town, shadow or not, how far off it's drawn, sides, uv -> its pieces
	for key in groups.keys():
		var list: Array = groups[key]
		var mi: MeshInstance3D = list[0][0]
		if mi.has_meta("smash") or list.any(func(e): return (e[0] as Node).has_meta("smash")):
			continue
		var mesh := mi.mesh
		var codes: Array = []
		var tris := 0
		for s in mesh.get_surface_count():
			var code := Skins.code(mi.material_override if mi.material_override != null else mesh.surface_get_material(s))
			if code.is_empty() or not mesh is PrimitiveMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				codes.clear()
				break
			codes.append(code)
			var a := Art.arrays_of(mesh, s)
			tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		if codes.is_empty() or tris > FUSE_TRIS and list.size() > 2:
			continue
		var far := 0
		if mi.visibility_range_end > 0.0:
			far = ceili(mi.visibility_range_end / 20.0) * 20
		var size := 48.0 if far == 0 else clampf(far * 0.35, 16.0, 48.0)
		for e in list:
			var o: Vector3 = (e[1] as Transform3D) * mesh.get_aabb().get_center()
			for s in codes.size():
				var q := "%d|%d|%d|%d|%d|%d" % [floori(o.x / size), floori(o.z / size), mi.cast_shadow, far, int(codes[s][2]), int(codes[s][3])]
				if not cells.has(q):
					cells[q] = []
				cells[q].append([mesh, s, e[1], codes[s], (e[0] as Node).get_meta("bit") if (e[0] as Node).has_meta("bit") else null])
		groups.erase(key)
		for e in list:
			(e[0] as Node).free()
	Net.step(0.58, "  sorted into cells")
	# (the welding is only sums: every core of the processor takes a part of town)
	var jobs: Array = []
	for q: String in cells:
		if jobs.size() % 200 == 0:
			Net.step(0.6)
		for e in cells[q]:
			e.append(Art.arrays_of(e[0], e[1]))      # (fetched here: the cache isn't made for threads)
			e.append((e[0] as Mesh).get_aabb())
		jobs.append({"k": q.split("|"), "list": cells[q]})
	jobs.sort_custom(func(a, b): return (a["list"] as Array).size() > (b["list"] as Array).size())
	Net.step(0.59, "  arrays fetched, %d jobs" % jobs.size())
	var weld := func(i: int) -> void:
		jobs[i]["out"] = _weld(jobs[i]["list"], jobs[i]["k"][5] == "1")
	var id := WorkerThreadPool.add_group_task(weld, jobs.size(), -1, true, "welding the town")
	while not WorkerThreadPool.is_group_task_completed(id):
		Net.step(0.6)
		OS.delay_msec(2)
	WorkerThreadPool.wait_for_group_task_completion(id)
	Net.step(0.65, "  welded")
	var at := 0
	for j in jobs:
		at += 1
		if at % 100 == 0:
			Net.step(0.66 + 0.06 * at / jobs.size())
		var k: PackedStringArray = j["k"]
		var mi := _one_mesh(j["out"], k[4] == "1")
		mi.cast_shadow = int(k[2]) as GeometryInstance3D.ShadowCastingSetting
		if int(k[3]) > 0:
			mi.visibility_range_end = float(k[3])
			mi.visibility_range_end_margin = 4.0
		root.add_child(mi)


## Pieces [mesh, surface, where, code, bit, arrays, box] welded into one: [arrays, middle, bits, how
## many indices]. Runs on any thread.
static func _weld(list: Array, own_uv: bool) -> Array:
	var box := AABB()
	for i in list.size():
		var ab: AABB = (list[i][2] as Transform3D) * (list[i][6] as AABB)
		box = ab if i == 0 else box.merge(ab)
	var center := box.get_center()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var looks := PackedInt32Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var bits: Array = []
	var off := Transform3D(Basis(), -center)
	for e in list:
		var a: Array = e[5]
		var xf: Transform3D = off * (e[2] as Transform3D)
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := pv.size()
		var base := verts.size()
		verts.append_array(xf * pv)
		var pn: PackedVector3Array = Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		if not xf.basis.get_scale().is_equal_approx(Vector3.ONE):
			for i in n:
				pn[i] = pn[i].normalized()
		norms.append_array(pn)
		if e[3][0] == null:
			cols.append_array(a[Mesh.ARRAY_COLOR])
			looks.append_array((a[Mesh.ARRAY_CUSTOM0] as PackedByteArray).to_int32_array())
		else:
			var pc := PackedColorArray()
			pc.resize(n)
			pc.fill(e[3][0])
			cols.append_array(pc)
			var pl := PackedInt32Array()
			pl.resize(n)
			pl.fill(e[3][1])
			looks.append_array(pl)
		if own_uv:
			uvs.append_array(a[Mesh.ARRAY_TEX_UV])
		var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n))
		var from := idx.size()
		var m := pi.size()
		idx.resize(from + m)
		if xf.basis.determinant() < 0.0:
			for i in range(0, m - 2, 3):
				idx[from + i] = base + pi[i]
				idx[from + i + 1] = base + pi[i + 2]
				idx[from + i + 2] = base + pi[i + 1]
		else:
			for i in m:
				idx[from + i] = base + pi[i]
		if e[4] != null:
			bits.append([e[4], from, m])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_CUSTOM0] = looks.to_byte_array()
	if own_uv:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, bits, idx.size()]


static func _one_mesh(w: Array, two_sided: bool) -> MeshInstance3D:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, w[0], [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_note_bits(am, w[0], w[2], w[3])
	var mi := MeshInstance3D.new()
	mi.name = "Town"
	mi.mesh = am
	mi.material_override = Skins.town(two_sided)
	mi.position = w[1]
	return mi


## Which bit of a baked mesh's indices belongs to which piece of a building's ground floor, so
## that Shells can take it out of the street and put it back.
static func _note_bits(am: ArrayMesh, arrays: Array, bits: Array, total: int) -> void:
	if bits.is_empty():
		return
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if ix.size() != total:
		push_warning("a baked mesh's indices don't add up: %d, not %d" % [ix.size(), total])
		return
	var wide := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 65536
	for e in bits:
		var bit: Dictionary = e[0]
		if bit.has("rid"):
			# (a piece of several surfaces: the others go and come with the first)
			var twin := {}
			if not bit.has("more"):
				bit["more"] = []
			(bit["more"] as Array).append(twin)
			bit = twin
		bit.erase("node")
		bit["rid"] = am.get_rid()
		bit["keep"] = am
		bit["ix"] = ix          # (shared: nobody writes to it)
		bit["from"] = int(e[1])
		bit["n"] = int(e[2])
		bit["wide"] = wide


## One shadow for whatever stays put. The walk-up is a few hundred meshes (one per material: the
## skirting, the books, the mugs...), and the lamps in it redraw their shadows, six ways, whenever
## anything moves in their light: the cat always does. That was four thousand draw calls a frame,
## out in the street too. So the static ones cast none, and a few shadow-only meshes (one lot per
## `cell` metres) stand in for them. Call it after _instance_pass().
static func _shadow_pass(root: Node3D, cell: float) -> void:
	if loose:
		return
	var cells := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not gi.visible or gi.get_child_count() > 0 \
				or gi.has_meta("keep") or gi.has_meta("smash") or not gi.get_groups().is_empty() or gi.get_script() != null:
			continue
		var mesh: Mesh = null
		var mm: MultiMesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D:
			mm = (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh if mm != null else null
		if mesh == null:
			continue
		var ok := true
		var xf := gi.transform
		var n: Node = gi.get_parent()
		while n != root:
			if n == null or n.get_script() != null or not n.get_groups().is_empty() \
					or not (n.get_class() == "Node3D" or n.get_class() == "StaticBody3D") or not (n as Node3D).visible:
				ok = false
				break
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for s in mesh.get_surface_count():
			var mat: Material = gi.material_override
			if mat == null and gi is MeshInstance3D:
				mat = (gi as MeshInstance3D).get_surface_override_material(s)
			if mat == null:
				mat = mesh.surface_get_material(s)
			if mat != Skins.town(false) and mat != Skins.town(true) and not Art.opaque(mat):
				ok = false
		if not ok:
			continue
		var at: Array = [xf]
		if mm != null:
			at.clear()
			for i in mm.instance_count:
				at.append(xf * mm.get_instance_transform(i))
		for t in at:
			var ab: AABB = (t as Transform3D) * mesh.get_aabb()
			var m := ab.get_center()
			var tiny := ab.get_longest_axis_size() < 1.2
			var key := "%d|%d|%d|%d" % [int(tiny), floori(m.x / cell), floori(m.y / cell), floori(m.z / cell)]
			if not cells.has(key):
				cells[key] = []
			cells[key].append([mesh, t])
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for key in cells:
		var sh := Art.shadow_of(cells[key], 0.012)
		if String(key).begins_with("1|"):
			sh.visibility_range_end = 30.0 * draw_k()   # (small things: nobody sees their shadows from further off)
		root.add_child(sh)


## A mesh that has an index array. SurfaceTool takes in one without, but as soon as another mesh
## in the bake has indices nothing points at its vertices and it silently isn't drawn (that's
## how half the suburb lost its roofs).
static func _with_index(mesh: Mesh, done: Dictionary) -> Mesh:
	var am := mesh as ArrayMesh
	if am == null or am.surface_get_array_index_len(0) > 0:
		return mesh
	if not done.has(am):
		var st := SurfaceTool.new()
		st.create_from(am, 0)
		st.index()
		done[am] = st.commit()
	return done[am]


static func _report_unindexed(list: Array, first: MeshInstance3D) -> void:
	var bare := []
	for e in list:
		var am := (e[0] as MeshInstance3D).mesh as ArrayMesh
		if am != null and am.surface_get_array_index_len(0) == 0:
			var o: Vector3 = (e[1] as Transform3D).origin
			bare.append("%s/%s (%.1f, %.1f, %.1f)" % [(e[0] as Node).get_parent().name, (e[0] as Node).name, o.x, o.y, o.z])
	if bare.size() > 0 and bare.size() < list.size():
		var mat: Material = first.material_override if first.material_override != null else first.mesh.surface_get_material(0)
		var what := ""
		if mat != null:
			what = str(mat.get_meta("tex", mat.resource_name))
		print("WAS LOST %d of %d [%s] %s" % [bare.size(), list.size(), what, ", ".join(bare.slice(0, 4))])


## Small things don't need to be drawn (or cast shadows) from across town: this cuts the
## draw calls a lot. Runs once over everything the city just built.
## How much further things stay drawn on Medium and High (Settings > Graphics).
static func draw_k() -> float:
	return [1.0, 1.5, 2.0, 2.6][Net.gfx]


## The graphics setting changed: stretch (or shrink) every draw distance under `root`.
static func rescale_ranges(root: Node, ratio: float) -> void:
	if is_equal_approx(ratio, 1.0):
		return
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.has_meta("reach"):
			Tiles.stretch(gi, draw_k())
			continue
		if gi.has_meta("own_range"):
			continue
		if gi.has_meta("blades"):
			# (thinner grass at once, thicker with the next town)
			var mm := (gi as MultiMeshInstance3D).multimesh
			mm.visible_instance_count = int(mm.instance_count * clampf(BLADES[Net.gfx] / maxf(BLADES[gi.get_meta("blades")], 0.01), 0.12, 1.0))
			gi.visibility_range_end = GRASS_FAR[Net.gfx]
			continue
		if gi.visibility_range_end > 0.0:
			gi.visibility_range_end *= ratio
		if gi.visibility_range_begin > 0.0:
			gi.visibility_range_begin *= ratio


static func _lod_pass(root: Node, shadow_min: float = 0.6) -> void:
	var k := draw_k()
	for g in root.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.mesh == null or mi.has_meta("landmark"):
			continue
		var sc := Vector3.ONE
		var n: Node = mi
		while n != null and n != root:
			if n is Node3D:
				sc *= (n as Node3D).scale.abs()
			n = n.get_parent()
		var size := mi.get_aabb().size * sc
		var longest := maxf(size.x, maxf(size.y, size.z))
		if longest < shadow_min:
			var twin := mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			Art.no_shadow(mi)
			if twin:
				continue   # (it was only there for the shadow)
		var cur := mi.visibility_range_end if mi.visibility_range_end > 0.0 else INF
		var want := INF
		if longest < 0.35:
			want = 35.0
		elif longest < 1.2:
			want = 60.0
		elif longest < 3.0:
			want = 100.0
		elif longest < 8.0:
			want = 150.0
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and longest < 3.5:
			want = maxf(longest * 28.0, 25.0)   # (a bench's shadow is a few pixels long before the bench is)
		want *= k
		if want < cur:
			mi.visibility_range_end = want
			mi.visibility_range_end_margin = 4.0


static func _fade(node: Node, dist: float) -> void:
	dist *= draw_k()
	if node.has_meta("proxy"):
		Cars.set_range(node, dist)
		return
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = dist
		g.visibility_range_end_margin = 4.0
	if node is GeometryInstance3D:
		node.visibility_range_end = dist
		node.visibility_range_end_margin = 4.0


## Street stuff you can knock over (mass in kg). Each peer simulates these itself: they're
## just for fun and don't change the score, so they aren't synced.
const KNOCKABLE := {
	"trash_can": 9.0, "mailbox_blue": 35.0, "news_box": 20.0, "bench": 30.0, "bicycle": 12.0,
	"cone": 2.0, "barrier": 10.0, "trash_bags": 6.0, "hydrant": 90.0, "plant": 7.0,
	"coffee_table": 14.0, "coat_rack": 6.0, "cat_tree": 9.0,
	"shopping_cart": 18.0, "porta_potty": 70.0, "gas_pump": 150.0, "pallet_boxes": 40.0, "stroller": 12.0,
	"gnome": 6.0, "vase": 2.0, "piano": 230.0, "couch": 45.0, "lamp": 5.0, "box": 7.0, "drum": 5.0,
	"hay_bale": 18.0, "hay_round": 210.0, "milk_churn": 14.0, "wheelbarrow": 15.0, "mailbox_farm": 14.0, "bbq": 11.0,
	"slalom_red": 2.0, "slalom_blue": 2.0, "sledge": 7.0, "fire_bowl": 24.0, "rope_post": 9.0,
	"sign_works": 16.0, "sign_yard": 3.0, "sign_park": 48.0, "sign_lake": 48.0, "sign_wheel": 48.0, "sign_skate": 48.0,
}
## What forklifts come in.
const LIFTS := [Color("#D8452F"), Color("#F2B21C"), Color("#2F7FB8"), Color("#3C9A5B")]
const CLANGY := ["mailbox_blue", "news_box", "barrier", "trash_can", "bicycle", "coat_rack", "shopping_cart", "gas_pump", "stroller"]


static func _prop(c: Dictionary, model_name: String, pos: Vector3, yaw: float, collider: Vector3 = Vector3.ZERO, fade: float = 110.0) -> Node3D:
	var root: Node3D = c["root"]
	if model_name == "tree":
		if c.get("town", "") == "palm":
			Islands.palm(c, pos, c["rng"])  # Palm Isle grows palms
		else:
			town_tree(c, pos, yaw)
		return null
	if model_name in ["bench", "bus_stop"] and c.has("seats"):
		c["seats"].append([model_name, pos, yaw, c.get("town", "")])   # somebody may be waiting there (people.gd)
	if model_name == "bus_stop" and c.has("road_words"):
		c["road_words"].append(["BUS", Vector2(pos.x, pos.z)])
	if collider != Vector3.ZERO and KNOCKABLE.get(model_name, 0.0) > 0.0:
		return _knockable(c, model_name, pos, yaw, collider, fade)
	var p := Art.prop(model_name)
	p.position = pos
	p.rotation.y = yaw
	root.add_child(p)
	_fade(p, fade)
	var col: Node3D = null
	if SHAPES.has(model_name):
		col = StaticBody3D.new()
		col.transform = p.transform
		for q in SHAPES[model_name]:
			Art.shape_box(col, q[0], q[1], Basis.from_euler(q[2]) if q.size() > 2 else Basis())
		root.add_child(col)
	elif collider != Vector3.ZERO:
		var b := Basis(Vector3.UP, yaw)
		col = Art.solid(root, pos + Vector3(0, collider.y * 0.5, 0), collider, null, b, false)
	if Smash.KINDS.has(model_name):
		Smash.add(model_name, p, col)
	return p


## Props you can get into, or under: what of them is solid, [middle, size(, how it's turned)].
const SHAPES := {
	"treadmill": [[Vector3(0, 0.1, 0.02), Vector3(0.78, 0.2, 1.84)], [Vector3(0, 0.98, -0.72), Vector3(0.76, 0.75, 0.2)]],
	"bus_stop": [[Vector3(0, 1.3, 0.62), Vector3(3.1, 2.5, 0.1)], [Vector3(-1.5, 1.3, 0.05), Vector3(0.09, 2.5, 1.2)], [Vector3(1.5, 1.3, 0.05), Vector3(0.09, 2.5, 1.2)],
		[Vector3(0, 2.55, 0), Vector3(3.2, 0.12, 1.4)], [Vector3(0, 0.27, 0.36), Vector3(2.4, 0.54, 0.44)]],
	"soccer_goal": [[Vector3(-3.66, 1.24, 0), Vector3(0.12, 2.48, 0.12)], [Vector3(3.66, 1.24, 0), Vector3(0.12, 2.48, 0.12)], [Vector3(0, 2.44, 0), Vector3(7.44, 0.12, 0.12)],
		[Vector3(0, 1.1, 1.35), Vector3(7.3, 2.45, 0.06), Vector3(-0.42, 0, 0)], [Vector3(-3.66, 0.75, 0.85), Vector3(0.05, 1.5, 1.6)], [Vector3(3.66, 0.75, 0.85), Vector3(0.05, 1.5, 1.6)]],
}


## Something put together in code that's solid: `make` builds it (Art.made: all of a kind are one mesh), `boxes`
## [[middle, size]...] are what you run into, `made` what it's of and `spec` how it goes (solids.gd).
static func _thing(c: Dictionary, key: String, make: Callable, xf: Transform3D, boxes: Array, made: String, spec: Array = []) -> Node3D:
	var m := Art.made(key, make)
	m.transform = xf
	c["root"].add_child(m)
	var sb := StaticBody3D.new()
	sb.transform = xf
	for q in boxes:
		Art.shape_box(sb, q[0], q[1])
	_is(sb, made, spec)
	sb.set_meta("drawn", [m])
	c["root"].add_child(sb)
	return m


## Says what a solid's made of and how it gives way, where that can't be seen from its size and its look (solids.gd).
static func _is(body: Node, made: String, spec: Array = []) -> Node:
	body.set_meta("made", made)
	if not spec.is_empty():
		body.set_meta("spec", spec)
	return body


## A clipped hedge from `a` to `b`: leaves (woods.gd draws them) round a dark inside, in lengths. Each goes
## when something drives into it.
static func _hedge(c: Dictionary, a: Vector3, b: Vector3, high: float = 0.9) -> void:
	var along := b - a
	var one := 1.76 * high / 0.94
	var n := maxi(1, roundi(along.length() / one))
	one = along.length() / n
	var yaw := atan2(-along.z, along.x)
	var basis := Basis(Vector3.UP, yaw)
	var snow: bool = c.get("town", "") == "snow"
	for k in n:
		var at := a.lerp(b, (k + 0.5) / n)
		var sb := Art.solid(c["root"], at + Vector3(0, high * 0.46, 0), Vector3(one, high * 0.92, high * 0.64), Art.flat(Color("#46642F"), 0.95), basis, true, 0.0)
		if snow:
			Art.mesh_box(sb, Vector3(0, high * 0.56, 0), Vector3(one, high * 0.2, high * 0.86), c["hedge"], Basis(), 0.06)
		var v := fposmod(at.x * 0.731 + at.z * 1.377, 1.0)
		var grown := [&"hedge_a" if k % 2 == 0 else &"hedge_b", at, yaw + (PI if v > 0.5 else 0.0), high / 0.94, Color(0.90 + 0.14 * v, 1.0, 0.88 + 0.12 * v)]
		c["planted"].append(grown)
		_is(sb, "leaf")
		sb.set_meta("plants", [grown])


## What grows in each town's streets and gardens: [kind, size]. A block has trees of one kind.
const TREES := {
	"": [[&"lime_b", 0.92], [&"maple_a", 0.66], [&"apple_a", 1.05], [&"birch_b", 0.70], [&"oak_b", 0.66], [&"lime_b", 0.84], [&"lime_b", 1.0], [&"oak_b", 0.72]],
	"cove": [[&"pine_b", 0.72], [&"birch_b", 0.70], [&"lime_b", 0.86], [&"fir_b", 0.72]],
	"country": [[&"oak_b", 0.80], [&"apple_a", 1.12], [&"lime_b", 1.0], [&"birch_b", 0.80], [&"maple_a", 0.72]],
	"snow": [[&"snowfir_c", 1.15], [&"snowfir_b", 0.72], [&"snowfir_c", 0.95], [&"snowfir_b", 0.62]],
}


## A tree somewhere in a town (woods.gd draws it, and lets it fall).
static func town_tree(c: Dictionary, pos: Vector3, yaw: float) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var size := lerpf(0.88, 1.14, inverse_lerp(0.85, 1.35, rng.randf_range(0.85, 1.35)))
	rng.randi()   # (it used to pick the colour: the town's random stream stays as it was)
	if not c.has("planted"):
		return
	var some: Array = TREES.get(c.get("town", ""), TREES[""])
	var one: Array = some[_tree_kind(pos) % some.size()]
	var k := fposmod(pos.x * 0.731 + pos.z * 1.377, 1.0)
	c["planted"].append([one[0], pos, yaw, float(one[1]) * size, Color(0.92 + 0.16 * k, 1.0, 0.92 + 0.10 * (1.0 - k))])


## Each block's trees are of a kind, like a planted street: a row of them matches, and draws
## together. Out of town (the islands) it goes by the spot.
static func _tree_kind(pos: Vector3) -> int:
	var i := -1
	var j := -1
	for k in ROAD_X.size() - 1:
		if pos.x >= ROAD_X[k] and pos.x < ROAD_X[k + 1]:
			i = k
	for k in ROAD_Z.size() - 1:
		if pos.z >= ROAD_Z[k] and pos.z < ROAD_Z[k + 1]:
			j = k
	if i < 0 or j < 0:
		i = 1000 + int(floor(pos.x / 60.0))
		j = 1000 + int(floor(pos.z / 60.0))
	return absi(hash(Vector2i(i, j))) % 8


static func _knockable(c: Dictionary, model_name: String, pos: Vector3, yaw: float, collider: Vector3, fade: float) -> Node3D:
	var m := _knock_node(c, Art.prop(model_name), "Knock_" + model_name, KNOCKABLE[model_name], pos, yaw, collider, fade,
		"clang" if model_name in CLANGY else "bonk")
	(m.get_parent() as Node).set_meta("kind", model_name)
	if model_name == "bicycle":
		(m.get_parent() as Node).add_to_group("bicycles")  # free roam: hop on
	return m


## A loose thing standing on the ground at a local spot, its front toward local direction `d`:
## pushed about by whoever walks into it, knocked flying by the truck, broken if it's hit hard.
## Its collider is its model's bounds, and it stands on the ground wherever the model's origin is.
static func _junk(c: Dictionary, f: Transform3D, model_name: String, x: float, z: float, d: Vector3, fade: float) -> RigidBody3D:
	var box: AABB = Interiors.model_aabb(model_name)
	var m := Art.prop(model_name)
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	m.position = shift
	var holder := Node3D.new()
	holder.add_child(m)
	_knock_node(c, holder, "Knock_" + model_name, KNOCKABLE[model_name], f * Vector3(x, 0, z), _yaw_model(f.basis * d),
		box.size * 0.96, fade, "clang" if model_name in CLANGY else "bonk")
	var b := holder.get_parent() as RigidBody3D
	b.set_meta("kind", model_name)
	b.set_meta("box", AABB(box.position + shift, box.size))  # (where the model is in the body)
	return b


## Anything loose the truck can knock flying: `m` is its look, `collider` a box on the ground.
static func _knock_node(c: Dictionary, m: Node3D, body_name: String, mass: float, pos: Vector3, yaw: float, collider: Vector3,
		fade: float, snd: String) -> Node3D:
	var b := RigidBody3D.new()
	b.name = body_name
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 4 | 8 | 16
	b.mass = mass
	b.can_sleep = true
	b.angular_damp = 0.8
	var pm := PhysicsMaterial.new()
	pm.friction = 0.7
	pm.bounce = 0.15
	b.physics_material_override = pm
	b.position = pos + Vector3(0, 0.01, 0)
	b.rotation.y = yaw
	if body_name == "Knock_hay_round":
		var cs := CollisionShape3D.new()      # (it rolls)
		var drum := CylinderShape3D.new()
		drum.radius = collider.y * 0.52
		drum.height = collider.x
		cs.shape = drum
		cs.position = Vector3(0, collider.y * 0.52, 0)
		cs.rotation.z = PI / 2
		b.add_child(cs)
	else:
		Art.shape_box(b, Vector3(0, collider.y * 0.5, 0), collider)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = Vector3(0, collider.y * 0.4, 0)
	b.add_child(m)
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.set_meta("snd", snd)
	b.body_entered.connect(_on_knock.bind(b))
	b.set_meta("base", pos)
	Art.smooth(b)
	c["root"].add_child(b)
	b.sleeping = true
	_fade(m, minf(fade, 55.0))
	if collider.y < 0.9:
		for g in m.find_children("*", "GeometryInstance3D", true, false):
			Art.no_shadow(g)
	return m


static func _on_knock(other: Node, b: RigidBody3D) -> void:
	if not b.is_inside_tree():
		return      # (the whole town's on its way from the menu into the game)
	var v := b.linear_velocity.length() + b.angular_velocity.length() * 0.3
	var kind: String = b.get_meta("kind", "")
	# pots break when they hit the floor (or a couch hits them)
	if kind == "plant" and not b.has_meta("burst") and v > 3.2 and b.is_inside_tree():
		b.set_meta("burst", true)
		var model: Node3D = b.get_child(b.get_child_count() - 1)
		Fx.shards(b.get_parent(), b.global_position + Vector3(0, 0.3, 0), [Color("#C8643C"), Color("#B5552F"), Color("#3E8E4E"), Color("#5A3A22")], 16, 0.07, 3.0)
		Fx.dust(b.get_parent(), b.global_position + Vector3(0, 0.2, 0), 1.4, Color(0.45, 0.32, 0.2))
		var snd = b.get_tree().get_first_node_in_group("sfx")
		if snd != null:
			snd.play_at("shatter", b.global_position, -2.0, 0.9)
		# what's left: the plant lying in a heap of soil
		model.scale = Vector3(1.1, 0.35, 1.1)
		model.rotation.z = 1.3
		return
	# a hydrant knocked off its base by the truck: water everywhere
	if kind == "hydrant" and not b.has_meta("burst") and other is PhysicsBody3D \
			and (other.collision_layer & 2) != 0 and v > 1.0:
		b.set_meta("burst", true)
		Fx.geyser(b.get_parent(), b.get_meta("base"), 28.0)
		var w = b.get_tree().get_first_node_in_group("world")
		if w != null:
			w.on_city_damage("hydrants")
		var s = b.get_tree().get_first_node_in_group("sfx")
		if s != null:
			s.play_at("shatter", b.global_position, 0.0, 0.5)
	# somebody was in there
	if kind == "porta_potty" and not b.has_meta("yelled") and v > 2.2 and b.is_inside_tree():
		b.set_meta("yelled", true)
		var pw = b.get_tree().get_first_node_in_group("world")
		if pw != null and pw.has_method("say_at") and pw.voice != null and pw.voice.count("potty") > 0:
			pw.say_at(b.global_position + Vector3(0, 1.2, 0), "ped_m", "potty", "Someone inside", Color("#BFE3F5"))
	# hit hard enough, it breaks (metal things bend)
	if Smash.knocked(b.get_tree().get_first_node_in_group("world"), b, kind, other, b.linear_velocity.length()):
		return
	if v < 1.5 or not b.is_inside_tree():
		return
	var last: float = b.get_meta("last_snd", -10.0)
	var now := Net.now()
	if now - last < 0.25:
		return
	b.set_meta("last_snd", now)
	var sfx = b.get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		sfx.play_at(b.get_meta("snd"), b.global_position, clampf(-14.0 + v * 2.0, -14.0, 0.0), randf_range(0.85, 1.2))


## (the texture on its own is a green that hurts: by day like a felt-tip, by night like a neon sign)
const LAWN := Color(0.93, 0.79, 0.79)

## Little tufts of grass scattered over a lawn (one multimesh for the whole city).
static func _tufts(c: Dictionary, rect: Rect2, per_m2: float) -> void:
	if c.get("town", "") == "snow":
		return
	var rng: RandomNumberGenerator = c["rng"]
	var n := int(rect.get_area() * per_m2)
	for i in n:
		var p := rect.position + rect.size * Vector2(rng.randf(), rng.randf())
		var sc := rng.randf_range(0.6, 1.4)
		c["tuft"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.6), sc)), _v(p, 0.02)))
	# (the thick grass comes later, from its own random numbers: the city's must not shift)
	c["lawns"].append(rect)


const BLADES := [0.0, 0.9, 1.6, 2.6]             # a square metre, by quality
const GRASS_FAR := [45.0, 70.0, 90.0, 115.0]

## Grass: clumps of curved blades swaying in the wind, thick on Settings > Graphics > High.
## Grouped in 24 m cells that fade out with distance, so only the lawns near you are drawn.
static func _grass(c: Dictionary, building_cells: Dictionary) -> void:
	var per_m2: float = BLADES[Net.gfx]
	var bare := {}
	for r: Rect2 in c["no_grass"]:
		for gx in range(int(floor(r.position.x / 16.0)), int(floor(r.end.x / 16.0)) + 1):
			for gz in range(int(floor(r.position.y / 16.0)), int(floor(r.end.y / 16.0)) + 1):
				var key := Vector2i(gx, gz)
				if not bare.has(key):
					bare[key] = []
				bare[key].append(r)
	c["no_grass_cells"] = bare
	var xs: Array = c["tuft"].filter(func(t: Transform3D) -> bool: return _grass_ok(c, Vector2(t.origin.x, t.origin.z)))
	if per_m2 > 0.0:
		for rect: Rect2 in c["lawns"]:
			var r := RandomNumberGenerator.new()
			r.seed = int(rect.position.x * 73.0 + rect.position.y * 19.0 + rect.size.x * 7.0)
			for i in int(rect.get_area() * per_m2):
				var q := rect.position + rect.size * Vector2(r.randf(), r.randf())
				var inside := false
				for br: Rect2 in building_cells.get(Vector2i(int(floor(q.x / 16.0)), int(floor(q.y / 16.0))), []):
					if br.has_point(q):
						inside = true
						break
				if inside or not _grass_ok(c, q):
					continue
				var sc := r.randf_range(0.7, 1.3)
				xs.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * r.randf_range(0.75, 1.35), sc)), _v(q, 0.01)))
	if xs.is_empty():
		return
	var cells := {}
	for t: Transform3D in xs:
		var key := Vector2i(int(floor(t.origin.x / 24.0)), int(floor(t.origin.z / 24.0)))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(t)
	var mesh := _grass_clump()
	var mat := _grass_material()
	var far: float = GRASS_FAR[Net.gfx]
	var mix := RandomNumberGenerator.new()
	mix.seed = 77
	for key in cells:
		var list: Array = cells[key]
		for i in range(list.size() - 1, 0, -1):      # (any first so many of them are spread over all of it)
			var j := mix.randi_range(0, i)
			var was = list[i]
			list[i] = list[j]
			list[j] = was
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Grass"
		mmi.set_meta("blades", Net.gfx)
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = far
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		c["root"].add_child(mmi)
	if Net.gfx >= 1:
		_flowers(c, building_cells)


## Not under the lake or the carousel, nor through a path, a walkway or a flower bed.
static func _grass_ok(c: Dictionary, q: Vector2) -> bool:
	var near: Array = c["no_grass"]
	if c.has("no_grass_cells"):
		near = c["no_grass_cells"].get(Vector2i(int(floor(q.x / 16.0)), int(floor(q.y / 16.0))), [])
	for r: Rect2 in near:
		if r.has_point(q):
			return false
	for r: Rect2 in c["no_grass_round"]:
		var d := (q - r.get_center()) / (r.size * 0.5)
		if d.length_squared() < 1.0:
			return false
	return true


## A few flowers in the grass: daisies, buttercups, a pink one, a blue one.
static func _flowers(c: Dictionary, building_cells: Dictionary) -> void:
	var cols := [Color("#FFFFFF"), Color("#FFE066"), Color("#FF9EC4"), Color("#A9C8FF"), Color("#FFB866")]
	var cells := {}
	for rect: Rect2 in c["lawns"]:
		var r := RandomNumberGenerator.new()
		r.seed = int(rect.position.x * 31.0 + rect.position.y * 57.0) + 99
		for i in int(rect.get_area() * 0.06):
			var q := rect.position + rect.size * Vector2(r.randf(), r.randf())
			var inside := false
			for br: Rect2 in building_cells.get(Vector2i(int(floor(q.x / 16.0)), int(floor(q.y / 16.0))), []):
				if br.has_point(q):
					inside = true
					break
			if inside or not _grass_ok(c, q):
				continue
			# little patches: a couple more of the same colour nearby
			var col: Color = cols[r.randi() % cols.size()]
			for k in r.randi_range(1, 4):
				var qq := q + Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5))
				var key := Vector2i(int(floor(qq.x / 24.0)), int(floor(qq.y / 24.0)))
				if not cells.has(key):
					cells[key] = []
				cells[key].append([Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.25)), _v(qq, 0.0)), col])
	var mesh := _flower_mesh()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec4 petal;
varying float part;
void vertex() {
	petal = INSTANCE_CUSTOM;
	part = COLOR.a;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float w = sin(TIME * 1.9 + o.x * 0.23 + o.z * 0.19) * 0.5;
	VERTEX.x += w * 0.03 * VERTEX.y / 0.16;
}
void fragment() {
	vec3 stem = vec3(0.22, 0.45, 0.16);
	vec3 eye = vec3(1.0, 0.82, 0.25);
	ALBEDO = part < 0.25 ? stem : (part > 0.75 ? eye : petal.rgb);
	ROUGHNESS = 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for key in cells:
		var list: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Flowers"
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 45.0 * draw_k()
		mmi.visibility_range_end_margin = 8.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		c["root"].add_child(mmi)


## A stem (alpha 0), five petals (alpha 0.5) and a yellow middle (alpha 1).
static func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 0.16, 0)
	for v in [Vector3(-0.006, 0, 0), Vector3(0.006, 0, 0), top, Vector3(0, 0, -0.006), Vector3(0, 0, 0.006), top]:
		st.set_color(Color(1, 1, 1, 0.0))
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var sd := Vector3(-d.z, 0.0, d.x)
		var tip := top + d * 0.05 + Vector3(0, 0.008, 0)
		for v in [top + sd * 0.012, tip + sd * 0.014, tip - sd * 0.014, top + sd * 0.012, tip - sd * 0.014, top - sd * 0.012]:
			st.set_color(Color(1, 1, 1, 0.5))
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		for v in [top + Vector3(0, 0.012, 0), top + Vector3(cos(a0), 0.0, sin(a0)) * 0.014 + Vector3(0, 0.01, 0), top + Vector3(cos(a1), 0.0, sin(a1)) * 0.014 + Vector3(0, 0.01, 0)]:
			st.set_color(Color(1, 1, 1, 1.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


static var _clump: ArrayMesh
static var _grass_mat: ShaderMaterial


## One clump: seven thin curved blades leaning out from the middle (alpha = height, for the wind).
static func _grass_clump() -> ArrayMesh:
	if _clump != null:
		return _clump
	var v := PackedVector3Array()
	var up := PackedVector3Array()
	var col := PackedColorArray()
	var ix: Array = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var r := RandomNumberGenerator.new()
	r.seed = 1234
	for b in 7:
		var ang := TAU * float(b) / 7.0 + r.randf_range(-0.3, 0.3)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-out.z, 0.0, out.x)
		var h := r.randf_range(0.16, 0.30)
		var lean := r.randf_range(0.04, 0.10)
		var base := out * r.randf_range(0.0, 0.05)
		var w := r.randf_range(0.018, 0.028)
		# three segments that narrow and bend outwards: a little arc, not a cone. (Corners 0-5 go up it
		# two by two, 6 is its tip, 7 and 8 its foot once it's no more than one broad triangle)
		var o := v.size()
		var put := func(at: Vector3, f: float) -> void:
			v.append(at)
			up.append(Vector3.UP)
			col.append(Color(1, 1, 1, f))
		for k in 3:
			var f := float(k) / 3.0
			var mid := base + out * lean * f * f + Vector3(0, h * f, 0)
			put.call(mid - side * w * (1.0 - f * 0.85), f)
			put.call(mid + side * w * (1.0 - f * 0.85), f)
		put.call(base + out * lean + Vector3(0, h, 0), 1.0)
		put.call(base - side * w * 1.45, 0.0)
		put.call(base + side * w * 1.45, 0.0)
		for i in [0, 2, 1, 1, 2, 3, 2, 4, 3, 3, 4, 5, 4, 6, 5]:
			ix[0].append(o + i)
		for i in [0, 4, 1, 1, 4, 5, 4, 6, 5]:
			ix[1].append(o + i)
		ix[2].append_array([o + 7, o + 6, o + 8])
		if b % 2 == 0:
			ix[3].append_array([o + 7, o + 6, o + 8])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = up
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = ix[0]
	# (how far off each may be: the simpler ones from some 9, 20 and 45 metres on)
	_clump = ArrayMesh.new()
	_clump.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {0.016: ix[1], 0.034: ix[2], 0.08: ix[3]})
	return _clump


static func _grass_material() -> ShaderMaterial:
	if _grass_mat != null:
		return _grass_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 root_col : source_color = vec3(0.20, 0.32, 0.12);
uniform vec3 tip_col : source_color = vec3(0.56, 0.69, 0.29);
varying float h;
varying vec3 wp;
void vertex() {
	h = COLOR.a;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	wp = origin;
	float ph = origin.x * 0.23 + origin.z * 0.19;
	float gust = sin(TIME * 0.7 + origin.x * 0.05) * 0.5 + 0.5;
	float w = sin(TIME * 1.9 + ph) * (0.5 + gust * 0.6) + sin(TIME * 4.1 + ph * 2.3) * 0.15;
	VERTEX.x += w * 0.05 * h * h;
	VERTEX.z += w * 0.03 * h * h;
}
void fragment() {
	// lighter and darker patches across a lawn, and a bit of yellow here and there
	float patch = sin(wp.x * 0.21 + sin(wp.z * 0.13) * 2.0) * sin(wp.z * 0.17 + 1.3) * 0.5 + 0.5;
	vec3 c = mix(root_col, tip_col, h);
	c = mix(c * 0.86, c * 1.12, patch);
	c = mix(c, vec3(0.78, 0.74, 0.32), 0.18 * smoothstep(0.7, 1.0, patch) * h);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	// lit like the lawn under it (no dark backsides), with light shining through the tips
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = vec3(0.22, 0.32, 0.08) * h;
}
"""
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = sh
	return _grass_mat


static func _flat(c: Dictionary, rect: Rect2, y: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = rect.size
	mi.mesh = pm
	mi.material_override = m
	mi.position = _v(rect.get_center(), y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c["root"].add_child(mi)
	# a path, a walkway or a patio laid on a lawn: the grass doesn't grow up through it
	if m.get_meta("tex", "") != "grass" and _on_lawn(c, rect):
		c["no_grass"].append(rect.grow(0.2))


static func _on_lawn(c: Dictionary, rect: Rect2) -> bool:
	for l: Rect2 in c["lawns"]:
		if l.intersects(rect):
			return true
	return false


## A window pane as shaders/panes.gdshader wants it: how much of a lamp is on inside, whether the
## curtains are drawn, and the colour of its frame.
static func pane(lit: float, curtain: bool, frame: Color) -> Color:
	return Color(frame, lit * 0.49 + (0.5 if curtain else 0.0))


## Day or night: windows with a lamp on glow at night, and only just show by day. The street
## lamps are on at night only, too.
static func set_daylight(k: float) -> void:
	Tiles.panes_look().set_shader_parameter("daylight", k)
	for sides in [false, true]:
		Skins.town(sides).set_shader_parameter("lamps", lerpf(1.0, 0.06, k))


## A batch of equal pieces from all over the town (where they are: c[`key`]), worth drawing up to
## `far` metres off on Low (0: always). They go into the tiles with everything else (tiles.gd). `m` is
## what they're made of, or, for window panes, how they look (pane()). See-through ones stay a batch.
static func _mm(c: Dictionary, key: String, mesh: Mesh, m: Variant, shadows: bool = false, far: float = 0.0, of: String = "") -> void:
	var xs: Array = c[key if of == "" else of]
	if xs.is_empty():
		return
	if m is Color and loose:
		var some: Array = []
		for x in xs:
			some.append([x, m])
		c["root"].add_child(Tiles.panes(some))
		return
	if not loose and (m is Color or not Skins.code(m).is_empty()):
		c["batches"][key] = [mesh, m, xs, shadows, far, c["taken"].get(key, {})]
		Shells.batches[key] = [{"mesh": mesh}, m]
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "MM_" + key
	mmi.multimesh = mm
	Shells.batches[key] = [mm, m]
	if loose:
		mmi.set_meta("xs", xs)
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c["root"].add_child(mmi)
	var taken: Dictionary = c.get("taken", {}).get(key, {})
	for i in taken:
		var bit: Dictionary = taken[i]
		var one := {"mm": mm, "i": i, "x": xs[i]}
		if bit.is_empty():
			bit.merge(one)
		else:
			if not bit.has("more"):
				bit["more"] = []
			(bit["more"] as Array).append(one)


## Boxes welded into one mesh: [[centre, size, basis (optional)], ...].
static func _welded(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		st.append_from(_box(p[1]), 0, Transform3D(p[2] if p.size() > 2 else Basis(), p[0]))
	return st.commit()


## An iron railing `w` long and `h` high: its frame, or the bars that go in it.
static func _railing(w: float, h: float, along_z: bool, bars: bool) -> ArrayMesh:
	var q := Basis(Vector3.UP, PI * 0.5) if along_z else Basis()
	var parts: Array = []
	if bars:
		var k := int(round(w / 0.16))
		for i in range(1, k):
			parts.append([q * Vector3(-w * 0.5 + w * i / k, 0.02, 0), Vector3(0.024, h - 0.12, 0.024), q])
	else:
		parts.append([q * Vector3(0, h * 0.5 - 0.025, 0), Vector3(w, 0.05, 0.065), q])
		parts.append([q * Vector3(0, -h * 0.5 + 0.08, 0), Vector3(w, 0.04, 0.04), q])
		for s in [-1.0, 1.0]:
			parts.append([q * Vector3(s * (w * 0.5 - 0.02), 0, 0), Vector3(0.045, h, 0.045), q])
	return _welded(parts)


static func _box(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


static func _quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


static func _flush(c: Dictionary) -> void:
	# what's on a building's ground floor has to come out of the tiles when that opens (shells.gd), and
	# what's on every floor above it (storeys.gd)
	c["taken"] = {}
	for b: Dictionary in c["buildings"]:
		if b.has("rows"):
			Shells.Storeys.mark(b, c["taken"])
		for e: Array in b.get("mm", []):
			if not c["taken"].has(e[0]):
				c["taken"][e[0]] = {}
			var bit := {}
			c["taken"][e[0]][e[1]] = bit
			e.append(bit)
	# windows look into little rooms (interior mapping shader), each one a bit different;
	# cream frames on most buildings, dark steel on lofts and art deco, graphite on modern ones
	for pre in ["", "l", "m"]:
		var fc: Color = {"": Color("#F4F1EA"), "l": Color("#2E3238"), "m": Color("#5A5F66")}[pre]
		_mm(c, pre + "win_frame", _quad(Vector2(1.5, 1.8)), Art.flat(fc, 0.5, 0.3 if pre != "" else 0.0))
		_mm(c, pre + "win_lit", null, pane(1.0, false, fc))
		_mm(c, pre + "win_dark", null, pane(0.0, false, fc))
		_mm(c, pre + "win_sky", null, pane(0.15, false, fc))
		_mm(c, pre + "win_curtain", null, pane(0.3, true, fc))
	var trim: Material = c["trim"]
	_mm(c, "lintel", _box(Vector3(1.95, 0.24, 0.16)), Art.flat(Color("#CFC8BA"), 0.85), true, 150.0)
	_mm(c, "spandrel", _box(Vector3(1.3, 0.7, 0.05)), Art.flat(Color("#5A4632"), 0.45, 0.5))
	_mm(c, "bracket", _box(Vector3(0.16, 0.32, 0.34)), trim, false, 60.0)
	_mm(c, "bulb", _box(Vector3(0.1, 0.1, 0.1)), Art.glow(Color("#FFE8A3"), 2.6), false, 60.0)
	_mm(c, "solar", _box(Vector3(1.05, 0.05, 1.7)), Art.flat(Color("#23345C"), 0.15, 0.6), true, 150.0)
	_mm(c, "gbal_slab", _box(Vector3(2.3, 0.16, 1.24)), Art.flat(Color("#E8E6E1"), 0.7), true)
	var bal_glass := StandardMaterial3D.new()
	bal_glass.albedo_color = Color(0.75, 0.88, 0.95, 0.4)
	bal_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bal_glass.roughness = 0.05
	bal_glass.metallic_specular = 0.9
	_mm(c, "gbal_glass", _box(Vector3(2.28, 0.95, 0.03)), bal_glass)
	var iron := Art.flat(Color("#2B2F36"), 0.5, 0.6)
	_mm(c, "sill", _box(Vector3(1.6, 0.08, 0.16)), trim, false, 150.0)
	_mm(c, "ac", _box(Vector3(0.62, 0.42, 0.45)), Art.flat(Color("#C9CED6"), 0.5, 0.3), true, 60.0)
	_mm(c, "flower", _box(Vector3(1.1, 0.22, 0.24)), Art.flat(Color("#FF6B9A"), 0.7), true, 60.0)
	_mm(c, "bal_slab", _box(Vector3(1.98, 0.12, 0.98)), trim, true)
	# railings: the frames everywhere, the bars (which cast no shadows) up close
	for e in [["bal_rail", 2.0, false], ["bal_side", 0.95, true], ["fe_rail", 2.4, false]]:
		_mm(c, e[0], _railing(e[1], 0.9, e[2], false), iron, true, 150.0)
		_mm(c, e[0] + "_bars", _railing(e[1], 0.9, e[2], true), iron, false, 35.0, e[0])
	# fire escapes: slatted landings, flights of steps between two strings, a ladder at the bottom
	var slats: Array = [[Vector3(0, -0.02, -0.4), Vector3(2.4, 0.07, 0.05)], [Vector3(0, -0.02, 0.4), Vector3(2.4, 0.07, 0.05)]]
	for k in 5:
		slats.append([Vector3(0, 0.02, -0.46 + k * 0.23), Vector3(2.4, 0.035, 0.17)])
	_mm(c, "fe_plat", _welded(slats), iron, true, 150.0)
	var level := Basis(Vector3.BACK, -0.78)
	var steps: Array = [[Vector3(0, 0, -0.33), Vector3(4.1, 0.14, 0.04)], [Vector3(0, 0, 0.33), Vector3(4.1, 0.14, 0.04)]]
	for k in 12:
		steps.append([Vector3(-1.9 + k * 0.345, 0, 0), Vector3(0.24, 0.035, 0.64), level])
	_mm(c, "fe_stair", _welded(steps), iron, true, 150.0)
	var rungs: Array = [[Vector3(-0.22, 0, 0), Vector3(0.04, 2.0, 0.04)], [Vector3(0.22, 0, 0), Vector3(0.04, 2.0, 0.04)]]
	for k in 7:
		rungs.append([Vector3(0, -0.85 + k * 0.28, 0), Vector3(0.44, 0.03, 0.03)])
	_mm(c, "fe_ladder", _welded(rungs), iron, true, 60.0)
	# no grass growing inside the houses (it shows once the truck opens one up)
	var cells := {}
	for b in c["buildings"]:
		var br: Rect2 = b["rect"]
		for gx in range(int(floor(br.position.x / 16.0)), int(floor(br.end.x / 16.0)) + 1):
			for gz in range(int(floor(br.position.y / 16.0)), int(floor(br.end.y / 16.0)) + 1):
				var key := Vector2i(gx, gz)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(br.grow(0.2))
	var kept: Array = []
	for t: Transform3D in c["tuft"]:
		var q := Vector2(t.origin.x, t.origin.z)
		var inside := false
		for br: Rect2 in cells.get(Vector2i(int(floor(q.x / 16.0)), int(floor(q.y / 16.0))), []):
			if br.has_point(q):
				inside = true
				break
		if not inside:
			kept.append(t)
	c["tuft"] = kept
	_grass(c, cells)
	Tarmac.dress(c)
	# painted lines of any size (parking stalls, the school pitch): a unit box, scaled per instance
	_mm(c, "line", _box(Vector3(1, 0.01, 1)), c["paint"])


# ------------------------------------------------------------------ ground and roads

static func _ground(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var x0: float = ROAD_X[0] - 60.0
	var x1: float = ROAD_X[ROAD_X.size() - 1] + 60.0
	var z0: float = ROAD_Z[0] - 60.0
	var z1: float = ROAD_Z[ROAD_Z.size() - 1] + 60.0
	var m: Material = c["asphalt"]
	# asphalt everywhere, except under the Higgins building (it has its own floor)
	Art.block(root, Vector3(x0, -1, z0), Vector3(x1, 0, HOLE.position.y), m)
	Art.block(root, Vector3(x0, -1, HOLE.end.y), Vector3(x1, 0, z1), m)
	Art.block(root, Vector3(x0, -1, HOLE.position.y), Vector3(HOLE.position.x, 0, HOLE.end.y), m)
	Art.block(root, Vector3(HOLE.end.x, -1, HOLE.position.y), Vector3(x1, 0, HOLE.end.y), m)
	# (the city used to end in walls at the outer roads: now the waterfront and the sea do)
	var ex0: float = ROAD_X[0] - HW - SW
	var ex1: float = ROAD_X[ROAD_X.size() - 1] + HW + SW
	var ez0: float = ROAD_Z[0] - HW - SW
	var ez1: float = ROAD_Z[ROAD_Z.size() - 1] + HW + SW
	# the outer sidewalks
	_flat(c, Rect2(ex0, ez0, ex1 - ex0, SW), 0.012, c["paving"])
	_flat(c, Rect2(ex0, ez1 - SW, ex1 - ex0, SW), 0.012, c["paving"])
	_flat(c, Rect2(ex0, ez0 + SW, SW, ez1 - ez0 - 2 * SW), 0.012, c["paving"])
	_flat(c, Rect2(ex1 - SW, ez0 + SW, SW, ez1 - ez0 - 2 * SW), 0.012, c["paving"])


static func _roads(c: Dictionary) -> void:
	_streets(c, ROAD_X, ROAD_Z, 0.0, 0.0)
	# traffic lights, one for each way there is to come from (beyond the crossing, on the right, its arm over the
	# lane), and street-name signs
	var na := ROAD_X.size()
	var nb := ROAD_Z.size()
	var q := HW + 0.7
	for a in na:
		for b in nb:
			var p := Vector3(ROAD_X[a], 0, ROAD_Z[b])
			if int(a > 0) + int(a < na - 1) + int(b > 0) + int(b < nb - 1) > 2:
				if b < nb - 1:
					_traffic_light(c, p, Vector3(q, 0, -q), PI * 0.5, false)
				if b > 0:
					_traffic_light(c, p, Vector3(-q, 0, q), -PI * 0.5, false)
				if a > 0:
					_traffic_light(c, p, Vector3(q, 0, q), 0.0, true)
				if a < na - 1:
					_traffic_light(c, p, Vector3(-q, 0, -q), PI, true)
			if a < na - 1 and b < nb - 1:
				_street_sign(c, p + Vector3(q + 0.9, 0, q + 0.9), NAMES_X[b], NAMES_Z[a])


## `at`: which corner of the crossing in `p`; `ew`: it's for those who come along x.
static func _traffic_light(c: Dictionary, p: Vector3, at: Vector3, yaw: float, ew: bool) -> void:
	_prop(c, "traffic_light", p + at, yaw, Vector3(0.25, 5.2, 0.25), 160.0)
	c["lamps"].append([p + at, yaw, Vector2(p.x, p.z).round(), ew, Smash.items.size() - 1])     # (what burns in it: lights.gd)


## Tells the road painters (tarmac.gd) about the streets on the centre lines `xs` and `zs`. `yx`, `yz`:
## how high the ground of those along x and along z lies.
static func _streets(c: Dictionary, xs: Array, zs: Array, yx: float, yz: float) -> void:
	for z in zs:
		for i in xs.size() - 1:
			c["streets"].append([Vector2(xs[i], z), Vector2(xs[i + 1], z), yx])
	for x in xs:
		for j in zs.size() - 1:
			c["streets"].append([Vector2(x, zs[j]), Vector2(x, zs[j + 1]), yz])
	for i in xs.size():
		for j in zs.size():
			var arms: Array = []
			if i > 0:
				arms.append(Vector2(-1, 0))
			if i < xs.size() - 1:
				arms.append(Vector2(1, 0))
			if j > 0:
				arms.append(Vector2(0, -1))
			if j < zs.size() - 1:
				arms.append(Vector2(0, 1))
			c["corners"].append([Vector2(xs[i], zs[j]), maxf(yx, yz), arms])


static func _street_sign(c: Dictionary, p: Vector3, name_x: String, name_z: String) -> void:
	var root: Node3D = c["root"]
	Art.solid(root, p + Vector3(0, 1.5, 0), Vector3(0.09, 3.0, 0.09), c["dark"])
	var green := Art.flat(Color("#1F7A4D"), 0.5)
	# the board along x names the road along x, and vice versa
	Art.mesh_box(root, p + Vector3(0, 2.95, 0), Vector3(2.4, 0.34, 0.05), green)
	Art.mesh_box(root, p + Vector3(0, 2.55, 0), Vector3(0.05, 0.34, 2.4), green)
	for s in [-1.0, 1.0]:
		var l := Art.label(root, p + Vector3(0, 2.95, s * 0.035), name_x.to_upper(), 40, Color.WHITE, false)
		l.rotation.y = 0.0 if s > 0 else PI
		l.outline_size = 0
		var l2 := Art.label(root, p + Vector3(s * 0.035, 2.55, 0), name_z.to_upper(), 40, Color.WHITE, false)
		l2.rotation.y = PI / 2 if s > 0 else -PI / 2
		l2.outline_size = 0
		_fade(l, 70.0)
		_fade(l2, 70.0)


# ------------------------------------------------------------------ blocks

static func _block(c: Dictionary, i: int, j: int, want: String = "") -> void:
	var r := _block_rect(i, j)
	var kind := "city"
	if want != "":
		kind = want
	elif i == 2 and j == 1:
		kind = "higgins"
	elif j == 3 and i != 2:
		kind = "suburb"
	elif (i == 2 and j == 3) or (i == 0 and j == 0):
		kind = "park"
	_block_at(c, r, kind, i, j)


## A block of `kind` on the rect `r` (the islands use this too, with their own rects).
static func _block_at(c: Dictionary, r: Rect2, kind: String, i: int = 9, j: int = 9) -> void:
	c["blocks"][Vector2i(r.position.round())] = [kind, c.get("town", "")]   # (who walks there: people.gd)
	_district_gates(c, r, kind)
	# sidewalk ring + curb, the inside is paving or grass
	_sidewalks(c, r, kind)
	match kind:
		"city":
			_city_block(c, r, false)
		"higgins":
			_city_block(c, r, true)
		"suburb":
			_suburb(c, r, i == 0)
		"park":
			_park(c, r, i == 2)
		"works":
			_works(c, r)
		"market":
			_market(c, r)
		"gas":
			_gas(c, r)
		"storage":
			_storage(c, r)
		"school":
			_school(c, r, "404" if j < 5 else "500")
		"lake":
			_lake(c, r)
		"fair":
			_fair(c, r)
		"skate":
			_skate(c, r)
	_street_furniture(c, r, kind)


static func _sidewalks(c: Dictionary, r: Rect2, kind: String) -> void:
	var root: Node3D = c["root"]
	var inner := r.grow(-SW)
	if kind == "higgins":
		# paving all around the Higgins building's own floor
		_flat(c, Rect2(r.position.x, r.position.y, r.size.x, HOLE.position.y - r.position.y), 0.012, c["paving"])
		_flat(c, Rect2(r.position.x, HOLE.position.y, HOLE.position.x - r.position.x, HOLE.size.y), 0.012, c["paving"])
		_flat(c, Rect2(HOLE.end.x, HOLE.position.y, r.end.x - HOLE.end.x, HOLE.size.y), 0.012, c["paving"])
		_flat(c, Rect2(r.position.x, HOLE.end.y, r.size.x, r.end.y - HOLE.end.y), 0.012, c["paving"])
	elif kind == "city":
		_flat(c, r, 0.012, c["paving"])
	elif kind in ["market", "gas", "storage", "works", "school", "skate"]:
		# a sidewalk ring; the lot inside is the asphalt (or dirt) underneath
		_flat(c, Rect2(r.position.x, r.position.y, r.size.x, SW), 0.012, c["paving"])
		_flat(c, Rect2(r.position.x, r.end.y - SW, r.size.x, SW), 0.012, c["paving"])
		_flat(c, Rect2(r.position.x, r.position.y + SW, SW, r.size.y - 2 * SW), 0.012, c["paving"])
		_flat(c, Rect2(r.end.x - SW, r.position.y + SW, SW, r.size.y - 2 * SW), 0.012, c["paving"])
		if kind == "works":
			_flat(c, inner, 0.01, Art.surface("concrete", 4.0, Color(0.78, 0.62, 0.45)))
		elif kind == "school":
			_flat(c, inner, 0.01, c["paving"])
	else:
		_flat(c, Rect2(r.position.x, r.position.y, r.size.x, SW), 0.012, c["paving"])
		_flat(c, Rect2(r.position.x, r.end.y - SW, r.size.x, SW), 0.012, c["paving"])
		_flat(c, Rect2(r.position.x, r.position.y + SW, SW, r.size.y - 2 * SW), 0.012, c["paving"])
		_flat(c, Rect2(r.end.x - SW, r.position.y + SW, SW, r.size.y - 2 * SW), 0.012, c["paving"])
		_flat(c, inner, 0.014, c["grass"])
		_tufts(c, inner, 0.35)
	# curbs (visual; the step is only a few centimetres so nothing snags on it)
	var cy := 0.05
	Art.mesh_box(root, Vector3(r.get_center().x, cy, r.position.y), Vector3(r.size.x, 0.1, 0.22), c["curb"])
	Art.mesh_box(root, Vector3(r.get_center().x, cy, r.end.y), Vector3(r.size.x, 0.1, 0.22), c["curb"])
	Art.mesh_box(root, Vector3(r.position.x, cy, r.get_center().y), Vector3(0.22, 0.1, r.size.y), c["curb"])
	Art.mesh_box(root, Vector3(r.end.x, cy, r.get_center().y), Vector3(0.22, 0.1, r.size.y), c["curb"])


## Shops and flats around the edge of a block. For the Higgins block, the south side is level.gd's.
static func _city_block(c: Dictionary, r: Rect2, higgins: bool) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var inner := r.grow(-SW)
	var d := rng.randf_range(11.0, 14.0)
	var first: int = c["buildings"].size()
	# north row (faces -z) and south row (faces +z) run the full width
	_row(c, Vector2(inner.position.x, inner.position.y), Vector2(1, 0), inner.size.x, d, Vector3(0, 0, -1), true)
	if not higgins:
		_row(c, Vector2(inner.position.x, inner.end.y - d), Vector2(1, 0), inner.size.x, d, Vector3(0, 0, 1), true)
	# west and east rows fill in between
	var z_end := inner.end.y - d
	if higgins:
		z_end = HOLE.position.y + 1.3  # stop behind the neighbours that level.gd builds
	_row(c, Vector2(inner.position.x, inner.position.y + d), Vector2(0, 1), z_end - inner.position.y - d, d, Vector3(-1, 0, 0), false)
	_row(c, Vector2(inner.end.x - d, inner.position.y + d), Vector2(0, 1), z_end - inner.position.y - d, d, Vector3(1, 0, 0), false)
	# courtyard: grass, a tree or two, washing lines nobody can see
	var court := Rect2(inner.position.x + d, inner.position.y + d, inner.size.x - 2 * d, (z_end - inner.position.y) - 2 * d if not higgins else z_end - inner.position.y - d - 0.5)
	if court.size.x > 4.0 and court.size.y > 4.0:
		_flat(c, court, 0.02, c["grass"])
		for k in 2:
			var p := _v(court.position + court.size * Vector2(rng.randf_range(0.25, 0.75), rng.randf_range(0.25, 0.75)))
			_prop(c, "tree", p, rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 90.0)
	_yard_windows(c, c["buildings"].slice(first), Rect2(court.position, Vector2(court.size.x, z_end - court.position.y)))
	if higgins:
		_next_door(c, inner)


## Windows on the backs of a block's houses, where they look onto its courtyard. (From a random
## stream of its own, so nothing else in town moves.)
static func _yard_windows(c: Dictionary, backs: Array, court: Rect2) -> void:
	if court.size.x < 4.0 or court.size.y < 4.0:
		return
	var rng: RandomNumberGenerator = c["rng"]
	var own := RandomNumberGenerator.new()
	own.seed = int(absf(court.position.x * 31.0 + court.position.y * 7.0)) + 77
	c["rng"] = own
	for b in backs:
		var r: Rect2 = b["rect"]
		var n := Vector3.ZERO
		if absf(r.end.y - court.position.y) < 0.1:
			n = Vector3(0, 0, 1)
		elif absf(r.position.y - court.end.y) < 0.1:
			n = Vector3(0, 0, -1)
		elif absf(r.end.x - court.position.x) < 0.1:
			n = Vector3(1, 0, 0)
		elif absf(r.position.x - court.end.x) < 0.1:
			n = Vector3(-1, 0, 0)
		if n == Vector3.ZERO or b["kind"] != "city" or not b.get("landmark", "hotel") == "hotel":
			continue
		# the bit of its back wall that's on the yard
		var lo := maxf(r.position.x, court.position.x)
		var hi := minf(r.end.x, court.end.x)
		if n.x != 0.0:
			lo = maxf(r.position.y, court.position.y)
			hi = minf(r.end.y, court.end.y)
		if hi - lo < 4.2:
			continue
		var base := _facade_base(r, n)
		if n.x == 0.0:
			base.x = (lo + hi) * 0.5
		else:
			base.z = (lo + hi) * 0.5
		var style: String = b.get("style", "")
		var wsty := {"no_bal": true, "no_fe": true}
		if style in ["loft", "deco"]:
			wsty["prefix"] = "l"
		elif style == "modern":
			wsty["prefix"] = "m"
		# (a glass tower is all glass above its stone foot)
		_windows(c, base, Vector3(-n.z, 0, n.x), n, hi - lo, 4.4 if style == "glass" else float(b["h"]) - 0.3, 1.6, true, wsty)
	c["rng"] = rng


## Shops for the two houses west of the walk-up and the one east of it.
const NEXT_DOOR := [["GROUNDS FOR DIVORCE", "coffee"], ["LIFT WITH YOUR KNEES", "gym"], ["WARDROBE MALFUNCTION", "furniture"]]

## The houses either side of the walk-up, as good as any in town (they have shops, and rooms
## behind their walls), and windows on the walk-up's own back. All from a random stream of
## their own: the rest of the town stays as it was.
static func _next_door(c: Dictionary, inner: Rect2) -> void:
	var keep := {}
	for k in ["rng", "shop_i", "shops"]:
		keep[k] = c.get(k)
	c["shops"] = NEXT_DOOR
	c["shop_i"] = 0
	var walls: Array = c["walls"]
	var z0 := inner.end.y - 14.0
	for e in [[inner.position.x, -20.6, "loft", 10.5, 7, [Vector3(-1, 0, 0)], 3], [-20.6, HOLE.position.x, "classic", 13.5, 4, [], 5],
			[HOLE.end.x, inner.end.x, "deco", 10.5, 0, [Vector3(1, 0, 0)], 1]]:
		var r2 := RandomNumberGenerator.new()
		r2.seed = e[6]
		var sr := RandomNumberGenerator.new()
		sr.seed = 40 + int(e[6])
		c["rng"] = r2
		_styled(c, sr, e[2], Rect2(e[0], z0, e[1] - e[0], 14.0), Vector3(0, 0, 1), e[5], e[3], walls[e[4]], e[1] - e[0])
	var r3 := RandomNumberGenerator.new()
	r3.seed = 77
	c["rng"] = r3
	var wsty := {"no_bal": true, "no_fe": true}
	for y0 in [1.6, 8.0]:
		_windows(c, Vector3(-6.0, 0, -10.33), Vector3(1, 0, 0), Vector3(0, 0, -1), 11.0, y0 + 1.8, y0, false, wsty)
	for k in keep:
		if keep[k] == null:
			c.erase(k)
		else:
			c[k] = keep[k]


## A row of buildings starting at `start` (min corner in x/z) going along `dir` for `length`,
## `depth` deep, the street facade facing `n`.
static func _row(c: Dictionary, start: Vector2, dir: Vector2, length: float, depth: float, n: Vector3, ends_open: bool) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var s := 0.0
	var first := true
	while s < length - 0.5:
		var w := rng.randf_range(9.0, 16.0)
		if length - s - w < 7.0:
			w = length - s
		var lo := start + dir * s
		var size := Vector2(w, depth) if dir.x != 0 else Vector2(depth, w)
		var last := s + w >= length - 0.5
		var sides: Array = []
		if ends_open and first:
			sides.append(Vector3(-1, 0, 0))
		if ends_open and last:
			sides.append(Vector3(1, 0, 0))
		_building(c, Rect2(lo, size), n, sides)
		s += w
		first = false


static func _building(c: Dictionary, rect: Rect2, n: Vector3, sides: Array) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var h: float = [7.5, 10.5, 10.5, 13.5, 13.5, 16.5, 19.5, 22.5][rng.randi() % 8]
	h = minf(h, float(c.get("h_max", 99.0)))  # (a village keeps low)
	var walls: Array = c["walls"]
	var wall: Material = walls[rng.randi() % walls.size()]
	# the looks come from the plot's own seed; the town's random stream is used exactly as before
	var sr := RandomNumberGenerator.new()
	sr.seed = hash("%.2f|%.2f|%.1f" % [rect.position.x, rect.position.y, h])
	var t := Vector3(-n.z, 0, n.x)
	var width := absf(Vector3(rect.size.x, 0, rect.size.y).dot(t))
	var depth := absf(Vector3(rect.size.x, 0, rect.size.y).dot(n))
	var style := _pick_style(c, sr, h, width, depth)
	if style in LANDMARKS:
		_burn(c, rect, n, sides, h, width)
		_landmark(c, sr, style, rect, n, h, width, depth)
		return
	_styled(c, sr, style, rect, n, sides, h, wall, width)


# ------------------------------------------------------------------ building styles
# Every plot rolls the same random numbers it always did (so shops, cars, people and jobs
# stay put), but how it looks comes from its own seed: classic flats, glass towers, art deco,
# brick lofts, plain modern blocks, row houses, and now and then a landmark.

const STYLE_MIX := {
	"crate": {"loft": 5, "row": 3, "classic": 2, "modern": 1},
	"cove": {"row": 5, "classic": 3, "loft": 1},
	"palm": {"modern": 5, "glass": 2, "deco": 2, "classic": 1},
	"country": {"classic": 3, "row": 4, "loft": 2},
	"snow": {"classic": 5, "row": 2, "deco": 1},
	"old": {"classic": 6, "deco": 2, "loft": 2, "row": 3, "modern": 1, "glass": 1},
	"new": {"classic": 2, "glass": 4, "modern": 3, "deco": 2, "loft": 1, "row": 1},
	"outer": {"classic": 2, "loft": 3, "row": 3, "modern": 2, "deco": 1, "glass": 1},
}
const LANDMARKS := ["church", "cinema", "fire", "hotel", "civic", "diner", "garage", "clock"]
const LANDMARK_P := 0.07

const GLASS_TINTS := [Color(0.8, 0.92, 1.0), Color(0.7, 0.9, 0.86), Color(1.0, 0.9, 0.74), Color(0.78, 0.82, 0.92), Color(0.66, 0.78, 0.95)]
const DECO_TINTS := [Color(1.0, 0.96, 0.87), Color(0.98, 0.88, 0.74), Color(1.0, 0.88, 0.84), Color(0.92, 0.92, 0.9), Color(0.88, 0.95, 0.92)]
const LOFT_TINTS := [Color(0.88, 0.6, 0.5), Color(0.76, 0.5, 0.44), Color(1.0, 0.84, 0.68), Color(0.66, 0.64, 0.64), Color(0.84, 0.66, 0.56)]
const MODERN_TINTS := [Color(0.97, 0.97, 0.96), Color(0.88, 0.86, 0.82), Color(0.46, 0.48, 0.52), Color(0.95, 0.9, 0.82), Color(0.78, 0.85, 0.9)]
const ROW_TINTS := [Color("#F0BCA6"), Color("#AEDBC0"), Color("#F7E2A6"), Color("#BCD2EE"), Color("#F4C6CE"), Color("#E0D2BE"), Color("#CBE4C2"), Color("#F2D6B2")]
const LOFT_SIGNS := ["HIGGINS BROS. PIANOS · EST. 1911", "FRAGILE BISCUIT WORKS", "ACME BOX & CRATE CO.", "STEAM LAUNDRY · WE IRON ANYTHING",
	"PIVOT SPRING & MATTRESS CO.", "BUBBLE WRAP MILL No. 2", "O'MALLEY MOVING & STORAGE", "SOAP · CANDLES · REGRET", "DROPWELL CHINA & GLASS"]
const FILMS := ["THE COUCH 3: PIVOT HARDER", "GONE WITH THE VASE", "STAIRWAY TO HEAVY", "THE LAST PIANO", "HOME ALONE WITH 40 BOXES",
	"FRAGILE: THE MUSICAL", "NO COUNTRY FOR OLD SOFAS", "DIAL M FOR MOVERS"]


static func _style_fits(s: String, h: float, width: float, depth: float) -> bool:
	match s:
		"glass":
			return h >= 13.5 and width >= 9.0 and depth >= 9.0
		"deco":
			return h >= 10.5 and width >= 8.0
		"loft":
			return h <= 16.5
		"row":
			return h <= 13.5 and width >= 9.0
		"modern":
			return h <= 19.5
	return true


static func _landmark_fits(s: String, h: float, width: float, depth: float) -> bool:
	match s:
		"church":
			return width >= 11.0 and depth >= 11.0
		"cinema":
			return width >= 10.0
		"fire":
			return width >= 12.0
		"hotel":
			return width >= 12.0 and h >= 13.5
		"civic":
			return width >= 14.0 and depth >= 11.0
		"diner":
			return width >= 9.0 and width <= 16.5
		"garage":
			return width >= 13.0 and depth >= 11.0
		"clock":
			return width >= 9.0
	return false


static func _pick_style(c: Dictionary, sr: RandomNumberGenerator, h: float, width: float, depth: float) -> String:
	var town: String = c.get("town", "old")
	if sr.randf() < LANDMARK_P:
		var used: Dictionary = c["landmarks_used"]
		var ok: Array = []
		for lm in LANDMARKS:
			if not used.has(town + lm) and _landmark_fits(lm, h, width, depth):
				ok.append(lm)
		if not ok.is_empty():
			var pick: String = ok[sr.randi() % ok.size()]
			used[town + pick] = true
			return pick
	var mix: Dictionary = STYLE_MIX.get(town, STYLE_MIX["old"])
	var total := 0
	var cands: Array = []
	for s in mix:
		if _style_fits(s, h, width, depth):
			cands.append(s)
			total += int(mix[s])
	if total <= 0:
		return "classic"
	var roll := sr.randi() % total
	for s in cands:
		roll -= int(mix[s])
		if roll < 0:
			return s
	return "classic"


## The random numbers a plain building would have used, used up without building anything
## (a landmark stands on the plot instead), so the rest of the street comes out the same.
static func _burn(c: Dictionary, rect: Rect2, n: Vector3, sides: Array, h: float, width: float) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	var skip := {"skip": true}
	if rng.randf() < 0.62:
		c["shop_i"] += 1
		rng.randi()
	else:
		rng.randi()
		rng.randi_range(2, 99)
		_windows(c, f, t, n, width, 2.9, 1.6, true, skip)
	_windows(c, f, t, n, width, h, 4.6, true, skip)
	for sn in sides:
		var sf := _facade_base(rect, sn)
		var st := Vector3(-sn.z, 0, sn.x)
		_windows(c, sf, st, sn, absf(Vector3(rect.size.x, 0, rect.size.y).dot(st)), h, 1.6, true, skip)
	if h >= 13.0 and width >= 10.0 and rng.randf() < 0.22:
		rng.randi()
	elif rng.randf() < 0.35:
		rng.randf_range(-2, 2)
		rng.randf_range(-2, 2)
		rng.randf()
	for k in rng.randi_range(0, 3):
		rng.randf_range(-3, 3)
		rng.randf_range(-3, 3)
		rng.randi_range(0, 3)


## Where `_windows` puts its columns and floors: [columns, span, floor heights].
static func _grid(width: float, h: float, y0: float) -> Array:
	var cols := int((width - 1.4) / 2.6)
	var ys: Array = []
	var y := y0
	while y + 1.2 < h - 0.4:
		ys.append(y)
		y += 3.0
	return [cols, (cols - 1) * 2.6, ys]


## The first floor `_windows(h, y0)` leaves out.
static func _next_floor(h: float, y0: float) -> float:
	var y := y0
	while y + 1.2 < h - 0.4:
		y += 3.0
	return y


static func _style_spec(sr: RandomNumberGenerator, style: String, h: float, wall: Material) -> Dictionary:
	match style:
		"glass":
			var gh := minf(4.5 + 3.0 * ceilf((h * sr.randf_range(1.5, 2.4) - 4.5) / 3.0), 49.5)
			return {"h": gh, "wall": Art.surface("glass", 6.0, GLASS_TINTS[sr.randi() % GLASS_TINTS.size()]),
				"ground": Art.surface("stone", 2.4, Color(0.42, 0.42, 0.45)), "ground_h": 4.5,
				"win": {"skip": true}, "win_h": 0.0, "billboard": false, "tank": false, "ac": false}
		"deco":
			var dh := h + 3.0 * sr.randi_range(1, 3)
			return {"h": dh, "wall": Art.surface("stone", 2.4, DECO_TINTS[sr.randi() % DECO_TINTS.size()]),
				"ground": Art.surface("stone", 2.4, Color(0.38, 0.36, 0.4)), "ground_h": 3.4,
				"win": {"scale": Vector2(1.0, 1.22), "prefix": "l", "no_sill": true, "no_bal": true}, "win_h": dh - 1.0,
				"billboard": false, "tank": false, "ac": false}
		"loft":
			return {"h": h + 1.5, "wall": Art.surface("brick", 2.0, LOFT_TINTS[sr.randi() % LOFT_TINTS.size()]),
				"win": {"scale": Vector2(1.22, 1.25), "prefix": "l", "no_sill": true, "lintel": true, "no_bal": true}, "win_h": 0.0,
				"billboard": true, "tank": true, "ac": true}
		"modern":
			var ti := sr.randi() % MODERN_TINTS.size()
			return {"h": h, "wall": Art.surface("stucco", 2.0, MODERN_TINTS[ti]), "dark": ti == 2,
				"win": {"scale": Vector2(1.5, 1.0), "prefix": "m", "no_sill": true, "plain": true}, "win_h": 0.0,
				"billboard": false, "tank": false, "ac": true, "deck": 0.14}
		"row":
			return {"h": h, "wall": wall, "win": {"no_bal": true, "no_fe": true}, "win_h": 0.0, "billboard": false, "tank": false, "ac": true}
	return {"h": h, "wall": wall, "win": {}, "win_h": 0.0, "billboard": true, "tank": true, "ac": true}


static func _styled(c: Dictionary, sr: RandomNumberGenerator, style: String, rect: Rect2, n: Vector3, sides: Array, h: float,
		wall: Material, width: float) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var sp := _style_spec(sr, style, h, wall)
	var hv: float = sp["h"]
	var top_m: Material = sp["wall"]
	var ground_m: Material = sp.get("ground", top_m)
	var gh: float = sp.get("ground_h", 0.0)
	var ctr := rect.get_center()
	var body: StaticBody3D
	if style == "row":
		body = Art.solid(root, _v(ctr, hv * 0.5), Vector3(rect.size.x, hv, rect.size.y), null, Basis(), false)
		ground_m = _row_units(c, sr, rect, n, hv, width)
	elif gh > 0.0:
		body = Art.solid(root, _v(ctr, hv * 0.5), Vector3(rect.size.x, hv, rect.size.y), null, Basis(), false)
		_hull(root, _v(ctr), Vector3(rect.size.x, gh, rect.size.y), ground_m)
		Art.mesh_box(root, _v(ctr, gh + (hv - gh) * 0.5), Vector3(rect.size.x, hv - gh, rect.size.y), top_m, Basis(), 0.0).set_meta("upper", true)
	else:
		body = Art.solid(root, _v(ctr, hv * 0.5), Vector3(rect.size.x, hv, rect.size.y), null, Basis(), false)
		_hull(root, _v(ctr), Vector3(rect.size.x, hv, rect.size.y), top_m)
	var reg := _register(c, body, rect, hv, "city", ground_m, n)
	reg["style"] = style
	if style == "classic":
		_roof(c, rect, hv)
		Art.mesh_box(root, _v(ctr, 3.25), Vector3(rect.size.x + 0.16, 0.22, rect.size.y + 0.16), c["trim"])
		_facade_relief(c, rect, hv)
	# the street facade
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	var shop := rng.randf() < 0.62
	if shop:
		var spec := _shop(c, f, t, n, width)
		reg["shop"] = true
		reg["shop_n"] = n
		reg["shop_name"] = spec[0]
		reg["shop_kind"] = spec[1]
	else:
		_entrance(c, f, t, n, width)
	var wsty: Dictionary = sp["win"]
	var wfront := wsty.duplicate()
	if shop:
		wfront["sign"] = _sign_w(reg["shop_name"], width)
	_windows(c, f, t, n, width, h, 4.6, true, wfront)
	for sn in sides:
		var sf := _facade_base(rect, sn)
		var st := Vector3(-sn.z, 0, sn.x)
		_windows(c, sf, st, sn, absf(Vector3(rect.size.x, 0, rect.size.y).dot(st)), h, 1.6, true, wsty)
	# floors above the old roof line: from the plot's own stream
	var win_h: float = sp["win_h"]
	if win_h > h + 1.0:
		c["rng"] = sr
		_windows(c, f, t, n, width, win_h, _next_floor(h, 4.6), true, wsty)
		for sn in sides:
			var sf := _facade_base(rect, sn)
			var st := Vector3(-sn.z, 0, sn.x)
			_windows(c, sf, st, sn, absf(Vector3(rect.size.x, 0, rect.size.y).dot(st)), win_h, _next_floor(h, 1.6), true, wsty)
		c["rng"] = rng
	# now and then a rooftop billboard, a water tank, air conditioners (rolled for whatever the style)
	if h >= 13.0 and width >= 10.0 and rng.randf() < 0.22:
		if sp["billboard"]:
			_billboard(c, f + Vector3(0, hv, 0) - n * 2.0, n)
		else:
			rng.randi()
	elif rng.randf() < 0.35:
		var tp := _v(ctr + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)), hv + sp.get("deck", 0.03))
		var ty := rng.randf() * TAU
		if sp["tank"]:
			_prop(c, "water_tank", tp, ty, Vector3(2.2, 4.2, 2.2), 160.0)
	for k in rng.randi_range(0, 3):
		var ap := _v(ctr + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), hv + sp.get("deck", 0.03))
		var ay := rng.randi_range(0, 3) * PI / 2
		if sp["ac"]:
			_prop(c, "ac_unit", ap, ay, Vector3(1.15, 0.88, 0.95), 90.0)
	match style:
		"glass":
			_glass_extras(c, sr, rect, n, hv, width, shop, top_m)
		"deco":
			_deco_extras(c, sr, rect, n, hv, width, sp)
		"loft":
			_loft_extras(c, sr, rect, n, h, hv, width, top_m)
		"modern":
			_modern_extras(c, sr, rect, n, h, hv, width, sp)
		"row":
			_row_extras(c, sr, rect, n, width, shop)


## World rectangle spanned by two points.
static func _rect_of(a: Vector3, b: Vector3) -> Rect2:
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z))


static var _prim_cache := {}

## A cylinder (or a cone, or a pyramid with sides = 4); meshes are shared so they batch.
static func _cyl(parent: Node, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material, b: Basis = Basis(), sides: int = 16) -> MeshInstance3D:
	var key := "cyl_%.2f_%.2f_%.2f_%d" % [r_top, r_bot, h, sides]
	if not _prim_cache.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = r_top
		cm.bottom_radius = r_bot
		cm.height = h
		cm.radial_segments = sides
		cm.rings = 1
		_prim_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = _prim_cache[key]
	mi.material_override = m
	mi.transform = Transform3D(b, pos)
	parent.add_child(mi)
	return mi


## A triangular prism (a gable or a pediment): the triangle in local x/y, `size.z` deep.
static func _prism(parent: Node, pos: Vector3, size: Vector3, m: Material, b: Basis = Basis()) -> MeshInstance3D:
	var key := "prism_%.2f_%.2f_%.2f" % [size.x, size.y, size.z]
	if not _prim_cache.has(key):
		var pm := PrismMesh.new()
		pm.size = size
		_prim_cache[key] = pm
	var mi := MeshInstance3D.new()
	mi.mesh = _prim_cache[key]
	mi.material_override = m
	mi.transform = Transform3D(b, pos)
	parent.add_child(mi)
	return mi


## A model from the plot's own stream (trees use the town's stream otherwise).
static func _sprop(c: Dictionary, sr: RandomNumberGenerator, model_name: String, pos: Vector3, yaw: float, collider: Vector3 = Vector3.ZERO,
		fade: float = 110.0) -> Node3D:
	var rng: RandomNumberGenerator = c["rng"]
	c["rng"] = sr
	var p := _prop(c, model_name, pos, yaw, collider, fade)
	c["rng"] = rng
	return p


## Glass curtain wall: steel fins every 3 m (lined up with the panes), a stone lobby, a crown.
static func _glass_extras(c: Dictionary, sr: RandomNumberGenerator, rect: Rect2, n: Vector3, hv: float, width: float, shop: bool,
		glass: Material) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	var steel := Art.flat(Color("#5E666F"), 0.35, 0.7)
	var sx := rect.size.x
	var sz := rect.size.y
	var fh := hv - 4.5
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			Art.mesh_box(root, _v(ctr + Vector2(cx * (sx * 0.5 - 0.12), cz * (sz * 0.5 - 0.12)), 4.5 + fh * 0.5), Vector3(0.42, fh, 0.42), steel)
	# fins on the world's 3 m grid, so they sit on the panes' joints
	var x := ceilf((rect.position.x + 0.8) / 3.0) * 3.0
	while x < rect.end.x - 0.8:
		for s in [-1.0, 1.0]:
			Art.mesh_box(root, Vector3(x, 4.5 + fh * 0.5, ctr.y + s * (sz * 0.5 + 0.1)), Vector3(0.1, fh, 0.22), steel)
		x += 3.0
	var z := ceilf((rect.position.y + 0.8) / 3.0) * 3.0
	while z < rect.end.y - 0.8:
		for s in [-1.0, 1.0]:
			Art.mesh_box(root, Vector3(ctr.x + s * (sx * 0.5 + 0.1), 4.5 + fh * 0.5, z), Vector3(0.22, fh, 0.1), steel)
		z += 3.0
	Art.mesh_box(root, _v(ctr, 4.55), Vector3(sx + 0.3, 0.3, sz + 0.3), steel)
	Art.mesh_box(root, _v(ctr, hv + 0.3), Vector3(sx + 0.2, 0.6, sz + 0.2), steel)
	_flat(c, rect.grow(-0.35), hv + 0.62, c["roof"])
	if not shop:
		var b := Basis(Vector3.UP, _yaw_face(n))
		Art.mesh_box(root, _facade_base(rect, n) + Vector3(0, 3.75, 0) + n * 1.0, Vector3(minf(width - 2.0, 6.0), 0.22, 2.0), steel, b)
	var top := hv + 0.6
	if sr.randf() < 0.6 and sx > 9.0 and sz > 9.0:
		var cr := rect.grow(-sr.randf_range(1.5, 2.4))
		var ch := 3.0 * sr.randi_range(1, 2)
		Art.mesh_box(root, _v(ctr, top + ch * 0.5), Vector3(cr.size.x, ch, cr.size.y), glass, Basis(), 0.0).set_meta("upper", true)
		Art.mesh_box(root, _v(ctr, top + ch + 0.25), Vector3(cr.size.x + 0.2, 0.5, cr.size.y + 0.2), steel)
		top += ch + 0.5
	else:
		_roof_bits(c, rect, top)
	if sr.randf() < 0.4:
		var mh := sr.randf_range(5.0, 10.0)
		Art.mesh_box(root, _v(ctr, top + mh * 0.5), Vector3(0.3, mh, 0.3), steel)
		var tip := Art.mesh_box(root, _v(ctr, top + mh + 0.12), Vector3(0.24, 0.24, 0.24), Art.glow(Color("#FF3B30"), 3.0))
		tip.set_meta("keep", true)


## Art deco: stone piers running up between the windows, bronze panels, gold bands, a stepped top.
static func _deco_extras(c: Dictionary, sr: RandomNumberGenerator, rect: Rect2, n: Vector3, hv: float, width: float, sp: Dictionary) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	var b := Basis(Vector3.UP, _yaw_face(n))
	var wall: Material = sp["wall"]
	var gold := Art.flat(Color("#D9B44A"), 0.3, 0.8)
	var g := _grid(width, sp["win_h"], 4.6)
	var cols: int = g[0]
	var span: float = g[1]
	var ys: Array = g[2]
	if cols >= 1:
		for k in cols + 1:
			var x := -span * 0.5 + (k - 0.5) * 2.6
			Art.mesh_box(root, f + t * x + Vector3(0, 3.4 + (hv - 3.4) * 0.5, 0) + n * 0.14, Vector3(0.5, hv - 3.4, 0.28), wall, b)
		for i in ys.size() - 1:
			for k in cols:
				c["spandrel"].append(Transform3D(b, f + t * (-span * 0.5 + k * 2.6) + Vector3(0, float(ys[i]) + 1.5, 0) + n * 0.03))
	Art.mesh_box(root, _v(ctr, 3.42), Vector3(rect.size.x + 0.2, 0.14, rect.size.y + 0.2), gold)
	Art.mesh_box(root, _v(ctr, hv - 0.5), Vector3(rect.size.x + 0.34, 0.3, rect.size.y + 0.34), gold)
	Art.mesh_box(root, _v(ctr, hv + 0.2), Vector3(rect.size.x + 0.2, 0.4, rect.size.y + 0.2), wall)
	var top := hv + 0.4
	var r := rect
	for k in sr.randi_range(1, 3):
		r = r.grow(-1.3)
		if r.size.x < 3.0 or r.size.y < 3.0:
			break
		var th := 2.6 - 0.4 * k
		Art.mesh_box(root, _v(ctr, top + th * 0.5), Vector3(r.size.x, th, r.size.y), wall, Basis(), 0.0).set_meta("upper", true)
		Art.mesh_box(root, _v(ctr, top + th - 0.1), Vector3(r.size.x + 0.16, 0.18, r.size.y + 0.16), gold)
		top += th
	if sr.randf() < 0.55:
		Art.mesh_box(root, _v(ctr, top + 1.5), Vector3(0.8, 3.0, 0.8), wall)
		Art.mesh_box(root, _v(ctr, top + 4.2), Vector3(0.3, 2.4, 0.3), gold)


## Brick loft: big steel windows with stone lintels, a steel beam over the shop, a corbelled
## cornice and an old painted sign on the parapet.
static func _loft_extras(c: Dictionary, sr: RandomNumberGenerator, rect: Rect2, n: Vector3, h: float, hv: float, width: float,
		wall: Material) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	var f := _facade_base(rect, n)
	var b := Basis(Vector3.UP, _yaw_face(n))
	Art.mesh_box(root, f + Vector3(0, 3.35, 0) + n * 0.08, Vector3(width + 0.1, 0.36, 0.16), Art.flat(Color("#2E3238"), 0.5, 0.5), b)
	Art.mesh_box(root, _v(ctr, hv - 0.35), Vector3(rect.size.x + 0.5, 0.5, rect.size.y + 0.5), wall)
	Art.mesh_box(root, _v(ctr, hv - 0.05), Vector3(rect.size.x + 0.6, 0.14, rect.size.y + 0.6), Art.flat(Color("#CFC8BA"), 0.85))
	_flat(c, rect.grow(-0.2), hv + 0.03, c["roof"])
	var txt: String = LOFT_SIGNS[sr.randi() % LOFT_SIGNS.size()]
	var fs := int(clampf((width - 1.6) / (txt.length() * 0.62 * 0.005), 36.0, 96.0))
	var l := Art.label(root, f + Vector3(0, h + 0.35, 0) + n * 0.03, txt, fs, Color(0.97, 0.93, 0.82, 0.78), false)
	l.rotation.y = _yaw_face(n)
	l.outline_size = 0
	_fade(l, 150.0)
	if sr.randf() < 0.45:
		_sprop(c, sr, "water_tank", _v(ctr + Vector2(sr.randf_range(-1.5, 1.5), sr.randf_range(-1.5, 1.5)), hv + 0.05), sr.randf() * TAU, Vector3(2.2, 4.2, 2.2), 160.0)
	_roof_bits(c, rect, hv)


## Plain modern block: no cornice, crisp slab edges at every floor, ribbon windows, glass
## balconies, solar panels on the roof.
static func _modern_extras(c: Dictionary, sr: RandomNumberGenerator, rect: Rect2, n: Vector3, h: float, hv: float, width: float,
		sp: Dictionary) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	var b := Basis(Vector3.UP, _yaw_face(n))
	var edge := Art.flat(Color("#F2F2EF") if sp.get("dark", false) else Color("#4A4F57"), 0.5)
	var y := 6.1
	while y < hv - 1.0:
		Art.mesh_box(root, f + Vector3(0, y, 0) + n * 0.12, Vector3(width + 0.3, 0.26, 0.3), edge, b)
		y += 3.0
	Art.mesh_box(root, _v(ctr, hv + 0.06), Vector3(rect.size.x + 0.08, 0.12, rect.size.y + 0.08), Art.flat(Color("#3C4046"), 0.4, 0.5))
	_flat(c, rect.grow(-0.15), hv + 0.13, c["roof"])
	var g := _grid(width, h, 4.6)
	var cols: int = g[0]
	var span: float = g[1]
	var ys: Array = g[2]
	if sr.randf() < 0.6 and cols >= 1:
		for i in range(1, ys.size()):
			for k in cols:
				if (k + i) % 2 != 0:
					continue
				var p := f + t * (-span * 0.5 + k * 2.6) + Vector3(0, float(ys[i]), 0)
				c["gbal_slab"].append(Transform3D(b, p + Vector3(0, -1.42, 0) + n * 0.62))
				c["gbal_glass"].append(Transform3D(b, p + Vector3(0, -0.95, 0) + n * 1.2))
	if sr.randf() < 0.55 and rect.size.x > 7.0 and rect.size.y > 7.0:
		var tilt := Basis(Vector3.UP, _yaw_face(n)) * Basis(Vector3.RIGHT, -0.42)
		for i in range(-1, 2):
			for j in range(-1, 2):
				if sr.randf() < 0.8:
					c["solar"].append(Transform3D(tilt, _v(ctr, hv + 0.55) + t * (i * 1.25) - n * (j * 2.0)))
	else:
		_roof_bits(c, rect, hv + 0.13)


## Row houses: the plot cut into narrow houses, each its own colour and height, each with a
## bracketed cornice. Returns the first one's wall (for the rubble when the truck comes in).
static func _row_units(c: Dictionary, sr: RandomNumberGenerator, rect: Rect2, n: Vector3, hv: float, width: float) -> Material:
	var root: Node3D = c["root"]
	var t := Vector3(-n.z, 0, n.x)
	var f := _facade_base(rect, n)
	var depth := absf(Vector3(rect.size.x, 0, rect.size.y).dot(n))
	var units := maxi(2, int(round(width / 5.5)))
	var uw := width / units
	var b := Basis(Vector3.UP, _yaw_face(n))
	var first: Material = null
	var start := sr.randi() % ROW_TINTS.size()
	for u in units:
		var roll := sr.randf()
		var m: Material
		if roll < 0.55:
			m = Art.surface("stucco", 2.0, ROW_TINTS[(start + u * 3) % ROW_TINTS.size()])
		elif roll < 0.82:
			m = Art.surface("brick", 2.0, LOFT_TINTS[(start + u) % LOFT_TINTS.size()])
		else:
			m = Art.surface("stone", 2.4, Color(0.7, 0.54, 0.46))
		if first == null:
			first = m
		var x0 := -width * 0.5 + u * uw
		var uh: float = hv + [0.0, 0.0, 0.6, 1.2][sr.randi() % 4]
		var uc := f + t * (x0 + uw * 0.5) - n * depth * 0.5
		_hull(root, uc, Vector3(uw, hv, depth), m, Shells.RING, b)
		_flat(c, _rect_of(f + t * (x0 + 0.15), f + t * (x0 + uw - 0.15) - n * (depth - 0.15)), hv + 0.02, c["roof"])
		if uh > hv + 0.1:
			# (some hide their roof behind a higher wall than others)
			var up := uh - hv
			for k in [-1.0, 1.0]:
				Art.mesh_box(root, uc + n * k * (depth * 0.5 - 0.11) + Vector3(0, hv + up * 0.5, 0), Vector3(uw, up, 0.22), m, b, 0.0)
				Art.mesh_box(root, uc + t * k * (uw * 0.5 - 0.11) + Vector3(0, hv + up * 0.5, 0), Vector3(0.22, up, depth - 0.44), m, b, 0.0)
		Art.mesh_box(root, f + t * (x0 + uw * 0.5) + Vector3(0, uh - 0.22, 0) + n * 0.2, Vector3(uw - 0.08, 0.3, 0.42), c["trim"], b)
		var nb := int(uw / 0.8)
		for k in nb:
			c["bracket"].append(Transform3D(b, f + t * (x0 + (k + 0.5) * uw / nb) + Vector3(0, uh - 0.52, 0) + n * 0.12))
	return first


## Row houses' front doors: up two steps, a lit fanlight, a lamp, a window beside each.
static func _row_extras(c: Dictionary, sr: RandomNumberGenerator, rect: Rect2, n: Vector3, width: float, shop: bool) -> void:
	var root: Node3D = c["root"]
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	var b := Basis(Vector3.UP, _yaw_face(n))
	var units := maxi(2, int(round(width / 5.5)))
	var uw := width / units
	var keep := 1.8 if not shop else minf(width - 2.4, 8.0) * 0.5 + 0.9
	var lamp := Art.lamp(Color("#FFE2A8"), 1.6)
	for u in units:
		var x := -width * 0.5 + (u + 0.5) * uw
		var dx := x + (uw * 0.22 if u % 2 == 0 else -uw * 0.22)
		var wx := x - (dx - x)
		if absf(dx) < keep + 0.6 or absf(wx) < keep + 0.8:
			continue
		var door := Art.flat(Color(SIGN_COLORS[sr.randi() % SIGN_COLORS.size()]).darkened(0.15), 0.5)
		var d0 := f + t * dx
		_gap(Art.mesh_box(root, d0 + Vector3(0, 1.14, 0) + n * 0.05, Vector3(1.04, 2.28, 0.08), door, b), "door", "street")
		Art.mesh_box(root, d0 + Vector3(0, 2.56, 0) + n * 0.04, Vector3(1.0, 0.36, 0.06), Art.lamp(Color("#FFE7BF"), 0.5, Color("#7F97A6")), b)
		Art.mesh_box(root, d0 + Vector3(0, 2.84, 0) + n * 0.1, Vector3(1.4, 0.12, 0.2), c["trim"], b)
		Art.mesh_box(root, d0 + t * (0.75 if u % 2 == 0 else -0.75) + Vector3(0, 2.3, 0) + n * 0.12, Vector3(0.16, 0.28, 0.16), lamp, b)
		var p := f + t * wx + Vector3(0, 1.75, 0)
		var key: String = ["win_dark", "win_sky", "win_curtain", "win_lit"][sr.randi() % 4]
		c["win_frame"].append(Transform3D(b, p + n * 0.02))
		c[key].append(Transform3D(b, p + n * 0.035))
		c["sill"].append(Transform3D(b, p + Vector3(0, -0.92, 0) + n * 0.08))


# ------------------------------------------------------------------ landmarks

static func _landmark(c: Dictionary, sr: RandomNumberGenerator, kind: String, rect: Rect2, n: Vector3, h: float, width: float, depth: float) -> void:
	var zin := -n
	var F := Transform3D(Basis(Vector3.UP.cross(zin), Vector3.UP, zin), _facade_base(rect, n))
	c["landmark_spots"].append({"kind": kind, "frame": F, "w": width, "d": depth})
	var from: int = c["buildings"].size()
	match kind:
		"church":
			_church(c, sr, F, width, depth)
		"cinema":
			_cinema(c, sr, F, width, depth, h)
		"fire":
			_fire_station(c, sr, F, width, depth)
		"hotel":
			_hotel(c, sr, F, rect, n, width, h)
		"civic":
			_civic(c, sr, F, width, depth)
		"diner":
			_diner(c, sr, F, width, depth)
		"garage":
			_garage(c, sr, F, rect, width, depth, h)
		"clock":
			_clock_tower(c, sr, F, width, depth, h)
	for i in range(from, c["buildings"].size()):
		c["buildings"][i]["landmark"] = kind


## A window (frame, glass, sill) on a landmark's front, at local x, y.
static func _lwin(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, x: float, y: float, z: float = 0.0, pre: String = "",
		sc: Vector2 = Vector2.ONE) -> void:
	var b := Basis(Vector3.UP, _yaw_face(F.basis * Vector3(0, 0, -1))) * Basis.from_scale(Vector3(sc.x, sc.y, 1.0))
	var p := F * Vector3(x, y, z)
	var n := F.basis * Vector3(0, 0, -1)
	var key: String = ["win_dark", "win_sky", "win_curtain", "win_lit", "win_dark"][sr.randi() % 5]
	c[pre + "win_frame"].append(Transform3D(b, p + n * 0.02))
	c[pre + key].append(Transform3D(b, p + n * 0.035))


static func _church(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, w: float, d: float) -> void:
	var root: Node3D = c["root"]
	var stone := Art.surface("stone", 2.4, Color(0.96, 0.93, 0.87))
	var slate := Art.surface("shingles", 2.0, Color(0.52, 0.57, 0.66))
	var nw := minf(w - 1.0, 12.0)
	var nh := 8.5
	var nz := 6.0            # (the tower's this deep, the nave begins behind it)
	var lreg := _lbuilding(c, F, -nw * 0.5, nz, nw * 0.5, d, nh, stone, Vector3(0, 0, -1), nh)
	lreg.merge({"interior": "church", "layout": "hall", "floor": FLOOR_H,
		"own_gaps": [{"side": 0, "a": -1.0, "b": 1.0, "y0": 0.0, "y1": 3.2, "kind": "door", "style": "arch"}]})
	# (a roof like a house's: it breaks like one)
	var roof := {"kind": "gz", "rise": 4.0, "ov": 0.4, "wh": nh, "plan": "nave", "m": _shingle_mat(Color(0.52, 0.57, 0.66)), "gable": stone, "snow": 0.0}
	var geo := _roof_geo("gz", nw, d - nz, roof["rise"], roof["ov"])
	for k in 3:
		var rmi := MeshInstance3D.new()
		rmi.mesh = geo[k]
		rmi.material_override = [roof["m"], Art.flat(Color("#EDE8DC"), 0.8), stone][k]
		rmi.transform = F * Transform3D(Basis(), Vector3(0, nh, nz))
		rmi.set_meta("roof", true)
		root.add_child(rmi)
	_pitched(lreg, roof, nw, d - nz, (lreg["body"] as Node3D).transform.affine_inverse() * F * Transform3D(Basis(), Vector3(0, 0, nz)))
	# stained glass down both sides of the nave
	var glass := ["#3F6FD8", "#D8453F", "#F2C14E", "#3FAE6A"].map(func(k: String) -> Material: return Art.lamp(Color(k), 0.9, Color(k).darkened(0.25)))
	var lead := Art.flat(Color("#2B2F36"), 0.6)
	var z := nz + 2.0
	while z < d - 1.4:
		for s in [-1.0, 1.0]:
			var x: float = s * (nw * 0.5 + 0.03)
			_gap(_lbox(c, F, Vector3(x, 4.4, z), Vector3(0.06, 3.6, 1.36), lead, false), "stained", "", {"first": int(z)})
			for k in 3:
				_shut(_lbox(c, F, Vector3(x + s * 0.02, 3.2 + k * 1.15, z), Vector3(0.06, 1.0, 1.1), glass[(k + int(z)) % glass.size()], false))
			var dia := _lbox(c, F, Vector3(x + s * 0.012, 6.45, z), Vector3(0.06, 0.6, 0.6), glass[2], false)
			dia.basis = F.basis * Basis(Vector3.RIGHT, PI * 0.25)
		z += 2.8
	# the bell tower over the door
	var lreg2 := _lbuilding(c, F, -2.3, 1.4, 2.3, nz, 15.5, stone, Vector3(0, 0, -1), 4.0)
	lreg2.merge({"interior": "porch", "layout": "porch", "floor": FLOOR_H,
		"own_gaps": [{"side": 1, "a": -1.0, "b": 1.0, "y0": 0.0, "y1": 3.2, "kind": "door", "style": "arch"}]})
	var dark := Art.flat(Color("#2B2F36"), 0.7)
	_lbox(c, F, Vector3(0, FLOOR_H * 0.5, 0.65), Vector3(3.8, FLOOR_H, 1.5), Art.flat(Color("#C9C2B4"), 0.85), false)
	_low_at(c, F, Rect2(-1.9, -0.1, 3.8, 1.8), FLOOR_H)
	var wood := Art.flat(Color("#5B3A26"), 0.6)
	_gap(_lbox(c, F, Vector3(0, FLOOR_H + 1.3, 1.36), Vector3(1.7, 2.6, 0.1), wood, false), "door", "big")
	_cyl(root, F * Vector3(0, FLOOR_H + 2.6, 1.37), 0.85, 0.85, 0.08, wood, F.basis * Basis(Vector3.RIGHT, PI * 0.5))
	# the rose window
	_cyl(root, F * Vector3(0, 8.2, 1.32), 1.15, 1.15, 0.08, Art.lamp(Color("#D8453F"), 0.8, Color("#B23A35")), F.basis * Basis(Vector3.RIGHT, PI * 0.5), 24)
	_cyl(root, F * Vector3(0, 8.2, 1.3), 0.45, 0.45, 0.1, glass[2], F.basis * Basis(Vector3.RIGHT, PI * 0.5), 16)
	for k in 4:
		var spoke := _lbox(c, F, Vector3(0, 8.2, 1.27), Vector3(2.3, 0.07, 0.05), lead, false)
		spoke.basis = F.basis * Basis(Vector3.BACK, PI * k / 4.0)
	# belfry openings, a cornice, the spire and its cross
	for s in [-1.0, 1.0]:
		_lbox(c, F, Vector3(0, 12.6, 3.7 + s * 2.32), Vector3(1.4, 2.6, 0.06), dark, false)
		_lbox(c, F, Vector3(s * 2.32, 12.6, 3.7), Vector3(0.06, 2.6, 1.4), dark, false)
	_lbox(c, F, Vector3(0, 15.6, 3.7), Vector3(5.0, 0.3, 5.0), c["trim"], false)
	_cyl(root, F * Vector3(0, 15.75 + 5.0, 3.7), 0.0, 3.3, 10.0, slate, F.basis * Basis(Vector3.UP, PI * 0.25), 4)
	var gold := Art.flat(Color("#D9B44A"), 0.3, 0.8)
	_lbox(c, F, Vector3(0, 26.5, 3.7), Vector3(0.16, 1.7, 0.16), gold, false)
	_lbox(c, F, Vector3(0, 26.9, 3.7), Vector3(0.9, 0.16, 0.16), gold, false)
	# a lawn each side of the tower, and the notice board
	for s in [-1.0, 1.0]:
		var x0: float = s * 2.4
		var x1: float = s * nw * 0.5
		_flat(c, _lrect(F, minf(x0, x1), 0.3, maxf(x0, x1), nz - 0.1), 0.02, c["grass"])
		_hedge(c, F * Vector3(minf(x0, x1) + 0.15, 0, 0.5), F * Vector3(maxf(x0, x1) - 0.15, 0, 0.5), 0.8)
	var bx := -(nw * 0.5 + 2.4) * 0.5
	_is(_lbox(c, F, Vector3(bx, 1.45, 1.6), Vector3(2.0, 1.1, 0.1), Art.flat(Color("#3B2A1E"), 0.6)), "wood", ["burst", 2.5, 24.0, Vector3i(3, 1, 1)])
	for s in [-1.0, 1.0]:
		_is(_lbox(c, F, Vector3(bx + s * 0.9, 0.75, 1.6), Vector3(0.1, 1.5, 0.1), Art.flat(Color("#3B2A1E"), 0.6)), "wood")
	_llabel(c, F, Vector3(bx, 1.7, 1.54), "ST. JUDE'S", 54, Color("#F2E6C8"), Vector3(0, 0, -1), 0.005, 60.0)
	_llabel(c, F, Vector3(bx, 1.3, 1.54), "Patron saint of lost parcels\nSunday 10 am · all welcome", 22, Color("#F2E6C8"), Vector3(0, 0, -1), 0.005, 40.0)


static func _cinema(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, w: float, d: float, h: float) -> void:
	var root: Node3D = c["root"]
	var cols := [Color("#E9C46A"), Color("#E76F51"), Color("#2A9D8F"), Color("#F4A261"), Color("#E4E0D8")]
	var wall := Art.surface("stucco", 2.0, cols[sr.randi() % cols.size()])
	var hh := clampf(h, 10.5, 13.5)
	var lreg := _lbuilding(c, F, -w * 0.5, 0.0, w * 0.5, d, hh, wall, Vector3(0, 0, -1), 6.0)
	lreg.merge({"interior": "cinema", "layout": "cinema"})
	_lbox(c, F, Vector3(0, hh + 0.3, d * 0.5), Vector3(w + 0.3, 0.6, d + 0.3), c["trim"], false)
	_flat(c, _lrect(F, -w * 0.5 + 0.4, 0.4, w * 0.5 - 0.4, d - 0.4), hh + 0.62, c["roof"])
	# stripes of coloured tile across the front
	var band := Art.flat(Color("#1B1F3B"), 0.4, 0.2)
	for y in [6.2, hh - 1.0]:
		_lbox(c, F, Vector3(0, y, -0.04), Vector3(w, 0.3, 0.08), band, false)
	# the marquee, ringed with bulbs
	var mw := minf(w - 1.0, 10.0)
	_lbox(c, F, Vector3(0, 4.5, -1.1), Vector3(mw, 1.4, 2.2), Art.flat(Color("#FFF4DC"), 0.5), false)
	var red := Art.flat(Color("#C0392B"), 0.4, 0.3)
	for y in [3.72, 5.28]:
		_lbox(c, F, Vector3(0, y, -1.1), Vector3(mw + 0.12, 0.16, 2.32), red, false)
	var nb := int(mw / 0.4)
	for k in nb:
		var x := -mw * 0.5 + 0.2 + k * (mw - 0.4) / maxf(1.0, nb - 1.0)
		for y in [3.88, 5.12]:
			c["bulb"].append(Transform3D(F.basis, F * Vector3(x, y, -2.23)))
	var ns := _llabel(c, F, Vector3(0, 4.92, -2.24), "NOW SHOWING", 38, Color("#1B1F3B"), Vector3(0, 0, -1), 0.005, 80.0)
	ns.outline_size = 0
	var film: String = FILMS[sr.randi() % FILMS.size()]
	var fl := _llabel(c, F, Vector3(0, 4.38, -2.24), film, int(clampf((mw - 0.6) / (film.length() * 0.6 * 0.005), 30.0, 70.0)),
		Color("#C0392B"), Vector3(0, 0, -1), 0.005, 90.0)
	fl.outline_size = 0
	# a blade sign up past the roof
	var nm: String = ["ROXY", "BIJOU", "STAR", "PALACE", "ODDITY"][sr.randi() % 5]
	var bh := nm.length() * 1.0 + 1.4
	var by := 5.9 + bh * 0.5
	_lbox(c, F, Vector3(0, by, -0.6), Vector3(0.36, bh, 1.2), Art.flat(Color("#1B1F3B"), 0.5, 0.2), false)
	var vt := ""
	for ch in nm:
		vt += ch + "\n"
	for s in [-1.0, 1.0]:
		var l := _llabel(c, F, Vector3(s * 0.2, by, -0.6), vt.strip_edges(), 150, Color("#FFD966"), Vector3(s, 0, 0), 0.005, 260.0)
		l.line_spacing = -26.0
		l.outline_size = 0
	# posters and glass doors
	var gold := Art.flat(Color("#D9B44A"), 0.3, 0.8)
	var poster_cols := [Color("#3D5A80"), Color("#E63946"), Color("#2A9D8F"), Color("#F4A261")]
	for s in [-1.0, 1.0]:
		var px: float = s * (mw * 0.5 - 0.8)
		_lbox(c, F, Vector3(px, 1.6, -0.03), Vector3(1.15, 1.6, 0.04), gold, false)
		_lbox(c, F, Vector3(px, 1.6, -0.06), Vector3(1.0, 1.45, 0.03), Art.glow(poster_cols[sr.randi() % poster_cols.size()], 0.2), false)
		# (a moon, a sofa in front of it, and a title: they're all like that)
		_cyl(root, F * Vector3(px + 0.12, 1.78, -0.08), 0.24, 0.24, 0.012, Art.flat(Color("#FFE9A8"), 0.6), F.basis * Basis(Vector3.RIGHT, PI * 0.5), 24)
		var ink := Art.flat(Color("#1B1F3B"), 0.6)
		for e in [[0.0, 1.5, 0.62, 0.14], [0.0, 1.64, 0.5, 0.2], [-0.31, 1.56, 0.1, 0.26], [0.31, 1.56, 0.1, 0.26]]:
			_lbox(c, F, Vector3(px + e[0], e[1], -0.092 - 0.002 * absf(e[0])), Vector3(e[2], e[3], 0.012), ink, false)
		var pt: String = FILMS[(film.length() * 3 + (1 if s < 0.0 else 4)) % FILMS.size()]
		var tl := _llabel(c, F, Vector3(px, 1.14, -0.085), pt, 26, Color("#FFF6E5"), Vector3(0, 0, -1), 0.0042, 40.0)
		tl.outline_size = 0
		tl.width = 215.0
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gap(_lpane(c, F, Vector3(0, 1.15, -0.03), Vector3(3.0, 2.3, 0.05), 1, 1.15, 3.6, 5.0), "door", "lobby", {"split": 2})
	for k in 4:
		_shut(_lbox(c, F, Vector3(k - 1.5, 1.16, -0.05), Vector3(0.1, 2.32, 0.05), Art.flat(Color("#2B2F36"), 0.5), false))
	for k in [-0.92, -0.42, 0.58, 0.92]:
		_shut(_lbox(c, F, Vector3(k, 1.1, -0.08), Vector3(0.035, 0.5, 0.04), gold, false))


static func _fire_station(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, w: float, d: float) -> void:
	var root: Node3D = c["root"]
	var wall := Art.surface("brick", 2.0, Color(0.98, 0.66, 0.58))
	var hh := 8.4
	var lreg := _lbuilding(c, F, -w * 0.5, 0.0, w * 0.5, d, hh, wall, Vector3(0, 0, -1), 4.5)
	lreg.merge({"interior": "firebay", "layout": "bays"})
	_lbox(c, F, Vector3(0, hh - 0.1, d * 0.5), Vector3(w + 0.3, 0.45, d + 0.3), c["trim"], false)
	_flat(c, _lrect(F, -w * 0.5 + 0.3, 0.3, w * 0.5 - 0.3, d - 0.3), hh + 0.14, c["roof"])
	var bays := 3 if w >= 17.0 else 2
	var bw := 3.6
	var gap := (w - bays * bw) / (bays + 1)
	var white := Art.flat(Color("#F4F1EA"), 0.5)
	var red := Art.flat(Color("#C62828"), 0.45, 0.2)
	var seam := Art.flat(Color("#9E1F1F"), 0.5)
	var pane := Art.flat(Color("#BFD9EA"), 0.1, 0.2)
	for k in bays:
		var x := -w * 0.5 + gap + bw * 0.5 + k * (bw + gap)
		_shut(_lbox(c, F, Vector3(x, 2.15, -0.02), Vector3(bw + 0.4, 4.3, 0.05), white, false))
		_gap(_lbox(c, F, Vector3(x, 2.0, -0.05), Vector3(bw, 4.0, 0.06), red, false), "gate", "gate", {"frame": "#F4F1EA"})
		for r in 4:
			_shut(_lbox(c, F, Vector3(x, 0.8 + r * 0.95, -0.085), Vector3(bw - 0.1, 0.05, 0.02), seam, false))
		_shut(_lbox(c, F, Vector3(x, 3.2, -0.085), Vector3(bw - 0.6, 0.42, 0.02), pane, false))
		for s in [-0.6, 0.6]:
			_lwin(c, sr, F, x + s, 6.6)
	var num := sr.randi_range(3, 19)
	_lbox(c, F, Vector3(0, 5.0, -0.06), Vector3(minf(w - 1.5, 9.0), 0.85, 0.1), white, false)
	var fs := _llabel(c, F, Vector3(0, 5.0, -0.13), "FIRE STATION No. %d" % num, 66, Color("#C62828"), Vector3(0, 0, -1), 0.005, 120.0)
	fs.outline_size = 0
	# the hose-drying tower at the back
	_lbox(c, F, Vector3(w * 0.5 - 1.7, (hh + 15.0) * 0.5, d - 1.7), Vector3(3.4, 15.0 - hh, 3.4), wall, false).set_meta("upper", true)
	_cyl(root, F * Vector3(w * 0.5 - 1.7, 15.0 + 1.0, d - 1.7), 0.0, 2.5, 2.0, Art.flat(Color("#8E2A2A"), 0.6), F.basis * Basis(Vector3.UP, PI * 0.25), 4)
	_llabel(c, F, Vector3(w * 0.5 - 1.7, 13.0, d - 3.42), str(num), 120, Color("#F4F1EA"), Vector3(0, 0, -1), 0.005, 160.0)
	# KEEP CLEAR painted on the pavement in front
	var kc := Art.label(root, F * Vector3(0, 0.03, -1.6), "KEEP CLEAR", 110, Color("#FFC93C"), false)
	kc.basis = F.basis * Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	kc.outline_size = 0
	_fade(kc, 60.0)


static func _hotel(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, rect: Rect2, n: Vector3, w: float, h: float) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var cols := [Color(1.0, 0.94, 0.84), Color(0.98, 0.85, 0.78), Color(0.86, 0.9, 0.96)]
	var wall := Art.surface("plaster", 3.0, cols[sr.randi() % cols.size()])
	var hh := h + 6.0
	var d := rect.size.x if absf(n.x) > 0.5 else rect.size.y
	var lreg := _lbuilding(c, F, -w * 0.5, 0.0, w * 0.5, d, hh, wall)
	lreg.merge({"interior": "hotel", "layout": "hotel"})
	_roof(c, rect, hh)
	_facade_relief(c, rect, hh)
	Art.mesh_box(root, _v(rect.get_center(), 3.25), Vector3(rect.size.x + 0.16, 0.22, rect.size.y + 0.16), c["trim"])
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	c["rng"] = sr
	_windows(c, f, t, n, w, hh, 4.6, true, {"no_fe": true})
	c["rng"] = rng
	# the canopy on brass poles, the name on it, and the flags
	var green := Art.flat(Color("#1E5B45"), 0.5)
	var brass := Art.flat(Color("#D9B44A"), 0.3, 0.8)
	var cw := minf(6.0, w - 2.0)
	_lbox(c, F, Vector3(0, 3.5, -1.45), Vector3(cw, 0.32, 2.9), green, false)
	for s in [-1.0, 1.0]:
		_cyl(root, F * Vector3(s * (cw * 0.5 - 0.15), 1.67, -2.75), 0.05, 0.05, 3.34, brass)
		_is(Art.solid(root, F * Vector3(s * (cw * 0.5 - 0.15), 1.67, -2.75), Vector3(0.11, 3.34, 0.11), null, F.basis, false), "metal", ["fall", 2.5, 22.0])
	var nm: String = ["HOTEL GRAND OOPS", "THE BUBBLE WRAP INN", "HOTEL FRAGILE", "THE LUMBAR SUITES"][sr.randi() % 4]
	var cl := _llabel(c, F, Vector3(0, 3.5, -2.92), nm, 40, Color("#F2D58A"), Vector3(0, 0, -1), 0.005, 70.0)
	cl.outline_size = 0
	for k in 3:
		var fx := (k - 1) * 1.9
		var pole := F.basis * Basis(Vector3.RIGHT, -0.55)
		var base := F * Vector3(fx, 5.6, -0.05)
		var pl := _lbox(c, F, Vector3.ZERO, Vector3(0.06, 2.6, 0.06), brass, false)
		pl.transform = Transform3D(pole, base + pole * Vector3(0, 1.3, 0))
		var flag_cols := [Color("#E63946"), Color("#3D5A80"), Color("#2A9D8F"), Color("#FFC93C")]
		var fg := _lbox(c, F, Vector3.ZERO, Vector3(0.02, 1.2, 0.8), Art.flat(flag_cols[(k + sr.randi() % 4) % flag_cols.size()], 0.8), false)
		fg.transform = Transform3D(pole, base + pole * Vector3(0, 2.0, -0.42))
		pl.set_meta("juts", 2.4)      # (they go with the wall they're on)
		fg.set_meta("juts", 2.4)
	# glass doors, and a blade sign up the corner
	_gap(_lpane(c, F, Vector3(0, 1.3, -0.04), Vector3(2.6, 2.6, 0.05), 1, 1.3, 3.6, 6.0), "door", "lobby")
	for dx in [-1.28, 0.0, 1.28]:
		_shut(_lbox(c, F, Vector3(dx, 1.31, -0.07), Vector3(0.07, 2.62, 0.05), brass, false))
	for dx in [-0.14, 0.14]:
		_shut(_lbox(c, F, Vector3(dx, 1.15, -0.1), Vector3(0.04, 0.6, 0.04), brass, false))
	# tall windows either side: the lounge
	var wx := cw * 0.5 + 0.9
	while wx < w * 0.5 - 0.8:
		for s in [-1.0, 1.0]:
			_lwin(c, sr, F, s * wx, 1.75, 0.0, "", Vector2(1.0, 1.3))
		wx += 1.9
	var bx := w * 0.5 - 0.7
	_lbox(c, F, Vector3(bx, 9.5, -0.6), Vector3(0.36, 6.2, 1.1), Art.flat(Color("#1B1F3B"), 0.5, 0.2), false)
	for s in [-1.0, 1.0]:
		var l := _llabel(c, F, Vector3(bx + s * 0.2, 9.5, -0.6), "H\nO\nT\nE\nL", 140, Color("#FF6B5B"), Vector3(s, 0, 0), 0.005, 260.0)
		l.line_spacing = -24.0
		l.outline_size = 0


static func _civic(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, w: float, d: float) -> void:
	var root: Node3D = c["root"]
	var stone := Art.surface("stone", 2.4, Color(0.97, 0.95, 0.91))
	var plain := Art.surface("stone", 2.4, Color(0.97, 0.95, 0.91))
	var hh := 12.0
	var rec := 3.2
	var lreg := _lbuilding(c, F, -w * 0.5, rec, w * 0.5, d, hh, stone, Vector3(0, 0, -1), 4.8)
	lreg.merge({"interior": "office", "layout": "civic", "floor": FLOOR_H})
	_lbox(c, F, Vector3(0, hh + 0.3, (rec + d) * 0.5), Vector3(w + 0.3, 0.6, d - rec + 0.3), c["trim"], false)
	_flat(c, _lrect(F, -w * 0.5 + 0.3, rec + 0.3, w * 0.5 - 0.3, d - 0.3), hh + 0.62, c["roof"])
	var pw := minf(w - 2.0, 15.0)
	# steps up to the portico
	for k in 2:
		var z0 := 0.5 * k
		_street(_lbox(c, F, Vector3(0, FLOOR_H * (0.25 + 0.5 * k), (z0 + rec) * 0.5), Vector3(pw + 0.8 - 0.3 * k, FLOOR_H * 0.5, rec - z0), plain, false))
	_low_at(c, F, Rect2(-pw * 0.5 - 0.2, 0.4, pw + 0.4, rec - 0.2), FLOOR_H)
	var ncol := clampi(int(pw / 2.4) + 1, 4, 7)
	var top := hh - 1.6
	for k in ncol:
		var x := -pw * 0.5 + 0.5 + k * (pw - 1.0) / (ncol - 1)
		var cz := rec - 0.6
		Art.solid(root, F * Vector3(x, top * 0.5, cz), Vector3(0.75, top, 0.75), null, F.basis, false)
		_street(_cyl(root, F * Vector3(x, (top + FLOOR_H) * 0.5, cz), 0.34, 0.39, top - FLOOR_H, plain, F.basis, 16))
		_street(_lbox(c, F, Vector3(x, FLOOR_H + 0.12, cz), Vector3(0.95, 0.24, 0.95), plain, false))
		_lbox(c, F, Vector3(x, top - 0.12, cz), Vector3(1.0, 0.26, 1.0), plain, false)
	_lbox(c, F, Vector3(0, top + 0.5, rec * 0.5 - 0.3), Vector3(pw + 0.6, 1.0, rec + 0.6), plain, false)
	_prism(root, F * Vector3(0, top + 1.0 + 1.3, rec * 0.5 - 0.3), Vector3(pw + 0.9, 2.6, rec + 0.4), plain, F.basis)
	var kinds := [["MUSEUM OF BROKEN THINGS", "NOW SHOWING: 1000 YEARS OF DROPPED VASES"], ["PUBLIC LIBRARY", "SHHH. (THAT MEANS YOU, MOVERS)"],
		["FIRST BANK OF OOPS", "WE INSURE EVERYTHING EXCEPT YOU"], ["CITY HALL", "PERMITS · COMPLAINTS · MORE COMPLAINTS"]]
	var spec: Array = kinds[sr.randi() % kinds.size()]
	var name_t: String = spec[0]
	lreg["hall_kind"] = ["museum", "library", "bank", "cityhall"][kinds.find(spec)]
	var nl := _llabel(c, F, Vector3(0, top + 0.5, -0.62), name_t, int(clampf((pw - 1.0) / (name_t.length() * 0.62 * 0.005), 40.0, 96.0)),
		Color("#4A4F57"), Vector3(0, 0, -1), 0.005, 140.0)
	nl.outline_size = 0
	# a banner between the middle columns, big bronze doors
	var banner := Art.flat(Color(["#B23A48", "#2E5AAC", "#2A7F62"][sr.randi() % 3]), 0.8)
	_lbox(c, F, Vector3(0, 6.7, rec - 0.05), Vector3(1.4, 3.4, 0.03), banner, false)
	var bl := _llabel(c, F, Vector3(0, 6.7, rec - 0.08), spec[1], 26, Color("#F4F1EA"), Vector3(0, 0, -1), 0.005, 50.0)
	bl.outline_size = 0
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.width = 230.0
	var bronze := Art.flat(Color("#6B4E2E"), 0.45, 0.6)
	_gap(_lbox(c, F, Vector3(0, FLOOR_H + 1.6, rec - 0.04), Vector3(2.4, 3.2, 0.08), bronze, false), "door", "big")
	_lbox(c, F, Vector3(0, FLOOR_H + 3.7, rec - 0.04), Vector3(2.4, 0.5, 0.06), Art.lamp(Color("#FFE7BF"), 0.4, Color("#7F97A6")), false)
	for s in [-1.0, 1.0]:
		_lwin(c, sr, F, s * (pw * 0.5 - 1.6), 2.6, rec, "l", Vector2(1.0, 1.4))
		_lwin(c, sr, F, s * (pw * 0.5 - 1.6), 7.2, rec, "l", Vector2(1.0, 1.4))


static func _diner(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, w: float, d: float) -> void:
	var root: Node3D = c["root"]
	var chrome := Art.surface("metal", 2.0, Color(0.95, 0.96, 0.98))
	var hh := 4.6
	var lreg := _lbuilding(c, F, -w * 0.5, 0.0, w * 0.5, d, hh, chrome)
	lreg.merge({"interior": "diner", "layout": "hall_and_stock", "behind": "kitchen_pro", "shop": true, "shop_n": F.basis * Vector3(0, 0, -1)})
	var stripe_cols := [Color("#E63946"), Color("#2A9D8F"), Color("#3D5A80")]
	var stripe := Art.flat(stripe_cols[sr.randi() % stripe_cols.size()], 0.4, 0.2)
	_lbox(c, F, Vector3(0, 0.95, d * 0.5), Vector3(w + 0.08, 0.32, d + 0.08), stripe, false)
	_lbox(c, F, Vector3(0, 3.55, d * 0.5), Vector3(w + 0.08, 0.4, d + 0.08), stripe, false)
	_lbox(c, F, Vector3(0, hh + 0.25, d * 0.5), Vector3(w + 0.4, 0.5, d + 0.4), Art.flat(stripe_cols[0], 0.4, 0.2), false)
	_flat(c, _lrect(F, -w * 0.5 + 0.2, 0.2, w * 0.5 - 0.2, d - 0.2), hh + 0.52, c["roof"])
	# a band of windows: the booths, their lamps, the menu on the wall
	var mull := Art.flat(Color("#B8BEC6"), 0.25, 0.8)
	_gap(_lpane(c, F, Vector3(-0.7, 2.25, -0.03), Vector3(w - 3.0, 1.5, 0.05), 2, 1.45, 3.0, 4.8), "shop", "", {"tone": Color("#B8BEC6"), "bar": 1.2})
	var nm := int((w - 3.0) / 1.2)
	for k in nm + 1:
		_shut(_lbox(c, F, Vector3(-0.7 - (w - 3.0) * 0.5 + k * (w - 3.0) / nm, 2.25, -0.06), Vector3(0.07, 1.5, 0.04), mull, false))
	_gap(_lpane(c, F, Vector3(w * 0.5 - 1.0, 1.2, -0.03), Vector3(1.0, 2.4, 0.05), 2, 1.2, 3.2, 4.8), "door", "glass")
	for dx in [-1.52, -0.48]:
		_shut(_lbox(c, F, Vector3(w * 0.5 + dx, 1.22, -0.05), Vector3(0.08, 2.44, 0.05), mull, false))
	_shut(_lbox(c, F, Vector3(w * 0.5 - 1.0, 2.42, -0.05), Vector3(1.12, 0.08, 0.05), mull, false))
	_shut(_lbox(c, F, Vector3(w * 0.5 - 0.62, 1.1, -0.09), Vector3(0.04, 0.5, 0.04), mull, false))
	# the neon on the roof
	var nm_t: String = ["MOM'S DINER", "THE GREASY SPOON", "PIVOT DINER", "STAIRWELL CAFE", "BIG LIFT DINER"][sr.randi() % 5]
	var sw := nm_t.length() * 0.42 + 1.2
	var post := Art.flat(Color("#2B2F36"), 0.5, 0.5)
	for s in [-1.0, 1.0]:
		_lbox(c, F, Vector3(s * (sw * 0.5 - 0.4), hh + 1.3, 1.5), Vector3(0.14, 2.2, 0.14), post, false)
	_lbox(c, F, Vector3(0, hh + 2.2, 1.5), Vector3(sw, 1.3, 0.16), Art.flat(Color("#1B1F3B"), 0.5), false)
	var l := _llabel(c, F, Vector3(0, hh + 2.2, 1.4), nm_t, 110, Color("#FF5A6E"), Vector3(0, 0, -1), 0.005, 260.0)
	l.outline_size = 0
	var op := _llabel(c, F, Vector3(w * 0.5 - 1.0, 2.9, -0.08), "OPEN 25 HRS", 30, Color("#7CF2E2"), Vector3(0, 0, -1), 0.005, 50.0)
	op.outline_size = 0


static func _garage(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, rect: Rect2, w: float, d: float, h: float) -> void:
	var root: Node3D = c["root"]
	var conc := Art.surface("concrete", 3.0, Color(0.86, 0.86, 0.84))
	var levels := int(clampf(h, 10.5, 13.5) / 3.0)
	var hh := levels * 3.0
	var body := Art.solid(root, _v(rect.get_center(), hh * 0.5), Vector3(rect.size.x, hh, rect.size.y), null, Basis(), false)
	var lreg := _register(c, body, rect, hh, "city", conc, F.basis * Vector3(0, 0, -1))
	lreg.merge({"interior": "parking", "layout": "parking", "ring": 3.0, "own_gaps": [], "high_gaps": [], "stalls": {}})
	# (the ground floor's sides and back, and a piece each for all that's above it)
	for up in [[0.0, 3.0], [3.0, hh]]:
		var low: bool = up[0] == 0.0
		var bits: Array = [_lbox(c, F, Vector3(0, (up[0] + up[1]) * 0.5 - (0.0 if low else 0.01), d - 0.28), Vector3(w - 0.04, up[1] - up[0], 0.6), Art.flat(Color("#6A6E74"), 0.9), false)]
		for s in [-1.0, 1.0]:
			bits.append(_lbox(c, F, Vector3(s * (w * 0.5 - 0.2), (up[0] + up[1]) * 0.5, d * 0.5), Vector3(0.4, up[1] - up[0], d), conc, false))
		for bit: Node in bits:
			if low:
				_shut(bit)
			else:
				bit.set_meta("upper", true)
	# the front: posts, with a low wall between them from the first floor up. (What's open of it is an opening in a wall
	# like any other as soon as somebody runs into it.)
	var ncol := maxi(3, int(w / 5.0) + 1)
	var post := func(k: int) -> float: return -w * 0.5 + 0.6 + k * (w - 1.2) / (ncol - 1)
	for lv in levels:
		var y := lv * 3.0
		_lbox(c, F, Vector3(0, y + 2.82, d * 0.5), Vector3(w, 0.36, d), conc, false)
		if lv > 0:
			_shut(_lbox(c, F, Vector3(0, y + 0.5, 0.15), Vector3(w - 0.02, 1.0, 0.3), conc, false))
		for k in ncol:
			_shut(_lbox(c, F, Vector3(post.call(k), y + 1.5, 0.35), Vector3(0.45, 3.0, 0.45), conc, false))
			if k > 0:
				(lreg["own_gaps"] if lv == 0 else lreg["high_gaps"]).append({"side": 0, "a": post.call(k - 1) + 0.22, "b": post.call(k) - 0.22,
					"y0": 0.0 if lv == 0 else 1.0, "y1": 2.64, "kind": "open", "s": lv})
		# cars parked inside, nose in
		if lv > 0:
			lreg["stalls"][lv] = []
			var x := -w * 0.5 + 2.0
			while x < w * 0.5 - 2.0:
				if sr.randf() < 0.7:
					var kind := Cars.pick(sr)
					var car := Cars.proxy(kind, Color(Cars.COLORS[sr.randi() % Cars.COLORS.size()]))
					var yaw := PI + sr.randf_range(-0.05, 0.05)
					car.transform = Transform3D(F.basis * Basis(Vector3.UP, yaw), F * Vector3(x, y + 0.01, 3.4))
					car.set_meta("upstairs", true)
					root.add_child(car)
					_fade(car, 120.0)
					lreg["stalls"][lv].append([x, 3.4, yaw, kind, car.get_meta("color")])
				x += 2.7
	# up on the roof: a low wall all round in lengths, and whoever couldn't find anything better
	_flat(c, _lrect(F, -w * 0.5 + 0.02, 0.02, w * 0.5 - 0.02, d - 0.02), hh + 0.02, conc)
	for e in [[Vector3(0, 0, 0.17), w, true], [Vector3(0, 0, d - 0.17), w, true], [Vector3(-w * 0.5 + 0.17, 0, d * 0.5), d - 0.9, false], [Vector3(w * 0.5 - 0.17, 0, d * 0.5), d - 0.9, false]]:
		var n := maxi(2, roundi(e[1] / 4.5))
		var l: float = e[1] / n
		for k in n:
			var along := (k + 0.5) * l - float(e[1]) * 0.5
			var at: Vector3 = e[0] + (Vector3(along, 0, 0) if e[2] else Vector3(0, 0, along)) + Vector3(0, hh + 0.52, 0)
			_lbox(c, F, at, Vector3(l - 0.14, 1.0, 0.3) if e[2] else Vector3(0.3, 1.0, l - 0.14), conc, false).set_meta("on_top", true)
	for k in 2:
		var x := (-w * 0.25 if k == 0 else w * 0.25) + sr.randf_range(-0.8, 0.8)
		Cars.parked(root, ["car_muscle", "car_pickup", "car_sedan", "car_wagon"][sr.randi() % 4], Color(Cars.COLORS[sr.randi() % Cars.COLORS.size()]),
			F * Vector3(x, hh + 0.04, d - 3.2), F.basis.get_euler().y + PI * k)
	# the entrance: a barrier and the big blue P
	_is(_street(_lbox(c, F, Vector3(-w * 0.5 + 2.4, 1.0, -0.2), Vector3(3.0, 0.1, 0.1), Art.flat(Color("#E63946"), 0.5))), "wood", ["burst", 1.8, 8.0, Vector3i(3, 1, 1)])
	_is(_street(_lbox(c, F, Vector3(-w * 0.5 + 0.8, 0.55, -0.2), Vector3(0.3, 1.1, 0.3), Art.flat(Color("#FFC93C"), 0.5))), "metal", ["shove", 3.0, 60.0])
	var blue := Art.glow(Color("#2E6FD8"), 1.2)
	_lbox(c, F, Vector3(w * 0.5 - 1.0, hh - 0.6, -0.12), Vector3(1.6, 1.6, 0.16), blue, false)
	var pl := _llabel(c, F, Vector3(w * 0.5 - 1.0, hh - 0.6, -0.22), "P", 240, Color("#FFFFFF"), Vector3(0, 0, -1), 0.005, 220.0)
	pl.outline_size = 0
	_llabel(c, F, Vector3(0, 2.4, -0.05), "PARKING · $9/HR (OR ONE SOFA)", 46, Color("#FFC93C"), Vector3(0, 0, -1), 0.005, 70.0)


static func _clock_tower(c: Dictionary, sr: RandomNumberGenerator, F: Transform3D, w: float, d: float, h: float) -> void:
	var root: Node3D = c["root"]
	var brick := Art.surface("brick", 2.0, Color(0.92, 0.74, 0.62))
	var stone := Art.surface("stone", 2.4, Color(0.95, 0.92, 0.86))
	var tw := 4.4
	var th := h + 12.0
	var tx := sr.randf_range(-maxf(0.0, w * 0.5 - tw * 0.5 - 0.6), maxf(0.0, w * 0.5 - tw * 0.5 - 0.6))
	var tz := 0.6 + tw * 0.5
	var lreg := _lbuilding(c, F, tx - tw * 0.5, tz - tw * 0.5, tx + tw * 0.5, tz + tw * 0.5, th, brick, Vector3(0, 0, -1), 4.4)
	lreg.merge({"interior": "clockroom", "layout": "hall"})
	_gap(_lbox(c, F, Vector3(tx, 1.12, tz - tw * 0.5 - 0.17), Vector3(1.1, 2.24, 0.08), Art.flat(Color("#5B3A26"), 0.6), false), "door", "big")
	_lbox(c, F, Vector3(tx, 0.4, tz), Vector3(tw + 0.3, 0.8, tw + 0.3), stone, false)
	for y in [th * 0.5, th - 4.0]:
		_lbox(c, F, Vector3(tx, y, tz), Vector3(tw + 0.2, 0.3, tw + 0.2), stone, false)
	# four clock faces, all a bit wrong
	var face := Art.lamp(Color("#FFF6E0"), 0.6, Color("#FFF6E0"))
	var hand := Art.flat(Color("#1B1F3B"), 0.5)
	var cy := th - 2.2
	for k in 4:
		var yaw := PI * 0.5 * k
		var fb := F.basis * Basis(Vector3.UP, yaw)
		var fc := F * Vector3(tx, cy, tz) + fb * Vector3(0, 0, -(tw * 0.5 + 0.05))
		_cyl(root, fc, 1.45, 1.45, 0.12, stone, fb * Basis(Vector3.RIGHT, PI * 0.5), 32)
		_cyl(root, fc + fb * Vector3(0, 0, -0.05), 1.25, 1.25, 0.06, face, fb * Basis(Vector3.RIGHT, PI * 0.5), 32)
		for m in 12:
			var a := TAU * m / 12.0
			Art.mesh_box(root, fc + fb * Vector3(sin(a) * 1.05, cos(a) * 1.05, -0.1), Vector3(0.08, 0.2, 0.02), hand, fb * Basis(Vector3.BACK, -a))
		var hr := TAU * (k * 3 + 1) / 12.0 + 0.3
		var mn := TAU * float(sr.randi_range(0, 59)) / 60.0
		Art.mesh_box(root, fc + fb * Vector3(sin(hr) * 0.32, cos(hr) * 0.32, -0.12), Vector3(0.1, 0.7, 0.02), hand, fb * Basis(Vector3.BACK, -hr))
		Art.mesh_box(root, fc + fb * Vector3(sin(mn) * 0.45, cos(mn) * 0.45, -0.13), Vector3(0.06, 1.0, 0.02), hand, fb * Basis(Vector3.BACK, -mn))
	# open belfry and a copper roof
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_lbox(c, F, Vector3(tx + sx * (tw * 0.5 - 0.3), th + 1.3, tz + sz * (tw * 0.5 - 0.3)), Vector3(0.5, 2.6, 0.5), stone, false)
	_lbox(c, F, Vector3(tx, th + 2.75, tz), Vector3(tw + 0.4, 0.3, tw + 0.4), stone, false)
	var copper := Art.flat(Color("#6FB39A"), 0.55, 0.3)
	_cyl(root, F * Vector3(tx, th + 2.9 + 2.5, tz), 0.0, tw * 0.5 * 1.45, 5.0, copper, F.basis * Basis(Vector3.UP, PI * 0.25), 4)
	_cyl(root, F * Vector3(tx, th + 8.1, tz), 0.25, 0.25, 0.5, Art.flat(Color("#D9B44A"), 0.3, 0.8), F.basis, 12)
	# a little square around it: paving, benches, a lamp
	_flat(c, _lrect(F, -w * 0.5, 0.0, w * 0.5, d), 0.02, Art.surface("paving", 2.4, Color(0.92, 0.88, 0.82)))
	for s in [-1.0, 1.0]:
		var bx: float = tx + s * (tw * 0.5 + 2.0)
		if absf(bx) < w * 0.5 - 1.0:
			_sprop(c, sr, "bench", F * Vector3(bx, 0, 2.2), _yaw_model(F.basis * Vector3(0, 0, -1)), Vector3(1.7, 0.48, 0.55), 70.0)
	_sprop(c, sr, "tree", F * Vector3(-tx * 0.5 + (w * 0.25 if tx < 0.0 else -w * 0.25), 0, d * 0.6), sr.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)


## Depth on plain walls: thin string courses at every floor, a dark stone plinth at the
## bottom and corner pilasters, so a block reads as a building and not as a box.
static func _facade_relief(c: Dictionary, rect: Rect2, h: float) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	if not c.has("plinth"):
		c["plinth"] = Art.surface("concrete", 1.5, Color(0.62, 0.6, 0.58))
	Art.ring_box(root, _v(ctr, 0.3), Vector3(rect.size.x + 0.1, 0.6, rect.size.y + 0.1), 0.3, c["plinth"])
	var y := 6.25
	while y < h - 1.2:
		Art.mesh_box(root, _v(ctr, y), Vector3(rect.size.x + 0.09, 0.1, rect.size.y + 0.09), c["trim"])
		y += 3.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var corner := ctr + Vector2(sx * (rect.size.x * 0.5 - 0.12), sz * (rect.size.y * 0.5 - 0.12))
			Art.mesh_box(root, _v(corner, 3.4 + (h - 3.4) * 0.5), Vector3(0.36, h - 3.4, 0.36), c["trim"])


## A cream cornice around the top and a grey gravel roof inside it.
static func _roof(c: Dictionary, rect: Rect2, h: float) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	var sx := rect.size.x + 0.5
	var sz := rect.size.y + 0.5
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, _v(ctr + Vector2(0, s * (sz * 0.5 - 0.25)), h + 0.25), Vector3(sx, 0.5, 0.5), c["trim"])
		Art.mesh_box(root, _v(ctr + Vector2(s * (sx * 0.5 - 0.25), 0), h + 0.25), Vector3(0.5, 0.5, sz - 1.0), c["trim"])
	_flat(c, Rect2(rect.position + Vector2(0.2, 0.2), rect.size - Vector2(0.4, 0.4)), h + 0.02, c["roof"])
	_roof_bits(c, rect, h)


## Small things on flat roofs: a stair hut with a door, vent pipes, skylights.
## Uses its own rng (seeded by position) so the rest of the city layout doesn't shift.
static func _roof_bits(c: Dictionary, rect: Rect2, h: float) -> void:
	if rect.size.x < 6.0 or rect.size.y < 6.0:
		return
	var root: Node3D = c["root"]
	var r := RandomNumberGenerator.new()
	r.seed = int(rect.position.x * 131.0 + rect.position.y * 17.0 + h * 7.0)
	var ctr := rect.get_center()
	var hx := rect.size.x * 0.5 - 1.6
	var hz := rect.size.y * 0.5 - 1.6
	if not c.has("roof_hut"):
		c["roof_hut"] = Art.flat(Color("#B9B4AA"), 0.9)
		c["roof_door"] = Art.flat(Color("#5B6169"), 0.6, 0.4)
		c["roof_pipe"] = Art.flat(Color("#8E949C"), 0.5, 0.6)
		c["roof_glass"] = Art.flat(Color("#8FB8D8"), 0.15, 0.3)
	if r.randf() < 0.55:
		var hp := ctr + Vector2(r.randf_range(-hx, hx) * 0.6, r.randf_range(-hz, hz) * 0.6)
		Art.mesh_box(root, _v(hp, h + 1.2), Vector3(2.2, 2.4, 1.8), c["roof_hut"])
		Art.mesh_box(root, _v(hp, h + 2.45), Vector3(2.4, 0.1, 2.0), c["trim"])
		Art.mesh_box(root, _v(hp + Vector2(0, 0.91), h + 1.0), Vector3(0.85, 1.9, 0.04), c["roof_door"])
	for k in r.randi_range(1, 4):
		var vp := ctr + Vector2(r.randf_range(-hx, hx), r.randf_range(-hz, hz))
		var vh := r.randf_range(0.5, 1.2)
		Art.mesh_box(root, _v(vp, h + vh * 0.5), Vector3(0.18, vh, 0.18), c["roof_pipe"])
		Art.mesh_box(root, _v(vp, h + vh + 0.05), Vector3(0.32, 0.1, 0.32), c["roof_pipe"])
	if r.randf() < 0.4:
		var sp := ctr + Vector2(r.randf_range(-hx, hx) * 0.5, r.randf_range(-hz, hz) * 0.5)
		for k in r.randi_range(2, 3):
			Art.mesh_box(root, _v(sp + Vector2(k * 1.4, 0), h + 0.18), Vector3(1.0, 0.3, 1.6), c["trim"])
			Art.mesh_box(root, _v(sp + Vector2(k * 1.4, 0), h + 0.35), Vector3(0.85, 0.05, 1.45), c["roof_glass"])


const ADS := [
	["FRAGILE MOVERS INC.", "We try.", "#FF7A1A"],
	["BRADLEY HIGGINS, ESQ.", "Movers broke your vase? CALL ME.", "#3D5A80"],
	["BUBBLE WRAP", "Pop responsibly.", "#4D96FF"],
	["SOFA KINGDOM", "Couches so heavy, you'll need 4 friends.", "#8E6BFF"],
	["THE STAIRS", "Now with 20% more stairs!", "#E63946"],
	["LIFT REPAIR CO.", "Back in 6-8 weeks. Always.", "#2A9D8F"],
	["BACK PAIN?", "Lift with your legs. (Nobody does.)", "#F26CA7"],
	["VASE INSURANCE", "Because you WILL drop it.", "#2DA44E"],
]


static func _billboard(c: Dictionary, p: Vector3, n: Vector3) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var ad: Array = ADS[rng.randi() % ADS.size()]
	var b := Basis(Vector3.UP, _yaw_face(n))
	var t := Vector3(-n.z, 0, n.x)
	for sd in [-1.0, 1.0]:
		Art.mesh_box(root, p + t * sd * 3.0 + Vector3(0, 1.6, 0), Vector3(0.18, 3.2, 0.18), c["dark"], b)
	var col := Color(ad[2])
	Art.mesh_box(root, p + Vector3(0, 3.6, 0), Vector3(8.4, 3.0, 0.2), Art.flat(Color("#FFF6E5"), 0.6), b)
	Art.mesh_box(root, p + Vector3(0, 3.6, 0) + n * 0.06, Vector3(8.0, 2.6, 0.12), Art.flat(col, 0.55), b)
	var l := Art.label(root, p + Vector3(0, 4.1, 0) + n * 0.14, ad[0], 140, Color("#FFF6E5"), false)
	l.rotation.y = _yaw_face(n)
	l.outline_size = 22
	var l2 := Art.label(root, p + Vector3(0, 3.0, 0) + n * 0.14, ad[1], 70, Color("#FFF6E5"), false)
	l2.rotation.y = _yaw_face(n)
	l2.outline_size = 12
	l2.width = 1300
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fade(l, 260.0)
	_fade(l2, 160.0)


static func _facade_base(rect: Rect2, n: Vector3) -> Vector3:
	var ctr := rect.get_center()
	if n.z < -0.5:
		return Vector3(ctr.x, 0, rect.position.y)
	if n.z > 0.5:
		return Vector3(ctr.x, 0, rect.end.y)
	if n.x < -0.5:
		return Vector3(rect.position.x, 0, ctr.y)
	return Vector3(rect.end.x, 0, ctr.y)


## A grid of windows on a facade. `sty` (a building style) changes how they look, never how
## many random numbers they use: "skip" draws none, "scale" stretches them, "prefix" picks the
## frame colour ("l" dark steel, "m" graphite), "plain" leaves out balconies, fire escapes,
## air conditioners and flower boxes (they're still rolled for), "no_bal" / "no_fe" just the
## balconies / fire escapes, "no_sill" the sills, "lintel" adds stone lintels, "out" moves
## them off the wall, "sign" is how wide the shop's sign under the first row is (nothing hangs
## in front of it).
static func _windows(c: Dictionary, base: Vector3, t: Vector3, n: Vector3, width: float, h: float, y0: float, extras: bool = true, sty: Dictionary = {}) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var cols := int((width - 1.4) / 2.6)
	if cols < 1:
		return
	var skip: bool = sty.get("skip", false)
	var plain: bool = skip or sty.get("plain", false)
	var no_bal: bool = plain or sty.get("no_bal", false)
	var no_fe: bool = plain or sty.get("no_fe", false)
	var lintel: bool = sty.get("lintel", false)
	var sill: bool = not sty.get("no_sill", false)
	var pre: String = sty.get("prefix", "")
	var wsc: Vector2 = sty.get("scale", Vector2.ONE)
	base += n * float(sty.get("out", 0.0))
	var span := (cols - 1) * 2.6
	var b := Basis(Vector3.UP, _yaw_face(n))
	var bw := b * Basis.from_scale(Vector3(wsc.x, wsc.y, 1.0))
	var balconies := extras and h > 9.0 and rng.randf() < 0.35
	var fire_escape := extras and h > 9.0 and not balconies and rng.randf() < 0.3
	var fe_col := rng.randi() % cols
	var clear := float(sty.get("sign", -9.0)) * 0.5
	var fe_from := 1 if absf(-span * 0.5 + fe_col * 2.6) < clear + 1.3 else 0
	var y := y0
	var floor_i := 0
	while y + 1.2 < h - 0.4:
		for k in cols:
			var p := base + t * (-span * 0.5 + k * 2.6) + Vector3(0, y, 0)
			if not skip:
				c[pre + "win_frame"].append(Transform3D(bw, p + n * 0.02))
			var roll := rng.randf()
			var key := "win_dark"
			if roll < 0.3:
				key = "win_lit"
			elif roll < 0.6:
				key = "win_sky"
			elif roll < 0.7:
				key = "win_curtain"
			if not skip:
				c[pre + key].append(Transform3D(bw, p + n * 0.035))
				# a sill under every window, and the odd bit of life
				if sill:
					c["sill"].append(Transform3D(b, p + Vector3(0, -0.92 * wsc.y, 0) + n * 0.08))
				if lintel:
					c["lintel"].append(Transform3D(b, p + Vector3(0, 0.9 * wsc.y + 0.13, 0) + n * 0.07))
			if fire_escape and k == fe_col:
				continue
			if balconies and k % 2 == 0 and floor_i > 0:
				if not no_bal:
					c["bal_slab"].append(Transform3D(b, p + Vector3(0, -0.98, 0) + n * 0.55))
					c["bal_rail"].append(Transform3D(b, p + Vector3(0, -0.5, 0) + n * 1.02))
					for sd in [-1.0, 1.0]:
						c["bal_side"].append(Transform3D(b, p + Vector3(0, -0.5, 0) + n * 0.55 + t * sd * 0.92))
				if rng.randf() < 0.4:
					var fl := Transform3D(b, p + Vector3(rng.randf_range(-0.5, 0.5), -0.75, 0) + n * 0.8)
					if not no_bal:
						c["flower"].append(fl)
			elif extras and rng.randf() < 0.07:
				var ac := Transform3D(b, p + Vector3(rng.randf_range(-0.2, 0.2), -0.6, 0) + n * 0.25)
				if not plain and not (floor_i == 0 and absf(-span * 0.5 + k * 2.6) < clear + 0.6):
					c["ac"].append(ac)
			elif extras and rng.randf() < 0.08:
				if not plain and not (floor_i == 0 and absf(-span * 0.5 + k * 2.6) < clear + 0.7):
					c["flower"].append(Transform3D(b, p + Vector3(0, -0.78, 0) + n * 0.18))
		if fire_escape and not no_fe and floor_i >= fe_from:
			var fp := base + t * (-span * 0.5 + fe_col * 2.6) + Vector3(0, y - 1.0, 0)
			c["fe_plat"].append(Transform3D(b, fp + n * 0.6))
			c["fe_rail"].append(Transform3D(b, fp + Vector3(0, 0.5, 0) + n * 1.15))
			if floor_i == fe_from:
				# (the ladder stops well short of the pavement: it's for getting out, not in)
				c["fe_ladder"].append(Transform3D(b, fp + t * 0.9 + Vector3(0, -0.98 if fe_from == 0 else -0.2, 0) + n * 1.17))
			else:
				# the diagonal stair down to the platform below
				var sb := b * Basis(Vector3.BACK, 0.78)
				c["fe_stair"].append(Transform3D(sb, fp + Vector3(0, -1.5, 0) + n * 0.45))
		y += 3.0
		floor_i += 1


static func _sign_w(shop: String, width: float) -> float:
	return minf(width - 1.0, maxf(4.0, shop.length() * 0.34 + 1.0))


## A shop front; returns the sign: [name, what it sells].
static func _shop(c: Dictionary, base: Vector3, t: Vector3, n: Vector3, width: float) -> Array:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var names: Array = c.get("shops", SHOPS)
	var spec: Array = names[c["shop_i"] % names.size()]
	c["shop_i"] += 1
	var b := Basis(Vector3.UP, _yaw_face(n))
	var ww := minf(width - 2.4, 8.0)
	# shop window, glowing a bit, with a dark door next to it
	_shut(Art.mesh_box(root, base + Vector3(0, 1.45, 0) + n * 0.03 - t * 0.6, Vector3(ww - 1.0, 2.2, 0.06), c["dark"], b))
	# the glass looks into a little shop (interior mapping): shelves, stock, lights
	var glass := Art.mesh_box(root, base + Vector3(0, 1.45, 0) + n * 0.07 - t * 0.6, Vector3(ww - 1.3, 1.95, 0.04), _shop_glass_mat(), b)
	_room_behind(glass, ww - 1.3, WINDOW_LOOKS.get(Interiors.SHOP_THEMES.get(spec[1], "store"), 0), 1.45, 3.05, 4.6)
	_gap(glass, "shop")
	c["shop_windows"].append({"node": glass, "pos": glass.position, "n": n, "t": t, "w": ww - 1.3, "name": spec[0]})
	# a mullion and a sale sticker
	_shut(Art.mesh_box(root, base + Vector3(0, 1.45, 0) + n * 0.1 - t * 0.6, Vector3(0.08, 1.98, 0.04), c["dark"], b))
	_gap(Art.mesh_box(root, base + Vector3(0, 1.15, 0) + n * 0.05 + t * (ww * 0.5 - 0.2), Vector3(1.1, 2.3, 0.08), Art.flat(Color("#3B2A1E"), 0.6), b),
		"door", "shop")
	# striped awning
	var aw := _prop(c, "shop_awning", base + Vector3(0, 3.0, 0) + n * 0.02, _yaw_model(n), Vector3.ZERO, 90.0)
	aw.scale = Vector3(ww / 3.0, 1, 1)
	Smash.refresh(aw)
	var col: Color = Color(SIGN_COLORS[rng.randi() % SIGN_COLORS.size()])
	Art.dye(aw, Color("#E63946"), col)
	# the sign
	Art.mesh_box(root, base + Vector3(0, 3.95, 0) + n * 0.17, Vector3(_sign_w(spec[0], width), 0.9, 0.34), Art.flat(col, 0.5), b)
	var l := Art.label(root, base + Vector3(0, 4.05, 0) + n * 0.35, spec[0], 72, Color("#FFF6E5"), false)
	l.rotation.y = _yaw_face(n)
	l.outline_size = 10
	var l2 := Art.label(root, base + Vector3(0, 3.7, 0) + n * 0.35, spec[1], 30, Color("#FFF6E5"), false)
	l2.rotation.y = _yaw_face(n)
	l2.outline_size = 6
	_fade(l, 120.0)
	_fade(l2, 60.0)
	return spec


## What you see through a shop's window (`kind` in shaders/shop.gdshader), from the theme of the
## room behind it (interiors.gd). Everything else has shelves.
const WINDOW_LOOKS := {"cafe": 2, "bakery": 2, "restaurant": 2, "office": 3, "laundry": 4, "salon": 5, "gym": 6, "dance": 6,
	"furniture": 7, "storage": 8, "warehouse": 8, "garage": 8, "boutique": 9, "books": 10}

## A big pane with a room behind it, in the front of something facing the frame's -z. `up`: the
## pane's middle above the room's floor; `ceiling`, `deep`: the size of the room.
static func _lpane(c: Dictionary, f: Transform3D, ctr: Vector3, size: Vector3, look: int, up: float, ceiling: float, deep: float) -> MeshInstance3D:
	var g := Art.mesh_box(c["root"], f * ctr, size, _shop_glass_mat(), f.basis * Basis(Vector3.UP, PI))
	_room_behind(g, size.x, look, up, ceiling, deep)
	return g


static func _room_behind(g: MeshInstance3D, w: float, look: int, up: float, ceiling: float, deep: float) -> void:
	g.set_meta("room", [w * 0.5, look, Vector3(up, ceiling, deep)])       # (tiles.gd: every window of a bit of town is one mesh)
	g.set_meta("keep", true)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # (the wall it's in does)


static var _shop_mat: ShaderMaterial = null

static func _shop_glass_mat() -> ShaderMaterial:
	if _shop_mat == null:
		_shop_mat = ShaderMaterial.new()
		_shop_mat.shader = load("res://shaders/shop.gdshader")
	return _shop_mat


static func _entrance(c: Dictionary, base: Vector3, t: Vector3, n: Vector3, width: float) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var b := Basis(Vector3.UP, _yaw_face(n))
	_gap(Art.mesh_box(root, base + Vector3(0, 1.2, 0) + n * 0.05, Vector3(1.5, 2.4, 0.1), Art.flat(Color(SIGN_COLORS[rng.randi() % SIGN_COLORS.size()]), 0.5), b),
		"door", "street")
	Art.mesh_box(root, base + Vector3(0, 2.55, 0) + n * 0.25, Vector3(2.2, 0.12, 0.6), c["trim"], b)
	var num := Art.label(root, base + Vector3(0, 2.75, 0) + n * 0.06, str(rng.randi_range(2, 99)), 48, Color("#1B1F3B"), false)
	num.rotation.y = _yaw_face(n)
	num.outline_size = 0
	_fade(num, 50.0)
	_windows(c, base, t, n, width, 2.9, 1.6)


# ------------------------------------------------------------------ suburb + parks

static func _suburb(c: Dictionary, r: Rect2, has_pickup: bool) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var inner := r.grow(-SW)
	var lots := 4
	var lw := inner.size.x / lots
	for side in 2:
		var n := Vector3(0, 0, -1) if side == 0 else Vector3(0, 0, 1)
		var edge := inner.position.y if side == 0 else inner.end.y
		var into := 1.0 if side == 0 else -1.0
		for k in lots:
			var x := inner.position.x + lw * (k + 0.5)
			var front := Vector3(x, 0, edge + into * 9.0)
			var pickup := has_pickup and side == 0 and k == 1
			# a house built to order, from the lot's own seed (the town's stream rolls what it always did)
			var hsr := RandomNumberGenerator.new()
			var number: int = 2 + c["houses"].size() * 2
			if pickup:
				hsr.seed = 20   # Mrs. Higgins's old place: a pink cottage with a porch all along the front
			else:
				rng.randi()
				hsr.seed = hash("house|%.1f|%.1f" % [front.x, front.z])
				hsr.randf()
			var hwall := _proc_house(c, hsr, front, into, number)
			c["houses"].append({"front": front, "into": into, "number": number})
			var roof: Dictionary = c["last_roof"]
			var hh: float = roof["wh"]
			var hbody := Art.solid(c["root"], front + Vector3(0, hh * 0.5, into * 3.5), Vector3(8.0, hh, 7.0), null, Basis(), false)
			_as_house(_register(c, hbody, Rect2(x - 4.0, minf(front.z, front.z + into * 7.0), 8.0, 7.0), hh, "house", hwall, n), roof,
				Transform3D(Basis(), -hbody.position) * Transform3D(Basis(Vector3.UP.cross(Vector3(0, 0, into)), Vector3.UP, Vector3(0, 0, into)), front))
			if pickup:
				continue
			rng.randf_range(-0.02, 0.02)
			# walkway, mailbox, a tree
			_flat(c, Rect2(x - 0.7, minf(edge, edge + into * 7.2), 1.4, 7.2), 0.02, c["paving"])
			_prop(c, "mailbox_blue", Vector3(x + 2.2, 0, edge + into * 1.2), _yaw_model(n), Vector3(0.5, 1.2, 0.5), 60.0)
			var tp := Vector3(x + (3.8 if rng.randf() < 0.5 else -3.8), 0, edge + into * 4.5)
			_prop(c, "tree", tp, rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)
			var drive := 0.0
			if rng.randf() < 0.45:
				# a car in the driveway, on the side without the tree: no taxis at home
				drive = -1.0 if tp.x > x else 1.0
				var dk := Cars.pick(rng)
				if dk == "car_taxi":
					dk = "car_sedan"
				_flat(c, Rect2(x + drive * 4.15 - 1.2, minf(edge, edge + into * 6.6), 2.4, 6.6), 0.022, c["paving"])
				Cars.parked(c["root"], dk, Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), Vector3(x + drive * 4.15, 0, edge + into * 3.7), _yaw_model(-n) + rng.randf_range(-0.03, 0.03))
			# the fence, open at the path and at the driveway
			for fx in [-3.6, 3.6]:
				if drive == 0.0 or signf(fx) != drive:
					_prop(c, "picket_fence", Vector3(x + fx, 0, edge + into * 0.45), 0.0, Vector3(4.0, 0.95, 0.12), 90.0)
	# hedges between the front gardens
	for side in 2:
		var edge := inner.position.y if side == 0 else inner.end.y
		var into := 1.0 if side == 0 else -1.0
		for k in range(1, lots):
			var hx := inner.position.x + lw * k
			_hedge(c, Vector3(hx, 0, edge + into * 0.7), Vector3(hx, 0, edge + into * 7.7))
	# back gardens: a line of trees between the rows
	for k in 6:
		var p := Vector3(inner.position.x + 4.0 + k * (inner.size.x - 8.0) / 5.0, 0, inner.get_center().y + rng.randf_range(-2.0, 2.0))
		_prop(c, "tree", p, rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)


## `xf`: from the house's own frame to its collider's.
static func _as_house(reg: Dictionary, roof: Dictionary, xf: Transform3D) -> void:
	reg["ring"] = 3.0
	reg["floor"] = 0.12
	_pitched(reg, roof, 8.0, 7.0, xf)


## Building `reg`, `w` by `d`, has a pitched roof (`xf`: from its own frame to its collider's).
static func _pitched(reg: Dictionary, roof: Dictionary, w: float, d: float, xf: Transform3D) -> void:
	reg["roof"] = roof
	# its roof is solid as well (from a bit above the eaves of a low house: a lorry's higher than those)
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = xf * Shells.Storeys.roof_hull(roof, w, d)
	cs.shape = sh
	(reg["body"] as Node).add_child(cs)
	reg["roof_shape"] = cs


# ------------------------------------------------------------------ suburban houses, made to order
# Every lot gets a house built from its own seed: siding, brick or stucco; one storey, two, or
# one and a half with dormers;
# a gable or a hipped roof with real shingle rows; a porch, a chimney, shutters, window boxes.
# Every house keeps the same 8 x 7 m footprint (the truck's collider, the drop zone in front).

const SIDING_TINTS := [Color("#F4F1EA"), Color("#BFD7EA"), Color("#C9DDB8"), Color("#F6E3A8"), Color("#D5D5D0"), Color("#F2CBC4"),
	Color("#B9C7D6"), Color("#E8D9C0"), Color("#CFE3E0")]
const STUCCO_TINTS := [Color("#F3E6CF"), Color("#EBC9A8"), Color("#F7F4EC"), Color("#E3D3E8"), Color("#D8E8D0")]
const ROOF_TINTS := [Color(0.42, 0.42, 0.46), Color(0.6, 0.4, 0.32), Color(0.4, 0.47, 0.6), Color(0.38, 0.5, 0.4), Color(0.68, 0.34, 0.28),
	Color(0.52, 0.48, 0.44)]
const SHUTTER_COLS := ["#2E5AAC", "#2B2F36", "#3E7D5A", "#B23A48", "#F4F1EA", "#6B4E2E", "#2A9D8F"]
const DOOR_COLS := ["#B23A48", "#2E5AAC", "#2A9D8F", "#FFC93C", "#3E7D5A", "#6B4E2E", "#1B1F3B", "#F26CA7"]

## Shingles laid along the eaves (the roof mesh has its own UVs, no world projection).
static func _shingle_mat(tint: Color) -> Material:
	return Art.surface("shingles", 1.0, tint, {"own_uv": true, "grime": 0.5})


## One face of a roof: a polygon (any winding) with its eave from e0 to e1. UVs run along the
## eave (u) and down the slope (v), 2 m to a repeat, so the shingle rows follow every eave.
static func _roof_face(st: SurfaceTool, poly: Array, e0: Vector3, e1: Vector3, flip: bool = false) -> void:
	var p0: Vector3 = poly[0]
	var nrm: Vector3 = ((poly[1] as Vector3) - p0).cross((poly[2] as Vector3) - p0).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	if flip:
		nrm = -nrm
	var e := (e1 - e0).normalized()
	var up: Vector3 = nrm.cross(e)
	if up.y < 0.0:
		up = -up
	var pts: Array = poly.duplicate()
	# Godot's front faces wind clockwise as seen from the side the normal points to
	var q0: Vector3 = pts[0]
	var cr: Vector3 = ((pts[1] as Vector3) - q0).cross((pts[2] as Vector3) - q0)
	if cr.dot(nrm) > 0.0:
		pts.reverse()
	for i in range(1, pts.size() - 1):
		for p in [pts[0], pts[i], pts[i + 1]]:
			var q: Vector3 = p - e0
			st.set_normal(nrm)
			st.set_uv(Vector2(q.dot(e), -q.dot(up)) / 2.0)
			st.add_vertex(p)


## A roof over a w x d box whose walls stop at y = 0 (local x across, z from 0 to d):
## "gx" gable with the ridge along x, "gz" ridge along z, "hip" hipped. `rise` = ridge height,
## `ov` = how far the eaves stick out. Returns [roof mesh, soffit mesh, gable mesh or null, eaves].
static func _roof_geo(kind: String, w: float, d: float, rise: float, ov: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var so := SurfaceTool.new()
	so.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gs: SurfaceTool = null
	var hw := w * 0.5
	var laid := Shells.Storeys.faces(kind, w, d, rise, ov)
	var faces: Array = laid[0]   # [poly, e0, e1]
	var eaves: Array = laid[1]
	if kind == "gx":
		gs = SurfaceTool.new()
		gs.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sx in [-1.0, 1.0]:
			var a := Vector3(sx * hw, 0, 0)
			var b := Vector3(sx * hw, 0, d)
			var c := Vector3(sx * hw, rise - 0.04, d * 0.5)
			var n := Vector3(sx, 0, 0)
			var tri := [a, c, b] if sx < 0.0 else [a, b, c]
			for p in tri:
				gs.set_normal(n)
				gs.set_uv(Vector2((p as Vector3).z, p.y))
				gs.add_vertex(p)
	elif kind == "gz":
		gs = SurfaceTool.new()
		gs.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sz in [0.0, 1.0]:
			var z: float = d * sz
			var a := Vector3(-hw, 0, z)
			var b := Vector3(hw, 0, z)
			var c := Vector3(0, rise - 0.04, z)
			var n := Vector3(0, 0, -1.0 if sz == 0.0 else 1.0)
			var tri := [a, b, c] if sz == 0.0 else [a, c, b]
			for p in tri:
				gs.set_normal(n)
				gs.set_uv(Vector2((p as Vector3).x, p.y))
				gs.add_vertex(p)
	for f in faces:
		_roof_face(st, f[0], f[1], f[2])
		var low: Array = []
		for p in f[0]:
			low.append((p as Vector3) - Vector3(0, 0.12, 0))
		_roof_face(so, low, f[1], f[2], true)
	st.generate_tangents()
	var gm: ArrayMesh = null
	if gs != null:
		gm = gs.commit()
	return [st.commit(), so.commit(), gm, eaves]


## A dormer on a slope that climbs `t` a metre: `w` wide, its walls `high` at the front, its own little gabled roof `up`
## higher, sticking out by `ov`. It ends where the slope is, so there's nothing of it in the attic. (0, 0, 0): the middle
## of its front wall's foot. Returns [roof, what's under that, walls, what of it is solid].
static func _dormer_geo(t: float, w: float, high: float, up: float, ov: float) -> Array:
	var hw := w * 0.5
	var pitch := up / hw
	var og := 0.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var so := SurfaceTool.new()
	so.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := high + up
	var low := high - ov * pitch
	for s in [-1.0, 1.0]:
		var a := Vector3(s * (hw + ov), low, -og)
		var b := Vector3(s * (hw + ov), low, low / t)
		var r0 := Vector3(0, top, -og)
		var r1 := Vector3(0, top, top / t)
		var poly := [a, b, r1, r0] if s < 0.0 else [b, a, r0, r1]
		_roof_face(st, poly, poly[0], poly[1])
		var under: Array = poly.map(func(p: Vector3) -> Vector3: return p - Vector3(0, 0.1, 0))
		_roof_face(so, under, under[0], under[1], true)
	st.generate_tangents()
	var ws := SurfaceTool.new()
	ws.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := -0.1
	var f0 := Vector3(-hw, foot, 0)
	var f1 := Vector3(hw, foot, 0)
	var g0 := Vector3(-hw, high, 0)
	var g1 := Vector3(hw, high, 0)
	var h0 := Vector3(-hw, high, high / t)
	var h1 := Vector3(hw, high, high / t)
	var peak := Vector3(0, top - 0.05, 0)
	var back := Vector3(0, top - 0.05, top / t)
	for f: Array in [[Vector3(0, 0, -1), f0, f1, g1, peak, g0], [Vector3(-1, 0, 0), f0, g0, h0], [Vector3(1, 0, 0), f1, h1, g1],
			[Vector3(0, -1, t).normalized(), f0, h0, back, h1, f1]]:
		var n: Vector3 = f[0]
		for k in range(2, f.size() - 1):
			var tri: Array = [f[1], f[k], f[k + 1]]
			if ((tri[1] as Vector3) - tri[0]).cross((tri[2] as Vector3) - tri[0]).dot(n) > 0.0:
				tri.reverse()       # (clockwise, seen from outside)
			for p: Vector3 in tri:
				ws.set_normal(n)
				ws.set_uv(Vector2(p.x + p.z, p.y))
				ws.add_vertex(p)
	return [st.commit(), so.commit(), ws.commit(), PackedVector3Array([f0, f1, g0, g1, h0, h1, peak, back])]


## A box with an edge from a to b (fascia boards, gutters).
static func _edge_box(parent: Node, a: Vector3, b: Vector3, size: Vector2, m: Material) -> MeshInstance3D:
	var d := b - a
	var x := d.normalized()
	var y := Vector3.UP
	var z := x.cross(y).normalized()
	y = z.cross(x).normalized()
	var key := "box_%.2f_%.2f_%.2f" % [d.length(), size.y, size.x]
	if not _prim_cache.has(key):
		_prim_cache[key] = _box(Vector3(d.length(), size.y, size.x))
	var mi := MeshInstance3D.new()
	mi.mesh = _prim_cache[key]
	mi.material_override = m
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


## A window on a house: frame, glass, sill, maybe shutters and a window box (local, facing -z
## of `fb`, at `p`). The window quads are batched for the whole town.
static func _house_window(c: Dictionary, sr: RandomNumberGenerator, hn: Node3D, p: Vector3, fb: Basis, shutter: Material, flowers: bool,
		sc: Vector2 = Vector2.ONE) -> void:
	var w := hn.transform
	var b := w.basis * fb * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(sc.x, sc.y, 1.0))
	var n := (w.basis * fb * Vector3(0, 0, -1)).normalized()
	var wp := w * p
	var key: String = ["win_dark", "win_sky", "win_curtain", "win_lit", "win_dark", "win_curtain"][sr.randi() % 6]
	c["win_frame"].append(Transform3D(b, wp + n * 0.02))
	c[key].append(Transform3D(b, wp + n * 0.035))
	c["sill"].append(Transform3D(w.basis * fb * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(sc.x, 1.0, 1.0)), wp + Vector3(0, -0.92 * sc.y, 0) + n * 0.08))
	if shutter != null:
		for s in [-1.0, 1.0]:
			Art.mesh_box(hn, p + fb * Vector3(s * 1.0, 0, -0.06), Vector3(0.42, 1.55, 0.05), shutter, fb)
	if flowers:
		c["flower"].append(Transform3D(w.basis * fb * Basis(Vector3.UP, PI), wp + Vector3(0, -1.08, 0) + n * 0.2))


const FLOOR_H := 0.12    # how far up a house's floor (and its porch) is

## A porch, a doorstep or a floor that's a little way up: you walk (or drive) onto it from any side.
## A length of porch railing, its feet at 0.
static func _porch_rail(long: float) -> Node3D:
	var m := Node3D.new()
	var white := Art.flat(Color("#F4F1EA"), 0.6)
	Art.mesh_box(m, Vector3(0, 0.85, 0), Vector3(long, 0.08, 0.08), white)
	Art.mesh_box(m, Vector3(0, 0.15, 0), Vector3(long, 0.06, 0.06), white)
	for k in int(long / 0.18):
		Art.mesh_box(m, Vector3(-long * 0.5 + 0.09 + k * 0.18, 0.5, 0), Vector3(0.04, 0.7, 0.04), white)
	return m


static func _low_step(parent: Node3D, r: Rect2, h: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for q in [[r.grow(0.3), 0.0], [r, h]]:
		var e: Rect2 = q[0]
		for p in [e.position, Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)]:
			pts.append(Vector3(p.x, q[1], p.y))
	sh.points = pts
	cs.shape = sh
	body.add_child(cs)
	parent.add_child(body)


static func _proc_house(c: Dictionary, sr: RandomNumberGenerator, front: Vector3, into: float, number: int) -> Material:
	var root: Node3D = c["root"]
	var hn := Node3D.new()
	hn.name = "House_%d" % number
	var zin := Vector3(0, 0, into)
	hn.transform = Transform3D(Basis(Vector3.UP.cross(zin), Vector3.UP, zin), front)
	hn.set_meta("house", true)
	root.add_child(hn)
	var W := 8.0
	var D := 7.0
	var plan: String = ["one", "two", "two", "half", "one", "two"][sr.randi() % 6]
	var wh := 5.6 if plan == "two" else 3.0
	# walls: siding, brick or stucco (and now and then brick below, siding above)
	var roll := sr.randf()
	var wall: Material
	var upper: Material = null
	if roll < 0.5:
		wall = Art.surface("siding", 2.4, SIDING_TINTS[sr.randi() % SIDING_TINTS.size()])
	elif roll < 0.75:
		wall = Art.surface("brick", 2.0, LOFT_TINTS[sr.randi() % LOFT_TINTS.size()])
		if plan == "two" and sr.randf() < 0.5:
			upper = Art.surface("siding", 2.4, SIDING_TINTS[sr.randi() % SIDING_TINTS.size()])
	else:
		wall = Art.surface("stucco", 2.0, STUCCO_TINTS[sr.randi() % STUCCO_TINTS.size()])
	# the islands have their own ways: clapboard in the fishing village, stucco in the resort
	match c.get("town", ""):
		"cove":
			wall = Art.surface("siding", 2.4, SIDING_TINTS[sr.randi() % SIDING_TINTS.size()])
			upper = null
		"palm":
			wall = Art.surface("stucco", 2.0, STUCCO_TINTS[sr.randi() % STUCCO_TINTS.size()])
			upper = null
		"snow":
			# chalets: dark boards, whitewashed below if there's a floor above
			var boards := Art.surface("planks", 2.4, [Color(0.62, 0.44, 0.30), Color(0.74, 0.54, 0.36), Color(0.52, 0.38, 0.28), Color(0.80, 0.60, 0.42)][sr.randi() % 4])
			wall = boards if plan != "two" else Art.surface("stucco", 2.0, [Color(0.97, 0.96, 0.93), Color(0.96, 0.90, 0.80), Color(0.90, 0.93, 0.95)][sr.randi() % 3])
			upper = boards if plan == "two" else null
	var chalet: bool = c.get("town", "") == "snow"
	var trim: Material = c["trim"]
	if upper != null:
		_hull(hn, Vector3(0, 0, D * 0.5), Vector3(W, 3.0, D), wall, 3.0)
		Art.mesh_box(hn, Vector3(0, 3.0 + (wh - 3.0) * 0.5, D * 0.5), Vector3(W, wh - 3.0, D), upper, Basis(), 0.0).set_meta("upper", true)
		Art.mesh_box(hn, Vector3(0, 3.07, D * 0.5), Vector3(W + 0.1, 0.16, D + 0.1), trim)
	else:
		_hull(hn, Vector3(0, 0, D * 0.5), Vector3(W, wh, D), wall, 3.0)
	if not c.has("plinth"):
		c["plinth"] = Art.surface("concrete", 1.5, Color(0.62, 0.6, 0.58))
	Art.ring_box(hn, Vector3(0, 0.22, D * 0.5), Vector3(W + 0.12, 0.44, D + 0.12), 0.3, c["plinth"])
	# white corner boards (a piece for each floor)
	for sx in [-1.0, 1.0]:
		for sz in [0.0, 1.0]:
			for y in ([[0.4, wh - 0.18]] if wh < 4.0 else [[0.4, 3.0], [3.0, wh - 0.18]]):
				Art.mesh_box(hn, Vector3(sx * (W * 0.5 - 0.02), (y[0] + y[1]) * 0.5, sz * D + (0.02 if sz == 0.0 else -0.02)), Vector3(0.2, y[1] - y[0], 0.2), trim)
	# the roof
	var kind: String = ["gx", "gx", "gz", "hip", "hip", "gx"][sr.randi() % 6]
	if plan == "half":
		kind = "gx"
	var rise := (2.6 if plan == "half" else sr.randf_range(1.6, 2.4)) if kind != "gz" else sr.randf_range(2.2, 2.9)
	var ov := 0.45
	if chalet:
		kind = "gz" if plan != "half" else "gx"
		rise = 2.6 if plan == "half" else sr.randf_range(2.5, 3.1)
		ov = 0.85
	var geo := _roof_geo(kind, W, D, rise, ov)
	var roof_tint: Color = ROOF_TINTS[sr.randi() % ROOF_TINTS.size()]
	var rmi := MeshInstance3D.new()
	rmi.mesh = geo[0]
	rmi.material_override = _shingle_mat(roof_tint)
	rmi.position = Vector3(0, wh, 0)
	rmi.set_meta("roof", true)
	hn.add_child(rmi)
	c["last_roof"] = {"kind": kind, "rise": rise, "ov": ov, "wh": wh, "plan": plan, "m": rmi.material_override, "gable": upper if upper != null else wall, "snow": 0.0}
	var smi := MeshInstance3D.new()
	smi.mesh = geo[1]
	smi.material_override = Art.flat(Color("#EDE8DC"), 0.8)
	smi.position = Vector3(0, wh, 0)
	smi.set_meta("roof", true)
	hn.add_child(smi)
	if geo[2] != null:
		var gmi := MeshInstance3D.new()
		gmi.mesh = geo[2]
		gmi.material_override = upper if upper != null else wall
		gmi.position = Vector3(0, wh, 0)
		gmi.set_meta("roof", true)
		hn.add_child(gmi)
	if chalet:
		var deep := sr.randf_range(0.24, 0.42)
		c["last_roof"]["snow"] = deep
		_snowed(hn, kind, W, D, wh, rise, ov, deep)
		if plan == "two":
			_balcony(hn, sr, W)
	# fascia boards and gutters along the eaves
	var gutter := Art.flat(Color("#F4F1EA"), 0.5)
	for e in geo[3]:
		_edge_box(hn, (e[0] as Vector3) + Vector3(0, wh - 0.1, 0), (e[1] as Vector3) + Vector3(0, wh - 0.1, 0), Vector2(0.12, 0.2), gutter).set_meta("eave", true)
	var face := Basis()  # local windows face -z (the street)
	var shutter: Material = null
	if sr.randf() < 0.5:
		shutter = Art.flat(Color(SHUTTER_COLS[sr.randi() % SHUTTER_COLS.size()]), 0.6)
	var flowers := sr.randf() < 0.35
	# front: the door in the middle, a window each side, and the upper floor
	for x in [-2.6, 2.6]:
		_house_window(c, sr, hn, Vector3(x, 1.65, 0.0), face, shutter, flowers)
	if plan == "two":
		var ups: Array = [-2.6, 0.0, 2.6] if sr.randf() < 0.6 else [-1.8, 1.8]
		for x in ups:
			_house_window(c, sr, hn, Vector3(x, 4.35, 0.0), face, shutter, false)
	# the sides and the back
	for sx in [-1.0, 1.0]:
		var sb := Basis(Vector3.UP, -PI * 0.5 * sx)
		_house_window(c, sr, hn, Vector3(sx * W * 0.5, 1.65, D * 0.5), sb, null, false)
		if plan == "two":
			_house_window(c, sr, hn, Vector3(sx * W * 0.5, 4.35, D * 0.5), sb, null, false)
	var back := Basis(Vector3.UP, PI)
	for x in [-2.0, 2.0]:
		_house_window(c, sr, hn, Vector3(x, 1.65, D), back, null, false)
	# the door, its light and the house number
	var door := Art.flat(Color(DOOR_COLS[sr.randi() % DOOR_COLS.size()]), 0.5)
	_gap(Art.mesh_box(hn, Vector3(0, FLOOR_H + 1.09, -0.04), Vector3(1.0, 2.18, 0.08), door), "door", "flat")
	_shut(Art.mesh_box(hn, Vector3(0, FLOOR_H + 1.1, -0.02), Vector3(1.24, 2.32, 0.05), trim))
	_shut(Art.mesh_box(hn, Vector3(0.34, 1.16, -0.1), Vector3(0.06, 0.06, 0.06), Art.flat(Color("#D9B44A"), 0.3, 0.8)))
	Art.mesh_box(hn, Vector3(0, 2.5, -0.035), Vector3(0.9, 0.18, 0.04), Art.lamp(Color("#FFE7BF"), 0.45, Color("#7F97A6")))
	var lamp := Art.mesh_box(hn, Vector3(-0.85, 2.05, -0.12), Vector3(0.18, 0.3, 0.18), Art.lamp(Color("#FFE2A8"), 1.6))
	lamp.set_meta("keep", true)
	var num := Art.label(hn, Vector3(0.9, 2.05, -0.05), str(number), 40, Color("#1B1F3B"), false)
	num.rotation.y = PI
	num.outline_size = 0
	_fade(num, 40.0)
	# a porch (with steps, posts, rails and its own little roof), or just a stoop and a canopy
	var post := Art.flat(Color("#F4F1EA"), 0.6)
	var deck := Art.surface("wood", 2.0, Color(0.82, 0.72, 0.6))
	if sr.randf() < 0.6:
		var pw: float = [3.4, 5.0, W][sr.randi() % 3]
		var pd := 1.6
		var py := FLOOR_H
		Art.mesh_box(hn, Vector3(0, py * 0.5, -pd * 0.5), Vector3(pw, py, pd), deck)
		_low_step(hn, Rect2(-pw * 0.5, -pd, pw, pd + 0.5), py)
		var top := minf(wh, 3.0) - 0.25
		# (all of it stands on its own feet, not on the house: posts, rails and the roof they hold up go one by one)
		var way := hn.transform
		for s in [-1.0, 1.0]:
			_is(Art.solid(root, way * Vector3(s * (pw * 0.5 - 0.12), py + (top - py) * 0.5, -pd + 0.12), Vector3(0.14, top - py, 0.14), post, way.basis), "wood")
			if pw > 4.0:      # (a post each side of the way in, or just the end of the rail)
				_is(Art.solid(root, way * Vector3(s * 0.83, py + (top - py) * 0.5, -pd + 0.12), Vector3(0.14, top - py, 0.14), post, way.basis), "wood")
			else:
				_is(Art.solid(root, way * Vector3(s * 0.85, py + 0.5, -pd + 0.12), Vector3(0.12, 1.0, 0.12), post, way.basis), "wood")
			var rl := pw * 0.5 - 1.0
			_thing(c, "porch rail %d" % roundi(rl * 100.0), _porch_rail.bind(rl), way * Transform3D(Basis(), Vector3(s * (pw * 0.25 + 0.4), py, -pd + 0.12)),
				[[Vector3(0, 0.45, 0), Vector3(rl, 0.9, 0.09)]], "wood", ["burst", 2.2, 14.0, Vector3i(3, 1, 1)])
		var proof := Art.solid(root, way * Vector3(0, top + 0.12, -pd * 0.5 - 0.05), Vector3(pw + 0.3, 0.14, pd + 0.4), _shingle_mat(roof_tint), way.basis * Basis(Vector3.RIGHT, 0.12))
		_is(proof, "wood", ["fall", 2.0, 90.0] if pw < 4.0 else ["burst", 2.5, 60.0 + 12.0 * pw, Vector3i(3, 1, 1)])
		proof.set_meta("whole", true)
	else:
		Art.mesh_box(hn, Vector3(0, FLOOR_H * 0.5, -0.5), Vector3(1.9, FLOOR_H, 1.0), c["plinth"])
		_low_step(hn, Rect2(-0.95, -1.0, 1.9, 1.5), FLOOR_H)
		Art.mesh_box(hn, Vector3(0, 2.75, -0.45), Vector3(1.8, 0.12, 0.9), trim)
		for s in [-1.0, 1.0]:
			Art.mesh_box(hn, Vector3(s * 0.75, 2.62, -0.12), Vector3(0.1, 0.3, 0.3), trim)
	# dormers on a storey-and-a-half
	if plan == "half":
		var t := rise / (D * 0.5)
		var dg := _dormer_geo(t, 1.5, 1.3, 0.6, 0.15)
		for x in [-2.2, 2.2]:
			var zf := 0.6
			var yf := wh + zf * t
			var ytop := yf + 1.3
			var skins := [_shingle_mat(roof_tint), Art.flat(Color("#EDE8DC"), 0.8), upper if upper != null else wall]
			for k in 3:
				var dmi := MeshInstance3D.new()
				dmi.mesh = dg[k]
				dmi.material_override = skins[k]
				dmi.position = Vector3(x, yf, zf)
				dmi.set_meta("on_roof", true)
				if k == 2:
					dmi.set_meta("hull", dg[3])
				hn.add_child(dmi)
			_house_window(c, sr, hn, Vector3(x, yf + 0.68, zf), face, null, false, Vector2(0.68, 0.6))
	# a chimney
	if sr.randf() < 0.55:
		var cx: float = [-1.0, 1.0][sr.randi() % 2] * (W * 0.5 - 1.0)
		var ch := wh + rise + 0.9
		var brick := Art.surface("brick", 2.0, Color(0.86, 0.56, 0.46))
		# (a piece of it on every floor)
		for y in ([[0.0, wh], [wh, ch]] if wh < 4.0 else [[0.0, 3.0], [3.0, wh], [wh, ch]]):
			Art.mesh_box(hn, Vector3(cx, (y[0] + y[1]) * 0.5, D * 0.62), Vector3(0.8, y[1] - y[0], 0.8), brick, Basis(), 0.0).set_meta("on_roof", true)
		Art.mesh_box(hn, Vector3(cx, ch + 0.05, D * 0.62), Vector3(1.0, 0.12, 1.0), Art.flat(Color("#5B6169"), 0.7)).set_meta("on_roof", true)
	# downpipes at the front corners
	for sx in [-1.0, 1.0]:
		for y in ([[0.0, wh - 0.24]] if wh < 4.0 else [[0.0, 3.0], [3.0, wh - 0.24]]):
			Art.mesh_box(hn, Vector3(sx * (W * 0.5 + 0.08), (y[0] + y[1]) * 0.5, -0.08), Vector3(0.09, y[1] - y[0], 0.09), gutter)
	_fade(hn, 220.0)
	return wall


## The snow on a gabled roof: a thick blanket with a soft edge.
static func _snowed(hn: Node3D, kind: String, w: float, d: float, wh: float, rise: float, ov: float, thick: float) -> void:
	var along_z := kind == "gz"
	var half := (w if along_z else d) * 0.5
	var out := half + ov
	var slope := rise / half
	# its outline from eave to eave, underside first: [across, up]
	var low: Array = []
	var top: Array = []
	for k in 13:
		var x := lerpf(-out - 0.10, out + 0.10, k / 12.0)
		var y := rise - absf(x) * slope
		var edge := clampf((out + 0.10 - absf(x)) / 0.45, 0.0, 1.0)
		low.append(Vector2(x, y + 0.02 - 0.05 * (1.0 - edge)))
		top.append(Vector2(x, y + 0.02 + thick * (0.35 + 0.65 * sqrt(edge)) - (0.12 if k == 6 else 0.0)))
	var a := -ov - 0.10
	var b := (d if along_z else w) + ov + 0.10
	if not along_z:
		a -= w * 0.5
		b -= w * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(q: Vector2, u: float) -> Vector3:
		return Vector3(q.x, q.y, u) if along_z else Vector3(u, q.y, q.x + d * 0.5)
	var quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
		for p in ([p0, p1, p2, p0, p2, p3] if along_z else [p0, p2, p1, p0, p3, p2]):
			st.add_vertex(p)
	st.set_smooth_group(0)
	for k in 12:
		quad.call(at.call(top[k], a), at.call(top[k + 1], a), at.call(top[k + 1], b), at.call(top[k], b))
	st.set_smooth_group(1)
	for k in 12:
		quad.call(at.call(low[k + 1], a), at.call(low[k], a), at.call(low[k], b), at.call(low[k + 1], b))
		quad.call(at.call(low[k], a), at.call(low[k + 1], a), at.call(top[k + 1], a), at.call(top[k], a))
		quad.call(at.call(low[k + 1], b), at.call(low[k], b), at.call(top[k], b), at.call(top[k + 1], b))
	for e in [0, 12]:
		if e == 0:
			quad.call(at.call(low[e], a), at.call(top[e], a), at.call(top[e], b), at.call(low[e], b))
		else:
			quad.call(at.call(top[e], a), at.call(low[e], a), at.call(low[e], b), at.call(top[e], b))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Art.surface("snow", 5.0)
	mi.position = Vector3(0, wh + 0.03, 0)
	mi.set_meta("roof", true)
	hn.add_child(mi)


## A chalet's balcony, all along the front, with flowers that must be plastic up here.
static func _balcony(hn: Node3D, sr: RandomNumberGenerator, w: float) -> void:
	var wood := Art.surface("planks", 2.4, Color(0.56, 0.40, 0.28))
	var y := 2.98
	Art.mesh_box(hn, Vector3(0, y, -0.62), Vector3(w + 0.3, 0.16, 1.24), wood)
	Art.mesh_box(hn, Vector3(0, y + 1.0, -1.18), Vector3(w + 0.3, 0.10, 0.12), wood)
	var n := int(w / 0.36)
	for k in n + 1:
		Art.mesh_box(hn, Vector3(-w * 0.5 + k * w / n, y + 0.52, -1.18), Vector3(0.17, 0.88, 0.035), wood)
	for x in [-w * 0.5 - 0.1, 0.0, w * 0.5 + 0.1]:
		Art.mesh_box(hn, Vector3(x, y - 0.28, -0.42), Vector3(0.14, 0.14, 0.95), wood, Basis(Vector3.RIGHT, -0.55))
		Art.mesh_box(hn, Vector3(x, y + 0.5, -1.18), Vector3(0.13, 1.1, 0.13), wood)
	var bloom := Art.flat(Color(["#E63946", "#F26CA7", "#FFFFFF"][sr.randi() % 3]), 0.8)
	var green := Art.flat(Color("#4E8A3F"), 0.9)
	for x in [-w * 0.27, w * 0.27]:
		Art.mesh_box(hn, Vector3(x, y + 0.94, -1.34), Vector3(w * 0.36, 0.2, 0.2), wood)
		Art.mesh_box(hn, Vector3(x, y + 1.08, -1.34), Vector3(w * 0.35, 0.12, 0.24), green)
		for k in 7:
			Art.mesh_box(hn, Vector3(x + (k - 3) * w * 0.05, y + 1.16 + 0.03 * (k % 2), -1.36 + 0.05 * (k % 3)), Vector3(0.13, 0.12, 0.13), bloom)
	Art.mesh_box(hn, Vector3(0, y + 1.08, -1.18), Vector3(w + 0.28, 0.07, 0.14), Art.surface("snow", 5.0))


static func _park(c: Dictionary, r: Rect2, big: bool) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var inner := r.grow(-SW)
	var ctr := inner.get_center()
	# mowing stripes
	for k in int(inner.size.x / 4.0):
		if k % 2 == 0:
			_flat(c, Rect2(inner.position.x + k * 4.0, inner.position.y, 4.0, inner.size.y), 0.016, c["grass_dark"])
	# paths: a cross through the middle
	_flat(c, Rect2(inner.position.x, ctr.y - 1.6, inner.size.x, 3.2), 0.022, c["paving"])
	_flat(c, Rect2(ctr.x - 1.6, inner.position.y, 3.2, inner.size.y), 0.022, c["paving"])
	if big:
		var fountain := _prop(c, "fountain", _v(ctr), 0.0, Vector3.ZERO, 200.0)
		# the fish spits, and four little jets ring the basin (they're the fountain's own, so they
		# stop when it's smashed and the broken pipes take over)
		Fx.jet(fountain, Vector3(0, 2.3, -0.75), Vector3(0, 0.9, -1), 3.4, 60)
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			Fx.jet(fountain, Vector3(0, 0.62, 0) + d * 2.4, Vector3(0, 2.0, 0) - d * 0.5, 3.6, 30)
		var fb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 3.0
		cyl.height = 1.2
		cs.shape = cyl
		fb.position = _v(ctr, 0.6)
		fb.add_child(cs)
		root.add_child(fb)
		# the basin goes with the rest of it (or a smashed fountain would leave an invisible wall)
		Smash.add_collider(fountain, fb)
		_junk(c, Transform3D(), "sign_park", ctr.x + 3.4, ctr.y - 7.4, Vector3(0, 0, -1), 160.0)
		_statue(c, _v(ctr + Vector2(13.0, -13.0)))
		for k in 3:
			_flock(c, _v(ctr + Vector2(rng.randf_range(-6, 6), rng.randf_range(4.0, 7.0))))
	else:
		# a duck pond (no ducks, they moved too)
		var pond := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 64
		cm.rings = 1
		cm.top_radius = 7.0
		cm.bottom_radius = 7.0
		cm.height = 0.02
		pond.mesh = cm
		pond.scale = Vector3(1.0, 1.0, 0.6)
		pond.material_override = Art.flat(Color("#5AB3E6"), 0.05, 0.1)
		pond.position = _v(ctr + Vector2(10, 10), 0.03)
		root.add_child(pond)
		_flock(c, _v(ctr + Vector2(-8, -8)))
	# trees around the edge, benches along the paths
	var ring := inner.grow(-3.0)
	for k in 7:
		for side in 4:
			var tt := (k + 0.5) / 7.0
			var p: Vector2
			match side:
				0: p = Vector2(ring.position.x + ring.size.x * tt, ring.position.y)
				1: p = Vector2(ring.position.x + ring.size.x * tt, ring.end.y)
				2: p = Vector2(ring.position.x, ring.position.y + ring.size.y * tt)
				_: p = Vector2(ring.end.x, ring.position.y + ring.size.y * tt)
			if absf(p.x - ctr.x) < 3.0 or absf(p.y - ctr.y) < 3.0:
				continue
			_prop(c, "tree", _v(p), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 140.0)
	# flower beds along the paths and round bushes
	var bed_cols := [Color("#FF6B9A"), Color("#FFD23F"), Color("#B388FF"), Color("#FF7A1A"), Color("#FFFFFF")]
	for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var bc: Vector2 = ctr + q * 6.5
		Art.mesh_box(root, _v(bc, 0.10), Vector3(4.0, 0.20, 4.0), Art.surface("dirt", 4.0, Color(0.62, 0.52, 0.46)))
		Art.ring_box(root, _v(bc, 0.11), Vector3(4.16, 0.24, 4.16), 0.14, c["curb"])
		_low_step(root, Rect2(bc - Vector2(2.08, 2.08), Vector2(4.16, 4.16)), 0.22)
		c["no_grass"].append(Rect2(bc - Vector2(2.2, 2.2), Vector2(4.4, 4.4)))
		# (a flowering bush in the middle, wild flowers all round it)
		c["planted"].append([&"bloom_a" if q.x > 0.0 else &"berry_a", _v(bc, 0.18), q.angle(), 0.72, Color(1, 1, 1)])
		for k in 14:
			var which := rng.randi() % bed_cols.size()
			var fp := Vector2(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.7, 1.7))
			for turn in [0.0, PI * 0.5, PI]:
				var p2 := fp.rotated(turn)
				if p2.length() > 0.55:
					c["planted"].append([&"daisy_a" if (which + int(turn)) % 2 == 0 else &"poppy_a", _v(bc + p2 * 0.98, 0.18), turn + k, 0.62 + 0.06 * (k % 5), Color(1, 1, 1)])
	for k in 10:
		var bp := inner.position + Vector2(rng.randf_range(3, inner.size.x - 3), rng.randf_range(3, inner.size.y - 3))
		if absf(bp.x - ctr.x) < 4.0 or absf(bp.y - ctr.y) < 4.0 or bp.distance_to(ctr) < 9.0:
			continue
		var round_ := rng.randf_range(0.6, 1.1)
		c["planted"].append([[&"bush_a", &"bloom_a", &"bush_a", &"berry_a"][k % 4], _v(bp), bp.x * 1.7 + bp.y, round_ * 1.02, Color(0.94, 1.0, 0.92)])
	for s in [-1.0, 1.0]:
		_prop(c, "bench", _v(ctr + Vector2(s * 9.0, -2.4)), 0.0, Vector3(1.7, 0.48, 0.55), 70.0)
		_prop(c, "bench", _v(ctr + Vector2(-2.4, s * 9.0)), PI / 2, Vector3(1.7, 0.48, 0.55), 70.0)
		_prop(c, "trash_can", _v(ctr + Vector2(s * 11.0, -2.4)), 0.0, Vector3(0.6, 0.96, 0.6), 60.0)


## "The Unknown Mover": a bronze mover forever carrying a bronze box.
static func _statue(c: Dictionary, p: Vector3) -> void:
	var root: Node3D = c["root"]
	var stone := Art.flat(Color("#C9C2B2"), 0.8)
	var bronze := Art.flat(Color("#9C7A3C"), 0.35, 0.8)
	Art.solid(root, p + Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 2.2), stone)
	var m := Folk.make("mover", 0)
	m.position = p + Vector3(0, 1.5, 0)
	m.scale = Vector3.ONE * 1.25
	m.rotation.y = PI * 0.75
	root.add_child(m)
	m.act("carry")
	m.nod = 0.25
	m._apply(1.0, true)
	m.still = true
	m.mine = true
	m.mi.material_override = bronze
	Art.mesh_box(root, p + Vector3(0, 1.5 + 1.25 * 1.10, 0) + Basis(Vector3.UP, PI * 0.75) * Vector3(0, 0, -0.66), Vector3(0.56, 0.46, 0.5), bronze, Basis(Vector3.UP, PI * 0.75))
	var plaque := Art.label(root, p + Vector3(0, 0.85, 1.13), "THE UNKNOWN MOVER\nHe pivoted.\n1987 - 1987", 22, Color("#3A2A10"), false)
	plaque.outline_size = 0
	Art.mesh_box(root, p + Vector3(0, 0.85, 1.11), Vector3(1.3, 0.45, 0.02), Art.flat(Color("#D9B15C"), 0.3, 0.8))


# ------------------------------------------------------------------ street furniture

static func _street_furniture(c: Dictionary, r: Rect2, kind: String) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var root: Node3D = c["root"]
	for side in 4:
		var n: Vector3
		var a: Vector3
		var t: Vector3
		var length: float
		match side:
			0:
				n = Vector3(0, 0, -1); a = Vector3(r.position.x, 0, r.position.y); t = Vector3(1, 0, 0); length = r.size.x
			1:
				n = Vector3(0, 0, 1); a = Vector3(r.position.x, 0, r.end.y); t = Vector3(1, 0, 0); length = r.size.x
			2:
				n = Vector3(-1, 0, 0); a = Vector3(r.position.x, 0, r.position.y); t = Vector3(0, 0, 1); length = r.size.y
			_:
				n = Vector3(1, 0, 0); a = Vector3(r.end.x, 0, r.position.y); t = Vector3(0, 0, 1); length = r.size.y
		var curb := a - n * 0.75  # furniture zone, just inside the curb
		# lamps every 17 m, trees in between
		var s := 6.0
		var lamp := true
		while s < length - 5.0:
			var p := curb + t * s
			if _free_spot(c, p):
				if lamp:
					_prop(c, "street_lamp", p, _yaw_model(n), Vector3(0.22, 4.6, 0.22), 160.0)
				elif kind != "park" and rng.randf() < 0.8:
					_prop(c, "tree", p - n * 0.2, rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 130.0)
			lamp = not lamp
			s += 8.5
		# small stuff
		s = 4.0
		while s < length - 4.0:
			var p := curb + t * (s + 4.25)
			s += rng.randf_range(5.0, 11.0)
			if not _free_spot(c, p) or rng.randf() < 0.35:
				continue
			var roll := rng.randi() % 9
			var face := _yaw_model(n)
			match roll:
				0: _prop(c, "hydrant", p, face, Vector3(0.32, 0.76, 0.32), 60.0)
				1: _prop(c, "mailbox_blue", p, face, Vector3(0.5, 1.2, 0.5), 60.0)
				2: _prop(c, "trash_can", p, face, Vector3(0.6, 0.96, 0.6), 60.0)
				3: _prop(c, "news_box", p, face + PI, Vector3(0.55, 1.0, 0.45), 60.0)
				4: _prop(c, "bicycle", p - n * 0.3, _yaw_model(t), Vector3(0.2, 1.0, 1.4), 50.0)
				5: _prop(c, "bench", p - n * 0.9, _yaw_model(n), Vector3(1.7, 0.48, 0.55), 70.0)
				6: _flock(c, p - n * 1.2)
				7:
					if kind == "city":
						_prop(c, "bus_stop", p - n * 1.1, _yaw_model(n), Vector3(3.2, 2.6, 0.2), 120.0)
						s += 4.0
				_: _prop(c, "trash_bags", p - n * 1.5, rng.randf() * TAU, Vector3(0.9, 0.5, 0.8), 50.0)
		# parked cars along the curb (on the road)
		if kind != "higgins" or side != 1:
			var cs := 9.0
			while cs < length - 9.0:
				var cp := a + n * 1.35 + t * cs
				cs += rng.randf_range(7.0, 22.0)
				if not _free_spot(c, cp) or rng.randf() < 0.45:
					continue
				Cars.parked(c["root"], Cars.pick(rng), Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), cp, _yaw_model(t if rng.randf() < 0.5 else -t) + rng.randf_range(-0.04, 0.04))
		# a dumpster in the alley-ish spots of city blocks
		if kind == "city" and rng.randf() < 0.3:
			var dp := a - n * 1.6 + t * (length - 3.0)
			if _free_spot(c, dp):
				_prop(c, "dumpster", dp, _yaw_model(n), Vector3(2.0, 1.4, 1.2), 80.0)


# ------------------------------------------------------------------ outskirts, route, pickup

static func _outskirts(c: Dictionary) -> void:
	# The skyline ring used to stand round the first town. It's still dealt out from the main
	# random stream, into a node that's thrown away, so that stream - and the pickup, traffic and
	# people that come from it later - stays exactly as it was.
	var root: Node3D = c["root"]
	var sizes := {}
	for k in c:
		if c[k] is Array:
			sizes[k] = (c[k] as Array).size()
	var scratch := Node3D.new()
	c["root"] = scratch
	_skyline_ring(c, ROAD_X[OLD_ROADS - 1], ROAD_Z[OLD_ROADS - 1])
	c["root"] = root
	scratch.free()
	for k in sizes:
		(c[k] as Array).resize(sizes[k])
	# (the town used to have a ring of skyline buildings round it: now it's the waterfront)
	var rng: RandomNumberGenerator = c["rng"]
	# islands on the horizon, all round
	var ctr := Vector2((ROAD_X[0] + ROAD_X[ROAD_X.size() - 1]) * 0.5, (ROAD_Z[0] + ROAD_Z[ROAD_Z.size() - 1]) * 0.5)
	var grow: float = (ROAD_X[ROAD_X.size() - 1] - ROAD_X[0] + 50.0) / (ROAD_X[OLD_ROADS - 1] - ROAD_X[0] + 50.0)
	var spots: Array = []
	for k in 22:
		var ang := k / 22.0 * TAU + rng.randf_range(-0.05, 0.05)
		var dist := rng.randf_range(340.0, 400.0) * grow * 5.6         # (past the end of the country in the west)
		spots.append([ang, dist, rng.randf_range(90.0, 130.0) * grow * 2.6, Vector3(cos(ang) * dist + ctr.x, Islands.SEA_Y, sin(ang) * dist + ctr.y)])
	_far_islands(root, spots)


## Islands you never get to: hills with bays and ridges, a rim of sand, woods and bare rock on
## the high ones. Four shapes, turned and stretched. `spots`: [angle, distance, radius, where].
static func _far_islands(root: Node3D, spots: Array) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 909
	var noises: Array = []
	var where: Array = [[], [], [], []]
	for s in 4:
		var n := FastNoiseLite.new()
		n.seed = 31 + s * 7
		n.frequency = 0.9
		n.fractal_octaves = 3
		noises.append(n)
	var woods: Array = []
	for i in spots.size():
		var rad: float = spots[i][2]
		var s := i % 4
		# (longer along the horizon than towards you, and no two next to each other as high)
		var size := Vector3(rad * own.randf_range(0.75, 1.0), rad * [0.62, 0.3, 0.46, 0.24][s] * own.randf_range(0.85, 1.15), rad * own.randf_range(0.8, 1.05))
		var xf := Transform3D(Basis(Vector3.UP, -float(spots[i][0]) + own.randf_range(-0.3, 0.3)) * Basis.from_scale(size), spots[i][3])
		where[s].append(xf)
		for t in 85:
			var u := sqrt(own.randf()) * 0.88
			var a := own.randf() * TAU
			var h := _far_height(noises[s], u, a)
			if h < 0.05 or h > 0.7 or (noises[s] as FastNoiseLite).get_noise_2d(cos(a) * u * 3.0 + 9.0, sin(a) * u * 3.0) < -0.12:
				continue
			var r := own.randf_range(7.0, 15.0)
			var p: Vector3 = xf * Vector3(cos(a) * u, h, sin(a) * u)
			woods.append([Transform3D(Basis.from_scale(Vector3(r, r * 0.8, r)), p + Vector3(0, r * 0.25, 0)),
				Color("#4C8A49").lerp(Color("#86B765"), own.randf())])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	for s in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _far_mesh(noises[s])
		mm.instance_count = where[s].size()
		for k in where[s].size():
			mm.set_instance_transform(k, where[s][k])
		_far_mm(root, mm, m)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6      # (a thousand of them, none nearer than a kilometre)
	ball.rings = 2
	var wm := MultiMesh.new()
	wm.transform_format = MultiMesh.TRANSFORM_3D
	wm.use_colors = true
	wm.mesh = ball
	wm.instance_count = woods.size()
	for k in woods.size():
		wm.set_instance_transform(k, woods[k][0])
		wm.set_instance_color(k, woods[k][1])
	_far_mm(root, wm, m)


static func _far_mm(root: Node3D, mm: MultiMesh, m: Material) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.name = "FarIslands"
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## How high a far island (1 across from the middle, 1 high) is at `u` of the way to its shore.
static func _far_height(n: FastNoiseLite, u: float, a: float) -> float:
	if u > 0.9:
		return lerpf(0.02, -0.06, (u - 0.9) * 10.0)
	var x := cos(a) * u
	var z := sin(a) * u
	var ridge := 1.0 - absf(n.get_noise_2d(x * 1.6, z * 1.6)) * 1.7
	var dome := pow(1.0 - pow(u / 0.9, 2.0), 1.15)
	return 0.02 + dome * (0.42 + 0.58 * ridge) * (1.0 + 0.25 * n.get_noise_2d(x * 5.0 + 40.0, z * 5.0))


static func _far_mesh(n: FastNoiseLite) -> ArrayMesh:
	var rings := 18
	var segs := 60
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings + 1:
		var u := float(j) / rings
		for i in segs:
			var a := TAU * i / segs
			var h := _far_height(n, u, a)
			# bays and headlands
			var coast := 1.0 + 0.3 * n.get_noise_2d(cos(a) * 1.3 + 20.0, sin(a) * 1.3) * u
			var tone := n.get_noise_2d(cos(a) * u * 4.0, sin(a) * u * 4.0 + 70.0)
			var col := Color("#7DB266").lerp(Color("#5C9650"), clampf(0.5 + tone * 1.6, 0.0, 1.0))
			if h > 0.62 + tone * 0.2:
				col = Color("#A7A698").lerp(Color("#8F8D84"), clampf(0.5 + tone, 0.0, 1.0))
			if u >= 0.86:
				col = Color("#E9D9AE")
			st.set_color(col)
			st.add_vertex(Vector3(cos(a) * u * coast, h, sin(a) * u * coast))
	for j in rings:
		for i in segs:
			var i2 := (i + 1) % segs
			var p := j * segs + i
			var q := j * segs + i2
			for v in [p, p + segs, q, q, p + segs, q + segs]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## A ring of buildings facing in, just past the outer roads, so the city looks like it keeps going.
static func _skyline_ring(c: Dictionary, x_last: float, z_last: float) -> void:
	var ex0: float = ROAD_X[0] - HW - SW
	var ex1: float = x_last + HW + SW
	var ez0: float = ROAD_Z[0] - HW - SW
	var ez1: float = z_last + HW + SW
	var d := 16.0
	_skyline_row(c, Vector2(ex0 - d, ez0 - d), Vector2(1, 0), ex1 - ex0 + 2 * d, d, Vector3(0, 0, 1))
	_skyline_row(c, Vector2(ex0 - d, ez1), Vector2(1, 0), ex1 - ex0 + 2 * d, d, Vector3(0, 0, -1))
	_skyline_row(c, Vector2(ex0 - d, ez0), Vector2(0, 1), ez1 - ez0, d, Vector3(1, 0, 0))
	_skyline_row(c, Vector2(ex1, ez0), Vector2(0, 1), ez1 - ez0, d, Vector3(-1, 0, 0))


static func _skyline_row(c: Dictionary, start: Vector2, dir: Vector2, length: float, depth: float, n: Vector3) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var root: Node3D = c["root"]
	var walls: Array = c["walls"]
	var s := 0.0
	while s < length - 0.5:
		var w := minf(rng.randf_range(10.0, 22.0), length - s)
		var lo := start + dir * s
		var size := Vector2(w, depth) if dir.x != 0 else Vector2(depth, w)
		var rect := Rect2(lo, size)
		var h := rng.randf_range(12.0, 34.0)
		Art.block(root, _v(rect.position), _v(rect.end, h), walls[rng.randi() % walls.size()])
		_roof(c, rect, h)
		var f := _facade_base(rect, n)
		var t := Vector3(-n.z, 0, n.x)
		var width := absf(Vector3(rect.size.x, 0, rect.size.y).dot(t))
		_windows(c, f, t, n, width, h, 1.8, false)
		s += w


static func _speed_bump(c: Dictionary, p: Vector3, along_x: bool) -> void:
	var root: Node3D = c["root"]
	var size := Vector3(0.9, 0.16, 2 * HW - 0.4) if along_x else Vector3(2 * HW - 0.4, 0.16, 0.9)
	var sb := Art.solid(root, p, size, c["yellow"])
	sb.name = "SpeedBump"
	var stripes := 6
	for k in stripes:
		var off := (-0.5 + (k + 0.5) / stripes) * (2 * HW - 1.0)
		var sp := p + (Vector3(0, 0.075, off) if along_x else Vector3(off, 0.075, 0))
		Art.mesh_box(root, sp, Vector3(0.92, 0.02, 0.8) if along_x else Vector3(0.8, 0.02, 0.92), c["dark"])
	# "SLOW" painted before it, both directions
	for s in [-1.0, 1.0]:
		var lp := p + (Vector3(s * 5.0, 0.012, s * HW * 0.5) if along_x else Vector3(-s * HW * 0.5, 0.012, s * 5.0))
		var l := Art.label(root, lp, "SLOW", 220, Color("#F2EEE3"), false)
		l.outline_size = 0
		l.rotation = Vector3(-PI / 2, (PI / 2 if s > 0 else -PI / 2) if along_x else (0.0 if s > 0 else PI), 0)
		_fade(l, 80.0)


static func _route_details(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	# speed bumps on the way from Maple Ln to Higgins St
	for b in BUMPS:
		_speed_bump(c, b[0], b[1])
	# road works on Higgins St (westbound lane), with nobody working
	var zc: float = ROAD_Z[2] - 3.0
	for k in 5:
		_prop(c, "barrier", Vector3(-31.0 + k * 2.1, 0, zc + 2.6), 0.0, Vector3(2.0, 1.1, 0.4), 80.0)
	_prop(c, "barrier", Vector3(-32.0, 0, zc + 0.5), PI / 2, Vector3(2.0, 1.1, 0.4), 80.0)
	_prop(c, "dumpster", Vector3(-24.0, 0, zc - 1.4), 0.1, Vector3(2.0, 1.4, 1.2), 80.0)
	for k in 7:
		var ang := k / 7.0 * TAU
		_prop(c, "cone", Vector3(-26.0 + cos(ang) * 2.2, 0, zc + sin(ang) * 1.8), 0.0, Vector3(0.36, 0.72, 0.36), 60.0)
	var hole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 40
	cm.rings = 1
	cm.top_radius = 1.4
	cm.bottom_radius = 1.4
	cm.height = 0.01
	hole.mesh = cm
	hole.material_override = Art.flat(Color("#5A4A3A"), 1.0)
	hole.position = Vector3(-26.0, 0.008, zc)
	root.add_child(hole)
	# the near end is shut off too: a barrier and the board, facing the traffic
	_prop(c, "barrier", Vector3(-21.4, 0, zc - 1.6), PI / 2, Vector3(2.0, 1.1, 0.4), 80.0)
	_junk(c, Transform3D(), "sign_works", -21.2, zc + 0.9, Vector3(1, 0, 0), 160.0)
	# a few potholes on the way
	for p in [Vector2(-120.0, 75.5), Vector2(-37.0, 30.0), Vector2(-44.0, 7.2)]:
		c["potholes"].append(p)
	c["road_words"].append(["BUS", Vector2(-22.6, 1.45)])      # (level.gd has the stop)


## Mrs. Higgins' old house: the furniture waits on the lawn, the truck at the curb.
static func _pickup(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var p := PICKUP
	# a path to the porch, the lawn is trampled into a "yard sale" spot
	_flat(c, Rect2(p.x - 0.7, p.z - 9.0, 1.4, 7.2), 0.02, c["paving"])
	_flat(c, Rect2(p.x - 5.0, p.z - 8.6, 8.4, 5.8), 0.018, Art.surface("grass", 3.0, Color(0.85, 0.8, 0.6)))
	# SOLD sign
	Art.solid(root, p + Vector3(4.2, 0.8, -7.6), Vector3(0.08, 1.6, 0.08), Art.flat(Color("#FFFDF4"), 0.6))
	Art.mesh_box(root, p + Vector3(4.2, 1.45, -7.6), Vector3(1.4, 0.8, 0.05), Art.flat(Color("#E63946"), 0.5))
	var sold := Art.label(root, p + Vector3(4.2, 1.45, -7.63), "SOLD!\n(finally)", 40, Color("#FFF6E5"), false)
	sold.rotation.y = PI
	var mb := _prop(c, "mailbox_blue", p + Vector3(-2.2, 0, -8.0), 0.0, Vector3.ZERO, 60.0)
	Art.solid(root, p + Vector3(-2.2, 0.5, -8.0), Vector3(0.4, 1.0, 0.4), null, Basis(), false)
	mb.scale = Vector3(0.8, 0.8, 0.8)
	var nm := Art.label(root, p + Vector3(-2.2, 1.25, -8.25), "HIGGINS\n1 Maple Ln", 22, Color("#FFF6E5"), false)
	nm.rotation.y = PI
	# boxes she's keeping on the porch (not ours) + a banner
	for k in 3:
		var bx := Art.model("box")
		bx.position = p + Vector3(-1.2 + k * 0.5, 0.3 + (0.42 if k == 1 else 0.0), -0.9)
		bx.rotation.y = k * 0.4
		root.add_child(bx)
	Art.mesh_box(root, p + Vector3(0, 3.24, -1.93), Vector3(3.0, 0.72, 0.012), Art.flat(Color("#FFF6E5"), 0.95))
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, p + Vector3(s * 1.5, 3.2, -1.92), Vector3(0.05, 0.9, 0.05), Art.flat(Color("#8C5A3C"), 0.8))
	var banner := Art.label(root, p + Vector3(0, 3.24, -1.945), "GOODBYE, HOUSE!\nHELLO, STAIRS!", 46, Color("#D7263D"), false)
	banner.rotation.y = PI
	banner.outline_size = 0
	# a yard-sale table nobody bought anything from
	Art.solid(root, p + Vector3(-4.8, 0.4, -4.6), Vector3(1.6, 0.06, 0.8), Art.flat(Color("#B98A57"), 0.7))
	for lx in [-0.7, 0.7]:
		for lz in [-0.3, 0.3]:
			Art.mesh_box(root, p + Vector3(-4.8 + lx, 0.19, -4.6 + lz), Vector3(0.05, 0.38, 0.05), c["dark"])
	_junk(c, Transform3D(), "sign_yard", p.x - 4.8, p.z - 5.5, Vector3(0, 0, -1), 80.0)
	# neighbours watching
	_flock(c, p + Vector3(6.0, 0, -10.6))


## Glowing beams over the pickup and the drop-off, plus floating labels the HUD can't miss.
static func _markers(_c: Dictionary) -> void:
	pass  # the world puts up the PICKUP / DROP-OFF beacons for the current job (make_marker)


## A tall light beam with a floating label: where to pick up, where to drop off.
## A thin column of light over where the job's stuff is / goes (no floating text: the HUD's
## arrow says where to go). The HUD hides it once you're there.
static func make_marker(root: Node3D, pos: Vector3, colr: Color, _text: String = "") -> Array:
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 24
	cm.rings = 1
	cm.top_radius = 0.55
	cm.bottom_radius = 0.55
	cm.height = 70.0
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(colr.r, colr.g, colr.b, 0.24)
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = pos + Vector3(0, 35.0, 0)
	root.add_child(beam)
	return [beam]


# ------------------------------------------------------------------ pigeons

static func _flock(c: Dictionary, p: Vector3) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var f := Flock.new()
	f.position = p
	c["root"].add_child(f)
	for k in rng.randi_range(3, 6):
		var b := Art.prop("pigeon")
		b.position = Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
		b.rotation.y = rng.randf() * TAU
		f.add_child(b)
		f.birds.append(b)
		f.home.append(b.transform)
	_fade(f, 45.0)


## Now and then: the pigeons near `eye` start pecking again.
static func wake_flocks(tree: SceneTree, eye: Vector3) -> void:
	for f in tree.get_nodes_in_group("flocks"):
		if not f.is_processing() and (f as Node3D).global_position.distance_squared_to(eye) < 3000.0:
			f.set_process(true)


## A few pigeons that peck around and burst into the air when someone walks up.
class Flock extends Node3D:
	var birds: Array = []
	var home: Array = []
	var fly := -1.0
	var _t := 0.0
	var _dirs: Array = []

	var _scared := false

	func _ready() -> void:
		add_to_group("flocks")

	## A honk (or a crash) nearby sends them flapping.
	func scare_from(pos: Vector3) -> void:
		if fly < 0.0 and global_position.distance_to(pos) < 22.0:
			_scared = true
			set_process(true)

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var dist := cam.global_position.distance_to(global_position)
		if dist > 60.0 and fly < 0.0 and not _scared:
			set_process(false)       # (till somebody comes by: wake)
			return
		_t += delta
		if fly < 0.0:
			for i in birds.size():
				var b: Node3D = birds[i]
				b.rotation.x = maxf(0.0, sin(_t * 3.0 + i * 1.7)) * 0.5  # pecking
			if dist < 4.0 or _scared:
				_scared = false
				fly = 0.0
				var sfx = get_tree().get_first_node_in_group("sfx")
				if sfx != null:
					sfx.play_at("whoosh", global_position + Vector3(0, 0.5, 0), -4.0, 1.6)
				_dirs.clear()
				for i in birds.size():
					_dirs.append(Vector3(randf_range(-1, 1), randf_range(1.2, 2.0), randf_range(-1, 1)).normalized())
		else:
			fly += delta
			for i in birds.size():
				var b: Node3D = birds[i]
				b.position += _dirs[i] * delta * (6.0 + i)
				b.rotation.x = -0.4
				b.rotation.z = sin(_t * 30.0 + i) * 0.5  # flap flap
			if fly > 12.0 and dist > 14.0:
				fly = -1.0
				for i in birds.size():
					birds[i].transform = home[i]


# ------------------------------------------------------------------ newer districts

## Which edge of the block each district opens onto (0 north, 1 south, 2 west, 3 east).
const DISTRICT_SIDE := {"works": 2, "market": 2, "gas": 0, "storage": 0, "school": 0}


## A block's own frame for one of its edges: origin on the curb line in the middle of that
## edge, x along the edge, z pointing into the block (so the block is x -26..26, z 0..52).
static func _frame(r: Rect2, side: int) -> Transform3D:
	var o: Vector3
	var zin: Vector3
	match side:
		0:
			o = Vector3(r.get_center().x, 0, r.position.y); zin = Vector3(0, 0, 1)
		1:
			o = Vector3(r.get_center().x, 0, r.end.y); zin = Vector3(0, 0, -1)
		2:
			o = Vector3(r.position.x, 0, r.get_center().y); zin = Vector3(1, 0, 0)
		_:
			o = Vector3(r.end.x, 0, r.get_center().y); zin = Vector3(-1, 0, 0)
	return Transform3D(Basis(Vector3.UP.cross(zin), Vector3.UP, zin), o)


static func _lp(f: Transform3D, x: float, z: float, y: float = 0.0) -> Vector3:
	return f * Vector3(x, y, z)


## World footprint of a local rectangle.
static func _lrect(f: Transform3D, x0: float, z0: float, x1: float, z1: float) -> Rect2:
	var a := f * Vector3(x0, 0, z0)
	var b := f * Vector3(x1, 0, z1)
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z))


## A box in the block's frame (centre and size in local axes), solid or just a mesh.
static func _lbox(c: Dictionary, f: Transform3D, ctr: Vector3, size: Vector3, m: Material, solid: bool = true) -> Node3D:
	if solid:
		return Art.solid(c["root"], f * ctr, size, m, f.basis)
	return Art.mesh_box(c["root"], f * ctr, size, m, f.basis)


## A sign or label facing local direction `d` (default: toward the street).
static func _llabel(c: Dictionary, f: Transform3D, ctr: Vector3, text: String, size: int, col: Color, d: Vector3 = Vector3(0, 0, -1),
		px: float = 0.005, fade: float = 90.0) -> Label3D:
	var l := Art.label(c["root"], f * ctr, text, size, col, false)
	l.rotation.y = _yaw_face(f.basis * d)
	l.pixel_size = px
	l.outline_size = int(size / 8.0)
	_fade(l, fade)
	return l


## A model standing at a local spot, its front toward local direction d.
static func _lprop(c: Dictionary, f: Transform3D, model: String, x: float, z: float, d: Vector3, collider: Vector3 = Vector3.ZERO,
		fade: float = 110.0) -> Node3D:
	return _prop(c, model, f * Vector3(x, 0, z), _yaw_model(f.basis * d), collider, fade)


## A painted line on the ground: centre, length along local x, width along local z.
static func _lline(c: Dictionary, f: Transform3D, x: float, z: float, len_x: float, w_z: float, y: float = 0.0075) -> void:
	c["line"].append(Transform3D(f.basis * Basis.from_scale(Vector3(len_x, 1, w_z)), f * Vector3(x, y, z)))


## A building that the truck can drive into: a box on a local footprint, registered for holes.
## A low floor you can walk (and drive) onto, `h` up, in a frame of the town's (see _low_step).
static func _low_at(c: Dictionary, f: Transform3D, r: Rect2, h: float) -> void:
	var holder := Node3D.new()
	holder.transform = f
	c["root"].add_child(holder)
	_low_step(holder, r, h)


## Marks something that stands in front of a building but isn't part of it (a column, steps).
static func _street(mi: Node) -> Node:
	mi.set_meta("street", true)
	return mi


static func _lbuilding(c: Dictionary, f: Transform3D, x0: float, z0: float, x1: float, z1: float, h: float, wall: Material,
		front: Vector3 = Vector3(0, 0, -1), ring: float = Shells.RING) -> Dictionary:
	var rect := _lrect(f, x0, z0, x1, z1)
	var body := Art.solid(c["root"], _v(rect.get_center(), h * 0.5), Vector3(rect.size.x, h, rect.size.y), null, Basis(), false)
	_hull(c["root"], _v(rect.get_center()), Vector3(rect.size.x, h, rect.size.y), wall, ring)
	var reg := _register(c, body, rect, h, "city", wall, f.basis * front)
	reg["front"] = f.basis * front
	reg["ring"] = ring
	return reg


## No parked cars or street clutter in front of a district's gate.
static func _district_gates(c: Dictionary, r: Rect2, kind: String) -> void:
	if not DISTRICT_SIDE.has(kind):
		return
	var f := _frame(r, DISTRICT_SIDE[kind])
	match kind:
		"works":
			c["no_props"].append(_lrect(f, -7.0, -3.5, 9.0, 5.0))
		"market":
			c["no_props"].append(_lrect(f, -24.0, -3.5, 24.0, 5.0))
		"gas":
			c["no_props"].append(_lrect(f, -26.0, -3.5, 14.0, 5.0))
		"storage":
			c["no_props"].append(_lrect(f, -10.0, -3.5, 0.0, 5.0))
		"school":
			c["no_props"].append(_lrect(f, -16.0, -3.5, 16.0, 5.0))


## A plywood hoarding panel on two concrete feet; knock it over with the truck.
static func _hoarding(c: Dictionary, pos: Vector3, yaw: float, poster: String, col: Color) -> void:
	var m := Art.made("hoarding %s" % (col.to_html() if poster != "" else ""), func() -> Node3D:
		var m := Node3D.new()
		var ply := Art.flat(Color("#D9BC8C"), 0.85)
		Art.mesh_box(m, Vector3(0, 1.3, 0), Vector3(2.38, 2.2, 0.05), ply)
		Art.mesh_box(m, Vector3(0, 1.3, 0), Vector3(0.02, 2.2, 0.06), Art.flat(Color("#B89A6C"), 0.85))
		Art.mesh_box(m, Vector3(0, 2.25, 0.0), Vector3(2.4, 0.32, 0.07), Art.flat(Color("#2E5AAC"), 0.6))
		for sx in [-0.85, 0.85]:
			Art.mesh_box(m, Vector3(sx, 0.1, 0), Vector3(0.28, 0.2, 0.7), Art.flat(Color("#A8A49C"), 0.9))
			Art.mesh_box(m, Vector3(sx, 1.2, -0.06), Vector3(0.07, 2.3, 0.07), Art.flat(Color("#B08860"), 0.8))
		if poster != "":
			Art.mesh_box(m, Vector3(0, 1.3, 0.035), Vector3(2.0, 1.2, 0.01), Art.flat(col, 0.7))
		return m)
	if poster != "":
		for k in 2:
			var l := Art.label(m, Vector3(0, 1.3, 0.045 if k == 0 else -0.045), poster, 34, Color("#FFF6E5"), false)
			l.outline_size = 4
			l.width = 380.0
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.rotation.y = 0.0 if k == 0 else PI
	_knock_node(c, m, "Knock_hoarding", 45.0, pos, yaw, Vector3(2.4, 2.4, 0.3), 90.0, "bonk")


## The building site: hoarding, a half-built block, a tower crane with a couch on the hook,
## an excavator by a mound of dirt, porta-potties, a cement mixer, pallets and pipes.
static func _works(c: Dictionary, r: Rect2) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var root: Node3D = c["root"]
	var f := _frame(r, DISTRICT_SIDE["works"])
	var e := 26.0 - SW - 0.3  # inner edge, along x
	var posters := ["LUXURY CONDOS\nCOMING SOON\n(since 2009)", "SORRY FOR\nTHE NOISE", "HARD HAT AREA", "DAYS WITHOUT\nAN ACCIDENT: 0",
		"POST NO BILLS", "NO PARKING\n(we mean it)"]
	var pcols := [Color("#E63946"), Color("#2A9D8F"), Color("#3D5A80"), Color("#FF7A1A")]
	# hoarding all round, with a gate on the street side
	var x := -e + 1.2
	var k := 0
	while x < e - 1.0:
		if x < -5.0 or x > 7.0:
			_hoarding(c, _lp(f, x, SW + 0.35), _yaw_face(f.basis * Vector3(0, 0, -1)), posters[k % posters.size()] if k % 3 == 0 else "", pcols[k % pcols.size()])
			k += 1
		x += 2.4
	var zz := SW + 2.6
	while zz < 52.0 - SW - 1.0:
		for sx in [-1.0, 1.0]:
			_hoarding(c, _lp(f, sx * (e + 0.05), zz), _yaw_face(f.basis * Vector3(sx, 0, 0)), "", Color.WHITE)
		_hoarding(c, _lp(f, (zz - 26.0), 52.0 - SW - 0.35), _yaw_face(f.basis * Vector3(0, 0, 1)), "", Color.WHITE)
		zz += 2.4
	# gate posts with a sign over the gap
	for gx in [-5.2, 7.2]:
		_lbox(c, f, Vector3(gx, 1.6, SW + 0.35), Vector3(0.3, 3.2, 0.3), Art.flat(Color("#2E5AAC"), 0.6))
	_lbox(c, f, Vector3(1.0, 5.5, SW + 0.35), Vector3(12.8, 1.0, 0.12), Art.flat(Color("#FFB81C"), 0.5), false)
	for gx in [-5.2, 7.2]:
		_lbox(c, f, Vector3(gx, 4.4, SW + 0.35), Vector3(0.1, 1.5, 0.1), Art.flat(Color("#2E5AAC"), 0.6), false)
	_llabel(c, f, Vector3(1.0, 5.5, SW + 0.27), "OOPS CONSTRUCTION  ·  SITE ENTRANCE", 64, Color("#1B1F3B"))
	# the half-built block: columns, slabs, rebar on top, scaffolding and green netting
	var concrete := Art.surface("concrete", 3.0, Color(0.86, 0.85, 0.82))
	var bx0 := -4.0
	var bx1 := 20.0
	var bz0 := 24.0
	var bz1 := 40.0
	var levels := [0.0, 4.4, 7.8, 11.2]
	for li in levels.size():
		var y0: float = levels[li]
		var y1: float = levels[li] + (4.4 if li == 0 else 3.4)
		if li > 0:
			_lbox(c, f, Vector3((bx0 + bx1) * 0.5, y0 - 0.15, (bz0 + bz1) * 0.5), Vector3(bx1 - bx0 + 0.6, 0.3, bz1 - bz0 + 0.6), concrete)
		for cx in 5:
			for cz in 3:
				var px := bx0 + cx * (bx1 - bx0) / 4.0
				var pz := bz0 + cz * (bz1 - bz0) / 2.0
				var top := y1 if li < levels.size() - 1 else y0 + 1.6 + rng.randf_range(0.0, 1.6)
				_lbox(c, f, Vector3(px, (y0 + top) * 0.5, pz), Vector3(0.5, top - y0, 0.5), concrete, li == 0)
				if li == levels.size() - 1:
					for rb in 4:
						var rp := Vector3(px + (rb % 2 - 0.5) * 0.3, top + 0.45, pz + (rb / 2 - 0.5) * 0.3)
						_lbox(c, f, rp, Vector3(0.03, 0.9, 0.03), Art.flat(Color("#7A4A2A"), 0.6, 0.4), false)
	# a stair core so it reads as a building, and some walls going up on the ground floor
	_lbox(c, f, Vector3(bx1 - 2.5, 5.6, bz1 - 2.5), Vector3(4.0, 11.2, 4.0), concrete)
	var cmu := Art.surface("concrete", 1.2, Color(0.75, 0.75, 0.78))
	_lbox(c, f, Vector3(bx0 + 3.0, 1.1, bz1), Vector3(6.0, 2.2, 0.25), cmu)
	var net := StandardMaterial3D.new()
	net.albedo_color = Color(0.2, 0.7, 0.3, 0.55)
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	net.roughness = 0.9
	_lbox(c, f, Vector3((bx0 + bx1) * 0.5, 9.5, bz0 - 1.3), Vector3(bx1 - bx0 + 0.8, 3.4, 0.02), net, false)
	# scaffolding along the front: tubes and planks (the posts are solid)
	var tube := Art.flat(Color("#9AA3AD"), 0.4, 0.7)
	var plank := Art.surface("wood", 1.0, Color(0.85, 0.7, 0.5))
	var sz0 := bz0 - 1.3
	var sx := bx0
	while sx <= bx1 + 0.01:
		for sz in [sz0 - 0.5, sz0 + 0.5]:
			_lbox(c, f, Vector3(sx, 6.5, sz), Vector3(0.06, 13.0, 0.06), tube)
		# (rail by rail and plank by plank, from post to post: that's how it comes down, too)
		if sx + 2.4 <= bx1 + 0.01:
			for y in [2.2, 4.4, 6.6, 8.8, 11.0]:
				for sz in [sz0 - 0.5, sz0 + 0.5]:
					_lbox(c, f, Vector3(sx + 1.2, y + 0.9, sz), Vector3(2.4, 0.05, 0.05), tube, false)
				_is(_lbox(c, f, Vector3(sx + 1.2, y, sz0), Vector3(2.38, 0.05, 1.0), plank, y < 5.0), "wood", ["fall", 2.0, 16.0])
		sx += 2.4
	# the crane, the couch swinging off it toward the street
	var crane := _lprop(c, f, "crane", -15.0, 41.0, Vector3(0.28, 0, -1.0), Vector3.ZERO, 900.0)
	crane.set_meta("keep", true)
	for g in crane.find_children("*", "MeshInstance3D", true, false):
		g.set_meta("keep", true)
	var mast := _lbox(c, f, Vector3(-15.0, 19.0, 41.0), Vector3(1.9, 38.0, 1.9), null)
	Art.shape_box(mast, Vector3(0, -18.4, 0), Vector3(5.0, 1.2, 5.0))
	mast.set_meta("drawn", [crane])
	# dirt mound and the excavator digging at it
	var dirt := Art.surface("concrete", 2.0, Color(0.6, 0.45, 0.3))
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 32
	sm.rings = 14
	sm.radius = 4.5
	sm.height = 3.4
	mound.mesh = sm
	mound.material_override = dirt
	mound.position = _lp(f, 10.0, 12.0, -0.7)
	root.add_child(mound)
	var mb := StaticBody3D.new()
	mb.position = mound.position
	var ms := CollisionShape3D.new()
	ms.shape = sm.create_convex_shape()
	mb.add_child(ms)
	root.add_child(mb)
	# (the key's in it)
	Cars.parked(root, "excavator", Color("#F2B21C"), _lp(f, 18.5, 10.5), _yaw_model(f.basis * Vector3(-1, 0, 0.12)))
	# porta-potties in a row (someone is always in one)
	for pk in 3:
		_lprop(c, f, "porta_potty", -20.5, 10.0 + pk * 1.35, Vector3(1, 0, 0), Vector3(1.1, 2.3, 1.1), 90.0)
	# site office (a container), a skip, the mixer, pallets, pipes
	_lprop(c, f, "container_blue", -17.5, 22.0, Vector3(1, 0, 0), Vector3.ZERO, 200.0)
	_lbox(c, f, Vector3(-17.5, 1.3, 22.0), Vector3(6.1, 2.6, 2.5), null)
	_llabel(c, f, Vector3(-17.5, 2.0, 20.7), "SITE OFFICE\nknock first", 40, Color("#FFF6E5"))
	_lprop(c, f, "dumpster", 1.0, 46.5, Vector3(0, 0, -1), Vector3(2.0, 1.4, 1.2), 90.0)
	_lprop(c, f, "cement_mixer", -8.0, 16.0, Vector3(1, 0, 0.4), Vector3(1.2, 1.4, 1.4), 80.0)
	for pk in 4:
		_lprop(c, f, "pallet_boxes", 6.0 + pk * 1.5, 45.5 + (pk % 2) * 0.3, Vector3(0, 0, -1), Vector3(1.2, 1.0, 1.0), 80.0)
	var pipe_m := Art.flat(Color("#8C939C"), 0.4, 0.6)
	for row in 3:
		for pk in 4 - row:
			var pm := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.radial_segments = 20
			cm.rings = 1
			cm.top_radius = 0.3
			cm.bottom_radius = 0.3
			cm.height = 6.0
			pm.mesh = cm
			pm.material_override = pipe_m
			pm.position = _lp(f, -22.0 + pk * 0.62 + row * 0.31, 32.0, 0.3 + row * 0.54)
			pm.rotation = Vector3(PI / 2, f.basis.get_euler().y, 0)
			root.add_child(pm)
	_lbox(c, f, Vector3(-21.0, 0.8, 32.0), Vector3(2.6, 1.6, 6.0), null)
	for ck in 6:
		_lprop(c, f, "cone", -3.5 + ck * 1.8, 6.0 + rng.randf_range(-0.4, 0.4), Vector3(0, 0, -1), Vector3(0.4, 0.7, 0.4), 50.0)
	_lprop(c, f, "barrier", 9.5, 5.5, Vector3(0, 0, -1), Vector3(2.0, 1.1, 0.5), 60.0)


## Mega Mart: a big box store at the back, a parking lot in front with stalls, cars, lamps
## and shopping carts everywhere except the corral.
static func _market(c: Dictionary, r: Rect2) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var f := _frame(r, DISTRICT_SIDE["market"])
	var e := 26.0 - SW
	var wall := Art.surface("concrete", 3.0, Color(0.95, 0.92, 0.86))
	var red := Art.flat(Color("#D62828"), 0.5)
	var sz0 := 30.0
	var h := 8.5
	var reg := _lbuilding(c, f, -e, sz0, e, 52.0 - SW, h, wall, Vector3(0, 0, -1), 4.2)
	reg.merge({"interior": "supermarket", "layout": "hall_and_stock", "shop": true, "shop_n": f.basis * Vector3(0, 0, -1)})
	_roof(c, _lrect(f, -e, sz0, e, 52.0 - SW), h)
	# red band, the big sign on top, a canopy over the walkway
	_lbox(c, f, Vector3(0, h - 0.7, sz0 - 0.06), Vector3(2 * e, 1.2, 0.14), red, false)
	_lbox(c, f, Vector3(0, h + 1.6, sz0 + 0.3), Vector3(17.0, 3.0, 0.5), red, false)
	_llabel(c, f, Vector3(0, h + 2.0, sz0 + 0.0), "MEGA MART", 96, Color("#FFF6E5"), Vector3(0, 0, -1), 0.022, 400.0)
	_llabel(c, f, Vector3(0, h + 0.75, sz0 + 0.0), "everything, eventually", 64, Color("#FFD23F"), Vector3(0, 0, -1), 0.012, 250.0)
	var canopy := Art.flat(Color("#F4F1EA"), 0.6)
	_lbox(c, f, Vector3(0, 4.4, sz0 - 1.6), Vector3(2 * e, 0.3, 3.2), canopy, false)
	for px in range(-20, 21, 8):
		_lbox(c, f, Vector3(px, 2.2, sz0 - 3.0), Vector3(0.3, 4.4, 0.3), Art.flat(Color("#D62828"), 0.5))
	# the glass front: a porch with wide doors behind it and long windows with sale posters
	var iron := Art.flat(Color("#2B2F36"), 0.5)
	_street(_lbox(c, f, Vector3(0, 3.45, sz0 - 1.25), Vector3(8.0, 0.3, 2.4), iron, false))
	for dx in [-3.9, 3.9]:
		_street(_lbox(c, f, Vector3(dx, 1.65, sz0 - 2.35), Vector3(0.2, 3.3, 0.2), iron))
		_street(_lbox(c, f, Vector3(dx, 0.5, sz0 - 1.3), Vector3(0.12, 1.0, 1.9), iron))
	var steel := Art.flat(Color("#C9CED6"), 0.35, 0.6)
	for dx in [-1.8, 1.8]:
		_gap(_lpane(c, f, Vector3(dx, 1.5, sz0 - 0.07), Vector3(3.3, 3.0, 0.05), 0, 1.6, 4.4, 14.0), "door", "glass")
		for q in [-1.65, 0.0, 1.65]:
			_shut(_lbox(c, f, Vector3(dx + q, 1.5, sz0 - 0.1), Vector3(0.09, 3.0, 0.05), steel, false))
		for dy in [0.12, 2.5]:
			_shut(_lbox(c, f, Vector3(dx, dy, sz0 - 0.095), Vector3(3.3, 0.1, 0.05), steel, false))
	_llabel(c, f, Vector3(0, 3.3, sz0 - 2.47), "AUTOMATIC DOORS (mostly)", 28, Color("#FFF6E5"), Vector3(0, 0, -1), 0.005, 40.0)
	for side in [-1.0, 1.0]:
		var wx: float = side * 13.0
		_shut(_lbox(c, f, Vector3(wx, 1.8, sz0 - 0.03), Vector3(16.0, 2.6, 0.06), Art.flat(Color("#2B2F36"), 0.5), false))
		var g := _lpane(c, f, Vector3(wx, 1.8, sz0 - 0.07), Vector3(15.6, 2.3, 0.04), 0, 1.8, 4.4, 9.0)
		_gap(g, "shop", "", {"tone": Color("#C9CED6"), "bar": 2.6})
		for k in 5:
			_shut(_lbox(c, f, Vector3(wx - 5.2 + k * 2.6, 1.8, sz0 - 0.1), Vector3(0.08, 2.3, 0.05), steel, false))
		c["shop_windows"].append({"node": g, "pos": g.position, "n": f.basis * Vector3(0, 0, -1), "t": f.basis * Vector3(1, 0, 0), "w": 15.6, "name": "MEGA MART"})
	var sales := ["SALE!", "BOGO", "EVERYTHING\nMUST GO", "50% OFF\n(of what?)", "NEW! BIGGER\nBOXES"]
	var scol := [Color("#FFD23F"), Color("#E63946"), Color("#2DA44E")]
	for k in 5:
		var px: float = [-19.0, -14.0, -8.5, 9.0, 16.0][k]
		_lbox(c, f, Vector3(px, 2.0, sz0 - 0.12), Vector3(2.0, 1.3, 0.02), Art.flat(scol[k % 3], 0.6), false)
		_llabel(c, f, Vector3(px, 2.0, sz0 - 0.14), sales[k], 44, Color("#1B1F3B"), Vector3(0, 0, -1), 0.005, 60.0)
	# loading dock at the back
	for dx in [-8.0, 0.0, 8.0]:
		_gap(_lbox(c, f, Vector3(dx, 1.8, 52.0 - SW + 0.05), Vector3(3.4, 3.6, 0.08), Art.flat(Color("#9AA3AD"), 0.5, 0.4), false), "gate", "gate")
		for bx in [-1.95, 1.95]:
			_lbox(c, f, Vector3(dx + bx, 0.45, 52.0 - SW + 0.16), Vector3(0.3, 0.9, 0.3), Art.flat(Color("#2B2F36"), 0.6))
	_llabel(c, f, Vector3(-4.0, 4.6, 52.0 - SW + 0.06), "DELIVERIES  ·  NO MOVERS", 48, Color("#1B1F3B"), Vector3(0, 0, 1))
	# the lot: two rows of stalls with an aisle, lamps, parked cars, carts
	var stall_w := 2.7
	var rows := [[6.4, 1.0], [24.6, -1.0]]
	for row in rows:
		var zc: float = row[0]
		var facing: float = row[1]
		var xx := -e + 1.0
		while xx <= e - 1.0 + 0.01:
			_lline(c, f, xx, zc, 0.12, 5.0)
			xx += stall_w
		_lline(c, f, 0.0, zc - facing * 2.5, 2 * e - 2.0, 0.12)
		var sx := -e + 1.0 + stall_w * 0.5
		while sx < e - 1.0:
			var roll := rng.randf()
			if roll < 0.55:
				var kind := Cars.pick(rng)
				Cars.parked(c["root"], kind, Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), _lp(f, sx, zc + facing * 0.2),
					_yaw_model(f.basis * Vector3(0, 0, facing)) + rng.randf_range(-0.06, 0.06))
			elif roll < 0.7:
				_lprop(c, f, "shopping_cart", sx + rng.randf_range(-0.6, 0.6), zc + rng.randf_range(-1.5, 1.5),
					Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), Vector3(0.6, 1.05, 1.0), 70.0)
			sx += stall_w
	# carts left in the aisle, of course
	for k in 6:
		_lprop(c, f, "shopping_cart", rng.randf_range(-e + 3.0, e - 3.0), rng.randf_range(11.0, 19.0),
			Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), Vector3(0.6, 1.05, 1.0), 70.0)
	# a cart corral, full
	var rail := Art.flat(Color("#C9D0D8"), 0.3, 0.8)
	for zz in [-0.9, 0.9]:
		_lbox(c, f, Vector3(-17.0, 0.55, 15.0 + zz), Vector3(5.2, 0.08, 0.08), rail, false)
		_lbox(c, f, Vector3(-17.0, 0.95, 15.0 + zz), Vector3(5.2, 0.08, 0.08), rail, false)
	_lbox(c, f, Vector3(-17.0, 0.5, 15.0), Vector3(5.2, 1.0, 1.9), null)
	for k in 4:
		_lprop(c, f, "shopping_cart", -19.0 + k * 0.55, 15.0, Vector3(1, 0, 0), Vector3.ZERO, 70.0)
	_llabel(c, f, Vector3(-17.0, 1.35, 14.0), "CART RETURN", 36, Color("#D62828"), Vector3(0, 0, -1), 0.005, 50.0)
	for lx in [-14.0, 0.0, 14.0]:
		_lprop(c, f, "street_lamp", lx, 15.0, Vector3(0, 0, 1), Vector3(0.22, 4.6, 0.22), 160.0)
	_lprop(c, f, "pallet_boxes", 7.0, sz0 - 4.0, Vector3(0, 0, -1), Vector3(1.2, 1.0, 1.0), 70.0)
	_lprop(c, f, "pallet_boxes", 8.4, sz0 - 4.2, Vector3(0, 0, -1), Vector3(1.2, 1.0, 1.0), 70.0)
	_lprop(c, f, "trash_can", -5.0, sz0 - 3.8, Vector3(0, 0, -1), Vector3(0.6, 0.96, 0.6), 60.0)
	_lprop(c, f, "trash_can", 5.0, sz0 - 3.8, Vector3(0, 0, -1), Vector3(0.6, 0.96, 0.6), 60.0)
	# the sign by the road
	_lbox(c, f, Vector3(22.0, 3.5, 4.2), Vector3(0.35, 7.0, 0.35), Art.flat(Color("#2B2F36"), 0.5))
	_lbox(c, f, Vector3(22.0, 6.4, 4.2), Vector3(3.4, 2.2, 0.4), red, false)
	_llabel(c, f, Vector3(22.0, 6.7, 3.98), "MEGA\nMART", 72, Color("#FFF6E5"), Vector3(0, 0, -1), 0.008, 200.0)
	_llabel(c, f, Vector3(22.0, 6.7, 4.42), "MEGA\nMART", 72, Color("#FFF6E5"), Vector3(0, 0, 1), 0.008, 200.0)


## Gas-N-Go: a canopy over two pump islands, a little shop, a price sign by the road, and a
## car wash you can drive the truck through. A diner fills the rest of the block.
static func _gas(c: Dictionary, r: Rect2) -> void:
	var f := _frame(r, DISTRICT_SIDE["gas"])
	var e := 26.0 - SW
	var red := Art.flat(Color("#D62828"), 0.5)
	var white := Art.flat(Color("#F4F1EA"), 0.5)
	# the canopy on four columns
	var cx := -14.0
	var cz := 14.0
	_lbox(c, f, Vector3(cx, 5.5, cz), Vector3(20.0, 0.7, 12.0), white, false)
	for s in [-1.0, 1.0]:
		_lbox(c, f, Vector3(cx, 5.35, cz + s * 6.02), Vector3(20.1, 0.5, 0.06), red, false)
		_lbox(c, f, Vector3(cx + s * 10.02, 5.35, cz), Vector3(0.06, 0.5, 12.1), red, false)
	_llabel(c, f, Vector3(cx, 5.62, cz - 6.1), "GAS-N-GO", 96, Color("#FFF6E5"), Vector3(0, 0, -1), 0.008, 200.0)
	for px in [-7.0, 7.0]:
		for pz in [-3.0, 3.0]:
			_lbox(c, f, Vector3(cx + px, 2.6, cz + pz), Vector3(0.45, 5.2, 0.45), white)
	var lamp := Art.lamp(Color("#FFF4D6"), 2.0, Color("#F6F4EC"))
	for lx in [-6.0, -2.0, 2.0, 6.0]:
		_lbox(c, f, Vector3(cx + lx, 5.13, cz), Vector3(1.4, 0.04, 0.6), lamp, false)
	# pump islands
	for ix in [-4.0, 4.0]:
		_lbox(c, f, Vector3(cx + ix, 0.08, cz), Vector3(1.2, 0.16, 7.0), Art.flat(Color("#C9C4B8"), 0.8), false)
		for pz in [-1.8, 1.8]:
			_lprop(c, f, "gas_pump", cx + ix, cz + pz, Vector3(1, 0, 0), Vector3(0.85, 2.05, 0.55), 90.0)
		_lbox(c, f, Vector3(cx + ix, 0.6, cz - 3.2), Vector3(0.25, 1.2, 0.25), Art.flat(Color("#FFD23F"), 0.5))
	# somebody filling up
	Cars.parked(c["root"], "car_sedan", Color(Cars.COLORS[3]), _lp(f, cx - 6.5, cz + 1.5), _yaw_model(f.basis * Vector3(0, 0, 1)))
	# the shop
	var wall := Art.surface("plaster", 3.0, Color(0.98, 0.93, 0.85))
	var reg := _lbuilding(c, f, -e, 26.0, -3.0, 36.7, 4.6, wall)
	reg.merge({"interior": "convenience", "layout": "hall_and_stock", "shop": true, "shop_n": f.basis * Vector3(0, 0, -1)})
	_roof(c, _lrect(f, -e, 26.0, -3.0, 36.7), 4.6)
	var g := _lpane(c, f, Vector3(-12.0, 1.6, 25.93), Vector3(12.0, 2.2, 0.05), 0, 1.6, 3.6, 6.0)
	_gap(g, "shop", "", {"bar": 2.4})
	for k in 6:
		_shut(_lbox(c, f, Vector3(-18.0 + k * 2.4, 1.6, 25.91), Vector3(0.09, 2.22, 0.07), Art.flat(Color("#2B2F36"), 0.5), false))
	for dy in [0.46, 2.74]:
		_shut(_lbox(c, f, Vector3(-12.0, dy, 25.905), Vector3(12.18, 0.09, 0.08), Art.flat(Color("#2B2F36"), 0.5), false))
	c["shop_windows"].append({"node": g, "pos": g.position, "n": f.basis * Vector3(0, 0, -1), "t": f.basis * Vector3(1, 0, 0), "w": 12.0, "name": "GAS-N-GO"})
	_gap(_lbox(c, f, Vector3(-4.8, 1.15, 25.95), Vector3(1.2, 2.3, 0.08), Art.flat(Color("#3B2A1E"), 0.6), false), "door", "shop")
	_lbox(c, f, Vector3(-12.0, 3.85, 25.92), Vector3(14.0, 1.0, 0.14), red, false)
	_llabel(c, f, Vector3(-12.0, 3.95, 25.82), "GAS-N-GO MARKET", 72, Color("#FFF6E5"), Vector3(0, 0, -1), 0.006, 120.0)
	_llabel(c, f, Vector3(-12.0, 3.55, 25.82), "snacks · bait · lottery · hot dogs (since 1998)", 30, Color("#FFF6E5"), Vector3(0, 0, -1), 0.005, 50.0)
	_lprop(c, f, "news_box", -19.5, 25.2, Vector3(0, 0, -1), Vector3(0.55, 1.0, 0.45), 60.0)
	_lprop(c, f, "trash_can", -2.0, 25.0, Vector3(0, 0, -1), Vector3(0.6, 0.96, 0.6), 60.0)
	# an ice chest and the air pump
	_lbox(c, f, Vector3(-22.0, 0.65, 25.3), Vector3(1.6, 1.3, 0.8), Art.flat(Color("#F4F4F0"), 0.4))
	_llabel(c, f, Vector3(-22.0, 0.75, 24.88), "ICE", 64, Color("#2E6FD6"), Vector3(0, 0, -1), 0.006, 50.0)
	_lbox(c, f, Vector3(-1.5, 0.7, 20.0), Vector3(0.5, 1.4, 0.4), Art.flat(Color("#2E6FD6"), 0.4))
	_llabel(c, f, Vector3(-1.5, 1.15, 19.78), "AIR\n$1", 32, Color("#FFF6E5"), Vector3(0, 0, -1), 0.005, 40.0)
	# price sign by the road
	_lbox(c, f, Vector3(-23.5, 3.6, 4.6), Vector3(0.4, 7.2, 0.4), Art.flat(Color("#2B2F36"), 0.5))
	_lbox(c, f, Vector3(-23.5, 6.2, 4.6), Vector3(2.8, 3.2, 0.35), white, false)
	_lbox(c, f, Vector3(-23.5, 7.45, 4.6), Vector3(2.85, 0.75, 0.38), red, false)
	for d in [-1.0, 1.0]:
		var zf: float = 4.6 + d * 0.2
		_llabel(c, f, Vector3(-23.5, 7.45, zf), "GAS-N-GO", 56, Color("#FFF6E5"), Vector3(0, 0, d), 0.007, 200.0)
		_llabel(c, f, Vector3(-23.5, 6.05, zf), "UNLEADED  9.99\nDIESEL  10.49\nCOFFEE  0.99\nHOT DOGS  ???", 40, Color("#1B1F3B"), Vector3(0, 0, d), 0.0062, 120.0)
	# Suds & Duds: a tunnel you can drive through, brushes spinning
	var wx := 8.0
	var wz0 := 6.0
	var wz1 := 22.0
	var wash := Art.surface("plaster", 3.0, Color(0.8, 0.9, 1.0))
	for s in [-1.0, 1.0]:
		_lbox(c, f, Vector3(wx + s * 3.8, 2.4, (wz0 + wz1) * 0.5), Vector3(0.4, 4.8, wz1 - wz0), wash)
	_lbox(c, f, Vector3(wx, 5.0, (wz0 + wz1) * 0.5), Vector3(8.0, 0.4, wz1 - wz0), wash)
	_lbox(c, f, Vector3(wx, 5.85, wz0 + 0.3), Vector3(8.4, 1.3, 0.3), Art.flat(Color("#2E6FD6"), 0.5), false)
	_llabel(c, f, Vector3(wx, 5.9, wz0 + 0.13), "SUDS & DUDS  ·  CAR WASH $9.99", 56, Color("#FFF6E5"), Vector3(0, 0, -1), 0.006, 160.0)
	_llabel(c, f, Vector3(wx, 5.45, wz0 + 0.13), "trucks extra. much extra.", 30, Color("#FFD23F"), Vector3(0, 0, -1), 0.005, 50.0)
	var brush_cols := [Color("#2E6FD6"), Color("#E63946"), Color("#FFD23F")]
	for bk in 3:
		for s in [-1.0, 1.0]:
			var b := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.55
			bm.bottom_radius = 0.55
			bm.height = 3.6
			bm.radial_segments = 10
			b.mesh = bm
			b.material_override = Art.flat(brush_cols[bk], 0.9)
			b.position = _lp(f, wx + s * 3.0, wz0 + 4.0 + bk * 4.0, 2.2)
			c["root"].add_child(b)
			b.set_meta("keep", true)
			var soft := Art.solid(c["root"], b.position, Vector3(0.8, 3.6, 0.8), null, Basis(), false)
			_is(soft, "wood", ["fall", 1.8, 22.0])
			soft.set_meta("drawn", [b])
			var tw := b.create_tween().set_loops()
			tw.tween_property(b, "rotation:y", TAU * s, 1.2 + bk * 0.2).as_relative()
	# the diner and its neighbours along the back of the block
	_row(c, Vector2(r.position.x + SW, r.end.y - SW - 12.0), Vector2(1, 0), r.size.x - 2 * SW, 12.0, Vector3(0, 0, 1), true)
	var dr := _lrect(f, 13.5, SW + 4.0, e, 22.0)
	_building(c, dr, f.basis * Vector3(0, 0, -1), [])


## U-Store-It-All self storage: rows of roll-up doors (a few open), a container yard, a
## forklift and an office by the gate.
static func _storage(c: Dictionary, r: Rect2) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var f := _frame(r, DISTRICT_SIDE["storage"])
	var e := 26.0 - SW
	var office := Art.surface("plaster", 3.0, Color(1.0, 0.9, 0.75))
	var lreg := _lbuilding(c, f, -e, SW + 1.0, -11.0, SW + 10.0, 4.2, office)
	lreg["interior"] = "office"
	_roof(c, _lrect(f, -e, SW + 1.0, -11.0, SW + 10.0), 4.2)
	_lbox(c, f, Vector3((-e - 11.0) * 0.5, 3.6, SW + 0.93), Vector3(11.0, 0.9, 0.14), Art.flat(Color("#F28C28"), 0.5), false)
	_llabel(c, f, Vector3((-e - 11.0) * 0.5, 3.68, SW + 0.84), "U-STORE-IT-ALL", 72, Color("#FFF6E5"), Vector3(0, 0, -1), 0.007, 160.0)
	_llabel(c, f, Vector3((-e - 11.0) * 0.5, 3.33, SW + 0.84), "self storage · we don't ask questions", 30, Color("#FFF6E5"), Vector3(0, 0, -1), 0.005, 50.0)
	_gap(_lpane(c, f, Vector3(-17.0, 1.5, SW + 0.96), Vector3(6.0, 1.8, 0.05), 3, 1.5, 3.2, 5.0), "shop", "", {"tone": Color("#F4F1EA"), "bar": 2.0})
	for k in 4:
		_shut(_lbox(c, f, Vector3(-20.0 + k * 2.0, 1.5, SW + 0.94), Vector3(0.08, 1.8, 0.06), Art.flat(Color("#F4F1EA"), 0.6), false))
	for dy in [0.6, 2.4]:
		_shut(_lbox(c, f, Vector3(-17.0, dy, SW + 0.935), Vector3(6.1, 0.09, 0.07), Art.flat(Color("#F4F1EA"), 0.6), false))
	_gap(_lbox(c, f, Vector3(-12.6, 1.15, SW + 0.97), Vector3(1.1, 2.3, 0.08), Art.flat(Color("#3B2A1E"), 0.6), false), "door", "shop")
	_lbox(c, f, Vector3(-17.0, 2.95, SW + 0.9), Vector3(6.4, 0.1, 0.6), Art.flat(Color("#F28C28"), 0.5), false)
	_llabel(c, f, Vector3(-24.0, 2.1, SW + 0.9), "BOXES\nTAPE\nHOPE", 32, Color("#1B1F3B"), Vector3(0, 0, -1), 0.005, 40.0)
	# the gate
	_lprop(c, f, "barrier", -5.0, SW + 1.0, Vector3(0, 0, -1), Vector3(2.0, 1.1, 0.5), 60.0)
	_lbox(c, f, Vector3(-9.0, 1.2, SW + 0.8), Vector3(0.3, 2.4, 0.3), Art.flat(Color("#2B2F36"), 0.5))
	# rows of units
	var unit_wall := Art.surface("concrete", 3.0, Color(0.93, 0.9, 0.85))
	var door_m := Art.flat(Color("#F28C28"), 0.55, 0.2)
	var dark := Art.flat(Color("#1E2128"), 0.9)
	var trim := Art.flat(Color("#2E5A8C"), 0.5)
	var unit := 100
	var open_units := {3: "gnomes", 8: "piano", 13: "boxes", 20: "couch"}
	var di := 0
	for rz in [16.0, 31.0]:
		var x0 := -4.0
		var x1 := e
		var z0: float = rz
		var z1: float = rz + 6.4
		var lreg2 := _lbuilding(c, f, x0, z0, x1, z1, 3.2, unit_wall)
		lreg2.merge({"interior": "storage", "layout": "units"})
		_lbox(c, f, Vector3((x0 + x1) * 0.5, 3.3, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.4, 0.2, z1 - z0 + 0.4), trim, false)
		for side in [-1.0, 1.0]:
			var zf: float = (z0 if side < 0 else z1) + side * 0.04
			var xx := x0 + 1.6
			while xx < x1 - 1.4:
				var what: String = open_units.get(di, "")
				if what == "":
					_gap(_lbox(c, f, Vector3(xx, 1.25, zf), Vector3(2.4, 2.5, 0.05), door_m, false), "gate", "unit")
					for rib in 5:
						_shut(_lbox(c, f, Vector3(xx, 0.3 + rib * 0.45, zf + side * 0.02), Vector3(2.4, 0.03, 0.02), dark, false))
				else:
					# rolled up: a dark unit (just proud of the wall, or the wall shows through it)
					_gap(_lbox(c, f, Vector3(xx, 1.25, zf - side * 0.015), Vector3(2.4, 2.5, 0.02), dark, false), "gate", "unit", {"up": true, "m": door_m})
					_lbox(c, f, Vector3(xx, 2.4, zf + side * 0.06), Vector3(2.5, 0.3, 0.12), door_m, false)
					_storage_unit(c, f, xx, zf, side, what, rng)
				_llabel(c, f, Vector3(xx, 2.75, zf + side * 0.03), str(unit), 32, Color("#FFF6E5"), Vector3(0, 0, side), 0.005, 35.0)
				unit += 1
				di += 1
				xx += 3.0
	# containers stacked two high
	var colors := ["container_red", "container_blue", "container_green", "container_orange"]
	for gx in 3:
		for gz in 2:
			var px := -21.5 + gx * 3.0
			var pz := 22.0 + gz * 7.4
			var stack := 1 + int(rng.randf() < 0.6)
			for lv in stack:
				var cont := _lprop(c, f, colors[rng.randi() % colors.size()], px, pz, Vector3(0, 0, 1 if rng.randf() < 0.5 else -1), Vector3.ZERO, 220.0)
				cont.position.y = lv * 2.6
			_lbox(c, f, Vector3(px, stack * 1.3, pz), Vector3(2.45, stack * 2.6, 6.1), null)
	Cars.parked(c["root"], "forklift", LIFTS[posmod(int(r.position.x + r.position.y), LIFTS.size())], _lp(f, -8.6, 24.6), _yaw_model(f.basis * Vector3(0.12, 0, 1)))
	for pk in 3:
		_lprop(c, f, "pallet_boxes", -9.5 + pk * 1.4, 29.0, Vector3(0, 0, -1), Vector3(1.2, 1.0, 1.0), 70.0)
	_llabel(c, f, Vector3(10.0, 3.9, 15.9), "MOVING? WE SELL BOXES. AND TAPE. AND HOPE.", 48, Color("#1B1F3B"), Vector3(0, 0, -1), 0.006, 90.0)


## Junk out in front of an open storage unit (being sorted, or making a break for it). The units
## are solid blocks, so it can't be inside; out here it's all loose: it can be pushed about,
## knocked flying and broken.
static func _storage_unit(c: Dictionary, f: Transform3D, x: float, zf: float, side: float, what: String, rng: RandomNumberGenerator) -> void:
	var out := side
	match what:
		"gnomes":
			for k in 9:
				_junk(c, f, "gnome", x - 0.9 + (k % 3) * 0.9 + rng.randf_range(-0.1, 0.1), zf + out * (0.5 + (k / 3) * 0.7),
					Vector3(0, 0, side), 40.0)
		"piano":
			_junk(c, f, "piano", x, zf + out * 1.1, Vector3(0, 0, side), 60.0)
		"couch":
			_junk(c, f, "couch", x, zf + out * 1.0, Vector3(0, 0, side), 60.0)
			_junk(c, f, "lamp", x + 1.5, zf + out * 0.6, Vector3(0, 0, side), 40.0)
		_:
			for k in 6:
				var b := _junk(c, f, "box", x - 0.8 + (k % 3) * 0.8, zf + out * (0.6 + (k / 3) * 0.6), Vector3(0, 0, side), 40.0)
				b.rotation.y += rng.randf_range(-0.2, 0.2)


## P.S. 404: a three-storey brick school, a pitch with goals and a running track, bleachers,
## a flagpole and the buses waiting in the bay.
static func _school(c: Dictionary, r: Rect2, num: String = "404") -> void:
	var f := _frame(r, DISTRICT_SIDE["school"])
	var e := 26.0 - SW
	var brick := Art.surface("brick", 2.0, Color(1.0, 0.86, 0.8))
	var h := 11.0
	var sz0 := 37.0
	var lreg := _lbuilding(c, f, -e, sz0, e, 52.0 - SW, h, brick)
	lreg.merge({"interior": "school", "layout": "school"})
	for x in [-16.0, 16.0]:
		var word := _lp(f, x, -4.0)
		c["road_words"].append(["SCHOOL", Vector2(word.x, word.z)])
	var rect := _lrect(f, -e, sz0, e, 52.0 - SW)
	_roof(c, rect, h)
	Art.mesh_box(c["root"], _v(rect.get_center(), 3.25), Vector3(rect.size.x + 0.16, 0.22, rect.size.y + 0.16), c["trim"])
	var n := f.basis * Vector3(0, 0, -1)
	var t := f.basis * Vector3(1, 0, 0)
	for half in [-1.0, 1.0]:
		var base := _lp(f, half * 13.0, sz0)
		_windows(c, base, t, n, 18.0, h, 1.6, false)
	# entrance: a portico with columns, the name, a big clock
	var trim: Material = c["trim"]
	_lbox(c, f, Vector3(0, 4.6, sz0 - 1.6), Vector3(7.0, 0.4, 3.4), trim, false)
	for px in [-3.0, -1.0, 1.0, 3.0]:
		_lbox(c, f, Vector3(px, 2.2, sz0 - 3.0), Vector3(0.45, 4.4, 0.45), trim)
	_gap(_lbox(c, f, Vector3(0, 1.3, sz0 - 0.05), Vector3(2.6, 2.6, 0.1), Art.flat(Color("#2E5AAC"), 0.5), false), "door", "street")
	_lbox(c, f, Vector3(0, 6.2, sz0 - 0.08), Vector3(9.0, 1.3, 0.14), Art.flat(Color("#1B1F3B"), 0.5), false)
	_llabel(c, f, Vector3(0, 6.35, sz0 - 0.17), "P.S. " + num, 96, Color("#FFD23F"), n * 0 + Vector3(0, 0, -1), 0.009, 200.0)
	_llabel(c, f, Vector3(0, 5.8, sz0 - 0.17), "HOME OF THE FIGHTING COUCHES", 40, Color("#FFF6E5"), Vector3(0, 0, -1), 0.006, 90.0)
	var clock := _lprop(c, f, "wall_clock", 0.0, sz0 - 0.05, Vector3(0, 0, -1), Vector3.ZERO, 120.0)
	clock.position.y = 8.6
	clock.scale = Vector3.ONE * 3.0
	# flagpole
	_lbox(c, f, Vector3(9.0, 4.5, sz0 - 3.5), Vector3(0.12, 9.0, 0.12), Art.flat(Color("#C9D0D8"), 0.3, 0.8))
	_lbox(c, f, Vector3(9.0, 0.15, sz0 - 3.5), Vector3(0.6, 0.3, 0.6), null)
	var flag := _lbox(c, f, Vector3(9.85, 8.3, sz0 - 3.5), Vector3(1.6, 1.0, 0.02), Art.flat(Color("#E63946"), 0.8), false)
	flag.set_meta("keep", true)
	_llabel(c, f, Vector3(9.85, 8.3, sz0 - 3.52), num, 64, Color("#FFF6E5"), Vector3(0, 0, -1), 0.006, 80.0)
	# the pitch inside a running track
	var track := Art.surface("paving", 2.0, Color(0.85, 0.45, 0.35))
	var tr := _lrect(f, -e + 0.5, 8.0, e - 0.5, 33.5)
	_flat(c, tr, 0.013, track)
	var pitch := _lrect(f, -19.0, 10.5, 19.0, 31.0)
	_flat(c, pitch, 0.016, c["grass_dark"])
	_tufts(c, pitch, 0.2)
	var lw := 0.12
	_lline(c, f, 0.0, 10.8, 37.4, lw, 0.018)
	_lline(c, f, 0.0, 30.7, 37.4, lw, 0.018)
	for sx in [-18.7, 18.7]:
		_lline(c, f, sx, 20.75, lw, 19.9, 0.018)
		_lline(c, f, sx - signf(sx) * 2.5, 20.75, lw, 8.0, 0.018)
		for sz in [16.75, 24.75]:
			_lline(c, f, sx - signf(sx) * 1.25, sz, 2.5, lw, 0.018)
	_lline(c, f, 0.0, 20.75, lw, 19.9, 0.018)
	for k in 24:
		var a := k / 24.0 * TAU
		var cxp := cos(a) * 3.0
		var czp := 20.75 + sin(a) * 3.0
		c["line"].append(Transform3D(f.basis * Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(lw, 1, 0.8)), f * Vector3(cxp, 0.018, czp)))
	for sx in [-1.0, 1.0]:
		var goal := _lprop(c, f, "soccer_goal", sx * 18.7, 20.75, Vector3(-sx, 0, 0), Vector3.ZERO, 120.0)
		for part in [[Vector3(-3.66, 1.22, 0.0), Vector3(0.12, 2.44, 0.12)], [Vector3(3.66, 1.22, 0.0), Vector3(0.12, 2.44, 0.12)],
				[Vector3(0.0, 2.44, 0.0), Vector3(7.44, 0.12, 0.12)]]:
			Smash.add_collider(goal, Art.solid(c["root"], goal.transform * (part[0] as Vector3), part[1], null, goal.transform.basis, false))
	_junk(c, f, "drum", 2.0, 18.0, Vector3(0, 0, -1), 40.0)
	# bleachers between the pitch and the school
	var seat := Art.flat(Color("#9AA3AD"), 0.5, 0.4)
	for row in 3:
		_lbox(c, f, Vector3(-12.0, 0.25 + row * 0.45, 34.2 + row * 0.7), Vector3(12.0, 0.5 + row * 0.9, 0.7), seat)
	# the bus bay, two buses waiting
	for bx in [-10.0, 6.0]:
		Cars.parked(c["root"], "bus_school", Color.WHITE, _lp(f, bx, 5.2), _yaw_model(f.basis * Vector3(1, 0, 0)))
	# bikes at the rack and trees round the edge
	for k in 4:
		_lprop(c, f, "bicycle", 15.0 + k * 0.8, sz0 - 1.2, Vector3(1, 0, 0), Vector3(0.2, 1.0, 1.4), 50.0)
	for k in 5:
		var tz := 10.0 + k * 5.5
		for sx in [-1.0, 1.0]:
			var tp := _lp(f, sx * (e - 0.6), tz)
			_prop(c, "tree", tp, k * 1.3, Vector3(1.1, 0.3, 1.1), 130.0)


# ------------------------------------------------------------------ the outer ring's landmarks

## A flat ellipse (a disc squashed to radii `rad`) lying at height y.
static func _ellipse(parent: Node, ctr: Vector2, rad: Vector2, y: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 48
	cm.rings = 1
	mi.mesh = cm
	mi.scale = Vector3(rad.x, 1.0, rad.y)
	mi.position = Vector3(ctr.x, y, ctr.y)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	parent.add_child(mi)
	return mi


## A ramp: it rises along its local +x from the ground at one end to `size.y` at the other,
## where it has a vertical face. Solid, so the truck can use it (it shouldn't).
static func _wedge(c: Dictionary, foot: Vector3, yaw: float, size: Vector3, m: Material) -> void:
	var root: Node3D = c["root"]
	var pm := PrismMesh.new()
	pm.size = size
	pm.left_to_right = 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	var b := Basis(Vector3.UP, yaw)
	mi.transform = Transform3D(b, foot + Vector3(0, size.y * 0.5, 0))
	root.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	sh.points = PackedVector3Array([Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, size.y, -hz),
		Vector3(-hx, 0, hz), Vector3(hx, 0, hz), Vector3(hx, size.y, hz)])
	cs.shape = sh
	body.add_child(cs)
	body.transform = Transform3D(b, foot)
	root.add_child(body)


## A straight box from a to b (struts, legs, poles), optionally solid.
static func _beam(root: Node, a: Vector3, b: Vector3, th: float, m: Material, solid: bool) -> void:
	var d := b - a
	var length := d.length()
	var y := d / length
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var z := x.cross(y).normalized()
	var basis := Basis(x, y, z)
	var mid := (a + b) * 0.5
	if solid:
		Art.solid(root, mid, Vector3(th, length, th), m, basis)
	else:
		Art.mesh_box(root, mid, Vector3(th, length, th), m, basis)


static var _water: ShaderMaterial = null

## Pond water: deeper in the middle, little waves, shiny (SSR on High makes it reflect).
static func _water_mat() -> ShaderMaterial:
	if _water != null:
		return _water
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.09, 0.38, 0.52);
uniform vec3 shallow : source_color = vec3(0.35, 0.74, 0.78);
varying vec2 lp;
varying vec3 wp;
void vertex() {
	lp = VERTEX.xz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float r = length(lp);
	float t = TIME * 0.9;
	vec2 g = vec2(cos(wp.x * 0.9 + t) * 0.5 + cos((wp.x + wp.z) * 1.9 - t * 1.4) * 0.3,
		cos(wp.z * 1.2 - t * 0.8) * 0.5 + cos((wp.x - wp.z) * 1.4 + t * 1.2) * 0.3);
	vec3 n = normalize(vec3(-g.x * 0.09, 1.0, -g.y * 0.09));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 col = mix(deep, shallow, smoothstep(0.3, 1.0, r));
	col = mix(col, vec3(0.92, 0.95, 0.9), smoothstep(0.95, 1.0, r) * 0.45);
	ALBEDO = col;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
"""
	_water = ShaderMaterial.new()
	_water.shader = sh
	return _water


## A duck. Faces -z. Not a mover.
static func _duck(parent: Node3D, pos: Vector3, yaw: float, mallard: bool) -> Node3D:
	var d := Node3D.new()
	d.position = pos
	d.rotation.y = yaw
	parent.add_child(d)
	var body_col := Color("#8D6E4A") if mallard else Color("#FFFDF5")
	var bm := SphereMesh.new()
	bm.radius = 0.2
	bm.height = 0.28
	bm.radial_segments = 12
	bm.rings = 6
	var body := MeshInstance3D.new()
	body.mesh = bm
	body.scale = Vector3(1.0, 1.0, 1.45)
	body.material_override = Art.flat(body_col, 0.8)
	d.add_child(body)
	var hm := SphereMesh.new()
	hm.radius = 0.11
	hm.height = 0.22
	hm.radial_segments = 10
	hm.rings = 5
	var head := MeshInstance3D.new()
	head.mesh = hm
	head.position = Vector3(0, 0.2, -0.2)
	head.material_override = Art.flat(Color("#2E7D4F") if mallard else body_col, 0.6)
	d.add_child(head)
	Art.mesh_box(d, Vector3(0, 0.18, -0.33), Vector3(0.09, 0.035, 0.12), Art.flat(Color("#FFA62B"), 0.6))
	for s in [-1.0, 1.0]:
		Art.mesh_box(d, Vector3(s * 0.05, 0.24, -0.29), Vector3(0.025, 0.025, 0.01), Art.flat(Color("#1B1F3B"), 0.4))
	return d


## Droppit Lake: a pond big enough for a jetty, a rowing boat and the ducks (who didn't move).
static func _lake(c: Dictionary, r: Rect2) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var inner := r.grow(-SW)
	var ctr := inner.get_center()
	var lc := ctr + Vector2(0.0, -1.5)
	var rad := Vector2(15.0, 11.0)
	# a paved promenade round it, a sandy shore, then the water
	c["no_grass_round"].append(Rect2(lc - rad - Vector2(4.8, 4.8), (rad + Vector2(4.8, 4.8)) * 2.0))
	_ellipse(root, lc, rad + Vector2(4.6, 4.6), 0.016, c["paving"])
	_ellipse(root, lc, rad + Vector2(1.6, 1.6), 0.022, c["grass_dark"])
	_ellipse(root, lc, rad + Vector2(0.7, 0.7), 0.028, Art.flat(Color("#DCC896"), 0.95))
	_ellipse(root, lc, rad, 0.036, _water_mat())
	# paths in from the four sides
	_flat(c, Rect2(lc.x - 1.6, lc.y + rad.y + 4.0, 3.2, inner.end.y - (lc.y + rad.y + 4.0)), 0.02, c["paving"])
	_flat(c, Rect2(lc.x - 1.6, inner.position.y, 3.2, lc.y - rad.y - 4.0 - inner.position.y), 0.02, c["paving"])
	_flat(c, Rect2(inner.position.x, lc.y - 1.6, lc.x - rad.x - 4.0 - inner.position.x, 3.2), 0.02, c["paving"])
	_flat(c, Rect2(lc.x + rad.x + 4.0, lc.y - 1.6, inner.end.x - (lc.x + rad.x + 4.0), 3.2), 0.02, c["paving"])
	# the jetty, out from the south shore (a gentle slope up onto it, so you can walk out)
	var wood := Art.surface("wood", 2.0, Color(0.85, 0.72, 0.55))
	var post := Art.flat(Color("#5B4632"), 0.9)
	var jx := lc.x + 5.0
	var z0 := lc.y + rad.y * 0.92 + 2.6
	var z1 := lc.y + 2.0
	var ramp := Basis(Vector3.RIGHT, atan2(0.28, 2.6))
	Art.solid(root, Vector3(jx, 0.17, z0 + 1.3), Vector3(2.2, 0.12, 2.65), wood, ramp)
	Art.solid(root, Vector3(jx, 0.34, (z0 + z1) * 0.5), Vector3(2.2, 0.12, z0 - z1), wood)
	var pz := z1 + 0.3
	while pz < z0:
		for s in [-1.0, 1.0]:
			Art.solid(root, Vector3(jx + s * 1.0, 0.2, pz), Vector3(0.18, 0.55, 0.18), post)
		pz += 2.2
	for s in [-1.0, 1.0]:
		Art.solid(root, Vector3(jx + s * 1.0, 0.75, z1 + 0.1), Vector3(0.14, 0.8, 0.14), post)
	# a rowing boat tied up at the end
	var boat := Node3D.new()
	boat.position = Vector3(jx - 2.4, 0.05, z1 + 1.2)
	boat.rotation = Vector3(0.0, 0.18, 0.03)
	root.add_child(boat)
	var hull := Art.flat(Color("#D64545"), 0.55)
	Art.mesh_box(boat, Vector3(0, 0.2, 0.2), Vector3(1.3, 0.42, 2.4), hull)
	var bow := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.3, 0.9, 0.42)
	bow.mesh = pm
	bow.material_override = hull
	bow.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.2, -1.45))
	boat.add_child(bow)
	Art.mesh_box(boat, Vector3(0, 0.415, 0.2), Vector3(1.1, 0.02, 2.2), Art.flat(Color("#6B4A2F"), 0.9))
	Art.mesh_box(boat, Vector3(0, 0.43, -0.4), Vector3(1.24, 0.05, 0.3), wood)
	Art.mesh_box(boat, Vector3(0, 0.43, 0.8), Vector3(1.24, 0.05, 0.3), wood)
	Art.mesh_box(boat, Vector3(0, 0.44, 1.38), Vector3(1.32, 0.06, 0.06), Art.flat(Color("#FFFFFF"), 0.5))
	for s in [-1.0, 1.0]:
		Art.mesh_box(boat, Vector3(s * 0.75, 0.5, 0.1), Vector3(0.06, 0.05, 2.1), wood, Basis(Vector3.UP, s * 0.12))
	var floats := StaticBody3D.new()
	floats.transform = boat.transform
	Art.shape_box(floats, Vector3(0, 0.22, -0.1), Vector3(1.3, 0.44, 3.1))
	_is(floats, "wood", ["burst", 2.5, 110.0, Vector3i(2, 1, 3)])
	floats.set_meta("drawn", [boat])
	root.add_child(floats)
	# ducks, slowly going round
	var rides := Rides.new()
	rides.name = "Ducks"
	rides.position = Vector3(lc.x, 0.04, lc.y)
	root.add_child(rides)
	var ring := Node3D.new()
	rides.add_child(ring)
	rides.ducks = ring
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf_range(-0.2, 0.2)
		var rr := rng.randf_range(4.0, 8.5)
		var dk := _duck(ring, Vector3(cos(a) * rr, 0.06, sin(a) * rr), PI - a, k % 3 == 0)
		var like: Array = rides.duck_list.filter(func(d): return d[2] == (k % 3 == 0))
		if like.is_empty():
			Art.weld(dk)
		else:
			for part in dk.get_children():
				part.free()
			for part: Node in like[0][0].get_children():
				dk.add_child(part.duplicate())      # (the same mesh: they're drawn together)
		rides.duck_list.append([dk, rng.randf() * TAU, k % 3 == 0])
	# lily pads
	var pad := Art.flat(Color("#4E9A4A"), 0.7)
	for k in 12:
		var a := rng.randf() * TAU
		var q := lc + Vector2(cos(a) * rad.x, sin(a) * rad.y) * rng.randf_range(0.55, 0.88)
		var lpad := _ellipse(root, q, Vector2.ONE * rng.randf_range(0.35, 0.6), 0.046, pad)
		lpad.remove_meta("keep")
	# reeds round the shore
	var stems: Array = []
	var tops: Array = []
	for k in 10:
		var a := TAU * k / 10.0 + rng.randf_range(-0.2, 0.2)
		var base := lc + Vector2(cos(a) * rad.x, sin(a) * rad.y) * 0.96
		for i in rng.randi_range(7, 12):
			var p := base + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8))
			var h := rng.randf_range(0.8, 1.5)
			var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.12))
			stems.append(Transform3D(tilt.scaled(Vector3(1, h, 1)), _v(p, h * 0.5)))
			if rng.randf() < 0.5:
				tops.append(Transform3D(tilt, _v(p, h) + tilt * Vector3(0, -0.05, 0)))
	var sm := CylinderMesh.new()
	sm.top_radius = 0.012
	sm.bottom_radius = 0.022
	sm.height = 1.0
	sm.radial_segments = 4
	sm.rings = 1
	var tm := CapsuleMesh.new()
	tm.radius = 0.045
	tm.height = 0.3
	tm.radial_segments = 6
	tm.rings = 2
	for spec in [[stems, sm, Art.flat(Color("#5E8C3A"), 0.8)], [tops, tm, Art.flat(Color("#6B4226"), 0.9)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = spec[1]
		mm.instance_count = spec[0].size()
		for i in spec[0].size():
			mm.set_instance_transform(i, spec[0][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = spec[2]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 90.0 * draw_k()
		root.add_child(mmi)
	# benches round the promenade, facing the water; trees round the edge
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		if absf(sin(a)) > 0.97 or absf(cos(a)) > 0.97:
			continue
		var p := lc + Vector2(cos(a) * (rad.x + 3.4), sin(a) * (rad.y + 3.4))
		var to_water := Vector3(lc.x - p.x, 0, lc.y - p.y).normalized()
		_prop(c, "bench", _v(p), _yaw_model(-to_water), Vector3(1.7, 0.48, 0.55), 70.0)
	var edge := inner.grow(-2.0)
	for k in 6:
		for side in 4:
			var tt := (k + 0.5) / 6.0
			var p: Vector2
			match side:
				0: p = Vector2(edge.position.x + edge.size.x * tt, edge.position.y)
				1: p = Vector2(edge.position.x + edge.size.x * tt, edge.end.y)
				2: p = Vector2(edge.position.x, edge.position.y + edge.size.y * tt)
				_: p = Vector2(edge.end.x, edge.position.y + edge.size.y * tt)
			if absf(p.x - lc.x) < 3.5 or absf(p.y - lc.y) < 3.5:
				continue
			_prop(c, "tree", _v(p), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 140.0)
	_junk(c, Transform3D(), "sign_lake", lc.x - 4.2, lc.y + rad.y + 5.6, Vector3(0, 0, 1), 160.0)
	_prop(c, "trash_can", _v(Vector2(lc.x + 2.6, inner.end.y - 3.0)), 0.0, Vector3(0.6, 0.96, 0.6), 60.0)


## The Fairly Fun Fair: a Ferris wheel you can see from across town, a carousel, snack stands.
static func _fair(c: Dictionary, r: Rect2) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var inner := r.grow(-SW)
	var ctr := inner.get_center()
	var rides := Rides.new()
	rides.name = "Fair"
	rides.position = Vector3(ctr.x, 0, ctr.y)
	root.add_child(rides)
	_flat(c, Rect2(inner.position.x, ctr.y - 1.6, inner.size.x, 3.2), 0.022, c["paving"])
	_flat(c, Rect2(ctr.x - 1.6, inner.position.y, 3.2, inner.size.y), 0.022, c["paving"])
	var steel := Art.flat(Color("#EEF1F6"), 0.35, 0.5)
	var bulb := Art.glow(Color("#FFE7A0"), 1.4)
	# --- the Ferris wheel, in the north half, its face toward the street
	var hub_pos := Vector3(ctr.x + 6.0, 13.0, inner.position.y + 7.5)
	for s in [-1.0, 1.0]:
		for lx in [-1.0, 1.0]:
			_beam(root, Vector3(hub_pos.x + lx * 5.6, 0.0, hub_pos.z + s * 1.9), Vector3(hub_pos.x, hub_pos.y, hub_pos.z + s * 1.25), 0.4, steel, true)
		Art.mesh_box(root, Vector3(hub_pos.x, 4.5, hub_pos.z + s * 1.75), Vector3(7.2, 0.25, 0.25), steel)
	var axle := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.radial_segments = 24
	am.rings = 1
	am.top_radius = 0.45
	am.bottom_radius = 0.45
	am.height = 3.0
	axle.mesh = am
	axle.material_override = Art.flat(Color("#E63946"), 0.5)
	axle.rotation.x = PI / 2
	axle.position = hub_pos
	root.add_child(axle)
	var hub := Node3D.new()
	hub.position = hub_pos - rides.position
	rides.add_child(hub)
	var wheel := Node3D.new()
	hub.add_child(wheel)
	rides.wheel = wheel
	rides.wheel_r = 10.4
	rides.wheel_speed = 0.11
	var bulbs: Array = []
	for zs in [-0.75, 0.75]:
		var rim := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 10.25
		tor.outer_radius = 10.55
		tor.rings = 48
		tor.ring_segments = 6
		rim.mesh = tor
		rim.rotation.x = PI / 2
		rim.position.z = zs
		rim.material_override = steel
		wheel.add_child(rim)
		var tor2 := TorusMesh.new()
		tor2.inner_radius = 6.6
		tor2.outer_radius = 6.8
		tor2.rings = 32
		tor2.ring_segments = 5
		var rim2 := MeshInstance3D.new()
		rim2.mesh = tor2
		rim2.rotation.x = PI / 2
		rim2.position.z = zs
		rim2.material_override = steel
		wheel.add_child(rim2)
		for k in 16:
			var a := TAU * k / 16.0
			var spoke := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(10.4, 0.13, 0.13)
			spoke.mesh = bm
			spoke.material_override = steel
			spoke.position = Vector3(cos(a) * 5.2, sin(a) * 5.2, zs)
			spoke.rotation.z = a
			wheel.add_child(spoke)
		for k in 48:
			var a := TAU * k / 48.0
			bulbs.append(Transform3D(Basis(), Vector3(cos(a) * 10.4, sin(a) * 10.4, zs * 1.22)))
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	var bs := SphereMesh.new()
	bs.radius = 0.13
	bs.height = 0.26
	bs.radial_segments = 6
	bs.rings = 3
	bmm.mesh = bs
	bmm.instance_count = bulbs.size()
	for i in bulbs.size():
		bmm.set_instance_transform(i, bulbs[i])
	var bmi := MultiMeshInstance3D.new()
	bmi.multimesh = bmm
	bmi.material_override = bulb
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel.add_child(bmi)
	# (seen from across town, so the far-fade pass leaves these alone)
	Art.weld(wheel).set_meta("landmark", true)
	wheel.get_node("Shadow").set_meta("landmark", true)
	var cab_cols := ["#E63946", "#2A9D8F", "#FFC93C", "#3D5A80", "#F26CA7", "#2DA44E"]
	var cabs: Array = []
	for k in 12:
		var cab := Node3D.new()
		hub.add_child(cab)
		if k >= cab_cols.size():
			for part: Node in (cabs[k % cab_cols.size()] as Node3D).get_children():
				cab.add_child(part.duplicate())      # (the same mesh: they're drawn together)
		else:
			var col := Art.flat(Color(cab_cols[k]), 0.5)
			for part in [[Vector3(0, -0.45, 0), Vector3(0.08, 0.9, 0.08), steel], [Vector3(0, -0.95, 0), Vector3(1.6, 0.14, 1.1), col],
					[Vector3(0, -1.75, 0), Vector3(1.3, 0.9, 0.95), col], [Vector3(0, -1.52, 0), Vector3(1.32, 0.4, 0.8), Art.flat(Color("#BFE3F2"), 0.15)],
					[Vector3(0, -2.24, 0), Vector3(1.4, 0.1, 1.0), steel]]:
				Art.mesh_box(cab, part[0], part[1], part[2])
			Art.weld(cab)
			for n in cab.get_children():
				n.set_meta("landmark", true)
			cabs.append(cab)
		rides.cabins.append([cab, TAU * k / 12.0])
		cab.position = Vector3(cos(TAU * k / 12.0) * 10.4, sin(TAU * k / 12.0) * 10.4, 0.0)
		rides.solid(cab, [[Vector3(0, -1.6, 0), Vector3(1.45, 1.45, 1.05)]])
	# the boarding deck under it
	Art.solid(root, Vector3(hub_pos.x, 0.15, hub_pos.z), Vector3(3.0, 0.3, 2.6), Art.flat(Color("#3D5A80"), 0.6))
	_junk(c, Transform3D(), "sign_wheel", hub_pos.x + 3.6, hub_pos.z + 2.6, Vector3(0, 0, 1), 160.0)
	# --- the carousel, in the south-west quarter
	var cpos := Vector3(ctr.x - 11.0, 0.0, ctr.y + 11.0)
	c["no_grass_round"].append(Rect2(cpos.x - 6.0, cpos.z - 6.0, 12.0, 12.0))
	var base := StaticBody3D.new()
	var bcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 5.6
	cyl.height = 0.3
	bcs.shape = cyl
	base.add_child(bcs)
	base.position = cpos + Vector3(0, 0.15, 0)
	root.add_child(base)
	var bmesh := MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 5.6
	bcm.bottom_radius = 5.7
	bcm.height = 0.3
	bcm.radial_segments = 32
	bmesh.mesh = bcm
	bmesh.material_override = Art.flat(Color("#F4F1EA"), 0.6)
	base.add_child(bmesh)
	var car := Node3D.new()
	car.position = cpos - rides.position
	rides.add_child(car)
	rides.carousel = car
	var gold := Art.flat(Color("#E9B949"), 0.3, 0.7)
	var deck := MeshInstance3D.new()
	var dcm := CylinderMesh.new()
	dcm.top_radius = 5.2
	dcm.bottom_radius = 5.2
	dcm.height = 0.12
	dcm.radial_segments = 32
	deck.mesh = dcm
	deck.material_override = Art.flat(Color("#B5543C"), 0.7)
	deck.position.y = 0.36
	car.add_child(deck)
	var pole := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.radial_segments = 24
	pcm.rings = 1
	pcm.top_radius = 0.5
	pcm.bottom_radius = 0.5
	pcm.height = 4.4
	pole.mesh = pcm
	pole.material_override = gold
	pole.position.y = 2.5
	car.add_child(pole)
	var roof := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 0.3
	rcm.bottom_radius = 6.0
	rcm.height = 1.9
	rcm.radial_segments = 16
	roof.mesh = rcm
	roof.material_override = Art.flat(Color("#E63946"), 0.55)
	roof.position.y = 5.55
	car.add_child(roof)
	var val := MeshInstance3D.new()
	var vcm := CylinderMesh.new()
	vcm.top_radius = 6.0
	vcm.bottom_radius = 6.0
	vcm.height = 0.55
	vcm.radial_segments = 16
	val.mesh = vcm
	val.material_override = Art.flat(Color("#FFF6E5"), 0.6)
	val.position.y = 4.35
	car.add_child(val)
	var fin := MeshInstance3D.new()
	var fsm := SphereMesh.new()
	fsm.radial_segments = 16
	fsm.rings = 8
	fsm.radius = 0.35
	fsm.height = 0.7
	fin.mesh = fsm
	fin.material_override = gold
	fin.position.y = 6.7
	car.add_child(fin)
	var horse_cols := ["#FFFFFF", "#F2C6A0", "#9FD8E8", "#F7B2C4"]
	var herd: Array = []
	for k in 8:
		var a := TAU * k / 8.0
		var hp := Vector3(cos(a) * 3.9, 0.0, sin(a) * 3.9)
		var hpole := MeshInstance3D.new()
		var hpm := CylinderMesh.new()
		hpm.radial_segments = 10
		hpm.rings = 1
		hpm.top_radius = 0.05
		hpm.bottom_radius = 0.05
		hpm.height = 3.7
		hpole.mesh = hpm
		hpole.material_override = gold
		hpole.position = hp + Vector3(0, 2.25, 0)
		car.add_child(hpole)
		var horse := Node3D.new()
		horse.position = hp + Vector3(0, 1.4, 0)
		horse.rotation.y = -a  # nose along the way round
		car.add_child(horse)
		rides.horses.append([horse, k * 1.3, 1.4])
		if k >= horse_cols.size():
			for part: Node in (herd[k % horse_cols.size()] as Node3D).get_children():
				horse.add_child(part.duplicate())
			continue
		herd.append(horse)
		var hc := Art.flat(Color(horse_cols[k]), 0.5)
		Art.mesh_box(horse, Vector3(0, 0, 0), Vector3(0.42, 0.5, 1.3), hc)
		Art.mesh_box(horse, Vector3(0, 0.45, -0.62), Vector3(0.3, 0.55, 0.32), hc, Basis(Vector3.RIGHT, 0.35))
		Art.mesh_box(horse, Vector3(0, 0.55, -0.86), Vector3(0.24, 0.24, 0.36), hc)
		Art.mesh_box(horse, Vector3(0, 0.3, -0.48), Vector3(0.08, 0.5, 0.3), Art.flat(Color("#6B4226"), 0.8))
		Art.mesh_box(horse, Vector3(0, 0.27, 0.05), Vector3(0.46, 0.08, 0.5), Art.flat(Color("#E63946"), 0.5))
		for lz in [-0.45, 0.45]:
			Art.mesh_box(horse, Vector3(0, -0.5, lz), Vector3(0.12, 0.6, 0.12), hc, Basis(Vector3.RIGHT, lz * 0.9))
		Art.weld(horse)
	Art.weld(car, rides.horses.map(func(h): return h[0]))
	var hard: Array = [[Vector3(0, 2.5, 0), Vector3(0.9, 4.4, 0.9)]]
	for h in rides.horses:
		var hn: Node3D = h[0]
		hard.append([hn.position + hn.basis * Vector3(0, -0.05, -0.1), Vector3(0.44, 1.3, 1.6), hn.basis])
	rides.solid(car, hard)
	# --- snack stands down the east side of the south half
	var stands := [["CORN DOGS", "#FFC93C"], ["COTTON CANDY", "#FF9EC4"], ["HOOK-A-DUCK", "#4FC3F7"], ["DEEP-FRIED BUTTER", "#FF7A1A"]]
	var counter := Art.flat(Color("#F4F1EA"), 0.6)
	for k in stands.size():
		var sp := Vector3(ctr.x + 9.5, 0.0, ctr.y + 5.0 + k * 4.6)
		var col := Art.flat(Color(stands[k][1]), 0.5)
		Art.solid(root, sp + Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 3.4), counter)
		Art.solid(root, sp + Vector3(2.0, 1.3, 0), Vector3(0.2, 2.6, 3.6), col)
		for s in [-1.0, 1.0]:
			_is(Art.solid(root, sp + Vector3(1.0, 1.3, s * 1.75), Vector3(2.1, 2.6, 0.12), col), "wood")
			Art.mesh_box(root, sp + Vector3(-0.4, 1.8, s * 1.7), Vector3(0.1, 1.4, 0.1), counter)
		for st in 4:
			var stripe := col if st % 2 == 0 else counter
			Art.mesh_box(root, sp + Vector3(0.95, 2.72, -1.35 + st * 0.9), Vector3(2.9, 0.12, 0.9), stripe, Basis(Vector3.FORWARD, -0.18))
		var l := Art.label(root, sp + Vector3(-0.47, 1.25, 0), stands[k][0], 32, Color("#1B1F3B"), false)
		l.rotation.y = -PI / 2
		l.outline_size = 0
		_fade(l, 50.0)
	# --- the high striker: hit the pad, ring the bell (strikers.gd)
	var hs := Vector3(ctr.x + 4.5, 0.0, ctr.y + 16.0)
	preload("res://scripts/strikers.gd").add(c, hs, PI)
	# --- the gate on the street side
	var gz := inner.end.y - 0.4
	c["no_props"].append(Rect2(ctr.x - 3.5, r.end.y - 4.0, 7.0, 6.0))
	for s in [-1.0, 1.0]:
		Art.solid(root, Vector3(ctr.x + s * 2.7, 2.6, gz), Vector3(0.4, 5.2, 0.4), Art.flat(Color("#E63946"), 0.5))
	Art.mesh_box(root, Vector3(ctr.x, 5.3, gz), Vector3(6.2, 1.0, 0.25), Art.flat(Color("#FFF6E5"), 0.6))
	for k in 13:
		Art.mesh_box(root, Vector3(ctr.x - 3.0 + k * 0.5, 5.86, gz), Vector3(0.14, 0.14, 0.14), bulb)
	var gl := Art.label(root, Vector3(ctr.x, 5.3, gz + 0.14), "FAIRLY FUN FAIR", 48, Color("#E63946"), false)
	gl.outline_size = 0
	_fade(gl, 90.0)
	var gl2 := Art.label(root, Vector3(ctr.x, 5.3, gz - 0.14), "COME AGAIN (PLEASE)", 40, Color("#E63946"), false)
	gl2.rotation.y = PI
	gl2.outline_size = 0
	_fade(gl2, 90.0)
	# benches and bins along the paths
	for s in [-1.0, 1.0]:
		_prop(c, "bench", _v(ctr + Vector2(s * 6.5, -2.4)), 0.0, Vector3(1.7, 0.48, 0.55), 70.0)
		_prop(c, "trash_can", _v(ctr + Vector2(s * 8.5, 2.4)), 0.0, Vector3(0.6, 0.96, 0.6), 60.0)
	for k in 4:
		_prop(c, "tree", _v(Vector2(inner.position.x + 3.0, inner.position.y + 4.0 + k * 6.0)), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 140.0)


## The skate park: concrete, kickers, a table-top, a rail and quarter pipes. Officially for
## skateboards. The truck fits. The truck should not fit.
static func _skate(c: Dictionary, r: Rect2) -> void:
	var root: Node3D = c["root"]
	var inner := r.grow(-SW)
	var ctr := inner.get_center()
	var conc := Art.surface("concrete", 3.0, Color(0.93, 0.93, 0.95))
	# painted ramps, so they read from across the park
	var blue := Art.surface("concrete", 2.0, Color(0.45, 0.66, 1.0))
	var coral := Art.surface("concrete", 2.0, Color(1.0, 0.5, 0.45))
	var teal := Art.surface("concrete", 2.0, Color(0.35, 0.85, 0.78))
	var yellow := Art.surface("concrete", 2.0, Color(1.0, 0.85, 0.35))
	_flat(c, inner, 0.014, conc)
	# a painted border and a big tag on the ground
	var paint := Art.flat(Color("#FFC93C"), 0.6)
	var b := inner.grow(-1.2)
	for spec in [[Vector3(b.get_center().x, 0.02, b.position.y), Vector3(b.size.x, 0.01, 0.3)], [Vector3(b.get_center().x, 0.02, b.end.y), Vector3(b.size.x, 0.01, 0.3)],
			[Vector3(b.position.x, 0.02, b.get_center().y), Vector3(0.3, 0.01, b.size.y)], [Vector3(b.end.x, 0.02, b.get_center().y), Vector3(0.3, 0.01, b.size.y)]]:
		Art.mesh_box(root, spec[0], spec[1], paint)
	var tag := Art.label(root, Vector3(ctr.x - 2.0, 0.03, ctr.y + 2.5), "SKATE OR DON'T", 96, Color("#FF4FA3"), false)
	tag.rotation = Vector3(-PI / 2, 0.0, 0.08)
	tag.pixel_size = 0.03
	tag.outline_size = 14
	tag.outline_modulate = Color("#1B1F3B")
	_fade(tag, 90.0)
	# the table-top along x: up, along, down (slow: drive over it; fast: fly)
	var tz := ctr.y - 9.0
	_wedge(c, Vector3(ctr.x - 10.0, 0, tz), 0.0, Vector3(7.0, 1.4, 5.0), blue)
	Art.solid(root, Vector3(ctr.x - 3.0, 0.7, tz), Vector3(7.0, 1.4, 5.0), blue)
	_wedge(c, Vector3(ctr.x + 4.0, 0, tz), PI, Vector3(7.0, 1.4, 5.0), blue)
	Art.mesh_box(root, Vector3(ctr.x - 3.0, 1.41, tz), Vector3(7.0, 0.02, 5.0), Art.flat(Color("#E8ECF2"), 0.8))
	# the mega ramp: in off the east street, a long kicker into the open (the landing is "the ground")
	_wedge(c, Vector3(ctr.x + 15.5, 0, ctr.y + 6.0), PI, Vector3(9.0, 2.1, 5.0), coral)
	c["no_props"].append(Rect2(r.end.x - 5.0, ctr.y + 2.0, 7.0, 8.0))
	# quarter pipes along the back
	for k in 3:
		_wedge(c, Vector3(ctr.x - 14.0 + k * 9.0, 0, inner.position.y + 2.2), PI / 2, Vector3(3.6, 2.4, 8.4), teal)
	# a grind rail and a little pyramid
	var steel := Art.flat(Color("#C9CDD3"), 0.3, 0.8)
	Art.solid(root, Vector3(ctr.x - 2.0, 0.55, ctr.y + 15.0), Vector3(10.0, 0.08, 0.08), steel)
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, Vector3(ctr.x - 2.0 + s * 4.5, 0.27, ctr.y + 15.0), Vector3(0.08, 0.55, 0.08), steel)
	var pyr := Vector3(ctr.x - 14.0, 0, ctr.y + 15.0)
	Art.solid(root, pyr + Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 3.0), yellow)
	for k in 4:
		var yaw := PI / 2 * k
		var out := Basis(Vector3.UP, yaw) * Vector3(-3.0, 0, 0)
		_wedge(c, pyr + out, yaw, Vector3(3.0, 0.9, 3.0), yellow)
	# graffiti
	var tags := [["SEND IT", "#FF4FA3"], ["NO TRUCKS", "#2DD4BF"], ["FRAGILE?", "#FFC93C"], ["LIFT WITH\nYOUR LEGS", "#8BE04E"]]
	for k in 3:
		# painted on the slope of each quarter pipe
		var gx := ctr.x - 14.0 + k * 9.0
		var g := Art.label(root, Vector3(gx, 1.22, inner.position.y + 2.22), tags[k][0], 72, Color(tags[k][1]), false)
		g.rotation.x = -atan2(3.6, 2.4)
		g.pixel_size = 0.016
		g.outline_size = 10
		g.outline_modulate = Color("#1B1F3B")
		_fade(g, 70.0)
	var g4 := Art.label(root, Vector3(ctr.x - 3.0, 0.7, tz + 2.53), tags[3][0], 44, Color(tags[3][1]), false)
	g4.pixel_size = 0.012
	g4.outline_size = 8
	g4.outline_modulate = Color("#1B1F3B")
	_fade(g4, 60.0)
	_junk(c, Transform3D(), "sign_skate", ctr.x, inner.end.y - 1.0, Vector3(0, 0, 1), 160.0)
