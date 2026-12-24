## The sea, and the islands round Pivot City. The main island gets a waterfront: the port to
## the north (cranes, containers, the ferry berth), a beach to the south, the railway station
## to the east with a bridge over the water, and the airport to the west. Across the water are
## three more towns, each with its own look:
##   Crate Island (east, over the rail bridge): docks, warehouses, brick lofts, row houses.
##   Clamshell Cove (north, by boat): a fishing village, a lighthouse, clapboard houses.
##   Palm Isle (south, by plane): a resort, stucco villas, palm trees and an airstrip.
## Everything here comes from random streams of its own, so the city stays exactly as it was.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
const Solids = preload("res://scripts/solids.gd")
const Smash = preload("res://scripts/smash.gd")
const Cars = preload("res://scripts/cars.gd")
const Sea = preload("res://scripts/sea.gd")
const Skins = preload("res://scripts/skins.gd")

const SEA_Y := -1.2        # the water's surface (quays and streets are at 0)
const FLOOR_Y := -9.0      # the sea floor (whatever sinks ends up here)
const RAIL_Z := 105.3      # the railway runs east along this line
const RAIL_Y := 0.0
const PLATFORM_Y := 1.1    # station platforms: level with the boxcar's floor
const BERTH_X := 60.0      # the ferry's berth, in the city and in the Cove
const BERTH_OFF := 4.6     # the ship's middle, out from the quay's edge
const SHORE_W := 26.0

## The islands: their land, and their street grids (road centre lines).
const CRATE := Rect2(583.0, -20.0, 250.0, 250.0)
const CRATE_XS := [664.0, 728.0, 792.0]
const CRATE_ZS := [-6.0, 58.0, 122.0, 186.0]
const COVE := Rect2(-60.0, 770.0, 260.0, 170.0)
const COVE_XS := [-40.0, 24.0, 88.0, 152.0]
const COVE_ZS := [786.0, 850.0, 914.0]
const PALM := Rect2(-430.0, -900.0, 320.0, 380.0)
const PALM_XS := [-268.0, -204.0, -140.0]
const PALM_ZS := [-860.0, -796.0, -732.0, -668.0, -604.0]
const AIRPORT := Rect2(-420.0, -120.0, 194.0, 450.0)
const RUNWAY_X := -330.0

const SHOPS_CRATE := [["CRATE EXPECTATIONS", "crates, mostly"], ["ROPE-A-DOPE", "rope and more rope"], ["FORK IT OVER", "forklift hire"],
	["THE RUSTY ANCHOR", "pub"], ["PALLET CLEANSER", "juice bar"], ["CONTAINER STORE", "it's just one container"],
	["WELD DONE", "metal works"], ["DOCK & ROLL", "records"]]
const SHOPS_COVE := [["THE CODFATHER II", "fish & chips"], ["OH MY COD", "fishmonger"], ["SHELL OUT", "souvenirs"],
	["KNOT TODAY", "sailing school"], ["CLAMMY'S", "chowder"], ["HOOK, LINE & SINKER", "tackle shop"],
	["SEA YOU LATER", "boat taxi"], ["THE SALTY DOG", "groomer"]]
const SHOPS_PALM := [["COCO LOCO", "smoothies"], ["SANDY CLAWS", "crab shack"], ["SUNNY SIDE", "brunch"],
	["PALM READER", "fortunes & sunscreen"], ["TAN-TASTIC", "beach shop"], ["SHORE THING", "surf hire"],
	["BIKINI ATOLL", "swimwear"], ["THE DRY DOCK", "cocktails"]]
const STREETS_CRATE := ["Pallet Row", "Forklift Ln", "Shipping Ct"]
const STREETS_COVE := ["Barnacle Rd", "Chowder Ln", "Lobster Pot Way"]
const STREETS_PALM := ["Coconut Dr", "Flip-Flop Ln", "Sunburn Blvd", "Hammock Way"]
const CONTAINER_COLS := ["#C0392B", "#2E5AAC", "#2A9D8F", "#E9C46A", "#3E7D5A", "#E76F51", "#8D99AE", "#B5651D"]

static var _water_mat: ShaderMaterial = null
static var _box_mesh: Mesh = null
static var _coconut: SphereMesh = null


## Everything here, in order. `c` is the city's build dictionary (City.build).
static func build(c: Dictionary) -> void:
	var keep := {}
	for k in ["rng", "town", "shops", "shop_i"]:
		keep[k] = c.get(k)
	# the waterfront has its own random stream too (the city's carries on afterwards)
	var wrng := RandomNumberGenerator.new()
	wrng.seed = 1357
	c["rng"] = wrng
	c["transport"] = {}
	c["isle_houses"] = {}
	c["main_houses"] = c["houses"].size()   # the jobs' house numbers only count the city's
	c["isle_blocks"] = []
	_sea(c)
	Net.step(0.278)
	_main_coast(c)
	Net.step(0.286)
	_port(c)
	Net.step(0.294)
	_beach(c)
	Net.step(0.302)
	_station(c)
	Net.step(0.310)
	_airport(c)
	Net.step(0.318)
	_crate_island(c)
	Net.step(0.326)
	_cove(c)
	Net.step(0.334)
	_palm_isle(c)
	Net.step(0.342)
	_greens(c)
	for k in keep:
		if keep[k] == null:
			c.erase(k)
		else:
			c[k] = keep[k]
	c.erase("h_max")


# ------------------------------------------------------------------ the coast

## All the land there is (for the sea's chart: run tools/coast_bake.gd after changing any of it).
static func lands() -> Array:
	return [_main(), AIRPORT, CRATE, COVE, PALM]


static func _main() -> Rect2:
	var a := Vector2(City.ROAD_X[0] - 60.0, City.ROAD_Z[0] - 60.0)
	return Rect2(a, Vector2(City.ROAD_X[City.ROAD_X.size() - 1] + 60.0, City.ROAD_Z[City.ROAD_Z.size() - 1] + 60.0) - a)


## The edges that are beaches: [from, to].
static func beaches() -> Array:
	var out: Array = []
	var m := _main()
	out.append([m.position, Vector2(m.end.x, m.position.y)])
	out.append([Vector2(COVE.position.x, COVE.end.y), COVE.position])
	out.append([COVE.end, Vector2(COVE.position.x, COVE.end.y)])
	out.append([Vector2(COVE.end.x, COVE.position.y), COVE.end])
	out.append([PALM.position, Vector2(PALM.end.x, PALM.position.y)])
	out.append([Vector2(PALM.end.x, PALM.position.y), PALM.end])
	out.append([PALM.end, Vector2(PALM.position.x, PALM.end.y)])
	out.append([Vector2(PALM.position.x, PALM.end.y), PALM.position])
	return out


## Shallow turquoise water with sandbars and coral: [round what, how far out, its noise].
static func lagoons() -> Array:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.009
	return [[PALM, 130.0, n]]


# ------------------------------------------------------------------ helpers

## Land: a slab from below the waterline up to the street, `m` on top.
static func _land(c: Dictionary, r: Rect2, m: Material) -> void:
	Art.block(c["root"], Vector3(r.position.x, -4.0, r.position.y), Vector3(r.end.x, 0.0, r.end.y), m)


## A quay along one edge: a concrete wall down into the water with a granite edge on top,
## bollards and black rubber fenders. `a`..`b` along the edge, `n` the way out to sea.
static func _quay(c: Dictionary, a: Vector3, b: Vector3, n: Vector3, bollards: bool = true, skip_x: float = INF) -> void:
	var root: Node3D = c["root"]
	var along := b - a
	var length := along.length()
	var t := along / length
	var mid := (a + b) * 0.5
	var basis := Basis(t, Vector3.UP, t.cross(Vector3.UP))
	var wall := Art.surface("concrete", 3.0, Color(0.78, 0.76, 0.72))
	Art.mesh_box(root, mid + n * 0.2 + Vector3(0, -2.6, 0), Vector3(length, 5.4, 0.4), wall, basis)
	var cap := Art.surface("stone", 1.5, Color(0.86, 0.85, 0.82))
	Art.mesh_box(root, mid + n * 0.05 + Vector3(0, 0.06, 0), Vector3(length, 0.14, 0.7), cap, basis)
	# a dark band of weed and wet at the waterline
	var weed := Art.mesh_box(root, mid + n * 0.41 + Vector3(0, SEA_Y + 0.05, 0), Vector3(length, 0.5, 0.02), Art.flat(Color("#33503F"), 0.9), basis)
	weed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not bollards:
		return
	var iron := Art.flat(Color("#2B2F36"), 0.5, 0.4)
	var rubber := Art.flat(Color("#1A1C20"), 0.9)
	var k := 4.0
	while k < length - 2.0:
		var p := a + t * k
		k += 9.0
		if absf(p.x - skip_x) < 6.0:
			continue
		City._cyl(root, p - n * 0.25 + Vector3(0, 0.38, 0), 0.16, 0.2, 0.62, iron, Basis(), 10)
		City._cyl(root, p - n * 0.25 + Vector3(0, 0.72, 0), 0.24, 0.24, 0.08, iron, Basis(), 10)
		Art.solid(root, p - n * 0.25 + Vector3(0, 0.38, 0), Vector3(0.4, 0.76, 0.4), null, Basis(), false)
		# a fender hanging over the side
		City._cyl(root, p + t * 3.0 + n * 0.62 + Vector3(0, -0.55, 0), 0.3, 0.3, 1.1, rubber, Basis(), 10)


## An invisible wall from `a` to `b` (keeps trucks and people out of the sea). Planes fly
## through them ("sea_wall").
static func _fence(c: Dictionary, a: Vector3, b: Vector3, h: float = 6.0, group: String = "sea_wall") -> StaticBody3D:
	var along := b - a
	var length := along.length()
	if length < 0.1:
		return null
	var t := along / length
	var basis := Basis(t, Vector3.UP, t.cross(Vector3.UP))
	var body := Art.solid(c["root"], (a + b) * 0.5 + Vector3(0, h * 0.5 - 0.5, 0), Vector3(length, h + 1.0, 0.6), null, basis, false)
	if group != "":
		body.add_to_group(group)
	return body


## A railing you can see (on top of an invisible wall), for promenades and bridges.
static func _railing(c: Dictionary, a: Vector3, b: Vector3, col: Color = Color("#F4F1EA")) -> void:
	var root: Node3D = c["root"]
	var along := b - a
	var length := along.length()
	var t := along / length
	var basis := Basis(t, Vector3.UP, t.cross(Vector3.UP))
	var m := Art.flat(col, 0.4, 0.5)
	Art.mesh_box(root, (a + b) * 0.5 + Vector3(0, 1.05, 0), Vector3(length, 0.07, 0.07), m, basis)
	Art.mesh_box(root, (a + b) * 0.5 + Vector3(0, 0.55, 0), Vector3(length, 0.04, 0.04), m, basis)
	var k := 0.0
	while k <= length:
		Art.mesh_box(root, a + t * k + Vector3(0, 0.53, 0), Vector3(0.06, 1.06, 0.06), m)
		k += 2.5


static var _sand_mat: ShaderMaterial = null

## (nothing but sand, whatever the vertices' colours are)
static func _sand() -> Material:
	if _sand_mat == null:
		_sand_mat = ShaderMaterial.new()
		_sand_mat.shader = load("res://shaders/land.gdshader")
		Skins.outfit(_sand_mat)
		var l := float(Skins.layer("stucco"))
		_sand_mat.set_shader_parameter("layers", Vector4(l, l, l, l))
		_sand_mat.set_shader_parameter("tiles", Vector4(3.5, 3.5, 3.5, 3.5))
		for k in ["tint_r", "tint_g", "tint_b", "tint_a"]:
			_sand_mat.set_shader_parameter(k, Color(0.97, 0.88, 0.66))
	return _sand_mat


## The slope of a beach: [out from the land's edge, height]. It starts a bit inland, on top of the
## grass (or the water shows in the joint).
static func _beach_slope() -> Array:
	var w := SHORE_W
	return [[-0.7, 0.03], [w * 0.03, 0.0], [w * 0.3, -0.42], [w * 0.5, -1.05], [w * 0.7, -1.9], [w, -3.2]]


## Two triangles of beach between four points (p0 and p1 are rows of the slope).
static func _beach_quad(st: SurfaceTool, q00: Vector3, q10: Vector3, q01: Vector3, q11: Vector3) -> void:
	for tri in [[q00, q10, q11], [q00, q11, q01]]:
		var v0: Vector3 = tri[0]
		var v1: Vector3 = tri[1]
		var v2: Vector3 = tri[2]
		var nn := (v1 - v0).cross(v2 - v0)
		if nn.length_squared() < 1e-8:
			continue
		nn = nn.normalized()
		var order := [0, 1, 2]
		if nn.y > 0.0:
			# Godot's front faces wind clockwise seen from outside (from above, here)
			order = [0, 2, 1]
		else:
			nn = -nn
		for k in order:
			st.set_normal(nn)
			st.set_color(Color(0, 1, 0, 0))     # (sand, all of it: land.gdshader)
			st.add_vertex(tri[k])


## A sandy shore along an edge: from the street down under the water, wet where the waves
## reach. `ext_a` / `ext_b`: it goes on round the corner at that end to the next shore.
static func _shore(c: Dictionary, a: Vector3, b: Vector3, n: Vector3, ext_a: bool, ext_b: bool) -> void:
	var root: Node3D = c["root"]
	var w := SHORE_W
	var along := b - a
	var length := along.length()
	var t := along / length
	var steps := maxi(2, int(length / 16.0))
	var prof := _beach_slope()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var sa := length * i / steps
		var sb := length * (i + 1) / steps
		for j in prof.size() - 1:
			var h0 := n * float(prof[j][0]) + Vector3(0, float(prof[j][1]), 0)
			var h1 := n * float(prof[j + 1][0]) + Vector3(0, float(prof[j + 1][1]), 0)
			_beach_quad(st, a + t * sa + h0, a + t * sb + h0, a + t * sa + h1, a + t * sb + h1)
	if ext_b:
		# round the corner: the same slope in a quarter circle
		for i in 10:
			var d0 := n * cos(PI * 0.05 * i) + t * sin(PI * 0.05 * i)
			var d1 := n * cos(PI * 0.05 * (i + 1)) + t * sin(PI * 0.05 * (i + 1))
			for j in prof.size() - 1:
				var r0 := maxf(0.0, float(prof[j][0]))
				var r1 := float(prof[j + 1][0])
				var y0 := Vector3(0, float(prof[j][1]), 0)
				var y1 := Vector3(0, float(prof[j + 1][1]), 0)
				_beach_quad(st, b + d0 * r0 + y0, b + d1 * r0 + y0, b + d0 * r1 + y1, b + d1 * r1 + y1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _sand()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	root.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape()
	body.add_child(cs)
	root.add_child(body)
	# a low invisible wall in the shallows, and round the ends that don't go on
	var f := w * 0.42
	_fence(c, a + n * f - t * (f if ext_a else 0.0), b + n * f + t * (f if ext_b else 0.0), 5.0)
	if not ext_a:
		_fence(c, a - n * 0.5, a + n * f, 5.0)
	if not ext_b:
		_fence(c, b - n * 0.5, b + n * f, 5.0)


## A palm tree: a leaning, ringed trunk and a crown of drooping fronds. It snaps like a tree.
static func palm(c: Dictionary, p: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var root: Node3D = c["root"]
	var node := Node3D.new()
	node.position = p
	node.rotation.y = rng.randf() * TAU
	root.add_child(node)
	var bark := Art.flat(Color("#9C7B55"), 0.9)
	var ring := Art.flat(Color("#7F6142"), 0.9)
	var leaf := Art.flat([Color("#4E9A3F"), Color("#5FA845"), Color("#76B84B")][rng.randi() % 3], 0.75)
	var h: float = [5.6, 6.6, 7.6, 8.4][rng.randi() % 4]
	var lean: float = [0.06, 0.12, 0.18][rng.randi() % 3]
	var segs := 7
	for i in segs:
		var k := float(i) / segs
		var y := h * (k + 0.5 / segs)
		var off := Vector3(lean * h * k * k, 0, 0)
		var r := snappedf(lerpf(0.2, 0.13, k), 0.01)
		City._cyl(node, off + Vector3(0, y, 0), r, r + 0.02, h / segs + 0.02, bark if i % 2 == 0 else ring, Basis(Vector3.BACK, -lean * k * 2.0), 8)
	var top := Vector3(lean * h, h, 0)
	if _coconut == null:
		_coconut = SphereMesh.new()
		_coconut.radius = 0.14
		_coconut.height = 0.28
		_coconut.radial_segments = 8
		_coconut.rings = 4
	for k in 3:
		var a := k * TAU / 3.0
		var ball := MeshInstance3D.new()
		ball.mesh = _coconut
		ball.material_override = Art.flat(Color("#5A4128"), 0.7)
		ball.position = top + Vector3(cos(a) * 0.2, -0.25, sin(a) * 0.2)
		node.add_child(ball)
	# fronds: a rib arching out and down from the top, with leaflets all along it
	var fm := _frond_mesh()
	for k in 9:
		var a := k * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var droop := rng.randf_range(0.35, 0.7)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, droop * 0.8)
		var length := 3.6 if k % 2 == 0 else 3.1
		var fr := MeshInstance3D.new()
		fr.mesh = fm
		fr.material_override = leaf
		fr.transform = Transform3D(b.scaled(Vector3.ONE * length), top)
		node.add_child(fr)
	City._fade(node, 260.0)
	var col := Art.solid(root, p + Vector3(0, 1.6, 0), Vector3(0.36, 3.2, 0.36), null, Basis(), false)
	Smash.add("palm", node, col, AABB(Vector3(-1.6, 0.0, -1.6), Vector3(3.2, h + 0.6, 3.2)))
	return node


static var _frond: ArrayMesh = null


## The arch of a frond's rib, 1 m long: out along +z, bending down towards the tip.
static func _rib(t: float) -> Vector3:
	return Vector3(0, -0.3 * t * t, t)


## One palm frond, 1 m long (each palm scales it): a tapering rib and 26 pairs of leaflets,
## longest mid-frond, hanging down in a V. Built with both faces and flat normals, so it reads
## from below as well, and every palm shares it (the city merges them into multimeshes).
static func _frond_mesh() -> ArrayMesh:
	if _frond != null:
		return _frond
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := 14
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var w0 := lerpf(0.04, 0.008, t0)
		var w1 := lerpf(0.04, 0.008, t1)
		var p0 := _rib(t0)
		var p1 := _rib(t1)
		_quad2(st, p0 + Vector3(-w0, 0, 0), p0 + Vector3(w0, 0, 0), p1 + Vector3(w1, 0, 0), p1 + Vector3(-w1, 0, 0))
	var m := 26
	for i in m:
		var t := 0.1 + 0.88 * float(i) / (m - 1)
		var base := _rib(t)
		var along := (_rib(t + 0.02) - base).normalized()
		var l := 0.06 + 0.26 * sin(PI * clampf((t - 0.04) / 0.98, 0.0, 1.0))
		for sx in [-1.0, 1.0]:
			var tip: Vector3 = base + Vector3(sx * l * 0.9, -l * 0.42, l * 0.42)
			var d: Vector3 = tip - base
			var w := clampf(l * 0.16, 0.02, 0.055)
			_quad2(st, base, base + d * 0.38 - along * w, tip, base + d * 0.38 + along * w)
	st.generate_normals()
	_frond = st.commit()
	return _frond


## A quad (a-b-c-d) with a face each way.
static func _quad2(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri in [[a, b, c], [a, c, d], [a, c, b], [a, d, c]]:
		for v in tri:
			st.add_vertex(v)


## A big painted sign on two posts.
static func _sign(c: Dictionary, p: Vector3, face: Vector3, text: String, sub: String, col: Color, w: float = 8.0) -> void:
	var root: Node3D = c["root"]
	var yaw := City._yaw_face(face)
	var b := Basis(Vector3.UP, yaw)
	var post := Art.flat(Color("#55585E"), 0.5, 0.5)
	for sx in [-0.42, 0.42]:
		Art.solid(root, p + b * Vector3(sx * w, 1.4, -0.05), Vector3(0.14, 2.8, 0.11), post, b)
	Art.mesh_box(root, p + b * Vector3(0, 2.9, -0.05), Vector3(w, 1.6, 0.14), Art.flat(col, 0.5), b)
	var l := Art.label(root, p + b * Vector3(0, 3.15, 0.04), text, 80, Color("#FFFFFF"), false)
	l.rotation.y = yaw
	l.outline_size = 10
	City._fade(l, 260.0)
	if sub != "":
		var l2 := Art.label(root, p + b * Vector3(0, 2.55, 0.04), sub, 34, Color("#FFF6E5"), false)
		l2.rotation.y = yaw
		l2.outline_size = 6
		City._fade(l2, 120.0)


## A simple building: walls, a flat roof, windows on the street side, a sign. Trucks (and
## planes) can knock holes in it like any other.
static func _hall(c: Dictionary, r: Rect2, h: float, wall: Material, n: Vector3, sign: String = "", sign_col: Color = Color("#2E5AAC")) -> void:
	var root: Node3D = c["root"]
	var ctr := Vector3(r.get_center().x, 0, r.get_center().y)
	var ring := 3.4 if h < 7.0 else 5.4
	var body := Art.solid(root, ctr + Vector3(0, h * 0.5, 0), Vector3(r.size.x, h, r.size.y), null, Basis(), false)
	City._hull(root, ctr, Vector3(r.size.x, h, r.size.y), wall, ring)
	var reg := City._register(c, body, r, h, "city", wall, n)
	reg.merge({"interior": "terminal", "layout": "hall_and_stock", "behind": "office", "ring": ring})
	City._roof(c, r, h)
	var f := City._facade_base(r, n)
	var t := Vector3(-n.z, 0, n.x)
	var width := absf(Vector3(r.size.x, 0, r.size.y).dot(t))
	City._windows(c, f, t, n, width, h, 1.8 if h < 7.0 else 4.0, false, {"plain": true})
	# glass doors in the middle of it
	var F := Transform3D(Basis(Vector3.UP.cross(-n), Vector3.UP, -n), f)
	var steel := Art.flat(Color("#5A6270"), 0.4, 0.5)
	City._gap(City._lpane(c, F, Vector3(0, 1.3, -0.04), Vector3(2.8, 2.6, 0.05), 0, 1.3, 3.2, 7.0), "door", "glass")
	for dx in [-1.4, 0.0, 1.4]:
		City._shut(City._lbox(c, F, Vector3(dx, 1.3, -0.07), Vector3(0.09, 2.6, 0.05), steel, false))
	City._lbox(c, F, Vector3(0, 2.72, -0.55), Vector3(3.6, 0.12, 1.2), steel, false)
	if sign != "":
		var yaw := City._yaw_face(n)
		var b := Basis(Vector3.UP, yaw)
		Art.mesh_box(root, f + n * 0.12 + Vector3(0, h - 1.0, 0), Vector3(minf(width - 1.0, sign.length() * 0.7 + 1.8), 1.2, 0.16), Art.flat(sign_col, 0.5), b)
		var l := Art.label(root, f + n * 0.22 + Vector3(0, h - 1.0, 0), sign, 96, Color("#FFFFFF"), false)
		l.rotation.y = yaw
		l.outline_size = 10
		City._fade(l, 300.0)


static func _water() -> ShaderMaterial:
	if _water_mat == null:
		_water_mat = Sea.material(ImageTexture.create_from_image(load(Sea.COAST)), Sea.chart_box(lands(), lagoons()))
	return _water_mat


# ------------------------------------------------------------------ the sea

static func _sea(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	# the water: one sheet that goes along with the camera, out past the horizon
	var mi := Sea.sheet(_water())
	mi.position.y = SEA_Y
	root.add_child(mi)
	# the sea floor: whatever goes overboard lands here (items are fished out before that)
	var fl := StaticBody3D.new()
	fl.name = "SeaFloor"
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	fl.add_child(cs)
	fl.position = Vector3(0, FLOOR_Y, 0)
	root.add_child(fl)


# ------------------------------------------------------------------ the main island's edges

static func _main_coast(c: Dictionary) -> void:
	var x0: float = City.ROAD_X[0] - 60.0
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1] + 60.0
	var z0: float = City.ROAD_Z[0] - 60.0
	var z1: float = City.ROAD_Z[City.ROAD_Z.size() - 1] + 60.0
	# quays: north (the port), east (the station), and the west corners beside the airport
	_quay(c, Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, 1), true, BERTH_X)
	_quay(c, Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(1, 0, 0))
	_quay(c, Vector3(x0, 0, z0), Vector3(x0, 0, AIRPORT.position.y), Vector3(-1, 0, 0), false)
	_quay(c, Vector3(x0, 0, AIRPORT.end.y), Vector3(x0, 0, z1), Vector3(-1, 0, 0), false)
	# the walls along the water (gaps: the ferry berth, the rail bridge)
	_fence(c, Vector3(x0, 0, z1), Vector3(BERTH_X - 15.0, 0, z1))
	_fence(c, Vector3(BERTH_X + 15.0, 0, z1), Vector3(x1, 0, z1))
	_fence(c, Vector3(x1, 0, z0), Vector3(x1, 0, RAIL_Z - 3.2))
	_fence(c, Vector3(x1, 0, RAIL_Z + 3.2), Vector3(x1, 0, z1))
	_fence(c, Vector3(x0, 0, z1), Vector3(x0, 0, AIRPORT.end.y))
	_fence(c, Vector3(x0, 0, z0), Vector3(x0, 0, AIRPORT.position.y))
	# railings along the east quay (round the station)
	_railing(c, Vector3(x1 - 0.5, 0, z0 + 2.0), Vector3(x1 - 0.5, 0, RAIL_Z - 4.0))
	_railing(c, Vector3(x1 - 0.5, 0, RAIL_Z + 9.0), Vector3(x1 - 0.5, 0, z1 - 2.0))


## Lawns with trees where the main island's edges were bare tarmac: in the west, with the road to
## the airport and its car park; in the east, with a walk along the quay.
static func _greens(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 8642
	c["rng"] = rng
	c["town"] = "outer"
	var x0: float = City.ROAD_X[0] - 60.0
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1] + 60.0
	var ex0: float = City.ROAD_X[0] - City.HW - City.SW
	var ex1: float = City.ROAD_X[City.ROAD_X.size() - 1] + City.HW + City.SW
	var ez0: float = City.ROAD_Z[0] - City.HW - City.SW
	var ez1: float = City.ROAD_Z[City.ROAD_Z.size() - 1] + City.HW + City.SW
	var lawn := Art.surface("grass", 4.0, Color(0.8, 0.9, 0.7))   # (the airport's, so they join up)
	var I := Transform3D()
	# west: a 12 m road to the apron, with the car park on its north side
	var za := 94.0
	var zb := 106.0
	var lot := Rect2(-223.0, zb, 42.0, 26.0)
	for r in [Rect2(x0, ez0, ex0 - x0, za - ez0), Rect2(x0, lot.end.y, ex0 - x0, ez1 - lot.end.y),
			Rect2(x0, zb, lot.position.x - x0, lot.size.y), Rect2(lot.end.x, zb, ex0 - lot.end.x, lot.size.y)]:
		City._flat(c, r, 0.012, lawn)
	var k := x0 + 4.0
	while k < ex0 - 2.0:
		City._lline(c, I, k, 100.0, 3.0, 0.16, 0.012)
		k += 6.5
	for e in [[(x0 + ex0) * 0.5, za, ex0 - x0], [(x0 + lot.position.x) * 0.5, zb, lot.position.x - x0], [(lot.end.x + ex0) * 0.5, zb, ex0 - lot.end.x]]:
		Art.mesh_box(root, Vector3(e[0], 0.05, e[1]), Vector3(e[2], 0.12, 0.25), c["curb"])
	Art.mesh_box(root, Vector3(lot.get_center().x, 0.05, lot.end.y), Vector3(lot.size.x, 0.12, 0.25), c["curb"])
	for x in [lot.position.x, lot.end.x]:
		Art.mesh_box(root, Vector3(x, 0.05, lot.get_center().y), Vector3(0.25, 0.12, lot.size.y), c["curb"])
	for row in [[lot.end.y - 3.0, 1.0], [lot.position.y + 3.0, -1.0]]:
		for s in 15:
			var x := lot.position.x + 1.6 + s * 2.77
			if row[1] < 0.0 and s >= 6 and s <= 9:
				continue   # the way in
			City._lline(c, I, x, row[0], 0.12, 5.0, 0.012)
			if s < 14 and not (row[1] < 0.0 and s == 5) and rng.randf() < 0.42:
				Cars.parked(root, Cars.pick(rng), Color(Cars.COLORS[rng.randi() % Cars.COLORS.size()]), Vector3(x + 1.385, 0, row[0]),
					City._yaw_model(Vector3(0, 0, row[1])) + rng.randf_range(-0.05, 0.05))
	_sign(c, Vector3(-179.0, 0, za - 3.0), Vector3(1, 0, 0), "AIRPORT", "short stay · long stay · forgotten sofas", Color("#3D5A80"), 6.5)
	k = x0 + 6.0
	while k < ex0 - 9.0:
		City._prop(c, "tree", Vector3(k, 0, za - 4.5), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 160.0)
		k += 8.0
	# east: a paved walk along the railing, benches that look at the sea, lamps
	for r in [Rect2(ex1, ez0, x1 - 7.6 - ex1, 84.0 - ez0), Rect2(ex1, 148.0, x1 - 7.6 - ex1, ez1 - 148.0)]:
		City._flat(c, r, 0.012, lawn)
	for e in [[ez0, 100.0], [128.0, ez1]]:
		City._flat(c, Rect2(x1 - 7.6, e[0], 6.9, float(e[1]) - float(e[0])), 0.02, c["paving"])
		var z: float = float(e[0]) + 8.0
		var i := 0
		while z < float(e[1]) - 6.0:
			if i % 2 == 0:
				City._prop(c, "bench", Vector3(x1 - 5.6, 0, z), City._yaw_model(Vector3(1, 0, 0)), Vector3(1.7, 0.48, 0.55), 90.0)
			else:
				City._prop(c, "street_lamp", Vector3(x1 - 6.8, 0, z), City._yaw_model(Vector3(1, 0, 0)), Vector3(0.22, 4.6, 0.22), 160.0)
			i += 1
			z += 13.0
	# trees, in loose clumps
	for area in [Rect2(x0 + 4.0, ez0 + 6.0, ex0 - x0 - 9.0, za - 12.0 - ez0), Rect2(x0 + 4.0, lot.end.y + 5.0, ex0 - x0 - 9.0, ez1 - lot.end.y - 10.0),
			Rect2(ex1 + 5.0, ez0 + 6.0, x1 - 13.0 - ex1, 76.0 - ez0), Rect2(ex1 + 5.0, 154.0, x1 - 13.0 - ex1, ez1 - 160.0)]:
		for t in int(area.get_area() / 1500.0) + 2:
			var mid := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
			for j in rng.randi_range(2, 5):
				var p := mid + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.5, 9.0)
				if area.has_point(p):
					City._prop(c, "tree", Vector3(p.x, 0, p.y), rng.randf() * TAU, Vector3(1.1, 0.3, 1.1), 160.0)


# ------------------------------------------------------------------ the port (north)

static func _port(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var zq: float = City.ROAD_Z[City.ROAD_Z.size() - 1] + 60.0   # the quay's edge
	var ez1: float = City.ROAD_Z[City.ROAD_Z.size() - 1] + City.HW + City.SW
	var x0: float = City.ROAD_X[0] - 60.0
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1] + 60.0
	c["no_props"].append(Rect2(BERTH_X - 16.0, zq - 20.0, 32.0, 20.0))
	# the apron: concrete with yellow lines
	City._flat(c, Rect2(x0, ez1, x1 - x0, zq - ez1), 0.008, Art.surface("concrete", 5.0, Color(0.82, 0.8, 0.76)))
	Art.mesh_box(root, Vector3((x0 + x1) * 0.5, 0.012, zq - 2.0), Vector3(x1 - x0, 0.01, 0.25), c["yellow"])
	# containers in stacks, in two yards either side of the ferry
	for yard in [[x0 + 14.0, BERTH_X - 32.0], [BERTH_X + 40.0, x1 - 14.0]]:
		var x: float = yard[0]
		while x < float(yard[1]) - 3.0:
			for row in 2:
				if rng.randf() < 0.22:
					continue
				var z := ez1 + 9.0 + row * 9.0
				var turned := rng.randf() < 0.3
				for k in rng.randi_range(1, 3):
					_container(c, Vector3(x, 1.3 + k * 2.62, z), CONTAINER_COLS[rng.randi() % CONTAINER_COLS.size()], turned, rng)
			x += 7.0 + (5.0 if rng.randf() < 0.15 else 0.0)
	# two big ship-to-shore cranes at the water's edge, booms out over the sea
	for cx in [BERTH_X - 75.0, BERTH_X + 80.0]:
		_gantry(c, Vector3(cx, 0, zq - 6.0), Vector3(0, 0, 1))
	# the ferry terminal
	var term := Rect2(BERTH_X - 14.0, ez1 + 4.0, 28.0, 11.0)
	_hall(c, term, 6.0, Art.surface("plaster", 3.0, Color("#E8F1F7")), Vector3(0, 0, 1), "FERRY", Color("#2A9D8F"))
	_sign(c, Vector3(BERTH_X - 22.0, 0, zq - 10.0), Vector3(0, 0, -1), "TO CLAMSHELL COVE", "ferry twice a day (when the captain feels like it)", Color("#2A9D8F"), 10.0)
	# where the cargo for the boat waits: a painted loading bay by the berth
	var bay := Vector3(BERTH_X, 0, zq - 7.0)
	Art.mesh_box(root, bay + Vector3(0, 0.014, 0), Vector3(14.0, 0.01, 9.0), Art.flat(Color("#E9C46A"), 0.7))
	Art.mesh_box(root, bay + Vector3(0, 0.016, 0), Vector3(13.4, 0.01, 8.4), Art.surface("concrete", 5.0, Color(0.82, 0.8, 0.76)))
	c["transport"]["port"] = {"pos": Vector3(BERTH_X, SEA_Y, zq + BERTH_OFF), "yaw": PI / 2, "cargo": bay, "away": Vector3(0, 0, -1),
		"name": "Pier 9, Pivot Port", "spawn": bay + Vector3(0, 0, -7.0), "face": Vector3(0, 0, 1), "lay": [-6.5, 6.5, -4.0, 4.0]}
	# lamp posts along the quay
	var lx := x0 + 20.0
	while lx < x1 - 10.0:
		if absf(lx - BERTH_X) > 16.0:
			City._prop(c, "street_lamp", Vector3(lx, 0, zq - 3.5), City._yaw_model(Vector3(0, 0, 1)), Vector3(0.22, 4.6, 0.22), 160.0)
		lx += 32.0


## A shipping container (ribbed steel, lock bars on the doors), stacked where it's put.
static func _container(c: Dictionary, ctr: Vector3, col: String, turned: bool, rng: RandomNumberGenerator) -> void:
	var root: Node3D = c["root"]
	if _box_mesh == null:
		var st := SurfaceTool.new()
		st.append_from(Art.rounded_box(Vector3(6.06, 2.58, 2.42), 0.05), 0, Transform3D.IDENTITY)
		var rib := Art.rounded_box(Vector3(0.12, 2.3, 0.06), 0.02)
		for k in 11:
			var x := -2.75 + k * 0.55
			for sz in [-1.0, 1.0]:
				st.append_from(rib, 0, Transform3D(Basis(), Vector3(x, 0, sz * 1.22)))
		var bar := Art.rounded_box(Vector3(0.05, 2.4, 0.05), 0.015)
		for zz in [-0.75, -0.3, 0.3, 0.75]:
			st.append_from(bar, 0, Transform3D(Basis(), Vector3(3.05, 0, zz)))
		var rail := Art.rounded_box(Vector3(6.1, 0.14, 2.46), 0.03)
		for yy in [-1.24, 1.24]:
			st.append_from(rail, 0, Transform3D(Basis(), Vector3(0, yy, 0)))
		_box_mesh = st.commit()
	var yaw := (PI / 2 if turned else 0.0) + rng.randf_range(-0.03, 0.03)
	var body := Art.solid(root, ctr, Vector3(6.1, 2.6, 2.44), null, Basis(Vector3.UP, yaw), false)
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh
	mi.material_override = Art.surface("metal", 1.2, Color(col))
	body.add_child(mi)


## A ship-to-shore crane: four legs, a beam across, a boom out over the water (`out`).
static func _gantry(c: Dictionary, base: Vector3, out: Vector3) -> void:
	var node := Node3D.new()
	node.position = base
	node.rotation.y = atan2(out.x, out.z)
	c["root"].add_child(node)
	var paint := Art.flat(Color("#E9573F"), 0.5, 0.3)
	var white := Art.flat(Color("#F4F1EA"), 0.5)
	var dark := Art.flat(Color("#2B2F36"), 0.5, 0.5)
	for sx in [-7.0, 7.0]:
		for sz in [-9.0, 4.0]:
			Art.solid(node, Vector3(sx, 14.0, sz), Vector3(1.0, 28.0, 1.0), paint)
			Art.mesh_box(node, Vector3(sx, 0.5, sz), Vector3(1.6, 1.0, 2.2), dark)  # the wheel bogie
		Art.mesh_box(node, Vector3(sx, 28.5, -2.5), Vector3(1.2, 1.2, 14.4), paint)
		Art.mesh_box(node, Vector3(sx, 10.0, -2.5), Vector3(0.6, 0.6, 13.0), paint)
		# diagonal bracing
		Art.mesh_box(node, Vector3(sx, 19.0, -2.5), Vector3(0.35, 0.35, 21.0), paint, Basis(Vector3.RIGHT, atan2(18.0, 13.0)))
	Art.mesh_box(node, Vector3(0, 29.6, -2.5), Vector3(15.6, 1.4, 1.6), paint)
	Art.mesh_box(node, Vector3(0, 11.0, -9.0), Vector3(14.6, 0.8, 0.8), paint)
	# the boom: out over the sea, and back over the yard
	Art.mesh_box(node, Vector3(0, 30.8, 12.0), Vector3(3.0, 1.4, 52.0), paint)
	Art.mesh_box(node, Vector3(0, 31.8, 12.0), Vector3(2.4, 0.5, 52.0), white)
	# stays from the top of the A-frame down to the boom
	Art.mesh_box(node, Vector3(0, 38.0, -6.0), Vector3(2.0, 0.6, 0.6), paint)
	for sz in [-1.0, 1.0]:
		var d := Vector3(0, 30.9, 12.0 + sz * 22.0) - Vector3(0, 38.0, -6.0)
		Art.mesh_box(node, Vector3(0, 38.0, -6.0) + d * 0.5, Vector3(0.12, 0.12, d.length()), dark, Basis(Vector3.RIGHT, -atan2(d.y, d.z)))
	for sx in [-0.9, 0.9]:
		Art.mesh_box(node, Vector3(sx, 34.0, -6.0), Vector3(0.5, 8.0, 0.5), paint)
	# the machine house, the cab and the trolley with its cables and spreader
	Art.mesh_box(node, Vector3(0, 32.6, -8.0), Vector3(5.0, 3.0, 6.0), white)
	Art.mesh_box(node, Vector3(1.8, 28.4, 18.0), Vector3(2.0, 1.8, 2.4), Art.flat(Color("#9FD3F0"), 0.1, 0.3))
	Art.mesh_box(node, Vector3(0, 29.6, 20.0), Vector3(3.4, 1.2, 3.0), dark)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(node, Vector3(sx, 22.0, 20.0), Vector3(0.05, 14.0, 0.05), Art.flat(Color("#2B2F36"), 0.4, 0.6))
	Art.mesh_box(node, Vector3(0, 14.8, 20.0), Vector3(2.6, 0.5, 6.4), Art.flat(Color("#FFC93C"), 0.5))
	# a red light on top, for the planes
	Art.mesh_box(node, Vector3(0, 38.5, -6.0), Vector3(0.4, 0.4, 0.4), Art.glow(Color("#FF3B30"), 3.0))


# ------------------------------------------------------------------ the beach (south)

static func _beach(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2121
	var x0: float = City.ROAD_X[0] - 60.0
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1] + 60.0
	var z0: float = City.ROAD_Z[0] - 60.0
	var ez0: float = City.ROAD_Z[0] - City.HW - City.SW
	# the promenade (boards), then the sand to the water
	var boards := Art.surface("wood", 1.6, Color(0.86, 0.72, 0.55), {"rough": 1.9})   # (weathered: varnished ones threw the sun back like a mirror)
	City._flat(c, Rect2(x0, ez0 - 9.0, x1 - x0, 9.0), 0.02, boards)
	City._flat(c, Rect2(x0, z0, x1 - x0, ez0 - 9.0 - z0), 0.025, _sand())
	_shore(c, Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(0, 0, -1), false, false)
	_railing(c, Vector3(x0 + 1.0, 0.02, ez0 - 9.0), Vector3(x1 - 1.0, 0.02, ez0 - 9.0), Color("#FFFFFF"))
	# palms along the promenade, umbrellas and towels on the sand, a lifeguard
	var x := x0 + 8.0
	while x < x1 - 6.0:
		palm(c, Vector3(x + rng.randf_range(-2.0, 2.0), 0.02, ez0 - 4.5 + rng.randf_range(-1.0, 1.0)), rng)
		x += rng.randf_range(14.0, 22.0)
	_umbrellas(c, Rect2(x0 + 10.0, z0 + 6.0, x1 - x0 - 20.0, ez0 - 20.0 - z0), 26, rng)
	# the lifeguard's tower
	var lg := Vector3(70.0, 0.03, z0 + 14.0)
	var wood := Art.flat(Color("#E9E2D0"), 0.7)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Art.solid(root, lg + Vector3(sx * 1.1, 1.3, sz * 1.1), Vector3(0.16, 2.6, 0.16), wood)
	Art.solid(root, lg + Vector3(0, 2.7, 0), Vector3(2.8, 0.15, 2.8), wood)
	Art.mesh_box(root, lg + Vector3(0, 3.6, 0), Vector3(2.4, 1.6, 2.4), Art.flat(Color("#E63946"), 0.6))
	Art.mesh_box(root, lg + Vector3(0, 4.5, 0), Vector3(2.9, 0.2, 2.9), Art.flat(Color("#FFFFFF"), 0.6))
	for k in 5:
		Art.mesh_box(root, lg + Vector3(0, 0.3 + k * 0.5, 1.9 + k * 0.1), Vector3(0.9, 0.06, 0.3), wood)
	var l := Art.label(root, lg + Vector3(0, 3.7, -1.22), "LIFEGUARD\n(on lunch)", 40, Color("#FFFFFF"), false)
	l.rotation.y = PI
	City._fade(l, 80.0)


## Beach umbrellas with towels under them, scattered over `r`.
static func _umbrellas(c: Dictionary, r: Rect2, n: int, rng: RandomNumberGenerator) -> void:
	var root: Node3D = c["root"]
	var cols := ["#E63946", "#2A9D8F", "#FFC93C", "#3D5A80", "#F26CA7", "#FFFFFF"]
	for k in n:
		var p := Vector3(rng.randf_range(r.position.x, r.end.x), 0.03, rng.randf_range(r.position.y, r.end.y))
		var col := Color(cols[rng.randi() % cols.size()])
		City._cyl(root, p + Vector3(0, 1.1, 0), 0.03, 0.03, 2.2, Art.flat(Color("#F4F1EA"), 0.5), Basis(), 6)
		City._cyl(root, p + Vector3(0, 2.25, 0), 0.05, 1.3, 0.45, Art.flat(col, 0.6), Basis(), 12)
		var towel := Art.mesh_box(root, p + Vector3(0.8, 0.01, 0.4), Vector3(0.8, 0.012, 1.8), Art.flat(Color(cols[rng.randi() % cols.size()]), 0.9),
			Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)))
		towel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ the railway (east)

## Rails, sleepers and ballast from x `a` to x `b` along RAIL_Z, at `y`.
static func _track(c: Dictionary, a: float, b: float, y: float) -> void:
	var root: Node3D = c["root"]
	var length := b - a
	var mid := Vector3((a + b) * 0.5, y, RAIL_Z)
	var bed := Art.mesh_box(root, mid + Vector3(0, 0.05, 0), Vector3(length, 0.1, 3.2), Art.surface("concrete", 1.2, Color(0.55, 0.52, 0.5)))
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var steel := Art.flat(Color("#8A8F96"), 0.3, 0.9)
	for sz in [-0.72, 0.72]:
		Art.mesh_box(root, mid + Vector3(0, 0.25, sz), Vector3(length, 0.14, 0.08), steel)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.12, 2.5)
	mm.mesh = bm
	var n := int(length / 0.65)
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(-length * 0.5 + 0.3 + i * 0.65, 0.14, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Art.flat(Color("#5A4632"), 0.9)
	mmi.position = mid
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 260.0
	root.add_child(mmi)


## A raised platform along the track, its edge 1.65 m from the middle of the track, with steps
## down at the ends that lead somewhere.
static func _platform(c: Dictionary, x0: float, x1: float, title: String, steps_w: bool, steps_e: bool) -> void:
	var root: Node3D = c["root"]
	var z := RAIL_Z + 1.65
	var paving := Art.surface("paving", 2.0, Color(0.9, 0.88, 0.84))
	Art.solid(root, Vector3((x0 + x1) * 0.5, PLATFORM_Y * 0.5, z + 3.0), Vector3(x1 - x0, PLATFORM_Y, 6.0), paving)
	Art.mesh_box(root, Vector3((x0 + x1) * 0.5, PLATFORM_Y + 0.006, z + 0.25), Vector3(x1 - x0, 0.01, 0.3), c["yellow"])
	for e in [[steps_w, x0, -1.0], [steps_e, x1, 1.0]]:
		if not e[0]:
			continue
		for k in 4:
			var hgt := PLATFORM_Y * (3 - k) / 4.0 + 0.01
			Art.solid(root, Vector3(float(e[1]) + float(e[2]) * (0.25 + k * 0.5), hgt * 0.5, z + 3.0), Vector3(0.5, hgt, 6.0), paving)
	# a canopy on posts
	var post := Art.flat(Color("#2E5AAC"), 0.5, 0.4)
	var x := x0 + 3.0
	while x < x1 - 2.0:
		Art.solid(root, Vector3(x, PLATFORM_Y + 1.6, z + 4.8), Vector3(0.18, 3.2, 0.18), post)
		x += 8.0
	Art.mesh_box(root, Vector3((x0 + x1) * 0.5, PLATFORM_Y + 3.25, z + 3.4), Vector3(x1 - x0, 0.18, 4.6), Art.flat(Color("#E8EEF4"), 0.5))
	# the station's name on a sign under the canopy
	var mx := (x0 + x1) * 0.5
	Art.mesh_box(root, Vector3(mx, PLATFORM_Y + 2.6, z + 1.6), Vector3(9.0, 0.8, 0.1), Art.flat(Color("#2E5AAC"), 0.5))
	for face in [-1.0, 1.0]:
		var l := Art.label(root, Vector3(mx, PLATFORM_Y + 2.6, z + 1.6 + face * 0.07), title, 64, Color("#FFFFFF"), false)
		l.rotation.y = 0.0 if face > 0.0 else PI
		l.outline_size = 0
		City._fade(l, 120.0)
	# benches
	for bx in [x0 + 8.0, x1 - 10.0]:
		City._prop(c, "bench", Vector3(bx, PLATFORM_Y, z + 5.2), PI, Vector3(1.7, 0.48, 0.55), 70.0)


## A buffer stop at the end of the line (`face`: the way the trains come from).
static func _buffer(c: Dictionary, x: float, face: float) -> void:
	var root: Node3D = c["root"]
	var red := Art.flat(Color("#C0392B"), 0.5)
	Art.solid(root, Vector3(x, 0.8, RAIL_Z), Vector3(0.8, 1.2, 2.6), Art.flat(Color("#55585E"), 0.5, 0.5))
	for sz in [-0.7, 0.7]:
		City._cyl(root, Vector3(x + face * 0.55, 1.05, RAIL_Z + sz), 0.2, 0.2, 0.4, red, Basis(Vector3.BACK, PI / 2), 12)
	Art.mesh_box(root, Vector3(x, 1.65, RAIL_Z), Vector3(0.3, 0.5, 2.0), Art.flat(Color("#FFFFFF"), 0.5))
	Art.mesh_box(root, Vector3(x + face * 0.16, 1.65, RAIL_Z), Vector3(0.02, 0.2, 1.6), red)


static func _station(c: Dictionary) -> void:
	var ex1: float = City.ROAD_X[City.ROAD_X.size() - 1] + City.HW + City.SW
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1] + 60.0
	var xa := ex1 + 6.0
	c["no_props"].append(Rect2(xa - 2.0, RAIL_Z - 3.0, x1 - xa + 2.0, 20.0))
	_track(c, xa, x1, RAIL_Y)
	_buffer(c, xa + 0.4, 1.0)
	_platform(c, xa + 4.0, x1, "PIVOT CENTRAL", true, false)
	# the station house behind the platform
	_hall(c, Rect2(xa + 8.0, RAIL_Z + 9.0, 26.0, 11.0), 7.0, Art.surface("brick", 2.0, Color(1.0, 0.86, 0.78)), Vector3(0, 0, -1), "PIVOT CENTRAL", Color("#2E5AAC"))
	# the freight bay where cargo waits for the train (on the platform)
	var bay := Vector3(xa + 21.0, PLATFORM_Y, RAIL_Z + 4.4)
	Art.mesh_box(c["root"], bay + Vector3(0, 0.008, 0.6), Vector3(14.0, 0.01, 4.2), Art.flat(Color("#E9C46A"), 0.7))
	c["transport"]["station"] = {"pos": Vector3(xa + 21.0, RAIL_Y, RAIL_Z), "yaw": -PI / 2, "cargo": bay, "away": Vector3(0, 0, 1),
		"name": "Pivot Central, Platform 1", "x_min": xa + 0.9, "x_max": CRATE.position.x + 71.2,
		"spawn": Vector3(xa + 8.3, PLATFORM_Y, RAIL_Z + 4.6), "face": Vector3(1, 0, 0), "lay": [-6.5, 6.5, -2.2, 1.5]}
	# a fence between the track and the street to the south, and the bridge
	_fence(c, Vector3(ex1 + 1.0, 0, RAIL_Z - 2.6), Vector3(x1, 0, RAIL_Z - 2.6), 2.4, "")
	_railing(c, Vector3(ex1 + 1.0, 0, RAIL_Z - 2.6), Vector3(x1 - 1.0, 0, RAIL_Z - 2.6), Color("#55585E"))
	_bridge(c, x1, CRATE.position.x)
	# the rail gate: trucks stay off the bridge (trains and people go through it)
	var gate := _fence(c, Vector3(x1 - 1.5, 0, RAIL_Z - 2.7), Vector3(x1 - 1.5, 0, RAIL_Z + 1.7), 2.0, "rail_gate")
	gate.collision_layer = 32
	for k in 5:
		Art.mesh_box(c["root"], Vector3(x1 - 1.5, 1.1, RAIL_Z - 2.2 + k * 0.85), Vector3(0.12, 0.25, 0.42),
			Art.flat(Color("#C0392B") if k % 2 == 0 else Color("#FFFFFF"), 0.5))
	Art.mesh_box(c["root"], Vector3(x1 - 1.5, 0.55, RAIL_Z - 2.5), Vector3(0.18, 1.1, 0.18), Art.flat(Color("#55585E"), 0.5, 0.5))
	_sign(c, Vector3(ex1 + 3.0, 0, RAIL_Z - 4.4), Vector3(0, 0, -1), "TRAINS ONLY", "yes, even you", Color("#C0392B"), 6.0)


## The bridge over to Crate Island: a deck on piers, steel arches, and the line on top.
static func _bridge(c: Dictionary, a: float, b: float) -> void:
	var root: Node3D = c["root"]
	var length := b - a
	var mid := Vector3((a + b) * 0.5, 0, RAIL_Z)
	var deck := Art.surface("concrete", 3.0, Color(0.72, 0.72, 0.74))
	Art.solid(root, mid + Vector3(0, -0.6, 0), Vector3(length, 1.2, 6.4), deck)
	_track(c, a, b, RAIL_Y)
	# piers into the sea
	var x := a + 20.0
	while x < b - 10.0:
		Art.mesh_box(root, Vector3(x, -5.0, RAIL_Z), Vector3(3.0, 8.8, 5.0), deck)
		x += 40.0
	# three steel arches over the line
	var steel := Art.flat(Color("#2E5AAC"), 0.45, 0.5)
	var span := length / 3.0
	for k in 3:
		var s0 := a + span * k
		for sz in [-3.1, 3.1]:
			var segs := 12
			for i in segs:
				var t0 := float(i) / segs
				var t1 := float(i + 1) / segs
				var p0 := Vector3(s0 + span * t0, sin(t0 * PI) * 16.0, RAIL_Z + sz)
				var p1 := Vector3(s0 + span * t1, sin(t1 * PI) * 16.0, RAIL_Z + sz)
				var d := p1 - p0
				Art.mesh_box(root, (p0 + p1) * 0.5, Vector3(d.length() + 0.1, 0.7, 0.5), steel, Basis(Vector3.BACK, atan2(d.y, d.x)))
				if i > 0:
					# hangers down to the deck
					Art.mesh_box(root, Vector3(p0.x, p0.y * 0.5, RAIL_Z + sz), Vector3(0.12, p0.y, 0.12), steel)
		for i in [3, 6, 9]:
			var t0 := float(i) / 12.0
			Art.mesh_box(root, Vector3(s0 + span * t0, sin(t0 * PI) * 16.0, RAIL_Z), Vector3(0.4, 0.4, 6.2), steel)
	for sz in [-1.0, 1.0]:
		_railing(c, Vector3(a, 0, RAIL_Z + sz * 3.05), Vector3(b, 0, RAIL_Z + sz * 3.05), Color("#2E5AAC"))
		_fence(c, Vector3(a - 0.5, 0, RAIL_Z + sz * 3.4), Vector3(b + 0.5, 0, RAIL_Z + sz * 3.4), 2.0)


# ------------------------------------------------------------------ the airport (west)

static func _airport(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var x0: float = City.ROAD_X[0] - 60.0
	var r := AIRPORT
	_land(c, r, Art.surface("grass", 4.0, Color(0.8, 0.9, 0.7)))
	_quay(c, Vector3(r.position.x, 0, r.position.y), Vector3(r.position.x, 0, r.end.y), Vector3(-1, 0, 0), false)
	_quay(c, Vector3(r.position.x, 0, r.position.y), Vector3(x0, 0, r.position.y), Vector3(0, 0, -1), false)
	_quay(c, Vector3(r.position.x, 0, r.end.y), Vector3(x0, 0, r.end.y), Vector3(0, 0, 1), false)
	_fence(c, Vector3(r.position.x, 0, r.position.y), Vector3(r.position.x, 0, r.end.y), 3.0)
	_fence(c, Vector3(r.position.x, 0, r.position.y), Vector3(x0, 0, r.position.y), 3.0)
	_fence(c, Vector3(r.position.x, 0, r.end.y), Vector3(x0, 0, r.end.y), 3.0)
	_runway(c, RUNWAY_X, r.position.y + 8.0, r.end.y - 8.0)
	# taxiway to the apron, the apron, the terminal, a hangar, the tower
	City._flat(c, Rect2(RUNWAY_X + 15.0, 92.0, 40.0, 16.0), 0.02, c["asphalt"])
	City._flat(c, Rect2(-290.0, 66.0, 62.0, 70.0), 0.021, Art.surface("concrete", 6.0, Color(0.84, 0.83, 0.8)))
	Art.mesh_box(root, Vector3(-275.0, 0.03, 100.0), Vector3(30.0, 0.01, 0.3), c["yellow"])
	Art.mesh_box(root, Vector3(RUNWAY_X + 35.0, 0.03, 100.0), Vector3(40.0, 0.01, 0.3), c["yellow"])
	c["transport"]["airport"] = {"pos": Vector3(-268.0, 0.0, 100.0), "yaw": PI / 2, "cargo": Vector3(-250.0, 0.0, 100.0), "away": Vector3(1, 0, 0),
		"name": "Pivot International, Gate 1", "spawn": Vector3(-238.0, 0.0, 100.0), "face": Vector3(-1, 0, 0), "lay": [-7.0, 7.0, -4.0, 5.0]}
	c["no_props"].append(Rect2(-292.0, 64.0, 66.0, 74.0))
	_hall(c, Rect2(-252.0, 140.0, 22.0, 40.0), 8.0, Art.surface("plaster", 3.0, Color("#F4F7FA")), Vector3(-1, 0, 0), "ARRIVALS", Color("#3D5A80"))
	_sign(c, Vector3(-236.0, 0, 128.0), Vector3(-1, 0, 0), "PIVOT INTERNATIONAL", "1 gate · 1 plane · 0 lost luggage (so far)", Color("#3D5A80"), 11.0)
	_hangar(c, Rect2(-300.0, 18.0, 44.0, 36.0))
	_tower(c, Vector3(-246.0, 0, 30.0))
	_windsock(c, Vector3(RUNWAY_X + 26.0, 0, 250.0))


static func _windsock(c: Dictionary, p: Vector3) -> void:
	var root: Node3D = c["root"]
	Art.solid(root, p + Vector3(0, 3.0, 0), Vector3(0.12, 6.0, 0.12), Art.flat(Color("#F4F1EA"), 0.5))
	for k in 4:
		City._cyl(root, p + Vector3(0.5 + k * 0.6, 5.85 - k * 0.12, 0), 0.32 - k * 0.04, 0.36 - k * 0.04, 0.58,
			Art.flat(Color("#E63946") if k % 2 == 0 else Color("#FFFFFF"), 0.7), Basis(Vector3.BACK, PI / 2 + 0.1), 10)


## A runway along z at `x`, from `za` to `zb`: dark asphalt, a dashed centre line, threshold
## bars, the numbers (18 at the north end, 36 at the south), edge lights.
static func _runway(c: Dictionary, x: float, za: float, zb: float) -> void:
	var root: Node3D = c["root"]
	var length := zb - za
	var mid := Vector3(x, 0, (za + zb) * 0.5)
	City._flat(c, Rect2(x - 15.0, za, 30.0, length), 0.03, Art.surface("asphalt", 6.0, Color(0.62, 0.62, 0.64)))
	var paint := Art.flat(Color("#F4F4F0"), 0.6)
	var z := za + 40.0
	while z < zb - 40.0:
		Art.mesh_box(root, Vector3(x, 0.045, z), Vector3(0.45, 0.01, 12.0), paint)
		z += 24.0
	# (landing at the za end you're heading +z, south: runway 18)
	for e in [[za, 1.0, "18"], [zb, -1.0, "36"]]:
		var z0: float = e[0]
		var dirz: float = e[1]
		for k in 8:
			var sx := -12.0 + k * (24.0 / 7.0)
			if absf(sx) < 2.0:
				continue
			Art.mesh_box(root, Vector3(x + sx, 0.045, z0 + dirz * 12.0), Vector3(1.2, 0.01, 18.0), paint)
		var l := Art.label(root, Vector3(x, 0.05, z0 + dirz * 32.0), e[2], 200, Color("#F4F4F0"), false)
		l.pixel_size = 0.03
		l.rotation = Vector3(-PI / 2, PI if dirz > 0.0 else 0.0, 0.0)
		l.outline_size = 0
		City._fade(l, 400.0)
	# edge lights: little glowing boxes either side
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.25, 0.3, 0.25)
	mm.mesh = bm
	var spots: Array = []
	z = za + 4.0
	while z < zb:
		spots.append(Vector3(x - 16.0, 0.15, z))
		spots.append(Vector3(x + 16.0, 0.15, z))
		z += 30.0
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), (spots[i] as Vector3) - mid))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Art.glow(Color("#FFF2C2"), 2.0)
	mmi.position = mid
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## A hangar: a big shed with a curved roof and sliding doors toward the runway.
static func _hangar(c: Dictionary, r: Rect2) -> void:
	var root: Node3D = c["root"]
	var metal := Art.surface("metal", 2.0, Color("#C9CED6"))
	var h := 9.0
	var ctr := Vector3(r.get_center().x, 0, r.get_center().y)
	var body := Art.solid(root, ctr + Vector3(0, h * 0.5, 0), Vector3(r.size.x, h, r.size.y), null, Basis(), false)
	City._hull(root, ctr, Vector3(r.size.x, h, r.size.y), metal, 8.4)
	var reg := City._register(c, body, r, h, "city", metal, Vector3(-1, 0, 0))
	reg.merge({"interior": "hangar", "layout": "hall", "ring": 8.4})
	var roof := City._cyl(root, Vector3(r.get_center().x, h, r.get_center().y), r.size.y * 0.5, r.size.y * 0.5, r.size.x,
		Art.surface("metal", 2.0, Color("#AEB5BF")), Basis(Vector3.BACK, PI / 2), 32)
	roof.scale = Vector3(0.3, 1.0, 1.0)
	City._gap(Art.mesh_box(root, Vector3(r.position.x - 0.06, h * 0.42, r.get_center().y), Vector3(0.1, h * 0.84, r.size.y - 4.0), Art.flat(Color("#8D99AE"), 0.5, 0.4)),
		"gate", "gate")
	for k in 5:
		City._shut(Art.mesh_box(root, Vector3(r.position.x - 0.12, h * 0.42, r.position.y + 2.0 + k * (r.size.y - 4.0) / 4.0), Vector3(0.06, h * 0.84, 0.12),
			Art.flat(Color("#5A6270"), 0.5, 0.5)))
	var l := Art.label(root, Vector3(r.position.x - 0.2, h + 2.4, r.get_center().y), "HANGAR 1", 140, Color("#2B2F36"), false)
	l.rotation.y = -PI / 2
	l.outline_size = 0
	City._fade(l, 300.0)


## The control tower: a concrete shaft and a glass cab with a roof.
static func _tower(c: Dictionary, p: Vector3) -> void:
	var root: Node3D = c["root"]
	var conc := Art.surface("concrete", 3.0, Color(0.92, 0.92, 0.9))
	var shaft := Art.solid(root, p + Vector3(0, 11.0, 0), Vector3(4.0, 22.0, 4.0), null, Basis(), false)
	var from := root.get_child_count()
	City._cyl(root, p + Vector3(0, 11.0, 0), 2.0, 2.4, 22.0, conc, Basis(), 16)
	City._cyl(root, p + Vector3(0, 23.6, 0), 4.2, 3.2, 3.2, Art.flat(Color("#9FD3F0"), 0.1, 0.3), Basis(), 12)
	City._cyl(root, p + Vector3(0, 25.5, 0), 4.6, 4.6, 0.6, Art.flat(Color("#F4F1EA"), 0.5), Basis(), 12)
	Art.mesh_box(root, p + Vector3(0, 27.0, 0), Vector3(0.1, 2.4, 0.1), Art.flat(Color("#55585E"), 0.5))
	Art.mesh_box(root, p + Vector3(0, 28.3, 0), Vector3(0.3, 0.3, 0.3), Art.glow(Color("#FF3B30"), 3.0))
	Solids.drawn(shaft, root, from)


# ------------------------------------------------------------------ towns on the islands

## An island's street grid: asphalt roads on the centre lines `xs` x `zs`, and blocks between
## them of the kinds in `kinds` (row by row). The blocks' rects are kept for the walkers.
static func _grid(c: Dictionary, xs: Array, zs: Array, kinds: Array) -> void:
	var hw: float = City.HW
	var x_lo: float = float(xs[0]) - hw
	var x_hi: float = float(xs[xs.size() - 1]) + hw
	var z_lo: float = float(zs[0]) - hw
	var z_hi: float = float(zs[zs.size() - 1]) + hw
	var asphalt: Material = c["asphalt"]
	for x in xs:
		City._flat(c, Rect2(float(x) - hw, z_lo, 2.0 * hw, z_hi - z_lo), 0.006, asphalt)
	for z in zs:
		City._flat(c, Rect2(x_lo, float(z) - hw, x_hi - x_lo, 2.0 * hw), 0.007, asphalt)
	var cols := xs.size() - 1
	for j in zs.size() - 1:
		for i in cols:
			var kind: String = kinds[j * cols + i]
			var r := Rect2(float(xs[i]) + hw, float(zs[j]) + hw, float(xs[i + 1]) - float(xs[i]) - 2.0 * hw, float(zs[j + 1]) - float(zs[j]) - 2.0 * hw)
			City._block_at(c, r, kind, 9, 9)
			c["isle_blocks"].append(r)
	# white dashes down the middle, between the crossings
	var dash: Array = c["dash"]
	for x in xs:
		for j in zs.size() - 1:
			var z := float(zs[j]) + hw + 2.5
			while z < float(zs[j + 1]) - hw - 2.0:
				dash.append(Transform3D(Basis(), Vector3(float(x), 0.015, z)))
				z += 6.0
	for z in zs:
		for i in cols:
			var x := float(xs[i]) + hw + 2.5
			while x < float(xs[i + 1]) - hw - 2.0:
				dash.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0.015, float(z))))
				x += 6.0


## A town's settings while its blocks are built (its own random stream, look and shops).
static func _town(c: Dictionary, name: String, seed: int, shops: Array, h_max: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	c["rng"] = rng
	c["town"] = name
	c["shops"] = shops
	c["shop_i"] = 0
	c["h_max"] = h_max


## The island's houses get their street names; the jobs deliver to the ones nearest `from`.
static func _houses_since(c: Dictionary, h0: int, from: Vector3, streets: Array) -> Array:
	var houses: Array = c["houses"]
	for k in range(h0, houses.size()):
		houses[k]["street"] = streets[((k - h0) / 8) % streets.size()]
	var list: Array = range(h0, houses.size())
	list.sort_custom(func(a: int, b: int) -> bool:
		return (houses[a]["front"] as Vector3).distance_to(from) < (houses[b]["front"] as Vector3).distance_to(from))
	return list


## Quays (or a gap for the railway) along the edges of `r`: `sides` is [north (-z), east, south, west].
static func _walls(c: Dictionary, r: Rect2, sides: Array) -> void:
	var corners := [Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)]
	var normals := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	for s in 4:
		if not sides[s]:
			continue
		var a: Vector3 = corners[s]
		var b: Vector3 = corners[(s + 1) % 4]
		_quay(c, a, b, normals[s])
		_fence(c, a, b)


static func _crate_island(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var r := CRATE
	_land(c, r, Art.surface("concrete", 4.0, Color(0.8, 0.79, 0.76)))
	# quays all round; the railway comes in through the west one
	_walls(c, r, [true, true, true, false])
	_quay(c, Vector3(r.position.x, 0, r.end.y), Vector3(r.position.x, 0, r.position.y), Vector3(-1, 0, 0))
	_fence(c, Vector3(r.position.x, 0, r.position.y), Vector3(r.position.x, 0, RAIL_Z - 3.2))
	_fence(c, Vector3(r.position.x, 0, RAIL_Z + 3.2), Vector3(r.position.x, 0, r.end.y))
	# the station: the line ends here
	var xa := r.position.x
	_track(c, xa, xa + 72.0, RAIL_Y)
	_buffer(c, xa + 71.6, -1.0)
	_platform(c, xa + 10.0, xa + 70.0, "CRATE ISLAND", false, true)
	var bay := Vector3(xa + 50.0, PLATFORM_Y, RAIL_Z + 4.4)
	Art.mesh_box(root, bay + Vector3(0, 0.008, 0.6), Vector3(14.0, 0.01, 4.2), Art.flat(Color("#E9C46A"), 0.7))
	c["transport"]["crate"] = {"pos": Vector3(xa + 50.0, RAIL_Y, RAIL_Z), "yaw": PI / 2, "cargo": bay, "away": Vector3(0, 0, 1),
		"name": "Crate Island Station", "spawn": Vector3(xa + 37.0, PLATFORM_Y, RAIL_Z + 4.6), "face": Vector3(1, 0, 0), "lay": [-6.5, 6.5, -2.2, 1.5]}
	c["no_props"].append(Rect2(xa, RAIL_Z - 3.0, 75.0, 20.0))
	var h0: int = c["houses"].size()
	_town(c, "crate", 8181, SHOPS_CRATE, 16.5)
	_grid(c, CRATE_XS, CRATE_ZS, ["works", "storage", "suburb", "city", "city", "market"])
	c["isle_houses"]["crate"] = _houses_since(c, h0, Vector3(xa + 50.0, 0, RAIL_Z), STREETS_CRATE)
	# a container yard and a crane on the east quay
	var rng := RandomNumberGenerator.new()
	rng.seed = 8282
	for k in 12:
		var x := r.end.x - 7.0 - (k % 3) * 8.0
		var z := r.position.y + 12.0 + (k / 3) * 9.0
		for s in rng.randi_range(1, 3):
			_container(c, Vector3(x, 1.3 + s * 2.62, z), CONTAINER_COLS[rng.randi() % CONTAINER_COLS.size()], false, rng)
	_gantry(c, Vector3(r.end.x - 6.0, 0, r.position.y + 150.0), Vector3(1, 0, 0))
	_sign(c, Vector3(xa + 14.0, 0, RAIL_Z - 8.0), Vector3(-1, 0, 0), "CRATE ISLAND", "pop. 412 · crates: uncounted", Color("#3E7D5A"), 8.0)


static func _cove(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var r := COVE
	_land(c, r, Art.surface("grass", 3.0, Color(0.86, 0.95, 0.8)))
	# the harbour quay faces the city; sand round the rest
	_quay(c, Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(0, 0, -1), true, BERTH_X)
	_fence(c, Vector3(r.position.x, 0, r.position.y), Vector3(BERTH_X - 15.0, 0, r.position.y))
	_fence(c, Vector3(BERTH_X + 15.0, 0, r.position.y), Vector3(r.end.x, 0, r.position.y))
	_shore(c, Vector3(r.position.x, 0, r.end.y), Vector3(r.position.x, 0, r.position.y), Vector3(-1, 0, 0), true, false)
	_shore(c, Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y), Vector3(0, 0, 1), true, true)
	_shore(c, Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(1, 0, 0), false, true)
	# the harbour front: cobbles, crates of fish, lobster pots
	City._flat(c, Rect2(r.position.x, r.position.y, r.size.x, 10.0), 0.012, Art.surface("stone", 1.8, Color(0.82, 0.8, 0.76)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6262
	var wood := Art.surface("wood", 1.0, Color(0.8, 0.66, 0.5))
	for k in 14:
		var p := Vector3(rng.randf_range(r.position.x + 6.0, r.end.x - 26.0), 0, r.position.y + rng.randf_range(3.0, 8.0))
		if absf(p.x - BERTH_X) < 14.0:
			continue
		var yaw := rng.randf_range(-0.3, 0.3)
		for s in rng.randi_range(1, 3):
			Art.solid(root, p + Vector3(0, 0.22 + s * 0.44, 0), Vector3(0.9, 0.42, 0.6), wood, Basis(Vector3.UP, yaw + s * 0.1))
	var bay := Vector3(BERTH_X, 0, r.position.y + 4.0)
	c["transport"]["cove"] = {"pos": Vector3(BERTH_X, SEA_Y, r.position.y - BERTH_OFF), "yaw": -PI / 2, "cargo": bay, "away": Vector3(0, 0, 1),
		"name": "Clamshell Cove Harbour", "spawn": bay + Vector3(-9.0, 0, 2.0), "face": Vector3(1, 0, 0), "lay": [-6.5, 6.5, -1.5, 4.5]}
	c["no_props"].append(Rect2(BERTH_X - 16.0, r.position.y, 32.0, 12.0))
	_sign(c, Vector3(BERTH_X + 22.0, 0, r.position.y + 7.0), Vector3(0, 0, -1), "CLAMSHELL COVE", "fresh fish · old jokes", Color("#2A9D8F"), 9.0)
	# little fishing boats moored along the quay
	for bx in [r.position.x + 18.0, r.position.x + 42.0, BERTH_X + 34.0, BERTH_X + 60.0, r.end.x - 30.0]:
		_dinghy(c, Vector3(bx, SEA_Y, r.position.y - 2.4), rng)
	_lighthouse(c, Vector3(r.end.x - 12.0, 0, r.position.y + 14.0))
	var h0: int = c["houses"].size()
	_town(c, "cove", 9191, SHOPS_COVE, 10.5)
	_grid(c, COVE_XS, COVE_ZS, ["suburb", "suburb", "market", "city", "park", "suburb"])
	c["isle_houses"]["cove"] = _houses_since(c, h0, bay, STREETS_COVE)


## A little moored fishing boat (scenery: a hull, a cabin, a mast).
static func _dinghy(c: Dictionary, p: Vector3, rng: RandomNumberGenerator) -> void:
	var cols := ["#E63946", "#2E5AAC", "#2A9D8F", "#F4F1EA", "#FFC93C"]
	var hull := Art.flat(Color(cols[rng.randi() % cols.size()]), 0.5)
	var node := Node3D.new()
	node.position = p
	node.rotation.y = PI / 2 + rng.randf_range(-0.1, 0.1)
	c["root"].add_child(node)
	Art.mesh_box(node, Vector3(0, 0.3, 0.3), Vector3(2.2, 0.9, 4.6), hull)
	City._prism(node, Vector3(0, 0.3, -2.6), Vector3(2.2, 0.9, 1.4), hull, Basis(Vector3.RIGHT, -PI / 2))
	Art.mesh_box(node, Vector3(0, 0.78, 0.3), Vector3(2.0, 0.06, 4.4), Art.flat(Color("#E9E2D0"), 0.8))
	Art.mesh_box(node, Vector3(0, 1.4, 1.0), Vector3(1.4, 1.2, 1.6), Art.flat(Color("#FFFFFF"), 0.6))
	Art.mesh_box(node, Vector3(0, 1.6, 0.18), Vector3(1.2, 0.5, 0.04), Art.flat(Color("#2C3E55"), 0.1, 0.4))
	Art.mesh_box(node, Vector3(0, 2.8, -0.8), Vector3(0.1, 4.2, 0.1), Art.flat(Color("#8A6B4A"), 0.8))
	City._fade(node, 260.0)


## A striped lighthouse with a glowing lamp room on top, and the keeper's cottage.
static func _lighthouse(c: Dictionary, p: Vector3) -> void:
	var root: Node3D = c["root"]
	var white := Art.flat(Color("#F7F5EF"), 0.6)
	var red := Art.flat(Color("#D62828"), 0.6)
	var h := 22.0
	var bands := 6
	var tower := Art.solid(root, p + Vector3(0, h * 0.5, 0), Vector3(4.4, h, 4.4), null, Basis(), false)
	var from := root.get_child_count()
	for k in bands:
		var t0 := float(k) / bands
		var r0 := lerpf(3.0, 2.0, t0)
		var r1 := lerpf(3.0, 2.0, t0 + 1.0 / bands)
		City._cyl(root, p + Vector3(0, h * (t0 + 0.5 / bands), 0), r1, r0, h / bands, red if k % 2 == 1 else white, Basis(), 18)
	City._cyl(root, p + Vector3(0, h + 0.15, 0), 2.8, 2.8, 0.3, Art.flat(Color("#2B2F36"), 0.5), Basis(), 18)
	City._cyl(root, p + Vector3(0, h + 1.4, 0), 1.5, 1.5, 2.2, Art.glow(Color("#FFF2B0"), 2.5), Basis(), 12)
	City._cyl(root, p + Vector3(0, h + 2.9, 0), 0.4, 1.9, 1.2, red, Basis(), 12)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#FFE9A8")
	lamp.light_energy = 2.0
	lamp.omni_range = 30.0
	lamp.position = p + Vector3(0, h + 1.4, 0)
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 300.0
	lamp.distance_fade_length = 100.0
	root.add_child(lamp)
	Solids.drawn(tower, root, from)
	Art.solid(root, p + Vector3(-7.0, 1.6, 0), Vector3(5.0, 3.2, 4.0), Art.surface("siding", 2.4, Color("#F4F1EA")))
	City._prism(root, p + Vector3(-7.0, 3.9, 0), Vector3(5.4, 1.4, 4.4), Art.flat(Color("#D62828"), 0.6))


static func _palm_isle(c: Dictionary) -> void:
	var root: Node3D = c["root"]
	var r := PALM
	_land(c, r, Art.surface("grass", 3.0, Color(0.82, 0.96, 0.72)))
	# sand all round (the airstrip runs nearly to the water at both ends)
	var nw := Vector3(r.position.x, 0, r.position.y)
	var ne := Vector3(r.end.x, 0, r.position.y)
	var se := Vector3(r.end.x, 0, r.end.y)
	var sw := Vector3(r.position.x, 0, r.end.y)
	_shore(c, nw, ne, Vector3(0, 0, -1), true, true)
	_shore(c, ne, se, Vector3(1, 0, 0), true, true)
	_shore(c, se, sw, Vector3(0, 0, 1), true, true)
	_shore(c, sw, nw, Vector3(-1, 0, 0), true, true)
	# the airstrip, lined up with the city's runway (fly straight south to land)
	_runway(c, RUNWAY_X, r.position.y + 14.0, r.end.y - 6.0)
	City._flat(c, Rect2(RUNWAY_X + 15.0, -706.0, 40.0, 52.0), 0.025, Art.surface("concrete", 6.0, Color(0.88, 0.86, 0.8)))
	Art.mesh_box(root, Vector3(RUNWAY_X + 35.0, 0.035, -680.0), Vector3(40.0, 0.01, 0.3), c["yellow"])
	c["transport"]["palm"] = {"pos": Vector3(RUNWAY_X + 32.0, 0.0, -680.0), "yaw": PI / 2, "cargo": Vector3(RUNWAY_X + 50.0, 0.0, -680.0),
		"away": Vector3(1, 0, 0), "name": "Palm Isle Airstrip", "spawn": Vector3(RUNWAY_X + 55.0, 0.0, -692.0), "face": Vector3(-1, 0, 0),
		"lay": [-7.0, 7.0, -3.0, 2.5]}
	c["no_props"].append(Rect2(RUNWAY_X + 14.0, -708.0, 50.0, 56.0))
	_sign(c, Vector3(RUNWAY_X + 50.0, 0, -712.0), Vector3(-1, 0, 0), "PALM ISLE", "welcome to paradise · mind the coconuts", Color("#F26CA7"), 10.0)
	_windsock(c, Vector3(RUNWAY_X + 24.0, 0, -600.0))
	var h0: int = c["houses"].size()
	_town(c, "palm", 7373, SHOPS_PALM, 22.0)
	_grid(c, PALM_XS, PALM_ZS, ["park", "city", "suburb", "suburb", "suburb", "city", "market", "park"])
	c["isle_houses"]["palm"] = _houses_since(c, h0, Vector3(RUNWAY_X + 50.0, 0, -680.0), STREETS_PALM)
	# palms everywhere else, and umbrellas on the beaches
	var rng := RandomNumberGenerator.new()
	rng.seed = 7474
	for k in 70:
		var p := Vector3(rng.randf_range(r.position.x + 4.0, r.end.x - 4.0), 0.0, rng.randf_range(r.position.y + 4.0, r.end.y - 4.0))
		if absf(p.x - RUNWAY_X) < 26.0 or (p.x > RUNWAY_X + 10.0 and p.x < RUNWAY_X + 66.0 and p.z > -716.0 and p.z < -644.0):
			continue
		if p.x > float(PALM_XS[0]) - 12.0 and p.x < float(PALM_XS[PALM_XS.size() - 1]) + 12.0 \
				and p.z > float(PALM_ZS[0]) - 12.0 and p.z < float(PALM_ZS[PALM_ZS.size() - 1]) + 12.0:
			continue
		palm(c, p, rng)
	_umbrellas(c, Rect2(r.end.x - 20.0, r.position.y + 30.0, 14.0, r.size.y - 60.0), 10, rng)
	_umbrellas(c, Rect2(-260.0, r.end.y - 16.0, 110.0, 10.0), 8, rng)
