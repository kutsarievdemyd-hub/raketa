## How a car looks. Whole, it's a mesh or two (a car from Blender is forty, and the town has
## hundreds of them) and a plain double for far away. The first real knock takes it apart into
## what it's made of, and from then on panels fold, doors and lids spring open, glass cracks and
## bits come off one by one. Everything about a kind of car is in its book (tools/car_bake.gd).
## Planes, helicopters and the train are made and break the same way: what turns on them, what
## opens and what comes off is in the book's notes.
extends Node3D

const Self = preload("res://scripts/car_model.gd")
const Crumple = preload("res://scripts/crumple.gd")
const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const WHEELS := ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]
## Which way what's on hinges opens (its own axis; their origins are at the hinge).
const HINGES := {"DoorFL": Vector3.DOWN, "DoorRL": Vector3.DOWN, "DoorFR": Vector3.UP, "DoorRR": Vector3.UP,
	"DoorFR2": Vector3.DOWN, "DoorMR": Vector3.UP, "DoorMR2": Vector3.DOWN, "DoorB": Vector3.UP, "DoorB2": Vector3.DOWN,
	"Hood": Vector3.RIGHT, "Trunk": Vector3.LEFT}
## What can come off: [how hard a knock it takes (m/s), how heavy it is].
const LOOSE := {
	"BumperF": [3.4, 9.0], "BumperR": [3.4, 9.0], "MirrorL": [2.2, 1.0], "MirrorR": [2.2, 1.0], "Grille": [6.0, 2.0],
	"Hood": [11.0, 14.0], "Trunk": [11.0, 14.0], "DoorFL": [10.0, 18.0], "DoorFR": [10.0, 18.0], "DoorRL": [10.0, 18.0], "DoorRR": [10.0, 18.0],
	"DoorFR2": [10.0, 18.0], "DoorMR": [10.0, 18.0], "DoorMR2": [10.0, 18.0], "DoorB": [9.0, 20.0], "DoorB2": [9.0, 20.0],
	"RoofBox": [7.5, 30.0], "Ladder": [6.0, 25.0], "Cone": [4.2, 12.0], "Awning": [4.0, 5.0], "StopArm": [3.4, 3.0],
	"Spoiler": [4.5, 5.0], "TaxiSign": [3.6, 1.5], "Siren": [4.8, 4.0], "RoofRails": [8.0, 4.0], "Antenna": [5.0, 0.3], "Exhaust": [8.5, 7.0],
	"WheelFL": [12.5, 16.0], "WheelFR": [12.5, 16.0], "WheelRL": [12.5, 16.0], "WheelRR": [12.5, 16.0],
	# (a removal truck has some more; its box only goes when it blows up)
	"Visor": [6.5, 6.0], "FlapL": [5.0, 2.0], "FlapR": [5.0, 2.0], "Horns": [7.0, 2.0], "BoxRoof": [99.0, 60.0], "Attic": [99.0, 45.0],
}
## Two wheels behind one another: one of them stays on, whatever hits it.
const TWINS := {"WheelRL": "WheelML", "WheelML": "WheelRL", "WheelRR": "WheelMR", "WheelMR": "WheelRR"}
## What casts a shadow once it's in pieces (the rest lies on these).
const CASTS := ["Body", "Roof", "Hood", "Trunk", "DoorFL", "DoorFR", "DoorRL", "DoorRR", "BumperF", "BumperR", "WheelFL", "WheelFR", "WheelRL", "WheelRR", "Spoiler", "Junk",
	"DoorFR2", "DoorMR", "DoorMR2", "DoorB", "DoorB2", "RoofBox", "Ladder", "Cone", "Awning",
	"WheelML", "WheelMR", "BoxRoof", "Attic", "Ramp", "Visor"]
const LAMPS := ["HeadlightL", "HeadlightR", "TailLightL", "TailLightR", "BumperFL", "BumperFR", "BumperRL", "BumperRR"]

static var _books := {}
static var _solid: ShaderMaterial
static var _glass := {}          # how dark -> the glass

var kind := "car"
var book: Resource
var colour := Color.WHITE
var pieces := false
var rolls := false               # its wheels turn
var part := {}                   # name -> what's still on it, once it's in pieces
var panes: Array = []
var wheels: Array = []           # [node, how it sits, a front one?, which one, its radius]
var wheel_names: Array = WHEELS
var loose: Dictionary = LOOSE
var machine := false             # not a car: a plane, a helicopter, a railway engine
var jointed := false             # a car with an arm (an excavator, a forklift)
var movers := {}                 # what turns (or folds) on it: name -> [node, how it sits]
var huge := 1.0                  # how much bigger than a car
var steering: Node3D
var steering_at: Transform3D
var ajar := {}                   # what's sprung open -> how far
var burnt := false
var _look := {"paint": Color.WHITE, "paint2": Color.WHITE, "finish": Vector4(0.3, 0.32, 1.0, 0.0), "state": Vector4.ZERO, "lamps": Vector4(1, 0, 0, 0)}
var _far: MeshInstance3D
var _reach := Vector2(150.0, 6.0)
var _tint := 0.0
var _spin := 0.0
var _rim: Array = []             # other wheels than its own: [their mesh (null: its own, only bigger), their colour, its finish, how much bigger]
var fine := 1.0                  # up to how many times as far off it's drawn in detail (one that's been to the workshop is worth a look)


# ---------------------------------------------------------------- what they're made of

static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = ShaderMaterial.new()
		_solid.shader = load("res://shaders/car.gdshader")
	return _solid


static func glass(dark := 0.0) -> ShaderMaterial:
	if not _glass.has(dark):
		var g := ShaderMaterial.new()
		g.shader = Crumple.GLASS
		g.set_shader_parameter("tint", Color(0.56, 0.72, 0.84, 0.26).lerp(Color(0.02, 0.022, 0.026, 0.93), dark))
		g.set_shader_parameter("rough", 0.05)
		g.set_shader_parameter("metal", 0.3)
		g.set_shader_parameter("near_fade", 4.5)
		g.set_shader_parameter("hits", 0)
		g.set_meta("hit", PackedVector4Array())
		g.set_meta("seeds", PackedFloat32Array())
		_glass[dark] = g
	return _glass[dark]


static var _shade: StandardMaterial3D

static func _both_sides() -> StandardMaterial3D:
	if _shade == null:
		_shade = StandardMaterial3D.new()
		_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _shade


static func has(k: String) -> bool:
	return _books.has(k) or ResourceLoader.exists("res://assets/cars/%s.res" % k)


static func book_of(k: String) -> Resource:
	if _books.has(k):
		return _books[k]
	var b: Resource = load("res://assets/cars/%s.res" % k)
	for m: ArrayMesh in [b.body, b.stand, b.far]:
		m.surface_set_material(0, solid())
	for m: ArrayMesh in [b.body, b.stand]:
		if m.get_surface_count() > 1:
			m.surface_set_material(1, glass())
	for i in b.parts.size():
		var e: Array = b.parts[i]
		b.index[e[0]] = i
		var surfs: Array = []
		var m := ArrayMesh.new()
		for j in [3, 4]:
			if e[j] != null:
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[j], [], e[5] if j == 3 and e.size() > 5 else {})
				var mat: Material = solid() if j == 3 else glass()
				m.surface_set_material(m.get_surface_count() - 1, mat)
				surfs.append([e[j], mat])
		Crumple.teach(m, surfs)
		b.meshes.append(m)
	_books[k] = b
	return b


## Lamps on (night) or just shining a little.
static func night(on: bool) -> void:
	solid().set_shader_parameter("night", 1.0 if on else 0.0)


# ---------------------------------------------------------------- making one

## `col`: null for the one it had in the workshop (a taxi's yellow). `rolling`: one that drives.
static func make(k: String, col: Variant = null, rolling := false) -> Node3D:
	var m: Node3D = Self.new()
	m._setup(k, col, rolling)
	return m


func _setup(k: String, col: Variant, rolling: bool) -> void:
	kind = k
	name = k
	rolls = rolling
	book = book_of(k)
	machine = k.begins_with("air_") or k.begins_with("rail_")
	jointed = book.notes.has("movers")
	if machine:
		wheel_names = (book.notes.get("wheels", []) as Array).filter(func(e): return String(e[0]) != "").map(func(e): return String(e[0]))
		loose = book.notes.get("loose", {})
		huge = clampf(maxf(maxf(float(book.notes["l"]), float(book.notes["w"])), float(book.notes["roof"])) / 5.0, 1.0, 5.0)
	else:
		wheel_names = book.notes.get("wheel_names", WHEELS)
		if book.notes.has("loose"):
			loose = LOOSE.duplicate()
			loose.merge(book.notes["loose"], true)
	colour = col if col != null else book.paint
	_look["paint"] = colour
	_look["paint2"] = book.paint2
	# (some paints have metal in them, some are plain, a few change with the light; and somebody
	# should really wash that one)
	var h := hash(colour.to_html() + k)
	_look["finish"] = [Vector4(0.42, 0.3, 1.0, 0.0), Vector4(0.02, 0.36, 0.9, 0.0), Vector4(0.36, 0.28, 1.0, 0.0), Vector4(0.3, 0.3, 1.0, 0.35)][h % 4]
	if machine:
		_look["finish"] = Vector4(0.02, 0.46, 0.45, 0.0)     # (big smooth wings: a car's shine would blind you)
	elif book.notes.has("finish"):
		var f: Array = book.notes["finish"]
		_look["finish"] = Vector4(f[0], f[1], f[2], f[3])
	_look["state"] = Vector4(0.0, 0.0, 0.12, float(h % 97))
	_bit("Merged", book.body, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var sh := _bit("Shadow", book.shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	sh.lod_bias = 0.5
	sh.material_override = _both_sides()     # (sun through the near window falls on the far door)
	if rolls:
		var made := {}
		for n: String in book.notes.get("moving", WHEELS + ["SteeringWheel"]):
			_whole_part(n, made)
		if machine or jointed:
			# (what turns on it throws its own shadow: a rotor's isn't four blades on the ground)
			sh.mesh = book.body
			sh.material_override = _both_sides()
	else:
		_bit("Stand", book.stand, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_far = _bit("Far", book.far, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_repaint()


func _bit(n: String, mesh: Mesh, shadow: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.cast_shadow = shadow
	mi.set_meta("no_dent", true)
	mi.set_meta("keep", true)     # (its own paint and state: nothing to share a multimesh with)
	add_child(mi)
	return mi


## One that turns, while the rest is still in one piece: on `self`, or on what it turns with.
func _whole_part(n: String, made: Dictionary) -> Node3D:
	if made.has(n):
		return made[n]
	if not book.index.has(n):
		return null
	var own: Array = book.notes.get("moving", WHEELS + ["SteeringWheel"])
	var on: Node3D = self
	var xf := Transform3D.IDENTITY
	var up: int = int(book.parts[book.index[n]][1])
	while up >= 0:
		var e: Array = book.parts[up]
		if e[0] in own:
			on = _whole_part(e[0], made)
			break
		xf = (e[2] as Transform3D) * xf
		up = int(e[1])
	var mi := _part(n, on, xf)
	if (machine or jointed or n == "Ramp") and mi != null and not n.begins_with("Pane"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	made[n] = mi
	return mi


func _part(n: String, on: Node3D, under := Transform3D.IDENTITY) -> MeshInstance3D:
	if not book.index.has(n):
		return null
	var i: int = book.index[n]
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = book.meshes[i]
	mi.transform = under * (book.parts[i][2] as Transform3D)
	mi.set_meta("keep", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _casts(n) and pieces else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	if n in wheel_names:
		var k := wheel_names.find(n)
		var own: Array = book.notes["wheels"][k] if machine else []
		var r: float = own[4] if machine else book.notes["radii"][k] if book.notes.has("radii") else book.notes["wr"]
		if not _rim.is_empty():
			_shoe(mi, i, r, mi.transform)
		wheels.append([mi, mi.transform, bool(own[5]) if machine else n.begins_with("WheelF"), k, r])
	elif n == "SteeringWheel":
		steering = mi
		steering_at = mi.transform
	if machine or jointed or n == "Ramp":
		movers[n] = [mi, mi.transform]
	return mi


func _casts(n: String) -> bool:
	return n in CASTS or ((machine or jointed) and not n.begins_with("Pane") and n != "SteeringWheel")


## Turns something that moves on it (an aileron, a propeller, a leg that folds) by `b`, from how it sits.
func turn(n: String, b: Basis, off := Vector3.ZERO) -> void:
	var e = movers.get(n)
	if e == null or not is_instance_valid(e[0]) or (e[0] as Node).has_meta("detached"):
		return
	var sits: Transform3D = e[1]
	(e[0] as Node3D).transform = Transform3D(sits.basis * b, sits.origin + off)


## Everything that says how it looks, given to all it's made of.
func _repaint() -> void:
	for g in find_children("*", "GeometryInstance3D", true, false):
		if g.name != "Shadow":
			_dress(g)
	set_range(_reach.x, _reach.y)


func _dress(g: GeometryInstance3D) -> void:
	for k in _look:
		g.set_instance_shader_parameter(k, _look[k])
	if _look.has("wrap"):
		_place(g)
	if g.has_meta("rim"):
		g.set_instance_shader_parameter("paint2", _rim[1])
		g.set_instance_shader_parameter("finish", _rim[2])


func look(what: String, v: Variant) -> void:
	_look[what] = v
	for g in find_children("*", "GeometryInstance3D", true, false):
		if what == "lamps" and g.has_meta("broken") or g.name == "Shadow" or g.has_meta("rim") and (what == "paint2" or what == "finish"):
			continue
		(g as GeometryInstance3D).set_instance_shader_parameter(what, v)


## Something stuck over the paint: pattern `k` (car.gdshader; 0: nothing) in a colour of its own.
func wrap(k: int, col := Color.WHITE) -> void:
	if k == 0 and not _look.has("wrap"):
		return
	look("wrap", Color(col.r, col.g, col.b, k / 16.0))
	for g in find_children("*", "GeometryInstance3D", true, false):
		if g.name != "Shadow":
			_place(g)


## Tells a part where on the car it sits, so that a stripe goes on over the gap when a door hangs open.
func _place(g: GeometryInstance3D) -> void:
	var o := Vector3(0, 0, -float(book.notes.get("mid", 0.0)))
	if pieces and g != _far and book.index.has(String(g.name)):
		var i: int = book.index[String(g.name)]
		while i >= 0:
			o += (book.parts[i][2] as Transform3D).origin
			i = int(book.parts[i][1])
	g.set_instance_shader_parameter("place", Vector4(o.x, o.y, o.z, book.notes["l"]))


## Other wheels (tuning.gd): `mesh` looks out along +x and is 0.33 m high and 0.22 m wide (null: its own ones, only bigger).
func rims(mesh: Mesh, col := Color.WHITE, shine := Vector4(0.85, 0.3, 0.0, 0.0), big := 1.0) -> void:
	_rim = [mesh, col, shine, big] if mesh != null or big != 1.0 else []
	for e in wheels:
		var mi: MeshInstance3D = e[0]
		if not is_instance_valid(mi) or mi.has_meta("detached"):
			continue
		var i: int = book.index[String(mi.name)]
		mi.mesh = book.meshes[i]
		mi.remove_meta("rim")
		mi.transform = book.parts[i][2]
		if not _rim.is_empty():
			_shoe(mi, i, e[4], mi.transform)
		e[1] = mi.transform
		_dress(mi)


func _shoe(mi: MeshInstance3D, i: int, r: float, was: Transform3D) -> void:
	var big: float = _rim[3]
	var out := signf(was.origin.x)
	var own: float = (book.meshes[i] as Mesh).get_aabb().size.x
	var wide := 1.0 + (big - 1.0) * 1.2
	if _rim[0] == null:
		mi.transform = Transform3D(was.basis * Basis.from_scale(Vector3(wide, big, big)), was.origin + Vector3(out * own * (wide - 1.0) * 0.5, 0, 0))
		return
	mi.mesh = _rim[0]
	mi.set_meta("rim", true)
	var k := clampf(own / 0.235, 0.85, 1.9) * wide
	var b := Basis.from_scale(Vector3(k, r * big / 0.33, r * big / 0.33))
	mi.transform = Transform3D(b if out > 0.0 else Basis(Vector3.UP, PI) * b, was.origin + Vector3(out * own * (wide - 1.0) * 0.5, 0, 0))


func paint(col: Color) -> void:
	colour = col
	look("paint", col)


## Brake lights, reversing light, indicators (1 left, 2 right, 3 both), sirens.
func lights(brake: bool, back := false, blink := 0, siren := false) -> void:
	var v := Vector4(1.0, 1.0 if brake else -1.0 if back else 0.0, float(blink), 1.0 if siren else 0.0)
	if v != _look["lamps"]:
		look("lamps", v)


## The body leans on its springs, its wheels don't (radians: nose up, and over to the left).
func lean(x: float, z: float) -> void:
	if pieces or jointed or machine or _leant == Vector2(x, z):
		return
	_leant = Vector2(x, z)
	var m := get_node_or_null("Merged") as Node3D
	if m != null:
		var b := Basis.from_euler(Vector3(x, 0.0, z))
		m.transform = Transform3D(b, Vector3(0, 0.35, 0) - b * Vector3(0, 0.35, 0))

var _leant := Vector2.ZERO


## How dark its windows are (0..1).
func tint(dark: float) -> void:
	_tint = dark
	var whole := get_node_or_null("Merged") as MeshInstance3D
	if whole != null and whole.mesh.get_surface_count() > 1:
		whole.set_surface_override_material(1, glass(dark) if dark > 0.0 else null)
	for p in panes:
		if is_instance_valid(p) and not p.has_meta("cracks") and not p.has_meta("smashed"):
			p.set_surface_override_material(0, glass(dark) if dark > 0.0 else null)


## Up to where a car shows its seats and rolls its wheels, with the graphics setting it has now.
static func near_range() -> float:
	return 24.0 * [1.0, 1.5, 2.0, 2.6][Net.gfx]


## How far it's drawn (past near_range() the plain double stands in for it; a wreck's panels are
## still its own a good bit further out).
func set_range(dist: float, margin := 6.0) -> void:
	_reach = Vector2(dist, margin)
	var near := minf(near_range() * (huge if machine else 1.6 if float(book.notes["l"]) > 5.7 or jointed else 1.0) * fine, dist)     # (a bus is a lot of glass)
	var swap := minf(near * 2.2, dist) if pieces else near
	for g in find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi == _far:
			gi.visibility_range_begin = swap
			gi.visibility_range_begin_margin = 3.0
			gi.visibility_range_end = dist
			gi.visibility_range_end_margin = margin
			continue
		var to := dist if gi.name == "Shadow" else swap if not pieces or _casts(gi.name) or gi.name.begins_with("Pane") else near
		gi.visibility_range_end = to
		gi.visibility_range_end_margin = margin if to == dist else 3.0


# ---------------------------------------------------------------- wheels

## Rolls the wheels to `angle` (radians round the axle), turns the front ones by `steer` and puts
## each as far up its arch as its spring is pressed in (`lifts`, metres, in the order of wheel_names).
func roll(angle: float, steer := 0.0, lifts: Array = []) -> void:
	_spin = angle
	var wr: float = book.notes["wr"]
	for e in wheels:
		var n: Node3D = e[0]
		if not is_instance_valid(n) or n.has_meta("detached"):
			continue
		var sits: Transform3D = e[1]
		# (a car's smaller wheels go round more often)
		var turn := Basis(Vector3.RIGHT, -(angle if machine else fposmod(angle * wr / float(e[4]), TAU)))
		var b := (Basis(Vector3.UP, -steer) * turn if e[2] else turn) * sits.basis
		if n.has_meta("bent_by"):
			b = (n.get_meta("bent_by") as Basis) * b
		n.transform = Transform3D(b, sits.origin + (Vector3(0, lifts[e[3]], 0) if lifts.size() > 3 else Vector3.ZERO))


## With wheels missing it sits down on that corner (a wreck: one that drives has springs to do it).
func sag() -> void:
	var left := 0.0
	var right := 0.0
	var fore := 0.0
	var aft := 0.0
	for i in 4:
		if bit(WHEELS[i]) == null:
			left += 0.5 if i % 2 == 0 else 0.0
			right += 0.5 if i % 2 == 1 else 0.0
			fore += 0.5 if i < 2 else 0.0
			aft += 0.5 if i >= 2 else 0.0
	var drop: float = float(book.notes["wr"]) * 0.62
	var wb: float = float(book.notes["rear"]) - float(book.notes["front"])
	# (right goes down: roll about its long axis; nose down: pitch)
	var to := Transform3D(Basis.from_euler(Vector3((aft - fore) * drop / wb, 0.0, (left - right) * drop / float(book.notes["w"]))), Vector3(0, -(left + right) * 0.5 * drop, 0))
	if not is_inside_tree():
		transform = to
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position", to.origin, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "quaternion", to.basis.get_rotation_quaternion(), 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- coming apart

## From here on it's every part for itself.
func apart() -> void:
	if pieces:
		return
	pieces = true
	for n in ["Merged", "Shadow", "Stand"]:
		var g := get_node_or_null(n)
		if g != null:
			remove_child(g)
			g.free()
	for g in get_children():
		if g != _far and g is MeshInstance3D:     # (what turns: wheels, propellers, the steering wheel)
			remove_child(g)
			g.free()
	wheels.clear()
	movers.clear()
	steering = null
	for i in book.parts.size():
		var e: Array = book.parts[i]
		var up: Node3D = self if int(e[1]) < 0 else part.get(book.parts[int(e[1])][0], self)
		var mi := _part(e[0], up)
		part[e[0]] = mi
		if String(e[0]).begins_with("Pane"):
			panes.append(mi)
			mi.set_meta("far", 3.9 if e[0] in ["PaneF", "PaneB"] else 5.8)
		_dress(mi)
	if _tint > 0.0:
		tint(_tint)
	set_range(_reach.x, _reach.y)
	if wheels.size() > 0 and _spin != 0.0 and not machine:
		roll(_spin)


func bit(n: String) -> Node3D:
	var b = part.get(n)
	return b if b != null and is_instance_valid(b) and not b.has_meta("detached") else null


## The spot of a part (or of what hangs on it) nearest to `p`, all in `on`'s space.
func _spot(b: Node3D, on: Node3D, p: Vector3) -> Vector3:
	if not b is MeshInstance3D or (b as MeshInstance3D).mesh == null:
		return _middle(b, on)
	var xf := on.global_transform.affine_inverse() * b.global_transform
	var box := (b as MeshInstance3D).get_aabb()
	var q := xf.affine_inverse() * p
	return xf * q.clamp(box.position, box.end)


## How far `c` is from something at `p` that reaches `across` to either side.
static func _off(c: Vector3, p: Vector3, across: Vector3) -> float:
	return c.distance_to(p) if across == Vector3.ZERO else Geometry3D.get_closest_point_to_segment(c, p - across, p + across).distance_to(c)


## The middle of a part, in `on`'s space.
func _middle(b: Node3D, on: Node3D) -> Vector3:
	var at: Vector3 = b.global_transform * (b as MeshInstance3D).get_aabb().get_center() if b is MeshInstance3D and (b as MeshInstance3D).mesh != null else b.global_position
	return on.global_transform.affine_inverse() * at


## Opens (or shuts) a door, the bonnet or the boot, `a` radians.
func swing(n: String, a: float, secs := 0.25) -> void:
	var b := bit(n)
	if b == null:
		return
	var sits: Transform3D = book.parts[book.index[n]][2]
	var to := Transform3D(sits.basis * Basis(HINGES[n] if not machine else Vector3(0, 0, 1), a), sits.origin)
	if a > 0.001:
		ajar[n] = a
	else:
		ajar.erase(n)
	if secs <= 0.0 or not b.is_inside_tree():
		b.transform = to
		return
	var tw := b.create_tween()
	tw.tween_property(b, "quaternion", to.basis.get_rotation_quaternion(), secs).set_trans(Tween.TRANS_BACK if a > 0.001 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Somebody gets in or out: their door opens and falls shut again.
func use_door(i: int) -> void:
	var own: Array = book.notes.get("doors", [])
	if own.is_empty():
		var n: String = ["DoorFL", "DoorFR", "DoorRL", "DoorRR"][i % 4]
		own = [[n if bit(n) != null else ["DoorFL", "DoorFR"][i % 2]]]
	for n: String in own[mini(i, own.size() - 1)]:
		if bit(n) == null or ajar.has(n) or not is_inside_tree():
			continue
		swing(n, 1.05, 0.22)
		ajar.erase(n)
		var me: WeakRef = weakref(self)
		get_tree().create_timer(0.75).timeout.connect(func() -> void:
			var m = me.get_ref()
			if m != null and not m.ajar.has(n):
				m.swing(n, 0.0, 0.28))


## Takes a part off (with what hangs on it): it flies, or it just goes.
func shed(n: String, on: Node3D, vel: Vector3, life := 45.0) -> RigidBody3D:
	var b := bit(n)
	if b == null:
		return null
	# (the lamps in a bumper go with it)
	for e in [n + "L", n + "R"]:
		var l := bit(e)
		if n.begins_with("Bumper") and l != null:
			l.reparent(b, true)
			_break_lamp(e, null)
	for k in range(panes.size() - 1, -1, -1):
		if is_instance_valid(panes[k]) and b.is_ancestor_of(panes[k]):
			panes.remove_at(k)
	for k in range(wheels.size() - 1, -1, -1):
		if wheels[k][0] == b:
			wheels.remove_at(k)
	ajar.erase(n)
	part.erase(n)
	var parent := on.get_parent()
	# (what hangs on it isn't ours any more either)
	if machine:
		for q in part.keys():
			if is_instance_valid(part[q]) and b.is_ancestor_of(part[q]):
				part.erase(q)
				movers.erase(q)
		for k in range(wheels.size() - 1, -1, -1):
			if b.is_ancestor_of(wheels[k][0]):
				wheels.remove_at(k)
		movers.erase(n)
	var rb := Crumple.detach(b, parent, vel, loose.get(n, [0.0, 3.0])[1], life)
	if rb != null:
		for g in rb.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 60.0 * (huge * 1.6 if machine else 1.0)
	return rb


func _break_lamp(n: String, on: Node3D) -> bool:
	var l := bit(n) as GeometryInstance3D
	if l == null or l.has_meta("broken"):
		return false
	l.set_meta("broken", true)
	l.set_instance_shader_parameter("lamps", Vector4.ZERO)
	if on != null:
		var head := n.begins_with("Head") or n.begins_with("BumperF")
		Fx.shards(on.get_parent(), on.global_transform * _middle(l, on), [Color("#FFF7D6") if head else Color("#E63946"), Color("#FFFFFF")], 5, 0.04, 2.5)
	return true


## A knock: where (`p`) and which way and how deep it pushes the panels in (`push`), both in `on`'s
## space, how hard (`dv`, m/s) and how fast the car's going now. The same `seed` does the same to
## it on every screen. `wide`: what hit it reached that far to either side of `p`. Returns what the car's driver has to know: "dark" [left, right headlight
## gone], "wheels" [numbers of the wheels that came off], "glass" (0 fine .. 3 a pane is out).
func knock(on: Node3D, p: Vector3, push: Vector3, dv: float, seed: int, vel: Vector3, wide := 0.0) -> Dictionary:
	apart()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := {"dark": [false, false], "wheels": [], "glass": 0, "gone": []}
	var radius := clampf(0.55 + dv * 0.085, 0.65, 1.75) * (1.0 + (huge - 1.0) * 0.3 if not book.notes.has("burner") else 0.6)
	var dir := push.normalized()
	var half: float = book.notes["l"] * 0.5
	var mid: float = book.notes.get("mid", 0.0)      # (a truck's origin isn't in its middle)
	var nose := p.z < mid - half + 0.75
	var tail := p.z > mid + half - 0.75
	var skip := ["Wheel", "SteeringWheel", "Pane", "Antenna", "Wipers", "Junk"]
	if not (nose and push.length() > 0.13):
		skip.append("Engine")
	if push.length() < 0.26:
		skip.append("Interior")
	if machine:
		skip = ["Gear", "Leg", "SteeringWheel", "Pane", "Fan", "Axle"]
	wide = maxf(0.0, minf(wide, 1.4) - radius * 0.3)
	Crumple.dent(self, on, p, push, radius, skip, seed, Vector3(0, 0.6, mid), wide)
	var across := Crumple._across(push) * wide
	out["glass"] = Crumple.knock_glass(panes, on, p, dv, seed, vel)
	for n in LAMPS:
		var l := bit(n)
		if l != null and not l.has_meta("broken") and dv > 2.2 and _off(_middle(l, on), p, across) < radius * 0.62:
			_break_lamp(n, on)
			if n.begins_with("Headlight"):
				out["dark"][0 if n.ends_with("L") else 1] = true
	# what's near enough comes loose, or right off
	for n: String in loose:
		var b := bit(n)
		var luck := rng.randf()      # (drawn for every part, gone or not: the dice stay in step)
		var turn := rng.randf()
		if b == null:
			continue
		var c := _middle(b, on)
		if n.begins_with("Bumper"):
			c = Vector3(clampf(p.x, -0.6, 0.6), c.y, c.z)     # (it's as wide as the car)
		var e := dv - maxf(0.0, _off(c if not machine else _spot(b, on, p), p, across) - radius * 0.55) * 7.0
		var need: float = loose[n][0]
		if TWINS.has(n) and book.index.has(TWINS[n]) and bit(TWINS[n]) == null:
			need = 99.0
		if e > need and luck < clampf((e - need) / (need * 0.55) + 0.25, 0.0, 0.92):
			if n in wheel_names:
				out["wheels"].append(wheel_names.find(n))
			out["gone"].append(n)
			var away := Vector3(signf(c.x) * (0.8 if absf(c.x) > 0.4 else 0.1), 0.5 + 0.5 * turn, signf(c.z - mid) * 0.6 if nose or tail else 0.0) - dir * 0.6
			shed(n, on, vel * 0.75 + on.global_basis * away.normalized() * lerpf(1.6, 4.2, turn) * clampf(e / 8.0, 0.6, 1.8))
			continue
		if HINGES.has(n) and not ajar.has(n) and e > need * 0.4 and e > 4.0:
			# (a door that's hit from the side is jammed; one next to it springs open)
			var on_it: bool = n.begins_with("Door") and signf(p.x) == signf(c.x) and absf(dir.x) > 0.6 and c.distance_to(p) < 0.9
			if not on_it and luck > 0.35:
				swing(n, lerpf(0.18, 1.1, turn * turn) * (0.8 if n == "Trunk" else 1.0), 0.16)
		elif n.begins_with("Wheel") and e > 6.5 and not b.has_meta("bent_by"):
			# knocked out of true
			b.set_meta("bent_by", Basis(Vector3.BACK, signf(c.x) * lerpf(0.1, 0.34, turn)) * Basis(Vector3.UP, lerpf(-0.2, 0.2, luck)))
			b.basis = (b.get_meta("bent_by") as Basis) * b.basis
	if not (out["wheels"] as Array).is_empty() and not rolls and not machine and not jointed:
		sag()
	return out


## How burnt it is (0..1) and how much of it still glows.
func burn(k: float, heat: float) -> void:
	var s: Vector4 = _look["state"]
	look("state", Vector4(k, heat, s.z, s.w))
	if k > 0.3 and not burnt:
		burnt = true
		look("lamps", Vector4.ZERO)


## It blew up (`late`: a while ago, somebody has only just come and sees what's left): black, no
## glass, and a good deal of it lying about.
func burn_out(on: Node3D, late := false, seed := 0) -> void:
	apart()
	burn(1.0, 0.0 if late else 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for p in panes:
		if is_instance_valid(p):
			p.visible = false
			p.set_meta("gone", true)
			p.set_meta("smashed", true)
	for n: String in loose:
		var b := bit(n)
		var luck := rng.randf()
		var up := rng.randf()
		if b == null:
			continue
		var often: float = 0.35 if n.begins_with("Wheel") else {"Attic": 0.4, "Hood": 1.0, "Trunk": 0.9, "DoorFL": 0.7, "DoorFR": 0.7, "DoorRL": 0.5, "DoorRR": 0.5}.get(n, 0.8)
		if luck > often:
			if HINGES.has(n):
				swing(n, lerpf(0.3, 1.2, up), 0.0 if late else 0.12)
			continue
		if late:
			b.visible = false
			b.set_meta("detached", true)
			part.erase(n)
			continue
		var c := _middle(b, on)
		var out := Vector3(signf(c.x) * (1.0 if absf(c.x) > 0.4 else 0.2) + luck - 0.5, 1.0 + up * 1.5, signf(c.z) * (1.0 if absf(c.z) > 1.0 else 0.3))
		shed(n, on, on.global_basis * out.normalized() * lerpf(6.0, 13.0, up), 60.0)
	if not rolls and not machine and not jointed:
		sag()
	if not late:
		# it glows for a while yet
		var tw := create_tween()
		tw.tween_method(func(h: float) -> void: burn(1.0, h), 0.85, 0.0, 22.0)
