extends Node
## Night, heavy rain, 23:40. tools/gd tool res://maps/residence/make_environment.gd
func run() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://maps/shaders/arch_night_sky.gdshader"); m.set_shader_parameter(&"noise", load("res://assets/textures/surf/mask_macro.webp"))
	var s := Sky.new(); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = s; e.background_energy_multiplier = 1.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.45, 0.55, 0.68); e.ambient_light_energy = 0.03; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.35; e.tonemap_agx_contrast = 1.18
	e.ssao_enabled = true; e.ssao_radius = 0.7; e.ssao_intensity = 1.6; e.ssao_power = 1.4; e.ssao_light_affect = 0.1; e.ssil_enabled = false        # bounce light is baked; saves about 1.2 ms
	e.ssr_enabled = true; e.ssr_max_steps = 56; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.3
	e.glow_enabled = true; e.glow_intensity = 0.32; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.2; e.glow_strength = 0.9
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(0.10, 0.13, 0.165); e.fog_light_energy = 0.75; e.fog_density = 0.0075; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = 0.0
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.006; e.volumetric_fog_anisotropy = 0.2; e.volumetric_fog_length = 40.0; e.volumetric_fog_sky_affect = 0.0       # rain mist, seen only in the light of the few lamps that have a `vol` in residence_fit.py; dark rooms stay as dark as without it
	e.set_meta(&"bake_sky", Color(0.55, 0.68, 0.88)); e.set_meta(&"bake_sky_energy", 0.15)       # sky light for the bake, a little stronger than the sky looks
	print(error_string(ResourceSaver.save(e, "res://maps/residence/environment.tres")))
