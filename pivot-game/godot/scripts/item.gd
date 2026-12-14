## A deliverable item (couch, vase, boxes...).
## The host simulates its physics and damage; clients get snapshots and just follow them.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")

var world: Node
var item_id: int = 0
var item_name: String = "Thing"
var value: float = 100.0
var condition: float = 100.0
var fragility: float = 1.0
var half_extents: Vector3 = Vector3(0.3, 0.3, 0.3)
var heavy: bool = false
var junk: bool = false  # set dressing you can throw around; not paid, not counted
var spawn: Transform3D
var biggest_hit: float = 0.0
var last_holder: int = 0
var model: Node3D

# client-side interpolation targets
var net_pos: Vector3
var net_rot: Quaternion

var _prev_vel := Vector3.ZERO
var _last_hit := -10.0

const HIT_SPEED := 2.6


func setup(w: Node, id: int, nm: String, model_name: String, kg: float, worth: float, fragile: float, extents: Vector3) -> void:
	world = w
	item_id = id
	item_name = nm
	name = "Item%d" % id
	mass = kg
	value = worth
	fragility = fragile
	half_extents = extents
	heavy = kg >= 15.0
	contact_monitor = true
	max_contacts_reported = 6
	can_sleep = true
	continuous_cd = true
	linear_damp = 0.3
	angular_damp = 1.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.05
	physics_material_override = pm
	model = Art.model(model_name)
	add_child(model)
	add_to_group("items")


func setup_network_role(is_host: bool) -> void:
	if not is_host:
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		contact_monitor = false
	net_pos = global_position
	net_rot = global_basis.get_rotation_quaternion()


func is_broken() -> bool:
	return condition <= 0.0


func grab_label() -> String:
	if heavy:
		return "%s  (heavy: needs a friend)" % item_name
	return item_name


## Lift capacity of one player for this item. Two players are needed for heavy items,
## but a lone player (solo mode) gets enough strength to manage it slowly.
func lift_per_player(players: int) -> float:
	var w := mass * 9.8
	if players <= 1:
		return w + maxf(w * 0.25, 90.0)
	return w * maxf(0.6, 1.2 / float(players)) + 40.0


func apply_hold(holder_vel: Vector3, local_point: Vector3, target: Vector3, players: int) -> float:
	var gp := to_global(local_point)
	var err := target - gp
	var r := gp - global_position
	var point_vel := linear_velocity + angular_velocity.cross(r)
	var rel := point_vel - holder_vel
	var m := mass
	var k := 30.0 * m + 60.0
	var c := 1.6 * sqrt(k * m)
	var f := err * k - rel * c
	var horiz := Vector3(f.x, 0.0, f.z).limit_length(mass * 9.8 * 1.4 + 60.0)
	var lift := lift_per_player(players)
	var vert := clampf(f.y, -lift, lift)
	apply_force(horiz + Vector3(0, vert, 0), r)
	# calm down wild spinning a little while held
	apply_torque(-angular_velocity * m * 0.4)
	return err.length()


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	var v := linear_velocity
	# safety: depenetration glitches (item squeezed by a player) must not launch it into orbit
	if v.length() > 18.0:
		v = v.limit_length(18.0)
		linear_velocity = v
	# damage comes from losing speed in an impact, not from being shoved from rest
	var dv := minf((v - _prev_vel).length(), _prev_vel.length() * 1.6)
	_prev_vel = v
	if world == null or not world.is_playing() or world.time < 1.5:
		return
	if global_position.y < -8.0:
		_fell()
		return
	if dv > HIT_SPEED and world.time - _last_hit > 0.25:
		# a shove from a walking mover is not an impact
		var hit_world := false
		for b in get_colliding_bodies():
			if b.is_in_group("players"):
				hit_world = false
				break
			hit_world = true
		if hit_world:
			_last_hit = world.time
			var dmg := minf(45.0, (dv - HIT_SPEED) * 5.0 * fragility)
			condition = maxf(0.0, condition - dmg)
			biggest_hit = maxf(biggest_hit, dv)
			world.on_item_hit(self, dmg, dv)


func _fell() -> void:
	global_transform = spawn
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	if junk:
		return
	condition = maxf(0.0, condition - 30.0)
	world.on_item_lost(self)


func _process(delta: float) -> void:
	if multiplayer.is_server():
		return
	var k := minf(1.0, delta * 18.0)
	global_position = global_position.lerp(net_pos, k)
	var q := global_basis.get_rotation_quaternion().slerp(net_rot, k)
	global_basis = Basis(q)
