## The walk-up: the house the couch goes up into. Its walls are the same as everybody else's
## (slab.gd): they give way exactly where they're hit, as often as they're hit. But there are two
## floors of them round a stairwell, level.gd puts most of what's in it there, and it never shuts.
## Whatever hangs on a wall (posters, panelling, the canopy) comes down with its bit of wall.
extends "res://scripts/shell.gd"

const Solids = preload("res://scripts/solids.gd")
const Letters = preload("res://scripts/letters.gd")

const LOW := 3.14        # downstairs ends here, in the thick of the floor between
const F2 := 3.2          # the second floor
const TOP := 6.41
const ROOF := 6.8        # (the stairwell's walls go up to its own roof)
const MID := -3.5        # the middle of its front
const DOOR := Rect2(-0.7, -0.1, 1.4, 2.5)      # the way in, in (x, y)

var hung: Array = []     # what's on the walls: {"k", "r" (Rect2 on it), "e" (its bits, as solids.gd has them), "node", "labels", "strip"}


## Everything about it but the things on its walls. `m`: level.gd's materials.
func lay(m: Dictionary) -> void:
	outside = 10
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var rooms: Array = [
		# where (x0, z0, x1, z1 in the world), what it is, the side you come in from, its floor and its ceiling
		[[-12.0, -6.06, -5.3, -0.32], "drill", Plan.LEFT, 0.012, 2.95],
		[[-12.0, -10.0, -5.3, -6.18], "bedroom", Plan.FRONT, 0.012, 2.95],
		[[-5.0, -4.2, 1.44, -0.32], "living", Plan.BACK, F2, 6.2],
		[[1.56, -4.2, 5.0, -0.32], "kitchen", Plan.RIGHT, F2, 6.2],
		[[2.9, -8.5, 5.0, -4.5], "bath", Plan.FRONT, F2, 6.2],
	]
	b["plan"] = {"rooms": [], "walls": []}
	for e in rooms:
		var a: Array = e[0]
		b["plan"]["rooms"].append({"r": Rect2(MID - a[2], -a[3], a[2] - a[0], a[3] - a[1]), "theme": e[1], "kind": "", "face": e[2], "y": e[3], "h": e[4]})
		looks.append(Interiors.look(e[1], rng))
	(looks[2] as Dictionary)["wall"] = Art.surface("wallpaper", 1.6, Color("#E9C9D6"))
	var brick: Material = m["brick"]
	var lobby: Material = m["plaster"]
	var warm: Material = m["plaster_warm"]
	var paper: Material = m["wallpaper"]
	var bare := Art.surface("concrete", 2.0, Color(0.8, 0.79, 0.77))
	var drill: Material = looks[0]["wall"]
	var bed: Material = looks[1]["wall"]
	var karen: Material = looks[2]["wall"]
	var kitchen: Material = looks[3]["wall"]
	var bath: Material = looks[4]["wall"]
	var S := Vector3.BACK
	var N := Vector3.FORWARD
	var E := Vector3.RIGHT
	var W := Vector3.LEFT
	# ---- outside: the street front, the two sides, the back, the stairwell
	_put(Vector3(-12.3, 0, 0), Vector3(5.3, 0, 0), S, 0.0, LOW, 0.32, [[5.3, brick]], [[-12.0, null], [-5.3, drill], [-5.0, null], [5.0, lobby], [5.3, null]], [DOOR])
	_put(Vector3(-12.3, 0, 0), Vector3(5.3, 0, 0), S, LOW, TOP, 0.32, [[5.3, brick]], [[-12.0, null], [-5.3, paper], [-5.0, null], [1.5, karen], [5.0, kitchen], [5.3, null]])
	_put(Vector3(-12.3, 0, -10.3), Vector3(-12.3, 0, 0), W, 0.0, LOW, 0.3, [[0.0, brick]], [[-10.0, null], [-6.12, bed], [-0.32, drill], [0.0, null]])
	_put(Vector3(-12.3, 0, -10.3), Vector3(-12.3, 0, 0), W, LOW, TOP, 0.3, [[0.0, brick]], [[0.0, paper]])
	_put(Vector3(-12.3, 0, -10.3), Vector3(-0.3, 0, -10.3), N, 0.0, LOW, 0.3, [[-0.3, brick]], [[-12.0, null], [-5.3, bed], [-5.0, null], [-0.3, bare]])
	_put(Vector3(-12.3, 0, -10.3), Vector3(-0.3, 0, -10.3), N, LOW, TOP, 0.3, [[-0.3, brick]], [[-12.0, null], [-5.3, paper], [-5.0, null], [-0.3, bare]])
	_put(Vector3(5.3, 0, -15.3), Vector3(5.3, 0, 0), E, 0.0, LOW, 0.3, [[0.0, brick]], [[-15.0, null], [-8.5, lobby], [0.0, lobby]])
	_put(Vector3(5.3, 0, -15.3), Vector3(5.3, 0, 0), E, LOW, ROOF, 0.3, [[0.0, brick]], [[-8.65, lobby], [-4.35, bath], [0.0, kitchen]])
	_put(Vector3(-0.3, 0, -15.3), Vector3(-0.3, 0, -8.8), W, 0.0, ROOF, 0.3, [[-10.3, brick], [-8.8, bare]], [[-15.0, null], [-8.8, warm]])
	_put(Vector3(-0.3, 0, -15.3), Vector3(5.3, 0, -15.3), N, 0.0, ROOF, 0.3, [[5.3, brick]], [[0.0, null], [5.0, warm], [5.3, null]])
	# ---- inside, downstairs
	_put(Vector3(-5.0, 0, -10.0), Vector3(-5.0, 0, -0.32), E, 0.0, LOW, 0.3, [[-8.8, bare], [-0.32, lobby]], [[-6.12, bed], [-0.32, drill]], [], 0.45)
	# (the top step of the stairs lies on it)
	_put(Vector3(-5.0, 0, -8.5), Vector3(2.6, 0, -8.5), S, 0.0, LOW, 0.3, [[2.6, lobby]], [[-0.3, bare], [2.6, bare]], [Rect2(0.0, 2.98, 2.7, 0.3)]).ends = 2
	_put(Vector3(-12.0, 0, -6.06), Vector3(-5.3, 0, -6.06), S, 0.0, LOW, 0.12, [[-5.3, drill]], [[-5.3, bed]], [], 0.2)
	# ---- and upstairs
	_put(Vector3(-5.0, 0, -10.0), Vector3(-5.0, 0, -0.32), E, LOW, TOP, 0.3, [[-8.8, bare], [-4.35, paper], [-0.32, karen]], [[-0.32, paper]], [Rect2(-7.2, F2 - 0.1, 1.4, 2.5)], 0.45)
	_put(Vector3(-5.0, 0, -4.5), Vector3(5.0, 0, -4.5), N, LOW, TOP, 0.3, [[2.75, paper], [5.0, bath]], [[1.5, karen], [5.0, kitchen]], [], 0.45)
	_put(Vector3(2.6, 0, -8.5), Vector3(2.6, 0, -4.5), W, LOW, TOP, 0.3, [[-4.5, paper]], [[-4.5, bath]], [], 0.45).ends = 1
	_put(Vector3(-5.0, 0, -8.5), Vector3(0.0, 0, -8.5), S, LOW, TOP, 0.3, [[0.0, paper]], [[-0.3, bare], [0.0, warm]], [], 0.6).ends = 2
	_put(Vector3(2.6, 0, -8.8), Vector3(5.0, 0, -8.8), N, LOW, ROOF, 0.3, [[5.0, lobby]], [[5.0, bath]], [], 0.6).ends = 1
	_put(Vector3(1.44, 0, -4.2), Vector3(1.44, 0, -0.32), W, LOW, TOP, 0.12, [[-0.32, karen]], [[-0.32, kitchen]], [], 0.2)
	# the wall between the two flights is the banister too
	_put(Vector3(2.6, 0, -12.5), Vector3(2.6, 0, -8.505), E, 0.0, 4.2, 0.2, [[-8.505, warm]], [[-8.505, warm]], [], 0.7).ends = 7
	for k in slabs.size():
		var s = slabs[k]
		s.id = k
		for c in b["cuts"].get(k, []):
			s.cut(c)
	# skirting boards in the rooms nobody else does up
	for e in [[0, -12.0, -5.3, 0], [2, -6.06, -0.32, 0], [2, -10.0, -6.18, 1], [4, -12.0, -5.3, 1], [10, -10.0, -6.18, 1], [10, -6.06, -0.32, 0], [12, -12.0, -5.3, 0]]:
		_skirt(slabs[e[0]], e[1], e[2], e[0] != 12, looks[e[3]]["skirt"], 0.012)
	_skirt(slabs[12], -12.0, -5.3, true, looks[1]["skirt"], 0.012)
	for e in [[1, -5.0, 1.44, 2], [1, 1.56, 5.0, 3], [7, -4.2, -0.32, 3], [14, -5.0, 1.44, 2], [14, 1.56, 5.0, 3], [18, -4.2, -0.32, 3]]:
		_skirt(slabs[e[0]], e[1], e[2], true, looks[e[3]]["skirt"], F2)
	_skirt(slabs[13], -4.2, -0.32, false, looks[2]["skirt"], F2)
	_skirt(slabs[18], -4.2, -0.32, false, looks[2]["skirt"], F2)


func _skirt(s, from: float, to: float, inside: bool, c, y: float) -> void:
	if c == null:
		return
	var u0 := _u(s, from)
	var u1 := _u(s, to)
	s.skirts.append([minf(u0, u1), maxf(u0, u1), inside, Art.flat(c, 0.6), y])


## A coordinate along wall `s` (x or z, whichever way it runs) as metres from its left end.
static func _u(s, v: float) -> float:
	return (v - s.org.x) * signf(s.t.x) if absf(s.t.x) > 0.5 else (v - s.org.z) * signf(s.t.z)


## A wall from `a` to `e` (the foot of its outer face), `n` out of it. `out` and `inn`: what's on its two
## faces, [[as far as (x or z), material], ...]; `gaps`: Rect2 in (x or z, y).
func _put(a: Vector3, e: Vector3, n: Vector3, y0: float, y1: float, th: float, out: Array, inn: Array, gaps: Array = [], hard: float = 1.0) -> Slab:
	var s := Slab.new()
	s.setup(a, (e - a).normalized(), n, a.distance_to(e), y0, y1, th)
	s.hard = hard
	for p in out:
		s.front.append([_u(s, p[0]), p[1]])
	for p in inn:
		s.back.append([_u(s, p[0]), p[1]])
	for g in gaps:
		s.gaps.append(Rect2(_u(s, g.position.x), g.position.y, g.size.x, g.size.y))
	var skin: Material = out[0][1]
	s.bricks = _is_brick(skin)
	s.core = _core(skin) if hard > 0.5 else Art.surface("plaster", 1.0, Color(0.82, 0.8, 0.77))
	slabs.append(s)
	return s


## The doors and windows: [wall, middle along it (x or z), foot, wide, high, what]
const WAYS := [
	[0, -10.0, 0.85, 1.2, 1.5, "win"], [0, -7.0, 0.85, 1.2, 1.5, "win"],
	[1, -10.0, 4.1, 1.1, 1.4, "win"], [1, -7.0, 4.1, 1.1, 1.4, "win"], [1, -3.2, 4.05, 1.2, 1.5, "win"], [1, 2.8, 4.05, 1.2, 1.5, "win"],
	[9, 2.5, 2.6, 1.1, 1.4, "win"],
	[0, 0.0, 0.0, 1.4, 2.4, "arch"], [13, -6.5, F2, 1.4, 2.4, "arch"],
	[10, -2.92, 0.0, 1.0, 2.15, "flat"], [12, -9.2, 0.0, 0.95, 2.15, "inner"],
	[14, -2.65, F2, 1.0, 2.15, "flat"], [14, 4.1, F2, 0.9, 2.15, "inner"], [18, -2.2, F2, 0.95, 2.15, "inner"],
]

const FLAT := [2, 3]     # (Mrs. Higgins' windows)

func raise() -> void:
	for w in WAYS:
		if not (w[5] == "arch"):
			var s = slabs[w[0]]
			var y0: float = w[2] if w[5] == "win" else float(w[2]) - 0.1
			s.gaps.append(Rect2(_u(s, w[1]) - w[3] * 0.5, y0, w[3], float(w[2]) + w[4] - y0))
	for k in slabs.size():
		parts.append({})
		bodies.append(null)
		_make(k)
	parts.append(_floors())
	_draw(0)
	_draw(1)
	for w in WAYS:
		var s = slabs[w[0]]
		_fit(w[0], Rect2(_u(s, w[1]) - w[3] * 0.5, w[2], w[3], w[4]), {"kind": "win"} if w[5] == "win" else {"kind": "door", "style": w[5]})
	_see_through()
	dress()


## What the rooms level.gd doesn't do up have for floors and ceilings.
func _floors() -> Dictionary:
	var out := {}
	for k in looks.size():
		var rm: Dictionary = b["plan"]["rooms"][k]
		var r: Rect2 = rm["r"]
		for e in [["floor", float(rm["y"]) + (0.006 if rm["y"] > 1.0 else 0.0), Vector3.UP], ["ceil", float(rm["h"]) - 0.004, Vector3.DOWN]]:
			var up := Vector3(0, e[1], 0)
			Slab._quad(out, looks[k][e[0]], F * Vector3(r.position.x, 0, r.position.y) + up, F * Vector3(r.end.x, 0, r.position.y) + up,
				F * Vector3(r.end.x, 0, r.end.y) + up, F * Vector3(r.position.x, 0, r.end.y) + up, e[2])
	return out


const DRILLER := Vector3(-5.95, 0.012, -4.5)      # where Drill Guy stands, at the lobby's wall
var _tool: Node3D = null

## Room for him and his ladder of a life.
func _keep_clear(root: Node3D, w: float, d: float, H: float) -> void:
	super._keep_clear(root, w, d, H)
	if root.get_meta("theme") == "drill":
		var p: Vector3 = root.transform.affine_inverse() * DRILLER
		(root.get_meta("clear") as Array).append(Rect2(p.x - 0.6, p.z - 0.6, 1.2, 1.2))


## Drill Guy's always in. (Karen's out in the hall, watching.)
func _who_is_in(_root: Node3D, theme: String, _seed_: int) -> void:
	var w = get_parent().get("world")
	if theme != "drill" or w == null or w.anchors.get("people") == null:
		return
	_ppl = w.anchors["people"]
	if crowd == null:
		crowd = _ppl.add_place(Vector3(MID, 0, -7.6), 14.0)
		_tool = _ppl.driller(crowd, idx, DRILLER, -PI * 0.5)


## He's drilling: `secs` seconds of it.
func drilling(secs: float) -> void:
	if not is_instance_valid(_tool):
		return
	var home := Vector3(0.05, 1.21, -0.33)
	var tw := _tool.create_tween()
	for i in int(secs / 0.035):
		tw.tween_property(_tool, "position", home + Vector3(randf_range(-0.006, 0.006), randf_range(-0.006, 0.006), randf_range(-0.012, 0.004)), 0.035)
	tw.tween_property(_tool, "position", home, 0.1)
	for k in 3:
		get_tree().create_timer(0.3 + 0.7 * k).timeout.connect(func() -> void:
			if is_inside_tree():
				Fx.dust(get_parent(), DRILLER + Vector3(0.6, 1.2, 0.0), 0.16, Color(0.9, 0.86, 0.8)))


func theme_at(w: Vector3) -> String:
	var p: Vector3 = F.affine_inverse() * w
	for rm in b["plan"]["rooms"]:
		if (rm["r"] as Rect2).grow(0.2).has_point(Vector2(p.x, p.z)) and absf(w.y - (rm["y"] + rm["h"]) * 0.5) < 1.8:
			return rm["theme"]
	return "lobby" if w.y < F2 else "living"


# ------------------------------------------------------------------ what's on the walls

## Finds out what of `root`'s hangs on which wall (before it's all baked together).
func adopt(root: Node3D) -> void:
	for n in root.get_children():
		if not n is Node3D or n == self or n is Light3D or n is RigidBody3D or n.get_script() != null or n.has_meta("smash") or not n.get_groups().is_empty():
			continue
		var bits: Array = []
		var labels: Array = []
		var box := _around(n, Transform3D.IDENTITY, bits, labels)
		if box.size == Vector3.ZERO and labels.is_empty() or box.get_longest_axis_size() > 18.0:
			continue
		var best := -1
		var near := 0.27
		var on := Rect2()
		for k in slabs.size():
			var s = slabs[k]
			var a: Vector3 = s.local(box.position)
			var c: Vector3 = s.local(box.end)
			var u0 := minf(a.x, c.x)
			var u1 := maxf(a.x, c.x)
			var d0 := minf(a.z, c.z)
			var d1 := maxf(a.z, c.z)
			var mid := Vector2((u0 + u1) * 0.5, (box.position.y + box.end.y) * 0.5)
			if mid.x < -0.2 or mid.x > s.length + 0.2 or mid.y < s.y0 or mid.y > s.y1:
				continue
			# how far off it is, in front of the wall or behind it
			var gap := absf(d0) if (d0 + d1) * 0.5 > -s.thick * 0.5 else absf(d1 + s.thick)
			# what stands about in front of a wall isn't on it
			if d1 - d0 > 0.42 and box.position.y < 0.5 + (F2 if s.y0 > 1.0 else 0.0):
				continue
			if gap < near:
				near = gap
				best = k
				on = Rect2(u0, box.position.y, u1 - u0, box.size.y)
		if best < 0:
			continue
		for bit in bits:
			(bit["node"] as Node).set_meta("bit", bit)
		hung.append({"k": best, "r": on, "at": box.get_center(), "e": {"xf": Transform3D(Basis(), box.get_center()), "bits": bits}, "node": n, "labels": labels,
			"strip": n if n.has_meta("strip") else null})
		if hung[-1]["strip"] != null:
			hung[-1]["box"] = box
			hung[-1]["m"] = (n as MeshInstance3D).material_override


func _around(n: Node, up: Transform3D, bits: Array, labels: Array) -> AABB:
	if not n is Node3D:
		return AABB()
	var xf := up * (n as Node3D).transform
	var out := AABB()
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and n.visible:
		out = xf * (n as MeshInstance3D).mesh.get_aabb()
		bits.append({"mesh": n.mesh, "xf": xf, "m": n.material_override, "node": n})
	elif n is Label3D:
		out = AABB(xf.origin - Vector3.ONE * 0.02, Vector3.ONE * 0.04)
		labels.append(n)
	elif n is CollisionShape3D and n.shape is BoxShape3D:
		var size: Vector3 = (n.shape as BoxShape3D).size
		out = xf * AABB(-size * 0.5, size)
	for ch in n.get_children():
		var more := _around(ch, xf, bits, labels)
		if more.size != Vector3.ZERO:
			out = more if out.size == Vector3.ZERO else out.merge(more)
	return out


func cut(k: int, poly: PackedVector2Array, vel: Vector3, rng: RandomNumberGenerator, show: bool) -> void:
	super.cut(k, poly, vel, rng, show)
	if k < 0 or k >= slabs.size():
		return
	var s = slabs[k]
	var bx: Rect2 = Slab.box_of(poly)
	for h in hung.duplicate():
		# (a hole's a hole from both sides, and the next wall up shares what's on the joint)
		if h["k"] != k or not (h["r"] as Rect2).intersects(bx):
			continue
		var r: Rect2 = h["r"]
		var part := _share(r, poly)
		var mid: Vector2 = r.get_center()
		if part < 0.02 or part < 0.2 and h["strip"] == null and not Geometry2D.is_point_in_polygon(mid, poly):
			continue
		hung.erase(h)
		if h["strip"] != null and part < 0.9:
			_shorten_strip(h, bx, s)
		elif show and not (h["e"]["bits"] as Array).is_empty():
			_fling_bits(h, vel, rng)
		Solids.hide(h["e"])
		for l in h["labels"]:
			if is_instance_valid(l):
				l.visible = false
		var node = h["node"]
		if is_instance_valid(node) and not node is MeshInstance3D:
			(node as Node).queue_free()


func _shorten_strip(h: Dictionary, bx: Rect2, s) -> void:
	var r: Rect2 = h["r"]
	var ab: AABB = h["box"]
	var out: float = s.local(ab.get_center()).z
	var deep := absf(ab.size.dot(s.n))
	for sp in Slab._less([Vector2(r.position.x, r.end.x)], bx.position.x, bx.end.x):
		if sp.y - sp.x < 0.15:
			continue
		var c: Vector3 = s.at(Vector2((sp.x + sp.y) * 0.5, r.get_center().y), out)
		var size := Vector3(sp.y - sp.x, r.size.y, deep)
		var mi := Art.mesh_box(self, c, size, h["m"], Basis(s.t, Vector3.UP, s.t.cross(Vector3.UP)), 0.0)
		mi.layers |= Art.INDOORS
		var bit := {"mesh": mi.mesh, "xf": mi.transform, "m": h["m"], "node": mi}
		hung.append({"k": h["k"], "r": Rect2(sp.x, r.position.y, sp.y - sp.x, r.size.y), "at": c, "e": {"xf": Transform3D(Basis(), c), "bits": [bit]}, "node": mi, "labels": [],
			"strip": mi, "box": mi.transform * mi.mesh.get_aabb(), "m": h["m"]})


func _fling_bits(h: Dictionary, vel: Vector3, rng: RandomNumberGenerator) -> void:
	var model := Solids.copy(h["e"])
	if model.get_child_count() == 0:
		model.free()
		return
	var size := Vector3(0.05, 0.05, 0.05)
	var s = slabs[h["k"]]
	var r: Rect2 = h["r"]
	size = size.max((s.t as Vector3).abs() * r.size.x + Vector3(0, r.size.y, 0) + (s.n as Vector3).abs() * 0.06)
	var body := RigidBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 1 | 16
	body.mass = clampf(size.x * size.y * size.z * 160.0, 0.6, 40.0)
	body.angular_damp = 0.5
	Art.shape_box(body, Vector3.ZERO, size * 0.94)
	for l in h["labels"]:
		if is_instance_valid(l):
			var c := Letters.loose(l)
			model.add_child(c)
			c.transform = (h["e"]["xf"] as Transform3D).affine_inverse() * (l as Label3D).global_transform
	body.add_child(model)
	get_parent().add_child(body)
	body.global_position = h["at"]
	body.linear_velocity = vel * rng.randf_range(0.25, 0.65) + Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.8, 2.6), rng.randf_range(-1.2, 1.2))
	body.angular_velocity = Vector3(rng.randf_range(-5, 5), rng.randf_range(-5, 5), rng.randf_range(-5, 5))
	Art.smooth(body)
	Fx._track(body, 18.0)
