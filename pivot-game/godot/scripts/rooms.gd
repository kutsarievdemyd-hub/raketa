## The rooms you only see once you're through the door (interiors.gd has the shops): homes, the
## halls and staff rooms, restaurant kitchens, the bank, the museum, the library, the fire
## station, the cinema's foyer... Built in the room's own frame, like everything in
## interiors.gd: x across, y up, +z towards the way in, the back wall at z = -d.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const I = preload("res://scripts/interiors.gd")

const WALL := 0.36    # the inside of the front wall is this far in


## Furnishes one of these rooms; false if it isn't one of them.
static func furnish(root: Node3D, theme: String, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> bool:
	match theme:
		"kitchen_pro":
			_kitchen_pro(root, w, d, H, rng)
		"stock":
			_stock(root, w, d, H, rng)
		"wc":
			_wc(root, w, d, H, rng)
		"bath":
			_bath(root, w, d, H, rng)
		"staff":
			_staff(root, w, d, H, rng)
		"hall":
			_hall(root, w, d, H, rng)
		"reception":
			_reception(root, w, d, H, rng)
		"meeting":
			_meeting(root, w, d, H, rng)
		"foyer":
			_foyer(root, w, d, H, rng)
		"corridor":
			_corridor(root, w, d, H, rng)
		"canteen":
			_canteen(root, w, d, H, rng)
		"firebay":
			_firebay(root, w, d, H, rng)
		"crew":
			_crew(root, w, d, H, rng)
		"porch":
			_porch(root, w, d, H, rng)
		"clockroom":
			_clockroom(root, w, d, H, rng)
		"museum":
			_museum(root, w, d, H, rng)
		"library":
			_library(root, w, d, H, rng)
		"bank":
			_bank(root, w, d, H, rng)
		"cityhall":
			_cityhall(root, w, d, H, rng)
		"diner":
			_diner(root, w, d, H, rng)
		"living":
			_living(root, w, d, H, rng)
		"kitchen":
			_kitchen(root, w, d, H, rng)
		"bedroom":
			_bedroom(root, w, d, H, rng)
		"music":
			_music(root, w, d, H, rng)
		"den":
			_den(root, w, d, H, rng)
		"kids":
			_kids(root, w, d, H, rng)
		"attic":
			_attic(root, w, d, H, rng, kind)
		_:
			return false
	return true


# ------------------------------------------------------------------ bits and pieces

## Is this a further bay of a wide room (it has its one-off things already)?
static func _again(root: Node3D) -> bool:
	return root.get_meta("again", false)


## Words on the back wall (or on a side one).
static func words(root: Node3D, s: String, x_or_z: float, y: float, w: float, d: float, c: Color, px: float = 0.0022, side: float = 0.0) -> Label3D:
	# (only where there's bare wall for them)
	var rows := s.split("\n")
	var long := 0
	for r in rows:
		long = maxi(long, r.length())
	var half := long * 72.0 * 0.3 * px + 0.05
	var up := rows.size() * 72.0 * 0.68 * px
	var room := w * 0.5 - 0.08 - half if side == 0.0 else 0.0
	var found = I.clear_wall(root, 0 if side == 0.0 else -1 if side < 0.0 else 1, x_or_z, half, y - up, y + up,
		-room if side == 0.0 else -d + 0.08 + half, room if side == 0.0 else -WALL - half)
	if found == null:
		return null
	x_or_z = found
	var at := Vector3(x_or_z, y, -d + 0.02) if side == 0.0 else Vector3(side * (w * 0.5 - 0.02), y, x_or_z)
	var l := Art.label(root, at, s, 72, c, false)
	l.pixel_size = px
	l.outline_size = 0
	if side != 0.0:
		l.rotation.y = PI * 0.5 if side < 0.0 else -PI * 0.5
	l.visibility_range_end = 22.0
	return l


## Somebody can stand here (shell.gd puts people there, in some buildings): `as_who` says what
## they're doing: "keeper" (behind a counter), "guest", "sit", "cook"...
static func spot(root: Node3D, as_who: String, x: float, z: float, yaw: float, claim: bool = true) -> void:
	if claim:
		var at = I._claim(root, x, z, Vector2(0.3, 0.3), false, Vector2.RIGHT, 0.6)
		if at == null:
			return
		x = at.x
		z = at.y
	var spots: Array = root.get_meta("spots", [])
	spots.append([as_who, Vector3(x, 0.035, z), yaw])
	root.set_meta("spots", spots)


## A basin with a mirror over it, on a side wall (or the back one: side 0).
static func _wash(root: Node3D, side: float, at: float, w: float, d: float) -> bool:
	var b: RigidBody3D = I.at_back(root, "basin", at, d, 20.0, 1.2, true) if side == 0.0 else I.at_side(root, "basin", side, at, w, 20.0, 1.2, true)
	if b == null:
		return false
	I.on_wall(root, "mirror_oval", side, b.position.x if side == 0.0 else b.position.z, 1.62, w, d)
	return true


## A table laid for four, with its chairs.
static func _dine(root: Node3D, x: float, z: float, rng: RandomNumberGenerator, yaw: float = 0.0) -> bool:
	var t := I.put(root, "dining_table", x, z, yaw, 30.0, true, Vector2.RIGHT if absf(cos(yaw)) > 0.5 else Vector2.DOWN, 0.9)
	if t == null:
		return false
	var c := Vector3(t.position.x, 0, t.position.z)
	var q := Basis(Vector3.UP, yaw)
	for s in [-1.0, 1.0]:
		for u in [-0.36, 0.36]:
			var p := c + q * Vector3(u, 0, s * 0.68)
			I.put(root, "dining_chair", p.x, p.z, yaw + (0.0 if s > 0.0 else PI) + rng.randf_range(-0.14, 0.14), 5.0, true)
	return true


## A rug (nothing trips over it).
static func rug(root: Node3D, x: float, z: float, wide: float, long: float, c: Color, edge: Color = Color.TRANSPARENT) -> void:
	if root.has_meta("w"):   # (it stops at the walls)
		var hw: float = float(root.get_meta("w")) * 0.5
		var x0 := maxf(x - wide * 0.5, -hw + (0.0 if root.get_meta("open_l", false) else 0.14))
		var x1 := minf(x + wide * 0.5, hw - (0.0 if root.get_meta("open_r", false) else 0.14))
		var z0 := maxf(z - long * 0.5, -float(root.get_meta("d")) + 0.14)
		var z1 := minf(z + long * 0.5, -WALL - 0.12)
		if x1 - x0 < 0.3 or z1 - z0 < 0.3:
			return
		x = (x0 + x1) * 0.5
		z = (z0 + z1) * 0.5
		wide = x1 - x0
		long = z1 - z0
	I._flat(root, Vector3(x, 0.04, z), Vector3(wide, 0.012, long), Art.inside("rug", 1.2, c))
	if edge.a > 0.0:
		I._flat(root, Vector3(x, 0.038, z), Vector3(wide + 0.14, 0.01, long + 0.14), Art.inside("rug", 1.2, edge))


## Where on wall `which` (0 the back, -1 the left, 1 the right, 2 the front) `at` along it is, `out`
## metres into the room: something with its back to that wall goes there.
static func _by(which: int, at: float, out: float, w: float, d: float) -> Transform3D:
	match which:
		0:
			return Transform3D(Basis(Vector3.UP, PI), Vector3(at, 0, -d + out))
		-1:
			return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-w * 0.5 + out, 0, at))
		1:
			return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w * 0.5 - out, 0, at))
	return Transform3D(Basis(), Vector3(at, 0, -WALL - out))


## The windows' curtains, the radiators under them, a switch by every door. Called once the
## furniture's in, for rooms that would have them.
static func touches(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, curtains: bool, heat: bool = true) -> void:
	for h in (root.get_meta("holes_in", []) as Array).duplicate():
		var which: int = h[0]
		var mid: float = (h[1] + h[2]) * 0.5
		var wide: float = h[2] - h[1] - 0.2
		if (which in [0, 2] and absf(mid) > w * 0.5 - 0.2) or (which in [-1, 1] and (mid < -d + 0.2 or mid > -WALL)):
			continue
		if (which < 0 and root.get_meta("open_l", false)) or (which == 1 and root.get_meta("open_r", false)):
			continue
		if h[3] > 0.45:
			if wide > 2.0:
				continue
			if curtains and float(h[4]) + 0.12 < H:
				var c := Art.folded("curtains")
				c.transform = _by(which, mid, 0.11, w, d)
				c.scale = Vector3(clampf((wide + 0.7) / 1.9, 0.7, 1.4), clampf((float(h[4]) + 0.1) / 2.42, 0.7, 1.25), 1.0)
				root.add_child(c)
			if heat and float(h[3]) > 0.72:
				var at := _by(which, mid, 0.13, w, d)
				var e := Vector2(0.38, 0.09) if which in [0, 2] else Vector2(0.09, 0.38)
				if _bare(root, Rect2(Vector2(at.origin.x, at.origin.z) - e, e * 2.0)):
					var r := Art.folded("radiator")
					r.transform = at
					root.add_child(r)
		elif wide < 2.0:
			var to: float = h[2] + 0.1 if rng.randf() < 0.5 else h[1] - 0.1
			if absf(to) < (w * 0.5 - 0.12 if which in [0, 2] else 99.0):
				var s := Art.folded("light_switch")
				s.transform = _by(which, to, 0.012, w, d)
				s.position.y = 1.18
				root.add_child(s)


static func _bare(root: Node3D, r: Rect2) -> bool:
	for o in root.get_meta("occ", []):
		if (o as Rect2).intersects(r):
			return false
	return true


## Pictures and the like, as many as `n`, wherever there's wall for them.
static func hang(root: Node3D, what: Array, n: int, w: float, d: float, rng: RandomNumberGenerator, y: float = 1.62) -> void:
	var left := what.duplicate()
	for k in n:
		if left.is_empty():
			return
		var m: String = left.pop_at(rng.randi() % left.size())
		var side: float = [0.0, -1.0, 1.0][rng.randi() % 3]
		var at := rng.randf_range(-0.32, 0.32) * w if side == 0.0 else -d * rng.randf_range(0.3, 0.75)
		I.on_wall(root, m, side, at, y, w, d)


# ------------------------------------------------------------------ the shops' last touches

const SAYINGS := {
	"bakery": ["TODAY'S SPECIAL:\nYESTERDAY'S BREAD", "LIFE IS SHORT.\nSO IS THE CAKE.", "WE KNEAD YOU"],
	"cafe": ["COFFEE FIRST.\nPIANOS LATER.", "NO WI-FI.\nTALK TO SOMEONE.", "ESPRESSO YOURSELF"],
	"restaurant": ["SOUP OF THE DAY:\nLOUD", "PLEASE WAIT\nTO BE IGNORED", "TIPS ARE LIKE HUGS\nWITHOUT THE HUGS"],
	"salon": ["NEW HAIR,\nWHO DIS", "WE FIX $5 HAIRCUTS", "A LITTLE OFF\nEVERYTHING"],
	"laundry": ["LOST: 1 SOCK.\nFOUND: 48 SOCKS.", "NO DYEING\nIN HERE", "DROP YOUR PANTS\n(in slot 3)"],
	"boutique": ["YOU LOOK GREAT.\nBUY IT.", "NEW IN:\nOLD THINGS", "ONE SIZE FITS\nA FEW"],
	"furniture": ["SALE! SALE!\nPLEASE. SALE.", "YOU LIFT IT,\nYOU BOUGHT IT", "SOFA SO GOOD"],
	"books": ["THIS IS NOT\nA LIBRARY", "READ RESPONSIBLY", "FICTION  >\n<  TAX RETURNS"],
	"store": ["EVERYTHING $1\n(or more)", "YOU BREAK IT,\nWE POINT AT YOU", "ASK US ABOUT\nOUR SHELVES"],
	"convenience": ["OPEN 24 HOURS\n(not in a row)", "MILK: PROBABLY FINE", "TAKE A PENNY"],
	"supermarket": ["FRESH-ISH", "AISLE 9:\nREGRET", "2 FOR THE\nPRICE OF 3"],
	"gym": ["PIVOT. SQUAT.\nREPEAT.", "SWEAT IS JUST\nCOUCH TEARS", "LEG DAY\nIS EVERY DAY"],
	"garage": ["IT'S SUPPOSED\nTO RATTLE", "THAT'S GONNA\nCOST YOU", "WE ALSO FIX\nTHINGS"],
	"office": ["MEETINGS:\nTHE PRACTICAL\nALTERNATIVE TO WORK", "TEAMWORK!", "HANG IN THERE"],
	"warehouse": ["THIS WAY UP\n(any way)", "0 DAYS SINCE\nLAST PIVOT", "MIND THE FORKS"],
	"school": ["LEARN ONE THING", "TODAY: LEVERS", "BE KIND.\nBE QUIET."],
	"storage": ["NO LIVING\nIN THE UNITS"],
	"dance": ["ONE, TWO,\nPIVOT, FOUR"],
}
const ON_THEIR_WALLS := {
	"bakery": ["painting", "photo_frames", "wall_clock"], "cafe": ["painting", "photo_frames", "shelf_wall", "painting"],
	"restaurant": ["painting", "photo_frames", "wall_clock", "painting"], "salon": ["photo_frames", "painting", "mirror_oval"],
	"laundry": ["notice_board", "wall_clock"], "boutique": ["mirror_oval", "painting", "photo_frames"],
	"furniture": ["painting", "cuckoo_clock", "painting", "shelf_wall"], "books": ["painting", "wall_clock", "photo_frames"],
	"store": ["notice_board", "wall_calendar", "wall_clock"], "convenience": ["notice_board", "wall_clock"],
	"supermarket": ["notice_board", "wall_clock"], "gym": ["tv_flat", "wall_clock", "tv_flat"], "garage": ["notice_board", "wall_clock", "wall_calendar"],
	"office": ["painting", "wall_clock", "notice_board"], "warehouse": ["notice_board", "wall_clock", "extinguisher"], "hangar": ["notice_board", "extinguisher"],
	"school": ["notice_board", "wall_clock", "painting"], "dance": ["painting", "wall_clock"], "terminal": ["wall_clock", "notice_board", "painting"],
	"parking": ["extinguisher"], "storage": ["extinguisher"],
}
const TILLS := ["shop_counter", "concierge_desk", "check_in", "display_case"]
const BUSY := {"bakery": 2, "cafe": 3, "restaurant": 3, "salon": 1, "laundry": 2, "boutique": 2, "furniture": 1, "books": 2, "store": 2, "convenience": 2,
	"supermarket": 3, "gym": 2, "dance": 2, "garage": 1, "office": 2, "warehouse": 1, "church": 1, "school": 2, "terminal": 3, "hotel": 2, "hangar": 1}

## What every shop gets once its goods are in: something on the walls, a joke, a camera, a rug
## by the door, and where its people stand (behind the till, round the shop).
static func dress(root: Node3D, theme: String, w: float, d: float, H: float, rng: RandomNumberGenerator, _kind: String) -> void:
	if SAYINGS.has(theme) and not _again(root):
		var say: Array = SAYINGS[theme]
		var c: Color = [Color("#8C2F39"), Color("#33507A"), Color("#2F6B4F"), Color("#7A4B2C")][rng.randi() % 4]
		if theme in ["gym", "garage", "warehouse"]:
			c = Color("#D8453F")
		words(root, say[rng.randi() % say.size()], rng.randf_range(-0.25, 0.25) * w, minf(H - 0.42, 2.45), w, d, c, 0.0026)
	if ON_THEIR_WALLS.has(theme):
		var what: Array = ON_THEIR_WALLS[theme]
		hang(root, what, mini(what.size(), 2 + int(d > 5.0) + int(d > 7.0)), w, d, rng, 1.66)
	if theme in ["store", "supermarket", "convenience", "boutique", "furniture", "books"]:
		var s := -1.0 if rng.randf() < 0.5 else 1.0
		if not root.get_meta("open_l" if s < 0.0 else "open_r", false):
			I.deco(root, "security_cam", Vector3(s * (w * 0.5 - 0.2), H - 0.16, -d + 0.25), PI - s * 0.8)
	if theme in ["bakery", "cafe", "restaurant", "salon", "boutique", "books", "furniture", "convenience", "store"]:
		# a mat inside every door
		for r in root.get_meta("clear", []):
			var q: Rect2 = r
			if q.end.y > -0.6 and q.size.x < 2.6 and q.size.x < q.size.y:
				rug(root, q.get_center().x, -WALL - 0.5, minf(q.size.x - 0.1, 1.5), 0.8, Color("#4A4F57"), Color("#2B2F36"))
		I.corner(root, "umbrella_stand", 5.0, rng, false)
	if theme in ["store", "books", "boutique", "furniture"] and d > 6.0:
		I.at_side(root, "armchair", -1.0, -d * 0.35, w, 25.0, 1.5, true)
	# who's where
	if not BUSY.has(theme):
		return
	for b in root.get_children():
		if not b.has_meta("kind") or not b.get_meta("kind") in TILLS or root.get_meta("spots", []).size() >= 2:
			continue
		var at: Vector3 = b.transform * Vector3(-0.35, 0, 0.72)
		if I._claim(root, at.x, at.z, Vector2(0.2, 0.2), false) != null and absf(at.x) < w * 0.5 - 0.3 and at.z > -d + 0.3 and at.z < -WALL - 0.2:
			spot(root, "keeper", at.x, at.z, b.rotation.y, false)
	for k in int(BUSY[theme]):
		spot(root, "guest", rng.randf_range(-0.42, 0.42) * w, -rng.randf_range(0.2, 0.85) * d, rng.randf() * TAU)


const PICTURES := ["painting", "photo_frames", "embroidery", "painting", "photo_frames", "shelf_wall"]


# ------------------------------------------------------------------ homes

static func _living(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var rugs := [Color("#B5443B"), Color("#2E6F8E"), Color("#C9962E"), Color("#3E7D5A"), Color("#7A4B6B")]
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var zc := -d * 0.5 - 0.1
	# the couch and what it's pointed at (the television, or a fire), across the room from each other
	var look := "fireplace" if rng.randf() < 0.45 else "tv_stand"
	var tv := I.at_side(root, look, side, zc, w, 300.0 if look == "fireplace" else 18.0, 1.4, true)
	if tv == null:
		look = "tv_stand"
		tv = I.at_side(root, look, side, zc, w, 18.0, 1.6)
	if look == "fireplace" and tv != null:
		var glow := OmniLight3D.new()
		glow.light_color = Color("#FF9A4A")
		glow.light_energy = 0.7
		glow.omni_range = 2.6
		glow.position = Vector3(tv.position.x - side * 0.5, 0.5, tv.position.z)
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 14.0
		glow.distance_fade_length = 6.0
		root.add_child(glow)
	var z: float = tv.position.z if tv != null else zc
	var turned := PI * 0.5 if side < 0.0 else -PI * 0.5   # facing that side
	var cx := side * (w * 0.5 - I.SIDE - 0.5 - 2.75)
	if side * cx < -(w * 0.5 - 0.62):
		cx = -side * (w * 0.5 - 0.62)
	var couch := I.put(root, "couch", cx, z, turned, 45.0, true, Vector2.DOWN, 1.0)
	if couch == null:
		couch = I.at_side(root, "couch", -side, z, w, 45.0, 1.6, true)
	if couch != null:
		var to := lerpf(couch.position.x, side * (w * 0.5 - 0.6), 0.44)
		rug(root, to, couch.position.z, 1.8, 2.5, rugs[rng.randi() % rugs.size()], Color("#EFE3CB"))
		var table := I.put(root, "coffee_table", to, couch.position.z, PI * 0.5, 14.0, true)
		if table == null:
			I.put(root, "knitting_basket", to, couch.position.z, 0.4, 2.0, true)
		if rng.randf() < 0.25:
			I.on_top(couch, "cat", Vector3(rng.randf_range(-0.5, 0.5), 0.02, 0.05), PI * 0.5 + rng.randf_range(-0.5, 0.5))
		var ax := lerpf(couch.position.x, side * (w * 0.5 - 0.6), 0.42)
		for s in [-1.0, 1.0] if rng.randf() < 0.5 else [1.0, -1.0]:
			if I.put(root, "armchair", ax, couch.position.z + s * 1.55, PI if s > 0.0 else 0.0, 25.0, true) == null \
					and I.put(root, "nightstand", couch.position.x, couch.position.z + s * 1.25, turned, 9.0, true) != null:
				pass
		spot(root, "sit", couch.position.x + side * 0.02, couch.position.z + rng.randf_range(-0.5, 0.5), turned, false)
	# the other end of the room: somewhere to eat, or to write to the council
	var other := -side * (w * 0.5 - 1.25)
	if w >= 5.4:
		var laid := false
		if couch == null or absf(other - couch.position.x) > 1.6:
			rug(root, other, -d * 0.5, 2.0, 2.3, rugs[rng.randi() % rugs.size()], Color("#F4EBD8"))
			laid = _dine(root, other, -d * 0.5, rng, PI * 0.5) or _dine(root, other, -d * 0.62, rng)
		if not laid:
			I.at_side(root, "writing_desk", -side, -d * 0.5, w, 35.0, 1.5, true)
	elif d >= 4.6 and w >= 4.6:
		_dine(root, -side * (w * 0.5 - 1.3), -d + 1.25, rng)
	I.corner(root, "lamp", 4.0, rng)
	I.back_row(root, [["bookshelf", 30.0], ["sideboard", 45.0], ["grandfather_clock", 40.0], ["bookshelf", 30.0]] if rng.randf() < 0.5 \
		else [["sideboard", 45.0], ["bookshelf", 30.0], ["aquarium", 60.0]], w, d, 0.22)
	if rng.randf() < 0.45:
		I.at_side(root, "piano", -side, -d * 0.4, w, 200.0, 1.6, true)
	I.at_side(root, "sideboard", -side, -d * 0.5, w, 45.0, 1.6, true)
	I.corner(root, "plant", 7.0, rng)
	I.corner(root, ["cat_tree", "rocking_chair", "globe", "plant"][rng.randi() % 4], 9.0, rng, false)
	hang(root, PICTURES, 5, w, d, rng)
	I.on_wall(root, "cuckoo_clock" if rng.randf() < 0.5 else "wall_clock", 0.0, w * 0.3, 2.15, w, d)
	I.on_wall(root, "hat_wall", side, -0.9, 1.75, w, d)
	touches(root, w, d, H, rng, true)


static func _kitchen(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	# all along the back wall if it's bare, or the low units under the window and the rest where it goes
	var line := I.back_row(root, [["kitchenette", 120.0], ["fridge", 60.0], ["washing_machine", 55.0]], w, d, 0.04)
	if line.is_empty() or (line[0] as Node).get_meta("kind") != "kitchenette":
		line.append_array(I.back_row(root, [["sink_unit", 90.0], ["stove", 60.0]], w, d, 0.02))
		var fitted := {}
		for b in line:
			fitted[b.get_meta("kind")] = true
		for s in [-1.0, 1.0] if rng.randf() < 0.5 else [1.0, -1.0]:
			for m in [["sink_unit", 90.0], ["stove", 60.0], ["fridge", 60.0], ["washing_machine", 55.0]]:
				if not fitted.has(m[0]) and I.at_side(root, m[0], s, -d * 0.62, w, m[1], 1.8, true) != null:
					fitted[m[0]] = true
		if fitted.has("stove") and rng.randf() < 0.8:
			I.on_wall(root, "shelf_wall", 0.0, w * 0.2, 1.75, w, d)
	var ate := false
	if w >= 2.9 and d >= 3.4:
		ate = _dine(root, 0.0, minf(-d + 2.4, -WALL - 0.9), rng, 0.0 if w >= 3.2 else PI * 0.5)
	if not ate:
		for at in [Vector2(0.0, -d * 0.42), Vector2(w * 0.24, -d * 0.4), Vector2(-w * 0.24, -d * 0.4)]:
			if I.put(root, "cafe_table", at.x, at.y, 0.0, 14.0, true, Vector2.RIGHT, 0.6) != null:
				for s in [-1.0, 1.0]:
					I.put(root, "dining_chair", at.x + s * 0.62, at.y, s * PI * 0.5, 5.0, true)
				break
	I.corner(root, "plant", 7.0, rng, false)
	I.corner(root, "trash_can", 9.0, rng, false)
	I.on_wall(root, "shelf_wall", -1.0 if rng.randf() < 0.5 else 1.0, -d * 0.6, 1.7, w, d)
	I.on_wall(root, "wall_calendar", 1.0, -d * 0.4, 1.6, w, d)
	I.on_wall(root, "wall_clock", 0.0, 0.0, 2.3, w, d)
	hang(root, ["embroidery", "photo_frames", "embroidery"], 2, w, d, rng)
	if rng.randf() < 0.5:
		spot(root, "cook", 0.0, -d + 1.05, 0.0)
	touches(root, w, d, H, rng, true)


static func _bedroom(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.3 and d >= 2.6:
		_kids(root, w, d, H, rng)
		return
	var bed: RigidBody3D = null
	if d >= 3.0 and w >= 2.6:
		bed = I.at_back(root, "bed", 0.0, d, 45.0, 1.4, true)
	if bed == null:
		bed = I.at_back(root, "bed_single", 0.0, d, 25.0, 1.6, true)
	if bed != null:
		var half := 0.88 if bed.get_meta("kind") == "bed" else 0.55
		for s in [-1.0, 1.0]:
			I.put(root, "nightstand", bed.position.x + s * (half + 0.3), -d + I.BACK + 0.24, PI, 9.0, true)
		rug(root, bed.position.x, minf(-d + 2.0, -WALL - 0.8), minf(w - 0.8, 2.5), 1.2, [Color("#D8A7B1"), Color("#A7C4D8"), Color("#E3CFA4"), Color("#A9CDB4")][rng.randi() % 4], Color("#FBF4E4"))
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	I.at_side(root, "wardrobe", side, -d * 0.5, w, 60.0, 2.0)
	I.at_side(root, "dresser", -side, -d * 0.45, w, 35.0, 2.0)
	if d >= 4.0:
		I.at_side(root, "writing_desk", -side if rng.randf() < 0.5 else side, -d * 0.3, w, 35.0, 2.0, true)
	I.put(root, "laundry_basket", rng.randf_range(-0.4, 0.4) * w, -WALL - 0.6, rng.randf() * TAU, 3.0, true, Vector2.RIGHT, 1.2)
	I.put(root, "shoes", rng.randf_range(-0.3, 0.3) * w, -d * 0.45, rng.randf() * TAU, 1.5, true, Vector2.RIGHT, 0.8)
	I.corner(root, "rocking_chair" if rng.randf() < 0.4 else "mirror", 12.0, rng, false)
	I.corner(root, "plant", 7.0, rng, false)
	hang(root, PICTURES, 3, w, d, rng, 1.7)
	touches(root, w, d, H, rng, true)


static func _kids(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var bed := I.put(root, "bed_single", side * (w * 0.5 - I.SIDE - 0.52), -d + I.BACK + 1.02, PI, 25.0, true, Vector2.DOWN, 0.8)
	if bed == null:
		bed = I.at_side(root, "bed_single", side, -d * 0.5, w, 25.0, 1.5, true)
	if bed != null:
		I.on_top(bed, "teddy", Vector3(0.1, 0.62, 0.35), 0.4).scale = Vector3.ONE * 0.62
	rug(root, 0.0, -d * 0.55, minf(w - 1.0, 1.9), minf(d - 1.2, 1.9), Color("#F2C14E"), Color("#3E8FC4"))
	if w >= 3.0 and d >= 3.4:
		I.put(root, "tepee", -side * (w * 0.5 - 0.85), -d + 0.85, PI + side * 0.5, 6.0, true, Vector2.DOWN, 1.2)
	I.at_back(root, "school_desk", -side * (w * 0.5 - 0.7), d, 15.0, 1.5, true)
	I.at_side(root, "bookshelf", -side, -d * 0.5, w, 30.0, 1.6, true)
	I.at_side(root, "dresser", side, -d * 0.4, w, 35.0, 1.6, true)
	for m in ["teddy", "globe", "lava_lamp", "gnome", "guitar", "drum", "flamingo", "box"]:
		if rng.randf() < 0.45:
			I.put(root, m, rng.randf_range(-0.42, 0.42) * (w - 0.8), -d * rng.randf_range(0.25, 0.75), rng.randf() * TAU, 3.0, true)
	hang(root, ["embroidery", "shelf_wall", "photo_frames", "wall_clock"], 3, w, d, rng, 1.7)
	words(root, ["DO NOT ENTER\n(knock)", "FUTURE MOVER", "BEWARE OF\nTHE HAMSTER"][rng.randi() % 3], rng.randf_range(-0.2, 0.2) * w, 2.45, w, d, Color("#3E8FC4"), 0.0019)
	touches(root, w, d, H, rng, true)


## Under the roof: all that nobody's had the heart to throw away. (Where there are dormers somebody sleeps in it.)
static func _attic(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator, kind: String) -> void:
	var tall := w > 4.5       # (the ridge runs along the room, not into it)
	var spots: Array = []
	for k in 40:
		spots.append(Vector2(rng.randf_range(-0.46, 0.46) * w, -d * rng.randf_range(0.06, 0.94)))
	# what's high goes under the ridge
	var ridge := func(t: float) -> Vector2: return Vector2(t * w * 0.5, -d * 0.5) if tall else Vector2(0.0, -d * (0.5 + t * 0.45))
	if kind == "half":
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var at: Vector2 = ridge.call(side * 0.62)
		var bed := I.put(root, "bed_single", at.x, at.y, PI * 0.5 if tall else 0.0, 25.0, true, Vector2.RIGHT, 0.6)
		if bed != null:
			I.on_top(bed, "teddy", Vector3(0.1, 0.62, 0.35), 0.4).scale = Vector3.ONE * 0.62
		rug(root, ridge.call(-side * 0.2).x, -d * 0.5, minf(w - 0.8, 1.7), minf(d - 0.5, 1.5), Color("#8AB6D6"), Color("#F4F1EA"))
	var big := ["rocking_chair", "mannequin", "dresser", "tepee", "crt_tv", "cat_tree", "grandfather_clock", "easel", "stroller", "harp"]
	for k in 2:
		var m: String = big.pop_at(rng.randi() % big.size())
		if I.model_aabb(m).size.y > H - 0.25:
			continue
		var at: Vector2 = ridge.call(rng.randf_range(-0.9, 0.9))
		I.put(root, m, at.x, at.y, rng.randf() * TAU, 18.0, true, Vector2.RIGHT, 1.0)
	var small := ["box", "box", "parcels", "box", "suitcase", "suitcase", "globe", "guitar", "gnome", "lava_lamp", "vase", "drum", "flamingo", "trophy", "teddy", "banana",
		"laundry_basket", "embroidery", "knitting_basket", "cat_bed", "pizza_boxes", "dino", "umbrella_stand", "amp"]
	for k in int(clampf(w * d * 1.1, 6.0, 20.0)):
		var m: String = small[rng.randi() % small.size()] if rng.randf() < 0.62 else "box"
		var p: Vector2 = spots.pop_back()
		var room: float = H - (absf(p.y + d * 0.5) * 1.7 / maxf(d, 1.0) if tall else absf(p.x) * 1.7 / maxf(w, 1.0))
		if I.model_aabb(m).size.y < room - 0.1:
			var b := I.put(root, m, p.x, p.y, rng.randf() * TAU, 4.0, true)
			if b != null and m == "box" and rng.randf() < 0.4:
				I.on_top(b, "box", Vector3(0, I.model_aabb("box").size.y, 0), rng.randf_range(-0.6, 0.6))


static func _music(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	I.back_row(root, [["piano", 200.0], ["bookshelf", 30.0], ["harp", 25.0]], w, d, 0.3)
	rug(root, 0.0, -d * 0.48, minf(w - 1.0, 2.7), minf(d - 1.8, 2.3), [Color("#8C2F39"), Color("#2F5D7A"), Color("#5B4A7A").lerp(Color("#2F5D50"), 0.7)][rng.randi() % 3], Color("#E9C46A"))
	I.put(root, "drum_kit", 0.0, -d * 0.48, PI + rng.randf_range(-0.3, 0.3), 25.0, true, Vector2.RIGHT, 0.8)
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	I.at_side(root, "piano", side, -d * 0.5, w, 200.0, 1.6, true)
	I.at_side(root, "amp", -side, -d * 0.35, w, 25.0, 1.6, true)
	I.at_side(root, "amp", side, -d * 0.25, w, 25.0, 1.6, true)
	I.at_side(root, "couch", -side, -d * 0.62, w, 45.0, 1.8, true)
	for s in [-1.0, 1.0, -1.0]:
		I.at_side(root, "guitar", s, -d * rng.randf_range(0.2, 0.8), w, 3.0, 1.8, true)
	I.put(root, "easel", w * 0.3 * side, -WALL - 0.9, PI + side * 0.5, 5.0, true, Vector2.RIGHT, 1.2)
	I.corner(root, "lamp", 4.0, rng)
	I.corner(root, "bookshelf", 30.0, rng)
	I.corner(root, "plant", 7.0, rng, false)
	hang(root, PICTURES, 4, w, d, rng)
	words(root, ["SHHH. (NO.)", "BAND PRACTICE\nEVERY 3 A.M.", "PLAY IT AGAIN,\nQUIETER"][rng.randi() % 3], -d * 0.5, 2.3, w, d, Color("#8C2F39"), 0.002, side)
	spot(root, "guest", -side * 0.9, -d + 1.6, 0.0)
	touches(root, w, d, H, rng, true)


static func _den(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	I.back_row(root, [["arcade", 70.0], ["bookshelf", 30.0], ["arcade", 70.0]], w, d, 0.2)
	if w >= 4.4 and d >= 4.0:
		rug(root, 0.0, -d * 0.5, 2.6, minf(d - 1.6, 3.5), Color("#2F5D7A"), Color("#D9B44A"))
		I.put(root, "pool_table", 0.0, -d * 0.5, 0.0, 160.0, true, Vector2.DOWN, 0.8)
		var shade := Art.flat(Color("#2F6B4F"), 0.5)
		for s in [-0.45, 0.45]:
			I._flat(root, Vector3(s, H - 0.45, -d * 0.5), Vector3(0.02, 0.9, 0.02), Art.flat(Color("#2B2F36"), 0.6))
			I._flat(root, Vector3(s, H - 0.95, -d * 0.5), Vector3(0.34, 0.14, 0.34), shade)
			I._flat(root, Vector3(s, H - 1.03, -d * 0.5), Vector3(0.24, 0.02, 0.24), Art.glow(Color("#FFE9C4"), 1.8))
	else:
		rug(root, 0.0, -d * 0.45, 2.2, 1.7, Color("#7A4B6B"), Color("#EFE3CB"))
		I.put(root, "couch", 0.0, -d * 0.45, 0.0, 45.0, true)
	I.at_side(root, "couch", -1.0, -d * 0.4, w, 45.0, 1.6, true)
	I.at_side(root, "sideboard", 1.0, -d * 0.35, w, 45.0, 1.6, true)
	I.at_side(root, "drinks_fridge", 1.0, -d * 0.6, w, 120.0, 1.6, true)
	I.at_side(root, "jukebox", -1.0, -d * 0.7, w, 90.0, 1.6, true)
	I.put(root, "stool", w * 0.3, -WALL - 0.9, 0.0, 8.0, true, Vector2.RIGHT, 0.8)
	I.corner(root, "globe", 5.0, rng, false)
	I.corner(root, "lamp", 4.0, rng)
	I.corner(root, "plant", 7.0, rng, false)
	I.on_wall(root, "moose_head", 0.0, 0.0, 1.5, w, d)
	I.on_wall(root, "tv_flat", 1.0, -d * 0.35, 1.7, w, d)
	hang(root, PICTURES, 3, w, d, rng)
	spot(root, "guest", -w * 0.3, -d * 0.5, -PI * 0.5)
	touches(root, w, d, H, rng, rng.randf() < 0.5)


static func _bath(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var tub: RigidBody3D = null
	if w >= 2.05:
		tub = I.at_back(root, "bathtub", 0.0, d, 90.0, 0.5, true)
	if tub == null and d >= 2.6:
		tub = I.at_side(root, "bathtub", side, -d + 1.0, w, 90.0, 0.8, true)
	if tub == null:
		I.put(root, "shower", side * (w * 0.5 - I.SIDE - 0.46), -d + I.BACK + 0.5, PI, 60.0, true)
	I.at_side(root, "toilet", -side, -d * 0.5, w, 25.0, 1.4, true)
	if not _wash(root, -side, -d * 0.3, w, d):
		_wash(root, side, -d * 0.3, w, d)
	I.at_side(root, "washing_machine", side, -1.0, w, 55.0, 1.2, true)
	I.on_wall(root, "towel_rail", side, -d * 0.45, 1.35, w, d)
	I.on_wall(root, "embroidery", 0.0, 0.0, 1.8, w, d)
	I.corner(root, "laundry_basket", 3.0, rng, false)
	rug(root, 0.0, -d * 0.45, 0.6, 0.85, [Color("#7FC1C9"), Color("#F2C46D"), Color("#F2A7B5")][rng.randi() % 3])
	touches(root, w, d, H, rng, false)


# ------------------------------------------------------------------ halls and back rooms

static func _hall(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	# a runner all the way down, and lamps along the walls
	rug(root, 0.0, (-WALL - d) * 0.5, minf(w * 0.46, 1.1), d - WALL - 0.5, [Color("#8C2F39"), Color("#2F5D50"), Color("#33507A")][rng.randi() % 3], Color("#D9B44A"))
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	I.on_wall(root, "mailboxes", side, -1.3, 0.95, w, d)
	I.on_wall(root, "notice_board", -side, -1.4, 1.6, w, d)
	I.on_wall(root, "intercom", -side, -0.7, 1.45, w, d)
	I.at_side(root, "umbrella_stand", side, -0.75, w, 5.0, 1.0, true)
	I.put(root, "bicycle", side * (w * 0.5 - I.SIDE - 0.27), -d * 0.45, 0.0 if rng.randf() < 0.5 else PI, 12.0, true, Vector2.DOWN, 2.0)
	if rng.randf() < 0.55:
		I.put(root, "stroller", -side * (w * 0.5 - I.SIDE - 0.28), -d * 0.6, 0.0, 12.0, true, Vector2.DOWN, 1.6)
	if I.on_wall(root, "elevator", 0.0, 0.0, 0.035, w, d) == null:
		if I.on_wall(root, "elevator", side, -d * 0.6, 0.035, w, d) == null:
			I.on_wall(root, "elevator", -side, -d * 0.6, 0.035, w, d)
	I.corner(root, "plant", 7.0, rng)
	I.at_side(root, "shoes", -side, -d * 0.5, w, 1.5, 1.5, true)
	var z := -1.6
	while z > -d + 0.8:
		for s in [-1.0, 1.0]:
			I.on_wall(root, "wall_sconce", s, z, 1.95, w, d)
		z -= 3.2
	hang(root, ["painting", "painting", "photo_frames"], 2, w, d, rng, 1.65)
	I.on_wall(root, "extinguisher", side, -d * 0.7, 0.9, w, d)
	touches(root, w, d, H, rng, false, false)


static func _wc(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	I.at_back(root, "toilet", rng.randf_range(-0.25, 0.25) * w, d, 25.0, 1.2, true)
	if not _wash(root, side, -d * 0.45, w, d):
		_wash(root, -side, -d * 0.45, w, d)
	I.on_wall(root, "towel_rail", -side, -d * 0.45, 1.35, w, d)
	I.on_wall(root, "embroidery", 0.0, 0.0, 1.75, w, d)
	words(root, ["Please jiggle\nthe handle.", "Employees must\nwash couches.", "If it's yellow,\ncall Dave."][rng.randi() % 3], side * -0.1, 2.3, w, d, Color("#3A4454"), 0.0013)
	I.on_wall(root, "hand_dryer", side, -d * 0.62, 1.15, w, d)
	if d > 3.0:
		# (a second one, behind a partition, for the long ones)
		var m := Art.flat(Color("#5E8C86"), 0.5)
		I._flat(root, Vector3(0.0, 1.12, -d + 1.55), Vector3(w * 0.52, 1.75, 0.04), m).position.x = -side * w * 0.24
		I.put(root, "wet_floor", 0.0, -1.3, rng.randf() * TAU, 2.0, true)
		I.at_side(root, "mop_bucket", -side, -1.8, w, 4.0, 1.2, true)
		I.corner(root, "trash_can", 9.0, rng, false)
	touches(root, w, d, H, rng, false)


static func _staff(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	I.back_row(root, [["kitchenette", 120.0], ["fridge", 60.0], ["vending_machine", 200.0]], w, d, 0.12)
	I.at_side(root, "lockers", -1.0, -d * 0.5, w, 120.0, 1.5, true)
	I.at_side(root, "couch", 1.0, -d * 0.5, w, 45.0, 1.5, true)
	if d >= 3.4 and w >= 2.6:
		I.table_for_two(root, 0.0, -d * 0.42, rng)
	I.corner(root, "water_cooler", 25.0, rng, false)
	I.corner(root, "plant", 7.0, rng, false)
	I.on_wall(root, "notice_board", 1.0, -d * 0.35, 1.7, w, d)
	I.on_wall(root, "wall_calendar", -1.0, -d * 0.3, 1.7, w, d)
	I.on_wall(root, "wall_clock", 0.0, 0.0, 2.35, w, d)
	I.on_wall(root, "hat_wall", -1.0, -0.8, 1.75, w, d)
	words(root, ["YOUR MOTHER\nDOESN'T WORK HERE.\n(She quit.)", "Whoever took my\nyoghurt: I KNOW.", "0 DAYS WITHOUT\nA MEETING"][rng.randi() % 3], 0.0, 1.95, w, d, Color("#8C2F39"), 0.0015)
	touches(root, w, d, H, rng, false)


static func _kitchen_pro(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var row: Array = [["cooker", 180.0], ["steel_sink", 60.0], ["fridge", 60.0], ["goods_shelf", 60.0], ["cooker", 180.0], ["fridge", 60.0]]
	if w < 4.4:
		row = [["cooker", 180.0], ["steel_sink", 60.0], ["fridge", 60.0]]
	I.back_row(root, row, w, d, 0.06)
	if d >= 3.2:
		I.put(root, "prep_table", 0.0, minf(-d + 2.15, -WALL - 1.1), 0.0, 60.0, true, Vector2.RIGHT, 1.4)
	if w >= 5.4 and d >= 3.2:
		I.put(root, "prep_table", w * 0.5 - 1.2, minf(-d + 2.15, -WALL - 1.1), 0.0, 60.0, true, Vector2.LEFT, 1.4)
	I.at_side(root, "drinks_fridge", -1.0, -1.2, w, 120.0, 1.4, true)
	I.at_side(root, "goods_shelf", 1.0, -1.2, w, 60.0, 1.4, true)
	I.corner(root, "trash_bags", 6.0, rng, false)
	I.on_wall(root, "extinguisher", 1.0, -1.0, 0.9, w, d)
	I.on_wall(root, "wall_clock", 0.0, 0.0, 2.55, w, d)
	if rng.randf() < 0.7:
		spot(root, "cook", rng.randf_range(-0.6, 0.6), -d + 1.25, 0.0)
	# pans on a rail over the table
	var steel := Art.flat(Color("#C6CDD5"), 0.28, 0.85)
	var zr := minf(-d + 2.15, -WALL - 1.1)
	I._flat(root, Vector3(0, H - 0.62, zr), Vector3(1.5, 0.025, 0.025), steel)
	for s in [-1.0, 1.0]:
		I._flat(root, Vector3(s * 0.7, H - 0.31, zr), Vector3(0.015, 0.62, 0.015), steel)
	for k in 5:
		var r := 0.1 + 0.02 * ((k * 3) % 4)
		var pan := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r * 0.86
		cm.height = 0.05
		cm.radial_segments = 20
		cm.rings = 1
		pan.mesh = cm
		pan.material_override = Art.flat([Color("#2C3038"), Color("#B87333"), Color("#C6CDD5")][k % 3], 0.35, 0.7)
		pan.position = Vector3(-0.56 + k * 0.28, H - 0.94, zr + 0.02)
		pan.rotation = Vector3(PI * 0.5, rng.randf_range(-0.2, 0.2), 0)
		root.add_child(pan)
		I._flat(root, Vector3(-0.56 + k * 0.28, H - 0.72, zr), Vector3(0.022, 0.24, 0.01), Art.flat(Color("#2C3038"), 0.5))
	touches(root, w, d, H, rng, false, false)


static func _stock(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var shelf := "goods_shelf"
	var row: Array = []
	for k in 6:
		row.append([shelf if k % 3 != 2 else "shop_shelf", 60.0])
	I.back_row(root, row, w, d, 0.06)
	for s in [-1.0, 1.0]:
		I.at_side(root, shelf, s, -d * 0.5, w, 60.0, 1.5, true)
	I.put(root, "pallet_boxes", rng.randf_range(-0.25, 0.25) * w, -d * 0.45, rng.randf_range(-0.2, 0.2), 40.0, true, Vector2.RIGHT, 1.2)
	I.put(root, "step_ladder", rng.randf_range(-0.3, 0.3) * w, -d + 1.3, rng.randf_range(-0.6, 0.6), 8.0, true, Vector2.RIGHT, 1.2)
	for m in ["parcels", "box", "box", "box"]:
		I.put(root, m, rng.randf_range(-0.42, 0.42) * w, -d * rng.randf_range(0.3, 0.65), rng.randf() * TAU, 5.0, true)
	I.corner(root, "trash_can", 9.0, rng, false)
	I.corner(root, "mop_bucket", 4.0, rng, false)
	I.on_wall(root, "fuse_box", 1.0, -0.9, 1.2, w, d)
	I.on_wall(root, "wall_calendar", -1.0, -0.9, 1.65, w, d)
	touches(root, w, d, H, rng, false, false)


static func _reception(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var firms := ["PIVOT & SONS", "SMALL ORANGE BOX LTD.", "LIFT, LIFT & DROP LLP", "MISC. HOLDINGS", "HEAVY INDUSTRIES\n(mostly couches)", "B2B2B SOLUTIONS", "THE FIRM"]
	var name: String = firms[rng.randi() % firms.size()]
	if not _again(root):
		var line := I._line(root, [["concierge_desk", 120.0]], w, func(deep: float) -> float: return -d + 1.15 + deep * 0.5, 0.0, PI)
		var desk: RigidBody3D = null if line.is_empty() else line[0]
		if desk == null:
			desk = I.at_side(root, "concierge_desk", 1.0, -d * 0.5, w, 120.0, 2.0, true)
		if desk != null:
			spot(root, "keeper", desk.position.x, desk.position.z - 0.7, PI, false)
		words(root, name, 0.0 if desk == null else desk.position.x, 2.35, w, d, Color("#33507A"), 0.0042)
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var couch := I.at_side(root, "couch", side, -d * 0.4, w, 45.0, 1.6)
	if couch != null:
		I.put(root, "coffee_table", couch.position.x - side * 1.0, couch.position.z, PI * 0.5, 14.0, true)
		rug(root, couch.position.x - side * 0.8, couch.position.z, 1.7, 2.3, Color("#5E7C9C"), Color("#E6EAF0"))
	I.at_side(root, "armchair", -side, -d * 0.4, w, 25.0, 1.4)
	I.at_side(root, "water_cooler", -side, -d * 0.7, w, 25.0, 1.6)
	I.at_side(root, "sideboard", -side, -d * 0.35, w, 45.0, 1.6, true)
	I.corner(root, "plant", 7.0, rng, false)
	I.corner(root, "plant", 7.0, rng)
	I.corner(root, "umbrella_stand", 5.0, rng, false)
	# three clocks, for three time zones
	for k in 3:
		if I.on_wall(root, "wall_clock", -side, -d * 0.35 - k * 0.75, 2.2, w, d) == null:
			break
	hang(root, ["painting", "painting", "photo_frames"], 2, w, d, rng, 1.7)
	if rng.randf() < 0.6:
		spot(root, "guest", side * -0.5, -d * 0.45, rng.randf_range(-0.6, 0.6))
	touches(root, w, d, H, rng, false)


static func _meeting(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var yaw := 0.0 if w >= d else PI * 0.5
	var t := I.put(root, "meeting_table", 0.0, -d * 0.52, yaw, 70.0, true, Vector2.DOWN, 0.8)
	if t == null:
		yaw = PI * 0.5 - yaw
		t = I.put(root, "meeting_table", 0.0, -d * 0.52, yaw, 70.0, true, Vector2.DOWN, 0.8)
	if t != null:
		var q := Basis(Vector3.UP, yaw)
		for s in [-1.0, 1.0]:
			for u in [-0.72, 0.0, 0.72]:
				var p := t.position + q * Vector3(u, 0, s * 1.02)
				I.put(root, "office_chair", p.x, p.z, yaw + (0.0 if s > 0.0 else PI) + rng.randf_range(-0.3, 0.3), 12.0, true)
	I.at_back(root, "whiteboard", 0.0, d, 20.0, 1.2, true)
	I.at_side(root, "sideboard", 1.0, -d * 0.5, w, 45.0, 1.2, true)
	I.on_wall(root, "tv_flat", 1.0, -d * 0.5, 1.6, w, d)
	words(root, ["AGENDA\n1. the last meeting\n2. the next meeting", "Q4: LIFT WITH\nTHE KNEES", "THIS COULD HAVE\nBEEN AN EMAIL"][rng.randi() % 3], -d * 0.5, 1.75, w, d, Color("#33507A"), 0.002, -1.0)
	I.corner(root, "plant", 7.0, rng, false)
	I.corner(root, "copier", 60.0, rng, false)
	touches(root, w, d, H, rng, false)


# ------------------------------------------------------------------ the landmarks

static func _foyer(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var line := I.back_row(root, [["popcorn", 60.0], ["shop_counter", 80.0], ["shop_counter", 80.0], ["drinks_fridge", 120.0], ["arcade", 70.0], ["arcade", 70.0], ["vending_machine", 200.0]]
		if w > 9.0 else [["shop_counter", 80.0], ["popcorn", 60.0], ["drinks_fridge", 120.0]], w, d, 0.15)
	for b in line:
		if b.get_meta("kind") == "shop_counter" and root.get_meta("spots", []).size() < 2:
			spot(root, "keeper", b.position.x, -d + 0.36, PI, false)
	words(root, "TICKETS  •  POPCORN  •  REGRETS", 0.0, minf(H - 0.6, 2.75), w, d, Color("#FFD23F"), 0.0036)
	for k in range(-1, 3):
		I.put(root, "rope_post", -0.9 + k * 1.2, -d * 0.5, 0.0, 10.0, true, Vector2.RIGHT, 1.0)
	for s in [-1.0, 1.0]:
		I.at_side(root, "arcade", s, -d * 0.45, w, 70.0, 1.2, true)
		_poster(root, s, -d * 0.7, w, d, rng)
	var x := -w * 0.5 + 0.9
	while x < w * 0.5 - 0.6:
		_poster(root, 0.0, x, w, d, rng)
		x += 1.35
	I.corner(root, "trash_can", 9.0, rng, false)
	I.corner(root, "plant", 7.0, rng, false)
	for k in 2 if w > 9.0 else 1:
		spot(root, "guest", rng.randf_range(-0.35, 0.35) * w, -d * 0.4, 0.0)
	I.on_wall(root, "exit_sign", 0.0, w * 0.4, 2.75, w, d)


const FILMS := [["THE COUCH 3", "PIVOT HARDER", "#E2572C", "#FFE9B0"], ["DIAL M FOR", "MOVERS", "#1F4E79", "#F4D35E"], ["LAMP FICTION", "it's a lamp", "#F2B632", "#7A1F2B"],
	["CITIZEN CRANE", "\"Rosebox\"", "#2E3A46", "#D9E2EA"], ["12 ANGRY", "NEIGHBOURS", "#8E2F2F", "#F6E7C8"], ["ALIEN", "it's a landlord", "#0F2B2B", "#7CF29A"],
	["GONE WITH THE", "HANDTRUCK", "#C4572E", "#FFEFD0"], ["JAWS OF LIFE", "you'll need a bigger van", "#1C6E8C", "#FFFFFF"]]

## A film poster in a gold frame, lit from behind.
static func _poster(root: Node3D, side: float, at: float, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var hung: Array = root.get_meta("hung", [])
	var which := 0 if side == 0.0 else -1 if side < 0.0 else 1
	for h in root.get_meta("holes_in", []) + hung:
		if h[0] == which and at + 0.45 > h[1] and at - 0.45 < h[2] and h[3] < 2.3 and h[4] > 1.0:
			return
	if side != 0.0 and root.get_meta("open_l" if side < 0.0 else "open_r", false):
		return
	hung.append([which, at - 0.42, at + 0.42, 1.0, 2.25])
	root.set_meta("hung", hung)
	var f: Array = FILMS[rng.randi() % FILMS.size()]
	var p := Node3D.new()
	p.transform = _by(which, at, 0.0, w, d) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.62, 0))
	root.add_child(p)
	var gold := Art.flat(Color("#D9B44A"), 0.35, 0.8)
	I._flat(p, Vector3(0, 0, 0.025), Vector3(0.84, 1.24, 0.05), gold)
	I._flat(p, Vector3(0, 0, 0.045), Vector3(0.74, 1.14, 0.03), Art.lamp(Color(f[2]), 0.55, Color(f[2])))
	I._flat(p, Vector3(0, -0.16, 0.062), Vector3(0.5, 0.28, 0.01), Art.lamp(Color(f[3]), 0.5, Color(f[3])))
	I._flat(p, Vector3(0, -0.26, 0.068), Vector3(0.6, 0.12, 0.01), Art.lamp(Color(f[3]), 0.5, Color(f[3])))
	for e in [[f[0], 0.4, 0.00115], [f[1], 0.24, 0.001]]:
		var l := Art.label(p, Vector3(0, e[1], 0.066), e[0], 72, Color(f[3]), false)
		l.pixel_size = e[2]
		l.outline_size = 0
		l.width = 600.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.visibility_range_end = 20.0


static func _corridor(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var row: Array = []
	for k in 4:
		row.append(["lockers", 120.0])
	if not _again(root):
		row[1] = ["display_case", 90.0]
	var line := I.back_row(root, row, w, d, 0.05)
	for b in line:
		if b.get_meta("kind") == "display_case":
			I.on_top(b, "trophy", Vector3(-0.35, 1.36, 0.0), 0.2)
			I.on_top(b, "trophy", Vector3(0.3, 1.36, 0.0), -0.3)
	for s in [-1.0, 1.0]:
		I.on_wall(root, "notice_board", s, -d * 0.55, 1.6, w, d)
	I.on_wall(root, "wall_clock", 0.0, rng.randf_range(-0.3, 0.3) * w, 2.65, w, d)
	I.on_wall(root, "extinguisher", 0.0, rng.randf_range(-0.4, 0.4) * w, 0.9, w, d)
	# a stripe along the floor to keep right of
	I._flat(root, Vector3(0, 0.038, -d * 0.45), Vector3(w, 0.006, 0.09), Art.flat(Color("#F2B632"), 0.6))
	words(root, ["NO RUNNING.\nNO PIANOS.", "TODAY'S LESSON:\nLEVERAGE", "GO, FIGHTING\nHERMIT CRABS!"][rng.randi() % 3], rng.randf_range(-0.2, 0.2) * w, 2.5, w, d, Color("#33507A"), 0.0026)
	spot(root, "guest", rng.randf_range(-0.3, 0.3) * w, -d * 0.45, rng.randf() * TAU)


static func _canteen(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	if not _again(root):
		var line := I.across(root, [["shop_counter", 80.0], ["display_case", 90.0]], w, -d + 1.5, 0.05)
		if not line.is_empty():
			spot(root, "keeper", (line[0] as Node3D).position.x, -d + 0.8, PI)
		I.back_row(root, [["cooker", 180.0], ["fridge", 60.0], ["steel_sink", 60.0]], w, d, 0.1)
		I.on_wall(root, "menu_food", 1.0, -d + 1.8, 1.6, w, d)
	var z := -d + 3.3
	while z < -WALL - 0.9:
		I.across(root, [["canteen_table", 45.0], ["canteen_table", 45.0], ["canteen_table", 45.0]], w, z, 0.55)
		z += 1.75
	I.corner(root, "trash_can", 9.0, rng, false)
	I.on_wall(root, "wall_clock", -1.0, -d * 0.5, 2.3, w, d)
	spot(root, "guest", rng.randf_range(-1.0, 1.0), -d + 2.3, PI)


static func _firebay(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var paint := Art.flat(Color("#F4C430"), 0.6)
	for h in root.get_meta("holes_in", []):
		var gate := (float(h[1]) + float(h[2])) * 0.5
		if h[0] != 2 or h[2] - h[1] < 2.4 or absf(gate) > w * 0.5:
			continue
		for s in [-1.0, 1.0]:
			I._flat(root, Vector3(gate + s * 1.75, 0.04, (-WALL - d) * 0.5 + 0.3), Vector3(0.12, 0.006, d - WALL - 1.4), paint)
		I._car(root, Vector3(gate, 0.0, -d * 0.5 + 0.1), PI, rng, "truck_fire")
	for s in [-1.0, 1.0]:
		I.at_side(root, "turnout_rack", s, -d * 0.55, w, 60.0, 2.4, true)
		I.on_wall(root, "hose_reel", s, -1.6, 1.5, w, d)
	I.back_row(root, [["lockers", 120.0], ["tool_chest", 120.0], ["lockers", 120.0]], w, d, 0.2)
	if not _again(root):
		# the pole
		var brass := Art.flat(Color("#D9B44A"), 0.2, 0.9)
		var at = I._claim(root, w * 0.5 - 0.7, -d + 1.1, Vector2(0.32, 0.32), false, Vector2.LEFT, 1.5)
		if at != null:
			var pole := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.045
			cm.bottom_radius = 0.045
			cm.height = H - 0.03
			cm.radial_segments = 18
			pole.mesh = cm
			pole.material_override = brass
			pole.position = Vector3(at.x, H * 0.5, at.y)
			root.add_child(pole)
			var hole := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.42
			tm.outer_radius = 0.5
			tm.rings = 28
			tm.ring_segments = 8
			hole.mesh = tm
			hole.material_override = brass
			hole.position = Vector3(at.x, H - 0.02, at.y)
			root.add_child(hole)
			var dark := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = 0.43
			dm.bottom_radius = 0.43
			dm.height = 0.012
			dm.radial_segments = 28
			dark.mesh = dm
			dark.material_override = Art.flat(Color("#14161B"), 1.0)
			dark.position = Vector3(at.x, H - 0.004, at.y)
			root.add_child(dark)
			I._flat(root, Vector3(at.x, 0.05, at.y), Vector3(0.8, 0.03, 0.8), Art.flat(Color("#C0392B"), 0.95))
	spot(root, "guest", w * 0.5 - 1.0, -1.6, rng.randf_range(-0.6, 0.6))


static func _crew(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	I.back_row(root, [["bunk", 60.0], ["bunk", 60.0], ["lockers", 120.0], ["bunk", 60.0]], w, d, 0.25)
	I.at_side(root, "kitchenette", -1.0, -d * 0.45, w, 120.0, 1.4, true)
	I.at_side(root, "couch", 1.0, -d * 0.45, w, 45.0, 1.4, true)
	_dine(root, 0.0, -WALL - 1.0, rng)
	I.on_wall(root, "tv_flat", -1.0, -d * 0.4, 1.7, w, d)
	I.on_wall(root, "wall_clock", 0.0, 0.0, 2.6, w, d)
	I.corner(root, "plant", 7.0, rng, false)
	touches(root, w, d, H, rng, false)


static func _porch(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	rug(root, 0.0, (-WALL - d) * 0.5, 1.2, d - WALL - 0.2, Color("#8C2F39"), Color("#D9B44A"))
	I.on_wall(root, "notice_board", -1.0, -d * 0.5, 1.6, w, d)
	I.at_side(root, "umbrella_stand", 1.0, -d * 0.4, w, 5.0, 0.8, true)
	I.at_side(root, "side_table_phone", -1.0, -d * 0.6, w, 8.0, 0.8, true)
	for s in [-1.0, 1.0]:
		I.on_wall(root, "wall_sconce", s, -d * 0.7, 1.9, w, d)


static func _clockroom(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	I.put(root, "gears", 0.0, -d * 0.55, PI, 260.0, true, Vector2.DOWN, 0.6)
	I.back_row(root, [["grandfather_clock", 40.0], ["tool_chest", 120.0], ["grandfather_clock", 40.0]], w, d, 0.3)
	for s in [-1.0, 1.0]:
		for k in 3:
			I.on_wall(root, ["wall_clock", "cuckoo_clock"][k % 2], s, -d * (0.3 + 0.22 * k), 1.9, w, d)
	I.at_side(root, "step_ladder", 1.0, -d * 0.4, w, 8.0, 1.2, true)
	I.at_side(root, "armchair", -1.0, -d * 0.4, w, 25.0, 1.2, true)
	words(root, "IT IS ALWAYS\n4:59 SOMEWHERE", 0.0, 2.55, w, d, Color("#7A4B2C"), 0.0024)


static func _museum(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	# the old bones in the middle of the back, everything else round them
	var dino := I.put(root, "dino", 0.0, -d + 1.7, PI, 300.0, true, Vector2.RIGHT, 1.0) if H > 2.7 else null
	if dino != null:
		for x in [-2.0, -0.7, 0.7, 2.0]:
			I.put(root, "rope_post", dino.position.x + x, dino.position.z + 1.2, 0.0, 10.0, true)
	words(root, "HALL OF VERY OLD MOVES", 0.0, H - 0.42, w, d, Color("#F4E3BE"), 0.0042)
	I.back_row(root, [["armor", 60.0], ["bust", 40.0], ["armor", 60.0], ["bust", 40.0]], w, d, 0.6)
	for s in [-1.0, 1.0]:
		var z := -WALL - 1.2
		var k := 0
		while z > -d + 1.0:
			I.at_side(root, ["exhibit", "bust", "armor"][(k + int(s > 0.0)) % 3], s, z, w, 60.0, 0.6, true)
			I.on_wall(root, "painting", s, z - 0.7, 1.75, w, d)
			z -= 1.7
			k += 1
	var x := -w * 0.5 + 2.7
	while x < w * 0.5 - 2.4:
		I.put(root, "exhibit", x, -d * 0.36, 0.0, 60.0, true, Vector2.RIGHT, 0.6)
		I.put(root, "bench", x + 1.2, -d * 0.52, 0.0, 30.0, true, Vector2.RIGHT, 0.6)
		x += 2.6
	rug(root, 0.0, (-WALL - d) * 0.5 + 0.9, 1.5, d - 4.0, Color("#8C2F39"), Color("#D9B44A"))
	spot(root, "guest", rng.randf_range(-0.2, 0.2) * w, -d * 0.6, 0.0)
	spot(root, "guest", rng.randf_range(-0.4, 0.4) * w, -d * 0.3, rng.randf() * TAU)
	spot(root, "guest", w * 0.3, -d * 0.45, -PI * 0.5)


static func _library(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var wall: Array = []
	for k in int(w / 0.9):
		wall.append(["bookshelf", 30.0])
	I.back_row(root, wall, w, d, 0.03)
	for s in [-1.0, 1.0]:
		var z := -d + 1.5
		while z < -WALL - 1.0:
			I.at_side(root, "bookshelf", s, z, w, 30.0, 0.0, true)
			z += 1.06
	# rows of shelves back to back, with aisles between
	var n := maxi(1, int((w - 2.6) / 2.2))
	var z2 := -d + 1.95
	while z2 < -d * 0.52:
		for yaw in [PI, 0.0]:
			var row: Array = []
			for k in n * 2:
				row.append(["bookshelf", 30.0])
			I.across(root, row, w - 2.4, z2 + (0.18 if yaw == PI else -0.18), 0.03, yaw)
		z2 += 1.75
	var desk := I.put(root, "concierge_desk", w * 0.5 - 1.9, -WALL - 1.7, PI, 120.0, true, Vector2.LEFT, 2.0)
	if desk != null:
		spot(root, "keeper", desk.position.x, desk.position.z - 0.75, PI, false)
	words(root, "SILENCE. (we mean it, Dave)", 0.0, H - 0.45, w, d, Color("#7A4B2C"), 0.0034)
	I.put(root, "book_trolley", rng.randf_range(-0.8, 0.8), -d * 0.45, 0.3, 15.0, true, Vector2.RIGHT, 1.0)
	for k in maxi(1, int(w / 4.0)):
		var x := -w * 0.5 + 2.0 + k * 3.0
		if x > w * 0.5 - 3.4 and k > 0:
			break
		rug(root, x, -WALL - 1.75, 2.5, 2.2, Color("#2F5D50"), Color("#D9B44A"))
		_dine_books(root, x, -WALL - 1.75, rng)
	I.corner(root, "armchair", 25.0, rng, false)
	I.corner(root, "lamp", 4.0, rng, false)
	I.corner(root, "globe", 5.0, rng, false)
	for k in 3:
		spot(root, "guest", rng.randf_range(-0.38, 0.38) * w, -d * rng.randf_range(0.3, 0.6), PI * rng.randf_range(0.8, 1.2))


## A reading table: a green lamp, open books, chairs round it.
static func _dine_books(root: Node3D, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var t := I.block(root, Vector3(1.7, 0.75, 0.8), x, z, 0.0, Art.inside("wood", 1.4, Color(0.62, 0.44, 0.32)), 40.0)
	if t == null:
		return
	I.on_top(t, "lamp", Vector3(0, 0.75, 0), 0.0).scale = Vector3.ONE * 0.34
	for s in [-1.0, 1.0]:
		for u in [-0.45, 0.45]:
			I.put(root, "dining_chair", t.position.x + u, t.position.z + s * 0.66, 0.0 if s > 0.0 else PI, 5.0, true)


static func _bank(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var row: Array = []
	for k in maxi(2, int((w - 1.6) / 1.62)):
		row.append(["counter_glass", 120.0])
	var line := I.across(root, row, w, -d + 2.1, 0.02)
	for k in line.size():
		if k % 2 == 0:
			spot(root, "keeper", (line[k] as Node3D).position.x + 0.42, -d + 1.5, PI, false)
	I.on_wall(root, "vault_door", 0.0, 0.0, 0.05, w, d)
	words(root, "FIRST BANK OF PIVOT", 0.0, H - 0.42, w, d, Color("#8A6A22"), 0.0044)
	I.back_row(root, [["filing_cabinet", 60.0], ["filing_cabinet", 60.0], ["filing_cabinet", 60.0], ["sideboard", 45.0]], w, d, 0.1)
	rug(root, 0.0, -d + 4.0, minf(w - 3.0, 7.0), 1.6, Color("#2F5D50"), Color("#D9B44A"))
	for k in range(-2, 3):
		I.put(root, "rope_post", k * 1.25, -d + 3.4, 0.0, 10.0, true)
	for k in 3:
		I.at_side(root, "atm", 1.0, -WALL - 1.0 - k * 0.95, w, 200.0, 0.6, true)
	I.at_side(root, "couch", -1.0, -WALL - 1.6, w, 45.0, 1.4, true)
	I.at_side(root, "couch", -1.0, -WALL - 3.8, w, 45.0, 1.4, true)
	I.at_side(root, "writing_desk", -1.0, -d * 0.6, w, 35.0, 1.4, true)
	for x in [-w * 0.25, w * 0.25]:
		_pillar(root, x, -d * 0.52, H)
	I.corner(root, "plant", 7.0, rng, false)
	I.corner(root, "plant", 7.0, rng, false)
	hang(root, ["painting", "painting", "painting"], 3, w, d, rng, 1.75)
	for k in 3:
		spot(root, "guest", rng.randf_range(-0.3, 0.3) * w, -d + 3.0 + k * 1.1, 0.0)


static func _cityhall(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	var line := I.back_row(root, [["flag_stand", 8.0], ["concierge_desk", 120.0], ["concierge_desk", 120.0], ["flag_stand", 8.0]] if w > 9.0
		else [["flag_stand", 8.0], ["concierge_desk", 120.0], ["flag_stand", 8.0]], w, d + 0.0, 0.4)
	for b in line:
		if b.get_meta("kind") == "concierge_desk":
			b.position.z += 0.9
			spot(root, "keeper", b.position.x, b.position.z - 0.7, PI, false)
	words(root, "NOW SERVING: 3      YOUR NUMBER: 407", 0.0, H - 0.42, w, d, Color("#8C2F39"), 0.0042)
	var z := -d + 3.4
	while z < -WALL - 0.9:
		pairs(root, "bench", 30.0, w, z, 0.95, 0.35)
		z += 1.4
	rug(root, 0.0, (-WALL - d) * 0.5, 1.6, d - 1.6, Color("#33507A"), Color("#D9B44A"))
	for s in [-1.0, 1.0]:
		I.at_side(root, "bust", s, -d * 0.6, w, 40.0, 1.4, true)
		I.at_side(root, "filing_cabinet", s, -d + 0.8, w, 60.0, 0.9, true)
		for k in [0.3, 0.6, 0.8]:
			I.on_wall(root, "painting", s, -d * k, 1.8, w, d)
	for x in [-w * 0.27, w * 0.27]:
		_pillar(root, x, -d * 0.4, H)
	I.corner(root, "plant", 7.0, rng, false)
	I.corner(root, "water_cooler", 25.0, rng, false)
	for k in 3:
		spot(root, "guest", rng.randf_range(-0.35, 0.35) * w, -d + 2.4 + k * 1.3, 0.0)


## A row of things facing the back, as many as fit either side of an aisle `aisle` metres to each side.
static func pairs(root: Node3D, model: String, mass: float, w: float, z: float, aisle: float, gap: float) -> void:
	var fw: float = I.foot(model, 0.0).x
	for s in [-1.0, 1.0]:
		var x: float = aisle + fw * 0.5
		while x + fw * 0.5 < w * 0.5 - I.SIDE:
			I.put(root, model, s * x, z, 0.0, mass, true)
			x += fw + gap


## A column holding the ceiling up (it only looks like it).
static func _pillar(root: Node3D, x: float, z: float, H: float) -> void:
	if I._claim(root, x, z, Vector2(0.3, 0.3)) == null:
		return
	var m := Art.inside("marble", 2.4, Color("#FFFFFF"))
	var gold := Art.flat(Color("#D9B44A"), 0.35, 0.8)
	for e in [[0.2, 0.2, H * 0.5, H, m], [0.27, 0.27, 0.12, 0.22, m], [0.27, 0.27, H - 0.11, 0.22, m], [0.225, 0.225, 0.27, 0.05, gold], [0.225, 0.225, H - 0.27, 0.05, gold]]:
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = e[0]
		cm.bottom_radius = e[1]
		cm.height = e[3]
		cm.radial_segments = 24
		cm.rings = 1
		c.mesh = cm
		c.material_override = e[4]
		c.position = Vector3(x, e[2], z)
		root.add_child(c)
	var b := StaticBody3D.new()
	Art.shape_box(b, Vector3(x, H * 0.5, z), Vector3(0.34, H, 0.34))
	root.add_child(b)


static func _diner(root: Node3D, w: float, d: float, H: float, rng: RandomNumberGenerator) -> void:
	# the counter with its stools, the grill behind it
	var zc := -d + 1.75
	if d >= 4.2:
		I.back_row(root, [["cooker", 180.0], ["drinks_fridge", 120.0], ["steel_sink", 60.0], ["bread_shelf", 40.0]], w, d, 0.08)
		var line := I.across(root, [["shop_counter", 80.0], ["shop_counter", 80.0], ["shop_counter", 80.0]], w, zc, 0.0)
		if not line.is_empty():
			I.on_top(line[0], "coffee_machine", Vector3(-0.6, 1.0, 0.04), PI)
			I.on_top(line[line.size() - 1], "cake", Vector3(0.5, 1.0, 0.02), rng.randf() * TAU)
			spot(root, "keeper", (line[0] as Node3D).position.x, zc - 0.62, PI, false)
			for b in line:
				for u in [-0.62, 0.0, 0.62]:
					I.put(root, "stool", b.position.x + u, zc + 0.68, rng.randf() * TAU, 8.0, true)
	# booths along the windows
	var n := int((w - 0.3) / 2.2)
	for k in n:
		I.put(root, "booth", -(n - 1) * 1.1 + k * 2.2, -WALL - 0.75, 0.0, 90.0, true)
	if not _again(root):
		I.at_side(root, "jukebox", 1.0, -d * 0.5, w, 90.0, 1.4, true)
		I.on_wall(root, "menu_food", 0.0, w * 0.2, 1.95, w, d)
		words(root, "EAT HERE. LIFT LATER.", -w * 0.2, 2.5, w, d, Color("#D8453F"), 0.0036)
	I.at_side(root, "vending_machine", -1.0, -d * 0.5, w, 200.0, 1.4, true)
	if d > 6.0:
		var z0 := (zc + 0.68 - WALL - 0.75) * 0.5 - 0.1
		for x in [-w * 0.27, w * 0.27]:
			_dine(root, x, z0, rng, 0.0)
	I.on_wall(root, "wall_clock", 1.0, -d * 0.4, 2.2, w, d)
	I.deco(root, "ceiling_fan", Vector3(0, H, -d * 0.5), 0.0)
	spot(root, "sit", rng.randf_range(-1.0, 1.0), zc + 0.7, 0.0, false)
	spot(root, "guest", w * 0.25, -d * 0.5, 0.0)
