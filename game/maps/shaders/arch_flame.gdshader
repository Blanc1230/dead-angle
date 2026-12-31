// Low ribbon of a gas fire: tongues from two octaves of rising noise, blue at the root.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float width = 1.6;
uniform float height = 0.24;
uniform float seed = 0.0;
uniform float energy = 1.5;
float r(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(r(i), r(i + vec2(1, 0)), f.x), mix(r(i + vec2(0, 1)), r(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float y = 1.0 - UV.y, t = TIME, x = UV.x * width + seed; float edge = smoothstep(0.0, 0.06, UV.x) * smoothstep(0.0, 0.06, 1.0 - UV.x);
	// separate tongues: each cell has its own height, lean and rhythm
	float cell = 0.085, k = floor(x / cell), f = 0.0, inner = 0.0;
	for (float o = -1.0; o <= 1.0; o += 1.0) {
		float c = k + o, h0 = r(vec2(c, 3.1)), beat = n(vec2(t * (1.6 + h0 * 1.3) + c * 7.7, c)), top = mix(0.30, 1.0, beat * mix(0.6, 1.1, h0)); float cx = (c + 0.5 + (h0 - 0.5) * 0.5) * cell + (n(vec2(t * 2.1 + c * 3.0, y * 2.6 - t * 1.4)) - 0.5) * 0.075 * y;
		float w = cell * 0.52 * pow(max(1.0 - y / top, 0.0), 0.55) * (0.75 + 0.5 * n(vec2(c * 1.7, y * 6.0 - t * 3.2))); float d = abs(x - cx) / max(w, 1e-4); f += smoothstep(1.0, 0.15, d) * step(y, top) * 0.75; inner += smoothstep(0.75, 0.0, d) * step(y, top * 0.75);
	}
	f = min(f, 1.2) * edge * smoothstep(0.0, 0.04, y); vec3 c = mix(vec3(1.0, 0.28, 0.05), vec3(1.0, 0.62, 0.22), clamp(inner, 0.0, 1.0) * (1.0 - y * 0.6)); c = mix(vec3(0.06, 0.14, 0.75) * 0.5, c, smoothstep(0.03, 0.22, y)); ALBEDO = c * f * energy * mix(0.75, 1.0, inner);
}
