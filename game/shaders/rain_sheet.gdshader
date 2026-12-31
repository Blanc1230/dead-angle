shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Distant rain on nested cylinders around the camera, cut away wherever a roof covers the point.
#include "rain_sky.gdshaderinc"
uniform sampler2D streaks : filter_linear_mipmap, repeat_enable; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 ambient : source_color = vec3(0.10, 0.13, 0.18); uniform float opacity = 0.30; uniform vec3 wind = vec3(0.6, 0.0, 0.2);
varying vec3 world; varying float far;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; far = UV2.x; }
void fragment() {
	if (world.y < sky_at(world.xz) + 0.05) discard;
	float turn = UV.x * TAU; float lean = dot(vec2(-sin(turn), cos(turn)), wind.xz) / 8.5; vec2 uv = vec2(UV.x + world.y * lean / (TAU * (far < 0.5 ? 13.0 : 21.0)), world.y * 0.16); float s = far < 0.5 ? texture(streaks, vec2(uv.x * 16.0, uv.y * 1.1 + TIME * 1.35)).r : texture(streaks, vec2(uv.x * 22.0, uv.y * 1.4 + TIME * 1.15)).g;
	float d = texture(depth_tex, SCREEN_UV).r; vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); float gap = -p.z / p.w + VERTEX.z; float edge = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.80, UV.y);
	ALBEDO = ambient * 1.25; ALPHA = s * opacity * edge * clamp(gap / 1.2, 0.0, 1.0);
}
