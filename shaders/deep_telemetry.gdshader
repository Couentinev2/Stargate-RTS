shader_type canvas_item;
render_mode unshaded;
uniform bool ship = false;
uniform float aspect = 1.5;
uniform float phase = 0.0;
float hash2(vec2 q) {
	vec3 p=fract(q.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
	vec2 cell=floor(p);
	vec2 u=fract(p); u=u*u*(3.-2.*u);
	return mix(mix(hash2(cell),hash2(cell+vec2(1.,0.)),u.x),
	           mix(hash2(cell+vec2(0.,1.)),hash2(cell+1.),u.x),u.y);
}
float fbm(vec2 p){
	float f=0.;
	float w=.54;
	for (int i=0;i<5;i++){
		f+=noise(p)*w;
		p=mat2(vec2(1.65,1.25),vec2(-1.25,1.65))*p+2.1;
		w*=.5;
	}
	return f;
}
float stars(vec2 p, float z) {
	vec2 grid=(p+vec2(phase*z*.00004,0.))*z;
	vec2 h=floor(grid);
	vec2 d=fract(grid)-vec2(hash2(h), hash2(h+12.));
	float glow=pow(hash2(h+174.),12.);
	return glow*.0016/(dot(d,d)+.0018);
}
void fragment(){
	vec2 p=UV;
	p.x*=aspect;
	vec2 sun=(UV-vec2(.71,.21))*vec2(aspect,1.);
	vec3 col=vec3(0.);
	if (ship) {
		float neb=fbm(p*3.+vec2(0.,phase*.004));
		col=mix(vec3(.008,.023,.052),vec3(.07,.2,.34),neb*neb);
		col+=vec3(.49,.18,.073)*pow(neb,3.);
		col+=(stars(p,95.)+stars(p,54.)+stars(p,24.))*vec3(1.6,1.8,2.2);
		col+=vec3(1.,.53,.21)*.008/(length(sun)+.009);
		vec2 axis=(UV-vec2(.33,2.14))*vec2(aspect,1.);
		float h=length(axis)-1.435;
		col+=vec3(.18,.57,1.)*exp(-abs(h)*48.);
		if(h<0.){
			float c=fbm(vec2(p.x*4.+phase*.009,sqrt(-h)*8.));
			vec3 rim=mix(vec3(.055,.16,.27),vec3(1.,.46,.19),smoothstep(.14,.91,UV.x));
			col=mix(col,rim*(.57+c*.9)*exp(h*5.),smoothstep(0.,.015,-h));
		}
	} else {
		vec2 sea=vec2(p.x,p.y*2.4+.01*phase);
		float s=fbm(sea*5.);
		float r=noise(vec2(sea.x*95.+s,sea.y*215.+phase*1.2));
		float wave=fbm(vec2(sea.x*17.,sea.y*42.+phase*.46)+2.*s);
		col=mix(vec3(.007,.075,.144),vec3(.015,.42,.49),s*.51+wave*.51);
		col+=vec3(.16,.36,.46)*smoothstep(.28,1.,1.-UV.y);
		float glare=exp(-abs(sun.x+s*.27-.14)*4.);
		col+=vec3(.97,.64,.37)*glare*(.16+smoothstep(.48,.81,r*.43+wave*.46+s*.11));
		col+=.11*r*r;
		vec2 c=(UV-vec2(.5,.575))*vec2(aspect,1.);
		col*=.56+.44*smoothstep(.09,.29,length(c*vec2(1.,2.))+.05*wave);
	}
	col*=.35+.65*smoothstep(0.,.29,1.-UV.y);
	col*=.67+.33*smoothstep(0.,.16,UV.y);
	COLOR=vec4(col,1.);
}
