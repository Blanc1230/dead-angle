class_name UiItem
extends UiControl
## A typographic line that can be pressed. plain: list entry with optional drawing number and value on
## the right; radio: entry of a single-choice list; action: framed command; title: large map title.
signal reached                       ## an arrow key has moved the choice of its list here. Where Enter has to confirm a choice nobody listens
enum Look { PLAIN, RADIO, ACTION, TITLE }
const WARN := 16.0                   ## the red field of a plain entry begins this far left of its text, where a mark stands beforehand
const ARROWS: Array[StringName] = [&"ui_left", &"ui_up", &"ui_right", &"ui_down"]      ## in the order of Side
var text_key: StringName = &"":
	set(v): text_key = v; accessibility_name = tr(v); update_minimum_size(); queue_redraw()
var raw := "":                       ## already formatted text, replaces text_key
	set(v): raw = v; accessibility_name = v; update_minimum_size(); queue_redraw()
var trailing := "":
	set(v): trailing = v; queue_redraw()
var index := ""
var role: StringName = &"Item"
var look := Look.PLAIN
var rule := true                     ## hairline under the entry
var warn := false                    ## cannot be taken back: the entry turns dark red under the focus
var row := 44.0
var sound: StringName = &"ui_select"
var picture: Texture2D               ## small still at the right end, see UiArt.fitted
var picture_box := Vector2.ZERO
var fit_text := false                ## minimum width follows the text instead of the container
var selected := false:
	set(v): selected = v; queue_redraw()

static func make(key: StringName, l := Look.PLAIN, r: StringName = &"Item", height := 44.0) -> UiItem:
	var i := UiItem.new(); i.text_key = key; i.look = l; i.role = r; i.row = height
	if l == Look.ACTION: i.role = &"Action"; i.rule = false; i.row = maxf(height, 48.0)
	return i

## Inside a single-choice list the arrow keys carry the choice along. A list entered from outside is entered at its chosen
## entry, so walking through a sheet never changes anything. The mouse needs a click.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion: return                # many of these belong to one push of a stick, the engine counts them
	for side in ARROWS.size():
		if not e.is_action_pressed(ARROWS[side], true, true): continue
		var to := find_valid_focus_neighbor(side as Side) as UiItem
		if to == null or to.look not in [Look.RADIO, Look.TITLE]: return      # the engine moves the focus
		accept_event(); var near := to._list()
		if self in near:
			to.grab_focus()
			if not to.selected: to.reached.emit()
		else:
			for i in near: if i.selected: to = i
			to.grab_focus()
		return

## The single-choice list of this entry: all of its kind that follow each other with nothing in between.
func _list() -> Array[UiItem]:
	var out: Array[UiItem] = []; var all := get_parent().get_children(); var i := get_index()
	while i > 0 and all[i - 1] is UiItem and (all[i - 1] as UiItem).look == look: i -= 1
	while i < all.size() and all[i] is UiItem and (all[i] as UiItem).look == look: out.append(all[i]); i += 1
	return out

func text() -> String: return raw if raw != "" else tr(text_key)

func _index_width() -> float: return roundf(measure(&"Data", "00") + 28.0) if index != "" else 0.0

func _lead() -> float:
	match look:
		Look.ACTION: return 24.0
		Look.RADIO: return 26.0
	return _index_width()

func needed_width() -> float:
	return _lead() + measure(role, text()) + (measure(&"Data", trailing) + 16.0 if trailing != "" else 0.0) + (24.0 if look == Look.ACTION else 0.0) + (picture_box.x + 24.0 if picture else 0.0)

func _get_minimum_size() -> Vector2: return Vector2(ceilf(needed_width()) if fit_text else 0.0, row)

func _pressed() -> void: AudioDirector.play_ui(sound)

func _draw() -> void:
	var b := UiStyle.baseline(size.y, UiStyle.size_of(role)); var lead := _lead()
	var rest := UiStyle.ink if selected or look == Look.ACTION else UiStyle.dim
	if disabled or (look == Look.TITLE and not selected): rest = UiStyle.faint
	var c := rest.lerp(UiStyle.ink, heat)
	match look:
		Look.ACTION:
			UiStyle.frame(self, Rect2(Vector2.ZERO, size), UiStyle.line_strong if not disabled else UiStyle.line)
			if heat > 0.0:
				draw_rect(Rect2(0, 0, size.x, size.y), Color(UiStyle.danger if warn else UiStyle.ink, heat)); draw_rect(Rect2(0, 0, 4, size.y), Color(UiStyle.focus, heat))
				c = c.lerp(UiStyle.ink if warn else UiStyle.bg, heat)
		Look.RADIO:
			var s := 10.0; var r := Rect2(1, roundf(size.y * 0.5 - s * 0.5), s, s); UiStyle.frame(self, r, rest.lerp(UiStyle.focus, heat))
			if selected: draw_rect(r.grow(-2.0), UiStyle.good)
		Look.TITLE:
			if heat > 0.0: draw_rect(Rect2(0, size.y - 3, minf(measure(role, text()), size.x) * heat, UiStyle.bold), UiStyle.focus)
		_:
			var x := WARN if warn else 0.0
			if warn: draw_rect(Rect2(-x, roundf(size.y * 0.5) - 6, 4, 12), UiStyle.danger_ink); draw_rect(Rect2(-x, 0, size.x + x, size.y), Color(UiStyle.danger, heat))
			if heat > 0.0: draw_rect(Rect2(-x, size.y - 2, (size.x + x) * heat, UiStyle.bold), UiStyle.focus)
			if index != "": put(&"Data", index, 0, b, UiStyle.dim.lerp(UiStyle.focus, heat))
	put(role, text(), lead - (UiStyle.bearing(role, text()) if look == Look.TITLE else 0.0), b, c)
	if picture: draw_texture_rect(picture, Rect2(Vector2(size.x - picture_box.x, (size.y - picture_box.y) * 0.5).round(), picture_box), false, Color(1, 1, 1, lerpf(1.0 if selected else 0.55, 1.0, heat)))
	if trailing != "": put(&"Data", trailing, size.x - measure(&"Data", trailing) - (24.0 if look == Look.ACTION else 0.0), b, UiStyle.dim.lerp(c, heat if look == Look.ACTION else 0.0))
	if rule and look not in [Look.ACTION, Look.TITLE] and not (look == Look.PLAIN and heat >= 1.0): draw_rect(Rect2(0, size.y - 1, size.x, UiStyle.hair), UiStyle.line)
	if look == Look.RADIO and heat > 0.0: draw_rect(Rect2(0, size.y - 2, size.x * heat, UiStyle.bold), UiStyle.focus)
