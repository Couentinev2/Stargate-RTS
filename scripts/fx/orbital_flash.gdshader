shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age = 0.;
float hash21(vec2 p){
	return fract(sin(dot(p,vec2(39.16,52.051))) * 8172.5);
}
float noise(vec2 p) {
	vec2 f = fract(p);
	vec2 i = floor(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec2 p = (UV-.5)*2.;
	float wave = 1.-pow(1.-age,3.);
	float tail = 1.-smoothstep(.44,1.,age);
	vec2 uv = p*(6.+(1.-wave)*9.) + vec2(.27,1.6)*age;
	float billow = noise(uv)*.55 + noise(uv*2.52)*.28 + noise(uv*5.78)*.17;
	float d = length(p) + (billow-.5)*.45;
	float heat = (1.3 - 1.47*age) - d;
	vec3 cloud = mix(vec3(.054,.045,.071),vec3(.32,.21,.16),billow);
	vec3 ember = mix(cloud,vec3(3.7,.47,.086),smoothstep(-.2,.09,heat));
	ember += vec3(3.75,3.1,1.84)*smoothstep(.14,.51,heat);
	float flame = 1. - smoothstep(.08+wave*.31,.15+wave*.37,d);
	float ring = exp(-abs(length(p)-wave*.91)*54.)*(1.-age);
	float ray = exp(-abs(p.y)*52.)*exp(-abs(p.x)*2.2)*(1.-smoothstep(.0,.47,age));
	ALBEDO = ember * flame + vec3(2.7,1.06,.42)*ring + vec3(2.1,1.61,1.3)*ray;
	ALPHA = min(1.,flame+ring+ray)*tail*(1.-smoothstep(.9,1.,length(p)));
}
