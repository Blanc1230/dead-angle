shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Rain-soaked paving: darker, glossy, with shallow puddles and rings where drops land. Dry under any roof when the
// sky height is known. Set use_world_uv for slabs without a UV layout.
#include "rain_sky.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple_tex : filter_linear, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.34, 0.33, 0.32); uniform float roughness : hint_range(0.0, 1.0) = 0.85; uniform float normal_strength = 1.0; uniform vec2 uv_scale = vec2(0.5); uniform bool use_world_uv = true;
uniform float wetness : hint_range(0.0, 1.0) = 1.0; uniform float puddles : hint_range(0.0, 1.0) = 0.5; uniform float rain : hint_range(0.0, 1.0) = 1.0; uniform bool sheltered = false;
varying vec3 world; varying vec3 up;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (use_world_uv) { UV = world.xz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); } }
vec2 rings(vec2 uv, float t, float weight) {
	vec4 r = texture(ripple_tex, uv); vec2 dir = r.gb * 2.0 - 1.0; float phase = fract(r.a + t); float front = phase - 1.0 + r.r;
	float w = clamp(0.35 - phase * 0.35, 0.0, 1.0) * 2.2 * step(0.02, r.r); return dir * w * sin(clamp(front * 9.0, 0.0, 3.0) * PI) * weight;
}
void fragment() {
	vec2 uv = UV * uv_scale; vec3 base = texture(albedo_tex, uv).rgb * tint; float ro = texture(rough_tex, uv).g * roughness; vec3 nm = texture(normal_tex, uv).xyz * 2.0 - 1.0; nm = vec3(nm.xy * normal_strength, max(nm.z, 0.2));
	float open = 1.0;
	if (sheltered) { open = 0.0; for (int i = 0; i < 4; i++) { vec2 o = vec2(float(i & 1) - 0.5, float(i >> 1) - 0.5) * 0.36; open += 0.25 * step(sky_at(world.xz + o), world.y + 0.12); } }
	float n1 = texture(noise_tex, world.xz * 0.085).r; float n2 = texture(noise_tex, world.xz * 0.61).r; float flat_ = smoothstep(0.85, 0.99, up.y);
	float wet = wetness * mix(0.12 * n1, 1.0, open); float pool = smoothstep(0.98 - puddles, 1.0 - puddles + 0.24, textureLod(noise_tex, world.xz * 0.085, 2.5).r * 0.92 + textureLod(noise_tex, world.xz * 0.31, 2.0).r * 0.14) * flat_ * wet;
	base *= mix(1.0, 0.50, wet); ro = mix(ro, mix(0.36, 0.24, n2), wet * 0.85); ro = mix(ro, 0.035, pool); nm.xy *= mix(1.0, 0.55, wet) * (1.0 - pool);
	if (rain > 0.0 && flat_ > 0.0) {
		float t = TIME * 1.35; vec2 w = rings(world.xz * 1.15, t, 1.0) + rings(world.zx * 1.45 + 0.37, t * 1.13 + 0.4, 0.9) + rings(world.xz * 0.93 + 0.71, t * 0.91 + 0.7, 1.0);
		float near = smoothstep(16.0, 4.0, length(VERTEX)); nm.xy += vec2(w.x, w.y) * rain * open * near * mix(0.20, 0.55, pool);
	}
	ALBEDO = base; ROUGHNESS = ro; SPECULAR = mix(0.4, 0.55, wet);
	vec3 t3 = normalize(TANGENT); vec3 b3 = normalize(BINORMAL); NORMAL = normalize(t3 * nm.x + b3 * nm.y + NORMAL * nm.z);
}
