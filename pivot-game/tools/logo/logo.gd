## The logo and the icon, with the crew as it looks in the game: letters from letters.py, people from assets/folk, on a
## clear background. post.py makes the stickers of them.
##
##   blender -b --python tools/logo/letters.py -- /tmp/letters.glb
##   cd godot; LETTERS=/tmp/letters.glb OUT=/tmp/logo WHAT=logo,icon xvfb-run -a -s "-screen 0 640x480x24" godot ../tools/logo/logo.tscn
extends Node3D

const Folk = preload("res://scripts/folk.gd")

var letters := {}
var vp: SubViewport
var root: Node3D
var cam: Camera3D


func _ready() -> void:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(OS.get_environment("LETTERS"), st)
	var sc := doc.generate_scene(st)
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		letters[String(m.name)] = m.mesh
	for what in OS.get_environment("WHAT").split(","):
		_open(Vector2i(2400, 1640) if what == "logo" else Vector2i(1600, 1600))
		call("_" + what)
		for i in 14:
			Folk.tick(0.05, cam.global_position, -cam.global_basis.z)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(OS.get_environment("OUT") + "_" + what + ".png")
		print("DRAWN ", what)
		vp.free()
	get_tree().quit()


func _open(size: Vector2i) -> void:
	vp = SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size = 4096
	add_child(vp)
	root = Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#DCE8FF")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 152, 0)
	sun.light_color = Color("#FFF3DC")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_blur = 1.4
	root.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, -40, 0)
	rim.light_color = Color("#BFE0FF")
	rim.light_energy = 0.55
	root.add_child(rim)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.current = true


const INK := Color("#1B1F2A")

func _paint(low: String, high: String, side: String, h: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
uniform vec3 low : source_color; uniform vec3 high : source_color; uniform vec3 side : source_color; uniform float h = 0.7;
varying vec3 at; varying vec3 n;
void vertex() { at = VERTEX; n = NORMAL; }
void fragment() {
	float k = smoothstep(0.1, 0.9, at.y / h);
	vec3 c = mix(low, high, k);
	c = mix(c, high * 1.15, 0.35 * smoothstep(0.50, 0.52, at.y / h));
	ALBEDO = mix(side, c, smoothstep(0.15, 0.5, abs(n.z)));
	ROUGHNESS = 0.32; SPECULAR = 0.5;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("low", Color(low))
	m.set_shader_parameter("high", Color(high))
	m.set_shader_parameter("side", Color(side))
	m.set_shader_parameter("h", h)
	return m


const WIDE := [0.467, 0.411, 0.536, 0.525, 0.603, 0.536, 0.618, 0.612, 0.536, 0.411, 0.218]     # (letters.py says)

## A row of letters, its middle at `mid`: [up, turn, size] each. The camera looks along +z, so right is -x.
func _word(from: int, list: Array, mid: Vector2, gap: float, m: Material, z := 0.0) -> Array:
	var long := -gap
	for i in list.size():
		long += WIDE[from + i] * list[i][2] + gap
	var x := mid.x - long * 0.5
	var at: Array = []
	for i in list.size():
		var e: Array = list[i]
		var w: float = WIDE[from + i] * e[2]
		var mi := MeshInstance3D.new()
		mi.mesh = letters["L%d" % (from + i)]
		mi.material_override = m
		mi.position = Vector3(-(x + w * 0.5), mid.y + e[0], z)
		mi.rotation = Vector3(0, PI - (x + w * 0.5) * 0.03, deg_to_rad(e[1]))
		mi.scale = Vector3(e[2], e[2], 1.9)
		root.add_child(mi)
		at.append(x + w * 0.5)
		x += w + gap
	return at


func _who(kind: String, x: float, y: float, z: float, yaw: float, pose: String, col: int, big := 1.0, tip := 0.0) -> Node3D:
	var f: Node3D = Folk.make(kind, 0)
	root.add_child(f)
	f.position = Vector3(-x, y, z)
	f.rotation = Vector3(0, deg_to_rad(yaw), deg_to_rad(tip))
	f.scale = Vector3.ONE * big
	f.colour(Net.COLORS[col])
	f.act(pose)
	f.idle = false
	f._apply(1.0, true)
	f.watching = cam
	return f


func _logo() -> void:
	# (x to the right of whoever looks, y up, metres)
	_word(4, [[0.0, 5, 2.5], [-0.08, -3, 2.45], [0.06, 2, 2.5], [-0.06, -4, 2.5], [0.03, 3, 2.5], [-0.05, -3, 2.45], [0.05, -8, 2.85]], Vector2(0, 0), 0.10, _paint("#F5A800", "#FFD94A", "#A96A06", 0.64))
	_word(0, [[-0.06, 6, 1.85], [0.05, -2, 1.85], [0.07, 2, 1.85], [-0.05, -6, 1.85]], Vector2(0, 1.86), 0.06, _paint("#C4241F", "#FF5348", "#74110F", 0.64))
	# (behind the big letters, from the belt up: there are no legs)
	for e in [["mover2_police", -3.78, 0.34, 0.95, 16, "akimbo", 1, 6], ["mover_fire", -2.62, 0.36, 1.25, 8, "wave", 0, 2], ["mover3_army", 2.66, 0.36, 1.25, -8, "cheer", 2, -2], ["mover4_doctor", 3.80, 0.34, 0.95, -16, "scared", 3, -7]]:
		var f := _who(e[0], e[1], e[2], e[3], e[4], e[5], e[6], 1.72, e[7])
		for b in [Folk.LEG_L, Folk.LEG_R]:
			f.sk.set_bone_pose_scale(b, Vector3.ONE * 0.001)
	cam.fov = 22.0
	cam.look_at_from_position(Vector3(0, 2.7, -17.5), Vector3(0, 1.95, 0))


func _icon() -> void:
	_who("mover_fire", 0.12, 0.0, 0.0, 10, "scared", 0, 1.0, -5)
	cam.fov = 16.5
	cam.look_at_from_position(Vector3(0, 1.62, -3.4), Vector3(0, 1.545, 0))
