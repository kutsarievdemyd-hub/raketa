## A seat on one of the island trains (rail_traffic.gd): a passenger's, or the driver's, from where the train
## goes where you want it to (forwards or backwards, there isn't much else). Until somebody sits in it, it's not
## in the tree at all: there are a few hundred of them, and they move all day.
extends "res://scripts/ride_seat.gd"

var train = null                 # (rail_traffic.gd's Train)
var car := 0                     # which of the carriers' bodies it's in
var way := 1.0                   # the driver's: +1 if this end looks out to the island, -1 back to town
var aisle := Vector3.ZERO        # where one stands who gets up (in the car)
var gates: Array = []            # and from where else one can get in (the cab's own doors, in the car)
var horn_sound := "airhorn"
var horn_pitch := 1.0


func _init() -> void:
	ride = "train"
	hull_c = Vector3(0.0, 1.0, 0.0)          # (seen from behind: over the roof)
	hull_e = Vector3(1.4, 1.4, 7.0)
	chase_back = 12.0
	chase_high = 2.1
	seat_spots = [Vector3(0.0, EYES * 0.94, 0.0), Vector3(0.0, EYES * 0.94, 0.0)]
	rider_scale = 0.94


func driving() -> void:
	place = 0
	seats = [0, -1]


func vacant() -> bool:
	return int(seats[place]) == 0


## How far `p` (in the car) is from where one gets into it.
func gap(p: Vector3) -> float:
	var d := p.distance_squared_to(transform.origin + Vector3(0, 0.2, 0))
	for g: Vector3 in gates:
		d = minf(d, g.distance_squared_to(p))
	return d


func taken(on: bool) -> void:
	if on and get_parent() == null:
		body.add_child(self)
	elif not on and get_parent() != null:
		get_parent().remove_child(self)


## Out of the cab: through its own door, if there's something to step out on to and it's going slowly enough. Otherwise
## one gets up, and stands in the train.
func way_out() -> Vector3:
	if place == 0 and train != null and absf(train.v) < 3.0:
		var at := _outside()
		if at != Vector3.INF:
			return at
	return body.global_transform * aisle


func _outside() -> Vector3:
	var space := body.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.45
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1 | 2 | 4
	var skip: Array[RID] = []
	for i in train.n:
		skip.append((park.cars[train.first + i][0] as PhysicsBody3D).get_rid())
	q.exclude = skip
	var best := Vector3.INF
	var least := INF
	for g: Vector3 in gates:
		for dz: float in [0.0, 1.0, -1.0, 2.0, -2.0]:
			var p: Vector3 = body.global_transform * Vector3(signf(g.x) * 2.25, 1.9, g.z + dz)
			var rq := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 7.5, 0), 1)
			rq.exclude = skip
			var hit := space.intersect_ray(rq)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.75 or float(hit["position"].y) < -1.0 or hit["collider"] is RigidBody3D:
				continue
			var feet: Vector3 = hit["position"]
			var drop := p.y - feet.y + absf(dz) * 0.1
			if drop >= least:
				continue
			q.transform = Transform3D(Basis(), feet + Vector3(0, 0.14 + cap.height * 0.5, 0))
			if space.intersect_shape(q, 1).is_empty():
				best = feet + Vector3(0, 0.08, 0)
				least = drop
	return best
