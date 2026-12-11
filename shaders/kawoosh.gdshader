shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add;
uniform float k = 0.0;
varying vec3 lp;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	lp = VERTEX;
	float n = noise(VERTEX * 5.0 + vec3(0.0, 0.0, TIME * 9.0));
	VERTEX += NORMAL * (n - 0.4) * 0.22;
}
void fragment() {
	float n = noise(lp * 7.0 + vec3(TIME * 3.0, 0.0, -TIME * 11.0));
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	vec3 col = mix(vec3(0.25, 0.6, 1.0), vec3(0.9, 0.98, 1.0), n);
	ALBEDO = col * (1.5 + fres * 2.5);
	ALPHA = clamp(0.55 + fres * 0.6 + n * 0.3, 0.0, 1.0) * smoothstep(0.0, 0.08, k);
}
