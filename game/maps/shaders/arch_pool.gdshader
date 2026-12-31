// Shallow dark water under rain: mirror surface, expanding rings, slow swell. Opaque, so screen-space reflections apply.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://maps/shaders/arch_rain.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.03, 0.04, 0.042);
uniform float ring_size = 0.42;
uniform float ring_strength = 0.22;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = 1.0 - smoothstep(4.0, 16.0, length(VERTEX)); vec2 s = vec2(sin(wp.x * 2.1 + TIME * 0.7) + sin(wp.z * 3.7 - TIME * 0.9), cos(wp.z * 2.6 + TIME * 0.6) + sin(wp.x * 4.3 + TIME)) * 0.004;
	s += (rain_rings(wp.xz, ring_size, 1.35, TIME) + rain_rings(wp.xz + 7.3, ring_size * 0.62, 1.7, TIME) * 0.6) * ring_strength * mix(0.25, 1.0, far);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-s.x, 1.0, -s.y)), 0.0)).xyz); ALBEDO = deep; ROUGHNESS = mix(0.12, 0.04, far); SPECULAR = 0.5;
}
