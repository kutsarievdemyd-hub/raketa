## The town's buildings, and which of them are open. From afar a building is a box with things
## stuck on it, baked together with the rest of its street. When somebody comes near, or is
## about to come through the wall, it opens (shell.gd): the baked ground floor is taken out of
## the street and real walls, doors, windows and rooms stand there instead. When everybody has
## gone it shuts again, unless something has been broken: a hole in a wall stays.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Slab = preload("res://scripts/slab.gd")
const Shell = preload("res://scripts/shell.gd")
const Fittings = preload("res://scripts/fittings.gd")
const Burst = preload("res://scripts/burst.gd")
const Solids = preload("res://scripts/solids.gd")
const Crash = preload("res://scripts/crash.gd")
const Fx = preload("res://scripts/fx.gd")

const CELL := 8.0
const RING := 3.4      # how high the walls that come apart go, unless a building says otherwise

static var bs: Array = []          # the town's buildings (city.gd _register)
static var _grid := {}             # squares of CELL metres -> the buildings that touch them
static var batches := {}           # "win_frame", "sill"... -> [what has its mesh, its material]

var world: Node
var opened := {}                   # building -> its Shell
var _clock := 0.0
var _queue: Array = []             # shells with rooms still to furnish
var keep := {}                     # buildings that stay open whoever's near (tests)


static func reset() -> void:
	bs = []
	_grid.clear()
	batches.clear()
	Shell.batches = batches
	Fittings.reset()
	Burst.reset()


# ------------------------------------------------------------------ sorting out who's who

const WINDOWS := ["win_frame", "lwin_frame", "mwin_frame"]
const PANES := ["win_lit", "win_dark", "win_sky", "win_curtain", "lwin_lit", "lwin_dark", "lwin_sky", "lwin_curtain",
	"mwin_lit", "mwin_dark", "mwin_sky", "mwin_curtain"]
const LEDGES := ["sill", "lintel", "ac", "flower"]

## Goes through the finished town and works out what belongs to which building's ground floor:
## its walls, the openings in them, and what's stuck on them. (After everything's been put up,
## before it's baked together: _instance_pass notes where each piece went.)
static func sort_out(c: Dictionary) -> void:
	bs = c["buildings"]
	_grid.clear()
	for i in bs.size():
		_know(bs[i], i)
	for node in (c["root"] as Node).get_children():
		if node is MeshInstance3D:
			_take(node, (node as Node3D).transform)
		elif node is Label3D:
			_take_label(node, (node as Node3D).position)
		elif node.has_meta("house"):
			for sub in node.get_children():
				var xf: Transform3D = (node as Node3D).transform * (sub as Node3D).transform
				if sub is MeshInstance3D:
					_take(sub, xf)
				elif sub is Label3D:
					_take_label(sub, xf.origin)
	# windows (their frames say where the openings are), then the panes and the sills to them
	for keys in [WINDOWS, PANES, LEDGES]:
		for key in keys:
			var xs: Array = c[key]
			for i in xs.size():
				_take_window(xs, key, i)


## What there is to know about a building before it's opened.
static func _know(b: Dictionary, i: int) -> void:
	var n: Vector3 = b.get("n", b.get("shop_n", b.get("front", Vector3(0, 0, 1))))
	n = Vector3(signf(n.x), 0, 0) if absf(n.x) > 0.5 else Vector3(0, 0, signf(n.z))
	var r: Rect2 = b["rect"]
	var c := r.get_center()
	var foot := Vector3(c.x + n.x * r.size.x * 0.5, 0, c.y + n.z * r.size.y * 0.5)
	b["idx"] = i
	b["n"] = n
	b["F"] = Transform3D(Basis(Vector3.UP.cross(-n), Vector3.UP, -n), foot)
	b["w"] = r.size.x if absf(n.z) > 0.5 else r.size.y
	b["d"] = r.size.y if absf(n.z) > 0.5 else r.size.x
	b["ring"] = minf(b.get("ring", RING), b["h"])
	b["floor"] = b.get("floor", 0.035)
	b["free"] = _free.bind(i)
	b["cuts"] = {}
	b["lost"] = {}
	for key in ["bits", "mm", "walls", "labels"]:
		b[key] = []
	b["gaps"] = (b.get("own_gaps", []) as Array).duplicate(true)
	var g := r.grow(1.6)
	for gx in range(floori(g.position.x / CELL), floori(g.end.x / CELL) + 1):
		for gz in range(floori(g.position.y / CELL), floori(g.end.y / CELL) + 1):
			var q := Vector2i(gx, gz)
			if not _grid.has(q):
				_grid[q] = PackedInt32Array()
			var list: PackedInt32Array = _grid[q]
			list.append(i)
			_grid[q] = list


## The buildings within `reach` metres of (x, z): [[index, how far], ...].
static func near(p: Vector2, reach: float) -> Array:
	var out: Array = []
	var seen := {}
	for gx in range(floori((p.x - reach) / CELL), floori((p.x + reach) / CELL) + 1):
		for gz in range(floori((p.y - reach) / CELL), floori((p.y + reach) / CELL) + 1):
			for i in _grid.get(Vector2i(gx, gz), PackedInt32Array()):
				if seen.has(i):
					continue
				seen[i] = true
				var d := dist(bs[i]["rect"], p)
				if d <= reach:
					out.append([i, d])
	return out


static func dist(r: Rect2, p: Vector2) -> float:
	var q := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0))
	return q.length()


## Is there room to step out of building `i` on its `side`, at `at` along it?
static func _free(side: int, at: float, i: int) -> bool:
	var b: Dictionary = bs[i]
	var p: Vector3
	match side:
		0:
			p = b["F"] * Vector3(at, 0, -0.9)
		1:
			p = b["F"] * Vector3(at, 0, b["d"] + 0.9)
		2:
			p = b["F"] * Vector3(-b["w"] * 0.5 - 0.9, 0, at)
		_:
			p = b["F"] * Vector3(b["w"] * 0.5 + 0.9, 0, at)
	for e in near(Vector2(p.x, p.z), 0.7):
		if e[0] != i:
			return false
	return true


## The side of building `b` a thing at `c` (in the building's frame) is on.
static func side_of(b: Dictionary, c: Vector3) -> int:
	var w: float = b["w"]
	var ds: Array = [absf(c.z), absf(c.z - b["d"]), absf(c.x + w * 0.5), absf(c.x - w * 0.5)]
	var best := 0
	for k in 4:
		if ds[k] < ds[best] - 0.001:
			best = k
	return best


static var _boxes := {}

static func _box_of(mesh: Mesh) -> AABB:
	var id := mesh.get_instance_id()
	if not _boxes.has(id):
		_boxes[id] = mesh.get_aabb()
	return _boxes[id]


## A mesh of the town: if it's part of some building's ground floor, that building remembers it.
static func _take(mi: MeshInstance3D, xf: Transform3D) -> void:
	if mi.mesh == null or xf.origin.y > 14.0 or mi.has_meta("smash") or mi.has_meta("street") or not mi.visible:
		return
	var ab: AABB = xf * mi.mesh.get_aabb()
	if ab.position.y > 9.0 or (ab.size.y < 0.06 and ab.position.y < 0.12):
		return
	var at := ab.get_center()
	var best := -1
	var how := 0.75
	var flat := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)
	for e in near(Vector2(at.x, at.z), 3.2):
		var b: Dictionary = bs[e[0]]
		if ab.position.y > float(b["ring"]) - 0.16 or at.y > float(b["ring"]) or not (b["rect"] as Rect2).grow(0.3).intersects(flat):
			continue   # (it's a floor up, or it's the roof, whose eaves hang down a bit)
		var d: float = dist(b["rect"], Vector2(at.x, at.z))
		if best < 0 or d < how:
			how = d
			best = e[0]
	if best < 0:
		return
	var b: Dictionary = bs[best]
	var L: AABB = (b["F"] as Transform3D).affine_inverse() * ab
	var w: float = b["w"]
	var d: float = b["d"]
	var role := "trim"
	if mi.has_meta("wall"):
		if L.end.y > float(b["ring"]) + 0.1:
			return
		b["walls"].append({"a": L.position.x, "b": L.end.x, "m": mi.material_override})
		role = "closed"
	elif mi.has_meta("gap"):
		_gap(b, L, mi.get_meta("gap"), mi.material_override)
		role = "closed"
	elif mi.has_meta("closed"):
		role = "closed"
	elif L.size.x > w - 0.6 and L.size.z > d - 0.6:
		if L.size.y > 1.2:
			return
		role = "band"
	elif L.position.z > 0.35 and L.end.z < d - 0.35 and L.position.x > -w * 0.5 + 0.35 and L.end.x < w * 0.5 - 0.35:
		return   # (inside, like a chimney: it's there whether the house is open or not)
	var bit := {"mesh": mi.mesh, "xf": xf, "m": mi.material_override, "role": role, "L": L, "side": side_of(b, L.get_center()),
		"far": mi.visibility_range_end, "node": mi}
	mi.set_meta("bit", bit)
	b["bits"].append(bit)


static func _take_label(l: Label3D, at: Vector3) -> void:
	if at.y > 9.0:
		return
	for e in near(Vector2(at.x, at.z), 0.7):
		if at.y < bs[e[0]]["ring"]:
			bs[e[0]]["labels"].append(l)
			return


## An opening: where box `L` (in the building's frame) lies on its wall.
static func _gap(b: Dictionary, L: AABB, how: Dictionary, m: Material) -> void:
	var side: int = how.get("side", side_of(b, L.get_center()))
	var along := Vector2(L.position.x, L.end.x) if side < 2 else Vector2(L.position.z, L.end.z)
	# (wide glass doors come in twos, with a post between them)
	var parts: int = how.get("split", 1)
	var wide := (along.y - along.x) / parts
	for k in parts:
		var g := {"side": side, "a": along.x + wide * k + (0.06 if k > 0 else 0.0), "b": along.x + wide * (k + 1) - (0.06 if k < parts - 1 else 0.0),
			"y0": maxf(L.position.y, 0.0), "y1": minf(L.end.y, float(b["ring"]) - 0.06), "kind": "door", "style": "flat", "m": m}
		g.merge(how, true)
		b["gaps"].append(g)


## Window `i` of a batch (or the pane, the sill or the flower box that goes with it).
static func _take_window(xs: Array, key: String, i: int) -> void:
	var x: Transform3D = xs[i]
	if x.origin.y > 9.0:
		return
	var n := x.basis.z.normalized()
	var p := x.origin - n * 0.35
	for e in near(Vector2(p.x, p.z), 0.0):
		var b: Dictionary = bs[e[0]]
		var L: Vector3 = (b["F"] as Transform3D).affine_inverse() * x.origin
		var side := side_of(b, L)
		var u := L.x if side < 2 else L.z
		if key in WINDOWS:
			var sc := x.basis.get_scale()
			var half := Vector2(0.6 * sc.x, 0.75 * sc.y)
			if L.y + half.y > float(b["ring"]) - 0.05:
				return
			if _in_a_door(b, side, u, half.x + 0.17, L.y):
				xs[i] = Transform3D(Basis.from_scale(Vector3.ZERO), x.origin)
				return
			b["gaps"].append({"side": side, "a": u - half.x, "b": u + half.x, "y0": L.y - half.y, "y1": L.y + half.y, "kind": "win",
				"pre": key.trim_suffix("win_frame")})
		else:
			if L.y > float(b["ring"]):
				return
			if _in_a_door(b, side, u, 0.62, L.y if key in PANES else L.y + (0.9 if key != "lintel" else -0.9)):
				xs[i] = Transform3D(Basis.from_scale(Vector3.ZERO), x.origin)
				return
			if key in PANES and not _has_window(b, side, u):
				return
		b["mm"].append([key, i, x, side])
		return


static func _in_a_door(b: Dictionary, side: int, u: float, half: float, y: float) -> bool:
	for g in b["gaps"]:
		if g["side"] == side and g["kind"] != "win" and u + half > g["a"] and u - half < g["b"] and y > g["y0"] - 0.8 and y < g["y1"] + 0.6:
			return true
	return false


static func _has_window(b: Dictionary, side: int, u: float) -> bool:
	for g in b["gaps"]:
		if g["side"] == side and g["kind"] == "win" and u > g["a"] and u < g["b"]:
			return true
	return false


# ------------------------------------------------------------------ in and out of the bake

const GONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

## Takes building `b`'s ground floor out of the baked street, or puts it back.
static func lift_out(b: Dictionary, out: bool) -> void:
	for bit in b["bits"]:
		if bit.has("lost"):
			continue       # (a post of its porch that somebody drove into: solids.gd)
		Solids.show_bit(bit, not out)
	for e in b["mm"]:
		if (e[4] as Dictionary).has("rid"):
			Solids.show_bit(e[4], not out)
		elif batches.has(e[0]) and batches[e[0]][0] is MultiMesh:
			(batches[e[0]][0] as MultiMesh).set_instance_transform(e[1], GONE if out else e[2])


# ------------------------------------------------------------------ opening and shutting

## Opens building `i` (its walls and doors at once; the furniture follows bit by bit).
func open(i: int) -> Shell:
	if opened.has(i):
		return opened[i]
	var b: Dictionary = bs[i]
	var t0 := Time.get_ticks_usec()
	var sh := Shell.new()
	sh.setup(b)
	opened[i] = sh
	add_child(sh)
	sh.raise()
	lift_out(b, true)
	_body(b, true)
	if b.has("occ") and is_instance_valid(b["occ"]):
		_occluder(b, true)
	Net.slow(t0, "opening building %d" % i, 3.0)
	return sh


## A building that was put up open and stays that way (walkup.gd).
func adopt(sh: Shell) -> void:
	sh.reparent(self)
	opened[sh.idx] = sh
	keep[sh.idx] = true


func shut(i: int) -> void:
	var sh = opened.get(i)
	if sh == null:
		return
	var b: Dictionary = bs[i]
	opened.erase(i)
	_queue.erase(sh)
	sh.queue_free()
	lift_out(b, false)
	_body(b, false)
	if b.has("occ") and is_instance_valid(b["occ"]):
		_occluder(b, false)


## The building's own collider: all of it when it's shut, only what's above the ground floor
## when it's open.
static func _body(b: Dictionary, is_open: bool) -> void:
	var body: Node = b["body"]
	if not is_instance_valid(body):
		return
	var cs: CollisionShape3D = null
	for ch in body.get_children():
		if ch is CollisionShape3D and ch.shape is BoxShape3D:
			cs = ch
			break
	if cs == null:
		return
	if not b.has("full"):
		b["full"] = [(cs.shape as BoxShape3D).size, cs.position]
	var size: Vector3 = b["full"][0]
	var at: Vector3 = b["full"][1]
	if is_open:
		var foot: float = (body as Node3D).global_position.y + at.y - size.y * 0.5
		# (a truck is higher than a room in somebody's house: it goes in all the same)
		var cut := maxf(float(b["ring"]), 3.45) - foot
		if cut >= size.y - 0.05:
			cs.disabled = true
			return
		at.y += cut * 0.5
		size.y -= cut
	cs.disabled = false
	(cs.shape as BoxShape3D).size = size
	cs.position = at


static func _occluder(b: Dictionary, is_open: bool) -> void:
	var occ: OccluderInstance3D = b["occ"]
	var box := occ.occluder as BoxOccluder3D
	if not b.has("occ_full"):
		b["occ_full"] = [box.size, occ.position]
	var size: Vector3 = b["occ_full"][0]
	var at: Vector3 = b["occ_full"][1]
	if is_open:
		var top := at.y + size.y * 0.5
		var foot := float(b["ring"]) + 0.3
		if top - foot < 0.6:
			occ.visible = false
			return
		size.y = top - foot
		at.y = (top + foot) * 0.5
	occ.visible = true
	box.size = size
	occ.position = at


# ------------------------------------------------------------------ who needs what open

const SEE := 21.0       # a shop with a window this near is open
const SEE_LESS := 12.0  # and anything else this near
const HOLD := 7.0       # it shuts when everybody's this much further off
const AHEAD := 1.25     # seconds: what a fast car is about to reach is open before it gets there

func _physics_process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.1
		_look_round()
	_doors(delta)
	if not opened.is_empty():
		_brush()


## Whoever drives about inside a building takes what hangs there along.
func _brush() -> void:
	for v in world.vehicles:
		if v == null or not is_instance_valid(v) or v.kind == "ship":
			continue
		var vel: Vector3 = v.linear_velocity if v.is_host else v.seen_velocity
		if vel.length_squared() < 1.0:
			continue
		var c: Vector3 = v.global_transform * v.hull_c
		if c.y > 9.0:
			continue
		for e in near(Vector2(c.x, c.z), 0.5):
			var sh = opened.get(e[0])
			if sh != null and not sh.roots.is_empty():
				sh.brush(v.global_transform, v.hull_c - v.hull_e, v.hull_c + v.hull_e, vel)


func _process(_delta: float) -> void:
	for i in opened:
		(opened[i] as Shell).wear()
	# a room (or a part of one) a frame
	while not _queue.is_empty():
		var sh: Shell = _queue[0]
		var t0 := Time.get_ticks_usec()
		if not is_instance_valid(sh) or sh.furnish_some():
			_queue.pop_front()
			Net.slow(t0, "the last room of a building", 3.0)
			continue
		Net.slow(t0, "a room of building %d" % sh.idx, 3.0)
		return


## Where the people and the vehicles are: [[position, velocity, is it somebody on foot], ...].
func _who() -> Array:
	return world.whereabouts()


func _look_round() -> void:
	var want := {}
	for w in _who():
		var p := Vector2(w[0].x, w[0].z)
		var v := Vector2(w[1].x, w[1].z)
		var speed := v.length()
		var slow := speed < 6.0
		for e in near(p, SEE if slow else 5.0):
			var b: Dictionary = bs[e[0]]
			var reach := (SEE if b.get("shop", false) or b.has("layout") else SEE_LESS) if slow else 4.0
			if e[1] < reach:
				want[e[0]] = minf(want.get(e[0], 99.0), e[1])
		if speed > 3.0:
			# what's in its way
			var steps := int(ceil(speed * AHEAD / 4.0))
			for k in range(1, steps + 1):
				for e in near(p + v * (AHEAD * k / steps), 2.4):
					want[e[0]] = minf(want.get(e[0], 99.0), e[1] + 0.2 * k)
	# the nearest one first, one at a time: nobody should notice
	var pick := -1
	for i in want:
		if not opened.has(i) and (pick < 0 or want[i] < want[pick]):
			pick = i
	if pick >= 0:
		open(pick)
	for i in want:
		var sh = opened.get(i)
		if sh != null and not sh.furnished:
			sh.furnish()
			_queue.append(sh)
			break
	# and what nobody's near any more
	for i in opened.keys():
		if want.has(i) or i == pick or keep.has(i):
			continue
		var far := INF
		for w in _who():
			far = minf(far, dist(bs[i]["rect"], Vector2(w[0].x, w[0].z)))
		if far < SEE + HOLD:
			continue
		var broken: bool = not bs[i]["cuts"].is_empty() or not bs[i]["lost"].is_empty()
		if broken:
			if far > 55.0 and opened[i].furnished:
				_queue.erase(opened[i])
				opened[i].unfurnish()
		elif not world.anything_in(bs[i]["rect"]):
			shut(i)
		return


# ------------------------------------------------------------------ doors

## Doors open for whoever walks up to them, away from them, and shut again behind them.
func _doors(delta: float) -> void:
	var who: Array = []
	var cars: Array = []
	for w in _who():
		if w[2]:
			who.append(w[0])
		elif (w[1] as Vector3).length() < 9.0:
			cars.append(w[0])
	for i in opened:
		var sh: Shell = opened[i]
		var rect: Rect2 = (sh.b["rect"] as Rect2).grow(3.0)
		var here: Array = who.filter(func(p: Vector3) -> bool: return rect.has_point(Vector2(p.x, p.z)))
		var wide_rect := rect.grow(6.0)
		var by_car: Array = cars.filter(func(p: Vector3) -> bool: return wide_rect.has_point(Vector2(p.x, p.z)))
		if sh.crowd != null:
			for p in sh.crowd.people:
				if p.panic > 0.0:
					here.append(p.at)
		for fit in sh.fits:
			if not fit.has("leaves") or fit.has("lost"):
				continue
			var k: float = fit["k"]
			var want := 0.0
			var gate: bool = fit.has("up")
			if not here.is_empty() or (gate and not by_car.is_empty()):
				var node: Node3D = fit["node"]
				var wide: float = (fit["r"] as Rect2).size.x
				var reach := 1.7 if k == 0.0 else 2.1
				var inv := node.global_transform.affine_inverse()
				for p in here:
					var q: Vector3 = inv * p
					var z := q.z + 0.12
					if absf(q.x) < wide * 0.5 + 0.55 and absf(z) < reach * (1.6 if gate else 1.0) and absf(q.y) < 1.8:
						want = signf(k) if k != 0.0 else -1.0 if z > 0.0 else 1.0
						break
				if gate and want == 0.0:
					for p in by_car:
						var q: Vector3 = inv * p
						if absf(q.x) < wide * 0.5 + 0.8 and absf(q.z) < 7.5 and absf(q.y) < 3.0:
							want = 1.0
							break
			if want == 0.0 and k == 0.0:
				continue
			var was := k
			k = move_toward(k, want, delta * (3.4 if want != 0.0 else 2.2))
			if was == 0.0 and world.sfx != null:
				world.sfx.play_at("door", (fit["node"] as Node3D).global_position + Vector3(0, 1, 0), -14.0, randf_range(0.95, 1.1))
			fit["k"] = k
			Fittings.swing(fit, _ease(k))


static func _ease(k: float) -> float:
	var a := absf(k)
	return signf(k) * (1.0 - (1.0 - a) * (1.0 - a))


# ------------------------------------------------------------------ coming through the wall

const LEAST := 1.6        # m/s: slower than this nothing gives

var _last_cut := {}       # [building, wall] -> the tick it was last cut in
var tell := OS.has_environment("PIVOT_TELL")

## Host: vehicle `v` goes through something in this very step. The walls in its way come apart where it
## goes through them, and cost it what they weigh: all that has to be torn out and got moving. If it hasn't
## got that in it, it knocks as big a hole as it can, and there it sticks. Returns the speed it loses.
func plough(v: RigidBody3D, lo: Vector3, hi: Vector3, delta: float) -> Vector3:
	var vel := v.linear_velocity
	var speed := vel.length()
	if speed < LEAST:
		return Vector3.ZERO
	var heavy: float = Crash.weight(v)
	var xf := v.global_transform
	var move := vel * (delta + 0.004)
	var c: Vector3 = xf * ((lo + hi) * 0.5)
	var reach := (hi - lo).length() * 0.5 + move.length()
	if c.y - reach > 12.0:
		return Vector3.ZERO
	var tick := Engine.get_physics_frames()
	for e in near(Vector2(c.x, c.z), reach):
		var b: Dictionary = bs[e[0]]
		var sh = opened.get(e[0])
		if sh == null:
			if speed < 3.0:
				continue
			sh = open(e[0])
		for k in sh.slabs.size():
			var s = sh.slabs[k]
			# (a wall that runs the way it's going: that's hit on its end)
			var along := absf(vel.dot(s.t))
			var into := absf(vel.dot(s.n))
			var end_on := into < maxf(LEAST, along * 0.2)
			if end_on:
				into = along
			if into < LEAST or tick - int(_last_cut.get([e[0], k], -99)) < 2:
				continue
			var m: Vector3 = s.local(c)
			if absf(m.z) > reach + s.thick or m.x < -reach or m.x > s.length + reach:
				continue
			var slim := Vector3.ZERO
			var lo2 := lo
			var hi2 := hi
			if end_on:
				# (what only grazes its side isn't in its way; and only its foremost half metre finds anything new)
				var lv := (xf.basis.inverse() * vel).normalized()
				slim = Vector3(1.0 - absf(lv.x), 0.0, 1.0 - absf(lv.z)) * 0.05
				if absf(lv.z) > absf(lv.x):
					if lv.z < 0.0:
						hi2.z = minf(hi.z, lo.z + 0.5)
					else:
						lo2.z = maxf(lo.z, hi.z - 0.5)
				elif lv.x < 0.0:
					hi2.x = minf(hi.x, lo.x + 0.5)
				else:
					lo2.x = maxf(lo.x, hi.x - 0.5)
			var p: PackedVector2Array = s.crossing(xf, lo2 + slim, hi2 - slim, move)
			if p.size() < 3:
				continue
			if s.in_the_way(p) < 0.003 and not _something_in(sh, k, p):
				continue
			# (all of it that's going to be in the way: a corner of it may well come first; and a wall
			# that's hit on its end splits a good way ahead)
			p = s.crossing(xf, lo + slim, hi - slim, vel * (0.16 if end_on else 0.1))
			var seed := randi()
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var grow := rng.randf_range(0.1, 0.24) + clampf(into * 0.012, 0.0, 0.2)
			var torn: PackedVector2Array = s.ragged(p, grow if s.hard > 0.5 else grow * 0.6, rng)
			var area: float = s.solid_area(torn)
			var heft: Vector2 = s.heft()
			# (a door or a window's hardly there)
			var mass := maxf(area * heft.x, 40.0)
			var tear := maxf(area * heft.y, 700.0)
			var on := into * heavy / (heavy + mass * 0.5)
			var left := 0.5 * heavy * on * on - tear
			_last_cut[[e[0], k]] = tick
			if tell:
				print("CUT #%d wall %d end_on %s into %.1f area %.2f p %s torn %s car y %.2f yaw %.0f pitch %.0f left %.0f" % [e[0], k, end_on, into, area, Slab.box_of(p), Slab.box_of(torn), xf.origin.y, rad_to_deg(xf.basis.get_euler().y), rad_to_deg(xf.basis.get_euler().x), left])
			if left <= 0.0:
				var part := 0.5 * heavy * on * on / tear
				_last_cut[[e[0], k]] = tick + 18
				if part > 0.1 and into > 3.0:
					var bx: Rect2 = Slab.box_of(p)
					var at := Vector2(bx.get_center().x, clampf(bx.position.y + 0.65, bx.position.y, bx.end.y))
					var hole := PackedVector2Array()
					for q in p:
						hole.append(at + (q - at) * sqrt(part) * 0.8)
					world.wall_cut(e[0], k, s.ragged(hole, 0.03, rng), vel, seed, v, area * part)
				continue
			world.wall_cut(e[0], k, torn, vel, seed, v, area)
			var after := sqrt(2.0 * left / heavy)
			var way: Vector3 = s.t if end_on else s.n
			vel -= way * signf(vel.dot(way)) * (into - after) + (vel - way * vel.dot(way)) * 0.3 * (1.0 - after / into)
	return v.linear_velocity - vel


## Is there a door or a window in wall `k` where polygon `p` is? (A gate that's up isn't in the way.)
func _something_in(sh: Shell, k: int, p: PackedVector2Array) -> bool:
	var bx: Rect2 = Slab.box_of(p)
	if bx.size.x < 0.15 or bx.size.y < 0.15:
		return false
	for fit in sh.fits:
		if fit["slab"] != k or fit.has("lost") or not (fit["r"] as Rect2).intersects(bx.grow(-0.06)):
			continue
		if fit["style"] == "arch" or (fit.has("up") and absf(fit["k"]) > 0.5):
			continue
		return true
	return false


var last := {}            # the last piece of wall to go: {"b" building, "k" wall, "at" where, "n" which way it faced}

## Every player: a piece of wall `k` of building `i` is gone. `late`: it happened before we came.
func cut(i: int, k: int, poly: PackedVector2Array, vel: Vector3, seed: int, late := false) -> void:
	if i < 0 or i >= bs.size() or not bs[i].has("F"):
		return
	var b: Dictionary = bs[i]
	var sh: Shell = open(i)
	if k < 0 or k >= sh.slabs.size():
		return
	if not b["cuts"].has(k):
		b["cuts"][k] = []
	b["cuts"][k].append(poly)
	var s = sh.slabs[k]
	last = {"b": i, "k": k, "at": s.at(Slab.box_of(poly).get_center(), -s.thick * 0.5), "n": s.n}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var area: float = sh.slabs[k].solid_area(poly)
	var t0 := Time.get_ticks_usec()
	sh.cut(k, poly, vel, rng, not late)
	Net.slow(t0, "cutting wall %d of %d" % [k, i], 3.0)
	t0 = Time.get_ticks_usec()
	if not late:
		_rubble(sh, k, poly, vel, rng, area)
	Net.slow(t0, "the rubble", 3.0)


## What flies when a piece of wall goes: dust, bricks (or board), and a few lumps you can kick.
func _rubble(sh: Shell, k: int, poly: PackedVector2Array, vel: Vector3, rng: RandomNumberGenerator, area: float) -> void:
	var s = sh.slabs[k]
	var parent := get_parent()
	var bx: Rect2 = Slab.box_of(poly)
	var skin: Material = Slab._mat_at(s.front, bx.get_center().x)
	var inner: Material = Slab._mat_at(s.back, bx.get_center().x) if not s.back.is_empty() else null
	var tone := Art.tone(skin)
	var core := Art.tone(s.core)
	var paper := Art.tone(inner) if inner != null else core
	var floor_y: float = sh.F.origin.y + float(sh.b["floor"])
	var brick: bool = s.bricks or s.hard < 0.5
	var n := int(clampf(area * (15.0 if s.hard > 0.5 else 9.0), 8.0, 95.0))
	var ps: Array = []
	var flat := Vector3(vel.x, 0.0, vel.z)
	var tries := 0
	while ps.size() < n and tries < n * 4:
		tries += 1
		var q := Vector2(rng.randf_range(bx.position.x, bx.end.x), rng.randf_range(maxf(bx.position.y, 0.05), bx.end.y))
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var p: Vector3 = s.at(q, -s.thick * rng.randf())
		var big := lerpf(0.05, 0.26, pow(rng.randf(), 2.4))
		var size := Vector3(big * 1.7, big * 0.75, big) if s.bricks else Vector3(big, big * rng.randf_range(0.3, 0.9), big * rng.randf_range(0.6, 1.3))
		if s.hard < 0.5:
			size = Vector3(big * 2.0, 0.02, big * 1.4)
		var back := rng.randf() < 0.2
		var v := flat * (rng.randf_range(0.2, 0.85) if not back else -rng.randf_range(0.05, 0.3)) \
			+ Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(-0.5, 3.4), rng.randf_range(-1.8, 1.8))
		var c := [core, core, tone, paper][rng.randi() % 4] as Color
		c = c.lightened(rng.randf_range(0.0, 0.12)) if rng.randf() < 0.5 else c.darkened(rng.randf_range(0.0, 0.2))
		var turn := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * (0.5 if brick else TAU))
		ps.append([p, turn.scaled_local(size), v, rng.randf_range(-10.0, 10.0), c, size.y])
	Burst.throw(parent, "brick" if s.bricks else "wood" if s.hard < 0.5 else "chunk", ps, floor_y, null, 40.0)
	var dust := tone.lerp(Color(0.86, 0.8, 0.72), 0.6)
	var mid: Vector3 = s.at(bx.get_center(), -s.thick * 0.5)
	var strong := clampf(area * 0.45, 0.6, 3.0)
	Fx.dust(parent, mid + flat.normalized() * 0.8, strong, dust)
	Fx.dust(parent, mid - flat.normalized() * 0.7 - Vector3(0, 0.5, 0), strong * 0.8, dust)
	# lumps with a bit of wall still on them
	var lumps := int(clampf(area * 0.9, 0.0, 5.0)) if s.hard > 0.5 else 0
	for j in lumps:
		var q := Vector2(rng.randf_range(bx.position.x, bx.end.x), rng.randf_range(maxf(bx.position.y, 0.3), bx.end.y))
		var size := Vector3(rng.randf_range(0.3, 0.62), rng.randf_range(0.22, 0.46), s.thick * 0.9)
		_lump(s, s.at(q, -s.thick * 0.5), size, skin, s.core, flat * rng.randf_range(0.3, 0.75) + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.6, 2.6), rng.randf_range(-1, 1)), rng)


var _lumps: Array = []

func _lump(s, p: Vector3, size: Vector3, skin: Material, core: Material, v: Vector3, rng: RandomNumberGenerator) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 1 | 8 | 16
	body.mass = size.x * size.y * size.z * 1500.0
	body.angular_damp = 0.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.85
	pm.bounce = 0.1
	body.physics_material_override = pm
	Art.shape_box(body, Vector3.ZERO, size * 0.92)
	Art.mesh_box(body, Vector3.ZERO, size * Vector3(1, 1, 0.86), core, Basis(), 0.03)
	if skin != null:
		var face := Art.mesh_box(body, Vector3(0, 0, size.z * 0.45), Vector3(size.x * 0.94, size.y * 0.92, size.z * 0.1), skin, Basis(), 0.0)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(body)
	body.global_transform = Transform3D(Basis(s.t if s.t.cross(Vector3.UP).dot(s.n) > 0.0 else -s.t, Vector3.UP, s.n), p)
	body.linear_velocity = v
	body.angular_velocity = Vector3(rng.randf_range(-7, 7), rng.randf_range(-7, 7), rng.randf_range(-7, 7))
	Art.smooth(body)
	_lumps.append(body)
	while _lumps.size() > 34:
		var old = _lumps.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Host: a bang at `at` blows the panes out of building `i` up to `reach` metres away.
func shatter(i: int, at: Vector3, reach: float) -> void:
	var sh: Shell = open(i)
	if sh == null:
		return
	for k in sh.fits.size():
		var fit: Dictionary = sh.fits[k]
		if fit.has("smashed") or fit.has("lost") or not is_instance_valid(fit.get("glass")):
			continue
		# (from the bit of it that's nearest: a shop's window is as wide as the shop)
		var g: Transform3D = (fit["glass"] as Node3D).global_transform
		var l := g.affine_inverse() * at
		var half: Vector2 = (fit["size"] as Vector2) * 0.5
		var c := g * Vector3(clampf(l.x, -half.x, half.x), clampf(l.y, -half.y, half.y), 0.0)
		if c.distance_to(at) < reach:
			world.break_glass(i, k, (c - at).normalized() * lerpf(9.0, 3.0, c.distance_to(at) / reach))


## Host: a bang at `at` takes a round bite of `radius` metres out of every wall near it (or only of
## building `only`).
func blast(at: Vector3, radius: float, vel_of: float = 9.0, only := -1) -> void:
	for e in near(Vector2(at.x, at.z), radius):
		if only >= 0 and e[0] != only:
			continue
		var sh: Shell = open(e[0])
		for k in sh.slabs.size():
			var s = sh.slabs[k]
			var p: Vector3 = s.local(at)
			var away := absf(p.z + s.thick * 0.5)
			if away > radius * (1.0 if s.hard > 0.5 else 1.3) or p.x < -radius or p.x > s.length + radius:
				continue
			var r := sqrt(maxf(radius * radius - away * away, 0.0)) * (0.8 if s.hard > 0.5 else 1.0)
			if r < 0.4:
				continue
			var seed := randi()
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var ring := PackedVector2Array()
			for j in 14:
				ring.append(Vector2(p.x, p.y) + Vector2.from_angle(TAU * j / 14.0) * r * rng.randf_range(0.8, 1.1))
			if s.solid_area(ring) < 0.1 and not _something_in(sh, k, ring):
				continue
			var out: Vector3 = -s.n * vel_of if p.z > -s.thick * 0.5 else s.n * vel_of
			world.wall_cut(e[0], k, s.ragged(ring, 0.05, rng), out, seed, null, 0.0)


## Every player: pane `i` of building `b` breaks.
func smash_glass(b: int, i: int, vel: Vector3, late := false) -> void:
	if b < 0 or b >= bs.size() or not bs[b].has("F"):
		return
	if late and not opened.has(b):
		bs[b]["lost"]["g%d" % i] = true
		return
	open(b).smash_glass(i, vel, not late)
