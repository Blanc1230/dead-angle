extends "res://qa/tools/ai_lab.gd"
## Behaviour checks: looking into a noise, reports with delay, tokens, stun, evidence, dark rooms, orders.
var said: Array[StringName] = []
func run() -> void:
	await open("training", 12.0); Events.enemy_said.connect(func(_e: Node, k: StringName) -> void: said.append(k))
	add_player(Vector3(12, 0, -8)); player.light_level = 0.0
	var part: String = QA.args.get("part", "all")
	if part in ["all", "look"]: await _investigation()
	if part in ["all", "rest"]: await _report(); await _evidence(); await _stun(); await _tokens(); await _order(); await _dismiss(); await _decoy(); await _friendly_fire()
	finish("behaviour")
func clear() -> void:
	for e in dir.enemies.duplicate(): e.queue_free()
	dir.evidence.clear(); said.clear(); await get_tree().physics_frame; await get_tree().physics_frame

func _investigation() -> void:
	note("INVESTIGATION"); var reached := 0; var home := 0; var n := 18; var quick := INF; var slow := 0.0; var went := 0
	for i in n:
		await clear(); var who: StringName = Personality.IDS[i % 6]; var e := add_enemy(Vector3(-10.5, 0, -3), PI, &"veteran", who); e.brain.life._restless = false; e.brain.vigilance = 0.6
		await sim(1.0); var at := Vector3(-3.0, 0, -7.0) if i % 2 else Vector3(-6, 0, 4.5); var t0 := dir.now; var focus := Vector3.INF; var near := INF; var first := -1.0
		Events.noise.emit(at, 36.0, &"object", player)
		while dir.now - t0 < 75.0:
			await get_tree().physics_frame
			if e.state == &"investigating" and focus == Vector3.INF: focus = e.brain.hunt.focus; went += 1
			if first < 0.0 and e.flat_speed() > 0.3: first = dir.now - t0
			if focus != Vector3.INF: near = minf(near, e.global_position.distance_to(focus))
			if e.state == &"idle" and dir.now - t0 > 6.0: break
		quick = minf(quick, first if first > 0.0 else INF); slow = maxf(slow, first); reached += int(near < 1.6); home += int(e.state == &"idle" and e.global_position.distance_to(e.home) < 0.8)
		note("  %s: went %s, closest to the estimate %.1f m, estimate off by %.1f m, first step after %.1f s, ended %s" % [who, focus != Vector3.INF, near, focus.distance_to(at) if focus != Vector3.INF else -1.0, first, e.state])
	check(went >= n * 0.5 and went < n, "%d of %d went to look" % [went, n]); check(reached == went, "all of them reached the estimated point (%d)" % reached); check(home >= n - 2, "and returned to their place (%d)" % home); check(quick > 0.6, "nobody jumps up at once (fastest %.1f s)" % quick)

func _report() -> void:
	note("REPORT"); await clear(); var a := add_enemy(Vector3(-10, 0, 0.3), 0.0, &"realism"); var b := add_enemy(Vector3(-4, 0, 0.3), 0.0, &"realism"); var c := add_enemy(Vector3(10.5, 0, 7.5), 0.0, &"realism", &"cautious")
	for e: Enemy in [a, b, c]: e.brain.life._restless = false
	await sim(0.5); var t0 := dir.now; var n := 0; var heard := [-1.0]
	for i in 5: n = maxi(n, dir.squad.inform(a, Vector3(-6, 0, -7), 1.0, 0.8, false))            # words get lost now and then
	await sim(5.0, func() -> bool:
		if b.mind.source == &"report": heard[0] = dir.now - t0
		return heard[0] >= 0.0)
	check(heard[0] > 0.6, "companion 6 m away learns it after %.2f s (%d reached)" % [heard[0], n]); check(b.mind.pos.distance_to(Vector3(-6, 0, -7)) > 0.2, "approximately only (%.1f m off, error %.1f)" % [b.mind.pos.distance_to(Vector3(-6, 0, -7)), b.mind.error]); check(c.mind.confidence == 0.0, "far companion behind doors learns nothing")
	dir.squad.inform(b, Vector3(-6, 0, -7), 1.0, 0.8, true); a.mind.forget(); var info := DamageInfo.new(); info.amount = 500.0; b.take_damage(info); await sim(4.0); check(a.mind.source != &"report", "a dead man finishes no sentence")

func _evidence() -> void:
	note("EVIDENCE"); var noticed := 0; var n := 10
	for i in n:
		await clear(); var e := add_enemy(Vector3(-9, 0, -7.5), PI, &"realism", &"experienced"); e.brain.life._restless = false; await sim(0.3); var d: Door = map.doors[0]; d.request_open(player); await sim(6.0); noticed += int(e.state != &"idle"); d.request_close(null); await sim(1.5)
	check(noticed >= n * 0.5 and noticed < n + 1, "a door opened by somebody else in view: noticed by %d of %d" % [noticed, n])
	await clear(); var w := add_enemy(Vector3(-9, 0, -7.5), PI, &"professional"); var v := add_enemy(Vector3(-6, 0, -3.5), 0.0, &"professional"); w.brain.life._restless = false; v.brain.life._restless = false; await sim(0.3); var info := DamageInfo.new(); info.amount = 500.0; info.direction = Vector3.LEFT; v.take_damage(info); await sim(3.0)
	check(not w.brain.calm() and w.mind.known, "sees a companion fall: %s" % w.state); check(w.mind.pos.distance_to(player.global_position) > 4.0, "but does not know where the shot came from")
	await clear(); var r := add_enemy(Vector3(-7, 0, 6.5), 0.0); r.brain.life._restless = false; await sim(0.3); Events.light_switched.emit(&"south_w", false, player); await sim(2.5); check(r.state != &"idle", "light goes out in the room: %s" % r.state)

func _stun() -> void:
	note("STUN"); await clear(); var e := add_enemy(Vector3(-6, 0, 0), PI * 0.5); await sim(0.3); Events.flash_detonated.emit(Vector3(-9, 0.3, 0), 9.0, player); await sim(0.2); check(e.state == &"stunned", "flash in view stuns (%.1f s)" % (e.stun_until - dir.now)); var before := e.stun_until; e.stun(0.5); check(e.stun_until == before, "repeated stuns do not add up")
	await sim(e.stun_until - dir.now + 1.0); check(e.state != &"stunned", "and wears off: %s" % e.state)
	await clear(); e = add_enemy(Vector3(-6, 0, -5), PI * 0.5); await sim(0.3); Events.flash_detonated.emit(Vector3(-9, 0.3, 4), 9.0, player); await sim(0.2); check(e.stun_until < dir.now + 0.9, "behind walls hardly anything")

func _tokens() -> void:
	note("TOKENS"); await clear(); player.global_position = Vector3(2, 0, -7.5); player.light_level = 0.7; player.immortal = true
	for i in 7: add_enemy([Vector3(-8, 0, -3), Vector3(-6, 0, 4), Vector3(8, 0, -3), Vector3(9, 0, 5), Vector3(-1, 0, 5), Vector3(3, 0, 4), Vector3(-11, 0, 0)][i], 0.0, &"veteran", [&"aggressive", &"experienced", &"aggressive", &"unpredictable"][i % 4])
	await sim(0.5); Events.noise.emit(Vector3(1, 0, -6), 70.0, &"shot", player); var most := 0; var starts: Array[float] = []; var last := -1.0; var t0 := dir.now; var peak := 0; var moved_side := 0.0
	while dir.now - t0 < 60.0:
		await get_tree().physics_frame
		most = maxi(most, dir.squad.pushers.size() + dir.squad.flankers.size()); peak = maxi(peak, dir.squad.in_fight())
		if dir.squad.last_start != last: last = dir.squad.last_start; starts.append(last)
		if fmod(dir.now, 5.0) < 0.01: moved_side = -moved_side; player.global_position = Vector3(2 + randf_range(-1, 1), 0, -7.5)
	var gap := INF
	for i in range(1, starts.size()): gap = minf(gap, starts[i] - starts[i - 1])
	check(most <= 2, "never more than two push or flank at once (most %d, %d in the fight)" % [most, peak]); check(gap > 2.4, "starts at least %.1f s apart (%d starts)" % [gap, starts.size()])
	var fl := said.filter(func(k: StringName) -> bool: return String(k).begins_with("AI_FLANK")).size(); note("  flanks announced ", fl, ", lines spoken ", said.size())

func _order() -> void:
	note("ORDER"); await clear(); player.global_position = Vector3(12, 0, -8); player.light_level = 0.0; var e := add_enemy(Vector3(-11, 0, 7), 0.0, &"regular", &"defensive"); await sim(0.3); e.assault(Vector3(9.5, 0, 3)); var best := [INF]
	await sim(45.0, func() -> bool: best[0] = minf(best[0], e.global_position.distance_to(Vector3(9.5, 0, 3))); return best[0] < 3.0)
	check(best[0] < 3.0, "assault brings even a defensive one there (%.1f m)" % best[0]); await sim(40.0); check(not e.brain.calm(), "and he keeps hunting: %s" % e.state)

func _dismiss() -> void:
	note("FAINT NOISE"); var stayed := 0
	for i in 8:
		await clear(); var e := add_enemy(Vector3(-10.5, 0, -3), PI, &"recruit", &"defensive"); e.brain.life._restless = false; await sim(0.5); Events.noise.emit(Vector3(-6, 0, -7), 8.0, &"step", player); await sim(14.0); stayed += int(e.global_position.distance_to(e.home) < 0.6)
	check(stayed >= 5, "a defensive recruit mostly stays put after faint steps (%d of 8)" % stayed)

func _decoy() -> void:
	note("DECOY"); await clear(); player.global_position = Vector3(12, 0, -8); player.light_level = 0.0; var e := add_enemy(Vector3(-10.5, 0, 0), -PI * 0.5, &"professional", &"aggressive"); e.brain.life._restless = false; e.brain.vigilance = 0.6; await sim(0.5); var at := Vector3(-2, 0, 0.5); var came := false; var again := 0; var t0 := dir.now; var next := dir.now; var left := -1.0
	while dir.now - t0 < 60.0:
		await get_tree().physics_frame
		if dir.now >= next: next = dir.now + 1.0; Events.noise.emit(at, 18.0, &"decoy", player)
		came = came or e.global_position.distance_to(at) < 3.0
		if e.brain.hunt.fooled_by(at) and left < 0.0: left = dir.now
		if left > 0.0 and dir.now > left + 20.0 and e.brain.hunting(): again += 1
	check(came, "a decoy draws him over"); check(left > 0.0 and again < 120, "but only once: fooled after %.0f s, then ignored" % (left - t0))

## Friends in the line: a crowd fires at the player for a minute; how much do they hurt each other?
func _friendly_fire() -> void:
	note("FRIENDLY FIRE"); await clear(); player.global_position = Vector3(1.5, 0, 0); player.light_level = 0.8; player.immortal = true; player.hits = 0; var hurt := 0.0; var shots := 0
	for i in 6: add_enemy([Vector3(-9, 0, 0), Vector3(-7, 0, 0.4), Vector3(-5.5, 0, -0.4), Vector3(9, 0, 0.2), Vector3(11, 0, -0.4), Vector3(0.6, 0, 4)][i], 0.0 if i == 5 else (-PI * 0.5 if i < 3 else PI * 0.5), &"professional", Personality.IDS[i])
	await sim(60.0)
	for e in dir.enemies: hurt += 100.0 - e.health; shots += e.gun.shots
	check(shots > 60 and hurt < 60.0, "%d shots by six people from both ends of a corridor cost their own side %.0f health, the player was hit %d times" % [shots, hurt, player.hits])
