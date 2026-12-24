## All the small things of the game (assets/models), each folded into one mesh beforehand by
## tools/prop_bake.gd. Folding one while the game runs means fetching its meshes back from the graphics
## card, which has to stop for that. Art.folded and Art.model_box take them from here.
extends Resource

@export var names: PackedStringArray
@export var meshes: Array[ArrayMesh]
@export var looks: Array[PackedStringArray]      # what each surface is drawn with: "town", "thin", or "" (a material of its own)
@export var shadows: Array[ArrayMesh]
@export var boxes: Array[AABB]
@export var roots: Array[Transform3D]
@export var cols: Array[PackedColorArray]        # the colours it's made of (what flies off it when it breaks)
@export var fars: Array                          # it from afar: [corners, normals, colours, looks, triangles, those for further off still]
@export var shades: Array                        # what it casts in its block's one shadow: [corners, triangles]
@export var lods: Dictionary                     # name -> its surfaces' simpler versions, for what's dyed (art.gd)
