## The traffic lights. The model (tools/make_city_props.py) has dark lenses; which of its lamps burns goes by the
## clock everybody shares, so nobody has to tell anybody: one mesh of little discs for the whole town, and its
## shader (signal.gdshader) counts along. One that's been knocked down stays dark, and the others at its
## crossing only blink from then on: everybody for themselves.
extends MultiMeshInstance3D

const Smash = preload("res://scripts/smash.gd")

const CYCLE := 26.0        # s: green one way, amber, a moment of nothing; then the other way
const GREEN := 10.0
const AMBER := 12.4
const HEADS := [[Vector3(-0.394, 4.86, -3.9), 0.345, 0.125], [Vector3(-0.435, 3.05, 0.0), 0.29, 0.105]]     # [the middle lens, how far apart they are, their size]

var list: Array = []       # [where, yaw, crossing (its place), for those who come along x?, its number in Smash.items]
var _out := {}             # the ones that are down
var _data := PackedColorArray()
var _t := 0.0


## 0 red, 1 amber, 2 green for whoever comes along x (or along z) to a crossing that lags `lit` seconds behind.
static func shows(lit: float, ew: bool, now: float) -> int:
	var t := fposmod(now + lit + (CYCLE * 0.5 if ew else 0.0), CYCLE)
	return 2 if t < GREEN else 1 if t < AMBER else 0


## How long until they get red.
static func left(lit: float, ew: bool, now: float) -> float:
	return maxf(0.0, AMBER - fposmod(now + lit + (CYCLE * 0.5 if ew else 0.0), CYCLE))


## How long until they get green (0: they have it).
static func wait(lit: float, ew: bool, now: float) -> float:
	var t := fposmod(now + lit + (CYCLE * 0.5 if ew else 0.0), CYCLE)
	return 0.0 if t < GREEN else CYCLE - t


## `of`: how each of them lags (Roads.Cross.lit), by the place of its crossing.
func build(lights: Array, of: Dictionary) -> void:
	name = "Lights"
	list = lights
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _disc()
	mm.instance_count = list.size() * 6
	var box := AABB()
	for i in list.size():
		var e: Array = list[i]
		var b := Basis(Vector3.UP, e[1])
		var lit: float = of.get(e[2], -1.0)
		if i == 0:
			box = AABB(e[0], Vector3.ONE)
		box = box.expand(e[0])
		for h in 2:
			var head: Array = HEADS[h]
			for k in 3:
				var at: Vector3 = (e[0] as Vector3) + b * ((head[0] as Vector3) + Vector3(0, (1 - k) * float(head[1]), 0))
				var n := i * 6 + h * 3 + k
				mm.set_instance_transform(n, Transform3D(b.scaled_local(Vector3(1, head[2], head[2])), at))
				mm.set_instance_color(n, [Color(1.0, 0.012, 0.006), Color(1.0, 0.33, 0.0), Color(0.0, 0.86, 0.17)][k])
				_data.append(Color(k, maxf(lit, 0.0), 1.0 if e[3] else 0.0, 0.0 if lit >= 0.0 else 1.0))
				mm.set_instance_custom_data(n, _data[n])
	multimesh = mm
	custom_aabb = box.grow(6.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("keep", true)
	set_process(false)


static func _disc() -> ArrayMesh:
	# (eight corners, towards -x like the lenses, a little domed)
	var v := PackedVector3Array([Vector3(-0.02, 0, 0)])
	var ix := PackedInt32Array()
	for k in 10:
		var a := TAU * k / 10.0
		v.append(Vector3(0, cos(a), sin(a)))
		ix.append_array([0, 1 + k, 1 + (k + 1) % 10])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/signal.gdshader")
	m.surface_set_material(0, mat)
	return m


## Every frame: the time. Returns the crossings where one has come down since the last call.
func tick(now: float, delta: float) -> Array:
	var gone: Array = []
	if multimesh == null:
		return gone
	(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("now", fposmod(now, CYCLE))
	_t -= delta
	if _t > 0.0:
		return gone
	_t = 0.4
	for i in list.size():
		if _out.has(i):
			continue
		var idx: int = list[i][4]
		if idx < 0 or idx >= Smash.items.size():
			continue
		var it: Dictionary = Smash.items[idx]
		if not it["broken"] and (not is_instance_valid(it["node"]) or not (it["node"] as Node).has_meta("leaning")):
			continue
		_out[i] = true
		gone.append(list[i][2])
		for j in list.size():
			if list[j][2] == list[i][2]:
				for n in range(j * 6, j * 6 + 6):
					_data[n].a = 2.0 if _out.has(j) else 1.0
					multimesh.set_instance_custom_data(n, _data[n])
	return gone
