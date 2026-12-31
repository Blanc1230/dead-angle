extends UiScreen
## The training hall: what it is for, and one command to enter it.
var _go: UiItem
func build() -> void:
	spread(5, "04", &"MENU_TRAINING"); var m: MapInfo = Game.maps[&"training"]
	var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v)
	v.add_child(label(m.name_key, &"Title")); v.add_child(gap(28 * UiStyle.k)); var t := scroller(v)
	t.add_child(label(m.desc_key, &"Body", true)); t.add_child(gap(16)); t.add_child(label(m.architecture_key, &"Quiet", true)); t.add_child(gap(28))
	var f := UiFacts.new(); f.split = 0.36
	f.rows = [[tr(&"UI_PRIMARY"), (Game.weapons[StringName(Profile.loadout.primary)] as WeaponData).display_name], [tr(&"UI_SECONDARY"), (Game.weapons[StringName(Profile.loadout.secondary)] as WeaponData).display_name], [tr(&"UI_UTILITY"), tr(StringName("UTIL_" + str(Profile.loadout.utility).to_upper()))], [tr(&"TRAINING_OPPOSITION"), tr(&"TRAINING_TARGETS")]]
	t.add_child(f); t.add_child(gap(24))
	_go = UiItem.make(&"TRAINING_START", UiItem.Look.ACTION); _go.sound = &"ui_start"; _go.pressed.connect(func() -> void: ui.deploy(true)); _go.disabled = not ui.can_deploy(&"training"); v.add_child(_go); v.add_child(gap(8))
	var l := UiItem.make(&"MENU_LOADOUT", UiItem.Look.PLAIN, &"Item", 48.0); l.pressed.connect(func() -> void: ui.open(&"loadout")); v.add_child(l)
	map_plate(plate, &"training"); footer([back_hint()])
func default_focus() -> Control: return _go
