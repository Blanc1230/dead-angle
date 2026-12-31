extends Node3D
## 400 impacts and 60 cases in 5 s on the training map, with frame times and node counts before and after.
## tools/gd tool -w res://qa/tools/interact_stress.gd
func run() -> void:
	var map: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(map); Game.map = map; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var cam := Camera3D.new(); add_child(cam); cam.fov = 75; cam.global_position = Vector3(-12, 1.6, -2.2); cam.look_at(Vector3(-7, 1.2, -8)); cam.current = true
	for i in 120: await get_tree().process_frame
	await measure("idle_1", func(_t: float) -> void: pass, 3.0)
	var state := {i = 0, c = 0}; var space := get_world_3d().direct_space_state; var surfs: Array[StringName] = [&"concrete", &"plaster", &"wood", &"metal", &"tile", &"glass", &"fabric", &"wet"]; var cost := {us = 0, n = 0, worst = 0}
	var fire := func(t: float) -> void:
		while state.i < t * 80.0 and state.i < 400:
			state.i += 1; var d := (-cam.global_basis.z + cam.global_basis.x * randf_range(-0.6, 0.6) + cam.global_basis.y * randf_range(-0.4, 0.4)).normalized(); var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + d * 30.0, Layers.BULLET))
			if h.is_empty(): continue
			var u := Time.get_ticks_usec(); Fx.impact(h.position, h.normal, surfs[state.i % 8], h.collider); u = Time.get_ticks_usec() - u; cost.us += u; cost.n += 1; cost.worst = maxi(cost.worst, u)
			if state.i % 5 == 0: Fx.muzzle(cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.12, -0.1, -0.7)), false, true)
		while state.c < t * 12.0 and state.c < 60: state.c += 1; Fx.casing(cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.15, -0.1, -0.4)), cam.global_basis.x * 2.4 + Vector3.UP * 1.3, &"rifle")
	await measure("stress_1", fire, 5.0); print("COST impact mean %.0f us worst %d us n %d" % [cost.us / float(maxi(cost.n, 1)), cost.worst, cost.n]); state.i = 0; state.c = 0
	await measure("stress_2", fire, 5.0); await get_tree().create_timer(8.0).timeout; await measure("idle_2", func(_t: float) -> void: pass, 3.0); print("STATS ", Fx.stats())
func measure(n: String, each: Callable, seconds: float) -> void:
	Perf.begin(); var t0 := Time.get_ticks_usec(); var t := 0.0; var nodes0 := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var ob := Performance.get_monitor(Performance.OBJECT_COUNT)
	while t < seconds: each.call(t); await get_tree().process_frame; t = (Time.get_ticks_usec() - t0) / 1e6
	var r := Perf.finish(); print("PERF %s fps %.0f median %.2f p99 %.2f max %.2f gpu %.2f cpu %.2f hitches %d draws %d nodes %d>%d objects %d>%d video %.0f MB" % [n, r.avg_fps, r.median_ms, r.p99_ms, r.max_ms, r.gpu_ms, r.cpu_ms, r.hitches, r.draw_calls, nodes0, r.nodes, ob, Performance.get_monitor(Performance.OBJECT_COUNT), r.video_mb])
