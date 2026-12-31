## Everything on the street can be wrecked. Trees snap and fall over, lamp posts and traffic
## lights are torn off their bases, bus stops, fences, fountains and awnings burst into real
## pieces of themselves, dumpsters and cement mixers get shoved along with a dent. Loose
## things (benches, bins, cones, porta-potties...) already fly when they're hit: hit hard
## enough, they break too, and metal ones come out of it bent.
## Every peer does all of this itself, from where the vehicles are (and they're synced), so
## it needs no messages: it's for fun and never changes the score.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Crumple = preload("res://scripts/crumple.gd")
const Ruin = preload("res://scripts/ruin.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Solids = preload("res://scripts/solids.gd")
const Interiors = preload("res://scripts/interiors.gd")

const CELL := 8.0
static var NO_BANDS := PackedVector3Array()
const MAX_FALLEN := 40
const LOOK_AHEAD := 0.0207   # s: a step of the physics, and a bit: it gives way when it's touched, not before

## How each fixed thing gives way: [how, speed it gives way at (m/s), mass (kg), pieces].
## Slower than that, it holds (and the vehicle crashes into it).
const KINDS := {
	"tree": ["topple", 6.5, 280.0],
	"palm": ["topple", 6.0, 220.0],
	"street_lamp": ["topple", 7.5, 140.0],
	"traffic_light": ["topple", 8.0, 180.0],
	"bus_stop": ["burst", 4.0, 160.0, Vector3i(3, 2, 1)],
	"fountain": ["burst", 6.0, 1400.0, Vector3i(3, 2, 3)],
	"picket_fence": ["burst", 2.5, 25.0, Vector3i(5, 1, 1)],
	"rail_fence": ["burst", 2.5, 30.0, Vector3i(4, 1, 1)],
	"tin_fence": ["burst", 3.0, 45.0, Vector3i(4, 1, 1)],
	"road_post": ["topple", 2.0, 5.0],
	"scarecrow": ["topple", 2.0, 14.0],
	"log_pile": ["burst", 5.0, 1800.0, Vector3i(4, 3, 1)],
	"plank_pile": ["burst", 4.0, 600.0, Vector3i(2, 4, 2)],
	"log_seat": ["shove", 2.5, 60.0],
	"tent_yellow": ["burst", 1.5, 9.0, Vector3i(2, 1, 2)],
	"tent_blue": ["burst", 1.5, 9.0, Vector3i(2, 1, 2)],
	"tent_green": ["burst", 1.5, 9.0, Vector3i(2, 1, 2)],
	"rowboat": ["shove", 2.0, 90.0],
	"snow_net": ["burst", 2.0, 9.0, Vector3i(4, 1, 1)],
	"ski_rack": ["burst", 3.0, 70.0, Vector3i(5, 2, 1)],
	"piste_black": ["topple", 3.0, 40.0],
	"piste_blue": ["topple", 3.0, 40.0],
	"snow_heap": ["burst", 2.0, 160.0, Vector3i(3, 1, 2)],
	"rowboat_blue": ["shove", 2.0, 90.0],
	"rowboat_green": ["shove", 2.0, 90.0],
	"shop_awning": ["burst", 1.5, 20.0, Vector3i(3, 1, 2)],
	"water_tank": ["burst", 3.0, 300.0, Vector3i(2, 3, 2)],
	"dumpster": ["shove", 3.5, 320.0],
	"ac_unit": ["shove", 2.0, 60.0],
	"cement_mixer": ["shove", 5.0, 900.0],
	"soccer_goal": ["topple", 2.5, 70.0],
}

## Loose things (already rigid bodies) that break when something sends them off this fast
## (m/s): [speed, pieces], or [speed, "dent"] for metal ones, which bend instead.
const LOOSE := {
	"umbrella": [8.0, Vector3i(2, 2, 2)],
	"vase": [2.2, Vector3i(2, 3, 2)],
	"bench": [7.0, Vector3i(3, 1, 1)],
	"cone": [5.0, Vector3i(1, 2, 1)],
	"barrier": [6.0, Vector3i(3, 1, 1)],
	"sign_works": [6.0, "dent"],
	"sign_yard": [4.0, Vector3i(2, 2, 1)],
	"sign_park": [5.0, Vector3i(3, 2, 1)],
	"sign_lake": [5.0, Vector3i(3, 2, 1)],
	"sign_wheel": [5.0, Vector3i(3, 2, 1)],
	"sign_skate": [5.0, Vector3i(3, 2, 1)],
	"trash_bags": [5.0, Vector3i(2, 1, 2)],
	"coffee_table": [6.0, Vector3i(2, 1, 2)],
	"coat_rack": [6.0, Vector3i(1, 3, 1)],
	"cat_tree": [6.0, Vector3i(2, 2, 1)],
	"pallet_boxes": [6.5, Vector3i(2, 2, 2)],
	"hay_bale": [6.0, Vector3i(3, 1, 1)],
	"slalom_red": [7.0, Vector3i(1, 2, 1)],
	"slalom_blue": [7.0, Vector3i(1, 2, 1)],
	"sledge": [6.0, Vector3i(2, 1, 2)],
	"fire_bowl": [6.0, "dent"],
	"hay_round": [9.0, Vector3i(2, 2, 2)],
	"milk_churn": [6.0, "dent"],
	"wheelbarrow": [6.0, "dent"],
	"mailbox_farm": [5.0, "dent"],
	"stroller": [7.0, Vector3i(2, 1, 2)],
	"porta_potty": [7.0, Vector3i(2, 3, 2)],
	"news_box": [7.0, Vector3i(1, 2, 1)],
	"gas_pump": [8.0, Vector3i(2, 3, 1)],
	"mailbox_blue": [6.0, "dent"],
	"trash_can": [5.0, "dent"],
	"shopping_cart": [6.0, "dent"],
	"bicycle": [5.0, "dent"],
	"hydrant": [7.0, "dent"],
	"gnome": [4.5, Vector3i(1, 2, 1)],
	"piano": [8.0, Vector3i(2, 2, 1)],
	"couch": [7.5, Vector3i(2, 1, 1)],
	"lamp": [5.0, Vector3i(1, 2, 1)],
	"box": [5.5, Vector3i(2, 1, 2)],
	"drum": [6.0, Vector3i(2, 1, 1)],
	# what's behind the walls (interiors.gd)
	"shop_shelf": [6.0, Vector3i(2, 3, 1)],
	"goods_shelf": [6.0, Vector3i(2, 3, 1)],
	"gondola": [6.5, Vector3i(3, 2, 1)],
	"display_case": [5.0, Vector3i(3, 1, 1)],
	"bread_shelf": [6.0, Vector3i(2, 3, 1)],
	"shop_counter": [7.0, Vector3i(3, 1, 1)],
	"cafe_table": [6.0, Vector3i(1, 2, 1)],
	"cafe_chair": [6.0, "dent"],
	"barber_chair": [8.0, "dent"],
	"salon_station": [6.0, Vector3i(2, 2, 1)],
	"clothes_rack": [6.0, "dent"],
	"mannequin": [5.0, Vector3i(1, 3, 1)],
	"office_desk": [6.5, Vector3i(2, 1, 1)],
	"office_chair": [6.0, "dent"],
	"water_cooler": [5.0, Vector3i(1, 2, 1)],
	"filing_cabinet": [7.0, "dent"],
	"whiteboard": [6.0, Vector3i(2, 2, 1)],
	"pallet_rack": [7.0, Vector3i(3, 3, 1)],
	"oil_drum": [6.0, "dent"],
	"tool_chest": [7.0, "dent"],
	"tyre_stack": [7.0, Vector3i(1, 2, 1)],
	"drinks_fridge": [6.5, Vector3i(1, 3, 1)],
	"vending_machine": [7.0, Vector3i(2, 3, 1)],
	"school_desk": [6.0, Vector3i(2, 1, 1)],
	"cinema_seats": [7.0, Vector3i(3, 1, 1)],
	"pew": [7.0, Vector3i(3, 1, 1)],
	"suitcase": [6.0, Vector3i(1, 2, 1)],
	"weight_bench": [8.0, "dent"],
	"dumbbell_rack": [8.0, "dent"],
}

## What the rest is made of, that isn't up there: "clay" and "glass" (they shatter), "metal" (it bends), "soft"
## (feathers), "stone". Whatever's not in here either is wood.
const MADE := {
	"clay": ["basin", "bathtub", "bust", "cake", "cat", "exhibit", "flamingo", "globe", "plant", "shower", "sink_unit", "toilet", "trophy"],
	"glass": ["aquarium", "arcade", "ceiling_lamp", "chandelier", "counter_glass", "crt_tv", "cuckoo_clock", "departure_board", "disco_ball", "jukebox",
		"lava_lamp", "menu_food", "microwave", "mirror", "mirror_oval", "painting", "photo_frames", "popcorn", "tv_flat", "tv_stand", "wall_clock", "wall_sconce", "exit_sign"],
	"metal": ["atm", "book_trolley", "bunk", "coffee_machine", "cooker", "copier", "elevator", "extinguisher", "fridge", "fuse_box", "hand_dryer", "hose_reel",
		"intercom", "light_switch", "lockers", "luggage_cart", "mailboxes", "mop_bucket", "prep_table", "radiator", "rope_post", "security_cam", "steel_sink", "step_ladder",
		"stool", "stove", "towel_rail", "treadmill", "turnout_rack", "umbrella_stand", "vault_door", "washing_machine", "ceiling_fan", "gears", "armor", "drum_kit"],
	"soft": ["armchair", "bed", "bed_single", "booth", "cat_bed", "curtains", "doormat_higgins", "doormat_karen", "doormat_lobby", "embroidery", "hat_wall",
		"knitting_basket", "laundry_basket", "mattress", "moose_head", "shoes", "teddy", "wall_calendar"],
	"stone": ["altar", "fireplace", "dino"],
}
const GIVES := {"clay": 2.6, "glass": 2.2, "metal": 5.0, "soft": 6.5, "stone": 7.0, "wood": 5.0}   # m/s

static var _made_of := {}
static var _loose := {}

static func made_of(kind: String) -> String:
	if _made_of.is_empty():
		for m in MADE:
			for k in MADE[m]:
				_made_of[k] = m
	return _made_of.get(kind, "wood")


## How loose thing `kind` breaks: [speed (m/s), pieces or "dent"].
static func loose_spec(kind: String) -> Array:
	if LOOSE.has(kind):
		return LOOSE[kind]
	if not _loose.has(kind):
		var made := made_of(kind)
		if made == "metal":
			_loose[kind] = [GIVES[made], "dent"]
		else:
			var s := Interiors.model_aabb(kind).size
			var bit := 0.28 if made in ["clay", "glass"] else 0.45
			var n := Vector3i(clampi(roundi(s.x / bit), 1, 3), clampi(roundi(s.y / bit), 1, 3), clampi(roundi(s.z / bit), 1, 2))
			if n.x * n.y * n.z < 2:
				n[s.max_axis_index()] = 2
			_loose[kind] = [GIVES[made], n]
	return _loose[kind]


## What spills out of a shelf of each kind.
const STOCK := {
	"shop_shelf": ["#E63946", "#FFD23F", "#2A9D8F", "#4D96FF", "#F4F1EA", "#7FC8A9"],
	"goods_shelf": ["#C89B63", "#3D5A80", "#E9E2D0", "#B8BEC6", "#2DA44E"],
	"gondola": ["#E63946", "#FFD23F", "#4D96FF", "#F26CA7", "#F4F1EA"],
	"bread_shelf": ["#D9A35B", "#C07A3A", "#F0D3A0", "#8C5A2B"],
	"vending_machine": ["#E63946", "#FFD23F", "#2DA44E", "#4D96FF", "#DDF2FF"],
	"drinks_fridge": ["#E63946", "#2DA44E", "#4D96FF", "#DDF2FF", "#FFFFFF"],
}

## {"kind", "node", "cols" (its colliders), "box" (model space), "sc" (its scale), "pos", "r", "y0", "y1",
## "mm": [[MultiMeshInstance3D, index]...] (where its meshes went), "broken"}
static var items: Array = []
static var _grid: Dictionary = {}
static var _fallen: Array = []
static var _cyl: CylinderMesh = null


static var woods: Node = null       # (woods.gd: what's green of a hedge is one of its plants)

static func reset() -> void:
	woods = null
	items.clear()
	_grid.clear()
	_fallen.clear()


## The city just put down a fixed thing of `kind`: `node` is its model, `col` its collider (or null).
## `box`: its bounds, for things that aren't a model (palms).
static func add(kind: String, node: Node3D, col: Node3D, box_override := AABB()) -> void:
	var idx := items.size()
	var box: AABB = box_override if box_override.size != Vector3.ZERO else Interiors.model_aabb(kind)
	var parent := node.get_parent() as Node3D
	var xf: Transform3D = (parent.transform if parent != null else Transform3D.IDENTITY) * node.transform
	var sc := xf.basis.get_scale()
	var r := maxf(box.size.x * sc.x, box.size.z * sc.z) * 0.5
	var cols: Array = [col] if col != null else []
	if kind == "tree":
		r = 0.3 * sc.x  # only the trunk is in the way
		# and the trunk is solid now (it used to be just the planter)
		cols.append(Art.solid(parent, xf.origin + Vector3(0, 1.6, 0), Vector3(0.3 * sc.x, 3.2, 0.3 * sc.x), null, Basis(), false))
	elif kind == "palm":
		r = 0.25  # (its trunk is `col`)
	elif kind in ["street_lamp", "traffic_light"]:
		r = 0.2
	items.append({
		"kind": kind, "node": node, "cols": cols, "box": box, "sc": sc, "pos": xf.origin, "r": r, "pts": [],
		"y0": xf.origin.y + box.position.y * sc.y, "y1": xf.origin.y + box.end.y * sc.y, "mm": [], "broken": false,
	})
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("smash", idx)
	for one in cols:
		(one as Node3D).set_meta("item", idx)
	_outline(idx, xf)


## The town stands: whatever else is solid in it can be knocked down too (solids.gd).
static func claim(root: Node3D, indoors: Callable) -> void:
	var owned := {}
	for e in items:
		for col in e["cols"]:
			if col != null:
				owned[col] = true
	var base := items.size()
	for s in Solids.find(root, owned, indoors):
		s["base"] = base         # (who holds up whom is counted from here)
		var idx := items.size()
		if s["node"] != null:
			(s["node"] as Node3D).set_meta("item", idx)
		var xf: Transform3D = s["xf"]
		var wb: AABB = s["wb"]
		s.merge({"kind": "solid", "cols": [s["node"]] if s["node"] != null else [], "sc": Vector3.ONE, "pos": Vector3(wb.get_center().x, wb.position.y, wb.get_center().z),
			"r": 0.0, "pts": [], "y0": wb.position.y, "y1": wb.end.y, "mm": [], "broken": false})
		s["node"] = root
		items.append(s)
		_outline(idx, xf)


## How item `e` gives way: [how, speed (m/s), mass (kg), pieces].
static func spec_of(e: Dictionary) -> Array:
	return e["spec"] if e.has("spec") else KINDS[e["kind"]]


## Where item `idx` is, for the sweep: its spot and how far round it reaches, or, for something
## long and thin (a fence, a bus shelter, a stretched awning), a row of spots along it, each as
## wide as it is thick, so it only gives way where something actually goes into it.
static func _outline(idx: int, xf: Transform3D) -> void:
	var e: Dictionary = items[idx]
	if e.has("hulls"):
		_outline_hulls(idx, xf)
		return
	var pts: Array = [xf.origin if not e.has("bits") else Vector3(e["pos"].x, xf.origin.y, e["pos"].z)]
	if not e["kind"] in ["tree", "palm", "street_lamp", "traffic_light"]:
		var box: AABB = e.get("slim", e["box"])
		var sc: Vector3 = e["sc"]
		var sx := box.size.x * sc.x
		var sz := box.size.z * sc.z
		var long_x := sx >= sz
		var thick := minf(sx, sz)
		var length := maxf(sx, sz)
		e["r"] = length * 0.5
		if length > thick * 1.6:
			e["r"] = maxf(thick * 0.5, 0.25)
			var n := int(ceil(length / maxf(thick, 0.6))) + 1
			var mid := box.get_center()
			pts = []
			for k in n:
				var t := float(k) / float(n - 1)
				var lp := Vector3(lerpf(box.position.x, box.end.x, t), mid.y, mid.z) if long_x \
					else Vector3(mid.x, mid.y, lerpf(box.position.z, box.end.z, t))
				var wp := xf * lp
				pts.append(Vector3(wp.x, xf.origin.y, wp.z))
	e["pts"] = pts
	for p in pts:
		var key := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if not _grid.has(key):
			_grid[key] = []
		if not (_grid[key] as Array).has(idx):
			_grid[key].append(idx)


## The same for something built of many boxes (a gate, a roof on posts, a house with walls): a row of spots along each
## of them, and how high up that one is. What goes through underneath hasn't touched it.
static func _outline_hulls(idx: int, xf: Transform3D) -> void:
	var e: Dictionary = items[idx]
	var pts: Array = []
	var bands := PackedVector3Array()     # (for each spot: its bottom, its top, how far round it)
	var most := 0.25
	for box: AABB in e["hulls"]:
		var wb := xf * box
		var nx := clampi(ceili(box.size.x / clampf(box.size.z, 0.6, 1.6)), 1, 60)
		var nz := clampi(ceili(box.size.z / clampf(box.size.x, 0.6, 1.6)), 1, 60)
		var sx := box.size.x / nx
		var sz := box.size.z / nz
		var r := maxf(maxf(minf(sx, box.size.x), minf(sz, box.size.z)) * 0.5, 0.25)
		if minf(box.size.x, box.size.z) < 0.6:
			r = maxf(minf(box.size.x, box.size.z) * 0.5, 0.25)
		most = maxf(most, r)
		for i in nx:
			for k in nz:
				if i > 0 and i < nx - 1 and k > 0 and k < nz - 1:
					continue            # (nobody gets to the middle but through the edge)
				var p := xf * Vector3(box.position.x + sx * (i + 0.5), box.get_center().y, box.position.z + sz * (k + 0.5))
				pts.append(Vector3(p.x, xf.origin.y, p.z))
				bands.append(Vector3(wb.position.y, wb.end.y, r))
	e["pts"] = pts
	e["bands"] = bands
	e["r"] = most
	for p: Vector3 in pts:
		var key := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if not _grid.has(key):
			_grid[key] = []
		if not (_grid[key] as Array).has(idx):
			_grid[key].append(idx)


## One more collider for thing `node`, made after it was added (a fountain's basin).
static func add_collider(node: Node3D, col: Node3D) -> void:
	for i in range(items.size() - 1, -1, -1):
		if items[i]["node"] == node:
			items[i]["cols"].append(col)
			col.set_meta("item", i)
			return


## Thing `node` was stretched after it was added (a shop awning, to the width of its shop): its
## bounds follow, or it would only give way in the middle and burst into too few pieces.
static func refresh(node: Node3D) -> void:
	for i in range(items.size() - 1, -1, -1):
		var e: Dictionary = items[i]
		if e["node"] != node:
			continue
		var parent := node.get_parent() as Node3D
		var xf: Transform3D = (parent.transform if parent != null else Transform3D.IDENTITY) * node.transform
		var sc := xf.basis.get_scale()
		var box: AABB = e["box"]
		e["sc"] = sc
		e["y0"] = xf.origin.y + box.position.y * sc.y
		e["y1"] = xf.origin.y + box.end.y * sc.y
		_outline(i, xf)
		return


## The city merged one of a thing's meshes into a multimesh, as instance `i` of `mmi`.
static func merged(idx: int, mmi: MultiMeshInstance3D, i: int) -> void:
	if idx >= 0 and idx < items.size():
		items[idx]["mm"].append([mmi, i])


## `node`'s meshes went into the tiles (tiles.gd) or the multimeshes (City._instance_pass): give it
## its own again, so it can move by itself (a lamp post the truck leans on).
static func unmerge(node: Node3D) -> void:
	Tiles.loose(node)
	for i in items.size():
		var e: Dictionary = items[i]
		if e["node"] != node:
			continue
		if (e["mm"] as Array).is_empty() or e["broken"]:
			return
		var copy := _copy(e)
		_hide(e)
		e["mm"] = []
		for m in copy.get_children():
			copy.remove_child(m)
			m.set_meta("smash", i)
			node.add_child(m)
		copy.free()
		return


## The numbers of everything standing within `r` metres of `at`.
static func within(at: Vector3, r: float) -> Array:
	var out: Array = []
	for cx in range(floori((at.x - r) / CELL), floori((at.x + r) / CELL) + 1):
		for cz in range(floori((at.z - r) / CELL), floori((at.z + r) / CELL) + 1):
			for idx in _grid.get(Vector2i(cx, cz), []):
				var e: Dictionary = items[idx]
				if e["broken"] or out.has(idx) or float(e["y0"]) > at.y + r or float(e["y1"]) < at.y - r:
					continue
				for pt in e["pts"]:
					if Vector2(pt.x - at.x, pt.z - at.z).length() < r:
						out.append(idx)
						break
	return out


## Which item a collider belongs to (-1: none).
static func whose(col: Object) -> int:
	if not (col is Node3D) or not col.has_meta("item"):
		return -1
	var idx: int = col.get_meta("item")
	return idx if idx < items.size() and not items[idx]["broken"] and (items[idx]["cols"] as Array).has(col) else -1


## Every peer: something hit item `idx` too slowly to bring it down, along `dir`: a post leans, a
## tree shakes its leaves off.
static func lean(world: Node, idx: int, dir: Vector3, dv: float, seed: int) -> void:
	if idx < 0 or idx >= items.size() or items[idx]["broken"]:
		return
	var e: Dictionary = items[idx]
	var node: Node3D = e["node"]
	if not is_instance_valid(node):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var push := Vector3(dir.x, 0, dir.z).normalized()
	if push == Vector3.ZERO:
		return
	var tree: bool = e["kind"] in ["tree", "palm"]
	if not tree and not e["kind"] in ["street_lamp", "traffic_light"]:
		return
	unmerge(node)
	var most := 0.09 if tree else 0.62
	var had: float = node.get_meta("leaning", 0.0)
	var by := minf(clampf(dv * 0.055, 0.04, 0.4) * rng.randf_range(0.7, 1.3) * (0.2 if tree else 1.0), most - had)
	if by <= 0.005:
		return
	node.set_meta("leaning", had + by)
	var from := node.basis
	var to := Basis(Vector3.UP.cross(push).normalized(), by) * from
	var tw := node.create_tween()
	tw.tween_method(func(k: float) -> void: node.basis = from.slerp(to, k), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var foot := node.global_position
	if tree:
		var h: float = float(e["y1"]) - float(e["y0"])
		Fx.shards(node.get_parent(), foot + Vector3(0, h * 0.65, 0), [Color("#5DAA4A"), Color("#7CC35A")], 14, 0.1, 1.5, true)
		_sfx(world, "rattle", foot + Vector3(0, 2, 0), -4.0, 0.8)
	else:
		Fx.shards(node.get_parent(), foot + Vector3(0, 0.7, 0), [Color("#FFD23F"), Color("#FFF2A8"), Color("#55585E")], 12, 0.035, 4.0)
		_sfx(world, "clang", foot + Vector3(0, 1, 0), 3.0, rng.randf_range(0.55, 0.7))
		if had == 0.0 and world != null and world.has_method("on_city_damage"):
			world.on_city_damage("poles")


## Is item `idx` still standing?
static func standing(idx: int) -> bool:
	return idx >= 0 and idx < items.size() and not items[idx]["broken"]


## A vehicle with box `lo`..`hi` (in its own space, at `xf`) is moving at `vel`: whatever it's
## about to go through gives way, if it's going fast enough for that. Returns the speed the
## vehicle loses doing so (the host takes it off; everyone else just sees it). `hit_at` (and how
## wide it was, `hit_r`): where on its box that cost it the most.
static var hit_at := Vector3.INF
static var hit_r := 0.0

## `plan`: its outline from above, if that's known better than as a box.
static func sweep(world: Node, xf: Transform3D, lo: Vector3, hi: Vector3, vel: Vector3, mass: float, plan := PackedVector2Array()) -> float:
	var speed := vel.length()
	# (what stands up to a small car at that speed doesn't stand up to a lorry)
	var weigh := clampf(pow(1500.0 / maxf(mass, 1.0), 0.4), 0.55, 1.15)
	hit_at = Vector3.INF
	if speed < 1.5 or items.is_empty():
		return 0.0
	var worst := 0.0
	var inv := xf.affine_inverse()
	var lv := inv.basis * vel
	if plan.size() > 2:
		# (where it'll have been by the end of this step)
		var on := plan.duplicate()
		for q in plan:
			on.append(q + Vector2(lv.x, lv.z) * LOOK_AHEAD)
		plan = Geometry2D.convex_hull(on)
	var l2 := lo + Vector3(minf(lv.x, 0.0), 0.0, minf(lv.z, 0.0)) * LOOK_AHEAD
	var h2 := hi + Vector3(maxf(lv.x, 0.0), 0.0, maxf(lv.z, 0.0)) * LOOK_AHEAD
	var c := xf * ((lo + hi) * 0.5)
	var reach := (hi - lo).length() * 0.5 + speed * LOOK_AHEAD + 1.5
	var half_h := (hi.y - lo.y) * 0.5
	var lost := 0.0
	for cx in range(floori((c.x - reach) / CELL), floori((c.x + reach) / CELL) + 1):
		for cz in range(floori((c.z - reach) / CELL), floori((c.z + reach) / CELL) + 1):
			var cell: Array = _grid.get(Vector2i(cx, cz), [])
			for idx in cell:
				var e: Dictionary = items[idx]
				if e["broken"]:
					continue
				if float(e["y0"]) > c.y + half_h or float(e["y1"]) < c.y - half_h:
					continue
				var r: float = e["r"]
				var touched := false
				var where := Vector3.ZERO
				var bands: PackedVector3Array = e.get("bands", NO_BANDS)
				var pts: Array = e["pts"]
				for i in pts.size():
					if i < bands.size():
						var band := bands[i]
						if band.x > c.y + half_h or band.y < c.y - half_h:
							continue
						r = band.z
					var q: Vector3 = inv * (pts[i] as Vector3)
					if q.x >= l2.x - r and q.x <= h2.x + r and q.z >= l2.z - r and q.z <= h2.z + r:
						if plan.size() > 2 and not _within(plan, Vector2(q.x, q.z), r):
							continue
						touched = true
						where = q
						break
				if not touched:
					continue
				var spec := spec_of(e)
				if speed < float(spec[1]) * weigh:
					continue
				var m: float = spec[2]
				var cost := speed * m / (mass + m) * 1.3
				lost += cost
				if cost > worst and spec[0] != "leaf":
					worst = cost
					hit_r = r
					hit_at = xf * Vector3(clampf(where.x, lo.x, hi.x), minf(lo.y + 0.75, (lo.y + hi.y) * 0.5), clampf(where.z, lo.z, hi.z))
				smash(world, idx, vel)
	return minf(lost, speed * 0.6)


## Is `p` inside `plan`, or no further than `r` from its edge?
static func _within(plan: PackedVector2Array, p: Vector2, r: float) -> bool:
	if Geometry2D.is_point_in_polygon(p, plan):
		return true
	for i in plan.size():
		if Geometry2D.get_closest_point_to_segment(p, plan[i], plan[(i + 1) % plan.size()]).distance_squared_to(p) <= r * r:
			return true
	return false


## Wreck item `idx`, hit by something moving at `vel`.
static func smash(world: Node, idx: int, vel: Vector3) -> void:
	var e: Dictionary = items[idx]
	if e["broken"]:
		return
	e["broken"] = true
	var node: Node3D = e["node"]
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var solid := e.has("bits")
	if not solid:
		node.set_meta("bent", true)  # (a pole that's gone can't be bent any more)
	var parent := node if solid else node.get_parent()
	var xf := node.global_transform * (e["xf"] as Transform3D) if solid else node.global_transform
	var dust := solid and e.has("walls") and Solids.busy((spec_of(e)[3] as Vector3i).x * (spec_of(e)[3] as Vector3i).z if spec_of(e).size() > 3 else 1)
	var copy := Node3D.new() if dust else _copy(e)
	_hide(e)
	for col in e["cols"]:
		if is_instance_valid(col):
			# gone right now (several physics steps can run before queue_free does)
			(col as CollisionObject3D).collision_layer = 0
			(col as CollisionObject3D).collision_mask = 0
			(col as Node).queue_free()
	var spec := spec_of(e)
	match "dust" if dust else spec[0]:
		"dust":
			copy.free()
			Fx.dust(parent, (e["wb"] as AABB).get_center(), clampf((e["wb"] as AABB).get_longest_axis_size() * 0.5, 0.6, 3.0), Color(0.8, 0.77, 0.7))
		"topple":
			_topple(world, parent, e, copy, xf, vel)
		"fall":
			_keep(Solids.fall(parent, e, copy, xf, vel))
			_noise(world, parent, e, _colors(copy), xf * (e["box"] as AABB).get_center() * Vector3(1, 0, 1) + Vector3(0, float(e["y0"]) + 0.5, 0), vel)
		"tower":
			_noise(world, parent, e, _colors(copy), xf.origin * Vector3(1, 0, 1) + Vector3(0, float(e["y0"]) + 0.8, 0), vel)
			Solids.tower(world, parent, e, copy, xf, vel)
		"burst":
			_burst(world, parent, e, copy, xf, vel)
		"leaf":
			copy.free()
			_noise(world, parent, e, [], xf * (e["box"] as AABB).get_center(), vel)
		_:
			_shove(world, parent, e, copy, xf, vel)
	_flatten(e, vel)
	if world != null and world.get("street") != null:
		world.street.smashed(idx, vel)
	if world != null and world.has_method("on_city_damage"):
		world.on_city_damage({"tree": "trees", "palm": "trees", "street_lamp": "poles", "traffic_light": "poles"}.get(e["kind"], "props"))
	(parent as Node).get_tree().call_group("flocks", "scare_from", xf.origin)
	# whatever it was holding up
	if e.has("holds"):
		Ruin.come_down(world, idx, vel)


## Item `idx` came down before we joined: nothing to see, it just isn't there any more.
static func gone(idx: int) -> void:
	if idx < 0 or idx >= items.size() or items[idx]["broken"]:
		return
	var e: Dictionary = items[idx]
	e["broken"] = true
	if not is_instance_valid(e["node"]):
		return
	if not e.has("bits"):
		(e["node"] as Node).set_meta("bent", true)
	_hide(e)
	_flatten(e, Vector3(1, 0, 0.3))
	for col in e["cols"]:
		if is_instance_valid(col):
			(col as CollisionObject3D).collision_layer = 0
			(col as CollisionObject3D).collision_mask = 0
			(col as Node).queue_free()


## What grew there lies down, the way it was hit.
static func _flatten(e: Dictionary, vel: Vector3) -> void:
	if e.has("plants") and is_instance_valid(woods):
		for p in e["plants"]:
			woods.flatten(p, vel)


## The thing's meshes (wherever they ended up), as a new model in its own space.
static func _copy(e: Dictionary) -> Node3D:
	if e.has("bits"):
		return Solids.copy(e)
	var node: Node3D = e["node"]
	var inv := node.global_transform.affine_inverse()
	var root := Node3D.new()
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m0 := mi as MeshInstance3D
		if not m0.visible or m0.mesh == null or m0.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue   # (the copy casts its own)
		var m := MeshInstance3D.new()
		m.mesh = m0.mesh
		m.transform = inv * m0.global_transform
		m.material_override = m0.material_override
		for s in m0.get_surface_override_material_count():
			m.set_surface_override_material(s, m0.get_surface_override_material(s))
		root.add_child(m)
	for part in e["mm"]:
		var mmi: MultiMeshInstance3D = part[0]
		if not is_instance_valid(mmi) or mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var m := MeshInstance3D.new()
		m.mesh = mmi.multimesh.mesh
		m.transform = inv * mmi.global_transform * mmi.multimesh.get_instance_transform(part[1])
		m.material_override = mmi.material_override
		root.add_child(m)
	return root


static func _hide(e: Dictionary) -> void:
	if e.has("bits"):
		Solids.hide(e)
		return
	var node: Node3D = e["node"]
	Tiles.loose(node)
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visible = false
	for part in e["mm"]:
		var mmi: MultiMeshInstance3D = part[0]
		if not is_instance_valid(mmi):
			continue
		var t: Transform3D = mmi.multimesh.get_instance_transform(part[1])
		mmi.multimesh.set_instance_transform(part[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))


static func _keep(b: Node) -> void:
	_fallen.append(b)
	while _fallen.size() > MAX_FALLEN:
		var old = _fallen.pop_front()
		if is_instance_valid(old):
			old.queue_free()


static func _fade(n: Node, dist: float) -> void:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = dist
		(g as GeometryInstance3D).visibility_range_end_margin = 4.0


## Colours the thing is made of (for the bits that fly off it).
static func _colors(model: Node) -> Array:
	var said := model if model.has_meta("cols") else model.get_child(0) if model.get_child_count() > 0 and model.get_child(0).has_meta("cols") else null
	if said != null and not (said.get_meta("cols") as Array).is_empty():
		return (said.get_meta("cols") as Array).duplicate()
	var out: Array = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var m: Material = (mi as MeshInstance3D).get_surface_override_material(s)
			if m == null:
				m = (mi as MeshInstance3D).material_override
			if m == null:
				m = mesh.surface_get_material(s)
			var col = null
			if m is BaseMaterial3D or m != null and m.has_meta("tex"):
				col = Art.tone(m)
			elif m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("albedo") is Color:
				col = (m as ShaderMaterial).get_shader_parameter("albedo")
			if col != null and not out.has(col):
				out.append(col)
	if out.is_empty():
		out.append(Color(0.7, 0.7, 0.7))
	return out


static func _stock(kind: String) -> Array:
	var out: Array = []
	for h in STOCK.get(kind, ["#FFFFFF"]):
		out.append(Color(h))
	return out


static func _sfx(world: Node, snd: String, at: Vector3, db: float, pitch: float) -> void:
	if world != null and world.get("sfx") != null:
		world.sfx.play_at(snd, at, db, pitch)


# ------------------------------------------------------------------ the ways things break

## Trees snap at the foot and fall over (leaves everywhere, a stump left behind); lamp posts
## and traffic lights are torn off their bases and come down, sparks flying.
static func _topple(world: Node, parent: Node, e: Dictionary, copy: Node3D, xf: Transform3D, vel: Vector3) -> void:
	var kind: String = e["kind"]
	var spec := spec_of(e)
	var sc: Vector3 = e["sc"]
	var box: AABB = e["box"]
	var h := box.end.y * sc.y
	var tree := kind == "tree" or kind == "palm"
	# (what knows its way of falling by itself needn't stand in the middle of its own model)
	var foot := Vector3(box.get_center().x, 0, box.get_center().z) * sc if kind == "solid" else Vector3.ZERO
	var b := RigidBody3D.new()
	b.name = "Fallen_" + kind
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 16
	b.mass = spec[2]
	b.angular_damp = 1.0
	b.linear_damp = 0.15
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.05
	b.physics_material_override = pm
	var trunk_w := (0.3 if tree else 0.2) * sc.x
	Art.shape_box(b, foot + Vector3(0, h * 0.5, 0), Vector3(trunk_w, h, trunk_w))
	if tree:
		var cw := maxf(box.size.x, box.size.z) * sc.x * 0.55
		Art.shape_box(b, Vector3(0, h * 0.68, 0), Vector3(cw, h * 0.42, cw))
	else:
		# the arm and its lamp / lights
		var ac := box.get_center() * sc
		Art.shape_box(b, Vector3(ac.x, h * 0.93, ac.z), Vector3(maxf(box.size.x * sc.x, 0.3), h * 0.12, maxf(box.size.z * sc.z, 0.3)))
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = foot + Vector3(0, h * (0.58 if tree else 0.42), 0)
	copy.scale = sc
	b.add_child(copy)
	parent.add_child(b)
	b.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, 0.06, 0))
	_fade(copy, 160.0)
	# it goes over the way it was pushed, its foot kicked along
	var push := Vector3(vel.x, 0, vel.z)
	var speed := push.length()
	push = push / speed if speed > 0.1 else Vector3.FORWARD
	var axis := Vector3.UP.cross(push).normalized()
	var w := clampf(speed * 0.08, 0.45, 1.9)
	b.angular_velocity = axis * w + Vector3(0, randf_range(-0.4, 0.4), 0)
	b.linear_velocity = push * (w * h * 0.35 + speed * 0.25) + Vector3.UP * 0.8
	Art.smooth(b)
	_keep(b)
	var base := xf * foot
	if tree:
		# the stump, splinters and a shower of leaves
		if _cyl == null:
			_cyl = CylinderMesh.new()
			_cyl.top_radius = 0.13
			_cyl.bottom_radius = 0.17
			_cyl.height = 0.5
			_cyl.radial_segments = 10
		var stump := MeshInstance3D.new()
		stump.mesh = _cyl
		stump.material_override = Art.surface("wood", 1.0, Color(0.55, 0.4, 0.28))
		stump.position = base + Vector3(0, 0.22, 0)
		stump.scale = Vector3(sc.x, 1.0, sc.x)
		stump.rotation = Vector3(randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
		parent.add_child(stump)
		stump.global_position = base + Vector3(0, 0.22, 0)
		_fade(stump, 120.0)
		Fx.splinters(parent, base + Vector3(0, 0.5, 0), Color(0.8, 0.66, 0.45), 12, 0.35, 4.0)
		var leaves := _colors(copy).filter(func(col: Color) -> bool: return col.g > col.r * 0.9 or col.r > 0.8)
		if leaves.is_empty():
			leaves = [Color("#5DAA4A"), Color("#7CC35A")]
		Fx.shards(parent, base + Vector3(0, h * 0.7, 0), leaves, 24, 0.12, 3.0, true)
		Fx.dust(parent, base + Vector3(0, 0.3, 0), 1.6, Color(0.6, 0.5, 0.38))
		_sfx(world, "crunch", base + Vector3(0, 1, 0), 6.0, 0.55)
		_sfx(world, "rattle", base + Vector3(0, 3, 0), 0.0, 0.7)
	else:
		# a jagged stub of pole and sparks
		var stub := Art.mesh_box(parent, Vector3.ZERO, Vector3(0.18, 0.32, 0.18), Art.flat(Color("#3B3F46"), 0.4, 0.6),
			Basis(Vector3(1.0, 0.0, randf_range(-1.0, 1.0)).normalized(), randf_range(-0.25, 0.25)))
		stub.global_position = base + Vector3(0, 0.16, 0)
		Fx.shards(parent, base + Vector3(0, 0.4, 0), [Color("#FFD23F"), Color("#FFF2A8"), Color("#FFFFFF")], 16, 0.035, 5.0)
		Fx.shards(parent, base + Vector3(0, 0.3, 0), [Color("#9AA0A8"), Color("#55585E")], 6, 0.08, 3.0)
		Fx.dust(parent, base + Vector3(0, 0.2, 0), 1.1)
		_sfx(world, "clang", base + Vector3(0, 1, 0), 6.0, 0.55)
		_sfx(world, "crunch", base, 2.0, 0.9)


## What you hear and see of a solid (solids.gd) that gives way, by what it's made of.
static func _noise(world: Node, parent: Node, e: Dictionary, cols: Array, at: Vector3, vel: Vector3) -> void:
	var big := clampf(float(spec_of(e)[2]) / 600.0, 0.0, 1.0)
	if e["made"] == "leaf":
		var room: Vector3 = (e["wb"] as AABB).size * 0.42
		Fx.leaves(parent, at, 26 + int(room.x * room.z * 40.0), e.get("tone", Color("#6B9A3E")), room, vel)
		_sfx(world, "rustle", at, 5.0, randf_range(0.8, 1.05))
		return
	match e["made"]:
		"metal":
			Fx.shards(parent, at, [Color("#FFD23F"), Color("#FFF2A8"), Color("#FFFFFF")], 8 + int(8.0 * big), 0.03, 4.5)
			Fx.shards(parent, at, cols, 5, 0.06, 3.0)
			_sfx(world, "clang", at, lerpf(0.0, 7.0, big), lerpf(1.15, 0.55, big) * randf_range(0.93, 1.07))
			if big > 0.3:
				_sfx(world, "crunch", at, 2.0, 0.8)
		"wood":
			Fx.splinters(parent, at, cols[0], 6 + int(8.0 * big), 0.3, 3.5)
			_sfx(world, "crunch", at, lerpf(0.0, 5.0, big), lerpf(1.2, 0.7, big) * randf_range(0.93, 1.07))
		"glass":
			Fx.shards(parent, at, [Color("#DDF2FF"), Color("#FFFFFF"), Color("#BFE3F5")], 20, 0.06, 4.0, true)
			_sfx(world, "shatter", at, 3.0, randf_range(0.85, 1.05))
		_:
			Fx.shards(parent, at, cols + [Color("#B8B2A6"), Color("#8D8980")], 10 + int(10.0 * big), lerpf(0.05, 0.12, big), 3.5)
			_sfx(world, "crash", at, lerpf(0.0, 7.0, big), lerpf(1.1, 0.6, big) * randf_range(0.93, 1.07))
	Fx.dust(parent, at, lerpf(0.7, 2.2, big), Color(0.85, 0.82, 0.76))


## Bursts into real pieces of itself.
static func _burst(world: Node, parent: Node, e: Dictionary, copy: Node3D, xf: Transform3D, vel: Vector3) -> void:
	var kind: String = e["kind"]
	var spec := spec_of(e)
	var sc: Vector3 = e["sc"]
	var box: AABB = e["box"]
	parent.add_child(copy)
	copy.global_transform = xf
	var xo := Transform3D(xf.basis.orthonormalized(), xf.origin)
	var sbox := AABB(box.position * sc, box.size * sc)
	var cols := _colors(copy)
	Fx.fracture(parent, copy, xo, sbox, spec[3], vel * 0.55, 2.2)
	copy.queue_free()
	var mid := xo * sbox.get_center()
	if kind == "solid":
		_noise(world, parent, e, cols, mid, vel)
		return
	Fx.dust(parent, mid, 1.3, Color(0.85, 0.82, 0.76))
	Fx.shards(parent, mid, cols, 10, 0.07, 3.5)
	match kind:
		"fountain":
			Fx.geyser(parent, xf.origin + Vector3(0, 0.4, 0), 22.0)
			_sfx(world, "crash", mid, 6.0, 0.6)
		"bus_stop":
			Fx.shards(parent, mid, [Color("#DDF2FF"), Color("#BFE3F5"), Color("#FFFFFF")], 22, 0.08, 4.0, true)
			_sfx(world, "shatter", mid, 4.0, 0.85)
			_sfx(world, "clang", mid, 2.0, 0.8)
		"picket_fence":
			Fx.splinters(parent, mid, cols[0], 10, 0.3, 3.5)
			_sfx(world, "crunch", mid, 2.0, 1.2)
		"shop_awning":
			_sfx(world, "rattle", mid, 0.0, 0.8)
		_:
			_sfx(world, "crash", mid, 4.0, 0.8)


## The small things that bend when they're hit: their shape has to be known by then (warm.gd).
static func bendable() -> Array:
	var out: Array = []
	for k in KINDS:
		if KINDS[k][0] == "shove":
			out.append(k)
	for k in LOOSE:
		if LOOSE[k][1] is String:
			out.append(k)
	for k in MADE["metal"]:
		if not k in out and not LOOSE.has(k):
			out.append(k)
	return out


## Shoved along, with a dent where it was hit.
static func _shove(world: Node, parent: Node, e: Dictionary, copy: Node3D, xf: Transform3D, vel: Vector3) -> void:
	var kind: String = e["kind"]
	var spec := spec_of(e)
	var box: AABB = e["box"]
	var m: float = spec[2]
	var b := RigidBody3D.new()
	b.name = "Shoved_" + kind
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 16
	b.mass = m
	b.angular_damp = 0.6
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	pm.bounce = 0.1
	b.physics_material_override = pm
	Art.shape_box(b, box.get_center(), box.size.max(Vector3(0.2, 0.2, 0.2)) * 0.95)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = box.get_center() - Vector3(0, box.size.y * 0.15, 0)
	b.add_child(copy)
	parent.add_child(b)
	b.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, 0.03, 0))
	_fade(copy, 120.0)
	var k := 1800.0 * 1.25 / (1800.0 + m)
	b.linear_velocity = vel * k + Vector3(0, 1.0 + vel.length() * 0.06, 0)
	b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)) * (0.5 + vel.length() * 0.05)
	if kind != "solid" or box.get_volume() > 0.3 and e["made"] == "metal":
		_dent_from(copy, b, box, vel.normalized(), clampf(vel.length() * 0.025, 0.12, 0.4))
	Art.smooth(b)
	_keep(b)
	if kind == "solid":
		_noise(world, parent, e, _colors(copy), xf * box.get_center(), vel)
		return
	var at := xf.origin + Vector3(0, box.size.y * 0.5, 0)
	Fx.shards(parent, at, _colors(copy), 8, 0.06, 3.0)
	Fx.dust(parent, xf.origin + Vector3(0, 0.2, 0), 1.0)
	_sfx(world, "clang", at, 6.0, 0.6 if m > 200.0 else 0.9)


## A dent on the side of `model` (inside body `b`, local box `box`) that something coming
## along world direction `dir` hit.
static func _dent_from(model: Node3D, b: Node3D, box: AABB, dir: Vector3, depth: float) -> void:
	if dir == Vector3.ZERO:
		return
	var ld := b.global_basis.inverse() * dir
	ld.y *= 0.3
	ld = ld.normalized()
	var half := box.size * 0.5
	# the point on the box's surface facing the hit
	var t := 1e9
	for a in 3:
		if absf(ld[a]) > 0.001:
			t = minf(t, half[a] / absf(ld[a]))
	var p := box.get_center() - ld * t
	p.y = box.position.y + box.size.y * 0.55
	Crumple.dent(model, b, p, ld * depth, maxf(0.35, minf(half.x, half.z) * 1.4))


# ------------------------------------------------------------------ loose things

## Water out of a pipe where something stood, for a while.
static func _leak(parent: Node, at: Vector3) -> void:
	var j := Fx.jet(parent, at + Vector3(0, 0.1, 0), Vector3(randf_range(-0.3, 0.3), 1, randf_range(-0.3, 0.3)).normalized(), 2.2, 36)
	j.get_tree().create_timer(9.0).timeout.connect(j.queue_free)


## A loose thing (`b`, a "Knock_..." body) just hit something, flying at `v` m/s. Hit hard
## enough, it breaks (or bends, if it's metal). Returns true if that happened.
static func knocked(world: Node, b: RigidBody3D, kind: String, other: Node, v: float) -> bool:
	if kind == "" or b.has_meta("smashed") or not b.is_inside_tree():
		return false
	var spec := loose_spec(kind)
	if v < float(spec[0]):
		return false
	b.set_meta("smashed", true)
	Tiles.let_go(b)
	if b.has_meta("room"):
		# (it doesn't come back when the room's furnished again)
		var no: Array = b.get_meta("room")
		no[0][no[1]] = true
	var model: Node3D = null
	for ch in b.get_children():
		if ch is Node3D and not (ch is CollisionShape3D):
			model = ch
	if model == null:
		return false
	var box: AABB = b.get_meta("box") if b.has_meta("box") else Interiors.model_aabb(kind)
	var parent := b.get_parent()
	var at := b.global_transform * box.get_center()
	var hit_dir := b.linear_velocity.normalized()
	if other is Node3D:
		hit_dir = (b.global_position - (other as Node3D).global_position)
		hit_dir.y = 0.0
		hit_dir = hit_dir.normalized() if hit_dir.length() > 0.01 else b.linear_velocity.normalized()
	if spec[1] is String:
		# metal: bent and dented, and it keeps flying
		_dent_from(model, b, box, hit_dir, clampf(v * 0.03, 0.12, 0.35))
		Fx.shards(parent, at, _colors(model), 5, 0.05, 2.5)
		_sfx(world, "clang", at, 4.0, randf_range(0.7, 0.85))
		return true
	var cols := _colors(model)
	Fx.fracture(parent, model, b.global_transform, box, spec[1], b.linear_velocity, 2.0)
	Fx.dust(parent, at, 1.0, Color(0.85, 0.82, 0.76))
	match kind:
		"porta_potty":
			Fx.fluff(parent, at + Vector3(0, 0.5, 0), 24, Color("#FFFFFF"))
			Fx.shards(parent, at, [Color("#3D7DD8"), Color("#2E5AAC"), Color("#FFFFFF")], 12, 0.1, 4.0, true)
			_sfx(world, "crunch", at, 4.0, 0.8)
		"trash_bags":
			Fx.fluff(parent, at, 18, Color("#2B2F36"))
			Fx.shards(parent, at, [Color("#F2E6C9"), Color("#9DD06A"), Color("#E63946"), Color("#FFFFFF")], 14, 0.07, 3.5, true)
			_sfx(world, "rattle", at, 2.0, 0.7)
		"news_box":
			Fx.shards(parent, at, [Color("#DDF2FF"), Color("#FFFFFF")], 12, 0.06, 3.5, true)
			Fx.shards(parent, at, [Color("#F4F1EA"), Color("#E9E2D0")], 10, 0.12, 3.0, true)  # newspapers
			_sfx(world, "shatter", at, 2.0, 1.1)
		"gas_pump":
			Fx.shards(parent, at, [Color("#FFD23F"), Color("#FFF2A8")], 14, 0.035, 5.0)
			var j := Fx.jet(parent, b.global_position + Vector3(0, 0.6, 0), Vector3.UP, 2.5, 40)
			j.get_tree().create_timer(1.2).timeout.connect(j.queue_free)
			_sfx(world, "crash", at, 6.0, 0.7)
			# (that's petrol)
			if world != null and world.get("boom") != null and world.multiplayer.is_server():
				var boom: Node = world.boom
				boom.get_tree().create_timer(randf_range(0.5, 1.3)).timeout.connect(func() -> void:
					if is_instance_valid(boom) and boom.is_inside_tree():
						boom.set_off("", at, 1.15))
		"gnome", "vase":
			# glazed pottery: in a lot of little pieces
			Fx.shards(parent, at, cols, 16, 0.045, 3.5)
			_sfx(world, "shatter", at, 0.0, randf_range(1.15, 1.35))
		"lamp":
			Fx.shards(parent, at + Vector3(0, 0.5, 0), [Color("#FFF2C8"), Color("#FFFFFF")], 12, 0.04, 3.0, true)
			_sfx(world, "shatter", at, -2.0, 1.25)
		"piano":
			Fx.splinters(parent, at, cols[0], 12, 0.4, 3.5)
			Fx.shards(parent, at + Vector3(0, 0.3, 0), [Color("#FFFFFF"), Color("#1B1B1B")], 20, 0.06, 4.0)  # the keys
			_sfx(world, "crash", at, 6.0, 0.65)
			_sfx(world, "clang", at, 0.0, 0.5)  # every string at once
		"couch":
			Fx.fluff(parent, at + Vector3(0, 0.3, 0), 22, Color("#FFF6E5"))
			Fx.splinters(parent, at, Color("#6B4A2F"), 6, 0.3, 3.0)
			_sfx(world, "crunch", at, 2.0, 0.8)
		"box":
			Fx.shards(parent, at, [Color("#C89B63"), Color("#B5864F"), Color("#E9DCC0")], 12, 0.1, 3.0, true)
			_sfx(world, "crunch", at, 0.0, 1.15)
		"display_case", "drinks_fridge", "vending_machine":
			# a front of glass, and whatever was behind it
			Fx.shards(parent, at + Vector3(0, 0.3, 0), [Color("#DDF2FF"), Color("#FFFFFF"), Color("#BFE3F5")], 22, 0.05, 4.5, true)
			if STOCK.has(kind):
				Fx.shards(parent, at, _stock(kind), 14, 0.07, 3.5, true)
			else:
				Fx.shards(parent, at, [Color("#F0D3A0"), Color("#F8DDE2"), Color("#FFFFFF"), Color("#C07A3A")], 12, 0.06, 3.0, true)  # cakes
			_sfx(world, "shatter", at, 4.0, randf_range(0.85, 1.0))
			_sfx(world, "crunch", at, 0.0, 0.8)
		"shop_shelf", "goods_shelf", "gondola", "bread_shelf":
			# everything on it, everywhere
			Fx.shards(parent, at + Vector3(0, 0.4, 0), _stock(kind), 26, 0.08, 4.0, true)
			Fx.shards(parent, at, cols, 6, 0.06, 3.0)
			_sfx(world, "rattle", at, 4.0, randf_range(0.8, 1.0))
			_sfx(world, "clang", at, 0.0, 0.7)
		"water_cooler":
			Fx.shards(parent, at + Vector3(0, 0.5, 0), [Color("#9FD8F5"), Color("#DDF2FF"), Color("#4D96FF")], 20, 0.05, 4.0, true)
			_sfx(world, "splash", at, 2.0, 1.2)
			_sfx(world, "crunch", at, -2.0, 1.2)
		"mannequin":
			Fx.shards(parent, at, cols, 10, 0.07, 3.5)
			_sfx(world, "bonk", at, 2.0, 0.8)
			_sfx(world, "crunch", at, 0.0, 1.3)
		_ when made_of(kind) == "clay":
			Fx.shards(parent, at, cols + [Color("#F6F3EC"), Color("#E6E1D6")], 18, 0.06, 3.6)
			Fx.shards(parent, at, cols, 6, 0.12, 2.6)
			_sfx(world, "shatter", at, 1.0, randf_range(0.7, 0.85))
			if kind in ["basin", "toilet", "sink_unit", "shower", "bathtub"]:
				_sfx(world, "splash", at, -6.0, 1.3)
				_leak(parent, at)
		_ when made_of(kind) == "glass":
			Fx.shards(parent, at, [Color("#DDF2FF"), Color("#FFFFFF"), Color("#BFE3F5"), Color("#CFE8F2")], 24, 0.05, 4.0, true)
			Fx.shards(parent, at, cols, 6, 0.07, 3.0)
			_sfx(world, "shatter", at, 1.0, randf_range(0.95, 1.2))
			if kind == "aquarium":
				_sfx(world, "splash", at, 3.0, 1.0)
				Fx.shards(parent, at, [Color("#FF8A3D"), Color("#FFD23F"), Color("#4D96FF")], 7, 0.08, 3.0, true)
		_ when made_of(kind) == "soft":
			Fx.fluff(parent, at + Vector3(0, 0.2, 0), 16, Color("#FFF6E5"))
			Fx.shards(parent, at, cols, 8, 0.1, 2.6, true)
			_sfx(world, "crunch", at, -3.0, randf_range(1.0, 1.25))
		_ when made_of(kind) == "stone":
			Fx.shards(parent, at, cols + [Color("#B8B2A6"), Color("#8D8980")], 20, 0.11, 3.2)
			_sfx(world, "crash", at, 4.0, randf_range(0.75, 0.9))
		_:
			Fx.shards(parent, at, cols, 8, 0.06, 3.0)
			if not LOOSE.has(kind):
				Fx.splinters(parent, at, cols[0], 9, 0.3, 3.2)
			if kind.begins_with("sign_") or kind in ["bench", "barrier", "coffee_table", "pallet_boxes", "cat_tree", "coat_rack", "shop_counter", "pew", "school_desk",
					"office_desk", "cinema_seats", "cafe_table", "pallet_rack", "salon_station", "whiteboard", "suitcase", "tyre_stack"]:
				Fx.splinters(parent, at, cols[0], 8, 0.28, 3.0)
			_sfx(world, "crunch", at, 2.0, randf_range(0.9, 1.2))
	b.queue_free()
	return true
