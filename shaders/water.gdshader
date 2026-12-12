shader_type spatial;
render_mode cull_back, depth_draw_always;
uniform vec4 shallow : source_color = vec4(0.18, 0.5, 0.52, 1.0);
uniform vec4 deep : source_color = vec4(0.03, 0.16, 0.24, 1.0);
uniform float wave_amp = 1.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.6 + noise(p * 2.1 + 3.0) * 0.3 + noise(p * 4.3 + 7.0) * 0.1; }

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.35;
	float h1 = fbm(p * 0.22 + vec2(t, t * 0.6));
	float h2 = fbm(p * 0.22 + vec2(0.9, 0.0) + vec2(t, t * 0.6));
	float h3 = fbm(p * 0.22 + vec2(0.0, 0.9) + vec2(t, t * 0.6));
	vec3 wn = normalize(vec3((h1 - h2) * 1.4 * wave_amp, 1.0, (h1 - h3) * 1.4 * wave_amp));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 up = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -up.z / up.w;
	float water_z = -VERTEX.z;
	float thick = max(scene_z - water_z, 0.0);
	float d = clamp(thick / 7.0, 0.0, 1.0);
	vec3 col = mix(shallow.rgb, deep.rgb, d);
	vec2 ruv = SCREEN_UV + wn.xz * 0.02 * clamp(thick, 0.0, 1.0);
	vec3 behind = texture(screen_tex, ruv).rgb;
	col = mix(behind * shallow.rgb * 1.6, col, clamp(thick / 3.0, 0.15, 0.95));
	float foam = (1.0 - smoothstep(0.0, 0.9, thick + (h1 - 0.5) * 0.8)) ;
	foam += smoothstep(0.72, 0.8, h1 * wave_amp * 0.6 + noise(p * 1.5 - t) * 0.35) * 0.5 * step(1.5, wave_amp);
	// Broken lace on the banks. A second, finer ripple catches in the shallows.
	float flecks = noise(p*vec2(1.3,2.7)+vec2(t*.7,-t*.52));
	float shallows = smoothstep(.23,1.4,thick)*(1.-smoothstep(1.4,5.5,thick));
	float caustic = 1.-smoothstep(.015,.075,abs(flecks*.39+h1*.61-.48));
	col += shallow.rgb*caustic*shallows*.31;
	foam *= .38+.62*smoothstep(.27,.64,flecks);
	col = mix(col, vec3(0.81, 0.92, 0.94), clamp(foam, 0.0, 1.0) * 0.79);
	ALBEDO = col;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
