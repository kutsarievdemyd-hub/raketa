## What grows outside the towns. From far away every tree is one small picture; round the camera, in
## squares of 64 metres made as you get there, they're real: leaves in the wind, trunks you bump into,
## that come down when something heavy enough hits them. Crops lie down where somebody has been through.
## Where everything stands was worked out beforehand (tools/make_isles.py): the same for every player.
extends Node3D

const Art = preload("res://scripts/art.gd")

const Isle = preload("res://scripts/isle.gd")
const PlantBook = preload("res://scripts/plant_book.gd")
const Skins = preload("res://scripts/skins.gd")
const Meadow = preload("res://scripts/meadow.gd")
const Fx = preload("res://scripts/fx.gd")
const Burst = preload("res://scripts/burst.gd")
const TILE := 64.0
const PER := 16                       # numbers to a plant
const LOOK := [0.6, 0.8, 1.0, 1.35]   # how far it all goes on being real (Low … Ultra)
const REAL := 122.0                   # from here on a tree is a picture
const SOLID := 26.0                   # trunks are solid this near to anybody
## kind: [the full one until, the simple one until, how it bends (over 5: it makes room for people), casts a shadow]
const REACH := {
	&"": [44.0, REAL, 1.0, true],
	&"bush": [30.0, 125.0, 2.5, true], &"bloom": [30.0, 125.0, 2.5, true], &"berry": [30.0, 125.0, 2.5, true], &"jungle_c": [30.0, 125.0, 2.5, true], &"banana": [34.0, 130.0, 1.5, true],
	&"fern": [20.0, 58.0, 6.0, false], &"daisy": [24.0, 60.0, 9.0, false], &"poppy": [24.0, 60.0, 9.0, false], &"straw": [24.0, 72.0, 7.0, false], &"reed": [30.0, 120.0, 6.0, false],
	&"corn": [28.0, 118.0, 6.0, true], &"sunflower": [28.0, 118.0, 6.0, true], &"wheat": [24.0, 92.0, 9.0, false], &"cabbage": [22.0, 80.0, 0.0, false],
	&"hedge": [30.0, 128.0, 0.5, true], &"wall": [30.0, 150.0, 0.0, true],
	&"rock": [42.0, 140.0, 0.0, true], &"rock_d": [24.0, 90.0, 0.0, false], &"log": [36.0, 130.0, 0.0, true], &"stump": [24.0, 90.0, 0.0, false],
}
const TOWN := 6                       # (the towns' trees come after those of Isle.KINDS)
## Bushes: how far out they're thick (m), and how heavy (kg) at their full size.
const SOFT := {&"bush_a": [0.95, 45.0], &"bush_b": [1.35, 80.0], &"bloom_a": [0.9, 40.0], &"berry_a": [0.9, 40.0], &"jungle_c": [1.15, 55.0], &"banana_a": [0.5, 60.0], &"hedge_a": [0.8, 26.0], &"wall_a": [0.9, 420.0]}
const CROPS := [&"corn_a", &"sunflower_a", &"wheat_a", &"cabbage_a", &"daisy_a", &"poppy_a", &"straw_a", &"reed_a", &"fern_a"]

class Grove:                    # 256 metres of it
	var isle := 0
	var mid := Vector3.ZERO
	var first := 0
	var trees := 0
	var tiles: Array = []
	var mm := RID()
	var inst := RID()

class Tile:                     # 64 metres
	var grove: Grove
	var at := Vector2.ZERO      # its corner
	var groups: Array = []      # [kind, first row, how many]
	var live: Array = []        # what's drawn, for each of them: [[[multimesh, which rows ([]: all)], …], [instances]]
	var body: StaticBody3D = null
	var hedge: StaticBody3D = null    # (only in the way of people)
	var stems: Array = []       # [row, foot, radius, height, shape owner]: what's solid and can fall
	var cells := {}             # Vector2i (2 m) -> rows of the crops there
	var soft: Array = []        # the bushes: [group, row, where, how far round, how heavy]
	var dirty := {}             # which groups have to be sent to the card again
	var asked := -100.0

var planted: Array = []               # trees in the towns: [kind, where, yaw, size, colour] (city.gd puts them in)
var _settled := 0

static var _plants: PlantBook = null
static var _near_mats := {}
static var _far_mat: ShaderMaterial = null

var world = null
var gone := {}                        # Vector2i(isle, row) -> [which way it fell, how fast]
var hit_at := Vector3.INF             # where the last tree that fell was hit
var hit_r := 0.3
var _isles: Array = []                # [its book, its rows (our own copy, once something's changed), its material, the one for the simple plants]
var _groves: Array = []
var _grid := {}                       # Vector2i -> tiles
var _live: Array = []
var _solid: Array = []
var _queue: Array = []
var _seen_from := Vector3.INF
var _k := 1.0
var _gfx := -1
var _falling: Array = []              # [node, foot, axis, angle, speed, end, height, seconds since it lies]
var _meadow: Node3D = null
var _tick := 0
var _t := 0.0


static func plants() -> PlantBook:
	if _plants == null:
		_plants = load("res://assets/isles/plants.res")
	return _plants


static func reach_of(kind: StringName) -> Array:
	if REACH.has(kind):
		return REACH[kind]
	return REACH.get(StringName(String(kind).get_slice("_", 0)), REACH[&""])


## What the plants of an island are drawn with. (The simple ones, further off, have one of their own: drawn later, when
## what's in front of them is there already.)
static func near_mat(kind: String, simple := false) -> ShaderMaterial:
	var key := kind + ("-" if simple else "")
	if _near_mats.has(key):
		return _near_mats[key]
	var m := ShaderMaterial.new()
	m.render_priority = Art.SIMPLE if simple else Art.LEAVES
	m.shader = load("res://shaders/plant.gdshader")
	Skins.outfit(m)
	m.set_shader_parameter("sheet", _sheet())
	m.set_shader_parameter("bark", float(Skins.layer("bark")))
	m.set_shader_parameter("stone", float(Skins.layer("basalt" if kind == "volcano" else "rock")))
	var rock: Array = (Isle.LOOKS.get(kind, {}) as Dictionary).get(7 if kind == "volcano" else 3, Isle.SORTS[7 if kind == "volcano" else 3])
	m.set_shader_parameter("stone_tint", rock[2])
	m.set_shader_parameter("cap", {"snow": Color(0.90, 0.94, 1.0, 1.0), "country": Color("#5D7038", 0.7), "cove": Color("#6B7747", 0.6), "volcano": Color("#4D6A2E", 0.35), "home": Color("#7A7A45", 0.35)}.get(kind, Color("#5D7038", 0.0)))
	_near_mats[key] = m
	return m


static var _shade_mat: ShaderMaterial = null


static func shade_mat() -> ShaderMaterial:
	if _shade_mat == null:
		_shade_mat = ShaderMaterial.new()
		_shade_mat.shader = load("res://shaders/plant_shade.gdshader")
		Skins.outfit(_shade_mat)
	return _shade_mat


static var _sheet_tex: ImageTexture = null


static func _sheet() -> ImageTexture:
	if _sheet_tex == null:
		_sheet_tex = ImageTexture.create_from_image(plants().sheet)
	return _sheet_tex


static func far_mat() -> ShaderMaterial:
	if _far_mat != null:
		return _far_mat
	var b := plants()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/far_tree.gdshader")
	m.render_priority = Art.FAR_TREES
	m.set_shader_parameter("pictures", ImageTexture.create_from_image(b.far))
	m.set_shader_parameter("ways", ImageTexture.create_from_image(b.far_way))
	var bodies := PackedVector4Array()
	bodies.resize(25)
	for k in b.info:
		if b.info[k].has("far"):
			var f: Array = b.info[k]["far"]
			bodies[int(f[0])] = Vector4(f[1], f[2], 0, 0)
	m.set_shader_parameter("body", bodies)
	_far_mat = m
	return m


func _init() -> void:
	name = "Woods"
	for i in Isle.KINDS.size():
		var b := Isle.book(Isle.KINDS[i])
		_isles.append([b, b.rows.duplicate(), null, null])
		for g in b.groves:
			var o := Grove.new()
			o.isle = i
			o.mid = g[0]
			o.first = g[1]
			o.trees = g[2]
			for q in g[3]:
				var t := Tile.new()
				t.grove = o
				t.at = q[0]
				t.groups = q[1]
				o.tiles.append(t)
				var key := _key(t.at.x + 32.0, t.at.y + 32.0)
				if not _grid.has(key):
					_grid[key] = []
				_grid[key].append(t)
			_groves.append(o)
	_isles.append([null, PackedFloat32Array(), null, null])


## The towns' trees are all there: they go into squares like the rest.
func settle() -> void:
	if planted.size() == _settled:
		return
	_settled = planted.size()
	for g: Grove in _groves:
		if g.isle == TOWN:
			_hide_grove(g)
	_groves = _groves.filter(func(g: Grove) -> bool: return g.isle != TOWN)
	for key in _grid:
		_grid[key] = (_grid[key] as Array).filter(func(t: Tile) -> bool: return t.grove.isle != TOWN)
	var info := plants().info
	var list: Array = []
	for i in planted.size():
		var p: Vector3 = planted[i][1]
		var big := Vector2i(floori(p.x / 256.0), floori(p.z / 256.0))
		var small := _key(p.x, p.z)
		var far: bool = info[planted[i][0]].has("far")
		list.append(["%06d%06d%d%06d%06d%s%05d" % [big.x + 5000, big.y + 5000, 0 if far else 1, small.x + 5000, small.y + 5000, planted[i][0], i], big, small, far, planted[i]])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var rows := PackedFloat32Array()
	var g: Grove = null
	var at := Vector2i(1 << 20, 0)
	var tiles := {}
	for i in list.size():
		var q: Array = list[i]
		if q[1] != at:
			at = q[1]
			g = Grove.new()
			g.isle = TOWN
			g.mid = Vector3(at.x * 256.0 + 128.0, 0.0, at.y * 256.0 + 128.0)
			g.first = i
			_groves.append(g)
		if q[3]:
			g.trees += 1
		var one: Array = q[4]
		if one.size() < 6:
			one.append(i)
		one[5] = i                   # (which row it is: flatten())
		var t: Tile = tiles.get([q[2], at])
		if t == null:
			t = Tile.new()
			t.grove = g
			t.at = Vector2(q[2]) * TILE
			tiles[[q[2], at]] = t
			g.tiles.append(t)
			if not _grid.has(q[2]):
				_grid[q[2]] = []
			_grid[q[2]].append(t)
		if t.groups.is_empty() or t.groups[-1][0] != one[0]:
			t.groups.append([one[0], i, 0])
		t.groups[-1][2] += 1
		var b := Basis(Vector3.UP, one[2]).scaled(Vector3.ONE * float(one[3]))
		var p: Vector3 = one[1] - g.mid
		var c: Color = one[4]
		var row := float(info[one[0]]["far"][0]) if q[3] else 0.0
		rows.append_array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z, row + fposmod(one[1].x * 0.37 + one[1].z * 0.23, 0.98), c.r, c.g, c.b])
	_isles[TOWN][1] = rows
	if is_inside_tree():
		for o: Grove in _groves:
			if o.isle == TOWN:
				_show_grove(o)
		_seen_from = Vector3.INF


static func _key(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / TILE), floori(z / TILE))


func _show_grove(g: Grove) -> void:
	_isles[g.isle][2] = near_mat("town" if g.isle == TOWN else Isle.KINDS[g.isle])
	_isles[g.isle][3] = near_mat("town" if g.isle == TOWN else Isle.KINDS[g.isle], true)
	if g.trees == 0:
		return
	g.mm = _multimesh(_quad.get_rid(), g.isle, g.first, g.trees)
	g.inst = RenderingServer.instance_create2(g.mm, get_world_3d().scenario)
	RenderingServer.instance_set_transform(g.inst, Transform3D(Basis(), g.mid))
	RenderingServer.instance_geometry_set_material_override(g.inst, _far_mat.get_rid())
	RenderingServer.instance_geometry_set_cast_shadows_setting(g.inst, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	RenderingServer.instance_set_extra_visibility_margin(g.inst, 14.0)      # (the pictures are bigger than the quad)


func _hide_grove(g: Grove) -> void:
	for t: Tile in g.tiles:
		if not t.live.is_empty():
			_drop(t)
			_live.erase(t)
	if g.inst.is_valid():
		RenderingServer.free_rid(g.inst)
		RenderingServer.free_rid(g.mm)
		g.inst = RID()
		g.mm = RID()


func _enter_tree() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	far_mat()
	settle()
	for g: Grove in _groves:
		if not g.inst.is_valid():
			_show_grove(g)
	if _meadow == null:
		_meadow = Meadow.new()
		add_child(_meadow)
	set_process(DisplayServer.get_name() != "headless" or OS.has_environment("PIVOT_WOODS"))


var _quad: QuadMesh = null


func _exit_tree() -> void:
	for t: Tile in _live:
		_drop(t)
	_live.clear()
	_queue.clear()
	_seen_from = Vector3.INF
	for g: Grove in _groves:
		_hide_grove(g)


func _multimesh(mesh: RID, isle: int, first: int, n: int) -> RID:
	var mm := RenderingServer.multimesh_create()
	RenderingServer.multimesh_allocate_data(mm, n, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
	RenderingServer.multimesh_set_mesh(mm, mesh)
	RenderingServer.multimesh_set_buffer(mm, (_isles[isle][1] as PackedFloat32Array).slice(first * PER, (first + n) * PER))
	return mm


## Those rows of an island's plants (none given: all of the group's), as they are now.
func _rows(isle: int, q: Array, some: PackedInt32Array) -> PackedFloat32Array:
	var all: PackedFloat32Array = _isles[isle][1]
	if some.is_empty():
		return all.slice(q[1] * PER, (q[1] + q[2]) * PER)
	var out := PackedFloat32Array()
	for row in some:
		out.append_array(all.slice(row * PER, (row + 1) * PER))
	return out


## The square's plants, drawn for real. The full ones, which are many times heavier than the simple ones, go into
## quarters of a square of their own: the closer what's drawn fits round the player, the less of it is drawn for nothing.
## Their shadows come from something else altogether: solid pieces as big as the leaves (tools/make_shades.py). Nobody
## counts the leaves in a shadow, and it's drawn up to four times.
func _raise(t: Tile) -> void:
	var g := t.grove
	var b := plants()
	for q in t.groups:
		var r := reach_of(q[0])
		var one: Array = [[], []]
		var full: Mesh = b.meshes[q[0]][0]
		var plain: Mesh = b.meshes[q[0]][1]
		var n: int = q[2]
		var heavy := _weight(full) >= 150 and n <= 600
		var near: float = float(r[0]) * _k
		var far: float = float(r[1]) * _k
		if heavy:
			var part: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
			var data: PackedFloat32Array = _isles[g.isle][1]
			for row in range(int(q[1]), int(q[1]) + n):
				var x := data[row * PER + 3] + g.mid.x - t.at.x
				var z := data[row * PER + 11] + g.mid.z - t.at.y
				part[(1 if x > TILE * 0.5 else 0) + (2 if z > TILE * 0.5 else 0)].append(row)
			for p in part:
				if not p.is_empty():
					_stand(t, q, one, full, p, -10.0, near, 4.0, r)
		else:
			_stand(t, q, one, full, PackedInt32Array(), -10.0, near, 4.0, r)
		_stand(t, q, one, plain, PackedInt32Array(), near, far, 3.0, r)
		if r[3]:
			_stand(t, q, one, b.shades[q[0]], PackedInt32Array(), -10.0, far, 3.0, r, true)
		t.live.append(one)


static var _weights := {}


static func _weight(mesh: Mesh) -> int:
	if not _weights.has(mesh):
		var n := 0
		for s in mesh.get_surface_count():
			n += (mesh as ArrayMesh).surface_get_array_index_len(s) / 3
		_weights[mesh] = n
	return _weights[mesh]


## One heap of plants on the screen, seen from `from` to `to` metres away. `shade`: it's only their shadow.
func _stand(t: Tile, q: Array, one: Array, mesh: Mesh, some: PackedInt32Array, from: float, to: float, soft: float, r: Array, shade := false) -> void:
	var g := t.grove
	var mm := RenderingServer.multimesh_create()
	RenderingServer.multimesh_allocate_data(mm, some.size() if not some.is_empty() else int(q[2]), RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
	RenderingServer.multimesh_set_mesh(mm, mesh.get_rid())
	RenderingServer.multimesh_set_buffer(mm, _rows(g.isle, q, some))
	one[0].append([mm, some])
	var inst := RenderingServer.instance_create2(mm, get_world_3d().scenario)
	RenderingServer.instance_set_transform(inst, Transform3D(Basis(), g.mid))
	RenderingServer.instance_geometry_set_material_override(inst, (shade_mat() if shade else _isles[g.isle][3 if from > 0.0 else 2] as ShaderMaterial).get_rid())
	RenderingServer.instance_geometry_set_shader_parameter(inst, "reach", Vector4(from, to, soft, r[2]))
	# (what's measured is how far the middle of it all is, so it has to be seen while any corner of it could be)
	var slack := _slack(g.isle, q, some, mesh.get_aabb())
	RenderingServer.instance_geometry_set_visibility_range(inst, maxf(from - soft - slack, 0.0), to + soft + slack, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
	RenderingServer.instance_geometry_set_cast_shadows_setting(inst, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else RenderingServer.SHADOW_CASTING_SETTING_OFF)
	one[1].append(inst)


## How far a plant of these can be from the middle of the box round all of them.
func _slack(isle: int, q: Array, some: PackedInt32Array, ab: AABB) -> float:
	var data: PackedFloat32Array = _isles[isle][1]
	var n := some.size() if not some.is_empty() else int(q[2])
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	# (a field of wheat: every so many of them will do)
	var step := maxi(1, n / 150)
	for i in range(0, n, step):
		var o := (some[i] if not some.is_empty() else int(q[1]) + i) * PER
		var p := Vector3(data[o + 3], data[o + 7], data[o + 11])
		lo = lo.min(p)
		hi = hi.max(p)
	return (hi - lo).length() * 0.5 + ab.size.length() * 0.6 + (4.0 if step > 1 else 0.0)


func _drop(t: Tile) -> void:
	for one in t.live:
		for inst: RID in one[1]:
			RenderingServer.free_rid(inst)
		for heap: Array in one[0]:
			RenderingServer.free_rid(heap[0])
	t.live.clear()
	t.dirty.clear()


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_t += delta
	if _gfx != Net.gfx:
		_gfx = Net.gfx
		_k = LOOK[clampi(_gfx, 0, 3)]
		_far_mat.set_shader_parameter("from", REAL * _k)
		for t: Tile in _live:
			_drop(t)
		_live.clear()
		_seen_from = Vector3.INF
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var busy := 2200
	if _seen_from.distance_to(eye) > 8.0:
		if _seen_from.distance_to(eye) > 120.0:
			busy = 1000000               # (somewhere else altogether: everything there at once)
		_seen_from = eye
		_look_round(eye)
	while not _queue.is_empty() and Time.get_ticks_usec() - t0 < busy:
		var t: Tile = _queue.pop_front()
		if t.live.is_empty():
			_raise(t)
			_live.append(t)
	_fall(delta)
	_make_room(eye)
	for t: Tile in _live:
		if not t.dirty.is_empty() and _t - t.asked > 0.07:
			t.asked = _t
			for i in t.dirty:
				var q: Array = t.groups[i]
				for heap: Array in t.live[i][0]:
					RenderingServer.multimesh_set_buffer(heap[0], _rows(t.grove.isle, q, heap[1]))
			t.dirty.clear()
	_meadow.follow(eye, _k)
	_let_see()
	Net.slow(t0, "woods frame", 6.0)


## Which squares ought to be there.
func _look_round(eye: Vector3) -> void:
	var far := 140.0 * _k + 46.0
	for i in range(_live.size() - 1, -1, -1):
		var t: Tile = _live[i]
		if Vector2(t.at.x + 32.0 - eye.x, t.at.y + 32.0 - eye.z).length() > far + 40.0:
			_drop(t)
			_live.remove_at(i)
	_queue.clear()
	if absf(eye.y) > 400.0:
		return
	var n := ceili(far / TILE)
	var c := _key(eye.x, eye.z)
	for i in range(c.x - n, c.x + n + 1):
		for j in range(c.y - n, c.y + n + 1):
			for t: Tile in _grid.get(Vector2i(i, j), []):
				if t.live.is_empty() and Vector2(t.at.x + 32.0 - eye.x, t.at.y + 32.0 - eye.z).length() < far:
					_queue.append(t)
	_queue.sort_custom(func(a: Tile, b: Tile) -> bool:
		return Vector2(a.at.x + 32.0 - eye.x, a.at.y + 32.0 - eye.z).length_squared() < Vector2(b.at.x + 32.0 - eye.x, b.at.y + 32.0 - eye.z).length_squared())


## What the camera follows from outside (a car, from behind): the leaves in between let it through. w: how
## wide a hole; 0: nobody's watching from outside.
static var peek := Vector4.ZERO
var _peeked := Vector4.ZERO


func _let_see() -> void:
	if peek.is_equal_approx(_peeked):
		return
	_peeked = peek
	for m: ShaderMaterial in _near_mats.values():
		m.set_shader_parameter("peek", peek)


## The grass and the crops lean away from people and cars.
func _make_room(eye: Vector3) -> void:
	var who: Array = []
	if world != null:
		for p in world.players.values():
			if is_instance_valid(p) and p.global_position.distance_to(eye) < 60.0 and p.vehicle == null:
				who.append(Vector4(p.global_position.x, p.global_position.y, p.global_position.z, 0.75))
		for v in world.vehicles:
			if v != null and is_instance_valid(v) and v.global_position.distance_to(eye) < 70.0:
				who.append(Vector4(v.global_position.x, v.global_position.y, v.global_position.z, 1.9))
	if who.size() == 0 and _nobody:
		return
	_nobody = who.is_empty()
	who.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		return Vector3(a.x, a.y, a.z).distance_squared_to(eye) < Vector3(b.x, b.y, b.z).distance_squared_to(eye))
	who.resize(8)
	var arr := PackedVector4Array()
	for q in who:
		arr.append(q if q != null else Vector4.ZERO)
	for s in _isles:
		for k in [2, 3]:
			if s[k] != null:
				(s[k] as ShaderMaterial).set_shader_parameter("bent", arr)
	_meadow.bend(arr)


var _nobody := true


# ------------------------------------------------------------------ what's solid, and what happens to it

func _physics_process(delta: float) -> void:
	if world == null:
		return
	_tick += 1
	var t0 := Time.get_ticks_usec()
	if _tick % 12 == 3:
		_harden()
	if _tick % 2 == 0:
		for v in world.vehicles:
			if v != null and is_instance_valid(v) and v.linear_velocity.length_squared() > 1.5 and v.kind != "ship":
				var push := _trample(v)
				if push > 0.0 and v.is_host:
					var fast: float = v.linear_velocity.length()
					v.linear_velocity *= float(v.mass) / (float(v.mass) + minf(push, 1200.0))
					if push > 390.0 and fast > 3.0:
						# (stones: that leaves a mark)
						var dv: float = maxf(fast - v.linear_velocity.length(), 0.8)
						var ahead: Vector3 = v.linear_velocity.normalized()
						world.on_ploughed(v, dv + 1.0, -ahead * (dv + 1.0), v.global_transform * (v.hull_c + Vector3(0, -v.hull_e.y * 0.3, signf(v.global_basis.z.dot(ahead)) * v.hull_e.z)), 0.7)
	Net.slow(t0, "woods tick", 5.0)


## Trunks and boulders become solid where somebody's about.
func _harden() -> void:
	var need := {}
	var at: Array = []
	for p in world.players.values():
		if is_instance_valid(p):
			at.append([p.global_position, SOLID])
	for v in world.vehicles:
		if v != null and is_instance_valid(v):
			at.append([v.global_position + v.linear_velocity * 0.4, SOLID + v.linear_velocity.length() * 0.5])
	for q in at:
		var p: Vector3 = q[0]
		var r: float = q[1]
		for i in range(floori((p.x - r - 32.0) / TILE), floori((p.x + r + 32.0) / TILE) + 1):
			for j in range(floori((p.z - r - 32.0) / TILE), floori((p.z + r + 32.0) / TILE) + 1):
				for t: Tile in _grid.get(Vector2i(i, j), []):
					if p.x > t.at.x - r and p.x < t.at.x + TILE + r and p.z > t.at.y - r and p.z < t.at.y + TILE + r:
						need[t] = true
	for i in range(_solid.size() - 1, -1, -1):
		var t: Tile = _solid[i]
		if not need.has(t):
			if t.body != null:
				t.body.queue_free()
				t.body = null
			if t.hedge != null:
				t.hedge.queue_free()
				t.hedge = null
			t.stems.clear()
			t.cells.clear()
			t.soft.clear()
			_solid.remove_at(i)
	for t: Tile in need:
		if t.body == null and not _solid.has(t):
			_make_solid(t)
			_solid.append(t)


## Does a trunk or a rock stand on the way from `a` to `b` (that `wide` to either side)?
func in_the_way(a: Vector3, b: Vector3, wide: float) -> bool:
	var info := plants().info
	var lo := a.min(b)
	var hi := a.max(b)
	for i in range(floori((lo.x - 4.0) / TILE), floori((hi.x + 4.0) / TILE) + 1):
		for j in range(floori((lo.z - 4.0) / TILE), floori((hi.z + 4.0) / TILE) + 1):
			for t: Tile in _grid.get(Vector2i(i, j), []):
				for q in t.groups:
					var its: Dictionary = info[q[0]]
					if not its.has("stone") and not (its.has("stem") and float(its["h"]) > 3.0):
						continue
					for row in range(int(q[1]), int(q[1]) + int(q[2])):
						var p := _xf(t.grove.isle, row, t.grove.mid).origin
						if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(Vector2(p.x, p.z)) < wide + 0.3:
							return true
	return false


func _xf(isle: int, row: int, mid: Vector3) -> Transform3D:
	var r: PackedFloat32Array = _isles[isle][1]
	var o := row * PER
	return Transform3D(Basis(Vector3(r[o], r[o + 4], r[o + 8]), Vector3(r[o + 1], r[o + 5], r[o + 9]), Vector3(r[o + 2], r[o + 6], r[o + 10])),
		Vector3(r[o + 3], r[o + 7], r[o + 11]) + mid)


func _make_solid(t: Tile) -> void:
	var b := plants()
	var g := t.grove
	var body: StaticBody3D = null
	for i in t.groups.size():
		var q: Array = t.groups[i]
		if SOFT.has(q[0]):
			for row in range(int(q[1]), int(q[1]) + int(q[2])):
				var xf := _xf(g.isle, row, g.mid)
				var s := xf.basis.get_scale().y
				if xf.basis.y.y > s * 0.6:           # (still upright)
					t.soft.append([i, row, xf.origin, float(SOFT[q[0]][0]) * s, float(SOFT[q[0]][1]) * s * s * s, -1])
					if q[0] in [&"hedge_a", &"wall_a"] and g.isle != TOWN:
						# (nobody walks through one of those: there's a gate somewhere. In town they've got a body already)
						if t.hedge == null:
							t.hedge = StaticBody3D.new()
							t.hedge.collision_layer = 8
							t.hedge.collision_mask = 0
						var own: int = t.hedge.create_shape_owner(t.hedge)
						var sh := BoxShape3D.new()
						sh.size = Vector3(1.76 if q[0] == &"hedge_a" else 2.0, 1.5, 0.5) * s
						t.hedge.shape_owner_add_shape(own, sh)
						t.hedge.shape_owner_set_transform(own, Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, 0.4 * s, 0)))
						t.soft[-1][5] = own
			continue
		var its: Dictionary = b.info[q[0]]
		var rock: bool = its.has("stone") and q[0] != &"rock_d"
		if not rock and not (its.has("stem") and float(its["h"]) > 3.0):
			continue
		if body == null:
			body = StaticBody3D.new()
			body.name = "Trunks"
			body.set_meta("fixed", true)
			body.collision_layer = 1
			body.collision_mask = 0
		var pts := PackedVector3Array()
		if rock:
			pts = _hull_of(q[0])
		for row in range(int(q[1]), int(q[1]) + int(q[2])):
			var xf := _xf(g.isle, row, g.mid)
			var s := xf.basis.y.length()
			if s < 0.05:
				continue
			var own := body.create_shape_owner(body)
			if rock:
				var sh := ConvexPolygonShape3D.new()
				var p2 := PackedVector3Array()
				for p in pts:
					p2.append(p * s)
				sh.points = p2
				body.shape_owner_add_shape(own, sh)
				body.shape_owner_set_transform(own, Transform3D(xf.basis.orthonormalized(), xf.origin))
			else:
				var sh := CylinderShape3D.new()
				sh.radius = float(its["stem"]) * s
				sh.height = 5.0
				body.shape_owner_add_shape(own, sh)
				body.shape_owner_set_transform(own, Transform3D(Basis(), xf.origin + Vector3(0, 2.0, 0)))
				t.stems.append([row, xf.origin, sh.radius, float(its["h"]) * s, own, q[0]])
	if body != null:
		t.body = body
		add_child(body)
	if t.hedge != null:
		add_child(t.hedge)


static var _hulls := {}


## What shape the rocks are, once and for all (it has to come back from the card: not while somebody's playing).
static func stones() -> void:
	var b := plants()
	for kind: StringName in b.info:
		if (b.info[kind] as Dictionary).has("stone") and kind != &"rock_d":
			_hull_of(kind)


static func _hull_of(kind: StringName) -> PackedVector3Array:
	if not _hulls.has(kind):
		var seen := {}
		for p in Art.fetch(plants().meshes[kind][1] as Mesh, 0)[Mesh.ARRAY_VERTEX]:
			seen[(p as Vector3).snapped(Vector3.ONE * 0.05)] = true
		_hulls[kind] = PackedVector3Array(seen.keys())
	return _hulls[kind]


## Host: vehicle `v` on its way through the trees: what it's fast and heavy enough for comes down.
## Gives how many m/s that costs it.
func ram(v, dt: float) -> float:
	var vel: Vector3 = v.linear_velocity
	var speed := vel.length()
	hit_at = Vector3.INF
	if speed < 2.5 or _solid.is_empty():
		return 0.0
	var xf: Transform3D = v.global_transform
	var inv := xf.affine_inverse()
	var lv: Vector3 = inv.basis * vel * maxf(dt * 2.0, 0.034)
	var lo: Vector3 = v.sweep_lo + Vector3(minf(lv.x, 0.0), 0.0, minf(lv.z, 0.0))
	var hi: Vector3 = v.sweep_hi + Vector3(maxf(lv.x, 0.0), 0.0, maxf(lv.z, 0.0))
	var reach := (hi - lo).length() * 0.5 + 1.0
	var c := xf * ((lo + hi) * 0.5)
	var lost := 0.0
	for t: Tile in _solid:
		if c.x < t.at.x - reach or c.x > t.at.x + TILE + reach or c.z < t.at.y - reach or c.z > t.at.y + TILE + reach:
			continue
		for s in t.stems:
			var foot: Vector3 = s[1]
			var r: float = s[2]
			if absf(foot.x - c.x) > reach + r or absf(foot.z - c.z) > reach + r or c.y - foot.y > float(s[3]) or c.y < foot.y - 3.0:
				continue
			var q := inv * Vector3(foot.x, clampf(c.y, foot.y, foot.y + float(s[3])), foot.z)
			# (up in the crown it's branches, a good way out from the trunk)
			var wide := r + clampf((c.y - foot.y - 4.0) * 0.25, 0.0, 1.6)
			if q.x < lo.x - wide or q.x > hi.x + wide or q.z < lo.z - wide or q.z > hi.z + wide:
				continue
			# what it takes to snap it
			var work := 2.2e6 * r * r * r / (1.0 + maxf(c.y - foot.y, 0.0) * 0.35)
			var left := speed * speed - 2.0 * work / float(v.mass)
			if left <= 0.0:
				continue
			var cost := speed - sqrt(left)
			lost += cost
			hit_at = xf * Vector3(clampf(q.x, v.sweep_lo.x, v.sweep_hi.x), 0.6, clampf(q.z, v.sweep_lo.z, v.sweep_hi.z))
			hit_r = r
			world._event_all("timber", [t.grove.isle, s[0], vel.normalized(), speed])
	return minf(lost, speed * 0.75)


## Host: an explosion.
func blast(at: Vector3, r: float) -> void:
	for t: Tile in _solid:
		for s in t.stems.duplicate():
			var foot: Vector3 = s[1]
			var d := Vector2(foot.x - at.x, foot.z - at.z).length()
			if d < r * 0.75 and absf(at.y - foot.y) < 8.0 and float(s[2]) < 0.5:
				world._event_all("timber", [t.grove.isle, s[0], Vector3(foot.x - at.x, 0, foot.z - at.z).normalized(), 7.0 * (1.2 - d / r)])


## Everybody: that one comes down.
func timber(isle: int, row: int, dir: Vector3, speed: float, now := true) -> void:
	var id := Vector2i(isle, row)
	if gone.has(id):
		return
	gone[id] = [dir, speed]
	var g: Grove = null
	for o: Grove in _groves:
		if o.isle == isle and row >= o.first and (g == null or o.first > g.first):
			g = o
	if g == null:
		return
	var kind := &""
	var home: Tile = null
	for t: Tile in g.tiles:
		for i in t.groups.size():
			var q: Array = t.groups[i]
			if row >= q[1] and row < q[1] + q[2]:
				kind = q[0]
				home = t
				if not t.live.is_empty():
					t.dirty[i] = true
	if home == null:
		return
	var xf := _xf(isle, row, g.mid)
	var rows: PackedFloat32Array = _isles[isle][1]
	var own := Color(rows[row * PER + 13], rows[row * PER + 14], rows[row * PER + 15], rows[row * PER + 12])
	for k in 12:
		if k % 4 != 3:
			rows[row * PER + k] = 0.0
	_isles[isle][1] = rows
	for i in range(home.stems.size() - 1, -1, -1):
		if home.stems[i][0] == row:
			if home.body != null:
				home.body.shape_owner_set_disabled(home.stems[i][4], true)
			home.stems.remove_at(i)
	if g.inst.is_valid() and row < g.first + g.trees:
		RenderingServer.multimesh_set_buffer(g.mm, rows.slice(g.first * PER, (g.first + g.trees) * PER))
	if not now or not is_inside_tree():
		return
	_topple(isle, kind, xf, own, dir, speed)


## The tree itself, on its way down, and what's left of it in the ground.
func _topple(isle: int, kind: StringName, xf: Transform3D, own: Color, dir: Vector3, speed: float) -> void:
	var its: Dictionary = plants().info[kind]
	var s := xf.basis.y.length()
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_to(xf.origin) > 420.0:
		return
	var mat: ShaderMaterial = _isles[isle][2]
	var make := func(k: StringName, scale_to: float) -> MultiMeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = plants().meshes[k][0]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * scale_to), Vector3.ZERO))
		mm.set_instance_custom_data(0, Color(fposmod(own.a, 1.0), own.r, own.g, own.b))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.set_instance_shader_parameter("reach", Vector4(-10.0, 400.0, 4.0, 0.6))
		mi.visibility_range_end = 420.0
		add_child(mi)
		return mi
	var stub: MultiMeshInstance3D = make.call(&"stump_a", float(its["stem"]) * s / 0.31)
	stub.global_position = xf.origin
	var tree: MultiMeshInstance3D = make.call(kind, s)
	var flat := Vector3(dir.x, 0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
	var foot := xf.origin + Vector3(0, float(its["stem"]) * s * 1.2, 0)
	tree.global_transform = Transform3D(xf.basis.orthonormalized(), foot)
	var high := float(its["h"]) * s
	# how far over it can go: till the crown lies on the ground there
	var tip := foot + flat * high * 0.8
	var ground := Isle.height(tip.x, tip.z)
	ground = 0.0 if ground < -8.9 else ground
	var end := PI * 0.5 - atan2(float(its["r"]) * s * 0.42, high * 0.8) + clampf(atan2(foot.y - ground, high * 0.8), -0.5, 0.5)
	_falling.append([tree, foot, flat.cross(Vector3.UP) * -1.0, 0.05, clampf(speed * 0.09, 0.25, 1.2), end, high, 0.0, xf.basis.orthonormalized(), stub])
	world.sfx.play_at("crunch", foot + Vector3(0, 1, 0), 2.0, 0.75)
	Fx.splinters(self, foot + Vector3(0, 0.6, 0), Color("#C49A62"), 14, 0.4, 3.5)
	Fx.dust(self, foot + Vector3(0, 0.4, 0), 0.8, Color("#8A7048"))
	while _falling.size() > 40:
		var old: Array = _falling.pop_front()
		old[0].queue_free()
		old[9].queue_free()


func _fall(delta: float) -> void:
	for f in _falling:
		if f[7] > 0.0:
			continue
		var n: Node3D = f[0]
		f[4] += 1.5 * 9.8 / float(f[6]) * sin(f[3]) * delta
		f[3] += f[4] * delta
		if f[3] > f[5]:
			f[3] = f[5]
			if f[4] > 0.35:
				if not f.has("thud"):
					f.append("thud")
					var mid: Vector3 = f[1] + (Basis(f[2], f[3]) * Vector3.UP) * float(f[6]) * 0.6
					world.sfx.play_at("thud", mid, clampf(-2.0 + float(f[6]) * 0.6, -2.0, 6.0), 0.6)
					world.sfx.play_at("crunch", mid, 0.0, 0.9)
					for k in 3:
						Fx.dust(self, f[1] + (Basis(f[2], f[3]) * Vector3.UP) * float(f[6]) * (0.45 + 0.2 * k) + Vector3(0, 0.4, 0), 1.2, Color("#8E9A5C") if k else Color("#A08A62"))
				f[4] = -f[4] * 0.16
			else:
				f[7] = 1.0
		n.global_transform = Transform3D(Basis(f[2], f[3]) * (f[8] as Basis), f[1])


## The crops, the flowers and the bushes under a vehicle lie down, the way it went. (A bush is something
## to get through: gives how many kilos of them it had to push over.)
func _trample(v) -> float:
	var p: Vector3 = v.global_position
	var heavy := 0.0
	# (its nose may well be in the next square already)
	var r := maxf(absf(v.sweep_lo.z), absf(v.sweep_hi.z)) + 1.0
	for t: Tile in _solid:
		if p.x > t.at.x - r and p.x < t.at.x + TILE + r and p.z > t.at.y - r and p.z < t.at.y + TILE + r:
			heavy += _trample_in(t, v)
	return heavy


func _trample_in(t: Tile, v) -> float:
	var p: Vector3 = v.global_position
	_read(t)
	var xf: Transform3D = v.global_transform
	var inv := xf.affine_inverse()
	var lo: Vector3 = v.sweep_lo
	var hi: Vector3 = v.sweep_hi
	var reach := maxf(absf(lo.z), absf(hi.z)) + 0.5
	var ahead: Vector3 = v.linear_velocity.normalized()
	var flat := Vector3(ahead.x, 0, ahead.z).normalized()
	if flat == Vector3.ZERO:
		return 0.0
	var mid := t.grove.mid
	var some := {}
	var down := PackedInt32Array()
	for i in range(floori((p.x - reach) * 0.5), floori((p.x + reach) * 0.5) + 1):
		for j in range(floori((p.z - reach) * 0.5), floori((p.z + reach) * 0.5) + 1):
			var c = t.cells.get(Vector2i(i, j))
			if c == null:
				continue
			var left := PackedInt32Array()
			for row in c[1]:
				var q := inv * _xf(t.grove.isle, row, mid).origin
				if q.x < lo.x or q.x > hi.x or q.z < lo.z or q.z > hi.z or q.y > hi.y or q.y < lo.y - 1.2:
					left.append(row)
					continue
				down.append(row)
				some[c[0]] = true
			c[1] = left
	var heavy := 0.0
	var heaps := PackedInt32Array()
	for k in range(t.soft.size() - 1, -1, -1):
		var b: Array = t.soft[k]      # [group, row, where, how far round, how heavy]
		var q := inv * (b[2] as Vector3)
		var r: float = b[3] * 0.55
		if q.x < lo.x - r or q.x > hi.x + r or q.z < lo.z - r or q.z > hi.z + r or q.y > hi.y or q.y < lo.y - 1.6:
			continue
		t.soft.remove_at(k)
		if int(b[5]) >= 0 and t.hedge != null:
			t.hedge.shape_owner_clear_shapes(b[5])
		some[b[0]] = true
		heavy += b[4]
		if t.groups[b[0]][0] == &"wall_a":
			_topple_wall(t, b, v)
			heaps.append(b[1])
			continue
		down.append(b[1])
		if heavy < 400.0:
			Fx.leaves(self, (b[2] as Vector3) + Vector3(0, 0.6, 0), 22 + int(14.0 * float(b[3])), Color("#6B9A3E"), Vector3(1.0, 0.6, 1.0) * float(b[3]) * 0.6, v.linear_velocity)
			world.sfx.play_at("rustle", b[2], 4.0, randf_range(0.8, 1.05))
	if not heaps.is_empty():
		_lay(t.grove.isle, heaps, flat, true)
	if not down.is_empty():
		_lay(t.grove.isle, down, flat)
	elif heaps.is_empty():
		return 0.0
	if not t.live.is_empty():
		for i in some:
			t.dirty[i] = true
	return heavy


## A length of field wall comes down: stones fly, a heap is left (that's _lay's doing).
func _topple_wall(t: Tile, b: Array, v) -> void:
	var xf := _xf(t.grove.isle, b[1], t.grove.mid)
	var push: Vector3 = v.linear_velocity
	var hard := push.length()
	var bits: Array = []
	for i in 16:
		var at := xf * Vector3(randf_range(-0.95, 0.95), randf_range(0.1, 0.95), randf_range(-0.2, 0.2))
		var s := randf_range(0.09, 0.2)
		var own := Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0)).scaled_local(Vector3(s * 1.4, s * 0.7, s))
		bits.append([at, own, push * randf_range(0.35, 0.95) + Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 2.0 + hard * 0.22), randf_range(-1.6, 1.6)), randf_range(2.0, 9.0),
			Color("#8F867A").lightened(randf_range(0.0, 0.2)).darkened(randf_range(0.0, 0.3)), s])
	Burst.throw(world.level_root, "chunk", bits, xf.origin.y + 0.05)
	Fx.dust(world.level_root, xf * Vector3(0, 0.4, 0), 1.2, Color("#A79C8C"))
	world.sfx.play_at("crunch", xf.origin, clampf(-6.0 + hard * 0.5, -4.0, 4.0), randf_range(0.8, 1.0))


## Which crops stand where in square `t`, once somebody's going through it.
func _read(t: Tile) -> void:
	if t.cells.has("read"):
		return
	t.cells["read"] = true
	var rows: PackedFloat32Array = _isles[t.grove.isle][1]
	for i in t.groups.size():
		var q: Array = t.groups[i]
		if not CROPS.has(q[0]):
			continue
		for row in range(int(q[1]), int(q[1]) + int(q[2])):
			var c := Vector2i(floori((rows[row * PER + 3] + t.grove.mid.x) * 0.5), floori((rows[row * PER + 11] + t.grove.mid.z) * 0.5))
			if not t.cells.has(c):
				t.cells[c] = [i, []]
			(t.cells[c][1] as Array).append(row)
	for c in t.cells:
		if c is Vector2i:
			t.cells[c][1] = PackedInt32Array(t.cells[c][1])


## Plants `rows` lie down the way `flat` points, each a bit differently.
func _lay(isle: int, rows: PackedInt32Array, flat: Vector3, walls := false) -> void:
	var data: PackedFloat32Array = _isles[isle][1]
	_isles[isle][1] = null           # (or every one of them would cost a copy of the whole island)
	var over := flat.cross(Vector3.UP).normalized() * -1.0
	for row in rows:
		var o := row * PER
		var own := Basis(Vector3(data[o], data[o + 4], data[o + 8]), Vector3(data[o + 1], data[o + 5], data[o + 9]), Vector3(data[o + 2], data[o + 6], data[o + 10]))
		var b := Basis(over, 1.42 - 0.12 * float(row % 3)) * Basis(Vector3.UP, 0.25 * float(row % 5 - 2)) * own
		if walls:
			b = Basis(Vector3.UP, 0.16 * float(row % 5 - 2)) * own * Basis.from_scale(Vector3(0.92, 0.24, 1.9))
		for k in 3:
			data[o + k] = b[k].x
			data[o + 4 + k] = b[k].y
			data[o + 8 + k] = b[k].z
		data[o + 7] += 0.05
	_isles[isle][1] = data


## Every peer: one of the towns' plants (an entry of `planted`) went down with what it grew on (smash.gd).
func flatten(p: Array, dir: Vector3) -> void:
	if p.size() < 6:
		return
	var flat := Vector3(dir.x, 0, dir.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.RIGHT
	var at: Vector3 = p[1]
	var row: int = p[5]
	for t: Tile in _grid.get(_key(at.x, at.z), []):
		if t.grove.isle != TOWN:
			continue
		for i in t.groups.size():
			var q: Array = t.groups[i]
			if row >= q[1] and row < q[1] + q[2]:
				_lay(TOWN, PackedInt32Array([row]), flat)
				if not t.live.is_empty():
					t.dirty[i] = true
				return


## How deep in a bush is somebody with their feet at `p`? 0 (not at all) to 1.
func thick(p: Vector3) -> float:
	var most := 0.0
	for t: Tile in _solid:
		if p.x < t.at.x - 2.0 or p.x > t.at.x + TILE + 2.0 or p.z < t.at.y - 2.0 or p.z > t.at.y + TILE + 2.0:
			continue
		for b in t.soft:
			var at: Vector3 = b[2]
			var d := Vector2(at.x - p.x, at.z - p.z).length() / float(b[3])
			if d < 1.0 and absf(at.y - p.y) < 1.6:
				most = maxf(most, 1.0 - d * d)
	return most


## For somebody who comes later: every tree that's down.
func news() -> Array:
	var out: Array = []
	for id: Vector2i in gone:
		out.append([id.x, id.y, gone[id][0], gone[id][1]])
	return out
