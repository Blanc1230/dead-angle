shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Clothes, skin, eyes and gear of the opponents. mask: R roughness, G skin, B upper cloth or headwear, A trousers (body) / eye (head).
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D mask_map : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D cloth_detail : filter_linear_mipmap, hint_default_white;  // RG normal, B cavity
uniform sampler2D skin_detail : filter_linear_mipmap, hint_default_white;
uniform float cloth_scale = 26.0;
uniform float cloth_strength = 0.55;
uniform float skin_scale = 14.0;
uniform bool is_head = false;
instance uniform vec4 tint_a : source_color = vec4(1.0, 1.0, 1.0, 0.0);     // upper cloth; alpha = how far the original hue is removed
instance uniform vec4 tint_b : source_color = vec4(1.0, 1.0, 1.0, 0.0);     // trousers
instance uniform vec4 hat : source_color = vec4(1.0, 1.0, 1.0, 0.0);      // headwear painted on the head
instance uniform vec4 glove : source_color = vec4(0.03, 0.03, 0.032, 0.0);   // colour of gloves; alpha 1 = worn
void vertex() { VERTEX += NORMAL * COLOR.r * glove.a * 0.0016; }
void fragment() {
	vec4 m = texture(mask_map, UV); vec3 c = texture(albedo_map, UV).rgb; vec3 n = texture(normal_map, UV).rgb;
	float skin = m.g; float eye = is_head ? m.a : 0.0; float top = m.b; float low = is_head ? 0.0 : m.a;
	float worn = is_head ? 0.0 : COLOR.r * glove.a * step(0.02, skin); worn = smoothstep(0.35, 0.65, worn);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec4 up = is_head ? hat : tint_a; c = mix(c, mix(c, vec3(l), up.a) * up.rgb, top);
	c = mix(c, mix(c, vec3(l), tint_b.a) * tint_b.rgb, low);
	c = mix(c, glove.rgb * (0.55 + 0.9 * clamp(l * 1.6, 0.0, 1.0)), worn); skin *= 1.0 - worn; c = mix(c, vec3(1.0), 0.010 * (1.0 - skin) * (1.0 - eye)) * COLOR.g;   // no cloth is blacker than cloth
	float near = 1.0 - smoothstep(3.0, 9.0, -VERTEX.z);
	vec2 dn = vec2(0.0); float rough = mix(m.r, 0.78, worn);
	if (near > 0.0) {
		vec3 k = texture(cloth_detail, UV * cloth_scale).rgb; vec3 s = texture(skin_detail, UV * skin_scale).rgb;
		float cloth = (1.0 - skin) * (1.0 - eye);
		dn = ((k.rg * 2.0 - 1.0) * cloth_strength * cloth + (s.rg * 2.0 - 1.0) * 0.35 * skin) * near;
		c *= mix(1.0, mix(0.80, 1.12, k.b), cloth * near * 0.7);
		rough = clamp(rough + (s.b - 0.5) * 0.22 * skin * near, 0.05, 1.0);
	}
	vec2 nn = n.rg * 2.0 - 1.0 + dn;
	NORMAL_MAP = vec3(nn * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = c; ROUGHNESS = rough; AO = mix(1.0, COLOR.g, 0.8); METALLIC = 0.0; SPECULAR = mix(mix(0.42, 0.36, skin), 0.55, eye);
	SSS_STRENGTH = skin * 0.32;
	CLEARCOAT = eye; CLEARCOAT_ROUGHNESS = 0.03;
}
