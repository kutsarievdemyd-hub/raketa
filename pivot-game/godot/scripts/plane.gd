## Fragile Air: a boxy little twin-prop freighter with a ramp at the back, from Pivot
## International to the airstrip on Palm Isle. Taxi like a truck (the nose wheel steers),
## hold W down the runway and she lifts off at about 50 knots. In the air: W climbs, S
## descends (and slows down: that's how you land), A/D bank and turn. Below stall speed she
## just drops. She sits on three raycast landing gear legs, like the truck's springs.
extends "res://scripts/truck.gd"

const GEAR := [Vector3(0, 0.45, -5.7), Vector3(-1.95, 0.45, 0.9), Vector3(1.95, 0.45, 0.9)]
const G_R := 0.45
const G_SUSP := 0.5
const G_LAT := 12000.0
const FUSE_HW := 1.5
const FUSE_Y0 := 1.0
const FUSE_Y1 := 3.9
const FUSE_Z0 := -4.8       # the cockpit bulkhead
const FUSE_Z1 := 4.6        # the back of the hold (the ramp's hinge)
const NOSE_Z := -7.4
const HOLD_FLOOR := 1.25
const WING_Y := 4.05
const WING_HALF := 10.6
const ENG_X := 3.7
const V_STALL := 16.0       # m/s: no lift below this
const V_FLY := 26.0         # full lift from here (about 50 knots)
const V_CRUISE := 42.0
const CEILING := 150.0
const THRUST_A := 3.2       # m/s² of push at full power
const DRAG_K := 0.00105     # air drag, times mass and speed²

var power := 0.0            # the throttle the engines are actually at (0..1)
var air_k := 0.0            # 0 on the wheels, 1 flying
var altitude := 0.0         # above the ground (or the sea)
var _air_t := 0.0
var _props: Array = []      # the propeller hubs, and their blur discs
var _blur_mats: Array = []
var _spin_p := 0.0
var _beacon: MeshInstance3D
var _inertia := Vector3.ONE
var _gk: Array = []         # gear spring stiffness and damping
var _gc: Array = []
var _alt_tick := 0
var _was_wet := false


func _obj(m: StandardMaterial3D) -> StandardMaterial3D:
	var d: StandardMaterial3D = m.duplicate()
	d.uv1_world_triplanar = false
	d.uv1_triplanar = true
	return d


func _build() -> void:
	kind = "plane"
	mass = 5000.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.9, -0.4)
	_inertia = Vector3(127000.0, 182000.0, 95000.0)
	inertia = _inertia
	# (no hidden air brake: the project's default damping would add to ours and cap the speed)
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.05
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	physics_material_override = pm
	# the gear springs hold her at 0.15 m compression, each leg its share of the weight
	var cz := center_of_mass.z
	var nose_share := (GEAR[1].z - cz) / (GEAR[1].z - GEAR[0].z)
	var shares := [nose_share, (1.0 - nose_share) * 0.5, (1.0 - nose_share) * 0.5]
	for s in shares:
		var k: float = float(s) * mass * 9.8 / 0.15
		_gk.append(k)
		_gc.append(2.0 * 0.6 * sqrt(k * float(s) * mass))

	cargo_lo = Vector3(-FUSE_HW + 0.08, HOLD_FLOOR - 0.3, FUSE_Z0 + 0.1)
	cargo_hi = Vector3(FUSE_HW - 0.08, FUSE_Y1 - 0.05, FUSE_Z1 + 0.15)
	seat_spots = [Vector3(-0.55, 3.0, -5.55), Vector3(0.55, 3.0, -5.55)]
	door_spots = [Vector3(-2.4, 0.0, -5.6), Vector3(2.4, 0.0, -5.6)]
	seats = [0, 0]
	hull_c = Vector3(0, (FUSE_Y0 + FUSE_Y1) * 0.5, (NOSE_Z + FUSE_Z1) * 0.5)
	hull_e = Vector3(FUSE_HW, (FUSE_Y1 - FUSE_Y0) * 0.5, (FUSE_Z1 - NOSE_Z) * 0.5)
	sweep_lo = Vector3(-WING_HALF, 0.2, NOSE_Z)
	sweep_hi = Vector3(WING_HALF, 5.8, 9.0)
	ramp_frame = Transform3D(Basis(), Vector3(0, HOLD_FLOOR, FUSE_Z1))
	ramp_size = Vector2(2.7, 3.0)
	ramp_open_angle = deg_to_rad(24.0)
	ramp_closed_angle = deg_to_rad(-90.0)
	ramp_angle = ramp_open_angle
	ramp_fits_ground = true
	engine_kind = "plane"
	engine_pos = Vector3(0, 3.8, -2.5)
	horn_sound = "honk"
	horn_pitch = 1.5
	nose_point = Vector3(0, 2.0, NOSE_Z)
	steam_spots = [Vector3(ENG_X, 4.5, -1.0), Vector3(-ENG_X, 4.5, -1.0), Vector3(0, 2.4, NOSE_Z + 0.3)]

	model = Node3D.new()
	model.name = "PlaneModel"
	add_child(model)
	_fuselage()
	_cockpit()
	_wings_and_tail()
	_gear()
	_shapes()
	_make_ramp(Art.flat(Color("#B8BEC6"), 0.4, 0.7), 8, 0.34)
	for sx in [-2.3, 2.3]:
		_add_headlight(Vector3(sx, WING_Y - 0.2, -2.15), sx < 0.0, 80.0)


# ---------------------------------------------------------------- the model

func _fuselage() -> void:
	var white := _obj(Art.surface("metal", 2.5, Color("#F2F2EE")))
	var blue := Art.flat(Color("#2E5AAC"), 0.45, 0.2)
	var grey := Art.flat(Color("#C9CED6"), 0.5)
	var zm := (FUSE_Z0 + FUSE_Z1) * 0.5
	var zl := FUSE_Z1 - FUSE_Z0
	var ym := (FUSE_Y0 + FUSE_Y1) * 0.5
	var yh := FUSE_Y1 - FUSE_Y0
	# the box: walls, belly, roof (separate panels, so the hold looks right from inside too)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (FUSE_HW - 0.05), ym, zm), Vector3(0.1, yh, zl), white)
		# the stripes run nose to tail under the cockpit's windows, the name above them
		Art.mesh_box(model, Vector3(sx * (FUSE_HW + 0.005), 2.27, (-7.2 + FUSE_Z1) * 0.5), Vector3(0.02, 0.18, FUSE_Z1 + 7.2), blue)
		Art.mesh_box(model, Vector3(sx * (FUSE_HW + 0.005), 2.08, (-7.2 + FUSE_Z1) * 0.5), Vector3(0.02, 0.06, FUSE_Z1 + 7.2), Art.flat(Color("#3DDC84"), 0.5))
		var l := Art.label(model, Vector3(sx * (FUSE_HW + 0.02), 2.66, 0.6), "FRAGILE AIR", 140, Color("#2E5AAC"), false)
		l.rotation.y = sx * PI / 2
		l.outline_size = 0
		l.pixel_size = 0.0045
		# round windows along the hold
		for k in 4:
			var win := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2
			cm.bottom_radius = 0.2
			cm.height = 0.03
			cm.radial_segments = 16
			win.mesh = cm
			win.material_override = Art.flat(Color("#2C3E55"), 0.08, 0.5)
			win.position = Vector3(sx * (FUSE_HW + 0.005), 3.15, -3.4 + k * 1.6)
			win.rotation = Vector3(0, 0, PI / 2)
			model.add_child(win)
		# the main gear sponsons
		Art.mesh_box(model, Vector3(sx * 1.75, 1.15, 0.9), Vector3(0.7, 0.55, 2.4), white)
	Art.mesh_box(model, Vector3(0, FUSE_Y0 + 0.1, zm), Vector3(FUSE_HW * 2.0, 0.2, zl), white)
	Art.mesh_box(model, Vector3(0, FUSE_Y1 - 0.06, zm), Vector3(FUSE_HW * 2.0, 0.12, zl), white)
	# inside the hold: a ribbed lining, a floor with roller tracks, fold-down seats, a light
	var lining := Art.flat(Color("#D9DDE2"), 0.7)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (FUSE_HW - 0.12), ym + 0.2, zm), Vector3(0.02, yh - 0.6, zl - 0.2), lining)
		for k in 6:
			Art.mesh_box(model, Vector3(sx * (FUSE_HW - 0.15), ym + 0.2, FUSE_Z0 + 0.6 + k * 1.6), Vector3(0.05, yh - 0.5, 0.1), grey)
		# a red canvas bench
		Art.mesh_box(model, Vector3(sx * (FUSE_HW - 0.35), HOLD_FLOOR + 0.45, -1.0), Vector3(0.4, 0.05, 4.0), Art.flat(Color("#B3302B"), 0.8))
	var floor_m := _obj(Art.surface("metal", 1.0, Color("#AEB4BB")))
	Art.mesh_box(model, Vector3(0, HOLD_FLOOR - 0.04, zm), Vector3(FUSE_HW * 2.0 - 0.25, 0.08, zl - 0.1), floor_m)
	for x in [-0.8, 0.8]:
		Art.mesh_box(model, Vector3(x, HOLD_FLOOR + 0.005, zm), Vector3(0.12, 0.02, zl - 0.2), Art.flat(Color("#55585E"), 0.4, 0.6))
	Art.mesh_box(model, Vector3(0, FUSE_Y1 - 0.15, zm), Vector3(FUSE_HW * 2.0 - 0.3, 0.02, zl - 0.2), lining)
	var dome := OmniLight3D.new()
	dome.light_color = Color("#FFE9C7")
	dome.light_energy = 0.8
	dome.omni_range = 6.5
	dome.shadow_enabled = false
	dome.position = Vector3(0, FUSE_Y1 - 0.4, 0)
	add_child(dome)
	Art.mesh_box(model, Vector3(0, FUSE_Y1 - 0.17, 0), Vector3(0.5, 0.04, 0.25), Art.glow(Color("#FFF4DC"), 1.2))
	var sign := Art.label(model, Vector3(0, 2.7, FUSE_Z0 + 0.08), "NO SKYDIVING\n(we mean it)", 60, Color("#1E2024"), false)
	sign.outline_size = 0
	sign.modulate = Color("#B3302B")
	# the cockpit bulkhead, with a cargo net across it
	Art.mesh_box(model, Vector3(0, ym, FUSE_Z0), Vector3(FUSE_HW * 2.0, yh, 0.1), lining)
	for k in 5:
		Art.mesh_box(model, Vector3(-1.2 + k * 0.6, 2.2, FUSE_Z0 + 0.07), Vector3(0.03, 1.6, 0.02), Art.flat(Color("#3A3D44"), 0.9))
		Art.mesh_box(model, Vector3(0, 1.5 + k * 0.35, FUSE_Z0 + 0.07), Vector3(2.6, 0.03, 0.02), Art.flat(Color("#3A3D44"), 0.9))
	# the tail boom over the ramp opening
	Art.mesh_box(model, Vector3(0, 3.68, 6.7), Vector3(2.5, 0.44, 4.3), white)
	Art.mesh_box(model, Vector3(0, 3.42, 5.2), Vector3(2.9, 0.12, 1.2), white)


func _cockpit() -> void:
	var white := _obj(Art.surface("metal", 2.5, Color("#F2F2EE")))
	var glass := Art.flat(Color("#9CC4E4"), 0.05, 0.3).duplicate()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.5, 0.68, 0.84, 0.3)
	Art.clear_near(glass)
	var dark := Art.flat(Color("#2B2F36"), 0.6)
	var z0 := FUSE_Z0
	# the windscreen: one big pane sloping from the nose up to the roof, so the pilots see the
	# runway over the instrument panel. (ws: its line, y = WS_Y0 + (z - WS_Z0) * WS_K)
	var ws_y0 := 2.305
	var ws_z0 := -7.256
	var ws_k := 1.26
	var ws_at := func(y: float) -> float: return ws_z0 + (y - ws_y0) / ws_k
	var ws_c := Vector3(0, 3.1, -6.625)
	Art.mesh_box(model, ws_c, Vector3(FUSE_HW * 2.0 - 0.1, 0.05, 2.03), glass, Basis(Vector3.RIGHT, -0.9))
	for x in [-1.45, 0.0, 1.45]:
		Art.mesh_box(model, Vector3(x, ws_c.y, ws_c.z), Vector3(0.1 if x != 0.0 else 0.06, 0.1, 2.03), white, Basis(Vector3.RIGHT, -0.9))
	Art.mesh_box(model, Vector3(0, FUSE_Y1 - 0.06, -5.4), Vector3(FUSE_HW * 2.0, 0.12, 1.2), white)
	# the sides: a wall below the windows, the side windows, and a strip above them, all cut
	# along the windscreen's slope at the front
	var y_lo := 2.4
	var y_hi := 3.54
	for sx in [-1.0, 1.0]:
		var x: float = sx * (FUSE_HW - 0.05)
		var zf: float = ws_at.call(y_lo)
		Art.mesh_box(model, Vector3(x, (FUSE_Y0 + y_lo) * 0.5, (zf + z0) * 0.5), Vector3(0.1, y_lo - FUSE_Y0, z0 - zf), white)
		_pane([Vector3(x, y_lo, zf), Vector3(x, y_lo, z0), Vector3(x, y_hi, z0), Vector3(x, y_hi, ws_at.call(y_hi))], glass)
		_pane([Vector3(x, y_hi, ws_at.call(y_hi)), Vector3(x, y_hi, z0), Vector3(x, FUSE_Y1, z0), Vector3(x, FUSE_Y1, ws_at.call(FUSE_Y1))], white)
		Art.mesh_box(model, Vector3(x, (y_lo + y_hi) * 0.5, -5.9), Vector3(0.1, y_hi - y_lo, 0.08), white)   # a window post
	# the nose under the windscreen: a box and a rounded cap
	Art.mesh_box(model, Vector3(0, (FUSE_Y0 + ws_y0) * 0.5, -6.99), Vector3(FUSE_HW * 2.0 - 0.04, ws_y0 - FUSE_Y0, 0.62), white)
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 24
	sm.rings = 8
	sm.radius = 1.0
	sm.height = 1.0
	sm.is_hemisphere = true
	cap.mesh = sm
	cap.material_override = white
	cap.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(FUSE_HW - 0.04, 0.6, (ws_y0 - FUSE_Y0) * 0.5)), Vector3(0, (FUSE_Y0 + ws_y0) * 0.5, -7.26))
	model.add_child(cap)
	Art.mesh_box(model, Vector3(0, 1.3, -6.0), Vector3(FUSE_HW * 2.0 - 0.2, 0.06, 1.8), Art.flat(Color("#55585E"), 0.6))
	# the instrument panel, the yokes, the seats
	Art.mesh_box(model, Vector3(0, 2.35, -6.55), Vector3(2.6, 0.55, 0.3), dark)
	Art.mesh_box(model, Vector3(0, 2.64, -6.62), Vector3(2.7, 0.04, 0.42), dark)   # (the glare shield)
	for k in 4:
		Art.mesh_box(model, Vector3(-0.95 + k * 0.63, 2.48, -6.39), Vector3(0.42, 0.3, 0.02), Art.glow(Color("#3DDC84") if k % 2 == 0 else Color("#9CC4E4"), 1.0))
	Art.mesh_box(model, Vector3(0, 3.75, -5.6), Vector3(1.2, 0.08, 0.7), dark)
	for k in 6:
		Art.mesh_box(model, Vector3(-0.4 + k * 0.16, 3.7, -5.6), Vector3(0.05, 0.03, 0.05), Art.glow(Color("#FFC93C") if k % 3 == 0 else Color("#E63946"), 1.0))
	for side in 2:
		var x := -0.55 if side == 0 else 0.55
		var yoke := Node3D.new()
		yoke.position = Vector3(x, 2.4, -6.15)
		yoke.rotation = Vector3(PI / 2, 0, 0)
		model.add_child(yoke)
		Art.mesh_box(yoke, Vector3(0, 0, 0), Vector3(0.42, 0.05, 0.06), dark)
		for hx in [-0.2, 0.2]:
			Art.mesh_box(yoke, Vector3(hx, 0, -0.08), Vector3(0.05, 0.05, 0.18), dark)
		Art.mesh_box(model, Vector3(x, 2.4, -6.3), Vector3(0.05, 0.05, 0.35), Art.flat(Color("#55585E"), 0.5))
		if side == 0:
			yoke.name = "SteeringWheel"
			_steering_wheel = yoke
			_steering_base = yoke.transform
		Art.mesh_box(model, Vector3(x, 1.85, -5.35), Vector3(0.55, 0.1, 0.55), Art.flat(Color("#3D5A80"), 0.7))
		Art.mesh_box(model, Vector3(x, 2.35, -5.05), Vector3(0.55, 0.9, 0.1), Art.flat(Color("#3D5A80"), 0.7))
	# a bobblehead pilot on the dashboard (he's been flying longer than you)
	var base := Node3D.new()
	base.position = Vector3(1.05, 2.66, -6.55)
	model.add_child(base)
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.07, 0)
	base.add_child(neck)
	Art.mesh_box(base, Vector3(0, 0.03, 0), Vector3(0.05, 0.06, 0.04), Art.flat(Color("#2E5AAC"), 0.6))
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radial_segments = 20
	hs.rings = 10
	hs.radius = 0.04
	hs.height = 0.08
	head.mesh = hs
	head.material_override = Art.flat(Color("#F2C9A0"), 0.6)
	head.position = Vector3(0, 0.04, 0)
	neck.add_child(head)
	Art.mesh_box(neck, Vector3(0, 0.08, 0), Vector3(0.09, 0.02, 0.07), Art.flat(Color("#1E2024"), 0.6))
	_toys.append([neck, Vector2.ZERO, Vector2.ZERO, 120.0, 0.25, -0.08])


## A flat convex polygon (its corners in order), seen from both sides.
func _pane(pts: Array, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	for k in range(1, pts.size() - 1):
		for q in [pts[0], pts[k], pts[k + 1]]:
			st.set_normal(n)
			st.set_uv(Vector2(q.z, q.y))
			st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mm: BaseMaterial3D = m.duplicate()
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mm
	model.add_child(mi)
	return mi


func _wings_and_tail() -> void:
	var white := _obj(Art.surface("metal", 2.5, Color("#F2F2EE")))
	var red := Art.flat(Color("#C0392B"), 0.45, 0.2)
	var dark := Art.flat(Color("#2B2F36"), 0.5, 0.5)
	# the high wing, a bit thinner towards the tips, with struts down to the sponsons
	Art.mesh_box(model, Vector3(0, WING_Y, -0.9), Vector3(WING_HALF * 2.0, 0.28, 2.4), white)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * (WING_HALF - 0.5), WING_Y + 0.01, -0.9), Vector3(1.0, 0.29, 2.42), red)
		var tip := Vector3(sx * (WING_HALF + 0.05), WING_Y, -1.5)
		Art.mesh_box(model, tip, Vector3(0.1, 0.18, 0.4), Art.glow(Color("#E63946") if sx < 0.0 else Color("#3DDC84"), 3.0))
		_beam(Vector3(sx * 2.05, 1.35, 0.6), Vector3(sx * 5.2, WING_Y - 0.12, -0.5), 0.1, 0.22, dark)
		# the engines: nacelles with propellers
		Art.mesh_box(model, Vector3(sx * ENG_X, WING_Y - 0.35, -1.6), Vector3(0.95, 0.95, 3.8), white)
		Art.mesh_box(model, Vector3(sx * ENG_X, WING_Y - 0.86, -2.2), Vector3(0.6, 0.18, 1.4), dark)
		City._cyl(model, Vector3(sx * ENG_X, WING_Y - 0.35, -3.55), 0.3, 0.42, 0.25, red, Basis(Vector3.RIGHT, PI / 2), 16)
		var hub := Node3D.new()
		hub.position = Vector3(sx * ENG_X, WING_Y - 0.35, -3.75)
		model.add_child(hub)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 20
		cm.rings = 1
		cm.top_radius = 0.02
		cm.bottom_radius = 0.24
		cm.height = 0.45
		cone.mesh = cm
		cone.material_override = red
		cone.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, -0.2))
		hub.add_child(cone)
		for k in 3:
			var ang := TAU * k / 3.0
			Art.mesh_box(hub, Vector3(cos(ang), sin(ang), 0) * 0.72, Vector3(0.2, 1.3, 0.05), dark,
				Basis(Vector3.BACK, ang - PI / 2) * Basis(Vector3.UP, 0.35))
			Art.mesh_box(hub, Vector3(cos(ang), sin(ang), 0) * 1.3, Vector3(0.21, 0.12, 0.06), Art.flat(Color("#FFC93C"), 0.5), Basis(Vector3.BACK, ang - PI / 2))
		var disc := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 1.4
		dm.bottom_radius = 1.4
		dm.height = 0.01
		dm.radial_segments = 32
		disc.mesh = dm
		var bm := StandardMaterial3D.new()
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.albedo_color = Color(0.2, 0.22, 0.26, 0.0)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		disc.material_override = bm
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.02))
		hub.add_child(disc)
		_props.append(hub)
		_blur_mats.append(bm)
	# the tail: a tailplane and two red fins with the registration
	Art.mesh_box(model, Vector3(0, 3.72, 8.1), Vector3(7.6, 0.16, 1.5), white)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(model, Vector3(sx * 3.7, 4.2, 8.15), Vector3(0.14, 3.0, 1.7), red)
		var reg := Art.label(model, Vector3(sx * 3.78, 4.3, 8.15), "FM-AIR", 80, Color("#FFFFFF"), false)
		reg.rotation.y = sx * PI / 2
		reg.outline_size = 0
		reg.pixel_size = 0.004
	Art.mesh_box(model, Vector3(0, 3.95, 8.6), Vector3(0.2, 0.2, 0.2), Art.glow(Color("#FFFFFF"), 3.0))
	_beacon = Art.mesh_box(model, Vector3(0, FUSE_Y1 + 0.12, -1.0), Vector3(0.22, 0.14, 0.22), Art.glow(Color("#E63946"), 3.0))


func _gear() -> void:
	var dark := Art.flat(Color("#2B2F36"), 0.5, 0.5)
	var tyre := Art.flat(Color("#1E2024"), 0.9)
	var hubc := Art.flat(Color("#C9CED6"), 0.3, 0.8)
	for i in GEAR.size():
		var g: Vector3 = GEAR[i]
		Art.mesh_box(model, Vector3(g.x, (g.y + FUSE_Y0 + 0.3) * 0.5, g.z), Vector3(0.12, FUSE_Y0 + 0.3 - g.y, 0.12), dark)
		var wn := Node3D.new()
		wn.name = "Wheel%d" % i
		wn.position = g
		model.add_child(wn)
		City._cyl(wn, Vector3.ZERO, G_R, G_R, 0.3, tyre, Basis(Vector3.BACK, PI / 2), 18)
		City._cyl(wn, Vector3.ZERO, 0.22, 0.22, 0.32, hubc, Basis(Vector3.BACK, PI / 2), 12)
		_wheel_nodes.append([wn, wn.transform, i == 0])


## A strut from `a` to `b` (model space), `w` by `d` thick.
func _beam(a: Vector3, b: Vector3, w: float, d: float, m: Material) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	Art.mesh_box(model, (a + b) * 0.5, Vector3(w, a.distance_to(b), d), m, Basis(x, y, z))


## Collision: the hold (floor, walls, roof, bulkhead), the cockpit and nose, the tail boom,
## the wings and engines; the same on the proxy the crew walks on.
func _shapes() -> void:
	var zm := (FUSE_Z0 + FUSE_Z1) * 0.5
	var zl := FUSE_Z1 - FUSE_Z0
	var ym := (FUSE_Y0 + FUSE_Y1) * 0.5
	var yh := FUSE_Y1 - FUSE_Y0
	for b in [self, _proxy]:
		Art.shape_box(b, Vector3(0, (FUSE_Y0 + HOLD_FLOOR) * 0.5, zm), Vector3(FUSE_HW * 2.0, HOLD_FLOOR - FUSE_Y0, zl))
		Art.shape_box(b, Vector3(-FUSE_HW + 0.06, ym, zm), Vector3(0.12, yh, zl))
		Art.shape_box(b, Vector3(FUSE_HW - 0.06, ym, zm), Vector3(0.12, yh, zl))
		Art.shape_box(b, Vector3(0, FUSE_Y1 - 0.06, zm), Vector3(FUSE_HW * 2.0, 0.12, zl))
		Art.shape_box(b, Vector3(0, ym, FUSE_Z0 - 0.9), Vector3(FUSE_HW * 2.0, yh, 1.9))
		Art.shape_box(b, Vector3(0, 1.65, -7.1), Vector3(FUSE_HW * 2.0, 1.3, 1.0))
		Art.shape_box(b, Vector3(0, 3.68, 6.7), Vector3(2.5, 0.44, 4.3))
		Art.shape_box(b, Vector3(0, 3.72, 8.1), Vector3(7.6, 0.16, 1.5))
		Art.shape_box(b, Vector3(0, WING_Y, -0.9), Vector3(WING_HALF * 2.0, 0.28, 2.4))
		for sx in [-1.0, 1.0]:
			Art.shape_box(b, Vector3(sx * ENG_X, WING_Y - 0.35, -1.6), Vector3(0.95, 0.95, 3.8))
			Art.shape_box(b, Vector3(sx * 3.7, 4.2, 8.15), Vector3(0.14, 3.0, 1.7))
			Art.shape_box(b, Vector3(sx * 1.75, 1.15, 0.9), Vector3(0.7, 0.55, 2.4))
	# the closed ramp is the back door
	_tailgate = Art.shape_box(self, Vector3(0, (HOLD_FLOOR + 3.45) * 0.5, FUSE_Z1 + 0.06), Vector3(FUSE_HW * 2.0, 3.45 - HOLD_FLOOR, 0.12))
	_tailgate_proxy = Art.shape_box(_proxy, Vector3(0, (HOLD_FLOOR + 3.45) * 0.5, FUSE_Z1 + 0.06), Vector3(FUSE_HW * 2.0, 3.45 - HOLD_FLOOR, 0.12))


# ---------------------------------------------------------------- physics (host)

## The invisible walls in the shallows keep trucks and people out of the sea, not planes: she
## flies (and lands, and rolls) through them, wheels and all.
func _ready() -> void:
	for w in get_tree().get_nodes_in_group("sea_wall"):
		if w is PhysicsBody3D:
			add_collision_exception_with(w)
			_ray_exclude.append((w as PhysicsBody3D).get_rid())


func can_exit() -> bool:
	return _air_t < 0.2 and absf(speed) < 8.0


func _drive(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var b := xf.basis
	var up := b.y
	var fwd := -b.z
	var v := state.linear_velocity
	var w := state.angular_velocity
	speed = v.dot(fwd)
	var pilot := driver() != 0
	var th := throttle if pilot else 0.0
	var st := steer_input if pilot else 0.0
	var com := xf * center_of_mass
	var space := state.get_space_state()
	var wet := xf.origin.y < SEA_LEVEL + 0.3

	# --- the landing gear: springs, tyres, the steerable nose wheel, brakes
	var v_abs := absf(speed)
	var nose := st * clampf(0.55 - v_abs * 0.018, 0.08, 0.55)
	steer = move_toward(steer, nose, dt * 1.8)
	var braking := not pilot or handbrake or (th < 0.0 and speed > 0.5 and air_k < 0.5)
	_grounded = 0
	for i in GEAR.size():
		var g: Vector3 = GEAR[i]
		var mount := xf * (g + Vector3(0, G_SUSP - 0.15, 0))
		var q := PhysicsRayQueryParameters3D.create(mount, mount - up * (G_SUSP + G_R), 1)
		q.exclude = _ray_exclude
		var hit := space.intersect_ray(q)
		var ci := 1 if i == 0 else i + 1
		if hit.is_empty():
			_comp[ci] = 0.0
			continue
		var x: float = G_SUSP - (mount.distance_to(hit["position"]) - G_R)
		_comp[ci] = x
		_grounded += 1
		var p: Vector3 = hit["position"]
		var pv := v + w.cross(p - com)
		var load := maxf(0.0, float(_gk[i]) * x - float(_gc[i]) * pv.dot(up))
		state.apply_force(up * load, mount - xf.origin)
		var wf := fwd.rotated(up, -steer) if i == 0 else fwd
		var ws := wf.cross(up)
		var vf := pv.dot(wf)
		var f_lat := -pv.dot(ws) * G_LAT
		var f_long := -vf * 25.0
		if braking and i > 0:
			f_long += -signf(vf) * minf(load * 0.8, absf(vf) * mass * 0.2 / dt)
		var f := ws * f_lat + wf * f_long
		var cap := 0.95 * load
		if f.length() > cap:
			f = f.normalized() * cap
		state.apply_force(f, p - xf.origin)
	_air_t = _air_t + dt if _grounded == 0 else 0.0
	air_k = move_toward(air_k, 1.0 if _air_t > 0.25 else 0.0, dt * 2.0)

	# --- the engines
	var want := 0.0
	if pilot and not wet:
		if air_k < 0.5:
			want = 1.0 if th > 0.0 else (-0.25 if th < 0.0 and speed < 0.5 else 0.0)
		else:
			var v_t := V_CRUISE + (8.0 if th > 0.0 else 0.0) - (14.0 if th < 0.0 else 0.0)
			want = clampf(0.55 + (v_t - speed) * 0.15, 0.0, 1.0)
	power = move_toward(power, want, dt * 0.9)
	state.apply_central_force(fwd * power * mass * THRUST_A * (1.0 - limp * 0.6))
	if v.length() > 0.5:
		state.apply_central_force(-v.normalized() * mass * DRAG_K * v.length_squared())

	# --- the wings: lift with speed, a climb or descent the pilot asks for, no sideslip
	var lf := smoothstep(V_STALL, V_FLY, speed)
	if wet:
		lf = 0.0
	var vs_t := 0.0
	if th > 0.0:
		vs_t = 7.0
	elif th < 0.0:
		# the flare: the faster it's coming down, the higher it starts levelling off
		vs_t = -6.0 if altitude > 3.0 + absf(minf(v.y, 0.0)) * 0.7 else -1.4
	if xf.origin.y > CEILING:
		vs_t = minf(vs_t, (CEILING - xf.origin.y) * 0.5)
	var lift := mass * lf * (9.8 + clampf(1.5 * (vs_t - v.y), -8.0, 8.0))
	if _grounded > 0 and th <= 0.0:
		lift = minf(lift, mass * 9.8 * lf * 0.85)   # it only leaves the ground if you ask it to
	state.apply_central_force(Vector3.UP * lift)
	var hf := Vector3(fwd.x, 0, fwd.z)
	if hf.length() > 0.1:
		var side := hf.normalized().cross(Vector3.UP)
		state.apply_central_force(-side * v.dot(side) * mass * 2.2 * air_k * lf)

	# --- attitude in the air: nose along the flight path, bank into turns, turn
	var auth := clampf(speed / 22.0, 0.15, 1.0) * air_k
	if auth > 0.0:
		var lw := b.inverse() * w
		var right := b.x
		var pitch_now := asin(clampf(fwd.y, -1.0, 1.0))
		var bank_now := -asin(clampf(right.y, -1.0, 1.0))
		var pitch_t := clampf(atan2(v.y, maxf(speed, 8.0)) + 0.05, -0.4, 0.45)
		if lf < 0.5:
			pitch_t = minf(pitch_t, -0.15)   # stalling: the nose drops
		var bank_t := st * 0.6
		var tq := Vector3(_inertia.x * (6.0 * (pitch_t - pitch_now) - 4.0 * lw.x),
			0.0,
			_inertia.z * (-6.0 * (bank_t - bank_now) - 4.0 * lw.z))
		state.apply_torque(b * tq * auth)
		var yaw_t := -st * 0.36
		state.apply_torque(Vector3(0, _inertia.y * 2.5 * (yaw_t - w.y), 0) * auth)

	# --- the sea: hitting it hurts, then she sinks
	if wet and not _was_wet:
		state.linear_velocity = v * 0.35
		state.angular_velocity = w * 0.4
	_was_wet = wet


# ---------------------------------------------------------------- every frame

func _physics_process(delta: float) -> void:
	super(delta)
	# how high (every few frames, on every peer): above the ground, or the sea
	_alt_tick += 1
	if _alt_tick % 4 == 0 and is_inside_tree():
		var aq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position - Vector3(0, 400.0, 0), 1)
		aq.exclude = _ray_exclude
		var ah := get_world_3d().direct_space_state.intersect_ray(aq)
		var ground_y := SEA_LEVEL if ah.is_empty() else maxf(float(ah["position"].y), SEA_LEVEL)
		altitude = maxf(0.0, global_position.y - ground_y)


func _process(delta: float) -> void:
	super(delta)
	if _steering_wheel != null:
		_steering_wheel.transform = _steering_base * Transform3D(Basis(Vector3.UP, -steer * 1.5), Vector3.ZERO)
	var spin := 6.0 + absf(throttle) * 30.0 + clampf(absf(speed), 0.0, 40.0) * 0.8
	if driver() == 0 and absf(speed) < 1.0:
		spin = maxf(0.0, spin - 6.0)
	_spin_p += spin * delta
	var blur := clampf((spin - 12.0) / 30.0, 0.0, 0.22)
	for i in _props.size():
		var h: Node3D = _props[i]
		h.rotation.z = _spin_p * (1.0 if i == 0 else -1.0)
		(_blur_mats[i] as StandardMaterial3D).albedo_color.a = blur
	if _beacon != null:
		_beacon.visible = fmod(Time.get_ticks_msec() * 0.001, 1.2) < 0.15


## (clients need this for the HUD too)
func snapshot() -> Array:
	var s := super()
	s.append(air_k)
	s.append(power)
	return s


func apply_snapshot(s: Array) -> void:
	super(s)
	if s.size() > 9:
		air_k = s[8]
		power = s[9]


func hud_info() -> Dictionary:
	var kts := absf(speed) * 1.944
	var flying := altitude > 1.5 or air_k > 0.5
	var keys: Array = [["W", "power / climb"], ["S", "descend / brake"], ["A/D", "turn"], ["E", "get out"]] if flying \
		else [["W", "power"], ["S", "brake"], ["A/D", "steer"], ["E", "get out"]]
	var stall := flying and kts < V_FLY * 1.944 * 0.85
	return {"enter": "fly", "keys": keys, "horn": "horn", "value": kts, "unit": "knots", "max": 110.0,
		"danger": stall or (flying and altitude < 8.0 and global_basis.y.y < 0.85),
		"extra": ("ALT %d ft" % int(altitude * 3.28)) + ("   STALL!" if stall else "")}
