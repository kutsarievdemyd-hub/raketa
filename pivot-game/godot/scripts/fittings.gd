## The doors and windows of a building that's open (shell.gd): real frames in real openings,
## glass that breaks, doors that swing out of your way. Every mesh is made once per size and
## look, and shared.
## All of them are made in the opening's own frame: x across it, y up from its foot, z out of
## the wall (0 at the wall's face, minus its thickness at the other side).
extends RefCounted

const Art = preload("res://scripts/art.gd")

static var _meshes := {}
static var _glass: StandardMaterial3D


static func reset() -> void:
	_meshes.clear()


static func glass_mat() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.8, 0.91, 0.95, 0.12)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.03
		_glass.metallic_specular = 0.9
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass


## Boxes [centre, size, material (, how round)] welded into one mesh.
static func _weld(key: String, parts: Callable) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var by := {}
	for p in parts.call():
		if not by.has(p[2]):
			by[p[2]] = SurfaceTool.new()
		var size: Vector3 = p[1]
		var small := minf(size.x, minf(size.y, size.z))
		var r: float = p[3] if p.size() > 3 else minf(small * 0.25, 0.012)
		var m: Mesh
		if r < 0.002:
			m = BoxMesh.new()
			m.size = size
		else:
			m = Art.rounded_box(size, r, 1)
		(by[p[2]] as SurfaceTool).append_from(m, 0, Transform3D(p[4] if p.size() > 4 else Basis(), p[0]))
	var am := ArrayMesh.new()
	for m in by:
		(by[m] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, m)
	_meshes[key] = am
	return am


static func _put(parent: Node3D, mesh: Mesh, far: float = 60.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = far
	mi.layers |= Art.INDOORS
	parent.add_child(mi)
	return mi


## Fills the opening `fit` of building `sh`: `node` is its frame, `size` its width and height.
static func make(sh: Node3D, fit: Dictionary, node: Node3D, size: Vector2, thick: float, g: Dictionary) -> void:
	match String(fit["kind"]):
		"win":
			_window(sh, fit, node, size, thick, g)
		"shop":
			_shop_window(sh, fit, node, size, thick, g)
		_:
			_door(sh, fit, node, size, thick, g)


# ------------------------------------------------------------------ windows

static func frame_mat(pre: String) -> StandardMaterial3D:
	return Art.flat({"": Color("#F4F1EA"), "l": Color("#2E3238"), "m": Color("#5A5F66")}.get(pre, Color("#F4F1EA")), 0.5, 0.0 if pre == "" else 0.3)


static func _window(sh: Node3D, fit: Dictionary, node: Node3D, size: Vector2, thick: float, g: Dictionary) -> void:
	var pre: String = g.get("pre", "")
	var w := size.x
	var h := size.y
	var m := frame_mat(pre)
	var mesh := _weld("win|%.2f|%.2f|%.2f|%s" % [w, h, thick, pre], func() -> Array:
		var ps: Array = []
		var o := 0.15   # (as wide as it's painted from afar)
		for s in [-1.0, 1.0]:
			ps.append([Vector3(s * (w * 0.5 + o * 0.5), h * 0.5, 0.012), Vector3(o, h + o * 2.0, 0.05), m])
			ps.append([Vector3(0, h * 0.5 + s * (h * 0.5 + o * 0.5), 0.012), Vector3(w, o, 0.05), m])
			ps.append([Vector3(s * (w * 0.5 - 0.015), h * 0.5, -thick * 0.5), Vector3(0.03, h, thick + 0.02), m])
			ps.append([Vector3(0, h * 0.5 + s * (h * 0.5 - 0.015), -thick * 0.5), Vector3(w - 0.06, 0.03, thick + 0.02), m])
			ps.append([Vector3(s * (w * 0.5 - 0.055), h * 0.5, -0.1), Vector3(0.05, h - 0.06, 0.05), m])
			ps.append([Vector3(0, h * 0.5 + s * (h * 0.5 - 0.055), -0.1), Vector3(w - 0.16, 0.05, 0.05), m])
			# the casing on the room's side
			ps.append([Vector3(s * (w * 0.5 + 0.035), h * 0.5, -thick - 0.01), Vector3(0.07, h + 0.14, 0.025), m])
		ps.append([Vector3(0, h + 0.035, -thick - 0.01), Vector3(w, 0.07, 0.025), m])
		ps.append([Vector3(0, -0.02, -thick - 0.06), Vector3(w + 0.24, 0.035, 0.16), m])
		ps.append([Vector3(0, h * 0.5, -0.1), Vector3(0.04, h - 0.12, 0.045), m])
		ps.append([Vector3(0, h * 0.64, -0.1), Vector3(w - 0.12, 0.036, 0.045), m])
		return ps)
	_put(node, mesh, 90.0)
	sh.pane(fit, node, Vector3(0, h * 0.5, -0.1), Vector2(w - 0.12, h - 0.12))


static func _shop_window(sh: Node3D, fit: Dictionary, node: Node3D, size: Vector2, thick: float, g: Dictionary) -> void:
	var w := size.x
	var h := size.y
	var tone: Color = g.get("tone", Color("#2B2F36"))
	var m := Art.flat(tone, 0.45, 0.25)
	var board := Art.surface("wood", 1.2, Color(0.8, 0.66, 0.52))
	var step: float = g.get("bar", 3.4)
	var mesh := _weld("shop|%.2f|%.2f|%.2f|%s|%.1f" % [w, h, thick, tone.to_html(), step], func() -> Array:
		var ps: Array = []
		var o := 0.12
		for s in [-1.0, 1.0]:
			ps.append([Vector3(s * (w * 0.5 + o * 0.5 - 0.02), h * 0.5, -0.03), Vector3(o, h + o * 2.0 - 0.04, 0.14), m])
			ps.append([Vector3(0, h * 0.5 + s * (h * 0.5 + o * 0.5 - 0.02), -0.03), Vector3(w - 0.03, o, 0.14), m])
			ps.append([Vector3(s * (w * 0.5 - 0.01), h * 0.5, -thick * 0.5 - 0.04), Vector3(0.02, h, thick - 0.08), m])
		ps.append([Vector3(0, h - 0.01, -thick * 0.5 - 0.04), Vector3(w, 0.02, thick - 0.08), m])
		var k := maxi(1, int(round(w / step)))
		for i in range(1, k + (0 if k > 1 else 1)):
			ps.append([Vector3(-w * 0.5 + w * i / maxf(k, 2.0) if k == 1 else -w * 0.5 + w * i / k, h * 0.5, -0.05), Vector3(0.06, h, 0.09), m])
		# the board things are shown off on
		ps.append([Vector3(0, -0.02, -thick - 0.1), Vector3(w + 0.1, 0.04, 0.36), board])
		return ps)
	_put(node, mesh, 110.0)
	sh.pane(fit, node, Vector3(0, h * 0.5, -0.05), Vector2(w - 0.02, h - 0.02))


## What's left in the frame of a broken pane: teeth all round the edge.
static func teeth(parent: Node, at: Vector3, size: Vector2, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + int(size.x * 100.0)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	for side in 4:
		var l := size.x if side < 2 else size.y
		var u := -l * 0.5
		while u < l * 0.5 - 0.05:
			var wide := minf(rng.randf_range(0.08, 0.36), l * 0.5 - u)
			if rng.randf() < 0.72:
				var tall := rng.randf_range(0.05, 0.3) * (1.0 if side != 0 else 1.3)
				var tip := u + wide * rng.randf_range(0.1, 0.9)
				var pts: Array = [Vector2(u, 0), Vector2(u + wide, 0), Vector2(tip, tall)]
				for p in pts:
					var q: Vector2 = [Vector2(p.x, -hh + p.y), Vector2(p.x, hh - p.y), Vector2(-hw + p.y, p.x), Vector2(hw - p.y, p.x)][side]
					vs.append(at + Vector3(q.x, q.y, 0))
					ns.append(Vector3(0, 0, 1))
			u += wide
	if vs.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_NORMAL] = ns
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = _teeth_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	parent.add_child(mi)


static var _tm: StandardMaterial3D

static func _teeth_mat() -> StandardMaterial3D:
	if _tm == null:
		_tm = StandardMaterial3D.new()
		_tm.albedo_color = Color(0.82, 0.94, 0.98, 0.42)
		_tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tm.roughness = 0.05
		_tm.metallic_specular = 1.0
		_tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _tm


# ------------------------------------------------------------------ doors

const LOOKS := {
	# style: [the leaf's colour (null: the door's own), how much of it is glass from the top, the frame's colour]
	"flat": [null, 0.0, "#F4F1EA"], "street": [null, 0.3, "#F4F1EA"], "shop": ["#3B2A1E", 0.86, "#3B2A1E"], "inner": ["#EFE8DA", 0.0, "#F4F1EA"],
	"glass": ["#8E98A3", 0.94, "#8E98A3"], "back": ["#6E7780", 0.18, "#5A5F66"], "big": [null, 0.0, "#F4F1EA"],
	"lobby": ["#D9B44A", 0.93, "#D9B44A"], "steel": ["#2B2F36", 0.92, "#2B2F36"],
}


static func _door(sh: Node3D, fit: Dictionary, node: Node3D, size: Vector2, thick: float, g: Dictionary) -> void:
	var style: String = g.get("style", "flat")
	var w := size.x
	var h := size.y
	var inside: bool = fit["slab"] >= 4
	if style in ["gate", "unit"]:
		_gate(sh, fit, node, size, thick, g)
		return
	var L: Array = LOOKS.get(style, LOOKS["flat"])
	var own: Color = Color("#7A4A32")
	if g.get("m") != null:
		var gm: Material = Art.solid_of(g["m"])
		if gm is StandardMaterial3D:
			own = gm.albedo_color
	if style == "flat" and inside:
		own = [Color("#7A4A32"), Color("#5E6B4E"), Color("#3D5A80"), Color("#8C2F39"), Color("#C9A57A")][absi(hash(fit["i"] * 13 + sh.idx)) % 5]
	var leaf_c: Color = Color(L[0]) if L[0] != null else own
	var frame_c := Color(L[2])
	var fm := Art.flat(frame_c, 0.45, 0.3 if style in ["glass", "steel", "back"] else 0.7 if style == "lobby" else 0.0)
	# the frame round it, both sides
	var fw := 0.05
	node.add_child(_casing(w, h, thick, fw, fm, frame_c))
	if style == "arch":
		return
	var two := w > 1.75
	var lw := (w - fw * 2.0) / (2.0 if two else 1.0)
	var lh := h - fw
	var glassy: float = L[1]
	var leaves: Array = []
	for i in (2 if two else 1):
		var s := -1.0 if i == 0 else 1.0
		var piv := Node3D.new()
		var zc := -0.07 if not inside else -thick * 0.5
		piv.position = Vector3(s * (w * 0.5 - fw), 0, zc)
		node.add_child(piv)
		_put(piv, _leaf(lw - 0.008, lh - 0.012, leaf_c, glassy, style, -s), 70.0)
		var mid := Vector3(-s * lw * 0.5, lh * 0.5, 0)
		if glassy > 0.0:
			var gh := (lh - 0.16) * glassy
			var pane := Art.mesh_box(piv, Vector3(-s * lw * 0.5, lh - 0.09 - gh * 0.5, 0), Vector3(lw - 0.18, gh, 0.012), glass_mat(), Basis(), 0.0)
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var body := StaticBody3D.new()
		var cs := Art.shape_box(body, mid, Vector3(lw - 0.01, lh, 0.06))
		body.set_meta("door", [sh.idx, fit["i"]])
		piv.add_child(body)
		leaves.append({"pivot": piv, "sign": s, "shape": cs, "mid": mid, "size": Vector3(lw, lh, 0.05)})
	fit["leaves"] = leaves
	fit["k"] = 0.0
	fit["at"] = Vector3(0, 1.0, -thick * 0.5)


static func _casing(w: float, h: float, thick: float, fw: float, fm: Material, c: Color) -> MeshInstance3D:
	var mesh := _weld("case|%.2f|%.2f|%.2f|%s" % [w, h, thick, c.to_html()], func() -> Array:
		var ps: Array = []
		for s in [-1.0, 1.0]:
			ps.append([Vector3(s * (w * 0.5 - fw * 0.5), h * 0.5, -thick * 0.5), Vector3(fw, h, thick + 0.012), fm])
			for z in [0.008, -thick - 0.008]:
				ps.append([Vector3(s * (w * 0.5 + 0.03), h * 0.5 + 0.035, z), Vector3(0.1, h + 0.07, 0.024), fm])
		ps.append([Vector3(0, h - fw * 0.5, -thick * 0.5), Vector3(w - fw * 2.0, fw, thick + 0.012), fm])
		for z in [0.008, -thick - 0.008]:
			ps.append([Vector3(0, h + 0.03, z), Vector3(w - 0.04, 0.1, 0.024), fm])
		return ps)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 70.0
	mi.layers |= Art.INDOORS
	return mi


## One leaf of a door, its hinge at x = 0; it lies towards `dir`.
static func _leaf(w: float, h: float, c: Color, glassy: float, style: String, dir: float) -> ArrayMesh:
	return _weld("leaf|%.2f|%.2f|%s|%.2f|%s|%d" % [w, h, c.to_html(), glassy, style, int(dir)], func() -> Array:
		var metal := style in ["glass", "back", "steel"]
		var m := Art.flat(c, 0.42 if metal else 0.55, 0.5 if metal else 0.75 if style == "lobby" else 0.0)
		var dark := Art.flat(c.darkened(0.16), 0.6)
		var brass := Art.flat(Color("#D9B44A") if not metal else Color("#C9CED6"), 0.28, 0.85)
		var x := dir * w * 0.5
		var ps: Array = []
		if glassy > 0.0:
			var gh := (h - 0.16) * glassy
			var low := h - 0.09 - gh
			for s in [-1.0, 1.0]:
				ps.append([Vector3(x + s * (w * 0.5 - 0.045), h * 0.5, 0), Vector3(0.09, h, 0.045), m])
			ps.append([Vector3(x, h - 0.045, 0), Vector3(w - 0.18, 0.09, 0.045), m])
			ps.append([Vector3(x, low * 0.5 + 0.005, 0), Vector3(w - 0.18, low, 0.045), m])
			if low > 0.5:
				for z in [-1.0, 1.0]:
					ps.append([Vector3(x, low * 0.5, z * 0.02), Vector3(w - 0.34, low - 0.24, 0.016), dark])
		else:
			ps.append([Vector3(x, h * 0.5, 0), Vector3(w, h, 0.045), m])
			# panels, two above and two below, on both faces
			for z in [-1.0, 1.0]:
				for e in [[0.28, 0.42], [0.73, 0.4]]:
					for s in ([-1.0, 1.0] if w > 0.7 else [0.0]):
						var pw := w * (0.33 if w > 0.7 else 0.62)
						ps.append([Vector3(x + s * w * 0.215, h * e[0], z * 0.022), Vector3(pw, h * e[1], 0.016), dark, 0.007])
						ps.append([Vector3(x + s * w * 0.215, h * e[0], z * 0.029), Vector3(pw - 0.09, h * e[1] - 0.09, 0.01), m, 0.004])
		# the handle, both sides, away from the hinge
		var hx := dir * (w - 0.075)
		for z in [-1.0, 1.0]:
			if style in ["shop", "glass", "lobby", "steel"]:
				ps.append([Vector3(hx, 1.08, z * 0.07), Vector3(0.026, 0.5, 0.026), brass])
				for y in [0.88, 1.28]:
					ps.append([Vector3(hx, y, z * 0.045), Vector3(0.02, 0.02, 0.06), brass])
			else:
				ps.append([Vector3(hx, 1.02, z * 0.03), Vector3(0.05, 0.17, 0.014), brass])
				ps.append([Vector3(hx, 1.04, z * 0.055), Vector3(0.022, 0.022, 0.05), brass])
				ps.append([Vector3(hx - dir * 0.05, 1.04, z * 0.075), Vector3(0.12, 0.022, 0.02), brass])
		return ps)


## A door that goes up: a roller shutter in ribs.
static func _gate(sh: Node3D, fit: Dictionary, node: Node3D, size: Vector2, thick: float, g: Dictionary) -> void:
	var w := size.x
	var h := size.y
	var c := Color("#9AA3AD")
	if g.get("m") != null:
		var gm: Material = Art.solid_of(g["m"])
		if gm is StandardMaterial3D:
			c = gm.albedo_color
	var fm := Art.flat(Color("#4A4F57"), 0.5, 0.4)
	node.add_child(_casing(w, h, thick, 0.06, fm, Color("#4A4F57")))
	var piv := Node3D.new()
	piv.position = Vector3(0, 0, -0.09)
	node.add_child(piv)
	var mesh := _weld("gate|%.2f|%.2f|%s" % [w, h, c.to_html()], func() -> Array:
		var m := Art.flat(c, 0.5, 0.25)
		var ps: Array = []
		var n := int(h / 0.24)
		for i in n:
			ps.append([Vector3(0, h * (i + 0.5) / n, 0), Vector3(w - 0.13, h / n - 0.012, 0.05), m, 0.012])
			ps.append([Vector3(0, h * (i + 1.0) / n - 0.004, 0), Vector3(w - 0.13, 0.02, 0.02), Art.flat(c.darkened(0.45), 0.7), 0.0])
		ps.append([Vector3(0, 0.05, 0.03), Vector3(w - 0.13, 0.1, 0.05), Art.flat(Color("#2B2F36"), 0.8)])
		ps.append([Vector3(0, 0.42, 0.045), Vector3(0.32, 0.05, 0.05), Art.flat(Color("#C9CED6"), 0.3, 0.8)])
		return ps)
	_put(piv, mesh, 110.0)
	# the box it rolls up into
	var box := _weld("gatebox|%.2f" % w, func() -> Array:
		return [[Vector3(0, 0.0, 0), Vector3(w + 0.1, 0.3, 0.3), fm, 0.03]])
	var bx := _put(node, box, 60.0)
	bx.position = Vector3(0, h + 0.05, -thick - 0.14)
	var body := StaticBody3D.new()
	var cs := Art.shape_box(body, Vector3(0, h * 0.5, 0), Vector3(w - 0.1, h, 0.08))
	body.set_meta("door", [sh.idx, fit["i"]])
	piv.add_child(body)
	fit["leaves"] = [{"pivot": piv, "sign": 0.0, "shape": cs, "mid": Vector3(0, h * 0.5, 0), "size": Vector3(w - 0.13, h, 0.06)}]
	fit["k"] = 0.0
	fit["up"] = h
	fit["at"] = Vector3(0, 1.0, -thick * 0.5)


## Swings `fit` (a door) to `k`: 0 shut, 1 or -1 all the way open (which way it goes).
static func swing(fit: Dictionary, k: float) -> void:
	for leaf in fit["leaves"]:
		var piv: Node3D = leaf["pivot"]
		if not is_instance_valid(piv):
			continue
		if fit.has("up"):
			var a := absf(k)
			piv.position.y = a * float(fit["up"]) * 0.94
			# (it goes up into its box: what's above the opening is rolled up)
			piv.scale.y = maxf(1.0 - a * 0.94, 0.04)
			(leaf["shape"] as CollisionShape3D).disabled = a > 0.35
		else:
			piv.rotation.y = k * float(leaf["sign"]) * 1.75
			(leaf["shape"] as CollisionShape3D).disabled = absf(k) > 0.04
