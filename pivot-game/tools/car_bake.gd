## Makes what the game loads of a car (assets/cars/<kind>.res) out of what make_cars.py modelled:
##   cd pivot-game/godot; [ONLY=car_sedan,car_van] godot --headless --script ../tools/car_bake.gd
extends SceneTree

const Book = preload("res://scripts/car_book.gd")
var Shade = load(ProjectSettings.globalize_path("res://").path_join("../tools/shade.gd"))
## What a material is to shaders/car.gdshader, in tenths.
const CODE := {"CarPaint": 0, "TaxiPaint": 0, "PolicePaint": 0, "SchoolPaint": 0, "FirePaint": 0, "TrashPaint": 0, "AmbulancePaint": 0, "IcePaint": 0, "MoverBlue": 0, "CarPaint2": 1, "MoverPrint": 1, "Headlight": 2, "TailLight": 3, "CarAmber": 4,
	"TaxiSign": 5, "MarkerAmber": 5, "MarkerRed": 5, "RadioLcd": 5, "SirenRed": 6, "SirenBlue": 7,
	"RailFire": 5, "NavRed": 5, "NavGreen": 5, "NavWhite": 5, "AirScreen": 5, "ScreenSky": 5, "ScreenGround": 5}
const APART := ["WheelFL", "WheelFR", "WheelRL", "WheelRR", "SteeringWheel"]
## How far off its real shape (metres) a car may be from a few steps away, from across the street and
## from further down it (thin.py; a pixel is 1.3 mm wide a metre away on a full HD screen).
const OFF := [0.007, 0.018, 0.04]
const OFF_BIG := [0.012, 0.035, 0.09, 0.22]      # (a plane shows its own self from a good deal further off)
const OFF_JOINTED := [0.009, 0.024, 0.06, 0.15]  # (what digs and lifts: as big as a van, made of thin things)
const HIDDEN := ["Engine"]
const SHADES := ["CarPaint", "TaxiPaint", "PolicePaint", "SchoolPaint", "FirePaint", "TrashPaint", "AmbulancePaint", "IcePaint", "MoverBlue", "CarPaint2", "BigWhite", "Rubber",
	"Waffle", "Strawberry", "Vanilla", "Chocolate", "BigRed"]
## Of what flies or runs on rails, everything does but what's inside it.
const INSIDE := ["CarGlass", "AirCabin", "AirCabin2", "AirSeal", "AirPort", "AirFloor", "AirCarpet", "AirWalnut", "AirCream", "AirGold", "AirNet", "AirScreen", "ScreenSky", "ScreenGround", "AirLime",
	"CarSeat", "CarSeat2", "CarTrim", "AirCardboard", "AirCanvas", "NavRed", "NavGreen", "NavWhite", "SirenRed", "SirenBlue", "CarInner", "CarDark"]


const INSIDE_RAIL := ["RailMint", "RailPanel", "RailFloor", "RailPlank", "RailBlanket", "RailPillow", "RailPaper", "RailFire", "RailLeather", "RailSeat", "RailLino", "RailSpring", "RailRock", "TaxiSign"]


func _lies_inside(n: String) -> bool:
	return n in INSIDE or INSIDE_RAIL.any(func(p: String) -> bool: return n.begins_with(p))


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/car_raw")
	var only := OS.get_environment("ONLY").split(",", false)
	DirAccess.make_dir_recursive_absolute("res://assets/cars")
	for f in DirAccess.get_files_at(raw):
		var n := f.get_basename()
		if f.get_extension() != "glb" or n.ends_with("_far") or (not only.is_empty() and not only.has(n)):
			continue
		if n == "tuning":
			_bake_tuning(raw)
		else:
			_bake(raw, n)
	quit()


## What the workshop puts on a car (tools/make_tuning.py): every part by itself, all of them round the same spot; and where on each
## kind of car such things go. notes: {"spots": {kind: {"hood"|"roof"|"tail"|"end": [y, z, slope, half the width there]}}}
var Cars: GDScript      # (loaded when it's needed: it knows the game's autoloads, which aren't there yet when this file is read)

func _bake_tuning(raw: String) -> void:
	Cars = load("res://scripts/cars.gd")
	var src := _scene(raw.path_join("tuning.glb"))
	var b := Book.new()
	b.kind = "tuning"
	for node in src.find_children("*", "Node3D", true, false):
		var mesh: Mesh = (node as ImporterMeshInstance3D).mesh.get_mesh() if node is ImporterMeshInstance3D else (node as MeshInstance3D).mesh if node is MeshInstance3D else null
		if mesh == null:
			continue
		var solid := _none()
		for s in mesh.get_surface_count():
			_pour(solid, mesh.surface_get_arrays(s), mesh.surface_get_material(s) as BaseMaterial3D, String(node.name), 0.6, b)
		var a: Array = _whole(solid)
		b.parts.append([String(node.name), -1, Transform3D(), a, null, _levels(a, [0.004, 0.012, 0.035, 0.09])])
	src.free()
	var spots := {}
	for k: String in Cars.KINDS.keys() + ["truck_movers"]:
		var path := "res://assets/cars/%s.res" % k
		if ResourceLoader.exists(path):
			spots[k] = _spots(load(path), k)
			print("SPOTS %-14s %s" % [k, str(spots[k])])
	b.notes = {"spots": spots}
	var err := ResourceSaver.save(b, "res://assets/cars/tuning.res", ResourceSaver.FLAG_COMPRESS)
	for e in b.parts:
		print("  %-12s %5d triangles, %s" % [e[0], (e[3][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, str((e[5] as Dictionary).values().map(func(q): return q.size() / 3))])
	print("BAKED tuning %d parts, %d kB, err %d" % [b.parts.size(), FileAccess.get_file_as_bytes("res://assets/cars/tuning.res").size() / 1024, err])


## How high the car is at (x, z), looked at from above (-1: there's nothing), and which way it slopes there.
func _top(tris: Array, x: float, z: float) -> float:
	var best := -1.0
	for q: PackedVector3Array in tris:
		for i in range(0, q.size(), 3):
			var a := q[i]
			var c := q[i + 1]
			var d := q[i + 2]
			if minf(a.x, minf(c.x, d.x)) > x or maxf(a.x, maxf(c.x, d.x)) < x or minf(a.z, minf(c.z, d.z)) > z or maxf(a.z, maxf(c.z, d.z)) < z:
				continue
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 50.0, z), Vector3.DOWN, a, c, d)
			if hit != null:
				best = maxf(best, (hit as Vector3).y)
	return best


func _spots(book: Resource, k: String) -> Dictionary:
	# (`tris`: just the bodywork; `all`: with whatever's been stuck on it already)
	var tris: Array = []
	var all: Array = []
	for i in book.parts.size():
		var e: Array = book.parts[i]
		var n: String = e[0]
		if n.begins_with("Wheel") or n.begins_with("Steering"):
			continue
		var xf: Transform3D = e[2]
		var up: int = e[1]
		var odd := n in ["Spoiler", "TaxiSign", "Siren", "Antenna", "RoofRails", "RoofBox", "Cone", "Ladder", "Horns"]
		while up >= 0:
			odd = odd or book.parts[up][0] in ["Spoiler", "TaxiSign", "Siren", "RoofRails", "RoofBox", "Cone"]
			xf = (book.parts[up][2] as Transform3D) * xf
			up = book.parts[up][1]
		for j in [3, 4]:
			if e[j] == null:
				continue
			var v: PackedVector3Array = xf * (e[j][Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var q := PackedVector3Array()
			for c in e[j][Mesh.ARRAY_INDEX]:
				q.append(v[c])
			all.append(q)
			if not odd:
				tris.append(q)
	var l: float = book.notes["l"]
	var w: float = book.notes["w"]
	var mid: float = book.notes.get("mid", 0.0)
	var cab: Vector4 = Cars.KINDS[k]["cab"] if Cars.KINDS.has(k) else Vector4(2.36, 3.21, 6.3, mid)
	var nose := mid - l * 0.5
	var tail := mid + l * 0.5
	var fore := cab.w - cab.z * 0.5         # where the cab begins...
	var aft := cab.w + cab.z * 0.5          # ...and ends
	var out := {}
	var at := func(z: float, x := 0.0) -> Array:
		var y: float = _top(tris, x, z)
		var y2: float = _top(tris, x, z + 0.16)
		var y1: float = _top(tris, x, z - 0.16)
		return [snappedf(y, 0.001), snappedf(z, 0.001), snappedf(atan2(y2 - y1, 0.32), 0.001) if y1 > 0.0 and y2 > 0.0 and absf(y2 - y1) < 0.2 else 0.0, snappedf(w * 0.5, 0.01)]
	if fore - nose > 0.8:
		out["hood"] = at.call(nose + (fore - nose) * 0.52)
	# the nearest flat bit to the middle of the roof
	var best: Array = [snappedf(_top(tris, 0.0, cab.w + 0.42), 0.001), snappedf(cab.w + 0.42, 0.001), 0.0, snappedf(w * 0.5, 0.01)]      # (behind a taxi's sign)
	for i in 34:
		var z := cab.w + (0.09 * ((i + 1) / 2)) * (1.0 if i % 2 == 0 else -1.0)
		if z < fore + 0.45 or z > minf(aft, tail) - 0.3:
			continue
		var lo := 99.0
		var hi := -99.0
		for x: float in [-0.2, 0.0, 0.2]:
			for dz: float in [-0.3, -0.24, -0.18, -0.12, -0.06, 0.0, 0.06, 0.12, 0.18, 0.24, 0.3]:
				var y := _top(all, x, z + dz)
				lo = minf(lo, y)
				hi = maxf(hi, y)
		if hi - lo < 0.075 and lo > cab.y * 0.7:
			best = [snappedf(_top(all, 0.0, z), 0.001), snappedf(z, 0.001), snappedf(atan2(_top(all, 0.0, z + 0.2) - _top(all, 0.0, z - 0.2), 0.4), 0.001), snappedf(w * 0.5, 0.01)]
			break
	out["roof"] = best
	if tail - aft > 0.5 and not (Cars.KINDS.has(k) and Cars.KINDS[k].has("bed")):
		out["tail"] = at.call(tail - 0.34, 0.42)
		out["deck"] = at.call((aft + tail) * 0.5 + 0.05)
	else:
		out["tail"] = at.call(minf(aft, tail) - 0.42, 0.42)
	# where the bodywork ends at the back, low down: the pipes come out there
	out["end"] = [0.3, snappedf(tail, 0.001), 0.0, snappedf(w * 0.5, 0.01)]
	return out


func _scene(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("can't read " + path)
		return null
	return doc.generate_scene(st, 30.0, false, false) as Node3D


func _bake(raw: String, n: String) -> void:
	var t := Time.get_ticks_msec()
	var src := _scene(raw.path_join(n + ".glb"))
	var b := Book.new()
	b.kind = n
	b.notes = JSON.parse_string(FileAccess.get_file_as_string(raw.path_join(n + ".json")))
	var body := [_none(), _none()]
	var stand := [_none(), _none()]
	var shade := _none()
	var machine := n.begins_with("air_") or n.begins_with("rail_")
	var jointed: bool = b.notes.has("movers")      # (an excavator: it has an arm, and that throws a shadow)
	var own: Array = b.notes.get("moving", APART)
	var off: Array = OFF_BIG if machine else OFF_JOINTED if jointed else OFF
	var hidden: Array = HIDDEN + b.notes.get("hides", [])
	var inside: Array = b.notes.get("inside", [])
	var at := {}
	for node in src.find_children("*", "Node3D", true, false):
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is ImporterMeshInstance3D:
			mesh = (node as ImporterMeshInstance3D).mesh.get_mesh()
		if mesh == null:
			continue
		var place := _place(node, src)
		var solid := _none()
		var glass := _none()
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s) as BaseMaterial3D
			_pour(glass if m.resource_name == "CarGlass" else solid, mesh.surface_get_arrays(s), m, String(node.name), place.origin.y, b)
			if (m.resource_name in SHADES or ((machine or jointed) and not _lies_inside(m.resource_name) and not m.resource_name in inside)) and String(node.name) != "Ramp" and not String(node.name) in hidden:     # (a ramp goes up and down: it casts its own)
				var bit := _none()
				_pour(bit, mesh.surface_get_arrays(s), m, "", 0.0, b)
				if String(node.name).begins_with("Door") or String(node.name) in ["Hood", "Trunk"]:
					_spread(bit, mesh.get_aabb(), 0.014)     # (no thread of light round a shut door)
				_carry(shade, bit, place)
		at[node] = b.parts.size()
		var up: int = at.get(node.get_parent(), -1)
		b.parts.append([String(node.name), up, node.transform, _whole(solid), _whole(glass)])
		if String(node.name) in own and b.parts[-1][3] != null:
			b.parts[-1].append(_levels(b.parts[-1][3], off, 0.008))      # (it turns on every car that drives)
		if String(node.name) in hidden:
			continue
		var into: Array = stand if String(node.name) in own else body
		_carry(into[0], solid, place)
		_carry(into[1], glass, place)
	b.body = _mesh([_whole(body[0]), _whole(body[1])], off, 0.012)
	b.stand = _mesh([_whole(stand[0]), _whole(stand[1]) if jointed else null], off, 0.012)
	# its shadow: the skin (with holes where the windows are), the tyres and a plain floor
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(float(b.notes["w"]) - 0.12, 0.05, float(b.notes["l"]) - 0.3)
	if not machine and not jointed:
		var fl := _none()
		_pour(fl, floor_mesh.get_mesh_arrays(), StandardMaterial3D.new(), "", 0.0, b)
		_carry(shade, fl, Transform3D(Basis(), Vector3(0, float(b.notes.get("under", 0.3)), float(b.notes.get("mid", 0.0)))))
	b.shadow = _shadow(shade, b)
	src.free()
	var fs := _scene(raw.path_join(n + "_far.glb"))
	var far := _none()
	for node in fs.find_children("*", "Node3D", true, false):
		var mesh: Mesh = (node as ImporterMeshInstance3D).mesh.get_mesh() if node is ImporterMeshInstance3D else (node as MeshInstance3D).mesh if node is MeshInstance3D else null
		if mesh == null:
			continue
		var place := _place(node, fs)
		for s in mesh.get_surface_count():
			var bit := _none()
			_pour(bit, mesh.surface_get_arrays(s), mesh.surface_get_material(s) as BaseMaterial3D, "Far", 0.0, b)
			_carry(far, bit, place)
	fs.free()
	b.far = _mesh([_whole(far)], [0.05, 0.12, 0.3])
	var err := ResourceSaver.save(b, "res://assets/cars/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	var lods := ""
	for l in RenderingServer.mesh_get_surface(b.shadow.get_rid(), 0).get("lods", []):
		lods += " / %d" % ((l["index_data"] as PackedByteArray).size() / 6)
	print("BAKED %-12s %d parts, %d kB, %d ms, err %d, shadow %d%s, body%s, stand%s, far%s" % [n, b.parts.size(),
		FileAccess.get_file_as_bytes("res://assets/cars/%s.res" % n).size() / 1024, Time.get_ticks_msec() - t, err, _tris(b.shadow), lods, _said(b.body), _said(b.stand), _said(b.far)])


func _said(m: ArrayMesh) -> String:
	var t := ""
	for s in m.get_surface_count():
		t += " | %d" % (m.surface_get_array_index_len(s) / 3)
		for l in RenderingServer.mesh_get_surface(m.get_rid(), s).get("lods", []):
			t += "/%d" % ((l["index_data"] as PackedByteArray).size() / (12 if m.surface_get_array_len(s) > 65535 else 6))
	return t


## Two of them: one to stand next to, and one for across the street (no trim, plain drums for wheels).
func _shadow(shade: Dictionary, b: Resource) -> ArrayMesh:
	var w: Array = Shade.weld(shade["v"], shade["i"])
	var pos: PackedVector3Array = w[0]
	var near := PackedInt32Array()
	var far := PackedInt32Array()
	var drums := PackedInt32Array()
	var wr: float = b.notes["wr"]
	var wheels: Array = []
	var big: Array = []      # (a truck's front wheels are bigger than the ones at the back)
	for p in b.parts:
		if String(p[0]).begins_with("Wheel"):
			wheels.append((p[2] as Transform3D).origin)
			big.append(float(b.notes["radii"][(b.notes["wheel_names"] as Array).find(p[0])]) if b.notes.has("radii") else wr)
	for e in b.notes.get("wheels", []):
		if String(e[0]) != "":
			wheels.append(Vector3(e[1], e[2], e[3]))
			big.append(wr)
	var extra := pos.duplicate()
	for i in wheels.size():
		Shade.drum(extra, drums, wheels[i], big[i], 0.2 * float(big[i]) / 0.3)
	for e in Shade.pieces(pos, w[1]):
		var box: AABB = e[0]
		var size := box.size.length()
		if size < 0.2:
			continue
		near.append_array(e[1])
		var wheel := false
		for at in wheels:
			if box.get_center().distance_to(at) < 0.35 and absf(box.size.y - box.size.z) < wr * 0.2 and box.size.y < wr * 2.5:
				wheel = true
		if not wheel and size > 1.1:
			far.append_array(e[1])
	var a: Array = Shade.weld(pos, near, 0.012)
	var c: Array = Shade.weld(pos, far, 0.05)
	near = Shade.thin(a[0], a[1], 0.006)
	far = Shade.thin(c[0], c[1], 0.04)
	# all in one: the near one's corners, the far one's, the drums'
	var all: PackedVector3Array = a[0].duplicate()
	var k := all.size()
	all.append_array(c[0])
	for i in far.size():
		far[i] += k
	k = all.size() - pos.size()
	all.append_array(extra.slice(pos.size()))
	for i in drums:
		far.append(i + k)
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = all
	a2[Mesh.ARRAY_INDEX] = far
	var plain: Dictionary = _levels(a2, [0.09])      # (from further down the street: a box will do)
	return Shade.build(all, near, {0.03: far} if plain.is_empty() else {0.03: far, 0.09: plain.values()[0]})


## Makes a panel `by` wider all round, in the two directions it's widest.
func _spread(bit: Dictionary, box: AABB, by: float) -> void:
	var mid := box.get_center()
	var half := box.size * 0.5
	var thin := box.size.min_axis_index()
	var v: PackedVector3Array = bit["v"]
	for i in v.size():
		var p := v[i]
		for k in 3:
			if k != thin:
				p[k] += by * clampf((p[k] - mid[k]) / maxf(half[k], 0.01), -1.0, 1.0)
		v[i] = p
	bit["v"] = v


func _tris(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += m.surface_get_array_index_len(s) / 3
	return n


func _place(node: Node3D, root: Node) -> Transform3D:
	var xf := node.transform
	var up := node.get_parent()
	while up != null and up != root:
		if up is Node3D:
			xf = (up as Node3D).transform * xf
		up = up.get_parent()
	return xf


## Corners: [places, normals, colours, uv, uv2, triangles].
func _none() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()}


## One of the model's surfaces, with what it's made of written into its corners.
func _pour(into: Dictionary, a: Array, m: BaseMaterial3D, part: String, up: float, b: Resource) -> void:
	var name := m.resource_name
	var code: int = CODE.get(name, 10)
	if name == "CarGlass":
		code = 9
	elif code == 2 and (part.begins_with("Tail") or part.begins_with("BumperR") or part.begins_with("Trunk")):
		code = 8     # (the white bit of a tail lamp: that's for reversing)
	if code == 0:
		b.paint = m.albedo_color
	elif code == 1:
		b.paint2 = m.albedo_color
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var base: int = into["v"].size()
	var col := m.albedo_color
	col.a = code / 10.0
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(col)
	var u := PackedVector2Array()
	u.resize(v.size())
	u.fill(Vector2(m.roughness, m.metallic))
	var w := PackedVector2Array()
	w.resize(v.size())
	for i in v.size():
		w[i] = Vector2(0.0, v[i].y + up)
	into["v"].append_array(v)
	into["n"].append_array(a[Mesh.ARRAY_NORMAL])
	into["c"].append_array(c)
	into["u"].append_array(u)
	into["w"].append_array(w)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out: PackedInt32Array = into["i"]
	for i in idx:
		out.append(base + i)
	into["i"] = out


func _carry(into: Dictionary, bit: Dictionary, xf: Transform3D) -> void:
	var base: int = into["v"].size()
	into["v"].append_array(xf * (bit["v"] as PackedVector3Array))
	into["n"].append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (bit["n"] as PackedVector3Array))
	into["c"].append_array(bit["c"])
	into["u"].append_array(bit["u"])
	into["w"].append_array(bit["w"])
	var out: PackedInt32Array = into["i"]
	for i in bit["i"]:
		out.append(base + i)
	into["i"] = out


## As Godot's own surface arrays (null: nothing there).
func _whole(d: Dictionary) -> Variant:
	if (d["v"] as PackedVector3Array).is_empty():
		return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	a[Mesh.ARRAY_COLOR] = d["c"]
	a[Mesh.ARRAY_TEX_UV] = d["u"]
	a[Mesh.ARRAY_TEX_UV2] = d["w"]
	a[Mesh.ARRAY_INDEX] = d["i"]
	return a


func _plain(d: Dictionary) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	a[Mesh.ARRAY_INDEX] = d["i"]
	return a


func _mesh(surfs: Array, off: Array, px := 0.0) -> ArrayMesh:
	var im := ImporterMesh.new()
	for a in surfs:
		if a != null:
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], _levels(a, off, px))
	return im.get_mesh()


## {metres off: its triangles}, as Godot wants its levels of detail. `px`: what nobody can see from
## outside goes (looked for in pictures with pixels that big; 0: it all stays).
func _levels(a: Array, off: Array, px := 0.0) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n := v.size()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var key := PackedInt32Array()
	key.resize(n)
	var tone := PackedVector3Array()
	tone.resize(n)
	if a[Mesh.ARRAY_COLOR] != null:
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var had := {}
		for i in n:
			var k := [col[i], uv[i]]
			if not had.has(k):
				had[k] = had.size()
			key[i] = had[k]
			tone[i] = Vector3(col[i].r, col[i].g, col[i].b)
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	nr.resize(n)
	var dir := OS.get_temp_dir() if OS.get_environment("THIN_TMP") == "" else OS.get_environment("THIN_TMP")
	var from := dir.path_join("thin_%d_in.bin" % OS.get_process_id())
	var to := dir.path_join("thin_%d_out.bin" % OS.get_process_id())
	var f := FileAccess.open(from, FileAccess.WRITE)
	f.store_buffer(PackedInt32Array([off.size()]).to_byte_array())
	f.store_buffer(PackedFloat32Array(off).to_byte_array())
	f.store_buffer(PackedFloat32Array([px]).to_byte_array())
	f.store_buffer(PackedInt32Array([n, ix.size()]).to_byte_array())
	f.store_buffer(v.to_byte_array())
	f.store_buffer(nr.to_byte_array())
	f.store_buffer(tone.to_byte_array())
	f.store_buffer(key.to_byte_array())
	f.store_buffer(ix.to_byte_array())
	f.close()
	var said: Array = []
	if OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/thin.py"), from, to], said, true) != 0:
		push_error("thin.py: " + "".join(said))
		return {}
	if OS.has_environment("SAY"):
		print("".join(said))
	var got := FileAccess.get_file_as_bytes(to).to_int32_array()
	DirAccess.remove_absolute(from)
	DirAccess.remove_absolute(to)
	var out := {}
	var at := 0
	var last := ix.size()
	for e in off:
		var m := got[at]
		if m > 0 and m < last * 0.85:      # (hardly any better: not worth the memory)
			out[float(e)] = got.slice(at + 1, at + 1 + m)
			last = m
		at += 1 + m
	return out
