shader_type spatial;

// Enamel cartouche on the sloping faces. The bands follow the panel UVs so
// their strokes stay aligned with the taper of the surrounding stone.
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

float groove(float d) {
	float w = max(fwidth(d) * 0.6, 0.002);
	return 1.0 - smoothstep(0.025 - w, 0.025 + w, abs(d));
}

void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5), UV.y);
	float rail = max(groove(p.x - 0.472), groove(2.0 * (p.x - 0.402)));
	float fret = groove(p.x - 0.308);
	fret *= step(0.24, fract(p.y * 26.0));
	vec2 q = vec2(p.x, fract(p.y * 6.0) - 0.5);
	float signet = mod(floor(p.y * 6.0), 3.0);
	float diamond = groove(q.x + abs(q.y * 0.63) - 0.18);
	float eye = groove(length(q * vec2(1.0, 0.78)) - 0.157);
	float stem = groove(q.x) * (1.0 - smoothstep(0.25, 0.32, abs(q.y)));
	float rune = signet < 1.0 ? max(diamond, stem) :
		signet < 2.0 ? max(eye, groove(q.y) * step(q.x, 0.24)) :
		max(stem, groove(abs(q.y) - q.x * 0.9 - 0.1) * step(q.x, 0.2));
	float inlay = max(max(rail, fret), rune * step(0.06, p.y) * step(p.y, 0.95));
	float mottling = texture(weather, UV * vec2(0.6, 2.6)).r;
	ALBEDO = mix(vec3(0.009, 0.036, 0.067), vec3(0.98, 0.57, 0.17), inlay) * (0.56 + mottling * 0.74);
	ROUGHNESS = mix(0.43, 0.26, inlay);
	METALLIC = mix(0.13, 0.54, inlay);
	EMISSION = vec3(0.14, 0.046, 0.019) * inlay;
}
