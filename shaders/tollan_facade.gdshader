shader_type spatial;

// Ceramic ribbons frame a curtain wall. Light slowly moves between occupied rooms.
void fragment() {
	vec2 grid = UV * vec2(52.0, 13.0);
	vec2 cell = floor(grid);
	vec2 edge = abs(fract(grid) - 0.5);
	float lit = smoothstep(0.67, 0.89, sin(cell.x * 23.0 + cell.y * 4.8 + TIME * 0.28));
	float bar = smoothstep(0.41, 0.49, edge.x) + smoothstep(0.32, 0.43, edge.y);
	float mask = max(0.0, 1.0 - bar);
	float sky = pow(1.0 - max(dot(VIEW, NORMAL), 0.0), 2.0);
	ALBEDO = mix(vec3(0.024, 0.073, 0.111), vec3(0.026, 0.23, 0.37), mask);
	ROUGHNESS = 0.16;
	METALLIC = 0.56;
	EMISSION = vec3(0.047, 0.43, 0.86) * (0.28 * sky + mask * (0.07 + 0.69 * lit));
}
