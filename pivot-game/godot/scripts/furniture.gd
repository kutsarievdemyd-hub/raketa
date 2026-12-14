## Something to deliver. Takes damage when it hits the world hard enough.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")

var game: Node
var item_name: String = "Thing"
var value: float = 100.0
var condition: float = 100.0
var fragility: float = 1.0
var half_extents: Vector3 = Vector3(0.5, 0.5, 0.5)
var lift_per_player: float = 40.0
var hold_force: float = 110.0
var holders: Array = []
var spawn: Transform3D
var biggest_hit: float = 0.0
var hits: int = 0

var _prev_vel := Vector3.ZERO
var _last_hit := -10.0

const HIT_SPEED := 2.4


func setup(g: Node, nm: String, kg: float, worth: float, fragile: float) -> void:
	game = g
	item_name = nm
	mass = kg
	value = worth
	fragility = fragile
	lift_per_player = 0.62 * kg * 9.8
	hold_force = 14.0 * kg
	contact_monitor = true
	max_contacts_reported = 8
	can_sleep = false
	continuous_cd = true
	linear_damp = 0.25
	angular_damp = 1.2
	var pm := PhysicsMaterial.new()
	pm.friction = 0.7
	physics_material_override = pm
	add_to_group("furniture")


## Grab points snap to the item's bounding box (good enough for boxy furniture).
func closest_point(world: Vector3) -> Vector3:
	var l := to_local(world)
	l = l.clamp(-half_extents, half_extents)
	return to_global(l)


func is_broken() -> bool:
	return condition <= 0.0


func _physics_process(_delta: float) -> void:
	var v := linear_velocity
	var dv := (v - _prev_vel).length()
	_prev_vel = v
	if not game.is_playing() or game.time < 1.0:
		return
	if global_position.y < -6.0:
		respawn_penalty()
		return
	if dv > HIT_SPEED and game.time - _last_hit > 0.25:
		var hit_world := false
		for b in get_colliding_bodies():
			if not b.is_in_group("movers"):
				hit_world = true
		if hit_world:
			_last_hit = game.time
			var dmg := (dv - HIT_SPEED) * 6.0 * fragility
			condition = maxf(0.0, condition - dmg)
			biggest_hit = maxf(biggest_hit, dv)
			hits += 1
			game.on_furniture_hit(self, dmg, dv)


func respawn_penalty() -> void:
	for h in holders.duplicate():
		h.release()
	global_transform = spawn
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	condition = maxf(0.0, condition - 30.0)
	game.on_furniture_lost(self)
