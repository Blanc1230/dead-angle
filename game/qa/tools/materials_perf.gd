extends Node
## GPU cost of the surface shaders: a wall and a floor fill the 1920 x 1080 picture, two shadowed spots and one probe. Reads the engine's own GPU timer.
const B = preload("res://qa/tools/materials_booth.gd")
func run() -> void:
	var vp := get_viewport(); B.clean_view(vp); vp.msaa_3d = Viewport.MSAA_DISABLED; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var root := Node3D.new(); add_child(root); var we := WorldEnvironment.new(); we.environment = B.environment(); we.environment.ssao_enabled = false; root.add_child(we); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 75; cam.current = true; cam.look_at_from_position(Vector3(0, 1.6, 1.2), Vector3(0, 1.1, -2), Vector3.UP)
	var w := B.put(root, B.grid_mesh(Vector2(16, 9)), null, Vector3(0, 4.0, -2)); var f := B.put(root, B.grid_mesh(Vector2(16, 16), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)), null); B.spot(root, Vector3(2, 3, 1), Vector3(0, 1, -2), 4, 60); B.spot(root, Vector3(-2, 3, 1), Vector3(0, 0, -1), 4, 60); var base := 0.0
	var plain := StandardMaterial3D.new(); var full := ORMMaterial3D.new(); full.albedo_texture = load("res://assets/models/_ph/wheelchair_c.jpg") if ResourceLoader.exists("res://assets/models/_ph/wheelchair_c.jpg") else null; full.uv1_scale = Vector3(1, 1, 1)
	for n: String in ["(plain colour)", "plain", "plaster_white", "wall_ward_green", "concrete_board", "concrete_smooth", "walnut_floor", "carpet_office", "tile_ward", "vinyl_ward", "asphalt_wet", "steel_brushed", "glass_clear", "glass_frosted"]:
		var m: Material = plain if n.contains("plain") else load("res://materials/%s.tres" % n); w.material_override = m; f.material_override = m; var t := 0.0
		for i in 30: await get_tree().process_frame
		for i in 90: await get_tree().process_frame; t += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		t /= 90.0; if n == "plain": base = t
		print("PERF %-18s %.3f ms   +%.3f ms over a plain colour" % [n, t, t - base])
