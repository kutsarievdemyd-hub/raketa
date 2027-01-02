## Everything that grows outside the towns (tools/make_leaves.py, make_plants.py, then plant_bake.gd): two
## meshes of each kind, the sheet their leaves are cut from, and small pictures of every tree for far away.
extends Resource

@export var meshes := {}           # kind -> [the full one, the simple one]
@export var shades := {}           # kind -> what it throws its shadow with: solid pieces, no pictures of leaves
@export var info := {}             # kind -> {h, r, stem (its trunk's radius), trunk, far: [row, middle, half its size]}
@export var sheet: Image
@export var far: Image             # sixteen pictures to a row, ten to a tree
@export var far_way: Image         # which way what's in them faces (right, up), and how deep inside it is
