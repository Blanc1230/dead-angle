class_name Hardware
## Shared materials of doors, switches and small objects. Created once and reused so draws can batch.
const T := "res://interact/tex/"
static var _cache := {}
static func get_mat(id: StringName) -> StandardMaterial3D:
	if _cache.has(id): return _cache[id]
	var m := StandardMaterial3D.new()
	match id:
		&"walnut": _tex(m, "walnut", Color.WHITE, 1.0, 0.0, 0.5)
		&"walnut_dark": _tex(m, "walnut", Color(0.62, 0.6, 0.6), 1.0, 0.0, 0.5)
		&"oak": _tex(m, "oak", Color(0.86, 0.88, 0.90), 1.0, 0.0, 0.5)
		&"fire_paint": _tex(m, "paint", Color(0.235, 0.245, 0.25), 1.05, 0.0, 0.45, 2.0); _wear(m)
		&"fire_frame": _tex(m, "paint", Color(0.17, 0.175, 0.18), 1.05, 0.0, 0.45, 2.0)
		&"garage_paint": _tex(m, "paint", Color(0.42, 0.42, 0.395), 1.1, 0.0, 0.5, 2.0); _wear(m)
		&"garage_frame": _tex(m, "paint", Color(0.30, 0.30, 0.285), 1.1, 0.0, 0.5, 2.0)
		&"ward_laminate": _tex(m, "laminate", Color(0.60, 0.665, 0.615), 1.0, 0.0, 0.25, 2.0); _wear(m)
		&"ward_frame": _tex(m, "paint", Color(0.50, 0.535, 0.505), 0.95, 0.0, 0.35, 2.0)
		&"rest_laminate": _tex(m, "laminate", Color(0.44, 0.46, 0.465), 1.0, 0.0, 0.25, 2.0); _wear(m)
		&"rest_frame": _tex(m, "paint", Color(0.55, 0.55, 0.53), 0.95, 0.0, 0.35, 2.0)
		&"steel": _tex(m, "steel", Color(0.735, 0.755, 0.79), 0.85, 0.86, 0.4, 3.0)
		&"steel_worn": _tex(m, "steel", Color(0.60, 0.62, 0.655), 1.0, 0.80, 0.6, 3.0)
		&"steel_dark": _tex(m, "steel", Color(0.16, 0.155, 0.15), 1.25, 1.0, 0.3, 3.0)
		&"brass": _tex(m, "steel", Color(0.72, 0.62, 0.43), 0.8, 1.0, 0.3, 3.0)
		&"alu": _tex(m, "steel", Color(0.60, 0.61, 0.635), 1.0, 0.55, 0.15, 3.0)
		&"polished": m.albedo_color = Color(0.74, 0.735, 0.72); m.metallic = 1.0; m.roughness = 0.17
		&"rubber": m.albedo_color = Color(0.028, 0.028, 0.029); m.roughness = 0.88
		&"dark": m.albedo_color = Color(0.012, 0.012, 0.012); m.roughness = 0.95; m.metallic_specular = 0.2
		&"white_plastic": m.albedo_color = Color(0.80, 0.795, 0.77); m.roughness = 0.36
		&"grey_plastic": m.albedo_color = Color(0.20, 0.205, 0.21); m.roughness = 0.5
		&"black_plastic": m.albedo_color = Color(0.030, 0.031, 0.033); m.roughness = 0.46
		&"red_plastic": m.albedo_color = Color(0.36, 0.035, 0.028); m.roughness = 0.42
		&"lamp_red": m.albedo_color = Color(0.4, 0.03, 0.02); m.emission_enabled = true; m.emission = Color(1.0, 0.08, 0.04); m.emission_energy_multiplier = 1.2
		&"lamp_green": m.albedo_color = Color(0.05, 0.3, 0.1); m.emission_enabled = true; m.emission = Color(0.15, 1.0, 0.35); m.emission_energy_multiplier = 0.9
		&"paper": m.albedo_color = Color(0.74, 0.715, 0.66); m.roughness = 0.92
		&"card": m.albedo_color = Color(0.46, 0.335, 0.215); m.roughness = 0.9
		&"cloth_olive": m.albedo_color = Color(0.20, 0.205, 0.155); m.roughness = 0.97
		&"olive_paint": _tex(m, "paint", Color(0.150, 0.158, 0.105), 1.15, 0.0, 0.5, 4.0)
		&"bandage": m.albedo_color = Color(0.70, 0.67, 0.60); m.roughness = 0.98
		&"enamel": m.albedo_color = Color(0.72, 0.72, 0.695); m.roughness = 0.24
		&"can": _tex(m, "steel", Color(0.40, 0.44, 0.43), 0.9, 1.0, 0.1, 3.0)
		&"bottle_glass": m.albedo_color = Color(0.045, 0.085, 0.05, 0.82); m.roughness = 0.06; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.metallic_specular = 0.7
		_: push_error("Hardware material %s does not exist" % id)
	_cache[id] = m; return m
static func _tex(m: StandardMaterial3D, n: String, tint: Color, rough: float, metal: float, bump: float, tiles := 1.0) -> void:
	m.albedo_texture = load(T + n + "_a.png"); m.albedo_color = tint; m.roughness_texture = load(T + n + "_r.png"); m.roughness = clampf(rough, 0.0, 1.0); m.metallic = metal
	m.normal_enabled = true; m.normal_texture = load(T + n + "_n.png"); m.normal_scale = bump; m.uv1_scale = Vector3(tiles, tiles, 1); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
static func _wear(m: StandardMaterial3D) -> void:
	m.detail_enabled = true; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX; m.detail_albedo = load(T + "wear.png")
