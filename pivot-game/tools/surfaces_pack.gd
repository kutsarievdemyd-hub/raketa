## The town's surfaces as a file of their own (Net.SURFACES), for the export "Windows (surfaces apart)". In three steps:
##   OUT=/tmp/surfaces STEP=save godot --headless --script ../tools/surfaces_pack.gd         (compressed copies)
##   BLOCK=4096 godot --headless --path <see repack.gd> --script repack.gd -- /tmp/surfaces/town_skins.res /tmp/surfaces/town_reliefs.res
##   OUT=/tmp/surfaces STEP=pack TO=/path/FragileMovers_Textures_2.pck godot --headless --script ../tools/surfaces_pack.gd
## (Without the second step they are a third bigger. Whoever has the old file has to load the new one: so only when the
## surfaces have changed, and then with a new number.)
extends SceneTree

const FILES := ["town_skins.res", "town_reliefs.res"]


func _init() -> void:
	var dir := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(dir)
	if OS.get_environment("STEP") == "save":
		for f: String in FILES:
			var err := ResourceSaver.save(load("res://assets/textures/" + f), dir.path_join(f), ResourceSaver.FLAG_COMPRESS)
			print("SAVED %s err %d" % [f, err])
	else:
		var p := PCKPacker.new()
		var err := p.pck_start(OS.get_environment("TO"))
		for f: String in FILES:
			err = maxi(err, p.add_file("res://assets/textures/" + f, dir.path_join(f)))
		err = maxi(err, p.flush())
		print("PACKED %s err %d" % [OS.get_environment("TO"), err])
	quit()
