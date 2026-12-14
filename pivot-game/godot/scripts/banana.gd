## A banana on the floor. Nobody knows where it came from. Step on it and you fall.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")

var game: Node
var _cooldown := 0.0


func setup(g: Node, pos: Vector3) -> void:
	game = g
	position = pos
	mass = 0.2
	can_sleep = false
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.08
	sh.height = 0.45
	cs.shape = sh
	cs.rotation = Vector3(0, 0, PI / 2)
	add_child(cs)
	var peel := Art.mesh_capsule(self, Vector3.ZERO, 0.08, 0.45, Art.hex("#FFE135"))
	peel.rotation = Vector3(0, 0, PI / 2)
	Art.mesh_box(self, Vector3(0.24, 0.02, 0), Vector3(0.05, 0.05, 0.05), Art.hex("#5A3B1C"))

	var area := Area3D.new()
	var acs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.35
	acs.shape = s
	area.add_child(acs)
	add_child(area)
	area.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if global_position.y < -6.0:
		global_position = Vector3(0, 0.3, 3)
		linear_velocity = Vector3.ZERO


func _on_body_entered(body: Node) -> void:
	if _cooldown > 0.0 or not game.is_playing():
		return
	if body.is_in_group("movers") and not body.is_stunned():
		_cooldown = 1.0
		body.slip()
		# the banana shoots away and waits somewhere else
		apply_central_impulse(Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)).normalized() * 0.8)
