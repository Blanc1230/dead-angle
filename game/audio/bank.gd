class_name SoundBank
## The sound bank: id -> files, loudness, bus, distance model, polyphony and priority. OWNER: audio. See docs/AUDIO.md.
## `level` is the wanted loudness at the ear in LUFS (loudest 100 ms) while the source is closer than `reach`.
## The measured loudness of the files comes from bank_levels.gd (generated), so changing a file never changes the mix.
## Kinds: [bus, reach m, polyphony, priority 0..100, pitch jitter, max distance m, wet dB]
const KINDS := {
	&"shot": [&"Weapons", 7.0, 8, 90, 0.02, 160.0, -80.0], &"shot_tail": [&"Weapons", 9.0, 5, 62, 0.02, 160.0, -80.0], &"shot_far": [&"Weapons", 22.0, 5, 80, 0.04, 220.0, -80.0],
	&"own": [&"Weapons", 0.0, 6, 100, 0.012, 0.0, -80.0], &"own_tail": [&"Weapons", 0.0, 4, 88, 0.02, 0.0, -80.0],
	&"impact": [&"Weapons", 2.6, 7, 55, 0.07, 50.0, 0.0], &"whizz": [&"Weapons", 1.6, 4, 84, 0.08, 14.0, -6.0], &"casing": [&"Weapons", 1.5, 6, 18, 0.06, 16.0, 0.0], &"blast": [&"Weapons", 10.0, 2, 98, 0.02, 200.0, 4.0],
	&"step_own": [&"Footsteps", 3.0, 3, 86, 0.04, 0.0, -3.0], &"step": [&"Footsteps", 2.4, 9, 76, 0.05, 34.0, 0.0],
	&"voice": [&"Characters", 2.6, 5, 82, 0.0, 42.0, 0.0], &"murmur": [&"Characters", 1.4, 3, 40, 0.0, 14.0, 0.0], &"self": [&"Characters", 3.0, 2, 92, 0.02, 0.0, -10.0], &"fall": [&"Characters", 2.6, 3, 74, 0.05, 36.0, 0.0],
	&"hand": [&"Foley", 3.0, 6, 78, 0.02, 0.0, -4.0], &"hand_far": [&"Foley", 2.4, 4, 66, 0.03, 26.0, 0.0], &"door": [&"Foley", 3.0, 5, 80, 0.03, 45.0, 2.0], &"object": [&"Foley", 2.2, 8, 48, 0.06, 30.0, 0.0], &"glass": [&"Foley", 3.5, 4, 78, 0.04, 60.0, 2.0],
	&"ui": [&"UI", 0.0, 2, 95, 0.02, 0.0, -80.0], &"music": [&"Music", 0.0, 1, 99, 0.0, 0.0, -80.0],
	&"bed": [&"Ambience", 0.0, 1, 99, 0.0, 0.0, -80.0], &"emitter": [&"Ambience", 1.6, 8, 35, 0.0, 22.0, -4.0], &"spot": [&"Ambience", 3.0, 3, 30, 0.07, 90.0, 0.0],      # emitter: six may sound at once, all of one kind, and two more fade away meanwhile
}
## id -> [file base under assets/audio, kind, level LUFS]
const SOUNDS := {
	&"bullet_whizz": ["impact/whizz", &"whizz", -21.0], &"bullet_crack": ["impact/crack", &"whizz", -15.0], &"ricochet": ["impact/ricochet", &"impact", -25.0], &"blade": ["impact/flesh", &"impact", -28.0],
	&"impact_concrete": ["impact/concrete", &"impact", -20.0], &"impact_stone": ["impact/stone", &"impact", -20.0], &"impact_plaster": ["impact/plaster", &"impact", -22.0], &"impact_wood": ["impact/wood", &"impact", -21.0], &"impact_glass": ["impact/glass", &"impact", -21.0],
	&"impact_metal": ["impact/metal", &"impact", -19.0], &"impact_tile": ["impact/tile", &"impact", -20.0], &"impact_vinyl": ["impact/vinyl", &"impact", -23.0], &"impact_carpet": ["impact/carpet", &"impact", -26.0], &"impact_fabric": ["impact/fabric", &"impact", -26.0],
	&"impact_plastic": ["impact/plastic", &"impact", -23.0], &"impact_soil": ["impact/soil", &"impact", -25.0], &"impact_wet": ["impact/wet", &"impact", -23.0], &"impact_flesh": ["impact/flesh", &"impact", -22.0], &"impact_paper": ["impact/paper", &"impact", -26.0],
	&"glass_crack": ["glass/crack", &"glass", -20.0], &"glass_shatter": ["glass/shatter", &"glass", -14.0], &"glass_debris": ["glass/debris", &"object", -30.0],
	&"casing_brass_hard": ["casing/brass_hard", &"casing", -33.0], &"casing_brass_wood": ["casing/brass_wood", &"casing", -35.0], &"casing_brass_metal": ["casing/brass_metal", &"casing", -32.0], &"casing_brass_soft": ["casing/brass_soft", &"casing", -45.0],
	&"casing_hull_hard": ["casing/hull_hard", &"casing", -34.0], &"casing_hull_soft": ["casing/hull_soft", &"casing", -45.0],
	&"mag_drop_hard": ["handling/mag_drop_hard", &"object", -27.0], &"mag_drop_wood": ["handling/mag_drop_wood", &"object", -28.0], &"mag_drop_metal": ["handling/mag_drop_metal", &"object", -27.0], &"mag_drop_soft": ["handling/mag_drop_soft", &"object", -34.0],
	&"weapon_draw": ["foley/draw", &"hand", -30.0], &"weapon_holster": ["foley/holster", &"hand", -31.0], &"weapon_rattle": ["foley/rattle", &"hand", -30.0], &"mag_pouch": ["foley/pouch", &"hand", -29.0], &"pump_far": ["handling/pump_far", &"hand_far", -22.0],
	&"utility_pin": ["foley/pin", &"hand", -27.0], &"utility_throw": ["foley/throw", &"hand", -28.0], &"dressing_wrap": ["foley/wrap", &"hand", -30.0], &"dressing_tear": ["foley/tear", &"hand", -28.0], &"pickup": ["foley/pickup", &"hand", -27.0],
	&"cloth_light": ["foley/cloth_light", &"hand", -44.0], &"cloth_heavy": ["foley/cloth_heavy", &"hand", -38.0], &"cloth_far": ["foley/cloth_far", &"murmur", -39.0], &"gear_far": ["foley/gear_far", &"murmur", -37.0], &"player_vault": ["foley/vault", &"hand", -25.0],
	&"player_breath_calm": ["voice/own_calm", &"self", -40.0], &"player_breath_strained": ["voice/own_strained", &"self", -29.0], &"player_breath_hurt": ["voice/own_hurt", &"self", -28.0], &"player_hit": ["voice/own_hit", &"self", -22.0], &"player_death": ["voice/own_death", &"self", -20.0],
	&"player_impact": ["impact/own_hit", &"self", -17.0], &"heartbeat": ["voice/heartbeat", &"self", -30.0], &"tinnitus": ["voice/tinnitus", &"self", -34.0],
	&"voice_breath": ["voice/breath", &"murmur", -34.0], &"voice_alert": ["voice/alert", &"voice", -24.0], &"voice_effort": ["voice/effort", &"voice", -24.0], &"voice_quiet": ["voice/quiet", &"voice", -30.0], &"voice_radio": ["voice/radio", &"voice", -31.0], &"voice_signal": ["voice/signal", &"voice", -29.0],
	&"voice_pain": ["voice/pain", &"voice", -20.0], &"voice_death": ["voice/death", &"voice", -20.0], &"body_fall_hard": ["foley/fall_hard", &"fall", -21.0], &"body_fall_soft": ["foley/fall_soft", &"fall", -25.0],
	&"flashlight_on": ["object/torch_on", &"hand", -24.0], &"flashlight_off": ["object/torch_off", &"hand", -25.0], &"switch": ["object/switch", &"object", -25.0], &"curtain": ["object/curtain", &"object", -28.0], &"curtain_brush": ["object/curtain_brush", &"object", -35.0],
	&"chair": ["foley/chair", &"hand_far", -27.0], &"knock_wood": ["object/knock_wood", &"object", -24.0], &"knock_metal": ["object/knock_metal", &"object", -24.0], &"knock_glass": ["object/knock_glass", &"object", -26.0],
	&"knock_plastic": ["object/knock_plastic", &"object", -27.0], &"knock_ceramic": ["object/knock_ceramic", &"object", -24.0], &"knock_soft": ["object/knock_soft", &"object", -31.0], &"knock_paper": ["object/knock_paper", &"object", -32.0],
	&"device_bounce_hard": ["object/device_hard", &"object", -21.0], &"device_bounce_soft": ["object/device_soft", &"object", -30.0], &"flash_bang": ["object/flash", &"blast", -7.0], &"decoy_noise": ["object/decoy", &"door", -20.0], &"steel_fall": ["handling/mag_drop_metal", &"door", -12.0], &"steel_lock": ["door/metal_handle", &"door", -19.0],
	&"door_wood_handle": ["door/wood_handle", &"door", -28.0], &"door_wood_open": ["door/wood_open", &"door", -26.0], &"door_wood_close": ["door/wood_close", &"door", -23.0], &"door_wood_slam": ["door/wood_slam", &"door", -14.0], &"door_wood_creak": ["door/wood_creak", &"door", -28.0], &"door_wood_locked": ["door/wood_locked", &"door", -24.0],
	&"door_metal_handle": ["door/metal_handle", &"door", -25.0], &"door_metal_open": ["door/metal_open", &"door", -23.0], &"door_metal_close": ["door/metal_close", &"door", -19.0], &"door_metal_slam": ["door/metal_slam", &"door", -11.0], &"door_metal_creak": ["door/metal_creak", &"door", -26.0], &"door_metal_locked": ["door/metal_locked", &"door", -22.0],
	&"door_hospital_handle": ["door/hospital_handle", &"door", -27.0], &"door_hospital_open": ["door/hospital_open", &"door", -25.0], &"door_hospital_close": ["door/hospital_close", &"door", -22.0], &"door_hospital_slam": ["door/hospital_slam", &"door", -14.0], &"door_hospital_creak": ["door/hospital_creak", &"door", -27.0], &"door_hospital_locked": ["door/hospital_locked", &"door", -24.0],
	&"door_swing_handle": ["door/swing_push", &"door", -27.0], &"door_swing_open": ["door/swing_open", &"door", -25.0], &"door_swing_close": ["door/swing_close", &"door", -24.0], &"door_swing_slam": ["door/swing_slam", &"door", -16.0], &"door_swing_creak": ["door/hospital_creak", &"door", -28.0], &"door_swing_locked": ["door/hospital_locked", &"door", -24.0],
	&"door_glass_handle": ["door/glass_handle", &"door", -30.0], &"door_glass_open": ["door/glass_open", &"door", -28.0], &"door_glass_close": ["door/glass_close", &"door", -25.0], &"door_glass_slam": ["door/glass_slam", &"door", -17.0], &"door_glass_creak": ["door/glass_creak", &"door", -33.0], &"door_glass_locked": ["door/glass_locked", &"door", -25.0],
	&"ui_move": ["ui/move", &"ui", -36.0], &"ui_tick": ["ui/tick", &"ui", -34.0], &"ui_select": ["ui/select", &"ui", -29.0], &"ui_back": ["ui/back", &"ui", -31.0], &"ui_error": ["ui/error", &"ui", -29.0], &"ui_start": ["ui/start", &"ui", -26.0],
	&"music_menu": ["music/menu", &"music", -28.0], &"music_success": ["music/success", &"music", -28.0], &"music_failure": ["music/failure", &"music", -28.0],
	# beds: stereo loops, level is the integrated loudness
	&"rain_open": ["ambience/rain_open", &"bed", -31.0], &"rain_closed": ["ambience/rain_closed", &"bed", -43.0], &"rain_deep": ["ambience/rain_deep", &"bed", -53.0], &"overcast_open": ["ambience/overcast_open", &"bed", -39.0], &"overcast_closed": ["ambience/overcast_closed", &"bed", -53.0],
	&"city_open": ["ambience/city_open", &"bed", -34.0], &"city_closed": ["ambience/city_closed", &"bed", -47.0], &"city_deep": ["ambience/city_deep", &"bed", -55.0], &"tone_home": ["ambience/tone_home", &"bed", -52.0], &"tone_soft": ["ambience/tone_soft", &"bed", -56.0], &"tone_plant": ["ambience/tone_plant", &"bed", -47.0],
	&"tone_ward": ["ambience/tone_ward", &"bed", -50.0], &"tone_corridor": ["ambience/tone_corridor", &"bed", -49.0], &"tone_office": ["ambience/tone_office", &"bed", -47.0], &"tone_server": ["ambience/tone_server", &"bed", -36.0], &"tone_empty": ["ambience/tone_empty", &"bed", -57.0],
	# positional loops
	&"loop_rain_opening": ["ambience/loop_rain_opening", &"emitter", -34.0], &"loop_city_opening": ["ambience/loop_city_opening", &"emitter", -36.0], &"loop_gutter": ["ambience/loop_gutter", &"emitter", -38.0], &"loop_foliage": ["ambience/loop_foliage", &"emitter", -40.0], &"loop_glass_rain": ["ambience/loop_glass_rain", &"emitter", -41.0],
	&"loop_vent": ["ambience/loop_vent", &"emitter", -42.0], &"loop_fridge": ["ambience/loop_fridge", &"emitter", -42.0], &"loop_tap": ["ambience/loop_tap", &"emitter", -34.0], &"loop_drip": ["ambience/loop_drip", &"emitter", -40.0], &"loop_ballast": ["ambience/loop_ballast", &"emitter", -46.0], &"loop_pump": ["ambience/loop_pump", &"emitter", -40.0],
	&"loop_plastic": ["ambience/loop_plastic", &"emitter", -45.0], &"loop_server": ["ambience/loop_server", &"emitter", -34.0], &"loop_printer": ["ambience/loop_printer", &"emitter", -45.0], &"loop_computer": ["ambience/loop_computer", &"emitter", -46.0], &"loop_lift": ["ambience/loop_lift", &"emitter", -40.0], &"loop_fire": ["ambience/loop_fire", &"emitter", -40.0], &"phone_buzz": ["object/phone_buzz", &"emitter", -38.0],
	# one-shots of the building
	&"thunder_near": ["ambience/thunder_near", &"spot", -20.0], &"thunder_far": ["ambience/thunder_far", &"spot", -29.0], &"timber": ["ambience/timber", &"spot", -38.0], &"glass_tick": ["ambience/glass_tick", &"spot", -41.0], &"glass_resonance": ["ambience/glass_resonance", &"spot", -42.0], &"gust": ["ambience/gust", &"spot", -38.0],
	&"pipe_knock": ["ambience/pipe_knock", &"spot", -36.0], &"far_door": ["ambience/far_door", &"spot", -36.0], &"lift_motor": ["ambience/lift_motor", &"spot", -40.0], &"plastic": ["ambience/plastic", &"spot", -40.0], &"drip": ["ambience/drip", &"spot", -39.0], &"ballast_tick": ["ambience/ballast_tick", &"spot", -36.0],
	&"steel_creak": ["ambience/steel_creak", &"spot", -40.0], &"printer_wake": ["ambience/printer_wake", &"spot", -38.0], &"fridge_click": ["ambience/fridge_click", &"spot", -40.0], &"vent_tick": ["ambience/vent_tick", &"spot", -42.0],
}
## weapon id -> own report LUFS, near report at 7 m, far report, tail relative to the report, handling family, handling pitch
const WEAPONS := {
	&"tern9": [-19.0, -21.0, -34.0, -7.0, &"smg", 1.0], &"halden6": [-9.5, -11.0, -21.0, -5.0, &"ar", 1.0], &"kitec": [-10.5, -12.0, -22.0, -5.5, &"ar", 1.06], &"orsk12": [-8.5, -10.0, -20.0, -4.5, &"sg", 1.0], &"lode9": [-12.0, -13.5, -24.0, -6.0, &"pst", 1.0],
}
const TAILS := {&"small": 0.0, &"medium": -1.0, &"large": -1.5, &"corridor": 0.5, &"outdoor": -7.0}   ## offset per space, dB
## handling event -> [level, family that must be used or empty for the family of the weapon in hand]
const HANDLING := {&"mag_release": [-31.0, &""], &"mag_out": [-26.0, &""], &"mag_guide": [-31.0, &""], &"mag_in": [-22.0, &""], &"bolt_back": [-23.0, &""], &"bolt_release": [-20.0, &""], &"slide_release": [-21.0, &"pst"], &"weapon_dry": [-26.0, &""], &"weapon_selector": [-31.0, &""],
	&"shell_touch": [-30.0, &"sg"], &"shell_in": [-24.0, &"sg"], &"pump_back": [-20.0, &"sg"], &"pump_forward": [-19.0, &"sg"]}
const HANDLING_FILE := {&"slide_release": "bolt_release", &"weapon_dry": "dry", &"weapon_selector": "selector"}
## floor -> file set, level offset. Gaits: soft (crouched or creeping), walk, run.
const STEPS := {&"concrete": ["concrete", 0.0], &"stone": ["tile", -0.5], &"tile": ["tile", 0.5], &"wood": ["wood", 0.0], &"vinyl": ["vinyl", -1.5], &"carpet": ["carpet", -6.0], &"metal": ["metal", 2.5], &"wet": ["wet", 1.0], &"soil": ["soil", -2.0],
	&"plaster": ["concrete", 0.0], &"glass": ["glass", 1.5], &"fabric": ["carpet", -7.0], &"plastic": ["vinyl", -0.5], &"flesh": ["carpet", -7.0], &"paper": ["vinyl", -1.0]}
const STEP_LEVEL := {&"soft": -43.0, &"walk": -34.0, &"run": -27.0}
const STEP_LEVEL_OTHER := {&"soft": -38.0, &"walk": -28.5, &"run": -23.0}       ## opponents wear boots and carry more
const ALIAS := {
	&"thunder": &"thunder_far", &"footstep": &"step_concrete_walk", &"mag_drop": &"mag_drop_hard", &"device_bounce": &"device_bounce_hard", &"body_fall": &"body_fall_hard", &"casing_pistol": &"casing_brass_hard", &"casing_rifle": &"casing_brass_hard", &"casing_shell": &"casing_hull_hard", &"casing": &"casing_brass_hard",
	&"slide": &"slide_release", &"shell_insert": &"shell_in", &"safety": &"weapon_selector", &"dry_fire": &"weapon_dry", &"raise": &"weapon_draw", &"lower": &"weapon_holster", &"player_breath": &"player_breath_calm", &"light_switch": &"switch", &"switch_on": &"switch", &"switch_off": &"switch", &"glass_break": &"glass_shatter", &"glass_impact": &"impact_glass",
	&"flash": &"flash_bang", &"decoy": &"decoy_noise", &"whizz": &"bullet_whizz", &"flyby": &"bullet_whizz", &"bullet_flyby": &"bullet_whizz", &"curtain_move": &"curtain", &"item_pickup": &"pickup", &"ammo_pickup": &"pickup", &"knock": &"knock_wood", &"prop_hit": &"knock_wood", &"enemy_pain": &"voice_pain", &"enemy_death": &"voice_death",
	&"knock_concrete": &"knock_ceramic", &"knock_stone": &"knock_ceramic", &"knock_tile": &"knock_ceramic", &"knock_plaster": &"knock_ceramic", &"knock_vinyl": &"knock_plastic", &"knock_carpet": &"knock_soft", &"knock_fabric": &"knock_soft", &"knock_soil": &"knock_soft", &"knock_flesh": &"knock_soft", &"knock_wet": &"knock_soft",
	&"ui_confirm": &"ui_select", &"ui_open": &"ui_select", &"ui_close": &"ui_back", &"ui_toggle": &"ui_tick", &"ui_slider": &"ui_tick", &"ui_hover": &"ui_move", &"ui_denied": &"ui_error",
}

const LOOP_LEAD := 5120               ## one QOA frame before the loop, see source/audio/store.py

class Entry:
	var id: StringName
	var paths := PackedStringArray()
	var streams: Array[AudioStream] = []
	var bus: StringName
	var volume := 0.0            ## dB that brings the files to their level
	var level := 0.0
	var reach := 1.0
	var polyphony := 4
	var priority := 50
	var jitter := 0.0
	var pitch := 1.0
	var far := 0.0
	var wet := 0.0
	var loop := false
	var loop_frames := 0         ## WAV loops carry a few samples more than this, see store.py
	var duration := 1.0
	var active := 0              ## voices playing now
	var last := -1
	func pick() -> AudioStream:
		var n := streams.size()
		if n == 0: return null
		var i := randi() % n
		if i == last and n > 1: i = (i + 1 + randi() % (n - 1)) % n
		last = i; return streams[i]

static var entries: Dictionary[StringName, Entry] = {}
static var _missing := {}

static func build() -> void:
	if not entries.is_empty(): return
	for id: StringName in SOUNDS: _add(id, SOUNDS[id][0], SOUNDS[id][1], SOUNDS[id][2])
	for w: StringName in WEAPONS:
		var d: Array = WEAPONS[w]; var p := "weapons/%s/" % w
		_add(StringName("shot_%s_own" % w), p + "own", &"own", d[0]); _add(StringName("shot_%s_near" % w), p + "near", &"shot", d[1]); _add(StringName("shot_%s_far" % w), p + "far", &"shot_far", d[2])
		for t: StringName in TAILS: _add(StringName("shot_%s_own_%s" % [w, t]), p + "tail_" + t, &"own_tail", d[0] + d[3] + TAILS[t]); _add(StringName("shot_%s_tail_%s" % [w, t]), p + "tail_" + t, &"shot_tail", d[1] + d[3] + TAILS[t])
		_add(StringName("reload_%s" % w), "handling/reload_" + d[4], &"hand_far", -25.0).pitch = d[5]
		for h: StringName in HANDLING:
			var fam: StringName = HANDLING[h][1] if HANDLING[h][1] != &"" else d[4]; var f := "handling/%s_%s" % [HANDLING_FILE.get(h, h), fam]
			if BankLevels.DATA.has(f): _add(StringName("%s_%s" % [h, w]), f, &"hand", HANDLING[h][0]).pitch = d[5]
	for h: StringName in HANDLING:
		var fam: StringName = HANDLING[h][1] if HANDLING[h][1] != &"" else &"ar"; _add(h, "handling/%s_%s" % [HANDLING_FILE.get(h, h), fam], &"hand", HANDLING[h][0])
	for s: StringName in STEPS:
		for g: StringName in STEP_LEVEL:
			_add(StringName("own_%s_%s" % [s, g]), "steps/%s_%s_own" % [STEPS[s][0], g], &"step_own", STEP_LEVEL[g] + STEPS[s][1]); _add(StringName("step_%s_%s" % [s, g]), "steps/%s_%s" % [STEPS[s][0], g], &"step", STEP_LEVEL_OTHER[g] + STEPS[s][1])

static func _add(id: StringName, file: String, kind: StringName, level: float) -> Entry:
	var e := Entry.new(); var k: Array = KINDS[kind]; var m: Array = BankLevels.DATA.get(file, []); e.id = id
	e.bus = k[0]; e.reach = k[1]; e.polyphony = k[2]; e.priority = k[3]; e.jitter = k[4]; e.far = k[5]; e.wet = k[6]; e.level = level; entries[id] = e
	if m.is_empty(): return e           # reported by the validation tool and once when somebody asks for it
	for i in int(m[0]): e.paths.append("res://assets/audio/%s_%02d.%s" % [file, i + 1, m[1]])
	e.loop = m[5]; e.loop_frames = m[6]; e.volume = level - float(m[3] if e.loop or kind == &"music" else m[2]); e.duration = m[4]
	return e

## Every lookup goes through here. Unknown names fall back to a close relative and are reported once.
static func find(id: StringName) -> Entry:
	var e: Entry = entries.get(id)
	if e == null and ALIAS.has(id): e = entries.get(ALIAS[id])
	if e == null:
		var s := String(id)
		if s.begins_with("impact_"): e = entries.get(&"impact_concrete")
		elif s.begins_with("casing_"): e = entries.get(&"casing_hull_hard" if s.contains("shell") else &"casing_brass_hard")
		elif s.begins_with("door_"): e = entries.get(StringName("door_wood_" + s.get_slice("_", s.get_slice_count("_") - 1)))
		elif s.begins_with("knock_") or s.begins_with("prop_"): e = entries.get(&"knock_wood")
		elif s.begins_with("ui_"): e = entries.get(&"ui_select")
		elif s.begins_with("reload_"): e = entries.get(&"reload_halden6")
	if e == null or e.paths.is_empty():
		if not _missing.has(id): _missing[id] = true; print("SOUND missing: ", id)
		return null
	if e.streams.is_empty(): load_entry(e)
	return e if not e.streams.is_empty() else null

static func load_entry(e: Entry) -> void:
	var a: Array[AudioStream] = []
	for p in e.paths:
		var s: AudioStream = load(p) if ResourceLoader.exists(p) else null
		if s == null: continue
		if e.loop: set_loop(s, e.loop_frames)
		a.append(s)
	e.streams = a

static func set_loop(s: AudioStream, frames: int) -> void:
	if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = LOOP_LEAD; w.loop_end = LOOP_LEAD + frames

static func has(id: StringName) -> bool: return entries.has(id) and not (entries[id] as Entry).paths.is_empty()
