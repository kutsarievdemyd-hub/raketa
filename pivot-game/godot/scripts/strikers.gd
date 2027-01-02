## LIFT WITH YOUR KNEES, the high strikers (LAVALAND's and the town fair's): hit the pad with the rolled-up carpet, and the
## puck goes up past PILLOW, LAMP and CHAIR. The longer you've lifted the better, but not too long: the puck shows it. Or
## jump on it from somewhere high. Or drop a piano on it, that counts as well. Whoever rings the bell gets fireworks.
extends Node

const Arch = preload("res://scripts/arch.gd")
const Smash = preload("res://scripts/smash.gd")

const NAMES := ["PILLOW", "LAMP", "CHAIR", "WASHER", "SOFA", "FRIDGE", "PIANO", "HERNIA"]
const SAYS := ["Nothing. Were you even here?", "PILLOW. Do you want to sit down for a bit?", "LAMP. Without the shade.", "CHAIR. One of the folding ones.", "WASHER. Empty, I reckon.",
	"SOFA. A two-seater, but still.", "FRIDGE. Now we're talking.", "PIANO. Ever thought of doing this for a living?", "HERNIA. So close. See a doctor."]
const RANG := ["DING! Thirty years, and nobody's ever done that. I haven't even got a prize.", "DING! Again? I'm getting that bell checked.", "DING! Leave some for the others."]
const DROPPED := "DING! That's not a carpet. That's not even allowed."
const LOW := 0.62                 # m: where the puck lies
const TOP := 6.95                 # m: where the bell is
const G := 15.0                   # m/s²: what pulls the puck back down
const BEAT := 0.85                # s: from the bottom of the swing to the top of it
const ROOM := 1.75                # m: that near the pad you can hit it

var world: Node = null
var all: Array = []               # {"xf", "pad", "puck": its mesh, "tower": its number in the book of what breaks, "f", "since", "rang"}
var near := -1                    # the one the local mover could hit now
var lift := -1.0                  # s: since when they've been lifting the carpet (-1: they aren't)
var fun = null                    # the fireworks (fireworks.gd)
var _rung := 0
var _mallets := {}                # mover -> the carpet in their hands
var _fell := 0.0
var _was := {}                    # what's on its way down onto a pad: [how fast]


static func add(c: Dictionary, at: Vector3, yaw: float) -> Dictionary:
	if c.get("strikers") == null:
		c["strikers"] = (load("res://scripts/strikers.gd") as GDScript).new()
		c["strikers"].name = "Strikers"
		(c["root"] as Node).add_child(c["strikers"])
	return c["strikers"]._put(c, at, yaw)


func _put(c: Dictionary, at: Vector3, yaw: float) -> Dictionary:
	var from := Smash.items.size()
	var p := Arch.put(c, "vp_striker", at, yaw)
	var mi := MeshInstance3D.new()
	mi.name = "Puck%d" % all.size()
	mi.mesh = Arch.book("vp_puck").whole
	mi.transform = Transform3D(Basis(Vector3.UP, yaw), p["spots"]["puck"][0][0])
	mi.visibility_range_end = 90.0
	mi.set_meta("smash", -1)
	mi.set_meta("keep", true)
	(c["root"] as Node).add_child(mi)
	all.append({"xf": Transform3D(Basis(Vector3.UP, yaw), at), "pad": p["spots"]["pad"][0][0], "puck": mi, "tower": from, "f": 0.0, "since": -100.0, "rang": true, "home": mi.position})
	return p


func stands(k: int) -> bool:
	return not Smash.items[all[k]["tower"]]["broken"]


## Which one could `me` hit from where they are? (-1: none)
func _at(me) -> int:
	if me == null or me.vehicle != null or me.stunned:
		return -1
	for k in all.size():
		var to: Vector3 = all[k]["pad"] - me.global_position
		if absf(to.y) < 1.2 and Vector2(to.x, to.z).length() < ROOM and stands(k):
			var dir: Vector3 = -me.camera.global_basis.z
			if Vector2(dir.x, dir.z).normalized().dot(Vector2(to.x, to.z).normalized()) > 0.45:
				return k
	return -1


## The puck shows how high the carpet is: 0..1, up and down.
func power() -> float:
	return 1.0 - absf(fmod(lift / BEAT, 2.0) - 1.0) if lift >= 0.0 else 0.0


## The local mover has the button down (player.gd asks). Is it for us?
func grab() -> bool:
	if near < 0 or lift >= 0.0 or world.time - float(all[near]["since"]) < 1.2:
		return near >= 0
	lift = 0.0
	return true


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var me = world.local_player()
	near = _at(me) if me != null and me.grab_item < 0 else -1
	if lift >= 0.0:
		if near < 0:
			lift = -1.0
		elif me.holding_throw():
			lift += delta
		else:
			var f: float = 0.10 + 0.72 * pow(power(), 1.6) + 0.30 * me._good("arms")
			if power() > 0.93:
				f += 0.12              # (right on the beat)
			lift = -1.0
			me.beating = true
			me._swing = 0.0
			world.request_strike(near, f, "")
	# somebody jumps on it: each looks after their own mover
	if me != null and me.vehicle == null:
		if me.is_on_floor():
			if _fell > 2.6:
				for k in all.size():
					var d: Vector3 = me.global_position - all[k]["pad"]
					if Vector2(d.x, d.z).length() < 0.5 and absf(d.y) < 0.6 and stands(k):
						world.request_strike(k, _of(82.0, _fell), "jump")
			_fell = 0.0
		else:
			_fell = maxf(_fell, -me.velocity.y)
	if multiplayer.is_server():
		_drops()


## Host: what comes down on a pad, and how hard.
func _drops() -> void:
	for it in world.items:
		if it == null or not is_instance_valid(it) or it.sleeping or it.freeze:
			continue
		var p: Vector3 = it.global_position
		for k in all.size():
			var pad: Vector3 = all[k]["pad"]
			var d := p - pad
			if d.x * d.x + d.z * d.z > 6.0 or absf(d.y) > 8.0:
				continue
			var id: int = it.get_instance_id()
			var v: float = -it.linear_velocity.y
			var was: float = _was.get(id, 0.0)
			_was[id] = v
			# (it was falling, and now it isn't: is it lying on the pad?)
			if was > 1.2 and v < was * 0.5 and stands(k) and _covers(it, pad):
				world.strike(k, _of(it.mass, was), 0, "drop")


## Is `pad` underneath that thing?
func _covers(it, pad: Vector3) -> bool:
	var box: AABB = it.global_transform * AABB(-it.half_extents, it.half_extents * 2.0)
	return box.grow(0.12).has_point(Vector3(pad.x, clampf(pad.y, box.position.y - 0.1, box.end.y), pad.z)) and box.position.y < pad.y + 0.45


## What `kg` do at `v` m/s.
static func _of(kg: float, v: float) -> float:
	return sqrt(0.5 * kg * v * v / 3600.0)


## Everybody: it's been hit.
func struck(k: int, f: float, who: int, how: String) -> void:
	if k < 0 or k >= all.size() or not stands(k):
		return
	var s: Dictionary = all[k]
	s["f"] = clampf(f, 0.0, 1.35)
	s["since"] = world.time
	s["rang"] = false
	world.sfx.play_at("bonk" if how == "" else "thud", s["pad"], -1.0, 0.8)
	var pn = world.players.get(who)
	if pn != null and how == "" and not pn.is_local:
		pn.beating = true
		pn._swing = 0.0
	if who == multiplayer.get_unique_id() or who == 0 and _nears(s["pad"], 14.0):
		var h := minf(f, 1.0) * (TOP - LOW) + LOW
		var n := clampi(int(floor((h - 0.95) / 0.74)) + 1, 0, 8)
		var line: String = SAYS[n]
		if f >= 1.0:
			line = DROPPED if how == "drop" else RANG[mini(_rung, RANG.size() - 1)]
			_rung += 1
		get_tree().create_timer(sqrt(2.0 * h / G) + 0.25).timeout.connect(func() -> void:
			if is_instance_valid(world):
				world.voice.note(line, 4.5))


func _nears(p: Vector3, r: float) -> bool:
	var me = world.local_player()
	return me != null and me.global_position.distance_to(p) < r


func _process(_delta: float) -> void:
	if world == null:
		return
	for k in all.size():
		var s: Dictionary = all[k]
		var puck: MeshInstance3D = s["puck"]
		if not is_instance_valid(puck):
			continue
		if not stands(k):
			puck.visible = false
			continue
		var t: float = world.time - s["since"]
		var y := 0.0
		if t < 4.0:
			var f: float = s["f"]
			var v := sqrt(2.0 * G * (TOP - LOW) * f)
			if f >= 1.0:
				# against the bell, and back down again
				var hit := (v - sqrt(maxf(v * v - 2.0 * G * (TOP - LOW), 0.0))) / G
				y = v * t - 0.5 * G * t * t if t < hit else (TOP - LOW) - 0.5 * G * (t - hit) * (t - hit)
				if t >= hit and not s["rang"]:
					s["rang"] = true
					_ring(k)
			else:
				y = v * t - 0.5 * G * t * t
			y = maxf(y, 0.0)
		if k == near and lift >= 0.0:
			y = maxf(y, power() * 1.7)
		puck.position = s["home"] + Vector3(0, y, 0)
	_carpets()


func _ring(k: int) -> void:
	var s: Dictionary = all[k]
	world.sfx.play_at("bell", s["pad"] + Vector3(0, 6.5, 0), 6.0, 1.0)
	if fun != null:
		fun.salvo(s["pad"], 9, int(float(s["since"]) * 10.0) + k)
	var ppl = world.anchors.get("people")
	if ppl != null and ppl.has_method("applaud"):
		ppl.applaud(s["pad"], 22.0, 6.0)


## The carpet, in the hands of whoever's hitting (you, from inside; the others, when they strike).
func _carpets() -> void:
	for id in world.players:
		var p = world.players[id]
		if not is_instance_valid(p):
			continue
		var on: bool = p.is_local and lift >= 0.0 or p._swing >= 0.0 and p.beating
		var m = _mallets.get(id)
		if on and (m == null or not is_instance_valid(m)):
			m = MeshInstance3D.new()
			m.mesh = Arch.book("vp_mallet").whole
			m.set_meta("keep", true)
			world.level_root.add_child(m)
			_mallets[id] = m
		if m != null and is_instance_valid(m):
			m.visible = on
			if on:
				m.global_transform = p.mallet()
