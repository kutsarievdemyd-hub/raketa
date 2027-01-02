## Races, for a day off: against the clock and against Dash (of DASH & DENT REMOVALS), whose ghost knows the way. Every
## island has some, by road, by sea and in the air. At the start of each stands a man of cloth dancing on a fan; whoever
## stops in the box of light beside him and honks gets a three, two, one - and so does everybody else who's in there.
## In the air it's the first ring that starts the clock. Then it's from gate to gate; what's driven, and whether it's
## still the same one at the end, is nobody's business.
## Everybody keeps the time for themselves (whoever's sitting in the same car shares it); the host only passes on that
## somebody's honked, and how somebody's done. Best times and medals: Career.data["races"].
## What stands there: tools/make_races.py. The way Dash goes is worked out, not driven: along the roads as Roads.path
## has them, as fast through the bends as his tyres hold.
extends Node3D

const Arch = preload("res://scripts/arch.gd")
const CarModel = preload("res://scripts/car_model.gd")
const Career = preload("res://scripts/career.gd")
const Fx = preload("res://scripts/fx.gd")
const Isle = preload("res://scripts/isle.gd")
const Meadow = preload("res://scripts/meadow.gd")
const Roads = preload("res://scripts/roads.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")

const SEA := -1.2
## [what it's called by in the save, its name, "road"/"sea"/"air", how fast Dash is at most (m/s), the way: the start, what's on
## the way, the finish (x, z; in the air x, m above what's below, z), where the stand is if not on the right of the start: x, z, yaw]
const COURSES := [
	["rush_hour", "Rush Hour", "road", 20.0, [[-134, 201.3], [122, 201.3], [154, 169], [154, -22], [122, -54.7], [-134, -54.7], [-166, -22], [-166, 169], [-134, 201.3]]],
	["this_way_up", "This Way Up", "road", 20.0, [[58, -118.7], [74, -118.7], [90, -86], [122, -54.7], [154, -22], [122, 9.3], [90, 41], [58, 73.3], [26, 105], [-6, 137.3], [-38, 169], [-6, 201.3], [26, 233], [58, 265.3], [90, 297], [122, 329.3], [190, 329.3]], [61, -111.7, -0.2]],
	["dough_rally", "The Dough Rally", "road", 24.0, [[330, 204], [410, 229], [468, 271], [415, 284], [431, 327], [471, 356], [461, 383], [511, 432], [644, 459], [773, 415], [715, 323], [580, 322], [513, 282], [410, 225], [330, 202]]],
	["crate_escape", "The Crate Escape", "road", 24.0, [[792, 26], [792, 10], [760, -6], [696, -6], [664, 26], [664, 90], [696, 122], [728, 154], [696, 186], [620, 190], [545, 305], [473, 240], [330, 203]]],
	["couch_to_1k", "Couch To 1K", "road", 27.0, [[-592, 300], [-592, 212], [-592, 20], [-590, -204], [-870, -317], [-925, -262]]],
	["hay_fever", "Hay Fever", "road", 25.0, [[-700, 82], [-800, 71], [-955, 37], [-1113, 27], [-1173, -22], [-1035, -136], [-915, -115], [-859, -6], [-805, 72], [-700, 86]]],
	["uphill_struggle", "Uphill Struggle", "road", 22.0, [[-918.5, -351.5], [-1002, -375], [-1131, -314], [-1185, -340], [-1360, -332], [-1380, -442], [-1272, -444]], [-915.5, -341.3, -1.08]],
	["route_66", "Route 66 And A Half", "road", 30.0, [[-348, 355], [-376, 357], [-513, 425], [-601, 512], [-690, 613], [-782, 697], [-904, 738], [-1144, 679], [-1318, 600], [-1424, 448], [-1496, 276], [-1528, 150], [-1490, 32], [-1414, -82], [-1275, -197], [-1131, -314], [-1002, -375], [-901, -342], [-783, -266], [-656, -231], [-541, -188], [-456, -159], [-348, -151]]],
	["shell_shocked", "Shell Shocked", "road", 22.0, [[60, 914], [-8, 914], [-67, 919], [-148, 900], [-187, 830], [-103, 776], [-40, 824], [24, 850], [88, 850], [152, 850], [194, 848], [269, 818], [306, 758]]],
	["factor_fifty", "Factor Fifty", "road", 26.0, [[-268, -700], [-268, -860], [-580, -720], [-268, -604], [-268, -700]]],
	["snow_problem", "Snow Problem", "road", 23.0, [[722, -576], [834, -576], [1050, -760], [866, -1080], [595, -790], [642, -612], [674, -576], [722, -576]]],
	["burnt_rubber", "Burnt Rubber", "road", 26.0, [[760, 646], [860, 646], [1125, 900], [953, 1113], [640, 900], [660, 646], [760, 646]], [764, 651.9, -0.2]],
	["wake_up_call", "The Wake-Up Call", "sea", 17.0, [[25, -262], [-30, -300], [-100, -330], [-165, -300], [-220, -325], [-205, -372], [-130, -375], [-20, -355], [80, -345], [155, -362], [205, -375], [195, -415], [120, -425], [35, -400], [-5, -350], [-5, -300], [25, -262]]],
	["sofa_so_good", "Sofa, So Good", "sea", 17.0, [[-10, -772], [35, -795], [80, -775], [93, -735], [100, -700], [130, -700], [148, -665], [146, -600], [115, -560], [70, -535], [48, -555], [35, -590], [70, -630], [90, -680], [55, -715], [10, -690], [-12, -730], [-10, -772]]],
	["wreck_the_halls", "Wreck The Halls", "sea", 17.0, [[20, 735], [-20, 680], [-120, 650], [-250, 690], [-300, 790], [-275, 900], [-230, 1000], [-160, 1090], [-60, 1130], [22, 1150]]],
	["hot_tub", "Hot Tub Time Trial", "sea", 17.0, [[545, 690], [530, 760], [525, 860], [555, 980], [620, 1080], [720, 1170], [830, 1215], [950, 1210], [1060, 1160], [1150, 1080], [1185, 1020]]],
	["ice_to_meet", "Ice To Meet You", "sea", 17.0, [[790, -440], [870, -440], [960, -470], [1040, -540], [1130, -600], [1165, -700], [1160, -800], [1130, -900], [1110, -1000], [1060, -1100]]],
	["hoop_dreams", "Hoop Dreams", "air", 50.0, [[-330, 45, -240], [-200, 45, -330], [0, 35, -330], [180, 45, -360], [330, 60, -330], [470, 60, -200], [600, 55, -60], [720, 70, 60], [700, 45, 230], [560, 60, 480], [330, 45, 470], [100, 40, 450], [-120, 45, 470], [-290, 55, 430], [-332, 35, 260], [-332, 22, 120]], [-296, 24, 1.3]],
	["plane_silly", "Plane Silly", "air", 50.0, [[-330, 45, 420], [-450, 50, 500], [-620, 40, 480], [-760, 32, 330], [-900, 26, 250], [-1050, 18, 170], [-1200, 45, 120], [-1360, 60, 30], [-1400, 60, -150], [-1330, 60, -330], [-1200, 60, -430], [-1040, 45, -350], [-920, 38, -262], [-740, 40, -200], [-600, 40, -190]], [-360, 200, -1.3]],
	["ring_of_fire", "The Ring Of Fire", "air", 50.0, [[560, 60, 600], [700, 60, 560], [860, 60, 570], [1010, 60, 640], [1120, 60, 760], [1170, 55, 920], [1110, 60, 1080], [960, 60, 1150], [800, 60, 1110], [710, 78, 990], [740, 80, 880], [840, 50, 880], [946, 45, 946]], [607, 658, 2.2]],
	["peak_performance", "Peak Performance", "air", 50.0, [[640, 56, -440], [800, 63, -430], [980, 76, -480], [1110, 93, -620], [1150, 109, -800], [1100, 125, -980], [1000, 130, -1095], [905, 117, -1090], [868, 58, -1000], [858, 31, -920], [822, 45, -810], [788, 54, -690], [748, 36, -570], [718, 25, -440]], [716, -500, 0.6]],
]
const FEEL := {"road": [7.0, 6.0, 8.0], "sea": [7.0, 5.0, 6.0], "air": [15.0, 6.0, 6.0]}     # m/s²: round a bend, pulling away, braking
const WIDE := {"road": 8.6, "sea": 9.5, "air": 17.0}          # how far off a gate's middle still counts
const HOOP := {"road": 7.6, "sea": 8.2, "air": 15.0}
const APART := {"road": 115.0}
const BOX := {"road": 4.6, "sea": 8.0}
const PAR := [1.0, 1.22, 1.55]                      # gold, silver, bronze: times what Dash needs
const MEDALS := ["", "BRONZE", "SILVER", "GOLD"]
const WORTH := [0, 100, 250, 600]
const PAINT := [Color("#FFF6E5"), Color("#C98A55"), Color("#CBD5E1"), Color("#FFC93C")]
const STEP := 3.0
const EARLY := 3.0                                  # s, for whoever sets off before it's time

var world: Node = null
var on := -1                    # the one you're in,
var phase := ""                 # "count" or "run"
var time := 0.0                 # (less than 0: how long till they're off)
var gate := 0                   # the next one
var split := 0.0                # how far behind Dash at the last one, and when that was
var split_t := -10.0
var late := 0.0                 # what's been added for being early
var box := -1                   # the one whose box you're standing in
var result := {}                # how the last one went, and when
var result_t := -100.0
var _way: Array = []            # what's worked out for each: line, when, gates, gold
var _stand: Array = []          # {"man", "mat", "fan": its item, "name", "best", "air"}
var _boxes: Array = []
var _hoops: Array[MeshInstance3D] = []
var _dash := {}                 # way -> Node3D
var _was := Vector3.INF
var _off := 0.0
var _age := 0.0
var _beep := 0
var _pop := 1.0
var _todo := 0

static var _shapes := {}


# ---------------------------------------------------------------- what stands there

static func build(c: Dictionary) -> void:
	if not Arch.has("ra_road"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 6006
	var me := (load("res://scripts/races.gd") as GDScript).new() as Node3D
	me.name = "Races"
	(c["root"] as Node).add_child(me)
	c["races"] = me
	for k in COURSES.size():
		me._put(c, k, rng)


## Where it starts, and which way.
static func start(k: int) -> Array:
	var e: Array = COURSES[k]
	var a: Array = e[4][0]
	var b: Array = e[4][1]
	var up := 1 if e[2] == "air" else 0
	var p := Vector3(a[0], 0, a[1 + up])
	var d := (Vector3(b[0], 0, b[1 + up]) - p).normalized()
	if e[2] == "road":
		p += Vector3(-d.z, 0, d.x) * Roads.LANE
		p.y = maxf(0.0, _ground(p.x, p.z))
	else:
		p.y = SEA if e[2] == "sea" else maxf(_ground(p.x, p.z), SEA) + float(a[1])
	return [p, d]


static func _ground(x: float, z: float) -> float:
	return Isle.height(x, z)


func _put(c: Dictionary, k: int, rng: RandomNumberGenerator) -> void:
	var e: Array = COURSES[k]
	var s := start(k)
	var p: Vector3 = s[0]
	var d: Vector3 = s[1]
	var right := Vector3(-d.z, 0, d.x)
	var way: String = e[2]
	var at := p + right * (5.3 if way == "road" else 9.0) + d * (1.0 if way == "road" else 3.0)
	var yaw := atan2(right.x, right.z) - 0.5
	if e.size() > 5:
		at = Vector3(e[5][0], 0, e[5][1])
		yaw = e[5][2]
	at.y = maxf(0.0, _ground(at.x, at.z)) if way != "sea" else SEA
	var from := Smash.items.size()
	var it := Arch.put(c, "ra_" + {"road": "road", "sea": "sea", "air": "sky"}[way], at, yaw, {"far": 260.0})
	Sites.fill(c, it["spots"], at, 30.0, rng)
	if way != "sea":
		Meadow.lay(at, yaw, PackedFloat32Array([-1.5, -0.3, 2.8, 1.0]))
		c["no_grass"].append(Rect2(at.x - 2.5, at.z - 2.5, 5.0, 5.0))
	var st := {"fan": (load("res://scripts/lift.gd"))._named(from, "Fan"), "board": (load("res://scripts/lift.gd"))._named(from, "Board"), "air": 1.0, "at": at}
	# the man of cloth
	var man := MeshInstance3D.new()
	man.mesh = _man()
	var foot: Array = it["spots"]["fan"][0]
	man.transform = Transform3D(Basis(Vector3.UP, float(foot[1])), foot[0])
	man.custom_aabb = AABB(Vector3(-5.5, -1.2, -5.5), Vector3(11, 7.5, 11))
	man.visibility_range_end = 420.0
	man.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m: String in ["keep", "own_range"]:
		man.set_meta(m, true)
	man.set_meta("smash", -1)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tubeman.gdshader")
	mat.set_shader_parameter("cloth", {"road": Color("#2878D8"), "sea": Color("#FFC21F"), "air": Color("#E5483B")}[way])
	mat.set_shader_parameter("age", float(k) * 7.3)
	man.material_override = mat
	add_child(man)
	st["man"] = man
	st["mat"] = mat
	for w: String in ["name", "best"]:
		var spot: Array = it["spots"][w][0]
		var l := Label3D.new()
		l.font = preload("res://scripts/ui.gd").bold()
		l.font_size = 64
		l.outline_size = 0
		l.pixel_size = 0.0038 if w == "name" else 0.0024
		var t: String = e[1]
		if w == "name":
			var wide := l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * l.pixel_size
			l.pixel_size *= minf(1.0, 1.86 / wide)
			l.text = t
			l.modulate = Color("#FFF6E5")
		else:
			l.modulate = Color("#FFC93C")
		l.position = spot[0]
		l.rotation.y = float(spot[1]) + PI
		l.visibility_range_end = 70.0
		l.set_meta("keep", true)
		l.set_meta("own_range", true)
		add_child(l)
		st[w] = l
	_stand.append(st)
	_way.append({})
	# the box they start in
	var b: MeshInstance3D = null
	if way != "air":
		b = light(_band(float(BOX[way]), 1.15), 2.0, Color("#4BE0C8"))
		b.position = p + Vector3(0, -0.12, 0)
		b.visibility_range_end = 220.0
	else:
		b = light(hoop("air"), 0.0, Color("#4BE0C8"))
		b.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p)
		b.visibility_range_end = 2600.0
	b.visible = false
	add_child(b)
	_boxes.append(b)


static func light(mesh: Mesh, kind: float, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("keep", true)
	m.set_meta("own_range", true)
	m.set_meta("smash", -1)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hoop.gdshader")
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("tint", col)
	mat.set_shader_parameter("half_round", mesh.get_meta("half", 10.0))
	m.material_override = mat
	return m


## A band bent into a hoop: a whole one in the air, otherwise one that stands on its feet.
static func hoop(way: String) -> ArrayMesh:
	if _shapes.has(way):
		return _shapes[way]
	var r: float = HOOP[way]
	var whole := way == "air"
	var dip := 0.0 if whole else asin(1.6 / r)      # (its feet are in the ground: it isn't level everywhere)
	var a0 := -PI / 2 if whole else -dip
	var a1 := PI * 1.5 if whole else PI + dip
	var half := r * (a1 - a0) * 0.5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var n := 64
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		for side in 2:
			# (a little wider open towards whoever's coming)
			var rr := r + (0.55 if side == 1 else 0.0) * (1.0 if not whole else 1.8)
			v.append(Vector3(cos(a) * rr, sin(a) * rr, 0.28 if side == 1 else -0.28))
			uv.append(Vector2(side, half * 2.0 * i / n))
		if i > 0:
			var b := (i - 1) * 2
			ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	_shapes[way] = _solid(v, uv, ix, half)
	return _shapes[way]


static func _band(r: float, h: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var n := 48
	for i in n + 1:
		var a := TAU * i / n
		for side in 2:
			v.append(Vector3(cos(a) * r, h * side - 0.5 * (1 - side), sin(a) * r))
			uv.append(Vector2(side, r * a))
		if i > 0:
			var b := (i - 1) * 2
			ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	return _solid(v, uv, ix, 10.0)


static func _solid(v: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, half: float) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.set_meta("half", half)
	return m


## The man of cloth: rings round a middle line that the shader bends (shaders/tubeman.gdshader).
static func _man() -> ArrayMesh:
	if _shapes.has("man"):
		return _shapes["man"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var tube := func(long: float, rows: int, round_: int, who: float, wide: Callable, paint: Callable) -> void:
		for j in rows + 1:
			var h := long * j / rows
			var r: float = wide.call(h)
			for i in round_ + 1:
				var a := TAU * i / round_
				var d := Vector3(cos(a), 0, sin(a))
				v.append(d * r)
				n.append(d)
				col.append(paint.call(h, a))
				uv.append(Vector2(float(i) / round_, h))
				uv2.append(Vector2(h, who))
				if i > 0 and j > 0:
					var b := v.size() - 1
					var c := b - round_ - 1
					ix.append_array([c - 1, b - 1, b, c - 1, b, c])
	var none := Color(1, 1, 1, 0)
	var ink := Color("#15171B")
	var cream := Color("#FFF6E5")
	# (his face looks to -Z, at -PI/2: two big eyes and a grin, all of it paint)
	var face := func(h: float, a: float) -> Color:
		var x := wrapf(a + PI / 2, -PI, PI) * 0.42
		for s: float in [-1.0, 1.0]:
			var e := Vector2(x - s * 0.17, (h - 4.52) * 0.85)
			if e.distance_to(Vector2(s * -0.03, -0.03)) < 0.055:
				return ink
			if e.length() < 0.125:
				return cream
		var m := Vector2(x, h - 4.22)
		if absf(m.x) < 0.24 and m.y < 0.10 and m.y > -0.17 + m.x * m.x * 3.0:
			return cream if m.y > 0.035 else ink
		if h > 5.05 or absf(h - 2.55) < 0.09:
			return cream
		return none
	tube.call(5.2, 104, 48, 0.0, func(h: float) -> float: return 0.30 + 0.12 * smoothstep(0.0, 1.0, h) - 0.03 * smoothstep(3.7, 4.0, h) if h < 5.0 else 0.39 + 0.05 * (h - 5.0) * 5.0, face)
	for s: float in [-1.0, 1.0]:
		tube.call(1.75, 18, 12, s, func(h: float) -> float: return 0.17 - 0.035 * h, func(h: float, _a: float) -> Color: return cream if h > 1.45 else none)
	# hair: streamers out of the top of his head
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var t := Vector3(-d.z, 0, d.x) * 0.07
		var b := v.size()
		for j in 4:
			for side: float in [-1.0, 1.0]:
				v.append(d * (0.40 + 0.10 * j) + t * side)
				n.append(d)
				col.append(cream)
				uv.append(Vector2.ZERO)
				uv2.append(Vector2(5.18 + 0.17 * j, 0.0))
			if j > 0:
				var q := b + (j - 1) * 2
				ix.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_shapes["man"] = mesh
	return mesh


# ---------------------------------------------------------------- the way

## Everything about course `k`: {"line": points STEP apart, "when": when Dash is at each (s), "gates": [[middle, which way]…], "at": where on the
## line each of those is, "long": m, "gold": s}. Worked out when it's first asked for.
func way(k: int) -> Dictionary:
	if not (_way[k] as Dictionary).is_empty():
		return _way[k]
	var e: Array = COURSES[k]
	var sort: String = e[2]
	var raw := PackedVector3Array()
	var marks := PackedInt32Array()
	if sort == "road":
		var via: Array = e[4]
		var from := Vector3(via[0][0], 0, via[0][1])
		var head := Vector3(via[1][0], 0, via[1][1]) - from
		for i in range(1, via.size()):
			var to := Vector3(via[i][0], 0, via[i][1])
			var bit := Roads.path(from, to, head.normalized(), 45.0)
			if bit.size() < 2:
				push_warning("races: no road from %v to %v (%s)" % [from, to, e[0]])
				return {}
			for q in bit:
				if raw.is_empty() or raw[raw.size() - 1].distance_to(q) > 0.05:
					raw.append(q)
			from = raw[raw.size() - 1]
			head = from - raw[raw.size() - 2]
	else:
		var pts := PackedVector3Array()
		for q: Array in e[4]:
			if sort == "sea":
				pts.append(Vector3(q[0], SEA, q[1]))
			else:
				pts.append(Vector3(q[0], maxf(_ground(q[0], q[2]), SEA) + float(q[1]), q[2]))
		for i in pts.size() - 1:
			marks.append(raw.size())
			var a := pts[maxi(i - 1, 0)]
			var d := pts[mini(i + 2, pts.size() - 1)]
			var n := maxi(4, int(pts[i].distance_to(pts[i + 1]) / 4.0))
			for j in n:
				raw.append(pts[i].cubic_interpolate(pts[i + 1], a, d, float(j) / n))
		marks.append(raw.size())
		raw.append(pts[pts.size() - 1])
	# points at even steps, and the corners a little rounder than the lanes have them
	var cum := PackedFloat32Array([0.0])
	for i in range(1, raw.size()):
		cum.append(cum[i - 1] + raw[i].distance_to(raw[i - 1]))
	var long := cum[cum.size() - 1]
	var count := int(long / STEP) + 1
	var line := PackedVector3Array()
	var j := 0
	for i in count:
		var s := long * i / (count - 1)
		while j < raw.size() - 2 and cum[j + 1] < s:
			j += 1
		line.append(raw[j].lerp(raw[j + 1], clampf((s - cum[j]) / maxf(cum[j + 1] - cum[j], 0.001), 0.0, 1.0)))
	for pass_ in 3 if sort == "road" else 1:
		var next := line.duplicate()
		for i in range(1, count - 1):
			next[i] = line[i - 1] * 0.25 + line[i] * 0.5 + line[i + 1] * 0.25
		line = next
	if sort == "road":
		# (Dash keeps well clear of whatever's parked at the kerb: more in the middle than others would)
		var lane := line.duplicate()
		for i in count:
			var d := (lane[mini(i + 2, count - 1)] - lane[maxi(i - 2, 0)])
			line[i] = lane[i] - Vector3(-d.z, 0, d.x).normalized() * 1.2 * smoothstep(0.0, 6.0, minf(i, count - 1 - i))
	# how fast: what the bends allow, what the engine manages, what the brakes do
	var f: Array = FEEL[sort]
	var top: float = e[3]
	var pace := PackedFloat32Array()
	for i in count:
		var a := line[maxi(i - 2, 0)]
		var b := line[i]
		var c := line[mini(i + 2, count - 1)]
		var u := Vector2(b.x - a.x, b.z - a.z)
		var w := Vector2(c.x - b.x, c.z - b.z)
		var turn := absf(u.angle_to(w)) if u.length() > 0.1 and w.length() > 0.1 else 0.0
		pace.append(top if turn < 0.002 else minf(top, sqrt(float(f[0]) * (u.length() + w.length()) * 0.5 / turn)))
	pace[0] = top if sort == "air" else 1.0
	for i in range(1, count):
		pace[i] = minf(pace[i], sqrt(pace[i - 1] ** 2 + 2.0 * float(f[1]) * (1.05 - 0.8 * pace[i - 1] / top) * STEP))
	for i in range(count - 2, 0, -1):
		pace[i] = minf(pace[i], sqrt(pace[i + 1] ** 2 + 2.0 * float(f[2]) * STEP))
	var when := PackedFloat32Array([0.0])
	for i in range(1, count):
		when.append(when[i - 1] + line[i].distance_to(line[i - 1]) / maxf(0.5, (pace[i] + pace[i - 1]) * 0.5))
	# the gates
	var idx := PackedInt32Array()
	if sort == "road":
		var n := maxi(4, roundi(long / float(APART["road"])))
		for i in n:
			idx.append(roundi((count - 1) * float(i + 1) / n))
	else:
		for i in range(1, marks.size()):
			idx.append(clampi(roundi((count - 1) * cum[marks[i]] / long), 0, count - 1))
	var gates: Array = []
	for i in idx:
		var d := line[mini(i + 2, count - 1)] - line[maxi(i - 2, 0)]
		d.y = 0.0
		d = d.normalized()
		var p := line[i]
		if sort == "road":
			p -= Vector3(-d.z, 0, d.x) * 1.0       # (the middle of the road)
		gates.append([p, d])
	_way[k] = {"line": line, "when": when, "gates": gates, "at": idx, "long": long, "gold": when[count - 1]}
	return _way[k]


## What it takes (s): 3 gold, 2 silver, 1 bronze.
func par(k: int, medal: int) -> float:
	return float(way(k).get("gold", 60.0)) * float(PAR[3 - medal])


static func book(k: int) -> Array:
	Career._load()
	var b = Career.data.get("races", {}).get(COURSES[k][0])
	return [float(b[0]), int(b[1])] if b is Array else [0.0, 0]


static func golds() -> int:
	var n := 0
	for k in COURSES.size():
		n += 1 if book(k)[1] == 3 else 0
	return n


static func clock(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]


# ---------------------------------------------------------------- off we go

func _me():
	return world.local_player() if world != null else null


func _here(p) -> Vector3:
	return p.vehicle.global_position if p.seat >= 0 and p.vehicle != null and is_instance_valid(p.vehicle) else p.global_position


## Does what they're in go with the race?
static func fits(way_: String, v) -> bool:
	if v == null:
		return false
	match way_:
		"sea":
			return v.kind in ["boat", "ship"]
		"air":
			return v.kind == "plane"
	return v.kind in ["truck", "car", "bike"]


func _physics_process(delta: float) -> void:
	if world == null or _way.is_empty():
		return
	if _todo < _way.size():
		if Roads.ready():      # (one after the other, behind the loading card as far as that goes)
			way(_todo)
			_write(_todo)
			_todo += 1
		return
	var me = _me()
	if me == null or not world.free_roam:
		if on >= 0:
			stop()
		box = -1
		return
	var p := _here(me)
	if on >= 0:
		_run(me, p, delta)
	else:
		_look_round(me, p)
	_was = p


## Not in a race: is there one to be had here?
func _look_round(me, p: Vector3) -> void:
	box = -1
	if me.seat < 0 or me.vehicle == null:
		return
	for k in COURSES.size():
		var sort: String = COURSES[k][2]
		if not fits(sort, me.vehicle):
			continue
		var at: Vector3 = _boxes[k].position
		if sort == "air":
			if me.seat == 0 and _was != Vector3.INF and _through([at, start(k)[1]], sort, _was, p):
				_begin(k, 0.0)
				gate = 1 if (way(k)["gates"] as Array).is_empty() else 0
				_ping(0.0)
			continue
		if Vector2(at.x - p.x, at.z - p.z).length() < float(BOX[sort]) and absf(at.y - p.y) < 5.0 and absf(me.vehicle.speed) < 3.0:
			box = k


## They honk (player.gd): in a box that means they want to race.
func honked() -> void:
	if world == null or not world.free_roam:
		return
	var me = _me()
	if on >= 0 and phase == "run" and me != null and me.seat == 0:
		# (back in the box, and from the start again)
		_look_round(me, _here(me))
	if box >= 0 and me != null and me.seat == 0 and phase != "count":
		world.request_race("go", box, 0.0)


## Host: is that so?
func asked(id: int, what: String, k: int, secs: float) -> void:
	if k < 0 or k >= COURSES.size():
		return
	if what == "go":
		var v = world.vehicle_of(id)
		if v == null or v.global_position.distance_to(_boxes[k].position) > 14.0:
			return
	world._event_all("race", [what, k, id, secs])


func told(what: String, k: int, id: int, secs: float) -> void:
	var me = _me()
	if me == null or not world.free_roam:
		return
	if what == "go":
		var at: Vector3 = _boxes[k].position
		if me.seat >= 0 and fits(COURSES[k][2], me.vehicle) and _here(me).distance_to(at) < float(BOX[COURSES[k][2]]) + 4.0:
			_begin(k, -3.0)
	elif what == "done" and id != multiplayer.get_unique_id():
		var who = world.players.get(id)
		if who != null and not (me.seat >= 0 and me.vehicle == world.vehicle_of(id)):
			world.voice.note("%s: %s in %s" % [who.pname, COURSES[k][1], clock(secs)], 5.0)


func _begin(k: int, t: float) -> void:
	on = k
	time = t
	phase = "run" if t >= 0.0 else "count"
	gate = 0
	late = 0.0
	_off = 0.0
	split_t = -10.0
	result = {}
	box = -1
	_beep = 4


func stop() -> void:
	on = -1
	phase = ""


func _run(me, p: Vector3, delta: float) -> void:
	var w := way(on)
	var sort: String = COURSES[on][2]
	time += delta
	if phase == "count":
		var n := ceili(-time)
		if n < _beep and n > 0:
			_beep = n
			world.sfx.play("bell", -6.0, 0.84)
		var at: Vector3 = _boxes[on].position
		if late == 0.0 and Vector2(at.x - p.x, at.z - p.z).length() > float(BOX[sort]) + 1.0:
			late = EARLY
			world.sfx.play("trombone", -8.0, 1.2)
			_say("race_early")
		if time < 0.0:
			return
		phase = "run"
		time += late
		world.sfx.play("bell", -3.0, 1.68)
		world.sfx.play("whistle", -10.0, 1.1)
	var gates: Array = w["gates"]
	if gate < gates.size() and _was != Vector3.INF and _through(gates[gate], sort, _was, p):
		var his: float = w["when"][w["at"][gate]]
		split = time - his
		split_t = time
		gate += 1
		_ping(float(gate) / gates.size())
		if gate >= gates.size():
			_done(me)
			return
	# gone somewhere else altogether?
	var next: Vector3 = gates[gate][0]
	var before: Vector3 = gates[gate - 1][0] if gate > 0 else _boxes[on].position
	var q := Geometry3D.get_closest_point_to_segment(p, before, next)
	_off = _off + delta if q.distance_to(p) > (260.0 if sort == "road" else 420.0) or me.seat < 0 else 0.0
	if _off > 25.0 or time > par(on, 1) * 2.2 + 40.0:
		_say("race_over")
		world.sfx.play("lose", -8.0)
		stop()


## From `a` to `b`: was that through (or near enough)?
func _through(g: Array, sort: String, a: Vector3, b: Vector3) -> bool:
	if a.distance_to(b) > 12.0:
		return false        # (they've been put somewhere)
	var q := Geometry3D.get_closest_point_to_segment(g[0], a, b)
	var d: Vector3 = q - (g[0] as Vector3)
	var ahead: Vector3 = g[1]
	if absf(d.dot(ahead)) > 1.5:
		return false
	if sort == "air":
		return d.length() < float(WIDE[sort])
	return Vector2(d.x, d.z).length() < float(WIDE[sort]) and absf(d.y) < 9.0


func _ping(much: float) -> void:
	world.sfx.play("chimes", -9.0, 0.9 + 0.5 * much)
	_pop = 0.0
	if _hoops.size() > 2:
		_hoops[2].transform = _hoops[0].transform
		_hoops[2].mesh = _hoops[0].mesh


func _done(me) -> void:
	var k := on
	var secs := time
	var medal := 0
	for m: int in [1, 2, 3]:
		if secs <= par(k, m):
			medal = m
	var was := book(k)
	var pay: int = maxi(0, int(WORTH[medal]) - int(WORTH[was[1]]))
	var better: bool = was[0] <= 0.0 or secs < float(was[0])
	if better or medal > int(was[1]):
		if not Career.data.has("races"):
			Career.data["races"] = {}
		Career.data["races"][COURSES[k][0]] = [secs if better else was[0], maxi(medal, was[1])]
	if pay > 0:
		Career.earn(pay)
	else:
		Career.save()
	_write(k)
	result = {"k": k, "secs": secs, "medal": medal, "pay": pay, "best": better, "was": was[0]}
	result_t = _age
	stop()
	world.sfx.play("win" if medal >= 2 else "cash" if medal == 1 else "lose", -6.0)
	if medal == 3:
		Fx.balls(self, _here(me) + Vector3(0, 2.0, 0), [Color("#FFC93C"), Color("#2BB3A3"), Color("#E5483B"), Color("#FFF6E5")], 26, 0.09, 6.0)
	_say(["race_none", "race_bronze", "race_silver", "race_gold"][medal])
	if me.seat == 0 or me.vehicle == null:
		world.request_race("done", k, secs)


func _say(group: String) -> void:
	world.voice.radio(group, world.voice.pick(group), true)


func _write(k: int) -> void:
	var b := book(k)
	var t := "DASH  %s" % clock(par(k, 3))
	if b[0] > 0.0:
		t += "    YOU  %s" % clock(b[0])
	(_stand[k]["best"] as Label3D).text = t


# ---------------------------------------------------------------- what's to be seen

func _process(delta: float) -> void:
	_age += delta
	if world == null or _stand.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	for st: Dictionary in _stand:
		var man: MeshInstance3D = st["man"]
		var fan: Dictionary = Smash.items[st["fan"]]
		var d := eye.distance_to(st["at"])
		if d > 430.0:
			continue
		var full := 0.0 if fan["broken"] else 1.0
		st["air"] = move_toward(st["air"], full, delta * 0.55)
		st["age"] = float(st.get("age", d)) + delta * lerpf(0.25, 1.0, st["air"])
		var mat: ShaderMaterial = st["mat"]
		mat.set_shader_parameter("age", st["age"])
		mat.set_shader_parameter("air", st["air"])
		man.visible = true
		for w: String in ["name", "best"]:
			(st[w] as Label3D).visible = not Smash.items[st["board"]]["broken"]
	var me = _me()
	var free: bool = world.free_roam and me != null
	var v = me.vehicle if free and me.seat >= 0 else null
	for k in _boxes.size():
		var sort: String = COURSES[k][2]
		_boxes[k].visible = free and on < 0 and _todo >= _way.size() and (sort != "air" or fits("air", v) and v.global_position.y > 6.0)
	_draw_gates(delta)
	_draw_dash(eye)


func _draw_gates(delta: float) -> void:
	if on < 0 and _pop >= 1.0:
		for h in _hoops:
			h.visible = false
		return
	if _hoops.is_empty():
		for i in 3:
			_hoops.append(light(hoop("road"), 0.0, Color("#FFD23F") if i != 1 else Color("#FFF6E5")))
			add_child(_hoops[i])
	_pop = minf(1.0, _pop + delta * 2.2)
	(_hoops[2].material_override as ShaderMaterial).set_shader_parameter("pop", _pop)
	_hoops[2].visible = _pop < 1.0
	for i in 2:
		var h := _hoops[i]
		h.visible = false
		if on < 0:
			continue
		var gates: Array = way(on)["gates"]
		if gate + i >= gates.size():
			continue
		var g: Array = gates[gate + i]
		var sort: String = COURSES[on][2]
		h.visible = true
		h.mesh = hoop(sort)
		h.transform = Transform3D(Basis(Vector3.UP, atan2(-g[1].x, -g[1].z)), g[0])
		var mat := h.material_override as ShaderMaterial
		mat.set_shader_parameter("kind", 1.0 if gate + i == gates.size() - 1 else 0.0)
		mat.set_shader_parameter("half_round", h.mesh.get_meta("half"))
		mat.set_shader_parameter("strong", 1.0 if i == 0 else 0.45)


## Dash: where he'd be by now.
func _draw_dash(eye: Vector3) -> void:
	for s: String in _dash:
		_dash[s].visible = false
	if on < 0:
		return
	var w := way(on)
	var sort: String = COURSES[on][2]
	var d: Node3D = _dash.get(sort)
	if d == null:
		d = ghost(sort)
		add_child(d)
		_dash[sort] = d
	var line: PackedVector3Array = w["line"]
	var when: PackedFloat32Array = w["when"]
	var t := maxf(0.0, time)
	if t >= when[when.size() - 1] + 0.6:
		return
	var i := clampi(when.bsearch(t) - 1, 0, line.size() - 2)
	var k := clampf((t - when[i]) / maxf(when[i + 1] - when[i], 0.001), 0.0, 1.0)
	var at := line[i].lerp(line[i + 1], k)
	var a := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
	var b := line[mini(i + 3, line.size() - 1)] - line[mini(i + 1, line.size() - 2)]
	var fwd := a.normalized().lerp(b.normalized(), k * 0.5 + 0.25).normalized()
	var turn := wrapf(atan2(-b.x, -b.z) - atan2(-a.x, -a.z), -PI, PI)
	var lean := clampf(turn * {"road": -0.25, "sea": 1.2, "air": 5.0}[sort], -0.9, 0.9)
	if sort == "sea":
		at.y += 0.10 + 0.06 * sin(_age * 2.0)
		fwd = (fwd + Vector3(0, 0.07, 0)).normalized()
	d.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.BACK, lean), at)
	d.visible = eye.distance_to(at) < 900.0


static func ghost(sort: String) -> Node3D:
	var root := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/holo.gdshader")
	mat.render_priority = 2
	var body: Node3D = null
	if sort == "sea":
		body = MeshInstance3D.new()
		body.mesh = Arch.book("bt_speed").whole
	else:
		body = CarModel.make("car_van" if sort == "road" else "air_biplane", Color.WHITE, true)
	root.add_child(body)
	for m in body.find_children("*", "GeometryInstance3D", true, false) + [body]:
		if m is GeometryInstance3D:
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				m.visible = false
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 0.0
	root.set_meta("keep", true)
	return root
