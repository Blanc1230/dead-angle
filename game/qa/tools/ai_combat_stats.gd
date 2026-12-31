extends "res://qa/tools/ai_lab.gd"
## Engagement statistics against a scripted player: time to the first shot and hit rate by distance.
## --difficulty=<id>|all --trials=10. The player walks from side to side in the lit corridor and never shoots.
func run() -> void:
	await open("training", 16.0)
	if QA.args.get("part", "") == "alert": await _alert(); finish("combat_alert"); return
	var which: String = QA.args.get("difficulty", "all"); var trials := int(QA.args.get("trials", "10"))
	var ids: Array[StringName] = [&"recruit", &"regular", &"professional", &"veteran", &"realism"]; var rows := {}
	if which != "all": ids = [StringName(which)]
	note("difficulty    dist  first shot (min)   hits/shots   hit rate   first hit after   100 health last")
	for id in ids:
		for dist: float in [5.0, 10.0, 16.0]:
			var t_shot := 0.0; var least := INF; var shots := 0; var hits := 0; var t_hit := 0.0; var got := 0; var fired := 0; var life := 0.0; var dead := 0
			for k in trials:
				for e in dir.enemies.duplicate(): e.queue_free()
				remove_player()
				await get_tree().physics_frame; await get_tree().physics_frame
				add_player(Vector3(-11 + dist, 0, 0)); player.light_level = 0.65; player.immortal = true; player.health = 1e9
				var e := add_enemy(Vector3(-11, 0, 0), -PI * 0.5, id, Personality.IDS[k % 6]); e.brain.life._restless = false; var start := dir.now; var first := -1.0; var hit_at := -1.0; var dead_at := -1.0; var way := 1.0
				while dir.now - start < 9.0:
					await get_tree().physics_frame
					if absf(player.global_position.z) > 0.6: way = -signf(player.global_position.z)
					player.velocity = Vector3(0, 0, way * 1.4); player.global_position.z += way * 1.4 / 120.0; player.global_position.x = maxf(player.global_position.x, e.global_position.x + 2.0)
					if first < 0.0 and e.gun.first_shot_at >= 0.0: first = e.gun.first_shot_at - start
					if hit_at < 0.0 and player.hits > 0: hit_at = dir.now - start
					if dead_at < 0.0 and player.damage_taken * Game.difficulties[id].damage_to_player >= 100.0: dead_at = dir.now - start
				if first >= 0.0: fired += 1; t_shot += first; least = minf(least, first)
				shots += e.gun.shots * e.gun.data.pellets; hits += player.hits
				if hit_at >= 0.0: got += 1; t_hit += hit_at
				if dead_at >= 0.0: dead += 1; life += dead_at
			note("%-13s %4.0f m   %.2f s (%.2f)   %4d/%-4d    %4.1f %%      %.2f s (%d/%d)    %.1f s (%d/%d)" % [id, dist, t_shot / maxi(fired, 1), least, hits, shots, 100.0 * hits / maxi(shots, 1), t_hit / maxi(got, 1), got, trials, life / maxi(dead, 1), dead, trials])
			rows["%s%d" % [id, int(dist)]] = [t_shot / maxi(fired, 1), float(hits) / maxi(shots, 1), least]
	for r: String in rows: check(rows[r][2] >= 0.35, "%s: no instant shot (%.2f s after appearing)" % [r, rows[r][2]])
	for id in ids: check(rows["%s5" % id][1] > rows["%s16" % id][1], "%s hits less at 16 m than at 5 m" % id)
	if ids.size() == 5:
		for d: int in [5, 10, 16]: check(rows["recruit%d" % d][0] > rows["realism%d" % d][0] and rows["recruit%d" % d][1] < rows["realism%d" % d][1], "recruit slower and worse than realism at %d m" % d)
	finish("combat")

## The worst case for the player: somebody already holds the weapon on the spot where the player steps out.
func _alert() -> void:
	for id: StringName in [&"recruit", &"professional", &"realism"]:
		var least := INF; var sum := 0.0; var n := 12; var low := INF; var seen_least := INF
		for k in n:
			for e in dir.enemies.duplicate(): e.queue_free()
			remove_player(); await get_tree().physics_frame; await get_tree().physics_frame
			add_player(Vector3(1.0, 0, -4.0)); player.light_level = 0.7; player.immortal = true; var e := add_enemy(Vector3(-6, 0, 0), -PI * 0.5, id, Personality.IDS[k % 6]); await sim(0.2)
			e.mind.known = true; e.mind.note(Vector3(1, 0, -2), 1.0, 0.8, &"sound", dir.now); e.brain.fight.under_fire(); await sim(1.2); e.gun.first_shot_at = -1.0; e.brain.fight.doing = FightBehaviour.Do.HOLD; e.brain.fight._until = dir.now + 5.0; e.gun.cease(); e.gun.hold(Vector3(1, 1.3, 0)); await sim(0.4)
			player.global_position = Vector3(1.0, 0, 0.0); var t0 := dir.now; var shots := e.gun.shots; var recognised := -1.0
			while dir.now - t0 < 4.0 and e.gun.shots == shots:
				await get_tree().physics_frame
				if recognised < 0.0 and e.senses.visible: recognised = dir.now
			if e.gun.shots > shots: least = minf(least, dir.now - t0); sum += dir.now - t0; seen_least = minf(seen_least, dir.now - recognised)
			for i in 200: low = minf(low, e.reaction(0.35))
		note("%-13s steps out in front of a raised weapon 7 m away: first shot after %.2f s on average, %.2f s at the fastest; %.2f s after recognition at the fastest" % [id, sum / n, least, seen_least])
		check(low >= 0.22 and seen_least >= 0.21, "%s: no reaction below 0.22 s (drawn minimum %.2f)" % [id, low])
