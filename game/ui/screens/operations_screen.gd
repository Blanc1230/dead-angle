extends UiScreen
## Three maps as three large titles, the photograph, and the terms of the mission below it.
var _titles := {}
var _modes := {}
var _levels := {}
var _text: VBoxContainer
var _photo := Control.new()
var _record: UiFacts
var _facts := UiFacts.new()
var _note: Label
var _go: UiItem

func build() -> void:
	spread(5, "02", &"MENU_OPERATIONS")
	var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v)
	for m: MapInfo in Game.sorted_maps():
		var t := UiItem.make(m.name_key, UiItem.Look.TITLE, &"Title", roundf(UiStyle.size_of(&"Title") * 1.34)); t.pressed.connect(_pick_map.bind(m.id)); t.reached.connect(_pick_map.bind(m.id)); _titles[m.id] = t; v.add_child(t)
	v.add_child(gap(24 * UiStyle.k)); _text = scroller(v, 0); _facts.split = 0.36; v.add_child(gap(16)); v.add_child(_facts)
	# plate: photograph above, terms below
	var low := maxf(roundf(H * 0.40), 372.0); _photo.position = Vector2.ZERO; _photo.size = Vector2(plate.size.x, H - low); _photo.clip_contents = true; plate.add_child(_photo)
	var bg := ColorRect.new(); bg.color = UiStyle.bg; bg.position = Vector2(0, H - low); bg.size = Vector2(plate.size.x, low); plate.add_child(bg)
	var g := UiGrid.new(); g.columns = 12; g.position = Vector2(32, 24); g.size = Vector2(minf(plate.size.x - 32 - minf(margin, 72.0), 1240.0), low - 24 - 31); g.stretch = true; bg.add_child(g)
	var a := vbox(); g.place(a, 0, 3); section(a, &"UI_MODE")
	for id in MissionConfig.MODES: _modes[id] = _radio(a, StringName("MODE_" + String(id).to_upper()), _pick.bind("mode", String(id)))
	var b := vbox(); g.place(b, 3, 4); section(b, &"UI_DIFFICULTY")
	for id: StringName in [&"recruit", &"regular", &"professional", &"veteran", &"realism", &"custom"]: _levels[id] = _radio(b, StringName("DIFF_" + String(id).to_upper()), _pick.bind("difficulty", String(id)))
	_levels[&"custom"].pressed.connect(func() -> void: if Profile.custom_difficulty.is_empty(): ui.open(&"difficulty"))      # only Enter or a click: an arrow key never leaves the sheet
	var c := vbox(); g.place(c, 7, 5); section(c, &"UI_BEST"); _record = UiFacts.new(); _record.row = 32.0; c.add_child(_record); c.add_child(gap(10))
	_note = label("", &"Quiet", true); _note.size_flags_vertical = Control.SIZE_EXPAND_FILL; _note.vertical_alignment = VERTICAL_ALIGNMENT_TOP; _note.clip_text = false; c.add_child(_note)
	_go = UiItem.make(&"MENU_DEPLOY", UiItem.Look.ACTION); _go.sound = &"ui_start"; _go.pressed.connect(func() -> void: ui.deploy()); c.add_child(_go)
	footer([back_hint(), ["L", &"MENU_LOADOUT", func() -> void: ui.open(&"loadout")], ["D", &"DIFF_CUSTOM_EDIT", func() -> void: ui.open(&"difficulty")]])
	_refresh(true)

func _radio(parent: Node, key: StringName, on_press: Callable) -> UiItem:
	var i := UiItem.make(key, UiItem.Look.RADIO, &"Item", 38.0); i.pressed.connect(on_press); i.reached.connect(on_press); parent.add_child(i); return i

func _pick_map(id: StringName) -> void:
	if StringName(Profile.last.map) != id: Profile.last.map = String(id); _refresh(true)
func _pick(field: String, value: String) -> void:
	Profile.last[field] = value; _refresh(false)

func _refresh(map_changed: bool) -> void:
	var id := StringName(Profile.last.map); var m: MapInfo = Game.maps[id]; var mode := StringName(Profile.last.mode); var level := StringName(Profile.last.difficulty)
	for k: StringName in _titles: _titles[k].selected = k == id
	for k: StringName in _modes: _modes[k].selected = k == mode
	for k: StringName in _levels: _levels[k].selected = k == level
	if map_changed:
		var before := _photo.get_children(); var now := Control.new(); now.set_anchors_preset(Control.PRESET_FULL_RECT); now.mouse_filter = Control.MOUSE_FILTER_IGNORE; _photo.add_child(now); map_plate(now, id)
		if before.is_empty() or Settings.get_value(&"access/reduced_motion"): for c in before: c.queue_free()
		else:                                    # one picture dissolves into the next
			now.modulate.a = 0.0; var t := create_tween(); t.tween_property(now, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE); t.tween_callback(func() -> void: for c in before: if is_instance_valid(c): c.queue_free())
		for c in _text.get_children(): c.queue_free()
		_text.add_child(label(m.desc_key, &"Body", true)); _text.add_child(gap(16)); _text.add_child(label(m.architecture_key, &"Quiet", true)); _text.add_child(gap(8))
	var r := Profile.best(id, mode, level); var d := Game.difficulty(level)
	_facts.rows = [[tr(&"UI_TIME"), m.time_of_day], [tr(&"UI_CONDITIONS"), tr(m.conditions_key)], [tr(&"UI_OPPOSITION"), tr(&"UI_RANGE").format(UiText.opposition(m, d)) if mode != &"survival" else tr(&"UI_ABOUT").format({n = ModeSurvival.all_waves(m, d)})]]
	if r.is_empty(): _record.rows = [[tr(&"UI_GRADE"), "—"], [tr(&"UI_TIME"), "—"], [tr(&"UI_DATE"), "—"]]
	else: _record.rows = [[tr(&"UI_GRADE"), "%s  %d" % [r.grade, r.score]], [tr(&"UI_TIME"), UiText.clock(r.time)], [tr(&"UI_DATE"), str(r.date)]]
	_note.text = tr(StringName("MODEDESC_" + String(mode).to_upper())) + "\n" + tr(d.desc_key if level != &"custom" else &"DIFFDESC_CUSTOM")
	_go.disabled = not ui.can_deploy(id); _go.trailing = "" if not _go.disabled else tr(&"UI_MAP_MISSING_SHORT")

func default_focus() -> Control: return _titles.get(StringName(Profile.last.map))
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo() or ui.dialog: return
	match (e as InputEventKey).physical_keycode:
		KEY_L: ui.open(&"loadout")
		KEY_D: ui.open(&"difficulty")
