class_name UiScreen
extends Control
## One sheet: a printed page on the left (text on charcoal) and a plate on the right (photograph, plan or
## the live scene). Metrics come from a 12-column grid with an 8 px module.
const BAR := 18
var ui: UiRoot
var state := {}                       ## survives rebuilds and returning to the screen
var W := 0.0
var H := 0.0
var margin := 96.0
var col := 122.0
var page := Control.new()             ## area of the page inside its margins, between header and footer
var plate := Control.new()            ## everything right of the page
var page_width := 0.0
var top := 128.0                      ## first baseline area below the header
var bottom := 88.0                    ## footer height
var _panel := ColorRect.new()
var _fade: Array[Control] = []
var _area: ScrollContainer            ## what scrolls on this sheet

func start(animate: bool) -> void:
	W = ui.logical().x; H = ui.logical().y; mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin = 96.0 if W >= 1760 else (72.0 if W >= 1500 else 56.0); col = floorf((minf(W, 1920.0) - margin * 2 - 11 * UiStyle.GUTTER) / 12.0)
	top = roundf(lerpf(88.0, 128.0, clampf((H - 740.0) / 340.0, 0.0, 1.0))); bottom = 80.0
	build(); restore_focus()
	if animate: _enter()

func build() -> void: pass
func leave() -> void: pass
func busy() -> bool: return false     ## true while a rebuild would destroy something in progress
func on_back() -> void: ui.back()

func cols(n: int) -> float: return n * col + (n - 1) * UiStyle.GUTTER

## Creates page and plate. left_cols counts grid columns of the page; 12 gives a full page without a plate.
func spread(left_cols: int, sheet: String, title: StringName, page_alpha := 1.0) -> void:
	page_width = W if left_cols >= 12 else margin + cols(left_cols) + 48.0
	plate.position = Vector2(page_width, 0); plate.size = Vector2(maxf(W - page_width, 0.0), H); plate.clip_contents = true; plate.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(plate)
	_panel.color = Color(UiStyle.bg, 1.0 if UiStyle.contrast else page_alpha); _panel.size = Vector2(page_width, H); _panel.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(_panel)
	var inner := cols(left_cols) if left_cols < 12 else minf(W - margin * 2, cols(12)); var x := margin if left_cols < 12 else roundf((W - inner) * 0.5)
	page.position = Vector2(x, top); page.size = Vector2(inner, H - top - bottom); page.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(page)
	if title != &"": _header(x, inner, sheet, title)
	_fade = [page, plate]

func _header(x: float, w: float, sheet: String, title: StringName) -> void:
	var y := roundf(top * 0.36); var a := label(sheet, &"Data"); a.position = Vector2(x, y); var b := label(title, &"Caps"); b.position = Vector2(x + maxf(48.0, UiControl.measure(&"Data", sheet) + 24.0), y); b.add_theme_color_override(&"font_color", UiStyle.ink)
	add_child(a); add_child(b); var r := UiRule.make(true); r.position = Vector2(x, y + 32); r.size = Vector2(w, 1); add_child(r)

## Footer line with clickable key hints: [[key label, text key, Callable], ...]
func footer(hints: Array) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override(&"separation", 32); h.position = Vector2(page.position.x, H - 56.0); add_child(h)
	for i: Array in hints:
		var b := UiHint.new(); b.key = i[0]; b.text_key = i[1]
		if i.size() > 2: b.pressed.connect(i[2])
		h.add_child(b)
	var rows: Array[Control] = []; if _area: _collect(_area, rows)
	if _area and rows.is_empty():         # text that no arrow key reaches: the hint is there as long as some of it is hidden
		var b := UiHint.new(); b.key = "PgUp PgDn"; b.text_key = &"UI_SCROLL"; h.add_child(b); var bar := _area.get_v_scroll_bar(); b.visible = bar.visible; bar.visibility_changed.connect(func() -> void: b.visible = bar.visible)
	return h

func back_hint() -> Array: return ["ESC", &"UI_BACK", on_back]

func label(text: Variant, role: StringName = &"Body", wrap := false) -> Label:
	var l := Label.new(); l.theme_type_variation = role; l.uppercase = UiStyle.ROLES[role][8]; l.text = str(text)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS if text is StringName else Node.AUTO_TRANSLATE_MODE_DISABLED
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if role in [&"Display", &"Title", &"Heading", &"Figure"]: l.offset_transform_enabled = true; l.offset_transform_position.x = -UiStyle.bearing(role, tr(text) if text is StringName else str(text))
	return l

func gap(h: float) -> Control:
	var c := Control.new(); c.custom_minimum_size.y = roundf(h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c

func vbox(sep := 0) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override(&"separation", sep); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; return v

## Fills parent with a vertical scroll area and returns the box inside it.
func scroller(parent: Control, sep := 0) -> VBoxContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.follow_focus = true; s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := vbox(sep); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_EXPAND_FILL; var pad := MarginContainer.new(); pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pad.size_flags_vertical = Control.SIZE_EXPAND_FILL; pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; pad.add_child(v); s.add_child(pad)
	# the bar stands outside the column, so rows keep the exact column width whether it is there or not
	var bar := s.get_v_scroll_bar(); var fit := func() -> void: pad.add_theme_constant_override(&"margin_right", BAR - 2 if bar.visible else BAR)
	if parent is Container: var hold := Control.new(); hold.size_flags_vertical = Control.SIZE_EXPAND_FILL; hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; parent.add_child(hold); hold.add_child(s)
	else: parent.add_child(s)
	s.offset_right = BAR; bar.visibility_changed.connect(fit); fit.call(); _area = s; return v

## Called by UiRoot in every frame. A tap moves some lines at once, a held key goes on.
func turn_page(delta: float) -> void:
	var d := Input.get_axis(&"ui_page_up", &"ui_page_down")
	if d != 0.0 and _area: _area.scroll_vertical += int(d * (delta * 1600.0 + (64.0 if Input.is_action_just_pressed(&"ui_page_up") or Input.is_action_just_pressed(&"ui_page_down") else 0.0)))

## Heading over a group: small capitals on a hairline.
func section(parent: Node, key: StringName) -> void:
	parent.add_child(label(key, &"Caps")); parent.add_child(gap(8)); parent.add_child(UiRule.make(true))

## Photograph covering the given control, or the designed plan while the map has no photograph.
func map_plate(parent: Control, id: StringName) -> void:
	var info: MapInfo = Game.maps.get(id); var bg := ColorRect.new(); bg.color = UiStyle.panel; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; parent.add_child(bg)
	if info and ResourceLoader.exists(info.preview_path):
		var t := TextureRect.new(); t.texture = load(info.preview_path); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.set_anchors_preset(Control.PRESET_FULL_RECT); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; parent.add_child(t)
	else: plan_plate(parent, id)

func plan_plate(parent: Control, id: StringName) -> UiPlan:
	var p := UiPlan.make(id); p.fov = Settings.get_value(&"camera/fov"); p.set_anchors_preset(Control.PRESET_FULL_RECT); parent.add_child(p)
	var c := label("", &"Data"); c.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); c.position = Vector2(32, -48); c.grow_vertical = Control.GROW_DIRECTION_BEGIN; parent.add_child(c)
	p.on_measured = func(u: float) -> void: c.text = tr(&"PLAN_CAPTION").format({n = roundi(u * 100.0)})
	return p

# ---------------------------------------------------------------- focus
func focusables() -> Array[Control]:
	var out: Array[Control] = []; _collect(self, out); return out

func _collect(n: Node, out: Array[Control]) -> void:
	for c in n.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			if (c as Control).focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled): out.append(c)
			_collect(c, out)

func focus_index() -> int: return focusables().find(get_viewport().gui_get_focus_owner())

func restore_focus() -> void:
	var f := focusables(); var i: int = state.get("focus", -1)
	if f.is_empty(): return
	if i < 0 or i >= f.size(): i = maxi(f.find(default_focus()), 0)
	f[i].grab_focus()

func default_focus() -> Control: return null

func _enter() -> void:
	var from := ui.last_page_width if ui.last_page_width > 0.0 else page_width
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); _panel.size.x = from; t.tween_property(_panel, "size:x", page_width, UiStyle.T_PAGE)
	for c in _fade: c.modulate.a = 0.0; t.tween_property(c, "modulate:a", 1.0, UiStyle.T_PAGE + 0.04)
	ui.last_page_width = page_width
