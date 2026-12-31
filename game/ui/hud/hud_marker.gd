extends "res://ui/hud/hud_part.gd"
## Where the objective is: a small open square over the place, its distance, and an arrow when it lies on
## another storey. It leaves the middle of the view free and disappears when the player stands in front of it.
const NEAR := 2.5                    ## metres at which the place speaks for itself
const EDGE := Vector2(96, 120)
var at := Vector2.ZERO
var shown := false
var text := ""
var _place := 0.0                    ## eased presence, so that turning does not make it blink

func _init() -> void: super(); set_anchors_preset(Control.PRESET_FULL_RECT)
func clear() -> void: shown = false; _place = 0.0

## `project` maps a world point to the screen, including the distortion of the lens.
func track(target: Variant, cam: Camera3D, project: Callable, delta: float) -> void:
	var want := 0.0
	if target is Vector3 and cam:
		var p: Vector3 = target; var from := cam.global_position; var far := from.distance_to(p); var rise := p.y + 1.0 - from.y
		if far > NEAR and not cam.is_position_behind(p + Vector3.UP * 1.1):
			var s: Vector2 = project.call(p + Vector3.UP * 1.1); var room := Rect2(EDGE, size - EDGE * 2.0)
			if room.has_point(s):
				at = s; want = smoothstep(NEAR, NEAR + 2.0, far) * lerpf(0.25, 1.0, smoothstep(40.0, 150.0, s.distance_to(size * 0.5)))
				text = "%d m%s" % [roundi(far), " ↑" if rise > 2.0 else " ↓" if rise < -2.6 else ""]
	_place = move_toward(_place, want, delta * 4.0); shown = _place > 0.01
	if shown or visible: queue_redraw()

func _draw() -> void:
	if not shown: return
	var c := at.round(); var col := Color(UiStyle.ink, 0.86 * _place); var r := Rect2(c - Vector2(5, 5), Vector2(10, 10))
	if not UiStyle.contrast: draw_texture_rect(_feather(), Rect2(c + Vector2(-46, -20), Vector2(92, 62)), false, Color(0, 0, 0, 0.4 * _place))
	else: draw_rect(Rect2(c + Vector2(-36, -12), Vector2(72, 46)), Color(0, 0, 0, 0.8 * _place))
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.45 * _place), false, 1.0); UiStyle.frame(self, r, col); draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color(UiStyle.focus, _place))
	put(&"DataInk", text, c + Vector2(-UiControl.measure(&"DataInk", text) * 0.5, 26), col)
