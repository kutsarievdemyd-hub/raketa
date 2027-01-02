## Plain silhouettes for casting shadows (car_bake.gd, folk_bake.gd): only corners, each of them
## once, and as few triangles as will do. A shadow map can't tell a door handle from a door.
extends RefCounted


## Corners that sit in the same spot become one. [corners, triangles, which of the old ones each is]
static func weld(v: PackedVector3Array, ix: PackedInt32Array, grid := 0.0005) -> Array:
	var at := {}
	var pos := PackedVector3Array()
	var from := PackedInt32Array()
	var to := PackedInt32Array()
	to.resize(v.size())
	for i in v.size():
		var q := v[i].snapped(Vector3.ONE * grid)
		if not at.has(q):
			at[q] = pos.size()
			pos.append(v[i])
			from.append(i)
		to[i] = at[q]
	var out := PackedInt32Array()
	var had := {}
	for i in range(0, ix.size(), 3):
		var a := to[ix[i]]
		var b := to[ix[i + 1]]
		var c := to[ix[i + 2]]
		if a == b or b == c or a == c:
			continue
		# (a panel's inside and outside, once they're in the same spot, are one sheet)
		var key := Vector3i(mini(a, mini(b, c)), maxi(a, maxi(b, c)), a + b + c)
		if had.has(key):
			continue
		had[key] = true
		out.append_array([a, b, c])
	return [pos, out, from]


## At most `err` metres off the shape.
static func thin(pos: PackedVector3Array, ix: PackedInt32Array, err: float) -> PackedInt32Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_INDEX] = ix
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	return st.generate_lod(err, 3)


## The separate pieces of a mesh: [[box, triangles], ...]
static func pieces(pos: PackedVector3Array, ix: PackedInt32Array) -> Array:
	var root := PackedInt32Array()
	root.resize(pos.size())
	for i in pos.size():
		root[i] = i
	for i in range(0, ix.size(), 3):
		var a := _root(root, ix[i])
		for j in [ix[i + 1], ix[i + 2]]:
			var b := _root(root, j)
			root[b] = a
	var by := {}
	for i in range(0, ix.size(), 3):
		var r := _root(root, ix[i])
		if not by.has(r):
			by[r] = [AABB(pos[ix[i]], Vector3.ZERO), PackedInt32Array()]
		for j in 3:
			by[r][0] = (by[r][0] as AABB).expand(pos[ix[i + j]])
		by[r][1].append_array([ix[i], ix[i + 1], ix[i + 2]])     # (with a cast it'd be a copy that grows)
	return by.values()


static func _root(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		root[i] = root[root[i]]
		i = root[i]
	return i


## A drum lying across (a wheel), added to pos/ix.
static func drum(pos: PackedVector3Array, ix: PackedInt32Array, at: Vector3, r: float, wide: float, n := 10) -> void:
	var k := pos.size()
	for s in 2:
		for i in n:
			var a := TAU * i / n
			pos.append(at + Vector3((s - 0.5) * wide, sin(a) * r, cos(a) * r))
	for i in n:
		var j := (i + 1) % n
		ix.append_array([k + i, k + j, k + n + i, k + j, k + n + j, k + n + i])
		if i > 0 and i < n - 1:
			ix.append_array([k, k + i + 1, k + i, k + n, k + n + i, k + n + i + 1])


## A mesh out of `extra` (arrays by their Mesh.ARRAY_ number, `width` values a corner) and the
## triangles for near by and for further away {how coarse: triangles}, with nothing left over.
static func build(pos: PackedVector3Array, near: PackedInt32Array, lods: Dictionary, extra: Dictionary = {}) -> ArrayMesh:
	var to := {}
	var keep := PackedInt32Array()
	var sets := [near] + lods.values()
	for s in sets.size():
		var out := (sets[s] as PackedInt32Array).duplicate()
		for i in out.size():
			if not to.has(out[i]):
				to[out[i]] = keep.size()
				keep.append(out[i])
			out[i] = to[out[i]]
		sets[s] = out
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	for i in keep:
		v.append(pos[i])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = sets[0]
	for k in extra:
		var src = extra[k]
		var out = src.duplicate()
		var w: int = src.size() / pos.size()
		out.resize(keep.size() * w)
		for i in keep.size():
			for j in w:
				out[i * w + j] = src[keep[i] * w + j]
		a[k] = out
	var ld := {}
	for i in lods.size():
		ld[lods.keys()[i]] = sets[i + 1]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], ld)
	return im.get_mesh()
