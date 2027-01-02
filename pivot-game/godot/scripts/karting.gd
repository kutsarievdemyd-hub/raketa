## TURN! TURN! TURN!, the kart track on the lawn between the city and its hills: puts up what tools/make_karting.py
## made, and keeps the time. Whoever crosses the line at a wheel (any wheel) is on a lap; it counts if they went all
## the way round. Everybody has a clock of their own, and nobody's ever beaten Granny.
extends Node

const Achievements = preload("res://scripts/achievements.gd")
const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Career = preload("res://scripts/career.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")

const AT := Vector3(312.0, 0.0, 267.0)
const LAND := Rect2(290.6, 211.0, 42.0, 112.0)
const PAINTS := ["#D3222A", "#2E6FD8", "#FFC93C", "#2AA79B", "#F1EEE6", "#23262C"]
const GRANNY := 26.9            # s
const REACH := 6.5              # m from the middle of the track: further off isn't on it any more
const GATES := 5

var world: Node = null
var line := PackedVector2Array()
var start := 0
var on := false                 # there's a lap being driven
var time := 0.0
var last := 0.0                 # the lap before, and how long ago that was finished
var ago := 100.0
var _rel := -1
var _gate := 1
var _lost := 0.0
var _you: Label3D


## The way round, as the karts drive it (x, 0, z), from a point just behind the line.
static func route() -> PackedVector3Array:
	var out := PackedVector3Array()
	if Arch.has("kt_track"):
		for s: Array in Arch.book("kt_track").spots["line"]:
			out.append(AT + Vector3(s[0], 0.0, s[2]))
	return out


static func build(c: Dictionary) -> void:
	var way := route()
	if way.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	Sites.clear(c, LAND.grow(1.0))
	# the yard: from the street past the club to the track
	City._flat(c, Rect2(AT.x - 20.9, AT.z + 11.4, 10.6, 6.2), 0.016, c["asphalt"])
	City._flat(c, Rect2(AT.x - 10.3, AT.z - 17.8, 8.3, 39.4), 0.016, c["asphalt"])
	Arch.put(c, "kt_track", AT, 0.0)
	Arch.put(c, "kt_tyres", AT, 0.0)
	var me := (load("res://scripts/karting.gd") as GDScript).new() as Node
	me.name = "Karting"
	for p in way:
		me.line.append(Vector2(p.x, p.z))
	for i in way.size():
		if me.line[i].distance_to(Vector2(AT.x + 15.2, AT.z - 2.0)) < me.line[me.start].distance_to(Vector2(AT.x + 15.2, AT.z - 2.0)):
			me.start = i
	var s: Vector3 = way[me.start]
	Arch.put(c, "kt_gantry", s, PI)
	var board: Dictionary = Arch.put(c, "kt_board", AT + Vector3(7.0, 0, -2.0), PI / 2)
	me._sign(c, board["spots"]["you"][0])
	var club: Dictionary = Arch.put(c, "kt_club", AT + Vector3(-14.3, 0, 0), -PI / 2)
	Sites.fill(c, club["spots"], AT + Vector3(-14.3, 0, 0), 26.0, rng)
	var paint := 0
	for k: Array in club["spots"].get("kart", []):
		Cars.parked(c["root"], "go_kart", Color(PAINTS[paint]), k[0], k[1])
		paint += 1
	var stand: Dictionary = Arch.put(c, "kt_stand", AT + Vector3(-14.6, 0, -17.3), -PI / 2)
	Sites.fill(c, stand["spots"], AT + Vector3(-14.6, 0, -17.3), 14.0, rng)
	var podium: Dictionary = Arch.put(c, "kt_podium", AT + Vector3(-1.5, 0, 36.0), 0.0)
	Sites.fill(c, podium["spots"], AT + Vector3(-1.5, 0, 36.0), 12.0, rng)
	Precinct._put(c, "trophy", AT + Vector3(-1.1, 0.66, 35.7), 0.3, 4.0)
	# four to take, beside each other, looking at the way out
	for i in 4:
		Cars.parked(c["root"], "go_kart", Color(PAINTS[2 + i]), AT + Vector3(-6.2, 0.02, 9.6 + 2.5 * i), -PI / 2 + rng.randf_range(-0.12, 0.12))
	# those who look after it, and wave at everybody whatever happens
	var crowd: Dictionary = Airport._crowd(c, AT, 60.0)
	for e: Array in [["ped_student", Vector3(10.4, 0, -38.0), 0.6, "wave"], ["ped_punk", Vector3(-2.0, 0, -38.5), 2.6, "phone"], ["ped_mechanic", Vector3(-4.2, 0, 6.6), -1.9, "akimbo"], ["ped_worker", Vector3(7.6, 0, 33.0), -1.2, "wave"],
			["ped_parent", Vector3(-5.2, 0, -10.5), -PI / 2, "film"], ["ped_grandpa", Vector3(-4.4, 0, -12.0), -PI / 2, "cheer"], ["ped_mime", Vector3(7.8, 0, 9.0), PI / 2, "shock"]]:
		Airport._who(c, crowd, e[0], AT + (e[1] as Vector3), e[2], e[3], rng)
	for e: Array in [["tyre_stack", Vector3(-9.6, 0, 12.4), 36.0], ["tyre_stack", Vector3(-9.5, 0, 13.4), 36.0], ["trash_can", Vector3(-9.7, 0, -11.2), 9.0], ["bench", Vector3(-3.0, 0, -7.4), 24.0], ["cone", Vector3(-2.6, 0, 9.4), 2.0], ["cone", Vector3(-2.6, 0, -5.4), 2.0],
			["oil_drum", Vector3(-9.6, 0, 14.6), 18.0], ["notice_board", Vector3(-9.8, 0, 19.2), 14.0]]:
		Precinct._put(c, e[0], AT + (e[1] as Vector3), -PI / 2 if e[0] in ["bench", "notice_board"] else rng.randf() * TAU, e[2])
	for e: Array in [[Vector3(-3.2, 0, -18.6), PI / 2], [Vector3(-3.2, 0, 20.6), PI / 2], [Vector3(10.2, 0, -30.0), 0.0], [Vector3(9.8, 0, 28.0), 0.0]]:
		City._prop(c, "street_lamp", AT + (e[0] as Vector3), e[1], Vector3(0.25, 4.0, 0.25), 160.0)
	# a hedge towards the street, a few trees where nobody comes off (it says)
	City._hedge(c, AT + Vector3(-20.3, 0, 18.4), AT + Vector3(-20.3, 0, 54.0), 1.0)
	City._hedge(c, AT + Vector3(-20.3, 0, -54.0), AT + Vector3(-20.3, 0, -23.6), 1.0)
	for p: Vector2 in [Vector2(-1.0, -39.6), Vector2(4.6, -36.0), Vector2(5.0, 38.4), Vector2(-7.6, 37.4), Vector2(1.5, 30.6), Vector2(-17.8, 24.0), Vector2(-17.6, -26.5)]:
		if c.has("planted"):
			c["planted"].append([&"maple_a" if p.y < 0.0 else &"lime_b", AT + Vector3(p.x, 0, p.y), rng.randf() * TAU, rng.randf_range(0.62, 0.8), Color(rng.randf_range(0.94, 1.06), 1.0, 0.95)])
	(c["root"] as Node).add_child(me)
	c["laps"] = me


func _sign(c: Dictionary, at: Array) -> void:
	_you = Label3D.new()
	_you.font = preload("res://scripts/ui.gd").bold()
	_you.font_size = 64
	_you.pixel_size = 0.0046
	_you.outline_size = 0
	_you.modulate = Color("#FFC93C")
	_you.position = at[0]
	# (what stands on a wall looks the way the wall does)
	_you.rotation.y = float(at[1]) + PI
	_you.visibility_range_end = 70.0
	_you.set_meta("keep", true)
	_you.set_meta("own_range", true)
	(c["root"] as Node).add_child(_you)
	_write()


func _write() -> void:
	var b := best()
	_you.text = "YOU    %s" % ("HELMET FIRST" if b <= 0.0 else "%.1f" % b if b >= GRANNY else "%.1f    DON'T TELL HER" % b)


static func best() -> float:
	Career._load()
	return float(Career.data.get("lap", 0.0))


func _physics_process(delta: float) -> void:
	ago += delta
	if world == null:
		return
	var me = world.local_player()
	if me == null or me.vehicle == null or me.seat != 0 or not is_instance_valid(me.vehicle):
		_off()
		return
	var at3: Vector3 = me.vehicle.global_position
	var p := Vector2(at3.x, at3.z)
	if not LAND.has_point(p) or at3.y > 6.0:
		_off()
		return
	step(p, delta)


func _off() -> void:
	on = false
	_rel = -1


## Where whoever's driving is now, `delta` after the last time.
func step(p: Vector2, delta: float) -> void:
	var n := line.size()
	var near := 0
	var d := INF
	for i in n:
		var e := line[i].distance_squared_to(p)
		# (where the track passes itself: rather the piece one was on)
		if _rel >= 0:
			var off := absi(wrapi(posmod(i - start, n) - _rel, -n / 2, n / 2))
			e += 0.0 if off < 12 else 60.0
		if e < d:
			d = e
			near = i
	if d > REACH * REACH:
		_lost += delta
		if _lost > 4.0:
			_off()
		time += delta
		return
	_lost = 0.0
	time += delta
	var rel := posmod(near - start, n)
	if _rel >= 0:
		if _rel > n * 0.85 and rel < n * 0.15:
			if on and _gate >= GATES:
				_done()
			on = true
			time = 0.0
			_gate = 1
		elif _rel < n * 0.15 and rel > n * 0.85:
			on = false
		elif on and _gate < GATES and rel >= n * _gate / GATES and rel < n * (_gate + 1) / GATES:
			_gate += 1
	_rel = rel


func _done() -> void:
	last = time
	ago = 0.0
	var was := best()
	if time < GRANNY:
		Achievements.unlock("sorry_granny")
	var say := ""
	if was <= 0.0 or time < was:
		Career.data["lap"] = time
		Career.save()
		_write()
		say = "%.1f s! Granny wants a rematch." % time if time < GRANNY else "Best lap: %.1f s. Granny isn't worried." % time
	else:
		say = "%.1f s. Your best is %.1f." % [time, was]
	if world != null and world.get("voice") != null:
		world.voice.note(say, 4.0)
