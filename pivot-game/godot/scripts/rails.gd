## The island lines: a railway from Pivot Central to each island in the sea, over bridges of its own - white
## bows to the palms, stone arches to the snow, concrete to the volcano, a timber trestle to the Cove. Where
## they run is in rail_lines.gd (tools/make_isles.py), what they stand on in tools/make_rails.py, the stations in
## tools/make_stations.py. What drives on them: rail_traffic.gd. (The movers' own line to Crate Island is islands.gd's.)
extends RefCounted

const Arch = preload("res://scripts/arch.gd")
const Lines = preload("res://scripts/rail_lines.gd")
const Sites = preload("res://scripts/sites.gd")
const Places = preload("res://scripts/places.gd")

const Isle = preload("res://scripts/isle.gd")
const SEA := -1.2
const RAIL := 0.32                      # the rails' top, over the line
const CENTRAL := Vector3(318.0, 0.0, 107.0)
## line -> its station on the island: [which way it's turned, how many pieces its bridges are]
const ENDS := {"palm": [PI / 2, 11], "snow": [0.0, 6], "volcano": [0.0, 7], "cove": [PI, 9]}

## Which side of a train that comes in there the platform's on: -1 left, 1 right.
const ISLE_SIDE := {"palm": -1.0, "snow": -1.0, "volcano": 1.0, "cove": 1.0}
## Where the middle of the movers' boxcar stops: this far from the buffers in town, and on the islands (where there's
## nothing in front of its door).
const DOCK := 17.6
const ISLE_DOCK := {"palm": 17.6, "snow": 31.0, "volcano": 17.6, "cove": 19.4}

static var _dense: Dictionary = {}      # line -> [its points every metre, how far it leans there, how long it is]


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	# (nothing grows on the platforms, nor under what's low)
	Sites.clear(c, Rect2(288.0, 80.0, 54.0, 48.0))
	for k: String in ENDS:
		var end := at(k, length(k))
		var yaw: float = ENDS[k][0]
		var side := Basis(Vector3.UP, yaw)
		for q in 7:
			var p: Vector3 = end[0] + side * Vector3(-4.0 - 9.0 * q, 0.0, 0.0)
			Sites.clear(c, Rect2(p.x - 7.5, p.z - 7.5, 15.0, 15.0))
		for i in int(ENDS[k][1]):
			var n := "rl_%s_%d" % [k, i]
			if Arch.has(n):
				var e: Array = Arch.book(n).spots["at"][0]
				Arch.put(c, n, Vector3(e[0], e[1], e[2]))
	_docks(c)
	_channels(c)
	_station(c, "rs_central", CENTRAL, 0.0, rng, 60.0)
	for k: String in ENDS:
		var end: Vector3 = at(k, length(k))[0]
		_station(c, "rs_" + k, end, ENDS[k][0], rng, 70.0)
	# (what's carried there needs its room)
	for k: String in ["palmstop", "snowstop", "lavastop", "covestop"]:
		var p: Vector3 = Places.LIST[k][1]
		Sites.clear(c, Rect2(p.x - 6.0, p.z - 6.0, 12.0, 12.0))


## Where the movers' own train stands when a job goes to one of the islands by rail (or comes from there), and on
## which side the platform is; and at Pivot Central where the freight waits for it.
static func _docks(c: Dictionary) -> void:
	const PLATFORMS := {"palm": ["1", 95.4, 1.0, "Palm Point"], "snow": ["2", 95.9, -1.0, "Numb Toe Halt"], "volcano": ["4", 110.0, -1.0, "Hot Foot Station"], "cove": ["5", 123.1, 1.0, "The Cove"]}
	for k: String in PLATFORMS:
		var e: Array = PLATFORMS[k]
		var a := stand(k, DOCK, 1.0, -3.0, 3.0)
		var away := Vector3(0, 0, e[2])
		c["transport"]["c_" + k] = {"pos": a.origin, "yaw": -PI / 2, "line": k, "away": away, "name": "Pivot Central, Platform " + e[0], "cargo": Vector3(319.0, 1.45, e[1]),
			"spawn": Vector3(308.4, 1.45, e[1]), "face": Vector3(1, 0, 0), "lay": [-6.2, 6.2, -2.0, 1.4]}
		# (on the island it waits facing home; the platform's on the left of what comes in, or on the right)
		var b := stand(k, length(k) - float(ISLE_DOCK[k]), -1.0, -3.0, 3.0)
		var out: Vector3 = b.basis.x * (1.0 if ISLE_SIDE[k] < 0.0 else -1.0)
		c["transport"]["r_" + k] = {"pos": b.origin, "yaw": atan2(b.basis.z.x, b.basis.z.z), "line": k, "away": out.normalized(), "name": e[3]}


## Where ships get through under a line: a red one on the left of it, a green one on the right, before and behind.
static func _channels(c: Dictionary) -> void:
	const GAPS := [["cove", 582.0, 16.0], ["cove", 628.0, 16.0], ["volcano", 589.0, 16.0]]
	for g: Array in GAPS:
		var e := at(g[0], g[1])
		var on: Vector3 = (at(g[0], float(g[1]) + 2.0)[0] - e[0])
		on.y = 0.0
		on = on.normalized()
		var over := Vector3(-on.z, 0, on.x)
		for far: float in [-30.0, -13.0, 13.0, 30.0]:
			for s: float in [-1.0, 1.0]:
				# (seen from the city on their way out)
				var p: Vector3 = e[0] + over * far + on * s * float(g[2])
				if Isle.height(p.x, p.z) > -4.0:
					continue
				p.y = SEA
				Arch.put(c, "hy_buoy_r" if s * signf(over.x) < 0.0 else "hy_buoy_g", p, atan2(over.x, over.z))


static func _station(c: Dictionary, n: String, p: Vector3, yaw: float, rng: RandomNumberGenerator, reach: float) -> void:
	if not Arch.has(n):
		return
	var s := Arch.put(c, n, p, yaw)
	Sites.fill(c, s["spots"], p, reach, rng)


static func length(line: String) -> float:
	return Lines.LINES[line][0]


## The line `s` metres along: [where its bed is, how far it leans to the right].
static func at(line: String, s: float) -> Array:
	var d: Array = dense(line)
	var ps: PackedVector3Array = d[0]
	var ls: PackedFloat32Array = d[1]
	var n := ps.size()
	var i := clampi(int(floorf(s)), 0, n - 2)
	return [ps[i] + (ps[i + 1] - ps[i]) * (s - i), lerpf(ls[i], ls[i + 1], clampf(s - i, 0.0, 1.0))]


## How far along the line the spot nearest to `p` is; `hint`: about there (-1: anywhere).
static func near(line: String, p: Vector3, hint := -1.0) -> float:
	var ps: PackedVector3Array = dense(line)[0]
	var a := 0
	var b := ps.size() - 1
	if hint >= 0.0:
		a = clampi(int(hint) - 25, 0, b)
		b = clampi(int(hint) + 25, 0, b)
	var best := a
	var d := INF
	for i in range(a, b + 1):
		var e := Vector2(ps[i].x - p.x, ps[i].z - p.z).length_squared()
		if e < d:
			d = e
			best = i
	if hint >= 0.0 and d > 900.0:
		return near(line, p)
	var i := clampi(best, 1, ps.size() - 2)
	var dir := (ps[i + 1] - ps[i - 1]).normalized()
	return best + clampf((p - ps[best]).dot(dir), -1.0, 1.0)


## Where something on two bogies stands: its middle `s` metres along, facing on along the line (`way` 1) or back
## (-1), with its bogies `front` and `rear` metres from its middle (local z).
static func stand(line: String, s: float, way: float, front: float, rear: float) -> Transform3D:
	var a := at(line, s - way * front)
	var b := at(line, s - way * rear)
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var dir := (pa - pb).normalized()
	var lean := (float(a[1]) + float(b[1])) * 0.5 * way
	var right := dir.cross(Vector3.UP).normalized()
	var up := right.cross(dir)
	up = up * cos(lean) + right * sin(lean)
	var x := up.cross(-dir).normalized()
	return Transform3D(Basis(x, up, -dir), pb + dir * rear + Vector3(0, RAIL, 0))


## Its points a metre apart (the last ones straight on past the end).
static func dense(line: String) -> Array:
	if _dense.has(line):
		return _dense[line]
	var long: float = Lines.LINES[line][0]
	var raw := PackedFloat32Array(Lines.LINES[line][1])
	var n := raw.size() / 4
	var pt := func(i: int) -> Vector3:
		if i < 0:
			return Vector3(raw[0], raw[1], raw[2]) * 2.0 - Vector3(raw[4], raw[5], raw[6])
		if i >= n:
			i = n - 1
		return Vector3(raw[i * 4], raw[i * 4 + 1], raw[i * 4 + 2])
	var out := PackedVector3Array()
	var lean := PackedFloat32Array()
	for s in int(ceilf(long)) + 1:
		var i := mini(int(s / Lines.STEP), n - 2)
		var span := Lines.STEP if i < n - 2 else long - Lines.STEP * i
		var t := (s - Lines.STEP * i) / span
		var a: Vector3 = pt.call(i)
		var b: Vector3 = pt.call(i + 1)
		if i < n - 3:
			out.append(a.cubic_interpolate(b, pt.call(i - 1), pt.call(i + 2), t))
		else:
			out.append(a + (b - a) * t)
		lean.append(lerpf(raw[i * 4 + 3], raw[i * 4 + 7], t))
	_dense[line] = [out, lean, long]
	return _dense[line]
