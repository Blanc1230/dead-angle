extends UiScreen
## Mission briefing over the first live view of the building. The mission owner writes the text: a story, one
## true observation and what nobody knows.
var _go: UiItem
func build() -> void:
	var c := Game.config; var m: MapInfo = Game.maps[c.map_id]; var b: Dictionary = Game.mission.call(&"briefing_text"); spread(5, m.time_of_day, &"BRIEF_TITLE" if not c.training else &"MENU_TRAINING")
	var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v); v.add_child(label(m.name_key, &"Title")); v.add_child(gap(24 * UiStyle.k)); var t := scroller(v)
	t.add_child(label(str(b.story), &"Body", true)); t.add_child(gap(16))
	for k: String in ["observation", "unknown"]: if str(b.get(k, "")) != "": t.add_child(label(str(b[k]), &"Quiet", true)); t.add_child(gap(6))
	t.add_child(gap(18)); var f := UiFacts.new(); f.split = 0.27; var d := c.difficulty; var rows: Array = [[tr(&"UI_OBJECTIVE"), str(b.task)]]
	if not c.training: rows.append([tr(&"UI_OPPOSITION"), str(b.opposition)]); rows.append([tr(&"UI_CONDITIONS"), str(b.conditions)]); rows.append([tr(&"UI_DIFFICULTY"), tr(d.name_key)])
	f.rows = rows; t.add_child(f); t.add_child(gap(24)); t.add_child(UiEquipment.of(Game.weapons[c.primary], Game.weapons[c.secondary], c.utility, d.utilities))
	if not d.allow_crosshair or not d.show_enemy_direction or d.force_hud != &"": t.add_child(gap(14)); t.add_child(label(&"BRIEF_LIMITS", &"Quiet", true))
	v.add_child(gap(16)); _go = UiItem.make(&"BRIEF_BEGIN", UiItem.Look.ACTION); _go.sound = &"ui_start"; _go.pressed.connect(func() -> void: Game.begin_play()); v.add_child(_go)
	footer([["↵", &"BRIEF_BEGIN", func() -> void: Game.begin_play()], ["ESC", &"UI_ABORT", on_back]])
func default_focus() -> Control: return _go
func on_back() -> void: ui.ask(&"ABORT_TITLE", tr(&"ABORT_BODY_BRIEF"), [&"UI_ABORT", &"UI_STAY"], func(i: int) -> void: if i == 0: Game.to_menu())
