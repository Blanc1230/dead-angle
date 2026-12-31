// Low rain cloud at night, no city below it. Still, so the sky radiance is computed once.
shader_type sky;
uniform vec3 top : source_color = vec3(0.075, 0.10, 0.14);
uniform vec3 horizon : source_color = vec3(0.16, 0.20, 0.25);
uniform vec3 cloud_dark : source_color = vec3(0.045, 0.06, 0.085);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void sky() {
	float h = EYEDIR.y, up = clamp(h, 0.0, 1.0); vec3 c = mix(horizon, top, pow(up, 0.45)); vec2 p = EYEDIR.xz / (up + 0.16);
	float n = texture(noise, p * 0.021).r * 0.6 + texture(noise, p * 0.062 + 0.31).g * 0.3 + texture(noise, p * 0.17 + 0.7).r * 0.1; float k = smoothstep(0.38, 0.62, n) * smoothstep(0.02, 0.25, up);
	c = mix(c, cloud_dark, k * 0.75) + horizon * 0.22 * smoothstep(0.60, 0.72, n) * smoothstep(0.05, 0.3, up); COLOR = h < 0.0 ? mix(horizon * 0.72, horizon * 0.42, clamp(-h * 4.0, 0.0, 1.0)) : mix(horizon * 0.72, c, smoothstep(0.0, 0.06, h));
}
