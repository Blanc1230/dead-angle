class_name CameraFx
extends CanvasLayer
## Exposure, focus and the photographic image pass. Also usable without a player: add
## res://player/camera_fx.tscn to any scene with a camera and call bind(camera), so brightness, gamma and
## the lens settings already show in the menu. Focus and exposure of that camera are then left alone.
const SHUTTER := 0.0135              ## seconds of exposure at full motion blur
const METER := 0.115                 ## scene luminance that is left untouched by adaptation
const FLASH_REACH := 14.0
const GRAIN_HZ := 30.0
const NEAR_ONLY := 0.1               ## depth of field up to this much only takes the weapon out of focus while aiming, see WeaponRig
const LOOK := {
	&"tactical": {grade = 0.0, grain_color = 0.12, speed = 0.65, up = 1.9, down = 0.62},
	&"cinematic": {grade = 1.0, grain_color = 0.10, speed = 0.5, up = 2.1, down = 0.55},
	&"bodycam": {grade = 0.3, grain_color = 0.55, speed = 1.7, up = 2.6, down = 0.42},
}
var attributes := CameraAttributesPractical.new()
var _cam: Camera3D
var _p: Player
var _rect: ColorRect
var _mat: ShaderMaterial
var _burn: SubViewport
var _s := {}                         ## settings, already reduced to 0 where they do not apply
var _hurt := 0.0; var _death := 0.0; var _dying := false; var _jolt := 0.0
var _hold := 0.0; var _flash := 0.0; var _flash_peak := 0.0; var _fade := 1.0; var _after := 0.0; var _after_time := 1.0; var _rise := 0.0
var _focus := 6.0; var _focus_goal := 6.0; var _tick := 0
var _clock := 0.0
var _heart := 0.0
var _grain_frame := -1

func _init() -> void: layer = 1

func bind(cam: Camera3D, player: Player = null) -> void:
	_cam = cam; _p = player
	if _rect == null: _build()
	if player:
		var world := cam.get_world_3d().camera_attributes  # keep the exposure the map was lit for
		if world: attributes.exposure_multiplier = world.exposure_multiplier; attributes.exposure_sensitivity = world.exposure_sensitivity
		cam.attributes = attributes
	if not Settings.changed.is_connected(_on_setting): Settings.changed.connect(_on_setting)
	if player and not Events.flash_detonated.is_connected(_on_flash): Events.flash_detonated.connect(_on_flash)
	_read_settings(); set_process(player == null)

func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_setting): Settings.changed.disconnect(_on_setting)
	if Events.flash_detonated.is_connected(_on_flash): Events.flash_detonated.disconnect(_on_flash)

func _build() -> void:
	_rect = ColorRect.new(); _rect.name = "Image"; _rect.set_anchors_preset(Control.PRESET_FULL_RECT); _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/post_lens.gdshader"); _rect.material = _mat; _rect.visible = false; add_child(_rect)
	_mat.set_shader_parameter(&"speckle", ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, Crypto.new().generate_random_bytes(256 * 256 * 3))))

func _on_setting(key: StringName, _v: Variant) -> void:
	if key.begins_with("camera/") or key in [&"graphics/post", &"graphics/brightness", &"graphics/gamma", &"access/reduced_motion", &"access/reduced_flash"]: _read_settings()

func _read_settings() -> void:
	var on := 0.0 if Settings.get_value(&"graphics/post") == "off" else 1.0; var full: bool = Settings.get_value(&"graphics/post") == "high"
	var calm: bool = Settings.get_value(&"access/reduced_motion")
	for k: String in ["grain", "chromatic", "distortion", "vignette", "dof", "motion_blur"]: _s[k] = float(Settings.get_value(StringName("camera/" + k))) * on
	if calm: _s.motion_blur = 0.0
	_s.adapt = float(Settings.get_value(&"camera/exposure_adapt")); _s.look = LOOK[StringName(Settings.get_value(&"camera/profile"))]
	_s.soft_flash = Settings.get_value(&"access/reduced_flash"); _s.calm = calm
	_put(&"grain", _s.grain); _put(&"grain_color", _s.look.grain_color); _put(&"chroma", _s.chromatic); _put(&"vignette", _s.vignette); _put(&"grade", _s.look.grade * on); _put(&"taps", 11 if full else 7)
	_put(&"brightness", Settings.get_value(&"graphics/brightness")); _put(&"gamma", Settings.get_value(&"graphics/gamma"))
	if _s.distortion <= 0.0: _put(&"lens", 0.0)
	if _s.motion_blur <= 0.0: _put(&"shutter", Vector3.ZERO)
	_exposure()

var _sent := {}
func _put(u: StringName, v: Variant) -> void:
	if _sent.get(u) == v: return
	_sent[u] = v; _mat.set_shader_parameter(u, v)

# ---------------------------------------------------------------- lens
## Factor by which the rendered view must be wider so that distortion leaves the centre at its size.
## `t` is the tangent of the wanted horizontal half angle at 16:9.
func lens_compensation(t: float) -> float:
	var d: float = _s.get("distortion", 0.0)
	if d <= 0.0: return 1.0
	var k := 1.0
	for i in 3: var a := _corner(t * k) * d * 0.8; k = minf(tan(a) / a, 1.6)
	return k
func _corner(t: float) -> float: return atan(t * sqrt(1.0 + 81.0 / 256.0))

## Where a point given by Camera3D.unproject_position appears after the lens. Markers drawn over the
## picture need this while distortion is on.
func lens_point(at: Vector2) -> Vector2:
	var a: float = _sent.get(&"lens", 0.0)
	if a <= 0.0: return at
	var size := get_viewport().get_visible_rect().size; var half := size * 0.5; var q := at - half; var r := q.length() / half.length()
	return at if r < 0.0005 else half + q * (atan(r * tan(a)) / (a * r))

# ---------------------------------------------------------------- exposure and focus
func _exposure() -> void:
	var a: float = _s.adapt; attributes.auto_exposure_enabled = a > 0.0
	if a <= 0.0: return
	var look: Dictionary = _s.look; var up := lerpf(1.0, look.up, a); var down := lerpf(1.0, look.down, a)
	# Exposure is METER / luminance, held inside [down, up]. Outside of it dark stays dark and bright stays bright.
	attributes.auto_exposure_scale = METER; attributes.auto_exposure_speed = look.speed
	attributes.auto_exposure_min_sensitivity = METER / up * 800.0; attributes.auto_exposure_max_sensitivity = METER / down * 800.0

func _focus_on(delta: float) -> void:
	var s: float = _s.dof; attributes.dof_blur_far_enabled = s > NEAR_ONLY
	if s <= NEAR_ONLY: return
	_tick += 1
	if _tick % 3 == 0:
		var from := _cam.global_position; var q := PhysicsRayQueryParameters3D.create(from, from - _cam.global_basis.z * 40.0, Layers.BULLET)
		if _p: q.exclude = _p.ray_exclusions()
		var r := _cam.get_world_3d().direct_space_state.intersect_ray(q); _focus_goal = from.distance_to(r.position) if not r.is_empty() else 40.0
	_focus = exp(lerpf(log(maxf(_focus, 0.3)), log(maxf(_focus_goal, 0.3)), 1.0 - exp(-delta * 7.0)))
	attributes.dof_blur_far_distance = _focus * 1.35 + 0.9; attributes.dof_blur_far_transition = _focus * 1.6 + 2.0; attributes.dof_blur_amount = 0.02 + 0.085 * s

# ---------------------------------------------------------------- body
func hit(amount: float) -> void: _jolt = minf(_jolt + amount * 0.008, 0.45)
func die() -> void: _dying = true

func _on_flash(at: Vector3, radius: float, _by: Node) -> void:
	if _p == null or not _p.alive: return
	var eye := _cam.global_position; var away := at - eye; var far := away.length(); var reach := maxf(radius, 1.0) * 1.6
	if far > minf(reach, FLASH_REACH * 1.6): return
	var q := PhysicsRayQueryParameters3D.create(eye, at, Layers.SIGHT); q.exclude = _p.ray_exclusions()
	var r := _cam.get_world_3d().direct_space_state.intersect_ray(q)
	var direct := 1.0 if r.is_empty() or (r.position as Vector3).distance_to(at) < 0.35 else 0.0
	var facing := (-_cam.global_basis.z).dot(away / maxf(far, 0.01))
	var power := 1.0 - smoothstep(0.35, 1.0, far / reach)
	# Looking straight into it blinds; with the back turned or around a corner only the lit walls dazzle.
	var i := power * (lerpf(0.30, 1.0, smoothstep(-0.2, 0.75, facing)) if direct > 0.0 else 0.10)
	if i < 0.04: return
	blind(i, _cam.unproject_position(at) / _cam.get_viewport().get_visible_rect().size if direct > 0.0 and facing > 0.1 else Vector2(0.5, 0.5))
	AudioDirector.deafen(1.0 + 4.0 * power)

## strength 0..1: whiteout, then an afterimage that takes several times as long to fade.
func blind(strength: float, at := Vector2(0.5, 0.5)) -> void:
	_flash_peak = clampf(strength * 1.6, 0.0, 1.0); _hold = 1.5 * strength * strength; _fade = 0.25 + 1.15 * strength; _rise = 0.0
	_after = clampf(strength * 1.25, 0.0, 1.0); _after_time = 1.6 + 5.0 * strength
	if _s.soft_flash: _flash_peak = minf(_flash_peak, 0.94)
	_put(&"after_at", at); _put(&"flash_color", Vector3(0.115, 0.115, 0.11) if _s.soft_flash else Vector3(1.0, 0.99, 0.965))
	_capture()

## Keeps one small copy of the last frame without reading it back from the GPU.
func _capture() -> void:
	if DisplayServer.get_name() == "headless": return
	if _burn == null:
		_burn = SubViewport.new(); _burn.size = Vector2i(480, 270); _burn.disable_3d = true; _burn.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		var t := TextureRect.new(); t.texture = get_viewport().get_texture(); t.set_anchors_preset(Control.PRESET_FULL_RECT); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_burn.add_child(t); add_child(_burn); _mat.set_shader_parameter(&"burn", _burn.get_texture())
	_burn.render_target_update_mode = SubViewport.UPDATE_ONCE

# ---------------------------------------------------------------- one frame
func _process(delta: float) -> void: update(delta)

func update(delta: float) -> void:
	if _cam == null: return
	_clock += delta
	_wounds(delta); _dazzle(delta)
	if _p: _focus_on(delta)
	var size := get_viewport().get_visible_rect().size; var asp := size.x / maxf(size.y, 1.0); var tv := tan(deg_to_rad(_cam.fov) * 0.5)
	_put(&"tan_half", Vector2(tv * asp, tv)); _put(&"aspect", asp)
	if _s.distortion > 0.0: _put(&"lens", atan(tv * sqrt(1.0 + asp * asp)) * float(_s.distortion) * 0.8)
	if _s.motion_blur > 0.0: _shutter()
	if _s.grain > 0.0:
		_regrain(); _put(&"grain_size", maxf(get_viewport().get_texture().get_size().y / 1080.0 * 1.35, 1.0))
	_rect.visible = _s.grain > 0.0 or _s.chromatic > 0.0 or _s.vignette > 0.0 or _s.distortion > 0.0 or _s.motion_blur > 0.0 or _sent[&"grade"] > 0.0 or _sent[&"brightness"] != 1.0 or _sent[&"gamma"] != 1.0 \
		or float(_sent.get(&"hurt", 0.0)) > 0.0 or _death > 0.0 or _flash > 0.0 or _after > 0.0

## New grain at a fixed rate, whatever the frame rate, like frames of film.
func _regrain() -> void:
	var n := int(_clock * GRAIN_HZ)
	if n == _grain_frame: return
	_grain_frame = n; _mat.set_shader_parameter(&"grain_shift", Vector4(randf(), randf(), randf(), randf()) * 256.0)

func _shutter() -> void:
	if _p == null: return
	_put(&"shutter", _p.rig.angular_velocity * SHUTTER * float(_s.motion_blur))
	var w := _p.weapons.current
	if w == null: _put(&"held_width", 0.001); return
	var a := clampf(_p.weapons.aim_fraction, 0.0, 1.0); var grip := w.hip_position.lerp(Vector3(0, -0.10, -0.34), a); var tip := grip + Vector3(0, lerpf(0.05, 0.09, a), -w.length_m * 0.6)
	var g := _on_screen(grip + Vector3(0.05 * (1.0 - a), -0.10, 0.12)); var t := _on_screen(tip)
	_put(&"held", Vector4(g.x, g.y, t.x, t.y)); _put(&"held_width", lerpf(0.20, 0.17, a))

func _on_screen(v: Vector3) -> Vector2:
	var th: Vector2 = _sent[&"tan_half"]; var d := maxf(-v.z, 0.12); return Vector2(v.x / (d * th.x), -v.y / (d * th.y)) * 0.5 + Vector2(0.5, 0.5)

func _wounds(delta: float) -> void:
	if _p == null: return
	_heart = fmod(_heart + delta * lerpf(1.2, 1.9, _hurt), 1.0); _jolt = maxf(_jolt - delta * 0.8, 0.0)
	var goal := clampf(1.0 - _p.health / Player.LOW_HEALTH, 0.0, 1.0); _hurt = lerpf(_hurt, goal, 1.0 - exp(-delta * 3.0))
	if _hurt < 0.004 and goal == 0.0: _hurt = 0.0
	var beat := 0.0 if _s.calm else exp(-pow((_heart - 0.12) * 9.0, 2.0)) * 0.10 * _hurt
	_put(&"hurt", clampf(_hurt * 0.9 + beat + _jolt, 0.0, 1.0) if _hurt + _jolt > 0.004 else 0.0)
	if _dying: _death = minf(_death + delta / 2.4, 1.0); _put(&"death", smoothstep(0.0, 1.0, _death))

func _dazzle(delta: float) -> void:
	if _flash_peak > 0.0 and (_hold > 0.0 or _rise < 1.0 or _flash > 0.0):
		_rise = minf(_rise + delta / (0.22 if _s.soft_flash else 0.02), 1.0)
		if _rise < 1.0: _flash = maxf(_flash, _flash_peak * _rise)
		elif _hold > 0.0: _hold -= delta; _flash = _flash_peak
		else:
			_flash *= exp(-delta * 2.2 / _fade); _flash = maxf(_flash - delta * 0.05, 0.0)
			if _flash < 0.004: _flash = 0.0; _flash_peak = 0.0; _rise = 0.0
		_put(&"flash", _flash)
	if _after > 0.0:
		_after = maxf(_after - delta / _after_time * (0.35 + 0.65 * (1.0 - _flash)), 0.0); _put(&"after", smoothstep(0.0, 1.0, _after) * 0.9)
