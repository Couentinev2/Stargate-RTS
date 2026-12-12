shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

// Cartography of the atom, suspended over the Heliopolis projector.
// Coordinates are bound to the orb so the rain and camera can move freely.
varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX.y += 0.032 * sin(TIME * 1.45);
}

void fragment() {
	vec3 p = normalize(local);
	float longitude = atan(p.z, p.x) + TIME * 0.16;
	float latitude = asin(clamp(p.y, -1.0, 1.0));
	float grid = min(abs(sin(6.0 * longitude)) * max(0.08, cos(latitude)), abs(sin(8.0 * latitude)));
	float lines = 1.0 - smoothstep(0.0, 0.085 + fwidth(grid), grid);
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 2.0);
	float sweep = pow(max(0.0, cos(latitude * 4.0 + TIME * 1.72)), 14.0);
	float shimmer = 0.02 * sin((latitude - TIME * 0.1) * 56.0);
	ALBEDO = vec3(0.16, 0.69, 1.0) * (0.08 + shimmer + lines * 0.44 + rim + sweep * 0.29);
	ALPHA = 0.9;
}
