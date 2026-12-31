## How a floor of a building is laid out: its rooms, the walls between them and the
## doors in those. All of it comes from the building's own seed, so every player finds the same
## rooms behind the same doors.
## Measured in the building's own frame: x along its front (0 in the middle of it), z into the
## building (0 at the outside of the front wall).
extends RefCounted

const Interiors = preload("res://scripts/interiors.gd")

const OUT := 0.26      # how thick the walls round it are
const IN := 0.12       # and the ones inside

# the sides of a building
const FRONT := 0
const BACK := 1
const LEFT := 2        # (towards -x)
const RIGHT := 3

var b: Dictionary
var w := 10.0
var d := 11.0
var rng := RandomNumberGenerator.new()
var rooms: Array = []  # {"r": Rect2 in (x, z), "theme", "kind", "face": the side you come in from}
var walls: Array = []  # {"a": Vector2, "b": Vector2, "gaps": [{"a", "b" (along it), "y1", "style"}]}


## Lays out building `e` (see Shells): {"rooms", "walls"}. Doors it adds in the walls round the
## building go into e["gaps"] with the ones the front already has.
static func of(e: Dictionary) -> Dictionary:
	var p = new()
	p.b = e
	p.w = e["w"]
	p.d = e["d"]
	var c: Vector2 = (e["rect"] as Rect2).get_center()
	p.rng.seed = hash("rooms|%.1f|%.1f" % [c.x, c.y])
	if e.has("storey"):
		p._upstairs(c)
	else:
		p._lay()
	return {"rooms": p.rooms, "walls": p.walls}


func _lay() -> void:
	var theme := Interiors.theme_for(b, rng)
	if b["kind"] == "house":
		_house()
	elif b.has("layout"):
		call("_" + String(b["layout"]))
	elif b.get("shop", false):
		_shop(theme)
	elif b["walls"].size() > 1 and _front_doors().size() > 1:
		_row_homes()
	elif theme == "office":
		_offices()
	elif theme == "warehouse":
		_works()
	else:
		_flats()
	_ways_in()


# ------------------------------------------------------------------ further up

## A floor above the ground floor: the same sort of place all the way up, each floor laid out its own way.
func _upstairs(c: Vector2) -> void:
	var sort := _up_there()
	rng.seed = hash("floor|%.1f|%.1f|%d" % [c.x, c.y, int(b["storey"])])
	if b.has("attic"):
		_under_the_roof()
		return
	if b["kind"] == "house":
		_bedrooms()
		return
	if b.has("stalls"):
		_parking()
		return
	if float(b["ring"]) < 2.2:
		return                    # (right under the roof: nobody could stand up in there)
	if w < 6.4 or d < 6.4:
		_room(_all(), {"flats": "den", "row": "bedroom", "office": "office", "crew": "crew", "stock": "stock"}.get(sort, "clockroom"))
		return
	match sort:
		"office":
			_offices()
		"works":
			_works()
		"row":
			_row_homes()
		"school":
			_school()
		"hotel":
			_guests()
		"tower":
			_room(_all(), "clockroom")
		"stock", "crew":
			_behind_the_scenes(sort)
		_:
			_flats()


## A house's first floor: the landing with the bathroom beside it at the back, the bedrooms at the front.
func _bedrooms() -> void:
	var cut := _split_z(_all(), _clear([LEFT, RIGHT], 4.3, 4.0, 4.8))
	var k := walls.size() - 1
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var two := _split_x(cut[1], _clear([BACK], side * 1.7, minf(side * 1.2, side * 2.2), maxf(side * 1.2, side * 2.2)))
	var ka := walls.size() - 1
	var hall: Rect2 = two[0] if side > 0.0 else two[1]
	var bath: Rect2 = two[1] if side > 0.0 else two[0]
	var xs := _split_x(cut[0], _clear([FRONT], 0.0, -1.5, 1.5))
	_room(hall, "hall")
	_room(bath, "bath", LEFT if side > 0.0 else RIGHT)
	_door(d - 1.1, 0.8, "inner", ka)
	var more: String = ["bedroom", "den", "kids", "music"][rng.randi() % 4]
	var flip := rng.randf() < 0.5
	for i in 2:
		_room(xs[i], "bedroom" if (i == 0) == flip else more, BACK)
		_door(_mid_door(xs[i], hall), 0.85, "inner", k)


## The attic: as much of it as one can stand in with a stoop.
func _under_the_roof() -> void:
	var a: Dictionary = b["attic"]
	var rise: float = b["ring"]
	var head := 1.0 if a["plan"] == "half" else 1.15
	var r := _all()
	var x := 0.0
	var z := 0.0
	match a["kind"]:
		"gx":
			z = head / (rise / (d * 0.5))
		"gz":
			x = head / (rise / (w * 0.5))
		_:
			x = head / (rise / (minf(w, d) * 0.5))
			z = x
	x = maxf(x - OUT, 0.0)
	z = maxf(z - OUT, 0.0)
	r = Rect2(r.position + Vector2(x, z), r.size - Vector2(x, z) * 2.0)
	if r.size.x < 1.0 or r.size.y < 1.0:
		r = Rect2(r.get_center() - Vector2(0.8, 0.8), Vector2(1.6, 1.6))
	_room(r, "attic", FRONT, a["plan"])
	rooms[-1]["h"] = rise - 0.22


func _up_there() -> String:
	match String(b.get("interior", "")):
		"school", "hotel":
			return b["interior"]
		"clockroom", "porch", "church":
			return "tower"
		"cinema", "supermarket", "convenience", "diner", "storage":
			return "stock"
		"firebay":
			return "crew"
		"terminal", "office":
			return "office"
	if b["walls"].size() > 1:
		return "row"
	var roll := rng.randf()
	match b.get("style", ""):
		"glass":
			return "office"
		"deco":
			return "office" if roll < 0.5 else "flats"
		"modern":
			return "office" if roll < 0.3 else "flats"
		"loft":
			return "works" if roll < 0.4 else "flats"
	return "office" if roll < 0.12 else "flats"


## A hotel's upper floors: a corridor down the middle, a room behind every door.
func _guests() -> void:
	var z := _clear([LEFT, RIGHT], d * 0.5 - 0.8, 4.0, d - 5.4)
	var cut := _split_z(_all(), z)
	var kf := walls.size() - 1
	var rest := _split_z(cut[1], z + 1.75)
	var kb := walls.size() - 1
	_room(rest[0], "hall")
	for s in 2:
		var row: Rect2 = cut[0] if s == 0 else rest[1]
		var n := maxi(2, roundi(w / 4.4))
		for k in n:
			var r := row
			if k < n - 1:
				var at := -w * 0.5 + w * (k + 1) / n
				var part := _split_x(row, _clear([FRONT if s == 0 else BACK], at, at - 1.2, at + 1.2))
				r = part[0]
				row = part[1]
			_room(r, "bath" if s == 1 and k == n - 1 else "bedroom", BACK if s == 0 else FRONT)
			_door(r.get_center().x + rng.randf_range(-0.6, 0.6), 0.9, "flat", kf if s == 0 else kb)


## What the customers never see: offices along the front, everything else behind them.
func _behind_the_scenes(sort: String) -> void:
	var cut := _split_z(_all(), _clear([LEFT, RIGHT], clampf(d * 0.4, 3.2, 5.0), 3.0, d - 3.2))
	var k := walls.size() - 1
	_room(cut[1], "warehouse" if sort == "stock" and w * d > 150.0 else sort)
	_door(cut[1].get_center().x, 1.4, "inner", k)
	var xs := _cut_front(cut[0], maxi(1, roundi(w / 5.0)))
	var some := ["office", "staff", "wc", "office"] if sort == "stock" else ["bedroom", "bath", "bedroom", "staff"]
	for i in xs.size():
		_room(xs[i], some[i % some.size()], BACK)
		if xs.size() > 1:
			_door(_mid_door(xs[i], cut[1]), 0.9, "inner", k)


## `r` cut into `n` rooms side by side.
func _cut_front(r: Rect2, n: int) -> Array:
	var out: Array = []
	for k in n - 1:
		var at := r.position.x + r.size.x / (n - k)
		var part := _split_x(r, _clear([FRONT], at, at - 0.9, at + 0.9))
		out.append(part[0])
		r = part[1]
	out.append(r)
	return out


# ------------------------------------------------------------------ cutting it up

## All of the floor there is.
func _all() -> Rect2:
	return Rect2(-w * 0.5 + OUT, OUT, w - OUT * 2.0, d - OUT * 2.0)


## A wall across `r` at x: [what's left of it, what's right of it].
func _split_x(r: Rect2, x: float) -> Array:
	walls.append({"a": Vector2(x, r.position.y), "b": Vector2(x, r.end.y), "gaps": []})
	return [Rect2(r.position, Vector2(x - IN * 0.5 - r.position.x, r.size.y)),
		Rect2(x + IN * 0.5, r.position.y, r.end.x - x - IN * 0.5, r.size.y)]


## A wall across `r` at z: [what's in front of it, what's behind it].
func _split_z(r: Rect2, z: float) -> Array:
	walls.append({"a": Vector2(r.position.x, z), "b": Vector2(r.end.x, z), "gaps": []})
	return [Rect2(r.position, Vector2(r.size.x, z - IN * 0.5 - r.position.y)),
		Rect2(r.position.x, z + IN * 0.5, r.size.x, r.end.y - z - IN * 0.5)]


## A door in the last wall (or wall `k`), its middle at x (or z) `at`.
func _door(at: float, wide: float = 0.95, style: String = "inner", k: int = -1) -> void:
	var e: Dictionary = walls[k]
	var from: float = e["a"].x if absf(e["a"].y - e["b"].y) < 0.01 else e["a"].y
	var to: float = e["b"].x if absf(e["a"].y - e["b"].y) < 0.01 else e["b"].y
	at = clampf(at, from + wide * 0.5 + 0.12, to - wide * 0.5 - 0.12)
	e["gaps"].append({"a": at - wide * 0.5, "b": at + wide * 0.5, "y1": 2.15 if style != "arch" else 2.5, "style": style})


func _room(r: Rect2, theme: String, face: int = FRONT, kind: String = "") -> void:
	rooms.append({"r": r, "theme": theme, "face": face, "kind": kind})


## The nearest to `v` (within lo..hi) that a wall can meet the walls on `sides` without coming
## out in the middle of a window or a door.
func _clear(sides: Array, v: float, lo: float, hi: float) -> float:
	for k in 80:
		for s in [1.0, -1.0]:
			var q: float = v + s * k * 0.1
			if q < lo or q > hi:
				continue
			var ok := true
			for g in b["gaps"]:
				if g["side"] in sides and q > g["a"] - 0.16 and q < g["b"] + 0.16:
					ok = false
			if ok:
				return q
	return clampf(v, lo, hi)


## The doors in the front (their middles), the widest first.
func _front_doors() -> Array:
	var ds: Array = b["gaps"].filter(func(g: Dictionary) -> bool: return g["side"] == FRONT and g["kind"] == "door")
	ds.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["b"] - p["a"] > q["b"] - q["a"])
	return ds.map(func(g: Dictionary) -> float: return (g["a"] + g["b"]) * 0.5)


## A way out of the back (or a side) into the yard, if there's nothing built right behind it.
func _way_out(side: int, at: float, wide: float = 1.0, style: String = "back") -> bool:
	var free: Callable = b["free"]
	if not free.call(side, at):
		return false
	at = _clear_door(side, at, wide)
	if is_nan(at):
		return false
	b["gaps"].append({"side": side, "a": at - wide * 0.5, "b": at + wide * 0.5, "y0": b["floor"], "y1": b["floor"] + (2.15 if style == "back" else 2.7),
		"kind": "door", "style": style, "mine": true})
	return true


## The nearest spot to `at` for a door `wide`, clear of every other opening on that side and of the
## walls inside that end there. NAN if there's none within a couple of metres.
func _clear_door(side: int, at: float, wide: float) -> float:
	var half := w * 0.5 if side < 2 else d
	for k in 24:
		for s in [1.0, -1.0]:
			var q: float = at + s * k * 0.1
			if side < 2 and absf(q) > half - OUT - wide * 0.5 - 0.1:
				continue
			if side >= 2 and (q < OUT + wide * 0.5 + 0.1 or q > half - OUT - wide * 0.5 - 0.1):
				continue
			var ok := true
			for g in b["gaps"]:
				if g["side"] == side and q + wide * 0.5 > g["a"] - 0.15 and q - wide * 0.5 < g["b"] + 0.15:
					ok = false
			for e in walls:
				for p in [e["a"], e["b"]]:
					var on: bool = (side == FRONT and p.y < OUT + 0.02) or (side == BACK and p.y > d - OUT - 0.02) \
						or (side == LEFT and p.x < -w * 0.5 + OUT + 0.02) or (side == RIGHT and p.x > w * 0.5 - OUT - 0.02)
					if on and absf((p.x if side < 2 else p.y) - q) < wide * 0.5 + IN:
						ok = false
			if ok:
				return q
	return NAN


## Every building can be walked into: one without a door gets one.
func _ways_in() -> void:
	for g in b["gaps"]:
		if g["kind"] in ["door", "gate", "open"]:
			return
	for side in [FRONT, LEFT, RIGHT, BACK]:
		if _way_out(side, 0.0 if side < 2 else d * 0.5, 1.1, "back"):
			return


# ------------------------------------------------------------------ the kinds of building

const KITCHENS := ["bakery", "cafe", "restaurant"]

## A shop: the shop itself across the front, the back rooms behind it, and where it's wide a
## room of their own for the staff beside it.
func _shop(theme: String) -> void:
	var kind: String = b.get("shop_kind", "")
	var fz := _clear([LEFT, RIGHT], clampf(d * rng.randf_range(0.5, 0.6), 4.8, 8.0), 4.4, d - 3.4)
	var cut := _split_z(_all(), fz)
	var shop: Rect2 = cut[0]
	var back: Rect2 = cut[1]
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	if w > 11.6:
		var x := _clear([FRONT], side * 4.75, minf(side * 4.5, side * (w * 0.5 - 2.2)), maxf(side * 4.5, side * (w * 0.5 - 2.2)))
		var part := _split_x(shop, x)
		_door(fz - 1.0)
		shop = part[1] if side < 0.0 else part[0]
		_room(part[0] if side < 0.0 else part[1], "office" if rng.randf() < 0.6 else "staff", RIGHT if side < 0.0 else LEFT)
	_room(shop, theme, FRONT, kind)
	# behind: the stock (or the kitchen), the boss's office, and the only toilet
	var xs := _cut_back(back, [1.9, 3.6] if back.size.x > 8.6 else [1.8])
	var first := "kitchen_pro" if theme in KITCHENS else "stock"
	var themes := [first, "wc", "office"] if xs.size() > 2 else [first, "wc"]
	for k in xs.size():
		var r: Rect2 = xs[k]
		_room(r, themes[k], FRONT, kind)
		_door(_mid_door(r, shop), 0.85 if themes[k] == "wc" else 0.95, "inner", 0)
	_way_out(BACK, (xs[0] as Rect2).get_center().x)


## `r` cut into a big room and the narrower ones after it (`sizes` metres wide), in a random order.
func _cut_back(r: Rect2, sizes: Array) -> Array:
	var out: Array = []
	var flip := rng.randf() < 0.5
	var rest := r
	for s in sizes:
		var x: float = rest.position.x + s if flip else rest.end.x - s
		x = _clear([BACK], x, maxf(rest.position.x + 1.5, x - 1.2), minf(rest.end.x - 1.5, x + 1.2))
		var part := _split_x(rest, x)
		out.append(part[0] if flip else part[1])
		rest = part[1] if flip else part[0]
	out.push_front(rest)
	return out


## Where a door between two rooms goes: in the middle of what they share, a bit to one side.
func _mid_door(r: Rect2, o: Rect2) -> float:
	var lo := maxf(r.position.x, o.position.x) + 0.6
	var hi := minf(r.end.x, o.end.x) - 0.6
	return lerpf(lo, hi, rng.randf_range(0.3, 0.7)) if hi > lo else (lo + hi) * 0.5


## Flats: a hall from the front door to the back, somebody's home either side of it.
func _flats() -> void:
	var ds := _front_doors()
	var at: float = ds[0] if not ds.is_empty() else 0.0
	var xl := _clear([FRONT, BACK], at - 1.3, at - 2.3, at - 0.95)
	var xr := _clear([FRONT, BACK], at + 1.3, at + 0.95, at + 2.3)
	var cut := _split_x(_all(), xl)
	var kl := walls.size() - 1
	var right := _split_x(cut[1], xr)
	var kr := walls.size() - 1
	_room(right[0], "hall")
	_way_out(BACK, at)
	var front_of := ["living", "den", "music", "living"]
	for s in 2:
		var r: Rect2 = cut[0] if s == 0 else right[1]
		var k := kl if s == 0 else kr
		var hall := RIGHT if s == 0 else LEFT
		var z := _clear([LEFT if s == 0 else RIGHT], d * rng.randf_range(0.46, 0.56), 4.2, d - 3.2)
		var part := _split_z(r, z)
		var kz := walls.size() - 1
		_door(z - rng.randf_range(0.9, 1.6), 0.95, "flat", k)
		_room(part[0], front_of[rng.randi() % front_of.size()], hall)
		var behind: Rect2 = part[1]
		if behind.size.x > 4.9:
			# a bathroom beside the bedroom, or beside the kitchen
			var near := 1.0 if s == 0 else -1.0
			var x := _clear([BACK], behind.get_center().x + near * (behind.size.x * 0.5 - 1.9),
				behind.position.x + 1.6, behind.end.x - 1.6)
			var two := _split_x(behind, x)
			var small: Rect2 = two[1] if s == 0 else two[0]
			var big: Rect2 = two[0] if s == 0 else two[1]
			_room(big, "kitchen" if rng.randf() < 0.5 else "bedroom")
			_door(_mid_door(big, part[0]), 0.9, "inner", kz)
			_room(small, "bath")
			_door(_mid_door(small, part[0]), 0.8, "inner", kz)
		else:
			_room(behind, "kitchen" if rng.randf() < 0.55 else "bedroom")
			_door(_mid_door(behind, part[0]), 0.9, "inner", kz)


## Row houses: a home behind each front door, the width of its own bit of the front.
func _row_homes() -> void:
	var cuts: Array = []
	for e in b["walls"]:
		if e["b"] < w * 0.5 - 0.5 and not cuts.any(func(x: float) -> bool: return absf(x - e["b"]) < 0.5):
			cuts.append(e["b"])
	cuts.sort()
	var ds := _front_doors()
	var up := b.has("storey")      # (upstairs is where they sleep)
	var rest := _all()
	for k in cuts.size() + 1:
		var r := rest
		if k < cuts.size():
			var x := _clear([FRONT, BACK], cuts[k], cuts[k] - 0.7, cuts[k] + 0.7)
			var part := _split_x(rest, x)
			r = part[0]
			rest = part[1]
		var z := _clear([LEFT, RIGHT], d * rng.randf_range(0.44, 0.54), 4.2, d - 3.4)
		var two := _split_z(r, z)
		var kz := walls.size() - 1
		_room(two[0], (["bedroom", "den", "bedroom", "music"] if up else ["living", "den", "music", "living"])[rng.randi() % 4])
		var x2 := _clear([BACK], r.end.x - 1.95 if rng.randf() < 0.5 else r.position.x + 1.95, r.position.x + 1.7, r.end.x - 1.7)
		if r.size.x > 4.2:
			var bk := _split_x(two[1], x2)
			var small: Rect2 = bk[0] if bk[0].size.x < bk[1].size.x else bk[1]
			var big: Rect2 = bk[1] if bk[0].size.x < bk[1].size.x else bk[0]
			_room(big, "kitchen" if rng.randf() < (0.1 if up else 0.6) else "bedroom")
			_door(big.get_center().x, 0.9, "inner", kz)
			_room(small, "bath")
			_door(small.get_center().x, 0.8, "inner", kz)
			_way_out(BACK, big.get_center().x)
		else:
			_room(two[1], "bath" if up else "kitchen")
			_door(two[1].get_center().x, 0.9, "inner", kz)
			_way_out(BACK, two[1].get_center().x)
		if not up and not ds.any(func(x: float) -> bool: return x > r.position.x and x < r.end.x):
			# no front door of its own: through next door's living room, then
			for e in walls:
				if absf(e["a"].x - e["b"].x) < 0.01 and absf(e["a"].x - r.position.x) < 0.2 and e["gaps"].is_empty() and e["a"].y < 1.0:
					_door(z * 0.6, 1.2, "arch", walls.find(e))
					break


## Offices: the reception with a meeting room beside it, and the desks behind.
func _offices() -> void:
	var z := _clear([LEFT, RIGHT], clampf(d * 0.4, 4.2, 5.4), 3.8, d - 4.4)
	var cut := _split_z(_all(), z)
	var front: Rect2 = cut[0]
	if w > 9.8:
		var ds := _front_doors()
		var at: float = ds[0] if not ds.is_empty() else 0.0
		var side := -1.0 if (at > 0.4 or (absf(at) <= 0.4 and rng.randf() < 0.5)) else 1.0
		var x := _clear([FRONT], at + side * 2.0, at + side * 2.0 - 0.9, at + side * 2.0 + 0.9)
		var part := _split_x(front, x)
		_door(z - 1.0, 0.95, "glass")
		front = part[1] if side < 0.0 else part[0]
		_room(part[0] if side < 0.0 else part[1], "meeting", RIGHT if side < 0.0 else LEFT)
	_room(front, "reception" if not b.has("storey") else ["office", "meeting", "staff", "reception"][rng.randi() % 4])
	var xs := _cut_back(cut[1], [1.9, 3.0] if w > 10.5 else [1.9])
	var themes := ["office", "wc", "staff"]
	for k in xs.size():
		_room(xs[k], themes[k])
		_door(_mid_door(xs[k], front if k == 0 else cut[0]), 1.3 if k == 0 else 0.85, "glass" if k == 0 else "inner", 0)
	_way_out(BACK, (xs[0] as Rect2).get_center().x)


## A brick loft somebody still works in: an office at the front, racks to the ceiling behind.
func _works() -> void:
	var z := _clear([LEFT, RIGHT], 4.1, 3.6, 5.0)
	var cut := _split_z(_all(), z)
	var front: Rect2 = cut[0]
	if w > 9.4:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := _clear([FRONT], side * (w * 0.5 - 2.3), -w * 0.5 + 1.9, w * 0.5 - 1.9)
		var part := _split_x(front, x)
		_door(z - 0.9, 0.85)
		front = part[1] if x < 0.0 else part[0]
		_room(part[0] if x < 0.0 else part[1], "wc", RIGHT if x < 0.0 else LEFT)
	_room(front, "reception")
	_door(_mid_door(front, cut[1]), 1.6, "arch", 0)
	_room(cut[1], "warehouse")
	_way_out(BACK, 0.0, 2.6, "gate")


## A house in the suburbs: the living room as you come in, the rest behind it.
func _house() -> void:
	var z := _clear([LEFT, RIGHT], 4.3, 3.7, 4.7)
	var cut := _split_z(_all(), z)
	_room(cut[0], "living")
	var x := _clear([BACK], rng.randf_range(-0.4, 0.4), -1.2, 1.2)
	var two := _split_x(cut[1], x)
	var flip := rng.randf() < 0.5
	_room(two[0], "kitchen" if flip else "bedroom")
	_room(two[1], "bedroom" if flip else "kitchen")
	for r in two:
		_door(_mid_door(r, cut[0]), 0.9, "inner", 0)
	_way_out(BACK, (two[0] if flip else two[1]).get_center().x)


# ------------------------------------------------------------------ the special ones

## One big room.
func _hall() -> void:
	_room(_all(), b["interior"], FRONT, b.get("hall_kind", ""))


## One big room with a stock room along the back.
func _hall_and_stock() -> void:
	var cut := _split_z(_all(), _clear([LEFT, RIGHT], d - 3.9, d * 0.5, d - 3.0))
	_room(cut[0], b["interior"], FRONT, b.get("hall_kind", ""))
	var xs := _cut_back(cut[1], [2.0, 3.6] if w > 9.0 else [1.9])
	var themes := [b.get("behind", "stock"), "wc", "office"]
	for k in xs.size():
		_room(xs[k], themes[k])
		_door(_mid_door(xs[k], cut[0]), 1.4 if k == 0 else 0.85, "inner", 0)
	_way_out(BACK, (xs[0] as Rect2).get_center().x)


## The way into a church: a small room under the bell tower.
func _porch() -> void:
	_room(_all(), "porch")


func _cinema() -> void:
	var cut := _split_z(_all(), 4.4)
	_door(-w * 0.25, 1.5, "arch")
	_door(w * 0.25, 1.5, "arch")
	_room(cut[0], "foyer")
	_room(cut[1], "cinema", FRONT)


func _hotel() -> void:
	var z := _clear([LEFT, RIGHT], d * 0.55, 5.0, d - 3.8)
	var cut := _split_z(_all(), z)
	_room(cut[0], "hotel")
	var xs := _cut_back(cut[1], [1.9, 3.8])
	var themes := ["restaurant", "wc", "bedroom"]
	for k in 3:
		_room(xs[k], themes[k])
		_door(_mid_door(xs[k], cut[0]), 1.4 if k == 0 else 0.9, "glass" if k == 0 else "inner", 0)
	_way_out(BACK, (xs[0] as Rect2).get_center().x)


## Self storage: two rows of units back to back, a roller door to each.
func _units() -> void:
	var cut := _split_z(_all(), d * 0.5)
	for s in 2:
		var row: Rect2 = cut[s]
		var x := -w * 0.5 + 3.1
		var k := 0
		while x < w * 0.5 - 1.8:
			var part := _split_x(row, x)
			_room(part[0], "storage", FRONT if s == 0 else BACK, str(k))
			row = part[1]
			x += 3.0
			k += 1
		_room(row, "storage", FRONT if s == 0 else BACK, str(k))


func _school() -> void:
	# a corridor along the front, the classrooms behind it
	var z := 3.0
	var cut := _split_z(_all(), z)
	_room(cut[0], "corridor")
	var rest: Rect2 = cut[1]
	var n := maxi(2, int(round(w / 8.0)))
	var themes := ["school", "school", "canteen", "school", "staff", "school", "school"]
	for k in n:
		var r := rest
		if k < n - 1:
			var x := _clear([BACK], -w * 0.5 + w * (k + 1) / n, -w * 0.5 + w * (k + 1) / n - 1.5, -w * 0.5 + w * (k + 1) / n + 1.5)
			var part := _split_x(rest, x)
			r = part[0]
			rest = part[1]
		_room(r, themes[k % themes.size()])
		_door(_mid_door(r, cut[0]), 1.0, "glass", 0)


## A fire station: the engines in their bays, the crew's room and the kit behind.
func _bays() -> void:
	var cut := _split_z(_all(), _clear([LEFT, RIGHT], d - 3.9, d * 0.5, d - 3.6))
	_room(cut[0], "firebay")
	var xs := _cut_back(cut[1], [3.6])
	_room(xs[0], "crew")
	_room(xs[1], "stock")
	for r in xs:
		_door(_mid_door(r, cut[0]), 1.0, "inner", 0)


## City hall, the museum, the library, the bank: whatever it says over the door.
func _civic() -> void:
	var cut := _split_z(_all(), _clear([LEFT, RIGHT], d * 0.62, 5.0, d - 3.2))
	_room(cut[0], String(b.get("hall_kind", "cityhall")))
	var xs := _cut_back(cut[1], [2.0, 4.0])
	var themes := ["office", "wc", "stock"]
	for k in 3:
		_room(xs[k], themes[k])
		_door(_mid_door(xs[k], cut[0]), 1.3 if k == 0 else 0.9, "inner", 0)
	_way_out(BACK, (xs[0] as Rect2).get_center().x)


## The parking garage: all one floor, open at the front.
func _parking() -> void:
	_room(_all(), "parking")
