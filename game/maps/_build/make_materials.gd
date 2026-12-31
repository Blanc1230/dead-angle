extends Node
## Writes the materials that belong to the building itself (game/materials/arch_*.tres).
func run() -> void:
	_led("arch_led_warm", Color(1.0, 0.80, 0.55), 9.0); _led("arch_led_neutral", Color(1.0, 0.96, 0.92), 7.0); _led("arch_led_dim", Color(1.0, 0.80, 0.55), 1.6)
	_led("arch_led_ready", Color(0.25, 1.0, 0.45), 2.2)
	if ResourceLoader.exists("res://maps/residence/tex/film_paused.png"):
		var f := StandardMaterial3D.new(); f.albedo_color = Color(0.01, 0.01, 0.01); f.roughness = 0.2; f.emission_enabled = true; f.emission_texture = load("res://maps/residence/tex/film_paused.png"); f.emission = Color.BLACK; f.emission_energy_multiplier = 2.4; _save(f, "arch_screen_paused")
	_std("arch_hob", Color(0.006, 0.006, 0.007), 0.06); _std("arch_sink_well", Color(0.03, 0.03, 0.03), 0.4, 0.6); _std("arch_lacquer_black", Color(0.006, 0.006, 0.0065), 0.09); _std("arch_ivory", Color(0.62, 0.59, 0.52), 0.22)
	_std("arch_pipe_red", Color(0.62, 0.17, 0.13), 0.2); _std("arch_pipe_copper", Color(0.80, 0.49, 0.36), 0.32, 1.0); _std("arch_pipe_canvas", Color(0.67, 0.65, 0.55), 0.9); _std("arch_pipe_foam", Color(0.27, 0.27, 0.28), 0.95); _std("arch_pipe_foil", Color(0.60, 0.61, 0.62), 0.42, 0.85)
	var w := StandardMaterial3D.new(); w.albedo_color = Color(0.7, 0.8, 0.85, 0.32); w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; w.roughness = 0.04; w.blend_mode = BaseMaterial3D.BLEND_MODE_PREMULT_ALPHA; w.cull_mode = BaseMaterial3D.CULL_DISABLED; _save(w, "arch_water")
	_sh("arch_pool", "arch_pool", {})
	var t := "res://assets/textures/surf/"; _sh("arch_garden_ground", "arch_ground", {soil_c = load(t + "mulch_c.webp"), soil_n = load(t + "mulch_n.webp"), moss_c = load(t + "moss_c.webp"), moss_n = load(t + "moss_n.webp"), mask = load(t + "mask_macro.webp")})
	var t2 := "res://fx/tex/"; var g := {drops = load(t2 + "rain_drops.png"), trails = load(t2 + "rain_trails.png"), grime = load(t2 + "puff_noise.png"), crack_map = load(t2 + "crack.png")}
	_sh("arch_glass_rain", "arch_rain_glass", g); g = g.duplicate(); g.wet = false; _sh("arch_glass", "arch_rain_glass", g)
	_training()
## Boards, steel and tape of the training hall.
func _training() -> void:
	var t := "res://maps/training/tex/"; if not ResourceLoader.exists(t + "osb_c.webp"): return
	var m := "res://assets/textures/surf/"
	for v: Array in [["arch_osb", Color(1.0, 0.97, 0.92), "osb_c", 0.05], ["arch_osb_black", Color(0.13, 0.13, 0.135), "osb_c", 0.22], ["arch_osb_white", Color(0.96, 0.96, 0.94), "osb_white_c", 0.10]]:
		_sh(v[0], "res://shaders/surf_layered.gdshader", {tex_c = load(t + v[2] + ".webp"), tex_n = load(t + "osb_n.webp"), mask_macro = load(m + "mask_macro.webp"), mask_wear = load(m + "mask_wear.webp"), mask_detail = load(m + "mask_detail.webp"), tile = Vector2(2.5, 2.5), tint = v[1], shift_tiling = false, macro_tone = 0.14, macro_rough = 0.08, detail_normal = 0.12, grime = 0.45, grime_height = 0.5, hands = 0.35, dust = 0.15, scratches = 0.25, rough_add = v[3], normal_scale = 1.1}); (load("res://materials/%s.tres" % v[0]) as Resource).set_meta(&"surface", &"wood")
	for v: Array in [["arch_steel_green", Color(0.17, 0.225, 0.185), 0.52], ["arch_steel_yellow", Color(0.42, 0.25, 0.035), 0.48], ["arch_tape_yellow", Color(0.62, 0.42, 0.05), 0.62], ["arch_tape_red", Color(0.30, 0.03, 0.02), 0.62], ["arch_tape_white", Color(0.60, 0.59, 0.55), 0.62]]: _std(v[0], v[1], v[2])
	var w := StandardMaterial3D.new(); w.albedo_color = Color(0.02, 0.025, 0.03); w.roughness = 0.35; w.emission_enabled = true; w.emission = Color(0.20, 0.28, 0.40); w.emission_energy_multiplier = 0.34; _save(w, "arch_window_night")
	for b: String in ["board_rules", "board_plan"]: var p := StandardMaterial3D.new(); p.albedo_texture = load(t + b + ".webp"); p.roughness = 0.42; p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; _save(p, "arch_" + b)
func _std(n: String, c: Color, r: float, m := 0.0) -> void:
	var s := StandardMaterial3D.new(); s.albedo_color = c; s.roughness = r; s.metallic = m; _save(s, n)
func _led(n: String, c: Color, e: float) -> void:
	var s := StandardMaterial3D.new(); s.albedo_color = Color(0.1, 0.1, 0.1); s.emission_enabled = true; s.emission = c; s.emission_energy_multiplier = e; s.roughness = 0.6; s.cull_mode = BaseMaterial3D.CULL_DISABLED; _save(s, n)        # the round lamps of recessed spots are built facing up
func _sh(n: String, shader: String, p: Dictionary) -> void:
	var s := ShaderMaterial.new(); s.shader = load(shader if shader.begins_with("res://") else "res://maps/shaders/%s.gdshader" % shader)
	for k: String in p: s.set_shader_parameter(k, p[k])
	_save(s, n)
func _save(m: Material, n: String) -> void: m.resource_name = n; print(n, " ", error_string(ResourceSaver.save(m, "res://materials/%s.tres" % n)))
