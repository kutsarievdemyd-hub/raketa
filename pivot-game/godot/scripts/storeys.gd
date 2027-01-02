## What stands on a building's ground floor: the floors above it, and its roof. As long as nothing
## happens up there it's all part of the baked street (tiles.gd). When something's about to hit it, the
## floor it's going to hit opens by itself, and then it's like any other ground floor (shell.gd): walls,
## windows, rooms, something to stand on and something overhead, all of which breaks where it's hit.
## What's still shut above and below it is put up as plain boxes in the meantime.
## A floor goes by the number of its building, plus STOREY for every floor up.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Slab = preload("res://scripts/slab.gd")
const Solids = preload("res://scripts/solids.gd")
const Shells = preload("res://scripts/shells.gd")

const STOREY := 4096
const HIGH := 3.0          # from one floor to the next
const LEAST := 2.3         # what's lower than this belongs to the floor below it
const WINDOWS := ["win_frame", "lwin_frame", "mwin_frame"]
## What's put up in batches, and how far in front of the wall that is (city.gd _windows).
const ROWS := {"win_frame": 0.35, "lwin_frame": 0.35, "mwin_frame": 0.35,
	"win_lit": 0.35, "win_dark": 0.35, "win_sky": 0.35, "win_curtain": 0.35,
	"lwin_lit": 0.35, "lwin_dark": 0.35, "lwin_sky": 0.35, "lwin_curtain": 0.35,
	"mwin_lit": 0.35, "mwin_dark": 0.35, "mwin_sky": 0.35, "mwin_curtain": 0.35,
	"sill": 0.35, "lintel": 0.35, "spandrel": 0.35, "bracket": 0.45, "ac": 0.6, "flower": 1.1,
	"bal_slab": 0.9, "bal_rail": 1.4, "bal_side": 0.9, "gbal_slab": 1.0, "gbal_glass": 1.55,
	"fe_plat": 0.95, "fe_rail": 1.5, "fe_ladder": 1.5}
## (the bars of a railing are a batch of their own, in the same places)
const BARS := {"bal_rail": "bal_rail_bars", "bal_side": "bal_side_bars", "fe_rail": "fe_rail_bars"}

static var lists := {}     # each batch's places: a floor looks up its own when it opens


static func reset() -> void:
	lists.clear()
	_boxes.clear()


# ------------------------------------------------------------------ what's up there

## Where the floors of building `b` begin: the first above the ground floor, the next, ..., the roof.
## Nothing if there's only the ground floor.
static func levels(b: Dictionary) -> Array:
	var ring: float = b["ring"]
	var h: float = b["h"]
	if b["kind"] == "house":
		return [ring, h] if h - ring > 2.0 else []
	if b.get("layout", "") == "walkup" or h - ring < 0.35:
		return []
	var out: Array = [ring]
	var y := 7.5 if b.get("style", "") == "glass" and ring < 5.0 else ring + HIGH
	while h - y > LEAST:
		out.append(y)
		y += HIGH
	out.append(h)
	return out


## Every floor above the ground floor: [from, to, its outline in the building's (x, z), is its ceiling a roof].
## Then come the steps back of what's built on top of that, each a floor by itself. (A house has its attic there,
## with what's to know about its roof as a fifth entry: [..., city.gd's "last_roof"].)
static func _spans(b: Dictionary) -> Array:
	var out: Array = []
	var lv: Array = b["levels"]
	for s in range(1, lv.size()):
		out.append([lv[s - 1], lv[s], Rect2(float(b["w"]) * -0.5, 0.0, b["w"], b["d"]), s == lv.size() - 1 and not b.has("roof")])
	(b["steps"] as Array).sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	out.append_array(b["steps"])
	return out


# ------------------------------------------------------------------ a house's roof

## The slopes of a roof over a `w` x `d` box whose walls stop at y = 0 (x across, z from 0 to d): "gx" gabled with the
## ridge along x, "gz" along z, "hip" hipped. `rise`: how high the ridge is, `ov`: how far the eaves stick out.
## Returns [[[its corners, its eave from, to], ...], [[an eave from, to], ...]].
static func faces(kind: String, w: float, d: float, rise: float, ov: float) -> Array:
	var hw := w * 0.5
	var out: Array = []
	var eaves: Array = []
	if kind == "gx":
		var t := rise / (d * 0.5)
		var ey := -ov * t
		var og := 0.3
		var r0 := Vector3(-hw - og, rise, d * 0.5)
		var r1 := Vector3(hw + og, rise, d * 0.5)
		var f0 := Vector3(-hw - og, ey, -ov)
		var f1 := Vector3(hw + og, ey, -ov)
		var b0 := Vector3(-hw - og, ey, d + ov)
		var b1 := Vector3(hw + og, ey, d + ov)
		out.append([[f0, f1, r1, r0], f0, f1])
		out.append([[b1, b0, r0, r1], b1, b0])
		eaves = [[f0, f1], [b0, b1]]
	elif kind == "gz":
		var t := rise / hw
		var ey := -ov * t
		var og := 0.3
		var r0 := Vector3(0, rise, -og)
		var r1 := Vector3(0, rise, d + og)
		var l0 := Vector3(-hw - ov, ey, -og)
		var l1 := Vector3(-hw - ov, ey, d + og)
		var q0 := Vector3(hw + ov, ey, -og)
		var q1 := Vector3(hw + ov, ey, d + og)
		out.append([[l0, l1, r1, r0], l0, l1])
		out.append([[q1, q0, r0, r1], q1, q0])
		eaves = [[l0, l1], [q0, q1]]
	else:
		# hipped: a short ridge along the longer side, every slope the same pitch
		var t := rise / (minf(w, d) * 0.5)
		var ey := -ov * t
		var x0 := -hw - ov
		var x1 := hw + ov
		var z0 := -ov
		var z1 := d + ov
		var c0: Vector3
		var c1: Vector3
		if w >= d:
			c0 = Vector3(-(hw - d * 0.5), rise, d * 0.5)
			c1 = Vector3(hw - d * 0.5, rise, d * 0.5)
		else:
			c0 = Vector3(0, rise, d * 0.5 - (d * 0.5 - hw))
			c1 = Vector3(0, rise, d * 0.5 + (d * 0.5 - hw))
		var p00 := Vector3(x0, ey, z0)
		var p10 := Vector3(x1, ey, z0)
		var p01 := Vector3(x0, ey, z1)
		var p11 := Vector3(x1, ey, z1)
		if w >= d:
			out.append([[p00, p10, c1, c0], p00, p10])
			out.append([[p11, p01, c0, c1], p11, p01])
			out.append([[p01, p00, c0], p01, p00])
			out.append([[p10, p11, c1], p10, p11])
		else:
			out.append([[p00, p10, c0], p00, p10])
			out.append([[p11, p01, c1], p11, p01])
			out.append([[p01, p00, c0, c1], p01, p00])
			out.append([[p10, p11, c1, c0], p10, p11])
		eaves = [[p00, p10], [p01, p11], [p00, p01], [p10, p11]]
	return [out, eaves]


## What of a shut roof is solid, in the house's frame.
static func roof_hull(roof: Dictionary, w: float, d: float) -> PackedVector3Array:
	var wh: float = roof["wh"]
	var pts := PackedVector3Array()
	var up := wh + (0.05 + float(roof["snow"]) if roof["snow"] > 0.0 else 0.0)
	for f in faces(roof["kind"], w, d, roof["rise"], roof["ov"])[0]:
		for p: Vector3 in f[0]:
			pts.append(p + Vector3(0, up, 0))
	var low := 3.45
	if wh > low:
		return pts
	# (cut off at that height)
	var out := PackedVector3Array()
	for p in pts:
		if p.y >= low:
			out.append(p)
			continue
		for q in pts:
			if q.y > low:
				out.append(p.lerp(q, (low - p.y) / (q.y - p.y)))
	return out


## A piece of a house that's above its ground floor, or is its roof, or stands on that.
static func take_house(b: Dictionary, mi: MeshInstance3D, xf: Transform3D, ab: AABB) -> void:
	var L: AABB = (b["F"] as Transform3D).affine_inverse() * ab
	var bit := {"mesh": mi.mesh, "xf": xf, "m": mi.material_override, "role": "trim", "L": L, "far": mi.visibility_range_end, "node": mi}
	if mi.has_meta("on_roof"):
		if mi.has_meta("hull"):
			bit["hull"] = mi.get_meta("hull")
		b["on_roof"].append(bit)
	else:
		if mi.has_meta("roof") or mi.has_meta("eave"):
			bit["step"] = b["steps"][0]
			if mi.has_meta("roof"):
				bit["role"] = "attic"
		elif (b["levels"] as Array).is_empty():
			return
		elif mi.has_meta("upper"):
			bit["role"] = "hull"
		elif L.size.x > float(b["w"]) - 0.6 and L.size.z > float(b["d"]) - 0.6:
			bit["role"] = "band"
		bit["side"] = Shells.side_of(b, L.get_center())
		b["high"].append(bit)
	mi.set_meta("bit", bit)


## Which floor of `b` height `y` is on (1: the first above the ground floor).
static func level_at(b: Dictionary, y: float) -> int:
	var lv: Array = b["levels"]
	for s in range(1, lv.size() - 1):
		if y < lv[s]:
			return s
	return lv.size() - 1


## The same for a piece with box `L`, which may be part of a step.
static func _whose(b: Dictionary, bit: Dictionary) -> int:
	if bit.has("step"):
		return _after(b) + (b["steps"] as Array).find(bit["step"])
	return level_at(b, (bit["L"] as AABB).get_center().y)


## The number of the first of the steps.
static func _after(b: Dictionary) -> int:
	return maxi((b["levels"] as Array).size(), 1)


## A piece of the town that's above building `b`'s ground floor: its place `xf`, and `ab`, the box it fills.
static func take(b: Dictionary, mi: MeshInstance3D, xf: Transform3D, ab: AABB) -> void:
	var F: Transform3D = b["F"]
	var L: AABB = F.affine_inverse() * ab
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var tall: bool = not (b["levels"] as Array).is_empty()
	var role := "trim"
	var step: Array = []
	if mi.has_meta("on_top") or L.position.y > h - 0.05 and ab.size.y > 1.0 and not corners(mi.mesh).is_empty():
		# (a spire, a tank)
		_on_top(b, mi, xf, L)
		return
	if mi.has_meta("upper"):
		role = "hull"
		if L.position.y > h - 0.05:
			role = "step"
			step = [L.position.y, L.end.y, Rect2(L.position.x, L.position.z, L.size.x, L.size.z), true]
			b["steps"].append(step)
	elif L.position.y > h - 0.05 and not (b["steps"] as Array).is_empty() and L.position.y > float(b["steps"][-1][0]) - 0.02:
		# (round the edge of the last step, or its roof)
		step = b["steps"][-1]
		if L.size.x < (step[2] as Rect2).size.x - 0.3 or L.size.z < (step[2] as Rect2).size.y - 0.3:
			_on_top(b, mi, xf, L)
			return
		role = "band" if L.end.y < float(step[1]) + 0.05 else "roof"
	elif L.size.x > w - 0.9 and L.size.z > d - 0.9 and L.position.y > h - 0.05:
		if L.position.y > h + 0.8:
			_on_top(b, mi, xf, L)
			return
		role = "roof"
	elif L.size.y < 0.05 and L.size.x * L.size.z > 4.0:
		if L.position.y < h - 0.1 or L.position.y > h + 0.1:
			return
		role = "roof"      # (a row of houses has one each)
	elif L.size.x > w - 0.6 and L.size.z > d - 0.6:
		role = "band"
	elif L.end.y > h + 1.0 and L.position.y > h - 0.3:
		_on_top(b, mi, xf, L)
		return
	elif L.position.y > h - 0.3:
		# (round the edge of the roof, or on it?)
		var edge := L.position.x < -w * 0.5 + 0.05 or L.end.x > w * 0.5 - 0.05 or L.position.z < 0.05 or L.end.z > d - 0.05
		if not edge or L.position.y > h + 0.15 or maxf(L.size.x, L.size.z) < 1.0:
			_on_top(b, mi, xf, L)
			return
	elif L.position.z > 0.35 and L.end.z < d - 0.35 and L.position.x > -w * 0.5 + 0.35 and L.end.x < w * 0.5 - 0.35:
		return
	elif tall and L.size.y > 3.2 and _is_box(mi.mesh, F.basis.inverse() * xf.basis):
		role = "tall"
	if mi.has_meta("closed"):
		role = "closed"
	if not tall and role != "roof":
		return
	var bit := {"mesh": mi.mesh, "xf": xf, "m": mi.material_override, "role": role, "L": L, "side": Shells.side_of(b, L.get_center()),
		"far": mi.visibility_range_end, "node": mi}
	if not step.is_empty():
		bit["step"] = step
	mi.set_meta("bit", bit)
	b["high"].append(bit)


## Part of something that stands on one of the floors of `b` for as long as that's shut.
static func take_inside(b: Dictionary, mi: MeshInstance3D, node: Node3D, at: Vector3) -> void:
	var xf := mi.transform
	var up := mi.get_parent()
	while up != node:
		xf = (up as Node3D).transform * xf
		up = up.get_parent()
	xf = node.transform * xf
	var bit := {"mesh": mi.mesh, "xf": xf, "m": mi.material_override, "role": "closed", "side": 0, "far": mi.visibility_range_end, "node": mi,
		"L": AABB((b["F"] as Transform3D).affine_inverse() * (at + Vector3(0, 0.5, 0)), Vector3.ONE * 0.1)}
	mi.set_meta("bit", bit)
	b["high"].append(bit)


## It stands on the roof: a hut, a pipe, a skylight, the frame of a billboard.
static func _on_top(b: Dictionary, mi: MeshInstance3D, xf: Transform3D, L: AABB) -> void:
	if (b["levels"] as Array).is_empty() and not b["top"] or mi.has_meta("bit") or L.position.y > float(b["h"]) + 16.0:
		return
	var bit := {"mesh": mi.mesh, "xf": xf, "m": mi.material_override, "L": L, "node": mi}
	var pts := corners(mi.mesh)
	if not pts.is_empty():
		bit["corners"] = pts
		bit["L"] = around((b["F"] as Transform3D).affine_inverse() * xf * pts)
	mi.set_meta("bit", bit)
	b["on_roof"].append(bit)


## The corners of something that isn't a box: a spire, a tank, a gable.
static func corners(mesh: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh is CylinderMesh:
		var cm := mesh as CylinderMesh
		var n := mini(cm.radial_segments, 12)
		for e in [[cm.bottom_radius, -0.5], [cm.top_radius, 0.5]]:
			for k in n if e[0] > 0.01 else 1:
				# (its first corner points to +z, like the engine's)
				out.append(Vector3(sin(TAU * k / n) * e[0], cm.height * e[1], cos(TAU * k / n) * e[0]))
	elif mesh is PrismMesh:
		var s := (mesh as PrismMesh).size * 0.5
		for z in [-s.z, s.z]:
			out.append_array(PackedVector3Array([Vector3(-s.x, -s.y, z), Vector3(s.x, -s.y, z), Vector3(0, s.y, z)]))
	return out


## The box round some points.
static func around(pts: PackedVector3Array) -> AABB:
	var out := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		out = out.expand(p)
	return out


## The lettering on a building's upper floors, or on what stands on its roof.
static func take_label(b: Dictionary, l: Label3D, at: Vector3, xf: Transform3D) -> void:
	var p := (b["F"] as Transform3D).affine_inverse() * at
	b["on_roof" if at.y > float(b["h"]) + 0.8 else "high_labels"].append({"node": l, "xf": xf, "m": null, "mesh": null, "L": AABB(p - Vector3.ONE * 0.05, Vector3.ONE * 0.1), "label": true})


static func _is_box(mesh: Mesh, b: Basis) -> bool:
	if not (mesh is BoxMesh or mesh.has_meta("box")):
		return false
	for a in 3:
		var v := (b[a] as Vector3).abs()
		if maxf(v.x, maxf(v.y, v.z)) < 0.999:
			return false
	return true


## Whose window, sill and balcony is whose: every floor gets a list of its own of each batch, and one
## bit for each of those lists, so that a whole row of them comes out of the tiles at once.
static func gather(c: Dictionary) -> void:
	for key: String in ROWS:
		var xs: Array = c[key]
		lists[key] = xs
		var back: float = ROWS[key]
		var lift := 0.5 if key == "gbal_slab" else 0.0       # (it hangs a bit below its own floor)
		var b := {}
		var rect := Rect2()
		for i in xs.size():
			var x: Transform3D = xs[i]
			if x.origin.y < 2.9 or x.basis.x == Vector3.ZERO:
				continue
			var p := x.origin - x.basis.z.normalized() * back
			var q := Vector2(p.x, p.z)
			if not rect.has_point(q):
				b = {}
				rect = Rect2()
				for e in Shells.near(q, 0.0):
					b = Shells.bs[e[0]]
					rect = b["rect"]
					break
			if b.is_empty():
				continue
			var y: float = x.origin.y + lift
			if b.has("roof") and y > float(b["h"]) + 0.1:
				# (a dormer's: it goes when that goes)
				var its := {"mesh": null, "m": null, "xf": x, "row": true, "L": AABB((b["F"] as Transform3D).affine_inverse() * x.origin - Vector3.ONE * 0.2, Vector3.ONE * 0.4)}
				b["on_roof"].append(its)
				b["loose_rows"].append([key, i, its])
				continue
			if (b["levels"] as Array).is_empty():
				continue
			if y < b["levels"][0] or y > float(b["h"]) + (0.1 if key != "bracket" else 1.3):
				continue
			var s := level_at(b, y)
			var rows: Dictionary = b["rows"]
			if not rows.has(s):
				rows[s] = {}
			if not rows[s].has(key):
				rows[s][key] = []
			(rows[s][key] as Array).append(i)
	for b in Shells.bs:
		if b.has("roof"):
			b["spans"] = _spans(b)
			b["over"] = _things(b, 0, Vector3.ZERO)
		elif b.has("levels") and not (b["levels"] as Array).is_empty():
			b["spans"] = _spans(b)
		elif b.get("top", false):
			b["over"] = _things(b, 0, Vector3.ZERO)
		else:
			continue
		_harden(b)


## A shut roof is as solid as it looks, and so is what's built or stands on it: shapes of its building's own body,
## for every floor that has a roof over it. (When that opens, its own take their place: shell.gd _make, _stand.)
static func _harden(b: Dictionary) -> void:
	var body: Node3D = b["body"]
	var to := body.transform.affine_inverse() * (b["F"] as Transform3D)
	var spans: Array = b.get("spans", [])
	b["hard"] = {}
	b["tall"] = {}
	for s in spans.size() + 1:
		if not (b["top"] if s == 0 else spans[s - 1][3]):
			continue
		var shapes: Array = []
		if s > 0 and (spans[s - 1] as Array).size() > 4:
			shapes.append(b["roof_shape"])
		else:
			var r := Rect2(float(b["w"]) * -0.5, 0.0, b["w"], b["d"]) if s == 0 else spans[s - 1][2] as Rect2
			var from: float = b["h"] if s == 0 or s < _after(b) else spans[s - 1][0]
			var up: float = b["h"] if s == 0 else spans[s - 1][1]
			for bit: Dictionary in b["high"]:
				if bit["role"] == "roof" and (s == 0 or _whose(b, bit) == s):
					up = maxf(up, (bit["L"] as AABB).end.y)
			if up - from > 0.03:
				shapes.append(Art.shape_box(body, to * Vector3(r.get_center().x, (up + from) * 0.5 - 0.1, r.get_center().y), Vector3(r.size.x, up - from + 0.2, r.size.y), to.basis))
		var tall: Array = []
		for th: Dictionary in _things(b, s, Vector3.ZERO):
			tall.append(th["L"])
			var hull := PackedVector3Array()
			for bit: Dictionary in th["bits"]:
				if bit.has("hull"):
					hull = body.transform.affine_inverse() * (bit["xf"] as Transform3D) * (bit["hull"] as PackedVector3Array)
			if not hull.is_empty():
				var cs := CollisionShape3D.new()
				var sh := ConvexPolygonShape3D.new()
				sh.points = hull
				cs.shape = sh
				body.add_child(cs)
				shapes.append(cs)
				continue
			for bit: Dictionary in th["bits"]:
				if bit.has("label") or bit["mesh"] == null:
					continue
				if bit.has("corners"):
					var one := CollisionShape3D.new()
					one.shape = ConvexPolygonShape3D.new()
					(one.shape as ConvexPolygonShape3D).points = body.transform.affine_inverse() * (bit["xf"] as Transform3D) * (bit["corners"] as PackedVector3Array)
					body.add_child(one)
					shapes.append(one)
					continue
				var L: AABB = bit["L"]
				shapes.append(Art.shape_box(body, to * L.get_center(), L.size.max(Vector3.ONE * 0.06), to.basis))
		b["hard"][s] = shapes
		b["tall"][s] = tall


## The same for the tiles (city.gd _flush): batch -> {number: the bit it's part of}.
static func mark(b: Dictionary, taken: Dictionary) -> void:
	for e: Array in b.get("loose_rows", []):
		if not taken.has(e[0]):
			taken[e[0]] = {}
		taken[e[0]][e[1]] = e[2]
	for s: int in b["rows"]:
		var bits: Array = []
		for key: String in b["rows"][s]:
			var here := [key]
			if BARS.has(key):
				here.append(BARS[key])
			for k: String in here:
				var bit := {}
				bits.append(bit)
				if not taken.has(k):
					taken[k] = {}
				for i in b["rows"][s][key]:
					taken[k][i] = bit
		b["row_bits"][s] = bits


# ------------------------------------------------------------------ one floor

## The floors above `b`'s ground floor, each as a building of its own (see shells.gd _know).
static func of(b: Dictionary) -> Array:
	if b.has("storeys"):
		return b["storeys"]
	var out: Array = []
	var s := 1
	for sp: Array in b.get("spans", []):
		out.append(_floor(b, s, sp[0], sp[1], sp[2], sp[3], sp[4] if sp.size() > 4 else {}))
		s += 1
	b["storeys"] = out
	return out


static func _floor(b: Dictionary, s: int, y0: float, y1: float, r: Rect2, top: bool, attic := {}) -> Dictionary:
	var F: Transform3D = b["F"]
	var w := r.size.x
	var d := r.size.y
	var shift := Vector3(r.get_center().x, y0, r.position.y)      # (where its own frame is)
	var G := Transform3D(F.basis, F * shift)
	var c0 := G * Vector3(-w * 0.5, 0, 0)
	var c1 := G * Vector3(w * 0.5, 0, d)
	var step: bool = s >= _after(b)
	var e := {"idx": int(b["idx"]) + s * STOREY, "of": b, "storey": s, "rect": Rect2(c0.x, c0.z, c1.x - c0.x, c1.z - c0.z).abs(), "w": w, "d": d, "n": b["n"],
		"F": G, "h": y1 - y0, "ring": y1 - y0, "floor": 0.035, "kind": b["kind"], "style": b.get("style", ""), "free": _shut_in, "cuts": {}, "lost": {},
		"bits": [], "mm": [], "walls": [], "labels": [], "gaps": [], "wall": b["wall"], "top": top, "step": step, "row_bits": b["row_bits"].get(s, [])}
	for k in ["landmark", "interior", "hall_kind", "shop_kind"]:
		if b.has(k):
			e[k] = b[k]
	if not attic.is_empty():
		e["attic"] = attic
	var walls: Array = []
	for bit: Dictionary in b["high"]:
		var L: AABB = bit["L"]
		var lo := maxf(L.position.y, y0)
		var hi := minf(L.end.y, y1)
		if step or bit.has("step"):
			if _whose(b, bit) != s:
				continue
			var own := bit.duplicate()
			own["of"] = bit
			own["L"] = AABB(L.position - shift, L.size)
			if bit["role"] == "attic":
				own["role"] = "closed"
			elif bit["role"] == "step":
				own["role"] = "closed"
				walls.append({"a": -w * 0.5, "b": w * 0.5, "m": bit["m"]})
			e["bits"].append(own)
			continue
		match bit["role"]:
			"hull":
				if hi - lo > (y1 - y0) * 0.6:
					walls.append({"a": L.position.x, "b": L.end.x, "m": bit["m"]})
				elif hi - lo > 0.05:
					e["bits"].append(_part(b, G, bit, lo, hi, "band"))
			"tall":
				if hi - lo > 0.05:
					e["bits"].append(_part(b, G, bit, lo, hi, "trim"))
			_:
				if _whose(b, bit) != s:
					continue
				var mine := bit.duplicate()
				mine["of"] = bit
				mine["L"] = AABB(L.position - Vector3(0, y0, 0), L.size)
				e["bits"].append(mine)
	for l: Dictionary in b["high_labels"]:
		var y: float = (l["L"] as AABB).get_center().y
		if y >= y0 and (y < y1 or top and not step):
			e["labels"].append(l["node"])
	if top or b.has("roof"):
		e["over"] = _things(b, s, shift)
	walls.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["b"] < q["b"])
	e["walls"] = walls
	if b.has("stalls"):
		# (a car park: posts and low walls in front)
		e["walls"] = [{"a": -w * 0.5, "b": w * 0.5, "m": b["wall"]}]
		e["stalls"] = b["stalls"].get(s, [])
		for g: Dictionary in b["high_gaps"]:
			if g["s"] == s:
				e["gaps"].append(g.duplicate())
	elif not walls.is_empty():
		e["wall"] = walls[0]["m"]
	var inv := G.affine_inverse()
	for key: String in b["rows"].get(s, {}):
		var xs: Array = lists[key]
		for i in b["rows"][s][key]:
			var x: Transform3D = xs[i]
			var side := _facing(inv.basis * x.basis.z)
			if key in WINDOWS:
				var p := inv * x.origin
				var sc := x.basis.get_scale()
				var half := Vector2(0.6 * sc.x, 0.75 * sc.y)
				var u := p.x if side < 2 else p.z
				e["gaps"].append({"side": side, "a": u - half.x, "b": u + half.x, "y0": maxf(p.y - half.y, 0.1), "y1": minf(p.y + half.y, y1 - y0 - 0.06),
					"kind": "win", "pre": key.trim_suffix("win_frame")})
			elif not key.contains("win_"):
				e["mm"].append([key, i, x, side, {}])
	return e


## What stands on the roof over floor `s` (0: the ground floor), sorted into what hangs together: [{"bits", "L" (its box in
## the floor's frame)}, ...].
static func _things(b: Dictionary, s: int, shift: Vector3) -> Array:
	var out: Array = []
	for bit: Dictionary in b["on_roof"]:
		var L: AABB = bit["L"]
		var on := -1 if s > 0 else 0
		var best := -INF
		var k := 0
		if b.has("roof"):
			# (a chimney has a piece on every floor, a dormer's on the roof)
			on = 0
			for sp: Array in b["spans"]:
				k += 1
				if L.get_center().y > sp[0]:
					on = k
			if on != s:
				continue
		for sp: Array in b.get("spans", []) if not b.has("roof") else []:
			k += 1
			var c := Vector2(L.get_center().x, L.get_center().z)
			if sp[3] and (sp[2] as Rect2).grow(0.3).has_point(c) and float(sp[1]) < L.position.y + 0.75 and float(sp[1]) > best:
				best = sp[1]
				on = k
		if on != s:
			continue
		L.position -= shift
		var into := {"bits": [bit], "L": L}
		for th: Dictionary in out.duplicate():
			if (th["L"] as AABB).grow(0.09).intersects(into["L"]):
				into["bits"].append_array(th["bits"])
				into["L"] = (into["L"] as AABB).merge(th["L"])
				out.erase(th)
		out.append(into)
	return out.filter(func(th: Dictionary) -> bool: return not (th["bits"] as Array).all(func(q: Dictionary) -> bool: return q.has("label")))


## There's nowhere to step out of an upper floor.
static func _shut_in(_side: int, _at: float) -> bool:
	return false


## The side of a building something looks out of (its outward way in the building's frame).
static func _facing(z: Vector3) -> int:
	if absf(z.z) > absf(z.x):
		return 0 if z.z < 0.0 else 1
	return 2 if z.x < 0.0 else 3


static var _boxes := {}

static func _box(size: Vector3) -> BoxMesh:
	var key := (size * 1000.0).round()
	if not _boxes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_boxes[key] = m
	return _boxes[key]


## What of a piece that runs up several floors is on this one (`G`: the floor's frame).
static func _part(b: Dictionary, G: Transform3D, bit: Dictionary, lo: float, hi: float, role: String) -> Dictionary:
	var L: AABB = bit["L"]
	var y0 := G.origin.y - (b["F"] as Transform3D).origin.y
	var mine := AABB(Vector3(L.position.x, lo - y0, L.position.z), Vector3(L.size.x, hi - lo, L.size.z))
	return {"mesh": _box(mine.size), "xf": Transform3D(G.basis, G * mine.get_center()), "m": bit["m"], "role": role, "L": mine, "side": bit["side"],
		"far": 0.0, "cut": true}


# ------------------------------------------------------------------ what's still shut

## The parts of `b` that stand shut, as heights [from, to]. `ground`: its ground floor is open.
static func runs(b: Dictionary, ground: bool) -> Array:
	var ys: Array = [0.0]
	ys.append_array(b["levels"] if not (b["levels"] as Array).is_empty() else [b["ring"], b["h"]])
	var out: Array = []
	var from := -1.0
	for s in ys.size() - 1:
		if ground if s == 0 else (b["open"] as Dictionary).has(s):
			if from >= 0.0:
				out.append([from, ys[s]])
			from = -1.0
		elif from < 0.0:
			from = ys[s]
	if from >= 0.0:
		out.append([from, ys[ys.size() - 1]])
	return out.filter(func(r: Array) -> bool: return r[1] - r[0] > 0.05)


## Some of its floors have opened or shut: what's left of it is put up again, to look at and to run into.
static func refit(b: Dictionary, ground: bool, parent: Node3D) -> void:
	var shut := runs(b, ground)
	_solid(b, shut)
	_hides(b, shut)
	for s in b.get("hard", {}):
		var off: bool = ground if s == 0 else (b["open"] as Dictionary).has(s)
		for cs in b["hard"][s]:
			if is_instance_valid(cs):
				(cs as CollisionShape3D).disabled = off
	if (b["open"] as Dictionary).is_empty():
		if b.has("rest"):
			if is_instance_valid(b["rest"]):
				(b["rest"] as Node).queue_free()
				(b["rest"] as Node3D).visible = false
			b.erase("rest")
			_whole(b, true)
		return
	if not b.has("rest"):
		_whole(b, false)
		var mi := MeshInstance3D.new()
		mi.name = "Rest_%d" % int(b["idx"])
		parent.add_child(mi)
		b["rest"] = mi
	var F: Transform3D = b["F"]
	var out := {}
	# (what a house in a row has more than its neighbours stays up in any case)
	var up := shut.duplicate()
	up.append([b["h"], 999.0])
	for bit: Dictionary in b["high"]:
		if not bit["role"] in ["hull", "tall"]:
			continue
		var L: AABB = bit["L"]
		for r in up:
			var lo := maxf(L.position.y, r[0])
			var hi := minf(L.end.y, r[1])
			if hi - lo < 0.03:
				continue
			var c := L.get_center()
			Slab.add_box(out, bit["m"], F * Vector3(c.x, (lo + hi) * 0.5, c.z), Vector3(L.size.x, hi - lo, L.size.z), F.basis.x, F.basis.z)
	var at := F * Vector3(0, float(b["h"]) * 0.5, float(b["d"]) * 0.5)
	(b["rest"] as MeshInstance3D).mesh = Slab.mesh_of(out, at) if not out.is_empty() else null
	(b["rest"] as MeshInstance3D).position = at


## The walls that go all the way up, in the baked street or out of it.
static func _whole(b: Dictionary, on: bool) -> void:
	for bit: Dictionary in b["high"]:
		if bit["role"] in ["hull", "tall"]:
			Solids.show_bit(bit, on)


## The building's own collider: a box for every part of it that's shut.
static func _solid(b: Dictionary, shut: Array) -> void:
	var body: Node = b["body"]
	if not is_instance_valid(body):
		return
	if not b.has("full"):
		for ch in body.get_children():
			if ch is CollisionShape3D and ch.shape is BoxShape3D:
				b["full"] = [(ch.shape as BoxShape3D).size, ch.position, [ch]]
				break
		if not b.has("full"):
			return
	var size: Vector3 = b["full"][0]
	var at: Vector3 = b["full"][1]
	var all: Array = b["full"][2]
	var low: float = (body as Node3D).global_position.y      # (where its frame is)
	var foot := low + at.y - size.y * 0.5
	var top := foot + size.y
	for k in maxi(shut.size(), all.size()):
		if k >= all.size():
			var more := CollisionShape3D.new()
			more.shape = BoxShape3D.new()
			body.add_child(more)
			all.append(more)
		var cs: CollisionShape3D = all[k]
		if k >= shut.size():
			cs.disabled = true
			continue
		var from: float = maxf(shut[k][0], foot)
		var to: float = minf(shut[k][1], top) if shut[k][1] < float(b["h"]) - 0.01 else top
		if shut[k][0] > 0.0 and shut[k][0] < 3.45 and shut[k][0] < float(b["ring"]) + 0.01:
			from = maxf(from, 3.45)      # (a truck is higher than a room in somebody's house: it goes in all the same)
		if to - from < 0.05:
			cs.disabled = true
			continue
		cs.disabled = false
		(cs.shape as BoxShape3D).size = Vector3(size.x, to - from, size.z)
		cs.position = Vector3(at.x, (from + to) * 0.5 - low, at.z)


## And what it hides behind it: the highest of those parts.
static func _hides(b: Dictionary, shut: Array) -> void:
	if not b.has("occ") or not is_instance_valid(b["occ"]):
		return
	var occ: OccluderInstance3D = b["occ"]
	var box := occ.occluder as BoxOccluder3D
	if not b.has("occ_full"):
		b["occ_full"] = [box.size, occ.position]
	var size: Vector3 = b["occ_full"][0]
	var at: Vector3 = b["occ_full"][1]
	var best := Vector2.ZERO
	for r in shut:
		var lo := maxf(at.y - size.y * 0.5, float(r[0]) + (0.3 if r[0] > 0.0 else 0.0))
		var hi := minf(at.y + size.y * 0.5, float(r[1]) - (0.0 if r[1] > float(b["h"]) - 0.01 else 0.3))
		if hi - lo > best.y - best.x:
			best = Vector2(lo, hi)
	occ.visible = best.y - best.x > 0.6
	if occ.visible:
		box.size = Vector3(size.x, best.y - best.x, size.z)
		occ.position = Vector3(at.x, (best.x + best.y) * 0.5, at.z)
