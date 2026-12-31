extends UiScreen
## Pause: the frozen scene stays on the plate.
var _first: UiItem
func build() -> void:
	var c := Game.config; var m: MapInfo = Game.maps[c.map_id]; spread(4, UiText.clock(Game.mission.get(&"elapsed") if Game.mission else 0.0), &"PAUSE_TITLE")
	var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v); var t := label(m.name_key, &"Title", true); v.add_child(t); v.add_child(gap(12)); v.add_child(label("%s  /  %s" % [tr(&"MENU_TRAINING") if c.training else tr(StringName("MODE_" + String(c.mode).to_upper())), tr(c.difficulty.name_key)], &"Quiet", true))
	var o: Dictionary = Game.mission.call(&"objective_state") if Game.mission else {}
	if not o.is_empty(): v.add_child(gap(24)); v.add_child(label(&"HUD_OBJECTIVE", &"Caps")); v.add_child(gap(4)); v.add_child(label(tr(o.key), &"Body", true))
	var s := gap(16); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s); v.add_child(UiRule.make(true, 48.0)); var h := clampf(floorf(H * 0.05), 44.0, 54.0)
	for e: Array in [[&"PAUSE_CONTINUE", func() -> void: Game.toggle_pause()], [&"PAUSE_SETTINGS", func() -> void: ui.open(&"settings")], [&"PAUSE_RESTART", _restart], [&"PAUSE_LEAVE", _leave_mission]]:
		var i := UiItem.make(e[0], UiItem.Look.PLAIN, &"Sub", h); i.pressed.connect(e[1]); v.add_child(i)
		if _first == null: _first = i
	footer([["ESC", &"PAUSE_CONTINUE", on_back]])
func default_focus() -> Control: return _first
func on_back() -> void: AudioDirector.play_ui(&"ui_back"); Game.toggle_pause()
func _restart() -> void: ui.ask(&"RESTART_TITLE", tr(&"RESTART_BODY"), [&"PAUSE_RESTART", &"UI_CANCEL"], func(i: int) -> void: if i == 0: ui.launch(Game.restart_mission))
func _leave_mission() -> void:
	ui.ask(&"ABORT_TITLE", tr(&"ABORT_BODY"), [&"UI_ABORT", &"UI_STAY"], func(i: int) -> void:
		if i != 0: return
		if Game.mission and Game.mission.has_method(&"abort") and not Game.config.training: Game.mission.call(&"abort")
		else: Game.to_menu())
