## The town's surfaces as a file of their own (Net.SURFACES), for the export "Windows (surfaces apart)".
##   OUT=/path/FragileMovers_Textures_1.pck godot --headless --script ../tools/surfaces_pack.gd
extends SceneTree


func _init() -> void:
	var p := PCKPacker.new()
	var err := p.pck_start(OS.get_environment("OUT"))
	for f in ["town_skins.res", "town_reliefs.res"]:
		err = maxi(err, p.add_file("res://assets/textures/" + f, "res://assets/textures/" + f))
	err = maxi(err, p.flush())
	print("PACKED %s err %d" % [OS.get_environment("OUT"), err])
	quit()
