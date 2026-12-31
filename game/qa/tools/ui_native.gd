extends Node
## Cost of the quality presets at the real resolution of the display, to tune Settings.PRESETS. Full screen,
## nothing else running: tools/gd perf -t 170 -- --fullscreen -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/ui_native.gd [--map=residence] [--presets=high] [--scales=0.4,0.5,0.6]
func run() -> void:
	var main := Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); UiLocale.ensure()
	var c := MissionConfig.new(); c.map_id = StringName(QA.args.get("map", "residence")); c.mode = &"clearance"; c.difficulty = Game.difficulty(&"regular"); c.rng_seed = 7; await Game.start_mission(c); await get_tree().create_timer(2.0).timeout
	Settings.set_value(&"graphics/vsync", "off"); Settings.set_value(&"graphics/fps_limit", "0"); var p := Game.player as Player; p.freeze(true); Game.mission.process_mode = Node.PROCESS_MODE_DISABLED
	var marks: Array[Marker3D] = (Game.map as MapRoot).camera_marks; print("NATIVE window %s, marks %d, %s" % [get_window().size, marks.size(), RenderingServer.get_video_adapter_name()])
	_marks = marks; _p = p
	if QA.args.has("ablate"):                  # what each option costs: one at a time taken away from (or added to) a preset
		var base: String = QA.args.get("ablate", "high"); var x := str(QA.args.get("scales", "0.5")).to_float(); var zero := await _measure(base, x, {}, "base")
		for change: String in str(QA.args.get("changes", "upscaler=metalfx_spatial,upscaler=fsr1,upscaler=fsr2,shadows=low,shadows=medium,lighting=low,lighting=medium,reflections=low,reflections=medium,ao=off,ao=low,post=low,post=off,effects=low,textures=medium")).split(","):
			var k := change.get_slice("=", 0); var ms := await _measure(base, x, {k: change.get_slice("=", 1)}, change); print("ABLATE %-28s %+.2f ms" % [change, ms - zero])
		print("ABLATE base again %+.2f ms" % (await _measure(base, x, {}, "base") - zero)); return
	for preset: String in str(QA.args.get("presets", "low,medium,high,ultra")).split(","):
		for s: String in str(QA.args.get("scales", "0.4,0.5,0.6")).split(","): await _measure(preset, s.to_float(), {}, "")

var _marks: Array[Marker3D]
var _p: Player
## Median over the camera marks of the mean GPU time at each of them; single disturbed marks do not count.
func _measure(preset: String, scale: float, extra: Dictionary, label: String) -> float:
	Settings.set_value(&"graphics/preset", preset)
	if scale > 0.0: Settings.set_value(&"graphics/render_scale", scale)      # 0 keeps the scale of the preset
	var worst := 0.0; var where := ""; var all := PackedFloat32Array()
	for k: String in extra: Settings.set_value(StringName("graphics/" + k), extra[k])
	await get_tree().create_timer(0.6).timeout; Perf.begin()
	for m in _marks:
		var b := m.global_basis.get_euler(); _p.teleport(Transform3D(Basis(Vector3.UP, b.y), m.global_position - Vector3.UP * 1.66)); _p.set_look(b.y, b.x); var from := Perf.gpu_ms.size() + 6
		for f in 20: await get_tree().process_frame
		var g := Perf.gpu_ms.slice(from); g.sort(); var v := g[g.size() / 2]; all.append(v)
		if v > worst: worst = v; where = m.name
	var r := Perf.finish(); all.sort()
	print("NATIVE %-6s x%.2f %-26s gpu mean %5.2f median %5.2f worst %5.2f (%s)  fps %4.0f  1%% low %4.0f" % [preset, get_viewport().scaling_3d_scale, label, r.gpu_ms, all[all.size() / 2], worst, where, r.avg_fps, r.low1_fps]); return all[all.size() / 2]
