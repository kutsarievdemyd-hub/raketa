## Pivot International: the runway with its lamps, taxiways, three gates with airliners at them, the
## terminal you can walk through, tower, fire station, cargo, three hangars, helicopters, balloons,
## an airship at its mast - and the town's side with taxis, a car park and a gantry over the road.
## (islands.gd builds it, planes.gd has the planes, tools/make_airport.py and make_airfield.py the
## big things.) x is west to east, -z north.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Arch = preload("res://scripts/arch.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Islands = preload("res://scripts/islands.gd")
const Marks = preload("res://scripts/marks.gd")
const Planes = preload("res://scripts/planes.gd")
const Solids = preload("res://scripts/solids.gd")

const RX := -330.0          # the runway's middle, its half width, its ends
const RW := 15.0
const RN := -112.0
const RS := 322.0
const AX := -300.0          # taxiway A, half its width
const AW := 7.0
const LINKS := [[-96.0, 7.0], [100.0, 8.0], [214.0, 8.0], [306.0, 8.0]]      # [z, half its width]: from the runway to A
const GATES := [["1", -86.0], ["2", -50.0], ["3", -14.0]]                     # the bridges' z
const PLANE_X := -262.45    # an airliner's middle when its door is at the bridge
const TERMINAL := Vector3(-228.0, 0.0, -48.0)
const WEST := PI / 2        # the way a model has to turn to face the runway

## The town's side: nobody plants trees here.
const LANDSIDE := Rect2(-227.0, -106.0, 50.5, 194.0)
const LOOP := Rect2(-203.5, -94.0, 19.5, 188.0)      # the cars go round this

static var _dots: ShaderMaterial = null


static func build(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7471
	c["airport_people"] = []
	_ground(c)
	_paint(c)
	_lamps(c)
	# the terminal and what's in it
	var t := Arch.put(c, "ap_terminal", TERMINAL, WEST)
	var desks := Arch.put(c, "ap_checkin", TERMINAL, WEST, {"far": 260.0})
	var lounge := Arch.put(c, "ap_lounge", TERMINAL, WEST, {"far": 260.0})
	var hall := _crowd(c, TERMINAL, 53.0)
	_furnish(c, desks["spots"], hall, rng)
	_furnish(c, lounge["spots"], hall, rng)
	# three gates, a plane at each
	var fleet := ["air_liner2", "air_liner", "air_liner2"]
	var cols := [null, null, Color("#2F6FB5")]
	for i in 3:
		var z: float = GATES[i][1]
		var b := Arch.put(c, "ap_bridge", Vector3(-239.0, 0, z), WEST)
		_furnish(c, b["spots"], hall, rng)
		Planes.parked(root, fleet[i], Vector3(PLANE_X, 0, z + 4.4), -PI / 2, cols[i])
		_stand(c, z + 4.4, rng)
	_furnish(c, Arch.put(c, "ap_tower", Vector3(-232.0, 0, 22.0), WEST)["spots"], _crowd(c, Vector3(-232.0, 0, 20.0), 9.0), rng)
	# firemen
	var fire := Arch.put(c, "ap_firehouse", Vector3(-240.0, 0, 45.0), WEST)
	_furnish(c, fire["spots"], _crowd(c, Vector3(-242.0, 0, 45.0), 15.0), rng)
	# cargo, and the big freighter it goes into
	var cargo := Arch.put(c, "ap_cargo", Vector3(-238.5, 0, 160.0), WEST)
	var ch := _crowd(c, Vector3(-250.0, 0, 160.0), 26.0)
	_furnish(c, cargo["spots"], ch, rng)
	Planes.parked(root, "air_hauler", Vector3(-272.5, 0, 160.0), WEST)
	for e in [["pallet_boxes", -253.5, 151.0, 0.3], ["pallet_boxes", -253.0, 154.0, 1.7], ["luggage_cart", -255.5, 167.5, 0.8], ["pallet_boxes", -254.6, 166.0, 0.1]]:
		City._prop(c, e[0], Vector3(e[1], 0, e[2]), e[3], Vector3(1.2, 1.0, 1.2), 160.0)
	_who(c, ch, "ped_worker", Vector3(-256.5, 0, 158.2), -1.2, "carry", rng)
	_who(c, ch, "ped_worker", Vector3(-254.8, 0, 161.3), 1.9, "wave", rng)
	_who(c, ch, "ped_pilot", Vector3(-268.0, 0, 150.8), 2.6, "clipboard", rng)
	# three hangars with their doors open
	var school := Arch.put(c, "ap_school", Vector3(-240.0, 0, 201.0), WEST)
	var circus := Arch.put(c, "ap_circus", Vector3(-240.0, 0, 227.0), WEST)
	var jets := Arch.put(c, "ap_jets", Vector3(-240.0, 0, 255.0), WEST)
	_furnish(c, school["spots"], _crowd(c, Vector3(-246.0, 0, 201.0), 26.0), rng)
	_furnish(c, circus["spots"], _crowd(c, Vector3(-246.0, 0, 227.0), 26.0), rng)
	_furnish(c, jets["spots"], _crowd(c, Vector3(-246.0, 0, 255.0), 28.0), rng)
	Planes.parked(root, "air_light", Vector3(-241.5, 0, 201.0), WEST, Color("#F2C230"))
	Planes.parked(root, "air_light", Vector3(-268.0, 0, 194.5), WEST + 0.25, Color("#3F7FD6"))
	Planes.parked(root, "air_light", Vector3(-268.0, 0, 207.5), WEST + 0.25, Color("#D8455A"))
	Planes.parked(root, "air_biplane", Vector3(-242.0, 0, 227.0), WEST, Color("#D8433A"))
	Planes.parked(root, "air_biplane", Vector3(-268.0, 0, 226.5), WEST - 0.3, Color("#2C7A4B"))
	Planes.parked(root, "air_bizjet", Vector3(-241.0, 0, 255.0), WEST, Color("#15171C"))
	Planes.parked(root, "air_bizjet", Vector3(-269.0, 0, 247.0), WEST, Color("#F1EEE6"))
	Planes.parked(root, "air_bizjet", Vector3(-269.0, 0, 262.5), WEST, Color("#B3202C"))
	Planes.parked(root, "air_heli_police", Vector3(-272.0, 0, 285.0), WEST + 0.5)
	Planes.parked(root, "air_heli", Vector3(-272.0, 0, 303.0), WEST - 0.4, Color("#F2C230"))
	var club := Arch.put(c, "ap_club", Vector3(-240.0, 0, 288.0), WEST)
	_furnish(c, club["spots"], _crowd(c, Vector3(-242.0, 0, 288.0), 12.0), rng)
	_apron_life(c, rng)
	_west(c, rng)
	for p in [Vector3(-243.4, 0, -31.9), Vector3(-243.4, 0, -67.9), Vector3(-243.4, 0, 8.5), Vector3(-243.4, 0, -103.0), Vector3(-291.5, 0, 63.0),
			Vector3(-251.5, 0, 138.4), Vector3(-251.0, 0, 185.0), Vector3(-252.6, 0, 240.0), Vector3(-252.6, 0, 272.5), Vector3(-279.0, 0, 294.0)]:
		Arch.put(c, "ap_mast", p, WEST)
	for e in LINKS:
		Arch.put(c, "ap_taxi", Vector3(-311.0, 0, float(e[0]) + (13.5 if float(e[0]) > 0.0 and float(e[0]) < 300.0 else 9.8 * (1.0 if float(e[0]) < 0.0 else -1.0))), WEST, {"far": 400.0})
	Arch.put(c, "ap_taxi2", Vector3(-290.6, 0, 60.0), 0.0, {"far": 400.0})
	Arch.put(c, "ap_taxi3", Vector3(-290.6, 0, 182.0), 0.0, {"far": 400.0})
	for z in [RN - 2.6, RS + 2.6]:
		Arch.put(c, "ap_localizer", Vector3(RX, 0, z), 0.0 if z < 0.0 else PI, {"far": 700.0})
	for z in [-36.0, 252.0]:
		Islands._windsock(c, Vector3(RX - 21.0, 0, z))
	_fences(c)
	assert(t != null)


# ------------------------------------------------------------------ the ground and what's on it

static func _tar() -> Material:
	return Art.surface("asphalt", 6.0, Color(0.62, 0.62, 0.64))


static func _slab() -> Material:
	return Art.surface("concrete", 6.0, Color(0.84, 0.83, 0.8), {"slabs": true})


static func _ground(c: Dictionary) -> void:
	City._flat(c, Rect2(RX - RW, RN, 2.0 * RW, RS - RN), 0.03, _tar())
	City._flat(c, Rect2(AX - AW, -104.0, 2.0 * AW, 418.0), 0.024, _tar())
	for e in LINKS:
		City._flat(c, Rect2(RX + RW, float(e[0]) - float(e[1]), AX - AW - RX - RW, 2.0 * float(e[1])), 0.027, _tar())
	# aprons: the gates, the fire station's, the movers', cargo, the small ones
	for r in [Rect2(-293.0, -104.0, 54.0, 116.0), Rect2(-293.0, 34.0, 44.0, 22.0), Rect2(-293.0, 66.0, 65.0, 70.0), Rect2(-293.0, 141.0, 44.0, 38.0),
			Rect2(-293.0, 186.0, 41.0, 128.0), Rect2(-252.0, 268.0, 2.2, 28.0)]:
		City._flat(c, r, 0.02, _slab())
	c["no_props"].append(Rect2(-292.0, 64.0, 66.0, 74.0))
	# the road round the back of it all
	var road := Art.surface("asphalt", 6.0, Color(0.8, 0.79, 0.77))
	for r in [Rect2(-415.0, -118.9, 4.0, 446.0), Rect2(-411.0, -118.9, 118.0, 3.2), Rect2(-411.0, 325.6, 118.0, 1.5 + 1.8), Rect2(-296.0, -115.7, 3.0, 11.7), Rect2(-296.0, 314.0, 3.0, 11.6),
			Rect2(-411.0, 46.0, 18.0, 5.0), Rect2(-411.0, -12.0, 9.0, 4.0), Rect2(-411.0, 101.0, 4.0, 4.0)]:
		City._flat(c, r, 0.016, road)


static func _paint(c: Dictionary) -> void:
	var m := Marks.new()
	var A := Marks.ASPHALT
	var K := Marks.CONCRETE
	var W := Marks.WHITE
	var Y := Marks.YELLOW
	# --- the runway: rubber first, then what's painted over it
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	m.y = 0.040
	for e in [[RN, 1.0], [RS, -1.0]]:
		for k in 46:
			var x: float = RX + (rng.randf_range(2.2, 3.6) if k % 2 == 0 else -rng.randf_range(2.2, 3.6)) * (1.0 if k % 5 else 2.4)
			var z: float = float(e[0]) + float(e[1]) * rng.randf_range(38.0, 104.0)
			m.smear(Vector2(x, z), Vector2(x + rng.randf_range(-0.4, 0.4), z + float(e[1]) * rng.randf_range(14.0, 46.0)), rng.randf_range(0.35, 0.75))
	m.y = 0.046
	for sx in [-1.0, 1.0]:
		m.line(Vector2(RX + sx * (RW - 0.7), RN + 1.0), Vector2(RX + sx * (RW - 0.7), RS - 1.0), 0.7, W, A)
	m.dash(Vector2(RX, RN + 58.0), Vector2(RX, RS - 58.0), 0.6, 18.0, 12.0, W, A)
	for e in [[RN, 1.0, "18"], [RS, -1.0, "36"]]:
		var z0: float = e[0]
		var d: float = e[1]
		m.fill(Rect2(RX - RW + 0.4, minf(z0 + d * 1.0, z0 + d * 2.6), 2.0 * RW - 0.8, 1.6), W, A)
		for k in 5:
			for sx in [-1.0, 1.0]:
				var x: float = RX + sx * (2.4 + k * 2.45)
				m.line(Vector2(x, z0 + d * 5.0), Vector2(x, z0 + d * 27.0), 1.3, W, A)
		m.text(e[2], Vector2(RX, z0 + d * 38.0), Vector2(0, d), 11.0, W, A, 0.13, 1.1)
		for sx in [-1.0, 1.0]:
			m.line(Vector2(RX + sx * 6.0, z0 + d * 92.0), Vector2(RX + sx * 6.0, z0 + d * 122.0), 3.0, W, A)
			for k in 3:
				m.line(Vector2(RX + sx * (5.0 + k * 1.9), z0 + d * 62.0), Vector2(RX + sx * (5.0 + k * 1.9), z0 + d * 78.0), 1.1, W, A)
			m.line(Vector2(RX + sx * 6.0, z0 + d * 142.0), Vector2(RX + sx * 6.0, z0 + d * 158.0), 1.4, W, A)
	# --- taxiways: a yellow line to follow, double ones along the edges
	m.line(Vector2(AX, -100.0), Vector2(AX, 310.0), 0.32, Y, A)
	for sx in [-1.0, 1.0]:
		for off in [0.35, 0.75]:
			var x: float = AX + sx * (AW - off)
			var at := -103.0
			for e in LINKS + [[1000.0, 0.0]]:
				var stop: float = minf(float(e[0]) - float(e[1]) - 3.0, 313.0)
				if sx < 0.0 and stop > at:
					m.line(Vector2(x, at), Vector2(x, stop), 0.18, Y, A)
				at = float(e[0]) + float(e[1]) + 3.0
			if sx > 0.0:
				for s in [[12.5, 33.0], [56.5, 65.5], [136.5, 140.5], [179.5, 185.5]]:
					m.line(Vector2(x, s[0]), Vector2(x, s[1]), 0.18, Y, A)
	for e in LINKS:
		var z: float = e[0]
		var h: float = e[1]
		m.line(Vector2(RX + 1.0, z), Vector2(AX, z), 0.32, Y, A)
		for s in [-1.0, 1.0]:
			if absf(z + s * 14.0 - 105.0) < 206.0:
				m.arc(Vector2(AX - 12.0, z + s * 12.0), 12.0, -s * PI * 0.5, 0.0, 0.32, Y, A)
			m.arc(Vector2(RX + 12.0, z + s * 12.0), 12.0, -s * PI * 0.5, -s * PI, 0.32, Y, A)
		# hold here: two whole lines and two broken ones
		for k in 2:
			m.line(Vector2(-309.0 - k * 0.7, z - h + 0.3), Vector2(-309.0 - k * 0.7, z + h - 0.3), 0.3, Y, A)
			m.dash(Vector2(-310.5 - k * 0.7, z - h + 0.3), Vector2(-310.5 - k * 0.7, z + h - 0.3), 0.3, 1.0, 1.0, Y, A)
		m.text("18-36", Vector2(-307.4, z + h * 0.52), Vector2(-1, 0), 1.7, Marks.RED, A, 0.15)
	m.text("A", Vector2(AX + 3.6, -30.0), Vector2(0, -1), 2.6, Y, A)
	m.text("A", Vector2(AX + 3.6, 160.0), Vector2(0, -1), 2.6, Y, A)
	# --- the gates
	for i in 3:
		var z: float = float(GATES[i][1]) + 4.4
		var nose := PLANE_X + 11.9
		m.line(Vector2(-286.0, z), Vector2(nose, z), 0.24, Y, K)
		m.arc(Vector2(-286.0, z - 14.0), 14.0, PI * 0.5, PI, 0.24, Y, K)
		m.arc(Vector2(-286.0, z + 14.0), 14.0, -PI * 0.5, -PI, 0.24, Y, K)
		m.line(Vector2(nose, z - 1.6), Vector2(nose, z + 1.6), 0.4, Y, K)
		m.text(GATES[i][0], Vector2(nose + 2.6, z), Vector2(1, 0), 2.6, Y, K)
		m.fill(Rect2(nose + 1.0, z - 1.9, 3.2, 0.2), Y, K)
		m.fill(Rect2(nose + 1.0, z + 1.7, 3.2, 0.2), Y, K)
		# where the bridge drives about, and nobody else
		m.frame(Rect2(-251.4, z - 7.6, 11.0, 6.0), 0.2, Marks.RED, K)
		m.hatch(Rect2(-251.2, z - 7.4, 10.6, 5.6), 0.22, 1.5, Marks.RED, K)
		for s in [-1.0, 1.0]:
			m.dash(Vector2(-286.0, z + s * 17.6), Vector2(-246.0, z + s * 17.6), 0.18, 1.6, 1.0, Marks.RED, K)
		m.smear(Vector2(PLANE_X + 0.6, z - 5.6), Vector2(PLANE_X + 3.4, z - 5.2), 2.2, Marks.OIL)
		m.smear(Vector2(PLANE_X + 0.4, z + 5.2), Vector2(PLANE_X + 2.8, z + 5.6), 1.8, Marks.OIL)
	m.dash(Vector2(-242.9, -100.0), Vector2(-242.9, 10.0), 0.16, 2.2, 1.6, W, K)
	# --- the firemen's way out
	m.text("FIRE", Vector2(-254.0, 45.0), Vector2(1, 0), 4.2, Marks.RED, K)
	m.frame(Rect2(-292.6, 34.4, 43.2, 21.2), 0.3, Marks.RED, K)
	m.hatch(Rect2(-272.0, 34.8, 14.0, 20.4), 0.35, 2.4, Marks.RED, K)
	# --- the movers' own apron: keep it plain, a line in and a box to load in
	m.line(Vector2(AX, 100.0), Vector2(-262.0, 100.0), 0.3, Y, K)
	m.frame(Rect2(-290.0, 68.5, 58.5, 65.0), 0.25, W, K)
	m.frame(Rect2(-256.6, 93.6, 13.0, 12.8), 0.3, Y, K)
	m.text("LOAD HERE", Vector2(-240.4, 100.0), Vector2(1, 0), 1.3, Y, K)
	m.text("PIVOT", Vector2(-281.0, 122.0), Vector2(1, 0), 5.0, W, K)
	m.smear(Vector2(-270.0, 97.5), Vector2(-266.0, 98.5), 2.0, Marks.OIL)
	# --- cargo
	m.line(Vector2(AX, 160.0), Vector2(-264.5, 160.0), 0.3, Y, K)
	m.arc(Vector2(AX + 14.0, 146.0), 14.0, PI * 0.5, PI, 0.24, Y, K)
	m.text("CARGO", Vector2(-289.0, 170.5), Vector2(1, 0), 3.2, Y, K)
	m.smear(Vector2(-275.0, 153.0), Vector2(-272.0, 153.6), 2.4, Marks.OIL)
	m.smear(Vector2(-275.0, 166.0), Vector2(-271.6, 166.4), 2.6, Marks.OIL)
	# --- the small ones
	m.line(Vector2(-284.0, 188.0), Vector2(-284.0, 312.0), 0.24, Y, K)
	for z in [194.5, 207.5, 226.5, 247.0, 262.5]:
		m.line(Vector2(-284.0, z), Vector2(-266.0, z), 0.2, Y, K)
		m.smear(Vector2(-271.0, z - 0.4), Vector2(-268.4, z + 0.3), 1.2, Marks.OIL)
	for z in [201.0, 227.0, 255.0]:
		m.line(Vector2(-262.0, z), Vector2(-252.2, z), 0.2, Y, K)
	for z in [201.0, 214.0, 306.0]:
		m.line(Vector2(AX, z), Vector2(-284.0, z), 0.24, Y, K)
	for e in [[285.0, "H"], [303.0, "H"]]:
		var p := Vector2(-272.0, e[0])
		m.disc(p, 6.6, Color("#4A5058"), K, 40)
		m.y += 0.003
		m.ring(p, 6.2, 0.4, W, K)
		m.ring(p, 3.9, 0.35, Y, K)
		m.text("H", p, Vector2(-1, 0), 4.0, W, K, 0.17)
		m.y -= 0.003
	m.text("PULL UP !", Vector2(-257.0, 299.5), Vector2(1, 0), 1.6, Y, K)
	m.commit(c["root"])


# ------------------------------------------------------------------ lamps

## Every lamp of the field in one go: [where, colour, how, turn, by day].
static func _lamps(c: Dictionary) -> void:
	var all: Array = []
	var warm := Color("#FFE9C0")
	var z := RN + 3.0
	while z < RS:
		for sx in [-1.0, 1.0]:
			all.append([Vector3(RX + sx * (RW + 1.2), 0.4, z), warm if minf(z - RN, RS - z) > 110.0 else Color("#FFC860"), 0, 0.0, 0.10])
		z += 15.6
	z = RN + 14.0
	while z < RS - 10.0:
		all.append([Vector3(RX, 0.1, z), Color("#FFF4E0") if minf(z - RN, RS - z) > 60.0 else Color("#FF5040"), 0, 0.0, 0.05])
		z += 15.0
	for e in [[RN, -1.0], [RS, 1.0]]:
		for k in 11:
			all.append([Vector3(RX - 14.0 + k * 2.8, 0.3, float(e[0]) + float(e[1]) * 0.8), Color("#30FF70"), 0, 0.0, 0.25])
	# taxiways: blue along them, green down the middle
	z = -102.0
	while z < 314.0:
		var open := false
		for e in LINKS:
			open = open or absf(z - float(e[0])) < float(e[1]) + 2.0
		if not open:
			all.append([Vector3(AX - AW - 0.8, 0.35, z), Color("#3060FF"), 0, 0.0, 0.0])
		if (z > 12.0 and z < 34.0) or (z > 56.0 and z < 66.0) or (z > 179.0 and z < 186.0):
			all.append([Vector3(AX + AW + 0.8, 0.35, z), Color("#3060FF"), 0, 0.0, 0.0])
		all.append([Vector3(AX, 0.08, z + 4.0), Color("#40FF80"), 0, 0.0, 0.0])
		z += 12.0
	for e in LINKS:
		for s in [-1.0, 1.0]:
			for k in 2:
				all.append([Vector3(-314.0 + k * 6.0, 0.35, float(e[0]) + s * (float(e[1]) + 0.8)), Color("#3060FF"), 0, 0.0, 0.0])
			all.append([Vector3(-311.6, 0.7, float(e[0]) + s * (float(e[1]) + 1.6)), Color("#FFC020"), 3, 0.25 + 0.25 * s, 0.5])
	var lit: Array = []      # [what they're on, from which lamp, to which]: they go out with it
	# how steep am I coming in? four lamps on the runway's left, at either end
	for e in [[-62.0, 1.0], [272.0, -1.0]]:
		for k in 4:
			var p := Vector3(RX - RW - 5.0 - k * 2.2, 0.55, e[0])
			lit.append([City._is(Art.solid(c["root"], p + Vector3(0, -0.18, 0), Vector3(0.9, 0.62, 0.7), Art.flat(Color("#E9573F"), 0.5)), "metal", ["shove", 3.0, 45.0]), all.size(), all.size() + 1])
			all.append([p + Vector3(0, 0.05, -0.4 * float(e[1])), Color.WHITE, 2, sin(deg_to_rad([3.5, 3.17, 2.83, 2.5][k])), 0.8])
	# the way in, on piles in the sea: a row that runs, a bar across
	var pile := Art.flat(Color("#E9573F"), 0.6)
	var wood := Art.flat(Color("#6B757C"), 0.6, 0.4)
	for e in [[RN - 8.0, -1.0], [RS + 8.0, 1.0]]:
		for k in 8:
			var zz: float = float(e[0]) + float(e[1]) * (12.0 + k * 16.0)
			var y := 1.5 + k * 0.12
			var half := 6.0 if k == 4 else 2.2
			var bar := Art.solid(c["root"], Vector3(RX, y - 0.15, zz), Vector3(half * 2.0, 0.14, 0.3), pile)
			City._is(bar, "metal", ["burst", 3.0, 30.0 * half, Vector3i(3, 1, 1)])
			bar.set_meta("whole", true)
			for sx in ([-1.0, 1.0] if k != 4 else [-1.0, -0.35, 0.35, 1.0]):
				City._is(Art.solid(c["root"], Vector3(RX + sx * (half - 0.4), (y - 5.0) * 0.5 - 0.2, zz), Vector3(0.22, y + 5.0, 0.22), wood), "metal", ["fall", 4.0, 120.0])
			var first := all.size()
			for q in int(half / 1.1) * 2 + 1:
				var off := (q - int(half / 1.1)) * 1.1
				all.append([Vector3(RX + off, y + 0.05, zz), Color("#FFF0D0"), 0, 0.0, 0.45])
			all.append([Vector3(RX, y + 0.4, zz), Color("#FFFFFF"), 1, (7 - k) * 0.055 + (0.0 if float(e[1]) < 0.0 else 0.5), 1.0])
			lit.append([bar, first, all.size()])
	if _dots == null:
		_dots = ShaderMaterial.new()
		_dots.shader = load("res://shaders/fieldlight.gdshader")
	Arch.wakes(_dots)
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	q.material = _dots
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = all.size()
	var mid := Vector3(RX, 0, (RN + RS) * 0.5)
	var stubs: Array = []
	for i in all.size():
		var e: Array = all[i]
		mm.set_instance_transform(i, Transform3D(Basis(), (e[0] as Vector3) - mid))
		mm.set_instance_color(i, e[1])
		mm.set_instance_custom_data(i, Color(float(e[2]), e[3], e[4], 0.0))
		if (e[0] as Vector3).y > 0.25 and (e[0] as Vector3).y < 0.5:
			stubs.append(i)
	var mi := MultiMeshInstance3D.new()
	mi.name = "FieldLights"
	mi.multimesh = mm
	mi.position = mid
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, -5, -420), Vector3(120, 20, 840))
	c["root"].add_child(mi)
	var stub := Art.flat(Color("#E9B020"), 0.5)
	for i: int in stubs:
		var p: Vector3 = all[i][0]
		City._cyl(c["root"], Vector3(p.x, p.y * 0.5, p.z), 0.09, 0.13, p.y, stub, Basis(), 8)
		lit.append([City._is(Art.solid(c["root"], Vector3(p.x, p.y * 0.5, p.z), Vector3(0.22, p.y, 0.22), null, Basis(), false), "metal", ["shove", 1.6, 2.5]), i, i + 1])
	for e in lit:
		var its: Array = []
		for i in range(e[1], e[2]):
			its.append([mm, i, Transform3D(Basis(), (all[i][0] as Vector3) - mid)])
		(e[0] as Node).set_meta("lamps", its)


# ------------------------------------------------------------------ people and things in their places

## [kinds, poses, how high the seat is (0: standing), what they hold]
const TRAVELLERS := ["ped_business", "ped_lady", "ped_office", "ped_student", "ped_granny", "ped_grandpa", "ped_beach", "ped_tourist", "ped_hair", "ped_teacher", "ped_girl", "ped_punk", "ped_nun", "ped_parent"]
const WHO := {
	"clerk": [["ped_steward", "ped_clerk"], ["till", "till", "phone"]], "queue": [TRAVELLERS, ["stand", "bag", "phone2", "akimbo", "bag", "cross", "lean"]],
	"info": [["ped_steward"], ["clasp"]], "asking": [["ped_tourist"], ["map"]], "guard": [["ped_guard"], ["cross", "akimbo"]], "screen": [["ped_guard"], ["clipboard"]],
	"baggage": [TRAVELLERS, ["akimbo", "stand", "phone2", "cross"]], "lost": [["ped_granny"], ["fist"]], "meeting": [["ped_lady", "ped_girl"], ["wave", "cheer"]],
	"gate": [["ped_steward"], ["till", "wave"]], "board": [TRAVELLERS, ["bag", "stand", "phone2"]], "till": [["ped_clerk"], ["till"]], "shopper": [TRAVELLERS, ["reach", "stand"]],
	"barista": [["ped_barista"], ["work"]], "window": [["ped_grandpa", "ped_kid", "ped_girl", "ped_pilot"], ["behind", "stand", "wave"]], "cleaner": [["ped_worker"], ["cane"]],
	"steward": [["ped_steward"], ["clasp"]], "controller": [["ped_office", "ped_pilot", "ped_office"], ["work", "phone", "coffee"]], "watcher": [["ped_pilot"], ["behind"]],
	"teacher": [["ped_pilot"], ["akimbo"]], "mechanic": [["ped_mechanic"], ["work"]], "pilot": [["ped_pilot"], ["akimbo"]], "mime": [["ped_mime"], ["cheer"]],
	"chauffeur": [["ped_waiter"], ["tray"]], "worker": [["ped_worker"], ["clipboard", "carry"]], "officer": [["ped_guard"], ["till"]],
	"fire": [["ped_fire"], ["cross", "coffee", "lean"]], "spotter": [["ped_grandpa", "ped_tourist"], ["reach"]], "spotter2": [["ped_kid"], ["cheer"]], "customer": [["ped_courier"], ["stand"]]}
## people who sit: [kinds, poses, how high]
const SITS := {"sitter": [TRAVELLERS, ["sit", "slouch", "phone", "sit"], 0.49], "drinker": [["ped_business", "ped_pilot", "ped_lady"], ["sit"], 0.80], "rich": [["ped_mayor"], ["slouch"], 0.52],
	"student": [["ped_student", "ped_granny", "ped_skater"], ["desk"], 0.45], "guest": [TRAVELLERS, ["eat", "sit", "eat"], 0.48]}
## [model, its box, how far off you see it, how it's turned from the way the spot faces]
const THINGS := {"plant": ["plant", Vector3(0.5, 1.1, 0.5), 90.0, 0.0], "bin": ["trash_can", Vector3(0.45, 0.9, 0.45), 90.0, 0.0], "vending": ["vending_machine", Vector3(0.9, 1.85, 0.8), 160.0, 0.0],
	"cart": ["luggage_cart", Vector3(0.7, 1.0, 1.1), 110.0, 0.0], "bench": ["bench", Vector3(1.7, 0.48, 0.55), 90.0, 0.0], "drum": ["oil_drum", Vector3(0.6, 0.9, 0.6), 130.0, 0.0],
	"tyres": ["tyre_stack", Vector3(0.7, 0.8, 0.7), 130.0, 0.0], "chest": ["tool_chest", Vector3(0.75, 1.1, 0.5), 110.0, 0.0], "ladder": ["step_ladder", Vector3(0.6, 1.5, 0.9), 110.0, 0.0],
	"lockers": ["lockers", Vector3(1.2, 1.9, 0.5), 110.0, 0.0], "rope": ["rope_post", Vector3(0.3, 1.0, 0.3), 80.0, 0.0], "rack": ["pallet_rack", Vector3(2.7, 3.0, 1.0), 200.0, 0.0],
	"pallet": ["pallet_boxes", Vector3(1.2, 1.1, 1.2), 160.0, 0.0], "chair": ["cafe_chair", Vector3(0.45, 0.9, 0.45), 80.0, 0.0],
	"table": ["cafe_table", Vector3(0.8, 0.76, 0.8), 90.0, 0.0], "desk": ["school_desk", Vector3(0.7, 0.8, 0.6), 100.0, PI]}


static func _crowd(c: Dictionary, at: Vector3, reach: float) -> Dictionary:
	var e := {"at": at, "reach": reach, "who": []}
	c["airport_people"].append(e)
	return e


static func _who(_c: Dictionary, crowd: Dictionary, kind: String, at: Vector3, yaw: float, pose: String, rng: RandomNumberGenerator, seat := 0.0, hold := "") -> void:
	crowd["who"].append([kind, rng.randi() & 0xFFFFF, at, yaw, pose, seat, hold])


## Somebody or something at each of a model's spots.
static func _furnish(c: Dictionary, spots: Dictionary, crowd: Dictionary, rng: RandomNumberGenerator) -> void:
	for n: String in spots:
		var all: Array = spots[n]
		for i in all.size():
			var p: Vector3 = all[i][0]
			var yaw: float = all[i][1]
			if WHO.has(n):
				var w: Array = WHO[n]
				_who(c, crowd, w[0][(i + rng.randi() % (w[0] as Array).size()) % (w[0] as Array).size()] if (w[0] as Array).size() > 6 else w[0][i % (w[0] as Array).size()], p,
					yaw + rng.randf_range(-0.2, 0.2), w[1][i % (w[1] as Array).size()], rng)
			elif SITS.has(n):
				var w: Array = SITS[n]
				var h: float = w[2]
				if n in ["sitter", "drinker", "rich"]:
					p.y -= h - 0.05         # (those spots are on the seat)
				_who(c, crowd, w[0][rng.randi() % (w[0] as Array).size()], p, yaw, w[1][i % (w[1] as Array).size()], rng, h)
			elif THINGS.has(n):
				var w: Array = THINGS[n]
				City._prop(c, w[0], p, yaw + float(w[3]) + (rng.randf_range(-0.12, 0.12) if n in ["chair", "cart", "pallet", "drum", "chest"] else 0.0), w[1], w[2])
			elif n == "truck":
				Cars.parked(c["root"], "truck_fire" if i != 1 else "car_pickup", Color("#C8322E"), Vector3(p.x, 0, p.z), yaw)
			elif n == "forklift":
				Cars.parked(c["root"], "forklift", City.LIFTS[1], p, yaw)
			elif n == "dog":
				_who(c, crowd, "ped_dog", p, yaw, "leash", rng)


## What stands about at a gate.
static func _stand(c: Dictionary, z: float, rng: RandomNumberGenerator) -> void:
	var root: Node3D = c["root"]
	for e in [[-277.0, z - 17.2], [-277.0, z + 17.2], [-247.5, z + 3.0], [-247.0, z - 2.6], [-262.0, z + 17.0], [-262.0, z - 17.0]]:
		City._prop(c, "cone", Vector3(e[0] + rng.randf_range(-0.4, 0.4), 0, e[1]), rng.randf() * TAU, Vector3(0.36, 0.7, 0.36), 130.0)
	for k in 3:
		City._prop(c, "luggage_cart", Vector3(-255.0 - k * 1.7, 0, z + 5.0 + rng.randf_range(-0.2, 0.2)), PI / 2 + rng.randf_range(-0.2, 0.2), Vector3(1.1, 1.0, 0.7), 160.0)
	City._prop(c, "extinguisher", Vector3(-250.5, 0, z + 2.2), 0.0, Vector3(0.3, 0.7, 0.3), 90.0)
	Cars.parked(root, ["car_van", "truck_box", "car_pickup"][rng.randi() % 3], Color("#F2C230"), Vector3(-246.0, 0, z + 11.0), rng.randf_range(-0.1, 0.1))
	var cr := _crowd(c, Vector3(-258.0, 0, z), 20.0)
	_who(c, cr, "ped_worker", Vector3(-257.2, 0, z + 4.2), 0.9, "carry", rng)
	_who(c, cr, "ped_worker", Vector3(-244.6, 0, z), WEST, "wave", rng)
	if rng.randf() < 0.7:
		_who(c, cr, "ped_mechanic", Vector3(-257.8, 0, z - 5.7), 2.2, "work", rng)
		City._prop(c, "tool_chest", Vector3(-257.0, 0, z - 6.8), 0.4, Vector3(0.75, 1.1, 0.5), 110.0)


static func _apron_life(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var ga := _crowd(c, Vector3(-268.0, 0, 215.0), 32.0)
	_who(c, ga, "ped_pilot", Vector3(-265.2, 0, 197.6), 2.5, "clipboard", rng)
	_who(c, ga, "ped_student", Vector3(-264.2, 0, 196.9), -2.2, "scared", rng)
	_who(c, ga, "ped_mechanic", Vector3(-272.6, 0, 208.8), 0.9, "work", rng)
	_who(c, ga, "ped_kid", Vector3(-262.4, 0, 223.9), 1.2, "wave", rng)
	_who(c, ga, "ped_lady", Vector3(-261.6, 0, 223.0), 1.2, "phone2", rng)
	City._prop(c, "tool_chest", Vector3(-273.6, 0, 209.8), 1.2, Vector3(0.75, 1.1, 0.5), 110.0)
	City._prop(c, "step_ladder", Vector3(-271.8, 0, 210.6), 0.3, Vector3(0.6, 1.5, 0.9), 110.0)
	City._prop(c, "oil_drum", Vector3(-263.8, 0, 211.6), 0.0, Vector3(0.6, 0.9, 0.6), 130.0)
	var pad := _crowd(c, Vector3(-266.0, 0, 285.0), 30.0)
	_who(c, pad, "ped_business", Vector3(-262.6, 0, 243.9), 1.9, "phone", rng)
	_who(c, pad, "ped_pilot", Vector3(-263.4, 0, 250.6), 1.3, "clasp", rng)
	_who(c, pad, "ped_police", Vector3(-267.4, 0, 281.7), 1.1, "coffee", rng)
	_who(c, pad, "ped_police", Vector3(-266.6, 0, 282.9), 2.2, "cross", rng)
	_who(c, pad, "ped_tourist", Vector3(-266.2, 0, 301.0), 1.4, "map", rng)
	_who(c, pad, "ped_beach", Vector3(-266.0, 0, 302.6), 1.7, "point" if false else "akimbo", rng)
	Cars.parked(c["root"], "car_limo", Color("#15171C"), Vector3(-259.0, 0, 246.0), 0.1)
	Cars.parked(c["root"], "car_police", Color("#F1EEE6"), Vector3(-259.0, 0, 279.5), 2.9)
	for p in [Vector3(-279.0, 0, 294.0), Vector3(-265.0, 0, 294.0), Vector3(-279.0, 0, 276.4), Vector3(-279.0, 0, 311.4)]:
		City._prop(c, "cone", p, rng.randf() * TAU, Vector3(0.36, 0.7, 0.36), 130.0)
	# the movers' apron
	var mv := _crowd(c, Vector3(-250.0, 0, 90.0), 26.0)
	_who(c, mv, "ped_worker", Vector3(-233.0, 0, 86.0), WEST, "coffee", rng)
	_who(c, mv, "ped_guard", Vector3(-230.2, 0, 91.4), -PI / 2, "cross", rng)


# ------------------------------------------------------------------ beyond the runway

static func _west(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var root: Node3D = c["root"]
	Arch.put(c, "ap_radar", Vector3(-388.0, 0, -62.0), 0.6)
	Arch.put(c, "ap_drill", Vector3(-386.0, 0, -10.0), 0.5)
	var fuel := Arch.put(c, "ap_fuel", Vector3(-385.0, 0, 50.0), 0.0)
	assert(fuel != null)
	# the airship at its mast, nose to the wind
	Arch.put(c, "ap_mooring", Vector3(-385.0, 0, 106.0), 0.0)
	var yaw := 0.35
	Planes.parked(root, "air_blimp", Vector3(-385.0, 0, 106.0) - Basis(Vector3.UP, yaw) * Vector3(0, 0, -20.3), yaw)
	_hill(c, Vector3(-383.0, 0, 163.0), 15.0, 2.6)
	var hill := _crowd(c, Vector3(-383.0, 0, 163.0), 12.0)
	for e in [["ped_grandpa", -0.6, -0.8, "reach"], ["ped_tourist", 1.2, 0.6, "phone2"], ["ped_kid", 0.6, 2.2, "wave"], ["ped_granny", -1.6, 1.8, "sit"]]:
		var p := Vector3(-383.0 + e[1], 2.6, 163.0 + e[2])
		_who(c, hill, e[0], p, -PI / 2, e[3], rng, 0.47 if e[3] == "sit" else 0.0)
	City._prop(c, "bench", Vector3(-384.6, 2.58, 164.4), PI / 2, Vector3(1.7, 0.48, 0.55), 110.0)
	# balloons, about to go
	var field := [Vector3(-384.0, 0, 205.0), Vector3(-368.0, 0, 232.0), Vector3(-389.0, 0, 258.0)]
	for i in 3:
		Planes.parked(root, ["air_balloon", "air_balloon2", "air_balloon3"][i], field[i], [0.4, 2.0, -0.7][i])
		var cr := _crowd(c, field[i], 9.0)
		for k in 5:
			var a := k * TAU / 5.0 + rng.randf_range(-0.3, 0.3) + i
			var p: Vector3 = field[i] + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.8, 5.2)
			_who(c, cr, ["ped_kid", "ped_girl", "ped_lady", "ped_farmer", "ped_grandpa", "ped_parent", "ped_beach", "ped_mayor"][(k * 3 + i) % 8], p, atan2(p.x - field[i].x, p.z - field[i].z),
				["wave", "cheer", "phone2", "akimbo", "stand"][(k + i) % 5], rng)
	Cars.parked(root, "ice_cream", Color.WHITE, Vector3(-399.0, 0, 231.0), PI / 2)
	Cars.parked(root, "car_pickup", Color("#2C7A4B"), Vector3(-396.0, 0, 212.0), 1.2)
	Cars.parked(root, "car_wagon", Color("#7FC8A9"), Vector3(-398.0, 0, 246.0), 1.7)
	for e in [["cafe_table", -394.0, 237.5], ["cafe_table", -392.4, 226.0]]:
		City._prop(c, e[0], Vector3(e[1], 0, e[2]), 0.0, Vector3(0.8, 0.76, 0.8), 110.0)
		for k in 3:
			var a := k * TAU / 3.0 + 0.4
			City._prop(c, "cafe_chair", Vector3(e[1] + cos(a) * 0.75, 0, e[2] + sin(a) * 0.75), atan2(cos(a), sin(a)), Vector3(0.45, 0.9, 0.45), 80.0)
	# trees where no wing gets to
	for k in 60:
		var p := Vector2(rng.randf_range(-408.0, -400.0), rng.randf_range(-100.0, 318.0)) if k % 3 else Vector2(rng.randf_range(-408.0, -372.0), [rng.randf_range(278.0, 318.0), rng.randf_range(-108.0, -86.0)][k % 2])
		var free := true
		for q in [Vector2(-385, 106), Vector2(-386, -10), Vector2(-385, 50), Vector2(-384, 205), Vector2(-389, 258), Vector2(-399, 231), Vector2(-388, -62)]:
			free = free and p.distance_to(q) > (24.0 if q.y != 106.0 else 30.0) - (10.0 if q.x < -395.0 else 0.0)
		if free:
			City._prop(c, "tree", Vector3(p.x, 0, p.y), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 200.0)


## A little grassy hill to look over the fence from.
static func _hill(c: Dictionary, at: Vector3, r: float, h: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var n := 32
	for i in rings + 1:
		for k in n + 1:
			var t := float(i) / rings
			var a := TAU * k / n
			var y := h * (0.5 + 0.5 * cos(PI * clampf((t - 0.22) / 0.78, 0.0, 1.0))) - (0.02 if i == rings else 0.0)
			var w := 1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 5.0)
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a) * r * t * w, y, sin(a) * r * t * w))
	for i in rings:
		for k in n:
			var q := i * (n + 1) + k
			for v in [q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1]:
				st.add_index(v)
	st.generate_normals()
	var body := StaticBody3D.new()
	body.position = at
	body.set_meta("fixed", true)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Art.surface("grass", 4.0, Color(0.8, 0.9, 0.7))
	mi.set_meta("keep", true)
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape()
	body.add_child(cs)
	body.add_child(mi)
	c["root"].add_child(body)


# ------------------------------------------------------------------ the fence between town and field

static var _pale: ArrayMesh = null

## 4 m of palisade: posts, two rails, pointed pales.
static func _pales() -> ArrayMesh:
	if _pale != null:
		return _pale
	var st := SurfaceTool.new()
	var box := func(p: Vector3, s: Vector3) -> void:
		var b := BoxMesh.new()
		b.size = s
		st.append_from(b, 0, Transform3D(Basis(), p))
	box.call(Vector3(-2.0, 1.2, 0), Vector3(0.1, 2.4, 0.1))
	box.call(Vector3(-2.0, 2.43, 0), Vector3(0.14, 0.06, 0.14))
	for y in [0.45, 1.95]:
		box.call(Vector3(0, y, 0), Vector3(4.0, 0.06, 0.04))
	var tip := PrismMesh.new()
	tip.size = Vector3(0.07, 0.12, 0.012)
	for k in 24:
		var x := -1.88 + k * 0.1635
		box.call(Vector3(x, 1.18, 0.03), Vector3(0.07, 2.16, 0.012))
		st.append_from(tip, 0, Transform3D(Basis(), Vector3(x, 2.32, 0.03)))
	_pale = st.commit()
	return _pale


static func _pale_run(c: Dictionary, a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	# (each length by itself no longer than this: it falls over as a whole, pales and all)
	var n := maxi(1, int(ceil(l / 4.1)))
	var t := (b - a) / l
	var green := Art.flat(Color("#4E6E5C"), 0.5, 0.3)
	for k in n:
		var p := a + t * (k + 0.5) * l / n
		var basis := Basis(t, Vector3.UP, t.cross(Vector3.UP))
		var body := Art.solid(c["root"], p + Vector3(0, 1.2, 0), Vector3(l / n, 2.4, 0.1), null, basis, false)
		var mi := MeshInstance3D.new()
		mi.mesh = _pales()
		mi.material_override = green
		mi.position = Vector3(0, -1.2, 0)
		mi.scale = Vector3(l / n / 4.0, 1.0, 1.0)
		body.add_child(mi)


static func _fences(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	_pale_run(c, Vector3(-227.0, 0, -119.0), Vector3(-227.0, 0, -97.2))
	_pale_run(c, Vector3(-227.0, 0, 1.6), Vector3(-227.0, 0, 12.0))
	_pale_run(c, Vector3(-227.0, 0, 24.0), Vector3(-227.0, 0, 92.0))
	_pale_run(c, Vector3(-227.0, 0, 108.0), Vector3(-227.0, 0, 329.0))
	# the gate: a hut, a barrier that's up
	Art.solid(root, Vector3(-229.0, 1.2, 89.0), Vector3(1.8, 2.4, 1.8), Art.surface("plaster", 3.0, Color("#F4F1EA")))
	Art.mesh_box(root, Vector3(-229.0, 2.5, 89.0), Vector3(2.3, 0.16, 2.3), Art.flat(Color("#1F8A8A"), 0.5))
	Art.mesh_box(root, Vector3(-229.0, 1.6, 89.92), Vector3(1.2, 0.8, 0.05), Art.flat(Color("#23303A"), 0.1, 0.3))
	Art.mesh_box(root, Vector3(-228.08, 1.6, 89.0), Vector3(0.05, 0.8, 1.2), Art.flat(Color("#23303A"), 0.1, 0.3))
	for s in [-1.0, 1.0]:
		var z: float = 100.0 + s * 7.2
		Art.solid(root, Vector3(-227.0, 0.55, z), Vector3(0.4, 1.1, 0.4), Art.flat(Color("#F2C230"), 0.5))
		var up := Basis(Vector3.RIGHT, s * deg_to_rad(8.0))
		var from := root.get_child_count()
		for k in 6:
			Art.mesh_box(root, Vector3(-227.0, 1.1, z) + up * Vector3(0, 0.45 + k * 0.9, 0), Vector3(0.1, 0.9, 0.1), Art.flat(Color("#D8433A") if k % 2 == 0 else Color("#F4F1EA"), 0.5), up)
		var arm := Art.solid(root, Vector3(-227.0, 1.1, z) + up * Vector3(0, 2.7, 0), Vector3(0.12, 5.4, 0.12), null, up, false)
		City._is(arm, "metal", ["fall", 2.0, 14.0])
		Solids.drawn(arm, root, from)


# ------------------------------------------------------------------ the town's side

## Roads, car park, lawns with flags: what lies between the terminal and the town's first street.
static func landside(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7472
	var tar: Material = c["asphalt"]
	for r in [Rect2(-211.0, -101.0, 7.5, 195.0), Rect2(-203.5, -101.0, 26.5, 7.0), Rect2(-184.0, -94.0, 7.0, 188.0)]:
		City._flat(c, r, 0.018, tar)
	City._flat(c, Rect2(-200.0, -84.0, 16.0, 116.0), 0.018, tar)
	# kerbs round what's green
	var curb: Material = c["curb"]
	for e in [[-211.1, -101.0, 94.0], [-203.4, -94.0, 94.0], [-200.1, -84.0, 32.0], [-176.9, -101.0, 94.0]]:
		Art.mesh_box(root, Vector3(e[0], 0.05, (float(e[1]) + float(e[2])) * 0.5), Vector3(0.22, 0.12, float(e[2]) - float(e[1])), curb)
	for e in [[-101.1, -211.0, -177.0], [-93.9, -203.4, -184.0], [-84.1, -200.0, -184.0], [32.1, -200.0, -184.0]]:
		Art.mesh_box(root, Vector3((float(e[1]) + float(e[2])) * 0.5, 0.05, e[0]), Vector3(float(e[2]) - float(e[1]), 0.12, 0.22), curb)
	var m := Marks.new()
	var A := Marks.ASPHALT
	m.y = 0.03
	m.dash(Vector2(-207.2, -92.0), Vector2(-207.2, 92.0), 0.14, 3.0, 4.0, Marks.WHITE, A)
	for z in [-60.0, 20.0]:
		m.text("TAXI", Vector2(-209.2, z), Vector2(0, -1), 2.2, Marks.YELLOW, A, 0.13, 0.7)
	for x in range(6):
		m.fill(Rect2(-211.0 + x * 1.3, -50.0, 0.7, 4.0), Marks.WHITE, A)       # (over to the terminal)
	m.dash(Vector2(-180.5, -92.0), Vector2(-180.5, 92.0), 0.14, 3.0, 4.0, Marks.WHITE, A)
	var n := 42
	for row in [[-200.0, 1.0], [-184.0, -1.0]]:
		for k in n + 1:
			var z := -83.0 + k * 2.72
			m.line(Vector2(row[0], z), Vector2(float(row[0]) + float(row[1]) * 5.0, z), 0.12, Marks.WHITE, A)
	for z in [-70.0, -20.0, 20.0]:
		m.path([Vector2(-192.6, z), Vector2(-192.0, z - 1.0), Vector2(-191.4, z)], 0.18, Marks.WHITE, A)
		m.line(Vector2(-192.0, z - 1.0), Vector2(-192.0, z + 2.0), 0.18, Marks.WHITE, A)
	m.commit(root, 600.0)
	for row in [[-197.4, PI / 2], [-186.6, -PI / 2]]:
		for k in n:
			var taken := rng.randf() < 0.30
			var kind: String = Cars.pick(rng)
			var col := Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()])
			var off := rng.randf_range(-0.06, 0.06)
			if taken:
				Cars.parked(root, kind, col, Vector3(row[0], 0, -83.0 + (k + 0.5) * 2.72), float(row[1]) + off + (PI if k % 5 == 0 else 0.0))
	# a row of taxis, a bus, somebody who shouldn't be there
	for k in 4:
		Cars.parked(root, "car_taxi", Color("#F2C230"), Vector3(-209.7, 0, -78.0 + k * 6.4), 0.0)
	Cars.parked(root, "bus", Color("#D8455A"), Vector3(-209.4, 0, 6.0), 0.0)
	Cars.parked(root, "car_limo", Color("#15171C"), Vector3(-209.6, 0, -24.0), 0.02)
	Cars.parked(root, "car_police", Color("#F1EEE6"), Vector3(-209.6, 0, -36.0), 0.0)
	Arch.put(c, "ap_welcome", Vector3(-189.6, 0, 100.0), -PI / 2)
	# lamps, flags, trees and hedges down the middle
	var z := -88.0
	var k := 0
	while z < 90.0:
		City._prop(c, "street_lamp", Vector3(-201.8, 0, z), City._yaw_model(Vector3(-1, 0, 0)), Vector3(0.22, 4.6, 0.22), 200.0)
		if k % 2 == 0 and z < 84.0:
			City._prop(c, "tree", Vector3(-201.8, 0, z + 5.6), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 200.0)
		k += 1
		z += 11.2
	var flags := ["#D8433A", "#F2C230", "#1F8A8A", "#2F6FB5", "#F1EEE6", "#2C7A4B"]
	for q in 6:
		_flag(c, Vector3(-213.6, 0, -78.0 + q * 11.8) if false else Vector3(-198.0 + (q % 3) * 4.6, 0, 41.0 + (q / 3) * 4.0), Color(flags[q]))
	# an old hero on a pole, in a bed of flowers
	_monument(c, Vector3(-193.0, 0, 64.0), rng)
	var front := _crowd(c, Vector3(-213.5, 0, -40.0), 52.0)
	for e in [["ped_driver", -211.9, -76.0, -1.4, "lean", 0.0], ["ped_driver", -212.4, -70.6, 1.8, "coffee", 0.0], ["ped_driver", -212.6, -69.8, -1.0, "phone", 0.0],
			["ped_business", -213.0, -58.0, -PI / 2, "phone", 0.0], ["ped_granny", -212.6, -32.0, -PI / 2, "wave", 0.0], ["ped_tourist", -213.8, -12.0, -1.2, "map", 0.0], ["ped_parent", -213.4, 1.0, -PI / 2, "pram", 0.0],
			["ped_beach", -213.0, -47.0, 1.5, "cheer", 0.0], ["ped_steward", -214.4, -21.0, 0.4, "phone", 0.0], ["ped_steward", -215.0, -20.4, -2.4, "stand", 0.0], ["ped_police", -212.7, -37.8, 1.5, "clipboard", 0.0],
			["ped_mayor", -213.0, -25.6, -1.4, "wave", 0.0], ["ped_dog", -213.0, -88.0, 0.3, "leash", 0.0]]:
		_who(c, front, e[0], Vector3(e[1], 0.03, e[2]), e[3], e[4], rng, e[5])
	for q in 8:
		var zz := -90.0 + q * 11.6
		if q % 2 == 0:
			City._prop(c, "bench", Vector3(-215.6, 0.03, zz), City._yaw_model(Vector3(1, 0, 0)), Vector3(1.7, 0.48, 0.55), 110.0)
		else:
			City._prop(c, "luggage_cart", Vector3(-215.4, 0.03, zz), rng.randf() * TAU, Vector3(0.7, 1.0, 1.1), 110.0)
		City._prop(c, "trash_can", Vector3(-215.6, 0.03, zz + 2.4), 0.0, Vector3(0.45, 0.9, 0.45), 90.0)
	City._prop(c, "bus_stop", Vector3(-213.4, 0.0, 9.0), City._yaw_model(Vector3(1, 0, 0)), Vector3(2.8, 2.5, 1.3), 160.0)


static func _flag(c: Dictionary, p: Vector3, col: Color) -> void:
	var root: Node3D = c["root"]
	Art.solid(root, p + Vector3(0, 4.0, 0), Vector3(0.12, 8.0, 0.12), Art.flat(Color("#F4F1EA"), 0.4, 0.3))
	City._cyl(root, p + Vector3(0, 8.06, 0), 0.1, 0.1, 0.12, Art.flat(Color("#E8C15A"), 0.3, 0.7), Basis(), 10)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for y in 2:
			var x := i * 0.22
			st.set_smooth_group(0)
			st.add_vertex(Vector3(x + 0.06, -y * 1.15 - x * 0.05, sin(x * 3.4) * 0.12 * (0.3 + x)))
	for i in 8:
		var q := i * 2
		for v in [q, q + 2, q + 1, q + 1, q + 2, q + 3]:
			st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Art.both_sides(Art.flat(col, 0.8))
	mi.position = p + Vector3(0, 7.9, 0)
	mi.rotation.y = 0.5
	root.add_child(mi)


static func _monument(c: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var root: Node3D = c["root"]
	var stone := Art.surface("stone", 2.0, Color(0.92, 0.9, 0.86))
	for e in [[5.2, 0.32, 0.16], [2.2, 0.9, 0.45]]:
		City._cyl(root, at + Vector3(0, e[2], 0), e[0], e[0], e[1], stone, Basis(), 32)
	for e in [[5.2, 0.32], [2.2, 0.9]]:      # (the round bed, the block in the middle)
		var stand := StaticBody3D.new()
		stand.position = at + Vector3(0, float(e[1]) * 0.5, 0)
		var cs := CollisionShape3D.new()
		var drum := CylinderShape3D.new()
		drum.radius = e[0]
		drum.height = e[1]
		cs.shape = drum
		stand.add_child(cs)
		root.add_child(stand)
	City._cyl(root, at + Vector3(0, 0.33, 0), 4.9, 4.9, 0.08, Art.flat(Color("#4A3A2A"), 1.0), Basis(), 32)
	for k in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.5, 4.7)
		var p := at + Vector3(cos(a) * r, 0.36, sin(a) * r)
		c["planted"].append([&"poppy_a" if (k / 6) % 2 == 0 else &"daisy_a", p, a, 0.60 + 0.05 * (k % 5), Color.WHITE])
	var pole := Basis(Vector3.BACK, 0.10)
	var from := root.get_child_count()
	City._cyl(root, at + Vector3(-0.25, 3.0, 0), 0.10, 0.16, 5.0, Art.flat(Color("#8D99AE"), 0.35, 0.7), pole, 12)
	var plane := Planes.proxy("air_biplane", Color("#F2C230"))
	plane.name = "Hero"
	plane.set_meta("keep", true)
	plane.transform = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.30) * Basis(Vector3.BACK, 0.35), at + Vector3(-0.5, 4.6, 0))
	root.add_child(plane)
	var holds := Art.solid(root, at + Vector3(-0.25, 3.0, 0), Vector3(0.3, 5.0, 0.3), null, pole, false)
	City._is(holds, "metal", ["fall", 4.0, 420.0])
	Solids.drawn(holds, root, from)
	Art.mesh_box(root, at + Vector3(0, 0.62, 2.22), Vector3(1.7, 0.42, 0.06), Art.flat(Color("#C9A04A"), 0.3, 0.7))
	var l := Art.label(root, at + Vector3(0, 0.62, 2.26), "SHE FLEW ONCE", 40, Color("#2B2F36"), false)
	l.outline_size = 0
	City._fade(l, 40.0)


# ------------------------------------------------------------------ once the town's people are there

static func people(c: Dictionary, ppl: Node3D) -> void:
	for e in c.get("airport_people", []):
		var cr = ppl.add_place(e["at"], e["reach"])
		for w in e["who"]:
			ppl.add_at(cr, w[0], w[1], w[2], w[3], w[4], w[5], w[6])
