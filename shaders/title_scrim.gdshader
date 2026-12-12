shader_type canvas_item;
render_mode unshaded;

uniform float interface_edge = 0.36;

void fragment() {
	float rail = 0.92 - 0.87 * smoothstep(interface_edge - 0.20, interface_edge + 0.22, UV.x);
	float edges = 0.28 * pow(abs(UV.y * 2.0 - 1.0), 4.0);
	COLOR = vec4(0.012, 0.034, 0.052, min(0.96, rail + edges));
}
