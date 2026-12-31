extends "res://qa/tools/weapons_sheet.gd"
## GPU time of the view model and of the near-focus pass at 1920x1080 output with the default (High) settings.
## tools/gd perf -- -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/weapons_gpu.gd
func run() -> void:
	Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)        # a capped picture leaves the GPU idle: it lowers its clock and every pass costs the same
	map = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(map); host = Host.new(); add_child(host); host.camera.current = true
	var id := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(id, true); _equip(&"halden6"); var line := ""
	for t: Array in [["hip", false, true, true], ["aim", true, true, true], ["aim without focus pass", true, false, true], ["no weapon", false, false, false], ["aim again", true, true, true]]:
		host.weapons.visible = t[3]; host.command.aim = t[1]; host.weapons._near_focus = 1.0 if t[2] else 0.0; _go(1.5); for i in 40: await get_tree().process_frame
		var sum := 0.0
		for i in 90: host.advance(1.0 / 120); await get_tree().process_frame; sum += RenderingServer.viewport_get_measured_render_time_gpu(id)
		line += "  %s %.2f ms" % [t[0], sum / 90.0]
	print("GPU scale %.2f %s" % [get_viewport().scaling_3d_scale, line])
