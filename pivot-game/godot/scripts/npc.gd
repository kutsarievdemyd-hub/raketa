## Neighbors that get in the way.
##  - "karen": stands on the landing, can be shoved, always walks back to her spot.
##  - "cat":   wanders around the lobby at random and meows.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")

var game: Node
var kind: String = "karen"
var home: Vector3
var area_min: Vector3
var area_max: Vector3

var _target: Vector3
var _retarget := 0.0
var _talk_cd := 2.0

const KAREN_LINES := [
	"Do you have a PERMIT for that couch?",
	"I'm calling the building manager.",
	"This is a QUIET building.",
	"You scuffed the wallpaper. I saw it.",
	"In MY day, movers had manners.",
]


func setup(g: Node, k: String, pos: Vector3) -> void:
	game = g
	kind = k
	home = pos
	position = pos
	_target = pos
	lock_rotation = true
	can_sleep = false
	var pm := PhysicsMaterial.new()
	pm.friction = 0.2
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	if kind == "karen":
		mass = 14.0
		var cap := CapsuleShape3D.new()
		cap.radius = 0.42
		cap.height = 1.8
		cs.shape = cap
		add_child(cs)
		Art.mesh_capsule(self, Vector3.ZERO, 0.42, 1.8, Art.hex("#B04A8C"))
		# the haircut
		Art.mesh_box(self, Vector3(0.05, 0.85, 0.05), Vector3(0.7, 0.28, 0.6), Art.hex("#E8C26A"))
		Art.mesh_sphere(self, Vector3(-0.14, 0.52, -0.36), 0.06, Color.WHITE)
		Art.mesh_sphere(self, Vector3(0.14, 0.52, -0.36), 0.06, Color.WHITE)
		Art.label(self, Vector3(0, 1.35, 0), "Karen (4B)", 36, Art.hex("#FFB3E1"), true)
	else:
		mass = 0.8
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.3, 0.3, 0.6)
		cs.shape = sh
		add_child(cs)
		var orange := Art.hex("#F28C28")
		Art.mesh_box(self, Vector3.ZERO, Vector3(0.3, 0.3, 0.6), orange)
		Art.mesh_box(self, Vector3(0, 0.15, -0.35), Vector3(0.28, 0.26, 0.24), orange)
		Art.mesh_box(self, Vector3(-0.08, 0.32, -0.38), Vector3(0.07, 0.1, 0.05), orange)
		Art.mesh_box(self, Vector3(0.08, 0.32, -0.38), Vector3(0.07, 0.1, 0.05), orange)
		Art.mesh_box(self, Vector3(0, 0.22, 0.42), Vector3(0.06, 0.4, 0.06), orange)
	add_to_group("npcs")


func _physics_process(delta: float) -> void:
	_talk_cd -= delta
	if kind == "karen":
		_karen(delta)
	else:
		_cat(delta)


func _karen(_delta: float) -> void:
	var to_home := home - global_position
	to_home.y = 0.0
	apply_central_force(to_home.limit_length(1.5) * mass * 6.0 - _flat_vel() * mass * 2.0)
	if _talk_cd <= 0.0 and game.is_playing():
		for m in get_tree().get_nodes_in_group("movers"):
			if m.global_position.distance_to(global_position) < 2.6:
				game.say(self, KAREN_LINES.pick_random(), Art.hex("#FFB3E1"))
				_talk_cd = 6.0
				break


func _cat(delta: float) -> void:
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = randf_range(1.5, 3.5)
		_target = Vector3(randf_range(area_min.x, area_max.x), global_position.y, randf_range(area_min.z, area_max.z))
	var to := _target - global_position
	to.y = 0.0
	var desired := to.limit_length(1.0) * 2.2
	apply_central_force((desired - _flat_vel()) * mass * 8.0)
	if to.length() > 0.2:
		# face where we're going (-Z is the cat's nose)
		basis = Basis.looking_at(to.normalized(), Vector3.UP)
	if _talk_cd <= 0.0 and game.is_playing():
		_talk_cd = randf_range(7.0, 14.0)
		game.say(self, ["Meow.", "MRAOW.", "*judges you*", "*sits exactly where you need to step*"].pick_random(), Art.hex("#FFD7A8"))
		game.sfx.play("meow", -10.0, randf_range(0.9, 1.2))
	if global_position.y < -6.0:
		global_position = home
		linear_velocity = Vector3.ZERO


func _flat_vel() -> Vector3:
	return Vector3(linear_velocity.x, 0.0, linear_velocity.z)
