shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// Motion-blurred drops. They carry the light of the surroundings and glow against lamps behind them. They are the haze themselves, so none is laid over them.
uniform vec3 ambient : source_color = vec3(0.10, 0.13, 0.18); uniform float opacity = 0.60;
varying vec2 q; varying float a;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; vec3 ax = MODEL_MATRIX[1].xyz; float l = length(ax);
	if (l < 0.01) { POSITION = vec4(0.0, 0.0, -2.0, 1.0); VERTEX = vec3(0.0, 0.0, 1.0); }
	else {
		vec3 to = CAMERA_POSITION_WORLD - c; float d = length(to); vec3 side = normalize(cross(ax, to)); float real = 0.0008 + 0.0008 * INSTANCE_CUSTOM.y; float w = max(real, d * 0.70 / VIEWPORT_SIZE.y); vec3 r = abs(to) / MODEL_MATRIX[0].x;
		a = min(1.0, real / w * 1.7) * smoothstep(0.35, 0.9, d) * smoothstep(1.0, 0.7, max(r.x, r.z)); q = VERTEX.xy * 2.0; vec4 v = VIEW_MATRIX * vec4(c + ax * VERTEX.y + side * VERTEX.x * w * 2.0, 1.0); VERTEX = v.xyz; NORMAL = vec3(0.0, 0.0, 1.0); POSITION = PROJECTION_MATRIX * v;
	}
}
void fragment() { ALBEDO = vec3(0.55); EMISSION = ambient; ALPHA = a * opacity * (1.0 - q.x * q.x) * smoothstep(1.0, 0.35, abs(q.y)); }
void light() { float f = max(dot(-VIEW, LIGHT), 0.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION / PI * (0.9 + 7.0 * pow(f, 4.0)); }
