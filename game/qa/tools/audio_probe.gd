extends Node
## Engine facts the audio design relies on, measured on this build. Run: tools/gd tool res://qa/tools/audio_probe.gd
var cam: Camera3D
func rec(bus: int, seconds: float) -> PackedVector2Array:
	var e := AudioEffectCapture.new(); e.buffer_length = seconds + 1.0; AudioServer.add_bus_effect(bus, e)
	await get_tree().create_timer(seconds).timeout
	var out := e.get_buffer(e.get_frames_available()); AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1); return out
func rms(b: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for v in b: s += v * v
	s /= maxf(b.size(), 1.0); return Vector2(snappedf(linear_to_db(sqrt(s.x) + 1e-9), 0.1), snappedf(linear_to_db(sqrt(s.y) + 1e-9), 0.1))
func tone(hz: float, amp := 8000.0) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 48000; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = 48000
	var d := PackedByteArray(); d.resize(96000)
	for i in 48000: d.encode_s16(i * 2, int(sin(TAU * hz * i / 48000.0) * amp))
	w.data = d; return w
func click() -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100; var d := PackedByteArray(); d.resize(882)
	for i in 441: d.encode_s16(i * 2, int(randf_range(-1, 1) * 30000.0 * exp(-i / 80.0)))
	w.data = d; return w
func bus(nm: String) -> int: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, nm); return AudioServer.bus_count - 1
func run() -> void:
	cam = Camera3D.new(); add_child(cam); cam.make_current()
	var dry := bus("Dry"); var rv := bus("Wet")
	var a := Area3D.new(); a.monitoring = false; a.monitorable = false; a.collision_mask = 0; a.collision_layer = 1 << 20
	var s := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3.ONE * 4000.0; s.shape = b; a.add_child(s); add_child(a)
	a.audio_bus_override = true; a.audio_bus_name = &"Dry"; a.reverb_bus_enabled = true; a.reverb_bus_name = &"Wet"; a.reverb_bus_amount = 0.4; a.reverb_bus_uniformity = 0.8
	await get_tree().physics_frame
	var p := AudioStreamPlayer3D.new(); p.stream = tone(3000.0); p.unit_size = 3.0; p.attenuation_filter_db = 0.0; p.area_mask = 1 << 20; add_child(p)
	for cfg: Array in [[2.0, 0.0, 0.0], [8.0, 0.0, 0.0], [24.0, 0.0, 0.0], [8.0, -10.0, -10.0], [8.0, -10.0, 0.0]]:
		p.position = Vector3(0, 0, -cfg[0]); p.volume_db = cfg[1]; p.max_db = cfg[2]; p.play(); await get_tree().create_timer(0.15).timeout
		print("d,vol,max ", cfg, " dry ", rms(await rec(dry, 0.2)), " wet ", rms(await rec(rv, 0.2))); p.stop()
	# shelf calibration
	p.area_mask = 0; p.bus = &"Dry"; p.max_db = 0.0; p.volume_db = 0.0; p.position = Vector3(0, 0, -30)
	for cut: float in [500.0, 1500.0, 4000.0]:
		var line := "shelf cutoff %d:" % cut
		for hz: float in [100.0, 400.0, 1000.0, 2500.0, 6000.0, 12000.0]:
			p.stream = tone(hz); p.attenuation_filter_cutoff_hz = cut; var v: Array = []
			for f: float in [0.0, -10.0, -30.0]:
				p.attenuation_filter_db = f; p.play(); await get_tree().create_timer(0.08).timeout; v.append(rms(await rec(dry, 0.1)).x); p.stop()
			line += "  %dHz %.1f/%.1f" % [hz, v[1] - v[0], v[2] - v[0]]
		print(line)
	# pan law
	p.attenuation_filter_db = 0.0; p.stream = tone(1000.0)
	for deg: float in [0, 30, 60, 90, 135, 180]:
		p.position = Vector3(sin(deg_to_rad(deg)), 0, -cos(deg_to_rad(deg))) * 3.0; var line := "pan %d deg" % deg
		for ps: float in [0.5, 1.0, 1.5]: p.panning_strength = ps; p.play(); await get_tree().create_timer(0.08).timeout; line += "  s%.1f %s" % [ps, rms(await rec(dry, 0.1))]; p.stop()
		print(line)
	# reverb decay: time for the tail to fall 30 dB, doubled
	var pl := AudioStreamPlayer.new(); pl.stream = click(); pl.bus = &"Wet"; add_child(pl); var e := AudioEffectReverb.new(); e.dry = 0.0; e.wet = 1.0; e.predelay_msec = 5.0; e.predelay_feedback = 0.0; AudioServer.add_bus_effect(rv, e)
	for c: Array in [[0.0, 1.0], [0.0, 0.5], [0.2, 0.8], [0.4, 0.6], [0.6, 0.5], [0.8, 0.4], [0.9, 0.2]]:
		e.room_size = c[0]; e.damping = c[1]; pl.play(); var buf := await rec(rv, 1.6); var n := 441; var env: Array[float] = []
		for i in range(0, buf.size() - n, n):
			var q := 0.0
			for k in n: q += buf[i + k].length_squared()
			env.append(linear_to_db(sqrt(q / n) + 1e-9))
		var pk: float = env.max(); var at := env.find(pk); var t30 := -1.0
		for i in range(at, env.size()): if env[i] < pk - 30.0: t30 = (i - at) * 0.01; break
		print("reverb room %.1f damp %.1f  peak %.1f dB  RT60~%.2f s" % [c[0], c[1], pk, t30 * 2.0]); await get_tree().create_timer(0.3).timeout
