class_name UiRecords
extends Control
## Best results as a drawing schedule. Empty fields stay empty.
const LEVELS: Array[StringName] = [&"recruit", &"regular", &"professional", &"veteran", &"realism"]
const ROW := 38.0
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; custom_minimum_size.y = ROW * (1 + 9) + 1
func _x(i: int) -> float: return roundf(size.x * (0.40 + 0.12 * i))
func needed_width() -> float:
	var w := 0.0
	for l in LEVELS: w = maxf(w, UiControl.measure(&"Caps", tr((Game.difficulties[l] as DifficultyData).name_key)) / 0.115)
	return w
func _draw() -> void:
	var b := UiStyle.baseline(ROW, 16); var caps := UiStyle.font_of(&"Caps"); var cs := UiStyle.size_of(&"Caps")
	for i in LEVELS.size(): draw_string(caps, Vector2(_x(i), b), UiStyle.upper(&"Caps", tr((Game.difficulties[LEVELS[i]] as DifficultyData).name_key)), HORIZONTAL_ALIGNMENT_LEFT, -1, cs, UiStyle.dim)
	draw_rect(Rect2(0, ROW, size.x, UiStyle.hair), UiStyle.line_strong); var r := 1
	for m: MapInfo in Game.sorted_maps():
		for j in MissionConfig.MODES.size():
			var mode := MissionConfig.MODES[j]; var y := r * ROW
			if j == 0: draw_string(UiStyle.font_of(&"Item"), Vector2(0, y + b), UiStyle.upper(&"Title", tr(m.name_key)), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Item"), UiStyle.ink)
			draw_string(UiStyle.font_of(&"Item"), Vector2(roundf(size.x * 0.21), y + b), tr(StringName("MODE_" + String(mode).to_upper())), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Item"), UiStyle.dim)
			for i in LEVELS.size():
				var rec := Profile.best(m.id, mode, LEVELS[i])
				if rec.is_empty(): draw_rect(Rect2(_x(i), y + ROW * 0.5, 8, UiStyle.thin), UiStyle.line_strong); continue
				draw_string(UiStyle.font_of(&"Item"), Vector2(_x(i), y + b), str(rec.grade), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Item"), UiStyle.ink)
				draw_string(UiStyle.font_of(&"Data"), Vector2(_x(i) + 26, y + b), UiText.clock(rec.time), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Data"), UiStyle.dim)
			r += 1; draw_rect(Rect2(0 if j == 2 else roundf(size.x * 0.21), r * ROW, size.x if j == 2 else size.x - roundf(size.x * 0.21), UiStyle.hair), UiStyle.line_strong if j == 2 else UiStyle.line)
