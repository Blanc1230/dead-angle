shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_back, specular_schlick_ggx, specular_occlusion_disabled;
// Clear architectural glass. Reflections are added at full strength while the body stays transparent. They come from the room
// probe, which the engine would dim by the ambient light, next to nothing at night: hence specular_occlusion_disabled.
#include "glass_cracks.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.80, 0.90, 0.87);
uniform vec2 pane_size = vec2(1.0, 2.0);
uniform float absorb : hint_range(0.0, 1.0) = 0.05;      // light the pane itself swallows
uniform float dirt : hint_range(0.0, 1.0) = 0.25;
uniform float wire = 0.0;                                 // spacing of the embedded wire mesh in metres
uniform vec2 band = vec2(0.0);                            // frosted safety stripe, height range above the lower edge
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 local_n;
void vertex() { local = VERTEX; local_n = NORMAL; }
float grid(vec2 p, float w) { vec2 f = fwidth(p); vec2 a = abs(fract(p - 0.5) - 0.5); vec2 l = smoothstep(vec2(w) + f, vec2(w), a) * min(vec2(1.0), vec2(w) * 2.5 / f); return max(l.x, l.y); }
void fragment() {
	bool face = abs(local_n.z) > 0.5;
	float smear = texture(grime, local.xy * 0.45 + 0.13).b; float smear2 = texture(grime, local.yx * 0.17 + 0.61).b;
	float film = dirt * (0.012 + 0.05 * smear * smear2);
	vec3 col = vec3(0.55, 0.54, 0.50) * film; float a = film + absorb; float rough = 0.045 + dirt * 0.16 * smear * smear2; vec3 n = NORMAL;
	if (!face) { col = tint * vec3(0.05, 0.17, 0.13); a = 0.88; rough = 0.12; }                          // green edge
	else {
		if (band.y > band.x) { float y = local.y + pane_size.y * 0.5; float f = smoothstep(band.x, band.x + 0.002, y) * smoothstep(band.y, band.y - 0.002, y); col = mix(col, vec3(0.42, 0.44, 0.43), f * 0.72); a = mix(a, 0.72, f); rough = mix(rough, 0.55, f); }
		if (wire > 0.0) { float w = grid(local.xy / wire, 0.026); col = mix(col, vec3(0.052, 0.051, 0.048), w); a = mix(a, 0.95, w); rough = mix(rough, 0.45, w); a = max(a, 0.09); col += vec3(0.010, 0.014, 0.012) * (1.0 - w); }
		if (hit_count > 0) {
			Damage d = glass_damage(local.xy); float white = clamp(d.line * 0.85 + d.crush, 0.0, 1.0);
			col = mix(col, vec3(0.62, 0.68, 0.67), white * 0.85); a = max(a, white * 0.88); rough = mix(rough, 0.42, white);
			vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n)); n = normalize(n + (t * d.tilt.x + cross(n, t) * d.tilt.y) * 0.55);
			col = mix(col, vec3(0.0), d.hole); a *= 1.0 - d.hole; SPECULAR = 0.5 * (1.0 - d.hole); col *= 1.0 - d.hole;
			if (d.hole > 0.96) discard;
		}
	}
	NORMAL = n; ALBEDO = col; ROUGHNESS = rough; ALPHA = a;
}
// The probe mirrors the lamps of the building in their real shape. Evaluated as lights they would add the cut-off cone of
// their spot, a hard white crescent. Only what somebody carries, torch and muzzle flash, glares: it has the full specular of 0.5.
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * nl / PI;
	if (SPECULAR_AMOUNT > 0.9) {
		vec3 h = normalize(LIGHT + VIEW); float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float nv = max(abs(dot(NORMAL, VIEW)), 0.001); float a = max(ROUGHNESS * ROUGHNESS, 0.012);
		float s = nh * a; float k = a / (1.0 - nh * nh + s * s); float fresnel = 0.04 + 0.96 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT * nl * fresnel * k * k / PI * 0.5 / mix(2.0 * nl * nv, nl + nv, a);
	}
}
