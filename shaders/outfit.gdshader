shader_type spatial;
// Recolours a painted CC0 outfit texture by region, keeping its painted shading:
// green cloth -> cloth_a (light panels) / cloth_b (dark panels), brown leather -> leather,
// grey metal -> metal. Lets one outfit serve as SG-1 fatigues, Jaffa armour or Abydonian robes.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 cloth_a : source_color = vec3(0.36, 0.39, 0.25);
uniform vec3 cloth_b : source_color = vec3(0.24, 0.27, 0.17);
uniform vec3 leather : source_color = vec3(0.1, 0.09, 0.08);
uniform vec3 metal : source_color = vec3(0.35, 0.36, 0.38);
uniform float metal_metallic = 0.6;
uniform float keep_original = 0.0;
// 1 = treat brown leather like cloth (robes)
uniform float leather_as_cloth = 0.0;
uniform float has_orm = 1.0;
uniform bool fatigues = false;
uniform sampler2D dapple : filter_linear_mipmap_anisotropic;
uniform sampler2D weave : filter_linear_mipmap_anisotropic;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	vec3 hsv = rgb2hsv(c);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	float green = smoothstep(0.14, 0.2, hsv.x) * (1.0 - smoothstep(0.5, 0.56, hsv.x)) * smoothstep(0.12, 0.25, hsv.y);
	float grey = 1.0 - smoothstep(0.1, 0.22, hsv.y);
	float brown = clamp(1.0 - green - grey, 0.0, 1.0);
	// cloth: bright panels map to cloth_a, dark panels to cloth_b; painted folds survive as a gain
	vec3 cloth = mix(cloth_b, cloth_a, smoothstep(0.08, 0.3, lum));
	float gain_c = mix(0.75, 1.25, smoothstep(0.04, 0.4, lum));
	vec3 col_c = cloth * gain_c;
	vec3 col_l = mix(leather * mix(0.7, 1.35, smoothstep(0.05, 0.35, lum)), col_c, leather_as_cloth);
	vec3 col_m = metal * mix(0.6, 1.4, smoothstep(0.2, 0.8, lum));
	vec3 col = col_c * green + col_l * brown + col_m * grey;
	if (fatigues) {
		float pattern = dot(texture(dapple, UV2 * 0.47).rgb, vec3(0.3,0.6,0.1));
		float fabric = dot(texture(weave, UV2 * 2.75).rgb, vec3(0.3,0.6,0.1)) - 0.534;
		float shade = mix(0.56, 1.02, smoothstep(.125,.168,pattern));
		shade += 0.23 * smoothstep(.202,.214,pattern);
		col *= max(0.24, shade + fabric * 1.32);
		col = mix(col, col.g * vec3(1.05,0.94,0.74), smoothstep(0.23,0.317,pattern) * 0.57);
	}
	ALBEDO = mix(col, c, keep_original);
	vec3 orm = texture(orm_tex, UV).rgb;
	ROUGHNESS = mix(0.85, orm.g, has_orm) * mix(1.0, 0.55, grey);
	METALLIC = grey * metal_metallic * (1.0 - leather_as_cloth * 0.0);
	AO = mix(1.0, orm.r, has_orm);
	AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	SPECULAR = 0.4;
}