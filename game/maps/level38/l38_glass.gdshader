// Clear partition and curtain wall glass, dry. Reflections come from the room probes; no light is evaluated on the pane.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://shaders/glass_cracks.gdshaderinc"
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec3 edge_tint : source_color = vec3(0.80, 0.90, 0.87);
uniform vec3 body : source_color = vec3(0.0);          // what the glass itself takes away, as a tint towards black
uniform float absorb = 0.05;
uniform float film = 0.4;                              // wiped streaks, only seen against light
uniform bool flat_pane = false;                        // curtain wall: quads without edges
varying vec3 local; varying vec3 local_n;
void vertex() { local = VERTEX; local_n = NORMAL; }
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL; if (!flat_pane) n = NORMAL;
	if (!flat_pane && !FRONT_FACING) discard;
	vec3 col = vec3(0.0); float a = absorb; float rough = 0.04;
	if (!flat_pane && abs(local_n.z) < 0.5) { col = edge_tint * vec3(0.05, 0.17, 0.13); a = 0.88; rough = 0.12; }
	else {
		vec2 p = local.xy; float s = texture(grime, p * vec2(0.23, 0.61)).g * texture(grime, p.yx * 0.17 + 0.4).b; rough += s * 0.10 * film; a += s * 0.02 * film; col = body * absorb;
		if (hit_count > 0) {
			Damage d = glass_damage(p); if (d.hole > 0.96) discard; float white = clamp(d.line * 0.85 + d.crush, 0.0, 1.0); vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
			col = mix(col, vec3(0.45, 0.47, 0.46), white * 0.85) * (1.0 - d.hole); a = max(a, white * 0.88) * (1.0 - d.hole); rough = mix(rough, 0.42, white); n = normalize(n + (t * d.tilt.x + cross(n, t) * d.tilt.y) * 0.55);
			EMISSION = vec3(0.10, 0.095, 0.09) * white * (1.0 - d.hole);
		}
	}
	NORMAL = n; ALBEDO = col; ROUGHNESS = rough; ALPHA = clamp(a, 0.0, 1.0);
}
void light() { DIFFUSE_LIGHT += vec3(0.0); }
