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


func way_out() -> Vector3:
	return body.global_transform * aisle
