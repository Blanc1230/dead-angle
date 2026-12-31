// Worn institutional surfaces. UV is in metres. COLOR: r ambient occlusion, g edge wear, b per-part random, a dirt near the floor.
// grunge: r blotches, g chip field, b scratches, a streaks; r, g and a are histogram-equalised, so a threshold equals a coverage.
uniform sampler2D grunge : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_mod : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base_color : source_color = vec3(0.7);
uniform vec3 aged_color : source_color = vec3(0.6);
uniform vec3 under_color : source_color = vec3(0.3);
uniform vec3 rim_color : source_color = vec3(0.3, 0.2, 0.12);
uniform vec3 dust_color : source_color = vec3(0.47, 0.45, 0.41);
uniform float age : hint_range(0.0, 1.0) = 0.5;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float rough : hint_range(0.0, 1.0) = 0.5;
uniform float rough_var = 0.4;
uniform float detail_scale = 8.0;
uniform float detail_strength = 0.3;
uniform float lum_mod = 0.5;
uniform float chips = -1.0;      // coverage of bare spots on flat faces, negative for none
uniform float chip_edge = 0.0;   // extra coverage on worn edges
uniform float under_metal = 0.6;
uniform float under_rough = 0.6;
uniform float scratch = 0.3;
uniform float dirt = 0.7;
uniform float dust = 0.4;
uniform float backlight = 0.0;
instance uniform float wear_seed = 0.0; // set per instance to give repeated props different stains
varying vec3 world_n;

struct Ward { vec3 albedo; float metallic; float roughness; vec3 normal; float depth; float ao; };

Ward ward(vec2 uv0, vec4 vc, float up_sign) {
	Ward w;
	vec2 uv = uv0 + vec2(vc.b * 3.7 + wear_seed * 1.37, vc.b * 1.9 + wear_seed * 2.11);
	vec4 g = texture(grunge, uv * 0.55);
	vec4 f = texture(grunge, uv.yx * 2.3 + 0.37);
	vec2 duv = uv0 * detail_scale;
	vec3 m = texture(detail_mod, duv).rgb - 0.5;
	float cavity = 1.0 - vc.r;
	vec3 c = mix(base_color, aged_color, clamp(age * (g.r * 1.15 + (f.r - 0.5) * 0.35), 0.0, 1.0));
	c *= 1.0 + m.r * lum_mod * 1.6;
	c *= mix(0.95, 1.04, vc.b);
	float r = rough + m.g * rough_var + (g.a - 0.5) * 0.16 * rough_var + (f.r - 0.5) * 0.22 * rough_var;
	float met = metal;
	// scratches: light burr on paint, brighter or duller lines on metal
	float s = clamp(max(g.b, f.b * 0.55) * scratch * (0.4 + g.r), 0.0, 1.0);
	c = mix(c, metal > 0.5 ? c * 1.35 : mix(c, vec3(0.75), 0.35), s * 0.8);
	r = mix(r, metal > 0.5 ? r * 0.75 + 0.12 : r + 0.15, s);
	// dirt gathers in corners, runs down, and is kicked up from the floor
	float d = clamp((cavity * 1.35 + vc.a * 0.75) * (0.3 + 0.9 * g.a) + smoothstep(0.80, 1.0, g.r) * 0.16 + smoothstep(0.9, 1.0, f.g) * 0.10, 0.0, 1.0) * dirt;
	c = mix(c, c * vec3(0.30, 0.255, 0.20), d);
	r = mix(r, 0.88, d * 0.75);
	met = mix(met, met * 0.55, d);
	// paint loss with a stained rim
	float field = f.g * 0.55 + g.g * 0.45;
	float cover = chips + vc.g * chip_edge;
	float chip = smoothstep(0.0, 0.03, cover - field * 0.8);
	float rim = smoothstep(-0.05, 0.0, cover - field * 0.8) * (1.0 - chip);
	c = mix(c, rim_color, rim * 0.45);
	c = mix(c, under_color * (0.75 + 0.5 * f.r), chip);
	met = mix(met, under_metal, chip);
	r = mix(r, under_rough, chip);
	// dust settles on what faces up
	float up = smoothstep(0.45, 0.95, world_n.y * up_sign);
	float du = up * dust * (0.55 + 0.45 * f.r) * mix(1.0, 0.7, g.r);
	c = mix(c, dust_color, clamp(du * 0.75, 0.0, 1.0));
	r = mix(r, 0.93, clamp(du * 1.1, 0.0, 1.0));
	met = mix(met, 0.0, clamp(du * 0.9, 0.0, 1.0));
	w.albedo = c; w.metallic = met; w.roughness = clamp(r, 0.05, 1.0);
	w.normal = texture(detail_normal, duv).rgb; w.depth = detail_strength * (1.0 - 0.5 * chip);
	w.ao = vc.r;
	return w;
}
