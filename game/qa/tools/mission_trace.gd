extends Node
## Plays a mission and prints which nodes appeared in the frames just before each engine error.
## tools/gd headless -- --fixed-fps 60 -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/mission_trace.gd --mode=clearance
var recent: Array[String] = []
func run() -> void:
	Game.world = Node3D.new(); get_tree().root.add_child(Game.world)
	get_tree().node_added.connect(func(n: Node) -> void: recent.append("%d + %s %s" % [Engine.get_process_frames(), n.get_class(), n.get_path()]); if recent.size() > 4000: recent = recent.slice(2000))
	get_tree().node_removed.connect(func(n: Node) -> void: recent.append("%d - %s %s" % [Engine.get_process_frames(), n.get_class(), n.name]))
	Events.weapon_fired.connect(func(w: WeaponData, by: Node) -> void: recent.append("%d fired %s %s" % [Engine.get_process_frames(), w.id, by.name]))
	Events.flash_detonated.connect(func(_p: Vector3, _r: float, _b: Node) -> void: recent.append("%d flash" % Engine.get_process_frames()))
	Events.enemy_died.connect(func(e: Node, _i: DamageInfo) -> void: recent.append("%d died %s" % [Engine.get_process_frames(), e.name]))
	var c := MissionConfig.new(); c.map_id = StringName(QA.arg("map", "training")); c.mode = StringName(QA.arg("mode", "clearance")); c.difficulty = Game.difficulty(StringName(QA.arg("difficulty", "recruit"))); c.rng_seed = int(QA.number("seed", 46556)); Game.start_mission(c)
	while Game.state != Game.State.PLAYING: await _step()
	Game.player.controller = QABot.new(&"win")
	while Game.state == Game.State.PLAYING and Game.mission.elapsed < 60.0: await _step()
func _step() -> void:
	await get_tree().process_frame; var e := QA.watch.take_errors()
	if e.is_empty(): return
	print("TRACE frame ", Engine.get_process_frames(), " errors ", e.map(func(x: Dictionary) -> String: return x.text + " " + x.where)); var from := Engine.get_process_frames() - 3
	for r in recent.filter(func(s: String) -> bool: return s.get_slice(" ", 0).to_int() >= from).slice(-25): print("   ", r)
