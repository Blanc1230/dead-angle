extends "res://ui/hud/hud_part.gd"
## Spoken lines with their speaker, and sounds in words. A bar on the left or right edge tells the side a line came from;
## it is red for everything that may be an opponent and light for a device of the player.
const LINES := 3
var enabled := true
var letter := 1.0                    ## size factor and darkness of the field, from the settings
var backing_alpha := 0.6
var _lines: Array = []               ## {speaker, text, left, side, sound, own}, side: -1 left, 1 right, 2 both
var _top := 0.0
func _init() -> void: super(); set_anchors_preset(Control.PRESET_FULL_RECT)
## Upper edge of the lines on the screen. The prompt of the use key stands above it.
func top() -> float: return _top if visible and not _lines.is_empty() else INF
## The same line again only renews the one on the screen. Speech takes the place of a sound, never the other way round.
## Returns false when there was no room.
func say(speaker: String, text: String, seconds: float, side := 0, sound := false, own := false) -> bool:
	if not enabled or text == "": return false
	queue_redraw()
	for l: Dictionary in _lines:
		if l.text == text and l.speaker == speaker: l.left = seconds; l.side = side if l.side in [0, side] else (l.side if side == 0 else 2); return true
	if _lines.size() >= (LINES if size.y > 900.0 else LINES - 1):
		var i := _lines.find_custom(func(l: Dictionary) -> bool: return l.sound)
		if i < 0 and sound: return false
		_lines.remove_at(maxi(i, 0))
	_lines.append({speaker = speaker, text = text, left = seconds, side = side, sound = sound, own = own}); return true
func clear() -> void: _lines.clear(); queue_redraw()
func tick(delta: float) -> void:
	var n := _lines.size()
	for l: Dictionary in _lines: l.left -= delta
	_lines = _lines.filter(func(l: Dictionary) -> bool: return l.left > 0.0)
	if n != _lines.size(): queue_redraw()
## Crosshair and prompt keep their room. When large lines need more than is left, a sound gives way before speech and the older before the newer.
func _fitting(f: Font, s: int, most: float) -> Array:
	var out := _lines.duplicate(); var tall := func(sum: float, l: Dictionary) -> float: return sum + 14.0 + f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, most - (f.get_string_size(l.speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + 14.0 * letter if l.speaker != "" else 0.0), s).y
	while out.size() > 1 and out.reduce(tall, 0.0) > size.y * 0.5 - 192.0: out.remove_at(maxi(out.find_custom(func(l: Dictionary) -> bool: return l.sound), 0))
	return out
func _draw() -> void:
	var k := letter; var s := roundi(20 * k); var f := UiStyle.face("sans", 420, s); var y := size.y - 116.0; var most := minf(size.x * 0.62, 980.0 * maxf(k, 1.0))
	var back := 0.92 if UiStyle.contrast else backing_alpha; var edge := Color(0, 0, 0, 0.75 * clampf(1.4 - back * 1.6, 0.0, 1.0))      # without a backing the letters need an edge
	var lines := _fitting(f, s, most)
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]; var name: String = l.speaker; var sw := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + 14.0 * k if name != "" else 0.0
		var room := most - sw; var ts := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, room, s); var one := ts.x <= room and ts.y < s * 2.2; var w := sw + (ts.x if one else room); var h := ts.y + 10.0; y -= h + 4.0; _top = y
		var x := roundf((size.x - w) * 0.5); var asc := f.get_ascent(s)
		var mark := UiStyle.ink if l.own else UiStyle.danger_ink; draw_rect(Rect2(x - 14, y, w + 28, h), Color(0, 0, 0, back))
		if l.side in [-1, 2]: draw_rect(Rect2(x - 14, y, 3, h), mark)
		if l.side >= 1: draw_rect(Rect2(x + w + 11, y, 3, h), mark)
		if edge.a > 0.0:
			if name != "": draw_string_outline(f, Vector2(x, y + 5 + asc), name, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 6, edge)
			draw_multiline_string_outline(f, Vector2(x + sw, y + 5 + asc), l.text, HORIZONTAL_ALIGNMENT_LEFT, room, s, -1, 6, edge)
		if name != "": draw_string(f, Vector2(x, y + 5 + asc), name, HORIZONTAL_ALIGNMENT_LEFT, -1, s, UiStyle.dim.lerp(UiStyle.ink, 0.25))
		draw_multiline_string(f, Vector2(x + sw, y + 5 + asc), l.text, HORIZONTAL_ALIGNMENT_LEFT, room, s, -1, UiStyle.ink)
