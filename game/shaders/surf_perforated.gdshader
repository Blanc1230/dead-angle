// Perforated sheet, computed: crisp holes up close, a closed darker sheet once the holes are smaller than a pixel (no moire).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform vec3 tint : source_color = vec3(0.2, 0.2, 0.205);
uniform float metallic : hint_range(0, 1) = 0.6;
uniform float roughness : hint_range(0, 1) = 0.42;
uniform float pitch = 0.0078;                         // metres between holes
uniform float hole = 0.0025;                          // hole radius
void fragment() {
	vec2 g = UV / vec2(pitch, pitch * 0.866); float row = floor(g.y); g.x += 0.5 * mod(row, 2.0); vec2 c = (vec2(fract(g.x), g.y - row) - 0.5) * vec2(pitch, pitch * 0.866); float d = length(c), w = max(length(dFdx(UV)), length(dFdy(UV))), far = smoothstep(hole * 0.45, hole * 1.0, w);
	float a = smoothstep(hole - w * 0.6, hole + w * 0.6 + 1e-6, d), open = 3.1416 * hole * hole / (pitch * pitch * 0.866), rim = (1.0 - smoothstep(hole, hole + 0.0006, d)) * (1.0 - far);
	ALPHA = mix(a, 1.0, far); ALPHA_SCISSOR_THRESHOLD = 0.5; ALBEDO = tint * mix(1.0 + rim * 0.8, 1.0 - open, far); METALLIC = metallic; ROUGHNESS = roughness + far * 0.12; SPECULAR = 0.5; AO = mix(1.0, 1.0 - open, far);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
