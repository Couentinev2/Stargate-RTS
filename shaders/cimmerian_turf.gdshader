shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;
void vertex() {
	pos = VERTEX;
}
void fragment() {
	vec2 p = pos.xz;
	vec3 thatch = texture(grass, p * 0.21).rgb;
	vec3 frost = texture(snow, p * 0.13).rgb;
	float variation = texture(grass, p * 0.046).g;
	float cover = smoothstep(1.21, 1.75, pos.y * 0.165 + variation * 1.3 + thatch.g * 0.9);
	ALBEDO = mix(thatch * vec3(0.57, 0.49, 0.32), frost * vec3(0.56, 0.61, 0.7), cover);
	ROUGHNESS = 0.92;
}
