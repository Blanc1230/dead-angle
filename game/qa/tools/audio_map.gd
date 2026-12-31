extends "res://qa/tools/audio_common.gd"
## How a finished map sounds: --map=<id> [--out=dir]. Prints glazing, openings and emitters, then renders a few places.
## --survey instead of the rendering: every room in a few seconds, see survey().
func run() -> void:
	await ready_bank(); var id := StringName(QA.arg("map", "residence")); var t := Time.get_ticks_msec(); var map := await load_map(id); print("loaded in %d ms" % (Time.get_ticks_msec() - t)); camera(map.player_starts[0].global_position + Vector3.UP * 1.6)
	t = Time.get_ticks_usec(); AudioDirector.enter_map(map); print("enter_map %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0)); var amb := AudioDirector.ambience; var line := ""
	for r in map.rooms: line += "%s[%s] %.2f%s  " % [r.room_id, ReverbSends.of_room(r), amb.exposure.get(r, 0.0), " out" if r.exterior else ""]
	print("rooms ", map.rooms.size(), ": ", line); print("openings to the outside: ", amb._openings.size(), "  emitters: ", amb._emitters.map(func(e: SoundEmitter) -> String: return "%s@%s" % [e.sound, e.global_position.snapped(Vector3.ONE * 0.1)]))
	if QA.args.has("survey"): survey(map); finish("survey " + id); return
	for r in map.rooms:
		if QA.args.has("rooms") and not QA.arg("rooms", "").split(",").has(String(r.room_id)): continue
		if not QA.args.has("rooms") and r != map.rooms[0] and r != map.room_at(map.player_starts[0].global_position + Vector3.UP): continue
		var c := r.global_position; c.y += -r.size.y * 0.5 + 1.6; camera(c); AudioDirector.set_listener_room(r); await wait(3.5); var b := await record(&"Master", 6.0); save("map_%s_%s" % [id, r.room_id], b); print("ROOM %-12s rms %6.1f dB  voices %d  beds %s" % [r.room_id, rms_db(b), AudioDirector.voices.active(), amb._beds.filter(func(q: AmbiencePlayer.Bed) -> bool: return q.node.playing).map(func(q: AmbiencePlayer.Bed) -> String: return "%s %.0f" % [q.id, q.db])])
	finish("map")

const HEARD := -60.0                  ## LUFS at the ear from which a noise counts as heard
## What the game itself does in the middle of every room, on a clock of our own: the beds, one hour of building noises with
## their level at the ear, and how often an emitter has to start its loop again within five seconds.
func survey(map: MapRoot) -> void:
	var amb := AudioDirector.ambience; var v := AudioDirector.voices; amb.set_process(false); v.set_process(false); var spots: Array = amb.data.spots; var due := {}; var heard := {}; var loud := {}; var beds := {}; var glazed := 0; var hours := 0; var cut: Array[String] = []
	for r in map.rooms:
		if r.exterior: continue
		hours += 1; camera(amb.ears(r)[0]); AudioDirector._hear(); AudioDirector.set_listener_room(r); v.stop_all(); amb._playing.clear(); amb._blend_openings(); amb._mix_beds(); glazed += int(float(amb.exposure.get(r, 0.0)) >= 0.05)
		for b in amb._beds: if b.want > -60.0: beds[b.id] = beds.get(b.id, 0) + 1
		var till := v.clock + 3600.0
		for i in spots.size(): amb._due[i] = v.clock + randf() * float(spots[i][2])
		while true:
			var first := 0
			for i in spots.size(): if amb._due[i] < amb._due[first]: first = i
			if amb._due[first] > till: break
			v.clock = amb._due[first] + 0.001; amb.last_thunder = v.clock - 100.0; var id: StringName = spots[first][0]; due[id] = due.get(id, 0) + 1; amb._serve_spots()
			for q in v.voices:
				if not q.on: continue
				if q.e.id == id: var l := q.level() - 20.0 * VoicePool._log10(maxf(q.sol.way / q.e.reach, 1.0)); heard[id] = heard.get(id, 0) + int(l > HEARD); loud.get_or_add(id, []).append(l)
				v._end(q)
		v.stop_all(); amb._playing.clear(); var starts := 0; var last := {}
		for i in 25:
			amb._serve_emitters(); v._process(0.2)
			for e: Variant in amb._playing: starts += int(last.has(e) and last[e] != amb._playing[e]); last[e] = amb._playing[e]
		if starts > 0: cut.append("%s %d" % [r.room_id, starts])
	print("SURVEY ", map.map_id, ": ", hours, " inner rooms, ", glazed, " with glazing to the outside; beds in rooms: ", beds)
	for q: Array in spots:
		var l: Array = loud.get(q[0], []); l.sort(); print("  %-16s per hour due %5.1f, heard %5.1f, level at the ear %s" % [q[0], due.get(q[0], 0) / float(hours), heard.get(q[0], 0) / float(hours), "%.0f / %.0f / %.0f LUFS" % [l[0], l[l.size() / 2], l[-1]] if not l.is_empty() else "-"])
	check(cut.is_empty(), "no loop starts again within five seconds %s" % [cut]); check(glazed > 0 or map.map_id == &"training", "somewhere in the building the outside is heard through glass")
	check(spots.all(func(q: Array) -> bool: return heard.get(q[0], 0) >= due.get(q[0], 0) * 0.25), "every noise of the building reaches the ear, most of them in most rooms")
