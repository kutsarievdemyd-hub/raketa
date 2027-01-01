## A mover. First-person for its owner, who sees their own arms, belly and boots; one of the crew
## (folk.gd) for everyone else, with arms as long as the job takes.
## The owner moves it locally and reports its state; the host uses that state to push held items.
extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const Folk = preload("res://scripts/folk.gd")
const Ragdoll = preload("res://scripts/ragdoll.gd")
const Skills = preload("res://scripts/skills.gd")
const Woods = preload("res://scripts/woods.gd")
const Picks = preload("res://scripts/picks.gd")
const Swim = preload("res://scripts/swim.gd")
const CREW := ["mover", "mover2", "mover3", "mover4"]

const WALK := 4.3
const SPRINT := 6.6
const ACCEL := 11.0
const AIR_ACCEL := 3.0
const ICE_ACCEL := 0.55         # on ice you go where you were going
const GRAVITY := 14.0
const JUMP := 5.2
const EYE := 1.5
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
var _hover_loose: RigidBody3D = null     # something that isn't cargo (yet): picks.gd
var _asked := -9.0                       # when we took hold of that
var test_strap := false
var _prev_grab := false
var _shape: CollisionShape3D
var seat: int = -1
var vehicle = null            # what they're sitting in (null: on foot)
var prompt_vehicle = null     # what the E prompt is about (near_truck_prompt)
var _steal: Dictionary = {}   # free roam: the car or bicycle within reach
var _steal_t := -1.0
var _ride = null             # the seat of a ride within reach
var _ride_t := -1.0
var _chase_yaw := 0.0         # chase camera: smoothed heading behind the car
var _chase_pos := Vector3.INF
var _was_in = null
var _settle := 0.0     # just sat down: the head turns from the door to the windscreen
static var _other_view: Dictionary = {}   # V: the kinds of vehicle (chase_cam or not) you watch the other way round
var _look_t := -99.0   # when the mouse last moved the view
var _ref := 0.0        # which way the vehicle pointed when yaw was last set by it
var _fly_dir := Vector3.FORWARD
var _fly_up := Vector3.UP
var _fly_over := 0.0
var _chase_at := Vector3.ZERO
var test_interact := false
var test_drive := Vector3.ZERO  # throttle, steer, handbrake (tests)
var test_lift := 0.0
var test_yaw := 0.0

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
var model: Node3D            # the mover as others see them; for yourself only their shadow
var own: Node3D              # your own body as you see it: no head, no shadow
var _nameplate: Label3D
var _gone := 0.0             # metres walked (backwards counts back)
var _aside := 0.0            # how far the legs are turned into the way they go
var _off := Vector3.ZERO     # they got up a bit away from where they are: made up for on the way
var beating := false         # it's the carpet they swing (strikers.gd), not a fist
var test_hold := false
var _swing := -1.0           # seconds since a punch began
var _air := 0.0              # seconds off the ground
var _tilt := 0.0
var _was_stunned := false
var _face_yaw := 0.0         # which way you look, on the screen this frame
var _shake_t := 0.0
var _wet := 0.0          # how far they're lying down in the water (0: upright)
var _paddled := 0.0      # how far they've swum (the arms go round)
var _carried := 0.0      # how far the vehicle we're standing in turned us in the last step
var _jumped := false     # got in or out: the next place isn't on the way from the last one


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

	model = _mover(col)
	if is_local:
		own = _mover(col)
		own.headless()
		own.no_shadow()

	head = Node3D.new()
	head.position = Vector3(0, EYE, 0)
	add_child(head)

	Art.indoors(self)

	if is_local:
		camera = Camera3D.new()
		camera.far = Net.FAR
		camera.fov = 78.0
		camera.near = 0.05
		head.add_child(camera)
		camera.current = true
	else:
		_nameplate = Art.label(self, Vector3(0, 2.0, 0), pname, 40, color.lightened(0.4))
		_nameplate.no_depth_test = true
		_nameplate.fixed_size = false
	Art.smooth(self)


## One of the crew, in this one's colour.
func _mover(col: Color) -> Node3D:
	var f: Node3D = Folk.make(CREW[maxi(0, Net.COLORS.find(col)) % CREW.size()], 0)
	f.colour(col)
	f.mine = true
	f.top_level = true
	add_child(f)
	return f


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not world.mouse_captured():
		return
	if event is InputEventMouseMotion:
		_look_t = Time.get_ticks_msec() * 0.001
		yaw -= event.relative.x * Net.mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * Net.mouse_sensitivity, deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("view") and seat >= 0 and vehicle != null and (vehicle.kind != "ride" or _in_a_cab()):
		flip_view()
	elif grab_item < 0 and _armed() and (event.is_action_pressed("pull") or event.is_action_pressed("push")):
		world.anchors["guns"].next(1 if event.is_action_pressed("push") else -1)
	elif event.is_action_pressed("pull"):
		hold_dist = clampf(hold_dist + 0.2, 1.1, REACH)
	elif event.is_action_pressed("push"):
		hold_dist = clampf(hold_dist - 0.2, 1.1, REACH)


func _physics_process(delta: float) -> void:
	vehicle = world.vehicle_of(peer_id)
	seat = vehicle.seat_of(peer_id) if vehicle != null else -1
	_shape.disabled = seat >= 0
	if vehicle != _was_in:
		_changed_seats()
	_sync_held_exception()
	if is_local:
		_local_physics(delta)
	else:
		_remote_physics(delta)


var _bush := 0.0
var _bush_t := 0.0

## Bushes let you through, but not as fast (and not without everybody hearing it).
func _through_the_bushes(delta: float) -> float:
	_bush_t -= delta
	if Engine.get_physics_frames() % 5 == 0:
		var woods = world.anchors.get("woods")
		_bush = woods.thick(global_position) if woods != null else 0.0
	if _bush > 0.12 and _bush_t <= 0.0:
		_bush_t = randf_range(0.42, 0.6)
		world.sfx.play_at("rustle", global_position + Vector3(0, 0.6, 0), lerpf(-12.0, -3.0, _bush), randf_range(0.95, 1.25))
	return 1.0 - 0.5 * _bush


## In or out of something just now.
func _changed_seats() -> void:
	_was_in = vehicle
	_jumped = true
	if vehicle != null:
		_ref = _heading(vehicle)
	if vehicle != null and vehicle.kind == "ride":
		# (on a ride you look about you from where the seat points, whichever way up that is just then)
		yaw = wrapf(yaw - _yaw_of(vehicle.global_basis), -PI, PI)
	elif vehicle != null and (vehicle.chase_cam or chasing()):
		# into a car off the street: start looking the way it points
		yaw = _yaw_of(vehicle.global_basis) if vehicle.get("aims") != true else vehicle.facing()
		pitch = -0.08 if vehicle.get("aims") != true else -0.5
		_chase_pos = Vector3.INF
	_settle = 0.5 if vehicle != null and not chasing() else 0.0


## Which way it points, for looking about in it. (On a ride, and at the levers of something that reaches
## for what you look at, your eyes go their own way.)
static func _heading(v) -> float:
	return 0.0 if v.kind == "ride" or v.get("aims") == true else _yaw_of(v.global_basis)


## Which way whoever sits in it faces.
static func _facing(v) -> float:
	return v.facing() if v.get("aims") == true else _heading(v)


var tool_at := Vector3.INF     # what you look at from the levers of a digger, and which way that faces
var tool_up := Vector3.UP
var test_dig := 0              # (tests: the buttons, see world.send_dig)
var test_aim := Vector3.INF
var test_up := Vector3.UP

## At the levers: whatever's in the middle of the screen is what it reaches for.
func _levers(can_act: bool) -> int:
	if world.test_mode:
		return test_dig
	if not can_act:
		return 0
	return (1 if Input.is_action_pressed("grab") else 0) | (2 if Input.is_action_pressed("throw") else 0)


func _aim_tool(v, can_act: bool) -> void:
	var keys := _levers(can_act)
	if world.test_mode and test_aim != Vector3.INF:
		tool_at = test_aim
		tool_up = test_up
	else:
		var cam := camera.global_transform
		var dir := -cam.basis.z
		# (what stands between you and the machine isn't what you mean)
		var near := maxf(0.0, (v.global_position + Vector3(0, 1.5, 0) - cam.origin).dot(dir) - 0.5) if chasing() else 0.5
		var q := PhysicsRayQueryParameters3D.create(cam.origin + dir * near, cam.origin + dir * (near + 60.0), 1 | 2 | 16)
		var skip: Array[RID] = []
		skip.append_array(v._ray_exclude)
		skip.append(get_rid())
		tool_at = q.to
		tool_up = Vector3.ZERO
		for k in 4:
			q.exclude = skip
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():
				break
			if v.has_hold and hit["collider"] is RigidBody3D and v.in_hand(hit["position"]):
				skip.append(hit["rid"])
				continue
			tool_at = hit["position"]
			tool_up = hit["normal"]
			break
	world.send_dig(tool_at, tool_up, keys)


## How good at it this one is, 0..1 (their own machine asks; the host has everybody's: world.skill).
func _good(what: String) -> float:
	return world.skill(peer_id, what)


## Watching the vehicle you're in from behind, rather than from the seat?
func chasing() -> bool:
	if is_local and seat >= 0 and vehicle != null and world.hud.tuner != null and world.hud.tuner.get("garage") != null:
		return true          # (standing on BODGE & DODGE's turntable, looked at from outside)
	return is_local and seat >= 0 and vehicle != null and (vehicle.kind != "ride" or _in_a_cab()) \
		and bool(vehicle.chase_cam) != bool(_other_view.get(vehicle.chase_cam, false))


## Driving one of the trains to the islands?
func _in_a_cab() -> bool:
	return seat == 0 and vehicle.ride == "train"


## V: from the seat, or from behind. It stays that way for the next one like it.
func flip_view() -> void:
	if vehicle == null:
		return
	_other_view[vehicle.chase_cam] = not bool(_other_view.get(vehicle.chase_cam, false))
	yaw = 0.0 if vehicle.kind == "ride" else _yaw_of(vehicle.global_basis)
	_ref = yaw
	pitch = -0.08
	_chase_pos = Vector3.INF
	world.sfx.play("step", -14.0, 1.6)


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

	var interact_pressed: bool = test_interact if world.test_mode else Input.is_action_just_pressed("interact")
	test_interact = false
	if interact_pressed and can_act:
		world.request_interact()
		# on the host (and solo) that has already happened: out of the seat and by the door this
		# very frame, so the seat below mustn't pull you back into the cab (you'd drop into the back)
		vehicle = world.vehicle_of(peer_id)
		seat = vehicle.seat_of(peer_id) if vehicle != null else -1
		_shape.disabled = seat >= 0
		if vehicle != _was_in and vehicle != null:
			_changed_seats()
	var truck = vehicle

	# sitting in the truck: steer it instead of walking
	if seat >= 0:
		swim.leave()
		swim.breath = 1.0
	if seat >= 0 and truck != null:
		# (you keep looking the same way out of it, whichever way it turns: also right over the top of a loop)
		var off := wrapf(yaw - _ref, -PI, PI)
		_ref = _heading(truck)
		yaw = _ref + off
		if _settle > 0.0:
			_settle -= delta
			yaw = lerp_angle(yaw, _facing(truck), minf(1.0, delta * 9.0))
			pitch = lerpf(pitch, -0.06, minf(1.0, delta * 9.0))
		var st: Transform3D = truck.seat_transform(seat)
		global_position = st.origin - Vector3(0, EYE, 0)
		if _jumped:
			_jumped = false
			reset_physics_interpolation()
		velocity = Vector3.ZERO
		if grab_item >= 0:
			release(false)
		if seat == 0:
			var th := 0.0
			var sr := 0.0
			var hb := false
			var up := 0.0     # (what flies: the stick, back and forth, and the rudder)
			var rd := 0.0
			if world.test_mode:
				th = test_drive.x
				sr = test_drive.y
				hb = test_drive.z > 0.5
				up = test_lift
				rd = test_yaw
			elif can_act and truck.kind == "plane":
				th = Input.get_axis("fly_slow", "fly_power")
				sr = Input.get_axis("fly_left", "fly_right")
				up = Input.get_axis("fly_nose_down", "fly_nose_up")
				rd = Input.get_axis("fly_rudder_left", "fly_rudder_right")
				hb = Input.is_action_pressed("jump")
			elif can_act:
				th = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
				sr = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
				hb = Input.is_action_pressed("jump")
				up = 1.0 if truck.t_tank > 0.0 and Input.is_action_pressed("sprint") else 0.0
			world.send_drive(th, sr, hb, up, rd)
			if world.learning and truck.kind != "ride" and absf(truck.speed) > 4.0:
				if truck.kind != "plane":
					Skills.did("wheel", absf(truck.speed) * delta * 0.1)
				elif truck.global_position.y > 12.0:
					Skills.did("wings", delta)
			if truck.get("aims") == true:
				_aim_tool(truck, can_act)
			elif truck.get("works") == true:
				world.send_dig(Vector3.ZERO, Vector3.UP, _levers(can_act))
		if can_act and Input.is_action_just_pressed("honk"):
			world.request_honk()
			if world.anchors.get("races") != null:
				world.anchors["races"].honked()
		if can_act and Input.is_action_just_pressed("seat"):
			world.request_seat()
		if can_act and Input.is_action_just_pressed("tune"):
			world.garage.open_panel(self)
		if can_act and Input.is_action_just_pressed("shout"):
			world.request_shout()
		if can_act and Input.is_action_just_pressed("hand_over"):
			world.request_hand_over()
		_hover_item = null
		_hover_loose = null
		if _armed() and truck.kind != "ride" and truck.get("aims") != true and truck.get("works") != true:
			# (out of the window)
			var now: bool = test_grab if world.test_mode else Input.is_action_pressed("grab")
			if can_act:
				world.anchors["guns"].trigger(self, now and not _prev_grab, not world.test_mode and Input.is_action_just_pressed("throw"))
			_prev_grab = now
		world.send_player_state(self)
		return

	var arms = world.anchors.get("guns")
	if arms != null and arms.inside >= 0:
		var fires: bool = test_grab if world.test_mode else Input.is_action_just_pressed("grab")
		_prev_grab = true
		if arms.aboard(self, delta, can_act, fires, interact_pressed):
			world.send_player_state(self)
			return

	# standing in the back of a moving truck (on a boat's deck, in a plane's hold): ride along
	_carried = 0.0
	for v in world.vehicles:
		if v != null and v.carries(global_position + Vector3(0, 0.3, 0)):
			global_position = v.frame_delta * global_position
			_carried = _yaw_of(v.frame_delta.basis)
			yaw += _carried
			break
	# in a cabin of the lift, on one of the rides
	for v in world.carriers:
		var by = v.carry(global_position + Vector3(0, 0.3, 0))
		if by != null:
			global_position = (by as Transform3D) * global_position
			_carried = _yaw_of((by as Transform3D).basis)
			yaw += _carried
			break

	var input := Vector2.ZERO
	if can_act and not stunned:
		input = test_move if world.test_mode else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var jump_pressed := test_jump if world.test_mode else Input.is_action_just_pressed("jump")
	test_jump = false
	var runs: bool = Input.is_action_pressed("sprint") and can_act
	var load_ = world.item_by_id(grab_item) if grab_item >= 0 else null
	var jumps: bool = swim_up if world.test_mode else Input.is_action_pressed("jump")
	var dives: bool = swim_down if world.test_mode else Input.is_action_pressed("dive")
	var swims: bool = swim.step(delta, input, runs, can_act and not stunned, jumps, dives, jump_pressed)
	if swims:
		_coyote = 0.0
		_was_on_floor = true
		if can_act and swim.on and swim.far and Input.is_action_just_pressed("honk"):
			world.lift_ashore(self)
	else:
		_walk(delta, input, can_act, runs, load_, jump_pressed)

	# landing + footsteps
	if is_on_floor() and not _was_on_floor and velocity.y <= 0.0:
		world.sfx.play("land", -8.0)
		shake = maxf(shake, 0.05)
	if not swims:
		_was_on_floor = is_on_floor()
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspeed > 0.5 and world.learning:
		# (practice: metres run, and metres carried times what it weighs)
		if runs and hspeed > WALK + 0.4:
			Skills.did("legs", hspeed * delta)
		if load_ != null:
			Skills.did("back", hspeed * delta * clampf(load_.mass / 16.0, 0.1, 4.0))
			Skills.did("hands", hspeed * delta * clampf(load_.fragility, 0.2, 3.0) * 0.6)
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
	_hover_loose = null
	var pairs: int = world.parts.arms(peer_id)
	if can_act and not stunned and pairs == 0:
		if throw_down and _swing < 0.0:
			beating = false
			_punch()
	elif can_act and not stunned and grab_item < 0 and _armed():
		world.anchors["guns"].trigger(self, grab_down, throw_down)
		if throw_down and not world.anchors["guns"].ropes.has(peer_id) and _swing < 0.0:
			beating = false
			_punch()
	elif can_act and not stunned:
		if throw_down and grab_item < 0 and _swing < 0.0:
			var fair = world.anchors.get("strikers")
			var sea = world.anchors.get("fishing")
			if (sea == null or not sea.grab()) and (fair == null or not fair.grab()):
				beating = false
				_punch()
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
				var loose := _raycast(1 | 2 | 4 | 16)
				if not loose.is_empty() and Picks.can(loose["collider"]):
					_hover_loose = loose["collider"]
					if grab_down:
						_asked = world.time
						world.picks.ask(_hover_loose, loose["position"])
		else:
			if not grab_now:
				release()
			elif throw_down:
				world.request_throw(grab_item, -camera.global_basis.z)
				if world.learning and load_ != null:
					Skills.did("arms", 3.0 + minf(load_.mass, 40.0) * 0.4)
				world.sfx.play("whoosh", -4.0)
				release(false)
		if Input.is_action_just_pressed("shout"):
			world.request_shout()
		if Input.is_action_just_pressed("hand_over"):
			world.request_hand_over()
	elif grab_item >= 0 and stunned:
		release()

	if grab_item >= 0:
		grab_target = looks().origin - looks().basis.z * hold_dist
	world.send_player_state(self)


## One step on foot: walking, running, jumping, falling.
func _walk(delta: float, input: Vector2, can_act: bool, runs: bool, load_, jump_pressed: bool) -> void:
	var basis_yaw := Basis(Vector3.UP, yaw)
	var dir := basis_yaw * Vector3(input.x, 0, input.y)
	var speed := SPRINT * (1.0 + 0.22 * _good("legs")) if runs else WALK
	if load_ != null and load_.heavy:
		speed *= lerpf(0.6, 0.95, _good("back"))
	if input != Vector2.ZERO:
		speed *= _through_the_bushes(delta)
	speed *= [0.34, 0.72, 1.0][world.parts.legs(peer_id)]
	if wade > 0.0:
		speed *= lerpf(0.85, 0.42, wade)
	elif global_position.y < SEA_Y - 0.2:
		speed *= lerpf(0.9, 0.45, clampf((SEA_Y - global_position.y) / 1.1, 0.0, 1.0))     # (wading in, or out)
	var target_vel := dir * speed
	var a := (ACCEL if not _on_ice() else ICE_ACCEL) if is_on_floor() else AIR_ACCEL
	if _flung >= 0.0:
		_flung += delta
		if is_on_floor() and _flung > 0.3 or _flung > 9.0:
			_flung = -1.0
		else:
			a = 0.0
			stun_left = maxf(stun_left, 0.5)
	if soars >= 0.0:
		soars += delta
		if is_on_floor() and soars > 0.2 or soars > 12.0:
			soars = -1.0
		else:
			a = 0.35 if input != Vector2.ZERO else 0.0        # (you can lean. It doesn't help much)
	velocity.x = move_toward(velocity.x, target_vel.x, a * speed * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, a * speed * delta)
	if is_on_floor():
		_coyote = 0.12
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta
	if world.anchors.get("guns") != null and world.anchors["guns"].steer(self, delta):
		soars = maxf(soars, 0.0)
	if can_act and not stunned and jump_pressed and _coyote > 0.0 and input.y < -0.3 and wade <= 0.2 and (load_ == null or load_.mass < 12.0) and swim.vault():
		_coyote = 0.0
		return
	if can_act and not stunned and jump_pressed and _coyote > 0.0:
		velocity.y = JUMP * (1.0 + 0.1 * _good("legs")) if wade <= 0.2 else 6.5     # (out of the pool, over the edge)
		_coyote = 0.0
		world.sfx.play("jump", -10.0, randf_range(0.9, 1.1))
	elif can_act and not stunned and jump_pressed and wade > 0.2:
		velocity.y = 6.5
	var was := velocity
	move_and_slide()
	if soars >= 0.0:
		_arrives(was)
	_on_the_belt(delta)
	_kick_props()


const SEA_Y := -1.2
var wade := 0.0          # up to where they stand in the lido's water: 0 not at all, 1 chest (lido.gd)
var chute := false       # on their way down its slide
var swim := Swim.new(self)
var swim_up := false     # (tests: Space and Ctrl held)
var swim_down := false


## The nearest beach, quay or jetty from here; `else_to`: if there's none.
func _shore(else_to: Vector3) -> Vector3:
	const Isle = preload("res://scripts/isle.gd")
	var space := get_world_3d().direct_space_state
	for r: float in [3.0, 6.0, 10.0, 16.0, 24.0, 34.0, 48.0, 66.0, 90.0, 120.0, 160.0, 210.0, 280.0, 380.0, 520.0, 700.0]:
		for i in 32:
			var a := TAU * i / 32.0
			var p := Vector3(global_position.x + sin(a) * r, 0.0, global_position.z + cos(a) * r)
			var h := Isle.height(p.x, p.z)
			if r > 34.0 and (h < -0.75 or h > 4.0):
				continue
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 12.0, p.z), Vector3(p.x, -0.8, p.z), 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit["position"].y > 4.0 or (hit["normal"] as Vector3).y < 0.8 or not hit["collider"] is StaticBody3D or hit["collider"].has_meta("afloat"):
				continue
			q = PhysicsRayQueryParameters3D.create(hit["position"] + Vector3(0, 0.9, 0), hit["position"] + Vector3(0.45, 0.9, 0.45), 1)
			if space.intersect_ray(q).is_empty():
				return hit["position"]
	return else_to


static func _yaw_of(b: Basis) -> float:
	var f := b * Vector3.FORWARD
	return atan2(-f.x, -f.z)


## What E would do here: "drive"/"passenger" (seated), "flip", "enter_driver",
## "enter_passenger", "evict" (there's an officer in it), and in free roam "steal" / "steal_bike". prompt_vehicle: which one.
func near_truck_prompt() -> String:
	prompt_vehicle = vehicle
	if seat == 0:
		return "drive"
	if seat >= 1:
		return "passenger"
	for v in world.vehicles:
		if v != null and v.flipped and not v.burnt and global_position.distance_to(v.global_position) < 6.0:
			prompt_vehicle = v
			return "flip"
	for v in world.vehicles:
		if swim.on and v != null and not v.burnt and v.ladder(global_position) < 2.5:
			prompt_vehicle = v
			return "aboard"
	var best_d := 2.6
	var res := ""
	for v in world.vehicles:
		if v == null or v.burnt or not v.is_upright():
			continue
		var law: bool = v.seats.has(-1)
		for i in v.seats.size():
			if int(v.seats[i]) != (-1 if law else 0):
				continue
			var d: float = v.door_distance(i, global_position)
			if d < best_d:
				best_d = d
				prompt_vehicle = v
				res = "evict" if law else "enter_driver" if i == 0 else "enter_passenger"
	if res == "" and world.anchors.has("trains") and world.anchors["trains"].near_handle >= 0:
		return "handle"
	if res == "" and world.anchors.has("park"):
		var t := Time.get_ticks_msec() * 0.001
		if t - _ride_t > 0.1:
			_ride_t = t
			_ride = world.ride_near(global_position)
		if _ride != null and is_instance_valid(_ride) and _ride.vacant():
			prompt_vehicle = _ride
			return "enter_ride"
	if res != "" or not world.free_roam:
		return res
	# (a lot of cars about: looked up a few times a second, not every frame)
	var now := Time.get_ticks_msec() * 0.001
	if now - _steal_t > 0.12:
		_steal_t = now
		_steal = world.steal_candidate(global_position)
	if _steal.is_empty():
		return ""
	return "steal_bike" if _steal["type"] == "bike" else "steal"


## Is there ice under your shoes?
var _belt := 0.0
var _mill = null

## On a treadmill: it takes one back as fast as one can just about run, and it doesn't wait.
func _on_the_belt(delta: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7 and c.get_collider() != null and (c.get_collider() as Object).has_meta("belt"):
			_mill = c.get_collider()
	if _mill == null:
		return
	# (somebody who stands still touches nothing new: one's on it till one's somewhere else)
	var on := Vector3.INF
	if is_instance_valid(_mill):
		on = (_mill as Node3D).global_transform.affine_inverse() * global_position
	if absf(on.x) > 0.75 or absf(on.z) > 1.32 or on.y < 0.04 or on.y > 0.5:
		_mill = null
		_belt = 0.0
		return
	_belt = move_toward(_belt, SPRINT * (0.82 + 0.22 * _good("legs")), delta * 2.6)
	move_and_collide((_mill.get_meta("belt") as Vector3) * _belt * delta)
	if _belt > 3.0 and velocity.length() < 1.0 and randf() < delta * 2.0:
		shake = maxf(shake, 0.1)


## Is that button still down? (strikers.gd: the longer you lift...)
func holding_throw() -> bool:
	return test_hold if world.test_mode else Input.is_action_pressed("throw")


## Where the rolled-up carpet is that they've got in their hands: over the shoulder, or on its way down.
func mallet() -> Transform3D:
	var fair = world.anchors.get("strikers")
	var up := 0.0
	if _swing >= 0.0:
		up = 1.0 - smoothstep(0.0, 0.14, _swing)
	elif is_local and fair != null:
		up = 0.35 + 0.65 * fair.power()
	var here := Art.shown(self)
	var face := Transform3D(Basis(Vector3.UP, yaw if is_local else _face_yaw), here.origin + Vector3(0, EYE, 0))
	var lean := lerpf(-2.0, 0.42, up)           # rad: 0 straight up, less: forwards
	return face * Transform3D(Basis(Vector3.RIGHT, lean), Vector3(0.10, lerpf(-0.52, -0.30, up), lerpf(-0.55, -0.34, up)))


func _on_ice() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7 and c.get_collider() != null and (c.get_collider() as Object).has_meta("ice"):
			return true
	return false


func _raycast(what := 1 | 2 | 4) -> Dictionary:
	var from := looks().origin
	var to := from - looks().basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(from, to, what)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## Right mouse button with nothing in your hands. Who's in front of your fist?
func _punch() -> void:
	_swing = 0.0
	var dir := -camera.global_basis.z
	var what := ""
	var key = 0
	var best := 0.6
	for id in world.players:
		var pl: Node3D = world.players[id]
		if pl == self or pl.seat >= 0:
			continue
		var d := pl.global_position - global_position
		if d.length() < 1.9 and d.normalized().dot(Vector3(dir.x, 0, dir.z).normalized()) > best:
			best = d.normalized().dot(Vector3(dir.x, 0, dir.z).normalized())
			what = "player"
			key = id
	if what == "" and world.karen != null and not world.karen.gone:
		var d: Vector3 = world.karen.global_position - global_position
		if d.length() < 1.9 and d.normalized().dot(Vector3(dir.x, 0, dir.z).normalized()) > 0.6:
			what = "karen"
	if what == "" and world.anchors.get("people") != null:
		var n: int = world.anchors["people"].in_front(global_position, dir)
		if n >= 0:
			what = "ped"
			key = n
	if what == "":
		var hit := _raycast()
		if not hit.is_empty() and camera.global_position.distance_to(hit["position"]) < 1.9:
			var c = hit["collider"]
			if c.is_in_group("items"):
				what = "item"
				key = c.item_id
			elif c.has_meta("glass"):
				what = "glass"
				key = c.get_meta("glass")
	shake = maxf(shake, 0.08 if what == "" else 0.22)
	world.sfx.play("whoosh", -10.0, randf_range(1.2, 1.4))
	world.request_punch(what, key, dir)


## Where they look from, and which way: with their own eyes on their own shoulders, mostly.
func looks() -> Transform3D:
	return camera.global_transform if _lost_head() == null else head.global_transform


func _lost_head():
	return world.parts.head_of(peer_id) if world.parts != null else null


func hover_item():
	return _hover_item


## Something loose in front of us that isn't cargo: it can be (picks.gd).
func hover_loose():
	return _hover_loose if is_instance_valid(_hover_loose) and not _hover_loose.is_queued_for_deletion() else null


## What we took hold of at `at` is ours to carry now (the host says).
func got(it, at: Vector3) -> void:
	var still: bool = test_grab if world.test_mode else Input.is_action_pressed("grab")
	if not still or grab_item >= 0 or seat >= 0 or stunned:
		return
	grab_item = it.item_id
	grab_local = it.to_local(at)
	hold_dist = clampf(head.global_position.distance_to(at), 1.2, REACH)
	world.sfx.play("grab", -6.0)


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
var _soot_t := 0.0

## Something went off in their face: black as a chimney sweep for a while.
func sooty() -> void:
	_soot_t = 30.0
	_show_soot(0.9)


func _show_soot(k: float) -> void:
	for f in [model, own]:
		if f != null and is_instance_valid(f):
			for g in f.find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).set_instance_shader_parameter("soot", k)


func bonk(push: Vector3, seconds: float) -> void:
	release(false)
	stun_left = maxf(stun_left, seconds)
	stunned = true
	velocity = push + Vector3(0, 3.0, 0)
	shake = maxf(shake, 0.6)


## Blown off their feet: through the air as fast as they left, until there's something under them again.
var _flung := -1.0

func fling(push: Vector3) -> void:
	bonk(push, 1.6)
	velocity = push
	_flung = 0.0


## Sent off by what they've just fired (guns.gd): wide awake, all the way, and free to fire again up there.
var soars := -1.0        # s since they left (below 0: they're not flying)
var _bowl_t := 0.0

func soar(push: Vector3, far: bool) -> void:
	if grab_item >= 0:
		release(false)
	velocity = Vector3(velocity.x * 0.5, maxf(velocity.y, 0.0) * 0.5, velocity.z * 0.5) + push
	shake = maxf(shake, 0.25)
	if far:
		soars = 0.0
		_was_on_floor = false


## Hit by something out of one of those guns.
func gunned(push: Vector3, hard: bool) -> void:
	if seat >= 0:
		shake = maxf(shake, 0.5)
	elif hard:
		fling(push)
	else:
		soar(push, false)


## Flying, and something's in the way: windows open, walls don't, people come along.
func _arrives(was: Vector3) -> void:
	_bowl_t -= get_physics_process_delta_time()
	if was.length() > 7.0 and _bowl_t <= 0.0:
		_bowl_t = 0.06
		if world.anchors["guns"].bowls(self):
			_bowl_t = 0.7
	var lost := was - velocity
	if lost.length() < 7.5:
		return
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var c = hit.get_collider()
		if c != null and is_instance_valid(c) and c.has_meta("glass") and absf(was.dot(hit.get_normal())) > 5.0:
			var g: Array = c.get_meta("glass")
			if g.size() == 2:
				world.request_punch("glass", g, was.normalized())
				velocity = was * 0.85
				return
	soars = -1.0
	if lost.length() > 15.0:
		world.request_part(["fell", peer_id, lost.length()])
	var n := lost.normalized() * -1.0
	world.sfx.play("thud", 0.0, 0.8)
	if lost.y < -11.0 and absf(lost.x) + absf(lost.z) < 6.0:
		# on the feet, more or less: on one's behind and along the ground for a bit
		bonk(Vector3(was.x, 0, was.z) * 0.55 - Vector3(0, 1.0, 0), clampf(-lost.y * 0.06, 0.7, 1.6))
		world.sfx.play("boing", -6.0, 0.7)
	elif lost.length() > 9.0:
		bonk(Vector3(velocity.x, 0, velocity.z) * 0.4 - n * 2.5, clampf(lost.length() * 0.06, 0.7, 1.7))
		world.sfx.play("bonk", -2.0, 0.7)


## A gun in their hands?
func _armed() -> bool:
	var arms = world.anchors.get("guns")
	return arms != null and arms.mine != "" and arms.inside < 0


## Stood there with nothing to do about it, for so many seconds.
func stun(seconds: float) -> void:
	release(false)
	stun_left = maxf(stun_left, seconds)
	stunned = true
	velocity = Vector3(0, minf(velocity.y, 0.0), 0)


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
		reset_physics_interpolation()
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
	if _soot_t > 0.0:
		_soot_t -= delta
		if _soot_t < 6.0 and Engine.get_process_frames() % 8 == 0 or _soot_t <= 0.0:
			_show_soot(maxf(0.0, _soot_t) * 0.15)
	if is_local:
		_update_camera(delta)
	_update_model(delta)


func _update_camera(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var bob_amt := clampf(hspeed / SPRINT, 0.0, 1.0)
	var bob := Vector3(cos(_bob * 0.5) * 0.04, absf(sin(_bob)) * 0.06, 0) * bob_amt
	var target_roll := 0.0
	if stunned:
		target_roll = deg_to_rad(70)
	_roll = lerpf(_roll, target_roll, minf(1.0, delta * (6.0 if stunned else 3.0)))
	var sh: float = shake + world.shake_amount()
	_shake_t += delta
	var jitter: Vector3 = _wobbly(_shake_t * 19.0) * sh * 0.05
	head.position = Vector3(0, EYE - (0.9 if stunned else 0.0) * absf(_roll) / deg_to_rad(70), 0) + bob
	head.rotation = Vector3.ZERO
	# (standing in the back of a truck that's turning: what the last step turned us by comes in bit by bit)
	var turned := yaw - _carried * (1.0 - Engine.get_physics_interpolation_fraction())
	_face_yaw = turned
	head.global_basis = Basis(Vector3.UP, turned) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, _roll)
	var want_fov := 78.0 + (8.0 if hspeed > WALK + 0.5 else 0.0)
	var v = vehicle
	if chasing():
		if v.kind == "plane" and v.way in ["wing", "sea"]:
			_chase_plane(v, delta, jitter)
		else:
			_chase_camera(v, delta, jitter)
		Woods.peek = Vector4(v.global_position.x, v.global_position.y + v.hull_c.y, v.global_position.z, 2.1)
		return
	Woods.peek = Vector4.ZERO
	_chase_pos = Vector3.INF
	if seat >= 0 and v != null:
		# in the cab the view tilts with the truck (as it is on the screen; yaw is from the last step)
		var on: Basis = (v.rider_frame() if v.kind == "ride" else Art.shown(v)).basis.orthonormalized()
		if v.get("aims") == true:
			on *= Basis(Vector3.UP, -_yaw_of(on))      # (how it leans, but not which way it points)
		head.global_basis = on * Basis(Vector3.UP, yaw - _ref) * Basis(Vector3.RIGHT, pitch)
		want_fov = 78.0 + clampf(absf(v.speed) - 8.0, 0.0, 12.0) * 0.8 + (9.0 if v.kind != "ride" and v.boosting else 0.0)
		jitter += _wobbly(_shake_t * 11.0) * clampf(absf(v.speed) / 18.0, 0.0, 1.0) * 0.003
	var lost = _lost_head() if seat < 0 else null
	if lost != null:
		# (out of a head that's lying about somewhere: where that is, looking where the mouse says)
		var here := Art.shown(lost).origin + Vector3(0, 0.14, 0)
		if _head_t <= 0.0:
			_head_at = here
		_head_t += delta
		_head_at = _head_at.lerp(here, 1.0 - exp(-delta * 14.0))
		if _head_t < 1.4:
			# back at what it used to be on
			var d := Art.shown(self).origin + Vector3(0, 0.8, 0) - _head_at
			if d.length() > 0.5:
				yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-delta * 7.0))
				pitch = lerpf(pitch, atan2(d.y, Vector2(d.x, d.z).length()), 1.0 - exp(-delta * 7.0))
		var roll := 0.5 * exp(-_head_t * 1.2) * sin(_head_t * 9.0)
		camera.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, roll), _head_at + jitter)
		camera.fov = lerpf(camera.fov, 84.0, minf(1.0, delta * 6.0))
		return
	_head_t = 0.0
	head.position.y -= _sunk
	camera.transform = Transform3D(Basis(), jitter)
	camera.fov = lerpf(camera.fov, want_fov, minf(1.0, delta * 6.0))


var _head_t := 0.0            # s since they've been looking out of a head that isn't on
var _head_at := Vector3.ZERO
var _sunk := 0.0              # m: how much shorter they are without their legs


## A shake that has a direction for a moment (noise that's new every frame just buzzes, the more
## so the faster the screen is).
static func _wobbly(t: float) -> Vector3:
	return Vector3(sin(t * 1.7) + sin(t * 2.9 + 1.3) * 0.7 + sin(t * 4.3 + 4.0) * 0.4,
		sin(t * 2.1 + 2.0) + sin(t * 3.7 + 0.6) * 0.7 + sin(t * 5.1 + 3.0) * 0.4, 0.0) * 0.55


## From behind and a bit above, swinging round after the car; the mouse looks around it. It
## doesn't go through walls.
func _chase_camera(v, delta: float, jitter: Vector3) -> void:
	var vx: Transform3D = v.rider_frame() if v.kind == "ride" else Art.shown(v)
	var vb: Basis = vx.basis.orthonormalized()
	# (yaw turns with the steps of the physics, the car on the screen in between them)
	var vyaw := _yaw_of(vb)
	# the mouse turns the view around the car (yaw is kept relative to it, as in the cab);
	# left alone while it's going somewhere, the view drifts back behind it
	var look := wrapf(yaw - _ref, -PI, PI)
	if v.get("aims") == true:
		_chase_levers(v, vx, delta, jitter)
		return
	if absf(v.speed) > 3.0 and Time.get_ticks_msec() * 0.001 - _look_t > 1.2:
		var k := minf(1.0, delta * 1.6)
		look = lerpf(look, 0.0, k)
		pitch = lerpf(pitch, -0.08, k)
		yaw = _ref + look
	var heading := vyaw
	if v.speed < -1.5 and v.get("works") != true:
		heading += PI  # reversing: look the way it's going (with a load on the forks one looks at the load)
	_chase_yaw = lerp_angle(_chase_yaw, heading, minf(1.0, delta * 3.5)) if _chase_pos != Vector3.INF else heading
	var big: float = maxf(v.hull_e.z, 1.0)
	var dist: float = (v.chase_back if v.chase_back > 0.0 else 2.6 + big * 1.15) + clampf(absf(v.speed) / 30.0, 0.0, 1.0) * 1.2
	var high: float = 0.6 + v.hull_e.y * 0.6
	var target: Vector3 = vx.origin + Vector3(0, v.hull_c.y + v.hull_e.y * 0.6 + 0.3 + v.chase_high, 0)
	var dir := Basis(Vector3.UP, _chase_yaw + look) * Basis(Vector3.RIGHT, clampf(pitch * 0.7 - 0.15, -0.95, 0.4)) * Vector3(0, 0, 1)
	var want := target + dir * dist + Vector3(0, high - 1.0, 0)
	# walls and lamp posts: pull in in front of them
	var q := PhysicsRayQueryParameters3D.create(target, want, 1)
	q.exclude = v._ray_exclude + [(v._proxy if v.kind != "ride" else v.body).get_rid(), get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = target + (hit["position"] - target) * 0.9
	_chase_pos = want if _chase_pos == Vector3.INF else _chase_pos.lerp(want, minf(1.0, delta * 10.0))
	var up := Vector3.UP
	var fwd := (target - _chase_pos)
	if fwd.length() < 0.1:
		fwd = -vb.z
	var cx := Transform3D(Basis.looking_at(fwd.normalized(), up), _chase_pos) * Transform3D(Basis(), jitter)
	camera.transform = (Art.shown(self) * head.transform).affine_inverse() * cx
	camera.fov = lerpf(camera.fov, 72.0 + clampf(absf(v.speed) - 10.0, 0.0, 20.0) * 0.5 + (11.0 if v.boosting else 0.0), minf(1.0, delta * 4.0))


## Over the shoulder of something with an arm: where the mouse points is where the arm goes, so this one
## doesn't swing round by itself.
func _chase_levers(v, vx: Transform3D, delta: float, jitter: Vector3) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(pitch, -1.15, 0.45))
	var target: Vector3 = vx.origin + Vector3(0, v.chase_high, 0) - b.x * float(v.chase_side)
	var want: Vector3 = target + b.z * float(v.chase_back)
	var q := PhysicsRayQueryParameters3D.create(target, want, 1)
	q.exclude = v._ray_exclude + [v._proxy.get_rid(), get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = target + (hit["position"] - target) * 0.92
	# (it goes where the machine goes at once, and only the turning and the pulling in are eased)
	var off := want - target
	_chase_at = off if _chase_pos == Vector3.INF else _chase_at.lerp(off, minf(1.0, delta * 14.0))
	_chase_pos = target + _chase_at
	var cx := Transform3D(b, _chase_pos) * Transform3D(Basis(), jitter)
	camera.transform = (Art.shown(self) * head.transform).affine_inverse() * cx
	camera.fov = lerpf(camera.fov, 63.0, minf(1.0, delta * 4.0))


## (the engine's slerp complains about two directions that are as good as the same)
static func _nearer(a: Vector3, b: Vector3, k: float) -> Vector3:
	return (a.lerp(b, k) if a.dot(b) > 0.995 else a.slerp(b, k)).normalized()


## Behind a plane: the view looks along the way it flies, up and down as well, and goes over the top with it.
func _chase_plane(v, delta: float, jitter: Vector3) -> void:
	var vx: Transform3D = Art.shown(v)
	var vb: Basis = vx.basis.orthonormalized()
	var look := wrapf(yaw - _ref, -PI, PI)
	if absf(v.speed) > 3.0 and Time.get_ticks_msec() * 0.001 - _look_t > 1.2:
		var k := minf(1.0, delta * 1.6)
		look = lerpf(look, 0.0, k)
		pitch = lerpf(pitch, -0.08, k)
		yaw = _ref + look
	var vel: Vector3 = v.linear_velocity if v.is_host else v.seen_velocity
	var to := -vb.z
	if v.altitude > 1.0 and vel.length() > 6.0:
		to = (to + vel.normalized() * 1.4).normalized()
	else:
		to = Vector3(to.x, to.y * 0.2, to.z).normalized()
	if _chase_pos == Vector3.INF:
		_fly_dir = Vector3(-vb.z.x, 0, -vb.z.z).normalized()
		_fly_up = Vector3.UP
		_fly_over = 0.0
	# over the top: what's up for the plane is up for you, until it's level again
	if absf(to.y) > 0.8 and v.altitude > 3.0:
		_fly_over = 1.0
	elif vb.y.y > 0.3 and absf(to.y) < 0.6:
		_fly_over -= delta * 3.0
	else:
		_fly_over -= delta * 0.35
	if _fly_dir.dot(to) > -0.98:
		_fly_dir = _nearer(_fly_dir, to, 1.0 - exp(-delta * 4.5))
	var up_to := vb.y if _fly_over > 0.0 else Vector3.UP
	if _fly_up.dot(up_to) > -0.98:
		_fly_up = _nearer(_fly_up, up_to, 1.0 - exp(-delta * 4.0))
	else:
		_fly_up = (_fly_up + vb.x * 0.1).normalized()
	var side := _fly_dir.cross(_fly_up)
	if side.length() < 0.05:
		side = vb.x
	side = side.normalized()
	var up := side.cross(_fly_dir).normalized()
	# (the mouse looks round it)
	var d := _fly_dir.rotated(up, look)
	side = d.cross(up).normalized()
	d = d.rotated(side, clampf((pitch + 0.08) * 0.9, -1.2, 0.8))
	up = side.cross(d).normalized()
	var dist: float = v.chase_back + clampf(absf(v.speed) / 30.0, 0.0, 2.0) * 1.0
	var target: Vector3 = vx * Vector3(0, v.hull_c.y, 0)
	var want := target - d * dist + up * dist * 0.24
	if v.altitude < 20.0:
		want.y = maxf(want.y, vx.origin.y - v.altitude + 1.2)
	var q := PhysicsRayQueryParameters3D.create(target, want, 1)
	q.exclude = v._ray_exclude + [v._proxy.get_rid(), get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = target + (hit["position"] - target) * 0.9
	# (it goes with the plane, and only sways a little behind it)
	var from := target if _chase_pos == Vector3.INF else _chase_at
	_chase_pos = want if _chase_pos == Vector3.INF else (_chase_pos + target - from).lerp(want, minf(1.0, delta * 9.0))
	_chase_at = target
	var cx := Transform3D(Basis.looking_at(d.rotated(side, -0.09), up), _chase_pos) * Transform3D(Basis(), jitter)
	camera.transform = (Art.shown(self) * head.transform).affine_inverse() * cx
	camera.fov = lerpf(camera.fov, 72.0 + clampf(absf(v.speed) - 20.0, 0.0, 30.0) * 0.3, minf(1.0, delta * 4.0))


func _update_model(delta: float) -> void:
	var here := Art.shown(self)
	var eyes_only := _from_inside()      # you see your own body, others (and the sun) see the mover
	var seated: bool = seat >= 0 and vehicle != null
	if not is_local:
		_face_yaw = yaw
	model.seen(not eyes_only)
	if own != null:
		own.visible = eyes_only
	if _swing >= 0.0:
		_swing += delta
		if _swing > 0.36:
			_swing = -1.0
	# bowled over: the others see them fly
	if stunned and not _was_stunned and not is_local and not seated:
		Ragdoll.drop(model, est_velocity.limit_length(6.0) + Vector3(0, 2.6, 0), 4.0, _up_again, 0.5)
	_was_stunned = stunned
	if model.still:
		if not stunned and model.has_meta("ragdoll") and is_instance_valid(model.get_meta("ragdoll")) and model.get_meta("ragdoll").t > 1.0:
			model.get_meta("ragdoll").rise()
		return
	_tilt = lerpf(_tilt, deg_to_rad(80) if stunned and is_local else 0.0, minf(1.0, delta * 8.0))
	_off = _off.move_toward(Vector3.ZERO, delta * 3.0)
	var k := 1.0
	var at: Transform3D
	if seated:
		# in a seat the body goes with the vehicle (it leans with a bicycle), wherever the eyes look
		k = vehicle.rider_scale
		var p: String = "ride" if vehicle.kind == "bike" else Cars.pose(vehicle.car_kind, seat) if vehicle.kind == "car" else String(vehicle.poses[seat]) if vehicle.kind == "boat" else ("drive" if seat == 0 else "along")
		if vehicle.kind == "ride":
			p = "drive" if seat == 0 else "whee" if vehicle.speed > 11.0 and vehicle.ride != "train" else "sit"
		model.act(p)
		model.twist = 0.0
		_aside = 0.0
		var looks := clampf(wrapf(_face_yaw - _heading(vehicle), -PI, PI), -1.1, 1.1) if not eyes_only else 0.0
		model.nod = clampf(pitch, -0.5, 0.4) if not eyes_only else 0.0
		model.glance(looks)
		at = vehicle.rider_frame() * Transform3D(Basis.from_scale(Vector3.ONE * k), (vehicle.seat_spots[seat] as Vector3) - Folk.eyes_in(p) * k)
	else:
		var vel := velocity if is_local else est_velocity
		var flat := Vector3(vel.x, 0, vel.z)
		var v := flat.length()
		var face := Basis(Vector3.UP, _face_yaw)
		_air = 0.0 if absf(vel.y) < 0.8 else _air + delta
		var aside := 0.0
		if v > 0.35:
			var ahead := -flat.dot(face.z)
			aside = clampf(atan2(flat.dot(face.x), absf(ahead)), -1.0, 1.0) * (1.0 if ahead > -0.2 * v else -1.0)
			_gone += v * delta * (1.0 if ahead > -0.2 * v else -1.0)
		_aside = lerpf(_aside, aside, 1.0 - exp(-delta * 9.0))
		var deep: float = Swim.SEA - here.origin.y
		var swims: bool = swim.on or swim.climbing > 0.0 if is_local else deep > Swim.SHALLOW + 0.05
		if swims:
			_swims(vel, deep, delta)
		elif chute or world.anchors.get("guns") != null and world.anchors["guns"].lying(peer_id) >= 0:
			model.act("whee")
		elif stunned or _air > 0.35:
			model.act("flail")
		elif v > 0.35:
			model.walk("run" if v > 2.9 else ("walk" if v > 1.2 else "stroll"), _gone)
		else:
			model.act("stand")
		model.twist = _aside
		model.nod = clampf(pitch, -0.7, 0.6)
		model.glance(0.0)
		at = Transform3D(Basis(Vector3.UP, _face_yaw - _aside) * Basis(Vector3.RIGHT, -_tilt), here.origin + _off)
		var flies: bool = not swims and v > 13.0 and _air > 0.15 and not stunned and -flat.dot(face.z) > 0.8 * v
		if flies:
			_lies = clampf(1.42 - asin(clampf(vel.y / vel.length(), -1.0, 1.0)), 0.1, 2.3)       # (head first)
		_wet = lerpf(_wet, _lies if swims or flies else 0.0, 1.0 - exp(-delta * 5.0))
		if absf(_wet) > 0.02:
			# (they turn about their eyes: those stay where they are)
			var b := Basis(Vector3.UP, _face_yaw) * Basis(Vector3.RIGHT, -_wet)
			at = Transform3D(b, here.origin + Vector3(0, EYE - 0.10 * minf(1.0, absf(_wet)), 0) - b * Vector3(0, EYE, 0) + _off)
		# a leg short: in hops; without either: on what one sits on
		var have: int = world.parts.legs(peer_id)
		_sunk = lerpf(_sunk, 0.74 if have == 0 else 0.0, 1.0 - exp(-delta * 9.0))
		if have < 2 and not swims:
			at.origin.y += -_sunk + (absf(sin(_gone * (4.2 if have == 1 else 7.0))) * (0.17 if have == 1 else 0.07) if v > 0.35 and is_on_floor_now() else 0.0)
		var cannon: int = world.anchors["guns"].lying(peer_id) if world.anchors.get("guns") != null else -1
		if cannon >= 0:
			at = world.anchors["guns"].bed(cannon)
	model.scale = Vector3.ONE
	model.global_transform = at
	_reach(model, here, seated, false)
	model._step(delta, 0.0)
	if own != null and own.visible:
		own.doing = model.doing
		own.phase = model.phase
		own.twist = model.twist
		# a little behind the eyes: nobody looks out of the middle of their own neck
		own.global_transform = at * Transform3D(Basis(), Vector3(0, 0, 0.05 if seated else 0.17))
		_reach(own, here, seated, true)
		own._step(delta, 0.0)


var _lies := 0.0

## The body of somebody in the water: treading it, doing the crawl on top of it, or frog kicks further down.
func _swims(vel: Vector3, deep: float, delta: float) -> void:
	var v := vel.length()
	var down := deep > EYE + 0.15
	_air = 0.0
	_aside = lerpf(_aside, 0.0, 1.0 - exp(-delta * 9.0))
	if swim.climbing > 0.0:
		_lies = 0.25
		model.act("climb")
		return
	if v < 0.55:
		_lies = 0.12
		_paddled += delta * 0.75
		model.walk("tread", _paddled)
		return
	_paddled += v * delta
	model.walk("frog" if down else "crawl", _paddled)
	var up := asin(clampf(vel.y / v, -1.0, 1.0)) if down else 0.0
	_lies = clampf(1.42 - up, 0.1, 2.9)


func _up_again(where: Vector3, _yaw: float) -> void:
	_off = (where - global_position).limit_length(4.0)
	_off.y = 0.0


## Where the hands go: to what they hold, onto the steering wheel, up when there's something to
## take, or out in front, fist first.
func _reach(f: Node3D, here: Transform3D, seated: bool, mine: bool) -> void:
	var l = null
	var r = null
	var item = world.item_by_id(grab_item) if grab_item >= 0 else null
	var eyes := Art.shown(camera) if mine else Transform3D(Basis(Vector3.UP, _face_yaw) * Basis(Vector3.RIGHT, pitch), here.origin + Vector3(0, EYE, 0))
	if item != null:
		var gp: Vector3 = Art.shown(item) * grab_local
		var side: Vector3 = Basis(Vector3.UP, _face_yaw) * Vector3(0.13, 0, 0)
		# on it, not in it
		var back: Vector3 = here.origin + Vector3(0, EYE - 0.3, 0) - gp
		gp += back.normalized() * minf(0.10, back.length() * 0.3)
		l = gp - side
		r = gp + side
	elif seated and (world.anchors.get("guns") == null or world.anchors["guns"].holds(peer_id) == "" or seat == 0):
		var g: Array = vehicle.grips() if seat == 0 else []
		if g.size() == 2:
			l = g[0]
			r = g[1]
	elif world.anchors.get("fishing") != null and world.anchors["fishing"].holds(peer_id) >= 0:
		var rod: Transform3D = world.anchors["fishing"].rod_xf(self, world.anchors["fishing"].holds(peer_id))
		l = rod * Vector3(0.01, -0.02, -0.30)
		r = rod * Vector3(0.0, -0.03, 0.02)
	elif world.anchors.get("guns") != null and world.anchors["guns"].holds(peer_id) != "" and world.anchors["guns"].lying(peer_id) < 0 and not (_swing >= 0.0):
		var g: Array = world.anchors["guns"].grips(self)
		l = g[0]
		r = g[1]
	elif beating and _swing >= 0.0 or is_local and world.anchors.get("strikers") != null and world.anchors["strikers"].lift >= 0.0:
		var m := mallet()
		l = m * Vector3(-0.02, 0.03, 0)
		r = m * Vector3(0.02, 0.26, 0)
	elif _swing >= 0.0:
		var out := sin(PI * pow(_swing / 0.36, 0.55))
		r = eyes * Vector3(0.21, -0.30, -0.30).lerp(Vector3(0.03, -0.12, -0.86), out)
		l = eyes * Vector3(-0.17, -0.27, -0.40)
	elif mine and (_hover_item != null or hover_loose() != null) and not stunned:
		var bob := Vector3(0, 0.012 * sin(_shake_t * 2.6), 0)
		l = eyes * (Vector3(-0.20, -0.30, -0.50) + bob)
		r = eyes * (Vector3(0.20, -0.30, -0.50) - bob)
	f.reach[0] = l
	f.reach[1] = r


func is_on_floor_now() -> bool:
	return is_on_floor() if is_local else _air <= 0.1


## Your own eyes (not the chase camera, not somebody else)?
func _from_inside() -> bool:
	return is_local and not chasing() and _lost_head() == null
