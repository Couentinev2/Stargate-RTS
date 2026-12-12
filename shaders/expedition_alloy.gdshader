shader_type spatial;

// Paint on prefabricated panels. Use the physical size of a sheet across the
// assembled building so batching a wall never stretches the surface treatment.
uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 enamel : source_color;
uniform float panel_size = 1.0;
varying vec3 world;
varying vec3 direction;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	direction = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 axis = abs(direction);
	vec2 uv = axis.x > max(axis.y, axis.z) ? world.zy : (axis.z > axis.y ? world.xy : world.xz);
	vec2 tile = uv / (panel_size * vec2(1.30, 0.85));
	vec2 footprint = max(fwidth(tile), vec2(0.00001));
	vec2 edge = abs(fract(tile + 0.5) - 0.5);
	vec2 joint = 1.0 - smoothstep(vec2(0.001), footprint + 0.005, edge);
	float lod = 1.0 - smoothstep(0.03, 0.14, max(footprint.x, footprint.y));
	float gap = max(joint.x, joint.y) * lod;
	float rivet = (1.0 - smoothstep(0.008, footprint.y + 0.011, length(edge - 0.054))) * lod;
	float patina = texture(weather, uv * 0.33).r;
	float dust = texture(weather, uv * vec2(1.16, 0.28)).r;
	float grain = texture(weather, uv * 1.64).r;
	float variation = fract(sin(dot(mod(floor(tile), 31.0), vec2(5.357, 6.411))) * 147.55);
	float accumulation = (1.0 - smoothstep(0.014, 0.086, min(edge.x, edge.y))) * lod;
	float shade = 0.028 + 0.76 * patina + 0.32 * dust + 0.22 * grain + 0.16 * variation;
	shade = clamp(shade, 0.34, 1.24);
	shade *= 1.0 - 0.65 * gap - 0.56 * rivet - 0.28 * accumulation * dust;
	ALBEDO = enamel.rgb * shade;
	METALLIC = 0.32;
	ROUGHNESS = 0.24 + patina * 0.39 + accumulation * 0.06;
}
