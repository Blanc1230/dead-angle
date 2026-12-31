// Exterior glazing in the rain. Near the camera: beads and runners that refract the view (textures and idea of
// shaders/glass_rain). Beyond a few metres only the reflection and a film remain, because a view through the garden
// crosses six or more panes. Lamps are left out on purpose: their reflections come from the room probes as real shapes.
// The dry side mirrors its room as a double pane does. The engine dims every probe by the ambient light around it, which is
// next to nothing in a night like this, hence specular_occlusion_disabled. The wet side mirrors nothing: the only probe that
// reaches it knows the room behind it, not the night in front of it.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_back, specular_schlick_ggx, shadows_disabled, specular_occlusion_disabled;
#include "res://shaders/glass_cracks.gdshaderinc"
uniform sampler2D drops : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trails : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 0.8;
uniform float absorb = 0.05;
uniform vec3 tint : source_color = vec3(0.80, 0.90, 0.87);
uniform float refraction = 0.09;
uniform float detail_end = 7.0;
uniform bool wet = true;
uniform float mirror : hint_range(0.0, 1.0) = 0.85;      // SPECULAR of the dry side: 0.85 returns 12 % of what stands squarely in front of the pane and more at flat angles
uniform vec4 shade = vec4(0.0);                          // a lampshade between the pane and the middle of the room, where the probe has it in its back: centre and radius
uniform vec4 shade_glow = vec4(0.0);                     // its light, and half its height
varying vec3 local; varying vec3 local_n;
void vertex() { local = VERTEX; local_n = NORMAL; }
vec3 runner(vec2 p, float speed, float shift, inout float wipe) {
	vec4 t = textureLod(trails, vec2(p.x * 2.0 + shift, -p.y), 0.0); if (t.b < 0.02) return vec3(0.0);
	float clock = TIME * speed + 0.025 * sin(TIME * 0.7 + t.g * 20.0) + shift, age = fract(clock - t.g), head = smoothstep(0.022, 0.0, age) * smoothstep(0.02, 0.35, t.b), tail = exp(-age * 7.0) * smoothstep(0.45, 0.62, t.a * (0.65 + 0.5 * exp(-age * 9.0))) * smoothstep(0.25, 0.7, t.b);
	wipe = max(wipe, smoothstep(0.0, 0.3, t.b) * exp(-age * 2.6)); float m = clamp(head + tail * 0.8, 0.0, 1.0); return vec3((t.r * 2.0 - 1.0) * m, head * (0.011 - age) * 45.0, m);
}
void fragment() {
	vec3 n = NORMAL, col = vec3(0.0), glow = vec3(0.0); float a = absorb, rough = 0.04, dist = -VERTEX.z;
	if (abs(local_n.z) < 0.5) { col = tint * vec3(0.05, 0.17, 0.13); a = 0.88; rough = 0.12; }
	else {
		vec2 p = local.xy; float film = texture(grime, p * 0.6).g * 0.018 * amount;
		float near = wet ? 1.0 - smoothstep(detail_end * 0.6, detail_end, dist) : 0.0;
		if (near > 0.0) {
			vec2 px = dFdx(p), py = dFdy(p); float wipe = 0.0; vec3 r1 = runner(p, 0.115 * (0.4 + amount), 0.0, wipe), r2 = runner(p * 1.45 + 0.31, 0.072 * (0.4 + amount), 0.43, wipe);
			vec4 d1 = textureGrad(drops, vec2(p.x, -p.y) * 2.0, px * 2.0, py * 2.0), d2 = textureGrad(drops, vec2(-p.x, -p.y) * 4.7 + 0.27, px * 4.7, py * 4.7);
			float g1 = smoothstep(0.0, 0.10, fract(d1.a * 7.0 + TIME * 0.021) - (1.0 - amount) * 0.6), g2 = smoothstep(0.0, 0.12, fract(d2.a * 5.0 + TIME * 0.033) - (1.0 - amount) * 0.7), keep = 1.0 - smoothstep(0.05, 0.35, wipe), m1 = d1.b * g1 * keep, m2 = d2.b * g2 * keep * 0.85;
			vec2 tl = (d1.rg * 2.0 - 1.0) * m1; if (m2 > m1) tl = (d2.rg * 2.0 - 1.0) * m2; vec3 rr = r1.z > r2.z ? r1 : r2; if (rr.z > max(m1, m2)) tl = rr.xy; float m = max(max(m1, m2), rr.z) * near; tl *= near;
			if (m > 0.01) { vec2 off = vec2(tl.x * sign(local_n.z), -tl.y) * -refraction * clamp(1.6 / max(dist, 0.3), 0.25, 1.4); vec3 seen = textureLod(screen_tex, clamp(SCREEN_UV + off * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0), 0.002, 0.998), 1.6).rgb; glow = seen * m * (1.04 - 0.62 * smoothstep(0.35, 0.95, length(tl))); a = max(a, m); }
			vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n)); n = normalize(n + (t * tl.x * sign(local_n.z) + cross(n, t) * tl.y) * 0.9 * m); rough = mix(rough, 0.08, m); film *= mix(1.0, keep, near);
		}
		col += vec3(0.30) * film; a += film;
		if (hit_count > 0) {
			Damage d = glass_damage(local.xy); if (d.hole > 0.96) discard; float white = clamp(d.line * 0.85 + d.crush, 0.0, 1.0); vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
			col = mix(col, vec3(0.62, 0.68, 0.67), white * 0.85) * (1.0 - d.hole); glow *= (1.0 - white) * (1.0 - d.hole); a = max(a, white * 0.88) * (1.0 - d.hole); rough = mix(rough, 0.42, white); n = normalize(n + (t * d.tilt.x + cross(n, t) * d.tilt.y) * 0.55);
		}
	}
	SPECULAR = wet ? 0.0 : 0.5;
	if (wet && local_n.z < -0.5) {
		float f0 = 0.16 * mirror * mirror, back = f0 + (1.0 - f0) * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0); SPECULAR = mirror; a = max(a, back);        // what is mirrored does not pass
		if (shade.w > 0.0) {
			vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - shade.xyz, r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz; float go = -dot(at.xz, r.xz) / max(dot(r.xz, r.xz), 1e-4); at += r * go;
			glow += shade_glow.rgb * back * smoothstep(1.0, 0.93, length(at.xz) / shade.w) * smoothstep(1.0, 0.93, abs(at.y) / shade_glow.w) * step(0.0, go);
		}
	}
	NORMAL = n; ALBEDO = col; EMISSION = glow; ROUGHNESS = rough; ALPHA = clamp(a, 0.0, 1.0);
}
void light() { DIFFUSE_LIGHT += vec3(0.0); }
