// Laid elements: tiles, planks, slabs, panels, carpet tiles, ceiling boards. Every element shows another part of the
// texture, with its own tone, gloss and tiny tilt. Joints are computed, so they stay sharp at 30 cm. About 5 samples.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surf_common.gdshaderinc"
uniform bool turn = false;
uniform vec2 cell = vec2(0.6);                       // metres
uniform vec2 cell_origin = vec2(0.0);
uniform float stagger = 0.0;                         // shift per row; below 0 = random per row (planks)
uniform float joint = 0.003;                         // metres
uniform vec3 joint_color : source_color = vec3(0.3);
uniform float joint_rough = 0.9;
uniform float joint_depth : hint_range(-1, 1) = 0.5; // negative = raised weld or metal strip
uniform float joint_metal : hint_range(0, 1) = 0.0;
uniform float bevel = 0.002;
uniform float cell_tone : hint_range(0, 1) = 0.08;
uniform float cell_rough : hint_range(0, 1) = 0.05;
uniform float cell_tilt = 0.003;                     // radians, bends reflections from tile to tile
uniform int cell_turn : hint_range(0, 2) = 0;        // 1 = quarter turn in a chequer, 2 = random half turn
uniform bool cell_shuffle = true;                    // off: every element starts at the texture corner (ceiling boards)
uniform float anisotropy : hint_range(-1, 1) = 0.0;
uniform float cell_step = 0.0;                       // metres one element may stand proud of its neighbour (board marks)
uniform float cell_warp = 0.0;                       // metres of width variation between rows
group_uniforms ties;
uniform vec2 tie_grid = vec2(0.0);                   // formwork tie holes: distance in metres, 0 = off
uniform float tie_radius = 0.013;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 n0 = normalize(NORMAL); vec2 muv = (turn ? vec2(-UV.y, UV.x) : UV) + cell_origin, dx = dFdx(muv), dy = dFdy(muv);
	muv.x += cell_warp * (sin(muv.x * 4.1) + sin(muv.x * 9.7 + 1.3)) * 0.5;
	vec2 g = muv / cell; float col = floor(g.x); g.y += stagger < 0.0 ? hash1(vec2(col, 7.3)) * 7.0 : stagger * col; vec2 id = vec2(col, floor(g.y)), f = fract(g);
	vec3 r = hash3(id + 0.5); vec2 c = (f - 0.5) * cell, luv = c; mat2 rot = mat2(1.0);
	if (cell_turn == 1 && mod(id.x + id.y, 2.0) > 0.5) rot = mat2(vec2(0.0, 1.0), vec2(-1.0, 0.0)); if (cell_turn == 2 && r.z > 0.5) rot = mat2(vec2(-1.0, 0.0), vec2(0.0, -1.0));
	luv = rot * luv; vec2 uv = luv / tile + (cell_shuffle ? r.xy * 7.0 : vec2(0.5));
	Surf s = sample_plain(uv, rot * dx / tile, rot * dy / tile); s.n = vec2(dot(rot[0], s.n * vec2(1.0, -1.0)), dot(rot[1], s.n * vec2(1.0, -1.0))) * vec2(1.0, -1.0);
	s.albedo *= 1.0 + (r.z - 0.5) * 2.0 * cell_tone; s.rough += (r.x - 0.5) * 2.0 * cell_rough; s.n += (r.yz - 0.5) * 2.0 * cell_tilt;
	vec2 pl = plane(wp, wn); vec4 m = texture(mask_macro, pl / macro_size); m.a = texture(mask_macro, pl / macro_size * 5.3 + 0.37).a;
	// joint coverage, box filtered so distant floors do not shimmer
	vec2 px = max(abs(dx), abs(dy)) + 1e-5, e = cell * 0.5 - abs(c), hj = vec2(joint * 0.5), cov = clamp((hj + px * 0.5 - e) / px, 0.0, 1.0) * min(vec2(1.0), (hj * 2.0 + px * 0.0) / px + step(px, hj * 2.0));
	float j = joint > 0.0 ? max(cov.x, cov.y) : 0.0, close = 1.0 - smoothstep(0.3, 1.2, max(px.x, px.y) / max(bevel, 1e-4));
	vec2 slope = (1.0 - smoothstep(hj, hj + bevel, e)) * step(hj * 0.4, e) * sign(c) * joint_depth * close; s.n += vec2(slope.x, -slope.y);
	if (cell_step > 0.0) {
		float me = hash1(vec2(col, 2.9)), nb = hash1(vec2(col + sign(c.x), 2.9)), w = max(0.0035, px.x), at = 1.0 - smoothstep(0.0, w, e.x), dh = (me - nb) * cell_step;
		s.n.x += clamp(dh / w, -0.9, 0.9) * at * 0.8 * clamp(0.0035 / px.x, 0.0, 1.0) * sign(c.x); float low = clamp(-dh / cell_step, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.012 + px.x, e.x)); s.ao *= 1.0 - low * 0.5; s.albedo *= 1.0 - low * 0.22;
	}
	weather(s, m, pl, n0, VERTEX, COLOR);
	vec3 jc = joint_color * (0.75 + m.a * 0.5) * (1.0 - wetness * 0.45); s.albedo = mix(s.albedo, jc, j); s.rough = mix(s.rough, mix(joint_rough, 0.25, wetness * 0.8), j); s.metal = mix(s.metal, joint_metal, j); s.ao *= 1.0 - max(joint_depth, 0.0) * 0.6 * j;
	if (tie_grid.x > 0.0) {
		vec2 q = (fract(muv / tie_grid) - 0.5) * tie_grid; float d = length(q), w = max(px.x, px.y), hole = 1.0 - smoothstep(tie_radius - w, tie_radius + w, d), ring = smoothstep(tie_radius * 0.55, tie_radius, d) * hole, halo = 1.0 - smoothstep(tie_radius, tie_radius * 3.2, d);
		s.albedo *= 1.0 - hole * 0.45 - halo * 0.10; s.ao *= 1.0 - hole * 0.55; vec2 dir = q / max(d, 1e-4) * ring * 0.8; s.n += vec2(-dir.x, dir.y); s.rough = mix(s.rough, 0.9, hole);
	}
	vec3 t, b; frame(VERTEX, n0, muv, t, b); NORMAL = bend(s.n, t, b, n0);
	ALBEDO = s.albedo; ROUGHNESS = clamp(s.rough, 0.03, 1.0); METALLIC = s.metal; SPECULAR = specular; AO = s.ao; AO_LIGHT_AFFECT = 0.35;
	if (anisotropy != 0.0) { TANGENT = normalize(t - NORMAL * dot(t, NORMAL) + vec3(1e-5, 0.0, 0.0)); BINORMAL = cross(NORMAL, TANGENT); ANISOTROPY = anisotropy; }
}
