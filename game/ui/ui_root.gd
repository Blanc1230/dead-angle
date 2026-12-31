class_name UiRoot
extends CanvasLayer
## Owns the interface: one screen at a time, the HUD, dialogs and the shared choices of a mission.
## Reacts to Events.game_state_changed and calls Game.*; no other system talks to it.
const MEASURED := "quality_measured_1"      ## in interface.cfg: the player has measured this Mac or declined. Raise the number when the answer may have changed
const SCREENS := {
	&"menu": "res://ui/screens/menu_screen.gd", &"operations": "res://ui/screens/operations_screen.gd", &"difficulty": "res://ui/screens/difficulty_screen.gd",
	&"loadout": "res://ui/screens/loadout_screen.gd", &"training": "res://ui/screens/training_screen.gd", &"statistics": "res://ui/screens/statistics_screen.gd",
	&"settings": "res://ui/screens/settings_screen.gd", &"loading": "res://ui/screens/loading_screen.gd", &"briefing": "res://ui/screens/briefing_screen.gd",
	&"pause": "res://ui/screens/pause_screen.gd", &"results": "res://ui/screens/results_screen.gd", &"benchmark": "res://ui/screens/benchmark_screen.gd", &"credits": "res://ui/screens/credits_screen.gd",
}
const MEMORY := "user://interface.cfg"
const LATE := 15000                    ## ms; a first menu later than this means that the driver has just compiled everything, see _veil_menu
const VEIL := 4.0
var host := Control.new()
var hud: UiHud
var info: UiMissionInfo
var screen: UiScreen
var screen_id: StringName = &""
var dialog: UiDialog
var _quitting: UiDialog                ## the question of _ask_to_quit
var _asked_at := 0                    ## when it was asked, ms
var stack: Array[StringName] = []
var states := {}                       ## screen id -> Dictionary kept while the program runs
var last_page_width := 0.0
var _rebuild := 0.0
var _logical := Vector2.ZERO
var _density := 1.0
var _asked_benchmark := false
var _cover := TextureRect.new()        ## the sign of the boot picture stays until the menu stage is ready; Game hides the 3D picture below it
var _cover_tween: Tween
var _veil := ColorRect.new()           ## below all sheets, in front of the building
var _menu_seen := false

func _enter_tree() -> void: UiLocale.ensure()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	host.name = "Host"; host.set_anchors_preset(Control.PRESET_FULL_RECT); host.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(host)
	hud = UiHud.new(); hud.name = "Hud"; info = UiMissionInfo.new(); info.name = "MissionInfo"; info.hud = hud
	_retheme(); host.add_child(hud); host.add_child(info); hud.visible = false; info.visible = false
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _cover.set_anchors_preset(Control.PRESET_FULL_RECT); _cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; host.add_child(_cover)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT); _veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; _veil.visible = false; host.add_child(_veil); host.move_child(_veil, 0)
	if not QA.is_active(): _set_cover(true)
	Events.game_state_changed.connect(_on_state); Settings.changed.connect(_on_setting); Events.loading_progress.connect(_on_progress); host.resized.connect(_on_resized); get_viewport().size_changed.connect(_on_resized)
	_asked_benchmark = QA.is_active() or _remembers(MEASURED)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="): var probe: Node = (load("res://ui/ui_probe.gd") as GDScript).new(); probe.set(&"out", a.trim_prefix("--probe=")); probe.set(&"ui", self); add_child(probe)

func logical() -> Vector2: return host.size if host.size.x > 0 else get_viewport().get_visible_rect().size

func _set_cover(on: bool) -> void:
	if _cover_tween: _cover_tween.kill()
	if on: _cover.texture = load("res://assets/ui/icon/sign.png"); _cover.visible = true; _cover.modulate.a = 1.0; _cover.move_to_front()
	elif _cover.visible: _cover_tween = create_tween(); _cover_tween.tween_property(_cover, "modulate:a", 0.0, 0.45); _cover_tween.tween_callback(func() -> void: _cover.hide(); _cover.texture = null)

## On the first start after an installation the driver goes on optimising shaders for some seconds behind the finished
## menu, and whole pieces of furniture flicker in black meanwhile. The picture appears when that is over.
func _veil_menu() -> void:
	if _menu_seen or QA.is_active() or Time.get_ticks_msec() < LATE: _menu_seen = true; return
	_menu_seen = true; _veil.color = UiStyle.bg; _veil.show(); var t := create_tween(); t.tween_interval(VEIL); t.tween_property(_veil, "color:a", 0.0, 1.2); t.tween_callback(_veil.hide)

func density() -> float: return maxf(get_viewport().get_final_transform().get_scale().x, 0.25)

func _retheme() -> void: _logical = logical(); _density = density(); host.theme = UiStyle.refresh(_logical, _density)

## A window of the same shape keeps the size of the sheet, but its hairlines are other fractions of it.
func _on_resized() -> void:
	if logical().distance_to(_logical) > 1.0 or not is_equal_approx(density(), _density): _rebuild = 0.08

func _on_setting(key: StringName, _v: Variant) -> void:
	if key in [&"game/language", &"access/high_contrast", &"access/colorblind"]: _rebuild = 0.02

func _process(delta: float) -> void:
	if screen and dialog == null and not screen.busy(): screen.turn_page(delta)
	if _rebuild > 0.0:
		_rebuild -= delta
		if _rebuild <= 0.0: rebuild()

## Everything that depends on language, palette or window size is built again; choices and focus survive.
func rebuild() -> void:
	_retheme(); hud.restyle(); info.restyle()
	if dialog: dialog.restyle()
	if screen and not screen.busy():
		screen.state.focus = screen.focus_index(); _show(screen_id, screen.state, false)
	elif screen: _rebuild = 0.2

# ---------------------------------------------------------------- navigation
func open(id: StringName, data := {}) -> void:
	if screen_id != &"" and screen_id != id: stack.append(screen_id)
	if screen: screen.state.focus = screen.focus_index()
	var s: Dictionary = states.get_or_add(id, {}); s.merge(data, true); _show(id, s, true)

func back() -> void:
	if stack.is_empty(): return
	var id: StringName = stack.pop_back(); AudioDirector.play_ui(&"ui_back"); _show(id, states.get_or_add(id, {}), true)

func close() -> void:
	stack.clear()
	if screen: screen.leave(); screen.queue_free(); screen = null
	screen_id = &""; last_page_width = 0.0

func _show(id: StringName, state: Dictionary, animate: bool) -> void:
	if screen: screen.leave(); screen.name = "Old"; screen.queue_free()
	screen_id = id; screen = (load(SCREENS[id]) as GDScript).new(); screen.name = String(id).to_pascal_case(); screen.ui = self; screen.state = state; states[id] = state
	screen.set_anchors_preset(Control.PRESET_FULL_RECT); host.add_child(screen); screen.start(animate and not Settings.get_value(&"access/reduced_motion"))
	if dialog: dialog.move_to_front(); screen.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED

func ask(title: StringName, body: String, buttons: Array, on_choice: Callable, preferred := -1) -> UiDialog:
	if dialog: dialog.queue_free()
	var before := get_viewport().gui_get_focus_owner()
	if screen: screen.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	dialog = UiDialog.new(); dialog.set_anchors_preset(Control.PRESET_FULL_RECT); host.add_child(dialog); dialog.preferred = preferred; dialog.setup(title, body, buttons)
	dialog.chosen.connect(func(i: int) -> void:
		dialog.queue_free(); dialog = null
		if screen: screen.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if is_instance_valid(before) and before.is_inside_tree(): before.grab_focus()
		elif screen: screen.restore_focus()
		on_choice.call(i))
	return dialog

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative != Vector2.ZERO: UiControl.mouse_moved_at = Time.get_ticks_msec()
	elif Game.state == Game.State.PLAYING and not e is InputEventMouseMotion: _swap_binding(e)

## The player script changes the weapon with the raw mouse wheel. This makes that a real binding: another key
## can do it, and a wheel that was given up stays silent. Moving a door by hand always keeps the wheel.
func _swap_binding(e: InputEvent) -> void:
	var p := Game.player as Player; var m := e as InputEventMouseButton
	if p == null or p.weapons == null or p.weapons.current == null: return
	if m and m.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if not Settings.WHEEL[0] in Settings.bindings[&"weapon_swap"] and not p.interaction.holds_wheel(): get_viewport().set_input_as_handled()
	elif e.is_action_pressed(&"weapon_swap") and not e.is_echo():
		var slot: StringName = &"weapon_secondary" if p.weapons.current.slot == 1 else &"weapon_primary"
		Input.action_press(slot); Input.action_release.call_deferred(slot)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit: _ask_to_quit()
	# Spotlight and system dialogs take the keyboard without switching the application, so the window counts too
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and Game.state == Game.State.PLAYING and not QA.is_active(): Game.set_state(Game.State.PAUSED)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_echo(): return
	var esc := e.is_action_pressed(&"ui_cancel"); var pause := e.is_action_pressed(&"pause")
	if not esc and not pause: return
	get_viewport().set_input_as_handled()
	if dialog: dialog.cancel()
	elif Game.state == Game.State.PLAYING: Game.toggle_pause()
	elif screen: screen.on_back()

## Cmd+Q, the close button or the system want to end a running mission; Q is a key for leaning. A second request means it.
func _ask_to_quit() -> void:
	if dialog and dialog == _quitting:
		if Settings.on_mac or Time.get_ticks_msec() - _asked_at > 1500: Game.quit()      # Windows sends one press of Alt+F4 twice
		return
	_asked_at = Time.get_ticks_msec()
	if Game.state == Game.State.PLAYING: Game.set_state(Game.State.PAUSED)
	_quitting = ask(&"QUIT_TITLE", tr(&"QUIT_BODY_MISSION") + "\n" + tr(&"RESULT_TRAINING" if Game.config.training else &"ABORT_BODY"), [&"QUIT_CONFIRM", &"UI_STAY"], func(i: int) -> void: if i == 0: Game.quit())

# ---------------------------------------------------------------- game states
func _on_state(s: int) -> void:
	get_tree().auto_accept_quit = QA.is_active() or not s in [Game.State.PLAYING, Game.State.PAUSED]      # everywhere else the engine quits at once
	if dialog: dialog.queue_free(); dialog = null
	hud.set_active(s == Game.State.PLAYING); info.visible = false
	match s:
		Game.State.MENU:
			close(); open(&"menu"); _set_cover(false); _veil_menu()
			if not _asked_benchmark: _asked_benchmark = true; _offer_benchmark.call_deferred()
		Game.State.LOADING:
			close(); _set_cover(true)
		Game.State.BRIEFING: stack.clear(); screen_id = &""; open(&"briefing")
		Game.State.PLAYING: close()
		Game.State.PAUSED: close(); open(&"pause")
		Game.State.RESULTS: close(); open(&"results")

func _offer_benchmark() -> void:
	ask(&"BENCH_OFFER_TITLE", tr(&"BENCH_OFFER_BODY"), [&"BENCH_RUN", &"BENCH_SKIP"], func(i: int) -> void: if i == 0: open(&"benchmark") else: _remember(MEASURED), 0)

# ---------------------------------------------------------------- missions
func deploy(training := false) -> void:
	var c := MissionConfig.new(); var l: Dictionary = Profile.last; var g: Dictionary = Profile.loadout
	c.map_id = &"training" if training else StringName(l.map); c.training = training
	c.mode = StringName(l.get("training_mode", "clearance") if training else l.mode); c.difficulty = Game.difficulty(StringName(l.get("training_difficulty", "recruit") if training else l.difficulty))
	c.primary = StringName(g.primary); c.secondary = StringName(g.secondary); c.utility = StringName(g.utility)
	launch(func() -> void: Game.start_mission(c))

func launch(start: Callable) -> void: Profile.save(); start.call()

## The first progress report of a mission start opens the loading sheet; returning to the menu has none.
func _on_progress(f: float, key: StringName) -> void:
	if Game.state != Game.State.LOADING or screen_id == &"loading": return
	_set_cover(false); _cover.visible = false; open(&"loading"); stack.clear(); screen.call(&"_on_progress", f, key)

func can_deploy(map_id: StringName) -> bool: return Game.maps.has(map_id) and ResourceLoader.exists((Game.maps[map_id] as MapInfo).scene_path)

# ---------------------------------------------------------------- small persistent memory of the interface
func _remembers(key: String) -> bool:
	var c := ConfigFile.new(); return c.load(MEMORY) == OK and bool(c.get_value("ui", key, false))
func _remember(key: String) -> void:
	if QA.is_active(): return
	var c := ConfigFile.new(); c.load(MEMORY); c.set_value("ui", key, true); c.save(MEMORY)
