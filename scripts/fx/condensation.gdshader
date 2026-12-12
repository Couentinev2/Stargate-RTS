shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
void vertex(){
	float scale = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz*scale,0.), vec4(INV_VIEW_MATRIX[1].xyz*scale,0.), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p = UV*2.-1.;
	p += .1*sin(p.yx*5.+TIME*1.6) + .04*cos(p*10.+TIME);
	float density = 1.-smoothstep(.08,1.,length(p));
	ALBEDO = COLOR.rgb * vec3(.67,1.02,1.32);
	ALPHA = COLOR.a*density;
}
