// The dark land round the hospital. It fades into the same haze as the blocks that stand on it (ward17_extra.gd, _city),
// otherwise their feet and the horizon would show as hard lines. The fog of the rooms is darker and would not do that.
shader_type spatial;
uniform vec3 ground : source_color = vec3(0.022, 0.025, 0.024);
uniform vec3 haze = vec3(0.062, 0.078, 0.094);
uniform float density = 0.006;
void fragment() { ALBEDO = ground; ROUGHNESS = 0.9; FOG = vec4(haze, 1.0 - exp(-length(VERTEX) * density)); }
