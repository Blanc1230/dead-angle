extends "res://qa/tools/audio_common.gd"
## Sounds of the buildings that only the finished game can show: failing tubes and the hum of lamps, the telephone, steps on a
## broken pane, somebody who gets up from a chair, rounds that whine off a wall, and the call before an assault.
## tools/gd tool -t 90 res://qa/tools/audio_world.gd [--only=tubes|hum|phone|glass|chair|glance|calls]   (audio_map.gd --survey looks at every room)
const HEARD := -60.0                  ## LUFS at the ear
var heard: Array = []                 ## [clock, id, level at the ear, direction] of every sound the pool has started
var _gens := {}
func _process(_d: float) -> void:
	for v in AudioDirector.voices.voices: if v.gen != int(_gens.get(v, 1)): _gens[v] = v.gen; heard.append([AudioDirector.voices.clock, v.e.id, level(v), (v.pos - AudioDirector.acoustics.ear).normalized()])
func level(v: VoicePool.Voice) -> float: return v.level() - 20.0 * VoicePool._log10(maxf(v.sol.way / v.e.reach, 1.0))
func ids(of := "") -> Array: return heard.map(func(h: Array) -> StringName: return h[1]).filter(func(s: StringName) -> bool: return String(s).begins_with(of))
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func clean() -> void: await frames(2); heard.clear()

func run() -> void:
	process_priority = 1000; await ready_bank(); Game.world = Node3D.new(); get_tree().root.add_child(Game.world)
	for part: String in ["tubes", "hum", "phone", "glass", "chair", "glance", "calls"]: if QA.arg("only", part) == part: await call(part)
	set_process(false); heard.clear(); _gens.clear(); await Game._clear_world(); await wait(0.3); finish("world")

func mission(map: String, mode: String) -> Player:
	var c := MissionConfig.new(); c.map_id = StringName(map); c.mode = StringName(mode); c.rng_seed = 5; c.difficulty = Game.difficulty(&"regular"); Game.start_mission(c); var until := Time.get_ticks_msec() + 45000
	while Game.state != Game.State.PLAYING and Time.get_ticks_msec() < until: await get_tree().process_frame
	check(Game.state == Game.State.PLAYING, "%s %s begins" % [map, mode]); AIDirector.current.enabled = false; Game.player.max_health = 1e6; Game.player.health = 1e6; return Game.player
func visit(id: StringName) -> MapRoot: var m := await load_map(id); camera(m.player_starts[0].global_position + Vector3.UP * 1.6); AudioDirector.enter_map(m); return m
func leave(m: MapRoot) -> void: AudioDirector.stop_world(); await frames(2); m.free()
## The listener stands at `at`, in whatever room that is.
func stand(m: MapRoot, at: Vector3) -> void: camera(at); AudioDirector._hear(); AudioDirector.set_listener_room(m.room_at(at))

# ---------------------------------------------------------------- lamps
## Ten minutes of every failing tube on a clock of its own: steady for seconds, then a stumble that never flashes more than
## three times a second. With reduced flashing nothing switches, and the light moves slowly.
func tubes() -> void:
	var m := await visit(&"ward17")
	for t in m.find_children("FailingTube*", "", true, false):
		t.set_process(false); var flips: Array[float] = []; var was: bool = t._lit; var worst := 0; var steady := 0.0
		for i in 36000: t._process(1.0 / 60.0); if t._lit != was: was = t._lit; flips.append(i / 60.0)
		for i in flips.size(): worst = maxi(worst, flips.filter(func(x: float) -> bool: return x >= flips[i] and x < flips[i] + 1.0).size()); if i > 0 and flips[i] - flips[i - 1] >= 4.0: steady += flips[i] - flips[i - 1]
		check(flips.size() < 400 and worst <= 6 and steady > 450.0, "tube at %s: %d changes in ten minutes, at most %d within a second, %.0f %% of the time in steady stretches" % [t.global_position.snappedf(0.1), flips.size(), worst, steady / 6.0])
	Settings.set_value(&"access/reduced_flash", true); var row := m.find_children("FailingTube*", "", true, false); var swing := Vector2(INF, 0.0); var step := 0.0; await frames(1); var last := PackedFloat32Array()
	for t in row: t._process(0.0); last.append(t.lamp.light_energy / t._full)
	for i in 120:
		await wait(0.05)
		for k in row.size(): row[k]._process(0.05); var e: float = row[k].lamp.light_energy / row[k]._full; step = maxf(step, absf(e - last[k])); last[k] = e; swing = Vector2(minf(swing.x, e), maxf(swing.y, e))
	check(row.all(func(t: Node) -> bool: return t._lit) and step < 0.02, "reduced flashing: every tube burns, between %.2f and %.2f of its light, at most %.3f from one look to the next" % [swing.x, swing.y, step]); Settings.set_value(&"access/reduced_flash", false); await leave(m)

## The hum of a lamp goes out with it, the hum of a switch cabinet does not.
func hum() -> void:
	var m := await visit(&"ward17"); var amb := AudioDirector.ambience; var sw: LightSwitch = null; var lamp: SoundEmitter = null
	for s in m.find_children("*", "Node3D", true, false): if s is LightSwitch and (s as LightSwitch).room.room_id == &"staff": sw = s
	for e in amb._emitters: if e.sound == &"loop_ballast" and e.global_position.distance_to(sw.lights[0].global_position) < 0.5: lamp = e
	stand(m, lamp.global_position + Vector3.DOWN * 0.9); await wait(1.2); check(sw.is_on() and amb._playing.has(lamp), "the lamp of the staff room burns and hums"); sw.set_on(false); await wait(1.2); check(not amb._playing.has(lamp), "switched off it is silent")
	sw.set_on(true); await wait(1.2); check(amb._playing.has(lamp), "switched on it hums again")
	var t: Node = m.find_children("FailingTube*", "", true, false)[0]; var own: SoundEmitter = null; t.set_process(false); for e in amb._emitters: if e.global_position.distance_to(t.global_position) < 0.5: own = e
	var dark := 0; var short := 0; var lit := 0
	for i in 36000:
		t._process(1.0 / 60.0); dark += int(not t._lit and not own.enabled); short += int(not t._lit and own.enabled); lit += int(t._lit and not own.enabled)
	check(dark > 60 and lit == 0, "a failing tube is silent while it stays dark: %.1f s of ten minutes without hum, %.1f s dark in a flicker" % [dark / 60.0, short / 60.0]); await leave(m)
	m = await visit(&"level38"); var hums := AudioDirector.ambience._emitters.filter(func(e: SoundEmitter) -> bool: return e.sound == &"loop_ballast")
	for s in m.find_children("*", "Node3D", true, false): if s is LightSwitch: (s as LightSwitch).set_on(false)
	check(hums.all(func(e: SoundEmitter) -> bool: return e.enabled), "all lights of Level 38 off: %d cabinets hum on" % hums.size()); await leave(m)

# ---------------------------------------------------------------- the telephone
func phone() -> void:
	var m := await visit(&"level38"); var p := m.find_children("RingingPhone*", "", true, false)[0] as Node3D; var got := {}; var home := m.room_at(p.global_position); p._process(3.5); p.set_process(false); var places := {"beside it": p.global_position + Vector3(0.9, 0.7, 0.9)}
	for r in m.rooms: if r != home and not places.has("next door") and r.room_id == &"office_1": places["next door"] = AudioDirector.ambience.ears(r)[0]
	places["in the core"] = AudioDirector.ambience.ears(m.rooms.filter(func(r: RoomVolume) -> bool: return r.room_id == &"lobby")[0])[0]
	for where: String in places:
		stand(m, places[where]); AudioDirector.voices.stop_all(); p._t = p.on_for; p._ringing = true; p._buzzes = false; await clean(); p._process(0.01); await frames(2); var l := -99.0
		for h: Array in heard: if h[1] == &"phone_buzz": l = h[2]
		got[where] = l; print("  %-12s %4.1f m away: %s" % [where, (places[where] as Vector3).distance_to(p.global_position), "%.0f LUFS" % l if l > -99.0 else "silent"])
	check(got["beside it"] > -42.0 and got["beside it"] < -34.0, "the telephone buzzes quietly beside the desk it lies on"); check(got["in the core"] < HEARD, "walls keep it out of the core")
	stand(m, places["beside it"]); p._ringing = true; p._t = p.on_for; p._buzzes = false; var pulses := 0; await clean()
	for i in 540: p._process(1.0 / 60.0)
	await frames(2); check(not p._ringing or p._t < 0.1, "it rings for nine seconds"); check(not AudioDirector.voices.is_playing(p._voice) or AudioDirector.voices._voice(p._voice).fade < 0.0, "and the last pulse ends with it"); pulses = ids("phone").size(); print("  voices of the pulses ", pulses); await leave(m)

# ---------------------------------------------------------------- glass underfoot
func glass() -> void:
	var p := await mission("residence", "clearance"); var near: BreakableGlass = null; var best := INF
	for g in Game.map.find_children("*", "Node3D", true, false):
		if g is BreakableGlass and not (g as BreakableGlass).moving and (g as BreakableGlass).size.y > 1.5 and g.global_position.distance_to(p.global_position) < best: best = g.global_position.distance_to(p.global_position); near = g
	var noises: Array = []; var note := func(_at: Vector3, l: float, k: StringName, by: Node) -> void: if k == &"step" and by == p: noises.append(l)
	Events.noise.connect(note); near.shatter(near.global_position, near.global_basis.z, p, 9.0); await wait(1.5); var on := Vector3.ZERO; check(near._litter.size() > 20, "a pane of %.1f x %.1f m leaves %d shards on the floor" % [near.size.x, near.size.y, near._litter.size()])
	for q in near._litter: if absf(q.y - near.global_position.y) < 3.5 and (on == Vector3.ZERO or q.distance_to(near.global_position) < on.distance_to(near.global_position)): on = q
	p.freeze(true); var bare := {}
	for where: Array in [["on the shards", on, true], ["three metres beside them", on + near.global_basis.x * (near.size.x * 0.5 + 6.0), false]]:
		p.global_position = where[1]; await clean(); noises.clear(); p.steps._fall(2.4); var e: Enemy = Game.mission.living()[0]; e.global_position = where[1]; e.velocity = Vector3(1.4, 0, 0); e._on_footstep(true); e.velocity = Vector3.ZERO; await frames(1)
		var own := ids("own_"); var his := ids("step_"); bare[where[0]] = noises[0]; check(own.all(func(s: StringName) -> bool: return String(s).begins_with("own_glass") == where[2]) and his.all(func(s: StringName) -> bool: return String(s).begins_with("step_glass") == where[2]) and own.size() == 1 and his.size() == 1, "%s: his own step %s, the step of an opponent %s, carries %.1f m" % [where[0], own, his, noises[0]])
	check(bare["on the shards"] > bare["three metres beside them"], "opponents hear a step on glass from further away"); Events.noise.disconnect(note)
	near._age = near._life + 7.9; near.set_process(true); await wait(0.3); check(not BreakableGlass.underfoot(on), "when the shards are gone the floor sounds like itself again")

# ---------------------------------------------------------------- furniture and rounds
func chair() -> void:
	for id: String in ["ward17", "level38"]:
		var p := await mission(id, "clearance"); var seats := Game.map.enemy_spawns.filter(func(s: EnemySpawn) -> bool: return s.posture == &"sit"); var line: Array = []
		for s: EnemySpawn in seats:
			var e: Enemy = Game.mission.spawn_enemy(s, Game.mission.stream("chair")); await get_tree().physics_frame; p.global_position = s.global_position + Vector3(1.5, 0, 0); await wait(0.2); await clean(); e.set_stance(&"stand"); await frames(1)
			var got := heard.filter(func(h: Array) -> bool: return h[1] == &"chair"); line.append("%s %s" % [s.room_id, "%.0f LUFS" % got[0][2] if got.size() == 1 else "%d sounds" % got.size()]); check(got.size() == 1 and e.stance == &"stand", "%s, %s: getting up is heard once" % [id, s.room_id]); await clean(); e.set_stance(&"crouch"); e.set_stance(&"stand"); await frames(1); check(ids("chair").is_empty(), "  and only from a seat")
		print("  ", line)

## Rounds against the concrete of the villa, square and flat.
func glance() -> void:
	var m := await visit(&"residence"); var space := m.get_world_3d().direct_space_state; var room: RoomVolume = m.rooms.filter(func(r: RoomVolume) -> bool: return r.room_id == &"garage")[0]; var from := AudioDirector.ambience.ears(room)[0]; var fire := WeaponFire.new(); fire.spread_scale = 0.0; stand(m, from); var n := {}; var on := {}
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 0, -20), Layers.WORLD)); var foot: Vector3 = wall.position - wall.normal * -0.6; check(Surface.of(wall.collider) == &"concrete", "a wall of %s" % Surface.of(wall.collider))
	for deg: float in [90.0, 50.0, 20.0, 8.0]:
		n[deg] = 0; var hits := 0
		for i in 60:
			var into: Vector3 = -wall.normal; var along := into.cross(Vector3.UP); var dir := (into * sin(deg_to_rad(deg)) + along * cos(deg_to_rad(deg)) * (1.0 if i % 2 else -1.0)).normalized(); Fx._sound_ms.clear(); heard.clear(); var r := fire.shoot(space, Game.weapons[&"tern9"], foot, dir, 0.0, null, []); await frames(1); hits += int(r.struck); n[deg] += ids("ricochet").size()
			for s: StringName in ids("impact"): on[s] = on.get(s, 0) + 1
		print("  %2.0f degrees to the wall: %d of %d rounds whine off" % [deg, n[deg], hits])
	print("  impacts ", on); check(n[90.0] == 0 and n[50.0] == 0 and n[20.0] > 20 and n[8.0] > 20, "flat rounds whine off, square ones do not"); await leave(m)

# ---------------------------------------------------------------- the call before an assault
func calls() -> void:
	for id: String in ["residence", "ward17", "level38"]:
		var p := await mission(id, "survival"); var d: MissionDirector = Game.mission; var mode: ModeSurvival = d.mode; var count := 0; var ok := 0; var right := 0; var low := INF; var told: Array = []; var note := func(at: Vector3, l: float, k: StringName, _s: Node) -> void: if k == &"voice" and l == INF: told.append(at)
		Events.overheard.connect(note); d.set_physics_process(false); p.freeze(true); var most := 0.0
		for s in Game.map.player_starts:
			p.teleport(s.global_transform); await frames(3); mode.wave = 0; mode._ways = d.population.routes(p.global_position); var ways: Array = mode._ways.duplicate(); await clean(); told.clear(); var t := Time.get_ticks_usec(); mode._warn(); most = maxf(most, (Time.get_ticks_usec() - t) / 1000.0)
			Engine.time_scale = 6.0; await get_tree().create_timer(ways.size() * ModeSurvival.CALL_GAP + 0.2, false).timeout; Engine.time_scale = 1.0; await frames(2); var got := heard.filter(func(h: Array) -> bool: return h[1] == &"voice_radio"); count += ways.size()
			for i in mini(got.size(), ways.size()): ok += int(got[i][2] > HEARD); low = minf(low, got[i][2]); right += int((told[i] - p.eye_position()).normalized().dot(ways[i].side) > 0.99 and (got[i][3] as Vector3).dot(ways[i].side) > 0.99)
		Events.overheard.disconnect(note); check(ok == count and count > 0, "%s: %d of %d calls arrive, from every start and for every side, the quietest at %.0f LUFS" % [id, ok, count, low]); check(right == count, "  %d of them from the side of their way, in the ear and in the caption; %.1f ms at most" % [right, most])
