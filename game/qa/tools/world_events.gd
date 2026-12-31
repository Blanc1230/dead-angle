extends Node
## Lightning flash picture and a real test of every wall switch: average brightness of the room with lights on and off.
func run() -> void:
	var m := (load("res://maps/residence/residence.scn") as PackedScene).instantiate() as MapRoot; add_child(m); var vp: SubViewport = preload("res://qa/tools/world_stage.gd").open(self); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.fov = 90.0; var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/events/"); DirAccess.make_dir_recursive_absolute(out)
	await WorldStage.frames(get_tree(), 200)
	var lum := func() -> float:
		var img := vp.get_texture().get_image(); img.resize(32, 18, Image.INTERPOLATE_BILINEAR); var s := 0.0
		for y in 18: for x in 32: s += img.get_pixel(x, y).srgb_to_linear().get_luminance()
		return s / 576.0
	var seen := {}
	for s in m.get_node("Interactive").get_children():
		if not s is LightSwitch or seen.has(s.room.room_id): continue
		seen[s.room.room_id] = true; var r: RoomVolume = s.room; c.global_position = s.global_position + s.global_basis.z * 0.5 + Vector3.UP * 0.5; c.look_at(r.global_position + Vector3(0, -0.4, 0)); s.set_on(true); await WorldStage.frames(get_tree(), 40)
		var on: float = lum.call(); s.set_on(false); await WorldStage.frames(get_tree(), 40)
		var off: float = lum.call(); print("INFO switch %-9s lights %d  on %.4f  off %.4f  room.lights_on %s %s" % [r.room_id, s.lights.size(), on, off, r.lights_on, "" if on > off * 1.25 else "WEAK"])
	var k := m.camera_mark("overlook"); c.global_transform = k.global_transform; c.fov = 64.0; await WorldStage.frames(get_tree(), 30)
	var l := m.get_node("Lightning") as MapLightning; l.flash(1.0, Vector3(0.3, 0.2, 1.0)); for i in 60: await get_tree().process_frame; if l.light_energy > l.peak * 0.45: break
	vp.get_texture().get_image().save_jpg(out + "lightning.jpg", 0.92); print("INFO lightning energy %.2f" % l.light_energy)
