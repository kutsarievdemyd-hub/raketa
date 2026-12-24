## A car that's a real physics body: parked cars (asleep until something hits them) and
## traffic cars after a crash. A knock folds the panels right where it landed, whatever's near
## comes loose, lamps and glass go, and the alarm goes off; enough of them and it burns, and
## then... (boom.gd). Every peer simulates these for itself (they're scenery: the score only
## counts that a car got wrecked); when one catches fire, the host decides.
extends RigidBody3D

const Cars = preload("res://scripts/cars.gd")
const Fx = preload("res://scripts/fx.gd")
const Art = preload("res://scripts/art.gd")
const Crash = preload("res://scripts/crash.gd")

var model: Node3D              # a CarModel
var kind := "car"
var no := -1                   # its number in the street (street.gd)
var hits := 0
var damage := 0.0
var alarm := 0.0
var burnt := false
var _beep := 0.0
var _hi := false
var _prev_vel := Vector3.ZERO
var _contact := Vector3.INF
var _contact_frame := -10
var _cd := 0.0
var _counted := false


func setup(m: Node3D, k: String) -> void:
	model = m
	kind = k
	add_child(m)
	mass = Cars.spec(k)["mass"]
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
		if absf(n.y) > 0.8 and global_basis.y.y > 0.7:
			continue
		_contact = state.get_contact_local_position(i)
		_contact_frame = Engine.get_physics_frames()


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "car_body tick", 6.0)


func _do_physics_process(delta: float) -> void:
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
		var deep := clampf((dv - 1.4) * 0.05, 0.04, 0.6)
		hit(_contact, dv_vec, dv, -1, deep)
		# (that's how far in the metal went, so that's how much closer to it it is now)
		var to := -Vector3(dv_vec.x, 0, dv_vec.z)
		if to.length() > dv * 0.7:
			global_position += to.normalized() * deep * 0.75
	if no >= 0 and linear_velocity.length() > 2.5 and Cars.KINDS.has(kind):
		var w = get_tree().get_first_node_in_group("world")
		if w != null and w.multiplayer.is_server():
			Crash.sweep(w, self, delta)
	if alarm > 0.0:
		alarm -= delta
		_beep -= delta
		if _beep <= 0.0:
			_beep = 0.4
			_hi = not _hi
			model.lights(false, false, 3 if alarm > 0.4 else 0)
			var sfx = _sfx()
			if sfx != null:
				sfx.play_at("honk", global_position + Vector3(0, 1, 0), -9.0, 1.26 if _hi else 1.0)


## Sent off by something the host worked out (a crash in the traffic, a blast): that itself isn't
## another crash.
func shove(vel: Vector3, spin: Vector3) -> void:
	sleeping = false
	linear_velocity = vel
	angular_velocity = spin
	_prev_vel = vel
	_cd = 0.3


## Something hit this car at `at` (world) and changed its velocity by `dv_vec`. `deep`: how far in the metal
## goes, `wide`: how far that thing reached to either side.
func hit(at: Vector3, dv_vec: Vector3, dv: float, seed := -1, deep := -1.0, wide := 0.0) -> void:
	if model == null or not is_inside_tree():
		return
	hits += 1
	damage += dv
	if dv > 2.5:
		add_to_group("cars_moved")  # traffic now looks out for it
	if seed < 0:
		seed = randi()
	if deep < 0.0:
		deep = clampf((dv - 1.4) * 0.05, 0.04, 0.6)
	var way := (global_basis.inverse() * dv_vec).normalized()
	# (it buckles unevenly: to be that short all over, it's hit that much harder)
	var did: Dictionary = model.knock(self, to_local(at), way * clampf(deep * 1.25, 0.04, 0.72), dv, seed, linear_velocity, wide)
	Crash.fold(self, to_local(at), way, deep * 0.9)
	var parent := get_parent()
	var sfx = _sfx()
	if sfx != null:
		sfx.play_at("crunch", at, clampf(-10.0 + dv * 1.6, -10.0, 4.0), randf_range(0.8, 1.05))
		if int(did["glass"]) >= 2:
			sfx.play_at("shatter", global_position + Vector3(0, 1.0, 0), -2.0, randf_range(1.05, 1.25))
	Fx.dust(parent, at, 0.8 + dv * 0.1, Color(0.8, 0.8, 0.8))
	if dv > 3.0 and not burnt:
		alarm = 7.0
	var w = get_tree().get_first_node_in_group("world")
	if w == null:
		return
	if not _counted and damage > 5.0:
		_counted = true
		if w.has_method("on_city_damage"):
			w.on_city_damage("cars")
		if w.has_method("on_car_wrecked"):
			w.on_car_wrecked(self)
	if no >= 0 and w.get("boom") != null:
		w.boom.hurt("s%d" % no, damage)


## It burnt out (or was one when we came).
func burn_out(late := false, seed := 0) -> void:
	burnt = true
	alarm = 0.0
	remove_from_group("parked_cars")
	model.burn_out(self, late, seed)


func _sfx():
	return get_tree().get_first_node_in_group("sfx")
