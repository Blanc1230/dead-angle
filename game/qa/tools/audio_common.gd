extends Node
## Shared helpers of the audio tests: capture a bus, write raw frames for source/audio/analyse.py, level and band measures.
const RATE := 44100.0
var fails := 0
func out_dir() -> String:
	var d := QA.arg("out", "user://audio_test"); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d)); return d
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("PASS " if ok else "FAIL ", what)
func finish(tag: String) -> void:
	print("AUDIO_RESULT ", tag, " fails=", fails)
	if fails: set_meta(&"exit_code", 1)
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
## Taps the bus after all of its effects.
func tap(bus: StringName, seconds: float) -> AudioEffectCapture:
	var e := AudioEffectCapture.new(); e.buffer_length = seconds; AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), e); return e
func untap(bus: StringName, e: AudioEffectCapture) -> PackedVector2Array:
	var b := e.get_buffer(e.get_frames_available()); var i := AudioServer.get_bus_index(bus)
	for k in AudioServer.get_bus_effect_count(i): if AudioServer.get_bus_effect(i, k) == e: AudioServer.remove_bus_effect(i, k); break
	return b
func record(bus: StringName, seconds: float) -> PackedVector2Array: var e := tap(bus, seconds + 1.0); await wait(seconds); return untap(bus, e)
func save(name: String, b: PackedVector2Array) -> void:
	var f := FileAccess.open(out_dir().path_join(name + ".f32"), FileAccess.WRITE); f.store_buffer(b.to_byte_array()); f.close()
func rms_db(b: PackedVector2Array) -> float:
	var s := 0.0
	for v in b: s += v.length_squared()
	return 10.0 * log(s / maxf(b.size() * 2.0, 1.0) + 1e-14) / log(10.0)
func side_db(b: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for v in b: s += v * v
	s /= maxf(b.size(), 1.0); return Vector2(10.0 * log(s.x + 1e-14), 10.0 * log(s.y + 1e-14)) / log(10.0)
func peak_db(b: PackedVector2Array) -> float:
	var m := 0.0
	for v in b: m = maxf(m, maxf(absf(v.x), absf(v.y)))
	return linear_to_db(m + 1e-9)
func load_map(id: StringName) -> MapRoot:
	var m: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m)
	for i in 40: await get_tree().physics_frame
	return m
func camera(at: Vector3, yaw := 0.0) -> Camera3D:
	var c := get_viewport().get_camera_3d()
	if c == null: c = Camera3D.new(); add_child(c); c.make_current()
	c.global_position = at; c.rotation.y = yaw; return c
func ready_bank() -> void:
	while not AudioDirector.is_loaded(): await get_tree().process_frame
