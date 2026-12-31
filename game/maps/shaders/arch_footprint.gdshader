// Water on a floor: darkens and polishes what is underneath.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_schlick_ggx, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() { float a = texture(tex, UV).a * COLOR.a; ALBEDO = vec3(0.012, 0.012, 0.012); ALPHA = a * 0.62; ROUGHNESS = 0.06; SPECULAR = 0.55; }
