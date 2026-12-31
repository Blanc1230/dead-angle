#[compute]
#version 450
// Keeps one picture of the finished 3D view and lays it over the following ones. Mixed after compressing the
// range, otherwise a lamp of the old picture would glow through until the very end.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D view;
layout(rgba16f, set = 0, binding = 1) uniform image2D held;
layout(push_constant, std430) uniform Push { ivec2 size; float amount; float keep; } p;
vec3 squeeze(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 widen(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 0.0005); }
void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, p.size))) return;
	vec4 c = imageLoad(view, at);
	if (p.keep > 0.5) { imageStore(held, at, c); return; }
	imageStore(view, at, vec4(widen(mix(squeeze(max(c.rgb, 0.0)), squeeze(max(imageLoad(held, at).rgb, 0.0)), p.amount)), c.a));
}
