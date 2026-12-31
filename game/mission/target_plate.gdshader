shader_type spatial;
// Painted steel plate: matt paint worn at the edges, old splash marks, thin zone lines, and a fresh lead
// splash wherever the player has just hit it. Coordinates are metres on the plate, origin at the hinge.
uniform vec3 paint : source_color = vec3(0.74, 0.72, 0.66);
uniform vec3 steel : source_color = vec3(0.23, 0.23, 0.24);
uniform vec3 line_colour : source_color = vec3(0.36, 0.34, 0.30);
uniform vec4 hits[16];           // xy place, z radius, w 1 when used
uniform float seed = 0.0;
varying vec3 p;
varying vec3 n;
float hash(vec2 v) { return fract(sin(dot(v, vec2(41.3, 289.1)) + seed) * 43758.5453); }
float noise(vec2 v) { vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float splash(vec2 d, float r, float s) { float a = atan(d.y, d.x); float ragged = r * (0.72 + 0.5 * noise(vec2(a * 3.2 + s, s)) ); return 1.0 - smoothstep(ragged * 0.55, ragged, length(d)); }
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	float grain = noise(p.xy * 900.0) * 0.5 + noise(p.xy * 60.0) * 0.5; float bare = 0.0;
	for (int i = 0; i < 26; i++) {                                   // marks of earlier sessions, painted over once
		float f = float(i); vec2 c = vec2((hash(vec2(f, 1.0)) - 0.5) * 0.34, 0.12 + hash(vec2(f, 2.0)) * 0.66); float r = mix(0.008, 0.024, hash(vec2(f, 3.0)));
		bare = max(bare, splash(p.xy - c, r, f) * mix(0.25, 0.8, hash(vec2(f, 4.0))));
	}
	float zone = abs(length((p.xy - vec2(0.0, 0.41)) * vec2(1.0, 0.86)) - 0.098); float head = max(abs(p.x) - 0.048, abs(p.y - 0.79) - 0.062);
	float lines = (1.0 - smoothstep(0.0012, 0.0022, zone)) + (1.0 - smoothstep(0.0012, 0.0022, abs(head)));
	float fresh = 0.0; float dent = 0.0;
	for (int i = 0; i < 16; i++) if (hits[i].w > 0.5) { vec2 d = p.xy - hits[i].xy; fresh = max(fresh, splash(d, hits[i].z, float(i))); dent = max(dent, 1.0 - smoothstep(0.0, 0.005, length(d))); }
	float rim = abs(n.z) < 0.5 ? smoothstep(0.25, 0.75, noise(p.xy * 38.0)) * 0.8 : 0.0;
	float dirt = noise(p.xy * 5.0) * 0.6 + noise(p.xy * 13.0 + 7.0) * 0.4;
	bare = clamp(max(bare * 0.75, rim), 0.0, 1.0);
	vec3 c = mix(paint * mix(0.90, 1.04, grain), line_colour, clamp(lines, 0.0, 1.0) * 0.8); c = mix(c, steel * mix(0.8, 1.35, grain), bare); c = mix(c, vec3(0.42, 0.42, 0.43) * mix(0.7, 1.2, grain), fresh); c *= mix(1.0, 0.35, dent);
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.10, p.y)) * mix(0.90, 1.0, dirt);
	ALBEDO = c; METALLIC = clamp(bare * 0.8 + fresh * 0.9, 0.0, 1.0); ROUGHNESS = mix(0.62, 0.38, max(bare, fresh)) + (grain - 0.5) * 0.12; SPECULAR = 0.4;
}
