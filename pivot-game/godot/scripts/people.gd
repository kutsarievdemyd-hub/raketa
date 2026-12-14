## Pedestrians: waddle around the blocks on the sidewalks, step aside for nobody, and get
## bowled over (cartoon-style) if the truck clips them. Purely cosmetic and local to each
## peer: positions come from the synced clock, so everyone sees roughly the same crowd.
extends Node3D

const MODELS := ["ped_business", "ped_jogger", "ped_granny", "ped_kid", "ped_dog"]
const INSET := 1.9  # walking line, metres inside the curb
const BUMP_LINES := ["HEY!", "I'm WALKING here!", "Excuse YOU.", "Watch it, furniture boy!", "My coffee!!", "Rude."]
const HIT_LINES := ["AAAAAA!", "MY HIP!", "I'M SUING!", "Not again...", "Worth it."]

var world: Node
var walkers: Array = []


func add_loop(block: Rect2, count: int, rng: RandomNumberGenerator) -> void:
	var r := block.grow(-INSET)
	var path: Array = [Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y),
		Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y), Vector3(r.position.x, 0, r.position.y)]
	var cum: Array = [0.0]
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = cum[cum.size() - 1]
	for k in count:
		var kind: String = MODELS[rng.randi() % MODELS.size()]
		var holder := Node3D.new()
		var m: Node3D = load("res://assets/models/%s.glb" % kind).instantiate()
		holder.add_child(m)
		add_child(holder)
		var spd := rng.randf_range(1.1, 1.6)
		if kind == "ped_jogger":
			spd = rng.randf_range(2.6, 3.2)
		elif kind == "ped_granny":
			spd = 0.7
		walkers.append({
			"node": holder, "model": m, "path": path, "cum": cum, "len": total,
			"s0": rng.randf() * total, "dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": spd,
			"lag": 0.0, "down": -1.0, "say_cd": 0.0, "phase": rng.randf() * TAU,
		})
	for w in walkers:
		_place(w, 0.0, 0.0)


func _sample(w: Dictionary, s: float) -> Vector3:
	var total: float = w["len"]
	s = fposmod(s, total)
	var cum: Array = w["cum"]
	var path: Array = w["path"]
	for i in range(1, cum.size()):
		if s <= cum[i]:
			var seg: float = cum[i] - cum[i - 1]
			var f: float = 0.0 if seg <= 0.0 else (s - cum[i - 1]) / seg
			return (path[i - 1] as Vector3).lerp(path[i], f)
	return path[0]


func _place(w: Dictionary, t: float, delta: float) -> void:
	var s: float = w["s0"] + (t * w["speed"] - w["lag"]) * w["dir"]
	var p := _sample(w, s)
	var ahead := _sample(w, s + 0.8 * w["dir"])
	var d := ahead - p
	var node: Node3D = w["node"]
	var m: Node3D = w["model"]
	if d.length() > 0.01:
		var yaw := atan2(-d.x, -d.z)
		node.rotation.y = lerp_angle(node.rotation.y, yaw, minf(1.0, delta * 8.0))
	node.position = p
	# waddle
	var ph: float = t * w["speed"] * 5.0 + w["phase"]
	m.position.y = absf(sin(ph)) * 0.06
	m.rotation.z = sin(ph) * 0.07


var _item_prev: Dictionary = {}
const THROWN_LINES := ["WHO THREW THAT?!", "I'M CALLING THE COPS!", "WAS THAT A LAMP?!", "MY HIP!", "UNBELIEVABLE.", "THIS CITY, I SWEAR"]


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var cam := get_viewport().get_camera_3d()
	var t: float = world.time
	# things flying through the air (velocity from positions, so clients see the same)
	var flying: Array = []
	if _item_prev.size() > 4 * maxi(1, world.items.size()):
		_item_prev.clear()  # a restart replaced the items
	for it in world.items:
		if not is_instance_valid(it):
			continue
		var pos: Vector3 = it.global_position
		var prev: Vector3 = _item_prev.get(it, pos)
		_item_prev[it] = pos
		var v := (pos - prev) / maxf(delta, 0.001)
		if v.length() > 4.0 and v.length() < 40.0:
			flying.append([pos, v])
	for w in walkers:
		var node: Node3D = w["node"]
		var m: Node3D = w["model"]
		w["say_cd"] -= delta
		if cam != null and cam.global_position.distance_to(node.global_position) > 90.0 and w["down"] < 0.0:
			# far away: just keep the clock (lag stays), skip the work
			node.visible = false
			continue
		node.visible = true
		if w["down"] >= 0.0:
			# knocked over: tumble, lie there, get back up grumbling
			w["down"] += delta
			w["lag"] += w["speed"] * delta
			var k: float = w["down"]
			if k < 0.5:
				m.rotation.x = lerpf(m.rotation.x, -PI / 2, minf(1.0, delta * 10.0))
				node.position += w["fly"] * delta * (1.0 - k * 2.0)
			elif k > 2.6:
				m.rotation.x = lerpf(m.rotation.x, 0.0, minf(1.0, delta * 6.0))
			if k > 3.4:
				m.rotation.x = 0.0
				w["down"] = -1.0
			continue
		var hit_by := Vector3.ZERO
		for f in flying:
			var d: Vector3 = f[0] - node.global_position
			if d.y > -0.3 and d.y < 2.0 and Vector2(d.x, d.z).length() < 0.8:
				hit_by = f[1]
				break
		if hit_by != Vector3.ZERO:
			w["down"] = 0.0
			w["fly"] = Vector3(hit_by.x, 0, hit_by.z).limit_length(4.0) * 0.5
			if world.has_method("_bubble"):
				world._bubble(node, THROWN_LINES.pick_random(), Color("#FFB3B3"), 2.4)
			if world.sfx != null:
				world.sfx.play_at("bonk", node.global_position + Vector3(0, 1.0, 0), -2.0, randf_range(1.0, 1.3))
			continue
		var blocked := _obstacle(node.global_position, -node.global_basis.z)
		if blocked == 1:
			w["lag"] += w["speed"] * delta
			if w["say_cd"] <= 0.0 and world.has_method("_bubble"):
				w["say_cd"] = 6.0
				world._bubble(node, BUMP_LINES.pick_random(), Color("#FFE7BF"), 2.2)
		elif blocked == 2:
			# the truck clipped them
			w["down"] = 0.0
			var tv: Vector3 = world.truck.linear_velocity if world.truck != null else Vector3.ZERO
			w["fly"] = Vector3(tv.x, 0, tv.z).limit_length(5.0) * 0.6
			if world.has_method("_bubble"):
				world._bubble(node, HIT_LINES.pick_random(), Color("#FFB3B3"), 2.4)
			if world.sfx != null:
				world.sfx.play_at("bonk", node.global_position + Vector3(0, 0.8, 0), -2.0, randf_range(1.3, 1.6))
			continue
		_place(w, t, delta)


## 0: clear, 1: someone is in the way (wait), 2: the truck is running us over.
func _obstacle(pos: Vector3, fwd: Vector3) -> int:
	var tr = world.truck
	if tr != null:
		var l: Vector3 = tr.global_transform.affine_inverse() * pos
		if absf(l.x) < 1.6 and l.z > -4.6 and l.z < 2.8 and l.y < 2.5:
			return 2 if absf(tr.speed) > 2.5 else 1
	for id in world.players:
		var pl = world.players[id]
		var d: Vector3 = pl.global_position - pos
		d.y = 0.0
		if d.length() < 1.3 and d.dot(fwd) > 0.0:
			return 1
	return 0
