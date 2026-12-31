// Leaves, ferns, grass: alpha cut, light passing through, wind. Wet leaves keep a soft gloss.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool textured = true;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform float cut = 0.42;
uniform float through : hint_range(0, 1) = 0.55;
uniform float sway = 0.02;
uniform float gloss : hint_range(0, 1) = 0.42;
varying vec3 wp; varying float var;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; var = fract(sin(dot(floor(wp * 3.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float t = TIME, a = sin(t * 1.3 + wp.x * 1.7 + wp.z) * 0.6 + sin(t * 3.7 + wp.x * 5.0 + wp.y * 3.0) * 0.25 + sin(t * 9.0 + wp.z * 11.0 + var * 6.0) * 0.12; // slow gust, branch, drip tremble
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(a, -abs(a) * 0.35, a * 0.7)) * sway * clamp(textured ? 1.0 : UV.y * UV.y, 0.0, 1.0);
}
void fragment() {
	vec4 c = textured ? texture(tex, UV) : vec4(mix(vec3(0.05, 0.075, 0.025), vec3(0.13, 0.15, 0.055), UV.y * 0.7 + UV.x * 0.3), 1.0);
	ALBEDO = c.rgb * mix(tint, tint_b, var); ALPHA = clamp((c.a - cut) / max(fwidth(c.a), 1e-4) + 0.5, 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = gloss; SPECULAR = 0.12; BACKLIGHT = ALBEDO * through; if (!FRONT_FACING) NORMAL = -NORMAL;
}
