shader_type canvas_item;
render_mode unshaded;
uniform float phase = 0.0;
void fragment(){
	vec2 q = UV*2.0-1.0;
	float r = length(q);
	float angle = atan(q.y,q.x+.0001);
	float d = r-.27-phase*1.42+.025*sin(angle*8.+phase*9.);
	float edge = smoothstep(.31,1.29,r)*(1.-smoothstep(.0,.96,phase));
	float ripple = exp(-d*d*99.)*smoothstep(.0,.12,phase)*(1.-phase);
	float grain = .76+.13*cos(angle*39.)+.11*cos(angle*117.);
	vec3 hue = mix(vec3(.023,.074,.109),vec3(.36,.85,1.),ripple);
	COLOR = vec4(hue,.48*edge+.48*ripple*grain);
}
