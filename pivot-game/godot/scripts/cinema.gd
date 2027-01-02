## THE BIG LIFT, the drive-in on the lawn west of the city: puts up what tools/make_cinema.py made, fills it with cars and
## with people who brought their own couch, and shows "The Couch" (tools/film), over and over, with somebody at a piano.
## Everybody sees the same picture at the same time. Without a projector there's no film; without a sheet of the
## screen, no film on that sheet.
extends Node

const Achievements = preload("res://scripts/achievements.gd")
const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Lift = preload("res://scripts/lift.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")

const AT := Vector3(-200.0, 0.0, 277.0)
const LAND := Rect2(-221.6, 226.4, 46.2, 101.4)
const SCREEN := Vector3(0.0, 0.0, 45.0)          # from AT; it looks north
const BOOTH := Vector3(-4.0, 0.0, -20.0)
const LENS := Vector3(0.0, 3.06, 3.05)           # of the projector, from the booth, the way it looks
const PLACE := 5.2                               # m from car to car
const NEAR := 95.0                               # m: closer than that, one hears the piano
## How long every picture stays (tools/film/make_film.py says).
const FILM := [
	2.4, 3.2, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 2.4, 0.2, 0.2, 0.2, 0.2, 0.2,
	0.2, 0.2, 0.2, 1.6, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 2.4, 0.2182, 0.2182, 0.2182, 0.2182, 0.2182,
	0.2182, 0.2182, 0.2182, 0.2182, 0.2182, 0.2182, 2.4, 0.6, 0.6, 0.6, 0.6, 0.1778, 0.1778, 0.1778, 0.1778, 0.1778, 0.1778, 0.1778,
	0.1778, 0.1778, 0.48, 0.48, 0.48, 0.48, 0.48, 2.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 3.2, 2.4, 3.2,
]
## Who's parked where, row by row from the front ("" = nobody). Somebody always comes in an ice cream van.
const ROWS := [
	[22.0, ["go_kart", "car_sport", "", "ice_cream", "golf_cart", "", "car_muscle"]],
	[12.0, ["car_sedan", "", "tractor", "car", "", "car_taxi", ""]],
	[2.0, ["", "car_wagon", "car_pickup", "", "car_police", "", "car_limo"]],
	[-8.0, ["forklift", "", "", "car_van", "", "car_suv", ""]],
]

var _gone := 0                    # which bits of the screen were missing the last time
var world: Node = null
var frame := -1
var _all := 0.0
var _screen: MeshInstance3D
var _look: ShaderMaterial
var _beam: MeshInstance3D
var _glow: Light3D
var _sheets := PackedInt32Array()                # the numbers of the screen's sheets in the book of what breaks
var _lens := -1
var _piano: AudioStreamPlayer3D
var _wait := 0.0


static func build(c: Dictionary) -> void:
	if not Arch.has("dc_screen"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1895
	Sites.clear(c, LAND.grow(1.0))
	# the lot, its way in, and the lines nobody parks between
	City._flat(c, Rect2(AT.x - 20.4, AT.z - 45.6, 40.8, 73.6), 0.016, c["asphalt"])
	City._flat(c, Rect2(AT.x + 20.4, AT.z - 43.4, 4.6, 6.8), 0.016, c["asphalt"])
	for r: Array in ROWS:
		for k in 8:
			City._flat(c, Rect2(AT.x + PLACE * (k - 3.5) - 0.05, AT.z + float(r[0]) - 2.6, 0.1, 5.4), 0.03, c["yellow"])
	var me := (load("res://scripts/cinema.gd") as GDScript).new() as Node
	me.name = "Cinema"
	var n := Smash.items.size()
	var screen: Dictionary = Arch.put(c, "dc_screen", AT + SCREEN, 0.0)
	for i in 8:
		me._sheets.append(Lift._named(n, "Sheet%d" % i))
	n = Smash.items.size()
	var booth: Dictionary = Arch.put(c, "dc_booth", AT + BOOTH, PI)
	me._lens = Lift._named(n, "Projector")
	Sites.fill(c, booth["spots"], AT + BOOTH, 16.0, rng)
	var gate: Dictionary = Arch.put(c, "dc_gate", AT + Vector3(18.6, 0, -40.0), -PI / 2)
	Sites.fill(c, gate["spots"], AT + Vector3(18.6, 0, -40.0), 14.0, rng)
	me._show(screen)
	(c["root"] as Node).add_child(me)
	c["film"] = me
	_cars(c, rng)
	_people(c, rng)
	# hedges round it, so that nobody sees anything for nothing
	for e: Array in [[Vector3(-21.0, 0, -45.0), Vector3(-21.0, 0, 40.0)], [Vector3(-18.0, 0, -46.6), Vector3(19.0, 0, -46.6)], [Vector3(21.2, 0, -28.0), Vector3(21.2, 0, 40.0)]]:
		City._hedge(c, AT + (e[0] as Vector3), AT + (e[1] as Vector3), 1.3)
	for e: Array in [[Vector3(17.6, 0, -30.4), -PI / 2], [Vector3(-19.4, 0, -13.0), PI / 2], [Vector3(-19.4, 0, -40.0), PI / 2]]:
		City._prop(c, "street_lamp", AT + (e[0] as Vector3), e[1], Vector3(0.25, 4.0, 0.25), 160.0)
	for p: Vector2 in [Vector2(-16.5, 47.0), Vector2(-12.6, 49.6), Vector2(16.0, 47.6), Vector2(12.4, 49.8), Vector2(19.0, 43.0)]:
		if c.has("planted"):
			c["planted"].append([&"lime_b" if p.x < 0.0 else &"birch_b", AT + Vector3(p.x, 0, p.y), rng.randf() * TAU, rng.randf_range(0.66, 0.84), Color(rng.randf_range(0.94, 1.04), 1.0, 0.95)])


## The cars, and between every two of them a post with two loudspeakers.
static func _cars(c: Dictionary, rng: RandomNumberGenerator) -> void:
	for r: Array in ROWS:
		var z: float = r[0]
		for k in (r[1] as Array).size():
			var kind: String = r[1][k]
			if kind != "":
				Cars.parked(c["root"], kind, Cars.COLORS[rng.randi() % Cars.COLORS.size()], AT + Vector3(PLACE * (k - 3) + rng.randf_range(-0.25, 0.25), 0.02, z + rng.randf_range(-0.35, 0.35)), PI + rng.randf_range(-0.05, 0.05))
			if k % 2 == 0:
				Arch.put(c, "dc_post", AT + Vector3(PLACE * (k - 2.5), 0.0, z + 0.4), 0.0, {"far": 110.0})


static func _people(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var crowd: Dictionary = Airport._crowd(c, AT + Vector3(0, 0, 24.0), 34.0)
	# (what they brought to sit on, how far off it one sits, who sits on it, where across it, how, how high)
	for e: Array in [["couch", Vector3(-8.6, 0, 32.0), 45.0, [["ped_parent", -0.5, "slouch", 0.42], ["ped_lady", 0.5, "eat", 0.42]]], ["couch", Vector3(7.4, 0, 33.4), 45.0, [["ped_punk", -0.5, "eat", 0.42], ["ped_nun", 0.5, "cheer", 0.42]]],
			["armchair", Vector3(-14.6, 0, 34.4), 32.0, [["ped_granny", 0.0, "slouch", 0.42]]], ["cinema_seats", Vector3(0.2, 0, 30.6), 60.0, [["ped_teacher", -0.6, "eat", 0.45], ["ped_clerk", 0.6, "slouch", 0.45]]], ["bathtub", Vector3(14.0, 0, 35.0), 80.0, []]]:
		var at: Vector3 = AT + (e[1] as Vector3)
		Precinct._put(c, e[0], at, rng.randf_range(-0.06, 0.06), e[2])
		for w: Array in e[3]:
			Airport._who(c, crowd, w[0], at + Vector3(float(w[1]), 0, 0.05), PI + rng.randf_range(-0.1, 0.1), w[2], rng, w[3])
	for e: Array in [["ped_mime", Vector3(-11.0, 0, 39.6), PI, "cheer"], ["ped_business", Vector3(1.6, 0, 16.6), PI + 0.3, "fist"], ["ped_student", Vector3(-7.9, 0, 23.6), PI, "coffee"], ["ped_tourist", Vector3(7.6, 0, 26.0), PI, "film"],
			["ped_farmer", Vector3(-7.8, 0, 14.4), PI, "akimbo"], ["ped_police", Vector3(2.7, 0, 3.6), PI, "eat"], ["ped_waiter", Vector3(12.9, 0, 5.8), PI, "tray"], ["ped_worker", Vector3(-13.2, 0, -6.6), PI, "cross"],
			["ped_biker", Vector3(-7.2, 0, -15.3), 0.1, "stand"], ["ped_doctor", Vector3(-7.6, 0, -14.0), 0.0, "phone"], ["ped_skater", Vector3(-0.8, 0, -15.2), -0.2, "coffee"], ["ped_kid", Vector3(0.4, 0, -14.2), 0.4, "point"]]:
		Airport._who(c, crowd, e[0], AT + (e[1] as Vector3), e[2], e[3], rng)
	for e: Array in [["trash_can", Vector3(3.0, 0, -16.4), 9.0], ["trash_can", Vector3(-11.4, 0, -16.6), 9.0], ["cafe_table", Vector3(7.0, 0, -18.0), 12.0], ["cafe_table", Vector3(10.6, 0, -21.4), 12.0], ["cafe_chair", Vector3(7.0, 0, -16.9), 5.0], ["cafe_chair", Vector3(6.0, 0, -18.3), 5.0],
			["cafe_chair", Vector3(10.4, 0, -20.2), 5.0], ["popcorn", Vector3(5.0, 0, -22.4), 40.0], ["popcorn", Vector3(-17.0, 0, 31.6), 40.0], ["cone", Vector3(14.6, 0, -34.4), 2.0], ["cone", Vector3(14.4, 0, -45.0), 2.0], ["stroller", Vector3(-6.7, 0, 32.4), 8.0],
			["bench", Vector3(-15.0, 0, -22.0), 24.0], ["bicycle", Vector3(-10.6, 0, -23.0), 12.0]]:
		Precinct._put(c, e[0], AT + (e[1] as Vector3), 0.0 if e[0] == "bench" else rng.randf() * TAU, e[2])


## The picture on the screen, the light it throws on everybody, and the ray it comes along.
func _show(screen: Dictionary) -> void:
	for t: float in FILM:
		_all += t
	var at: Vector3 = screen["spots"]["film"][0][0]
	_look = ShaderMaterial.new()
	_look.shader = load("res://shaders/film.gdshader")
	var sheet: Texture2D = load("res://assets/film/couch.webp")
	_look.set_shader_parameter("sheet", sheet)
	_screen = MeshInstance3D.new()
	_screen.name = "Picture"
	var q := QuadMesh.new()
	q.size = Vector2(16.0, 9.0)
	_screen.mesh = q
	_screen.material_override = _look
	_screen.position = at
	_screen.rotation.y = PI
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l in (screen["root"] as Node).find_children("*", "Light3D", true, false):
		_glow = l
	_beam = MeshInstance3D.new()
	_beam.name = "Ray"
	var from := AT + BOOTH + Vector3(-LENS.x, LENS.y, LENS.z)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 5.2
	cone.height = from.distance_to(at)
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	_beam.mesh = cone
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/beam.gdshader")
	bm.set_shader_parameter("tint", Color(0.5, 0.47, 0.4))
	_beam.material_override = bm
	var y := (from - at).normalized()
	var x := Vector3.UP.cross(y).normalized()
	_beam.transform = Transform3D(Basis(x * 1.35, y, x.cross(y) * 0.8), (from + at) * 0.5)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	for m: MeshInstance3D in [_screen, _beam]:
		m.set_meta("keep", true)
		m.set_meta("own_range", true)
		m.visibility_range_end = 420.0
		add_child(m)
	_piano = AudioStreamPlayer3D.new()
	_piano.name = "Piano"
	_piano.stream = load("res://assets/audio/film.ogg")
	_piano.position = AT + Vector3(0, 2.0, 14.0)
	_piano.unit_size = 11.0
	_piano.max_distance = NEAR
	_piano.volume_db = -5.0
	add_child(_piano)


## Which picture's on at `t`.
static func picture(t: float) -> int:
	for i in FILM.size():
		t -= FILM[i]
		if t < 0.0:
			return i
	return FILM.size() - 1


func _process(delta: float) -> void:
	if world == null or _all <= 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var far := Vector2(cam.global_position.x - AT.x, cam.global_position.z - AT.z).length()
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_check(far)
	if far > 420.0 or not _screen.visible:
		return
	var now := fposmod(world.time, _all)
	var k := picture(now)
	if k != frame:
		frame = k
		_look.set_shader_parameter("frame", k)
	if _glow != null and _glow.visible and _wait == 0.25:
		_glow.light_energy = 1.0 + 1.6 * float(FILM[k] < 1.2)


## Is there still a projector, is there still a screen, is anybody there to listen?
func _check(far: float) -> void:
	var on: bool = _lens < 0 or not Smash.items[_lens]["broken"]
	var gone := 0
	for i in _sheets.size():
		if _sheets[i] >= 0 and Smash.items[_sheets[i]]["broken"]:
			gone |= 1 << i
	if gone & ~_gone:
		var me = world.local_player()
		if me != null and me.vehicle != null and me.seat == 0 and me.vehicle.global_position.distance_to(AT + SCREEN) < 16.0:
			Achievements.unlock("drive_through")
	_gone = gone
	_screen.visible = on and gone != 255
	_look.set_shader_parameter("gone", gone)
	_look.set_shader_parameter("night", 1.0 if Arch._night else 0.0)
	_beam.visible = on and Arch._night
	var play: bool = on and far < NEAR and _piano.stream != null
	if play and not _piano.playing:
		_piano.play(fposmod(world.time, _all))
	elif _piano.playing and not play:
		_piano.stop()
	elif play:
		var off := fposmod(world.time, _all) - _piano.get_playback_position()
		if absf(off) > 0.35 and absf(off) < _all - 0.6:
			_piano.seek(fposmod(world.time, _all))
