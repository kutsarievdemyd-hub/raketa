## Dents and bits falling off. The metal round a hit folds in: wherever it was hit (a big flat
## panel is cut finer there first, so it can bend in the middle), and never twice alike. The work
## is done on another thread and the new shape swapped in when it's ready, a frame or two later,
## so that nothing stutters in the very moment you crash. Loose parts (a bumper, a mirror) come
## off as their own little rigid bodies; glass cracks, crazes and drops out, pane by pane.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Self = preload("res://scripts/crumple.gd")

## The paint of these comes off where the metal's folded (its scuffs are in the vertex colours).
const PAINTS := ["CarPaint", "TaxiPaint", "TruckBlue", "TruckWhite", "Fender", "BusPaint", "BusTrim", "EnginePaint", "PolicePaint"]

static var _arrays := {}         # mesh -> its arrays, surface by surface (so the card needn't be asked)
static var _bent := {}           # MeshInstance3D's id -> the arrays it has now (the worker's own)
static var _jobs: Array = []
static var _lock := Mutex.new()
static var _task := -1
static var _busy := false
static var _scuffed := {}        # a paint -> the same with scuffs


## Dents every mesh under `root` around `p`, pushing along `push` (both in `ref`'s local
## space; |push| = how deep at the centre, in metres), fading out over `radius`.
## Meshes whose node (or parent) name starts with something in `skip` are left alone.
## Returns how many meshes will be bent.
## `mid`: roughly the middle of the thing, in the same space (sheet metal that's pushed along folds
## up away from it). `wide`: what hit it was that wide to either side of `p` (another car's nose),
## and all of that goes in as deep.
static func dent(root: Node3D, ref: Node3D, p: Vector3, push: Vector3, radius: float, skip: Array = [], seed: int = -1, mid := Vector3(0, 0.6, 0), wide := 0.0) -> int:
	if root == null or ref == null or not root.is_inside_tree():
		return 0
	if seed < 0:
		seed = randi()
	var ref_inv := ref.global_transform.affine_inverse()
	var parts: Array = []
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
		var ab: AABB = (xf * mi.get_aabb()).grow(radius)
		if not (ab.has_point(p) or wide > 0.0 and ab.intersects_segment(p - _across(push) * wide, p + _across(push) * wide)):
			continue
		# (a thing no bigger than the dent goes with it in one piece, more or less)
		parts.append([mi.get_instance_id(), learn(mi.mesh) if not mi.has_meta("bent") else [], xf])
		mi.set_meta("bent", true)
	if parts.is_empty():
		return 0
	_lock.lock()
	_jobs.append([parts, p, push, radius, seed, mid, wide])
	var start := not _busy
	_busy = true
	_lock.unlock()
	if start:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
		_task = WorkerThreadPool.add_task(_work, true, "dents")
	return parts.size()


## Waits till every dent is in (tests, screenshots).
static func settle() -> void:
	while _busy:
		OS.delay_msec(1)


## A mesh's arrays, read back from the card once and kept.
static func learn(m: Mesh) -> Array:
	if not _arrays.has(m):
		var a: Array = []
		for s in m.get_surface_count():
			a.append([Art.fetch(m, s), m.surface_get_material(s)])
		_arrays[m] = a
	return _arrays[m]


## A mesh whose arrays somebody already has: [[arrays, material], ...], surface by surface.
static func teach(m: Mesh, surfs: Array) -> void:
	_arrays[m] = surfs


## All of a model's, ahead of time (while the loading card's up).
static func learn_all(root: Node, skip: Array = []) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var no := false
		for sk in skip:
			no = no or String(mi.name).begins_with(sk)
		if not no and mi.mesh != null:
			learn(mi.mesh)


static func _work() -> void:
	while true:
		_lock.lock()
		if _jobs.is_empty():
			_busy = false
			_lock.unlock()
			return
		var j: Array = _jobs.pop_front()
		_lock.unlock()
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.seed = int(j[4]) & 0xFFFF
		var folds := FastNoiseLite.new()
		folds.noise_type = FastNoiseLite.TYPE_CELLULAR
		folds.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		folds.fractal_type = FastNoiseLite.FRACTAL_NONE
		folds.seed = (int(j[4]) >> 7) & 0xFFFF
		for part in j[0]:
			var had: Array = _bent.get(part[0], part[1])
			if had.is_empty():
				continue
			var got := _bend(had, part[2], j[1], j[2], j[3], n, folds, j[5], j[6])
			if got.is_empty():
				continue
			_bent[part[0]] = got
			var mesh := ArrayMesh.new()
			for s in got:
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[0])
				mesh.surface_set_material(mesh.get_surface_count() - 1, s[1])
			_swap.bind(part[0], mesh).call_deferred()


static func _swap(id: int, mesh: ArrayMesh) -> void:
	var mi := instance_from_id(id) as MeshInstance3D if is_instance_id_valid(id) else null
	if mi == null:
		_forget.bind(id).call_deferred()
		return
	var over: Array = []
	for s in mi.get_surface_override_material_count():
		over.append(mi.get_surface_override_material(s))
	mi.mesh = mesh
	for s in mini(over.size(), mesh.get_surface_count()):
		var m: Material = over[s] if over[s] != null else mesh.surface_get_material(s)
		if m is BaseMaterial3D and m.resource_name in PAINTS:
			mi.set_surface_override_material(s, _scuff(m))
		elif over[s] != null:
			mi.set_surface_override_material(s, over[s])


static func _forget(id: int) -> void:
	if not _busy:
		_bent.erase(id)


static func _scuff(m: BaseMaterial3D) -> BaseMaterial3D:
	if m.vertex_color_use_as_albedo:
		return m
	if not _scuffed.has(m):
		var c: BaseMaterial3D = m.duplicate()
		c.vertex_color_use_as_albedo = true
		_scuffed[m] = c
	return _scuffed[m]


const FINE := 0.13           # metres: no edge near a hit is longer than this

## Level, and square to the way it's pushed.
static func _across(push: Vector3) -> Vector3:
	return push.cross(Vector3.UP if absf(push.y) < 0.8 * push.length() else Vector3.RIGHT).normalized()


## One mesh, bent. `xf`: its place in the space `p` and `push` are in. [] if it wasn't touched.
static func _bend(had: Array, xf: Transform3D, p: Vector3, push: Vector3, radius: float, n: FastNoiseLite, folds: FastNoiseLite, mid: Vector3, wide := 0.0) -> Array:
	var out: Array = []
	var any := false
	var inv := xf.affine_inverse()
	var depth := push.length()
	var dir := push / maxf(depth, 0.0001)
	var side := _across(push)
	var up := side.cross(dir)
	var p0 := p - side * wide
	var p1 := p + side * wide
	n.frequency = 1.0 / radius * 1.3
	folds.frequency = 1.0 / radius * 2.1
	var r2 := radius * radius
	var wave := TAU / clampf(radius * 0.3, 0.2, 0.42)
	for s in had:
		var arr: Array = (s[0] as Array).duplicate()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var q := PackedVector3Array()
		q.resize(verts.size())
		var near := false
		for i in verts.size():
			q[i] = xf * verts[i]
		if not _touches(q, arr[Mesh.ARRAY_INDEX], p, r2) and not (wide > 0.0 and (_touches(q, arr[Mesh.ARRAY_INDEX], p0, r2) or _touches(q, arr[Mesh.ARRAY_INDEX], p1, r2))):
			out.append(s)
			continue
		# (packed arrays are handed round, not copied, and these belong to every car of the kind:
		# from here on it's our own)
		for k in arr.size():
			if arr[k] != null:
				arr[k] = arr[k].duplicate()
		_refine(arr, q, p0, p1, radius)
		verts = arr[Mesh.ARRAY_VERTEX]
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var town: bool = s[1] != null and (s[1] as Material).has_meta("town")     # (its colours are in its vertices)
		var paint: bool = town or s[1] != null and (s[1] as Material).resource_name in PAINTS
		if paint and col.is_empty():
			col.resize(verts.size())
			col.fill(Color.WHITE)
		var car: bool = s[1] is ShaderMaterial and not town and arr[Mesh.ARRAY_TEX_UV2] != null     # (shaders/car.gdshader: how worn it is is in its UV2)
		var worn: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if car else PackedVector2Array()
		var moved := PackedByteArray()
		moved.resize(verts.size())
		for i in verts.size():
			var v := q[i]
			var from := v - p
			if wide > 0.0:
				from -= side * clampf(from.dot(side), -wide, wide)
			var dd := from.length_squared()
			if dd >= r2:
				continue
			near = true
			var t := sqrt(dd) / radius
			var k := 1.0 - t * t
			k *= k
			# in, by more here and less there; folded into facets with ridges between them; and what's
			# pushed in has to come out somewhere: a lip round the rim
			var a := n.get_noise_3dv(v)
			var f := folds.get_noise_3dv(v) + 0.5
			var in_ := k * (1.0 + 0.5 * a) - 0.38 * k * (1.0 - f) - 0.10 * smoothstep(0.55, 0.85, t) * (1.0 - smoothstep(0.85, 1.0, t))
			var across := n.get_noise_3d(v.y * 1.7 + 31.0, v.z * 1.7, v.x * 1.7) * 0.30 * k
			var over_ := n.get_noise_3d(v.z * 1.7, v.x * 1.7 + 57.0, v.y * 1.7) * 0.22 * k
			# what's pushed along its own length folds like an accordion, up and away from the middle
			var out_ := v - mid
			out_ -= dir * out_.dot(dir)
			var fold := out_.normalized() * (sin(v.dot(dir) * wave + a * 2.6) * depth * k * 0.26)
			q[i] = v + dir * (depth * in_) + side * (depth * across) + up * (depth * over_) + fold
			verts[i] = inv * q[i]
			moved[i] = 1
			if car:
				worn[i] = Vector2(minf(1.0, worn[i].x + clampf(k * depth * 2.7 * (0.3 + 0.9 * f) + maxf(0.0, a) * k * 0.25, 0.0, 0.8)), worn[i].y)
			elif paint:
				var bare := clampf(k * depth * 3.2 * (0.45 + 0.9 * f) + maxf(0.0, a) * k * 0.35, 0.0, 0.62)
				col[i] = col[i] * Color(1.0 - bare, 1.0 - bare * 0.97, 1.0 - bare * 0.92, 1.0)
		if not near:
			out.append(s)
			continue
		any = true
		arr[Mesh.ARRAY_VERTEX] = verts
		if car:
			arr[Mesh.ARRAY_TEX_UV2] = worn
		elif paint:
			arr[Mesh.ARRAY_COLOR] = col
		if arr[Mesh.ARRAY_NORMAL] != null:
			arr[Mesh.ARRAY_NORMAL] = _normals(verts, arr[Mesh.ARRAY_INDEX], arr[Mesh.ARRAY_NORMAL], moved)
		arr[Mesh.ARRAY_TANGENT] = null
		out.append([arr, s[1]])
	return out if any else []


## Does any triangle come within reach of `p`?
static func _touches(q: PackedVector3Array, idx: PackedInt32Array, p: Vector3, r2: float) -> bool:
	for v in q:
		if v.distance_squared_to(p) < r2:
			return true
	# (a big one may, without any of its corners)
	for t in range(0, idx.size() - 2, 3):
		var a := q[idx[t]]
		var b := q[idx[t + 1]]
		var c := q[idx[t + 2]]
		if a.distance_squared_to(b) + b.distance_squared_to(c) < r2 * 0.5:
			continue
		for e in [[a, b], [b, c], [c, a]]:
			if Geometry3D.get_closest_point_to_segment(p, e[0], e[1]).distance_squared_to(p) < r2:
				return true
		var pl := Plane(a, b, c)
		if absf(pl.distance_to(p)) * absf(pl.distance_to(p)) < r2 and Geometry3D.ray_intersects_triangle(p + pl.normal * 9.0, -pl.normal, a, b, c) != null:
			return true
	return false


## Cuts the triangles near `p0`..`p1` finer. Whether an edge is cut depends on the edge alone, so that
## the triangles on both sides of it agree and no crack opens between them.
static func _refine(arr: Array, q: PackedVector3Array, p0: Vector3, p1: Vector3, radius: float) -> void:
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var fine := maxf(FINE, radius * 0.13)
	var f2 := fine * fine
	var r2 := radius * radius * 1.1
	var spot := p0.is_equal_approx(p1)
	var done := PackedInt32Array()
	var work := idx
	for pass_ in 6:
		var mids := {}
		var next := PackedInt32Array()
		var cut_any := false
		for t in range(0, work.size() - 2, 3):
			var v := [work[t], work[t + 1], work[t + 2]]
			var m := [-1, -1, -1]
			var n := 0
			for e in 3:
				var a: int = v[e]
				var b: int = v[(e + 1) % 3]
				if q[a].distance_squared_to(q[b]) <= f2:
					continue
				if spot:
					if Geometry3D.get_closest_point_to_segment(p0, q[a], q[b]).distance_squared_to(p0) > r2:
						continue
				else:
					var c := Geometry3D.get_closest_points_between_segments(p0, p1, q[a], q[b])
					if c[0].distance_squared_to(c[1]) > r2:
						continue
				var key := (mini(a, b) << 32) | maxi(a, b)
				if not mids.has(key):
					mids[key] = _middle(arr, q, a, b)
				m[e] = mids[key]
				n += 1
			if n == 0:
				done.append_array(PackedInt32Array(v))
				continue
			cut_any = true
			if n == 3:
				next.append_array(PackedInt32Array([v[0], m[0], m[2], m[0], v[1], m[1], m[2], m[1], v[2], m[0], m[1], m[2]]))
			elif n == 2:
				# (the corner between the two cut edges comes off; the rest is a quad)
				var c := 0 if m[1] < 0 else 1 if m[2] < 0 else 2
				var a: int = v[c]
				var b: int = v[(c + 1) % 3]
				var d: int = v[(c + 2) % 3]
				var ab: int = m[c]
				var da: int = m[(c + 2) % 3]
				next.append_array(PackedInt32Array([a, ab, da, ab, b, d, ab, d, da]))
			else:
				var c := 0 if m[0] >= 0 else 1 if m[1] >= 0 else 2
				var a: int = v[c]
				var b: int = v[(c + 1) % 3]
				var d: int = v[(c + 2) % 3]
				next.append_array(PackedInt32Array([a, m[c], d, m[c], b, d]))
		work = next
		if not cut_any:
			break
	done.append_array(work)
	arr[Mesh.ARRAY_INDEX] = done


## A new vertex halfway along an edge.
static func _middle(arr: Array, q: PackedVector3Array, a: int, b: int) -> int:
	var i := q.size()
	q.append((q[a] + q[b]) * 0.5)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	v.append((v[a] + v[b]) * 0.5)
	arr[Mesh.ARRAY_VERTEX] = v
	if arr[Mesh.ARRAY_NORMAL] != null:
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		n.append((n[a] + n[b]).normalized())
		arr[Mesh.ARRAY_NORMAL] = n
	if arr[Mesh.ARRAY_COLOR] != null:
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		c.append(c[a].lerp(c[b], 0.5))
		arr[Mesh.ARRAY_COLOR] = c
	if arr[Mesh.ARRAY_CUSTOM0] != null:
		var l: PackedByteArray = arr[Mesh.ARRAY_CUSTOM0]
		l.append_array(l.slice(a * 4, a * 4 + 4))
		arr[Mesh.ARRAY_CUSTOM0] = l
	for k in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arr[k] != null:
			var u: PackedVector2Array = arr[k]
			u.append((u[a] + u[b]) * 0.5)
			arr[k] = u
	return i


## Smooth normals for the vertices that moved, from their triangles (split vertices keep their
## hard edges). Same winding as Godot's own generate_normals().
static func _normals(v: PackedVector3Array, ids: PackedInt32Array, old: PackedVector3Array, moved: PackedByteArray) -> PackedVector3Array:
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	for t in range(0, ids.size() - 2, 3):
		var a := ids[t]
		var b := ids[t + 1]
		var c := ids[t + 2]
		if moved[a] + moved[b] + moved[c] == 0:
			continue
		var fn := (v[a] - v[c]).cross(v[a] - v[b])
		nrm[a] += fn
		nrm[b] += fn
		nrm[c] += fn
	for i in nrm.size():
		var n := nrm[i]
		if moved[i] == 0 or n.length_squared() < 1e-16:
			nrm[i] = old[i]
		else:
			nrm[i] = n.normalized()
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
	Art.smooth(b)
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


const GLASS := preload("res://shaders/glass.gdshader")

## A pane's own material once it's been hit: it looks like it did, plus the damage.
static func _hit_glass(mi: MeshInstance3D) -> ShaderMaterial:
	var had := mi.material_override as ShaderMaterial
	if had != null and had.shader == GLASS:
		return had
	var m := ShaderMaterial.new()
	m.shader = GLASS
	var plain := mi.get_active_material(0)
	var was := plain as BaseMaterial3D
	if plain is ShaderMaterial and (plain as ShaderMaterial).shader == GLASS:
		m = plain.duplicate()     # (a car's glass: this pane has its own from now on)
	elif was != null:
		m.set_shader_parameter("tint", was.albedo_color)
		m.set_shader_parameter("rough", was.roughness)
		m.set_shader_parameter("metal", was.metallic)
		if was.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
			m.set_shader_parameter("near_fade", was.distance_fade_max_distance)
	m.set_shader_parameter("hits", 0)
	m.set_meta("hit", PackedVector4Array())
	m.set_meta("seeds", PackedFloat32Array())
	if mi.mesh != null:
		m.set_shader_parameter("face", _faces(mi.mesh))
	mi.material_override = m
	return m


static var _facing := {}

## Which way a pane faces, by and large (the cracks are drawn on that plane: on the curve itself
## they'd come out stretched). Zero for glass with more than one side to it.
static func _faces(m: Mesh) -> Vector3:
	if not _facing.has(m):
		var sum := Vector3.ZERO
		var area := 0.0
		for s in learn(m):
			var v: PackedVector3Array = s[0][Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = s[0][Mesh.ARRAY_INDEX]
			for t in range(0, idx.size() - 2, 3):
				var n := (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]])
				area += n.length()
				sum += n if n.dot(sum) >= 0.0 else -n
		_facing[m] = sum.normalized() if area > 0.0 and sum.length() > area * 0.75 else Vector3.ZERO
	return _facing[m]


## A knock on a pane that stays in its frame: a star of cracks round `at` (in the mesh's own
## space) running up to `size` metres. They're drawn on the glass, so they bend with it.
static func crack(mi: MeshInstance3D, at: Vector3, size: float, seed: int) -> void:
	if mi == null or mi.mesh == null or mi.has_meta("smashed"):
		return
	var m := _hit_glass(mi)
	var hits: PackedVector4Array = m.get_meta("hit")
	var seeds: PackedFloat32Array = m.get_meta("seeds")
	if hits.size() >= 8:
		hits.remove_at(0)
		seeds.remove_at(0)
	hits.append(Vector4(at.x, at.y, at.z, size))
	seeds.append(float(posmod(seed, 997)) * 0.37 + 1.0)
	m.set_meta("hit", hits)
	m.set_meta("seeds", seeds)
	var h8 := hits.duplicate()
	h8.resize(8)
	var s8 := seeds.duplicate()
	s8.resize(8)
	m.set_shader_parameter("hits", hits.size())
	m.set_shader_parameter("hit", h8)
	m.set_shader_parameter("seeds", s8)


## The point of the pane nearest to `p` (in the mesh's own space), and how far away that is.
static func on_glass(mi: MeshInstance3D, p: Vector3) -> Array:
	var best := Vector3.ZERO
	var bd := INF
	for s in learn(mi.mesh):
		var v: PackedVector3Array = s[0][Mesh.ARRAY_VERTEX]
		var k := -1
		for i in v.size():
			var d := v[i].distance_squared_to(p)
			if d < bd:
				bd = d
				k = i
		if k < 0:
			continue
		best = v[k]
		# (that's the nearest corner: now anywhere on the triangles round it)
		var idx: PackedInt32Array = s[0][Mesh.ARRAY_INDEX]
		var c := best
		for t in range(0, idx.size() - 2, 3):
			if v[idx[t]] != c and v[idx[t + 1]] != c and v[idx[t + 2]] != c:
				continue
			var q := _on_triangle(p, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
			var d := q.distance_squared_to(p)
			if d < bd:
				bd = d
				best = q
	return [best, sqrt(bd)]


static func _on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	var nn := n.length_squared()
	if nn > 1e-14:
		var q := p - n * ((p - a).dot(n) / nn)
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return q
	var best := Geometry3D.get_closest_point_to_segment(p, a, b)
	for e in [[b, c], [c, a]]:
		var q := Geometry3D.get_closest_point_to_segment(p, e[0], e[1])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


## Glass that's had enough: crazed all over (it still hangs in the frame) and a spray of crumbs.
static func smash_glass(mi: MeshInstance3D, parent: Node, at: Vector3) -> void:
	if mi == null or mi.has_meta("smashed"):
		return
	_hit_glass(mi).set_shader_parameter("crazed", 1.0)
	mi.set_meta("smashed", true)
	Fx.shards(parent, at, [Color("#DDF2FF"), Color("#BFE3F5"), Color("#FFFFFF")], 14, 0.06, 3.0, true)


static var _panes := {}          # a car's glass (one mesh) -> its panes, each a mesh of its own

## A car's windows, one by one: `glass` (all of them in one mesh) is taken apart where they don't
## touch, the first time any of them is hit.
static func panes(glass: MeshInstance3D) -> Array:
	if glass == null:
		return []
	if glass.has_meta("panes"):
		return (glass.get_meta("panes") as Array).filter(func(e): return is_instance_valid(e))
	if not _panes.has(glass.mesh):
		_panes[glass.mesh] = _take_apart(learn(glass.mesh))
	var out: Array = []
	var over := glass.material_override
	for m in _panes[glass.mesh]:
		var mi := MeshInstance3D.new()
		mi.name = "Pane_%d" % out.size()
		mi.mesh = m
		mi.material_override = over
		mi.cast_shadow = glass.cast_shadow
		mi.layers = glass.layers
		mi.visibility_range_end = glass.visibility_range_end
		mi.visibility_range_end_margin = glass.visibility_range_end_margin
		glass.add_child(mi)
		out.append(mi)
	glass.mesh = null
	glass.set_meta("panes", out)
	return out


static func _take_apart(surfs: Array) -> Array:
	var out: Array = []
	for s in surfs:
		var arr: Array = s[0]
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		# (vertices in the same place are the same vertex)
		var at := {}
		var root := PackedInt32Array()
		root.resize(v.size())
		for i in v.size():
			var key := (v[i] * 2000.0).round()
			if not at.has(key):
				at[key] = i
			root[i] = at[key]
		var find := func(i: int) -> int:
			while root[i] != i:
				root[i] = root[root[i]]
				i = root[i]
			return i
		for t in range(0, idx.size() - 2, 3):
			var a: int = find.call(idx[t])
			for k in [1, 2]:
				var b: int = find.call(idx[t + k])
				if a != b:
					root[b] = a
		var groups := {}
		for t in range(0, idx.size() - 2, 3):
			var g: int = find.call(idx[t])
			if not groups.has(g):
				groups[g] = PackedInt32Array()
			groups[g].append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))     # (with a cast it'd be a copy that grows)
		for g in groups:
			var tris: PackedInt32Array = groups[g]
			var map := {}
			var na: Array = []
			na.resize(Mesh.ARRAY_MAX)
			var nv := PackedVector3Array()
			var nn := PackedVector3Array()
			var ni := PackedInt32Array()
			for i in tris:
				if not map.has(i):
					map[i] = nv.size()
					nv.append(v[i])
					nn.append(arr[Mesh.ARRAY_NORMAL][i])
				ni.append(map[i])
			na[Mesh.ARRAY_VERTEX] = nv
			na[Mesh.ARRAY_NORMAL] = nn
			na[Mesh.ARRAY_INDEX] = ni
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			m.surface_set_material(0, s[1])
			_arrays[m] = [[na, s[1]]]
			out.append(m)
	return out


## The glass of a vehicle takes a knock at `p` (in `ref`'s space) of `dv` m/s: the pane that's
## nearest gets it worst. A star of cracks; crazed all over; gone. Returns the worst of it (0..3).
static func knock_glass(list: Array, ref: Node3D, p: Vector3, dv: float, seed: int, vel: Vector3) -> int:
	var worst := 0
	var inv := ref.global_transform.affine_inverse()
	var i := 0
	for mi: MeshInstance3D in list:
		i += 1
		if not is_instance_valid(mi) or mi.mesh == null or not mi.is_inside_tree() or mi.has_meta("gone"):
			continue
		var to := mi.global_transform.affine_inverse() * (ref.global_transform * p)
		var ab := mi.get_aabb()
		# (a windscreen is glued in: it cracks when the body twists, a long way from the bump)
		var far: float = mi.get_meta("far", 6.5)
		if dv - to.distance_to(to.clamp(ab.position, ab.end)) * far < 1.6:
			continue
		var near := on_glass(mi, to)
		var e := dv - float(near[1]) * far
		if e < 1.6:
			continue
		var n := int(mi.get_meta("cracks", 0))
		if e > 10.5 or (mi.has_meta("smashed") and e > 3.5):
			drop_glass(mi, vel, seed + i)
			worst = 3
		elif e > 6.0 or n >= 3:
			if not mi.has_meta("smashed"):
				var c := mi.global_transform * mi.get_aabb().get_center()
				smash_glass(mi, ref.get_parent(), c)
				worst = maxi(worst, 2)
		else:
			var at: Vector3 = near[0]
			var size := clampf(0.16 + e * 0.07, 0.2, 0.7)
			if float(near[1]) > 0.35:
				# (nothing touched it: it gave where the twist was worst, somewhere on that side)
				var luck := float(hash(seed + i * 7) % 1000) * 0.001
				at = on_glass(mi, at.lerp(ab.get_center(), lerpf(0.2, 0.75, luck)))[0]
				size = clampf(0.3 + e * 0.13, 0.35, 1.1)
			crack(mi, at, size, seed + i * 13)
			mi.set_meta("cracks", n + 1)
			worst = maxi(worst, 1)
	return worst


## A pane drops out of its frame in a thousand bits.
static func drop_glass(mi: MeshInstance3D, vel: Vector3, _seed: int) -> void:
	if mi.has_meta("gone"):
		return
	mi.set_meta("gone", true)
	mi.set_meta("smashed", true)
	mi.visible = false
	if _burst == null:
		_burst = load("res://scripts/burst.gd")
	var ab := mi.get_aabb()
	var c := mi.global_transform * ab.get_center()
	# (its own plane: thin the way it's thinnest)
	var ax := ab.size.min_axis_index()
	var b := mi.global_basis.orthonormalized()
	var z: Vector3 = b[ax]
	var x: Vector3 = b[(ax + 1) % 3]
	var size := Vector2(ab.size[(ax + 1) % 3], ab.size[(ax + 2) % 3])
	var w: Node = mi.get_tree().get_first_node_in_group("world")
	var parent: Node = w.level_root if w != null and w.get("level_root") != null else mi.get_tree().current_scene
	_burst.glass(parent, Transform3D(Basis(x, z.cross(x), z), c), size, vel, mi.global_position.y - 1.2)


static var _burst: GDScript = null
