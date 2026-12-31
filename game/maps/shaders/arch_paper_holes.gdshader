// Holes punched into a printed sheet: only the marks are drawn, the print comes from the target model behind it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled, shadows_disabled;
uniform vec4 holes[48]; uniform int newest = -1; uniform vec2 size = vec2(0.46, 0.74);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * size; float px = max(fwidth(p.x), 0.0002), core = 0.0, torn = 0.0;
	for (int i = 0; i < 48; i++) {
		if (holes[i].w < 0.5) continue;
		vec2 d = p - holes[i].xy; float r = length(d); if (r > 0.02) continue;
		float a = atan(d.y, d.x), jag = 0.0010 * sin(a * 5.0 + hash(holes[i].xy) * 6.0) + 0.0006 * sin(a * 11.0), rim = max(0.0044, px * 0.9);
		core = max(core, 1.0 - smoothstep(rim - px, rim + px, r + jag)); torn = max(torn, (1.0 - smoothstep(rim * 1.5, rim * 2.3 + px, r + jag * 2.0)) * 0.55);
	}
	ALBEDO = mix(vec3(0.42, 0.40, 0.36), vec3(0.012), core); ROUGHNESS = 0.95; ALPHA = max(core, torn);
}
