extends UiScreen
## Sources and licences, from ui/credits_data.gd (source/ui/make_credits.py collects them).
const DATA := preload("res://ui/credits_data.gd")
const PER_FRAME := 3
var _list: VBoxContainer
var _parts: VBoxContainer
var _texts: VBoxContainer
var _waiting: Array[Array] = []        ## [box, heading, text] still to be shown

func build() -> void:
	_waiting.clear(); spread(12, "07", &"MENU_CREDITS"); var g := UiGrid.new(); g.stretch = true; g.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(g)
	var a := vbox(); g.place(a, 0, 3); a.add_child(label(&"TITLE_FULL", &"Heading", true)); a.add_child(gap(16)); a.add_child(label(&"CREDITS_INTRO", &"Quiet", true)); a.add_child(gap(16)); a.add_child(label("Godot Engine %s" % Engine.get_version_info().string, &"Data", true))
	a.add_child(gap(32)); var b := Control.new(); g.place(b, 4, 8); _list = scroller(b); var first: UiItem
	for s: Dictionary in DATA.GROUPS:
		var key := StringName("CREDITS_" + str(s.area).to_upper()); section(_list, key); var head: Control = _list.get_child(_list.get_child_count() - 3)
		var i := UiItem.make(key, UiItem.Look.PLAIN, &"Item", 42.0); i.pressed.connect(func() -> void: _to(head)); a.add_child(i)
		if first == null: first = i
		for e: Dictionary in s.items:
			_list.add_child(gap(10)); _list.add_child(label(e.creator if e.count > 1 else "%s,  %s" % [e.name, e.creator], &"Item", true))
			var line: String = e.license + ("   " + tr(&"CREDITS_COUNT").format({n = e.count}) if e.count > 1 else "") + ("   " + e.url if e.url != "" else ""); _list.add_child(label(line, &"Data", true))
			if e.has("attribution"): _list.add_child(label(e.attribution, &"Data", true))
			_list.add_child(gap(8)); _list.add_child(UiRule.make())
		_list.add_child(gap(28))
	a.add_child(gap(16)); a.add_child(_chapter(&"CREDITS_PARTS")); _parts = vbox(); _list.add_child(_parts); _list.add_child(gap(28))
	a.add_child(_chapter(&"CREDITS_TEXTS")); _texts = vbox(); _list.add_child(_texts); _list.add_child(gap(24))
	# about 80 kilobytes of small print: it arrives piece by piece while the screen is already there
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts: _waiting.append([_parts, c.name, "\n".join((p.copyright as Array).map(func(l: String) -> String: return "© " + l)) + "\n" + str(p.license)])
	_waiting.append([_texts, "Godot Engine", Engine.get_license_text()])
	for t: Dictionary in DATA.TEXTS: _waiting.append([_texts, t.name, t.text])
	var engine := Engine.get_license_info()
	for l: String in engine: _waiting.append([_texts, l, engine[l]])
	state.get_or_add("focus", focusables().find(first)); footer([back_hint()])

## A heading in the list, and the entry on the left that jumps to it.
func _chapter(key: StringName) -> UiItem:
	section(_list, key); var head: Control = _list.get_child(_list.get_child_count() - 3); var i := UiItem.make(key, UiItem.Look.PLAIN, &"Item", 42.0); i.pressed.connect(func() -> void: _to(head)); return i

func _scroll() -> ScrollContainer: return _list.get_parent().get_parent() as ScrollContainer
func _to(head: Control) -> void: _scroll().scroll_vertical = int(head.position.y)
func _process(_delta: float) -> void:
	for n in mini(PER_FRAME, _waiting.size()):
		var w: Array = _waiting.pop_front(); var box: VBoxContainer = w[0]; box.add_child(gap(16)); box.add_child(label(str(w[1]), &"Item", true)); box.add_child(label(str(w[2]), &"Data", true))
