shader_type spatial;
render_mode cull_disabled;
uniform float breeze;
uniform bool stone;
uniform bool luminous;
varying float shine;

void vertex() {
	vec3 q = MODEL_MATRIX[3].xyz;
	float t = dot(q.xz,vec2(.17,.36))+breeze;
	float sway = .09*sin(t*1.49)+.055*sin(2.4*t+VERTEX.z);
	shine = .7+.28*sin(t*1.4);
	if (!stone) {
		VERTEX.xz += vec2(1.,.42)*sway*VERTEX.y*VERTEX.y;
	}
}
void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .77;
	if (luminous) {
		EMISSION = COLOR.rgb * shine * smoothstep(.37,.63,COLOR.b)*1.62;
	} else if (stone) {
		EMISSION = COLOR.rgb * shine * smoothstep(.25,.61,COLOR.r);
	}
}
