## Everything the game has about one of the big things that stay put (made by tools/arch_bake.gd out
## of what tools/make_airport.py and the like modelled): all of it in one mesh, its shadow, and the
## parts it comes apart into. arch.gd puts them up.
extends Resource

@export var kind := ""
## The lot in one mesh; what each of its surfaces is: "town", "thin", "lights", "clear" or "dark".
@export var whole: ArrayMesh
@export var sorts: PackedStringArray
@export var shadow: ArrayMesh
## [{"name", "at", "mesh", "sorts", "box", "boxes": [[place, size], ...], "walk": corners of triangles,
## "made", "fixed", "on": [names], "spec", "turns"}, ...]
@export var parts: Array = []
@export var lights: Array = []
@export var spots: Dictionary = {}

var index := {}          # name -> number of the part
var ready := false       # (its surfaces have their materials)
