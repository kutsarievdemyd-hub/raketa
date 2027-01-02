## Online: keeps a guest's street the same as the host's.
## Where the cars of the traffic are, the host says (traffic.gd's news). Shoved and wrecked cars end up
## where the host's did. What gets knocked down, the host says. And somebody who joins late finds the
## town the way the others have left it.
extends Node

const Smash = preload("res://scripts/smash.gd")
const Crash = preload("res://scripts/crash.gd")

const EVERY := 6       # ticks between updates (ten a second)
const WRECK := 1000    # a wreck's number: this plus the one it had in the traffic

var world
var _tick := 0
var _turn := 0
var _log: Array = []                 # host: [event, args] that changed the town for good
var _down := PackedInt32Array()      # host: the street things knocked down so far
var _fresh := PackedFloat32Array()   # host: ...in this tick (index, velocity), to be told
var _bodies: Dictionary = {}         # number -> car body (parked ones, and wrecks)
var _want: Dictionary = {}           # guest: number -> where the host has it


## A new town: the parked cars get their numbers (they're built in the same order everywhere).
func town_built() -> void:
	_log.clear()
	_down.clear()
	_fresh.clear()
	_bodies.clear()
	_want.clear()
	var i := 0
	for b in get_tree().get_nodes_in_group("parked_cars"):
		_bodies[i] = b
		b.no = i
		i += 1


func add_wreck(id: int, body: RigidBody3D) -> void:
	_bodies[WRECK + id] = body
	body.no = WRECK + id


## Every peer: that wreck has been towed away.
func tow(no: int) -> void:
	var b = body_no(no)
	_bodies.erase(no)
	_want.erase(no)
	if b != null:
		b.queue_free()
	if world.boom != null:
		world.boom.forget("s%d" % no)


func body_no(no: int) -> RigidBody3D:
	var b = _bodies.get(no)
	return b if b != null and is_instance_valid(b) else null


## Every peer: something ran into car number `no`, or it into something (crash.gd): from `xf` on it goes at `vel`,
## with a dent where it was hit.
func shunt(no: int, xf: Transform3D, vel: Vector3, spin: Vector3, at: Vector3, n: Vector3, dv: float, deep: float, wide: float, seed: int) -> void:
	var b = body_no(no)
	if b == null:
		return
	if not multiplayer.is_server():
		for v in world.vehicles:
			if v != null and is_instance_valid(v):
				Crash.disarm(v, b)
		b.global_transform = xf
	b.hit(at, n * dv, dv, seed, deep, wide)
	b.shove(vel, spin)
	b.add_to_group("cars_moved")


## Host: a street thing came down (see smash.gd).
func smashed(idx: int, vel: Vector3) -> void:
	if not multiplayer.is_server():
		return
	_down.append(idx)
	if not world._ready_peers.is_empty():
		_fresh.append_array([float(idx), vel.x, vel.y, vel.z])


## Host: something that has to be done again in a latecomer's town.
func note(ev: String, args: Array) -> void:
	_log.append([ev, args])
	if ev == "tdent":
		# (dents: the last couple of dozen make the point)
		var dents := _log.filter(func(e): return e[0] == "tdent")
		if dents.size() > 24:
			_log.erase(dents[0])


func _physics_process(_delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(_delta)
	Net.slow(t0, "street tick", 6.0)


func _do_physics_process(_delta: float) -> void:
	if world == null:
		return
	if not multiplayer.is_server():
		_follow()
		return
	if world._ready_peers.is_empty():
		return
	if not _fresh.is_empty():
		for peer in world._ready_peers:
			_s_down.rpc_id(peer, _fresh)
		_fresh = PackedFloat32Array()
	_tick += 1
	if _tick % EVERY != 0:
		return
	_turn += 1
	var tr = world.anchors.get("traffic")
	var news: PackedByteArray = tr.news(_turn) if tr != null else PackedByteArray()
	var moved := PackedFloat32Array()
	for no in _bodies.keys():
		var b = _bodies[no]
		if not is_instance_valid(b):
			_bodies.erase(no)
			continue
		if not b.sleeping:
			b.set_meta("shoved", true)
		elif not b.has_meta("shoved") or no % 16 != _turn % 16:
			continue   # (at rest: now and then will do, in case an update got lost)
		var p: Vector3 = b.global_position
		var q: Quaternion = b.global_basis.get_rotation_quaternion()
		moved.append_array([float(no), p.x, p.y, p.z, q.x, q.y, q.z, q.w])
		if moved.size() >= 8 * 20:
			break
	if news.is_empty() and moved.is_empty():
		return
	for peer in world._ready_peers:
		_s_street.rpc_id(peer, news, moved)


## A guest: where the officers on foot are (police.gd).
@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _s_beat(news: PackedByteArray) -> void:
	if world != null and world.police != null:
		world.police.take_news(news)


## Host: everything that happened before mover `id` came.
func catch_up(id: int) -> void:
	if not _down.is_empty():
		_s_gone.rpc_id(id, _down)
	for e in _log:
		# (one more argument: it happened a while ago, so no dust and no noise)
		if e[0] != "boom":
			world._s_event.rpc_id(id, e[0], e[1] + [true] if e[0] in ["cut", "glass", "sold"] else e[1])
	for no in _bodies.keys():
		var b = _bodies[no]
		if no >= WRECK and is_instance_valid(b):
			if b.has_meta("sent"):
				world._s_event.rpc_id(id, "sent", b.get_meta("sent"))
			world._s_event.rpc_id(id, "wreck", [no - WRECK, b.global_transform])
	for e in _log:
		if e[0] == "boom":
			world._s_event.rpc_id(id, "boom", e[1] + [true])
	for it in world.items:
		if it.strapped:
			world._s_event.rpc_id(id, "strap", [it.item_id, true, false])
	if world.anchors.has("air"):
		for e in world.anchors["air"].news():
			world._s_event.rpc_id(id, "air", e)
	if world.anchors.get("crates") != null:
		world._event_to(id, "claw", world.anchors["crates"].tidings())
	if world.anchors.get("treasure") != null:
		world._event_to(id, "spade", world.anchors["treasure"].tidings())
	if world.anchors.get("favours") != null:
		for e in world.anchors["favours"].tidings():
			world._event_to(id, "favour", e)
	if world.anchors.has("trains"):
		for e in world.anchors["trains"].news():
			world._s_event.rpc_id(id, "rail", e)
	if world.anchors.has("lift"):
		for e in world.anchors["lift"].news():
			world._event_to(id, "lift", e + [true])
	if world.anchors.has("woods"):
		for e in world.anchors["woods"].news():
			world._s_event.rpc_id(id, "timber", e + [false])
	var tr = world.anchors.get("traffic")
	if tr != null:
		tr.tell_all()
		for e in tr.changed():
			world._s_event.rpc_id(id, e[0], e[1])


@rpc("authority", "reliable")
func _s_down(a: PackedFloat32Array) -> void:
	for k in range(0, a.size() - 3, 4):
		var idx := int(a[k])
		if idx >= 0 and idx < Smash.items.size():
			Smash.smash(world, idx, Vector3(a[k + 1], a[k + 2], a[k + 3]))


@rpc("authority", "reliable")
func _s_gone(a: PackedInt32Array) -> void:
	for idx in a:
		Smash.gone(idx)


@rpc("authority", "unreliable_ordered", "call_remote", 1)
func _s_street(news: PackedByteArray, moved: PackedFloat32Array) -> void:
	var tr = world.anchors.get("traffic") if world != null else null
	if tr != null:
		tr.take_news(news)
	for k in range(0, moved.size() - 7, 8):
		_want[int(moved[k])] = Transform3D(Basis(Quaternion(moved[k + 4], moved[k + 5], moved[k + 6], moved[k + 7]).normalized()),
			Vector3(moved[k + 1], moved[k + 2], moved[k + 3]))


## Guest: our own copies of the shoved cars got pushed too, more or less the same way; they slide
## over the rest of the way to where the host's are.
func _follow() -> void:
	for no in _want.keys():
		var b = _bodies.get(no)
		if b == null or not is_instance_valid(b):
			_want.erase(no)
			continue
		var to: Transform3D = _want[no]
		var at: Transform3D = b.global_transform
		var off := at.origin.distance_to(to.origin)
		if off < 0.05 and at.basis.get_rotation_quaternion().angle_to(to.basis.get_rotation_quaternion()) < 0.03:
			_want.erase(no)
			continue
		b.global_transform = to if off > 15.0 else at.interpolate_with(to, 0.15)
		b.linear_velocity *= 0.9
		b.angular_velocity *= 0.9
