shader_type spatial;

varying vec3 branch_pos;

void vertex() {
	branch_pos = VERTEX;
}

void fragment() {
	float stems = sin(UV.y * 65.0 - UV.x * 23.0);
	float needles = sin(UV.x * 177.0 + stems * 1.5) * sin(UV.y * 125.0);
	float fringe = smoothstep(0.7, 0.99, UV.y);
	// Each shared whorl breaks up into overlapping needles toward its tips.
	if (UV.x >= 0.0 && needles * 0.7 + stems * 0.3 > 1.05 - fringe * 0.93) {
		discard;
	}
	float grain = sin(dot(branch_pos, vec3(16.9, 37.7, 28.1))) * sin(branch_pos.z * 21.5);
	float detail = UV.x >= 0.0 ? 0.91 + needles * 0.15 + stems * 0.07 : 0.91 + grain * 0.12;
	ALBEDO = COLOR.rgb * detail;
	ROUGHNESS = 0.94;
	SPECULAR = 0.1;
}
