// Panorama sky with a haze belt that matches the skyline, colour control and a plain lower half.
shader_type sky;
uniform sampler2D pano : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float turn = 0.0;                      // turns to the left, 1 = full circle
uniform float energy = 1.0;
uniform float flatten : hint_range(0, 1) = 0.0; // towards an even overcast
uniform float saturation : hint_range(0, 2) = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 mean_color = vec3(0.27, 0.31, 0.38); // linear average of the upper half
uniform vec3 haze_color = vec3(0.3);           // linear, same values as in the skyline materials
uniform vec3 haze_sun = vec3(0.3);
uniform vec3 sun_dir = vec3(0.0, 0.0, -1.0);
uniform float sun_focus = 3.0;
uniform float haze_height : hint_range(0.001, 1) = 0.06;
uniform float haze_amount : hint_range(0, 1) = 0.5;
uniform vec3 ground_color = vec3(0.02);
void sky() {
	vec3 d = EYEDIR; vec2 uv = SKY_COORDS; uv.x += turn; uv.y = min(uv.y, 0.499);
	vec3 c = mix(textureLod(pano, uv, 0.0).rgb, mean_color, flatten); c = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, saturation), vec3(0.0)) * tint * energy;
	vec3 hz = mix(haze_color, haze_sun, pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + 1e-5), sun_dir), 0.0), sun_focus));
	c = mix(c, hz, haze_amount * exp(-max(d.y, 0.0) / haze_height)); COLOR = mix(c, ground_color, 1.0 - smoothstep(-0.12, 0.0, d.y));
}
