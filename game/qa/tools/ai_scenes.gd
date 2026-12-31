extends "res://qa/tools/ai_lab.gd"
## Contact sheets of real people in a real map, seen from the eyes of the player (or from a fixed place with --camera=fixed).
## tools/gd tool -w res://qa/tools/ai_scenes.gd --scene=ambush|door|gallery|search|light|body|decoy|hit|back|stairs|pair|fight  [--map=residence] [--step=0.6]
const CELL := Vector2i(640, 360)
var view: SubViewport
var cam: Camera3D
var sheet: Image
var shots := 0
var names := PackedStringArray()
func run() -> void:
	Enemy.body_script = null; QA.args.body = "real"; await open(QA.args.get("map", "residence"), 1.0); var what: String = QA.args.get("scene", "ambush")
	view = WorldStage.open(self, Vector2i(1280, 720)); cam = Camera3D.new(); view.add_child(cam); view.world_3d = map.get_world_3d(); cam.fov = 62; cam.current = true; var fx: Node = (load("res://player/camera_fx.tscn") as PackedScene).instantiate(); view.add_child(fx); fx.call(&"bind", cam)
	sheet = Image.create(CELL.x * 3, CELL.y * 4, false, Image.FORMAT_RGB8); add_player(Vector3(10, 0, 20)); player.immortal = true
	await call("_" + what); sheet.save_png("res://../docs/qa/tmp/ai/scene_%s%s.png" % [what, QA.args.get("tag", "")]); finish("scene_" + what)
## The player looks at `to` from where he stands.
func _eyes(to: Vector3) -> void:
	player.aim = (to - player.eye_position()).normalized(); cam.look_at_from_position(player.eye_position(), to)
func _snap(e: Enemy = null, follow := true) -> void:
	if e and follow: _eyes(e.global_position + Vector3.UP * 1.15)
	await WorldStage.frames(get_tree(), 2); await RenderingServer.frame_post_draw
	if shots >= 12: return
	var i := view.get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(i, Rect2i(Vector2i.ZERO, CELL), Vector2i(shots % 3 * CELL.x, shots / 3 * CELL.y)); shots += 1
	if e: note("%d: %.1f %s (%s) %s at %s stance %s v %.2f raise %.2f sees %.2f aim off %.0f deg" % [shots, dir.now, e.state, e.brain.log_line, e.who.id, e.global_position.snappedf(0.1), e.stance, e.flat_speed(), e.gun.raise, e.senses.awareness, e.gun.off_target(player.global_position + Vector3.UP * 1.3)])
func _series(e: Enemy, n: int, gap: float, follow := true) -> void:
	for i in n: await sim(gap); await _snap(e, follow)
func _step() -> float: return float(QA.args.get("step", "0.6"))
## Waiting in the study with the door in sight, then the player opens it.
func _ambush() -> void:
	var a := add_enemy(Vector3(25, 0, 3), PI * 0.5, &"professional", &"cautious"); var c := add_enemy(Vector3(16, 0, 18.5), 0.0, &"professional", &"defensive"); player.light_level = 0.0; player.global_position = Vector3(20.0, 0, 5.2)
	a.brain.hunt.alarm(Vector3(19, 0, 5.2), 0.9); c.brain.hunt.alarm(Vector3(11.8, 0, 11.0), 0.9); await sim(9.0)
	player.global_position = a.global_position + Vector3(-1.6, 0, 1.6); await _snap(a); player.global_position = c.global_position + Vector3(1.4, 0, 1.4); await _snap(c); player.global_position = Vector3(20.2, 0, 5.2)
	for d in map.doors: if d.global_position.distance_to(Vector3(20.95, 0, 5.2)) < 1.2: d.request_open(player)
	await _series(a, 3, 0.4); player.light_level = -1.0; player.global_position = Vector3(21.6, 0, 5.2); await _series(a, 7, 0.3)
func _door() -> void:
	player.light_level = 0.0; player.global_position = Vector3(14.6, 0, 6.6); var e := add_enemy(Vector3(24, 0, 2.4), PI, &"professional", &"cautious"); e.brain.vigilance = 0.6; await sim(0.5); e.brain.hunt.investigate(Vector3(15.5, 0, 7.4), 0.7); await sim(2.4); await _series(e, 12, _step())
func _gallery() -> void:
	player.global_position = Vector3(9.5, 0, 20.0); player.light_level = 0.0; var e := add_enemy(Vector3(9.0, 3.4, 10.5), PI, &"professional", &"experienced", &"guard"); e.brain.life._restless = true; await sim(1.0); await _series(e, 5, 1.6)
	player.light_level = -1.0; await _series(e, 7, 0.5)
func _search() -> void:
	player.light_level = 0.0; player.global_position = Vector3(2.0, 0, 20.8); var e := add_enemy(Vector3(12.0, 0, 11.5), 0.0, &"veteran", &"experienced"); var o := add_enemy(Vector3(14.0, 0, 8.6), 0.0, &"veteran", &"nervous")
	for q: Enemy in [e, o]: q.mind.note(Vector3(6, 0, 18), 3.0, 0.8, &"report", dir.now); q.mind.known = true
	e.brain.hunt.ordered = true; e.brain.hunt.search(true); o.brain.hunt.search(false, e); await sim(4.0); await _series(e, 12, _step() * 2.0)
func _light() -> void:
	player.light_level = 0.0; player.global_position = Vector3(21.8, 0, 1.4); var e := add_enemy(Vector3(26.0, 0, 3.2), PI * 0.5, &"professional", &"nervous"); await sim(1.0); await _snap(e)
	for r in map.rooms: if r.room_id == &"study": r.lights_on = false; Events.light_switched.emit(&"study", false, player)
	for l in map.find_children("*", "LightSwitch", true, false): if (l as Node3D).global_position.distance_to(Vector3(21.3, 1.2, 4.0)) < 4.0 and l.has_method(&"set_on"): l.call(&"set_on", false)
	await _series(e, 11, _step())
func _body() -> void:
	player.light_level = 0.0; player.global_position = Vector3(12.6, 0, 6.4); var v := add_enemy(Vector3(17.6, 0, 7.6), 0.0); var e := add_enemy(Vector3(20.1, 0, 12.6), 0.0, &"professional", &"nervous"); await sim(0.5); var i := DamageInfo.new(); i.amount = 200.0; i.direction = Vector3(1, 0, 0.2); i.position = v.global_position + Vector3.UP * 1.3; i.source = player; v.take_damage(i); await sim(3.0)
	e.nav.go(Vector3(19.4, 0, 8.6), 1.2); await _series(e, 12, _step())
func _decoy() -> void:
	player.light_level = 0.0; player.global_position = Vector3(12.4, 0, 7.4); var e := add_enemy(Vector3(17.5, 0, 6.4), PI, &"professional", &"experienced"); await sim(0.6); await _snap(e); Events.noise.emit(Vector3(13.6, 0, 5.2), 16.0, &"decoy", null)
	for i in 11:
		if i % 3 == 0: Events.noise.emit(Vector3(13.6, 0, 5.2), 14.0, &"decoy", null)
		await sim(_step()); await _snap(e)
func _hit() -> void:
	player.global_position = Vector3(12.0, 0, 8.6); var e := add_enemy(Vector3(17.6, 0, 7.0), PI * 0.5, &"professional", &"defensive"); await sim(0.3); await _snap(e)
	for k in 3:
		var i := DamageInfo.new(); i.amount = 26.0; i.zone = &"torso"; i.direction = (e.global_position - player.global_position).normalized(); i.position = e.global_position + Vector3.UP * 1.3; i.source = player; e.take_damage(i); await _series(e, 3 if k else 5, 0.12 if k else 0.1)
func _back() -> void:
	player.global_position = Vector3(12.0, 0, 7.0); player.light_level = 0.8; var e := add_enemy(Vector3(17.0, 0, 7.0), PI * 0.5, &"professional", &"nervous"); await sim(1.4); await _snap(e); e.health = 34.0; e.brain.fight.contact(); e.brain.fight._start(FightBehaviour.Do.RETREAT, dir.now); await _series(e, 11, 0.45)
func _stairs() -> void:
	player.light_level = 0.0; player.global_position = Vector3(4.6, 0, 19.6); var e := add_enemy(Vector3(1.4, 3.4, 11.6), PI, &"professional", &"experienced"); e.brain.hunt.ordered = true; e.nav.go(Vector3(3.0, 0, 20.4), 1.4); await sim(1.0); await _series(e, 12, 0.7)
func _pair() -> void:
	player.light_level = 0.0; player.global_position = Vector3(19.9, 0, 15.4); var e := add_enemy(Vector3(12.0, 0, 5.4), 0.0, &"veteran", &"aggressive"); var o := add_enemy(Vector3(13.6, 0, 5.8), 0.0, &"veteran", &"cautious"); e.mind.note(Vector3(20, 0, 14), 3.0, 0.8, &"report", dir.now); e.mind.known = true; o.mind.known = true; e.brain.hunt.search(true); o.brain.hunt.search(true, e); await sim(3.0); await _series(e, 12, _step() * 1.5)
func _fight() -> void:
	player.global_position = Vector3(3.0, 0, 20.4); player.light_level = 0.8; var e: Enemy
	for i in 3: e = add_enemy([Vector3(12, 0, 11), Vector3(15, 0, 18), Vector3(8.5, 3.4, 11.6)][i], [0.0, PI * 0.5, PI][i], &"veteran", [&"aggressive", &"experienced", &"defensive"][i])
	Events.noise.emit(player.global_position, 60.0, &"shot", player); await sim(1.5)
	for i in 12: await sim(_step()); var near: Enemy = dir.enemies.reduce(func(a: Enemy, b: Enemy) -> Enemy: return a if a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position) else b); await _snap(near, false); _eyes(Vector3(11, 1.5, 14))
