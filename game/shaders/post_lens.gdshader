shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The photographic image: lens, shutter, sensor and the eye behind it, in one pass over the finished
// picture. Each block is skipped by a uniform test when its amount is 0, and CameraFx hides the whole
// pass when nothing is active.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D burn : repeat_disable, filter_linear;   // frame seen when a flash went off
uniform vec2 tan_half = vec2(1.0, 0.5625);                // of the rendered field of view
uniform float aspect = 1.7778;
uniform float lens = 0.0;                                 // corner angle that is bent, radians
uniform float chroma = 0.0;
uniform float vignette = 0.0;
uniform float grade = 0.0;                                // 1 a restrained film print, 0 the picture as it is
uniform float grain = 0.0;
uniform float grain_color = 0.2;
uniform float grain_size = 1.4;                           // pixels
uniform vec4 grain_shift = vec4(0.0);
uniform sampler2D speckle : repeat_enable, filter_linear;  // independent random values per texel
uniform vec3 shutter = vec3(0.0);                         // camera rotation during the exposure, radians
uniform int taps = 9;
uniform vec4 held = vec4(0.5, 1.0, 0.5, 0.6);             // weapon axis on screen: it turns with the camera and stays sharp
uniform float held_width = 0.2;
uniform float brightness = 1.0;
uniform float gamma = 1.0;
uniform float hurt = 0.0;
uniform float death = 0.0;
uniform float flash = 0.0;
uniform float after = 0.0;
uniform vec2 after_at = vec2(0.5);
uniform vec3 flash_color = vec3(1.0, 0.99, 0.965);

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

// Two layers of one random tile at unrelated scales: nearly normal values and no visible repetition.
vec3 noise(vec2 p) {
	return textureLod(speckle, (p + grain_shift.xy) / 256.0, 0.0).rgb + textureLod(speckle, (p.yx * 0.83 + grain_shift.zw) / 256.0, 0.0).brg - 1.0;
}
float gradient_noise(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

void fragment() {
	vec2 p = SCREEN_UV * 2.0 - 1.0;
	float corner = length(vec2(aspect, 1.0));
	float r = length(p * vec2(aspect, 1.0)) / corner;             // 0 centre .. 1 corner
	if (lens > 0.0) { p *= r > 0.0005 ? tan(r * lens) / (r * tan(lens)) : lens / tan(lens); }
	vec2 uv = p * 0.5 + 0.5;

	vec2 smear = vec2(0.0);
	if (dot(shutter, shutter) > 0.0) {
		// Motion of a distant point across the image plane while the camera turns.
		vec3 d = vec3(p.x * tan_half.x, -p.y * tan_half.y, -1.0); vec3 m = cross(d, shutter);
		vec2 s = vec2(m.x + d.x * m.z, m.y + d.y * m.z) / tan_half;
		smear = vec2(s.x, -s.y) * 0.5;
		vec2 a = held.xy * vec2(aspect, 1.0); vec2 b = held.zw * vec2(aspect, 1.0); vec2 q = uv * vec2(aspect, 1.0);
		float t = clamp(dot(q - a, b - a) / max(dot(b - a, b - a), 1e-5), 0.0, 1.0);
		smear *= smoothstep(held_width * 0.55, held_width * 1.5, distance(q, mix(a, b, t)));
		smear *= min(1.0, 0.045 / max(length(smear), 1e-5));
	}
	vec2 fringe = p * r * r * chroma * 0.0058;

	vec3 col;
	if (chroma > 0.0 || dot(smear, smear) > 1e-9) {
		int n = dot(smear, smear) > 1e-9 ? taps : 5;
		float j = gradient_noise(FRAGCOORD.xy) - 0.5; vec3 sum = vec3(0.0); vec3 weight = vec3(0.0);
		for (int i = 0; i < n; i++) {
			float t = (float(i) + 0.5 + j * 0.9) / float(n) - 0.5;
			float w = float(2 * ((i * 4) % n) + 1) / float(n) - 1.0;    // -1 red .. 1 blue; the stride keeps colour independent of the place along the smear
			vec3 band = chroma > 0.0 ? max(vec3(1.0 - 1.4 * abs(w + 0.62), 1.0 - 1.25 * abs(w), 1.0 - 1.4 * abs(w - 0.62)), 0.0) + 0.02 : vec3(1.0);
			sum += textureLod(screen, uv + smear * t + fringe * w, 0.0).rgb * band; weight += band;
		}
		col = sum / weight;
	} else { col = textureLod(screen, uv, 0.0).rgb; }

	if (vignette > 0.0) {
		// Natural fall-off acts on light, so it is applied to approximately linear values.
		float c = 1.0 + 0.62 * vignette * r * r; col *= pow(1.0 / (c * c), 0.4545 * 1.6);
	}
	if (grade > 0.0) {
		// A tenth less colour, a soft S around the darker middle tones, lamps a touch warmer and shadows a touch cooler. Black stays black.
		float l = dot(col, LUMA); vec3 g = mix(vec3(l), col, 0.9) * (1.0 + 0.5 * (1.0 - l) * (l - 0.32));
		col = mix(col, g * mix(vec3(0.965, 1.0, 1.05), vec3(1.025, 1.0, 0.955), smoothstep(0.08, 0.7, l)), grade);
	}
	if (hurt > 0.0) {
		float l = dot(col, LUMA); col = mix(col, vec3(l), hurt * 0.62);
		float edge = smoothstep(0.42, 1.05, r); col *= mix(vec3(1.0), vec3(0.50, 0.30, 0.28), edge * hurt);
	}
	if (after > 0.0) {
		// The bleached retina answers with a dull negative of what it saw, darkest where the light was.
		vec3 b = textureLod(burn, uv, 0.0).rgb; vec2 q = (uv - after_at) * vec2(aspect, 1.0);
		float spot = exp(-dot(q, q) * 42.0) + 0.45 * exp(-dot(q, q) * 7.0);
		float seen = clamp(dot(b, LUMA) * 0.75 + spot, 0.0, 1.0) * after;
		col = mix(col, col * vec3(0.30, 0.42, 0.34) + vec3(0.035, 0.018, 0.040) * spot, seen);
	}
	if (flash > 0.0) { col = mix(col, flash_color, flash); }
	if (grain > 0.0) {
		float l = dot(col, LUMA); vec3 n = noise(FRAGCOORD.xy / grain_size);
		float visible = mix(0.42, 1.0, smoothstep(0.0, 0.22, l)) * mix(1.0, 0.22, smoothstep(0.40, 0.95, l));
		col += mix(vec3(n.x), n, grain_color) * grain * 0.105 * visible;
	}
	if (death > 0.0) {
		float l = dot(col, LUMA); col = mix(col, vec3(l) * vec3(0.98, 1.0, 1.02), death * 0.7);
		col *= mix(1.0, 0.16 + 0.5 * exp(-r * r * 5.0), death);
	}
	if (brightness != 1.0) { col = 1.0 - pow(max(1.0 - clamp(col, 0.0, 1.0), 0.0), vec3(brightness)); }   // a gain with a soft shoulder: black stays black, white never clips
	if (gamma != 1.0) { col = pow(max(col, 0.0), vec3(1.0 / gamma)); }
	COLOR = vec4(col, 1.0);
}
