shader_type spatial;
render_mode unshaded;

varying float tip;

void vertex() {
	tip = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float phase = TIME * 6.5 + dot(MODEL_MATRIX[3].xz, vec2(5.7, 8.1));
	VERTEX.y += (0.15 * sin(phase) + 0.11 * cos(phase * 1.78)) * tip;
	VERTEX.x += (0.19 * sin(phase * 0.87) + 0.11) * tip;
	VERTEX.z += 0.13 * cos(phase * 0.95) * tip;
}

void fragment() {
	ALBEDO = mix(vec3(4.1, 1.66, 0.31), vec3(1.89, 0.17, 0.008), tip);
}
