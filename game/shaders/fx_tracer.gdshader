shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;
// A faint hot line that races along the path once. Node: origin at the start, -Z to the end, unit length scaled by z.
instance uniform float head = 0.0;        // metres from the start
instance uniform float total = 1.0;
instance uniform float power = 1.0;
varying float at; varying float across;
void vertex() {
	vec3 a = MODEL_MATRIX[3].xyz; vec3 d = -normalize(MODEL_MATRIX[2].xyz); float tail = max(head - 7.0, 0.0); float tip = min(head, total); float z = mix(tail, max(tip, tail), VERTEX.y + 0.5); vec3 p = a + d * z;
	vec3 to = CAMERA_POSITION_WORLD - p; vec3 side = normalize(cross(d, to) + vec3(1e-5)); float w = max(0.004, length(to) * 1.5 / VIEWPORT_SIZE.y); at = VERTEX.y + 0.5; across = VERTEX.x * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + side * VERTEX.x * w * 2.0, 1.0);
}
void fragment() { ALBEDO = 2.6 * vec3(1.0, 0.70, 0.40) * exp(-across * across * 4.0) * at * at * power; }
