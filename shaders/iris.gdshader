shader_type spatial;
render_mode cull_disabled;
uniform float closed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	float a = atan(p.y, p.x);
	float ap = (1.0 - closed) * 1.02;
	// 20 curved blades whose inner edge spirals shut
	float blade = fract((a + r * 1.6 + closed * 2.5) * 20.0 / 6.28318);
	float edge_r = ap + (blade - 0.5) * 0.05 * (1.0 - closed);
	if (r < edge_r) { discard; }
	float line = smoothstep(0.0, 0.06, blade) * smoothstep(1.0, 0.94, blade);
	vec3 col = mix(vec3(0.2, 0.21, 0.23), vec3(0.62, 0.64, 0.68), line * (0.75 + 0.25 * sin(r * 40.0)));
	ALBEDO = col;
	METALLIC = 0.9;
	ROUGHNESS = 0.32;
}
