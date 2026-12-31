extends "res://qa/tools/audio_common.gd"
## Renders representative moments through the real mixer: --part=guns|steps|amb_residence|amb_ward17|amb_level38 --out=<dir>. analyse.py reads them.
var map: MapRoot
func take(name: String, seconds: float, act: Callable) -> void:
	var t := tap(&"Master", seconds + 8.0); await act.call(); await wait(maxf(0.05, seconds)); var b := untap(&"Master", t); save(name, b); print("MIX %-34s peak %6.1f dB  rms %6.1f dB  %.1f s" % [name, peak_db(b), rms_db(b), b.size() / RATE])
func run() -> void:
	await ready_bank(); var part := QA.arg("part", "guns"); Settings.set_value(&"audio/dynamic_range", QA.arg("range", "medium"))
	if part.begins_with("amb_"): await ambiences(StringName(part.trim_prefix("amb_"))); finish(part); return
	map = await load_map(&"training"); AudioDirector.enter_map(map); AudioDirector.ambience.data = {}; await wait(1.5)
	if part == "guns": await guns()
	else: await steps()
	finish(part)
func stand(at: Vector3, reverb: StringName, yaw := 0.0) -> void:
	camera(at, yaw); var r := map.room_at(at); r.reverb = reverb; AudioDirector.set_listener_room(r); AudioDirector.mixer.recover(); await wait(0.2)
func burst(w: StringName, n: int, at: Vector3, own: bool) -> void:
	var d: WeaponData = Game.weapons[w]
	for i in n: AudioDirector.shot(d, at, own); await wait(60.0 / d.rounds_per_minute)
func guns() -> void:
	var ear := Vector3(-8.5, 1.6, -4)
	for r: StringName in [&"room_small", &"room_medium", &"room_large", &"corridor", &"outdoor"]: await stand(ear, r); await take("own_halden6_x5_" + r, 1.8, func() -> void: await burst(&"halden6", 5, ear, true)); await wait(0.6)
	for w: StringName in [&"tern9", &"kitec", &"orsk12", &"lode9"]: await stand(ear, &"room_medium"); await take("own_%s_x1" % w, 1.3, func() -> void: AudioDirector.shot(Game.weapons[w], ear, true)); await wait(0.4)
	await stand(ear, &"room_medium"); await take("foe_halden6_same_room_6m", 1.6, func() -> void: await burst(&"halden6", 4, Vector3(-4.6, 1.4, -7.8), false)); await wait(0.5)
	await stand(Vector3(-9, 1.6, 0), &"corridor", PI); await take("foe_halden6_closed_door", 1.6, func() -> void: await burst(&"halden6", 4, Vector3(-9.0, 1.4, -5.0), false)); await wait(0.5)
	for d in map.doors: (d as Door).openness = 1.0; for l: DoorLeaf in (d as Door).leaves: l.angle = l.limit_front; l.rotation.y = l.hand * l.angle
	await wait(0.4); await take("foe_halden6_open_door", 1.6, func() -> void: await burst(&"halden6", 4, Vector3(-9.0, 1.4, -5.0), false)); await wait(0.5)
	await take("foe_halden6_far_rooms", 1.8, func() -> void: await burst(&"halden6", 4, Vector3(10.5, 1.4, 7.5), false))
func steps() -> void:
	var ear := Vector3(-8.5, 1.6, -4); await stand(ear, &"room_medium")
	for s: StringName in [&"concrete", &"wood", &"tile", &"vinyl", &"carpet", &"metal", &"wet", &"soil", &"glass"]:
		await take("own_steps_" + s, 0.3, func() -> void:
			for i in 5: AudioDirector.footstep(s, ear, 1.9, true); await wait(0.42))
	for s: StringName in [&"concrete", &"wood", &"carpet"]:
		await take("foe_steps_5m_" + s, 0.3, func() -> void:
			for i in 5: AudioDirector.footstep(s, Vector3(-4.8, 0, -7.4), 1.9, false); await wait(0.42))
	await take("own_reload_halden6", 0.6, func() -> void:
		Events.weapon_changed.emit(Game.weapons[&"halden6"])
		for q: Array in [[&"mag_release", 0.1], [&"mag_out", 0.55], [&"mag_pouch", 0.6], [&"mag_guide", 0.2], [&"mag_in", 0.5], [&"bolt_release", 0.1]]: AudioDirector.play_first_person(q[0]); await wait(q[1]))
	await take("door_wood_normal", 0.8, func() -> void:
		for q: StringName in [&"door_wood_handle", &"door_wood_open", &"door_wood_close"]: AudioDirector.play(q, Vector3(-7, 1, -6)); await wait(0.6))
	await take("glass_shatter", 3.0, func() -> void: AudioDirector.play(&"glass_shatter", Vector3(-6, 1.4, -6)))
	await take("enemy_alert_4m", 0.8, func() -> void: AudioDirector.play(&"voice_alert", Vector3(-5.5, 1.5, -6)))
## A small stand-in building: an outer room with glazing, an inner room, and open ground, so that no finished map is needed.
func ambiences(id: StringName) -> void:
	map = MapRoot.new(); map.map_id = id; add_child(map); camera(Vector3.ZERO)
	for q: Array in [[&"front", Vector3(0, 1.5, 0), Vector3(8, 3, 8), {&"residence": &"room_medium", &"ward17": &"room_medium", &"level38": &"room_large"}[id], false, 0.75], [&"inner", Vector3(-10, 1.5, 0), Vector3(8, 3, 8), {&"residence": &"room_soft", &"ward17": &"corridor", &"level38": &"room_small"}[id], false, 0.0], [&"open", Vector3(12, 1.5, 0), Vector3(14, 6, 14), &"exterior", true, 1.0]]:
		var r := RoomVolume.new(); r.room_id = q[0]; r.position = q[1]; r.size = q[2]; r.reverb = q[3]; r.exterior = q[4]; r.set_meta(&"exposure", q[5]); map.add_child(r); map.rooms.append(r)
	await get_tree().physics_frame; AudioDirector.enter_map(map); await wait(0.5)
	for q: Array in [["glazed_room", 0, 17.0], ["inner_room", 1, 12.0], ["outside", 2, 12.0]]:
		camera(map.rooms[q[1]].position); AudioDirector.set_listener_room(map.rooms[q[1]]); await wait(4.0); await take("amb_%s_%s" % [id, q[0]], q[2], func() -> void: pass)
	camera(Vector3(2, 1.6, 0)); AudioDirector.set_listener_room(map.rooms[0]); await wait(3.0); AudioDirector.ambience.glass_broken(Vector3(4.2, 1.5, 0)); await wait(3.5); await take("amb_%s_broken_window" % id, 8.0, func() -> void: pass); print("openness %.2f" % AudioDirector.ambience.openness)
	if id == &"residence": await take("amb_residence_thunder", 9.0, func() -> void: AudioDirector.thunder(Vector3(1, 0.4, -1), -5.0))
