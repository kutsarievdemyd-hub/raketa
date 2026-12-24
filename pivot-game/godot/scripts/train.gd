## The Fragile Express: a little diesel engine and one boxcar, on the line from Pivot Central
## over the bridge to Crate Island. It runs on rails, so it only goes forwards and backwards
## (W and S), and it stops where the line does, at the buffers. Hard, if you let it.
## The boxcar's sliding door opens onto the platform when nobody's driving; a little plate
## folds down over the gap.
extends "res://scripts/truck.gd"

const T_FRONT := -13.8      # the engine's nose (local z)
const T_BACK := 5.15        # the back of the boxcar
const CAR_HW := 1.45        # the boxcar's half width, outside
const CAR_FLOOR := 1.12     # its floor (a platform's height)
const CAR_TOP := 3.75
const CAR_Z0 := -5.0
const CAR_Z1 := 5.0
const CAB_Z0 := -8.7        # the driver's cab, from here...
const CAB_Z1 := -5.6        # ...to here
const HOOD_TOP := 2.75
const DOOR_W := 3.6
const T_ACCEL := 1.5
const T_BRAKE := 3.0
const T_TOP := 18.0

var x_min := -INF           # where the buffers are, at each end of the line (world x)
var x_max := INF
var _line_y := 0.0
var _line_z := 0.0
var _basis0 := Basis()
var _dirx := 1.0            # +1 if "forward" is +x
var _door: Node3D
var _clack := 0.0
var side := 1.0             # which side the boxcar's door (and the way into the cab) is on: +1 right, -1 left


func _obj(m: Material) -> Material:
	return Art.riding(m)


func _build() -> void:
	kind = "train"
	mass = 30000.0
	gravity_scale = 0.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.2, -4.0)
	collision_mask = 0          # it follows the rails, through everything (the rail gate included)
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	axis_lock_linear_y = true
	linear_damp = 0.0
	angular_damp = 0.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	physics_material_override = pm
	_comp = [0.15, 0.15, 0.15, 0.15]   # the wheels sit where they're modelled

	cargo_lo = Vector3(-CAR_HW + 0.05, CAR_FLOOR - 0.3, CAR_Z0 + 0.1)
	cargo_hi = Vector3(CAR_HW - 0.05, CAR_TOP, CAR_Z1 - 0.1)
	seat_spots = [Vector3(-0.62, 3.3, -7.85), Vector3(0.62, 3.3, -7.85)]
	door_spots = [Vector3(2.3 * side, 1.14, -7.6), Vector3(2.3 * side, 1.14, -6.4)]
	seats = [0, 0]
	hull_c = Vector3(0, 2.45, (T_FRONT + T_BACK) * 0.5)
	hull_e = Vector3(CAR_HW, 1.4, (T_BACK - T_FRONT) * 0.5)
	sweep_lo = Vector3(-1.6, 0.3, T_FRONT - 0.2)
	sweep_hi = Vector3(1.6, 4.0, T_BACK + 0.2)
	ramp_frame = Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(CAR_HW * side, CAR_FLOOR, 0.0))
	ramp_size = Vector2(DOOR_W - 0.2, 0.75)
	ramp_open_angle = deg_to_rad(1.0)
	ramp_closed_angle = deg_to_rad(-90.0)
	ramp_angle = ramp_open_angle
	ramp_fits_ground = true
	engine_kind = "train"
	engine_pos = Vector3(0, 2.0, -11.0)
	horn_pitch = 1.33
	nose_point = Vector3(0, 1.6, T_FRONT)
	steam_spots = [Vector3(0, HOOD_TOP + 0.2, -11.5), Vector3(0.8, 2.0, T_FRONT + 0.2), Vector3(-0.8, HOOD_TOP + 0.1, -9.5)]

	model = Node3D.new()
	model.name = "TrainModel"
	add_child(model)
	_frame_and_bogies()
	_engine_body()
	_boxcar()
	_shapes()
	_make_ramp(Art.flat(Color("#9AA3AD"), 0.4, 0.7), 2, 0.3)
	_add_exhaust(Vector3(0.0, HOOD_TOP + 0.55, -11.6), Vector3(0, 1, 0.2), 1.8)
	for sx in [-0.72, 0.72]:
		_add_headlight(Vector3(sx, 2.15, T_FRONT - 0.02), sx < 0.0, 60.0)


# ---------------------------------------------------------------- the model

func _frame_and_bogies() -> void:
	var dark := Art.flat(Color("#2B2F36"), 0.55, 0.4)
	var steel := Art.flat(Color("#8A8F96"), 0.35, 0.8)
	# the underframe, end to end, and the couplers between engine and car
	Art.mesh_box(model, Vector3(0, 0.95, (T_FRONT + T_BACK) * 0.5), Vector3(2.5, 0.22, T_BACK - T_FRONT - 0.2), dark)
	Art.mesh_box(model, Vector3(0, 0.95, (CAB_Z1 + CAR_Z0) * 0.5), Vector3(0.3, 0.25, CAR_Z0 - CAB_Z1 + 0.4), steel)
	# a red buffer beam with buffers on the nose, and at the back of the car
	var red := Art.flat(Color("#C0392B"), 0.5)
	for e in [[T_FRONT + 0.1, -1.0], [T_BACK - 0.1, 1.0]]:
		var z: float = e[0]
		Art.mesh_box(model, Vector3(0, 1.05, z), Vector3(2.7, 0.42, 0.18), red)
		for sx in [-0.85, 0.85]:
			City._cyl(model, Vector3(sx, 1.05, z + float(e[1]) * 0.3), 0.17, 0.17, 0.4, steel, Basis(Vector3.RIGHT, PI / 2), 12)
			City._cyl(model, Vector3(sx, 1.05, z + float(e[1]) * 0.52), 0.24, 0.24, 0.05, dark, Basis(Vector3.RIGHT, PI / 2), 14)
	# a cowcatcher (well, a cone-catcher) under the nose
	for k in 5:
		var x := -1.0 + k * 0.5
		Art.mesh_box(model, Vector3(x, 0.55, T_FRONT - 0.15), Vector3(0.08, 0.6, 0.5), red, Basis(Vector3.RIGHT, -0.5))
	# bogies: two under the engine, two under the car, each with two axles that spin
	var wheel_m := Art.flat(Color("#3A3D44"), 0.4, 0.8)
	for bz in [-12.0, -7.4, -3.2, 3.2]:
		Art.mesh_box(model, Vector3(0, 0.62, bz), Vector3(2.0, 0.3, 2.6), dark)
		for sx in [-1.0, 1.0]:
			Art.mesh_box(model, Vector3(sx * 1.0, 0.55, bz), Vector3(0.12, 0.42, 2.8), dark)
			City._cyl(model, Vector3(sx * 1.08, 0.5, bz), 0.16, 0.16, 0.1, Art.flat(Color("#FFC93C"), 0.5), Basis(Vector3.BACK, PI / 2), 10)
		for az in [-0.85, 0.85]:
			var axle := Node3D.new()
			axle.name = "Axle"
			axle.position = Vector3(0, 0.45, bz + az)
			model.add_child(axle)
			for sx in [-0.72, 0.72]:
				City._cyl(axle, Vector3(sx, 0, 0), 0.45, 0.45, 0.14, wheel_m, Basis(Vector3.BACK, PI / 2), 18)
				Art.mesh_box(axle, Vector3(sx * 0.98, 0, 0), Vector3(0.04, 0.5, 0.1), steel)
			Art.mesh_box(axle, Vector3(0, 0, 0), Vector3(1.4, 0.1, 0.1), steel)
			_wheel_nodes.append([axle, axle.transform, false])
	# the fuel tank under the engine
	Art.mesh_box(model, Vector3(0, 0.72, -9.7), Vector3(2.0, 0.5, 2.6), Art.flat(Color("#1E2024"), 0.6))


func _engine_body() -> void:
	var blue := _obj(Art.surface("metal", 2.0, Color("#3A68C0")))
	var yellow := Art.flat(Color("#FFC93C"), 0.5)
	var white := Art.flat(Color("#F4F3EE"), 0.5)
	var dark := Art.flat(Color("#2B2F36"), 0.55)
	var glass := Art.flat(Color("#2C3E55"), 0.08, 0.5)
	# the long hood: engine, radiator grilles, handrails along the walkway
	var hz0 := T_FRONT + 0.3
	var hz1 := CAB_Z0
	var hm := (hz0 + hz1) * 0.5
	Art.mesh_box(model, Vector3(0, (1.08 + HOOD_TOP) * 0.5, hm), Vector3(2.0, HOOD_TOP - 1.08, hz1 - hz0), blue)
	Art.mesh_box(model, Vector3(0, HOOD_TOP + 0.04, hm), Vector3(1.8, 0.08, hz1 - hz0 - 0.2), dark)
	Art.mesh_box(model, Vector3(0, 1.15, hm), Vector3(2.9, 0.1, hz1 - hz0 + 0.3), dark)   # the walkway
	for sx in [-1.0, 1.0]:
		# grilles on both sides of the hood
		for k in 3:
			Art.mesh_box(model, Vector3(sx * 1.01, 2.1, hz0 + 0.9 + k * 1.3), Vector3(0.02, 0.8, 0.9), dark)
			for g in 4:
				Art.mesh_box(model, Vector3(sx * 1.025, 1.8 + g * 0.2, hz0 + 0.9 + k * 1.3), Vector3(0.02, 0.04, 0.86), Art.flat(Color("#55585E"), 0.5))
		# a yellow stripe and the handrail
		Art.mesh_box(model, Vector3(sx * 1.005, 1.55, hm), Vector3(0.02, 0.18, hz1 - hz0), yellow)
		Art.mesh_box(model, Vector3(sx * 1.38, 1.95, hm), Vector3(0.04, 0.04, hz1 - hz0), Art.flat(Color("#E8EEF4"), 0.4, 0.5))
		for k in 4:
			Art.mesh_box(model, Vector3(sx * 1.38, 1.55, hz0 + 0.4 + k * 1.5), Vector3(0.04, 0.8, 0.04), Art.flat(Color("#E8EEF4"), 0.4, 0.5))
	# the nose: yellow and black chevrons (be seen), the number, the horn
	Art.mesh_box(model, Vector3(0, (1.08 + HOOD_TOP) * 0.5, hz0 - 0.02), Vector3(2.02, HOOD_TOP - 1.08, 0.04), yellow)
	for k in 4:
		var x := -0.75 + k * 0.5
		Art.mesh_box(model, Vector3(x, 1.5, hz0 - 0.05), Vector3(0.18, 0.7, 0.02), Art.flat(Color("#1E2024"), 0.6), Basis(Vector3.BACK, 0.6))
	var num := Art.label(model, Vector3(0, 2.4, hz0 - 0.06), "FM 01", 90, Color("#1E2024"), false)
	num.rotation.y = PI
	num.outline_size = 0
	City._cyl(model, Vector3(0.4, HOOD_TOP + 0.3, hz0 + 0.6), 0.07, 0.1, 0.4, Art.flat(Color("#C9CED6"), 0.3, 0.8), Basis(Vector3.RIGHT, PI / 2), 10)
	City._cyl(model, Vector3(0.0, HOOD_TOP + 0.3, -11.6), 0.14, 0.14, 0.55, dark, Basis(), 12)
	# the cab: walls round big windows, a roof, and a desk with the controls inside
	var cz := (CAB_Z0 + CAB_Z1) * 0.5
	var cl := CAB_Z1 - CAB_Z0
	var cy0 := 1.08
	var sill := 2.55
	var head := 3.82
	var top := 3.95
	# (the window frames are smooth paint, the ribbed panels are only below the windows, and
	# inside it's all plain light panelling: from the driver's seat it looks like a cab)
	var frame := Art.flat(Color("#3A68C0"), 0.45)
	var lining := Art.flat(Color("#D9E0E8"), 0.75)
	Art.mesh_box(model, Vector3(0, (cy0 + sill) * 0.5, CAB_Z0), Vector3(2.8, sill - cy0, 0.1), blue)
	Art.mesh_box(model, Vector3(0, (head + top) * 0.5, CAB_Z0), Vector3(2.8, top - head, 0.1), frame)
	for x in [-1.35, 0.0, 1.35]:
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, CAB_Z0), Vector3(0.08, head - sill, 0.1), frame)
	Art.mesh_box(model, Vector3(0, (sill + head) * 0.5, CAB_Z0 + 0.01), Vector3(2.6, head - sill, 0.02), _see_through())
	Art.mesh_box(model, Vector3(0, sill - 0.04, CAB_Z0 + 0.09), Vector3(2.62, 0.06, 0.1), frame)   # the sill, inside
	for sx in [-1.0, 1.0]:
		var x: float = sx * 1.37
		Art.mesh_box(model, Vector3(x, (cy0 + sill) * 0.5, cz), Vector3(0.1, sill - cy0, cl), blue)
		Art.mesh_box(model, Vector3(x, (head + top) * 0.5, cz), Vector3(0.1, top - head, cl), frame)
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, CAB_Z1 - 0.5), Vector3(0.1, head - sill, 1.0), frame)
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, CAB_Z0 + 0.12), Vector3(0.1, head - sill, 0.24), frame)
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, (CAB_Z0 + 0.24 + CAB_Z1 - 1.0) * 0.5), Vector3(0.02, head - sill, CAB_Z1 - 1.0 - CAB_Z0 - 0.24), _see_through())
		Art.mesh_box(model, Vector3(x - sx * 0.06, (cy0 + sill) * 0.5 + 0.05, cz), Vector3(0.02, sill - cy0 - 0.1, cl - 0.12), lining)
		Art.mesh_box(model, Vector3(x - sx * 0.06, sill - 0.03, cz), Vector3(0.12, 0.05, cl - 0.12), frame)   # (window ledge)
		Art.mesh_box(model, Vector3(sx * 1.43, 1.85, cz), Vector3(0.02, 0.18, cl), yellow)
		# the cab door and a ladder up to it
		Art.mesh_box(model, Vector3(sx * 1.43, 1.8, CAB_Z1 - 0.55), Vector3(0.03, 1.45, 0.7), Art.flat(Color("#244A8F"), 0.5))
		for r in 3:
			Art.mesh_box(model, Vector3(sx * 1.5, 0.75 + r * 0.25, CAB_Z1 - 0.55), Vector3(0.05, 0.04, 0.6), Art.flat(Color("#E8EEF4"), 0.4, 0.5))
	Art.mesh_box(model, Vector3(0, (cy0 + top) * 0.5, CAB_Z1), Vector3(2.8, top - cy0, 0.1), blue)
	Art.mesh_box(model, Vector3(0, (cy0 + top) * 0.5, CAB_Z1 - 0.06), Vector3(2.62, top - cy0 - 0.1, 0.02), lining)
	Art.mesh_box(model, Vector3(0, top + 0.08, cz), Vector3(3.0, 0.16, cl + 0.3), white)
	Art.mesh_box(model, Vector3(0, top - 0.03, cz), Vector3(2.62, 0.02, cl - 0.12), lining)   # the ceiling
	Art.mesh_box(model, Vector3(0, top + 0.22, cz - 0.3), Vector3(0.5, 0.14, 0.4), Art.glow(Color("#FFC93C"), 1.5))  # a beacon
	# inside: the desk, a big brake handle, gauges, the "throttle"
	Art.mesh_box(model, Vector3(0, 2.0, CAB_Z0 + 0.4), Vector3(2.5, 0.9, 0.6), dark)
	Art.mesh_box(model, Vector3(-0.62, 2.48, CAB_Z0 + 0.5), Vector3(0.7, 0.05, 0.5), Art.flat(Color("#55585E"), 0.5), Basis(Vector3.RIGHT, -0.35))
	for k in 3:
		City._cyl(model, Vector3(-0.85 + k * 0.25, 2.55, CAB_Z0 + 0.45), 0.08, 0.08, 0.03, Art.glow(Color("#F4F1EA"), 0.8), Basis(Vector3.RIGHT, PI / 2 - 0.35), 14)
	_steering_wheel = Node3D.new()   # the throttle lever (it leans with the "steering": none, so it's a lever)
	_steering_wheel.name = "SteeringWheel"
	_steering_wheel.position = Vector3(-0.3, 2.5, CAB_Z0 + 0.55)
	model.add_child(_steering_wheel)
	_steering_base = _steering_wheel.transform
	Art.mesh_box(_steering_wheel, Vector3(0, 0.15, 0), Vector3(0.05, 0.3, 0.05), Art.flat(Color("#E63946"), 0.5))
	for sx in [-0.62, 0.62]:
		Art.mesh_box(model, Vector3(sx, 1.85, -7.6), Vector3(0.55, 0.1, 0.5), Art.flat(Color("#3E7D5A"), 0.7))
		Art.mesh_box(model, Vector3(sx, 1.45, -7.6), Vector3(0.08, 0.75, 0.08), dark)
	Art.mesh_box(model, Vector3(0, 1.1, cz), Vector3(2.7, 0.06, cl), Art.flat(Color("#55585E"), 0.6))


func _see_through() -> StandardMaterial3D:
	var g := Art.flat(Color("#9CC4E4"), 0.05, 0.3).duplicate()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.62, 0.78, 0.9, 0.25)
	Art.clear_near(g)
	return g


func _boxcar() -> void:
	var wood := _obj(Art.surface("metal", 1.6, Color(0.66, 0.25, 0.18)))   # boxcar red, painted steel
	var dark := Art.flat(Color("#2B2F36"), 0.55)
	var floor := _obj(Art.surface("wood", 1.4, Color(0.82, 0.7, 0.55)))
	var zm := (CAR_Z0 + CAR_Z1) * 0.5
	var zl := CAR_Z1 - CAR_Z0
	var wy := (CAR_FLOOR + CAR_TOP) * 0.5
	var wh := CAR_TOP - CAR_FLOOR
	Art.mesh_box(model, Vector3(0, CAR_FLOOR - 0.06, zm), Vector3(CAR_HW * 2.0, 0.12, zl), dark)
	Art.mesh_box(model, Vector3(0, CAR_FLOOR + 0.005, zm), Vector3(CAR_HW * 2.0 - 0.2, 0.01, zl - 0.2), floor)
	Art.mesh_box(model, Vector3(-side * (CAR_HW - 0.05), wy, zm), Vector3(0.1, wh, zl), wood)
	var g0 := -DOOR_W * 0.5
	var g1 := DOOR_W * 0.5
	for seg in [[CAR_Z0, g0], [g1, CAR_Z1]]:
		var a: float = seg[0]
		var b: float = seg[1]
		Art.mesh_box(model, Vector3(side * (CAR_HW - 0.05), wy, (a + b) * 0.5), Vector3(0.1, wh, b - a), wood)
	Art.mesh_box(model, Vector3(side * (CAR_HW - 0.05), CAR_TOP - 0.12, 0.0), Vector3(0.1, 0.24, DOOR_W), wood)
	for z in [CAR_Z0, CAR_Z1]:
		Art.mesh_box(model, Vector3(0, wy, z), Vector3(CAR_HW * 2.0, wh, 0.1), wood)
	Art.mesh_box(model, Vector3(0, CAR_TOP + 0.06, zm), Vector3(CAR_HW * 2.0 + 0.1, 0.12, zl + 0.1), Art.flat(Color("#55585E"), 0.6, 0.3))
	# ribs outside, a catwalk on the roof, ladders at the corners
	for sx in [-1.0, 1.0]:
		for z in [-4.4, -3.5, -2.6, 2.6, 3.5, 4.4]:
			Art.mesh_box(model, Vector3(sx * (CAR_HW + 0.02), wy, z), Vector3(0.05, wh, 0.12), dark)
		for r in 6:
			Art.mesh_box(model, Vector3(sx * (CAR_HW + 0.08), CAR_FLOOR + 0.3 + r * 0.42, CAR_Z1 - 0.35), Vector3(0.04, 0.04, 0.45), Art.flat(Color("#E8EEF4"), 0.4, 0.5))
	Art.mesh_box(model, Vector3(0, CAR_TOP + 0.16, zm), Vector3(0.6, 0.06, zl - 0.4), dark)
	# the sliding door (it rolls back along a rail when the door is open)
	Art.mesh_box(model, Vector3(side * (CAR_HW + 0.1), CAR_TOP - 0.05, 1.8), Vector3(0.06, 0.08, DOOR_W * 2.0 + 0.4), dark)
	_door = Node3D.new()
	_door.position = Vector3(side * (CAR_HW + 0.1), 0, 0)
	model.add_child(_door)
	Art.mesh_box(_door, Vector3(0, wy, 0), Vector3(0.08, wh - 0.1, DOOR_W + 0.1), Art.flat(Color("#A6402E"), 0.65))
	for k in 3:
		Art.mesh_box(_door, Vector3(0.05 * side, CAR_FLOOR + 0.5 + k * 0.9, 0), Vector3(0.03, 0.06, DOOR_W), dark)
	Art.mesh_box(_door, Vector3(0.06 * side, wy, -DOOR_W * 0.5 + 0.3), Vector3(0.04, 0.5, 0.06), Art.flat(Color("#E8EEF4"), 0.4, 0.5))
	# who it belongs to
	# (on a board of its own that's proud of the ribs: they used to run right through the letters)
	for sx in [-1.0, 1.0]:
		var lz: float = -3.42 if sx == side else 0.0
		Art.mesh_box(model, Vector3(sx * (CAR_HW + 0.06), CAR_TOP - 0.55, lz), Vector3(0.05, 0.56, 2.96), Art.flat(Color("#F4F1EA"), 0.5))
		Art.mesh_box(model, Vector3(sx * (CAR_HW + 0.075), CAR_TOP - 0.55, lz), Vector3(0.05, 0.48, 2.88), Art.flat(Color("#A33B2B"), 0.55))
		var l := Art.label(model, Vector3(sx * (CAR_HW + 0.105), CAR_TOP - 0.55, lz), "FRAGILE MOVERS", 110, Color("#F4F1EA"), false)
		l.rotation.y = sx * PI / 2
		l.outline_size = 0
		l.pixel_size = 0.0032
	var up := Art.label(model, Vector3(-side * (CAR_HW + 0.03), CAR_FLOOR + 0.9, 0.0), "THIS SIDE UP", 80, Color("#FFC93C"), false)
	up.rotation.y = -side * PI / 2
	up.outline_size = 0
	up.pixel_size = 0.004
	# inside: tie-down rails and a dome light
	var track := Art.flat(Color("#5B6169"), 0.4, 0.7)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (CAR_HW - 0.12), CAR_FLOOR + 1.6, zm), Vector3(0.025, 0.1, zl - 0.4), track)
	var dome := OmniLight3D.new()
	dome.light_color = Color("#FFE9C7")
	dome.light_energy = 0.8
	dome.omni_range = 6.0
	dome.shadow_enabled = false
	dome.position = Vector3(0, CAR_TOP - 0.2, 0)
	add_child(dome)
	Art.mesh_box(self, Vector3(0, CAR_TOP - 0.03, 0), Vector3(0.5, 0.04, 0.25), Art.glow(Color("#FFF4DC"), 1.2))


## Collision: the boxcar (floor, walls, roof), the engine; the same shapes on the proxy.
func _shapes() -> void:
	var zm := (CAR_Z0 + CAR_Z1) * 0.5
	var zl := CAR_Z1 - CAR_Z0
	var wy := (CAR_FLOOR + CAR_TOP) * 0.5
	var wh := CAR_TOP - CAR_FLOOR
	var g0 := -DOOR_W * 0.5
	var g1 := DOOR_W * 0.5
	for b in [self, _proxy]:
		Art.shape_box(b, Vector3(0, CAR_FLOOR - 0.15, zm), Vector3(CAR_HW * 2.0, 0.3, zl))
		Art.shape_box(b, Vector3(-side * (CAR_HW - 0.06), wy, zm), Vector3(0.12, wh, zl))
		Art.shape_box(b, Vector3(side * (CAR_HW - 0.06), wy, (CAR_Z0 + g0) * 0.5), Vector3(0.12, wh, g0 - CAR_Z0))
		Art.shape_box(b, Vector3(side * (CAR_HW - 0.06), wy, (g1 + CAR_Z1) * 0.5), Vector3(0.12, wh, CAR_Z1 - g1))
		Art.shape_box(b, Vector3(0, wy, CAR_Z0 + 0.06), Vector3(CAR_HW * 2.0, wh, 0.12))
		Art.shape_box(b, Vector3(0, wy, CAR_Z1 - 0.06), Vector3(CAR_HW * 2.0, wh, 0.12))
		Art.shape_box(b, Vector3(0, CAR_TOP + 0.06, zm), Vector3(CAR_HW * 2.0, 0.12, zl))
		Art.shape_box(b, Vector3(0, (1.0 + HOOD_TOP) * 0.5, (T_FRONT + CAB_Z0) * 0.5), Vector3(2.0, HOOD_TOP - 1.0, CAB_Z0 - T_FRONT))
		Art.shape_box(b, Vector3(0, 2.5, (CAB_Z0 + CAB_Z1) * 0.5), Vector3(2.8, 3.0, CAB_Z1 - CAB_Z0))
		Art.shape_box(b, Vector3(0, 0.9, (T_FRONT + T_BACK) * 0.5), Vector3(2.6, 0.3, T_BACK - T_FRONT))
	# the closed door
	_tailgate = Art.shape_box(self, Vector3(side * (CAR_HW - 0.06), wy, 0.0), Vector3(0.12, wh, DOOR_W))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(side * (CAR_HW - 0.06), wy, 0.0), Vector3(0.12, wh, DOOR_W))


func place(pos: Vector3, yaw: float) -> void:
	_line_y = pos.y
	_line_z = pos.z
	_basis0 = Basis(Vector3.UP, yaw)
	_dirx = signf((_basis0 * Vector3.FORWARD).x)
	if _dirx == 0.0:
		_dirx = 1.0
	super(pos, yaw)


## Host: the rails decide where it goes; W and S speed it up or slow it down (and back it up).
func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var pilot := driver() != 0
	var th := throttle if pilot else 0.0
	var v := speed
	if not pilot or handbrake:
		v = move_toward(v, 0.0, T_BRAKE * dt * (1.4 if handbrake else 0.5))
	elif th > 0.0:
		v = v + T_ACCEL * th * (1.0 - limp) * dt if v >= -0.2 else move_toward(v, 0.0, T_BRAKE * th * dt)
	elif th < 0.0:
		v = v + T_ACCEL * th * (1.0 - limp) * dt if v <= 0.2 else move_toward(v, 0.0, T_BRAKE * -th * dt)
	else:
		v = move_toward(v, 0.0, 0.1 * dt)
	v = clampf(v, -T_TOP, T_TOP)
	# the buffers at the ends of the line: the front can't pass one, nor can the back
	var x := state.transform.origin.x
	var lo := x_min + T_BACK if _dirx > 0.0 else x_min - T_FRONT
	var hi := x_max + T_FRONT if _dirx > 0.0 else x_max - T_BACK
	var vx := v * _dirx
	if x <= lo and vx < 0.0:
		x = lo
		v = 0.0
	elif x >= hi and vx > 0.0:
		x = hi
		v = 0.0
	x = clampf(x, lo, hi)
	speed = v
	state.transform = Transform3D(_basis0, Vector3(x, _line_y, _line_z))
	state.linear_velocity = Vector3(v * _dirx, 0, 0)
	state.angular_velocity = Vector3.ZERO
	steer = 0.0
	_grounded = 4


func _physics_process(delta: float) -> void:
	super(delta)
	# the door slides back along its rail as it opens
	if _door != null:
		var open := clampf((ramp_angle - ramp_closed_angle) / (ramp_open_angle - ramp_closed_angle + 0.0001), 0.0, 1.0)
		_door.position.z = open * (DOOR_W + 0.15)


func _process(delta: float) -> void:
	super(delta)
	if _steering_wheel != null:
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.RIGHT, -throttle * 0.6), Vector3.ZERO)
	# clickety-clack over the rail joints
	_clack += absf(speed) * delta
	if _clack > 9.0:
		_clack = 0.0
		var sfx = get_tree().get_first_node_in_group("sfx")
		if sfx != null:
			sfx.play_at("thud", global_transform * Vector3(0, 0.5, -3.0), -14.0, randf_range(1.5, 1.8))


func hud_info() -> Dictionary:
	var mph := absf(speed) * 2.237
	return {"enter": "drive the train", "keys": [["W/S", "faster / slower"], ["SPACE", "brake"], ["E", "get out"]],
		"horn": "horn", "value": mph, "unit": "mph", "max": 45.0, "danger": mph > 32.0, "extra": ""}
