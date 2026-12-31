// Distant towers: floors, window bays, lit rooms with real depth, blinds, sky reflections, haze. Self-lit, so it looks the
// same in every map and needs no lights, shadows or lightmaps. Works on any box; sizes come from the transform.
// MultiMesh custom data: r seed, g share of lit offices, b facade tone, a proportion of the window modules.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D pano : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float pano_turn = 0.0;
uniform float pano_energy = 1.0;
uniform vec3 pano_tint : source_color = vec3(1.0);
uniform vec2 bay = vec2(1.5, 3.7);                    // metres: window module, storey
uniform vec2 pane = vec2(0.90, 0.66);                 // glazed share of a module
uniform vec3 wall_a : source_color = vec3(0.50, 0.48, 0.45);
uniform vec3 wall_b : source_color = vec3(0.22, 0.23, 0.25);
uniform float glass_f0 = 0.16;                        // coated glass reflects more than clear glass
uniform float lit : hint_range(0, 1) = 0.35;
uniform float lit_energy = 1.0;
uniform vec3 lit_warm : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 lit_cool : source_color = vec3(0.80, 0.90, 1.0);
uniform float cool_share : hint_range(0, 1) = 0.45;
uniform float block = 5.0;                            // neighbouring bays that belong to one tenant
uniform float room_depth = 6.0;
uniform float seed = 0.0;
group_uniforms light;
uniform vec3 sky_light = vec3(0.35);                  // linear irradiance from above
uniform vec3 sun_color = vec3(0.0);
uniform vec3 sun_dir = vec3(0.0, 0.1, -1.0);          // towards the sun
uniform vec2 sun_shade = vec2(40.0, 110.0);           // metres above the street between full shade and full sun
uniform vec3 street_glow = vec3(0.0);
uniform float street_height = 45.0;
group_uniforms haze;
uniform vec3 haze_color = vec3(0.3);
uniform vec3 haze_sun = vec3(0.3);
uniform float sun_focus = 3.0;
uniform float haze_density = 0.0007;                  // per metre
uniform float haze_ground = 1.5;                      // extra density at street level
varying vec3 wp; varying vec3 lp; varying vec3 ln; varying vec3 lcam; varying vec3 wn; varying flat vec4 cd; varying flat float street; varying flat vec3 half_size; varying flat vec3 sx; varying flat vec3 sz;
float h1(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 org = MODEL_MATRIX[3].xyz; vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); mat3 r = mat3(MODEL_MATRIX[0].xyz / s.x, MODEL_MATRIX[1].xyz / s.y, MODEL_MATRIX[2].xyz / s.z);
	lp = (wp - org) * r; ln = NORMAL; lcam = (CAMERA_POSITION_WORLD - org) * r; wn = r * NORMAL; half_size = s * 0.5; cd = INSTANCE_CUSTOM; street = NODE_POSITION_WORLD.y; sx = r[0]; sz = r[2];
}
vec3 sky(vec3 d, float lod) { vec2 uv = vec2(atan(d.x, -d.z) * 0.15915494 + pano_turn, min(acos(clamp(d.y, -1.0, 1.0)) * 0.31830989, 0.495)); return textureLod(pano, uv, lod).rgb * pano_tint * pano_energy; }
void fragment() {
	vec3 n = normalize(ln), nw = normalize(wn), view = normalize(wp - CAMERA_POSITION_WORLD); float dist = length(CAMERA_POSITION_WORLD - wp), up = wp.y - street, sd = seed + floor(cd.r * 97.0); vec2 md = bay * mix(0.8, 1.45, cd.a);
	vec3 wall = mix(wall_a, wall_b, cd.b), em = vec3(0.0), refl = vec3(0.0); float win = 0.0, open = 1.0;
	vec3 lightc = sky_light * (0.62 + 0.38 * nw.y) * smoothstep(-60.0, 120.0, up) + sun_color * max(dot(nw, sun_dir), 0.0) * smoothstep(sun_shade.x, sun_shade.y, up) + street_glow * exp(-max(up, 0.0) / street_height) * (1.0 - 0.6 * max(nw.y, 0.0));
	if (abs(n.y) < 0.5) {
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), n)); float wide = abs(dot(half_size, side)) * 2.0; md.x = wide / max(floor(wide / md.x), 1.0); vec2 p = vec2(dot(lp, side) + wide * 0.5, lp.y + half_size.y), g = p / md, id = floor(g), f = fract(g), fw = fwidth(g); float far = clamp(max(fw.x, fw.y) * 1.6 - 0.25, 0.0, 1.0);
		vec2 pn = mix(pane, pane * vec2(0.62, 0.86), step(0.62, cd.b)), e = abs(f - 0.5) * 2.0, cov = clamp((pn - e) / max(fw * 2.0, 1e-4) + 0.5, 0.0, 1.0); win = mix(cov.x * cov.y, pn.x * pn.y, far); float top = step(half_size.y * 2.0 - md.y * 0.8, p.y); win *= (1.0 - top) * step(3.0, half_size.y);
		float face = floor(dot(n, vec3(1.3, 0.0, 2.7)) * 3.0) + sd, tenant = floor(id.x / block), share = lit * mix(0.35, 1.7, cd.g), on = step(1.0 - share, h1(vec3(tenant, id.y, face)) * 0.72 + h1(vec3(id, face + 3.0)) * 0.28), k = h1(vec3(tenant, id.y, face + 9.0));
		on = mix(on, share, smoothstep(0.7, 2.5, max(fw.x, fw.y))); vec3 lc = mix(lit_warm, lit_cool, step(1.0 - cool_share, k)) * (0.30 + 0.9 * h1(vec3(tenant, id.y, face + 5.0)));
		vec3 ray = normalize(lp - lcam); float rz = max(-dot(ray, n), 0.05); vec2 rs = vec2(dot(ray, side), ray.y) / rz, pos = (f - 0.5) * md;  // walk into the room behind the pane
		float tc = ((rs.y > 0.0 ? 0.5 : -0.5) * md.y * 0.92 - pos.y) / (abs(rs.y) < 1e-3 ? 1e-3 : rs.y), tb = room_depth * (0.45 + k), tt = min(tc, tb); vec2 hit = pos + rs * tt; float back = step(tb, tc), ceil_ = step(0.0, rs.y) * (1.0 - back);
		float lamps = ceil_ * step(0.55, fract(tt / 1.8 + k)) * step(0.3, fract((hit.x + id.x * md.x) / 2.4)), furn = back * (1.0 - smoothstep(-0.8, -0.5, hit.y)) * step(0.4, h1(vec3(floor((hit.x + id.x * md.x) / 1.1), id.y, face)));
		vec3 room = lc * (0.20 + 0.22 * ceil_ + 2.4 * lamps + back * (0.20 + 0.12 * k)) * (1.0 - furn * 0.75) / (1.0 + tt * 0.05); float bl = h1(vec3(id, face + 7.0)), blind = step(0.60, bl) * step(1.0 - fract(bl * 7.7) * 0.9, f.y); room = mix(room, lc * 0.36, blind * 0.85); room = mix(room, lc * 0.33, far);
		em = room * on * win * lit_energy * (1.0 - 0.5 * blind * (1.0 - on));
		vec3 rd = reflect(view, normalize(nw + (vec3(h1(vec3(id, face)), h1(vec3(id, face + 1.0)), h1(vec3(id, face + 2.0))) - 0.5) * 0.012 * (1.0 - far))); float fr = glass_f0 + (1.0 - glass_f0) * pow(1.0 - max(dot(-view, nw), 0.0), 5.0);
		vec3 rs_ = sky(vec3(rd.x, abs(rd.y) + 0.004, rd.z), 1.0 + far * 3.0) * mix(0.35, 1.0, smoothstep(-20.0, 60.0, up + rd.y * 200.0)); refl = rs_ * fr * win; open = 1.0 - win;
		wall *= 0.86 + 0.28 * h1(vec3(id.y, face, 2.0)); wall *= mix(1.0, 0.72, step(0.5, fract(p.x / (md.x * block))) * step(0.8, cd.b)); wall = mix(wall, vec3(0.045, 0.05, 0.055), win * 0.9);
	} else wall *= 0.45 + 0.25 * step(0.5, h1(vec3(floor(lp.xz / 6.0), sd)));
	vec3 col = wall * lightc + refl + em; vec3 hz = mix(haze_color, haze_sun, pow(max(dot(normalize(vec3(view.x, 0.0, view.z)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + 1e-5)), 0.0), sun_focus));
	float dens = haze_density * (1.0 + haze_ground * exp(-max(up, 0.0) / 60.0)); ALBEDO = mix(hz, col, exp(-dist * dens));
}
