## Somebody at the wheel of a real car (car_vehicle.gd) who isn't one of us: by road to wherever they're wanted, round
## whatever's in the way, straight across once they can see who they're after, and backwards out of wherever they've
## got themselves into. Only the host thinks for them; everybody else just sees the car go.
extends RefCounted

const Roads = preload("res://scripts/roads.gd")

const BRAKES := 6.0          # m/s²: what they count on
const CORNERS := 5.5
const LOOK := [1.0, 6.0, 11.0, 17.0, 24.0, 33.0, 45.0]
const BENDS := [0.03, -0.03, 0.07, -0.07, 0.13, -0.13, 0.21, -0.21]
const SIDES := [-1.3, 0.0, -2.6, -3.9, 0.7, -5.2]      # where on the road they could be, off their own lane

var v                        # the car
var world
var path := PackedInt32Array()     # lanes and links, one after another (Roads.ways)
var leg := 0
var u := 0.0
var side := 0.0              # how far off its lane it is...
var shift := -1.3            # ...and how far it would like to be (- is towards the middle)
var most := 24.0             # m/s, no faster than that
var goal := Vector3.INF      # straight there: no road, or no need for one
var goal_v := Vector3.ZERO   # and how fast that is
var gap := 0.0               # how far short of it they stop
var halt := false
var want := 0.0              # (how fast they'd like to be just now)
var stuck := 0.0
var back := 0.0              # m of reversing still to do
var tries := 0               # how often they've had to lately
var _lock := 0.0
var _back_t := 0.0
var _would := 0.0            # (how fast, if nothing were in the way)
var _limit := INF
var _met := 0.0
var _dead_end := false
var _tick := 0
var _about: Array = []       # what's around: [where, how fast, half as long, half as wide]
var _wide := 1.0
var _long := 2.3
var _base := 2.7
var _bend := 0.0             # how much more to the right (- left) than they'd like, because of what's there
var _was := 0.0
var _room := INF             # and how far it's free that way
var _skip: Array[RID] = []
var _at := Vector3.ZERO
var _gone := 0.0
var _gone_t := 0.0


func _init(car, w) -> void:
	v = car
	world = w
	_wide = car.hull_e.x
	_long = car.hull_e.z
	_base = car.c_wheelbase
	_tick = randi() % 6


## The way there by road. False: there isn't one, or it isn't on one.
func plan(to: Vector3, heading := Vector3.ZERO) -> bool:
	goal = Vector3.INF
	var me: Vector3 = v.global_position
	var f: Vector3 = -v.global_basis.z
	var a := Roads.nearest(me, 18.0, f)
	var b := Roads.nearest(to, 45.0, heading)
	path = PackedInt32Array()
	if a.is_empty() or b.is_empty():
		return false
	var wa: Roads.Way = a[0]
	var wb: Roads.Way = b[0]
	if wa.no >= Roads.lanes and wa.cross < 0 or wb.no >= Roads.lanes and wb.cross < 0:
		return false              # (a ring of its own: no way on or off)
	# where it could set out from: [the lane, how far along it, what turning round costs]
	var from: Array = []
	if wa.cross >= 0:
		for i in Roads.crosses[wa.cross].out:
			var d := Roads.ways[i].d
			from.append([i, 0.0, 12.0 - d.dot(f) * 10.0])
	else:
		from.append([wa.no, a[1], 0.0])
		if wa.twin >= 0:
			from.append([wa.twin, wa.long - float(a[1]), 40.0])
	var ends: Array = []
	if wb.cross >= 0:
		for i in Roads.crosses[wb.cross].into:
			ends.append([i, Roads.ways[i].long])
	else:
		ends.append([wb.no, b[1]])
		if wb.twin >= 0:
			ends.append([wb.twin, wb.long - float(b[1])])
	var least := INF
	var best := PackedInt32Array()
	for s: Array in from:
		for e: Array in ends:
			var lanes: PackedInt32Array
			var l: float = s[2]
			if s[0] == e[0] and float(e[1]) >= float(s[1]) - 3.0:
				lanes = PackedInt32Array([s[0]])
				l += float(e[1]) - float(s[1])
			else:
				if s[0] == e[0]:
					continue
				lanes = Roads.route(s[0], e[0])
				if lanes.size() < 2:
					continue
				l += float(e[1]) - float(s[1])
				for i in lanes.size() - 1:
					l += Roads.ways[lanes[i]].long + 16.0
			if l < least:
				least = l
				best = lanes
				u = s[1]
	if best.is_empty():
		return false
	leg = 0
	for i in best.size():
		if i > 0:
			var k := Roads.link(best[i - 1], best[i])
			if k < 0:
				break
			path.append(k)
		path.append(best[i])
	return true


## How far it still is along the way (INF without one).
func left() -> float:
	if path.is_empty():
		return INF
	var l := -u
	for i in range(leg, path.size()):
		l += Roads.ways[path[i]].long
	return l


## Which stretch it's on, how far along that, and how far off to the side.
func _where() -> void:
	var p: Vector3 = v.global_position
	var best := INF
	var from := u - 6.0
	var far := 34.0
	var l := leg
	var bl := leg
	var bu := u
	while l < path.size() and far > 0.0:
		var w := Roads.ways[path[l]]
		for k in w.line.size() - 1:
			if w.cum[k + 1] < from or w.cum[k] > from + far + 6.0:
				continue
			var a := w.line[k]
			var b := w.line[k + 1]
			var q := Geometry3D.get_closest_point_to_segment(p, a, b)
			var d := Vector2(p.x - q.x, p.z - q.z).length()
			if d < best - 0.02:
				best = d
				bl = l
				bu = w.cum[k] + a.distance_to(q)
				var t := b - a
				t.y = 0.0
				t = t.normalized()
				side = (p - q).dot(Vector3(-t.z, 0.0, t.x))
		far -= w.long - maxf(from, 0.0)
		from = 0.0
		l += 1
	leg = bl
	u = bu
	if u > Roads.ways[path[leg]].long - 0.4 and leg < path.size() - 1:
		leg += 1
		u = 0.0


## The point `s` metres further on, `off` to the right of the lane.
func ahead(s: float, off := 0.0) -> Vector3:
	var l := leg
	var x := u + s
	while x > Roads.ways[path[l]].long and l < path.size() - 1:
		x -= Roads.ways[path[l]].long
		l += 1
	var w := Roads.ways[path[l]]
	if w.cross >= 0:
		off = clampf(off, -3.0, 0.5 if w.turn > 0.0 else 3.0)
	elif w.twin < 0 or w.half <= 2.5:
		off = clampf(off, -0.4, 0.4)
	var k := w.seg(x)
	var q := w.at(x, k)
	if absf(off) < 0.01:
		return q
	var d := w.dir(x, k)
	return q + Vector3(-d.z, 0.0, d.x) * off


## What it is that moves about out there, and doesn't want to be hit: [where, how fast, half as long, half as wide, which way it
## points]. (Those the rays needn't find.)
func _look_round(but) -> void:
	_about.clear()
	_skip = v._ray_exclude.duplicate()
	if but != null:
		_skip.append(but.get_rid())
	var p: Vector3 = v.global_position
	var far := 14.0 + absf(v.speed) * 1.7
	var tr = world.anchors.get("traffic")
	if tr != null:
		for car in tr.cars:
			if car.body.position.distance_squared_to(p) < far * far:
				_about.append([car.body.position, -car.body.basis.z * car.v, car.reach, car.wide, -car.body.basis.z])
				_skip.append(car.body.get_rid())
	for o in world.vehicles:
		if o != null and o != v and o != but and o.global_position.distance_squared_to(p) < far * far:
			_about.append([o.global_position, o.linear_velocity, o.hull_e.z, o.hull_e.x, -o.global_basis.z])
			_skip.append(o.get_rid())
	for no: int in world.street._bodies:
		var b = world.street._bodies[no]
		if is_instance_valid(b) and b.global_position.distance_squared_to(p) < far * far:
			_about.append([b.global_position, b.linear_velocity, 2.2, 1.0, -b.global_basis.z])
			_skip.append(b.get_rid())


## Whether the car can get its nose from `a` to `b` (`r`: its right hand there), `t` seconds from now. INF: yes, otherwise how
## many metres it gets, and `_met` how fast what's in the way goes itself.
func _gets(a: Vector3, b: Vector3, ra: Vector3, rb: Vector3, t: float) -> float:
	var d := b - a
	d.y = 0.0
	var l := d.length()
	if l < 0.05:
		return INF
	d /= l
	for e: Array in _about:
		var vel: Vector3 = e[1]
		var o: Vector3 = b - d * minf(l, 1.0) - (e[0] as Vector3) - vel * t
		var way: Vector3 = e[4]
		var room := 0.12 if vel.length_squared() < 0.3 else 0.35
		if absf(o.y) < 3.0 and absf(o.x * way.x + o.z * way.z) < float(e[2]) + maxf(l * 0.5, 0.6) and absf(o.x * way.z - o.z * way.x) < float(e[3]) + _wide + room:
			# (somebody going the same way no slower isn't in it)
			_met = maxf(vel.dot(d), 0.0)
			return 0.0
	var space: PhysicsDirectSpaceState3D = v.get_world_3d().direct_space_state
	for o: float in [0.0, -1.0, 1.0]:
		var ray := PhysicsRayQueryParameters3D.create(a + ra * (o * (_wide + 0.12)), b + rb * (o * (_wide + 0.12)), 1)
		ray.exclude = _skip
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.7:
			_met = 0.0
			return maxf(((hit["position"] as Vector3) - a).dot(d), 0.0)
	return INF


## How many metres it's free from `xf` on if they turn like that (`k`: 1/m, + to the right), `far` at most (`far` < 0: backwards).
func _clear(xf: Transform3D, k: float, far: float, fast: float) -> float:
	var p := xf.origin + Vector3(0, 0.62, 0)
	var f := -xf.basis.z
	f.y = 0.0
	f = f.normalized()
	var r := Vector3(-f.z, 0.0, f.x)
	var end := _long if far > 0.0 else -_long
	var last := p + f * (end - signf(far) * 0.6)
	var last_r := r
	var step := far / 4.0
	for i in range(1, 5):
		var s := step * i
		var a := k * s
		var q := p + f * s if absf(k) < 0.004 else p + (f * sin(a) + r * (1.0 - cos(a))) / k
		var h := f * cos(a) + r * sin(a)
		var hr := Vector3(-h.z, 0.0, h.x)
		var nose := q + h * end
		var got := _gets(last, nose, last_r, hr, absf(s) / maxf(fast, 5.0))
		if got < INF:
			return maxf(absf(step) * (i - 1) + got - (0.6 if i == 1 else 0.0), 0.0)
		last = nose
		last_r = hr
	return absf(far)


## Every few ticks, off the road: the way they'd like to turn, and if something's there, the next best.
func _feel(k0: float, fast: float, most_k: float) -> void:
	var far := clampf(fast * 1.2, 4.5, 26.0)
	var xf: Transform3D = v.global_transform
	_bend = 0.0
	_room = _clear(xf, clampf(k0, -most_k, most_k), far, fast)
	if _room >= far - 0.01:
		_room = INF
		return
	var least := (far - _room) * 2.0
	for b: float in BENDS:
		var k := clampf(k0 + b, -most_k, most_k)
		if absf(k - k0) < absf(b) * 0.6:
			continue              # (it can't turn any tighter)
		var free := _clear(xf, k, far, fast)
		var cost := (far - free) * 2.0 + absf(b) * 22.0 + (0.8 if signf(b) != signf(_was) and _was != 0.0 else 0.0)
		if cost < least - 0.3:
			least = cost
			_bend = b
			_room = INF if free >= far - 0.01 else free
	_was = _bend


## It won't go any further: which way back gets them out of there? (With the wheels left, straight or right, and then on to `aim`.)
func _way_back(aim: Vector3) -> void:
	var xf: Transform3D = v.global_transform
	var most_k := tan(0.6) / _base
	var best := -INF
	for far: float in [3.0, 5.0, 7.5]:
		for k: float in [0.0, -most_k, most_k]:
			var free := _clear(xf, k, -far, 5.0)
			if free < far - 0.3:
				continue
			var a := -k * far
			var f := -xf.basis.z
			var r := xf.basis.x
			var q := xf.origin - f * far if absf(k) < 0.004 else xf.origin + (f * sin(a) + r * (1.0 - cos(a))) / k
			var there := Transform3D(xf.basis.rotated(Vector3.UP, -a), q)
			var good := -far * 0.6 + randf() * minf(tries, 5)
			if goal.is_finite():
				var to := there.affine_inverse() * aim
				var turn := atan2(to.x, -to.z)
				var l := maxf(Vector2(to.x, to.z).length(), 1.5)
				good += _clear(there, clampf(2.0 * sin(turn) / l, -most_k, most_k) if absf(turn) < 1.45 else signf(turn) * most_k, clampf(l, 5.0, 12.0), 5.0) - absf(turn) * 2.5
			else:
				var most_ := 0.0
				for s: float in [-1.3, 0.0, -2.6]:
					most_ = maxf(most_, _drive_on(there, s, 14.0, 5.0, -far))
					if most_ > 13.9:
						break
				good += most_
			if good > best:
				best = good
				back = far
				_lock = signf(k)
	if best == -INF:
		back = 1.2               # (hemmed in: to and fro, then)
		_lock = -1.0 if randf() < 0.5 else 1.0
	_back_t = 0.0


## A step of it. `but`: the vehicle it's after (that one it needn't keep clear of).
func drive(dt: float, but = null) -> void:
	_tick += 1
	var went: float = (v.global_position - _at).length()
	_at = v.global_position
	if halt:
		v.throttle = 0.0 if absf(v.speed) < 0.5 else -signf(v.speed)
		v.steer_input = clampf(v.steer_input, -0.4, 0.4)
		v.handbrake = true
		want = 0.0
		stuck = 0.0
		return
	v.handbrake = false
	if back > 0.0:
		_back_t += dt
		if v.speed < 0.0:
			back -= went
		if _back_t > 3.5 or _back_t > 0.7 and v.speed > -0.25:
			back = 0.0
		v.throttle = -0.85
		v.steer_input = _lock
		return
	if _tick % 5 == 0:
		_look_round(but)
	want = most
	_would = most
	var aim := Vector3.INF
	var on := goal.is_finite()
	if on:
		aim = _straight()
	elif not path.is_empty():
		aim = _by_road()
	if not aim.is_finite():
		v.throttle = 0.0
		v.steer_input = 0.0
		return
	var to: Vector3 = v.global_transform.affine_inverse() * aim
	var a := atan2(to.x, -to.z)
	var l := maxf(Vector2(to.x, to.z).length(), 1.5)
	var fast := absf(v.speed)
	var most_k := _most_k(fast)
	var most_steer := atan(most_k * _base)
	# (if it's behind them: round, as tightly as it'll go)
	var round_ := absf(a) > 1.45
	var k := signf(a) * most_k if round_ else 2.0 * sin(a) / l
	if on:
		if _tick % 5 == 0:
			_feel(k, fast, most_k)
		_would = minf(_would, want)
		if _room < INF:
			want = minf(want, sqrt(2.0 * BRAKES * maxf(_room - 1.0, 0.0)))
		k += _bend
	# not faster than it can turn like that
	want = minf(want, 5.0 if round_ else maxf(sqrt(8.0 / maxf(absf(k), 0.01)), 4.0))
	v.steer_input = clampf(atan(_base * k) / most_steer, -1.0, 1.0)
	var e: float = want - v.speed
	v.throttle = clampf(e * 0.7, -1.0, 1.0) if absf(e) > 0.25 else 0.15
	if want < 0.4 and fast < 1.5:
		v.throttle = 0.0
		v.handbrake = true
	# stuck: back, and again
	_gone += went
	_gone_t += dt
	if _gone_t > 0.4:
		if _gone < 0.3 and _would > 1.5:
			stuck += _gone_t
		else:
			stuck = maxf(0.0, stuck - _gone_t * 2.0)
			if fast > 6.0:
				tries = 0
		_gone = 0.0
		_gone_t = 0.0
	if stuck > (0.35 if _dead_end else 0.7):
		stuck = 0.0
		tries += 1
		_way_back(aim)


func _by_road() -> Vector3:
	_where()
	var w := Roads.ways[path[leg]]
	var fast: float = absf(v.speed)
	# what the road does further on (and where they are: a bend isn't over till they're out of it)
	var was := ahead(-4.0)
	var dir := Vector3.ZERO
	var last := 0.0
	var at := 0.0
	for s: float in LOOK:
		var q := ahead(s)
		var d := q - was
		d.y = 0.0
		var l := d.length()
		if l > 0.4:
			d /= l
			if dir != Vector3.ZERO:
				var turn := dir.angle_to(d)
				if turn > 0.05:
					var m := CORNERS * (l + last) * 0.5 / turn
					want = minf(want, sqrt(m + 2.0 * BRAKES * maxf(at - 3.0, 0.0)))
			dir = d
			last = l
			was = q
		at = s
	_would = minf(_would, want)
	if _tick % 5 == 0:
		_choose(w)
	want = minf(want, _limit)
	return ahead(clampf(3.0 + fast * 0.6, 4.5, 17.0), shift)


## How much it can turn at that speed (1/m).
func _most_k(fast: float) -> float:
	return tan(clampf(atan(_base * lerpf(v.c_alat.x, v.c_alat.y, clampf((fast - 8.0) / 10.0, 0.0, 1.0)) / maxf(fast * fast, 0.01)), 0.1, 0.62)) / _base


## How far they'd get (`far` at most) from `xf` if they made for `off` of the lane: the car driven on in their heads, just as
## it'd really go. `_met`: how fast what stops them goes itself. (`from`: how far along the road that is from where they are.)
func _drive_on(xf: Transform3D, off: float, far: float, fast: float, from := 0.0) -> float:
	var up := Vector3(0, 0.62, 0)
	var p := xf.origin
	var f := -xf.basis.z
	f.y = 0.0
	f = f.normalized()
	var look := clampf(3.0 + fast * 0.6, 4.5, 17.0)
	var most_k := _most_k(fast)
	var last := p + f * (_long - 0.6) + up
	var last_r := Vector3(-f.z, 0.0, f.x)
	var n := maxi(ceili(far / 1.6), 4)
	var h := far / n
	var done := 0.0              # (looked at so far)
	for i in range(1, n + 1):
		var d := ahead(from + h * (i - 1) + look, off) - p
		d.y = 0.0
		var l := maxf(d.length(), 1.5)
		var sn := (f.x * d.z - f.z * d.x) / l
		var k := clampf(2.0 * sn / l, -most_k, most_k) if f.dot(d) > 0.12 * l else (most_k if sn > 0.0 else -most_k)
		f = f.rotated(Vector3.UP, -k * h * 0.5)
		p += f * h
		f = f.rotated(Vector3.UP, -k * h * 0.5)
		p.y = d.y + p.y
		if i % 2 == 0 or i == n:
			var nose := p + f * _long + up
			nose.y = lerpf(nose.y, ahead(from + h * i + _long, off).y + up.y, 0.7)
			var r := Vector3(-f.z, 0.0, f.x)
			var got := _gets(last, nose, last_r, r, h * i / maxf(fast, 5.0))
			if got < INF:
				return maxf(done + got - (0.6 if done == 0.0 else 0.0), 0.0)
			last = nose
			last_r = r
			done = h * i
	return far


## Which part of the road is free: the one they're on, if possible.
func _choose(w: Roads.Way) -> void:
	var fast: float = absf(v.speed)
	var far := clampf(6.0 + fast * 1.4, 7.0, 34.0)
	var best := shift
	var least := INF
	var room := far
	var slow := 0.0
	var alone: bool = w.twin < 0 and w.cross < 0 or w.half <= 2.5
	for s: float in SIDES:
		if alone and s < -0.1:
			continue
		_met = 0.0
		var cost := absf(s - side) * 0.25 + absf(s + 1.3) * 0.5 + (2.0 if s < -3.0 else 0.0) - (0.4 if s == shift else 0.0)
		if cost >= least:
			continue
		var free := _drive_on(v.global_transform, s, far, fast)
		cost += (far - free) * 1.4
		if cost < least:
			least = cost
			best = s
			room = free
			slow = _met
	shift = best
	_dead_end = room < 2.0 and slow == 0.0
	_limit = INF if room > far - 0.1 else sqrt(slow * slow + 2.0 * BRAKES * maxf(room - 1.2, 0.0))


## Off the road, or nearly there: straight at it.
func _straight() -> Vector3:
	var d: Vector3 = goal - v.global_position
	d.y = 0.0
	var l := d.length()
	want = minf(want, sqrt(goal_v.length_squared() + 2.0 * BRAKES * maxf(l - gap - _long, 0.0)))
	return goal
