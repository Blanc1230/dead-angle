extends Node
## Closed industrial hall under artificial light. tools/gd tool res://maps/training/make_environment.gd
func run() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.006, 0.008, 0.011); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.66, 0.70); e.ambient_light_energy = 0.02; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; e.tonemap_agx_contrast = 1.15
	e.ssao_enabled = true; e.ssao_radius = 0.7; e.ssao_intensity = 1.6; e.ssao_power = 1.4; e.ssao_light_affect = 0.1; e.ssr_enabled = true; e.ssr_max_steps = 40; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.3
	e.glow_enabled = true; e.glow_intensity = 0.32; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.2; e.glow_strength = 0.9
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(0.20, 0.21, 0.20); e.fog_light_energy = 0.35; e.fog_density = 0.006; e.fog_sky_affect = 0.0       # dust in a big room
	e.set_meta(&"bake_sky", Color(0.5, 0.6, 0.75)); e.set_meta(&"bake_sky_energy", 0.0)
	print(error_string(ResourceSaver.save(e, "res://maps/training/environment.tres")))
