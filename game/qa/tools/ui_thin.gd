extends "res://qa/tools/ui_kit.gd"
## Fine marks at every size of window: each sheet is drawn as it is and once more with marks of exactly one logical pixel, as
## they were before UiStyle.thin. At 1920 pixels of width and more both pictures must be equal to the last pixel; below, the
## marks must be there: every position of an option, every dash of the empty records.
## tools/gd tool -w res://qa/tools/ui_thin.gd [--sizes=1280x800,1920x1080,3024x1898] [--save=<folder>]
func run() -> void:
	sample_profile(); Profile.records = {}; var bad := 0
	for size: String in str(QA.args.get("sizes", "1280x720,1280x800,1600x900,1920x1080,2560x1440,3024x1898")).split(","):
		var s := Vector2i(size.get_slice("x", 0).to_int(), size.get_slice("x", 1).to_int()); await boot(s, 1.0); Settings.set_value(&"game/language", "zh_TW"); Settings.set_value(&"access/reduced_motion", true); await frames(8)
		for id: String in ["settings:graphics", "settings:camera", "statistics", "loadout"]:
			ui.close(); ui.open(StringName(id.get_slice(":", 0)), {tab = StringName(id.get_slice(":", 1)), focus = 0}); if ui.screen.plate: ui.screen.plate.hide(); await frames(10)
			if id == "loadout": ui.screen.plate.show(); (ui.screen.get(&"_table") as Control).hide()
			await frames(4); var now := await _look(); var thin := UiStyle.thin; UiStyle.thin = 1.0; _redraw(ui.host); await frames(3); var old := await _look(); UiStyle.thin = thin; var same := now.get_data() == old.get_data(); var found := _missing(now); var before := _missing(old)
			var ok := (same if thin == 1.0 else true) and found == 0; bad += int(not ok); print("THIN %-10s %-18s mark %.2f logical pixels, picture %s, marks missing %d (with one logical pixel %d)%s" % [size, id, thin, "equal" if same else "changed", found, before, "" if ok else "  FAULT"])
			if QA.args.has("save"): now.save_png("%s/thin_%s_%s.png" % [QA.args.save, size, id.replace(":", "_")]); old.save_png("%s/thin_%s_%s_old.png" % [QA.args.save, size, id.replace(":", "_")])
		view.queue_free(); await frames(3)
	print("THIN faults %d" % bad); set_meta(&"exit_code", 1 if bad else 0)

func _look() -> Image: await RenderingServer.frame_post_draw; var i := view.get_texture().get_image(); i.convert(Image.FORMAT_RGB8); return i
func _redraw(n: Node) -> void:
	if n is CanvasItem: (n as CanvasItem).queue_redraw()
	for c in n.get_children(): _redraw(c)

## Marks that should be on the picture and are not: the brightest pixel in and around the place of each must stand out from the page.
func _missing(img: Image) -> int:
	var out := 0; var k := view.get_final_transform().get_scale(); var page := ui.screen.page.get_global_rect()
	for o: Control in ui.screen.find_children("*", "UiOption", true, false):
		if not o.is_visible_in_tree() or not page.encloses(o.get_global_rect().grow(-1.0)) or o.call(&"_is_scale") or o.get(&"_marks_x") == INF: continue
		for j in int(o.call(&"_count")): out += int(not _stands_out(img, Rect2(o.global_position + Vector2(float(o.get(&"_marks_x")) + j * float(o.get(&"_marks_step")) + 2.0, roundf(o.size.y * 0.5) - 2.0), Vector2(4, 5)), k))
	for r: Control in ui.screen.find_children("*", "UiRecords", true, false):
		for row in 9: for i in UiRecords.LEVELS.size(): out += int(not _stands_out(img, Rect2(r.global_position + Vector2(float(r.call(&"_x", i)) + 1.0, (row + 1.5) * UiRecords.ROW - 2.0), Vector2(5, 5)), k))
	for m: UiMeasure in ui.screen.find_children("*", "UiMeasure", true, false):
		if m.is_visible_in_tree(): for o in m.others: out += int(not _stands_out(img, Rect2(m.global_position + Vector2(float(m.call(&"_at", o)) - 1.0, 28.0), Vector2(5, 3)), k))
	return out

func _stands_out(img: Image, r: Rect2, k: Vector2) -> bool:
	var top := 0.0
	for x in range(floori(r.position.x * k.x), ceili(r.end.x * k.x)): for y in range(floori(r.position.y * k.y), ceili(r.end.y * k.y)): if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height(): top = maxf(top, img.get_pixel(x, y).get_luminance())
	return top > 0.13
