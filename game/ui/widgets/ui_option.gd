class_name UiOption
extends UiControl
## One adjustable value: a named row with either a scale (float, int) or a set of positions (enum, bool).
## Left and right change it, Enter steps an enumeration, the mouse drags the scale or clicks a position.
signal edited(value: Variant)        ## while changing
signal committed(value: Variant)     ## when the change is final (key press or mouse release)
var key: StringName
var name_key: StringName
var kind := "float"
var options: Array = []              ## enum values
var labels: Array = []               ## already translated enum labels
var lo := 0.0
var hi := 1.0
var step := 0.01
var home: Variant                    ## default value, shown as a small notch
var format: Callable                 ## value -> String
var value: Variant:
	set(v): value = v; accessibility_name = "%s, %s" % [tr(name_key), value_text() if is_inside_tree() else ""]; queue_redraw()
var row := 44.0
var split := 0.46                    ## share of the width used by the name
var value_width := 104.0
var _drag := false
var _marks_x := INF
var _marks_step := 1.0

func _init() -> void:
	super(); button_mask = 0

func _get_minimum_size() -> Vector2: return Vector2(0, row)
func _x0() -> float: return roundf(size.x * split)
func _is_scale() -> bool: return kind in ["float", "int"]
func _index() -> int: return maxi(options.find(value), 0) if kind == "enum" else int(bool(value))
func _count() -> int: return options.size() if kind == "enum" else 2
func value_text() -> String:
	if format.is_valid(): return format.call(value)
	if kind == "enum": return str(labels[_index()]) if _index() < labels.size() else str(value)
	if kind == "bool": return tr(&"UI_ON") if value else tr(&"UI_OFF")
	return str(value)

func needed_width() -> float:
	var widest := 0.0
	if _is_scale(): widest = maxf(value_width, measure(&"DataInk", value_text())) + 120.0
	else:
		var all: Array = labels if kind == "enum" else [tr(&"UI_ON"), tr(&"UI_OFF")]
		for l: Variant in all: widest = maxf(widest, measure(&"Item", str(l)) + 72.0)
	return maxf((measure(&"Item", tr(name_key)) + 16.0) / split, widest / (1.0 - split))

func _draw() -> void:
	var b := UiStyle.baseline(size.y, UiStyle.size_of(&"Item")); var x := _x0(); var c := UiStyle.ink if not disabled else UiStyle.faint
	put(&"Item", tr(name_key), 0, b, UiStyle.dim.lerp(c, 0.55 + 0.45 * heat))
	var mark := c.lerp(UiStyle.focus, heat); var mid := roundf(size.y * 0.5)
	if _is_scale():
		var w := size.x - x - value_width; var at := func(v: float) -> float: return roundf(x + w * clampf((v - lo) / maxf(hi - lo, 0.0001), 0.0, 1.0))
		draw_rect(Rect2(x, mid, w, UiStyle.hair), UiStyle.line_strong)
		if home != null: draw_rect(Rect2(at.call(float(home)), mid - 4, UiStyle.thin, 9), UiStyle.dim)
		var p: float = at.call(float(value)); draw_rect(Rect2(x, mid - 0.5, p - x, 2), c); draw_rect(Rect2(p - 2, mid - 8, 4, 17), mark)
		put(&"DataInk", value_text(), size.x - measure(&"DataInk", value_text()), b, c)
	else:
		var n := _count(); var i := _index(); var w := size.x - x; put(&"Item", value_text(), x, b, c)
		var seg := minf(18.0, (w - 60.0) / n - 3.0) if n > 6 else 18.0; var sx := size.x - n * (seg + 3.0) + 3.0
		if measure(&"Item", value_text()) + 12.0 > sx - x: sx = INF     # a long label takes the room of the position marks
		_marks_x = sx; _marks_step = seg + 3.0
		if sx != INF:
			for j in n: draw_rect(Rect2(sx + j * (seg + 3.0), mid - (1 if j == i else 0), seg, 3.0 if j == i else UiStyle.thin), mark if j == i else UiStyle.line_strong)
	draw_rect(Rect2(0, size.y - 1, size.x, UiStyle.hair), UiStyle.line)
	if heat > 0.0: draw_rect(Rect2(0, size.y - 2, size.x * heat, UiStyle.bold), UiStyle.focus)

func _gui_input(e: InputEvent) -> void:
	if disabled: return
	if e.is_action_pressed(&"ui_left", true): _step(-1); accept_event()
	elif e.is_action_pressed(&"ui_right", true): _step(1); accept_event()
	elif e.is_action_pressed(&"ui_accept"):
		if not _is_scale(): _choose((_index() + 1) % _count()); committed.emit(value)
		accept_event()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		if m.pressed:
			grab_focus()
			if _is_scale():
				if m.position.x >= _x0() - 12.0: _drag = true; _set_from_x(m.position.x)
			else:
				var hit := floori((m.position.x - _marks_x) / _marks_step)
				_choose(hit if m.position.x >= _marks_x and hit < _count() else (_index() + 1) % _count()); committed.emit(value)
		elif _drag: _drag = false; committed.emit(value)
		accept_event()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and (e as InputEventMouseButton).pressed and not _is_scale():
		_choose(posmod(_index() - 1, _count())); committed.emit(value); accept_event()
	elif e is InputEventMouseMotion and _drag: _set_from_x((e as InputEventMouseMotion).position.x); accept_event()

func _step(dir: int) -> void:
	if _is_scale():
		var n := maxf(step, step * roundf((hi - lo) / step / 50.0)) if Input.is_key_pressed(KEY_SHIFT) or (hi - lo) / step > 60.0 else step
		_assign(clampf(snappedf(float(value) + n * dir, step), lo, hi))
	else: _choose(clampi(_index() + dir, 0, _count() - 1))
	committed.emit(value)

func _set_from_x(x: float) -> void:
	_assign(clampf(snappedf(lo + (hi - lo) * (x - _x0()) / maxf(size.x - _x0() - value_width, 1.0), step), lo, hi))

func _choose(i: int) -> void: _assign(options[i] if kind == "enum" else i == 1)

func _assign(v: Variant) -> void:
	if kind == "int": v = roundi(float(v))
	if v == value: return
	value = v
	if not key.begins_with("audio/"): AudioDirector.play_ui(&"ui_tick")      # a volume is judged by its own sample, see UiPreview
	edited.emit(v)
