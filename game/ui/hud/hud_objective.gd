extends "res://ui/hud/hud_part.gd"
## Current objective, where it is, and the wave state. Appears on change and leaves again.
var text := ""
var done := 0
var total := 0
var target: Variant = null
var wave := ""
var place := ""
var keys := PackedStringArray()      ## keys named by a training step, drawn as caps
var _wave_seen := ""
var _whole := ""
var _key: StringName = &""
var _count := []                     ## what set_wave was told last
func _init() -> void: super(); size = Vector2(560, 90); hold = 8.0
func set_objective(key: StringName, d: int, t: int, position: Variant) -> void:
	var same := _whole == tr(key); _key = key; done = d; total = t; target = position; _write()
	if not same or t > 0: wake()
func _write() -> void:
	_whole = tr(_key); text = _whole; keys.clear()
	if Game.config and Game.config.training: _split_keys()
## The same things in another language. Nothing has happened in the mission, so nothing comes back on the screen for it.
func translate() -> void: _write(); wave = _wave_line(); queue_redraw()
## A new mission does not know the assaults of the last one.
func clear() -> void: wave = ""; _count.clear(); _wave_seen = ""; queue_redraw()
## Training steps end with ": key / key". The names of keys must be found at a glance, so they get frames.
func _split_keys() -> void:
	for sep: String in [": ", "："]:
		var i := text.rfind(sep)
		if i > 0: keys = text.substr(i + sep.length()).split(" / ", false); text = text.left(i); return

func set_wave(n: int, t: int, resting: bool, seconds: float) -> void:
	_count = [n, t, resting, seconds]; var s := _wave_line()
	if s == wave: return
	wave = s; queue_redraw()
	if not resting or _wave_seen != str(n) or seconds <= 5.0: _wave_seen = str(n); wake()
func _wave_line() -> String:
	if _count.is_empty(): return ""
	var of := {n = _count[0], t = _count[1], s = ceili(_count[3])}; return tr(&"HUD_WAVE_REST" if _count[2] else (&"HUD_WAVE" if of.t > 0 else &"HUD_WAVE_ENDLESS")).format(of)
## Room and distance instead of a floating marker.
func locate(eye: Vector3) -> void:
	var p := ""
	if target is Vector3:
		var r: RoomVolume = Game.map.room_at(target + Vector3.UP) if Game.map else null; p = "%d m" % roundi(eye.distance_to(target)) + (" ↑" if target.y + 1.0 - eye.y > 2.0 else " ↓" if target.y + 1.0 - eye.y < -2.6 else "")
		if r and r.name_key != &"": p = tr(r.name_key) + "  " + p
	if p != place: place = p; queue_redraw()
func _draw() -> void:
	var y := 14.0; var lines := 50.0 * float(text != "") + 42.0 * float(not keys.is_empty()) + 24.0 * float(place != "") + 24.0 * float(wave != "")
	if lines > 0.0: backing(Rect2(-10, -6, maxf(maxf(UiControl.measure(&"Item", text), UiControl.measure(&"DataInk", place)), 160.0) + 24, lines + 2.0))
	if text != "":
		put(&"Caps", tr(&"HUD_OBJECTIVE") + ("  %d / %d" % [done, total] if total > 0 else ""), Vector2(0, y), UiStyle.dim.lerp(UiStyle.ink, 0.6)); put(&"Item", text, Vector2(0, y + 26), UiStyle.ink); y += 50.0
	if not keys.is_empty():
		var x := 0.0; y += 2.0
		for k in keys:
			var w := UiControl.measure(&"DataInk", k) + 16.0; draw_rect(Rect2(x, y - 14, w, 28), Color(0, 0, 0, 0.45)); UiStyle.frame(self, Rect2(x, y - 14, w, 28), UiStyle.ink); put(&"DataInk", k, Vector2(x + 8, y - 14 + UiStyle.baseline(28, 15)), UiStyle.ink); x += w + 8.0
		y += 40.0
	if place != "": put(&"DataInk", place, Vector2(0, y), UiStyle.ink); y += 24.0
	if wave != "": put(&"DataInk", wave, Vector2(0, y), UiStyle.ink)
