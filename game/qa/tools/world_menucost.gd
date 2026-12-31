extends Node
## What each part of the picture costs in every menu shot. Alone on the machine:
## tools/gd perf -t 170 -- --windowed --resolution 1920x1080 -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/world_menucost.gd
var vp: SubViewport
func ms() -> float:
	await WorldStage.frames(get_tree(), 14); var g := PackedFloat32Array()
	for k in 40: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
	g.sort(); return g[20]
func run() -> void:
	vp = WorldStage.open(self); var s := (load("res://maps/menu/menu_stage.tscn") as PackedScene).instantiate() as MenuStage; vp.add_child(s); s.set_process(false); await WorldStage.frames(get_tree(), 260); var e := s.map.environment; var we := s.map.get_node("WorldEnvironment") as WorldEnvironment; if we.environment: e = we.environment
	print("COST scale %.2f ssao %s ssr %s msaa %s taa %s" % [vp.scaling_3d_scale, e.ssao_enabled, e.ssr_enabled, vp.msaa_3d, vp.use_taa])
	if "--sweep" in OS.get_cmdline_user_args():
		for i: int in [1, 3]:
			s.seek(i, 0.5)
			for z: float in [0.34, 0.5, 0.519, 0.74, 1.0]:
				vp.scaling_3d_scale = z; await WorldStage.frames(get_tree(), 30); var t := Time.get_ticks_usec(); var g := 0.0; var c := 0.0
				for k in 80: await get_tree().process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()); c += RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid())
				print("SWEEP shot %d scale %.2f  gpu %.2f ms  cpu %.2f ms  frame %.2f ms" % [i, z, g / 80.0, c / 80.0, (Time.get_ticks_usec() - t) / 80000.0])
		print("COST end"); return
	for i in s.SHOTS.size():
		s.seek(i, 0.5); var base: float = await ms(); var line := "COST shot %d  all %.2f" % [i, base]
		for t: Array in [["ssr", func(on: bool) -> void: e.ssr_enabled = on, e.ssr_enabled], ["ssao", func(on: bool) -> void: e.ssao_enabled = on, e.ssao_enabled], ["glow", func(on: bool) -> void: e.glow_enabled = on, e.glow_enabled], ["probes", func(on: bool) -> void: (s.map.get_node("Probes") as Node3D).visible = on, true], ["lights", func(on: bool) -> void: (s.map.get_node("Lights") as Node3D).visible = on, true], ["rain", func(on: bool) -> void: (s.map.get_node("Rain") as Node3D).scale = Vector3.ONE if on else Vector3.ONE * 0.0001, true], ["props", func(on: bool) -> void: (s.map.get_node("Props") as Node3D).visible = on, true], ["glass", func(on: bool) -> void: (s.map.get_node("Interactive") as Node3D).visible = on, true], ["fx", func(on: bool) -> void: s.fx.visible = on, true], ["decals", func(on: bool) -> void: (s.map.get_node("Decals") as Node3D).visible = on, true]]:
			if not t[2]: continue
			(t[1] as Callable).call(false); line += "  %s %+.2f" % [t[0], base - await ms()]; (t[1] as Callable).call(true)
		print(line)
	print("COST end")
