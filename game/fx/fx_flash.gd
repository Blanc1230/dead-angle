class_name FxFlash
extends Node3D
## Short light events: muzzle flashes, tracers and the flash device.
const FLASHES := 8
const TRACERS := 14
const TRACER_SPEED := 330.0           ## slower than a bullet, so that a frame or two can show it
const TRACER_TAIL := 7.0
var particles: FxParticles
var _flash: Array[MeshInstance3D] = []
var _flash_age := PackedFloat32Array()
var _power := PackedFloat32Array()
var _fp: Array[bool] = []
var _lights: Array[OmniLight3D] = []
var _light_age := PackedFloat32Array()
var _light_power := PackedFloat32Array()
var _tracers: Array[MeshInstance3D] = []
var _head := PackedFloat32Array()
var _len := PackedFloat32Array()
var _burst: OmniLight3D
var _burst_age := 10.0
var _burst_long := 0.3
var _burst_energy := 0.0
var _last_star := -1
var _i := 0
var _t := 0
var _mat_world: ShaderMaterial
var _mat_view: ShaderMaterial
var _busy := false

func _init() -> void:
	name = "Flash"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var mesh := _planes()
	_mat_world = _mat(1.0); _mat_view = _mat(0.35)
	for i in FLASHES:
		var m := _instance(mesh, _mat_world); m.extra_cull_margin = 0.6; _flash.append(m); _flash_age.append(1.0); _power.append(0.0); _fp.append(false)
	for i in 3: _lights.append(_omni()); _light_age.append(1.0); _light_power.append(0.0)
	var q := QuadMesh.new(); q.size = Vector2.ONE; var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/fx_tracer.gdshader")
	for i in TRACERS: var m := _instance(q, tm); m.extra_cull_margin = 200.0; _tracers.append(m); _head.append(0.0); _len.append(0.0)
	_burst = _omni(); _burst.omni_range = 16.0; _burst.light_color = Color(0.93, 0.96, 1.0); set_process(false)

func _mat(clip: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/fx_flash.gdshader"); m.set_shader_parameter(&"atlas", load("res://fx/tex/flash.png")); m.set_shader_parameter(&"clip", clip); m.render_priority = 6; return m
func _instance(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(m); return m
func _omni() -> OmniLight3D:
	var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = false; l.light_bake_mode = Light3D.BAKE_DISABLED; l.omni_range = 6.5; l.omni_attenuation = 1.4; l.light_color = Color(1.0, 0.80, 0.57); l.light_size = 0.05; l.light_volumetric_fog_energy = 0.0; add_child(l); return l       # haze gathers its light over many frames and would go on glowing after the flash
static func _planes() -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()
	for k in 3:
		var b := v.size()
		for c: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]: v.append(Vector3(c.x, c.y, 0)); uv.append(Vector2(c.x + 0.5, 0.5 - c.y)); u2.append(Vector2(k, 0))
		ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func muzzle(xf: Transform3D, suppressed: bool, first_person: bool, calm: bool) -> void:
	var i := _i; _i = (_i + 1) % FLASHES; var m := _flash[i]; var star := randi() % 8
	if star == _last_star: star = (star + 3) % 8
	_last_star = star; var p := randf_range(0.65, 1.15) * (0.55 if calm else 1.0)
	if suppressed: p *= 0.10
	m.material_override = _mat_view if first_person else _mat_world; m.transform = xf.orthonormalized(); m.set_instance_shader_parameter(&"look", Vector4(star, randi() % 8, randf() * TAU, p * (4.2 if first_person else 7.0))); m.set_instance_shader_parameter(&"dims", Vector2(randf_range(0.17, 0.30), randf_range(0.26, 0.46)) * (0.35 if suppressed else 1.0) * (0.50 if first_person else 1.0))
	m.visible = true; _flash_age[i] = 0.0; _power[i] = p; _fp[i] = first_person; set_process(true)
	if not suppressed or p > 0.09:
		var li := _i % _lights.size(); var l := _lights[li]; l.position = xf.origin - xf.basis.z * (0.12 if first_person else 0.18) + Vector3.UP * 0.03; l.light_energy = 0.0; _light_power[li] = (2.3 if not suppressed else 0.08) * randf_range(0.8, 1.2) * (0.45 if calm else 1.0); _light_age[li] = 0.0; l.light_energy = _light_power[li]; l.visible = true

func tracer(from: Vector3, to: Vector3) -> void:
	var d := to - from; var l := d.length()
	if l < 4.0: return
	var i := _t; _t = (_t + 1) % TRACERS; var m := _tracers[i]; var z := -d / l; m.transform = Transform3D(MeshKit.frame(z), from); _head[i] = 6.0 - TRACER_SPEED * minf(get_process_delta_time(), 0.02); _len[i] = minf(l, 90.0)
	m.set_instance_shader_parameter(&"head", 6.0); m.set_instance_shader_parameter(&"total", _len[i]); m.set_instance_shader_parameter(&"power", randf_range(0.5, 0.95)); m.visible = true; set_process(true)

func burst(at: Vector3, calm: bool) -> void:
	_burst.position = at + Vector3.UP * 0.12; _burst_energy = 5.0 if calm else 46.0; _burst_long = 0.75 if calm else 0.26; _burst_age = 0.0; _burst.light_energy = 0.0 if calm else _burst_energy; _burst.visible = true; set_process(true)
	if not calm:
		var i := _i; _i = (_i + 1) % FLASHES; var m := _flash[i]; m.material_override = _mat_world; m.transform = Transform3D(Basis.IDENTITY, at); m.set_instance_shader_parameter(&"look", Vector4(randi() % 8, 0, randf() * TAU, 40.0)); m.set_instance_shader_parameter(&"dims", Vector2(1.1, 0.01)); m.visible = true; _flash_age[i] = 0.0; _power[i] = 6.0

func _process(delta: float) -> void:
	var busy := false
	for i in FLASHES:
		if not _flash[i].visible: continue
		_flash_age[i] += delta
		if _flash_age[i] > 0.028 and _flash_age[i] > delta * 1.5: _flash[i].visible = false
		else: busy = true
	for i in _lights.size():
		if not _lights[i].visible: continue
		_light_age[i] += delta; var f := 1.0 - _light_age[i] / 0.045
		if f <= 0.0 and _light_age[i] > delta * 1.5: _lights[i].visible = false
		else: _lights[i].light_energy = _light_power[i] * maxf(f, 0.25); busy = true
	for i in TRACERS:
		if not _tracers[i].visible: continue
		_head[i] += TRACER_SPEED * delta
		if _head[i] > _len[i] + TRACER_TAIL: _tracers[i].visible = false
		else: _tracers[i].set_instance_shader_parameter(&"head", _head[i]); busy = true
	if _burst.visible:
		_burst_age += delta; var x := _burst_age / _burst_long
		if x >= 1.0: _burst.visible = false
		else: _burst.light_energy = _burst_energy * (pow(1.0 - x, 2.2) if _burst_long < 0.5 else sin(x * PI)); busy = true
	if not busy: set_process(false)
func clear() -> void:
	for m in _flash + _tracers: m.visible = false
	for l in _lights: l.visible = false
	_burst.visible = false
