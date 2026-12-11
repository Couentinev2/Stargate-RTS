shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(0.3, 1.0, 0.4, 1.0);
uniform float square = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = mix(length(p), max(abs(p.x), abs(p.y)), square);
	float ring = smoothstep(0.80, 0.86, d) * (1.0 - smoothstep(0.94, 1.0, d));
	float a = atan(p.y, p.x) + TIME * 0.8;
	float dash = mix(1.0, smoothstep(-0.2, 0.2, sin(a * 8.0)) * 0.6 + 0.4, 1.0 - square);
	ALBEDO = color.rgb * 1.6;
	ALPHA = ring * dash * 0.95 + (1.0 - smoothstep(0.0, 0.86, d)) * 0.07;
}
