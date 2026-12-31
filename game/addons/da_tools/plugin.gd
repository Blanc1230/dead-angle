@tool
extends EditorPlugin
## tools/gd editor -- -- --bake=res://maps/x/x.scn
## Runs exactly what the "Bake Lightmaps" button runs, then saves the scene and quits.
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bake="): _run.call_deferred(a.get_slice("=", 1))
func _run(path: String) -> void:
	var t := get_tree()
	while EditorInterface.get_resource_filesystem().is_scanning(): await t.process_frame
	for i in 20: await t.process_frame
	EditorInterface.open_scene_from_path(path)
	for i in 10: await t.process_frame
	var root := EditorInterface.get_edited_scene_root()
	if root == null: _done("no scene", 1); return
	var found := root.find_children("*", "LightmapGI", true, false)
	if found.is_empty(): _done("no LightmapGI node", 1); return
	var lm := found[0] as LightmapGI
	var out := path.get_basename() + ".lmbake"
	if lm.light_data == null or not lm.light_data.resource_path.begins_with("res://"):
		ResourceSaver.save(LightmapGIData.new(), out); lm.light_data = load(out)
	var exr := ProjectSettings.globalize_path(path.get_basename() + ".exr")
	var before := FileAccess.get_modified_time(exr) if FileAccess.file_exists(exr) else 0
	EditorInterface.edit_node(lm); await t.process_frame
	var plugins := t.root.find_children("*", "LightmapGIEditorPlugin", true, false)
	if plugins.is_empty(): _done("lightmap plugin not found", 1); return
	var t0 := Time.get_ticks_msec(); plugins[0].call(&"_bake")
	await t.process_frame
	var users := lm.light_data.get_user_count() if lm.light_data else 0
	var fresh := FileAccess.file_exists(exr) and FileAccess.get_modified_time(exr) >= before and users > 0
	EditorInterface.save_scene()
	_done("users=%d seconds=%.1f exr=%s" % [users, (Time.get_ticks_msec() - t0) / 1000.0, fresh], 0 if fresh else 1)
func _done(msg: String, code: int) -> void:
	print("BAKE ", "OK " if code == 0 else "FAILED ", msg); get_tree().quit(code)
