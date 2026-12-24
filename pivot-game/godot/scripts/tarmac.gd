## The streets themselves: lines, arrows and crossings, and what years of traffic, frost and a road
## crew on a budget have done to them. Every stretch between two crossings gets its own wheel
## tracks, patches, trenches, cracks (some of them sealed), stains, skid marks and drains, so that
## no two of them look alike. All of it is one mesh per few blocks (marks.gd, paint.gdshader).
extends RefCounted

const Marks = preload("res://scripts/marks.gd")
const HW := 6.0          # half a road (City.HW)
const LANE := 2.6        # the middle of a lane, from the middle of the road
const CELL := 134.0
const SEE_WEAR := 260.0  # from how far away you see more than the paint

static var _rng := RandomNumberGenerator.new()
static var _paint: Dictionary = {}      # Vector2i -> Marks
static var _wear: Dictionary = {}
static var _y := 0.0                    # the ground's height
# the stretch that's being worked on: where it begins, along it, to its right, how long it is
static var _o := Vector2.ZERO
static var _d := Vector2.ZERO
static var _r := Vector2.ZERO
static var _l := 0.0


## `c["streets"]`: [from, to (the middles of two crossings), height of the ground], `c["corners"]`:
## [middle, height, [directions of its arms]].
static func dress(c: Dictionary) -> void:
	_paint = {}
	_wear = {}
	var n := 0
	for st: Array in c["streets"]:
		_rng.seed = hash([Vector2i(st[0]), Vector2i(st[1])])
		_o = st[0]
		_l = st[0].distance_to(st[1])
		_d = (st[1] - st[0]) / _l
		_r = _d.orthogonal() * -1.0      # (right-hand traffic: +t is where you drive from a to b)
		if absf(_r.x * -_d.y + _r.y * _d.x - 1.0) > 0.01:
			_r = -_r
		_y = st[2]
		_stretch(c)
		n += 1
	for k: Array in c["corners"]:
		_rng.seed = hash([Vector2i(k[0]), 77])
		_y = k[1]
		_corner(c, k[0], k[2])
	for p: Vector2 in c["potholes"]:
		_rng.seed = hash(Vector2i(p))
		_y = 0.0
		_pothole(p, _rng.randf_range(0.42, 0.62))
	var mat := Marks.material(Color.WHITE, 0.8)
	for key in _paint:
		(_paint[key] as Marks).commit(c["root"], 0.0, mat).name = "RoadPaint"
	for key in _wear:
		if not (_wear[key] as Marks).empty():
			(_wear[key] as Marks).commit(c["root"], SEE_WEAR * 2.0, mat).name = "RoadWear"
	_paint = {}
	_wear = {}


## The mesh that whatever is at `p` goes into; it lies `up` over the ground.
static func _m(of: Dictionary, p: Vector2, up: float) -> Marks:
	var key := Vector2i((p / CELL).floor())
	if not of.has(key):
		of[key] = Marks.new()
	var m: Marks = of[key]
	m.y = _y + up
	return m


## `s` metres along the stretch, `t` to its right.
static func _at(s: float, t: float) -> Vector2:
	return _o + _d * s + _r * t


static func _box(m: Marks, s0: float, s1: float, t0: float, t1: float, col: Color, on: float) -> void:
	m.quad(_at(s0, t0), _at(s1, t0), _at(s1, t1), _at(s0, t1), col, on)


static func _stretch(c: Dictionary) -> void:
	var r := _rng
	var mid := _at(_l * 0.5, 0.0)
	var from := HW
	var to := _l - HW
	var busy := r.randf()          # (how much of a street it is)
	var old := r.randf()           # (how long since anybody has mended it)
	# where the wheels run, and what drips between them
	var w := _m(_wear, mid, 0.003)
	for side: float in [-1.0, 1.0]:
		for t: float in [-0.78, 0.78]:
			w.trail([_at(from - 2.0, side * LANE + t), _at(to + 2.0, side * LANE + t)], 0.86, Marks.TRACK, 0.2 + 0.2 * busy)
		w.trail([_at(from - 1.0, side * LANE), _at(to + 1.0, side * LANE)], 1.1, Marks.TRACK, 0.16 + 0.16 * busy)
		# (more of it where they wait for the lights)
		var stop := to - 4.8
		var a := stop - r.randf_range(9.0, 16.0)
		if side > 0.0:
			w.trail([_at(a, LANE), _at(stop + 0.4, LANE)], 1.5, Marks.TRACK, 0.5)
		else:
			w.trail([_at(_l - a, -LANE), _at(_l - stop - 0.4, -LANE)], 1.5, Marks.TRACK, 0.5)
		# dust and leaves' brown along the kerb
		w.trail([_at(from + 1.0, side * (HW - 0.2)), _at(to - 1.0, side * (HW - 0.2))], 1.1, Marks.TRACK, 0.42)
	# patches: somebody has dug here
	var p := _m(_wear, mid, 0.0045)
	var tar := _m(_wear, mid, 0.0055)
	var holes := r.randi_range(0, 2) + (1 if old > 0.5 else 0)
	for k in holes:
		var pl := r.randf_range(1.2, 5.5)
		var pw := r.randf_range(1.0, 2.8)
		var s := r.randf_range(from + 5.0, to - 5.0 - pl)
		var t := r.randf_range(-HW + 0.4, HW - 0.4 - pw)
		_mend(p, tar, s, s + pl, t, t + pw, r.randf_range(0.6, 0.86))
	if r.randf() < 0.45:
		# a trench: along the street, or across it to somebody's house
		var dark := r.randf_range(0.62, 0.84)
		if r.randf() < 0.5:
			var t := r.randf_range(-HW + 0.6, HW - 1.6)
			var s := r.randf_range(from + 3.0, _l * 0.5)
			_mend(p, tar, s, minf(s + r.randf_range(12.0, 30.0), to - 4.0), t, t + r.randf_range(0.6, 0.9), dark)
		else:
			var s := r.randf_range(from + 6.0, to - 8.0)
			var half := r.randf() < 0.5
			_mend(p, tar, s, s + r.randf_range(0.6, 1.1), -HW + 0.02 if not half else 0.0, HW - 0.02, dark)
	# cracks
	var cr := _m(_wear, mid, 0.0062)
	for k in r.randi_range(2, 4) + int(old * 3.0):
		var s := r.randf_range(from + 3.0, to - 3.0)
		var t0 := -HW + 0.05
		var t1 := HW - 0.05
		if r.randf() < 0.55:
			if r.randf() < 0.5:
				t1 = r.randf_range(-2.0, 2.0)
			else:
				t0 = r.randf_range(-2.0, 2.0)
		var pts := _wander(Vector2(s, t0), Vector2(s + r.randf_range(-1.6, 1.6), t1), 0.55, 0.16)
		var sealed := r.randf() < 0.4
		cr.trail(pts, 0.17 if sealed else r.randf_range(0.05, 0.085), Marks.TAR if sealed else Marks.CRACK)
		if not sealed and r.randf() < 0.6:
			_twigs(cr, pts, 0.045)
	for k in r.randi_range(0, 2):
		var t: float = [0.0, LANE, -LANE, HW - 1.0, -HW + 1.0][r.randi() % 5] + r.randf_range(-0.5, 0.5)
		var s := r.randf_range(from + 3.0, to - 14.0)
		var pts := _wander(Vector2(s, t), Vector2(s + r.randf_range(6.0, 12.0), t + r.randf_range(-0.6, 0.6)), 0.7, 0.13)
		cr.trail(pts, 0.16 if r.randf() < 0.5 else 0.07, Marks.TAR if r.randf() < 0.5 else Marks.CRACK)
	if old > 0.55:
		_crazed(cr, r.randf_range(from + 5.0, to - 9.0), (1.0 if r.randf() < 0.5 else -1.0) * r.randf_range(1.6, 4.0), r.randf_range(2.2, 4.4), r.randf_range(1.1, 2.0))
	# drops
	var d := _m(_wear, mid, 0.0068)
	for k in r.randi_range(3, 7):
		var s := r.randf_range(from + 2.0, to - 2.0)
		var t: float = (LANE if r.randf() < 0.5 else -LANE) + r.randf_range(-0.7, 0.7) if r.randf() < 0.5 else (HW - 1.3) * (1.0 if r.randf() < 0.5 else -1.0) + r.randf_range(-0.3, 0.3)
		d.stain(_at(s, t), r.randf_range(0.18, 0.62), r.randf_range(0.35, 0.85), r.randf() * TAU)
	# somebody has braked late
	if r.randf() < 0.4:
		var s1 := to - r.randf_range(3.0, 9.0)
		var s0 := s1 - r.randf_range(8.0, 17.0)
		var drift := r.randf_range(-0.9, 0.9)
		var flip := r.randf() < 0.5
		for t: float in [-0.76, 0.76]:
			var pts: Array = []
			for i in 9:
				var u := i / 8.0
				var s := lerpf(s0, s1, u)
				var q := LANE + t + drift * u * u
				pts.append(_at(_l - s, -q) if flip else _at(s, q))
			d.trail(pts, 0.2, Marks.TRACK, 0.95)
	_lines(c, mid, from, to, busy)
	_ironwork(c, from, to)


## A patch of newer asphalt with its edge sealed.
static func _mend(p: Marks, tar: Marks, s0: float, s1: float, t0: float, t1: float, dark: float) -> void:
	_box(p, s0, s1, t0, t1, Color(dark, dark, dark * 1.01), Marks.PATCH)
	var w := 0.11
	for e: Array in [[s0, t0, s1, t0], [s1, t0, s1, t1], [s1, t1, s0, t1], [s0, t1, s0, t0]]:
		if (e[1] == e[3]) and absf(e[1]) > HW - 0.1:
			continue
		var a := Vector2(e[0], e[1])
		var b := Vector2(e[2], e[3])
		var over := (b - a).normalized() * _rng.randf_range(0.0, 0.22)
		tar.trail([_at(a.x - over.x, a.y - over.y), _at(b.x + over.x, b.y + over.y)], w, Marks.TAR)


## From `a` to `b` (along, across), a step at a time and never straight.
static func _wander(a: Vector2, b: Vector2, step: float, wild: float) -> Array:
	var n := maxi(3, int(a.distance_to(b) / step))
	var side := (b - a).normalized().orthogonal()
	var off := 0.0
	var drift := 0.0
	var out: Array = []
	for i in n + 1:
		var u := float(i) / n
		drift = drift * 0.55 + _rng.randf_range(-wild, wild)
		off += drift
		var q := a.lerp(b, u) + side * off * sin(u * PI) * 1.2 + side * _rng.randf_range(-wild, wild) * 0.35
		out.append(_at(q.x, clampf(q.y, -HW + 0.03, HW - 0.03)))
	return out


## Little cracks that leave a big one.
static func _twigs(m: Marks, pts: Array, w: float) -> void:
	for i in range(2, pts.size() - 2, 3):
		if _rng.randf() < 0.5:
			var p: Vector2 = pts[i]
			var dir := ((pts[i + 1] as Vector2) - p).normalized().rotated(_rng.randf_range(0.6, 1.3) * (1.0 if _rng.randf() < 0.5 else -1.0))
			var out: Array = [p]
			for k in _rng.randi_range(2, 4):
				p += dir.rotated(_rng.randf_range(-0.5, 0.5)) * _rng.randf_range(0.16, 0.34)
				out.append(p)
			m.trail(out, w, Marks.CRACK)


## The top has come off, and the gravel under it's on its way out as well.
static func _pothole(p: Vector2, r: float) -> void:
	_o = p
	_d = Vector2(1, 0)
	_r = Vector2(0, 1)
	var w := _m(_wear, p, 0.0062)
	for k in 9:
		var a := k / 9.0 * TAU + _rng.randf_range(-0.2, 0.2)
		var q := p + Vector2.from_angle(a) * r * 0.9
		var pts: Array = [q]
		for i in _rng.randi_range(2, 4):
			q += Vector2.from_angle(a + _rng.randf_range(-0.7, 0.7)) * _rng.randf_range(0.12, 0.26)
			pts.append(q)
		w.trail(pts, 0.05, Marks.CRACK)
	for e: Array in [[1.0, 0.0068, Color(0.42, 0.4, 0.38)], [0.8, 0.0074, Color(0.7, 0.64, 0.55)], [0.42, 0.008, Color(0.34, 0.31, 0.28)]]:
		var m := _m(_wear, p, e[1])
		var ring := PackedVector2Array()
		for k in 15:
			var a := k / 15.0 * TAU
			ring.append(p + Vector2.from_angle(a) * r * float(e[0]) * _rng.randf_range(0.84, 1.14) * Vector2(1.25, 0.85))
		m.poly(ring, e[2], Marks.PATCH)
	# (what has been thrown out of it)
	var st := _m(_wear, p, 0.0066)
	for k in 14:
		var q := p + Vector2.from_angle(_rng.randf() * TAU) * r * _rng.randf_range(1.1, 2.4)
		st.stain(q, _rng.randf_range(0.02, 0.05), 0.9)


## A place that has cracked all over like dried mud.
static func _crazed(m: Marks, s: float, t: float, long: float, wide: float) -> void:
	var nx := int(long / 0.42)
	var ny := int(wide / 0.36)
	var grid: Array = []
	for j in ny + 1:
		var row: Array = []
		for i in nx + 1:
			var u := Vector2(float(i) / nx * 2.0 - 1.0, float(j) / ny * 2.0 - 1.0)
			var q := Vector2(u.x * sqrt(1.0 - u.y * u.y * 0.45) * long * 0.5, u.y * sqrt(1.0 - u.x * u.x * 0.45) * wide * 0.5)
			row.append(_at(s + long * 0.5 + q.x + _rng.randf_range(-0.12, 0.12) + (0.2 if j % 2 == 0 else 0.0), clampf(t + q.y + _rng.randf_range(-0.1, 0.1), -HW + 0.05, HW - 0.05)))
		grid.append(row)
	for j in ny + 1:
		for i in nx + 1:
			if i < nx and _rng.randf() < 0.86:
				m.trail([grid[j][i], grid[j][i + 1]], 0.05, Marks.CRACK)
			if j < ny and _rng.randf() < 0.8:
				m.trail([grid[j][i], grid[j + 1][i]], 0.045, Marks.CRACK)


static func _lines(c: Dictionary, mid: Vector2, from: float, to: float, busy: float) -> void:
	var m := _m(_paint, mid, 0.0085)
	var white := Marks.WHITE
	var on := Marks.ASPHALT
	var stop := 4.7
	# crossings, and where to stop before them
	for e: float in [from + 2.2, to - 2.2]:
		var k := -5.0
		while k <= 5.01:
			_box(m, e - 1.7, e + 1.7, k - 0.27, k + 0.27, white, on)
			k += 1.1
	_box(m, to - stop - 0.42, to - stop, 0.16, HW - 0.35, white, on)
	_box(m, from + stop, from + stop + 0.42, -HW + 0.35, -0.16, white, on)
	# down the middle: a solid line near the crossings, dashes in between
	var solid := minf(11.0, (to - from) * 0.2)
	var a := from + stop
	var b := to - stop
	for t: float in [-0.12, 0.12]:
		_box(m, a, a + solid, t - 0.06, t + 0.06, white, on)
		_box(m, b - solid, b, t - 0.06, t + 0.06, white, on)
	var s := a + solid + 2.6
	var n := maxi(1, int((b - solid - 2.6 - s + 3.0) / 6.0))
	var gap := (b - solid - 2.6 - s - n * 3.0) / maxf(n - 1, 1.0)
	for k in n:
		_box(m, s, s + 3.0, -0.08, 0.08, white, on)
		s += 3.0 + gap
	# no stopping near the corner
	for side: float in [-1.0, 1.0]:
		var t := side * (HW - 0.32)
		_box(m, a, a + 7.0, t - 0.05, t + 0.05, Marks.YELLOW, on)
		_box(m, b - 7.0, b, t - 0.05, t + 0.05, Marks.YELLOW, on)
	# which way you may go
	if busy > 0.35 and to - from > 34.0:
		var kinds := ["on_right", "on_left", "on", "left", "right"]
		_arrow(m, to - stop - 7.5, 1.0, kinds[_rng.randi() % kinds.size()])
		_arrow(m, from + stop + 7.5, -1.0, kinds[_rng.randi() % kinds.size()])
	for w: Array in c.get("road_words", []):
		# (SCHOOL, BUS: [word, near which spot])
		var rel: Vector2 = Vector2(w[1]) - _o
		var ws := rel.dot(_d)
		var wt := rel.dot(_r)
		if ws > from + 8.0 and ws < to - 8.0 and absf(wt) < HW + 9.0:
			var sg := signf(wt)
			var word: String = w[0]
			if word == "BUS":
				var t1 := sg * (HW - 0.3)
				var t0 := sg * (HW - 2.9)
				for q: Array in [[ws - 6.5, ws + 6.5, t0], [ws - 6.5, ws + 6.5, t1]]:
					_box(m, q[0], q[1], q[2] - 0.06, q[2] + 0.06, Marks.YELLOW, on)
				for e: float in [ws - 6.5, ws + 6.5]:
					_box(m, e - 0.06, e + 0.06, minf(t0, t1), maxf(t0, t1), Marks.YELLOW, on)
				m.text("BUS", _at(ws, (t0 + t1) * 0.5), _d * sg, 2.6, Marks.YELLOW, on, 0.13, 0.62)
			else:
				m.text(word, _at(ws, LANE * sg), _d * sg, 3.4, white, on, 0.11, minf(1.0, 2.3 / word.length()))


## An arrow on the ground: its foot at `s`, in the lane that goes `way`.
static func _arrow(m: Marks, s: float, way: float, kind: String) -> void:
	var t := LANE * way
	var pt := func(u: float, v: float) -> Vector2: return _at(s + u * way, t + v * way)
	var tri := func(a: Vector2, dir: Vector2) -> void:
		var o := dir.orthogonal()
		m.poly(PackedVector2Array([pt.call(a.x + dir.x * 1.15, a.y + dir.y * 1.15), pt.call(a.x + o.x * 0.36, a.y + o.y * 0.36), pt.call(a.x - o.x * 0.36, a.y - o.y * 0.36)]), Marks.WHITE)
	var long := 2.2 if kind.begins_with("on") else 1.3
	m.quad(pt.call(-1.6, -0.08), pt.call(long - 0.4, -0.08), pt.call(long - 0.4, 0.08), pt.call(-1.6, 0.08), Marks.WHITE, Marks.ASPHALT)
	if kind.begins_with("on"):
		tri.call(Vector2(long - 0.45, 0.0), Vector2(1, 0))
	for sd: Array in [["left", -1.0], ["right", 1.0]]:
		if kind.ends_with(sd[0]):
			var q: float = sd[1]
			var bow: Array = []
			for i in 6:
				var a := i / 5.0 * PI / 2
				bow.append(pt.call(-0.2 + sin(a) * 0.75, q * (1.0 - cos(a)) * 0.6))
			m.path(bow, 0.16, Marks.WHITE)
			tri.call(Vector2(0.55, q * 0.52), Vector2(0.0, q))


## Drains along the kerb and what's under the lids in the middle.
static func _ironwork(c: Dictionary, from: float, to: float) -> void:
	var yaw := atan2(-_r.x, -_r.y)
	for side: float in [-1.0, 1.0]:
		var s := from + _rng.randf_range(8.0, 14.0)
		while s < to - 7.0:
			_iron(c, "drain", _at(s, side * (HW - 0.3)), yaw + (PI if side < 0.0 else 0.0))
			s += _rng.randf_range(22.0, 30.0)
	var spots := [_l * 0.5 + _rng.randf_range(-8.0, 8.0)]
	if _rng.randf() < 0.6:
		spots.append(_rng.randf_range(from + 7.0, to - 7.0))
	for i in spots.size():
		var p := _at(spots[i], _rng.randf_range(-2.4, 2.4))
		_iron(c, "manhole" if _rng.randf() < 0.7 else "manhole_round", p, _rng.randf() * TAU)
		if i == 0 and _rng.randf() < 0.3:
			load("res://scripts/fx.gd").steam(c["root"], Vector3(p.x, _y + 0.06, p.y))
	if _rng.randf() < 0.7:
		_iron(c, "valve_lid", _at(_rng.randf_range(from + 6.0, to - 6.0), (HW - 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0)), _rng.randf() * TAU)


static func _iron(c: Dictionary, what: String, p: Vector2, yaw: float) -> void:
	var City = load("res://scripts/city.gd")
	City._prop(c, what, Vector3(p.x, _y, p.y), yaw, Vector3.ZERO, 70.0)


## Where two streets meet: `arms`: unit vectors.
static func _corner(_c: Dictionary, p: Vector2, arms: Array) -> void:
	var r := _rng
	var w := _m(_wear, p, 0.0032)
	# straight on
	for a: Vector2 in arms:
		if -a in arms and (a.x > 0.5 or a.y > 0.5):
			var side := a.orthogonal()
			for q: float in [-LANE - 0.78, -LANE + 0.78, LANE - 0.78, LANE + 0.78]:
				w.trail([p - a * (HW + 0.5) + side * q, p + a * (HW + 0.5) + side * q], 0.8, Marks.TRACK, 0.22)
	# round the corner
	var d := _m(_wear, p, 0.0068)
	for k in r.randi_range(2, 5):
		var a: Vector2 = arms[r.randi() % arms.size()]
		var b := a.orthogonal() * (1.0 if r.randf() < 0.5 else -1.0)
		if not b in arms:
			continue
		var ctr := p + (a + b) * HW
		var rad := r.randf_range(3.0, 3.8) if r.randf() < 0.5 else r.randf_range(7.4, 8.6)
		var a0 := (-b).angle()
		var turn := wrapf((-a).angle() - a0, -PI, PI)
		var u0 := r.randf_range(0.0, 0.35)
		var u1 := r.randf_range(0.6, 1.0)
		for q: float in [0.0, 1.52]:
			var pts: Array = []
			for i in 13:
				pts.append(ctr + Vector2.from_angle(a0 + turn * lerpf(u0, u1, i / 12.0)) * (rad + q))
			d.trail(pts, 0.19, Marks.TRACK, r.randf_range(0.45, 0.95))
	# (and the cracks go on through)
	var cr := _m(_wear, p, 0.0062)
	for k in r.randi_range(1, 3):
		_o = p - Vector2(HW, 0)
		_d = Vector2(1, 0)
		_r = Vector2(0, 1)
		_l = HW * 2.0
		var pts := _wander(Vector2(r.randf_range(0.0, 12.0), -HW + 0.1), Vector2(r.randf_range(0.0, 12.0), HW - 0.1), 0.6, 0.15)
		cr.trail(pts, 0.16 if k == 0 else 0.07, Marks.TAR if k == 0 else Marks.CRACK)
	if r.randf() < 0.5:
		_iron(_c, "manhole", p + Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3)), r.randf() * TAU)
