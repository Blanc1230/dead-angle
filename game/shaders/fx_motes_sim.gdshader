shader_type particles;
// Dust in still air: a cloud that wraps around the camera, so its density never changes while walking.
render_mode keep_data;
uniform vec3 centre; uniform vec3 extent = vec3(4.0, 1.8, 4.0);
float hash(uint n) { n = (n << 13U) ^ n; n = n * (n * n * 15731U + 789221U) + 1376312589U; return float(n & 0x7fffffffU) / 2147483647.0; }
void start() { uint s = NUMBER * 7919U; TRANSFORM[3].xyz = centre + (vec3(hash(s), hash(s + 1U), hash(s + 2U)) * 2.0 - 1.0) * extent; CUSTOM = vec4(hash(s + 3U), hash(s + 4U), hash(s + 5U), 1.0); }
void process() {
	vec3 p = TRANSFORM[3].xyz; float t = TIME * (0.12 + 0.10 * CUSTOM.y) + CUSTOM.x * 40.0;
	VELOCITY = vec3(sin(t + p.z * 1.3) + 0.5 * sin(t * 2.3 + p.y * 2.0), 0.55 * sin(t * 0.8 + p.x * 1.1) - 0.28, cos(t * 0.9 + p.x * 1.2) + 0.5 * sin(t * 1.9 + p.y * 1.7)) * 0.022;
	vec3 r = p - centre; TRANSFORM[3].xyz = centre + mod(r + extent, extent * 2.0) - extent;
}
