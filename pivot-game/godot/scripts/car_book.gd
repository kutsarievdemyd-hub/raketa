## Everything the game has about one kind of car (made by tools/car_bake.gd): the meshes of the
## whole car, the corners of every part it comes apart into, and what's where on it.
extends Resource

@export var kind := ""
## The whole car in one mesh, but for its wheels, its steering wheel and (nobody sees it) the engine:
## a surface of everything solid and one of its glass.
@export var body: ArrayMesh
@export var stand: ArrayMesh      # the four wheels and the steering wheel, for one that's parked
@export var shadow: ArrayMesh
@export var far: ArrayMesh        # the lot, plain, for a long way off
@export var paint := Color.WHITE  # what it was painted in the workshop
@export var paint2 := Color.WHITE
## [name, number of the part it hangs on or -1, its place there, corners of the solid bits or null, of the glass or null]
@export var parts: Array = []
@export var notes: Dictionary = {}

## For the game: name -> number of the part, and their meshes [solid, glass] (made at once when it's loaded).
var index := {}
var meshes: Array = []


## How far back from the middle of the car a wheel sits.
func axle(wheel: String) -> float:
	return (parts[index[wheel]][2] as Transform3D).origin.z
