shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, depth_draw_always, specular_schlick_ggx;
uniform vec2 extent;
uniform vec2 pull;
uniform sampler2D ink : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float opening : hint_range(0.,1.) = 0.;

void vertex(){
	float slack = COLOR.r;
	VERTEX.y += slack * COLOR.g * (.036*sin(TIME*1.64+UV.x*.86+UV.y*.39)
			+.024*cos(TIME*2.5+UV.y*2.15));
	float reach = dot(extent,abs(pull));
	float t = (dot(VERTEX.xz,pull)/reach+1.)*.5;
	float wave = opening*(1.-opening)*4.;
	// Pull the inner hem past the outer one, gathering the fabric in folds.
	float s = clamp(opening + wave*(.036*sin(dot(UV,pull.yx)*.84)-.13*t),0.,1.);
	float pleat = sin(t*44.+s*3.2);
	VERTEX.xz = mix(VERTEX.xz,VERTEX.xz*abs(pull.yx)+pull*(reach-.12),s);
	VERTEX.y += wave*(.78*pleat+.38*pleat*pleat+1.08);
	VERTEX.y *= pow(1.-s,.52);
}

float hash(vec2 p){
	vec3 a = fract(p.xyx*vec3(.1031,.103,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float dust(vec2 p){
	vec2 i=floor(p), a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),a.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),a.x),a.y);
}

float strip(float d,float width){
	float aa=max(fwidth(d)*.65,.004);
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}

void fragment(){
	vec2 edge=extent-abs(UV);
	float hem=min(edge.x,edge.y);
	float field=dust(UV*.89)*.55+dust(UV*3.)*.32+dust(UV*16.)*.13;
	float twill=sin(UV.x*76.)*sin(UV.y*74.)*(1.-smoothstep(.02,.09,length(fwidth(UV))));
	float gather=.82+.18*COLOR.g+.22*(COLOR.b-.5);
	vec3 canvas=mix(vec3(.038,.072,.091),vec3(.082,.159,.176),field);
	vec3 border=vec3(.025,.046,.063);
	vec3 stitch=vec3(.53,.56,.5);
	vec3 safety=vec3(.86,.426,.051);
	vec3 cloth=canvas;
	// Doubled textile hem, stitched seams and anchor eyelets.
	cloth=mix(cloth,border,.84*strip(hem,.39));
	float dash=smoothstep(.18,.47,fract((UV.x+UV.y)*5.));
	cloth=mix(cloth,stitch,strip(hem-.29,.017)*dash*.76);
	float seam=abs(fract(UV.x/4.+.5)-.5)*4.;
	cloth=mix(cloth,border,.19*strip(seam,.045));
	cloth=mix(cloth,stitch,.32*strip(seam-.056,.013)*dash);
	float eye=length(vec2(hem-.15,fract((UV.x+UV.y)*.5)*2.-1.));
	cloth=mix(cloth,stitch,strip(eye-.071,.025));
	// Crossed webbing, contrast hazard strips and reinforced corners.
	float sx=abs(edge.x-4.12);
	float sz=abs(edge.y-4.12);
	float strap=min(sx,sz);
	cloth=mix(cloth,border,strip(strap,.405));
	cloth=mix(cloth,stitch,strip(strap-.349,.017)*.68*dash);
	float diagonal=fract((UV.x-UV.y)*.75);
	float tape=strip(diagonal-.43,.245);
	cloth=mix(cloth,safety,strip(strap,.252)*tape*.9);
	float clasp=max(sx,sz);
	cloth=mix(cloth,border,strip(clasp,.48));
	cloth=mix(cloth,stitch,strip(clasp-.412,.034));
	// Paint printing directly on the stretched canvas, with worn-through ink.
	vec2 label=UV/vec2(13.6,11.33)+.5;
	float print_mask=texture(ink,label).a;
	print_mask*=1.-strip(UV.x-2.68,.043);
	print_mask*=1.-strip(UV.y+.22,.034);
	cloth=mix(cloth,vec3(.92,.899,.737),print_mask*smoothstep(.09,.36,field)*.92);
	vec3 surface=cloth*gather*(.82+.21*field+.08*twill);
	ALBEDO=surface;
	EMISSION=surface*.13;
	ROUGHNESS=.91;
	SPECULAR=.21;
	ALPHA=1.;
}
