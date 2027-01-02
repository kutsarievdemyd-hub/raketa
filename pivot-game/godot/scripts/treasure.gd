## X MARKS THE SPOT. Somebody has been burying things on every island: two red planks across each other and, mostly, a
## board that says there's nothing there. Whoever stands on it and holds E digs (two of them dig twice as fast), and up
## it comes: a chest now and then - and otherwise what people bury, which is everything else. It's a thing like any
## other from then on: it can be carried, loaded, dropped and sold (picks.gd).
## What's been dug up is in the host's book (Career.data["dug"]); once all of it has been, somebody buries it all again.
## The models: tools/make_treasure.py.
extends Node

const Arch = preload("res://scripts/arch.gd")
const Career = preload("res://scripts/career.gd")
const Fx = preload("res://scripts/fx.gd")
const Isle = preload("res://scripts/isle.gd")
const Meadow = preload("res://scripts/meadow.gd")
const Picks = preload("res://scripts/picks.gd")

## [what it's buried in, x, z, the board beside it, what's in there, kg, what's said about it]
const SPOTS := [
	["sand", -64.0, -168.0, "tr_sign_a", "treasure_chest", 60.0, "An actual chest. On the first try. It's all downhill from here."],
	["sand", 344.0, -336.0, "tr_sign_b", "piano", 210.0, "A grand piano. Somebody really didn't want to carry it."],
	["sand", 550.0, 424.0, "", "trophy", 6.0, "The club's lost trophy. Lost on purpose, going by the score on it."],
	["sand", 581.0, 232.0, "tr_sign_e", "couch", 60.0, "A couch. So that's where the toll goes."],
	["dirt", 648.0, -50.0, "tr_sign_c", "atm", 120.0, "A cash machine. We won't ask if you don't."],
	["dirt", -1100.0, 64.0, "tr_sign_f", "old_boot", 1.0, "One left boot. Its owner's still about here somewhere, going in circles."],
	["dirt", -1340.0, 52.0, "tr_sign_a", "dino", 250.0, "A dinosaur. To be fair, it was here first."],
	["dirt", -917.0, -227.0, "tr_sign_d", "crt_tv", 24.0, "Deep behind the couch: a telly. They all end up there."],
	["sand", -344.0, -947.0, "tr_sign_b", "treasure_chest", 60.0, "A chest! The hotel says it's all inclusive, so it's probably yours."],
	["sand", -560.0, -850.0, "", "flamingo", 3.0, "A flamingo. It was only resting."],
	["snow", 960.0, -630.0, "tr_sign_c", "drinks_fridge", 110.0, "Somebody buried a fridge. In the snow. To keep it cold."],
	["snow", 880.0, -950.0, "tr_sign_d", "treasure_chest", 60.0, "A chest at the very top. Now it only has to get down."],
	["dirt", 1066.0, 750.0, "tr_sign_f", "exhibit", 60.0, "It belongs in a museum. The museum says it belongs to the highest bidder."],
	["dirt", 937.0, 946.0, "tr_sign_e", "bbq", 40.0, "A barbecue. On a volcano. Somebody likes it well done."],
	["sand", 600.0, 818.0, "tr_sign_a", "suitcase", 14.0, "A suitcase. Lost luggage - they've looked everywhere but here."],
	["sand", -28.0, 1092.0, "tr_sign_d", "treasure_chest", 60.0, "The Uninsured's other chest. The captain did mention there were two."],
	["dirt", -209.0, 910.0, "", "stool", 5.0, "A stool. Five thousand years old, or from the bar next door."],
	["sand", -470.0, 474.0, "tr_sign_f", "anchor", 90.0, "An anchor, forty metres from the sea. Somebody parked badly."],
	["sand", -532.0, 616.0, "tr_sign_b", "toilet", 30.0, "A toilet. X marks the pot."],
	["dirt", 334.0, 728.0, "tr_sign_a", "lamp", 6.0, "A floor lamp, buried next to a lighthouse. Professional jealousy."],
	["dirt", 704.0, 586.0, "tr_sign_d", "extinguisher", 8.0, "A fire extinguisher, on a volcano. Somebody started planning ahead and then gave up."],
	["sand", -112.0, -522.0, "", "globe", 8.0, "The World. It's a small one after all."],
	["snow", 556.0, -678.0, "tr_sign_b", "treadmill", 90.0, "A treadmill. Its owner swore they'd never set eyes on it again."],
	["sand", 90.0, -832.0, "tr_sign_c", "treasure_chest", 60.0, "A chest, at the far end of the island. Whoever buried it did not have a van."],
]
const STROKES := 7                      # with the shovel
const PACE := 0.45                      # s between two of them
const ALL_OF_IT := 1500                 # $, for the last one
const SOIL := {"sand": Color(0.86, 0.75, 0.55), "dirt": Color(0.42, 0.31, 0.22), "snow": Color(0.94, 0.97, 1.0)}

var world: Node = null
var near := -1                          # the one you're standing on
var done: Array = []                    # how many strokes each has had (STROKES: it's up)
var _at: Array = []                     # Transform3D, on the ground
var _x: Array = []
var _holes: Array = []
var _next := 0.0
var _wait := 0.0
var _last := {}                         # host: mover -> when it last had a go
var _told := false


static func build(c: Dictionary) -> void:
	if not Arch.has("tr_x_sand"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1720
	var me := (load("res://scripts/treasure.gd") as GDScript).new() as Node
	me.name = "Treasure"
	(c["root"] as Node).add_child(me)
	c["treasure"] = me
	for e: Array in SPOTS:
		me._bury(c, e, rng.randf() * TAU, rng.randf() * TAU)


func _bury(c: Dictionary, e: Array, yaw: float, side: float) -> void:
	var p := Vector3(e[1], Isle.height(e[1], e[2]), e[2])
	var a := Isle.height(p.x + 1.2, p.z) - Isle.height(p.x - 1.2, p.z)
	var b := Isle.height(p.x, p.z + 1.2) - Isle.height(p.x, p.z - 1.2)
	var up := Vector3(-a, 2.4, -b).normalized()
	var x := Vector3(cos(yaw), 0, sin(yaw)).slide(up).normalized()
	_at.append(Transform3D(Basis(x, up, x.cross(up)), p))
	done.append(0)
	_x.append(_piece("tr_x_" + String(e[0]), _at[-1], 160.0))
	_holes.append(null)
	if String(e[3]) != "":
		var d := Vector3(cos(side), 0, sin(side))
		var q := p + d * 2.0
		q.y = Isle.height(q.x, q.z)
		Arch.put(c, e[3], q, atan2(d.x, d.z))
	c["no_grass"].append(Rect2(p.x - 1.6, p.z - 1.6, 3.2, 3.2))
	Meadow.lay(p, 0.4, PackedFloat32Array([-1.35, -0.8, 1.35, 0.8, -0.8, -1.35, 0.8, 1.35]))


func _piece(name: String, xf: Transform3D, reach: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Arch.book(name).whole
	m.transform = xf
	m.visibility_range_end = reach
	m.set_meta("smash", -1)
	m.set_meta("keep", true)
	m.set_meta("own_range", true)
	add_child(m)
	return m


func _ready() -> void:
	Career._load()


## Where there's still something (for the map).
func left() -> Array:
	var out: Array = []
	for i in done.size():
		if done[i] < STROKES:
			out.append(_at[i].origin)
	return out


func how_far() -> float:
	return float(done[near]) / STROKES if near >= 0 else 0.0


# ------------------------------------------------------------------ digging

## Host: mover `id` has put the shovel in at spot `k`.
func asked(id: int, k: int) -> void:
	var p = world.players.get(id)
	if p == null or k < 0 or k >= done.size() or done[k] >= STROKES or p.vehicle != null:
		return
	if (p as Node3D).global_position.distance_to(_at[k].origin) > 3.5 or world.time - float(_last.get(id, -9.0)) < PACE * 0.45:
		return
	_last[id] = world.time
	if done[k] + 1 >= STROKES and not _up_it_comes(k):
		return
	world._event_all("spade", [k, done[k] + 1, id, []])


## Host: is there something to be had? Then it's on its way.
func _up_it_comes(k: int) -> bool:
	var e: Array = SPOTS[k]
	var xf: Transform3D = _at[k]
	var a := randf() * TAU
	var out := Transform3D(Basis(Vector3.UP, a), xf.origin + Vector3(0, 0.9, 0))
	var slot: int = world.picks.fished(e[4], e[5], out, Vector3(cos(a) * 1.7, 5.0, sin(a) * 1.7), Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)))
	return slot >= 0


## Everybody: spot `k` has had `n` strokes now, the last by `id` (k < 0: these are the ones that have been dug up).
func told(k: int, n: int, id: int, list: Array) -> void:
	if k < 0:
		for i in done.size():
			_state(i, STROKES if i in list else 0)
		return
	var p: Vector3 = _at[k].origin
	var soil: Color = SOIL[SPOTS[k][0]]
	_state(k, n)
	Fx.dust(world.level_root, p + Vector3(0, 0.25, 0), 0.7 if n < STROKES else 2.4, soil)
	Fx.balls(world.level_root, p + Vector3(0, 0.3, 0), [soil, soil.darkened(0.2)], 7 if n < STROKES else 26, 0.05, 3.0)
	world.sfx.play_at("thud", p, -7.0, randf_range(1.25, 1.5))
	if n < STROKES:
		return
	world.sfx.play_at("splash" if SPOTS[k][0] == "snow" else "crunch", p, -4.0, 0.8)
	var me = world.local_player()
	var how_many := done.count(STROKES)
	if me != null and (id == me.peer_id or me.global_position.distance_to(p) < 40.0):
		world.sfx.play("win", -8.0, 1.25)
		world.voice.note("%s (Dug up: %d of %d)" % [SPOTS[k][6], how_many, SPOTS.size()], 7.0)
		if how_many == SPOTS.size():
			Career.earn(ALL_OF_IT)
			world.voice.note("That was the last one. The Archipelago Association of Pirates sends $%d and asks you to stop." % ALL_OF_IT, 8.0)
	if world.multiplayer.is_server():
		_write()
	elif not world.test_mode:
		Career.save()


func _write() -> void:
	var list: Array = []
	for i in done.size():
		if done[i] >= STROKES:
			list.append(i)
	Career.data["dug"] = [] if list.size() == done.size() else list
	if not world.test_mode:
		Career.save()


func _state(k: int, n: int) -> void:
	done[k] = n
	var x: MeshInstance3D = _x[k]
	x.visible = n < STROKES
	# (it gives a little every time)
	x.transform = _at[k] * Transform3D(Basis(Vector3(sin(n * 2.0), 0, cos(n * 2.0)), 0.035 * n) * Basis(Vector3.UP, 0.05 * n), Vector3(0, 0.012 * n, 0))
	if n >= STROKES and _holes[k] == null:
		_holes[k] = _piece("tr_hole_" + String(SPOTS[k][0]), _at[k], 160.0)
	if _holes[k] != null:
		_holes[k].visible = n >= STROKES


## For somebody who's only just come.
func tidings() -> Array:
	var list: Array = []
	for i in done.size():
		if done[i] >= STROKES:
			list.append(i)
	return [-1, 0, 0, list]


func _physics_process(delta: float) -> void:
	if world == null:
		return
	if not _told:
		_told = true
		if world.multiplayer.is_server() and not world.test_mode:
			var list: Array = []
			for i in Career.data.get("dug", []):
				list.append(int(i))
			told(-1, 0, 0, list)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.2
		_look_round()
	_next -= delta
	var me = world.local_player()
	if near >= 0 and me != null and _next <= 0.0 and not world.test_mode and Input.is_action_pressed("interact"):
		_next = PACE / (1.0 + me._good("arms"))
		world.request_spade(near)


func _look_round() -> void:
	near = -1
	var me = world.local_player()
	if me == null or me.vehicle != null or not world.is_playing():
		return
	for i in done.size():
		if done[i] < STROKES and me.global_position.distance_to(_at[i].origin) < 1.9:
			near = i
			return
