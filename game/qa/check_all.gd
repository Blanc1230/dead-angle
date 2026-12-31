extends SceneTree
## Loads every script, shader, scene and resource. Usage: tools/gd check [-- -- --only=player,ai]
func _initialize() -> void:
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.get_slice("=", 1).split(",")
	var bad := 0; var n := 0
	for f in _walk("res://"):
		if not only.is_empty() and not Array(only).any(func(o: String) -> bool: return f.begins_with("res://" + o)): continue
		if f.get_extension() not in ["gd", "tscn", "scn", "tres", "gdshader"]: continue
		n += 1; var r: Resource = ResourceLoader.load(f)
		if r == null or (r is GDScript and not (r as GDScript).can_instantiate() and not (r as GDScript).is_abstract()): bad += 1; print("BROKEN ", f)
	print("CHECK files=%d broken=%d" % [n, bad]); quit(1 if bad else 0)
func _walk(d: String) -> PackedStringArray:
	var out := PackedStringArray()
	for s in DirAccess.get_directories_at(d):
		if not s.begins_with("."): out.append_array(_walk(d.path_join(s)))
	for f in DirAccess.get_files_at(d): out.append(d.path_join(f))
	return out
