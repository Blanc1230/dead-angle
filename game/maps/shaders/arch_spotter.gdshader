// Screen on the firing line: the sheet of this lane drawn flat, every hit as a dot, the last one in amber.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 holes[48]; uniform int newest = -1; uniform int kind = 0; uniform vec2 size = vec2(0.46, 0.74); uniform float level = 0.55;
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) - vec2(0.5, 0.56); q *= vec2(0.24, 0.33); float k = max(size.x / 0.205, size.y / 0.265); vec2 p = q * k; float px = max(fwidth(p.x), 0.0004); vec3 bg = vec3(0.012, 0.014, 0.012), ink = vec3(0.10, 0.12, 0.085), col = bg;
	if (kind == 1) {
		float r = length(p); for (int i = 1; i <= 10; i++) col += vec3(0.16, 0.19, 0.13) * (1.0 - smoothstep(px * 0.6, px * 1.8, abs(r - float(i) * 0.0225))); col = mix(col, col + ink, 1.0 - smoothstep(-px, px, r - 0.0675));
	} else {
		float body = min(box(p - vec2(0.0, -0.10), vec2(0.165, 0.27), 0.06), length((p - vec2(0.0, 0.265)) * vec2(1.0, 0.86)) - 0.062); body = min(body, box(p - vec2(0.0, 0.19), vec2(0.05, 0.05), 0.01)); vec3 tone = kind == 2 ? vec3(0.03, 0.07, 0.12) : ink; col = mix(col, tone, 1.0 - smoothstep(-px, px, body)); col += tone * 2.0 * (1.0 - smoothstep(px * 0.6, px * 1.8, abs(body)));
		float r = length(p - vec2(0.0, -0.03)); for (int i = 1; i <= 3; i++) col += vec3(0.10, 0.12, 0.08) * (1.0 - smoothstep(px * 0.6, px * 1.8, abs(r - float(i) * 0.05)));
	}
	for (int i = 0; i < 48; i++) {
		if (holes[i].w < 0.5) continue;
		float d = length(p - holes[i].xy); bool last = i == newest; float rim = max(last ? 0.011 : 0.007, px * 1.5); float m = 1.0 - smoothstep(rim - px, rim + px, d); col = mix(col, last ? vec3(0.85, 0.36, 0.04) : vec3(0.62, 0.59, 0.51), m); if (last) col += vec3(0.5, 0.2, 0.02) * (1.0 - smoothstep(px, px * 2.4, abs(d - rim * 1.9)));
	}
	ALBEDO = col * level * 1.8;
}
