extends UiScreen
## Loading sheet: real progress from Events.loading_progress, one short note at a time.
const NOTES := 14
var _bar := Control.new()
var _stage: Label
var _share: Label
var _note: Label
var _goal := 0.0
var _at := 0.0
var _next := 0.0
var _i := 0
func build() -> void:
	var c := Game.config; var m: MapInfo = Game.maps[c.map_id]; spread(5, "", &"")
	var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v)
	v.add_child(label(m.time_of_day if not c.training else tr(&"MENU_TRAINING"), &"Data")); v.add_child(gap(16)); v.add_child(label(m.name_key, &"Title", true)); v.add_child(gap(20 * UiStyle.k)); v.add_child(label(m.conditions_key, &"Quiet", true))
	var s := gap(0); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s)
	_note = label("", &"Sub", true); _note.custom_minimum_size.y = 92; _note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; v.add_child(_note); v.add_child(gap(40))
	_bar.custom_minimum_size.y = 6; _bar.draw.connect(func() -> void: _bar.draw_rect(Rect2(0, 3, _bar.size.x, UiStyle.hair), UiStyle.line_strong); _bar.draw_rect(Rect2(0, 2, _bar.size.x * _at, 3), UiStyle.ink)); v.add_child(_bar); v.add_child(gap(12))
	var h := HBoxContainer.new(); _stage = label("", &"Quiet"); _stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _share = label("0 %", &"DataInk"); h.add_child(_stage); h.add_child(_share); v.add_child(h)
	map_plate(plate, c.map_id); _i = randi() % NOTES; _turn()
	Events.loading_progress.connect(_on_progress); footer([["ESC", &"UI_ABORT", on_back]])
func leave() -> void: if Events.loading_progress.is_connected(_on_progress): Events.loading_progress.disconnect(_on_progress)
func _on_progress(f: float, key: StringName) -> void: _goal = maxf(_goal, f); _stage.text = tr(key)
func _turn() -> void:
	_i = (_i + 1) % NOTES; _next = 5.5; var t := String(tr(StringName("NOTE_%02d" % (_i + 1)))); for a: StringName in Settings.ACTIONS: t = t.replace("{%s}" % a, UiStyle.key_label(a))
	_note.text = t
func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0: _turn()
	if _at != _goal: _at = minf(move_toward(_at, _goal, delta * 1.6), _goal); _share.text = UiText.percent(_at); _bar.queue_redraw()
func on_back() -> void: ui.ask(&"ABORT_TITLE", tr(&"ABORT_BODY_BRIEF"), [&"UI_ABORT", &"UI_STAY"], func(i: int) -> void: if i == 0: Game.to_menu())
