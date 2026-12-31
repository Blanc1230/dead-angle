extends "res://qa/tools/ui_kit.gd"
## First start as a player sees it: real main scene without the test switch. The measurement is offered
## once and not again. Needs a project copy whose custom_user_dir_name contains "uitest".
func run() -> void:
	if not "uitest" in OS.get_user_data_dir(): print("FAIL refusing to touch the real data folder"); return
	DirAccess.remove_absolute(UiRoot.MEMORY); QA.args.erase("qa"); var bad := 0
	for round in 2:
		var m: Node = (load("res://main.tscn") as PackedScene).instantiate(); add_child(m); ui = m.get_node("UI"); view = null; await get_tree().create_timer(2.5).timeout
		var asked := ui.dialog != null; print("START %d state %d screen %s offer %s camera %s mouse %d" % [round, Game.state, ui.screen_id, asked, get_viewport().get_camera_3d() != null, Input.mouse_mode]); bad += int(asked != (round == 0))
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../docs/qa/tmp/ui/first_%d.png" % round))
		if ui.dialog: ui.dialog.cancel()
		await frames(3)
		if round == 0:                    # leave the measurement half way: everything must come back
			var before := str(Settings.get(&"_values")); ui.open(&"benchmark"); await get_tree().create_timer(5.0).timeout; print("LEAVE at step ", ui.screen.get(&"_step")); ui.screen.on_back(); await frames(4); var same := before == str(Settings.get(&"_values")); print("RESTORED ", same, " world ", Game.world.get_child_count()); bad += int(not same)
		await Game.call(&"_clear_world"); m.queue_free(); await frames(4)
	set_meta(&"exit_code", 1 if bad else 0)
