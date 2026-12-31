class_name UiTurntable
extends Control
## Weapon model on a slow turntable, orthographic so that the scale bar under it is always true.
## Drag to turn. Shows the drawn silhouette length only when a weapon has no model yet.
var weapon: WeaponData
var _view := SubViewport.new()
var _pivot := Node3D.new()
var _cam := Camera3D.new()
var _pic := TextureRect.new()
var _yaw := 0.6
var _pitch := 0.10
var _hands_off := 0.0
var _model: Node3D
var _still: StringName = &""
static var _wall: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP; mouse_default_cursor_shape = Control.CURSOR_HSIZE
	_view.own_world_3d = true; _view.transparent_bg = true; _view.msaa_3d = Viewport.MSAA_4X; _view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; _view.positional_shadow_atlas_size = 2048
	add_child(_view); _view.add_child(_pivot); _cam.projection = Camera3D.PROJECTION_ORTHOGONAL; _cam.position = Vector3(0, 0, 3); _cam.near = 0.1; _cam.far = 8.0; _view.add_child(_cam)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.78, 0.82, 0.86); env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true
	var sky := Sky.new(); var mat := ProceduralSkyMaterial.new(); mat.sky_top_color = Color(0.75, 0.76, 0.78); mat.sky_horizon_color = Color(0.32, 0.32, 0.32); mat.ground_bottom_color = Color(0.03, 0.03, 0.03); mat.ground_horizon_color = Color(0.16, 0.155, 0.15); sky.sky_material = mat
	env.sky = sky; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new(); we.environment = env; _view.add_child(we)
	_light(Vector3(-1.4, 1.9, 1.8), 6.2, Color(1.0, 0.95, 0.88)); _light(Vector3(1.7, 0.9, -1.2), 11.0, Color(0.80, 0.88, 1.0)); _light(Vector3(-1.6, 0.5, -1.0), 5.0, Color(1.0, 0.93, 0.84)); _light(Vector3(0.9, -0.6, 1.9), 3.0, Color(0.95, 0.93, 0.88))
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.stretch_mode = TextureRect.STRETCH_SCALE; _pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_pic)
	resized.connect(_fit)

func _light(from: Vector3, energy: float, color: Color) -> void:
	var l := SpotLight3D.new(); l.position = from; l.light_energy = energy; l.light_color = color; l.spot_range = 6.0; l.spot_angle = 38.0; l.light_size = 0.35; l.shadow_enabled = true
	_view.add_child(l); l.look_at_from_position(from, Vector3.ZERO)

func _ready() -> void: _pic.texture = _view.get_texture(); _fit()

func _fit() -> void:
	if size.x < 8.0 or not is_inside_tree(): return
	var k := get_viewport().get_final_transform().get_scale().x; _view.size = Vector2i((size * k).max(Vector2(16, 16))); _cam.size = _span() * size.y / size.x; queue_redraw()

## Width of the picture in metres; the longest weapon fills about three quarters of it.
func _span() -> float: return 1.06

static func scene_of(w: WeaponData) -> PackedScene:
	if w.model: return w.model
	var path := "res://assets/weapons/%s/%s.tscn" % [w.id, w.id]; return load(path) as PackedScene if ResourceLoader.exists(path) else null

func show_weapon(w: WeaponData) -> void:
	weapon = w; var s := scene_of(w); _place(s.instantiate() if s else null)

## Utilities are shown as their studio picture, large and without a scale bar.
func show_device(id: StringName) -> void:
	weapon = null; _still = id
	if _model: _model.queue_free(); _model = null
	queue_redraw()

func _place(model: Node3D) -> void:
	if _model: _model.queue_free()
	_model = model; _still = &""
	if _model:
		_pivot.add_child(_model); var box := AABB(); var first := true
		for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			if not m.visible: continue
			_unclip(m); var b := _pivot.global_transform.affine_inverse() * m.global_transform * m.get_aabb(); box = b if first else box.merge(b); first = false
		_model.position -= box.get_center()
	queue_redraw()

## View-model materials squeeze their depth towards the camera; on the turntable they must not.
func _unclip(m: MeshInstance3D) -> void:
	for i in m.get_surface_override_material_count():
		var mat := m.get_active_material(i) as BaseMaterial3D
		if mat and mat.use_z_clip_scale: mat = mat.duplicate(); mat.use_z_clip_scale = false; m.set_surface_override_material(i, mat)

func _process(delta: float) -> void:
	_hands_off = maxf(_hands_off - delta, 0.0)
	if _hands_off <= 0.0 and not Settings.get_value(&"access/reduced_motion"): _yaw += delta * 0.22; _pitch = lerpf(_pitch, 0.10, 1.0 - exp(-delta * 1.5))
	_pivot.rotation = Vector3(_pitch, _yaw + PI * 0.5, 0)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw += e.relative.x * 0.008; _pitch = clampf(_pitch + e.relative.y * 0.005, -0.7, 0.9); _hands_off = 3.0; accept_event()

## A little light on the wall behind, so that the weapon stands in a room and not on a colour.
static func _backdrop() -> Texture2D:
	if _wall: return _wall
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0]); g.colors = PackedColorArray([Color(UiStyle.ink, 0.115), Color(UiStyle.ink, 0.07), Color(UiStyle.ink, 0.02), Color(UiStyle.ink, 0.0)])
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 512; t.height = 512; _wall = t; return t

func _draw() -> void:
	if not UiStyle.contrast: draw_texture_rect(_backdrop(), Rect2(size * Vector2(-0.12, -0.35), size * Vector2(1.24, 1.55)), false)
	if _still != &"":
		var k := maxf(get_viewport().get_final_transform().get_scale().x, 0.5); var t := UiArt.fitted(_still, size * Vector2(0.6, 0.5), k)
		if t: var box := t.get_size() / k; draw_texture_rect(t, Rect2(((size - box) * 0.5 + Vector2(0, 12)).round(), box), false)
		return
	var m := size.x / _span(); var x := 32.0; var y := size.y - 34.0       # pixels per metre
	for i in 2: draw_rect(Rect2(x + i * 0.1 * m, y - (3 if i == 0 else 0), 0.1 * m, 3), UiStyle.ink if i == 0 else UiStyle.dim)
	UiStyle.frame(self, Rect2(x, y - 3, 0.2 * m, 6), UiStyle.dim)
	draw_string(UiStyle.font_of(&"Data"), Vector2(x + 0.2 * m + 12, y + 5), "20 cm", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Data"), UiStyle.dim)
	if weapon and _model == null:
		var w := weapon.length_m * m; var o := (size - Vector2(w, 0)) * 0.5; draw_rect(Rect2(o.x, o.y, w, UiStyle.thin), UiStyle.ink)
		for e: float in [0.0, w]: draw_line(Vector2(o.x + e - 5, o.y + 5), Vector2(o.x + e + 5, o.y - 5), UiStyle.ink, UiStyle.hair)
		draw_string(UiStyle.font_of(&"Data"), Vector2(o.x, o.y - 14), "%d mm" % roundi(weapon.length_m * 1000.0), HORIZONTAL_ALIGNMENT_CENTER, w, UiStyle.size_of(&"Data"), UiStyle.dim)
