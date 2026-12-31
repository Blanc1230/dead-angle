shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_back, specular_schlick_ggx;
// Window in the rain: resting droplets, runners that wipe a path, and the refracted room behind them. The clear parts stay
// transparent, so falling rain outside remains visible. Contains the bullet damage of the ordinary pane.
#include "glass_cracks.gdshaderinc"
uniform sampler2D drops : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D trails : filter_linear_mipmap, repeat_enable; uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 0.8; uniform float absorb = 0.05; uniform vec3 tint : source_color = vec3(0.80, 0.90, 0.87); uniform float refraction = 0.09;
varying vec3 local; varying vec3 local_n;
void vertex() { local = VERTEX; local_n = NORMAL; }
vec3 runner(vec2 p, float speed, float shift, inout float wipe) {
	vec4 t = texture(trails, vec2(p.x * 2.0 + shift, -p.y)); if (t.b < 0.02) return vec3(0.0);
	float clock = TIME * speed + 0.025 * sin(TIME * 0.7 + t.g * 20.0) + shift; float age = fract(clock - t.g); float head = smoothstep(0.022, 0.0, age) * smoothstep(0.02, 0.35, t.b); float tail = exp(-age * 7.0) * smoothstep(0.45, 0.62, t.a * (0.65 + 0.5 * exp(-age * 9.0))) * smoothstep(0.25, 0.7, t.b);
	wipe = max(wipe, smoothstep(0.0, 0.3, t.b) * exp(-age * 2.6)); float m = clamp(head + tail * 0.8, 0.0, 1.0); return vec3((t.r * 2.0 - 1.0) * m, head * (0.011 - age) * 45.0, m);
}
void fragment() {
	bool face = abs(local_n.z) > 0.5; vec3 n = NORMAL; vec3 col = vec3(0.0); float a = absorb; float rough = 0.05; vec3 glow = vec3(0.0);
	if (!face) { col = tint * vec3(0.05, 0.17, 0.13); a = 0.88; rough = 0.12; }
	else {
		vec2 p = local.xy; float wipe = 0.0; vec3 r1 = runner(p, 0.115 * (0.4 + amount), 0.0, wipe); vec3 r2 = runner(p * 1.45 + 0.31, 0.072 * (0.4 + amount), 0.43, wipe);
		vec4 d1 = texture(drops, vec2(p.x, -p.y) * 2.0); vec4 d2 = texture(drops, vec2(-p.x, -p.y) * 4.7 + 0.27); float grow1 = smoothstep(0.0, 0.10, fract(d1.a * 7.0 + TIME * 0.021) - (1.0 - amount) * 0.6) ; float grow2 = smoothstep(0.0, 0.12, fract(d2.a * 5.0 + TIME * 0.033) - (1.0 - amount) * 0.7);
		float keep = 1.0 - smoothstep(0.05, 0.35, wipe); float m1 = d1.b * grow1 * keep; float m2 = d2.b * grow2 * keep * 0.85;
		vec2 tl = (d1.rg * 2.0 - 1.0) * vec2(1.0, 1.0) * m1; if (m2 > m1) tl = (d2.rg * 2.0 - 1.0) * m2; vec3 rr = r1.z > r2.z ? r1 : r2; if (rr.z > max(m1, m2)) tl = rr.xy; float m = max(max(m1, m2), rr.z);
		float facing = sign(dot(NORMAL, vec3(0.0, 0.0, 1.0))); float dist = max(-VERTEX.z, 0.3); vec2 off = vec2(tl.x * sign(local_n.z), -tl.y) * -refraction * clamp(1.6 / dist, 0.25, 1.4);
		vec3 seen = textureLod(screen_tex, clamp(SCREEN_UV + off * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0), 0.002, 0.998), 1.6).rgb; float rim = smoothstep(0.35, 0.95, length(tl));
		glow = seen * m * (1.04 - 0.62 * rim); a = max(a, m); float film = texture(grime, p * 0.6).g * 0.018 * amount * keep; col += vec3(0.45) * film; a += film;
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n)); vec3 b = cross(n, t); n = normalize(n + (t * tl.x * sign(local_n.z) + b * tl.y) * 0.9 * m); rough = mix(rough, 0.08, m);
		if (hit_count > 0) {
			Damage d = glass_damage(local.xy); float white = clamp(d.line * 0.85 + d.crush, 0.0, 1.0); col = mix(col, vec3(0.62, 0.68, 0.67), white * 0.85); glow *= 1.0 - white; a = max(a, white * 0.88); rough = mix(rough, 0.42, white);
			n = normalize(n + (t * d.tilt.x + b * d.tilt.y) * 0.55); if (d.hole > 0.96) discard; a *= 1.0 - d.hole; col *= 1.0 - d.hole; glow *= 1.0 - d.hole;
		}
	}
	NORMAL = n; ALBEDO = col; EMISSION = glow; ROUGHNESS = rough; ALPHA = clamp(a, 0.0, 1.0);
}
