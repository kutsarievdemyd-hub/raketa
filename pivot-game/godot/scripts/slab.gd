## A wall you can knock anything out of: a flat slab with openings in it (doors, windows) and
## whatever has been broken out of it since, exactly where it was hit and as often as it was hit.
## It's real geometry: you see through the hole, and its collider has the same hole.
## Everything on the wall is measured in (u, y): u metres along it from its left end, y up.
## Floors, ceilings and flat roofs are the same thing lying down (`flat`): there y runs into the building.
## The slopes of a house's roof lean over (`leans`): there y runs up the slope, from the eaves.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Skins = preload("res://scripts/skins.gd")
const EPS := 0.004

var org := Vector3.ZERO     # the foot of its outer face, where u = 0
var t := Vector3.RIGHT      # along it
var up := Vector3.UP        # up it (a floor: into the building)
var n := Vector3.BACK       # out of it
var flat := false           # it's lying down
var light := false          # (lying down) it's boards, or a skin of glass: nothing that stops anybody
var leans := false          # it's one side of a pitched roof
var corners: Array = []     # what it hasn't got of its rectangle: PackedVector2Array (the slants of a gable or a hipped roof)
var glassy := false         # it's a pane from end to end: it comes down in shards
var sole := 0.0             # how much thicker than it looks it is to stand on
var tops: Array = []        # what's laid on its outside, room by room: [Rect2 in (u, y), material]
var unders: Array = []      # and on its inside
var length := 1.0
var y0 := 0.0
var y1 := 3.2
var thick := 0.24
var gaps: Array = []        # openings: Rect2 in (u, y)
var cuts: Array = []        # what's been knocked out: PackedVector2Array, anticlockwise
var front: Array = []       # the outside, left to right: [[where it ends, material], ...]
var back: Array = []        # the inside, the same way (empty: nobody sees it)
var core: Material          # what's inside the wall, where it's broken
var reveal: Material        # the sides of its openings (null: the outside's material)
var ends := 0               # which of its ends show: 1 the left, 2 the right, 4 the top, 8 the bottom
var hard := 1.0             # how much it takes to get through (a partition: 0.25)
var bricks := false         # it breaks along its bricks
var boards := false         # it's a wooden house's
var skirts: Array = []      # skirting boards: [from u, to u, is it on the inside, material(, the floor's height)]
var id := 0                 # which wall of its building this is
var _known: Array = []      # what _polys() found last (until the next cut)
var _known_of := -1


func setup(a: Vector3, along: Vector3, out: Vector3, l: float, bottom: float, top: float, th: float) -> void:
	org = a
	t = along
	n = out
	length = l
	y0 = bottom
	y1 = top
	thick = th


## Where a point of the wall is: `d` metres out of its face (inside the wall it's negative).
func at(p: Vector2, d: float = 0.0) -> Vector3:
	return org + t * p.x + up * p.y + n * d


## What a square metre of it weighs (kg), and what it takes to tear that out (J).
func heft() -> Vector2:
	if flat:
		return Vector2(90.0, 3400.0) if light else Vector2(thick * 1500.0, thick * 45000.0)
	if leans:
		return Vector2(65.0, 3600.0)      # (boards on rafters, shingles on top)
	if glassy:
		return Vector2(70.0, 3000.0)
	if hard < 0.9:
		return Vector2(lerpf(28.0, 270.0, hard), lerpf(1300.0, 11000.0, hard))    # (the ones inside)
	if boards:
		return Vector2(150.0, 6600.0)
	return Vector2(280.0, 11000.0) if bricks else Vector2(300.0, 12500.0)


## The other way round: (u, y, metres in front of its face).
func local(w: Vector3) -> Vector3:
	var r := w - org
	return Vector3(r.dot(t), r.dot(up), r.dot(n))


# ------------------------------------------------------------------ what's left of it

## The wall round its openings, as rectangles: a column at a time.
func _rects() -> Array:
	var us: Array = [0.0, length]
	for g in gaps:
		us.append(clampf((g as Rect2).position.x, 0.0, length))
		us.append(clampf((g as Rect2).end.x, 0.0, length))
	for l in [front, back]:
		for m in l:
			us.append(clampf(m[0], 0.0, length))
	us.sort()
	var out: Array = []
	for i in us.size() - 1:
		var a: float = us[i]
		var b: float = us[i + 1]
		if b - a < EPS:
			continue
		var mid := (a + b) * 0.5
		var spans: Array = [Vector2(y0, y1)]
		for g in gaps:
			var r: Rect2 = g
			if r.position.x < mid and r.end.x > mid:
				spans = _less(spans, r.position.y, r.end.y)
		for s in spans:
			out.append(Rect2(a, s.x, b - a, s.y - s.x))
	return out


## Heights [from, to] with `lo`..`hi` taken out.
static func _less(spans: Array, lo: float, hi: float) -> Array:
	var out: Array = []
	for s in spans:
		var v: Vector2 = s
		if hi <= v.x + EPS or lo >= v.y - EPS:
			out.append(v)
			continue
		if lo > v.x + EPS:
			out.append(Vector2(v.x, lo))
		if hi < v.y - EPS:
			out.append(Vector2(hi, v.y))
	return out


static func box_of(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p:
		r = r.expand(v)
	return r


static func area_of(p: PackedVector2Array) -> float:
	var a := 0.0
	var m := p.size()
	for i in m:
		a += p[i].cross(p[(i + 1) % m])
	return a * 0.5


## Polygon `p` without `c`: simple polygons only (a hole in the middle of one takes it apart).
static func _minus(p: PackedVector2Array, c: PackedVector2Array) -> Array:
	var res := Geometry2D.clip_polygons(p, c)
	var ring := false
	for r in res:
		if Geometry2D.is_polygon_clockwise(r):
			ring = true
	if not ring:
		return res
	var bx := box_of(p).grow(1.0)
	var mx := box_of(c).get_center().x
	var out: Array = []
	for half in [Rect2(bx.position, Vector2(mx - bx.position.x, bx.size.y)), Rect2(mx, bx.position.y, bx.end.x - mx, bx.size.y)]:
		for q in Geometry2D.intersect_polygons(p, _corners(half)):
			out.append_array(Geometry2D.clip_polygons(q, c))
	return out


static func _corners(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Is there still wall at (u, y)?
func solid(p: Vector2) -> bool:
	if p.x < 0.0 or p.x > length or p.y < y0 or p.y > y1:
		return false
	for g in gaps:
		if (g as Rect2).has_point(p):
			return false
	for list in [cuts, corners]:
		for c in list:
			if Geometry2D.is_point_in_polygon(p, c):
				return false
	return true


## The same to the square centimetre: for what's just about to touch it.
func in_the_way(p: PackedVector2Array) -> float:
	var b := box_of(p)
	var sum := 0.0
	for e in _polys():
		var piece: PackedVector2Array = e[0]
		if not e[1]:
			# (a whole rectangle)
			var r := Rect2(piece[0], piece[2] - piece[0]).intersection(b)
			if r.size.x < 0.002 or r.size.y < 0.002:
				continue
		elif not box_of(piece).intersects(b):
			continue
		for q in Geometry2D.intersect_polygons(p, piece):
			sum += absf(area_of(q))
	return sum


## How many square metres of wall there are inside polygon `p`.
func solid_area(p: PackedVector2Array) -> float:
	var b := box_of(p)
	var nu := clampi(int(b.size.x / 0.3), 3, 12)
	var ny := clampi(int(b.size.y / 0.3), 3, 10)
	var hit := 0
	for i in nu:
		for j in ny:
			var q := b.position + b.size * Vector2((i + 0.5) / nu, (j + 0.5) / ny)
			if Geometry2D.is_point_in_polygon(q, p) and solid(q):
				hit += 1
	return b.size.x * b.size.y * hit / float(nu * ny)


# ------------------------------------------------------------------ breaking it

## `poly` is gone from now on, and with it whatever nothing holds up any more. Holes that run
## into each other are one hole.
func cut(poly: PackedVector2Array) -> void:
	_take(poly)
	for p in _loose():
		var fat := Geometry2D.offset_polygon(p, 0.012)
		if not fat.is_empty():
			_take(fat[0])


## The bits of wall that hang in the air: joined to neither the floor, the ceiling nor a wall
## that is.
func _loose() -> Array:
	var ps := _polys()
	var edges: Array = []      # of each piece: its upright edges [u, from y, to y]
	var held := PackedByteArray()
	var todo: Array = []
	for i in ps.size():
		var p: PackedVector2Array = ps[i][0]
		var es: Array = []
		var ok := false
		var m := p.size()
		for k in m:
			var a := p[k]
			var b := p[(k + 1) % m]
			if absf(a.x - b.x) < EPS and absf(a.y - b.y) > 0.04:
				es.append([a.x, minf(a.y, b.y), maxf(a.y, b.y)])
				if a.x < EPS or a.x > length - EPS:
					ok = true
			elif absf(a.y - b.y) < EPS and absf(a.x - b.x) > 0.06 and (a.y < y0 + EPS or a.y > y1 - EPS):
				ok = true
			elif not corners.is_empty() and a.distance_squared_to(b) > 0.02 and _on_corner((a + b) * 0.5):
				ok = true
		edges.append(es)
		held.append(1 if ok else 0)
		if ok:
			todo.append(i)
	while not todo.is_empty():
		var i: int = todo.pop_back()
		for k in ps.size():
			if held[k]:
				continue
			for a in edges[i]:
				for b in edges[k]:
					if not held[k] and absf(a[0] - b[0]) < EPS and minf(a[2], b[2]) - maxf(a[1], b[1]) > 0.06:
						held[k] = 1
						todo.append(k)
	var out: Array = []
	for i in ps.size():
		if not held[i]:
			out.append(ps[i][0])
	return out


func _take(poly: PackedVector2Array) -> void:
	_known = []
	var p := poly
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var rest: Array = []
	for c in cuts:
		if not box_of(c).grow(0.12).intersects(box_of(p)):
			rest.append(c)
			continue
		var both := Geometry2D.merge_polygons(p, c)
		var outer: Array = []
		for q in both:
			if not Geometry2D.is_polygon_clockwise(q):
				outer.append(q)
		if outer.size() == 1:
			p = outer[0]
		else:
			rest.append(c)
	rest.append(p)
	cuts = rest


## Where a box (local `lo`..`hi` of `xf`) going along `move` passes through this wall: the
## outline of that in (u, y), or nothing.
func crossing(xf: Transform3D, lo: Vector3, hi: Vector3, move: Vector3) -> PackedVector2Array:
	var c := PackedVector3Array()
	c.resize(16)
	var dmin := INF
	var dmax := -INF
	for i in 8:
		var p := local(xf * Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z))
		var q := p + Vector3(move.dot(t), move.dot(up), move.dot(n))
		c[i] = p
		c[i + 8] = q
		dmin = minf(dmin, minf(p.z, q.z))
		dmax = maxf(dmax, maxf(p.z, q.z))
	if dmin > 0.0 or dmax < -thick:
		return PackedVector2Array()
	var pts := PackedVector2Array()
	for i in 16:
		if c[i].z <= 0.0 and c[i].z >= -thick:
			pts.append(Vector2(c[i].x, c[i].y))
	for i in 8:
		var pairs := [[i, i + 8]]
		for bit in [1, 2, 4]:
			if not i & bit:
				pairs.append([i, i | bit])
				pairs.append([i + 8, (i | bit) + 8])
		for e in pairs:
			var a: Vector3 = c[e[0]]
			var b: Vector3 = c[e[1]]
			for d in [0.0, -thick]:
				if (a.z - d) * (b.z - d) < 0.0:
					var k: float = (d - a.z) / (b.z - a.z)
					pts.append(Vector2(lerpf(a.x, b.x, k), lerpf(a.y, b.y, k)))
	if pts.size() < 3:
		return PackedVector2Array()
	var h := Geometry2D.convex_hull(pts)
	if h.size() > 1 and h[0].is_equal_approx(h[h.size() - 1]):
		h.remove_at(h.size() - 1)
	return h if h.size() >= 3 else PackedVector2Array()


## `poly` the way a wall really gives: bigger by `grow`, its edge torn (along the bricks, if
## it's brick), and never with a sill left at the bottom to trip over. A new shape every time.
func ragged(poly: PackedVector2Array, grow: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var fat := Geometry2D.offset_polygon(poly, grow, Geometry2D.JOIN_ROUND)
	var p: PackedVector2Array = fat[0] if fat.size() > 0 else poly
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var out := PackedVector2Array()
	var m := p.size()
	var step := 0.2 if bricks else 0.26
	var lump := 0.0
	var mid := box_of(p).get_center()
	for i in m:
		var a := p[i]
		var b := p[(i + 1) % m]
		var l := a.distance_to(b)
		var k := maxi(1, int(round(l / step)))
		for j in k:
			var v := a.lerp(b, float(j) / k)
			# now and then a bigger lump comes away with it, or hangs on
			if rng.randf() < 0.16:
				lump = rng.randf_range(-0.1, 0.34)
			else:
				lump *= 0.45
			var away := (v - mid).normalized()
			v += away * (rng.randf_range(-0.07, 0.1) + lump) + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.04, 0.04))
			if bricks:
				# whole bricks come out: the edge goes in steps
				var q := Vector2(snappedf(v.x, 0.125), snappedf(v.y, 0.0833))
				if not out.is_empty():
					var last := out[out.size() - 1]
					if absf(last.x - q.x) > 0.01 and absf(last.y - q.y) > 0.01:
						out.append(Vector2(q.x, last.y) if rng.randf() < 0.5 else Vector2(last.x, q.y))
				v = q
			out.append(v)
	if flat or leans:
		return _tidy(out)
	var low := box_of(out).position.y
	if low < y0 + 0.5:
		for i in out.size():
			if out[i].y < y0 + 0.55:
				out[i].y = y0 - 0.2
	if box_of(out).end.y > y1 - 0.18:
		# (a strip of wall a hand high under the ceiling wouldn't stay up)
		for i in out.size():
			if out[i].y > y1 - 0.3:
				out[i].y = y1 + 0.1
	return _tidy(out)


## Without double points, and without the loops an edge moved about can tie itself into.
static func _tidy(p: PackedVector2Array) -> PackedVector2Array:
	var q := PackedVector2Array()
	for v in p:
		if q.is_empty() or q[q.size() - 1].distance_to(v) > 0.015:
			q.append(v)
	if q.size() > 2 and q[0].distance_to(q[q.size() - 1]) <= 0.015:
		q.remove_at(q.size() - 1)
	if q.size() < 3:
		return p
	var best := PackedVector2Array()
	for r in Geometry2D.merge_polygons(q, q):
		if not Geometry2D.is_polygon_clockwise(r) and (best.is_empty() or area_of(r) > area_of(best)):
			best = r
	return best if best.size() >= 3 else q


# ------------------------------------------------------------------ the wall you see

## What's left of every rectangle once the holes are out: [polygon, was it touched].
func _polys() -> Array:
	if _known.is_empty() or _known_of != gaps.size():
		_known = _work_out()
		_known_of = gaps.size()
	return _known


func _work_out() -> Array:
	var out: Array = []
	var off := corners + cuts
	var bx: Array = off.map(func(c: PackedVector2Array) -> Rect2: return box_of(c))
	for r in _rects():
		var rect: Rect2 = r
		var ps: Array = [_corners(rect)]
		var touched := false
		for i in off.size():
			if not (bx[i] as Rect2).intersects(rect):
				continue
			var next: Array = []
			for p in ps:
				next.append_array(_minus(p, off[i]))
			ps = next
			touched = true
		if not touched:
			out.append([ps[0], false])
			continue
		for p in ps:
			if (p as PackedVector2Array).size() < 3 or absf(area_of(p)) < 0.012:
				continue
			out.append([p, true])
	return out


static func _mat_at(list: Array, u: float) -> Material:
	for m in list:
		if u <= float(m[0]):
			return m[1]
	return list[list.size() - 1][1] if not list.is_empty() else null


## Adds the wall to `out` (material -> [vertices, normals, indices]).
func build(out: Dictionary) -> void:
	for e in _polys():
		var p: PackedVector2Array = e[0]
		var tri := Geometry2D.triangulate_polygon(p)
		if tri.is_empty():
			continue
		var mu := box_of(p).get_center().x
		var fm := _mat_at(front, mu)
		var count := p.size()
		if fm != null:
			_face(out, fm, p, tri, 0.0 if tops.is_empty() else -0.006, n)
		var bm := _mat_at(back, mu)
		if bm != null:
			_face(out, bm, p, tri, -thick if unders.is_empty() else 0.006 - thick, -n)
		var side: Material = reveal if reveal != null else fm
		for i in count:
			var a := p[i]
			var b := p[(i + 1) % count]
			var kind := _edge(a, b) if e[1] else _edge_of_rect(a, b)
			if kind == 0:
				continue
			var d := b - a
			var o := Vector2(d.y, -d.x).normalized()
			if kind == 1:
				_quad(out, side, at(a), at(b), at(b, -thick), at(a, -thick), t * o.x + up * o.y)
			else:
				# broken through: rough inside, and never the same twice
				var ma := _middle(a)
				var mb := _middle(b)
				_quad(out, core, at(a), at(b), mb, ma, Vector3.ZERO, t * o.x + up * o.y)
				_quad(out, core, ma, mb, at(b, -thick), at(a, -thick), Vector3.ZERO, t * o.x + up * o.y)
	_laid(out, tops, 0.0, n)
	_laid(out, unders, -thick, -n)
	for s in skirts:
		var foot: float = s[4] if s.size() > 4 else y0
		for e in _along(s[0], s[1], foot + 0.05):
			var mid: float = (e.x + e.y) * 0.5
			var side := -n if s[2] else n
			add_box(out, s[3], at(Vector2(mid, foot + 0.05), -thick if s[2] else 0.0) + side * 0.007, Vector3(e.y - e.x, 0.1, 0.014), t, n)


## Each room's boards, carpet or ceiling, as far as there's something left for it to lie on.
func _laid(out: Dictionary, zones: Array, d: float, nrm: Vector3) -> void:
	for z in zones:
		var r: Rect2 = z[0]
		var ps: Array = [_corners(r)]
		for c in corners + cuts:
			if not box_of(c).intersects(r):
				continue
			var next: Array = []
			for p in ps:
				next.append_array(_minus(p, c))
			ps = next
		for p in ps:
			if (p as PackedVector2Array).size() < 3 or absf(area_of(p)) < 0.012:
				continue
			var tri := Geometry2D.triangulate_polygon(p)
			if not tri.is_empty():
				_face(out, z[1], p, tri, d, nrm)


## The stretches of `a`..`b` where there's still wall at height `y`.
func _along(a: float, b: float, y: float) -> Array:
	var spans: Array = [Vector2(a, b)]
	for g in gaps:
		var r: Rect2 = g
		if r.position.y < y and r.end.y > y:
			spans = _less(spans, r.position.x, r.end.x)
	for c in cuts:
		var bx := box_of(c)
		if bx.position.y < y and bx.end.y > y:
			spans = _less(spans, bx.position.x, bx.end.x)
	return spans.filter(func(v: Vector2) -> bool: return v.y - v.x > 0.06)


static func _hash(p: Vector2, s: float) -> float:
	return fposmod(sin(p.x * 91.7 + p.y * 47.3 + s) * 4375.85, 1.0)


## How the break runs half way through the wall at outline point `p`: the same for both edges
## that meet there (and for the next column's), or you'd see daylight between them.
func _middle(p: Vector2) -> Vector3:
	var q := (p * 50.0).round()
	return at(p + Vector2(_hash(q, 1.0) - 0.5, _hash(q, 2.0) - 0.5) * 0.12, -thick * (0.35 + 0.3 * _hash(q, 5.0)))


## What an edge of an untouched rectangle is: 0 nothing to see, 1 the side of an opening or an end.
func _edge_of_rect(a: Vector2, b: Vector2) -> int:
	if absf(a.x - b.x) < EPS:
		if a.x < EPS:
			return 1 if ends & 1 else 0
		if a.x > length - EPS:
			return 1 if ends & 2 else 0
	elif absf(a.y - b.y) < EPS:
		if a.y < y0 + EPS:
			return 1 if ends & 8 else 0
		if a.y > y1 - EPS:
			return 1 if ends & 4 else 0
	return 1 if _on_gap((a + b) * 0.5) else 0


func _on_gap(m: Vector2) -> bool:
	for g in gaps:
		var r: Rect2 = g
		if m.x > r.position.x - EPS and m.x < r.end.x + EPS and m.y > r.position.y - EPS and m.y < r.end.y + EPS:
			if absf(m.x - r.position.x) < EPS or absf(m.x - r.end.x) < EPS or absf(m.y - r.position.y) < EPS or absf(m.y - r.end.y) < EPS:
				return true
	return false


## The same for what's left of a broken one: 2 is a broken edge.
func _edge(a: Vector2, b: Vector2) -> int:
	if not corners.is_empty() and _on_corner((a + b) * 0.5):
		return 0         # (the next slope meets it there)
	if absf(a.x - b.x) > EPS and absf(a.y - b.y) > EPS:
		return 2
	var m := (a + b) * 0.5
	for c in cuts:
		if _on_line(m, c):
			return 2
	return _edge_of_rect(a, b)


func _on_corner(m: Vector2) -> bool:
	for c in corners:
		if _on_line(m, c):
			return true
	return false


static func _on_line(m: Vector2, c: PackedVector2Array) -> bool:
	var k := c.size()
	for i in k:
		if Geometry2D.get_closest_point_to_segment(m, c[i], c[(i + 1) % k]).distance_squared_to(m) < 0.000009:
			return true
	return false


static func _bucket(out: Dictionary, m: Material) -> Array:
	if not out.has(m):
		out[m] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	return out[m]


func _face(out: Dictionary, m: Material, p: PackedVector2Array, tri: PackedInt32Array, d: float, nrm: Vector3) -> void:
	var flip := t.cross(up).dot(nrm) > 0.0
	var s := _bucket(out, m)
	var vs: PackedVector3Array = s[0]
	var ns: PackedVector3Array = s[1]
	var ix: PackedInt32Array = s[2]
	var base := vs.size()
	if m.has_meta("own_uv"):
		# (shingles lie along the eaves, two metres to a repeat: city.gd _roof_face)
		var uv: PackedVector2Array = s[3] if s.size() > 3 else PackedVector2Array()
		uv.resize(base)
		for v in p:
			uv.append(Vector2(v.x, -v.y) * 0.5)
		if s.size() > 3:
			s[3] = uv
		else:
			s.append(uv)
	for v in p:
		vs.append(at(v, d))
		ns.append(nrm)
	for i in range(0, tri.size() - 2, 3):
		ix.append(base + tri[i])
		ix.append(base + tri[i + 2 if flip else i + 1])
		ix.append(base + tri[i + 1 if flip else i + 2])
	s[0] = vs
	s[1] = ns
	s[2] = ix


## A quad a-b-c-d facing `nrm` (ZERO: whichever way it lies, on the side of `side`).
static func _quad(out: Dictionary, m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, side := Vector3.ZERO) -> void:
	if m == null:
		return
	var cr := (b - a).cross(c - a)
	var want := nrm if nrm != Vector3.ZERO else side
	var flip := cr.dot(want) > 0.0    # (front faces are clockwise)
	if nrm == Vector3.ZERO:
		nrm = cr.normalized() * (1.0 if flip else -1.0)
	var s := _bucket(out, m)
	var vs: PackedVector3Array = s[0]
	var ns: PackedVector3Array = s[1]
	var ix: PackedInt32Array = s[2]
	var k := vs.size()
	vs.append_array(PackedVector3Array([a, b, c, d]))
	ns.append_array(PackedVector3Array([nrm, nrm, nrm, nrm]))
	ix.append_array(PackedInt32Array([k, k + 2, k + 1, k, k + 3, k + 2] if flip else [k, k + 1, k + 2, k, k + 2, k + 3]))
	s[0] = vs
	s[1] = ns
	s[2] = ix


## A box added to `out` (a frame, a sill, a skirting board): its middle, its size along
## `bx`, up and along `bz`.
static func add_box(out: Dictionary, m: Material, c: Vector3, size: Vector3, bx := Vector3.RIGHT, bz := Vector3.BACK, by := Vector3.UP) -> void:
	var x := bx * size.x * 0.5
	var y := by * size.y * 0.5
	var z := bz * size.z * 0.5
	_quad(out, m, c + x - y - z, c + x + y - z, c + x + y + z, c + x - y + z, bx)
	_quad(out, m, c - x - y - z, c - x + y - z, c - x + y + z, c - x - y + z, -bx)
	_quad(out, m, c + y - x - z, c + y + x - z, c + y + x + z, c + y - x + z, by)
	_quad(out, m, c - y - x - z, c - y + x - z, c - y + x + z, c - y - x + z, -by)
	_quad(out, m, c + z - x - y, c + z + x - y, c + z + x + y, c + z - x + y, bz)
	_quad(out, m, c - z - x - y, c - z + x - y, c - z + x + y, c - z - x + y, -bz)


## Several walls' worth of `out`, run together.
static func weld(parts: Array) -> Dictionary:
	var all := {}
	for out in parts:
		for m in out:
			var s: Array = out[m]
			if not all.has(m):
				all[m] = [(s[0] as PackedVector3Array).duplicate(), (s[1] as PackedVector3Array).duplicate(), (s[2] as PackedInt32Array).duplicate()]
				if s.size() > 3:
					all[m].append((s[3] as PackedVector2Array).duplicate())
				continue
			var q: Array = all[m]
			var vs: PackedVector3Array = q[0]
			var ns: PackedVector3Array = q[1]
			var ix: PackedInt32Array = q[2]
			var base := vs.size()
			if s.size() > 3 or q.size() > 3:
				var uv: PackedVector2Array = q[3] if q.size() > 3 else PackedVector2Array()
				uv.resize(base)
				if s.size() > 3:
					uv.append_array(s[3])
				if q.size() > 3:
					q[3] = uv
				else:
					q.append(uv)
			vs.append_array(s[0])
			ns.append_array(s[1])
			var more: PackedInt32Array = s[2]
			var k := ix.size()
			ix.resize(k + more.size())
			for i in more.size():
				ix[k + i] = more[i] + base
			q[0] = vs
			q[1] = ns
			q[2] = ix
	return all


## `out` as a mesh, about `origin`. (Its materials are mapped by world position: no UVs.) What it's made of
## goes along in its corners (skins.gd), so however many papers and paints there are, it's drawn in one go.
static func mesh_of(out: Dictionary, origin: Vector3) -> ArrayMesh:
	var am := ArrayMesh.new()
	var off := Transform3D(Basis(), -origin)
	var coded := {}      # one side or both -> [corners, normals, colours, looks, triangles]
	for m in out:
		var s: Array = out[m]
		var vs: PackedVector3Array = s[0]
		if vs.is_empty():
			continue
		var code := Skins.code(m)
		if code.is_empty() or code[0] == null or code[3]:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = off * vs
			a[Mesh.ARRAY_NORMAL] = s[1]
			a[Mesh.ARRAY_INDEX] = s[2]
			if s.size() > 3:
				var uv: PackedVector2Array = s[3]
				uv.resize(vs.size())
				a[Mesh.ARRAY_TEX_UV] = uv
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			am.surface_set_material(am.get_surface_count() - 1, m)
			continue
		if not coded.has(code[2]):
			coded[code[2]] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array(), PackedInt32Array()]
		var g: Array = coded[code[2]]
		var base: int = g[0].size()
		g[0].append_array(off * vs)
		g[1].append_array(s[1])
		var c := PackedColorArray()
		c.resize(vs.size())
		c.fill(code[0])
		g[2].append_array(c)
		var l := PackedInt32Array()
		l.resize(vs.size())
		l.fill(code[1])
		g[3].append_array(l)
		if base == 0:
			g[4].append_array(s[2])
		else:
			var ix: PackedInt32Array = (s[2] as PackedInt32Array).duplicate()
			for i in ix.size():
				ix[i] += base
			g[4].append_array(ix)
	for both in coded:
		var g: Array = coded[both]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = g[0]
		a[Mesh.ARRAY_NORMAL] = g[1]
		a[Mesh.ARRAY_COLOR] = g[2]
		a[Mesh.ARRAY_CUSTOM0] = (g[3] as PackedInt32Array).to_byte_array()
		a[Mesh.ARRAY_INDEX] = g[4]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		am.surface_set_material(am.get_surface_count() - 1, Skins.town(both))
	return am


# ------------------------------------------------------------------ the wall you run into

## What's left of it as boxes: [Rect2 in (u, y), ...]. Round a hole it goes in narrow columns.
func boxes() -> Array:
	var out: Array = []
	for r in _rects():
		var rect: Rect2 = r
		var near: Array = []
		for c in corners + cuts:
			if box_of(c).intersects(rect):
				near.append(c)
		if near.is_empty():
			out.append(rect)
			continue
		var k := maxi(1, int(ceil(rect.size.x / 0.3)))
		var w := rect.size.x / k
		var run: Array = []      # the column(s) being put together: [from u, [spans]]
		for i in k + 1:
			var spans: Array = []
			if i < k:
				spans = [Vector2(rect.position.y, rect.end.y)]
				for c in near:
					for s in _spans(c, rect.position.x + (i + 0.5) * w):
						spans = _less(spans, s.x - 0.04, s.y + 0.04)
				spans = spans.filter(func(s: Vector2) -> bool: return s.y - s.x > 0.12)
			if not run.is_empty() and (i == k or not _alike(run[1], spans)):
				for s in run[1]:
					out.append(Rect2(run[0], s.x, rect.position.x + i * w - run[0], s.y - s.x))
				run = []
			if run.is_empty() and i < k:
				run = [rect.position.x + i * w, spans]
	return out


static func _alike(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if absf(a[i].x - b[i].x) > 0.1 or absf(a[i].y - b[i].y) > 0.1:
			return false
	return true


## The heights polygon `c` covers at `u`.
static func _spans(c: PackedVector2Array, u: float) -> Array:
	var ys: Array = []
	var k := c.size()
	for i in k:
		var a := c[i]
		var b := c[(i + 1) % k]
		if (a.x > u) != (b.x > u):
			ys.append(a.y + (b.y - a.y) * (u - a.x) / (b.x - a.x))
	ys.sort()
	var out: Array = []
	for i in range(0, ys.size() - 1, 2):
		out.append(Vector2(ys[i], ys[i + 1]))
	return out


## Its colliders, added to `body` (which is, or will be, at `o`).
func collide_at(body: CollisionObject3D, o: Vector3) -> void:
	var b := Basis(t, up, t.cross(up))
	for r in boxes():
		var rect: Rect2 = r
		if rect.size.x < 0.03 or rect.size.y < 0.03:
			continue
		var sh := BoxShape3D.new()
		sh.size = Vector3(rect.size.x, rect.size.y, thick + sole)
		var k := body.create_shape_owner(body)
		body.shape_owner_set_transform(k, Transform3D(b, at(rect.get_center(), -(thick + sole) * 0.5) - o))
		body.shape_owner_add_shape(k, sh)
