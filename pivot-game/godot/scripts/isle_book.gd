## Everything about a piece of land that's worked out beforehand (tools/make_isles.py, then
## tools/isle_bake.gd): its heights, what covers it, its meshes, roads and plants. isle.gd puts it
## into the world.
extends Resource

@export var kind := ""
@export var x0 := 0.0                         # the grid's first corner (metres)
@export var z0 := 0.0
@export var nx := 0                           # how many heights across (x) and down (z)
@export var nz := 0
@export var step := 2.0
@export var heights := PackedFloat32Array()
@export var lie: Image                        # which way the ground faces (x, z), hollows, how dry it is
@export var sorts_a: Image                    # how much of each sort of ground: the first four …
@export var sorts_b: Image                    # … and the other four
@export var chunks: Array = []                # [mesh, its middle]
@export var fars: Array = []                  # several of them in one, for further off: [mesh, its middle, which ones]
@export var roads: Array = []                 # [mesh, its middle, 0 tarmac / 1 dirt, half its width]
@export var road_faces := PackedVector3Array()       # what the wheels run on
@export var lines: Array = []                 # {name, sort, wide, closed, line}
@export var spans: Array = []                 # {road, from, to}: where a road needs a bridge (places along its line)
@export var spots := {}                       # name -> Vector3
@export var rows: PackedFloat32Array           # every plant, as a MultiMesh wants it (16 numbers each)
@export var groves: Array = []                # what's where in those rows (isle_kit.py write_plants)
@export var things := {}
@export var parcels: Image                    # the number of the field every spot belongs to (things["fields"]; 0: none)


## How high the ground is there (the sea floor outside).
func height(x: float, z: float) -> float:
	var u := (x - x0) / step
	var v := (z - z0) / step
	if u < 0.0 or v < 0.0 or u > nx - 1.001 or v > nz - 1.001:
		return -9.0
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * nx + i
	# (the same two triangles as the mesh and the physics have)
	var b := heights[k + 1]
	var c := heights[k + nx]
	if u + v < 1.0:
		var a := heights[k]
		return a + (b - a) * u + (c - a) * v
	var d := heights[k + nx + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


func has(x: float, z: float) -> bool:
	return x > x0 and z > z0 and x < x0 + (nx - 1) * step and z < z0 + (nz - 1) * step
