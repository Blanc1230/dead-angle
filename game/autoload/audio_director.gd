extends Node
## All sound goes through here. OWNER: audio. ids are listed in audio/bank.gd, the system is described in docs/AUDIO.md.
signal lightning(strength: float, direction: Vector3)      ## a storm strike; thunder follows after `delay` seconds
var voices: VoicePool
var acoustics: Acoustics
var mixer: AudioMixer
var ambience: AmbiencePlayer
var _ui: Array[AudioStreamPlayer] = []
var _ui_next := 0
var _samples: Array[AudioStreamPlayer] = []      ## for the volume page
var _music: AudioStreamPlayer
var _music_want := -80.0
var _todo: Array[SoundBank.Entry] = []
var _weapon: StringName = &"halden6"
var _enemies: Array[Node3D] = []
var _nerve := 0.0
var _look := 0.0
var _health := 100.0
var _heart := 0.0
var _heart_left := 0.0
var _mouth := 0                        ## voice of the player's own mouth, which can only do one thing at a time
var _struck := -1.0                    ## clock of the last blow against the player
var _rustled := -1.0                   ## and of the last movement of his clothes
var _strikes: Array[Vector4] = []      ## time, direction x, z, level
var _down := PhysicsRayQueryParameters3D.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; SoundBank.build(); _down.collision_mask = Layers.SOLID
	mixer = AudioMixer.new(); add_child(mixer); acoustics = Acoustics.new(); voices = VoicePool.new(acoustics, mixer); add_child(voices); ambience = AmbiencePlayer.new(voices, acoustics); add_child(ambience)
	for i in 4: var p := AudioStreamPlayer.new(); p.bus = &"UI"; add_child(p); (_ui if i < 2 else _samples).append(p)
	_music = AudioStreamPlayer.new(); _music.bus = &"Music"; _music.volume_db = -80.0; add_child(_music)
	_todo.assign(SoundBank.entries.values())
	Events.weapon_changed.connect(func(d: WeaponData) -> void: if d: _weapon = d.id)
	Events.glass_broken.connect(_on_glass); Events.enemy_spawned.connect(func(e: Node) -> void: _enemies.append(e)); Events.enemy_died.connect(_on_enemy_died); Events.enemy_said.connect(_on_enemy_said)
	Events.player_damaged.connect(_on_player_damaged)
	Events.player_state.connect(func(s: Dictionary) -> void: _health = s.get(&"health", s.get("health", _health)))
	Events.player_died.connect(func(_i: DamageInfo) -> void: _heart_left = 0.0; mixer.deafen(6.0))
	Events.game_state_changed.connect(_on_state)

## Streams are loaded a few milliseconds per frame from the first frame on; anything asked for earlier loads at once.
func _load_some(budget_us: int) -> void:
	var t := Time.get_ticks_usec()
	while not _todo.is_empty():
		var e: SoundBank.Entry = _todo.pop_back()
		if e.streams.is_empty(): SoundBank.load_entry(e)
		if Time.get_ticks_usec() - t > budget_us: return
func is_loaded() -> bool: return _todo.is_empty()
func _exit_tree() -> void: voices.stop_all(); SoundBank.entries.clear()

# ---------------------------------------------------------------- published API
## A sound at a place in the world. Names without a floor or surface (casing_rifle, mag_drop) find it out themselves.
func play(id: StringName, position: Vector3, volume_db := 0.0, pitch_jitter := 0.04) -> void: play_at(id, position, volume_db, 1.0 + randf_range(-pitch_jitter, pitch_jitter) * 0.5)

## Like play, returns a handle for stop() and set_volume().
func play_at(id: StringName, position: Vector3, volume_db := 0.0, pitch := 1.0) -> int:
	if String(id).begins_with("thunder"): thunder(position - acoustics.ear, volume_db); return 0
	_hear(); return voices.play(SoundBank.find(_on_floor(id, position)), position, volume_db, pitch)

func play_on(id: StringName, node: Node3D, volume_db := 0.0) -> void: play_attached(id, node, volume_db)
func play_attached(id: StringName, node: Node3D, volume_db := 0.0, offset := Vector3(0, 1.2, 0)) -> int:
	if node == null or not node.is_inside_tree(): return 0
	_hear(); return voices.play(SoundBank.find(id), node.global_position + offset, volume_db, 1.0, node, offset)

func play_ui(id: StringName, volume_db := 0.0) -> void:
	var e := SoundBank.find(id)
	if e == null: return
	var p := _ui[_ui_next]; _ui_next = 1 - _ui_next; p.stream = e.pick(); p.volume_db = e.volume + volume_db; p.pitch_scale = 1.0 + randf_range(-e.jitter, e.jitter); p.play()

## The player's clothes when he crouches or rises (heavy), leans or moves the sights. At -48 LUFS no step that can be heard
## in the same moment is ever covered by them, and quick changes do not add up to a stream.
func rustle(heavy: bool) -> void:
	if voices.clock - _rustled < 0.25: return
	_rustled = voices.clock; play_first_person(&"cloth_heavy" if heavy else &"cloth_light", -10.0 if heavy else -4.0)

## Without a place, on the bus of the sound itself: a voice on the player's own radio.
func play_flat(id: StringName, volume_db := 0.0) -> void: voices.play_flat(SoundBank.find(id), volume_db)

## What a volume slider is judged by: these sounds at once and as loud as in play, each on its own bus, also while the game is
## paused. Nothing of it reaches the simulated hearing. The next call ends them.
func sample(ids: Array[StringName]) -> void:
	for i in _samples.size():
		var p := _samples[i]; p.stop(); var e := SoundBank.find(ids[i]) if i < ids.size() else null
		if e: p.stream = e.pick(); p.bus = e.bus; p.volume_db = e.volume - (3.0 if e.reach > 0.0 else 0.0); p.play()      # what has a place in play loses 3 dB in each ear

func play_first_person(id: StringName, volume_db := 0.0, pitch_jitter := 0.03) -> void:
	_hear(); var name := id
	if id == &"player_breath": name = _breath_kind(volume_db)
	elif SoundBank.has(StringName("%s_%s" % [id, _weapon])): name = StringName("%s_%s" % [id, _weapon])
	elif id == &"player_vault": _rustled = voices.clock; play_first_person(&"cloth_heavy", -2.0)
	var e := SoundBank.find(name)
	if e == null: return
	var low := e.bus == &"Characters"; var h := voices.play(e, acoustics.ear, volume_db if id != &"player_breath" else (volume_db + 8.0) * 0.4, 1.0 + randf_range(-pitch_jitter, pitch_jitter) * 0.5, null, Vector3(0, -0.15 if low else -0.35, 0.25 if low else 0.45), true)
	if id in [&"player_breath", &"player_hit", &"player_death"]: voices.stop(_mouth, 0.06); _mouth = h      # a cry ends the breath, the last cry everything

func shot(weapon: WeaponData, position: Vector3, first_person: bool) -> void:
	if weapon == null: return
	_hear(); var w := weapon.id
	if not SoundBank.WEAPONS.has(w): w = &"tern9" if weapon.suppressed else &"halden6"
	if first_person: _own_shot(w, weapon.suppressed); return
	var here := ReverbSends.of_room(ambience.map.room_at(position) if ambience.map else null); var d := position.distance_to(acoustics.ear); var s := Acoustics.Solution.new() if _probe == null else _probe; _probe = s
	acoustics.solve(position, voices.clock, s); var muffled := s.gain < -11.0; var close := 0.0 if muffled else 1.0 - smoothstep(16.0, 34.0, s.way)
	if close > 0.05: voices.play(SoundBank.find(StringName("shot_%s_near" % w)), position, linear_to_db(sqrt(close)))
	if close < 0.95: voices.play(SoundBank.find(StringName("shot_%s_far" % w)), position, linear_to_db(sqrt(1.0 - close)))
	if d < 45.0 and not muffled: voices.play(SoundBank.find(StringName("shot_%s_tail_%s" % [w, ReverbSends.tail(here)])), position, 0.0 if close > 0.3 else -3.0)
	if not weapon.suppressed and d < 5.0 and s.clear: mixer.strain(0.05)
var _probe: Acoustics.Solution

func footstep(surface: StringName, position: Vector3, speed: float, first_person: bool) -> void:
	_hear(); var gait := &"soft" if speed < 0.95 else (&"walk" if speed < 2.9 else &"run"); var k := {&"soft": 0.7, &"walk": 1.9, &"run": 4.2}[gait] as float
	var db := clampf(26.0 * log(maxf(speed, 0.1) / k) / 2.302585, -7.0, 4.0); var s := surface if SoundBank.STEPS.has(surface) else &"concrete"
	if first_person:
		voices.play(SoundBank.find(StringName("own_%s_%s" % [s, gait])), position, db, 1.0, null, Vector3(0, -1.5, 0.05), true)
		if gait == &"run" or randf() < 0.45: voices.play(SoundBank.find(&"cloth_light"), acoustics.ear, db + (6.0 if gait == &"run" else 0.0), 1.0, null, Vector3(0, -0.6, 0.1), true)
	else:
		voices.play(SoundBank.find(StringName("step_%s_%s" % [s, gait])), position + Vector3.UP * 0.12, db)
		if randf() < (0.7 if gait == &"run" else 0.35): voices.play(SoundBank.find(&"gear_far" if randf() < 0.4 else &"cloth_far"), position + Vector3.UP * 1.1, db)

## The opponents report while the mission is loading, before this is called; stop_world() has forgotten those of the last one.
func enter_map(map: MapRoot) -> void:
	_health = 100.0; _heart_left = 0.0; mixer.recover(); acoustics.enter(map); _hear(); ambience.enter(map, map.map_id if map else &"menu"); _music_want = -80.0
	if map: set_listener_room(map.room_at(acoustics.ear))

func set_listener_room(room: RoomVolume) -> void:
	if room != acoustics.room: acoustics.forget()
	acoustics.room = room; ambience.set_room(room)

func deafen(seconds: float) -> void: mixer.deafen(seconds)

func stop_world() -> void:
	voices.stop_all(); ambience.leave(); acoustics.enter(null); _enemies.clear(); _strikes.clear(); mixer.recover()

# ---------------------------------------------------------------- additions
func stop(handle: int, seconds := 0.05) -> void: voices.stop(handle, seconds)
func set_volume(handle: int, volume_db: float) -> void: voices.set_db(handle, volume_db)
func register_emitter(e: SoundEmitter) -> void: ambience.register(e)
func unregister_emitter(e: SoundEmitter) -> void: if ambience: ambience.unregister(e)

## A bullet that misses the listener. from/to is the path; supersonic rounds crack, the others hiss.
func pass_by(from: Vector3, to: Vector3, supersonic := true) -> void:
	_hear(); var p := Geometry3D.get_closest_point_to_segment(acoustics.ear, from, to); var d := p.distance_to(acoustics.ear)
	if d > 4.5 or p.distance_to(from) < 1.5: return
	var near := p if d > 0.35 else acoustics.ear + (p - acoustics.ear).normalized() * 0.35 + acoustics.right * 0.05
	if supersonic: voices.play(SoundBank.find(&"bullet_crack"), near)
	voices.play(SoundBank.find(&"bullet_whizz"), near, -4.0 if supersonic else 0.0)

## A failing fluorescent tube: call at every change of the light. The tick, and the hum while it burns, stay in step with it.
func ballast(position: Vector3, lit: bool, strength := 1.0) -> void:
	_hear(); voices.play(SoundBank.find(&"ballast_tick"), position, linear_to_db(clampf(strength, 0.05, 1.0)) - (0.0 if lit else 5.0), 1.0 if lit else 0.9)
## The hum of a lamp begins and ends with its light.
func lamp_hum(lamp: Vector3, on: bool) -> void: ambience.lamp_hum(lamp, on)

## A sound of which only the direction counts, such as a call from the side from which somebody will come. No wall takes
## anything from it: volume_db alone says how it arrives.
func play_from(id: StringName, direction: Vector3, volume_db := 0.0) -> void: _hear(); voices.play_sky(SoundBank.find(id), direction, volume_db, randf_range(0.98, 1.02), 0.0, -12.0, 1500.0)

## Lightning seen now. direction points to the strike, distance_m sets the delay and the character of the thunder.
func strike(direction: Vector3, distance_m := 1800.0) -> void:
	_strikes.append(Vector4(voices.clock + distance_m / 343.0, direction.x, direction.z, clampf(-1.0 - (distance_m - 500.0) / 330.0, -14.0, 0.0))); lightning.emit(clampf(900.0 / distance_m, 0.1, 1.0), direction)
func thunder(direction: Vector3, volume_db := 0.0) -> void: _hear(); ambience.thunder(direction if direction.length() > 0.1 else Vector3(0, 1, -1), volume_db)

func play_music(id: StringName, fade_in := 3.0) -> void:
	var e := SoundBank.find(id)
	if e == null: return
	if _music.stream != e.streams[0] or not _music.playing: _music.stream = e.streams[0]; _music.volume_db = -60.0 if fade_in > 0.0 else e.volume; _music.play()
	_music_want = e.volume
func stop_music() -> void: _music_want = -80.0

## Where a noise (see Events.noise) seems to come from for good ears at the place of the listener, or null when they would not
## notice it: further away than it carries, lost behind walls and doors, drowned by rain or by ringing ears.
## The HUD puts sounds into words only as far as this goes. What has just begun to sound at the place is judged by its own level,
## a noise without a sound by what it carries. INF: a call of play_from, which no wall swallows.
const CARRIED := -40.0                 ## LUFS left of a noise where it has come as far as it carries; a low estimate for every sound of the bank
const FAINTEST := -50.0
func heard_from(position: Vector3, loudness_m: float) -> Variant:
	_hear(); var from := position; var level := INF; var real := -INF; var least := FAINTEST + 25.0 * mixer.deaf
	if loudness_m < INF:
		if position.distance_to(acoustics.ear) > loudness_m: return null
		var s := Acoustics.Solution.new(); acoustics.solve(position, voices.clock, s); from = s.pos; level = CARRIED + linear_to_db(loudness_m / maxf(s.way, 1.0)) + s.gain
		if s.way > loudness_m: return null
	for v in voices.voices:
		if v.on and not v.own and v.born == voices.clock and (v.fixed if loudness_m == INF else v.at.distance_squared_to(position) < 3.0): real = maxf(real, v.level() - linear_to_db(maxf(v.sol.way / v.e.reach, 1.0)))
	for b in ambience._beds: if b.e: least = maxf(least, b.e.level + b.db + ambience.level - 3.0)
	return from if (real if real > -INF else level) > least else null

## Numbers for tests and the performance overlay.
func stats() -> Dictionary:
	return {voices = voices.active() + ambience.beds_playing() + int(_ui[0].playing) + int(_ui[1].playing) + int(_music.playing) + int(mixer._ring.playing), peak = voices.peak, stolen = voices.stolen, refused = voices.refused, rays = acoustics.rays, paths = acoustics.paths, beds = ambience.beds_playing(), deaf = mixer.deaf, openness = ambience.openness}

# ---------------------------------------------------------------- inside
func _hear() -> void:
	var c := get_viewport().get_camera_3d()
	if c: acoustics.listen(c)

func _own_shot(w: StringName, quiet: bool) -> void:
	var room := ReverbSends.of_room(acoustics.room) if acoustics.room else &"room_medium"; var tail := ReverbSends.tail(room)
	voices.play_flat(SoundBank.find(StringName("shot_%s_own" % w))); voices.play_flat(SoundBank.find(StringName("shot_%s_own_%s" % [w, tail])), -5.0 if room == &"room_soft" else 0.0)
	if ambience.openness > 0.35 and tail != &"outdoor": voices.play_flat(SoundBank.find(StringName("shot_%s_own_outdoor" % w)), -4.0)
	if not quiet: mixer.strain({&"small": 0.055, &"corridor": 0.04, &"medium": 0.03, &"large": 0.016, &"outdoor": 0.005}[tail] * (1.9 if w == &"orsk12" else (0.7 if w == &"lode9" else 1.0)))

func _on_floor(id: StringName, at: Vector3) -> StringName:
	var kind := ""
	match id:
		&"casing_pistol", &"casing_rifle", &"casing": kind = "casing_brass_"
		&"casing_shell": kind = "casing_hull_"
		&"mag_drop", &"device_bounce", &"body_fall": kind = String(id) + "_"
		_: return id
	var c := get_viewport().get_camera_3d(); var s := &"concrete"
	if c: 
		_down.from = at + Vector3.UP * 0.12; _down.to = at + Vector3.DOWN * 0.6; var h := c.get_world_3d().direct_space_state.intersect_ray(_down)
		if not h.is_empty(): s = Surface.of(h.collider)
	var g := "soft" if s in [&"carpet", &"fabric", &"soil", &"flesh", &"paper"] else ("wood" if s == &"wood" else ("metal" if s == &"metal" else "hard"))
	if not SoundBank.has(StringName(kind + g)): g = "soft" if g == "soft" else "hard"
	return StringName(kind + g)

func _breath_kind(volume_db: float) -> StringName:
	if _health < 35.0: return &"player_breath_hurt"
	return &"player_breath_strained" if volume_db > -9.0 else &"player_breath_calm"

func _on_glass(at: Vector3, _by: Node) -> void: ambience.glass_broken(at)

## The pellets of one shell are one blow.
func _on_player_damaged(_info: DamageInfo, health: float) -> void:
	_health = health
	if voices.clock - _struck > 0.03: _struck = voices.clock; play_first_person(&"player_impact")

func _on_enemy_died(enemy: Node, info: DamageInfo) -> void:
	_enemies.erase(enemy); var e := enemy as Node3D
	if e == null or not e.is_inside_tree(): return
	var at := e.global_position; var own := _voice_pitch(enemy); _hear(); voices.hush(e)      # the round itself has been heard through Fx
	if info == null or info.zone != &"head": voices.play(SoundBank.find(&"voice_death"), at + Vector3.UP * 1.5, 0.0, own)
	get_tree().create_timer(randf_range(0.5, 0.75), false).timeout.connect(func() -> void: play(&"body_fall", at + Vector3.UP * 0.2))

## Words are subtitles; the ear gets a short human sound that fits them. Every opponent keeps one voice pitch.
const SAID := {&"SUSPICIOUS": &"voice_quiet", &"INVESTIGATE": &"voice_radio", &"NOTHING": &"voice_quiet", &"CONTACT": &"voice_alert", &"LOST": &"voice_radio", &"SEARCH": &"voice_radio", &"PUSH": &"voice_effort", &"FLANK": &"voice_radio", &"RELOAD": &"voice_effort", &"HURT": &"voice_pain", &"RETREAT": &"voice_alert", &"BODY": &"voice_alert",
	&"DOOR": &"voice_signal", &"GLASS": &"voice_alert", &"LIGHT": &"voice_quiet", &"BEAM": &"voice_signal", &"FLASH": &"voice_pain", &"DECOY": &"voice_quiet", &"COPY": &"voice_radio", &"WARN": &"voice_alert", &"GIVEUP": &"voice_radio", &"SUPPRESS": &"voice_effort", &"LOCKED": &"voice_quiet", &"IDLE": &"voice_quiet"}
func _on_enemy_said(enemy: Node, key: StringName) -> void:
	var e := enemy as Node3D
	if e == null or not e.is_inside_tree(): return
	_hear(); voices.play(SoundBank.find(SAID.get(StringName(String(key).get_slice("_", 1)), &"voice_quiet")), e.global_position + Vector3.UP * 1.55, 0.0, _voice_pitch(enemy), e, Vector3(0, 1.55, 0))
static func _voice_pitch(n: Node) -> float: return 0.90 + 0.17 * fposmod(sin(float(n.get_instance_id() % 9973)) * 43758.5, 1.0)

func _on_state(s: int) -> void:
	mixer.set_paused(s == Game.State.PAUSED)
	match s:
		Game.State.MENU:
			if ambience.map == null: ambience.enter(null, &"menu")
			ambience.level = -5.0
			play_music(&"music_menu", 4.0)
		Game.State.LOADING, Game.State.BRIEFING, Game.State.PLAYING: stop_music(); ambience.level = 0.0
		Game.State.RESULTS: mixer.recover(); ambience.level = -8.0; play_music(&"music_success" if Game.last_result.get("success", false) else &"music_failure", 0.0)

func _process(delta: float) -> void:
	_hear()
	if not _todo.is_empty(): _load_some(3000 if Game.is_playing() else 9000)
	if ambience.map != Game.map and is_instance_valid(Game.map) and Game.state >= Game.State.BRIEFING: enter_map(Game.map)
	_look -= delta
	if _look <= 0.0 and ambience.map != null and Game.player == null:       # menu stage and flythroughs have no player to report the room
		_look = 0.25; var r := ambience.map.room_at(acoustics.ear)
		if r != acoustics.room and r != null: set_listener_room(r)
	if _music.playing:
		_music.volume_db = move_toward(_music.volume_db, _music_want, delta * (14.0 if _music_want > -70.0 else 22.0))
		if _music.volume_db < -62.0 and _music_want < -70.0: _music.stop()
	for i in range(_strikes.size() - 1, -1, -1): if voices.clock >= _strikes[i].x: thunder(Vector3(_strikes[i].y, 0.35, _strikes[i].z), _strikes[i].w); _strikes.remove_at(i)
	if get_tree().paused or not Game.is_playing(): return
	_heartbeat(delta); _nerve -= delta
	if _nerve <= 0.0: _nerve = randf_range(2.4, 4.5); _enemy_breath()

## Rare on purpose: only after a serious wound, for a few seconds, then it fades from attention.
func _heartbeat(delta: float) -> void:
	if _health > 40.0: _heart_left = 9.0; return
	if _health > 24.0 or _health <= 0.0 or _heart_left <= 0.0: return
	_heart -= delta; _heart_left -= delta
	if _heart <= 0.0: _heart = 0.72; voices.play_flat(SoundBank.find(&"heartbeat"), lerpf(-12.0, 0.0, clampf(_heart_left / 4.0, 0.0, 1.0)))

## The nearest opponent within a few metres can be heard breathing before he is seen.
func _enemy_breath() -> void:
	var best: Node3D = null; var near := 6.5
	for e in _enemies: if is_instance_valid(e) and e.is_inside_tree() and e.global_position.distance_to(acoustics.ear) < near: best = e; near = e.global_position.distance_to(acoustics.ear)
	if best: voices.play(SoundBank.find(&"voice_breath"), best.global_position + Vector3.UP * 1.55, 0.0, _voice_pitch(best), best, Vector3(0, 1.55, 0))
