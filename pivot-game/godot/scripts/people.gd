## Pedestrians: waddle around the blocks on the sidewalks, step aside for nobody, and get
## bowled over (cartoon-style) if the truck clips them. Purely cosmetic and local to each
## peer: positions come from the synced clock, so everyone sees roughly the same crowd.
extends Node3D

const Art = preload("res://scripts/art.gd")
const MODELS := ["ped_business", "ped_jogger", "ped_granny", "ped_kid", "ped_dog", "ped_worker", "ped_tourist",
	"ped_skater", "ped_courier", "ped_parent", "ped_chef", "ped_mime"]
const INSET := 1.9  # walking line, metres inside the curb
## who talks like whom (line groups ped_* in voice_lines.gd). The mime only mimes. Obviously.
const VOICE := {"ped_business": "ped_m", "ped_jogger": "ped_f", "ped_granny": "granny", "ped_kid": "kid",
	"ped_dog": "woman", "ped_worker": "man", "ped_tourist": "oldman", "ped_skater": "young", "ped_courier": "ped_m",
	"ped_parent": "woman", "ped_chef": "man", "ped_mime": "mime"}
## how fast each kind walks (m/s), and what they say when it all goes wrong, on top of the usual
const SPEED := {"ped_jogger": [2.6, 3.2], "ped_granny": [0.7, 0.7], "ped_skater": [2.2, 2.8], "ped_courier": [1.9, 2.3],
	"ped_tourist": [0.75, 0.95], "ped_parent": [0.9, 1.1], "ped_worker": [1.0, 1.2]}
const OWN_LINES := {"ped_chef": "chef_hit", "ped_tourist": "tourist_hit", "ped_courier": "courier_hit",
	"ped_worker": "worker_hit", "ped_skater": "skater_hit", "ped_parent": "parent_hit"}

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
		var m := Art.folded(kind)
		holder.add_child(m)
		holder.set_meta("bubble_h", 1.55 if kind == "ped_kid" else 2.05)
		Art.smooth(holder)
		add_child(holder)
		var spd := rng.randf_range(1.1, 1.6)
		if SPEED.has(kind):
			spd = rng.randf_range(SPEED[kind][0], SPEED[kind][1])
		walkers.append({
			"node": holder, "model": m, "path": path, "cum": cum, "len": total,
			"s0": rng.randf() * total, "dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": spd,
			"lag": 0.0, "down": -1.0, "say_cd": 0.0, "phase": rng.randf() * TAU, "kind": kind,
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
	if w.get("hop", -1.0) >= 0.0:
		w["hop"] += delta
		var hk: float = w["hop"]
		m.position.y += maxf(0.0, sin(hk * PI / 0.35)) * 0.35 if hk < 0.35 else 0.0
		if hk > 0.35:
			w["hop"] = -1.0
	m.rotation.z = sin(ph) * 0.07


var _item_prev: Dictionary = {}
var _tick := 0


static var _star_mat: StandardMaterial3D

## Cartoon dizzy stars that circle a knocked-over walker's head.
func _stars_for(w: Dictionary) -> Node3D:
	if w.has("stars"):
		return w["stars"]
	if _star_mat == null:
		_star_mat = StandardMaterial3D.new()
		_star_mat.albedo_color = Color("#FFD23F")
		_star_mat.emission_enabled = true
		_star_mat.emission = Color("#FFB800")
		_star_mat.emission_energy_multiplier = 0.6
	var ring := Node3D.new()
	var node: Node3D = w["node"]
	node.add_child(ring)
	ring.position = Vector3(0, 0.4, -1.05)
	for i in 3:
		var a := TAU * i / 3.0
		var st := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.14, 0.14, 0.04)
		st.mesh = pm
		st.material_override = _star_mat
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.position = Vector3(cos(a) * 0.28, 0.0, sin(a) * 0.28)
		ring.add_child(st)
	ring.visible = false
	w["stars"] = ring
	return ring


## Somebody on the sidewalk says something (a speech bubble over their head).
func _say(w: Dictionary, group: String) -> void:
	if world == null or world.get("voice") == null:
		return
	var kind: String = w.get("kind", "")
	var v: String = VOICE.get(kind, "")
	if v == "":
		return
	if v == "mime":
		group = "mime"  # silent outrage, in asterisks
	elif OWN_LINES.has(kind) and group != "ped_honk" and randf() < 0.6 and world.voice.count(OWN_LINES[kind]) > 0:
		group = OWN_LINES[kind]
	world.voice.at(w["node"], group, world.voice.pick(group), "Mime" if v == "mime" else "", Color("#FFE7BF"))

## A honk nearby: walkers within earshot jump, and one of them has something to say.
func on_honk(pos: Vector3) -> void:
	var said := false
	for w in walkers:
		if w["down"] >= 0.0:
			continue
		var node: Node3D = w["node"]
		var d := node.global_position.distance_to(pos)
		if d < 14.0:
			w["hop"] = 0.0
			w["lag"] -= 1.5 * w["speed"]  # a startled little hurry
			if not said and VOICE.has(w.get("kind", "")):
				said = true
				_say(w, "ped_honk")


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
	var far: float = 90.0 * [1.0, 1.5, 2.0, 2.6][Net.gfx]  # people further off just keep their clock
	var tick := delta
	_tick += 1
	for i in walkers.size():
		var w: Dictionary = walkers[i]
		var node: Node3D = w["node"]
		var m: Node3D = w["model"]
		delta = tick
		w["say_cd"] -= delta
		var dist := cam.global_position.distance_to(node.global_position) if cam != null else 0.0
		if dist > far and w["down"] < 0.0:
			# far away: just keep the clock (lag stays), skip the work
			node.visible = false
			continue
		node.visible = true
		if dist > 45.0 and w["down"] < 0.0:
			# a step a tick is less than a pixel from here: these take turns, one in three
			if (_tick + i) % 3 != 0:
				continue
			delta = tick * 3.0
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
			var stars: Node3D = _stars_for(w)
			stars.visible = k > 0.3 and k < 2.8
			stars.rotation.y += delta * 5.0
			if k > 3.4:
				m.rotation.x = 0.0
				w["down"] = -1.0
				stars.visible = false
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
			_say(w, "ped_thrown")
			if world.sfx != null:
				world.sfx.play_at("bonk", node.global_position + Vector3(0, 1.0, 0), -2.0, randf_range(1.0, 1.3))
			continue
		var blocked := _obstacle(node.global_position, -node.global_basis.z)
		if blocked == 1:
			w["lag"] += w["speed"] * delta
			if w["say_cd"] <= 0.0:
				w["say_cd"] = 6.0
				_say(w, "ped_bump")
		elif blocked == 2:
			# the truck clipped them
			w["down"] = 0.0
			var tv: Vector3 = _hit_by.linear_velocity if is_instance_valid(_hit_by) else Vector3.ZERO
			w["fly"] = Vector3(tv.x, 0, tv.z).limit_length(5.0) * 0.6
			_say(w, "ped_hit")
			if world.sfx != null:
				world.sfx.play_at("bonk", node.global_position + Vector3(0, 0.8, 0), -2.0, randf_range(1.3, 1.6))
			continue
		_place(w, t, delta)


var _hit_by: Node3D = null  # the vehicle that just ran someone over (_obstacle)

## 0: clear, 1: someone is in the way (wait), 2: a vehicle is running us over.
func _obstacle(pos: Vector3, fwd: Vector3) -> int:
	for tr in world.vehicles:
		if tr == null:
			continue
		var he: Vector3 = tr.hull_e
		var hc: Vector3 = tr.hull_c
		var reach := he.z + absf(hc.z) + 1.0
		if tr.global_position.distance_squared_to(pos) > reach * reach:
			continue
		var l: Vector3 = tr.global_transform.affine_inverse() * pos
		if absf(l.x - hc.x) < he.x + 0.4 and absf(l.z - hc.z) < he.z + 0.4 and l.y < hc.y + he.y:
			_hit_by = tr
			return 2 if absf(tr.speed) > 2.5 else 1
	for id in world.players:
		var pl = world.players[id]
		var d: Vector3 = pl.global_position - pos
		d.y = 0.0
		if d.length() < 1.3 and d.dot(fwd) > 0.0:
			return 1
	return 0
