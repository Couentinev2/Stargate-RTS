shader_type canvas_item;
render_mode unshaded;

uniform vec4 tint : source_color = vec4(0.3, 0.6, 0.8, 1.0);
uniform int world = 0;
uniform float seed = 0.0;
uniform float water = 0.25;
uniform float clouds = 0.5;
uniform float ice = 0.25;
uniform float intel = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(91.7, 273.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 15.61) * 0.27
		+ noise(p * 4.2 + 32.4) * 0.13 + noise(p * 8.9) * 0.05;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.18;
	float r = length(p);
	vec3 normal = vec3(p, sqrt(max(0.0, 1.0 - dot(p, p))));
	float light = max(0.0, dot(normal, normalize(vec3(-0.62, -0.43, 0.56))));
	vec2 geo = vec2(atan(normal.x, max(0.001, normal.z)), asin(clamp(normal.y, -1.0, 1.0)));
	geo = geo * vec2(3.6, 4.3) + vec2(seed * 13.1, seed * 8.7);
	float relief = fbm(geo);
	float land = smoothstep(water - 0.055, water + 0.025, relief);
	vec3 ocean = mix(vec3(0.025, 0.13, 0.24), tint.rgb * 0.55, 0.27);
	vec3 rock = tint.rgb * (0.58 + relief * 0.93);
	rock = mix(rock, mix(tint.rgb, vec3(0.95, 0.87, 0.72), 0.53),
		smoothstep(0.54, 0.81, relief));
	vec3 surface = mix(ocean, rock, land);
	vec3 glow = vec3(0.0);
	if (world == 3) {
		// Embers emerge in the rifts between basalt flows.
		float rift = abs(relief - .43 + .09 * (noise(geo * 7.) - .5));
		glow = vec3(.87,.12,.012) * (1.0 - smoothstep(.006,.046,rift));
	} else if (world == 7 || world == 11) {
		// Chains of settlements along the coast, visible on the night side.
		float coast = 1.0 - smoothstep(.02, .14, abs(relief - water));
		glow = (world==11 ? vec3(1.,.69,.24) : vec3(.54,.93,1.)) * coast * land * smoothstep(.76,.99,noise(geo * 16.)) * (1.-light);
	} else if (world == 6) {
		surface *= mix(vec3(.21,.63,.64),vec3(1.3,1.16,.92),smoothstep(.4,.65,relief));
	} else if (world == 1 || world == 8) {
		float beds = sin(geo.y * 4.5 + relief * 11.);
		surface *= 1.0 + beds * .14;
	}
	float cap = smoothstep(0.73, 0.99, abs(p.y) + (relief - 0.52) * 0.42) * ice;
	surface = mix(surface, vec3(0.91, 0.96, 1.0), cap);
	float vapor = fbm(geo * vec2(1.9, 3.6) + vec2(31.0 + TIME * 0.014, 16.0));
	surface = mix(surface, vec3(0.85, 0.94, 1.0), smoothstep(0.51, 0.72, vapor) * clouds);
	vec3 atmosphere = mix(tint.rgb, vec3(0.46, 0.76, 1.0), 0.4);
	vec3 lit = surface * (0.13 + light * 1.02);
	lit += glow;
	lit += atmosphere * pow(1.0 - normal.z, 3.0) * (0.12 + light * 0.57);
	lit = mix(vec3(dot(lit, vec3(0.22, 0.68, 0.1))) * vec3(0.75, 0.9, 1.12), lit, intel);
	float globe = 1.0 - smoothstep(0.98, 1.0, r);
	float halo = smoothstep(1.0, 1.013, r) * (1.0 - smoothstep(1.013, 1.085, r));
	COLOR = vec4(mix(atmosphere, lit, globe), max(globe, halo * (0.08 + light * 0.28)));
}
