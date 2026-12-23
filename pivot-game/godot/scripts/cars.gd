## The city's cars: five kinds (tools/make_cars.py makes the models). Parked cars are real
## physics bodies that sleep until something hits them; traffic cars become one after a crash.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const CarBody = preload("res://scripts/car_body.gd")
const Crumple = preload("res://scripts/crumple.gd")

## size = the lower body box (width, top of the body, length); cab = the cabin box
## (width, top, length, centre z); mass in kg.
const KINDS := {
	"car": {"w": 1.72, "body": 0.9, "l": 3.7, "cab": Vector4(1.45, 1.5, 1.9, 0.3), "mass": 950.0, "wr": 0.31, "wb": 2.35},
	"car_sedan": {"w": 1.78, "body": 0.86, "l": 4.35, "cab": Vector4(1.5, 1.4, 2.0, 0.15), "mass": 1200.0, "wr": 0.32, "wb": 2.7},
	"car_van": {"w": 1.86, "body": 1.05, "l": 4.5, "cab": Vector4(1.6, 1.86, 3.1, 0.45), "mass": 1600.0, "wr": 0.34, "wb": 2.9},
	"car_taxi": {"w": 1.78, "body": 0.86, "l": 4.35, "cab": Vector4(1.5, 1.4, 2.0, 0.15), "mass": 1200.0, "wr": 0.32, "wb": 2.7},
	"car_pickup": {"w": 1.86, "body": 1.02, "l": 4.8, "cab": Vector4(1.6, 1.68, 1.45, -0.55), "mass": 1700.0, "wr": 0.36, "wb": 3.0},
}
const WEIGHTED := ["car", "car", "car", "car_sedan", "car_sedan", "car_sedan", "car_van", "car_van", "car_taxi", "car_pickup", "car_pickup"]
const COLORS := ["#7FC8A9", "#FF8FB1", "#FFD23F", "#4D96FF", "#E63946", "#F4F1EA", "#8E6BFF", "#FF9F45", "#3A3D44", "#2DA44E", "#B8BEC6", "#1B1F3B"]


static func pick(rng: RandomNumberGenerator) -> String:
	return WEIGHTED[rng.randi() % WEIGHTED.size()]


## Every car's lamps: bright lenses by day, properly on at night. (One material per kind, shared
## by all the cars of that kind, whole or merged.)
static func night(on: bool) -> void:
	_lamps = 5.0 if on else 1.0
	if _far_mat != null:
		_far_mat.set_shader_parameter("lamps", _lamps)
	for kind in KINDS:
		var src := Art.model(kind)
		for mi in src.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = mi.mesh
			for s in mesh.get_surface_count():
				var m := mesh.surface_get_material(s) as BaseMaterial3D
				if m == null or not m.resource_name in ["Headlight", "TailLight", "TaxiSign"]:
					continue
				if not m.has_meta("day"):
					m.set_meta("day", m.emission_energy_multiplier)
				m.emission_energy_multiplier = float(m.get_meta("day")) * (5.0 if on else 1.0) if m.resource_name != "TaxiSign" else (2.4 if on else 0.8)
		src.free()


static func model(kind: String, col: Color) -> Node3D:
	var m := Art.model(kind if KINDS.has(kind) else "car")
	if kind != "car_taxi":
		Art.recolor(m, "CarPaint", col)
	return m


const WHEELS := ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]
## Which of a car's materials share a surface when it's drawn as one mesh (their colours go
## into the vertices): [surface, roughness, metallic].
const FOLD := {
	"CarSeat": ["CarMatte", 0.6, 0.0], "CarTrim": ["CarMatte", 0.6, 0.0], "Rubber": ["CarMatte", 0.6, 0.0],
	"Plate": ["CarMatte", 0.6, 0.0], "Ink": ["CarMatte", 0.6, 0.0], "CarAmber": ["CarMatte", 0.6, 0.0],
	"Hubcap": ["CarMetal", 0.2, 0.9], "Chrome": ["CarMetal", 0.2, 0.9], "MirrorGlass": ["CarMetal", 0.2, 0.9],
}
static var _proxies: Dictionary = {}   # "kind|wheels" -> [mesh, paint surfaces, [[wheel name, mesh, transform]...], shadow]
static var _paints: Dictionary = {}    # "kind|surface|colour" -> paint

## Past this far (x City.draw_k) a car is one surface, without what's behind its dark glass:
## what each material turns into there (see shaders/car_far.gdshader for the alphas).
const FAR := 24.0
const FOLD_FAR := {
	"CarPaint": ["CarFar", 0.6, 0.0, 0.0], "TaxiPaint": ["CarFar", 0.6, 0.0, 0.0], "CarGlass": ["CarFar", 0.6, 0.0, 0.2],
	"Hubcap": ["CarFar", 0.6, 0.0, 0.4], "Chrome": ["CarFar", 0.6, 0.0, 0.4], "MirrorGlass": ["CarFar", 0.6, 0.0, 0.4],
	"Headlight": ["CarFar", 0.6, 0.0, 0.6], "TaxiSign": ["CarFar", 0.6, 0.0, 0.6], "TailLight": ["CarFar", 0.6, 0.0, 0.8],
	"CarTrim": ["CarFar", 0.6, 0.0, 1.0], "CarSeat": ["CarFar", 0.6, 0.0, 1.0], "Rubber": ["CarFar", 0.6, 0.0, 1.0],
	"Plate": ["CarFar", 0.6, 0.0, 1.0], "Ink": ["CarFar", 0.6, 0.0, 1.0], "CarAmber": ["CarFar", 0.6, 0.0, 1.0],
	"Checker": ["CarFar", 0.6, 0.0, 1.0], "BedLiner": ["CarFar", 0.6, 0.0, 1.0], "Mattress": ["CarFar", 0.6, 0.0, 1.0],
}
static var _far: Dictionary = {}       # kind -> [mesh, its own paint (a taxi's)]
static var _far_mat: ShaderMaterial
static var _lamps := 1.0


static func _far_data(kind: String) -> Array:
	if not _far.has(kind):
		var src := Art.model(kind)
		var own: Variant = null
		for mi in src.find_children("*", "MeshInstance3D", true, false):
			for s in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).mesh.surface_get_material(s) as BaseMaterial3D
				if m != null and m.resource_name == "TaxiPaint":
					own = m.albedo_color
		_far[kind] = [Art.merge_mesh(src, ["Interior", "SteeringWheel"], FOLD_FAR), own]
		src.free()
	if _far_mat == null:
		_far_mat = ShaderMaterial.new()
		_far_mat.shader = load("res://shaders/car_far.gdshader")
		_far_mat.set_shader_parameter("lamps", _lamps)
	return _far[kind]


## Up to where a car shows its seats and rolls its wheels, with the graphics setting it has now.
static func near_range() -> float:
	return FAR * [1.0, 1.5, 2.0, 2.6][Net.gfx]


## How far a car made by proxy() is drawn (past near_range() the plain one stands in for it).
static func set_range(car: Node3D, dist: float, margin: float = 6.0) -> void:
	var near := minf(near_range(), dist)
	for g in car.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		var whole := gi.name == "Far" or gi.name == "Shadow"
		gi.visibility_range_end = dist if whole else near
		gi.visibility_range_end_margin = margin if whole else 3.0
		if gi.name == "Far":
			gi.visibility_range_begin = near
			gi.visibility_range_begin_margin = 3.0


static func _proxy_data(kind: String, wheels: bool) -> Array:
	var key := "%s|%d" % [kind, int(wheels)]
	if _proxies.has(key):
		return _proxies[key]
	var src := Art.model(kind)
	var mesh := Art.merge_mesh(src, WHEELS if wheels else [], FOLD)
	var paint: Array = []   # (every surface that takes the car's colour)
	for s in mesh.get_surface_count():
		var sm := mesh.surface_get_material(s)
		if sm != null and sm.resource_name == "CarPaint":
			paint.append(s)
	var wl: Array = []
	var done := {}   # a kind's four wheels are mostly one mesh
	if wheels:
		for n in WHEELS:
			var w := src.find_child(n, true, false) as MeshInstance3D
			if w == null:
				continue
			var xf := w.transform
			var up := w.get_parent()
			while up != null and up != src:
				xf = (up as Node3D).transform * xf
				up = up.get_parent()
			if not done.has(w.mesh):
				var holder := Node3D.new()
				var wm := MeshInstance3D.new()
				wm.mesh = w.mesh
				holder.add_child(wm)
				done[w.mesh] = Art.merge_mesh(holder, [], FOLD)
				holder.free()
			wl.append([n, done[w.mesh], xf])
	src.free()
	# (the shadow has the wheels in it either way: round, so nobody sees they don't turn)
	var solid: Mesh = _proxy_data(kind, false)[0] if wheels else mesh
	_proxies[key] = [mesh, paint, wl, Art.shadow_mesh(solid)]
	return _proxies[key]


## The look of a car as the city shows it: one mesh of a few surfaces (a car from Blender is
## two dozen meshes, and the city has hundreds of cars), plus, for the ones that drive, the
## four wheels on their own so they can turn. CarBody swaps the real model in (the bumpers,
## mirrors, lights and glass that come off one by one) the first time something knocks it.
static func proxy(kind: String, col: Color, wheels: bool = false) -> Node3D:
	if not KINDS.has(kind):
		kind = "car"
	var e: Array = _proxy_data(kind, wheels)
	var root := Node3D.new()
	root.name = kind
	root.set_meta("proxy", true)
	root.set_meta("color", col)
	var mi := Art.add_merged(root, e[0], e[3])
	if kind != "car_taxi":
		for s in e[1]:
			var pkey := "%s|%d|%s" % [kind, s, col.to_html()]
			if not _paints.has(pkey):
				var pm: StandardMaterial3D = (mi.mesh.surface_get_material(s) as StandardMaterial3D).duplicate()
				pm.albedo_color = col
				_paints[pkey] = pm
			mi.set_surface_override_material(s, _paints[pkey])
	for w in e[2]:
		var wm := MeshInstance3D.new()
		wm.name = w[0]
		wm.mesh = w[1]
		wm.transform = w[2]
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wm)
	var fd := _far_data(kind)
	var fm := MeshInstance3D.new()
	fm.name = "Far"
	fm.mesh = fd[0]
	fm.material_override = _far_mat
	fm.set_instance_shader_parameter("paint", fd[1] if fd[1] != null else col)
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.set_meta("keep", true)      # (its paint is its own: it can't go into a multimesh)
	fm.set_meta("no_dent", true)
	root.add_child(fm)
	set_range(root, 150.0 * [1.0, 1.5, 2.0, 2.6][Net.gfx])
	return root


## Collision boxes for a car of `kind` (on `body`, in the car's own frame).
static func shapes(body: Node, kind: String) -> void:
	var k: Dictionary = KINDS.get(kind, KINDS["car"])
	var top: float = k["body"]
	Art.shape_box(body, Vector3(0, top * 0.5, 0), Vector3(k["w"], top, k["l"]))
	var cab: Vector4 = k["cab"]
	Art.shape_box(body, Vector3(0, (top + cab.y) * 0.5, cab.w), Vector3(cab.x, cab.y - top, cab.z))


## A parked car: a sleeping rigid body (so the truck can shove it, dent it, flip it).
static func parked(root: Node3D, kind: String, col: Color, pos: Vector3, yaw: float) -> RigidBody3D:
	var b := CarBody.new()
	b.name = "Parked_" + kind
	b.add_to_group("parked_cars")
	b.set_meta("base", pos)    # where it was parked (the same on every peer: free roam finds it by this)
	b.set_meta("color", col)
	b.position = pos + Vector3(0, 0.02, 0)
	b.rotation.y = yaw
	b.setup(proxy(kind, col), kind)
	Art.smooth(b)
	root.add_child(b)
	b.sleeping = true
	return b


## Where the driver's eyes are in a car of `kind` (i 1: the passenger's), and how big people are in it.
const RIDER := 0.8

static func seat(kind: String, i := 0) -> Vector3:
	var spec: Dictionary = KINDS.get(kind, KINDS["car"])
	var cab: Vector4 = spec["cab"]
	return Vector3(-0.36 if i == 0 else 0.36, lerpf(spec["body"], cab.y, 0.62), cab.w - cab.z * 0.5 + 0.72)


## Rolls the wheels of a car model by `angle` (radians around the axle).
static func spin_wheels(m: Node3D, angle: float) -> void:
	var wheels: Array = m.get_meta("wheels", [])
	if wheels.is_empty():
		for n in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
			var w: Node3D = m.find_child(n, true, false)
			if w != null:
				wheels.append([w, w.transform])
		m.set_meta("wheels", wheels)
	for e in wheels:
		var w: Node3D = e[0]
		if not is_instance_valid(w) or w.has_meta("detached"):
			continue
		var base: Transform3D = e[1]
		w.transform = Transform3D(Basis(Vector3.RIGHT, -angle) * base.basis, base.origin)


## A knock at `p` (in `ref`'s space) cracks the car's glass at the nearest point of it, if the
## knock is hard enough for how far away that is.
static func crack_glass(glass: MeshInstance3D, ref: Node3D, p: Vector3, dv: float, seed: int) -> void:
	if glass.has_meta("smashed") or not glass.is_inside_tree():
		return
	var q: Vector3 = glass.global_transform.affine_inverse() * (ref.global_transform * p)
	var near: Array = Crumple.on_glass(glass, q)
	if near[1] > 0.25 + dv * 0.13:
		return
	Crumple.crack(glass, near[0], clampf(0.18 + dv * 0.055, 0.3, 0.7), seed)
