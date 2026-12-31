class_name MenuStage
extends Node3D
const Dissolve := preload("res://maps/menu/menu_dissolve.gd")
## Backdrop of the main menu: the residence at night, seen in a few very slow camera moves. Nobody walks here and only
## rain, wind and distant thunder are heard. The left third of every frame stays quiet because the menu text sits there.
## It must leave the machine cool: lamps that light nothing in the current move are switched off, screen space
## reflections and the soft lens are left out and the picture is computed with LINES lines at most and enlarged, which the slow camera hides.
## The first move appears out of the dark, afterwards one move dissolves into the next and the picture never goes black.
@export_file("*.scn") var map_path := "res://maps/residence/residence.scn"
@export var fade_seconds := 2.6
const LINES := 480.0
## from, to: camera positions; a, b: points looked at; vertical fov; seconds
const SHOTS: Array[Dictionary] = [
	{from = Vector3(2.9, 1.32, 10.6), to = Vector3(3.6, 1.34, 11.9), a = Vector3(7.6, 1.55, 21.0), b = Vector3(8.4, 1.75, 21.0), fov = 40.0, time = 38.0},
	{from = Vector3(12.05, 1.42, 7.1), to = Vector3(13.7, 1.42, 7.35), a = Vector3(16.6, 1.5, 13.4), b = Vector3(17.0, 1.55, 13.2), fov = 44.0, time = 34.0},
	{from = Vector3(9.9, 1.2, 20.35), to = Vector3(11.5, 1.24, 19.75), a = Vector3(18.0, 1.2, 18.6), b = Vector3(18.6, 1.2, 18.7), fov = 38.0, time = 36.0},
	{from = Vector3(3.4, 5.45, 12.95), to = Vector3(5.2, 5.4, 13.0), a = Vector3(9.4, 1.5, 19.0), b = Vector3(9.9, 1.5, 18.8), fov = 50.0, time = 34.0},
]
var map: MapRoot
var camera: Camera3D
var fx: CameraFx
var _env: Environment
var _shade: ColorRect
var _dissolve: Dissolve                 ## null without a rendering device: then the moves fade through dark
var _opening := true                    ## the first move since the menu appeared
var _kept := false                      ## the last picture of this move is stored
var _lamps: Array[Dictionary] = []      ## per shot: Light3D -> true when it reaches something in the picture
var _shot := 0
var _t := 0.0
var _ready_at := 0                      ## the bodies of the map answer rays from here on
var _full_scale := 0.0                  ## what the settings asked for, given back when the stage goes

func _ready() -> void:
	if ResourceLoader.exists(map_path): map = (load(map_path) as PackedScene).instantiate() as MapRoot; _own_environment(); add_child(map)
	else: push_error("Menu stage: %s is missing" % map_path)
	camera = Camera3D.new(); camera.near = 0.05; camera.far = 300.0; camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(camera); camera.make_current()
	fx = (load("res://player/camera_fx.tscn") as PackedScene).instantiate() as CameraFx; add_child(fx); fx.bind(camera)      # brightness, gamma, grain and lens already show here
	var layer := CanvasLayer.new(); layer.layer = 2; add_child(layer); _shade = ColorRect.new(); _shade.color = Color(0.035, 0.036, 0.035); _shade.set_anchors_preset(Control.PRESET_FULL_RECT); _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(_shade)
	if Dissolve.supported(): _dissolve = Dissolve.new(); camera.compositor = Compositor.new(); camera.compositor.compositor_effects = [_dissolve]
	if map: AudioDirector.enter_map(map); AudioDirector.ambience.enter(map, &"menu")
	_cap_scale(); _place(0.0); _ready_at = Engine.get_physics_frames() + 3

func _exit_tree() -> void:
	if _full_scale > 0.0 and is_equal_approx(get_viewport().scaling_3d_scale, _limit()): get_viewport().scaling_3d_scale = _full_scale

func _process(delta: float) -> void:
	_cap_scale(); _t += delta; var s := SHOTS[_shot]
	if _lamps.size() < SHOTS.size() and Engine.get_physics_frames() > _ready_at: _sort_lamps()
	if _t >= float(s.time):
		if _dissolve and not _kept: _kept = true; _t = float(s.time); _dissolve.keep()                # this frame shows the very end and is remembered
		else:
			_t = 0.0; _shot = (_shot + 1) % SHOTS.size(); s = SHOTS[_shot]; _opening = false; _enter_shot()
			if _dissolve: _dissolve.show_held(1.0)
	elif _kept: _dissolve.show_held(1.0 - smoothstep(0.0, fade_seconds, _t)); _kept = _t < fade_seconds
	_place(_t / float(s.time)); var light := smoothstep(0.0, fade_seconds, _t) if _opening or _dissolve == null else 1.0
	_shade.color.a = 1.0 - (light if _dissolve else minf(light, smoothstep(0.0, fade_seconds, float(s.time) - _t)))

func _place(u: float) -> void:
	var s := SHOTS[_shot]; var k := 0.0 if Settings.get_value(&"access/reduced_motion") else lerpf(u, smoothstep(0.0, 1.0, u), 0.5)    # never quite still, no visible start or stop
	var p: Vector3 = (s.from as Vector3).lerp(s.to, k); var l: Vector3 = (s.a as Vector3).lerp(s.b, k); var breath := Vector3(sin(_t * 0.31) * 0.006, sin(_t * 0.47 + 1.0) * 0.005, 0)
	camera.fov = s.fov; camera.look_at_from_position(p + breath, l + breath * 0.5)

# ---------------------------------------------------------------- keeping it cheap
## The map's environment is shared with the game, so the menu changes a copy.
func _own_environment() -> void:
	_env = map.environment.duplicate() as Environment; _env.ssr_enabled = false; map.environment = _env        # room probes reflect well enough without anybody moving
	var we := map.get_node_or_null(^"WorldEnvironment") as WorldEnvironment; if we: we.environment = _env
	var l := map.get_node_or_null(^"Lightning") as MapLightning; if l: l.environment = _env

## One camera move per frame, while the picture is still dark.
func _sort_lamps() -> void:
	if map == null: return
	for l in map.get_node(^"Lights").get_children(): if not l.has_meta(&"menu"): l.set_meta(&"menu", (l as Light3D).visible)
	_lamps.append(_useful_lamps(SHOTS[_lamps.size()])); _enter_shot()

func _enter_shot() -> void:
	if map == null or _lamps.size() <= _shot: return
	for l: Light3D in _lamps[_shot]: l.visible = _lamps[_shot][l]

## A lamp counts when one of the surfaces it reaches can be seen from the start, the middle or the end of the move.
func _useful_lamps(s: Dictionary) -> Dictionary:
	var out := {}; var space := get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = Layers.WORLD | Layers.DOOR; var eyes: Array[Transform3D] = []; var slope := tan(deg_to_rad(float(s.fov) * 0.5)) * 1.12
	for u: float in [0.0, 0.5, 1.0]: var e: Vector3 = (s.from as Vector3).lerp(s.to, u); eyes.append(Transform3D(Basis.looking_at((s.a as Vector3).lerp(s.b, u) - e), e))
	for l: Light3D in map.get_node(^"Lights").get_children():
		if not l.get_meta(&"menu"): continue                     # lives in the lightmap, or its switch is off
		var reach: float = l.get(&"omni_range") if l is OmniLight3D else (l.get(&"spot_range") if l is SpotLight3D else l.get(&"area_range")); var cone: float = cos(deg_to_rad((l as SpotLight3D).spot_angle)) if l is SpotLight3D else -1.0; var o := l.global_position; var used := false
		for i in 90:
			var y := 1.0 - 2.0 * (i + 0.5) / 90.0; var a := i * 2.39996; var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			if cone > -1.0: d = (l.global_basis * (Vector3(cos(a), sin(a), 0) * sqrt((i + 0.5) / 90.0) * sqrt(1.0 - cone * cone) / maxf(cone, 0.05) + Vector3.FORWARD)).normalized()
			q.from = o + d * 0.06; q.to = o + d * reach; var h := space.intersect_ray(q); var p: Vector3 = (h.position + h.normal * 0.03) if h else o + d * reach * 0.6
			for e in eyes:
				var v := e.affine_inverse() * p
				if v.z > -0.1 or absf(v.y) > -v.z * slope or absf(v.x) > -v.z * slope * 2.4: continue          # wide enough for a 21:9 screen
				q.from = e.origin; q.to = p; if space.intersect_ray(q).is_empty(): used = true; break
			if used: break
		out[l] = used
	return out

func _limit() -> float: return clampf(LINES / float((get_viewport().get(&"size") as Vector2i).y), 0.34, 1.0)      # MetalFX enlarges three times at most
## Settings write the scale whenever a setting or the window changes; the cap is put back in the next frame.
func _cap_scale() -> void:
	var v := get_viewport(); var top := _limit()
	if v.scaling_3d_scale > top + 0.001: _full_scale = v.scaling_3d_scale; v.scaling_3d_scale = top

## Used by tests: jump to a shot and a moment in it.
func seek(shot: int, u: float) -> void:
	_shot = shot % SHOTS.size(); _t = float(SHOTS[_shot].time) * u
	while map and _lamps.size() < SHOTS.size(): _sort_lamps()
	_enter_shot(); _place(u); _shade.color.a = 0.0; _opening = false; _kept = false
	if _dissolve: _dissolve.show_held(0.0)
