// Etched or privacy glass. Things close behind it stay readable, things further away dissolve: the blur grows with the
// measured gap between pane and background.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D mask_wear : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_detail : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 glass_tint : source_color = vec3(0.86, 0.91, 0.89);
uniform float blur_per_metre = 5.0;
uniform float blur_min = 1.2;
uniform float blur_max = 6.0;
uniform float milk : hint_range(0, 1) = 0.12;        // own diffuse brightness of the etched face
uniform float grain : hint_range(0, 1) = 0.25;
uniform float prints : hint_range(0, 1) = 0.2;
uniform float reeded = 0.0;                          // metres per flute, 0 = plain
void fragment() {
	vec4 w = texture(mask_wear, UV * 0.8), d = texture(mask_detail, UV / 0.05); float z = texture(depth, SCREEN_UV).r; vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = max(-p.z / p.w + VERTEX.z, 0.0);
	float near = clamp(1.2 / max(-VERTEX.z, 0.3), 0.15, 2.5), lod = clamp(blur_min + log2(1.0 + gap * blur_per_metre) * 1.25 * sqrt(near), blur_min, blur_max); vec2 px = exp2(lod) / VIEWPORT_SIZE * 0.55, j = (d.xy - 0.5) * grain * px * 2.0; vec3 n = normalize(NORMAL);
	if (reeded > 0.0) { float f = (fract(UV.x / reeded) - 0.5) * 2.0; j.x += f * 0.02 * near * smoothstep(0.0, 0.6, gap); n = normalize(n + vec3(f * 0.35, 0.0, 0.0)); }
	vec3 c = textureLod(screen, SCREEN_UV + j, lod).rgb * 0.36; c += (textureLod(screen, SCREEN_UV + j + vec2(px.x, px.y * 0.4), lod).rgb + textureLod(screen, SCREEN_UV + j - vec2(px.x, px.y * 0.4), lod).rgb + textureLod(screen, SCREEN_UV + j + vec2(-px.x * 0.4, px.y), lod).rgb + textureLod(screen, SCREEN_UV + j - vec2(-px.x * 0.4, px.y), lod).rgb) * 0.16;
	float hand = w.r * prints; ALBEDO = vec3(milk) * glass_tint; EMISSION = c * glass_tint * (0.82 - hand * 0.12); ROUGHNESS = clamp(0.42 + (d.z - 0.5) * 0.2 - hand * 0.2, 0.05, 1.0); SPECULAR = 0.5; NORMAL = normalize(n + vec3(d.xy - 0.5, 0.0) * grain * 0.25);
}
