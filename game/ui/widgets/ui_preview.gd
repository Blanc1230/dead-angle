class_name UiPreview
extends Control
## Shows what the focused option does: the live scene behind the sheet, a small room with the real camera
## effects when no player camera is running, a plan that turns with the mouse, live bus levels, or the HUD itself with sample values.
const BUSES := [["master", "Master"], ["ambience", "Ambience"], ["weapons", "Weapons"], ["footsteps", "Footsteps"], ["foley", "Foley"], ["characters", "Characters"], ["ui", "UI"], ["music", "Music"]]
const SAMPLE_GAP := 0.5               ## seconds from one sample to the next while a slider is dragged; the last value is always heard
const SAMPLE_END := 4.0               ## an excerpt of the music is enough
var _mode := ""
var _key: StringName
var _room: Control
var _plan: UiPlan
var _hud: UiHud
var _hud_frame: Control
var _data := Label.new()
var _wait := 0.0
var _levels := {}
var _due := ""                        ## row of the volume page whose sample is still to come
var _next_sample := 0.0               ## seconds until then
var _yaw := 0.0
var _held: Node                       ## menu stage standing still at full resolution while picture options are compared

func _init() -> void: clip_contents = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
func _ready() -> void:
	_data.theme_type_variation = &"DataInk"; _data.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; _data.position = Vector2(32, size.y - 40); add_child(_data)
	_data.add_theme_constant_override(&"outline_size", 4); _data.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.6))

func show_key(key: StringName) -> void:
	_key = key; var group := String(key).get_slice("/", 0); var name := String(key).get_slice("/", 1); var mode := "scene"
	if group == "audio": mode = "audio"
	elif group == "controls": mode = "turn"
	elif name == "fov": mode = "plan"
	elif group == "game" or (group == "access" and name not in ["reduced_motion", "reduced_flash"]): mode = "hud"
	# the lens also works on the menu stage; what needs a walking or focusing camera is shown in the small room
	if mode == "scene" and Game.player == null and group == "camera" and not (name in ["grain", "chromatic", "distortion", "vignette"] and get_viewport().get_camera_3d() != null): mode = "room"
	if mode != _mode: _mode = mode; _set_mode()
	_hold_stage(mode == "scene" and group == "graphics")
	queue_redraw()

## The menu stage computes few lines to keep the machine cool. While graphics options are being judged it must show
## what the player chooses, and a still picture is easier to compare.
func _hold_stage(on: bool) -> void:
	if on and _held == null and Game.player == null and Game.world:
		for n in Game.world.get_children():
			if n is MenuStage: _held = n; n.set_process(false); (n as MenuStage).seek(int(n.get(&"_shot")), 0.5); Settings.apply_scale()
	elif not on and _held: if is_instance_valid(_held): _held.set_process(true)
	if not on: _held = null
func _exit_tree() -> void:
	_hold_stage(false)
	if _mode == "audio": AudioDirector.sample([])

func show_change(key: StringName) -> void:
	if _plan: _plan.fov = Settings.get_value(&"camera/fov")
	if _mode == "audio": _due = String(key).get_slice("/", 1)
	queue_redraw()

## Rain and machines of the building are heard all the time, and so is the music in the menu.
func _play_sample(row: String) -> void:
	var ids: Array[StringName] = []
	match row:
		"weapons", "master", "dynamic_range", "headphones": ids = [StringName("shot_%s_own" % Profile.loadout.primary), StringName("shot_%s_own_medium" % Profile.loadout.primary)]
		"footsteps": ids = [&"own_concrete_walk"]
		"ui": ids = [&"ui_select"]
		"foley": ids = [&"mag_pouch"]
		"characters": ids = [&"player_breath_strained"]
		"music": if get_tree().paused: ids = [&"music_menu"]
	AudioDirector.sample(ids)

func _set_mode() -> void:
	for n: Node in [_plan, _hud_frame, _room]: if n: n.queue_free()
	_plan = null; _hud_frame = null; _hud = null; _room = null; _data.text = ""; var live := get_viewport().get_camera_3d() != null
	if _mode in ["turn", "plan"]:
		_plan = UiPlan.make(&"residence"); _plan.fov = Settings.get_value(&"camera/fov"); _plan.show_axes = false; _plan.set_anchors_preset(Control.PRESET_FULL_RECT); _plan.inset = Vector4(40, 40, 40, 72); add_child(_plan); _plan.steer = _mode == "turn"
	elif _mode == "room" or (not live and _mode != "audio"): _room = (load("res://ui/widgets/ui_test_room.gd") as GDScript).new(); _room.set(&"sharp", _mode != "scene"); _room.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_room)
	if _mode == "hud":                                            # a complete HUD at the scale of a full screen
		_hud_frame = Control.new(); _hud_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud = UiHud.new(); _hud.demo = true; add_child(_hud_frame); _hud_frame.add_child(_hud)
		_hud.set_anchors_preset(Control.PRESET_TOP_LEFT); var k := clampf(size.x / 800.0, 0.6, 1.0); _hud.size = size / k; _hud.scale = Vector2(k, k)
	_data.move_to_front()

func _process(delta: float) -> void:
	if _mode == "audio":
		AudioDirector.mixer.open = 0.3; var before := _next_sample; _next_sample -= delta
		if _due != "" and _next_sample <= 0.0: _play_sample(_due); _due = ""; _next_sample = SAMPLE_GAP
		elif before > -SAMPLE_END and _next_sample <= -SAMPLE_END: AudioDirector.sample([])
		for b: Array in BUSES:
			var i := AudioServer.get_bus_index(b[1]); var db := maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0)) if i >= 0 else -80.0
			_levels[b[0]] = maxf(clampf((db + 60.0) / 60.0, 0.0, 1.0), _levels.get(b[0], 0.0) - delta * 0.7)
		queue_redraw(); return
	_wait -= delta
	if _wait > 0.0: return
	_wait = 0.25
	match _mode:
		"scene":
			if String(_key).begins_with("graphics/"):
				var v := get_viewport(); var out := Vector2(Settings.output_size()); var r := (out * v.scaling_3d_scale).round()
				var ms := _recent(Perf.frame_ms); var gpu := _recent(Perf.gpu_ms); _data.text = "%d × %d  →  %d × %d\n%d FPS   %.1f ms" % [r.x, r.y, out.x, out.y, roundi(1000.0 / maxf(ms, 0.01)), ms]; _data.position.y = size.y - 64
				if gpu > 0.05: _data.text += "   GPU %.1f ms" % gpu            # the driver mode of the packaged game reports no GPU time
			else: _data.text = ""
		"turn": _data.text = tr(&"PREVIEW_TURN"); _data.position.y = size.y - 40
		"plan": _data.text = tr(&"PREVIEW_FOV").format({n = roundi(Settings.get_value(&"camera/fov")), u = roundi((1.0 - _plan.unseen) * 100.0)}); _data.position.y = size.y - 40

func _recent(a: PackedFloat32Array) -> float:
	var n := mini(a.size(), 40); var t := 0.0
	for x in a.slice(a.size() - n): t += x
	return t / maxi(n, 1)

func _input(e: InputEvent) -> void:
	if _mode != "turn" or _plan == null or not (e is InputEventMouseMotion): return
	var m := e as InputEventMouseMotion; var k: float = PlayerInput.RADIANS_PER_COUNT * Settings.get_value(&"controls/sensitivity")
	if _key == &"controls/ads_sensitivity": k *= Settings.get_value(&"controls/ads_sensitivity")
	_plan.steer_by(m.screen_relative.x / DisplayServer.screen_get_max_scale() * k, Settings.get_value(&"controls/smoothing"))

func _draw() -> void:
	if _mode in ["turn", "plan", "audio"]: draw_rect(Rect2(Vector2.ZERO, size), UiStyle.bg)
	if _mode == "audio": _draw_levels()

func _draw_levels() -> void:
	var w := size.x - 64.0; var y := 56.0; var step := minf((size.y - 96.0) / BUSES.size(), 78.0); var on := String(_key).get_slice("/", 1)
	for b: Array in BUSES:
		var v: float = Settings.get_value(StringName("audio/" + b[0])); var hot: bool = b[0] == on
		draw_string(UiStyle.font_of(&"Caps"), Vector2(32, y), UiStyle.upper(&"Caps", tr(StringName("SET_AUDIO_" + b[0].to_upper()))), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Caps"), UiStyle.ink if hot else UiStyle.dim)
		var db := "−∞ dB" if v <= 0.001 else "%.1f dB" % AudioMixer.slider_db(v); draw_string(UiStyle.font_of(&"Data"), Vector2(32 + w - UiControl.measure(&"Data", db), y), db, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Data"), UiStyle.dim)
		draw_rect(Rect2(32, y + 14, w, UiStyle.hair), UiStyle.line_strong); draw_rect(Rect2(32, y + 13, w * float(_levels.get(b[0], 0.0)), 3), UiStyle.ink); draw_rect(Rect2(32 + w * v - 1, y + 8, 2, 13), UiStyle.focus if hot else UiStyle.dim); y += step
