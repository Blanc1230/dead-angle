extends UiScreen
## Result sheet: outcome and grade on the left, the exact parts of the evaluation on the right.
const CALM := 0.8                    ## seconds in which no key answers: what was still meant for the fight must not send the result away unseen
var _first: UiItem
var _age := 0.0
func build() -> void:
	var r := Game.last_result; var m: MapInfo = Game.maps[StringName(r.map)]; spread(8, UiText.clock(r.time), &"RESULT_TITLE")
	var g := UiGrid.new(); g.columns = 8; g.stretch = true; g.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(g)
	var a := vbox(); g.place(a, 0, 3); a.add_child(label(StringName("RESULT_" + str(r.reason).to_upper()), &"Heading", true)); a.add_child(gap(12)); a.add_child(label(m.name_key, &"Body", true)); a.add_child(label("%s  /  %s" % [tr(StringName("MODE_" + str(r.mode).to_upper())), tr(Game.difficulty(StringName(r.difficulty)).name_key)], &"Quiet", true))
	var big := label(str(r.grade), &"Display"); big.add_theme_color_override(&"font_color", UiStyle.ink if r.success else UiStyle.faint); big.add_theme_font_size_override(&"font_size", roundi(260 * UiStyle.k)); big.add_theme_font_override(&"font", UiStyle.face("sans", 200, roundi(260 * UiStyle.k), 0, true)); big.offset_transform_position.x = -UiStyle.bearing_of(big.get_theme_font(&"font"), big.get_theme_font_size(&"font_size"), str(r.grade)); a.add_child(gap(36 * UiStyle.k)); a.add_child(big); a.add_child(gap(20 * UiStyle.k))
	a.add_child(UiRule.make(true)); a.add_child(gap(12)); a.add_child(label(&"RESULT_SCORE", &"Caps")); a.add_child(gap(6)); a.add_child(label(str(r.score), &"Figure")); a.add_child(gap(10)); a.add_child(_record(r))
	var s := gap(8); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; a.add_child(s)
	for e: Array in [[&"RESULT_RETRY", func() -> void: ui.launch(Game.restart_mission)], [&"RESULT_NEXT", func() -> void: ui.launch(Game.next_mission)], [&"RESULT_MENU", func() -> void: Game.to_menu()]]:
		if e[0] == &"RESULT_NEXT" and not _has_next(): continue
		var i := UiItem.make(e[0], UiItem.Look.PLAIN, &"Item", 46.0); i.pressed.connect(e[1]); a.add_child(i)
		if _first == null: _first = i
	var b := Control.new(); g.place(b, 4, 4); var t := scroller(b); section(t, &"RESULT_PARTS"); var sum := 0
	var parts: Array = r.breakdown if r.get("breakdown") is Array and not (r.breakdown as Array).is_empty() else MissionScoring.breakdown(r)
	for p: Dictionary in parts:
		var q := UiScorePart.new(); q.setup(p); t.add_child(q); sum += p.points
	t.add_child(gap(12)); var f := UiFacts.new(); f.right_values = true; var factor := MissionScoring.difficulty_factor(StringName(r.difficulty)); f.rows = [[tr(&"RESULT_SUM"), str(sum)], [tr(&"SCORE_DIFFICULTY"), "× %.2f" % factor]]; t.add_child(f); t.add_child(gap(32)); section(t, &"RESULT_FACTS")
	var h := UiFacts.new(); h.right_values = true; var rows: Array = [[tr(&"UI_OPPOSITION" if str(r.mode) != "training" else &"TRAINING_TARGETS"), "%d / %d" % [r.kills, r.enemies_total]], [tr(&"RESULT_SHOTS"), "%d / %d" % [r.hits, r.shots]], [tr(&"STATS_HEADSHOTS"), str(r.headshots)], [tr(&"RESULT_HEALTH"), "%d %%" % roundi(r.health_left)], [tr(&"RESULT_AMMO"), str(r.ammo_left)]]
	if str(r.mode) == "survival": rows.append([tr(&"RESULT_WAVES"), str(r.waves)])
	h.rows = rows; t.add_child(h); footer([["↵", &"UI_SELECT"], ["ESC", &"RESULT_MENU", on_back]])
## A new best gets the green mark that a full bar has as well.
func _record(r: Dictionary) -> Control:
	var l := label(_record_line(r), &"Quiet", true)
	if not r.get("new_best", false): return l
	var h := HBoxContainer.new(); h.add_theme_constant_override(&"separation", 12); var m := ColorRect.new(); m.color = UiStyle.good; m.custom_minimum_size = Vector2(4, 16); m.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(m)
	l.add_theme_color_override(&"font_color", UiStyle.ink); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); return h
func _record_line(r: Dictionary) -> String:
	if r.get("new_best", false): return tr(&"RESULT_NEW_BEST")
	if str(r.mode) == "training": return tr(&"RESULT_TRAINING")
	var best := Profile.best(StringName(r.map), StringName(r.mode), StringName(r.difficulty))
	if str(r.difficulty) == "custom": return tr(&"RESULT_NO_RECORD")
	return tr(&"RESULT_BEST").format({score = best.score, grade = best.grade, time = UiText.clock(best.time)}) if not best.is_empty() else tr(&"RESULT_NO_BEST")
func _has_next() -> bool:
	var order := Game.sorted_maps(); var i := order.find(Game.maps[Game.config.map_id]); return i >= 0 and ui.can_deploy((order[(i + 1) % order.size()] as MapInfo).id)
func _process(delta: float) -> void: _age += delta
func _input(e: InputEvent) -> void: if _age < CALM and (e.is_action_pressed(&"ui_accept") or e.is_action_pressed(&"ui_cancel") or e.is_action_pressed(&"pause")): get_viewport().set_input_as_handled()
func default_focus() -> Control: return _first
func on_back() -> void: Game.to_menu()
