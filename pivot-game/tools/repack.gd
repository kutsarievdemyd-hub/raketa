## Before a release: packs the baked models (.res) anew. The engine saves them in blocks of 4 kB, which hardly get any
## smaller that way; in blocks of 4 MB they're a third smaller, and load a quarter quicker. Works on a copy of the project
## (the ones in the repository stay as they were baked):
##   BLOCK=4096 godot --headless --path <dir with a project.godot that sets compression/formats/zstd/compression_level=21> \
##     --script repack.gd -- <dir or file> ...
extends SceneTree


func _init() -> void:
	var n := 0
	var now := 0
	var was := 0
	for a in OS.get_cmdline_user_args():
		for p in _all(a):
			var d := repack(FileAccess.get_file_as_bytes(p), maxi(64, OS.get_environment("BLOCK").to_int()) * 1024)
			if d.is_empty():
				continue
			was += FileAccess.get_size(p)
			now += d.size()
			n += 1
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(d)
			f.close()
	print("REPACKED %d files, %.1f MB -> %.1f MB" % [n, was / 1e6, now / 1e6])
	quit()


func _all(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	if dir.get_extension() in ["res", "scn"]:
		return [dir]
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["res", "scn"] and not f.begins_with("town_"):
			out.append(dir.path_join(f))
	for f in DirAccess.get_directories_at(dir):
		out.append_array(_all(dir.path_join(f)))
	return out


## The same file in blocks of `size` instead of 4 kB: smaller, and quicker to read. (The size of a block is written in
## the file, and the engine goes by that.)
static func repack(b: PackedByteArray, size: int) -> PackedByteArray:
	if b.size() < 16 or b.slice(0, 4).get_string_from_ascii() != "RSCC":
		return PackedByteArray()
	var mode := b.decode_u32(4)
	var block := b.decode_u32(8)
	var total := b.decode_u32(12)
	if block >= size:
		return PackedByteArray()
	var blocks := (total / block) + 1
	var at := 16 + blocks * 4
	var all := PackedByteArray()
	for i in blocks:
		var c := b.decode_u32(16 + i * 4)
		var want := block if i < blocks - 1 else total % block
		if want > 0:
			all.append_array(b.slice(at, at + c).decompress(want, mode))
		at += c
	if all.size() != total:
		push_error("size %d, not %d" % [all.size(), total])
		return PackedByteArray()
	var n := (total / size) + 1
	var out := PackedByteArray()
	out.append_array("RSCC".to_ascii_buffer())
	out.resize(16 + n * 4)
	out.encode_u32(4, mode)
	out.encode_u32(8, size)
	out.encode_u32(12, total)
	for i in n:
		var part := all.slice(i * size, mini(total, (i + 1) * size))
		var z := part.compress(mode)
		out.encode_u32(16 + i * 4, z.size())
		out.append_array(z)
	out.append_array(b.slice(at))
	return out
