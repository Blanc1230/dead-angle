// City floor below the skyline: street grid, lamps, crawling traffic, dark blocks, haze. Seen from far above only.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform float block_size = 92.0;
uniform float street = 17.0;
uniform vec3 roof : source_color = vec3(0.2);
uniform vec3 road : source_color = vec3(0.12);
uniform vec3 light_level = vec3(0.1);
uniform vec3 lamp : source_color = vec3(1.0, 0.70, 0.38);
uniform float lamp_energy = 1.0;
uniform float traffic = 1.0;
uniform vec3 sun_dir = vec3(0.0, 0.1, -1.0);
uniform vec3 haze_color = vec3(0.3);
uniform vec3 haze_sun = vec3(0.3);
uniform float sun_focus = 3.0;
uniform float haze_density = 0.0007;
uniform float haze_ground = 1.5;
uniform float free_radius = 0.0;                      // dark open land around the origin
varying vec3 wp; varying flat vec3 org;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; org = MODEL_MATRIX[3].xyz; }
float cars(float along, float across, float lane, float id, float w) { // one lane: headlights or tail lights sliding along
	float s = along / 11.0 + TIME * 0.55 * (0.7 + 0.6 * h2(vec2(id, lane))) * (lane > 0.0 ? 1.0 : -1.0); float c = floor(s), f = fract(s) - 0.5; float on = step(h2(vec2(c, id + lane * 7.0)), 0.46); float a = max(1.0 - abs(f) * 11.0 / max(1.0, w), 0.0) * max(1.0 - abs(across - lane * 3.4) / max(0.9, w), 0.0);
	return on * a / max(1.0, w * w * 0.35);
}
void fragment() {
	vec2 p = wp.xz, g = p / block_size, id = floor(g + 0.5), d = (g - id) * block_size; vec3 view = normalize(wp - CAMERA_POSITION_WORLD); float dist = length(CAMERA_POSITION_WORLD - wp), w = max(length(fwidth(p)) * 0.7, 0.01);
	vec2 a = abs(d); float ra = 1.0 - smoothstep(street * 0.5 - w, street * 0.5 + w, a.x), rb = 1.0 - smoothstep(street * 0.5 - w, street * 0.5 + w, a.y), r = max(ra, rb); vec2 cell = floor(g);
	vec3 col = mix(roof * (0.4 + 0.9 * h2(cell + floor(fract(g) * 3.0) * 0.37)), road, r) * light_level;
	float glow = exp(-min(a.x, a.y) / 11.0); vec2 q = vec2(a.x < a.y ? d.y : d.x, a.x < a.y ? d.x : d.y); float post = (1.0 - smoothstep(0.0, max(1.2, w), length(vec2((fract(q.x / 23.0) - 0.5) * 23.0, abs(q.y) - street * 0.5)))) / max(1.0, w * 0.6); col += lamp * lamp_energy * (glow * 0.10 + post * 2.2);
	vec3 white = vec3(1.0, 0.93, 0.82), red = vec3(1.0, 0.07, 0.03); float idl = a.x < a.y ? id.x : id.y + 91.0; col += (cars(q.x, q.y, 1.0, idl, w) * white * 2.2 + cars(q.x, q.y, -1.0, idl, w) * red) * traffic * lamp_energy * r;
	if (free_radius > 0.0) col = mix(light_level * 0.16, col, smoothstep(free_radius * 0.85, free_radius * 1.1, length(p - org.xz) + (h2(id) - 0.5) * 80.0));
	vec3 hz = mix(haze_color, haze_sun, pow(max(dot(normalize(vec3(view.x, 0.0, view.z)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + 1e-5)), 0.0), sun_focus)); ALBEDO = mix(hz, col, exp(-dist * haze_density * (1.0 + haze_ground * 0.6)));
}
