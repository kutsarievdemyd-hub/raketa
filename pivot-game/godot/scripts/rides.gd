extends Node3D
## The fun fair's Ferris wheel and carousel, and the ducks on Droppit Lake: slow, cosmetic and
## local (each peer turns its own, nothing here is synced or scored).

var wheel: Node3D = null  # the rims and spokes; turns about its local z
var wheel_r := 10.5
var wheel_speed := 0.11
var cabins: Array = []  # [node, angle]: hang from the rim, so they stay upright
var carousel: Node3D = null  # turns about y
var horses: Array = []  # [node, phase, base y]: bob up and down as it turns
var ducks: Node3D = null  # the ring of ducks turns slowly about y
var duck_list: Array = []  # [node, phase]
var solids: Array = []  # [body, node]: what one bumps into goes round with what one sees
var _t := 0.0


## What's solid of `node`, which moves: `boxes` [[middle, size, how it's turned]...] in its own space.
func solid(node: Node3D, boxes: Array) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_mask = 0
	b.set_meta("fixed", true)
	b.top_level = true
	for q in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = q[1]
		cs.shape = sh
		cs.transform = Transform3D(q[2] if q.size() > 2 else Basis(), q[0])
		b.add_child(cs)
	add_child(b)
	solids.append([b, node])


func _ready() -> void:
	_follow()


func _physics_process(_delta: float) -> void:
	if solids.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) < 90.0 * 90.0:
		_follow()


func _follow() -> void:
	for e in solids:
		(e[0] as Node3D).global_transform = (e[1] as Node3D).global_transform


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	# nobody near: no need to keep the far side of town turning
	if cam != null and cam.global_position.distance_to(global_position) > 260.0:
		return
	if wheel != null:
		wheel.rotation.z = _t * wheel_speed
		for cb in cabins:
			var a: float = cb[1] + _t * wheel_speed
			var n: Node3D = cb[0]
			n.position = Vector3(cos(a) * wheel_r, sin(a) * wheel_r, 0.0)
			n.rotation.z = sin(a * 2.0 + _t) * 0.04  # a little swing
	if carousel != null:
		carousel.rotation.y = _t * 0.45
		for h in horses:
			var n: Node3D = h[0]
			n.position.y = h[2] + sin(_t * 2.4 + h[1]) * 0.22
	if ducks != null:
		ducks.rotation.y = -_t * 0.08
		for d in duck_list:
			var n: Node3D = d[0]
			n.position.y = 0.06 + sin(_t * 1.7 + d[1]) * 0.015
			n.rotation.z = sin(_t * 1.3 + d[1]) * 0.06
