shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Full-screen fog of war: reconstructs world position from depth and darkens unexplored / unseen ground.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform vec3 zone_origin = vec3(0.0);
uniform float zone_size = 300.0;
uniform float enabled = 1.0;
uniform bool silo = false;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	vec2 uv = (world.xz - zone_origin.xz) / zone_size + 0.5;
	vec2 f = vec2(0.0);
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		// 5-tap blur for soft fog edges
		vec2 px = vec2(0.6 / 75.0);
		f = texture(fog_tex, uv).rg * 0.4 + texture(fog_tex, uv + vec2(px.x, 0.0)).rg * 0.15 + texture(fog_tex, uv - vec2(px.x, 0.0)).rg * 0.15
			+ texture(fog_tex, uv + vec2(0.0, px.y)).rg * 0.15 + texture(fog_tex, uv - vec2(0.0, px.y)).rg * 0.15;
	}
	float dark = mix(0.97, 0.5, smoothstep(0.0, 1.0, f.g));
	dark = mix(dark, 0.0, smoothstep(0.0, 1.0, f.r));
	// The permanently installed gantry and the gate stand in work light.
	// No change to the intel texture, exploration, minimap or entity visibility.
	if (silo) {
		vec2 p = world.xz - zone_origin.xz;
		float wall = max(abs(p.x)-14.5, abs(p.y+22.)-1.3);
		float gate = length(vec2(p.x,(p.y+16.)*1.27))-6.9;
		float cone = 1.-smoothstep(.0,5.5,min(wall,gate));
		float pool = smoothstep(0.,13.,max(abs(p.x)-10.,abs(p.y+14.)-3.));
		cone = max(cone,.91*(1.-pool));
		dark = mix(dark,min(.09,dark),cone);
	}
	// past the map edge: scenery, lightly hazed instead of black
	vec2 out_d = max(-uv, uv - 1.0);
	float outside = max(out_d.x, out_d.y);
	if (outside > 0.0) {
		dark = 0.18 + 0.32 * smoothstep(0.0, 0.6, outside);
	}
	if (depth < 0.0000001) { dark = 0.0; }
	ALBEDO = vec3(0.012, 0.014, 0.022);
	ALPHA = dark * enabled;
}
