shader_type particles;
render_mode keep_data;
// Endless falling rain in two nested boxes that wrap around the camera. Drops below the sky height are hidden, never moved.
#include "rain_sky.gdshaderinc"
uniform vec3 centre; uniform vec3 wind = vec3(0.6, 0.0, 0.2); uniform vec3 near_box = vec3(5.0, 3.5, 5.0); uniform vec3 far_box = vec3(13.0, 7.0, 13.0);
float hash(uint n) { n = (n << 13U) ^ n; n = n * (n * n * 15731U + 789221U) + 1376312589U; return float(n & 0x7fffffffU) / 2147483647.0; }
void start() { uint s = NUMBER * 9973U; vec3 e = NUMBER % 5U < 2U ? near_box : far_box; TRANSFORM[3].xyz = centre + (vec3(hash(s), hash(s + 1U), hash(s + 2U)) * 2.0 - 1.0) * e; CUSTOM = vec4(hash(s + 3U), hash(s + 4U), hash(s + 5U), 0.0); }
void process() {
	vec3 e = NUMBER % 5U < 2U ? near_box : far_box; vec3 v = vec3(wind.x, -(7.2 + 2.6 * CUSTOM.x), wind.z) + vec3(CUSTOM.y - 0.5, 0.0, CUSTOM.z - 0.5) * 0.7; VELOCITY = v;
	vec3 r = TRANSFORM[3].xyz - centre; vec3 w = mod(r + e, e * 2.0) - e; TRANSFORM[3].xyz = centre + w;
	vec3 p = centre + w; bool open = p.y > sky_at(p.xz) + 0.03; TRANSFORM[1].xyz = open ? normalize(v) * (0.10 + 0.12 * CUSTOM.x) : vec3(0.0); TRANSFORM[0].xyz = vec3(max(e.x, 0.0), 0.0, 0.0);
}
