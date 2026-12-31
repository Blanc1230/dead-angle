shader_type particles;
// Shared simulation of every combat particle. Spawned one by one from script with
// CUSTOM = (life s, drag 1/s, gravity factor, floor height). mode 0 sprites, 1 tumbling solids, 2 streaks along the motion.
uniform int mode = 0;
uniform float bounce = 0.32;
uniform float streak = 0.018;      // seconds of motion drawn as length (mode 2)
uniform vec3 wind = vec3(0.0);
float hash(uint n) { n = (n << 13U) ^ n; n = n * (n * n * 15731U + 789221U) + 1376312589U; return float(n & 0x7fffffffU) / 2147483647.0; }
void start() {
	USERDATA1 = CUSTOM; uint s = NUMBER * 1973U + RANDOM_SEED;
	USERDATA2 = vec4(0.0, 0.0, hash(s), hash(s + 71U));                 // age, resting, two random numbers
	USERDATA3 = vec4(normalize(vec3(hash(s + 3U), hash(s + 5U), hash(s + 7U)) - 0.5), (hash(s + 11U) - 0.5) * 46.0);
	CUSTOM = vec4(0.0, 0.0, USERDATA2.zw);
	if (mode == 2) TRANSFORM[1].xyz = VELOCITY * streak;
}
void process() {
	float age = USERDATA2.x + DELTA; USERDATA2.x = age; float life = max(USERDATA1.x, 0.01);
	if (age > life) ACTIVE = false;
	CUSTOM.y = clamp(age / life, 0.0, 1.0); CUSTOM.x = age;
	vec3 v = VELOCITY - vec3(0.0, 9.81 * USERDATA1.z * DELTA, 0.0);
	v = mix(wind, v, exp(-USERDATA1.y * DELTA));
	if (USERDATA2.y > 0.5) v = vec3(0.0);
	else if (TRANSFORM[3].y + v.y * DELTA < USERDATA1.w && v.y < 0.0) {
		if (mode == 0) v.y = 0.0;
		else {
			v = vec3(v.x * 0.55, -v.y * bounce * (0.5 + USERDATA2.z), v.z * 0.55); USERDATA3.w *= 0.5;
			if (abs(v.y) < 0.35) { v = vec3(0.0); USERDATA2.y = 1.0; TRANSFORM[3].y = USERDATA1.w; }
		}
	}
	VELOCITY = v;
	if (mode == 1 && USERDATA2.y < 0.5) {
		float a = USERDATA3.w * DELTA; vec3 k = USERDATA3.xyz; float c = cos(a); float s = sin(a);
		for (int i = 0; i < 3; i++) { vec3 b = TRANSFORM[i].xyz; TRANSFORM[i].xyz = b * c + cross(k, b) * s + k * dot(k, b) * (1.0 - c); }
	}
	if (mode == 2) { float l = length(v); TRANSFORM[1].xyz = l > 0.05 ? v * streak : TRANSFORM[1].xyz * 0.6; }
}
