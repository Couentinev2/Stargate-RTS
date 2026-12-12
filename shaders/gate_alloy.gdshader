shader_type spatial;
// UV.x follows the circumference. UV.y is radius in metres, independent of the bevel.
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool wheel = false;

float hash(float x) { return fract(sin(x*67.756+85.33)*476.324); }
float segment(vec2 q, vec2 a, vec2 b) {
	vec2 v = b-a;
	return length(q-a-v*clamp(dot(q-a,v)/max(dot(v,v),.001),0.,1.));
}
void fragment() {
	float radial = UV.y;
	float rough = texture(wear, vec2(UV.x*9.,radial*.78)).r;
	float grain = texture(wear, vec2(UV.x*31.,radial)).r;
	float index = floor(UV.x*39.);
	vec2 q = vec2(fract(UV.x*39.)-.5,(radial-3.706)*1.72);
	float aa = clamp(fwidth(q.x)*.7,.005,.11);
	float seam = smoothstep(.472-aa,.487+aa,abs(q.x));
	vec3 nickel = vec3(.23,.29,.36)*(.72+grain*.37+rough*.36);
	vec3 color = nickel;
	float symbol = 0.;
	if(wheel) {
		float track = smoothstep(.25,.27,abs(q.y));
		color *= mix(.32+hash(index)*.13,1.38,track);
		color *= 1.-.86*seam;
		// Every sector has a small constellation cast into it. The glyphs remain
		// fixed to the spinning metal, including while the top latch moves.
		vec2 a = vec2(-.29,hash(index+9.)*.26-.13);
		vec2 b = vec2(-.071*hash(index+2.)-.03,hash(index)>.5 ? .163 : -.166);
		vec2 c = vec2(.135, hash(index+13.)*.26-.13);
		vec2 d = vec2(.257, hash(index+30.)*.34-.17);
		float edges = min(segment(q,a,b),min(segment(q,b,c),segment(q,c,d)));
		float stars = min(min(length(q-a),length(q-b)),min(length(q-c),length(q-d)));
		float glyph = min(edges-.018,stars-.046);
		symbol = 1.-smoothstep(-aa,aa,glyph);
		color = mix(color,vec3(.63,.69,.73),symbol);
	} else {
		float ribs = fract(UV.x*156.);
		float slot = smoothstep(.48,.54,ribs)*(1.-smoothstep(.88,.99,ribs));
		color *= mix(.91,.34,slot*step(4.025,radial)*step(radial,4.239));
		color *= 1.-.63*seam;
		color *= 1.-.77*step(.105,abs(radial-4.13));
		color += vec3(.28,.30,.35)*(1.-smoothstep(.004,.015,abs(radial-4.269)));
	}
	ALBEDO = color;
	ROUGHNESS = clamp(.22+.46*rough,.25,.82);
	METALLIC = .49;
	EMISSION = vec3(.11,.162,.22)*symbol;
}
