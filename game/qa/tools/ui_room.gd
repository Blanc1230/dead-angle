extends Node
## Proves that the small preview room answers to the camera and image options: mean brightness and mean
## difference against the default picture for a few settings. tools/gd tool -w res://qa/tools/ui_room.gd
func run() -> void:
	Settings.set_value(&"access/reduced_motion", true); Settings.set_value(&"camera/exposure_adapt", 0.0); Settings.set_value(&"camera/grain", 0.0); var room: Control = (load("res://ui/widgets/ui_test_room.gd") as GDScript).new(); room.size = Vector2(640, 800); add_child(room); var base := await _grab(room); print("ROOM default mean %.3f" % _mean(base))
	for t: Array in [["graphics/brightness", 1.5], ["graphics/brightness", 0.6], ["graphics/gamma", 1.4], ["camera/fov", 60.0], ["camera/fov", 115.0], ["camera/vignette", 1.0], ["camera/grain", 1.0], ["camera/chromatic", 1.0], ["camera/distortion", 1.0], ["camera/dof", 1.0]]:
		var was: Variant = Settings.get_value(StringName(t[0])); Settings.set_value(StringName(t[0]), t[1]); var i := await _grab(room); print("ROOM %s = %s mean %.3f difference %.4f" % [t[0], t[1], _mean(i), _diff(base, i)]); Settings.set_value(StringName(t[0]), was)
	var again := await _grab(room); print("ROOM back to default difference %.4f" % _diff(base, again))
func _grab(room: Control) -> Image:
	for i in 24: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := (room.get(&"_view") as SubViewport).get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(160, 200, Image.INTERPOLATE_NEAREST); return im
func _mean(a: Image) -> float:
	var s := 0.0; var d := a.get_data()
	for v in d: s += v
	return s / d.size() / 255.0
func _diff(a: Image, b: Image) -> float:
	var s := 0.0; var p := a.get_data(); var q := b.get_data()
	for i in p.size(): s += absf(p[i] - q[i])
	return s / p.size() / 255.0
