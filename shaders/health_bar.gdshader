shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled;
uniform float hp = 1.0;
uniform vec4 color : source_color = vec4(0.3, 1.0, 0.4, 1.0);
void vertex() {
	// screen-facing billboard that keeps its world scale
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc.x, INV_VIEW_MATRIX[1] * sc.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 uv = UV;
	float border = step(uv.x, 0.03) + step(0.97, uv.x) + step(uv.y, 0.16) + step(0.84, uv.y);
	vec3 fill = mix(vec3(0.9, 0.15, 0.1), mix(vec3(0.95, 0.8, 0.15), color.rgb, smoothstep(0.45, 0.75, hp)), smoothstep(0.15, 0.45, hp));
	vec3 c = mix(vec3(0.06, 0.06, 0.07), fill * 1.2, step(uv.x, hp));
	c = mix(c, vec3(0.0), clamp(border, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = 0.95;
}
