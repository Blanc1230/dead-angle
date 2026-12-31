extends Node
## What each ingredient costs at a camera mark. --marks=garden,dining
var vp: SubViewport
func gpu(n := 30) -> Array:
	for i in 14: await get_tree().process_frame
	var g := PackedFloat32Array()
	for i in n: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
	g.sort(); var r := vp.get_viewport_rid()
	return [g[n / 4], RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
func run() -> void:
	var marks := "garden,dining,upper"; for a in OS.get_cmdline_user_args(): if a.begins_with("--marks="): marks = a.get_slice("=", 1)
	var m := (load("res://maps/residence/residence.scn") as PackedScene).instantiate() as MapRoot; add_child(m); vp = preload("res://qa/tools/world_stage.gd").open(self); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 300.0; var env := m.environment
	for i in 260: await get_tree().process_frame
	var glass := m.get_node("Interactive").find_children("Glass*", "", false, false)
	for k in marks.split(","):
		var q := m.camera_mark(k); c.global_transform = q.global_transform; c.fov = q.get_meta(&"fov", 62.0)
		var b: Array = await gpu(); print("PERF %-9s base        %.2f ms  visible %d draws %d tris  shadow %d draws %d tris" % ([k] + b))
		var show := func(name: String) -> void: var r: Array = await gpu(); print("PERF %-9s %-11s %+.2f ms   (%d / %d draws)" % [k, name, r[0] - b[0], r[1], r[3]])
		for l in m.get_node("Lights").get_children(): (l as Light3D).shadow_enabled = false
		await show.call("no shadows")
		for l in m.get_node("Lights").get_children(): l.set_meta(&"v", l.visible); l.visible = false
		await show.call("no lights")
		for l in m.get_node("Lights").get_children(): l.visible = l.get_meta(&"v"); l.shadow_enabled = true
		for g: Node3D in glass: g.visible = false
		await show.call("no glass")
		for g: Node3D in glass: g.visible = true
		m.get_node("Probes").visible = false; for p in m.get_node("Probes").get_children(): p.visible = false
		await show.call("no probes")
		for p in m.get_node("Probes").get_children(): p.visible = true
		m.get_node("Probes").visible = true
		for f: Array in [["ssr_enabled", "no ssr"], ["ssil_enabled", "no ssil"], ["ssao_enabled", "no ssao"], ["glow_enabled", "no glow"]]: env.set(f[0], false); await show.call(f[1]); env.set(f[0], true)
		var r := m.get_node_or_null("Rain") as Node3D
		if r: r.process_mode = Node.PROCESS_MODE_DISABLED; r.visible = false; await show.call("no rain"); r.process_mode = Node.PROCESS_MODE_INHERIT; r.visible = true
		m.get_node("Props").visible = false; await show.call("no props"); m.get_node("Props").visible = true
