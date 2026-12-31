// Rain helpers shared by glass, water and wet ground.
float rh1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 rh2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
// Slope of expanding rings: one drop per cell and period, each with its own phase and place. p in metres.
vec2 rain_rings(vec2 p, float size, float rate, float t) {
	vec2 sum = vec2(0.0), c0 = floor(p / size);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 c = c0 + vec2(float(i), float(j)); float ph = t * rate + rh1(c * 1.7) * 13.0, k = floor(ph), f = ph - k; vec2 o = (c + 0.15 + rh2(c + k * 3.1) * 0.7) * size, d = p - o; float r = length(d), R = f * size * 0.95;
		float w = (r - R) / (size * 0.055); sum += d / max(r, 1e-4) * sin(w * 3.0) * exp(-w * w) * (1.0 - f) * (1.0 - f);
	}
	return sum;
}
