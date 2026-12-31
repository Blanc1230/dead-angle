extends Control
## Small lit interior with the game's own camera effects. Gives brightness, lens and quality options
## something real to act on when neither a mission nor the menu stage is running.
const FOCUS := 1.6
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _pic := TextureRect.new()
var _t := 0.0
var sharp := false                    ## while a camera option is judged: in full, whatever the menu stage saves behind it
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
func _ready() -> void:
	_view.own_world_3d = true; _view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; _view.positional_shadow_atlas_size = 2048; add_child(_view)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.02, 0.025, 0.035); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.5, 0.58, 0.7); env.ambient_light_energy = 0.10; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true; env.ssr_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; _view.add_child(we); Settings.register_environment(env)
	var k := MeshKit.new()
	for e: Array in [[&"walnut_floor", [[Vector3(0, -0.05, -3), Vector3(7, 0.1, 12)]]], [&"concrete_ceiling", [[Vector3(0, 2.95, -3), Vector3(7, 0.1, 12)]]],
		[&"concrete_board", [[Vector3(-3.05, 1.45, -3), Vector3(0.1, 2.9, 12)], [Vector3(3.05, 1.45, 0.6), Vector3(0.1, 2.9, 4.8)], [Vector3(3.05, 1.45, -6.4), Vector3(0.1, 2.9, 5.2)], [Vector3(3.05, 2.6, -2.8), Vector3(0.1, 0.6, 2.0)], [Vector3(-2.72, 1.45, -0.9), Vector3(0.55, 2.9, 0.55)]]],
		[&"plaster_warm", [[Vector3(-1.4, 1.45, -5.4), Vector3(3.3, 2.9, 0.16)], [Vector3(2.4, 1.45, -5.4), Vector3(1.3, 2.9, 0.16)], [Vector3(1.0, 2.5, -5.4), Vector3(1.6, 0.8, 0.16)], [Vector3(0, 1.45, -8.95), Vector3(6, 2.9, 0.1)]]],
		[&"steel_black", [[Vector3(0.225, 1.05, -5.4), Vector3(0.05, 2.1, 0.2)], [Vector3(1.775, 1.05, -5.4), Vector3(0.05, 2.1, 0.2)], [Vector3(1.0, 2.125, -5.4), Vector3(1.6, 0.05, 0.2)]]], [&"walnut_panel", [[Vector3(0.2, 1.05, -8.86), Vector3(0.95, 2.1, 0.06)]]]]:
		k.use(load("res://materials/%s.tres" % e[0]) as Material)
		for b: Array in e[1]: k.box(b[0], b[1], 0.004)
	MeshKit.instance(k.build(), _view)
	for e: Array in [["armchair_lounge", Vector3(-1.75, 0, -3.5), 0.7], ["ph_side_table", Vector3(-2.45, 0, -2.35), 0.2], ["books_stack", Vector3(-0.55, 0, -2.75), 0.5]]:       # furniture of the villa; the room also works without it
		var path := "res://assets/models/%s/%s.tscn" % [e[0], e[0]]
		if ResourceLoader.exists(path): var n: Node3D = (load(path) as PackedScene).instantiate(); _view.add_child(n); n.position = e[1]; n.rotation.y = e[2]
	_lamp(Vector3(-2.45, 1.35, -2.6), Color(1.0, 0.78, 0.52), 2.6, 5.5); _lamp(Vector3(1.0, 2.6, -7.6), Color(0.86, 0.92, 1.0), 1.1, 6.0)
	var s := SpotLight3D.new(); s.light_color = Color(0.72, 0.82, 1.0); s.light_energy = 7.0; s.spot_range = 14; s.spot_angle = 26; s.shadow_enabled = true; _view.add_child(s); s.look_at_from_position(Vector3(6.4, 3.4, -1.6), Vector3(-0.6, 0, -3.4))
	_view.add_child(_cam); _cam.position = Vector3(1.4, 1.6, 2.2); _cam.current = true
	var fx: CameraFx = (load("res://player/camera_fx.tscn") as PackedScene).instantiate(); _view.add_child(fx); fx.bind(_cam); _cam.attributes = fx.attributes     # exposure and focus too
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.stretch_mode = TextureRect.STRETCH_SCALE; _pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pic.texture = _view.get_texture(); add_child(_pic); resized.connect(_fit); _fit()
func _lamp(p: Vector3, c: Color, e: float, r: float) -> void: var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.shadow_enabled = true; l.light_size = 0.12; _view.add_child(l)
func _fit() -> void: _view.size = Vector2i((size * get_viewport().get_final_transform().get_scale().x).max(Vector2(16, 16)))
func _process(delta: float) -> void:
	var calm: bool = Settings.get_value(&"access/reduced_motion"); _t += delta * (0.0 if calm else 1.0); var v := get_viewport(); _view.scaling_3d_mode = v.scaling_3d_mode if v.scaling_3d_mode in [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR] else Viewport.SCALING_3D_MODE_BILINEAR
	_view.scaling_3d_scale = 1.0 if sharp else v.scaling_3d_scale; _view.msaa_3d = Viewport.MSAA_4X if sharp else v.msaa_3d; _view.screen_space_aa = v.screen_space_aa; _view.use_taa = v.use_taa and not sharp
	# a slow walk: head movement and shake use the same strength options as the game
	var bob: float = Settings.get_value(&"camera/head_bob"); var shake: float = Settings.get_value(&"camera/shake"); var beat := maxf(0.0, sin(_t * 0.9 - 1.0)); beat = pow(beat, 24.0)
	_cam.position = Vector3(1.4 + sin(_t * 0.18) * 0.5 + sin(_t * 5.2) * 0.012 * bob, 1.6 + absf(sin(_t * 5.2)) * 0.022 * bob, 2.2)
	_cam.rotation = Vector3(-0.03 + sin(_t * 61.0) * 0.006 * shake * beat, 0.16 + sin(_t * 0.18) * 0.16 + sin(_t * 47.0) * 0.006 * shake * beat, sin(_t * 53.0) * 0.004 * shake * beat)
	_cam.fov = clampf(2.0 * rad_to_deg(atan(tan(deg_to_rad(float(Settings.get_value(&"camera/fov")) * 0.5)) / 1.7778)), 20.0, 110.0)
	_focus()

## CameraFx focuses only for a player; here the desk in the foreground stays sharp with the same optics.
func _focus() -> void:
	var at := _cam.attributes as CameraAttributesPractical; if at == null: return
	var s: float = Settings.get_value(&"camera/dof") if Settings.get_value(&"graphics/post") != "off" else 0.0
	at.dof_blur_far_enabled = s > CameraFx.NEAR_ONLY; at.dof_blur_far_distance = FOCUS * 1.35 + 0.9; at.dof_blur_far_transition = FOCUS * 1.6 + 2.0; at.dof_blur_amount = 0.02 + 0.085 * s
