shader_type spatial;
render_mode cull_back, unshaded;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 3.0) * 0.3 + noise(p * 4.3 + 7.0) * 0.15; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz * 0.12;
	float t = TIME * 0.05;
	float n = fbm(p + vec2(t, -t * 0.7) + fbm(p * 1.7 - t) * 0.8);
	float crust = smoothstep(0.42, 0.62, n);
	vec3 hot = mix(vec3(0.9, 0.16, 0.02), vec3(1.0, 0.5, 0.08), smoothstep(0.1, 0.4, 1.0 - n));
	vec3 col = mix(hot * (1.25 + sin(TIME * 0.8 + n * 9.0) * 0.2), vec3(0.05, 0.02, 0.02), crust);
	ALBEDO = col;
}
