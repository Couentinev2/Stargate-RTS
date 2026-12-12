shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color = vec4(0.48, 0.15, 0.15, 1.0);
uniform vec4 thread : source_color = vec4(0.78, 0.60, 0.31, 1.0);

void vertex() {
	float seed = dot(MODEL_MATRIX[3].xz, vec2(0.11, 0.17));
	float slack = UV.y * UV.y;
	float fold = UV.x * 21.0 + TIME * 2.2 + seed;
	VERTEX.y += (sin(fold) * 0.055 + sin(TIME * 1.7 + seed) * 0.11) * slack;
	VERTEX.x += sin(TIME * 1.55 + seed + UV.y * 4.0) * slack * 0.08;
	NORMAL = normalize(vec3(-cos(fold) * slack * 0.74, 1.0, 0.0));
}

void fragment() {
	vec2 p = UV - vec2(0.5, 0.48);
	float bottom = 0.9 + abs(p.x) * 0.21;
	if (UV.y > bottom) {
		discard;
	}
	float weave = sin(UV.x * 620.0) * sin(UV.y * 320.0);
	float edge = smoothstep(0.445, 0.458, abs(p.x)) * (1.0 - smoothstep(0.472, 0.483, abs(p.x)));
	float medal = abs(p.x) + abs(p.y * 1.85);
	float outline = 1.0 - smoothstep(0.011, 0.027, abs(medal - 0.23));
	float needle = 1.0 - smoothstep(0.009, 0.021, abs(p.x));
	needle *= 1.0 - smoothstep(0.115, 0.133, abs(p.y));
	float foil = max(edge, max(outline, needle));
	ALBEDO = mix(cloth.rgb, thread.rgb, foil) * (0.84 + weave * 0.13 + 0.21 * sin(UV.x * 4.0));
	ROUGHNESS = mix(0.96, 0.74, foil);
	SPECULAR = 0.25;
}
