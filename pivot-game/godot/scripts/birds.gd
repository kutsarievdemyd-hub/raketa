extends Node3D
## A few birds wheeling high over the city. Two flat wings each, flapping now and then and
## gliding the rest of the time. Cosmetic and local.

var birds: Array = []  # {wings:[Node3D, Node3D], node, center, radius, height, speed, phase}
var _t := 0.0


func setup(centers: Array, rng: RandomNumberGenerator) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#3A3F4B")
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.8, 0.03, 0.28)
	var body_mesh := CapsuleMesh.new()
	body_mesh.radial_segments = 8
	body_mesh.rings = 2
	body_mesh.radius = 0.09
	body_mesh.height = 0.55
	for c in centers:
		var n := rng.randi_range(3, 6)
		for k in n:
			var node := Node3D.new()
			add_child(node)
			var body := MeshInstance3D.new()
			body.mesh = body_mesh
			body.material_override = m
			body.rotation.x = PI / 2
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(body)
			var wings: Array = []
			for side in [-1.0, 1.0]:
				var pivot := Node3D.new()
				node.add_child(pivot)
				var w := MeshInstance3D.new()
				w.mesh = wing_mesh
				w.material_override = m
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				w.position = Vector3(side * 0.42, 0, 0.04)
				w.rotation.y = side * 0.35  # swept back
				pivot.add_child(w)
				wings.append(pivot)
			birds.append({
				"node": node, "wings": wings, "center": c,
				"radius": rng.randf_range(14.0, 30.0), "height": rng.randf_range(32.0, 48.0),
				"speed": rng.randf_range(0.18, 0.3) * (1.0 if rng.randf() < 0.7 else -1.0),
				"phase": rng.randf() * TAU, "flap": rng.randf() * 10.0,
			})


func _process(delta: float) -> void:
	_t += delta
	for b in birds:
		var a: float = b["phase"] + _t * b["speed"]
		var r: float = b["radius"]
		var c: Vector3 = b["center"]
		var h: float = b["height"] + sin(_t * 0.4 + b["phase"]) * 2.0
		var pos := c + Vector3(cos(a) * r, h, sin(a) * r)
		var node: Node3D = b["node"]
		var fwd := Vector3(-sin(a), 0, cos(a)) * signf(b["speed"])
		node.global_position = pos
		node.look_at(pos + fwd, Vector3.UP)
		node.rotation.z = -0.35 * signf(b["speed"])  # banking into the circle
		# flap for a bit, then glide
		var cyc := fmod(_t + b["flap"], 6.0)
		var ang := sin(_t * 11.0) * 0.6 if cyc < 1.6 else 0.12
		b["wings"][0].rotation.z = ang
		b["wings"][1].rotation.z = -ang
