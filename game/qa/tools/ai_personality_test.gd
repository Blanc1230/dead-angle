extends "res://qa/tools/ai_lab.gd"
## The same encounter for every personality: what they choose, how close they come, how much they hide.
func run() -> void:
	await open("training", 14.0); var n := int(QA.args.get("trials", "16")); var rows := {}
	note("personality     moves      hidden  closest  rounds  goes looking  choices")
	for who in Personality.IDS:
		var moved := 0.0; var hidden := 0.0; var close := 0.0; var rounds := 0; var looked := 0; var choices := {}; var total := 0.0
		for k in n:
			await _reset(); add_player(Vector3(4.5, 0, 0)); player.light_level = 0.6; player.immortal = true
			var e := add_enemy(Vector3(-6, 0, 0), -PI * 0.5, &"professional", who); add_enemy(Vector3(-8.5, 0, 0.4), -PI * 0.5, &"professional", &"cautious"); var last := e.global_position; var near := INF; var t0 := dir.now; var doing := -1
			while dir.now - t0 < 24.0:
				await get_tree().physics_frame
				moved += last.distance_to(e.global_position); last = e.global_position; near = minf(near, last.distance_to(player.global_position)); total += 1.0
				hidden += float(e.brain.fight.in_cover and not e.brain.fight._exposed or e.stance == &"crouch")
				if e.brain.fighting() and e.brain.fight.doing != doing: doing = e.brain.fight.doing; choices[FightBehaviour.NAMES[doing]] = int(choices.get(FightBehaviour.NAMES[doing], 0)) + 1
				if dir.now - t0 > 8.0: player.global_position = Vector3(4.5, 0, -4.5)           # steps out of sight
				if fmod(dir.now, 3.0) < 0.009 and e.senses.visible: e.gun.near_miss(0.3)
			close += near; rounds += e.gun.shots
		for k in n:
			await _reset(); add_player(Vector3(12, 0, 8)); player.light_level = 0.0; var e := add_enemy(Vector3(-10.5, 0, -3), PI, &"professional", who); e.brain.life._restless = false; await sim(0.5); Events.noise.emit(Vector3(-4, 0, -7), 16.0, &"object", player); await sim(12.0); looked += int(e.global_position.distance_to(e.home) > 1.0)
		rows[who] = [moved / n, hidden / total, close / n, float(rounds) / n, float(looked) / n]
		note("%-14s %5.1f m  %5.0f %%  %5.1f m  %5.1f   %d/%d           %s" % [who, moved / n, 100.0 * hidden / total, close / n, float(rounds) / n, looked, n, choices])
	check(rows[&"aggressive"][2] < rows[&"defensive"][2], "aggressive people come closer than defensive ones"); check(rows[&"defensive"][1] > rows[&"aggressive"][1], "defensive people hide more"); check(rows[&"nervous"][3] > rows[&"cautious"][3], "nervous people fire more than cautious ones"); check(rows[&"aggressive"][4] >= rows[&"defensive"][4], "aggressive people go looking more often")
	finish("personality")
func _reset() -> void:
	for e in dir.enemies.duplicate(): e.queue_free()
	remove_player()
	dir.evidence.clear(); await get_tree().physics_frame; await get_tree().physics_frame
