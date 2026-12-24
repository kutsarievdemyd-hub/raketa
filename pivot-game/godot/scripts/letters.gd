## The lettering out in the world: signs, house numbers, street names, what's painted on the road.
## A label is two things to draw (its outline and its face), and a street has a couple of hundred of
## them. Those that stay put are written into one mesh per bit of town, all off one sheet of letters
## (shaders/letters.gdshader). The labels themselves stay where they are, blank, for whoever takes a
## sign down (solids.gd, shells.gd, walkup.gd): hide one, and its letters are gone.
extends RefCounted

const Ui = preload("res://scripts/ui.gd")
const Solids = preload("res://scripts/solids.gd")

const READ := 520.0       # how many times as far off as they're high letters are still worth drawing (High)
const FAR := [45.0, 90.0, 180.0, 360.0]      # (they go by how far off they're drawn; further than that: always)
const ACROSS := 4         # (the font keeps its letters on several pages: so many side by side on the sheet)

static var _said: Dictionary = {}     # text, how it's broken into lines -> its letters, one em high
static var _sheet: ImageTexture
static var _mat: ShaderMaterial


## Writes every label under `root` that will never move into the walls it's on.
static func gather(root: Node3D, k: float) -> void:
	var ts := TextServerManager.get_primary_interface()
	var font: Font = Ui.label_font()
	var spread := 0.0
	var cells := {}
	for n in root.find_children("*", "Label3D", true, false):
		var l := n as Label3D
		if l.text == "" or not l.visible or l.billboard != BaseMaterial3D.BILLBOARD_DISABLED or l.has_meta("live") or l.font != font \
				or l.shaded or l.no_depth_test or l.fixed_size or l.get_child_count() > 0 or l.get_script() != null or not l.get_groups().is_empty():
			continue
		var xf := l.transform
		var up: Node = l.get_parent()
		while up != root:
			if up == null or up.get_script() != null or not up.get_groups().is_empty() \
					or not (up.get_class() == "Node3D" or up.get_class() == "StaticBody3D") or not (up as Node3D).visible:
				break
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		if up != root:
			continue
		var said := _letters(ts, font, l)
		if said.is_empty():
			continue        # (a sign that isn't in this font, an arrow: that one stays a label)
		spread = said[4]
		var em := l.font_size * l.pixel_size
		var far := em * 0.7 * xf.basis.get_scale().y * READ * k * 0.5
		if l.visibility_range_end > 0.0:
			far = minf(far, l.visibility_range_end)
		var c := 0
		while c < FAR.size() and FAR[c] * k * 0.5 < far * 0.8:
			c += 1
		var size := 128.0 if c >= FAR.size() else clampf(FAR[c] * 0.4, 24.0, 64.0)
		var q := Vector4i(c, floori(xf.origin.x / size), floori(xf.origin.y / 24.0), floori(xf.origin.z / size))
		if not cells.has(q):
			cells[q] = []
		cells[q].append([l, xf, said, em])
	for q: Vector4i in cells:
		var mi := _write(cells[q])
		if q.x < FAR.size():
			mi.visibility_range_end = FAR[q.x] * k * 0.5
			mi.visibility_range_end_margin = 4.0
		root.add_child(mi)
	_ink(ts, font, spread)


## Everything a label says, as letters one em high: [corners, their places on the sheet, how many
## letters, widest reach, the sheet's spread], or nothing if it can't be done.
static func _letters(ts: TextServer, font: Font, l: Label3D) -> Array:
	var broken := l.autowrap_mode != TextServer.AUTOWRAP_OFF
	var key := "%s|%d|%d|%d|%.2f|%.3f,%.3f" % [l.text, l.horizontal_alignment, l.vertical_alignment, l.autowrap_mode, l.width / l.font_size if broken else 0.0,
		l.line_spacing / l.font_size, 0.0]
	if _said.has(key):
		return _said[key]
	const SIZE := 64
	var sh := ts.create_shaped_text()
	ts.shaped_text_add_string(sh, l.text.to_upper() if l.uppercase else l.text, font.get_rids(), SIZE, font.get_opentype_features())
	var how := TextServer.BREAK_MANDATORY
	match l.autowrap_mode:
		TextServer.AUTOWRAP_WORD_SMART:
			how |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		TextServer.AUTOWRAP_WORD:
			how |= TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_ARBITRARY:
			how |= TextServer.BREAK_GRAPHEME_BOUND
	how |= TextServer.BREAK_TRIM_EDGE_SPACES
	var cuts := ts.shaped_text_get_line_breaks(sh, l.width * SIZE / l.font_size, 0, how)
	var lines: Array = []
	for i in range(0, cuts.size() - 1, 2):
		lines.append(ts.shaped_text_substr(sh, cuts[i], cuts[i + 1] - cuts[i]))
	var gap := l.line_spacing * SIZE / l.font_size
	var high := 0.0
	for r in lines:
		high += ts.shaped_text_get_size(r).y + gap
	var y := 0.0
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y = (high - gap) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			y = high - gap
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var ok := true
	var spread := 0.0
	for r in lines:
		var wide := ts.shaped_text_get_width(r)
		var x := 0.0
		match l.horizontal_alignment:
			HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_FILL:
				x = -wide * 0.5
			HORIZONTAL_ALIGNMENT_RIGHT:
				x = -wide
		y -= ts.shaped_text_get_ascent(r)
		for g in ts.shaped_text_get_glyphs(r):
			var f: RID = g["font_rid"]
			for turn in int(g["repeat"]):
				if f.is_valid():
					if not ts.font_is_multichannel_signed_distance_field(f):
						ok = false
						break
					spread = ts.font_get_msdf_pixel_range(f)
					var s := Vector2i(SIZE, 0)
					var no: int = g["index"]
					var box := ts.font_get_glyph_uv_rect(f, s, no)
					if box.has_area():
						var o: Vector2 = ts.font_get_glyph_offset(f, s, no) + (g["offset"] as Vector2)
						var z := ts.font_get_glyph_size(f, s, no)
						var a := Vector2(x + o.x, y - o.y)
						verts.append_array([a, a + Vector2(z.x, 0), a + Vector2(z.x, -z.y), a + Vector2(0, -z.y)])
						var at := ts.font_get_glyph_texture_idx(f, s, no)
						var page := Vector2(at % ACROSS, at / ACROSS) * ts.font_get_glyph_texture_size(f, s, no)
						uvs.append_array([page + box.position, page + box.position + Vector2(box.size.x, 0), page + box.end, page + box.position + Vector2(0, box.size.y)])
				x += float(g["advance"])
		y -= ts.shaped_text_get_descent(r) + gap
		ts.free_rid(r)
	ts.free_rid(sh)
	for i in verts.size():
		verts[i] /= SIZE
	_said[key] = [verts, uvs, verts.size() / 4, 0.0, spread] if ok and not verts.is_empty() else []
	return _said[key]


## The labels [label, where it is, its letters, how high they are] as one mesh.
static func _write(list: Array) -> MeshInstance3D:
	var mid := Vector3.ZERO
	for e in list:
		mid += (e[1] as Transform3D).origin
	mid /= list.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var swell := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var bits: Array = []
	for e in list:
		var l: Label3D = e[0]
		var xf: Transform3D = (e[1] as Transform3D).translated(-mid)
		var pv: PackedVector2Array = e[2][0]
		var from := idx.size()
		var off := Vector3(l.offset.x, l.offset.y, 0.0) * l.pixel_size
		# (its outlines first, all of them, then its faces: that's the order they're drawn in)
		for turn in 2:
			if turn == 0 and (l.outline_size <= 0 or l.outline_modulate.a <= 0.0):
				continue
			var fat: float = minf(l.outline_size, e[2][4] * 0.5) / e[2][4] if turn == 0 else 0.0
			var c: Color = l.outline_modulate if turn == 0 else l.modulate
			for side in 2 if l.double_sided else 1:
				var base := verts.size()
				for i in pv.size():
					var p: Vector2 = pv[i] * e[3]
					verts.append(xf * (Vector3(p.x, p.y, -l.pixel_size * (1 - turn)) + off))
				uvs.append_array(e[2][1])
				var pc := PackedColorArray()
				pc.resize(pv.size())
				pc.fill(c)
				cols.append_array(pc)
				var ps := PackedVector2Array()
				ps.resize(pv.size())
				ps.fill(Vector2(fat, 0.0))
				swell.append_array(ps)
				for i in range(base, base + pv.size(), 4):
					if side == 0:
						idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
					else:
						idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
		bits.append([l, from, idx.size() - from])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = swell
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for b in bits:
		var l: Label3D = b[0]
		var bit := {"rid": am.get_rid(), "keep": am, "ix": idx, "from": b[1], "n": b[2], "wide": verts.size() > 65536}
		l.set_meta("said", l.text)
		l.text = ""
		l.visibility_changed.connect(_follow.bind(l, bit))
		l.tree_exiting.connect(_wipe.bind(bit))
	var mi := MeshInstance3D.new()
	mi.name = "Letters"
	mi.mesh = am
	mi.material_override = ink()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = mid
	mi.set_meta("keep", true)
	return mi


static func _follow(l: Label3D, bit: Dictionary) -> void:
	var on := l.is_visible_in_tree()
	if on == bit.has("off"):
		if on:
			bit.erase("off")
		else:
			bit["off"] = true
		Solids.show_bit(bit, on)


static func _wipe(bit: Dictionary) -> void:
	if not bit.has("off") and not over:
		bit["off"] = true
		Solids.show_bit(bit, false)


static var over := false      # (the whole town's going: no need to rub out its signs one by one)


## A copy of label `l` that can go about by itself (on a board that's falling over).
static func loose(l: Label3D) -> Label3D:
	var c: Label3D = l.duplicate(0)
	if l.has_meta("said"):
		c.text = l.get_meta("said")
	return c


static func ink() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/letters.gdshader")
	return _mat


## The sheet all the letters are on: the font's own pages, side by side.
static func _ink(ts: TextServer, font: Font, spread: float) -> void:
	if spread <= 0.0:
		return
	var pages: Array = []
	for f in font.get_rids():
		if ts.font_is_multichannel_signed_distance_field(f):
			var s := Vector2i(ts.font_get_msdf_size(f), 0)
			for i in ts.font_get_texture_count(f, s):
				pages.append(ts.font_get_texture_image(f, s, i))
			break
	if pages.is_empty():
		return
	var one: Vector2i = (pages[0] as Image).get_size()
	var im := Image.create(one.x * mini(pages.size(), ACROSS), one.y * ceili(float(pages.size()) / ACROSS), false, Image.FORMAT_RGBA8)
	for i in pages.size():
		var p: Image = pages[i]
		if p.has_mipmaps():
			p.clear_mipmaps()
		p.convert(Image.FORMAT_RGBA8)
		im.blit_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(i % ACROSS, i / ACROSS) * one)
	im.convert(Image.FORMAT_RGB8)
	im.generate_mipmaps()
	_sheet = ImageTexture.create_from_image(im)
	ink().set_shader_parameter("sheet", _sheet)
	ink().set_shader_parameter("spread", spread)
