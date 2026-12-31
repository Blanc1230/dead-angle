extends "res://ui/hud/hud_part.gd"
## Physical condition as a thin rule of ten segments. No number: the rule is read at a glance.
const N := 10
var share := 1.0
var _seen := 1.0
func _init() -> void: super(); size = Vector2(N * 24, 34)
func update(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if absf(v - share) < 0.001: return
	if absf(v - _seen) > 0.03 or v < 0.3: _seen = v; wake()
	share = v; queue_redraw()
func urgent() -> bool: return share < 0.3
func _draw() -> void:
	backing(Rect2(-10, -4, size.x + 16, size.y + 8)); put(&"Caps", tr(&"HUD_CONDITION"), Vector2(0, 14), UiStyle.dim.lerp(UiStyle.ink, 0.6)); var low := share < 0.3
	for i in N:
		var f := clampf(share * N - i, 0.0, 1.0); var x := i * 24.0; draw_rect(Rect2(x, 26, 21, UiStyle.thin), UiStyle.line_strong)
		if f > 0.0: bar(Rect2(x, 25, 21.0 * f, 3), UiStyle.danger_ink if low else UiStyle.ink)
	if low: draw_rect(Rect2(-8, 22, 2, 9), UiStyle.danger_ink)
