extends "res://qa/tools/ui_kit.gd"
## The HUD in THE RESIDENCE with real data: objective marker through the lens, crosshair at the bore, climb
## hint, door prompt, weapon swap by key. tools/gd tool -w -t 90 res://qa/tools/ui_field.gd [--lang=en] [--profile=bodycam] [--mode=recovery] [--clean]
func run() -> void:
	stay_visible(false)
	var lang: String = QA.args.get("lang", "en"); var prof: String = QA.args.get("profile", "tactical"); var out := "res://../docs/qa/tmp/ui/field/%s_%s" % [prof, lang]
	main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui); view = null; await frames(3)
	Settings.set_value(&"game/language", lang); Settings.set_value(&"camera/profile", prof); Settings.set_value(&"game/show_fps", not QA.args.has("clean"))
	var c := MissionConfig.new(); c.map_id = StringName(QA.args.get("map", "residence")); c.mode = StringName(QA.args.get("mode", "recovery")); c.difficulty = Game.difficulty(&"regular"); c.rng_seed = 7; await Game.start_mission(c); await get_tree().create_timer(1.5).timeout
	var p := Game.player as Player; var hud := ui.hud; p.max_health = 1e6; p.health = 1e6
	await snap(out + "_1_start.png")
	# the marker of a real point in the building, seen from two metres to the side of straight ahead
	var goal: Vector3 = Game.map.objective_points[0].global_position; Events.objective_updated.emit(&"OBJ_FIND_HINT", 0, 1, goal)
	p.set_look(atan2(-(goal.x - p.global_position.x), -(goal.z - p.global_position.z)) + 0.35, 0.0); await get_tree().create_timer(0.8).timeout
	var raw := p.camera.unproject_position(goal + Vector3.UP * 1.1); print("MARKER text '%s' at %s, without lens %s, bore %s, centre %s" % [hud.marker.text, hud.marker.at, raw, p.aim_screen_position(), hud.size * 0.5]); await snap(out + "_2_marker.png")
	for i in 14: Input.action_press(&"fire"); await frames(2)
	Input.action_release(&"fire"); print("CROSS at ", hud.centre.at, " while firing"); await snap(out + "_3_fire.png")
	# something to climb over: try spots of the navigation mesh until the player's own test agrees
	var found := false; var rng := RandomNumberGenerator.new(); rng.seed = 3
	for r: RoomVolume in Game.map.rooms:
		if found: break
		for i in 40:
			var q := NavigationServer3D.map_get_random_point(Game.map.get_world_3d().navigation_map, 1, true); var yaw := rng.randf() * TAU
			p.teleport(Transform3D(Basis(Vector3.UP, yaw), q)); await get_tree().physics_frame
			if not p.motor.vault.find().is_empty(): found = true; break
	await get_tree().create_timer(0.7).timeout; print("VAULT found %s, hint '%s'" % [found, hud.centre.hint]); await snap(out + "_4_vault.png")
	if found:
			var top := p.global_position; await press(KEY_SPACE); await get_tree().create_timer(1.2).timeout; print("VAULT moved %.2f m, hint '%s'" % [top.distance_to(p.global_position), hud.centre.hint])
	var door: Door = Game.map.find_children("*", "Door", true, false).filter(func(d: Door) -> bool: return d.usable and not d.locked)[0]; var side := door.global_basis.z
	p.teleport(Transform3D(Basis.looking_at(-side), door.passage_centre() * Vector3(1, 0, 1) + Vector3.UP * (door.global_position.y + 0.05) + side * 1.2)); await get_tree().create_timer(0.3).timeout
	var h := door.handle_position() - p.eye_position(); p.set_look(atan2(-h.x, -h.z), atan2(h.y, Vector2(h.x, h.z).length())); await get_tree().create_timer(0.5).timeout; print("DOOR prompt '%s'" % hud.centre.prompt); await snap(out + "_5_door.png")
	Settings.assign(&"weapon_swap", ["X"]); p.set_look(p.yaw + PI, 0.2); await get_tree().create_timer(3.0).timeout; var log := PackedStringArray([p.weapons.current.id])
	await _wheel(); await get_tree().create_timer(1.6).timeout; log.append("wheel given up: %s" % p.weapons.current.id); await press(KEY_X); await get_tree().create_timer(1.6).timeout; log.append("X: %s" % p.weapons.current.id)
	Settings.reset_bindings(); await press(KEY_X); await get_tree().create_timer(1.0).timeout; log.append("X unbound: %s" % p.weapons.current.id); await _wheel(); await get_tree().create_timer(1.6).timeout; log.append("wheel: %s (a door in reach keeps the wheel: %s)" % [p.weapons.current.id, p.interaction.door() != null]); print("SWAP ", ", ".join(log))
	await snap(out + "_6_swap.png")

func press(k: Key) -> void:
	await frames(1)                  # a timer fires after the players have read their input, a frame starts before it
	for down: bool in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); await frames(3)
func _wheel() -> void:
	for down: bool in [true, false]: var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_WHEEL_UP; m.factor = 1.0; m.pressed = down; m.position = Vector2(900, 500); Input.parse_input_event(m)
	await frames(3)
func snap(path: String) -> void:
	await RenderingServer.frame_post_draw; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir()); var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.save_png(ProjectSettings.globalize_path(path))
