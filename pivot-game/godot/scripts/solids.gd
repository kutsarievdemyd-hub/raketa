## Everything solid in the town that's neither a building nor the ground, nor a thing smash.gd knows
## by name: posts, bollards, containers, hoardings, railings, silos, chimneys. Once the town
## stands, find() looks at every fixed body and works out what it's drawn with (wherever the town's
## passes put that afterwards), what it's made of, how heavy it is and how it gives way, so that
## there's nothing a vehicle just stops dead against for no reason anybody can see.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const CELL := 6.0
const LONG := 4.4         # walls and railings longer than this come in lengths, each on its own
const LENGTH := 2.6
const TOO_BIG := 15.0     # quays, sea walls and embankments stay where they are
const GONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)


## [{"node" (the body), "xf" (where it is, in `root`), "box" (its own space), "bits", "spec", "made"}...]
## `owned`: bodies somebody already looks after. `indoors`: is there a building at this (x, z)?
static func find(root: Node3D, owned: Dictionary, indoors: Callable) -> Array:
	var bodies: Array = []
	for ch in root.get_children():
		_bodies(ch, Transform3D.IDENTITY, bodies, owned)
	var todo: Array = []
	var cells := {}
	var decks := {}
	for e in bodies:
		var box := _box(e[0])
		if box.size == Vector3.ZERO:
			continue
		var wb: AABB = e[1] * box
		if wb.position.y > 0.9:
			decks[e[0]] = true      # (what's up on posts comes down with them)
		if (wb.end.y < 0.34 or box.size.y < 0.24 or wb.size.y < 0.24) and not e[0].has_meta("spec") or wb.position.y > 5.0:
			continue      # (floors, kerbs, doorsteps; what nothing can reach)
		var across := maxf(box.size.x, box.size.z)
		var thin := minf(box.size.x, box.size.z)
		if across > TOO_BIG and thin > 1.0 or across > 24.0:
			continue
		if box.size.y < 1.45 and thin > 3.4 and across > 4.4:
			continue      # (something to stand on: a stage, a deck, a platform)
		decks.erase(e[0])
		todo.append([e[0], e[1], box, wb])
		for cx in range(floori((wb.position.x - 0.5) / CELL), floori((wb.end.x + 0.5) / CELL) + 1):
			for cz in range(floori((wb.position.z - 0.5) / CELL), floori((wb.end.z + 0.5) / CELL) + 1):
				cells[Vector2i(cx, cz)] = []
	for ch in root.get_children():
		_things(ch, Transform3D.IDENTITY, cells, decks)
	var out: Array = []
	for e in todo:
		_one(root, e, cells, out)
	_held(cells, out, indoors, decks)
	return out


## Says that everything `root` got since it had `from` children is what `body` looks like: a tower
## whose parts are drawn wider than what's solid of it, a crane.
static func drawn(body: Node3D, root: Node3D, from: int) -> void:
	var all: Array = []
	for i in range(from, root.get_child_count()):
		var n := root.get_child(i)
		if n != body and n is Node3D:
			all.append(n)
	body.set_meta("drawn", all)


static func _meshes(n: Node3D, up: Transform3D, out: Array) -> void:
	var xf := up * n.transform
	if n is MeshInstance3D and n.visible and (n as MeshInstance3D).mesh != null or n is Label3D or n is Light3D:
		out.append([n, xf])
	for ch in n.get_children():
		if ch is Node3D:
			_meshes(ch, xf, out)


static func _bodies(n: Node, up: Transform3D, out: Array, owned: Dictionary) -> void:
	if not n is Node3D or n.get_script() != null or not n.get_groups().is_empty():
		return
	var cls := n.get_class()
	if cls == "StaticBody3D":
		if (n as StaticBody3D).collision_layer & 1 and not owned.has(n) and not n.has_meta("building") and not n.has_meta("fixed"):
			out.append([n, up * (n as Node3D).transform])
	elif cls == "Node3D" and n.get_child_count() > 0:
		var xf := up * (n as Node3D).transform
		for ch in n.get_children():
			_bodies(ch, xf, out, owned)


## What's drawn near the bodies that count: [node, where, its box in the world].
static func _things(n: Node, up: Transform3D, cells: Dictionary, decks: Dictionary) -> void:
	if not n is Node3D or n.get_script() != null or not n.get_groups().is_empty() or n.has_meta("smash"):
		return
	var xf := up * (n as Node3D).transform
	if n is MeshInstance3D or n is Label3D:
		if not (n as Node3D).visible:
			return
		var ab := AABB(xf.origin, Vector3.ZERO)
		if n is MeshInstance3D:
			if (n as MeshInstance3D).mesh == null:
				return
			ab = xf * (n as MeshInstance3D).mesh.get_aabb()
		var x0 := floori(ab.position.x / CELL)
		var x1 := floori(ab.end.x / CELL)
		var z0 := floori(ab.position.z / CELL)
		var z1 := floori(ab.end.z / CELL)
		if (x1 - x0) * (z1 - z0) > 60:
			return
		var t: Array = []
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				var q := Vector2i(cx, cz)
				if cells.has(q):
					if t.is_empty():
						t = [n, xf, ab]
					(cells[q] as Array).append(t)
		return
	if n.get_class() == "Node3D" or decks.has(n):
		for ch in n.get_children():
			_things(ch, xf, cells, decks)


## The body's own box (nothing: it's a ramp, a mound or something else you're meant to get on to).
static func _box(body: Node) -> AABB:
	var box := AABB()
	var first := true
	for cs in body.get_children():
		if not cs is CollisionShape3D:
			continue
		var sh := (cs as CollisionShape3D).shape
		var half := Vector3.ZERO
		if sh is BoxShape3D:
			half = (sh as BoxShape3D).size * 0.5
		elif sh is CylinderShape3D:
			half = Vector3((sh as CylinderShape3D).radius, (sh as CylinderShape3D).height * 0.5, (sh as CylinderShape3D).radius)
		else:
			return AABB()
		var ab: AABB = (cs as Node3D).transform * AABB(-half, half * 2.0)
		box = ab if first else box.merge(ab)
		first = false
	return box


static func _one(root: Node3D, e: Array, cells: Dictionary, out: Array) -> void:
	var body: StaticBody3D = e[0]
	var xf: Transform3D = e[1]
	var box: AABB = e[2]
	var wb: AABB = e[3]
	var own: Array = []
	if body.has_meta("drawn"):
		var all := box
		var toward := xf.affine_inverse()
		for n in body.get_meta("drawn"):
			var from := own.size()
			_meshes(n, Transform3D.IDENTITY, own)
			for k in range(from, own.size()):
				if own[k][0] is MeshInstance3D:
					all = all.merge(toward * (own[k][1] as Transform3D) * (own[k][0] as MeshInstance3D).mesh.get_aabb())
		body.remove_meta("drawn")
		_note(body, xf, all, own, out)
		var e2: Dictionary = out[out.size() - 1]
		if not body.has_meta("spec"):
			e2["spec"] = _how(box.size, e2["made"])
		e2["slim"] = box
		e2["wb"] = wb
		return
	for ch in body.get_children():
		if ch is MeshInstance3D and ch.visible and (ch as MeshInstance3D).mesh != null:
			own.append([ch, xf * (ch as Node3D).transform])
		elif ch.get_class() == "Node3D":
			_meshes(ch, xf, own)         # (something put together in code: Art.made)
	var inv := xf.affine_inverse()
	var room := box.grow(0.3)
	room.size.y += 0.7
	var more: Array = []
	var said: Array = []
	for cx in range(floori((wb.position.x - 0.5) / CELL), floori((wb.end.x + 0.5) / CELL) + 1):
		for cz in range(floori((wb.position.z - 0.5) / CELL), floori((wb.end.z + 0.5) / CELL) + 1):
			for t in cells.get(Vector2i(cx, cz), []):
				if is_instance_valid(t[0]) and wb.grow(1.0).encloses(t[2]) and room.encloses(inv * (t[2] as AABB)):
					# (lettering goes with whatever it's nearest to: _held knows, once everything's found)
					(said if t[0] is Label3D else more).append([t[0], t[1]])
	if own.is_empty() and more.is_empty():
		more = said
	if own.is_empty() and more.is_empty() and not body.has_meta("plants") and not body.has_meta("lamps"):
		return       # (nothing to see there: it's the edge of the map)
	var s := box.size
	var across := maxf(s.x, s.z)
	if across > LONG and minf(s.x, s.z) < 0.9 and s.y < 9.0 and own.size() == 1 and not body.has_meta("whole"):
		_lengths(root, body, xf, box, own[0][0], more, out)
		return
	_note(body, xf, box, own + more, out)


## A long wall or railing, made of lengths: one goes, the others stand.
static func _lengths(root: Node3D, body: StaticBody3D, xf: Transform3D, box: AABB, mi: MeshInstance3D, more: Array, out: Array) -> void:
	var by_x := box.size.x >= box.size.z
	var whole := maxf(box.size.x, box.size.z)
	var n := maxi(2, roundi(whole / LENGTH))
	var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
	var ax := xf.basis.x if by_x else xf.basis.z
	var mid := xf * box.get_center()
	var made: Array = []
	for k in n:
		var size := box.size
		size[0 if by_x else 2] = whole / n
		var at := mid + ax * whole * ((k + 0.5) / n - 0.5)
		var sb := Art.solid(root, at, size, m, xf.basis, true, 0.0)
		var part := sb.get_child(1) as MeshInstance3D
		part.cast_shadow = mi.cast_shadow
		for key in body.get_meta_list():
			sb.set_meta(key, body.get_meta(key))
		made.append([sb, Transform3D(xf.basis, at), AABB(-size * 0.5, size), [[part, Transform3D(xf.basis, at)]]])
	for t in more:
		# (what's on it goes with the length it's on)
		var u := ((t[1] as Transform3D).origin - mid).dot(ax) / whole + 0.5
		made[clampi(int(u * n), 0, n - 1)][3].append(t)
	for p in made:
		_note(p[0], p[1], p[2], p[3], out)
	body.collision_layer = 0
	body.queue_free()


static func _note(body: StaticBody3D, xf: Transform3D, box: AABB, drawn: Array, out: Array) -> void:
	var bits: Array = []
	for t in drawn:
		var n: Node3D = t[0]
		var bit: Dictionary
		if n.has_meta("bit"):
			bit = n.get_meta("bit")       # (a building's too: whoever hides it first)
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			bit = {"mesh": mi.mesh, "xf": t[1], "m": mi.material_override, "node": mi}
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				bit["shade"] = true
			mi.set_meta("bit", bit)
		else:
			bit = {"xf": t[1], "node": n, "shade": true}     # (lettering: it goes, nothing's left of it)
		bits.append(bit)
	# (what glows on it goes out: [its MultiMesh, which one, where]; with a material that's all there is of it)
	for t in body.get_meta("lamps") if body != null and body.has_meta("lamps") else []:
		if t.size() > 3:
			bits.append({"mm": t[0], "i": t[1], "x": t[2], "xf": xf, "m": t[3]})
		else:
			bits.append({"mm": t[0], "i": t[1], "x": t[2], "xf": xf, "shade": true})
	# (whoever put it there may know better what it's made of, how it goes, and what grows on it)
	var made: String = body.get_meta("made") if body != null and body.has_meta("made") else _made_of(bits)
	var e := {"node": body, "xf": xf, "box": box, "bits": bits, "made": made, "spec": body.get_meta("spec") if body != null and body.has_meta("spec") else _how(box.size, made)}
	for key in ["plants", "tone"]:
		if body != null and body.has_meta(key):
			e[key] = body.get_meta(key)
	out.append(e)


## What rests on the solids that were found, and what rests on that: boards, canopies, floors. Each
## is a thing of its own that knows what holds it up ("hold"), and comes down when half of that's gone.
static func _held(cells: Dictionary, out: Array, indoors: Callable, decks: Dictionary) -> void:
	var at := {}              # cell -> what's in it (indices into out)
	for i in out.size():
		_file(at, i, out[i])
	var seen := {}
	var list: Array = []
	var signs: Array = []
	for q in cells:
		for t in cells[q]:
			var n = t[0]
			if not is_instance_valid(n) or n.has_meta("bit") or n.has_meta("keep") or seen.has(n):
				continue
			seen[n] = true
			var ab: AABB = t[2]
			if n is Label3D:
				signs.append(t)
			elif ab.position.y > 0.6 and ab.get_longest_axis_size() < 40.0 and ab.get_longest_axis_size() > 0.25 \
					and not indoors.call(Vector2(ab.get_center().x, ab.get_center().z)):
				list.append(t)
	list.sort_custom(func(a, b): return (a[2] as AABB).position.y < (b[2] as AABB).position.y)
	# from the ground up: whatever touches something that stands, rests on it
	for turn in 3:
		var later: Array = []
		for t in list:
			var ab: AABB = t[2]
			var on := _touching(at, out, ab)
			if on.is_empty():
				later.append(t)
				continue
			var i := out.size()
			var up: Node = (t[0] as Node).get_parent()
			_note(up if decks.has(up) else null, t[1], (t[0] as MeshInstance3D).mesh.get_aabb(), [[t[0], t[1]]], out)
			var e: Dictionary = out[i]
			e["wb"] = ab
			e["spec"] = _how_held(ab.size, e["made"])
			e["walls"] = 0
			_file(at, i, e)
		if later.size() == list.size():
			break
		list = later
	# who holds whom: what's lower down than you, or, if nothing is, what you hang from
	for i in out.size():
		var e: Dictionary = out[i]
		if not e.has("walls") and (e["wb"] as AABB).position.y > 0.6:
			e["walls"] = 0        # (solid itself, but it doesn't stand on the ground)
		if not e.has("walls"):
			continue
		var ab: AABB = e["wb"]
		var low: Array = []
		var high: Array = []
		var level: Array = []
		for j in _touching(at, out, ab):
			if j == i:
				continue
			var o: AABB = out[j]["wb"]
			if o.position.y < ab.position.y - 0.05:
				low.append(j)
			elif o.end.y > ab.end.y:
				high.append(j)
			else:
				level.append(j)
		e["hold"] = low if not low.is_empty() else high if not high.is_empty() else level
		for c in [ab.position, ab.end, Vector3(ab.position.x, 0, ab.end.z), Vector3(ab.end.x, 0, ab.position.z)]:
			if indoors.call(Vector2(c.x, c.z)):
				e["walls"] = 1
		for j in e["hold"]:
			if not out[j].has("holds"):
				out[j]["holds"] = []
			out[j]["holds"].append(i)
	for t in signs:
		var p: Vector3 = (t[2] as AABB).position
		var best := -1
		var near := INF
		for j in _touching(at, out, AABB(p - Vector3(0.3, 0.8, 0.3), Vector3(0.6, 1.1, 0.6))):
			var w: AABB = out[j]["wb"]
			var d := p.distance_to(p.clamp(w.position, w.end)) + w.size.length() * 0.0005     # (two just as near: the smaller one)
			if d < near:
				near = d
				best = j
		if best >= 0:
			var bit := {"xf": t[1], "node": t[0], "shade": true}
			(t[0] as Node).set_meta("bit", bit)
			out[best]["bits"].append(bit)


static func _file(at: Dictionary, i: int, e: Dictionary) -> void:
	if not e.has("wb"):
		e["wb"] = (e["xf"] as Transform3D) * (e["box"] as AABB)
	var ab: AABB = e["wb"]
	for cx in range(floori((ab.position.x - 0.1) / CELL), floori((ab.end.x + 0.1) / CELL) + 1):
		for cz in range(floori((ab.position.z - 0.1) / CELL), floori((ab.end.z + 0.1) / CELL) + 1):
			var q := Vector2i(cx, cz)
			if not at.has(q):
				at[q] = []
			at[q].append(i)


static func _touching(at: Dictionary, out: Array, ab: AABB) -> Array:
	var big := ab.grow(0.07)
	var got: Array = []
	for cx in range(floori(big.position.x / CELL), floori(big.end.x / CELL) + 1):
		for cz in range(floori(big.position.z / CELL), floori(big.end.z / CELL) + 1):
			for j in at.get(Vector2i(cx, cz), []):
				if big.intersects(out[j]["wb"]) and not got.has(j):
					got.append(j)
	return got


## How something up there comes down: small things whole, big ones in pieces.
## (Not everything at once: past a certain number it just goes up in dust.)
static var _spent: Array = []

static func busy(n: int) -> bool:
	var now := Time.get_ticks_msec()
	while not _spent.is_empty() and now - int(_spent[0][0]) > 4000:
		_spent.pop_front()
	var sum := 0
	for s in _spent:
		sum += int(s[1])
	if sum > 70:
		return true
	_spent.append([now, n])
	return false


static func _how_held(s: Vector3, made: String) -> Array:
	var heavy: float = {"stone": 1600.0, "metal": 900.0, "wood": 500.0, "glass": 900.0, "leaf": 90.0}[made]
	var mass := clampf(s.x * s.y * s.z * heavy * 0.4, 4.0, 3000.0)
	if s[s.max_axis_index()] < 4.2:
		return ["fall", 2.0, mass]
	return ["burst", 3.0, mass, Vector3i(clampi(ceili(s.x / 2.8), 1, 5), clampi(ceili(s.y / 2.8), 1, 3), clampi(ceili(s.z / 2.8), 1, 4))]


## Has thing `e` lost too much of what holds it up? (`standing`: is this one still there?)
static func hangs(e: Dictionary, items: Array, base: int) -> bool:
	if not e.has("hold") or (e["hold"] as Array).is_empty():
		return true
	var up: int = e["walls"]
	for j in e["hold"]:
		up += 0 if items[base + j]["broken"] else 1
	return up * 2 > (e["hold"] as Array).size() + int(e["walls"])


static func _made_of(bits: Array) -> String:
	var said := ""
	var most := 0.0
	for bit in bits:
		if bit.has("shade") or bit.get("mesh") == null:
			continue
		var m: Material = bit["m"] if bit["m"] != null else (bit["mesh"] as Mesh).surface_get_material(0)
		var size: float = ((bit["mesh"] as Mesh).get_aabb().size * (bit["xf"] as Transform3D).basis.get_scale()).length()
		if size <= most:
			continue
		most = size
		said = "stone"
		match String(m.get_meta("tex", "")) if m != null else "":
			"wood", "siding":
				said = "wood"
			"metal":
				said = "metal"
			"":
				var b := m as BaseMaterial3D
				if b != null and b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					said = "glass"
				elif b != null and (b.metallic > 0.2 or b.vertex_color_use_as_albedo):
					said = "metal"
	return said if said != "" else "metal"


## [how it gives way, from what speed (m/s), its mass (kg), pieces].
static func _how(s: Vector3, made: String) -> Array:
	var thin := minf(s.x, s.z)
	var across := maxf(s.x, s.z)
	var vol := s.x * s.y * s.z
	if made == "leaf":
		return ["leaf", 1.6, clampf(vol * 110.0, 25.0, 170.0)]
	var heavy: float = {"stone": 2000.0, "metal": 2600.0, "wood": 650.0, "glass": 1500.0}[made]
	if s.y > 8.5 and across < 7.0 and across > 0.3:
		return ["tower", 6.5 if thin < 1.3 else 8.5, clampf(vol * 260.0, 400.0, 9000.0), Vector3i(1, clampi(roundi(s.y / 3.4), 3, 9), 1)]
	if s.y > 1.3 and across < 0.75:
		return ["fall", lerpf(1.8, 6.0, clampf((thin - 0.05) / 0.4, 0.0, 1.0)), clampf(vol * heavy * 0.35, 6.0, 700.0)]
	if thin < 0.75 and across > 1.1:
		var cells := Vector3i(1, clampi(roundi(s.y / 0.85), 1, 3), 1)
		cells[0 if s.x >= s.z else 2] = clampi(roundi(across / 0.8), 2, 4)
		return ["burst", lerpf(2.0, 5.5, clampf(thin / 0.6, 0.0, 1.0)), clampf(vol * heavy * 0.5, 10.0, 1800.0), cells]
	if vol < 0.7:
		return ["shove", lerpf(1.8, 5.0, clampf(vol / 0.4, 0.0, 1.0)) if made != "stone" else 4.0, clampf(vol * heavy * 0.6, 5.0, 500.0)]
	if made == "stone":
		return ["burst", 6.0, clampf(vol * 900.0, 300.0, 6000.0), Vector3i(clampi(roundi(s.x / 1.1), 1, 3), clampi(roundi(s.y / 1.1), 1, 3), clampi(roundi(s.z / 1.1), 1, 3))]
	return ["shove", clampf(2.0 + vol * 0.06, 2.5, 6.0), clampf(vol * 70.0, 60.0, 4500.0)]


# ------------------------------------------------------------------ out of the street with it

## Takes a piece out of whatever it ended up in when the town was baked, or puts it back.
static func show_bit(bit: Dictionary, on: bool) -> void:
	if bit.has("rid"):
		var n: int = bit["n"]
		var step := 4 if bit["wide"] else 2
		var bytes := PackedByteArray()
		if not on:
			bytes.resize(n * step)
		else:
			var part := (bit["ix"] as PackedInt32Array).slice(bit["from"], int(bit["from"]) + n)
			if bit["wide"]:
				bytes = part.to_byte_array()
			else:
				bytes.resize(n * 2)
				for k in n:
					bytes.encode_u16(k * 2, part[k])
		RenderingServer.mesh_surface_update_index_region(bit["rid"], 0, int(bit["from"]) * step, bytes)
	if bit.has("mm"):
		(bit["mm"] as MultiMesh).set_instance_transform(bit["i"], bit["x"] if on else GONE)
	elif bit.has("arch"):
		bit["arch"].show_part(bit["part"], on)      # (arch.gd)
	elif bit.has("node") and is_instance_valid(bit["node"]):
		(bit["node"] as Node3D).visible = on
	# (its other surfaces, its shadow, how it looks from afar: tiles.gd)
	for twin: Dictionary in bit.get("more", []):
		if not twin.has("lost"):
			show_bit(twin, on)


## Takes solid `e` out of whatever it ended up in when the town was baked.
static func hide(e: Dictionary) -> void:
	for bit in e["bits"]:
		if bit.has("lost"):
			continue
		bit["lost"] = true
		show_bit(bit, false)


## What it looks like, as a model in the space of its body.
static func copy(e: Dictionary) -> Node3D:
	var out := Node3D.new()
	var inv := (e["xf"] as Transform3D).affine_inverse()
	for bit in e["bits"]:
		if bit.has("lost"):
			continue
		if bit.has("node") and is_instance_valid(bit["node"]) and bit["node"] is Label3D:
			var l: Label3D = load("res://scripts/letters.gd").loose(bit["node"])
			l.transform = inv * (bit["xf"] as Transform3D)
			out.add_child(l)
			continue
		if bit.has("shade") or bit.has("row"):
			continue
		var m := MeshInstance3D.new()
		m.mesh = bit.get("mesh")
		m.material_override = bit["m"]
		if bit.has("mm"):
			m.mesh = (bit["mm"] as MultiMesh).mesh          # (a lamp on it: that's all it knows)
		elif bit.has("node") and is_instance_valid(bit["node"]):
			var src := bit["node"] as MeshInstance3D
			m.mesh = src.mesh
			for s in src.get_surface_override_material_count():
				m.set_surface_override_material(s, src.get_surface_override_material(s))
		m.transform = inv * (bit["xf"] as Transform3D)
		out.add_child(m)
	return out


# ------------------------------------------------------------------ the ways it goes

## A post: knocked out from under itself, so its top comes back over whoever did it.
static func fall(parent: Node, e: Dictionary, model: Node3D, xf: Transform3D, vel: Vector3) -> RigidBody3D:
	var box: AABB = e["box"]
	var h := box.size.y
	var b := RigidBody3D.new()
	b.name = "Fallen_solid"
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 16
	b.mass = e["spec"][2]
	b.angular_damp = 0.8
	b.linear_damp = 0.1
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.15
	b.physics_material_override = pm
	if e.has("hull"):
		var cs := CollisionShape3D.new()
		cs.shape = ConvexPolygonShape3D.new()
		(cs.shape as ConvexPolygonShape3D).points = Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3.ZERO) * (e["hull"] as PackedVector3Array)
		b.add_child(cs)
	else:
		Art.shape_box(b, box.get_center(), (box.size * 0.96).max(Vector3.ONE * 0.06))
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = box.get_center()
	b.add_child(model)
	parent.add_child(b)
	b.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, 0.05, 0))
	var push := Vector3(vel.x, 0, vel.z)
	var speed := push.length()
	push = push / speed if speed > 0.1 else Vector3.FORWARD
	var over := randf_range(-1.0, 0.35)       # (mostly feet first)
	b.linear_velocity = push * speed * randf_range(0.45, 0.7) + Vector3.UP * randf_range(0.8, 1.6 + speed * 0.12)
	b.angular_velocity = Vector3.UP.cross(push).normalized() * over * clampf(speed * 1.6 / maxf(h, 1.0), 0.8, 5.0) + Vector3(0, randf_range(-1.5, 1.5), 0)
	Art.smooth(b)
	return b


## A chimney, a silo, a mast: it comes down in lengths, still in line as they start to go.
static func tower(world: Node, parent: Node, e: Dictionary, model: Node3D, xf: Transform3D, vel: Vector3) -> void:
	var box: AABB = e["box"]
	var spec: Array = e["spec"]
	parent.add_child(model)
	model.global_transform = xf
	var xo := Transform3D(xf.basis.orthonormalized(), xf.origin)
	var bits := Fx.fracture(parent, model, xo, box, spec[3], Vector3.ZERO, 0.0, 40.0)
	model.queue_free()
	if e.has("slim"):
		# (what's drawn is wider than what's solid of it, at the top: a crane's arm, a lookout)
		var slim: AABB = e["slim"]
		for b in bits:
			var cs := b.get_child(0) as CollisionShape3D
			var at: Vector3 = xo.affine_inverse() * (b as Node3D).global_position
			var sh := cs.shape as BoxShape3D
			if at.y + sh.size.y * 0.5 < slim.end.y - 1.0:
				cs.position = Vector3(slim.get_center().x - at.x, 0.0, slim.get_center().z - at.z)
				sh.size = Vector3(slim.size.x * 0.8, sh.size.y, slim.size.z * 0.8)
				(b as RigidBody3D).center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
				(b as RigidBody3D).center_of_mass = cs.position
	var push := Vector3(vel.x, 0, vel.z)
	var speed := push.length()
	push = push / speed if speed > 0.1 else Vector3.FORWARD
	var axis := Vector3.UP.cross(push).normalized()
	var w := clampf(speed * 0.022, 0.1, 0.32) * (1.0 if randf() < 0.75 else -1.0)
	var foot := xo * Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for b in bits:
		b.collision_layer = 16
		b.collision_mask = 1 | 2 | 16
		b.mass = float(spec[2]) / bits.size()
		b.angular_damp = 0.2
		var y: float = b.global_position.y - foot.y
		b.linear_velocity = push * w * y + (push * speed * 0.5 if y < box.size.y / bits.size() else Vector3.ZERO)
		b.angular_velocity = axis * w * 1.6 + Vector3(randf_range(-0.1, 0.1), randf_range(-0.2, 0.2), randf_range(-0.1, 0.1))
		b.contact_monitor = true
		b.max_contacts_reported = 2
		b.body_entered.connect(_landed.bind(b, world))


## A length of it comes down: on a building, that's another hole; on anything, it's a noise.
static func _landed(on: Node, b: RigidBody3D, world: Node) -> void:
	if not is_instance_valid(b) or b.has_meta("down") or on is RigidBody3D and on.has_meta("piece"):
		return
	var v := b.linear_velocity.length()
	if v < 3.0:
		return
	b.set_meta("down", true)
	var at := b.global_position
	Fx.dust(b.get_parent(), at, 2.4, Color(0.8, 0.77, 0.7))
	if world == null:
		return
	world.sfx.play_at("crash", at, 8.0, randf_range(0.5, 0.65))
	if on.has_meta("building") and world.multiplayer.is_server() and world.get("shells") != null:
		world.shells.blast(at, 2.6, 5.0, int(on.get_meta("building")))
