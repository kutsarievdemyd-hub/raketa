## LAVALAND's rides, going round by the shared clock: the wheel, the tower that lets go, the carousel, the
## swings, the ship, the coaster. Where each of them is follows from the time alone, so everybody sees the
## same without a word being sent. One can walk into the wheel's gondolas, onto the carousel and into the
## ship, and sit down in anything that has a seat (ride_seat.gd). What holds a ride up can be broken like
## all else: then it comes down, or off its rails, with everybody in it. The park itself is lavaland.gd's.
extends "res://scripts/carrier.gd"

const Arch = preload("res://scripts/arch.gd")
const Folk = preload("res://scripts/folk.gd")
const Isle = preload("res://scripts/isle.gd")
const Seat = preload("res://scripts/ride_seat.gd")
const Smash = preload("res://scripts/smash.gd")

const HUB := Vector3(752.0, 0.0, 716.0)
const G := 9.81
const FROM := 53000               # (the riders' numbers among the people who get thrown about)
const RIDERS := {"ped_tourist": 4, "ped_kid": 4, "ped_girl": 4, "ped_parent": 2, "ped_hair": 3, "ped_beach": 3, "ped_punk": 2, "ped_lady": 2, "ped_student": 3, "ped_skater": 2, "ped_grandpa": 1,
	"ped_granny": 1, "ped_nun": 1, "ped_biker": 1, "ped_business": 1, "ped_office": 2, "ped_mime": 1, "ped_teacher": 1, "ped_mayor": 0.5}
## [what it's called, what it tells you while you're in it]
const NAMES := {"coaster": "THE BACKBREAKER", "tower": "BUTTERFINGERS", "swings": "FLYING LAWN CHAIRS", "ship": "THE S.S. SPILL", "carousel": "THE MERRY-GO-DOWN", "wheel": "THE BIG TYRE"}

var at: Dictionary = {}           # where each ride stands
var feet: Array = []              # [number in the book of what breaks, which ride, which part of it]
var closed: Dictionary = {}       # what has come down: ride -> [when, which part]
var seats: Array = []             # everything one can sit in (ride_seat.gd)
var riders: Array = []            # [who (a Folk), what they sit on, their number, kind, looks]
var _of: Dictionary = {}          # ride -> its seats
var _mood: Dictionary = {}        # ride -> what its riders are doing
var _ticks := 0


func setup(p: Dictionary) -> void:
	name = "Park"
	at = p["at"]
	feet = p["feet"]
	process_physics_priority = -20       # (before whoever's in it takes a step)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4747
	_make_wheel(rng)
	_make_carousel(rng)
	_make_ship(rng)
	_make_tower(rng)
	_make_swings(rng)
	_make_coaster(rng)
	for s in seats:
		if not _of.has(s.ride):
			_of[s.ride] = []
		_of[s.ride].append(s)
	reach = AABB(Vector3(618.0, -2.0, 646.0), Vector3(270.0, 76.0, 200.0))
	_all(0.0, true)


# ------------------------------------------------------------------ making them

## What moves: its mesh (and a plain one for its shadow) on `parent`.
static func _show(parent: Node3D, model: String, far: float, shade := 180.0) -> void:
	var b := Arch.book(model)
	var mi := MeshInstance3D.new()
	mi.mesh = b.whole
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far
	mi.visibility_range_end_margin = far * 0.04
	parent.add_child(mi)
	if b.fine != null:
		var fi := Arch.fine(b)
		fi.visibility_range_end = minf(fi.visibility_range_end, far)
		mi.add_child(fi)
	if b.shadow != null and shade > 0.0:
		var sh := MeshInstance3D.new()
		sh.mesh = b.shadow
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sh.visibility_range_end = shade
		parent.add_child(sh)


## Another one of `cars`: its number there. `room`: where in it one is taken along.
func _moving(model: String, far: float, room := AABB(), near := 60.0, solid := true, shade := 180.0) -> int:
	var b: Node3D
	if solid:
		b = body_of("%s%d" % [model, cars.size()], Arch.book(model).parts[0]["boxes"])
	else:
		b = Node3D.new()
	_show(b, model, far, shade)
	add_child(b)
	cars.append([b, room, Transform3D.IDENTITY, near])
	return cars.size() - 1


## A seat on `body`, `pos` being the middle of what one sits on, facing `yaw`. `out`: where one stands who gets out.
func _seat(ride: String, body: Node3D, pos: Vector3, yaw: float, out: Vector3) -> Node3D:
	var s := Seat.new()
	s.ride = ride
	s.park = self
	s.body = body
	s.out = out
	s.number = seats.size()
	s.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	body.add_child(s)
	seats.append(s)
	return s


## Somebody's sitting there already.
func _rider(s: Node3D, rng: RandomNumberGenerator) -> void:
	var kind := Folk.pick(RIDERS, rng)
	var looks := 1 + rng.randi() % 0xFFFF
	var f := Folk.make(kind, looks)
	s.body.add_child(f)
	f.transform = s.transform * Transform3D(Basis(), Vector3(0.0, -0.46 * float(f.size), 0.0))
	f.hold = ""
	f.act("sit")
	f.no_shadow()
	s.seats[1] = -2 - riders.size()
	riders.append([f, s, riders.size(), kind, looks])


## `n` of the seats made since `from` are taken; `keep`: never those.
func _fill(from: int, n: int, rng: RandomNumberGenerator, keep: Array = []) -> void:
	var left: Array = range(from, seats.size())
	for k in keep:
		left.erase(from + int(k))
	for i in n:
		if left.is_empty():
			return
		var j := rng.randi() % left.size()
		_rider(seats[left[j]], rng)
		left.remove_at(j)


# ------------------------------------------------------------------ the wheel

const STEPS := 16
const STEP := 8.0                 # seconds from gondola to gondola
const STAND := 3.4                # so long each of them stands at the bottom
const AXLE := 20.6
const RIM := 17.0
var _rim: Node3D
var _box0 := 0


func _make_wheel(rng: RandomNumberGenerator) -> void:
	_rim = Node3D.new()
	_rim.name = "Rim"
	_show(_rim, "vp_wheel_rim", 6000.0, 700.0)
	add_child(_rim)
	Art.smooth(_rim)
	_box0 = cars.size()
	for i in STEPS:
		var k := _moving("vp_box%d" % (1 + i % 3), 1400.0, AABB(Vector3(-1.04, -3.1, -0.98), Vector3(2.08, 2.75, 1.96)))
		var b: Node3D = cars[k][0]
		var first := seats.size()
		for e in Arch.book("vp_box1").spots["seat"]:
			_seat("wheel", b, Vector3(e[0], e[1], e[2]), e[3], Vector3(0.0, -0.4, -0.6))
		if i % 3 != 1:
			_fill(first, 1 + rng.randi() % 3, rng)
		Art.smooth(b)


## How far it has turned.
func _wheel_turn(now: float) -> float:
	var n := floorf(now / STEP)
	var f := clampf((now - n * STEP - STAND) / (STEP - STAND), 0.0, 1.0)
	return (fposmod(n, STEPS) + f * f * f * (f * (f * 6.0 - 15.0) + 10.0)) * TAU / STEPS


func _wheel(now: float, jump: bool) -> void:
	var w: Transform3D = at["wheel"]
	var a := _wheel_turn(now)
	var n := floorf(now / STEP)
	var standing := now - n * STEP < STAND
	_rim.transform = w * Transform3D(Basis(Vector3.BACK, a), Vector3(0.0, AXLE, 0.0))
	if jump:
		_rim.reset_physics_interpolation()
	for i in STEPS:
		var q := a + TAU * i / STEPS
		var up := absf(wrapf(q, -PI, PI))
		var low := up < 0.02
		var sway := lerpf(0.004, 0.03, smoothstep(0.0, 0.8, up)) * sin(now * 1.6 + i * 1.9)
		shift(_box0 + i, w * Transform3D(Basis(Vector3.BACK, sway), Vector3(sin(q) * RIM, AXLE - cos(q) * RIM, 0.0)), jump)
		for k in 4:
			seats[_first["wheel"] + i * 4 + k].open = low and standing


# ------------------------------------------------------------------ round and round

## Something that stands for `stand` seconds, takes `up` to get going, turns `w` radians a second for `run`
## and takes `down` to stop: [how far round it is, how fast it's going (0 … 1)].
static func _spin(now: float, stand: float, up: float, run: float, down: float, w: float) -> Vector2:
	var all := stand + up + run + down
	var whole := (up * 0.5 + run + down * 0.5) * w
	var n := floorf(now / all)
	var t := now - n * all - stand
	var x := 0.0
	var k := 0.0
	if t > 0.0:
		if t < up:
			var q := t / up
			k = q * q * (3.0 - 2.0 * q)
			x = up * (q * q * q - 0.5 * q * q * q * q)
		elif t < up + run:
			k = 1.0
			x = up * 0.5 + t - up
		else:
			var q := 1.0 - (t - up - run) / down
			k = q * q * (3.0 - 2.0 * q)
			x = up * 0.5 + run + down * 0.5 - down * (q * q * q - 0.5 * q * q * q * q)
	return Vector2(fposmod(n * whole + x * w, TAU), k)


## What goes round on the carousel: [the model, how big, turned how far, moved (across, up, along), where one sits on it].
const MOUNTS := [
	["dino", 0.62, PI / 2, Vector3(0.0, 0.0, 0.1), Vector3(0.0, 0.98, 0.22)], ["toilet", 1.1, 0.0, Vector3(0.0, 0.0, 0.42), Vector3(0.0, 0.46, 0.44)],
	["couch", 1.0, 0.0, Vector3(0.0, 0.41, 0.42), Vector3(0.48, 0.45, 0.30)], ["washing_machine", 1.0, 0.0, Vector3(0.0, 0.0, 0.46), Vector3(0.0, 0.87, 0.46)],
	["bathtub", 1.0, PI / 2, Vector3(0.0, 0.0, 0.2), Vector3(0.0, 0.46, 0.42)], ["rocking_chair", 1.0, 0.0, Vector3(0.0, 0.0, 0.62), Vector3(0.0, 0.55, 0.58)],
	["piano", 1.0, 0.0, Vector3(0.0, 0.0, 0.42), Vector3(0.0, 1.31, 0.40)], ["barber_chair", 1.0, 0.0, Vector3(0.0, 0.0, 0.62), Vector3(0.0, 0.52, 0.54)],
	["flamingo", 1.5, 0.0, Vector3(0.0, 0.0, 0.35), Vector3(0.0, 0.40, 0.36)], ["wheelbarrow", 1.0, 0.0, Vector3(0.0, 0.0, 0.60), Vector3(0.0, 0.66, 0.48)],
	["armchair", 1.0, 0.0, Vector3(0.0, 0.0, 0.62), Vector3(0.0, 0.62, 0.50)], ["shopping_cart", 1.15, 0.0, Vector3(0.0, 0.0, 0.62), Vector3(0.0, 0.60, 0.46)],
]
var _top := 0
var _mounts: Array = []           # [the node, where it's fixed to the deck]
var _music: AudioStreamPlayer3D


func _make_carousel(rng: RandomNumberGenerator) -> void:
	_top = _moving("vp_carousel_top", 1100.0, AABB(Vector3(-6.75, 0.2, -6.75), Vector3(13.5, 3.6, 13.5)), 100.0, true, 260.0)
	var top: Node3D = cars[_top][0]
	var spots: Array = Arch.book("vp_carousel_top").spots["mount"]
	var first := seats.size()
	for i in spots.size():
		var e: Array = spots[i]
		var m: Array = MOUNTS[i % MOUNTS.size()]
		var n := Node3D.new()
		n.name = "Mount%d" % i
		var model := Art.prop(m[0])
		model.transform = Transform3D(Basis(Vector3.UP, m[2]).scaled(Vector3.ONE * float(m[1])), m[3])
		for g in model.find_children("*", "GeometryInstance3D", true, false) + ([model] if model is GeometryInstance3D else []):
			(g as GeometryInstance3D).visibility_range_end = 220.0
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(model)
		n.transform = Transform3D(Basis(Vector3.UP, e[3]), Vector3(e[0], e[1], e[2]))
		top.add_child(n)
		_mounts.append([n, n.transform])
		_seat("carousel", n, m[4], 0.0, Vector3(0.95 if i % 2 == 0 else -0.95, -(m[4] as Vector3).y, 0.0))
	_fill(first, 6, rng)
	for e in _mounts:
		Art.smooth(e[0])
	Art.smooth(top)


func _carousel(now: float, jump: bool) -> void:
	var s := _spin(now, 13.0, 6.0, 40.0, 7.0, TAU / 11.0)
	shift(_top, (at["carousel"] as Transform3D) * Transform3D(Basis(Vector3.UP, s.x), Vector3.ZERO), jump)
	for i in _mounts.size():
		var n: Node3D = _mounts[i][0]
		var t: Transform3D = _mounts[i][1]
		t.origin.y += 0.30 + 0.22 * sin(s.x * 4.0 + i * 2.1)
		n.transform = t
		if jump:
			n.reset_physics_interpolation()
	_opens("carousel", s.y < 0.35)
	_feels("carousel", "sit" if s.y < 0.6 else "whee", 3)


# ------------------------------------------------------------------ the ship

const PIVOT := 11.6
var _boat := 0


func _make_ship(rng: RandomNumberGenerator) -> void:
	_boat = _moving("vp_boat", 1400.0, AABB(Vector3(-1.75, -9.7, -5.6), Vector3(3.5, 4.2, 11.2)), 200.0, true, 260.0)
	var b: Node3D = cars[_boat][0]
	var first := seats.size()
	for e in Arch.book("vp_boat").spots["seat"]:
		_seat("ship", b, Vector3(e[0], e[1], e[2]), e[3], Vector3(0.0, -0.3, -0.55))
	_fill(first, 14, rng, [0, 3, 9, 12, 21])
	Art.smooth(b)


## How far it's swung out: it works its way up to nearly over the top.
func _ship_lean(t: float) -> float:
	var env := smoothstep(16.0, 40.0, t) * (1.0 - smoothstep(52.0, 68.0, t))
	return 1.32 * env * sin((t - 16.0) * TAU / 6.4)


func _ship(now: float, jump: bool) -> void:
	var t := fposmod(now, 74.0)
	shift(_boat, (at["ship"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, _ship_lean(t)), Vector3(0.0, PIVOT, 0.0)), jump)
	_opens("ship", t < 17.0 or t > 67.0)
	_feels("ship", "sit" if t < 24.0 or t > 62.0 else "whee", 2)


# ------------------------------------------------------------------ the tower that lets go

const T_ALL := 47.0
const T_LOW := 1.15
const T_TOP := 41.0
var _ring := 0


func _make_tower(rng: RandomNumberGenerator) -> void:
	_ring = _moving("vp_tower_car", 1400.0)
	var b: Node3D = cars[_ring][0]
	var first := seats.size()
	for e in Arch.book("vp_tower_car").spots["seat"]:
		_seat("tower", b, Vector3(e[0], e[1], e[2]), e[3], Vector3(0.0, -0.5, -1.15))
	_fill(first, 7, rng)
	Art.smooth(b)


## How high the seats are, `t` seconds after they've come to rest at the bottom: slowly up; at the top it slips,
## and is caught (they always laugh); then it doesn't catch it.
static func _tower_high(t: float) -> float:
	if t < 13.0:
		return T_LOW
	if t < 30.0:
		var f := (t - 13.0) / 17.0
		return lerpf(T_LOW, T_TOP, f * f * f * (f * (f * 6.0 - 15.0) + 10.0))
	if t < 33.0:
		return T_TOP
	t -= 33.0
	if t < 0.55:
		return T_TOP - 0.5 * G * t * t
	var y := T_TOP - 1.484
	if t < 2.6:
		# (the ropes give, and hold)
		return y - 0.6 * exp(-2.6 * (t - 0.55)) * sin(9.0 * (t - 0.55))
	t -= 2.6
	var h := y - 9.8
	var fall := sqrt(2.0 * h / 9.6)
	if t < fall:
		return y - 4.8 * t * t
	t -= fall
	var v := 9.6 * fall
	var a := v * v / (2.0 * 7.6)
	if t < v / a:
		return 9.8 - v * t + 0.5 * a * t * t
	t -= v / a
	return lerpf(2.2, T_LOW, smoothstep(0.0, 2.6, t))


func _tower(now: float, jump: bool) -> void:
	var t := fposmod(now, T_ALL)
	var y := _tower_high(t)
	shift(_ring, (at["tower"] as Transform3D) * Transform3D(Basis(), Vector3(0.0, y, 0.0)), jump)
	_opens("tower", y < T_LOW + 0.06)
	_feels("tower", "sit" if t < 24.0 or t > 41.0 else ("eek" if t < 35.6 else "whee"), 2)


# ------------------------------------------------------------------ the swings

const HANG := 8.4
const CHAIN := 6.6
const S_W := 1.16
var _crown: Node3D
var _chairs: Array = []           # [the node, where it's hung, how far out that is]
var _outs: Array = []             # how far they swing out: [inner ones, outer ones], in sixteenths of the full speed


func _make_swings(rng: RandomNumberGenerator) -> void:
	_crown = Node3D.new()
	_crown.name = "Crown"
	_show(_crown, "vp_swings_top", 1400.0, 260.0)
	add_child(_crown)
	Art.smooth(_crown)
	for r in [3.5, 4.5]:
		var row := PackedFloat32Array()
		var a := 0.0
		for i in 18:
			var w := S_W * i / 16.0
			for k in 40:
				a = lerpf(a, atan(w * w * (r + CHAIN * sin(a)) / G), 0.6)
			row.append(a)
		_outs.append(row)
	var first := seats.size()
	for e in Arch.book("vp_swings_top").spots["swing"]:
		var n := Node3D.new()
		_show(n, "vp_swing", 420.0, 120.0)
		add_child(n)
		var p := Vector3(e[0], e[1], e[2])
		_chairs.append([n, Transform3D(Basis(Vector3.UP, e[3]), p), Vector2(p.x, p.z).length()])
		_seat("swings", n, Vector3(0.0, -CHAIN, 0.0), 0.0, Vector3(0.75, -1.1, 0.0))
	_fill(first, 9, rng)
	for e in _chairs:
		Art.smooth(e[0])


func _swings(now: float, jump: bool) -> void:
	var s := _spin(now, 15.0, 9.0, 24.0, 11.0, S_W)
	var top: Transform3D = (at["swings"] as Transform3D) * Transform3D(Basis(Vector3.UP, s.x), Vector3(0.0, HANG, 0.0))
	_crown.transform = top
	if jump:
		_crown.reset_physics_interpolation()
	var k := s.y * 16.0
	for i in _chairs.size():
		var c: Array = _chairs[i]
		var row: PackedFloat32Array = _outs[1 if float(c[2]) > 4.0 else 0]
		var lean := lerpf(row[int(k)], row[int(k) + 1], k - floorf(k)) + 0.03 * s.y * sin(now * 1.9 + i * 2.3)
		var n: Node3D = c[0]
		n.transform = top * (c[1] as Transform3D) * Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, 0.04 * s.y * sin(now * 1.3 + i)), Vector3.ZERO)
		if jump:
			n.reset_physics_interpolation()
	_opens("swings", s.y < 0.02)
	_feels("swings", "sit" if s.y < 0.6 else "whee", 3)


# ------------------------------------------------------------------ THE BACKBREAKER

const CARTS := 6
const APART := 2.24               # metres from cart to cart
const WAITS := 19.0               # seconds in the station
const FINE := 30.0                # lines a second in its timetable
var _line := PackedVector3Array()
var _ups := PackedVector3Array()
var _paces := PackedFloat32Array()
var _along := PackedFloat32Array()  # the timetable: how far round the middle of the train is (in points of the line)
var _i0 := 0.0
var _ds := 1.0
var _round := 0.0                   # seconds once round, without the wait
var _cart0 := 0
var _roar: AudioStreamPlayer3D
var _clack: AudioStreamPlayer3D
var _fast := 0.0


func _make_coaster(rng: RandomNumberGenerator) -> void:
	var book := Arch.book("vp_track")
	for e in book.spots["track"]:
		_line.append(HUB + Vector3(e[0], e[1], e[2]))
	for e in book.spots["up"]:
		_ups.append(Vector3(e[0], e[1], e[2]))
		_paces.append(maxf(e[3], 0.5))
	var st: Array = book.spots["start"][0]
	_i0 = st[0]
	_ds = st[1]
	# when it gets to each point, from the station on
	var n := _line.size()
	var when := PackedFloat32Array([0.0])
	var t := 0.0
	for i in n:
		var a := _pace_at(_i0 + i)
		var b := _pace_at(_i0 + i + 1)
		t += _ds / ((a + b) * 0.5)
		when.append(t)
	_round = t
	var k := 0
	for r in int(t * FINE) + 2:
		var want := minf(r / FINE, t - 1e-4)
		while k < n - 1 and when[k + 1] < want:
			k += 1
		_along.append(k + (want - when[k]) / maxf(when[k + 1] - when[k], 1e-6))
	_cart0 = cars.size()
	var first := seats.size()
	for i in CARTS:
		var c := _moving("vp_cart%d" % (1 if i == 0 else (4 if i == CARTS - 1 else 2 + i % 2)), 900.0, AABB(), 60.0, true, 220.0)
		for e in Arch.book("vp_cart1").spots["seat"]:
			# (the platform's on the right)
			_seat("coaster", cars[c][0], Vector3(e[0], e[1], e[2]), e[3], Vector3(1.55 - float(e[0]), 0.36 - float(e[1]), -0.1))
	_fill(first, 7, rng, [1, 2, 7])
	for i in CARTS:
		Art.smooth(cars[_cart0 + i][0])


func _pace_at(i: float) -> float:
	var n := _paces.size()
	var k := int(i) % n
	return lerpf(_paces[k], _paces[(k + 1) % n], i - floorf(i))


## The rails `i` points round: where they are, which way they lead, what's up there.
func rail(i: float) -> Transform3D:
	var n := _line.size()
	i = fposmod(i, n)
	var k := int(i) % n
	var f := i - floorf(i)
	var a := _line[(k + n - 1) % n]
	var b := _line[k]
	var c := _line[(k + 1) % n]
	var d := _line[(k + 2) % n]
	var m1 := (c - a) * 0.5
	var m2 := (d - b) * 0.5
	var f2 := f * f
	var f3 := f2 * f
	var p := b * (2.0 * f3 - 3.0 * f2 + 1.0) + m1 * (f3 - 2.0 * f2 + f) + c * (3.0 * f2 - 2.0 * f3) + m2 * (f3 - f2)
	var v := b * (6.0 * f2 - 6.0 * f) + m1 * (3.0 * f2 - 4.0 * f + 1.0) + c * (6.0 * f - 6.0 * f2) + m2 * (3.0 * f2 - 2.0 * f)
	var z := -v.normalized()
	var u := _ups[k].lerp(_ups[(k + 1) % n], f)
	var x := u.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), p)


## How far round the train's middle is at `now` (in points of the line), and how fast it's going.
func train_at(now: float) -> Vector2:
	var t := fposmod(now, _round + WAITS) - WAITS
	if t <= 0.0:
		return Vector2(_i0, 0.0)
	var n := _along.size()
	var r := minf(t * FINE, n - 1.001)
	var k := int(r)
	var f := r - k
	var a := _along[k]
	var b := _along[k + 1]
	var m1 := (b - _along[maxi(k - 1, 0)]) * 0.5
	var m2 := (_along[mini(k + 2, n - 1)] - a) * 0.5
	var f2 := f * f
	var f3 := f2 * f
	return Vector2(_i0 + a * (2.0 * f3 - 3.0 * f2 + 1.0) + m1 * (f3 - 2.0 * f2 + f) + b * (3.0 * f2 - 2.0 * f3) + m2 * (f3 - f2), lerpf(m1, m2, f) * FINE * _ds)


func _coaster(now: float, jump: bool) -> void:
	var m := train_at(now)
	_fast = m.y
	for i in CARTS:
		var s := m.x + ((CARTS - 1) * 0.5 - i) * APART / _ds
		shift(_cart0 + i, rail(s), jump)
	var t := fposmod(now, _round + WAITS)
	var open := t < WAITS - 1.0 or t > _round + WAITS - 0.3
	for s in _of["coaster"]:
		s.open = open
		s.speed = m.y
	# up the hill they're quiet; then they aren't
	_feels("coaster", "sit" if m.y < 8.5 and t < WAITS + 45.0 else "whee", 2)


# ------------------------------------------------------------------ all of them

var _first: Dictionary = {}

func _all(now: float, jump: bool) -> void:
	if _first.is_empty():
		for i in seats.size():
			if not _first.has(seats[i].ride):
				_first[seats[i].ride] = i
	for r in ["wheel", "carousel", "ship", "tower", "swings", "coaster"]:
		if closed.has(r):
			_wreck(r, now, jump)
		else:
			call("_" + r, now, jump)


func _wreck(_r: String, _now: float, _jump: bool) -> void:
	pass


## One may get in now, or not.
func _opens(ride: String, on: bool) -> void:
	var s: Array = _of[ride]
	if s[0].open != on:
		for e in s:
			e.open = on


## What those in it are doing: one in `some` holds on instead.
func _feels(ride: String, how: String, some: int) -> void:
	if _mood.get(ride, "") == how:
		return
	_mood[ride] = how
	for r in riders:
		if r[1].ride == ride:
			(r[0] as Node3D).act("eek" if how == "whee" and int(r[2]) % some == 0 else how)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	_ticks += 1
	var t0 := Time.get_ticks_usec()
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else HUB
	var me = world.local_player()
	var d := eye.distance_to(HUB)
	if me != null:
		d = minf(d, me.global_position.distance_to(HUB) * 1.6)
	var every := 1 if d < 450.0 else 3 if d < 1000.0 else 15
	if world.riding.is_empty() and _ticks % every != 0:
		return
	_all(world.time, false)
	for s in seats:
		if int(s.seats[1]) > 0:
			var p: Vector3 = s.door_position(1)
			if s.has_meta("was"):
				s.vel = (p - (s.get_meta("was") as Vector3)) / delta
				if s.vel.length() > 60.0:
					s.vel = Vector3.ZERO
				if s.ride != "coaster":
					s.speed = s.vel.length()
			s.set_meta("was", p)
	Net.slow(t0, "park tick", 4.0)


## The nearest seat one could take from `p`.
func seat_near(p: Vector3) -> Node3D:
	if not reach.has_point(p):
		return null
	var best: Node3D = null
	var best_d := 2.3 * 2.3
	for s in seats:
		if s.vacant():
			var d: float = s.door_position(1).distance_squared_to(p + Vector3(0, 0.5, 0))
			if d < best_d:
				best_d = d
				best = s
	return best


## What the display tells somebody in seat `s`.
func dial(s: Node3D) -> Dictionary:
	var d := {"enter": "ride " + String(NAMES.get(s.ride, "it")), "keys": [], "horn": "", "value": s.speed * 3.6, "max": 120.0, "unit": "km/h", "danger": false, "extra": ""}
	match s.ride:
		"coaster":
			d["danger"] = s.speed > 20.0
			d["extra"] = "REGRET" if s.speed > 20.0 else ("TOO LATE" if not s.open else "")
		"tower", "wheel":
			d["value"] = maxf(0.0, s.door_position(1).y - 1.0)
			d["unit"] = "metres up"
			d["max"] = 45.0
			d["danger"] = s.vel.y < -6.0
			d["extra"] = "OOPS" if s.vel.y < -6.0 else ""
		_:
			d["max"] = 60.0
	return d
