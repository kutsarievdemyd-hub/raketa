## Builds level 1, "The Walk-Up": a street with the moving truck, a lobby, a U-shaped
## staircase, the 2nd-floor corridor ("FLOOR 9") and Mrs. Higgins' apartment.
## Layout (meters): building front at z=0, street toward +z, interior toward -z, y is up.
extends RefCounted

const Art = preload("res://scripts/art.gd")

const FLOOR2 := 3.2
const STEP_RISE := 0.16
const STEP_RUN := 0.4

## Apartment bounds (items inside count as delivered) and the rug (where the couch must go).
const APT_MIN := Vector3(-12.0, 3.0, -10.0)
const APT_MAX := Vector3(-5.0, 7.0, -0.3)
const RUG_MIN := Vector3(-10.2, 3.0, -6.6)
const RUG_MAX := Vector3(-6.8, 5.5, -3.2)


static func build(root: Node3D) -> Dictionary:
	var m := {
		"brick": Art.surface("brick", 2.0),
		"plaster": Art.surface("plaster", 3.0),
		"plaster_warm": Art.surface("plaster", 3.0, Color(1.0, 0.93, 0.85)),
		"wallpaper": Art.surface("wallpaper", 1.6),
		"tiles": Art.surface("tiles", 2.4),
		"wood": Art.surface("wood", 3.0),
		"carpet": Art.surface("carpet", 1.2),
		"concrete": Art.surface("concrete", 3.0),
		"asphalt": Art.surface("asphalt", 6.0),
		"sidewalk": Art.surface("concrete", 1.5, Color(0.92, 0.9, 0.86)),
		"trim": Art.flat(Color("#EDE6D6"), 0.5),
		"frame": Art.flat(Color("#F4F1EA"), 0.45),
		"window": Art.glow(Color("#FFD9A0"), 1.6),
		"window_dark": Art.flat(Color("#2C3E55"), 0.1, 0.4),
		"neighbor_a": Art.surface("plaster", 3.0, Color(0.78, 0.86, 0.95)),
		"neighbor_b": Art.surface("plaster", 3.0, Color(0.98, 0.85, 0.7)),
		"neighbor_c": Art.surface("brick", 2.0, Color(0.85, 0.85, 0.85)),
		"teal": Art.flat(Color("#2A9D8F"), 0.6),
		"metal": Art.flat(Color("#B8BEC6"), 0.35, 0.7),
		"dark": Art.flat(Color("#2B2F36"), 0.6),
	}
	_street(root, m)
	_facade(root, m)
	_lobby(root, m)
	_stairs(root, m)
	_corridor(root, m)
	_apartment(root, m)
	_truck(root)
	_lights(root)
	return {
		"spawns": [Vector3(-0.8, 0.1, 3.6), Vector3(0.8, 0.1, 3.6), Vector3(-0.8, 0.1, 2.4), Vector3(0.8, 0.1, 2.4)],
		"spawn_yaw": PI,  # facing the truck (+z)
		"drill_pos": Vector3(-4.8, 1.2, -4.0),
		"client_pos": Vector3(-11.0, FLOOR2, -8.8),
		"karen_pos": Vector3(-2.4, FLOOR2 + 0.05, -6.6),
		"karen_door": Vector3(-1.6, FLOOR2 + 0.05, -4.9),
		"cat_pos": Vector3(-2.0, 0.3, -3.0),
		"cat_min": Vector3(-4.4, 0, -7.8),
		"cat_max": Vector3(4.4, 0, -1.0),
		"banana_pos": Vector3(3.6, 0.05, -7.6),
	}


# ------------------------------------------------------------------ street

static func _street(root: Node3D, m: Dictionary) -> void:
	# ground: street in front, plain ground elsewhere (no overlapping tops, so no z-fighting)
	Art.block(root, Vector3(-40, -1, 0), Vector3(40, 0, 45), m["asphalt"])
	Art.block(root, Vector3(-40, -1, -40), Vector3(-12.3, 0, 0), m["concrete"])
	Art.block(root, Vector3(5.3, -1, -40), Vector3(40, 0, 0), m["concrete"])
	Art.block(root, Vector3(-12.3, -1, -40), Vector3(5.3, 0, -15.3), m["concrete"])
	# sidewalk + curb (visual, flush with the road)
	Art.mesh_box(root, Vector3(-3.5, 0.006, 1.6), Vector3(60, 0.012, 3.2), m["sidewalk"])
	Art.mesh_box(root, Vector3(-3.5, 0.03, 3.25), Vector3(60, 0.06, 0.18), m["trim"])
	# lane markings
	for i in 10:
		Art.mesh_box(root, Vector3(-30.0 + i * 6.5, 0.008, 18.0), Vector3(3.0, 0.01, 0.18), Art.flat(Color("#E9E4D4"), 0.6))
	# invisible walls so nobody wanders off
	for spec in [[Vector3(-14, 0, 0), Vector3(-13.8, 6, 30)], [Vector3(13.8, 0, 0), Vector3(14, 6, 30)], [Vector3(-14, 0, 29.8), Vector3(14, 6, 30)]]:
		var sb := Art.block(root, spec[0], spec[1], null)
		for c in sb.get_children():
			if c is MeshInstance3D:
				c.queue_free()
	# neighboring buildings so the street feels like a street
	_neighbor(root, Vector3(-30, 0, -14), Vector3(-12.3, 11, 0), m["neighbor_a"], m)
	_neighbor(root, Vector3(5.3, 0, -14), Vector3(26, 13, 0), m["neighbor_b"], m)
	_neighbor(root, Vector3(-30, 0, 30), Vector3(-6, 10, 40), m["neighbor_c"], m, true)
	_neighbor(root, Vector3(-6, 0, 30), Vector3(14, 14, 40), m["neighbor_a"], m, true)
	_neighbor(root, Vector3(14, 0, 30), Vector3(30, 9, 40), m["neighbor_b"], m, true)
	# street lamps
	for x in [-9.0, 9.0]:
		var pole := Art.solid(root, Vector3(x, 2.2, 3.0), Vector3(0.14, 4.4, 0.14), m["dark"])
		Art.mesh_box(root, Vector3(x, 4.45, 3.35), Vector3(0.2, 0.1, 0.8), m["dark"])
		Art.mesh_box(root, Vector3(x, 4.36, 3.6), Vector3(0.3, 0.08, 0.3), Art.glow(Color("#FFE6B0"), 3.0))
	# a fire hydrant, because every street needs one
	var hyd := Art.solid(root, Vector3(-4.0, 0.35, 2.6), Vector3(0.28, 0.7, 0.28), Art.flat(Color("#D62828"), 0.5))
	Art.mesh_box(root, Vector3(-4.0, 0.75, 2.6), Vector3(0.36, 0.1, 0.36), Art.flat(Color("#D62828"), 0.5))


static func _neighbor(root: Node3D, a: Vector3, b: Vector3, mat: Material, m: Dictionary, faces_south: bool = false) -> void:
	Art.block(root, a, b, mat)
	# windows on the street-facing side
	var z := a.z - 0.02 if faces_south else b.z + 0.02
	var floors := int((b.y - 1.0) / 3.2)
	var x := a.x + 1.5
	while x < b.x - 1.0:
		for f in floors:
			var y := 1.8 + f * 3.2
			var lit := ((int(x * 7.0) + f * 3) % 5) < 2
			Art.mesh_box(root, Vector3(x, y, z), Vector3(1.1, 1.4, 0.04), m["frame"])
			Art.mesh_box(root, Vector3(x, y, z + (-0.01 if faces_south else 0.01)), Vector3(0.9, 1.2, 0.04), m["window"] if lit else m["window_dark"])
		x += 2.6


# ------------------------------------------------------------------ building

static func _facade(root: Node3D, m: Dictionary) -> void:
	var b: Material = m["brick"]
	# front wall with the entrance (1.4 m wide, 2.4 m tall)
	Art.block(root, Vector3(-12.3, 0, -0.3), Vector3(-0.7, 9.8, 0), b)
	Art.block(root, Vector3(0.7, 0, -0.3), Vector3(5.3, 9.8, 0), b)
	Art.block(root, Vector3(-0.7, 2.4, -0.3), Vector3(0.7, 9.8, 0), b)
	# cornice + roof edge
	Art.mesh_box(root, Vector3(-3.5, 9.85, 0.05), Vector3(17.8, 0.3, 0.5), m["trim"])
	Art.mesh_box(root, Vector3(-3.5, 3.15, 0.03), Vector3(17.6, 0.12, 0.12), m["trim"])
	Art.mesh_box(root, Vector3(-3.5, 6.35, 0.03), Vector3(17.6, 0.12, 0.12), m["trim"])
	# door frame + awning
	var df := Art.model("door_frame")
	df.position = Vector3(0, 0, -0.08)
	df.scale = Vector3(1.25, 1.0, 1.1)
	root.add_child(df)
	Art.solid(root, Vector3(0, 2.75, 0.6), Vector3(2.6, 0.12, 1.3), m["teal"])
	Art.label(root, Vector3(0, 3.0, 1.0), "9 HIGGINS ST.", 40, Color("#FFFFFF"), false).rotation.y = 0
	var sign := Art.model("sign_ooo")
	sign.position = Vector3(1.25, 1.55, 0.03)
	sign.rotation.y = PI
	root.add_child(sign)
	# windows: floor 1 (Drill Guy + lobby), floors 2 and 3
	var cols := [-10.0, -7.0, 2.8]
	for f in 3:
		for x in cols:
			if f == 0 and x > 0:
				continue
			var y := 1.6 + f * 3.2
			_window(root, Vector3(x, y, 0.0), m, f != 1 or x > 0)
	_window(root, Vector3(-3.2, 4.8, 0.0), m, false)
	_window(root, Vector3(-3.2, 8.0, 0.0), m, true)


static func _window(root: Node3D, center: Vector3, m: Dictionary, lit: bool) -> void:
	Art.mesh_box(root, center + Vector3(0, 0, 0.04), Vector3(1.3, 1.6, 0.08), m["frame"])
	Art.mesh_box(root, center + Vector3(0, 0, 0.07), Vector3(1.1, 1.4, 0.04), m["window"] if lit else m["window_dark"])
	Art.mesh_box(root, center + Vector3(0, 0, 0.1), Vector3(0.06, 1.4, 0.03), m["frame"])
	Art.mesh_box(root, center + Vector3(0, -0.85, 0.12), Vector3(1.5, 0.08, 0.22), m["trim"])


static func _lobby(root: Node3D, m: Dictionary) -> void:
	# floor (tiles) is its own slab so it doesn't fight with the street
	Art.block(root, Vector3(-5, -1, -8.5), Vector3(5, 0, -0.3), m["tiles"])
	Art.block(root, Vector3(-12.3, -1, -15.3), Vector3(-5, 0, -0.3), m["concrete"])
	# walls
	Art.block(root, Vector3(-5.3, 0, -8.8), Vector3(-5, 3.2, -0.3), m["plaster"])  # west (Drill Guy's flat behind)
	Art.block(root, Vector3(5, 0, -15.3), Vector3(5.3, 6.8, -0.3), m["plaster"])  # east, full height
	Art.block(root, Vector3(-5, 0, -8.8), Vector3(0, 3.2, -8.5), m["plaster"])  # north (stairs open at x 2.6..5)
	Art.block(root, Vector3(0, 0, -8.8), Vector3(2.6, 2.85, -8.5), m["plaster"])  # under the top of flight B
	Art.block(root, Vector3(2.6, 3.2, -8.8), Vector3(5, 6.8, -8.5), m["plaster"])  # above the stair opening
	# ceiling (its top is the 2nd floor)
	Art.block(root, Vector3(-5, 3.0, -8.5), Vector3(5, FLOOR2, -0.3), m["plaster"])
	# plaster over the brick on the inside of the front wall
	Art.mesh_box(root, Vector3(-2.85, 1.5, -0.31), Vector3(4.3, 3.0, 0.02), m["plaster"])
	Art.mesh_box(root, Vector3(2.85, 1.5, -0.31), Vector3(4.3, 3.0, 0.02), m["plaster"])
	# baseboards
	Art.mesh_box(root, Vector3(-4.98, 0.06, -4.4), Vector3(0.04, 0.12, 8.2), m["trim"])
	Art.mesh_box(root, Vector3(4.98, 0.06, -4.4), Vector3(0.04, 0.12, 8.2), m["trim"])
	# props
	var mb := Art.model("mailboxes")
	mb.position = Vector3(4.9, 0.6, -3.0)
	mb.rotation.y = PI / 2
	root.add_child(mb)
	Art.shape_box(Art.solid(root, Vector3(4.82, 1.0, -3.0), Vector3(0.18, 0.8, 1.0), null, Basis(), false), Vector3.ZERO, Vector3(0.18, 0.8, 1.0))
	# the elevator that never works
	Art.mesh_box(root, Vector3(-2.0, 1.1, -8.47), Vector3(1.4, 2.2, 0.04), m["metal"])
	Art.mesh_box(root, Vector3(-2.0, 1.1, -8.44), Vector3(0.02, 2.2, 0.02), m["dark"])
	Art.mesh_box(root, Vector3(-2.0, 2.45, -8.46), Vector3(0.8, 0.2, 0.04), m["dark"])
	Art.label(root, Vector3(-2.0, 2.45, -8.42), "▲ 1 ▼", 28, Color("#FF6B6B"), false)
	var s := Art.model("sign_ooo")
	s.position = Vector3(-2.0, 1.5, -8.42)
	s.rotation.y = PI
	root.add_child(s)
	Art.label(root, Vector3(-2.0, 2.0, -8.4), "The elevator is broken. It's always broken.", 18, Color("#333333"), false).outline_size = 0
	# Drill Guy's door
	var d := Art.model("door_leaf")
	d.position = Vector3(-4.97, 0, -3.45)
	d.rotation.y = -PI / 2
	root.add_child(d)
	Art.label(root, Vector3(-4.9, 2.35, -4.0), "1B", 32, Color("#FFFFFF"), false).rotation.y = PI / 2
	_prop(root, "plant", Vector3(-4.4, 0, -0.9), 0.0)
	_prop(root, "plant", Vector3(4.4, 0, -0.9), 1.0)
	_prop(root, "radiator", Vector3(-3.2, 0, -0.45), 0.0)
	var p := Art.model("painting")
	p.position = Vector3(1.8, 1.7, -8.46)
	p.rotation.y = PI
	root.add_child(p)
	_ceiling_lamp(root, Vector3(-1.0, 3.0, -4.0))
	_ceiling_lamp(root, Vector3(3.6, 3.0, -6.5))
	# welcome mat
	Art.mesh_box(root, Vector3(0, 0.008, -1.0), Vector3(1.4, 0.016, 0.9), Art.flat(Color("#7A3B2E"), 0.95))


static func _stairs(root: Node3D, m: Dictionary) -> void:
	# stairwell shell
	Art.block(root, Vector3(-0.3, 0, -15.3), Vector3(0, 6.8, -8.5), m["plaster_warm"])
	Art.block(root, Vector3(-0.3, 0, -15.3), Vector3(5.3, 6.8, -15.0), m["plaster_warm"])
	Art.block(root, Vector3(-0.3, 6.6, -15.3), Vector3(5.3, 6.8, -8.5), m["plaster"])
	Art.block(root, Vector3(0, -1, -15.0), Vector3(5, 0, -8.5), m["concrete"])
	# landing between the two flights
	Art.block(root, Vector3(0, 0, -15.0), Vector3(5, 1.6, -12.5), m["concrete"])
	Art.mesh_box(root, Vector3(2.5, 1.605, -13.75), Vector3(4.6, 0.01, 2.2), m["carpet"])
	# divider wall between the flights (doubles as the railing)
	Art.block(root, Vector3(2.4, 0, -12.5), Vector3(2.6, 4.2, -8.5), m["plaster_warm"])
	Art.mesh_box(root, Vector3(2.5, 4.22, -10.5), Vector3(0.28, 0.06, 4.0), Art.flat(Color("#6E3B23"), 0.5))
	# flight A: lobby (y=0, z=-8.5) up to the landing (y=1.6, z=-12.5), x 2.6..5
	_flight(root, m, 2.6, 5.0, -8.5, -1.0, 0.0)
	# flight B: landing (y=1.6, z=-12.5) up to floor 2 (y=3.2, z=-8.5), x 0..2.4
	_flight(root, m, 0.0, 2.4, -12.5, 1.0, 1.6)
	# window on the landing
	_window(root, Vector3(2.5, 3.2, -15.05), m, true)
	Art.label(root, Vector3(1.2, 5.0, -9.2), "FLOOR 9\n(we renumbered)", 36, Color("#FFFFFF"), false).rotation.y = PI
	_ceiling_lamp(root, Vector3(2.5, 6.6, -12.0))


## One flight of 10 steps. `z0` is where it starts, `dir` is -1 (toward -z) or +1.
## The steps are visual; an invisible ramp underneath makes walking and dragging smooth.
static func _flight(root: Node3D, m: Dictionary, x0: float, x1: float, z0: float, dir: float, y0: float) -> void:
	var steps := 10
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	for i in steps:
		var top := y0 + STEP_RISE * (i + 1)
		var za := z0 + dir * STEP_RUN * i
		var zb := z0 + dir * STEP_RUN * (i + 1)
		var zc := (za + zb) * 0.5
		var h := top - y0 + 0.01
		Art.mesh_box(root, Vector3(cx, y0 + h * 0.5 - 0.005, zc), Vector3(w, h, STEP_RUN), m["concrete"])
		Art.mesh_box(root, Vector3(cx, top + 0.004, zc), Vector3(w - 0.5, 0.01, STEP_RUN), m["carpet"])
		Art.mesh_box(root, Vector3(cx, top - 0.02, za + dir * 0.02), Vector3(w, 0.04, 0.04), Art.flat(Color("#6E3B23"), 0.5))
	# the ramp collider
	var run := STEP_RUN * steps
	var rise := STEP_RISE * steps
	var length := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	# rotate around X so the ramp rises in the walking direction
	var b := Basis(Vector3.RIGHT, -ang * dir)
	var mid := Vector3(cx, y0 + rise * 0.5, z0 + dir * run * 0.5)
	var n := b.y
	var ramp := Art.solid(root, mid - n * 0.1, Vector3(w, 0.2, length + 0.1), null, b, false)
	ramp.name = "Ramp"


static func _corridor(root: Node3D, m: Dictionary) -> void:
	var y := FLOOR2
	Art.mesh_box(root, Vector3(-1.2, y + 0.006, -6.5), Vector3(7.6, 0.012, 4.0), m["wood"])
	Art.mesh_box(root, Vector3(-1.2, y + 0.014, -6.5), Vector3(6.8, 0.01, 1.6), m["carpet"])
	Art.block(root, Vector3(-5, y, -4.5), Vector3(2.9, 6.4, -4.2), m["wallpaper"])  # south
	Art.block(root, Vector3(2.6, y, -8.5), Vector3(2.9, 6.4, -4.2), m["wallpaper"])  # east
	Art.block(root, Vector3(-5.3, y, -8.8), Vector3(0, 6.4, -8.5), m["wallpaper"])  # north
	Art.block(root, Vector3(-5, 6.2, -8.5), Vector3(2.6, 6.4, -4.5), m["plaster"])  # ceiling
	# Karen's door (4B) on the south wall
	var d := Art.model("door_leaf")
	d.position = Vector3(-2.1, y, -4.47)
	d.rotation.y = PI
	root.add_child(d)
	Art.label(root, Vector3(-1.6, y + 2.35, -4.42), "4B", 32, Color("#FFFFFF"), false).rotation.y = PI
	var p := Art.model("painting")
	p.position = Vector3(1.0, y + 1.7, -4.47)
	root.add_child(p)
	_prop(root, "radiator", Vector3(-3.8, y, -8.4), PI)
	_ceiling_lamp(root, Vector3(-2.5, 6.2, -6.5))
	_ceiling_lamp(root, Vector3(1.2, 6.2, -6.5))
	Art.label(root, Vector3(-4.9, y + 2.5, -6.5), "APT 9 →  Mrs. Higgins", 26, Color("#FFFFFF"), false).rotation.y = PI / 2


static func _apartment(root: Node3D, m: Dictionary) -> void:
	var y := FLOOR2
	# solid block underneath (that's Drill Guy's flat; trust us, it's in there)
	Art.block(root, Vector3(-12, 0, -10), Vector3(-5.3, y, -0.3), m["plaster"])
	Art.mesh_box(root, Vector3(-8.5, y + 0.006, -5.15), Vector3(7.0, 0.012, 9.7), m["wood"])
	# walls
	Art.block(root, Vector3(-12.3, y, -10.3), Vector3(-12, 6.4, -0.3), m["wallpaper"])
	Art.block(root, Vector3(-12.3, y, -10.3), Vector3(-5, 6.4, -10), m["wallpaper"])
	Art.block(root, Vector3(-5.3, y, -10), Vector3(-5, 6.4, -7.2), m["wallpaper"])
	Art.block(root, Vector3(-5.3, y, -5.8), Vector3(-5, 6.4, -0.3), m["wallpaper"])
	Art.block(root, Vector3(-5.3, 5.6, -7.2), Vector3(-5, 6.4, -5.8), m["wallpaper"])
	Art.block(root, Vector3(-12, 6.2, -10), Vector3(-5, 6.4, -0.3), m["plaster"])
	Art.mesh_box(root, Vector3(-8.5, y + 1.6, -0.31), Vector3(7.0, 3.0, 0.02), m["wallpaper"])
	# door frame
	var df := Art.model("door_frame")
	df.position = Vector3(-5.15, y, -6.5)
	df.rotation.y = PI / 2
	df.scale = Vector3(1.2, 1.0, 1.0)
	root.add_child(df)
	# the rug (delivery spot)
	var rc := (RUG_MIN + RUG_MAX) * 0.5
	Art.mesh_box(root, Vector3(rc.x, y + 0.016, rc.z), Vector3(RUG_MAX.x - RUG_MIN.x, 0.012, RUG_MAX.z - RUG_MIN.z), Art.flat(Color("#4C8C4A"), 0.95))
	Art.mesh_box(root, Vector3(rc.x, y + 0.018, rc.z), Vector3(RUG_MAX.x - RUG_MIN.x - 0.4, 0.012, RUG_MAX.z - RUG_MIN.z - 0.4), Art.flat(Color("#E9C46A"), 0.95))
	Art.mesh_box(root, Vector3(rc.x, y + 0.02, rc.z), Vector3(RUG_MAX.x - RUG_MIN.x - 0.8, 0.012, RUG_MAX.z - RUG_MIN.z - 0.8), Art.flat(Color("#4C8C4A"), 0.95))
	# furniture already there
	_prop(root, "tv_stand", Vector3(-11.6, y, -4.9), -PI / 2, Vector3(0.45, 0.5, 1.4))
	_prop(root, "lamp", Vector3(-11.5, y, -1.0), 0.0)
	_prop(root, "plant", Vector3(-5.8, y, -9.4), 0.0)
	_prop(root, "plant", Vector3(-5.8, y, -0.9), 2.0)
	_prop(root, "radiator", Vector3(-8.5, y, -0.45), 0.0)
	var p := Art.model("painting")
	p.position = Vector3(-8.5, y + 1.8, -9.97)
	p.rotation.y = PI
	root.add_child(p)
	for x in [-10.0, -7.0]:
		Art.mesh_box(root, Vector3(x, y + 1.6, -0.29), Vector3(1.1, 1.4, 0.02), m["window"])
	_ceiling_lamp(root, Vector3(-8.5, 6.2, -5.0))


static func _prop(root: Node3D, model_name: String, pos: Vector3, yaw: float, collider: Vector3 = Vector3.ZERO) -> Node3D:
	var p := Art.model(model_name)
	p.position = pos
	p.rotation.y = yaw
	root.add_child(p)
	if collider != Vector3.ZERO:
		Art.solid(root, pos + Vector3(0, collider.y * 0.5, 0), collider, null, Basis(Vector3.UP, yaw - PI / 2), false)
	return p


static func _ceiling_lamp(root: Node3D, pos: Vector3) -> void:
	var l := Art.model("ceiling_lamp")
	l.position = pos
	root.add_child(l)


static func _truck(root: Node3D) -> void:
	# truck parked with its open back toward the building
	var t := Art.model("truck")
	t.position = Vector3(2.0, 0, 8.5)
	t.rotation.y = PI
	root.add_child(t)
	var c := Vector3(2.0, 0, 8.5)
	var W := 2.3
	var L := 4.4
	Art.solid(root, c + Vector3(0, 0.75, 0), Vector3(W, 0.12, L), null, Basis(), false)  # cargo floor (top 0.81)
	Art.solid(root, c + Vector3(-W / 2, 1.95, 0), Vector3(0.1, 2.4, L), null, Basis(), false)
	Art.solid(root, c + Vector3(W / 2, 1.95, 0), Vector3(0.1, 2.4, L), null, Basis(), false)
	Art.solid(root, c + Vector3(0, 1.95, L / 2), Vector3(W, 2.4, 0.1), null, Basis(), false)
	Art.solid(root, c + Vector3(0, 3.15, 0), Vector3(W + 0.1, 0.1, L + 0.1), null, Basis(), false)
	Art.solid(root, c + Vector3(0, 1.4, L / 2 + 1.0), Vector3(W, 1.9, 1.8), null, Basis(), false)  # cab
	Art.solid(root, c + Vector3(0, 0.4, 0), Vector3(W, 0.7, L), null, Basis(), false)  # chassis
	# ramp: from the cargo floor edge (z=6.3, y=0.81) down to the road (z~4.3)
	var ang := atan2(0.81, 2.0)
	var b := Basis(Vector3.RIGHT, -ang)
	var mid := Vector3(2.0, 0.405, 6.3 - 1.0)
	Art.solid(root, mid - b.y * 0.06, Vector3(1.6, 0.12, 2.2), null, b, false)


static func _lights(root: Node3D) -> void:
	var specs := [
		[Vector3(-1.0, 2.7, -4.0), 7.0, Color("#FFD8A8"), true],
		[Vector3(3.6, 2.7, -6.5), 6.0, Color("#FFD8A8"), false],
		[Vector3(2.5, 6.2, -12.0), 9.0, Color("#FFE2B8"), true],
		[Vector3(-1.0, 5.9, -6.5), 7.0, Color("#FFD0A0"), true],
		[Vector3(-8.5, 5.9, -5.0), 9.0, Color("#FFD8A8"), true],
		[Vector3(-8.5, 4.6, -1.2), 5.0, Color("#FFC890"), false],
	]
	for s in specs:
		var l := OmniLight3D.new()
		l.position = s[0]
		l.omni_range = s[1]
		l.light_color = s[2]
		l.light_energy = 1.4
		l.shadow_enabled = s[3]
		l.omni_attenuation = 1.2
		root.add_child(l)
