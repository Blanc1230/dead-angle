extends UiScreen
## Built from Settings.DEFS, so every option that exists is shown and nothing else. The plate shows the
## effect: the live scene, a measured plan, bus levels or the HUD itself, and explains the focused row.
const TABS: Array[StringName] = [&"graphics", &"camera", &"controls", &"audio", &"game", &"access"]
const GROUPS := {
	&"graphics": [[&"SEC_DISPLAY", ["window_mode", "resolution", "vsync", "fps_limit", "brightness", "gamma", "camera/fov"]], [&"SEC_QUALITY", ["preset", "render_scale", "upscaler", "textures", "shadows", "lighting", "reflections", "effects", "aa", "ao", "post"]]],
	&"camera": [[&"SEC_VIEW", ["profile", "fov", "head_bob", "shake", "exposure_adapt"]], [&"SEC_LENS", ["motion_blur", "grain", "chromatic", "distortion", "vignette", "dof"]]],
	&"controls": [[&"SEC_MOUSE", ["sensitivity", "ads_sensitivity", "smoothing", "invert_y"]], [&"SEC_HOLD", ["aim_toggle", "crouch_toggle", "lean_toggle"]]],
	&"audio": [[&"SEC_LEVELS", ["master", "ambience", "weapons", "footsteps", "foley", "characters", "ui", "music"]], [&"SEC_OUTPUT", ["dynamic_range", "headphones"]]],
	&"game": [[&"SEC_LANGUAGE", ["language"]], [&"SEC_HUD", ["hud", "show_health", "show_ammo", "show_equipment", "show_objective", "show_markers", "show_prompts", "show_crosshair", "show_timer", "show_fps"]]],
	&"access": [[&"SEC_READING", ["ui_scale", "high_contrast", "colorblind", "subtitles", "subtitle_size", "subtitle_backing"]], [&"SEC_COMFORT", ["reduced_motion", "reduced_flash", "camera/shake", "camera/head_bob"]]],
}
var _tab: StringName
var _rows := {}
var _list: VBoxContainer
var _preview: UiPreview
var _title: Label
var _text: Label
var _default: Label
var _first: Control
var _capture: UiBinding
var _save_in := 0.0

func build() -> void:
	_tab = state.get_or_add("tab", &"graphics"); spread(8, "06", &"MENU_SETTINGS")
	var g := UiGrid.new(); g.columns = 8; g.stretch = true; g.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(g)
	var tabs := vbox(); g.place(tabs, 0, 2)
	section(tabs, &"UI_PAGES")
	for t in TABS:
		var i := UiItem.make(StringName("TAB_" + String(t).to_upper()), UiItem.Look.PLAIN, &"Item", 44.0); i.selected = t == _tab; i.pressed.connect(_open_tab.bind(t)); tabs.add_child(i)
		if t == _tab: _first = i
	var right := Control.new(); g.place(right, 2, 6); _list = scroller(right)
	var left := {}
	for k: StringName in Settings.DEFS:
		if String(k).begins_with(String(_tab) + "/"): left[String(k).get_slice("/", 1)] = true
	for group: Array in GROUPS[_tab]:
		_heading(group[0])
		if group[0] == &"SEC_QUALITY": _command(&"BENCH_OPEN", &"BENCH_OPEN_DESC", func() -> void: ui.open(&"benchmark"), Game.map != null)
		for n: String in group[1]:
			if "/" in n: _option(StringName(n))              # belongs to another page and is offered here as well
			elif left.erase(n): _option(StringName("%s/%s" % [_tab, n]))
	if not left.is_empty():                       # an option added later still appears
		_heading(&"SEC_OTHER")
		for n: String in left: _option(StringName("%s/%s" % [_tab, n]))
	if _tab == &"controls":
		_heading(&"SEC_KEYS")
		for a: StringName in Settings.ACTIONS:
			var b := UiBinding.new(); b.action = a; b.note_key = &"BIND_NOTE"; b.focus_entered.connect(_explain.bind(StringName("ACT_" + String(a).to_upper()), &"BIND_NOTE", "")); b.pressed.connect(_listen.bind(b)); _rows[a] = b; _list.add_child(b)
		_list.add_child(gap(8)); _command(&"BIND_RESET", &"BIND_RESET_DESC", func() -> void: ui.ask(&"BIND_RESET", tr(&"BIND_RESET_DESC"), [&"UI_RESET", &"UI_CANCEL"], func(i: int) -> void: if i == 0: _reset_bindings()))
	_list.add_child(gap(20)); _command(&"UI_RESET_TAB", &"UI_RESET_TAB_DESC", _reset_tab)
	_list.add_child(gap(24))
	var low := maxf(roundf(H * 0.26), 232.0); _preview = UiPreview.new(); _preview.size = Vector2(plate.size.x, H - low); plate.add_child(_preview)
	var bg := ColorRect.new(); bg.color = UiStyle.panel; bg.position.y = H - low; bg.size = Vector2(plate.size.x, low); plate.add_child(bg)
	var note := vbox(10); note.position = Vector2(32, 28); note.size = Vector2(plate.size.x - 32 - minf(margin, 48.0), low - 48); bg.add_child(note)
	_title = label("", &"Sub", true); _text = label("", &"Quiet", true); _default = label("", &"Data", true); note.add_child(_title); note.add_child(_text); note.add_child(_default)
	footer([back_hint(), ["←→", &"UI_CHANGE"], ["Q", &"UI_PREV_TAB", _shift_tab.bind(-1)], ["E", &"UI_NEXT_TAB", _shift_tab.bind(1)]])
	_preview.show_key(StringName(String(_tab) + "/")); _explain(StringName("TAB_" + String(_tab).to_upper()), StringName("TABD_" + String(_tab).to_upper()), "")

func _heading(key: StringName) -> void: _list.add_child(gap(28 if _list.get_child_count() > 0 else 0)); section(_list, key)

func _command(key: StringName, note: StringName, run: Callable, off := false) -> void:
	var i := UiItem.make(key, UiItem.Look.PLAIN, &"Item", 46.0); i.disabled = off; i.selected = not off; i.pressed.connect(run); i.focus_entered.connect(_explain.bind(key, note, "")); i.trailing = "→"; _list.add_child(i)

func _option(key: StringName) -> void:
	var d: Dictionary = Settings.DEFS[key]; var o := UiOption.new(); var id := String(key).replace("/", "_").to_upper()
	o.key = key; o.name_key = StringName("SET_" + id); o.kind = d.t; o.home = Settings.home(key); o.value = Settings.get_value(key)
	if d.t == "float": o.lo = d.min; o.hi = d.max; o.step = d.step; o.format = UiValues.text.bind(key)
	elif d.t == "enum": o.options = Settings.choices(key); o.labels = o.options.map(func(v: String) -> String: return UiValues.text(v, key))
	o.focus_entered.connect(func() -> void: _preview.show_key(key); _explain(o.name_key, _note(key, id), tr(&"UI_DEFAULT").format({v = UiValues.text(Settings.home(key), key)})))
	var late := key == &"access/ui_scale"          # a new scale rebuilds the sheet, so it waits for the release
	(o.committed if late else o.edited).connect(func(v: Variant) -> void: Settings.set_value(key, v); _save_in = 0.4; _preview.show_change(key))
	_rows[key] = o; _list.add_child(o)

## Anti-aliasing is part of the temporal upscalers; the note says so while one of them is active.
func _note(key: StringName, id: String) -> StringName:
	return &"SETD_GRAPHICS_AA_INCLUDED" if key == &"graphics/aa" and Settings.get_value(&"graphics/upscaler") in ["fsr2", "metalfx_temporal"] else StringName("SETD_" + id)

func _explain(title: StringName, text: StringName, default: String) -> void: _title.text = tr(title); _text.text = tr(text); _default.text = default; _default.visible = default != ""

func _process(delta: float) -> void:
	if _save_in > 0.0:
		_save_in -= delta
		if _save_in <= 0.0: Settings.save()

func start(animate: bool) -> void:
	super(animate); Settings.changed.connect(_on_changed)
func leave() -> void:
	if Settings.changed.is_connected(_on_changed): Settings.changed.disconnect(_on_changed)
	Settings.save()
func busy() -> bool: return _capture != null or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
## Presets and camera profiles move other rows; keep them in step.
func _on_changed(key: StringName, v: Variant) -> void:
	if key == &"bindings":
		for a: StringName in Settings.ACTIONS: if _rows.has(a): _rows[a].queue_redraw()
	elif _rows.has(key): (_rows[key] as UiOption).value = v

func _open_tab(t: StringName) -> void: state.tab = t; state.focus = TABS.find(t); ui.rebuild()
func _shift_tab(d: int) -> void: _open_tab(TABS[posmod(TABS.find(_tab) + d, TABS.size())])
func default_focus() -> Control: return _first

func _reset_tab() -> void:
	ui.ask(&"UI_RESET_TAB", tr(&"UI_RESET_TAB_BODY").format({tab = tr(StringName("TAB_" + String(_tab).to_upper()))}), [&"UI_RESET", &"UI_CANCEL"], func(i: int) -> void:
		if i != 0: return
		var last: Array[StringName] = [&"graphics/preset", &"camera/profile"]          # these overwrite others, so they come at the end
		for k: StringName in _rows: if Settings.DEFS.has(k) and not k in last: Settings.set_value(k, Settings.home(k))
		for k in last: if _rows.has(k): Settings.set_value(k, Settings.home(k))
		if _tab == &"controls": _reset_bindings()
		Settings.save())

# ---------------------------------------------------------------- key bindings
func _reset_bindings() -> void:
	Settings.reset_bindings()

func _listen(row: UiBinding) -> void:
	if _capture: _capture.waiting = false
	_capture = row; row.waiting = true; set_process_input(true)

func _input(e: InputEvent) -> void:
	if _capture == null or not (e is InputEventKey or e is InputEventMouseButton) or e.is_echo(): return
	get_viewport().set_input_as_handled()
	if not e.is_pressed(): return
	var row := _capture; var s := Settings.event_to_string(e)
	if (e is InputEventKey and (e as InputEventKey).keycode == KEY_ESCAPE and row.action != &"pause") or s in ["m6", "m7"] or s == "":
		_stop_listening(row); return
	if s in Settings.WHEEL and row.action != &"weapon_swap":        # a wheel cannot be held, so it only serves the weapon swap
		AudioDirector.play_ui(&"ui_error"); _explain(StringName("ACT_" + String(row.action).to_upper()), &"BIND_NO_WHEEL", ""); _stop_listening(row); return
	_stop_listening(row); var other: StringName = &""
	for a: StringName in Settings.bindings: if a != row.action and s in Settings.bindings[a]: other = a
	if other == &"": Settings.rebind(row.action, e); return
	var old: Array = (Settings.bindings[row.action] as Array).duplicate()
	ui.ask(&"BIND_CONFLICT", tr(&"BIND_CONFLICT_BODY").format({key = UiStyle.key_label(other), other = tr(StringName("ACT_" + String(other).to_upper())), action = tr(StringName("ACT_" + String(row.action).to_upper()))}), [&"BIND_SWAP", &"BIND_REPLACE", &"UI_CANCEL"], func(i: int) -> void:
		if i == 2: return
		Settings.rebind(row.action, e)
		if i == 0 and not old.is_empty() and (old != Settings.WHEEL or other == &"weapon_swap"): Settings.assign(other, old))

func _stop_listening(row: UiBinding) -> void: row.waiting = false; (func() -> void: _capture = null).call_deferred()

func _unhandled_key_input(e: InputEvent) -> void:
	if _capture or not e.is_pressed() or e.is_echo() or ui.dialog: return
	match (e as InputEventKey).physical_keycode:
		KEY_Q: _shift_tab(-1)
		KEY_E: _shift_tab(1)
