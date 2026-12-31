extends Node
## Lightmapped furniture that has left a map since its last bake is still named in <id>.lmbake, and the engine complains about every name
## it cannot find. This takes the names out; the light itself stays as it is. Run it after assembling:
## tools/gd tool -w res://maps/_build/forget_light.gd --map=residence [--as=name]
## It needs a window: without one the renderer hands out empty light probes and saving would wipe the light of everything that moves.
func run() -> void:
	var id := _arg("map", "residence"); var file := "res://maps/%s/%s.lmbake" % [id, _arg("as", id)]; var m := (load(file.get_basename() + ".scn") as PackedScene).instantiate(); var lamp := m.get_node("Lightmap")
	var d := load(file) as LightmapGIData; var probes: Dictionary = d.get(&"probe_data"); var users: Array = d.get(&"user_data"); var keep := []; var gone := PackedStringArray()
	for i in range(0, users.size(), 4):
		if m.has_node(String(users[i]).trim_prefix("../")): keep.append_array(users.slice(i, i + 4))
		else: gone.append(users[i])
	m.free(); print("LIGHT %s: %d pieces, %d light probes, gone: %s" % [file, users.size() / 4, (probes.points as PackedVector3Array).size(), gone if gone else "none"])
	if (probes.points as PackedVector3Array).is_empty(): print("LIGHT FAIL no light probes, nothing saved"); set_meta(&"exit_code", 1); return
	if gone.is_empty(): return
	d.set(&"user_data", keep); var err := ResourceSaver.save(d, file); var n := ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE) as LightmapGIData; var same: bool = n.get(&"user_data") == keep and n.lightmap_textures.size() == d.lightmap_textures.size()
	for k: String in probes: same = same and (n.get(&"probe_data") as Dictionary)[k] == probes[k]
	print("LIGHT saved %s, everything else unchanged: %s" % [error_string(err), same]); set_meta(&"exit_code", 0 if err == OK and same else 1)
static func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d
