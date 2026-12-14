## A mover (player character). A physics capsule that walks, jumps and grabs furniture.
## Grabbing attaches a "hand spring" to one point of the item: each player can lift only
## part of a heavy item, so the couch needs two people, and pulling apart makes it spin.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")

const SPEED := 5.2
const ACCEL := 12.0
const JUMP_VEL := 5.5
const HAND_HEIGHT := 0.5
const ARM_LENGTH := 0.75
const GRIP_BREAK := 1.8

var game: Node
var controls
var player_name: String = "Mover"
var color: Color = Color.ORANGE
var spawn: Vector3 = Vector3.ZERO

var held = null  # the Furniture we are holding
var held_local: Vector3 = Vector3.ZERO
var face_dir: Vector3 = Vector3.FORWARD
var stun_left: float = 0.0
var jump_cool: float = 0.0
var grounded: bool = false

var _prev_grab := false
var _prev_jump := false
var _prev_shout := false
var _tilt := 0.0
var _visual: Node3D
var _arm: MeshInstance3D
var _ground_query: PhysicsShapeQueryParameters3D
var _grab_query: PhysicsShapeQueryParameters3D

const SHOUTS := [
	"PIVOT! PIVOT!", "To me! No, MY me!", "Lift with your legs!", "On three! ...THREE!",
	"Who's driving this thing?", "Smoke break?", "I'm a professional.", "LEFT! The OTHER left!",
]


func setup(g: Node, ctrl, nm: String, col: Color, pos: Vector3, face: Vector3) -> void:
	game = g
	controls = ctrl
	player_name = nm
	color = col
	spawn = pos
	position = pos
	face_dir = face
	mass = 2.0
	lock_rotation = true
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.0
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	add_child(cs)
	add_to_group("movers")
	_build_visual()

	var gs := SphereShape3D.new()
	gs.radius = 0.3
	_ground_query = PhysicsShapeQueryParameters3D.new()
	_ground_query.shape = gs
	var hs := SphereShape3D.new()
	hs.radius = 1.0
	_grab_query = PhysicsShapeQueryParameters3D.new()
	_grab_query.shape = hs


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	Art.mesh_capsule(_visual, Vector3.ZERO, 0.4, 1.8, color)
	# hi-vis vest stripe
	Art.mesh_box(_visual, Vector3(0, -0.05, 0), Vector3(0.84, 0.12, 0.84), Art.hex("#FFD23F"))
	# cap with a visor pointing forward (-Z)
	Art.mesh_cylinder(_visual, Vector3(0, 0.86, 0), 0.3, 0.36, 0.16, color.darkened(0.35))
	Art.mesh_box(_visual, Vector3(0, 0.8, -0.36), Vector3(0.4, 0.05, 0.25), color.darkened(0.35))
	# eyes
	Art.mesh_sphere(_visual, Vector3(-0.14, 0.5, -0.34), 0.07, Color.WHITE)
	Art.mesh_sphere(_visual, Vector3(0.14, 0.5, -0.34), 0.07, Color.WHITE)
	Art.mesh_sphere(_visual, Vector3(-0.14, 0.5, -0.4), 0.035, Color.BLACK)
	Art.mesh_sphere(_visual, Vector3(0.14, 0.5, -0.4), 0.035, Color.BLACK)
	# the "arm" stretched toward whatever we hold
	_arm = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_arm.mesh = bm
	_arm.material_override = Art.mat(color.lightened(0.2))
	_arm.top_level = true
	_arm.visible = false
	add_child(_arm)


func is_stunned() -> bool:
	return stun_left > 0.0


func _physics_process(delta: float) -> void:
	var can_play: bool = game.can_play()
	jump_cool = maxf(0.0, jump_cool - delta)
	stun_left = maxf(0.0, stun_left - delta)

	var mv: Vector2 = controls.move() if can_play else Vector2.ZERO
	var grab_now: bool = controls.grab_held() and can_play
	var jump_now: bool = controls.jump_held() and can_play
	var shout_now: bool = controls.shout_held() and can_play
	var grab_down := grab_now and not _prev_grab
	var jump_down := jump_now and not _prev_jump
	var shout_down := shout_now and not _prev_shout
	_prev_grab = grab_now
	_prev_jump = jump_now
	_prev_shout = shout_now

	grounded = _check_grounded()

	# --- walking (relative to the camera) ---
	var cam: Camera3D = game.camera
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var speed := SPEED * (0.75 if held != null else 1.0)
	var desired := (right * mv.x + fwd * mv.y) * speed
	if is_stunned():
		desired = Vector3.ZERO
	var v := linear_velocity
	var hv := Vector3(v.x, 0.0, v.z)
	var control := 1.0 if grounded else 0.35
	if is_stunned():
		control = 0.05
	var f := ((desired - hv) * ACCEL * mass * control).limit_length(70.0)
	apply_central_force(f)
	if desired.length() > 0.5 and held == null:
		face_dir = desired.normalized()

	if jump_down and grounded and jump_cool <= 0.0 and not is_stunned():
		linear_velocity.y = JUMP_VEL
		jump_cool = 0.3
		game.sfx.play("jump", -8.0, randf_range(0.9, 1.15))

	# --- grabbing ---
	if held != null and not is_instance_valid(held):
		held = null
	if grab_down and held == null and not is_stunned():
		_try_grab()
	elif held != null and not grab_now:
		release()
	if held != null:
		_hold()

	if shout_down:
		game.say(self, SHOUTS.pick_random(), color.lightened(0.5))

	if global_position.y < -6.0:
		respawn()

	_update_visual(delta)


func _check_grounded() -> bool:
	_ground_query.transform = Transform3D(Basis(), global_position + Vector3(0, -0.75, 0))
	_ground_query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(_ground_query, 1).size() > 0


func _try_grab() -> void:
	var hand := global_position + face_dir * 0.8 + Vector3(0, 0.1, 0)
	_grab_query.transform = Transform3D(Basis(), hand)
	_grab_query.exclude = [get_rid()]
	var hits := get_world_3d().direct_space_state.intersect_shape(_grab_query, 16)
	var best = null
	var best_point := Vector3.ZERO
	var best_d := INF
	for h in hits:
		var col = h["collider"]
		if col != null and col.is_in_group("furniture"):
			var p: Vector3 = col.closest_point(hand)
			var d := p.distance_to(hand)
			if d < best_d:
				best_d = d
				best = col
				best_point = p
	if best == null:
		return
	held = best
	held_local = best.to_local(best_point)
	best.holders.append(self)
	game.sfx.play("grab", -6.0)
	game.on_grab(self, best)


func release() -> void:
	if held != null and is_instance_valid(held):
		held.holders.erase(self)
	held = null
	_arm.visible = false


func break_grip(line: String) -> void:
	if held == null:
		return
	game.stats["grip_breaks"] += 1
	game.say(self, line, Color(1, 0.6, 0.5))
	release()


func _hold() -> void:
	var gp: Vector3 = held.to_global(held_local)
	var to_item := gp - global_position
	to_item.y = 0.0
	if to_item.length() > 0.05:
		face_dir = to_item.normalized()
	var hand := global_position + Vector3(0, HAND_HEIGHT, 0) + face_dir * ARM_LENGTH
	var err := hand - gp
	if err.length() > GRIP_BREAK:
		break_grip(["MY HANDS!", "It's slipping!", "Nope.", "I've lost it!"].pick_random())
		return
	var r: Vector3 = gp - held.global_position
	var point_vel: Vector3 = held.linear_velocity + held.angular_velocity.cross(r)
	var rel := point_vel - linear_velocity
	var m: float = held.mass
	var k := 40.0 * m + 40.0
	var c := 1.4 * sqrt(k * m)
	var f := err * k - rel * c
	var horiz := Vector3(f.x, 0.0, f.z).limit_length(held.hold_force)
	var vert := clampf(f.y, -held.lift_per_player, held.lift_per_player)
	held.apply_force(horiz + Vector3(0, vert, 0), r)
	# heavy things drag you back
	apply_central_force(-horiz * 0.4)
	_draw_arm(global_position + Vector3(0, HAND_HEIGHT, 0) + face_dir * 0.3, gp)


func _draw_arm(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var length := d.length()
	if length < 0.05:
		_arm.visible = false
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.FORWARD
	var b := Basis.looking_at(d, up) * Basis.from_scale(Vector3(0.12, 0.12, length))
	_arm.global_transform = Transform3D(b, from + d * 0.5)
	_arm.visible = true


func slip() -> void:
	if is_stunned():
		return
	release()
	stun_left = 1.3
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	apply_central_impulse(dir * 5.0 + Vector3.UP * 4.0)
	game.on_slip(self)


func sneeze() -> void:
	stun_left = maxf(stun_left, 0.4)
	if held != null:
		break_grip("ACHOO!")
	else:
		game.say(self, "ACHOO!", Color(0.8, 1, 0.8))


func respawn() -> void:
	release()
	global_position = spawn
	linear_velocity = Vector3.ZERO
	game.say(self, "I'm back. Don't ask.", color.lightened(0.5))


func _update_visual(delta: float) -> void:
	var target_tilt := 1.35 if is_stunned() else 0.0
	_tilt = lerpf(_tilt, target_tilt, minf(1.0, delta * 10.0))
	var fd := face_dir
	fd.y = 0.0
	if fd.length() < 0.01:
		fd = Vector3.FORWARD
	_visual.basis = Basis.looking_at(fd.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -_tilt)
	# a little waddle when walking
	var hv := Vector3(linear_velocity.x, 0, linear_velocity.z).length()
	_visual.position.y = absf(sin(Time.get_ticks_msec() * 0.015)) * 0.06 * clampf(hv / SPEED, 0.0, 1.0)
