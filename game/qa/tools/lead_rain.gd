extends Node
## Rain on one or more presets: tools/gd tool -w -t 58 res://qa/tools/lead_rain.gd --out=/abs/dir --presets=high,medium
var told: Array[String] = []
func run() -> void:
	var out := "/tmp"; var list := "low,medium,high,ultra"; var t0 := Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--presets="): list = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out); var main := (load("res://main.tscn") as PackedScene).instantiate(); main.set_script(null); add_child(main); Game.world = main.get_node("World"); get_window().always_on_top = true
	var c := MissionConfig.new(); c.map_id = &"residence"; c.mode = &"clearance"; c.difficulty = Game.difficulty(&"regular"); c.primary = &"halden6"; c.rng_seed = 5; Game.start_mission(c)
	while Game.state != Game.State.PLAYING: await get_tree().process_frame
	var map := Game.map as MapRoot; told.append("playing after %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for e: Node3D in Game.world.find_children("*", "Enemy", true, false): e.set_physics_process(false); e.set_process(false); e.visible = false
	var rain := map.find_children("*", "RainSystem", true, false)[0] as RainSystem; var cam := Camera3D.new(); cam.fov = 75; add_child(cam)
	var k: Marker3D = map.find_children("Start", "Marker3D", true, false)[0]; cam.global_transform = k.global_transform; cam.global_position += Vector3.UP * 1.66; cam.make_current(); (Game.player as Node3D).visible = false
	for p: String in list.split(","):
		Settings.set_value(&"graphics/preset", p); await get_tree().create_timer(1.2).timeout; var wet := await _shot(out.path_join("rain_%s_a.jpg" % p)); rain.visible = false; await get_tree().create_timer(0.7).timeout; var dry := await _shot(""); rain.visible = true; var lit := 0; var n := 0
		for y in range(0, wet.get_height(), 4): for x in range(0, wet.get_width(), 4): n += 1; lit += int(wet.get_pixel(x, y).get_luminance() - dry.get_pixel(x, y).get_luminance() > 0.03)
		told.append("RAIN %-7s lit pixels %.2f %%, %.1f s" % [p, lit * 100.0 / n, (Time.get_ticks_msec() - t0) / 1000.0])
	for t: String in told: print(t)
func _shot(file: String) -> Image:
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image()
	if file != "": im.save_jpg(file, 0.92)
	return im
