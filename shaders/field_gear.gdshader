shader_type spatial;
// One material per skinned kit. Bind-pose coordinates survive animation. The cloth weave
// and scuffed alloy stay anchored to moving limbs, with no extra tangent or colour passes.
uniform sampler2D dust : filter_linear_mipmap_anisotropic;
uniform sampler2D weave : filter_linear_mipmap_anisotropic;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic;

void fragment() {
	float metal = COLOR.a;
	vec3 dye = pow(max(COLOR.rgb, vec3(0.001)), vec3(2.2));
	vec3 base = dye;
	float rough = mix(0.86, 0.52, metal);
	if (length(VERTEX) < 32.0) {
		float cloth = dot(texture(weave, UV * 2.75).rgb, vec3(.3,.6,.1)) - 0.534;
		float wear = dot(texture(scuffs, UV2 * 1.33).rgb, vec3(.3,.6,.1)) - 0.33;
		float grain = mix(cloth * 1.75 + wear, wear * 4.8 + cloth * 0.72, metal);
		float stains = dot(texture(dust, UV * .56).rgb, vec3(.3,.6,.1));
		float streaks = dot(texture(dust, UV2 * vec2(2.82,0.73)).rgb, vec3(.3,.6,.1));
		float close_up = 1.0 - smoothstep(17.0,32.0,length(VERTEX));
		base *= 1.0 + clamp(grain + (stains-.178)*1.95, -0.57,0.53) * close_up;
		// Muted ochre dust settles in the fabric. Exposed edges are polished bright.
		float chips = smoothstep(.279,.355,streaks + max(.0,grain)*.13);
		base = mix(base, vec3(.26,.20,.14), smoothstep(.196,.35,stains)*.072*close_up);
		base = mix(base, mix(base*1.46,vec3(.41,.38,.33),metal), chips*.29*close_up);
		rough -= grain * 0.34 * close_up;
		// Fine relief in the screen-space tangent plane. No additional normal atlas.
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 tx = cross(dy, NORMAL);
		vec3 ty = cross(NORMAL, dx);
		float det = dot(dx, tx);
		vec3 gradient = tx * dFdx(grain) + ty * dFdy(grain);
		NORMAL = normalize(NORMAL - gradient * 0.00067 * close_up * sign(det) / max(1e-8, abs(det)));
	}
	ALBEDO = base;
	METALLIC = mix(0.02, 0.64, metal);
	ROUGHNESS = clamp(rough, 0.32, 0.93);
	SPECULAR = mix(0.24, 0.38, metal);
}