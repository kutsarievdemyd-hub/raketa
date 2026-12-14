## Cosmetic effects that every peer makes for itself: flying shards, chips, dust puffs,
## stuffing. They don't affect the game, so they're not synced (each peer gets its own mess).
extends RefCounted

const Art = preload("res://scripts/art.gd")

const MAX_DEBRIS := 140
static var _debris: Array = []
static var _dust_mat: StandardMaterial3D


## The colors a model is made of (so shards of the vase look like the vase).
static func colors_of(model: Node) -> Array:
	var out: Array = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var m = mi.get_surface_override_material(s)
			if m == null:
				m = mesh.surface_get_material(s)
			if m is StandardMaterial3D and not out.has(m.albedo_color):
				out.append(m.albedo_color)
	if out.is_empty():
		out.append(Color(0.8, 0.8, 0.8))
	return out


## Throws `count` small pieces out of `pos`. `size` is a typical piece size in metres.
static func shards(parent: Node, pos: Vector3, colors: Array, count: int, size: float, speed: float = 3.5, flat: bool = false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	for i in count:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = 0.05
		b.linear_damp = 0.2
		b.angular_damp = 0.3
		var s := Vector3(randf_range(0.5, 1.3), randf_range(0.3, 0.9), randf_range(0.5, 1.3)) * size
		if flat:
			s.y = size * 0.18
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s
		mi.mesh = bm
		var col: Color = colors[randi() % colors.size()]
		mi.material_override = Art.flat(col.lightened(randf_range(-0.08, 0.08)), 0.4)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		var pm := PhysicsMaterial.new()
		pm.bounce = 0.35
		pm.friction = 0.7
		b.physics_material_override = pm
		parent.add_child(b)
		b.global_position = pos + Vector3(randf_range(-0.1, 0.1), randf_range(0.0, 0.15), randf_range(-0.1, 0.1))
		b.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.4, 1.4), randf_range(-1, 1)).normalized()
		b.linear_velocity = dir * speed * randf_range(0.5, 1.2)
		b.angular_velocity = Vector3(randf_range(-15, 15), randf_range(-15, 15), randf_range(-15, 15))
		_track(b, randf_range(9.0, 14.0))


## Soft white puffs (couch stuffing, packing peanuts).
static func fluff(parent: Node, pos: Vector3, count: int, col: Color = Color("#FFF8EC")) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	for i in count:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = 0.01
		b.linear_damp = 3.5
		b.gravity_scale = 0.25
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.05
		cs.shape = sh
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(0.04, 0.09)
		sm.height = sm.radius * 1.6
		sm.radial_segments = 8
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = Art.flat(col, 0.95)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		parent.add_child(b)
		b.global_position = pos + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.3), randf_range(-0.2, 0.2))
		b.linear_velocity = Vector3(randf_range(-2, 2), randf_range(1.0, 3.0), randf_range(-2, 2))
		_track(b, randf_range(5.0, 8.0))


## A quick puff of dust where something hit the floor.
static func dust(parent: Node, pos: Vector3, strength: float = 1.0, col: Color = Color(0.85, 0.8, 0.72)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = int(clampf(10.0 * strength, 6.0, 28.0))
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.6 * strength
	p.initial_velocity_max = 2.0 * strength
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	sm.radial_segments = 8
	sm.rings = 4
	p.mesh = sm
	if _dust_mat == null:
		_dust_mat = StandardMaterial3D.new()
		_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dust_mat.vertex_color_use_as_albedo = true
	p.material_override = _dust_mat
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.55))
	g.set_color(1, Color(col, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var t := p.get_tree().create_timer(2.0)
	t.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


static func _track(b: Node3D, life: float) -> void:
	_debris.append(b)
	while _debris.size() > MAX_DEBRIS:
		var old = _debris.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var t := b.get_tree().create_timer(life)
	t.timeout.connect(func() -> void:
		if is_instance_valid(b):
			# shrink the mesh away instead of popping (bodies themselves can't be scaled)
			var mesh_node: Node3D = null
			for ch in b.get_children():
				if ch is MeshInstance3D:
					mesh_node = ch
			if mesh_node == null:
				b.queue_free()
				return
			var tw := b.create_tween()
			tw.tween_property(mesh_node, "scale", Vector3.ONE * 0.01, 0.6)
			tw.tween_callback(b.queue_free))
