## The land outside the towns: hills, coasts, roads and what grows there, worked out beforehand by
## tools/make_isles.py and isle_bake.gd (isle_book.gd). This puts it into the world.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Book = preload("res://scripts/isle_book.gd")
const Skins = preload("res://scripts/skins.gd")

## ("home" is what lies round the city and Crate Island: the beach, the headland, the hills)
const KINDS := ["country", "cove", "palm", "snow", "volcano", "home"]
## The sorts of ground (in make_isles.py's order): [texture, metres to a repeat, its colour, the same where it's dry, roughness].
const SORTS := [
	["grass", 3.0, Color(0.86, 0.82, 0.74), Color(1.10, 0.93, 0.72), 1.0],
	["litter", 3.0, Color(0.98, 1.0, 0.92), Color(1.08, 1.0, 0.86), 1.0],
	["sand", 4.0, Color(1.0, 0.98, 0.94), Color(1.04, 1.0, 0.93), 1.0],
	["rock", 6.0, Color(1.0, 0.99, 0.97), Color(1.10, 1.04, 0.95), 1.0],
	["snow", 5.0, Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), 1.0],
	["dirt", 4.0, Color(1.0, 0.97, 0.92), Color(1.12, 1.05, 0.94), 1.0],
	["gravel", 2.5, Color(1.08, 1.05, 1.0), Color(1.16, 1.12, 1.04), 1.0],
	["basalt", 5.0, Color(1.0, 1.0, 1.0), Color(1.2, 1.08, 1.0), 1.0],
]
## What's different about an island: {sort: its line above}; "molten": its fifth sort is lava.
const LOOKS := {
	"country": {5: ["dirt", 4.0, Color(0.84, 0.86, 0.88), Color(0.98, 0.96, 0.92), 1.0], 1: ["litter", 3.0, Color(0.86, 0.98, 0.84), Color(1.02, 1.0, 0.86), 1.0]},
	"cove": {0: ["grass", 3.0, Color(0.84, 0.92, 0.74), Color(1.02, 0.98, 0.70), 1.0], 3: ["rock", 6.0, Color(0.92, 0.95, 1.0), Color(1.0, 0.99, 0.97), 1.0]},
	"palm": {0: ["grass", 3.0, Color(0.80, 1.0, 0.66), Color(1.04, 1.08, 0.62), 1.0], 2: ["sand", 4.0, Color(1.10, 1.09, 1.06), Color(1.12, 1.10, 1.05), 1.0]},
	"snow": {"cold": 1.0, 0: ["snow", 5.0, Color.WHITE, Color.WHITE, 1.0], 3: ["rock", 6.0, Color(0.92, 0.95, 1.02), Color(1.0, 1.0, 1.04), 1.0], 7: ["cobble", 2.4, Color(0.98, 1.0, 1.04), Color(1.08, 1.08, 1.10), 1.0]},
	"volcano": {"molten": true, 0: ["grass", 3.0, Color(0.72, 0.98, 0.60), Color(0.98, 1.02, 0.56), 1.0], 2: ["sand", 4.0, Color(0.62, 0.58, 0.56), Color(0.72, 0.66, 0.62), 1.0],
		3: ["rock", 6.0, Color(0.72, 0.66, 0.62), Color(0.86, 0.72, 0.62), 1.0], 4: ["basalt", 5.0, Color(0.8, 0.7, 0.7), Color(0.8, 0.7, 0.7), 1.0],
		6: ["gravel", 2.5, Color(0.72, 0.68, 0.66), Color(0.8, 0.74, 0.7), 1.0]},
	# (the south: dry grass, pale rock, and as its fifth sort the golf course, light and dark where the mower went)
	"home": {0: ["grass", 3.0, Color(0.92, 0.76, 0.80), Color(1.22, 0.88, 0.96), 1.0], 1: ["litter", 3.0, Color(0.84, 0.92, 1.02), Color(0.98, 0.98, 1.06), 1.0],
		2: ["sand", 4.0, Color(1.05, 1.02, 0.95), Color(1.09, 1.05, 0.96), 1.0], 3: ["rock", 6.0, Color(1.10, 1.03, 0.92), Color(1.18, 1.08, 0.94), 1.0],
		4: ["grass", 3.0, Color(0.76, 0.72, 0.72), Color(0.95, 0.88, 0.88), 1.0]},
}

## What a field looks like: its colour, is that a crop's (seen from afar; or the grass's times that), how wide its
## rows are (m), how much they show.
const FIELDS := {
	"hedge": [Color("#33481F"), 1.0, 2.0, 0.0], "pasture": [Color(0.94, 1.06, 0.92), 0.0, 9.0, 0.0], "mown": [Color(1.10, 1.12, 0.86), 0.0, 5.0, 0.34],
	"hay": [Color(1.75, 1.18, 0.95), 0.0, 3.4, 0.26], "ploughed": [Color(0.86, 0.80, 0.78), 0.0, 0.8, 0.42], "wheat": [Color("#C9A04C"), 1.0, 12.0, 1.0], "barley": [Color("#A9A552"), 1.0, 12.0, 1.0],
	"corn": [Color("#55702B"), 1.0, 12.0, 1.0], "sunflower": [Color("#B89A2A"), 1.0, 12.0, 1.0], "cabbage": [Color("#6F8F58"), 1.0, 12.0, 1.0],
	"palms": [Color(0.94, 1.02, 0.9), 0.0, 9.0, 0.0],
	"vines": [Color("#6A7A3C"), 1.0, 2.6, 0.9], "olives": [Color(1.05, 0.92, 0.95), 0.0, 6.5, 0.1], "bananas": [Color("#5F8433"), 1.0, 3.4, 0.6], "pines": [Color("#7C8F4A"), 1.0, 12.0, 1.0],
}

static var _books := {}
static var _looks := {}


static func book(kind: String) -> Book:
	if not _books.has(kind):
		_books[kind] = load("res://assets/isles/%s.res" % kind)
	return _books[kind]


## How high the land outside the towns is there; `sea` where there's none.
static func height(x: float, z: float, sea := -9.0) -> float:
	var best := sea
	for k in KINDS:
		var b := book(k)
		if b.has(x, z):
			best = maxf(best, b.height(x, z))
	return best


## The middle of the road called `name`, point by point.
static func way(kind: String, name: String) -> PackedVector3Array:
	for l in book(kind).lines:
		if l["name"] == name:
			return l["line"]
	return PackedVector3Array()


const FAR := 720.0      # (m)


static func build(c: Dictionary, kind: String) -> void:
	var b := book(kind)
	var root := Node3D.new()
	root.name = "Isle_" + kind
	(c["root"] as Node3D).add_child(root)
	if not c.has("isles"):
		c["isles"] = {}
	c["isles"][kind] = root
	var m := ground(kind)
	var near: Array = []
	for k in b.chunks:
		near.append(_mesh(root, k[0], k[1], m))
	# (from FAR metres on sixteen of them are one: whoever's near its middle sees them, others see it)
	for f in b.fars:
		var one := _mesh(root, f[0], f[1], m)
		one.name = "Far"
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.set_meta("own_range", true)
		one.visibility_range_begin = FAR
		one.visibility_range_begin_margin = 25.0
		for i: int in f[2]:
			RenderingServer.instance_set_visibility_parent((near[i] as MeshInstance3D).get_instance(), one.get_instance())
	_floor(root, b)
	_roads(root, b)
	for s in b.spans:
		_bridge(c, b.lines[s["road"]], s["from"], s["to"], b)


static func _mesh(root: Node3D, mesh: Mesh, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = m
	mi.set_meta("keep", true)
	root.add_child(mi)
	return mi


## The ground's material.
static func ground(kind: String) -> ShaderMaterial:
	if _looks.has(kind):
		return _looks[kind]
	var b := book(kind)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/isle.gdshader")
	m.render_priority = Art.GROUND
	Skins.outfit(m)
	m.set_shader_parameter("lie", ImageTexture.create_from_image(b.lie))
	m.set_shader_parameter("sorts_a", ImageTexture.create_from_image(b.sorts_a))
	m.set_shader_parameter("sorts_b", ImageTexture.create_from_image(b.sorts_b))
	# (a height's own place is the middle of its dot in those pictures)
	m.set_shader_parameter("box", Vector4(b.x0 - b.step * 0.5, b.z0 - b.step * 0.5, 1.0 / (b.nx * b.step), 1.0 / (b.nz * b.step)))
	var its: Dictionary = LOOKS[kind]
	var ly := PackedFloat32Array()
	var ti := PackedFloat32Array()
	var ro := PackedFloat32Array()
	var ta := PackedColorArray()
	var tb := PackedColorArray()
	for i in SORTS.size():
		var s: Array = its.get(i, SORTS[i])
		ly.append(Skins.layer(s[0]))
		ti.append(s[1])
		ta.append(s[2])
		tb.append(s[3])
		ro.append(s[4])
	m.set_shader_parameter("layers", ly)
	m.set_shader_parameter("tiles", ti)
	m.set_shader_parameter("tints", ta)
	m.set_shader_parameter("dry_tints", tb)
	m.set_shader_parameter("roughs", ro)
	m.set_shader_parameter("molten", its.has("molten"))
	m.set_shader_parameter("cold", its.get("cold", 0.0))
	farm(b, m)
	_looks[kind] = m
	return m


## The fields: what colour each is from afar, which way its rows run (also asked by meadow.gd).
static func farm(b: Book, m: ShaderMaterial) -> void:
	if b.parcels == null:
		return
	var col := PackedVector4Array()
	var row := PackedVector4Array()
	col.resize(128)
	row.resize(128)
	for e: Array in b.things["fields"]:
		var i := int(e[1])
		var how: Array = FIELDS.get(e[0], FIELDS["pasture"])
		# (no two of a kind quite alike)
		var v := fposmod(sin(i * 12.99) * 437.58, 1.0) - 0.5
		var c: Color = (how[0] as Color)
		if how[1] > 0.5:
			c = c.srgb_to_linear()
		col[i] = Vector4(c.r * (1.0 + v * 0.16), c.g * (1.0 + v * 0.10), c.b * (1.0 - v * 0.14), how[1])
		row[i] = Vector4(-sin(float(e[4])), cos(float(e[4])), how[2], how[3])
	m.set_shader_parameter("farmed", true)
	m.set_shader_parameter("parcels", ImageTexture.create_from_image(b.parcels))
	m.set_shader_parameter("crops", col)
	m.set_shader_parameter("furrows", row)


## What you walk and drive on: all the heights in one shape, and the roads on top of them.
static func _floor(root: Node3D, b: Book) -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.set_meta("fixed", true)
	body.collision_layer = 1
	body.collision_mask = 0
	var n := maxi(b.nx, b.nz)
	var data := PackedFloat32Array()
	if b.nx == n:
		data = b.heights.duplicate()
	else:
		var gap := PackedFloat32Array()
		gap.resize(n - b.nx)
		gap.fill(-9.0)
		for j in b.nz:
			data.append_array(b.heights.slice(j * b.nx, (j + 1) * b.nx))
			data.append_array(gap)
	if b.nz < n:
		var rest := PackedFloat32Array()
		rest.resize((n - b.nz) * n)
		rest.fill(-9.0)
		data.append_array(rest)
	# (the shape knows only squares of one metre: it's half as high, and twice the size)
	for i in data.size():
		data[i] /= b.step
	var sh := HeightMapShape3D.new()
	sh.map_width = n
	sh.map_depth = n
	sh.map_data = data
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.scale = Vector3.ONE * b.step
	cs.position = Vector3(b.x0 + (n - 1) * b.step * 0.5, 0.0, b.z0 + (n - 1) * b.step * 0.5)
	body.add_child(cs)
	root.add_child(body)
	if b.road_faces.is_empty():
		return
	var way := StaticBody3D.new()
	way.name = "Roads"
	way.set_meta("fixed", true)
	way.collision_layer = 1
	way.collision_mask = 0
	var ts := ConcavePolygonShape3D.new()
	ts.backface_collision = true
	ts.set_faces(b.road_faces)
	var rs := CollisionShape3D.new()
	rs.shape = ts
	way.add_child(rs)
	root.add_child(way)


# ------------------------------------------------------------------ roads

static func road(kind: String, track: bool, wide: float) -> ShaderMaterial:
	var key := "road_%s_%s_%.1f" % [kind if kind in ["snow", "volcano"] else "", track, wide]
	if _looks.has(key):
		return _looks[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/road.gdshader")
	m.render_priority = Art.GROUND
	Skins.outfit(m)
	for k in {"asphalt": "asphalt", "gravel": "gravel", "dirt": "dirt", "turf": "grass", "snow": "snow"}:
		m.set_shader_parameter(k, float(Skins.layer("grass" if k == "turf" else k)))
	m.set_shader_parameter("wide", wide)
	m.set_shader_parameter("track", track)
	m.set_shader_parameter("turf_tint", ((LOOKS[kind] as Dictionary).get(0, SORTS[0]) as Array)[2])
	m.set_shader_parameter("stones", ((LOOKS[kind] as Dictionary).get(6, SORTS[6]) as Array)[2])
	m.set_shader_parameter("snowy", 1.0 if kind == "snow" else 0.0)
	_looks[key] = m
	return m


static func _roads(root: Node3D, b: Book) -> void:
	for r in b.roads:
		var mi := _mesh(root, r[0], r[1], road(b.kind, r[2] == 1, r[3]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the ground falls away under a road: a deck with a parapet, on pairs of posts.
static func _bridge(c: Dictionary, line: Dictionary, from: int, to: int, b: Book) -> void:
	var root: Node3D = c["root"]
	var p: PackedVector3Array = line["line"]
	var wide: float = line["wide"]
	var stone := Art.surface("concrete", 4.0, Color(0.86, 0.85, 0.82))
	var rail := Art.flat(Color("#D9DCE0"), 0.45, 0.4)
	for i in range(from, to):
		var a := p[i]
		var e := p[i + 1]
		var along := e - a
		var basis := Basis.looking_at(along.normalized(), Vector3.UP)      # (its -z goes along)
		var mid := (a + e) * 0.5
		# (what carries the road can't be broken: a low car would take the slab in front of it for a wall, wherever it goes up)
		Art.solid(root, mid + basis.y * -0.42, Vector3(wide * 2.0 + 1.5, 0.72, along.length() + 0.06), stone, basis, true, 0.0).set_meta("fixed", true)
		for s in [-1.0, 1.0]:
			var side: Vector3 = basis.x * s * (wide + 0.55)
			var wall := Art.solid(root, mid + side + basis.y * 0.26, Vector3(0.32, 0.64, along.length() + 0.04), stone, basis, true, 0.0)
			Art.shape_box(wall, Vector3(0, 0.55, 0), Vector3(0.12, 0.44, along.length() + 0.04))      # (up to the rail on it)
			Art.mesh_box(root, mid + side + basis.y * 0.98, Vector3(0.09, 0.09, along.length() + 0.02), rail, basis, 0.0)
			Art.mesh_box(root, a + side + basis.y * 0.8, Vector3(0.09, 0.5, 0.12), rail, basis)
		if (i - from) % 5 == 2:
			var foot := b.height(a.x, a.z) - 1.5
			var high := a.y - 0.75 - foot
			if high > 1.6:
				var flat := Basis(Vector3.UP, atan2(basis.z.x, basis.z.z))
				for s in [-1.0, 1.0]:
					Art.solid(root, Vector3(a.x, foot + high * 0.5, a.z) + flat.x * s * (wide * 0.62), Vector3(1.0, high, 1.0), stone, flat).set_meta("fixed", true)
				Art.solid(root, Vector3(a.x, a.y - 1.05, a.z), Vector3(wide * 2.0 + 0.6, 0.6, 1.3), stone, flat).set_meta("fixed", true)
