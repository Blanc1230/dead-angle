shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "ward_surface.gdshaderinc"
uniform float mesh_open = 0.0; // 0 solid cloth, above 0 an open net
void vertex() { world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	// the baked occlusion in COLOR.r belongs to the front; where the cloth is folded over, that side lies in the dark and this one does not
	Ward w = ward(UV, vec4(FRONT_FACING ? COLOR.r : mix(COLOR.r, 1.0, 0.8), COLOR.gba), FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = w.albedo; METALLIC = w.metallic; ROUGHNESS = w.roughness; NORMAL_MAP = w.normal; NORMAL_MAP_DEPTH = w.depth;
	SPECULAR = 0.35; AO = w.ao; AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = w.albedo * backlight;
	if (mesh_open > 0.0) {
		vec2 q = abs(fract(UV * 170.0) - 0.5); float px = fwidth(UV.x * 170.0);
		if (px < 0.9 && max(q.x, q.y) < 0.5 * mesh_open) discard;
		if (px >= 0.9 && fract(dot(floor(FRAGCOORD.xy), vec2(0.7548777, 0.5698403))) < mesh_open * mesh_open) discard;
	}
}
