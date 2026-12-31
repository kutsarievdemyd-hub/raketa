## The island lines: a railway from Pivot Central to each island in the sea, over bridges of its own - white
## bows to the palms, stone arches to the snow, concrete to the volcano, a timber trestle to the Cove. Where
## they run is in rail_lines.gd (tools/make_isles.py), what they stand on in tools/make_rails.py, the stations in
## tools/make_stations.py. What drives on them: rail_traffic.gd. (The movers' own line to Crate Island is islands.gd's.)
extends RefCounted

const Arch = preload("res://scripts/arch.gd")
const Lines = preload("res://scripts/rail_lines.gd")
const Sites = preload("res://scripts/sites.gd")

const RAIL := 0.32                      # the rails' top, over the line
const CENTRAL := Vector3(318.0, 0.0, 107.0)
## line -> its station on the island: [which way it's turned, how many pieces its bridges are]
const ENDS := {"palm": [PI / 2, 11], "snow": [0.0, 6], "volcano": [0.0, 7], "cove": [PI, 9]}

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
	_station(c, "rs_central", CENTRAL, 0.0, rng, 60.0)
	for k: String in ENDS:
		var end: Vector3 = at(k, length(k))[0]
		_station(c, "rs_" + k, end, ENDS[k][0], rng, 70.0)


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
