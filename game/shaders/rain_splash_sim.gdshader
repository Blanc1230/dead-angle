shader_type particles;
// Each particle is one splash: it picks a random exposed spot near the camera and stays there.
#include "rain_sky.gdshaderinc"
uniform vec3 centre; uniform float radius = 9.0;
float hash(uint n) { n = (n << 13U) ^ n; n = n * (n * n * 15731U + 789221U) + 1376312589U; return float(n & 0x7fffffffU) / 2147483647.0; }
void start() {
	uint s = RANDOM_SEED + NUMBER * 31U; vec3 p = vec3(0.0, -400.0, 0.0);
	for (uint i = 0U; i < 4U; i++) {
		float a = hash(s + i * 7U) * TAU; float r = radius * pow(hash(s + i * 7U + 1U), 0.62); vec2 xz = centre.xz + vec2(cos(a), sin(a)) * r; float h = sky_at(xz);
		if (h > centre.y - 7.0 && h < centre.y + 2.5) { p = vec3(xz.x, h, xz.y); break; }
	}
	TRANSFORM = mat4(1.0); TRANSFORM[3].xyz = p; CUSTOM = vec4(0.0, 0.0, hash(s + 91U), 0.0);
	if (p.y < -300.0) ACTIVE = false;
}
void process() { CUSTOM.y += DELTA / LIFETIME; }
