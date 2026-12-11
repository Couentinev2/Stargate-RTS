shader_type spatial;
render_mode cull_back;
// Splat-mapped terrain: 4 PBR layers blended by vertex colour, with two-scale sampling and macro variation to hide tiling.
uniform sampler2D albedo0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo3 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal0 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal1 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal2 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal3 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint0 : source_color = vec4(1.0);
uniform vec4 tint1 : source_color = vec4(1.0);
uniform vec4 tint2 : source_color = vec4(1.0);
uniform vec4 tint3 : source_color = vec4(1.0);
uniform float uvs0 = 0.1;
uniform float uvs1 = 0.1;
uniform float uvs2 = 0.1;
uniform float uvs3 = 0.1;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform float rough_base = 0.95;

varying vec3 lpos;
varying vec3 wnormal;
varying vec4 splat;

void vertex() {
	lpos = VERTEX;
	wnormal = NORMAL;
	splat = COLOR;
}

vec3 layer(sampler2D tex, vec2 p, float s) {
	vec3 a = texture(tex, p * s).rgb;
	vec2 q = vec2(p.x * 0.86 + p.y * 0.5, p.y * 0.86 - p.x * 0.5) * s * 0.23;
	vec3 b = texture(tex, q).rgb;
	return mix(a, b, 0.45) * 1.02;
}

void fragment() {
	vec2 p = lpos.xz;
	float macro = texture(macro_noise, p * 0.0045).r;
	float macro2 = texture(macro_noise, p * 0.021 + vec2(0.37, 0.11)).r;
	vec4 w = splat;
	// sharpen transitions with a little noise so blends are not linear smears
	w = clamp(w + (macro2 - 0.5) * 0.35 * step(0.02, w), 0.0, 1.0);
	w = w * w;
	w /= (w.r + w.g + w.b + w.a + 0.0001);
	vec3 c0 = layer(albedo0, p, uvs0) * tint0.rgb;
	vec3 c1 = layer(albedo1, p, uvs1) * tint1.rgb;
	vec3 c2 = layer(albedo2, p, uvs2) * tint2.rgb;
	vec3 c3 = layer(albedo3, p, uvs3) * tint3.rgb;
	vec3 col = c0 * w.r + c1 * w.g + c2 * w.b + c3 * w.a;
	col *= mix(0.82, 1.16, macro);
	col = mix(col, col * vec3(1.06, 1.0, 0.92), macro2 * 0.5);
	ALBEDO = col;
	vec3 n0 = texture(normal0, p * uvs0).xyz * 2.0 - 1.0;
	vec3 n1 = texture(normal1, p * uvs1).xyz * 2.0 - 1.0;
	vec3 n2 = texture(normal2, p * uvs2).xyz * 2.0 - 1.0;
	vec3 n3 = texture(normal3, p * uvs3).xyz * 2.0 - 1.0;
	vec3 nm = n0 * w.r + n1 * w.g + n2 * w.b + n3 * w.a;
	vec3 wn = normalize(wnormal + vec3(nm.x, 0.0, -nm.y) * 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = rough_base;
	SPECULAR = 0.3;
}
