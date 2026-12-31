class_name UiBinding
extends UiControl
## Row of one action and its key. The settings screen runs the capture.
var action: StringName
var waiting := false:
	set(v): waiting = v; queue_redraw()
var row := 42.0
func _ready() -> void: accessibility_name = "%s, %s" % [_name(), UiStyle.key_label(action)]
func _get_minimum_size() -> Vector2: return Vector2(0, row)
func _name() -> String: return tr(StringName("ACT_" + String(action).to_upper()))
func needed_width() -> float: return measure(&"Item", _name()) + 24.0 + maxf(measure(&"DataInk", UiStyle.key_label(action)) + 24.0, measure(&"Item", tr(&"BIND_WAIT")))
func _pressed() -> void: AudioDirector.play_ui(&"ui_select")
func _draw() -> void:
	var b := UiStyle.baseline(size.y, UiStyle.size_of(&"Item")); put(&"Item", _name(), 0, b, UiStyle.dim.lerp(UiStyle.ink, 0.55 + 0.45 * heat))
	if waiting: put(&"Item", tr(&"BIND_WAIT"), size.x - measure(&"Item", tr(&"BIND_WAIT")), b, UiStyle.focus)
	else:
		var free: bool = (Settings.bindings[action] as Array).is_empty(); var t := UiStyle.key_label(action); var w := maxf(measure(&"DataInk", t) + 24.0, 40.0); var x := size.x - w
		UiStyle.frame(self, Rect2(x, 7, w, size.y - 15), UiStyle.danger_ink if free else UiStyle.line_strong.lerp(UiStyle.focus, heat)); put(&"DataInk", t, x + (w - measure(&"DataInk", t)) * 0.5, b - 1.0, UiStyle.ink)
	draw_rect(Rect2(0, size.y - 1, size.x, UiStyle.hair), UiStyle.line)
	if heat > 0.0: draw_rect(Rect2(0, size.y - 2, size.x * heat, UiStyle.bold), UiStyle.focus)
