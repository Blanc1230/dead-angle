class_name UiControl
extends BaseButton
## Base of every focusable interface element: one shared highlight for mouse and keyboard, sounds,
## a short focus fade and text that is drawn on exact baselines.
var note_key: StringName = &""       ## one-line explanation shown by the screen while focused
var heat := 0.0                      ## 0 idle .. 1 focused, animated
var _tween: Tween
static var mouse_moved_at := 0       ## set by UiRoot; a list scrolling under a resting mouse must not steal the focus

func _init() -> void:
	focus_mode = Control.FOCUS_ALL; mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	mouse_entered.connect(func() -> void: if not disabled and focus_mode != Control.FOCUS_NONE and Time.get_ticks_msec() - mouse_moved_at < 150 and not has_focus() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): grab_focus())
	focus_entered.connect(func() -> void: AudioDirector.play_ui(&"ui_move"); _warm(1.0))
	focus_exited.connect(_warm.bind(0.0))

func _warm(to: float) -> void:
	if _tween: _tween.kill()
	if not is_inside_tree() or Settings.get_value(&"access/reduced_motion"): heat = to; queue_redraw(); return
	_tween = create_tween(); _tween.tween_method(func(v: float) -> void: heat = v; queue_redraw(), heat, to, UiStyle.T_FAST)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED: update_minimum_size(); queue_redraw()

func put(role: StringName, text: String, x: float, base: float, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(UiStyle.font_of(role), Vector2(roundf(x), base), UiStyle.upper(role, text), align, width, UiStyle.size_of(role), color)

static func measure(role: StringName, text: String) -> float:
	return UiStyle.font_of(role).get_string_size(UiStyle.upper(role, text), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(role)).x

## Width this control needs so that nothing is cut; the layout test compares it with size.x.
func needed_width() -> float: return 0.0
