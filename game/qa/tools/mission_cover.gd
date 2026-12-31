extends Node
## Pictures of the preparation screen of a first start and of the new recovery items. tools/gd tool -w res://qa/tools/mission_cover.gd
func run() -> void:
	var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/mission"); DirAccess.make_dir_recursive_absolute(out)
	UiLocale.ensure(); UiStyle.refresh(Vector2(1920, 1080)); var shot := func(n: String) -> void:
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
	for lang: String in ["en", "zh_TW"]:
		TranslationServer.set_locale(lang); UiStyle.refresh(Vector2(1920, 1080)); var w := Game.Warmup.new(); add_child(w); w.cover(true); w._began = Time.get_ticks_msec() - 9000; w._done = 37; w._total = 142
		for i in 10: await get_tree().process_frame
		await shot.call("cover_" + lang); w.free()
	var map: Node3D = (load("res://maps/residence/residence.scn") as PackedScene).instantiate(); add_child(map); var cam := Camera3D.new(); cam.fov = 38.0; add_child(cam); var at := (map as MapRoot).camera_mark(QA.arg("mark", "kitchen")).global_transform
	var root := Node3D.new(); add_child(root); root.global_transform = at.translated_local(Vector3(0, -0.12, -1.35)); cam.global_transform = at.translated_local(Vector3(0, 0.32, 0)); cam.look_at(root.global_position + Vector3.UP * 0.08); cam.make_current(); root.global_rotation = Vector3(0, at.basis.get_euler().y, 0)
	var board := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.7, 0.03, 0.7); board.mesh = b; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.32, 0.29, 0.26); m.roughness = 0.7; board.material_override = m; root.add_child(board); board.position.y = -0.016
	var x := -0.55
	for kind: String in Game.Warmup.Recovery.PROMPTS: var n := Game.Warmup.Recovery.new(); n.what = kind; root.add_child(n); n.position.x = x; x += 0.52
	for i in 90: await get_tree().process_frame
	await shot.call("recovery_items")
