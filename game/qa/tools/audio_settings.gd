extends "res://qa/tools/audio_common.gd"
## Every audio option must change something that can be measured at the output. Also ducking, hearing loss and pause.
func noise_entry(bus: StringName, amp := 0.25, hz := 0.0) -> SoundBank.Entry:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = 44100; var d := PackedByteArray(); d.resize(88200); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 44100: d.encode_s16(i * 2, int((r.randf_range(-1, 1) if hz <= 0.0 else sin(TAU * hz * i / 44100.0)) * amp * 32000.0))
	w.data = d; var e := SoundBank.Entry.new(); e.id = &"test"; e.streams = [w]; e.bus = bus; e.reach = 3.0; e.loop = true; e.polyphony = 4; e.priority = 99; e.wet = -80.0; return e
func highs(b: PackedVector2Array) -> float:          # energy above about 5 kHz: second difference of the signal
	var s := 0.0
	for i in range(2, b.size()): s += (b[i] - b[i - 1] * 2.0 + b[i - 2]).length_squared()
	return 10.0 * log(s / b.size() + 1e-14) / log(10.0)
func run() -> void:
	await ready_bank(); camera(Vector3.ZERO); AudioDirector.ambience.data = {}; var v := AudioDirector.voices
	Settings.set_value(&"audio/dynamic_range", "full")
	for key: StringName in AudioMixer.KEYS:
		var p := AudioStreamPlayer.new(); p.stream = noise_entry(&"Master", 0.05).streams[0]; p.bus = AudioMixer.KEYS[key] if key != &"audio/master" else &"UI"; add_child(p); p.play(); var l: Array[float] = []; var was: float = Settings.get_value(key)
		for x: float in [1.0, 0.5, 0.0]: Settings.set_value(key, x); await wait(0.25); l.append(AudioServer.get_bus_peak_volume_left_db(0, 0) if key == &"audio/master" else rms_db(await record(&"Master", 0.25)))
		Settings.set_value(key, was); p.queue_free(); check(l[0] - l[1] > 9.0 and l[1] - l[2] > 30.0, "%s  1.0 -> %.1f dB, 0.5 -> %.1f dB, 0 -> %.1f dB" % [key, l[0], l[1], l[2]])
	# the rooms must follow the sliders as well: a steady sound in a stairwell with its bus at 1 and at 0
	var hall := RoomVolume.new(); hall.reverb = &"stairwell"; hall.size = Vector3.ONE * 50.0; add_child(hall); AudioDirector.set_listener_room(hall)
	for key: StringName in [&"audio/footsteps", &"audio/weapons", &"audio/characters"]:
		var was: float = Settings.get_value(key); var e := noise_entry(AudioMixer.KEYS[key]); e.wet = 0.0; Settings.set_value(key, 1.0); var h := v.play(e, Vector3(0, 0, -3)); await wait(1.2); var a := rms_db(await record(&"RvStairwell", 0.3)); Settings.set_value(key, 0.0); await wait(3.5); var b := rms_db(await record(&"RvStairwell", 0.3)); v.stop(h, 0.02); Settings.set_value(key, was); await wait(0.2)
		check(a > -60.0 and b < a - 50.0, "%s at 0 also silences its reverb: %.0f -> %.0f dB" % [key, a, b])
	AudioDirector.set_listener_room(null)
	# dynamic range: a step-like and a shot-like level, steady tones so that only the compressor differs
	var spread := {}
	for mode: String in ["full", "medium", "night"]:
		Settings.set_value(&"audio/dynamic_range", mode); var got: Array[float] = []
		for amp: float in [0.006, 0.7]:
			var p := AudioStreamPlayer.new(); p.stream = noise_entry(&"Master", amp, 440.0).streams[0]; p.bus = &"Weapons"; add_child(p); p.play(); await wait(0.9); got.append(rms_db(await record(&"Master", 0.3))); p.queue_free(); await wait(0.6)
		spread[mode] = got[1] - got[0]; print("  range %s: quiet %.1f dB, loud %.1f dB, spread %.1f dB" % [mode, got[0], got[1], got[1] - got[0]])
	check(spread["full"] - spread["medium"] > 5.0 and spread["medium"] - spread["night"] > 5.0, "dynamic range: full %.1f, medium %.1f, night %.1f dB between a step and a shot" % [spread["full"], spread["medium"], spread["night"]])
	Settings.set_value(&"audio/dynamic_range", "full")
	# headphones: interaural difference at the side, loss of highs behind
	var res := {}
	for on: bool in [false, true]:
		Settings.set_value(&"audio/headphones", on); var row := []
		for at: Vector3 in [Vector3(3, 0, 0), Vector3(0, 0, -3), Vector3(0, 0, 3)]:
			var h := v.play(noise_entry(&"Foley"), at); await wait(0.4); var b := await record(&"World", 0.25); v.stop(h, 0.02); await wait(0.15); var s := side_db(b); row.append([s.y - s.x, rms_db(b), highs(b)])
		res[on] = row; print("  headphones %s: right-left at 90 deg %.1f dB; front/back level %.1f / %.1f dB; front/back highs %.1f / %.1f dB" % [on, row[0][0], row[1][1], row[2][1], row[1][2], row[2][2]])
	check(absf(res[false][0][0] - res[true][0][0]) > 2.0, "headphones: cross-feed changes the side difference from %.1f to %.1f dB" % [res[false][0][0], res[true][0][0]])
	check((res[true][1][2] - res[true][2][2]) - (res[false][1][2] - res[false][2][2]) > 3.0, "headphones: sounds behind lose %.1f dB of highs, %.1f dB without the option" % [res[true][1][2] - res[true][2][2], res[false][1][2] - res[false][2][2]])
	Settings.set_value(&"audio/headphones", false)
	# ducking of the beds by a loud shot
	var bed := AudioStreamPlayer.new(); bed.stream = noise_entry(&"Master", 0.03).streams[0]; bed.bus = &"Ambience"; add_child(bed); bed.play(); await wait(0.5); var before := rms_db(await record(&"Ambience", 0.2)); AudioDirector.shot(Game.weapons[&"halden6"], Vector3.ZERO, true); await wait(0.03); var during := rms_db(await record(&"Ambience", 0.15)); await wait(2.6); var after := rms_db(await record(&"Ambience", 0.2)); bed.queue_free()
	check(before - during > 3.0 and absf(before - after) < 1.0, "ambience ducks by %.1f dB during a shot and is back at %.1f dB" % [before - during, after - before])
	# hearing loss
	var h2 := v.play(noise_entry(&"Foley"), Vector3(0, 0, -2)); await wait(0.3); var n0 := await record(&"World", 0.2); AudioDirector.deafen(4.0); await wait(0.25); var n1 := await record(&"World", 0.2); var ring := AudioDirector.mixer._ring.playing; await wait(5.0); var n2 := await record(&"World", 0.2); v.stop(h2)
	check(highs(n0) - highs(n1) > 15.0 and absf(highs(n0) - highs(n2)) < 1.5, "deafen(4): highs fall by %.1f dB and return to %.1f dB; tone in the ear %s" % [highs(n0) - highs(n1), highs(n2) - highs(n0), ring])
	Settings.set_value(&"access/reduced_flash", true); AudioDirector.deafen(4.0); check(AudioDirector.mixer.deaf < 0.55, "reduced flash halves the hearing loss: %.2f" % AudioDirector.mixer.deaf); Settings.set_value(&"access/reduced_flash", false); AudioDirector.mixer.recover()
	for i in 24: AudioDirector.shot(Game.weapons[&"halden6"], Vector3.ZERO, true); await wait(0.09)
	print("  a magazine of 24 rifle rounds in a medium room: hearing loss %.2f" % AudioDirector.mixer.deaf); finish("settings")
