shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ward_surface.gdshaderinc"
void vertex() { world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	Ward w = ward(UV, COLOR, 1.0);
	ALBEDO = w.albedo; METALLIC = w.metallic; ROUGHNESS = w.roughness; NORMAL_MAP = w.normal; NORMAL_MAP_DEPTH = w.depth;
	AO = w.ao; AO_LIGHT_AFFECT = 0.25;
}
