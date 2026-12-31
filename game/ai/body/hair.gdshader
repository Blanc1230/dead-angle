shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert_wrap, specular_schlick_ggx;
// Hair cards: cut out, lit like the skull below them, so neither side glows and no edge shows a halo.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
varying vec3 n;
void vertex() { n = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec4 c = texture(albedo_map, UV); ALBEDO = c.rgb * 0.92; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	NORMAL = normalize(n); ROUGHNESS = 0.68; SPECULAR = 0.25;
}
