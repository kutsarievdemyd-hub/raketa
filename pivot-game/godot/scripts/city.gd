## The open city around 9 Higgins St.: a grid of streets, blocks of shops and flats, two parks,
## and the suburb on Maple Lane where Mrs. Higgins' old house (the pickup) is.
## Everything is generated from a fixed seed, so host and clients build the same city.
## Axes as in level.gd: y up, the Higgins building's front at z = 0, Higgins St. runs along x at z = 9.3.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Traffic = preload("res://scripts/traffic.gd")
const People = preload("res://scripts/people.gd")
const Fx = preload("res://scripts/fx.gd")
const Birds = preload("res://scripts/birds.gd")
const Litter = preload("res://scripts/litter.gd")
const Breakage = preload("res://scripts/breakage.gd")
const Cars = preload("res://scripts/cars.gd")
const Rides = preload("res://scripts/rides.gd")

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
	Breakage.reset()
	_win_mats.clear()
	# anything that can end up in a wall the truck goes through uses a "holed" material
	var c := {
		"rng": rng,
		"root": root,
		"paving": Art.surface("paving", 2.4),
		"grass": Art.surface("grass", 3.0),
		"grass_dark": Art.surface("grass", 3.0, Color(0.86, 0.93, 0.84)),
		"asphalt": Art.surface("asphalt", 6.0),
		"curb": Art.flat(Color("#C9C4B8"), 0.8),
		"paint": Art.flat(Color("#F2EEE3"), 0.6),
		"yellow": Art.flat(Color("#FFC93C"), 0.5),
		"dark": Art.holed(Art.flat(Color("#2B2F36"), 0.6)),
		"trim": Art.holed(Art.flat(Color("#F4F1EA"), 0.6)),
		"hedge": Art.surface("grass", 1.2, Color(0.55, 0.85, 0.5)),
		"roof": Art.surface("concrete", 2.0, Color(0.62, 0.62, 0.66)),
		"walls": [
			Art.surface("plaster", 3.0, Color(0.78, 0.86, 0.95)), Art.surface("plaster", 3.0, Color(0.98, 0.85, 0.7)),
			Art.surface("plaster", 3.0, Color(0.95, 0.75, 0.78)), Art.surface("plaster", 3.0, Color(0.8, 0.92, 0.78)),
			Art.surface("plaster", 3.0, Color(1.0, 0.95, 0.8)), Art.surface("brick", 2.0, Color(1, 1, 1)),
			Art.surface("brick", 2.0, Color(0.85, 0.85, 0.9)), Art.surface("brick", 2.0, Color(1.0, 0.8, 0.7)),
			Art.surface("plaster", 3.0, Color(0.85, 0.8, 0.95)), Art.surface("concrete", 3.0, Color(0.95, 0.95, 0.95)),
		].map(func(m: Material) -> Material: return Art.holed(m)),
		# multimesh batches: name -> Array[Transform3D]
		"win_frame": [], "win_lit": [], "win_dark": [], "win_sky": [], "win_curtain": [],
		"dash": [], "zebra": [], "tuft": [], "lawns": [], "no_grass": [], "no_grass_round": [],
		"sill": [], "ac": [], "flower": [], "bal_slab": [], "bal_rail": [], "bal_side": [],
		"fe_plat": [], "fe_rail": [], "fe_stair": [], "line": [],
		"no_props": [
			Rect2(-150.0, 72.0, 22.0, 11.0),  # the truck and the pickup lawn
			Rect2(-150.0, 73.3, 60.0, 6.0),  # no parked cars right in front of the truck
			Rect2(-34.0, -2.0, 54.0, 20.0),  # the Higgins front (level.gd dresses it)
		],
		"shop_i": 0,
		"shop_windows": [],
		"bendables": [],
		"markers": [],
		"houses": [],
		"buildings": [],  # everything the truck can knock a hole into (Breakage)
	}
	_ground(c)
	_roads(c)
	for i in 4:
		for j in 4:
			_block(c, i, j)
	# the newer districts: own random stream and shop names, so the old town stays as it was
	var main_rng := rng
	var drng := RandomNumberGenerator.new()
	drng.seed = 4242
	c["rng"] = drng
	c["shops"] = SHOPS2
	var old_shop_i: int = c["shop_i"]
	c["shop_i"] = 0
	for e in NEW_BLOCKS:
		_block(c, e[0], e[1], e[2])
	# and the outer ring
	var orng := RandomNumberGenerator.new()
	orng.seed = 6464
	c["rng"] = orng
	c["shops"] = SHOPS3
	c["shop_i"] = 0
	for e in OUTER_BLOCKS:
		_block(c, e[0], e[1], e[2])
	c["rng"] = main_rng
	c.erase("shops")
	c["shop_i"] = old_shop_i
	_outskirts(c)
	_route_details(c)
	_pickup(c)
	_markers(c)
	_flush(c)
	_lod_pass(root)
	_instance_pass(root)
	# traffic around most blocks (not the pickup's or the Higgins block: the truck parks there)
	var tr := Traffic.new()
	tr.name = "Traffic"
	tr.bumps = BUMPS
	root.add_child(tr)
	for i in 4:
		for j in 4:
			if (i == 0 and j == 3) or (i == 2 and j == 1) or (i == 2 and j == 2):
				continue
			tr.add_loop(_block_rect(i, j), 1 + (rng.randi() % 2), rng)
	var nrng := RandomNumberGenerator.new()
	nrng.seed = 5151
	for e in NEW_BLOCKS:
		tr.add_loop(_block_rect(e[0], e[1]), 1 + (nrng.randi() % 2), nrng)
	var orng2 := RandomNumberGenerator.new()
	orng2.seed = 7272
	for e in OUTER_BLOCKS:
		tr.add_loop(_block_rect(e[0], e[1]), 1 + (orng2.randi() % 2), orng2)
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
			ppl.add_loop(_block_rect(i, j), 2 + (rng.randi() % 2), rng)
	var prng := RandomNumberGenerator.new()
	prng.seed = 6161
	for e in NEW_BLOCKS:
		ppl.add_loop(_block_rect(e[0], e[1]), 2 + (prng.randi() % 2), prng)
	var prng2 := RandomNumberGenerator.new()
	prng2.seed = 6262
	for e in OUTER_BLOCKS:
		ppl.add_loop(_block_rect(e[0], e[1]), 2 + (prng2.randi() % 2), prng2)
	return {"markers": c["markers"], "houses": c["houses"], "traffic": tr, "people": ppl, "shops": c["shop_windows"], "bendables": c["bendables"],
		"buildings": c["buildings"]}


## A building the truck can drive into: its collider box, footprint and wall material.
static func _register(c: Dictionary, body: StaticBody3D, rect: Rect2, h: float, kind: String, wall: Material) -> Dictionary:
	var e := {"rect": rect, "lo": Vector3(rect.position.x, 0.0, rect.position.y), "hi": Vector3(rect.end.x, h, rect.end.y),
		"body": body, "kind": kind, "wall": wall, "h": h}
	body.set_meta("building", c["buildings"].size())
	c["buildings"].append(e)
	return e


## Every material of a model swapped for its holed twin (suburban houses).
static func _holed_model(root: Node) -> Material:
	var wall: Material = null
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(s)
			if m == null:
				m = mesh.surface_get_material(s)
			if m == null:
				continue
			if wall == null and m.resource_name.begins_with("HouseWall"):
				wall = m
			mi.set_surface_override_material(s, Art.holed(m))
	return wall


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

static func _instance_pass(root: Node) -> void:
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
				var copy: Mesh = mi.mesh.duplicate()
				for k in mi.get_surface_override_material_count():
					var om := mi.get_surface_override_material(k)
					if om != null:
						copy.surface_set_material(k, om)
				_variant_meshes[vkey] = copy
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
	for key in groups:
		var list: Array = groups[key]
		if list.size() < 3:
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
		mmi.material_override = first.material_override
		mmi.cast_shadow = first.cast_shadow
		mmi.visibility_range_end = first.visibility_range_end
		mmi.visibility_range_end_margin = first.visibility_range_end_margin
		mmi.transform = off
		root.add_child(mmi)
		for e in list:
			(e[0] as Node).free()
		merged += list.size()
	# the rest are mostly one-of-a-kind boxes (each building has its own sizes): bake them
	# together per material and chunk. Their vertices existed once anyway, so memory stays put.
	var bakes := {}
	for e in leftovers:
		var mi: MeshInstance3D = e[0]
		if mi.mesh.get_surface_count() != 1:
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
		for e in list:
			st.append_from((e[0] as MeshInstance3D).mesh, 0, inv * (e[1] as Transform3D))
		var mi2 := MeshInstance3D.new()
		mi2.mesh = st.commit()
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


## Small things don't need to be drawn (or cast shadows) from across town: this cuts the
## draw calls a lot. Runs once over everything the city just built.
static func _lod_pass(root: Node) -> void:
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
		var cur := mi.visibility_range_end if mi.visibility_range_end > 0.0 else INF
		var want := INF
		if longest < 0.35:
			want = 35.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif longest < 1.2:
			want = 60.0
			if longest < 0.6:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif longest < 3.0:
			want = 100.0
		elif longest < 8.0:
			want = 150.0
		if want < cur:
			mi.visibility_range_end = want
			mi.visibility_range_end_margin = 4.0


static func _fade(node: Node, dist: float) -> void:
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
}
const CLANGY := ["mailbox_blue", "news_box", "barrier", "trash_can", "bicycle", "coat_rack", "shopping_cart", "gas_pump", "stroller"]


static func _prop(c: Dictionary, model_name: String, pos: Vector3, yaw: float, collider: Vector3 = Vector3.ZERO, fade: float = 110.0) -> Node3D:
	var root: Node3D = c["root"]
	if collider != Vector3.ZERO and KNOCKABLE.get(model_name, 0.0) > 0.0:
		return _knockable(c, model_name, pos, yaw, collider, fade)
	var p := Art.model(model_name)
	p.position = pos
	p.rotation.y = yaw
	root.add_child(p)
	_fade(p, fade)
	if model_name in ["street_lamp", "traffic_light"]:
		for g in p.find_children("*", "MeshInstance3D", true, false):
			g.set_meta("keep", true)
		c["bendables"].append(p)
	if model_name == "tree":
		var rng: RandomNumberGenerator = c["rng"]
		p.scale = Vector3.ONE * rng.randf_range(0.85, 1.35)
		_tint_tree(p, rng.randi() % TREE_TINTS.size())
	if collider != Vector3.ZERO:
		var b := Basis(Vector3.UP, yaw)
		Art.solid(root, pos + Vector3(0, collider.y * 0.5, 0), collider, null, b, false)
	return p


const TREE_TINTS := [
	[], ["#E07A2E", "#F2A541"], ["#F4A6C6", "#FFD1E3"], ["#8BC34A", "#B5D86A"], ["#2E7D32", "#43A047"], [], [],
]
static var _tree_mats: Dictionary = {}


## Leaves in a few seasons' worth of colours (shared materials, so it stays cheap).
static func _tint_tree(tree: Node, idx: int) -> void:
	var cols: Array = TREE_TINTS[idx]
	for mi in tree.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for sidx in mesh.get_surface_count():
			var sm: Material = mesh.surface_get_material(sidx)
			if sm == null or not (sm.resource_name in ["Leaf", "Leaf2"]):
				continue
			var key := "%d_%s" % [idx, sm.resource_name]
			if not _tree_mats.has(key):
				var base: Color = (sm as StandardMaterial3D).albedo_color
				if not cols.is_empty():
					base = Color(cols[0] if sm.resource_name == "Leaf" else cols[1])
				_tree_mats[key] = _leaf_material(base, (sm as StandardMaterial3D).roughness)
			mi.set_surface_override_material(sidx, _tree_mats[key])


static var _leaf_shader: Shader

## Leaves that sway in the wind (works for instanced trees too: the phase comes from the
## tree's world position, the bend grows with height above the trunk base).
static func _leaf_material(col: Color, rough: float) -> ShaderMaterial:
	if _leaf_shader == null:
		_leaf_shader = Shader.new()
		_leaf_shader.code = """
shader_type spatial;
uniform vec4 albedo : source_color = vec4(0.4, 0.7, 0.3, 1.0);
uniform float roughness = 0.85;
void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = origin.x * 0.37 + origin.z * 0.23;
	float h = max(VERTEX.y - 1.2, 0.0);
	float sway = sin(TIME * 1.3 + phase) * 0.045 + sin(TIME * 3.1 + phase * 2.0 + VERTEX.x * 2.0) * 0.012;
	VERTEX.x += sway * h;
	VERTEX.z += sway * 0.6 * h * cos(phase);
}
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _leaf_shader
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("roughness", rough)
	return m


static func _knockable(c: Dictionary, model_name: String, pos: Vector3, yaw: float, collider: Vector3, fade: float) -> Node3D:
	return _knock_node(c, Art.model(model_name), "Knock_" + model_name, KNOCKABLE[model_name], pos, yaw, collider, fade,
		"clang" if model_name in CLANGY else "bonk")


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
	Art.shape_box(b, Vector3(0, collider.y * 0.5, 0), collider)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = Vector3(0, collider.y * 0.4, 0)
	b.add_child(m)
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.set_meta("snd", snd)
	b.body_entered.connect(_on_knock.bind(b))
	b.set_meta("base", pos)
	c["root"].add_child(b)
	b.sleeping = true
	_fade(m, minf(fade, 55.0))
	if collider.y < 0.9:
		for g in m.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _on_knock(other: Node, b: RigidBody3D) -> void:
	var v := b.linear_velocity.length() + b.angular_velocity.length() * 0.3
	# pots break when they hit the floor (or a couch hits them)
	if b.name.begins_with("Knock_plant") and not b.has_meta("burst") and v > 3.2 and b.is_inside_tree():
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
	if b.name.begins_with("Knock_hydrant") and not b.has_meta("burst") and other is PhysicsBody3D \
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
	if b.name.begins_with("Knock_porta_potty") and not b.has_meta("yelled") and v > 2.2 and b.is_inside_tree():
		b.set_meta("yelled", true)
		var pw = b.get_tree().get_first_node_in_group("world")
		if pw != null and pw.has_method("say_at") and pw.voice != null and pw.voice.count("potty") > 0:
			pw.say_at(b.global_position + Vector3(0, 1.2, 0), "ped_m", "potty", "Someone inside", Color("#BFE3F5"))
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


## Little tufts of grass scattered over a lawn (one multimesh for the whole city).
static func _tufts(c: Dictionary, rect: Rect2, per_m2: float) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var n := int(rect.get_area() * per_m2)
	for i in n:
		var p := rect.position + rect.size * Vector2(rng.randf(), rng.randf())
		var sc := rng.randf_range(0.6, 1.4)
		c["tuft"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.6), sc)), _v(p, 0.02)))
	# (the thick grass comes later, from its own random numbers: the city's must not shift)
	c["lawns"].append(rect)


## Grass: clumps of curved blades swaying in the wind, thick on Settings > Graphics > High.
## Grouped in 24 m cells that fade out with distance, so only the lawns near you are drawn.
static func _grass(c: Dictionary, building_cells: Dictionary) -> void:
	var per_m2: float = [0.0, 1.1, 2.6][Net.gfx]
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
	var far: float = [45.0, 55.0, 70.0][Net.gfx]
	for key in cells:
		var list: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Grass"
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = far
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		c["root"].add_child(mmi)
	if Net.gfx >= 1:
		_flowers(c, building_cells)


## Not under the lake or the carousel.
static func _grass_ok(c: Dictionary, q: Vector2) -> bool:
	for r: Rect2 in c["no_grass"]:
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
		mmi.visibility_range_end = 45.0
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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
		# three segments that narrow and bend outwards: a little arc, not a cone
		var pts: Array = []
		for k in 4:
			var f := float(k) / 3.0
			pts.append([base + out * lean * f * f + Vector3(0, h * f, 0), w * (1.0 - f * 0.85), f])
		for k in 3:
			var a: Array = pts[k]
			var c2: Array = pts[k + 1]
			var a0: Vector3 = a[0] - side * a[1]
			var a1: Vector3 = a[0] + side * a[1]
			var b0: Vector3 = c2[0] - side * c2[1]
			var b1: Vector3 = c2[0] + side * c2[1]
			if k == 2:
				b0 = c2[0]
				b1 = c2[0]
			for v in [[a0, a[2]], [b0, c2[2]], [a1, a[2]], [a1, a[2]], [b0, c2[2]], [b1, c2[2]]]:
				st.set_color(Color(1, 1, 1, v[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	_clump = st.commit()
	return _clump


static func _grass_material() -> ShaderMaterial:
	if _grass_mat != null:
		return _grass_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 root_col : source_color = vec3(0.16, 0.36, 0.12);
uniform vec3 tip_col : source_color = vec3(0.55, 0.78, 0.28);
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


static var _win_shader: Shader = null


static var _win_mats: Dictionary = {}

static func _window_mat(lit: float, curtain: float) -> ShaderMaterial:
	if _win_shader == null:
		_win_shader = load("res://shaders/window.gdshader")
	var key := "%.2f_%.2f" % [lit, curtain]
	if _win_mats.has(key):
		return _win_mats[key]
	var m := ShaderMaterial.new()
	m.shader = _win_shader
	m.set_shader_parameter("lit", lit)
	m.set_shader_parameter("curtain", curtain)
	Art.register_holed(m)
	_win_mats[key] = m
	return m


static func _mm(c: Dictionary, key: String, mesh: Mesh, m: Material, shadows: bool = false) -> void:
	var xs: Array = c[key]
	if xs.is_empty():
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
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c["root"].add_child(mmi)


static func _box(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


static func _quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


static func _flush(c: Dictionary) -> void:
	_mm(c, "win_frame", _quad(Vector2(1.5, 1.8)), Art.holed(Art.flat(Color("#F4F1EA"), 0.5)))
	# windows look into little rooms (interior mapping shader), each one a bit different
	_mm(c, "win_lit", _quad(Vector2(1.2, 1.5)), _window_mat(1.0, 0.0))
	_mm(c, "win_dark", _quad(Vector2(1.2, 1.5)), _window_mat(0.0, 0.0))
	_mm(c, "win_sky", _quad(Vector2(1.2, 1.5)), _window_mat(0.15, 0.0))
	_mm(c, "win_curtain", _quad(Vector2(1.2, 1.5)), _window_mat(0.3, 1.0))
	var trim: Material = c["trim"]
	var iron := Art.flat(Color("#2B2F36"), 0.5, 0.6)
	_mm(c, "sill", _box(Vector3(1.6, 0.08, 0.16)), trim)
	_mm(c, "ac", _box(Vector3(0.62, 0.42, 0.45)), Art.holed(Art.flat(Color("#C9CED6"), 0.5, 0.3)), true)
	_mm(c, "flower", _box(Vector3(1.1, 0.22, 0.24)), Art.holed(Art.flat(Color("#FF6B9A"), 0.7)), true)
	_mm(c, "bal_slab", _box(Vector3(2.0, 0.12, 1.0)), trim, true)
	_mm(c, "bal_rail", _box(Vector3(2.0, 0.9, 0.06)), iron, true)
	_mm(c, "bal_side", _box(Vector3(0.06, 0.9, 0.95)), iron, true)
	_mm(c, "fe_plat", _box(Vector3(2.4, 0.06, 1.1)), iron, true)
	_mm(c, "fe_rail", _box(Vector3(2.4, 0.9, 0.04)), iron, true)
	_mm(c, "fe_stair", _box(Vector3(2.0, 0.06, 0.7)), iron, true)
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
	var dash := BoxMesh.new()
	dash.size = Vector3(0.16, 0.01, 3.0)
	_mm(c, "dash", dash, c["paint"])
	var zebra := BoxMesh.new()
	zebra.size = Vector3(0.55, 0.01, 3.4)
	_mm(c, "zebra", zebra, c["paint"])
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
	# the world ends at the outer roads (the skyline buildings are solid; these catch the gaps)
	var ex0: float = ROAD_X[0] - HW - SW
	var ex1: float = ROAD_X[ROAD_X.size() - 1] + HW + SW
	var ez0: float = ROAD_Z[0] - HW - SW
	var ez1: float = ROAD_Z[ROAD_Z.size() - 1] + HW + SW
	for spec in [[Vector3(ex0 - 1, 0, ez0), Vector3(ex0, 30, ez1)], [Vector3(ex1, 0, ez0), Vector3(ex1 + 1, 30, ez1)],
			[Vector3(ex0, 0, ez0 - 1), Vector3(ex1, 30, ez0)], [Vector3(ex0, 0, ez1), Vector3(ex1, 30, ez1 + 1)]]:
		Art.solid(root, (spec[0] + spec[1]) * 0.5, spec[1] - spec[0], null, Basis(), false)
	# the outer sidewalks
	_flat(c, Rect2(ex0, ez0, ex1 - ex0, SW), 0.012, c["paving"])
	_flat(c, Rect2(ex0, ez1 - SW, ex1 - ex0, SW), 0.012, c["paving"])
	_flat(c, Rect2(ex0, ez0 + SW, SW, ez1 - ez0 - 2 * SW), 0.012, c["paving"])
	_flat(c, Rect2(ex1 - SW, ez0 + SW, SW, ez1 - ez0 - 2 * SW), 0.012, c["paving"])


static func _roads(c: Dictionary) -> void:
	var dash: Array = c["dash"]
	var zebra: Array = c["zebra"]
	var along_x := Basis(Vector3.UP, PI / 2)
	# centre dashes between intersections
	for zr in ROAD_Z:
		for a in ROAD_X.size() - 1:
			var x: float = ROAD_X[a] + HW + 5.0
			while x < ROAD_X[a + 1] - HW - 5.0:
				dash.append(Transform3D(along_x, Vector3(x, 0.006, zr)))
				x += 6.0
	for xr in ROAD_X:
		for b in ROAD_Z.size() - 1:
			var z: float = ROAD_Z[b] + HW + 5.0
			while z < ROAD_Z[b + 1] - HW - 5.0:
				dash.append(Transform3D(Basis(), Vector3(xr, 0.006, z)))
				z += 6.0
	# zebra crossings on every arm of every intersection
	for xr in ROAD_X:
		for zr in ROAD_Z:
			for s in [-1.0, 1.0]:
				var k := -5.0
				while k <= 5.01:
					# across the road that runs along x (stripes long along x)
					zebra.append(Transform3D(along_x, Vector3(xr + s * (HW + 2.2), 0.006, zr + k)))
					# across the road that runs along z
					zebra.append(Transform3D(Basis(), Vector3(xr + k, 0.006, zr + s * (HW + 2.2))))
					k += 1.1
	# manholes in the middle of each block-long stretch, oil stains and patches. The first town's
	# stretches come from the stream they always had (so nothing there moves), the newer ones after.
	var sx_old: Array = []  # [road z, x0, x1]: stretches of the roads that run along x
	var sz_old: Array = []  # [road x, z0, z1]: ...along z
	var sx_new: Array = []
	var sz_new: Array = []
	for b in ROAD_Z.size():
		for a in ROAD_X.size() - 1:
			(sx_old if b < OLD_ROADS and a < OLD_ROADS - 1 else sx_new).append([ROAD_Z[b], ROAD_X[a], ROAD_X[a + 1]])
	for a in ROAD_X.size():
		for b in ROAD_Z.size() - 1:
			(sz_old if a < OLD_ROADS and b < OLD_ROADS - 1 else sz_new).append([ROAD_X[a], ROAD_Z[b], ROAD_Z[b + 1]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	_road_wear(c, sx_old, sz_old, rng)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 9002
	_road_wear(c, sx_new, sz_new, rng2)
	# traffic lights and street-name signs at the intersections
	var na := ROAD_X.size()
	var nb := ROAD_Z.size()
	for a in na:
		for b in nb:
			var p := Vector3(ROAD_X[a], 0, ROAD_Z[b])
			var q := HW + 0.7
			if a < na - 1 and b > 0:
				_prop(c, "traffic_light", p + Vector3(q, 0, -q), _yaw_model(Vector3(0, 0, 1)), Vector3(0.25, 4.2, 0.25))
			if a > 0 and b < nb - 1:
				_prop(c, "traffic_light", p + Vector3(-q, 0, q), _yaw_model(Vector3(0, 0, -1)), Vector3(0.25, 4.2, 0.25))
			if a < na - 1 and b < nb - 1:
				_street_sign(c, p + Vector3(q, 0, q), NAMES_X[b], NAMES_Z[a])


## Manholes (some of them steam), oil stains and patched asphalt along the given road stretches.
static func _road_wear(c: Dictionary, sx: Array, sz: Array, rng: RandomNumberGenerator) -> void:
	var mh_mesh := CylinderMesh.new()
	mh_mesh.top_radius = 0.42
	mh_mesh.bottom_radius = 0.42
	mh_mesh.height = 0.012
	mh_mesh.radial_segments = 16
	var mh_mat := Art.flat(Color("#3A3D44"), 0.5, 0.6)
	var spots: Array = []
	for sg in sx:
		var zr: float = sg[0]
		spots.append(Vector3((sg[1] + sg[2]) * 0.5 + rng.randf_range(-8, 8), 0.007, zr + rng.randf_range(-2.5, 2.5)))
	for sg in sz:
		var xr: float = sg[0]
		spots.append(Vector3(xr + rng.randf_range(-2.5, 2.5), 0.007, (sg[1] + sg[2]) * 0.5 + rng.randf_range(-8, 8)))
	for sp in spots:
		var mh := MeshInstance3D.new()
		mh.mesh = mh_mesh
		mh.material_override = mh_mat
		mh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mh.position = sp
		c["root"].add_child(mh)
		if rng.randf() < 0.3:
			Fx.steam(c["root"], sp + Vector3(0, 0.05, 0))
	# road wear: oil stains in the lanes and darker patched rectangles
	var stains: Array = []
	var patches: Array = []
	for sg in sx:
		var zr: float = sg[0]
		for k in 6:
			var x := rng.randf_range(sg[1] + HW + 3.0, sg[2] - HW - 3.0)
			var z: float = zr + (2.2 if rng.randf() < 0.5 else -2.2) + rng.randf_range(-0.6, 0.6)
			var sc := rng.randf_range(0.5, 1.3)
			stains.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, 1, sc * rng.randf_range(0.6, 1.4))), Vector3(x, 0.008, z)))
		if rng.randf() < 0.6:
			var px := rng.randf_range(sg[1] + HW + 4.0, sg[2] - HW - 4.0)
			patches.append(Transform3D(Basis().scaled(Vector3(rng.randf_range(1.5, 4.0), 1, rng.randf_range(1.0, 2.5))), Vector3(px, 0.0065, zr + rng.randf_range(-3.0, 3.0))))
	for sg in sz:
		var xr: float = sg[0]
		for k in 6:
			var z := rng.randf_range(sg[1] + HW + 3.0, sg[2] - HW - 3.0)
			var x: float = xr + (2.2 if rng.randf() < 0.5 else -2.2) + rng.randf_range(-0.6, 0.6)
			var sc := rng.randf_range(0.5, 1.3)
			stains.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, 1, sc * rng.randf_range(0.6, 1.4))), Vector3(x, 0.008, z)))
		if rng.randf() < 0.6:
			var pz := rng.randf_range(sg[1] + HW + 4.0, sg[2] - HW - 4.0)
			patches.append(Transform3D(Basis().scaled(Vector3(rng.randf_range(1.0, 2.5), 1, rng.randf_range(1.5, 4.0))), Vector3(xr + rng.randf_range(-3.0, 3.0), 0.0065, pz)))
	var stain_mesh := CylinderMesh.new()
	stain_mesh.top_radius = 0.5
	stain_mesh.bottom_radius = 0.5
	stain_mesh.height = 0.002
	stain_mesh.radial_segments = 12
	var stain_mat := Art.flat(Color(0.08, 0.08, 0.1, 0.35), 0.3)
	stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var patch_mesh := BoxMesh.new()
	patch_mesh.size = Vector3(1, 0.002, 1)
	var patch_mat := Art.flat(Color(0.16, 0.17, 0.2, 0.55), 0.9)
	patch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for spec in [[stains, stain_mesh, stain_mat], [patches, patch_mesh, patch_mat]]:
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
		c["root"].add_child(mmi)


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
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var h: float = [7.5, 10.5, 10.5, 13.5, 13.5, 16.5, 19.5, 22.5][rng.randi() % 8]
	var walls: Array = c["walls"]
	var wall: Material = walls[rng.randi() % walls.size()]
	var body := Art.block(root, _v(rect.position), _v(rect.end, h), wall)
	var reg := _register(c, body, rect, h, "city", wall)
	# cornice + a roof slab
	var ctr := rect.get_center()
	_roof(c, rect, h)
	Art.mesh_box(root, _v(ctr, 3.25), Vector3(rect.size.x + 0.16, 0.22, rect.size.y + 0.16), c["trim"])
	_facade_relief(c, rect, h)
	# the street facade
	var f := _facade_base(rect, n)
	var t := Vector3(-n.z, 0, n.x)
	var width := absf(Vector3(rect.size.x, 0, rect.size.y).dot(t))
	if rng.randf() < 0.62:
		_shop(c, f, t, n, width)
		reg["shop"] = true
		reg["shop_n"] = n
	else:
		_entrance(c, f, t, n, width)
	_windows(c, f, t, n, width, h, 4.6)
	for sn in sides:
		var sf := _facade_base(rect, sn)
		var st := Vector3(-sn.z, 0, sn.x)
		var sw := absf(Vector3(rect.size.x, 0, rect.size.y).dot(st))
		_windows(c, sf, st, sn, sw, h, 1.6)
	# now and then a rooftop billboard
	if h >= 13.0 and width >= 10.0 and rng.randf() < 0.22:
		_billboard(c, f + Vector3(0, h, 0) - n * 2.0, n)
	# roof clutter
	elif rng.randf() < 0.35:
		_prop(c, "water_tank", _v(ctr + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)), h + 0.3), rng.randf() * TAU, Vector3.ZERO, 160.0)
	for k in rng.randi_range(0, 3):
		_prop(c, "ac_unit", _v(ctr + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), h + 0.3), rng.randi_range(0, 3) * PI / 2, Vector3.ZERO, 90.0)


## Depth on plain walls: thin string courses at every floor, a dark stone plinth at the
## bottom and corner pilasters, so a block reads as a building and not as a box.
static func _facade_relief(c: Dictionary, rect: Rect2, h: float) -> void:
	var root: Node3D = c["root"]
	var ctr := rect.get_center()
	if not c.has("plinth"):
		c["plinth"] = Art.holed(Art.surface("concrete", 1.5, Color(0.62, 0.6, 0.58)))
	Art.mesh_box(root, _v(ctr, 0.3), Vector3(rect.size.x + 0.1, 0.6, rect.size.y + 0.1), c["plinth"])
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


static func _windows(c: Dictionary, base: Vector3, t: Vector3, n: Vector3, width: float, h: float, y0: float, extras: bool = true) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var cols := int((width - 1.4) / 2.6)
	if cols < 1:
		return
	var span := (cols - 1) * 2.6
	var b := Basis(Vector3.UP, _yaw_face(n))
	var balconies := extras and h > 9.0 and rng.randf() < 0.35
	var fire_escape := extras and h > 9.0 and not balconies and rng.randf() < 0.3
	var fe_col := rng.randi() % cols
	var y := y0
	var floor_i := 0
	while y + 1.2 < h - 0.4:
		for k in cols:
			var p := base + t * (-span * 0.5 + k * 2.6) + Vector3(0, y, 0)
			c["win_frame"].append(Transform3D(b, p + n * 0.02))
			var roll := rng.randf()
			var key := "win_dark"
			if roll < 0.3:
				key = "win_lit"
			elif roll < 0.6:
				key = "win_sky"
			elif roll < 0.7:
				key = "win_curtain"
			c[key].append(Transform3D(b, p + n * 0.035))
			# a sill under every window, and the odd bit of life
			c["sill"].append(Transform3D(b, p + Vector3(0, -0.92, 0) + n * 0.08))
			if fire_escape and k == fe_col:
				continue
			if balconies and k % 2 == 0 and floor_i > 0:
				c["bal_slab"].append(Transform3D(b, p + Vector3(0, -0.98, 0) + n * 0.55))
				c["bal_rail"].append(Transform3D(b, p + Vector3(0, -0.5, 0) + n * 1.02))
				for sd in [-1.0, 1.0]:
					c["bal_side"].append(Transform3D(b, p + Vector3(0, -0.5, 0) + n * 0.55 + t * sd * 0.92))
				if rng.randf() < 0.4:
					c["flower"].append(Transform3D(b, p + Vector3(rng.randf_range(-0.5, 0.5), -0.75, 0) + n * 0.8))
			elif extras and rng.randf() < 0.07:
				c["ac"].append(Transform3D(b, p + Vector3(rng.randf_range(-0.2, 0.2), -0.6, 0) + n * 0.25))
			elif extras and rng.randf() < 0.08:
				c["flower"].append(Transform3D(b, p + Vector3(0, -0.78, 0) + n * 0.18))
		if fire_escape:
			var fp := base + t * (-span * 0.5 + fe_col * 2.6) + Vector3(0, y - 1.0, 0)
			c["fe_plat"].append(Transform3D(b, fp + n * 0.6))
			c["fe_rail"].append(Transform3D(b, fp + Vector3(0, 0.5, 0) + n * 1.15))
			if floor_i > 0:
				# the diagonal stair down to the platform below
				var sb := b * Basis(Vector3.BACK, 0.78)
				c["fe_stair"].append(Transform3D(sb, fp + Vector3(0, -1.5, 0) + n * 0.45))
		y += 3.0
		floor_i += 1


static func _shop(c: Dictionary, base: Vector3, t: Vector3, n: Vector3, width: float) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var names: Array = c.get("shops", SHOPS)
	var spec: Array = names[c["shop_i"] % names.size()]
	c["shop_i"] += 1
	var b := Basis(Vector3.UP, _yaw_face(n))
	var ww := minf(width - 2.4, 8.0)
	# shop window, glowing a bit, with a dark door next to it
	Art.mesh_box(root, base + Vector3(0, 1.45, 0) + n * 0.03 - t * 0.6, Vector3(ww - 1.0, 2.2, 0.06), c["dark"], b)
	var glass := Art.mesh_box(root, base + Vector3(0, 1.45, 0) + n * 0.07 - t * 0.6, Vector3(ww - 1.3, 1.95, 0.04), Art.holed(Art.glow(Color("#FFE7BF"), 0.55)), b)
	glass.set_meta("keep", true)
	c["shop_windows"].append({"node": glass, "pos": glass.position, "n": n, "t": t, "w": ww - 1.3, "name": spec[0]})
	# a mullion and a sale sticker
	Art.mesh_box(root, base + Vector3(0, 1.45, 0) + n * 0.1 - t * 0.6, Vector3(0.08, 1.95, 0.04), c["dark"], b)
	Art.mesh_box(root, base + Vector3(0, 1.15, 0) + n * 0.05 + t * (ww * 0.5 - 0.2), Vector3(1.1, 2.3, 0.08), Art.holed(Art.flat(Color("#3B2A1E"), 0.6)), b)
	# striped awning
	var aw := _prop(c, "shop_awning", base + Vector3(0, 3.0, 0) + n * 0.02, _yaw_model(n), Vector3.ZERO, 90.0)
	aw.scale = Vector3(ww / 3.0, 1, 1)
	var col: Color = Color(SIGN_COLORS[rng.randi() % SIGN_COLORS.size()])
	for mi in aw.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var sm: Material = mi.mesh.surface_get_material(s)
			if sm != null and sm.resource_name == "AwnA":
				var copy: StandardMaterial3D = sm.duplicate()
				copy.albedo_color = col
				mi.set_surface_override_material(s, copy)
	# the sign
	var sw := minf(width - 1.0, maxf(4.0, spec[0].length() * 0.34 + 1.0))
	Art.mesh_box(root, base + Vector3(0, 3.95, 0) + n * 0.08, Vector3(sw, 0.9, 0.14), Art.flat(col, 0.5), b)
	var l := Art.label(root, base + Vector3(0, 4.05, 0) + n * 0.16, spec[0], 72, Color("#FFF6E5"), false)
	l.rotation.y = _yaw_face(n)
	l.outline_size = 10
	var l2 := Art.label(root, base + Vector3(0, 3.7, 0) + n * 0.16, spec[1], 30, Color("#FFF6E5"), false)
	l2.rotation.y = _yaw_face(n)
	l2.outline_size = 6
	_fade(l, 120.0)
	_fade(l2, 60.0)


## The truck crashed at `pos` going along `dir`: a lamp post or traffic light right there bends.
static func bend_pole(world: Node, poles: Array, pos: Vector3, dir: Vector3) -> bool:
	for pole in poles:
		var n: Node3D = pole
		if not is_instance_valid(n) or n.has_meta("bent"):
			continue
		var d := n.global_position - pos
		d.y = 0.0
		if d.length() > 2.6:
			continue
		n.set_meta("bent", true)
		var push := Vector3(dir.x, 0, dir.z).normalized()
		if push == Vector3.ZERO:
			push = d.normalized()
		var axis := Vector3.UP.cross(push).normalized()
		var tw := n.create_tween()
		var target := Basis(axis, randf_range(0.35, 0.6)) * n.basis
		tw.tween_method(func(k: float): n.basis = n.basis.slerp(target, k), 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.shards(n.get_parent(), n.global_position + Vector3(0, 0.8, 0), [Color("#FFD23F"), Color("#FFF2A8"), Color("#55585E")], 14, 0.04, 4.0)
		if world.sfx != null:
			world.sfx.play_at("clang", n.global_position + Vector3(0, 1, 0), 4.0, 0.6)
		if world.has_method("on_city_damage"):
			world.on_city_damage("poles")
		return true
	return false


static var _glass: StandardMaterial3D

static func _glass_mat() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.9, 0.97, 1.0, 0.85)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.02
		_glass.metallic_specular = 1.0
		_glass.emission_enabled = true
		_glass.emission = Color(0.75, 0.88, 1.0)
		_glass.emission_energy_multiplier = 0.35
	return _glass



## The truck crashed at `pos`: smash the nearest shop window if it's right there.
## Runs on every peer (crash count is synced), so it's purely cosmetic and needs no messages.
static func smash_shop(world: Node, shops: Array, pos: Vector3) -> bool:
	for sh in shops:
		if sh.get("broken", false) or sh.get("holed", false):
			continue
		var d: Vector3 = pos - sh["pos"]
		var along := absf(d.dot(sh["t"]))
		var out := d.dot(sh["n"])
		if along < sh["w"] * 0.5 + 1.0 and out > -0.5 and out < 3.2 and absf(d.y) < 2.5:
			sh["broken"] = true
			var glass: MeshInstance3D = sh["node"]
			glass.material_override = Art.holed(Art.flat(Color("#2A2F3A"), 0.3, 0.2))
			var bits: Array = []
			sh["bits"] = bits
			var parent := glass.get_parent()
			Fx.shards(parent, sh["pos"] + sh["n"] * 0.4, [Color("#DDF2FF"), Color("#BFE3F5"), Color("#FFFFFF")], 34, 0.09, 4.5, true)
			Fx.dust(parent, sh["pos"] + sh["n"] * 0.5 - Vector3(0, 0.8, 0), 1.2, Color(0.9, 0.95, 1.0))
			# jagged leftovers in the frame
			var rng := RandomNumberGenerator.new()
			var b := glass.basis
			for i in 12:
				var x: float = rng.randf_range(-0.5, 0.5) * sh["w"]
				var top := rng.randf() < 0.5
				var shard := Art.mesh_box(parent, glass.position + sh["t"] * x + Vector3(0, 0.85 if top else -0.85, 0),
					Vector3(rng.randf_range(0.3, 0.7), rng.randf_range(0.2, 0.6), 0.02), _glass_mat(), b * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6)))
				shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bits.append(shard)
			# glittering glass all over the pavement
			for i in 26:
				var gp: Vector3 = sh["pos"] + sh["t"] * rng.randf_range(-0.5, 0.5) * sh["w"] + sh["n"] * rng.randf_range(0.2, 2.2)
				gp.y = 0.03
				var bit := Art.mesh_box(parent, gp, Vector3(rng.randf_range(0.06, 0.18), 0.01, rng.randf_range(0.05, 0.14)), _glass_mat(), Basis(Vector3.UP, rng.randf() * TAU))
				bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if world.sfx != null:
				world.sfx.play_at("shatter", sh["pos"], 4.0, 0.8)
			if world.has_method("on_city_damage"):
				world.on_city_damage("windows")
			if world.has_method("say_at"):
				world.say_at(sh["pos"] + sh["n"] * 1.2 - Vector3(0, 1.2, 0), "man", "shopkeeper", "Shopkeeper", Color("#FF9A8A"))
			return true
	return false


static func _entrance(c: Dictionary, base: Vector3, t: Vector3, n: Vector3, width: float) -> void:
	var root: Node3D = c["root"]
	var rng: RandomNumberGenerator = c["rng"]
	var b := Basis(Vector3.UP, _yaw_face(n))
	Art.mesh_box(root, base + Vector3(0, 1.2, 0) + n * 0.05, Vector3(1.5, 2.4, 0.1), Art.holed(Art.flat(Color(SIGN_COLORS[rng.randi() % SIGN_COLORS.size()]), 0.5)), b)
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
	var models := ["house_a", "house_b", "house_c"]
	for side in 2:
		var n := Vector3(0, 0, -1) if side == 0 else Vector3(0, 0, 1)
		var edge := inner.position.y if side == 0 else inner.end.y
		var into := 1.0 if side == 0 else -1.0
		for k in lots:
			var x := inner.position.x + lw * (k + 0.5)
			var front := Vector3(x, 0, edge + into * 9.0)
			var pickup := has_pickup and side == 0 and k == 1
			var model: String = "house_old" if pickup else models[rng.randi() % models.size()]
			var house := _prop(c, model, front, _yaw_model(n), Vector3.ZERO, 220.0)
			c["houses"].append({"front": front, "into": into, "number": 2 + c["houses"].size() * 2})
			var hbody := Art.solid(c["root"], front + Vector3(0, 2.6, into * 3.5), Vector3(8.0, 5.2, 7.0), null, Basis(), false)
			var hwall := _holed_model(house)
			_register(c, hbody, Rect2(x - 4.0, minf(front.z, front.z + into * 7.0), 8.0, 7.0), 5.2, "house",
				hwall if hwall != null else Art.flat(Color("#E9E3F5"), 0.8))
			if pickup:
				continue
			house.rotation.y += rng.randf_range(-0.02, 0.02)
			# walkway, fence with a gap, mailbox, a tree
			_flat(c, Rect2(x - 0.7, minf(edge, edge + into * 7.2), 1.4, 7.2), 0.02, c["paving"])
			for fx in [-3.6, 3.6]:
				_prop(c, "picket_fence", Vector3(x + fx, 0, edge + into * 0.45), 0.0, Vector3(4.0, 0.95, 0.12), 90.0)
			_prop(c, "mailbox_blue", Vector3(x + 2.2, 0, edge + into * 1.2), _yaw_model(n), Vector3(0.5, 1.2, 0.5), 60.0)
			var tp := Vector3(x + (3.8 if rng.randf() < 0.5 else -3.8), 0, edge + into * 4.5)
			_prop(c, "tree", tp, rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)
			Art.solid(c["root"], tp + Vector3(0, 1.4, 0), Vector3(0.3, 2.8, 0.3), null, Basis(), false)
			if rng.randf() < 0.45:
				# in the driveway: no taxis at home
				var dk := Cars.pick(rng)
				if dk == "car_taxi":
					dk = "car_sedan"
				Cars.parked(c["root"], dk, Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), Vector3(x - 4.4, 0, edge + into * 6.5), _yaw_model(-n) + rng.randf_range(-0.05, 0.05))
	# hedges between the front gardens
	for side in 2:
		var edge := inner.position.y if side == 0 else inner.end.y
		var into := 1.0 if side == 0 else -1.0
		for k in range(1, lots):
			var hx := inner.position.x + lw * k
			Art.mesh_box(c["root"], Vector3(hx, 0.45, edge + into * 4.2), Vector3(0.7, 0.9, 7.0), c["hedge"])
	# back gardens: a line of trees between the rows
	for k in 6:
		var p := Vector3(inner.position.x + 4.0 + k * (inner.size.x - 8.0) / 5.0, 0, inner.get_center().y + rng.randf_range(-2.0, 2.0))
		_prop(c, "tree", p, rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)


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
		_prop(c, "fountain", _v(ctr), 0.0, Vector3.ZERO, 200.0)
		# the fish spits, and four little jets ring the basin
		Fx.jet(c["root"], _v(ctr, 2.3) + Vector3(0, 0, -0.75), Vector3(0, 0.9, -1), 3.4, 60)
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			Fx.jet(c["root"], _v(ctr, 0.62) + d * 2.4, Vector3(0, 2.0, 0) - d * 0.5, 3.6, 30)
		var fb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 3.0
		cyl.height = 1.2
		cs.shape = cyl
		fb.position = _v(ctr, 0.6)
		fb.add_child(cs)
		root.add_child(fb)
		var sign := Art.label(root, _v(ctr + Vector2(0, -6.0), 2.2), "PIVOT PARK\nno couches on the grass", 40, Color("#FFF6E5"))
		_fade(sign, 60.0)
		_statue(c, _v(ctr + Vector2(13.0, -13.0)))
		for k in 3:
			_flock(c, _v(ctr + Vector2(rng.randf_range(-6, 6), rng.randf_range(4.0, 7.0))))
	else:
		# a duck pond (no ducks, they moved too)
		var pond := MeshInstance3D.new()
		var cm := CylinderMesh.new()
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
			Art.solid(root, _v(p, 1.4), Vector3(0.3, 2.8, 0.3), null, Basis(), false)
	# flower beds along the paths and round bushes
	var bed_cols := [Color("#FF6B9A"), Color("#FFD23F"), Color("#B388FF"), Color("#FF7A1A"), Color("#FFFFFF")]
	for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var bc: Vector2 = ctr + q * 6.5
		Art.mesh_box(root, _v(bc, 0.12), Vector3(4.0, 0.24, 4.0), Art.flat(Color("#6B4A2F"), 0.95))
		for k in 14:
			var fl := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.26
			sm.radial_segments = 8
			sm.rings = 4
			fl.mesh = sm
			fl.material_override = Art.flat(bed_cols[rng.randi() % bed_cols.size()], 0.6)
			fl.position = _v(bc + Vector2(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.7, 1.7)), 0.3)
			root.add_child(fl)
			_fade(fl, 70.0)
	for k in 10:
		var bp := inner.position + Vector2(rng.randf_range(3, inner.size.x - 3), rng.randf_range(3, inner.size.y - 3))
		if absf(bp.x - ctr.x) < 4.0 or absf(bp.y - ctr.y) < 4.0 or bp.distance_to(ctr) < 9.0:
			continue
		var bush := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = rng.randf_range(0.6, 1.1)
		bs.height = bs.radius * 1.5
		bush.mesh = bs
		bush.material_override = c["hedge"]
		bush.position = _v(bp, bs.radius * 0.5)
		root.add_child(bush)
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
	var m := Art.model("mover")
	m.position = p + Vector3(0, 1.5, 0)
	m.scale = Vector3.ONE * 1.25
	m.rotation.y = PI * 0.75
	root.add_child(m)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = bronze
	Art.mesh_box(root, p + Vector3(0, 3.0, 0) + Basis(Vector3.UP, PI * 0.75) * Vector3(0, 0, -0.55), Vector3(0.7, 0.5, 0.5), bronze, Basis(Vector3.UP, PI * 0.75 + 0.2))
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
					Art.solid(root, p - n * 0.2 + Vector3(0, 1.4, 0), Vector3(0.3, 2.8, 0.3), null, Basis(), false)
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
	# the real ring, round the whole town, from a stream of its own
	var rng: RandomNumberGenerator = c["rng"]
	var srng := RandomNumberGenerator.new()
	srng.seed = 2468
	c["rng"] = srng
	_skyline_ring(c, ROAD_X[ROAD_X.size() - 1], ROAD_Z[ROAD_Z.size() - 1])
	c["rng"] = rng
	# hills on the horizon, as far out as the town has grown
	var ctr := Vector2((ROAD_X[0] + ROAD_X[ROAD_X.size() - 1]) * 0.5, (ROAD_Z[0] + ROAD_Z[ROAD_Z.size() - 1]) * 0.5)
	var grow: float = (ROAD_X[ROAD_X.size() - 1] - ROAD_X[0] + 50.0) / (ROAD_X[OLD_ROADS - 1] - ROAD_X[0] + 50.0)
	var hill := Art.flat(Color("#6FA86A"), 0.95)
	for k in 22:
		var ang := k / 22.0 * TAU + rng.randf_range(-0.05, 0.05)
		var dist := rng.randf_range(340.0, 400.0) * grow
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(90.0, 130.0) * grow
		sm.height = sm.radius * 2.0
		mi.mesh = sm
		mi.scale = Vector3(1.4, 0.5, 1.0)
		mi.rotation.y = ang
		mi.material_override = hill
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cos(ang) * dist + ctr.x, -12.0 * grow, sin(ang) * dist + ctr.y)
		root.add_child(mi)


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
	cm.top_radius = 1.4
	cm.bottom_radius = 1.4
	cm.height = 0.01
	hole.mesh = cm
	hole.material_override = Art.flat(Color("#5A4A3A"), 1.0)
	hole.position = Vector3(-26.0, 0.008, zc)
	root.add_child(hole)
	var ws := Art.label(root, Vector3(-21.5, 1.6, zc + 2.6), "ROAD WORK\n(on break since March)", 34, Color("#FFC93C"))
	_fade(ws, 70.0)
	# a few loose potholes so the cargo bounces
	for p in [Vector3(-120.0, 0.007, 75.5), Vector3(-37.0, 0.007, 30.0), Vector3(-44.0, 0.007, 7.2)]:
		var ph := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.7
		pc.bottom_radius = 0.7
		pc.height = 0.006
		ph.mesh = pc
		ph.scale = Vector3(1.0, 1.0, 0.7)
		ph.material_override = Art.flat(Color("#2A2C30"), 0.95)
		ph.position = p
		root.add_child(ph)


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
	var banner := Art.label(root, p + Vector3(0, 3.3, -1.75), "GOODBYE, HOUSE!\nHELLO, STAIRS!", 46, Color("#FF7A1A"), false)
	banner.rotation.y = PI
	# a yard-sale table nobody bought anything from
	Art.solid(root, p + Vector3(-4.8, 0.4, -4.6), Vector3(1.6, 0.06, 0.8), Art.flat(Color("#B98A57"), 0.7))
	for lx in [-0.7, 0.7]:
		for lz in [-0.3, 0.3]:
			Art.mesh_box(root, p + Vector3(-4.8 + lx, 0.19, -4.6 + lz), Vector3(0.05, 0.38, 0.05), c["dark"])
	var ys := Art.label(root, p + Vector3(-4.8, 0.95, -4.6), "YARD SALE\neverything 50c\n(except the couch)", 22, Color("#1B1F3B"))
	ys.modulate = Color("#1B1F3B")
	ys.outline_modulate = Color("#FFF6E5")
	# neighbours watching
	_flock(c, p + Vector3(6.0, 0, -10.6))


## Glowing beams over the pickup and the drop-off, plus floating labels the HUD can't miss.
static func _markers(_c: Dictionary) -> void:
	pass  # the world puts up the PICKUP / DROP-OFF beacons for the current job (make_marker)


## A tall light beam with a floating label: where to pick up, where to drop off.
static func make_marker(root: Node3D, pos: Vector3, colr: Color, text: String) -> Array:
	var out: Array = []
	for spec in [[pos, colr, text]]:
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.9
		cm.bottom_radius = 0.9
		cm.height = 70.0
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var col: Color = spec[1]
		bm.albedo_color = Color(col.r, col.g, col.b, 0.35)
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = spec[0] + Vector3(0, 35.0, 0)
		root.add_child(beam)
		var l := Art.label(root, spec[0] + Vector3(0, 9.0, 0), spec[2], 34, col)
		l.fixed_size = true
		l.pixel_size = 0.0011
		l.no_depth_test = true
		l.render_priority = 5
		out.append(l)
		out.append(beam)
	return out


# ------------------------------------------------------------------ pigeons

static func _flock(c: Dictionary, p: Vector3) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var f := Flock.new()
	f.position = p
	c["root"].add_child(f)
	for k in rng.randi_range(3, 6):
		var b := Art.model("pigeon")
		b.position = Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
		b.rotation.y = rng.randf() * TAU
		f.add_child(b)
		f.birds.append(b)
		f.home.append(b.transform)
	_fade(f, 45.0)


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

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var dist := cam.global_position.distance_to(global_position)
		if dist > 45.0 and fly < 0.0 and not _scared:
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
static func _lbuilding(c: Dictionary, f: Transform3D, x0: float, z0: float, x1: float, z1: float, h: float, wall: Material,
		front: Vector3 = Vector3(0, 0, -1)) -> Dictionary:
	var rect := _lrect(f, x0, z0, x1, z1)
	var body := Art.block(c["root"], _v(rect.position), _v(rect.end, h), wall)
	var reg := _register(c, body, rect, h, "city", wall)
	reg["front"] = f.basis * front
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
		_lbox(c, f, Vector3(gx, 4.4, SW + 0.35), Vector3(0.12, 1.5, 0.12), Art.flat(Color("#2E5AAC"), 0.6), false)
	_llabel(c, f, Vector3(1.0, 5.5, SW + 0.27), "OOPS CONSTRUCTION  ·  SITE ENTRANCE", 64, Color("#1B1F3B"))
	# the half-built block: columns, slabs, rebar on top, scaffolding and green netting
	var concrete := Art.holed(Art.surface("concrete", 3.0, Color(0.86, 0.85, 0.82)))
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
	var cmu := Art.holed(Art.surface("concrete", 1.2, Color(0.75, 0.75, 0.78)))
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
			_lbox(c, f, Vector3(sx, 6.5, sz), Vector3(0.06, 13.0, 0.06), tube, false)
			_lbox(c, f, Vector3(sx, 1.5, sz), Vector3(0.1, 3.0, 0.1), null)
		sx += 2.4
	for y in [2.2, 4.4, 6.6, 8.8, 11.0]:
		for sz in [sz0 - 0.5, sz0 + 0.5]:
			_lbox(c, f, Vector3((bx0 + bx1) * 0.5, y + 0.9, sz), Vector3(bx1 - bx0, 0.05, 0.05), tube, false)
		_lbox(c, f, Vector3((bx0 + bx1) * 0.5, y, sz0), Vector3(bx1 - bx0, 0.05, 1.0), plank, false)
	# the crane, the couch swinging off it toward the street
	var crane := _lprop(c, f, "crane", -15.0, 41.0, Vector3(0.28, 0, -1.0), Vector3.ZERO, 900.0)
	crane.set_meta("keep", true)
	for g in crane.find_children("*", "MeshInstance3D", true, false):
		g.set_meta("keep", true)
	_lbox(c, f, Vector3(-15.0, 0.6, 41.0), Vector3(5.0, 1.2, 5.0), null)
	_lbox(c, f, Vector3(-15.0, 19.0, 41.0), Vector3(1.9, 38.0, 1.9), null)
	# dirt mound and the excavator digging at it
	var dirt := Art.surface("concrete", 2.0, Color(0.6, 0.45, 0.3))
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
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
	_lprop(c, f, "excavator", 18.5, 10.0, Vector3(-1, 0, 0.2))
	_lbox(c, f, Vector3(18.5, 1.5, 10.5), Vector3(3.0, 3.0, 4.4), null)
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
	var wall := Art.holed(Art.surface("concrete", 3.0, Color(0.95, 0.92, 0.86)))
	var red := Art.holed(Art.flat(Color("#D62828"), 0.5))
	var sz0 := 30.0
	var h := 8.5
	var reg := _lbuilding(c, f, -e, sz0, e, 52.0 - SW, h, wall)
	reg["shop"] = true
	reg["shop_n"] = f.basis * Vector3(0, 0, -1)
	_roof(c, _lrect(f, -e, sz0, e, 52.0 - SW), h)
	# red band, the big sign on top, a canopy over the walkway
	_lbox(c, f, Vector3(0, h - 0.7, sz0 - 0.06), Vector3(2 * e, 1.2, 0.14), red, false)
	_lbox(c, f, Vector3(0, h + 1.6, sz0 + 0.3), Vector3(17.0, 3.0, 0.5), red, false)
	_llabel(c, f, Vector3(0, h + 2.0, sz0 + 0.0), "MEGA MART", 96, Color("#FFF6E5"), Vector3(0, 0, -1), 0.022, 400.0)
	_llabel(c, f, Vector3(0, h + 0.75, sz0 + 0.0), "everything, eventually", 64, Color("#FFD23F"), Vector3(0, 0, -1), 0.012, 250.0)
	var canopy := Art.holed(Art.flat(Color("#F4F1EA"), 0.6))
	_lbox(c, f, Vector3(0, 4.4, sz0 - 1.6), Vector3(2 * e, 0.3, 3.2), canopy, false)
	for px in range(-20, 21, 8):
		_lbox(c, f, Vector3(px, 2.2, sz0 - 3.0), Vector3(0.3, 4.4, 0.3), Art.flat(Color("#D62828"), 0.5))
	# the glass front: an entrance box with sliding doors and long windows with sale posters
	var glass := Art.holed(Art.glow(Color("#FFE7BF"), 0.5))
	_lbox(c, f, Vector3(0, 1.8, sz0 - 1.2), Vector3(8.0, 3.6, 2.4), Art.holed(Art.flat(Color("#2B2F36"), 0.5)))
	_lbox(c, f, Vector3(0, 1.6, sz0 - 2.42), Vector3(7.2, 3.0, 0.05), glass, false)
	_llabel(c, f, Vector3(0, 3.3, sz0 - 2.47), "AUTOMATIC DOORS (mostly)", 28, Color("#1B1F3B"), Vector3(0, 0, -1), 0.005, 40.0)
	for side in [-1.0, 1.0]:
		var wx: float = side * 13.0
		_lbox(c, f, Vector3(wx, 1.8, sz0 - 0.03), Vector3(16.0, 2.6, 0.06), Art.holed(Art.flat(Color("#2B2F36"), 0.5)), false)
		var g := _lbox(c, f, Vector3(wx, 1.8, sz0 - 0.07), Vector3(15.6, 2.3, 0.04), glass, false)
		g.set_meta("keep", true)
		c["shop_windows"].append({"node": g, "pos": g.position, "n": f.basis * Vector3(0, 0, -1), "t": f.basis * Vector3(1, 0, 0), "w": 15.6, "name": "MEGA MART"})
	var sales := ["SALE!", "BOGO", "EVERYTHING\nMUST GO", "50% OFF\n(of what?)", "NEW! BIGGER\nBOXES"]
	var scol := [Color("#FFD23F"), Color("#E63946"), Color("#2DA44E")]
	for k in 5:
		var px: float = [-19.0, -14.0, -8.5, 9.0, 16.0][k]
		_lbox(c, f, Vector3(px, 2.0, sz0 - 0.12), Vector3(2.0, 1.3, 0.02), Art.flat(scol[k % 3], 0.6), false)
		_llabel(c, f, Vector3(px, 2.0, sz0 - 0.14), sales[k], 44, Color("#1B1F3B"), Vector3(0, 0, -1), 0.005, 60.0)
	# loading dock at the back
	for dx in [-8.0, 0.0, 8.0]:
		_lbox(c, f, Vector3(dx, 1.9, 52.0 - SW + 0.05), Vector3(3.4, 3.6, 0.08), Art.flat(Color("#9AA3AD"), 0.5, 0.4), false)
		_lbox(c, f, Vector3(dx, 0.6, 52.0 - SW + 0.4), Vector3(3.8, 1.2, 0.7), Art.flat(Color("#2B2F36"), 0.6))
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
	var red := Art.holed(Art.flat(Color("#D62828"), 0.5))
	var white := Art.holed(Art.flat(Color("#F4F1EA"), 0.5))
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
	var lamp := Art.glow(Color("#FFF4D6"), 2.0)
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
	var wall := Art.holed(Art.surface("plaster", 3.0, Color(0.98, 0.93, 0.85)))
	var reg := _lbuilding(c, f, -e, 26.0, -3.0, 38.0, 4.6, wall)
	reg["shop"] = true
	reg["shop_n"] = f.basis * Vector3(0, 0, -1)
	_roof(c, _lrect(f, -e, 26.0, -3.0, 38.0), 4.6)
	var glass := Art.holed(Art.glow(Color("#FFE7BF"), 0.5))
	var g := _lbox(c, f, Vector3(-12.0, 1.6, 25.93), Vector3(12.0, 2.2, 0.05), glass, false)
	g.set_meta("keep", true)
	c["shop_windows"].append({"node": g, "pos": g.position, "n": f.basis * Vector3(0, 0, -1), "t": f.basis * Vector3(1, 0, 0), "w": 12.0, "name": "GAS-N-GO"})
	_lbox(c, f, Vector3(-4.8, 1.15, 25.95), Vector3(1.2, 2.3, 0.08), Art.holed(Art.flat(Color("#3B2A1E"), 0.6)), false)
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
	var wash := Art.holed(Art.surface("plaster", 3.0, Color(0.8, 0.9, 1.0)))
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
	var office := Art.holed(Art.surface("plaster", 3.0, Color(1.0, 0.9, 0.75)))
	_lbuilding(c, f, -e, SW + 1.0, -11.0, SW + 10.0, 4.2, office)
	_roof(c, _lrect(f, -e, SW + 1.0, -11.0, SW + 10.0), 4.2)
	_lbox(c, f, Vector3((-e - 11.0) * 0.5, 3.6, SW + 0.93), Vector3(11.0, 0.9, 0.14), Art.flat(Color("#F28C28"), 0.5), false)
	_llabel(c, f, Vector3((-e - 11.0) * 0.5, 3.68, SW + 0.84), "U-STORE-IT-ALL", 72, Color("#FFF6E5"), Vector3(0, 0, -1), 0.007, 160.0)
	_llabel(c, f, Vector3((-e - 11.0) * 0.5, 3.33, SW + 0.84), "self storage · we don't ask questions", 30, Color("#FFF6E5"), Vector3(0, 0, -1), 0.005, 50.0)
	var glass := Art.holed(Art.glow(Color("#FFE7BF"), 0.45))
	_lbox(c, f, Vector3(-17.0, 1.5, SW + 0.96), Vector3(6.0, 1.8, 0.05), glass, false)
	_lbox(c, f, Vector3(-12.6, 1.15, SW + 0.97), Vector3(1.1, 2.3, 0.08), Art.holed(Art.flat(Color("#3B2A1E"), 0.6)), false)
	_lbox(c, f, Vector3(-17.0, 2.95, SW + 0.9), Vector3(6.4, 0.1, 0.6), Art.flat(Color("#F28C28"), 0.5), false)
	_llabel(c, f, Vector3(-24.0, 2.1, SW + 0.9), "BOXES\nTAPE\nHOPE", 32, Color("#1B1F3B"), Vector3(0, 0, -1), 0.005, 40.0)
	# the gate
	_lprop(c, f, "barrier", -5.0, SW + 1.0, Vector3(0, 0, -1), Vector3(2.0, 1.1, 0.5), 60.0)
	_lbox(c, f, Vector3(-9.0, 1.2, SW + 0.8), Vector3(0.3, 2.4, 0.3), Art.flat(Color("#2B2F36"), 0.5))
	# rows of units
	var unit_wall := Art.holed(Art.surface("concrete", 3.0, Color(0.93, 0.9, 0.85)))
	var door_m := Art.holed(Art.flat(Color("#F28C28"), 0.55, 0.2))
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
		_lbuilding(c, f, x0, z0, x1, z1, 3.2, unit_wall)
		_lbox(c, f, Vector3((x0 + x1) * 0.5, 3.3, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.4, 0.2, z1 - z0 + 0.4), trim, false)
		for side in [-1.0, 1.0]:
			var zf: float = (z0 if side < 0 else z1) + side * 0.04
			var xx := x0 + 1.6
			while xx < x1 - 1.4:
				var what: String = open_units.get(di, "")
				if what == "":
					_lbox(c, f, Vector3(xx, 1.25, zf), Vector3(2.4, 2.5, 0.05), door_m, false)
					for rib in 5:
						_lbox(c, f, Vector3(xx, 0.3 + rib * 0.45, zf + side * 0.02), Vector3(2.4, 0.03, 0.02), dark, false)
				else:
					# rolled up: a dark unit, stuff inside
					_lbox(c, f, Vector3(xx, 1.25, zf - side * 0.05), Vector3(2.4, 2.5, 0.02), dark, false)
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
	_lprop(c, f, "forklift", -9.0, 25.0, Vector3(-1, 0, 0.3), Vector3.ZERO, 120.0)
	_lbox(c, f, Vector3(-9.0, 1.1, 25.0), Vector3(2.0, 2.2, 2.6), null)
	for pk in 3:
		_lprop(c, f, "pallet_boxes", -9.5 + pk * 1.4, 29.0, Vector3(0, 0, -1), Vector3(1.2, 1.0, 1.0), 70.0)
	_llabel(c, f, Vector3(10.0, 3.9, 15.9), "MOVING? WE SELL BOXES. AND TAPE. AND HOPE.", 48, Color("#1B1F3B"), Vector3(0, 0, -1), 0.006, 90.0)


## Junk behind an open storage door.
static func _storage_unit(c: Dictionary, f: Transform3D, x: float, zf: float, side: float, what: String, rng: RandomNumberGenerator) -> void:
	var inward := -side
	match what:
		"gnomes":
			for k in 9:
				_lprop(c, f, "gnome", x - 0.9 + (k % 3) * 0.9 + rng.randf_range(-0.1, 0.1), zf + inward * (0.5 + (k / 3) * 0.7),
					Vector3(0, 0, side), Vector3.ZERO, 40.0)
		"piano":
			_lprop(c, f, "piano", x, zf + inward * 1.1, Vector3(0, 0, side), Vector3.ZERO, 60.0)
		"couch":
			_lprop(c, f, "couch", x, zf + inward * 1.0, Vector3(0, 0, side), Vector3.ZERO, 60.0)
			_lprop(c, f, "lamp", x + 0.9, zf + inward * 0.6, Vector3(0, 0, side), Vector3.ZERO, 40.0)
		_:
			for k in 6:
				var b := _lprop(c, f, "box", x - 0.8 + (k % 3) * 0.8, zf + inward * (0.6 + (k / 3) * 0.6), Vector3(0, 0, side), Vector3.ZERO, 40.0)
				b.rotation.y += rng.randf_range(-0.2, 0.2)


## P.S. 404: a three-storey brick school, a pitch with goals and a running track, bleachers,
## a flagpole and the buses waiting in the bay.
static func _school(c: Dictionary, r: Rect2, num: String = "404") -> void:
	var f := _frame(r, DISTRICT_SIDE["school"])
	var e := 26.0 - SW
	var brick := Art.holed(Art.surface("brick", 2.0, Color(1.0, 0.86, 0.8)))
	var h := 11.0
	var sz0 := 37.0
	_lbuilding(c, f, -e, sz0, e, 52.0 - SW, h, brick)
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
	_lbox(c, f, Vector3(0, 1.3, sz0 - 0.05), Vector3(2.6, 2.6, 0.1), Art.holed(Art.flat(Color("#2E5AAC"), 0.5)), false)
	_lbox(c, f, Vector3(0, 6.2, sz0 - 0.08), Vector3(9.0, 1.3, 0.14), Art.holed(Art.flat(Color("#1B1F3B"), 0.5)), false)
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
		_lprop(c, f, "soccer_goal", sx * 18.7, 20.75, Vector3(-sx, 0, 0), Vector3.ZERO, 120.0)
	_lprop(c, f, "drum", 2.0, 18.0, Vector3(0, 0, -1), Vector3.ZERO, 40.0)
	# bleachers between the pitch and the school
	var seat := Art.flat(Color("#9AA3AD"), 0.5, 0.4)
	for row in 3:
		_lbox(c, f, Vector3(-12.0, 0.25 + row * 0.45, 34.2 + row * 0.7), Vector3(12.0, 0.5 + row * 0.9, 0.7), seat)
	# the bus bay, two buses waiting
	for bx in [-10.0, 6.0]:
		_lprop(c, f, "school_bus", bx, 5.2, Vector3(1, 0, 0), Vector3.ZERO, 200.0)
		_lbox(c, f, Vector3(bx, 1.6, 5.2), Vector3(10.4, 3.2, 2.5), null)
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
			Art.mesh_box(root, Vector3(jx + s * 1.0, 0.2, pz), Vector3(0.18, 0.55, 0.18), post)
		pz += 2.2
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, Vector3(jx + s * 1.0, 0.75, z1 + 0.1), Vector3(0.14, 0.8, 0.14), post)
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
		rides.duck_list.append([dk, rng.randf() * TAU])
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
		mmi.visibility_range_end = 90.0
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
			Art.solid(root, _v(p, 1.4), Vector3(0.3, 2.8, 0.3), null, Basis(), false)
	var sign := Art.label(root, _v(Vector2(lc.x - 4.2, lc.y + rad.y + 5.6), 1.6), "DROPPIT LAKE\nno swimming · no couches", 36, Color("#FFF6E5"))
	_fade(sign, 60.0)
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
	var cab_cols := ["#E63946", "#2A9D8F", "#FFC93C", "#3D5A80", "#F26CA7", "#2DA44E"]
	for k in 12:
		var cab := Node3D.new()
		hub.add_child(cab)
		var col := Art.flat(Color(cab_cols[k % cab_cols.size()]), 0.5)
		for part in [[Vector3(0, -0.45, 0), Vector3(0.08, 0.9, 0.08), steel], [Vector3(0, -0.95, 0), Vector3(1.6, 0.14, 1.1), col],
				[Vector3(0, -1.75, 0), Vector3(1.3, 0.9, 0.95), col], [Vector3(0, -1.5, 0), Vector3(1.32, 0.4, 0.8), Art.flat(Color("#BFE3F2"), 0.15)],
				[Vector3(0, -2.24, 0), Vector3(1.4, 0.1, 1.0), steel]]:
			# seen from across town, so the far-fade pass leaves these alone
			Art.mesh_box(cab, part[0], part[1], part[2]).set_meta("landmark", true)
		rides.cabins.append([cab, TAU * k / 12.0])
		cab.position = Vector3(cos(TAU * k / 12.0) * 10.4, sin(TAU * k / 12.0) * 10.4, 0.0)
	# the boarding deck under it
	Art.solid(root, Vector3(hub_pos.x, 0.15, hub_pos.z), Vector3(3.0, 0.3, 2.6), Art.flat(Color("#3D5A80"), 0.6))
	var wsign := Art.label(root, Vector3(hub_pos.x + 3.2, 2.6, hub_pos.z + 2.6), "THE BIG WHEEL\nsmaller than it looks", 34, Color("#FFF6E5"))
	_fade(wsign, 60.0)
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
	fsm.radius = 0.35
	fsm.height = 0.7
	fin.mesh = fsm
	fin.material_override = gold
	fin.position.y = 6.7
	car.add_child(fin)
	var horse_cols := ["#FFFFFF", "#F2C6A0", "#9FD8E8", "#F7B2C4"]
	for k in 8:
		var a := TAU * k / 8.0
		var hp := Vector3(cos(a) * 3.9, 0.0, sin(a) * 3.9)
		var hpole := MeshInstance3D.new()
		var hpm := CylinderMesh.new()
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
		var hc := Art.flat(Color(horse_cols[k % horse_cols.size()]), 0.5)
		Art.mesh_box(horse, Vector3(0, 0, 0), Vector3(0.42, 0.5, 1.3), hc)
		Art.mesh_box(horse, Vector3(0, 0.45, -0.62), Vector3(0.3, 0.55, 0.32), hc, Basis(Vector3.RIGHT, 0.35))
		Art.mesh_box(horse, Vector3(0, 0.55, -0.86), Vector3(0.24, 0.24, 0.36), hc)
		Art.mesh_box(horse, Vector3(0, 0.3, -0.48), Vector3(0.08, 0.5, 0.3), Art.flat(Color("#6B4226"), 0.8))
		Art.mesh_box(horse, Vector3(0, 0.27, 0.05), Vector3(0.46, 0.08, 0.5), Art.flat(Color("#E63946"), 0.5))
		for lz in [-0.45, 0.45]:
			Art.mesh_box(horse, Vector3(0, -0.5, lz), Vector3(0.12, 0.6, 0.12), hc, Basis(Vector3.RIGHT, lz * 0.9))
		rides.horses.append([horse, k * 1.3, 1.4])
	# --- snack stands down the east side of the south half
	var stands := [["CORN DOGS", "#FFC93C"], ["COTTON CANDY", "#FF9EC4"], ["HOOK-A-DUCK", "#4FC3F7"], ["DEEP-FRIED BUTTER", "#FF7A1A"]]
	var counter := Art.flat(Color("#F4F1EA"), 0.6)
	for k in stands.size():
		var sp := Vector3(ctr.x + 9.5, 0.0, ctr.y + 5.0 + k * 4.6)
		var col := Art.flat(Color(stands[k][1]), 0.5)
		Art.solid(root, sp + Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 3.4), counter)
		Art.solid(root, sp + Vector3(2.0, 1.3, 0), Vector3(0.2, 2.6, 3.6), col)
		for s in [-1.0, 1.0]:
			Art.mesh_box(root, sp + Vector3(1.0, 1.3, s * 1.75), Vector3(2.1, 2.6, 0.12), col)
			Art.mesh_box(root, sp + Vector3(-0.4, 1.8, s * 1.7), Vector3(0.1, 1.4, 0.1), counter)
		for st in 4:
			var stripe := col if st % 2 == 0 else counter
			Art.mesh_box(root, sp + Vector3(0.95, 2.72, -1.35 + st * 0.9), Vector3(2.9, 0.12, 0.9), stripe, Basis(Vector3.FORWARD, -0.18))
		var l := Art.label(root, sp + Vector3(-0.47, 1.25, 0), stands[k][0], 32, Color("#1B1F3B"), false)
		l.rotation.y = -PI / 2
		l.outline_size = 0
		_fade(l, 50.0)
	# --- the high striker: hit the pad, ring the bell (nobody ever does)
	var hs := Vector3(ctr.x + 4.5, 0.0, ctr.y + 16.0)
	Art.solid(root, hs + Vector3(0, 2.6, 0), Vector3(0.3, 5.2, 0.3), Art.flat(Color("#FFF6E5"), 0.6))
	Art.mesh_box(root, hs + Vector3(0, 5.35, 0), Vector3(0.6, 0.35, 0.6), gold)
	Art.mesh_box(root, hs + Vector3(0, 0.2, 0.55), Vector3(0.8, 0.4, 0.6), Art.flat(Color("#E63946"), 0.5))
	for k in 5:
		Art.mesh_box(root, hs + Vector3(0, 1.0 + k * 0.85, 0.16), Vector3(0.34, 0.08, 0.02), Art.flat(Color(["#2DA44E", "#9BD13A", "#FFC93C", "#FF7A1A", "#E63946"][k]), 0.5))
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
	var sign := Art.label(root, Vector3(ctr.x, 2.4, inner.end.y - 1.0), "SKATE PARK\ntrucks at own risk", 40, Color("#FFF6E5"))
	_fade(sign, 60.0)
