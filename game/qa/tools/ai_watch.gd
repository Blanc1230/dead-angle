extends "res://qa/tools/ai_lab.gd"
## Contact sheets of real bodies acting out one situation. --scene=door|search|cover|fight --overlay
const CELL := Vector2i(640, 360)
var cam: Camera3D
var sheet: Image
var shots := 0
func run() -> void:
	await open(QA.args.get("map", "training"), 1.0); Enemy.body_script = null; var what: String = QA.args.get("scene", "door")
	cam = Camera3D.new(); add_child(cam); cam.fov = 60; cam.current = true; get_window().size = Vector2i(1280, 720); sheet = Image.create(CELL.x * 3, CELL.y * 4, false, Image.FORMAT_RGB8)
	for n in map.get_node("Geometry").get_children():
		if (n.name as String).begins_with("Ceiling"): (n as Node3D).visible = false
	if QA.args.has("overlay"): dir.add_child(AIDebug.new())
	add_player(Vector3(12, 0, 8)); player.light_level = 0.0; player.immortal = true; await call("_" + what); sheet.save_png("res://../docs/qa/tmp/ai/watch_%s.png" % what); finish("watch")
func _view(from: Vector3, to: Vector3) -> void: cam.look_at_from_position(from, to)
func _snap(follow: Enemy = null) -> void:
	if follow and QA.args.get("scene", "") != "peek": _view(cam.global_position, follow.global_position + Vector3.UP * 1.1)
	await RenderingServer.frame_post_draw
	if shots >= 12: return
	var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(i, Rect2i(Vector2i.ZERO, CELL), Vector2i(shots % 3 * CELL.x, shots / 3 * CELL.y)); shots += 1
	if follow: note("%.1f %s %s stance %s v %.2f raise %.2f" % [dir.now, follow.state, follow.brain.log_line, follow.stance, follow.flat_speed(), follow.gun.raise])
func _door() -> void:
	var e := add_enemy(Vector3(-10.8, 0, -4.5), PI, &"professional", &"cautious"); _view(Vector3(-5.2, 2.6, -5.8), Vector3(-9, 1, -1.5)); await sim(1.0); await _snap(e); e.brain.vigilance = 0.6; e.brain.hunt.investigate(Vector3(-4, 0, 0), 0.7)
	for i in 11: await sim(0.75); await _snap(e)
func _search() -> void:
	var a := add_enemy(Vector3(-10.5, 0, 0), -PI * 0.5, &"veteran", &"experienced"); var b := add_enemy(Vector3(-12, 0, 0.5), -PI * 0.5, &"veteran", &"nervous"); a.mind.note(Vector3(-6, 0, 5), 3.0, 0.8, &"report", dir.now); b.mind.note(Vector3(-6, 0, 5), 3.0, 0.8, &"report", dir.now); a.brain.hunt.search(true); b.brain.hunt.search(true); _view(Vector3(-3.0, 2.5, 8.3), Vector3(-8, 0.8, 2.5))
	for i in 12: await sim(1.6); await _snap(a)
func _cover() -> void:
	player.global_position = Vector3(-3.4, 0, -8); player.light_level = 0.8; var e := add_enemy(Vector3(-11, 0, -4), -PI * 0.6, &"veteran", &"defensive"); _view(Vector3(-12.4, 2.7, -8.4), Vector3(-9, 0.8, -5))
	player.global_position = Vector3(-4.8, 0, -7)
	for i in 12: await sim(0.8); await _snap(e)
## People at their posts on a real map: chairs, walls to lean on, patrols.
func _posts() -> void:
	var list: Array[Enemy] = []; var tally := {}
	for s in map.enemy_spawns: tally[s.posture] = int(tally.get(s.posture, 0)) + 1
	note("postures ", tally, " with patrol ", map.enemy_spawns.filter(func(x: EnemySpawn) -> bool: return not x.patrol.is_empty()).size())
	for s in map.enemy_spawns:
		if list.size() >= 12 or (s.posture == &"stand" and list.size() % 3): continue
		var e: Enemy = ENEMY.instantiate(); add_child(e); e.setup(s, Game.difficulties[&"professional"], rng); list.append(e)
	await sim(2.5)
	for e in list:
		var f := -e.global_basis.z; var side := e.global_basis.x; var from := e.global_position + f * 2.3 + side * 1.1 + Vector3.UP * 1.6
		if not dir.world.clear(e.global_position + Vector3.UP * 1.2, from, Layers.WORLD): from = e.global_position + f * 1.5 - side * 1.3 + Vector3.UP * 1.6
		_view(from, e.global_position + Vector3.UP * 0.95); await sim(0.25); await _snap(); note("%s %s at %s, %.2f m from the marker" % [e.stance, e.state, e.global_position.snapped(Vector3.ONE * 0.01), e.global_position.distance_to(e.spawn.global_position)])
## Low cover between the two: does he hide, rise, fire and drop again?
func _peek() -> void:
	player.global_position = Vector3(8.8, 0, -1.7); player.light_level = 0.8; var e := add_enemy(Vector3(9.6, 0, -7.6), PI, &"veteran", &"defensive"); _view(Vector3(12.6, 2.5, -8.4), Vector3(9, 0.7, -4.5)); await sim(2.4)
	for i in 12: await sim(0.7); await _snap(e); note("   in cover %s exposed %s peek %d" % [e.brain.fight.in_cover, e.brain.fight._exposed, e.tac.peek])
func _fight() -> void:
	player.global_position = Vector3(1.5, 0, -7.6); player.light_level = 0.8; var e: Enemy
	for i in 3: e = add_enemy([Vector3(-10, 0, 0.3), Vector3(-7, 0, -0.4), Vector3(-6, 0, -5)][i], -PI * 0.5, &"veteran", [&"aggressive", &"experienced", &"nervous"][i])
	_view(Vector3(4.2, 2.7, -1.6), Vector3(-2, 1, -5)); Events.noise.emit(player.global_position, 60.0, &"shot", player)
	for i in 12: await sim(1.1); await _snap()
