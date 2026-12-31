extends Node
## Which lamps redraw their shadow maps every frame at a camera mark. tools/gd tool -w -t 170 res://qa/tools/ward17_shadow.gd --marks=records,wardD
func run() -> void:
	var m := (load("res://maps/ward17/ward17.scn") as PackedScene).instantiate() as MapRoot; add_child(m); Game.map = m
	var vp := WorldStage.open(self); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 400.0; var marks: PackedStringArray = ["records"]
	for a in OS.get_cmdline_user_args(): if a.begins_with("--marks="): marks = a.get_slice("=", 1).split(",")
	print("ATLAS size %d quads %d %d %d %d" % [vp.positional_shadow_atlas_size, vp.positional_shadow_atlas_quad_0, vp.positional_shadow_atlas_quad_1, vp.positional_shadow_atlas_quad_2, vp.positional_shadow_atlas_quad_3])
	var draws := func() -> int:
		var worst := 0; for i in 12: await WorldStage.frames(get_tree(), 1); worst += vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		return worst / 12
	for k in marks:
		var t := m.camera_mark(k); c.global_transform = t.global_transform; c.fov = t.get_meta(&"fov", 62.0); await WorldStage.frames(get_tree(), 40); var base: int = await draws.call(); print("SHADOW %s base %d" % [k, base])
		var near := m.get_node("Lights").get_children().filter(func(l: Light3D) -> bool: return l.visible and l.shadow_enabled and l.global_position.distance_to(c.global_position) < 27.0 and c.is_position_in_frustum(l.global_position)); print("SHADOW lamps in view and range %d" % near.size())
		if base < 20: continue
		for g: String in ["Dressing", "Props", "Interactive"]: var n := m.get_node(g) as Node3D; n.visible = false; await WorldStage.frames(get_tree(), 6); print("SHADOW without %s %d" % [g, await draws.call()]); n.visible = true; await WorldStage.frames(get_tree(), 6)
		for l: Light3D in near: l.visible = false; await WorldStage.frames(get_tree(), 4); var d: int = await draws.call(); if absi(base - d) > 15: print("SHADOW without %s at %s: %d" % [l.name, l.global_position, d])
		for l: Light3D in near: l.visible = true
