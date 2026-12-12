shader_type spatial;
// Single-surface silhouettes. The two UV channels carry a joint ID and a phase
// offset. Phase, effort and time come from the active world, including pause.
instance uniform vec3 motion = vec3(0.0);
uniform sampler2D grain : filter_linear_mipmap_anisotropic;
uniform sampler2D mottling : filter_linear_mipmap_anisotropic;
uniform bool shuttle;
varying vec2 coat;

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

void vertex() {
	coat = vec2(VERTEX.z + VERTEX.x * 0.64, VERTEX.y - VERTEX.x * 0.41);
	float t = motion.x;
	float effort = motion.y;
	float time = motion.z;
	if (UV.x > 0.5 && UV.x < 1.5) {
		// A delayed downstroke at the primaries, with slightly cupped tips on the glide.
		float span = abs(VERTEX.x);
		float sweep = t - span * 1.35 + VERTEX.z * 0.4;
		float a = 0.08 + 0.08 * span + effort * sin(sweep);
		mat2 r = turn(sign(VERTEX.x) * a);
		VERTEX.xy = r * VERTEX.xy;
		NORMAL.xy = r * NORMAL.xy;
		VERTEX.z -= 0.13 * span * effort * max(0.0, -cos(sweep));
	} else if (UV.x > 1.5 && UV.x < 2.5) {
		float s = max(0.0, -VERTEX.z - 0.22);
		VERTEX.x += 0.067 * s * sin(time * 2.4 - 3.0 * s + UV.y);
		VERTEX.y += 0.16 * s * cos(t - 3.8 * s);
	} else if (UV.x > 2.5 && UV.x < 3.5) {
		// Four-beat walking gait. Keep the feet level through the stance phase.
		float stride = t + UV.y;
		float weight = (1.0 - smoothstep(0.08, 1.21, VERTEX.y)) * effort;
		VERTEX.z += weight * 0.40 * (cos(stride) - 0.08 * sin(2.0 * stride));
		VERTEX.y += weight * 0.22 * max(0.0, -sin(stride));
	} else if (UV.x > 3.5) {
		vec2 pivot = vec2(1.43, 0.63);
		float nod = 0.05 * sin(t * 2.0) + (1.0 - effort) * (0.18 + 0.20 * sin(time * 1.6));
		mat2 r = turn(nod);
		VERTEX.yz = pivot + r * (VERTEX.yz - pivot);
		NORMAL.yz = r * NORMAL.yz;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = shuttle ? 0.38 : 0.83;
	METALLIC = shuttle ? 0.45 : 0.0;
	// The texture coordinates stay tied to the rest pose, even as the
	// feathers fold. Fine weave and mottling disappear at command zoom.
	float near_camera = 1.0 - smoothstep(11.0, 32.0, length(VERTEX));
	if (near_camera > 0.0) {
		float fibres = texture(grain, coat * 1.77).g - (shuttle ? 0.33 : 0.534);
		float dapple = texture(mottling, coat * vec2(1.5, 0.52)).g - 0.178;
		float pigment = clamp(fibres * 1.42 + dapple * 2.75, -0.35, 0.38);
		ALBEDO *= 1.0 + near_camera * pigment;
		ROUGHNESS -= 0.2 * near_camera * pigment;
	}
	EMISSION = COLOR.rgb * COLOR.a * (1.7 + 0.38 * sin(motion.z * 3.0));
}
