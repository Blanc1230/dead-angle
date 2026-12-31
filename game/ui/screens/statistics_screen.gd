extends UiScreen
## Lifetime figures and the record sheet: map and mode down, difficulty across.
func build() -> void:
	spread(12, "05", &"MENU_STATISTICS"); var t: Dictionary = Profile.totals; var v := scroller(page)
	var g := UiGrid.new(); v.add_child(g); var shots := maxf(t.shots, 1.0)
	var figures := [[&"STATS_MISSIONS", "%d" % t.missions, tr(&"STATS_SUCCESS").format({n = roundi(100.0 * t.successes / maxf(t.missions, 1.0))})], [&"STATS_NEUTRALISED", "%d" % t.neutralised, tr(&"STATS_DEATHS").format({n = int(t.deaths)})],
		[&"STATS_ACCURACY", "%d %%" % roundi(100.0 * t.hits / shots) if t.shots > 0 else "—", tr(&"STATS_SHOTS").format({n = int(t.shots)})], [&"STATS_HEADSHOTS", "%d" % t.headshots, tr(&"STATS_SHARE").format({n = roundi(100.0 * t.headshots / maxf(t.hits, 1.0))})],
		[&"STATS_TIME", UiText.clock(t.seconds), tr(&"STATS_WAVES").format({n = int(t.waves)})], [&"STATS_DAMAGE", "%d" % roundi(t.damage_taken), tr(&"STATS_DAMAGE_NOTE")]]
	for i in figures.size():
		var c := vbox(10); c.add_child(UiRule.make(true)); c.add_child(label(figures[i][0], &"Caps")); c.add_child(label(figures[i][1], &"Figure")); c.add_child(label(figures[i][2], &"Quiet", true)); g.place(c, i * 2, 2)
	v.add_child(gap(48 * UiStyle.k)); v.add_child(label(&"STATS_RECORDS", &"Sub")); v.add_child(gap(12)); var table := UiRecords.new(); v.add_child(table)
	if t.missions == 0: v.add_child(gap(16)); v.add_child(label(&"STATS_EMPTY", &"Quiet", true))
	footer([back_hint(), ["DEL", &"STATS_RESET", _reset]])
func _reset() -> void:
	ui.ask(&"STATS_RESET_TITLE", tr(&"STATS_RESET_BODY"), [&"STATS_RESET", &"UI_CANCEL"], func(i: int) -> void:
		if i == 0:
			Profile.records.clear()
			for k: String in Profile.totals: Profile.totals[k] = 0.0 if Profile.totals[k] is float else 0
			Profile.save(); ui.rebuild())
func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and (e as InputEventKey).physical_keycode in [KEY_DELETE, KEY_BACKSPACE] and ui.dialog == null: _reset()
