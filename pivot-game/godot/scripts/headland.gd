## CLAMSHELL COVE OUTSIDE ITS TOWN: cottages with their gardens along the roads, Stoolhenge up on the western hill (nobody
## knows who sat there), the galleon THE UNINSURED in two halves on the south beach - and THE FOGHORN at the end of its
## path. There's a plate in front of its mouth and a lever behind it: whatever stands on the one when somebody pulls the
## other leaves for the horizon, and a board says how far it went. The models: tools/make_headland.py; the ground they
## stand on: tools/make_isles.py, cove().
##
## One word goes round when the lever's pulled; a moment later every peer blows on what's its own - its mover, its loose
## things, the parked cars - and the host on the cargo and the vehicles. The host also watches how far they get.
extends Node

const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Career = preload("res://scripts/career.gd")
const Fx = preload("res://scripts/fx.gd")
const Isle = preload("res://scripts/isle.gd")
const Picks = preload("res://scripts/picks.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")
const UI = preload("res://scripts/ui.gd")

## [model, x, z, which way its front looks, how high]: the plots are make_isles.py's COVE_LOTS.
const COTS := [["hd_cot_a", -70.5, 934.5, 0.16, 1.4], ["hd_cot_e", -67.3, 806.0, -0.338, 2.3], ["hd_cot_c", -90.5, 797.0, -0.446, 5.45],
	["hd_cot_b", -112.3, 784.5, -0.513, 8.45], ["hd_cot_d", -162.7, 793.7, 0.82, 17.0], ["hd_cot_f", 265.8, 838.8, 0.561, 6.6],
	["hd_cot_g", 252.2, 817.2, -2.58, 7.2], ["hd_cot_h", 301.6, 800.1, 0.981, 10.35], ["hd_cot_i", 280.4, 785.9, -2.16, 10.6]]
const STOOLS := Vector3(-155.0, 26.0, 836.0)
const HORN := Vector3(139.0, 17.7, 1055.0)
const WRECK := Vector3(22.0, 0.7, 1102.5)
const SEALS := [Vector3(64.0, -1.25, 1124.0), Vector3(-208.0, -1.25, 696.0), Vector3(392.0, -1.25, 768.0)]
const WIND_UP := 1.5                         # s: from the lever to the noise
const REST := 9.0                            # s: until there's enough in the tanks again
const FAST := 31.0                           # m/s: how somebody of sixty kilos leaves
const UP := 0.66                             # rad: ...and at what angle
const PRIZES := [[55.0, 40], [70.0, 80], [85.0, 150]]      # [m, $], each of them once
const SPEAK := {"horn": [12.0, 50.0], "wreck": [9.0, 60.0], "stools": [11.0, 70.0]}     # [m, s between two words]

var world: Node = null
var near_lever := false
var frame := Transform3D()                   # the horn's own (it blows along -z)
var last := ["", 0.0]
var best := ["", 0.0]
var horn_no := -1                            # the horn and its lever, in the book of what breaks
var post_no := -1
var _wind := -1.0                            # s until it blows (below 0: nobody's pulled)
var _by := 0                                 # who did
var _ready_t := 0.0
var _away: Array = []                        # host: what's in the air: {what, node, t, last, d}
var _far := ["", 0.0]
var _board: Label3D
var _rings: Array = []                       # [node, s since it left the mouth]
var _voices: Array = []                      # [node, group, when it last spoke]
var _seal_t := 5.0
var _wait := 0.0
var _afterwards := -1.0


static func build(c: Dictionary) -> void:
	if not Arch.has("hd_horn"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9191
	var me := (load("res://scripts/headland.gd") as GDScript).new() as Node
	me.name = "Headland"
	(c["root"] as Node).add_child(me)
	c["headland"] = me
	for e: Array in COTS:
		me._cottage(c, e, rng)
	var at: Dictionary = _put(c, "hd_stools", STOOLS, 0.0, rng, 24.0)
	me._speaker(STOOLS + Vector3(-4.2, 1.8, -3.8), "stools")
	me._horn(c, rng)
	at = _put(c, "hd_wreck", WRECK, -PI / 2, rng, 30.0)
	me._castaway(c, at["spots"], rng)
	for i in SEALS.size():
		Arch.put(c, "hd_seals", SEALS[i], i * 2.1)
	# (a finger points along the post's own +x)
	for e: Array in [["hd_sign_a", -188.8, 857.5, 2.55], ["hd_sign_b", 92.2, 925.0, -PI / 2], ["hd_sign_c", -96.0, 930.0, -PI / 2 + 0.3]]:
		Arch.put(c, e[0], Sites.at(e[1], e[2]), e[3])


static func _put(c: Dictionary, name: String, p: Vector3, yaw: float, rng: RandomNumberGenerator, reach: float) -> Dictionary:
	var it := Arch.put(c, name, p, yaw)
	Sites.fill(c, it["spots"], p, reach, rng)
	return it


## A cottage stands towards the back of its plot; smoke comes out of its chimney.
func _cottage(c: Dictionary, e: Array, rng: RandomNumberGenerator) -> void:
	if not Arch.has(e[0]):
		return
	var b := Basis(Vector3.UP, e[3])
	var it := _put(c, e[0], Vector3(e[1], e[4], e[2]) + b * Vector3(0, 0, 2.2), e[3], rng, 14.0)
	for q: Array in it["spots"].get("smoke", []):
		Fx.vent(c["root"], q[0])


func _castaway(c: Dictionary, spots: Dictionary, rng: RandomNumberGenerator) -> void:
	var q: Array = spots["castaway"][0]
	var crowd: Dictionary = Airport()._crowd(c, q[0], 14.0)
	Airport()._who(c, crowd, "ped_sherpa", q[0], q[1], "wave", rng)
	_speaker(q[0] + Vector3(0, 1.9, 0), "wreck")


static func Airport() -> GDScript:
	return load("res://scripts/airport.gd")


func _horn(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var from := Smash.items.size()
	frame = Transform3D(Basis(Vector3.UP, PI), HORN)
	var it := _put(c, "hd_horn", HORN, PI, rng, 18.0)
	var lift := load("res://scripts/lift.gd") as GDScript
	horn_no = lift._named(from, "Horn")
	post_no = lift._named(from, "Post")
	var q: Array = it["spots"]["keeper"][0]
	var crowd: Dictionary = Airport()._crowd(c, q[0], 14.0)
	Airport()._who(c, crowd, "ped_grandpa", q[0], q[1], "behind", rng)
	_speaker(q[0] + Vector3(0, 1.9, 0), "horn")
	_board = Label3D.new()
	_board.font = UI.bold()
	_board.font_size = 64
	_board.pixel_size = 0.0040
	_board.outline_size = 0
	_board.modulate = Color("#FFD23F")
	q = it["spots"]["meter"][0]
	_board.position = q[0]
	_board.rotation.y = float(q[1]) + PI
	_board.visibility_range_end = 70.0
	_board.set_meta("keep", true)
	_board.set_meta("own_range", true)
	add_child(_board)
	# what one sees of a noise
	var ring := TorusMesh.new()
	ring.inner_radius = 0.93
	ring.outer_radius = 1.0
	ring.rings = 40
	ring.ring_segments = 6
	for i in 4:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0)
		var r := MeshInstance3D.new()
		r.mesh = ring
		r.material_override = m
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visibility_range_end = 260.0
		r.set_meta("keep", true)
		r.set_meta("own_range", true)
		r.visible = false
		add_child(r)
		_rings.append([r, -1.0])


func _speaker(at: Vector3, group: String) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	_voices.append([n, group, -99.0])


func _ready() -> void:
	Career._load()
	var was: Array = Career.data.get("blown", ["", 0.0])
	best = [String(was[0]), float(was[1])]
	_write()


func _write() -> void:
	if _board != null:
		_board.text = "LAST   %s\nBEST   %s" % [_line(last), _line(best)]


static func _line(e: Array) -> String:
	return "- - -" if String(e[0]) == "" else "%s  %d M" % [String(e[0]).to_upper().left(20), roundi(float(e[1]))]


# ------------------------------------------------------------------ the lever

func whole() -> bool:
	for i in [horn_no, post_no]:
		if i >= 0 and i < Smash.items.size() and Smash.items[i]["broken"]:
			return false
	return true


## Is there enough in the tanks?
func full() -> bool:
	return _wind < 0.0 and world != null and world.time >= _ready_t


## Host: mover `id` wants to pull it.
func asked(id: int) -> void:
	var p = world.players.get(id)
	if p == null or not full() or not whole() or (p as Node3D).global_position.distance_to(frame * Vector3(2.1, 0, 3.0)) > 4.0:
		return
	world._event_all("horn", [0, id, "", 0.0])


## Everybody: 0: somebody's pulled the lever; 1: this is how far the best of it went.
func told(what: int, id: int, thing: String, far: float) -> void:
	if what == 0:
		_by = id
		_wind = WIND_UP
		_ready_t = world.time + WIND_UP + REST
		world.sfx.play_at("hydraulic", HORN + Vector3(0, 1.2, 0), 4.0, 0.7)
		world.sfx.play_at("rattle", HORN + Vector3(0, 1.2, 0), 2.0, 0.8)
		return
	last = [thing, far]
	var me = world.local_player()
	var there: bool = me != null and (id == me.peer_id or me.global_position.distance_to(HORN) < 220.0)
	var record := far > float(best[1])
	if record:
		best = last.duplicate()
		Career._load()
		Career.data["blown"] = best.duplicate()
	_write()
	if there:
		world.voice.note("Blow-o-meter: %s, %d metres.%s" % [thing, roundi(far), " That's a record." if record and far > 20.0 else ""], 5.0)
		if record:
			world.sfx.play("bell", -4.0, 1.2)
	if me != null and id == me.peer_id:
		var had := int(Career.data.get("blown_prizes", 0))
		while had < PRIZES.size() and far >= float(PRIZES[had][0]):
			Career.earn(int(PRIZES[had][1]))
			world.voice.note("The tourist board of the Cove: $%d for anything past %d metres." % [PRIZES[had][1], PRIZES[had][0]], 6.0)
			world.sfx.play("cash", -4.0)
			had += 1
		Career.data["blown_prizes"] = had
		if not world.test_mode:
			Career.save()


## How fast something of `kg` leaves from `p` (nothing: it isn't in front of the mouth).
func push(p: Vector3, kg: float) -> Vector3:
	var l := frame.affine_inverse() * p
	var f := -l.z - 2.3
	if f < -0.3 or f > 15.0 or absf(l.x) > 2.1 + 0.3 * f or l.y < -1.5 or l.y > 4.6 + 0.3 * f:
		return Vector3.ZERO
	var v := FAST * clampf(pow(60.0 / maxf(kg, 1.0), 0.25), 0.33, 1.04) * lerpf(1.0, 0.3, smoothstep(5.0, 15.0, f))
	return frame.basis * Vector3(l.x * 0.05 * v / FAST, sin(UP) * v, -cos(UP) * v)


func _blow() -> void:
	var mouth := frame * Vector3(0, 2.05, -2.4)
	world.sfx.play_at("airhorn", mouth, 16.0, 0.42)
	world.sfx.play_at("honk", mouth, 12.0, 0.34)
	world.sfx.play_at("boom", mouth, 0.0, 1.5)
	for i in _rings.size():
		_rings[i][1] = -0.13 * i
	for i in 3:
		Fx.dust(world.level_root, frame * Vector3(0, 0.3, -4.0 - 3.0 * i), 2.2)
	var me = world.local_player()
	if me != null:
		world._shake = maxf(world._shake, clampf(1.7 - me.global_position.distance_to(mouth) / 30.0, 0.0, 1.3))
		if me.vehicle == null:
			var v := push(me.global_position + Vector3(0, 0.9, 0), 75.0)
			if v != Vector3.ZERO:
				me.fling(v)
	# everybody's own loose things, and the cars that stand about
	var host: bool = world.multiplayer.is_server()
	for b: RigidBody3D in _before_it():
		if b.is_in_group("items") or b.is_in_group("truck") or b.collision_layer & 2 != 0 and not b.has_method("shove"):
			continue
		var v := push(b.global_position, b.mass)
		if v == Vector3.ZERO:
			continue
		var spin := v.cross(Vector3.UP).normalized() * -2.0
		if b.has_method("shove"):
			b.shove(b.linear_velocity + v, spin * 0.6)
		else:
			b.sleeping = false
			b.linear_velocity += v
			b.angular_velocity += spin * 2.0
			if host and b.has_meta("kind") and b.get_meta("kind") is String:
				_watch(Picks.title(b.get_meta("kind")), b)
	var ppl = world.anchors.get("people")
	if ppl != null:
		for p in ppl._near(frame * Vector3(0, 0, -7.0), 11.0):
			var v := push(p.at + Vector3(0, 0.9, 0), 75.0)
			if v != Vector3.ZERO and not p.kind in ppl.QUICK:
				ppl.knock(p, v * 0.3, 6.0, "ped_hit", 3.0)
		ppl.scare(mouth, 38.0, 5.0)
	get_tree().call_group("flocks", "scare_from", mouth)
	if world.anchors.get("herds") != null:
		world.anchors["herds"].scare(mouth, 160.0)
	_afterwards = 2.6
	if not host:
		return
	_far = ["", 0.0]
	for id in world.players:
		var p = world.players[id]
		if p.vehicle == null and push(p.global_position + Vector3(0, 0.9, 0), 75.0) != Vector3.ZERO:
			_watch(p.pname, p)
	for it in world.items:
		if it.sold or it.freeze or it.strapped:
			continue
		var v := push(it.global_position, it.mass) * randf_range(0.88, 1.1)
		if v != Vector3.ZERO:
			it.blown(v, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 4.0)
			_watch(it.item_name, it)
	for v in world.vehicles:
		if v == null or v.kind == "ship" or v.kind == "ride":
			continue
		var w := push(v.global_position + Vector3(0, 0.8, 0), v.mass)
		if w != Vector3.ZERO:
			v.linear_velocity += w
			v.angular_velocity += w.cross(Vector3.UP).normalized() * -0.9
			v._forget_speed()
			_watch("somebody's " + ("truck" if v.kind == "truck" else "ride"), v)


func _before_it() -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14.0, 10.0, 16.0)
	q.shape = box
	q.transform = frame * Transform3D(Basis(), Vector3(0, 3.6, -10.0))
	q.collision_mask = 1 | 2 | 16 | 64
	var out: Array = []
	for h in (world.level_root as Node3D).get_world_3d().direct_space_state.intersect_shape(q, 96):
		if h["collider"] is RigidBody3D and not h["collider"] in out and not h["collider"].freeze:
			out.append(h["collider"])
	return out


# ------------------------------------------------------------------ how far

func _watch(what: String, n: Node3D) -> void:
	if _away.size() < 24:
		_away.append({"what": what, "node": n, "t": 0.0, "last": n.global_position, "from": n.global_position})


## Host: until all of it has come down (or gone under).
func _mind(delta: float) -> void:
	if _away.is_empty():
		return
	for e: Dictionary in _away.duplicate():
		e["t"] = float(e["t"]) + delta
		var n = e["node"]
		var done: bool = not is_instance_valid(n) or not (n as Node3D).is_inside_tree()
		var was: Vector3 = e["last"]
		if not done:
			var p: Vector3 = (n as Node3D).global_position
			if p.distance_to(was) > 9.0:
				done = true                  # (fished out, put back)
			else:
				e["last"] = p
				var slow: bool = p.distance_to(was) < 0.6 * delta
				var low: bool = p.y < -1.0 or p.y < Isle.height(p.x, p.z) + 1.2
				done = p.y < -1.0 or float(e["t"]) > 14.0 or float(e["t"]) > 0.8 and low and (slow or n is CharacterBody3D)
		if done:
			_away.erase(e)
			var d := Vector2(e["last"].x - e["from"].x, e["last"].z - e["from"].z).length()
			if d > float(_far[1]):
				_far = [e["what"], d]
	if _away.is_empty() and float(_far[1]) > 4.0:
		world._event_all("horn", [1, _by, _far[0], snappedf(float(_far[1]), 0.1)])


func _physics_process(delta: float) -> void:
	if world == null:
		return
	if world.multiplayer.is_server():
		_mind(delta)
	if _wind >= 0.0:
		_wind -= delta
		if _wind < 0.0:
			_wind = -1.0
			_blow()
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_look_round()
	if near_lever and full() and Input.is_action_just_pressed("interact") and not world.test_mode:
		world.request_horn()


func _look_round() -> void:
	var me = world.local_player()
	near_lever = me != null and me.vehicle == null and whole() and me.global_position.distance_to(frame * Vector3(2.1, 0, 3.0)) < 1.9
	if me == null or me.seat >= 0 or not world.is_playing():
		return
	for e: Array in _voices:
		var how: Array = SPEAK[e[1]]
		if world.time - float(e[2]) > float(how[1]) and (e[0] as Node3D).global_position.distance_to(me.global_position) < float(how[0]):
			_say(e, String(e[1]) + "_hello")
	_seal_t -= 0.25
	if _seal_t <= 0.0:
		_seal_t = randf_range(5.0, 14.0)
		for p: Vector3 in SEALS:
			if p.distance_to(me.global_position) < 60.0:
				for k in 3:
					get_tree().create_timer(k * 0.24).timeout.connect(func() -> void: world.sfx.play_at("woof", p + Vector3(0, 1, 0), -3.0, randf_range(0.5, 0.62)))


func _say(e: Array, group: String) -> void:
	e[2] = world.time
	world.voice.at(e[0], group, world.voice.pick(group), "", Color("#FFE7BF"), true)


func _process(delta: float) -> void:
	if world == null:
		return
	if _afterwards >= 0.0:
		_afterwards -= delta
		if _afterwards < 0.0:
			for e: Array in _voices:
				var me = world.local_player()
				if e[1] == "horn" and me != null and (e[0] as Node3D).global_position.distance_to(me.global_position) < 40.0:
					_say(e, "horn_after")
	for e: Array in _rings:
		var r: MeshInstance3D = e[0]
		if e[1] == -1.0 and not r.visible:
			continue
		e[1] = float(e[1]) + delta
		var t: float = e[1]
		if t > 0.75:
			e[1] = -1.0
			r.visible = false
			continue
		r.visible = t > 0.0
		if t > 0.0:
			var k := t / 0.75
			var s := lerpf(1.6, 5.2, sqrt(k))
			r.global_transform = frame * Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(s, s, s)), Vector3(0, 2.05 + 2.0 * k, -2.5 - 15.0 * k))
			(r.material_override as StandardMaterial3D).albedo_color.a = 0.55 * (1.0 - k)
