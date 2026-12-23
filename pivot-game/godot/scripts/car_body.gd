## A car that's a real physics body: parked cars (asleep until something hits them) and
## traffic cars after a crash. A hard hit dents it right where it landed, knocks the bumper
## or a mirror off, breaks lights and glass and sets the alarm off. Every peer simulates
## these for itself (they're scenery: the score only counts that a car got wrecked).
extends RigidBody3D

const Cars = preload("res://scripts/cars.gd")
const Crumple = preload("res://scripts/crumple.gd")
const Fx = preload("res://scripts/fx.gd")
const Art = preload("res://scripts/art.gd")

var model: Node3D
var kind := "car"
var hits := 0
var damage := 0.0
var alarm := 0.0
var _beep := 0.0
var _hi := false
var _prev_vel := Vector3.ZERO
var _contact := Vector3.INF
var _contact_frame := -10
var _cd := 0.0
var _steam := false
var _counted := false


func setup(m: Node3D, k: String) -> void:
	model = m
	kind = k
	add_child(m)
	var spec: Dictionary = Cars.KINDS.get(k, Cars.KINDS["car"])
	mass = spec["mass"]
	collision_layer = 1
	collision_mask = 1 | 2 | 16
	can_sleep = true
	angular_damp = 0.6
	linear_damp = 0.4  # tyres and brakes: a shoved car doesn't roll away forever
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.45, 0)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.08
	physics_material_override = pm
	Cars.shapes(self, k)
	contact_monitor = true
	max_contacts_reported = 8  # the ground takes four of them
	add_to_group("cars")
	# asleep (most of the time, for most cars) it costs nothing: no per-frame script
	sleeping_state_changed.connect(func() -> void:
		if not sleeping:
			set_physics_process(true))


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# remember where the last real (not ground) contact was: that's where the dent goes
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)
		if absf(n.y) > 0.8:
			continue
		_contact = state.get_contact_local_position(i)
		_contact_frame = Engine.get_physics_frames()


func _physics_process(delta: float) -> void:
	if sleeping and alarm <= 0.0:
		set_physics_process(false)
		_prev_vel = Vector3.ZERO
		return
	_cd -= delta
	var dv_vec := linear_velocity - _prev_vel
	_prev_vel = linear_velocity
	var dv := dv_vec.length()
	if dv > 1.8 and _cd <= 0.0 and Engine.get_physics_frames() - _contact_frame <= 3 and _contact != Vector3.INF:
		_cd = 0.3
		hit(_contact, dv_vec, dv)
	if alarm > 0.0:
		alarm -= delta
		_beep -= delta
		if _beep <= 0.0:
			_beep = 0.4
			_hi = not _hi
			var sfx = _sfx()
			if sfx != null:
				sfx.play_at("honk", global_position + Vector3(0, 1, 0), -9.0, 1.26 if _hi else 1.0)


## The city draws a car as one mesh (Cars.proxy) till something knocks it: then the real
## model goes in, whose panels dent and whose bits come off one by one.
func full_model() -> void:
	if model == null or not model.has_meta("proxy"):
		return
	var full := Cars.model(kind, model.get_meta("color", Color.WHITE))
	full.transform = model.transform
	var was := model.get_node("Far") as GeometryInstance3D
	for g in full.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = was.visibility_range_end
		g.visibility_range_end_margin = was.visibility_range_end_margin
	remove_child(model)
	model.free()
	add_child(full)
	model = full


## Something hit this car at `at` (world) and changed its velocity by `dv_vec`.
func hit(at: Vector3, dv_vec: Vector3, dv: float) -> void:
	if model == null or not is_inside_tree():
		return
	full_model()
	hits += 1
	damage += dv
	if dv > 2.5:
		add_to_group("cars_moved")  # traffic now looks out for it
	var local := to_local(at)
	var push_dir := (global_basis.inverse() * dv_vec).normalized()
	var depth := clampf((dv - 1.4) * 0.07, 0.04, 0.42)
	var radius := clampf(0.6 + dv * 0.09, 0.7, 1.5)
	# pull the hit point onto the body's surface a bit, so the dent is in the panel
	Crumple.dent(model, self, local, push_dir * depth, radius, ["Wheel"])
	var parent := get_parent()
	var spec: Dictionary = Cars.KINDS.get(kind, Cars.KINDS["car"])
	var half_l: float = spec["l"] * 0.5
	# bits come off near the hit
	if dv > 3.0:
		for part_name in ["BumperF", "BumperR", "MirrorL", "MirrorR"]:
			var part: Node3D = model.find_child(part_name, true, false)
			if part == null or part.has_meta("detached"):
				continue
			var pl := to_local(part.global_position)
			if pl.distance_to(local) < radius * 0.9 + 0.3 and (dv > 5.0 or randf() < 0.5):
				var away := global_basis * Vector3(signf(pl.x) * 0.5, 0.6, signf(pl.z))
				Crumple.detach(part, parent, linear_velocity + away * randf_range(1.5, 3.5) - dv_vec * 0.3, 8.0 if part_name.begins_with("Bumper") else 1.5)
		# lights break
		for light in ["HeadlightL", "HeadlightR", "TailLightL", "TailLightR"]:
			var l: MeshInstance3D = model.find_child(light, true, false) as MeshInstance3D
			if l != null and not l.has_meta("broken") and to_local(l.global_position).distance_to(local) < radius:
				l.set_meta("broken", true)
				l.material_override = Art.flat(Color("#3A3D44"), 0.3)
				Fx.shards(parent, l.global_position, [Color("#FFF7D6") if light.begins_with("Head") else Color("#E63946"), Color("#FFFFFF")], 6, 0.04, 2.5)
	# glass: a big hit, or a hit up high
	var glass: MeshInstance3D = model.find_child("Cabin", true, false) as MeshInstance3D
	if glass != null and dv > 2.0:
		Cars.crack_glass(glass, self, local, dv, randi())
	if dv > 7.0 or (dv > 3.5 and local.y > float(spec["body"]) - 0.1):
		if glass != null and not glass.has_meta("smashed"):
			Crumple.smash_glass(glass, parent, global_position + Vector3(0, 1.2, 0))
			var s = _sfx()
			if s != null:
				s.play_at("shatter", global_position + Vector3(0, 1.0, 0), -2.0, 1.15)
	var sfx = _sfx()
	if sfx != null:
		sfx.play_at("crunch", at, clampf(-10.0 + dv * 1.6, -10.0, 4.0), randf_range(0.8, 1.05))
	Fx.dust(parent, at, 0.8 + dv * 0.1, Color(0.8, 0.8, 0.8))
	if dv > 3.0:
		alarm = 7.0
	if damage > 9.0 and not _steam:
		_steam = true
		Fx.steam(self, Vector3(0, 0.95, -half_l + 0.6))
	if not _counted and damage > 5.0:
		_counted = true
		var w = get_tree().get_first_node_in_group("world")
		if w != null:
			if w.has_method("on_city_damage"):
				w.on_city_damage("cars")
			if w.has_method("on_car_wrecked"):
				w.on_car_wrecked(self)


func _sfx():
	return get_tree().get_first_node_in_group("sfx")
