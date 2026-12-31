extends "res://ui/hud/hud_part.gd"
## Middle of the screen: crosshair, direction of incoming fire, interaction prompt and hold progress.
var cross := true                    ## crosshair permitted by settings and difficulty
var dot_only := false
var direction := true
var spread_px := 24.0
var aim := 0.0
var prompt := ""
var key_only := false
var progress := 0.0
var at := Vector2(-1, -1)              ## where the bore points; it leaves the middle in the body camera
var hint := ""                       ## something the body could do here, quieter than a prompt
var low := 0.0                       ## height of prompt and hint, above the subtitles when these are tall
var _hint_a := 0.0
var _hint_last := ""
var _p := 0.0
var _hits: Array = []                ## [world position, age]
var _prompt_a := 0.0
var _last := ""
func _init() -> void: super(); set_anchors_preset(Control.PRESET_FULL_RECT)
func add_hit(from: Vector3) -> void:
	for h: Array in _hits: if h[0].distance_to(from) < 1.0: h[1] = 0.0; return
	_hits.append([from, 0.0])
func clear() -> void: _hits.clear(); prompt = ""; hint = ""; _hint_a = 0.0; progress = 0.0; _prompt_a = 0.0
func tick(delta: float) -> void:
	for h: Array in _hits: h[1] += delta
	_hits = _hits.filter(func(h: Array) -> bool: return h[1] < 1.4)
	if prompt != "": _last = prompt
	if hint != "": _hint_last = hint
	_hint_a = move_toward(_hint_a, 1.0 if hint != "" and prompt == "" else 0.0, delta / 0.16)
	_prompt_a = move_toward(_prompt_a, 1.0 if prompt != "" else 0.0, delta / 0.12); _p = progress if progress > _p else move_toward(_p, progress, delta * 4.0); queue_redraw()

func _draw() -> void:
	low = roundf(minf(size.y * 0.67, hud.subtitles.top() - 48.0))
	var mid := (size * 0.5).round(); var c := at.round() if at.x >= 0.0 else mid; var a := clampf(1.0 - aim * 2.2, 0.0, 1.0) * (0.86 if cross else 0.0)
	if a > 0.0:
		var col := Color(UiStyle.ink, a)
		if dot_only: bar(Rect2(c - Vector2.ONE, Vector2(2, 2)), col)
		else:
			var g := roundf(maxf(spread_px, 5.0)); var l := 8.0
			bar(Rect2(c.x - g - l, c.y - 1, l, 2), col); bar(Rect2(c.x + g, c.y - 1, l, 2), col); bar(Rect2(c.x - 1, c.y - g - l, 2, l), col); bar(Rect2(c.x - 1, c.y + g, 2, l), col)
	if direction and not _hits.is_empty() and hud.eye != null:
		var t: Transform3D = hud.eye
		for h: Array in _hits:
			var v: Vector3 = t.basis.inverse() * (h[0] - t.origin); var ang := atan2(v.x, -v.z) - PI * 0.5; var f := 1.0 - smoothstep(0.5, 1.4, h[1]); var r := size.y * 0.145
			draw_arc(mid, r, ang - 0.30, ang + 0.30, 20, Color(0, 0, 0, 0.45 * f), 6.0, true); draw_arc(mid, r, ang - 0.29, ang + 0.29, 20, Color(UiStyle.danger_ink, f), 3.0, true)
	if _prompt_a > 0.0:
		var key := UiStyle.key_label(&"interact"); var kw := UiControl.measure(&"DataInk", key) + 16.0; var text := "" if key_only else _last; var tw := UiControl.measure(&"Item", text); var w := kw + (12.0 + tw if text != "" else 0.0)
		var o := Vector2(roundf(mid.x - w * 0.5), low); var pc := Color(UiStyle.ink, _prompt_a)
		if UiStyle.contrast: draw_rect(Rect2(o - Vector2(12, 8), Vector2(w + 24, 48)), Color(0, 0, 0, 0.82 * _prompt_a))
		elif text != "": draw_rect(Rect2(o + Vector2(kw, 0), Vector2(w - kw + 12, 28)), Color(0, 0, 0, 0.34 * _prompt_a))
		draw_rect(Rect2(o, Vector2(kw, 28)), Color(0, 0, 0, 0.55 * _prompt_a)); UiStyle.frame(self, Rect2(o, Vector2(kw, 28)), pc); put(&"DataInk", key, o + Vector2(8, UiStyle.baseline(28, 15)), pc)
		if text != "": put(&"Item", text, o + Vector2(kw + 12, UiStyle.baseline(28, 18)), pc)
		if _p > 0.0: draw_rect(Rect2(o + Vector2(0, 36), Vector2(w, UiStyle.thin)), Color(UiStyle.line_strong, _prompt_a * 0.6)); bar(Rect2(o + Vector2(0, 35), Vector2(w * _p, 3)), pc)
	if _hint_a > 0.0 and _prompt_a <= 0.0:
		var key := UiStyle.key_label(&"vault"); var kw := UiControl.measure(&"Data", key) + 14.0; var w := kw + 10.0 + UiControl.measure(&"Caps", _hint_last); var o := Vector2(roundf(mid.x - w * 0.5), low); var hc := Color(UiStyle.ink, 0.72 * _hint_a)
		if UiStyle.contrast: draw_rect(Rect2(o - Vector2(12, 8), Vector2(w + 24, 40)), Color(0, 0, 0, 0.82 * _hint_a)); hc.a = _hint_a
		draw_rect(Rect2(o, Vector2(kw, 24)), Color(0, 0, 0, 0.35 * _hint_a)); UiStyle.frame(self, Rect2(o, Vector2(kw, 24)), hc); put(&"Data", key, o + Vector2(7, UiStyle.baseline(24, 15)), hc); put(&"Caps", _hint_last, o + Vector2(kw + 10, UiStyle.baseline(24, 14)), hc)
