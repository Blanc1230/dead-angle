shader_type spatial;
// Weapons, gloves and sleeves. The same surface as the standard material, with one difference: a lamp a metre above the
// hands is many times brighter there than on the floor it was made for. The eye settles on the hands, a fixed exposure
// does not, so light from lamps rises softly towards a ceiling instead of bleaching black polymer. Sunlight is left alone.
render_mode specular_schlick_ggx, diffuse_lambert;
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness = 1.0;
uniform float metallic = 1.0;
uniform float normal_depth = 1.0;
uniform float ao_affect = 0.25;
uniform vec3 uv_scale = vec3(1.0);
uniform float z_scale = 0.35;
uniform float knee = 0.40;             // irradiance up to which nothing changes
uniform float ceiling = 0.95;          // what no lamp can exceed
void vertex() { UV = UV * uv_scale.xy; Z_CLIP_SCALE = z_scale; }
void fragment() {
	vec3 orm = texture(orm_tex, UV).rgb;
	ALBEDO = texture(albedo_tex, UV).rgb * tint.rgb;
	AO = orm.r; AO_LIGHT_AFFECT = ao_affect; ROUGHNESS = orm.g * roughness; METALLIC = orm.b * metallic; SPECULAR = 0.5;
	NORMAL_MAP = texture(normal_tex, UV).rgb; NORMAL_MAP_DEPTH = normal_depth;
}
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (nl > 0.0) {
		vec3 come = LIGHT_COLOR * ATTENUATION; float gain = 1.0;
		if (!LIGHT_IS_DIRECTIONAL) {
			float e = max(max(come.r, come.g), come.b) / PI; float over = e - knee; float room = ceiling - knee;
			if (over > 0.0) gain = (knee + over / (1.0 + over / room)) / e;
		}
		come *= gain; DIFFUSE_LIGHT += nl * come / PI;
		vec3 h = normalize(VIEW + LIGHT); float nv = max(dot(NORMAL, VIEW), 0.0001); float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
		float a = ROUGHNESS * ROUGHNESS; float a2 = a * a; float f = (nh * a2 - nh) * nh + 1.0; float d = a2 / (PI * f * f); float v = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 0.0001);
		vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC); float f90 = clamp(50.0 * f0.g, METALLIC, 1.0); vec3 fr = f0 + (f90 - f0) * pow(1.0 - lh, 5.0);
		SPECULAR_LIGHT += nl * d * v * fr * come * SPECULAR_AMOUNT;
	}
}
