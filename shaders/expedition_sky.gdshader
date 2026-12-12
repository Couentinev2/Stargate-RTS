shader_type sky;
render_mode disable_fog;

uniform vec4 zenith : source_color = vec4(0.23, 0.38, 0.55, 1.0);
uniform vec4 horizon : source_color = vec4(0.66, 0.70, 0.75, 1.0);
uniform vec4 ground_horizon : source_color = vec4(0.45, 0.50, 0.55, 1.0);
uniform vec4 ground : source_color = vec4(0.20, 0.25, 0.30, 1.0);
uniform vec4 cloud_shade : source_color = vec4(0.37, 0.44, 0.52, 1.0);
uniform vec4 cloud_light : source_color = vec4(0.83, 0.88, 0.94, 1.0);
uniform sampler2D weather_noise : filter_linear_mipmap, repeat_enable;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.5;
uniform float cloud_opacity : hint_range(0.0, 1.0) = 0.8;
uniform float cloud_stretch = 1.0;
uniform vec2 wind_origin = vec2(0.0);
uniform int world = 0;
uniform int celestial_kind = 0;
uniform vec3 celestial_direction = vec3(0.0, 0.25, -1.0);
uniform float celestial_size = 0.05;
uniform vec4 celestial_color : source_color = vec4(1.0, 0.88, 0.70, 1.0);

vec3 atmosphere(vec3 eye) {
	float air = pow(smoothstep(-0.025, 0.62, eye.y), 0.67);
	vec3 color = mix(horizon.rgb, zenith.rgb, air);
	vec3 lower = mix(ground_horizon.rgb, ground.rgb, smoothstep(0.015, 0.65, -eye.y));
	return mix(color, lower, smoothstep(0.0, 0.10, -eye.y));
}

vec3 celestial_body(vec3 eye, vec3 color, vec3 axis, float radius, vec3 disk, int kind) {
	vec3 center = normalize(axis);
	float alignment = dot(eye, center);
	if (kind == 1) {
		// Separate the broad scattering lobe from the narrower, brighter disc.
		float glow = pow(max(alignment, 0.0), 24.0) * 0.26 + pow(max(alignment, 0.0), 460.0) * 0.68;
		float disc = smoothstep(cos(radius + 0.005), cos(radius - 0.001), alignment);
		return color + disk * (glow + disc * 5.0);
	}
	if (kind != 2 || alignment < cos(radius * 1.04)) {
		return color;
	}
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), center));
	vec3 up = cross(center, right);
	vec2 surface = vec2(dot(eye, right), dot(eye, up)) / radius;
	float distance_to_center = length(surface);
	if (distance_to_center > 1.0) {
		return color;
	}
	// maria and smaller impact marks use two samples of the shared noise.
	vec2 face = surface * 0.2 + vec2(0.71, 0.18) + center.xy;
	float maria = smoothstep(0.33, 0.68, textureLod(weather_noise, face, 0.0).r);
	float impacts = textureLod(weather_noise, face * 4.6, 0.0).r;
	vec3 normal = vec3(surface, sqrt(max(1.0 - dot(surface, surface), 0.0)));
	float sunlight = smoothstep(-0.13, 0.73, dot(normal, normalize(vec3(-0.58, 0.57, 0.59))));
	float rim = smoothstep(0.12, 0.73, normal.z);
	float albedo = mix(1.20, 0.64, maria) * mix(0.84, 1.18, impacts);
	vec3 lit = disk * albedo * (0.11 + 0.89 * sunlight);
	float edge = 1.0 - smoothstep(0.966, 1.0, distance_to_center);
	return mix(color, lit, (.66 + .17 * rim) * edge * sunlight);
}

vec4 clouds(vec3 eye) {
	if (eye.y < 0.012) {
		return vec4(0.0);
	}
	vec2 projected = eye.xz / (eye.y + 0.18);
	vec2 flow = vec2(projected.x * 0.93 + projected.y * 0.29, projected.y * 0.93 - projected.x * 0.29);
	vec2 p = flow * vec2(0.17 / cloud_stretch, 0.185) + wind_origin + vec2(.0019, .00036) * TIME;
	float mass = textureLod(weather_noise, p, 0.0).r;
	float detail = textureLod(weather_noise, p * 2.65 + vec2(0.13, 0.49), 0.0).r;
	float density = mass * 0.77 + detail * 0.23;
	float edge = 0.18 + (1.0 - cloud_cover) * 0.46;
	float cloud = smoothstep(edge - 0.046, edge + 0.105, density);
	float layer = textureLod(weather_noise, p * vec2(0.45, 4.4) + vec2(0.72, 0.13), 0.0).r;
	float cirrus = smoothstep(0.55, 0.79, layer) * (1.0 - cloud) * 0.4;
	float toward_light = textureLod(weather_noise, p + vec2(-0.04, 0.025), 0.0).r;
	float silver = clamp(0.48 + (mass - toward_light) * 2.3 + (1.0 - cloud) * 0.18, 0.0, 1.0);
	vec3 color = mix(cloud_shade.rgb, cloud_light.rgb, silver);
	float distance_fade = smoothstep(0.018, 0.14, eye.y);
	return vec4(color, (cloud + cirrus) * distance_fade * cloud_opacity);
}

void sky() {
	vec3 sky_color = atmosphere(EYEDIR);
	if (!AT_CUBEMAP_PASS) {
		sky_color = celestial_body(EYEDIR, sky_color, celestial_direction, celestial_size, celestial_color.rgb, celestial_kind);
		if (world == 1) {
			// A procession of three moons above the shoulders of the pyramid.
			sky_color = celestial_body(EYEDIR, sky_color, vec3(-.51,.23,-1.),.105,vec3(1.35,1.04,.82),2);
			sky_color = celestial_body(EYEDIR, sky_color, vec3(-.27,.30,-1.),.049,vec3(.91,1.08,1.21),2);
			sky_color = celestial_body(EYEDIR, sky_color, vec3(.65,.195,-1.),.057,vec3(1.14,.91,.73),2);
		} else if (world == 5 || world == 6) {
			// Curtain seen over the fjord and a fainter veil over the Nox forest.
			float a = atan(EYEDIR.x, EYEDIR.z + .0001);
			float ribbon = .145 + .036*sin(4.0*a + .079*TIME) + .023*sin(9.0*a + .14*TIME);
			float base = EYEDIR.y - ribbon;
			float folds = textureLod(weather_noise,vec2(a*.41, .054*TIME + EYEDIR.y*.38),0.).r;
			float intensity = smoothstep(-.018,.008,base) * exp(-abs(base)*13.0) * folds;
			vec3 glow = mix(vec3(.055,.88,.53),vec3(.14,.27,.82),smoothstep(0.,.14,base));
			sky_color += glow * intensity * (world == 5 ? .67 : .32);
			if (world == 5) {
				sky_color = celestial_body(EYEDIR, sky_color, vec3(.66,.197,-1.),.078,vec3(1.2,1.36,1.46),2);
			}
		} else if (world == 7) {
			sky_color = celestial_body(EYEDIR, sky_color, vec3(-.32,.27,-1.),.134,vec3(1.18,1.34,1.43),2);
		} else if (world == 8 || world == 3) {
			sky_color = celestial_body(EYEDIR, sky_color, vec3(.94,.20,-1.),.047,vec3(1.8,.64,.24),1);
		}
		vec4 cloud = clouds(EYEDIR);
		sky_color = mix(sky_color, cloud.rgb, cloud.a);
	}
	COLOR = sky_color;
}
