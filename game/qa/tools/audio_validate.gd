extends "res://qa/tools/audio_common.gd"
## Every bank entry: files present and loadable, bus known, take count, level table. Decoded frames go to --out for analyse.py.
func run() -> void:
	SoundBank.build(); await ready_bank(); var files := 0; var bytes := 0; var seen := {}; var bad: Array[String] = []; var bake := QA.args.has("out"); var manifest := {}
	for id: StringName in SoundBank.entries:
		var e: SoundBank.Entry = SoundBank.entries[id]
		if e.paths.is_empty(): bad.append("%s has no files" % id); continue
		if e.streams.size() != e.paths.size(): bad.append("%s: %d of %d takes load" % [id, e.streams.size(), e.paths.size()])
		if AudioServer.get_bus_index(e.bus) < 0: bad.append("%s: bus %s" % [id, e.bus])
		if e.volume > 12.0: bad.append("%s needs %+.1f dB" % [id, e.volume])
		if not e.loop and e.bus not in [&"Music", &"UI", &"Ambience"] and e.paths.size() < 3 and id != &"tinnitus": bad.append("%s has only %d takes" % [id, e.paths.size()])
		for i in e.streams.size():
			if seen.has(e.paths[i]): continue
			seen[e.paths[i]] = true; files += 1; bytes += FileAccess.get_file_as_bytes(e.paths[i]).size() if FileAccess.file_exists(e.paths[i]) else 0
			if bake:
				var s := e.streams[i]; var pb := s.instantiate_playback(); var n := int(minf(s.get_length(), 30.0) * RATE); pb.start(0.0); var b := pb.mix_audio(1.0, n); var nm := e.paths[i].trim_prefix("res://assets/audio/").replace("/", "__").get_basename(); save(nm, b)
				if e.loop: var ps := s.instantiate_playback(); ps.start(s.get_length() - 1.0); save("seam__" + nm, ps.mix_audio(1.0, int(2.0 * RATE)))
				manifest[nm] = {id = String(id), loop = e.loop, length = s.get_length(), volume = e.volume, level = e.level}
	if bake: var f := FileAccess.open(out_dir().path_join("manifest.json"), FileAccess.WRITE); f.store_string(JSON.stringify(manifest)); f.close()
	for b in bad: print("  ", b)
	check(bad.is_empty(), "bank: %d ids, %d files, %.1f MB on disk, %d problems" % [SoundBank.entries.size(), files, bytes / 1e6, bad.size()])
	for a: StringName in SoundBank.ALIAS: if not SoundBank.has(SoundBank.ALIAS[a]): check(false, "alias %s -> %s" % [a, SoundBank.ALIAS[a]])
	finish("validate")
