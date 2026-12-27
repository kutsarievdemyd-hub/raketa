## The 13th precinct, at the end of the street west of town: where the patrol cars live and whoever gets
## arrested wakes up. The house is tools/make_police.py's; what stands in it, who's on duty, and the yard
## in front of it are here. Built after everything else in the islands, from a random stream of its own.
extends RefCounted

const Airport = preload("res://scripts/airport.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Interiors = preload("res://scripts/interiors.gd")
const Sites = preload("res://scripts/sites.gd")

const AT := Vector3(-197.0, 0.0, 148.0)
const EAST := -PI / 2
const WALK := -175.2                 # where the pavement begins
const COP := ["ped_police"]
const WHO := {
	"sergeant": [COP, ["till"]], "clerk": [COP, ["phone"]], "visitor": [["ped_granny"], ["fist"]], "queue": [["ped_tourist"], ["map"]],
	"inmate": [["ped_mime"], ["reach"]], "guard": [COP, ["coffee"]], "clues": [COP, ["cross"]], "snacker": [COP, ["eat"]], "smoker": [COP, ["coffee"]],
}
const SITS := {"waiting": [["ped_punk", "ped_nun"], ["slouch", "sit"], 0.48, "on"]}


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var was: String = c.get("town", "")
	c["town"] = "outer"
	Sites.clear(c, Rect2(AT.x - 9.5, AT.z - 16.0, WALK - AT.x + 9.5, 41.0))
	var s: Dictionary = Sites.put(c, "cv_police", AT, EAST, rng, {"who": WHO, "sits": SITS})["spots"]
	c["cell"] = s["cell"][0]
	_furnish(c, s, rng)
	_yard(c, s, rng)
	c["town"] = was


## From the house's own frame (x along its front, z negative in front of it, positive behind) to the world.
static func _in(x: float, z: float, y := 0.3) -> Vector3:
	return AT + Basis(Vector3.UP, EAST) * Vector3(x, y, z)


static func _furnish(c: Dictionary, s: Dictionary, rng: RandomNumberGenerator) -> void:
	var crowd: Dictionary = Airport._crowd(c, AT, 26.0)
	# three desks, whoever's at them, and what they can't find their keys under
	var i := 0
	for q in s["desk"]:
		var at: Vector3 = q[0]
		var yaw: float = q[1]
		var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
		_put(c, "office_chair", at, yaw, 9.0)
		_put(c, "office_desk", at + ahead * 0.72, yaw + PI, 45.0)
		_put(c, "coat_rack" if i == 1 else "plant", at + ahead * 0.72 + ahead.cross(Vector3.UP) * 1.25, yaw, 9.0)
		Airport._who(c, crowd, "ped_police", at, yaw, ["desk", "slouch", "desk"][i], rng, 0.48)
		i += 1
	for q in s["cabinet"]:
		_put(c, "filing_cabinet", q[0], float(q[1]) + PI, 38.0)
	for q in s["cooler"]:
		_put(c, "water_cooler", q[0], float(q[1]) + PI, 16.0)
	for q in s["plant"]:
		_put(c, "plant", q[0], rng.randf() * TAU, 7.0)
	for q in s["flag"]:
		_put(c, "flag_stand", q[0], q[1], 8.0)
	for q in s["toilet"]:
		_put(c, "toilet", q[0], float(q[1]) + PI, 28.0)
	for q in s["fridge"]:
		_put(c, "fridge", q[0], float(q[1]) + PI, 60.0)
	for q in s["table"]:
		_put(c, "dining_table", q[0], q[1], 22.0)
	for q in s["coffee"]:
		_put(c, "kitchenette", q[0], float(q[1]) + PI, 80.0)
	for q in s["clock"]:
		City._prop(c, "wall_clock", q[0], q[1], Vector3.ZERO, 60.0)


## Something loose that belongs in a room: it's pushed about, falls over and breaks.
static func _put(c: Dictionary, model: String, at: Vector3, yaw: float, mass: float) -> RigidBody3D:
	var box: AABB = Interiors.model_aabb(model)
	var m := preload("res://scripts/art.gd").prop(model)
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	m.position = shift
	var holder := Node3D.new()
	holder.add_child(m)
	City._knock_node(c, holder, "Knock_" + model, mass, at, yaw, box.size * 0.96, 60.0, "clang" if model in ["filing_cabinet", "trash_can", "fridge"] else "bonk")
	var b := holder.get_parent() as RigidBody3D
	b.set_meta("kind", model)
	b.set_meta("box", AABB(box.position + shift, box.size))
	return b


static func _yard(c: Dictionary, s: Dictionary, rng: RandomNumberGenerator) -> void:
	# the way in, and the drive to the carport
	var door := _in(0.0, 0.0).z
	City._flat(c, Rect2(AT.x + 9.3, door - 3.4, WALK - AT.x - 9.3, 7.9), 0.02, c["paving"])
	var a := _in(13.9, 0.0).z
	var b := _in(23.5, 0.0).z
	City._flat(c, Rect2(AT.x - 1.4, a, WALK - AT.x + 1.4, b - a), 0.02, c["asphalt"])
	# hedges along the front, and round the flowers that nobody's allowed to step on
	for e in [[-13.2, -4.0], [4.9, 13.2]]:
		City._hedge(c, _in(e[0], -8.6, 0.0), _in(e[1], -8.6, 0.0), 0.8)
	# (their crowns are wide: well away from the walls, and none in front of the sign)
	for e in [Vector2(-12.6, -16.5), Vector2(10.0, -16.8), Vector2(-9.5, 15.0), Vector2(5.5, 16.0), Vector2(26.5, 9.0)]:
		City._prop(c, "tree", _in(e.x, e.y, 0.0), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 120.0)
	for x in [-4.4, 5.6]:
		City._prop(c, "street_lamp", _in(x, -19.0, 0.0), EAST + (PI if x > 0.0 else 0.0), Vector3(0.25, 4.0, 0.25), 160.0)
	City._prop(c, "bench", _in(-3.0, -15.0, 0.0), EAST - PI / 2, Vector3(1.6, 0.9, 0.5), 90.0)
	City._prop(c, "trash_can", _in(-3.1, -13.2, 0.0), 0.4, Vector3(0.6, 0.95, 0.6), 80.0)
	# the fleet: two at home, and an empty place (we know where that one is)
	var n := 0
	for q in s["car"]:
		if n != 1:
			Cars.parked(c["root"], "car_police", Color("#F4F4F0"), (q[0] as Vector3) + Vector3(0, 0.03, 0), float(q[1]) + rng.randf_range(-0.04, 0.04))
		n += 1
	Cars.parked(c["root"], "car_police", Color("#F4F4F0"), _in(17.6, -13.5, 0.05), EAST + PI + 0.1)
