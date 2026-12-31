extends Node
## Does the shadow atlas settle? Shadow draw calls per frame while the camera stands still, for several layouts of the
## atlas. A full class of tiles makes lamps steal each other's place, and every theft renders a shadow map again.
## tools/gd tool -w res://qa/tools/world_atlas.gd --map=residence [--marks=hall,living]
func run() -> void:
	var a := {}; for q in OS.get_cmdline_user_args(): if "=" in q: a[q.get_slice("=", 0).trim_prefix("--")] = q.get_slice("=", 1)
	var id: String = a.get("map", "residence"); var m := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate() as MapRoot; var vp := WorldStage.open(self); vp.add_child(m); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 300.0; await WorldStage.frames(get_tree(), 260)
	var only: PackedStringArray = (a.get("marks", "") as String).split(",", false); var S := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16; var D := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4; var F := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64
	for set: Array in [["engine default 4 4 16 64", D, D, S, F], ["16 16 16 16", S, S, S, S], ["4 16 16 16", D, S, S, S], ["engine default again", D, D, S, F]]:
		for i in 4: vp.set("positional_shadow_atlas_quad_%d" % i, set[i + 1])
		var sum := 0.0; var worst := 0; var gpu := 0.0; var n := 0; var line := PackedStringArray()
		for k in m.camera_marks:
			if only and not only.has(String(k.name)): continue
			c.global_transform = k.global_transform; c.fov = k.get_meta(&"fov", 62.0); await WorldStage.frames(get_tree(), 40); var s := 0
			for f in 30: await get_tree().process_frame; s += vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME); gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
			s /= 30; sum += s; worst = maxi(worst, s); n += 1; if s > 20: line.append("%s %d" % [k.name, s])
		print("ATLAS %-26s mean %.0f shadow draws per still frame, worst %d, gpu %.2f ms  %s" % [set[0], sum / n, worst, gpu / (n * 30), " ".join(line)])
