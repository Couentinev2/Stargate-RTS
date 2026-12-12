shader_type spatial;
render_mode unshaded, depth_draw_never;

instance uniform vec4 footprint;
uniform float severity;
varying vec3 local;

void vertex() {
	local = ((MODEL_MATRIX * vec4(VERTEX,1.)).xyz-footprint.xyz)/footprint.w;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx*vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), k = fract(p);
	k = k*k*(3.-2.*k);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),k.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),k.x),k.y);
}
void fragment() {
	vec2 q = local.xz + vec2(.44,-.29)*local.y;
	float dirt = .52*noise(q*7.)+.32*noise(q*17.)+.16*noise(q*43.);
	float a = distance(local.xz, vec2(.28,.18));
	float b = distance(local.xz, vec2(-.36,-.31))+.23;
	float mask = smoothstep(.0,.25,severity*1.17-min(a,b)+dirt*.8-.39);
	float crack = smoothstep(.458,.5,abs(fract(q.x*3.+q.y*1.8+dirt*2.)-.5));
	vec3 ash = mix(vec3(.004,.003,.005), vec3(.094,.072,.063),dirt*dirt);
	float ember = crack*smoothstep(.48,.71,dirt)*smoothstep(.52,.79,severity);
	ALBEDO = ash + vec3(1.24,.114,.009)*ember*(.85+.15*sin(TIME*8.+q.y*41.));
	ALPHA = mask*(.9-.24*dirt);
}
