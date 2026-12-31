shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;
// Muzzle flash: UV2.x = 0 star facing the camera, 1 and 2 crossed planes along the barrel.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float clip = 1.0;
instance uniform vec4 look = vec4(0.0, 0.0, 0.0, 0.0);      // star frame, side frame, roll, power
instance uniform vec2 dims = vec2(0.2, 0.3);                  // star width, cone length
varying float dim;
void vertex() {
	float s = sin(look.z); float c = cos(look.z); mat2 r = mat2(vec2(c, s), vec2(-s, c)); vec4 v; float fr;
	if (UV2.x < 0.5) { v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0); v.xy += r * VERTEX.xy * dims.x; fr = look.x; dim = 0.45 + 0.55 * abs(dot(normalize(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD), normalize(MODEL_MATRIX[2].xyz))); }
	else { vec3 p = vec3(VERTEX.xy * vec2(dims.y * 0.62), 0.0); p = vec3(UV2.x < 1.5 ? vec2(p.y, 0.0) : vec2(0.0, p.y), -(p.x + dims.y * 0.62 * 0.44)); p.xy = r * p.xy; vec3 n = normalize(mat3(MODEL_MATRIX) * vec3(r * (UV2.x < 1.5 ? vec2(0.0, 1.0) : vec2(1.0, 0.0)), 0.0)); v = VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0); fr = 8.0 + look.y; dim = pow(abs(dot(normalize(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD), n)), 0.7); }
	VERTEX = v.xyz; POSITION = PROJECTION_MATRIX * v; UV = (vec2(mod(fr, 4.0), floor(fr / 4.0)) + clamp(UV, 0.004, 0.996)) / 4.0; Z_CLIP_SCALE = clip;
}
void fragment() {
	vec2 t = texture(atlas, UV).rg; float h = t.g; vec3 c = vec3(smoothstep(0.0, 0.5, h), smoothstep(0.08, 0.95, h) * 0.66, smoothstep(0.35, 1.2, h) * 0.52);
	ALBEDO = c * t.r * (1.0 + 5.0 * t.r * t.r) * look.w * dim;
}
