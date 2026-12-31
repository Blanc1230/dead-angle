shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, ambient_light_disabled, specular_disabled, skip_vertex_transform, shadows_disabled;
// A mote is only visible where a lamp or a torch beam reaches it. Lit per light, no ambient.
uniform float amount = 1.0; uniform vec3 extent = vec3(4.0, 1.8, 4.0);
varying float keep; varying vec2 q;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; vec3 r = abs(c - CAMERA_POSITION_WORLD) / extent; vec4 v = VIEW_MATRIX * vec4(c, 1.0); float d = -v.z; float size = mix(0.0009, 0.0024, INSTANCE_CUSTOM.z * INSTANCE_CUSTOM.z); float s = max(size, d * 0.95 / VIEWPORT_SIZE.y);
	keep = amount * (size * size) / (s * s) * smoothstep(1.0, 0.72, max(r.x, max(r.y, r.z))) * smoothstep(0.35, 0.9, d); q = VERTEX.xy * 2.0; v.xy += VERTEX.xy * s * 2.0; VERTEX = v.xyz; NORMAL = vec3(0.0, 0.0, 1.0); POSITION = PROJECTION_MATRIX * v;
}
void fragment() { ALBEDO = vec3(1.0); ALPHA = keep * smoothstep(1.0, 0.2, dot(q, q)); }
void light() { float f = max(dot(-VIEW, LIGHT), 0.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.10 + 0.55 * f * f * f); }
