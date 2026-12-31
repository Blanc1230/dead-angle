extends "res://ui/hud/hud_part.gd"
## What a person would know: how many magazines are left and, a moment after the last shot, how full the
## seated one feels. The reading lags on purpose; an empty weapon is known at once.
const CHECK := 0.75
var data: WeaponData
var rounds := 0
var spare := 0
var known := 0                       ## last checked number of rounds
var mode := 0
var utility: StringName = &""
var utility_count := 0
var show_ammo := true
var show_equipment := true
var _since := 9.0

func _init() -> void: super(); size = Vector2(300, 92)
func set_weapon(w: WeaponData) -> void: data = w; mode = int(w.modes[0]) if w and not w.modes.is_empty() else 0; known = -1; wake()
func set_ammo(r: int, s: int) -> void:
	if r < rounds and r > 0: _since = 0.0
	elif r != rounds or known < 0: _since = CHECK
	if s != spare or r == 0 or known < 0: wake()
	rounds = r; spare = s
	if r == 0 or _since >= CHECK: known = r
	queue_redraw()
func set_mode(m: int) -> void: mode = m; wake()
func set_utility(id: StringName, n: int) -> void: utility = id; utility_count = n; wake()
func low() -> bool: return data != null and rounds <= maxi(int(data.magazine * 0.25), 1)
func urgent() -> bool: return data != null and rounds == 0
func tick(delta: float) -> void:
	_since += delta
	if _since >= CHECK and known != rounds: known = rounds; wake()

func _draw() -> void:
	if data == null: return
	var w := size.x; backing(Rect2(-10, -8, w + 20, size.y + 12)); var x := w
	if show_ammo:
		var stale := known != rounds; var c := UiStyle.danger_ink if known <= maxi(int(data.magazine * 0.25), 1) else UiStyle.ink
		var text := "%02d" % known; x -= UiControl.measure(&"DataInk", text); put(&"DataInk", text, Vector2(x, 26), Color(c, 0.62) if stale else c); x -= 20.0
		if data.per_shell_reload:                    # single rounds instead of magazines
			for i in mini(spare, 24): bar(Rect2(x - 2 - (i % 12) * 5, 8 + (i / 12) * 11, 2, 8), UiStyle.ink)
			x -= mini(spare, 12) * 5 + 10
		else:
			bar(Rect2(x - 7, 4, 7, 24), Color(UiStyle.ink, 0.22)); var h := 24.0 * known / maxf(data.magazine, 1); bar(Rect2(x - 7, 28 - h, 7, h), Color(c, 0.62) if stale else c); x -= 15.0
			var full := spare / maxi(data.magazine, 1); var part := float(spare % maxi(data.magazine, 1)) / maxf(data.magazine, 1)
			for i in full + int(part > 0.0):
				var f := 1.0 if i < full else part; draw_rect(Rect2(x - 5, 12, 5, 16), Color(UiStyle.ink, 0.2)); bar(Rect2(x - 5, 12 + 16 * (1.0 - f), 5, 16 * f), Color(UiStyle.ink, 0.72)); x -= 9.0
	if show_equipment:
		draw_rect(Rect2(w - 220, 38, 220, UiStyle.hair), UiStyle.line_strong)
		var m := tr([&"FIRE_SEMI", &"FIRE_AUTO", &"FIRE_BURST", &"FIRE_PUMP"][clampi(mode, 0, 3)]); var mx := w - UiControl.measure(&"Caps", m); put(&"Caps", m, Vector2(mx, 58), UiStyle.ink)
		put(&"Caps", data.display_name, Vector2(mx - 16 - UiControl.measure(&"Caps", data.display_name), 58), UiStyle.dim.lerp(UiStyle.ink, 0.6))
		if utility != &"":
			var u := "%s  %d" % [tr(StringName("UTIL_" + String(utility).to_upper())), utility_count]; put(&"Caps", u, Vector2(w - UiControl.measure(&"Caps", u), 82), UiStyle.ink if utility_count > 0 else Color(UiStyle.dim, 0.6))
