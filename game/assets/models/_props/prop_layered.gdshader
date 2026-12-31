// surf_layered for props: the same shared surface, plus ambient occlusion baked into COLOR.a by source/props/propkit.py.
// COLOR.r = occlusion as grime mask, G = 1 - edge wear, B = 1 - wetness (as in surf_common).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surf_common.gdshaderinc"
uniform bool shift_tiling = false;
uniform bool turn = false;
uniform float anisotropy : hint_range(-1, 1) = 0.0;
uniform float sheen : hint_range(0, 1) = 0.0;
uniform float clearcoat : hint_range(0, 1) = 0.0;    // lacquer, glazing, polished stone
uniform float crease : hint_range(0, 1) = 0.35;      // how much the occlusion also darkens the colour
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 n0 = normalize(NORMAL); vec2 muv = turn ? vec2(-UV.y, UV.x) : UV; vec2 uv = muv / tile, dx = dFdx(uv), dy = dFdy(uv);
	vec2 pl = plane(wp, wn); vec4 m = texture(mask_macro, pl / macro_size); m.a = texture(mask_macro, pl / macro_size * 5.3 + 0.37).a;
	Surf s; if (shift_tiling) s = sample_shifted(uv, dx, dy, texture(mask_macro, muv / (tile * 7.0)).b); else s = sample_plain(uv, dx, dy);
	weather(s, m, pl, n0, VERTEX, vec4(COLOR.rgb, 1.0)); s.albedo *= mix(1.0, COLOR.a, crease);
	vec3 t, b; frame(VERTEX, n0, muv, t, b); NORMAL = bend(s.n, t, b, n0);
	ALBEDO = s.albedo; ROUGHNESS = s.rough; METALLIC = s.metal; SPECULAR = specular; AO = s.ao * COLOR.a; AO_LIGHT_AFFECT = 0.35;
	if (anisotropy != 0.0) { TANGENT = normalize(t - NORMAL * dot(t, NORMAL)); BINORMAL = cross(NORMAL, TANGENT); ANISOTROPY = anisotropy; }
	if (sheen > 0.0) { RIM = sheen; RIM_TINT = 0.6; }
	if (clearcoat > 0.0) { CLEARCOAT = clearcoat; CLEARCOAT_ROUGHNESS = 0.06; }
}
