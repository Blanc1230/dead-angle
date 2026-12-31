// Red aviation lights: camera-facing points that never get smaller than about two pixels and pulse slowly.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
uniform float energy = 2.0;
uniform float haze_density = 0.0005;
varying flat float power;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float d = length(CAMERA_POSITION_WORLD - c), s = max(0.9, d * 0.0028); float ph = fract(TIME * 0.42 + INSTANCE_CUSTOM.r); power = energy * exp(-d * haze_density) * (0.08 + smoothstep(0.0, 0.12, ph) * (1.0 - smoothstep(0.42, 0.62, ph)));
	vec4 v = VIEW_MATRIX * vec4(c, 1.0); v.xy += VERTEX.xy * s; POSITION = PROJECTION_MATRIX * v;
}
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = vec3(1.0, 0.06, 0.03) * power * (exp(-r * r * 9.0) * 1.0 + (1.0 - smoothstep(0.1, 0.25, r)) * 2.0) * step(r, 1.0); }
