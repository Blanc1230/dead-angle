extends "res://qa/tools/audio_common.gd"
## Sounds of people and of the hands, in real missions: who is known to the breathing, what ends with somebody who dies, one voice from one
## mouth, steel instead of flesh, the pump, cloth, the radio, and the samples of the volume page during a pause.
## tools/gd tool -t 90 res://qa/tools/audio_people.gd [--only=missions|death|steel|pump|cloth|radio|page]
var heard: Array = []                  ## [frame, clock, id, voice] of every sound the pool has started
var _gens := {}
class Hands extends RefCounted:
	var crouch := false; var lean := 0.0; var aim := false; var vault := false
	func poll(_d: float) -> PlayerCommand: var c := PlayerCommand.new(); c.crouch = crouch; c.lean = lean; c.aim = aim; c.vault = vault; vault = false; return c

func _process(_d: float) -> void:
	for pool: Array in [AudioDirector.voices.voices, AudioDirector.voices._flat]:
		for v: VoicePool.Voice in pool:
			if v.gen != int(_gens.get(v, 1)): _gens[v] = v.gen; heard.append([Engine.get_process_frames(), AudioDirector.voices.clock, v.e.id, v])
func ids(only := "") -> Array: return heard.map(func(h: Array) -> StringName: return h[2]).filter(func(s: StringName) -> bool: return only == "" or Array(only.split(",")).any(func(p: String) -> bool: return String(s).begins_with(p)))
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func clean() -> void: await frames(1); heard.clear()

func run() -> void:
	process_priority = 1000; process_mode = Node.PROCESS_MODE_ALWAYS; Game.world = Node3D.new(); Game.world.process_mode = Node.PROCESS_MODE_PAUSABLE; get_tree().root.add_child(Game.world); await ready_bank()
	for part: String in ["missions", "death", "steel", "pump", "cloth", "radio", "page"]:
		if QA.arg("only", part) == part: await call(part)
	set_process(false); heard.clear(); _gens.clear(); await Game._clear_world(); await wait(0.3); finish("people")

func mission(map: String, mode: String, s: int, training := false) -> Player:
	var c := MissionConfig.new(); c.map_id = StringName(map); c.mode = StringName(mode); c.rng_seed = s; c.difficulty = Game.difficulty(&"regular"); c.primary = &"halden6"; c.secondary = &"lode9"; c.training = training
	Game.start_mission(c); var until := Time.get_ticks_msec() + 45000
	while Game.state != Game.State.PLAYING and Time.get_ticks_msec() < until: await get_tree().process_frame
	check(Game.state == Game.State.PLAYING, "%s %s begins" % [map, mode]); return Game.player

# ---------------------------------------------------------------- opponents one mission after the other
func same(when: String) -> void:
	var known: Array = AudioDirector._enemies.duplicate(); var alive: Array = Game.mission.living(); var twice := known.size(); var set_ := {}
	for e: Node in known: set_[e] = true
	check(set_.size() == twice and known.size() == alive.size() and alive.all(func(e: Enemy) -> bool: return set_.has(e)), "%s: %d alive, %d known to the ear, %d of them twice" % [when, alive.size(), known.size(), twice - set_.size()])
func missions() -> void:
	for q: Array in [["residence", "clearance", 3], ["residence", "recovery", 4], ["training", "survival", 5], ["residence", "clearance", 3]]:
		var p := await mission(q[0], q[1], q[2]); same("%s %s at the first moment" % [q[0], q[1]]); p.max_health = 1e6; p.health = 1e6
		if q[1] == "survival": Game.mission.mode._rest = 0.0; await wait(4.0); same("  after the first have come")
		var live: Array = Game.mission.living().duplicate(); if live.size() > 2: end_of(live[0]); await frames(2); same("  after one has fallen")
	var e: Enemy = Game.mission.living()[0]; AIDirector.current.enabled = false; Game.player.teleport(Transform3D(Basis.IDENTITY, e.global_position + e.global_basis.z * 2.0)); await wait(0.4); await clean(); await wait(10.0)
	check(ids("voice_breath").size() in [2, 3, 4], "an opponent two metres away is heard breathing %d times in 10 s" % ids("voice_breath").size())
func end_of(e: Enemy) -> void: var i := DamageInfo.new(); i.amount = 1000.0; i.zone = &"torso"; i.position = e.global_position; i.direction = Vector3.FORWARD; i.source = Game.player; e.take_damage(i)

# ---------------------------------------------------------------- what ends with somebody, and one voice from one mouth
## A round from a hand's breadth in front of the upper chest.
func round_into(e: Enemy) -> void:
	var box: Hitbox = null; var fire := WeaponFire.new(); fire.spread_scale = 0.0
	for h: Hitbox in e.find_children("*", "Hitbox", true, false): if h.zone in [&"torso", &"vest"] and (box == null or h.global_position.y > box.global_position.y): box = h
	var at := box.global_position; var from := at + e.global_basis.z * -0.6 + Vector3.UP * 0.4; fire.shoot(e.get_world_3d().direct_space_state, Game.weapons[&"halden6"], from, (at - from).normalized(), 0.0, Game.player, [])
func death() -> void:
	var p := await mission("residence", "clearance", 3); var live: Array = Game.mission.living().duplicate(); AIDirector.current.enabled = false; p.max_health = 1e6
	for what: String in ["reload_tern9", "reload_orsk12", "voice_radio", "pump_far"]:
		var e: Enemy = live.pop_back(); p.teleport(Transform3D(Basis.IDENTITY, e.global_position - e.global_basis.z * 2.0)); await wait(0.9); await clean()
		if what == "voice_radio": Events.enemy_said.emit(e, &"AI_COPY_1")
		elif what == "pump_far": AudioDirector.play_on(&"pump_far", e)
		else: e.gun.data = Game.weapons[StringName(what.trim_prefix("reload_"))]; e.gun.ammo = 2; e.gun.reload_until = -1.0; e.gun.start_reload()
		await wait(0.12); var mine := heard.filter(func(h: Array) -> bool: return h[2] == StringName(what)); if mine.is_empty(): check(false, "%s was never heard" % what); continue
		var v: VoicePool.Voice = mine[0][3]; var gen := v.gen; e.health = 5.0; await clean(); round_into(e); var c0 := AudioDirector.voices.clock; await frames(2); var got := ids("impact,body,voice_death")
		while v.on and v.gen == gen and AudioDirector.voices.clock - c0 < 5.0: await get_tree().process_frame
		check(not e.alive and AudioDirector.voices.clock - c0 < 0.12, "killed during %s: it is over after %.2f s" % [what, AudioDirector.voices.clock - c0]); check(got.count(&"impact_flesh") == 1 and got.count(&"voice_death") == 1 and got.size() == 2, "  one round, one impact, one cry: %s" % [got])
	for q: Array in [["one shell, alive", 100.0, 5, 6.0, [&"player_hit"]], ["one shell, dead", 60.0, 9, 9.0, [&"player_death"]]]:
		p.health = q[1]; await wait(1.0); AudioDirector.play_first_person(&"player_breath", -2.0); await wait(0.1); await clean(); var i := DamageInfo.new(); i.zone = &"torso"; i.position = p.global_position; i.direction = Vector3.FORWARD
		for k in int(q[2]): i.amount = q[3]; p.take_damage(i)
		await wait(0.1); var mouth := AudioDirector.voices.voices.filter(func(v: VoicePool.Voice) -> bool: return v.on and v.own and String(v.e.id).begins_with("player_") and v.e.id != &"player_impact").map(func(v: VoicePool.Voice) -> StringName: return v.e.id)
		check(ids("player_hit,player_death") == q[4] and ids("player_impact").size() == 1 and mouth == q[4], "%s: started %s, from the mouth a moment later %s" % [q[0], ids("player_"), mouth])

# ---------------------------------------------------------------- steel
func steel() -> void:
	var p := await mission("training", "clearance", 5, true); p.controller = Hands.new(); var t := TrainingTarget.new(); Game.world.add_child(t); var a := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD; t.global_transform = Transform3D(Basis(Vector3.UP, p.yaw + PI), p.global_position + a * 1.6); await wait(1.0)
	var carry: Array = []; var note := func(_p: Vector3, l: float, k: StringName, _s: Node) -> void: carry.append([k, l])
	Events.noise.connect(note); var fire := WeaponFire.new(); fire.spread_scale = 0.0; var from := t.aim_point() - a * 1.0; await clean()
	var shoot := func() -> WeaponFire.Report: return fire.shoot(p.get_world_3d().direct_space_state, Game.weapons[&"lode9"], from, a, 0.0, p, p.ray_exclusions())
	shoot.call(); await wait(0.15); check(ids("impact") == [&"impact_metal"] and t.alive, "a round into the steel: %s" % [ids()]); shoot.call(); await frames(2); check(not t.alive, "the second one brings it down"); await clean(); await wait(1.0)
	check(ids("steel_fall").size() == 2, "it falls against its stop and settles: %s" % [ids()]); await clean(); t.stand_up()
	while not t.alive: await get_tree().physics_frame
	await frames(2); check(ids("steel_lock").size() == 1, "it locks upright: %s" % [ids()]); await clean(); t.fall(); await wait(0.5); check(ids("steel").is_empty() and not t.alive, "laid down for good without a sound"); Events.noise.disconnect(note)
	check(carry.all(func(n: Array) -> bool: return n[0] == &"impact"), "only the rounds themselves are reported as noises: %s" % [carry])

# ---------------------------------------------------------------- pump, cloth, radio
func pump() -> void:
	var p := await mission("training", "clearance", 4); var all: Array = Game.mission.living().duplicate(); p.max_health = 1e6; var e: Enemy = null; var at := Vector3.INF
	for x: Enemy in all:
		var ahead := -x.global_basis.z * 4.0
		if e == null and x.home_stance != &"sit" and x.world.clear(x.global_position + Vector3.UP * 1.4, x.global_position + ahead + Vector3.UP * 1.4) and x.world.snap(x.global_position + ahead).distance_to(x.global_position + ahead) < 0.5: e = x; at = x.world.snap(x.global_position + ahead)
	if e == null: check(false, "nobody to fight with"); return
	for x: Enemy in all: if x != e: end_of(x)
	e.gun.data = Game.weapons[&"orsk12"]; e.gun.ammo = 7; p.teleport(Transform3D(Basis.looking_at(e.global_position - at), at)); e.receive_report(at, 0.9, null); await clean(); var t := 0.0
	while t < 16.0 and e.gun.shots < 7: await get_tree().process_frame; t += get_process_delta_time(); p.health = 1e6
	await wait(0.6); var shots := heard.filter(func(h: Array) -> bool: return h[2] == &"shot_orsk12_near"); var strokes := heard.filter(func(h: Array) -> bool: return h[2] == &"pump_far"); var late := strokes.map(func(h: Array) -> float: return shots.map(func(s: Array) -> float: return h[1] - s[1]).filter(func(d: float) -> bool: return d > 0.0).min())
	check(shots.size() > 2 and strokes.size() >= shots.size() - 1 and late.all(func(d: float) -> bool: return d > 0.3 and d < 0.45), "a fight with the ORSK 12: %d shots, %d strokes of the pump, %s s after the shot" % [shots.size(), strokes.size(), late.map(func(d: float) -> float: return snappedf(d, 0.01))])
func cloth() -> void:
	var p := await mission("training", "clearance", 5, true); var h := Hands.new(); p.controller = h; await wait(1.5); var steps := SoundBank.find(&"own_concrete_soft").level
	for q: Array in [["crouching", "crouch", true, "cloth_heavy"], ["rising", "crouch", false, "cloth_heavy"], ["leaning left", "lean", -1.0, "cloth_light"], ["straight again", "lean", 0.0, "cloth_light"], ["leaning right", "lean", 1.0, "cloth_light"], ["straight again", "lean", 0.0, "cloth_light"], ["sights up", "aim", true, "cloth_light"], ["sights down", "aim", false, "cloth_light"]]:
		await clean(); h.set(q[1], q[2]); await wait(0.12); var got := heard.filter(func(x: Array) -> bool: return String(x[2]).begins_with("cloth")); var l: float = (got[0][3] as VoicePool.Voice).level() if got.size() else 0.0; await wait(0.6)
		check(ids("cloth") == [StringName(q[3])] and l < steps - 4.0, "%s: %s at %.0f LUFS, the quietest step has %.0f" % [q[0], ids("cloth"), l, steps])
	await clean(); for i in 40: h.aim = i % 2 == 0; await wait(0.05)
	check(ids("cloth").size() in range(4, 10), "sights moved 40 times in 2 s: %d rustles" % ids("cloth").size())
func radio() -> void:
	await mission("training", "clearance", 4); AIDirector.current.enabled = false; await wait(1.5); var was: float = Settings.get_value(&"audio/ui"); Settings.set_value(&"audio/ui", 0.0); var room := rms_db(await record(&"Ambience", 0.6)); var a := tap(&"Characters", 2.0); Game.mission.radio("INFO_LATE"); await wait(0.6); var voice := rms_db(untap(&"Characters", a)); Settings.set_value(&"audio/ui", was)
	check(voice - room > 8.0, "the radio is on the bus of the voices, %.0f dB above the room, with the interface at 0" % (voice - room))

# ---------------------------------------------------------------- volume page
const ROWS := {&"weapons": &"Weapons", &"footsteps": &"Footsteps", &"foley": &"Foley", &"characters": &"Characters", &"ui": &"UI", &"master": &"Weapons", &"music": &"Music"}
func page() -> void:
	var p := await mission("training", "clearance", 5, true); var ui := UiRoot.new(); ui.layer = 10; add_child(ui); await wait(1.0); Profile.loadout.primary = "halden6"; p.freeze(true); Game.set_state(Game.State.PAUSED); await wait(0.6); ui.open(&"settings", {tab = &"audio"}); await wait(0.8); var world := AudioServer.get_bus_index(&"World")
	check(AudioServer.get_bus_volume_db(world) > -0.5 and not AudioServer.is_bus_effect_enabled(world, 0), "on the volume page the pause does not dull the world"); var waiting := AudioDirector.voices.active(); await clean()
	for row: StringName in ROWS:
		var o: UiOption = ui.screen.get(&"_rows")[StringName("audio/" + row)]; o.grab_focus(); await wait(1.3); var taps := {}
		for b: StringName in [&"Weapons", &"Footsteps", &"Foley", &"Characters", &"UI", &"Music"]: taps[b] = tap(b, 2.0)
		o.call(&"_step", -1); await wait(0.6); var own := 0.0; var other := -200.0; var first := -1.0
		for b: StringName in taps:
			var x := untap(b, taps[b])
			if b != ROWS[row]: other = maxf(other, peak_db(x)); continue
			own = peak_db(x); for i in x.size(): if absf(x[i].x) > 0.0005: first = i / RATE; break
		check(own > -40.0 and other < -100.0 and first >= 0.0 and first < 0.12, "%s: %.0f dB on %s after %.0f ms, the other buses are silent" % [row, own, ROWS[row], first * 1000.0])
	await wait(0.6); var o: UiOption = ui.screen.get(&"_rows")[&"audio/weapons"]; var starts := 0; var before := -1.0; var t := 0.0; var after := false; var i := 0
	while t < 3.7:
		if t < 3.0: o.call(&"_step", -1 if i % 60 < 30 else 1); i += 1
		await get_tree().process_frame; t += get_process_delta_time(); var s := AudioDirector._samples[0]; var at := s.get_playback_position() if s.playing else -1.0
		if at >= 0.0 and at < before or at >= 0.0 and before < 0.0: starts += 1; after = t > 3.0
		before = at
	check(starts <= 9 and after, "%d steps of the slider in 3 s: %d samples, and the last value is heard" % [i, starts]); check(AudioDirector.voices.active() == waiting and heard.is_empty() and AudioDirector.mixer.deaf == 0.0, "nothing waits for the end of the pause, and the hearing is not strained")
	ui.back(); ui.close(); await frames(3); var m := tap(&"World", 2.0); Game.set_state(Game.State.PLAYING); await wait(0.6); var loud := peak_db(untap(&"World", m)); check(loud < -30.0, "the first moment after the pause: %.0f dB on the bus of the world" % loud); ui.queue_free()
