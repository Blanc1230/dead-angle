extends UiScreen
## Weapons and utility: list on the page, the object itself on the plate, measured properties below it.
var _table: UiTurntable
var _items := {}
var _name: Label
var _class: Label
var _desc: Label
var _measures: Array[UiMeasure] = []
var _numbers: UiGrid                  ## measured properties of a weapon
var _facts := UiFacts.new()           ## the same place for a utility
var _shown: StringName = &""
var _row := 92.0

func build() -> void:
	spread(5, "03", &"MENU_LOADOUT")
	var v := scroller(page, 0); _row = floorf(clampf((H - top - bottom - 362.0) / 5.0, 48.0, 92.0))      # five weapons, three utilities and the note fit without scrolling
	section(v, &"UI_PRIMARY"); _group(v, 1, "primary"); v.add_child(gap(24)); section(v, &"UI_SECONDARY"); _group(v, 2, "secondary"); v.add_child(gap(24)); section(v, &"UI_UTILITY")
	for u in _utilities():
		var i := UiItem.make(StringName("UTIL_" + String(u).to_upper()), UiItem.Look.RADIO, &"Item", 42.0); i.selected = Profile.loadout.utility == String(u); i.pressed.connect(_choose_utility.bind(u)); i.focus_entered.connect(_show_utility.bind(u)); _items[u] = i; v.add_child(i)
		i.picture = UiArt.fitted(u, Vector2(76, 30), ui.density()); i.picture_box = i.picture.get_size() / ui.density() if i.picture else Vector2.ZERO
	v.add_child(gap(20)); _desc = label("", &"Quiet", true); v.add_child(_desc)
	var low := maxf(roundf(H * 0.36), 330.0); _table = UiTurntable.new(); _table.size = Vector2(plate.size.x, H - low)
	var bg := ColorRect.new(); bg.color = UiStyle.panel; bg.size = Vector2(plate.size.x, H - low); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; plate.add_child(bg); plate.add_child(_table)
	var under := ColorRect.new(); under.color = UiStyle.bg; under.position.y = H - low; under.size = Vector2(plate.size.x, low); under.mouse_filter = Control.MOUSE_FILTER_IGNORE; plate.add_child(under)
	_name = label("", &"Heading"); _name.position = Vector2(32, 32); plate.add_child(_name); _class = label("", &"Caps"); _class.position = Vector2(32, 32 + UiStyle.size_of(&"Heading") * 1.25); plate.add_child(_class)
	var g := UiGrid.new(); _numbers = g; g.position = Vector2(32, H - low + 28); g.size = Vector2(minf(plate.size.x - 32 - minf(margin, 72.0), 1240.0), low); plate.add_child(g)
	var rows := _definitions()
	for c in 2:
		var b := vbox(4); g.place(b, c * 6, 6)
		for d: Array in rows.slice(c * 5, c * 5 + 5):
			var m := UiMeasure.new(); m.name_key = d[0]; m.set_meta(&"read", d[1]); m.set_meta(&"text", d[2]); var all := PackedFloat32Array()
			for w: WeaponData in Game.weapons.values(): all.append(d[1].call(w))
			m.others = all; m.lo = 0.0; m.hi = d[3] if d.size() > 3 else Array(all).max() * 1.08; b.add_child(m); _measures.append(m)
	_facts.position = g.position; _facts.size = Vector2(minf(g.size.x, 620.0), 200); _facts.right_values = true; _facts.visible = false; plate.add_child(_facts); footer([back_hint(), ["↵", &"UI_EQUIP"]])
	_show(Game.weapons[StringName(state.get("shown", Profile.loadout.primary))])

func _utilities() -> Array[StringName]: return Array(WeaponUtilities.DEFS.keys(), TYPE_STRING_NAME, &"", null)

func _group(v: Control, slot: int, field: String) -> void:
	var list := Game.weapons.values().filter(func(w: WeaponData) -> bool: return w.slot == slot); list.sort_custom(func(a: WeaponData, b: WeaponData) -> bool: return a.mass_kg < b.mass_kg)
	for w: WeaponData in list:
		var i := UiArm.of(w, _row); i.selected = Profile.loadout[field] == String(w.id)
		i.focus_entered.connect(_show.bind(w)); i.pressed.connect(_choose.bind(w, field)); _items[w.id] = i; v.add_child(i)

func _choose(w: WeaponData, field: String) -> void:
	Profile.loadout[field] = String(w.id)
	for o: WeaponData in Game.weapons.values():
		if o.slot == w.slot: _items[o.id].selected = o == w
	Profile.save(); _show(w)

func _choose_utility(u: StringName) -> void:
	Profile.loadout.utility = String(u); Profile.save()
	for o in _utilities(): _items[o].selected = o == u

## Every number is the constant that the device itself works with.
func _show_utility(u: StringName) -> void:
	_desc.text = tr(StringName("UTILDESC_" + String(u).to_upper()))
	if _shown == u: return
	_shown = u; _name.text = tr(StringName("UTIL_" + String(u).to_upper())); _class.text = tr(&"UI_UTILITY"); _table.show_device(u); _numbers.visible = false; _facts.visible = true
	var level := Game.difficulty(StringName(Profile.last.difficulty)); var rows: Array = [[tr(&"STAT_CARRIED").format({level = tr(level.name_key)}), str(level.utilities)], [tr(&"STAT_USE"), "%.1f s" % WeaponUtilities.DEFS[u].time]]
	match u:
		&"flash": rows.append([tr(&"STAT_FUSE"), "%.1f s" % UtilityDevice.FUSE]); rows.append([tr(&"STAT_BLINDS"), "%d m" % UtilityDevice.FLASH_RADIUS])
		&"decoy": rows.append([tr(&"STAT_CALLS"), "%d s" % UtilityDevice.DECOY_SECONDS])
		&"dressing": rows.append([tr(&"STAT_CLOSES"), "%d %%" % WeaponUtilities.HEAL])
	_facts.rows = rows

func _show(w: WeaponData) -> void:
	_desc.text = tr(w.desc_key)
	if _shown == w.id: return
	_numbers.visible = true; _facts.visible = false; _shown = w.id; state.shown = w.id; _name.text = w.display_name; _class.text = tr(w.class_key); _table.show_weapon(w)
	for m in _measures: m.set_reading(m.get_meta(&"read").call(w), m.get_meta(&"text").call(w))

## [name, value on the scale, text]. Every number is read from the weapon that the game really uses.
func _definitions() -> Array:
	return [
		[&"STAT_DAMAGE", func(w: WeaponData) -> float: return w.damage * w.pellets, func(w: WeaponData) -> String: return "%d" % w.damage if w.pellets == 1 else "%d × %d" % [w.pellets, w.damage]],
		[&"STAT_RATE", func(w: WeaponData) -> float: return w.rounds_per_minute, func(w: WeaponData) -> String: return tr(&"UNIT_RPM").format({n = int(w.rounds_per_minute)})],
		[&"STAT_RANGE", func(w: WeaponData) -> float: return w.damage_falloff_start, func(w: WeaponData) -> String: return "%d m" % w.damage_falloff_start],
		[&"STAT_PENETRATION", func(w: WeaponData) -> float: return w.penetration, func(w: WeaponData) -> String: return UiText.percent(w.penetration), 1.0],
		[&"STAT_MAGAZINE", func(w: WeaponData) -> float: return w.magazine, func(w: WeaponData) -> String: return "%d + %d" % [w.magazine, w.magazine * w.spare_magazines]],
		[&"STAT_AIM", func(w: WeaponData) -> float: return w.ads_time, func(w: WeaponData) -> String: return "%.2f s" % w.ads_time],
		[&"STAT_RECOIL", func(w: WeaponData) -> float: return w.camera_climb_deg, func(w: WeaponData) -> String: return "%.2f°" % w.camera_climb_deg],
		[&"STAT_NOISE", func(w: WeaponData) -> float: return w.loudness_m, func(w: WeaponData) -> String: return "%d m" % w.loudness_m],
		[&"STAT_LENGTH", func(w: WeaponData) -> float: return w.length_m, func(w: WeaponData) -> String: return "%d mm" % roundi(w.length_m * 1000.0)],
		[&"STAT_MASS", func(w: WeaponData) -> float: return w.mass_kg, func(w: WeaponData) -> String: return "%.1f kg" % w.mass_kg],
	]

func leave() -> void: Profile.save()
func default_focus() -> Control: return _items.get(StringName(Profile.loadout.primary))
