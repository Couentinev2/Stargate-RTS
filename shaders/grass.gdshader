shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec4 color : source_color = vec4(0.3, 0.5, 0.16, 1.0);
varying float tip;
void vertex() {
	tip = VERTEX.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.27) * 0.12 + sin(TIME * 3.1 + w.x * 1.1) * 0.04;
	VERTEX.x += sway * VERTEX.y;
	VERTEX.z += sway * 0.6 * VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = color.rgb * mix(0.55, 1.25, clamp(tip * 1.3, 0.0, 1.0));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
