## Draws the sea's chart (assets/textures/coast.res) from the islands' outlines (islands.gd lands,
## beaches, lagoons). Run it after moving or adding any land, from the godot folder:
##   godot --headless ../tools/coast_bake.tscn
extends Node

const Islands = preload("res://scripts/islands.gd")
const Sea = preload("res://scripts/sea.gd")


func _ready() -> void:
	var c: Array = Sea.chart(Islands.lands(), Islands.beaches(), Islands.lagoons())
	ResourceSaver.save(c[0], Sea.COAST, ResourceSaver.FLAG_COMPRESS)
	print("BAKED coast ", c[0].get_size(), " ", c[1])
	get_tree().quit()
