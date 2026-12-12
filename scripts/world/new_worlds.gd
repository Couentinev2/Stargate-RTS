class_name NewWorlds
extends RefCounted
## The worlds added after M11, each on top of an existing terrain biome (heights, splat, weather, props):
## Cimmeria (storm: northern coast), the Nox world (forest), Tollana (forest) and Heru'ur's domain (desert).
## planets.json gives each a "layout" key; ZoneGen dispatches layout + populate here.

static func has_layout(id: String) -> bool:
	return id in ["cimmeria", "nox", "tollana", "heruur", "edora", "kheb", "langara"]

static func _v(x: float, zz: float) -> Vector3:
	return ZoneGen._v(x, zz)

# ------------------------------------------------------------------ layouts (design coordinates, scaled by ZoneGen)

static func layout(z: PlanetZone, ctx: Dictionary, id: String) -> void:
	match id:
		"edora", "kheb":
			preload("res://scripts/world/pilgrim_worlds.gd").layout(z,ctx)
		"langara":
			preload("res://scripts/world/langara.gd").layout(z,ctx)
		"cimmeria":
			# the storm biome's sea takes the north and east: the gate stands near the shore
			z.gate_pos = Vector3(0, 0, -40)
			z.water_level = -1.0
			z.poi = {"hammer": Vector3(0, 0, -20), "village": Vector3(-52, 0, 14), "fob": Vector3(32, 0, -12),
				"naq1": Vector3(-34, 0, 72), "naq2": Vector3(40, 0, 60), "spire": Vector3(-80, 0, -50)}
			ZoneGen._flat(z, 0, -32, 26, 3.0, 14)
			ZoneGen._flat(z, -52, 14, 26, 3.0, 14)
			ZoneGen._flat(z, 32, -12, 20, 3.0, 12)
			ZoneGen._flat(z, -34, 72, 12, 2.5, 10)
			ZoneGen._flat(z, 40, 60, 12, 2.5, 10)
			ctx["roads"] = [[Vector3(0, 0, -34), Vector3(-46, 0, 10), 2.5], [Vector3(0, 0, -34), Vector3(28, 0, -14), 2.5], [Vector3(-46, 0, 10), Vector3(-34, 0, 64), 2.0]]
		"nox":
			z.gate_pos = Vector3(0, 0, -50)
			z.water_level = -1.2
			z.poi = {"lake": Vector3(64, 0, 56), "grove": Vector3(-48, 0, 40), "fob": Vector3(0, 0, 10)}
			ZoneGen._flat(z, 0, -44, 24, 1.2, 16)
			ZoneGen._flat(z, -48, 40, 26, 1.6, 14)
			ctx["roads"] = [[Vector3(0, 0, -44), Vector3(-40, 0, 32), 1.6]]
		"tollana":
			z.gate_pos = Vector3(0, 0, -60)
			z.water_level = -1.2
			z.poi = {"lake": Vector3(-72, 0, 64), "city": Vector3(28, 0, 24), "fob": Vector3(-30, 0, -30)}
			ZoneGen._flat(z, 0, -54, 24, 1.2, 16)
			ZoneGen._flat(z, 28, 24, 40, 2.0, 18)
			ctx["roads"] = [[Vector3(0, 0, -54), Vector3(22, 0, 0), 4.0]]
		"heruur":
			z.gate_pos = Vector3(0, 0, -50)
			z.water_level = -3.0
			z.poi = {"fortress": Vector3(0, 0, -100), "base1": Vector3(-46, 0, -84), "base2": Vector3(46, 0, -84),
				"naq1": Vector3(-86, 0, -40), "naq2": Vector3(84, 0, -30), "fob": Vector3(0, 0, 30), "village": Vector3(-60, 0, 60)}
			ZoneGen._flat(z, 0, -86, 56, 2.0, 24)
			ZoneGen._flat(z, -86, -40, 12, 2.0, 10)
			ZoneGen._flat(z, 84, -30, 12, 2.0, 10)
			ZoneGen._flat(z, 0, 30, 24, 1.8, 16)
			ZoneGen._flat(z, -60, 60, 20, 1.8, 14)
			ctx["roads"] = [[Vector3(0, 0, -46), Vector3(0, 0, 24), 3.5], [Vector3(0, 0, -54), Vector3(0, 0, -92), 4.0], [Vector3(0, 0, 0), Vector3(-54, 0, 54), 2.5]]

# ------------------------------------------------------------------ populate

static func populate(z: PlanetZone, ctx: Dictionary, id: String) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	match id:
		"edora", "kheb":
			preload("res://scripts/world/pilgrim_worlds.gd").populate(z,ctx)
		"langara":
			preload("res://scripts/world/langara.gd").populate(z,ctx)
		"cimmeria":
			thor_hammer(z, z.snap(z.poi["hammer"]))
			norse_village(z, z.snap(z.poi["village"]))
			ZoneGen.scatter(z, ctx, "naquadah", "crystal", z.poi["naq1"], 6.0, 4, 350.0)
			ZoneGen.scatter(z, ctx, "naquadah", "crystal", z.poi["naq2"], 6.0, 4, 350.0)
			ZoneGen.scatter(z, ctx, "supplies", "grove", _v(20, 20), 9.0, 7, 260.0)
			ZoneGen.scatter(z, ctx, "supplies", "grove", _v(-20, -50), 8.0, 6, 260.0)
			_forest_belts(z, ctx, rng, 40, ["hammer", "village", "fob", "naq1", "naq2"], "pine")
			ZoneGen.scatter(z, ctx, "materials", "rock_slate", _v(60, 10), 7.0, 5, 300.0)
			Decor.scatter_props(z, ctx, "storm")
		"nox":
			nox_grove(z, z.snap(z.poi["grove"]))
			ZoneGen.scatter(z, ctx, "supplies", "grove", _v(30, -20), 9.0, 7, 260.0)
			ZoneGen.scatter(z, ctx, "supplies", "grove", _v(-20, 90), 9.0, 7, 260.0)
			_forest_belts(z, ctx, rng, 110, ["grove", "fob", "lake"], "pine")
			Decor.scatter_props(z, ctx, "forest")
		"tollana":
			tollan_city(z, z.snap(z.poi["city"]))
			ZoneGen.scatter(z, ctx, "supplies", "grove", _v(-40, 0), 9.0, 7, 260.0)
			ZoneGen.scatter(z, ctx, "materials", "rock_grey", _v(-60, -40), 7.0, 5, 260.0)
			_forest_belts(z, ctx, rng, 30, ["city", "fob", "lake"], "pine")
			Decor.scatter_props(z, ctx, "forest")
		"heruur":
			Decor.temple_avenue(z, z.gate_pos)
			ZoneGen.scatter(z, ctx, "naquadah", "crystal", z.poi["naq1"], 7.0, 6, 500.0)
			ZoneGen.scatter(z, ctx, "naquadah", "crystal", z.poi["naq2"], 7.0, 6, 500.0)
			ZoneGen.scatter(z, ctx, "supplies", "cache", _v(-30, 0), 7.0, 6, 220.0)
			ZoneGen.scatter(z, ctx, "supplies", "cache", _v(40, 40), 7.0, 6, 220.0)
			for i: int in int(18 * ZoneGen._k * ZoneGen._k):
				var c: Vector3 = Vector3(rng.randf_range(-110, 110) * ZoneGen._k, 0, rng.randf_range(-110, 110) * ZoneGen._k)
				if Vector2(c.x, c.z + 86.0 * ZoneGen._k).length() < 70.0 * ZoneGen._k or c.distance_to(z.gate_pos) < 28.0 or c.distance_to(z.poi["fob"]) < 26.0 or c.distance_to(z.poi["village"]) < 24.0:
					continue
				if ZoneGen._road_dist(ctx, c.x, c.z) < 8.0:
					continue
				ZoneGen.scatter(z, ctx, "materials", "rock_sand", c, 7.0, rng.randi_range(3, 6), 260.0)
			hawk_statues(z, z.snap(z.gate_pos + z.gate_dir * 26.0))
			Decor.scatter_props(z, ctx, "desert")

static func _forest_belts(z: PlanetZone, ctx: Dictionary, rng: RandomNumberGenerator, count: int, keep_clear: Array, variant: String) -> void:
	var k: float = ZoneGen._k
	for i: int in int(float(count) * k):
		var c: Vector3 = Vector3(rng.randf_range(-118, 118) * k, 0, rng.randf_range(-118, 118) * k)
		var bad: bool = c.distance_to(z.gate_pos) < 30.0
		for key: String in keep_clear:
			if c.distance_to(z.poi[key]) < (44.0 if key == "lake" or key == "city" else 28.0):
				bad = true
		if bad or ZoneGen._road_dist(ctx, c.x, c.z) < 8.0:
			continue
		ZoneGen.scatter(z, ctx, "materials", variant, c, rng.randf_range(8.0, 12.0), rng.randi_range(6, 11), 80.0)

# Keep collision generation independent of all decorative geometry and rendering quality.
const Art = preload("res://scripts/world/sanctuary_art.gd")

static func thor_hammer(z: PlanetZone, p: Vector3) -> void:
	z.set_nobuild_disc(p, 6.0)
	z.set_solid_rect(p + Vector3(-2.6, 0, 0), 1.8, 2.0)
	z.set_solid_rect(p + Vector3(2.6, 0, 0), 1.8, 2.0)
	if not GameState.headless:
		Art.hammer(z, p)

static func norse_village(z: PlanetZone, p: Vector3) -> void:
	var houses: Array = [[Vector3(-8, 0, -6), 0.0], [Vector3(9, 0, -4), 20.0], [Vector3(-2, 0, 10), -70.0], [Vector3(-14, 0, 9), 35.0]]
	for h: Array in houses:
		z.set_solid_rect(p + (h[0] as Vector3), 6.0, 9.0)
	z.set_nobuild_disc(p, 22.0)
	if not GameState.headless:
		Art.village(z, p, houses)

static func nox_grove(z: PlanetZone, p: Vector3) -> void:
	var trees: Array[Vector3] = []
	for i: int in 7:
		var a: float = TAU * float(i) / 7.0 + 0.3
		var r: float = 15.0 + float(i % 3) * 3.0
		var tp: Vector3 = Vector3(cos(a) * r, 0, sin(a) * r)
		trees.append(tp)
		z.set_solid_rect(p + tp, 3.0, 3.0)
	z.set_nobuild_disc(p, 24.0)
	if not GameState.headless:
		Art.grove(z, p, trees)

static func tollan_city(z: PlanetZone, p: Vector3) -> void:
	var towers: Array = [[Vector3(-14, 0, -10), 22.0, 3.6], [Vector3(12, 0, -14), 28.0, 4.2], [Vector3(16, 0, 12), 18.0, 3.4], [Vector3(-12, 0, 14), 24.0, 3.8], [Vector3(0, 0, -24), 16.0, 3.0]]
	for t: Array in towers:
		var tp: Vector3 = t[0]
		var r: float = t[2]
		z.set_solid_rect(p + tp, r * 2.0 + 1.0, r * 2.0 + 1.0)
	z.set_solid_rect(p, 18.0, 18.0)
	for sx: float in [-30.0, 30.0]:
		z.set_solid_rect(p + Vector3(sx, 0, 26), 3.0, 3.0)
	z.set_nobuild_disc(p, 34.0)
	if not GameState.headless:
		Art.city(z, p, towers)

static func hawk_statues(z: PlanetZone, p: Vector3) -> void:
	for sx: float in [-9.0, 9.0]:
		z.set_solid_rect(p + Vector3(sx, 0, 0), 2.6, 2.6)
	if not GameState.headless:
		Art.hawks(z, p)
