extends "res://ui/hud/hud_part.gd"
## Time of the mission and frame rate, for whoever has asked for them. They stay in every configuration.
const LINE := 24.0
var text := "":
	set(v): if v != text: text = v; queue_redraw()
func _init() -> void: super(); size = Vector2(260, 48)
func _draw() -> void:
	if text == "": return
	var rows := text.split("\n"); var w := 0.0
	for r in rows: w = maxf(w, UiControl.measure(&"DataInk", r))
	backing(Rect2(size.x - w - 10, -6, w + 20, rows.size() * LINE + 6.0))
	for i in rows.size(): put(&"DataInk", rows[i], Vector2(size.x - UiControl.measure(&"DataInk", rows[i]), 14.0 + i * LINE), UiStyle.ink)
