class_name RainSystem
extends Node3D
## Heavy exterior rain. Place one per map. A height map of everything under open sky (one ray per cell, made while
## loading or stored by the map builder) keeps it out of every room, porch and passage.
@export var bounds := AABB(Vector3(-20, -2, -20), Vector3(40, 14, 40))   ## world region that can see the sky
@export_range(0.08, 0.5) var cell := 0.16
@export_range(0.0, 1.0) var intensity := 1.0: set = set_intensity
@export var wind := Vector2(0.7, 0.25)
@export var ambient := Color(0.105, 0.13, 0.175)       ## what drops look like away from lamps
@export var occlusion: Image                            ## FORMAT_RF, optional result of bake()
@export var wet_materials: Array[ShaderMaterial] = []   ## rain_wet_ground materials that need the shelter map
signal ready_to_fall
var _drops: GPUParticles3D
var _splash: GPUParticles3D
var _sheets: MeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _tex: ImageTexture
var _open := PackedByteArray()        ## coarse 2 m grid: 1 where some sky is visible
var _open_size := Vector2i.ZERO
var _check := 0.0
var bake_ms := 0.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; top_level = true; global_transform = Transform3D.IDENTITY
	if DisplayServer.get_name() == "headless": set_process(false); return
	_build(); visible = false; set_process(false); Settings.changed.connect(func(k: StringName, _v: Variant) -> void: if String(k).begins_with("graphics/"): set_intensity(intensity))
	if occlusion == null:
		for i in 2: await get_tree().physics_frame
		var t := Time.get_ticks_usec(); occlusion = await _bake_sliced(); bake_ms = (Time.get_ticks_usec() - t) / 1000.0
	_apply_occlusion(); _quality(); set_intensity(intensity); visible = true; set_process(true); ready_to_fall.emit()

# ---------------------------------------------------------------- shelter map
func _grid() -> Vector2i: return Vector2i(ceili(bounds.size.x / cell), ceili(bounds.size.z / cell))
func _ray_row(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, z: int, w: int, out: PackedFloat32Array) -> void:
	for x in w:
		var p := Vector3(bounds.position.x + (x + 0.5) * cell, bounds.end.y, bounds.position.z + (z + 0.5) * cell); q.from = p; q.to = Vector3(p.x, bounds.position.y - 3.0, p.z); var h := space.intersect_ray(q); out[z * w + x] = h.position.y if not h.is_empty() else -500.0
## Call from a map build script inside a physics frame to store the map in the scene and save loading time.
func bake() -> Image:
	var g := _grid(); var a := PackedFloat32Array(); a.resize(g.x * g.y); var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = Layers.WORLD | Layers.GLASS
	for z in g.y: _ray_row(get_world_3d().direct_space_state, q, z, g.x, a)
	occlusion = Image.create_from_data(g.x, g.y, false, Image.FORMAT_RF, a.to_byte_array()); return occlusion
func _bake_sliced() -> Image:
	var g := _grid(); var a := PackedFloat32Array(); a.resize(g.x * g.y); var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = Layers.WORLD | Layers.GLASS; var t := Time.get_ticks_usec()
	for z in g.y:
		_ray_row(get_world_3d().direct_space_state, q, z, g.x, a)
		if Time.get_ticks_usec() - t > 6000: await get_tree().physics_frame; t = Time.get_ticks_usec()
	return Image.create_from_data(g.x, g.y, false, Image.FORMAT_RF, a.to_byte_array())
func _apply_occlusion() -> void:
	_tex = ImageTexture.create_from_image(occlusion); var rect := Vector4(bounds.position.x, bounds.position.z, occlusion.get_width() * cell, occlusion.get_height() * cell)
	for m: ShaderMaterial in _mats + wet_materials: m.set_shader_parameter(&"sky_height", _tex); m.set_shader_parameter(&"sky_rect", rect)
	for m in wet_materials: m.set_shader_parameter(&"sheltered", true)
	_open_size = Vector2i(ceili(rect.z / 2.0), ceili(rect.w / 2.0)); _open.resize(_open_size.x * _open_size.y); _open.fill(0); var step := maxi(1, int(0.5 / cell))
	for y in range(0, occlusion.get_height(), step):
		for x in range(0, occlusion.get_width(), step):
			if occlusion.get_pixel(x, y).r < bounds.position.y + 3.2: _open[int(y * cell / 2.0) * _open_size.x + int(x * cell / 2.0)] = 1
## True when rain reaches this point.
func is_exposed(p: Vector3) -> bool:
	if occlusion == null: return false
	var c := Vector2i(int((p.x - bounds.position.x) / cell), int((p.z - bounds.position.z) / cell))
	return c.x >= 0 and c.y >= 0 and c.x < occlusion.get_width() and c.y < occlusion.get_height() and p.y >= occlusion.get_pixelv(c).r - 0.05
func _sky_near(p: Vector3, r: float) -> bool:
	var c := Vector2i(int((p.x - bounds.position.x) / 2.0), int((p.z - bounds.position.z) / 2.0)); var k := ceili(r / 2.0)
	for y in range(maxi(c.y - k, 0), mini(c.y + k + 1, _open_size.y)):
		for x in range(maxi(c.x - k, 0), mini(c.x + k + 1, _open_size.x)):
			if _open[y * _open_size.x + x]: return true
	return false

# ---------------------------------------------------------------- visuals
func _mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); _mats.append(m); return m
func _emitter(n: String, amount: int, life: float, sim: String, draw: String, reach: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.name = n; p.amount = amount; p.lifetime = life; p.fixed_fps = 0; p.interpolate = false; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.process_material = _mat(sim); var q := QuadMesh.new(); q.size = Vector2.ONE; p.draw_pass_1 = q; p.material_override = _mat(draw); p.visibility_aabb = AABB(Vector3(-reach, -9, -reach), Vector3(reach * 2, 18, reach * 2)); add_child(p); return p
func _build() -> void:
	_drops = _emitter("Drops", 14000, 600.0, "rain_drops_sim", "rain_drops", 14.0); _drops.explosiveness = 1.0
	_splash = _emitter("Splashes", 1600, 0.30, "rain_splash_sim", "rain_splash", 10.0); (_splash.material_override as ShaderMaterial).set_shader_parameter(&"frames", load("res://fx/tex/rain_splash.png"))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var b := 0
	for k in 2:
		var r: float = [13.0, 21.0][k]
		for i in 33:
			for v in 2: st.set_uv(Vector2(i / 32.0, 1 - v)); st.set_uv2(Vector2(k, 0)); st.add_vertex(Vector3(cos(TAU * i / 32.0) * r, -7.0 + v * 15.0, sin(TAU * i / 32.0) * r))
			if i < 32: for o: int in [0, 1, 2, 1, 3, 2]: st.add_index(b + i * 2 + o)
		b += 66
	_sheets = MeshInstance3D.new(); _sheets.name = "Sheets"; _sheets.mesh = st.commit(); _sheets.material_override = _mat("rain_sheet"); (_sheets.material_override as ShaderMaterial).set_shader_parameter(&"streaks", load("res://fx/tex/rain_sheet.png")); _sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_sheets)
	for m in _mats: m.set_shader_parameter(&"ambient", ambient); m.set_shader_parameter(&"wind", Vector3(wind.x, 0, wind.y))
func _quality() -> void:
	var q := clampi(Settings.level(&"graphics/effects"), 0, 3); _drops.amount_ratio = [0.3, 0.55, 0.85, 1.0][q] * lerpf(0.25, 1.0, intensity); _splash.amount_ratio = [0.25, 0.5, 0.85, 1.0][q] * intensity
## MetalFX and TAA average what they saw in a place over several pictures, and a falling drop is nowhere for more than one: on every preset
## but Low the heavy rain had vanished (0.03 % of the pixels moved, 6 % without them). So each drop starts brighter and more solid.
const AVERAGED_OPACITY := 1.65
const AVERAGED_LIGHT := 5.0             ## only for what falls: a splash stays in its place long enough to be seen
const FSR_OPACITY := 1.3               ## FSR 2 shows transparent things of the newest picture at full strength and needs far less
const FSR_LIGHT := 2.2
func _boost() -> Vector2:
	var u: String = Settings.get_value(&"graphics/upscaler")
	if u == "fsr2": return Vector2(FSR_OPACITY, FSR_LIGHT)
	return Vector2(AVERAGED_OPACITY, AVERAGED_LIGHT) if u == "metalfx_temporal" or Settings.get_value(&"graphics/aa") == "taa" else Vector2.ONE
func set_intensity(v: float) -> void:
	intensity = clampf(v, 0.0, 1.0)
	for m in wet_materials: m.set_shader_parameter(&"rain", intensity)
	if _drops == null: return
	var more := _boost(); var solid := more.x; var light := ambient * more.y; light.a = 1.0
	(_drops.material_override as ShaderMaterial).set_shader_parameter(&"opacity", 0.60 * solid * lerpf(0.5, 1.0, intensity)); (_sheets.material_override as ShaderMaterial).set_shader_parameter(&"opacity", 0.30 * lerpf(1.0, solid, 0.7) * intensity)
	(_drops.material_override as ShaderMaterial).set_shader_parameter(&"ambient", light)
	_quality()
func _process(delta: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var p := c.global_position; _check -= delta
	if _check <= 0.0: _check = 0.4; visible = intensity > 0.0 and _sky_near(p, 22.0)
	if not visible: return
	for n: Node3D in [_drops, _splash, _sheets]: n.global_position = p
	for m: Material in [_drops.process_material, _splash.process_material]: (m as ShaderMaterial).set_shader_parameter(&"centre", p)

## Material for a window pane in the rain, ready for BreakableGlass.pane_material.
static func window_material(amount := 0.8) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/glass_rain.gdshader"); m.set_shader_parameter(&"amount", amount)
	for k: Array in [[&"drops", "rain_drops"], [&"trails", "rain_trails"], [&"grime", "puff_noise"], [&"crack_map", "crack"]]: m.set_shader_parameter(k[0], load("res://fx/tex/%s.png" % k[1]))
	return m
## Soaked paving. Pass textures of the dry surface; add the result to wet_materials.
static func ground_material(albedo: Texture2D = null, normal_map: Texture2D = null, rough: Texture2D = null, tint := Color(0.34, 0.33, 0.32)) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/rain_wet_ground.gdshader"); m.set_shader_parameter(&"tint", tint); m.set_shader_parameter(&"ripple_tex", load("res://fx/tex/rain_ripple.png")); m.set_shader_parameter(&"noise_tex", load("res://fx/tex/puff_noise.png"))
	if albedo: m.set_shader_parameter(&"albedo_tex", albedo)
	if normal_map: m.set_shader_parameter(&"normal_tex", normal_map)
	if rough: m.set_shader_parameter(&"rough_tex", rough)
	return m
