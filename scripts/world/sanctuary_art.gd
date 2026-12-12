extends RefCounted
## Landmark models only. All footprints, resources and deterministic placement live in NewWorlds.
const Detail = preload("res://scripts/world/static_detail.gd")
const UP := Vector3.UP
const FACE := Vector3(90, 0, 0)
const SIDES := [-1.0, 1.0]

static func _at(n: Node3D, p: Vector3, yaw: float = 0.0) -> Node3D:
	var pivot := Node3D.new()
	n.add_child(pivot)
	pivot.position = p
	pivot.rotation.y = yaw
	return pivot

static func _finish(n: Node3D) -> void:
	Detail.flatten(n)
	Detail.batch(n)

static func _rad(a: float, r: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)

static func _rod(n: Node3D, a: Vector3, b: Vector3, radius: float, m: Material, taper: float = 1.0) -> void:
	var rod := Kit.cyl(n, radius, a.distance_to(b), (a + b) * 0.5, m, 8, taper)
	rod.quaternion = Quaternion(UP, a.direction_to(b))

static func _bronze() -> Material:
	return Kit.tmat("sanct_bronze", "metal_plates", Color("#b88653"), 0.33, 0.56, 0.72)

static func _basalt() -> Material:
	return Kit.tmat("sanct_basalt", "rock_grey", Color("#4c5160"), 0.29, 0.18)

static func _sun() -> Material:
	return Kit.mat("sanct_sun", Color("#fff1bb"), 0.28, 0.25, Color("#ffae42"), 2.25)

static func _ice() -> Material:
	return Kit.mat("sanct_ice", Color("#7adaff"), 0.22, 0.25, Color("#54c8ff"), 2.0)

## Cimmeria. Two rune stones carry a silver hammer in a bronze bearing over an open aisle.
static func hammer(z: PlanetZone, p: Vector3) -> void:
	var n := Decor._node(z, p)
	var slate := Kit.tmat("sanct_norse", "rock_grey", Color("#aeb4b9"), 0.18)
	var dark := _basalt()
	var rim := _bronze()
	var blue := _ice()
	var silver := Kit.tmat("sanct_steel", "metal_plates", Color("#d7e2ed"), 0.32, 0.4)
	Kit.cyl(n, 5.8, 0.25, UP * -0.07, slate, 40)
	Kit.cyl(n, 4.7, 0.16, UP * 0.02, dark, 40)
	for radius: float in [1.1, 1.64, 4.03, 4.58]:
		Kit.torus(n, radius, radius + 0.094, UP * 0.105, blue if radius < 1.5 else rim)
	for i: int in 32:
		var a := TAU * i / 32.0
		Kit.box(n, Vector3(0.09, 0.06, 0.38), _rad(a, 4.35, 0.113), blue if i % 4 == 0 else silver, Vector3(0, rad_to_deg(a), 0))
	Kit.cyl(n, 0.86, 0.09, UP * 0.11, blue, 12)
	for s: float in SIDES:
		var g := _at(n, Vector3(s * 2.6, 0, 0))
		Kit.pyramid(g, 2.2, 1.5, 2.35, UP * 0.68, slate, 0.79)
		Kit.pyramid(g, 1.72, 5.35, 1.75, UP * 3.91, slate, 0.69)
		for y: float in [1.31, 1.65, 6.0, 6.34]:
			var r := 1.86 if y < 2.0 else 1.5
			Kit.box(g, Vector3(r, 0.21, r), UP * y, rim)
		for face: float in SIDES:
			var plate := _at(g, Vector3(0, 3.9, 0.75 * face), PI if face < 0.0 else 0.0)
			plate.rotation.x = -0.052
			Kit.box(plate, Vector3(0.75, 4.3, 0.14), Vector3.ZERO, dark)
			for i: int in 4:
				var mark := _at(plate, Vector3(0, i - 1.52, 0.08))
				_rod(mark, UP * -0.38, UP * 0.38, 0.04, blue)
				for x: float in SIDES:
					_rod(mark, UP * (0.3 if i % 2 else -0.12), Vector3(x * 0.27, x * 0.16, 0), 0.042, blue)
		Kit.pyramid(g, 1.7, 1.2, 1.9, UP * 7.21, slate, 0.28)
		Kit.cyl(g, 0.29, 0.67, UP * 7.96, blue, 6, 0.06)
	Kit.box(n, Vector3(7.78, 0.78, 1.88), UP * 6.73, slate)
	Kit.box(n, Vector3(7.99, 0.19, 2.02), UP * 6.33, rim)
	Kit.cyl(n, 2.09, 1.93, UP * 7.34, dark, 24, 1.0, FACE)
	for s: float in SIDES:
		var g := _at(n, Vector3(0, 7.34, s), PI if s < 0.0 else 0.0)
		Kit.torus(g, 1.84, 2.18, Vector3.ZERO, rim, FACE)
		Kit.torus(g, 1.63, 1.73, Vector3.ZERO, blue, FACE)
		Kit.box(g, Vector3(0.46, 1.78, 0.45), UP * -0.34, silver)
		Kit.box(g, Vector3(2.14, 0.74, 0.44), UP * 0.61, silver)
		for x: float in SIDES:
			Kit.box(g, Vector3(0.3, 1.0, 0.53), Vector3(x, 0.55, 0), rim)
		Kit.box(g, Vector3(0.65, 0.26, 0.53), UP * -1.09, rim)
		Kit.box(g, Vector3(0.34, 0.34, 0.12), Vector3(0, 0.61, 0.26), blue, Vector3(0, 0, 45))
	Kit.omni(n, Vector3(0, 2.75, 1.9), Color("#73cbff"), 1.8, 13.0)
	_finish(n)

static func village(z: PlanetZone, p: Vector3, houses: Array) -> void:
	var n := Decor._node(z, p)
	var beam := Kit.tmat("sanct_beams", "canvas", Color("#562e1d"), 0.42)
	var cedar := Kit.tmat("sanct_cedar", "canvas", Color("#ac7544"), 0.35)
	var sod := ShaderMaterial.new()
	sod.shader = preload("res://shaders/cimmerian_turf.gdshader")
	sod.set_shader_parameter("grass", Kit.tex("grass", "albedo"))
	sod.set_shader_parameter("snow", Kit.tex("snow", "albedo"))
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://shaders/cimmerian_smoke.gdshader")
	var plume := QuadMesh.new()
	plume.size = Vector2(5.4, 5.2)
	var night := _basalt()
	var hearth := Vector3(2, 0, 2)
	var path := Kit.tmat("sanct_flagstone", "rock_grey", Color("#988f83"), 0.28)
	for h: Array in houses:
		var g := _at(n, h[0], deg_to_rad(float(h[1])))
		var door := g.position + g.basis.z * signf(g.basis.z.dot(hearth - g.position)) * 4.61
		var count := int(door.distance_to(hearth) / 1.13)
		for j: int in range(1, count):
			var slab := door.lerp(hearth, float(j) / count)
			slab += g.basis.x * sin(j * 3.33) * 0.21
			var tile := Kit.cyl(n, 0.77, 0.17, slab - UP * 0.046, path, 6)
			tile.rotation.y = j * 0.77
		Kit.box(g, Vector3(5.3, 0.54, 9.0), UP * 0.19, night)
		Kit.box(g, Vector3(4.95, 2.8, 8.7), UP * 1.86, cedar)
		Kit.box(g, Vector3(3.42, 3.42, 8.73), UP * 3.0, beam, Vector3(0, 0, 45))
		for s: float in SIDES:
			for i: int in 6:
				var t := i * 1.67 - 4.17
				Kit.box(g, Vector3(0.24, 2.74, 0.24), Vector3(s * 2.56, 1.56, t), beam)
				if i < 5:
					Kit.box(g, Vector3(0.15, 0.67, 1.02), Vector3(s * 2.48, 1.7, t + 0.82), beam)
					Kit.box(g, Vector3(0.15, 0.43, 0.73), Vector3(s * 2.5, 1.7, t + 0.82), _sun())
			var slope := Vector3(0, 0, -45.0 * s)
			Kit.box(g, Vector3(4.5, 0.44, 9.78), Vector3(s * 1.51, 4, 0), sod, slope)
			Kit.box(g, Vector3(0.29, 0.42, 10.15), Vector3(s * 3.14, 2.44, 0), beam)
			for t: float in [-4.94, -2.45, 0.0, 2.45, 4.94]:
				Kit.box(g, Vector3(5.2 if absf(t) > 4.0 else 4.59, 0.56, 0.21), Vector3(s * 1.42, 4.07, t), beam, slope)
			for t: float in SIDES:
				_rod(g, Vector3(s * 0.09, 5.61, t * 4.92), Vector3(s * 0.93, 6.59, t * 5.23), 0.19, cedar, 0.55)
				Kit.sphere(g, 0.19, Vector3(s * 0.93, 6.59, t * 5.23), _bronze())
			var facade := _at(g, Vector3(0, 0, s * 4.41), PI if s < 0.0 else 0.0)
			for flank: float in SIDES:
				Kit.box(facade, Vector3(0.22, 2.7, 0.29), Vector3(flank * 2.18, 1.48, 0), beam)
				for row: int in 3:
					Kit.box(facade, Vector3(1.5, 0.085, 0.09), Vector3(flank * 1.5, 0.84 + row * 0.6, 0), beam)
				Kit.cyl(facade, 0.52, 0.18, Vector3(flank * 1.51, 1.78, 0.15), _bronze(), 12, 1.0, FACE)
				Kit.cyl(facade, 0.42, 0.2, Vector3(flank * 1.51, 1.78, 0.16), night, 12, 1.0, FACE)
				Kit.sphere(facade, 0.14, Vector3(flank * 1.51, 1.78, 0.23), _bronze())
			Kit.box(facade, Vector3(5.2, 0.28, 0.31), UP * 2.8, beam)
			Kit.box(facade, Vector3(1.6, 2.35, 0.34), UP * 1.21, beam)
			Kit.box(facade, Vector3(1.1, 2.1, 0.37), UP * 1.07, night)
			Kit.cyl(facade, 0.67, 0.23, UP * 3.71, _bronze(), 14, 1.0, FACE)
			Kit.cyl(facade, 0.49, 0.31, UP * 3.71, night, 14, 1.0, FACE)
			Kit.cyl(facade, 0.21, 0.44, UP * 3.71, _sun(), 8, 1.0, FACE)
			Kit.box(facade, Vector3(2.1, 0.23, 0.79), UP * 0.13, night)
		Kit.box(g, Vector3(0.45, 0.41, 10.28), UP * 5.66, beam)
		Kit.pyramid(g, 0.97, 2.38, 0.97, Vector3(-0.7, 5.5, -2), night, 0.72)
		Kit.box(g, Vector3(0.94, 0.27, 0.94), Vector3(-0.7, 6.64, -2), _bronze())
		var steam := Kit._mi(g, plume, smoke, Vector3(-0.7, 9.27, -2), Vector3.ONE, Vector3.ZERO)
		steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steam.extra_cull_margin = 4.0
	# Stacked timber and a drying rack by the common fire.
	var catch := Kit.mat("sanct_catch", Color("#96adbd"), 0.49, 0.41)
	for s: float in SIDES:
		var rack := _at(n, Vector3(9 * s, 0, 4), -s * 0.99)
		for side: float in SIDES:
			Kit.cyl(rack, 0.13, 2.54, Vector3(1.82 * side, 1.22, 0), beam, 8)
		Kit.cyl(rack, 0.13, 4.17, UP * 2.23, cedar, 8, 1.0, Vector3(0, 0, 90))
		for i: int in 7:
			var trout := Vector3(-1.46 + i * 0.48, 1.64 + sin(i * 2.3) * 0.14, 0)
			_rod(rack, trout, Vector3(trout.x, 2.27, 0), 0.037, beam)
			Kit.sphere(rack, 0.18, trout, catch, Vector3(1, 2.18, 0.63))
			Kit.cyl(rack, 0.041, 0.22, trout + UP * 0.42, catch, 5, 5.0)
		for i: int in 6:
			var y := 0.23 if i < 3 else (0.56 if i < 5 else 0.89)
			var x := (i % 3) * 0.41 - (0.41 if i < 3 else (0.20 if i < 5 else 0.82))
			Kit.cyl(rack, 0.21, 2.65, Vector3(x, y, 2.13), cedar, 8, 1.0, FACE)
	# Split-rail fence with an opening towards the road.
	for i: int in 21:
		var a := PI * 0.15 + PI * 1.1 * i / 21.0
		var b := a + PI * 1.1 / 21.0
		Kit.cyl(n, 0.18, 1.63, _rad(a, 20, 0.77), beam, 6, 0.66)
		for y: float in [0.52, 1.15]:
			_rod(n, _rad(a, 20, y), _rad(b, 20, y), 0.12, cedar)
	var fire := _at(n, hearth)
	for i: int in 12:
		Kit.sphere(fire, 0.36, _rad(i * TAU / 12, 1.17, 0.12), night)
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://shaders/dynasty_hearth.gdshader")
	for i: int in 5:
		Kit.cyl(fire, 0.42, 1.35 + i * 0.17, _rad(i * TAU / 5, 0.39, 0.78), flame, 8, 0.02)
	Kit.omni(fire, UP * 2, Color("#ff8838"), 3.5, 12.0)
	_finish(n)

## Nox. The same six-pointed leaf motif appears on the ground, in the canopy
## and, for a few seconds at a time, on the drifting city over the lake.
static func _petal(st: SurfaceTool, p: Vector3, a: float, r: float, h: float, tint: Color) -> void:
	var shoulder := p + _rad(a, r * 0.56, h * 0.46 + r * 0.18)
	var span := _rad(a + PI * 0.5, r * 0.21, 0)
	var tip := p + _rad(a, r, h)
	var mid := shoulder + UP * r * 0.115
	var points := [p, shoulder - span, mid, shoulder + span, tip]
	var uv := [Vector2(0, 0.5), Vector2(0.56, 0), Vector2(0.56, 0.5), Vector2(0.56, 1), Vector2(1, 0.5)]
	st.set_color(tint)
	for j: int in [0, 1, 2, 0, 2, 3, 1, 4, 2, 2, 4, 3]:
		st.set_uv(uv[j])
		st.add_vertex(points[j])

static func _whorl(st: SurfaceTool, p: Vector3, phase: float, radius: float, count: int) -> void:
	for j: int in count:
		var a := phase + j * 2.39996
		var t := float(j) / count
		var color := Color("#246355").lerp(Color("#c5d86b"), t) if sin(a * 5.8) > 0.0 else Color("#114c4b").lerp(Color("#76ddad"), t)
		_petal(st, p, a, radius * (1.1 - t * 0.59 + sin(a * 7.7) * 0.14), radius * (t * 1.18 - 0.6), color.srgb_to_linear())

static func _leaves(n: Node3D, st: SurfaceTool) -> void:
	st.generate_normals()
	var foliage := MeshInstance3D.new()
	foliage.mesh = st.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/nox_foliage.gdshader")
	foliage.material_override = paint
	foliage.extra_cull_margin = 0.3
	foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	n.add_child(foliage)

static func _arbor(n: Node3D, i: int, st: SurfaceTool, base: Vector3) -> void:
	var bark := Kit.tmat("sanct_wood", "rock_wet_dark", Color(1.52, 1.06, 0.82), 0.3)
	var vine := Kit.mat("sanct_vine", Color("#577432"))
	var lumen := Kit.mat("sanct_fruit", Color("#ceffe0"), 0.27, 0.0, Color("#58ffc4"), 2.0)
	var h := 16.0 + float(i % 4) * 3.0
	var bend := base + _rad(i * 1.2, 0.67, h * 0.36)
	var fork := base + _rad(i * 1.2 + 2.3, 0.83, h * 0.64)
	var peak := base + _rad(i * 1.2 + 4.0, 0.7, h * 0.92)
	_rod(n, base - UP * 0.23, bend, 1.53, bark, 0.72)
	_rod(n, bend - UP * 0.3, fork, 1.17, bark, 0.66)
	_rod(n, fork - UP * 0.29, peak, 0.91, bark, 0.55)
	_whorl(st, peak, i, 4.6, 54)
	for k: int in 7:
		var a := k * 2.39996 + i
		var foot := base + _rad(a, 3.7, -0.2)
		_rod(n, base + _rad(a, 0.74, 3.2), foot, 0.67, bark, 0.18)
		_whorl(st, foot + UP * 0.28, a, 1.54, 14)
		var from := bend.lerp(fork, k / 6.0)
		var limb := from + _rad(a, 2.45, 2.6)
		var end := limb + _rad(a - 0.23, 2.6, 0.82 + sin(a * 4.7))
		_rod(n, from, limb, 0.57, bark, 0.66)
		_rod(n, limb - UP * 0.06, end, 0.4, bark, 0.36)
		_whorl(st, end, a, 3.36 + sin(a * 3.2) * 0.43, 42)
		for l: int in 3:
			var start := end + _rad(a + l * 1.5, l * 0.65, 0)
			var low := start - UP * (2.4 + sin(k * 3.8 + i + l * 0.82) * 1.9 + l)
			_rod(n, start, low, 0.054, vine, 0.65)
			var fruit := Kit.sphere(n, 0.19, low, lumen if l != 1 else _sun(), Vector3(0.74, 1.69, 0.74))
			fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func grove(z: PlanetZone, p: Vector3, trees: Array[Vector3]) -> void:
	var n := Decor._node(z, p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in trees.size():
		_arbor(n, i, st, trees[i])
	for i: int in 19:
		var a := i * 2.39996
		var r := 4.4 + sin(i * 6.72) * 1.6
		_whorl(st, _rad(a, r, 0.01), a, 1.13, 11)
		var bud := _rad(a, r, 0.78)
		for j: int in 6:
			_petal(st, bud, j * PI / 3.0, 0.54, 0.21, Color("#d789bd").srgb_to_linear())
		Kit.sphere(n, 0.12, bud + UP * 0.13, _sun())
	_leaves(n, st)
	Kit.omni(n, UP * 3, Color("#75ffce"), 1.35, 15.0)
	_finish(n)
	# Outlying plants around the gate echo the old forest, away from the ramp.
	var gate := Decor._node(z, z.gate_pos)
	var bed := SurfaceTool.new()
	bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in SIDES:
		var sapling := _at(gate, Vector3(s * 11, 0, -1.0))
		var size := 0.53 if s > 0.0 else 0.68
		var crown := SurfaceTool.new()
		crown.begin(Mesh.PRIMITIVE_TRIANGLES)
		_arbor(sapling, 1 if s > 0.0 else 0, crown, Vector3.ZERO)
		_leaves(sapling, crown)
		sapling.scale = Vector3.ONE * size
		_finish(sapling)
		for j: int in 22:
			var offset := Vector3(s * (9.3 + sin(j * 0.8) * 2.2), 0, j - 11)
			_whorl(bed, z.snap(z.gate_pos + offset) - z.gate_pos, j, 1.23 + 0.79 * sin(j * 1.5), 15)
	_leaves(gate, bed)
	_sky_city(z)

static func _sky_city(z: PlanetZone) -> void:
	var lake: Vector3 = z.poi["lake"]
	var n := Decor._node(z, Vector3(lake.x, z.water_level + 21.0, lake.z))
	var pearl := Kit.mat("sanct_pearl", Color("#d4dcb2"))
	var jade := Kit.mat("sanct_jade", Color("#3b716a"))
	var glass := Kit.mat("sanct_sylvan", Color("#458979"), 0.3, 0.3, Color("#38cdad"), 1.0)
	Kit.sphere(n, 12, Vector3.ZERO, jade, Vector3(1, 0.27, 1))
	Kit.torus(n, 10.8, 12.4, Vector3.ZERO, pearl)
	Kit.torus(n, 12.3, 12.6, Vector3.ZERO, glass)
	Kit.cyl(n, 0.55, 8.5, UP * -5.04, jade, 12, 13.0)
	Kit.cyl(n, 4.87, 12.0, UP * 6.9, jade, 12, 0.16)
	Kit.sphere(n, 2.71, UP * 7.4, glass, Vector3(1, 2.57, 1))
	for k: int in 6:
		var radius := 4.85 - k * 0.45
		Kit.torus(n, radius, radius + 0.28, UP * (4.6 + k * 1.42), pearl, Vector3.ZERO, 24)
	for i: int in 3:
		Kit.torus(n, 6.6 - i * 1.86, 6.92 - i * 1.86, UP * (-3.27 - i * 1.96), glass, Vector3.ZERO, 24)
	for j: int in 12:
		var a := TAU * j / 12
		var g := _at(n, Vector3.ZERO, a)
		var r := 11.0 if j % 2 else 8.0
		var pos := Vector3(0, 0, r)
		var h := 5.3 if j % 2 else 8.4 + sin(j * 3.7) * 1.5
		var pod := Kit.sphere(g, 2.26, pos, pearl, Vector3(1, 0.42, 2.6))
		pod.rotation.x = -0.18
		Kit.cyl(g, 1.62, h, pos + UP * h * 0.5, jade, 14, 0.42)
		for k: int in 4:
			var radius := 1.93 - k * 0.25
			Kit.cyl(g, radius, 0.27, pos + UP * (0.33 + h * (k + 1.0) / 5.2), glass if k % 2 else pearl, 14, 0.83)
		Kit.cyl(g, 1.09, 2.7, pos + UP * (h + 1.22), pearl, 12, 0.08)
		for s: float in SIDES:
			_rod(g, pos + Vector3(s * 1.49, 0, 0), pos + Vector3(s * 0.63, h, 0), 0.24, pearl, 0.57)
		Kit.cyl(g, 0.16, h, pos - UP * h * 0.5, jade, 8, 9.2)
		Kit.sphere(g, 0.36, pos - UP * h, glass)
		_rod(g, Vector3(0, -6.1, 1.3), Vector3(0, -2.4, r), 0.36, pearl)
		_rod(g, Vector3(0, 15.3, 0.24), Vector3(0, 7.26, 4.12), 0.17, pearl, 1.69)
		_rod(g, Vector3(0, 7.26, 4.12), Vector3(0, 2.8, r), 0.39, pearl)
	_finish(n)
	for part: MeshInstance3D in n.get_children():
		var m := part.material_override as StandardMaterial3D
		var veil := ShaderMaterial.new()
		veil.shader = preload("res://shaders/nox_veil.gdshader")
		veil.set_shader_parameter("shell", m.albedo_color)
		veil.set_shader_parameter("light", m.emission)
		part.material_override = veil
		part.extra_cull_margin = 1.0
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Tollana. Broad arcades at street level, arrays of blade-shaped spires with inhabited
## glass floors above. The Curia sits inside a ring of elevated walkways.
static func _alloy() -> Material:
	return Kit.tmat("sanct_ivory", "concrete_floor", Color(1.25, 1.28, 1.33), 0.18, 0.23, 0.64)

static func _enamel() -> Material:
	return Kit.mat("sanct_enamel", Color("#c7d3d8"), 0.32, 0.19)

static func _indigo() -> Material:
	return Kit.mat("sanct_indigo", Color("#25416c"), 0.27, 0.42)

static func _tollan_tower(n: Node3D, h: float, r: float, glass: ShaderMaterial) -> void:
	var shell := _enamel()
	var navy := _indigo()
	Kit.cyl(n, r * 1.37, 0.39, UP * 0.12, _alloy(), 28, 0.95)
	Kit.cyl(n, r, 3.8, UP * 1.97, navy, 24, 0.78)
	Kit.cyl(n, r * 1.16, 1.14, UP * 3.3, shell, 32, 0.88)
	Kit.cyl(n, r * 0.99, 0.22, UP * 3.91, _ice(), 32)
	Kit.cyl(n, r * 0.93, h - 4.0, UP * (h * 0.5 + 2.0), glass, 40, 0.62)
	for j: int in 4:
		var t := (j + 1) * 0.2
		var radius := r * lerpf(0.984, 0.625, t)
		Kit.cyl(n, radius, 0.27, UP * lerpf(4.0, h, t), shell, 32)
	Kit.cyl(n, r * 0.7, 1.22, UP * h, shell, 32, 0.91)
	Kit.cyl(n, r * 0.52, 0.54, UP * (h + 0.61), navy, 28)
	Kit.torus(n, r * 0.31, r * 0.39, UP * (h + 0.87), _ice(), Vector3.ZERO, 28)
	# Unequal heights leave a deliberate stepped silhouette across the roofline.
	for k: int in 3:
		var blade := _at(n, Vector3.ZERO, TAU * k / 3.0)
		var tall := h * (1.22 - k * 0.133)
		var foot := Vector3(0, 0.17, r * 1.06)
		var apex := Vector3(0, tall, r * 0.52)
		var shell_spine := Kit.pyramid(blade, r * 0.51, foot.distance_to(apex), r * 0.38, (foot + apex) * 0.5, shell, 0.32)
		shell_spine.quaternion = Quaternion(UP, foot.direction_to(apex))
		var high := apex + Vector3(0, 0, r * 0.061)
		var low := foot + Vector3(0, 0, r * 0.19)
		_rod(blade, low.lerp(high, 0.2), low.lerp(high, 0.92), 0.12, navy, 0.48)
		_rod(blade, low.lerp(high, 0.75), low.lerp(high, 0.91), 0.092, _ice(), 0.69)
		if k == 0:
			_rod(blade, apex, apex + UP * 2.1, 0.12, navy, 0.21)
			Kit.sphere(blade, 0.13, apex + UP * 2.1, _sun())
	for k: int in 8:
		var door := _at(n, _rad(TAU * k / 8.0, r - 0.18, 1.31), TAU * k / 8.0)
		Kit.box(door, Vector3(1.12, 2.33, 0.42), Vector3.ZERO, _alloy())
		Kit.box(door, Vector3(0.71, 1.88, 0.54), UP * -0.08, navy)
		Kit.box(door, Vector3(0.64, 0.1, 0.55), UP * 0.78, _ice())

static func _tollan_sentry(g: Node3D) -> void:
	Kit.cyl(g, 1.76, 0.6, UP * 0.23, _alloy(), 12, 0.86)
	Kit.cyl(g, 1.36, 6.6, UP * 3.62, _indigo(), 12, 0.57)
	for k: int in 4:
		var fin := _at(g, Vector3.ZERO, PI * 0.5 * k)
		Kit.pyramid(fin, 0.68, 10.72, 0.87, Vector3(0, 5.68, 1.14), _enamel(), 0.22)
		Kit.box(fin, Vector3(0.14, 4.33, 0.15), Vector3(0, 4.43, 1.41), _ice())
	Kit.cyl(g, 1.52, 0.52, UP * 6.98, _enamel(), 12)
	Kit.sphere(g, 0.81, UP * 8.4, _ice(), Vector3(1, 1.47, 1))
	Kit.torus(g, 1.08, 1.25, UP * 8.4, _indigo())

static func city(z: PlanetZone, p: Vector3, towers: Array) -> void:
	var n := Decor._node(z, p)
	var alloy := _alloy()
	var dark := _indigo()
	var white := _enamel()
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/tollan_facade.gdshader")
	Kit.cyl(n, 13.12, 0.22, UP * -0.04, alloy, 56)
	Kit.torus(n, 12.22, 12.47, UP * 0.004, dark, Vector3.ZERO, 64)
	Kit.cyl(n, 9.23, 0.48, UP * 0.23, white, 48, 0.94)
	Kit.cyl(n, 8.65, 3.3, UP * 1.97, dark, 48)
	Kit.cyl(n, 9.1, 0.63, UP * 3.71, white, 48, 1.08)
	Kit.cyl(n, 9.32, 0.26, UP * 4.15, _ice(), 48)
	Kit.sphere(n, 8.92, UP * 4.13, Kit.mat("sanct_conclave", Color("#4685a1"), 0.19, 0.41), Vector3(1, 0.61, 1))
	for k: int in 24:
		var a := TAU * k / 24
		var rib := _at(n, Vector3.ZERO, a)
		Kit.box(rib, Vector3(0.4, 3.27, 0.72), Vector3(0, 1.97, 8.58), white)
		Kit.box(rib, Vector3(0.18, 1.48, 0.13), Vector3(0, 1.89, 8.97), _ice())
		if k % 2 == 0:
			for j: int in 6:
				var a0 := PI * j / 12
				var a1 := PI * (j + 1) / 12
				_rod(rib, Vector3(0, 4.15 + 5.5 * sin(a0), 8.98 * cos(a0)), Vector3(0, 4.15 + 5.5 * sin(a1), 8.98 * cos(a1)), 0.155, white)
	Kit.cyl(n, 2.3, 0.54, UP * 9.69, white, 24)
	Kit.cyl(n, 1.83, 0.2, UP * 10, dark, 24)
	Kit.torus(n, 1.19, 1.42, UP * 10.1, _ice())
	var sequence := [0, 4, 1, 2, 3]
	for k: int in towers.size():
		var t: Array = towers[sequence[k]]
		var tp: Vector3 = t[0]
		var tp2: Vector3 = towers[sequence[(k + 1) % sequence.size()]][0]
		_tollan_tower(_at(n, tp, k * 1.83), t[1], t[2], glass)
		var bridge := _at(n, (tp + tp2) * 0.5, atan2(tp2.x - tp.x, tp2.z - tp.z))
		var d := tp.distance_to(tp2)
		Kit.box(bridge, Vector3(1.44, 0.33, d), UP * 7.21, white)
		Kit.box(bridge, Vector3(1.34, 1.06, d), UP * 7.91, dark)
		Kit.box(bridge, Vector3(1.44, 0.17, d), UP * 8.33, _ice())
		Kit.box(bridge, Vector3(1.62, 0.29, d), UP * 8.48, white)
		for j: int in range(1, int(d / 2.1)):
			Kit.box(bridge, Vector3(1.48, 1.36, 0.16), Vector3(0, 7.88, 2.1 * j - d * 0.5), white)
		Kit.box(bridge, Vector3(4.52, 0.22, d), UP * -0.09, alloy)
		for s: float in SIDES:
			Kit.box(bridge, Vector3(0.15, 0.16, d), Vector3(s * 2.06, -0.03, 0), dark)
	for s: float in SIDES:
		_tollan_sentry(_at(n, Vector3(30 * s, 0, 26)))
	Kit.omni(n, UP * 8, Color("#64bafa"), 1.4, 28.0)
	_finish(n)
	var landing := Decor._node(z, z.gate_pos + z.gate_dir * 3.0)
	Kit.cyl(landing, 11.61, 0.18, UP * -0.05, alloy, 64)
	for radius: float in [9.76, 11.2]:
		Kit.torus(landing, radius, radius + 0.19, UP * 0.004, dark, Vector3.ZERO, 64)
	for j: int in 32:
		var a := TAU * j / 32
		Kit.box(landing, Vector3(0.28, 0.08, 0.89), _rad(a, 10.55, 0.02), _ice() if j % 4 == 0 else dark, Vector3(0, rad_to_deg(a), 0))
	_finish(landing)

## Heru'ur. The solar funerary avenue and the paired hawks share a lapis/gold palette.
static func _hawk(n: Node3D) -> void:
	var gold := Kit.tmat("sanct_foil", "gold_worn", Color(1.18, 1.02, 0.79), 0.34, 0.62, 0.56)
	var lapis := Kit.mat("sanct_lapis", Color("#18304a"), 0.37, 0.29)
	var red := Kit.mat("sanct_jasper", Color("#9d3017"), 0.43, 0.28)
	var basalt := _basalt()
	Kit.pyramid(n, 3.52, 1.73, 3.41, UP * 0.16, basalt, 0.86)
	Kit.box(n, Vector3(3.24, 0.22, 3.24), UP * 1.07, gold)
	Kit.pyramid(n, 2.98, 1.57, 2.93, UP * 1.95, lapis, 0.81)
	Kit.box(n, Vector3(2.71, 0.31, 2.67), UP * 2.83, gold)
	Kit.pyramid(n, 2.18, 3.11, 1.91, UP * 4.48, basalt, 0.71)
	Kit.cyl(n, 1.12, 2.45, UP * 7.01, lapis, 10, 1.49)
	for y: float in [3.15, 5.68, 6.03, 7.81, 8.13]:
		var r := 1.68 if y > 7.5 else 1.23
		Kit.cyl(n, r, 0.19, UP * y, gold, 12)
	Decor._hang_banner(n, Vector3(0, 4.35, 1.17))
	Kit.sphere(n, 1.35, UP * 8.5, gold, Vector3(1.42, 0.65, 1.06))
	Kit.sphere(n, 1.24, UP * 8.65, lapis, Vector3(1.47, 0.63, 1.1))
	Kit.cyl(n, 0.72, 0.24, Vector3(0, 7.94, 1.56), gold, 18, 1.0, FACE)
	Kit.cyl(n, 0.48, 0.27, Vector3(0, 7.94, 1.59), _sun(), 14, 1.0, FACE)
	# Falcon crown, gold eye markings and a hooked profile.
	Kit.sphere(n, 1.33, Vector3(0, 10.05, 0.19), lapis, Vector3(1.02, 1.18, 1.21))
	Kit.cyl(n, 1.38, 0.22, Vector3(0, 12.33, -0.51), red, 32, 1.0, FACE)
	Kit.torus(n, 1.24, 1.52, Vector3(0, 12.33, -0.51), gold, FACE)
	Kit.cyl(n, 0.47, 0.27, Vector3(0, 12.33, -0.51), _sun(), 18, 1.0, FACE)
	_rod(n, Vector3(0, 10.28, 1.15), Vector3(0, 9.95, 2.33), 0.68, gold, 0.57)
	_rod(n, Vector3(0, 10.06, 2.24), Vector3(0, 9.24, 2.16), 0.38, gold, 0.03)
	for s: float in SIDES:
		Kit.sphere(n, 0.44, Vector3(s * 0.84, 10.36, 1.25), gold, Vector3(1.14, 0.84, 0.69))
		Kit.sphere(n, 0.27, Vector3(s * 0.9, 10.36, 1.43), _sun(), Vector3(1, 0.69, 0.68))
		_rod(n, Vector3(s * 0.31, 10.52, 1.58), Vector3(s * 1.51, 10.91, 0.54), 0.18, gold)
		_rod(n, Vector3(s * 0.82, 10.08, 1.36), Vector3(s * 1.19, 9.07, 0.94), 0.14, gold, 0.52)
		# The horizontal sweep of the wings leaves the ceremonial road open.
		var root := Vector3(s * 1.0, 8.61, -0.44)
		var tip := Vector3(s * 6.8, 10.17, -1.28)
		_rod(n, root, tip, 0.47, gold, 0.36)
		for j: int in 12:
			var t := j / 12.0
			var pin := root.lerp(tip, t)
			var feather := Vector3(s * (2.05 + 5.1 * t), 5.67 + 4.08 * t * t, -0.87 - t * 0.55)
			_rod(n, pin, feather, 0.37, lapis if j % 3 else gold, 0.18)
			_rod(n, pin + Vector3(0, 0, 0.14), pin.lerp(feather, 0.51) + Vector3(0, 0, 0.34), 0.28, gold if j % 2 else red, 0.47)

static func hawks(z: PlanetZone, p: Vector3) -> void:
	for s: float in SIDES:
		var n := Decor._node(z, z.snap(p + Vector3(s * 9.0, 0, 0)), -s * 0.43)
		_hawk(n)
		_finish(n)
	var court := Decor._node(z, z.snap(z.poi["fortress"]))
	var bronze := Kit.mat("sanct_sunburst", Color("#eda948"), 0.4, 0.42)
	var stone := Kit.tmat("sanct_court", "sandstone_blocks", Color("#c4a07b"), 0.18)
	var lapis := Kit.mat("sanct_glazed", Color("#263849"), 0.32, 0.22)
	Kit.cyl(court, 18.2, 0.35, UP * -0.14, stone, 36)
	Kit.cyl(court, 10.64, 0.08, UP * 0.028, lapis, 48)
	for radius: float in [8.15, 10.54, 12.3, 13.14, 17.7]:
		Kit.torus(court, radius, radius + 0.22, UP * 0.013, bronze, Vector3.ZERO, 72)
	for k: int in 52:
		var a := k * TAU / 52.0
		var rot := Vector3(0, rad_to_deg(a), 0)
		Kit.box(court, Vector3(0.16, 0.081, 3.76), _rad(a, 15.52, 0.023), lapis, rot)
		Kit.box(court, Vector3(0.63, 0.083, 2.61 if k % 2 == 0 else 1.39), _rad(a + PI / 52.0, 15.52, 0.041), bronze, rot)
		Kit.box(court, Vector3(0.32, 0.1, 1.54), _rad(a, 9.45, 0.042), bronze, rot)
	Kit.box(court, Vector3(3.35, 0.126, 12.22), Vector3(0, 0.04, 11.85), Kit.mat("sanct_silk", Color("#91321e")))
	for s: float in SIDES:
		Kit.box(court, Vector3(0.13, 0.126, 12.22), Vector3(s * 1.41, 0.05, 11.85), bronze)
	_finish(court)
