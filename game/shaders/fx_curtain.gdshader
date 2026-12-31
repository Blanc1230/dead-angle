shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
// Hanging cloth: pleats, gathering along the track, a slow breath of air, bodies pressing in and bullets passing.
uniform vec3 tint : source_color = vec3(0.42, 0.50, 0.47); uniform sampler2D weave : filter_linear_mipmap, repeat_enable; uniform vec2 size = vec2(2.4, 2.0); uniform float pleats = 18.0; uniform float gather = 0.0; uniform float side = -1.0; uniform float net = 0.0; uniform float translucency = 0.35;
uniform vec4 press[3];      // x along the track, signed push in metres, width, top of the body measured from the upper hem
uniform vec4 shot[4];       // x, y down from the hem, start time, strength
uniform vec4 holes[8];      // u, v, radius, 1 when used
uniform float clock = 0.0;
// heavy drapes: deeper folds, shade in them, and a woven fabric instead of plain yarn (tile = metres of one picture, 0 = none)
uniform float depth = 1.0; uniform float crease = 0.0; uniform float tile = 0.0; uniform sampler2D fabric_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fabric_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 cloth; varying float fold;      // 1 on the crest of a fold, -1 in its valley, as seen from the side of the camera
vec3 place(vec2 uv) {
	float w = size.x * (1.0 - 0.80 * gather); float ph = uv.x * pleats * TAU + 0.8 * sin(uv.x * 13.0); float v = uv.y; float amp = mix(0.016, 0.040, pow(v, 0.7)) * (1.0 + 0.9 * gather) * depth;
	float x = side * size.x * 0.5 - side * uv.x * w; vec3 p = vec3(x + cos(ph) * amp * 0.35 * (1.0 - gather), -v * size.y, sin(ph) * amp + 0.35 * amp * sin(ph * 0.5 + 1.3 + v * 1.7));
	p.z += v * v * 0.014 * (sin(TIME * 0.55 + uv.x * 5.0) + 0.5 * sin(TIME * 0.93 + uv.x * 11.0 + 1.0));
	for (int i = 0; i < 3; i++) { float d = (p.x - press[i].x) / max(press[i].z, 0.05); float reach = smoothstep(press[i].w * 0.15, press[i].w + 0.12, v * size.y); p.z += press[i].y * exp(-d * d) * reach; p.y += abs(press[i].y) * 0.16 * exp(-d * d) * reach * v; }
	for (int i = 0; i < 4; i++) { float t = clock - shot[i].z; if (shot[i].w > 0.0 && t >= 0.0 && t < 2.5) { float d = distance(vec2(p.x, -p.y), shot[i].xy); float f = exp(-d * 4.0) * exp(-2.8 * t); p.z += shot[i].w * f * sin(t * 15.0 - d * 9.0 + 1.2) * smoothstep(0.0, 0.25, v); } }
	return p;
}
void vertex() {
	cloth = UV; vec3 p = place(UV); vec3 dx = place(UV + vec2(0.0016, 0.0)) - p; vec3 dy = place(UV + vec2(0.0, 0.01)) - p; VERTEX = p; NORMAL = normalize(cross(dy, dx)) * -side; TANGENT = normalize(dx); BINORMAL = normalize(-dy); fold = sin(UV.x * pleats * TAU + 0.8 * sin(UV.x * 13.0)) * sign((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).z);
}
void fragment() {
	vec2 m = cloth * size; vec3 n = texture(weave, m * 1.7).rgb; vec2 th = m * 620.0; float fine = 1.0 - clamp(fwidth(th.x) * 0.7, 0.0, 1.0); float yarn = 1.0 + 0.10 * fine * sin(th.x) * sin(th.y);
	if (net > 0.0 && m.y < net) { vec2 g = m * 90.0 * mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)); vec2 f = fwidth(g); float o = length(fract(g) - 0.5); if (max(f.x, f.y) < 0.7) { if (o < 0.36) discard; } else if (fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)) + 0.1) < 0.42) discard; }
	float burn = 0.0; for (int i = 0; i < 8; i++) if (holes[i].w > 0.5) { float d = distance(m, holes[i].xy); if (d < holes[i].z) discard; burn = max(burn, smoothstep(holes[i].z * 2.4, holes[i].z, d)); }
	float hem = smoothstep(size.y - 0.045, size.y - 0.043, m.y) * 0.10 + (1.0 - smoothstep(0.0012, 0.0022, abs(m.y - size.y + 0.045))) * 0.18;
	ALBEDO = tint * (0.92 + 0.16 * n.r) * yarn * (1.0 - hem) * (1.0 - 0.7 * burn); ROUGHNESS = 0.94; SPECULAR = 0.18; BACKLIGHT = tint * translucency; NORMAL = FRONT_FACING ? NORMAL : NORMAL;
	if (tile > 0.0) { vec4 q = texture(fabric_n, m / tile); ALBEDO = tint * texture(fabric_c, m / tile).rgb * (1.0 - hem) * (1.0 - 0.7 * burn); NORMAL_MAP = vec3(q.xy, 1.0); ROUGHNESS = min(q.b, 0.82); }
	if (crease > 0.0) { AO = 1.0 - crease * smoothstep(0.5, -0.9, fold); AO_LIGHT_AFFECT = 0.6; }
}
