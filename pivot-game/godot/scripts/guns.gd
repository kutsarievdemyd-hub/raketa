## THE ARMY'S LEFTOVERS. Mayor Skimpton has sold the army, and here's what it had in the cellar: nine guns, every one of
## which throws whoever fires it further than whatever it fires. They hang in the ARMY SURPLUS stalls; there's also a
## cannon for people. The models: tools/make_guns.py.
##
## Who's holding what, every shot and every hit are told to everybody by the host ("gun" events). A shot flies over
## every machine by itself (the same seed: the same pillows); what it hits is the host's business. The kick is felt by
## whoever fires, on their own machine and at once: that's the half of it that has to feel right.
## Children and animals: never. They jump clear, or run.
extends Node3D

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const CarBody = preload("res://scripts/car_body.gd")
const Career = preload("res://scripts/career.gd")
const Cars = preload("res://scripts/cars.gd")
const Folk = preload("res://scripts/folk.gd")
const Fx = preload("res://scripts/fx.gd")
const Smash = preload("res://scripts/smash.gd")
const UI = preload("res://scripts/ui.gd")

## long: m from the grip to the muzzle; at: where it's held, from the eyes; wait: s between two shots; kick: m/s, the
## other way; lift: m/s, up; stray: how little one can say about where that's going to be (rad).
const GUNS := {
	"kickback": {"name": "THE KICKBACK", "note": "Pillows go that way. You go this way.", "long": 0.72, "at": Vector3(0.20, -0.25, -0.42), "wait": 0.8, "kick": 18.0, "lift": 6.0, "stray": 0.20, "shot": "pillow", "n": 5, "sound": ["boom", -6.0, 1.9]},
	"sofa": {"name": "THE SOFA CANNON", "note": "Three seats. Have your friends stand close behind you.", "long": 0.86, "at": Vector3(0.30, -0.16, -0.30), "wait": 1.6, "kick": 25.0, "lift": 9.0, "stray": 0.26, "shot": "couch", "n": 1, "sound": ["boom", 2.0, 1.25]},
	"sender": {"name": "RETURN TO SENDER", "note": "It always comes back. Don't be there.", "long": 0.46, "at": Vector3(0.20, -0.27, -0.45), "wait": 2.6, "kick": 6.0, "lift": 2.0, "stray": 0.05, "shot": "parcel", "n": 1, "sound": ["whoosh", 2.0, 0.7]},
	"hiccup": {"name": "THE HICCUP", "note": "Goes off when it wants to. You can't hold it in.", "long": 0.60, "at": Vector3(0.19, -0.26, -0.42), "wait": 0.5, "kick": 5.0, "lift": 8.5, "stray": 0.5, "shot": "hic", "n": 1, "sound": ["glug", 4.0, 1.7]},
	"plunger": {"name": "THE PLUNGER", "note": "Whoever's lighter goes to the other one. It's you.", "long": 0.55, "at": Vector3(0.18, -0.24, -0.40), "wait": 0.7, "kick": 0.0, "lift": 0.0, "stray": 0.0, "shot": "dart", "n": 1, "sound": ["snore", -4.0, 2.2]},
	"balloon": {"name": "THE BALLOONATIC", "note": "Fills somebody up. If you miss, it's you.", "long": 0.64, "at": Vector3(0.19, -0.26, -0.42), "wait": 1.2, "kick": 3.0, "lift": 0.5, "stray": 0.05, "shot": "puff", "n": 1, "sound": ["hiss", 4.0, 1.3]},
	"toaster": {"name": "THE TOASTER", "note": "Comes down in ten seconds. Everybody forgets.", "long": 0.36, "at": Vector3(0.18, -0.32, -0.46), "wait": 1.4, "kick": 0.0, "lift": -6.0, "stray": 0.0, "shot": "toast", "n": 8, "sound": ["ding", 4.0, 0.8]},
	"dip": {"name": "THE UNLUCKY DIP", "note": "Something comes out. You go somewhere.", "long": 0.54, "at": Vector3(0.21, -0.28, -0.44), "wait": 0.9, "kick": 15.0, "lift": 4.0, "stray": 9.0, "shot": "dip", "n": 1, "sound": ["pop", 6.0, 0.6]},
	"trombone": {"name": "THE TROMBONE", "note": "Blows everything away. At both ends.", "long": 0.58, "at": Vector3(0.12, -0.20, -0.40), "wait": 1.5, "kick": 8.0, "lift": 2.0, "stray": 0.06, "shot": "", "n": 0, "sound": ["trombone", 8.0, 0.8]},
}
const ORDER := ["kickback", "sofa", "sender", "hiccup", "plunger", "balloon", "toaster", "dip", "trombone"]

## fast: m/s; g: m/s2 down; r: m; push, up: m/s, what somebody it hits leaves with; hard: 0 (a pillow) .. 1 (a couch):
## what it does to windows, walls and cars; kg: what it weighs to a car; life: s.
const SHOTS := {
	"pillow": {"fast": 25.0, "g": 7.0, "r": 0.28, "push": 8.0, "up": 3.6, "hard": 0.0, "kg": 30.0, "life": 2.5, "look": "gn_pillow"},
	"couch": {"fast": 28.0, "g": 9.8, "r": 0.75, "push": 15.0, "up": 6.5, "hard": 1.0, "kg": 500.0, "life": 7.0, "look": "*couch"},
	"parcel": {"fast": 30.0, "g": 0.0, "r": 0.34, "push": 11.0, "up": 5.0, "hard": 0.35, "kg": 120.0, "life": 6.0, "look": "gn_parcel"},
	"hic": {"fast": 15.0, "g": 12.0, "r": 0.22, "push": 7.0, "up": 5.0, "hard": 0.0, "kg": 40.0, "life": 6.0, "look": "gn_hic"},
	"dart": {"fast": 62.0, "g": 2.0, "r": 0.10, "push": 0.0, "up": 0.0, "hard": 0.0, "kg": 0.0, "life": 0.9, "look": "gn_plunger_dart"},
	"puff": {"fast": 32.0, "g": 1.5, "r": 0.30, "push": 0.0, "up": 0.0, "hard": 0.0, "kg": 0.0, "life": 1.1, "look": "gn_hic"},
	"toast": {"fast": 0.0, "g": 0.0, "r": 0.34, "push": 1.5, "up": 1.0, "hard": 0.1, "kg": 20.0, "life": 12.0, "look": "gn_toast"},
	"cake": {"fast": 21.0, "g": 9.8, "r": 0.40, "push": 7.0, "up": 3.0, "hard": 0.0, "kg": 60.0, "life": 7.0, "look": "*cake"},
	"anchor": {"fast": 24.0, "g": 12.0, "r": 0.50, "push": 14.0, "up": 5.0, "hard": 1.0, "kg": 700.0, "life": 7.0, "look": "*anchor"},
	"toilet": {"fast": 24.0, "g": 9.8, "r": 0.42, "push": 12.0, "up": 5.0, "hard": 0.8, "kg": 350.0, "life": 7.0, "look": "*toilet"},
	"teddy": {"fast": 26.0, "g": 6.0, "r": 0.30, "push": 9.0, "up": 5.0, "hard": 0.0, "kg": 30.0, "life": 7.0, "look": "*teddy"},
	"cod": {"fast": 27.0, "g": 9.8, "r": 0.34, "push": 9.0, "up": 3.0, "hard": 0.0, "kg": 60.0, "life": 7.0, "look": "*cod"},
	"flamingo": {"fast": 30.0, "g": 7.0, "r": 0.32, "push": 8.0, "up": 4.0, "hard": 0.1, "kg": 30.0, "life": 7.0, "look": "*flamingo"},
	"microwave": {"fast": 25.0, "g": 9.8, "r": 0.34, "push": 11.0, "up": 4.0, "hard": 0.6, "kg": 250.0, "life": 7.0, "look": "*microwave"},
	"old_boot": {"fast": 30.0, "g": 9.8, "r": 0.22, "push": 7.0, "up": 3.0, "hard": 0.0, "kg": 20.0, "life": 7.0, "look": "*old_boot"},
}
const DIPS := ["cake", "anchor", "toilet", "teddy", "cod", "flamingo", "microwave", "old_boot"]
const FLAT := ["cake"]                       # (these leave something on the wall)

const SPACE := 75.0                          # kg: a mover
const CREW := 1.7                            # m: that close behind you, friends hold you
const GAPE := 13.0                           # m: how far the trombone reaches (behind: half of it)
const UPWARDS := 9.0                         # s: what goes up
const FULL := 6.0                            # s: how long somebody stays full of helium
const LAUNCH := 43.0                         # m/s: out of the cannon
const TAKE := 2.6                            # m: that near a peg it's within reach

## The stalls: [x, y, z, which way one stands in front of it (its front looks there), what hangs there]
const STALLS := [
	[-26.0, 0.0, 346.0, 0.0, ["kickback", "sofa", "sender", "hiccup", "plunger", "balloon", "toaster", "dip"]],
]
## The cannons: [x, y, z, yaw]
const CANNONS := [[4.0, 0.0, 352.0, 0.0]]

var world: Node = null
var hands := {}                              # id -> what they've got in them ("" or nothing: nothing)
var since := {}                              # id -> when they last fired (our clock)
var mine := ""                               # the local mover's
var last := ""                               # ...and what it was before they put it away
var belt: Array = []                         # what they've picked up so far, in the order of the keys
var near := -1                               # the peg within reach
var near_cannon := -1
var inside := -1                             # the cannon the local mover's in
var pegs: Array = []                         # {at, kind}
var cannons: Array = []                      # {frame, barrel, yaw, pitch, who, since}
var shots: Array = []
var ropes := {}                              # id -> {to, on, at, t}
var full := {}                               # id -> s left of being a balloon
var hauls: Array = []                        # what's hanging on a balloon: {node, t, balloon, was}
var _no := 0                                 # host: the next shot's number
var _clock := 0.0
var _ready_at := 0.0
var _hic := 2.0
var _held := {}                              # id -> [kind, MeshInstance3D]
var _rings: Array = []                       # [node, s, dir]
var _told := {}                              # what the local mover has had explained
var _look := 0.0
var _rng := RandomNumberGenerator.new()
static var _meshes := {}


static func build(c: Dictionary) -> void:
	if not Arch.has("gn_stall"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2310
	var me := (load("res://scripts/guns.gd") as GDScript).new() as Node3D
	me.name = "Guns"
	(c["root"] as Node).add_child(me)
	c["guns"] = me
	for e: Array in STALLS:
		me._stall(c, Vector3(e[0], e[1], e[2]), e[3], e[4], rng)
	for e: Array in CANNONS:
		me._cannon(c, Vector3(e[0], e[1], e[2]), e[3])


func _stall(c: Dictionary, at: Vector3, yaw: float, kinds: Array, rng: RandomNumberGenerator) -> void:
	var it := Arch.put(c, "gn_stall", at, yaw, {"far": 420.0})
	var spots: Dictionary = it["spots"]
	var frame := Transform3D(Basis(Vector3.UP, yaw), at)
	var all: Array = spots.get("peg", [])
	for i in mini(all.size(), kinds.size()):
		var p: Vector3 = all[i][0]
		var m := _piece(kinds[i], 60.0)
		# (along the board, its muzzle to the left, a bit out from it)
		var long: float = GUNS[kinds[i]]["long"]
		m.transform = Transform3D(frame.basis * Basis(Vector3.UP, PI / 2), p + frame.basis * Vector3(long * 0.35, 0.04, -0.06))
		pegs.append({"at": p, "kind": kinds[i], "mesh": m, "face": frame.basis * Vector3(0, 0, -1)})
	if c.has("airport_people") and spots.has("keeper"):
		var k: Array = spots["keeper"][0]
		Airport._who(c, Airport._crowd(c, k[0], 6.0), "ped_soldier", k[0], k[1], "akimbo", rng)


func _cannon(c: Dictionary, at: Vector3, yaw: float) -> void:
	Arch.put(c, "gn_cannon", at, yaw, {"far": 420.0})
	var b := MeshInstance3D.new()
	b.mesh = Arch.book("gn_barrel").whole
	b.visibility_range_end = 420.0
	for k in [["smash", -1], ["keep", true], ["own_range", true]]:
		b.set_meta(k[0], k[1])
	add_child(b)
	var e := {"frame": Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 1.25, 0)), "barrel": b, "yaw": yaw, "pitch": 0.75, "who": 0, "since": -9.0}
	cannons.append(e)
	_aim(e)


func _piece(kind: String, reach: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Arch.book("gn_" + kind).whole
	m.visibility_range_end = reach
	for k in [["smash", -1], ["keep", true], ["own_range", true]]:
		m.set_meta(k[0], k[1])
	add_child(m)
	return m


func _ready() -> void:
	_rng.randomize()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The level's up (world.gd): in free roam, what you've once picked up is yours.
func begin() -> void:
	if world.free_roam and not world.test_mode:
		Career._load()
		for k in Career.data.get("guns", []):
			if GUNS.has(k) and not belt.has(k):
				belt.append(k)
		if not belt.is_empty():
			last = belt[0]


# ------------------------------------------------------------------ in the hands

func holds(id: int) -> String:
	if world != null and id == world.multiplayer.get_unique_id():
		return mine
	return String(hands.get(id, ""))


## Where the gun is that `p` is holding: its grip at the origin, its muzzle towards -z.
func gun_xf(p) -> Transform3D:
	var id: int = p.peer_id
	var g: Dictionary = GUNS[holds(id)]
	var t: float = _clock - float(since.get(id, -9.0))
	var back := exp(-t * 7.0) * smoothstep(0.0, 0.03, t)
	var eye: Transform3D
	if p.is_local and not p.chasing():
		eye = Art.shown(p.camera) if p._from_inside() else Art.shown(p.head)
	else:
		eye = Transform3D(Basis(Vector3.UP, p._face_yaw) * Basis(Vector3.RIGHT, p.pitch), Art.shown(p).origin + Vector3(0, p.EYE, 0))
	var at: Vector3 = g["at"]
	var sway := Vector3(0.004 * sin(_clock * 1.7), 0.005 * sin(_clock * 2.3), 0)
	if holds(id) == "hiccup" and p.is_local and _hic < 0.45:
		sway += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02 * (0.45 - _hic) / 0.45       # (it's coming)
	return eye * Transform3D(Basis(Vector3.RIGHT, back * 0.55), at + sway + Vector3(0, 0.05 * back, 0.20 * back))


## Where the two hands go on it: [left, right].
func grips(p) -> Array:
	var xf := gun_xf(p)
	var g: Dictionary = GUNS[holds(p.peer_id)]
	return [xf * Vector3(-0.02, -0.05, -float(g["long"]) * 0.52), xf * Vector3(0.0, -0.07, 0.03)]


func take(kind: String) -> void:
	if kind != "" and not belt.has(kind):
		belt.append(kind)
		if world.free_roam and not world.test_mode:
			Career._load()
			Career.data["guns"] = belt.duplicate()
			Career.save()
	hold(kind)


## The local mover takes `kind` in their hands ("": nothing).
func hold(kind: String) -> void:
	if kind == mine:
		return
	if mine != "":
		last = mine
	mine = kind
	_hic = _rng.randf_range(1.2, 3.0)
	_ready_at = maxf(_ready_at, _clock + 0.25)
	if kind != "":
		world.sfx.play("clink", -6.0, 0.8)
		if not _told.has(kind):
			_told[kind] = true
			world.voice.note("%s. %s" % [String(GUNS[kind]["name"]).capitalize(), GUNS[kind]["note"]], 5.0)
	else:
		world.sfx.play("release", -8.0)
	world.request_gun(["take", kind])


## How much of the wait is left till it can be fired again, 0..1.
func wait_left() -> float:
	return clampf((_ready_at - _clock) / float(GUNS[mine]["wait"]), 0.0, 1.0) if mine != "" and mine != "hiccup" else 0.0


func next(by: int) -> void:
	if belt.size() > 1 and mine != "":
		hold(belt[posmod(belt.find(mine) + by, belt.size())])


## The local mover has a gun out and may use it (player.gd, every step): `down`: they've just pulled the trigger.
func trigger(p, down: bool, other: bool) -> void:
	if mine == "" or world.parts.arms(p.peer_id) == 0:
		return
	if other and ropes.has(p.peer_id):
		_unhook(p.peer_id)
		return
	if mine == "hiccup":
		if down:
			_hic = minf(_hic, _rng.randf_range(0.3, 1.1))      # (asking nicely sometimes helps)
			world.sfx.play("glug", -10.0, 2.2)
		return
	if down and _clock >= _ready_at:
		fire(p)


func fire(p) -> void:
	var g: Dictionary = GUNS[mine]
	_ready_at = _clock + float(g["wait"])
	var cam: Transform3D = p.looks()
	var eye: Vector3 = cam.origin if not p.chasing() else p.global_position + Vector3(0, p.EYE, 0)
	var dir := -cam.basis.z
	# (from the muzzle, but to where one looks)
	var q := PhysicsRayQueryParameters3D.create(cam.origin, cam.origin + dir * 80.0, 1 | 2 | 8 | 16)
	q.exclude = [p.get_rid()] if p.vehicle == null or not p.vehicle is PhysicsBody3D else [p.get_rid(), p.vehicle.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q) as Dictionary
	var to: Vector3 = hit["position"] if not hit.is_empty() else cam.origin + dir * 80.0
	var at: Vector3 = g["at"]
	var from: Vector3 = eye + cam.basis * (at * Vector3(1, 1, 0.4) + Vector3(0, 0.05, 0)) + dir * 0.55
	if (to - from).dot(dir) > 1.5:
		dir = (to - from).normalized()
	var seed := randi()
	since[p.peer_id] = _clock
	var push := kick(mine, dir, seed)
	if p.vehicle == null:
		var n := behind(p, dir)
		push /= 1.0 + 1.1 * n if mine in ["sofa", "kickback", "dip"] else 1.0
		if world.parts.arms(p.peer_id) == 1:
			push = push.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 1.15      # (one-handed, anything can happen)
		if mine == "toaster":
			p.velocity.y = minf(p.velocity.y, push.y)        # (that one pushes you into the ground)
			p.shake = maxf(p.shake, 0.3)
		elif push.length() > 0.5:
			p.soar(push, mine in ["sofa", "kickback", "dip", "hiccup"] and push.length() > 6.0)
	p.shake = maxf(p.shake, 0.35)
	world.request_gun(["fire", mine, from, dir, seed, to])


## What whoever fires that way gets from it, m/s.
func kick(kind: String, dir: Vector3, seed: int) -> Vector3:
	var g: Dictionary = GUNS[kind]
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var out := -dir
	var stray: float = g["stray"]
	if stray > 3.0:
		out = Vector3(r.randf_range(-1, 1), r.randf_range(-0.1, 0.8), r.randf_range(-1, 1)).normalized()
	else:
		out = (out + Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 1), r.randf_range(-1, 1)) * stray).normalized()
	return out * float(g["kick"]) + Vector3(0, float(g["lift"]), 0)


## How many of the crew stand close behind `p` (or beside them): they're what holds them.
func behind(p, dir: Vector3) -> int:
	var n := 0
	for id in world.players:
		var o = world.players[id]
		if o == p or o.seat >= 0 or o.stunned:
			continue
		var d: Vector3 = o.global_position - p.global_position
		if d.length() < CREW and Vector3(d.x, 0, d.z).normalized().dot(Vector3(dir.x, 0, dir.z).normalized()) < 0.4:
			n += 1
	return n


# ------------------------------------------------------------------ what it does to the one who did it

## The local mover's in the air and it's down to us (player.gd, before each step on foot). True: we've seen to it.
func lying(id: int) -> int:
	for k in cannons.size():
		if int(cannons[k]["who"]) == id:
			return k
	return -1


## Flat on their front in the barrel of number `k`, chin on the rim.
func bed(k: int) -> Transform3D:
	var b: Transform3D = (cannons[k]["barrel"] as Node3D).transform
	return b * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, -0.08, -0.55))


func steer(p, delta: float) -> bool:
	var id: int = p.peer_id
	if float(full.get(id, 0.0)) > 0.0:
		p.velocity.y = move_toward(p.velocity.y, 2.7, 34.0 * delta)
		return true
	if ropes.has(id):
		var r: Dictionary = ropes[id]
		var to := _hook(r)
		var d: Vector3 = to - (p.global_position + Vector3(0, 1.0, 0))
		r["t"] = float(r["t"]) + delta
		if d.length() < 1.5 or float(r["t"]) > 4.0 or r.get("pulls", false):
			if not r.get("pulls", false):
				_unhook(id)
				p.velocity = p.velocity.limit_length(7.0) + Vector3(0, 3.5, 0)        # (and over the edge)
			return false
		p.velocity = p.velocity.move_toward(d.normalized() * 23.0, 110.0 * delta)
		return true
	return false


## In the cannon: one sits tight and looks where one would like to go. True: that's where they are.
func aboard(p, delta: float, can_act: bool, fires: bool, leaves: bool) -> bool:
	if inside < 0:
		return false
	var e: Dictionary = cannons[inside]
	p.pitch = clampf(p.pitch, 0.10, 1.35)
	e["yaw"] = lerp_angle(float(e["yaw"]), p.yaw, 1.0 - exp(-delta * 6.0))
	e["pitch"] = lerpf(float(e["pitch"]), p.pitch, 1.0 - exp(-delta * 6.0))
	_aim(e)
	var b: Transform3D = (e["barrel"] as Node3D).transform
	p.global_position = b * Vector3(0, 0, -1.5) - Vector3(0, 1.25, 0)
	p.velocity = Vector3.ZERO
	if can_act and leaves:
		world.request_gun(["out", inside])
		inside = -1
		p.global_position = (e["frame"] as Transform3D) * Vector3(1.3, -1.2, 2.0)
		p.reset_physics_interpolation()
	elif can_act and fires and _clock - float(e["since"]) > 0.6:
		var dir := -b.basis.z
		world.request_gun(["launch", inside, dir])
		inside = -1
		p.global_position = b * Vector3(0, 0, -2.0) - Vector3(0, 0.7, 0)
		p.reset_physics_interpolation()
		p.soar(dir * LAUNCH, true)
		p.shake = 1.0
	return true


func _aim(e: Dictionary) -> void:
	var f: Transform3D = e["frame"]
	(e["barrel"] as Node3D).transform = Transform3D(Basis(Vector3.UP, float(e["yaw"])) * Basis(Vector3.RIGHT, float(e["pitch"])), f.origin)


# ------------------------------------------------------------------ the host

func asked(id: int, a: Array) -> void:
	if a.is_empty() or not world.players.has(id) or not world.is_playing():
		return
	var p = world.players[id]
	match String(a[0]):
		"take":
			if a.size() > 1 and (a[1] == "" or GUNS.has(a[1])):
				world._event_all("gun", ["take", id, a[1]])
		"fire":
			if a.size() < 6 or not GUNS.has(a[1]) or not (a[2] as Vector3).is_finite() or not (a[3] as Vector3).is_finite() or not (a[5] as Vector3).is_finite():
				return
			if (a[2] as Vector3).distance_to(p.global_position) > 9.0 or p.stunned and a[1] != "hiccup":
				return
			var dir := (a[3] as Vector3).normalized()
			_no += 16
			world._event_all("gun", ["fire", id, a[1], a[2], dir, int(a[4]), _no, a[5]])
			if p.seat >= 0:
				_rock(p, a[1], dir, int(a[4]))
			if a[1] == "trombone":
				_gust(id, a[2], dir)
			elif world.police != null and a[1] in ["sofa", "dip"] and world.free_roam:
				world.police.crime(id, "gun", a[2])
		"unhook":
			if ropes.has(id):
				world._event_all("gun", ["unhook", id])
		"bowl":
			# somebody's come flying and has somebody else in the way
			if a.size() > 2 and (a[2] as Vector3).is_finite():
				_bowl(id, int(a[1]), (a[2] as Vector3).limit_length(30.0))
		"in":
			var k := int(a[1])
			if k >= 0 and k < cannons.size() and int(cannons[k]["who"]) == 0 and p.global_position.distance_to((cannons[k]["frame"] as Transform3D).origin) < 5.0:
				world._event_all("gun", ["in", id, k])
		"out":
			var k := int(a[1])
			if k >= 0 and k < cannons.size() and int(cannons[k]["who"]) == id:
				world._event_all("gun", ["out", id, k])
		"launch":
			var k := int(a[1])
			if k >= 0 and k < cannons.size() and int(cannons[k]["who"]) == id and (a[2] as Vector3).is_finite():
				world._event_all("gun", ["launch", id, k, (a[2] as Vector3).normalized()])


## Host: somebody who's just turned up gets to know who's holding what.
func catch_up(id: int) -> void:
	for k in hands:
		if String(hands[k]) != "":
			world._event_to(id, "gun", ["take", k, hands[k]])
	for k in cannons.size():
		if int(cannons[k]["who"]) != 0:
			world._event_to(id, "gun", ["in", cannons[k]["who"], k])


## Host: fired from a seat, it's the car that gets the kick (or the boat: that's an engine).
func _rock(p, kind: String, dir: Vector3, seed: int) -> void:
	var v = p.vehicle
	if v == null or v.kind in ["ship", "ride", "train"] or v.freeze:
		return
	var push := kick(kind, dir, seed)
	v.sleeping = false
	v.linear_velocity += (push * minf(SPACE * 5.0 / v.mass, 0.9)).limit_length(13.0)
	v.angular_velocity += push.cross(Vector3.UP) * -0.02
	v._forget_speed()


## Host: the trombone: everything in front of it goes, and so does everything behind.
func _gust(id: int, from: Vector3, dir: Vector3) -> void:
	for it in world.items:
		if it.sold or it.freeze or it.strapped:
			continue
		var w := blow(from, dir, it.global_position)
		if w != Vector3.ZERO:
			it.blown(w * clampf(pow(30.0 / it.mass, 0.5), 0.25, 1.2), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 4.0)
	for v in world.vehicles:
		if v == null or v.kind in ["ship", "ride", "train"] or v.freeze or v == world.players[id].vehicle:
			continue
		var w := blow(from, dir, v.global_position + Vector3(0, 0.8, 0))
		if w != Vector3.ZERO:
			v.sleeping = false
			v.linear_velocity += w * clampf(450.0 / v.mass, 0.05, 1.0)
			v._forget_speed()
	for o in world.players:
		var q = world.players[o]
		if o != id and q.seat < 0:
			var w := blow(from, dir, q.global_position + Vector3(0, 0.9, 0))
			if w != Vector3.ZERO:
				world._event_to(o, "gunned", [w, true])
				world.parts.hit(o, w, 0.25)


## What the trombone at `from`, pointing along `dir`, does to something at `p`.
static func blow(from: Vector3, dir: Vector3, p: Vector3) -> Vector3:
	var d := p - from
	var f := d.dot(dir)
	var reach := GAPE if f > 0.0 else GAPE * 0.5
	var side := (d - dir * f).length()
	if absf(f) > reach or absf(f) < 0.2 or side > 1.2 + absf(f) * 0.45:
		return Vector3.ZERO
	var k := 1.0 - absf(f) / reach
	return (dir * signf(f) * lerpf(5.0, 17.0, k) * (1.0 if f > 0.0 else 0.75) + Vector3(0, lerpf(2.0, 6.0, k), 0))


func _bowl(id: int, key: int, vel: Vector3) -> void:
	var at: Vector3 = world.players[id].global_position
	world._event_all("gun", ["hit", 0, id, "pillow", at + Vector3(0, 0.9, 0), vel.normalized(), "ped", key, vel * 0.55 + Vector3(0, 3.0, 0)])


## Host: shot `s` has hit `body` (or person `who`) at `at`.
func _struck(s: Dictionary, body, who: int, at: Vector3, n: Vector3) -> void:
	var spec: Dictionary = SHOTS[s["kind"]]
	var dir: Vector3 = (s["vel"] as Vector3).normalized()
	var hard: float = spec["hard"]
	var what := "wall"
	var key = 0
	var vel := Vector3(dir.x, 0, dir.z).normalized() * float(spec["push"]) + Vector3(0, float(spec["up"]), 0)
	if who >= 0:
		what = "ped"
		key = who
		if world.police != null:
			world.police.punched(int(s["by"]), who, at)
	elif body != null and is_instance_valid(body):
		if body.get("peer_id") != null:
			what = "player"
			key = int(body.peer_id)
		elif body.is_in_group("items"):
			what = "item"
			key = int(body.item_id)
		elif world.vehicles.has(body):
			what = "vehicle"
			key = world.vehicles.find(body)
		elif body is RigidBody3D and not body.freeze:
			what = "loose"
		elif body.has_meta("glass"):
			what = "glass"
			key = body.get_meta("glass")
	match String(s["kind"]):
		"dart":
			_stick(int(s["by"]), what, key, at, n, body)
			return
		"puff":
			_fill(s, what, key, at)
			return
	match what:
		"player":
			world._event_to(int(key), "gunned", [vel, float(spec["push"]) > 7.5])
			world.parts.hit(int(key), vel, {"couch": 0.95, "anchor": 0.95, "toilet": 0.8, "microwave": 0.7, "parcel": 0.5, "pillow": 0.10}.get(s["kind"], 0.3))
		"item":
			body.blown((dir + Vector3(0, 0.35, 0)) * float(spec["push"]) * clampf(pow(float(spec["kg"]) / body.mass, 0.5), 0.15, 1.3), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 4.0)
		"vehicle":
			if not body.kind in ["ship", "ride", "train"] and not body.freeze:
				var dv: float = float(s["vel"].length()) * float(spec["kg"]) / (body.mass + float(spec["kg"]))
				body.sleeping = false
				body.linear_velocity += dir * dv + Vector3(0, dv * 0.25, 0)
				body._forget_speed()
				if hard >= 0.3:
					world._truck_dent(2.5 + 6.0 * hard, dir, at, body, 0.5 + 0.5 * hard)
		"glass":
			if key is Array and key.size() == 2:
				world.break_glass(int(key[0]), int(key[1]), dir * 8.0)
	world._event_all("gun", ["hit", s["no"], s["by"], s["kind"], at, n, what, key, vel])
	if hard >= 0.3:
		smack(at, dir, hard)


## Host: what something as hard as that does to what's standing there (1: a couch).
func smack(at: Vector3, dir: Vector3, hard: float) -> void:
	for idx in Smash.within(at, 0.5 + 0.8 * hard):
		Smash.smash(world, idx, dir * (5.0 + 6.0 * hard))
	var tr = world.anchors.get("traffic")
	if tr != null:
		for car in tr.cars.duplicate():
			var b: Node3D = car.body
			if b.global_position.distance_to(at) < 3.2 and hard > 0.5:
				world.wreck_traffic(car.id, b.global_transform, dir * 5.0 * hard + Vector3(0, 2.0, 0), dir.cross(Vector3.UP) * -1.0, at, dir, 5.0 + 4.0 * hard, randi())
				break
	if world.shells != null:
		for e in world.shells.floors(Vector2(at.x, at.z), 1.6, at.y - 1.2, at.y + 1.2):
			if hard > 0.5:
				world.shells.blast(at, 0.6 + 0.8 * hard, 7.0, e[0], true)
			world.shells.shatter(e[0], at, 1.0 + 1.2 * hard)


## Host: the plunger's stuck to something. Whoever's lighter goes to the other one.
func _stick(by: int, what: String, key, at: Vector3, n: Vector3, body) -> void:
	var p = world.players.get(by)
	if p == null:
		return
	match what:
		"player", "ped":
			var to: Vector3 = p.global_position + Vector3(0, 1.0, 0) - at
			var v := to.normalized() * clampf(to.length() * 1.3, 6.0, 20.0) + Vector3(0, 3.5, 0)
			if what == "player":
				world._event_to(int(key), "gunned", [v, true])
				world.parts.hit(int(key), v * 1.6, 0.45)      # (it came off in the end, just not the way one thought)
			world._event_all("gun", ["hit", 0, by, "dart", at, n, what, key, v * (1.0 if what == "player" else 0.5)])
			return
		"item":
			if body.mass < SPACE and not body.strapped:
				var to: Vector3 = p.global_position + Vector3(0, 1.2, 0) - at
				body.blown(to.normalized() * clampf(to.length() * 1.5, 5.0, 17.0) + Vector3(0, 3.0, 0), Vector3.ONE)
				world._event_all("gun", ["hit", 0, by, "dart", at, n, what, key, Vector3.ZERO])
				return
		"loose":
			if (body as RigidBody3D).mass < SPACE:
				world._event_all("gun", ["hit", 0, by, "dart", at, n, what, 0, (p.global_position + Vector3(0, 1.2, 0) - at).normalized() * 11.0 + Vector3(0, 3, 0)])
				return
	var vi := -1
	var l := at
	if what == "vehicle":
		vi = int(key)
		l = (body as Node3D).global_transform.affine_inverse() * at
	world._event_all("gun", ["rope", by, l, vi])
	if p.seat >= 0 and p.vehicle != null and not p.vehicle.kind in ["ship", "ride", "train"] and not p.vehicle.freeze:
		# from a seat it's the car that's pulled
		var d: Vector3 = at - p.vehicle.global_position
		p.vehicle.linear_velocity += d.normalized() * minf(9.0, 9000.0 / p.vehicle.mass)
		p.vehicle._forget_speed()


## Host: the helium's in somebody.
func _fill(s: Dictionary, what: String, key, at: Vector3) -> void:
	match what:
		"player", "ped", "item", "vehicle", "loose":
			if what == "vehicle" and world.vehicles[int(key)].kind in ["ship", "ride", "train"]:
				pass
			else:
				world._event_all("gun", ["full", s["no"], what, key, at])
				return
	# (missed: it's the one who fired who gets it)
	world._event_all("gun", ["full", s["no"], "player", s["by"], at])


# ------------------------------------------------------------------ everybody

func told(a: Array) -> void:
	var me = world.local_player()
	match String(a[0]):
		"take":
			hands[int(a[1])] = a[2]
		"fire":
			var id: int = a[1]
			if me == null or id != me.peer_id:
				since[id] = _clock
			_fired(id, a[2], a[3], a[4], a[5], a[6], a[7])
		"hit":
			_hit(a)
		"rope":
			ropes[int(a[1])] = {"to": a[2], "vi": a[3], "t": 0.0, "since": _clock}
			world.sfx.play_at("pop", _hook(ropes[int(a[1])]), 2.0, 0.7)
		"unhook":
			ropes.erase(int(a[1]))
		"full":
			_over(int(a[1]), a[4], false)
			_filled(a[2], a[3], a[4])
		"in":
			cannons[int(a[2])]["who"] = int(a[1])
			cannons[int(a[2])]["since"] = _clock
			world.sfx.play_at("clink", (cannons[int(a[2])]["frame"] as Transform3D).origin, 2.0, 0.6)
			if me != null and me.peer_id == int(a[1]):
				inside = int(a[2])
				hold("")
				me.release(false)
				me.yaw = float(cannons[inside]["yaw"])
				me.pitch = float(cannons[inside]["pitch"])
				me.reset_physics_interpolation()
				world.voice.note("Look where you'd like to land. Left mouse button: go.", 5.0)
		"out":
			cannons[int(a[2])]["who"] = 0
		"launch":
			var e: Dictionary = cannons[int(a[2])]
			e["who"] = 0
			e["since"] = _clock
			var mouth: Vector3 = (e["frame"] as Transform3D).origin + (a[3] as Vector3) * 1.9
			world.sfx.play_at("boom", mouth, 8.0, 1.2)
			world.sfx.play_at("whoosh", mouth, 4.0, 0.6)
			Fx.dust(world.level_root, mouth, 2.4, Color("#F4F1E8"))
			Fx.balls(world.level_root, mouth, [Color("#FFD23F"), Color("#C9302C"), Color("#2F7FB8"), Color.WHITE], 26, 0.07, 9.0)
			world._shake = maxf(world._shake, clampf(1.0 - mouth.distance_to(_ear()) / 40.0, 0.0, 0.8))
			if world.anchors.get("people") != null:
				world.anchors["people"].applaud(mouth, 30.0)


func _ear() -> Vector3:
	var me = world.local_player()
	return me.global_position if me != null else Vector3.ZERO


func _fired(id: int, kind: String, from: Vector3, dir: Vector3, seed: int, no: int, to: Vector3) -> void:
	var g: Dictionary = GUNS[kind]
	var s: Array = g["sound"]
	var r := RandomNumberGenerator.new()
	r.seed = seed
	world.sfx.play_at(s[0], from, s[1], float(s[2]) * r.randf_range(0.93, 1.07))
	match kind:
		"kickback":
			Fx.fluff(world.level_root, from + dir * 0.4, 10)
			Fx.dust(world.level_root, from + dir * 0.5, 0.6, Color("#F4F1E8"))
		"sofa":
			Fx.dust(world.level_root, from + dir * 0.7, 1.6)
			Fx.fluff(world.level_root, from + dir * 0.6, 14)
			world._shake = maxf(world._shake, clampf(0.7 - from.distance_to(_ear()) / 30.0, 0.0, 0.5))
		"hiccup":
			Fx.balls(world.level_root, from + dir * 0.3, [Color("#8FD84A"), Color("#C9F29A")], 8, 0.04, 2.0)
		"dip":
			Fx.balls(world.level_root, from + dir * 0.4, [Color("#FFD23F"), Color("#D8433B"), Color("#2F7FB8")], 10, 0.04, 4.0)
		"trombone":
			_toot(id, from, dir)
	var what: String = g["shot"]
	if what == "dip":
		what = DIPS[r.randi() % DIPS.size()]
	for i in int(g["n"]):
		var d := dir
		if int(g["n"]) > 1 and what == "pillow":
			d = (dir + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * 0.10).normalized()
		_launch(id, what, from, d, no + i, to, r)
	_scare(from)


func _scare(at: Vector3) -> void:
	if world.anchors.get("people") != null:
		world.anchors["people"].scare(at, 16.0, 4.0)
	get_tree().call_group("flocks", "scare_from", at)
	if world.anchors.get("herds") != null:
		world.anchors["herds"].scare(at, 45.0)


func _launch(id: int, kind: String, from: Vector3, dir: Vector3, no: int, to: Vector3, r: RandomNumberGenerator) -> void:
	var spec: Dictionary = SHOTS[kind]
	var n := Node3D.new()
	add_child(n)
	n.global_position = from
	n.add_child(look(String(spec["look"])))
	if kind == "puff":
		n.scale = Vector3.ONE * 0.9
	var s := {"no": no, "by": id, "kind": kind, "at": from, "from": from, "vel": dir * float(spec["fast"]) * r.randf_range(0.95, 1.05), "t": 0.0, "node": n, "over": false, "bounces": 5 if kind == "hic" else 0,
		"spin": Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * (7.0 if kind != "couch" else 2.5), "had": []}
	n.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	if kind == "toast":
		# up, out of sight, and down again round where one looked
		var ring := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * 3.0
		var land := to + Vector3(ring.x, 0, ring.y)
		var secs := UPWARDS + r.randf_range(-0.7, 1.3)
		s["vel"] = Vector3((land.x - from.x) / secs, 0.0, (land.z - from.z) / secs)
		s["secs"] = secs
		s["land"] = land
	shots.append(s)


## What one of them looks like: a model of ours, or ("*") a thing one can pick up, its middle at the origin.
static func look(what: String) -> Node3D:
	if not what.begins_with("*"):
		var m := MeshInstance3D.new()
		m.mesh = Arch.book(what).whole
		return m
	var kind := what.substr(1)
	var n: Node3D = Art.folded(kind)
	n.position = -load("res://scripts/interiors.gd").model_aabb(kind).get_center()
	return n


func _hit(a: Array) -> void:
	var no: int = a[1]
	var by: int = a[2]
	var kind: String = a[3]
	var at: Vector3 = a[4]
	var n: Vector3 = a[5]
	var vel: Vector3 = a[8]
	var spec: Dictionary = SHOTS[kind]
	var dir := Vector3(vel.x, 0, vel.z).normalized()
	match String(a[6]):
		"ped":
			var ppl = world.anchors.get("people")
			if ppl != null:
				var key := int(a[7])
				var p = ppl.walkers[key] if key >= 0 and key < ppl.walkers.size() else ppl.others.get(key)
				if p != null and not p.fresh:
					if ppl.QUICK.has(p.kind):
						ppl._jump_clear(p, vel, Vector3.ZERO, 0.6)
					else:
						ppl.knock(p, vel, 5.0, "ped_hit", 2.0)
			world.sfx.play_at("punch" if kind != "pillow" else "thud", at, 2.0, randf_range(0.9, 1.2))
		"loose":
			pass
		"player":
			world.sfx.play_at("punch", at, 2.0, randf_range(0.9, 1.1))
		"vehicle":
			world.sfx.play_at("bonk" if float(spec["hard"]) < 0.3 else "crunch", at, 2.0, randf_range(0.9, 1.1))
	# everybody's own loose things, and the cars that stand about
	for e in _about(at, 0.6 + float(spec["r"])):
		var b: RigidBody3D = e
		if b is CarBody:
			if float(spec["hard"]) >= 0.3:
				b.sleeping = false
				b.hit(at, dir * 7.0 * float(spec["hard"]), 3.0 + 6.0 * float(spec["hard"]), no + b.no)
				b.shove(b.linear_velocity + dir * 20.0 * float(spec["kg"]) / (b.mass + float(spec["kg"])), b.angular_velocity + dir.cross(Vector3.UP) * -0.8)
		else:
			b.sleeping = false
			b.linear_velocity += vel * clampf(pow(float(spec["kg"]) / b.mass, 0.5), 0.05, 1.3) if kind != "dart" else vel
			b.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 4.0
	if no > 0:
		_over(no, at, true, n)
	elif kind != "dart":
		Fx.dust(world.level_root, at, 0.6)
	if by == world.multiplayer.get_unique_id() and String(a[6]) in ["ped", "player"] and not world.test_mode:
		world.sfx.play("pop", -8.0, 1.6)


## The physics' own loose bodies within `r` of `at` (everybody's own: not cargo, not vehicles).
func _about(at: Vector3, r: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	q.shape = ball
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = 1 | 16 | 64
	var out: Array = []
	for h in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var b = h["collider"]
		if b is RigidBody3D and not b.freeze and not b in out and not b.is_in_group("items") and not b.is_in_group("truck") and b.collision_layer & 2 == 0:
			out.append(b)
	return out


## Shot number `no` is over: what's left of it.
func _over(no: int, at: Vector3, loud := true, n := Vector3.UP) -> void:
	for i in shots.size():
		var s: Dictionary = shots[i]
		if int(s["no"]) != no:
			continue
		if not s["over"]:
			_burst(s, at, loud, n)
		_gone(s)
		shots.remove_at(i)
		return


func _gone(s: Dictionary) -> void:
	if is_instance_valid(s["node"]):
		(s["node"] as Node).queue_free()


func _burst(s: Dictionary, at: Vector3, loud := true, n := Vector3.UP) -> void:
	s["over"] = true
	if is_instance_valid(s["node"]):
		(s["node"] as Node3D).visible = false
	var root: Node = world.level_root
	var k: String = s["kind"]
	match k:
		"pillow":
			Fx.fluff(root, at, 16)
			world.sfx.play_at("pop", at, -6.0, randf_range(0.6, 0.8))
		"couch":
			Fx.fluff(root, at, 24)
			Fx.splinters(root, at, Color("#6E5138"), 14, 0.6, 6.0)
			Fx.shards(root, at, [Color("#3FA79B"), Color("#F0CF94")], 14, 0.28, 6.0)
			Fx.dust(root, at, 1.8)
			world.sfx.play_at("crash", at, 6.0, randf_range(0.8, 1.0))
			world.sfx.play_at("boing", at, 0.0, 0.6)
			world._shake = maxf(world._shake, clampf(0.8 - at.distance_to(_ear()) / 30.0, 0.0, 0.5))
		"parcel":
			Fx.shards(root, at, [Color("#E3C79A"), Color("#CDB48A")], 12, 0.14, 4.0, true)
			Fx.balls(root, at, [Color.WHITE], 14, 0.03, 3.0)
			world.sfx.play_at("crunch", at, -2.0, 1.5)
		"hic":
			Fx.balls(root, at, [Color("#8FD84A"), Color("#C9F29A")], 10, 0.05, 3.0)
			world.sfx.play_at("pop", at, 0.0, 1.3)
		"toast":
			Fx.shards(root, at, [Color("#C98A45"), Color("#F0CF94")], 8, 0.07, 2.5)
			world.sfx.play_at("crunch", at, -6.0, 1.9)
		"dart", "puff":
			world.sfx.play_at("pop", at, -4.0, 1.5)
		"cake":
			Fx.balls(root, at, [Color("#FFF6E4"), Color("#F2799B"), Color("#D7263D")], 22, 0.08, 4.0)
			Fx.fluff(root, at, 8)
			world.sfx.play_at("splash", at, -2.0, 1.6)
		"cod", "teddy":
			world.sfx.play_at("thud", at, 0.0, 1.2 if k == "teddy" else 0.8)
			Fx.fluff(root, at, 8) if k == "teddy" else Fx.splash(root, at, 0.3)
		_:
			var m := look(String(SHOTS[k]["look"]))
			Fx.shards(root, at, Fx.colors_of(m), 12, 0.16, 5.0)
			m.free()
			Fx.dust(root, at, 0.8)
			world.sfx.play_at("clang" if k in ["anchor", "microwave"] else "shatter", at, 2.0, randf_range(0.8, 1.1))


# ------------------------------------------------------------------ helium

func _filled(what: String, key, at: Vector3) -> void:
	world.sfx.play_at("hiss", at, 6.0, 1.5)
	match what:
		"player":
			full[int(key)] = FULL
			var me = world.local_player()
			if me != null and me.peer_id == int(key):
				me.release(false)
				me.velocity.y = maxf(me.velocity.y, 1.0)
		"ped":
			var ppl = world.anchors.get("people")
			if ppl == null:
				return
			var p = ppl.walkers[int(key)] if int(key) >= 0 and int(key) < ppl.walkers.size() else ppl.others.get(int(key))
			if p == null or p.fresh:
				return
			if ppl.QUICK.has(p.kind):
				ppl._jump_clear(p, Vector3.FORWARD, Vector3.ZERO, 0.6)
				return
			ppl.knock(p, Vector3(randf_range(-1, 1), 2.5, randf_range(-1, 1)), 1.0, "ped_hit", FULL + 1.4)
			if p.node.has_meta("ragdoll") and is_instance_valid(p.node.get_meta("ragdoll")):
				_haul(p.node.get_meta("ragdoll"), (p.node.get_meta("ragdoll").body as Dictionary).values(), p.node)
		"item":
			var it = world.item_by_id(int(key))
			if it != null:
				_haul(it, [it], null)
		"vehicle":
			var v = world.vehicles[int(key)]
			if v != null:
				_haul(v, [v], null)
		"loose":
			for b in _about(at, 0.8):
				_haul(b, [b], null)
				break


## These bodies are lighter than air for a while.
func _haul(on: Node3D, bodies: Array, who) -> void:
	for h in hauls:
		if h["on"] == on:
			h["t"] = FULL
			return
	var was: Array = []
	for b: RigidBody3D in bodies:
		was.append([b, b.gravity_scale, b.linear_damp])
		b.sleeping = false
		b.gravity_scale = -0.16 if who == null else -0.3
		b.linear_damp = 1.0
	var bag: MeshInstance3D = null
	if who == null:
		# (a thing gets a balloon to hang on; somebody IS the balloon)
		bag = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.15
		s.radial_segments = 24
		s.rings = 12
		bag.mesh = s
		bag.material_override = Art.flat(Color("#FF7FB0"), 0.3)
		add_child(bag)
	hauls.append({"on": on, "t": FULL, "was": was, "bag": bag, "who": who, "size": 1.0 if not on is VehicleBody3D and not world.vehicles.has(on) else 3.4})


func _let_down(h: Dictionary) -> void:
	for e in h["was"]:
		if is_instance_valid(e[0]):
			e[0].gravity_scale = e[1]
			e[0].linear_damp = e[2]
			e[0].sleeping = false
	var at := Vector3.ZERO
	if is_instance_valid(h["on"]):
		at = (h["on"] as Node3D).global_position + Vector3(0, 1.0, 0)
		if h["who"] == null and is_instance_valid(h["bag"]):
			at = (h["bag"] as Node3D).global_position
	if is_instance_valid(h["bag"]):
		(h["bag"] as Node).queue_free()
	if h["who"] != null and is_instance_valid(h["who"]):
		_plump(h["who"], 0.0)
	if at != Vector3.ZERO:
		world.sfx.play_at("pop", at, 8.0, 0.8)
		Fx.shards(world.level_root, at, [Color("#FF7FB0")], 10, 0.12, 5.0, true)


## Somebody's as round as that (0..1).
static func _plump(f: Node3D, k: float) -> void:
	var sk: Skeleton3D = f.get("sk")
	if sk == null:
		return
	sk.set_bone_pose_scale(Folk.CHEST, Vector3(1.0 + 0.9 * k, 1.0 + 0.12 * k, 1.0 + 1.1 * k))


# ------------------------------------------------------------------ the trombone

func _toot(id: int, from: Vector3, dir: Vector3) -> void:
	for d in [dir, -dir]:
		for i in 3:
			var m := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.86
			t.outer_radius = 1.0
			t.rings = 28
			t.ring_segments = 6
			m.mesh = t
			m.material_override = Art.flat(Color("#FFE9A8"), 0.5)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visible = false
			add_child(m)
			_rings.append([m, -0.09 * i, from, d, 1.0 if d == dir else 0.5])
	Fx.dust(world.level_root, from + dir * 2.0, 1.2)
	# everybody's own: loose things, people
	for b: RigidBody3D in _about(from + dir * 4.0, 7.0):
		var w := blow(from, dir, b.global_position)
		if w == Vector3.ZERO:
			continue
		b.sleeping = false
		if b is CarBody:
			b.shove(b.linear_velocity + w * 0.25, Vector3.ZERO)
		else:
			b.linear_velocity += w * clampf(pow(30.0 / b.mass, 0.5), 0.1, 1.3)
			b.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 5.0
	var ppl = world.anchors.get("people")
	if ppl != null:
		for p in ppl._near(from, GAPE + 1.0):
			var w := blow(from, dir, p.at + Vector3(0, 0.9, 0))
			if w == Vector3.ZERO:
				continue
			if ppl.QUICK.has(p.kind):
				ppl._jump_clear(p, w, Vector3.ZERO, 0.6)
			else:
				ppl.knock(p, w * 0.75, 6.0, "ped_hit", 2.0)


# ------------------------------------------------------------------ on a string

func _hook(r: Dictionary) -> Vector3:
	var vi := int(r["vi"])
	var v = world.vehicles[vi] if vi >= 0 and vi < world.vehicles.size() else null
	return v.global_transform * (r["to"] as Vector3) if v != null else r["to"]


func _unhook(id: int) -> void:
	ropes.erase(id)
	world.request_gun(["unhook"])


# ------------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	if world == null:
		return
	_clock += delta
	var host: bool = world.multiplayer.is_server()
	var me = world.local_player()
	_look -= delta
	if _look <= 0.0:
		_look = 0.15
		_look_round(me)
	# (it doesn't ask)
	if mine == "hiccup" and me != null and world.can_move() and not Net.covered():
		_hic -= delta
		if _hic <= 0.0:
			_hic = _rng.randf_range(1.4, 5.0)
			fire(me)
	for id in full.keys():
		full[id] = float(full[id]) - delta
		if full[id] <= 0.0:
			full.erase(id)
			var p = world.players.get(id)
			if p != null:
				world.sfx.play_at("pop", p.global_position + Vector3(0, 1.2, 0), 8.0, 0.8)
				Fx.shards(world.level_root, p.global_position + Vector3(0, 1.2, 0), [Color("#FF7FB0")], 10, 0.12, 5.0, true)
				if p == me:
					me.soar(Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), true)
	for i in range(hauls.size() - 1, -1, -1):
		var h: Dictionary = hauls[i]
		h["t"] = float(h["t"]) - delta
		if h["t"] <= 0.0 or not is_instance_valid(h["on"]):
			hauls.remove_at(i)
			_let_down(h)
	for i in range(shots.size() - 1, -1, -1):
		if i < shots.size():
			_fly(shots[i], delta, host)


func _fly(s: Dictionary, delta: float, host: bool) -> void:
	var spec: Dictionary = SHOTS[s["kind"]]
	s["t"] = float(s["t"]) + delta
	var t: float = s["t"]
	if t > float(spec["life"]) + 1.0:
		_gone(s)
		shots.erase(s)
		return
	if s["over"]:
		return
	var a: Vector3 = s["at"]
	var v: Vector3 = s["vel"]
	var b := a
	match String(s["kind"]):
		"toast":
			var k: float = t / float(s["secs"])
			var land: Vector3 = s["land"]
			var from: Vector3 = s["from"]
			b = from.lerp(land, minf(k, 1.15))
			b.y = lerpf(from.y, land.y, k) + 68.0 * 4.0 * k * (1.0 - k)
			s["vel"] = (b - a) / delta
			v = s["vel"]
		"parcel":
			# out, slower and slower, and back to where it was sent from
			if t > 0.75:
				var home: Vector3 = (s["from"] as Vector3) - a
				var want := home.normalized() * minf(34.0, 8.0 + 26.0 * (t - 0.75))
				s["vel"] = v.move_toward(want, 75.0 * delta)
				if home.length() < 1.0 and t > 1.1:
					if host:
						var there = null
						for id in world.players:
							if world.players[id].seat < 0 and (world.players[id].global_position + Vector3(0, 1.0, 0)).distance_to(a) < 1.9:
								there = world.players[id]
						_struck(s, there, -1, a, Vector3.UP)
					else:
						_burst(s, a)
					return
			b = a + (s["vel"] as Vector3) * delta
		_:
			s["vel"] = v + Vector3(0, -float(spec["g"]) * delta, 0)
			b = a + (s["vel"] as Vector3) * delta
	v = s["vel"]
	# what's in the way
	if t > float(spec["life"]):
		if s["kind"] == "dart":
			_over(int(s["no"]), a, false)       # (there was nothing out there to stick to)
		elif host:
			_struck(s, null, -1, a, Vector3.UP)
		else:
			_burst(s, a)
		return
	var hit := {}
	if s["kind"] != "toast" or t > float(s["secs"]) * 0.5:
		var q := PhysicsRayQueryParameters3D.create(a, b + v.normalized() * float(spec["r"]) * 0.6, 1 | 2 | 8 | 16)
		q.hit_from_inside = false
		var by = world.players.get(int(s["by"]))
		if by != null and t < (0.5 if s["kind"] != "parcel" else 0.8):
			q.exclude = [by.get_rid()] if by.vehicle == null or not by.vehicle is PhysicsBody3D else [by.get_rid(), by.vehicle.get_rid()]
		hit = get_world_3d().direct_space_state.intersect_ray(q)
	if host:
		var who := _whom(a, b, float(spec["r"]), s)
		if who >= 0:
			_struck(s, null, who, b, -v.normalized())
			return
	if b.y < -1.25 and (hit.is_empty() or (hit["position"] as Vector3).y < -1.25) and t > 0.05 and _at_sea(b):
		Fx.splash(world.level_root, Vector3(b.x, -1.2, b.z), 0.8)
		world.sfx.play_at("splash", b, 0.0, 1.2)
		_gone(s)
		shots.erase(s)
		return
	if not hit.is_empty():
		var body = hit["collider"]
		var n: Vector3 = hit["normal"]
		if int(s["bounces"]) > 0 and not (body.get("peer_id") != null or body.is_in_group("items")):
			s["bounces"] = int(s["bounces"]) - 1
			s["vel"] = v.bounce(n) * 0.86
			s["at"] = (hit["position"] as Vector3) + n * 0.12
			world.sfx.play_at("boing", hit["position"], -6.0, randf_range(1.2, 1.6))
			_show(s, delta)
			return
		if host:
			_struck(s, body, -1, hit["position"], n)
		else:
			_burst(s, hit["position"], true, n)
		return
	s["at"] = b
	_show(s, delta)


static func _at_sea(p: Vector3) -> bool:
	return p.y < -1.25


func _show(s: Dictionary, delta: float) -> void:
	var n: Node3D = s["node"]
	if not is_instance_valid(n):
		return
	n.global_position = s["at"]
	if s["kind"] in ["dart"]:
		n.look_at(n.global_position + (s["vel"] as Vector3), Vector3.UP if absf((s["vel"] as Vector3).normalized().y) < 0.98 else Vector3.RIGHT)
	else:
		n.rotate(((s["spin"] as Vector3) + Vector3(0.001, 0, 0)).normalized(), (s["spin"] as Vector3).length() * delta)


## Somebody in the street between `a` and `b`? Their number, or -1.
func _whom(a: Vector3, b: Vector3, r: float, s: Dictionary) -> int:
	var ppl = world.anchors.get("people")
	if ppl == null:
		return -1
	for p in ppl._near(b, 2.5 + a.distance_to(b)):
		if p.state == ppl.DOWN or (s["had"] as Array).has(p.id):
			continue
		var c := Geometry3D.get_closest_point_to_segment(p.at + Vector3(0, 0.95, 0), a, b)
		if absf(c.y - p.at.y - 0.95) < 0.95 + r and Vector2(c.x - p.at.x, c.z - p.at.z).length() < 0.34 + r:
			if ppl.QUICK.has(p.kind):
				# (children see it coming)
				(s["had"] as Array).append(p.id)
				ppl._jump_clear(p, s["vel"], Vector3.ZERO, 0.6)
				continue
			return p.id
	return -1


## The local mover's flying and there's somebody in the way: they both go (player.gd).
func bowls(p) -> bool:
	var ppl = world.anchors.get("people")
	if ppl == null:
		return false
	var who: int = ppl.in_front(p.global_position, p.velocity, 1.5)
	if who >= 0:
		world.request_gun(["bowl", who, p.velocity])
	return who >= 0


func _look_round(me) -> void:
	near = -1
	near_cannon = -1
	if me == null or me.vehicle != null or me.stunned or not world.is_playing() or inside >= 0:
		return
	var eye: Vector3 = me.global_position + Vector3(0, me.EYE, 0)
	var dir: Vector3 = -me.camera.global_basis.z
	var best := 0.86
	for i in pegs.size():
		var d: Vector3 = (pegs[i]["at"] as Vector3) - eye
		if Vector2(d.x, d.z).length() < TAKE + 0.6 and d.normalized().dot(dir) > best:
			best = d.normalized().dot(dir)
			near = i
	if near < 0:
		for k in cannons.size():
			if int(cannons[k]["who"]) == 0 and me.global_position.distance_to((cannons[k]["frame"] as Transform3D) * Vector3(0.9, -1.2, 0)) < 1.9:
				near_cannon = k


func _process(delta: float) -> void:
	if world == null:
		return
	var me = world.local_player()
	if me != null and not world.test_mode and world.mouse_captured() and world.can_move():
		if Input.is_action_just_pressed("interact") and me.vehicle == null:
			if near >= 0:
				take(pegs[near]["kind"])
			elif near_cannon >= 0 and inside < 0:
				world.request_gun(["in", near_cannon])
		if Input.is_action_just_pressed("gun") and inside < 0:
			hold("" if mine != "" else last if belt.has(last) else "")
		if inside < 0:
			for i in mini(belt.size(), 9):
				if Input.is_physical_key_pressed(KEY_1 + i) and mine != belt[i]:
					hold(belt[i])
	_show_held(delta)
	for i in range(_rings.size() - 1, -1, -1):
		var r: Array = _rings[i]
		r[1] = float(r[1]) + delta
		var m: MeshInstance3D = r[0]
		var t: float = r[1]
		if t > 0.5:
			m.queue_free()
			_rings.remove_at(i)
			continue
		m.visible = t > 0.0
		if t > 0.0:
			var d: Vector3 = r[3]
			var far := GAPE * float(r[4]) * t / 0.5
			m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(1, 1.2, 1) * (0.3 + far * 0.42)), (r[2] as Vector3) + d * (0.5 + far))
			m.transparency = clampf(t / 0.5, 0.0, 0.95)
	for h in hauls:
		if h["who"] != null and is_instance_valid(h["who"]):
			_plump(h["who"], smoothstep(0.0, 0.5, FULL - float(h["t"])) * (1.0 + 0.05 * sin(_clock * 9.0)))
		elif is_instance_valid(h["bag"]) and is_instance_valid(h["on"]):
			var k: float = smoothstep(0.0, 0.6, FULL - float(h["t"])) * float(h["size"])
			(h["bag"] as Node3D).scale = Vector3.ONE * maxf(k, 0.01)
			(h["bag"] as Node3D).global_position = Art.shown(h["on"]).origin + Vector3(0.1 * sin(_clock * 1.3), 1.0 + 0.75 * k + (0.9 if float(h["size"]) > 2.0 else 0.0), 0.1 * cos(_clock * 1.1))


## The gun in everybody's hands, and the string of their plunger.
func _show_held(_delta: float) -> void:
	for id in world.players:
		var p = world.players[id]
		if not is_instance_valid(p):
			continue
		var kind := holds(id)
		var e = _held.get(id)
		if e != null and (e[0] != kind or not is_instance_valid(e[1])):
			if is_instance_valid(e[1]):
				(e[1] as Node).queue_free()
			_held.erase(id)
			e = null
		if kind != "" and e == null:
			e = [kind, _piece(kind, 90.0)]
			_held[id] = e
		if e != null:
			var m: MeshInstance3D = e[1]
			m.visible = not p.stunned and not p.model.still and inside < 0 and not (p.is_local and world.opening != null)
			if m.visible:
				m.transform = gun_xf(p)
		var plump := 0.0
		if full.has(id):
			plump = smoothstep(0.0, 0.5, FULL - float(full[id])) * (1.0 + 0.05 * sin(_clock * 9.0))
		if plump > 0.0 or p.has_meta("plump"):
			_plump(p.model, plump)
			if p.own != null:
				_plump(p.own, plump)
			if plump > 0.0:
				p.set_meta("plump", true)
			else:
				p.remove_meta("plump")
	for id in _strings.keys():
		if not ropes.has(id):
			(_strings[id] as Node).queue_free()
			_strings.erase(id)
	for id in ropes:
		var p = world.players.get(id)
		if p == null:
			continue
		if not _strings.has(id):
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.025, 0.025, 1.0)
			m.mesh = b
			m.material_override = Art.flat(Color("#CDB48A"), 0.9)
			add_child(m)
			_strings[id] = m
		var from := gun_xf(p) * Vector3(0, 0.05, -0.5) if holds(id) != "" else Art.shown(p).origin + Vector3(0, 1.2, 0)
		var to := _hook(ropes[id])
		var d := to - from
		if d.length() > 0.05:
			(_strings[id] as Node3D).global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, d.length())), (from + to) * 0.5)


var _strings := {}
