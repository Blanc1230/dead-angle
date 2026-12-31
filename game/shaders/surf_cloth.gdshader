// Hanging cloth seen from both sides: privacy curtains, drapes. Light from behind shows through.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/surf_common.gdshaderinc"
uniform float translucency : hint_range(0, 1) = 0.35;
uniform float sway = 0.0;                             // metres at the hem
uniform float sway_speed = 0.6;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL;
	if (sway > 0.0) { float k = clamp(UV.y / 2.4, 0.0, 1.0); VERTEX += NORMAL * sway * k * k * (sin(TIME * sway_speed + wp.x * 1.7 + wp.z * 1.3) + 0.5 * sin(TIME * sway_speed * 2.3 + wp.x * 4.1)); }
}
void fragment() {
	vec3 n0 = normalize(NORMAL); vec2 uv = UV / tile; vec2 pl = plane(wp, wn); vec4 m = texture(mask_macro, pl / macro_size);
	Surf s = sample_plain(uv, dFdx(uv), dFdy(uv)); weather(s, m, pl, n0, VERTEX, COLOR);
	vec3 t, b; frame(VERTEX, n0, UV, t, b); NORMAL = bend(s.n, t, b, n0);
	ALBEDO = s.albedo; ROUGHNESS = min(s.rough, 0.82); SPECULAR = 0.25; AO = s.ao; AO_LIGHT_AFFECT = 0.3; BACKLIGHT = s.albedo * translucency * (0.7 + 0.6 * s.mask); RIM = 0.15; RIM_TINT = 0.8;
}
