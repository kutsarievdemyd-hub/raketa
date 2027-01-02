## The roads as a net: crossings, the lanes between them, and the ways across (links). The traffic drives on it
## (traffic.gd), and whoever wants to know how to get somewhere asks route(). It's the same net for everybody
## and every time: it's laid once, out of the streets the town was built with (c["streets"], c["corners"]) and
## the roads over land (isle.gd), and kept.
extends RefCounted

const Isle = preload("res://scripts/isle.gd")
const Lights = preload("res://scripts/lights.gd")

const LANE := 2.6          # a lane's middle from the middle of a street
const STOP := 11.0         # where they wait in town, from the middle of the crossing...
const LEAVE := 8.0         # ...and where a lane that leads away from it begins
const FAST := 9.6          # m/s in town: about 35 km/h
const GRIP := 3.3          # m/s²: how fast a driver who's in no hurry takes a bend
const EASE := 2.2          # m/s²: how early they begin to slow down for one
const CLOSE := 2.45        # links that come nearer to each other than this are in each other's way
const CELL := 32.0

## Roads over land that are fit for cars: [island, name, m/s].
const LAND := [["country", "Route 66 and a half", 21.0], ["country", "Lower Backache Rd", 14.0], ["country", "Lakeside Dr", 15.0],
	["country", "Windy Lane", 8.0], ["country", "Splinter Track", 8.0], ["country", "Stargazer Track", 7.5],
	["snow", "Black Ice Rd", 10.5], ["volcano", "Hot Foot Rd", 12.0], ["cove", "Lighthouse Rd", 9.5], ["cove", "Gull Loop", 7.5],
	# (these lead to one place only: no traffic ever takes them, but whoever asks for the way there is told)
	["cove", "Foghorn Path", 7.0], ["cove", "Wreckers' Way", 7.0], ["cove", "Stool Trail", 5.0],
	["palm", "Sunburn Blvd", 14.0],
	["home", "Upper Crust Dr", 11.0], ["home", "Sourdough Ln", 8.5], ["home", "Rolling Dough Rd", 8.0], ["home", "Hitchhiker Rd", 10.5], ["home", "Long Haul Rd", 11.0],
	# (and the drives without a name, to the farms, the camp, the quarry, the diner...)
	["country", "", 6.5]]


class Cross extends RefCounted:
	var no := 0
	var at := Vector3.ZERO
	var out := PackedInt32Array()       # the lanes that lead away from it
	var into := PackedInt32Array()      # and those that lead to it
	var links := PackedInt32Array()
	var stop := STOP
	var leave := LEAVE
	var arms := 0
	var street := false                 # (streets that cross at right angles, with kerbs)
	var lit := -1.0                     # it has traffic lights: how far they lag behind the others' (s, lights.gd)
	var town := ""


class Way extends RefCounted:
	var no := 0
	var line := PackedVector3Array()
	var cum := PackedFloat32Array()
	var long := 0.0
	var fast := FAST
	var pace := PackedFloat32Array()    # how fast at each of its points (when it winds)
	var from := -1                      # a lane: the crossings at its ends; a link: the lanes
	var to := -1
	var twin := -1                      # the lane the other way
	var links := PackedInt32Array()     # a lane: how it may go on
	var cross := -1                     # a link: the crossing it leads across
	var turn := 0.0                     # a link: how far it turns (right is more than 0)
	var foes := PackedInt32Array()      # a link: the ones that are in its way
	var name := ""
	var half := LANE
	var dirt := false
	var ew := false                     # a lane: it comes to its crossing along x (that's which lights count)
	var quiet := false                  # (somebody's moving house there: few take it)
	var closed := false                 # (road works: nobody does)
	var sides := PackedVector3Array()   # what's on the right at each of its points
	var d := Vector3.ZERO               # a straight one: the way it goes, and what's on its right
	var side := Vector3.ZERO

	## Where you are `u` metres along it, and (x) between which two of its points (`k`: a guess).
	func at(u: float, k := 0) -> Vector3:
		var n := line.size()
		if u <= 0.0 or n < 2:
			return line[0]
		if u >= long:
			return line[n - 1]
		k = seg(u, k)
		var a := cum[k]
		var b := cum[k + 1]
		return line[k].lerp(line[k + 1], (u - a) / maxf(b - a, 0.0001))

	func seg(u: float, k := 0) -> int:
		var n := cum.size()
		if n < 3:
			return 0
		k = clampi(k, 0, n - 2)
		while k > 0 and cum[k] > u:
			k -= 1
		while k < n - 2 and cum[k + 1] <= u:
			k += 1
		return k

	## (its direction there)
	func dir(u: float, k := 0) -> Vector3:
		k = seg(clampf(u, 0.0, long), k)
		return (line[k + 1] - line[k]).normalized()

	func measure() -> void:
		cum.resize(line.size())
		cum[0] = 0.0
		for i in range(1, line.size()):
			cum[i] = cum[i - 1] + line[i].distance_to(line[i - 1])
		long = cum[cum.size() - 1]
		var e := line[line.size() - 1] - line[line.size() - 2]
		ew = absf(e.x) > absf(e.z)
		if line.size() == 2:
			d = e.normalized()
			side = Vector3(-d.z, 0, d.x).normalized()
			return
		var n := line.size()
		var round_ := line[0].distance_squared_to(line[n - 1]) < 0.01
		sides.resize(n)
		for i in n:
			var a := line[i - 1] if i > 0 else line[n - 2] if round_ else line[0]
			var b := line[i + 1] if i < n - 1 else line[1] if round_ else line[n - 1]
			var t := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
			sides[i] = Vector3(-t.z, 0, t.x)


static var crosses: Array[Cross] = []
static var ways: Array[Way] = []           # the lanes first, then the links
static var lanes := 0
static var _star: AStar3D
static var _cells: Dictionary = {}         # Vector2i -> [lane, which piece of it]
static var _laid := false


static func ready() -> bool:
	return _laid


# ------------------------------------------------------------------ laying them

## `c`: what the town was built with (city.gd).
static func lay(c: Dictionary) -> void:
	if _laid:
		return
	crosses = []
	ways = []
	_cells = {}
	var at := {}                 # where a crossing is -> its number
	var stretches: Array = []    # [from, to, its middle line, half of what's between the lanes, m/s, name, dirt?]
	for k: Array in c["corners"]:
		var x := _cross(Vector3((k[0] as Vector2).x, k[1], (k[0] as Vector2).y))
		x.street = true
		x.town = _town_at(x.at)
		at[Vector2i((k[0] as Vector2).round())] = x.no
	for s: Array in c["streets"]:
		var a: int = at[Vector2i((s[0] as Vector2).round())]
		var b: int = at[Vector2i((s[1] as Vector2).round())]
		stretches.append([a, b, PackedVector3Array([crosses[a].at, crosses[b].at]), LANE, FAST, "", false])
	for r: Array in LAND:
		for l: Dictionary in Isle.book(r[0]).lines:
			if l["name"] == r[1] and l["sort"] != "piste":
				if r[1] == "":
					l = l.duplicate()
					l["name"] = "a drive"          # (or they'd pass for a street in town)
				_join(stretches, l, r[2], r[0])
	for x in crosses:
		x.arms = 0
	for s: Array in stretches:
		crosses[s[0]].arms += 1
		crosses[s[1]].arms += 1
	for s: Array in stretches:
		var one := _lane(s, false)
		var two := _lane(s, true)
		if one == null or two == null:
			continue
		one.twin = two.no
		two.twin = one.no
	lanes = ways.size()
	var known := {}              # (crossings that look alike have the same quarrels)
	for x in crosses:
		_links(x, known)
	_star = AStar3D.new()
	for i in lanes:
		_star.add_point(i, ways[i].line[0], maxf(0.3, FAST / ways[i].fast))
		_file(ways[i])
	for i in range(lanes, ways.size()):
		_star.connect_points(ways[i].from, ways[i].to, false)
	# in the big town they take turns: the lights of neighbours change one after the other, so that whoever keeps going at
	# the right speed has green all the way
	var lamps := {}
	for e: Array in c.get("lamps", []):
		lamps[e[2]] = true
	for x in crosses:
		if lamps.has(Vector2(x.at.x, x.at.z).round()):
			x.lit = fposmod(roundf((x.at.x + x.at.z) / 64.0) * -6.5, Lights.CYCLE)
	for p: Vector3 in c.get("quiet", []):
		for i in lanes:
			var w := ways[i]
			if Geometry3D.get_closest_point_to_segment(p, w.line[0], w.line[w.line.size() - 1]).distance_to(p) < 16.0 and w.long < 80.0:
				w.quiet = true
	for p: Vector3 in c.get("closed", []):
		var on := nearest(p, 3.0)
		if not on.is_empty():
			(on[0] as Way).closed = true
			_star.set_point_disabled((on[0] as Way).no)
	_laid = true


static func _town_at(p: Vector3) -> String:
	if p.x < -300.0 and p.z > -300.0:
		return "country"
	if p.z < -300.0:
		return "snow" if p.x > 300.0 else "palm"
	if p.x > 342.0 and p.x < 560.0 and p.z < 540.0 or p.x > 340.0 and p.x < 870.0 and p.z > 240.0 and p.z < 540.0 or p.x > 230.0 and p.z < -135.0:
		return "hills"
	if p.x > 440.0:
		return "crate" if p.z < 400.0 else "lava"
	return "cove" if p.z > 600.0 else "city"


static func _cross(p: Vector3) -> Cross:
	var x := Cross.new()
	x.no = crosses.size()
	x.at = p
	crosses.append(x)
	return x


## A road over land: its ends go to the nearest crossing, or to the nearest road (which gets a new one there).
static func _join(stretches: Array, l: Dictionary, fast: float, town: String) -> void:
	var line: PackedVector3Array = (l["line"] as PackedVector3Array).duplicate()
	var half: float = minf(float(l["wide"]) * 0.5, LANE)
	var dirt: bool = l["sort"] == "dirt"
	if l["closed"]:
		var x := _cross(line[0])
		x.stop = 1.0
		x.leave = 1.0
		x.town = town
		# (in two halves, so that no lane ends where it begins)
		var m := line.size() / 2
		var y := _cross(line[m])
		y.stop = 1.0
		y.leave = 1.0
		y.town = x.town
		stretches.append([x.no, y.no, line.slice(0, m + 1), half, fast, l["name"], dirt])
		stretches.append([y.no, x.no, line.slice(m), half, fast, l["name"], dirt])
		return
	var a := _end(stretches, line[0], town)
	var b := _end(stretches, line[line.size() - 1], town)
	line.insert(0, crosses[a].at)
	line.append(crosses[b].at)
	# (what's on the way back to a crossing that the road already passed goes)
	while line.size() > 3 and (line[1] - line[0]).dot(line[2] - line[1]) < 0.0:
		line.remove_at(1)
	while line.size() > 3 and (line[line.size() - 1] - line[line.size() - 2]).dot(line[line.size() - 2] - line[line.size() - 3]) < 0.0:
		line.remove_at(line.size() - 2)
	stretches.append([a, b, line, half, fast, l["name"], dirt])


static func _end(stretches: Array, p: Vector3, town: String) -> int:
	var best := -1
	var best_d := 15.0
	for x in crosses:
		var d := Vector2(x.at.x - p.x, x.at.z - p.z).length()
		if d < best_d:
			best_d = d
			best = x.no
	if best >= 0:
		return best
	var road := -1
	var piece := 0
	var spot := Vector3.ZERO
	best_d = 12.0
	for i in stretches.size():
		var line: PackedVector3Array = stretches[i][2]
		for k in line.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(p, line[k], line[k + 1])
			var d := Vector2(q.x - p.x, q.z - p.z).length()
			if d < best_d:
				best_d = d
				road = i
				piece = k
				spot = q
	if road < 0:
		var y := _cross(p)          # (it ends there)
		y.stop = 2.0
		y.leave = 2.0
		y.town = town
		return y.no
	var s: Array = stretches[road]
	var x := _cross(spot)
	x.town = town
	x.stop = (HW_OF(s[3])) + 3.4
	x.leave = (HW_OF(s[3])) + 1.8
	var line: PackedVector3Array = s[2]
	var one := line.slice(0, piece + 1)
	one.append(spot)
	var two := line.slice(piece + 1)
	two.insert(0, spot)
	var last: int = s[1]
	s[1] = x.no
	s[2] = one
	stretches.append([x.no, last, two, s[3], s[4], s[5], s[6]])
	return x.no


## (how wide half of a road is whose lanes are this far from its middle)
static func HW_OF(half: float) -> float:
	return 6.0 if half >= LANE - 0.01 else half * 2.0


## One lane of a stretch, there or back: on the right of its middle, from crossing to crossing.
static func _lane(s: Array, back: bool) -> Way:
	var line: PackedVector3Array = (s[2] as PackedVector3Array).duplicate()
	if back:
		line.reverse()
	var a: Cross = crosses[s[1] if back else s[0]]
	var b: Cross = crosses[s[0] if back else s[1]]
	line = _cut(line, a.leave if a.arms > 1 else 3.0, b.stop if b.arms > 1 else 3.0)
	if line.size() < 2:
		return null
	var w := Way.new()
	w.no = ways.size()
	w.from = a.no
	w.to = b.no
	w.half = s[3]
	w.fast = s[4]
	w.name = s[5]
	w.dirt = s[6]
	var n := line.size()
	for k in n:
		var d := (line[mini(k + 1, n - 1)] - line[maxi(k - 1, 0)])
		d.y = 0.0
		d = d.normalized()
		w.line.append(line[k] + Vector3(-d.z, 0, d.x) * w.half)
	w.measure()
	if n > 2:
		_wind(w)
	a.out.append(w.no)
	b.into.append(w.no)
	ways.append(w)
	return w


## `line` without its first `a` metres and its last `b`.
static func _cut(line: PackedVector3Array, a: float, b: float) -> PackedVector3Array:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	if total < a + b + 1.0:
		return PackedVector3Array()
	var out := PackedVector3Array()
	var s := 0.0
	for i in range(1, line.size()):
		var p := line[i - 1]
		var q := line[i]
		var d := p.distance_to(q)
		if d < 0.0001:
			continue
		var s1 := s + d
		if s1 > a and out.is_empty():
			out.append(p.lerp(q, clampf((a - s) / d, 0.0, 1.0)))
		if not out.is_empty():
			if s1 >= total - b:
				var e := p.lerp(q, clampf((total - b - s) / d, 0.0, 1.0))
				if e.distance_to(out[out.size() - 1]) > 0.02:
					out.append(e)
				break
			if q.distance_to(out[out.size() - 1]) > 0.02:
				out.append(q)
		s = s1
	return out


## How fast each bend of a road can be taken, and that one brakes before it.
static func _wind(w: Way, grip := GRIP, ease_ := EASE) -> void:
	var n := w.line.size()
	w.pace.resize(n)
	for k in n:
		var a := w.line[maxi(0, k - 2)]
		var b := w.line[k]
		var e := w.line[mini(n - 1, k + 2)]
		var bend := absf((b - a).signed_angle_to(e - b, Vector3.UP)) if a != b and b != e else 0.0
		var r := (a.distance_to(b) + b.distance_to(e)) * 0.5 / maxf(bend, 0.0005)
		w.pace[k] = minf(w.fast, sqrt(grip * r))
	for k in range(n - 2, -1, -1):
		w.pace[k] = minf(w.pace[k], sqrt(w.pace[k + 1] * w.pace[k + 1] + 2.0 * ease_ * w.line[k].distance_to(w.line[k + 1])))


# ------------------------------------------------------------------ across the crossings

static func _links(x: Cross, known: Dictionary) -> void:
	for i in x.into:
		for o in x.out:
			if ways[i].twin == o and x.arms > 1:
				continue          # (nobody turns round in the middle of a crossing)
			_link(x, ways[i], ways[o])
	# who's in whose way?
	var key := ""
	for l in x.links:
		var w: Way = ways[l]
		key += "%d,%d,%d,%d;" % [roundi((w.line[0].x - x.at.x) * 4.0), roundi((w.line[0].z - x.at.z) * 4.0), roundi((w.line[w.line.size() - 1].x - x.at.x) * 4.0), roundi((w.line[w.line.size() - 1].z - x.at.z) * 4.0)]
	if known.has(key):
		var was: Array = known[key]
		for i in x.links.size():
			for j: int in was[i]:
				ways[x.links[i]].foes.append(x.links[j])
		return
	var list: Array = []
	var dots: Array = []
	for l in x.links:
		list.append([])
		var w: Way = ways[l]
		var some := PackedVector2Array()
		var u := 0.0
		while u < w.long:
			var p := w.at(u)
			some.append(Vector2(p.x, p.z))
			u += 1.4
		var e := w.line[w.line.size() - 1]
		some.append(Vector2(e.x, e.z))
		dots.append(some)
	for i in x.links.size():
		for j in i:
			if ways[x.links[i]].from == ways[x.links[j]].from:
				continue
			if _meet(dots[i], dots[j]):
				list[i].append(j)
				list[j].append(i)
				ways[x.links[i]].foes.append(x.links[j])
				ways[x.links[j]].foes.append(x.links[i])
	known[key] = list


static func _meet(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for p in a:
		for q in b:
			if p.distance_squared_to(q) < CLOSE * CLOSE:
				return true
	return false


## From the end of one lane to the beginning of another: straight on, or straight, round and straight.
static func _link(x: Cross, a: Way, b: Way) -> void:
	var p0 := a.line[a.line.size() - 1]
	var p1 := b.line[0]
	var d0 := (p0 - a.line[a.line.size() - 2])
	var d1 := (b.line[1] - p1)
	d0.y = 0.0
	d1.y = 0.0
	d0 = d0.normalized()
	d1 = d1.normalized()
	var w := Way.new()
	w.no = ways.size()
	w.from = a.no
	w.to = b.no
	w.cross = x.no
	w.half = a.half
	w.dirt = a.dirt or b.dirt
	w.turn = -d0.signed_angle_to(d1, Vector3.UP)
	w.fast = minf(a.fast, b.fast)
	w.line.append(p0)
	if a.twin == b.no:
		# (the end of the road: round and back)
		var mid := (p0 + p1) * 0.5
		var r := p0.distance_to(p1) * 0.5
		var side := (p0 - mid).normalized()
		for k in range(1, 8):
			var t := PI * k / 8.0
			w.line.append(mid + side * cos(t) * r + d0 * sin(t) * r)
		w.fast = 2.6
	elif absf(w.turn) > 0.16:
		# where the two would meet, and as wide a bend as there's room for
		var f := Vector2(d0.x, d0.z)
		var g := Vector2(d1.x, d1.z)
		var hit = Geometry2D.line_intersects_line(Vector2(p0.x, p0.z), f, Vector2(p1.x, p1.z), g)
		var ok := false
		if hit != null:
			var m: Vector2 = hit
			var t0 := (m - Vector2(p0.x, p0.z)).dot(f)
			var t1 := (Vector2(p1.x, p1.z) - m).dot(g)
			if t0 > 0.5 and t1 > 0.5:
				ok = true
				var tan_ := tan(absf(w.turn) * 0.5)
				var most := 6.0 if w.turn > 0.0 else 8.6
				var r := minf(most if x.street else 24.0, minf(t0, t1) / maxf(tan_, 0.001))
				var cut := r * tan_
				var y := (p0.y + p1.y) * 0.5
				var s := Vector3(m.x, y, m.y) - d0 * cut
				var e := Vector3(m.x, y, m.y) + d1 * cut
				var steps := clampi(int(ceil(absf(w.turn) / 0.2)), 3, 9)
				var into := Vector3(-d0.z, 0, d0.x) * signf(w.turn)
				var hub := s + into * r
				for k in steps + 1:
					w.line.append(hub + (-into).rotated(Vector3.UP, -w.turn * k / steps) * r)
				w.line[w.line.size() - 1] = e
				w.fast = minf(w.fast, sqrt(GRIP * r))
		if not ok:
			_bow(w, p0, d0, p1, d1)
	elif absf((p1 - p0).dot(Vector3(-d0.z, 0, d0.x))) > 0.3:
		_bow(w, p0, d0, p1, d1)
	w.line.append(p1)
	# (no two points in the same place)
	var clean := PackedVector3Array([w.line[0]])
	for k in range(1, w.line.size()):
		if w.line[k].distance_to(clean[clean.size() - 1]) > 0.05:
			clean.append(w.line[k])
	if clean.size() < 2:
		clean.append(clean[0] + d0 * 0.1)
	# (and level with the road at both its ends)
	var long := 0.0
	for k in range(1, clean.size()):
		long += clean[k].distance_to(clean[k - 1])
	var s := 0.0
	for k in clean.size():
		if k > 0:
			s += clean[k].distance_to(clean[k - 1])
		clean[k].y = lerpf(p0.y, p1.y, s / maxf(long, 0.01))
	w.line = clean
	w.measure()
	x.links.append(w.no)
	a.links.append(w.no)
	ways.append(w)


static func _bow(w: Way, p0: Vector3, d0: Vector3, p1: Vector3, d1: Vector3) -> void:
	var h := p0.distance_to(p1) * 0.4
	for k in range(1, 7):
		var t := k / 7.0
		w.line.append(p0.bezier_interpolate(p0 + d0 * h, p1 - d1 * h, p1, t))
	w.fast = minf(w.fast, 6.0 + 6.0 * (1.0 - minf(1.0, absf(w.turn) / 1.2)))


# ------------------------------------------------------------------ finding the way

static func _file(w: Way) -> void:
	for k in w.line.size() - 1:
		var a := w.line[k]
		var b := w.line[k + 1]
		var n := int(a.distance_to(b) / CELL) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var q := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
			if not _cells.has(q):
				_cells[q] = []
			var list: Array = _cells[q]
			if list.is_empty() or list[list.size() - 1] != [w.no, k]:
				list.append([w.no, k])


## The lane nearest to `p`, no further than `reach` from it: [lane, how far along it, how far away], or []. With a
## `heading` one that leads that way, if there are two.
static func nearest(p: Vector3, reach := 30.0, heading := Vector3.ZERO) -> Array:
	var best: Array = []
	var best_d := reach
	var r := ceili(reach / CELL)
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for x in range(c.x - r, c.x + r + 1):
		for z in range(c.y - r, c.y + r + 1):
			for e: Array in _cells.get(Vector2i(x, z), []):
				var w: Way = ways[e[0]]
				var a := w.line[e[1]]
				var b := w.line[e[1] + 1]
				var q := Geometry3D.get_closest_point_to_segment(p, a, b)
				var d := Vector2(q.x - p.x, q.z - p.z).length() + absf(q.y - p.y) * 0.5
				if heading != Vector3.ZERO and (b - a).dot(heading) < 0.0:
					d += 5.0
				if d < best_d:
					best_d = d
					best = [w, w.cum[e[1]] + a.distance_to(q), d]
	return best


## The lanes from lane `a` to lane `b`, both of them included (nothing if there's no way).
static func route(a: int, b: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if _star == null:
		return out
	for i in _star.get_id_path(a, b):
		out.append(i)
	return out


## The way by road from `from` to `to`, as points (nothing: there's none, or no road near enough). `heading`: which
## way they're facing already.
static func path(from: Vector3, to: Vector3, heading := Vector3.ZERO, reach := 140.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	if not ready():
		return out
	from.y = maxf(from.y, Isle.height(from.x, from.z))
	to.y = maxf(to.y, Isle.height(to.x, to.z))
	var b := nearest(to, reach)
	if b.is_empty():
		return out
	# (either way along the road one's on: whichever gets there sooner)
	var best := INF
	for side: Vector3 in ([heading] if heading != Vector3.ZERO else [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]):
		var a := nearest(from, reach, side)
		if a.is_empty():
			continue
		for turn in 2:
			var end: Way = b[0] if turn == 0 else (ways[b[0].twin] if b[0].twin >= 0 else null)
			if end == null:
				continue
			var upto: float = b[1] if turn == 0 else end.long - float(b[1])
			var bits: Array = []         # [way, from, to]
			if a[0] == end and upto >= float(a[1]):
				bits = [[end, a[1], upto]]
			else:
				var r := route(a[0].no, end.no)
				if r.size() < 2:
					continue
				bits.append([a[0], a[1], a[0].long])
				for i in range(1, r.size()):
					var l := link(r[i - 1], r[i])
					if l >= 0:
						bits.append([ways[l], 0.0, ways[l].long])
					bits.append([ways[r[i]], 0.0, ways[r[i]].long if i < r.size() - 1 else upto])
			var long := 0.0
			for e: Array in bits:
				long += float(e[2]) - float(e[1])
			if long >= best:
				continue
			best = long
			out = PackedVector3Array()
			for e: Array in bits:
				out.append_array(_cut(e[0].line, e[1], maxf(0.0, e[0].long - float(e[2]))))
	return out


static func link(a: int, b: int) -> int:
	for l in ways[a].links:
		if ways[l].to == b:
			return l
	return -1


## The lanes that begin at a crossing of `town` (and the names of the roads they belong to, if `named`).
static func lanes_of(town: String, named := "") -> Array:
	var out: Array = []
	for i in lanes:
		var w := ways[i]
		if w.links.is_empty() or w.closed or crosses[w.to].arms < 2:
			continue          # (nobody lives at the end of a dead end)
		if w.name == named if named != "" else crosses[w.from].town == town and w.name == "":
			out.append(i)
	return out


## A lane of its own that goes round and round (`pts`: closed), with no crossing on it.
static func ring(pts: PackedVector3Array, fast: float, grip := 0.0) -> int:
	for i in range(ways.size() - 1, -1, -1):
		if ways[i].from >= 0 or ways[i].to >= 0:
			break
		if ways[i].line.size() == pts.size() and ways[i].line[0].is_equal_approx(pts[0]):
			return i          # (that one was there already, in the last town)
	var w := Way.new()
	w.no = ways.size()
	w.line = pts
	w.fast = fast
	w.half = 2.0                 # (one lane, and somebody parked beside it)
	w.measure()
	if grip > 0.0:
		_wind(w, grip, 3.0)
	ways.append(w)
	return w.no


## A drive that ends where it began: ways, a lane and a link in turn. `n`: how many lanes before heading home.
static func tour(start: int, n: int, rng: RandomNumberGenerator, big := false) -> PackedInt32Array:
	for attempt in 6:
		var list := PackedInt32Array([start])
		var been := {start: true}
		var at := start
		for i in n:
			var picks: Array = []
			var sum := 0.0
			for l in ways[at].links:
				var w: Way = ways[l]
				var to: Way = ways[w.to]
				if crosses[to.to].arms < 2 or to.closed or (to.dirt and big) or to.no == start:
					continue
				var much := 5.0 if absf(w.turn) < 0.5 else 3.0 if w.turn > 0.0 else 2.4
				if been.has(to.no):
					much *= 0.15
				if to.quiet:
					much *= 0.06
				if to.long > 600.0:
					much *= 0.4
				if to.twin >= 0 and been.has(to.twin):
					much *= 0.6
				picks.append([l, much])
				sum += much
			if picks.is_empty():
				break
			var r := rng.randf() * sum
			var one: int = picks[picks.size() - 1][0]
			for p: Array in picks:
				r -= float(p[1])
				if r <= 0.0:
					one = p[0]
					break
			at = ways[one].to
			been[at] = true
			list.append(one)
			list.append(at)
		# and home
		var home := route(at, start)
		if home.size() < 2:
			continue
		for i in range(1, home.size()):
			list.append(link(home[i - 1], home[i]))
			if i < home.size() - 1:
				list.append(home[i])
		return list
	return PackedInt32Array()


## Everything as text, for a picture of it.
static func dump() -> Array:
	var out: Array = []
	for w in ways:
		var pts: Array = []
		for p in w.line:
			pts.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])
		out.append({"no": w.no, "from": w.from, "to": w.to, "link": w.cross >= 0, "cross": w.cross, "fast": w.fast, "turn": w.turn, "foes": Array(w.foes), "line": pts, "name": w.name, "pace": Array(w.pace)})
	return out
