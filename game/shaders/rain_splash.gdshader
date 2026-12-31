shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
uniform sampler2D frames : filter_linear_mipmap, repeat_disable; uniform vec3 ambient : source_color = vec3(0.10, 0.13, 0.18); uniform float opacity = 0.85;
varying float k; varying vec2 cell;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; vec3 to = CAMERA_POSITION_WORLD - c; float d = length(to); vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to)); float s = mix(0.035, 0.095, INSTANCE_CUSTOM.z * INSTANCE_CUSTOM.z); vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), cross(to / d, side), 0.35));
	vec4 v = VIEW_MATRIX * vec4(c + side * VERTEX.x * s + up * (VERTEX.y + 0.5) * s + to / d * 0.01, 1.0); float f = clamp(INSTANCE_CUSTOM.y, 0.0, 0.99) * 12.0; cell = vec2(mod(floor(f), 4.0), floor(floor(f) / 4.0)); k = smoothstep(9.0, 6.0, d) * smoothstep(0.3, 0.7, d);
	VERTEX = v.xyz; NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0)); POSITION = PROJECTION_MATRIX * v;
}
void fragment() { float m = texture(frames, (cell + clamp(UV, 0.01, 0.99)) / 4.0).r; ALBEDO = vec3(0.6); EMISSION = ambient * 1.2; ALPHA = m * k * opacity; }
void light() { float f = max(dot(-VIEW, LIGHT), 0.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION / PI * (1.3 + 4.5 * pow(f, 3.0)); }
