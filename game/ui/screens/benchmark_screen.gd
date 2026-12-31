extends UiScreen
## Measures the four presets in a real level on this machine and proposes the best one that keeps
## 60 frames per second with a margin for combat.
const Warmup := preload("res://mission/warmup.gd")
const PRESETS: Array[String] = ["low", "medium", "high", "ultra"]
const SETTLE := 0.9
const ARRIVE := 3.0                  ## the same for the first preset: the building renews its reflection probes in the frames after it appears
const MEASURE := 2.6
const MARGIN := 1.45                 ## from the median at the camera marks of LEVEL 38 to the slowest hundredth of a fight there with 12 opponents (M5)
const TARGET_MS := 16.67
const LEAD := 4
const LOADING := 0.2                 ## share of loading in the time before the measurement
var _table := UiFacts.new()
var _status: Label
var _bar := Control.new()
var _done := 0.0
var _buttons: VBoxContainer
var _running := false
var _map: Node3D
var _hidden: Array[Node3D] = []
var _probes: Array = []              ## [probe, parent] of the menu stage: the engine has 64 places for all buildings in memory and stops the program beyond that
var _cam: Camera3D
var _eye: Camera3D                    ## of the menu stage
var _marks: Array[Marker3D] = []
var _prep := {on = false}             ## shared with _fetch and _prepare, which outlive this sheet by a frame when the player leaves
var _t := 0.0
var _step := 0                       ## below zero: frames until loading, then the index of the preset
var _measuring := false
var _calm := 0                       ## frames of this preset that were far too long, see _process
var _results := {}
var _best := ""

func build() -> void:
	spread(5, "06.1", &"BENCH_OPEN"); var v := vbox(); v.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(v)
	v.add_child(label(&"BENCH_TITLE", &"Heading", true)); v.add_child(gap(16)); v.add_child(label(&"BENCH_BODY", &"Quiet", true)); v.add_child(gap(32)); _table.split = 0.34; v.add_child(_table); v.add_child(gap(24))
	_status = label("", &"Body", true); v.add_child(_status); v.add_child(gap(16)); _bar.custom_minimum_size.y = 6; _bar.draw.connect(func() -> void: _bar.draw_rect(Rect2(0, 3, _bar.size.x, UiStyle.hair), UiStyle.line_strong); _bar.draw_rect(Rect2(0, 2, _bar.size.x * _done, 3), UiStyle.ink)); v.add_child(_bar)
	var s := gap(8); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s); _buttons = vbox(); v.add_child(_buttons); footer([back_hint()]); _results = state.get_or_add("results", {}); _best = state.get("best", ""); _show()
	if _best == "": _run()
	else: _finished()

func _show() -> void:
	var rows := []
	for p in PRESETS:
		var r: Dictionary = _results.get(p, {}); rows.append([tr(StringName("OPT_" + p.to_upper())), "—" if r.is_empty() else tr(&"BENCH_ROW").format({fps = "%3d" % roundi(r.avg_fps), low = "%3d" % roundi(r.low1_fps), ms = "%4.1f" % r.median_ms})])
	_table.rows = rows

func _run() -> void:
	if Game.map != null: _status.text = tr(&"BENCH_IN_MISSION"); return
	_running = true; _step = -LEAD; _t = 0.0; _status.text = tr(&"BENCH_LOADING")

## Loads the level on a worker thread, as a mission does: after an installation this takes 20 seconds.
func _load_level() -> void:
	var path := ""
	for id: StringName in [&"level38", &"ward17", &"residence", &"training"]:      # the most demanding building first, so the answer holds for all
		if path == "" and ui.can_deploy(id): path = (Game.maps[id] as MapInfo).scene_path
	_prep = {on = true, loaded = false, packed = null, ready = false, share = 0.0}; _t = 0.0; _fetch(path, _prep)

## Static like _prepare, so that the result is collected even when the player has left meanwhile.
static func _fetch(path: String, prep: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree; var progress := []
	if path != "" and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
		while ResourceLoader.load_threaded_get_status(path, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: prep.share = float(progress[0]) * LOADING; await tree.process_frame
		# a measurement that was left while it loaded and started again: whoever comes first collects the result
		prep.packed = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED else load(path)
	prep.loaded = true
	if not prep.on: prep.packed = null

func _enter_level(packed: PackedScene) -> void:
	if packed == null: _status.text = tr(&"UI_MAP_MISSING"); _running = false; return
	for n in Game.world.get_children(): if n is Node3D and (n as Node3D).visible: _hidden.append(n); (n as Node3D).visible = false; n.process_mode = Node.PROCESS_MODE_DISABLED      # the menu stage would keep lowering the resolution
	for n in _hidden:
		for p: ReflectionProbe in n.find_children("*", "ReflectionProbe", true, false): _probes.append([p, p.get_parent()]); p.get_parent().remove_child(p)
	_eye = get_viewport().get_camera_3d(); _map = packed.instantiate(); _marks = (_map as MapRoot).camera_marks
	Settings.begin_trial(); Settings.set_value(&"graphics/vsync", "off"); Settings.set_value(&"graphics/fps_limit", "0")
	_prep.packed = null; _prepare(_map, Game.world, _prep)

## Every preset needs shader variants of its own. After an installation the driver has none of them, and compiled all at
## once they stop the picture for half a minute; so they are drawn in small portions first, later within a second.
static func _prepare(map: MapRoot, world: Node3D, prep: Dictionary) -> void:
	for i in PRESETS.size():
		Settings.set_value(&"graphics/preset", PRESETS[i]); var w := Warmup.new(); world.add_child(w); w.cover(false)
		w.alive = func() -> bool: return prep.on
		w.report = func(f: float, _key: StringName) -> void: prep.share = LOADING + (1.0 - LOADING) * (i + f) / PRESETS.size()
		var ok := await w.materials(map, true)
		if ok:
			if not map.is_inside_tree(): world.add_child(map)
			ok = await w.reveal(map, map.camera_marks[0].global_transform)
		w.queue_free()
		if not ok: return
	prep.ready = true

func _start_camera() -> void: _cam = Camera3D.new(); _cam.fov = 58.0; _cam.far = 8000.0; _map.add_child(_cam); _cam.make_current()

func _begin_preset() -> void:
	Settings.set_value(&"graphics/preset", PRESETS[_step]); _status.text = tr(&"BENCH_MEASURING").format({preset = tr(StringName("OPT_" + PRESETS[_step].to_upper()))}); _t = 0.0; _measuring = false; _calm = 0

func _process(delta: float) -> void:
	if not _running: return
	if _step < 0:
		_step += 1
		if _step == 0: _load_level()
		return
	if _cam == null:
		_t += delta; _done = _prep.share; _bar.queue_redraw()
		if _t > Warmup.FIRST_AFTER: _status.text = tr(&"BENCH_PREPARING").format({n = int(_done * 100.0)})
		if _map == null and _prep.loaded: _enter_level(_prep.packed)
		elif _map and _prep.ready: _start_camera(); _begin_preset()
		return
	if not DisplayServer.window_can_draw(): _begin_preset(); return      # behind another window nothing is drawn, which would count as very fast
	if not _measuring and delta > 0.25 and _calm < 40: _t = 0.0; _calm += 1      # still compiling
	_t += minf(delta, 0.1); var settle := SETTLE if _step > 0 else ARRIVE; _done = (_step + minf(_t / (settle + MEASURE), 1.0)) / PRESETS.size(); _bar.queue_redraw()
	if not _marks.is_empty():     # the camera visits the marks, so every preset sees the same rooms
		var k := _t * 1.4; _cam.global_transform = _marks[int(k) % _marks.size()].global_transform.rotated_local(Vector3.UP, sin(_t * 1.3) * 0.45)
	if not _measuring and _t >= settle: _measuring = true; Perf.begin()
	elif _t >= settle + MEASURE:
		_results[PRESETS[_step]] = Perf.finish(); var out := Vector2(Settings.output_size()); _results[PRESETS[_step]].size = "%d x %d" % [out.x * get_viewport().scaling_3d_scale, out.y * get_viewport().scaling_3d_scale]; _show(); _step += 1
		if _step < PRESETS.size(): _begin_preset(); return
		_best = "low"
		for p in PRESETS:
			if _results[p].median_ms * MARGIN > TARGET_MS: break      # with another program on the graphics chip a better one may pass after a simpler one has failed
			_best = p
		state.best = _best; _restore(); _finished()

func _restore() -> void:
	_prep.on = false; Settings.end_trial(); _running = false; _cam = null
	if is_instance_valid(_map):          # at once, its probes make room for those of the menu
		if _map.is_inside_tree(): Game.world.remove_child(_map)
		_map.queue_free()
	for e: Array in _probes:
		if is_instance_valid(e[1]): e[1].add_child(e[0])
		elif is_instance_valid(e[0]): e[0].free()
	_probes.clear()
	for n in _hidden: if is_instance_valid(n): n.visible = true; n.process_mode = Node.PROCESS_MODE_INHERIT
	_hidden.clear()
	if is_instance_valid(_eye): _eye.make_current()

func _finished() -> void:
	ui._remember(ui.MEASURED)
	_done = 1.0; _bar.queue_redraw(); var current: String = Settings.get_value(&"graphics/preset"); _status.text = tr(&"BENCH_RESULT").format({preset = tr(StringName("OPT_" + _best.to_upper())), fps = roundi(_results[_best].avg_fps), cap = _cap()})
	var a := UiItem.make(&"BENCH_APPLY", UiItem.Look.ACTION); a.pressed.connect(func() -> void: Settings.set_value(&"graphics/preset", _best); Settings.set_value(&"graphics/fps_limit", _cap()); Settings.save(); ui.back()); _buttons.add_child(a); _buttons.add_child(gap(8))
	var b := UiItem.make(&"BENCH_AGAIN", UiItem.Look.PLAIN, &"Item", 46.0); b.pressed.connect(func() -> void: state.best = ""; state.results = {}; ui.rebuild()); _buttons.add_child(b)
	var c := UiItem.make(&"BENCH_KEEP", UiItem.Look.PLAIN, &"Item", 46.0); c.trailing = tr(StringName("OPT_" + current.to_upper())); c.pressed.connect(func() -> void: ui.back()); _buttons.add_child(c); a.grab_focus()

## A steady rate feels better than a high one that wavers: 120 only when the display and the margin allow it.
func _cap() -> String: return "0" if not Settings.on_mac else "120" if DisplayServer.screen_get_refresh_rate() > 100.0 and _results[_best].median_ms * MARGIN <= 1000.0 / 120.0 else "60"

func leave() -> void:
	if not _running: return
	if _measuring: Perf.finish()
	_restore(); state.best = ""; state.results = {}
func busy() -> bool: return _running
func on_back() -> void: ui.back()
