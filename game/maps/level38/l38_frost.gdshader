// Partition glass with an etched film. The film takes the low sun from behind, so the shadow of a person who passes on
// the other side is drawn on it. mode 1 = safety band, 2 = tall screen that thins out upwards, 3 = fine lines, 4 = dots.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, specular_schlick_ggx;
#include "res://shaders/glass_cracks.gdshaderinc"
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform int mode = 1;
uniform vec2 band = vec2(0.84, 1.52);                 // metres above the lower edge
uniform float half_height = 1.4;
uniform vec3 film_color : source_color = vec3(0.80, 0.81, 0.80);
uniform float through = 0.62;                         // share of light that passes the film
varying vec3 local; varying vec3 local_n;
void vertex() { local = VERTEX; local_n = NORMAL; }
float lines(float y, float pitch, float w) { float f = fwidth(y) / pitch + 1e-5; float d = abs(fract(y / pitch) - 0.5) * 2.0; float s = 1.0 - smoothstep(w - f * 2.0, w + f * 2.0, d); return mix(s, w, clamp(f * 1.6 - 0.35, 0.0, 1.0)); }
void fragment() {
	if (!FRONT_FACING) discard;
	vec3 n = NORMAL; vec3 col = vec3(0.0); float a = 0.05; float rough = 0.045; float f = 0.0;
	if (abs(local_n.z) < 0.5) { col = vec3(0.04, 0.15, 0.115); a = 0.88; rough = 0.12; }
	else {
		float y = local.y + half_height; float e = 0.0015 + fwidth(y) * 0.5; float inside = smoothstep(band.x - e, band.x + e, y) * smoothstep(band.y + e, band.y - e, y); float t = clamp((y - band.x) / (band.y - band.x), 0.0, 1.0);
		if (mode == 1) f = inside;
		else if (mode == 2) { float fade = smoothstep(1.0, 0.72, t); f = inside * max(fade, lines(y, 0.022, fade)); }
		else if (mode == 3) f = inside * lines(y, 0.036, 0.56);
		else f = inside * lines(y, 0.05, 0.5) * lines(local.x, 0.05, 0.5);
		if (mode == 1) f = max(f, (1.0 - smoothstep(0.003, 0.003 + e, abs(y - band.x + 0.035))) + (1.0 - smoothstep(0.003, 0.003 + e, abs(y - band.y - 0.035))));
		float s = texture(grime, local.xy * vec2(0.23, 0.61)).g; col = film_color * f; a = mix(0.05, 0.955, f); rough = mix(0.04 + s * 0.03, 0.62, f); BACKLIGHT = vec3(1.0, 0.98, 0.94) * through * f; SPECULAR = mix(0.5, 0.25, f);
		if (hit_count > 0) {
			Damage d = glass_damage(local.xy); if (d.hole > 0.96) discard; float white = clamp(d.line * 0.85 + d.crush, 0.0, 1.0); vec3 tt = normalize(cross(vec3(0.0, 1.0, 0.0), n));
			col = mix(col, vec3(0.55, 0.60, 0.59), white * 0.85) * (1.0 - d.hole); a = max(a, white * 0.88) * (1.0 - d.hole); rough = mix(rough, 0.42, white); n = normalize(n + (tt * d.tilt.x + cross(n, tt) * d.tilt.y) * 0.55);
		}
	}
	NORMAL = n; ALBEDO = col; ROUGHNESS = rough; ALPHA = clamp(a, 0.0, 1.0);
}
