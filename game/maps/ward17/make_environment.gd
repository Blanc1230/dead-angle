extends Node
## WARD 17 at 04:17, overcast, first grey before dawn: environment and the materials only this building uses.
## tools/gd tool res://maps/ward17/make_environment.gd
const MAT := "res://maps/ward17/mat/"
func run() -> void:
	var sm := (load("res://materials/sky/sky_predawn.tres") as Sky).sky_material.duplicate() as ShaderMaterial; sm.set_shader_parameter(&"energy", 0.42); sm.set_shader_parameter(&"saturation", 0.62); sm.set_shader_parameter(&"tint", Color(0.78, 0.92, 1.0)); sm.set_shader_parameter(&"haze_color", Vector3(0.115, 0.145, 0.175)); sm.set_shader_parameter(&"haze_sun", Vector3(0.115, 0.145, 0.175))
	var s := Sky.new(); s.sky_material = sm; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = s; e.background_energy_multiplier = 1.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.62, 0.66); e.ambient_light_energy = 0.05; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.35; e.tonemap_agx_contrast = 1.18
	e.ssao_enabled = true; e.ssao_radius = 0.7; e.ssao_intensity = 1.7; e.ssao_power = 1.4; e.ssao_light_affect = 0.12; e.ssil_enabled = false
	e.ssr_enabled = true; e.ssr_max_steps = 56; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.3
	e.glow_enabled = true; e.glow_intensity = 0.28; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.4; e.glow_strength = 0.9
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(0.30, 0.36, 0.38); e.fog_light_energy = 0.22; e.fog_density = 0.006; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = 0.0
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.006; e.volumetric_fog_anisotropy = 0.2; e.volumetric_fog_length = 40.0; e.volumetric_fog_sky_affect = 0.0       # dust in the light of the few lamps that have a `vol` in ward17_fit.py; dark rooms stay as dark as without it
	e.set_meta(&"bake_sky", Color(0.52, 0.68, 0.92)); e.set_meta(&"bake_sky_energy", 0.2)
	print(error_string(ResourceSaver.save(e, "res://maps/ward17/environment.tres")))
	DirAccess.make_dir_recursive_absolute(MAT)
	_std("skirting", Color(0.105, 0.125, 0.11), 0.42); _std("rail", Color(0.30, 0.40, 0.36), 0.46); _std("bumper", Color(0.47, 0.47, 0.42), 0.5); _std("red", Color(0.42, 0.05, 0.035), 0.42); _std("beacon", Color(0.02, 0.05, 0.16), 0.12); _std("frost", Color(0.42, 0.47, 0.48), 0.55); _std("amber", Color(0.42, 0.16, 0.03), 0.16)
	var land := ShaderMaterial.new(); land.shader = load("res://maps/ward17/land.gdshader"); _save(land, "ground")
	var lb := _std("labels", Color.WHITE, 0.85, false); lb.albedo_texture = load("res://maps/ward17/tex/labels.png"); lb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; _save(lb, "labels")
	_dup("res://materials/asphalt_wet.tres", "asphalt", {wetness = 0.38, puddles = 0.30, rain = 0.0}); _dup("res://materials/metal_painted_white.tres", "van", {tint = Color(0.80, 0.79, 0.74)})
	_dup("res://materials/vinyl_ward.tres", "patch", {tint = Color(0.70, 0.78, 0.76), cell = Vector2(40, 40), scratches = 0.5}); _dup("res://materials/vinyl_ward.tres", "patch_b", {tint = Color(0.72, 0.68, 0.56), cell = Vector2(40, 40), scratches = 0.6})
	_dup("res://materials/terrazzo.tres", "terrazzo", {tint = Color(0.66, 0.64, 0.585), macro_tone = 0.13, macro_rough = 0.24, grime = 0.4, scratches = 0.45, rough_scale = 0.85})
	_dup("res://materials/vinyl_ward.tres", "vinyl", {rough_scale = 0.66, macro_rough = 0.34, macro_tone = 0.12}); _dup("res://materials/vinyl_ward.tres", "vinyl_theatre", {tint = Color(0.47, 0.52, 0.50), rough_scale = 0.6, macro_rough = 0.3, cell = Vector2(1.6, 30)})
	var hz := StandardMaterial3D.new(); hz.albedo_texture = _stripes(); hz.roughness = 0.5; hz.uv1_scale = Vector3(2.5, 2.5, 1); _save(hz, "hazard")

func _std(n: String, c: Color, r: float, save := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r
	if save: _save(m, n)
	return m
func _dup(from: String, n: String, p: Dictionary) -> void:
	var m := (load(from) as ShaderMaterial).duplicate() as ShaderMaterial
	for k: String in p: m.set_shader_parameter(k, p[k])
	_save(m, n)
func _stripes() -> ImageTexture:
	var im := Image.create(64, 64, true, Image.FORMAT_RGB8); var r := RandomNumberGenerator.new(); r.seed = 2
	for y in 64: for x in 64: var on := fposmod((x + y) / 64.0, 1.0) < 0.5; var w := 1.0 - 0.22 * r.randf(); im.set_pixel(x, y, (Color(0.52, 0.36, 0.04) if on else Color(0.035, 0.035, 0.032)) * w)
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func _save(m: Material, n: String) -> void:
	m.resource_name = "w17_" + n; var err := ResourceSaver.save(m, MAT + "w17_%s.tres" % n)
	if err != OK: push_error("%s %s" % [n, error_string(err)])
