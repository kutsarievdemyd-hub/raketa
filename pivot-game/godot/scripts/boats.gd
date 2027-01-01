## What's tied up at the quays for whoever fancies it: speedboats, bathtubs with an outboard, pedal swans and the couch
## on a raft (tools/make_boats.py). Tied up they're one thing that stays put and bobs a little; in free roam somebody
## gets in (world.gd: steal_candidate), and from then on it's a boat.gd. One that's been run into a rock comes apart: that's
## this one again, fetched to where it happened and smashed like anything else in town (smash.gd).
extends Node

const Arch = preload("res://scripts/arch.gd")
const Boat = preload("res://scripts/boat.gd")
const Fx = preload("res://scripts/fx.gd")
const Smash = preload("res://scripts/smash.gd")
const Sites = preload("res://scripts/sites.gd")
const Sea = preload("res://scripts/sea.gd")
const Meadow = preload("res://scripts/meadow.gd")

const SEA := -1.2
const NEAR := 130.0                # m: further off nobody sees one bob
## [which, x, z, which way the bow points (rad)]
## The jetties they lie at that are there for nothing else (tools/make_boats.py, bt_jetty: 44 m out from the beach):
## [its foot on the sand, which way it runs out (rad), what's tied up, stern to the jetty: [which, side, how far out]]
const JETTIES := [
	[Vector3(57.0, -0.2, -196.0), 0.0, [["bt_swan", -1, 21.0], ["bt_tub", 1, 20.5], ["bt_swan", 1, 25.0], ["bt_raft", -1, 26.5], ["bt_speed", 1, 31.0]]],
	[Vector3(-57.0, 0.05, -777.0), -PI / 2, [["bt_swan", 1, 19.5], ["bt_tub", 1, 23.0], ["bt_swan", 1, 26.5], ["bt_speed", 1, 31.0]]],
	[Vector3(600.0, -0.1, 672.0), PI / 2, [["bt_speed", 1, 31.0], ["bt_raft", -1, 27.0], ["bt_tub", 1, 25.0]]],
	[Vector3(702.0, -0.2, -480.0), PI, [["bt_tub", 1, 22.5], ["bt_raft", -1, 25.0], ["bt_speed", 1, 30.5]]],
	[Vector3(-200.0, 0.1, -466.0), PI, [["bt_speed", 1, 31.0], ["bt_tub", -1, 26.0], ["bt_swan", -1, 30.0]]],
]
## ...and what they can jump off, out where there's room: [where it floats, which way up (rad)]
const RAMPS := [
	[Vector3(60.0, SEA, -285.0), PI / 2],
	[Vector3(-60.0, SEA, -420.0), PI / 2],
	[Vector3(540.0, SEA, 620.0), 0.0],
	[Vector3(-120.0, SEA, 470.0), PI / 2],
]
## The rest lie at quays that are there anyway.
const MOORED := [
	["bt_speed", 381.7, 64.5, 0.0],
	["bt_swan", 390.7, 146.1, PI],
	["bt_raft", 381.7, 146.6, PI],
	["bt_speed", 561.1, 166.9, 0.0],
	["bt_tub", 552.0, 175.6, PI],
	["bt_speed", -46.4, 764.0, -PI / 2],
	["bt_tub", -48.2, 735.1, -PI / 2],
]
const JETTY_W := 1.35
enum {TIED, OUT, GONE}

static var _list: Array = []

var world: Node = null
var _all: Array = []               # {"kind", "xf", "stand", "idx", "body", "state", "t"}


static func build(c: Dictionary) -> void:
	if not Arch.has("bt_tub"):
		return
	var me := (load("res://scripts/boats.gd") as GDScript).new() as Node
	me.name = "Boats"
	(c["root"] as Node).add_child(me)
	c["boats"] = me
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for j: Array in JETTIES:
		var way := Transform3D(Basis(Vector3.UP, float(j[1])), j[0])
		var it := Arch.put(c, "bt_jetty", j[0], j[1], {"far": 420.0})
		Sites.fill(c, it["spots"], j[0], 110.0, rng)
		Meadow.lay(way.origin, float(j[1]), PackedFloat32Array([-1.6, -3.0, 1.6, 1.4]))
	for r: Array in RAMPS:
		var up := Arch.put(c, "bt_ramp", r[0], r[1], {"far": 420.0, "fixed": true})
		for body in (up["root"] as Node).find_children("Ramp*", "StaticBody3D", true, false):
			var wet := PhysicsMaterial.new()
			wet.friction = 0.03
			(body as StaticBody3D).physics_material_override = wet
	for i in list().size():
		var e: Array = list()[i]
		var from := Smash.items.size()
		var p := Vector3(e[1], SEA, e[2])
		var it := Arch.put(c, e[0], p, e[3], {"far": 320.0})
		var st: Arch.Stand = it["stand"]
		Sea.keep_out(st.whole, e[0])
		(Smash.items[from]["cols"][0] as Node).set_meta("afloat", true)     # (nobody's put back onto it out of the sea)
		me._all.append({"kind": e[0], "xf": Transform3D(Basis(Vector3.UP, float(e[3])), p), "stand": st, "idx": from,
			"body": (Smash.items[from]["cols"] as Array)[0], "state": TIED, "t": 1.7 * i})


## All that are tied up anywhere: [which, x, z, which way its bow points].
static func list() -> Array:
	if not _list.is_empty():
		return _list
	for j: Array in JETTIES:
		var xf := Transform3D(Basis(Vector3.UP, float(j[1])), j[0])
		for b: Array in j[2]:
			var p := xf * Vector3(float(b[1]) * (JETTY_W + 0.55 + float(Boat.KINDS[b[0]]["l"]) * 0.5), 0, -float(b[2]))
			_list.append([b[0], p.x, p.z, float(j[1]) - float(b[1]) * PI / 2])
	_list.append_array(MOORED)
	return _list


## The nearest one that's tied up within `best` metres of whoever stands at `pos`: [its number, how far] ([-1, best]: none).
func near(pos: Vector3, best: float) -> Array:
	var out := [-1, best]
	for i in _all.size():
		var e: Dictionary = _all[i]
		var xf: Transform3D = e["xf"]
		if e["state"] != TIED or Smash.items[e["idx"]]["broken"] or xf.origin.distance_squared_to(pos) > 60.0:
			continue
		var d := Boat.reach(xf, Boat.KINDS[e["kind"]], pos)
		if d < float(out[1]):
			out = [i, d]
	return out


func kind_of(no: int) -> String:
	return _all[no]["kind"]


func at(no: int) -> Transform3D:
	return _all[no]["xf"]


func size() -> int:
	return _all.size()


## Everybody: number `no` has been taken.
func taken(no: int) -> void:
	_there(no, false)
	_all[no]["state"] = OUT


## ...and nobody wants it any more: it's back where it was.
func back(no: int) -> void:
	if _all[no]["state"] == OUT:
		_there(no, true)
		_all[no]["state"] = TIED


func _there(no: int, on: bool) -> void:
	var e: Dictionary = _all[no]
	var st: Arch.Stand = e["stand"]
	for m: Node3D in [st.whole, st.fine, st.shade]:
		if m != null and is_instance_valid(m):
			m.visible = on
	for l in st.root.get_children():
		if l is Light3D:
			(l as Light3D).visible = on and Arch._night
	Smash.items[e["idx"]]["broken"] = not on
	if is_instance_valid(e["body"]):
		(e["body"] as CollisionObject3D).collision_layer = 1 if on else 0
		(e["body"] as CollisionObject3D).collision_mask = 1 if on else 0


## Host: that was too much for boat `v` (a jolt of `dv`, `dvec` in all, at `where`). Whoever's in it goes swimming.
func break_up(v, dvec: Vector3, where: Vector3, dv: float) -> void:
	var vi: int = world.vehicles.find(v)
	if vi < 0 or v.burnt:
		return
	v.burnt = true
	var on: Vector3 = v.linear_velocity
	for k in v.seats.size():
		var id: int = v.seats[k]
		if id <= 0:
			continue
		world._event_all("seat", [id, -1, vi])
		world._event_to(id, "teleport", [v.global_transform * (v.seat_spots[k] as Vector3) + Vector3(0, 0.6, 0), world.players[id].yaw if world.players.has(id) else 0.0])
		world._event_to(id, "bonk", [on * 0.8 - dvec * 0.25 + Vector3(0, 6.0, 0), 1.6])
	var xf: Transform3D = v.global_transform
	var hit := where if where != Vector3.INF else xf.origin
	world.stats["crashes"] = int(world.stats.get("crashes", 0)) + 1
	world._event_all("boat_gone", [vi, int(v.no), xf, on])
	world.forget_taken(vi)
	world.on_splash(xf.origin + Vector3(0, 0.8, 0), 2.2)
	if v.spec.has("petrol") and dv > float(v.spec["tough"]) * 0.9:
		world.boom.set_off("", hit + Vector3(0, 0.5, 0), 0.75)
	world.dispatch("boat_down", 6.0, true)


## Everybody: number `no` has come to its end at `xf`, going `vel`.
func gone(no: int, xf: Transform3D, vel: Vector3) -> void:
	var e: Dictionary = _all[no]
	if e["state"] == GONE:
		return
	e["state"] = GONE
	var it: Dictionary = Smash.items[e["idx"]]
	var st: Arch.Stand = e["stand"]
	st.root.global_transform = xf
	it["broken"] = false
	it["xf"] = xf
	(it["bits"][0] as Dictionary)["xf"] = xf
	var wb: AABB = xf * (it["slim"] as AABB)
	it["wb"] = wb
	it["y0"] = wb.position.y
	it["y1"] = wb.end.y
	it["pos"] = Vector3(wb.get_center().x, wb.position.y, wb.get_center().z)
	Smash.smash(world, e["idx"], vel)
	world.sfx.play_at("crash", xf.origin, 4.0, 1.1)
	world.sfx.play_at("splash", xf.origin, 2.0, 0.8)


func _process(_delta: float) -> void:
	if world == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	for e: Dictionary in _all:
		var p: Vector3 = (e["xf"] as Transform3D).origin
		if e["state"] != TIED or p.distance_squared_to(eye) > NEAR * NEAR:
			continue
		var t: float = world.time + float(e["t"])
		var up := 0.05 * sin(t * 1.25) + 0.03 * sin(t * 2.1 + 1.0) - 0.02
		var b := Basis.from_euler(Vector3(0.022 * sin(t * 1.4 + 0.6), 0.0, 0.045 * sin(t * 1.05)))
		var st: Arch.Stand = e["stand"]
		var xf := Transform3D(b, Vector3(0, up, 0))
		st.whole.transform = xf
		if st.fine != null:
			st.fine.transform = xf
		if st.shade != null:
			st.shade.transform = xf
