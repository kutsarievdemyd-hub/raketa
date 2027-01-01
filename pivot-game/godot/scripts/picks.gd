## Anything loose can be picked up: a chair out of somebody's kitchen, a bench, a gnome, a piano.
## It becomes a thing like the cargo (item.gd) for everybody at once: it can be carried, thrown,
## strapped down in the back of the truck, dropped off a bridge, sold (market.gd). Only so many of
## them at a time: what's been lying about longest goes back to being a part of the street.
extends Node

const Art = preload("res://scripts/art.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Interiors = preload("res://scripts/interiors.gd")
const ItemScript = preload("res://scripts/item.gd")

const MOST := 28            # of them at once
const HEAVIEST := 260.0     # kg (a piano's 230)
## Not these: you ride it, it's full of petrol, it's got water behind it.
const NOT := ["bicycle", "gas_pump", "hydrant"]

## What it's called, what somebody would give for it ($), how easily it breaks.
const THINGS := {
	"trash_can": ["Trash Can", 14, 0.4], "mailbox_blue": ["Mailbox (with mail)", 60, 0.3], "news_box": ["Yesterday's News", 32, 0.9],
	"bench": ["Park Bench", 55, 0.4], "cone": ["Traffic Cone", 6, 0.15], "barrier": ["Road Works (portable)", 22, 0.2],
	"trash_bags": ["Bag of Rubbish", 1, 0.8], "plant": ["Office Plant (alive?)", 16, 1.8], "coffee_table": ["Coffee Table", 40, 1.0],
	"coat_rack": ["Coat Rack", 18, 0.6], "cat_tree": ["Cat Tree", 26, 0.5], "shopping_cart": ["Shopping Cart, One Bad Wheel", 25, 0.2],
	"porta_potty": ["Porta-Potty (vacant, probably)", 90, 0.7], "pallet_boxes": ["Somebody's Whole Order", 75, 0.8],
	"stroller": ["Stroller (empty, checked twice)", 35, 0.5], "gnome": ["Garden Gnome", 28, 3.0], "vase": ["Vase", 65, 5.0],
	"piano": ["Grand Piano", 480, 0.8], "couch": ["Somebody's Couch", 110, 0.8], "lamp": ["Floor Lamp", 30, 2.0], "box": ["Box: No Idea", 12, 0.8],
	"drum": ["Drum", 38, 0.6], "hay_bale": ["Hay Bale", 9, 0.2], "hay_round": ["Hay, Round, Enormous", 30, 0.1],
	"milk_churn": ["Milk Churn", 34, 0.2], "wheelbarrow": ["Wheelbarrow", 27, 0.2], "mailbox_farm": ["Farmer's Mailbox", 15, 0.4],
	"bbq": ["Barbecue (still warm)", 58, 0.4], "slalom_red": ["Slalom Pole", 4, 0.3], "slalom_blue": ["Slalom Pole", 4, 0.3],
	"sledge": ["Sledge", 19, 0.5], "fire_bowl": ["Fire Bowl", 42, 0.3], "rope_post": ["Velvet Rope", 24, 0.3],
	"sign_works": ["Men at Work (not us)", 18, 0.3], "sign_yard": ["Yard Sale Sign", 3, 0.4],
	"armchair": ["Armchair", 60, 0.7], "aquarium": ["Aquarium (fish not included)", 85, 4.0], "arcade": ["Arcade Machine", 260, 1.6],
	"altar": ["Altar. An Actual Altar.", 200, 0.6], "amp": ["Amplifier", 90, 0.8], "atm": ["Cash Machine", 400, 0.2],
	"barber_chair": ["Barber's Chair", 140, 0.4], "bathtub": ["Bathtub", 95, 0.5], "bed": ["Double Bed", 130, 0.6], "bed_single": ["Bed", 80, 0.6],
	"blackboard": ["Blackboard (homework still on it)", 30, 1.2], "book_trolley": ["Library Trolley, Overdue", 32, 0.4],
	"bookshelf": ["Bookshelf", 45, 0.6], "booth": ["Diner Booth", 70, 0.5], "bust": ["Bust of Somebody Important", 120, 2.5],
	"cactus": ["Cactus (ow)", 14, 1.4], "cafe_chair": ["Cafe Chair", 14, 0.5], "cafe_table": ["Cafe Table", 26, 0.7], "cake": ["Wedding Cake", 45, 4.0],
	"cat_bed": ["Cat Bed (warm)", 12, 0.2], "checkout": ["Checkout", 60, 0.4], "clothes_rack": ["Rack of Clothes", 70, 0.3],
	"coffee_machine": ["Coffee Machine", 180, 1.5], "concierge_desk": ["Concierge's Desk", 110, 0.5], "cooker": ["Cooker", 85, 0.5],
	"copier": ["Photocopier (jammed)", 150, 0.8], "crt_tv": ["Telly, the Deep Kind", 22, 2.5], "dining_chair": ["Dining Chair", 16, 0.6],
	"dining_table": ["Dining Table", 75, 0.6], "dino": ["Dinosaur", 700, 1.2], "display_case": ["Display Case", 90, 2.5],
	"dresser": ["Dresser", 65, 0.6], "drinks_fridge": ["Fridge Full of Fizz", 140, 1.4], "drum_kit": ["Drum Kit (neighbours will pay more)", 160, 0.6],
	"dumbbell_rack": ["Rack of Dumbbells", 75, 0.1], "easel": ["Unfinished Masterpiece", 55, 1.0], "exhibit": ["Museum Exhibit", 220, 2.5],
	"extinguisher": ["Fire Extinguisher", 20, 0.15], "filing_cabinet": ["Filing Cabinet, Locked", 40, 0.2], "flamingo": ["Lawn Flamingo", 21, 1.0],
	"fridge": ["Fridge", 120, 0.6], "globe": ["The World", 36, 1.4], "grandfather_clock": ["Grandfather Clock", 190, 2.2],
	"guitar": ["Guitar", 95, 1.8], "harp": ["Harp", 380, 2.0], "jukebox": ["Jukebox", 320, 1.8], "knitting_basket": ["Knitting Basket", 11, 0.6],
	"laundry_basket": ["Somebody's Laundry", 5, 0.2], "lava_lamp": ["Lava Lamp", 24, 3.0], "luggage_cart": ["Luggage Cart", 45, 0.3],
	"mannequin": ["Mannequin (stop staring)", 33, 0.8], "mattress": ["Mattress", 25, 0.05], "meeting_table": ["Meeting Table", 90, 0.5],
	"microwave": ["Microwave", 25, 1.2], "mop_bucket": ["Mop and Bucket", 7, 0.3], "nightstand": ["Nightstand", 20, 0.6],
	"office_chair": ["Office Chair (it spins)", 42, 0.4], "office_desk": ["Office Desk", 60, 0.5], "oil_drum": ["Oil Drum", 13, 0.1],
	"organ": ["Church Organ", 600, 0.7], "parcels": ["Parcels, Undelivered", 38, 1.0], "pew": ["Pew", 50, 0.3], "pigeon": ["Pigeon", 2, 0.2],
	"pizza_boxes": ["Somebody's Pizza", 3, 1.2], "pool_table": ["Pool Table", 280, 0.6], "popcorn": ["Popcorn Machine", 130, 1.8],
	"pulpit": ["Pulpit", 95, 0.4], "rocking_chair": ["Rocking Chair", 48, 0.7], "salon_station": ["Salon Mirror", 85, 2.0],
	"school_desk": ["School Desk (gum included)", 15, 0.4], "side_table_phone": ["Rotary Phone Table", 40, 2.5], "sideboard": ["Sideboard", 70, 0.6],
	"snowman": ["Snowman", 1, 2.0], "soccer_goal": ["Goal!", 45, 0.2], "stool": ["Stool", 10, 0.4], "step_ladder": ["Step Ladder", 18, 0.2],
	"stove": ["Stove", 90, 0.4], "suitcase": ["Suitcase (it ticks)", 50, 0.3], "teddy": ["Teddy", 15, 0.05], "toilet": ["Toilet", 35, 1.8],
	"tool_chest": ["Tool Chest", 105, 0.2], "treadmill": ["Treadmill", 150, 0.6], "trophy": ["Trophy (second place)", 30, 0.8],
	"tv_flat": ["Flat Telly", 170, 4.0], "tv_stand": ["Telly on a Stand", 120, 2.5], "tyre_stack": ["Tyres", 28, 0.05],
	"umbrella_stand": ["Umbrella Stand", 12, 1.5], "vending_machine": ["Vending Machine", 300, 1.0], "wardrobe": ["Wardrobe", 85, 0.6],
	"washing_machine": ["Washing Machine", 110, 0.5], "water_cooler": ["Water Cooler", 40, 1.2], "weight_bench": ["Weight Bench", 60, 0.2],
	"wet_floor": ["Wet Floor Sign (it's dry)", 5, 0.8], "whiteboard": ["Whiteboard", 28, 0.6], "writing_desk": ["Writing Desk", 80, 0.6],
	"scarecrow": ["Scarecrow", 20, 0.4], "doormat": ["Doormat", 4, 0.05], "bread_shelf": ["Shelf of Bread", 48, 0.6], "shop_shelf": ["Shelf of Shopping", 55, 0.7],
	"cod": ["Cod (surprised)", 24, 0.1], "swordfish": ["Swordfish (cross)", 160, 0.1], "old_boot": ["Somebody's Left Boot", 5, 0.03], "anchor": ["Anchor (a ship wants it back)", 75, 0.03],
	"lobster_pot": ["Lobster Pot, Vacant", 22, 0.3], "treasure_chest": ["Treasure Chest", 900, 0.2],
	"goods_shelf": ["Shelf of Goods", 60, 0.6], "gondola": ["Supermarket Shelf", 70, 0.6], "lockers": ["Lockers", 45, 0.2],
}

var world: Node
var first := -1                 # world.items' number of the first of them (the rest follow)
var _held := {}                 # number -> when somebody last had hold of it
var _taken := {}                # host: what's been taken ("base", or a room and a number) -> true
var _clock := 0.0


static func title(kind: String) -> String:
	if kind.begins_with("limb_"):
		return load("res://scripts/parts.gd").title(kind)
	return THINGS[kind][0] if THINGS.has(kind) else kind.capitalize()


## What somebody would give for one that's still whole.
static func price(kind: String, kg: float) -> int:
	return int(THINGS[kind][1]) if THINGS.has(kind) else 6 + int(kg * 0.8)


static func can(b) -> bool:
	if not b is RigidBody3D or not is_instance_valid(b) or (b as RigidBody3D).collision_layer & 16 == 0 or b.is_queued_for_deletion():
		return false
	# (by what it's marked as, not by its name: the second chair in a room is called @RigidBody3D@4711)
	var kind: String = b.get_meta("kind", "")
	return kind != "" and not kind in NOT and not b.has_meta("smashed") and not b.has_meta("burst") and (b as RigidBody3D).mass <= HEAVIEST


## What the mover who sees `b` in front of them has to say about it for everybody to find theirs.
static func about(b: RigidBody3D) -> Array:
	if b.has_meta("room"):
		var r: Array = b.get_meta("room")
		if r.size() >= 4:
			return ["room", r[2], r[3], r[1]]
	if b.has_meta("base"):
		return ["base", b.get_meta("base")]
	return ["near"]


## Where the model's own origin is, on the body `b`.
static func _model_at(b: RigidBody3D) -> Transform3D:
	if b.has_meta("base") and b.has_meta("box"):
		return b.global_transform * Transform3D(Basis(), (b.get_meta("box") as AABB).position - Interiors.model_aabb(b.get_meta("kind")).position)
	return b.global_transform


# ------------------------------------------------------------------ taking hold of something

## The local mover puts their hands on `b`, at `at`.
func ask(b: RigidBody3D, at: Vector3) -> void:
	var xf := _model_at(b)
	world.request_pick([about(b), b.get_meta("kind"), Transform3D(xf.basis.orthonormalized(), xf.origin), b.mass, at])


## Host: mover `id` wants that. Everybody gets it, unless somebody was quicker.
func grant(a: Array, id: int) -> void:
	if a.size() < 5 or not world.players.has(id) or not world.is_playing():
		return
	var at: Vector3 = a[4]
	if at.distance_to(world.players[id].global_position) > 7.0 or String(a[1]) in NOT or float(a[3]) > HEAVIEST:
		return
	var key := str(a[0])
	if a[0][0] != "near":
		if _taken.has(key):
			return
	var slot := _slot()
	if slot < 0:
		world._event_to(id, "pick_full", [])
		return
	if a[0][0] != "near":
		_taken[key] = true
	var was = null
	if slot < world.items.size():
		var old = world.items[slot]
		if not old.sold:
			was = [old.kind, old.model.global_transform, old.mass, old.is_broken()]
	_held[slot] = world.time
	world._event_all("pick", [slot, a[0], a[1], a[2], a[3], a[4], id, was])
	if a[0][0] == "room" and world.police != null:
		world.police.crime(id, "lift", at)


## Host: nobody's hands on it, something else has got hold of `b` (the Claw: crates.gd). Its number, or -1.
func claim(b: RigidBody3D, at: Vector3) -> int:
	var a := about(b)
	var key := str(a)
	var slot := _slot()
	if slot < 0 or a[0] != "near" and _taken.has(key):
		return -1
	if a[0] != "near":
		_taken[key] = true
	var was = null
	if slot < world.items.size():
		var old = world.items[slot]
		if not old.sold:
			was = [old.kind, old.model.global_transform, old.mass, old.is_broken()]
	_held[slot] = world.time
	var xf := _model_at(b)
	world._event_all("pick", [slot, a, b.get_meta("kind"), Transform3D(xf.basis.orthonormalized(), xf.origin), b.mass, at, 0, was])
	return slot


## Host: something's come out of the sea (fishing.gd), at `fast` m/s. Its number, or -1.
func fished(kind: String, kg: float, xf: Transform3D, fast: Vector3, turn: Vector3) -> int:
	var slot := _slot()
	if slot < 0:
		return -1
	var was = null
	if slot < world.items.size():
		var old = world.items[slot]
		if not old.sold:
			was = [old.kind, old.model.global_transform, old.mass, old.is_broken()]
	_held[slot] = world.time
	world._event_all("pick", [slot, ["sea"], kind, xf, kg, xf.origin, 0, was])
	var it = world.items[slot]
	it.set_meta("wet", world.time)       # (it doesn't break on the way out: item.gd)
	it.linear_velocity = fast
	it.angular_velocity = turn
	return slot


## A number for one more: a new one, or that of the one nobody's touched for longest.
func _slot() -> int:
	var items: Array = world.items
	if first >= 0:
		for i in range(first, items.size()):
			if items[i].sold:
				return i
	if first < 0 or items.size() - first < MOST:
		return items.size()
	var best := -1
	var oldest := 1e9
	for i in range(first, items.size()):
		var it = items[i]
		if it.strapped or String(it.kind).begins_with("limb_") or not world.holders_of(it).is_empty() or _in_something(it):
			continue
		var when: float = _held.get(i, 0.0)
		for id in world.players:
			if world.players[id].global_position.distance_to(it.global_position) < 12.0:
				when += 1000.0      # (not from under their noses, if it can be helped)
		if when < oldest:
			oldest = when
			best = i
	return best


func _in_something(it) -> bool:
	for v in world.vehicles:
		if v != null and v.in_cargo(v.global_transform, it.global_position):
			return true
	return false


# ------------------------------------------------------------------ what everybody does about it

## [number, which one, kind, where its model is, kg, where they took hold of it, who, what had the number before].
func take(a: Array) -> void:
	var slot: int = a[0]
	var kind: String = a[2]
	var xf: Transform3D = a[3]
	if first < 0:
		first = slot
	if slot > world.items.size():
		return
	var src := _find(a[1], kind, xf.origin)
	if src != null:
		if src.has_meta("room"):
			var no: Array = src.get_meta("room")
			no[0][no[1]] = true
		Tiles.let_go(src)
		src.collision_layer = 0
		src.collision_mask = 0
		src.visible = false
		src.queue_free()
	if slot < world.items.size():
		_let_lie(slot, a[7])
	var it = _make(slot, kind, xf, float(a[4]))
	if slot < world.items.size():
		world.items[slot] = it
	else:
		world.items.append(it)
	var me = world.local_player()
	if me != null and me.peer_id == int(a[6]):
		me.got(it, a[5])
	if world.anchors.has("people") and a[1][0] == "room" and world.time > 1.0:
		world.anchors["people"].robbed(xf.origin)


func _find(which: Array, kind: String, at: Vector3) -> RigidBody3D:
	match which[0]:
		"sea":
			return null              # (it wasn't anywhere before)
		"room":
			var house: Dictionary = world.shells.house(int(which[1]))
			if house.is_empty():
				return null
			var sh = world.shells.opened.get(int(which[1]))
			if sh != null:
				for root in sh.roots:
					if is_instance_valid(root) and String(root.name) == String(which[2]):
						for n in root.get_children():
							if n is RigidBody3D and int(n.get_meta("no", -1)) == int(which[3]) and not n.is_queued_for_deletion():
								return n
			# (nobody's in there over here: it's gone when somebody looks)
			if not house.has("gone"):
				house["gone"] = {}
			if not house["gone"].has(String(which[2])):
				house["gone"][String(which[2])] = {}
			house["gone"][String(which[2])][int(which[3])] = true
			return null
		"base":
			for b in world.level_root.get_children():
				if b is RigidBody3D and b.has_meta("base") and b.get_meta("base") is Vector3 and (b.get_meta("base") as Vector3).distance_squared_to(which[1]) < 0.0025 \
						and b.get_meta("kind", "") == kind and not b.is_queued_for_deletion():
					return b
			return null
	# whatever of its kind is nearest
	var best: RigidBody3D = null
	var d := 9.0
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 3.0
	q.shape = ball
	q.transform.origin = at
	q.collision_mask = 16
	for hit in world.get_world_3d().direct_space_state.intersect_shape(q, 64):
		var b = hit["collider"]
		if not can(b) or b.get_meta("kind") != kind:
			continue
		var far: float = (b as Node3D).global_position.distance_squared_to(at)
		if far < d:
			d = far
			best = b
	return best


func _make(slot: int, kind: String, xf: Transform3D, kg: float):
	var it = ItemScript.new()
	var box: AABB = Interiors.model_aabb(kind)
	it.setup(world, slot, title(kind), kind, kg, price(kind, kg), THINGS[kind][2] if THINGS.has(kind) else 0.0 if kind.begins_with("limb_") else 0.7, (box.size * 0.5).max(Vector3.ONE * 0.05))
	it.junk = true
	it.picked = true
	it.heavy = kg >= 40.0        # (a bench goes under one arm, a wardrobe doesn't)
	it.model.position -= box.get_center()
	Art.shape_box(it, Vector3.ZERO, (box.size * Vector3(0.96, 1.0, 0.96)).max(Vector3.ONE * 0.08))
	it.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	it.center_of_mass = Vector3(0, -box.size.y * 0.15, 0)
	Art.outside(it.model)
	world.level_root.add_child(it)
	it.global_transform = Transform3D(xf.basis, xf * box.get_center())
	it.spawn = it.global_transform
	it.setup_network_role(world.multiplayer.is_server())
	return it


## Number `slot` is wanted for something else: what had it is a loose thing in the street again.
func _let_lie(slot: int, was) -> void:
	var old = world.items[slot]
	if was != null and not bool(was[3]):
		var City = load("res://scripts/city.gd")
		var kind: String = was[0]
		var xf: Transform3D = was[1]
		var box: AABB = Interiors.model_aabb(kind)
		var holder := Node3D.new()
		var m := Art.folded(kind)
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		m.position += shift
		holder.add_child(m)
		var at := xf * Vector3(box.get_center().x, box.position.y, box.get_center().z)
		City._knock_node({"root": world.level_root}, holder, "Knock_" + kind, float(was[2]), at, 0.0, box.size * 0.96, 110.0, "bonk")
		var b := holder.get_parent() as RigidBody3D
		b.set_meta("kind", kind)
		b.set_meta("box", AABB(box.position + shift, box.size))
		b.set_meta("base", at)
		b.global_transform = Transform3D(xf.basis.orthonormalized(), at + Vector3(0, 0.01, 0))
	old.collision_layer = 0
	old.collision_mask = 0
	old.remove_from_group("items")
	old.queue_free()


## One of them's gone for good (sold, say): its number stays, with nothing to see.
func gone(slot: int) -> void:
	if slot < 0 or slot >= world.items.size():
		return
	var it = world.items[slot]
	it.visible = false
	it.collision_layer = 0
	it.collision_mask = 0
	it.freeze = true
	it.remove_from_group("items")
	it.sold = true
	_held[slot] = -1e6


func _physics_process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0 or first < 0 or world == null or not world.multiplayer.is_server():
		return
	_clock = 0.5
	for i in range(first, world.items.size()):
		if not world.holders_of(world.items[i]).is_empty():
			_held[i] = world.time
