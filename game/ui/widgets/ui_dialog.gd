class_name UiDialog
extends Control
## A band across the sheet: question on the left, answers on the right. The last answer is the safe one, Escape
## gives it, and it has the focus unless the caller prefers another. The first one is dark red when it ends a mission, so that
## the other is to stay, or erases the records.
signal chosen(index: int)
var _title: StringName
var _body: String
var _buttons: Array
var _band: Control
var _grid: UiGrid
var _settle := 0
var preferred := -1
func setup(title: StringName, body: String, buttons: Array) -> void: _title = title; _body = body; _buttons = buttons; restyle()
func cancel() -> void: AudioDirector.play_ui(&"ui_back"); chosen.emit(_buttons.size() - 1)
func restyle() -> void:
	for c in get_children(): c.queue_free()
	mouse_filter = Control.MOUSE_FILTER_STOP; focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	var full := size if size.x > 0 else get_viewport_rect().size; var shade := ColorRect.new(); shade.color = Color(0, 0, 0, 0.62); shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(shade)
	_band = ColorRect.new(); (_band as ColorRect).color = UiStyle.panel; _band.modulate.a = 0.0; add_child(_band)
	var inner := minf(full.x - (192.0 if full.x >= 1760 else 112.0), 1728.0); var g := UiGrid.new(); _band.add_child(g)
	var left := VBoxContainer.new(); left.add_theme_constant_override(&"separation", 16)
	var t := Label.new(); t.text = _title; t.theme_type_variation = &"Heading"; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; left.add_child(t)
	var b := Label.new(); b.text = _body; b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; b.theme_type_variation = &"Quiet"; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; left.add_child(b)
	g.place(left, 0, 7)
	var right := VBoxContainer.new(); right.add_theme_constant_override(&"separation", 0); g.place(right, 8, 4)
	for i in _buttons.size():
		var it := UiItem.make(_buttons[i], UiItem.Look.PLAIN, &"Item", 52.0); it.warn = i == 0 and (&"UI_STAY" in _buttons or &"STATS_RESET" in _buttons); it.pressed.connect(func() -> void: chosen.emit(i)); right.add_child(it)
		if i == (preferred if preferred >= 0 else _buttons.size() - 1): it.grab_focus.call_deferred()
	g.position = Vector2(roundf((full.x - inner) * 0.5), 48); g.size = Vector2(inner, 10)
	_grid = g; _settle = 2; set_process(true)

## Texts wrap after the first layout pass, so the height of the band is known only then.
func _process(_d: float) -> void:
	_settle -= 1
	if _settle > 0: return
	set_process(false); var full := size; var h := _grid.get_combined_minimum_size().y + 96.0; _grid.size.y = h - 96.0; _band.position = Vector2(0, roundf((full.y - h) * 0.5)); _band.size = Vector2(full.x, h)
	for y: float in [0.0, h - 1.0]:
		var r := UiRule.make(true); r.position = Vector2(0, y); r.size = Vector2(full.x, 1); _band.add_child(r)
	_band.modulate.a = 1.0
