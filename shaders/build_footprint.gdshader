shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec4 tone : source_color = vec4(0.30, 0.94, 0.79, 1.0);
uniform vec2 cells = vec2(3.0);

void fragment() {
	vec2 tile = UV * cells;
	vec2 a = min(tile, cells - tile);
	float edge_dist = min(a.x, a.y);
	float corner_dist = max(a.x, a.y);
	vec2 grid_offset = abs(fract(tile + 0.5) - 0.5);
	float grid = 1.0 - smoothstep(0.012, 0.045, min(grid_offset.x, grid_offset.y));
	float border = 1.0 - smoothstep(0.024, 0.064, edge_dist);
	float bracket = (1.0 - smoothstep(0.073, 0.112, edge_dist))
		* (1.0 - smoothstep(0.30, 0.46, corner_dist));
	float sweep = 1.0 - smoothstep(0.0, 0.10, abs(UV.y - fract(TIME * 0.34)));
	ALBEDO = tone.rgb * (1.03 + bracket * 0.45);
	ALPHA = max(bracket * 0.94, border * 0.68 + grid * 0.19 + 0.07 + sweep * 0.08);
}
