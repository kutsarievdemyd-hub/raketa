## Builds level 1, "The Walk-Up": a street with the moving truck, a lobby, a U-shaped
## staircase, the 2nd-floor corridor ("FLOOR 9") and Mrs. Higgins' apartment.
## Layout (meters): building front at z=0, street toward +z, interior toward -z, y is up.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
const Cars = preload("res://scripts/cars.gd")
const Fx = preload("res://scripts/fx.gd")

const FLOOR2 := 3.2
const STEP_RISE := 0.16
const STEP_RUN := 0.4

## Apartment bounds (items inside count as delivered) and the rug (where the couch must go).
const APT_MIN := Vector3(-12.0, 3.0, -10.0)
const APT_MAX := Vector3(-5.0, 7.0, -0.3)
const RUG_MIN := Vector3(-10.2, 3.0, -6.6)
const RUG_MAX := Vector3(-6.8, 5.5, -3.2)

## The windows you can really see through: Mrs. Higgins' two, and the one on the stairs.
const WIN := Vector2(1.1, 1.4)
const WIN_Y := 4.8
const FLAT_WINDOWS := [-10.0, -7.0]
const STAIR_WINDOW := Vector2(2.5, 3.3)


static func build(root: Node3D) -> Dictionary:
	var m := {
		"brick": Art.holed(Art.surface("brick", 2.0)),   # (the truck can go through it)
		"plaster": Art.holed(Art.surface("plaster", 3.0)),
		"plaster_warm": Art.surface("plaster", 3.0, Color(1.0, 0.93, 0.85)),
		"wallpaper": Art.surface("wallpaper", 1.6),
		"tiles": Art.surface("tiles", 2.4),
		"wood": Art.surface("wood", 3.0),
		"carpet": Art.surface("carpet", 1.2),
		"concrete": Art.surface("concrete", 3.0),
		"asphalt": Art.surface("asphalt", 6.0),
		"sidewalk": Art.surface("concrete", 1.5, Color(0.92, 0.9, 0.86)),
		"trim": Art.holed(Art.flat(Color("#EDE6D6"), 0.5)),
		"frame": Art.holed(Art.flat(Color("#F4F1EA"), 0.45)),
		"teal": Art.flat(Color("#2A9D8F"), 0.6),
		"metal": Art.flat(Color("#B8BEC6"), 0.35, 0.7),
		"elevator": Art.flat(Color("#6B7079"), 0.4, 0.6),
		"dark": Art.flat(Color("#2B2F36"), 0.6),
		"panes": [],
	}
	var t0 := Time.get_ticks_msec()
	var city := City.build(root)
	if Net.has_arg("--autotest"):
		print("CITY_BUILD_MS %d" % (Time.get_ticks_msec() - t0))
	# the building itself (its own node: the city is batched already, and this isn't)
	var lv := Node3D.new()
	lv.name = "Walkup"
	root.add_child(lv)
	# (a little city of its own, for the helpers in city.gd)
	var crng := RandomNumberGenerator.new()
	crng.seed = 99
	var c := {"root": lv, "rng": crng, "town": "", "bendables": city["bendables"], "buildings": city["buildings"], "lawns": [],
		"trim": m["trim"], "roof": Art.surface("concrete", 2.0, Color(0.62, 0.62, 0.66))}
	_street(c)
	_facade(lv, m, c)
	_lobby(lv, m)
	_stairs(lv, m)
	_corridor(lv, m)
	_apartment(lv, m)
	_details(lv, m)
	_interior(lv, m)
	_lights(lv)
	# hundreds of boxes, books, frames, mugs...: drawn together where they can be. Up close
	# indoors only the really tiny things go without a shadow.
	City._lod_pass(lv, 0.2)
	City._instance_pass(lv)
	City._shadow_pass(lv, 12.0)
	Art.indoors(lv)
	var pk := City.PICKUP
	return {
		# the crew starts on Maple Ln, between the furniture on the lawn and the truck
		"spawns": [pk + Vector3(-2.0, 0.1, -9.6), pk + Vector3(-0.6, 0.1, -9.6), pk + Vector3(0.8, 0.1, -9.6), pk + Vector3(2.2, 0.1, -9.6)],
		"spawn_yaw": PI,  # facing the house (+z)
		"truck_pos": City.TRUCK_POS,
		"truck_yaw": City.TRUCK_YAW,
		"pickup": pk,
		"dropoff": City.DROPOFF,
		"markers": city["markers"],
		"traffic": city["traffic"],
		"people": city["people"],
		"shops": city["shops"],
		"buildings": city["buildings"],
		"houses": city["houses"],
		"bendables": city["bendables"],
		"landmarks": city["landmarks"],
		"transport": city["transport"],
		"isle_houses": city["isle_houses"],
		"main_houses": city["main_houses"],
		"panes": m["panes"],
		"drill_pos": Vector3(-4.8, 1.2, -4.0),
		"client_pos": Vector3(-11.0, FLOOR2, -8.8),
		"karen_pos": Vector3(-2.4, FLOOR2 + 0.05, -6.6),
		"karen_door": Vector3(-1.6, FLOOR2 + 0.05, -4.9),
		"cat_pos": Vector3(-2.0, 0.3, -3.0),
		"cat_min": Vector3(-4.4, 0, -7.8),
		"cat_max": Vector3(4.4, 0, -1.0),
		"banana_pos": Vector3(3.6, 0.05, -7.6),
	}


# ------------------------------------------------------------------ street

## The front of the block: lamps, trees and bits on the pavement (the ground, the roads and the
## houses either side come from city.gd). `c` is a small city of our own for its helpers.
static func _street(c: Dictionary) -> void:
	for x in [-26.0, -9.0, 9.0]:
		City._prop(c, "street_lamp", Vector3(x, 0, 2.45), PI, Vector3(0.22, 4.6, 0.22), 160.0)
	for e in [[Vector3(-17.4, 0, 2.2), 0.8], [Vector3(-12.2, 0, 2.1), 2.0], [Vector3(-5.9, 0, 2.1), 0.3], [Vector3(6.4, 0, 2.1), 1.2], [Vector3(14.6, 0, 2.2), 2.6]]:
		City._prop(c, "tree", e[0], e[1], Vector3(1.1, 0.3, 1.1), 130.0)
	City._prop(c, "bench", Vector3(-10.3, 0, 0.75), PI, Vector3(1.7, 0.48, 0.55), 70.0)
	City._prop(c, "trash_bags", Vector3(-4.6, 0, 0.6), 0.4, Vector3(0.9, 0.5, 0.8), 60.0)
	City._prop(c, "news_box", Vector3(-1.9, 0, 0.5), PI, Vector3(0.55, 1.0, 0.45), 60.0)
	City._prop(c, "hydrant", Vector3(-3.4, 0, 2.55), 0.5, Vector3(0.32, 0.76, 0.32), 60.0)
	City._prop(c, "bicycle", Vector3(4.75, 0, 0.75), PI / 2, Vector3(0.2, 1.0, 1.4), 60.0)
	City._prop(c, "mailbox_blue", Vector3(-14.6, 0, 2.4), PI, Vector3(0.5, 1.2, 0.5), 60.0)
	City._prop(c, "trash_can", Vector3(11.6, 0, 2.4), PI, Vector3(0.6, 0.96, 0.6), 60.0)
	City._prop(c, "bus_stop", Vector3(-22.6, 0, 1.45), PI, Vector3(3.2, 2.6, 0.2), 120.0)


# ------------------------------------------------------------------ building

## A straight wall with rectangular openings in it: plain sharp boxes round them, so it's one
## smooth wall with real holes. `lo`..`hi` is the whole wall, `holes` are Rect2(along, up).
## With `body`, the colliders go into that (else the wall is only to look at).
static func _wall(root: Node3D, lo: Vector3, hi: Vector3, holes: Array, mat: Material, body: StaticBody3D = null) -> void:
	var along_x := hi.x - lo.x > hi.z - lo.z
	var a0 := lo.x if along_x else lo.z
	var a1 := hi.x if along_x else hi.z
	var cuts := [a0, a1]
	for h: Rect2 in holes:
		cuts.append(clampf(h.position.x, a0, a1))
		cuts.append(clampf(h.end.x, a0, a1))
	cuts.sort()
	for i in cuts.size() - 1:
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.001:
			continue
		var mid := (x0 + x1) * 0.5
		var here := holes.filter(func(h: Rect2) -> bool: return h.position.x < mid and h.end.x > mid)
		here.sort_custom(func(p: Rect2, q: Rect2) -> bool: return p.position.y < q.position.y)
		var spans: Array = []
		var y := lo.y
		for h: Rect2 in here:
			spans.append([y, clampf(h.position.y, lo.y, hi.y)])
			y = clampf(h.end.y, lo.y, hi.y)
		spans.append([y, hi.y])
		for sp in spans:
			if sp[1] - sp[0] < 0.001:
				continue
			var size := Vector3(x1 - x0, sp[1] - sp[0], hi.z - lo.z) if along_x else Vector3(hi.x - lo.x, sp[1] - sp[0], x1 - x0)
			var ctr := Vector3(mid, (sp[0] + sp[1]) * 0.5, (lo.z + hi.z) * 0.5) if along_x else Vector3((lo.x + hi.x) * 0.5, (sp[0] + sp[1]) * 0.5, mid)
			if mat != null:
				Art.mesh_box(root, ctr, size, mat, Basis(), 0.0)
			if body != null:
				Art.shape_box(body, ctr - body.position, size)


## A piece of the building: a sharp-edged box from corner to corner, with its collider.
static func _slab(root: Node3D, a: Vector3, b: Vector3, m: Material) -> StaticBody3D:
	return Art.block(root, a, b, m, 0.0)


static func _body(root: Node3D, nm: String) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.collision_layer = 1
	root.add_child(sb)
	return sb


static func _hung(b: Dictionary, n: Node3D) -> Node3D:
	(b["decor"] as Array).append(n)
	for g in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		g.set_meta("keep", true)   # (it can come off: it's not baked into the rest)
	return n


static func _facade(root: Node3D, m: Dictionary, c: Dictionary) -> void:
	var b: Material = m["brick"]
	# the front wall, with the entrance (1.4 m wide, 2.4 m tall) and Mrs. Higgins' two windows
	var holes := [Rect2(-0.7, 0.0, 1.4, 2.4)]
	for x in FLAT_WINDOWS:
		holes.append(Rect2(x - WIN.x * 0.5, WIN_Y - WIN.y * 0.5, WIN.x, WIN.y))
	_wall(root, Vector3(-12.3, 0, -0.3), Vector3(5.3, 9.8, 0), holes, b)
	var upper := _body(root, "FrontAbove")
	_wall(root, Vector3(-12.3, 2.95, -0.3), Vector3(5.3, 9.8, 0), holes, null, upper)
	# downstairs the truck can come through it: into Drill Guy's flat, or into the lobby
	var flat := _body(root, "DrillGuysFlat")
	Art.shape_box(flat, Vector3(-8.65, 1.475, -5.15), Vector3(7.3, 2.95, 10.3))
	var fr: Dictionary = City._register(c, flat, Rect2(-12.3, -10.3, 7.3, 10.3), 2.95, "city", b)
	fr.merge({"interior": "drill", "room_h": 2.74, "ceil_to": 3.19, "wall_t": 0.33, "decor": []})
	var front := _body(root, "LobbyFront")
	var boxes: Array = []
	for e in [[-5.0, -0.7, 0.0], [0.7, 5.3, 0.0], [-0.7, 0.7, 2.4]]:
		var bx := AABB(Vector3(e[0], e[2], -0.3), Vector3(e[1] - e[0], 2.95 - e[2], 0.3))
		boxes.append(bx)
		Art.shape_box(front, bx.get_center(), bx.size)
	var lr: Dictionary = City._register(c, front, Rect2(-5.0, -8.5, 10.3, 8.5), 2.95, "city", b)
	lr.merge({"open": "lobby", "boxes": boxes, "depth": 0.6, "decor": [], "inside": m["plaster"]})
	m["flat_reg"] = fr
	m["lobby_reg"] = lr
	# the foundation under the front wall, and a stone step in the doorway
	_slab(root, Vector3(-12.3, -1, -0.3), Vector3(5.3, 0, 0), m["concrete"])
	Art.mesh_box(root, Vector3(0, 0.008, -0.14), Vector3(1.4, 0.03, 0.42), m["trim"])
	# bands between the floors
	for y in [3.15, 6.35]:
		Art.mesh_box(root, Vector3(-3.5, y, 0.03), Vector3(17.6, 0.12, 0.12), m["trim"])
	# door frame + awning
	var df := Art.model("door_frame")
	df.position = Vector3(0, 0, -0.08)
	df.scale = Vector3(1.25, 1.0, 1.1)
	root.add_child(df)
	_hung(lr, df)
	var canopy := Node3D.new()
	canopy.name = "Canopy"
	root.add_child(canopy)
	Art.solid(canopy, Vector3(0, 2.76, 0.58), Vector3(2.6, 0.1, 1.16), m["teal"])
	Art.mesh_box(canopy, Vector3(0, 2.8, 1.19), Vector3(2.7, 0.36, 0.07), m["teal"])
	_poster(canopy, Vector3(0, 2.8, 1.231), 0.0, Vector2(2.3, 0.26), "9 HIGGINS ST.", Color("#1F5D50"), Color("#FFF6E5"), 46)
	for sx in [-1.2, 1.2]:
		var a := Vector3(sx, 3.7, 0.0)
		var z := Vector3(sx, 2.84, 1.12)
		Art.mesh_box(canopy, (a + z) * 0.5, Vector3(0.035, 0.035, a.distance_to(z)), Art.flat(Color("#2B2F36"), 0.5, 0.5),
			Basis.looking_at(z - a, Vector3.UP))
	_hung(lr, canopy)
	# windows: Drill Guy's downstairs, Mrs. Higgins' (real ones, see her flat), Karen's, and upstairs
	var looks := {}
	for e in [[-10.0, 1.6, "lit"], [-7.0, 1.6, "dark"], [-3.2, 4.8, "curtain"], [2.8, 4.8, "sky"],
			[-10.0, 8.0, "dark"], [-7.0, 8.0, "lit"], [-3.2, 8.0, "sky"], [2.8, 8.0, "lit"]]:
		_window(root, Vector3(e[0], e[1], 0.0), m, e[2], looks)
	_glass(root, looks)
	for x in FLAT_WINDOWS:
		_real_window(root, Vector3(x, WIN_Y, 0), Vector3.BACK, m)
		# a stone sill, and a box of flowers on it
		Art.mesh_box(root, Vector3(x, WIN_Y - WIN.y * 0.5 - 0.05, 0.08), Vector3(1.5, 0.08, 0.2), m["trim"])
	# the top floor, the roof, and the lower roof over the stairs
	_slab(root, Vector3(-12.3, 6.41, -10.3), Vector3(-0.3, 9.8, -0.3), b)
	_slab(root, Vector3(-0.3, 6.82, -10.3), Vector3(5.3, 9.8, -0.3), b)
	City._roof(c, Rect2(-12.3, -10.3, 17.6, 10.3), 9.8)
	City._flat(c, Rect2(-0.3, -15.3, 5.6, 5.0), 6.83, c["roof"])
	for e in [[Vector3(2.5, 6.9, -15.3), Vector3(5.9, 0.22, 0.3)], [Vector3(-0.3, 6.9, -12.8), Vector3(0.3, 0.22, 4.7)]]:
		Art.mesh_box(root, e[0], e[1], m["trim"])
	# the backs of the walls that show from the yard
	_wall(root, Vector3(-12.3, 0, -10.32), Vector3(-0.3, 6.41, -10.3), [], b)
	_wall(root, Vector3(-0.32, 0, -15.3), Vector3(-0.3, 6.81, -10.32), [], b)
	_wall(root, Vector3(-0.32, 0, -15.32), Vector3(5.3, 6.81, -15.3), [Rect2(STAIR_WINDOW.x - WIN.x * 0.5, STAIR_WINDOW.y - WIN.y * 0.5, WIN.x, WIN.y)], b)


## A window you can look into (a room is painted behind the glass: see window.gdshader), with a
## frame and a sill. The panes are collected in `looks` and drawn together (_glass).
static func _window(root: Node3D, center: Vector3, m: Dictionary, look: String, looks: Dictionary) -> void:
	Art.mesh_box(root, center + Vector3(0, 0, 0.02), Vector3(1.46, 1.76, 0.05), m["frame"])
	Art.mesh_box(root, center + Vector3(0, -0.92, 0.09), Vector3(1.6, 0.08, 0.2), m["trim"])
	if not looks.has(look):
		looks[look] = []
	looks[look].append(Transform3D(Basis(), center + Vector3(0, 0, 0.05)))


static func _glass(root: Node3D, looks: Dictionary) -> void:
	var fc := Color("#F4F1EA")
	for k in looks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = City._quad(Vector2(1.2, 1.5))
		mm.instance_count = looks[k].size()
		for i in looks[k].size():
			mm.set_instance_transform(i, looks[k][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Windows_" + k
		mmi.multimesh = mm
		var p: Array = {"lit": [1.0, 0.0], "dark": [0.0, 0.0], "sky": [0.15, 0.0], "curtain": [0.3, 1.0]}[k]
		mmi.material_override = City._window_mat(p[0], p[1], fc)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


## A real window in a real opening: a deep white casing through the wall, sashes with glazing
## bars, and a pane you can see (and throw things) through. `c`: the middle of the opening on
## the wall's outer face, `n`: out of the building.
static func _real_window(root: Node3D, c: Vector3, n: Vector3, m: Dictionary) -> void:
	var b := Basis(Vector3.UP, City._yaw_face(n))
	var f: Material = m["frame"]
	var w := WIN.x
	var h := WIN.y
	# the casing: from just outside the wall to just past the plaster inside
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, c + b * Vector3(s * (w * 0.5 - 0.018), 0, -0.155), Vector3(0.036, h, 0.36), f, b, 0.004)
		Art.mesh_box(root, c + b * Vector3(0, s * (h * 0.5 - 0.018), -0.155), Vector3(w - 0.072, 0.036, 0.36), f, b, 0.004)
		# trim round it on the outside
		Art.mesh_box(root, c + b * Vector3(s * (w * 0.5 + 0.045), 0, 0.012), Vector3(0.09, h + 0.18, 0.05), f, b, 0.008)
		Art.mesh_box(root, c + b * Vector3(0, s * (h * 0.5 + 0.045), 0.012), Vector3(w, 0.09, 0.05), f, b, 0.008)
	# the sashes and their bars go when the glass does
	var bars: Array = []
	for e in [[Vector3(0, 0, -0.13), Vector3(0.045, h - 0.07, 0.045)], [Vector3(0, h * 0.14, -0.13), Vector3(w - 0.07, 0.04, 0.045)]]:
		var bar := Art.mesh_box(root, c + b * (e[0] as Vector3), e[1], f, b, 0.006)
		bar.set_meta("keep", true)
		bars.append(bar)
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, c + b * Vector3(s * (w * 0.5 - 0.055), 0, -0.13), Vector3(0.04, h - 0.07, 0.045), f, b, 0.006)
		Art.mesh_box(root, c + b * Vector3(0, s * (h * 0.5 - 0.055), -0.13), Vector3(w - 0.15, 0.04, 0.045), f, b, 0.006)
	var g := Art.solid(root, c + b * Vector3(0, 0, -0.13), Vector3(w - 0.08, h - 0.08, 0.05), null, b, false)
	g.name = "Pane"
	var glass := Art.mesh_box(root, c + b * Vector3(0, 0, -0.13), Vector3(w - 0.13, h - 0.13, 0.01), pane_mat(), b, 0.0)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.set_meta("keep", true)
	g.set_meta("pane", (m["panes"] as Array).size())
	m["panes"].append({"body": g, "glass": glass, "bars": bars, "pos": c + b * Vector3(0, 0, -0.13), "basis": b, "broken": false})


static var _pane_mat: StandardMaterial3D

static func pane_mat() -> StandardMaterial3D:
	if _pane_mat == null:
		_pane_mat = StandardMaterial3D.new()
		_pane_mat.albedo_color = Color(0.82, 0.92, 0.96, 0.13)
		_pane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pane_mat.roughness = 0.04
		_pane_mat.metallic_specular = 0.9
	return _pane_mat


## Every peer: something went through window `idx` at `vel`. The glass and the bars go flying;
## a few jagged bits stay in the frame.
static func break_pane(world: Node, panes: Array, idx: int, vel: Vector3) -> void:
	if idx < 0 or idx >= panes.size() or panes[idx]["broken"]:
		return
	var p: Dictionary = panes[idx]
	p["broken"] = true
	var g: StaticBody3D = p["body"]
	if not is_instance_valid(g):
		return
	var parent := g.get_parent() as Node3D
	var at: Vector3 = p["pos"]
	var b: Basis = p["basis"]
	g.collision_layer = 0
	g.collision_mask = 0
	g.queue_free()
	(p["glass"] as Node).queue_free()
	for bar in p["bars"]:
		(bar as Node).queue_free()
	var way := vel.limit_length(5.0)
	Fx.shards(parent, at + way.normalized() * 0.15, [Color("#DDF2FF"), Color("#BFE3F5"), Color("#FFFFFF")], 30, 0.08, 3.5, true)
	Fx.splinters(parent, at, Color("#F4F1EA"), 7, 0.4, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + idx
	for i in 11:
		# teeth of glass round the edge, pointing in
		var side := i % 4
		var u := rng.randf_range(-0.42, 0.42)
		var tooth := PrismMesh.new()
		tooth.size = Vector3(rng.randf_range(0.1, 0.24), rng.randf_range(0.09, 0.26), 0.01)
		tooth.left_to_right = rng.randf_range(0.2, 0.8)
		var mi := MeshInstance3D.new()
		mi.mesh = tooth
		mi.material_override = pane_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var half := WIN * 0.5 - Vector2(0.07, 0.07)
		var hh: float = tooth.size.y * 0.5
		var spot: Vector3 = [Vector3(u * WIN.x, -half.y + hh, 0), Vector3(half.x - hh, u * WIN.y, 0),
			Vector3(u * WIN.x, half.y - hh, 0), Vector3(-half.x + hh, u * WIN.y, 0)][side]
		mi.transform = Transform3D(b * Basis(Vector3.BACK, side * PI / 2), at + b * spot)
		parent.add_child(mi)
	if world != null and world.get("sfx") != null:
		world.sfx.play_at("shatter", at, 2.0, 1.05)


static func _lobby(root: Node3D, m: Dictionary) -> void:
	# floor (tiles) is its own slab so it doesn't fight with the street
	_slab(root, Vector3(-5, -1, -8.5), Vector3(5.3, 0, -0.3), m["tiles"])
	_slab(root, Vector3(-12.3, -1, -15.3), Vector3(-5, 0, -0.3), m["concrete"])
	_slab(root, Vector3(-5, -1, -15.3), Vector3(0, 0, -8.5), m["concrete"])   # (the yard behind)
	# walls
	Art.mesh_box(root, Vector3(-5.15, 1.6, -5.3), Vector3(0.3, 3.2, 10.0), m["plaster"], Basis(), 0.0)  # west (Drill Guy's flat behind; his collider)
	_slab(root, Vector3(5, 0, -15.3), Vector3(5.3, 6.8, -0.3), m["plaster"])  # east, full height
	_slab(root, Vector3(-5, 0, -8.8), Vector3(-0.005, 3.2, -8.5), m["plaster"])  # north (stairs open at x 2.6..5)
	_slab(root, Vector3(-0.005, 0, -8.8), Vector3(2.59, 2.85, -8.5), m["plaster"])  # under the top of flight B
	_slab(root, Vector3(2.61, 3.2, -8.8), Vector3(5, 6.8, -8.5), m["plaster"])  # above the stair opening
	# one coat of plaster over the whole north side (the steps behind end in the same plane)
	_strip(root, Vector3(-5, 0, -8.5), Vector3(2.6, 0, -8.5), Vector3.BACK, 0.0, 3.0, 0.012, m["plaster"])
	# ceiling (its top is the 2nd floor)
	_slab(root, Vector3(-5, 3.0, -8.5), Vector3(5, FLOOR2, -0.3), m["plaster"])
	# plaster over the brick on the inside of the front wall
	_wall(root, Vector3(-5, 0, -0.32), Vector3(5, 3.0, -0.3), [Rect2(-0.7, 0, 1.4, 2.4)], m["plaster"])
	# baseboards
	Art.mesh_box(root, Vector3(-4.98, 0.06, -4.4), Vector3(0.04, 0.12, 8.2), m["trim"])
	Art.mesh_box(root, Vector3(4.98, 0.06, -4.4), Vector3(0.04, 0.12, 8.2), m["trim"])
	# props
	var mb := Art.model("mailboxes")
	mb.position = Vector3(4.9, 0.6, -3.0)
	mb.rotation.y = PI / 2
	root.add_child(mb)
	Art.shape_box(Art.solid(root, Vector3(4.82, 1.0, -3.0), Vector3(0.18, 0.8, 1.0), null, Basis(), false), Vector3.ZERO, Vector3(0.18, 0.8, 1.0))
	# the elevator that never works: two steel doors in a frame, a floor display, a call button
	var steel: Material = m["metal"]
	for s in [-1.0, 1.0]:
		Art.mesh_box(root, Vector3(-2.0 + s * 0.351, 1.1, -8.47), Vector3(0.694, 2.2, 0.04), steel, Basis(), 0.006)
		Art.mesh_box(root, Vector3(-2.0 + s * 0.76, 1.15, -8.46), Vector3(0.12, 2.3, 0.07), m["elevator"], Basis(), 0.01)
	Art.mesh_box(root, Vector3(-2.0, 2.26, -8.46), Vector3(1.4, 0.12, 0.07), m["elevator"], Basis(), 0.01)
	Art.mesh_box(root, Vector3(-2.0, 2.47, -8.46), Vector3(0.7, 0.2, 0.05), m["dark"])
	Art.label(root, Vector3(-2.0, 2.47, -8.43), "▲ 1 ▼", 28, Color("#FF6B6B"), false).outline_size = 0
	Art.mesh_box(root, Vector3(-1.08, 1.12, -8.48), Vector3(0.09, 0.17, 0.02), steel, Basis(), 0.004)
	Art.mesh_box(root, Vector3(-1.08, 1.12, -8.468), Vector3(0.04, 0.04, 0.02), Art.glow(Color("#FF5A4E"), 1.4), Basis(), 0.006)
	var s := Art.model("sign_ooo")
	s.position = Vector3(-2.0, 1.55, -8.42)
	s.rotation.y = PI
	root.add_child(s)
	_poster(root, Vector3(-0.72, 1.62, -8.482), 0.0, Vector2(0.4, 0.3), "The elevator is broken.\nIt's always broken.", Color("#FFFDF4"), Color("#1B1F3B"), 20, -0.03)
	# Drill Guy's door
	var d := Art.model("door_leaf")
	d.position = Vector3(-4.97, 0, -3.45)
	d.rotation.y = -PI / 2
	root.add_child(d)
	Art.label(root, Vector3(-4.985, 2.35, -4.0), "1B", 32, Color("#FFFFFF"), false).rotation.y = PI / 2
	City._knockable({"root": root}, "plant", Vector3(-4.4, 0, -0.9), 0.0, Vector3(0.42, 0.85, 0.42), 60.0)
	City._knockable({"root": root}, "plant", Vector3(4.4, 0, -0.9), 1.0, Vector3(0.42, 0.85, 0.42), 60.0)
	_hung(m["lobby_reg"], _prop(root, "radiator", Vector3(-3.2, 0, -0.45), 0.0))
	var p := Art.model("painting")
	p.position = Vector3(1.05, 1.72, -8.46)
	p.rotation.y = PI
	root.add_child(p)
	_ceiling_lamp(root, Vector3(-1.0, 3.0, -4.0))
	_ceiling_lamp(root, Vector3(3.6, 3.0, -6.5))


static func _stairs(root: Node3D, m: Dictionary) -> void:
	var warm: Material = m["plaster_warm"]
	# stairwell shell (its north wall has a window onto the yard)
	_slab(root, Vector3(-0.3, 0, -15.0), Vector3(0, 6.8, -8.51), warm)
	var north := _body(root, "StairsNorth")
	_wall(root, Vector3(-0.3, 0, -15.3), Vector3(5, 6.8, -15.0),
		[Rect2(STAIR_WINDOW.x - WIN.x * 0.5, STAIR_WINDOW.y - WIN.y * 0.5, WIN.x, WIN.y)], warm, north)
	_slab(root, Vector3(-0.29, 6.6, -15.29), Vector3(5.29, 6.81, -8.51), m["plaster"])
	_slab(root, Vector3(0, 6.2, -8.79), Vector3(2.61, 6.6, -8.51), warm)   # over the way into the corridor
	_slab(root, Vector3(0, -1, -15.0), Vector3(5, 0, -8.5), m["concrete"])
	# landing between the two flights
	_slab(root, Vector3(0, 0, -15.0), Vector3(5, 1.6, -12.5), m["concrete"])
	Art.mesh_box(root, Vector3(2.5, 1.605, -13.75), Vector3(4.6, 0.012, 2.2), m["carpet"])
	# divider wall between the flights (doubles as the railing)
	_slab(root, Vector3(2.4, 0, -12.5), Vector3(2.6, 4.2, -8.505), warm)
	Art.mesh_box(root, Vector3(2.5, 4.22, -10.5), Vector3(0.28, 0.06, 4.0), Art.flat(Color("#6E3B23"), 0.5))
	# flight A: lobby (y=0, z=-8.5) up to the landing (y=1.6, z=-12.5), x 2.6..5
	_flight(root, m, 2.6, 5.0, -8.5, -1.0, 0.0)
	# flight B: landing (y=1.6, z=-12.5) up to floor 2 (y=3.2, z=-8.5), x 0..2.4
	_flight(root, m, 0.0, 2.4, -12.5, 1.0, 1.6)
	_real_window(root, Vector3(STAIR_WINDOW.x, STAIR_WINDOW.y, -15.3), Vector3.FORWARD, m)
	Art.mesh_box(root, Vector3(STAIR_WINDOW.x, STAIR_WINDOW.y - WIN.y * 0.5 - 0.02, -14.92), Vector3(1.3, 0.05, 0.22), m["frame"])
	_poster(root, Vector3(1.2, 6.4, -8.797), PI, Vector2(1.5, 0.22), "FLOOR 9 (we renumbered)", Color("#1F5D50"), Color("#FFF6E5"), 32)
	_ceiling_lamp(root, Vector3(2.5, 6.6, -12.0))


## One flight of 10 steps. `z0` is where it starts, `dir` is -1 (toward -z) or +1.
## The steps are visual; an invisible ramp underneath makes walking and dragging smooth.
static func _flight(root: Node3D, m: Dictionary, x0: float, x1: float, z0: float, dir: float, y0: float) -> void:
	var steps := 10
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	for i in steps:
		var top := y0 + STEP_RISE * (i + 1)
		var za := z0 + dir * STEP_RUN * i
		var zb := z0 + dir * STEP_RUN * (i + 1)
		var zc := (za + zb) * 0.5
		var h := top - y0 + 0.01
		Art.mesh_box(root, Vector3(cx, y0 + h * 0.5 - 0.005, zc), Vector3(w, h, STEP_RUN), m["concrete"], Basis(), 0.0)
		Art.mesh_box(root, Vector3(cx, top + 0.008, zc), Vector3(w - 0.5, 0.012, STEP_RUN - 0.004), m["carpet"])
		Art.mesh_box(root, Vector3(cx, top - 0.014, za + dir * 0.018), Vector3(w, 0.044, 0.05), Art.flat(Color("#6E3B23"), 0.5))
	# the ramp collider
	var run := STEP_RUN * steps
	var rise := STEP_RISE * steps
	var length := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	# rotate around X so the ramp rises in the walking direction
	var b := Basis(Vector3.RIGHT, -ang * dir)
	var mid := Vector3(cx, y0 + rise * 0.5, z0 + dir * run * 0.5)
	var n := b.y
	var ramp := Art.solid(root, mid - n * 0.1, Vector3(w, 0.2, length + 0.1), null, b, false)
	ramp.name = "Ramp"


static func _corridor(root: Node3D, m: Dictionary) -> void:
	var y := FLOOR2
	var wp: Material = m["wallpaper"]
	Art.mesh_box(root, Vector3(-1.2, y + 0.006, -6.5), Vector3(7.6, 0.012, 4.0), m["wood"], Basis(), 0.0)
	Art.mesh_box(root, Vector3(-1.2, y + 0.017, -6.5), Vector3(6.8, 0.012, 1.6), m["carpet"])
	_slab(root, Vector3(-5, y, -4.5), Vector3(2.9, 6.4, -4.2), wp)  # south
	_slab(root, Vector3(2.6, y, -8.49), Vector3(2.9, 6.4, -4.5), wp)  # east
	_slab(root, Vector3(-5, y, -8.8), Vector3(-0.005, 6.4, -8.5), wp)  # north
	_slab(root, Vector3(-4.99, 6.2, -8.505), Vector3(2.59, 6.41, -4.505), m["plaster"])  # ceiling
	# Karen's door (4B) on the south wall
	var d := Art.model("door_leaf")
	d.position = Vector3(-2.1, y, -4.47)
	d.rotation.y = PI
	root.add_child(d)
	Art.label(root, Vector3(-1.6, y + 2.35, -4.515), "4B", 32, Color("#FFFFFF"), false).rotation.y = PI
	var p := Art.model("painting")
	p.position = Vector3(1.6, y + 1.7, -4.54)
	root.add_child(p)
	_prop(root, "radiator", Vector3(-3.8, y, -8.4), PI)
	_ceiling_lamp(root, Vector3(-2.5, 6.2, -6.5))
	_ceiling_lamp(root, Vector3(1.2, 6.2, -6.5))
	Art.label(root, Vector3(-4.985, y + 2.5, -6.5), "APT 9 →  Mrs. Higgins", 26, Color("#FFFFFF"), false).rotation.y = PI / 2


static func _apartment(root: Node3D, m: Dictionary) -> void:
	var y := FLOOR2
	var wp: Material = m["wallpaper"]
	# the floor, over Drill Guy's ceiling
	var fl := _body(root, "FlatFloor")
	Art.shape_box(fl, Vector3(-8.65, 3.075, -5.3), Vector3(7.3, 0.25, 10.0))
	Art.mesh_box(root, Vector3(-8.5, y + 0.006, -5.15), Vector3(7.0, 0.012, 9.7), m["wood"], Basis(), 0.0)
	# walls
	_slab(root, Vector3(-12.3, y, -10), Vector3(-12, 6.4, -0.3), wp)
	_slab(root, Vector3(-12.3, y, -10.3), Vector3(-5, 6.4, -10), wp)
	_slab(root, Vector3(-5.3, y, -10), Vector3(-5, 6.4, -7.2), wp)
	_slab(root, Vector3(-5.3, y, -5.8), Vector3(-5, 6.4, -0.3), wp)
	_slab(root, Vector3(-5.3, 5.6, -7.2), Vector3(-5, 6.4, -5.8), wp)
	_slab(root, Vector3(-11.99, 6.2, -9.99), Vector3(-5.01, 6.41, -0.31), m["plaster"])
	# the paper on the inside of the front wall, with the two windows in it
	var holes: Array = []
	for x in FLAT_WINDOWS:
		holes.append(Rect2(x - WIN.x * 0.5, WIN_Y - WIN.y * 0.5, WIN.x, WIN.y))
	_wall(root, Vector3(-12, y, -0.32), Vector3(-5.3, 6.2, -0.3), holes, wp)
	# door frame
	var df := Art.model("door_frame")
	df.position = Vector3(-5.15, y, -6.5)
	df.rotation.y = PI / 2
	df.scale = Vector3(1.2, 1.0, 1.0)
	root.add_child(df)
	# the rug (delivery spot)
	var rc := (RUG_MIN + RUG_MAX) * 0.5
	Art.mesh_box(root, Vector3(rc.x, y + 0.018, rc.z), Vector3(RUG_MAX.x - RUG_MIN.x, 0.012, RUG_MAX.z - RUG_MIN.z), Art.flat(Color("#4C8C4A"), 0.95))
	Art.mesh_box(root, Vector3(rc.x, y + 0.022, rc.z), Vector3(RUG_MAX.x - RUG_MIN.x - 0.4, 0.012, RUG_MAX.z - RUG_MIN.z - 0.4), Art.flat(Color("#E9C46A"), 0.95))
	Art.mesh_box(root, Vector3(rc.x, y + 0.026, rc.z), Vector3(RUG_MAX.x - RUG_MIN.x - 0.8, 0.012, RUG_MAX.z - RUG_MIN.z - 0.8), Art.flat(Color("#4C8C4A"), 0.95))
	# furniture already there
	_prop(root, "tv_stand", Vector3(-11.6, y, -4.9), -PI / 2, Vector3(0.45, 0.5, 1.4))
	_prop(root, "lamp", Vector3(-11.5, y, -1.0), 0.0)
	City._knockable({"root": root}, "plant", Vector3(-5.8, y, -9.4), 0.0, Vector3(0.42, 0.85, 0.42), 60.0)
	City._knockable({"root": root}, "plant", Vector3(-5.8, y, -0.9), 2.0, Vector3(0.42, 0.85, 0.42), 60.0)
	_prop(root, "radiator", Vector3(-8.5, y, -0.45), 0.0)
	var p := Art.model("painting")
	p.position = Vector3(-8.5, y + 1.8, -9.97)
	p.rotation.y = PI
	root.add_child(p)
	# a ceiling fan with a light in it, slowly going round
	var fan := _prop(root, "ceiling_fan", Vector3(-8.5, 6.2, -5.0), 0.0)
	var blades := fan.find_child("Blades", true, false) as Node3D
	if blades != null:
		for bm in ([blades] if blades is MeshInstance3D else []) + blades.find_children("*", "MeshInstance3D", true, false):
			bm.set_meta("keep", true)   # (they turn)
		# (no shadow: the lamp hangs right under it, and the whole room went round with the blades)
		Art.set_shadows(blades, false)
		if blades is GeometryInstance3D:
			(blades as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blades.create_tween().set_loops().tween_property(blades, "rotation:y", TAU, 2.8).as_relative()


static func _prop(root: Node3D, model_name: String, pos: Vector3, yaw: float, collider: Vector3 = Vector3.ZERO) -> Node3D:
	var p := Art.model(model_name)
	p.position = pos
	p.rotation.y = yaw
	root.add_child(p)
	if collider != Vector3.ZERO:
		Art.solid(root, pos + Vector3(0, collider.y * 0.5, 0), collider, null, Basis(Vector3.UP, yaw - PI / 2), false)
	return p


static func _ceiling_lamp(root: Node3D, pos: Vector3) -> void:
	var l := Art.model("ceiling_lamp")
	l.position = pos
	root.add_child(l)


static func _truck(root: Node3D) -> void:
	# truck parked with its open back toward the building
	var t := Art.model("truck")
	t.position = Vector3(2.0, 0, 8.5)
	t.rotation.y = PI
	root.add_child(t)
	var c := Vector3(2.0, 0, 8.5)
	var W := 2.3
	var L := 4.4
	Art.solid(root, c + Vector3(0, 0.75, 0), Vector3(W, 0.12, L), null, Basis(), false)  # cargo floor (top 0.81)
	Art.solid(root, c + Vector3(-W / 2, 1.95, 0), Vector3(0.1, 2.4, L), null, Basis(), false)
	Art.solid(root, c + Vector3(W / 2, 1.95, 0), Vector3(0.1, 2.4, L), null, Basis(), false)
	Art.solid(root, c + Vector3(0, 1.95, L / 2), Vector3(W, 2.4, 0.1), null, Basis(), false)
	Art.solid(root, c + Vector3(0, 3.15, 0), Vector3(W + 0.1, 0.1, L + 0.1), null, Basis(), false)
	Art.solid(root, c + Vector3(0, 1.4, L / 2 + 1.0), Vector3(W, 1.9, 1.8), null, Basis(), false)  # cab
	Art.solid(root, c + Vector3(0, 0.4, 0), Vector3(W, 0.7, L), null, Basis(), false)  # chassis
	# ramp: from the cargo floor edge (z=6.3, y=0.81) down to the road (z~4.3)
	var ang := atan2(0.81, 2.0)
	var b := Basis(Vector3.RIGHT, -ang)
	var mid := Vector3(2.0, 0.405, 6.3 - 1.0)
	Art.solid(root, mid - b.y * 0.06, Vector3(1.6, 0.12, 2.2), null, b, false)


static func _lights(root: Node3D) -> void:
	var specs := [
		[Vector3(-1.0, 2.7, -4.0), 7.0, Color("#FFD8A8"), true],
		[Vector3(3.6, 2.7, -6.5), 6.0, Color("#FFD8A8"), false],
		[Vector3(2.5, 6.2, -12.0), 9.0, Color("#FFE2B8"), true],
		[Vector3(-1.0, 5.9, -6.5), 7.0, Color("#FFD0A0"), true],
		[Vector3(-8.5, 5.9, -5.0), 9.0, Color("#FFD8A8"), true],
		[Vector3(-8.5, 4.6, -1.2), 5.0, Color("#FFC890"), false],
	]
	for s in specs:
		var l := OmniLight3D.new()
		l.position = s[0]
		l.omni_range = s[1]
		l.light_color = s[2]
		l.light_energy = 1.4
		l.shadow_enabled = s[3]
		l.shadow_caster_mask = Art.INDOORS
		# gone from further off: nobody can tell, and the shadows it saves are the dear part
		l.distance_fade_enabled = true
		l.distance_fade_begin = 26.0
		l.distance_fade_length = 8.0
		l.distance_fade_shadow = 34.0
		l.omni_attenuation = 1.2
		root.add_child(l)


# ------------------------------------------------------------------ small details

## A static decoration. `collider` is the size in the model's own axes (x width,
## y height, z depth), standing on `pos`.
static func _d(root: Node3D, model_name: String, pos: Vector3, yaw: float, collider: Vector3 = Vector3.ZERO, rot_x: float = 0.0) -> Node3D:
	var p := Art.model(model_name)
	p.position = pos
	p.rotation = Vector3(rot_x, yaw, 0)
	root.add_child(p)
	if collider != Vector3.ZERO:
		var b := Basis(Vector3.UP, yaw)
		Art.solid(root, pos + Vector3(0, collider.y * 0.5, 0), collider, null, b, false)
	return p


## A paper notice / poster with text, glued to a wall. `yaw` = direction it faces.
static func _poster(root: Node3D, pos: Vector3, yaw: float, size: Vector2, text: String, paper: Color, ink: Color, font_size: int = 22, tilt: float = 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation = Vector3(0, yaw, tilt)
	root.add_child(holder)
	Art.mesh_box(holder, Vector3.ZERO, Vector3(size.x, size.y, 0.01), Art.flat(paper, 0.9))
	var l := Art.label(holder, Vector3(0, 0, 0.0065), text, font_size, ink, false)
	l.outline_size = 0
	# as big as asked for, or as big as fits the paper (drawn at three times the size: it's read up close)
	var px := 0.004 / 3.0
	var room := size * 0.88 / px
	var fs := font_size * 3
	while fs > 18:
		var need := l.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, room.x, fs, -1,
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		if need.x <= room.x and need.y <= room.y:
			break
		fs -= 1
	l.font_size = fs
	l.pixel_size = px
	l.width = room.x
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return holder


static func _details(root: Node3D, m: Dictionary) -> void:
	var y := FLOOR2
	var fr: Dictionary = m["flat_reg"]
	var lr: Dictionary = m["lobby_reg"]
	# ---- street ----
	Cars.parked(root, "car", Color("#7FC8A9"), Vector3(-8.2, 0, 4.5), -PI / 2 + 0.06)
	Cars.parked(root, "car_sedan", Color("#FF8FB1"), Vector3(12.6, 0, 14.1), PI / 2)
	# manholes + puddles
	for p in [Vector3(-3.0, 0.004, 12.0), Vector3(6.5, 0.004, 11.5)]:
		var mh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 40
		cm.rings = 1
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 0.01
		mh.mesh = cm
		mh.material_override = Art.flat(Color("#3A3D44"), 0.5, 0.6)
		mh.position = p
		root.add_child(mh)
	for p in [Vector3(-2.0, 0.003, 6.8), Vector3(5.2, 0.003, 15.0), Vector3(-9.0, 0.003, 11.0)]:
		var pd := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.radial_segments = 32
		cm2.rings = 1
		cm2.top_radius = 0.8
		cm2.bottom_radius = 0.8
		cm2.height = 0.004
		pd.mesh = cm2
		pd.scale = Vector3(1.0, 1.0, 0.55)
		pd.rotation.y = p.x
		pd.material_override = Art.flat(Color(0.25, 0.3, 0.38), 0.02, 0.3)
		pd.position = p
		root.add_child(pd)
	# crosswalk
	for i in 11:
		Art.mesh_box(root, Vector3(-3.0, 0.006, 4.0 + i * 1.05), Vector3(2.6, 0.01, 0.5), Art.flat(Color("#F2EEE3"), 0.6))
	# posters on the building
	for e in [[fr, Vector3(-8.72, 1.75, 0.006), Vector2(0.72, 0.95), "MOVERS WANTED!\nNo experience needed.\n(Obviously.)\nCall Fragile Movers Inc.", "#FFD23F", "#1B1F3B", 26, 0.04],
			[fr, Vector3(-8.06, 1.35, 0.006), Vector2(0.46, 0.5), "LOST:\nMy will to carry things", "#FFFDF4", "#C1272D", 24, -0.06],
			[fr, Vector3(-11.45, 1.5, 0.006), Vector2(0.55, 0.75), "BAND\nTONIGHT\nThe Pivots\n(we only know one song)", "#FF8FC7", "#1B1F3B", 22, 0.05],
			[lr, Vector3(1.75, 1.75, 0.006), Vector2(0.7, 0.55), "NO PARKING\n(except trucks)\n(except YOUR truck)", "#FFFFFF", "#C1272D", 22, 0.0]]:
		_hung(e[0], _poster(root, e[1], 0.0, e[2], e[3], Color(e[4]), Color(e[5]), e[6], e[7]))
	var graffiti := Art.label(root, Vector3(3.35, 2.05, 0.008), "PIVOT!!", 330, Color("#2EA8C9"), false)
	graffiti.pixel_size = 0.0016
	graffiti.outline_size = 34
	graffiti.outline_modulate = Color("#F4F1EA")
	graffiti.rotation.z = 0.1
	# flower boxes under the lit windows
	for x in [-10.0, -7.0]:
		Art.mesh_box(root, Vector3(x, 4.13, 0.19), Vector3(1.24, 0.17, 0.2), Art.flat(Color("#8C5A3C"), 0.7))
		for k in 5:
			var fl := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radial_segments = 12
			sm.rings = 6
			sm.radius = 0.09
			sm.height = 0.18
			fl.mesh = sm
			fl.material_override = Art.flat([Color("#FF6B9A"), Color("#FFD23F"), Color("#E63946"), Color("#F4F1EA")][k % 4], 0.6)
			fl.position = Vector3(x - 0.5 + k * 0.25, 4.26, 0.19)
			root.add_child(fl)

	# ---- lobby ----
	_d(root, "doormat_lobby", Vector3(0, 0.002, -1.0), 0.0)
	_d(root, "notice_board", Vector3(4.97, 1.55, -5.6), PI / 2)
	_d(root, "wall_clock", Vector3(-0.35, 2.45, -8.48), PI)
	_poster(root, Vector3(-0.35, 2.14, -8.482), 0.0, Vector2(0.3, 0.07), "(stopped in 1997)", Color("#C9A24A"), Color("#3A2A10"), 14, 0.0)
	_d(root, "shoes", Vector3(-4.4, 0, -2.5), 0.3)
	_d(root, "photo_frames", Vector3(-4.97, 1.6, -6.2), -PI / 2)
	for p in [[Vector3(-0.95, 1.2, -0.33), 0.0], [Vector3(-4.97, 1.2, -4.4), -PI / 2], [Vector3(4.97, 1.2, -1.6), PI / 2]]:
		var sw := _d(root, "light_switch", p[0], p[1])
		if p[1] == 0.0:
			_hung(lr, sw)
	_poster(root, Vector3(2.27, 1.62, -8.482), 0.0, Vector2(0.44, 0.36), "PLEASE do not\nmove furniture\non the stairs\n- Management", Color("#FFFFFF"), Color("#1B1F3B"), 18, 0.03)

	# ---- stairs ----
	_poster(root, Vector3(4.99, 2.35, -9.6), -PI / 2, Vector2(0.5, 0.35), "Only 2 more\nfloors!\n(lie)", Color("#BFE3FF"), Color("#1B1F3B"), 20, -0.05)
	_d(root, "plant", Vector3(0.45, 1.6, -14.6), 0.5)

	# ---- corridor ----
	_d(root, "doormat_karen", Vector3(-1.6, y + 0.002, -5.0), PI)
	_poster(root, Vector3(-1.6, y + 1.55, -4.535), PI, Vector2(0.42, 0.34), "NO SOLICITORS\nNO MOVERS\nNO FUN", Color("#FFFDF4"), Color("#C1272D"), 20, 0.0)
	_d(root, "shoes", Vector3(-0.5, y, -4.75), PI)
	_d(root, "doormat_higgins", Vector3(-4.45, y + 0.002, -6.5), -PI / 2)
	City._knockable({"root": root}, "plant", Vector3(2.2, y, -8.1), 1.3, Vector3(0.42, 0.85, 0.42), 60.0)
	_d(root, "light_switch", Vector3(-4.97, y + 1.2, -5.5), -PI / 2)
	_d(root, "extinguisher", Vector3(2.45, y, -6.0), PI / 2)

	# ---- Mrs. Higgins' flat ----
	_d(root, "armchair", Vector3(-10.7, y, -2.0), PI / 2 + 0.3, Vector3(0.9, 0.9, 0.85))
	_d(root, "bookshelf", Vector3(-7.1, y, -9.82), PI, Vector3(1.1, 1.95, 0.34))
	_d(root, "grandfather_clock", Vector3(-9.8, y, -9.82), PI, Vector3(0.5, 2.1, 0.3))
	City._knockable({"root": root}, "coffee_table", Vector3(-8.4, y, -1.4), 0.0, Vector3(1.0, 0.47, 0.55), 60.0)
	City._knockable({"root": root}, "coat_rack", Vector3(-5.6, y, -8.2), 0.0, Vector3(0.35, 1.8, 0.35), 60.0)
	City._knockable({"root": root}, "cat_tree", Vector3(-5.8, y, -2.4), 0.4, Vector3(0.6, 1.1, 0.6), 60.0)
	for x in [-10.0, -7.0]:
		_d(root, "curtains", Vector3(x, y, -0.42), 0.0)
	_d(root, "photo_frames", Vector3(-11.97, y + 1.6, -2.4), -PI / 2)
	_d(root, "photo_frames", Vector3(-11.97, y + 1.7, -7.6), -PI / 2)
	_d(root, "light_switch", Vector3(-5.33, y + 1.2, -7.6), PI / 2)
	Art.label(root, Vector3(-5.315, y + 2.6, -6.5), "HOME SWEET HOME\n(shoes off!)", 22, Color("#C2467F"), false).rotation.y = -PI / 2


# ------------------------------------------------------------------ the lived-in interior

## A strip on an axis-aligned wall: from `a` to `b` along the wall face, `n` points into the
## room, heights y0..y1, standing `depth` off the wall.
static func _strip(root: Node3D, a: Vector3, b: Vector3, n: Vector3, y0: float, y1: float, depth: float, mat: Material) -> void:
	var c := (a + b) * 0.5 + n * (depth * 0.5)
	c.y = (y0 + y1) * 0.5
	var along := absf(b.x - a.x) + absf(b.z - a.z)
	var size := Vector3(along, y1 - y0, depth) if absf(n.z) > 0.5 else Vector3(depth, y1 - y0, along)
	Art.mesh_box(root, c, size, mat, Basis(), 0.0 if depth < 0.03 else -1.0)


## Painted lower wall with a wooden rail on top and a skirting board, on a straight wall.
static func _wainscot(root: Node3D, a: Vector3, b: Vector3, n: Vector3, y0: float, h: float, paint: Material, rail: Material, skirt: Material) -> void:
	var in3 := (b - a).normalized() * 0.003   # (its ends stay clear of the next wall's)
	_strip(root, a + in3, b - in3, n, y0, y0 + h, 0.02, paint)
	_strip(root, a, b, n, y0 + h - 0.03, y0 + h + 0.035, 0.045, rail)
	_strip(root, a, b, n, y0, y0 + 0.13, 0.035, skirt)


## A flat four-cornered patch of paint on a wall (for the walls along the stairs), seen from both sides.
static func _quad(root: Node3D, pts: Array, n: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]]:
		var side := n if tri == [0, 1, 2] or tri == [0, 2, 3] else -n
		for k in tri:
			st.set_normal(side)
			st.add_vertex(pts[k] + n * 0.012)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)


## The wooden rail on top of a sloping patch of paint, from `a` to `b` (both on the wall face).
static func _slope_rail(root: Node3D, a: Vector3, b: Vector3, n: Vector3, mat: Material) -> void:
	var d := b - a
	var basis := Basis(Quaternion(Vector3.BACK, d.normalized()))
	Art.mesh_box(root, (a + b) * 0.5 + n * 0.022, Vector3(0.045, 0.065, d.length()), mat, basis)


## A round rod from a to b (handrails, pipes).
static func _rod(root: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 12
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	root.add_child(mi)
	return mi


## A smoke detector on the ceiling; its little red light blinks every couple of seconds.
static func _smoke_detector(root: Node3D, pos: Vector3) -> void:
	var cm := CylinderMesh.new()
	cm.radial_segments = 24
	cm.rings = 1
	cm.top_radius = 0.075
	cm.bottom_radius = 0.065
	cm.height = 0.035
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Art.flat(Color("#F4F1EA"), 0.5)
	mi.position = pos - Vector3(0, 0.018, 0)
	root.add_child(mi)
	var sm := SphereMesh.new()
	sm.radial_segments = 12
	sm.rings = 6
	sm.radius = 0.008
	sm.height = 0.016
	var led := MeshInstance3D.new()
	led.mesh = sm
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() {\n\tfloat on = step(0.93, fract(TIME * 0.45));\n\tALBEDO = mix(vec3(0.3, 0.04, 0.04), vec3(1.0, 0.12, 0.1), on);\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	led.material_override = mat
	led.position = pos + Vector3(0.04, -0.038, 0)
	root.add_child(led)


## A marker scribble on a wall. `yaw` turns the text to face out of the wall.
static func _scribble(root: Node3D, pos: Vector3, yaw: float, text: String, size: int, col: Color, tilt: float = 0.0) -> Label3D:
	var l := Art.label(root, pos, text, size, col, false)
	l.outline_size = 0
	l.rotation = Vector3(0, yaw, tilt)
	return l


static func _interior(root: Node3D, m: Dictionary) -> void:
	var y := FLOOR2
	var sage := Art.holed(Art.flat(Color("#8DB8A6"), 0.75))
	var rail := Art.holed(Art.flat(Color("#6E3B23"), 0.5))
	var skirt := Art.holed(Art.flat(Color("#5A3420"), 0.55))
	var cream := Art.flat(Color("#EDE6D6"), 0.5)
	var panel := Art.flat(Color("#9C6B47"), 0.6)
	var E := Vector3.RIGHT
	var W := Vector3.LEFT
	var N := Vector3.FORWARD  # -z
	var S := Vector3.BACK     # +z

	# ---------------- lobby: sage-green lower walls, a wooden rail, cornice
	_wainscot(root, Vector3(-5, 0, -8.5), Vector3(-5, 0, -3.6), E, 0.0, 1.0, sage, rail, skirt)
	_wainscot(root, Vector3(-5, 0, -2.25), Vector3(-5, 0, -0.3), E, 0.0, 1.0, sage, rail, skirt)
	_wainscot(root, Vector3(5, 0, -8.5), Vector3(5, 0, -0.3), W, 0.0, 1.0, sage, rail, skirt)
	_wainscot(root, Vector3(-5, 0, -8.5), Vector3(-2.85, 0, -8.5), S, 0.0, 1.0, sage, rail, skirt)
	_wainscot(root, Vector3(-1.15, 0, -8.5), Vector3(2.6, 0, -8.5), S, 0.0, 1.0, sage, rail, skirt)
	_wainscot(root, Vector3(-5, 0, -0.32), Vector3(-0.85, 0, -0.32), N, 0.0, 1.0, sage, rail, skirt)
	_wainscot(root, Vector3(0.85, 0, -0.32), Vector3(5, 0, -0.32), N, 0.0, 1.0, sage, rail, skirt)
	for w in [[Vector3(-5, 0, -8.5), Vector3(-5, 0, -0.3), E], [Vector3(5, 0, -8.5), Vector3(5, 0, -0.3), W],
			[Vector3(-5, 0, -8.5), Vector3(2.6, 0, -8.5), S], [Vector3(-5, 0, -0.32), Vector3(5, 0, -0.32), N]]:
		_strip(root, w[0], w[1], w[2], 2.92, 3.0, 0.07, cream)
	# a runner up to the stairs, letters under the mailboxes
	Art.mesh_box(root, Vector3(3.8, 0.005, -5.5), Vector3(1.4, 0.008, 5.8), Art.flat(Color("#E9C46A"), 0.95))
	Art.mesh_box(root, Vector3(3.8, 0.009, -5.5), Vector3(1.15, 0.008, 5.55), Art.flat(Color("#9B2C2C"), 0.95))
	var paper := Art.flat(Color("#FFFDF4"), 0.9)
	for k in 6:
		var lp := Vector3(4.35 - 0.12 * (k % 3), 0.013 + 0.002 * k, -2.75 - 0.22 * k + 0.05 * (k % 2))
		Art.mesh_box(root, lp, Vector3(0.22, 0.004, 0.11), paper, Basis(Vector3.UP, 0.4 + k * 0.9))
	# the concierge desk (back in 5 minutes since 2009), a stroller, a big plant
	_d(root, "concierge_desk", Vector3(-3.95, 0, -6.6), -PI / 2, Vector3(1.7, 1.15, 0.72))
	City._knockable({"root": root}, "stroller", Vector3(-4.35, 0, -4.75), 0.0, Vector3(0.6, 1.0, 1.0), 60.0)
	City._knockable({"root": root}, "plant", Vector3(-0.85, 0, -8.05), 0.7, Vector3(0.42, 0.85, 0.42), 60.0)
	# the elevator is taped shut
	var tape := Art.flat(Color("#FFD23F"), 0.5)
	for s in [-1.0, 1.0]:
		var tb := Basis(Vector3.BACK, s * 0.62)
		Art.mesh_box(root, Vector3(-2.0, 1.1, -8.405 + 0.004 * s), Vector3(1.95, 0.1, 0.006), tape, tb)
		var tl := Art.label(root, Vector3(-2.0, 1.1, -8.398 + 0.004 * s), "DO NOT USE · DO NOT USE", 13, Color("#1B1F3B"), false)
		tl.outline_size = 0
		tl.rotation.z = s * 0.62
	_hung(m["lobby_reg"], _d(root, "exit_sign", Vector3(0, 2.96, -0.32), 0.0))
	_hung(m["lobby_reg"], _d(root, "intercom", Vector3(-1.12, 1.4, 0.0), PI))
	for p in [[Vector3(-5.0, 2.0, -7.6), -PI / 2], [Vector3(-5.0, 2.0, -5.6), -PI / 2], [Vector3(5.0, 2.1, -4.3), PI / 2], [Vector3(5.0, 2.1, -8.0), PI / 2]]:
		_d(root, "wall_sconce", p[0], p[1])
	_poster(root, Vector3(4.993, 1.7, -7.1), -PI / 2, Vector2(0.46, 0.6), "TENANT OF\nTHE MONTH\n\nMR. WHISKERS\n(the cat)\n12 months running", Color("#FFF3C4"), Color("#1B1F3B"), 20, 0.02)
	_smoke_detector(root, Vector3(1.0, 3.0, -4.5))

	# ---------------- stairwell: the paint follows the flights up, handrails, a pipe, scribbles
	var lo := 1.0  # paint height above the steps
	# flight A (east wall, and the divider's east face)
	for f in [[5.0, W], [2.6, E]]:
		var x: float = f[0]
		_quad(root, [Vector3(x, 0, -8.5), Vector3(x, 1.6, -12.5), Vector3(x, 1.6 + lo, -12.5), Vector3(x, lo, -8.5)], f[1], sage)
		_slope_rail(root, Vector3(x, lo, -8.5), Vector3(x, 1.6 + lo, -12.5), f[1], rail)
	# flight B (west wall, and the divider's west face)
	for f in [[0.0, E], [2.4, W]]:
		var x: float = f[0]
		_quad(root, [Vector3(x, 1.6, -12.5), Vector3(x, 3.2, -8.5), Vector3(x, 3.2 + lo, -8.5), Vector3(x, 1.6 + lo, -12.5)], f[1], sage)
		_slope_rail(root, Vector3(x, 1.6 + lo, -12.5), Vector3(x, 3.2 + lo, -8.5), f[1], rail)
	# the landing: east, north (behind the window), west, and the end of the divider
	_wainscot(root, Vector3(5, 0, -12.5), Vector3(5, 0, -15), W, 1.6, lo, sage, rail, skirt)
	_wainscot(root, Vector3(0, 0, -15), Vector3(0, 0, -12.5), E, 1.6, lo, sage, rail, skirt)
	var wx0 := STAIR_WINDOW.x - WIN.x * 0.5
	var wx1 := STAIR_WINDOW.x + WIN.x * 0.5
	_wall(root, Vector3(0.003, 1.6, -15.0), Vector3(4.997, 1.6 + lo, -14.98),
		[Rect2(wx0, STAIR_WINDOW.y - WIN.y * 0.5, WIN.x, WIN.y)], sage)
	_strip(root, Vector3(0, 0, -15), Vector3(5, 0, -15), S, 1.6, 1.73, 0.035, skirt)
	for seg in [[0.0, wx0 - 0.02], [wx1 + 0.02, 5.0]]:
		_strip(root, Vector3(seg[0], 0, -15), Vector3(seg[1], 0, -15), S, 1.6 + lo - 0.03, 1.6 + lo + 0.035, 0.045, rail)
	_strip(root, Vector3(2.4, 0, -12.5), Vector3(2.6, 0, -12.5), N, 1.6, 1.6 + lo, 0.02, sage)
	# handrails on brackets along the outer walls
	var brass := Art.flat(Color("#C9A24A"), 0.3, 0.8)
	var hr := Art.flat(Color("#7A4A2A"), 0.45)
	for f in [[4.93, -8.5, 0.0, -12.5, 1.6], [0.07, -12.5, 1.6, -8.5, 3.2]]:
		var a := Vector3(f[0], f[2] + 0.92, f[1])
		var b := Vector3(f[0], f[4] + 0.92, f[3])
		_rod(root, a, b, 0.032, hr)
		for t in [0.12, 0.5, 0.88]:
			var p: Vector3 = a.lerp(b, t)
			var wall_x: float = 5.0 if f[0] > 2.0 else 0.0
			_rod(root, Vector3(wall_x, p.y - 0.07, p.z), p - Vector3(0, 0.03, 0), 0.012, brass)
	# a heating pipe up the corner, a fuse box, sconces by the window
	var pipe := Art.flat(Color("#E6E2DA"), 0.4, 0.2)
	_rod(root, Vector3(4.86, 0.0, -14.86), Vector3(4.86, 6.6, -14.86), 0.045, pipe)
	for k in 4:
		_rod(root, Vector3(5.0, 0.8 + k * 1.6, -14.86), Vector3(4.86, 0.8 + k * 1.6, -14.86), 0.012, brass)
	_d(root, "fuse_box", Vector3(0.0, 3.05, -14.1), -PI / 2)
	for x in [1.0, 4.0]:
		_d(root, "wall_sconce", Vector3(x, 3.75, -15.0), PI)
	_smoke_detector(root, Vector3(2.5, 6.6, -10.4))
	# scribbles (the building's real history)
	_scribble(root, Vector3(0.032, 2.25, -13.35), PI / 2, "KEVIN WAS HERE", 26, Color("#2E5BBA"), 0.06)
	_scribble(root, Vector3(4.968, 2.05, -13.7), -PI / 2, "GARY + LINDA\n4EVER", 24, Color("#D62828"), -0.05)
	Art.mesh_box(root, Vector3(4.966, 1.96, -13.7), Vector3(0.004, 0.012, 0.42), Art.flat(Color("#1B1F3B"), 0.8), Basis(Vector3.RIGHT, 0.1))
	_scribble(root, Vector3(4.968, 2.15, -10.6), -PI / 2, "COUCHES DROPPED\nON THESE STAIRS:\nIIII IIII IIII II", 20, Color("#1B1F3B"), 0.03)
	var plaque := Art.mesh_box(root, Vector3(4.99, 2.95, -14.3), Vector3(0.01, 0.16, 0.34), brass)
	plaque.name = "Plaque"
	_scribble(root, Vector3(4.982, 2.95, -14.3), -PI / 2, "FLOOR 1 1/2", 18, Color("#3A2A10"))

	# ---------------- corridor: wood panelling, door 3B, Karen's camera
	_wainscot(root, Vector3(-5, y, -8.5), Vector3(-1.45, y, -8.5), S, y, 1.0, panel, skirt, skirt)
	_wainscot(root, Vector3(-0.13, y, -8.5), Vector3(0, y, -8.5), S, y, 1.0, panel, skirt, skirt)
	_wainscot(root, Vector3(-5, y, -4.5), Vector3(-3.3, y, -4.5), N, y, 1.0, panel, skirt, skirt)
	_wainscot(root, Vector3(-2.0, y, -4.5), Vector3(2.6, y, -4.5), N, y, 1.0, panel, skirt, skirt)
	_wainscot(root, Vector3(2.6, y, -8.5), Vector3(2.6, y, -4.5), W, y, 1.0, panel, skirt, skirt)
	_wainscot(root, Vector3(-5, y, -8.5), Vector3(-5, y, -7.3), E, y, 1.0, panel, skirt, skirt)
	_wainscot(root, Vector3(-5, y, -5.7), Vector3(-5, y, -4.5), E, y, 1.0, panel, skirt, skirt)
	_d(root, "door_leaf", Vector3(-0.25, y, -8.47), PI)
	for jx in [-1.38, -0.2]:
		Art.mesh_box(root, Vector3(jx, y + 1.1, -8.46), Vector3(0.1, 2.2, 0.06), m["trim"])
	Art.mesh_box(root, Vector3(-0.79, y + 2.2, -8.46), Vector3(1.28, 0.1, 0.06), m["trim"])
	Art.label(root, Vector3(-0.79, y + 2.42, -8.485), "3B", 32, Color("#FFFFFF"), false)
	_d(root, "door_sign_sleep", Vector3(-0.79, y + 1.45, -8.435), PI)
	_d(root, "security_cam", Vector3(-1.75, y + 2.55, -4.5), -0.6)
	_d(root, "umbrella_stand", Vector3(-3.6, y, -4.78), 0.3)
	_d(root, "exit_sign", Vector3(2.6, y + 2.78, -7.9), PI / 2)
	_d(root, "wall_sconce", Vector3(0.9, y + 1.95, -4.5), 0.0)
	_d(root, "wall_sconce", Vector3(-2.8, y + 1.95, -8.5), PI)
	_poster(root, Vector3(0.35, y + 1.7, -4.507), PI, Vector2(0.48, 0.48), "NEIGHBOURHOOD\nWATCH\n\nKaren is\nwatching.", Color("#FFFFFF"), Color("#1B1F3B"), 20, 0.0)
	_poster(root, Vector3(-3.95, y + 1.6, -4.507), PI, Vector2(0.48, 0.42), "QUIET HOURS\n22:00 - 07:00\n(and also all\nthe other hours)", Color("#FFFDF4"), Color("#C1272D"), 19, -0.03)
	_smoke_detector(root, Vector3(-1.0, 6.2, -6.5))

	# ---------------- Apt 9: a kitchenette, a cuckoo clock, porcelain cats, a cat bed
	_d(root, "kitchenette", Vector3(-11.05, y, -9.69), PI, Vector3(1.75, 0.92, 0.6))
	_d(root, "cuckoo_clock", Vector3(-11.99, y + 2.05, -6.4), -PI / 2)
	_d(root, "embroidery", Vector3(-11.99, y + 1.95, -8.45), -PI / 2)
	_d(root, "cat_shelf", Vector3(-8.5, y + 1.75, -0.31), 0.0)
	_d(root, "mirror_oval", Vector3(-5.31, y + 1.65, -3.6), PI / 2)
	_d(root, "wall_calendar", Vector3(-6.0, y + 1.55, -9.99), PI)
	_d(root, "cat_bed", Vector3(-11.4, y, -3.45), 0.6)
	var white := Art.flat(Color("#F4F1EA"), 0.45)
	for w in [[Vector3(-12, y, -10), Vector3(-12, y, -0.3), E], [Vector3(-12, y, -10), Vector3(-5.3, y, -10), S],
			[Vector3(-12, y, -0.32), Vector3(-5.3, y, -0.32), N], [Vector3(-5.3, y, -10), Vector3(-5.3, y, -7.35), W],
			[Vector3(-5.3, y, -5.65), Vector3(-5.3, y, -0.3), W]]:
		_strip(root, w[0], w[1], w[2], y, y + 0.13, 0.035, white)
		_strip(root, w[0], w[1], w[2], y + 2.92, y + 3.0, 0.07, white)
	# window sills with a couple of pots each
	var pot := Art.flat(Color("#C96F4A"), 0.8)
	var leaf := Art.flat(Color("#4C9A4F"), 0.7)
	for x in [-10.0, -7.0]:
		Art.mesh_box(root, Vector3(x, y + 0.88, -0.41), Vector3(1.3, 0.04, 0.22), white)
		for dx in [-0.28, 0.24]:
			_rod(root, Vector3(x + dx, y + 0.9, -0.42), Vector3(x + dx, y + 1.02, -0.42), 0.06, pot)
			var lf := MeshInstance3D.new()
			var lsm := SphereMesh.new()
			lsm.radial_segments = 12
			lsm.rings = 6
			lsm.radius = 0.085
			lsm.height = 0.13
			lf.mesh = lsm
			lf.material_override = leaf
			lf.position = Vector3(x + dx, y + 1.08, -0.42)
			root.add_child(lf)
	_smoke_detector(root, Vector3(-7.0, 6.2, -7.8))
