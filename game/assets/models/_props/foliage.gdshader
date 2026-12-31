// Alpha-tested leaves with cheap wind. COLOR.r = reach of the wind, G = random phase, B = tone. Cards carry one leaf or frond each.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind : hint_range(0, 4) = 0.5;          // 0.5 = draught in a courtyard, 2 = storm outside
uniform float gloss : hint_range(0, 1) = 0.45;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wet : hint_range(0, 1) = 0.0;
varying float tone;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = COLOR.r * wind, t = TIME; float ph = COLOR.g * 6.283;
	vec3 slow = vec3(sin(t * 0.7 + w.x * 0.9 + w.z * 0.6), 0.0, cos(t * 0.55 + w.z * 0.8)) * 0.018, quick = vec3(sin(t * 2.3 + ph), sin(t * 2.9 + ph * 2.0), cos(t * 2.1 + ph)) * vec3(0.007, 0.010, 0.007);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * (slow + quick)) * k; tone = COLOR.b * (0.86 + 0.28 * COLOR.g);
}
void fragment() {
	vec4 c = texture(tex, UV); vec2 px = UV * vec2(textureSize(tex, 0)); float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px))))); ALPHA = clamp(c.a * (1.0 + lod * 0.35), 0.0, 1.0);      // keep the coverage in the distance ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
	ALBEDO = c.rgb * tint * tone * (1.0 - wet * 0.35); ROUGHNESS = mix(1.0 - gloss, 0.18, wet); SPECULAR = 0.4; BACKLIGHT = c.rgb * tint * vec3(0.55, 0.62, 0.25); NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
