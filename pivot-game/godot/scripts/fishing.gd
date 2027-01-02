## BARNACLE ROW, Clamshell Cove's fishing village: a pier off the end of the quay with huts on stilts (the models:
## tools/make_cove.py), boats, pots and nets - and rods for everybody at the end of it. Hold the button and let go: the
## line flies out. Wait. When the float goes under, strike; then wind it in, and let go whenever it pulls, or the line
## snaps. What bites here isn't always a fish: over the years a lot has fallen off a lot of ferries. It lands on the pier
## as a thing like any other (picks.gd): carry it off, put it on somebody's sofa, or sell it on the scales by the gate.
##
## The fight is between the mover and the sea: their own game works it out. The host sees to it that a rod's only in one
## pair of hands and lets what's been caught come out of the water; everybody sees the rod, the line and the float.
extends Node

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Career = preload("res://scripts/career.gd")
const Fx = preload("res://scripts/fx.gd")
const Picks = preload("res://scripts/picks.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Scales = preload("res://scripts/scales.gd")
const Sites = preload("res://scripts/sites.gd")
const Skills = preload("res://scripts/skills.gd")
const UI = preload("res://scripts/ui.gd")

const SEA_Y := -1.2
const PIER := Vector3(-51.5, 0.15, 770.2)    # where it starts, off the quay; it runs north (-z)
const BIT := 9.6                             # m: one length of it, one hut
const LENGTHS := 6
const LONG := 2.6                            # m: a rod
const BEADS := 9                             # pieces a line's drawn in
const PULL := 11.0                           # m/s2: how fast what comes out of the water comes down
const ROOM := 1.7                            # m: that near a rod it's yours

## What bites: what, kg, how often, how it pulls (0..1), what one says about it.
const CATCH := [
	["cod", 5.0, 20.0, 0.15, "A cod. An actual cod. Nobody's going to believe this."],
	["cod", 9.0, 8.0, 0.35, "It's a cod, and it's livid."],
	["swordfish", 48.0, 5.0, 0.9, "A SWORDFISH! Mind your eyes. Mind everybody's eyes."],
	["old_boot", 1.2, 13.0, 0.05, "A boot. Size 46. The left one."],
	["lobster_pot", 9.0, 8.0, 0.15, "A lobster pot. Nobody home."],
	["anchor", 70.0, 5.0, 0.8, "An anchor. Some ship's about to find out."],
	["suitcase", 12.0, 7.0, 0.2, "A suitcase. It's still ticking."],
	["toilet", 26.0, 7.0, 0.4, "A toilet. That's a long way to flush."],
	["shopping_cart", 18.0, 8.0, 0.35, "A shopping trolley. So THAT's where they go."],
	["cone", 3.0, 7.0, 0.05, "A traffic cone. Of course it is."],
	["teddy", 1.5, 5.0, 0.05, "A teddy. He's seen things."],
	["armchair", 32.0, 6.0, 0.5, "An armchair. Somebody's shape is still in it."],
	["bathtub", 60.0, 4.0, 0.7, "A bathtub. Full, technically."],
	["washing_machine", 55.0, 4.0, 0.65, "A washing machine. One sock in it."],
	["crt_tv", 14.0, 5.0, 0.25, "A telly. Nothing's on."],
	["mannequin", 9.0, 5.0, 0.2, "THAT'S A... no. It's a mannequin. It's fine. I'm fine."],
	["guitar", 3.0, 4.0, 0.1, "A guitar. Down there it was a bass."],
	["flamingo", 1.5, 4.0, 0.05, "A flamingo. Wrong island."],
	["wet_floor", 3.0, 5.0, 0.05, "A wet floor sign. Can't argue with that."],
	["aquarium", 30.0, 3.0, 0.4, "An aquarium, with a fish in it. That counts."],
	["bust", 22.0, 3.0, 0.3, "Somebody important. They've looked better."],
	["grandfather_clock", 38.0, 2.0, 0.5, "A grandfather clock. It's high tide, apparently."],
	["atm", 120.0, 1.2, 1.0, "A cash machine! Somebody's withdrawal went wrong."],
	["piano", 230.0, 1.5, 1.0, "A PIANO. Somebody gave up halfway across."],
	["treasure_chest", 85.0, 1.5, 0.9, "TREASURE! Not a word to the tax man."],
]
const SORRY := {
	"late": ["Too late. It ate the worm and left a review.", "Gone. It'll tell its friends.", "Missed it. It was THIS big."],
	"early": ["Nothing. It was only thinking about it.", "Too soon. Let the float go under first.", "Just a worm. A disappointed one."],
	"snap": ["SNAP. There goes the line, the hook and a bit of pride.", "SNAP. Let go when it pulls. That's all it wants.", "SNAP. That was the one that got away."],
	"slack": ["It's spat it out. Keep winding.", "It got bored and left."],
}

var world: Node = null
var rods: Array = []              # {"at", "dir", "home", "mesh", "who", "what", "to", "from", "since", "float", "line", "far", "strain", "hit"}
var scales = null
var mine := -1                    # the rod in the local mover's hands
var near := -1                    # the one that could be
var st := ""                      # what they're doing with it: swing, asked, fly, wait, bite, reel
var lift := 0.0                   # s: how long they've been lifting it
var strain := 0.0                 # 0..1: 1 and the line's gone
var far := 0.0                    # m of line out
var running := false              # it's pulling
var hooked := -1                  # what's on it
var sure := -1                    # (for tests: that bites next)
var _t := 0.0
var _bite_at := 0.0
var _nibble := 0.0
var _run_t := 0.0
var _slack := 0.0
var _told := 0.0
var _was_down := false
var _done := -9.0
var _board: Array = []            # the record, on both sides of the board
var _best := 0.0
var _air: Array = []              # host: what's on its way out of the water
var _rng := RandomNumberGenerator.new()


static func build(c: Dictionary) -> void:
	if not Arch.has("fv_end"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 8123
	var me := (load("res://scripts/fishing.gd") as GDScript).new() as Node
	me.name = "Fishing"
	(c["root"] as Node).add_child(me)
	c["fishing"] = me
	me._row(c, rng)


static func _put(c: Dictionary, name: String, p: Vector3, yaw: float, rng: RandomNumberGenerator, reach := 30.0) -> Dictionary:
	var it := Arch.put(c, name, p, yaw)
	Sites.fill(c, it["spots"], p, reach, rng)
	return it


func _row(c: Dictionary, rng: RandomNumberGenerator) -> void:
	_put(c, "fv_gate", PIER, 0.0, rng)
	var west := PIER.x - 1.7 - 1.7            # (a hut's porch reaches 1.7 m towards the pier)
	for i in LENGTHS:
		var z := PIER.z - BIT * i
		_put(c, "fv_pier", Vector3(PIER.x, PIER.y, z), 0.0, rng)
		var at := Vector3(west, PIER.y, z - BIT * 0.5)
		if i == 0:
			var stall := _put(c, "fv_buyer", at, -PI / 2, rng)
			var s: Dictionary = stall["spots"]
			scales = Scales.new()
			scales.name = "Scales"
			scales.which = 1
			scales.says = "quay"
			add_child(scales)
			scales.set_up(s["buyer"][0], s["plate"][0], s["dial"][0])
			Airport._who(c, Airport._crowd(c, at, 30.0), "ped_farmer", s["buyer"][0][0], s["buyer"][0][1], "cross", rng)
		else:
			var hut := _put(c, "fv_hut_" + "abcde"[i - 1], at, -PI / 2, rng)
			if hut["spots"].has("smoke"):
				Fx.vent(c["root"], hut["spots"]["smoke"][0][0])
	var end := _put(c, "fv_end", Vector3(PIER.x, PIER.y, PIER.z - BIT * LENGTHS), 0.0, rng)
	for r: Array in end["spots"]["rod"]:
		_rod(r[0], r[1])
	for r: Array in end["spots"]["record"]:
		_board.append(_label(r))
	# who's tied up where: the big ones along the pier, the small ones where there's room
	for b: Array in [["fv_boat_c", 4.35, 15.0, 0.0], ["fv_boat_a", 4.5, 28.6, PI], ["fv_boat_b", 4.2, 42.0, 0.0], ["fv_skiff_a", 3.4, 51.4, 0.1], ["fv_skiff_b", -12.9, 52.6, 0.06], ["fv_skiff_c", -12.7, 33.4, 3.06]]:
		Arch.put(c, b[0], Vector3(PIER.x + b[1], SEA_Y, PIER.z - b[2]), b[3])
	# between the huts, and on the quay
	for b: Array in [["fv_pots", 1.05, 9.7, -PI / 2], ["fv_catch", 1.1, 21.4, -PI / 2], ["fv_pots", 1.05, 33.2, -PI / 2], ["fv_catch", 1.1, 40.8, -PI / 2 + 0.1]]:
		Arch.put(c, b[0], Vector3(PIER.x + b[1], PIER.y, PIER.z - b[2]), b[3])
	for b: Array in [["fv_nets", 8.0, -4.6, 0.12], ["fv_nets", 13.6, -5.4, -0.1], ["fv_pots", 4.4, -3.0, 0.3], ["fv_catch", -4.3, -2.6, 0.4]]:
		Arch.put(c, b[0], Vector3(PIER.x + b[1], 0.0, PIER.z - b[2]), b[3])
	for t: Array in [["lobster_pot", 0.9, 7.0, 0.4, 9.0], ["lobster_pot", -1.2, 24.2, 1.7, 9.0], ["anchor", 1.0, 36.0, 0.5, 70.0], ["old_boot", -1.0, 45.6, 2.2, 1.2], ["cod", 4.4, 60.2, 1.1, 5.0], ["suitcase", -1.1, 53.0, 0.4, 12.0],
			["cone", 1.2, 1.4, 0.0, 3.0], ["lobster_pot", -5.6, 64.6, 0.9, 9.0], ["stool", 4.9, 64.2, 0.0, 4.0]]:
		Precinct._put(c, t[0], Vector3(PIER.x + t[1], PIER.y + 0.02, PIER.z - t[2]), t[3], t[4])
	var crowd: Dictionary = Airport._crowd(c, PIER + Vector3(0, 0, -30), 60.0)
	for w: Array in [["ped_fisher", 0.95, 11.6, "work", -PI / 2], ["ped_tourist", 0.8, 19.0, "film", -PI / 2], ["ped_grandpa", 0.7, 30.6, "behind", -PI / 2 - 0.3], ["ped_student", -0.9, 38.8, "phone", 1.2], ["ped_parent", 0.2, 46.8, "point", -0.4],
			["ped_kid", 0.9, 47.4, "cheer", -0.6], ["ped_worker", 0.9, 25.4, "clipboard", 0.5]]:
		Airport._who(c, crowd, w[0], Vector3(PIER.x + w[1], PIER.y, PIER.z - w[2]), w[4], w[3], rng)
	Airport._who(c, crowd, "ped_lady", Vector3(PIER.x + 6.0, 0.0, PIER.z + 3.4), 0.2, "akimbo", rng)
	Airport._who(c, crowd, "ped_granny", Vector3(PIER.x - 2.9, 0.0, PIER.z + 3.0), -0.4, "bag", rng)


## A rod in its holder on the rail; where whoever wants it has to stand, and which way the sea is.
func _rod(at: Vector3, yaw: float) -> void:
	var dir := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	var home := Transform3D(Basis.looking_at(dir * 0.55 + Vector3(0, 0.84, 0)), at + dir * 0.76 + Vector3(0, 0.86, 0))
	var m := _piece("fv_rod", 70.0)
	m.transform = home
	var f := _piece("fv_float", 120.0)
	f.visible = false
	var line := MultiMeshInstance3D.new()
	line.multimesh = MultiMesh.new()
	line.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE
	line.multimesh.mesh = bit
	line.multimesh.instance_count = BEADS
	line.material_override = Art.flat(Color("#F2F5F4"), 0.6)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.custom_aabb = AABB(Vector3(-40, -8, -40), Vector3(80, 24, 80))
	line.position = at
	line.visible = false
	line.set_meta("keep", true)
	line.set_meta("smash", -1)
	add_child(line)
	rods.append({"at": at, "dir": dir, "home": home, "mesh": m, "who": 0, "what": "", "to": at, "from": at, "since": -99.0, "float": f, "line": line, "far": 0.0, "strain": 0.0, "hit": -9.0})


func _piece(name: String, reach: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Arch.book(name).whole
	m.visibility_range_end = reach
	m.set_meta("smash", -1)
	m.set_meta("keep", true)
	m.set_meta("own_range", true)
	add_child(m)
	return m


func _label(at: Array) -> Label3D:
	var l := Label3D.new()
	l.font = UI.bold()
	l.font_size = 72
	l.pixel_size = 0.0042
	l.outline_size = 0
	l.modulate = Color("#F4F1E6")
	l.position = at[0]
	l.rotation.y = float(at[1]) + PI
	l.visibility_range_end = 60.0
	l.set_meta("keep", true)
	l.set_meta("own_range", true)
	add_child(l)
	return l


func _write(kind: String, kg: float) -> void:
	_best = kg
	for l: Label3D in _board:
		l.text = "NOTHING YET\n(IT WAS THIS BIG)" if kind == "" else "%s\n%s KG" % [Picks.title(kind).to_upper(), str(snappedf(kg, 0.1)).trim_suffix(".0")]
		l.font_size = 72 if l.text.length() < 30 else 52


func _ready() -> void:
	_rng.randomize()
	Career._load()
	var was: Array = Career.data.get("catch", ["", 0.0])
	_write(String(was[0]), float(was[1]))


# ------------------------------------------------------------------ the local mover

## Which rod could `me` take from where they are? (-1: none)
func _at(me) -> int:
	if me == null or me.vehicle != null or me.stunned or me.seat >= 0:
		return -1
	for k in rods.size():
		var r: Dictionary = rods[k]
		var to: Vector3 = r["at"] - me.global_position
		if absf(to.y) < 1.2 and Vector2(to.x, to.z).length() < ROOM and int(r["who"]) == 0:
			var look: Vector3 = -me.camera.global_basis.z
			if Vector2(look.x, look.z).normalized().dot(Vector2(r["dir"].x, r["dir"].z)) > 0.35:
				return k
	return -1


## The local mover has the button down, and nothing in their hands (player.gd asks). Is it for us?
func grab() -> bool:
	if mine >= 0:
		return true
	if near < 0 or world.time - _done < 0.7:
		return near >= 0
	mine = near
	st = "swing"
	lift = 0.0
	_was_down = true
	return true


## How far back the rod is, while they're lifting it: 0..1, up and down.
func power() -> float:
	return 1.0 - absf(fmod(lift / 0.9, 2.0) - 1.0)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	if world.multiplayer.is_server():
		_mind()
		_fly(delta)
	if scales != null and scales.world == null:
		scales.world = world
	var me = world.local_player()
	if me == null:
		return
	if mine >= 0:
		near = -1
		_fish(me, delta)
	else:
		near = _at(me) if me.grab_item < 0 else -1


func _fish(me, delta: float) -> void:
	var r: Dictionary = rods[mine]
	var down: bool = me.holding_throw()
	var press := down and not _was_down
	_was_down = down
	var off := Vector2(me.global_position.x - r["at"].x, me.global_position.z - r["at"].z).length()
	if me.vehicle != null or me.stunned or me.grab_item >= 0 or off > 2.6:
		_over("left")
		return
	_t += delta
	match st:
		"swing":
			if down:
				lift += delta
				return
			var look: Vector3 = -me.camera.global_basis.z
			var a: float = clampf(Vector2(r["dir"].x, r["dir"].z).angle_to(Vector2(look.x, look.z)), -0.85, 0.85)
			var d: Vector3 = (r["dir"] as Vector3).rotated(Vector3.UP, -a)
			var to: Vector3 = r["at"] + d * (6.0 + 15.0 * power())
			to.y = SEA_Y
			_go("asked")
			world.sfx.play("whoosh", -4.0, 0.9)
			world.request_fish(mine, "cast", to)
		"asked":
			if _t > 1.2:                  # (somebody was quicker)
				mine = -1
		"fly":
			if _t > 0.85:
				_go("wait")
				_bite_at = _rng.randf_range(3.2, 9.5) * (1.0 - 0.3 * me._good("hands")) if sure < 0 else 1.0
				_nibble = _rng.randf_range(1.2, 2.6)
		"wait":
			if press and _t > 0.25:
				_over("early")
			elif _t >= _bite_at:
				hooked = sure if sure >= 0 else _any()
				_go("bite")
				world.request_fish(mine, "bite", 0.0)
			elif _t >= _nibble:
				_nibble = _t + _rng.randf_range(1.1, 3.0)
				r["hit"] = world.time          # (it's only looking)
		"bite":
			if press:
				far = (r["to"] as Vector3).distance_to(r["at"])
				strain = 0.25
				running = false
				_run_t = 0.8
				_slack = 0.0
				_go("reel")
				me.shake = maxf(me.shake, 0.14)
				world.request_fish(mine, "hook", 0.0)
			elif _t > 1.5 + 0.5 * me._good("hands"):
				_over("late")
		"reel":
			_reel(me, r, down, delta)


## The fight. Wind when it's quiet, let go when it pulls.
func _reel(me, _r: Dictionary, down: bool, delta: float) -> void:
	var pull: float = CATCH[hooked][3] * clampf(1.15 - _t / 45.0, 0.45, 1.0)      # (it tires, too)
	_run_t -= delta
	if _run_t <= 0.0:
		running = not running
		_run_t = _rng.randf_range(0.5, 0.7 + 0.9 * pull) if running else _rng.randf_range(1.0, 2.8 - 1.2 * pull)
		if running:
			me.shake = maxf(me.shake, 0.06 + 0.1 * pull)
	if down:
		_slack = 0.0
		if running:
			strain += (0.75 + 1.25 * pull) * delta
			far += (0.4 + 1.2 * pull) * delta
		else:
			strain += (0.04 + 0.22 * pull) * delta
			far -= (5.2 - 2.9 * pull) * (1.0 + 0.5 * me._good("arms")) * delta
		me.shake = maxf(me.shake, 0.03 + 0.05 * strain)
	else:
		_slack += delta
		strain -= (0.5 if running else 1.1) * delta
		far += ((0.6 + 1.7 * pull) if running else 0.25 * pull) * delta
	strain = clampf(strain, 0.0, 1.0)
	if strain >= 1.0:
		_over("snap")
	elif _slack > 4.5 or far > 36.0:
		_over("slack")
	elif far < 2.9:
		if world.learning:
			Skills.did("arms", 4.0 + float(CATCH[hooked][1]) * 0.25)
			Skills.did("hands", 4.0)
		world.request_fish(mine, "catch", hooked)
		_go("landed")
		_done = world.time
		mine = -1
	else:
		_told -= delta
		if _told <= 0.0:
			_told = 0.3
			world.request_fish(mine, "pull", [far, strain])


func _go(what: String) -> void:
	st = what
	_t = 0.0


## It's over, and nothing's come of it.
func _over(why: String) -> void:
	world.request_fish(mine, "lost", why)
	if SORRY.has(why):
		var l: Array = SORRY[why]
		world.voice.note(l[_rng.randi() % l.size()], 3.5)
	mine = -1
	st = ""
	_done = world.time


func _any() -> int:
	var all := 0.0
	for e: Array in CATCH:
		all += e[2]
	var at := _rng.randf() * all
	for i in CATCH.size():
		at -= CATCH[i][2]
		if at <= 0.0:
			return i
	return 0


# ------------------------------------------------------------------ the host

## Mover `id` does something with rod `k`: is that so?
func asked(k: int, id: int, what: String, arg) -> void:
	if k < 0 or k >= rods.size() or not world.players.has(id):
		return
	var r: Dictionary = rods[k]
	if what == "cast":
		if int(r["who"]) != 0 and int(r["who"]) != id or not arg is Vector3 or not (arg as Vector3).is_finite() or (arg as Vector3).distance_to(r["at"]) > 40.0 \
				or world.players[id].global_position.distance_to(r["at"]) > 4.0:
			return
	elif int(r["who"]) != id or not what in ["bite", "hook", "pull", "lost", "catch"]:
		return
	if what == "pull" and not (arg is Array and arg.size() == 2):
		return
	if what == "catch":
		if not arg is int or arg < 0 or arg >= CATCH.size() or world.time - float(r["since"]) < 1.8:
			return
	world._event_all("fish", [k, id, what, arg])
	if what == "catch":
		_out_it_comes(r, CATCH[arg])


## Out of the water, over the rail, and down behind whoever caught it.
func _out_it_comes(r: Dictionary, e: Array) -> void:
	var dir: Vector3 = r["dir"]
	var side := dir.cross(Vector3.UP)
	var from: Vector3 = r["at"] + dir * 3.4
	from.y = SEA_Y + 0.5
	var slot: int = world.picks.fished(e[0], e[1], Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), from), Vector3.ZERO, side * _rng.randf_range(1.5, 3.5))
	if slot < 0:
		return
	var it = world.items[slot]
	from = it.global_position
	var to: Vector3 = r["at"] - dir * _rng.randf_range(2.0, 2.8) + side * _rng.randf_range(-0.7, 0.7) + Vector3(0, 1.1, 0)
	var up := sqrt(2.0 * PULL * (r["at"].y + 3.7 - from.y))
	_air.append({"it": it, "t": 0.0, "from": from, "up": up, "to": to, "long": up / PULL + sqrt(2.0 * (r["at"].y + 3.7 - to.y) / PULL), "layer": it.collision_layer, "mask": it.collision_mask})
	it.collision_layer = 0
	it.collision_mask = 0
	it.spawn = Transform3D(Basis(), to)          # (should it ever go back in, it's back here)


## What's in the air goes just where it was meant to, whatever's in the way: only the last metre is up to the physics.
func _fly(delta: float) -> void:
	for k in range(_air.size() - 1, -1, -1):
		var a: Dictionary = _air[k]
		var it = a["it"]
		if not is_instance_valid(it) or it.sold:
			_air.remove_at(k)
			continue
		a["t"] += delta
		var t: float = a["t"]
		var way: Vector3 = (a["to"] - a["from"]) / float(a["long"])
		if t >= float(a["long"]):
			it.collision_layer = a["layer"]
			it.collision_mask = a["mask"]
			it.linear_velocity = Vector3(way.x * 0.4, -3.0, way.z * 0.4)
			_air.remove_at(k)
			continue
		var p: Vector3 = a["from"] + way * t
		p.y = a["from"].y + float(a["up"]) * t - 0.5 * PULL * t * t
		it.sleeping = false
		it.linear_velocity = (p - it.global_position) / delta


## Whoever's left the game has let go of their rod.
func _mind() -> void:
	for k in rods.size():
		var id := int(rods[k]["who"])
		if id != 0 and (not world.players.has(id) or world.time - float(rods[k]["since"]) > 240.0):
			world._event_all("fish", [k, id, "lost", "left"])


# ------------------------------------------------------------------ everybody

func told(k: int, id: int, what: String, arg) -> void:
	if k < 0 or k >= rods.size():
		return
	var r: Dictionary = rods[k]
	var me: bool = id == world.multiplayer.get_unique_id()
	match what:
		"cast":
			r["who"] = id
			r["to"] = arg
			r["since"] = world.time
			r["what"] = "cast"
			r["far"] = 0.0
			r["strain"] = 0.0
			r["hit"] = -9.0
			if me:
				if mine == k:
					_go("fly")
			else:
				world.sfx.play_at("whoosh", r["at"], -6.0, 0.9)
			get_tree().create_timer(0.75).timeout.connect(func() -> void:
				if is_instance_valid(world) and world.level_root != null:
					Fx.splash(world.level_root, arg, 0.25)
					world.sfx.play_at("splash", arg, -14.0, 1.7))
		"bite":
			r["what"] = "bite"
			r["hit"] = world.time
			Fx.splash(world.level_root, r["to"], 0.35)
			world.sfx.play_at("splash", r["to"], -8.0, 1.3)
			if me:
				world.sfx.play("glug", -2.0, 1.2)
		"hook":
			r["what"] = "reel"
			r["far"] = (r["to"] as Vector3).distance_to(r["at"])
			world.sfx.play_at("rattle", r["at"], -10.0, 1.7)
		"pull":
			r["far"] = clampf(float(arg[0]), 0.0, 40.0)
			r["strain"] = clampf(float(arg[1]), 0.0, 1.0)
			if me:
				world.sfx.play("rattle", -20.0, 1.5 + 0.9 * strain)
		"lost":
			r["who"] = 0
			r["what"] = ""
			if String(arg) == "snap":
				world.sfx.play_at("whoosh", r["at"], 0.0, 1.8)
				world.sfx.play_at("splash", _bob(r), -10.0, 1.2)
		"catch":
			var e: Array = CATCH[clampi(int(arg), 0, CATCH.size() - 1)]
			r["who"] = 0
			r["what"] = ""
			var wet: Vector3 = r["at"] + r["dir"] * 3.4
			wet.y = SEA_Y
			Fx.splash(world.level_root, wet, clampf(0.6 + float(e[1]) / 60.0, 0.6, 2.2))
			world.sfx.play_at("splash", wet, 0.0, clampf(1.2 - float(e[1]) / 300.0, 0.6, 1.2))
			if me or _nears(r["at"], 16.0):
				world.voice.note(e[4], 5.0)
			var ppl = world.anchors.get("people")
			if ppl != null and ppl.has_method("applaud") and float(e[1]) > 20.0:
				ppl.applaud(r["at"], 16.0, 4.0)
			if float(e[1]) > _best:
				_write(e[0], float(e[1]))
				if me:
					world.sfx.play("bell", -4.0, 1.2)
			if me:
				Career._load()
				var was: Array = Career.data.get("catch", ["", 0.0])
				if float(e[1]) > float(was[1]):
					Career.data["catch"] = [e[0], float(e[1])]
					if not world.test_mode:
						Career.save()


func _nears(p: Vector3, reach: float) -> bool:
	var me = world.local_player()
	return me != null and me.global_position.distance_to(p) < reach


## Has mover `id` got a rod in their hands? Its number, or -1.
func holds(id: int) -> int:
	if mine >= 0 and world != null and id == world.multiplayer.get_unique_id():
		return mine
	for k in rods.size():
		if int(rods[k]["who"]) == id:
			return k
	return -1


## Where the rod is that `p` has got hold of: its handle at the origin, its tip at -z.
func rod_xf(p, k: int) -> Transform3D:
	var r: Dictionary = rods[k]
	var here := Art.shown(p)
	var up := 0.42
	var shiver := 0.0
	if p.is_local and mine == k:
		match st:
			"swing", "asked":
				up = lerpf(0.5, 2.1, power())
			"fly":
				up = lerpf(1.5, 0.12, smoothstep(0.0, 0.22, _t)) if _t < 0.22 else lerpf(0.12, 0.42, smoothstep(0.3, 0.85, _t))
			"bite":
				up = 0.24
			"reel":
				up = lerpf(0.55, 0.95, 1.0 - strain) - (0.18 if running else 0.0)
				shiver = 0.03 * strain + (0.03 if running else 0.0)
	else:
		var t: float = world.time - float(r["since"])
		up = lerpf(1.6, 0.42, smoothstep(0.0, 0.3, t)) if r["what"] == "cast" else 0.24 if r["what"] == "bite" else lerpf(0.55, 0.95, 1.0 - float(r["strain"]))
		shiver = 0.05 * float(r["strain"])
	var face := Transform3D(Basis(Vector3.UP, p.yaw if p.is_local else p._face_yaw), here.origin + Vector3(0, p.EYE, 0))
	var a: float = world.time * 31.0
	return face * Transform3D(Basis(Vector3.UP, shiver * sin(a)) * Basis(Vector3.RIGHT, up + shiver * cos(a * 1.3)), Vector3(0.13, -0.40, -0.40))


## Where the float is.
func _bob(r: Dictionary) -> Vector3:
	var to: Vector3 = r["to"]
	var t: float = world.time - float(r["since"])
	match r["what"]:
		"cast":
			var tip: Vector3 = r["at"] + r["dir"] * 1.8 + Vector3(0, 2.0, 0)
			if t < 0.75:
				var k := t / 0.75
				return tip.lerp(to, k) + Vector3(0, 3.2 * 4.0 * k * (1.0 - k) * 0.5, 0)
			var nib: float = world.time - float(r["hit"])
			return to + Vector3(0, 0.05 + 0.03 * sin(world.time * 2.1) - (0.10 * absf(sin(nib * 14.0)) if nib < 0.45 else 0.0), 0)
		"bite":
			return to + Vector3(0.05 * sin(world.time * 17.0), -0.22 + 0.10 * sin(world.time * 13.0), 0)
		"reel":
			var way: Vector3 = to - r["at"]
			way.y = 0.0
			var p: Vector3 = r["at"] + way.normalized() * maxf(float(r["shown"]) if r.has("shown") else float(r["far"]), 2.0)
			return Vector3(p.x + 0.12 * sin(world.time * 9.0), SEA_Y - 0.06 + 0.07 * sin(world.time * 11.0), p.z + 0.12 * cos(world.time * 7.0))
	return to


func _process(delta: float) -> void:
	if world == null:
		return
	for k in rods.size():
		var r: Dictionary = rods[k]
		var m: MeshInstance3D = r["mesh"]
		var id := int(r["who"])
		if id == 0 and mine == k:
			id = world.multiplayer.get_unique_id()
		var p = world.players.get(id) if id != 0 else null
		if p == null or not is_instance_valid(p):
			if r["line"].visible or m.transform != r["home"]:
				m.transform = r["home"]
				r["line"].visible = false
				r["float"].visible = false
			continue
		var xf := rod_xf(p, k)
		m.transform = xf
		var out: bool = r["what"] != ""
		r["line"].visible = out
		r["float"].visible = out
		if not out:
			continue
		var want := far if p.is_local and mine == k and st == "reel" else float(r["far"])
		r["shown"] = lerpf(float(r.get("shown", want)), want, minf(1.0, delta * 9.0)) if r["what"] == "reel" else (r["to"] as Vector3).distance_to(r["at"])
		var bob := _bob(r)
		r["float"].position = bob
		r["float"].scale = Vector3.ONE * _seen(bob)
		r["float"].rotation = Vector3(0.12 * sin(world.time * 1.7), 0, 0.12 * cos(world.time * 1.3)) if r["what"] != "reel" else Vector3(0.7 * sin(world.time * 9.0), 0, 0.7 * cos(world.time * 7.0))
		var tight: float = strain if p.is_local and mine == k and st == "reel" else float(r["strain"])
		_draw(r["line"], xf * Vector3(0, 0, -LONG), bob + Vector3(0, 0.16, 0), 0.0 if r["what"] in ["reel", "bite"] and tight > 0.15 else 0.9)


## How much bigger the float's drawn, so that one still sees it nod twenty metres out.
func _seen(p: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	return clampf(cam.global_position.distance_to(p) * 0.13, 1.0, 2.6) if cam != null else 1.0


## The line, hanging by `sag` m, as thick as one can still see it.
func _draw(line: MultiMeshInstance3D, a: Vector3, b: Vector3, sag: float) -> void:
	var cam := line.get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else a
	var o := line.global_position
	var last := a
	for i in BEADS:
		var t := float(i + 1) / BEADS
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t) * minf(1.0, a.distance_to(b) / 14.0), 0)
		var d := p - last
		var long := maxf(d.length(), 0.001)
		var w := clampf(eye.distance_to((p + last) * 0.5) * 0.0019, 0.003, 0.05)
		var z := d / long
		var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).cross(z).normalized()
		line.multimesh.set_instance_transform(i, Transform3D(Basis(x * w, z.cross(x) * w, z * long), (p + last) * 0.5 - o))
		last = p
