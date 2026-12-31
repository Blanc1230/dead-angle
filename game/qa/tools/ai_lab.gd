extends Node
## Common ground of the AI tests: training map, director, opponents, a scripted player and fast simulated time.
const DUMMY := preload("res://qa/tools/ai_dummy_player.gd")
const ENEMY := preload("res://ai/enemy.tscn")
var map: MapRoot
var dir: AIDirector
var player: Node
var rng := RandomNumberGenerator.new()
var failed := 0
var checks := 0
var _log := PackedStringArray()
## Prints, and keeps the line for docs/qa/tmp/ai/<name>.txt, because long runs are trimmed on the console.
func note(...parts: Array) -> void:
	var s := "".join(parts.map(func(x: Variant) -> String: return str(x))); print(s); _log.append(s)
func open(id := "training", fast := 1.0) -> void:
	if QA.args.get("body", "stub") != "real": Enemy.body_script = load("res://qa/tools/ai_body_stub.gd")
	rng.seed = int(QA.args.get("seed", "1"))
	map = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(map); Game.map = map
	for i in 60:
		await get_tree().physics_frame
		if i > 3 and NavigationServer3D.map_get_iteration_id(map.get_world_3d().navigation_map) >= 2: break
	dir = AIDirector.new(); dir.name = "AIDirector"; add_child(dir); dir.setup(map); speed_up(fast)
## With --fixed-fps the engine already runs as fast as it can; otherwise simulated time is stretched.
func speed_up(k: float) -> void:
	if QA.args.has("fixed"): return
	Engine.time_scale = k; Engine.physics_ticks_per_second = int(120.0 * k); Engine.max_physics_steps_per_frame = maxi(8, int(k * 6.0))
func remove_player() -> void:
	Game.player = null
	if player: player.free()
	player = null
func add_player(at: Vector3) -> Node:
	remove_player(); player = DUMMY.new(); add_child(player); player.global_position = at; Game.player = player; return player
func add_enemy(at: Vector3, yaw := 0.0, difficulty: StringName = &"professional", who: StringName = &"experienced", posture: StringName = &"stand") -> Enemy:
	var s := EnemySpawn.new(); s.posture = posture; add_child(s); s.global_position = at; s.rotation.y = yaw
	var e: Enemy = ENEMY.instantiate(); add_child(e); e.setup(s, Game.difficulties[difficulty], rng, who); return e
func sim(seconds: float, stop := Callable()) -> void:
	var end := dir.now + seconds
	while dir.now < end:
		await get_tree().physics_frame
		if stop.is_valid() and stop.call(): return
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok: failed += 1
	note("  ", "ok   " if ok else "FAIL ", what)
func finish(name_: String) -> void:
	note("RESULT ", name_, " ", checks - failed, "/", checks, " passed"); _save(name_); set_meta(&"exit_code", 1 if failed else 0); Game.player = null; Game.map = null
func yaw_to(from: Vector3, to: Vector3) -> float: return atan2(-(to.x - from.x), -(to.z - from.z))
func _save(name_: String) -> void:
	var f := FileAccess.open("res://../docs/qa/tmp/ai/%s%s.txt" % [name_, QA.args.get("tag", "")], FileAccess.WRITE)
	if f: f.store_string("\n".join(_log) + "\n")
