## The guns' pictures for the belt at the bottom of the screen: each of them from the side, on nothing, into one strip.
##   xvfb-run -a -s "-screen 0 640x360x24" $G res://../tools/... (see tools/gun_icons.tscn); OUT=strip.png
extends Node3D

const Arch = preload("res://scripts/arch.gd")
const Guns = preload("res://scripts/guns.gd")
const W := 224
const H := 112

func _ready() -> void:
	var strip := Image.create(W * Guns.ORDER.size(), H, false, Image.FORMAT_RGBA8)
	for i in Guns.ORDER.size():
		var vp := SubViewport.new()
		vp.size = Vector2i(W * 3, H * 3)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0, 0, 0, 0)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color.WHITE
		env.environment.ambient_light_energy = 0.75
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, 130, 0)
		sun.light_energy = 1.3
		vp.add_child(sun)
		var m := MeshInstance3D.new()
		m.mesh = Arch.book("gn_" + Guns.ORDER[i]).whole
		vp.add_child(m)
		var b := m.mesh.get_aabb()
		var mid := b.get_center()
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		# (from its left, a bit from the front and from above: the muzzle on the left)
		var dir := Vector3(-1.0, 0.32, -0.28).normalized()
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = maxf(b.size.z / 2.0 * 1.10, b.size.y * 1.25 + b.size.z * 0.1)
		vp.add_child(cam)
		cam.look_at_from_position(mid + dir * 5.0, mid)
		cam.current = true
		for k in 8:
			await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(W, H, Image.INTERPOLATE_LANCZOS)
		strip.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(W * i, 0))
		vp.queue_free()
	strip.save_png(OS.get_environment("OUT"))
	print("ICONS DONE")
	get_tree().quit()
