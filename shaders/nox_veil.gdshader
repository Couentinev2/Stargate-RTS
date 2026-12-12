shader_type spatial;
render_mode world_vertex_coords;

uniform vec4 shell : source_color;
uniform vec4 light : source_color;
varying vec3 pos;
void vertex() {
	VERTEX.y += sin(TIME * 0.48) * 0.72;
	pos = VERTEX;
}
void fragment() {
	// An opaque, dithered cloak writes the proper depth for the game's fog of war.
	float wave = sin(TIME * 0.38 + pos.y * 0.029 + pos.x * 0.022 + pos.z * 0.021);
	float visible = smoothstep(-0.82, -0.62, wave);
	float dither = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	if (dither > visible) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float ripple = 0.75 + 0.25 * sin(pos.y * 7.0 - TIME * 3.7);
	ALBEDO = shell.rgb;
	ROUGHNESS = 0.31;
	METALLIC = 0.43;
	EMISSION = light.rgb * 0.74 + vec3(0.29, 0.98, 0.79) * ripple * (edge * 0.19 + 1.0 - visible);
}
