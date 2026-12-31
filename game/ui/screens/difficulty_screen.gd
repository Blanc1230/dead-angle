extends UiScreen
## Custom difficulty: every number of DifficultyData inside its declared range. The notch on each scale
## marks the preset the sheet started from.
const HIDDEN := ["score_factor"]
const START: Array[StringName] = [&"recruit", &"regular", &"professional", &"veteran", &"realism"]
var _base: DifficultyData
var _title: Label
var _text: Label
var _first: Control

func build() -> void:
	spread(8, "02.1", &"DIFF_CUSTOM_EDIT"); _base = Game.difficulties[StringName(state.get_or_add("base", Profile.last.custom_base))]
	if Profile.custom_difficulty.is_empty(): _copy(_base)
	var g := UiGrid.new(); g.columns = 8; g.stretch = true; g.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(g)
	var side := vbox(); g.place(side, 0, 2); section(side, &"DIFF_START_FROM")
	for id in START:
		var i := UiItem.make((Game.difficulties[id] as DifficultyData).name_key, UiItem.Look.PLAIN, &"Item", 44.0); i.selected = id == StringName(state.base); i.pressed.connect(_start_from.bind(id)); side.add_child(i)
		if i.selected: _first = i
	var right := Control.new(); g.place(right, 2, 6); var list := scroller(right); var group := ""
	for p in _base.get_property_list():
		if p.usage & PROPERTY_USAGE_GROUP and p.name in ["Opponents", "Player"]: group = p.name; list.add_child(gap(28 if list.get_child_count() else 0)); section(list, StringName("DIFFG_" + group.to_upper())); continue
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or group == "" or p.name in HIDDEN: continue
		var o := UiOption.new(); o.name_key = StringName("DP_" + p.name.to_upper()); o.value = Profile.custom_difficulty.get(p.name, _base.get(p.name))
		if p.type == TYPE_BOOL: o.kind = "bool"
		elif p.type == TYPE_STRING_NAME: o.kind = "enum"; o.options = ["", "minimal", "immersive"]; o.value = str(o.value); o.labels = [tr(&"DP_HUD_FREE"), tr(&"OPT_MINIMAL"), tr(&"OPT_IMMERSIVE")]
		else:
			var r: PackedStringArray = p.hint_string.split(","); o.kind = "int" if p.type == TYPE_INT else "float"; o.lo = r[0].to_float(); o.hi = r[1].to_float(); o.step = 1.0 if p.type == TYPE_INT or o.hi - o.lo > 20.0 else 0.05 if o.hi - o.lo > 1.4 else 0.01; o.home = _base.get(p.name); o.format = _text_of.bind(p.name)
		o.edited.connect(func(v: Variant) -> void: Profile.custom_difficulty[p.name] = v)
		o.focus_entered.connect(func() -> void: _title.text = tr(o.name_key); _text.text = tr(StringName("DPD_" + p.name.to_upper()))); list.add_child(o)
	list.add_child(gap(24))
	map_plate(plate, StringName(Profile.last.map)); var low := 232.0; var bg := ColorRect.new(); bg.color = UiStyle.panel; bg.position.y = H - low; bg.size = Vector2(plate.size.x, low); plate.add_child(bg)
	var note := vbox(10); note.position = Vector2(32, 28); note.size = Vector2(plate.size.x - 32 - minf(margin, 48.0), low - 48); bg.add_child(note); _title = label(&"DIFF_CUSTOM", &"Sub", true); _text = label(&"DIFFDESC_CUSTOM", &"Quiet", true); note.add_child(_title); note.add_child(_text)
	for l: Label in [_title, _text]: l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	footer([back_hint(), ["←→", &"UI_CHANGE"], ["U", &"DIFF_USE", _use]])

func _text_of(v: Variant, name: String) -> String:
	match name:
		"sight_range": return "%d m" % roundi(v)
		"reaction_mean", "reaction_jitter", "aim_settle_time": return "%.2f s" % v
		"memory_seconds": return "%d s" % roundi(v)
		"aim_error_deg": return "%.1f°" % v
		"utilities": return "%d" % int(v)
	return UiText.percent(v)

func _copy(d: DifficultyData) -> void:
	Profile.custom_difficulty.clear()
	for p in d.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name not in ["id", "name_key", "desc_key"]: var v: Variant = d.get(p.name); Profile.custom_difficulty[p.name] = str(v) if v is StringName else v

## Numbers of the player's own are lost only after a question.
func _start_from(id: StringName) -> void:
	if Profile.custom_difficulty.keys().any(_changed): ui.ask(&"DIFF_REPLACE_TITLE", tr(&"DIFF_REPLACE_BODY").format({level = tr((Game.difficulties[id] as DifficultyData).name_key)}), [&"DIFF_REPLACE", &"UI_CANCEL"], func(i: int) -> void: if i == 0: _begin_with(id))
	else: _begin_with(id)
func _begin_with(id: StringName) -> void: state.base = String(id); Profile.last.custom_base = String(id); _copy(Game.difficulties[id]); state.focus = START.find(id); ui.rebuild()
func _changed(name: String) -> bool: var v: Variant = Profile.custom_difficulty[name]; return not is_equal_approx(v, _base.get(name)) if v is float else str(v) != str(_base.get(name))
func _use() -> void: Profile.last.difficulty = "custom"; Profile.save(); ui.back()
func leave() -> void: Profile.save()
func busy() -> bool: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
func default_focus() -> Control: return _first
func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and (e as InputEventKey).physical_keycode == KEY_U and ui.dialog == null: _use()
