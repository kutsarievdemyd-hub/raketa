## Physics NPCs simulated by the host: the cat, Karen from 4B and the banana.
## Clients receive their position in snapshots and just follow.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Pet = preload("res://scripts/pet.gd")

var world: Node
var kind: String = "cat"
var home: Vector3
var area_min: Vector3
var area_max: Vector3
var door: Vector3
var model: Node3D

var net_pos: Vector3
var net_rot: Quaternion

var shouted_at: int = 0
var leaving: bool = false
var gone: bool = false
var _target: Vector3
var _retarget := 0.0
var _talk_cd := 3.0
var _slip_cd := 0.0
var _face := Vector3.FORWARD
var _went := 0.0       # metres walked
var _was := Vector3.INF
var _cross := 0.0      # seconds Karen still shakes her fist
var _tag: Label3D  # "Karen (4B)": hidden while her speech bubble is up



func setup(w: Node, k: String, pos: Vector3) -> void:
	world = w
	kind = k
	home = pos
	position = pos
	_target = pos
	name = "Npc_" + k
	can_sleep = false
	var pm := PhysicsMaterial.new()
	pm.friction = 0.3
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	match kind:
		"karen":
			mass = 90.0
			lock_rotation = true
			var cap := CapsuleShape3D.new()
			cap.radius = 0.42
			cap.height = 1.6
			cs.shape = cap
			cs.position = Vector3(0, 0.8, 0)
			model = Folk.make("karen")
			_tag = Art.label(self, Vector3(0, 2.1, 0), "Karen (4B)", 36, Color("#FFB3E1"))
			_tag.no_depth_test = false
		"cat":
			mass = 4.0
			lock_rotation = true
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.34, 0.45, 0.8)
			cs.shape = sh
			cs.position = Vector3(0, 0.22, 0)
			model = Pet.make("cat_grey")
		"banana":
			mass = 0.2
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.28, 0.08, 0.08)
			cs.shape = bs
			cs.position = Vector3(0, 0.04, 0)
			model = Art.folded("banana")
			var area := Area3D.new()
			area.collision_mask = 1 | 8
			var acs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = 0.32
			acs.shape = sp
			area.add_child(acs)
			add_child(area)
			area.body_entered.connect(_on_banana_touched)
	add_child(cs)
	add_child(model)
	Art.indoors(model)
	add_to_group("npcs")


func setup_network_role(is_host: bool) -> void:
	if not is_host:
		Art.follow(self)
	else:
		Art.smooth(self)
	net_pos = global_position
	net_rot = global_basis.get_rotation_quaternion()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_talk_cd -= delta
	_slip_cd = maxf(0.0, _slip_cd - delta)
	match kind:
		"karen":
			_karen(delta)
		"cat":
			_cat(delta)
	if global_position.y < -8.0:
		global_position = home
		reset_physics_interpolation()
		linear_velocity = Vector3.ZERO


func _walk_toward(target: Vector3, speed: float, strength: float) -> void:
	var to := target - global_position
	to.y = 0.0
	var desired := to.limit_length(1.0) * speed
	var hv := Vector3(linear_velocity.x, 0, linear_velocity.z)
	apply_central_force((desired - hv) * mass * strength)
	if to.length() > 0.25:
		_face = _face.lerp(to.normalized(), 0.1).normalized()
	global_basis = Basis.looking_at(_face, Vector3.UP)


func _karen(_delta: float) -> void:
	if gone:
		return
	if leaving:
		_walk_toward(door, 1.6, 6.0)
		if Vector2(global_position.x - door.x, global_position.z - door.z).length() < 0.4:
			gone = true
			global_position = Vector3(door.x, -20.0, door.z)
			freeze = true
			world.npc_say(self, "")
		return
	_walk_toward(home, 1.2, 3.0)
	# she always stares at the nearest mover
	var nearest = null
	for p in world.players.values():
		if p.global_position.distance_to(global_position) < 5.0 and (nearest == null or p.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position)):
			nearest = p
	if nearest != null:
		var to: Vector3 = nearest.global_position - global_position
		to.y = 0.0
		if to.length() > 0.2:
			_face = _face.lerp(to.normalized(), 0.15).normalized()
			global_basis = Basis.looking_at(_face, Vector3.UP)
	if _talk_cd <= 0.0 and world.is_playing():
		for p in world.players.values():
			if p.global_position.distance_to(global_position) < 3.2:
				world.npc_say(self, "karen")
				_talk_cd = 7.0
				break


## A player shouted nearby. Three shouts and she storms off to "get the manager".
func on_shouted() -> void:
	if kind != "karen" or leaving or gone:
		return
	shouted_at += 1
	_cross = 2.5
	world.npc_say(self, "karen_shouted", "", mini(shouted_at - 1, 2))
	_talk_cd = 4.0
	if shouted_at >= 3:
		leaving = true
		world.on_karen_left()


func _cat(delta: float) -> void:
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = randf_range(1.5, 4.0)
		_target = Vector3(randf_range(area_min.x, area_max.x), global_position.y, randf_range(area_min.z, area_max.z))
		# sometimes the cat decides to sit right in front of a player
		if randf() < 0.3 and not world.players.is_empty():
			var p = world.players.values().pick_random()
			if p.global_position.y < 1.0:
				_target = p.global_position + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	_walk_toward(_target, 2.0, 6.0)
	if _talk_cd <= 0.0 and world.is_playing():
		_talk_cd = randf_range(8.0, 15.0)
		world.npc_say(self, "cat", "meow")


func _on_banana_touched(body: Node) -> void:
	if not multiplayer.is_server() or _slip_cd > 0.0:
		return
	if body.is_in_group("players") and not body.stunned:
		_slip_cd = 1.2
		world.on_slip(body)
		apply_central_impulse(Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)).normalized() * 0.4)


func _process(delta: float) -> void:
	if _tag != null and world != null and world.voice != null:
		_tag.visible = not world.voice.is_talking(self)
	if not multiplayer.is_server():
		var k := minf(1.0, delta * 15.0)
		global_position = global_position.lerp(net_pos, k)
		global_basis = Basis(global_basis.get_rotation_quaternion().slerp(net_rot, k))
	if kind == "banana" or model == null:
		return
	# their feet go with the ground they cover
	var at := Art.shown(self).origin
	var step := Vector2(at.x - _was.x, at.z - _was.z).length() if _was != Vector3.INF else 0.0
	_was = at
	if step > 2.0:
		step = 0.0
	_went += step
	_pace = lerpf(_pace, step / maxf(delta, 0.001), 1.0 - exp(-delta * 8.0))
	var near: Node3D = null
	for p in world.players.values():
		if p.global_position.distance_to(at) < 6.0 and (near == null or p.global_position.distance_to(at) < near.global_position.distance_to(at)):
			near = p
	model.watching = near
	if kind == "cat":
		if _pace > 0.15:
			model.walk(_went, _pace)
		else:
			model.act("sit" if fmod(Net.now(), 17.0) > 4.0 else "stand")
		model.step(delta)
		return
	_cross -= delta
	if _pace > 0.25:
		model.walk("march", _went)
	elif _cross > 0.0 or (near != null and world.voice != null and world.voice.is_talking(self)):
		model.act("fist" if fmod(Net.now(), 1.1) < 0.7 else "akimbo")
	else:
		model.act("cross" if near != null else "stand")

var _pace := 0.0
