shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;
// Tiny glass splinters: nearly invisible until they catch a light.
void vertex() { VERTEX *= 1.0 - smoothstep(0.85, 1.0, INSTANCE_CUSTOM.y); }
void fragment() { NORMAL = FRONT_FACING ? NORMAL : -NORMAL; ALBEDO = COLOR.rgb * 0.16; ALPHA = 0.30; ROUGHNESS = 0.10; SPECULAR = 0.9; }
