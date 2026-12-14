## Helpers that build colored boxes, walls and labels from code.
## Everything in the prototype is made of simple shapes, so no art files are needed yet.
extends RefCounted

static var _mats: Dictionary = {}


static func hex(code: String) -> Color:
	return Color.html(code)


static func mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	_mats[key] = m
	return m


static func mesh_box(parent: Node, pos: Vector3, size: Vector3, c: Color, b: Basis = Basis()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	mi.transform = Transform3D(b, pos)
	parent.add_child(mi)
	return mi


static func mesh_capsule(parent: Node, pos: Vector3, radius: float, height: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func mesh_sphere(parent: Node, pos: Vector3, radius: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func mesh_cylinder(parent: Node, pos: Vector3, radius_top: float, radius_bottom: float, height: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius_top
	cm.bottom_radius = radius_bottom
	cm.height = height
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Adds a box collision shape to a physics body.
static func shape_box(body: Node, pos: Vector3, size: Vector3, b: Basis = Basis()) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = Transform3D(b, pos)
	body.add_child(cs)
	return cs


## A solid, visible box that never moves (floors, walls, ramps).
static func solid(parent: Node, pos: Vector3, size: Vector3, c: Color, b: Basis = Basis(), visible: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.transform = Transform3D(b, pos)
	shape_box(sb, Vector3.ZERO, size)
	if visible:
		mesh_box(sb, Vector3.ZERO, size, c)
	parent.add_child(sb)
	return sb


## Axis-aligned wall between two floor points (x1,z1) -> (x2,z2), starting at height y0.
static func wall(parent: Node, x1: float, z1: float, x2: float, z2: float, y0: float, h: float, c: Color, t: float = 0.3) -> StaticBody3D:
	var sx := absf(x2 - x1)
	var sz := absf(z2 - z1)
	sx = t if sx < 0.01 else sx + t
	sz = t if sz < 0.01 else sz + t
	var center := Vector3((x1 + x2) * 0.5, y0 + h * 0.5, (z1 + z2) * 0.5)
	return solid(parent, center, Vector3(sx, h, sz), c)


static func label(parent: Node, pos: Vector3, text: String, font_size: int = 64, c: Color = Color.WHITE, billboard: bool = false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.outline_size = int(font_size / 4.0)
	l.modulate = c
	l.outline_modulate = Color(0.08, 0.1, 0.15)
	l.pixel_size = 0.01
	l.position = pos
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l
