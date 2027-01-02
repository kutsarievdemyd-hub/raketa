## Something that flies, standing about: asleep on its wheels until somebody takes it, or something
## hits it. Breaks and burns like a parked car (car_body.gd), only there's more of it.
extends "res://scripts/car_body.gd"

const Planes = preload("res://scripts/planes.gd")

var tough := 1.0


func setup(m: Node3D, k: String) -> void:
	model = m
	kind = k
	add_child(m)
	var spec: Dictionary = Planes.KINDS[k]
	tough = spec["tough"]
	mass = spec["mass"]
	collision_layer = 1
	collision_mask = 1 | 2 | 16
	can_sleep = true
	angular_damp = 0.8
	linear_damp = 0.5
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = spec["com"]
	inertia = Planes.inertia(k)
	if spec["way"] == "ship":
		gravity_scale = 0.0       # (it hangs there on its gas, tied to its mast by the nose)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.7
	pm.bounce = 0.05
	physics_material_override = pm
	set_meta("legs", true)
	Planes.shapes(self, k)
	contact_monitor = true
	max_contacts_reported = 8
	add_to_group("cars")
	add_to_group("planes")
	sleeping_state_changed.connect(func() -> void:
		if not sleeping:
			set_physics_process(true))


## (nobody ever put a car alarm in a balloon)
func hit(at: Vector3, dv_vec: Vector3, dv: float, seed := -1, _deep := -1.0, _wide := 0.0) -> void:
	super(at, dv_vec, dv, seed)
	alarm = 0.0
	if dv > 13.0 * sqrt(tough) and no >= 0 and not burnt and is_inside_tree():
		# fallen out of the sky: it doesn't take its time about it
		var w = get_tree().get_first_node_in_group("world")
		if w != null and w.get("boom") != null and w.multiplayer.is_server():
			w.boom.light("s%d" % no, 3, 0.12)
	if gravity_scale == 0.0 and (damage > 14.0 or burnt):
		gravity_scale = 0.3       # (the gas is going)


## What was knocked off it by now, for whoever takes it from here.
func in_pieces() -> bool:
	return model != null and model.pieces
