## The town's buildings, and which of them are open. From afar a building is a box with things
## stuck on it, baked together with the rest of its street. When somebody comes near, or is
## about to come through the wall, it opens (shell.gd): the baked ground floor is taken out of
## the street and real walls, doors, windows and rooms stand there instead. When everybody has
## gone it shuts again, unless something has been broken: a hole in a wall stays.
## The floors above that one open the same way, each by itself, when something's about to hit them
## (storeys.gd): a building's number plus STOREY is its first floor up, and so on.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Slab = preload("res://scripts/slab.gd")
const Shell = preload("res://scripts/shell.gd")
const Fittings = preload("res://scripts/fittings.gd")
const Storeys = preload("res://scripts/storeys.gd")
const Burst = preload("res://scripts/burst.gd")
const Solids = preload("res://scripts/solids.gd")
const Crash = preload("res://scripts/crash.gd")
const Fx = preload("res://scripts/fx.gd")
const Smash = preload("res://scripts/smash.gd")

const CELL := 8.0
const RING := 3.4      # how high the walls that come apart go, unless a building says otherwise
const STOREY := 4096   # (storeys.gd's)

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
	Storeys.reset()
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
			_take_label(node, (node as Node3D).transform)
		elif node.has_meta("upstairs"):
			# (a car parked on one of a building's floors: when that opens, there's a real one in its place)
			var on: Vector3 = (node as Node3D).transform.origin
			for e in near(Vector2(on.x, on.z), 0.0):
				for sub in node.find_children("*", "MeshInstance3D", true, false):
					Storeys.take_inside(bs[e[0]], sub, node, on)
				break
		elif node.has_meta("house"):
			var mid: Vector3 = (node as Node3D).transform * Vector3(0, 0, 3.5)
			var own := -1
			for e in near(Vector2(mid.x, mid.z), 0.0):
				if bs[e[0]].has("roof"):
					own = e[0]
			for sub in node.get_children():
				var xf: Transform3D = (node as Node3D).transform * (sub as Node3D).transform
				if sub is MeshInstance3D:
					_take(sub, xf, own)
				elif sub is Label3D:
					_take_label(sub, xf)
	# windows (their frames say where the openings are), then the panes and the sills to them
	for keys in [WINDOWS, PANES, LEDGES]:
		for key in keys:
			var xs: Array = c[key]
			for i in xs.size():
				_take_window(xs, key, i)
	Storeys.gather(c)


## For looking after the town (PIVOT_MISSED=1): what's up on the buildings but belongs to none of them, so nothing breaks it.
static func tell_missed(root: Node) -> void:
	var seen := {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.has_meta("bit") or mi.has_meta("smash") or mi.has_meta("wall") or mi.has_meta("street") or not mi.visible:
			continue
		var xf := mi.transform
		var up := mi.get_parent()
		while up != root and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var ab: AABB = xf * mi.mesh.get_aabb()
		var at := ab.get_center()
		for e in near(Vector2(at.x, at.z), 1.5):
			var b: Dictionary = bs[e[0]]
			if ab.end.y < float(b["ring"]) or ab.size.y < 0.06 and ab.position.y < 0.12 or at.y > float(b["h"]) + 40.0:
				continue
			var way := "%s %s%s of %s" % [mi.get_parent().get_class(), mi.mesh.get_class(), " upper" if mi.has_meta("upper") else "", b.get("landmark", b.get("interior", b["kind"]))]
			var key := "%s %.0fx%.0fx%.0f" % [way, ab.size.x, ab.size.y, ab.size.z]
			seen[key] = [int(seen[key][0]) + 1 if seen.has(key) else 1, at, ab.size, b["h"], e[0], str(mi.get_path()).right(60)]
			break
	for key: String in seen:
		print("MISSED %d x %s  at %.1v size %.1v on a building %.1f high (#%d) %s" % ([seen[key][0], key] + (seen[key] as Array).slice(1)))


## Building number `i`, or the floor of one ({} if there's no such thing).
static func house(i: int) -> Dictionary:
	var g := i & (STOREY - 1)
	if i < 0 or g >= bs.size() or not bs[g].has("F"):
		return {}
	var s := i >> 12
	if s == 0:
		return bs[g]
	var up: Array = Storeys.of(bs[g])
	return up[s - 1] if s <= up.size() else {}


## Every floor of every building within `reach` metres of (x, z) that's somewhere between the heights
## `lo` and `hi`: [[its number, how far off], ...].
static func floors(p: Vector2, reach: float, lo: float, hi: float, eaves := true) -> Array:
	var out: Array = []
	for e in near(p, reach + 0.85):
		var b: Dictionary = bs[e[0]]
		var off: float = e[1]
		if off < reach and (lo < float(b["ring"]) + (0.3 if b.get("top", false) else 0.0) or _beside(b, 0, p, reach, lo)):
			out.append(e)
		var s := 1
		for sp: Array in b.get("spans", []):
			if sp.size() > 4:
				# (a pitched roof: its eaves hang out over the walls, and down)
				if hi > float(sp[0]) - (0.5 if eaves else 0.0) and off - float(sp[4]["ov"]) < reach and (lo < float(sp[1]) + 0.3 or _beside(b, s, p, reach, lo)):
					out.append([e[0] + s * STOREY, maxf(off - float(sp[4]["ov"]), 0.0)])
			elif off < reach and hi > sp[0] and (lo < float(sp[1]) + (0.65 if sp[3] else 0.0) or _beside(b, s, p, reach, lo)):
				out.append([e[0] + s * STOREY, off])
			s += 1
	return out


## Is there something on the roof over floor `s` of `b` that's higher than `lo` and no further than `reach` from `p`?
static func _beside(b: Dictionary, s: int, p: Vector2, reach: float, lo: float) -> bool:
	var list: Array = (b.get("tall", {}) as Dictionary).get(s, [])
	if list.is_empty():
		return false
	var q: Vector3 = (b["F"] as Transform3D).affine_inverse() * Vector3(p.x, 0.0, p.y)
	for L: AABB in list:
		if lo < L.end.y and dist(Rect2(L.position.x, L.position.z, L.size.x, L.size.z), Vector2(q.x, q.z)) < reach:
			return true
	return false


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
	b["levels"] = Storeys.levels(b)
	b["top"] = (b["levels"] as Array).is_empty() and b["kind"] != "house" and b.get("layout", "") != "walkup" and not b.has("roof")
	b["open"] = {}         # its floors above this one that are
	b["high"] = []         # what there is above this one,
	b["steps"] = []
	if b.has("roof"):
		b["steps"].append([b["h"], float(b["h"]) + float(b["roof"]["rise"]), Rect2(float(b["w"]) * -0.5, 0.0, b["w"], b["d"]), true, b["roof"]])
		b["loose_rows"] = []
	b["on_roof"] = []      # on its roofs, all in all (Storeys._things sorts it into "over", a list for each roof)
	b["high_labels"] = []
	b["rows"] = {}         # and what of the windows, sills, balconies: floor -> batch -> numbers
	b["row_bits"] = {}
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


## A mesh of the town: if it's part of some building, that building remembers it. (`own`: whose it is anyway.)
static func _take(mi: MeshInstance3D, xf: Transform3D, own := -1) -> void:
	if mi.mesh == null or mi.has_meta("smash") or mi.has_meta("street") or not mi.visible:
		return
	var ab: AABB = xf * mi.mesh.get_aabb()
	if ab.size.y < 0.06 and ab.position.y < 0.12:
		return
	var at := ab.get_center()
	var best := -1
	var how := 0.75
	var over := -1             # whose upper floors or roof it's part of
	var most := 0.0
	var flat := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)
	if own >= 0:
		var ring: float = bs[own]["ring"]
		if mi.has_meta("roof") or mi.has_meta("on_roof") or mi.has_meta("eave") or ab.position.y > ring - 0.16 or at.y > ring:
			Storeys.take_house(bs[own], mi, xf, ab)
			return
		if dist(bs[own]["rect"], Vector2(at.x, at.z)) > 1.7:
			return
		best = own             # (its porch as well)
	for e in near(Vector2(at.x, at.z), 3.2) if own < 0 else []:
		var b: Dictionary = bs[e[0]]
		var high_up: bool = ab.position.y > float(b["ring"]) - 0.16 or at.y > float(b["ring"])
		var round_it := (b["rect"] as Rect2).grow(float(mi.get_meta("juts", 0.7)) if high_up else 0.3)
		if not round_it.intersects(flat):
			continue
		if high_up:
			# (it's a floor up, or it's the roof, whose eaves hang down a bit)
			var on := round_it.intersection(flat).get_area() * (1.0 if at.y < float(b["h"]) + 2.5 else 0.2)
			if at.y < float(b["h"]) + 16.0 and on > most:
				most = on
				over = e[0]
			continue
		var d: float = dist(b["rect"], Vector2(at.x, at.z))
		if best < 0 or d < how:
			how = d
			best = e[0]
	if best < 0:
		if over >= 0:
			if mi.has_meta("roof") and bs[over].has("roof"):
				Storeys.take_house(bs[over], mi, xf, ab)
			else:
				Storeys.take(bs[over], mi, xf, ab)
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


static func _take_label(l: Label3D, xf: Transform3D) -> void:
	var at := xf.origin
	var up := -1
	for e in near(Vector2(at.x, at.z), 0.7):
		if at.y < bs[e[0]]["ring"]:
			bs[e[0]]["labels"].append(l)
			return
		if up < 0 and at.y < float(bs[e[0]]["h"]) + 8.0 and not (bs[e[0]]["levels"] as Array).is_empty():
			up = e[0]
	if up >= 0:
		Storeys.take_label(bs[up], l, at, xf)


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
		var it: Dictionary = bit.get("of", bit)
		if it.has("lost"):
			continue       # (a post of its porch that somebody drove into: solids.gd)
		Solids.show_bit(it, not out)
	for bit in b.get("row_bits", []) if b.has("storey") else []:
		Solids.show_bit(bit, not out)
	for bit in b["high"] if b["top"] and b.has("high") else []:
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
	var b := house(i)
	if b.is_empty():
		return null
	var t0 := Time.get_ticks_usec()
	var sh := Shell.new()
	sh.setup(b)
	opened[i] = sh
	add_child(sh)
	sh.raise()
	lift_out(b, true)
	_refit(i, true)
	Net.slow(t0, "opening building %d" % i if i < STOREY else "opening floor %d of building %d" % [i >> 12, i & (STOREY - 1)], 3.0)
	return sh


## Building (or floor) `i` has opened, or shut: the rest of it closes round that.
func _refit(i: int, is_open: bool) -> void:
	var g := i & (STOREY - 1)
	if i != g:
		if is_open:
			bs[g]["open"][i >> 12] = true
		else:
			(bs[g]["open"] as Dictionary).erase(i >> 12)
	Storeys.refit(bs[g], opened.has(g), self)


## A building that was put up open and stays that way (walkup.gd).
func adopt(sh: Shell) -> void:
	sh.reparent(self)
	opened[sh.idx] = sh
	keep[sh.idx] = true


func shut(i: int) -> void:
	var sh = opened.get(i)
	if sh == null:
		return
	opened.erase(i)
	_queue.erase(sh)
	sh.queue_free()
	lift_out(house(i), false)
	_refit(i, false)


# ------------------------------------------------------------------ who needs what open

const SEE := 21.0       # a shop with a window this near is open
const SEE_LESS := 12.0  # and anything else this near
const HOLD := 7.0       # it shuts when everybody's this much further off
const AHEAD := 1.25     # seconds: what a fast car is about to reach is open before it gets there
const ABOVE := 9.0      # nobody this much higher than a shop needs it open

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
		for e in floors(Vector2(c.x, c.z), 0.5, c.y - 0.8, c.y + 0.8):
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
		var y: float = w[0].y
		for e in near(p, SEE if slow else 5.0):
			var b: Dictionary = bs[e[0]]
			if y > float(b["ring"]) + ABOVE:
				continue
			var reach := (SEE if b.get("shop", false) or b.has("layout") else SEE_LESS) if slow else 4.0
			if e[1] < reach:
				want[e[0]] = minf(want.get(e[0], 99.0), e[1])
		if speed > 3.0:
			# what's in its way
			var steps := int(ceil(speed * AHEAD / 4.0))
			for k in range(1, steps + 1):
				var q := p + v * (AHEAD * k / steps)
				var up: float = y + w[1].y * (AHEAD * k / steps)
				if up < 3.0:
					for e in near(q, 2.4):
						want[e[0]] = minf(want.get(e[0], 99.0), e[1] + 0.2 * k)
				else:
					for e in floors(q, 2.8, up - 1.2, up + 1.6):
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
	# (a car park has no windows: whoever looks up sees at once if its cars are missing)
	for i in opened:
		if i >= STOREY and opened[i].b.has("stalls") and not opened[i].furnished:
			opened[i].furnish()
			_queue.append(opened[i])
	# and what nobody's near any more
	for i in opened.keys():
		if want.has(i) or i == pick or keep.has(i):
			continue
		var b := house(i)
		var far := INF
		for w in _who():
			var off := dist(b["rect"], Vector2(w[0].x, w[0].z))
			if i >= STOREY:
				off = maxf(off, absf(w[0].y - (b["F"] as Transform3D).origin.y - 1.5) - 3.0)
			far = minf(far, off)
		if far < (SEE + HOLD if i < STOREY else SEE_LESS):
			continue
		var broken: bool = not b["cuts"].is_empty() or not b["lost"].is_empty()
		if broken:
			if far > 55.0 and opened[i].furnished and not (i >= STOREY and b.has("stalls")):
				_queue.erase(opened[i])
				opened[i].unfurnish()
		elif not world.anything_in(b["rect"], (b["F"] as Transform3D).origin.y - 1.0, (b["F"] as Transform3D).origin.y + float(b["ring"])):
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
		var rect: Rect2 = sh.b["rect"]
		var here: Array = []
		var by_car: Array = []
		for p: Vector3 in who:
			if dist(rect, Vector2(p.x, p.z)) < 3.5 and (i < STOREY or absf(p.y - sh.F.origin.y) < 3.0):
				here.append(p)
		for p: Vector3 in cars:
			if dist(rect, Vector2(p.x, p.z)) < 10.0:
				by_car.append(p)
		if sh.crowd != null:
			for p in sh.crowd.people:
				if p.panic > 0.0:
					here.append(p.at)
		if here.is_empty() and by_car.is_empty() and not sh.ajar:
			continue
		sh.ajar = false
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
			sh.ajar = true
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
func plough(v: RigidBody3D, lo: Vector3, hi: Vector3, delta: float, tool := {}) -> Vector3:
	# (`tool`: it isn't `v` itself but what it swings: {"xf", "vel", "heavy"})
	var vel: Vector3 = tool.get("vel", v.linear_velocity)
	var was := vel
	var speed := vel.length()
	if speed < LEAST:
		return Vector3.ZERO
	var heavy: float = tool["heavy"] if tool.has("heavy") else Crash.weight(v)
	var xf: Transform3D = tool.get("xf", v.global_transform)
	var move := vel * (delta + 0.004)
	var c: Vector3 = xf * ((lo + hi) * 0.5)
	var reach := (hi - lo).length() * 0.5 + move.length()
	# (only what flies gets at the floors and the roofs; and a lorry's roof isn't on the first floor yet)
	var flies: bool = v.kind == "plane" or not tool.is_empty()
	var fills: AABB = xf * AABB(lo, hi - lo)
	var from_y := minf(fills.position.y, fills.position.y + move.y)
	var to_y := maxf(fills.end.y, fills.end.y + move.y) - (0.0 if flies else 0.45)
	var tick := Engine.get_physics_frames()
	for e in floors(Vector2(c.x, c.z), reach, from_y, to_y, flies):
		var sh = opened.get(e[0])
		if sh == null:
			if speed < 3.0 or not _reaches(e[0], xf, lo, hi, move):
				continue
			sh = open(e[0])
		for k in sh.slabs.size():
			var s = sh.slabs[k]
			var lies: bool = s.flat or s.leans
			if lies and not flies:
				continue
			# (a wall that runs the way it's going: that's hit on its end)
			var along: float = absf(vel.dot(s.t)) if not lies else (vel - s.n * vel.dot(s.n)).length()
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
				if lies:
					slim.y = minf(0.22, (hi.y - lo.y) * 0.2)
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
			p = s.crossing(xf, lo + slim, hi - slim, vel * (0.1 if not end_on else 0.16 if not lies else 0.08))
			var body: float = INF
			if flies and tool.is_empty() and not end_on and speed > 9.0 and into > speed * (0.4 if not s.flat else 0.55):
				body = Slab.area_of(p)
				p = _outline(v, s, xf, vel, p)
				body = body / maxf(Slab.area_of(p), 0.01)
			var seed := randi()
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var grow := rng.randf_range(0.1, 0.24) + clampf(into * 0.012, 0.0, 0.2)
			var torn: PackedVector2Array = s.ragged(p, grow if s.hard > 0.5 else grow * 0.6, rng)
			var area: float = s.solid_area(torn)
			var heft: Vector2 = s.heft()
			if area < 0.004 and not _something_in(sh, k, torn):
				continue
			# (a door or a window's hardly there; and wings aren't much of a ram: most of what they go through, the body
			# has loosened already)
			var share := 1.0 if body == INF else lerpf(0.3, 1.0, clampf(body, 0.0, 1.0))
			var mass := maxf(area * heft.x * share, 40.0)
			var tear := maxf(area * heft.y * share, 700.0)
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
			var way: Vector3 = s.n if not end_on else s.t if not lies else (vel - s.n * vel.dot(s.n)).normalized()
			vel -= way * signf(vel.dot(way)) * (into - after) + (vel - way * vel.dot(way)) * 0.3 * (1.0 - after / into)
		for j in sh.over.size():
			if sh.b["lost"].has("o%d" % j) or speed < 2.5:
				continue
			var mine: AABB = sh.b["over"][j]["L"]
			if _sweeps(sh.F.affine_inverse() * xf, lo, hi, sh.F.basis.inverse() * move * 1.5, mine):
				world.wall_cut(e[0], OVER + j, PackedVector2Array(), vel, randi(), v, 1.0)
				# (a chimney's all brick)
				var brick: bool = sh.b["kind"] == "house" and mine.size.x < 1.1
				vel *= heavy / (heavy + clampf(mine.get_volume() * (520.0 if brick else 90.0), 10.0, 1500.0))
	return was - vel


## What an aircraft that flies into wall (or roof) `s` leaves in it: its outline, wings and all. `p`: its body's.
static func _outline(v: RigidBody3D, s, xf: Transform3D, vel: Vector3, p: PackedVector2Array) -> PackedVector2Array:
	var far := vel * maxf(0.1, 14.0 / vel.length())      # (till its tail is through)
	for box: AABB in v.hulls:
		# (a hand higher than a wing is thick, or there'd be nothing to see)
		var fat := box.grow(0.05)
		var q: PackedVector2Array = s.crossing(xf, fat.position, fat.end, far)
		if q.size() < 3:
			continue
		var best := PackedVector2Array()
		for r in Geometry2D.merge_polygons(p, q):
			if not Geometry2D.is_polygon_clockwise(r) and (best.is_empty() or Slab.area_of(r) > Slab.area_of(best)):
				best = r
		if best.size() >= 3 and Slab.area_of(best) >= Slab.area_of(p) - 0.01:
			p = best
	return p


## Does that box (local `lo`..`hi` of `q`), going along `m`, run into box `mine`?
static func _sweeps(q: Transform3D, lo: Vector3, hi: Vector3, m: Vector3, mine: AABB) -> bool:
	var pts := PackedVector2Array()
	var y0 := INF
	var y1 := -INF
	for k in 8:
		var c := q * Vector3(lo.x if k & 1 else hi.x, lo.y if k & 2 else hi.y, lo.z if k & 4 else hi.z)
		y0 = minf(y0, c.y + minf(m.y, 0.0))
		y1 = maxf(y1, c.y + maxf(m.y, 0.0))
		pts.append(Vector2(c.x, c.z))
		pts.append(Vector2(c.x + m.x, c.z + m.z))
	if y1 < mine.position.y or y0 > mine.end.y:
		return false
	return not Geometry2D.intersect_polygons(Geometry2D.convex_hull(pts), Slab._corners(Rect2(mine.position.x, mine.position.z, mine.size.x, mine.size.z))).is_empty()


## Does that box (local `lo`..`hi` of `xf`), going along `move`, touch what's shut of building (or floor) `i`?
static func _reaches(i: int, xf: Transform3D, lo: Vector3, hi: Vector3, move: Vector3) -> bool:
	var b := house(i)
	var inv := (b["F"] as Transform3D).affine_inverse()
	var mine := AABB(Vector3(float(b["w"]) * -0.5 - 0.3, -0.3, -0.3), Vector3(float(b["w"]) + 0.6, float(b["ring"]) + 0.6, float(b["d"]) + 0.6))
	var q := inv * xf
	var m := inv.basis * move
	var at := q * ((lo + hi) * 0.5)
	var half := (hi - lo) * 0.5
	var size := Vector3.ZERO
	for a in 3:
		size += (q.basis[a] as Vector3).abs() * half[a]
	var swept := AABB(at - size, size * 2.0).merge(AABB(at + m - size, size * 2.0))
	if mine.intersects(swept):
		return true
	for th: Dictionary in b.get("over", []):
		if (th["L"] as AABB).grow(0.2).intersects(swept):
			return true
	return false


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
func cut(i: int, k: int, poly: PackedVector2Array, vel: Vector3, seed: int, late := false, both := true) -> void:
	var b := house(i)
	if b.is_empty():
		return
	var sh: Shell = open(i)
	if k >= OVER:
		_topple(sh, k - OVER, vel, not late)
		return
	if k < 0 or k >= sh.slabs.size():
		return
	if not b["cuts"].has(k):
		b["cuts"][k] = []
	b["cuts"][k].append(poly)
	var s = sh.slabs[k]
	last = {"b": i, "k": k, "at": s.at(Slab.box_of(poly).get_center(), -s.thick * 0.5), "n": s.n}
	if s.flat and both:
		# one floor's ceiling is the next one's floor
		var other := i + STOREY if k == sh.ceil_k else i - STOREY
		if not house(other).is_empty():
			var next: Shell = open(other)
			var k2 := next.floor_k if k == sh.ceil_k else next.ceil_k
			var same := PackedVector2Array()
			for q in poly:
				var l: Vector3 = next.slabs[k2].local(s.at(q, 0.0))
				same.append(Vector2(l.x, l.y))
			cut(other, k2, same, vel, seed + 1, late, false)
		if not late and world.anchors.get("people") != null:
			# (whoever stood on it comes down with it)
			var a: Vector3 = s.at(Slab.box_of(poly).position, 0.0)
			var under := house(i if k == sh.ceil_k else other)
			world.anchors["people"].floor_gone(AABB(a, Vector3.ZERO).expand(s.at(Slab.box_of(poly).end, 0.0)).grow(0.1), Vector3(vel.x, 0, vel.z) * 0.15,
				(under["F"] as Transform3D).origin.y + float(under["floor"]) if not under.is_empty() else 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var area: float = sh.slabs[k].solid_area(poly)
	var t0 := Time.get_ticks_usec()
	sh.cut(k, poly, vel, rng, not late)
	Net.slow(t0, "cutting wall %d of %d" % [k, i], 3.0)
	t0 = Time.get_ticks_usec()
	if not late and (both or not s.flat):
		_rubble(sh, k, poly, vel, rng, area)
	if k == sh.ceil_k and b["top"]:
		_no_roof(sh, s, poly, vel, not late)
	elif s.leans:
		_no_slope(sh, vel, not late)
	Net.slow(t0, "the rubble", 3.0)


const OVER := 1000        # wall numbers from here on: what stands on the roof (Shell.over)

## The roof's gone from under something: it comes down through the hole.
func _no_roof(sh: Shell, s, poly: PackedVector2Array, vel: Vector3, show: bool) -> void:
	var down := Vector3(vel.x * 0.15, minf(vel.y * 0.3, -0.5), vel.z * 0.15)
	for j in sh.over.size():
		if sh.b["lost"].has("o%d" % j):
			continue
		var L: AABB = sh.b["over"][j]["L"]
		var r: Rect2 = sh._on_deck(Rect2(L.position.x, L.position.z, L.size.x, L.size.z), sh.ROOF_EDGE)
		if s.solid_area(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])) < r.get_area() * 0.6:
			_topple(sh, j, down, show)
	var bx: Rect2 = Slab.box_of(poly)
	var at: Vector3 = s.at(bx.get_center(), 0.0)
	for idx in Smash.within(at, bx.size.length() * 0.5 + 0.5):
		var e: Dictionary = Smash.items[idx]
		var p: Vector3 = s.local(e["pos"])
		if absf(float(e["y0"]) - at.y) < 0.6 and not s.solid(Vector2(p.x, p.y)):
			Smash.smash(world, idx, down)


## The same for a house's roof: a chimney or a dormer comes down when there's hardly any roof left round it.
func _no_slope(sh: Shell, vel: Vector3, show: bool) -> void:
	for j in sh.over.size():
		if sh.b["lost"].has("o%d" % j):
			continue
		var all := 0.0
		var left := 0.0
		for k in sh.slopes:
			var s = sh.slabs[k]
			var r: Rect2 = sh.on_slope(k, sh.b["over"][j]["L"], true)
			var p := Slab._corners(r)
			left += s.solid_area(p)
			var held: Array = s.cuts
			s.cuts = []
			all += s.solid_area(p)
			s.cuts = held
		if left < all * 0.55:
			_topple(sh, j, Vector3(vel.x * 0.25, minf(vel.y * 0.3, -0.5), vel.z * 0.25), show)


## Every player: number `j` of what stands on a roof goes: down through the hole, or off with whatever hit it.
func _topple(sh: Shell, j: int, vel: Vector3, show: bool) -> void:
	var things: Array = sh.b.get("over", [])
	if j < 0 or j >= things.size() or sh.b["lost"].has("o%d" % j):
		return
	sh.b["lost"]["o%d" % j] = true
	if j < sh.over.size() and is_instance_valid(sh.over[j]):
		(sh.over[j] as StaticBody3D).collision_layer = 0
		(sh.over[j] as Node).queue_free()
	var th: Dictionary = things[j]
	var L: AABB = th["L"]
	var e := {"xf": sh.F * Transform3D(Basis(), L.get_center()), "bits": th["bits"], "box": AABB(L.size * -0.5, L.size), "wb": sh.F * L}
	var model := Solids.copy(e) if show else null
	var hull := Shell.hull_of(th, (e["xf"] as Transform3D).affine_inverse())
	if not hull.is_empty():
		e["hull"] = hull
	for bit in th["bits"]:
		bit["lost"] = true
		if bit.has("label"):
			if is_instance_valid(bit["node"]):
				(bit["node"] as Node3D).visible = false
		else:
			Solids.show_bit(bit, false)
	if sh.b["kind"] == "house":
		# (what's left of a chimney doesn't stay up in the air)
		var high := sh.F.origin.y + L.end.y
		var next := house(sh.idx + STOREY)
		for j2 in (next["over"] as Array).size() if next.has("over") else 0:
			var M: AABB = next["over"][j2]["L"]
			if absf((next["F"] as Transform3D).origin.y + M.position.y - high) < 0.25 and Rect2(M.position.x, M.position.z, M.size.x, M.size.z).intersects(Rect2(L.position.x, L.position.z, L.size.x, L.size.z)):
				cut(sh.idx + STOREY, OVER + j2, PackedVector2Array(), Vector3(vel.x * 0.2, -0.6, vel.z * 0.2), 1, not show)
	if not show:
		return
	# (it's hollow, whatever it is)
	var s := L.size
	var mass := clampf((s.x * s.y + s.y * s.z + s.x * s.z) * 55.0, 6.0, 1600.0)
	e["spec"] = ["fall", 1.0, mass, Vector3i(maxi(1, roundi(s.x / 2.8)), maxi(1, roundi(s.y / 2.8)), maxi(1, roundi(s.z / 2.8)))]
	world.sfx.play_at("clang" if s.length() < 2.5 else "crunch", e["xf"].origin, clampf(-8.0 + s.length() * 2.0, -8.0, 4.0), randf_range(0.6, 0.9))
	if s[s.max_axis_index()] > 4.2:
		Solids.tower(world, get_parent(), e, model, e["xf"], vel)
		return
	var body := Solids.fall(get_parent(), e, model, e["xf"], vel)
	if vel.y < 0.0:
		body.linear_velocity = vel
	for bit in th["bits"]:
		if bit.has("row"):
			Burst.glass(get_parent(), bit["xf"], Vector2(0.8, 0.8), vel, 0.03)
			break
	if mass > 300.0:
		body.contact_monitor = true
		body.max_contacts_reported = 2
		body.body_entered.connect(Solids._landed.bind(body, world))
	Fx._track(body, 30.0, mass > 60.0)


## What flies when a piece of wall goes: dust, bricks (or board), and a few lumps you can kick.
func _rubble(sh: Shell, k: int, poly: PackedVector2Array, vel: Vector3, rng: RandomNumberGenerator, area: float) -> void:
	var s = sh.slabs[k]
	var parent := get_parent()
	var bx: Rect2 = Slab.box_of(poly)
	var skin: Material = Slab._mat_at(s.front, bx.get_center().x)
	var inner: Material = Slab._mat_at(s.back, bx.get_center().x) if not s.back.is_empty() else null
	var tone := Art.tone(skin)
	var core := Art.tone(s.core) if not s.glassy else tone
	var paper := Art.tone(inner) if inner != null else core
	# (where it ends up: on this floor, on the one below, or down in the street)
	var floor_y: float = sh.F.origin.y + float(sh.b["floor"])
	if s.flat and k == sh.floor_k:
		var under := house(sh.idx - STOREY)
		floor_y = (under["F"] as Transform3D).origin.y + float(under["floor"]) if not under.is_empty() else 0.03
	var lies: bool = s.flat or s.leans
	var high: bool = sh.idx >= STOREY and k < sh.outside and not s.flat or s.leans
	var out: Array = []
	var brick: bool = s.bricks or s.hard < 0.5
	var n := int(clampf(area * (15.0 if s.hard > 0.5 and not s.glassy else 9.0), 8.0, 95.0))
	var ps: Array = []
	var flat := Vector3(vel.x, 0.0, vel.z) * (0.45 if lies else 1.0)
	var tries := 0
	while ps.size() < n and tries < n * 4:
		tries += 1
		var q := Vector2(rng.randf_range(bx.position.x, bx.end.x), rng.randf_range(maxf(bx.position.y, 0.05), bx.end.y))
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var p: Vector3 = s.at(q, -s.thick * rng.randf())
		var big := lerpf(0.05, 0.26, pow(rng.randf(), 2.4))
		var size := Vector3(big * 1.7, big * 0.75, big) if s.bricks else Vector3(big, big * rng.randf_range(0.3, 0.9), big * rng.randf_range(0.6, 1.3))
		if s.hard < 0.5 or s.leans:
			size = Vector3(big * 2.0, 0.02, big * 1.4)
		elif s.glassy:
			size = Vector3(big * 2.2, 0.01, big * 1.6)
		var back := rng.randf() < 0.2
		var v := flat * (rng.randf_range(0.2, 0.85) if not back else -rng.randf_range(0.05, 0.3)) \
			+ Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(-0.5, 3.4), rng.randf_range(-1.8, 1.8))
		if lies:
			v.y = rng.randf_range(-3.0, 1.0 if s.flat else 3.0) + clampf(vel.y * 0.4, -8.0, 4.0)
		var c := [core, core, tone, paper][rng.randi() % 4] as Color
		c = c.lightened(rng.randf_range(0.0, 0.12)) if rng.randf() < 0.5 else c.darkened(rng.randf_range(0.0, 0.2))
		var turn := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * (0.5 if brick else TAU))
		(out if high and v.dot(s.n) > 0.0 else ps).append([p, turn.scaled_local(size), v, rng.randf_range(-10.0, 10.0), c, size.y])
	var kind := "brick" if s.bricks else "wood" if s.hard < 0.5 or s.leans else "glass" if s.glassy else "chunk"
	Burst.throw(parent, kind, ps, floor_y, null, 40.0)
	Burst.throw(parent, kind, out, 0.03, null, 40.0)
	var dust := tone.lerp(Color(0.86, 0.8, 0.72), 0.6)
	var mid: Vector3 = s.at(bx.get_center(), -s.thick * 0.5)
	var strong := clampf(area * 0.45, 0.6, 3.0)
	Fx.dust(parent, mid + flat.normalized() * 0.8, strong, dust)
	Fx.dust(parent, mid - flat.normalized() * 0.7 - Vector3(0, 0.5, 0), strong * 0.8, dust)
	# lumps with a bit of wall still on them
	var lumps := int(clampf(area * 0.9, 0.0, 5.0)) if s.hard > 0.5 and not s.glassy else 0
	for j in lumps:
		var q := Vector2(rng.randf_range(bx.position.x, bx.end.x), rng.randf_range(maxf(bx.position.y, 0.3), bx.end.y))
		var size := Vector3(rng.randf_range(0.3, 0.62), rng.randf_range(0.22, 0.46), minf(s.thick, 0.24) * 0.9)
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
	body.global_transform = Transform3D(Basis(s.t if s.t.cross(s.up).dot(s.n) > 0.0 else -s.t, s.up, s.n), p)
	body.linear_velocity = v
	body.angular_velocity = Vector3(rng.randf_range(-7, 7), rng.randf_range(-7, 7), rng.randf_range(-7, 7))
	Art.smooth(body)
	_lumps.append(body)
	while _lumps.size() > 34:
		var old = _lumps.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Host: a bang at `at` blows the panes out of building (or floor) `i` up to `reach` metres away.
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


## Host: a bang at `at` takes a round bite of `radius` metres out of every wall, floor and ceiling near it
## (or only of building `only`; `just`: only of that floor of it).
func blast(at: Vector3, radius: float, vel_of: float = 9.0, only := -1, just := false) -> void:
	for e in floors(Vector2(at.x, at.z), radius, at.y - radius, at.y + radius):
		if only >= 0 and (e[0] != only if just else e[0] & (STOREY - 1) != only & (STOREY - 1)):
			continue
		var sh: Shell = open(e[0])
		for k in sh.slabs.size():
			var s = sh.slabs[k]
			var p: Vector3 = s.local(at)
			var away := absf(p.z + s.thick * 0.5)
			if away > radius * (1.0 if s.hard > 0.5 else 1.3) or p.x < -radius or p.x > s.length + radius or p.y < s.y0 - radius or p.y > s.y1 + radius:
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
		for j in sh.over.size():
			if not sh.b["lost"].has("o%d" % j):
				var mine: AABB = sh.b["over"][j]["L"]
				var q: Vector3 = sh.F.affine_inverse() * at
				if q.distance_to(q.clamp(mine.position, mine.end)) < radius * 1.2:
					world.wall_cut(e[0], OVER + j, PackedVector2Array(), (sh.F * mine.get_center() - at).normalized() * vel_of * 0.7 + Vector3(0, vel_of * 0.3, 0), randi(), null, 0.0)


## Every player: pane `i` of building `b` breaks.
func smash_glass(b: int, i: int, vel: Vector3, late := false) -> void:
	var e := house(b)
	if e.is_empty():
		return
	if late and not opened.has(b):
		e["lost"]["g%d" % i] = true
		return
	open(b).smash_glass(i, vel, not late)
