extends Node3D
## Loose newspaper pages blown along the streets by the wind: they skid, hop on gusts and
## tumble. Each page drifts a stretch downwind, then quietly starts over (only far from
## the camera, so you never see it pop). Cosmetic and local.

const WIND := Vector3(1.0, 0.0, 0.06)
const STRETCH := 26.0

var pages: Array = []  # {node, start, s, speed, phase, spin}
var _t := 0.0
var _near: Array = []  # those of them near the camera
var _ask := 0.0


func setup(spots: Array, rng: RandomNumberGenerator) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#EDE8DC")
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("#4A4A4A")
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.3)
	qm.orientation = PlaneMesh.FACE_Y
	var lines := QuadMesh.new()
	lines.size = Vector2(0.3, 0.04)
	lines.orientation = PlaneMesh.FACE_Y
	for p in spots:
		var node := Node3D.new()
		add_child(node)
		var sheet := MeshInstance3D.new()
		sheet.mesh = qm
		sheet.material_override = m
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(sheet)
		for k in 3:
			var l := MeshInstance3D.new()
			l.mesh = lines
			l.material_override = ink
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.position = Vector3(0, 0.002, -0.08 + k * 0.07)
			node.add_child(l)
		pages.append({
			"node": node, "start": p, "s": rng.randf() * STRETCH,
			"speed": rng.randf_range(0.6, 1.4), "phase": rng.randf() * TAU, "spin": rng.randf_range(-2.0, 2.0),
		})


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	var dir := WIND.normalized()
	_ask -= delta
	if _ask <= 0.0:
		_ask = 0.5
		_near.clear()
		for pg in pages:
			var on: bool = cam == null or cam.global_position.distance_squared_to(pg["start"]) < 4900.0
			(pg["node"] as Node3D).visible = on
			if on:
				_near.append(pg)
	for pg in _near:
		var node: Node3D = pg["node"]
		var start: Vector3 = pg["start"]
		var ph: float = pg["phase"]
		# gusts: mostly lazy, sometimes a rush
		var gust := 0.3 + maxf(0.0, sin(_t * 0.7 + ph)) * 1.6 + maxf(0.0, sin(_t * 2.3 + ph * 3.0)) * 0.4
		pg["s"] += delta * pg["speed"] * gust
		var s: float = pg["s"]
		if s > STRETCH:
			var here: Vector3 = start + dir * s
			if cam == null or cam.global_position.distance_to(here) > 30.0:
				pg["s"] = 0.0
				s = 0.0
			else:
				pg["s"] = STRETCH  # wait out of sight before starting over
				s = STRETCH
		var side := Vector3(-dir.z, 0, dir.x) * sin(s * 0.5 + ph) * 0.8
		var hop := maxf(0.0, sin(_t * 3.0 + ph)) * 0.5 * clampf(gust - 0.8, 0.0, 1.0)
		node.position = start + dir * s + side + Vector3(0, 0.03 + hop, 0)
		node.rotation = Vector3(sin(_t * 2.0 + ph) * (0.2 + hop * 2.0), _t * pg["spin"] * 0.3 + ph, cos(_t * 1.7 + ph) * (0.15 + hop * 2.0))
