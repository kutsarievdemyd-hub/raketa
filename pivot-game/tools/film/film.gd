## The silent film they show at the drive-in, THE BIG LIFT: every frame is set up by hand and photographed.
##     xvfb-run godot --resolution 768x432 <repo>/pivot-game/tools/film/film.tscn      (in godot/; OUT=folder [ONLY=a,b])
## then make_film.py puts the cards between, takes the colour out and lays all of it out on one sheet.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")

const DOOR := Vector2(1.06, 2.2)
const HOLE := Rect2(-1.5, 3.25, 3.0, 2.1)       # the big window upstairs (x, y): somebody's going to be glad of that

var cam: Camera3D
var front: Node3D          # the house's front, hinged at its foot
var couch: Node3D
var piano: Node3D
var one: Node3D
var two: Node3D
var granny: Node3D
var rope: MeshInstance3D
var puffs: Array = []
var no := {}


func _ready() -> void:
	Net.gfx = 2
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#D8DEE4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#C8D2E0")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_house()
	couch = Art.prop("couch")
	add_child(couch)
	piano = Art.prop("piano")
	add_child(piano)
	one = Folk.make("mover", 0)
	two = Folk.make("mover3", 0)
	granny = Folk.make("ped_granny", 0)
	for f in [one, two, granny]:
		add_child(f)
	rope = Art.mesh_box(self, Vector3.ZERO, Vector3(0.05, 1.0, 0.05), Art.flat(Color("#3A3026"), 0.9), Basis(), 0.0)
	var only := OS.get_environment("ONLY").split(",", false)
	for part in ["walk", "bump", "try", "drop", "rest", "fall", "after", "in"]:
		if only.is_empty() or part in only:
			await call("_" + part)
	print("FILM DONE")
	get_tree().quit()


func _house() -> void:
	var grass := Art.surface("grass", 3.0, Color(0.9, 0.95, 0.8))
	Art.mesh_box(self, Vector3(0, -0.05, 0), Vector3(80, 0.1, 60), grass, Basis(), 0.0)
	Art.mesh_box(self, Vector3(0, 0.0, 6), Vector3(2.2, 0.06, 12), Art.surface("paving", 1.5), Basis(), 0.0)
	# hills, painted
	for e in [[-14, -26, 9.0], [4, -30, 11.0], [19, -26, 8.0]]:
		var s := SphereMesh.new()
		s.radius = e[2]
		s.height = e[2] * 1.3
		var m := MeshInstance3D.new()
		m.mesh = s
		m.material_override = Art.flat(Color("#93A48C"), 1.0)
		m.position = Vector3(e[0], -1.5, e[1])
		add_child(m)
	var wall := Art.surface("siding", 2.2, Color("#F1ECE0"))
	var trim := Art.flat(Color("#3B4654"), 0.7)
	front = Node3D.new()
	add_child(front)
	var ys := [0.0, DOOR.y, HOLE.position.y, HOLE.end.y, 6.4]
	# the front, round its holes: door, two windows downstairs, the big one upstairs
	var parts := [Rect2(-4, 0, 1.0, 6.4), Rect2(3, 0, 1.0, 6.4), Rect2(-3, 0, 2.47, 0.9), Rect2(0.53, 0, 2.47, 0.9),
		Rect2(-3, 2.2, 6, HOLE.position.y - 2.2), Rect2(-3, HOLE.end.y, 6, 6.4 - HOLE.end.y), Rect2(-3, HOLE.position.y, 3.0 + HOLE.position.x, HOLE.size.y), Rect2(HOLE.end.x, HOLE.position.y, 3.0 - HOLE.end.x, HOLE.size.y),
		Rect2(-1.2, 0.9, 0.67, 1.3), Rect2(0.53, 0.9, 0.67, 1.3)]
	for r: Rect2 in parts:
		Art.mesh_box(front, Vector3(r.get_center().x, r.get_center().y, 0), Vector3(r.size.x, r.size.y, 0.14), wall, Basis(), 0.0)
	for r: Rect2 in [Rect2(-3, 0.9, 1.8, 1.3), Rect2(1.2, 0.9, 1.8, 1.3), HOLE, Rect2(-0.53, 0, 1.06, 2.2)]:
		for x in [r.position.x, r.end.x]:
			Art.mesh_box(front, Vector3(x, r.get_center().y, 0.06), Vector3(0.12, r.size.y + 0.12, 0.12), trim, Basis(), 0.0)
		Art.mesh_box(front, Vector3(r.get_center().x, r.end.y, 0.06), Vector3(r.size.x + 0.12, 0.14, 0.14), trim, Basis(), 0.0)
		if r.position.y > 0.1 and r != HOLE:
			Art.mesh_box(front, Vector3(r.get_center().x, r.position.y, 0.08), Vector3(r.size.x + 0.2, 0.1, 0.2), trim, Basis(), 0.0)
			Art.mesh_box(front, Vector3(r.get_center().x, r.get_center().y, 0.02), Vector3(0.06, r.size.y, 0.05), trim, Basis(), 0.0)
	Art.mesh_box(front, Vector3(0, 6.45, 0.05), Vector3(8.3, 0.2, 0.3), trim, Basis(), 0.0)
	# what's behind it: two floors, papered
	var paper := Art.surface("wallpaper", 1.4, Color("#C9BFA8"))
	var wood := Art.surface("wood", 1.6, Color("#A88A66"))
	Art.mesh_box(self, Vector3(0, 3.2, -4.2), Vector3(8, 6.4, 0.14), paper, Basis(), 0.0)
	for x in [-3.93, 3.93]:
		Art.mesh_box(self, Vector3(x, 3.2, -2.15), Vector3(0.14, 6.4, 4.1), wall, Basis(), 0.0)
	Art.mesh_box(self, Vector3(0, 0.04, -2.1), Vector3(7.8, 0.08, 4.1), wood, Basis(), 0.0)
	Art.mesh_box(self, Vector3(0, 2.92, -2.15), Vector3(7.8, 0.16, 4.0), wood, Basis(), 0.0)
	for s in [-1.0, 1.0]:
		Art.mesh_box(self, Vector3(s * 2.15, 7.45, -2.1), Vector3(4.9, 0.14, 4.9), Art.surface("shingles", 1.6, Color("#5A5F66")), Basis(Vector3.BACK, -s * 0.46), 0.0)
	for e in [["grandfather_clock", Vector3(-3.1, 0.08, -3.7)], ["painting", Vector3(2.2, 1.6, -4.1)], ["lamp", Vector3(3.2, 0.08, -3.4)], ["bed", Vector3(-2.4, 3.0, -2.9)], ["dresser", Vector3(2.9, 3.0, -3.7)], ["bookshelf", Vector3(1.2, 0.08, -3.9)]]:
		var p := Art.prop(e[0])
		p.position = e[1]
		p.rotation.y = PI if not e[0] in ["bed"] else PI
		add_child(p)


func _who(f: Node3D, at: Vector3, yaw: float, doing: String, dist := -1.0, hold := "", tip := Vector3.ZERO) -> void:
	f.visible = true
	f.position = at
	f.rotation = Vector3(tip.x, yaw, tip.z)
	f.hold = hold
	if dist >= 0.0:
		f.walk(doing, dist)
	else:
		f.act(doing)
	f._apply(1.0, true)


func _put(n: Node3D, at: Vector3, turn := Vector3.ZERO) -> void:
	n.visible = true
	n.position = at
	n.rotation = turn


func _dust(at: Vector3, big: float, n: int, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in n:
		var s := SphereMesh.new()
		s.radius = big * rng.randf_range(0.3, 0.75)
		s.height = s.radius * 1.7
		var m := MeshInstance3D.new()
		m.mesh = s
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.86, 0.84, 0.8, 0.86)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 1.0
		m.material_override = mat
		m.position = at + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.5), rng.randf_range(-0.4, 0.6)) * big * 1.7
		add_child(m)
		puffs.append(m)


## Click.
func _click(part: String, shake := 0.0) -> void:
	var k: int = no.get(part, 0)
	no[part] = k + 1
	cam.position += Vector3(sin(k * 7.1), cos(k * 5.3), 0) * shake
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [OS.get_environment("OUT"), part, k])
	for p in puffs:
		p.queue_free()
	puffs.clear()


func _view(from: Vector3, to: Vector3, fov: float) -> void:
	cam.position = from
	cam.fov = fov
	cam.look_at(to)


func _wide() -> void:
	_view(Vector3(0.4, 2.0, 14.4), Vector3(0.0, 2.75, 0), 34.0)


func _close() -> void:
	_view(Vector3(0.5, 1.6, 7.6), Vector3(0.0, 1.35, 0), 33.0)


func _empty() -> void:
	front.rotation = Vector3.ZERO
	for n in [one, two, granny, couch, piano, rope]:
		n.visible = false


const Z0 := 2.4

func _walk() -> void:
	for i in 10:
		_empty()
		_wide()
		var x := -6.6 + i * 0.7
		var bob := absf(sin(i * 1.7)) * 0.06
		_put(couch, Vector3(x, 0.55 + bob, Z0), Vector3(0, 0, sin(i * 1.7) * 0.05))
		_who(one, Vector3(x + 1.55, 0, Z0), -PI / 2, "walk", i * 0.7, "carry")
		_who(two, Vector3(x - 1.55, 0, Z0), -PI / 2, "walk", i * 0.7 + 0.5, "carry")
		await _click("walk")


func _bump() -> void:
	for i in 8:
		_empty()
		_wide()
		var z: float = [2.0, 1.4, 0.72, 0.8, 1.7, 1.2, 0.72, 0.8][i]
		var hit := i in [2, 6]
		_put(couch, Vector3(0, 0.55, z), Vector3(0, PI, 0.0 if not hit else 0.09))
		_who(one, Vector3(0.62, 0, z + 0.95), 0.0, "run" if not hit else "stand", i * 0.6 if not hit else -1.0, "carry", Vector3(0.0 if not hit else -0.25, 0, 0))
		_who(two, Vector3(-0.62, 0, z + 0.95), 0.0, "run" if not hit else "stand", i * 0.6 + 0.4 if not hit else -1.0, "carry", Vector3(0.0 if not hit else -0.25, 0, 0))
		if hit:
			_dust(Vector3(-1.0, 0.8, 0.5), 0.4, 5, i)
			_dust(Vector3(1.0, 0.8, 0.5), 0.4, 5, i + 9)
			front.rotation.x = -0.03
		await _click("bump", 0.05 if hit else 0.0)


func _try() -> void:
	for i in 8:
		_empty()
		_close()
		match i:
			0:   # on its end
				_put(couch, Vector3(0.1, 1.15, 0.9), Vector3(0, PI, PI / 2))
				_who(one, Vector3(0.95, 0, 1.3), 0.6, "reach")
				_who(two, Vector3(-1.1, 0, 1.4), -0.7, "akimbo")
			1:   # on somebody's head
				_put(couch, Vector3(0.0, 2.35, 1.3), Vector3(PI, 0.3, 0.1))
				_who(one, Vector3(0.0, 0, 1.3), PI, "cheer")
				_who(two, Vector3(-1.5, 0, 1.5), -PI / 2, "point")
			2:   # aslant
				_put(couch, Vector3(0.1, 1.2, 0.6), Vector3(0.0, PI, 0.75))
				_who(one, Vector3(1.0, 0, 1.6), 0.3, "work")
				_who(two, Vector3(-1.0, 0, 1.0), -0.3, "scared")
			3:   # from inside, and from outside
				_put(couch, Vector3(0.0, 0.62, 0.3), Vector3(0.0, PI / 2 + 0.55, 0.0))
				_who(one, Vector3(0.1, 0.08, -1.3), PI, "carry")
				_who(two, Vector3(-0.7, 0, 1.8), -0.2, "carry", -1.0, "", Vector3(-0.3, 0, 0))
			4:   # legs in the air
				_put(couch, Vector3(0.0, 0.95, 1.1), Vector3(PI, PI, 0.0))
				_who(one, Vector3(1.4, 0, 1.2), PI / 2, "akimbo")
				_who(two, Vector3(-0.2, 0.0, 1.9), 0.0, "kneel")
			5:   # through the window
				_put(couch, Vector3(-2.0, 1.55, 0.35), Vector3(0.0, PI / 2 + 0.2, 0.32))
				_who(one, Vector3(-1.2, 0, 1.5), 0.6, "reach")
				_who(two, Vector3(-2.9, 0, 1.6), -0.6, "reach")
			6:   # with one of them in it
				_put(couch, Vector3(0.1, 1.15, 0.9), Vector3(0, 0.5, PI / 2))
				_who(one, Vector3(1.6, 0, 1.6), PI / 2, "point")
				_who(two, Vector3(-0.35, 0.05, 1.45), PI, "eek")
			7:
				_put(couch, Vector3(0.0, 0.42, 1.6), Vector3(0, PI, 0))
				_who(one, Vector3(1.6, 0, 1.6), PI, "akimbo")
				_who(two, Vector3(-1.6, 0, 1.6), PI, "shock")
		await _click("try")


func _drop() -> void:
	for i in 11:
		_empty()
		if i < 5:
			_view(Vector3(0.2, 3.6, 8.6), Vector3(0.6, 4.3, 0), 34.0)
		else:
			_wide()
		_who(granny, Vector3(-0.35, 3.0, -0.35), PI, ["wave", "wave", "point", "shock", "shock"][i] if i < 5 else "shock")
		_put(couch, Vector3(-1.4, 0.42, 2.2), Vector3(0, PI, 0))
		_who(one, Vector3(0.9 if i < 7 else 1.0 - (i - 6) * 0.4, 0, 2.6), PI if i < 7 else PI / 2, "stand" if i < 7 else "flee", -1.0 if i < 7 else i * 0.9)
		_who(two, Vector3(-3.1, 0, 2.4), PI, "akimbo" if i < 7 else "shock")
		var y: float = 4.2 + sin(i * 1.9) * 0.05 if i < 4 else [3.9, 2.9, 1.5, 0.42, 0.15, 0.05, 0.05][i - 4]
		_put(piano, Vector3(2.5 + (sin(i * 1.9) * 0.12 if i < 4 else 0.0), y, 1.5), Vector3(0, PI, [0.05, -0.05, 0.06, -0.04, 0.1, 0.24, 0.42, 0.5, 0.3, 0.12, 0.12][i]))
		if i < 4:
			rope.visible = true
			rope.scale = Vector3(1, 3.0, 1)
			rope.position = Vector3(2.5 + sin(i * 1.9) * 0.06, y + 2.9, 1.5)
		if i >= 7:
			_dust(Vector3(2.5, 0.2, 1.9), [0.7, 1.0, 1.1, 0.8][i - 7], [6, 12, 12, 7][i - 7], i)
		await _click("drop", 0.12 if i in [7, 8] else 0.0)


## Both of them on the couch, outside, with something to drink.
func _sat(i: int, sip := false) -> void:
	_put(couch, Vector3(0, 0.0, 4.3), Vector3(0, PI, 0))
	_who(one, Vector3(0.52, 0.0, 4.22), PI, "sit" if not sip else "eat")
	_who(two, Vector3(-0.52, 0.0, 4.22), PI, "slouch" if i % 4 < 2 else "sit")


func _rest() -> void:
	for i in 4:
		_empty()
		if i < 2:
			_view(Vector3(0.3, 1.3, 9.6), Vector3(0.0, 0.95, 4.3), 30.0)
		else:
			_wide()
		_sat(i)
		_who(granny, Vector3(-0.3, 3.0, -1.4), PI, "stand")
		_put(piano, Vector3(2.9, 0.0, 1.2), Vector3(0, PI, 0.12))
		front.rotation.x = [0.0, 0.015, 0.03, 0.06][i]
		await _click("rest")


func _fall() -> void:
	for i in 9:
		_empty()
		_wide()
		_sat(0)
		_who(granny, Vector3(-0.3, 3.0, -1.4), PI, "shock")
		front.rotation.x = [0.12, 0.24, 0.42, 0.66, 0.95, 1.28, 1.54, 1.54, 1.54][i]
		if i < 5:
			_put(piano, Vector3(2.9, 0.0, 1.2), Vector3(0, PI, 0.12))
		if i >= 6:
			for k in 5:
				_dust(Vector3(-4.4 + k * 2.2, 0.1, 5.4), [0.7, 1.0, 0.6][i - 6], [4, 6, 3][i - 6], i * 7 + k)
		await _click("fall", 0.14 if i in [6, 7] else 0.0)


func _after() -> void:
	for i in 5:
		_empty()
		_wide()
		_sat(i, i >= 2)
		_who(granny, Vector3(-0.3, 3.0, -0.7), PI, "wave" if i >= 3 else "akimbo")
		front.rotation.x = 1.54
		if i == 0:
			_dust(Vector3(3.0, 0.1, 5.4), 0.5, 3, 5)
		await _click("after")


func _in() -> void:
	for i in 6:
		_empty()
		_wide()
		front.rotation.x = 1.54
		var z := 4.6 - i * 0.95
		_put(couch, Vector3(0, 0.62, z), Vector3(0, PI, 0))
		_who(one, Vector3(1.5, 0.12, z), 0.0, "walk", i * 0.95, "carry")
		_who(two, Vector3(-1.5, 0.12, z), 0.0, "walk", i * 0.95 + 0.4, "carry")
		_who(granny, Vector3(-0.3, 3.0, -0.7), PI, "cheer")
		await _click("in")
