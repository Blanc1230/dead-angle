shader_type spatial;
// Collimated reflex optic. The reticle depends only on the angle between the view ray and the optical
// axis, exactly like light collimated by a curved lens: it stays on the point of aim while the eye moves
// and leaves the window when the eye leaves the exit cone.
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx, shadows_disabled;
uniform vec3 axis_x = vec3(1.0, 0.0, 0.0);
uniform vec3 axis_y = vec3(0.0, 1.0, 0.0);
uniform vec3 axis_z = vec3(0.0, 0.0, 1.0);
uniform vec4 reticle_color : source_color = vec4(1.0, 0.16, 0.08, 1.0);
uniform float dot_radius = 0.00095;     // radians
uniform float ring_radius = 0.0;        // radians, 0 = no ring
uniform float brightness : hint_range(0.0, 8.0) = 2.8;
uniform vec4 coating : source_color = vec4(0.32, 0.42, 0.5, 1.0);
uniform float has_reticle = 1.0;
uniform float z_scale = 0.35;
varying flat vec3 vx;
varying flat vec3 vy;
varying flat vec3 vz;
void vertex() {
	mat3 m = mat3(MODELVIEW_MATRIX);
	vx = normalize(m * axis_x); vy = normalize(m * axis_y); vz = normalize(m * axis_z);
	Z_CLIP_SCALE = z_scale;
}
void fragment() {
	vec3 ray = normalize(VERTEX);
	float forward = dot(ray, -vz);
	vec2 a = vec2(dot(ray, vx), dot(ray, vy)) / max(forward, 0.05);
	float px = max(length(fwidth(a)) * 0.7071, 0.00001);        // one pixel in radians
	float d = length(a);
	float r = max(dot_radius, px * 1.9);
	float mark = 1.0 - smoothstep(r - px * 0.6, r + px * 0.6, d);
	if (ring_radius > 0.0) {
		float w = max(0.00032, px * 0.62);
		float ring = 1.0 - smoothstep(w - px * 0.5, w + px * 0.5, abs(d - ring_radius));
		float gap = smoothstep(0.10, 0.16, min(abs(a.x), abs(a.y)) / ring_radius);   // four ticks left open
		mark = max(mark, ring * gap * 0.75);
	}
	mark *= step(0.0, forward) * has_reticle;
	float halo = exp(-d * d / (r * r * 14.0)) * 0.05 * step(0.0, forward) * has_reticle;      // faint scatter in the glass, not a glow
	vec3 n = normalize(NORMAL); float facing = clamp(abs(dot(n, -ray)), 0.0, 1.0);
	float fresnel = 0.02 + 0.5 * pow(1.0 - facing, 5.0);
	ALBEDO = coating.rgb * 0.12;
	METALLIC = 0.0; ROUGHNESS = 0.06; SPECULAR = 0.35;
	EMISSION = reticle_color.rgb * (mark + halo) * brightness;
	ALPHA = clamp(0.055 + fresnel * 0.5 + mark + halo, 0.0, 1.0);
}
