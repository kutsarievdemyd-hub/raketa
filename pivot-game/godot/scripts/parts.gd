## Coming apart. Movers are put together like their cargo is: hit hard enough, a head, an arm or a leg comes off with a
## pop, a spring and some stuffing, and lies about till somebody brings it back and bandages it on again. Whoever lost
## their head goes on looking out of it, from wherever it has rolled to, while the rest of them runs about looking for
## it. What's lost looks for its owner too, in hops. And what's on again isn't always the right way round, or the right
## thing. Nobody feels anything. Children and animals: never.
##
## The host says what comes off and what's on again ("part" events); the thing itself is one like any other that can be
## picked up (picks.gd), called limb_<whose>_<what>_<colour>. The meshes: tools/limb_bake.gd, tools/make_patches.py.
extends Node3D

const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Fx = preload("res://scripts/fx.gd")

const PARTS := ["head", "arm_l", "arm_r", "leg_l", "leg_r"]
const BONE := {"head": Folk.HEAD, "arm_l": Folk.ARM_L, "arm_r": Folk.ARM_R, "leg_l": Folk.LEG_L, "leg_r": Folk.LEG_R}
const KG := {"head": 5.0, "arm_l": 4.0, "arm_r": 4.0, "leg_l": 8.0, "leg_r": 8.0}
const CALLED := {"head": "head", "arm_l": "left arm", "arm_r": "right arm", "leg_l": "left leg", "leg_r": "right leg"}
const THICK := {"head": 1.02, "arm_l": 0.80, "arm_r": 0.80, "leg_l": 1.05, "leg_r": 1.05}
const REACH := 2.3                # m: what's within reach of the one who does the bandaging
const TAKES := 1.5                # s of it
const PATIENCE := 14.0            # s: then what's come off goes looking by itself
const HEALS := 150.0              # s: then the bandage has had its day

var world: Node = null
var off := {}                     # id -> {what's missing: the number of the thing it is now}
var on := {}                      # id -> {where: [what's there, whose, which colour, the wrong way round, since when]}
var near := {}                    # what the local mover could do just now: {"slot", "id", "part", "for"}
var how_far := 0.0                # 0..1, while they're at it
var busy := {}                    # id -> s left of being seen at it
var _vis := {}                    # "id/part" -> {spring, band, limb}
var _hop := {}                    # host: the number of the thing -> s since it came off
var _look := 0.0
var _t := 0.0


# ------------------------------------------------------------------ what it means for whoever it's happened to

func lacks(id: int, part: String) -> bool:
	return off.has(id) and (off[id] as Dictionary).has(part)


func whole(id: int) -> bool:
	return not off.has(id) or (off[id] as Dictionary).is_empty()


func arms(id: int) -> int:
	return 2 - int(lacks(id, "arm_l")) - int(lacks(id, "arm_r"))


func legs(id: int) -> int:
	return 2 - int(lacks(id, "leg_l")) - int(lacks(id, "leg_r"))


## The head of somebody who hasn't got it on, or null.
func head_of(id: int):
	if not lacks(id, "head"):
		return null
	var it = _thing(int(off[id]["head"]))
	return it


func _thing(slot: int):
	if slot < 0 or slot >= world.items.size():
		return null
	var it = world.items[slot]
	return it if is_instance_valid(it) and not it.sold and String(it.kind).begins_with("limb_") else null


## What's in a limb's name: [whose, what, which colour].
static func read(kind: String) -> Array:
	var s := kind.split("_")           # (limb_mover2_arm_l_3)
	var colour := int(s[s.size() - 1])
	return [s[1], "_".join(s.slice(2, s.size() - 1)), colour]


# ------------------------------------------------------------------ the host

## Something's hit mover `id`, and `chance` is how likely that is to cost them something.
func hit(id: int, vel: Vector3, chance: float, forced := "") -> bool:
	if not world.multiplayer.is_server() or not world.players.has(id) or (not Net.parts and forced == "") or (Net.automated() and forced == "" and not OS.has_environment("PIVOT_PARTS")):
		return false
	var p = world.players[id]
	if p.seat >= 0 or forced == "" and randf() > chance:
		return false
	var left := PARTS.filter(func(k: String) -> bool: return not lacks(id, k))
	if left.is_empty():
		return false
	# what's only been bandaged on goes first
	var loose := left.filter(func(k: String) -> bool: return on.has(id) and (on[id] as Dictionary).has(k))
	var part: String = forced if forced != "" else loose.pick_random() if not loose.is_empty() and randf() < 0.7 else left.pick_random()
	if not left.has(part):
		return false
	var what := part
	var whose: String = p.CREW[maxi(0, Net.COLORS.find(p.color)) % p.CREW.size()]
	var colour: int = maxi(0, Net.COLORS.find(p.color))
	if on.has(id) and (on[id] as Dictionary).has(part):
		var e: Array = on[id][part]
		what = e[0]
		whose = e[1]
		colour = e[2]
	var xf := Transform3D(Basis(Vector3.UP, p.yaw), p.global_position) * Transform3D(Basis(), Folk.JOINT[BONE[part]])
	var fly := vel * 0.45 + Vector3(randf_range(-2, 2), randf_range(3.5, 6.0), randf_range(-2, 2))
	var slot: int = world.picks.fished("limb_%s_%s_%d" % [whose, what, colour], KG[what], xf, fly, Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))
	if slot < 0:
		return false
	_hop[slot] = 0.0
	world._event_all("part", ["off", id, part, slot])
	return true


## Mover `id` wants to put the thing with number `slot` on mover `to`.
func asked(id: int, a: Array) -> void:
	if a.size() < 3 or not world.players.has(id) or not world.players.has(int(a[1])):
		return
	match String(a[0]):
		"stick":
			var to := int(a[1])
			var it = _thing(int(a[2]))
			var p = world.players[id]
			if it == null or whole(to) or it.global_position.distance_to(p.global_position) > REACH + 2.0 or p.global_position.distance_to(world.players[to].global_position) > REACH + 2.0:
				return
			var what: String = read(it.kind)[1]
			var missing: Array = (off[to] as Dictionary).keys()
			var where: String = what if missing.has(what) else missing.pick_random()
			world._event_all("part", ["on", to, where, int(a[2]), randf() < 0.22, id])
		"fell":
			if (a[2] as float) > 15.0:
				hit(id, -world.players[id].velocity * 0.3, clampf((float(a[2]) - 13.0) / 22.0, 0.0, 0.6))


func catch_up(id: int) -> void:
	for k in off:
		for part in off[k]:
			world._event_to(id, "part", ["off", k, part, off[k][part], true])
	for k in on:
		for part in on[k]:
			world._event_to(id, "part", ["has", k, part, on[k][part]])


# ------------------------------------------------------------------ everybody

func told(a: Array) -> void:
	var id := int(a[1])
	var part: String = a[2]
	var p = world.players.get(id)
	match String(a[0]):
		"off":
			if not off.has(id):
				off[id] = {}
			off[id][part] = int(a[3])
			if on.has(id):
				(on[id] as Dictionary).erase(part)
			_dress(id, part)
			if p != null and a.size() < 5:
				var at: Vector3 = p.global_position + Folk.JOINT[BONE[part]]
				Fx.fluff(world.level_root, at, 12)
				world.sfx.play_at("pop", at, 6.0, 0.7)
				world.sfx.play_at("boing", at, 2.0, randf_range(0.8, 1.1))
			if p != null and p.is_local:
				_lost(p, part)
		"on":
			var it = _thing(int(a[3]))
			var e := [part, "mover", 0, bool(a[4]), _t]
			if it != null:
				var r := read(it.kind)
				e = [r[1], r[0], r[2], bool(a[4]), _t]
				_take_away(int(a[3]))
			elif p != null:
				e[1] = p.CREW[maxi(0, Net.COLORS.find(p.color)) % p.CREW.size()]
				e[2] = maxi(0, Net.COLORS.find(p.color))
			_put_on(id, part, e)
			if p != null:
				var at: Vector3 = p.global_position + Folk.JOINT[BONE[part]]
				world.sfx.play_at("slip", at, 2.0, 1.4)
				world.sfx.play_at("ding", at, -4.0, 1.5)
				if p.is_local:
					var by = world.players.get(int(a[5]))
					_said(part, e, by, p)
					if part == "head":
						p.reset_physics_interpolation()
		"has":
			_put_on(id, part, a[3])


func _put_on(id: int, part: String, e: Array) -> void:
	if off.has(id):
		(off[id] as Dictionary).erase(part)
	if not on.has(id):
		on[id] = {}
	on[id][part] = e
	_dress(id, part)


func _lost(p, part: String) -> void:
	p.shake = 1.0
	if part == "head":
		# it looks back at the rest from where it lands
		p.release(false)
		world.voice.note("You've lost your head. Steer the rest of you back to it.", 6.0)
	elif part.begins_with("arm"):
		if arms(p.peer_id) == 0:
			p.release(false)
			if world.anchors.get("guns") != null:
				world.anchors["guns"].hold("")
			world.voice.note("No arms. You can still kick things.", 5.0)
		else:
			world.voice.note("Your %s is over there somewhere." % CALLED[part], 5.0)
	else:
		world.voice.note("Hop to it: your %s has gone off on its own." % CALLED[part] if legs(p.peer_id) == 1 else "No legs. This is going to take a while.", 5.0)


func _said(part: String, e: Array, by, p) -> void:
	var line := ""
	if e[0] != part:
		line = "That's a %s where your %s was. It'll do." % [String(CALLED[e[0]]).get_slice(" ", 1) if (e[0] as String) != "head" else "head", CALLED[part]]
	elif bool(e[3]):
		line = "It's on. It's also back to front."
	elif by != null and by != p:
		line = "Good as new, says %s." % by.pname
	else:
		line = "Good as new. Nearly."
	world.voice.note(line, 4.5)


func _take_away(slot: int) -> void:
	for id in world.players:
		if world.players[id].grab_item == slot:
			if world.players[id].is_local:
				world.players[id].release(false)
			world.players[id].grab_item = -1
	world.picks.gone(slot)
	_hop.erase(slot)


## Somebody's gone: so's everything of theirs.
func forget(id: int) -> void:
	for part in PARTS:
		_undress(id, part)
	off.erase(id)
	on.erase(id)


# ------------------------------------------------------------------ what it looks like

func _undress(id: int, part: String) -> void:
	var key := "%d/%s" % [id, part]
	if _vis.has(key):
		for n in _vis[key].values():
			if n is Node and is_instance_valid(n):
				n.queue_free()
		_vis.erase(key)


func _dress(id: int, part: String) -> void:
	_undress(id, part)
	var p = world.players.get(id)
	if p == null:
		return
	var gone := lacks(id, part)
	var e: Array = on[id][part] if on.has(id) and (on[id] as Dictionary).has(part) else []
	var stuck: bool = not e.is_empty() and (e[0] != part or bool(e[3]))      # (something that isn't what grew there)
	for f in [p.model, p.own]:
		if f != null and is_instance_valid(f) and not (part == "head" and f == p.own):
			f.sk.set_bone_pose_scale(BONE[part], Vector3.ONE * (0.001 if gone or stuck else 1.0))
	if not gone and e.is_empty():
		return
	var v := {}
	if gone:
		v["spring"] = _thing_of("pt_spring")
	else:
		v["band"] = _thing_of("pt_band")
		if stuck:
			v["limb"] = limb(e[1], e[0], e[2])
			add_child(v["limb"])
	_vis["%d/%s" % [id, part]] = v


func _thing_of(model: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Arch.book(model).whole
	for k in [["smash", -1], ["keep", true], ["own_range", true]]:
		m.set_meta(k[0], k[1])
	m.visibility_range_end = 90.0
	m.top_level = true
	add_child(m)
	return m


## A limb as a thing of its own, its joint at the origin, standing as it does on somebody who stands.
static func limb(whose: String, what: String, colour: int) -> Node3D:
	var root := Node3D.new()
	var m := MeshInstance3D.new()
	m.name = "Merged"
	m.mesh = limb_mesh(whose, what)
	root.add_child(m)
	var base: Dictionary = Folk.book(whose)["meta"]
	var a := Color((base.get("base", {}) as Dictionary).get("top", "#FFFFFF")).srgb_to_linear()
	var b: Color = (Net.COLORS[colour % Net.COLORS.size()] as Color).srgb_to_linear()
	m.set_instance_shader_parameter("top_k", Vector3(b.r / maxf(a.r, 0.004), b.g / maxf(a.g, 0.004), b.b / maxf(a.b, 0.004)))
	var s := MeshInstance3D.new()
	s.name = "Stuffing"
	s.mesh = Arch.book("pt_stuff").whole
	s.scale = Vector3.ONE * (0.8 if what != "head" else 0.9)
	s.position = Vector3(0, 0.0 if what != "head" else 0.01, 0)
	s.set_meta("no_dent", true)
	root.add_child(s)
	root.set_meta("cols", [Net.COLORS[colour % Net.COLORS.size()], Color("#F7F3EA")])
	return root


static func limb_mesh(whose: String, what: String) -> ArrayMesh:
	var m: ArrayMesh = load("res://assets/limbs/limb_%s_%s.res" % [whose, what])
	if m.surface_get_material(0) == null:
		m.surface_set_material(0, Folk.material())
	return m


static func box(kind: String) -> AABB:
	var r := read(kind)
	return limb_mesh(r[0], r[1]).get_aabb()


static func title(kind: String) -> String:
	return "Somebody's " + String(CALLED[read(kind)[1]]).capitalize()


## Where a joint of somebody is: as they stand there this frame; its up is the way out of the body.
func _joint(f: Node3D, part: String) -> Transform3D:
	var b: int = BONE[part]
	var sk: Skeleton3D = f.sk
	var up := sk.get_bone_parent(b)
	var at: Transform3D = sk.global_transform * sk.get_bone_global_pose(up)
	at.origin = at * sk.get_bone_rest(b).origin
	at.basis = at.basis.orthonormalized()
	return at


func _process(delta: float) -> void:
	if world == null:
		return
	_t += delta
	for id in busy.keys():
		busy[id] -= delta
		if busy[id] <= 0.0:
			busy.erase(id)
	for key in _vis.keys():
		var id := int((key as String).get_slice("/", 0))
		var part: String = (key as String).get_slice("/", 1)
		var p = world.players.get(id)
		var v: Dictionary = _vis[key]
		if p == null or not is_instance_valid(p):
			_undress(id, part)
			continue
		var mine: bool = p.own != null and p.own.visible
		var f: Node3D = p.own if mine else p.model
		var shown: bool = f.is_visible_in_tree() and not (mine and part == "head")
		var j := _joint(f, part)
		var out := {"head": Basis(), "arm_l": Basis(Vector3.BACK, PI * 0.42), "arm_r": Basis(Vector3.BACK, -PI * 0.42), "leg_l": Basis(Vector3.RIGHT, PI), "leg_r": Basis(Vector3.RIGHT, PI)}[part] as Basis
		if v.has("spring"):
			var n: Node3D = v["spring"]
			n.visible = shown
			var wob := Basis(Vector3.RIGHT, 0.34 * sin(_t * 11.0 + id)) * Basis(Vector3.BACK, 0.30 * sin(_t * 8.3 + 1.0))
			n.global_transform = Transform3D(j.basis * out * wob * Basis.from_scale(Vector3.ONE * (1.0 if part == "head" else 0.85)), j.origin)
		if v.has("band"):
			var n: Node3D = v["band"]
			n.visible = shown
			var k: float = THICK[part]
			var turn: Quaternion = f.sk.get_bone_pose_rotation(BONE[part])
			var down := Vector3(0, 0.03, 0) if part == "head" else Vector3(0, -0.07, 0)
			n.global_transform = Transform3D(j.basis * Basis(turn) * Basis.from_scale(Vector3(k, 1.0, k)), j.origin + j.basis * Basis(turn) * down)
		if v.has("limb"):
			var n: Node3D = v["limb"]
			var e: Array = on[id][part]
			n.visible = shown
			var turn: Quaternion = f.sk.get_bone_pose_rotation(BONE[part])
			var b := j.basis * Basis(turn)
			if part == e[0]:
				b *= Basis(Vector3.UP, PI)                                    # (back to front)
			elif part == "head":
				b *= Basis(Vector3.BACK, PI + 0.35 * sin(_t * 5.0))            # (an arm up there waves)
			elif e[0] == "head":
				b = j.basis * out
			n.global_transform = Transform3D(b, j.origin)
	# who's healed
	for id in on:
		for part in (on[id] as Dictionary).keys():
			if _t - float(on[id][part][4]) > HEALS:
				(on[id] as Dictionary).erase(part)
				_dress(id, part)
	_work(delta)


# ------------------------------------------------------------------ bandaging

## The local mover: what's lying about here (or in their hands), and whom it would do good.
func _look_round() -> void:
	near = {}
	var me = world.local_player()
	if me == null or me.seat >= 0 or me.stunned or arms(me.peer_id) == 0 and world.players.size() > 1 and not _alone(me):
		return
	var best := REACH
	for id in off:
		for part in off[id]:
			var it = _thing(int(off[id][part]))
			if it == null:
				continue
			var d: float = it.global_position.distance_to(me.global_position + Vector3(0, 0.5, 0))
			if it.item_id == me.grab_item:
				d = 0.0
			if d >= best:
				continue
			# whose it is, if they're here; otherwise whoever here can use one
			var to := 0
			var o = world.players.get(id)
			if o != null and o.seat < 0 and o.global_position.distance_to(me.global_position) < REACH:
				to = id
			elif not whole(me.peer_id):
				to = me.peer_id
			if to != 0:
				best = d
				near = {"slot": it.item_id, "id": to, "whose": id, "part": part}


## Nobody near who could do it for them.
func _alone(me) -> bool:
	for id in world.players:
		if id != me.peer_id and arms(id) > 0 and world.players[id].global_position.distance_to(me.global_position) < 40.0:
			return false
	return true


## What the key would do: a line for the screen.
func prompt() -> String:
	if near.is_empty():
		return ""
	var me: int = world.local_player().peer_id
	var what: String = CALLED[near["part"]]
	if how_far > 0.0:
		return "bandaging... %d%%" % roundi(how_far * 100.0)
	if int(near["id"]) == me:
		return "hold: put your %s back on" % what if int(near["whose"]) == me else "hold: borrow %s's %s" % [_name(near["whose"]), what]
	return "hold: bandage %s's %s back on" % [_name(near["id"]), what]


func _name(id: int) -> String:
	return world.players[id].pname if world.players.has(id) else "somebody"


var test_hold := false

func _work(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.12
		_look_round()
	var me = world.local_player()
	if me == null or near.is_empty():
		how_far = 0.0
		return
	var held: bool = test_hold if world.test_mode else Input.is_action_pressed("interact") and world.mouse_captured() and world.can_move()
	if not held:
		how_far = 0.0
		return
	if how_far <= 0.0:
		world.sfx.play("rustle", -4.0, 1.5)
	how_far += delta / TAKES
	busy[me.peer_id] = 0.2
	if how_far >= 1.0:
		how_far = 0.0
		world.request_part(["stick", int(near["id"]), int(near["slot"])])
		near = {}
		_look = 0.5


# ------------------------------------------------------------------ what's lost goes looking

func _physics_process(delta: float) -> void:
	if world == null or not world.multiplayer.is_server():
		return
	for id in off.keys():
		var p = world.players.get(id)
		if p == null:
			forget(id)
			return
		for part in off[id]:
			var slot := int(off[id][part])
			var it = _thing(slot)
			if it == null:
				# (it's been lost for good: a new one's sent for)
				world._event_all("part", ["on", id, part, -1, false, 0])
				return
			_hop[slot] = float(_hop.get(slot, 0.0)) + delta
			if not world.holders_of(it).is_empty():
				_hop[slot] = minf(_hop[slot], PATIENCE - 4.0)
				continue
			var d: Vector3 = p.global_position - it.global_position
			if d.length() > 90.0 or it.global_position.y < -4.0:
				# (somebody handed it in)
				it.global_position = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(1.4, 2.2, -1.4)
				it.linear_velocity = Vector3.ZERO
				it.net_pos = it.global_position
				_hop[slot] = PATIENCE
				continue
			if float(_hop[slot]) > PATIENCE and d.length() > 1.7 and it.linear_velocity.length() < 1.0:
				_hop[slot] = PATIENCE - randf_range(0.9, 1.5)
				d.y = 0.0
				it.blown(d.normalized() * minf(4.5, 1.0 + d.length() * 0.5) + Vector3(0, 3.6, 0), Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)))
				world._event_all("sfx", ["boing", it.global_position, -8.0, randf_range(1.4, 1.8), 0.0])
