extends Node
## Application state machine: owns the world container, loads maps and starts or ends missions.
enum State { BOOT, MENU, LOADING, BRIEFING, PLAYING, PAUSED, RESULTS }
const PLAYER_SCENE := "res://player/player.tscn"
const MENU_SCENE := "res://maps/menu/menu_stage.tscn"
const MENU_MAP := "res://maps/residence/residence.scn"      ## what the menu stage shows
const Warmup := preload("res://mission/warmup.gd")
const SETTLE_TICKS := 600                                   ## physics ticks a building may take until it can be walked; normally 3
var state := State.BOOT
var config: MissionConfig
var map: MapRoot
var player: Node                       ## Player
var mission: Node                      ## MissionDirector
var world: Node3D                      ## parent of everything that belongs to one mission
var last_result: Dictionary = {}
var maps: Dictionary = {}              ## StringName -> MapInfo
var difficulties: Dictionary = {}      ## StringName -> DifficultyData
var weapons: Dictionary = {}           ## StringName -> WeaponData
var _load_ticket := 0
var _kept: PackedScene                 ## the building that was loaded last
var _kept_environment: Environment     ## as it came from the file
var _requested := {}                   ## scenes a thread is loading or has loaded without anybody collecting them
var last_load_seconds := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	maps = _index("res://data/maps"); difficulties = _index("res://data/difficulties"); weapons = _index("res://data/weapons")
	Profile.validate(maps, difficulties, weapons)

func _index(dir: String) -> Dictionary:
	var out := {}
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with(".tres"):
			var r: Resource = load(dir.path_join(f))
			if r: out[r.get("id")] = r
	return out

func sorted_maps() -> Array:
	var a := maps.values().filter(func(m: MapInfo) -> bool: return m.id != &"training"); a.sort_custom(func(x: MapInfo, y: MapInfo) -> bool: return x.order < y.order); return a

func difficulty(id: StringName) -> DifficultyData:
	if id == &"custom":
		var d: DifficultyData = (difficulties.get(StringName(str(Profile.last.get("custom_base"))), difficulties[&"regular"]) as DifficultyData).duplicate()      # what is not among the own numbers comes from the preset they began with
		for k: String in Profile.custom_difficulty: d.set(k, Profile.custom_difficulty[k])
		d.id = &"custom"; d.name_key = &"DIFF_CUSTOM"; return d
	return difficulties.get(id, difficulties.get(&"regular"))

func set_state(s: State) -> void:
	if s == state: return
	state = s
	get_tree().paused = s == State.PAUSED
	_update_mouse()
	Events.game_state_changed.emit(s)

func is_playing() -> bool: return state == State.PLAYING

func _update_mouse() -> void:
	if QA.is_active() or DisplayServer.get_name() == "headless": return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if state == State.PLAYING else Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and not QA.is_active(): set_state(State.PAUSED)
	if what == NOTIFICATION_WM_CLOSE_REQUEST and get_tree().auto_accept_quit: _record_unfinished(); Settings.save(); Profile.save()      # in a running mission the interface asks first, see UiRoot

# ---------------------------------------------------------------- flow
func start_mission(cfg: MissionConfig) -> void:
	_load_ticket += 1; var ticket := _load_ticket; var wanted := func() -> bool: return ticket == _load_ticket
	config = cfg
	if config.rng_seed == 0: config.rng_seed = randi() | 1
	set_state(State.LOADING); Events.loading_progress.emit(0.0, &"LOAD_CLEAR")
	var t0 := Time.get_ticks_usec(); var info: MapInfo = maps[cfg.map_id]
	await _clear_world(info.scene_path)
	if not wanted.call(): return
	var packed := await _load_scene(info.scene_path, 0.35, wanted)
	if not wanted.call(): return
	if packed == null: push_error("Map failed to load: %s" % info.scene_path); to_menu(); return
	Events.loading_progress.emit(0.36, &"LOAD_WORLD"); await get_tree().process_frame
	if not wanted.call(): return
	var next: MapRoot = packed.instantiate(); _fresh_environment(next); var warm := _warmup(false, wanted)
	warm.report = func(f: float, key: StringName) -> void: Events.loading_progress.emit(lerpf(0.4, 0.97, f), key)
	if warm.visible_run and not await warm.materials(next, true): next.free(); warm.queue_free(); return
	map = next; world.add_child(map)
	if warm.visible_run: await warm.entered()
	if not await _settle(map, wanted):
		warm.queue_free()
		if wanted.call(): push_error("Navigation of %s could not be built" % info.id); to_menu()
		return
	player = (load(PLAYER_SCENE) as PackedScene).instantiate(); world.add_child(player)
	mission = MissionDirector.new(); mission.name = "Mission"; world.add_child(mission)
	mission.setup(config, map, player)
	if warm.visible_run:
		if not (await warm.reveal(world, (player as Player).camera.global_transform) and await warm.extras([cfg.primary, cfg.secondary])): warm.queue_free(); return
		(player as Player).camera.make_current()
	Events.loading_progress.emit(0.98, &"LOAD_AI")
	for i in 6: await get_tree().process_frame     # the first view of the player, still hidden
	warm.queue_free()
	if not wanted.call(): return
	last_load_seconds = (Time.get_ticks_usec() - t0) / 1e6
	Events.loading_progress.emit(1.0, &"LOAD_READY")
	set_state(State.BRIEFING)
	if QA.is_active() and not QA.args.has("hold-briefing"): begin_play()

## True once the building can be walked. A building that has no paths after all this time is never played.
func _settle(m: MapRoot, wanted: Callable) -> bool:
	for i in SETTLE_TICKS:
		await get_tree().physics_frame                 # sight tests need the walls in the physics space as well
		if not wanted.call(): return false
		_build_paths(m)
		if i >= 2 and MissionDirector.navigation_ready(m): return true
	return false

## Normally the navigation server prepares a new map on worker threads, but on a first start these are busy with
## shaders for minutes and a mission would begin without a single path. So while loading it is done here and now.
func _build_paths(m: MapRoot) -> void:
	var nav := m.get_world_3d().navigation_map; var region := m.nav_region.get_rid()
	NavigationServer3D.map_set_use_async_iterations(nav, false); NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.map_force_update(nav)
	NavigationServer3D.map_set_use_async_iterations(nav, true); NavigationServer3D.region_set_use_async_iterations(region, true)

## Loads on a worker thread while the interface stays alive. Sub-threads would be faster but leak about 340 objects per
## load in 4.8.0 and hang on large scenes. Null when it failed or when nobody wants the result any more.
func _load_scene(path: String, share: float, wanted: Callable) -> PackedScene:
	if _kept and _kept.resource_path == path: return _kept
	var known := _requested.has(path); var progress := []
	if not known and ResourceLoader.load_threaded_request(path, "PackedScene") != OK: return null
	_requested[path] = true
	while true:
		var s := ResourceLoader.load_threaded_get_status(path, progress)
		if s == ResourceLoader.THREAD_LOAD_LOADED: break
		if s != ResourceLoader.THREAD_LOAD_IN_PROGRESS: _requested.erase(path); return null
		if share > 0.0: Events.loading_progress.emit(progress[0] * share, &"LOAD_MAP")
		await get_tree().process_frame
		if not wanted.call(): return null           # _requested remembers it; _drop_unused collects the result later
	_requested.erase(path); _kept = ResourceLoader.load_threaded_get(path); _kept_environment = null; var st := _kept.get_state() if _kept else null
	if st:
		for i in st.get_node_property_count(0): if st.get_node_property_name(0, i) == &"environment": _kept_environment = (st.get_node_property_value(0, i) as Environment).duplicate()
	return _kept

## Settings switch effects of the environment off and on. A building that stays in memory must begin with its own
## values again, not with those of the last visit.
func _fresh_environment(m: MapRoot) -> void:
	if _kept_environment == null: return
	m.environment = _kept_environment.duplicate()
	for w: WorldEnvironment in m.find_children("*", "WorldEnvironment", true, false): w.environment = m.environment

## A load that was abandoned would keep its building in memory until somebody asks for the result.
func _drop_unused(keep: String) -> void:
	for path: String in _requested.keys():
		if path != keep and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED: ResourceLoader.load_threaded_get(path); _requested.erase(path)

func _warmup(words: bool, wanted: Callable) -> Warmup:
	var w := Warmup.new(); w.name = "Warmup"; w.alive = wanted; w.visible_run = DisplayServer.get_name() != "headless"; add_child(w)
	if w.visible_run: w.cover(words)
	return w

func begin_play() -> void:
	if state != State.BRIEFING: return
	set_state(State.PLAYING); mission.begin(); Events.mission_started.emit(config)

func toggle_pause() -> void:
	if state == State.PLAYING: set_state(State.PAUSED)
	elif state == State.PAUSED: set_state(State.PLAYING)

## Called once by the mission director.
func finish_mission(result: Dictionary) -> void:
	if state != State.PLAYING and state != State.PAUSED: return
	result.new_best = Profile.record_mission(result) if not config.training else false
	last_result = result; Events.mission_finished.emit(result); set_state(State.RESULTS)

## An attempt given up counts in the statistics however it is given up: by leaving, by starting again or by closing the window.
func _record_unfinished() -> void:
	if state in [State.PLAYING, State.PAUSED] and is_instance_valid(mission) and not config.training:
		var r: Dictionary = mission.given_up()
		if not r.is_empty(): Profile.record_mission(r)

func restart_mission() -> void:
	_record_unfinished(); var c := config.duplicate_config(); c.rng_seed = 0; start_mission(c)

## The next building that exists; after the last one the first again.
func next_mission() -> void:
	var order := sorted_maps(); var i := order.find(maps[config.map_id]); var c := config.duplicate_config(); c.training = false
	for k in order.size():
		var m: MapInfo = order[(i + 1 + k) % order.size()]
		if ResourceLoader.exists(m.scene_path): c.map_id = m.id; break
	Profile.last.map = String(c.map_id); c.rng_seed = 0; start_mission(c)

func to_menu() -> void:
	_load_ticket += 1; var ticket := _load_ticket; var wanted := func() -> bool: return ticket == _load_ticket
	set_state(State.LOADING); var warm := _warmup(true, wanted); await _clear_world(MENU_MAP)
	if wanted.call() and ResourceLoader.exists(MENU_SCENE):
		var ready := true
		if warm.visible_run and ResourceLoader.exists(MENU_MAP):       # the stage finds its building in memory, compiled
			var packed := await _load_scene(MENU_MAP, 0.0, wanted)
			if packed and wanted.call(): var sample := packed.instantiate(); ready = await warm.materials(sample, false); sample.free()
		if ready and wanted.call():
			var stage: Node3D = (load(MENU_SCENE) as PackedScene).instantiate(); world.add_child(stage); var own := get_viewport().get_camera_3d()
			if stage.get(&"map") is MapRoot: _build_paths(stage.get(&"map"))             # sounds ask for the way round corners at once
			if warm.visible_run and own and await warm.reveal(stage, own.global_transform): own.make_current()
	warm.queue_free()
	if wanted.call(): set_state(State.MENU)

## Fading sounds would count as resources in use, and the sound server lets go of them only in its next mix.
func quit(code := 0) -> void:
	_record_unfinished(); Settings.save(); Profile.save(); await _clear_world()
	for p in AudioDirector.find_children("*", "", true, false):
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D or p is AudioStreamPlayer2D: p.stop(); p.stream = null
	var until := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until: await get_tree().process_frame
	get_tree().quit(code)

## `keep` is the scene that is needed next: restarting a mission or leaving to a menu that shows it loads nothing.
func _clear_world(keep := "") -> void:
	if is_instance_valid(mission): mission.dismiss()
	map = null; player = null; mission = null
	if Warmup.first_start and state == State.LOADING:                # the driver may still be compiling for this building, and taking it away would wait for that without a picture
		for c in world.get_children(): c.process_mode = Node.PROCESS_MODE_DISABLED
		AudioDirector.stop_world(); await Warmup.rest(get_tree())
	for c in world.get_children(): c.queue_free()
	Fx.clear(); AudioDirector.stop_world(); _drop_unused(keep)
	if _kept and _kept.resource_path != keep: _kept = null           # one building at a time in memory
	await get_tree().process_frame; await get_tree().process_frame
