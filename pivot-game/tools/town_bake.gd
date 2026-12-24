## godot --headless --path ../godot --script ../tools/town_bake.gd   (after town_layers.py)
## Compresses the layers in tools/tex_raw/ and stacks them into the two arrays the town's
## surfaces are drawn from: assets/textures/town_skins.res and town_reliefs.res (not in git:
## they're made of the jpgs next to them, and skins.gd makes do with those if it has to).
extends SceneTree

const Skins = preload("res://scripts/skins.gd")
const N := 2048


func _init() -> void:
	var raw := ProjectSettings.globalize_path("res://").path_join("../tools/tex_raw")
	for kind in ["skin", "relief"]:
		var out := "res://assets/textures/town_%ss.res" % kind
		var layers: Array[Image] = []
		for name in Skins.LAYERS:
			var src := raw.path_join("%s_%s.raw" % [name, kind])
			var done := raw.path_join("%s_%s.bc7" % [name, kind])
			var size := Vector2i(N, N)
			var bytes := FileAccess.get_file_as_bytes(src)
			if bytes.is_empty():
				printerr("no layer ", src)
				quit(1)
				return
			var im: Image
			if FileAccess.file_exists(done) and FileAccess.get_modified_time(done) >= FileAccess.get_modified_time(src):
				im = Image.create_from_data(size.x, size.y, true, Image.FORMAT_BPTC_RGBA, FileAccess.get_file_as_bytes(done))
			else:
				var t := Time.get_ticks_msec()
				im = Image.create_from_data(size.x, size.y, true, Image.FORMAT_RGB8, bytes)
				im.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB if kind == "skin" else Image.COMPRESS_SOURCE_GENERIC)
				var f := FileAccess.open(done, FileAccess.WRITE)
				f.store_buffer(im.get_data())
				f.close()
				print("squeezed %s %s in %d ms" % [name, kind, Time.get_ticks_msec() - t])
			layers.append(im)
		# (the pictures, not a Texture2DArray: without a screen there's no card that would keep one)
		var pack := Resource.new()
		pack.set_meta("layers", layers)
		var err := ResourceSaver.save(pack, out)
		print("STACK %s: %d layers, %s" % [out, layers.size(), error_string(err)])
	quit()
