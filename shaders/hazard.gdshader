shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.15, 0.1, 1.0);
void fragment() {
	vec2 p = UV;
	float border = step(p.x, 0.04) + step(0.96, p.x) + step(p.y, 0.04) + step(0.96, p.y);
	float stripes = step(0.5, fract((p.x + p.y) * 7.0 - TIME * 0.6));
	float pulse = 0.55 + 0.45 * sin(TIME * 7.0);
	ALBEDO = color.rgb * 2.0;
	ALPHA = clamp(border, 0.0, 1.0) * 0.9 + stripes * 0.22 * pulse;
}
