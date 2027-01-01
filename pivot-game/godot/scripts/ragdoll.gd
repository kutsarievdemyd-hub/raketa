## Somebody who has just been hit by something: for a few seconds their bones hang on rigid
## bodies. They fly, flop and roll down the street, lie there seeing stars, and get up again.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Self = preload("res://scripts/ragdoll.gd")
const Fx = preload("res://scripts/fx.gd")
const LAYER := 64
const MASK := 1 | 2 | 16
const MOST := 9              # that many at once; the one that has lain longest gets up for a new one
const LONGEST := 7.0

## bone, half-thickness, mass, the next joint (or a box), what it hangs on, how far it swings
const LIMBS := [
	[Folk.HIPS, 0.125, 13.0, Vector3(0.30, 0.20, 0.21), -1, 0.0],
	[Folk.CHEST, 0.13, 17.0, Vector3(0.34, 0.28, 0.22), Folk.HIPS, 0.55],
	[Folk.HEAD, 0.17, 6.0, null, Folk.CHEST, 0.65],
	[Folk.ARM_L, 0.052, 2.6, Folk.FORE_L, Folk.CHEST, 1.5], [Folk.FORE_L, 0.045, 2.0, Folk.HAND_L, Folk.ARM_L, 2.3],
	[Folk.ARM_R, 0.052, 2.6, Folk.FORE_R, Folk.CHEST, 1.5], [Folk.FORE_R, 0.045, 2.0, Folk.HAND_R, Folk.ARM_R, 2.3],
	[Folk.LEG_L, 0.075, 7.0, Folk.SHIN_L, Folk.HIPS, 0.95], [Folk.SHIN_L, 0.058, 4.5, Folk.FOOT_L, Folk.LEG_L, 2.2],
	[Folk.LEG_R, 0.075, 7.0, Folk.SHIN_R, Folk.HIPS, 0.95], [Folk.SHIN_R, 0.058, 4.5, Folk.FOOT_R, Folk.LEG_R, 2.2],
]
const ELBOWS := [Folk.FORE_L, Folk.FORE_R]
const KNEES := [Folk.SHIN_L, Folk.SHIN_R]

static var active: Array = []

var who: Node3D              # the Folk
var body := {}               # bone -> RigidBody3D
var t := 0.0
var calm := 0.0
var limp := 1.6              # how long they stay down at least
var done: Callable           # called with (where, yaw) when they get up
var up_as := "cower"         # how they get up
var _stars: Node3D
var _smooth := Node.PHYSICS_INTERPOLATION_MODE_INHERIT


## Lets go of `f`: it flies off at `vel` (m/s), tumbling. `done`: what happens when they're up. `run_over` (by a vehicle, which
## goes on at `vel`): {"low", "high": how much of that speed the feet get, and the head; "up", "side": m/s on top;
## "off": how far they're moved first, so that they're in front of it and not in it}.
static func drop(f: Node3D, vel: Vector3, spin: float, done_ := Callable(), limp_ := 1.6, run_over := {}) -> Node3D:
	if f.has_meta("ragdoll") and is_instance_valid(f.get_meta("ragdoll")):
		(f.get_meta("ragdoll") as Node3D).call("shove", vel)
		return f.get_meta("ragdoll")
	while active.size() >= MOST:
		var old: Node3D = active[0]
		for r in active:
			if r.t > old.t:
				old = r
		old.rise()
	var r: Node3D = Self.new()
	r.name = "Ragdoll"
	r.top_level = true
	r.who = f
	r.done = done_
	r.limp = limp_
	f.get_parent().add_child(r)
	r._build(vel, spin, run_over)
	return r


func _build(vel: Vector3, spin: float, run_over: Dictionary) -> void:
	active.append(self)
	who.set_meta("ragdoll", self)
	var sk: Skeleton3D = who.sk
	sk.force_update_all_bone_transforms()
	who.still = true
	var base := Art.shown(who) if who.is_inside_tree() else who.global_transform
	base.basis = base.basis.orthonormalized()
	base.origin += run_over.get("off", Vector3.ZERO)
	_smooth = who.physics_interpolation_mode
	who.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var size: float = who.size
	var g := {}
	for i in Folk.BONES:
		var p := base * sk.get_bone_global_pose(i)
		p.basis = p.basis.orthonormalized()
		g[i] = p
	var out := Vector3(vel.x, 0, vel.z).normalized()
	var axis := Vector3.UP.cross(out) if out.length() > 0.5 else Vector3.RIGHT
	for l in LIMBS:
		var i: int = l[0]
		var b := RigidBody3D.new()
		b.collision_layer = LAYER
		b.collision_mask = MASK
		b.mass = l[2]
		b.linear_damp = 0.05
		b.angular_damp = 1.6
		b.continuous_cd = vel.length() > 14.0
		b.set_meta("folk", who)
		var pm := PhysicsMaterial.new()
		pm.friction = 0.75
		pm.bounce = 0.12
		b.physics_material_override = pm
		var cs := CollisionShape3D.new()
		var r: float = l[1] * size
		if l[3] is Vector3:
			var bx := BoxShape3D.new()
			bx.size = l[3] * size
			cs.shape = bx
			cs.position = Vector3(0, 0.03 if i == Folk.HIPS else 0.13, 0) * size
		elif l[3] == null:
			var sp := SphereShape3D.new()
			sp.radius = r * float(who.meta.get("head", 1.0))
			cs.shape = sp
			cs.position = Vector3(0, 0.19, 0) * size
		else:
			var to: Vector3 = sk.get_bone_rest(l[3]).origin
			var cap := CapsuleShape3D.new()
			cap.radius = r
			var ext := 0.13 * size if i in ELBOWS else (0.06 * size if i in KNEES else 0.0)
			cap.height = maxf(to.length() + ext + r, r * 2.05)
			cs.shape = cap
			var up := to.normalized()
			cs.basis = Basis(Quaternion(Vector3.DOWN, up))
			cs.position = up * (to.length() + ext) * 0.5
		b.add_child(cs)
		b.top_level = true
		add_child(b)
		b.global_transform = g[i]
		# what's low is hit first: they go over
		var h: float = clampf((b.global_position.y - base.origin.y) / (1.7 * size), 0.0, 1.0)
		b.linear_velocity = vel * lerpf(1.12, 0.80, h) + axis.cross(Vector3.UP) * 0.0
		b.angular_velocity = axis * -spin * randf_range(0.6, 1.2) + Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)) * minf(spin, 3.0)
		if not run_over.is_empty():
			# (all of them turns at once about the shins, like something that's had its feet taken away)
			var flat := Vector3(vel.x, 0, vel.z)
			var low: float = run_over["low"]
			var high: float = run_over["high"]
			b.linear_velocity = flat * lerpf(low, high, h) + Vector3(0, float(run_over["up"]) * lerpf(1.2, 0.85, h), 0) + (run_over["side"] as Vector3)
			b.angular_velocity = axis * -(low - high) * flat.length() / (1.7 * size) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		Art.smooth(b)
		body[i] = b
	for l in LIMBS:
		if l[4] < 0:
			continue
		var i: int = l[0]
		var up: int = l[4]
		var at: Transform3D = g[i]
		var along: Vector3 = at.basis * (sk.get_bone_rest(l[3]).origin if l[3] is int else Vector3.UP)
		along = along.normalized()
		var j: Joint3D
		if i in ELBOWS or i in KNEES:
			var h := HingeJoint3D.new()
			var ax: Vector3 = (g[up] as Transform3D).basis * Vector3.RIGHT
			ax = (ax - along * ax.dot(along)).normalized()
			h.basis = Basis(along, ax.cross(along), ax).orthonormalized()
			var above: Vector3 = ((g[up] as Transform3D).basis * sk.get_bone_rest(i).origin).normalized()
			var bent := acos(clampf(above.dot(along), -1.0, 1.0))
			h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
			# (the angle grows the way a knee goes: backwards)
			if i in KNEES:
				h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -(l[5] - bent))
				h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, bent)
			else:
				h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -bent)
				h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, l[5] - bent)
			j = h
		else:
			var c := ConeTwistJoint3D.new()
			var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
			c.basis = Basis(along, side.cross(along), side).orthonormalized()
			c.swing_span = l[5]
			c.twist_span = 0.5
			j = c
		j.top_level = true
		add_child(j)
		j.global_transform = Transform3D(j.basis, at.origin)
		j.node_a = j.get_path_to(body[up])
		j.node_b = j.get_path_to(body[i])
	who.act("flail")
	who.open_wide(1.2)


## Hit again while down.
func shove(vel: Vector3) -> void:
	for i in body:
		body[i].linear_velocity += vel * randf_range(0.6, 0.9)
	t = minf(t, 0.6)
	calm = 0.0


func _physics_process(delta: float) -> void:
	t += delta
	var h: RigidBody3D = body[Folk.HIPS]
	if h.global_position.y < SEA + 1.0:
		_afloat(delta)
	if h.linear_velocity.length() < 0.55 and (body[Folk.CHEST] as RigidBody3D).linear_velocity.length() < 0.7:
		calm += delta
	else:
		calm = maxf(0.0, calm - delta * 0.5)
	if h.global_position.y < -6.0 or not is_instance_valid(who):
		rise()
	elif t > limp and (calm > 0.7 or t > LONGEST):
		rise()


const SEA := -1.2
var _wet := false

## In the sea they float on their backs, more or less, and bob.
func _afloat(delta: float) -> void:
	for i in body:
		var b: RigidBody3D = body[i]
		var d: float = SEA - 0.05 - b.global_position.y
		if d <= 0.0:
			continue
		if not _wet:
			_wet = true
			var w = get_tree().get_first_node_in_group("world")
			if w != null and b.linear_velocity.length() > 3.0:
				Fx.splash(w.level_root, Vector3(b.global_position.x, SEA, b.global_position.z), 0.8)
				w.sfx.play_at("splash", b.global_position, -5.0, randf_range(0.9, 1.15))
		b.linear_velocity = b.linear_velocity * exp(-delta * 2.2) + Vector3(0, (9.8 + clampf(d, 0.0, 1.2) * 14.0) * delta, 0)
		b.angular_velocity *= exp(-delta * 2.0)


func _process(delta: float) -> void:
	if not is_instance_valid(who):
		return
	_copy()
	if t > 0.5 and _stars == null:
		_stars = _ring_of_stars()
		add_child(_stars)
	if _stars != null:
		var hd: Transform3D = body[Folk.HEAD].get_global_transform_interpolated()
		_stars.global_position = hd * (Vector3(0, 0.36, 0) * who.size) + Vector3(0, 0.12, 0)
		_stars.rotate_y(delta * 5.0)


## The bones are where the bodies are; the person itself stays with the hips.
func _copy() -> void:
	var sk: Skeleton3D = who.sk
	var hx: Transform3D = body[Folk.HIPS].get_global_transform_interpolated()
	var to := Transform3D(Basis(), hx.origin - sk.get_bone_rest(Folk.HIPS).origin)
	who.global_transform = to
	sk.set_bone_pose_position(Folk.HIPS, sk.get_bone_rest(Folk.HIPS).origin)
	var q := {}
	for l in LIMBS:
		var i: int = l[0]
		var gq: Quaternion = (body[i].get_global_transform_interpolated() as Transform3D).basis.get_rotation_quaternion()
		q[i] = gq
		var lq: Quaternion = gq if l[4] < 0 else (q[l[4]] as Quaternion).inverse() * gq
		sk.set_bone_pose_rotation(i, lq)
		who._q[i] = lq
	who._hip = Vector3.ZERO


## Up again, where they came to lie.
func rise() -> void:
	if not active.has(self):
		return
	active.erase(self)
	if is_instance_valid(who):
		_copy()
		who.remove_meta("ragdoll")
		var h: Transform3D = body[Folk.HIPS].global_transform
		# they get up facing the way their chest looked, or away from it if they lie on their back
		var f := -h.basis.z
		if absf(f.y) > 0.7:
			f = h.basis.y * signf(f.y)
		f.y = 0.0
		f = f.normalized() if f.length() > 0.05 else Vector3.FORWARD
		var ground := h.origin
		var from := h.origin + Vector3(0, 0.3, 0)
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -3.0, 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		ground.y = hit["position"].y if not hit.is_empty() else h.origin.y - 0.15
		var yaw := atan2(-f.x, -f.z)
		var up := Transform3D(Basis(Vector3.UP, yaw), ground)
		who._q[Folk.HIPS] = (up.basis.inverse() * h.basis).get_rotation_quaternion()
		who._hip = up.affine_inverse() * h.origin - who.sk.get_bone_rest(Folk.HIPS).origin
		who.global_transform = up
		who.still = false
		who.act(up_as)
		who.quick = 5.0
		who.physics_interpolation_mode = _smooth
		who.reset_physics_interpolation()
		who._apply(0.0, false)
		if done.is_valid():
			done.call(ground, yaw)
	queue_free()


func _exit_tree() -> void:
	active.erase(self)


static var _star_mat: StandardMaterial3D

static func _ring_of_stars() -> Node3D:
	if _star_mat == null:
		_star_mat = StandardMaterial3D.new()
		_star_mat.albedo_color = Color("#FFD23F")
		_star_mat.emission_enabled = true
		_star_mat.emission = Color("#FFB800")
		_star_mat.emission_energy_multiplier = 0.9
	var ring := Node3D.new()
	for i in 4:
		var a := TAU * i / 4.0
		var st := MeshInstance3D.new()
		st.mesh = _star()
		st.material_override = _star_mat
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.position = Vector3(cos(a) * 0.27, 0.03 * (i % 2), sin(a) * 0.27)
		st.rotation.y = -a + PI / 2
		ring.add_child(st)
	return ring


static var _star_mesh: ArrayMesh

static func _star() -> ArrayMesh:
	if _star_mesh != null:
		return _star_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [1.0, -1.0]:
		for i in 10:
			var a0 := TAU * i / 10.0 + PI / 2
			var a1 := TAU * (i + 1) / 10.0 + PI / 2
			var r0 := 0.075 if i % 2 == 0 else 0.032
			var r1 := 0.032 if i % 2 == 0 else 0.075
			var p := [Vector3(0, 0, 0.022 * s), Vector3(cos(a0) * r0, sin(a0) * r0, 0), Vector3(cos(a1) * r1, sin(a1) * r1, 0)]
			if s > 0.0:
				p = [p[0], p[2], p[1]]
			for v in p:
				st.add_vertex(v)
	st.generate_normals()
	_star_mesh = st.commit()
	return _star_mesh
