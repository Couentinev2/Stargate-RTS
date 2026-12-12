shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform int page = 0;
float band(float r, float a) {
	return 1. - smoothstep(a,a+.012,abs(r));
}
void fragment(){
	vec2 v = UV * 2. - 1.;
	vec2 q = v*vec2(1.7,1.);
	vec2 g = abs(fract(q*5.+.5)-.5);
	float grid = (1.-smoothstep(.01,.045,min(g.x,g.y)));
	float r = length(q);
	float theta = atan(q.y,q.x);
	vec3 color = vec3(.009,.036,.055) + grid * vec3(.012,.05,.067);
	vec3 mint = vec3(.10,1.5,1.70);
	vec3 amber = vec3(1.9,.77,.19);
	if (page==0) {
		float dial = band(r-.78,.009)+band(r-.61,.018)+band(r-.56,.005);
		float index = max(0.,sin(theta*39.+TIME*.25));
		dial += band(r-.685,.037)*index;
		float seven = sin(theta*9.);
		color += mint*dial;
		color += amber*step(.55,seven)*band(r-.78,.067);
		color += mint*band(q.y+.08*sin(q.x*4.-TIME),.009)*step(r,.5);
		color += mint*vec3(.36,.51,.8)*band(r-.43,.006);
		if(abs(q.x)>1.) {
			color += mint*step(.26,fract(v.y*8.))*step(abs(q.x)-1.,.12+.35*fract(sin(floor(v.y*8.)+floor(TIME))*47.));
		}
	} else {
		float row = floor(UV.y*13.);
		float value = fract(sin(row*2.33+floor(TIME*.78)) * 57.2);
		color += (value>.83 ? amber : mint) * step(.44,fract(UV.y*13.)) * step(UV.x,.23+value*.67) * (.48+.4*step(.35,fract(UV.x*17.)));
	}
	ALBEDO = color*(.89+.11*sin(UV.y*320.));
}
