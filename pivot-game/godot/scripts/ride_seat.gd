## A seat on something that goes round by the clock (park.gd): a cart of the coaster, a chair of the
## swings, a piano on the carousel. To whoever sits in it it's a vehicle like any other - a passenger's
## seat in one nobody drives -, so the player, the camera and the display need to know next to nothing
## about rides.
extends Node3D

const Art = preload("res://scripts/art.gd")

const kind := "ride"
const EYES := 0.76                       # over the seat

var ride := ""                           # which one it belongs to
var number := 0                          # which of all the park's seats this is
var park: Node = null
var body: Node3D = null                  # what it's on
var seats: Array = [-1, 0]               # (the first one's never free: there's no driver)
var seat_spots: Array = [Vector3.ZERO, Vector3(0.0, EYES, 0.0)]
var place := 1                           # which of its two seats is the one to sit in (0: somebody drives here)
var out := Vector3(0.0, 0.0, -1.2)       # where one stands who gets out while it's standing (from the seat)
var open := true                         # may one get in now?
var speed := 0.0                         # how fast it's going (the view shakes and widens)
var vel := Vector3.ZERO                  # and which way
var extra := ""
# (what else is asked of a vehicle)
var chase_cam := false
var flipped := false
var burnt := false
var rider_scale := 1.0
var frame_delta := Transform3D.IDENTITY
var hull_c := Vector3.ZERO
var hull_e := Vector3(0.5, 0.5, 0.5)
var chase_back := 5.0
var chase_high := 0.6
var throttle := 0.0
var gas := false
var t_tank := 0.0
var boosting := false
var steer_input := 0.0
var handbrake := false
var _ray_exclude: Array = []


func seat_of(id: int) -> int:
	return place if int(seats[place]) == id else -1


func driver() -> int:
	return maxi(int(seats[0]), 0)


func vacant() -> bool:
	return int(seats[1]) == 0 and open


## (as the last step of the physics left it)
func seat_transform(_i: int) -> Transform3D:
	return body.global_transform * transform * Transform3D(Basis(), seat_spots[1])


## As it's on the screen this frame.
func rider_frame() -> Transform3D:
	return Art.shown(body) * transform


func grips() -> Array:
	return []


func is_upright() -> bool:
	return true


func can_exit() -> bool:
	return true


func door_position(_i: int) -> Vector3:
	return body.global_transform * transform.origin


## Where one gets out: beside it if it's standing still, else wherever it is just now.
func way_out() -> Vector3:
	if open:
		return body.global_transform * transform * out
	return body.global_transform * (transform.origin + transform.basis.y * 0.35)


func local_cargo_point(_p: Vector3) -> bool:
	return false


func carries(_p: Vector3) -> bool:
	return false


func hud_info() -> Dictionary:
	return park.dial(self)
