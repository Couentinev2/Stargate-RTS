shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
uniform vec4 tint: source_color;
uniform float age = 0.;
void fragment(){
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
	float pulse = exp(-abs(age*1.3-rim)*9.);
	float fade = 1.-smoothstep(.33,1.,age);
	ALBEDO = tint.rgb*(2.3*rim+.75*pulse);
	ALPHA = fade;
}
