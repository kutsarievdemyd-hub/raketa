## The way of something that flies by itself (air_traffic.gd): along the ground, off it, round and
## down again. Made out of points with a speed at each: corners are rounded, the speed changes evenly
## from one to the next, it banks as hard as the turn needs. Worked out once, four times a second of
## it, and then only looked up: where it is, how it lies and what its engines do at any time.
extends RefCounted

const Self = preload("res://scripts/flightpath.gd")
const DT := 0.25
const G := 9.8

var p := PackedVector3Array()
var q := PackedVector4Array()       # (quaternions)
var x := PackedVector4Array()       # speed, power (0..1), wheels (0 down, 1 folded away), flaps
var secs := 0.0
var pivot := 0.0                    # how far behind its middle its main wheels are (it turns up its nose about them)
var lean := 0.8                     # how much of the bank a turn asks for it takes
var steepest := 0.62


## [where, speed, how round the corner is, nose up (degrees, besides what the climb gives), power, wheels up?, flaps]
static func pt(at: Vector3, v: float, r := 0.0, nose := 0.0, power := 0.5, up := 0.0, flaps := 0.0) -> Array:
	return [at, v, r, nose, power, up, flaps]


## Goes through `pts` (each a pt()), on from where it is. Speeds of 0 only at the ends. `starts`, `ends`:
## how steeply it goes up at either end (where the next bit goes on), if that matters.
func go(pts: Array, starts := INF, ends := INF) -> Self:
	var n := pts.size()
	# the line on the map: straight bits and arcs
	var bits: Array = []            # [where it starts, how long, from, which way (at its start), turn per metre]
	var mark := PackedFloat32Array([0.0])   # how far along each point is
	var s := 0.0
	var from := _flat(pts[0][0])
	for i in range(1, n):
		var b := _flat(pts[i][0])
		var a := _flat(pts[i - 1][0])
		var d0 := (b - a).normalized()
		if i < n - 1 and float(pts[i][2]) > 0.0:
			var c := _flat(pts[i + 1][0])
			var d1 := (c - b).normalized()
			var ang := d0.angle_to(d1)
			if absf(ang) > 0.002:
				var k := tan(absf(ang) * 0.5)
				var t := minf(float(pts[i][2]) * k, minf(a.distance_to(b) * (0.5 if i > 1 else 1.0), b.distance_to(c) * (0.5 if i < n - 2 else 1.0)))
				var r := t / k
				var l := from.distance_to(b - d0 * t)
				bits.append([s, l, from, d0, 0.0])
				s += l
				bits.append([s, r * absf(ang), b - d0 * t, d0, signf(ang) / r])
				mark.append(s + r * absf(ang) * 0.5)
				s += r * absf(ang)
				from = b + d1 * t
				continue
		var l2 := from.distance_to(b)
		bits.append([s, l2, from, d0, 0.0])
		s += l2
		mark.append(s)
		from = b
	# how high: a smooth line through the points that never overshoots
	var m := PackedFloat32Array()
	var dy := PackedFloat32Array()
	for i in n - 1:
		dy.append((pts[i + 1][0].y - pts[i][0].y) / maxf(mark[i + 1] - mark[i], 0.001))
	for i in n:
		if i == 0 or i == n - 1:
			var given := starts if i == 0 else ends
			m.append(given if given != INF else dy[0 if i == 0 else n - 2])
		elif dy[i - 1] * dy[i] <= 0.0:
			m.append(0.0)
		else:
			m.append(2.0 * dy[i - 1] * dy[i] / (dy[i - 1] + dy[i]))
	# and now along it, a quarter of a second at a time
	var first := p.is_empty()
	var i0 := 0                     # between which points we are
	var t0 := 0.0                   # when we were at the first of them
	var bit := 0
	var yaws := PackedFloat32Array()
	var noses := PackedFloat32Array()
	var banks := PackedFloat32Array()
	var way: Array[Vector3] = []
	var hows: Array[Vector4] = []
	var total := 0.0
	for i in n - 1:
		total += _time(mark[i + 1] - mark[i], pts[i][1], pts[i + 1][1])
	var steps := maxi(2, int(round(total / DT)))
	var dt := total / steps
	for j in steps + 1:
		var t := minf(j * dt, total)
		var need := _time(mark[i0 + 1] - mark[i0], pts[i0][1], pts[i0 + 1][1])
		while i0 < n - 2 and t > t0 + need:
			t0 += need
			i0 += 1
			need = _time(mark[i0 + 1] - mark[i0], pts[i0][1], pts[i0 + 1][1])
		var va: float = pts[i0][1]
		var vb: float = pts[i0 + 1][1]
		var ds := mark[i0 + 1] - mark[i0]
		var u := clampf(t - t0, 0.0, need)
		var acc := (vb - va) / maxf(need, 0.001)
		var here := mark[i0] + minf(va * u + 0.5 * acc * u * u, ds)
		var v := va + acc * u
		while bit < bits.size() - 1 and here > float(bits[bit][0]) + float(bits[bit][1]):
			bit += 1
		var e: Array = bits[bit]
		var into: float = clampf(here - float(e[0]), 0.0, e[1])
		var turn: float = e[4]
		var d: Vector2 = e[3]
		var o: Vector2 = e[2]
		if turn != 0.0:
			var r := 1.0 / turn
			var c := o + d.orthogonal() * -r        # (its middle: to the right for a turn to the right)
			o = c + (o - c).rotated(into * turn)
			d = d.rotated(into * turn)
		else:
			o += d * into
		var f := clampf((here - mark[i0]) / maxf(ds, 0.001), 0.0, 1.0)
		var ya: float = pts[i0][0].y
		var yb: float = pts[i0 + 1][0].y
		var f2 := f * f
		var f3 := f2 * f
		var y := (2.0 * f3 - 3.0 * f2 + 1.0) * ya + (f3 - 2.0 * f2 + f) * ds * m[i0] + (3.0 * f2 - 2.0 * f3) * yb + (f3 - f2) * ds * m[i0 + 1]
		var slope := ((6.0 * f2 - 6.0 * f) * ya + (6.0 * f - 6.0 * f2) * yb) / maxf(ds, 0.001) + (3.0 * f2 - 4.0 * f + 1.0) * m[i0] + (3.0 * f2 - 2.0 * f) * m[i0 + 1]
		var g := smoothstep(0.0, 1.0, f)
		way.append(Vector3(o.x, y, o.y))
		hows.append(Vector4(v, lerpf(pts[i0][4], pts[i0 + 1][4], f), pts[i0][5], lerpf(pts[i0][6], pts[i0 + 1][6], f)))
		yaws.append(atan2(-d.x, -d.y))
		noses.append(atan(slope) + deg_to_rad(lerpf(pts[i0][3], pts[i0 + 1][3], g)))
		banks.append(clampf(atan(v * v * turn / G) * lean, -steepest, steepest) if maxf(ya, yb) > 1.0 or minf(ya, yb) < -3.0 else 0.0)
	# (nobody throws an airliner into a turn: the bank comes and goes over a couple of seconds)
	for pass_ in 2:
		var was := banks.duplicate()
		for j in banks.size():
			var sum := 0.0
			for k in range(-4, 5):
				sum += was[clampi(j + k, 0, was.size() - 1)]
			banks[j] = sum / 9.0
	for j in range(0 if first else 1, way.size()):
		var up := Basis(Vector3.UP, yaws[j]) * Basis(Vector3.RIGHT, noses[j]) * Basis(Vector3.BACK, -banks[j])
		_put(way[j] + Vector3(0, pivot * sin(noses[j]), 0), up, hows[j])
	return _done()


## (its steps are a quarter of a second to within a hair: it's stretched to fit)
func _done() -> Self:
	secs = (p.size() - 1) * DT
	return self


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _time(l: float, va: float, vb: float) -> float:
	return 2.0 * l / maxf(va + vb, 0.05)


func _put(at: Vector3, b: Basis, how: Vector4) -> void:
	p.append(at)
	var r := b.get_rotation_quaternion()
	q.append(Vector4(r.x, r.y, r.z, r.w))
	x.append(how)


## Stands (or hovers) where it is for `t` seconds, its engines at `power`.
func wait(t: float, power := 0.3) -> Self:
	var last := x[x.size() - 1]
	for i in maxi(1, int(round(t / DT))):
		p.append(p[p.size() - 1])
		q.append(q[q.size() - 1])
		x.append(Vector4(0.0, power, last.z, last.w))
	return _done()


## Straight up (or down) to `y`, in `t` seconds, turning round by `turn` meanwhile.
func lift(y: float, t: float, turn := 0.0, power := 0.9) -> Self:
	var a := p[p.size() - 1]
	var b := Quaternion(q[q.size() - 1].x, q[q.size() - 1].y, q[q.size() - 1].z, q[q.size() - 1].w)
	var last := x[x.size() - 1]
	var n := maxi(2, int(round(t / DT)))
	for i in range(1, n + 1):
		var f := smoothstep(0.0, 1.0, float(i) / n)
		_put(Vector3(a.x, lerpf(a.y, y, f), a.z), Basis(Quaternion(Vector3.UP, turn * f) * b), Vector4(0.0, power, last.z, last.w))
	return _done()


## Loops the loop at time `t` of what there is so far, `r` metres high; returns how long that takes.
func loop(t: float, r: float) -> float:
	var i := clampi(int(t / DT), 1, p.size() - 2)
	var at := p[i]
	var b := Basis(Quaternion(q[i].x, q[i].y, q[i].z, q[i].w))
	var v: float = maxf(x[i].x, 5.0)
	var n := maxi(12, int(round(TAU * r / v / DT)))
	var fwd := (p[i + 1] - p[i - 1]).normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var up := side.cross(fwd)
	var pp := p.slice(0, i + 1)
	var qq := q.slice(0, i + 1)
	var xx := x.slice(0, i + 1)
	for k in range(1, n + 1):
		var a := TAU * k / n
		pp.append(at + fwd * r * sin(a) + up * r * (1.0 - cos(a)))
		var c := (Basis(side, a) * b).get_rotation_quaternion()
		qq.append(Vector4(c.x, c.y, c.z, c.w))
		xx.append(Vector4(v, 1.0, 1.0, 0.0))
	pp.append_array(p.slice(i + 1))
	qq.append_array(q.slice(i + 1))
	xx.append_array(x.slice(i + 1))
	p = pp
	q = qq
	x = xx
	_done()
	return n * DT


## Rolls right round, `times` times, from `t` on for `long` seconds.
func roll(t: float, long: float, times := 1.0) -> void:
	var a := int(t / DT)
	var n := maxi(4, int(long / DT))
	for k in range(a, mini(a + n, q.size())):
		var f := smoothstep(0.0, 1.0, float(k - a) / n)
		var b := Quaternion(q[k].x, q[k].y, q[k].z, q[k].w) * Quaternion(Vector3.BACK, -TAU * times * f)
		q[k] = Vector4(b.x, b.y, b.z, b.w)


func at(t: float) -> Transform3D:
	var f := clampf(t / DT, 0.0, p.size() - 1.001)
	var i := int(f)
	f -= i
	var a := q[i]
	var b := q[i + 1]
	return Transform3D(Basis(Quaternion(a.x, a.y, a.z, a.w).slerp(Quaternion(b.x, b.y, b.z, b.w), f)), p[i].lerp(p[i + 1], f))


func how(t: float) -> Vector4:
	var f := clampf(t / DT, 0.0, x.size() - 1.001)
	var i := int(f)
	return x[i].lerp(x[i + 1], f - i)


## How fast it's going, and where to.
func vel(t: float) -> Vector3:
	var i := clampi(int(t / DT), 0, p.size() - 2)
	return (p[i + 1] - p[i]) / DT


## When it first comes past `z` (or `x`) `along` its way: for what has to happen there.
func when(axis: int, v: float, from := 0.0) -> float:
	for i in range(maxi(1, int(from / DT)), p.size()):
		if (p[i - 1][axis] - v) * (p[i][axis] - v) <= 0.0:
			return i * DT
	return secs
