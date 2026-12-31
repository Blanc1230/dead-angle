// Planted ground: soil and moss blended by height and noise, wet. Uses the shared surface textures.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D soil_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_n : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float moss_amount : hint_range(0, 1) = 0.55;
uniform vec3 moss_tint : source_color = vec3(0.75, 0.82, 0.6);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; vec4 m = texture(mask, p / 2.7), s = texture(soil_c, p / 1.1), g = texture(moss_c, p / 0.85), sn = texture(soil_n, p / 1.1), gn = texture(moss_n, p / 0.85);
	float k = smoothstep(0.40, 0.60, m.r * 0.55 + m.g * 0.35 + (g.a - s.a) * 0.25 + (moss_amount - 0.5) * 0.8); vec3 n = mix(sn.xyz, gn.xyz, k) * 2.0 - 1.0; vec3 c = mix(s.rgb * 0.8, g.rgb * moss_tint * 1.25, k);
	vec3 wn = normalize(vec3(n.x * 0.9, 1.0, -n.y * 0.9)); vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + up - vec3(0.0, 1.0, 0.0)), 0.0)).xyz);
	ALBEDO = c; ROUGHNESS = mix(mix(sn.z, 0.32, 0.55), gn.z * 0.92, k); AO = mix(sn.w, gn.w, k); SPECULAR = 0.4;
}
