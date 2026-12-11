class_name ResourceNode
extends Node3D
## A gatherable node: tree, rock, naquadah vein, supply grove/cache or an Earth rock wall.

var zone: PlanetZone
var kind: String = "materials"
var variant: String = "rock"
var amount: float = 100.0
var max_amount: float = 100.0
var radius: float = 1.0
var cells: Array = []
var alive: bool = true
var seen: bool = true
var is_resource: bool = true
var vis: Node3D

func setup(z: PlanetZone, k: String, v: String, p: Vector3, amt: float) -> void:
	zone = z
	kind = k
	variant = v
	amount = amt
	max_amount = amt
	position = p
	if variant == "wall":
		radius = 2.4
		position.y = 0.0
		for o: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
			cells.append(z.cell_of(p + o))
	else:
		radius = 1.0
		cells = [z.cell_of(p)]
	z.set_occ_raw(cells, true)
	z.resources.append(self)
	if not GameState.headless:
		_build_visual()

func take(n: float) -> float:
	if not alive:
		return 0.0
	var got: float = minf(n, amount)
	amount -= got
	if amount <= 0.01:
		deplete()
	return got

func deplete() -> void:
	if not alive:
		return
	alive = false
	zone.set_occ(cells, false)
	zone.resources.erase(self)
	if variant == "wall":
		zone.on_wall_removed(self)
	if not GameState.headless and zone.active:
		FX.dust(zone, position + Vector3(0, 1.0, 0), 2.5 if variant == "wall" else 1.2, Color(0.5, 0.45, 0.4))
	queue_free()

func _build_visual() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector2(position.x, position.z)) + hash(zone.id)
	vis = Node3D.new()
	add_child(vis)
	vis.rotation.y = rng.randf() * TAU
	var s: float = rng.randf_range(0.85, 1.25)
	match variant:
		"wall":
			vis.rotation.y = 0.0
			var h: float = rng.randf_range(5.2, 6.4)
			Kit.box(vis, Vector3(4.0, h, 4.0), Vector3(0, h * 0.5 - 0.2, 0), Kit.tmat("wall_rock", "rock_cave", Color(0.62, 0.58, 0.55), 0.16))
		"pine":
			var bark: Material = Kit.mat("bark", Color(0.26, 0.17, 0.1), 0.95)
			var leaf: Material = Kit.mat("pine_leaf%d" % rng.randi_range(0, 2), [Color(0.1, 0.3, 0.14), Color(0.13, 0.36, 0.16), Color(0.08, 0.26, 0.17)][rng.randi_range(0, 2)], 0.9)
			Kit.cyl(vis, 0.28 * s, 2.6 * s, Vector3(0, 1.3 * s, 0), bark, 7, 0.8)
			Kit.cyl(vis, 2.1 * s, 3.2 * s, Vector3(0, 3.4 * s, 0), leaf, 7, 0.0)
			Kit.cyl(vis, 1.6 * s, 2.8 * s, Vector3(0, 5.0 * s, 0), leaf, 7, 0.0)
			Kit.cyl(vis, 1.05 * s, 2.4 * s, Vector3(0, 6.5 * s, 0), leaf, 7, 0.0)
		"palm":
			var pbark: Material = Kit.mat("palm_bark", Color(0.45, 0.33, 0.2), 0.9)
			var frond: Material = Kit.mat("palm_frond", Color(0.25, 0.42, 0.14), 0.8)
			Kit.cyl(vis, 0.24, 2.6 * s, Vector3(0.0, 1.3 * s, 0), pbark, 7, 0.8, Vector3(0, 0, -6))
			Kit.cyl(vis, 0.19, 2.6 * s, Vector3(0.38 * s, 3.7 * s, 0), pbark, 7, 0.8, Vector3(0, 0, -12))
			var top: Vector3 = Vector3(0.65 * s, 5.0 * s, 0)
			for i: int in 7:
				var a: float = float(i) * TAU / 7.0
				var f: MeshInstance3D = Kit.sphere(vis, 1.0, top + Vector3(cos(a) * 1.3, -0.25, sin(a) * 1.3), frond, Vector3(1.5 * s, 0.12, 0.42))
				f.rotation = Vector3(0, -a, deg_to_rad(-22))
			Kit.sphere(vis, 0.3, top, Kit.mat("coconut", Color(0.3, 0.2, 0.1), 0.8))
		"dead_tree":
			var dbark: Material = Kit.mat("dead_bark", Color(0.16, 0.13, 0.12), 0.95)
			Kit.cyl(vis, 0.26 * s, 3.4 * s, Vector3(0, 1.7 * s, 0), dbark, 6, 0.5)
			Kit.cyl(vis, 0.1 * s, 2.0 * s, Vector3(0.6 * s, 3.2 * s, 0), dbark, 5, 0.3, Vector3(0, 0, -50))
			Kit.cyl(vis, 0.09 * s, 1.7 * s, Vector3(-0.5 * s, 3.8 * s, 0.2), dbark, 5, 0.3, Vector3(20, 0, 45))
			Kit.cyl(vis, 0.07 * s, 1.3 * s, Vector3(0.1, 4.4 * s, -0.4 * s), dbark, 5, 0.3, Vector3(-40, 0, 10))
		"rock_sand", "rock_grey", "rock_basalt", "rock_slate":
			var rm: Material
			match variant:
				"rock_sand": rm = Kit.tmat("rk_sand", "sandstone", Color(1.0, 0.86, 0.7), 0.3)
				"rock_grey": rm = Kit.tmat("rk_grey", "rock_grey", Color(0.9, 0.9, 0.9), 0.3)
				"rock_basalt": rm = Kit.tmat("rk_basalt", "volcanic_rock", Color(0.75, 0.68, 0.66), 0.3)
				_: rm = Kit.tmat("rk_slate", "rock_wet_dark", Color(1.5, 1.7, 1.9), 0.3)
			for i: int in 3:
				var rs: float = rng.randf_range(0.7, 1.3) * s
				var m: MeshInstance3D = Kit.cyl(vis, 0.95 * rs, 1.5 * rs, Vector3(rng.randf_range(-0.55, 0.55), 0.55 * rs, rng.randf_range(-0.55, 0.55)), rm, rng.randi_range(5, 7), rng.randf_range(0.45, 0.75))
				m.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
		"crystal":
			var cm: Material = Kit.mat("naq_crystal", Color(0.1, 0.13, 0.18), 0.22, 0.85, Color(0.2, 0.9, 0.75), 0.5)
			var base_m: Material = Kit.tmat("naq_base", "volcanic_rock", Color(0.55, 0.55, 0.6), 0.35)
			Kit.cyl(vis, 1.0 * s, 0.6, Vector3(0, 0.2, 0), base_m, 6, 0.7)
			for i: int in 5:
				var hgt: float = rng.randf_range(1.1, 2.4) * s
				var c: MeshInstance3D = Kit.cyl(vis, rng.randf_range(0.22, 0.36), hgt, Vector3(rng.randf_range(-0.6, 0.6), hgt * 0.45, rng.randf_range(-0.6, 0.6)), cm, 6, 0.25)
				c.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
			var gl: OmniLight3D = Kit.omni(vis, Vector3(0, 1.2, 0), Color(0.3, 1.0, 0.85), 0.5, 4.0)
		"grove", "grove_kelp":
			var kelp: bool = variant == "grove_kelp"
			var lm: Material = Kit.mat("kelp_leaf", Color(0.12, 0.42, 0.4), 0.6) if kelp else Kit.mat("bush_leaf", Color(0.22, 0.4, 0.12), 0.85)
			var fm: Material = Kit.mat("kelp_fruit", Color(0.75, 0.9, 0.5), 0.4, 0.0, Color(0.6, 0.9, 0.4), 0.6) if kelp else Kit.mat("bush_fruit", Color(0.85, 0.3, 0.12), 0.5)
			for i: int in 3:
				var bp: Vector3 = Vector3(rng.randf_range(-0.5, 0.5), 0.5 * s, rng.randf_range(-0.5, 0.5))
				Kit.sphere(vis, rng.randf_range(0.55, 0.8) * s, bp, lm, Vector3(1.0, 0.8, 1.0))
				for j: int in 3:
					Kit.sphere(vis, 0.13, bp + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.1, 0.5), rng.randf_range(-0.5, 0.5)) * s, fm)
		"cache":
			var wood: Material = Kit.mat("crate_wood", Color(0.42, 0.36, 0.2), 0.85)
			var olive: Material = Kit.mat("crate_olive", Color(0.28, 0.33, 0.2), 0.8)
			Kit.box(vis, Vector3(1.1, 0.8, 0.8), Vector3(0, 0.4, 0), olive)
			Kit.box(vis, Vector3(0.7, 0.7, 0.7), Vector3(0.15, 1.15, 0.0), wood, Vector3(0, 25, 0))
			Kit.box(vis, Vector3(0.6, 0.5, 0.6), Vector3(-0.75, 0.25, 0.45), wood, Vector3(0, -15, 0))
			Kit.box(vis, Vector3(1.12, 0.08, 0.82), Vector3(0, 0.6, 0), Kit.mat("crate_band", Color(0.75, 0.65, 0.2), 0.6))
