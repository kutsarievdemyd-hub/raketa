## Dents and bits falling off. The vertices of a model near a hit get pushed in (with a few
## wrinkles), the normals are redone so the dent catches the light, and loose parts (a
## bumper, a mirror) can come off as their own little rigid bodies. A dented mesh becomes
## that node's own copy, so other cars of the same model keep their shape.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")


## Dents every mesh under `root` around `p`, pushing along `push` (both in `ref`'s local
## space; |push| = how deep at the centre, in metres), fading out over `radius`.
## Meshes whose node (or parent) name starts with something in `skip` are left alone.
static func dent(root: Node3D, ref: Node3D, p: Vector3, push: Vector3, radius: float, skip: Array = []) -> int:
	if root == null or ref == null or not root.is_inside_tree():
		return 0
	var ref_inv := ref.global_transform.affine_inverse()
	var moved := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.has_meta("no_dent"):
			continue
		var skipped := false
		for sk in skip:
			if String(mi.name).begins_with(sk) or String(mi.get_parent().name).begins_with(sk):
				skipped = true
				break
		if skipped:
			continue
		var xf: Transform3D = ref_inv * mi.global_transform
		var ab: AABB = xf * mi.get_aabb()
		if not ab.grow(radius).has_point(p):
			continue
		moved += _dent_mesh(mi, xf, p, push, radius)
	return moved


static func _dent_mesh(mi: MeshInstance3D, xf: Transform3D, p: Vector3, push: Vector3, radius: float) -> int:
	var src: Mesh = mi.mesh
	var inv := xf.affine_inverse()
	var push_m := inv.basis * push
	var r2 := radius * radius
	var out := ArrayMesh.new()
	var moved := 0
	var n_surf := src.get_surface_count()
	var overrides: Array = []
	for s in n_surf:
		overrides.append(mi.get_surface_override_material(s))
	for s in n_surf:
		var arr := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var touched := false
		for i in verts.size():
			var q: Vector3 = xf * verts[i]
			var dd := q.distance_squared_to(p)
			if dd >= r2:
				continue
			var k := 1.0 - sqrt(dd) / radius
			k = k * k * (3.0 - 2.0 * k)
			# crumples, not a smooth dimple: the push wavers with position
			var wr := sin(q.x * 9.1 + q.y * 5.3 + q.z * 2.1) * sin(q.z * 7.7 - q.y * 3.1 + q.x * 1.3)
			verts[i] = verts[i] + push_m * (k * (1.0 + 0.45 * wr))
			touched = true
			moved += 1
		if touched:
			arr[Mesh.ARRAY_VERTEX] = verts
			var old_n = arr[Mesh.ARRAY_NORMAL]
			arr[Mesh.ARRAY_NORMAL] = _normals(verts, arr[Mesh.ARRAY_INDEX], old_n if old_n != null else PackedVector3Array())
			arr[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, src.surface_get_material(s))
	if moved == 0:
		return 0
	mi.mesh = out
	for s in overrides.size():
		if overrides[s] != null:
			mi.set_surface_override_material(s, overrides[s])
	return moved


## Smooth normals from the triangles (split vertices keep their hard edges). Same winding
## as Godot's own generate_normals(); flipped if that disagrees with the old normals.
static func _normals(v: PackedVector3Array, idx, old: PackedVector3Array) -> PackedVector3Array:
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	var ids: PackedInt32Array = idx if idx != null else PackedInt32Array()
	if ids.is_empty():
		ids.resize(v.size())
		for i in v.size():
			ids[i] = i
	for t in range(0, ids.size() - 2, 3):
		var a := ids[t]
		var b := ids[t + 1]
		var c := ids[t + 2]
		var fn := (v[a] - v[c]).cross(v[a] - v[b])
		nrm[a] += fn
		nrm[b] += fn
		nrm[c] += fn
	var agree := 0.0
	for i in nrm.size():
		var n := nrm[i]
		if n.length_squared() < 1e-14:
			nrm[i] = old[i] if i < old.size() else Vector3.UP
		else:
			nrm[i] = n.normalized()
			if i < old.size():
				agree += nrm[i].dot(old[i])
	if agree < 0.0:
		for i in nrm.size():
			nrm[i] = -nrm[i]
	return nrm


## Knocks a part off: it becomes its own rigid body (keeping its look) and flies off with
## `vel`. Returns the body (or null if the part is already gone).
static func detach(part: Node3D, parent: Node, vel: Vector3, mass: float = 6.0, life: float = 45.0) -> RigidBody3D:
	if part == null or not is_instance_valid(part) or not part.is_inside_tree() or part.has_meta("detached"):
		return null
	part.set_meta("detached", true)
	var xf := part.global_transform
	var scale := xf.basis.get_scale()
	var box := _local_aabb(part)
	var b := RigidBody3D.new()
	b.name = "Bit_" + part.name
	b.collision_layer = 16
	b.collision_mask = 1 | 16
	b.mass = mass
	b.angular_damp = 0.3
	var pm := PhysicsMaterial.new()
	pm.friction = 0.7
	pm.bounce = 0.25
	b.physics_material_override = pm
	var size := (box.size * scale).max(Vector3(0.05, 0.05, 0.05))
	Art.shape_box(b, box.get_center() * scale, size)
	parent.add_child(b)
	b.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	part.get_parent().remove_child(part)
	b.add_child(part)
	part.transform = Transform3D(Basis.from_scale(scale), Vector3.ZERO)
	b.linear_velocity = vel
	b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	Fx._track(b, life)
	return b


static func _local_aabb(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var inv := n.global_transform.affine_inverse()
	var list: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		list.append(n)
	for mi in list:
		var ab: AABB = (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		box = ab if first else box.merge(ab)
		first = false
	if first:
		return AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))
	# that was in scaled space; bring it back to the node's unscaled frame
	return box


## Glass that's been hit: a darker, cracked look (shared material) plus a spray of shards.
static func smash_glass(mi: MeshInstance3D, parent: Node, at: Vector3) -> void:
	if mi == null or mi.has_meta("smashed"):
		return
	mi.set_meta("smashed", true)
	mi.material_override = _cracked()
	Fx.shards(parent, at, [Color("#DDF2FF"), Color("#BFE3F5"), Color("#FFFFFF")], 14, 0.06, 3.0, true)


static var _crack_mat: ShaderMaterial

static func _cracked() -> ShaderMaterial:
	if _crack_mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	// a web of cracks from a few impact points (Voronoi edges)
	vec2 p = (lp.xy + lp.zy) * 7.0;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h(i + g), h(i + g + 7.3));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	float crack = 1.0 - smoothstep(0.0, 0.06, d2 - d1);
	vec3 glass = vec3(0.32, 0.42, 0.5);
	ALBEDO = mix(glass, vec3(0.92, 0.96, 1.0), crack);
	ROUGHNESS = mix(0.1, 0.6, crack);
	METALLIC = 0.2;
	SPECULAR = 0.7;
}
"""
		_crack_mat = ShaderMaterial.new()
		_crack_mat.shader = sh
	return _crack_mat
