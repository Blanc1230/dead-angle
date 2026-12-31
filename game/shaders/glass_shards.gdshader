shader_type spatial;
render_mode blend_premul_alpha, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// A whole broken pane in one draw call. CUSTOM0 = rest centre (xyz) and shard index; the flight of every shard
// is solved in closed form from its launch data, so no physics bodies are needed.
const int MAX_SHARDS = 96;
uniform vec4 launch[MAX_SHARDS];     // xyz velocity in pane space, w start delay; w < 0 keeps the shard in the frame
uniform vec4 land[MAX_SHARDS];       // x floor height in pane space, y spin, z fade time, w seed
uniform vec3 up = vec3(0.0, 1.0, 0.0);   // world up in pane space
uniform float age = 0.0;
uniform vec3 tint : source_color = vec3(0.80, 0.90, 0.87);
varying float edge;
vec4 quat(vec3 ax, float a) { return vec4(ax * sin(a * 0.5), cos(a * 0.5)); }
vec3 turn(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec4 nlerp(vec4 a, vec4 b, float t) { return normalize(mix(a, dot(a, b) < 0.0 ? -b : b, t)); }
void vertex() {
	int i = int(CUSTOM0.w + 0.5); vec3 c = CUSTOM0.xyz; vec4 l = launch[i]; vec4 g = land[i]; edge = UV2.x;
	if (l.w >= 0.0) {
		float t = max(age - l.w, 0.0); float drop = dot(c, up) - g.x; float vy = dot(l.xyz, up);
		float hit = (vy + sqrt(max(vy * vy + 19.62 * max(drop, 0.0), 0.0))) / 9.81; float f = min(t, hit); vec3 flat_v = l.xyz - up * vy;
		vec3 ax = normalize(vec3(fract(g.w * 7.13) - 0.5, fract(g.w * 3.71) - 0.5, 0.35 * (fract(g.w * 11.9) - 0.5)));
		vec4 q = quat(ax, g.y * f); vec3 rel = VERTEX - c;
		float slide = t > hit ? (1.0 - exp(-5.0 * (t - hit))) * 0.16 : 0.0;
		vec3 p = c + flat_v * (f + slide) + up * (vy * f - 4.905 * f * f);
		if (t > hit) {                                  // topple flat, any side up
			vec3 fn = turn(q, vec3(0.0, 0.0, 1.0)); vec3 to = up * (dot(fn, up) < 0.0 ? -1.0 : 1.0); vec3 k = cross(fn, to); float s = length(k);
			vec4 rest = vec4(s > 1e-4 ? k / s : vec3(1.0, 0.0, 0.0), 0.0); float a = atan(s, dot(fn, to)) + (fract(g.w * 5.3) - 0.5) * 0.10; rest = quat(rest.xyz, a);
			float w = 1.0 - exp(-14.0 * (t - hit)); vec4 r2 = nlerp(vec4(0.0, 0.0, 0.0, 1.0), rest, w);
			rel = turn(r2, turn(q, rel)); NORMAL = turn(r2, turn(q, NORMAL)); p += up * (0.004 + 0.003 * fract(g.w * 13.0));
		} else { rel = turn(q, rel); NORMAL = turn(q, NORMAL); }
		float keep = 1.0 - smoothstep(g.z, g.z + 1.5, age); VERTEX = p + rel * keep;
	}
}
void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = mix(vec3(0.010, 0.013, 0.012), vec3(0.20, 0.34, 0.30), edge); ALPHA = mix(0.10, 0.80, edge); ROUGHNESS = mix(0.05, 0.22, edge); SPECULAR = 0.6;
}
// A lamp in a splinter is a small glint. The built-in highlight of a light that has a size drew a hard white disc on every flat piece,
// as large as a plate when a shot went through the pane.
void light() {
	vec3 l = LIGHT_COLOR * ATTENUATION / PI; float r = max(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0);
	DIFFUSE_LIGHT += min(l, vec3(4.0)) * abs(dot(NORMAL, LIGHT)) * mix(0.12, 1.0, edge);      // clear glass scatters nothing, only its edges shine
	SPECULAR_LIGHT += min(l, vec3(2.5)) * mix(pow(r, 7000.0) * 1.5, pow(r, 40.0) * 0.2, edge);
}
