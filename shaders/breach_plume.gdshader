shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float burn = 1.;
varying float phase;

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), k = fract(p);
	k = k*k*(3.-2.*k);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),k.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),k.x),k.y);
}
void vertex() {
	phase = hash(floor(MODEL_MATRIX[3].xz*4.))*39.;
	// Rotate around world up so the plume stays planted on the roof.
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
	mat4 face = mat4(vec4(right*length(MODEL_MATRIX[0].xyz),0.),
		vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),
		vec4(cross(right,vec3(0.,1.,0.)),0.),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}
void fragment() {
	float y = 1.-UV.y, x = UV.x-.5-.13*y;
	float t = TIME*.77+phase;
	vec2 uv = vec2(x*5.+phase,y*5.-t);
	float n = .6*noise(uv)+.27*noise(uv*2.15)+.13*noise(uv*5.1);
	x += (n-.5)*(.2+y*.27);
	float d = abs(x)/(.16+.26*y);
	float smoke = smoothstep(.14,.65,1.26*n-.63*d+.05)*(1.-smoothstep(.24,.98,y))*smoothstep(0.,.11,y);
	float heat = noise(vec2(x*12.+phase,y*6.-2.45*t))*.76+.38*n;
	float f = clamp((heat*.79+.3-d*.61-y*1.96)*burn,0.,1.);
	float a = smoothstep(.08,.39,f);
	vec3 coal = mix(vec3(.019,.016,.018),vec3(.145,.132,.127),y+.44*n);
	vec3 flame = mix(vec3(1.64,.136,.007),vec3(4.,2.55,.34),smoothstep(.33,.93,f));
	vec2 trails = vec2(uv.x*4.+n, uv.y*3.-t*1.5);
	float speck = 1.-smoothstep(.04,.21,length((fract(trails)-.5)*vec2(1.,.42)));
	speck *= step(.92,hash(floor(trails)))*smoothstep(.15,.23,y)*(1.-smoothstep(.43,.89,y));
	ALBEDO = mix(mix(coal,flame,a),vec3(3.1,.87,.17),speck);
	ALPHA = max(max(.86*smoke,a),speck)*smoothstep(0.,.08+.06*n,y)*smoothstep(.0,.07,min(UV.x,1.-UV.x));
}
