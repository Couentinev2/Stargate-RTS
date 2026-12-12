shader_type spatial;
render_mode cull_disabled;

void vertex() {
	float tip = UV.y * UV.y;
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float wind = sin(dot(world, vec2(1.8, 1.23)) + TIME * 1.9);
	VERTEX.x += tip * (0.057 * wind + 0.03);
	VERTEX.z += tip * 0.038 * cos(wind * 2.4 + TIME * 0.8);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, mat3(VIEW_MATRIX)[1], 0.41));
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
