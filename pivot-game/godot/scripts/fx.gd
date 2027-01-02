## Cosmetic effects that every peer makes for itself: flying shards, chips, dust puffs,
## stuffing. They don't affect the game, so they're not synced (each peer gets its own mess).
extends RefCounted

const Art = preload("res://scripts/art.gd")

const MAX_DEBRIS := 140
const MAX_RUBBLE := 64
static var _debris: Array = []
static var _rubble: Array = []
static var _dust_mat: StandardMaterial3D


## The colors a model is made of (so shards of the vase look like the vase).
static func colors_of(model: Node) -> Array:
	if model.has_meta("cols") and not (model.get_meta("cols") as Array).is_empty():
		return (model.get_meta("cols") as Array).duplicate()
	var out: Array = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var m = mi.get_surface_override_material(s)
			if m == null:
				m = mesh.surface_get_material(s)
			if (m is StandardMaterial3D or m != null and m.has_meta("tex")) and not out.has(Art.tone(m)):
				out.append(Art.tone(m))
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
	var wp: WeakRef = weakref(p)
	t.timeout.connect(func() -> void:
		var n = wp.get_ref()
		if n != null:
			n.queue_free())


static var _leaf: ArrayMesh = null
static var _leaf_mat: StandardMaterial3D = null

## Leaves knocked off something green (`room`: how far round `pos` they come from), sailing down.
static func leaves(parent: Node, pos: Vector3, count: int, col: Color, room := Vector3(0.6, 0.4, 0.6), push := Vector3.ZERO) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _leaf == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.55), Vector3(0.27, 0.09, 0), Vector3(0, 0, 0.55), Vector3(-0.27, 0.09, 0)])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3(-0.3, 1, 0).normalized(), Vector3.UP, Vector3(0.3, 1, 0).normalized()])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_leaf = ArrayMesh.new()
		_leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_leaf_mat = StandardMaterial3D.new()
		_leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_leaf_mat.vertex_color_use_as_albedo = true
		_leaf_mat.roughness = 0.8
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.93
	p.amount = clampi(count, 6, 90)
	p.lifetime = 2.2
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = room
	p.direction = (Vector3.UP * 1.6 + push * 0.35).normalized()
	p.spread = 62.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.6 + push.length() * 0.28
	p.gravity = Vector3(0, -3.4, 0)
	p.damping_min = 0.9
	p.damping_max = 2.2
	p.particle_flag_align_y = true
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.09
	p.scale_amount_max = 0.17
	var g := Gradient.new()
	g.set_color(0, col.darkened(0.3))
	g.set_color(1, col.lightened(0.18))
	p.color_initial_ramp = g
	p.mesh = _leaf
	p.material_override = _leaf_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var wp: WeakRef = weakref(p)
	p.get_tree().create_timer(3.4).timeout.connect(func() -> void:
		var n = wp.get_ref()
		if n != null:
			n.queue_free())


## Something fell in the sea: a white burst and a ring of foam on the water.
static func splash(parent: Node, pos: Vector3, strength: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = int(clampf(18.0 * strength, 10.0, 60.0))
	p.lifetime = 1.1
	p.direction = Vector3.UP
	p.spread = 28.0
	p.initial_velocity_min = 2.5 * sqrt(strength)
	p.initial_velocity_max = 5.5 * sqrt(strength)
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5 * sqrt(strength)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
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
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(0.75, 0.92, 1.0, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	# the ring of foam left on the water
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5 * strength
	tm.outer_radius = 0.8 * strength
	tm.rings = 24
	tm.ring_segments = 6
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1, 1, 1, 0.75)
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(1, 0.05, 1)
	parent.add_child(ring)
	ring.global_position = Vector3(pos.x, pos.y + 0.03, pos.z)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.2, 0.05, 3.2), 1.8)
	tw.tween_property(rm, "albedo_color", Color(1, 1, 1, 0.0), 1.8)
	tw.chain().tween_callback(ring.queue_free)
	var t := p.get_tree().create_timer(2.0)
	var wp: WeakRef = weakref(p)
	t.timeout.connect(func() -> void:
		var n = wp.get_ref()
		if n != null:
			n.queue_free())


## `big`: a real lump of something: those are counted by themselves (a handful of splinters
## shouldn't make half a tower disappear).
static func _track(b: Node3D, life: float, big := false) -> void:
	Art.smooth(b)
	var list := _rubble if big else _debris
	list.append(b)
	while list.size() > (MAX_RUBBLE if big else MAX_DEBRIS):
		var old = list.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var t := b.get_tree().create_timer(life)
	var wb: WeakRef = weakref(b)
	t.timeout.connect(func() -> void:
		var b2: Node3D = wb.get_ref()
		if b2 != null:
			# shrink the mesh away instead of popping (bodies themselves can't be scaled)
			var mesh_node: Node3D = null
			for ch in b2.get_children():
				if ch is MeshInstance3D:
					mesh_node = ch
			if mesh_node == null:
				b2.queue_free()
				return
			var tw := b2.create_tween()
			tw.tween_property(mesh_node, "scale", Vector3.ONE * 0.01, 0.6)
			tw.tween_callback(b2.queue_free))


static var _water_mat: StandardMaterial3D = null

## A burst hydrant: a column of water for a while, with a puddle, that lifts light things up.
static func geyser(parent: Node, pos: Vector3, seconds: float = 30.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var root := Node3D.new()
	root.name = "Geyser"
	parent.add_child(root)
	root.global_position = pos
	if _water_mat == null:
		_water_mat = StandardMaterial3D.new()
		_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water_mat.vertex_color_use_as_albedo = true
		_water_mat.roughness = 0.05
		_water_mat.metallic_specular = 0.9
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.95, 1.0, 0.85))
	g.set_color(1, Color(0.6, 0.8, 1.0, 0.0))
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	sm.radial_segments = 6
	sm.rings = 3
	# the column: streaks stretched along their velocity, plus a glassy core
	var streak := CapsuleMesh.new()
	streak.radius = 0.06
	streak.height = 0.55
	streak.radial_segments = 6
	streak.rings = 2
	var p := CPUParticles3D.new()
	p.amount = 220
	p.lifetime = 1.5
	p.direction = Vector3.UP
	p.spread = 6.0
	p.initial_velocity_min = 8.5
	p.initial_velocity_max = 10.5
	p.gravity = Vector3(0, -9.8, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.mesh = streak
	p.material_override = _water_mat
	p.color_ramp = g
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1
	p.position = Vector3(0, 0.3, 0)
	root.add_child(p)
	var core := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.22
	cc.bottom_radius = 0.12
	cc.height = 3.6
	cc.radial_segments = 12
	core.mesh = cc
	var cm2 := StandardMaterial3D.new()
	cm2.albedo_color = Color(0.85, 0.95, 1.0, 0.35)
	cm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm2.roughness = 0.05
	cm2.metallic_specular = 1.0
	cm2.rim_enabled = true
	cm2.rim = 0.6
	core.material_override = cm2
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position = Vector3(0, 2.0, 0)
	root.add_child(core)
	# spray at the bottom
	var s := CPUParticles3D.new()
	s.amount = 50
	s.lifetime = 0.7
	s.direction = Vector3.UP
	s.spread = 75.0
	s.initial_velocity_min = 1.5
	s.initial_velocity_max = 3.5
	s.gravity = Vector3(0, -9.8, 0)
	s.mesh = sm
	s.material_override = _water_mat
	s.color_ramp = g
	s.position = Vector3(0, 0.2, 0)
	root.add_child(s)
	# a puddle that spreads
	var puddle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.01
	cm.radial_segments = 24
	puddle.mesh = cm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.35, 0.45, 0.55, 0.55)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.roughness = 0.02
	pmat.metallic_specular = 1.0
	puddle.material_override = pmat
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.position = Vector3(0, 0.03, 0)
	puddle.scale = Vector3(0.2, 1, 0.2)
	root.add_child(puddle)
	# the water pushes up whatever lands on it
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 1 | 16
	a.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	a.gravity_direction = Vector3.UP
	a.gravity = 6.0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 4.0
	cs.shape = cyl
	cs.position = Vector3(0, 2.2, 0)
	a.add_child(cs)
	root.add_child(a)
	var sfx = parent.get_tree().get_first_node_in_group("sfx")
	var snd := AudioStreamPlayer3D.new()
	if sfx != null and sfx.has_method("stream"):
		snd.stream = sfx.stream("water")
		snd.unit_size = 5.0
		snd.max_distance = 45.0
		snd.volume_db = -2.0
		snd.position = Vector3(0, 1.0, 0)
		root.add_child(snd)
		snd.play()
	var tw := root.create_tween()
	tw.tween_property(puddle, "scale", Vector3(3.2, 1, 3.2), seconds * 0.6)
	tw.parallel().tween_interval(seconds)
	tw.tween_callback(func():
		p.emitting = false
		s.emitting = false
		core.visible = false
		a.monitoring = false
		a.gravity_space_override = Area3D.SPACE_OVERRIDE_DISABLED
		snd.stop())
	tw.tween_property(puddle, "scale", Vector3(0.01, 1, 0.01), 12.0)
	tw.tween_callback(root.queue_free)


## A gentle ever-running water jet (park fountains), arcing in direction `dir`.
static var _spark: StandardMaterial3D

## Steel on something harder: a fan of sparks away from it.
static func sparks(parent: Node, pos: Vector3, dir: Vector3, count := 22) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _spark == null:
		_spark = StandardMaterial3D.new()
		_spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark.albedo_color = Color(1.0, 0.66, 0.24)
		_spark.emission_enabled = true
		_spark.emission = Color(1.0, 0.52, 0.14)
		_spark.emission_energy_multiplier = 5.0
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.55
	p.lifetime_randomness = 0.5
	p.particle_flag_align_y = true
	p.direction = dir.normalized() + Vector3(0, 0.25, 0)
	p.spread = 62.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -9.8, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.16, 0.012)
	p.mesh = m
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.material_override = _spark
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 90.0
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func jet(parent: Node, pos: Vector3, dir: Vector3, speed: float = 3.0, amount: int = 40) -> CPUParticles3D:
	if _water_mat == null:
		_water_mat = StandardMaterial3D.new()
		_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water_mat.vertex_color_use_as_albedo = true
		_water_mat.roughness = 0.05
		_water_mat.metallic_specular = 0.9
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.9
	p.direction = dir.normalized()
	p.spread = 4.0
	p.initial_velocity_min = speed * 0.92
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.1
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	sm.radial_segments = 6
	sm.rings = 3
	p.mesh = sm
	p.material_override = _water_mat
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.95, 1.0, 0.8))
	g.set_color(1, Color(0.7, 0.85, 1.0, 0.3))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 70.0
	parent.add_child(p)
	p.position = pos
	return p


static var _vent_mesh: ArrayMesh = null
static var _vent_mat: ShaderMaterial = null


## A lazy plume of steam from a manhole: always there, seen up close, and it costs nobody anything while it isn't
## (shaders/steam.gdshader moves it).
static func vent(parent: Node, pos: Vector3) -> void:
	if _vent_mesh == null:
		var at := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in 12:
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				at.append(Vector3(q.x, q.y + 1.0, 0) * 0.3)
				uv.append(q)
				uv2.append(Vector2(i / 12.0, fposmod(i * 0.618034, 1.0)))
			for k in [0, 1, 2, 0, 2, 3]:
				ix.append(i * 4 + k)
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = at
		ar[Mesh.ARRAY_TEX_UV] = uv
		ar[Mesh.ARRAY_TEX_UV2] = uv2
		ar[Mesh.ARRAY_INDEX] = ix
		_vent_mesh = ArrayMesh.new()
		_vent_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		_vent_mesh.custom_aabb = AABB(Vector3(-1.4, 0, -1.4), Vector3(3.6, 4.6, 3.2))
		_vent_mat = ShaderMaterial.new()
		_vent_mat.shader = load("res://shaders/steam.gdshader")
	var m := MeshInstance3D.new()
	m.mesh = _vent_mesh
	m.material_override = _vent_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 80.0
	for k in ["own_range", "keep", "landmark"]:
		m.set_meta(k, true)
	parent.add_child(m)
	m.position = pos


## The same from something that drives about: it stays behind in the air.
static func steam(parent: Node, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 3.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.15, 0.25, 0.05)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = curve
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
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
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.2, Color(0.95, 0.96, 0.98, 0.35))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 70.0
	parent.add_child(p)
	p.position = pos


const MAX_SCUFFS := 48
static var _scuffs: Array = []
static var _scuff_tex: ImageTexture = null


## A dark scuff with hairline cracks where something heavy slammed into the floor or a wall.
## Stays for the whole round (oldest ones are recycled).
static func scuff(parent: Node, pos: Vector3, normal: Vector3, size: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _scuff_tex == null:
		_scuff_tex = ImageTexture.create_from_image(_scuff_image())
	var d := Decal.new()
	d.texture_albedo = _scuff_tex
	d.size = Vector3(size, 0.3, size)
	d.albedo_mix = 0.85
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 30.0
	d.distance_fade_length = 10.0
	parent.add_child(d)
	var n := normal.normalized()
	var ref := Vector3.FORWARD if absf(n.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(n).normalized()
	var b := Basis(x, n, x.cross(n)).rotated(n, randf() * TAU)
	d.global_transform = Transform3D(b, pos)
	d.modulate = Color(1, 1, 1, 0.0)
	var tw := d.create_tween()
	tw.tween_property(d, "modulate:a", 1.0, 0.12)
	_scuffs.append(d)
	while _scuffs.size() > MAX_SCUFFS:
		var old = _scuffs.pop_front()
		if is_instance_valid(old):
			old.queue_free()


static func _scuff_image() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.09
	for y in N:
		for x in N:
			var dx := (x - N * 0.5) / (N * 0.5)
			var dy := (y - N * 0.5) / (N * 0.5)
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - r * 1.25 + noise.get_noise_2d(x, y) * 0.45, 0.0, 1.0)
			a = a * a * 0.55
			img.set_pixel(x, y, Color(0.12, 0.1, 0.09, a))
	# a few hairline cracks running out from the centre
	for k in 7:
		var ang := rng.randf() * TAU
		var p := Vector2(N * 0.5, N * 0.5)
		var len := rng.randf_range(N * 0.25, N * 0.48)
		var step := 0.0
		while step < len:
			ang += rng.randf_range(-0.35, 0.35)
			p += Vector2(cos(ang), sin(ang))
			step += 1.0
			var xi := int(p.x)
			var yi := int(p.y)
			if xi < 1 or yi < 1 or xi >= N - 1 or yi >= N - 1:
				break
			var fade := 1.0 - step / len
			img.set_pixel(xi, yi, Color(0.05, 0.04, 0.04, 0.8 * fade + 0.2))
			img.set_pixel(xi + 1, yi, Color(0.05, 0.04, 0.04, 0.4 * fade))
	return img


## Long thin wooden splinters (broken furniture legs and frames).
static func splinters(parent: Node, pos: Vector3, col: Color, count: int, length: float = 0.35, speed: float = 3.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	for i in count:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = 0.08
		b.angular_damp = 0.4
		var s := Vector3(randf_range(0.025, 0.05), randf_range(0.02, 0.035), length * randf_range(0.5, 1.2))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()  # one end pointy, like a real splinter
		pm.size = Vector3(s.x, s.z, s.y)
		pm.left_to_right = randf()
		mi.mesh = pm
		mi.rotation.x = PI / 2
		mi.material_override = Art.flat(col.lightened(randf_range(-0.1, 0.15)), 0.7)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		var phm := PhysicsMaterial.new()
		phm.bounce = 0.25
		phm.friction = 0.8
		b.physics_material_override = phm
		parent.add_child(b)
		b.global_position = pos + Vector3(randf_range(-0.15, 0.15), randf_range(0.0, 0.2), randf_range(-0.15, 0.15))
		b.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.5, 1.5), randf_range(-1, 1)).normalized()
		b.linear_velocity = dir * speed * randf_range(0.5, 1.2)
		b.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
		_track(b, randf_range(10.0, 15.0))


## Balls that roll away (yarn, oranges, tennis balls...).
static func balls(parent: Node, pos: Vector3, colors: Array, count: int, radius: float = 0.07, speed: float = 2.5) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	for i in count:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = 0.1
		b.angular_damp = 0.05
		b.linear_damp = 0.05
		var r := radius * randf_range(0.8, 1.2)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r
		cs.shape = sh
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 12
		sm.rings = 6
		mi.mesh = sm
		mi.material_override = Art.flat(colors[i % colors.size()], 0.9)
		b.add_child(mi)
		var phm := PhysicsMaterial.new()
		phm.bounce = 0.3
		phm.friction = 0.6
		phm.rough = true
		b.physics_material_override = phm
		parent.add_child(b)
		b.global_position = pos + Vector3(randf_range(-0.12, 0.12), randf_range(0.05, 0.2), randf_range(-0.12, 0.12))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.2, 0.7), randf_range(-1, 1)).normalized()
		b.linear_velocity = dir * speed * randf_range(0.6, 1.3)
		_track(b, randf_range(14.0, 20.0))


## White foam spraying out of a nozzle (attached to `parent`, so it follows it around).
static func foam(parent: Node3D, local_pos: Vector3, local_dir: Vector3, seconds: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 1.1
	p.local_coords = false
	p.position = local_pos
	p.direction = local_dir
	p.spread = 14.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -3.0, 0)
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1, 1.4))
	p.scale_amount_curve = curve
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	sm.radial_segments = 8
	sm.rings = 4
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	p.material_override = m
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.95))
	g.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.emitting = true
	var t := p.get_tree().create_timer(seconds)
	var wp: WeakRef = weakref(p)
	t.timeout.connect(func() -> void:
		var n = wp.get_ref()
		if n != null:
			n.emitting = false
			n.get_tree().create_timer(1.5).timeout.connect(func() -> void:
				var n2 = wp.get_ref()
				if n2 != null:
					n2.queue_free()))
	return p


static var _frag_shader: Shader = null

## Breaks a model into real pieces: the model is cut into `cells` boxes (with uneven cuts),
## and every piece is a little rigid body that draws just its part of the original model.
## `xf` is the item's transform, `box` its local bounding box, `vel` its velocity.
static func fracture(parent: Node, model: Node3D, xf: Transform3D, box: AABB, cells: Vector3i, vel: Vector3, burst: float = 2.5, secs := 0.0) -> Array:
	var made: Array = []
	if parent == null or not parent.is_inside_tree() or model == null:
		return made
	if _frag_shader == null:
		_frag_shader = load("res://shaders/fragment.gdshader")
	# the model's meshes, in item space
	var parts: Array = []
	var inv := xf.affine_inverse()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var mats: Array = []
		for s in mi.mesh.get_surface_count():
			var m = mi.get_surface_override_material(s)
			if m == null:
				m = mi.material_override
			if m == null:
				m = mi.mesh.surface_get_material(s)
			mats.append(m)
		parts.append([mi.mesh, inv * mi.global_transform, mats])
	if parts.is_empty():
		return made
	# uneven cuts along each axis
	var cuts: Array = []
	for axis in 3:
		var n: int = cells[axis]
		var c: Array = [box.position[axis]]
		for k in range(1, n):
			c.append(box.position[axis] + box.size[axis] * (float(k) / n + randf_range(-0.12, 0.12) / n))
		c.append(box.end[axis])
		cuts.append(c)
	var centre := box.get_center()
	for ix in cells.x:
		for iy in cells.y:
			for iz in cells.z:
				var lo := Vector3(cuts[0][ix], cuts[1][iy], cuts[2][iz])
				var hi := Vector3(cuts[0][ix + 1], cuts[1][iy + 1], cuts[2][iz + 1])
				var cc := (lo + hi) * 0.5
				var b := RigidBody3D.new()
				b.collision_layer = 0
				b.collision_mask = 1
				b.mass = 0.15
				b.angular_damp = 0.5
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = (hi - lo) * 0.8
				cs.shape = sh
				b.add_child(cs)
				var holder := MeshInstance3D.new()  # one node to shrink away later
				b.add_child(holder)
				var seed := Vector3(randf() * 10.0, randf() * 10.0, randf() * 10.0)
				# (its outsides aren't cut: the wobble would eat holes in them)
				var cut_lo := lo - cc - Vector3(0.1 if ix == 0 else 0.0, 0.1 if iy == 0 else 0.0, 0.1 if iz == 0 else 0.0)
				var cut_hi := hi - cc + Vector3(0.1 if ix == cells.x - 1 else 0.0, 0.1 if iy == cells.y - 1 else 0.0, 0.1 if iz == cells.z - 1 else 0.0)
				for part in parts:
					var mi := MeshInstance3D.new()
					mi.mesh = part[0]
					var rel: Transform3D = Transform3D(Basis(), -cc) * part[1]
					mi.transform = rel
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var mats: Array = part[2]
					for s in mats.size():
						var src = mats[s]
						var sm := ShaderMaterial.new()
						sm.shader = _frag_shader
						var col := Color(0.8, 0.8, 0.8)
						if src is BaseMaterial3D:
							col = src.albedo_color
							if src.albedo_texture != null:
								sm.set_shader_parameter("albedo_tex", src.albedo_texture)
								sm.set_shader_parameter("use_tex", true)
							sm.set_shader_parameter("roughness", src.roughness)
							sm.set_shader_parameter("in_verts", src.vertex_color_use_as_albedo)
						elif src != null and src.has_meta("tex"):
							col = Art.tone(src)
						elif src != null and src.has_meta("town"):
							col = Color.WHITE
							sm.set_shader_parameter("in_verts", true)
						sm.set_shader_parameter("albedo", col)
						sm.set_shader_parameter("inner", col.lightened(0.45))
						sm.set_shader_parameter("to_body", Projection(rel))
						sm.set_shader_parameter("cut_lo", cut_lo)
						sm.set_shader_parameter("cut_hi", cut_hi)
						sm.set_shader_parameter("wobble_seed", seed)
						mi.set_surface_override_material(s, sm)
					holder.add_child(mi)
				var phm := PhysicsMaterial.new()
				phm.bounce = 0.3
				phm.friction = 0.7
				b.physics_material_override = phm
				parent.add_child(b)
				b.global_transform = Transform3D(xf.basis, xf * cc)
				var out := xf.basis * (cc - centre)
				var dir := (out.normalized() if out.length() > 0.01 else Vector3.UP) + Vector3(0, 0.6, 0)
				b.linear_velocity = vel * 0.5 + dir.normalized() * burst * randf_range(0.6, 1.3)
				b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
				b.set_meta("piece", true)
				_track(b, secs * randf_range(0.8, 1.2) if secs > 0.0 else randf_range(12.0, 18.0), (hi - lo).length() > 1.5)
				made.append(b)
	return made
