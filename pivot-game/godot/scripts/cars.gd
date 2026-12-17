## The city's cars: five kinds (tools/make_cars.py makes the models). Parked cars are real
## physics bodies that sleep until something hits them; traffic cars become one after a crash.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const CarBody = preload("res://scripts/car_body.gd")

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


static func model(kind: String, col: Color) -> Node3D:
	var m := Art.model(kind if KINDS.has(kind) else "car")
	if kind != "car_taxi":
		Art.recolor(m, "CarPaint", col)
	return m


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
	var m := model(kind, col)
	b.setup(m, kind)
	root.add_child(b)
	b.sleeping = true
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = 150.0 * [1.0, 1.5, 2.0, 2.6][Net.gfx]
		g.visibility_range_end_margin = 6.0
	return b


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
