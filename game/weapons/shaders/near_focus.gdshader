shader_type spatial;
// The eye focuses on the target, so while aiming everything held in the hands is out of focus: strongest
// at the rear of the sight, vanishing towards the muzzle. Runs before the optic glass, which stays sharp.
// View-model pixels are recognised by their compressed depth (z clip scale), which no world pixel can have.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float z_scale = 0.35;
uniform float aperture = 0.0016;       // radians times metres
const int TAPS = 30;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0); }
// Radius of the circle of confusion in fractions of the screen height, 0 for world pixels.
float confusion(vec2 uv, mat4 inv_proj, float per_radian) {
	float d = textureLod(depth_tex, uv, 0.0).r; float cut = 1.0 - z_scale;
	if (d < cut) return 0.0;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, (d - cut) / z_scale, 1.0); float z = max(-v.z / v.w, 0.05);
	return max(aperture * (1.0 / z - 1.6), 0.0) * per_radian * strength;
}
void fragment() {
	float per_radian = abs(PROJECTION_MATRIX[1][1]) * 0.5;     // negative on flipped targets
	vec2 px = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	float most = aperture * 7.0 * per_radian * strength;
	float own = confusion(SCREEN_UV, INV_PROJECTION_MATRIX, per_radian);
	float around = own;
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854 + 0.2; around = max(around, confusion(SCREEN_UV + vec2(cos(a), sin(a)) * px * most * (i % 2 == 0 ? 0.85 : 0.45), INV_PROJECTION_MATRIX, per_radian)); }
	if (around <= 0.0) discard;
	float radius = min(around * 1.12, most);
	float turn = (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * 0.9;
	vec3 here = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	vec3 near_sum = vec3(0.0); float near_w = 0.0; vec3 far_sum = vec3(0.0); float far_w = 0.0;
	for (int i = 0; i < TAPS; i++) {
		float r = sqrt((float(i) + 0.5) / float(TAPS)) * radius; float a = turn + float(i) * 2.39996;
		vec2 uv = SCREEN_UV + vec2(cos(a), sin(a)) * px * r; float c = confusion(uv, INV_PROJECTION_MATRIX, per_radian); vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
		if (c > 0.0) { float w = smoothstep(r * 0.62, r * 1.05 + 0.0003, c); near_sum += col * w; near_w += w; }
		else { float w = smoothstep(r * 0.62, r * 1.05 + 0.0003, around); far_sum += col * w; far_w += w; }      // same kernel, so both sides of an edge agree
	}
	vec3 fore = near_w > 0.0 ? near_sum / near_w : here;
	float cover = near_w / max(near_w + far_w, 0.001);
	// a multisampled edge pixel already holds some of the housing, so close to it the background comes from its neighbours
	vec3 back = far_w > 0.0 ? far_sum / far_w : fore; if (own <= 0.0) back = mix(here, back, smoothstep(0.0, 0.3, cover));
	ALBEDO = mix(back, fore, clamp(cover, 0.0, 1.0)); ALPHA = 1.0;
}
