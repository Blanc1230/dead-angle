shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Printed paper, labels, panels and films. UV addresses an atlas. COLOR.r is ambient occlusion.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grunge : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rough = 0.6;
uniform float dirt = 0.4;
uniform float age = 0.3;
uniform float emit = 0.0;
void fragment() {
	vec4 a = texture(atlas, UV);
	vec4 g = texture(grunge, UV * 3.1 + COLOR.b * 3.0);
	vec3 c = a.rgb;
	c = mix(c, c * vec3(0.90, 0.80, 0.58), age * g.r);
	float d = clamp((1.0 - COLOR.r) * 0.8 + smoothstep(0.86, 1.0, g.g) * 0.35 + COLOR.a * 0.4, 0.0, 1.0) * dirt;
	c = mix(c, c * vec3(0.38, 0.33, 0.26), d);
	c = mix(c, vec3(0.6), g.b * dirt * 0.3);
	ALBEDO = c * (emit > 0.0 ? 0.35 : 1.0); ROUGHNESS = clamp(rough + (g.a - 0.5) * 0.2 + d * 0.2, 0.05, 1.0); SPECULAR = 0.45;
	AO = COLOR.r; AO_LIGHT_AFFECT = 0.25;
	EMISSION = a.rgb * emit;
}
