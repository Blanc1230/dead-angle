class_name UiHud
extends Control
## Assembles the HUD from its pieces and decides what the configuration, the single switches and the
## difficulty allow. With demo = true it shows sample values for the settings preview.
const Condition := preload("res://ui/hud/hud_condition.gd")
const Weapon := preload("res://ui/hud/hud_weapon.gd")
const Objective := preload("res://ui/hud/hud_objective.gd")
const Centre := preload("res://ui/hud/hud_centre.gd")
const Subtitles := preload("res://ui/hud/hud_subtitles.gd")
const Marker := preload("res://ui/hud/hud_marker.gd")
const Readout := preload("res://ui/hud/hud_readout.gd")
const VAULT_CHECK := 0.16            ## seconds between two looks for something to climb over
const VOICE_RANGE := 24.0            ## metres within which a spoken line can be understood
## Sounds in words: kind of noise -> [text, seconds before the same kind is shown again for the same side].
const SOUNDS := {&"shot": [&"SUB_SHOT", 3.5], &"glass": [&"SUB_GLASS", 2.5], &"door": [&"SUB_DOOR", 4.0], &"decoy": [&"SUB_DECOY", 3.5], &"step": [&"SUB_STEPS", 6.0], &"voice": [&"SUB_CALL", 2.5]}
const SOUND_TIME := 2.2
const CRACK := 14.0                  ## metres a crack in a pane carries; only glass that falls gets a line
const QUIET: Array[StringName] = [&"step", &"door"]      ## drowned by a shot of the player
var demo := false
var eye: Variant = null              ## Transform3D of the player camera
var condition: Condition
var weapon: Weapon
var objective: Objective
var centre: Centre
var subtitles: Subtitles
var marker: Marker
var readout: Readout
var _active := false
var _fps_in := 0.0
var _kick := 0.0
var _vault_in := 0.0
var _style := "full"
var _clock := 0.0                    ## seconds of play
var _again := {}                     ## kind and side of a sound -> time from which it is shown again
var _drowned := 0.0                  ## until then the last shot of the player rings in his ears
var _prompt: StringName = &""        ## what the use key would do now
var _language := ""                  ## of the lines on the screen

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT)
	condition = Condition.new(); weapon = Weapon.new(); objective = Objective.new(); centre = Centre.new(); subtitles = Subtitles.new(); marker = Marker.new(); readout = Readout.new()
	for p: Control in [marker, centre, condition, weapon, objective, subtitles, readout]: p.set(&"hud", self); add_child(p)
	resized.connect(_layout)

func _ready() -> void:
	Settings.changed.connect(func(k: StringName, _v: Variant) -> void: if k.begins_with("game/") or k.begins_with("access/") or k == &"bindings": configure())
	if not demo: _listen()
	configure(); _layout(); _language = TranslationServer.get_locale()

func _listen() -> void:
	Events.weapon_changed.connect(weapon.set_weapon); Events.ammo_changed.connect(func(m: int, s: int, c: bool) -> void: weapon.set_ammo(m + int(c), s))
	Events.fire_mode_changed.connect(weapon.set_mode); Events.utility_changed.connect(weapon.set_utility)
	Events.weapon_fired.connect(func(_d: WeaponData, by: Node) -> void: if by == Game.player or (Game.player and by == Game.player.get(&"weapons")): _kick = minf(_kick + 0.6, 2.0); _drowned = _clock + 0.4)
	Events.objective_updated.connect(_on_objective); Events.wave_changed.connect(objective.set_wave)
	Events.focus_changed.connect(func(i: Interactable, p: StringName) -> void: _prompt = p if i else &""; _write_prompt())
	Events.interact_progress.connect(func(f: float) -> void: centre.progress = f)
	Events.player_damaged.connect(func(i: DamageInfo, _h: float) -> void: if i: centre.add_hit((i.source as Node3D).global_position if i.source is Node3D and is_instance_valid(i.source) else i.position - i.direction * 4.0))
	Events.player_died.connect(func(_i: DamageInfo) -> void: _set_shown(false)); Events.mission_started.connect(func(_c: MissionConfig) -> void: _begin())
	Events.subtitle.connect(func(k: StringName, s: float) -> void: _speak(tr(k), s)); Events.enemy_said.connect(_on_voice)
	Events.noise.connect(_on_noise); Events.overheard.connect(_on_noise)

func _on_objective(key: StringName, done: int, total: int, at: Variant) -> void:
	if at != objective.target: marker.wake()
	objective.set_objective(key, done, total, at)

func _begin() -> void: subtitles.clear(); _again.clear(); centre.clear(); marker.clear(); objective.clear(); configure(); _set_shown(true); condition.wake(); weapon.wake(); objective.wake()
func _write_prompt() -> void: centre.prompt = tr(_prompt) if _prompt != &"" and centre.get_meta(&"prompts", true) else ""

## "Speaker: line" and 「說話者：台詞」 are split so the name can be set apart.
func _speak(text: String, seconds: float) -> void:
	for sep: String in [": ", "："]:
		var i := text.find(sep)
		if i > 0 and i < 24: subtitles.say(text.left(i), text.substr(i + sep.length()), seconds); return
	subtitles.say("", text, seconds)

func _on_voice(enemy: Node, key: StringName) -> void:
	var e := enemy as Node3D; var from: Variant = null
	if e and eye != null:
		from = AudioDirector.heard_from(e.global_position + Vector3.UP * 1.55, VOICE_RANGE)
		if from == null: return
	subtitles.say(tr(&"HUD_HOSTILE"), tr(key), 2.6, _side(from))

## Nobody reads more than he could hear, and not from where it is but from where the ear looks for it. What the player does
## himself needs no words, except the decoy, which calls for him.
func _on_noise(at: Vector3, loudness: float, kind: StringName, by: Node) -> void:
	if not SOUNDS.has(kind) or eye == null or not subtitles.enabled or (by == Game.player and kind != &"decoy") or (kind == &"glass" and loudness <= CRACK) or (_clock < _drowned and kind in QUIET): return
	var from: Variant = AudioDirector.heard_from(at + (Vector3.UP if kind == &"door" else Vector3.ZERO), loudness)      # a door stands on the floor, its handle is what sounds
	if from == null: return
	var side := _side(from); var id := "%s %d" % [kind, side]
	if _clock >= float(_again.get(id, 0.0)) and subtitles.say("", tr(SOUNDS[kind][0]), SOUND_TIME, side, true, kind == &"decoy"): _again[id] = _clock + float(SOUNDS[kind][1])

## -1 left, 1 right, 0 ahead, behind or withheld by the difficulty.
func _side(from: Variant) -> int:
	if from == null or eye == null or not _direction_allowed(): return 0
	var t: Transform3D = eye; var v: Vector3 = t.basis.inverse() * (from - t.origin); return 0 if absf(v.x) <= absf(v.z) * 0.45 else (1 if v.x > 0.0 else -1)

func set_active(on: bool) -> void:
	_active = on; visible = on
	if on: configure(); _set_shown(demo or Game.player == null or Game.player.get(&"alive") != false)
func _set_shown(on: bool) -> void:
	for p: Control in [condition, weapon, objective, centre, marker, readout]: p.visible = on; p.set_meta(&"off", not on)
## Another language, palette or size: whatever is on the screen is written again.
func restyle() -> void:
	if _language != TranslationServer.get_locale(): _language = TranslationServer.get_locale(); subtitles.clear()
	configure(); _layout(); objective.translate()

func _difficulty() -> DifficultyData: return Game.config.difficulty if Game.config and not demo else null
func _direction_allowed() -> bool: var d := _difficulty(); return (d == null or d.show_enemy_direction) and _style != "immersive"

func configure() -> void:
	var s := func(k: String) -> bool: return Settings.get_value(StringName("game/" + k))
	var d := _difficulty(); _style = Settings.get_value(&"game/hud"); var order := ["full", "minimal", "immersive"]
	if d and d.force_hud != &"" and order.find(String(d.force_hud)) > order.find(_style): _style = String(d.force_hud)   # difficulty can only take away
	var full := _style == "full"; var on := _style != "immersive"
	condition.allowed = on and s.call("show_health"); condition.hold = INF if full else 4.0
	weapon.show_ammo = s.call("show_ammo"); weapon.show_equipment = s.call("show_equipment"); weapon.allowed = on and (weapon.show_ammo or weapon.show_equipment); weapon.hold = INF if full else 4.0
	objective.allowed = s.call("show_objective"); objective.hold = 8.0 if on else 5.0
	centre.allowed = true; centre.cross = on and s.call("show_crosshair") and (d == null or d.allow_crosshair); centre.dot_only = not full; centre.direction = _direction_allowed()
	centre.key_only = not on; centre.set_meta(&"prompts", s.call("show_prompts")); centre.set_meta(&"hints", on and s.call("show_prompts"))
	marker.allowed = on and s.call("show_markers") and (d == null or d.show_enemy_direction); marker.hold = INF if full else 8.0
	subtitles.enabled = Settings.get_value(&"access/subtitles"); subtitles.allowed = subtitles.enabled; subtitles.letter = Settings.get_value(&"access/subtitle_size"); subtitles.backing_alpha = Settings.get_value(&"access/subtitle_backing")
	readout.allowed = s.call("show_timer") or s.call("show_fps"); _write_prompt()
	for p: Control in [condition, weapon, objective, centre, marker, subtitles, readout]: p.queue_redraw()
	if demo: _sample()

func _layout() -> void:
	var w := minf(size.x, size.y * 2.25); var x := (size.x - w) * 0.5; var m := roundf(clampf(size.y * 0.045, 20.0, 48.0))
	condition.position = Vector2(x + m, size.y - m - condition.size.y); weapon.position = Vector2(x + w - m - weapon.size.x, size.y - m - 86.0); objective.position = Vector2(x + m, m)
	readout.position = Vector2(x + w - m - readout.size.x, m)

func _process(delta: float) -> void:
	if not demo and not _active: return
	if not demo: _read(delta)
	if condition.get_meta(&"off", false): subtitles.tick(delta); subtitles.fade(delta); return
	weapon.tick(delta); centre.tick(delta); subtitles.tick(delta)
	for p in [condition, weapon, objective, centre, marker, subtitles, readout]: p.fade(delta)
	_fps_in -= delta
	if _fps_in <= 0.0:
		_fps_in = 0.25; var out := PackedStringArray()
		if Settings.get_value(&"game/show_timer"): out.append(UiText.clock(252.0 if demo else (float(Game.mission.get(&"elapsed")) if Game.mission else 0.0)))
		if Settings.get_value(&"game/show_fps"): out.append("%d FPS  %.1f ms" % [roundi(Engine.get_frames_per_second()), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)])
		readout.text = "\n".join(out)

func _read(delta: float) -> void:
	_clock += delta; var p := Game.player as Player
	if p == null or not is_instance_valid(p): eye = null; return
	var cam := p.get(&"camera") as Camera3D; eye = cam.global_transform if cam else null
	condition.update(float(p.get(&"health")) / maxf(float(p.get(&"max_health")), 1.0)); var rig: Node = p.get(&"weapons")
	if eye != null: objective.locate((eye as Transform3D).origin)
	marker.track(objective.target, cam, func(at: Vector3) -> Vector2: return p.fx.lens_point(cam.unproject_position(at)), delta)
	if rig == null or cam == null: return
	centre.at = p.aim_screen_position(); _look_for_vault(p, delta)
	centre.aim = float(rig.get(&"aim_fraction")); _kick = move_toward(_kick, 0.0, delta * 5.0); var w := rig.get(&"current") as WeaponData
	if w == null: return
	var deg: float = rig.call(&"spread_deg") if rig.has_method(&"spread_deg") else w.hip_spread_deg * (1.0 + minf(p.call(&"speed"), 5.0) * 0.22 + _kick) * (0.75 if p.get(&"stance") == &"crouch" else 1.0)
	var px := tan(deg_to_rad(deg)) / tan(deg_to_rad(cam.fov * 0.5)) * size.y * 0.5; centre.spread_px = lerpf(centre.spread_px, px, 1.0 - exp(-delta * 18.0))

## The player's own test decides, so the hint never promises a climb that would fail.
func _look_for_vault(p: Player, delta: float) -> void:
	_vault_in -= delta
	if _vault_in > 0.0: return
	_vault_in = VAULT_CHECK
	var asks: bool = centre.get_meta(&"hints", true) and centre.prompt == "" and p.alive and not p.frozen and p.grounded and not p.is_vaulting() and p.speed() < 4.0 and centre.aim < 0.1
	centre.hint = tr(&"HUD_VAULT") if asks and not p.motor.vault.find().is_empty() else ""

# ---------------------------------------------------------------- preview
func _sample() -> void:
	var w: WeaponData = Game.weapons[StringName(Profile.loadout.primary)]
	if weapon.data != w: weapon.set_weapon(w)
	weapon.set_ammo(roundi(w.magazine * 0.7), w.magazine * 3); weapon.set_utility(&"flash", 2); condition.update(0.72); objective.set_objective(&"HUD_SAMPLE_OBJECTIVE", 3, 8, null); objective.hold = INF
	condition.hold = INF; weapon.hold = INF                       # the preview shows every piece the configuration can show
	centre.prompt = tr(&"HUD_SAMPLE_PROMPT") if centre.get_meta(&"prompts", true) else ""; centre.spread_px = 20.0; subtitles.clear(); subtitles.say(tr(&"HUD_HOSTILE"), tr(&"HUD_SAMPLE_LINE"), 1e6, -1); subtitles.say("", tr(&"SUB_STEPS"), 1e6, 1, true)
