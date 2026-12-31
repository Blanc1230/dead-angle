shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;
// Hot metal. Column 1 of the instance basis is the streak vector, column 0.x its width.
uniform float energy = 9.0;
varying vec2 q; varying float heat;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; vec3 ax = MODEL_MATRIX[1].xyz; float len = max(length(ax), 0.002); ax /= length(ax) > 1e-5 ? length(ax) : 1.0; vec3 to = normalize(CAMERA_POSITION_WORLD - c); vec3 side = normalize(cross(ax, to) + vec3(1e-5));
	float dist = length(CAMERA_POSITION_WORLD - c); float w = max(MODEL_MATRIX[0].x, dist * 1.1 / VIEWPORT_SIZE.y); q = VERTEX.xy * 2.0; heat = COLOR.a * pow(1.0 - INSTANCE_CUSTOM.y, 1.4) * min(1.0, MODEL_MATRIX[0].x / w * 1.4) * (0.65 + 0.7 * fract(INSTANCE_CUSTOM.z * 17.0 + INSTANCE_CUSTOM.x * 31.0));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + ax * VERTEX.y * len + side * VERTEX.x * w * 2.0, 1.0);
}
void fragment() {
	float core = exp(-q.x * q.x * 5.0) * smoothstep(-1.0, 0.6, q.y) * smoothstep(1.0, 0.8, q.y);
	ALBEDO = COLOR.rgb * mix(vec3(1.0, 0.30, 0.06), vec3(1.0, 0.78, 0.46), smoothstep(0.1, 0.9, heat)) * core * heat * energy;
}
