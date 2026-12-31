shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;
// Restrained hint on objects that can be taken: a thin warm rim that breathes slowly.
uniform vec3 colour : source_color = vec3(0.79, 0.54, 0.17); instance uniform float strength = 0.0;
uniform float share = 1.0;      // opacity the light is written with; FSR 2 takes opaque things out of its smoothing, so a PC uses little of it
void fragment() { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); ALPHA = share; ALBEDO = colour / share * (f * 0.17 + 0.005) * strength * (0.78 + 0.22 * sin(TIME * 2.1)); }
