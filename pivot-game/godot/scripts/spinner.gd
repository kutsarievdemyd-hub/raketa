## Something that turns all day long: a radar, a windmill, a sign.
extends MeshInstance3D

var axis := Vector3.UP
var rate := 0.1          # turns a second


func _process(delta: float) -> void:
	rotate_object_local(axis, rate * TAU * delta)
