extends "res://qa/tools/audio_common.gd"
## Occlusion, doorways and room choice in the training map, checked against geometry and against the rendered signal.
var map: MapRoot
func ask(from: Vector3, to: Vector3) -> Acoustics.Solution:
	camera(from); await get_tree().physics_frame; var a := AudioDirector.acoustics; a.listen(get_viewport().get_camera_3d()); a.room = map.room_at(from); a.forget(); var s := Acoustics.Solution.new(); a.solve(to, 0.0, s); return s
func show(tag: String, from: Vector3, to: Vector3) -> Acoustics.Solution:
	var s := await ask(from, to); var d := (s.pos - from).normalized(); var straight := (to - from).normalized()
	print("%-34s straight %5.1f m  way %5.1f m  gain %6.1f dB  highs %6.1f dB @%5.0f Hz  clear %s  turned %4.0f deg  room %s" % [tag, from.distance_to(to), s.way, s.gain, s.hf, s.cutoff, s.clear, rad_to_deg(Vector2(d.x, d.z).angle_to(Vector2(straight.x, straight.z))), s.room.room_id if s.room else &"-"]); return s
func set_doors(open: float) -> void:
	for d in map.doors:
		if d is Door: (d as Door).openness = open; for l: DoorLeaf in (d as Door).leaves: l.angle = open * (l.limit_front if l.limit_front > 0.0 else -l.limit_back); l.goal = l.angle; l.rotation.y = l.hand * l.angle
	await wait(0.1)
func run() -> void:
	map = await load_map(&"training"); AudioDirector.enter_map(map); await ready_bank()
	print("doors ", map.doors.size(), " rooms ", map.rooms.size()); for d in map.doors: print("  door ", d.global_position, " ", (d as Door).style if d is Door else "")
	var ear := Vector3(-9, 1.6, 0); var a := await show("corridor, 8 m ahead", ear, Vector3(-1, 1.5, 0)); check(a.clear and a.gain > -0.5, "open line of hearing is untouched")
	for open: float in [0.0, 1.0]:
		await set_doors(open); print("--- doors ", "open" if open > 0.5 else "closed")
		await show("room next door, near its door", ear, Vector3(-8.5, 1.5, -4)); await show("two rooms away", ear, Vector3(0.5, 1.5, -5)); await show("room across the corridor", Vector3(-8.5, 1.6, -5), Vector3(-7.5, 1.5, 5)); await show("behind a crate", Vector3(-9, 1.6, -3.2), Vector3(-9, 0.4, -7.2))
	# cost
	var s := Acoustics.Solution.new(); var ac := AudioDirector.acoustics; ac.rays = 0; ac.paths = 0; var t := Time.get_ticks_usec()
	for i in 400: ac.forget(); ac.solve(Vector3(randf_range(-12, 12), 1.4, randf_range(-8, 8)), 0.0, s)
	var us := Time.get_ticks_usec() - t; print("400 solutions: %.1f us each, %.1f rays, %.2f paths each" % [us / 400.0, ac.rays / 400.0, ac.paths / 400.0]); check(us / 400.0 < 400.0, "one solution costs less than 0.4 ms")
	await rooms(); finish("acoustics")
## Decay and level of every reverb bus, and that a sound excites the reverb of its own room.
func rooms() -> void:
	AudioDirector.ambience.data = {}; AudioDirector.voices.stop_all(); await wait(1.5); var taps := {}; var c := AudioStreamWAV.new(); c.format = AudioStreamWAV.FORMAT_16_BITS; c.mix_rate = 44100; var d := PackedByteArray(); d.resize(882)
	for i in 441: d.encode_s16(i * 2, int(randf_range(-1, 1) * 30000.0 * exp(-i / 90.0)))
	c.data = d
	for b: StringName in AudioMixer.REVERBS: taps[b] = tap(b, 6.0); var p := AudioStreamPlayer.new(); p.stream = c; p.bus = b; add_child(p); p.play()
	await wait(5.0); var decay := {}
	for b: StringName in taps:
		var x := untap(b, taps[b]); var env := PackedFloat32Array(); var total := 0.0; var back := PackedFloat32Array(); var n := 441
		for i in range(0, x.size() - n, n):
			var q := 0.0
			for k in n: q += x[i + k].length_squared()
			env.append(q); total += q
		var run := total; var t5 := -1.0; var t25 := -1.0
		for i in env.size():
			var l := 10.0 * log(maxf(run, 1e-20) / total) / log(10.0); run -= env[i]
			if l < -5.0 and t5 < 0.0: t5 = i * 0.01
			if l < -25.0 and t25 < 0.0: t25 = i * 0.01
		decay[b] = (t25 - t5) * 3.0; print("  %-12s decay %.2f s  energy %.1f dB" % [b, decay[b], 10.0 * log(total) / log(10.0)])
	check(decay[&"RvStairwell"] > decay[&"RvLarge"] and decay[&"RvLarge"] > decay[&"RvMedium"], "rooms decay in the intended order")
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = 44100; var nd := PackedByteArray(); nd.resize(88210); var low := 0.0
	for i in 44105: low = lerpf(low, randf_range(-1, 1), 0.35); nd.encode_s16(i * 2, int(low * 12000.0))
	w.data = nd; var e := SoundBank.Entry.new(); e.id = &"noise"; e.streams = [w]; e.bus = &"Foley"; e.reach = 2.4; e.loop = true; e.priority = 99
	for q: StringName in ReverbSends.PRESETS:                                          # how much a room answers at the reach of a sound
		var r := map.room_at(Vector3(-8.5, 1, -5)); r.reverb = q; camera(Vector3(-8.5, 1.6, -4)); AudioDirector.set_listener_room(r); var rv: StringName = ReverbSends.PRESETS[q][0]; var h := AudioDirector.voices.play(e, Vector3(-8.5, 1.6, -6.4)); await wait(1.6); var a := tap(&"Foley", 1.0); var o := tap(rv, 1.0); await wait(0.5); var dry := rms_db(untap(&"Foley", a)); var wet := rms_db(untap(rv, o)) + AudioServer.get_bus_volume_db(AudioServer.get_bus_index(rv)); AudioDirector.voices.stop(h, 0.02); await wait(0.2); print("  %-12s wet %.1f dB below dry at the reach of the sound" % [q, dry - wet])
	var here := map.room_at(Vector3(-8.5, 1, -5)); camera(Vector3(-8.5, 1.6, -4)); AudioDirector.set_listener_room(here)
	for want: Array in [[&"stairwell", &"RvStairwell", -30.0], [&"room_soft", &"RvSoft", -45.0]]:
		here.reverb = want[0]; await wait(1.0); var a := tap(want[1], 2.0); var o := tap(&"RvGarage", 2.0); var y := tap(&"Foley", 2.0); AudioDirector.play(&"knock_wood", Vector3(-7, 1, -6)); await wait(1.0); var dry := peak_db(untap(&"Foley", y)); var la := peak_db(untap(want[1], a)); var lo := peak_db(untap(&"RvGarage", o)); check(la - dry > want[2] and la - lo > 30.0, "a knock in a %s: dry peak %.0f dB, %s peak %.0f dB, another room %.0f dB" % [want[0], dry, want[1], la, lo])
