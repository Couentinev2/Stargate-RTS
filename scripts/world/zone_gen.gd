class_name ZoneGen
extends RefCounted
## Terrain and zone generation for each surface in the galaxy.
const Offworld := preload("res://scripts/world/offworld.gd")

const BIOMES: Dictionary = {
	"desert": {"layers": ["sand_dunes", "sand_flat", "sandstone", "dirt_path"],
		"tints": [Color(1.0, 0.84, 0.58), Color(0.98, 0.82, 0.6), Color(1.0, 0.88, 0.76), Color(1.25, 1.0, 0.72)], "uv": [0.085, 0.11, 0.07, 0.13]},
	"forest": {"layers": ["grass", "forest_floor", "rock_grey", "dirt_path"],
		"tints": [Color(0.7, 0.8, 0.56), Color(0.78, 0.72, 0.6), Color(0.88, 0.88, 0.86), Color(0.82, 0.72, 0.6)], "uv": [0.11, 0.1, 0.07, 0.12]},
	"volcanic": {"layers": ["ash_ground", "volcanic_rock", "rock_wet_dark", "dirt_path"],
		"tints": [Color(0.95, 1.0, 1.1), Color(1.5, 1.45, 1.5), Color(2.2, 1.8, 1.7), Color(0.8, 0.82, 0.9)], "uv": [0.1, 0.07, 0.08, 0.12]},
	"storm": {"layers": ["rock_grey", "rock_wet_dark", "snow", "grass"],
		"tints": [Color(0.6, 0.68, 0.74), Color(1.9, 2.1, 2.3), Color(0.38, 0.44, 0.5), Color(0.5, 0.72, 0.6)], "uv": [0.07, 0.08, 0.1, 0.11]},
	"nevada": {"layers": ["sand_flat", "dirt_path", "sandstone", "concrete_floor"],
		"tints": [Color(1.02, 0.9, 0.74), Color(1.05, 0.9, 0.72), Color(1.0, 0.82, 0.66), Color(0.9, 0.9, 0.9)], "uv": [0.1, 0.12, 0.07, 0.09]},
	"bunker": {"layers": ["concrete_floor", "concrete_wall", "rock_cave", "metal_plates"],
		"tints": [Color(0.78, 0.8, 0.84), Color(0.7, 0.72, 0.74), Color(0.8, 0.75, 0.7), Color(0.6, 0.62, 0.66)], "uv": [0.16, 0.14, 0.1, 0.25]},
}

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite
static var _n3: FastNoiseLite
static var _weather_noise: Texture2D
## World size / design size: layouts and noise are authored at the v1 map size and scaled up.
static var _k: float = 1.0

static func _v(x: float, zz: float) -> Vector3:
	return Vector3(x * _k, 0, zz * _k)

static func generate(z: PlanetZone) -> void:
	var seed_v: int = absi(hash(z.id)) % 100000
	_n1 = FastNoiseLite.new(); _n1.seed = seed_v; _n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _n1.frequency = 1.0
	_n2 = FastNoiseLite.new(); _n2.seed = seed_v + 7; _n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _n2.frequency = 1.0
	_n3 = FastNoiseLite.new(); _n3.seed = seed_v + 19; _n3.noise_type = FastNoiseLite.TYPE_CELLULAR; _n3.frequency = 1.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_v
	var ctx: Dictionary = {"roads": [], "rng": rng}
	_k = z.size / float(z.def.get("design_size", z.size))
	var lay: String = str(z.def.get("layout", ""))
	if NewWorlds.has_layout(lay):
		NewWorlds.layout(z, ctx, lay)
	else:
		_layout_biome(z, ctx)
	_scale_layout(z, ctx)
	if GalaxyCampaign.enabled():
		_campaign_routes(z, ctx)
	_compute_heights(z, ctx)
	var geography := preload("res://scripts/world/planet_relief.gd").new()
	var living := bool(GameState.flags.get("living_galaxy_v1",false)) and Offworld.LANDS.has(z.id)
	if living:
		geography.shape(z, ctx)
	_compute_solids(z)
	if living:
		geography.populate()
	_build_mesh(z, ctx)
	z.gate_pos = z.snap(z.gate_pos)
	if not GameState.is_sub(z.id):
		_place_gate(z)
	if NewWorlds.has_layout(lay):
		NewWorlds.populate(z, ctx, lay)
	else:
		_populate_biome(z, ctx)
	if living:
		z.reserve_roads(ctx.get("render_roads",ctx.roads))
	if living or z.id in ["edora","kheb","langara"] or (GalaxyCampaign.enabled() and z.id=="abydos"):
		if z.poi.has("fob") and not GameState.is_sanctuary(z.id):
			z.poi.fob = _expedition_base_site(z,z.poi.fob)
	if GalaxyCampaign.enabled() and z.id in ["abydos", "chulak"]:
		Decor.expedition_routes(z)
	geography.finish()
	preload("res://scripts/world/field_flora.gd").margins(z, ctx)
	preload("res://scripts/world/planet_life.gd").populate(z,ctx)
	z.env_preset = make_env(z.biome, z.id)

static func _layout_biome(z: PlanetZone, ctx: Dictionary) -> void:
	match z.biome:
		"desert": _layout_desert(z, ctx)
		"forest": _layout_forest(z, ctx)
		"volcanic": _layout_volcanic(z, ctx)
		"storm": _layout_storm(z, ctx)
		"bunker": _layout_bunker(z, ctx)
		"nevada": _layout_nevada(z, ctx)

static func _populate_biome(z: PlanetZone, ctx: Dictionary) -> void:
	match z.biome:
		"desert": _populate_desert(z, ctx)
		"forest": _populate_forest(z, ctx)
		"volcanic": _populate_volcanic(z, ctx)
		"storm": _populate_storm(z, ctx)
		"bunker": _populate_bunker(z, ctx)
		"nevada": _populate_nevada(z, ctx)

# ------------------------------------------------------------------ layouts (flats, roads, POIs)

static func _flat(z: PlanetZone, x: float, zz: float, r: float, h: float, fall: float = 14.0) -> void:
	z.flats.append([x, zz, r, h, fall])

static func _layout_desert(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -86)
	z.poi = {"pyramid": Vector3(0, 0, -128), "nagada": Vector3(92, 0, 44), "cartouche": Vector3(-104, 0, 62),
		"fob": Vector3(-26, 0, -62), "naq1": Vector3(-58, 0, -34), "naq2": Vector3(64, 0, -58), "naq3": Vector3(-112, 0, -24), "naq4": Vector3(18, 0, 92),
		"enemy_fob": Vector3(40, 0, -70), "spire": Vector3(-96, 0, -98), "naq5": Vector3(-78, 0, -112)}
	_flat(z, -88, -104, 26, 1.0, 14)
	_flat(z, 0, -100, 46, 1.0, 22)
	_flat(z, 92, 44, 34, 0.6, 16)
	_flat(z, -104, 62, 16, 2.5, 12)
	_flat(z, -58, -34, 12, 0.5, 12)
	_flat(z, 64, -58, 12, 0.8, 12)
	_flat(z, -112, -24, 12, 1.5, 12)
	_flat(z, 18, 92, 12, 0.4, 12)
	ctx["roads"] = [[Vector3(0, 0, -80), Vector3(20, 0, -20), 3.5], [Vector3(20, 0, -20), Vector3(70, 0, 30), 3.5], [Vector3(20, 0, -20), Vector3(-60, 0, 40), 2.5], [Vector3(-60, 0, 40), Vector3(-96, 0, 58), 2.5],
		[Vector3(-20, 0, -80), Vector3(-84, 0, -96), 2.5]]

static func _layout_forest(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -58)
	z.water_level = -1.2
	z.poi = {"palace": Vector3(0, 0, -108), "lake": Vector3(88, 0, 62), "village": Vector3(-92, 0, 36),
		"base1": Vector3(-46, 0, -86), "base2": Vector3(48, 0, -86), "base3": Vector3(-62, 0, -44), "base4": Vector3(62, 0, -40),
		"naq1": Vector3(-96, 0, -104), "naq2": Vector3(100, 0, -100), "fob": Vector3(0, 0, 40), "rally": Vector3(0, 0, -30),
		"spire": Vector3(-46, 0, 104), "naq3": Vector3(-70, 0, 116)}
	_flat(z, -54, 108, 24, 1.5, 14)
	_flat(z, 0, -84, 62, 1.0, 26)
	_flat(z, -62, -44, 22, 1.0, 14)
	_flat(z, 62, -40, 22, 1.0, 14)
	_flat(z, -92, 36, 24, 2.0, 14)
	_flat(z, -96, -104, 12, 1.5, 10)
	_flat(z, 100, -100, 12, 1.5, 10)
	_flat(z, 0, 40, 24, 1.2, 16)
	ctx["roads"] = [[Vector3(0, 0, -54), Vector3(0, 0, 30), 3.5], [Vector3(0, 0, -10), Vector3(-84, 0, 32), 2.5], [Vector3(0, 0, 30), Vector3(60, 0, 100), 2.5], [Vector3(0, 0, -60), Vector3(0, 0, -96), 4.0],
		[Vector3(0, 0, 30), Vector3(-44, 0, 96), 2.5]]

static func _layout_volcanic(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -62)
	z.water_level = -1.6
	z.poi = {"outpost": Vector3(52, 0, 26), "naq1": Vector3(74, 0, 48), "naq2": Vector3(-64, 0, 46), "naq3": Vector3(4, 0, 78),
		"fob": Vector3(-24, 0, -40), "city": Vector3(-70, 0, -40), "spire": Vector3(76, 0, -70), "naq4": Vector3(90, 0, -48)}
	_flat(z, 82, -60, 22, 1.4, 12)
	_flat(z, 0, -56, 30, 1.2, 16)
	_flat(z, 52, 26, 30, 1.5, 14)
	_flat(z, 74, 48, 12, 1.5, 10)
	_flat(z, -64, 46, 16, 1.2, 12)
	_flat(z, 4, 78, 14, 1.0, 12)
	_flat(z, -70, -40, 20, 2.0, 12)
	ctx["roads"] = [[Vector3(0, 0, -54), Vector3(10, 0, 0), 3.0], [Vector3(10, 0, 0), Vector3(46, 0, 22), 3.0], [Vector3(10, 0, 0), Vector3(-56, 0, 40), 2.5],
		[Vector3(0, 0, -54), Vector3(70, 0, -66), 2.5]]

static func _layout_storm(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -36)
	z.water_level = -1.0
	z.poi = {"ruins": Vector3(-58, 0, 44), "naq1": Vector3(56, 0, 20), "naq2": Vector3(30, 0, 72), "naq3": Vector3(-30, 0, 84),
		"fob": Vector3(22, 0, -18), "enemy_fob": Vector3(-30, 0, -16), "spire": Vector3(-82, 0, -56), "naq4": Vector3(-96, 0, -30)}
	_flat(z, -88, -44, 22, 3.0, 12)
	_flat(z, 0, -26, 30, 3.0, 14)
	_flat(z, -58, 44, 22, 5.0, 14)
	_flat(z, 56, 20, 14, 2.5, 10)
	_flat(z, 30, 72, 14, 2.0, 10)
	_flat(z, -30, 84, 14, 2.5, 10)
	ctx["roads"] = [[Vector3(0, 0, -30), Vector3(-10, 0, 20), 3.0], [Vector3(-10, 0, 20), Vector3(-50, 0, 40), 2.5],
		[Vector3(-4, 0, -30), Vector3(-76, 0, -52), 2.5]]

## Area 51: a dry lakebed with a long runway, the transport pad (where units from the SGC land) and hangars; mountains close the north and east.
static func _layout_nevada(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(-56, 0, 18)    # no Stargate here: the transport pad stands in for it
	z.gate_dir = Vector3(0, 0, 1)
	z.poi = {"pad": Vector3(-56, 0, 18), "runway": Vector3(0, 0, 92), "tower": Vector3(-14, 0, 52), "hangars": Vector3(78, 0, 4),
		"complex": Vector3(-70, 0, -42), "yard": Vector3(30, 0, -50), "rocks": Vector3(-130, 0, -120), "cache": Vector3(110, 0, 130)}
	_flat(z, 0, 10, 130, 0.6, 30)
	ctx["roads"] = [[Vector3(-150, 0, 92), Vector3(150, 0, 92), 9.0], [Vector3(-56, 0, 18), Vector3(-30, 0, 92), 3.5],
		[Vector3(-56, 0, 18), Vector3(78, 0, 4), 3.5], [Vector3(-56, 0, 18), Vector3(-70, 0, -30), 3.0], [Vector3(30, 0, -38), Vector3(30, 0, 4), 3.0]]

static func _layout_bunker(z: PlanetZone, _ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -16)
	z.poi = {"command": Vector3(17, 0, -17), "rally": Vector3(0, 0, 6)}

## Spread the design layout over the bigger map: POIs, gate, roads and flats move out; flats grow a little.
static func _scale_layout(z: PlanetZone, ctx: Dictionary) -> void:
	if is_equal_approx(_k, 1.0):
		return
	z.gate_pos = z.gate_pos * _k
	for key: String in z.poi:
		z.poi[key] = (z.poi[key] as Vector3) * _k
	for f: Array in z.flats:
		f[0] = float(f[0]) * _k
		f[1] = float(f[1]) * _k
		f[2] = float(f[2]) * sqrt(_k)
		f[4] = float(f[4]) * _k
	for r: Array in ctx["roads"]:
		r[0] = (r[0] as Vector3) * _k
		r[1] = (r[1] as Vector3) * _k

## The painted routes leave the resource scatter and its deterministic seed untouched.
static func _campaign_routes(z: PlanetZone, ctx: Dictionary) -> void:
	var gate: Vector3 = z.gate_pos
	var roads: Array = []
	match z.id:
		"abydos":
			var fork: Vector3 = gate + Vector3(0, 0, 25)
			z.poi["fob"] = gate + Vector3(-27, 0, 22)
			z.poi["cartouche_trail"] = gate + Vector3(-24, 0, 41)
			z.poi["nagada_trail"] = gate + Vector3(26, 0, 40)
			_route(roads, [z.poi["pyramid"], gate, fork], 4.0)
			_route(roads, [fork, z.poi["cartouche_trail"], Vector3(-88, 0, -30), z.poi["cartouche"]], 2.8)
			_route(roads, [fork, z.poi["nagada_trail"], Vector3(76, 0, -57), z.poi["nagada"]], 4.0)
			_route(roads, [fork, z.poi["fob"]], 1.8)
		"chulak":
			var village: Vector3 = z.poi["village"]
			var palace: Vector3 = z.poi["palace"]
			var fork: Vector3 = gate + Vector3(0, 0, 24)
			z.poi["village_trail"] = gate + Vector3(-26, 0, 32)
			z.poi["palace_trail"] = gate + Vector3(2, 0, -21)
			z.poi["palace_flank"] = village + Vector3(-13, 0, -30)
			_route(roads, [fork, gate, z.poi["palace_trail"], palace], 5.0)
			_route(roads, [fork, z.poi["village_trail"], gate + Vector3(-77, 0, 101), village], 3.1)
			_route(roads, [village, z.poi["palace_flank"], Vector3(-145, 0, -85), palace + Vector3(-56, 0, -4), palace], 2.6)
		"tollana":
			_route(roads,[gate, gate + Vector3(0,0,22),z.poi.city + Vector3(0,0,-39),z.poi.city],4.3)
			_route(roads,[z.poi.city, z.poi.city + Vector3(0,0,29)],3.8)
		"tollan":
			roads = ctx.roads.duplicate()
			_route(roads,[gate,gate + Vector3(0,0,10),z.poi.city + Vector3(18,0,0),z.poi.city],2.4)
		"cimmeria":
			roads = ctx.roads.duplicate()
			_route(roads,[gate,z.poi.hammer,z.poi.village],2.2)
		"nox":
			_route(roads,[gate,gate+Vector3(0,0,12),gate+Vector3(-13,0,42), z.poi.grove],1.87)
		"heruur":
			roads = ctx.roads.duplicate()
			_route(roads,[z.poi.fortress, gate, gate + Vector3(0,0,12)],4.2)
	if not roads.is_empty():
		ctx["render_roads"] = roads

static func _route(roads: Array, points: Array, width: float) -> void:
	for i: int in range(1, points.size()):
		roads.append([points[i - 1], points[i], width])

static func _expedition_base_site(z: PlanetZone, desired: Vector3) -> Vector3:
	var definition: Dictionary = DataDB.buildings["fob"]
	# Some older routes end at a plateau beyond the command radius.
	# Keep the marker on the approach to the plateau, within reach of the gate.
	var radius := float(definition["near_gate"])
	var reach := ceili(radius / PlanetZone.CELL)
	var center := z.cell_of(z.gate_pos)
	var ideal := z.gate_pos + (desired-z.gate_pos).limit_length(radius*.84)
	var best: Vector3 = desired
	var nearest: float = INF
	for x in range(-reach, reach+1):
		for y in range(-reach, reach+1):
			var cell := center + Vector2i(x, y)
			var dist := z.cell_center(cell).distance_squared_to(ideal)
			if dist < nearest and z.can_place(definition, cell, "tauri").is_empty():
				nearest = dist
				best = z.cell_center(cell)
	return z.snap(best)

# ------------------------------------------------------------------ heights

static func _road_dist(ctx: Dictionary, x: float, zz: float, painted: bool = false) -> float:
	var roads: Array = ctx.get("render_roads", ctx["roads"]) if painted else ctx["roads"]
	var best: float = 1e9
	for r: Array in roads:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var ab: Vector2 = Vector2(b.x - a.x, b.z - a.z)
		var ap: Vector2 = Vector2(x - a.x, zz - a.z)
		var t: float = clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d: float = (ap - ab * t).length() - float(r[2])
		best = minf(best, d)
	return best

static func _raw_height(z: PlanetZone, wx: float, wz: float) -> float:
	var x: float = wx / _k
	var zz: float = wz / _k
	match z.biome:
		"desert":
			var d: float = _n1.get_noise_2d(x * 0.011, zz * 0.011) * 5.5 + _n2.get_noise_2d(x * 0.004 - 90.0, zz * 0.004) * 4.0
			d += absf(_n2.get_noise_2d(x * 0.02 + 40.0, zz * 0.008)) * 3.5
			d += _n2.get_noise_2d(x * 0.06, zz * 0.06) * 0.35
			return d + 1.5
		"forest":
			var f: float = _n1.get_noise_2d(x * 0.009, zz * 0.009) * 6.0 + _n2.get_noise_2d(x * 0.03, zz * 0.03) * 1.2 + 2.0 + _n2.get_noise_2d(x * 0.004 + 60.0, zz * 0.004) * 4.5
			var lake: Vector3 = (z.poi["lake"] as Vector3) / _k
			var ld: float = Vector2(x - lake.x, zz - lake.z).length()
			f -= 9.0 * (1.0 - smoothstep(18.0, 44.0, ld))
			return f
		"volcanic":
			var v: float = (1.0 - absf(_n1.get_noise_2d(x * 0.012, zz * 0.012))) * 5.0 + _n2.get_noise_2d(x * 0.04, zz * 0.04) * 1.0 - 1.0
			var ch: float = absf(_n2.get_noise_2d(x * 0.007 + 100.0, zz * 0.007))
			v -= 8.0 * (1.0 - smoothstep(0.0, 0.085, ch))
			return v
		"storm":
			var s: float = _n1.get_noise_2d(x * 0.012, zz * 0.012) * 4.0 + absf(_n2.get_noise_2d(x * 0.03, zz * 0.03)) * 2.5 + 2.5
			# the sea eats the north and east
			var coast: float = minf(zz + 78.0 + _n2.get_noise_2d(x * 0.02, 5.0) * 10.0, 84.0 - x + _n2.get_noise_2d(7.0, zz * 0.02) * 10.0)
			s -= 12.0 * (1.0 - smoothstep(-6.0, 12.0, coast))
			return s
		"bunker":
			return EarthSectors.height(wx, wz)
		"nevada":
			var nb: float = _n1.get_noise_2d(wx * 0.01, wz * 0.01) * 1.2 + 0.8
			var north: float = smoothstep(z.half * 0.6, z.half * 0.95, -wz) * (10.0 + 9.0 * absf(_n2.get_noise_2d(wx * 0.02, 3.0)))
			var east: float = smoothstep(z.half * 0.7, z.half * 0.97, wx) * (8.0 + 7.0 * absf(_n2.get_noise_2d(5.0, wz * 0.02)))
			return nb + maxf(north, east)
	return 0.0

static func _compute_heights(z: PlanetZone, ctx: Dictionary) -> void:
	var w: int = z.n + 1
	for iz: int in w:
		for ix: int in w:
			var x: float = float(ix) * PlanetZone.CELL - z.half
			var zz: float = float(iz) * PlanetZone.CELL - z.half
			var h: float = _raw_height(z, x, zz)
			for f: Array in z.flats:
				var d: float = Vector2(x - float(f[0]), zz - float(f[1])).length()
				var t: float = smoothstep(float(f[2]), float(f[2]) + float(f[4]), d)
				h = lerpf(float(f[3]), h, t)
			z.heights[iz * w + ix] = h

static func _compute_solids(z: PlanetZone) -> void:
	var w: int = z.n + 1
	for cy: int in z.n:
		for cx: int in z.n:
			var h00: float = z.heights[cy * w + cx]
			var h10: float = z.heights[cy * w + cx + 1]
			var h01: float = z.heights[(cy + 1) * w + cx]
			var h11: float = z.heights[(cy + 1) * w + cx + 1]
			var hmin: float = minf(minf(h00, h10), minf(h01, h11))
			var hmax: float = maxf(maxf(h00, h10), maxf(h01, h11))
			var blocked: bool = false
			if hmax - hmin > 2.4:
				blocked = true
			if hmin < z.water_level - 0.15:
				blocked = true
			if cx < 1 or cy < 1 or cx >= z.n - 1 or cy >= z.n - 1:
				blocked = true
			if hmax > 2.0 and z.biome == "bunker":
				blocked = true
			z.solid[cy * z.n + cx] = 1 if blocked else 0

# ------------------------------------------------------------------ terrain mesh

static func _splat(z: PlanetZone, x: float, zz: float, h: float, slope: float, road_distance: float) -> Color:
	var road: float = 1.0 - smoothstep(-0.5, 2.5, road_distance)
	var flat_w: float = 0.0
	for f: Array in z.flats:
		var d: float = Vector2(x - float(f[0]), zz - float(f[1])).length()
		flat_w = maxf(flat_w, 1.0 - smoothstep(float(f[2]) * 0.7, float(f[2]) + 4.0, d))
	var nz: float = _n2.get_noise_2d(x * 0.025 + 300.0, zz * 0.025) * 0.5 + 0.5
	var nz2: float = _n1.get_noise_2d(x * 0.05 - 200.0, zz * 0.05) * 0.5 + 0.5
	var c: Color = Color(1, 0, 0, 0)
	match z.biome:
		"desert":
			var rock: float = smoothstep(0.28, 0.5, slope) + smoothstep(0.72, 0.9, nz) * 0.7
			var packed: float = maxf(flat_w * 0.85, smoothstep(0.55, 0.8, nz2) * 0.6)
			c = Color(1.0, packed, rock, road * (1.35 if z.id == "abydos" else 0.7))
		"forest":
			var floor_w: float = smoothstep(0.45, 0.75, nz) * 0.9
			var rock2: float = smoothstep(0.35, 0.6, slope)
			var shore: float = 1.0 - smoothstep(z.water_level, z.water_level + 1.6, h)
			if z.id == "chulak":
				floor_w = smoothstep(0.38, 0.7, nz) * 1.58
				rock2 += smoothstep(0.55, 0.75, nz2) * 0.4
				c = Color(1.0, floor_w + shore * 1.6, rock2, maxf(road * 1.65, flat_w * 0.4))
			elif z.id == "tollana":
				c = Color(1.0, floor_w + shore, rock2, road * .48)
			else:
				c = Color(1.0, floor_w + shore, rock2, maxf(road * 1.3, flat_w * 0.55))
		"volcanic":
			var vr: float = smoothstep(0.4, 0.7, nz) + smoothstep(0.3, 0.55, slope)
			var lava_near: float = 1.0 - smoothstep(z.water_level, z.water_level + 2.5, h)
			c = Color(1.0, vr, lava_near * 2.0, maxf(road, flat_w * 0.5))
		"storm":
			var grey: float = smoothstep(0.3, 0.55, slope) + smoothstep(0.5, 0.8, nz2) * 0.6
			var snow: float = smoothstep(0.55, 0.8, nz) * smoothstep(1.5, 3.5, h) * (1.0 - smoothstep(0.2, 0.4, slope)) * 1.5
			var moss: float = smoothstep(0.55, 0.85, 1.0 - nz) * (1.0 - smoothstep(0.15, 0.35, slope)) * 0.9
			if z.id == "cimmeria":
				var drift: float = smoothstep(.30, .66, nz2 + nz * .26) * (1. - smoothstep(.23, .54, slope))
				snow = maxf(snow, drift * 2.2) * (1. - .94 * road)
				c = Color(.86, grey + road * 1.5, snow, moss * 1.8)
			else:
				c = Color(1.0, grey + road * 1.35, snow, moss)
		"nevada":
			var nrock: float = smoothstep(0.3, 0.55, slope) + smoothstep(4.0, 9.0, h) * 0.8
			var dirt: float = smoothstep(0.5, 0.8, nz2) * 0.6 + flat_w * 0.25
			c = Color(1.0, dirt, nrock, road * 1.6)
		"bunker":
			var rock: float = smoothstep(0.5, 3.0, h)
			c = Color(1.0 - rock, 0, rock * 1.5, 0)
	var sum: float = c.r + c.g + c.b + c.a
	return Color(c.r / sum, c.g / sum, c.b / sum, c.a / sum)

const CHUNK: int = 32   # cells per terrain chunk side (64 m) for frustum culling

static func _build_mesh(z: PlanetZone, ctx: Dictionary) -> void:
	var w: int = z.n + 1
	var surface_height: PackedFloat32Array = ctx.get("riverbed",z.heights)
	# per-vertex data once for the whole map, then cut into chunks
	var all_n: PackedVector3Array = PackedVector3Array()
	var all_c: PackedColorArray = PackedColorArray()
	all_n.resize(w * w)
	all_c.resize(w * w)
	# Carry the signed distance to each road edge separately from the ground blend.
	var road_edges := PackedVector2Array()
	road_edges.resize(w*w)
	for iz: int in w:
		for ix: int in w:
			var x: float = float(ix) * PlanetZone.CELL - z.half
			var zz: float = float(iz) * PlanetZone.CELL - z.half
			var i: int = iz * w + ix
			var h: float = surface_height[i]
			var hl: float = surface_height[iz * w + maxi(ix - 1, 0)]
			var hr: float = surface_height[iz * w + mini(ix + 1, z.n)]
			var hd: float = surface_height[maxi(iz - 1, 0) * w + ix]
			var hu: float = surface_height[mini(iz + 1, z.n) * w + ix]
			var nrm: Vector3 = Vector3(hl - hr, 2.0 * PlanetZone.CELL, hd - hu).normalized()
			all_n[i] = nrm
			var edge := clampf(_road_dist(ctx,x,zz,true),-16.,32.)
			road_edges[i] = Vector2(edge,1.)
			all_c[i] = _splat(z, x, zz, h, 1.0 - nrm.y, edge)
	var sm: ShaderMaterial = _terrain_material(z)
	var root: Node3D = Node3D.new()
	root.name = "Terrain"
	z.add_child(root)
	for cz: int in range(0, z.n, CHUNK):
		for cx: int in range(0, z.n, CHUNK):
			var nx: int = mini(CHUNK, z.n - cx)
			var nz: int = mini(CHUNK, z.n - cz)
			var cw: int = nx + 1
			var verts: PackedVector3Array = PackedVector3Array()
			var norms: PackedVector3Array = PackedVector3Array()
			var cols: PackedColorArray = PackedColorArray()
			var idx: PackedInt32Array = PackedInt32Array()
			var edges := PackedVector2Array()
			for iz2: int in nz + 1:
				for ix2: int in nx + 1:
					var gi: int = (cz + iz2) * w + cx + ix2
					verts.append(Vector3(float(cx + ix2) * PlanetZone.CELL - z.half, surface_height[gi], float(cz + iz2) * PlanetZone.CELL - z.half))
					norms.append(all_n[gi])
					cols.append(all_c[gi])
					edges.append(road_edges[gi])
			for iz3: int in nz:
				for ix3: int in nx:
					var a: int = iz3 * cw + ix3
					idx.append_array(PackedInt32Array([a, a + 1, a + cw, a + 1, a + cw + 1, a + cw]))
			var arr: Array = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_NORMAL] = norms
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_TEX_UV] = edges
			arr[Mesh.ARRAY_INDEX] = idx
			var mesh: ArrayMesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var cmi: MeshInstance3D = MeshInstance3D.new()
			cmi.mesh = mesh
			cmi.material_override = sm
			root.add_child(cmi)
			if z.terrain_mi == null:
				z.terrain_mi = cmi
	if z.biome != "bunker":
		_build_backdrop(z, ctx, sm)
	_build_water(z)

static func _terrain_material(z: PlanetZone) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	if z.biome == "bunker":
		sm.shader = load("res://shaders/sgc_deck_markings.gdshader")
		sm.set_shader_parameter("concrete", Kit.tex("concrete_floor", "albedo"))
		sm.set_shader_parameter("relief", Kit.tex("concrete_floor", "normal"))
		sm.set_shader_parameter("rock", Kit.tex("rock_cave", "albedo"))
		return sm
	sm.shader = load("res://shaders/terrain.gdshader")
	var b: Dictionary = BIOMES[z.biome]
	for li: int in 4:
		var slot: String = str(b["layers"][li])
		sm.set_shader_parameter("albedo%d" % li, Kit.tex(slot, "albedo"))
		sm.set_shader_parameter("normal%d" % li, Kit.tex(slot, "normal"))
		sm.set_shader_parameter("tint%d" % li, b["tints"][li])
		sm.set_shader_parameter("uvs%d" % li, float(b["uv"][li]))
	var nt: NoiseTexture2D = NoiseTexture2D.new()
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	nt.noise = fn
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	sm.set_shader_parameter("macro_noise", nt)
	sm.set_shader_parameter("rough_base", 0.55 if z.biome == "storm" else (0.75 if z.biome == "bunker" else 0.95))
	Offworld.terrain(sm, z)
	return sm

## Rising hills and mountains past the playable square, so every camera angle shows land, never void.
static func _build_backdrop(z: PlanetZone, _ctx: Dictionary, sm: ShaderMaterial) -> void:
	var step: float = 8.0
	var reach: float = 300.0
	var lim: float = z.half + reach
	var cnt: int = int(2.0 * lim / step) + 1
	var hs: PackedFloat32Array = PackedFloat32Array()
	hs.resize(cnt * cnt)
	for iz: int in cnt:
		for ix: int in cnt:
			var x: float = -lim + float(ix) * step
			var zz: float = -lim + float(iz) * step
			var ex: float = clampf(x, -z.half, z.half)
			var ez: float = clampf(zz, -z.half, z.half)
			var he: float = z.height_at(ex, ez)
			var d: float = maxf(absf(x) - z.half, absf(zz) - z.half)
			var h: float = he
			if d > 0.0:
				var mnt: float = 16.0 + 34.0 * (_n1.get_noise_2d(x * 0.004 + 50.0, zz * 0.004) * 0.5 + 0.5) + 10.0 * absf(_n2.get_noise_2d(x * 0.015, zz * 0.015))
				h = he + smoothstep(0.0, 140.0, d) * mnt
				# Backdrop only. Distant massifs do not change walkability or heights.
				var ridges := 1.0 - absf(_n2.get_noise_2d(x * .012 - 3., zz * .012))
				var ridge := smoothstep(.25, 1., ridges) * (.43 + .57 * _n1.get_noise_2d(x * .007, zz * .007))
				var depth := smoothstep(0., 164., d)
				match z.id:
					"cimmeria","heliopolis":
						# Islands and snow peaks on the far side of the open sea.
						var bay := smoothstep(z.water_level - .9, z.water_level + 4.5, he)
						var offshore := he - 6. * depth
						var peaks := 115. if z.id == "cimmeria" else 77.
						offshore += smoothstep(87., 225., d) * (peaks * ridge - 18.)
						h = lerpf(offshore, h + 58. * ridge * depth, bay)
					"tollan","heruur":
						h += depth * (17. * smoothstep(.24,.54,ridge) + 37. * ridge)
					"chulak","nox","tollana","edora","kheb","langara":
						h += depth * 38. * ridge
					"abydos":
						h += depth * 29. * ridge
					_:
						if he < z.water_level + .5:
							h = minf(he,z.water_level - 1.) - smoothstep(0.,80.,d)*8.
			hs[iz * cnt + ix] = h
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	for iz2: int in cnt:
		for ix2: int in cnt:
			var x2: float = -lim + float(ix2) * step
			var z2: float = -lim + float(iz2) * step
			var h2: float = hs[iz2 * cnt + ix2]
			var hl: float = hs[iz2 * cnt + maxi(ix2 - 1, 0)]
			var hr: float = hs[iz2 * cnt + mini(ix2 + 1, cnt - 1)]
			var hd: float = hs[maxi(iz2 - 1, 0) * cnt + ix2]
			var hu: float = hs[mini(iz2 + 1, cnt - 1) * cnt + ix2]
			var nrm: Vector3 = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			verts.append(Vector3(x2, h2, z2))
			norms.append(nrm)
			cols.append(_splat(z, x2, z2, h2, minf(1.0, (1.0 - nrm.y) * 2.5), 32.0))
	var idx: PackedInt32Array = PackedInt32Array()
	var inner: float = z.half - step
	for iz3: int in cnt - 1:
		for ix3: int in cnt - 1:
			var x3: float = -lim + float(ix3) * step
			var z3: float = -lim + float(iz3) * step
			if x3 > -inner and x3 + step < inner and z3 > -inner and z3 + step < inner:
				continue   # the playable terrain covers this
			var a: int = iz3 * cnt + ix3
			idx.append_array(PackedInt32Array([a, a + 1, a + cnt, a + 1, a + cnt + 1, a + cnt]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = "Backdrop"
	mi.position.y = -0.15   # tuck under the playable edge
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(mi)

static func _build_water(z: PlanetZone) -> void:
	# water / lava plane
	if z.water_level > -100.0:
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(z.size + 900.0, z.size + 900.0)
		pm.subdivide_width = 1
		pm.subdivide_depth = 1
		var wmi: MeshInstance3D = MeshInstance3D.new()
		wmi.mesh = pm
		wmi.position = Vector3(0, z.water_level, 0)
		var wm: ShaderMaterial = ShaderMaterial.new()
		if z.biome == "volcanic":
			wm.shader = load("res://shaders/lava.gdshader")
		else:
			wm.shader = load("res://shaders/water.gdshader")
			if z.biome == "storm":
				wm.set_shader_parameter("shallow", Color(0.16, 0.3, 0.33))
				wm.set_shader_parameter("deep", Color(0.03, 0.08, 0.11))
				wm.set_shader_parameter("wave_amp", 1.45 if z.id == "cimmeria" else 1.85)
			match z.id:
				"cimmeria":
					wm.set_shader_parameter("shallow", Color("#4b9eb1"))
					wm.set_shader_parameter("deep", Color("#18425d"))
				"kheb":
					wm.set_shader_parameter("shallow", Color("#5de0bb"))
					wm.set_shader_parameter("deep", Color("#094046"))
					wm.set_shader_parameter("wave_amp",.38)
				"edora","langara":
					wm.set_shader_parameter("shallow", Color("#689e9a") if z.id=="edora" else Color("#658daa"))
					wm.set_shader_parameter("deep", Color("#193854"))
					wm.set_shader_parameter("wave_amp",.44)
				"tollana":
					wm.set_shader_parameter("shallow", Color("#57cdd9"))
					wm.set_shader_parameter("deep", Color("#195d92"))
					wm.set_shader_parameter("wave_amp", .55)
				"nox":
					wm.set_shader_parameter("shallow", Color("#5ed4b1"))
					wm.set_shader_parameter("deep", Color("#0e4955"))
					wm.set_shader_parameter("wave_amp", .66)
		wmi.material_override = wm
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z.add_child(wmi)
	# a dark skirt so the map edge never shows sky
	var skirt: MeshInstance3D = MeshInstance3D.new()
	var sp: PlaneMesh = PlaneMesh.new()
	sp.size = Vector2(z.size + 900.0, z.size + 900.0)
	skirt.mesh = sp
	skirt.position = Vector3(0, -14.0, 0)
	skirt.material_override = Kit.mat("skirt", Color(0.015, 0.015, 0.02), 1.0)
	skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(skirt)

# ------------------------------------------------------------------ gate

static func _place_gate(z: PlanetZone) -> void:
	var g: Stargate = Stargate.new()
	z.gate = g
	z.add_child(g)
	g.setup(z)
	z.set_nobuild_disc(z.gate_pos + z.gate_dir * 6.0, 15.0)
	# the ring itself and the plinth block movement
	z.set_solid_rect(z.gate_pos - z.gate_dir * 1.5, 10.0, 2.0)

# ------------------------------------------------------------------ population helpers

static func add_resource(z: PlanetZone, kind: String, variant: String, p: Vector3, amount: float, force: bool = false) -> ResourceNode:
	var c: Vector2i = z.cell_of(p)
	var i: int = c.y * z.n + c.x
	if not force and (z.solid[i] != 0 or z.occ[i] != 0 or z.nobuild[i] != 0):
		return null
	var r: ResourceNode = ResourceNode.new()
	z.ent_root.add_child(r)
	r.setup(z, kind, variant, z.cell_center(c) if variant != "wall" else p, amount)
	return r

static func scatter(z: PlanetZone, ctx: Dictionary, kind: String, variant: String, center: Vector3, radius: float, count: int, amount: float) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 8:
		tries += 1
		var a: float = rng.randf() * TAU
		var d: float = sqrt(rng.randf()) * radius
		var p: Vector3 = center + Vector3(cos(a) * d, 0, sin(a) * d)
		if not z.in_bounds(p, 6.0):
			continue
		if z.in_kawoosh_zone(p) or p.distance_to(z.gate_pos) < 16.0:
			continue
		if ctx.has("lanes") and kind != "naquadah":
			var cell := z.cell_of(p)
			if ctx.lanes[cell.y*z.n+cell.x] != 0 or (z.poi.has("crossing_mine") and p.distance_to(z.poi.crossing_mine) < 16.):
				continue
		if add_resource(z, kind, variant, p, amount) != null:
			placed += 1

static func _populate_desert(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.pyramid(z, z.snap(z.poi["pyramid"]))
	Decor.nagada(z, z.snap(z.poi["nagada"]))
	Decor.cartouche(z, z.snap(z.poi["cartouche"]))
	Decor.obelisks(z, z.gate_pos)
	for k: String in ["naq1", "naq2", "naq3", "naq4", "naq5"]:
		scatter(z, ctx, "naquadah", "crystal", z.poi[k], 8.0, 6, 500.0)
	Decor.spire(z, z.snap(z.poi["spire"]), "desert")
	scatter(z, ctx, "supplies", "grove", _v(36, -30), 10.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", _v(-70, 0), 9.0, 6, 260.0)
	scatter(z, ctx, "supplies", "cache", _v(-20, -84), 5.0, 3, 200.0)
	scatter(z, ctx, "supplies", "grove", _v(60, 96), 10.0, 6, 260.0)
	scatter(z, ctx, "materials", "palm", _v(42, -24), 16.0, 14, 70.0)
	scatter(z, ctx, "materials", "palm", _v(-74, 6), 14.0, 12, 70.0)
	scatter(z, ctx, "materials", "palm", _v(64, 100), 14.0, 12, 70.0)
	for i: int in int(16 * _k * _k):
		var c: Vector3 = Vector3(rng.randf_range(-130, 130) * _k, 0, rng.randf_range(-130, 130) * _k)
		if c.distance_to(z.poi["spire"]) < 30.0 or c.distance_to(z.poi["nagada"]) < 44.0 or c.distance_to(z.poi["pyramid"]) < 50.0 or c.distance_to(z.gate_pos) < 30.0:
			continue
		scatter(z, ctx, "materials", "rock_sand", c, 7.0, rng.randi_range(3, 6), 260.0)
	scatter(z, ctx, "materials", "rock_sand", _v(-44, -76), 7.0, 5, 260.0)
	scatter(z, ctx, "materials", "rock_sand", _v(34, -92), 6.0, 4, 260.0)
	Decor.scatter_props(z, ctx, "desert")

static func _populate_forest(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.jaffa_village(z, z.snap(z.poi["village"]))
	Decor.temple_avenue(z, z.gate_pos)
	Decor.chulak_gate_grove(z)
	scatter(z, ctx, "naquadah", "crystal", z.poi["naq1"], 7.0, 5, 450.0)
	scatter(z, ctx, "naquadah", "crystal", z.poi["naq2"], 7.0, 5, 450.0)
	scatter(z, ctx, "naquadah", "crystal", z.poi["naq3"], 7.0, 6, 500.0)
	Decor.spire(z, z.snap(z.poi["spire"]), "forest")
	scatter(z, ctx, "supplies", "grove", _v(-30, -112), 9.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", _v(34, -116), 9.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", _v(-20, 60), 10.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", _v(50, 20), 9.0, 6, 260.0)
	# forest belts: dense tree clusters everywhere except the cleared base and roads
	for i: int in int(70 * _k):
		var c: Vector3 = Vector3(rng.randf_range(-138, 138) * _k, 0, rng.randf_range(-138, 138) * _k)
		var in_base: bool = Vector2(c.x, c.z + 84.0 * _k).length() < 70.0 * _k
		if in_base or c.distance_to(z.poi["spire"]) < 34.0 or c.distance_to(z.poi["naq3"]) < 18.0 or c.distance_to(z.poi["lake"]) < 44.0 or c.distance_to(z.poi["village"]) < 30.0 or c.distance_to(z.poi["fob"]) < 26.0:
			continue
		if _road_dist(ctx, c.x, c.z) < 9.0:
			continue
		scatter(z, ctx, "materials", "pine", c, rng.randf_range(8.0, 13.0), rng.randi_range(7, 13), 80.0)
	scatter(z, ctx, "materials", "pine", _v(-84, -70), 10.0, 14, 80.0)
	scatter(z, ctx, "materials", "pine", _v(84, -70), 10.0, 14, 80.0)
	scatter(z, ctx, "materials", "rock_grey", _v(-30, 20), 7.0, 5, 260.0)
	scatter(z, ctx, "materials", "rock_grey", _v(40, 70), 7.0, 5, 260.0)
	scatter(z, ctx, "materials", "rock_grey", _v(110, -40), 7.0, 5, 260.0)
	Decor.scatter_props(z, ctx, "forest")

static func _populate_volcanic(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.tollan_ruins(z, z.snap(z.poi["city"]))
	Decor.spire(z, z.snap(z.poi["spire"]), "volcanic")
	for k: String in ["naq1", "naq2", "naq3", "naq4"]:
		scatter(z, ctx, "naquadah", "crystal", z.poi[k], 7.0, 6, 500.0)
	scatter(z, ctx, "supplies", "cache", _v(-62, -30), 8.0, 6, 220.0)
	scatter(z, ctx, "supplies", "cache", _v(24, -30), 6.0, 5, 220.0)
	scatter(z, ctx, "supplies", "cache", _v(-20, 60), 7.0, 5, 220.0)
	for i: int in int(22 * _k * _k):
		var c: Vector3 = Vector3(rng.randf_range(-98, 98) * _k, 0, rng.randf_range(-98, 98) * _k)
		if c.distance_to(z.poi["spire"]) < 28.0 or c.distance_to(z.poi["outpost"]) < 34.0 or c.distance_to(z.gate_pos) < 26.0:
			continue
		if rng.randf() < 0.5:
			scatter(z, ctx, "materials", "rock_basalt", c, 7.0, rng.randi_range(3, 6), 260.0)
		else:
			scatter(z, ctx, "materials", "dead_tree", c, 9.0, rng.randi_range(5, 9), 70.0)
	scatter(z, ctx, "materials", "rock_basalt", _v(-30, -66), 6.0, 5, 260.0)
	scatter(z, ctx, "materials", "dead_tree", _v(28, -72), 8.0, 8, 70.0)
	Decor.scatter_props(z, ctx, "volcanic")

static func _populate_storm(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.heliopolis_ruins(z, z.snap(z.poi["ruins"]))
	Decor.spire(z, z.snap(z.poi["spire"]), "storm")
	for k: String in ["naq1", "naq2", "naq3", "naq4"]:
		scatter(z, ctx, "naquadah", "crystal", z.poi[k], 8.0, 7, 600.0)
	scatter(z, ctx, "supplies", "grove_kelp", _v(40, -30), 9.0, 7, 300.0)
	scatter(z, ctx, "supplies", "grove_kelp", _v(-40, 0), 9.0, 7, 300.0)
	scatter(z, ctx, "supplies", "grove_kelp", _v(0, 50), 9.0, 7, 300.0)
	for i: int in int(24 * _k * _k):
		var c: Vector3 = Vector3(rng.randf_range(-98, 98) * _k, 0, rng.randf_range(-98, 98) * _k)
		if c.distance_to(z.poi["spire"]) < 28.0 or c.distance_to(z.poi["ruins"]) < 28.0 or c.distance_to(z.gate_pos) < 26.0:
			continue
		if rng.randf() < 0.6:
			scatter(z, ctx, "materials", "rock_slate", c, 7.0, rng.randi_range(4, 7), 300.0)
		else:
			scatter(z, ctx, "materials", "dead_tree", c, 8.0, rng.randi_range(5, 8), 80.0)
	scatter(z, ctx, "materials", "rock_slate", _v(-26, -46), 6.0, 5, 300.0)
	Decor.scatter_props(z, ctx, "storm")

static func _populate_nevada(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.area51(z)
	scatter(z, ctx, "supplies", "cache", z.poi["cache"], 8.0, 6, 260.0)
	scatter(z, ctx, "supplies", "cache", Vector3(-120, 0, 40), 7.0, 5, 260.0)
	for i: int in 14:
		var c: Vector3 = Vector3(rng.randf_range(-160, 160), 0, rng.randf_range(-160, 160))
		if (c.z > 60.0 and c.z < 120.0) or Vector2(c.x, c.z - 10.0).length() < 110.0:
			continue
		scatter(z, ctx, "materials", "rock_sand", c, 7.0, rng.randi_range(3, 6), 260.0)
	scatter(z, ctx, "materials", "rock_sand", z.poi["rocks"], 8.0, 6, 260.0)
	Decor.scatter_props(z, ctx, "desert")

static func _populate_bunker(z: PlanetZone, ctx: Dictionary) -> void:
	EarthSectors.populate(z)
	Decor.gate_room(z)
	if GameState.flags.has("sgc_visit_v1"):
		preload("res://scripts/world/sgc_layout.gd").prepare(z)

# ------------------------------------------------------------------ environments

static func _cloud_noise() -> Texture2D:
	if _weather_noise == null:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = 3203
		noise.frequency = 0.024
		noise.fractal_octaves = 5
		var image: Image = noise.get_seamless_image(256, 256, false, false, 0.2)
		image.generate_mipmaps()
		_weather_noise = ImageTexture.create_from_image(image)
	return _weather_noise

## Keep a simple radiance map for lighting and add the authored details in the sky pass.
static func _expedition_sky(sky: Sky, colors: ProceduralSkyMaterial, biome: String, zone_id: String, light: Dictionary) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://shaders/expedition_sky.gdshader")
	material.set_shader_parameter("zenith", colors.sky_top_color)
	material.set_shader_parameter("horizon", colors.sky_horizon_color)
	material.set_shader_parameter("ground_horizon", colors.ground_horizon_color)
	material.set_shader_parameter("ground", colors.ground_bottom_color)
	material.set_shader_parameter("weather_noise", _cloud_noise())
	material.set_shader_parameter("wind_origin", Vector2(0.007, 0.009) * float(absi(hash(zone_id)) % 97))
	match biome:
		"desert", "nevada":
			material.set_shader_parameter("cloud_cover", 0.38)
			material.set_shader_parameter("cloud_opacity", 0.65)
			material.set_shader_parameter("cloud_stretch", 1.5)
			material.set_shader_parameter("cloud_shade", Color("#a98881"))
			material.set_shader_parameter("cloud_light", Color("#edd1b1"))
			material.set_shader_parameter("celestial_kind", 1)
			material.set_shader_parameter("celestial_size", 0.028)
			var rotation: Vector3 = light["sun_rot"]
			material.set_shader_parameter("celestial_direction", Basis.from_euler(rotation * (PI / 180.0)) * Vector3.BACK)
		"volcanic":
			material.set_shader_parameter("cloud_cover", 0.66)
			material.set_shader_parameter("cloud_shade", Color("#372437"))
			material.set_shader_parameter("cloud_light", Color("#9d5142"))
		"storm":
			material.set_shader_parameter("cloud_cover", 0.67)
			material.set_shader_parameter("cloud_shade", Color("#233746"))
			material.set_shader_parameter("cloud_light", Color("#637586"))
	if zone_id == "chulak":
		material.set_shader_parameter("cloud_cover", 0.42)
		material.set_shader_parameter("cloud_opacity", 0.50)
		material.set_shader_parameter("celestial_kind", 2)
		material.set_shader_parameter("celestial_direction", Vector3(0.27, 0.09, -1.0))
		material.set_shader_parameter("celestial_size", 0.064)
		material.set_shader_parameter("celestial_color", Color("#bcd7ee"))
	Offworld.skies(zone_id, material)
	sky.sky_material = material

static func make_env(biome: String, zone_id: String = "") -> Dictionary:
	var e: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sm: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.2
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.06
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 2.2
	e.ssil_enabled = true
	e.ssil_intensity = 0.8
	e.fog_enabled = true
	e.adjustment_enabled = true
	var p: Dictionary = {"env": e, "sun_rot": Vector3(-48, 35, 0), "sun_color": Color(1, 0.96, 0.9), "sun_energy": 1.6, "shadow": true}
	match biome:
		"desert":
			sm.sky_top_color = Color(0.2, 0.42, 0.75)
			sm.sky_horizon_color = Color(0.92, 0.78, 0.58)
			sm.ground_horizon_color = Color(0.9, 0.74, 0.52)
			sm.ground_bottom_color = Color(0.5, 0.38, 0.25)
			e.ambient_light_energy = 0.85
			e.fog_light_color = Color(0.93, 0.76, 0.54)
			e.fog_density = 0.001
			e.fog_sky_affect = 0.3
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = 0.002
			e.volumetric_fog_albedo = Color(0.95, 0.82, 0.62)
			e.volumetric_fog_length = 220.0
			e.adjustment_saturation = 0.98
			e.adjustment_contrast = 1.08
			p["sun_rot"] = Vector3(-42, 40, 0)
			p["sun_color"] = Color(1.0, 0.9, 0.72)
			p["sun_energy"] = 2.1
		"forest":
			sm.sky_top_color = Color(0.22, 0.4, 0.66)
			sm.sky_horizon_color = Color(0.74, 0.82, 0.86)
			sm.ground_horizon_color = Color(0.6, 0.7, 0.66)
			sm.ground_bottom_color = Color(0.2, 0.28, 0.2)
			e.ambient_light_energy = 0.8
			e.fog_light_color = Color(0.72, 0.82, 0.84)
			e.fog_density = 0.0005
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = 0.0016
			e.volumetric_fog_albedo = Color(0.82, 0.9, 0.9)
			e.volumetric_fog_length = 200.0
			e.adjustment_saturation = 0.96
			e.adjustment_contrast = 1.1
			p["sun_rot"] = Vector3(-38, -50, 0)
			p["sun_color"] = Color(1.0, 0.94, 0.8)
			p["sun_energy"] = 2.1
		"volcanic":
			sm.sky_top_color = Color(0.1, 0.07, 0.07)
			sm.sky_horizon_color = Color(0.5, 0.22, 0.1)
			sm.ground_horizon_color = Color(0.45, 0.18, 0.08)
			sm.ground_bottom_color = Color(0.1, 0.04, 0.03)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.6, 0.6, 0.68)
			e.ambient_light_energy = 1.5
			e.fog_light_color = Color(0.36, 0.24, 0.2)
			e.fog_density = 0.0008
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = 0.002
			e.volumetric_fog_albedo = Color(0.5, 0.42, 0.4)
			e.volumetric_fog_emission = Color(0.25, 0.07, 0.02)
			e.volumetric_fog_emission_energy = 0.06
			e.volumetric_fog_length = 200.0
			e.adjustment_contrast = 1.1
			e.adjustment_saturation = 1.0
			p["sun_rot"] = Vector3(-32, 120, 0)
			p["sun_color"] = Color(1.0, 0.86, 0.74)
			p["sun_energy"] = 2.8
		"storm":
			sm.sky_top_color = Color(0.1, 0.14, 0.2)
			sm.sky_horizon_color = Color(0.38, 0.48, 0.55)
			sm.ground_horizon_color = Color(0.3, 0.4, 0.46)
			sm.ground_bottom_color = Color(0.05, 0.08, 0.1)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.66, 0.72, 0.78)
			e.ambient_light_energy = 1.15
			e.fog_light_color = Color(0.45, 0.52, 0.56)
			e.fog_density = 0.0008
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = 0.0022
			e.volumetric_fog_albedo = Color(0.6, 0.7, 0.78)
			e.volumetric_fog_length = 200.0
			e.adjustment_saturation = 0.95
			e.adjustment_contrast = 1.08
			p["sun_rot"] = Vector3(-55, -20, 0)
			p["sun_color"] = Color(0.92, 0.96, 1.0)
			p["sun_energy"] = 2.3
		"nevada":
			sm.sky_top_color = Color(0.16, 0.38, 0.78)
			sm.sky_horizon_color = Color(0.86, 0.8, 0.7)
			sm.ground_horizon_color = Color(0.84, 0.74, 0.6)
			sm.ground_bottom_color = Color(0.45, 0.38, 0.3)
			e.ambient_light_energy = 0.9
			e.fog_light_color = Color(0.88, 0.8, 0.68)
			e.fog_density = 0.0006
			e.fog_sky_affect = 0.25
			e.volumetric_fog_density = 0.0012
			e.volumetric_fog_albedo = Color(0.95, 0.88, 0.76)
			e.volumetric_fog_length = 220.0
			e.adjustment_saturation = 1.05
			e.adjustment_contrast = 1.06
			p["sun_rot"] = Vector3(-50, 25, 0)
			p["sun_color"] = Color(1.0, 0.95, 0.84)
			p["sun_energy"] = 2.2
		"bunker":
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color(0.008, 0.009, 0.012)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#92accc")
			e.ambient_light_energy = 0.62
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			e.fog_light_color = Color(0.1, 0.12, 0.15)
			e.fog_density = 0.0003
			e.volumetric_fog_enabled = false
			e.volumetric_fog_density = 0.0
			e.volumetric_fog_albedo = Color(0.7, 0.8, 0.9)
			e.volumetric_fog_length = 120.0
			e.adjustment_contrast = 1.06
			p["sun_rot"] = Vector3(-62, -28, 0)
			p["sun_color"] = Color("#dce9ff")
			p["sun_energy"] = 0.84
			p["shadow"] = true
	match zone_id:
		"abydos":
			# Low amber sunlight over a neutral sky fill keeps shadows readable.
			sm.sky_top_color = Color("#50769a")
			sm.sky_horizon_color = Color("#c8b292")
			sm.ground_horizon_color = Color("#baa080")
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#afbcd8")
			e.ambient_light_energy = 0.83
			e.tonemap_exposure = 1.13
			e.fog_light_color = Color("#d5a782")
			e.fog_density = 0.00085
			e.volumetric_fog_density = 0.0016
			e.volumetric_fog_albedo = Color("#dfbc9d")
			p["sun_rot"] = Vector3(-31.0, 61.0, 0.0)
			p["sun_color"] = Color("#ffd9b4")
			p["sun_energy"] = 2.05
		"chulak":
			# Blue-grey air and pale sun frame the warmer temple metal and fire.
			sm.sky_top_color = Color("#335a76")
			sm.sky_horizon_color = Color("#a5b9bd")
			sm.ground_horizon_color = Color("#607069")
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#9cb9cd")
			e.ambient_light_energy = 0.97
			e.tonemap_exposure = 1.2
			e.fog_light_color = Color("#95b1b9")
			e.fog_density = 0.0012
			e.volumetric_fog_density = 0.0025
			e.volumetric_fog_albedo = Color("#c4dae0")
			e.volumetric_fog_length = 145.0
			e.adjustment_saturation = 0.98
			p["sun_rot"] = Vector3(-34.0, -42.0, 0.0)
			p["sun_color"] = Color("#fff0d3")
			p["sun_energy"] = 1.85
	Offworld.climate(zone_id, e, sm, p)
	if not GameState.headless and biome != "bunker":
		_expedition_sky(sky, sm, biome, zone_id, p)
	return p
