class_name UiHint
extends UiControl
## Key hint in the footer; also a mouse target, so nothing needs the keyboard.
var key := ""
var text_key: StringName
func _init() -> void: super(); focus_mode = Control.FOCUS_NONE; mouse_entered.connect(_warm.bind(1.0)); mouse_exited.connect(_warm.bind(0.0))
func _pressed() -> void: AudioDirector.play_ui(&"ui_select")
const RETURN := "↵"                   ## no typeface of the game has this sign, so it is drawn
func _key_width() -> float: return 30.0 if key == RETURN else measure(&"Data", key) + 14.0
func needed_width() -> float: return _key_width() + 10.0 + measure(&"Caps", tr(text_key))
func _get_minimum_size() -> Vector2: return Vector2(ceilf(needed_width()), 28)
func _draw() -> void:
	var b := UiStyle.baseline(size.y, UiStyle.size_of(&"Data")); var c := UiStyle.dim.lerp(UiStyle.ink, heat)
	UiStyle.frame(self, Rect2(0, 2, _key_width(), 24), UiStyle.line_strong.lerp(UiStyle.ink, heat))
	if key == RETURN: draw_polyline(PackedVector2Array([Vector2(21, 9), Vector2(21, 15), Vector2(9.5, 15)]), c, UiStyle.hair); draw_polyline(PackedVector2Array([Vector2(13, 11.5), Vector2(9.5, 15), Vector2(13, 18.5)]), c, UiStyle.hair)
	else: put(&"Data", key, 7, b, c)
	put(&"Caps", tr(text_key), _key_width() + 10.0, b, c)
