## What's behind the wall the truck just went through. The room is dressed and furnished for
## whatever the building is: a shop gets what its sign says it sells (a bakery has bread and a
## cake under glass, a barber has the chairs and the mirrors, a laundrette has its machines,
## one of them out of order), offices have desks and a whiteboard with the plan on it,
## warehouses have racks of pallets, and the landmarks get their own (a cinema, a church, a
## school, a station hall, a hotel lobby, a parking garage with a car in it...).
## Everything here is built in the room's own frame: x across, y up, +z out through the hole
## (the wall's face is at z = 0, the back wall at z = -d). A model turned by PI faces the hole.
## The furniture can be shoved about, and the truck smashes it (smash.gd LOOSE).
extends RefCounted

const Art = preload("res://scripts/art.gd")

const SIDE := 0.13   # what stands against a side wall keeps this far from it (the collider is 0.1 in)
const BACK := 0.05   # ...and this far from the back wall
const FRONT := -0.45 # the inside of the front wall

const WHOLE := ["church", "cinema", "museum", "bank", "cityhall", "library", "foyer"]   # halls that aren't furnished a bay at a time
const WALLPAPERS := ["#F3E3C3", "#CFE6D8", "#F6D3D8", "#D8DDF3", "#FFF1C9", "#E4D2F0", "#D7EEF2", "#F2DCC2"]
const THEMES_HOUSE := ["living", "kitchen", "bedroom", "living"]
const THEMES_CITY := ["living", "kitchen", "music", "den", "bedroom"]

## A shop's room, from what its sign says it sells (anything else is a "store").
const SHOP_THEMES := {
	"bakery": "bakery", "pies": "bakery", "be happy": "bakery", "ice cream": "bakery",
	"coffee": "cafe", "coffee & chaos": "cafe", "bubble wrap & tea": "cafe", "smoothies": "cafe", "juice bar": "cafe",
	"brunch": "cafe", "cocktails": "cafe", "pub": "cafe",
	"noodles": "restaurant", "fish & chips": "restaurant", "salads (sadly)": "restaurant", "since 1999": "restaurant",
	"tacos": "restaurant", "it's sinking good": "restaurant", "deli": "restaurant", "diner": "restaurant",
	"sandwiches": "restaurant", "curry house": "restaurant", "noodle soup": "restaurant", "sushi": "restaurant",
	"chowder": "restaurant", "crab shack": "restaurant", "fishmonger": "restaurant",
	"hair salon": "salon", "barber": "salon", "dog groomer": "salon", "groomer": "salon",
	"same you, cleaner": "laundry", "laundry": "laundry",
	"tailor": "boutique", "swimwear": "boutique", "beach shop": "boutique", "souvenirs": "boutique", "surf hire": "boutique",
	"fortunes & sunscreen": "boutique",
	"furniture": "furniture", "everything must go": "furniture", "gently used": "furniture", "mattresses": "furniture",
	"office chairs": "furniture", "carpets": "furniture",
	"use your legs": "gym", "gym": "gym", "backs fixed": "gym", "dance studio": "dance",
	"it's not you": "garage", "body shop": "garage", "forklift hire": "garage", "metal works": "garage",
	"we cover pianos": "office", "legit business": "office", "boat taxi": "office", "sailing school": "office",
	"storage": "storage", "self storage": "storage", "cardboard boxes": "warehouse", "crates, mostly": "warehouse",
	"it's just one container": "warehouse",
	"books": "books", "comics": "books", "records": "books",
}

## What a "store" keeps on its shelves, and the things it's proud of.
const STORES := {
	"fruit": ["shop_shelf", ["banana", "banana", "pallet_boxes"]],
	"slightly glued": ["goods_shelf", ["vase", "vase", "vase"]],
	"lighting": ["goods_shelf", ["lamp", "lava_lamp", "lamp", "lava_lamp"]],
	"electronics": ["goods_shelf", ["crt_tv", "arcade", "crt_tv"]],
	"watch repair": ["goods_shelf", ["grandfather_clock", "cuckoo_clock", "wall_clock"]],
	"office supplies": ["goods_shelf", ["filing_cabinet", "office_chair"]],
	"hardware": ["goods_shelf", ["tool_chest", "oil_drum"]],
	"window repair": ["goods_shelf", ["mirror", "mirror"]],
	"windows": ["goods_shelf", ["mirror", "mirror"]],
	"legit business": ["goods_shelf", ["parcels", "box"]],
}
const ON_WALL := ["cuckoo_clock", "wall_clock"]

## Things that go against the walls of each kind of home: [model, where, mass].
## where: "back" (against the back wall), "left"/"right" (side walls), "mid", "corner".
const ROOMS := {
	"living": [["couch", "back", 45.0], ["coffee_table", "mid", 14.0], ["tv_stand", "right", 18.0], ["lamp", "corner", 4.0],
		["plant", "corner", 7.0], ["armchair", "left", 25.0]],
	"kitchen": [["kitchenette", "back", 120.0], ["fridge", "back", 60.0], ["washing_machine", "back", 55.0], ["microwave", "left", 10.0], ["plant", "corner", 7.0],
		["side_table_phone", "right", 8.0]],
	"bedroom": [["mattress", "back", 15.0], ["side_table_phone", "back", 8.0], ["lamp", "corner", 4.0], ["bookshelf", "left", 30.0],
		["mirror", "right", 14.0], ["shoes", "mid", 1.5], ["knitting_basket", "mid", 2.0], ["rocking_chair", "corner", 12.0],
		["cat_tree", "corner", 9.0]],
	"music": [["piano", "back", 120.0], ["drum", "mid", 8.0], ["guitar", "right", 3.0], ["grandfather_clock", "left", 40.0],
		["plant", "corner", 7.0]],
	"den": [["arcade", "back", 70.0], ["bookshelf", "back", 30.0], ["globe", "mid", 5.0], ["coat_rack", "corner", 6.0],
		["aquarium", "left", 30.0]],
}

## Metal things go clang when they're knocked about.
const CLANGY := ["shop_shelf", "goods_shelf", "gondola", "cafe_chair", "office_chair", "filing_cabinet", "oil_drum", "tool_chest",
	"pallet_rack", "clothes_rack", "dumbbell_rack", "weight_bench", "drinks_fridge", "vending_machine", "whiteboard",
	"washing_machine", "fridge", "barber_chair", "shopping_cart", "trash_can", "treadmill", "forklift"]

static var _aabbs: Dictionary = {}
static var _smash: GDScript = null
static var _rooms: GDScript = null


# ------------------------------------------------------------------ what it is

static func theme_for(b: Dictionary, rng: RandomNumberGenerator) -> String:
	if b.has("interior"):
		return b["interior"]
	if b.get("shop", false):
		return SHOP_THEMES.get(b.get("shop_kind", ""), "store")
	if b["kind"] == "house":
		return THEMES_HOUSE[rng.randi() % THEMES_HOUSE.size()]
	var roll := rng.randf()
	match b.get("style", ""):
		"glass":
			if roll < 0.8:
				return "office"
		"deco":
			if roll < 0.5:
				return "office"
		"modern":
			if roll < 0.25:
				return "office"
		"loft":
			if roll < 0.45:
				return "warehouse"
	return THEMES_CITY[rng.randi() % THEMES_CITY.size()]


## How the room looks: its walls, floor and ceiling, its light and the lamps that give it.
static func look(theme: String, rng: RandomNumberGenerator) -> Dictionary:
	var L := {"wall": null, "floor": null, "ceil": Art.inside("plaster", 3.0, Color(0.97, 0.96, 0.93)),
		"light": Color("#FFE2B8"), "energy": 1.1, "fixture": "lamp", "skirt": Color("#F7F3EA")}
	var pick := func(cols: Array) -> Color: return Color(cols[rng.randi() % cols.size()])
	match theme:
		"attic":
			L["wall"] = Art.inside("planks", 2.4, Color(0.82, 0.66, 0.48))
			L["floor"] = Art.inside("planks", 2.4, Color(0.70, 0.55, 0.40))
			L["ceil"] = L["wall"]
			L["light"] = Color("#FFD59A")
			L["energy"] = 1.0
			L["skirt"] = null
		"office":
			L["wall"] = Art.inside("plaster", 3.0, Color("#EEF0F2"))
			L["floor"] = Art.inside("rug", 1.2, pick.call(["#8AA0BA", "#93AB9A", "#B7A592"]))
			L["fixture"] = "panels"
			L["light"] = Color("#F2F6FF")
			L["energy"] = 1.25
			L["skirt"] = Color("#5E646E")
		"bakery", "cafe", "restaurant":
			L["wall"] = Art.inside("plaster", 3.0, pick.call(["#F6E3C8", "#E8F1E4", "#F8DDE2", "#FFF1C9", "#F3D9C2"]))
			L["floor"] = Art.inside("wood", 1.4, Color(0.86, 0.72, 0.58)) if theme == "cafe" \
				else Art.inside("tiles", 1.2, pick.call(["#F2E2C8", "#E6D3BC", "#DDE3E8"]))
			L["fixture"] = "pendants"
			L["light"] = Color("#FFE6C4")
			L["energy"] = 1.25
		"salon":
			L["wall"] = Art.inside("plaster", 3.0, pick.call(["#F8DDE2", "#D7EEF2", "#E4D2F0", "#F4F1EA"]))
			L["floor"] = Art.inside("tiles", 1.2, Color("#EDEDED"))
			L["fixture"] = "panels"
			L["light"] = Color("#FFF4E8")
			L["energy"] = 1.2
		"laundry":
			L["wall"] = Art.inside("plaster", 3.0, Color("#D7EEF2"))
			L["floor"] = Art.inside("tiles", 1.2, Color("#DDE8EE"))
			L["fixture"] = "panels"
			L["light"] = Color("#F2F6FF")
			L["energy"] = 1.2
		"boutique", "furniture", "books":
			L["wall"] = Art.inside("plaster", 3.0, Color("#CFE6D8") if theme == "books" else pick.call(["#F7F3EA", "#F6E3C8", "#EDE7F3"]))
			L["floor"] = Art.inside("carpet", 1.0, Color("#C9B9A6")) if theme == "furniture" else Art.inside("wood", 1.4, Color(0.9, 0.8, 0.68))
			L["fixture"] = "pendants"
			L["light"] = Color("#FFEBD0")
			L["energy"] = 1.2
		"store", "supermarket", "convenience":
			L["wall"] = Art.inside("plaster", 3.0, pick.call(["#F4F4F0", "#EEF3F7", "#F7F1E6"]))
			L["floor"] = Art.inside("tiles", 1.2, Color("#E6E6E2"))
			L["fixture"] = "panels"
			L["light"] = Color("#F4F8FF")
			L["energy"] = 1.3
		"gym", "dance":
			L["wall"] = Art.inside("plaster", 3.0, Color("#E8EEF2") if theme == "gym" else Color("#F7F3EA"))
			L["floor"] = Art.flat(Color("#3A3D44"), 0.9) if theme == "gym" else Art.inside("wood", 1.4, Color(1.0, 0.9, 0.78))
			L["fixture"] = "panels"
			L["light"] = Color("#F4F8FF") if theme == "gym" else Color("#FFE2C8")
			L["energy"] = 1.25
		"warehouse", "hangar", "storage", "garage", "parking":
			L["wall"] = Art.inside("brick", 2.0, Color(0.86, 0.78, 0.72)) if theme == "garage" \
				else Art.inside("concrete", 3.0, Color("#D6D3CC"))
			L["floor"] = Art.inside("concrete", 3.0, Color("#B9B8B2"))
			L["ceil"] = Art.inside("concrete", 3.0, Color("#C9C7C0"))
			L["fixture"] = "highbay"
			L["light"] = Color("#EEF4FF")
			L["energy"] = 1.3
			L["skirt"] = null
		"cinema":
			L["wall"] = Art.flat(Color("#2B2D42"), 0.9)
			L["floor"] = Art.inside("carpet", 1.0, Color("#6B1F2A"))
			L["ceil"] = Art.flat(Color("#1E2030"), 0.9)
			L["fixture"] = "none"
			L["light"] = Color("#FFD9B0")
			L["energy"] = 0.6
			L["skirt"] = Color("#1E2030")
		"church":
			L["wall"] = Art.inside("plaster", 3.0, Color("#F3E9D6"))
			L["floor"] = Art.inside("stone", 2.4, Color("#CFC8BC"))
			L["fixture"] = "chandelier"
			L["energy"] = 1.15
			L["skirt"] = Color("#6B4A2F")
		"school":
			L["wall"] = Art.inside("plaster", 3.0, Color("#EAF0D8"))
			L["floor"] = Art.inside("tiles", 1.2, Color("#D8CBB0"))
			L["fixture"] = "panels"
			L["light"] = Color("#F6F8FF")
			L["energy"] = 1.2
		"terminal":
			L["wall"] = Art.inside("plaster", 3.0, Color("#F4F7FA"))
			L["floor"] = Art.inside("tiles", 1.2, Color("#D9DDE2"))
			L["fixture"] = "panels"
			L["light"] = Color("#F2F6FF")
			L["energy"] = 1.3
			L["skirt"] = Color("#8E98A3")
		"drill":
			L["wall"] = Art.inside("plaster", 3.0, Color("#F1E3C6"))
			L["floor"] = Art.inside("wood", 1.4, Color(0.82, 0.7, 0.6))
			L["energy"] = 1.2
		"kitchen_pro":
			L["wall"] = Art.inside("bathtile", 1.2, Color("#F6F8F6"))
			L["floor"] = Art.inside("bathtile", 1.6, Color("#A9B0B6"))
			L["fixture"] = "panels"
			L["light"] = Color("#F6F9FF")
			L["energy"] = 1.3
			L["skirt"] = Color("#8E98A3")
		"wc", "bath":
			L["wall"] = Art.inside("bathtile", 1.2, pick.call(["#CFE8EE", "#F6D9DE", "#D8EBD6", "#FFFFFF", "#F6E8C6"]))
			L["floor"] = Art.inside("bathtile", 0.8, pick.call(["#7F9EA8", "#B79E88", "#8FA384", "#6E7A86"]))
			L["light"] = Color("#FFF4E4")
			L["skirt"] = Color("#FFFFFF")
		"stock":
			L["wall"] = Art.inside("plaster", 3.0, Color("#DAD7CF"))
			L["floor"] = Art.inside("concrete", 2.0, Color("#B4B2AB"))
			L["light"] = Color("#FFF1DC")
			L["skirt"] = null
		"staff", "crew":
			L["wall"] = Art.inside("plaster", 3.0, pick.call(["#E9EFE4", "#F4EBDD", "#E4ECF2"]))
			L["floor"] = Art.inside("tiles", 1.2, pick.call(["#C9BBA4", "#AEB8BE"]))
			L["light"] = Color("#FFF1DC")
		"hall":
			L["wall"] = Art.inside("wallpaper", 1.8, pick.call(["#EFE0BF", "#D9E6DC", "#E9D9D2"]))
			L["floor"] = Art.inside("tiles", 0.9, pick.call(["#C7B79C", "#A9A79F", "#B98F72"]))
			L["light"] = Color("#FFDCA8")
			L["skirt"] = Color("#6B4A2F")
		"reception", "meeting":
			L["wall"] = Art.inside("plaster", 3.0, pick.call(["#E8EDF2", "#F1EDE4", "#E3ECE8"]))
			L["floor"] = Art.inside("parquet", 1.44, Color(0.92, 0.84, 0.74)) if theme == "reception" else Art.inside("rug", 1.2, Color("#7F9BB8"))
			L["fixture"] = "panels"
			L["light"] = Color("#FFF6EA")
			L["energy"] = 1.25
			L["skirt"] = Color("#5E646E")
		"foyer":
			L["wall"] = Art.inside("plaster", 3.0, Color("#8E2F3A"))
			L["floor"] = Art.inside("rug", 1.6, Color("#8E2F3A"))
			L["fixture"] = "chandelier"
			L["light"] = Color("#FFD9A0")
			L["energy"] = 1.35
			L["skirt"] = Color("#D9B44A")
		"corridor", "canteen":
			L["wall"] = Art.inside("plaster", 3.0, Color("#EAF0D8") if theme == "corridor" else Color("#FBE9C6"))
			L["floor"] = Art.inside("tiles", 1.1, Color("#CFC7B2") if theme == "corridor" else Color("#D9B08C"))
			L["fixture"] = "panels"
			L["light"] = Color("#F8F8F4")
			L["energy"] = 1.25
			L["skirt"] = Color("#4F8A6B")
		"firebay":
			L["wall"] = Art.inside("brick", 2.0, Color(0.95, 0.9, 0.86))
			L["floor"] = Art.inside("concrete", 3.0, Color("#AEB2B5"))
			L["ceil"] = Art.inside("concrete", 3.0, Color("#D3D3CE"))
			L["fixture"] = "highbay"
			L["light"] = Color("#F4F7FF")
			L["energy"] = 1.4
			L["skirt"] = Color("#C0392B")
		"porch":
			L["wall"] = Art.inside("plaster", 3.0, Color("#F3E9D6"))
			L["floor"] = Art.inside("stone", 2.4, Color("#CFC8BC"))
			L["skirt"] = Color("#6B4A2F")
		"clockroom":
			L["wall"] = Art.inside("brick", 2.0, Color(0.92, 0.72, 0.62))
			L["floor"] = Art.inside("wood", 1.4, Color(0.7, 0.55, 0.42))
			L["light"] = Color("#FFD9A0")
			L["skirt"] = Color("#5B3A26")
		"museum", "bank", "cityhall":
			L["wall"] = Art.inside("plaster", 3.0, Color({"museum": "#5C7F78", "bank": "#EDE3CC", "cityhall": "#DCE3EA"}[theme]))
			L["floor"] = Art.inside("marble", 2.4, Color({"museum": "#E9DEC8", "bank": "#FFFFFF", "cityhall": "#E4E8EA"}[theme]))
			L["fixture"] = "chandelier"
			L["light"] = Color("#FFE9C8")
			L["energy"] = 1.4
			L["skirt"] = Color("#6B4A2F")
		"library":
			L["wall"] = Art.inside("plaster", 3.0, Color("#D9C7A0"))
			L["floor"] = Art.inside("parquet", 1.44, Color(0.86, 0.72, 0.6))
			L["fixture"] = "chandelier"
			L["light"] = Color("#FFE0B0")
			L["energy"] = 1.35
			L["skirt"] = Color("#5B3A26")
		"diner":
			L["wall"] = Art.inside("bathtile", 1.2, Color("#CDEBE4"))
			L["floor"] = Art.inside("checker", 1.2, Color("#FFFFFF"))
			L["fixture"] = "pendants"
			L["light"] = Color("#FFEBD0")
			L["energy"] = 1.35
			L["skirt"] = Color("#D8453F")
		"kitchen":
			L["wall"] = Art.inside("plaster", 3.0, pick.call(["#FFF1C9", "#D7EEF2", "#F4E1D2", "#DDEBD6"]))
			L["floor"] = Art.inside("tiles", 0.9, pick.call(["#D9C4A6", "#C3CDD2", "#CDB6A4"]))
		"bedroom":
			L["wall"] = Art.inside("wallpaper", 1.6, pick.call(["#D8DDF3", "#F6D3D8", "#D7EEF2", "#F2DCC2", "#DCEBD8"]))
			L["floor"] = Art.inside("parquet", 1.44, Color(1.0, 0.94, 0.86)) if rng.randf() < 0.5 else Art.inside("wood", 1.4, Color(0.96, 0.84, 0.7))
			L["light"] = Color("#FFDDB0")
		"hotel":
			L["wall"] = Art.inside("wallpaper", 1.6, Color("#F2DCC2"))
			L["floor"] = Art.inside("marble", 2.4, Color("#FFF6E8"))
			L["fixture"] = "chandelier"
			L["energy"] = 1.2
		_:
			L["wall"] = Art.inside("wallpaper", 1.6, Color(WALLPAPERS[rng.randi() % WALLPAPERS.size()]))
			L["floor"] = Art.inside("wood", 1.4, Color(1.0, 0.92, 0.82) if rng.randf() < 0.5 else Color(0.82, 0.7, 0.6))
			if rng.randf() < 0.4:
				L["floor"] = Art.inside("parquet", 1.44, Color(1.0, 0.93, 0.84))
	return L


## The light, and what hangs from the ceiling to give it.
static func fixtures(root: Node3D, L: Dictionary, w: float, d: float, H: float) -> void:
	var along := maxi(1, roundi(w / 6.5))   # (a wide hall has a row of them)
	for k in along:
		var lamp := OmniLight3D.new()
		lamp.light_color = L["light"]
		lamp.light_energy = L["energy"]
		lamp.omni_range = maxf(4.5, minf(d, 9.0) + 1.5)
		lamp.position = Vector3((k - (along - 1) * 0.5) * w / along, H - 0.5, -d * 0.55)
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 40.0
		lamp.distance_fade_length = 15.0
		root.add_child(lamp)
	if along > 1 and L["fixture"] == "chandelier":
		for k in along:
			deco(root, "chandelier", Vector3((k - (along - 1) * 0.5) * w / along, H - 0.96, -d * 0.55), 0.0)
		return
	match L["fixture"]:
		"lamp":
			deco(root, "ceiling_lamp", Vector3(0, H, -d * 0.55), 0.0)
		"pendants":
			for sx in [-1.0, 1.0]:
				deco(root, "ceiling_lamp", Vector3(sx * w * 0.22, H, -d * 0.5), 0.0)
		"panels":
			var glow := Art.glow(Color("#F6FAFF"), 1.6)
			var frame := Art.flat(Color("#E9ECEF"), 0.6)
			var n := 2 if d < 4.5 else 3
			for k in n:
				var z := -d * (k + 0.6) / (n + 0.2)
				for sx in [-1.0, 1.0]:
					var p := Vector3(sx * w * 0.22, H - 0.02, z)
					_flat(root, p, Vector3(0.7, 0.03, 0.34), frame)
					_flat(root, p - Vector3(0, 0.012, 0), Vector3(0.62, 0.02, 0.26), glow)
		"highbay":
			var shade := Art.flat(Color("#4A4F57"), 0.5, 0.5)
			var bulb := Art.glow(Color("#F2F7FF"), 2.2)
			for z in ([-d * 0.5] if d < 4.5 else [-d * 0.3, -d * 0.72]):
				_flat(root, Vector3(0, H - 0.25, z), Vector3(0.03, 0.5, 0.03), shade)
				_flat(root, Vector3(0, H - 0.55, z), Vector3(0.6, 0.16, 0.6), shade)
				_flat(root, Vector3(0, H - 0.64, z), Vector3(0.48, 0.02, 0.48), bulb)
		"chandelier":
			deco(root, "chandelier", Vector3(0, H - 0.96, -d * 0.55), 0.0)


static func _flat(root: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := Art.mesh_box(root, pos, size, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ placing things

static func model_aabb(model: String) -> AABB:
	return Art.model_box(model)


## How much room a model takes on the floor when turned by `yaw`: (along x, along z).
static func foot(model: String, yaw: float) -> Vector2:
	var s := model_aabb(model).size
	return Vector2(s.z, s.x) if absf(sin(yaw)) > 0.5 else Vector2(s.x, s.z)


## Where its origin goes for the middle of its footprint to be at room (x, z).
static func _origin(model: String, x: float, z: float, yaw: float) -> Vector3:
	var box := model_aabb(model)
	var c := box.get_center()
	var off := Basis(Vector3.UP, yaw) * Vector3(c.x, 0.0, c.z)
	return Vector3(x - off.x, -box.position.y, z - off.z)


## Half the room a footprint of `size` (x, z) takes when turned by `yaw`: (along x, along z).
static func _half(size: Vector2, yaw: float) -> Vector2:
	var c := absf(cos(yaw))
	var sn := absf(sin(yaw))
	return Vector2(size.x * c + size.y * sn, size.x * sn + size.y * c) * 0.5


## Room for a footprint of half size `e` at about (x, z): pushed in off the walls, and checked
## against everything already in the room, and its doors (and, if it's `tall`, its windows).
## Returns where it goes, or null if it doesn't fit. `along`: it may slide that way (x or z) by
## as much as `slide` to find room.
static func _claim(root: Node3D, x: float, z: float, e: Vector2, tall: bool = false, along := Vector2.ZERO, slide: float = 0.0):
	if not root.has_meta("occ"):
		return Vector2(x, z)
	var w: float = root.get_meta("w")
	var d: float = root.get_meta("d")
	var x_lo := -w * 0.5 + (0.03 if root.get_meta("open_l", false) else SIDE) + e.x
	var x_hi := w * 0.5 - (0.03 if root.get_meta("open_r", false) else SIDE) - e.x
	var z_lo := -d + BACK + e.y
	var z_hi := FRONT - e.y
	if x_lo > x_hi or z_lo > z_hi:
		return null
	var occ: Array = root.get_meta("occ")
	var low: Array = root.get_meta("low", []) if tall else []
	var steps := 1 + 2 * int(slide / 0.12)
	for k in steps:
		var off := along * (0.12 * ((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var at := Vector2(clampf(x + off.x, x_lo, x_hi), clampf(z + off.y, z_lo, z_hi))
		var r := Rect2(at - e, e * 2.0)
		if _is_free(r, occ, low):
			occ.append(r)
			return at
	return null


static func _is_free(r: Rect2, occ: Array, low: Array) -> bool:
	var q := r.grow(-0.015)
	for o in occ:
		if q.intersects(o):
			return false
	for o in low:
		if q.intersects(o):
			return false
	return true


const TALL := 1.12    # (higher than a window sill)
const DRAPED := ["living", "kitchen", "bedroom", "music", "den"]   # rooms with curtains

static func is_tall(model: String) -> bool:
	return model_aabb(model).end.y > TALL


## A thing you can shove about (and the truck can smash), the middle of its footprint at (x, z)
## (or as near as the walls let it). Nothing if there's no room for it there.
static func put(root: Node3D, model: String, x: float, z: float, yaw: float, mass: float, quiet: bool = false,
		along := Vector2.ZERO, slide: float = 0.0) -> RigidBody3D:
	var s3 := model_aabb(model).size
	var at = _claim(root, x, z, _half(Vector2(s3.x, s3.z), yaw), is_tall(model), along, slide)
	if at == null:
		if root.has_meta("skipped") and not quiet:
			(root.get_meta("skipped") as Array).append(model)
		return null
	return furniture(root, model, _origin(model, at.x, at.y, yaw), yaw, mass)


static func furniture(root: Node3D, model: String, pos: Vector3, yaw: float, mass: float) -> RigidBody3D:
	var box := model_aabb(model)
	var b := RigidBody3D.new()
	b.name = "Furniture_" + model
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 4 | 8 | 16
	b.mass = mass
	b.angular_damp = 0.8
	b.linear_damp = 0.3
	var pm := PhysicsMaterial.new()
	pm.friction = 0.75
	pm.bounce = 0.1
	b.physics_material_override = pm
	var size := box.size.max(Vector3(0.12, 0.12, 0.12))
	Art.shape_box(b, box.get_center(), size * 0.96)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = box.get_center() - Vector3(0, size.y * 0.15, 0)
	var m := Art.folded(model)
	b.add_child(m)
	b.set_meta("kind", model)
	b.set_meta("model", m)
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.body_entered.connect(_on_bump.bind(b))
	Art.smooth(b)
	root.add_child(b)
	b.position = pos + Vector3(0, 0.02, 0)
	b.rotation.y = yaw
	b.sleeping = true
	return b


## `n`, that stood still in room `root` (on a wall, under the ceiling), comes off it and flies.
static func loosen(root: Node3D, n: Node3D, vel: Vector3, spin: Vector3) -> RigidBody3D:
	var kind := String(n.get_meta("prop", ""))
	var box := bounds(n)
	var xf := n.global_transform
	var sc := xf.basis.get_scale()
	var size := (box.size * sc).max(Vector3(0.06, 0.06, 0.06))
	var b := RigidBody3D.new()
	b.name = "Loose_" + (kind if kind != "" else "thing")
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 16
	b.mass = clampf(size.x * size.y * size.z * 180.0, 1.0, 60.0)
	b.angular_damp = 0.5
	b.continuous_cd = true
	Art.shape_box(b, box.get_center() * sc, size * 0.94)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = box.get_center() * sc
	n.get_parent().remove_child(n)
	b.add_child(n)
	n.transform = Transform3D(Basis.from_scale(sc), Vector3.ZERO)
	b.set_meta("box", AABB(box.position * sc, box.size * sc))
	b.set_meta("kind", kind)
	b.set_meta("model", n)
	Art.outside(n)
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.body_entered.connect(_on_bump.bind(b))
	root.add_child(b)
	b.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	b.linear_velocity = vel
	b.angular_velocity = spin
	Art.smooth(b)
	return b


## How big what's drawn of `n` is, in its own frame.
static func bounds(n: Node3D) -> AABB:
	var out := AABB()
	var any := false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = (n as MeshInstance3D).mesh.get_aabb()
		any = true
	for ch in n.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null and (ch as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var a: AABB = (ch as Node3D).transform * (ch as MeshInstance3D).mesh.get_aabb()
			out = out.merge(a) if any else a
			any = true
	return out


## A plain box you can shove (a table under a cloth, a pile of rugs).
static func block(root: Node3D, size: Vector3, x: float, z: float, yaw: float, m: Material, mass: float, y: float = 0.0) -> RigidBody3D:
	if y == 0.0:
		var at = _claim(root, x, z, _half(Vector2(size.x, size.z), yaw))
		if at == null:
			return null
		x = at.x
		z = at.y
	var b := RigidBody3D.new()
	b.name = "Furniture_block"
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 4 | 8 | 16
	b.mass = mass
	b.angular_damp = 0.8
	b.linear_damp = 0.3
	Art.shape_box(b, Vector3(0, size.y * 0.5, 0), size * 0.96)
	var holder := Node3D.new()
	Art.mesh_box(holder, Vector3(0, size.y * 0.5, 0), size, m)
	b.add_child(holder)
	b.set_meta("model", holder)
	Art.smooth(b)
	root.add_child(b)
	b.position = Vector3(x, y + 0.02, z)
	b.rotation.y = yaw
	b.sleeping = true
	return b


## Something that doesn't move (on a wall, hanging from the ceiling).
static func deco(root: Node3D, model: String, pos: Vector3, yaw: float) -> Node3D:
	var m := Art.folded(model)
	m.position = pos
	m.rotation.y = yaw
	root.add_child(m)
	return m


## A model standing on top of a piece of furniture (it goes where that goes, and breaks with it).
## `at` is in the furniture's own frame.
static func on_top(body: RigidBody3D, model: String, at: Vector3, yaw: float, stand: bool = true) -> Node3D:
	if body == null or not body.has_meta("model"):
		return null
	var holder: Node3D = body.get_meta("model")
	var m := Art.folded(model)
	m.position = at - Vector3(0, model_aabb(model).position.y if stand else 0.0, 0)
	m.rotation.y = yaw
	holder.add_child(m)
	return m


## Against the back wall, facing the hole, the middle of it at x.
static func at_back(root: Node3D, model: String, x: float, d: float, mass: float, slide: float = 0.0, quiet: bool = false) -> RigidBody3D:
	return put(root, model, x, -d + BACK + foot(model, PI).y * 0.5, PI, mass, quiet, Vector2.RIGHT, slide)


## Against a side wall (side -1: left, +1: right), facing into the room, its middle at z.
## (Nothing where that side is open: the room goes on there.)
static func at_side(root: Node3D, model: String, side: float, z: float, w: float, mass: float, slide: float = 0.9, quiet: bool = false) -> RigidBody3D:
	if root.get_meta("open_l" if side < 0.0 else "open_r", false):
		return null
	var yaw := -PI / 2 if side < 0.0 else PI / 2
	return put(root, model, side * (w * 0.5 - SIDE - foot(model, yaw).x * 0.5), z, yaw, mass, quiet, Vector2.DOWN, slide)


## The stretches of a line across the room at depth z that are clear for something `deep` metres
## deep: [Vector2(from, to), ...], the longest first.
static func _stretches(root: Node3D, w: float, z: float, deep: float, tall: bool) -> Array:
	var spans: Array = [Vector2(-w * 0.5 + (0.03 if root.get_meta("open_l", false) else SIDE), w * 0.5 - (0.03 if root.get_meta("open_r", false) else SIDE))]
	var blocks: Array = (root.get_meta("occ", []) as Array).duplicate()
	if tall:
		blocks.append_array(root.get_meta("low", []))
	for o in blocks:
		var r: Rect2 = o
		if r.position.y > z + deep * 0.5 - 0.02 or r.end.y < z - deep * 0.5 + 0.02:
			continue
		var next: Array = []
		for s in spans:
			if r.end.x <= s.x or r.position.x >= s.y:
				next.append(s)
				continue
			if r.position.x - s.x > 0.3:
				next.append(Vector2(s.x, r.position.x))
			if s.y - r.end.x > 0.3:
				next.append(Vector2(r.end.x, s.y))
		spans = next
	spans.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.y - p.x > q.y - q.x)
	return spans


## A row of things along a line at depth z: as many as fit (in order), in the middle of the
## longest clear stretch, and what doesn't fit there in the next one.
static func _line(root: Node3D, items: Array, w: float, z_of: Callable, gap: float, yaw: float) -> Array:
	var rest := items.duplicate()
	var out: Array = []
	var deep := 0.0
	var tall := false
	for e in items:
		deep = maxf(deep, foot(e[0], yaw).y)
		tall = tall or is_tall(e[0])
	for s in _stretches(root, w, z_of.call(deep), deep, tall):
		var fit: Array = []
		var total := 0.0
		for e in rest.duplicate():
			var fw: float = foot(e[0], yaw).x
			var more: float = fw + (gap if not fit.is_empty() else 0.0)
			if total + more > s.y - s.x:
				continue
			total += more
			fit.append([e[0], e[1], fw])
			rest.erase(e)
		var x: float = (s.x + s.y - total) * 0.5
		for e in fit:
			var b := put(root, e[0], x + e[2] * 0.5, z_of.call(foot(e[0], yaw).y), yaw, e[1])
			if b != null:
				out.append(b)
			x += e[2] + gap
		if rest.is_empty():
			break
	return out


## A row of things against the back wall (round the doors in it).
static func back_row(root: Node3D, items: Array, w: float, d: float, gap: float = 0.1) -> Array:
	return _line(root, items, w, func(deep: float) -> float: return -d + BACK + deep * 0.5, gap, PI)


## A row of things across the room at depth z, facing the hole, the row in the middle.
static func across(root: Node3D, items: Array, w: float, z: float, gap: float = 0.15, yaw: float = PI) -> Array:
	return _line(root, items, w, func(_deep: float) -> float: return z, gap, yaw)


## On a wall: the back one (side 0) or a side one, its back flat against it. It moves along the
## wall to where there's no door, no window and nothing else hanging; null if there's nowhere.
static func on_wall(root: Node3D, model: String, side: float, x_or_z: float, y: float, w: float, d: float) -> Node3D:
	if side != 0.0 and root.get_meta("open_l" if side < 0.0 else "open_r", false):
		return null
	var box := model_aabb(model)
	var half := box.size.x * 0.5 + 0.03
	var lo := -w * 0.5 + 0.06 + half if side == 0.0 else -d + 0.06 + half
	var hi := w * 0.5 - 0.06 - half if side == 0.0 else FRONT - half
	if lo > hi:
		return null
	var which := 0 if side == 0.0 else -1 if side < 0.0 else 1
	var at = clear_wall(root, which, x_or_z, half, y + box.position.y, y + box.end.y, lo, hi)
	if at == null:
		return null
	if side == 0.0:
		return deco(root, model, Vector3(at, y, -d + 0.02), PI)
	return deco(root, model, Vector3(side * (w * 0.5 - 0.02), y, at), -PI / 2 if side < 0.0 else PI / 2)


## The nearest place to `want` along wall `which` (0 the back, -1 the left, 1 the right) where
## there's `half` metres of bare wall either side, from y0 to y1 up it: no door, no window (nor
## its curtains) and nothing else hanging. It's taken from then on. Null if there's nowhere.
static func clear_wall(root: Node3D, which: int, want: float, half: float, y0: float, y1: float, lo: float, hi: float):
	if lo > hi:
		return null
	var hung: Array = root.get_meta("hung", [])
	var holes: Array = root.get_meta("holes_in", [])
	var drapes: float = 0.36 if root.get_meta("theme", "") in DRAPED else 0.0
	for k in 41:
		var at := clampf(want + 0.12 * ((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0), lo, hi)
		var ok := true
		for h in holes:
			var more: float = drapes if h[3] > 0.45 else 0.0
			if h[0] == which and at + half > h[1] - more and at - half < h[2] + more and y1 > h[3] - 0.04 and y0 < h[4] + 0.04 + more * 0.6:
				ok = false
				break
		if ok:
			for h in hung:
				if h[0] == which and at + half > h[1] and at - half < h[2] and y1 > h[3] - 0.04 and y0 < h[4] + 0.04:
					ok = false
					break
		if not ok:
			continue
		hung.append([which, at - half, at + half, y0, y1])
		root.set_meta("hung", hung)
		return at
	return null


## In a corner, whichever one is free (the back ones first).
static func corner(root: Node3D, model: String, mass: float, rng: RandomNumberGenerator, back_first: bool = true) -> RigidBody3D:
	var w: float = root.get_meta("w", 4.0)
	var d: float = root.get_meta("d", 4.0)
	var sx := -1.0 if rng.randf() < 0.5 else 1.0
	var spots: Array = [[sx, -d], [-sx, -d], [sx, 0.0], [-sx, 0.0]]
	if not back_first:
		spots = [[sx, 0.0], [-sx, 0.0], [sx, -d], [-sx, -d]]
	for sp in spots:
		if root.get_meta("open_l" if sp[0] < 0.0 else "open_r", false):
			continue   # (no corner there)
		var b := put(root, model, sp[0] * w, sp[1], PI if sp[1] < 0.0 else 0.0, mass, true)
		if b != null:
			return b
	if root.has_meta("skipped"):
		(root.get_meta("skipped") as Array).append(model)
	return null


## A table with a chair either side of it.
static func table_for_two(root: Node3D, x: float, z: float, rng: RandomNumberGenerator) -> void:
	if put(root, "cafe_table", x, z, (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.06, 0.06), 14.0) == null:
		return
	put(root, "cafe_chair", x - 0.64, z + rng.randf_range(-0.05, 0.05), -PI / 2 + rng.randf_range(-0.15, 0.15), 5.0)
	put(root, "cafe_chair", x + 0.64, z + rng.randf_range(-0.05, 0.05), PI / 2 + rng.randf_range(-0.15, 0.15), 5.0)


## Tables in the space between z_back and z_front (z_front nearer the hole).
static func tables(root: Node3D, w: float, z_back: float, z_front: float, rng: RandomNumberGenerator, middle: bool = false) -> void:
	var xs: Array = [-(w * 0.5 - 1.0), w * 0.5 - 1.0]
	if middle and w >= 5.7:
		xs.append(0.0)
	# from the back of the space to its front, one row every 1.35 m
	var lo := minf(z_back, z_front)
	var hi := maxf(z_back, z_front)
	var r := lo + 0.6
	while r <= hi - 0.6:
		for x in xs:
			table_for_two(root, x, r, rng)
		r += 1.35


# ------------------------------------------------------------------ breaking

static func _on_bump(other: Node, b: RigidBody3D) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	var v := b.linear_velocity.length()
	var kind: String = b.get_meta("kind", "")
	if _smash == null:
		_smash = load("res://scripts/smash.gd")
	if kind != "" and _smash.knocked(b.get_tree().get_first_node_in_group("world"), b, kind, other, v):
		return
	if v < 1.5:
		return
	if v > 3.0 and not b.has_meta("out"):
		b.set_meta("out", true)
		Art.outside(b)
	var now := Time.get_ticks_msec() * 0.001
	if now - float(b.get_meta("last_snd", -10.0)) < 0.3:
		return
	b.set_meta("last_snd", now)
	var sfx = b.get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		sfx.play_at("clang" if kind in CLANGY else "bonk", b.global_position, clampf(-14.0 + v * 2.0, -14.0, 0.0), randf_range(0.85, 1.2))


# ------------------------------------------------------------------ the rooms

static func furnish(root: Node3D, theme: String, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String = "") -> void:
	root.set_meta("w", w)
	root.set_meta("d", d)
	root.set_meta("occ", (root.get_meta("clear", []) as Array).duplicate())
	root.set_meta("skipped", [])
	if _rooms == null:
		_rooms = load("res://scripts/rooms.gd")
	if _rooms.furnish(root, theme, w, d, H, rng, kind):
		return
	match theme:
		"bakery":
			_bakery(root, w, d, H, rng)
		"cafe":
			_cafe(root, w, d, H, rng)
		"restaurant":
			_restaurant(root, w, d, H, rng)
		"salon":
			_salon(root, w, d, H, rng, kind)
		"laundry":
			_laundry(root, w, d, H, rng)
		"boutique":
			_boutique(root, w, d, H, rng)
		"furniture":
			_furniture_shop(root, w, d, H, rng, kind)
		"books":
			_books(root, w, d, H, rng, kind)
		"store":
			_store(root, w, d, H, rng, kind)
		"supermarket":
			_supermarket(root, w, d, H, rng)
		"convenience":
			_convenience(root, w, d, H, rng)
		"gym":
			_gym(root, w, d, H, rng)
		"dance":
			_dance(root, w, d, H, rng)
		"garage":
			_garage(root, w, d, H, rng, kind)
		"office":
			_office(root, w, d, H, rng, kind)
		"warehouse", "hangar":
			_warehouse(root, w, d, H, rng, theme == "hangar")
		"storage":
			_storage(root, w, d, H, rng)
		"parking":
			_parking(root, w, d, H, rng)
		"cinema":
			_cinema(root, w, d, H, rng)
		"church":
			_church(root, w, d, H, rng)
		"school":
			_school(root, w, d, H, rng)
		"terminal":
			_terminal(root, w, d, H, rng)
		"hotel":
			_hotel(root, w, d, H, rng)
		"drill":
			_drill(root, w, d, H, rng)
		_:
			_home(root, theme, w, d, H, rng)
	_rooms.dress(root, theme, w, d, H, rng, kind)


## Where the counter goes: far enough from the back wall for the staff and the shelves behind.
static func _counter_z(d: float) -> float:
	return -d + 1.55 if d >= 3.0 else -d + 0.55


static func _bakery(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var zc := _counter_z(d)
	if d >= 3.0:
		back_row(root, [["bread_shelf", 40.0], ["drinks_fridge", 120.0], ["bread_shelf", 40.0]], w, d, 0.12)
	var again: bool = root.get_meta("again", false)
	var line := across(root, [["display_case", 90.0], ["display_case", 90.0]] if again else [["display_case", 90.0], ["shop_counter", 80.0]], w, zc, 0.1)
	if line.size() > 1:
		on_top(line[1], "cake", Vector3(0.6, 1.0, 0.02), rng.randf() * TAU)
	tables(root, w, zc + 0.95, FRONT, rng)
	on_wall(root, "menu_cafe", -1.0, zc + 0.2 if d < 4.0 else -d * 0.55, 1.45, w, d)
	put(root, "wet_floor", rng.randf_range(-0.6, 0.6), minf(zc + 0.85, -0.7), rng.randf() * TAU, 2.0)
	corner(root, "plant", 7.0, rng, false)


static func _cafe(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var zc := _counter_z(d)
	if d >= 3.0:
		back_row(root, [["drinks_fridge", 120.0], ["bread_shelf", 40.0], ["bookshelf", 30.0]], w, d, 0.15)
	if root.get_meta("again", false):
		# the comfortable end: a fire, armchairs, somebody's half-finished novel
		at_side(root, "fireplace", 1.0, -d * 0.5, w, 300.0, 1.5, true)
		put(root, "couch", 0.0, -d * 0.5, -PI * 0.5, 45.0, true)
		put(root, "coffee_table", 1.1, -d * 0.5, PI * 0.5, 14.0, true)
		zc = -d + 0.6
	else:
		var line := across(root, [["shop_counter", 80.0], ["display_case", 90.0]], w, zc, 0.1)
		if line.size() > 0:
			on_top(line[0], "coffee_machine", Vector3(0.6, 1.0, 0.04), PI)
	corner(root, "plant", 7.0, rng, false)
	tables(root, w, zc + 0.95, FRONT, rng, true)
	on_wall(root, "menu_cafe", 0.0 if d < 3.0 else -1.0, zc + 0.2 if d >= 3.0 else 0.0, 1.45 if d >= 3.0 else 1.9, w, d)


static func _restaurant(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	back_row(root, [["kitchenette", 120.0], ["drinks_fridge", 120.0]], w, d, 0.2)
	on_wall(root, "menu_food", -1.0, -d * 0.5 if d >= 3.6 else -d + 1.2, 1.5, w, d)
	if d >= 4.2:
		if not root.get_meta("open_r", false):
			at_side(root, "shop_counter", 1.0, -d + 1.35, w, 80.0)
		elif not root.get_meta("again", false):
			at_side(root, "shop_counter", -1.0, -d + 1.35, w, 80.0)
		tables(root, w, -d + 2.2, FRONT, rng, true)
	else:
		tables(root, w, -d + 1.0, FRONT, rng)
	on_wall(root, "painting", 1.0, maxf(-d + 2.6, -1.4), 1.6, w, d)


static func _salon(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	var zs: Array = [-d + 1.05]
	if d >= 4.6:
		zs.append(-d + 2.6)
	for side in [-1.0, 1.0]:
		for z in zs:
			if at_side(root, "salon_station", side, z, w, 60.0) == null:
				continue
			var cx: float = side * (w * 0.5 - SIDE - 0.4 - 0.75)
			var seat := put(root, "barber_chair", cx, z, PI / 2 if side < 0.0 else -PI / 2, 70.0)
			# (whoever cuts it stands behind the chair, a little to one side: people.gd)
			if seat != null and (cx > 0.0) == (side > 0.0):
				var spots: Array = root.get_meta("spots", [])
				spots.append(["snip", Vector3(seat.position.x - side * 0.66, 0.035, seat.position.z + 0.16), PI / 2 if side < 0.0 else -PI / 2])
				root.set_meta("spots", spots)
	var desk: RigidBody3D = null
	if root.get_meta("again", false):
		back_row(root, [["mirror", 15.0], ["shop_shelf", 60.0], ["mirror", 15.0]], w, d, 0.2)
	else:
		desk = put(root, "shop_counter", 0.0, -d + BACK + 1.05, PI, 80.0, true, Vector2.RIGHT, 1.0)
		back_row(root, [["shop_shelf", 60.0]], w, d, 0.2)
	if kind in ["dog groomer", "groomer"] and desk != null:
		on_top(desk, "cat_bed", Vector3(0.6, 1.0, 0.0), 0.3)
		put(root, "cat_tree", rng.randf_range(-0.4, 0.4), -d * 0.5, rng.randf() * TAU, 9.0)
	# in a deep one, where one waits (and hears everything about everybody)
	if d >= 6.0:
		var on := -1.0 if root.get_meta("open_r", false) else 1.0
		var where := -d + 4.7
		if at_side(root, "couch", on, where, w, 45.0, 0.6) != null:
			put(root, "coffee_table", on * (w * 0.5 - SIDE - 1.55), where, PI / 2, 12.0)
			put(root, "armchair", on * (w * 0.5 - SIDE - 2.75), where, -PI / 2 * on, 25.0, true)
	# the waiting corner by the door
	if d >= 3.6:
		at_side(root, "coat_rack", 1.0, FRONT - 0.4, w, 6.0)
		put(root, "armchair", -w, FRONT - 0.5, PI * 0.85, 25.0)
	corner(root, "plant", 7.0, rng, false)


static func _laundry(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var items: Array = []
	for k in 8:
		items.append(["washing_machine", 55.0])
	var row := back_row(root, items, w, d, 0.04)
	if row.size() > 1:
		var bad: RigidBody3D = row[rng.randi() % row.size()]
		var box := model_aabb("washing_machine")
		on_top(bad, "sign_ooo", Vector3(box.get_center().x, box.size.y * 0.62, box.position.z - 0.006), 0.0)
	if d >= 3.6:
		at_side(root, "clothes_rack", -1.0, -d * 0.6, w, 15.0)
		for k in 3:
			at_side(root, "cafe_chair", 1.0, -d + 1.2 + k * 0.55, w, 5.0)
	at_side(root, "vending_machine", 1.0 if d < 3.6 else -1.0, FRONT - 0.5, w, 200.0)
	put(root, "trash_can", w * 0.5 - SIDE - 0.3, FRONT - 0.35, 0.0, 9.0)


static func _boutique(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	for side in [-1.0, 1.0]:
		put(root, "mannequin", side * (w * 0.5 - SIDE - 0.3), FRONT - 0.35, PI + side * 0.3, 12.0)
	if d >= 3.6:
		back_row(root, [["mirror", 15.0], ["shop_counter", 80.0], ["clothes_rack", 15.0]], w, d, 0.25)
		for side in [-1.0, 1.0]:
			at_side(root, "clothes_rack", side, -d * 0.55, w, 15.0)
	else:
		back_row(root, [["clothes_rack", 15.0], ["clothes_rack", 15.0], ["mirror", 15.0]], w, d, 0.3)
	if d >= 5.0:
		# an island of rails down the middle, and someone modelling the new line in front of it
		for side in [-1.0, 1.0]:
			put(root, "clothes_rack", side * 0.42, -d * 0.52, PI / 2, 15.0)
		put(root, "mannequin", 0.0, -d * 0.52 + 1.3, PI + rng.randf_range(-0.4, 0.4), 12.0)
	corner(root, "plant", 7.0, rng)


static func _furniture_shop(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	match kind:
		"mattresses":
			back_row(root, [["mattress", 15.0], ["mattress", 15.0], ["mattress", 15.0]], w, d, 0.2)
			put(root, "lamp", -w * 0.5 + SIDE + 0.25, -d * 0.5, 0.0, 4.0)
			if d >= 3.6:
				put(root, "mattress", 0.0, -d * 0.45, PI + 0.2, 15.0)
		"office chairs":
			for k in 6:
				var x := (k % 3 - 1) * 1.1
				var z := -d + 0.8 + float(k >= 3) * 1.2
				if z < FRONT - 0.3:
					put(root, "office_chair", x, z, rng.randf() * TAU, 12.0)
			at_back(root, "office_desk", w * 0.5 - SIDE - 0.8, d, 50.0)
		"carpets":
			var rug := [Color("#B5443B"), Color("#2E5A8C"), Color("#D9A21B"), Color("#3E7D5A"), Color("#8C2F39")]
			for k in 5:
				block(root, Vector3(1.9, 0.035, 1.3), rng.randf_range(-0.15, 0.15) - 0.8, -d + 0.9 + rng.randf_range(-0.1, 0.1),
					rng.randf_range(-0.25, 0.25), Art.inside("carpet", 1.0, rug[k]), 12.0, k * 0.04)
			at_back(root, "shop_counter", w * 0.5 - SIDE - 0.95, d, 80.0)
		_:
			var row := back_row(root, [["couch", 45.0], ["bookshelf", 30.0]], w, d, 0.4)
			if row.size() > 0 and d >= 3.4 and (row[0] as Node3D).has_meta("kind") and row[0].get_meta("kind") == "couch":
				put(root, "coffee_table", (row[0] as Node3D).position.x, -d + 1.7, PI, 14.0)
			at_side(root, "armchair", -1.0, -d * 0.45, w, 25.0)
			at_side(root, "tv_stand", 1.0, -d * 0.45, w, 18.0)
			corner(root, "lamp", 4.0, rng)
	corner(root, "plant", 7.0, rng, false)


static func _books(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	back_row(root, [["bookshelf", 30.0], ["bookshelf", 30.0], ["bookshelf", 30.0], ["bookshelf", 30.0], ["bookshelf", 30.0]], w, d, 0.05)
	for k in 3:
		at_side(root, "bookshelf", -1.0, -d + 1.0 + k * 1.25, w, 30.0)
	# the till: the staff's side to the wall, with room to stand
	var desk := put(root, "shop_counter", w * 0.5 - SIDE - 1.0, -d + 1.55, PI / 2, 80.0)
	on_top(desk, "globe" if kind != "records" else "guitar", Vector3(0.6, 1.0, 0.0), rng.randf() * TAU)
	if kind == "records":
		put(root, "drum", 0.0, -d * 0.55, rng.randf() * TAU, 8.0)
	corner(root, "armchair", 25.0, rng, false)
	corner(root, "lamp", 4.0, rng, false)


static func _store(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	var spec: Array = STORES.get(kind, ["goods_shelf" if rng.randf() < 0.5 else "shop_shelf", []])
	var shelf: String = spec[0]
	back_row(root, [[shelf, 60.0], [shelf, 60.0], [shelf, 60.0], [shelf, 60.0]], w, d, 0.05)
	var gondola: RigidBody3D = null
	if d >= 4.2:
		gondola = put(root, "gondola", 0.0, -d + (2.25 if d >= 4.6 else 2.15), PI, 90.0)
	if d >= 6.4:
		put(root, "gondola", 0.0, -d + 4.15, PI, 90.0)
	if kind == "fruit":
		for x in [-0.95, 0.95]:
			put(root, "fruit_stand", x, FRONT - 1.7, 0.0, 60.0, true, Vector2.DOWN, 1.6)
	if d >= 3.2 and not root.get_meta("open_r", false):
		put(root, "shop_counter", w * 0.5 - SIDE - (1.0 if w > 4.6 else 0.33), -1.5, PI / 2, 80.0, false, Vector2.DOWN, 1.0)
	# a long shop has shelves down the wall too, as far as the till
	if d >= 5.5:
		var zr := -d + BACK + 0.75 + foot(shelf, -PI / 2).y * 0.5
		while zr + foot(shelf, -PI / 2).y * 0.5 < -2.0:
			at_side(root, shelf, 1.0, zr, w, 60.0)
			zr += foot(shelf, -PI / 2).y + 0.08
	var heroes: Array = (spec[1] as Array).duplicate()
	var slots: Array = [-0.6, 0.6]
	var z := -d + 0.9 if d < 4.6 else -d + 1.2
	for hero in heroes:
		var box := model_aabb(hero)
		if hero in ON_WALL:
			on_wall(root, hero, 0.0, rng.randf_range(-0.4, 0.4) * w, minf(H - 0.45, 2.55), w, d)
		elif box.size.y < 0.75 and gondola != null and not slots.is_empty():
			on_top(gondola, hero, Vector3(slots.pop_back(), 1.43, 0.0), rng.randf_range(-0.4, 0.4))
		elif z < FRONT - 0.5:
			at_side(root, hero, -1.0, z, w, 30.0 if box.size.y > 1.0 else 8.0)
			z += maxf(foot(hero, PI / 2).y, 0.5) + 0.25
	if heroes.is_empty():
		put(root, "shopping_cart", rng.randf_range(-0.8, 0.8), FRONT - 0.6, rng.randf() * TAU, 18.0)
	# in an aisle, where somebody dropped the jam
	for z_sign in [-d * 0.4, -d + 3.2, FRONT - 1.2]:
		if put(root, "wet_floor", rng.randf_range(-1.0, 1.0), z_sign, rng.randf() * TAU, 2.0, true) != null:
			break


static func _supermarket(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	back_row(root, [["shop_shelf", 60.0], ["shop_shelf", 60.0], ["shop_shelf", 60.0], ["shop_shelf", 60.0], ["shop_shelf", 60.0]], w, d, 0.05)
	for side in [-1.0, 1.0]:
		for k in 5:
			at_side(root, "drinks_fridge", side, -d + 1.4 + k * 1.0, w, 120.0, 0.0, true)
	if not root.get_meta("again", false):
		# the tills
		for k in 2:
			put(root, "shop_counter", -w * 0.5 + 1.3 + k * 2.6, FRONT - 1.5, PI / 2, 80.0, true, Vector2.RIGHT, 1.0)
	else:
		put(root, "fruit_stand", -w * 0.22, FRONT - 1.2, 0.0, 60.0, true, Vector2.RIGHT, 1.0)
		put(root, "fruit_stand", w * 0.22, FRONT - 1.2, 0.0, 60.0, true, Vector2.RIGHT, 1.0)
	# aisles: a row of gondolas every 1.9 m, the front metre kept clear
	var z := -d + 0.51 + 0.9 + 0.455
	while z + 0.455 < FRONT - 2.7:
		across(root, [["gondola", 90.0], ["gondola", 90.0], ["gondola", 90.0]], w, z, 0.7)
		z += 1.9
	for k in 2:
		put(root, "shopping_cart", -0.4 + k * 0.8, FRONT - 0.6, PI + rng.randf_range(-0.15, 0.15), 18.0)
	put(root, "wet_floor", rng.randf_range(-1.0, 1.0), -d + 1.2, rng.randf() * TAU, 2.0)


static func _convenience(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	back_row(root, [["drinks_fridge", 120.0], ["shop_shelf", 60.0], ["drinks_fridge", 120.0], ["shop_shelf", 60.0]], w, d, 0.05)
	if d >= 4.4:
		across(root, [["gondola", 90.0], ["gondola", 90.0]], w, -d + 2.1, 0.8)
	if d >= 6.2:
		across(root, [["gondola", 90.0], ["gondola", 90.0]], w, -d + 4.0, 0.8)
	if not root.get_meta("again", false):
		var desk := put(root, "shop_counter", -w * 0.5 + SIDE + 1.0, -1.5, -PI / 2, 80.0, false, Vector2.DOWN, 1.2)
		on_top(desk, "coffee_machine", Vector3(0.6, 1.0, 0.04), PI)
	at_side(root, "vending_machine", 1.0, -1.2, w, 200.0, 0.9, true)
	at_side(root, "atm", 1.0, -2.4, w, 200.0, 0.9, true)
	corner(root, "news_box", 20.0, rng, false)


static func _gym(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	back_row(root, [["mirror", 15.0], ["dumbbell_rack", 90.0], ["mirror", 15.0]], w, d, 0.15)
	var tread := foot("treadmill", PI)
	for k in 2:
		var x := -w * 0.5 + SIDE + tread.x * 0.5 + k * (tread.x + 0.25)
		if x + tread.x * 0.5 < -0.2:
			put(root, "treadmill", x, FRONT - tread.y * 0.5 - 0.15, PI, 90.0)
	if d >= 3.4:
		put(root, "weight_bench", w * 0.5 - SIDE - 1.0, -d * 0.55, PI, 60.0)
		if d >= 5.0:
			put(root, "weight_bench", w * 0.5 - SIDE - 1.0, -d * 0.55 + 1.7, PI, 60.0, true)
			put(root, "weight_bench", -w * 0.25, -d * 0.62, PI, 60.0, true, Vector2.RIGHT, 0.6)
	at_side(root, "lockers", -1.0, -d + 1.2, w, 120.0, 0.9, true)
	at_side(root, "water_cooler", 1.0, FRONT - 0.4, w, 25.0)
	var mat_m := Art.flat(Color("#2A9D8F"), 0.85)
	for k in 2:
		_flat(root, Vector3(-0.3 + k * 0.75, 0.04, -d * 0.55), Vector3(0.6, 0.015, 1.7), mat_m)


static func _dance(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	back_row(root, [["mirror", 15.0], ["mirror", 15.0], ["mirror", 15.0], ["mirror", 15.0], ["mirror", 15.0]], w, d, 0.02)
	deco(root, "disco_ball", Vector3(0, H - 0.82, -d * 0.5), 0.0)
	for k in 3:
		at_side(root, "cafe_chair", -1.0, -d + 1.0 + k * 0.55, w, 5.0)
	put(root, "drum", w * 0.5 - SIDE - 0.4, FRONT - 0.5, rng.randf() * TAU, 8.0)


static func _garage(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	back_row(root, [["tool_chest", 120.0], ["tyre_stack", 60.0], ["tool_chest", 120.0], ["oil_drum", 80.0], ["tyre_stack", 60.0]], w, d, 0.15)
	at_side(root, "oil_drum", -1.0, FRONT - 0.5, w, 80.0)
	at_side(root, "tyre_stack", 1.0, FRONT - 0.5, w, 60.0)
	if kind == "forklift hire" and d >= 5.0:
		put(root, "forklift", 0.0, -d + 0.85 + 1.68, 0.0, 1500.0)
	elif d >= 5.6:
		_car(root, Vector3(0.0, 0.0, -d + 2.95), 0.0 if rng.randf() < 0.5 else PI, rng)
	elif w >= 5.2 and d >= 4.0:
		# Not deep enough to drive in: it went in sideways, somehow.
		_car(root, Vector3(0.0, 0.0, -d + 1.95), PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5, rng)
	for k in 3:
		_stain(root, Vector3(rng.randf_range(-1.2, 1.2), 0.0, -d * rng.randf_range(0.3, 0.7)), rng.randf_range(0.16, 0.3), rng)


static var _stain_mat: Material
static var _disc: CylinderMesh

## An oil stain: a few flat, glossy blobs run into each other.
static func _stain(root: Node3D, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	if _disc == null:
		_disc = CylinderMesh.new()
		_disc.top_radius = 0.5
		_disc.bottom_radius = 0.5
		_disc.height = 0.002
		_disc.radial_segments = 14
		_disc.rings = 1
		_disc.cap_bottom = false
		_stain_mat = Art.flat(Color("#2A2825"), 0.3)
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _disc
		mi.material_override = _stain_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rr := r * (1.0 if k == 0 else rng.randf_range(0.35, 0.7))
		var off := Vector3.ZERO if k == 0 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * r * 0.8
		mi.position = at + off + Vector3(0, 0.034 + k * 0.0004, 0)
		mi.scale = Vector3(rr * 2.0 * rng.randf_range(0.8, 1.25), 1.0, rr * 2.0)
		mi.rotation.y = rng.randf() * TAU
		root.add_child(mi)


## A car parked in here (on every peer the same: free roam can take it).
static func _car(root: Node3D, pos: Vector3, yaw: float, rng: RandomNumberGenerator, only: String = "") -> void:
	var cars = load("res://scripts/cars.gd")
	var kinds := ["car", "car_sedan", "car_van", "car_pickup", "car_wagon", "car_muscle"]
	var kind: String = kinds[rng.randi() % kinds.size()] if only == "" else only
	var k: Dictionary = cars.spec(kind)
	var at = null
	for i in 4:  # a van is longer than a hatchback: edge it out from the back wall till it fits
		at = _claim(root, pos.x, pos.z + i * 0.35, _half(Vector2(float(k["w"]) + 0.2, k["l"]), yaw))
		if at != null:
			break
	if at == null:
		return
	pos = Vector3(at.x, 0.0, at.y)
	var car: RigidBody3D = cars.parked(root, kind, Color(k["paint"]) if k.has("paint") else Color(cars.COLORS[rng.randi() % cars.COLORS.size()]), pos, yaw)
	car.set_meta("base", car.global_position - Vector3(0, 0.02, 0))


static func _office(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	var back: Array = [["filing_cabinet", 60.0], ["whiteboard", 20.0], ["filing_cabinet", 60.0], ["water_cooler", 25.0]]
	if kind == "we cover pianos":
		back = [["piano", 200.0], ["filing_cabinet", 60.0], ["water_cooler", 25.0]]
	var row := back_row(root, back, w, d, 0.2)
	if kind == "legit business":
		corner(root, "parcels", 6.0, rng, false)
		corner(root, "box", 4.0, rng, false)
	var cols: Array = [0.0] if w < 4.3 else [-(w * 0.25 + 0.1), w * 0.25 + 0.1]
	var z := -d + (1.95 if not row.is_empty() else 1.0)
	while z + 1.15 < FRONT + 0.05:
		for x in cols:
			put(root, "office_desk", x, z, PI, 50.0)
			put(root, "office_chair", x + rng.randf_range(-0.2, 0.2), z + 0.8, rng.randf_range(-0.25, 0.25), 12.0)
		z += 1.9
	corner(root, "plant", 7.0, rng, false)
	on_wall(root, "wall_calendar", 1.0, -d * 0.5, 1.6, w, d)


static func _warehouse(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, hangar: bool) -> void:
	var racks := back_row(root, [["pallet_rack", 400.0], ["pallet_rack", 400.0]], w, d, 0.1)
	var z0 := -d + BACK + (1.1 if not racks.is_empty() else 0.0)  # the aisle starts here
	if FRONT - z0 > 1.0:
		var line := Art.flat(Color("#FFD23F"), 0.6)
		for sx in [-1.0, 1.0]:
			_flat(root, Vector3(sx * 1.55, 0.04, (FRONT + z0) * 0.5), Vector3(0.1, 0.006, FRONT - z0), line)
	if hangar:
		at_side(root, "tool_chest", -1.0, z0 + 0.6, w, 120.0)
		at_side(root, "tyre_stack", 1.0, z0 + 0.6, w, 60.0)
		put(root, "oil_drum", w, FRONT, 0.0, 80.0)
	elif FRONT - z0 >= 3.5:
		# the forklift, parked along the right-hand wall, forks to the door
		put(root, "forklift", w, z0 + 0.05 + 1.68, PI, 1500.0)
	# pallets and drums down the left-hand side, a few boxes in the aisle
	put(root, "pallet_boxes", -w, z0 + 0.6, rng.randf_range(-0.1, 0.1), 40.0)
	for k in 2:
		put(root, "oil_drum", -w, FRONT - 0.35 - k * 0.66, 0.0, 80.0)
	for k in 2:
		put(root, "box", rng.randf_range(-0.6, 0.6), FRONT - 0.5 - k * 0.7, rng.randf() * TAU, 7.0)


static func _storage(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var junk := ["couch", "piano", "arcade", "washing_machine", "fridge", "bookshelf", "grandfather_clock", "armchair"]
	var picks: Array = []
	for k in 3:
		var j: String = junk[rng.randi() % junk.size()]
		picks.append([j, 40.0])
	back_row(root, picks, w, d, 0.15)
	var small := ["lamp", "globe", "drum", "cat_tree", "coat_rack", "gnome", "flamingo", "box", "box", "parcels"]
	var zs := -d + 1.0 + 0.95
	if zs < FRONT - 0.4:
		for x in [-1.35, -0.45, 0.45, 1.35]:
			if absf(x) < w * 0.5 - 0.5:
				put(root, small[rng.randi() % small.size()], x, zs + rng.randf_range(-0.15, 0.15), rng.randf() * TAU, 6.0)
	at_side(root, "pallet_boxes", -1.0, FRONT - 0.6, w, 40.0)


static func _parking(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	if root.has_meta("stalls"):
		# (further up: the same cars as were to be seen from down in the street)
		var cars = load("res://scripts/cars.gd")
		for t: Array in root.get_meta("stalls"):
			var car: RigidBody3D = cars.parked(root, t[3], t[4], Vector3(t[0], 0.0, t[1]), t[2])
			car.set_meta("base", car.global_position - Vector3(0, 0.02, 0))
		return
	var paint := Art.flat(Color("#F4F1EA"), 0.6)
	for sx in [-1.0, 1.0]:
		_flat(root, Vector3(sx * 1.35, 0.04, (FRONT - d) * 0.5), Vector3(0.1, 0.006, d + FRONT), paint)
	if d >= 5.0:
		_car(root, Vector3(0.0, 0.0, -d + 2.5), 0.0 if rng.randf() < 0.5 else PI, rng)
	else:
		put(root, "cone", rng.randf_range(-0.6, 0.6), -d * 0.5, 0.0, 2.0)
	put(root, "trash_can", w * 0.5 - SIDE - 0.3, -d + 0.4, 0.0, 9.0)


static func _cinema(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var sh := clampf(H - 1.7, 1.2, 3.6)
	var sw := minf(w - 0.8, sh * 2.35)
	_flat(root, Vector3(0, 0.95 + sh * 0.5, -d + 0.03), Vector3(sw + 0.16, sh + 0.16, 0.04), Art.flat(Color("#101218"), 0.9))
	var screen := _flat(root, Vector3(0, 0.95 + sh * 0.5, -d + 0.06), Vector3(sw, sh, 0.02), Art.glow(Color("#C9DDF5"), 0.9))
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := Art.label(root, Vector3(0, 0.95 + sh * 0.62, -d + 0.08), "FRAGILE MOVERS II", 52, Color("#1B1F3B"), false)
	l.outline_size = 0
	var l2 := Art.label(root, Vector3(0, 0.95 + sh * 0.32, -d + 0.08), "this time it's personal", 34, Color("#1B1F3B"), false)
	l2.outline_size = 0
	var z := -d + 2.0
	if d > 7.0:
		z = -d + 2.9
	var each: Array = []
	for k in maxi(2, int(w / 2.6)):
		each.append(["cinema_seats", 60.0])
	while z < FRONT - 0.4:
		across(root, each, w, z, 0.3, 0.0)
		z += 1.05
	_rooms.spot(root, "guest", rng.randf_range(-0.3, 0.3) * w, -d + 2.0, PI)


static func _church(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var first: bool = not root.get_meta("again", false)
	var z := -d + 1.9
	if first:
		_flat(root, Vector3(0, 0.05, -d + 1.0), Vector3(3.4, 0.03, 2.0), Art.inside("rug", 1.2, Color("#A3303A")))
		put(root, "altar", 0.0, -d + BACK + 0.85, PI, 80.0, true, Vector2.RIGHT, 1.0)
		# the light comes in in colours, whatever it's doing outside
		if H > 3.3:
			on_wall(root, "stained_window", 0.0, 0.0, minf(H - 2.75, 1.5), w, d)
			for sx in [-1.0, 1.0]:
				if w > 6.4:
					on_wall(root, "stained_piano" if sx < 0.0 else "stained_fridge", 0.0, sx * 2.4, minf(H - 2.75, 1.5), w, d)
				on_wall(root, "stained_fridge" if sx < 0.0 else "stained_piano", sx, -d * 0.35, minf(H - 2.75, 1.3), w, d)
		on_wall(root, "hymn_board", 0.0, w * 0.5 - 0.8, 1.9, w, d)
		if d > 5.0:
			put(root, "pulpit", -minf(w * 0.5 - 0.9, 2.5), -d + 1.5, PI, 160.0, true)
		at_side(root, "candle_stand", -1.0, -d + 3.2, w, 22.0, 2.0, true)
		for sx in [-1.0, 1.0]:
			put(root, "plant", sx * 1.5, -d + 0.4, 0.0, 7.0, true)
			on_wall(root, "wall_sconce", sx, -d * 0.5, 1.9, w, d)
		z = -d + 2.9
	at_side(root, "organ", 1.0, -d + 1.9, w, 400.0, 1.5, true)
	# the carpet down the middle
	_flat(root, Vector3(0, 0.042, (FRONT - d) * 0.5), Vector3(1.0, 0.012, d + FRONT), Art.inside("rug", 1.2, Color("#A3303A")))
	while z < FRONT - 0.3:
		if w >= 5.4:
			_rooms.pairs(root, "pew", 70.0, w, z, 0.66, 0.08)
		else:
			across(root, [["pew", 70.0]], w, z, 0.5, 0.0)
		z += 1.0


static func _school(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	on_wall(root, "blackboard", 0.0, -0.35, 0.95, w, d)
	var desk := put(root, "office_desk", w * 0.5 - SIDE - 0.8, -d + 1.15, 0.0, 50.0)
	on_top(desk, "globe", Vector3(-0.35, 0.7525, 0.2), 0.0)
	var cols: Array = [-1.2, 0.0, 1.2] if w >= 4.6 else [-0.7, 0.7]
	var z := -d + 2.45
	while z < FRONT - 0.45:
		for x in cols:
			put(root, "school_desk", x, z, PI, 15.0)
		z += 1.15
	at_side(root, "bookshelf", -1.0, -d + 1.0, w, 30.0)


static func _terminal(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	on_wall(root, "departure_board", 0.0, 0.0, minf(1.9, H - 1.05), w, d)
	var z := -d + 1.1
	var rows := 0
	while z < FRONT - 0.5 and rows < 3:
		across(root, [["bench", 30.0], ["bench", 30.0]], w, z, 0.5)
		z += 1.25
		rows += 1
	for x in [-1.6, 0.0, 1.6]:
		if rng.randf() < 0.75:
			put(root, "suitcase", x + rng.randf_range(-0.2, 0.2), -d + 1.7, rng.randf_range(-0.5, 0.5), 8.0)
	at_side(root, "vending_machine", -1.0, FRONT - 0.6, w, 200.0)
	put(root, "trash_can", w * 0.5 - SIDE - 0.3, FRONT - 0.35, 0.0, 9.0)
	if FRONT - z > 1.6:
		# room to queue: the check-in desks, a rope to stand behind, and a plant nobody waters
		if put(root, "check_in", -w * 0.2, z + 0.75, 0.0, 120.0, true, Vector2.RIGHT, 1.5) != null:
			for x in [-w * 0.2 - 1.1, -w * 0.2 + 1.1]:
				put(root, "rope_post", x, z + 2.0, 0.0, 10.0, true)
		corner(root, "plant", 7.0, rng, false)
		put(root, "luggage_cart", w * 0.28, z + 0.9, 0.4, 40.0, true, Vector2.RIGHT, 1.0)


static func _hotel(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var again: bool = root.get_meta("again", false)
	if not again:
		var desk := _line(root, [["concierge_desk", 120.0]], w, func(deep: float) -> float: return -d + 1.1 + deep * 0.5, 0.0, PI)
		back_row(root, [["plant", 7.0], ["sideboard", 45.0], ["plant", 7.0]], w, d, 0.4)
		if not desk.is_empty():
			_rooms.words(root, "THE GRAND PIVOT", (desk[0] as Node3D).position.x, 2.3, w, d, Color("#8A6A22"), 0.0036)
	else:
		back_row(root, [["grandfather_clock", 40.0], ["sideboard", 45.0], ["bookshelf", 30.0]], w, d, 0.4)
		put(root, "luggage_cart", rng.randf_range(-1.0, 1.0), -d + 2.0, rng.randf_range(-0.5, 0.5), 40.0, true, Vector2.RIGHT, 1.2)
	put(root, "suitcase", rng.randf_range(0.6, 1.2), -d + 2.6, rng.randf_range(-0.4, 0.4), 8.0, true)
	corner(root, "suitcase", 8.0, rng, false)
	if d >= 3.8:
		_rooms.rug(root, 0.0, -d * 0.4, 3.2, 2.5, Color("#8C2F39"), Color("#D9B44A"))
		put(root, "couch", -1.15, -d * 0.4, -PI / 2, 45.0)
		put(root, "coffee_table", -0.05, -d * 0.4, PI / 2, 14.0)
		put(root, "armchair", 1.05, -d * 0.4, PI / 2, 25.0)
	for s in [-1.0, 1.0]:
		at_side(root, "fireplace" if s > 0.0 else "aquarium", s, -d * 0.45, w, 200.0, 1.0, true)
		on_wall(root, "painting", s, -d * 0.55, 1.75, w, d)
		on_wall(root, "wall_sconce", s, -d * 0.25, 1.9, w, d)


## A home: what's in it depends on the room.
## Flat 1B, under Mrs. Higgins. So that's what he does in there all day.
static func _drill(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	at_back(root, "tool_chest", -w * 0.5 + 0.75, d, 60.0)
	at_back(root, "couch", w * 0.5 - 1.35, d, 45.0)
	at_side(root, "bookshelf", 1.0, -d * 0.38, w, 30.0)
	var bench := block(root, Vector3(1.3, 0.85, 0.6), -w * 0.5 + 0.55, -d * 0.45, PI / 2, Art.inside("wood", 1.4, Color(0.75, 0.6, 0.45)), 40.0)
	on_top(bench, "lamp", Vector3(0.45, 0.85, 0.0), 0.4)
	put(root, "box", 0.2, -d * 0.45, 0.5, 6.0, true)
	corner(root, "plant", 7.0, rng, false)
	# holes. Rows and rows of holes, all over the back wall and up the sides
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new()
	cm.top_radius = 0.014
	cm.bottom_radius = 0.014
	cm.height = 0.004
	cm.radial_segments = 10
	cm.rings = 1
	mm.mesh = cm
	mm.instance_count = 260
	var gaps: Array = root.get_meta("holes_in", [])
	for i in mm.instance_count:
		var u := rng.randf_range(-0.5, 0.5)
		var y := 0.35 + (H - 0.6) * pow(rng.randf(), 0.8)
		var side := i % 5
		var on: int = [0, 0, 0, -1, 1][side]
		var along: float = u * (w - 0.2) if side < 3 else -d * 0.55 + u * (d - 1.2)
		if gaps.any(func(h: Array) -> bool: return h[0] == on and along > h[1] - 0.05 and along < h[2] + 0.05 and y > h[3] - 0.1 and y < h[4] + 0.1):
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, 0, -d)))      # (that's a window)
			continue
		if side < 3:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(u * (w - 0.2), y, -d + 0.012)))
		else:
			var sx := -1.0 if side == 3 else 1.0
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(sx * (w * 0.5 - 0.002), y, -d * 0.55 + u * (d - 1.2))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Art.flat(Color("#2A211B"), 1.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	# one picture. It hangs crooked.
	deco(root, "painting", Vector3(-w * 0.08, 1.85, -d + 0.05), PI).rotation.z = 0.22
	for e in [["SHELF GOES HERE", Vector3(w * 0.24, 1.62, 0), 0.03], ["or here", Vector3(w * 0.34, 1.3, 0), -0.08], ["HOLES: 411", Vector3(-w * 0.36, 2.2, 0), 0.0]]:
		var at: Vector3 = e[1]
		var l := Art.label(root, Vector3(at.x, at.y, -d + 0.016), e[0], 60, Color("#8C2F39"), false)
		l.pixel_size = 0.0016
		l.outline_size = 0
		l.rotation.z = e[2]


static func _home(root: Node3D, theme: String, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var list: Array = ROOMS.get(theme, ROOMS["living"])
	var back_x := -w * 0.5 + SIDE + 0.15
	if theme == "bedroom":
		back_x = -foot("mattress", PI).x * 0.5
	var back_depth := 0.0  # how far the things along the back wall come out
	for e in list:
		var model: String = e[0]
		var mass: float = e[2]
		match e[1]:
			"back":
				var f := foot(model, PI)
				if back_x + f.x > w * 0.5 - SIDE:
					continue
				if put(root, model, back_x + f.x * 0.5, -d + BACK + f.y * 0.5, PI, mass) != null:
					back_depth = maxf(back_depth, f.y)
				back_x += f.x + rng.randf_range(0.1, 0.5)
			"left", "right":
				var side := -1.0 if e[1] == "left" else 1.0
				var z := -d * rng.randf_range(0.45, 0.6)
				if model == "microwave":
					# on a little cupboard of its own
					var yaw := -PI / 2 if side < 0.0 else PI / 2
					var counter := block(root, Vector3(0.6, 0.9, 0.6), side * w, z, yaw, Art.flat(Color("#C9A57A"), 0.6), 30.0)
					on_top(counter, model, Vector3(0, 0.9, 0), 0.0)
				else:
					at_side(root, model, side, z, w, mass)
			"mid":
				# out in the room, in front of what's along the back wall
				var z_lo := -d + BACK + back_depth + 0.45
				var z_hi := minf(FRONT - 0.5, z_lo + 1.6)
				for attempt in 4:
					var z := rng.randf_range(z_lo, maxf(z_lo, z_hi))
					if put(root, model, rng.randf_range(-0.4, 0.4) * (w * 0.5 - 0.6), z, rng.randf() * TAU, mass, attempt < 3) != null:
						break
			"corner":
				corner(root, model, mass, rng)
	# a painting and a clock on the back wall, a rug on the floor
	on_wall(root, "painting", 0.0, rng.randf_range(-0.3, 0.3) * w, 1.75, w, d)
	if rng.randf() < 0.5:
		on_wall(root, "wall_clock", 0.0, w * 0.3, 2.2, w, d)
	if theme in ["living", "bedroom", "music"] and d > 2.6:
		var rug := Art.inside("carpet", 1.0, Color(WALLPAPERS[rng.randi() % WALLPAPERS.size()]).darkened(0.25))
		_flat(root, Vector3(0, 0.036, -d * 0.6), Vector3(minf(w - 1.2, 2.4), 0.008, minf(d - 1.2, 1.7)), rug)
