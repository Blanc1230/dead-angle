extends "res://qa/tools/ui_kit.gd"
## The HUD over a running mission in the training hall, with real player, weapon and mission events.
## tools/gd tool -w res://qa/tools/ui_hud.gd [--hud=full|minimal|immersive] [--diff=regular] [--lang=en] [--scale=1.0] [--mode=training|survival]
func run() -> void:
	var size: String = QA.args.get("size", "1920x1080"); var style: String = QA.args.get("hud", "full"); var lang: String = QA.args.get("lang", "en"); var name := "%s_%s_%s" % [style, QA.args.get("diff", "regular"), lang]
	await boot(Vector2i(size.get_slice("x", 0).to_int(), size.get_slice("x", 1).to_int()), float(QA.args.get("scale", "1.0"))); Settings.set_value(&"game/language", lang); Settings.set_value(&"game/hud", style)
	if QA.args.has("contrast"): Settings.set_value(&"access/high_contrast", true); name += "_contrast"
	Settings.set_value(&"game/show_timer", true); Settings.set_value(&"game/show_fps", true); await frames(6)
	var c := MissionConfig.new(); c.map_id = &"training"; c.training = QA.args.get("mode", "training") == "training"; c.mode = &"survival"; c.difficulty = Game.difficulty(StringName(QA.args.get("diff", "regular"))); c.rng_seed = 5
	var seen := []; Events.game_state_changed.connect(func(s: int) -> void: seen.append([s, ui.screen_id])); await Game.start_mission(c); await get_tree().create_timer(1.2).timeout
	print("STATES ", seen, " hud visible ", ui.hud.visible, " weapon ", ui.hud.weapon.data, " rounds ", ui.hud.weapon.rounds, "+", ui.hud.weapon.spare)
	var out := "res://../docs/qa/tmp/ui/hud/" + name; await shot(out + "_1_start.png")
	var p: Node3D = Game.player; var ahead: Vector3 = p.get(&"camera").global_transform.origin
	var info := DamageInfo.new(); info.amount = 18.0; info.position = ahead; info.direction = Vector3(1, 0, 0.6).normalized(); p.call(&"take_damage", info); Events.enemy_said.emit(null, &"AI_SUSPICIOUS_1")
	Events.wave_changed.emit(3, 5, true, 12.0); Events.focus_changed.emit(Interactable.new(), &"HUD_SAMPLE_PROMPT"); Events.interact_progress.emit(0.62)
	for i in 6: Input.action_press(&"fire"); await frames(2); Input.action_release(&"fire"); await frames(5)
	print("AFTER FIRE rounds ", ui.hud.weapon.rounds, " known ", ui.hud.weapon.known); await shot(out + "_2_fight.png")
	await get_tree().create_timer(1.1).timeout; print("CHECKED known ", ui.hud.weapon.known); Input.action_press(&"aim"); await get_tree().create_timer(0.6).timeout; await shot(out + "_3_aim.png"); Input.action_release(&"aim")
	info = DamageInfo.new(); info.amount = 60.0; info.position = ahead; info.direction = Vector3(-1, 0, 0); p.call(&"take_damage", info); await frames(14); print("HEALTH ", p.get(&"health"), " shown ", ui.hud.condition.share); await shot(out + "_4_hurt.png")
	Input.action_press(&"mission_info"); await frames(20); await shot(out + "_5_info.png"); Input.action_release(&"mission_info"); await frames(12)
	Game.toggle_pause(); await frames(24); await shot(out + "_6_pause.png"); audit(ui.host, "pause"); Game.toggle_pause(); await frames(6); print("RESUMED ", Game.state == Game.State.PLAYING, " screen ", ui.screen)
	for q in problems: print("LAYOUT ", q)
