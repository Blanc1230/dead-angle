extends Node
## Single source of truth for every user option. DEFS drives defaults, validation, persistence and
## the settings screen, so an option cannot exist without a definition, and each key must have an effect.
signal changed(key: StringName, value: Variant)
const PATH := "user://settings.cfg"
const WINDOW := "user://window.cfg"
const VERSION := 2
## type: bool, float, int, enum. group is the settings tab.
const DEFS := {
	&"graphics/preset": {t = "enum", d = "high", o = ["low", "medium", "high", "ultra", "custom"]},
	&"graphics/window_mode": {t = "enum", d = "fullscreen", o = ["windowed", "borderless", "fullscreen"]},
	&"graphics/resolution": {t = "enum", d = "native", o = ["native", "1280x720", "1600x900", "1920x1080", "2240x1260", "2560x1440", "3024x1890"]},
	&"graphics/render_scale": {t = "float", d = 0.67, min = 0.34, max = 1.0, step = 0.01, preset = true},
	&"graphics/upscaler": {t = "enum", d = "metalfx_temporal", o = ["bilinear", "fsr1", "fsr2", "metalfx_spatial", "metalfx_temporal"], preset = true},
	&"graphics/vsync": {t = "enum", d = "on", o = ["off", "on"]},                    ## the Metal driver knows no others
	&"graphics/fps_limit": {t = "enum", d = "60", o = ["0", "30", "60", "90", "120", "144"]},
	&"graphics/textures": {t = "enum", d = "high", o = ["low", "medium", "high", "ultra"], preset = true},
	&"graphics/shadows": {t = "enum", d = "high", o = ["low", "medium", "high", "ultra"], preset = true},
	&"graphics/lighting": {t = "enum", d = "high", o = ["low", "high", "ultra"], preset = true},
	&"graphics/reflections": {t = "enum", d = "high", o = ["low", "medium", "high", "ultra"], preset = true},
	&"graphics/effects": {t = "enum", d = "high", o = ["low", "medium", "high", "ultra"], preset = true},
	&"graphics/aa": {t = "enum", d = "taa", o = ["off", "fxaa", "smaa", "taa", "msaa2", "msaa4"], preset = true},
	&"graphics/ao": {t = "enum", d = "high", o = ["off", "low", "high", "ultra"], preset = true},
	&"graphics/post": {t = "enum", d = "high", o = ["off", "low", "high"], preset = true},
	&"graphics/brightness": {t = "float", d = 1.0, min = 0.6, max = 1.5, step = 0.01},
	&"graphics/gamma": {t = "float", d = 1.0, min = 0.7, max = 1.4, step = 0.01},
	&"camera/profile": {t = "enum", d = "tactical", o = ["tactical", "cinematic", "bodycam"]},
	&"camera/fov": {t = "float", d = 88.0, min = 60.0, max = 115.0, step = 1.0},
	&"camera/motion_blur": {t = "float", d = 0.0, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/head_bob": {t = "float", d = 0.35, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/shake": {t = "float", d = 0.5, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/grain": {t = "float", d = 0.1, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/chromatic": {t = "float", d = 0.0, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/distortion": {t = "float", d = 0.0, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/vignette": {t = "float", d = 0.15, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/dof": {t = "float", d = 0.1, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"camera/exposure_adapt": {t = "float", d = 0.4, min = 0.0, max = 1.0, step = 0.05, profile = true},
	&"controls/sensitivity": {t = "float", d = 1.0, min = 0.1, max = 5.0, step = 0.01},
	&"controls/ads_sensitivity": {t = "float", d = 0.8, min = 0.1, max = 3.0, step = 0.01},
	&"controls/invert_y": {t = "bool", d = false},
	&"controls/aim_toggle": {t = "bool", d = false},
	&"controls/crouch_toggle": {t = "bool", d = true},
	&"controls/lean_toggle": {t = "bool", d = false},
	&"controls/smoothing": {t = "float", d = 0.0, min = 0.0, max = 1.0, step = 0.05},
	&"audio/master": {t = "float", d = 0.85, min = 0.0, max = 1.0, step = 0.01},
	&"audio/ambience": {t = "float", d = 0.8, min = 0.0, max = 1.0, step = 0.01},
	&"audio/weapons": {t = "float", d = 0.9, min = 0.0, max = 1.0, step = 0.01},
	&"audio/footsteps": {t = "float", d = 0.9, min = 0.0, max = 1.0, step = 0.01},
	&"audio/characters": {t = "float", d = 0.9, min = 0.0, max = 1.0, step = 0.01},
	&"audio/foley": {t = "float", d = 1.0, min = 0.0, max = 1.0, step = 0.01},
	&"audio/ui": {t = "float", d = 0.6, min = 0.0, max = 1.0, step = 0.01},
	&"audio/music": {t = "float", d = 0.5, min = 0.0, max = 1.0, step = 0.01},
	&"audio/dynamic_range": {t = "enum", d = "medium", o = ["full", "medium", "night"]},
	&"audio/headphones": {t = "bool", d = false},
	&"game/language": {t = "enum", d = "zh_TW", o = ["en", "zh_TW"]},
	&"game/hud": {t = "enum", d = "full", o = ["full", "minimal", "immersive"]},
	&"game/show_health": {t = "bool", d = true},
	&"game/show_ammo": {t = "bool", d = true},
	&"game/show_equipment": {t = "bool", d = true},
	&"game/show_objective": {t = "bool", d = true},
	&"game/show_prompts": {t = "bool", d = true},
	&"game/show_crosshair": {t = "bool", d = true},
	&"game/show_markers": {t = "bool", d = true},
	&"game/show_timer": {t = "bool", d = false},
	&"game/show_fps": {t = "bool", d = false},
	&"access/subtitles": {t = "bool", d = true},
	&"access/subtitle_size": {t = "float", d = 1.0, min = 0.8, max = 1.8, step = 0.1},
	&"access/subtitle_backing": {t = "float", d = 0.6, min = 0.0, max = 1.0, step = 0.1},
	&"access/ui_scale": {t = "float", d = 1.0, min = 0.8, max = 1.4, step = 0.05},
	&"access/colorblind": {t = "enum", d = "off", o = ["off", "deutan", "protan", "tritan"]},
	&"access/reduced_motion": {t = "bool", d = false},
	&"access/reduced_flash": {t = "bool", d = false},
	&"access/high_contrast": {t = "bool", d = false},
}
## `lines` is the height of the 3D picture before upscaling. A preset therefore costs about the same on every
## display; render_scale follows from it. Measured on an M5 at 3024 x 1898 with qa/tools/ui_native.gd.
const PRESETS := {
	"low": {lines = 760, upscaler = "metalfx_spatial", textures = "medium", shadows = "low", lighting = "low", reflections = "low", effects = "low", aa = "fxaa", ao = "off", post = "low"},
	"medium": {lines = 700, upscaler = "metalfx_temporal", textures = "high", shadows = "medium", lighting = "high", reflections = "medium", effects = "medium", aa = "taa", ao = "low", post = "low"},
	"high": {lines = 800, upscaler = "metalfx_temporal", textures = "high", shadows = "high", lighting = "high", reflections = "high", effects = "high", aa = "taa", ao = "high", post = "high"},
	"ultra": {lines = 1080, upscaler = "metalfx_temporal", textures = "ultra", shadows = "ultra", lighting = "ultra", reflections = "ultra", effects = "ultra", aa = "taa", ao = "ultra", post = "high"},
}
## MetalFX exists only on a Mac. Everywhere else the two methods of the same kind that run on every graphics card take its place.
const ELSEWHERE := {"metalfx_temporal": "fsr2", "metalfx_spatial": "fsr1"}
static var on_mac := OS.get_name() == "macOS" and not "--like-pc" in OS.get_cmdline_user_args()      # the argument shows the other face of the game on a Mac
const LEAST := 2.0 / 3.0               ## part of these lines that is left at the lowest resolution
const PROFILES := {
	"tactical": {motion_blur = 0.0, head_bob = 0.35, shake = 0.5, grain = 0.1, chromatic = 0.0, distortion = 0.0, vignette = 0.15, dof = 0.1, exposure_adapt = 0.4},
	"cinematic": {motion_blur = 0.3, head_bob = 0.5, shake = 0.6, grain = 0.35, chromatic = 0.12, distortion = 0.08, vignette = 0.4, dof = 0.35, exposure_adapt = 0.7},
	"bodycam": {motion_blur = 0.35, head_bob = 0.8, shake = 0.8, grain = 0.4, chromatic = 0.25, distortion = 0.65, vignette = 0.5, dof = 0.0, exposure_adapt = 1.0},
}
const WHEEL: Array = ["m4", "m5"]      ## both directions of the mouse wheel count as one binding
## action -> [default events]. "m1" is a mouse button, anything else is a key name.
const ACTIONS := {
	&"move_forward": ["W"], &"move_back": ["S"], &"move_left": ["A"], &"move_right": ["D"],
	&"fire": ["m1"], &"aim": ["m2"], &"sprint": ["Shift"], &"crouch": ["Ctrl"], &"vault": ["Space"],
	&"lean_left": ["Q"], &"lean_right": ["E"], &"reload": ["R"], &"interact": ["F"], &"utility": ["G"],
	&"weapon_primary": ["1"], &"weapon_secondary": ["2"], &"weapon_swap": WHEEL, &"fire_mode": ["V"], &"flashlight": ["T"],
	&"mission_info": ["Tab"], &"pause": ["Escape"],
}
var _values: Dictionary = {}
var bindings: Dictionary = {}          ## action -> Array[String]
var _bulk := false
var _environments: Array[WeakRef] = []
var _own := {}                         ## what the player has chosen, while the quality measurement tries other values
var ephemeral := false                 ## QA sets this so tests never overwrite the player's file

func _enter_tree() -> void:
	ephemeral = QA.is_active() and not QA.args.has("persist")
	reset_to_defaults(false)
	if not ephemeral: _load()
	_register_actions()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_all(); get_window().size_changed.connect(_on_window_resized); _on_window_resized()      # full screen arrives some frames later, and a window can move to another display

func get_value(key: StringName) -> Variant:
	assert(DEFS.has(key), "Unknown setting %s" % key)
	return _values[key]

## What an option can be on this machine, and what it is as long as nobody has touched it.
func choices(key: StringName) -> Array: return DEFS[key].o.filter(func(v: String) -> bool: return on_mac or not ELSEWHERE.has(v))
func home(key: StringName) -> Variant: return "0" if key == &"graphics/fps_limit" and not on_mac else _sanitize(key, DEFS[key].d)      # displays of 75, 144 or 165 Hz: only vsync paces them evenly

func set_value(key: StringName, value: Variant) -> void:
	if not DEFS.has(key): push_error("Unknown setting %s" % key); return
	var v: Variant = _sanitize(key, value)
	if _values.get(key) == v: return
	_values[key] = v
	if not _bulk:
		if key == &"graphics/preset" and v != "custom":
			var group: Dictionary = PRESETS[v].duplicate(); group.erase("lines"); group.render_scale = preset_scale(v); _apply_group("graphics/", group)
		elif key == &"camera/profile": _apply_group("camera/", PROFILES[v])
		elif DEFS[key].get("preset", false): _set_silent(&"graphics/preset", "custom")
	_apply(key)
	changed.emit(key, v)

func reset_to_defaults(emit := true) -> void:
	for k: StringName in DEFS: _values[k] = home(k)
	_default_bindings()
	if emit:
		_register_actions(); apply_all()
		for k: StringName in DEFS: changed.emit(k, _values[k])
		save()

func _default_bindings() -> void:
	bindings.clear()
	for a: StringName in ACTIONS: bindings[a] = ACTIONS[a].duplicate()

func reset_bindings() -> void: _default_bindings(); _register_actions(); save(); changed.emit(&"bindings", &"")

## Share of the chosen resolution that gives a preset its number of lines on this display. A lower resolution takes some of
## them away, evenly down to LEAST at 1280 x 720. On 1080 lines that is the same share of fewer lines; on a Retina panel the
## same share would end at 270 lines, although fewer than about 480 are no faster (measured at 3024 x 1898).
func preset_scale(preset: String) -> float:
	var all := _output_lines(); var lines := _target_lines(); var part := remap(maxf(lines, 720.0), 720.0, all, LEAST, 1.0) if lines < all else 1.0
	return _sanitize(&"graphics/render_scale", PRESETS[preset].lines * part / maxf(lines, 1.0))

## Height of the finished 3D picture: the window, or less when the player has chosen a lower resolution.
func _target_lines() -> float:
	var h := _output_lines(); var r: String = get_value(&"graphics/resolution")
	return h if r == "native" or get_value(&"graphics/window_mode") == "windowed" else minf(r.get_slice("x", 1).to_float(), h)
func _output_lines() -> float: return float(output_size().y) if is_inside_tree() and DisplayServer.get_name() != "headless" else 1080.0

## Pixels of the finished picture before it goes to the display.
func output_size() -> Vector2i:
	var w := get_window(); return Vector2i(w.get_visible_rect().size) if w.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT else w.size

## Godot gives every display of a Mac the pixel density of the finest one: beside a Retina panel, a full-screen window on
## a 1920 x 1080 display has 3840 x 2160 pixels, four for each one that can be seen. There the picture is finished in
## 1920 x 1080 and every pixel is doubled, which macOS undoes exactly. Other sizes and a scaled interface stay as they are.
func _fit_output() -> void:
	if DisplayServer.get_name() == "headless": return
	var w := get_window(); var extra := _doubling(); var exact := extra > 1.5 and is_equal_approx(w.size.x / extra, 1920.0) and is_equal_approx(float(get_value(&"access/ui_scale")), 1.0)
	var mode := Window.CONTENT_SCALE_MODE_VIEWPORT if exact else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if w.content_scale_mode != mode: w.content_scale_mode = mode

## Pixels of the engine for each one of the display in use: 2 on an ordinary display beside a Retina panel, otherwise 1.
func _doubling() -> float: return DisplayServer.screen_get_max_scale() / maxf(DisplayServer.screen_get_scale(get_window().current_screen), 0.1) if on_mac else 1.0
## macOS reports the way of the mouse in the pixels of its sharpest display, other systems in counts of the mouse.
func mouse_scale() -> float: return DisplayServer.screen_get_max_scale() if on_mac else 1.0

## In a window below 1920 x 1080 the interface would shrink as well, to captions of 10 pixels at 1280 x 720. It keeps its size as
## long as the sheets have room for it, and that is the largest scale a player can choose.
func _fit_interface() -> void:
	var w := get_window(); var s := Vector2(w.size) / _doubling(); var own: float = get_value(&"access/ui_scale"); var f := clampf(own / clampf(minf(s.x / 1920.0, s.y / 1080.0), 0.1, 1.0), own, DEFS[&"access/ui_scale"].max)
	if not is_equal_approx(w.content_scale_factor, f): w.content_scale_factor = f

## Another display, another window size: a preset keeps its number of lines, a custom choice stays as it is.
func _on_window_resized() -> void:
	_fit_output(); _fit_interface()
	var preset: String = get_value(&"graphics/preset")
	if preset != "custom": _set_silent(&"graphics/render_scale", preset_scale(preset))
	apply_scale()

func _apply_group(prefix: String, values: Dictionary) -> void:
	_bulk = true
	for k: String in values: set_value(StringName(prefix + k), values[k])
	_bulk = false

func _set_silent(key: StringName, v: Variant) -> void:
	if _values[key] != v: _values[key] = v; changed.emit(key, v)

func _sanitize(key: StringName, v: Variant) -> Variant:
	var d: Dictionary = DEFS[key]
	match d.t:
		"bool": return bool(v)
		"float": return String.num(clampf(snappedf(float(v), d.step), d.min, d.max), 4).to_float()      # 0.6, not 0.6000000000000001
		"enum":
			var s := str(v) if str(v) in d.o else str(d.d)
			return s if on_mac else ELSEWHERE.get(s, s)
	return v

## The quality measurement changes options for some seconds. The player's own choice is kept aside, so nothing of the
## trial reaches the file, not even when the game is closed meanwhile.
func begin_trial() -> void: _own = _values.duplicate()
func end_trial() -> void:
	var own := _own; _own = {}
	for k: StringName in own: if k != &"graphics/preset": set_value(k, own[k])
	if own.has(&"graphics/preset"): set_value(&"graphics/preset", own[&"graphics/preset"])

# ---------------------------------------------------------------- persistence
func save() -> void:
	if ephemeral: return
	var c := ConfigFile.new(); var v := _own if not _own.is_empty() else _values
	c.set_value("meta", "version", VERSION)
	for k: StringName in v:
		var p := String(k).split("/"); c.set_value(p[0], p[1], v[k])
	for a: StringName in bindings: c.set_value("bindings", a, bindings[a])
	var err := c.save(PATH)
	if err != OK: push_error("Settings could not be saved: %s" % error_string(err))
	# read by the engine before the window exists (project.godot, project_settings_override), so the
	# application opens in the chosen mode instead of switching after the first picture
	var w := ConfigFile.new(); w.set_value("display", "window/size/mode.template", {"windowed": 0, "borderless": 3, "fullscreen": 4}[v[&"graphics/window_mode"]]); w.save(WINDOW)

func _load() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	for k: StringName in DEFS:
		var p := String(k).split("/")
		if c.has_section_key(p[0], p[1]): _values[k] = _sanitize(k, c.get_value(p[0], p[1]))
	var preset: String = _values[&"graphics/preset"]          # a newer version may define a preset differently
	if preset != "custom": for k: String in PRESETS[preset]: if k != "lines": _values[StringName("graphics/" + k)] = _sanitize(StringName("graphics/" + k), PRESETS[preset][k])
	if int(c.get_value("meta", "version", 1)) < 2 and _values[&"camera/profile"] == "tactical" and _values[&"camera/dof"] == 0.0: _values[&"camera/dof"] = DEFS[&"camera/dof"].d      # in version 1 a zero left the weapon out of focus
	for a: StringName in ACTIONS:
		var b: Variant = c.get_value("bindings", a) if c.has_section_key("bindings", a) else null
		if b is Array: bindings[a] = b          # an empty list is a key the player has taken away on purpose

# ---------------------------------------------------------------- input map
func _register_actions() -> void:
	for a: StringName in ACTIONS:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a, 0.2)
		for s: String in bindings[a]:
			var e := event_from_string(s)
			if e: InputMap.action_add_event(a, e)

func rebind(action: StringName, event: InputEvent) -> StringName:
	## Returns the action that lost the key, or &"" when there was no conflict.
	var s := event_to_string(event)
	return assign(action, WHEEL if s in WHEEL else [s]) if s != "" else &""

## Gives an action a new list of events and takes them away from every other action.
func assign(action: StringName, events: Array) -> StringName:
	var loser: StringName = &""
	for a: StringName in bindings:
		if a != action and events.any(func(e: String) -> bool: return e in bindings[a]): bindings[a] = (bindings[a] as Array).filter(func(e: String) -> bool: return not e in events); loser = a
	bindings[action] = events.duplicate(); _register_actions(); save(); changed.emit(&"bindings", action)
	return loser

static func event_from_string(s: String) -> InputEvent:
	if s.begins_with("m") and s.substr(1).is_valid_int():
		var m := InputEventMouseButton.new(); m.button_index = s.substr(1).to_int() as MouseButton; return m
	var code := OS.find_keycode_from_string(s)
	if code == KEY_NONE: return null
	var k := InputEventKey.new(); k.physical_keycode = code; return k

static func event_to_string(e: InputEvent) -> String:
	if e is InputEventMouseButton: return "m%d" % (e as InputEventMouseButton).button_index
	if e is InputEventKey:
		var k := e as InputEventKey
		return OS.get_keycode_string(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	return ""

## What the player reads for a bound key, in the language of the interface.
func binding_label(action: StringName) -> String:
	if not bindings.has(action) or bindings[action].is_empty(): return tr(&"KEY_UNBOUND")
	var s: String = bindings[action][0]
	match s:
		"m1": return tr(&"KEY_LMB")
		"m2": return tr(&"KEY_RMB")
		"m3": return tr(&"KEY_MMB")
		"m4", "m5": return tr(&"KEY_WHEEL")
		"Space": return tr(&"KEY_SPACE")
		"Escape": return "ESC"
	if s.begins_with("m") and s.substr(1).is_valid_int(): return tr(&"KEY_MOUSE_N").format({n = s.substr(1).to_int() - 4})
	return s.to_upper()

# ---------------------------------------------------------------- applying
func apply_all() -> void:
	for k: StringName in [&"graphics/window_mode", &"graphics/vsync", &"graphics/fps_limit", &"graphics/render_scale", &"graphics/textures", &"graphics/shadows", &"graphics/aa", &"graphics/lighting", &"graphics/ao", &"graphics/reflections", &"game/language", &"access/ui_scale"]: _apply(k)

func level(key: StringName) -> int:
	## 0 low .. 3 ultra, for quality enums ("off" is -1)
	return ["off", "low", "medium", "high", "ultra"].find(get_value(key)) - 1

func _apply(key: StringName) -> void:
	if DisplayServer.get_name() == "headless" and String(key).begins_with("graphics/"): return
	var vp := get_viewport()
	match key:
		&"graphics/window_mode":
			if QA.is_active(): return
			match get_value(key):
				"windowed": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); _apply_resolution()
				"borderless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				"fullscreen": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			_on_window_resized.call_deferred(); _confirm_window_mode()
		&"graphics/resolution": _apply_resolution(); _on_window_resized()
		&"graphics/render_scale", &"graphics/upscaler": apply_scale()
		&"graphics/vsync": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if get_value(key) == "off" else DisplayServer.VSYNC_ENABLED)
		&"graphics/fps_limit": Engine.max_fps = str(get_value(key)).to_int()
		&"graphics/textures":
			var i := level(key)
			vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][i]
			vp.mesh_lod_threshold = [2.5, 1.6, 1.0, 0.6][i]      # pixels of error before a simpler shape is used
			apply_scale()
		&"graphics/shadows":
			var i := level(key)
			RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 6144][i], true)
			vp.positional_shadow_atlas_size = [2048, 3072, 8192, 8192][i]      # shared by 64 lamps, see MapRoot
			var q: int = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][i]
			RenderingServer.directional_soft_shadow_filter_set_quality(q); RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][i])      # a dozen lamps share many pixels, there each sample counts
		&"graphics/aa":
			var v: String = get_value(key)
			vp.screen_space_aa = {"fxaa": Viewport.SCREEN_SPACE_AA_FXAA, "smaa": Viewport.SCREEN_SPACE_AA_SMAA}.get(v, Viewport.SCREEN_SPACE_AA_DISABLED)
			vp.msaa_3d = {"msaa2": Viewport.MSAA_2X, "msaa4": Viewport.MSAA_4X}.get(v, Viewport.MSAA_DISABLED)
			apply_scale()
		&"graphics/ao":
			var i := level(key)
			if i >= 0: RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][i], i < 3, 0.5, 2, 50.0, 300.0)
			_refresh_environments()
		&"graphics/lighting", &"graphics/reflections", &"graphics/post": _refresh_environments()
		&"game/language": TranslationServer.set_locale(get_value(key))
		&"access/ui_scale": _fit_interface(); _on_window_resized.call_deferred()

## macOS drops a change that arrives while the window is still flying into or out of its own space.
func _confirm_window_mode() -> void:
	await get_tree().create_timer(1.6, true, false, true).timeout
	var want: int = {"windowed": DisplayServer.WINDOW_MODE_WINDOWED, "borderless": DisplayServer.WINDOW_MODE_FULLSCREEN, "fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN}[get_value(&"graphics/window_mode")]
	if DisplayServer.window_get_mode() == want or (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED): return
	DisplayServer.window_set_mode(want); _apply_resolution(); _on_window_resized()

func _apply_resolution() -> void:
	if QA.is_active() or get_value(&"graphics/window_mode") != "windowed": return
	var r: String = get_value(&"graphics/resolution")
	var s := DisplayServer.screen_get_usable_rect()
	var want := s.size * 3 / 4 if r == "native" else Vector2i(Vector2(r.get_slice("x", 0).to_int(), r.get_slice("x", 1).to_int()) * _doubling())
	var edge := Vector2i.ZERO if on_mac else (DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()).maxi(0)      # Windows places the inner area; the title bar comes on top
	want = want.min(s.size - edge)
	DisplayServer.window_set_size(want); DisplayServer.window_set_position(s.position + (s.size - edge - want) / 2 + Vector2i(edge.x / 2, edge.y - edge.x / 2))

func apply_scale() -> void:
	## Internal 3D resolution = chosen resolution x render scale. In full screen the window always
	## covers the panel, so the resolution option selects the 3D render target instead.
	if DisplayServer.get_name() == "headless": return
	var vp := get_viewport(); var scale := clampf(float(get_value(&"graphics/render_scale")) * _target_lines() / maxf(output_size().y, 1.0), 0.2, 1.0)
	var mode: String = get_value(&"graphics/upscaler"); var taa: bool = get_value(&"graphics/aa") == "taa"
	var m: int = {"bilinear": Viewport.SCALING_3D_MODE_BILINEAR, "fsr1": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2, "metalfx_spatial": Viewport.SCALING_3D_MODE_METALFX_SPATIAL, "metalfx_temporal": Viewport.SCALING_3D_MODE_METALFX_TEMPORAL}[mode]
	if m == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL and scale < 0.32: m = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	if m == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL: scale = maxf(scale, 0.34)   # it enlarges three times at most; where clearly more is needed the spatial one takes over, which is also faster
	vp.scaling_3d_mode = m as Viewport.Scaling3DMode; vp.scaling_3d_scale = scale
	var temporal := m == Viewport.SCALING_3D_MODE_FSR2 or m == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
	vp.use_taa = taa and not temporal   # temporal upscalers resolve their own anti-aliasing
	vp.texture_mipmap_bias = [0.75, 0.25, 0.0, -0.25][level(&"graphics/textures")]

## Maps register their environment here so quality options reach it now and whenever they change.
func register_environment(env: Environment) -> void:
	env.set_meta(&"base", {ssr = env.ssr_enabled, ssao = env.ssao_enabled, ssil = env.ssil_enabled, ssil_intensity = env.ssil_intensity, ssil_radius = env.ssil_radius, fog = env.volumetric_fog_enabled, glow = env.glow_enabled})
	_environments.append(weakref(env)); _refresh_environments()

func _refresh_environments() -> void:
	var alive: Array[WeakRef] = []; var light := level(&"graphics/lighting"); var refl := level(&"graphics/reflections")
	for w in _environments:
		var env := w.get_ref() as Environment
		if env == null: continue
		alive.append(w)
		var b: Dictionary = env.get_meta(&"base")
		env.ssao_enabled = b.ssao and get_value(&"graphics/ao") != "off"
		# maps with baked bounce light leave SSIL off; Ultra adds it for what moves: people, doors, the flashlight
		env.ssil_enabled = (b.ssil and light >= 2) or light >= 3
		env.ssil_intensity = b.ssil_intensity if b.ssil else 0.7; env.ssil_radius = b.ssil_radius if b.ssil else 3.0
		env.volumetric_fog_enabled = b.fog and light >= 1
		env.ssr_enabled = b.ssr and refl >= 1
		env.ssr_max_steps = [16, 32, 56, 96][maxi(refl, 0)]
		env.glow_enabled = b.glow and get_value(&"graphics/post") != "off"
	_environments = alive
	if DisplayServer.get_name() == "headless": return
	RenderingServer.lightmaps_set_bicubic_filter(light >= 1); RenderingServer.environment_set_ssr_half_size(refl < 3)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if light >= 3 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, light < 3, 0.5, 4, 50.0, 300.0)
