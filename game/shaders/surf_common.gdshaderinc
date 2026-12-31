// Shared by all surf_* shaders. Meshes carry UV in metres; every material sets its own tile size.
// Two samples hold a full surface: tex_c = albedo + mask/height, tex_n = normal.xy (OpenGL), roughness, occlusion.
// Tangents are rebuilt from screen derivatives, so meshes need no tangent array.
// Vertex colour is optional and means "nothing" when white: R occlusion/grime in corners, G edge wear, B wetness (1 - amount).
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_macro : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_wear : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_detail : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec2 tile = vec2(1.0);                 // metres covered by one texture tile
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_by_mask : hint_range(0, 1) = 0.0; // 1: tint only where tex_c.a is 1 (paint, not the chips)
uniform float normal_scale : hint_range(0, 3) = 1.0;
uniform float rough_scale : hint_range(0, 3) = 1.0;
uniform float rough_add : hint_range(-1, 1) = 0.0;
uniform float metallic : hint_range(0, 1) = 0.0;
uniform float specular : hint_range(0, 1) = 0.5;
group_uniforms variation;
uniform float macro_size = 6.0;                // metres
uniform float macro_tone : hint_range(0, 1) = 0.12;
uniform float macro_rough : hint_range(0, 1) = 0.10;
uniform vec3 macro_tint : source_color = vec3(0.5); // hue the blotches lean to; mid grey = neutral
uniform float detail_size = 0.22;
uniform float detail_normal : hint_range(0, 2) = 0.25;
uniform float detail_tone : hint_range(0, 1) = 0.04;
group_uniforms age;
uniform float grime : hint_range(0, 1) = 0.2;        // dirt rising from the floor and in vertex-painted corners
uniform float grime_height = 0.35;
uniform vec3 grime_color : source_color = vec3(0.23, 0.21, 0.18);
uniform float dust : hint_range(0, 1) = 0.1;         // settles on faces that look up
uniform vec3 dust_color : source_color = vec3(0.62, 0.59, 0.54);
uniform float hands : hint_range(0, 1) = 0.0;        // touched band around door height
uniform float streaks : hint_range(0, 1) = 0.0;      // water runs
uniform float scratches : hint_range(0, 1) = 0.0;
uniform float edge_wear : hint_range(0, 1) = 0.0;    // needs smooth-shaded bevels
uniform vec3 edge_color : source_color = vec3(0.7);
uniform float edge_metal : hint_range(0, 1) = 0.0;
group_uniforms water;
uniform float wetness : hint_range(0, 1) = 0.0;
uniform float puddles : hint_range(0, 1) = 0.0;
uniform float rain : hint_range(0, 1) = 0.0;         // drops hitting the puddles, for surfaces under open sky
group_uniforms;
instance uniform float floor_y = 0.0;          // world height of the storey this mesh belongs to
instance uniform float age : hint_range(0, 3) = 1.0;

varying vec3 wp;
varying vec3 wn;

struct Surf { vec3 albedo; vec2 n; float rough; float ao; float mask; float metal; };

float hash1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec3 hash3(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
// slope of expanding drop rings, one drop per cell and layer
vec2 drop_rings(vec2 p, float t) {
	vec2 o = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (i == 0 ? 5.5 : 8.3) + float(i) * 17.3, id = floor(q); float k = t * (1.1 + float(i) * 0.35) + hash1(id) * 7.0, f = fract(k); vec2 c = q - id - 0.5 - (hash2(id + floor(k) * 3.1) - 0.5) * 0.5; float r = length(c), w = r - f * 0.42;
		o += c / max(r, 1e-3) * sin(w * 62.0) * (1.0 - smoothstep(0.0, 0.075, abs(w))) * (1.0 - f) * (1.0 - f);
	}
	return o;
}
float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// world-space plane coordinates of the face, x horizontal and y up on walls
vec2 plane(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > max(a.x, a.z)) return p.xz;
	return a.x > a.z ? vec2(p.z, -p.y) : vec2(p.x, -p.y);
}
// view-space frame along increasing u and v
void frame(vec3 v, vec3 n, vec2 uv, out vec3 t, out vec3 b) {
	vec3 px = dFdx(v), py = dFdy(v); vec2 du = dFdx(uv), dv = dFdy(uv);
	vec3 c1 = cross(py, n), c2 = cross(n, px); float s = dot(px, c1) < 0.0 ? -1.0 : 1.0;
	t = (c1 * du.x + c2 * dv.x) * s; b = (c1 * du.y + c2 * dv.y) * s;
	float m = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-20)); t *= m; b *= m;
}
Surf unpack(vec4 c, vec4 n) {
	Surf s; s.albedo = c.rgb * mix(vec3(1.0), tint, mix(1.0, c.a, tint_by_mask)); s.mask = c.a; s.n = (n.xy * 2.0 - 1.0) * normal_scale; s.rough = n.z; s.ao = n.w; s.metal = metallic; return s;
}
Surf sample_plain(vec2 uv, vec2 dx, vec2 dy) { return unpack(textureGrad(tex_c, uv, dx, dy), textureGrad(tex_n, uv, dx, dy)); }
// two shifted copies, cross-faded along a slow noise and sharpened by the height mask: no visible repeat, 4 samples
Surf sample_shifted(vec2 uv, vec2 dx, vec2 dy, float k) {
	float l = k * 9.0, i = floor(l), f = l - i; vec2 oa = hash2(vec2(i, 3.7)), ob = hash2(vec2(i + 1.0, 3.7));
	vec4 ca = textureGrad(tex_c, uv + oa, dx, dy), cb = textureGrad(tex_c, uv + ob, dx, dy);
	float w = smoothstep(0.25, 0.75, f + (cb.a - ca.a) * 0.18);
	return unpack(mix(ca, cb, w), mix(textureGrad(tex_n, uv + oa, dx, dy), textureGrad(tex_n, uv + ob, dx, dy), w));
}
// everything that depends on position: blotches, detail, dirt, touch, water, dust, wear
void weather(inout Surf s, vec4 m, vec2 pl, vec3 nview, vec3 view, vec4 vcol) {
	float dist = length(view), near = 1.0 - smoothstep(1.5, 7.0, dist), h = wp.y - floor_y, up = normalize(wn).y, wall = 1.0 - smoothstep(0.5, 0.8, abs(up));
	float blot = (m.r - 0.5) * 1.1 + (m.g - 0.5) * 0.45;
	s.albedo *= 1.0 + blot * 2.0 * macro_tone; s.albedo *= mix(vec3(1.0), macro_tint / max(lum(macro_tint), 0.02), clamp(m.r * 0.9 + m.g * 0.5 - 0.35, 0.0, 1.0) * 0.6);
	s.rough = s.rough * rough_scale + rough_add + ((m.r - 0.5) * 1.5 + (m.b - 0.5) * 0.5 + (m.g - 0.5) * 0.45) * macro_rough;
	if (detail_normal > 0.0) {
		vec4 d = texture(mask_detail, pl / detail_size); s.n += (d.xy * 2.0 - 1.0) * detail_normal * near; s.albedo *= 1.0 + (d.w - 0.5) * 2.0 * detail_tone; s.rough += (d.z - 0.5) * 0.12 * near;
	}
	vec4 w = texture(mask_wear, pl * 0.55); float a = age;
	float low = wall * step(-0.05, h) * exp(-max(h, 0.0) / max(grime_height, 0.01)); float dirt = clamp((low * (0.55 + m.a) + (1.0 - vcol.r) * 1.2) * (0.45 + w.a * 0.8) * grime * a * 1.5, 0.0, 0.85);
	s.albedo = mix(s.albedo, s.albedo * grime_color * 2.2, dirt); s.rough = mix(s.rough, max(s.rough, 0.7), dirt); s.metal *= 1.0 - dirt * 0.6;
	float touch = wall * hands * a * exp(-(h - 1.12) * (h - 1.12) / 0.09) * smoothstep(0.45, 0.75, m.g * 0.6 + m.r * 0.5) * w.r; s.albedo *= 1.0 - touch * vec3(0.26, 0.30, 0.36); s.rough = mix(s.rough, 0.34, clamp(touch * 1.3, 0.0, 0.8));
	float run = wall * streaks * a * w.g * smoothstep(0.42, 0.8, m.r * 0.75 + m.g * 0.4); s.albedo *= 1.0 - run * vec3(0.42, 0.46, 0.55); s.rough = mix(s.rough, s.rough * 0.75, run);
	float scr = scratches * a * w.b; s.rough += scr * 0.35; s.albedo = mix(s.albedo, mix(s.albedo * 1.5, vec3(0.62), s.metal), scr * 0.5);
	float dst = smoothstep(0.75, 0.98, up) * dust * a * clamp(w.a * 0.9 + m.g * 0.5 - 0.15, 0.0, 1.0); s.albedo = mix(s.albedo, dust_color * 0.55, dst * 0.75); s.rough = mix(s.rough, 0.95, dst); s.metal *= 1.0 - dst;
	if (edge_wear > 0.0) {
		float curve = length(fwidth(nview)) / max(length(fwidth(view)), 1e-5); float e = max(smoothstep(25.0, 90.0, curve), 1.0 - vcol.g) * smoothstep(0.75 - edge_wear * 0.6, 0.95 - edge_wear * 0.5, w.a * 0.5 + m.a * 0.6) * min(edge_wear * 2.0, 1.0);
		s.albedo = mix(s.albedo, edge_color, e); s.metal = mix(s.metal, edge_metal, e); s.rough = mix(s.rough, 0.42, e * edge_metal);
	}
	float wt = max(wetness, 1.0 - vcol.b);
	if (wt > 0.0) {
		float level = m.r * 0.62 + m.g * 0.30 + s.mask * 0.16, pud = smoothstep(1.0 - puddles, 1.06 - puddles, level) * smoothstep(0.9, 0.99, up), film = wt * clamp(0.55 + m.g * 0.8 - s.mask * 0.25, 0.0, 1.0);
		s.albedo *= mix(vec3(1.0), vec3(0.50, 0.52, 0.55), max(film * 0.8, pud)); s.rough = mix(mix(s.rough, 0.22 + s.rough * 0.22, film), 0.03, pud); s.n *= mix(1.0 - film * 0.35, 0.03, pud); s.ao = mix(s.ao, 1.0, pud);
		if (rain > 0.0 && pud > 0.02 && near > 0.0) s.n += drop_rings(pl, TIME) * vec2(1.0, -1.0) * pud * rain * near * 0.34;
	}
	s.rough = clamp(s.rough, 0.03, 1.0); s.albedo = clamp(s.albedo, 0.003, 0.92); s.n = clamp(s.n, vec2(-2.0), vec2(2.0)); s.ao = clamp(s.ao, 0.0, 1.0);
}
vec3 bend(vec2 n, vec3 t, vec3 b, vec3 nn) { return normalize(t * n.x - b * n.y + nn * sqrt(max(1.0 - min(dot(n, n), 0.9), 0.05))); }
