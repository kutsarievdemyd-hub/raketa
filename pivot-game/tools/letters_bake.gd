## Draws the sheet of letters the signs are written with (scripts/ui.gd label_font, scripts/letters.gd), so that
## the game needn't: every letter as a distance field, a few seconds' work. After make_signfont.py:
##   cd pivot-game/godot; godot --headless --script ../tools/letters_bake.gd
extends SceneTree

const SIZE := 64
const RANGE := 32        # (room for the thick outlines)

func _init() -> void:
	var f := FontFile.new()
	f.data = FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://../tools/arch_raw/Fredoka-Signs.ttf"))
	f.multichannel_signed_distance_field = true
	f.msdf_pixel_range = RANGE
	f.msdf_size = SIZE
	f.generate_mipmaps = true
	f.allow_system_fallback = false
	var t := Time.get_ticks_msec()
	f.render_range(0, Vector2i(SIZE, 0), 32, 126)
	for c in "–—‘’“”„•…€™°×½¼·¡¿£©®éèêëáàâäåíìîïóòôöøúùûüñçæœßÉÈÁÀÄÅÖØÜÑÇ":
		f.render_range(0, Vector2i(SIZE, 0), c.unicode_at(0), c.unicode_at(0))
	var n := f.get_texture_count(0, Vector2i(SIZE, 0))
	var err := ResourceSaver.save(f, "res://assets/fonts/signs.res", ResourceSaver.FLAG_COMPRESS)
	print("BAKED %d letters, %d sheets of %s, %d ms, %d kB, err %d" % [f.get_glyph_list(0, Vector2i(SIZE, 0)).size(), n, f.get_texture_image(0, Vector2i(SIZE, 0), 0).get_size(),
		Time.get_ticks_msec() - t, FileAccess.get_file_as_bytes("res://assets/fonts/signs.res").size() / 1024, err])
	f.get_texture_image(0, Vector2i(SIZE, 0), 0).save_png(OS.get_environment("SHEET") if OS.has_environment("SHEET") else "user://sheet.png")
	quit()
