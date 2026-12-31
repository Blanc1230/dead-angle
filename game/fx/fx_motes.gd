class_name FxMotes
extends GPUParticles3D
## Drifting indoor dust. Fades out in the open, where rain or wind would carry it off.
var _sim := ShaderMaterial.new()
var _draw := ShaderMaterial.new()
var _amount := 0.0
var _check := 0.0
var _inside := 1.0
func _init() -> void:
	name = "Motes"; amount = 420; lifetime = 600.0; fixed_fps = 0; interpolate = false; local_coords = false; explosiveness = 1.0; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sim.shader = load("res://shaders/fx_motes_sim.gdshader"); _draw.shader = load("res://shaders/fx_motes.gdshader"); process_material = _sim; var q := QuadMesh.new(); q.size = Vector2.ONE; draw_pass_1 = q; material_override = _draw; visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 6, 10)); visible = false
func set_quality(q: int) -> void: visible = q >= 1; emitting = visible; amount_ratio = [0.0, 0.45, 0.8, 1.0][q]
func follow(c: Camera3D) -> void:
	if not visible: return
	_check -= get_process_delta_time()
	if _check <= 0.0: _check = 0.3; var r: RoomVolume = Game.map.room_at(c.global_position) if Game.map else null; _inside = 0.0 if r and r.exterior else 1.0
	_amount = move_toward(_amount, _inside, get_process_delta_time() * 1.5); global_position = c.global_position; _sim.set_shader_parameter(&"centre", c.global_position); _draw.set_shader_parameter(&"amount", _amount * 0.36)
