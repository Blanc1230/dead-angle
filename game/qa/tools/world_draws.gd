extends Node
## Which part of a map costs the draw calls of a menu shot. tools/gd tool -w res://qa/tools/world_draws.gd [--shot=0]
func run() -> void:
	var shot := 0; for a in OS.get_cmdline_user_args(): if a.begins_with("--shot="): shot = a.get_slice("=", 1).to_int()
	var s := (load("res://maps/menu/menu_stage.tscn") as PackedScene).instantiate() as MenuStage; var vp := WorldStage.open(self); vp.add_child(s); s.set_process(false); s.seek(shot, 0.5); await WorldStage.frames(get_tree(), 400)
	var count := func(what: String) -> void:
		await WorldStage.frames(get_tree(), 12); var info := []; for t in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]: info.append(vp.get_render_info(t, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		print("DRAWS %-26s total %d  visible %d  shadow %d" % [what, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), info[0], info[1]])
	await count.call("everything")
	for n in s.map.get_children():
		if n is Node3D and (n as Node3D).visible: (n as Node3D).visible = false; await count.call("without " + n.name); (n as Node3D).visible = true
	var lights := s.map.get_node("Lights").get_children().filter(func(l: Node) -> bool: return (l as Light3D).visible and (l as Light3D).shadow_enabled)
	for l: Light3D in lights: l.visible = false; await count.call("without " + l.name); l.visible = true
	var out := s.map.get_node("Geometry/Outdoors"); for n: Node3D in out.get_children(): if n.name in [&"Tree", &"Leaves", &"LeafShadow", &"Flames", &"Conifers"]: n.visible = false; await count.call("without " + n.name); n.visible = true
	RenderingServer.set_debug_generate_wireframes(false); print("DRAWS end")
