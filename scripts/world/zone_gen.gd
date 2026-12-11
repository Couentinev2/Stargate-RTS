class_name ZoneGen
extends RefCounted
## Procedural generation of the five planets: heightmap, splat-mapped terrain mesh, decor, resources, environment.

const BIOMES: Dictionary = {
	"desert": {"layers": ["sand_dunes", "sand_flat", "sandstone", "dirt_path"],
		"tints": [Color(1.0, 0.84, 0.58), Color(0.98, 0.82, 0.6), Color(1.0, 0.88, 0.76), Color(1.25, 1.0, 0.72)], "uv": [0.085, 0.11, 0.07, 0.13]},
	"forest": {"layers": ["grass", "forest_floor", "rock_grey", "dirt_path"],
		"tints": [Color(0.78, 0.92, 0.6), Color(0.8, 0.75, 0.62), Color(0.9, 0.9, 0.88), Color(0.85, 0.75, 0.62)], "uv": [0.11, 0.1, 0.07, 0.12]},
	"volcanic": {"layers": ["ash_ground", "volcanic_rock", "rock_wet_dark", "dirt_path"],
		"tints": [Color(0.95, 1.0, 1.1), Color(1.5, 1.45, 1.5), Color(2.2, 1.8, 1.7), Color(0.8, 0.82, 0.9)], "uv": [0.1, 0.07, 0.08, 0.12]},
	"storm": {"layers": ["rock_grey", "rock_wet_dark", "snow", "grass"],
		"tints": [Color(0.6, 0.68, 0.74), Color(1.9, 2.1, 2.3), Color(0.9, 0.95, 1.0), Color(0.5, 0.72, 0.6)], "uv": [0.07, 0.08, 0.1, 0.11]},
	"bunker": {"layers": ["concrete_floor", "concrete_wall", "rock_cave", "metal_plates"],
		"tints": [Color(0.78, 0.8, 0.84), Color(0.7, 0.72, 0.74), Color(0.8, 0.75, 0.7), Color(0.6, 0.62, 0.66)], "uv": [0.16, 0.14, 0.1, 0.25]},
}

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite
static var _n3: FastNoiseLite

static func generate(z: PlanetZone) -> void:
	var seed_v: int = absi(hash(z.id)) % 100000
	_n1 = FastNoiseLite.new(); _n1.seed = seed_v; _n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _n1.frequency = 1.0
	_n2 = FastNoiseLite.new(); _n2.seed = seed_v + 7; _n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _n2.frequency = 1.0
	_n3 = FastNoiseLite.new(); _n3.seed = seed_v + 19; _n3.noise_type = FastNoiseLite.TYPE_CELLULAR; _n3.frequency = 1.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_v
	var ctx: Dictionary = {"roads": [], "rng": rng}
	match z.biome:
		"desert": _layout_desert(z, ctx)
		"forest": _layout_forest(z, ctx)
		"volcanic": _layout_volcanic(z, ctx)
		"storm": _layout_storm(z, ctx)
		"bunker": _layout_bunker(z, ctx)
	_compute_heights(z, ctx)
	_compute_solids(z)
	_build_mesh(z, ctx)
	z.gate_pos = z.snap(z.gate_pos)
	_place_gate(z)
	match z.biome:
		"desert": _populate_desert(z, ctx)
		"forest": _populate_forest(z, ctx)
		"volcanic": _populate_volcanic(z, ctx)
		"storm": _populate_storm(z, ctx)
		"bunker": _populate_bunker(z, ctx)
	z.env_preset = make_env(z.biome)

# ------------------------------------------------------------------ layouts (flats, roads, POIs)

static func _flat(z: PlanetZone, x: float, zz: float, r: float, h: float, fall: float = 14.0) -> void:
	z.flats.append([x, zz, r, h, fall])

static func _layout_desert(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -86)
	z.poi = {"pyramid": Vector3(0, 0, -128), "nagada": Vector3(92, 0, 44), "cartouche": Vector3(-104, 0, 62),
		"fob": Vector3(-26, 0, -62), "naq1": Vector3(-58, 0, -34), "naq2": Vector3(64, 0, -58), "naq3": Vector3(-112, 0, -24), "naq4": Vector3(18, 0, 92),
		"enemy_fob": Vector3(40, 0, -70)}
	_flat(z, 0, -100, 46, 1.0, 22)
	_flat(z, 92, 44, 34, 0.6, 16)
	_flat(z, -104, 62, 16, 2.5, 12)
	_flat(z, -58, -34, 12, 0.5, 12)
	_flat(z, 64, -58, 12, 0.8, 12)
	_flat(z, -112, -24, 12, 1.5, 12)
	_flat(z, 18, 92, 12, 0.4, 12)
	ctx["roads"] = [[Vector3(0, 0, -80), Vector3(20, 0, -20), 3.5], [Vector3(20, 0, -20), Vector3(70, 0, 30), 3.5], [Vector3(20, 0, -20), Vector3(-60, 0, 40), 2.5], [Vector3(-60, 0, 40), Vector3(-96, 0, 58), 2.5]]

static func _layout_forest(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -58)
	z.water_level = -1.2
	z.poi = {"palace": Vector3(0, 0, -108), "lake": Vector3(88, 0, 62), "village": Vector3(-92, 0, 36),
		"base1": Vector3(-46, 0, -86), "base2": Vector3(48, 0, -86), "base3": Vector3(-62, 0, -44), "base4": Vector3(62, 0, -40),
		"naq1": Vector3(-96, 0, -104), "naq2": Vector3(100, 0, -100), "fob": Vector3(0, 0, 40), "rally": Vector3(0, 0, -30)}
	_flat(z, 0, -84, 62, 1.0, 26)
	_flat(z, -62, -44, 22, 1.0, 14)
	_flat(z, 62, -40, 22, 1.0, 14)
	_flat(z, -92, 36, 24, 2.0, 14)
	_flat(z, -96, -104, 12, 1.5, 10)
	_flat(z, 100, -100, 12, 1.5, 10)
	_flat(z, 0, 40, 24, 1.2, 16)
	ctx["roads"] = [[Vector3(0, 0, -54), Vector3(0, 0, 30), 3.5], [Vector3(0, 0, -10), Vector3(-84, 0, 32), 2.5], [Vector3(0, 0, 30), Vector3(60, 0, 100), 2.5], [Vector3(0, 0, -60), Vector3(0, 0, -96), 4.0]]

static func _layout_volcanic(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -62)
	z.water_level = -1.6
	z.poi = {"outpost": Vector3(52, 0, 26), "naq1": Vector3(74, 0, 48), "naq2": Vector3(-64, 0, 46), "naq3": Vector3(4, 0, 78),
		"fob": Vector3(-24, 0, -40), "city": Vector3(-70, 0, -40)}
	_flat(z, 0, -56, 30, 1.2, 16)
	_flat(z, 52, 26, 30, 1.5, 14)
	_flat(z, 74, 48, 12, 1.5, 10)
	_flat(z, -64, 46, 16, 1.2, 12)
	_flat(z, 4, 78, 14, 1.0, 12)
	_flat(z, -70, -40, 20, 2.0, 12)
	ctx["roads"] = [[Vector3(0, 0, -54), Vector3(10, 0, 0), 3.0], [Vector3(10, 0, 0), Vector3(46, 0, 22), 3.0], [Vector3(10, 0, 0), Vector3(-56, 0, 40), 2.5]]

static func _layout_storm(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -36)
	z.water_level = -1.0
	z.poi = {"ruins": Vector3(-58, 0, 44), "naq1": Vector3(56, 0, 20), "naq2": Vector3(30, 0, 72), "naq3": Vector3(-30, 0, 84),
		"fob": Vector3(22, 0, -18), "enemy_fob": Vector3(-30, 0, -16)}
	_flat(z, 0, -26, 30, 3.0, 14)
	_flat(z, -58, 44, 22, 5.0, 14)
	_flat(z, 56, 20, 14, 2.5, 10)
	_flat(z, 30, 72, 14, 2.0, 10)
	_flat(z, -30, 84, 14, 2.5, 10)
	ctx["roads"] = [[Vector3(0, 0, -30), Vector3(-10, 0, 20), 3.0], [Vector3(-10, 0, 20), Vector3(-50, 0, 40), 2.5]]

static func _layout_bunker(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos = Vector3(0, 0, -16)
	z.poi = {"command": Vector3(17, 0, -17), "rally": Vector3(0, 0, 6)}

# ------------------------------------------------------------------ heights

static func _road_dist(ctx: Dictionary, x: float, zz: float) -> float:
	var best: float = 1e9
	for r: Array in ctx["roads"]:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var ab: Vector2 = Vector2(b.x - a.x, b.z - a.z)
		var ap: Vector2 = Vector2(x - a.x, zz - a.z)
		var t: float = clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d: float = (ap - ab * t).length() - float(r[2])
		best = minf(best, d)
	return best

static func _raw_height(z: PlanetZone, x: float, zz: float) -> float:
	match z.biome:
		"desert":
			var d: float = _n1.get_noise_2d(x * 0.011, zz * 0.011) * 5.5
			d += absf(_n2.get_noise_2d(x * 0.02 + 40.0, zz * 0.008)) * 3.5
			d += _n2.get_noise_2d(x * 0.06, zz * 0.06) * 0.35
			return d + 1.5
		"forest":
			var f: float = _n1.get_noise_2d(x * 0.009, zz * 0.009) * 6.0 + _n2.get_noise_2d(x * 0.03, zz * 0.03) * 1.2 + 2.0
			var lake: Vector3 = z.poi["lake"]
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
			z.solid[cy * z.n + cx] = 1 if blocked else 0

# ------------------------------------------------------------------ terrain mesh

static func _splat(z: PlanetZone, ctx: Dictionary, x: float, zz: float, h: float, slope: float) -> Color:
	var road: float = 1.0 - smoothstep(-0.5, 2.5, _road_dist(ctx, x, zz))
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
			c = Color(1.0, packed, rock, road * 0.7)
		"forest":
			var floor_w: float = smoothstep(0.45, 0.75, nz) * 0.9
			var rock2: float = smoothstep(0.35, 0.6, slope)
			var shore: float = 1.0 - smoothstep(z.water_level, z.water_level + 1.6, h)
			c = Color(1.0, floor_w + shore, rock2, maxf(road * 1.3, flat_w * 0.55))
		"volcanic":
			var vr: float = smoothstep(0.4, 0.7, nz) + smoothstep(0.3, 0.55, slope)
			var lava_near: float = 1.0 - smoothstep(z.water_level, z.water_level + 2.5, h)
			c = Color(1.0, vr, lava_near * 2.0, maxf(road, flat_w * 0.5))
		"storm":
			var grey: float = smoothstep(0.3, 0.55, slope) + smoothstep(0.5, 0.8, nz2) * 0.6
			var snow: float = smoothstep(0.55, 0.8, nz) * smoothstep(1.5, 3.5, h) * (1.0 - smoothstep(0.2, 0.4, slope)) * 1.5
			var moss: float = smoothstep(0.55, 0.85, 1.0 - nz) * (1.0 - smoothstep(0.15, 0.35, slope)) * 0.9
			c = Color(1.0, grey + road * 0.8, snow, moss)
		"bunker":
			c = Color(1, 0, 0, 0)
	var sum: float = c.r + c.g + c.b + c.a
	return Color(c.r / sum, c.g / sum, c.b / sum, c.a / sum)

static func _build_mesh(z: PlanetZone, ctx: Dictionary) -> void:
	var w: int = z.n + 1
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	verts.resize(w * w)
	norms.resize(w * w)
	cols.resize(w * w)
	for iz: int in w:
		for ix: int in w:
			var x: float = float(ix) * PlanetZone.CELL - z.half
			var zz: float = float(iz) * PlanetZone.CELL - z.half
			var i: int = iz * w + ix
			var h: float = z.heights[i]
			var hl: float = z.heights[iz * w + maxi(ix - 1, 0)]
			var hr: float = z.heights[iz * w + mini(ix + 1, z.n)]
			var hd: float = z.heights[maxi(iz - 1, 0) * w + ix]
			var hu: float = z.heights[mini(iz + 1, z.n) * w + ix]
			var nrm: Vector3 = Vector3(hl - hr, 2.0 * PlanetZone.CELL, hd - hu).normalized()
			verts[i] = Vector3(x, h, zz)
			norms[i] = nrm
			cols[i] = _splat(z, ctx, x, zz, h, 1.0 - nrm.y)
	idx.resize(z.n * z.n * 6)
	var k: int = 0
	for iz: int in z.n:
		for ix: int in z.n:
			var a: int = iz * w + ix
			idx[k] = a; idx[k + 1] = a + 1; idx[k + 2] = a + w
			idx[k + 3] = a + 1; idx[k + 4] = a + w + 1; idx[k + 5] = a + w
			k += 6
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
	mi.name = "Terrain"
	var sm: ShaderMaterial = ShaderMaterial.new()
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
	mi.material_override = sm
	z.add_child(mi)
	z.terrain_mi = mi
	# water / lava plane
	if z.water_level > -100.0:
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(z.size + 400.0, z.size + 400.0)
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
				wm.set_shader_parameter("wave_amp", 2.2)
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
		if add_resource(z, kind, variant, p, amount) != null:
			placed += 1

static func _populate_desert(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.pyramid(z, z.snap(z.poi["pyramid"]))
	Decor.nagada(z, z.snap(z.poi["nagada"]))
	Decor.cartouche(z, z.snap(z.poi["cartouche"]))
	Decor.obelisks(z, z.gate_pos)
	for k: String in ["naq1", "naq2", "naq3", "naq4"]:
		scatter(z, ctx, "naquadah", "crystal", z.poi[k], 8.0, 6, 500.0)
	scatter(z, ctx, "supplies", "grove", Vector3(36, 0, -30), 10.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", Vector3(-70, 0, 0), 9.0, 6, 260.0)
	scatter(z, ctx, "supplies", "cache", Vector3(-20, 0, -84), 5.0, 3, 200.0)
	scatter(z, ctx, "supplies", "grove", Vector3(60, 0, 96), 10.0, 6, 260.0)
	scatter(z, ctx, "materials", "palm", Vector3(42, 0, -24), 16.0, 14, 70.0)
	scatter(z, ctx, "materials", "palm", Vector3(-74, 0, 6), 14.0, 12, 70.0)
	scatter(z, ctx, "materials", "palm", Vector3(64, 0, 100), 14.0, 12, 70.0)
	for i: int in 16:
		var c: Vector3 = Vector3(rng.randf_range(-130, 130), 0, rng.randf_range(-130, 130))
		if c.distance_to(z.poi["nagada"]) < 44.0 or c.distance_to(z.poi["pyramid"]) < 50.0 or c.distance_to(z.gate_pos) < 30.0:
			continue
		scatter(z, ctx, "materials", "rock_sand", c, 7.0, rng.randi_range(3, 6), 260.0)
	scatter(z, ctx, "materials", "rock_sand", Vector3(-44, 0, -76), 7.0, 5, 260.0)
	scatter(z, ctx, "materials", "rock_sand", Vector3(34, 0, -92), 6.0, 4, 260.0)
	Decor.scatter_props(z, ctx, "desert")

static func _populate_forest(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.jaffa_village(z, z.snap(z.poi["village"]))
	Decor.temple_avenue(z, z.gate_pos)
	scatter(z, ctx, "naquadah", "crystal", z.poi["naq1"], 7.0, 5, 450.0)
	scatter(z, ctx, "naquadah", "crystal", z.poi["naq2"], 7.0, 5, 450.0)
	scatter(z, ctx, "supplies", "grove", Vector3(-30, 0, -112), 9.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", Vector3(34, 0, -116), 9.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", Vector3(-20, 0, 60), 10.0, 7, 260.0)
	scatter(z, ctx, "supplies", "grove", Vector3(50, 0, 20), 9.0, 6, 260.0)
	# forest belts: dense tree clusters everywhere except the cleared base and roads
	for i: int in 70:
		var c: Vector3 = Vector3(rng.randf_range(-138, 138), 0, rng.randf_range(-138, 138))
		var in_base: bool = Vector2(c.x, c.z + 84.0).length() < 70.0
		if in_base or c.distance_to(z.poi["lake"]) < 44.0 or c.distance_to(z.poi["village"]) < 30.0 or c.distance_to(z.poi["fob"]) < 26.0:
			continue
		if _road_dist(ctx, c.x, c.z) < 9.0:
			continue
		scatter(z, ctx, "materials", "pine", c, rng.randf_range(8.0, 13.0), rng.randi_range(7, 13), 80.0)
	scatter(z, ctx, "materials", "pine", Vector3(-84, 0, -70), 10.0, 14, 80.0)
	scatter(z, ctx, "materials", "pine", Vector3(84, 0, -70), 10.0, 14, 80.0)
	scatter(z, ctx, "materials", "rock_grey", Vector3(-30, 0, 20), 7.0, 5, 260.0)
	scatter(z, ctx, "materials", "rock_grey", Vector3(40, 0, 70), 7.0, 5, 260.0)
	scatter(z, ctx, "materials", "rock_grey", Vector3(110, 0, -40), 7.0, 5, 260.0)
	Decor.scatter_props(z, ctx, "forest")

static func _populate_volcanic(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.tollan_ruins(z, z.snap(z.poi["city"]))
	for k: String in ["naq1", "naq2", "naq3"]:
		scatter(z, ctx, "naquadah", "crystal", z.poi[k], 7.0, 6, 500.0)
	scatter(z, ctx, "supplies", "cache", Vector3(-62, 0, -30), 8.0, 6, 220.0)
	scatter(z, ctx, "supplies", "cache", Vector3(24, 0, -30), 6.0, 5, 220.0)
	scatter(z, ctx, "supplies", "cache", Vector3(-20, 0, 60), 7.0, 5, 220.0)
	for i: int in 22:
		var c: Vector3 = Vector3(rng.randf_range(-98, 98), 0, rng.randf_range(-98, 98))
		if c.distance_to(z.poi["outpost"]) < 34.0 or c.distance_to(z.gate_pos) < 26.0:
			continue
		if rng.randf() < 0.5:
			scatter(z, ctx, "materials", "rock_basalt", c, 7.0, rng.randi_range(3, 6), 260.0)
		else:
			scatter(z, ctx, "materials", "dead_tree", c, 9.0, rng.randi_range(5, 9), 70.0)
	scatter(z, ctx, "materials", "rock_basalt", Vector3(-30, 0, -66), 6.0, 5, 260.0)
	scatter(z, ctx, "materials", "dead_tree", Vector3(28, 0, -72), 8.0, 8, 70.0)
	Decor.scatter_props(z, ctx, "volcanic")

static func _populate_storm(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	Decor.heliopolis_ruins(z, z.snap(z.poi["ruins"]))
	for k: String in ["naq1", "naq2", "naq3"]:
		scatter(z, ctx, "naquadah", "crystal", z.poi[k], 8.0, 7, 600.0)
	scatter(z, ctx, "supplies", "grove_kelp", Vector3(40, 0, -30), 9.0, 7, 300.0)
	scatter(z, ctx, "supplies", "grove_kelp", Vector3(-40, 0, 0), 9.0, 7, 300.0)
	scatter(z, ctx, "supplies", "grove_kelp", Vector3(0, 0, 50), 9.0, 7, 300.0)
	for i: int in 24:
		var c: Vector3 = Vector3(rng.randf_range(-98, 98), 0, rng.randf_range(-98, 98))
		if c.distance_to(z.poi["ruins"]) < 28.0 or c.distance_to(z.gate_pos) < 26.0:
			continue
		if rng.randf() < 0.6:
			scatter(z, ctx, "materials", "rock_slate", c, 7.0, rng.randi_range(4, 7), 300.0)
		else:
			scatter(z, ctx, "materials", "dead_tree", c, 8.0, rng.randi_range(5, 8), 80.0)
	scatter(z, ctx, "materials", "rock_slate", Vector3(-26, 0, -46), 6.0, 5, 300.0)
	Decor.scatter_props(z, ctx, "storm")

static func _populate_bunker(z: PlanetZone, ctx: Dictionary) -> void:
	var rng: RandomNumberGenerator = ctx["rng"]
	# rock walls: 4 m blocks everywhere outside the starting 52 x 52 m floor
	for bz: int in range(-14, 14):
		for bx: int in range(-14, 14):
			var cx: float = float(bx) * 4.0 + 2.0
			var cz: float = float(bz) * 4.0 + 2.0
			if absf(cx) < 26.0 and absf(cz) < 26.0:
				continue
			add_resource(z, "materials", "wall", Vector3(cx, 0, cz), 110.0, true)
	Decor.gate_room(z)

# ------------------------------------------------------------------ environments

static func make_env(biome: String) -> Dictionary:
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
			e.adjustment_saturation = 1.12
			e.adjustment_contrast = 1.06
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
			e.adjustment_saturation = 1.18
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
		"bunker":
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color(0.008, 0.009, 0.012)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.62, 0.64, 0.68)
			e.ambient_light_energy = 0.9
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			e.fog_light_color = Color(0.1, 0.12, 0.15)
			e.fog_density = 0.0003
			e.volumetric_fog_enabled = false
			e.volumetric_fog_density = 0.0
			e.volumetric_fog_albedo = Color(0.7, 0.8, 0.9)
			e.volumetric_fog_length = 120.0
			e.adjustment_contrast = 1.06
			p["sun_rot"] = Vector3(-70, 20, 0)
			p["sun_color"] = Color(0.95, 0.97, 1.0)
			p["sun_energy"] = 1.5
			p["shadow"] = true
	return p
