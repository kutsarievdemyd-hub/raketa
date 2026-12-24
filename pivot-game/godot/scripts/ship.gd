## The Fragile Fortune: the movers' cargo boat. A flat deck for the stuff, a wheelhouse at the
## back, and a ramp on the starboard side that drops onto the quay when she's tied up.
## She floats on springs at ten points round the hull (the sea bobs a little), the water drags
## her sideways much more than forwards (so she carves turns like a boat), and near a berth,
## with the throttle off, she noses herself in alongside the quay.
extends "res://scripts/truck.gd"

const SHIP_W := 6.0
const SHIP_BOW := -6.5        # where the pointed bow starts (local z)...
const SHIP_TIP := -9.5        # ...and its tip
const SHIP_STERN := 8.5
const SHIP_DECK := 1.35       # the deck, above the waterline
const SHIP_KEEL := -1.0       # the bottom (she floats this deep)
const BULWARK := 0.95
const RAMP_Z := -1.4          # the middle of the side ramp
const RAMP_W := 4.0
const HOUSE_Z := 4.4          # the wheelhouse: from here to 8.0
const HOUSE_W := 4.4
const THRUST_A := 1.45        # m/s² at full throttle
const TOP_SPEED := 10.5       # m/s (about 20 knots)
## Where she floats from (the bottom of the hull, local).
const FLOATS := [
	Vector3(-1.0, -1.0, -8.0), Vector3(1.0, -1.0, -8.0),
	Vector3(-2.6, -1.0, -5.0), Vector3(2.6, -1.0, -5.0),
	Vector3(-2.6, -1.0, -1.0), Vector3(2.6, -1.0, -1.0),
	Vector3(-2.6, -1.0, 3.0), Vector3(2.6, -1.0, 3.0),
	Vector3(-2.6, -1.0, 7.4), Vector3(2.6, -1.0, 7.4),
]

var docked := false             # held alongside a quay by the docking assist
var _berths: Array = []         # [position, yaw] of every quay she can tie up at
var _t := 0.0
var _wake: CPUParticles3D
var _spray: CPUParticles3D
var _radar: Node3D
var _inertia := Vector3.ONE


func _obj(m: Material) -> Material:
	# textures that ride along with the boat
	return Art.riding(m)


func _build() -> void:
	kind = "ship"
	mass = 12000.0
	var mid_z := 0.0
	for f in FLOATS:
		mid_z += (f as Vector3).z
	mid_z /= FLOATS.size()
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.15, mid_z)
	var length := SHIP_STERN - SHIP_TIP
	_inertia = Vector3(mass * (2.4 * 2.4 + length * length) / 12.0, mass * (SHIP_W * SHIP_W + length * length) / 12.0,
		mass * (SHIP_W * SHIP_W + 2.4 * 2.4) / 12.0)
	inertia = _inertia
	# (no hidden air brake: the project's default damping would add to ours and cap the speed)
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	physics_material_override = pm

	cargo_lo = Vector3(-SHIP_W * 0.5, SHIP_DECK - 0.4, SHIP_TIP + 0.5)
	cargo_hi = Vector3(SHIP_W * 0.5, SHIP_DECK + 3.2, HOUSE_Z - 0.05)
	seat_spots = [Vector3(-0.65, SHIP_DECK + 1.72, 5.8), Vector3(0.75, SHIP_DECK + 1.72, 5.8)]
	door_spots = [Vector3(-1.2, SHIP_DECK, 3.5), Vector3(1.2, SHIP_DECK, 3.5)]
	seats = [0, 0]
	hull_c = Vector3(0, (SHIP_KEEL + SHIP_DECK + BULWARK) * 0.5, (SHIP_TIP + SHIP_STERN) * 0.5)
	hull_e = Vector3(SHIP_W * 0.5, (SHIP_DECK + BULWARK - SHIP_KEEL) * 0.5, length * 0.5)
	sweep_lo = Vector3(-SHIP_W * 0.5, SHIP_KEEL, SHIP_TIP)
	sweep_hi = Vector3(SHIP_W * 0.5, SHIP_DECK + 4.0, SHIP_STERN)
	ramp_frame = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(SHIP_W * 0.5, SHIP_DECK, RAMP_Z))
	ramp_size = Vector2(RAMP_W - 0.1, 2.7)
	ramp_open_angle = deg_to_rad(4.0)
	ramp_closed_angle = deg_to_rad(-90.0)
	ramp_angle = ramp_open_angle
	ramp_fits_ground = true
	engine_kind = "ship"
	engine_pos = Vector3(0, 0.5, 7.5)
	horn_pitch = 0.5
	nose_point = Vector3(0, 0.8, SHIP_TIP)
	steam_spots = [Vector3(0.0, SHIP_DECK + 4.2, 7.0), Vector3(1.6, SHIP_DECK + 0.6, -8.0), Vector3(-1.6, SHIP_DECK + 0.6, -7.0)]

	model = Node3D.new()
	model.name = "ShipModel"
	add_child(model)
	_hull()
	_deck_things()
	_wheelhouse()
	_shapes()
	_make_ramp(Art.flat(Color("#9AA3AD"), 0.4, 0.7), 7, 0.36)
	# its outer face, when it's up: painted like the hull, with hazard stripes along the top
	var hull_blue := Art.flat(Color("#2E5AAC"), 0.5)
	Art.mesh_box(_ramp_pivot, Vector3(0, -0.085, ramp_size.y * 0.5), Vector3(ramp_size.x - 0.04, 0.01, ramp_size.y - 0.04), Art.flat(Color("#F4F1EA"), 0.5))
	Art.mesh_box(_ramp_pivot, Vector3(0, -0.09, 0.55), Vector3(ramp_size.x - 0.04, 0.01, 0.35), hull_blue)
	for k in 7:
		var x := -ramp_size.x * 0.5 + 0.3 + k * (ramp_size.x - 0.6) / 6.0
		Art.mesh_box(_ramp_pivot, Vector3(x, -0.09, ramp_size.y - 0.22), Vector3(0.22, 0.01, 0.34), Art.flat(Color("#FFC93C"), 0.5), Basis(Vector3.UP, 0.6))
	var rl := Art.label(_ramp_pivot, Vector3(0, -0.1, ramp_size.y * 0.55), "MIND THE GAP", 72, Color("#2E5AAC"), false)
	rl.rotation = Vector3(PI / 2, 0, 0)   # upright and facing out when the ramp is up
	rl.outline_size = 0
	rl.pixel_size = 0.005
	_add_exhaust(Vector3(0, SHIP_DECK + 4.75, 7.05), Vector3(0, 1, 0.35), 2.4)
	for sx in [-1.5, 1.5]:
		_add_headlight(Vector3(sx, SHIP_DECK + 2.62, HOUSE_Z - 0.12), sx < 0.0, 70.0)
	for h in _headlights:
		if h is SpotLight3D:
			(h as SpotLight3D).rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	_add_wake()
	# (one mesh each, all of what moves as one)
	var duck: Node3D = _toys[-1][0]
	Art.weld(model, [_radar, _steering_wheel, duck])
	for n in [_radar, _steering_wheel, duck, _ramp_pivot]:
		Art.weld(n)
	for n in [_steering_wheel, duck]:
		Art.no_shadow(n.get_node("Shadow"))
		n.get_node("Merged").visibility_range_end = 30.0
	# where she can tie up: every quay berth in the anchors (they're down at the waterline)
	if world != null and world.get("anchors") != null:
		var tr: Dictionary = world.anchors.get("transport", {})
		for key in tr:
			var e: Dictionary = tr[key]
			if (e["pos"] as Vector3).y < -0.5:
				_berths.append([e["pos"], float(e["yaw"])])


# ---------------------------------------------------------------- the model

func _hull() -> void:
	var red := Art.flat(Color("#B3302B"), 0.6)
	var white := Art.flat(Color("#F4F3EE"), 0.45)
	var blue := Art.flat(Color("#2E5AAC"), 0.45)
	var mid := (SHIP_BOW + SHIP_STERN) * 0.5
	var body := SHIP_STERN - SHIP_BOW
	var bow := SHIP_BOW - SHIP_TIP
	# three bands: antifouling red under the water, white sides, a blue band at the deck
	var bands := [[SHIP_KEEL, -0.15, red], [-0.15, 0.85, white], [0.85, SHIP_DECK, blue]]
	for b in bands:
		var y0: float = b[0]
		var y1: float = b[1]
		var h := y1 - y0
		var y := (y0 + y1) * 0.5
		var grow := 0.0 if y0 < 0.0 else 0.02
		Art.mesh_box(model, Vector3(0, y, mid), Vector3(SHIP_W + grow, h, body + grow), b[2])
		City._prism(model, Vector3(0, y, SHIP_BOW - bow * 0.5), Vector3(SHIP_W + grow, bow, h), b[2], Basis(Vector3.RIGHT, -PI / 2))
	# a rubbing strake (a fat rope fender all round at the deck)
	var rubber := Art.flat(Color("#2B2F36"), 0.85)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (SHIP_W * 0.5 + 0.06), 0.82, mid), Vector3(0.14, 0.16, body), rubber)
		var edge := Vector3(sx * SHIP_W * 0.25, 0.82, SHIP_BOW - bow * 0.5)
		Art.mesh_box(model, edge + Vector3(sx * 0.05, 0, 0), Vector3(0.14, 0.16, sqrt(bow * bow + 9.0)), rubber, Basis(Vector3.UP, sx * atan2(SHIP_W * 0.5, bow)))
	Art.mesh_box(model, Vector3(0, 0.82, SHIP_STERN + 0.06), Vector3(SHIP_W, 0.16, 0.14), rubber)
	# her name on the bow, both sides, and where she's from on the stern
	for sx in [-1.0, 1.0]:
		var l := Art.label(model, Vector3(sx * (SHIP_W * 0.5 + 0.03), 0.36, -4.2), "FRAGILE FORTUNE", 130, Color("#2E5AAC"), false)
		l.rotation.y = sx * PI / 2
		l.outline_size = 0
		l.pixel_size = 0.0042
	var home := Art.label(model, Vector3(0, 0.35, SHIP_STERN + 0.03), "FRAGILE FORTUNE\nPIVOT CITY", 90, Color("#2E5AAC"), false)
	home.outline_size = 0
	home.pixel_size = 0.0042
	# the waterline: a dark wet band, and the rudder and propeller under the stern
	Art.mesh_box(model, Vector3(0, -0.6, SHIP_STERN + 0.15), Vector3(0.14, 0.9, 0.5), Art.flat(Color("#3A3D44"), 0.6, 0.5))
	# fenders hanging over both sides (tyres, of course: they're movers)
	var tyre := Art.flat(Color("#1E2024"), 0.9)
	for sx in [-1.0, 1.0]:
		for z in [-5.4, -3.8, 1.2, 3.2, 6.4]:
			if sx > 0.0 and absf(z - RAMP_Z) < RAMP_W * 0.5 + 0.4:
				continue
			var tm := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.16
			t.outer_radius = 0.34
			t.rings = 16
			t.ring_segments = 8
			tm.mesh = t
			tm.material_override = tyre
			tm.position = Vector3(sx * (SHIP_W * 0.5 + 0.12), 0.35, z)
			tm.rotation = Vector3(0, 0, PI / 2)
			model.add_child(tm)
			Art.mesh_box(model, Vector3(sx * (SHIP_W * 0.5 + 0.08), 1.0, z), Vector3(0.03, 0.5, 0.03), Art.flat(Color("#C9B79C"), 0.9))


func _deck_things() -> void:
	var deck := _obj(Art.surface("wood", 1.6, Color(0.86, 0.74, 0.58)))
	var mid := (SHIP_BOW + SHIP_STERN) * 0.5
	var body := SHIP_STERN - SHIP_BOW
	var bow := SHIP_BOW - SHIP_TIP
	Art.mesh_box(model, Vector3(0, SHIP_DECK + 0.01, mid), Vector3(SHIP_W - 0.3, 0.02, body - 0.2), deck)
	City._prism(model, Vector3(0, SHIP_DECK + 0.01, SHIP_BOW - bow * 0.5 + 0.1), Vector3(SHIP_W - 0.5, bow - 0.4, 0.02), deck, Basis(Vector3.RIGHT, -PI / 2))
	# bulwarks: white steel walls round the deck (a gap for the ramp on the starboard side)
	var wall := Art.flat(Color("#F4F3EE"), 0.5)
	var cap := Art.flat(Color("#2E5AAC"), 0.5)
	var y := SHIP_DECK + BULWARK * 0.5
	Art.mesh_box(model, Vector3(-SHIP_W * 0.5 + 0.08, y, mid), Vector3(0.16, BULWARK, body), wall)
	Art.mesh_box(model, Vector3(-SHIP_W * 0.5 + 0.08, SHIP_DECK + BULWARK + 0.04, mid), Vector3(0.24, 0.08, body), cap)
	var gap0 := RAMP_Z - RAMP_W * 0.5 - 0.05
	var gap1 := RAMP_Z + RAMP_W * 0.5 + 0.05
	for seg in [[SHIP_BOW, gap0], [gap1, SHIP_STERN]]:
		var a: float = seg[0]
		var b: float = seg[1]
		Art.mesh_box(model, Vector3(SHIP_W * 0.5 - 0.08, y, (a + b) * 0.5), Vector3(0.16, BULWARK, b - a), wall)
		Art.mesh_box(model, Vector3(SHIP_W * 0.5 - 0.08, SHIP_DECK + BULWARK + 0.04, (a + b) * 0.5), Vector3(0.24, 0.08, b - a), cap)
	Art.mesh_box(model, Vector3(0, y, SHIP_STERN - 0.08), Vector3(SHIP_W, BULWARK, 0.16), wall)
	var side := sqrt(bow * bow + SHIP_W * SHIP_W * 0.25)
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * SHIP_W * 0.25 - sx * 0.06, y, SHIP_BOW - bow * 0.5)
		var bb := Basis(Vector3.UP, sx * atan2(SHIP_W * 0.5, bow))
		Art.mesh_box(model, c, Vector3(0.16, BULWARK, side), wall, bb)
		Art.mesh_box(model, c + Vector3(0, BULWARK * 0.5 + 0.04, 0), Vector3(0.24, 0.08, side), cap, bb)
	# yellow and black stripes at the ramp's opening (mind the gap)
	for zz in [gap0, gap1]:
		for k in 4:
			Art.mesh_box(model, Vector3(SHIP_W * 0.5 - 0.08, SHIP_DECK + 0.12 + k * 0.24, zz), Vector3(0.2, 0.12, 0.2),
				Art.flat(Color("#FFC93C") if k % 2 == 0 else Color("#1E2024"), 0.6))
	# mooring bitts at the corners, a coil of rope, the anchor at the bow
	var iron := Art.flat(Color("#2B2F36"), 0.5, 0.5)
	for p in [Vector3(-2.2, 0, -5.6), Vector3(2.2, 0, -5.6), Vector3(-2.3, 0, 3.6), Vector3(2.3, 0, 3.8)]:
		for dz in [-0.22, 0.22]:
			City._cyl(model, Vector3(p.x, SHIP_DECK + 0.25, p.z + dz), 0.11, 0.13, 0.5, iron, Basis(), 10)
	var rope := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.18
	rt.outer_radius = 0.42
	rope.mesh = rt
	rope.material_override = Art.flat(Color("#C9B79C"), 0.95)
	rope.position = Vector3(-2.0, SHIP_DECK + 0.08, 2.4)
	rope.scale = Vector3(1, 0.5, 1)
	model.add_child(rope)
	Art.mesh_box(model, Vector3(0, SHIP_DECK + 0.1, -8.2), Vector3(0.5, 0.2, 0.7), iron)
	# tie-down rails along the bulwarks, for the straps
	var track := Art.flat(Color("#5B6169"), 0.4, 0.7)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (SHIP_W * 0.5 - 0.2), SHIP_DECK + 0.55, -2.0), Vector3(0.04, 0.08, 9.0), track)
	# a big "THIS SIDE UP" stencil on the deck (it's a moving company's boat)
	var st := Art.label(model, Vector3(0, SHIP_DECK + 0.03, -2.4), "THIS SIDE UP", 140, Color(1, 1, 1, 0.55), false)
	st.rotation = Vector3(-PI / 2, 0, 0)
	st.outline_size = 0
	st.pixel_size = 0.005


func _wheelhouse() -> void:
	var white := Art.flat(Color("#F7F6F1"), 0.45)
	var blue := Art.flat(Color("#2E5AAC"), 0.45)
	var glass := Art.flat(Color("#9CC4E4"), 0.05, 0.3)
	glass = glass.duplicate()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.62, 0.78, 0.9, 0.28)
	Art.clear_near(glass)
	var y0 := SHIP_DECK
	var z0 := HOUSE_Z
	var z1 := 8.0
	var hw := HOUSE_W * 0.5
	var sill := y0 + 1.15
	var head := y0 + 2.35
	var top := y0 + 2.75
	var zm := (z0 + z1) * 0.5
	var zl := z1 - z0
	# the front: a wall under the windows, three big windows, a band above
	Art.mesh_box(model, Vector3(0, (y0 + sill) * 0.5, z0), Vector3(HOUSE_W, sill - y0, 0.1), white)
	Art.mesh_box(model, Vector3(0, (head + top) * 0.5, z0), Vector3(HOUSE_W, top - head, 0.1), white)
	for x in [-hw + 0.05, -0.72, 0.72, hw - 0.05]:
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, z0), Vector3(0.1, head - sill, 0.12), white)
	Art.mesh_box(model, Vector3(0, (sill + head) * 0.5, z0 + 0.01), Vector3(HOUSE_W - 0.1, head - sill, 0.02), glass)
	# the sides and the back: walls with a window each
	for sx in [-1.0, 1.0]:
		var x: float = sx * (hw - 0.05)
		Art.mesh_box(model, Vector3(x, (y0 + sill) * 0.5, zm), Vector3(0.1, sill - y0, zl), white)
		Art.mesh_box(model, Vector3(x, (head + top) * 0.5, zm), Vector3(0.1, top - head, zl), white)
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, z0 + 0.35), Vector3(0.1, head - sill, 0.7), white)
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, z1 - 1.1), Vector3(0.1, head - sill, 2.2), white)
		Art.mesh_box(model, Vector3(x, (sill + head) * 0.5, z0 + 1.0), Vector3(0.02, head - sill, 0.6), glass)
		# navigation lights: red to port, green to starboard
		Art.mesh_box(model, Vector3(sx * (hw + 0.06), head + 0.1, z0 + 0.3), Vector3(0.1, 0.16, 0.22), Art.glow(Color("#E63946") if sx < 0.0 else Color("#3DDC84"), 2.5))
		# a life ring on each side
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.34
		tm.rings = 20
		tm.ring_segments = 8
		ring.mesh = tm
		ring.material_override = Art.flat(Color("#E63946"), 0.6)
		ring.position = Vector3(sx * (hw + 0.06), y0 + 1.3, z1 - 1.0)
		ring.rotation = Vector3(0, 0, PI / 2)
		model.add_child(ring)
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4
			Art.mesh_box(model, ring.position + Vector3(0, sin(a) * 0.27, cos(a) * 0.27), Vector3(0.12, 0.09, 0.09), white)
	Art.mesh_box(model, Vector3(0, (y0 + top) * 0.5, z1), Vector3(HOUSE_W, top - y0, 0.1), white)
	# a door on the starboard side (painted on: the crew climbs in through the E key)
	Art.mesh_box(model, Vector3(hw + 0.01, y0 + 1.0, z1 - 1.9), Vector3(0.04, 1.95, 0.85), blue)
	# the roof: overhangs a bit, with a railing, the radar, the mast and the funnel
	Art.mesh_box(model, Vector3(0, top + 0.09, zm - 0.1), Vector3(HOUSE_W + 0.5, 0.18, zl + 0.6), blue)
	var rail := Art.flat(Color("#F4F3EE"), 0.4, 0.3)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (hw + 0.15), top + 0.6, zm - 0.1), Vector3(0.05, 0.05, zl + 0.5), rail)
		for z in [z0 - 0.3, zm, z1 + 0.15]:
			Art.mesh_box(model, Vector3(sx * (hw + 0.15), top + 0.4, z), Vector3(0.05, 0.42, 0.05), rail)
	Art.mesh_box(model, Vector3(0, top + 1.3, z0 + 0.8), Vector3(0.12, 2.2, 0.12), white)
	Art.mesh_box(model, Vector3(0, top + 1.9, z0 + 0.8), Vector3(1.4, 0.08, 0.08), white)
	Art.mesh_box(model, Vector3(0, top + 2.45, z0 + 0.8), Vector3(0.18, 0.14, 0.18), Art.glow(Color("#FFF4DC"), 3.0))
	_radar = Node3D.new()
	_radar.position = Vector3(0, top + 2.05, z0 + 0.8)
	model.add_child(_radar)
	Art.mesh_box(_radar, Vector3(0, 0, 0), Vector3(1.6, 0.12, 0.18), Art.flat(Color("#E8EEF4"), 0.4))
	# a little Fragile Movers flag on the mast
	Art.mesh_box(model, Vector3(0.35, top + 2.3, z0 + 0.8), Vector3(0.6, 0.36, 0.02), Art.flat(Color("#3DDC84"), 0.7))
	var yellow := Art.flat(Color("#FFC93C"), 0.5)
	City._cyl(model, Vector3(0, top + 1.0, 7.05), 0.42, 0.48, 1.7, yellow, Basis(), 18)
	City._cyl(model, Vector3(0, top + 1.95, 7.05), 0.42, 0.42, 0.2, Art.flat(Color("#1E2024"), 0.7), Basis(), 18)
	Art.mesh_box(model, Vector3(0, top + 1.1, 6.6), Vector3(0.06, 0.5, 0.42), blue)
	# inside: the console, the wheel, the throttle, the radar screen, a duck
	var dark := Art.flat(Color("#2B2F36"), 0.6)
	Art.mesh_box(model, Vector3(0, y0 + 0.55, z0 + 0.35), Vector3(HOUSE_W - 0.3, 1.1, 0.5), dark)
	Art.mesh_box(model, Vector3(0, y0 + 1.12, z0 + 0.45), Vector3(HOUSE_W - 0.3, 0.06, 0.62), Art.flat(Color("#55585E"), 0.5))
	Art.mesh_box(model, Vector3(0.75, y0 + 1.2, z0 + 0.42), Vector3(0.42, 0.3, 0.04), Art.glow(Color("#3DDC84"), 1.2), Basis(Vector3.RIGHT, -0.5))
	Art.mesh_box(model, Vector3(-1.4, y0 + 1.2, z0 + 0.42), Vector3(0.36, 0.24, 0.04), Art.glow(Color("#9CC4E4"), 1.0), Basis(Vector3.RIGHT, -0.5))
	for sx in [-0.65, 0.75]:
		Art.mesh_box(model, Vector3(sx, y0 + 0.75, 5.75), Vector3(0.55, 0.1, 0.5), Art.flat(Color("#3E7D5A"), 0.7))
		Art.mesh_box(model, Vector3(sx, y0 + 0.38, 5.75), Vector3(0.08, 0.75, 0.08), dark)
	# the ship's wheel, turned by the helm (its axle points at the captain)
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "SteeringWheel"
	_steering_wheel.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.65, y0 + 1.25, z0 + 0.66))
	model.add_child(_steering_wheel)
	_steering_base = _steering_wheel.transform
	var wood := Art.flat(Color("#8A5A35"), 0.6)
	var wheel := MeshInstance3D.new()
	var wt := TorusMesh.new()
	wt.inner_radius = 0.26
	wt.outer_radius = 0.31
	wt.rings = 24
	wt.ring_segments = 8
	wheel.mesh = wt
	wheel.material_override = wood
	_steering_wheel.add_child(wheel)
	for k in 8:
		var a := TAU * k / 8.0
		Art.mesh_box(_steering_wheel, Vector3(cos(a) * 0.22, 0, sin(a) * 0.22), Vector3(0.38, 0.03, 0.03), wood, Basis(Vector3.UP, -a))
	Art.mesh_box(model, Vector3(0.2, y0 + 1.3, z0 + 0.55), Vector3(0.05, 0.3, 0.05), Art.flat(Color("#E63946"), 0.5), Basis(Vector3.RIGHT, -0.4))
	# the captain's rubber duck, on a spring
	var duck_base := Node3D.new()
	duck_base.position = Vector3(1.6, y0 + 1.16, z0 + 0.5)
	model.add_child(duck_base)
	var duck := Node3D.new()
	duck_base.add_child(duck)
	var dm := MeshInstance3D.new()
	var ds := SphereMesh.new()
	ds.radial_segments = 20
	ds.rings = 10
	ds.radius = 0.07
	ds.height = 0.12
	dm.mesh = ds
	dm.material_override = Art.flat(Color("#FFD23F"), 0.5)
	dm.position = Vector3(0, 0.06, 0)
	duck.add_child(dm)
	var dh := MeshInstance3D.new()
	var dhs := SphereMesh.new()
	dhs.radial_segments = 16
	dhs.rings = 8
	dhs.radius = 0.045
	dhs.height = 0.09
	dh.mesh = dhs
	dh.material_override = dm.material_override
	dh.position = Vector3(0, 0.14, -0.04)
	duck.add_child(dh)
	Art.mesh_box(duck, Vector3(0, 0.13, -0.1), Vector3(0.05, 0.02, 0.05), Art.flat(Color("#FF8A3D"), 0.5))
	_toys.append([duck, Vector2.ZERO, Vector2.ZERO, 90.0, 0.3, -0.06])


## Collision: the hull and bow (the deck is their top), the bulwarks, the wheelhouse; the
## same shapes on the kinematic proxy the crew walks on.
func _shapes() -> void:
	var mid := (SHIP_BOW + SHIP_STERN) * 0.5
	var body := SHIP_STERN - SHIP_BOW
	var bow := SHIP_BOW - SHIP_TIP
	var hy := (SHIP_KEEL + SHIP_DECK) * 0.5
	var hh := SHIP_DECK - SHIP_KEEL
	var gap0 := RAMP_Z - RAMP_W * 0.5 - 0.05
	var gap1 := RAMP_Z + RAMP_W * 0.5 + 0.05
	var by := SHIP_DECK + BULWARK * 0.5 + 0.05
	var side := sqrt(bow * bow + SHIP_W * SHIP_W * 0.25)
	for b in [self, _proxy]:
		Art.shape_box(b, Vector3(0, hy, mid), Vector3(SHIP_W, hh, body))
		# the bow: exactly its triangle, so nobody falls through the deck at the pointy end
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		var hw := SHIP_W * 0.5
		cv.points = PackedVector3Array([Vector3(-hw, SHIP_KEEL, SHIP_BOW + 0.05), Vector3(hw, SHIP_KEEL, SHIP_BOW + 0.05), Vector3(0, SHIP_KEEL, SHIP_TIP),
			Vector3(-hw, SHIP_DECK, SHIP_BOW + 0.05), Vector3(hw, SHIP_DECK, SHIP_BOW + 0.05), Vector3(0, SHIP_DECK, SHIP_TIP)])
		cs.shape = cv
		b.add_child(cs)
		Art.shape_box(b, Vector3(-SHIP_W * 0.5 + 0.1, by, mid), Vector3(0.2, BULWARK + 0.1, body))
		Art.shape_box(b, Vector3(SHIP_W * 0.5 - 0.1, by, (SHIP_BOW + gap0) * 0.5), Vector3(0.2, BULWARK + 0.1, gap0 - SHIP_BOW))
		Art.shape_box(b, Vector3(SHIP_W * 0.5 - 0.1, by, (gap1 + SHIP_STERN) * 0.5), Vector3(0.2, BULWARK + 0.1, SHIP_STERN - gap1))
		Art.shape_box(b, Vector3(0, by, SHIP_STERN - 0.1), Vector3(SHIP_W, BULWARK + 0.1, 0.2))
		for sx in [-1.0, 1.0]:
			Art.shape_box(b, Vector3(sx * SHIP_W * 0.25 - sx * 0.08, by, SHIP_BOW - bow * 0.5), Vector3(0.2, BULWARK + 0.1, side),
				Basis(Vector3.UP, sx * atan2(SHIP_W * 0.5, bow)))
		Art.shape_box(b, Vector3(0, SHIP_DECK + 1.45, (HOUSE_Z + 8.0) * 0.5), Vector3(HOUSE_W, 2.9, 8.0 - HOUSE_Z))
	# the closed ramp is the gate in the starboard bulwark
	_tailgate = Art.shape_box(self, Vector3(SHIP_W * 0.5 - 0.1, SHIP_DECK + 1.3, RAMP_Z), Vector3(0.2, 2.6, RAMP_W))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(SHIP_W * 0.5 - 0.1, SHIP_DECK + 1.3, RAMP_Z), Vector3(0.2, 2.6, RAMP_W))


## A white wake behind the stern and spray at the bow when she's going.
func _add_wake() -> void:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.8))
	g.set_color(1, Color(0.85, 0.95, 1.0, 0.0))
	# the wake's foam: soft round blobs, not squares
	var foam: StandardMaterial3D = m.duplicate()
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 64
	soft.height = 64
	var sg := Gradient.new()
	sg.set_color(0, Color(1, 1, 1, 0.95))
	sg.set_color(1, Color(1, 1, 1, 0.0))
	sg.add_point(0.45, Color(1, 1, 1, 0.75))
	soft.gradient = sg
	foam.albedo_texture = soft
	for which in 2:
		var p := CPUParticles3D.new()
		p.amount = 70 if which == 0 else 30
		p.lifetime = 3.2 if which == 0 else 0.8
		p.local_coords = false
		var qm := QuadMesh.new()
		qm.size = Vector2(1.3, 1.3) if which == 0 else Vector2(0.5, 0.5)
		qm.orientation = PlaneMesh.FACE_Y if which == 0 else PlaneMesh.FACE_Z
		p.mesh = qm
		p.material_override = foam if which == 0 else m
		p.color_ramp = g
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		if which == 0:
			p.position = Vector3(0, 0.05, SHIP_STERN + 0.4)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(1.6, 0.0, 0.3)
			p.direction = Vector3(0, 0, 1)
			p.spread = 12.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.2
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.8
			p.scale_amount_max = 1.8
			var curve := Curve.new()
			curve.add_point(Vector2(0, 0.6))
			curve.add_point(Vector2(1, 2.2))
			p.scale_amount_curve = curve
			_wake = p
		else:
			var sm := SphereMesh.new()
			sm.radius = 0.13
			sm.height = 0.26
			sm.radial_segments = 8
			sm.rings = 4
			p.mesh = sm
			p.position = Vector3(0, 0.1, SHIP_TIP + 0.3)
			p.direction = Vector3(0, 1.2, -0.4)
			p.spread = 50.0
			p.initial_velocity_min = 1.5
			p.initial_velocity_max = 3.0
			p.gravity = Vector3(0, -9.8, 0)
			_spray = p
		add_child(p)


# ---------------------------------------------------------------- physics (host)

## The sea's surface here (a gentle swell; the shader's waves are only for looks).
func _wave(x: float, z: float) -> float:
	return SEA_LEVEL + 0.06 * sin(0.23 * x + 1.2 * _t) + 0.045 * sin(0.19 * z - 0.9 * _t + 1.7)


func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	_t += dt
	var xf := state.transform
	var b := xf.basis
	var fwd := -b.z
	var v := state.linear_velocity
	var w := state.angular_velocity
	speed = v.dot(fwd)
	steer = move_toward(steer, steer_input * 0.5, dt * 1.4)
	var com := xf * center_of_mass
	var n := FLOATS.size()
	var k := mass * 9.8 / (n * (-SHIP_KEEL))
	var c := mass / n * 2.0 * 0.35 * sqrt(9.8 / -SHIP_KEEL)
	var wet := 0
	for f in FLOATS:
		var p: Vector3 = xf * (f as Vector3)
		var depth := clampf(_wave(p.x, p.z) - p.y, 0.0, SHIP_DECK - SHIP_KEEL)
		if depth <= 0.0:
			continue
		wet += 1
		var pv := v + w.cross(p - com)
		var lift := maxf(0.0, k * depth - c * pv.y)
		# pushed up at the centre of mass's height: it only ever rights her
		var at: Vector3 = xf * Vector3((f as Vector3).x, center_of_mass.y, (f as Vector3).z)
		state.apply_force(Vector3.UP * lift, at - xf.origin)
	_grounded = wet
	if wet == 0:
		return
	var wk := float(wet) / n
	# the water: drags a lot sideways (the keel), a little forwards
	var lv := b.inverse() * v
	var drag := Vector3(-lv.x * (mass * 0.8 + mass * 0.3 * absf(lv.x)), 0.0,
		-lv.z * (mass * 0.02 + mass * 0.0118 * absf(lv.z)))
	state.apply_central_force(b * drag * wk)
	# rolling and pitching die down; she heels a little in a turn
	var lw := b.inverse() * w
	var tq := Vector3(-lw.x * _inertia.x * 1.1, 0.0, -lw.z * _inertia.z * 1.1 + _inertia.z * 0.05 * (-w.y) * speed)
	state.apply_torque(b * tq * wk)
	# engine and rudder
	var pilot := driver() != 0
	var th := throttle if pilot else 0.0
	var thrust := 0.0
	if pilot and handbrake and absf(speed) > 0.3:
		thrust = -signf(speed) * mass * THRUST_A * 0.9
	elif th > 0.0 and speed < TOP_SPEED * (1.0 - limp * 0.5):
		thrust = th * mass * THRUST_A * (1.0 - limp)
	elif th < 0.0 and speed > -4.0:
		thrust = th * mass * THRUST_A * 0.5
	if thrust != 0.0:
		state.apply_force(fwd * thrust * wk, xf * Vector3(0, center_of_mass.y, SHIP_STERN) - xf.origin)
	if not _berth_assist(state, xf, v, w):
		var st := steer_input if pilot else 0.0
		var rate := clampf(0.1 + 0.03 * absf(speed), 0.1, 0.34)
		var yaw_t := -st * rate * (-1.0 if speed < -0.8 else 1.0)
		state.apply_torque(Vector3(0, _inertia.y * 1.6 * (yaw_t - w.y), 0) * wk)
		if not pilot:
			# nobody at the helm: she drops anchor and stays about where she is
			state.apply_central_force(-Vector3(v.x, 0, v.z) * mass * 0.5 * wk)
	# don't sail off the edge of the world
	var flat := Vector3(xf.origin.x, 0, xf.origin.z)
	if flat.length() > 1700.0:
		state.apply_central_force(-flat.normalized() * mass * 1.2)


## Near a berth, slow, with nobody touching the throttle or the wheel, and pointing roughly the
## right way: she comes alongside by herself and stays there. True while it's doing that.
func _berth_assist(state: PhysicsDirectBodyState3D, xf: Transform3D, v: Vector3, w: Vector3) -> bool:
	docked = false
	if driver() != 0 and (throttle != 0.0 or steer_input != 0.0 or handbrake):
		return false
	var fwd := -xf.basis.z
	var yaw_now := atan2(-fwd.x, -fwd.z)
	var hv := Vector3(v.x, 0, v.z)
	for e in _berths:
		var p: Vector3 = e[0]
		var d := Vector3(p.x - xf.origin.x, 0, p.z - xf.origin.z)
		if d.length() > 26.0 or hv.length() > 4.5:
			continue
		var dy := wrapf(float(e[1]) - yaw_now, -PI, PI)
		if absf(dy) > deg_to_rad(75.0):
			continue
		var acc := (d * 0.3 - hv * 1.0).limit_length(1.4)
		state.apply_central_force(acc * mass)
		state.apply_torque(Vector3(0, (dy * 0.6 - w.y * 1.6) * _inertia.y, 0))
		docked = d.length() < 1.2 and absf(dy) < 0.1
		return true
	return false


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	super(delta)
	var moving := absf(speed) > 1.2
	if _wake != null:
		_wake.emitting = moving
		_wake.speed_scale = clampf(absf(speed) / 6.0, 0.6, 1.6)
	if _spray != null:
		_spray.emitting = speed > 4.0
	if _radar != null:
		_radar.rotation.y += delta * 2.2


## (clients need this for the HUD too)
func snapshot() -> Array:
	var s := super()
	s.append(docked)
	return s


func apply_snapshot(s: Array) -> void:
	super(s)
	if s.size() > 8:
		docked = s[8]


func hud_info() -> Dictionary:
	var kts := absf(speed) * 1.944
	return {"enter": "take the helm", "keys": [["W/S", "throttle"], ["A/D", "steer"], ["SPACE", "astern"], ["E", "get out"]],
		"horn": "horn", "value": kts, "unit": "knots", "max": 22.0, "danger": kts > 17.0, "extra": "DOCKED" if docked else ""}
