class_name UiFacts
extends Control
## Table of label / value rows on hairlines. Rows: [label text, value text, optional state &"warn"|&"best"].
var rows: Array = []:
	set(v): rows = v; update_minimum_size(); queue_redraw()
var row := 34.0
var split := 0.5
var right_values := false
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
func _get_minimum_size() -> Vector2: return Vector2(0, rows.size() * row + 1)
func needed_width() -> float:
	var w := 0.0
	for r: Array in rows:
		var a := UiControl.measure(&"Caps", r[0]) + 12.0; var b := UiControl.measure(&"DataInk", r[1])
		w = maxf(w, a + b if right_values else maxf(a / split, b / (1.0 - split)))
	return w
func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, UiStyle.hair), UiStyle.line)
	for i in rows.size():
		var r: Array = rows[i]; var y := i * row; var b := y + UiStyle.baseline(row, UiStyle.size_of(&"DataInk")); var state: StringName = r[2] if r.size() > 2 else &""
		draw_string(UiStyle.font_of(&"Caps"), Vector2(0, b), UiStyle.upper(&"Caps", r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Caps"), UiStyle.dim)
		var x := size.x - UiControl.measure(&"DataInk", r[1]) if right_values else roundf(size.x * split)
		draw_string(UiStyle.font_of(&"DataInk"), Vector2(x, b), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"DataInk"), UiStyle.ink)
		if state == &"warn": draw_rect(Rect2(x - 14, y + row * 0.5 - 6, 4, 12), UiStyle.danger_ink)
		draw_rect(Rect2(0, y + row, size.x, UiStyle.hair), UiStyle.line)
