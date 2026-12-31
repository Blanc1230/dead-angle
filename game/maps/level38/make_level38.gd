extends Node
## Materials that belong to this building only, and its environment. tools/gd tool res://maps/level38/make_level38.gd [--only=l38_blind,...]
const DIR := "res://maps/level38/mat/"
const TEX := "res://assets/textures/surf/"
const HEADING := -9.0                 ## turns city, sky and sun: 37 degrees south of west
var _only := PackedStringArray()
func run() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): _only = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(DIR)
	_from("concrete_ceiling", "l38_fireproof", {tex_c = load(TEX + "mineral_fibre_c.webp"), tex_n = load(TEX + "mineral_fibre_n.webp"), tile = Vector2(0.42, 0.42), normal_scale = 1.7, detail_normal = 0.5, tint = Color(0.80, 0.78, 0.73), macro_tone = 0.12, grime = 0.3, dust = 0.0, rough_add = 0.15})
	_from("ceiling_tile", "l38_raised", {tex_c = load(TEX + "linoleum_c.webp"), tex_n = load(TEX + "linoleum_n.webp"), tile = Vector2(1.2, 1.2), joint = 0.0035, joint_color = Color(0.05, 0.05, 0.05), joint_depth = 0.6, joint_rough = 0.8, bevel = 0.0015, cell_tone = 0.05, cell_tilt = 0.004, tint = Color(0.72, 0.74, 0.76), rough_add = -0.12, grime = 0.15, dust = 0.1})
	var b := StandardMaterial3D.new(); b.albedo_color = Color(0.50, 0.47, 0.43); b.albedo_texture = load(TEX + "linen_c.webp"); b.normal_enabled = true; b.normal_texture = load(TEX + "linen_n.webp"); b.normal_scale = 0.4; b.uv1_scale = Vector3(2.2, 2.2, 1); b.roughness = 0.9; b.metallic_specular = 0.15; b.backlight_enabled = true; b.backlight = Color(0.52, 0.42, 0.30); b.set_meta(&"surface", &"fabric"); _save(b, "l38_blind")
	var g := {crack_map = load("res://fx/tex/crack.png"), grime = load("res://fx/tex/puff_noise.png")}
	_shader("l38_glass", "l38_glass", g); var c := g.duplicate(); c.flat_pane = true; c.absorb = 0.10; c.film = 0.8; _shader("l38_facade", "l38_glass", c)
	_shader("l38_frost", "l38_frost", g)
	var sh := StandardMaterial3D.new(); sh.cull_mode = BaseMaterial3D.CULL_DISABLED; _save(sh, "l38_shade")
	var tv := StandardMaterial3D.new(); tv.albedo_color = Color(0.02, 0.02, 0.02); tv.roughness = 0.18; tv.emission_enabled = true; tv.emission = Color.WHITE; tv.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; tv.emission_energy_multiplier = 1.1; tv.emission_texture = load("res://maps/level38/tex/l38_cctv.png"); tv.albedo_texture = tv.emission_texture; tv.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; _save(tv, "l38_cctv")       # what the security cameras see
	if _only.is_empty(): _environment()
func _from(src: String, n: String, p: Dictionary) -> void:
	var m := (load("res://materials/%s.tres" % src) as ShaderMaterial).duplicate() as ShaderMaterial
	for k: String in p: m.set_shader_parameter(k, p[k])
	_save(m, n)
func _shader(n: String, s: String, p: Dictionary) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://maps/level38/%s.gdshader" % s)
	for k: String in p: m.set_shader_parameter(k, p[k])
	_save(m, n)
func _save(m: Material, n: String) -> void:
	if not _only.is_empty() and not _only.has(n): return
	m.resource_name = n; print("SAVE ", n, " ", error_string(ResourceSaver.save(m, DIR + n + ".tres")))
func _environment() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = load("res://materials/sky/sky_dusk.tres"); e.sky_rotation = Vector3(0, deg_to_rad(HEADING), 0); e.background_energy_multiplier = 1.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.62, 0.68); e.ambient_light_energy = 0.03; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; e.tonemap_agx_contrast = 1.18
	e.ssao_enabled = true; e.ssao_radius = 0.7; e.ssao_intensity = 1.6; e.ssao_power = 1.4; e.ssao_light_affect = 0.08; e.ssil_enabled = false
	e.ssr_enabled = true; e.ssr_max_steps = 56; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.3
	e.glow_enabled = true; e.glow_intensity = 0.28; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.6; e.glow_strength = 0.9
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.002; e.volumetric_fog_anisotropy = 0.7; e.volumetric_fog_sky_affect = 0.0       # dust that only the low sun lights, and mostly for whoever looks towards it: with the back to the sun, and in rooms without any, the blacks stay
	print("SAVE environment ", error_string(ResourceSaver.save(e, "res://maps/level38/environment.tres")))
