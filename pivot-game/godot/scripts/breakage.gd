## Holes the truck knocks through walls. The wall around the hit disappears (every wall
## material can discard a hole: shaders/holes.gdshaderinc), the building's collider gets a
## notch, and behind it is whoever lives there's room (or a shop), with rubble, dust and a
## lot of noise. The host decides where a hole goes; every peer builds the same hole from
## that one event, so the walls (and what players can walk into) match everywhere.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Interiors = preload("res://scripts/interiors.gd")

const MIN_SPEED_HOUSE := 6.0   # m/s: a house's wall gives way from ~22 km/h
const MIN_SPEED_CITY := 7.5    # brick and concrete need ~27 km/h
const Y := 1.35                # hole centre height: the truck's grille
const ROOM_H := 3.2            # the hole never goes above this (and the room's ceiling is here)
const MAX_RUBBLE := 110

static var holes: Array = []   # {"b": building index, "c": centre on the face, "n": outward normal, "r", "d", "node"}
static var _rubble: Array = []
static var _next := 0          # when every hole slot is used, the oldest one gets "repaired"


static func reset() -> void:
	holes.clear()
	_rubble.clear()
	_next = 0
	Art.clear_holes()


## Host: the truck hit building `bi` at `point`, going along `dir` at `speed`.
## Returns the hole to make: [slot, building, centre, normal, radius, depth], or [] if the
## wall holds (too slow, a scrape along it, too narrow).
static func plan(buildings: Array, bi: int, point: Vector3, dir: Vector3, speed: float) -> Array:
	if bi < 0 or bi >= buildings.size():
		return []
	var b: Dictionary = buildings[bi]
	var house: bool = b["kind"] == "house"
	if speed < (MIN_SPEED_HOUSE if house else MIN_SPEED_CITY):
		return []
	var r: Rect2 = b["rect"]
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	# already inside one of this building's holes: that hole gets bigger and deeper
	for i in holes.size():
		var h: Dictionary = holes[i]
		if h["b"] != bi:
			continue
		var n0: Vector3 = h["n"]
		var t0 := Vector3(-n0.z, 0, n0.x)
		var rel: Vector3 = point - h["c"]
		if absf(rel.dot(t0)) < float(h["r"]) * 1.5 and rel.dot(n0) < 0.8 and rel.dot(n0) > -float(h["d"]) - 1.0:
			if flat.dot(n0) > -0.2:
				return []
			var depth_max0: float = (r.size.x if n0.x != 0.0 else r.size.y) - 1.2
			# wider, but not past what its room can cover (see _room_width)
			var r_max := maxf(float(h["r"]), (_to_corner(b, h["c"], n0) - 0.45) / 1.3)
			var deeper := float(b["depth"]) if b.has("depth") else minf(depth_max0, float(h["d"]) + 2.4)
			return [i, bi, h["c"], n0, minf(minf(2.2, r_max), float(h["r"]) + 0.2), deeper]
	# the face it came through: the one nearest to the hit
	var faces := [
		[absf(point.x - r.position.x), Vector3(-1, 0, 0)],
		[absf(point.x - r.end.x), Vector3(1, 0, 0)],
		[absf(point.z - r.position.y), Vector3(0, 0, -1)],
		[absf(point.z - r.end.y), Vector3(0, 0, 1)],
	]
	faces.sort_custom(func(a, c): return a[0] < c[0])
	if faces[0][0] > 1.2:
		return []
	var n: Vector3 = faces[0][1]
	if flat.dot(n) > -0.35:
		return []  # a scrape along the wall, not into it
	var radius := clampf(1.4 + (speed - 7.0) * 0.1, 1.4, 2.05)
	var face_len: float = r.size.y if n.x != 0.0 else r.size.x
	var margin := radius * 1.3 + 0.45
	if face_len < 2.0 * margin:
		radius = (face_len * 0.5 - 0.45) / 1.3
		margin = radius * 1.3 + 0.45
		if radius < 1.3:
			return []
	var c := point
	if n.x != 0.0:
		c.x = r.position.x if n.x < 0.0 else r.end.x
		c.z = clampf(point.z, r.position.y + margin, r.end.y - margin)
	else:
		c.z = r.position.y if n.z < 0.0 else r.end.y
		c.x = clampf(point.x, r.position.x + margin, r.end.x - margin)
	c.y = Y
	var depth_max: float = (r.size.x if n.x != 0.0 else r.size.y) - 1.2
	# (behind the walk-up's front there's a real lobby: only the wall itself goes, see level.gd)
	var depth := float(b["depth"]) if b.has("depth") else minf(3.4 + (speed - 7.0) * 0.18, depth_max)
	var slot := holes.size()
	if slot >= Art.MAX_HOLES:
		slot = _next % Art.MAX_HOLES
	return [slot, bi, c, n, radius, depth]


## Every peer: make the hole the host planned. `dir`/`speed`: how the truck came in (for the
## rubble), `seed`: so everyone gets the same room.
static func apply(world: Node, buildings: Array, a: Array, dir: Vector3, speed: float, seed: int) -> void:
	var slot: int = a[0]
	var bi: int = a[1]
	if bi < 0 or bi >= buildings.size() or slot < 0 or slot > holes.size() or slot >= Art.MAX_HOLES:
		return
	var parent: Node3D = world.level_root
	var b: Dictionary = buildings[bi]
	var h := {"b": bi, "c": a[2], "n": a[3], "r": float(a[4]), "d": float(a[5]), "node": null}
	# it hid what was behind it (City._occluders): now there's a room to see in there
	var occ = b.get("occ")
	if occ != null:
		if is_instance_valid(occ):
			(occ as Node).queue_free()
		b.erase("occ")
	var grown := false
	var old_b := -1
	if slot < holes.size():
		var old: Dictionary = holes[slot]
		grown = old["b"] == bi and (old["c"] as Vector3).is_equal_approx(h["c"])
		old_b = old["b"]
		if is_instance_valid(old["node"]):
			old["node"].queue_free()
		holes[slot] = h
	else:
		holes.append(h)
	if not grown:
		_next += 1
	Art.set_holes(holes.map(func(x: Dictionary) -> Array: return [x["c"], x["n"], x["r"], x["d"]]))
	_carve(buildings, bi)
	if old_b >= 0 and old_b != bi:
		_carve(buildings, old_b)
	h["node"] = _room(parent, b, h, seed)
	_burst(world, parent, b, h, dir, speed, seed, grown)


# ------------------------------------------------------------------ collision

## The building's collider is its box minus a notch per hole (a narrow one through the wall,
## the size of the hole, and the whole room behind it).
static func _carve(buildings: Array, bi: int) -> void:
	var b: Dictionary = buildings[bi]
	var body: StaticBody3D = b["body"]
	if not is_instance_valid(body):
		return
	var lo: Vector3 = b["lo"]
	var hi: Vector3 = b["hi"]
	var boxes: Array = (b["boxes"] as Array).duplicate() if b.has("boxes") else [AABB(lo, hi - lo)]
	for h in holes:
		if h["b"] != bi:
			continue
		for notch in _notches(b, h):
			var next: Array = []
			for bx in boxes:
				next.append_array(_subtract(bx, notch))
			boxes = next
	for ch in body.get_children():
		if ch is CollisionShape3D:
			ch.free()
	var org := body.global_position
	for bx in boxes:
		var s: Vector3 = (bx as AABB).size
		if s.x < 0.03 or s.y < 0.03 or s.z < 0.03:
			continue
		Art.shape_box(body, (bx as AABB).get_center() - org, s)


static func _room_width(b: Dictionary, h: Dictionary) -> float:
	return minf(float(h["r"]) * 2.7 + 0.6, (_to_corner(b, h["c"], h["n"]) - 0.35) * 2.0)


## From a hole's centre to the nearer end of its face. The room behind it keeps 0.35 m off
## the building's sides (its own wall, and the plinth round the building's foot).
static func _to_corner(b: Dictionary, c: Vector3, n: Vector3) -> float:
	var r: Rect2 = b["rect"]
	if n.x != 0.0:
		return minf(c.z - r.position.y, r.end.y - c.z)
	return minf(c.x - r.position.x, r.end.x - c.x)


static func _notches(b: Dictionary, h: Dictionary) -> Array:
	var c: Vector3 = h["c"]
	var n: Vector3 = h["n"]
	var r: float = h["r"]
	var d: float = h["d"]
	var t := Vector3(-n.z, 0, n.x)
	var half_w := r * 0.92
	var top := minf(ROOM_H - 0.05, Y + r / 1.2 * 0.95)
	var wall := _box_between(c + n * 0.7 - t * half_w, c - n * 0.45 + t * half_w, -1.0, top)
	if b.has("open"):
		return [wall]
	var rw := _room_width(b, h) * 0.5 - 0.1
	var room := _box_between(c - n * 0.4 - t * rw, c - n * d + t * rw, -1.0, ROOM_H - 0.05)
	return [wall, room]


static func _box_between(p0: Vector3, p1: Vector3, y0: float, y1: float) -> AABB:
	var lo := Vector3(minf(p0.x, p1.x), y0, minf(p0.z, p1.z))
	var hi := Vector3(maxf(p0.x, p1.x), y1, maxf(p0.z, p1.z))
	return AABB(lo, hi - lo)


## Box `a` minus box `n`: up to six boxes.
static func _subtract(a: AABB, n: AABB) -> Array:
	var i := a.intersection(n)
	if i.size.x <= 0.001 or i.size.y <= 0.001 or i.size.z <= 0.001:
		return [a]
	var out: Array = []
	var lo := a.position
	var hi := a.end
	var il := i.position
	var ih := i.end
	if il.x > lo.x:
		out.append(AABB(lo, Vector3(il.x - lo.x, hi.y - lo.y, hi.z - lo.z)))
	if ih.x < hi.x:
		out.append(AABB(Vector3(ih.x, lo.y, lo.z), Vector3(hi.x - ih.x, hi.y - lo.y, hi.z - lo.z)))
	if il.y > lo.y:
		out.append(AABB(Vector3(il.x, lo.y, lo.z), Vector3(ih.x - il.x, il.y - lo.y, hi.z - lo.z)))
	if ih.y < hi.y:
		out.append(AABB(Vector3(il.x, ih.y, lo.z), Vector3(ih.x - il.x, hi.y - ih.y, hi.z - lo.z)))
	if il.z > lo.z:
		out.append(AABB(Vector3(il.x, il.y, lo.z), Vector3(ih.x - il.x, ih.y - il.y, il.z - lo.z)))
	if ih.z < hi.z:
		out.append(AABB(Vector3(il.x, il.y, ih.z), Vector3(ih.x - il.x, ih.y - il.y, hi.z - ih.z)))
	return out


# ------------------------------------------------------------------ what's behind the wall

## The room behind the hole, in its own frame: x across, y up, +z out of the wall (the face
## is at z = 0 and the room goes back to z = -depth). What's in it is up to interiors.gd: a
## shop is what its sign says, an office has desks, a warehouse racks...
static func _room(parent: Node3D, b: Dictionary, h: Dictionary, seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c: Vector3 = h["c"]
	var n: Vector3 = h["n"]
	var r: float = h["r"]
	var d: float = h["d"]
	var t := Vector3(-n.z, 0, n.x)
	var w := _room_width(b, h)
	var root := Node3D.new()
	root.name = "HoleRoom"
	parent.add_child(root)
	root.global_transform = Transform3D(Basis(-t, Vector3.UP, n), Vector3(c.x, 0.0, c.z))
	var open: bool = b.has("open")   # (there's a real room behind this wall already)
	var theme: String = b["open"] if open else Interiors.theme_for(b, rng)
	root.set_meta("theme", theme)
	# a house's walls stop at 3 m and its roof comes down to meet them: the room's ceiling
	# goes under the eaves, and is thick enough to hide them
	var house: bool = b["kind"] == "house"
	var H: float = b.get("room_h", 2.74 if house else ROOM_H)
	if open:
		_rim(root, b, r, c, H, b["inside"], rng)
		Fx_fade(root, 70.0)
		return root
	var L := Interiors.look(theme, rng)
	var paper: Material = L["wall"]
	var ceil_t: float = b.get("ceil_to", 3.04 if house else ROOM_H + 0.08) - H
	Art.mesh_box(root, Vector3(0, 0.017, -d * 0.5), Vector3(w, 0.03, d + 0.02), L["floor"])  # over any lawn
	# (walls and ceiling stop just short of the facade, or their ends would show on it)
	var mid := -d * 0.5 - 0.07
	Art.mesh_box(root, Vector3(0, H + ceil_t * 0.5, mid), Vector3(w + 0.2, ceil_t, d + 0.06), L["ceil"], Basis.IDENTITY, 0.0)
	Art.mesh_box(root, Vector3(0, H * 0.5, -d - 0.11), Vector3(w + 0.2, H + 0.1, 0.12), paper)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(root, Vector3(sx * (w * 0.5 + 0.06), H * 0.5, mid), Vector3(0.12, H + 0.1, d + 0.06), paper, Basis.IDENTITY, 0.0)
	# the inside of the front wall: same hole, same jagged edge
	Art.mesh_box(root, Vector3(0, H * 0.5, 0.03 - float(b.get("wall_t", 0.3))), Vector3(w + 0.1, H + 0.05, 0.06), Art.holed(paper))
	# skirting boards
	if L["skirt"] != null:
		var skirt := Art.flat(L["skirt"], 0.5)
		Art.mesh_box(root, Vector3(0, 0.06, -d + 0.01), Vector3(w, 0.12, 0.03), skirt)
		for sx in [-1.0, 1.0]:
			Art.mesh_box(root, Vector3(sx * (w * 0.5 - 0.01), 0.06, -d * 0.5), Vector3(0.03, 0.12, d), skirt)
	# the light, so you can see the mess
	Interiors.fixtures(root, L, w, d, H)
	_rim(root, b, r, c, H, paper, rng)
	# what's in it
	Interiors.furnish(root, theme, w, d, H, rng, b.get("shop_kind", ""))
	Fx_fade(root, 70.0)
	return root


## The edge of the hole: broken masonry all around it (in the wall's own colour, some with the
## paint or paper of the inside on it), and bricks and plaster on the floor.
static func _rim(root: Node3D, b: Dictionary, r: float, c: Vector3, H: float, inside: Material, rng: RandomNumberGenerator) -> void:
	var paper: Material = Art.solid_of(inside)
	var wall_m: Material = Art.solid_of(b["wall"])
	var seed_s := c.x * 1.3 + c.z
	var rim_n := 26
	for k in rim_n:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / rim_n
		var rho := r * _jag(a, seed_s) * rng.randf_range(0.93, 1.0)
		var u := cos(a) * rho
		var v := sin(a) * rho
		var y := Y + v / 1.2
		if y < 0.06 or y > H - 0.04:
			continue
		var sz := Vector3(rng.randf_range(0.22, 0.48), rng.randf_range(0.14, 0.3), rng.randf_range(0.18, 0.36))
		var rot := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.6, 0.6), a + rng.randf_range(-0.4, 0.4)))
		# shader u runs along t; this frame's x runs along -t
		var chunk := Art.mesh_box(root, Vector3(-u, y, rng.randf_range(-0.3, -0.02)), sz, wall_m if rng.randf() < 0.75 else paper, rot)
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# broken bricks and plaster on the floor, just inside and just outside
	for k in 10 + rng.randi() % 6:
		var p := Vector3(rng.randf_range(-r, r), 0.06, rng.randf_range(-1.6, 1.1))
		var sz := Vector3(rng.randf_range(0.15, 0.4), rng.randf_range(0.06, 0.16), rng.randf_range(0.12, 0.3))
		Art.mesh_box(root, p, sz, wall_m, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)))


static func _jag(a: float, s: float) -> float:
	return 1.0 + 0.16 * sin(a * 5.0 + s) + 0.09 * sin(a * 11.0 + s * 2.3) + 0.05 * sin(a * 23.0 + s * 1.7)


static func Fx_fade(node: Node, dist: float) -> void:
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = dist
		g.visibility_range_end_margin = 4.0


## A model's bounding box (cached per model), at its own origin.
static func model_aabb(model: String) -> AABB:
	return Interiors.model_aabb(model)


# ------------------------------------------------------------------ the bang

static func _burst(world: Node, parent: Node3D, b: Dictionary, h: Dictionary, dir: Vector3, speed: float, seed: int, grown: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 17
	var c: Vector3 = h["c"]
	var n: Vector3 = h["n"]
	var r: float = h["r"]
	var t := Vector3(-n.z, 0, n.x)
	var wall_m: Material = Art.solid_of(b["wall"])
	var dust_col := Color(0.86, 0.8, 0.72)
	var sm := wall_m as StandardMaterial3D
	if sm != null:
		dust_col = dust_col.lerp(sm.albedo_color, 0.35)
	# a cloud of dust, in and out of the hole
	Fx.dust(parent, c + n * 0.6, 3.0, dust_col)
	Fx.dust(parent, c - n * 1.2 + Vector3(0, -0.6, 0), 2.6, dust_col)
	Fx.dust(parent, c + n * 1.5 + Vector3(0, -1.0, 0), 2.2, dust_col)
	# rubble: real chunks of wall flying into the room (and some back at the truck)
	var count := 8 + int(clampf(speed - 6.0, 0.0, 8.0)) + (0 if grown else 4)
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	if flat == Vector3.ZERO:
		flat = -n
	for i in count:
		var a := rng.randf() * TAU
		var rho := sqrt(rng.randf()) * r * 0.85
		var p := c + t * cos(a) * rho + Vector3(0, sin(a) * rho / 1.2, 0) - n * rng.randf_range(0.05, 0.35)
		if p.y < 0.15:
			p.y = 0.15 + rng.randf() * 0.3
		var sz := Vector3(rng.randf_range(0.2, 0.5), rng.randf_range(0.12, 0.32), rng.randf_range(0.18, 0.42))
		var body := RigidBody3D.new()
		body.collision_layer = 16
		body.collision_mask = 1 | 8 | 16
		body.mass = sz.x * sz.y * sz.z * 1600.0
		body.angular_damp = 0.4
		var pm := PhysicsMaterial.new()
		pm.friction = 0.85
		pm.bounce = 0.12
		body.physics_material_override = pm
		Art.shape_box(body, Vector3.ZERO, sz * 0.92)
		var mesh := Art.mesh_box(body, Vector3.ZERO, sz, wall_m)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sz.x > 0.35 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visibility_range_end = 80.0
		parent.add_child(body)
		body.global_position = p
		body.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var back := rng.randf() < 0.22
		var v := (flat * speed * rng.randf_range(0.25, 0.7)) if not back else (n * rng.randf_range(1.5, 4.0))
		body.linear_velocity = v + Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(0.5, 3.2), rng.randf_range(-1.8, 1.8))
		body.angular_velocity = Vector3(rng.randf_range(-8, 8), rng.randf_range(-8, 8), rng.randf_range(-8, 8))
		Art.smooth(body)
		_rubble.append(body)
	while _rubble.size() > MAX_RUBBLE:
		var old = _rubble.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	# glass, if there was a shop window or a house window in the way
	var glassy := false
	if world.anchors.has("shops"):
		for sh in world.anchors["shops"]:
			var rel: Vector3 = (sh["pos"] as Vector3) - c
			if absf(rel.dot(n)) < 0.6 and absf(rel.dot(t)) < float(sh["w"]) * 0.5 + r and not sh.get("holed", false):
				sh["holed"] = true
				sh["broken"] = true
				glassy = true
				for bit in sh.get("bits", []):
					if is_instance_valid(bit):
						bit.queue_free()
	if glassy or b["kind"] == "house" or b.get("style", "") == "glass":
		Fx.shards(parent, c + n * 0.3, [Color("#DDF2FF"), Color("#BFE3F5"), Color("#FFFFFF")], 22, 0.08, 4.0, true)
	# whatever hung on that bit of wall comes down with it (posters, an awning, the door frame)
	for e in b.get("decor", []):
		if not is_instance_valid(e) or not (e as Node3D).is_inside_tree():
			continue
		var rel: Vector3 = (e as Node3D).global_position - c
		if absf(rel.dot(t)) < r * 1.25 + 0.2 and absf(rel.dot(n)) < 1.0:
			Fx.splinters(parent, (e as Node3D).global_position + Vector3(0, 0.4, 0), Color("#EDE6D6"), 6, 0.3, 3.0)
			(e as Node).queue_free()
	# hide house numbers and other little labels that would now float in the air
	for l in parent.find_children("*", "Label3D", true, false):
		var lp: Vector3 = (l as Label3D).global_position
		if lp.y < ROOM_H + 0.3 and lp.distance_to(c) < r * 1.5 and absf((lp - c).dot(n)) < 0.5:
			l.visible = false
	if world.sfx != null:
		world.sfx.play_at("crash", c, 8.0, 0.55)
		world.sfx.play_at("crunch", c, 6.0, 0.45)
		world.sfx.play_at("rattle", c - n * 1.5, 0.0, 0.6)
		if glassy:
			world.sfx.play_at("shatter", c, 4.0, 0.8)
	world.set("_shake", maxf(float(world.get("_shake")), 0.6))
	get_tree_of(parent).call_group("flocks", "scare_from", c)


static func get_tree_of(n: Node) -> SceneTree:
	return n.get_tree()
