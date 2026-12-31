extends Node
## The pictures of weapons and arms are finished ASTC, which the graphics cards of PCs cannot read, and an export does not convert them.
## This writes them again as BPTC under the same names. Only for the copy of the project that is exported for Windows, never here:
##   tools/gd tool -t 900 res://qa/tools/weapons_pc.gd --yes        without --yes it only says what is still ASTC (exit code 1 when there is any)
func run() -> void:
	var bad := 0; var done := 0; var seen := 0
	for p in _files("res://"):
		var t := load(p) as Texture2D
		if t == null: continue
		var i := t.get_image(); seen += 1
		if i == null or i.is_empty(): print("FAIL  no picture in ", p); bad += 1; continue
		if not i.get_format() in [Image.FORMAT_ASTC_4x4, Image.FORMAT_ASTC_4x4_HDR, Image.FORMAT_ASTC_8x8, Image.FORMAT_ASTC_8x8_HDR]: continue
		if not QA.args.has("yes"): print("FAIL  still ASTC: ", p, " ", i.get_size()); bad += 1; continue
		var n := p.get_file(); var normal := n.contains("_normal"); var size := i.get_size(); var e := i.decompress(); i.clear_mipmaps(); i.convert(Image.FORMAT_RGB8); i.generate_mipmaps(normal)
		if e == OK: e = i.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_NORMAL if normal else (Image.COMPRESS_SOURCE_SRGB if n.contains("_albedo") else Image.COMPRESS_SOURCE_GENERIC))
		if e == OK: e = ResourceSaver.save(ImageTexture.create_from_image(i), p)
		print("PASS  " if e == OK else "FAIL  ", p, " ", size, " now ", i.get_format(), " ", error_string(e)); bad += int(e != OK); done += int(e == OK)
	print("RESULT failures=%d, %d pictures read, %d written again" % [bad, seen, done])

func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir): if f.ends_with(".res"): out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir): if not d.begins_with("."): out.append_array(_files(dir.path_join(d)))
	return out
