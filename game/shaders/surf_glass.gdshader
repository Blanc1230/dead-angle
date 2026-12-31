// Panes: clear, tinted, wired. Reflection comes from probes, dirt is lit normally. No screen copy, so it is cheap.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_back, diffuse_lambert, specular_schlick_ggx, shadows_disabled;
uniform sampler2D mask_wear : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_macro : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_prints : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable; // R finger prints, G smears, B wire mesh, A drops
uniform vec3 glass_tint : source_color = vec3(0.88, 0.94, 0.91);
uniform vec3 edge_tint : source_color = vec3(0.16, 0.36, 0.29);
uniform float absorb : hint_range(0, 1) = 0.06;
uniform float roughness_base = 0.02;
uniform float waviness = 0.0;                        // roller wave of old float glass
uniform float prints : hint_range(0, 1) = 0.35;
uniform float dirt : hint_range(0, 1) = 0.15;
uniform float wire : hint_range(0, 1) = 0.0;
uniform float wire_size = 0.10;
uniform float rain : hint_range(0, 1) = 0.0;
varying vec3 wp; varying vec3 wn;
float lum3(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 n = normalize(NORMAL), v = normalize(VIEW); vec2 pl = UV; vec4 m = texture(mask_macro, pl / 3.1), w = texture(mask_wear, pl * 0.9); vec4 q = texture(tex_prints, pl / 0.42);
	float lift = (fract(wp.y / 3.4) * 3.4 - 1.15) / 0.38, hand = exp(-lift * lift) * smoothstep(0.42, 0.7, m.r * 0.6 + m.g * 0.4) * q.r * prints;
	float film = dirt * (0.35 + 0.65 * smoothstep(0.25, 0.85, m.r * 0.7 + m.b * 0.3)) * (0.35 + w.a * 0.25 + w.g * 0.55 + q.g * 0.3), nv = clamp(dot(n, v), 0.0, 1.0), path = 1.0 / max(nv, 0.12);
	vec3 trans = pow(glass_tint, vec3(absorb * 10.0 * path)); float a = 1.0 - lum3(trans);
	float wr = wire > 0.0 ? texture(tex_prints, pl / wire_size).b * wire : 0.0;
	float soil = film * 0.14 + hand * 0.38; ALPHA = clamp(a + soil + wr * 0.95, 0.0, 1.0);
	ALBEDO = mix(mix(edge_tint * 0.10, vec3(0.50, 0.49, 0.46), clamp(soil / max(a + soil, 1e-3), 0.0, 1.0)), vec3(0.10), wr); PREMUL_ALPHA_FACTOR = 1.0;
	ROUGHNESS = clamp(roughness_base + hand * 0.5 + film * 0.25 + wr * 0.5, 0.02, 1.0); METALLIC = wr * 0.7; SPECULAR = 0.55;
	vec3 wob = vec3(m.g - 0.5, m.b - 0.5, m.a - 0.5) * waviness; NORMAL = normalize(n + wob);
}
