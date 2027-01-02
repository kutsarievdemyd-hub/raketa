## The trains to the islands: the Island Line's railcar to the palms, two Alpine units up to the snow, the
## bullet train to LAVALAND, and Old Pivoter with two coaches to the Cove. They go to and fro by the shared
## clock, so everybody sees the same; walk in while they stand with their doors open, sit down if you like,
## and you're taken along. Or take the driver's seat: then it goes when you say so (the host works out where
## it is, everybody else is told), and when you've had enough it finds its own way to the next station and
## back into the timetable. Where the lines run: rails.gd.
extends "res://scripts/carrier.gd"

const CarModel = preload("res://scripts/car_model.gd")
const EngineSound = preload("res://scripts/engine_sound.gd")
const Folk = preload("res://scripts/folk.gd")
const Rails = preload("res://scripts/rails.gd")
const Seat = preload("res://scripts/rail_seat.gd")

## line -> what goes on it. cars: [kind, which way round, how far its middle is behind the train's front end, going out];
## top (m/s), how it gets there and how it stops (m/s²), seconds in a station, side: where the platform is, going out
## (+1 right, -1 left) in town and on the island, start: where in its round it is when the clock starts.
const TRAINS := {
	"palm": {"cars": [["rail_railcar", 1, 8.2]], "long": 16.4, "top": 22.0, "pull": 0.9, "stop": 0.8, "stand": 26.0, "side": [1.0, -1.0], "start": 0.0,
		"horn": ["airhorn", 1.6], "name": "THE FLIP-FLOP LINE",
		"who": {"ped_beach": 4, "ped_tourist": 4, "ped_lady": 2, "ped_parent": 1, "ped_kid": 1, "ped_hair": 2, "ped_grandpa": 1, "ped_skater": 1}},
	"snow": {"cars": [["rail_alpine", 1, 8.8], ["rail_alpine", -1, 25.6]], "long": 34.4, "top": 19.0, "pull": 0.8, "stop": 0.8, "stand": 26.0, "side": [-1.0, -1.0], "start": 34.0,
		"horn": ["airhorn", 1.25], "name": "THE COLD FEET EXPRESS",
		"who": {"ped_skier": 4, "ped_skier2": 4, "ped_woolly": 4, "ped_sherpa": 2, "ped_snowkid": 2, "ped_nun": 1, "ped_tourist": 1}},
	"volcano": {"cars": [["rail_bullet", 1, 10.45], ["rail_bulletm", 1, 26.7], ["rail_bullet", -1, 42.95]], "long": 53.4, "top": 34.0, "pull": 1.3, "stop": 1.1, "stand": 30.0, "side": [-1.0, 1.0], "start": 62.0,
		"horn": ["airhorn", 1.9], "name": "THE HOT ROD",
		"who": {"ped_tourist": 3, "ped_parent": 3, "ped_kid": 3, "ped_girl": 3, "ped_student": 3, "ped_punk": 2, "ped_business": 2, "ped_lady": 1, "ped_granny": 1}},
	"cove": {"cars": [["rail_steam", 1, 3.6], ["rail_coach", 1, 13.4], ["rail_coach", 1, 25.5]], "long": 31.6, "top": 12.5, "pull": 0.55, "stop": 0.6, "stand": 34.0, "side": [1.0, 1.0], "start": 96.0,
		"horn": ["whistle", 0.62], "name": "OLD PIVOTER",
		"who": {"ped_granny": 3, "ped_grandpa": 3, "ped_fisher": 3, "ped_lady": 2, "ped_nun": 1, "ped_tourist": 2, "ped_teacher": 1, "ped_farmer": 1}},
}
const ORDER := ["palm", "snow", "volcano", "cove"]
const TICK := 0.25                # seconds from line to line of a timetable
const LAST := 2.6                 # its front stops this far before the buffers on the island …
const FIRST := 2.1                # … and its back this far before the ones in town
const FLOOR := 1.21               # what one stands on in it
const HALT := 2.0                 # (what the others are told while it stands there because somebody pulled the handle)
const FROM := 500                 # (its seats' numbers start here: the park's come first)
const LEAF := 0.6                 # how far half a door slides
## Where whoever gets up from the driver's seat stands: how far along the car.
const STEPS_OUT := {"rail_railcar": 6.62, "rail_alpine": 6.62, "rail_bullet": 4.35, "rail_steam": -2.2}
const HALTED := 9.0               # s it stands there with its doors open, once somebody's pulled the handle


class Train:
	var line := ""
	var no := 0
	var spec := {}
	var first := 0                       # which of `cars` its first one is
	var n := 0
	var where := PackedFloat32Array()    # behind the front end
	var ways := PackedFloat32Array()
	var long := 0.0
	var lo := 0.0                        # where its front end is in town, and on the island
	var hi := 0.0
	var table := PackedFloat32Array()    # where its front end is, every TICK of the way out
	var trip := 0.0
	var round := 0.0
	var shift := 0.0                     # where in its round it is when the clock says 0
	var s := 0.0
	var v := 0.0
	var open := 0.0
	var at := 0                          # 1: in town, 2: on the island, 0: in between
	var mode := 0                        # 0: by the timetable, 1: somebody drives it, 2: on its way back into it
	var pilots: Array = []               # the two driver's seats
	var driver: Node3D = null
	var cab := -1
	var spun := 0.0
	var told := 0.0
	var wait := 0.0
	var halt := 0.0                      # (the host) the handle's been pulled: it stops, and stands for that long
	var doors: Array = []                # a car's: [side, its two leaves' names, what's solid in it, how far it's open]
	var engine: Node3D = null
	var smoke: GPUParticles3D = null
	var joint := 0.0


var trains: Array = []
var shut := ""                    # the line that the movers' own train has to itself
var seats: Array = []
var _of: Array = []                      # a car's seats
var _ticks := 0
var _hit := 0.0
var near_handle := -1             # the train whose emergency handle the mover here has in front of them (-1: none)


func setup() -> void:
	name = "RailTraffic"
	process_physics_priority = -20       # (before whoever's in it takes a step)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	for k: String in ORDER:
		_make(k, rng)
	reach = AABB(Vector3(-140.0, -4.0, -760.0), Vector3(1000.0, 60.0, 1700.0))
	for t: Train in trains:
		_run(t, 0.0, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for s in seats:
			if is_instance_valid(s) and (s as Node).get_parent() == null:
				s.free()


# ------------------------------------------------------------------ making them

func _make(line: String, rng: RandomNumberGenerator) -> void:
	var t := Train.new()
	t.line = line
	t.no = trains.size()
	t.spec = TRAINS[line]
	t.first = cars.size()
	t.n = (t.spec["cars"] as Array).size()
	t.long = t.spec["long"]
	t.lo = t.long + FIRST
	t.hi = Rails.length(line) - LAST
	t.shift = t.spec["start"]
	_timetable(t)
	for e: Array in t.spec["cars"]:
		t.where.append(e[2])
		t.ways.append(float(e[1]))
		_car(t, e[0], float(e[1]), rng)
	# at the controls (it's the one in front who drives)
	var d := Folk.make("ped_driver" if line != "cove" else "ped_mechanic", 40 + t.no)
	d.hold = ""
	d.no_shadow()
	t.driver = d
	t.engine = EngineSound.new()
	(cars[t.first][0] as Node3D).add_child(t.engine)
	t.engine.position = Vector3(0, 1.4, 0)
	t.engine.setup("train", 9.0)
	t.engine.volume_db = {"palm": -3.0, "snow": -8.0, "volcano": -11.0, "cove": -4.0}[line]
	trains.append(t)


func _car(t: Train, kind: String, way: float, rng: RandomNumberGenerator) -> void:
	var notes: Dictionary = CarModel.book_of(kind).notes
	var boxes: Array = []
	for s: Array in notes["shapes"]:
		boxes.append([Transform3D(Basis(), Vector3(s[0], s[1], s[2])), Vector3(s[3], s[4], s[5])])
	var no := cars.size()
	var b := body_of("Rail%d" % no, boxes)
	var m := CarModel.make(kind, null, true)
	b.add_child(m)
	add_child(b)
	m.set_range(2600.0, 80.0)
	# its doors: shut, there's something solid in them
	var doors: Array = []
	var k := {1.0: 0, -1.0: 0}
	for e: Array in notes.get("doors", []):
		var side: float = e[0]
		var tag := "%d%s" % [k[side], "R" if side > 0.0 else "L"]
		k[side] += 1
		if not ("Slide" + tag + "A") in notes["moving"]:
			continue
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.1, 2.0, 1.26)
		cs.shape = sh
		cs.position = Vector3(side * 1.385, FLOOR + 1.0, e[1])
		b.add_child(cs)
		doors.append([side, "Slide" + tag, cs, -1.0])
	t.doors.append(doors)
	var body: AABB = CarModel.book_of(kind).body.get_aabb()
	var room := AABB(Vector3(-1.5, 0.95, body.position.z), Vector3(3.0, 5.0, body.size.z))
	cars.append([b, room, Transform3D.IDENTITY, pow(maxf(absf(body.position.z), body.end.z) + 3.0, 2.0)])
	# where one sits
	var mine: Array = []
	var ways: Array = notes.get("ways", [])
	var all: Array = notes["seats"]
	if kind == "rail_steam":
		_seat(t, no, Vector3(all[0][0], all[0][1], all[0][2]), 0.0, way, mine)
		_seat(t, no, Vector3(all[1][0], all[1][1], all[1][2]), 0.0, 0.0, mine)
	else:
		for i in all.size():
			_seat(t, no, Vector3(all[i][0], all[i][1], all[i][2]), 0.0 if float(ways[i]) > 0.0 else PI, 0.0, mine)
		for e: Array in notes.get("drivers", []):
			var faces := -signf(float(e[2]))        # (-z is ahead)
			var out := faces * way
			if t.n > 1 and out != (1.0 if no == t.first else -1.0):
				continue                            # (a cab in the middle of the train drives nothing)
			_seat(t, no, Vector3(e[0], e[1], e[2]), 0.0 if faces > 0.0 else PI, out, mine)
	_of.append(mine)
	Art.smooth(b)
	if kind == "rail_steam":
		return
	# and who's sitting there already
	var free: Array = mine.filter(func(s) -> bool: return s.place == 1)
	for i in mini(free.size() / 4, [3, 4, 6, 7][Net.gfx]):
		var j := rng.randi() % free.size()
		var s = free[j]
		free.remove_at(j)
		var f := Folk.make(Folk.pick(t.spec["who"], rng), 1 + rng.randi() % 0xFFFF)
		b.add_child(f)
		f.transform = s.transform * Transform3D(Basis(), Vector3(0.0, -0.46 * float(f.size), 0.0))
		f.hold = ""
		f.act(["sit", "sit", "slouch", "phone2"][rng.randi() % 4] if rng.randf() < 0.8 else "sit")
		f.no_shadow()
		s.seats[1] = -2


## `drives`: 0, a passenger's; else which way whoever sits here drives it (+1 out, -1 back to town).
func _seat(t: Train, no: int, p: Vector3, yaw: float, drives: float, mine: Array) -> void:
	var s := Seat.new()
	s.park = self
	s.train = t
	s.car = no
	s.body = cars[no][0]
	s.number = FROM + seats.size()
	s.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	s.aisle = Vector3(0.0, FLOOR + 0.03, p.z)
	s.horn_sound = t.spec["horn"][0]
	s.horn_pitch = t.spec["horn"][1]
	var kind: String = t.spec["cars"][no - t.first][0]
	if drives != 0.0 or kind == "rail_steam":
		s.aisle.z = signf(p.z) * float(STEPS_OUT[kind]) if kind != "rail_steam" else 2.2
		if kind != "rail_steam":
			for side in [-1.0, 1.0]:
				s.gates.append(Vector3(side * 1.9, FLOOR + 0.3, p.z + signf(-p.z) * 0.4))
		else:
			for side in [-1.0, 1.0]:
				s.gates.append(Vector3(side * 1.7, FLOOR + 0.1, 2.4))
	if drives != 0.0:
		s.driving()
		s.way = drives
		t.pilots.append(s)
	seats.append(s)
	mine.append(s)


## When its front end is where, on the way out (the way back is the same, backwards).
func _timetable(t: Train) -> void:
	var ps: PackedVector3Array = Rails.dense(t.line)[0]
	var step := 2.0
	var n := int((t.hi - t.lo) / step)
	step = (t.hi - t.lo) / n
	# how fast the line lets it go: not past what the bends allow, with any part of it in them
	var bend := PackedFloat32Array()
	for i in ps.size():
		var a := ps[maxi(i - 6, 0)]
		var b := ps[i]
		var c := ps[mini(i + 6, ps.size() - 1)]
		var w := absf(Vector2(b.x - a.x, b.z - a.z).angle_to(Vector2(c.x - b.x, c.z - b.z))) / 6.0
		bend.append(sqrt(1.7 / w) if w > 1e-4 else 99.0)
	var most := PackedFloat32Array()
	for i in n + 1:
		var s := t.lo + step * i
		var v: float = t.spec["top"]
		var q := s
		while q > s - t.long:
			v = minf(v, bend[clampi(int(q), 0, bend.size() - 1)])
			q -= 5.0
		most.append(v)
	most[0] = 0.0
	most[n] = 0.0
	for i in range(1, n + 1):
		most[i] = minf(most[i], sqrt(most[i - 1] * most[i - 1] + 2.0 * float(t.spec["pull"]) * step))
	for i in range(n - 1, -1, -1):
		most[i] = minf(most[i], sqrt(most[i + 1] * most[i + 1] + 2.0 * float(t.spec["stop"]) * step))
	var when := PackedFloat32Array([0.0])
	for i in n:
		when.append(when[i] + 2.0 * step / maxf(most[i] + most[i + 1], 0.05))
	t.trip = ceilf(when[n] / TICK) * TICK
	var k := 0
	for i in int(t.trip / TICK) + 1:
		var want := when[n] * i * TICK / t.trip
		while k < n - 1 and when[k + 1] < want:
			k += 1
		var f := clampf((want - when[k]) / (when[k + 1] - when[k]), 0.0, 1.0)
		# (between two steps the speed changes evenly, not the way)
		var a := most[k]
		var b := most[k + 1]
		var g := f if a + b < 0.01 else (a * f + (b - a) * f * f * 0.5) / ((a + b) * 0.5)
		t.table.append(t.lo + step * (k + g))
	t.table[t.table.size() - 1] = t.hi
	t.round = (t.trip + float(t.spec["stand"])) * 2.0


# ------------------------------------------------------------------ running

## Where the timetable has it at `now`: [its front end, how fast, how far its doors are open, which station].
func by_the_clock(t: Train, now: float) -> Array:
	var stand: float = t.spec["stand"]
	var u := fposmod(now + t.shift, t.round)
	var half := stand + t.trip
	var back := u >= half
	if back:
		u -= half
	if u < stand:
		return [t.hi if back else t.lo, 0.0, smoothstep(0.6, 2.0, u) * (1.0 - smoothstep(stand - 3.4, stand - 2.0, u)), 2 if back else 1]
	var x := (u - stand) / TICK
	var n := t.table.size()
	if back:
		x = n - 1 - x
	var i := clampi(int(x), 0, n - 2)
	var a := t.table[i]
	var b := t.table[i + 1]
	var c := t.table[maxi(i - 1, 0)]
	var d := t.table[mini(i + 2, n - 1)]
	var s := cubic_interpolate(a, b, c, d, clampf(x - i, 0.0, 1.0))
	return [s, (b - a) / TICK * (-1.0 if back else 1.0), 0.0, 0]


func _physics_process(delta: float) -> void:
	if world == null:
		return
	_ticks += 1
	var t0 := Time.get_ticks_usec()
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	var me = world.local_player()
	_hit = maxf(0.0, _hit - delta)
	if _ticks % 8 == 0:
		near_handle = handle_near(me.global_position) if me != null and me.seat < 0 else -1
	for t: Train in trains:
		if t.line == shut:
			continue
		var mid: Vector3 = (cars[t.first + t.n / 2][0] as Node3D).position
		var d := mid.distance_to(eye)
		if me != null:
			d = minf(d, mid.distance_to(me.global_position))
		if t.mode != 0:
			_driven(t, delta)
		elif d > 1500.0 and (_ticks + t.no) % 10 != 0:
			for i in t.n:
				cars[t.first + i][2] = Transform3D.IDENTITY
			continue
		_run(t, delta, false)
		_show(t, delta, d)
		if me != null and d < 90.0 and absf(t.v) > 1.5:
			_mind(t, me)
	Net.slow(t0, "rail tick", 4.0)


## The movers have the line `line` to themselves today ("": none): its train stays in the shed.
func close(line: String) -> void:
	if line == shut:
		return
	var was := shut
	shut = line
	for t: Train in trains:
		if t.line == line:
			t.mode = 0
			t.engine.running = false
			if t.smoke != null:
				t.smoke.emitting = false
			for i in t.n:
				shift(t.first + i, Transform3D(Basis(), Vector3(500.0 + 40.0 * i, -300.0 - 20.0 * t.no, 200.0)), true)
		elif t.line == was:
			_run(t, 0.0, true)


func _run(t: Train, delta: float, jump: bool) -> void:
	if t.mode == 0:
		var now: float = world.time if world != null else 0.0
		var was := t.at
		var e := by_the_clock(t, now)
		t.s = e[0]
		t.v = e[1]
		t.open = e[2]
		t.at = e[3]
		if not jump and was != 0 and t.at == 0:
			_leaves(t)
		if t.at == 0:
			_man(t, 0 if t.v > 0.0 else 1)
		elif t.open > 0.9 and t.driver != null and t.cab != t.at - 1 and fposmod(now + t.shift, t.trip + float(t.spec["stand"])) > float(t.spec["stand"]) * 0.5:
			_man(t, t.at - 1)
	else:
		# (wherever it stands: on to the platform in a station, on both sides in the middle of nowhere)
		t.at = 1 if absf(t.s - t.lo) < 5.0 else 2 if absf(t.s - t.hi) < 5.0 else 0
		t.wait = t.wait + delta if absf(t.v) < 0.06 else 0.0
		var opens := t.told == HALT or t.told == 0.0 and (t.mode == 1 or t.at != 0)
		t.open = move_toward(t.open, 1.0 if t.wait > 0.5 and opens else 0.0, delta * 0.8)
	for i in t.n:
		shift(t.first + i, _stands(t, i), jump)


## Where car `i` of it is: over its two bogies, leaning the way the line does.
func _stands(t: Train, i: int) -> Transform3D:
	var kind: String = t.spec["cars"][i][0]
	var notes: Dictionary = CarModel.book_of(kind).notes
	var c := t.s - t.where[i]
	var xf := Rails.stand(t.line, c, t.ways[i], notes["front"], notes["rear"])
	# (it isn't a new line, either)
	return xf * Transform3D(Basis(Vector3.FORWARD, sin(c * 0.31 + i * 1.7) * 0.0035 * clampf(absf(t.v) * 0.1, 0.0, 1.0)), Vector3.ZERO)


## Its doors, wheels, noise and smoke; `d`: how far away it is.
func _show(t: Train, delta: float, d: float) -> void:
	t.spun += t.v * delta
	for i in t.n:
		var m := _model(t.first + i)
		if d < 220.0 and absf(t.v) > 0.01:
			var r: float = m.book.notes["wr"]
			m.roll(fposmod(t.spun / r, TAU) * t.ways[i])
			if t.line == "cove" and i == 0:
				# the rods go round with their pins, one side a quarter turn ahead of the other
				var a := t.spun / 0.55
				for sx in [1.0, -1.0]:
					var pin := Vector3(0, 0, -0.24) if sx > 0.0 else Vector3(0, 0.24, 0)
					m.turn("RodR" if sx > 0.0 else "RodL", Basis(), Basis(Vector3.RIGHT, -a) * pin - pin)
		for e: Array in t.doors[i]:
			var side: float = t.spec["side"][0 if t.s < (t.lo + t.hi) * 0.5 else 1]
			var open: float = t.open if t.at == 0 or e[0] * t.ways[i] == side else 0.0
			if absf(open - float(e[3])) < 0.002:
				continue
			e[3] = open
			(e[2] as CollisionShape3D).disabled = open > 0.45
			var off := smoothstep(0.0, 1.0, open) * LEAF
			var out: float = float(e[0]) * 0.05 * minf(open * 8.0, 1.0)
			m.turn(e[1] + "A", Basis(), Vector3(out, 0.0, -off))
			m.turn(e[1] + "B", Basis(), Vector3(out, 0.0, off))
	var near := d < 260.0
	t.engine.running = near and (t.mode != 0 or t.at == 0 or t.open < 1.0 or t.line == "cove")
	if near:
		var push := absf(t.v) / float(t.spec["top"])
		t.engine.rpm = 400.0 + 480.0 * push
		t.engine.effort = clampf(0.25 + push * 0.6, 0.0, 1.0)
		t.joint += absf(t.v) * delta
		if t.joint > 9.0:
			t.joint = 0.0
			_sound(t, "thud", -15.0, randf_range(1.5, 1.8))
	if t.line == "cove":
		if t.smoke == null and world.get("boom") != null and world.boom != null:
			t.smoke = world.boom.plume("chuff", cars[t.first][0], Vector3(0.0, 3.5, -2.55), 40, 2.6, 1.5)
			t.smoke.visibility_range_end = 700.0
		if t.smoke != null:
			t.smoke.emitting = d < 700.0
			t.smoke.speed_scale = 0.8 + absf(t.v) * 0.06
			t.smoke.amount_ratio = clampf(0.25 + absf(t.v) * 0.06, 0.0, 1.0)


func _model(i: int) -> Node3D:
	var b: Node3D = cars[i][0]
	if not b.has_meta("model"):
		for ch in b.get_children():
			if ch is CarModel:
				b.set_meta("model", ch)
	return b.get_meta("model")


func _sound(t: Train, what: String, db: float, pitch: float) -> void:
	if world.get("sfx") != null and world.sfx != null:
		world.sfx.play_at(what, (cars[t.first + (0 if t.v >= 0.0 else t.n - 1)][0] as Node3D).position + Vector3(0, 2.0, 0), db, pitch)


## It's off: whoever's still on the platform, step back.
func _leaves(t: Train) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to((cars[t.first][0] as Node3D).position) > 400.0:
		return
	_sound(t, t.spec["horn"][0], 0.0, t.spec["horn"][1])


## Whoever drives it goes to the cab that's in front (0: the one that looks out to the island; -1: out of the way).
func _man(t: Train, cab: int) -> void:
	if t.cab == cab or t.driver == null:
		return
	t.cab = cab
	var f := t.driver
	if f.get_parent() != null:
		f.get_parent().remove_child(f)
	if cab < 0:
		return
	var s = null
	for p in t.pilots:
		if (p.way > 0.0) == (cab == 0) or t.pilots.size() == 1:
			s = p
	if s == null:
		return
	(s.body as Node3D).add_child(f)
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	f.seat_at(s.transform.origin + Vector3(0, Seat.EYES * 0.94, 0), "drive", 0.94)
	if s.transform.basis.z.z < 0.0:
		f.transform = Transform3D(Basis(Vector3.UP, PI), s.transform.origin * Vector3(2, 0, 2)) * f.transform


# ------------------------------------------------------------------ in front of it

## Somebody on foot who's in the way.
func _mind(t: Train, me: Node3D) -> void:
	if _hit > 0.0 or me.seat >= 0:
		return
	for i in t.n:
		var c: Array = cars[t.first + i]
		var b: Node3D = c[0]
		var p := b.transform.affine_inverse() * (me.global_position + Vector3(0, 0.6, 0))
		var room: AABB = c[1]
		if p.y < 0.2 or p.y > 3.6 or absf(p.x) > 1.72 or p.z < room.position.z - 0.5 or p.z > room.end.z + 0.5:
			continue
		if absf(p.x) < 1.3 and p.z > room.position.z + 0.6 and p.z < room.end.z - 0.6:
			continue                # (aboard)
		_hit = 1.2
		var push := b.transform.basis.z * -t.ways[i] * t.v * 0.55 + b.transform.basis.x * signf(p.x) * 3.0
		me.bonk(push.limit_length(13.0) + Vector3(0, 3.4, 0), clampf(0.8 + absf(t.v) * 0.07, 0.8, 2.8))
		world.sfx.play_at("bonk", me.global_position + Vector3(0, 1, 0), 3.0, 0.6)
		return


# ------------------------------------------------------------------ somebody else at the controls

func _pilot(t: Train):
	for s in t.pilots:
		if int(s.seats[0]) > 0:
			return s
	return null


## Everybody: a mover sat down in the driver's seat, or got up again.
func manned(s) -> void:
	var t: Train = s.train
	if int(s.seats[0]) > 0:
		t.mode = 1
		t.told = 1.0
		_man(t, -1)
	elif t.mode == 1 and _pilot(t) == null:
		s.throttle = 0.0
		s.handbrake = false
		t.mode = 2
		if absf(t.v) < 3.0 and t.at == 0:
			t.halt = HALTED               # (it gives them a moment)


## Is there an emergency handle in front of whoever stands at `p`? They're by the doors, inside. Which train's, or -1.
func handle_near(p: Vector3) -> int:
	if not reach.has_point(p):
		return -1
	for t: Train in trains:
		if t.open > 0.2 or t.told == HALT or t.line == shut:
			continue
		for i in t.n:
			if t.doors[i].is_empty():
				continue
			var b: Node3D = cars[t.first + i][0]
			if b.position.distance_squared_to(p) > 120.0:
				continue
			var q := b.transform.affine_inverse() * p
			if absf(q.x) < 0.35 or absf(q.x) > 1.4 or q.y < 0.9 or q.y > 2.4:
				continue
			for e: Array in t.doors[i]:
				if absf(q.z - (e[2] as CollisionShape3D).position.z) < 0.85:
					return t.no
	return -1


## The host: somebody's pulled it.
func pull(no: int, by: int) -> void:
	var t: Train = trains[no]
	if t.halt > 0.0:
		return
	t.halt = HALTED
	if t.mode == 0:
		t.mode = 2
		t.wait = 0.0
	world._event_all("rail", [no, "pulled", t.v, float(by)])


## The host: where it's driven to. The others: on the way it was going, until the host says better.
func _driven(t: Train, delta: float) -> void:
	if not world.multiplayer.is_server():
		t.s = clampf(t.s + t.v * delta, t.long + 0.2, Rails.length(t.line) - 0.5)
		return
	var pull: float = t.spec["pull"]
	var stop: float = t.spec["stop"]
	var top: float = t.spec["top"]
	var by = _pilot(t)
	if t.mode == 1 and by == null:
		t.mode = 2                       # (they're gone, seat and all)
	var v := t.v
	var ends := [t.long + 0.2, Rails.length(t.line) - 0.5]
	if t.halt > 0.0:
		v = move_toward(v, 0.0, stop * 4.0 * delta)
		t.told = HALT
		if v == 0.0:
			t.halt -= delta
			if t.halt <= 0.0:
				t.told = 1.0
	elif t.mode == 2 and t.at == 0 and t.open > 0.02:
		t.told = 1.0                     # (doors first)
		v = 0.0
	elif t.mode == 1:
		var th: float = by.throttle * by.way
		t.told = 0.0 if absf(by.throttle) < 0.05 else 1.0     # (nobody opens the doors with a foot down)
		if t.open > 0.3 and th != 0.0:
			th = 0.0                     # not with the doors open
		if by.handbrake:
			v = move_toward(v, 0.0, stop * 3.0 * delta)
		elif th * v < -0.02:
			v = move_toward(v, 0.0, stop * 2.0 * absf(th) * delta)
		elif th != 0.0:
			v += th * pull * 1.5 * maxf(0.0, 1.0 - absf(v) / (top * 1.25)) * delta
		else:
			v = move_toward(v, 0.0, 0.06 * delta)
	else:
		# home: on the way it was going, or to whichever station is nearer
		t.told = 0.0
		var to := t.hi if v > 0.4 or (absf(v) <= 0.4 and t.s > (t.lo + t.hi) * 0.5) else t.lo
		var left := to - t.s
		var most := minf(top * 0.8, sqrt(2.0 * stop * 0.8 * absf(left)))
		v = move_toward(v, signf(left) * most, (stop if absf(v) > most or v * left < 0.0 else pull) * delta)
		if absf(left) < 0.04 and absf(v) < 0.4:
			t.s = to
			t.v = 0.0
			_back(t, 1 if to == t.lo else 2)
			return
	t.s += v * delta
	if t.s < ends[0] or t.s > ends[1]:
		t.s = clampf(t.s, ends[0], ends[1])
		if absf(v) > 2.0:
			world._event_all("rail", [t.no, "bump", absf(v), t.s])
		v = 0.0
	t.v = v


## (host) It's in a station: the timetable goes on from here.
func _back(t: Train, station: int) -> void:
	var want := t.trip + float(t.spec["stand"]) if station == 2 else 0.0
	world._event_all("rail", [t.no, "clock", fposmod(want - float(world.time), t.round), 0.0])


func told(no: int, what: String, a: float, _b: float) -> void:
	if no < 0 or no >= trains.size():
		return
	var t: Train = trains[no]
	match what:
		"pulled":
			_man(t, -1)
			var here: Vector3 = (cars[t.first][0] as Node3D).position
			world.sfx.play_at("hiss", here, 2.0, 0.8)
			world.sfx.play_at("screech", here, 1.0 if absf(a) > 3.0 else -14.0, 0.7)
			var who = world.local_player()
			if who != null and (_rides(t, who) or _in(t, who)):
				world._shake = maxf(world._shake, clampf(absf(a) * 0.06, 0.1, 1.0))
				if who.seat < 0 and absf(a) > 9.0 and int(_b) != who.peer_id:
					who.bonk((cars[t.first][0] as Node3D).transform.basis.z * -t.ways[0] * signf(a) * 3.0, 0.7)
		"clock":
			t.shift = a
			t.mode = 0
		"bump":
			# into the buffers
			t.v = 0.0
			_sound(t, "crash", clampf(a * 0.7 - 8.0, -8.0, 6.0), 0.7)
			var me = world.local_player()
			if me != null and carry(me.global_position + Vector3(0, 0.3, 0)) != null or _rides(t, me):
				world._shake = maxf(world._shake, clampf(a * 0.12, 0.3, 1.6))
				if me.seat < 0 and a > 3.0:
					me.bonk((cars[t.first][0] as Node3D).transform.basis.z * -t.ways[0] * signf(t.s - (t.lo + t.hi) * 0.5) * minf(a, 9.0) * 0.8, 1.2)


func _in(t: Train, me) -> bool:
	for i in t.n:
		var c: Array = cars[t.first + i]
		if (c[1] as AABB).has_point((c[0] as Node3D).transform.affine_inverse() * (me.global_position + Vector3(0, 0.3, 0))):
			return true
	return false


func _rides(t: Train, me) -> bool:
	return me != null and me.vehicle != null and me.vehicle.kind == "ride" and me.vehicle.ride == "train" and me.vehicle.train == t


## What the others need to know, many times a second: the trains that aren't where the timetable says.
func snapshot() -> Array:
	var out: Array = []
	for t: Train in trains:
		if t.mode != 0 and t.line != shut:
			out.append_array([t.no, t.mode, t.s, t.v, t.told])
	return out


func heard(all: Array) -> void:
	for i in range(0, all.size() - 4, 5):
		var t: Train = trains[clampi(int(all[i]), 0, trains.size() - 1)]
		if t.mode == 0:
			t.s = all[i + 2]
			_man(t, -1)
		t.mode = int(all[i + 1])
		t.v = all[i + 3]
		t.told = all[i + 4]
		var off: float = float(all[i + 2]) - t.s
		t.s += off if absf(off) > 6.0 else off * 0.15


## What somebody who comes later has to know.
func news() -> Array:
	var out: Array = []
	for t: Train in trains:
		if t.mode == 0 and t.shift != float(t.spec["start"]):
			out.append([t.no, "clock", t.shift, 0.0])
	return out


# ------------------------------------------------------------------ sitting in it

## The nearest seat one could take from `p`.
func seat_near(p: Vector3) -> Node3D:
	if not reach.has_point(p):
		return null
	var best: Node3D = null
	var best_d := 1.5 * 1.5
	for i in cars.size():
		var b: Node3D = cars[i][0]
		if b.position.distance_squared_to(p) > float(cars[i][3]):
			continue
		var q := b.transform.affine_inverse() * p
		for s in _of[i]:
			if s.vacant():
				var d: float = s.gap(q + Vector3(0, 0.5, 0)) * (0.6 if s.place == 0 else 1.0)
				if d < best_d:
					best_d = d
					best = s
	return best


## What the display tells somebody in seat `s`.
func dial(s: Node3D) -> Dictionary:
	var t: Train = s.train
	s.speed = absf(t.v)
	var kmh := absf(t.v) * 3.6
	var d := {"enter": "sit down", "keys": [], "horn": "", "value": kmh, "max": 140.0, "unit": "km/h", "danger": false, "extra": String(t.spec["name"])}
	if s.place == 0:
		d["enter"] = "drive the train"
		d["keys"] = [["W/S", "faster / slower"], ["SPACE", "brake"], ["E", "get out" if absf(t.v) < 3.0 else "get up"], ["V", "camera"]]
		d["horn"] = "whistle" if t.line == "cove" else "horn"
		var left := (t.hi - t.s) if t.v > 0.0 else (t.s - t.lo)
		d["danger"] = absf(t.v) > 3.0 and left < t.v * t.v / (2.0 * float(t.spec["stop"]) * 2.0)
		if d["danger"]:
			d["extra"] = "BRAKE!"
		elif t.at != 0 and t.open > 0.5:
			d["extra"] = "DOORS OPEN"
	return d
