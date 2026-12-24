## The little pictures on the loading card: the truck (without its wheels), a wheel, and whoever's
## waiting for it. Needs a renderer: run it as a scene, OUT=/some/dir says where to.
##   xvfb-run -a godot --rendering-method forward_plus res://../tools/card_art.tscn  (see card.sh)
extends Node

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Pet = preload("res://scripts/pet.gd")

var out := OS.get_environment("OUT")


func _ready() -> void:
	Net.gfx = 2
	await _truck()
	await _wheel()
	await _client("akimbo", "client.png")
	await _client("cheer", "client_yes.png")
	get_tree().quit()


func _stage(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#C9D8F2")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.12
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 58.0, 0.0)
	sun.light_color = Color("#FFE8C8")
	sun.light_energy = 2.3
	sun.shadow_enabled = true
	vp.add_child(sun)
	return vp


func _camera(vp: SubViewport, at: Vector3, to: Vector3, high: float) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = high
	cam.far = 60.0
	vp.add_child(cam)
	cam.look_at_from_position(at, to, Vector3.UP)
	cam.current = true


func _take(vp: SubViewport, file: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()
	im.save_png(out + "/" + file)
	print("CARD ", file, " ", im.get_size(), " used ", im.get_used_rect())
	vp.queue_free()


func _truck() -> void:
	var vp := _stage(Vector2i(1200, 640))
	var t := Art.model("truck")
	vp.add_child(t)
	for n in ["WheelF_L", "WheelF_R", "WheelM_L", "WheelM_R", "WheelR_L", "WheelR_R"]:
		var w := t.find_child(n, true, false) as Node3D
		if w != null:
			print("WHEEL ", n, " at ", w.position)
			w.visible = false
	# (their couch didn't fit)
	var c := Art.model("couch")
	c.position = Vector3(0.1, 3.62, 0.5)
	c.rotation = Vector3(0, PI * 0.5, 0.0)
	vp.add_child(c)
	for z in [-0.35, 1.35]:
		Art.mesh_box(vp, Vector3(0.1, 3.72, z), Vector3(1.25, 0.94, 0.07), Art.flat(Color("#FFC93C"), 0.6))
	var l := Art.model("lamp")
	l.position = Vector3(0.2, 3.2, 2.0)
	l.rotation.x = 0.25
	vp.add_child(l)
	_camera(vp, Vector3(20, 2.75, 0), Vector3(0, 2.75, 0), 5.8)
	await _take(vp, "truck.png")


func _wheel() -> void:
	var vp := _stage(Vector2i(256, 256))
	var t := Art.model("truck")
	vp.add_child(t)
	var w := t.find_child("WheelF_R", true, false) as Node3D
	var at := w.global_position
	for g in t.find_children("*", "GeometryInstance3D", true, false):
		if not w.is_ancestor_of(g) and g != w:
			g.visible = false
	_camera(vp, at + Vector3(20 if at.x > 0 else -20, 0, 0), at, 1.12)
	await _take(vp, "wheel.png")


func _client(does: String, file: String) -> void:
	var vp := _stage(Vector2i(520, 520))
	var m: Node3D = Folk.make("client", 0)
	vp.add_child(m)
	m.rotation.y = -PI * 0.7
	m.act(does)
	var cat: Node3D = Pet.make("cat_grey", 0)
	vp.add_child(cat)
	cat.position = Vector3(0, 0, -0.62)
	cat.rotation.y = -PI * 0.66
	cat.act("sit")
	var post := Art.flat(Color("#E9E4D8"), 0.5)
	Art.mesh_box(vp, Vector3(0, 0.95, 0.72), Vector3(0.08, 1.9, 0.08), post)
	Art.mesh_box(vp, Vector3(0.05, 1.72, 0.72), Vector3(0.05, 0.42, 1.0), Art.flat(Color("#2DA44E"), 0.5))
	var s := Label3D.new()
	s.text = "DROP-OFF"
	s.font = load("res://scripts/ui.gd").title()
	s.font_size = 96
	s.pixel_size = 0.0021
	s.outline_size = 0
	s.position = Vector3(0.09, 1.72, 0.72)
	s.rotation.y = PI * 0.5
	vp.add_child(s)
	_camera(vp, Vector3(20, 1.05, 0.12), Vector3(0, 1.05, 0.12), 2.25)
	for i in 40:
		Folk.tick(0.05, Vector3(5, 1, 0), i)
		cat.step(0.05)
	await _take(vp, file)
