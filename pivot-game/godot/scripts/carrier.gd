## Something that goes round by the shared clock and takes whoever's in it along: the lift's cabins, the
## rides of an amusement park. world.gd keeps a list of them (`carriers`); player.gd asks each whether
## it's got you, and how it moved in the last step.
extends Node3D

const Art = preload("res://scripts/art.gd")

var world: Node = null
var cars: Array = []              # [the body, the room in it (AABB), how it moved in the last step(, how far from its origin that room reaches, squared)]
var reach := AABB()               # nobody who isn't in here can be in one of them


func carry(p: Vector3) -> Variant:
	if not reach.has_point(p):
		return null
	for c in cars:
		var b: Node3D = c[0]
		if b != null and b.position.distance_squared_to(p) < (float(c[3]) if c.size() > 3 else 60.0) and (c[1] as AABB).has_point(b.transform.affine_inverse() * p):
			return c[2]
	return null


## Moves car `i` to `xf` and remembers by how much.
func shift(i: int, xf: Transform3D, jump := false) -> void:
	var c: Array = cars[i]
	var b: Node3D = c[0]
	c[2] = Transform3D.IDENTITY if jump else xf * b.transform.affine_inverse()
	if jump:
		Art.put_down(b, xf)
	else:
		b.transform = xf


## Boxes ([where, how big] each) for the body of something that moves.
static func body_of(name_: String, boxes: Array) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.name = name_
	b.sync_to_physics = false
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_meta("fixed", true)
	b.set_meta("keep", true)
	for e in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = e[1]
		cs.shape = sh
		cs.transform = e[0]
		b.add_child(cs)
	return b
