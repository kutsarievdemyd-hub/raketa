## A mover. First-person for its owner; a wobbly bean with floating mitten hands for everyone else.
## The owner moves it locally and reports its state; the host uses that state to push held items.
extends CharacterBody3D

const Art = preload("res://scripts/art.gd")

const WALK := 4.3
const SPRINT := 6.6
const ACCEL := 11.0
const AIR_ACCEL := 3.0
const GRAVITY := 14.0
const JUMP := 5.2
const EYE := 1.38
const REACH := 3.3

var world: Node
var peer_id: int = 1
var pname: String = "Mover"
var color: Color = Color.ORANGE
var voice_pitch: float = 1.0
var is_local: bool = false

# --- state shared over the network ---
var yaw: float = 0.0
var pitch: float = 0.0
var grab_item: int = -1
var grab_local: Vector3 = Vector3.ZERO
var grab_target: Vector3 = Vector3.ZERO
var stunned: bool = false

# --- local-only ---
var hold_dist: float = 2.0
var stun_left: float = 0.0
var shake: float = 0.0
var camera: Camera3D
var head: Node3D
var _bob := 0.0
var _step_dist := 0.0
var _was_on_floor := true
var _roll := 0.0
var _coyote := 0.0
var _hover_item = null
var test_strap := false
var _prev_grab := false
var _shape: CollisionShape3D
var seat: int = -1
var test_interact := false
var test_drive := Vector3.ZERO  # throttle, steer, handbrake (tests)

# --- automated test input (used only by autotest.gd) ---
var test_move := Vector2.ZERO
var test_grab := false
var test_jump := false
var test_throw := false
var test_look_at = null  # Vector3 or null

# --- remote interpolation ---
var net_pos: Vector3
var net_yaw: float = 0.0
var est_velocity: Vector3 = Vector3.ZERO
var _last_pos: Vector3

# --- visuals ---
var model: Node3D
var _pupils: Array = []
var _hands: Array = []
var _arms: Array = []
var _hand_pos: Array = [Vector3.ZERO, Vector3.ZERO]
var _nameplate: Label3D
var _wobble := 0.0
var _tilt := 0.0


func setup(w: Node, id: int, nm: String, col: Color, pos: Vector3, face_yaw: float) -> void:
	world = w
	peer_id = id
	pname = nm
	color = col
	name = str(id)
	position = pos
	yaw = face_yaw
	net_pos = pos
	net_yaw = face_yaw
	_last_pos = pos
	voice_pitch = 0.85 + float(id % 7) * 0.07
	is_local = id == w.multiplayer.get_unique_id()
	set_multiplayer_authority(id)
	add_to_group("players")
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50)
	platform_floor_layers = 0  # riding the truck is handled by hand (works the same on clients)
	collision_layer = 8
	collision_mask = 1 | 4 | 8

	var cs := CollisionShape3D.new()
	_shape = cs
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.55
	cs.shape = cap
	cs.position = Vector3(0, 0.775, 0)
	add_child(cs)

	model = Art.model("mover")
	add_child(model)
	Art.recolor(model, "Body", color)
	for n in ["PupilL", "PupilR"]:
		var p := model.find_child(n, true, false)
		if p != null:
			_pupils.append({"node": p, "rest": p.position})

	for i in 2:
		var h := Art.model("hand")
		h.top_level = true
		add_child(h)
		_hands.append(h)
		var arm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.06
		cm.height = 1.0
		cm.radial_segments = 10
		arm.mesh = cm
		arm.material_override = Art.flat(color.lightened(0.1), 0.6)
		arm.top_level = true
		add_child(arm)
		_arms.append(arm)

	head = Node3D.new()
	head.position = Vector3(0, EYE, 0)
	add_child(head)

	if is_local:
		camera = Camera3D.new()
		camera.fov = 78.0
		camera.near = 0.05
		head.add_child(camera)
		camera.current = true
		# don't see the inside of your own head
		Art.set_shadows(model, true)
		for gi in model.find_children("*", "GeometryInstance3D", true, false):
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for arm in _arms:
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_nameplate = Art.label(self, Vector3(0, 2.0, 0), pname, 40, color.lightened(0.4))
		_nameplate.no_depth_test = true
		_nameplate.fixed_size = false


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not world.mouse_captured():
		return
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * Net.mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * Net.mouse_sensitivity, deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("pull"):
		hold_dist = clampf(hold_dist + 0.2, 1.1, REACH)
	elif event.is_action_pressed("push"):
		hold_dist = clampf(hold_dist - 0.2, 1.1, REACH)


func _physics_process(delta: float) -> void:
	seat = world.truck.seat_of(peer_id) if world.truck != null else -1
	_shape.disabled = seat >= 0
	_sync_held_exception()
	if is_local:
		_local_physics(delta)
	else:
		_remote_physics(delta)


## The item you hold does not collide with your own body (so you don't get stuck
## under the couch you're lifting), but it still hits walls and other movers.
var _excepted = null

func _sync_held_exception() -> void:
	var it = world.item_by_id(grab_item) if grab_item >= 0 else null
	if it == _excepted:
		return
	if _excepted != null and is_instance_valid(_excepted):
		remove_collision_exception_with(_excepted)
	_excepted = it
	if it != null:
		add_collision_exception_with(it)


func _local_physics(delta: float) -> void:
	var can_act: bool = world.mouse_captured() and world.can_move()
	stun_left = maxf(0.0, stun_left - delta)
	stunned = stun_left > 0.0

	# gamepad look
	var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(rx) > 0.15 or absf(ry) > 0.15:
		yaw -= rx * delta * 3.0
		pitch = clampf(pitch - ry * delta * 2.4, deg_to_rad(-85), deg_to_rad(85))

	if world.test_mode and test_look_at != null:
		var d: Vector3 = test_look_at - head.global_position
		yaw = atan2(-d.x, -d.z)
		pitch = atan2(d.y, Vector2(d.x, d.z).length())

	var truck = world.truck
	var interact_pressed: bool = test_interact if world.test_mode else Input.is_action_just_pressed("interact")
	test_interact = false
	if interact_pressed and can_act:
		world.request_interact()

	# sitting in the truck: steer it instead of walking
	if seat >= 0 and truck != null:
		yaw += _yaw_of(truck.frame_delta.basis)
		var st: Transform3D = truck.seat_transform(seat)
		global_position = st.origin - Vector3(0, EYE, 0)
		velocity = Vector3.ZERO
		if grab_item >= 0:
			release(false)
		if seat == 0:
			var th := 0.0
			var sr := 0.0
			var hb := false
			if world.test_mode:
				th = test_drive.x
				sr = test_drive.y
				hb = test_drive.z > 0.5
			elif can_act:
				th = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
				sr = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
				hb = Input.is_action_pressed("jump")
			world.send_drive(th, sr, hb)
		if can_act and Input.is_action_just_pressed("honk"):
			world.request_honk()
		if can_act and Input.is_action_just_pressed("shout"):
			world.request_shout()
		if can_act and Input.is_action_just_pressed("hand_over"):
			world.request_hand_over()
		_hover_item = null
		world.send_player_state(self)
		return

	# standing in the back of a moving truck: ride along
	if truck != null and truck.local_cargo_point(global_position + Vector3(0, 0.3, 0)):
		global_position = truck.frame_delta * global_position
		yaw += _yaw_of(truck.frame_delta.basis)

	var input := Vector2.ZERO
	if can_act and not stunned:
		input = test_move if world.test_mode else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_yaw := Basis(Vector3.UP, yaw)
	var dir := basis_yaw * Vector3(input.x, 0, input.y)
	var speed := SPRINT if (Input.is_action_pressed("sprint") and can_act) else WALK
	if grab_item >= 0:
		var it = world.item_by_id(grab_item)
		if it != null and it.heavy:
			speed *= 0.6
	var target_vel := dir * speed
	var a := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, target_vel.x, a * speed * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, a * speed * delta)
	if is_on_floor():
		_coyote = 0.12
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta
	var jump_pressed := test_jump if world.test_mode else Input.is_action_just_pressed("jump")
	test_jump = false
	if can_act and not stunned and jump_pressed and _coyote > 0.0:
		velocity.y = JUMP
		_coyote = 0.0
		world.sfx.play("jump", -10.0, randf_range(0.9, 1.1))
	move_and_slide()
	_kick_props()
	_mind_the_sea(truck)

	# landing + footsteps
	if is_on_floor() and not _was_on_floor and velocity.y <= 0.0:
		world.sfx.play("land", -8.0)
		shake = maxf(shake, 0.05)
	_was_on_floor = is_on_floor()
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspeed > 0.5:
		_step_dist += hspeed * delta
		_bob += hspeed * delta * 2.2
		if _step_dist > 1.7:
			_step_dist = 0.0
			world.sfx.play("step", -14.0, randf_range(0.85, 1.15))

	# grabbing
	var grab_now: bool = test_grab if world.test_mode else Input.is_action_pressed("grab")
	var grab_down := grab_now and not _prev_grab
	_prev_grab = grab_now
	var throw_down: bool = test_throw if world.test_mode else Input.is_action_just_pressed("throw")
	test_throw = false
	_hover_item = null
	if can_act and not stunned:
		if grab_item < 0:
			var hit := _raycast()
			if not hit.is_empty() and hit["collider"].is_in_group("items"):
				_hover_item = hit["collider"]
				var strap_down: bool = test_strap if world.test_mode else Input.is_action_just_pressed("strap")
				test_strap = false
				if strap_down:
					world.request_strap(_hover_item.item_id)
				if grab_down:
					var it = hit["collider"]
					grab_item = it.item_id
					grab_local = it.to_local(hit["position"])
					hold_dist = clampf(head.global_position.distance_to(hit["position"]), 1.2, REACH)
					world.sfx.play("grab", -6.0)
		else:
			if not grab_now:
				release()
			elif throw_down:
				world.request_throw(grab_item, -camera.global_basis.z)
				world.sfx.play("whoosh", -4.0)
				release(false)
		if Input.is_action_just_pressed("shout"):
			world.request_shout()
		if Input.is_action_just_pressed("hand_over"):
			world.request_hand_over()
	elif grab_item >= 0 and stunned:
		release()

	if grab_item >= 0:
		grab_target = camera.global_position - camera.global_basis.z * hold_dist
	world.send_player_state(self)


const SEA_Y := -1.2
var _last_ground := Vector3.INF
var _boat_t := -100.0


## Remembers the last bit of dry land you stood on (not a boat, nothing that moves); if you
## end up in the sea, you splash, drop what you had and climb out there (or, fresh off the
## boat, back onto its deck).
func _mind_the_sea(truck) -> void:
	if is_on_floor() and global_position.y > -0.6:
		var aboard: bool = truck != null and truck.local_cargo_point(global_position + Vector3(0, 0.3, 0))
		if aboard and truck.kind == "ship":
			_boat_t = world.time
		elif not aboard:
			var solid := true
			for k in get_slide_collision_count():
				var col := get_slide_collision(k)
				if col.get_normal().y > 0.6 and not (col.get_collider() is StaticBody3D and not col.get_collider() is AnimatableBody3D):
					solid = false
			if solid:
				_last_ground = global_position
	if global_position.y > SEA_Y - 1.4:
		return
	world.report_splash(global_position + Vector3(0, 1.2, 0))
	if grab_item >= 0:
		release(false)
	var to := _last_ground
	if truck != null and truck.kind == "ship" and world.time - _boat_t < 20.0:
		to = truck.door_position(0) + Vector3(0, 0.5, 0)
	elif to == Vector3.INF:
		to = world.anchors["spawns"][0]
	global_position = to + Vector3(0, 0.2, 0)
	velocity = Vector3.ZERO
	shake = maxf(shake, 0.35)


static func _yaw_of(b: Basis) -> float:
	var f := b * Vector3.FORWARD
	return atan2(-f.x, -f.z)


func near_truck_prompt() -> String:
	var truck = world.truck
	if truck == null:
		return ""
	if seat == 0:
		return "drive"
	if seat == 1:
		return "passenger"
	if truck.flipped and global_position.distance_to(truck.global_position) < 6.0:
		return "flip"
	for i in truck.seats.size():
		if truck.seats[i] == 0 and truck.is_upright() and global_position.distance_to(truck.door_position(i)) < 2.6:
			return "enter_driver" if i == 0 else "enter_passenger"
	return ""


func _raycast() -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 4)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func hover_item():
	return _hover_item


func release(play_sound: bool = true) -> void:
	if grab_item >= 0 and play_sound and is_local:
		world.sfx.play("release", -8.0)
	grab_item = -1


## Called (via the world) when the host decides we lost our grip.
func force_release(line: String) -> void:
	if grab_item >= 0:
		release()
		if line != "":
			world.local_say(self, line)


var _kick_query: PhysicsShapeQueryParameters3D
var _kicked: Dictionary = {}

## Walking into street props (cones, trash cans, bikes...) shoves them. They're on their own
## physics layer so they never block you; we just nudge whatever we walk through.
func _kick_props() -> void:
	var hv := Vector3(velocity.x, 0, velocity.z)
	if hv.length() < 1.2:
		return
	if _kick_query == null:
		_kick_query = PhysicsShapeQueryParameters3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.45
		_kick_query.shape = sph
		_kick_query.collision_mask = 16
	_kick_query.transform = Transform3D(Basis(), global_position + Vector3(0, 0.5, 0) + hv.normalized() * 0.2)
	var now := Net.now()
	for hit in get_world_3d().direct_space_state.intersect_shape(_kick_query, 4):
		var b = hit["collider"]
		if not (b is RigidBody3D) or now - float(_kicked.get(b.get_instance_id(), -10.0)) < 0.4:
			continue
		_kicked[b.get_instance_id()] = now
		var m: float = minf(b.mass, 25.0)
		b.sleeping = false
		b.apply_impulse(hv.normalized() * hv.length() * m * 0.45 + Vector3.UP * m * 0.8, Vector3(0, 0.6, 0))
	if _kicked.size() > 64:
		_kicked.clear()


func slip() -> void:
	release()
	stun_left = 1.8
	stunned = true
	velocity = Vector3(randf_range(-2, 2), 4.5, randf_range(-2, 2))
	shake = 0.4
	world.sfx.play("slip", -2.0)


## Hit by something heavy: knocked back, dizzy for a moment.
func bonk(push: Vector3, seconds: float) -> void:
	release(false)
	stun_left = maxf(stun_left, seconds)
	stunned = true
	velocity = push + Vector3(0, 3.0, 0)
	shake = maxf(shake, 0.6)


func sneeze() -> void:
	stun_left = maxf(stun_left, 0.35)
	shake = maxf(shake, 0.3)
	release(false)


func _remote_physics(_delta: float) -> void:
	if is_local:
		return
	# remote players: follow the latest reported position
	var prev := global_position
	if global_position.distance_to(net_pos) > 3.0:
		global_position = net_pos  # teleported (respawn, left the truck): jump, do not sweep through things
		prev = net_pos
	else:
		global_position = global_position.lerp(net_pos, 0.35)
	est_velocity = (global_position - prev) * Engine.physics_ticks_per_second
	yaw = lerp_angle(yaw, net_yaw, 0.35)


func local_velocity() -> Vector3:
	return velocity if is_local else est_velocity


# ------------------------------------------------------------------ visuals

func _process(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 1.2)
	if is_local:
		_update_camera(delta)
	_update_model(delta)
	_update_hands(delta)


func _update_camera(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var bob_amt := clampf(hspeed / SPRINT, 0.0, 1.0)
	var bob := Vector3(cos(_bob * 0.5) * 0.04, absf(sin(_bob)) * 0.06, 0) * bob_amt
	var target_roll := 0.0
	if stunned:
		target_roll = deg_to_rad(70)
	_roll = lerpf(_roll, target_roll, minf(1.0, delta * (6.0 if stunned else 3.0)))
	var sh: float = shake + world.shake_amount()
	var jitter: Vector3 = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * sh * 0.05
	head.position = Vector3(0, EYE - (0.9 if stunned else 0.0) * absf(_roll) / deg_to_rad(70), 0) + bob
	head.rotation = Vector3.ZERO
	head.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, _roll)
	var want_fov := 78.0 + (8.0 if hspeed > WALK + 0.5 else 0.0)
	if seat >= 0 and world.truck != null:
		# in the cab the view tilts with the truck
		var tb: Basis = world.truck.global_basis.orthonormalized()
		var tyaw := _yaw_of(tb)
		head.global_basis = tb * Basis(Vector3.UP, yaw - tyaw) * Basis(Vector3.RIGHT, pitch)
		want_fov = 78.0 + clampf(absf(world.truck.speed) - 8.0, 0.0, 12.0) * 0.8
		jitter += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * clampf(absf(world.truck.speed) / 18.0, 0.0, 1.0) * 0.004
	camera.position = jitter
	camera.fov = lerpf(camera.fov, want_fov, minf(1.0, delta * 6.0))


func _update_model(delta: float) -> void:
	var hspeed := Vector2(est_velocity.x if not is_local else velocity.x, est_velocity.z if not is_local else velocity.z).length()
	_wobble += delta * (4.0 + hspeed * 3.0)
	var squash := 1.0 + sin(_wobble * 2.0) * 0.04 * clampf(hspeed, 0.0, 1.0)
	_tilt = lerpf(_tilt, deg_to_rad(80) if stunned else 0.0, minf(1.0, delta * 8.0))
	model.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -_tilt) * Basis(Vector3.FORWARD, sin(_wobble) * 0.06 * clampf(hspeed / 3.0, 0.0, 1.0))
	model.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	model.visible = not is_local
	for p in _pupils:
		var n: Node3D = p["node"]
		var target: Vector3 = p["rest"] + Vector3(sin(_wobble * 3.1) * 0.02, cos(_wobble * 2.3) * 0.02, 0) * (0.3 + clampf(hspeed, 0.0, 1.0))
		n.position = n.position.lerp(target, minf(1.0, delta * 12.0))


func _shoulder(i: int) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	if is_local:
		return camera.global_position + camera.global_basis * Vector3(side * 0.32, -0.38, -0.15)
	return global_position + Basis(Vector3.UP, yaw) * Vector3(side * 0.42, 0.85, 0.05)


func _idle_hand(i: int) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	if is_local:
		var sway := Vector3(sin(_bob * 0.5) * 0.02, absf(sin(_bob)) * 0.02, 0)
		return camera.global_position + camera.global_basis * (Vector3(side * 0.36, -0.4, -0.62) + sway)
	return global_position + Basis(Vector3.UP, yaw) * Vector3(side * 0.58, 0.7 + sin(_wobble + i) * 0.04, -0.1)


func _update_hands(delta: float) -> void:
	var item = world.item_by_id(grab_item) if grab_item >= 0 else null
	for i in 2:
		var want := _idle_hand(i)
		if item != null:
			var gp: Vector3 = item.to_global(grab_local)
			var side := -1.0 if i == 0 else 1.0
			var cross: Vector3 = Basis(Vector3.UP, yaw) * Vector3(side * 0.12, 0, 0)
			want = gp + cross
		var k := minf(1.0, delta * (20.0 if item != null else 14.0))
		_hand_pos[i] = _hand_pos[i].lerp(want, k) if _hand_pos[i] != Vector3.ZERO else want
		var h: Node3D = _hands[i]
		var sh := _shoulder(i)
		var d: Vector3 = _hand_pos[i] - sh
		var forward := d.normalized() if d.length() > 0.01 else -global_basis.z
		var up := Vector3.UP if absf(forward.y) < 0.95 else Vector3.FORWARD
		h.global_transform = Transform3D(Basis.looking_at(forward, up), _hand_pos[i])
		# your own mittens are smaller so they don't block the view
		var hs := 0.62 if is_local else 1.0
		h.scale = Vector3(-hs if i == 0 else hs, hs, hs)
		var arm: MeshInstance3D = _arms[i]
		var length := d.length()
		arm.visible = length > 0.05 and (item != null or not is_local)
		if arm.visible:
			# cylinder mesh points along +Y; align it from shoulder to hand
			var y_axis := d / length
			var x_axis := y_axis.cross(Vector3.FORWARD if absf(y_axis.z) < 0.95 else Vector3.RIGHT).normalized()
			var z_axis := x_axis.cross(y_axis)
			var thick := 0.4 if is_local else 1.0
			arm.global_transform = Transform3D(Basis(x_axis * thick, y_axis * length, z_axis * thick), sh + d * 0.5)
