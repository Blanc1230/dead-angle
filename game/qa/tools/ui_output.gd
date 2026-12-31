extends "res://qa/tools/ui_kit.gd"
## The doubled picture of Settings._fit_output() without a second display: the full-screen window of a Retina panel is
## given half its size as viewport. Checks sizes, the click on a menu entry and the share of computed lines.
## tools/gd run -t 60 -- --fullscreen -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/ui_output.gd
func run() -> void:
	main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui); sample_profile(); await frames(20)
	var w := get_window(); Settings.set_value(&"graphics/preset", "high"); print("OUTPUT plain: window %s output %s logical %s share %.2f" % [w.size, Settings.output_size(), w.get_visible_rect().size, w.scaling_3d_scale])
	w.size_changed.disconnect(Settings._on_window_resized)      # it would rightly undo this on a Retina panel
	w.content_scale_size = w.size / 2; w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT; await frames(10); Settings.set_value(&"graphics/render_scale", Settings.preset_scale("high")); await frames(4)
	print("OUTPUT doubled: window %s output %s logical %s share %.2f lines %d density %.2f" % [w.size, Settings.output_size(), w.get_visible_rect().size, w.scaling_3d_scale, roundi(w.scaling_3d_scale * Settings.output_size().y), ui.density()])
	Game.world.add_child((load(Game.MENU_SCENE) as PackedScene).instantiate()); ui.open(&"menu"); await get_tree().create_timer(4.0).timeout; audit(ui.host, "doubled")
	var img := get_viewport().get_texture().get_image(); img.save_png(ProjectSettings.globalize_path("res://../docs/qa/tmp/ui/output_doubled.png")); print("OUTPUT picture ", img.get_size())
	var item: Control = ui.screen.focusables()[1]; var at := w.get_final_transform() * item.get_global_rect().get_center(); print("OUTPUT click at window pixel ", at.round(), " for logical ", item.get_global_rect().get_center().round())
	var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; m.relative = Vector2(2, 2); Input.parse_input_event(m); await frames(3)
	for down: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; Input.parse_input_event(e); await frames(3)
	print("OUTPUT screen after the click: ", ui.screen_id)
	for q in problems: print("LAYOUT ", q)
	set_meta(&"exit_code", 0 if ui.screen_id == &"operations" and Settings.output_size() == w.size / 2 and problems.is_empty() else 1)
