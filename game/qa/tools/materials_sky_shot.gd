extends Node
## Pictures of the skylines through a window opening. --look=dusk|night|predawn --yaw=deg,deg --h=eye height above street --out= --glass
const B = preload("res://qa/tools/materials_booth.gd")
func run() -> void:
	var A := B.args(); var vp := get_viewport(); B.clean_view(vp); vp.msaa_3d = Viewport.MSAA_2X; var look: String = A.get("look", "dusk"); var h := float(A.get("h", 152.0)); var root := Node3D.new(); add_child(root)
	var we := WorldEnvironment.new(); we.environment = (load("res://materials/sky/environment_%s.tres" % look) as Environment).duplicate(); we.environment.tonemap_exposure = float(A.get("ev", 1.0)); root.add_child(we); var sky := (load("res://materials/sky/skyline_%s.tscn" % look) as PackedScene).instantiate() as Node3D; sky.position.y = -h + 1.62; sky.set("heading", float(A.get("heading", 0))); sky.set("free_radius", float(A.get("free", 0))); root.add_child(sky); sky.call("apply_to", we.environment)
	var cam := Camera3D.new(); root.add_child(cam); cam.far = 6000; cam.near = 0.05; cam.fov = float(A.get("fov", 65)); cam.current = true; cam.position = Vector3(float(A.get("x", 0)), 1.62, 0)
	if A.has("room"): # office bay with floor to ceiling glazing on the -Z side
		var room := Node3D.new(); root.add_child(room); B.put(room, B.grid_mesh(Vector2(14, 9), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, 1.0))), load("res://materials/carpet_office.tres")); B.put(room, B.grid_mesh(Vector2(14, 9), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 2.8, 1.0))), load("res://materials/ceiling_tile.tres"))
		for i in 6: var bx := BoxMesh.new(); bx.size = Vector3(0.06, 2.8, 0.14); B.put(room, bx, load("res://materials/steel_black.tres"), Vector3(-6.0 + i * 2.4, 1.4, -3.4))
		B.put(room, B.grid_mesh(Vector2(14, 2.8), Transform3D(Basis.IDENTITY, Vector3(0, 1.4, -3.4))), load("res://materials/%s.tres" % A.get("glass", "glass_clear")))
		var sun := DirectionalLight3D.new(); var sd: Vector3 = sky.call("sun_direction"); sun.light_color = Color(1, 0.66, 0.36); sun.light_energy = 3.0 if look == "dusk" else 0.0; sun.shadow_enabled = true; root.add_child(sun); sun.look_at_from_position(sd, Vector3.ZERO, Vector3.UP)
	for y in String(A.get("yaw", "0")).split(","):
		cam.rotation = Vector3(deg_to_rad(float(A.get("pitch", -4))), deg_to_rad(float(y)), 0)
		for i in 40: await get_tree().process_frame
		await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_jpg("%s/sky_%s_%s%s.jpg" % [A.get("out", "res://../docs/qa/tmp/materials"), look, y, A.get("tag", "")], 0.92)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	for i in 30: await get_tree().process_frame
	var cost := func() -> float:
		var t := 0.0
		for i in 60: await get_tree().process_frame; t += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		return t / 60.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for k in 3:
		sky.visible = true; for i in 10: await get_tree().process_frame
		var a: float = await cost.call(); sky.visible = false; for i in 10: await get_tree().process_frame
		var b: float = await cost.call(); print("SKYLINE gpu ms with %.2f without %.2f difference %.2f" % [a, b, a - b])
