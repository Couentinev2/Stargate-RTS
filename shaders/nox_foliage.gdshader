shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

// UV.x measures the distance from the stem. Keep the inner whorl attached.
varying float phase;
void vertex() {
	phase = dot(VERTEX.xz, vec2(0.34, 0.21)) + VERTEX.y * 0.12 + TIME * 1.4;
	float wind = UV.x * (0.14 * sin(phase) + 0.035 * sin(phase * 4.0));
	VERTEX.x += wind;
	VERTEX.y += wind * 0.6;
}
void fragment() {
	float rib = pow(clamp(1.0 - abs(UV.y * 2.0 - 1.0), 0.0, 1.0), 12.0);
	float tip = smoothstep(0.42, 1.0, UV.x);
	vec3 pigment = COLOR.rgb * (0.4 + 0.6 * UV.x + 0.3 * rib);
	ALBEDO = pigment;
	ROUGHNESS = 0.68;
	float glow = (0.23 + 0.22 * sin(phase)) * tip;
	EMISSION = pigment * (glow + 0.04) + vec3(0.02, 0.19, 0.15) * tip * tip;
}
