## Paint on the ground: lines, dashes, arcs, boxes, hatching, letters - and tyre marks and oil. It
## all ends up in one mesh (paint.gdshader). Points are Vector2(x, z), angles as on a map that has
## north (-z) up: 0 is along +x, a quarter turn is +z.
extends RefCounted

const Skins = preload("res://scripts/skins.gd")

const ASPHALT := 1.0
const CONCRETE := 0.75
const RUBBER := 0.5
const OIL := 0.25
# (on asphalt; for the last three the colour's red says how dark)
const PATCH := 0.875
const TAR := 0.625
const TRACK := 0.375
const STAIN := 0.125
const CRACK := 0.0
const WHITE := Color("#F2F2EC")
const YELLOW := Color("#F4B81C")
const RED := Color("#C8342C")
const BLACK := Color("#17181B")
const BLUE := Color("#2F6FB5")

## Letters and numbers as strokes on a grid of 4 by 6.
const GLYPHS := {
	"0": [[1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0]], "1": [[0.8, 4.8, 2, 6, 2, 0]], "2": [[0, 5, 1, 6, 3, 6, 4, 5, 4, 4, 0, 0, 4, 0]],
	"3": [[0, 5, 1, 6, 3, 6, 4, 5, 4, 4, 3, 3, 4, 2, 4, 1, 3, 0, 1, 0, 0, 1], [1.4, 3, 3, 3]], "4": [[3, 0, 3, 6, 0, 2, 4, 2]],
	"5": [[4, 6, 0, 6, 0, 3.5, 3, 3.5, 4, 2.5, 4, 1, 3, 0, 1, 0, 0, 1]], "6": [[4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0, 3, 0, 4, 1, 4, 2.5, 3, 3.5, 0, 3.5]],
	"7": [[0, 6, 4, 6, 1.5, 0]], "8": [[1, 3, 0, 4, 0, 5, 1, 6, 3, 6, 4, 5, 4, 4, 3, 3, 1, 3, 0, 2, 0, 1, 1, 0, 3, 0, 4, 1, 4, 2, 3, 3]],
	"9": [[0, 1, 1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 3.5, 1, 2.5, 4, 2.5]],
	"A": [[0, 0, 0, 4, 2, 6, 4, 4, 4, 0], [0, 2, 4, 2]], "B": [[0, 0, 0, 6, 3, 6, 4, 5, 4, 4, 3, 3, 0, 3], [3, 3, 4, 2, 4, 1, 3, 0, 0, 0]],
	"C": [[4, 1, 3, 0, 1, 0, 0, 1, 0, 5, 1, 6, 3, 6, 4, 5]], "D": [[0, 0, 0, 6, 2.5, 6, 4, 4.5, 4, 1.5, 2.5, 0, 0, 0]], "E": [[4, 6, 0, 6, 0, 0, 4, 0], [0, 3, 3, 3]],
	"F": [[4, 6, 0, 6, 0, 0], [0, 3, 3, 3]], "G": [[4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0, 3, 0, 4, 1, 4, 3, 2, 3]], "H": [[0, 0, 0, 6], [4, 0, 4, 6], [0, 3, 4, 3]],
	"I": [[2, 0, 2, 6]], "J": [[0, 1, 1, 0, 2, 0, 3, 1, 3, 6]], "K": [[0, 0, 0, 6], [4, 6, 0, 2.6], [1.4, 3.8, 4, 0]], "L": [[0, 6, 0, 0, 4, 0]],
	"M": [[0, 0, 0, 6, 2, 3, 4, 6, 4, 0]], "N": [[0, 0, 0, 6, 4, 0, 4, 6]], "O": [[1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0]],
	"P": [[0, 0, 0, 6, 3, 6, 4, 5, 4, 4, 3, 3, 0, 3]], "Q": [[1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0], [2.4, 1.8, 4.2, -0.2]],
	"R": [[0, 0, 0, 6, 3, 6, 4, 5, 4, 4, 3, 3, 0, 3], [2, 3, 4, 0]], "S": [[0, 1, 1, 0, 3, 0, 4, 1, 4, 2, 3, 3, 1, 3, 0, 4, 0, 5, 1, 6, 3, 6, 4, 5]],
	"T": [[0, 6, 4, 6], [2, 6, 2, 0]], "U": [[0, 6, 0, 1, 1, 0, 3, 0, 4, 1, 4, 6]], "V": [[0, 6, 2, 0, 4, 6]], "W": [[0, 6, 1, 0, 2, 4, 3, 0, 4, 6]],
	"X": [[0, 0, 4, 6], [0, 6, 4, 0]], "Y": [[0, 6, 2, 3, 4, 6], [2, 3, 2, 0]], "Z": [[0, 6, 4, 6, 0, 0, 4, 0]], "-": [[0.6, 3, 3.4, 3]], ">": [[0.5, 5, 3.5, 3, 0.5, 1]], "!": [[2, 6, 2, 1.9], [2, 0.6, 2, 0]]}

static var _mats: Dictionary = {}

var _v := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()
var _w := PackedFloat32Array()       # for each corner: which way it's wide, and half how much (paint.gdshader)
var y := 0.045


## `tint`: that of the asphalt it lies on, `grime`: of that too.
static func material(tint := Color(0.62, 0.62, 0.64), grime := 0.8) -> ShaderMaterial:
	var key := "%s %s" % [tint.to_html(), grime]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/paint.gdshader")
		Skins.outfit(m)
		m.set_shader_parameter("asphalt", float(Skins.layer("asphalt")))
		m.set_shader_parameter("concrete", float(Skins.layer("concrete")))
		m.set_shader_parameter("asphalt_tint", tint)
		m.set_shader_parameter("grime", 0.25 + 0.75 * grime)
		_mats[key] = m
	return _mats[key]


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, on: float) -> void:
	var n := _v.size()
	var q := Color(col, on)
	var ring := [a, b, c, d]
	# (clockwise seen from above is the front)
	var turn := (b - a).cross(c - a) + (c - a).cross(d - a)
	if turn < 0.0:
		ring = [b, a, d, c]
	# (across whichever way it's narrower)
	var short: bool = (ring[0] as Vector2).distance_squared_to(ring[1]) <= (ring[1] as Vector2).distance_squared_to(ring[2])
	for k in 4:
		_v.append(Vector3(ring[k].x, y, ring[k].y))
		_c.append(q)
		var o: Vector2 = ring[k] - ring[[1, 0, 3, 2][k] if short else [3, 2, 1, 0][k]]
		var l := o.length()
		_w.append_array([o.x / maxf(l, 0.001), o.y / maxf(l, 0.001), l * 0.5] if l < 1.3 else [0.0, 0.0, 0.0])
	for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_uv.append(e)
	_i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func line(a: Vector2, b: Vector2, w: float, col: Color, on := ASPHALT) -> void:
	var t := (b - a).normalized().orthogonal() * w * 0.5
	quad(a + t, a - t, b - t, b + t, col, on)


func dash(a: Vector2, b: Vector2, w: float, length: float, gap: float, col: Color, on := ASPHALT, from := 0.0) -> void:
	var l := a.distance_to(b)
	var t := (b - a) / l
	var s := from
	while s < l - 0.1:
		line(a + t * s, a + t * minf(s + length, l), w, col, on)
		s += length + gap


func fill(r: Rect2, col: Color, on := ASPHALT) -> void:
	quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), col, on)


## The outline of `r`, its lines inside it.
func frame(r: Rect2, w: float, col: Color, on := ASPHALT) -> void:
	fill(Rect2(r.position, Vector2(r.size.x, w)), col, on)
	fill(Rect2(r.position.x, r.end.y - w, r.size.x, w), col, on)
	fill(Rect2(r.position.x, r.position.y + w, w, r.size.y - 2.0 * w), col, on)
	fill(Rect2(r.end.x - w, r.position.y + w, w, r.size.y - 2.0 * w), col, on)


## A line through all of `pts`, its corners mitred.
func path(pts: Array, w: float, col: Color, on := ASPHALT, closed := false) -> void:
	var n := pts.size()
	var side: Array = []
	for k in n:
		var p: Vector2 = pts[k]
		var a: Vector2 = pts[(k - 1 + n) % n] if (k > 0 or closed) else p
		var b: Vector2 = pts[(k + 1) % n] if (k < n - 1 or closed) else p
		var d0 := (p - a).normalized() if a != p else (b - p).normalized()
		var d1 := (b - p).normalized() if b != p else d0
		var m := (d0 + d1).normalized() if (d0 + d1).length() > 0.05 else d1
		side.append(m.orthogonal() * w * 0.5 / maxf(m.dot(d1), 0.45))
	for k in (n if closed else n - 1):
		var j := (k + 1) % n
		quad(pts[k] + side[k], pts[k] - side[k], pts[j] - side[j], pts[j] + side[j], col, on)


func arc(ctr: Vector2, r: float, a0: float, a1: float, w: float, col: Color, on := ASPHALT) -> void:
	var n := maxi(3, int(absf(a1 - a0) * (6.0 + sqrt(r) * 2.4)))
	var pts: Array = []
	for k in n + 1:
		pts.append(ctr + Vector2.from_angle(lerpf(a0, a1, float(k) / n)) * r)
	path(pts, w, col, on)


func ring(ctr: Vector2, r: float, w: float, col: Color, on := ASPHALT) -> void:
	var n := maxi(12, int(TAU * (4.0 + sqrt(r) * 2.4)))
	var pts: Array = []
	for k in n:
		pts.append(ctr + Vector2.from_angle(TAU * k / n) * r)
	path(pts, w, col, on, true)


func disc(ctr: Vector2, r: float, col: Color, on := ASPHALT, n := 24) -> void:
	poly(PackedVector2Array(range(n).map(func(k: int) -> Vector2: return ctr + Vector2.from_angle(TAU * k / n) * r)), col, on)


func poly(pts: PackedVector2Array, col: Color, on := ASPHALT) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	var n := _v.size()
	var q := Color(col, on)
	for p in pts:
		_v.append(Vector3(p.x, y, p.y))
		_c.append(q)
		_uv.append(Vector2.ZERO)
		_w.append_array([0.0, 0.0, 0.0])
	for k in range(0, tri.size(), 3):
		var a := pts[tri[k]]
		if (pts[tri[k + 1]] - a).cross(pts[tri[k + 2]] - a) > 0.0:
			_i.append_array([n + tri[k], n + tri[k + 1], n + tri[k + 2]])
		else:
			_i.append_array([n + tri[k], n + tri[k + 2], n + tri[k + 1]])


## Slanting bars across `r`.
func hatch(r: Rect2, w: float, gap: float, col: Color, on := ASPHALT) -> void:
	var s := -r.size.y
	while s < r.size.x:
		var a := PackedVector2Array([Vector2(s, r.size.y), Vector2(s + w, r.size.y), Vector2(s + w + r.size.y, 0), Vector2(s + r.size.y, 0)])
		for i in a.size():
			a[i] += r.position
		for p in Geometry2D.intersect_polygons(a, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])):
			poly(p, col, on)
		s += w + gap


## Writing on the ground, `h` high, its middle at `at`. It reads the right way up for somebody who
## looks along `up` (a direction on the map).
func text(s: String, at: Vector2, up: Vector2, h: float, col: Color, on := ASPHALT, stroke := 0.16, wide := 1.0) -> void:
	var u := up.normalized()
	var r := Vector2(-u.y, u.x)
	var k := h / 6.0
	var kx := k * wide
	var step := 5.6 * kx
	var x0 := -(s.length() * step - 1.6 * kx) * 0.5
	for j in s.length():
		var g: Array = GLYPHS.get(s[j], [])
		for stroke_ in g:
			var pts: Array = []
			for q in range(0, stroke_.size(), 2):
				pts.append(at + r * (x0 + j * step + float(stroke_[q]) * kx) + u * (float(stroke_[q + 1]) - 3.0) * k)
			var closed: bool = pts.size() > 3 and (pts[0] as Vector2).is_equal_approx(pts[pts.size() - 1])
			if closed:
				pts.pop_back()
			path(pts, h * stroke, col, on, closed)


## A ribbon through `pts` that knows how far along it is, so it can fade out at its two ends: cracks,
## tar, tyre marks. `k`: how dark.
func trail(pts: Array, w: float, on: float, k := 1.0) -> void:
	var n := pts.size()
	var total := 0.0
	for i in n - 1:
		total += (pts[i] as Vector2).distance_to(pts[i + 1])
	if total < 0.01:
		return
	var q := Color(k, 0.0, 0.0, on)
	var from := _v.size()
	var s := 0.0
	for i in n:
		var p: Vector2 = pts[i]
		var d0: Vector2 = (p - pts[i - 1]).normalized() if i > 0 else (pts[1] - p).normalized()
		var d1: Vector2 = (pts[i + 1] - p).normalized() if i < n - 1 else d0
		var m := (d0 + d1).normalized() if (d0 + d1).length() > 0.05 else d1
		var side := m.orthogonal() * w * 0.5 / maxf(m.dot(d1), 0.5)
		if i > 0:
			s += p.distance_to(pts[i - 1])
		for e in [1.0, -1.0]:
			var c: Vector2 = p + side * e
			_v.append(Vector3(c.x, y, c.y))
			_c.append(q)
			_uv.append(Vector2(-e, s / total * 2.0 - 1.0))
			var l := side.length()
			_w.append_array([side.x * e / l, side.y * e / l, l])
	for i in n - 1:
		var a := from + i * 2
		var up := (Vector2(_v[a + 1].x, _v[a + 1].z) - Vector2(_v[a].x, _v[a].z)).cross(Vector2(_v[a + 2].x, _v[a + 2].z) - Vector2(_v[a].x, _v[a].z)) > 0.0
		_i.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2] if up else [a, a + 2, a + 1, a + 1, a + 2, a + 3])


## Something spilt, `r` across.
func stain(p: Vector2, r: float, k: float, a := 0.0) -> void:
	var u := Vector2.from_angle(a) * r
	var v := u.orthogonal()
	quad(p - u - v, p + u - v, p + u + v, p - u + v, Color(k, 0, 0), STAIN)


func empty() -> bool:
	return _i.is_empty()


## Black rubber where wheels touch down, or what drips from an engine: fades out at its edges.
func smear(a: Vector2, b: Vector2, w: float, on := RUBBER) -> void:
	line(a, b, w, BLACK, on)


func commit(root: Node3D, far := 0.0, mat: Material = null) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var n := PackedVector3Array()
	n.resize(_v.size())
	n.fill(Vector3.UP)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_CUSTOM0] = _w
	arr[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, mat if mat != null else material())
	var mi := MeshInstance3D.new()
	mi.name = "Marks"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	if far > 0.0:
		mi.visibility_range_end = far
	root.add_child(mi, true)
	return mi
