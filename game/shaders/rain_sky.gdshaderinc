// Height of the first surface under open sky, seen from above. Anything lower than it is sheltered.
uniform sampler2D sky_height : filter_nearest, repeat_disable;
uniform vec4 sky_rect = vec4(0.0, 0.0, 1.0, 1.0);      // world x, z of the corner and size
float sky_at(vec2 xz) { vec2 uv = (xz - sky_rect.xy) / sky_rect.zw; if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return -500.0; return textureLod(sky_height, uv, 0.0).r; }
