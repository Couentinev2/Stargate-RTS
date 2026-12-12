shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age = 0.;
uniform vec4 tint : source_color;
void fragment(){
	vec2 p = UV*2.-1.;
	float r = length(p);
	float a = atan(p.y,p.x+.00001);
	float spread = smoothstep(0.,.28,age)*(1.-smoothstep(.62,1.,age));
	float k = r / max(.01,spread);
	float folds = sin(a*9.+k*8.-age*10.)+.5*sin(a*17.-age*14.)+.2*sin(a*43.+age*21.);
	float edge = .72+.054*folds;
	float streak = pow(.5+.5*cos(a*39.+k*.7+2.*sin(a*11.-age*6.)),4.);
	float rim = exp(-abs(k-edge)*22.);
	float rays = (.24+streak)*exp(-abs(k-edge)*5.);
	vec3 void_color = mix(vec3(.018,.032,.084),tint.rgb,.025+.12*k);
	vec3 light = tint.rgb*(.76*rays+2.38*rim) + vec3(1.31,1.51,1.9)*rim;
	ALBEDO = void_color + light;
	ALPHA = (1.-smoothstep(edge,edge+.18,k))*.94;
}
