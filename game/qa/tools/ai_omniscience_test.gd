extends "res://qa/tools/ai_lab.gd"
## The same fight twice, with the player hidden in different places after he vanished. If any code knew more than eyes and
## ears tell, the two runs would differ. Update rates are held constant: they follow the camera, change rounding and nothing else. Also checks the source: only perception.gd may name the player's transform.
const HIDE: Array[Vector3] = [Vector3(11.5, 0, 7.8), Vector3(-11.8, 0, 7.8)]
func run() -> void:
	_grep(); await open("training", 8.0)
	var logs: Array = []
	for k in 2: logs.append(await _scene(HIDE[k]))
	var same := 0; var n := mini(logs[0].size(), logs[1].size()); var first := -1; var worst := 0.0
	for i in n:
		var d := (logs[0][i] as Vector3).distance_to(logs[1][i]); worst = maxf(worst, d)
		if d < 0.02: same += 1
		elif first < 0: first = i
	check(n > 100 and first < 0, "%d of %d recorded positions and beliefs identical (largest difference %.3f m, first at sample %d)" % [same, n, worst, first])
	finish("omniscience")
func _scene(hidden: Vector3) -> Array:
	Enemy._count = 0; rng.seed = 5
	if dir: dir.queue_free(); await get_tree().physics_frame; await get_tree().physics_frame
	for d in map.doors: d.request_close(null)
	for i in 240: await get_tree().physics_frame
	dir = AIDirector.new(); add_child(dir); dir.budget_us = 1 << 30; dir.lod = false; dir.setup(map)
	add_player(Vector3(1.8, 0, -7.6)); player.immortal = true; player.light_level = 0.8
	var list: Array[Enemy] = []
	for i in 5: list.append(add_enemy([Vector3(-2, 0, -2.5), Vector3(-6, 0, -5), Vector3(8, 0, -3), Vector3(2, 0, 4), Vector3(-3, 0, 0)][i], PI if i > 1 else -PI * 0.5, &"veteran", Personality.IDS[i]))
	var start := dir.now
	await sim(6.0); var contact := 0
	for e in list: contact += int(e.mind.known)
	player.global_position = hidden; player.light_level = 0.0; player.velocity = Vector3.ZERO           # silent, dark, behind walls
	note("  contact with %d of 5 when the player vanishes to %s" % [contact, hidden])
	var out: Array = []; var until := start + 6.0; var saw := 0
	for s in 60:
		until += 0.5; await sim(until - dir.now)
		for e in list:
			saw += int(e.senses.visible and dir.now - start > 7.0)
			if s < 30: out.append(e.global_position); out.append(e.mind.pos)
	var err := 0.0
	for e in list: err += e.mind.pos.distance_to(hidden) / list.size(); e.queue_free()
	note("  after 30 s beliefs are on average %.1f m wrong, sightings in the dark corner %d, states %s" % [err, saw, ", ".join(list.map(func(e: Enemy) -> String: return String(e.state)))])
	await get_tree().physics_frame; return out
func _grep() -> void:
	note("SOURCE"); var bad := PackedStringArray(); var rx := RegEx.create_from_string("Game\\.player|player_spawned|\\b(source|by|_by|from_node|info\\.source)\\b\\s*(as\\s+\\w+\\s*\\))?\\.(global_position|global_transform|position|eye_position|global_basis)|get_first_node_in_group|camera")
	for f in DirAccess.get_files_at("res://ai"):
		if not f.ends_with(".gd") or f == "perception.gd": continue
		var i := 0
		for line in FileAccess.get_file_as_string("res://ai/" + f).split("\n"):
			i += 1
			if f == "ai_debug.gd" and line.contains("get_viewport().get_camera_3d()") and not line.contains("player"): continue      # projects its labels to the screen
			if rx.search(line.get_slice("##", 0)): bad.append("%s:%d %s" % [f, i, line.strip_edges()])
	for b in bad: note("  ", b)
	check(bad.is_empty(), "only perception.gd reads the player's transform")
