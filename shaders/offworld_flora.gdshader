shader_type spatial;
render_mode cull_disabled;
varying float sway;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	sway = TIME * 1.5 + dot(base.xz,vec2(.206,.37));
	// Pigment is linear. UV.y is the fraction of the blade free to bend.
	float bend = UV.y * (.062 * sin(sway + VERTEX.z) + .028 * sin(sway * 2. + VERTEX.x));
	VERTEX.x += bend;
	VERTEX.y += .46 * bend;
}
void fragment(){
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float veins = abs(sin(28. * UV.y - 6. * abs(UV.x)));
	float stem = 1.0 - smoothstep(.0,.08,abs(UV.x));
	ALBEDO = COLOR.rgb * (.66 + .45 * UV.y + .11 * veins + .32 * stem);
	ROUGHNESS = .70;
	SPECULAR = .18;
}
