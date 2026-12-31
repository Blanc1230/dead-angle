shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, specular_schlick_ggx;
// Water and blood droplets, stretched by their motion. Column 1 = streak vector, column 0.x = radius.
varying vec2 q;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; vec3 ax = MODEL_MATRIX[1].xyz; float l = length(ax); float r = MODEL_MATRIX[0].x * (1.0 - smoothstep(0.7, 1.0, INSTANCE_CUSTOM.y)); vec3 to = normalize(CAMERA_POSITION_WORLD - c);
	ax = l > 1e-4 ? ax / l : vec3(0.0, 1.0, 0.0); vec3 side = normalize(cross(ax, to) + vec3(1e-5)); q = VERTEX.xy * 2.0; vec4 v = VIEW_MATRIX * vec4(c + ax * VERTEX.y * max(l, r * 2.0) + side * VERTEX.x * r * 2.0, 1.0);
	VERTEX = v.xyz; POSITION = PROJECTION_MATRIX * v; NORMAL = normalize(mat3(VIEW_MATRIX) * to); TANGENT = mat3(VIEW_MATRIX) * side; BINORMAL = mat3(VIEW_MATRIX) * ax;
}
void fragment() {
	float d = dot(q, q); if (d > 1.0) discard; NORMAL = normalize(TANGENT * q.x + BINORMAL * q.y + NORMAL * sqrt(1.0 - d));
	ALBEDO = COLOR.rgb; ALPHA = COLOR.a * smoothstep(1.0, 0.55, d); ROUGHNESS = 0.08; SPECULAR = 0.6;
}
