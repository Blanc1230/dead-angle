extends "res://qa/tools/audio_common.gd"
## Twelve opponents and the player fire at once for 20 s: voices stay within 48, no nodes appear, the update stays cheap.
func run() -> void:
	var map := await load_map(&"training"); AudioDirector.enter_map(map); await ready_bank(); camera(Vector3(-8.5, 1.6, -4)); AudioDirector.set_listener_room(map.room_at(Vector3(-8.5, 1.6, -4)))
	var foes: Array[Node3D] = []; var W: Array = Game.weapons.values()
	for i in 12: var n := Node3D.new(); add_child(n); n.position = Vector3(randf_range(-12, 12), 0, randf_range(-8, 8)); foes.append(n); Events.enemy_spawned.emit(n)
	for id: StringName in SoundBank.entries: SoundBank.find(id)
	await wait(1.0); var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var objects := Performance.get_monitor(Performance.OBJECT_COUNT); var most := 0; var most_obj := 0.0; var t := 0.0; var calls := 0; var cost := 0; var next := PackedFloat32Array(); next.resize(12); var own := 0.0; var step := 0.0; var frames := 0; var upd := 0.0; var upd_max := 0.0
	while t < 20.0:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; frames += 1; var u := Time.get_ticks_usec()
		for i in 12:
			if t > next[i]: next[i] = t + randf_range(0.08, 0.35); AudioDirector.shot(W[i % W.size()], foes[i].position + Vector3.UP * 1.4, false); calls += 1; AudioDirector.play(&"impact_concrete", Vector3(-8, 1, -3) + Vector3(randf(), randf(), randf())); AudioDirector.play(&"casing_rifle", foes[i].position); calls += 2
		if t > own: own = t + 0.09; AudioDirector.shot(W[1], Vector3.ZERO, true); AudioDirector.pass_by(Vector3(-12, 1.6, -4), Vector3(0, 1.7, -3.6)); calls += 2
		if t > step: step = t + 0.1; var f: Node3D = foes[randi() % 12]; AudioDirector.footstep(&"wood", f.position, randf_range(0.8, 4.5), false); AudioDirector.footstep(&"concrete", Vector3.ZERO, 3.5, true); Events.enemy_said.emit(f, &"AI_CONTACT_1"); calls += 3
		cost += Time.get_ticks_usec() - u; var s := AudioDirector.stats(); most = maxi(most, s.voices); most_obj = maxf(most_obj, Performance.get_monitor(Performance.OBJECT_COUNT))
		u = Time.get_ticks_usec(); AudioDirector.voices._process(0.0); var m := (Time.get_ticks_usec() - u) / 1000.0; upd += m; upd_max = maxf(upd_max, m)
	var st := AudioDirector.stats(); print("calls ", calls, " stats ", st, " objects ", objects, " -> max ", most_obj)
	check(most <= 48, "at most %d voices at once (limit 48)" % most); check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) == nodes, "node count unchanged: %d" % nodes); check(most_obj - objects < 400.0, "objects grew by %d at most" % (most_obj - objects))
	check(upd / frames < 1.0, "voice update %.3f ms on average, %.2f ms at worst; calls %.1f us each" % [upd / frames, upd_max, float(cost) / calls]); await wait(6.0)
	check(Performance.get_monitor(Performance.OBJECT_COUNT) - objects < 60.0, "objects after the fight: %+d" % (Performance.get_monitor(Performance.OBJECT_COUNT) - objects)); check(AudioDirector.voices.active() <= 6, "voices left: %d" % AudioDirector.voices.active()); finish("stress")
