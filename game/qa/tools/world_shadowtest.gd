extends Node
func run() -> void:
	var ps := load("res://maps/residence/residence.scn") as PackedScene; var vp: SubViewport = preload("res://qa/tools/world_stage.gd").open(self); var c := Camera3D.new(); vp.add_child(c); c.current = true; var rid := vp.get_viewport_rid(); var draws := func() -> int: return RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	for t: String in ["base", "novis", "nomargin", "noprobes", "norain", "nolightmap", "noscripts", "kinds"]:
		var m := ps.instantiate() as MapRoot; var all := m.get_node("Props").find_children("*", "MeshInstance3D", true, false)
		match t:
			"novis": for mi: MeshInstance3D in all: mi.visibility_range_end = 0.0; mi.visibility_range_end_margin = 0.0
			"nomargin": for mi: MeshInstance3D in all: mi.visibility_range_end_margin = 0.0
			"noprobes": var p := m.get_node("Probes"); m.remove_child(p); p.free()
			"norain": var p := m.get_node("Rain"); m.remove_child(p); p.free()
			"nolightmap": var p := m.get_node("Lightmap"); m.remove_child(p); p.free()
			"noscripts": m.get_node("Lights/Fire").set_script(null)
		add_child(m); var q := m.camera_mark("garage"); c.global_transform = q.global_transform; var log := []
		for i in 160:
			await get_tree().process_frame
			if i % 20 == 19: log.append(draws.call())
		print("PERF %-11s %s" % [t, log])
		if t == "kinds":
			var sh := {}
			for mi: MeshInstance3D in all: for k in mi.mesh.get_surface_count(): var mt := mi.get_active_material(k); if mt is ShaderMaterial: sh[(mt as ShaderMaterial).shader.resource_path] = sh.get((mt as ShaderMaterial).shader.resource_path, 0) + 1
			print("PERF shaders ", sh)
		m.queue_free(); for i in 4: await get_tree().process_frame
