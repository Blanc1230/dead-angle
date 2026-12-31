extends "res://qa/tools/audio_common.gd"
## Which way of looping is seamless on this build? A tone that fits the loop exactly must stay smooth across the seam.
func seam(s: AudioStream, len_s: float) -> String:
	var p := s.instantiate_playback(); p.start(len_s - 0.5); var b := p.mix_audio(1.0, 44100); var worst := 0.0; var usual := 0.0; var at := 0
	for i in range(200, b.size() - 200):
		var j := absf(b[i + 1].x - 2.0 * b[i].x + b[i - 1].x)
		if absi(i - 22050) < 120:
			if j > worst: worst = j; at = i - 22050
		else: usual = maxf(usual, j)
	return "jump %.5f usual %.5f at %d" % [worst, usual, at]
func run() -> void:
	var path := out_dir().path_join("tone.wav")
	for rate: int in [48000, 24000]:
		for guard: int in [8, 64, 5120]:
			var n := rate * 2; var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = rate; var d := PackedByteArray(); d.resize((n + guard) * 2)
			for i in n + guard: d.encode_s16(i * 2, int(sin(TAU * 110.0 * i / rate) * 12000.0))
			w.data = d; w.save_to_wav(path)
			for mode: int in [0, 2]:
				for end: int in [-1, 0, 1]:
					var s := AudioStreamWAV.load_from_file(path, {"compress/mode": mode}); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = n + end; print("rate %d guard %d %s loop_end n%+d: %s" % [rate, guard, ["pcm", "", "qoa"][mode], end, seam(s, (n + end) / float(rate))])
				for begin: int in [1, 4]:
					var s := AudioStreamWAV.load_from_file(path, {"compress/mode": mode}); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = begin; s.loop_end = n + begin; print("rate %d guard %d %s loop %d..n+%d: %s" % [rate, guard, ["pcm", "", "qoa"][mode], begin, begin, seam(s, (n + begin) / float(rate))])
	# what the bank does: one QOA frame of lead-in, the loop, eight samples of guard
	for rate: int in [24000, 12000]:
		var n := rate * 2; var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = rate; var d := PackedByteArray(); d.resize((n + 5128) * 2)
		for i in n + 5128: d.encode_s16(i * 2, int(sin(TAU * 110.0 * (i - 5120) / rate) * 12000.0))
		w.data = d; w.save_to_wav(path); var s := AudioStreamWAV.load_from_file(path, {"compress/mode": 2}); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 5120; s.loop_end = 5120 + n; print("rate %d qoa with lead-in: %s" % [rate, seam(s, (n + 5120) / float(rate))])
	finish("loop")
