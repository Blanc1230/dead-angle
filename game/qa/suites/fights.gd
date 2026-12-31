extends "res://qa/suites/mission_suite.gd"
## Contact sheets of the opponents as the player sees them during a real mission: whenever somebody is in the picture, the part
## of the screen around him is kept, with one line about what he is doing. For judging how people move, search and fight.
## tools/gd run -t 200 -- --windowed --resolution 1920x1080 -- --qa=fights --map=ward17 --mode=clearance --difficulty=veteran --seed=3
##   [--cells=16] [--sheets=2] [--gap=0.7] [--limit=240] [--mortal] [--only=searching,alert] [--wide]
const CELL := Vector2i(640, 360)
const COLUMNS := 4
var _sheet: Image
var _count := 0
var _pages := 0
var _lines := PackedStringArray()

func run() -> void:
	if not QA.args.has("skill"): QA.args.skill = "human"
	var map_id := QA.arg("map", "residence"); var cfg := make_config(map_id, QA.arg("mode", "clearance"), QA.arg("difficulty", "veteran"), int(QA.number("seed", 1)))
	var why := await load_mission(cfg)
	if why != "": report({map = map_id, status = "fail", reason = why}); return
	var bot: QABot = Bot.new(&"win"); var p: Player = Game.player; p.set(&"controller", bot); var gap := QA.number("gap", 0.7); var next := 0.0; var pages := int(QA.number("sheets", 2)); var last := {}
	var only := QA.arg("only", "").split(",", false)
	while Game.state == Game.State.PLAYING and Game.mission.elapsed < QA.number("limit", 240.0) and _pages < pages:
		await get_tree().process_frame
		if Game.mission == null: break
		if not QA.args.has("mortal"): p.health = p.max_health
		if Game.mission.elapsed < next: continue
		var e := _subject(p, last, only)
		if e == null: continue
		next = Game.mission.elapsed + gap; last[e] = Game.mission.elapsed; await _keep(e, p)
	if _count % int(QA.number("cells", 16)) != 0: _save()
	bot.release(); print("\n".join(_lines)); report({map = map_id, mode = cfg.mode, difficulty = cfg.difficulty.id, seed = cfg.rng_seed, status = "pass" if _count > 0 else "fail", reason = "" if _count > 0 else "nobody came into view", pictures = _count, sheets = _pages})

## Somebody in the picture with a clear line, the one who was photographed longest ago.
func _subject(p: Player, last: Dictionary, only: PackedStringArray) -> Enemy:
	var best: Enemy = null; var oldest := INF; var world := AIDirector.current.world; var frame := Vector2(get_viewport().get_visible_rect().size)
	for e: Enemy in Game.mission.living():
		if not only.is_empty() and not only.has(String(e.state)): continue
		var at := e.global_position + Vector3.UP * 1.2
		if p.camera.is_position_behind(at) or p.eye_position().distance_to(at) > 22.0: continue
		var s := p.camera.unproject_position(at)
		if s.x < frame.x * 0.06 or s.x > frame.x * 0.94 or s.y < 0.0 or s.y > frame.y or not world.clear(p.eye_position(), at): continue
		if float(last.get(e, -1.0)) < oldest: oldest = last.get(e, -1.0); best = e
	return best

func _keep(e: Enemy, p: Player) -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(e) or not e.is_inside_tree(): return
	var cells := int(QA.number("cells", 16)); var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); var size := i.get_size(); var gap := p.eye_position().distance_to(e.global_position)
	var share := 1.0 if QA.args.has("wide") else clampf(remap(gap, 2.0, 12.0, 0.9, 0.28), 0.28, 0.9); var w := Vector2i(int(size.x * share), int(size.x * share * CELL.y / CELL.x))
	var at := Vector2i(p.camera.unproject_position(e.global_position + Vector3.UP * 1.1) * (Vector2(size) / Vector2(get_viewport().get_visible_rect().size))); var from := (at - w / 2).clamp(Vector2i.ZERO, size - w)
	var part := i.get_region(Rect2i(from, w)); part.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	if _sheet == null: _sheet = Image.create(CELL.x * COLUMNS, CELL.y * ceili(float(cells) / COLUMNS), false, Image.FORMAT_RGB8)
	var k := _count % cells; _sheet.blit_rect(part, Rect2i(Vector2i.ZERO, CELL), Vector2i(k % COLUMNS * CELL.x, k / COLUMNS * CELL.y)); _count += 1
	_lines.append("sheet %d picture %2d (row %d, column %d) %6.1f s  %s %s, %s (%s) %.1f m away, stance %s, speed %.2f, turns %.1f, weapon %s up %.2f off the player %.0f deg, sees him %s, nav %s" % [_pages + 1, k + 1, k / COLUMNS + 1, k % COLUMNS + 1, Game.mission.elapsed, e.name, e.who.id, e.state, e.brain.log_line, gap, e.stance, e.flat_speed(), e.turn_rate(), e.weapon_id, e.gun.raise, e.gun.off_target(p.global_position + Vector3.UP * 1.2), e.senses.visible, "walks" if e.nav.moving() else "stands"])
	if _count % cells == 0: _save()

func _save() -> void:
	_pages += 1; var dir := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/ai"); DirAccess.make_dir_recursive_absolute(dir)
	_sheet.save_png(dir.path_join("fights_%s%s_%d.png" % [QA.arg("map", "residence"), QA.arg("tag", ""), _pages])); _sheet = null
