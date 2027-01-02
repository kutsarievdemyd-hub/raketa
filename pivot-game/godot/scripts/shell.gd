## A building that's open: its ground floor as real walls (slab.gd) with real doors and windows
## in them, laid out by plan.gd and furnished by interiors.gd. Whatever comes through a wall
## leaves its own hole in it, in any wall, as often as it likes. What's been broken is kept with
## the building (e["cuts"], e["lost"]), not in here: this node goes when nobody's near.
## A floor further up is a shell of its own (storeys.gd). What's overhead and underfoot are slabs too.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Slab = preload("res://scripts/slab.gd")
const Plan = preload("res://scripts/plan.gd")
const Fittings = preload("res://scripts/fittings.gd")
const Interiors = preload("res://scripts/interiors.gd")
const Burst = preload("res://scripts/burst.gd")
const Smash = preload("res://scripts/smash.gd")
const Skins = preload("res://scripts/skins.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Storeys = preload("res://scripts/storeys.gd")

const FLOOR := 0.035   # (a room's floor is this far above its frame: interiors.gd)

static var batches := {}       # (shells.gd's)

var b: Dictionary
var idx := 0
var F := Transform3D()         # the building's frame: x along its front, z into it
var slabs: Array = []          # its walls: the front, the back, the left, the right, then the ones inside, the floor, the ceiling
var outside := 4               # how many of them are the ones round it
var floor_k := -1              # which of them is what you stand on (the ground isn't),
var ceil_k := -1               # and which is what's overhead: the next floor's floor, or the roof
var over: Array = []           # what stands on that: a body each (b["over"] says what they are)
var slopes: Array = []         # which of them are the sides of a pitched roof (it's an attic, then)
var parts: Array = []          # what each of them is made of (Slab.build), and the floors last
var skins: Array = [null, null] # the two meshes all that's drawn as: the walls outside, the rest
var bodies: Array = []         # the collider of each
var fits: Array = []           # windows and doors: {"slab", "r" (Rect2 on it), "kind", "node", ...}
var trims: Array = []          # what's stuck on the outside: {"side", "r", "node", ...}
var looks: Array = []          # how each room looks (Interiors.look)
var roots: Array = []          # the rooms' furniture, once it's in
var todo: Array = []           # rooms still to furnish
var occ: OccluderInstance3D
var furnished := false
var crowd = null               # who's in (people.gd's)
var ajar := true               # some door of it isn't quite shut (or nobody's looked yet)
var _last_vel := Vector3.ZERO  # what came through a wall last, and when
var _last_cut_at := -99999


func setup(e: Dictionary) -> void:
	b = e
	idx = e["idx"]
	F = e["F"]
	name = "Open_%d" % idx
	if not b.has("plan"):
		b["plan"] = Plan.of(b)
	position = F * Vector3(0, 0, float(b["d"]) * 0.5)


## Puts up the walls, the doors, the windows and the floors. The furniture comes after (furnish).
func raise() -> void:
	for rm in b["plan"]["rooms"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = _seed(rm)
		looks.append(Interiors.look(rm["theme"], rng))
	_walls()
	for k in slabs.size():
		parts.append({})
		bodies.append(null)
		_make(k)
	parts.append(_floors())
	_draw(0)
	_draw(1)
	_fit_out()
	_trim()
	_stand()
	_see_through()
	dress()


func _seed(rm: Dictionary) -> int:
	return hash("%d|%.1f|%.1f" % [idx, rm["r"].position.x, rm["r"].position.y])


# ------------------------------------------------------------------ the walls

func _walls() -> void:
	var w: float = b["w"]
	var d: float = b["d"]
	var ring: float = b["ring"]
	var x := F.basis.x
	var z := F.basis.z
	var fronts: Array = [[F.origin - x * w * 0.5, x, -z, w], [F * Vector3(-w * 0.5, 0, d), x, z, w],
		[F.origin - x * w * 0.5, z, -x, d], [F.origin + x * w * 0.5, z, x, d]]
	if b.has("attic"):
		_gables(fronts)
	for side in 4 if not b.has("attic") else 0:
		var e: Array = fronts[side]
		var s := Slab.new()
		s.setup(e[0], e[1], e[2], e[3], 0.0, ring, Plan.OUT)
		var ms: Array = []
		for part in b["walls"]:
			ms.append([float(part["b"]) + w * 0.5, part["m"]])
		if ms.is_empty():
			ms = [[w, b["wall"]]]
		if side == Plan.LEFT:
			ms = [[d, ms[0][1]]]
		elif side == Plan.RIGHT:
			ms = [[d, ms[ms.size() - 1][1]]]
		s.front = ms
		if b.get("bare", {}).has(side):
			s.front = []
		s.core = _core(ms[0][1])
		s.bricks = _is_brick(ms[0][1])
		s.boards = _is_of(ms[0][1], ["siding", "wood", "planks", "shingles"])
		s.glassy = b.has("storey") and _is_of(ms[0][1], ["glass"])
		if s.glassy:
			s.thick = 0.12
		for g in b["gaps"]:
			if g["side"] == side:
				s.gaps.append(_rect_of(g))
		if b.get("no_wall", []).has(side):
			s.gaps = [Rect2(-1.0, -1.0, e[3] + 2.0, ring + 2.0)]
		slabs.append(s)
	for e in b["plan"]["walls"]:
		var along: Vector2 = e["b"] - e["a"]
		var by_x := absf(along.x) > absf(along.y)
		var s := Slab.new()
		var o: Vector2 = e["a"] - (Vector2(0, Plan.IN * 0.5) if by_x else Vector2(Plan.IN * 0.5, 0))
		s.setup(F * Vector3(o.x, 0, o.y), x if by_x else z, -z if by_x else -x, along.length(), 0.0, ring, Plan.IN)
		s.hard = 0.2
		s.core = Art.surface("plaster", 1.0, Color(0.82, 0.8, 0.77))
		var from: float = e["a"].x if by_x else e["a"].y
		for g in e["gaps"]:
			s.gaps.append(Rect2(g["a"] - from, -0.1, g["b"] - g["a"], float(b["floor"]) + g["y1"] + 0.1))
		slabs.append(s)
	_decks()
	for k in slabs.size():
		var s = slabs[k]
		s.id = k
		if not s.flat and not b.has("attic"):
			if k >= 4:
				s.front = _papers(s, false)
			if not s.gaps.is_empty() and (s.gaps[0] as Rect2).position.x < -0.5:
				continue
			s.back = _papers(s, true) if not s.glassy else s.front
		for c in b["cuts"].get(k, []):
			s.cut(c)


## Under a pitched roof there's a wall at either end (or none at all), and nothing along the eaves.
func _gables(fronts: Array) -> void:
	var a: Dictionary = b["attic"]
	var rise: float = b["ring"]
	for side in 4:
		var e: Array = fronts[side]
		var l: float = e[3]
		var s := Slab.new()
		s.setup(e[0], e[1], e[2], l, 0.0, rise, 0.2)
		s.front = [[l, a["gable"]]]
		s.back = [[l, _boards()]]
		s.core = _core(a["gable"])
		s.bricks = _is_brick(a["gable"])
		s.boards = _is_of(a["gable"], ["siding", "wood", "planks", "shingles"])
		if a["kind"] == "gx" and side >= 2 or a["kind"] == "gz" and side < 2:
			_slant(s, l * 0.5, l * 0.5)
		else:
			s.gaps = [Rect2(-1.0, -1.0, l + 2.0, rise + 2.0)]
		slabs.append(s)


## Slab `s` gets narrower towards its top, where it only goes from `u0` to `u1`.
static func _slant(s: Slab, u0: float, u1: float) -> void:
	var h: float = s.y1
	if u0 > 0.01:
		s.corners.append(PackedVector2Array([Vector2(-1.0, -h / u0), Vector2(u0, h), Vector2(u0, h + 1.0), Vector2(-1.0, h + 1.0)]))
	if u1 < s.length - 0.01:
		s.corners.append(PackedVector2Array([Vector2(u1, h), Vector2(s.length + 1.0, -h / (s.length - u1)), Vector2(s.length + 1.0, h + 1.0), Vector2(u1, h + 1.0)]))


static func _boards() -> Material:
	return Art.inside("planks", 2.4, Color(0.82, 0.66, 0.48))


## The sides of the roof: shingles (or snow) outside, boards inside.
func _slopes() -> void:
	var a: Dictionary = b["attic"]
	var w: float = b["w"]
	var d: float = b["d"]
	var snow: float = a["snow"]
	var white := Art.flat(Color("#EDE8DC"), 0.8)
	for f: Array in Storeys.faces(a["kind"], w, d, a["rise"], a["ov"])[0]:
		var pts: Array = f[0]
		var e0: Vector3 = f[1]
		var along: Vector3 = (f[2] as Vector3) - e0
		var l := along.length()
		along /= l
		var n: Vector3 = ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).normalized()
		if n.y < 0.0:
			n = -n
		var rise: Vector3 = n.cross(along)
		if rise.y < 0.0:
			rise = -rise
		var high := 0.0
		for p: Vector3 in pts:
			high = maxf(high, (p - e0).dot(rise))
		var u0 := l
		var u1 := 0.0
		for p: Vector3 in pts:
			if (p - e0).dot(rise) > high - 0.01:
				u0 = minf(u0, (p - e0).dot(along))
				u1 = maxf(u1, (p - e0).dot(along))
		var lift := (0.05 + snow) * n.y if snow > 0.0 else 0.0
		high += lift * rise.y / maxf(Vector2(rise.x, rise.z).length(), 0.1)      # (under snow the ridge is higher up as well)
		var s := Slab.new()
		s.leans = true
		s.setup(F * (e0 + n * lift), F.basis * along, F.basis * n, l, 0.0, high, 0.13 + lift)
		s.up = F.basis * rise
		s.ends = 11
		s.front = [[l, Art.surface("snow", 5.0) if snow > 0.0 else a["m"]]]
		s.back = [[l, white]]
		s.reveal = s.front[0][1] if snow > 0.0 else white
		s.core = Art.surface("wood", 1.0, Color(0.92, 0.78, 0.6))
		# (what's inside the walls has bare boards; what sticks out over them is painted white)
		var foot: float = float(a["ov"]) / maxf(Vector2(rise.x, rise.z).length(), 0.1)
		var side: float = 0.3 if a["kind"] != "hip" else 0.0
		s.unders = [[Rect2(side, foot, l - side * 2.0, high - foot), _boards()]]
		_slant(s, u0, u1)
		slopes.append(slabs.size())
		slabs.append(s)


## Which side of the roof a box in this floor's frame is on, and where on it.
func _slope_of(L: AABB) -> int:
	var best := -1
	var off := INF
	for k in slopes:
		var s = slabs[k]
		var p: Vector3 = s.local(F * L.get_center())
		var o := absf(p.z) + maxf(-p.x, 0.0) + maxf(p.x - s.length, 0.0) + maxf(-p.y, 0.0) + maxf(p.y - s.y1, 0.0)
		if o < off:
			off = o
			best = k
	return best


## Box `L` as a rectangle on side `k` of the roof; `down`: of its foot, straight up or down from where it is.
func on_slope(k: int, L: AABB, down := false) -> Rect2:
	var s = slabs[k]
	var r := Rect2()
	for i in 8:
		var p: Vector3 = F * L.get_endpoint(i)
		if down:
			p.y -= (p - s.org).dot(s.n) / s.n.y
		var q: Vector3 = s.local(p)
		if i == 0:
			r = Rect2(q.x, q.y, 0.0, 0.0)
		else:
			r = r.expand(Vector2(q.x, q.y))
	return r


const LEDGE := 0.13     # (a floor ends inside the walls)
const ROOF_EDGE := 0.02

## What's underfoot (upstairs) and what's overhead. The ceiling of one floor and the floor of the next lie
## on top of each other, measured the same way: a hole in one is a hole in the other (shells.gd cut).
func _decks() -> void:
	if not b.has("top"):
		return
	var w: float = b["w"]
	var d: float = b["d"]
	var ring: float = b["ring"]
	var rooms: Array = b["plan"]["rooms"]
	var wooden: bool = b["kind"] == "house"
	var core := Art.surface("concrete", 1.0, Color(0.74, 0.7, 0.66)) if not wooden else Art.surface("wood", 1.0, Color(0.92, 0.78, 0.6))
	var bare := Art.surface("concrete", 2.0, Color(0.72, 0.71, 0.69)) if not wooden else _boards()
	if b.has("storey"):
		var s := _lying(float(b["floor"]), float(b["floor"]), LEDGE)
		s.light = wooden
		s.core = core
		s.front = [[s.length, bare]]
		for k in rooms.size():
			s.tops.append([_on_deck(rooms[k]["r"], LEDGE), looks[k]["floor"]])
		floor_k = slabs.size()
		slabs.append(s)
	if b.has("attic"):
		_slopes()
		return
	var up := ring
	var top: Array = []       # what's on the roof: [Rect2 in (x, z), material]
	var under: Material = null
	if b["top"]:
		var high: Array = b["bits"] if b.has("storey") else b["high"]
		for bit in high:
			if bit["role"] != "roof":
				continue
			var L: AABB = bit["L"]
			up = maxf(up, L.end.y)
			if L.size.y < 0.05:
				top.append([Rect2(L.position.x, L.position.z, L.size.x, L.size.z), bit["m"]])
			else:
				under = bit["m"]
	var edge := LEDGE if not b["top"] else ROOF_EDGE
	var c := _lying(up, up - ring + 0.2, edge)
	c.light = wooden
	c.core = core
	c.back = [[c.length, bare]]
	for k in rooms.size():
		c.unders.append([_on_deck(rooms[k]["r"], edge), looks[k]["ceil"]])
	if b["top"]:
		c.front = [[c.length, under if under != null else b["wall"] if b.get("step", false) else bare]]
		for e in top:
			c.tops.append([_on_deck(e[0], edge).intersection(Rect2(0, 0, c.length, c.y1)), e[1]])
	ceil_k = slabs.size()
	slabs.append(c)


## A slab lying down, its top `y` above the floor's frame.
func _lying(y: float, thick: float, edge: float) -> Slab:
	var s := Slab.new()
	s.flat = true
	s.setup(F * Vector3(float(b["w"]) * -0.5 + edge, y, edge), F.basis.x, Vector3.UP, float(b["w"]) - edge * 2.0, 0.0, float(b["d"]) - edge * 2.0, thick)
	s.up = F.basis.z
	return s


## A room (in the building's x, z) as a rectangle on a floor.
func _on_deck(r: Rect2, edge: float) -> Rect2:
	return Rect2(r.position + Vector2(float(b["w"]) * 0.5 - edge, -edge), r.size)


## An opening as a rectangle on its wall (u from the wall's left end, y up).
func _rect_of(g: Dictionary) -> Rect2:
	var off: float = b["w"] * 0.5 if g["side"] < 2 else 0.0
	var y0: float = g["y0"]
	if y0 < b["floor"] + 0.1:
		y0 = -0.1
	return Rect2(g["a"] + off, y0, g["b"] - g["a"], g["y1"] - y0)


## What wall `s` is papered with, room by room (and their skirting boards go on it).
func _papers(s, inside: bool) -> Array:
	var cuts: Array = [0.0, s.length]
	var inv := F.affine_inverse()
	var rooms: Array = b["plan"]["rooms"]
	for rm in rooms:
		var r: Rect2 = rm["r"]
		for p in [r.position, r.end]:
			var u: float = s.local(F * Vector3(p.x, 0, p.y)).x
			if u > 0.05 and u < s.length - 0.05:
				cuts.append(u)
	cuts.sort()
	var out: Array = []
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] < 0.02:
			continue
		var p: Vector3 = inv * s.at(Vector2((cuts[i] + cuts[i + 1]) * 0.5, 1.0), -s.thick - 0.2 if inside else 0.2)
		var m: Material = null
		for k in rooms.size():
			if (rooms[k]["r"] as Rect2).has_point(Vector2(p.x, p.z)):
				m = looks[k]["wall"]
				if looks[k]["skirt"] != null:
					s.skirts.append([cuts[i], cuts[i + 1], inside, Art.flat(looks[k]["skirt"], 0.6)])
				break
		out.append([cuts[i + 1], m])
	return out


static var _cores := {}

## The inside of a broken wall: bricks for brick, blocks or board for the rest.
static func _core(m: Material) -> Material:
	var tex := String(m.get_meta("tex", "")) if m != null else ""
	if not _cores.has(tex):
		match tex:
			"brick":
				_cores[tex] = Art.surface("brick", 1.2, Color(0.82, 0.64, 0.56))
			"siding", "wood":
				_cores[tex] = Art.surface("wood", 1.0, Color(0.92, 0.78, 0.6))
			_:
				_cores[tex] = Art.surface("concrete", 1.0, Color(0.74, 0.7, 0.66))
	return _cores[tex]


static func _is_brick(m: Material) -> bool:
	return _is_of(m, ["brick"])


static func _is_of(m: Material, what: Array) -> bool:
	return m != null and String(m.get_meta("tex", "")) in what


## Wall `k`, made (again): what it's drawn with and its collider.
func _make(k: int) -> void:
	var s = slabs[k]
	if bodies[k] != null:
		# (whatever goes through it does that in this step)
		(bodies[k] as CollisionObject3D).collision_layer = 0
		(bodies[k] as Node).queue_free()
		bodies[k] = null
	var out := {}
	s.build(out)
	parts[k] = out
	if k == ceil_k and not b["top"]:
		return           # (one stands on the next one's floor)
	var body := StaticBody3D.new()
	if k == floor_k:
		# (what drives about downstairs doesn't bump its roof on it; and it's thick enough to land on)
		var low := F.origin.y < 3.35
		if low:
			body.collision_layer = 16
		s.sole = 0.12 if int(b["storey"]) > 1 or low else 0.0
	body.name = "Wall_%d" % k
	body.set_meta("building", idx)
	body.set_meta("wall", k)
	s.collide_at(body, position)
	add_child(body)
	bodies[k] = body


## Draws the walls outside (0), or the ones inside with the floors and ceilings (1).
func _draw(which: int) -> void:
	if skins[which] == null:
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if which == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers |= Art.INDOORS
		add_child(mi)
		skins[which] = mi
	var some: Array = []
	for k in parts.size():
		if _group(k) == which:
			some.append(parts[k])
	(skins[which] as MeshInstance3D).mesh = Slab.mesh_of(Slab.weld(some), position)


var _due: Array = []           # which of its meshes a hole's been made in since they were drawn

func _draw_again() -> void:
	var t0 := Time.get_ticks_usec()
	var list := _due
	_due = []
	for which in list:
		_draw(which)
	Net.slow(t0, "  drawing the walls", 1.5)
	t0 = Time.get_ticks_usec()
	_see_through()
	Net.slow(t0, "  what you see through", 1.5)


## Which of the two meshes slab `k` is in: the walls outside, the floors and the ceilings keep the sun out.
func _group(k: int) -> int:
	return 0 if k < outside or k < slabs.size() and (slabs[k].flat or slabs[k].leans) else 1


## Floors and ceilings, room by room, and the slab between this floor and the next.
func _floors() -> Dictionary:
	var out := {}
	var fl: float = b["floor"]
	var ring: float = b["ring"]
	var hc: float = ring - 0.2
	var x := F.basis.x
	var z := F.basis.z
	var w: float = b["w"]
	var d: float = b["d"]
	var under := Art.surface("concrete", 2.0, Color(0.72, 0.71, 0.69))
	var ctr := Vector3(0, 0, d * 0.5)
	if floor_k < 0:
		Slab.add_box(out, under, F * (ctr + Vector3(0, (fl - 0.006) * 0.5, 0)), Vector3(w - 0.3, fl - 0.006, d - 0.3), x, z)
	if ceil_k < 0 and slopes.is_empty():
		Slab.add_box(out, under, F * (ctr + Vector3(0, (hc + 0.004 + ring) * 0.5, 0)), Vector3(w - 0.3, ring - hc - 0.004, d - 0.3), x, z)
	for k in looks.size():
		var r: Rect2 = b["plan"]["rooms"][k]["r"]
		var c := r.get_center()
		var a := F * Vector3(r.position.x, 0, r.position.y)
		var e := F * Vector3(r.end.x, 0, r.position.y)
		var g := F * Vector3(r.end.x, 0, r.end.y)
		var h := F * Vector3(r.position.x, 0, r.end.y)
		var up := Vector3(0, fl, 0)
		if floor_k < 0:
			Slab._quad(out, looks[k]["floor"], a + up, e + up, g + up, h + up, Vector3.UP)
		up = Vector3(0, hc, 0)
		if ceil_k < 0 and slopes.is_empty():
			Slab._quad(out, looks[k]["ceil"], a + up, e + up, g + up, h + up, Vector3.DOWN)
	if fl > 0.06:
		_raise_floor(fl)
	return out


## A floor that's a little way up is solid (its edges slope, so you can walk in off the street).
func _raise_floor(fl: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	var hw: float = b["w"] * 0.5
	var hd: float = b["d"] * 0.5
	var pts := PackedVector3Array()
	for q in [[0.25, -0.05], [-0.05, fl]]:
		for p in [Vector2(-hw - q[0], -hd - q[0]), Vector2(hw + q[0], -hd - q[0]), Vector2(hw + q[0], hd + q[0]), Vector2(-hw - q[0], hd + q[0])]:
			pts.append(F.basis * Vector3(p.x, q[1], p.y))
	sh.points = pts
	cs.shape = sh
	body.add_child(cs)
	add_child(body)


# ------------------------------------------------------------------ doors and windows

func _fit_out() -> void:
	for g in b["gaps"]:
		if g["kind"] != "open":         # (there's nothing in it)
			_fit(g["side"], _rect_of(g), g)
	var k := 4
	for e in b["plan"]["walls"]:
		var i := 0
		for g in e["gaps"]:
			_fit(k, slabs[k].gaps[i], {"kind": "door", "style": g["style"]})
			i += 1
		k += 1


func _fit(k: int, r: Rect2, g: Dictionary) -> void:
	var s = slabs[k]
	var fl: float = b["floor"]
	if r.position.y < fl and outside == 4:
		r = Rect2(r.position.x, fl, r.size.x, r.end.y - fl)
	var n := fits.size()
	var fit := {"slab": k, "r": r, "kind": g["kind"], "style": g.get("style", ""), "i": n}
	fits.append(fit)
	if b["lost"].has(n):
		fit["lost"] = true
		return
	var node := Node3D.new()
	# its own frame: x along the wall, z out of it, the origin in the middle of the opening's foot
	node.transform = Transform3D(Basis(s.t if s.t.cross(Vector3.UP).dot(s.n) > 0.0 else -s.t, Vector3.UP, s.n), s.at(Vector2(r.get_center().x, r.position.y)) - position)
	add_child(node)
	fit["node"] = node
	Fittings.make(self, fit, node, r.size, s.thick, g)


## Glass that breaks: `fit`'s pane in a collider of its own, so that things can go through it.
func pane(fit: Dictionary, node: Node3D, at: Vector3, size: Vector2, parent: Node3D = null) -> void:
	var glass := Art.mesh_box(parent if parent != null else node, at, Vector3(size.x, size.y, 0.012), Fittings.glass_mat(), Basis(), 0.0)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fit["glass"] = glass
	fit["at"] = at
	fit["size"] = size
	if b["lost"].has("g%d" % fit["i"]):
		glass.queue_free()
		fit["smashed"] = true
		Fittings.teeth(node if parent == null else parent, at, size, fit["i"])
		return
	if parent != null:
		return
	var body := StaticBody3D.new()
	Art.shape_box(body, at, Vector3(size.x, size.y, 0.05))
	body.set_meta("glass", [idx, fit["i"]])
	node.add_child(body)
	fit["body"] = body


# ------------------------------------------------------------------ what's stuck on the outside

func _trim() -> void:
	var i := 0
	for bit in b["bits"]:
		i += 1
		if bit["role"] == "closed":
			continue
		if bit["role"] in ["band", "roof"]:
			_band(bit, i)
			continue
		if b["lost"].has("t%d" % i) or (bit.get("of", bit) as Dictionary).has("lost"):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = bit["mesh"]
		mi.material_override = bit["m"]
		mi.transform = bit["xf"]
		mi.position -= position
		mi.visibility_range_end = bit.get("far", 0.0)
		add_child(mi)
		var L: AABB = bit["L"]
		if not slopes.is_empty():
			var on := _slope_of(L)
			trims.append({"i": "t%d" % i, "side": on, "r": on_slope(on, L), "node": mi, "bit": bit})
			continue
		trims.append({"i": "t%d" % i, "side": bit["side"], "r": _on_side(bit["side"], L), "node": mi, "bit": bit})
	for e in b["mm"]:
		if String(e[0]).contains("win_") or b["lost"].has("m%s%d" % [e[0], e[1]]):
			continue
		var src: Array = batches.get(e[0], [])
		if src.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = src[0].mesh
		mi.material_override = src[1]
		mi.transform = e[2]
		mi.position -= position
		add_child(mi)
		var bars: Array = batches.get(String(e[0]) + "_bars", [])
		if not bars.is_empty():
			var more := MeshInstance3D.new()
			more.mesh = bars[0].mesh
			more.material_override = bars[1]
			mi.add_child(more)
		var L: AABB = F.affine_inverse() * ((e[2] as Transform3D) * src[0].mesh.get_aabb())
		trims.append({"i": "m%s%d" % [e[0], e[1]], "side": e[3], "r": _on_side(e[3], L), "node": mi})


## A box (in the building's frame) as a rectangle on wall `side`.
func _on_side(side: int, L: AABB) -> Rect2:
	if side < 2:
		return Rect2(L.position.x + float(b["w"]) * 0.5, L.position.y, L.size.x, L.size.y)
	return Rect2(L.position.z, L.position.y, L.size.z, L.size.y)


## What stands on the roof is part of the street till it's hit (shells.gd _topple): this is just what of it you
## run into.
func _stand() -> void:
	for th: Dictionary in b.get("over", []):
		var j := over.size()
		over.append(null)
		if b["lost"].has("o%d" % j):
			continue
		var body := StaticBody3D.new()
		body.name = "Over_%d" % j
		var at: Vector3 = (th["L"] as AABB).get_center()
		var inv := Transform3D(F.basis, F * at).affine_inverse()
		var hull := hull_of(th, inv)
		if not hull.is_empty():
			var cs := CollisionShape3D.new()
			cs.shape = ConvexPolygonShape3D.new()
			(cs.shape as ConvexPolygonShape3D).points = hull
			body.add_child(cs)
		for bit: Dictionary in th["bits"] if hull.is_empty() else []:
			if bit.has("label") or bit["mesh"] == null:
				continue
			if bit.has("corners"):
				var one := CollisionShape3D.new()
				one.shape = ConvexPolygonShape3D.new()
				(one.shape as ConvexPolygonShape3D).points = inv * (bit["xf"] as Transform3D) * (bit["corners"] as PackedVector3Array)
				body.add_child(one)
				continue
			var ab: AABB = inv * ((bit["xf"] as Transform3D) * (bit["mesh"] as Mesh).get_aabb())
			Art.shape_box(body, ab.get_center(), ab.size.max(Vector3.ONE * 0.06))
		add_child(body)
		body.transform = Transform3D(F.basis, F * at - position)
		over[j] = body


## If what stands on a roof isn't just boxes: the corners of what's solid of it, seen from `inv`.
static func hull_of(th: Dictionary, inv: Transform3D) -> PackedVector3Array:
	for bit: Dictionary in th["bits"]:
		if bit.has("hull"):
			return inv * ((bit["xf"] as Transform3D) * (bit["hull"] as PackedVector3Array))
	return PackedVector3Array()


## Something that goes all the way round the building: a strip of it on every wall, with gaps
## where the doors are and where the wall's gone.
func _band(bit: Dictionary, i: int) -> void:
	var L: AABB = bit["L"]
	var y0 := maxf(L.position.y, 0.0)
	var y1 := L.end.y
	if y1 - y0 < 0.05:
		return              # (a flat roof: _decks)
	for side in 4:
		var s = slabs[side]
		var out: float = [-L.position.z, L.end.z - b["d"], -b["w"] * 0.5 - L.position.x, L.end.x - b["w"] * 0.5][side]
		if b.has("storey"):
			out = maxf(out, 0.015)
		var spans: Array = [Vector2(-out if side < 2 else 0.0, s.length + (out if side < 2 else 0.0))]
		for g in s.gaps:
			if g.position.y < y1 - 0.02 and g.end.y > y0 + 0.02:
				spans = Slab._less(spans, g.position.x - 0.02, g.end.x + 0.02)
		for c in s.cuts:
			var bx: Rect2 = Slab.box_of(c)
			if bx.position.y < y1 and bx.end.y > minf(y0, float(b["ring"]) - 0.02):
				spans = Slab._less(spans, bx.position.x, bx.end.x)
		for sp in spans:
			if sp.y - sp.x < 0.05:
				continue
			var mi := Art.mesh_box(self, s.at(Vector2((sp.x + sp.y) * 0.5, (y0 + y1) * 0.5), out * 0.5) - position, Vector3(sp.y - sp.x, y1 - y0, out),
				bit["m"], Basis(s.t, Vector3.UP, s.t.cross(Vector3.UP)), 0.0)
			trims.append({"i": "b%d_%d_%d" % [i, side, int(sp.x * 10.0)], "side": side, "r": Rect2(sp.x, minf(y0, float(b["ring"]) - 0.1), sp.y - sp.x, y1 - y0), "node": mi, "band": bit})


# ------------------------------------------------------------------ drawn as one

## Some fifty frames, sills, ledges, lamps and panes make up a house. While nobody breaks any, one mesh
## stands in for them all, one for the glass, and one for what they cast: the welding is done off the main
## thread, _wear() puts it on when it's ready, and undress() takes it off again in time for a piece to go.
var _suit: Array = []        # those meshes
var _under: Array = []       # what they stand in for
var _tailor := -1            # the thread's number while it's being made
var _made := {}
var dress_at := -1           # when to do it again (ms; -1: it's dressed, or being dressed)

func dress() -> void:
	if _tailor >= 0:
		return
	dress_at = -1
	var solid := {}          # one side or both -> pieces, the way tiles.gd welds them
	var glass: Array = []
	var shade: Array = []
	var list: Array = []     # [mesh instance, where it is in here]
	for e in trims:
		if is_instance_valid(e["node"]):
			var xf: Transform3D = (e["node"] as Node3D).transform
			list.append([e["node"], xf])
			for ch in (e["node"] as Node).get_children():      # (the bars of a railing)
				if ch is MeshInstance3D:
					list.append([ch, xf * (ch as Node3D).transform])
	for fit in fits:
		var node = fit.get("node")
		if not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
			continue
		for ch in (node as Node).get_children():
			if ch is MeshInstance3D:
				list.append([ch, (node as Node3D).transform * (ch as Node3D).transform])
	_under.clear()
	for e in list:
		var mi: MeshInstance3D = e[0]
		var mesh := mi.mesh
		if mesh == null or not mi.visible or mi.is_queued_for_deletion():
			continue
		var xf: Transform3D = e[1]
		var ab: AABB = xf * mesh.get_aabb()
		if mi.material_override == Fittings.glass_mat():
			glass.append([mesh, 0, xf, [], null, Art.fetch(mesh, 0), ab])
			_under.append(mi)
			continue
		var codes: Array = []
		for s in mesh.get_surface_count():
			var m := mi.material_override
			if m == null:
				m = mi.get_surface_override_material(s)
			if m == null:
				m = mesh.surface_get_material(s)
			var code := Skins.code(m)
			if code.is_empty():
				break
			codes.append(code)
		if codes.is_empty() or codes.size() < mesh.get_surface_count():
			continue
		for s in codes.size():
			var both: bool = codes[s][2]
			if not solid.has(both):
				solid[both] = []
			solid[both].append([mesh, s, xf, codes[s], null, Art.fetch(mesh, s), ab])
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shade.append([Tiles.shape_of(mesh), xf, null, ab])
		_under.append(mi)
	if _under.size() < 2:
		return
	_made = {}
	var out := _made
	_tailor = WorkerThreadPool.add_task(func() -> void:
		for both in solid:
			out["both" if both else "one"] = Tiles._weld(solid[both], solid[both].any(func(e): return e[3][3]))
		if not glass.is_empty():
			out["glass"] = _glazing(glass)
		if not shade.is_empty():
			out["shade"] = Tiles._weld_shade(shade)
		, false, "a house's frames")


static func _glazing(list: Array) -> Array:
	var center := Tiles._middle(list, 6)
	var off := Transform3D(Basis(), -center)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for e in list:
		var xf: Transform3D = off * (e[2] as Transform3D)
		var base := verts.size()
		verts.append_array(xf * (e[5][Mesh.ARRAY_VERTEX] as PackedVector3Array))
		norms.append_array(Tiles._turned(e[5][Mesh.ARRAY_NORMAL], xf.basis))
		Tiles._add(idx, e[5][Mesh.ARRAY_INDEX], base, xf.basis.determinant() < 0.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, center, []]


## Once a frame (shells.gd): is it ready? Is it time to put it on again?
func wear() -> void:
	if _tailor < 0:
		if dress_at >= 0 and Time.get_ticks_msec() > dress_at:
			dress()
		return
	if not WorkerThreadPool.is_task_completed(_tailor):
		return
	WorkerThreadPool.wait_for_task_completion(_tailor)
	_tailor = -1
	if dress_at >= 0:        # (something's been broken in the meantime)
		_under.clear()
		return
	for key in _made:
		var w: Array = _made[key]
		var mi: MeshInstance3D
		match key:
			"glass":
				mi = Tiles._mesh(w, "Glass", Fittings.glass_mat(), false)
			"shade":
				mi = Tiles._mesh(w, "Shade", Art.shadow_look(), false)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			_:
				mi = Tiles._mesh(w, "Frames", Skins.town(key == "both"), true)
		mi.layers |= Art.INDOORS
		add_child(mi)
		_suit.append(mi)
	_made = {}
	for mi in _under:
		if is_instance_valid(mi):
			RenderingServer.instance_set_visible((mi as MeshInstance3D).get_instance(), false)
			if Net.automated():
				(mi as Node).set_meta("under", _suit[0])      # (for the looks that count)


func undress() -> void:
	dress_at = Time.get_ticks_msec() + 2500
	if _suit.is_empty():
		return
	for mi in _suit:
		(mi as Node).queue_free()
		(mi as Node3D).visible = false
	_suit.clear()
	for mi in _under:
		if is_instance_valid(mi) and (mi as Node).is_inside_tree():
			RenderingServer.instance_set_visible((mi as MeshInstance3D).get_instance(), (mi as Node3D).is_visible_in_tree())
			(mi as Node).remove_meta("under")
	_under.clear()


# ------------------------------------------------------------------ what hides what

## The solid parts of its walls hide what's behind them (as the whole building does when shut).
func _see_through() -> void:
	if occ != null:
		occ.queue_free()
		occ = null
	var vs := PackedVector3Array()
	var ix := PackedInt32Array()
	for s in slabs:
		for r in s.boxes():
			if r.size.x < 0.5 or r.size.y < 1.6:
				continue
			var o := vs.size()
			var e: Rect2 = r.grow(-0.02)
			for p in [e.position, Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)]:
				vs.append(s.at(p, -s.thick * 0.5) - position)
			ix.append_array(PackedInt32Array([o, o + 1, o + 2, o, o + 2, o + 3]))
	if vs.is_empty():
		return
	var a := ArrayOccluder3D.new()
	a.set_arrays(vs, ix)
	occ = OccluderInstance3D.new()
	occ.occluder = a
	add_child(occ)


# ------------------------------------------------------------------ the rooms

## The things in the rooms: call furnish_some() until it says it's done.
func furnish() -> void:
	if furnished:
		return
	furnished = true
	for k in looks.size():
		var r: Rect2 = b["plan"]["rooms"][k]["r"]
		var face: int = b["plan"]["rooms"][k]["face"]
		var wide := r.size.x if face < 2 else r.size.y
		var bays := maxi(2, int(round(wide / 5.8))) if wide > 7.8 else 1
		for i in bays:
			todo.append([k, i, bays])


func furnish_some() -> bool:
	if todo.is_empty():
		return true
	var e: Array = todo.pop_front()
	_furnish(e[0], e[1], e[2])
	return todo.is_empty()


func unfurnish() -> void:
	todo.clear()
	furnished = false
	for r in roots:
		if is_instance_valid(r):
			(r as Node).queue_free()
	roots.clear()
	_all_out()


func _exit_tree() -> void:
	_all_out()
	if _tailor >= 0:
		WorkerThreadPool.wait_for_task_completion(_tailor)
		_tailor = -1
		dress_at = 0


func _all_out() -> void:
	if crowd != null and is_instance_valid(_ppl):
		_ppl.move_out(crowd)
	crowd = null


var _ppl: Node3D = null

## Somebody's in, in some of them: a shop has its keeper and a customer or two, a home now and
## then whoever lives there. The same people for every player.
func _who_is_in(root: Node3D, theme: String, seed: int) -> void:
	var w = get_parent().get("world")
	if w == null or not w.anchors.has("people") or w.anchors["people"] == null:
		return
	_ppl = w.anchors["people"]
	var own := RandomNumberGenerator.new()
	own.seed = idx * 7919 + 17
	var public: bool = _ppl.STAFF.has(theme)
	if own.randf() > (0.88 if public else 0.45):
		return
	if crowd == null:
		crowd = _ppl.add_place(position, Vector2(b["w"], b["d"]).length() * 0.5 + 1.0)
	own.seed = seed + 5
	var most: int = (4 if (b["w"] as float) * (b["d"] as float) < 110.0 else 6) if public else 1
	if not public and crowd.people.size() >= 2 or crowd.people.size() >= 14:
		return
	_ppl.move_in(crowd, idx, theme, root, own, most)


## One room, or one bay of a wide one.
func _furnish(k: int, bay: int, bays: int) -> void:
	var rm: Dictionary = b["plan"]["rooms"][k]
	var r: Rect2 = rm["r"]
	var face: int = rm["face"]
	var wide := r.size.x if face < 2 else r.size.y
	var deep := r.size.y if face < 2 else r.size.x
	if rm["theme"] in Interiors.WHOLE:   # (one hall, however wide)
		if bay > 0:
			return
		bays = 1
	var bw := wide / bays
	var c := r.get_center()
	var yaw: float = [PI, 0.0, -PI * 0.5, PI * 0.5][face]
	var at: Vector2 = [Vector2(c.x, r.position.y), Vector2(c.x, r.end.y), Vector2(r.position.x, c.y), Vector2(r.end.x, c.y)][face]
	var q := Basis(Vector3.UP, yaw)
	var off := q * Vector3((bay - (bays - 1) * 0.5) * bw, 0, 0.35)
	var root := Node3D.new()
	root.name = "Room_%d_%d" % [k, bay]
	var fl: float = rm.get("y", b["floor"])
	root.transform = Transform3D(Basis(), -position) * F * Transform3D(q, Vector3(at.x, fl - FLOOR, at.y) + off)
	add_child(root)
	roots.append(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed(rm) + 31 * bay
	var H: float = rm.get("h", float(b["ring"]) - 0.2) - fl + FLOOR
	var d := deep + 0.35
	root.set_meta("open_l", bay > 0)
	root.set_meta("open_r", bay < bays - 1)
	root.set_meta("again", bay > 0)
	root.set_meta("theme", rm["theme"])
	_keep_clear(root, bw, d, H)
	if b.has("stalls") and b.has("storey"):
		var to := root.transform.affine_inverse() * Transform3D(Basis(), -position) * F
		var mine: Array = []
		for t: Array in b["stalls"]:
			var p := to * Vector3(t[0], 0, t[1])
			if absf(p.x) <= bw * 0.5:
				mine.append([p.x, p.z, to.basis.get_euler().y + float(t[2]), t[3], t[4]])
		root.set_meta("stalls", mine)
	Interiors.fixtures(root, looks[k], bw, d, H)
	Interiors.furnish(root, rm["theme"], bw, d, H, rng, rm["kind"])
	Art.inside_only(root)
	_who_is_in(root, rm["theme"], _seed(rm) + 31 * bay)
	# what was broken in here stays that way
	var gone := _gone(root)
	var no := 0
	for n in root.get_children():
		n.set_meta("no", no)
		if gone.has(no):
			n.queue_free()
		elif n is RigidBody3D:
			n.set_meta("room", [gone, no, idx, String(root.name)])     # (idx and name: whoever picks it up tells the others which)
		no += 1
	for i in slabs.size():
		for hole in b["cuts"].get(i, []):
			var rng2 := RandomNumberGenerator.new()
			rng2.seed = i
			_shock(root, i, hole, _last_vel if _last_cut_at > Time.get_ticks_msec() - 2500 else Vector3.ZERO, rng2, true)


## Nothing goes in front of the room's doors, nothing tall in front of its windows, and nothing
## hangs where the wall isn't.
func _keep_clear(root: Node3D, w: float, d: float, H: float) -> void:
	var inv: Transform3D = (Transform3D(Basis(), position) * root.transform).affine_inverse()
	var clear: Array = []
	var low: Array = []
	var walls: Array = []
	for fit in fits:
		var s = slabs[fit["slab"]]
		var r: Rect2 = fit["r"]
		var a: Vector3 = inv * s.at(Vector2(r.position.x, 0), -s.thick * 0.5)
		var e: Vector3 = inv * s.at(Vector2(r.end.x, 0), -s.thick * 0.5)
		var lo := Vector2(minf(a.x, e.x), minf(a.z, e.z))
		var hi := Vector2(maxf(a.x, e.x), maxf(a.z, e.z))
		var room := Rect2(-w * 0.5, -d, w, d)
		var foot: float = r.position.y - (root.position.y + position.y - F.origin.y)
		if not room.grow(0.3).intersects(Rect2(lo, hi - lo).grow(0.05)) or foot > H or foot + r.size.y < 0.2:
			continue
		var along_x := hi.x - lo.x > hi.y - lo.y
		if fit["kind"] in ["door", "gate"]:
			var reach := 1.05
			clear.append(Rect2(lo - (Vector2(0.12, reach) if along_x else Vector2(reach, 0.12)),
				hi - lo + (Vector2(0.24, reach * 2.0) if along_x else Vector2(reach * 2.0, 0.24))))
		else:
			low.append(Rect2(lo - Vector2(0.45, 0.45), hi - lo + Vector2(0.9, 0.9)))
		# (which wall: 0 the back one, -1 the left, 1 the right, 2 the front)
		var which := 0 if along_x and lo.y < -d * 0.5 else 2 if along_x else -1 if lo.x < 0.0 else 1
		walls.append([which, (lo.x if along_x else lo.y) - 0.1, (hi.x if along_x else hi.y) + 0.1, foot, foot + r.size.y])
	# (nor where the chimney goes up)
	for th: Dictionary in b.get("over", []) if b["kind"] == "house" else []:
		var M: AABB = inv * (F * (th["L"] as AABB))
		if M.position.y < 1.0:
			clear.append(Rect2(M.position.x - 0.05, M.position.z - 0.05, M.size.x + 0.1, M.size.z + 0.1))
	root.set_meta("clear", clear)
	root.set_meta("low", low)
	root.set_meta("holes_in", walls)


## What kind of room there is at `w` ("" for none).
func theme_at(w: Vector3) -> String:
	var p: Vector3 = F.affine_inverse() * w
	for rm in b["plan"]["rooms"]:
		if (rm["r"] as Rect2).grow(0.2).has_point(Vector2(p.x, p.z)):
			return rm["theme"]
	return ""


# ------------------------------------------------------------------ breaking it

## Something came through wall `k`: `poly` is what it took out of it. Every player gets the same.
func cut(k: int, poly: PackedVector2Array, vel: Vector3, rng: RandomNumberGenerator, show: bool) -> void:
	if k < 0 or k >= slabs.size():
		return
	undress()
	var s = slabs[k]
	var t0 := Time.get_ticks_usec()
	if show:
		_last_vel = vel
		_last_cut_at = Time.get_ticks_msec()
	s.cut(poly)
	Net.slow(t0, "  the hole", 1.5)
	t0 = Time.get_ticks_usec()
	_make(k)
	Net.slow(t0, "  the wall again", 1.5)
	# (several holes in one go get drawn once)
	if not _due.has(_group(k)):
		_due.append(_group(k))
		if _due.size() == 1:
			_draw_again.call_deferred()
	for fit in fits:
		if fit["slab"] == k and not fit.has("lost") and _share(fit["r"], poly) > 0.22:
			lose(fit, vel, rng, show)
	var bx: Rect2 = Slab.box_of(poly)
	for e in trims.duplicate():
		if e["side"] != k:
			continue
		var r: Rect2 = e["r"]
		if not r.intersects(bx):
			continue
		var part := _share(r, poly)
		if part < 0.02 or (part < 0.2 and r.size.x < 1.5):
			continue
		trims.erase(e)
		var node: Node3D = e["node"]
		if not is_instance_valid(node):
			continue
		if r.size.x > 1.5 and part < 0.9:
			_shorten(e, r, bx, s)
		else:
			b["lost"][e["i"]] = true
			if show:
				_fling(node, r.size, vel, rng)
		node.queue_free()
	for root in roots:
		if is_instance_valid(root):
			_shock(root, k, poly, vel, rng, show)
	for l in b["labels"]:
		if is_instance_valid(l) and l.visible:
			var p: Vector3 = s.local(l.global_position)
			if absf(p.z) < 0.6 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.y), poly):
				l.visible = false


## A piece is gone out of wall `k`: what hung on it comes down, and what stood against it gets the bricks.
## (`show`: or it's long gone.)
func _shock(root: Node3D, k: int, poly: PackedVector2Array, vel: Vector3, rng: RandomNumberGenerator, show: bool) -> void:
	var s = slabs[k]
	var bx: Rect2 = Slab.box_of(poly)
	var inv := Transform3D(Basis(s.t, s.up, s.n), s.org).affine_inverse()
	var gone := _gone(root)
	for n in root.get_children():
		if not n is Node3D or n is Light3D or n is Marker3D or n.has_meta("smashed"):
			continue
		var body := n as RigidBody3D
		var no: int = n.get_meta("no", -1)
		if n is Label3D:
			var p: Vector3 = s.local((n as Node3D).global_position)
			if (absf(p.z) < 0.15 or absf(p.z + s.thick) < 0.15) and Geometry2D.is_point_in_polygon(Vector2(p.x, p.y), poly):
				gone[no] = true
				n.queue_free()
			continue
		var it: Node3D = body.get_meta("model") if body != null and body.has_meta("model") else n
		var box := Interiors.bounds(it)
		if box.size == Vector3.ZERO:
			continue
		var a: AABB = (inv * it.global_transform) * box
		# how far in front of the face it's on
		var off: float = a.position.z if a.get_center().z > -s.thick * 0.5 else -s.thick - a.end.z
		var r := Rect2(a.position.x, a.position.y, a.size.x, a.size.y)
		if off > (0.18 if body == null else 0.75) or not r.intersects(bx):
			continue
		if s.flat:
			# (over the hole, or half over it: then it'll tip in by itself)
			var over := _share(r, poly)
			if body != null and over > 0.0:
				body.sleeping = false
			if over < (0.45 if off > -0.5 or body == null else 0.2):
				continue
		elif body == null and (a.size.y < 0.05 and a.position.y < 0.3 or _share(r, poly) < 0.12 and s.solid(r.get_center())):
			continue      # (a rug; or it still hangs)
		if body != null and not s.flat and _share(r.grow(0.1), poly) < 0.2:
			continue
		if not show or vel == Vector3.ZERO:
			gone[no] = true
			n.queue_free()
			continue
		var out := vel * rng.randf_range(0.35, 0.8) + Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.6, 2.4), rng.randf_range(-1.2, 1.2))
		var spin := Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), rng.randf_range(-6, 6))
		if body == null:
			gone[no] = true
			Fx._track(Interiors.loosen(root, n, out, spin), 20.0)
		else:
			body.sleeping = false
			body.linear_velocity = out
			body.angular_velocity = spin * 0.6
			Smash.knocked(get_parent().get("world"), body, body.get_meta("kind", ""), null, vel.length() * 0.8 + 1.5)


## Every player: something big (its box `lo`..`hi` at `xf`) goes through the rooms at `vel`. The furniture is
## knocked about by the physics; what hangs and stands still is this one's business.
func brush(xf: Transform3D, lo: Vector3, hi: Vector3, vel: Vector3) -> void:
	var inv := xf.affine_inverse()
	var mid := (lo + hi) * 0.5
	var half := (hi - lo) * 0.5
	var reach := half.length()
	var c := xf * mid
	for root in roots:
		if not is_instance_valid(root):
			continue
		var l: Vector3 = (root as Node3D).to_local(c)
		var w: float = root.get_meta("w", 6.0)
		var d: float = root.get_meta("d", 6.0)
		if absf(l.x) > w * 0.5 + reach or l.z > reach or l.z < -d - reach:
			continue
		for n in root.get_children():
			if n is CollisionObject3D or n is Light3D or n is Label3D or not n is Node3D or n.is_queued_for_deletion():
				continue
			var a: AABB = n.get_meta("aabb", AABB())
			if a.size == Vector3.ZERO:
				a = Interiors.bounds(n)
				n.set_meta("aabb", a)
				if a.size == Vector3.ZERO:
					continue
			var p: Vector3 = inv * ((n as Node3D).global_transform * a.get_center())
			var e := minf(a.size.length() * 0.35, 0.6)
			if absf(p.x - mid.x) > half.x + e or absf(p.z - mid.z) > half.z + e or absf(p.y - mid.y) > half.y + minf(a.size.y * 0.5, 0.4) or a.size.y < 0.05 and p.y < 0.4:
				continue
			_gone(root)[int(n.get_meta("no", -1))] = true
			Fx._track(Interiors.loosen(root, n, vel * randf_range(0.6, 1.0) + Vector3(randf_range(-1, 1), randf_range(0.5, 2.0), randf_range(-1, 1)),
				Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))), 20.0)


## What's been broken in room `root` (by number, in the order it was furnished).
func _gone(root: Node3D) -> Dictionary:
	if not b.has("gone"):
		b["gone"] = {}
	var key := String(root.name)
	if not b["gone"].has(key):
		b["gone"][key] = {}
	return b["gone"][key]


## How much of rectangle `r` polygon `p` covers.
static func _share(r: Rect2, p: PackedVector2Array) -> float:
	var hit := 0
	for i in 5:
		for j in 4:
			if Geometry2D.is_point_in_polygon(r.position + r.size * Vector2((i + 0.5) / 5.0, (j + 0.5) / 4.0), p):
				hit += 1
	return hit / 20.0


## A long strip with a piece out of the middle: what's left of it either side stays up.
func _shorten(e: Dictionary, r: Rect2, bx: Rect2, s) -> void:
	var src: MeshInstance3D = e["node"]
	var ab: AABB = src.transform * src.mesh.get_aabb()
	var out: float = s.local(ab.get_center() + position).z
	var deep := absf(ab.size.dot(s.n))
	for sp in Slab._less([Vector2(r.position.x, r.end.x)], bx.position.x, bx.end.x):
		if sp.y - sp.x < 0.15:
			continue
		var mi := Art.mesh_box(self, s.at(Vector2((sp.x + sp.y) * 0.5, r.get_center().y), out) - position, Vector3(sp.y - sp.x, r.size.y, deep),
			src.material_override, Basis(s.t, Vector3.UP, s.t.cross(Vector3.UP)), 0.0)
		trims.append({"i": String(e["i"]) + "_%d" % int(sp.x * 10.0), "side": e["side"], "r": Rect2(sp.x, r.position.y, sp.y - sp.x, r.size.y), "node": mi})


## A copy of `node` goes flying.
func _fling(node: Node3D, size: Vector2, vel: Vector3, rng: RandomNumberGenerator) -> void:
	var src := node as MeshInstance3D
	if src == null or src.mesh == null:
		return
	var body := RigidBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 1 | 16
	body.mass = 6.0
	var ab := src.mesh.get_aabb()
	var sc := src.transform.basis.get_scale()
	Art.shape_box(body, ab.get_center() * sc, (ab.size * sc).max(Vector3(0.05, 0.05, 0.05)) * 0.9)
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	mi.material_override = src.material_override
	mi.scale = sc
	for ch in src.get_children():
		if ch is MeshInstance3D:
			var more := MeshInstance3D.new()
			more.mesh = ch.mesh
			more.material_override = ch.material_override
			mi.add_child(more)
	body.add_child(mi)
	get_parent().add_child(body)
	body.global_transform = Transform3D(src.global_transform.basis.orthonormalized(), src.global_position)
	body.linear_velocity = vel * rng.randf_range(0.3, 0.7) + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(1.0, 3.0), rng.randf_range(-1.5, 1.5))
	body.angular_velocity = Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), rng.randf_range(-6, 6))
	Art.smooth(body)
	Fx._track(body, 14.0)


## A window or a door is gone, frame and all.
func lose(fit: Dictionary, vel: Vector3, rng: RandomNumberGenerator, show: bool) -> void:
	if fit.has("lost"):
		return
	undress()
	fit["lost"] = true
	b["lost"][fit["i"]] = true
	if show and fit.has("glass") and not fit.has("smashed"):
		_shatter(fit, vel)
	if show and fit.has("leaves"):
		for leaf in fit["leaves"]:
			_throw_leaf(leaf, vel, rng)
	if is_instance_valid(fit.get("node")):
		(fit["node"] as Node).queue_free()


func _throw_leaf(leaf: Dictionary, vel: Vector3, rng: RandomNumberGenerator) -> void:
	var piv: Node3D = leaf["pivot"]
	if not is_instance_valid(piv):
		return
	var body := RigidBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 1 | 16
	body.mass = 22.0
	Art.shape_box(body, leaf["mid"], (leaf["size"] as Vector3) * 0.96)
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = leaf["mid"]
	for mi in piv.get_children():
		if mi is MeshInstance3D:
			var c := MeshInstance3D.new()
			c.mesh = mi.mesh
			c.material_override = mi.material_override
			c.transform = mi.transform
			body.add_child(c)
	get_parent().add_child(body)
	body.global_transform = piv.global_transform.orthonormalized()
	body.linear_velocity = vel * rng.randf_range(0.5, 0.9) + Vector3(0, rng.randf_range(1.0, 2.6), 0)
	body.angular_velocity = Vector3(rng.randf_range(-3, 3), rng.randf_range(-5, 5), rng.randf_range(-3, 3))
	Art.smooth(body)
	Fx._track(body, 25.0)


## Only the glass goes: the frame stays, with teeth in it.
func smash_glass(i: int, vel: Vector3, show := true) -> bool:
	if i < 0 or i >= fits.size():
		return false
	var fit: Dictionary = fits[i]
	if fit.has("lost") or fit.has("smashed") or not fit.has("glass"):
		return false
	undress()
	fit["smashed"] = true
	b["lost"]["g%d" % i] = true
	if show:
		_shatter(fit, vel)
	if is_instance_valid(fit.get("body")):
		(fit["body"] as Node).queue_free()
	var g: MeshInstance3D = fit["glass"]
	if is_instance_valid(g):
		Fittings.teeth(g.get_parent(), fit["at"], fit["size"], i)
		g.queue_free()
	return true


func _shatter(fit: Dictionary, vel: Vector3) -> void:
	var g: MeshInstance3D = fit["glass"]
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	var size: Vector2 = fit["size"]
	var area := size.x * size.y
	Burst.glass(get_parent(), g.global_transform, size, vel, F.origin.y + b["floor"])
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		sfx.play_at("shatter", g.global_position, clampf(-2.0 + area, -2.0, 5.0), randf_range(0.85, 1.15))
