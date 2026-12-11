shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The "puddle": rippling liquid surface with edge glow, refraction and splash ripples.
uniform float open = 1.0;
uniform float flash = 0.0;
uniform vec3 ripple0 = vec3(0.0, 0.0, 99.0);
uniform vec3 ripple1 = vec3(0.0, 0.0, 99.0);
uniform vec3 ripple2 = vec3(0.0, 0.0, 99.0);
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.5 + noise(p * 2.03 + 3.1) * 0.28 + noise(p * 4.1 + 7.7) * 0.14 + noise(p * 8.3 + 1.3) * 0.08; }
float rip(vec2 p, vec3 r) {
	float d = length(p - r.xy);
	return sin(d * 34.0 - r.z * 16.0) * exp(-d * 3.5) * exp(-r.z * 2.2) * step(d, r.z * 1.6 + 0.1);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > open) { discard; }
	float t = TIME;
	vec2 q = p * 3.2;
	float n1 = fbm(q + vec2(t * 0.35, -t * 0.22) + fbm(q * 1.7 - t * 0.25) * 1.2);
	float n2 = fbm(q * 2.3 - vec2(t * 0.5, t * 0.31));
	float waves = sin(r * 22.0 - t * 2.6 + n1 * 7.0) * 0.5 + 0.5;
	float rp = rip(p, ripple0) + rip(p, ripple1) + rip(p, ripple2);
	float v = n1 * 0.65 + n2 * 0.25 + waves * 0.16 + rp * 0.9;
	vec3 deep = vec3(0.02, 0.16, 0.5);
	vec3 mid = vec3(0.12, 0.5, 0.95);
	vec3 hi = vec3(0.75, 0.95, 1.0);
	vec3 col = mix(deep, mid, smoothstep(0.25, 0.6, v));
	col = mix(col, hi, smoothstep(0.62, 0.9, v));
	// caustic sparkle
	col += hi * pow(max(0.0, sin(n1 * 26.0 + t * 1.5)), 12.0) * 0.35;
	vec2 off = vec2(n1 - 0.5, n2 - 0.5) * 0.05 + rp * 0.03;
	vec3 behind = texture(screen_tex, SCREEN_UV + off).rgb;
	col = mix(col, behind * vec3(0.5, 0.8, 1.3) + col * 0.5, 0.22);
	float edge = smoothstep(open - 0.16, open, r);
	col += vec3(0.6, 0.85, 1.0) * edge * 1.8;
	ALBEDO = col * (1.55 + flash * 5.0);
	ALPHA = 0.97;
}
