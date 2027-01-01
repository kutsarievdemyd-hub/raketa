## Gets things ready before anybody needs them. The first time something's used it has to come off
## the disk and be put together (a shop's furniture, a car's doors, the clothes on somebody's back),
## and that's a stutter in the middle of a chase. So the files are fetched in the background from
## the moment the game starts; they're put together one at a time while you're in the menu, and
## whatever's left behind the loading card. A child of Net.
## The lists: `PIVOT_LOOK=opening PIVOT_WARM_LIST=1` prints them. What isn't in them just gets
## loaded when it's first used, as before.
extends Node

const Races = preload("res://scripts/races.gd")
const Wake = preload("res://scripts/wake.gd")
const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Cars = preload("res://scripts/cars.gd")
const CarModel = preload("res://scripts/car_model.gd")
const Fx = preload("res://scripts/fx.gd")
const Burst = preload("res://scripts/burst.gd")
const Planes = preload("res://scripts/planes.gd")
const Arch = preload("res://scripts/arch.gd")
const Smash = preload("res://scripts/smash.gd")
const Woods = preload("res://scripts/woods.gd")
const Crumple = preload("res://scripts/crumple.gd")
const Boom = preload("res://scripts/boom.gd")
const Engine_ = preload("res://scripts/engine_sound.gd")
const Digger = preload("res://scripts/digger.gd")
const Deep = preload("res://scripts/deep.gd")
const Guns = preload("res://scripts/guns.gd")
const Police = preload("res://scripts/police.gd")
const Tuning = preload("res://scripts/tuning.gd")

## What the streets and the walk-up are made of: wanted straight away, for the town behind the menu.
const RAIL := ["rail_engine", "rail_boxcar", "rail_caboose", "rail_railcar", "rail_tank", "rail_hopper", "rail_flat", "rail_steam", "rail_alpine", "rail_bullet",
	"rail_bulletm", "rail_coach", "truck_movers"]
const TOWN := ["traffic_light", "pigeon", "tree", "bench", "trash_can", "street_lamp", "hydrant", "bicycle", "mailbox_blue", "trash_bags",
	"shop_awning", "water_tank", "ac_unit", "news_box", "dumpster", "bus_stop", "picket_fence", "fountain", "sign_park", "crane",
	"porta_potty", "container_blue", "cement_mixer", "pallet_boxes", "cone", "barrier", "shopping_cart", "wall_clock",
	"soccer_goal", "drum", "gas_pump", "gnome", "piano", "box", "couch", "lamp", "container_red", "container_orange", "container_green",
	"sign_skate", "sign_wheel", "sign_lake", "sign_works", "sign_yard", "mailboxes", "sign_ooo", "plant", "radiator",
	"painting", "ceiling_lamp", "tv_stand", "ceiling_fan", "doormat_lobby", "notice_board", "shoes", "photo_frames", "light_switch",
	"doormat_karen", "doormat_higgins", "extinguisher", "armchair", "bookshelf", "grandfather_clock", "coffee_table", "coat_rack",
	"cat_tree", "curtains", "concierge_desk", "stroller", "exit_sign", "intercom", "wall_sconce", "fuse_box", "door_leaf",
	"door_sign_sleep", "security_cam", "umbrella_stand", "kitchenette", "cuckoo_clock", "embroidery", "cat_shelf", "mirror_oval",
	"wall_calendar", "cat_bed", "manhole", "manhole_round", "valve_lid", "drain"]
var _todo: Array[Callable] = []
var _all := 1
var _shown := false       # the shaders have had their look round


func _ready() -> void:
	if not Net.automated():
		gather()


## Asks for all the files, and notes what's to be made of them.
func gather() -> void:
	for n in TOWN:
		ResourceLoader.load_threaded_request("res://assets/models/%s.glb" % n)
	var arch := ResourceLoader.list_directory("res://assets/arch")
	for f in arch:
		if f.ends_with(".res"):
			_ask("res://assets/arch/" + f)
	for k in Planes.KINDS:
		_ask("res://assets/cars/%s.res" % k)
	for k in Cars.KINDS:
		_ask("res://assets/cars/%s.res" % k)
	for k in RAIL:
		_ask("res://assets/cars/%s.res" % k)
	_ask(Art.PROPS)
	for f in ResourceLoader.list_directory("res://assets/folk"):
		if f.ends_with(".res"):
			_ask("res://assets/folk/" + f)
			_todo.append(_person.bind(f.get_basename()))
	for f in arch:
		if f.ends_with(".res"):
			_todo.append(Arch.book.bind(f.get_basename()))
	for k in Planes.KINDS:
		_todo.append(CarModel.book_of.bind(k))
	for k in Cars.KINDS:
		_todo.append(CarModel.book_of.bind(k))
	for k in RAIL:
		_todo.append(CarModel.book_of.bind(k))
	_todo.append(Art.props)
	for n in Smash.bendable():
		_todo.append(_metal.bind(n))
	for k in ["glass", "brick", "wood", "chunk"]:
		_todo.append(Burst._mesh.bind(k))
	for k in [-3, -2, -1, 0, 1, 2, 3]:
		_todo.append(Digger.mound.bind(k))
	_ask("res://assets/textures/scorch.png")
	_todo.append(Boom.scorch)
	_todo.append(Woods.stones)
	_todo.append(Police.icing)
	_todo.append(Police.throwable)
	_todo.append(Tuning.book)
	for f in ResourceLoader.list_directory("res://assets/beasts"):
		if f.ends_with(".res"):
			_ask("res://assets/beasts/" + f)
	for k: String in Engine_.LOOPS:
		for r: int in Engine_.LOOPS[k]:
			_ask("res://assets/audio/engine/%s_%d.wav" % [k, r])
			_todo.append(Engine_._stream.bind(k, r))
	_all = _todo.size()
	set_process(true)


func _ask(path: String) -> void:
	if ResourceLoader.exists(path):
		ResourceLoader.load_threaded_request(path)


static func _person(k: String) -> void:
	Folk.book(k)


## What a dent needs to know of a thing (it has to come back from the card: not in the middle of a crash).
static func _metal(n: String) -> void:
	if not ResourceLoader.exists("res://assets/models/%s.glb" % n):
		return
	for m: Node3D in [Art.prop(n), Art.folded(n)]:
		Crumple.learn_all(m)
		m.free()


## In the menu: one thing a frame, so that nobody notices.
func _process(_delta: float) -> void:
	if _todo.is_empty():
		set_process(false)
	elif not Net.covered():
		work(2.0)


## Works for (about) so many milliseconds. True when there's nothing left to do.
func work(ms: float) -> bool:
	var t := Time.get_ticks_usec()
	while not _todo.is_empty():
		_todo.pop_front().call()
		if Time.get_ticks_usec() - t > ms * 1000.0:
			break
	return _todo.is_empty()


func done() -> float:
	return 1.0 - float(_todo.size()) / maxf(_all, 1.0)


## How many programs the graphics card has been given so far.
static func compiled() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n


## Behind the card: a look in every direction from where the player stands, with one of everything
## that comes and goes (dust, splinters, fire, a car in pieces) in front of the camera, till the
## graphics card has nothing new to learn. The first time that's a second or two; after that
## it knows everything.
func look_round(world: Node3D, most: float) -> void:
	if world == null or DisplayServer.get_name() == "headless":
		return
	var vp := get_viewport()
	var was := vp.get_camera_3d()
	if was == null:
		return
	var from := was.global_position
	var cam := Camera3D.new()
	cam.far = was.far
	cam.fov = 85.0
	world.add_child(cam)
	cam.global_position = from
	cam.current = true
	var show: Node3D = null
	if not _shown:
		show = Node3D.new()
		world.add_child(show)
		_parade(show, from + Vector3(0, 0, -6.0))
	var t0 := Time.get_ticks_msec()
	var n := compiled()
	var calm := 0
	var i := 0
	while (i < 8 or calm < 5) and Time.get_ticks_msec() - t0 < most * 1000.0:
		if not is_instance_valid(cam) or not is_instance_valid(world):
			return
		cam.rotation = Vector3(-0.12, -PI * 0.5 * (i % 4), 0)
		if show != null:
			show.global_position = Vector3.ZERO
			show.rotation = Vector3.ZERO
		await get_tree().process_frame
		var m := compiled()
		calm = calm + 1 if m == n else 0
		n = m
		i += 1
		Net.step(0.95 + 0.04 * minf(i / 12.0, 1.0))
	if is_instance_valid(show):
		show.queue_free()
	_shown = true
	if is_instance_valid(was):
		was.current = true
	if is_instance_valid(cam):
		cam.queue_free()


## One of everything that isn't there at the start.
func _parade(root: Node3D, at: Vector3) -> void:
	Fx.dust(root, at)
	Fx.shards(root, at, [Color.WHITE, Color.RED], 4, 0.1)
	Fx.sparks(root, at, Vector3.UP, 4)
	Fx.fluff(root, at, 4)
	Fx.leaves(root, at, 6, Color("#5DAA4A"))
	Fx.splash(root, at)
	Fx.steam(root, at)
	Fx.vent(root, at)
	Fx.splinters(root, at, Color("#B08050"), 4)
	Fx.balls(root, at, [Color.WHITE], 3)
	for k in Guns.SHOTS:
		var shot: Node3D = Guns.look(Guns.SHOTS[k]["look"])
		root.add_child(shot)
		shot.global_position += at
	Fx.scuff(root, at + Vector3(0, -1.2, 0), Vector3.UP, 0.3)
	Burst.glass(root, Transform3D(Basis(), at), Vector2(1, 1), Vector3(0, 0, 1))
	var burnt := Decal.new()      # (a picture that's new to the decals has all of theirs put together anew)
	burnt.texture_albedo = Boom.scorch()
	burnt.size = Vector3(0.2, 0.5, 0.2)
	root.add_child(burnt)
	burnt.global_position = at + Vector3(0, -1.5, 0)
	var heap := MeshInstance3D.new()
	heap.mesh = Digger.mound(0)
	heap.material_override = Digger.dirt()
	root.add_child(heap)
	heap.global_position = at + Vector3(-2.0, -1.4, 0)
	var car: Node3D = Cars.model("car", Color.WHITE)
	root.add_child(car)
	car.global_position = at + Vector3(2.5, -1.4, -2.0)
	var glow := Tuning.things("car", {"neon": 1})      # (light under a car, and what comes out of the pipes with the nitro)
	root.add_child(glow)
	glow.global_position = at + Vector3(2.5, -1.4, -2.0)
	var fire := MeshInstance3D.new()
	fire.mesh = CylinderMesh.new()
	fire.scale = Vector3(0.1, 0.4, 0.1)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/flame.gdshader")
	fire.material_override = fm
	root.add_child(fire)
	fire.global_position = at + Vector3(1.0, -1.0, 0)
	var deep := MeshInstance3D.new()                   # (the view from under water: it covers the lot, so it's only a corner here)
	deep.mesh = QuadMesh.new()
	deep.mesh.size = Vector2(0.2, 0.2)
	var dm := ShaderMaterial.new()
	Deep.sheet(dm)
	deep.material_override = dm
	deep.extra_cull_margin = 16000.0
	root.add_child(deep)
	deep.global_position = at
	var foam := Wake.make(1.0, 0.5)                    # (what a boat draws behind it; a race's hoops and the rival's ghost)
	root.add_child(foam)
	foam.global_position = at
	foam.visible = true
	var i := 0
	for sort: String in ["road", "sea", "air"]:
		var ghost := Races.ghost(sort)
		root.add_child(ghost)
		ghost.global_position = at + Vector3(-3.0 + 2.0 * i, -1.4, -4.0)
		var hoop := Races.light(Races.hoop(sort), 0.0, Color.WHITE)
		root.add_child(hoop)
		hoop.global_position = at + Vector3(0, 0, -5.0)
		i += 1
