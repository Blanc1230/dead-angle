// Continuous surfaces: plaster, cast concrete, carpet, terrazzo, asphalt, cloth, metal. About 7 samples.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surf_common.gdshaderinc"
uniform bool shift_tiling = true;                    // off for directional weaves and brushed metal
uniform bool turn = false;                           // rotate the texture by 90 degrees
uniform float anisotropy : hint_range(-1, 1) = 0.0;
uniform float sheen : hint_range(0, 1) = 0.0;        // soft rim of wool and velvet
group_uniforms two_tone;
uniform float band_height = 0.0;                     // 0 = off. Paint below this height above the floor uses band_tint
uniform vec3 band_tint : source_color = vec3(0.35, 0.45, 0.38);
uniform float band_line = 0.03;
uniform vec3 band_line_tint : source_color = vec3(0.16, 0.2, 0.17);
uniform float band_gloss : hint_range(0, 1) = 0.35;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 n0 = normalize(NORMAL); vec2 muv = turn ? vec2(-UV.y, UV.x) : UV; vec2 uv = muv / tile, dx = dFdx(uv), dy = dFdy(uv);
	vec2 pl = plane(wp, wn); vec4 m = texture(mask_macro, pl / macro_size); m.a = texture(mask_macro, pl / macro_size * 5.3 + 0.37).a;
	Surf s; if (shift_tiling) s = sample_shifted(uv, dx, dy, texture(mask_macro, muv / (tile * 7.0)).b); else s = sample_plain(uv, dx, dy);
	if (band_height > 0.0) {
		float h = wp.y - floor_y + (m.a - 0.5) * 0.0015, aa = max(fwidth(wp.y), 0.0006), low = (1.0 - smoothstep(band_height - aa, band_height + aa, h)) * (1.0 - smoothstep(0.5, 0.8, abs(normalize(wn).y)));
		float line = low * smoothstep(band_height - band_line - aa, band_height - band_line + aa, h);
		vec3 k = mix(vec3(1.0), mix(band_tint, band_line_tint, line) / max(tint, vec3(0.05)), low * mix(1.0, s.mask, tint_by_mask)); s.albedo *= k; s.rough *= 1.0 - low * band_gloss;
	}
	weather(s, m, pl, n0, VERTEX, COLOR);
	vec3 t, b; frame(VERTEX, n0, muv, t, b); NORMAL = bend(s.n, t, b, n0);
	ALBEDO = s.albedo; ROUGHNESS = s.rough; METALLIC = s.metal; SPECULAR = specular; AO = s.ao; AO_LIGHT_AFFECT = 0.35;
	if (anisotropy != 0.0) { TANGENT = normalize(t - NORMAL * dot(t, NORMAL) + vec3(1e-5, 0.0, 0.0)); BINORMAL = cross(NORMAL, TANGENT); ANISOTROPY = anisotropy; }
	if (sheen > 0.0) { ROUGHNESS = min(s.rough, 0.80); RIM = sheen; RIM_TINT = 0.6; }
}
