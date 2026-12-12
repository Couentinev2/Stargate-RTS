shader_type spatial;

// Interior silhouettes are shaded through solid, reflective panes. Two
// projections of the eye ray keep the foreground blinds and worktops at
// different depths, even once all of a building's panes share a single mesh.
uniform vec3 light_color : source_color;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 direction;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	direction = MODEL_NORMAL_MATRIX * NORMAL;
}

float band(float pos, float center, float width, float blur) {
	return 1.0 - smoothstep(width, width + blur, abs(pos - center));
}

void fragment() {
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 normal = normalize(direction);
	vec3 side = normalize(vec3(normal.z, 0.0001, -normal.x));
	float incidence = max(0.25, dot(normal, eye));
	vec2 offset = vec2(dot(eye, side), eye.y) / incidence;
	vec2 uv = vec2(dot(side, world), world.y);
	vec2 room = uv - offset * 0.54;
	vec2 detail = uv - offset * 0.19;
	vec2 aa = clamp(fwidth(room), vec2(0.002), vec2(0.3));
	vec2 bay = fract(room / vec2(1.48, 1.10));
	float ceiling = band(bay.y, 0.87, 0.027, aa.y) * band(bay.x, 0.5, 0.32, aa.x);
	float desk = band(bay.y, 0.26, 0.028, aa.y);
	float screen = band(bay.x, 0.29, 0.16, aa.x) * band(bay.y, 0.42, 0.105, aa.y);
	float cabinet = band(bay.x, 0.84, 0.11, aa.x) * (1.0 - smoothstep(0.60, 0.68, bay.y));
	float mullion = band(fract(detail.x * 1.52), 0.5, 0.024, aa.x);
	float blind = band(fract(uv.y * 10.0), 0.5, 0.07, 0.13) * (1.0 - smoothstep(0.018, 0.058, aa.y));
	float light = 0.29 + bay.y * 0.18 + ceiling * 1.03 - desk * 0.20 - cabinet * 0.23;
	float dirt = texture(weather, uv * 0.6).r;
	light *= (1.0 - mullion * 0.71 - blind * 0.13) * (0.70 + dirt * 0.39);
	ALBEDO = vec3(0.026, 0.049, 0.061) * (0.85 + dirt * 0.23);
	METALLIC = 0.31;
	ROUGHNESS = 0.17 + dirt * 0.14;
	EMISSION = (light_color * light + vec3(0.03, 0.21, 0.26) * screen) * (1.0 - abs(normal.y) * 0.63);
}
