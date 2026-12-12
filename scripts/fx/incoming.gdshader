shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float phase;
uniform float elapsed;
uniform float power;

void fragment(){
	vec2 p = (UV - .5) * 13.;
	float radius = length(p);
	float angle = atan(p.x, -p.y + .0001);
	float arc = fract(angle / TAU);
	float chase = pow(fract(arc * 2. - elapsed * .68), 4.);
	float sleeve = exp(-abs(radius-4.16)*3.8);
	float rivet = smoothstep(.26,.4,abs(fract(arc*72.+.5)-.5));
	float lock = 1. - smoothstep(phase,phase+.045,arc);
	float rail = (1.-smoothstep(.046,.084,abs(radius-4.45))) * (.25+.75*rivet) * lock;
	float chevron = pow(.5+.5*cos(angle*9.),40.)*exp(-abs(radius-4.48)*3.);
	float light = (sleeve * (.47+chase*1.85) + rail + chevron*2.5*lock) * power;
	ALBEDO = vec3(3.1,.29,.043)*light + vec3(1.,.45,.12)*pow(light,2.);
	ALPHA = 1.;
}
