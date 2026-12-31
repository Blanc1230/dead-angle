extends Node
## 22 bodies in a big hall, walking, aiming and standing at 2 to 40 m. Prints the script and engine cost of the bodies.
func run() -> void:
	var st := CharactersStage.new(false); add_child(st); st.view(Vector3(0, 1.66, 0), Vector3(0, 1.4, -10), 65.0); var r := RandomNumberGenerator.new(); r.seed = 4; var B: Array[EnemyBody] = []; var H: Array[CharacterBody3D] = []; var n := int(QA.args.get("n", "22")); var t0 := Time.get_ticks_usec()
	for i in n:
		var h := CharacterBody3D.new(); h.collision_layer = 0; h.collision_mask = 0; h.position = Vector3(r.randf_range(-1.0, 1.0) * (1.5 + i * 0.7), 0, -2.5 - i * 1.7); st.add_child(h); var b := EnemyBody.new(); h.add_child(b); b.build(i, &"cautious", [&"halden6", &"tern9", &"kitec", &"lode9", &"orsk12"][i % 5], r); B.append(b); H.append(h)
	print("PERF build ms each %.2f" % ((Time.get_ticks_usec() - t0) / 1000.0 / n)); var sum := 0; var frames := 0; var peak := 0; var t := 0.0; var full := 0; var lq := 0.0; var updates := 0; var draws := 0.0; var cpu := 0.0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); var gpu := 0.0; var rcpu := 0.0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var wall := 0.0
	while t < 9.0:
		var dt := get_process_delta_time(); t += dt; lq -= dt
		for i in n:
			var mode := i % 4; var v := Vector3(0, 0, -1.2) if mode == 0 else (Vector3(0.8, 0, 0) if mode == 1 else Vector3.ZERO); if fmod(t, 4.0) > 2.0: v = -v if mode == 1 else v
			if mode == 0: H[i].rotation.y += dt * 0.9
			H[i].position += H[i].basis * v * dt; B[i].locomotion(v, &"crouch" if i % 7 == 6 else &"stand", 0.9 if mode == 0 else 0.0); B[i].aim_at(Vector3(0, 1.6, 0), 1.0 if mode in [1, 3] else 0.0); B[i].look_at_point(Vector3(0, 1.6, 0), 1.0)
			if lq <= 0.0: B[i].set_quality(B[i].global_position.length())
		if lq <= 0.0: lq = 0.25
		await get_tree().process_frame
		if t > 2.0:
			var s := 0
			for b in B: s += b.cost_usec; updates += 1 if b.cost_usec > 0 else 0; b.cost_usec = 0
			sum += s; peak = maxi(peak, s); frames += 1; draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); rcpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(); wall += dt * 1000.0
	print("PERF bodies %d  body script ms/frame %.2f  peak %.2f  per update usec %.0f  updates/frame %.1f  frame ms %.2f  process ms %.2f  render cpu ms %.2f  gpu ms %.2f  draws %.0f  fps %.0f" % [n, sum / 1000.0 / frames, peak / 1000.0, float(sum) / maxi(updates, 1), float(updates) / frames, wall / frames, cpu / frames, rcpu / frames, gpu / frames, draws / frames, Engine.get_frames_per_second()])
	if not QA.args.has("noshot"): var i := await st.shot(2); CharactersStage.sheet([i] as Array[Image], 1, "perf.png")
