## Folds every small model (assets/models/*.glb) into one mesh with its shadow and its box, once and for
## all (scripts/prop_book.gd). Run it after a model has been changed or added:
##   cd pivot-game/godot; godot --headless --script ../tools/prop_bake.gd
extends SceneTree

const Art = preload("res://scripts/art.gd")
const Skins = preload("res://scripts/skins.gd")
const Book = preload("res://scripts/prop_book.gd")
const NOT := ["mover", "client", "karen"]     # (people)


func _init() -> void:
	var t := Time.get_ticks_msec()
	Art.unbaked = true
	var b := Book.new()
	var tris := 0
	for f in DirAccess.get_files_at("res://assets/models"):
		if f.get_extension() != "glb" or f.get_basename() in NOT:
			continue
		var n := f.get_basename()
		var node := Art.folded(n)
		var mesh: ArrayMesh = (node.get_node("Merged") as MeshInstance3D).mesh
		var how := PackedStringArray()
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s)
			how.append("thin" if m == Skins.town(true) else "town" if m == Skins.town(false) else "")
			if how[s] != "":
				mesh.surface_set_material(s, null)
			tris += mesh.surface_get_array_index_len(s) / 3
		b.names.append(n)
		b.meshes.append(mesh)
		b.looks.append(how)
		b.shadows.append((node.get_node("Shadow") as MeshInstance3D).mesh)
		b.boxes.append(Art.model_box(n))
		b.roots.append(node.transform)
		b.cols.append(PackedColorArray(node.get_meta("cols")))
		node.free()
	for sh in b.shadows:
		for s in sh.get_surface_count():
			sh.surface_set_material(s, null)
	var err := ResourceSaver.save(b, "res://assets/props.res", ResourceSaver.FLAG_COMPRESS)
	print("BAKED %d props, %d triangles, %.1f MB, err %d, %d ms" % [b.names.size(), tris, FileAccess.get_file_as_bytes("res://assets/props.res").size() / 1048576.0, err, Time.get_ticks_msec() - t])
	quit()
