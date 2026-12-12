shader_type canvas_item;
render_mode unshaded;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = (uv - vec2(0.72, 0.50)) * vec2(aspect, 1.0);
	float dusk = exp(-abs(p.y - 0.2) * 7.0) * exp(-abs(p.x) * 0.8);
	vec3 color = vec3(0.008, 0.023, 0.037) + vec3(0.125, 0.081, 0.043) * dusk;
	vec2 stars = uv * vec2(aspect, 1.0) * 180.0;
	vec2 cell = floor(stars);
	float seed = hash21(cell);
	vec2 star = fract(stars) - vec2(0.18 + 0.64 * hash21(cell + 9.0), 0.18 + 0.64 * seed);
	float spark = (1.0 - smoothstep(0.015, 0.21, length(star))) * smoothstep(0.94, 1.0, seed);
	color += vec3(0.51, 0.68, 0.92) * spark * (1.0 - smoothstep(0.48, 0.76, uv.y));

	// Elliptical instrument mounted off-axis, with a bright edge and a dim metal casing.
	vec2 ring = vec2(p.x * 1.19 + p.y * 0.22, p.y);
	float r = length(ring);
	float angle = atan(ring.y, ring.x);
	float angle01 = (angle + PI) / TAU;
	float halo = exp(-abs(r - 0.307) * 22.0);
	color += vec3(0.015, 0.15, 0.22) * halo * (0.69 + 0.31 * sin(angle + 0.7));
	float interior = 1.0 - smoothstep(0.286, 0.291, r);
	float ripple = 0.5 + 0.5 * sin(r * 130.0 - 2.2 * TIME + 5.0 * sin(angle * 3.0 + r * 23.0));
	color = mix(color, vec3(0.014, 0.052, 0.081) + vec3(0.012, 0.061, 0.089) * ripple, interior);
	float band = smoothstep(0.29, 0.293, r) * (1.0 - smoothstep(0.325, 0.328, r));
	float shade = 0.10 + 0.18 * max(0.0, sin(angle + 2.5));
	color = mix(color, vec3(0.28, 0.47, 0.52) * shade, band);
	float rim = 1.0 - smoothstep(0.0005, 0.002, abs(r - 0.292));
	float outer_rim = 1.0 - smoothstep(0.001, 0.0022, abs(r - 0.327));
	float index = step(abs(fract(angle01 * 48.0) - 0.5), 0.10);
	color += vec3(0.19, 0.49, 0.62) * rim + vec3(0.15, 0.25, 0.30) * outer_rim;
	color += vec3(0.32, 0.22, 0.13) * index * smoothstep(0.303, 0.308, r) * (1.0 - smoothstep(0.314, 0.319, r));
	COLOR = vec4(color, 1.0);
}
