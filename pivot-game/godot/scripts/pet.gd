## A dog or a cat (assets/folk/dog_*.res, cat_*.res, made by tools/folk_pets.py): four legs that
## trot, a tail with a mind of its own, a tongue. Whoever puts one somewhere says how far it has
## come (`walk`) or what it does (`act`: stand, sit, lie, sniff, scared); it moves by itself then.
extends Node3D

const Folk = preload("res://scripts/folk.gd")
const Self = preload("res://scripts/pet.gd")
const DOGS := ["dog_gold", "dog_corgi", "dog_sausage", "dog_poodle"]
const COATS := {"dog_gold": ["#C98F4E", "#E3BE84", "#5A3A22", "#26201C", "#EFE3CC"], "dog_corgi": ["#D08B42", "#C2703A", "#3A2A20"],
	"dog_sausage": ["#6B3E22", "#2A1D16", "#A85F30"], "dog_poodle": ["#F4F0E8", "#D9B48A", "#3A302C", "#C9C4BC"],
	"cat_grey": ["#8A8478", "#D98A3E", "#2B2826", "#E8E2D4", "#B8A890"]}

enum {TAIL = 19}
const LEGS := [[Folk.ARM_L, 0.0], [Folk.LEG_R, 0.04], [Folk.ARM_R, 0.5], [Folk.LEG_L, 0.54]]

var kind := ""
var sk: Skeleton3D
var mi: MeshInstance3D
var doing := "stand"
var dist := 0.0              # metres it has come
var pace := 0.0              # m/s, for how high it steps
var happy := 0.6             # how hard the tail wags
var watching: Node3D = null
var _t := 0.0
var _hip := Vector3.ZERO
var _rest: Array = []
var _leg := 0.3
var _blink := 2.0
var _bark := 0.0


static func make(k: String, looks := 0) -> Node3D:
	var p: Node3D = Self.new()
	p._setup(k, looks)
	return p


func _setup(k: String, looks: int) -> void:
	kind = k
	name = k
	var b := Folk.book(k)
	sk = Skeleton3D.new()
	# (it asks about its modifiers every frame otherwise: there are fifteen hundred of these, and none has any)
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.name = "Bones"
	var at: Array = b["at"]
	_at = at
	var bones: Array = b["mesh"].get_meta("bones")
	for i in at.size():
		sk.add_bone("b%d" % i)
		var up := int(bones[i][1])
		if up >= 0:
			sk.set_bone_parent(i, up)
		_rest.append(at[i] - (at[up] if up >= 0 else Vector3.ZERO))
		sk.set_bone_rest(i, Transform3D(Basis(), _rest[i]))
	sk.reset_bone_poses()
	add_child(sk)
	mi = MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = b["mesh"]
	mi.skin = b["skin"]
	mi.visibility_range_end = 90.0
	mi.set_meta("no_dent", true)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	if b["shade"] != null:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sh := MeshInstance3D.new()
		sh.name = "Shade"
		sh.mesh = b["shade"]
		sh.skin = b["skin"]
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sh.visibility_range_end = 60.0
		sh.set_meta("no_dent", true)
		sk.add_child(sh)
		sh.skeleton = NodePath("..")
	_leg = (at[Folk.HIPS] as Vector3).y
	_t = float(looks % 311) * 0.77
	set_meta("bubble_h", _leg + 0.55)
	if looks != 0 and COATS.has(k):
		var c: Array = COATS[k]
		mi.set_instance_shader_parameter("hair_k", Folk._k(b["meta"]["base"]["hair"], c[(looks / 3) % c.size()]))


func act(what: String) -> void:
	doing = what


func walk(d: float, v: float) -> void:
	doing = "walk"
	dist = d
	pace = v


## A bark: the head goes up, the mouth opens.
func bark() -> void:
	_bark = 0.42


# one leg after the other: [upper bone, when in the cycle it steps, hind?]
var _body := 0.0             # how far the trunk leans back (about x), and the chest on it
var _bend := 0.0
var _paws: Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]   # where the four are off their places
var _head := Vector3.ZERO
var _at: Array = []


static func _ang(v: Vector3) -> float:
	return atan2(v.z, v.y)


static func _swing(v: Vector3, a: float) -> Vector3:
	return Vector3(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a))


## Bends leg `l` so its ankle comes to `to`: the joints all turn about x.
func _place(l: int, hind: bool, from: Vector3, up: float, to: Vector3, flat: float) -> void:
	var r1: Vector3 = _rest[l + 1]
	var r2: Vector3 = _rest[l + 2]
	var l1 := Vector2(r1.y, r1.z).length()
	var l2 := Vector2(r2.y, r2.z).length()
	var d := to - from
	var far := clampf(Vector2(d.y, d.z).length(), absf(l1 - l2) + 0.004, l1 + l2 - 0.0004)
	var alpha := acos(clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0))
	# (the knee of a hind leg points forwards, the elbow back)
	var a1 := _ang(d) + (alpha if hind else -alpha)
	var knee := Vector3(0, cos(a1), sin(a1)) * l1
	var a2 := _ang(d.normalized() * far - knee)
	var g1 := a1 - _ang(r1)
	var g2 := a2 - _ang(r2)
	sk.set_bone_pose_rotation(l, Quaternion(Vector3.RIGHT, g1 - up))
	sk.set_bone_pose_rotation(l + 1, Quaternion(Vector3.RIGHT, g2 - g1))
	sk.set_bone_pose_rotation(l + 2, Quaternion(Vector3.RIGHT, flat - g2))


func step(delta: float) -> void:
	_t += delta
	_bark = maxf(0.0, _bark - delta)
	var k := 1.0 - exp(-delta * 9.0)
	var hip := Vector3.ZERO
	var body := 0.0
	var bend := 0.0
	var tilt := 0.0
	var paws: Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var toes: Array = [0.0, 0.0, 0.0, 0.0]
	var head := Vector3(0.05 * sin(_t * 0.7), 0.25 * sin(_t * 0.43) * sin(_t * 0.19), 0.0)
	var hy: float = (_at[Folk.HIPS] as Vector3).y
	var fat: float = hy - (_at[Folk.LEG_L] as Vector3).y + hy * 0.24
	var d: float = (_at[Folk.HIPS] as Vector3).z - (_at[Folk.ARM_L] as Vector3).z
	var going := doing == "walk"
	if going:
		var fast := clampf(pace / (_leg * 6.0), 0.4, 1.5)
		var way := _leg * (1.5 + 1.1 * fast)           # metres a cycle
		var ph := dist / way
		var half := way * 0.5 * 0.5                    # a paw is down for half of it
		for i in 4:
			var f := fposmod(ph + float(LEGS[i][1]), 1.0)
			if f < 0.5:
				paws[i] = Vector3(0, 0, lerpf(-half, half, f * 2.0))
			else:
				var u := (f - 0.5) * 2.0
				paws[i] = Vector3(0, sin(u * PI) * _leg * 0.20, lerpf(half, -half, u * u * (3.0 - 2.0 * u)))
				toes[i] = sin(u * PI) * -0.8
		hip.y = (absf(sin(ph * TAU)) * 0.10 - 0.09) * _leg
		body = 0.03 * sin(ph * TAU * 2.0)
		tilt = 0.05 * sin(ph * TAU)
		head = Vector3(0.05 * sin(ph * TAU * 2.0), 0.06 * sin(ph * TAU * 0.5), 0)
	else:
		match doing:
			"sit":
				var low := fat * 0.95
				var sh: float = (_at[Folk.ARM_L] as Vector3).y
				body = minf(asin(clampf((sh * 0.97 - low) / d, 0.05, 1.0)), 0.86)
				hip.y = low - hy
				var fwd: float = -d * cos(body) + d                     # (the shoulders come back over the paws)
				for i in 4:
					if LEGS[i][0] >= Folk.LEG_L:
						paws[i] = Vector3(0, -(_at[Folk.FOOT_L] as Vector3).y * 0.55, -minf(d * 0.42, _leg * 0.45))
						toes[i] = 1.25
					else:
						paws[i] = Vector3(0, 0, fwd * 0.75)
				head.x -= body * 0.75
			"lie":
				hip.y = fat * 0.95 - hy
				for i in 4:
					var ankle: float = (_at[int(LEGS[i][0]) + 2] as Vector3).y
					paws[i] = Vector3(0, -ankle * 0.55, -_leg * (0.75 if LEGS[i][0] < Folk.LEG_L else 0.30))
					toes[i] = 1.2
			"sniff":
				body = -0.13
				bend = -0.12
				hip.y = -0.03 * _leg
				head = Vector3(-0.95 + 0.10 * sin(_t * 9.0), 0.3 * sin(_t * 1.1), 0)
			"scared":
				hip.y = -0.22 * _leg
				body = -0.06
				head = Vector3(-0.35, 0.05 * sin(_t * 40.0), 0)
	if is_instance_valid(watching) and doing != "sniff":
		var l := global_transform.affine_inverse() * watching.global_position
		l.y += 1.4 - _leg - 0.2
		if l.length() < 7.0:
			var yaw := atan2(-l.x, -l.z)
			if absf(yaw) < 1.5:
				head = Vector3(clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.4, 0.7) - body * 0.75, yaw * 0.8, 0.16 * sin(_t * 0.6))
	if _bark > 0.0:
		head.x += 0.35 * sin(_bark / 0.42 * PI)
	_hip = _hip.lerp(hip, k)
	_body = lerpf(_body, body, k)
	_bend = lerpf(_bend, bend, k)
	_head = _head.lerp(head, k)
	var hp: Vector3 = _rest[Folk.HIPS] + _hip
	sk.set_bone_pose_position(Folk.HIPS, hp)
	sk.set_bone_pose_rotation(Folk.HIPS, Quaternion.from_euler(Vector3(_body, 0, tilt)))
	sk.set_bone_pose_rotation(Folk.CHEST, Quaternion(Vector3.RIGHT, _bend))
	sk.set_bone_pose_rotation(Folk.HEAD, Quaternion.from_euler(_head))
	var cp := hp + _swing(_rest[Folk.CHEST], _body)
	for i in 4:
		var l: int = LEGS[i][0]
		var hind := l >= Folk.LEG_L
		_paws[i] = paws[i] if going and _paws[i].distance_to(paws[i]) < 0.12 else (_paws[i] as Vector3).lerp(paws[i], k)
		var turned := _body if hind else _body + _bend
		var from: Vector3 = (hp if hind else cp) + _swing(_rest[l], turned)
		_place(l, hind, from, turned, (_at[l + 2] as Vector3) + (_paws[i] as Vector3), toes[i])
	# the tail
	var wag := happy * (0.55 if doing != "scared" else 0.0)
	if kind.begins_with("cat"):
		sk.set_bone_pose_rotation(TAIL, Quaternion.from_euler(Vector3(-_body * 0.95 + 0.12 * sin(_t * 0.9), 0.35 * sin(_t * 1.3), 0)))
	else:
		var down := 1.1 if doing == "scared" else -_body * 0.9
		sk.set_bone_pose_rotation(TAIL, Quaternion.from_euler(Vector3(down, wag * sin(_t * (10.0 + 6.0 * happy)), 0)))
	# panting (a dog), and a blink now and then
	var pant := 0.10 + 0.05 * sin(_t * 16.0) if not kind.begins_with("cat") else 0.0
	if _bark > 0.0:
		pant = 0.55
	sk.set_bone_pose_rotation(Folk.MOUTH, Quaternion(Vector3.RIGHT, -pant))
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.5, 5.0)
	sk.set_bone_pose_rotation(Folk.LIDS, Quaternion.IDENTITY)
	sk.set_bone_pose_scale(Folk.LOOK, Vector3(1.0, 0.1 if _blink < 0.0 else 1.0, 1.0))
