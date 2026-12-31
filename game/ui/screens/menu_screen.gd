extends UiScreen
## Title page. The plate shows the live menu stage; without one it shows the plan drawing.
const ENTRIES: Array[StringName] = [&"deploy", &"operations", &"loadout", &"training", &"statistics", &"settings", &"exit"]
var _note: Label
var _items := {}

func build() -> void:
	spread(5, "", &""); page.position.y = roundf(H * 0.085); page.size.y = H - page.position.y - bottom
	var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v)
	for w: StringName in [&"TITLE_1", &"TITLE_2"]: v.add_child(label(w, &"Display"))
	v.add_child(gap(20 * UiStyle.k)); v.add_child(label(&"TAGLINE", &"Sub"))
	var spring := gap(8); spring.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(spring)
	v.add_child(UiRule.make(true, 48.0))
	var h := clampf(floorf(H * 0.052), 42.0, 58.0)
	for i in ENTRIES.size():
		var id := ENTRIES[i]; var it := UiItem.make(StringName("MENU_" + String(id).to_upper()), UiItem.Look.PLAIN, &"Menu", h); it.index = "%02d" % (i + 1)
		it.focus_entered.connect(_describe.bind(id)); it.pressed.connect(_choose.bind(id)); _items[id] = it; v.add_child(it)
		if id == &"deploy" and ui.can_deploy(StringName(Profile.last.map)): it.sound = &"ui_start"
	v.add_child(gap(16)); _note = label("", &"Quiet", true); _note.custom_minimum_size.y = 56; _note.vertical_alignment = VERTICAL_ALIGNMENT_TOP; v.add_child(_note)
	if get_viewport().get_camera_3d() == null: map_backdrop()
	footer([["↑↓", &"UI_MOVE"], ["↵", &"UI_SELECT"], ["C", &"MENU_CREDITS", func() -> void: ui.open(&"credits")]])
	var ver := label(tr(&"UI_VERSION").format({v = ProjectSettings.get_setting("application/config/version")}), &"Data"); add_child(ver)
	ver.position = Vector2(page.position.x + page.size.x - UiControl.measure(&"Data", ver.text), H - 52.0)

func map_backdrop() -> void:
	var bg := ColorRect.new(); bg.color = UiStyle.panel; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; plate.add_child(bg)
	plan_plate(plate, StringName(Profile.last.map)).inset = Vector4(plate.size.x * 0.12, H * 0.16, plate.size.x * 0.09, H * 0.14)

func _describe(id: StringName) -> void:
	var t := tr(StringName("MENU_%s_DESC" % String(id).to_upper()))
	if id == &"deploy":
		var m: MapInfo = Game.maps[StringName(Profile.last.map)]
		t = t.format({map = tr(m.name_key), mode = tr(StringName("MODE_" + str(Profile.last.mode).to_upper())), difficulty = tr(Game.difficulty(StringName(Profile.last.difficulty)).name_key), weapon = (Game.weapons[StringName(Profile.loadout.primary)] as WeaponData).display_name})
		if not ui.can_deploy(m.id): t = tr(&"UI_MAP_MISSING")
	_note.text = t

func _choose(id: StringName) -> void:
	match id:
		&"deploy":
			if ui.can_deploy(StringName(Profile.last.map)): ui.deploy()
			else: ui.open(&"operations")
		&"exit": _quit()
		_: ui.open(id)

func _quit() -> void: ui.ask(&"QUIT_TITLE", tr(&"QUIT_BODY"), [&"QUIT_CONFIRM", &"UI_CANCEL"], func(i: int) -> void: if i == 0: Game.quit())
func on_back() -> void: _quit()
func default_focus() -> Control: return _items.get(&"deploy")
func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and (e as InputEventKey).physical_keycode == KEY_C and ui.dialog == null: ui.open(&"credits")
