// Small glass: tableware, bottles, lids, lenses. The body only darkens what is behind it, reflections stay at full strength.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_back, diffuse_lambert, specular_schlick_ggx, shadows_disabled;
uniform vec3 body : source_color = vec3(0.75, 0.82, 0.80);   // colour of thick glass
uniform float density : hint_range(0, 1) = 0.03;             // opacity looking straight through
uniform float edge : hint_range(0, 1) = 0.45;                // opacity at the silhouette, where the path is long
uniform float edge_power = 3.0;
uniform float roughness_base : hint_range(0, 1) = 0.03;
uniform float smear : hint_range(0, 1) = 0.25;
uniform sampler2D mask_macro : hint_default_white, filter_linear_mipmap, repeat_enable;
void fragment() {
	vec3 n = normalize(NORMAL); float nv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0), f = pow(1.0 - nv, edge_power), a = mix(density, max(edge, density), f), m = texture(mask_macro, UV * 2.7).g;
	float film = smear * smoothstep(0.5, 0.85, m) * 0.10; ALBEDO = body * a * 0.6 + vec3(0.5) * film * 0.5; ALPHA = clamp(a + film * 0.6, 0.0, 1.0); PREMUL_ALPHA_FACTOR = 1.0; ROUGHNESS = roughness_base + film * 2.0; SPECULAR = 0.6;
}
