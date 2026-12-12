shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// A single soft billboard per chimney. Drift inland in the wind off the sea.
varying float offset;
void vertex() {
	offset = dot(MODEL_MATRIX[3].xz, vec2(0.24, 0.95));
	float t = 1.0 - UV.y;
	vec3 world = MODEL_MATRIX[3].xyz + vec3(1.1, 0.0, 1.5) * t * t;
	world += INV_VIEW_MATRIX[0].xyz * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}
void fragment() {
	float y = 1.0 - UV.y;
	float a = y * 8.0 - TIME * 1.9 + offset;
	float x = UV.x - 0.5 + sin(a) * 0.09 * y;
	float radius = 0.041 + y * (0.24 + cos(a * 2.23) * 0.14);
	float haze = 1.0 - smoothstep(0.0, radius, abs(x));
	ALBEDO = vec3(0.60, 0.66, 0.7);
	ALPHA = haze * smoothstep(0.0, 0.09, y) * (1.0 - y) * 0.44;
}
