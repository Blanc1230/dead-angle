extends Node
## Shared by the interface tests: the real interface inside a viewport of any size, sample data, and the
## search for clipped, overlapping or untranslated text.
var view: SubViewport
var main: Node
var ui: UiRoot
var problems := PackedStringArray()

class FakeMission extends Node:
	var elapsed := 437.0
	func briefing_text() -> Dictionary:
		var t := func(k: String) -> String: return String(TranslationServer.translate(StringName(k)))
		return {story = t.call("BRIEF_RESIDENCE_CLEARANCE_1").format({time = "23:40", a = 6, b = 9}), unknown = t.call("UNKNOWN_RESIDENCE_CLEARANCE_1"), observation = t.call("INTEL_ROOM").format({room = t.call("ROOM_RESIDENCE_LIVING_ROOM")}), task = t.call("OBJ_CLEAR"), opposition = "6 – 9", conditions = t.call("MAPCOND_RESIDENCE"), item = "", place = "", time = "23:40"}
	func objective_state() -> Dictionary: return {key = &"OBJ_CLEAR", done = 3, total = 8, position = null, elapsed = elapsed}

## macOS stops drawing a window that is completely covered, and a test then waits for a picture that never comes. Two
## test windows open at the same place, so these stay in front and leave a strip of any other one free.
func stay_visible(small: bool) -> void:
	var w := get_window(); var screen := DisplayServer.screen_get_usable_rect(w.current_screen); AudioServer.set_bus_mute(0, true)      # nobody asked to hear a test
	if DisplayServer.get_name() == "headless" or w.mode != Window.MODE_WINDOWED: return
	if small: w.size = Vector2i(480, 270); w.position = Vector2i(screen.position.x + 8, screen.end.y - 290)      # everything is drawn in a viewport of its own
	else: w.position = screen.position + Vector2i(24, 64)
	w.always_on_top = true

func boot(size: Vector2i, scale: float) -> void:
	stay_visible(not QA.args.has("big"))      # --big: numbers about the window on the graphics page are those of a real one
	view = SubViewport.new(); view.size = size; var k := minf(size.x / 1920.0, size.y / 1080.0) * scale; view.size_2d_override = Vector2i(roundi(size.x / k), roundi(size.y / k)); view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.handle_input_locally = true; view.gui_embed_subwindows = true; view.scaling_3d_mode = get_window().scaling_3d_mode; add_child(view)      # the building behind the sheets is enlarged as in the game
	# main.tscn would hand over to the QA suites, so the same two nodes are built here
	main = Node.new(); view.add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui)
	await frames(2)

func frames(n: int) -> void: for i in n: await get_tree().process_frame

func sample_profile() -> void:
	Profile.totals = {missions = 41, successes = 23, deaths = 14, shots = 2210, hits = 1048, headshots = 214, neutralised = 286, damage_taken = 3120.0, seconds = 19820.0, waves = 17}
	Profile.records = {"residence/clearance/regular": {time = 612.0, grade = "B", score = 742, date = "2026-12-20"}, "residence/clearance/professional": {time = 754.0, grade = "A", score = 1043, date = "2026-12-22"}, "residence/recovery/regular": {time = 301.0, grade = "S", score = 915, date = "2026-12-21"},
		"ward17/clearance/regular": {time = 1104.0, grade = "C", score = 611, date = "2026-12-23"}, "level38/survival/recruit": {time = 988.0, grade = "B", score = 540, date = "2026-12-23"}}
	Profile.last = {map = "residence", mode = "clearance", difficulty = "professional", custom_base = "professional"}

func sample_mission(id: StringName) -> void:
	var c := MissionConfig.new(); c.map_id = id; c.difficulty = Game.difficulty(&"veteran"); Game.config = c; Game.mission = FakeMission.new(); add_child(Game.mission)
	Game.last_result = {success = true, reason = "complete", map = "residence", mode = &"clearance", difficulty = &"professional", time = 754.0, shots = 96, hits = 51, headshots = 9, kills = 9, enemies_total = 9, damage_taken = 41.0, health_left = 78.0, ammo_left = 64, objectives_done = 9, objectives_total = 9, waves = 0, score = 0, grade = "", noise = 3, new_best = true}
	MissionScoring.evaluate(Game.last_result)

func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir()); var img := view.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.save_png(ProjectSettings.globalize_path(path))

# ---------------------------------------------------------------- layout check
func audit(root: Control, tag: String) -> int:
	var before := problems.size(); var labels: Array[Control] = []; _walk(root, root, tag, labels, false)
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			var a := _ink(labels[i]); var b := _ink(labels[j]); var o := a.intersection(b)
			if o.size.x > 3.0 and o.size.y > 6.0 and not labels[i].is_ancestor_of(labels[j]): _note(tag, "overlap", labels[i], "with %s %s" % [_text(labels[j]), o.size.round()])
	return problems.size() - before

func _walk(n: Node, root: Control, tag: String, labels: Array[Control], scrolled: bool) -> void:
	for c in n.get_children():
		if not c is Control: _walk(c, root, tag, labels, scrolled); continue
		var k := c as Control
		if not k.is_visible_in_tree() or k.modulate.a < 0.02: continue
		var r := k.get_global_rect(); var full := root.get_global_rect(); var inside := scrolled or k is ScrollContainer
		if k.has_method(&"needed_width"):
			if k.call(&"needed_width") > r.size.x + 1.0: _note(tag, "too narrow", k, "%d of %d" % [r.size.x, k.call(&"needed_width")])
			if not inside: labels.append(k)
		if k is Label and (k as Label).text != "":
			var l := k as Label; var t := _text(l)
			if l.get_minimum_size().x > r.size.x + 1.0: _note(tag, "label cut", l, "%d of %d" % [r.size.x, l.get_minimum_size().x])
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_minimum_size().y > r.size.y + 1.0: _note(tag, "label too low", l, "%d of %d" % [r.size.y, l.get_minimum_size().y])
			if t == String(l.text) and t.length() > 3 and t == t.to_upper() and "_" in t: _note(tag, "untranslated", l, t)
			if not inside: labels.append(l)
		if (k is Label or k.has_method(&"needed_width")) and not inside:
			if r.position.x < -1 or r.position.y < -1 or r.end.x > full.end.x + 1 or r.end.y > full.end.y + 1: _note(tag, "outside", k, str(r))
			if ui.screen and ui.screen.page.is_ancestor_of(k) and r.end.y > ui.screen.page.get_global_rect().end.y + 2.0: _note(tag, "below the page", k, "%d > %d" % [r.end.y, ui.screen.page.get_global_rect().end.y])
		if k is ScrollContainer: if (k.get_child(0) as Control).get_combined_minimum_size().x > k.size.x + 1.0: _note(tag, "scroll too wide", k, "")
		_walk(k, root, tag, labels, inside)

func _ink(k: Control) -> Rect2:
	var r := k.get_global_rect(); if k is Label and (k as Label).autowrap_mode == TextServer.AUTOWRAP_OFF: r.size.x = minf(r.size.x, k.get_minimum_size().x)
	return r.grow(-1.0)
func _text(k: Control) -> String:
	if k is Label: return String((k as Label).atr((k as Label).text)) if (k as Label).auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else (k as Label).text
	if k is UiItem: return (k as UiItem).text()
	if k is UiOption: return tr((k as UiOption).name_key)
	return k.name
func _note(tag: String, what: String, k: Control, more: String) -> void: problems.append("%s | %s | %s | %s" % [tag, what, _text(k).left(48).replace("\n", " "), more])
