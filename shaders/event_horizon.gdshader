shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A deep liquid membrane fed by a bright boundary and disturbed by travellers.
uniform float open = 1.0;
uniform float flash = 0.0;
uniform vec3 ripple0 = vec3(0.0, 0.0, 99.0);
uniform vec3 ripple1 = vec3(0.0, 0.0, 99.0);
uniform vec3 ripple2 = vec3(0.0, 0.0, 99.0);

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
	float phase = TIME * 0.78;
	float bearing = atan(p.y, p.x);
	float f = fbm(p * 3.2 + vec2(phase * 0.31, -phase * 0.22));
	vec2 warp = p * 5.1 + vec2(f, -f) * 2.3;
	float flow = fbm(warp + vec2(phase * 0.42, phase * 0.27));
	float pearl = fbm((p + vec2(0.06, -0.08)) * 13.0 - vec2(phase * 0.55, phase * 0.17));
	float wake = rip(p, ripple0) + rip(p, ripple1) + rip(p, ripple2);
	float front = sin((r + wake * 0.06) * 34.0 + phase * 5.7 + flow * 7.0 + sin(bearing * 3.0) * 0.6);
	float threads = pow(0.5 + 0.5 * sin((flow + pearl * 0.22) * 25.0 - phase * 2.0 + front * 0.55), 9.0);
	float current = smoothstep(0.31, 0.75, flow * 0.7 + f * 0.33 + wake * 0.28);
	vec3 color = mix(vec3(0.006, 0.043, 0.11), vec3(0.025, 0.49, 0.81), current);
	color += vec3(0.33, 0.91, 1.0) * threads * (0.26 + current * 0.55);
	color += vec3(0.07, 0.5, 0.81) * pow(max(0.0, front), 3.0) * (0.12 + abs(wake));
	float edge = smoothstep(max(0.0, open - 0.15), open, r);
	float corona = edge * (0.65 + 0.35 * sin(bearing * 10.0 - phase * 3.0 + f * 9.0));
	color += vec3(0.27, 0.83, 1.0) * (edge * 0.54 + corona * 0.48);
	ALBEDO = color * (1.25 + flash * 3.0);
	ALPHA = 1.0 - smoothstep(max(0.0, open - 0.018), open, r);
}
