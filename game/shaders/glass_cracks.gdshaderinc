// Damage of a pane: up to 6 bullet strikes. hits = position in metres on the pane (xy), reach in metres (z), rotation (w).
uniform sampler2D crack_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 hits[6];
uniform int hit_count = 0;
struct Damage { float line; float crush; vec2 tilt; float hole; };
Damage glass_damage(vec2 p) {
	Damage d; d.line = 0.0; d.crush = 0.0; d.tilt = vec2(0.0); d.hole = 0.0;
	for (int i = 0; i < hit_count; i++) {
		vec2 q = p - hits[i].xy; float r = length(q); float s = sin(hits[i].w); float c = cos(hits[i].w);
		vec2 uv = mat2(vec2(c, s), vec2(-s, c)) * q / (hits[i].z * 2.0) + 0.5;
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) continue;
		vec4 t = texture(crack_map, uv);
		d.line = max(d.line, t.r); d.crush = max(d.crush, t.g * smoothstep(0.22, 0.02, r)); d.tilt += (t.ba - 0.5) * smoothstep(hits[i].z, 0.0, r);
		float ragged = 0.0055 * (1.0 + 0.3 * sin(atan(q.y, q.x) * 5.0 + hits[i].w * 7.0));
		d.hole = max(d.hole, 1.0 - smoothstep(ragged - fwidth(r), ragged + fwidth(r), r));
	}
	return d;
}
