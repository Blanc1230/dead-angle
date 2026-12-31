class_name UiScorePart
extends Control
## One line of the evaluation: measured value, points and, when it is known, the share of the possible points. A full bar is green.
var _p := {}
func setup(p: Dictionary) -> void: _p = {key = &"", value = "", unit = &"", points = 0, max = 0}.merged(p, true); custom_minimum_size.y = 60; mouse_filter = Control.MOUSE_FILTER_IGNORE
func _value() -> String:
	match StringName(_p.unit):
		&"percent": return UiText.percent(_p.value)
		&"time": return UiText.clock(_p.value)
		&"health": return "−%d" % roundi(_p.value)
	return str(_p.value)
func needed_width() -> float: return UiControl.measure(&"Item", tr(_p.key)) + 24.0 + UiControl.measure(&"Data", _value()) + 130.0
func _draw() -> void:
	var b := 27.0; var pts := "%d / %d" % [_p.points, _p.max] if _p.max > 0 else "%+d" % _p.points; draw_string(UiStyle.font_of(&"Item"), Vector2(0, b), tr(_p.key), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Item"), UiStyle.ink)
	draw_string(UiStyle.font_of(&"DataInk"), Vector2(size.x - UiControl.measure(&"DataInk", pts), b), pts, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"DataInk"), UiStyle.ink)
	draw_string(UiStyle.font_of(&"Data"), Vector2(size.x - 124 - UiControl.measure(&"Data", _value()), b), _value(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Data"), UiStyle.dim)
	draw_rect(Rect2(0, 44, size.x, UiStyle.hair), UiStyle.line_strong)
	if _p.max > 0: var share := clampf(float(_p.points) / maxf(_p.max, 1), 0, 1); draw_rect(Rect2(0, 43, size.x * share, 3), UiStyle.good if share >= 1.0 else UiStyle.ink)
