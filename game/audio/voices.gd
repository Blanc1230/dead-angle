class_name VoicePool
extends Node3D
## All sounding things: 28 positional voices, 12 flat ones. With the beds, music and interface the director never
## exceeds 48. Nothing is created while playing; a full pool steals from the least important voice or refuses.
const N3 := 28
const N2 := 12
const SILENT := -68.0                 ## LUFS below which starting a sound is pointless
const SOLVES_PER_TICK := 4
class Voice:
	var p3: AudioStreamPlayer3D
	var p2: AudioStreamPlayer
	var e: SoundBank.Entry
	var gen := 1
	var on := false
	var db := 0.0                      ## caller's volume
	var pitch := 1.0
	var at := Vector3.ZERO
	var follow: Node3D
	var offset := Vector3.ZERO
	var own := false                   ## carried by the listener: no acoustics, but the room answers
	var fixed := false                 ## the caller decided how it sounds (sky, far city)
	var born := 0.0
	var until := 0.0
	var next_solve := 0.0
	var fade := 0.0                    ## dB per second while ending
	var fade_db := 0.0
	var sol := Acoustics.Solution.new()
	var pos := Vector3.ZERO
	var gain := 0.0
	var hf := 0.0
	var cut := 5000.0
	var slot := -1
	var key: StringName
	func level() -> float: return e.level + db + gain + fade_db
var voices: Array[Voice] = []
var acoustics: Acoustics
var sends: ReverbSends
var mixer: AudioMixer
var clock := 0.0
var peak := 0
var stolen := 0
var refused := 0
var _flat: Array[Voice] = []
var _turn := 0

func _init(a: Acoustics, m: AudioMixer) -> void:
	name = "Voices"; acoustics = a; mixer = m; process_mode = Node.PROCESS_MODE_PAUSABLE; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sends = ReverbSends.new(); add_child(sends); mixer.sends = sends
	for i in N3:
		var v := Voice.new(); v.p3 = AudioStreamPlayer3D.new(); v.p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; v.p3.top_level = true; add_child(v.p3); voices.append(v)
	for i in N2: var v := Voice.new(); v.p2 = AudioStreamPlayer.new(); add_child(v.p2); _flat.append(v)

func active() -> int:
	var n := 0
	for v in voices: n += int(v.on)
	for v in _flat: n += int(v.on)
	return n

# ---------------------------------------------------------------- start and stop
func play(e: SoundBank.Entry, at: Vector3, db := 0.0, pitch := 1.0, follow: Node3D = null, offset := Vector3.ZERO, own := false) -> int:
	if e == null or e.streams.is_empty(): return 0
	var reach := e.reach; var d := at.distance_to(acoustics.ear)
	if not own:
		if e.far > 0.0 and d > e.far or e.level + db - 20.0 * _log10(maxf(d / reach, 1.0)) < SILENT: return 0
	var i := _claim(voices, e, e.level + db - 20.0 * _log10(maxf(d / reach, 1.0)))
	if i < 0: refused += 1; return 0
	var v := voices[i]; _begin(v, e, db, pitch); v.at = at; v.follow = follow; v.offset = offset; v.own = own; v.fixed = false
	if own: v.sol.pos = at; v.sol.gain = 0.0; v.sol.hf = 0.0; v.sol.cutoff = 5000.0; v.sol.clear = true; v.sol.room = acoustics.room; v.sol.way = d
	else: acoustics.solve(at, clock, v.sol)
	return _start(v, i)

## A sound with a direction but no place in the building, such as thunder: gain, loss of highs and corner are given.
## With `from` it comes out of that room and may ring there.
func play_sky(e: SoundBank.Entry, dir: Vector3, db: float, pitch: float, gain: float, hf: float, cutoff: float, from: RoomVolume = null) -> int:
	if e == null or e.streams.is_empty(): return 0
	var i := _claim(voices, e, e.level + db + gain)
	if i < 0: refused += 1; return 0
	var v := voices[i]; _begin(v, e, db, pitch); v.follow = null; v.offset = dir.normalized() * e.reach * 0.95; v.at = acoustics.ear + v.offset; v.own = false; v.fixed = true
	v.sol.pos = v.at; v.sol.gain = gain; v.sol.hf = hf; v.sol.cutoff = cutoff; v.sol.clear = from == null; v.sol.room = from if from else acoustics.room; v.sol.way = e.reach; return _start(v, i)

func _start(v: Voice, i: int) -> int:
	var e := v.e; var reach := e.reach
	if not v.own and e.level + v.db + v.sol.gain - 20.0 * _log10(maxf(v.sol.way / reach, 1.0)) < SILENT and not e.loop: v.on = false; e.active -= 1; return 0
	v.pos = v.sol.pos; v.gain = v.sol.gain; v.hf = v.sol.hf; v.cut = v.sol.cutoff; v.next_solve = clock + randf_range(0.10, 0.16); _route(v)
	v.p3.stream = e.pick(); v.p3.pitch_scale = v.pitch; v.p3.unit_size = reach; _apply(v); v.until = clock + (INF if e.loop else v.p3.stream.get_length() / v.pitch + 0.12); v.p3.play()
	peak = maxi(peak, active()); return i | v.gen << 8

## Without position: the player's own shots, their tails and other sounds inside the listener's head.
func play_flat(e: SoundBank.Entry, db := 0.0, pitch := 1.0, delay := 0.0) -> int:
	if e == null or e.streams.is_empty(): return 0
	var i := _claim(_flat, e, e.level + db)
	if i < 0: refused += 1; return 0
	var v := _flat[i]; _begin(v, e, db, pitch); v.p2.stream = e.pick(); v.p2.bus = e.bus; v.p2.pitch_scale = v.pitch; v.p2.volume_db = e.volume + db; v.until = clock + (INF if e.loop else v.p2.stream.get_length() / v.pitch + 0.08 + delay); v.p2.play()
	peak = maxi(peak, active()); return (i + N3) | v.gen << 8

func _begin(v: Voice, e: SoundBank.Entry, db: float, pitch: float) -> void:
	v.gen = (v.gen + 1) & 0x7fffff; v.on = true; v.e = e; v.db = db; v.pitch = maxf(0.05, pitch * e.pitch * (1.0 + randf_range(-e.jitter, e.jitter))); v.born = clock; v.fade = 0.0; v.fade_db = 0.0; e.active += 1

func _claim(pool: Array[Voice], e: SoundBank.Entry, level: float) -> int:
	var free := -1; var oldest := -1; var weak := -1; var weak_score := INF
	for i in pool.size():
		var v := pool[i]
		if not v.on: 
			if free < 0: free = i
			continue
		if v.e == e and (oldest < 0 or v.born < pool[oldest].born): oldest = i
		var s := v.e.priority + clampf(v.level() + 60.0, 0.0, 60.0) * 0.35 - (clock - v.born) * 6.0 - (30.0 if v.fade < 0.0 else 0.0)
		if v.e.loop: s += 40.0
		if s < weak_score: weak_score = s; weak = i
	if e.active >= e.polyphony and oldest >= 0: _end(pool[oldest]); stolen += 1; return oldest
	if free >= 0: return free
	if weak >= 0 and weak_score < e.priority + clampf(level + 60.0, 0.0, 60.0) * 0.35: _end(pool[weak]); stolen += 1; return weak
	return -1

func _voice(h: int) -> Voice:
	if h == 0: return null
	var i := h & 0xff; var v: Voice = voices[i] if i < N3 else _flat[i - N3]; return v if v.on and v.gen == h >> 8 else null
func is_playing(h: int) -> bool: return _voice(h) != null
func stop(h: int, seconds := 0.05) -> void:
	var v := _voice(h)
	if v: v.fade = -60.0 / maxf(seconds, 0.01)
## Everything that comes from this node ends with it: the word, the breath and the work of the hands of somebody who dies.
func hush(from: Node3D, seconds := 0.05) -> void:
	for v in voices: if v.on and v.follow == from: v.fade = -60.0 / maxf(seconds, 0.01)
func set_db(h: int, db: float) -> void:
	var v := _voice(h)
	if v: v.db = db
func move(h: int, at: Vector3) -> void:
	var v := _voice(h)
	if v: v.at = at

func _end(v: Voice) -> void:
	if not v.on: return
	v.on = false; v.e.active -= 1; v.follow = null
	if v.p3: v.p3.stop(); sends.release(v.slot); v.slot = -1; v.key = &""
	else: v.p2.stop()

func stop_all() -> void:
	for v in voices: _end(v)
	for v in _flat: _end(v)

# ---------------------------------------------------------------- every frame
func _process(delta: float) -> void:
	clock += delta
	for v in _flat:
		if not v.on: continue
		if v.fade < 0.0: v.fade_db += v.fade * delta; v.p2.volume_db = v.e.volume + v.db + v.fade_db
		elif v.e.loop: v.p2.volume_db = v.e.volume + v.db
		if clock > v.until or v.fade_db < -60.0: _end(v)
	var solves := 0; var k := 1.0 - exp(-delta * 9.0)
	for n in N3:
		var v := voices[(n + _turn) % N3]
		if not v.on: continue
		if clock > v.until or v.fade_db < -60.0: _end(v); continue
		if v.fade < 0.0: v.fade_db += v.fade * delta
		if v.follow != null:
			if is_instance_valid(v.follow) and v.follow.is_inside_tree(): v.at = v.follow.global_position + v.offset
			else: v.follow = null
		if v.own: v.at = acoustics.ear + acoustics.forward * v.offset.z + Vector3(0, v.offset.y, 0); v.sol.pos = v.at; v.pos = v.at
		elif v.fixed: v.at = acoustics.ear + v.offset; v.sol.pos = v.at
		elif clock >= v.next_solve and solves < SOLVES_PER_TICK:
			solves += 1; acoustics.solve(v.at, clock, v.sol); v.next_solve = clock + (0.12 if v.e.priority > 60 else 0.2); _route(v)
		v.pos = v.pos.lerp(v.sol.pos, k); v.gain = lerpf(v.gain, v.sol.gain, k); v.hf = lerpf(v.hf, v.sol.hf, k); v.cut = lerpf(v.cut, v.sol.cutoff, k); _apply(v)
	_turn = (_turn + 7) % N3

static func _log10(x: float) -> float: return log(x) / 2.302585093

## Chooses the reverberant room: the source's own, or the listener's when that one rings longer and sound leaks across.
func _route(v: Voice) -> void:
	var p := ReverbSends.of_room(v.sol.room)
	if v.sol.room == null and not v.own: p = ReverbSends.of_room(acoustics.room)
	if not v.sol.clear and acoustics.room != null and v.sol.room != acoustics.room:
		var q := ReverbSends.of_room(acoustics.room)
		if ReverbSends.decay(q) > ReverbSends.decay(p): p = q
	var bus := v.e.bus; var key := &"dry" if v.e.wet <= -60.0 else p
	if key == v.key and v.slot >= 0 or key == &"dry" and v.key == key and v.p3.bus == bus: return
	sends.release(v.slot); v.key = key; v.slot = sends.acquire(bus, p, v.e.wet) if key != &"dry" else -1; v.p3.bus = bus; v.p3.area_mask = ReverbSends.mask(v.slot)

## The engine's distance filter is a shelf of twice attenuation_filter_db times (1 - gain), measured on this build.
func _apply(v: Voice) -> void:
	var d := maxf(v.pos.distance_to(acoustics.ear), 0.05); var vol := v.e.volume + v.db + v.gain + v.fade_db; var hf := v.hf
	if mixer.headphones and not v.own and d > 0.4:                                      # the outer ear shades what is behind
		var c := (v.pos - acoustics.ear).dot(acoustics.forward) / d; hf += -9.0 * smoothstep(0.15, -0.85, c); vol += -1.5 * smoothstep(0.0, -1.0, c)
	if v.e.far > 0.0: vol -= 18.0 * smoothstep(v.e.far * 0.65, v.e.far, d)
	var law := maxf(d / v.e.reach, 1.0); var got := minf(vol, vol - 20.0 * _log10(law)); var m := minf(db_to_linear(got), 1.0)
	var p := v.p3; p.global_position = v.pos; p.volume_db = vol; p.attenuation_filter_cutoff_hz = clampf(v.cut, 200.0, 16000.0); p.attenuation_filter_db = clampf(hf * 0.5 / maxf(1.0 - m, 0.12), -60.0, 0.0)
	# max_db caps the near field and feeds the even part of the reverb, which falls more slowly with distance than the direct sound
	p.max_db = minf(vol - (0.25 if v.sol.clear else 0.8) * 20.0 * _log10(law), 6.0)
