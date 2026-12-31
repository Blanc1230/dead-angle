class_name AudioMixer
extends Node
## Buses, user volumes, dynamics, ducking, headphones and hearing damage. The layout is built here, saved to
## audio/bus_layout.tres by qa/tools/audio_layout.gd, and only repaired at run time if that file is missing.
const BUSES: Array[StringName] = [&"Master", &"World", &"Ambience", &"Footsteps", &"Characters", &"Foley", &"Weapons", &"UI", &"Music"]
## bus -> [room size, damping, spread, pre-delay ms, high pass, level dB]
const REVERBS := {
	&"RvSmall": [0.0, 0.85, 0.7, 6.0, 0.18, -2.0], &"RvSoft": [0.0, 1.0, 0.5, 5.0, 0.25, -3.0], &"RvMedium": [0.12, 0.7, 0.9, 12.0, 0.14, -1.0], &"RvLarge": [0.66, 0.5, 1.0, 26.0, 0.10, 0.0], &"RvCorridor": [0.5, 0.45, 0.45, 14.0, 0.14, 0.0],
	&"RvTile": [0.3, 0.12, 0.8, 8.0, 0.20, 0.0], &"RvStairwell": [0.82, 0.3, 0.9, 20.0, 0.10, 0.0], &"RvGarage": [0.76, 0.6, 1.0, 22.0, 0.08, -3.0], &"RvOutdoor": [0.35, 0.9, 1.0, 60.0, 0.22, -5.0],
}
const KEYS := {&"audio/master": &"Master", &"audio/ambience": &"Ambience", &"audio/weapons": &"Weapons", &"audio/footsteps": &"Footsteps", &"audio/characters": &"Characters", &"audio/foley": &"Foley", &"audio/ui": &"UI", &"audio/music": &"Music"}
## mode -> [threshold dB, real ratio, make-up dB, release ms, limiter ceiling dB, enabled]
const DYNAMICS := {"full": [0.0, 1.0, 0.0, 200.0, -0.5, false], "medium": [-27.0, 1.8, 7.0, 240.0, -1.0, true], "night": [-40.0, 4.0, 17.0, 420.0, -7.0, true]}
## This build multiplies the overshoot by 2.08 before applying the ratio (measured), so 4:1 would turn loud into quiet.
static func engine_ratio(real: float) -> float: return 1.0 / (1.0 - (1.0 - 1.0 / real) / 2.081)
const OPEN_HZ := 20000.0
var headphones := false
var sends: ReverbSends:               ## rooms must follow the volume of the bus that feeds them
	set(s): sends = s; for k: StringName in KEYS: apply(k)
var deaf := 0.0                       ## 0 normal hearing .. 1 stunned
var _deaf_hold := 0.0
var _deaf_rate := 0.5
var _idx := {}
var _low: AudioEffectLowPassFilter
var _wide: AudioEffectStereoEnhance
var open := 0.0                       ## seconds for which a pause leaves the world as loud and clear as in play; the volume page renews it
var _paused := 0.0
var _duck := 0.0
var _ring: AudioStreamPlayer

static func construct() -> void:
	while AudioServer.bus_count > 1: AudioServer.remove_bus(1)
	while AudioServer.get_bus_effect_count(0) > 0: AudioServer.remove_bus_effect(0, 0)
	for b: StringName in BUSES.slice(1): _bus(b, &"Master" if b in [&"World", &"UI", &"Music"] else &"World")
	for b: StringName in REVERBS:
		var i := _bus(b, &"World"); var d: Array = REVERBS[b]; var e := AudioEffectReverb.new(); AudioServer.set_bus_volume_db(i, d[5])
		e.room_size = d[0]; e.damping = d[1]; e.spread = d[2]; e.predelay_msec = d[3]; e.predelay_feedback = 0.0; e.hipass = d[4]; e.dry = 0.0; e.wet = 1.0; AudioServer.add_bus_effect(i, e)
	var c := AudioEffectCompressor.new(); c.attack_us = 1500.0; AudioServer.add_bus_effect(0, c); var l := AudioEffectHardLimiter.new(); l.release = 0.08; AudioServer.add_bus_effect(0, l)
	var w := AudioServer.get_bus_index(&"World"); var low := AudioEffectLowPassFilter.new(); low.cutoff_hz = OPEN_HZ; low.db = AudioEffectFilter.FILTER_12DB; low.resonance = 0.35; AudioServer.add_bus_effect(w, low); AudioServer.set_bus_effect_enabled(w, 0, false)
	var s := AudioEffectStereoEnhance.new(); s.pan_pullout = 1.0; AudioServer.add_bus_effect(w, s); AudioServer.set_bus_effect_enabled(w, 1, false)
	# loud shots push the beds down for a moment, so the silence after a shot reads as silence
	var d2 := AudioEffectCompressor.new(); d2.sidechain = &"Weapons"; d2.threshold = -26.0; d2.ratio = engine_ratio(3.0); d2.attack_us = 2000.0; d2.release_ms = 900.0; AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Ambience"), d2)

static func _bus(nm: StringName, send: StringName) -> int:
	var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, nm); AudioServer.set_bus_send(i, send); return i

func _ready() -> void:
	name = "Mixer"; process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(&"RvOutdoor") < 0: construct()
	for i in AudioServer.bus_count: _idx[AudioServer.get_bus_name(i)] = i
	_low = AudioServer.get_bus_effect(_idx[&"World"], 0); _wide = AudioServer.get_bus_effect(_idx[&"World"], 1)
	_ring = AudioStreamPlayer.new(); _ring.bus = &"Master"; add_child(_ring)
	for k: StringName in Settings.DEFS: if String(k).begins_with("audio/"): apply(k)
	Settings.changed.connect(func(k: StringName, _v: Variant) -> void: if String(k).begins_with("audio/"): apply(k))

static func slider_db(v: float) -> float: return -80.0 if v <= 0.001 else 40.0 * log(v) / log(10.0)     ## squared taper

func apply(key: StringName) -> void:
	if not Settings.DEFS.has(key): return
	var v: Variant = Settings.get_value(key)
	if KEYS.has(key):
		var i: int = _idx[KEYS[key]]; AudioServer.set_bus_volume_db(i, slider_db(v)); AudioServer.set_bus_mute(i, float(v) <= 0.001)
		if sends and key != &"audio/master": sends.set_bus_gain(KEYS[key], 0.0 if float(v) <= 0.001 else db_to_linear(slider_db(v)))
	elif key == &"audio/dynamic_range":
		var d: Array = DYNAMICS[v]; var c: AudioEffectCompressor = AudioServer.get_bus_effect(0, 0); c.threshold = d[0]; c.ratio = engine_ratio(d[1]); c.gain = d[2]; c.release_ms = d[3]; (AudioServer.get_bus_effect(0, 1) as AudioEffectHardLimiter).ceiling_db = d[4]; AudioServer.set_bus_effect_enabled(0, 0, d[5])
	elif key == &"audio/headphones":
		headphones = v; _wide.pan_pullout = 0.8; AudioServer.set_bus_effect_enabled(_idx[&"World"], 1, headphones)

## Temporary hearing loss after a flash device or a shot in a small room. seconds: until hearing is back.
func deafen(seconds: float) -> void:
	var soft := 0.5 if Settings.get_value(&"access/reduced_flash") else 1.0; var a := clampf(seconds / 4.0, 0.15, 1.0) * soft
	if a >= deaf: deaf = a; _deaf_hold = seconds * 0.25; _deaf_rate = a / maxf(seconds * 0.75, 0.2)

## Repeated loud reports add up: one rifle shot in a small room is hardly noticeable, a magazine is.
func strain(amount: float) -> void:
	if Settings.get_value(&"access/reduced_flash"): amount *= 0.4
	if deaf < 0.62: deaf = minf(deaf + amount, 0.62); _deaf_hold = maxf(_deaf_hold, 0.12); _deaf_rate = 0.28

func set_paused(on: bool) -> void: _paused = 1.0 if on else 0.0
func recover() -> void: deaf = 0.0; _deaf_hold = 0.0

func _process(delta: float) -> void:
	if _deaf_hold > 0.0: _deaf_hold -= delta
	elif deaf > 0.0: deaf = maxf(0.0, deaf - _deaf_rate * delta)
	open = maxf(open - delta, 0.0)
	var w: int = _idx[&"World"]; _duck = move_toward(_duck, 0.0 if open > 0.0 else _paused, delta * 3.0); var k := maxf(ease(deaf, 0.75), _duck * 0.72); var on := k > 0.01
	if on != AudioServer.is_bus_effect_enabled(w, 0): AudioServer.set_bus_effect_enabled(w, 0, on)
	if on: _low.cutoff_hz = OPEN_HZ * pow(620.0 / OPEN_HZ, k)
	AudioServer.set_bus_volume_db(w, -11.0 * deaf - 9.0 * _duck)
	if deaf > 0.05 and _duck < 0.5:
		if not _ring.playing:
			var e := SoundBank.find(&"tinnitus")
			if e: _ring.stream = e.streams[0]; _ring.volume_db = -70.0; _ring.play()
		var e2: SoundBank.Entry = SoundBank.entries.get(&"tinnitus"); var soft := -10.0 if Settings.get_value(&"access/reduced_flash") else 0.0
		_ring.volume_db = move_toward(_ring.volume_db, (e2.volume if e2 else 0.0) + lerpf(-26.0, 0.0, deaf) + soft + slider_db(Settings.get_value(&"audio/characters")), delta * 60.0)
	elif _ring.playing:
		_ring.volume_db -= delta * 40.0
		if _ring.volume_db < -68.0: _ring.stop()

func bus(nm: StringName) -> int: return _idx.get(nm, 0)
