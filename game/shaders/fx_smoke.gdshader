shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, skip_vertex_transform, vertex_lighting;
// Smoke and dust sprites from two simulated flipbooks. Lit at the four corners: per pixel lighting of overlapping
// sprites near the eye cost 25 ms on LEVEL 38 (firing 24.7 ms, now 12.7). The simulated normals model the shape.
// The instance basis carries sprite data, not a rotation:
// column 0 = start size, end size, roll; column 1 = book (0 puff, 1 wisp), first frame 0..1, flipbook speed.
uniform sampler2D puff : filter_linear_mipmap, repeat_disable;
uniform sampler2D wisp : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float softness = 0.14;
varying flat vec4 data;      // frame A, blend, book, fade
varying float view_z;
void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz; vec3 b = MODEL_MATRIX[1].xyz; vec3 c = MODEL_MATRIX[3].xyz; float t = INSTANCE_CUSTOM.y; float grow = 1.0 - pow(1.0 - t, 2.6);
	float size = mix(a.x, a.y, grow); float roll = a.z + (INSTANCE_CUSTOM.z - 0.5) * 0.7 * t; vec2 q = VERTEX.xy; float s = sin(roll); float k = cos(roll);
	vec4 vc = VIEW_MATRIX * vec4(c, 1.0); vc.xy += mat2(vec2(k, s), vec2(-s, k)) * q * size; view_z = -vc.z;
	POSITION = PROJECTION_MATRIX * vc; VERTEX = vc.xyz; NORMAL = vec3(0.0, 0.0, 1.0); TANGENT = vec3(k, s, 0.0); BINORMAL = vec3(-s, k, 0.0);
	float f = clamp(b.y + t * b.z, 0.0, 0.999) * 63.0; float fade = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.25, 1.0, t));
	data = vec4(floor(f), fract(f), b.x, fade * smoothstep(0.12, 0.45, view_z));
}
vec4 frame(float i, vec2 uv) { vec2 cell = vec2(mod(i, 8.0), floor(i / 8.0)); vec2 p = (cell + clamp(uv, 0.01, 0.99)) / 8.0; return data.z < 0.5 ? texture(puff, p) : texture(wisp, p); }
void fragment() {
	vec4 t = mix(frame(data.x, UV), frame(min(data.x + 1.0, 63.0), UV), data.y);
	float d = texture(depth_tex, SCREEN_UV).r; vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); float gap = -p.z / p.w - view_z;
	float a = t.b * COLOR.a * data.w * clamp(gap / softness, 0.0, 1.0);
	if (a < 0.0025) discard;
	vec2 n = t.rg * 2.0 - 1.0; float relief = dot(TANGENT.xy * n.x + BINORMAL.xy * n.y, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy);
	ALBEDO = COLOR.rgb * clamp(0.72 + 0.42 * relief, 0.28, 1.2); ALPHA = a; ROUGHNESS = 1.0;
}
