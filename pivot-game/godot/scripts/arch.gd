## Puts up the big things that stay put: towers, hangars, roofs, piers, rides. Blender modelled them
## (tools/make_airport.py and the like, arch_kit.py), arch_bake.gd baked them. As long as nothing's
## missing of one it's a single mesh; the first part that goes takes it apart into its parts. Every
## part that's solid is a body and an entry in smash.gd's book of its own, and knows what it rests on.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Skins = preload("res://scripts/skins.gd")
const Smash = preload("res://scripts/smash.gd")
const Solids = preload("res://scripts/solids.gd")
const Spinner = preload("res://scripts/spinner.gd")

const DIR := "res://assets/arch/"

static var _books: Dictionary = {}
static var _shine: ShaderMaterial = null
static var _shady: ShaderMaterial = null
static var _clear: StandardMaterial3D = null
static var _night := false
static var _wakes: Array[ShaderMaterial] = []
static var _lamps: Array = []        # (the lights that are only on at night)


static func has(name: String) -> bool:
	return ResourceLoader.exists(DIR + name + ".res")


static func book(name: String) -> Resource:
	var b: Resource = _books.get(name)
	if b == null:
		b = load(DIR + name + ".res")
		_books[name] = b
	if not b.ready:
		b.ready = true
		_dress(b.whole, b.sorts)
		if b.fine != null:
			_dress(b.fine, b.fine_sorts)
		if b.shadow != null:
			b.shadow.surface_set_material(0, _dark())
		for i in b.parts.size():
			var p: Dictionary = b.parts[i]
			b.index[p["name"]] = i
			_dress(p["mesh"], p["sorts"])
	return b


## The lamps and clear panes of `b`, to go with its whole mesh (null: it's got none). They're drawn from
## further off the bigger the thing is.
static func fine(b: Resource) -> MeshInstance3D:
	if b.fine == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Fine"
	mi.mesh = b.fine
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = (260.0 + 9.0 * b.whole.get_aabb().get_longest_axis_size()) * [0.5, 0.75, 1.0, 1.3][Net.gfx]
	mi.visibility_range_end_margin = 10.0
	mi.set_meta("smash", -1)
	mi.set_meta("keep", true)
	return mi


static func _dress(m: ArrayMesh, sorts: PackedStringArray) -> void:
	for s in m.get_surface_count():
		m.surface_set_material(s, of(sorts[s]))


## What a sort of surface is made of.
static func of(sort: String) -> Material:
	match sort:
		"thin":
			return Skins.town(true)
		"lights":
			if _shine == null:
				_shine = ShaderMaterial.new()
				_shine.shader = load("res://shaders/beacon.gdshader")
				_shine.set_shader_parameter("night", 1.0 if _night else 0.0)
			return _shine
		"dark":
			return Art.flat(Color("#1B2733"), 0.06, 0.35)
		"clear":
			if _clear == null:
				_clear = StandardMaterial3D.new()
				_clear.albedo_color = Color(0.62, 0.78, 0.84, 0.2)
				_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_clear.roughness = 0.04
				_clear.metallic_specular = 0.8
				_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
			return _clear
	return Skins.town(false)


static func _dark() -> Material:
	if _shady == null:
		_shady = ShaderMaterial.new()
		_shady.shader = load("res://shaders/arch_shadow.gdshader")
	return _shady


## `m` glows at night, too (it has a "night" to set).
static func wakes(m: ShaderMaterial) -> void:
	if not _wakes.has(m):
		_wakes.append(m)
	m.set_shader_parameter("night", 1.0 if _night else 0.0)


static func set_night(on: bool) -> void:
	_night = on
	for m in _wakes:
		m.set_shader_parameter("night", 1.0 if on else 0.0)
	if _shine != null:
		_shine.set_shader_parameter("night", 1.0 if on else 0.0)
	_lamps = _lamps.filter(func(l): return is_instance_valid(l))
	for l: Light3D in _lamps:
		l.visible = on


## One that stands somewhere: whole, or in its parts.
class Stand extends RefCounted:
	var book: Resource
	var root: Node3D
	var whole: MeshInstance3D
	var fine: MeshInstance3D
	var shade: MeshInstance3D
	var parts: Array = []

	func show_part(i: int, on: bool) -> void:
		if not is_instance_valid(root):
			return
		apart()
		if is_instance_valid(parts[i]):
			(parts[i] as Node3D).visible = on

	func apart() -> void:
		if not parts.is_empty():
			return
		whole.visible = false
		if fine != null:
			fine.visible = false
		if shade != null:
			shade.visible = false
		for p in book.parts:
			var mi := MeshInstance3D.new()
			mi.mesh = p["mesh"]
			mi.position = p["at"]
			mi.visible = not p.has("turns")
			mi.set_meta("smash", -1)
			root.add_child(mi)
			parts.append(mi)


## Puts `name` up at `xf` (in the town's root). Gives {"root", "book", "stand", "spots": {name:
## [where it is, ...]}}. `how`: "far" (drawn no further than that), "fixed" (nothing of it breaks).
static func put(c: Dictionary, name: String, pos: Vector3, yaw: float = 0.0, how: Dictionary = {}) -> Dictionary:
	var b := book(name)
	var town: Node3D = c["root"]
	var root := Node3D.new()
	root.name = "Arch_" + name
	root.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	root.set_meta("keep", true)
	town.add_child(root, true)
	var st := Stand.new()
	st.book = b
	st.root = root
	st.whole = MeshInstance3D.new()
	st.whole.name = "Whole"
	st.whole.mesh = b.whole
	st.whole.set_meta("smash", -1)      # (nobody else's: not to be welded into the town, either)
	st.whole.set_meta("keep", true)
	root.add_child(st.whole)
	st.fine = fine(b)
	if st.fine != null:
		root.add_child(st.fine)
	if b.shadow != null:
		st.whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.shade = MeshInstance3D.new()
		st.shade.name = "Shadow"
		st.shade.mesh = b.shadow
		st.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		st.shade.set_meta("smash", -1)
		st.shade.set_meta("keep", true)
		root.add_child(st.shade)
	if how.has("far"):
		for g: GeometryInstance3D in root.get_children():
			g.visibility_range_end = how["far"]
			g.visibility_range_end_margin = 6.0
	var base := Smash.items.size()
	var which := {}          # part -> its number in the book of what breaks, from `base`
	for i in b.parts.size():
		var p: Dictionary = b.parts[i]
		var own: MeshInstance3D = null
		if p.has("turns"):
			own = Spinner.new()
			own.mesh = p["mesh"]
			own.axis = Vector3(p["turns"][0], p["turns"][1], p["turns"][2])
			own.rate = p["turns"][3]
			own.position = p["at"]
			own.set_meta("smash", -1)
			own.set_meta("keep", true)
			root.add_child(own)
		var body: StaticBody3D = null
		var solid := AABB()
		var hulls: Array[AABB] = []
		if not (p["boxes"] as Array).is_empty() or p.has("walk"):
			body = StaticBody3D.new()
			body.name = p["name"]
			body.position = p["at"]
			body.set_meta("fixed", true)     # (this looks after it, solids.gd needn't)
			for k in (p["boxes"] as Array).size():
				var e: Array = p["boxes"][k]
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = e[1]
				cs.shape = sh
				cs.transform = e[0]
				body.add_child(cs)
				var ab: AABB = (e[0] as Transform3D) * AABB(-(e[1] as Vector3) * 0.5, e[1])
				solid = ab if k == 0 else solid.merge(ab)
				hulls.append(ab)
			if p.has("walk"):
				var cs := CollisionShape3D.new()
				var sh := ConcavePolygonShape3D.new()
				sh.set_faces(p["walk"])
				cs.shape = sh
				body.add_child(cs)
			root.add_child(body)
		if p.has("fixed") or how.has("fixed") or (body == null and not p.has("on")):
			continue
		var xf := root.transform * Transform3D(Basis(), p["at"])
		var bit := {"mesh": p["mesh"], "xf": xf, "m": null}
		if own != null:
			bit["node"] = own
		else:
			bit["arch"] = st
			bit["part"] = i
		var box: AABB = p["box"]
		if solid.size == Vector3.ZERO:
			solid = box
		var wb: AABB = xf * solid
		var spec: Array = _spec(p["spec"], solid.size) if p.has("spec") else Solids._how(solid.size, p["made"]) if not p.has("on") else Solids._how_held(box.size, p["made"])
		if spec[0] == "shove" and _hollow(p["boxes"], solid.size):
			# (walls with a room between them, a counter all round its stall: that comes apart, it doesn't slide off in one)
			spec = ["burst", spec[1], spec[2], Vector3i(clampi(ceili(solid.size.x / 3.0), 1, 5), clampi(ceili(solid.size.y / 3.4), 1, 4), clampi(ceili(solid.size.z / 3.0), 1, 4))]
		var item := {"kind": "solid", "node": town, "xf": xf, "box": box, "slim": solid, "wb": wb, "bits": [bit], "made": p["made"], "spec": spec, "base": base,
			"cols": [body] if body != null else [], "sc": Vector3.ONE, "pos": Vector3(wb.get_center().x, wb.position.y, wb.get_center().z),
			"r": 0.0, "pts": [], "y0": wb.position.y, "y1": wb.end.y, "mm": [], "broken": false}
		if hulls.size() > 1:
			item["hulls"] = hulls
		which[p["name"]] = Smash.items.size() - base
		var idx := Smash.items.size()
		Smash.items.append(item)
		if body != null:
			body.set_meta("item", idx)
		Smash._outline(idx, xf)
	for p in b.parts:
		if not p.has("on") or not which.has(p["name"]):
			continue
		var me: int = which[p["name"]]
		var e: Dictionary = Smash.items[base + me]
		var hold: Array = []
		for n in p["on"]:
			if which.has(n):
				hold.append(which[n])
				var o: Dictionary = Smash.items[base + which[n]]
				if not o.has("holds"):
					o["holds"] = []
				o["holds"].append(me)
		e["hold"] = hold
		e["walls"] = 0
	for l in b.lights:
		_lamp(root, l)
	if not b.floor.is_empty():
		preload("res://scripts/meadow.gd").lay(pos, yaw, b.floor)
	var spots := {}
	for n in b.spots:
		var all: Array = []
		for s in b.spots[n]:
			all.append([root.transform * Vector3(s[0], s[1], s[2]), wrapf(yaw + float(s[3]), -PI, PI)])
		spots[n] = all
	return {"root": root, "book": b, "stand": st, "spots": spots}


## Is there room inside? (What's solid of it fills only little of the space it takes up.)
static func _hollow(boxes: Array, size: Vector3) -> bool:
	if boxes.size() < 2 or maxf(size.x, size.z) < 4.5:
		return false
	var sum := 0.0
	for q in boxes:
		sum += (q[1] as Vector3).x * (q[1] as Vector3).y * (q[1] as Vector3).z
	return sum < size.x * size.y * size.z * 0.34


## (a baked list knows no whole numbers)
static func _spec(s: Array, size: Vector3) -> Array:
	var out: Array = [s[0], float(s[1]), float(s[2])]
	if s.size() > 3:
		out.append(Vector3i(int(s[3][0]), int(s[3][1]), int(s[3][2])))
	elif s[0] == "burst":      # (into pieces of some 70 cm, three each way at the most)
		out.append(Vector3i((size / 0.7).round().clamp(Vector3.ONE, Vector3.ONE * 3.0)))
	return out


static func _lamp(root: Node3D, l: Dictionary) -> void:
	var lamp: Light3D
	if l.has("dir"):
		var sp := SpotLight3D.new()
		sp.spot_range = l["reach"]
		sp.spot_angle = l["angle"]
		sp.spot_angle_attenuation = 0.8
		sp.spot_attenuation = 0.9
		lamp = sp
	else:
		var om := OmniLight3D.new()
		om.omni_range = l["reach"]
		om.omni_attenuation = 1.1
		lamp = om
	lamp.light_color = Color(l["col"])
	lamp.light_energy = l["energy"]
	lamp.light_specular = 0.4
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = maxf(float(l["reach"]) * 4.0, 70.0)
	lamp.distance_fade_length = 25.0
	root.add_child(lamp)
	lamp.position = Vector3(l["at"][0], l["at"][1], l["at"][2])
	if l.has("dir"):
		var d := Vector3(l["dir"][0], l["dir"][1], l["dir"][2]).normalized()
		lamp.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.FORWARD)
	if l["night"]:
		lamp.visible = _night
		_lamps.append(lamp)
