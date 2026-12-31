class_name UiMeasure
extends Control
## One measured property on a common scale: the current item is the heavy mark, the others stay as fine
## ticks, so the comparison is honest and exact.
var name_key: StringName
var value := 0.0
var others := PackedFloat32Array()
var lo := 0.0
var hi := 1.0
var text := ""
var _shown := 0.0
var _tween: Tween
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
func _get_minimum_size() -> Vector2: return Vector2(0, 46)
func needed_width() -> float: return UiControl.measure(&"Caps", tr(name_key)) + 16.0 + UiControl.measure(&"DataInk", text)
func set_reading(v: float, t: String) -> void:
	text = t
	if _tween: _tween.kill()
	if Settings.get_value(&"access/reduced_motion") or not is_inside_tree(): value = v; _shown = v; queue_redraw(); return
	value = v; _tween = create_tween(); _tween.tween_method(func(x: float) -> void: _shown = x; queue_redraw(), _shown, v, UiStyle.T_PAGE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func _at(v: float) -> float: return roundf((size.x - 3.0) * clampf((v - lo) / maxf(hi - lo, 0.0001), 0.0, 1.0))
func _draw() -> void:
	var b := 17.0; draw_string(UiStyle.font_of(&"Caps"), Vector2(0, b), UiStyle.upper(&"Caps", tr(name_key)), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Caps"), UiStyle.dim)
	draw_string(UiStyle.font_of(&"DataInk"), Vector2(size.x - UiControl.measure(&"DataInk", text), b), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"DataInk"), UiStyle.ink)
	draw_rect(Rect2(0, 32, size.x, UiStyle.hair), UiStyle.line_strong)
	for o in others: draw_rect(Rect2(_at(o) + 1, 28, UiStyle.thin, 9), UiStyle.dim)
	var x := _at(_shown); draw_rect(Rect2(0, 32, x, 2), UiStyle.ink); draw_rect(Rect2(x, 25, 3, 15), UiStyle.ink)
