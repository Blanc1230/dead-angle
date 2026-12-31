class_name UiRule
extends Control
## Hairline, exactly one logical pixel, optionally with a heavier start like a drawing-sheet heading.
var strong := false
var lead := 0.0
static func make(is_strong := false, lead_width := 0.0) -> UiRule:
	var r := UiRule.new(); r.strong = is_strong; r.lead = lead_width; r.custom_minimum_size.y = 3 if lead_width > 0 else 1; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, UiStyle.hair), UiStyle.line_strong if strong else UiStyle.line)
	if lead > 0.0: draw_rect(Rect2(0, 0, lead, 3), UiStyle.ink)
