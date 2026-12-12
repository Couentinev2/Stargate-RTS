shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
// Kawoosh: a turbulent, swirling plume. `core` = 1 for the bright inner shell, 0 for the wispy outer shell.
uniform float k = 0.0;
uniform float core = 0.0;
varying vec3 lp;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 + 9.1) * 0.15; }
void vertex() {
	lp = VERTEX;
	// swirl: twist around the plume's axis (local z), more toward the tip
	float tw = (VERTEX.z + 0.5) * (2.6 + core * 1.5) + TIME * (3.0 + core * 2.0);
	float n = fbm(VERTEX * 4.0 + vec3(0.0, 0.0, TIME * 7.0));
	float bulge = (n - 0.42) * (0.34 - core * 0.18) + sin(tw * 2.0 + atan(VERTEX.y, VERTEX.x) * 3.0) * 0.05;
	VERTEX += NORMAL * bulge;
}
void fragment() {
	float ang = atan(lp.y, lp.x);
	float swirl = ang * 2.0 + (lp.z + 0.5) * 9.0 - TIME * 8.0;
	float n = fbm(vec3(cos(swirl) * 1.6, sin(swirl) * 1.6, lp.z * 5.0 - TIME * 5.0));
	float streak = pow(0.5 + 0.5 * sin(swirl * 3.0 + n * 6.0), 3.0);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.4);
	vec3 deep = vec3(0.15, 0.45, 1.0);
	vec3 hi = vec3(0.85, 0.97, 1.0);
	vec3 col = mix(deep, hi, clamp(n * 0.8 + streak * 0.5 + core * 0.5, 0.0, 1.0));
	float tip = 1.0 - smoothstep(0.15, 0.5, lp.z);
	float fade_in = smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.82, 1.0, k));
	ALBEDO = mix(vec3(0.025, 0.29, 0.72), col, clamp(n + core * 0.42, 0.0, 1.0)) * (0.45 + fres * 0.9 + core * 0.7);
	ALPHA = clamp((0.25 + fres * 0.45 + n * 0.3 + streak * 0.3) * (0.45 + core * 0.35), 0.0, 1.0) * fade_in * mix(1.0, tip, 0.6);
}
