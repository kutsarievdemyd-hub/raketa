## THE ALL-EXCLUSIVE, Palm Isle's resort (everything's extra): from the town's last street a boardwalk runs over the sand to
## the reception (nobody's there; there's a bell), under the bamboo gate and out over the lagoon, where the bungalows stand
## on their stilts - one of them not quite as high as it did - and the bar at the end keeps its water under the fridge.
## On the beach: the war of the towels, a sand castle that's for sale, the tortoise derby by the station, and a bouncy
## castle for three children or one piano. The models: tools/make_resort.py.
##
## What bounces: every peer looks after its own mover and its own loose things, the host after the cargo. The tortoises
## run by the clock, so everybody sees the same race without a word about it being sent.
extends Node

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
const Folk = preload("res://scripts/folk.gd")
const Precinct = preload("res://scripts/precinct.gd")
const Sites = preload("res://scripts/sites.gd")
const Smash = preload("res://scripts/smash.gd")

const BOARDS := 0.25                         # m: how high the jetty's boards lie
const JETTY := Vector2(-52.3, -800.0)        # where they start; they run east
const BELL := Vector3(-90.4, 0.0, -809.8)
const BOUNCY := Vector3(-67.0, 0.0, -752.0)
const TOP := 0.64                            # m: how high its floor is
const DERBY := Vector3(-62.0, 0.0, -706.0)
const LAP := 210.0                           # s: from one race to the next
const NAMES := ["EXPRESS DELIVERY", "SAME DAY (NOT TODAY)", "HANDLE WITH CARE", "LOST IN TRANSIT"]
const RINGS := ["", "", "Reception: the bell works.", "", "Reception: it's still a nice bell.", "", "", "Reception: somebody's coming. (Not to you.)", "", "", "", "Reception: that'll be $5 for the bell.", "", "", "Reception: back in 5 minutes."]

var world: Node = null
var bounce := Transform3D()                  # the bouncy castle's own frame
var derby := Transform3D()
var rung := 0                                # how often that bell's been rung
var near_bell := false
var floor_no := -1                           # its floor, in the book of what breaks
var _fell := 0.0
var _zone: Area3D
var _kids: Array = []
var _runs: Array = []
var _race := -1
var _plan: Array = []
var _told := -1
var _wait := 0.0
var _near := INF
var _boing := -9.0


static func build(c: Dictionary) -> void:
	if not Arch.has("rs_bar"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7117
	var me := (load("res://scripts/resort.gd") as GDScript).new() as Node
	me.name = "Resort"
	(c["root"] as Node).add_child(me)
	c["resort"] = me
	_way_in(c, rng)
	_water(c, rng)
	_beach(c, rng)
	me._bouncy(c, rng)
	me._derby(c, rng)
	_runway(c, rng)


## A model on the ground (or, with `y`, at that height), and who and what belongs to it.
static func _put(c: Dictionary, name: String, x: float, z: float, yaw: float, rng: RandomNumberGenerator, y := INF, reach := 26.0) -> Dictionary:
	var p := Vector3(x, Sites.ground(x, z) if y == INF else y, z)
	var it := Arch.put(c, name, p, yaw)
	Sites.fill(c, it["spots"], p, reach, rng)
	return it


static func _way_in(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var boards: Material = Art.surface("planks", 2.6, Color(1.0, 0.88, 0.70))
	Sites.strip(c, Sites.at(-132.5, -800.0), Sites.at(-55.0, -800.0), 2.2, boards)
	Sites.strip(c, Sites.at(-90.0, -802.0), Sites.at(-90.0, -806.6), 1.6, boards)
	Sites.strip(c, Sites.at(-67.0, -797.9), Sites.at(-67.0, -716.0), 1.1, boards)
	for r: Rect2 in [Rect2(-133.0, -802.4, 79.0, 4.8), Rect2(-96.0, -814.5, 12.0, 12.4), Rect2(-68.3, -798.0, 2.6, 83.0)]:
		c["no_grass"].append(r)
	_put(c, "rs_desk", -90.0, -810.0, PI, rng)
	_put(c, "rs_rules", -76.0, -804.6, PI / 2, rng)
	for i in 7:
		Arch.put(c, "rs_torch", Sites.at(-126.0 + i * 9.5, -802.9 if i % 2 == 0 else -797.1), rng.randf() * TAU)
	Sites._car(c, "golf_cart", "#F2EEE4", -100.6, -807.2, 0.1)
	Sites._car(c, "golf_cart", "#2AA79B", -103.4, -807.0, -0.06)
	Precinct._put(c, "luggage_cart", Sites.at(-83.0, -803.6, 0.03), 0.6, 30.0)
	Precinct._put(c, "suitcase", Sites.at(-83.0, -802.8, 0.05), 1.9, 9.0)


## The jetty, and what's at its end and beside it.
static func _water(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var e := -PI / 2                         # (out to sea)
	var z := JETTY.y
	var x := JETTY.x
	_put(c, "rs_arch", x, z, e, rng, BOARDS)
	var north := ["rs_villa_a", "rs_villa_b", "rs_villa_c"]
	var south := ["rs_villa_d", "rs_villa_e", ""]
	for i in 3:
		_put(c, "rs_walk", x, z, e, rng, BOARDS)
		x += 12.0
		_put(c, "rs_cross", x, z, e, rng, BOARDS)
		var mid := x + 1.8
		x += 3.6
		_put(c, "rs_side", mid, z - 1.3, 0.0, rng, BOARDS)
		_put(c, north[i], mid, z - 1.3 - 6.0 - 2.6, PI, rng, BOARDS)
		if south[i] != "":
			_put(c, "rs_side", mid, z + 1.3, PI, rng, BOARDS)
			_put(c, south[i], mid, z + 1.3 + 6.0 + 2.6, 0.0, rng, BOARDS)
	_put(c, "rs_walk", x, z, e, rng, BOARDS)
	x += 12.0
	var bar := Vector3(x + 6.0, BOARDS, z)
	_put(c, "rs_bar", bar.x, bar.z, PI / 2, rng, BOARDS)
	# what floats about: nobody's quite sure whose it is
	for f: Array in [["rs_flamingo", 3.5, 9.0, 0.5], ["rs_flamingo", -46.0, 22.5, -2.2], ["rs_donut", 9.4, 10.8, 0.0], ["rs_donut", -13.0, 5.4, 1.0], ["rs_donut", 14.0, -11.0, 2.0], ["rs_flamingo", 27.0, -13.0, 2.6], ["rs_donut", -24.0, -27.0, 0.4]]:
		Arch.put(c, f[0], Vector3(bar.x + f[1] - 12.0, -1.2, z + f[2]), f[3])
	var crowd: Dictionary = Airport._crowd(c, bar, 40.0)
	Airport._who(c, crowd, "ped_beach", Vector3(bar.x - 25.0, -1.2 + 0.16, z + 5.4), 0.8, "slouch", rng, 0.18)
	Airport._who(c, crowd, "ped_business", Vector3(bar.x - 8.5, -1.2 + 0.42, z + 9.1), 0.5 + PI, "phone2", rng, 0.18)
	# somebody's fishing where the third bungalow would have had its neighbour
	Airport._who(c, crowd, "ped_fisher", Vector3(bar.x - 19.2, BOARDS, z + 0.95), PI, "stand", rng)
	# the islet across
	_put(c, "rs_help", 43.0, -861.0, 0.0, rng, 1.36, 20.0)


## North and south of the gate: towels as far as one can reserve.
static func _beach(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var e := -PI / 2
	var crowd: Dictionary = Airport._crowd(c, Sites.at(-58.0, -800.0), 60.0)
	for r: Array in [[-54.4, -820.5, 0], [-55.4, -834.0, 1], [-54.4, -780.0, 2], [-54.4, -766.5, 3]]:
		var p := Sites.at(r[0], r[1], -0.02)
		Arch.put(c, "rs_beds", p, e)
		# one in each row is really in use (and which one is a matter of nerve)
		var k: int = [3, 0, 2, 3][r[2]]
		var kind: String = ["ped_grandpa", "ped_tourist", "ped_lady", "ped_business"][r[2]]
		var on := p + Basis(Vector3.UP, e) * Vector3(-4.4 + k * 2.2, 0, 0.12)
		Airport._who(c, crowd, kind, on, e, ["sleep", "slouch", "sleep", "phone"][r[2]], rng, 0.40)
	# whoever came at six
	for w: Array in [["ped_granny", -53.6, -814.0, "akimbo", -0.4], ["ped_grandpa", -53.4, -812.9, "fist", 0.3], ["ped_parent", -55.9, -773.4, "cross", 0.2], ["ped_beach", -52.6, -774.6, "point", -2.6], ["ped_steward", -57.4, -827.2, "clipboard", -1.2], ["ped_waiter", -59.4, -786.4, "tray", -1.4],
			["ped_tourist", -55.0, -790.0, "film", -1.6], ["ped_jogger", -57.4, -741.0, "drill", -1.6], ["ped_woolly", -55.4, -842.0, "scared", -1.5], ["ped_lady", -54.6, -829.5, "phone", -1.9]]:
		Airport._who(c, crowd, w[0], Sites.at(w[1], w[2]), w[4], w[3], rng)
	# too late for a bed: the sofa was the next best thing
	for t: Array in [["couch", -56.0, -791.4, PI / 2, 40.0], ["coffee_table", -54.9, -791.4, PI / 2, 12.0], ["drinks_fridge", -57.0, -793.6, PI / 2, 40.0], ["flamingo", -53.6, -789.0, 0.7, 3.0], ["suitcase", -60.6, -814.6, 0.5, 9.0], ["knitting_basket", -54.0, -775.6, 0.0, 3.0],
			["cone", -55.2, -825.2, 0.0, 3.0], ["cone", -55.2, -829.4, 0.0, 3.0], ["bench", -62.6, -745.0, PI / 2, 24.0], ["bench", -70.4, -795.6, 0.0, 24.0], ["trash_can", -70.4, -806.4, 0.0, 9.0], ["trash_can", -63.6, -790.4, 0.0, 9.0], ["bicycle", -72.0, -805.6, 0.2, 12.0], ["ac_unit", -53.2, -812.0, 1.2, 30.0], ["piano", -63.4, -759.4, 1.1, 120.0]]:
		Precinct._put(c, t[0], Sites.at(t[1], t[2], 0.02), t[3], t[4])
	Airport._who(c, crowd, "ped_office", Sites.at(-56.0, -791.4), -PI / 2, "slouch", rng, 0.46)
	for h: Array in [[-70.0, -777.0, 0.3, "ped_steward"], [-71.0, -826.0, -0.4, "ped_chef"], [-71.6, -770.6, 1.2, ""]]:
		var q := Sites.at(h[0], h[1])
		Arch.put(c, "rs_hammock", q, h[2])
		if h[3] != "":
			Airport._who(c, crowd, h[3], q + Basis(Vector3.UP, h[2]) * Vector3(-0.1, 0.0, 0.0), h[2] + PI / 2, "sleep", rng, 0.47)
	_put(c, "rs_castle", -67.0, -852.0, e, rng)


## A bouncy castle bounces: whoever's on it, and whatever.
func _bouncy(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var base := Smash.items.size()
	var p := Sites.at(BOUNCY.x, BOUNCY.z)
	bounce = Transform3D(Basis(Vector3.UP, -PI / 2), p)
	_put(c, "rs_bounce", p.x, p.z, -PI / 2, rng, p.y)
	floor_no = (load("res://scripts/lift.gd") as GDScript)._named(base, "Floor")
	_zone = Area3D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = 1 | 16
	_zone.monitorable = false
	_zone.monitoring = false
	var sh := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.0, 0.16, 6.6)
	sh.shape = box
	_zone.add_child(sh)
	_zone.transform = bounce * Transform3D(Basis(), Vector3(0, TOP + 0.08, -0.2))
	_zone.body_entered.connect(_landed)
	add_child(_zone)


func _derby(c: Dictionary, rng: RandomNumberGenerator) -> void:
	derby = Transform3D(Basis(Vector3.UP, PI / 2), Sites.at(DERBY.x, DERBY.z))
	_put(c, "rs_derby", DERBY.x, DERBY.z, PI / 2, rng)
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = Arch.book("rs_tortoise").whole
		mi.set_meta("smash", -1)
		mi.set_meta("keep", true)
		mi.visibility_range_end = 70.0
		add_child(mi)
		_runs.append(mi)


## Where the planes come in, right over their heads: that's what they're here for.
static func _runway(c: Dictionary, rng: RandomNumberGenerator) -> void:
	_put(c, "rs_low", -345.0, -937.0, 0.0, rng)
	var crowd: Dictionary = Airport._crowd(c, Sites.at(-330.0, -944.0), 30.0)
	for w: Array in [["ped_tourist", -334.0, -945.0, "film", 0.2], ["ped_beach", -327.0, -946.4, "cheer", -0.2], ["ped_punk", -324.4, -944.6, "wave", 0.1], ["ped_grandpa", -338.6, -943.2, "reach", 0.3], ["ped_lady", -319.0, -945.8, "scared", -0.3], ["ped_parent", -341.8, -946.6, "akimbo", 0.0]]:
		Airport._who(c, crowd, w[0], Sites.at(w[1], w[2]), w[4], w[3], rng)
	for t: Array in [["flamingo", -329.8, -947.4, 0.4, 3.0], ["cafe_chair", -331.4, -943.0, PI, 5.0], ["suitcase", -340.4, -945.4, 0.8, 9.0]]:
		Precinct._put(c, t[0], Sites.at(t[1], t[2], 0.02), t[3], t[4])


# ------------------------------------------------------------------ while it runs

func _ready() -> void:
	process_physics_priority = 20         # (after the movers have taken their step)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var me = world.local_player()
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_look_round(me)
	if me == null or _near > 60.0:
		return
	_mover(me)
	if near_bell and Input.is_action_just_pressed("interact") and not world.test_mode:
		world.request_bell()


func _look_round(me) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = eye.global_position if eye != null else me.global_position if me != null else Vector3.INF
	_near = bounce.origin.distance_to(from)
	if me != null:
		_near = minf(_near, bounce.origin.distance_to(me.global_position))
	var by := _near
	if multiplayer.is_server():
		for p in world.players.values():
			by = minf(by, bounce.origin.distance_to((p as Node3D).global_position))
	if _zone != null and _zone.monitoring != (by < 60.0):
		_zone.monitoring = by < 60.0
	near_bell = me != null and me.vehicle == null and Vector2(me.global_position.x - BELL.x, me.global_position.z - BELL.z).length() < 1.9
	# three children, as it says on the sign
	var there := _near < 75.0 and whole()
	if there and _kids.is_empty():
		for i in 3:
			var f: Node3D = Folk.make(["ped_kid", "ped_girl", "ped_kid"][i], 311 + i * 17)
			f.no_shadow()
			f.act(["whee", "cheer", "whee"][i])
			add_child(f)
			_kids.append(f)
	elif not there and not _kids.is_empty():
		for f in _kids:
			f.queue_free()
		_kids.clear()


func whole() -> bool:
	return floor_no < 0 or floor_no >= Smash.items.size() or not Smash.items[floor_no]["broken"]


## Is that on the bouncy castle (or just above it)? Nothing that lands there comes to harm.
func soft(at: Vector3) -> bool:
	if absf(at.x - bounce.origin.x) > 5.0 or absf(at.z - bounce.origin.z) > 5.0:
		return false
	var p := bounce.affine_inverse() * at
	return absf(p.x) < 3.9 and p.z > -3.9 and p.z < 3.5 and p.y > 0.3 and p.y < 3.4 and whole()


func _mover(me) -> void:
	var p: Vector3 = bounce.affine_inverse() * (me.global_position as Vector3)
	if me.vehicle != null or absf(p.x) > 6.0 or absf(p.z) > 6.0:
		_fell = 0.0
		return
	if not me.is_on_floor():
		_fell = maxf(_fell, -me.velocity.y)
		return
	if absf(p.x) < 3.5 and p.z > -3.55 and p.z < 3.1 and p.y > TOP - 0.15 and p.y < TOP + 0.35 and not me.stunned and whole():
		me.velocity.y = clampf(_fell * 0.98 + 0.9, 3.6, 8.8)
		_noise(me.global_position, me.velocity.y)
	_fell = 0.0


func _noise(at: Vector3, fast: float) -> void:
	if world.time - _boing < 0.12:
		return
	_boing = world.time
	world.sfx.play_at("boing", at, -12.0 + fast, clampf(1.35 - fast * 0.06, 0.7, 1.2))


## Something's come down on it: up it goes again. Something heavy, and it's everybody else who does.
func _landed(b: Node3D) -> void:
	if not b is RigidBody3D or not whole() or world == null:
		return
	var r := b as RigidBody3D
	var cargo: bool = b.get("item_id") != null
	var fast := -r.linear_velocity.y
	var mine := multiplayer.is_server() or not cargo
	if mine and fast > 0.7 and not r.freeze:
		r.linear_velocity.y = minf(fast * 0.78 + 0.8, 7.0)
		r.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 1.4
		_noise(r.global_position, 2.0 + fast)
	if r.mass >= 45.0 and (fast > 1.5 or not mine):
		var me = world.local_player()
		if me != null and me.vehicle == null and soft(me.global_position) and me.global_position.y < bounce.origin.y + TOP + 1.3:
			me.velocity.y = 8.8
			_fell = 0.0
		for o in _zone.get_overlapping_bodies():
			if o is RigidBody3D and o != r and not o.freeze and o.mass < r.mass and (multiplayer.is_server() or o.get("item_id") == null):
				(o as RigidBody3D).linear_velocity.y = clampf(5.0 * sqrt(r.mass / maxf(o.mass, 4.0)) * 0.5, 2.0, 8.0)


## Every peer: somebody's rung it.
func rang(n: int) -> void:
	rung = n
	world.sfx.play_at("bell", Vector3(BELL.x, 1.9, BELL.z), -8.0, 1.5)
	var me = world.local_player()
	if n < RINGS.size() and RINGS[n] != "" and me != null and me.global_position.distance_to(BELL) < 25.0:
		world.voice.note(RINGS[n], 3.5)


func _process(delta: float) -> void:
	if world == null:
		return
	var t: float = world.time
	for i in _kids.size():
		if is_instance_valid(_kids[i]):
			var w := 1.05 + 0.13 * i
			var h := fposmod(t / w + i * 0.37, 1.0)
			var at := Vector3([-1.9, 0.2, 2.0][i] + 0.35 * sin(t * 0.31 + i), TOP + 0.04 + 4.0 * h * (1.0 - h) * (0.75 + 0.2 * i), [-1.8, 0.9, -1.4][i] + 0.3 * cos(t * 0.27 + i * 2.0))
			(_kids[i] as Node3D).global_transform = bounce * Transform3D(Basis(Vector3.UP, t * (0.5 - 0.35 * i) + i * 2.0), at)
	_racing(t, delta)


# ------------------------------------------------------------------ the derby

## How race number `k` goes: for each its time, and when it stops for a rest.
static func plan(k: int) -> Array:
	var out := []
	for i in 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(k * 31 + i * 7 + 5)
		out.append({"time": rng.randf_range(112.0, 158.0), "nap": rng.randf_range(0.25, 0.75), "long": rng.randf_range(8.0, 26.0), "turn": rng.randf_range(0.35, 0.7)})
	return out


## Where runner `i` is, `t` seconds after the start: how far (0 to 1), and whether it's walking, or facing back.
static func place(i: int, e: Dictionary, t: float) -> Vector3:
	if t <= 0.0:
		return Vector3(0, 0, 0)
	var on: float = e["time"] - e["long"]                # (s it's really walking)
	var t1: float = e["nap"] * on
	var walked := t if t < t1 else t1 if t < t1 + float(e["long"]) else t - float(e["long"])
	var goes := 0.0 if t >= t1 and t < t1 + float(e["long"]) or walked >= on else 1.0
	var u := clampf(walked / on, 0.0, 1.0)
	if i == 3:
		# (that one has always gone home again)
		var k: float = e["turn"]
		return Vector3(u, goes, 0.0) if u < k else Vector3(maxf(0.0, 2.0 * k - u), goes if 2.0 * k > u else 0.0, 1.0)
	return Vector3(u, goes, 0.0)


static func winner(p: Array) -> int:
	var w := 0
	for i in 3:
		if p[i]["time"] < p[w]["time"]:
			w = i
	return w


func _racing(t: float, _delta: float) -> void:
	if _runs.is_empty():
		return
	var eye := get_viewport().get_camera_3d()
	var far := eye.global_position.distance_to(derby.origin) if eye != null else INF
	var me = world.local_player()
	if me != null:
		far = minf(far, derby.origin.distance_to(me.global_position))
	if far > 80.0:
		return
	var k := floori(t / LAP)
	var s := t - k * LAP - 18.0
	if k != _race:
		_race = k
		_plan = plan(k)
	var first := winner(_plan)
	for i in 4:
		var q := place(i, _plan[i], s)
		var at := Vector3(-5.35 + 10.9 * q.x, 0.02, -(-1.5 + 1.0 * i))
		var yaw := -PI / 2 if q.z < 0.5 else PI / 2          # (its nose is at -z; the finish at +x)
		var roll := 0.06 * sin(t * 5.0 + i) * q.y
		if i == first and s > float(_plan[i]["time"]) + 14.0:
			at = Vector3(8.4, 0.62, 0.0)
			yaw = PI / 2
		(_runs[i] as Node3D).transform = derby * Transform3D(Basis(Vector3.UP, yaw + 0.05 * sin(t * 1.3 + i * 2.0) * q.y) * Basis(Vector3.BACK, roll), at)
	if s > float(_plan[first]["time"]) and _told != k:
		_told = k
		if far < 26.0 and s < float(_plan[first]["time"]) + 3.0:
			var secs := int(_plan[first]["time"])
			world.voice.note("Tortoise Derby: %s wins, in %d min %02d. Photo finish pending." % [NAMES[first], secs / 60, secs % 60], 5.0)
			world.sfx.play_at("whistle", derby.origin + Vector3(0, 1, 0), -6.0)
			if world.anchors.has("people"):
				world.anchors["people"].applaud(derby.origin, 14.0, 6.0)
