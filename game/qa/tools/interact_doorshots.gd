extends Node3D
## Bullet marks that follow a moving door, a cracked ward panel and a glass door shot out.  tools/gd tool -w res://qa/tools/interact_doorshots.gd
const OUT := "res://../docs/qa/tmp/interact/"
const D := preload("res://qa/tools/interact_doors.gd")
func run() -> void:
	D.stage(self, 3); var cam := Camera3D.new(); add_child(cam); cam.fov = 48; cam.current = true; var doors: Array[Door] = []; var fr: Array[Image] = []
	for i in 3: var d: Door = (load("res://interact/door.tscn") as PackedScene).instantiate(); d.style = ["walnut", "hospital", "glass_office"][i]; d.position.x = i * 4.0; add_child(d); doors.append(d)
	for i in 20: await get_tree().process_frame
	var space := get_world_3d().direct_space_state
	for i in 2:
		for o: Vector2 in [Vector2(0.0, 1.35), Vector2(0.18, 1.1), Vector2(-0.16, 1.55), Vector2(0.05, 0.8), Vector2(0.16, 1.52)]:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(i * 4.0 + o.x, o.y, 1.0), Vector3(i * 4.0 + o.x, o.y, -1.0), Layers.BULLET))
			if h.is_empty(): continue
			Fx.impact(h.position, h.normal, Surface.of(h.collider), h.collider)
			if h.collider.get_parent() is BreakableGlass: h.collider.get_parent().shatter(h.position, Vector3(0, 0, -1), null)
	for open: bool in [false, true]:
		if open: doors[0].request_ajar(null, 0.45); doors[1].request_ajar(null, 0.45); await get_tree().create_timer(1.6).timeout
		for i in 2: cam.global_position = Vector3(i * 4.0 + 0.5, 1.45, 1.9); cam.look_at(Vector3(i * 4.0, 1.2, 0)); for k in 14: await get_tree().process_frame
		for i in 2: cam.global_position = Vector3(i * 4.0 + 0.5, 1.45, 1.9); cam.look_at(Vector3(i * 4.0, 1.2, 0)); await snap(fr)
	var g := doors[2].leaves[0].pane; cam.global_position = Vector3(8.7, 1.5, 2.6); cam.look_at(Vector3(8.0, 0.95, 0)); for k in 14: await get_tree().process_frame
	g.shatter(Vector3(8.05, 1.3, 0), Vector3(0, 0, -1), null); await snap(fr); g.shatter(Vector3(8.1, 1.1, 0), Vector3(0, 0, -1), null); await get_tree().create_timer(0.22).timeout; await snap(fr); await get_tree().create_timer(2.0).timeout; await snap(fr); cam.global_position = Vector3(8.6, 1.2, 1.5); cam.look_at(Vector3(8.0, 0.0, -0.5)); await snap(fr)
	var o := Image.create(960 * 2, 540 * 4, false, Image.FORMAT_RGB8)
	for i in fr.size(): o.blit_rect(fr[i], Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	o.save_png(OUT + "door_damage.png"); print("DECALS ", Fx.stats())
func snap(fr: Array[Image]) -> void:
	for k in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(960, 540, Image.INTERPOLATE_LANCZOS); fr.append(im)
