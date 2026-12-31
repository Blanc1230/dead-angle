shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Solid fragments. COLOR.a > 0.5 marks bare metal.
void vertex() { float t = INSTANCE_CUSTOM.y; VERTEX *= 1.0 - smoothstep(0.82, 1.0, t); }
void fragment() { ALBEDO = COLOR.rgb; METALLIC = step(0.5, COLOR.a); ROUGHNESS = mix(0.92, 0.35, METALLIC); SPECULAR = 0.3; }
