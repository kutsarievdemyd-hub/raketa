## THE DEEP END, the lido on the lawn in the north-east: puts up what tools/make_lido.py made and makes its water wet. It
## slows whoever's in it, floats what's thrown into it, and carries people down the slide; and whoever lands in it from
## high enough gets their points from the jury. Everybody sees the same points. (Granny's never happy. With a lorry she is.)
extends Node

const Achievements = preload("res://scripts/achievements.gd")
const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const City = preload("res://scripts/city.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")

const AT := Vector3(313.0, 0.0, -59.0)
const LAND := Rect2(291.4, -106.0, 42.0, 103.4)
const DECK := 1.3                 # m: how high the terrace is
const WATER := 1.15               # where the water stands
const MAIN := Rect2(4.0, -13.0, 25.0, 12.5)       # the pools, in the terrace's own measures (x north, y west)
const KIDS := Rect2(-16.0, -11.0, 9.0, 7.0)
const TOWER := Vector2(35.0, -6.75)
const PLANK := Rect2(27.2, -3.95, 1.7, 0.9)       # the end of the springboard
const REACH := 90.0

var world: Node = null
var _cards: Array[Label3D] = []
var _until := 0.0
var _wet := {}                    # who (or what) is in the water: their number -> true
var _fell := 0.0                  # how fast the local mover was falling
var _ring := Vector4(0, 0, 100, 0)  # the last splash on the water: where, how long ago, how big
var _spun := 0.0                  # how far they've turned since they left the ground
var _yaw := 0.0
var _way := PackedVector3Array()  # down the slide
var _run := PackedFloat32Array()  # how far along each point of it is
var _slide := PackedInt32Array()  # its pieces, in the book of what breaks
var _on := -1.0                   # how far down the local mover is (-1: not on it)
var _fast := 0.0
var _water: ShaderMaterial
var _light: ShaderMaterial
var _wait := 0.0


## Where something of the terrace's is in the world, and the way it looks (0: at the street; PI / 2: south; PI: at the hills).
static func at(x: float, y: float, z := 0.0) -> Vector3:
	return AT + Vector3(-y, z, -x)


static func yaw(a := 0.0) -> float:
	return PI / 2 + a


static func build(c: Dictionary) -> void:
	if not Arch.has("li_deck"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1936
	Sites.clear(c, LAND.grow(1.0))
	c["no_grass"].append(Rect2(AT.x - 12.2, AT.z - 44.2, 29.4, 76.4))
	c["no_grass"].append(Rect2(AT.x - 18.4, AT.z - 9.3, 6.4, 22.6))
	c["no_grass"].append(Rect2(AT.x - 15.0 + 0.0, AT.z + 48.3 - 7.2, 30.0, 14.4))
	c["no_grass"].append(Rect2(AT.x - 20.2, AT.z - 27.2, 8.2, 4.9))
	# from the pavement to the door, and the way in for deliveries
	City._flat(c, Rect2(AT.x - 21.9, AT.z + 2.0 - 5.0, 3.8, 10.0), 0.02, c["paving"])
	City._flat(c, Rect2(AT.x - 21.9, AT.z - 27.1, 2.2, 4.8), 0.018, c["asphalt"])
	var me := (load("res://scripts/lido.gd") as GDScript).new() as Node
	me.name = "Lido"
	Arch.put(c, "li_deck", at(0, 0), yaw())
	_fill(c, Arch.put(c, "li_gate", at(-2.0, 15.0), yaw()), at(-2.0, 15.0), rng)
	Arch.put(c, "li_tower", at(TOWER.x, TOWER.y, DECK), yaw())
	var n := Smash.items.size()
	var slide: Dictionary = Arch.put(c, "li_slide", at(0, 0, DECK), yaw())
	for i in range(n, Smash.items.size()):
		me._slide.append(i)
	me._ways(slide["spots"]["slide"])
	for x: float in [11.4, 22.8]:
		Arch.put(c, "li_cabins", at(x, -16.1, DECK), yaw())
	_fill(c, Arch.put(c, "li_chair", at(16.5, -14.15, DECK), yaw()), at(16.5, -14.15, DECK), rng)
	_fill(c, Arch.put(c, "li_kiosk", at(38.6, 5.2, DECK), yaw(PI)), at(38.6, 5.2, DECK), rng)
	Arch.put(c, "li_shroom", at(-11.5, -7.5, DECK - 0.55), yaw())
	Arch.put(c, "li_rules", at(3.4, 9.6, DECK), yaw())
	Arch.put(c, "li_court", at(-48.3, 0.0), yaw())
	me._jury(c, Arch.put(c, "li_judges", at(15.0, 2.3, DECK), yaw(PI)), rng)
	_guests(c, rng)
	me._water_in(c)
	(c["root"] as Node).add_child(me)
	c["lido"] = me


static func _fill(c: Dictionary, put: Dictionary, p: Vector3, rng: RandomNumberGenerator) -> void:
	Sites.fill(c, put["spots"], p, 14.0, rng)


## Everybody who's there, and what they brought.
static func _guests(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var crowd: Dictionary = Airport._crowd(c, at(8.0, -2.0, DECK), 44.0)
	# on their backs: where, looking which way, who
	var k := 0
	for e: Array in [[-28.6, -9.5, -PI / 2, "ped_beach"], [-28.6, -7.6, -PI / 2, "ped_lady"], [-28.6, -4.2, -PI / 2, ""], [-28.6, -2.3, -PI / 2, "ped_beach"], [-28.6, 1.2, -PI / 2, "ped_tourist"], [-28.6, 3.1, -PI / 2, ""], [-21.6, -2.0, -PI / 2, "ped_beach"], [-21.6, -0.2, -PI / 2, "ped_chef"], [36.4, -12.6, PI / 2, "ped_beach"], [36.4, -14.4, PI / 2, ""],
			[30.2, 8.6, PI, "ped_beach"], [32.0, 8.6, PI, "ped_mayor"], [9.6, 9.0, PI, "ped_business"], [11.4, 9.0, PI, "ped_beach"], [14.6, 9.0, PI, ""], [16.4, 9.0, PI, "ped_nun"]]:
		var bed: Dictionary = Arch.put(c, "li_bed", at(e[0], e[1], DECK), yaw(e[2]))
		if e[3] != "":
			var s: Array = bed["spots"]["lie"][0]
			Airport._who(c, crowd, e[3], s[0], s[1], ["sleep", "slouch"][k % 2], rng, 0.40)
		k += 1
	for e: Array in [[-29.2, -8.55, "a"], [-29.2, -3.25, "b"], [-29.2, 2.15, "a"], [31.1, 9.4, "b"], [10.5, 9.8, "a"], [15.5, 9.8, "b"], [36.4, 9.2, "a"], [40.4, 9.6, "b"], [-22.4, -1.1, "b"], [37.2, -13.5, "a"]]:
		Arch.put(c, "li_shade_" + String(e[2]), at(e[0], e[1], DECK), rng.randf() * TAU)
	# in the water (it comes up to here): nobody has to swim, one can stand
	for e: Array in [["ped_beach", 9.0, -10.6, 0.4, "wave"], ["ped_business", 12.6, -6.2, -1.2, "phone"], ["ped_granny", 18.2, -11.6, 0.2, "akimbo"], ["ped_beach", 20.8, -2.6, -2.4, "cheer"], ["ped_punk", 13.8, -2.9, 1.9, "whee"], ["ped_biker", 22.4, -8.7, 2.9, "cross"]]:
		Airport._who(c, crowd, e[0], at(e[1], e[2], 0.04), yaw(e[3]), e[4], rng)
	for e: Array in [["ped_kid", -13.4, -9.2, 0.6, "cheer"], ["ped_girl", -9.2, -9.4, 2.2, "whee"], ["ped_kid", -9.4, -5.4, 2.8, "wave"]]:
		Airport._who(c, crowd, e[0], at(e[1], e[2], DECK - 0.55), yaw(e[3]), e[4], rng)
	Airport._who(c, crowd, "ped_grandpa", at(-11.9, -7.0, DECK - 0.55), yaw(0.7), "map", rng)       # (his paper's wet, too)
	# up and about
	for e: Array in [["ped_parent", -11.0, -2.6, PI, "film"], ["ped_waiter", 8.0, 7.6, 2.4, "tray"], ["ped_beach", 34.6, 3.0, PI / 2, "eat"], ["ped_guard", 1.6, 3.4, -0.4, "point"], ["ped_skater", 30.9, -13.4, 0.9, "scared"], ["ped_beach", 32.4, 1.0, -PI / 2, "coffee"],
			["ped_tourist", 23.6, 1.6, PI, "film"], ["ped_worker", 24.6, 18.4, -0.8, "clipboard"]]:
		Airport._who(c, crowd, e[0], at(e[1], e[2], DECK if e[2] < 12.0 else 0.0), yaw(e[3]), e[4], rng)
	for e: Array in [["flamingo", 25.8, -11.4, WATER, 3.0], ["flamingo", 7.4, -4.4, WATER, 3.0], ["armchair", 17.2, -5.6, WATER, 32.0], ["cafe_table", 34.2, 7.4, DECK, 12.0], ["cafe_chair", 33.3, 7.4, DECK, 5.0], ["cafe_chair", 35.1, 7.4, DECK, 5.0],
			["trash_can", 41.6, 4.0, DECK, 9.0], ["trash_can", 2.0, 11.0, DECK, 9.0], ["suitcase", 8.4, 9.4, DECK, 9.0], ["bench", 33.6, -14.6, DECK, 24.0], ["bench", -23.0, 10.6, DECK, 24.0], ["bench", -19.6, 10.6, DECK, 24.0], ["mop_bucket", -5.6, 3.8, DECK, 5.0],
			["wet_floor", -3.4, 2.2, DECK, 2.0], ["stroller", -7.4, -1.8, DECK, 8.0], ["plant", -25.4, 10.6, DECK, 12.0], ["plant", -16.8, 10.6, DECK, 12.0], ["bicycle", -14.0, 19.4, 0.0, 12.0], ["bicycle", -14.9, 19.5, 0.0, 12.0]]:
		Precinct._put(c, e[0], at(e[1], e[2], e[3]), yaw(PI) if e[0] in ["bench", "wet_floor"] else rng.randf() * TAU, e[4])
	# palms in tubs, and somewhere to sit round them
	for e: Array in [[-30.0, -14.6, 0], [-23.4, -12.4, 1], [-19.4, -14.8, 0], [-22.4, -5.6, 2], [-5.0, -14.6, 1], [-5.4, 7.4, 2], [19.8, 5.8, 1], [30.6, -15.0, 0], [42.0, -15.0, 1], [42.2, -4.0, 2], [42.2, 10.2, 0], [30.6, 3.4, 2]]:
		Arch.put(c, "li_tub", at(e[0], e[1], DECK), rng.randf() * TAU)
		if c.has("planted"):
			c["planted"].append([[&"palm_b", &"palm_a", &"datepalm"][e[2]], at(e[0], e[1], DECK + 0.55), rng.randf() * TAU, rng.randf_range(0.5, 0.62), Color(rng.randf_range(0.95, 1.05), 1.0, 0.95)])
	for e: Array in [["ped_lady", -23.4, -11.3, 0.2, "sit"], ["ped_grandpa", -22.2, -6.7, PI, "coffee"], ["ped_tourist", 30.6, 2.3, PI, "eat"]]:
		Airport._who(c, crowd, e[0], at(e[1], e[2], DECK), yaw(e[3]), e[4], rng, 0.42 if e[4] == "sit" else 0.0)
	# chess, with what was in the lorry (the lamp's the king; it's in check from the bathtub)
	for e: Array in [["stool", 0, 1, 5.0], ["stool", 1, 1, 5.0], ["stool", 3, 1, 5.0], ["stool", 4, 3, 5.0], ["armchair", 0, 0, 32.0], ["flamingo", 1, 0, 3.0], ["lamp", 4, 0, 6.0], ["grandfather_clock", 3, 0, 40.0], ["cafe_chair", 1, 6, 5.0], ["cafe_chair", 2, 4, 5.0], ["cafe_chair", 5, 6, 5.0],
			["cafe_chair", 6, 6, 5.0], ["bathtub", 4, 6, 80.0], ["wardrobe", 7, 7, 70.0], ["fridge", 0, 7, 60.0], ["cactus", 5, 7, 6.0]]:
		Precinct._put(c, e[0], at(-24.0 + 0.8 * float(e[1]), 3.0 + 0.8 * float(e[2]), DECK + 0.016), yaw(PI if int(e[2]) < 4 else 0.0) + PI, e[3])
	for e: Array in [["ped_grandpa", -21.2, 1.7, 0.0, "akimbo"], ["ped_teacher", -20.6, 9.9, PI, "phone2"]]:
		Airport._who(c, crowd, e[0], at(e[1], e[2], DECK), yaw(e[3]), e[4], rng)
	# tennis: somebody had the net away, and somebody else had five sofas to deliver
	var other: Dictionary = Airport._crowd(c, at(-48.3, 0.0), 18.0)
	for i in 5:
		Precinct._put(c, "couch", at(-48.3 + 2.15 * (i - 2), 0.0, 0.035), yaw() + rng.randf_range(-0.05, 0.05), 45.0)
	Airport._who(c, other, "mover4", at(-46.4, 0.1, 0.035), yaw(PI), "sleep", rng, 0.42)
	for e: Array in [["ped_jogger", -50.0, 10.6, PI, "akimbo"], ["ped_lady", -46.4, -10.8, 0.0, "fist"], ["ped_office", -55.0, 0.4, -PI / 2, "point"]]:
		Airport._who(c, other, e[0], at(e[1], e[2], 0.035), yaw(e[3]), e[4], rng)
	for e: Array in [["step_ladder", -54.6, 0.4], ["trash_can", -41.4, 13.4]]:
		Precinct._put(c, e[0], at(e[1], e[2], 0.035), rng.randf() * TAU, 8.0)
	for p: Vector2 in [Vector2(-37.0, 10.5), Vector2(-37.4, 3.0), Vector2(-36.6, -6.0), Vector2(-36.8, -14.0), Vector2(-20.0, 16.5), Vector2(-26.5, 17.0), Vector2(14.0, 16.4), Vector2(33.0, 16.8), Vector2(40.0, 16.4)]:
		if c.has("planted"):
			c["planted"].append([[&"lime_b", &"birch_b", &"maple_a"][int(absf(p.x)) % 3], at(p.x, p.y), rng.randf() * TAU, rng.randf_range(0.66, 0.86), Color(rng.randf_range(0.94, 1.04), 1.0, 0.95)])
	for e: Array in [[-33.6, 12.4], [44.8, 12.6], [-15.4, 13.8], [10.6, 13.8]]:
		City._prop(c, "street_lamp", at(e[0], e[1]), yaw(), Vector3(0.25, 4.0, 0.25), 160.0)


## Three who know what a splash is.
func _jury(c: Dictionary, put: Dictionary, rng: RandomNumberGenerator) -> void:
	var crowd: Dictionary = Airport._crowd(c, at(15.0, 2.3, DECK), 5.0)
	var who := ["ped_mayor", "ped_chef", "ped_granny"]
	for i in 3:
		var s: Array = put["spots"]["judge"][i]
		Airport._who(c, crowd, who[i], s[0], s[1], "sit", rng, 0.46)
	for s: Array in put["spots"]["card"]:
		var l := Label3D.new()
		l.font = preload("res://scripts/ui.gd").bold()
		l.font_size = 96
		l.pixel_size = 0.0034
		l.outline_size = 0
		l.modulate = Color("#1D2733")
		l.text = "?"
		l.position = s[0]
		l.rotation.y = float(s[1]) + PI
		l.visibility_range_end = 80.0
		l.set_meta("keep", true)
		l.set_meta("own_range", true)
		(c["root"] as Node).add_child(l)
		_cards.append(l)


func _ways(points: Array) -> void:
	var far := 0.0
	for i in points.size():
		var p: Vector3 = points[i][0]
		if i > 0:
			far += p.distance_to(_way[i - 1])
		_way.append(p)
		_run.append(far)


func _water_in(c: Dictionary) -> void:
	_water = ShaderMaterial.new()
	_water.shader = load("res://shaders/pool.gdshader")
	_light = ShaderMaterial.new()
	_light.shader = load("res://shaders/caustics.gdshader")
	for r: Rect2 in [MAIN, KIDS]:
		var floor_: float = 0.056 if r == MAIN else DECK - 0.545
		for e: Array in [[_water, WATER, 420.0], [_light, floor_, 75.0]]:
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(r.size.y, r.size.x)
			mi.mesh = pm
			mi.material_override = e[0]
			mi.position = at(r.get_center().x, r.get_center().y, e[1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = e[2]
			mi.set_meta("keep", true)
			mi.set_meta("own_range", true)
			(c["root"] as Node).add_child(mi)
		# whatever's loose floats: the water pushes back until it's out of it
		var a := Area3D.new()
		a.name = "Water"
		a.collision_layer = 0
		a.collision_mask = 16 | 64
		a.monitorable = false
		a.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
		a.gravity_direction = Vector3.UP
		a.gravity = 3.0
		a.linear_damp_space_override = Area3D.SPACE_OVERRIDE_COMBINE
		a.linear_damp = 2.6
		a.angular_damp_space_override = Area3D.SPACE_OVERRIDE_COMBINE
		a.angular_damp = 2.0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(r.size.y, WATER - 0.12 - (floor_ - 0.02), r.size.x)
		cs.shape = sh
		a.add_child(cs)
		a.position = at(r.get_center().x, r.get_center().y, (WATER - 0.12 + floor_ - 0.02) * 0.5)
		(c["root"] as Node).add_child(a)


## How deep somebody whose feet are at `p` stands in the water (0: they don't).
static func depth(p: Vector3) -> float:
	if p.y > WATER or p.y < -0.5:
		return 0.0
	var q := Vector2(AT.z - p.z, AT.x - p.x)
	return WATER - p.y if MAIN.has_point(q) or KIDS.has_point(q) else 0.0


func _ready() -> void:
	process_physics_priority = 20         # (after the movers have taken their step)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var me = world.local_player()
	if me != null:
		_mover(me, delta)
	if _ring.z < 8.0 and _water != null:
		_ring.z += delta
		_water.set_shader_parameter("ring", _ring)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.1
	if _until > 0.0 and world.time > _until:
		_until = 0.0
		for l in _cards:
			l.text = "?"
	if _light != null:
		_light.set_shader_parameter("night", 1.0 if Arch._night else 0.0)
	for p in world.players.values():
		if is_instance_valid(p):
			p.chute = _near_way(p.global_position) if not p.is_local else _on >= 0.0
	if multiplayer.is_server():
		_vehicles()


func _near_way(p: Vector3) -> bool:
	if _way.is_empty() or absf(p.x - AT.x) > 12.0 or absf(p.z - AT.z) > 12.0 or p.y < DECK + 0.2:
		return false
	for i in range(2, _way.size(), 2):
		if _way[i].distance_squared_to(p) < 0.5:
			return true
	return false


func _mover(me, delta: float) -> void:
	var p: Vector3 = me.global_position
	if me.vehicle != null or absf(p.x - AT.x) > REACH or absf(p.z - AT.z) > REACH:
		me.wade = 0.0
		_on = -1.0
		_fell = 0.0
		return
	if _on >= 0.0:
		_down(me, delta)
		return
	var deep := depth(p)
	if me.is_on_floor() and deep <= 0.0:
		_fell = 0.0
		_spun = 0.0
	elif me.velocity.y < 0.0:
		_fell = maxf(_fell, -me.velocity.y)
	_spun += absf(wrapf(me.yaw - _yaw, -PI, PI)) if not me.is_on_floor() else 0.0
	_yaw = me.yaw
	if deep > 0.25:
		if me.wade <= 0.0:
			if _fell > 3.0:
				world.request_dive(p, _fell, _spun / TAU, me.grab_item >= 0)
			_fell = 0.0
			_spun = 0.0
		me.wade = clampf(deep / 1.1, 0.0, 1.0)
		if me.velocity.y < -2.0:
			me.velocity.y = move_toward(me.velocity.y, -2.0, 60.0 * delta)
	else:
		me.wade = 0.0
	# the plank's got a mind of its own
	var q := Vector2(AT.z - p.z, AT.x - p.x)
	if PLANK.has_point(q) and me.velocity.y > 3.0 and p.y > DECK + 0.9 and p.y < DECK + 1.35 and me.velocity.y < 7.5:
		me.velocity.y = 8.6
		world.sfx.play("boing" if world.sfx.stream("boing") != null else "jump", -6.0, 0.7)
	if _way.size() > 2 and me.is_on_floor() and p.distance_squared_to(_way[1]) < 0.55 and me.grab_item < 0 and not me.stunned and _whole():
		_on = _run[1]
		_fast = 2.2


func _whole() -> bool:
	for i in _slide:
		if Smash.items[i]["broken"]:
			return false
	return true


## Down it goes, whatever one does with one's hands.
func _down(me, delta: float) -> void:
	var i := clampi(_run.bsearch(_on), 1, _way.size() - 1)
	var d := (_way[i] - _way[i - 1]).normalized()
	_fast = clampf(_fast + (-d.y * 14.0 - 0.10 * _fast - 0.35) * delta, 2.0, 10.5)
	_on += _fast * delta
	if _on >= _run[-1] or me.stunned or me.vehicle != null or not _whole():
		_on = -1.0
		me.velocity = d * _fast + Vector3.UP * 0.6
		_fell = maxf(3.2, _fast * 0.8)
		return
	i = clampi(_run.bsearch(_on), 1, _way.size() - 1)
	var to := (_way[i] - _way[i - 1]).normalized()
	me.global_position = _way[i - 1].lerp(_way[i], (_on - _run[i - 1]) / maxf(0.001, _run[i] - _run[i - 1])) + Vector3(0, 0.03, 0)
	me.velocity = to * _fast
	me.yaw += wrapf(atan2(-to.x, -to.z) - atan2(-d.x, -d.z), -PI, PI)


## Host: what drives into it, stops being in a hurry.
func _vehicles() -> void:
	for v in world.vehicles:
		if v == null or not is_instance_valid(v):
			continue
		var p: Vector3 = v.global_position
		if absf(p.x - AT.x) > 24.0 or absf(p.z - AT.z) > 50.0:
			continue
		var id: int = v.get_instance_id()
		var deep := depth(p + Vector3(0, -0.25, 0))
		if deep > 0.1:
			if not _wet.has(id):
				_wet[id] = true
				var fast: float = v.linear_velocity.length()
				world._event_all("splash", [Vector3(p.x, WATER, p.z), 2.4])
				if fast > 2.5:
					world._event_all("dive", [Vector3(p.x, WATER, p.z), 10.0, 10.0, 10.0, 0])
			v.linear_velocity *= 0.86
			v.angular_velocity *= 0.9
		elif deep <= 0.0 and p.y > DECK + 0.4:
			_wet.erase(id)


## Host: what somebody gets who came down at `fast` m/s, having turned `turns` times on the way.
static func marks(fast: float, turns: float, with_something: bool, rng: RandomNumberGenerator) -> Array:
	var k := 1.0 + 6.2 * clampf(fast / 16.4, 0.0, 1.0) + minf(turns, 2.0) * 1.3 + (1.0 if with_something else 0.0)
	var out := []
	for off: float in [rng.randf_range(-0.6, 0.4), rng.randf_range(-0.2, 0.9), -3.0]:
		out.append(snappedf(clampf(k + off, 0.5, 10.0), 0.5))
	return out


## Everybody: the cards go up. (`who`: whose mover it was, 0: a vehicle.)
func judged(where: Vector3, a: float, b: float, c: float, who: int) -> void:
	var say := []
	for x: float in [a, b, c]:
		say.append("%.1f" % x if x < 10.0 else "10")
	for i in _cards.size():
		_cards[i].text = say[i]
	_until = world.time + 9.0
	if _water != null:
		_ring = Vector4(where.x, where.z, 0.0, clampf((a + b) / 14.0, 0.2, 1.4))
		_water.set_shader_parameter("ring", _ring)
	if who == 0:
		var me = world.local_player()
		if me != null and me.vehicle != null and me.seat == 0 and me.vehicle.global_position.distance_to(where) < 9.0:
			Achievements.unlock("deep_end")
	elif who == multiplayer.get_unique_id():
		world.voice.note("%s, %s, and %s from Granny." % say, 4.0)
		if c >= 5.0:
			Achievements.unlock("granny_claps")
