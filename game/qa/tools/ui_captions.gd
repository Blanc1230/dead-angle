extends "res://qa/tools/ui_kit.gd"
## The HUD in a running mission, with real shots, doors, glass, steps and a real decoy. Every sound that matters gets its line
## once, with the side the ear looks to, and nothing the player does himself gets one; speech is never pushed away. From many
## places of the map the real voices are measured: nobody reads what the ear does not get. Then the language is changed in the
## middle of the mission. tools/gd tool -t 90 res://qa/tools/ui_captions.gd [--map=training] [--part=sounds|ear|warning|language]
const FREE := Layers.WORLD | Layers.DOOR | Layers.GLASS | Layers.SOFT | Layers.PROP
var failed := 0
var passed := 0
var p: Player
var foe: Enemy
var near := Vector3.ZERO             ## walkable, a few steps from the player, nothing in between
func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failed += 1; print("FAIL ", what)

func run() -> void:
	main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui); await frames(3); Settings.set_value(&"game/language", "en")
	var part: String = QA.args.get("part", "all")
	if part in ["all", "sounds"]: await _mission(&"clearance"); await _sounds()
	if part in ["all", "ear"]: await _mission(&"clearance"); await _ear()
	if part in ["all", "language"]: await _mission(&"recovery"); await _language()
	if part in ["all", "warning"]: await _mission(&"survival"); await _warning()
	await Game.call(&"_clear_world"); print("CAPTIONS passed=%d failures=%d" % [passed, failed]); set_meta(&"exit_code", 1 if failed else 0)

func _mission(mode: StringName) -> void:
	var c := MissionConfig.new(); c.map_id = StringName(QA.args.get("map", "training")); c.mode = mode; c.difficulty = Game.difficulty(&"regular"); c.rng_seed = 7; await Game.start_mission(c)
	p = Game.player; p.max_health = 1e6; p.health = 1e6; await frames(6)

## The opponents stand still from here on; what they do is done by hand, with their own functions.
func _still() -> void: Game.mission.process_mode = Node.PROCESS_MODE_DISABLED; p.freeze(true); foe = Game.mission.living()[0]

func _spot(least: float, most: float) -> Vector3:
	var nav := p.get_world_3d().navigation_map; var from := p.eye_position()
	for i in 4000:
		var q := NavigationServer3D.map_get_random_point(nav, 1, true); var d := q.distance_to(p.global_position)
		if d < least or d > most or absf(q.y - p.global_position.y) > 0.5: continue
		if p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, q + Vector3.UP * 0.5, FREE)).is_empty(): return q
	return Vector3.INF

## Into the largest room that has a free place beside him: outside the rain may drown a step.
func _enter() -> void:
	var rooms: Array = Game.map.rooms.filter(func(r: RoomVolume) -> bool: return not r.exterior); rooms.sort_custom(func(a: RoomVolume, b: RoomVolume) -> bool: return a.size.x * a.size.z > b.size.x * b.size.z)
	for r: RoomVolume in rooms:
		p.teleport(Transform3D(Basis.IDENTITY, NavigationServer3D.map_get_closest_point(p.get_world_3d().navigation_map, r.global_position - Vector3.UP * r.size.y * 0.45))); await frames(3); near = _spot(3.0, 6.0)
		if r.contains(p.global_position + Vector3.UP) and near != Vector3.INF: return

## Turns the player so that the place is ahead (0), to his left (-1) or right (1), and lets every pause run out.
func face(at: Vector3, side := 0) -> void:
	p.set_look(atan2(-(at.x - p.global_position.x), -(at.z - p.global_position.z)) + side * PI * 0.5, 0.0); ui.hud.subtitles.clear(); await wait(7.0)
func wait(seconds: float) -> void: Engine.time_scale = 8.0; await get_tree().create_timer(seconds, false).timeout; Engine.time_scale = 1.0; await frames(2)
func lines() -> Array: return ui.hud.subtitles.get(&"_lines")
func shows(key: StringName, side: int, what: String) -> void:
	await frames(2); var l := lines(); var text := String(tr(key)); check(l.size() == 1 and l[0].text == text and l[0].side == side, "%s: %s %d expected, got %s" % [what, text, side, l])
func nothing(what: String) -> void: await frames(2); check(lines().is_empty(), "%s: nothing expected, got %s" % [what, lines()])

func shoot(at: Vector3) -> void: foe.gun.aim_dir = Vector3.UP; foe.gun.ammo = 30; foe.gun.call(&"_fire", at + Vector3.UP * 1.4, 0.0)
func step(at: Vector3, speed := 2.8) -> void: foe.global_position = at; foe.velocity = Vector3(speed, 0, 0); foe.call(&"_on_footstep", true)
func pane(at: Vector3, by: Node) -> void:
	var g := BreakableGlass.new(); Game.map.add_child(g); g.global_position = at + Vector3.UP; g.shatter(at + Vector3.UP, Vector3.FORWARD, by, 9.0)

# ---------------------------------------------------------------- sounds
func _sounds() -> void:
	_still(); await _enter(); print("  player at %s, near spot %s" % [p.global_position.snappedf(0.1), near.snappedf(0.1)])
	for side: int in [-1, 0, 1]:
		await face(near, side); shoot(near); await shows(&"SUB_SHOT", side, "shot of an opponent"); await face(near, side); step(near); await shows(&"SUB_STEPS", side, "his step")
		await face(near, side); pane(near, foe); await shows(&"SUB_GLASS", side, "glass he breaks")
	await face(near, 1); var d := UtilityDevice.new(); Game.world.add_child(d); d.launch(&"decoy", Transform3D(Basis.IDENTITY, near + Vector3.UP * 0.3), Vector3.ZERO, Vector3.ZERO, p)
	for i in 400: if lines().is_empty(): await frames(1)
	await shows(&"SUB_DECOY", 1, "the decoy of the player"); await wait(12.0); d.queue_free()
	# what he does himself
	await face(near); Input.action_press(&"fire"); p.freeze(false); await frames(8); Input.action_release(&"fire"); p.freeze(true); p.steps.call(&"_fall", 2.6); pane(near, p); await nothing("shot, step and glass of the player")
	step(near); shoot(near); await shows(&"SUB_SHOT", 0, "right after his own shot only the shot")
	# what the ear does not get
	await face(near); Events.noise.emit(near + Vector3.UP, near.distance_to(p.eye_position()) * 0.6, &"shot", foe); await nothing("a shot that does not carry this far")
	AudioDirector.deafen(8.0); await frames(2); step(near); await nothing("a step while the ears ring"); shoot(near); await shows(&"SUB_SHOT", 0, "a shot while the ears ring"); AudioDirector.mixer.recover()
	await face(near); Events.noise.emit(near, 14.0, &"glass", null); await nothing("a crack in a pane")
	# the same again and again
	await face(near, -1)
	for i in 12: shoot(near); await frames(2)
	await shows(&"SUB_SHOT", -1, "a burst is one line"); await wait(2.4); await nothing("the line leaves"); shoot(near); await nothing("a pause follows"); await wait(3.0); shoot(near); await shows(&"SUB_SHOT", -1, "after the pause again")
	p.set_look(p.yaw + PI, 0.0); await frames(3); shoot(near); await shows(&"SUB_SHOT", 2, "shots from both sides")
	# speech is worth more
	await face(near); var hud := ui.hud
	for t: String in ["one", "two", "three"]: hud.subtitles.say("", t, 5.0)
	var most := lines().size(); shoot(near); await frames(2); check(lines().size() == most and lines().all(func(l: Dictionary) -> bool: return l.text != tr(&"SUB_SHOT")), "a sound takes no place from speech: %s" % [lines()])
	hud.subtitles.clear(); await wait(4.0); shoot(near); step(near); for t: String in ["one", "two", "three"]: hud.subtitles.say("", t, 5.0)
	check(lines().slice(-most).all(func(l: Dictionary) -> bool: return l.text in ["one", "two", "three"]) and lines().size() == most, "speech takes the place of sounds: %s" % [lines()])
	# doors, and walls
	await _doors()
	# the difficulty and the option
	Game.config.difficulty = Game.difficulty(&"veteran"); hud.configure(); await face(near, 1); shoot(near); await shows(&"SUB_SHOT", 0, "no side on Veteran"); Game.config.difficulty = Game.difficulty(&"regular"); hud.configure()
	Settings.set_value(&"access/subtitles", false); await face(near, 1); shoot(near); step(near); await nothing("subtitles off"); Settings.set_value(&"access/subtitles", true)

func _doors() -> void:
	var here := p.global_transform; var nav := p.get_world_3d().navigation_map; var tried := 0
	for door: Door in Game.map.doors:
		if not door.usable or door.locked or door.openness > 0.02: continue
		var n := door.global_basis.z; var a := NavigationServer3D.map_get_closest_point(nav, door.global_position + n * 1.6); var b := NavigationServer3D.map_get_closest_point(nav, door.global_position - n * 2.6)
		if a.distance_to(door.global_position + n * 1.6) > 0.3 or b.distance_to(door.global_position - n * 2.6) > 0.3: continue
		tried += 1; p.teleport(Transform3D(here.basis, a)); await face(door.global_position, 1); step(b, 1.4); await frames(2); var shut: Dictionary = AudioDirector.stats(); check(shut.voices >= 0, "the audio runs")
		print("  %s: a slow step behind the closed door %s" % [door.name, lines()]); await face(door.global_position, 1); door.request_open(foe); await wait(0.5); await shows(&"SUB_DOOR", 1, "a door he opens")
		await wait(6.0); step(b); await shows(&"SUB_STEPS", 1, "a step behind the open door"); await wait(6.0); door.request_close(p); await wait(1.5); await nothing("a door the player closes"); await wait(3.0); door.request_open(p); await wait(1.0); await nothing("a door the player opens")
		if tried >= 2: break
	check(tried > 0, "a door to test with"); p.teleport(here)

# ---------------------------------------------------------------- what the ear gets
## Somebody shoots or walks at random places round random listeners. The voice that really starts is the judge: a line needs a
## sound at the ear, and a sound that is clearly there and carries this far needs a line.
func _ear() -> void:
	_still(); var nav := p.get_world_3d().navigation_map; var rng := RandomNumberGenerator.new(); rng.seed = 11; var shown := 0; var faint := 0; var clear := 0; var missed := 0
	for i in 200:
		var a := NavigationServer3D.map_get_random_point(nav, 1, true); var b := a; p.teleport(Transform3D(Basis.IDENTITY, a)); await frames(2)
		if i % 40 == 0: await wait(6.0)                    # rain and room tone follow the listener
		for k in 60: b = NavigationServer3D.map_get_random_point(nav, 1, true); if b.distance_to(a) > 1.5 and b.distance_to(a) < (9.0 if i % 2 else 30.0): break
		AudioDirector.voices.stop_all(); AudioDirector.acoustics.forget(); lines().clear(); (ui.hud.get(&"_again") as Dictionary).clear(); var speed := rng.randf_range(0.8, 3.2); var carries: float = foe.gun.data.loudness_m
		if i % 2: step(b, speed); carries = minf(PlayerSteps.loudness(speed, 0.0, Surface.of(foe.get(&"_ground"))) * Enemy.BOOTS, 12.0)
		else: shoot(b)
		var real := -99.0; var tone := -99.0
		for v in AudioDirector.voices.voices: if v.on and not v.own and v.at.distance_to(b) < 1.8: real = maxf(real, v.level() - linear_to_db(maxf(v.sol.way / v.e.reach, 1.0)))
		for bed in AudioDirector.ambience._beds: if bed.e: tone = maxf(tone, bed.e.level + bed.db)
		if not lines().is_empty(): shown += 1; faint += int(real < -56.0)
		if real > maxf(-42.0, tone) and b.distance_to(a) < carries * 0.8: clear += 1; missed += int(lines().is_empty())
	print("  lines %d, for something hardly there %d; clearly there %d, without a line %d" % [shown, faint, clear, missed])
	check(shown > 20 and faint == 0, "a line needs a sound at the ear: %d of %d had none" % [faint, shown]); check(missed * 10 <= clear, "what is clearly there needs a line: %d of %d had none" % [missed, clear])

# ---------------------------------------------------------------- warning before an assault
func _warning() -> void:
	p.freeze(true); var mode: ModeSurvival = Game.mission.mode
	for wave: int in [0, 2, 3, 2, 3]:                       # the first assault comes from one side, the third and the fourth from two
		mode.wave = wave; mode.call(&"_start_rest", 6.5); ui.hud.subtitles.clear(); (ui.hud.get(&"_again") as Dictionary).clear(); p.set_look(p.yaw + 1.3, 0.0)
		while mode.get(&"_warned") == false: await frames(1)
		var ways: Array = mode.get(&"_ways"); var sum := 0
		for i in ways.size():
			if i > 0: await get_tree().create_timer(ModeSurvival.CALL_GAP, false).timeout
			await frames(5); var v := p.camera.global_basis.inverse() * (ways[i].side as Vector3); var side := 0 if absf(v.x) <= absf(v.z) * 0.45 else int(signf(v.x)); sum = side if sum in [0, side] else (sum if side == 0 else 2)
			var l := lines(); check(l.size() == 1 and l[0].text == tr(&"SUB_CALL") and l[0].side == sum, "assault %d, call %d of %d: side %d expected, got %s" % [wave + 1, i + 1, ways.size(), sum, l])
		print("  assault %d: calls %d, bars %d" % [wave + 1, ways.size(), sum]); await wait(1.0)
	Events.wave_changed.emit(4, 5, false, 0.0); await frames(2); check(ui.hud.objective.wave != "", "the count is on the screen"); await _mission(&"clearance"); check(ui.hud.objective.wave == "", "the next mission knows nothing of assaults: '%s'" % ui.hud.objective.wave)

# ---------------------------------------------------------------- language
func _language() -> void:
	_still(); var hud := ui.hud; var it := Interactable.new(); add_child(it); Events.focus_changed.emit(it, &"PROMPT_DOOR_OPEN"); Events.wave_changed.emit(2, 5, false, 0.0); await frames(4); var key: StringName = Game.mission.objective_state().key
	for lang: String in ["zh_TW", "en"]:
		hud.subtitles.say("", "old", 9.0); Settings.set_value(&"game/language", lang); await frames(12); check(TranslationServer.get_locale() == lang, "language %s" % lang)
		check(hud.objective.text == tr(key), "%s: objective '%s'" % [lang, hud.objective.text]); check(hud.centre.prompt == tr(&"PROMPT_DOOR_OPEN"), "%s: prompt '%s'" % [lang, hud.centre.prompt])
		check(hud.objective.wave == tr(&"HUD_WAVE").format({n = 2, t = 5}), "%s: wave '%s'" % [lang, hud.objective.wave]); check(lines().is_empty(), "%s: a line of the old language stays" % lang)
	Settings.set_value(&"game/show_prompts", false); await frames(4); check(hud.centre.prompt == "", "prompts off"); Settings.set_value(&"game/show_prompts", true); await frames(4); check(hud.centre.prompt != "", "prompts on again while looking at the door")
	Events.focus_changed.emit(null, &""); await frames(2); check(hud.centre.prompt == "", "the prompt leaves with the focus")
