## CRATE ISLAND'S DOCKS: what stands on all that concrete round the town. In the north-west Box Town, where people live in
## containers; between it and the station the terminal with its gantry crane; south of the line the Biggest Crate in
## the World, and THE CLAW: stand on an arrow and it runs that way, stand on DROP and it comes down. It takes what's under it
## (picks.gd), and that includes movers. In the east the Forklift Academy. The models: tools/make_crates.py.
##
## The Claw is run by the host, who looks at who stands on what; the others hear of every change ("claw") and work out the
## rest by the clock.
extends Node

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Picks = preload("res://scripts/picks.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")

const CLAW := Vector3(605.0, 0.0, 150.0)     # the middle of the Claw's front; it faces north, to the station (yaw 0)
const HALF := 5.7                            # m: how far the claw runs either way (x), in its own frame
const BACK := 8.2                            # m: and how far in (z)
const RAIL := 8.75                           # m: how high the bridge runs
const UP := 7.0                              # m: where the claw hangs when it's up
const PAD := 0.80                            # m: half as wide as an arrow is
const RUN := 1.9                             # m/s: along the rails
const FALL := 2.6                            # m/s: down
const RISE := 1.7                            # m/s: up
const SHUT := 0.55                           # s: for the fingers to close
const HOME := Vector2(5.2, 1.7)              # over the chute, in its own frame (x; z = into the pit)
const HOLDS := 0.62                          # how often it does hold on to it all the way
const PRIZES := ["teddy", "gnome", "toilet", "couch", "guitar", "crt_tv", "lamp", "flamingo", "armchair", "washing_machine", "jukebox", "globe", "suitcase", "vase", "bust", "arcade",
	"microwave", "disco_ball", "lava_lamp", "wardrobe", "teddy", "trophy", "office_chair", "harp", "bathtub", "gnome", "aquarium", "piano", "dino", "knitting_basket"]

enum { IDLE, DROP, CLOSE, LIFT, CARRY, OPEN }

var world: Node = null
var xf := Transform3D()                      # the Claw's own frame: x along its front, y up, z into the pit
var pads := {}                               # name -> where it is
var tower: Array = []                        # its posts and rails in the book of what breaks
var state := IDLE
var at := HOME                               # where the trolley is
var go := Vector2.ZERO                       # which way it's being sent
var since := 0.0                             # since when it's been doing what it does
var low := 1.2                               # how far down it goes this time
var got := -1                                # the thing it holds (world.items), -1: nothing
var who := 0                                 # the mover it holds
var slips := -1.0                            # host: when it'll let go of it too soon (-1: it won't)
var from := Vector2.ZERO                     # where it was when it set off for the chute
var _bridge: Node3D
var _trolley: Node3D
var _head: Node3D
var _rope: MeshInstance3D
var _fingers: Array = []
var _lit := {}
var _grip := 0.0
var _hang := Transform3D()                   # how the thing hangs in the claw
var _sway := Vector2.ZERO
var _sway_v := Vector2.ZERO
var _tick := 0.0
var _hum := 0.0
var _said := -99.0
var _stuck := {}                             # host: thing -> how long it has been on the slide


# ------------------------------------------------------------------ putting it all there

static func build(c: Dictionary) -> void:
	if not Arch.has("cr_claw"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var me := (load("res://scripts/crates.gd") as GDScript).new() as Node
	me.name = "Crates"
	(c["root"] as Node).add_child(me)
	c["crates"] = me
	_box_town(c, rng)
	_terminal(c, rng)
	_big_crate(c, rng)
	me._claw(c, rng)
	_quay(c, rng)
	_academy(c, rng)
	_toll(c)


## A model with whoever and whatever belongs to it.
static func _put(c: Dictionary, name: String, x: float, z: float, yaw: float, rng: RandomNumberGenerator, how := {}) -> Dictionary:
	var it := Arch.put(c, name, Vector3(x, 0, z), yaw, how)
	Sites.fill(c, it["spots"], Vector3(x, 0, z), 26.0, rng)
	return it


## Painted lines: a box round `r`, or a bar.
static func _box(c: Dictionary, r: Rect2, m: Material, w := 0.14, y := 0.012) -> void:
	for e: Rect2 in [Rect2(r.position, Vector2(r.size.x, w)), Rect2(r.position.x, r.end.y - w, r.size.x, w), Rect2(r.position.x, r.position.y + w, w, r.size.y - 2.0 * w), Rect2(r.end.x - w, r.position.y + w, w, r.size.y - 2.0 * w)]:
		City._flat(c, e, y, m)


static func _loose(c: Dictionary, things: Array) -> void:
	for t: Array in things:
		Precinct._put(c, t[0], Vector3(t[1], 0.01, t[2]), float(t[3]), t[4])


## North-west: a square, and round it what people have made of their boxes.
static func _box_town(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var stone: Material = Art.surface("cobble", 2.4, Color(1.05, 1.0, 0.94))
	City._flat(c, Rect2(598.0, 0.0, 40.0, 24.0), 0.014, stone)
	City._flat(c, Rect2(638.0, 9.0, 16.6, 6.0), 0.014, stone)
	_put(c, "cr_arch", 646.0, 12.0, -PI / 2, rng)
	_put(c, "cr_hotel", 620.0, -4.6, PI, rng)
	_put(c, "cr_home_b", 599.4, 6.0, -PI / 2, rng)
	_put(c, "cr_home_a", 599.4, 19.0, -PI / 2, rng)
	_put(c, "cr_stage", 632.6, 24.4, 0.55, rng)
	_put(c, "cr_food_a", 610.6, 27.4, 0.0, rng)
	_put(c, "cr_food_b", 619.4, 27.4, 0.0, rng)
	for e: Array in [[606.0, 3.8, &"lime_b"], [634.4, 4.2, &"apple_a"], [606.4, 21.6, &"birch_b"], [636.6, 14.0, &"apple_a"], [625.4, 21.8, &"lime_b"], [613.2, 12.0, &"lime_b"]]:
		Arch.put(c, "cr_planter", Vector3(e[0], 0, e[1]), rng.randf_range(-0.2, 0.2))
		c["planted"].append([e[2], Vector3(e[0], 0.72, e[1]), rng.randf() * TAU, rng.randf_range(0.42, 0.52), Color(1.0, 1.0, 0.95)])
	for z: float in [7.6, 16.6]:
		for x: float in [606.0, 618.0, 630.0]:
			Arch.put(c, "fm_lights", Vector3(x, 0, z), 0.0, {"far": 150.0})
	var crowd: Dictionary = Airport._crowd(c, Vector3(618.0, 0, 12.0), 30.0)
	for e: Array in [[610.0, 19.8, 0.0], [616.8, 19.2, 0.4], [621.6, 15.6, 0.0], [609.4, 12.6, 0.0], [628.8, 12.4, 0.2]]:
		var p := Vector3(e[0], 0, e[1])
		var side := Basis(Vector3.UP, e[2])
		Precinct._put(c, "cafe_table", p, e[2], 12.0)
		for s: float in [-1.0, 1.0]:
			var q := p + side * Vector3(0, 0, s * 1.05)
			Precinct._put(c, "cafe_chair", q, float(e[2]) + (PI if s < 0.0 else 0.0), 5.0)
			if rng.randf() < 0.7:
				Airport._who(c, crowd, ["ped_office", "ped_courier", "ped_student", "ped_lady", "ped_worker", "ped_barista", "ped_granny", "ped_punk"][rng.randi() % 8], q, float(e[2]) + (PI if s < 0.0 else 0.0), ["eat", "sip", "phone", "coffee"][rng.randi() % 4] if s < 0.0 else "eat", rng, 0.46)
	for e: Array in [["ped_kid", 629.6, 18.6, 0.6 + PI, "cheer"], ["ped_parent", 628.2, 18.0, 0.55 + PI, "film"], ["ped_skater", 631.6, 17.4, 0.3 + PI, "cheer"], ["ped_hair", 626.8, 19.4, 0.8 + PI, "clasp"], ["ped_courier", 610.8, 23.0, PI, "akimbo"], ["ped_jogger", 619.8, 23.2, PI, "phone2"],
			["ped_mime", 622.6, 8.4, 0.0, "guard"], ["ped_mayor", 640.4, 11.2, PI / 2, "point"]]:
		Airport._who(c, crowd, e[0], Vector3(e[1], 0, e[2]), e[3], e[4], rng)
	_loose(c, [["bench", 614.4, 3.0, 0.0, 26.0], ["bench", 625.8, 3.0, 0.0, 26.0], ["trash_can", 606.2, 24.4, 0.0, 9.0], ["trash_can", 624.0, 25.0, 0.0, 9.0], ["parcels", 636.0, 8.2, 0.3, 18.0], ["parcels", 637.2, 7.0, -0.4, 18.0], ["mailbox_blue", 638.6, 17.4, -PI / 2, 40.0],
		["bbq", 604.6, 14.6, PI / 2, 22.0], ["mattress", 592.2, 14.0, 0.4, 14.0], ["washing_machine", 594.6, 10.6, 0.5, 55.0]])


## Between Box Town and the line: rows of boxes nobody lives in (bar one), and what moves them about.
static func _terminal(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var yellow := Art.flat(Color("#E9B93A"), 0.75)
	var white := Art.flat(Color("#E9E6DC"), 0.8)
	var tar: Material = Art.surface("asphalt", 6.0, Color(1.0, 1.0, 1.0))
	City._flat(c, Rect2(630.0, 41.0, 11.0, 50.0), 0.013, tar)
	City._flat(c, Rect2(641.0, 60.0, 13.6, 9.0), 0.013, tar)
	for i in 8:
		City._flat(c, Rect2(635.35, 43.0 + i * 6.2, 0.18, 3.2), 0.017, white)
	_put(c, "cr_gate", 647.5, 64.5, -PI / 2, rng)
	# four rows under the crane, and what's left of a fifth
	var gone := [Vector2i(1, 2), Vector2i(3, 4)]
	var cols: Array = load("res://scripts/islands.gd").CONTAINER_COLS
	for row in 4:
		for bay in 6:
			var p := Vector3(608.0 + row * 3.6, 0, 45.6 + bay * 7.4)
			_box(c, Rect2(p.x - 1.45, p.z - 3.3, 2.9, 6.6), white, 0.1)
			if gone.has(Vector2i(row, bay)) or row == 3 and bay == 1:
				continue
			for s in 1 + (rng.randi() % 3 if row != 1 else 1 + rng.randi() % 2):
				_islands()._container(c, Vector3(p.x, 1.3 + s * 2.62, p.z), cols[rng.randi() % cols.size()], true, rng)
	_box(c, Rect2(603.2, 40.6, 24.2, 50.2), yellow, 0.2)
	_put(c, "cr_rtg", 613.4, 67.6, 0.0, rng)
	_put(c, "cr_den", 618.8, 53.0, PI / 2, rng)
	_put(c, "cr_reach", 634.6, 83.0, 0.35, rng)
	for bay in 5:
		for s in 1 + rng.randi() % 3:
			_islands()._container(c, Vector3(591.6, 1.3 + s * 2.62, 44.0 + bay * 7.6), cols[rng.randi() % cols.size()], true, rng)
	for e: Array in [[598.6, 41.6], [598.6, 90.4], [643.4, 90.4], [644.6, 42.4]]:
		Arch.put(c, "cr_mast", Vector3(e[0], 0, e[1]), 0.0)
	for e: Array in [["truck_box", "#E4E0D6", 632.8, 52.0, 0.0], ["truck_box", "#2E8C86", 638.2, 74.0, PI], ["forklift", "#F2B21C", 600.8, 60.0, 0.4], ["car_van", "#D8433B", 650.0, 82.0, 0.0], ["car_wagon", "#6FB7B0", 650.0, 86.0, 0.1]]:
		Sites._car(c, e[0], e[1], e[2], e[3], e[4])
	var crowd: Dictionary = Airport._crowd(c, Vector3(622.0, 0, 66.0), 34.0)
	for e: Array in [["ped_worker", 611.0, 64.2, PI, "point"], ["ped_worker", 612.6, 63.6, 2.6, "akimbo"], ["ped_mechanic", 601.6, 57.6, 0.2, "clipboard"], ["ped_driver", 630.6, 47.0, PI / 2, "coffee"], ["ped_guard", 643.8, 67.4, -PI / 2, "guard"], ["ped_worker", 628.4, 80.4, -1.2, "wave"]]:
		Airport._who(c, crowd, e[0], Vector3(e[1], 0, e[2]), e[3], e[4], rng)
	for i in 7:
		_loose(c, [["cone", 628.8, 42.0 + i * 1.7, 0.0, 3.0]])
	for e: Array in [[624.2, 86.0, 0.1], [626.0, 87.6, 1.5], [596.2, 80.0, 0.0], [596.4, 77.6, 0.2]]:
		City._prop(c, "pallet_boxes", Vector3(e[0], 0, e[1]), e[2], Vector3(1.2, 1.0, 1.0), 130.0)


static func _islands() -> GDScript:
	return load("res://scripts/islands.gd") as GDScript


## South of the line: people come from all over the archipelago to see it. They come back a little confused.
static func _big_crate(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var slab: Material = Art.surface("paving", 2.4, Color(1.02, 0.98, 0.92))
	City._flat(c, Rect2(624.0, 128.0, 30.6, 22.0), 0.014, slab)
	_put(c, "cr_big", 638.0, 163.4, 0.0, rng)
	_put(c, "cr_gift", 624.6, 141.0, -PI / 2 - 0.25, rng)
	var crowd: Dictionary = Airport._crowd(c, Vector3(638.0, 0, 146.0), 26.0)
	# the queue, which has its own ropes
	for i in 5:
		_loose(c, [["rope_post", 632.6 - (i % 2) * 0.1, 153.4 - i * 2.2, PI / 2, 9.0], ["rope_post", 634.6, 153.4 - i * 2.2, PI / 2, 9.0]])
	for e: Array in [["ped_tourist", 633.5, 153.0, PI, "bag"], ["ped_granny", 633.7, 151.2, PI, "cane"], ["ped_business", 633.5, 149.6, PI, "phone"], ["ped_nun", 633.7, 148.0, PI, "clasp"], ["ped_beach", 633.5, 146.6, PI, "akimbo"], ["ped_farmer", 633.6, 145.2, PI, "cross"],
			["ped_mayor", 643.2, 146.4, 2.6, "film"], ["ped_teacher", 645.6, 143.2, 2.4, "point"], ["ped_girl", 646.6, 142.6, 2.6, "cheer"], ["ped_kid", 644.8, 142.2, 2.9, "stand"], ["ped_courier", 629.0, 131.6, 1.2, "carry"]]:
		Airport._who(c, crowd, e[0], Vector3(e[1], 0, e[2]), e[3], e[4], rng)
	for e: Array in [[628.0, 133.0, PI], [650.6, 133.0, PI], [650.6, 148.6, PI / 2], [628.0, 148.6, -PI / 2]]:
		_loose(c, [["bench", e[0], e[1], e[2], 26.0]])
		City._prop(c, "street_lamp", Vector3(e[0] + 1.6, 0, e[1]), PI, Vector3(0.25, 4.0, 0.25), 160.0)
	for e: Array in [[625.6, 130.0], [653.0, 130.0], [653.0, 139.6], [646.6, 129.6]]:
		Arch.put(c, "cr_planter", Vector3(e[0], 0, e[1]), 0.0)
		c["planted"].append([&"lime_b", Vector3(e[0], 0.72, e[1]), rng.randf() * TAU, 0.5, Color(1.0, 1.0, 0.95)])
	# whoever came by car parked it here, and the coach is waiting
	var white := Art.flat(Color("#E9E6DC"), 0.8)
	for i in 8:
		City._flat(c, Rect2(626.0 + i * 3.1, 175.4, 0.12, 5.0), 0.014, white)
		if i in [0, 2, 3, 6]:
			Sites._car(c, ["car", "car_sedan", "car_wagon", "car_suv"][i % 4], ["#6FB7B0", "#F2B21C", "#D8433B", "#E4E0D6"][i % 4], 627.6 + i * 3.1, 178.0, PI if i % 3 else 0.0)
	Sites._car(c, "bus", "#E88BA6", 638.0, 186.0, PI / 2)


## Everything about the Claw that isn't its own model.
func _claw(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var base := Smash.items.size()
	var it := _put(c, "cr_claw", CLAW.x, CLAW.z, 0.0, rng)
	xf = Transform3D(Basis(), CLAW)
	for n: String in ["ColB0", "ColB1", "ColF0", "ColF1", "RailBack", "RailFront"]:
		var i: int = (load("res://scripts/lift.gd") as GDScript)._named(base, n)
		if i >= 0:
			tower.append(i)
	for n: String in it["spots"]:
		if n.begins_with("pad:"):
			pads[n.trim_prefix("pad:")] = it["spots"][n][0][0]
	# what there is to win
	var k := 0
	for kind: String in PRIZES:
		if not Picks.THINGS.has(kind):
			continue
		var p := Vector2(-5.4 + fmod(k * 2.13, 10.9), 1.1 + fmod(k * 1.37, 6.9))
		k += 1
		if p.x > 3.1 and p.y < 4.1:
			p = Vector2(rng.randf_range(-5.2, 2.4), rng.randf_range(4.0, 8.0))
		var b := Precinct._put(c, kind, CLAW + Vector3(p.x, 0.07 + (0.9 if k > 20 else 0.0), p.y), rng.randf() * TAU, float(Sites.WEIGHS.get(kind, City.KNOCKABLE.get(kind, 12.0))))
		b.sleeping = k <= 20
	_bridge = _part("cr_bridge")
	_trolley = _part("cr_trolley")
	_head = _part("cr_head")
	_rope = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.025
	cyl.bottom_radius = 0.025
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 0
	_rope.mesh = cyl
	_rope.material_override = Art.flat(Color("#23262B"), 0.6)
	_rope.visibility_range_end = 160.0
	add_child(_rope)
	for i in 4:
		var f := _part("cr_finger", _head)
		_fingers.append(f)
	# the arrows light up under whoever's standing on them
	for n: String in pads:
		var m := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * (2.0 * PAD - 0.28)
		m.mesh = q
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.86, 0.4, 0.45)
		m.material_override = mat
		m.position = (pads[n] as Vector3) + Vector3(0, 0.035, 0)
		m.visible = false
		m.visibility_range_end = 60.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_lit[n] = m
	_place()


func _part(name: String, under: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = Arch.book(name).whole
	mi.set_meta("smash", -1)
	mi.set_meta("keep", true)
	mi.visibility_range_end = 220.0
	(under if under != null else self).add_child(mi)
	return mi


## The south quay: a second crane, trucks in line, and the box that came down faster than planned.
static func _quay(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var yellow := Art.flat(Color("#E9B93A"), 0.75)
	_islands()._gantry(c, Vector3(764.0, 0, 224.0), Vector3(0, 0, 1))
	City._flat(c, Rect2(584.6, 226.9, 220.0, 0.22), 0.013, yellow)
	var cols: Array = load("res://scripts/islands.gd").CONTAINER_COLS
	for i in 9:
		var x := 716.0 + i * 7.0 + (8.0 if i > 3 else 0.0)
		for s in 1 + rng.randi() % 2:
			_islands()._container(c, Vector3(x, 1.3 + s * 2.62, 203.6), cols[rng.randi() % cols.size()], false, rng)
	_put(c, "cr_ducks", 620.0, 211.0, -0.5, rng)
	Arch.put(c, "cr_raft", Vector3(622.0, -1.2, 240.0), 0.3)
	Arch.put(c, "cr_raft", Vector3(604.0, -1.2, 247.0), 2.1)
	for e: Array in [[676.0, 201.6], [742.0, 212.0], [798.0, 201.0], [600.0, 204.0]]:
		Arch.put(c, "cr_mast", Vector3(e[0], 0, e[1]), 0.0)
	for e: Array in [["truck_box", "#F2B21C", 700.0, 212.6, PI / 2], ["truck_box", "#E4E0D6", 689.0, 212.4, PI / 2], ["forklift", "#D8433B", 712.0, 206.0, -0.8], ["car_pickup", "#4B8B54", 636.0, 203.0, 1.4]]:
		Sites._car(c, e[0], e[1], e[2], e[3], e[4])
	for i in 6:
		_loose(c, [["cone", 613.6 + i * 2.6, 205.0 + sin(i * 1.3) * 0.4, 0.0, 3.0]])
	# a jetty in the west, where whoever lives in a box keeps their yacht
	var Shore: GDScript = load("res://scripts/shore.gd")
	if Arch.has("hy_jetty"):
		_put(c, "hy_jetty", 582.6, 172.0, PI / 2, rng)
		for e: Array in [["hy_m4", 0, -1.0], ["hy_s3", 0, 1.0], ["hy_s1", 1, 1.0], ["hy_sunk", 2, -1.0], ["hy_m2", 3, 1.0]]:
			var far: float = 2.4 + float(Shore.LONG[e[0]]) * 0.5 + (1.2 if String(e[0]).begins_with("hy_m") else 0.0)
			var p := Vector3(582.6 - 12.5 - 9.0 * float(e[1]), -1.2, 172.0 + float(e[2]) * far)
			var b := Arch.put(c, e[0], p, (PI if float(e[2]) > 0.0 else 0.0) + rng.randf_range(-0.03, 0.03))
			Sites.fill(c, b["spots"], p, 12.0, rng)
	# along the water in the west somebody fishes, and somebody has thought of everything
	var crowd: Dictionary = Airport._crowd(c, Vector3(592.0, 0, 214.0), 26.0)
	for e: Array in [["ped_fisher", 588.4, 226.6, 0.0], ["ped_grandpa", 592.0, 226.8, 0.0], ["ped_fisher", 607.0, 226.8, 0.1]]:
		Precinct._put(c, "stool", Vector3(e[1], 0, e[2]), float(e[3]) + PI, 5.0)
		Airport._who(c, crowd, e[0], Vector3(e[1], 0, e[2]), float(e[3]) + PI, "slouch", rng, 0.46)
	_loose(c, [["couch", 598.4, 224.6, 0.0, 45.0], ["lamp", 600.6, 224.4, 0.0, 5.0], ["coffee_table", 598.4, 222.8, 0.0, 14.0], ["cooker", 594.8, 220.2, PI / 2, 50.0], ["fridge", 594.8, 218.8, PI / 2, 60.0], ["umbrella_stand", 601.8, 224.0, 0.0, 5.0], ["mailbox_blue", 602.6, 220.0, -PI / 2, 40.0]])


## The bridge to the mainland (its road: tools/make_isles.py): a sign where it begins, a toll booth where it ends, and
## what people have paid with so far.
static func _toll(c: Dictionary) -> void:
	if not Arch.has("cr_toll"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141
	var line: PackedVector3Array = load("res://scripts/isle.gd").way("home", "Long Haul Rd")
	if line.is_empty():
		return
	var at := line[5]
	var on := (line[6] - line[4]).normalized()
	Arch.put(c, "cr_over", at, atan2(on.x, on.z))
	_put(c, "cr_toll", 601.0, 187.6, PI, rng)
	_loose(c, [["couch", 605.8, 188.0, PI, 45.0], ["couch", 608.4, 187.6, PI - 0.2, 45.0], ["couch", 606.8, 185.6, PI + 0.1, 45.0], ["armchair", 610.8, 188.2, PI + 0.4, 18.0],
		["couch", 609.4, 185.2, -PI / 2, 45.0], ["lamp", 604.4, 186.6, 0.0, 5.0]])


## East: where one learns to drive them.
static func _academy(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var yellow := Art.flat(Color("#E9B93A"), 0.75)
	var white := Art.flat(Color("#E9E6DC"), 0.8)
	_put(c, "cr_academy", 824.6, 66.0, PI / 2, rng)
	Arch.put(c, "cr_zero", Vector3(806.6, 0, 51.6), PI / 2 + 0.3)
	_put(c, "cr_pallets", 821.6, 116.0, 0.6, rng)
	# the course: out, round the cones, up to the line, and stop. (Nobody's got as far as that)
	_box(c, Rect2(803.6, 76.0, 14.0, 62.0), yellow, 0.2)
	for i in 7:
		_loose(c, [["cone", 809.6 + (1.6 if i % 2 else -1.0), 84.0 + i * 5.0, 0.0, 3.0]])
	for i in 9:
		_loose(c, [["tyre_stack", 803.0, 80.0 + i * 6.4 + rng.randf_range(-0.6, 0.6), 0.0, 24.0]])
		if i < 6:
			City._prop(c, "tyre_stack", Vector3(818.4 + rng.randf_range(-0.3, 0.3), 0, 84.0 + i * 1.5), rng.randf() * TAU, Art.model_box("tyre_stack").size * 0.96, 130.0)
	for i in 6:
		City._flat(c, Rect2(804.6 + i * 2.1, 128.0, 1.2, 0.3), 0.013, white)
	_box(c, Rect2(807.0, 131.0, 6.0, 4.6), white, 0.16)
	for e: Array in [["forklift", "#F2B21C", 806.4, 79.0, PI], ["forklift", "#2F7FB8", 812.0, 104.4, 2.2], ["forklift", "#D8433B", 819.6, 62.6, PI / 2 + 0.1]]:
		Sites._car(c, e[0], e[1], e[2], e[3], e[4])
	_loose(c, [["piano", 810.0, 133.2, 0.4, 230.0], ["barrier", 818.8, 95.0, PI / 2, 12.0], ["barrier", 818.8, 98.0, PI / 2, 12.0], ["barrier", 818.8, 101.0, PI / 2, 12.0], ["parcels", 805.4, 95.4, 0.8, 18.0], ["parcels", 806.0, 97.0, 0.2, 18.0], ["mattress", 816.0, 80.6, 0.2, 14.0], ["mattress", 816.4, 82.8, -0.1, 14.0],
		["oil_drum", 822.6, 74.4, 0.0, 18.0], ["oil_drum", 823.4, 74.0, 0.0, 18.0], ["extinguisher", 819.4, 60.4, 0.0, 6.0], ["trophy", 820.0, 98.0, 0.0, 4.0]])
	for i in 8:
		City._prop(c, "pallet_boxes", Vector3(825.0 + (i % 3) * 1.7, 0, 124.0 + (i / 3) * 1.8), rng.randf_range(-0.2, 0.2), Vector3(1.2, 1.0, 1.0), 130.0)
	var crowd: Dictionary = Airport._crowd(c, Vector3(815.0, 0, 95.0), 34.0)
	for e: Array in [["ped_teacher", 820.4, 97.0, PI / 2, "clipboard"], ["ped_worker", 820.6, 99.4, PI / 2, "cower"], ["ped_worker", 820.4, 102.2, PI / 2, "scared"], ["ped_grandpa", 820.6, 95.4, PI / 2, "cheer"], ["ped_mechanic", 822.4, 113.4, -0.4 + PI, "akimbo"], ["ped_doctor", 821.4, 106.0, PI / 2, "behind"], ["ped_office", 814.6, 134.6, 1.4, "clipboard"]]:
		Airport._who(c, crowd, e[0], Vector3(e[1], 0, e[2]), e[3], e[4], rng)
	for e: Array in [[804.0, 145.0], [806.4, 28.0]]:
		Arch.put(c, "cr_mast", Vector3(e[0], 0, e[1]), 0.0)


# ------------------------------------------------------------------ the Claw at work

## Does it still stand? (One of its posts gone, or a rail: no.)
func stands() -> bool:
	for n: int in tower:
		if Smash.items[n]["broken"]:
			return false
	return true


## Where the claw is, by the clock: over the pit, and how high.
func _where() -> Vector3:
	var t: float = maxf(world.time - since, 0.0)
	var y := UP
	var p := at
	match state:
		IDLE:
			p = _bounded(at + go * RUN * t)
		DROP:
			y = maxf(UP - FALL * t, low)
		CLOSE:
			y = low
		LIFT:
			y = minf(low + RISE * t, UP)
		CARRY:
			p = from.move_toward(HOME, RUN * t)
		OPEN:
			p = HOME
	return Vector3(p.x, y, p.y)


static func _bounded(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, -HALF, HALF), clampf(p.y, 0.9, BACK))


## Host: what everybody has to know. [state, x, z, dx, dz, low, thing, mover]
func _tell(s: int, p: Vector2, d := Vector2.ZERO) -> void:
	world._event_all("claw", [s, p, d, low, got, who, world.time])


## Everybody: it's doing something else now.
func told(a: Array) -> void:
	var was := state
	state = a[0]
	at = a[1]
	go = a[2]
	low = a[3]
	got = a[4]
	who = a[5]
	since = a[6]
	from = at
	var here := xf * Vector3(at.x, UP, at.y)
	match state:
		DROP:
			world.sfx.play_at("clang", here, -10.0, 1.4)
		LIFT:
			world.sfx.play_at("clang", xf * Vector3(at.x, low, at.y), -4.0, 0.9)
			if got >= 0 and got < world.items.size():
				var it = world.items[got]
				_hang = Transform3D(Basis(), xf * Vector3(at.x, low, at.y)).affine_inverse() * it.global_transform
			if who == multiplayer.get_unique_id():
				world.voice.note("It's got you. Hands and feet inside the claw.", 4.0)
		OPEN:
			world.sfx.play_at("clang", here, -8.0, 1.2)
			if was == CARRY and got >= 0 and _near(16.0):
				_say(["You won it! I don't know what you'll do with it, but you won it.", "A winner! Nobody's told the owner yet.", "It's yours. No refunds, no exchanges, no idea."])
		IDLE:
			if was == LIFT or was == CARRY:
				world.sfx.play_at("boing" if world.sfx.stream("boing") != null else "bonk", here, -4.0, 1.0)
				if _near(16.0):
					_say(["Ohhh. You very nearly had it.", "It does that. It always does that.", "So close. Again? It's free.", "It's the claw. It's always the claw."])


func _say(lines: Array) -> void:
	if world.time - _said > 3.0:
		_said = world.time
		world.voice.note(lines[int(world.time) % lines.size()], 3.5)


func _near(r: float) -> bool:
	var me = world.local_player()
	return me != null and me.global_position.distance_squared_to(CLAW) < r * r


func _physics_process(delta: float) -> void:
	if world == null or pads.is_empty():
		return
	var p := _where()
	if multiplayer.is_server():
		_host(delta, p)
		_slide(delta)
	# who hangs in it: each looks after their own mover
	if who != 0 and who == multiplayer.get_unique_id() and state in [LIFT, CARRY]:
		var me = world.local_player()
		if me != null and me.seat < 0:
			me.global_position = xf * p + Vector3(0, -2.75, 0)
			me.velocity = Vector3.ZERO


## Which arrows are stood on (by movers, or by anything heavier than a cat).
func pressed() -> Dictionary:
	var out := {}
	for id in world.players:
		var q = world.players[id]
		if is_instance_valid(q) and q.seat < 0:
			_press(out, q.global_position)
	for it in world.items:
		if it != null and is_instance_valid(it) and not it.sold and it.mass > 5.0 and it.global_position.distance_squared_to(CLAW) < 200.0:
			_press(out, it.global_position - Vector3(0, it.half_extents.y, 0))
	return out


func _press(out: Dictionary, q: Vector3) -> void:
	if q.distance_squared_to(CLAW) > 200.0:
		return
	for n: String in pads:
		var d: Vector3 = q - pads[n]
		if absf(d.x) < PAD and absf(d.z) < PAD and absf(d.y) < 0.35:
			out[n] = true


func _host(delta: float, p: Vector3) -> void:
	_tick -= delta
	var t: float = world.time - since
	match state:
		IDLE:
			if _tick > 0.0:
				return
			_tick = 0.08
			if not world.is_playing() or not stands():
				return
			var on := pressed()
			if on.has("drop"):
				low = _bottom(Vector2(p.x, p.z))
				got = -1
				who = 0
				_tell(DROP, Vector2(p.x, p.z))
				return
			# (looking at it from in front your left is +x)
			var d := Vector2(float(on.has("left")) - float(on.has("right")), float(on.has("far")) - float(on.has("near")))
			if d != go or d != Vector2.ZERO and t > 2.0:
				_tell(IDLE, Vector2(p.x, p.z), d)
		DROP:
			if t >= (UP - low) / FALL:
				_tell(CLOSE, at)
		CLOSE:
			if t >= SHUT:
				_take()
				_tell(LIFT, at)
		LIFT:
			_haul(p)
			if slips >= 0.0 and world.time >= slips:
				_let_go(p)
			elif t >= (UP - low) / RISE + 0.25:
				_tell(CARRY, at)
		CARRY:
			_haul(p)
			if slips >= 0.0 and world.time >= slips:
				_let_go(p)
			elif t >= at.distance_to(HOME) / RUN + 0.45:
				_free(Vector3(0, -0.5, 0))
				_tell(OPEN, HOME)
		OPEN:
			if t >= 1.1:
				got = -1
				who = 0
				_tell(IDLE, HOME)


## Host: whatever lies on the slide comes out at the front; what won't gets a push.
func _slide(delta: float) -> void:
	for i in world.items.size():
		var it = world.items[i]
		if it == null or not is_instance_valid(it) or it.sold or it.freeze or it.global_position.distance_squared_to(CLAW) > 90.0:
			_stuck.erase(i)
			continue
		var q: Vector3 = xf.affine_inverse() * it.global_position
		if q.x < 3.8 or q.x > 6.7 or q.z > 3.3 or q.z < -1.9 or q.y > 3.6 or not world.holders_of(it).is_empty():
			_stuck.erase(i)
			continue
		it.sleeping = false
		if it.linear_velocity.z > -2.0:
			it.apply_central_force(Vector3(0, 0, -9.0) * it.mass)
		_stuck[i] = float(_stuck.get(i, 0.0)) + delta
		if float(_stuck[i]) > 3.0:
			_stuck[i] = 1.4
			it.apply_central_impulse(Vector3(randf_range(-0.8, 0.8), 2.6, -3.4) * it.mass)
			it.apply_torque_impulse(Vector3(-1.2, randf_range(-1.0, 1.0), 0.0) * it.mass * 0.4)


## Host: how far down it can go there before it's among them.
func _bottom(p: Vector2) -> float:
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1 | 16
	var best := 0.06
	for o: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		ray.from = xf * Vector3(p.x + o.x, UP - 2.2, p.y + o.y)
		ray.to = xf * Vector3(p.x + o.x, 0.0, p.y + o.y)
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			best = maxf(best, (hit["position"] as Vector3).y)
	# (the tips of its fingers are 1.75 m under the rope's end)
	return clampf(best + 1.95 - 0.55, 1.95, UP - 0.5)


## Host: it's shut. What has it got?
func _take() -> void:
	got = -1
	who = 0
	slips = -1.0
	var here := xf * Vector3(at.x, low - 1.5, at.y)
	for id in world.players:
		var q = world.players[id]
		if is_instance_valid(q) and q.seat < 0 and Vector2(q.global_position.x - here.x, q.global_position.z - here.z).length() < 0.95 and absf(q.global_position.y + 0.9 - here.y) < 1.5:
			who = int(id)
	if who == 0:
		var best := 1.25
		for i in world.items.size():
			var it = world.items[i]
			if it.sold or it.strapped or it.freeze or not world.holders_of(it).is_empty():
				continue
			var d := _far(it.global_transform, it.half_extents, here)
			if d < best:
				best = d
				got = i
		# or something nobody's touched yet
		var ball := SphereShape3D.new()
		ball.radius = 0.8
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.transform.origin = here
		q.collision_mask = 16
		var b: RigidBody3D = null
		for hit in world.get_world_3d().direct_space_state.intersect_shape(q, 24):
			var o = hit["collider"]
			if Picks.can(o):
				var d: float = Vector2((o as Node3D).global_position.x - here.x, (o as Node3D).global_position.z - here.z).length() * 0.6
				if d < best:
					best = d
					b = o
		if b != null:
			got = world.picks.claim(b, here)
	if got >= 0 or who != 0:
		var way: float = (UP - low) / RISE + at.distance_to(HOME) / RUN + 0.6
		if randf() > HOLDS:
			slips = world.time + way * randf_range(0.25, 0.92)
	if got >= 0:
		world.items[got].freeze = true


static func _far(at_: Transform3D, half: Vector3, p: Vector3) -> float:
	var q := at_.affine_inverse() * p
	return (q - q.clamp(-half, half)).length()


## Host: what it holds goes where it goes.
func _haul(p: Vector3) -> void:
	if got < 0 or got >= world.items.size():
		return
	var it = world.items[got]
	if not world.holders_of(it).is_empty():
		# (somebody won't let go of it)
		_free(Vector3.ZERO)
		got = -1
		return
	it.freeze = true
	it.global_transform = Transform3D(Basis(), xf * p) * _hang


func _free(v: Vector3) -> void:
	if got >= 0 and got < world.items.size():
		var it = world.items[got]
		it.freeze = false
		it.sleeping = false
		it.linear_velocity = v


func _let_go(p: Vector3) -> void:
	slips = -1.0
	_free(Vector3(0, -0.3, 0))
	got = -1
	who = 0
	_tell(IDLE, Vector2(p.x, p.z))


# ------------------------------------------------------------------ what one sees of it

func _process(delta: float) -> void:
	if world == null or pads.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(CLAW) > 48400.0:
		return
	var up := stands()
	for n in [_bridge, _trolley, _head, _rope]:
		n.visible = up
	if not up:
		return
	var p := _where()
	# (the rope swings when the trolley jerks)
	var pull := go * RUN if state == IDLE else (HOME - from).normalized() * RUN if state == CARRY else Vector2.ZERO
	_sway_v += (-(_sway - pull * 0.05) * 9.0 - _sway_v * 1.3) * delta
	_sway += _sway_v * delta
	var closed := 1.0 if state in [CLOSE, LIFT, CARRY] else 0.0
	_grip = move_toward(_grip, closed, delta / SHUT)
	_place(p)
	var on := pressed()
	for n: String in _lit:
		_lit[n].visible = on.has(n)
	_hum -= delta
	if _hum <= 0.0 and (state == IDLE and go != Vector2.ZERO or state in [DROP, LIFT, CARRY]):
		_hum = 0.28
		world.sfx.play_at("tick" if world.sfx.stream("tick") != null else "grab", xf * Vector3(p.x, UP, p.z), -14.0, 0.8 if state == LIFT else 1.1)


func _place(p := Vector3(5.2, UP, 1.7)) -> void:
	_bridge.transform = xf * Transform3D(Basis(), Vector3(p.x, RAIL, 4.5))
	_trolley.transform = xf * Transform3D(Basis(), Vector3(p.x, RAIL, p.z))
	var lean := Basis(Vector3.RIGHT, -_sway.y) * Basis(Vector3.BACK, _sway.x)
	var top := Vector3(p.x, RAIL - 0.1, p.z)
	var long := RAIL - 0.1 - p.y
	_head.transform = xf * Transform3D(lean, top + lean * Vector3(0, -long, 0))
	_rope.transform = xf * Transform3D(lean * Basis.from_scale(Vector3(1, long, 1)), top + lean * Vector3(0, -long * 0.5, 0))
	for i in 4:
		var a := i * PI / 2 + PI / 4
		var turn := Basis(Vector3.UP, a)
		_fingers[i].transform = Transform3D(turn * Basis(Vector3.BACK, lerpf(0.62, -0.06, smoothstep(0.0, 1.0, _grip))), turn * Vector3(0.36, -0.55, 0))


## Whoever comes late: what it's holding, and where it's going.
func tidings() -> Array:
	return [state, at, go, low, got, who, since]
