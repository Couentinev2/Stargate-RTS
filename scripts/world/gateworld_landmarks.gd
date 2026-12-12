extends "res://scripts/buildings/dynasty_arch.gd"
## Off-world settlements use the same stone, enamel, textiles and emblems as
## the buildings occupying them. Decor owns footprints and placement.

static func finish(n: Node3D) -> void:
	StaticDetail.flatten(n)
	StaticDetail.batch(n)

static func _basalt() -> Material:
	return Kit.tmat("gw_basalt", "rock_wet_dark", Color("#75717e"), 0.32, 0.16, 0.62)

static func _limestone() -> Material:
	return Kit.tmat("gw_casing", "sandstone_blocks", Color("#fae4bf"), 0.082)

static func _fire(n: Node3D, p: Vector3, size: float) -> void:
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = preload("res://shaders/dynasty_hearth.gdshader")
	for i: int in 5:
		var offset := Vector3(0, 0.29, 0.23).rotated(Vector3.UP, i * TAU / 5.0)
		var flame := Kit.cyl(n, 0.21 * size, (0.68 + i % 3 * 0.21) * size, p + offset * size, _flame, 9, 0.07)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _firebowl(n: Node3D, p: Vector3, size: float) -> void:
	var g := _pivot(n, p)
	g.scale = Vector3.ONE * size
	Kit.cyl(g, 0.74, 0.42, Vector3(0, 0.15, 0), _ink(), 8, 0.69)
	Kit.cyl(g, 0.39, 1.04, Vector3(0, 0.87, 0), _bronze(), 8, 0.55)
	Kit.cyl(g, 0.33, 0.12, Vector3(0, 1.38, 0), _gold(), 12)
	Kit.cyl(g, 0.28, 0.45, Vector3(0, 1.62, 0), _ink(), 12, 2.38)
	Kit.cyl(g, 0.68, 0.11, Vector3(0, 1.89, 0), _gold(), 12)
	Kit.cyl(g, 0.61, 0.05, Vector3(0, 1.97, 0), _shadow(), 12)
	_fire(g, Vector3(0, 2, 0), 1.28)

# Abydos — the casing is scored by a pair of sunken tracks on each slope.
# Four solar crests are visible even when the camera turns away from the entrance.
static func pyramid_hall(n: Node3D) -> void:
	var casing := _limestone()
	var base := Kit.tmat("gw_base", "sandstone", Color("#ad7554"), 0.19)
	Kit.pyramid(n, 61.2, 2.8, 61.2, Vector3(0, 0.38, 0), base, 0.98)
	Kit.pyramid(n, 60.25, 0.48, 60.25, Vector3(0, 1.96, 0), _bronze(), 0.99)
	for i: int in 18:
		var w := 59.8 - i * 3.0
		var y := 2.2 + i * 2.15
		Kit.pyramid(n, w, 2.16, w, Vector3(0, y + 1.07, 0), casing, (w - 2.57) / w)
		if i in [1, 2, 13, 15, 17]:
			Kit.pyramid(n, w + 0.04, 0.31, w + 0.04, Vector3(0, y + 0.15, 0), _bronze(), (w - 0.22) / w)
	Kit.pyramid(n, 6.33, 0.62, 6.33, Vector3(0, 41.18, 0), _lapis(), 0.88)
	Kit.pyramid(n, 5.8, 4.25, 5.8, Vector3(0, 43.6, 0), _gold())
	for i: int in 4:
		var face := _pivot(n, Vector3.ZERO, i * 90.0)
		var slope := _pivot(face, Vector3(0, 2.2, 30.08))
		slope.rotation.x = -atan(1.5 / 2.15)
		Kit.box(slope, Vector3(3.6, 47.15, 0.54), Vector3(0, 23.55, 0), _bronze())
		for j: int in 3:
			_inscription(slope, Vector3(0, 7.9 + j * 15.65, 0.3), 3.18, 15.5)
		for s: float in SIDES:
			Kit.box(slope, Vector3(0.27, 47.2, 0.34), Vector3(s * 1.8, 23.55, 0.16), _gold())
			_span(face, Vector3(s * 29.96, 2.2, 29.96), Vector3(s * 2.85, 41, 2.85), 0.43, _bronze(), 0.62, 6)
			for j: int in 2:
				_span(slope, Vector3(s * (5.9 + j * 1.0), 19.2, 0), Vector3(s * 15.4, 4.8 + j * 1.2, 0), 0.36, _bronze(), 1.27, 4)
		Kit.cyl(slope, 4.93, 0.49, Vector3(0, 28.1, 0.39), _gold(), 36, 0.95, Vector3(90, 0, 0))
		Kit.cyl(slope, 4.51, 0.5, Vector3(0, 28.1, 0.51), _ink(), 36, 0.95, Vector3(90, 0, 0))
		_sun(slope, Vector3(0, 28.1, 0.96), 3.68)
	# Shadowed passage, paired pylons and two monumental jackals.
	Kit.box(n, Vector3(22.7, 1.31, 7.0), Vector3(0, 0.46, 27.87), base)
	Kit.box(n, Vector3(7.5, 9.45, 0.48), Vector3(0, 5.5, 30.06), _shadow())
	# Two leaves of black stone meet under an amber solar seal.
	for s: float in SIDES:
		Kit.box(n, Vector3(3.53, 8.12, 0.13), Vector3(s * 1.82, 5.23, 30.32), _basalt())
		_inscription(n, Vector3(s * 2.96, 5.18, 30.41), 0.81, 7.65)
		for y: float in [1.29, 8.92]:
			Kit.box(n, Vector3(3.56, 0.19, 0.14), Vector3(s * 1.81, y, 30.42), _bronze())
			_span(n, Vector3(2.38 * s, y, 30.49), Vector3(0, 5.19, 30.47), 0.078, _bronze(), 1.46, 5)
		Kit.box(n, Vector3(0.093, 7.63, 0.08), Vector3(0.16 * s, 5.11, 30.44), _gold())
	Kit.torus(n, 0.97, 1.12, Vector3(0, 5.19, 30.56), _gold(), Vector3(90, 0, 0), 24)
	Kit.cyl(n, 0.91, 0.2, Vector3(0, 5.19, 30.62), _lapis(), 24, 0.83, Vector3(90, 0, 0))
	Kit.cyl(n, 0.52, 0.2, Vector3(0, 5.19, 30.74), _gold(), 4, 0.21, Vector3(90, 0, 0))
	for i: int in 3:
		Kit.box(n, Vector3(10.4 - i, 0.44, 1.79), Vector3(0, 10.45 - i * 0.51, 30.14 - i * 0.16), _bronze())
		for s: float in SIDES:
			Kit.box(n, Vector3(0.46, 9.18, 1.79), Vector3(s * (4.96 - i * 0.5), 5.48, 30.14 - i * 0.16), _gold() if i == 1 else _ink())
	for s: float in SIDES:
		var pier := _pivot(n, Vector3(s * 9.12, 0, 25.85))
		Kit.pyramid(pier, 10.52, 13.28, 10.48, Vector3(0, 6.45, 0), base, 0.8)
		Kit.pyramid(pier, 8.76, 1.0, 8.8, Vector3(0, 13.55, 0), casing, 1.11)
		Kit.box(pier, Vector3(9.83, 0.29, 9.85), Vector3(0, 14.17, 0), _gold())
		_inscription(pier, Vector3(3.19 * s, 6.8, 4.77), 1.36, 11.9, -4.51)
		_jackal(n, Vector3(s * 8.28, 1.04, 31.26))
		_firebowl(n, Vector3(s * 5.2, 0, 32.9), 1.43)
	Kit.box(n, Vector3(10.25, 2.92, 8.75), Vector3(0, 11.97, 26.84), _lapis())
	_sun(n, Vector3(0, 12.1, 31.27), 1.68)
	_steps(n, Vector3(0, 1.12, 31.34), 8.78, 2.82, 6)
	Kit.omni(n, Vector3(0, 5.4, 34.3), Color("#ffac54"), 2.8, 15.0)
	finish(n)

static func _jackal(n: Node3D, p: Vector3) -> void:
	var g := _pivot(n, p)
	var stone := _basalt()
	Kit.pyramid(g, 5.05, 1.57, 5.3, Vector3(0, 0.56, 0), _ink(), 0.9)
	Kit.box(g, Vector3(4.68, 0.25, 4.87), Vector3(0, 1.38, 0), _gold())
	Kit.pyramid(g, 3.98, 4.1, 3.39, Vector3(0, 3.48, -0.51), stone, 0.84)
	Kit.cyl(g, 1.6, 1.3, Vector3(0, 5.63, -0.12), _lapis(), 8, 1.32)
	for i: int in 3:
		Kit.cyl(g, 1.69 + i * 0.175, 0.12, Vector3(0, 5.15 + i * 0.52, -0.12), _gold(), 8)
	Kit.cyl(g, 1.39, 2.8, Vector3(0, 7.45, 0), stone, 8, 1.03)
	_span(g, Vector3(0, 7.41, 0), Vector3(0, 6.82, 2.28), 1.04, stone, 0.42)
	for s: float in SIDES:
		Kit.pyramid(g, 0.89, 3.65, 0.89, Vector3(1.26 * s, 3.29, 1.34), stone, 0.8)
		Kit.box(g, Vector3(1.02, 0.55, 1.48), Vector3(1.26 * s, 1.74, 1.6), stone)
		_span(g, Vector3(s * 0.81, 8.04, -0.22), Vector3(s * 1.49, 11.07, -0.62), 0.67, stone, 0.075, 5)
		_span(g, Vector3(s * 0.88, 8.54, 0.2), Vector3(s * 1.43, 10.67, -0.27), 0.29, _gold(), 0.028, 4)
		_span(g, Vector3(s * 0.43, 7.63, 1.32), Vector3(s * 1.09, 7.88, 0.84), 0.123, _ember(), 0.24, 6)
		Kit.cyl(g, 0.58, 0.22, Vector3(s * 1.24, 2.24, 1.34), _gold(), 8)

static func waystone(n: Node3D, near_gate: bool) -> void:
	Kit.pyramid(n, 2.84, 0.87, 2.84, Vector3(0, 0.26, 0), _ink(), 0.78)
	Kit.box(n, Vector3(2.32, 0.16, 2.32), Vector3(0, 0.71, 0), _gold())
	Kit.pyramid(n, 2.02, 8.06, 2.02, Vector3(0, 4.77, 0), _limestone(), 0.56)
	for turn: int in 4:
		var face := _pivot(n, Vector3.ZERO, turn * 90.0)
		_inscription(face, Vector3(0, 4.88, 0.792), 0.89, 7.19, -3.16)
	Kit.pyramid(n, 1.25, 0.55, 1.25, Vector3(0, 8.95, 0), _lapis(), 0.87)
	Kit.pyramid(n, 1.14, 1.73, 1.14, Vector3(0, 10.08, 0), _gold())
	if near_gate:
		_firebowl(n, Vector3(0, 0, 1.78), 1.0)
	finish(n)


static func nagada_square(n: Node3D, radius: float) -> void:
	var mud := Kit.tmat("gw_rampart", "sandstone_blocks", Color("#c88957"), 0.19)
	var ochre := Kit.tmat("gw_ochre", "canvas", Color("#ec9715"), 0.73)
	var cloth := [_red(), _indigo(), ochre, _linen()]
	for i: int in 28:
		if i in [15, 16]:
			continue
		var a := TAU * i / 28.0
		var g := _pivot(n, Vector3(cos(a), 0, sin(a)) * radius, 90 - rad_to_deg(a))
		var h := 5.2 + 0.26 * sin(i * 1.3)
		Kit.pyramid(g, 6.67, h + 0.42, 2.54, Vector3(0, h * 0.5 - 0.21, 0), mud, 0.95)
		Kit.box(g, Vector3(6.54, 0.32, 2.75), Vector3(0, h - 0.06, 0), _earth())
		Kit.box(g, Vector3(6.33, 0.49, 0.49), Vector3(0, h + 0.26, 0.99), _earth())
		for j: int in 4:
			Kit.pyramid(g, 0.85, 0.65, 0.6, Vector3(-2.36 + 1.57 * j, h + 0.74, 0.99), mud, 0.76)
		if i % 4 == 0 or i in [14, 17]:
			var ht := 9.7 if i in [14, 17] else 7.1
			Kit.cyl(g, 2.4, ht + 0.57, Vector3(0, ht * 0.5 - 0.32, 0), _earth(), 10, 0.83)
			Kit.cyl(g, 2.2, 0.26, Vector3(0, ht, 0), _wood(), 10)
			Kit.cyl(g, 2.11, 0.47, Vector3(0, ht + 0.24, 0), mud, 10)
			for s: float in SIDES:
				for t: float in SIDES:
					Kit.cyl(g, 0.089, 2.32, Vector3(1.17 * s, ht + 1.61, 1.17 * t), _wood(), 6)
			Kit.pyramid(g, 3.92, 1.18, 3.92, Vector3(0, ht + 3.1, 0), cloth[i % 3], 0.22)
			_banner(g, Vector3(0, ht + 0.17, 2.24), 1.39, 3.08, true)
	# Two arcs of inward-facing houses. The opening aligns with the approach
	# to the neutral trading post on the west-northwest side of the city.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i: int in 22:
		var inner := i >= 14
		var a := PI + 0.338 + (TAU / (9.0 if inner else 15.0)) * (i - 13 if inner else i + 1)
		var d := (11.1 if inner else 20.15) + rng.randf_range(-0.38, 0.38)
		var g := _pivot(n, Vector3(cos(a), 0, sin(a)) * d, -90 - rad_to_deg(a) + rng.randf_range(-4, 4))
		var w := rng.randf_range(4.55, 5.5) if inner else rng.randf_range(5.2, 6.67)
		var depth := rng.randf_range(3.93, 4.34) if inner else rng.randf_range(4.8, 5.93)
		var h := rng.randf_range(3.44, 4.19) if inner else rng.randf_range(3.77, 7.3)
		var paint: Material = [_earth(), mud, _stone()][i % 3]
		Kit.pyramid(g, w, h + 0.37, depth, Vector3(0, h * 0.5 - 0.18, 0), paint, 0.93)
		Kit.box(g, Vector3(w + 0.17, 0.26, depth + 0.15), Vector3(0, h, 0), _wood())
		Kit.box(g, Vector3(w + 0.27, 0.27, depth + 0.27), Vector3(0, h + 0.18, 0), _earth())
		for s: float in SIDES:
			Kit.box(g, Vector3(0.24, 0.48, depth), Vector3(s * w * 0.48, h + 0.54, 0), paint)
			Kit.box(g, Vector3(w, 0.48, 0.24), Vector3(0, h + 0.54, s * depth * 0.48), paint)
			Kit.box(g, Vector3(0.24, 1.0, 0.79), Vector3(s * w * 0.48, 1.98, -0.2), _shadow())
			Kit.box(g, Vector3(0.74, 0.9, 0.18), Vector3(s * w * 0.31, 1.91, depth * 0.49), _shadow())
		Kit.box(g, Vector3(1.35, 2.23, 0.21), Vector3(0, 1.12, depth * 0.493), _shadow())
		Kit.box(g, Vector3(1.63, 0.17, 0.21), Vector3(0, 2.24, depth * 0.52), _wood())
		var awning: Material = cloth[(i + 1) % 4]
		if inner:
			_merchant(g, depth * 0.5, awning, i)
		elif i % 3 == 0:
			Kit.sphere(g, 1.77, Vector3(0, h + 0.28, 0), _stone(), Vector3(1, 0.85, 1))
			Kit.cyl(g, 0.12, 0.63, Vector3(0, h + 1.89, 0), _bronze(), 7)
		else:
			_awning(g, Vector3(0, 3.21, depth * 0.46), w * 0.71, 2.11, awning)
		if i % 3 != 0:
			_jar(g, Vector3(-1.1, h + 0.3, -0.91), 1.34)
			_jar(g, Vector3(-1.43, h + 0.3, -0.29), 0.97)
		if i % 4 == 2:
			for s: float in SIDES:
				Kit.cyl(g, 0.074, 2.44, Vector3(s * 1.84, h + 1.49, -1.22), _wood(), 6)
			_cloth(g, [Vector3(-1.84, h + 2.63, -1.22), Vector3(1.84, h + 2.63, -1.22),
					Vector3(-1.84, h + 0.74, 1.89), Vector3(1.84, h + 0.74, 1.89)], 0.33, cloth[i % 3])
	# Drinking water, jars and the bakery occupy the ends of the market.
	Kit.cyl(n, 1.79, 0.38, Vector3(0, 0.08, 0), mud, 16)
	Kit.cyl(n, 1.34, 0.86, Vector3(0, 0.66, 0), _stone(), 16)
	Kit.cyl(n, 1.42, 0.2, Vector3(0, 1.12, 0), _earth(), 16)
	Kit.cyl(n, 1.13, 0.09, Vector3(0, 1.19, 0), _indigo(), 16)
	for s: float in SIDES:
		Kit.cyl(n, 0.11, 3.64, Vector3(s * 1.38, 1.96, 0), _wood(), 6)
	_span(n, Vector3(-1.61, 3.71, 0), Vector3(1.61, 3.71, 0), 0.13, _wood())
	_span(n, Vector3(0, 3.71, 0), Vector3(0, 1.89, 0), 0.036, _linen())
	Kit.cyl(n, 0.28, 0.52, Vector3(0, 1.78, 0), _wood(), 9, 1.24)
	_jar(n, Vector3(1.19, 0.27, 0.69), 0.82)
	for a: float in [0.29, 1.96, 3.04, 4.5, 5.8]:
		var palm := _pivot(n, Vector3(cos(a), 0, sin(a)) * 14.9, a * 91)
		var h := 7.56 + sin(4.0 * a) * 1.34
		var frond := Kit.tmat("gw_palm", "forest_floor", Color("#aac869"), 0.42)
		Kit.cyl(palm, 0.36, h, Vector3(0, h * 0.5, 0), _wood(), 8, 0.64)
		for j: int in 12:
			var leaf := _pivot(palm, Vector3(0, h, 0), 137.5 * j)
			var mid := Vector3(0, 0.51 + j % 3 * 0.38, 1.26)
			var tip := Vector3(0, -0.77 + j % 3 * 0.51, 2.89 - j % 3 * 0.27)
			_span(leaf, Vector3.ZERO, mid, 0.17, frond, 1.96, 4)
			_span(leaf, mid, tip, 0.33, frond, 0.04, 4)
	Kit.omni(n, Vector3(0, 5, -6.5), Color("#ffd08d"), 1.41, 13.0)
	finish(n)

static func _merchant(g: Node3D, z: float, awning: Material, i: int) -> void:
	_awning(g, Vector3(0, 2.97, z - 0.16), 4.18, 2.28, awning)
	_rug(g, Vector3(0.39, 0.036, z + 2.33))
	if i % 4 == 0:
		Kit.sphere(g, 1.07, Vector3(-0.91, 0.45, z + 1), _clay(), Vector3(1, 1.24, 1))
		Kit.box(g, Vector3(0.87, 0.86, 0.46), Vector3(-0.91, 0.51, z + 1.86), _shadow())
		_fire(g, Vector3(-0.91, 0.24, z + 2.04), 0.68)
	else:
		Kit.box(g, Vector3(2.43, 0.79, 0.93), Vector3(-0.68, 0.4, z + 1.61), _wood())
		for j: int in 3:
			_basket(g, Vector3(-1.47 + j * 0.8, 0.81, z + 1.62), [_clay(), _linen(), _indigo()][j])
	_jar(g, Vector3(1.28, 0, z + 1.36), 1.56)
	_jar(g, Vector3(1.09, 0, z + 2.0), 0.94)

# Carved constellations, with 7 signs to an address, on the Abydos tablet.
static func addresses(n: Node3D) -> void:
	Kit.cyl(n, 8.91, 0.37, Vector3(0, -0.12, 0), _limestone(), 24)
	Kit.torus(n, 6.68, 6.84, Vector3(0, 0.067, 0), _bronze(), Vector3.ZERO, 48)
	Kit.torus(n, 3.24, 3.36, Vector3(0, 0.07, 0), _bronze(), Vector3.ZERO, 32)
	for i: int in 9:
		var a := TAU * float(i) / 9.0 + 0.2
		var h: float = [7.0, 4.0, 6.5, 2.5, 7.0, 5.0, 3.0, 6.8, 4.5][i]
		var g := _pivot(n, Vector3(cos(a) * 7.6, 0, sin(a) * 7.6), -90 - rad_to_deg(a))
		Kit.cyl(g, 1.12, 0.51, Vector3(0, 0.22, 0), _bronze(), 8)
		Kit.cyl(g, 0.84, h, Vector3(0, h * 0.5, 0), _stone(), 8, 0.83)
		if h > 6.0:
			Kit.cyl(g, 0.76, 0.72, Vector3(0, h, 0), _lapis(), 8, 1.56)
			Kit.cyl(g, 1.22, 0.23, Vector3(0, h + 0.4, 0), _gold(), 8)
			_inscription(g, Vector3(0, 3, 0.732), 0.59, 4.78, -1.08)
		else:
			for j: int in 3:
				Kit.box(g, Vector3(0.51, 0.38, 0.49), Vector3(0.72 - j, 0.17, -0.55 - sin(j) * 0.86), _stone(), Vector3(10, j * 64, 21))
	Kit.pyramid(n, 8.3, 6.72, 1.73, Vector3(0, 3.23, -4.5), _ink(), 0.92)
	var face := _pivot(n, Vector3(0, 3.49, -3.59))
	for s: float in SIDES:
		Kit.box(face, Vector3(0.47, 6.09, 0.34), Vector3(s * 3.78, 0, 0), _gold())
		Kit.box(face, Vector3(7.53, 0.13, 0.21), Vector3(0, s * 2.79, 0), _gold())
	var destinations := ["earth", "abydos", "chulak", "tollan", "heliopolis"]
	var line := Kit.mat("gw_inlay", Color("#f9c977"), 0.5, 0.3, Color("#f79028"), 0.7)
	var rng := RandomNumberGenerator.new()
	for row: int in 5:
		var address: Array = DataDB.planets[destinations[row]]["address"]
		for col: int in 7:
			# Mirror UiTheme.draw_glyph to match these to the dialling panel.
			var code: int = int(address[col]) if col < 6 else 1
			rng.seed = code * 9973 + 17
			var count := 4 + rng.randi() % 3
			var angle := rng.randf() * TAU
			var centre := Vector3(col - 3, (row - 2) * 1.05, 0)
			var stars: Array[Vector3] = []
			for j: int in count:
				angle += rng.randf_range(0.7, 2.2)
				var radius := 0.45 * rng.randf_range(0.35, 1.0)
				var q := centre + Vector3(cos(angle), -sin(angle), 0) * radius
				stars.append(q)
				Kit.cyl(face, 0.067, 0.086, q, _ember(), 8, 0.96, Vector3(90, 0, 0))
			if rng.randf() < 0.4:
				stars.append(stars[0])
			for j: int in stars.size() - 1:
				_span(face, stars[j], stars[j + 1], 0.033, line, 1, 5)
	Kit.pyramid(n, 8.41, 0.72, 2.02, Vector3(0, 6.76, -4.5), _limestone(), 1.1)
	_sun(n, Vector3(0, 7.14, -3.33), 1.26)
	Kit.omni(n, Vector3(0, 4, -1.5), Color("#ffba56"), 1.9, 10.0)
	finish(n)


# Chulak — the hooded serpent watches over the processional road.
static func processional_column(n: Node3D, chulak: bool, row: int, side: float) -> void:
	if chulak or row != 2: # Heru'ur already has the falcons on this pair of plinths.
		var stone := _ink() if chulak else _stone()
		Kit.pyramid(n, 2.75, 0.84, 2.75, Vector3(0, 0.25, 0), _tiles(), 0.84)
		Kit.box(n, Vector3(2.36, 0.16, 2.36), Vector3(0, 0.7, 0), _gold())
		Kit.cyl(n, 1.09, 1.53, Vector3(0, 1.43, 0), stone, 8, 0.86)
		Kit.cyl(n, 0.96, 5.13, Vector3(0, 4.54, 0), stone, 8, 0.78)
		for y: float in [1.85, 2.16, 6.51, 6.8]:
			Kit.cyl(n, 1.01 if y < 3 else 0.86, 0.14, Vector3(0, y, 0), _gold(), 8)
		Kit.cyl(n, 0.82, 0.77, Vector3(0, 7.22, 0), _bronze(), 8, 1.52)
		Kit.pyramid(n, 2.32, 0.29, 2.32, Vector3(0, 7.76, 0), _gold(), 0.94)
		if chulak and row % 2 == 0:
			_banner(n, Vector3(0, 7.59, 1.15), 1.81, 4.97)
			var head := _pivot(n, Vector3(0, 7.77, 0), -side * 30)
			_cobra(head)
		else:
			_inscription(n, Vector3(0, 4.36, 0.818), 0.85, 4.18, -2.17)
			if chulak:
				Kit.pyramid(n, 1.73, 0.91, 1.73, Vector3(0, 8.34, 0), _ink(), 0.76)
				Kit.pyramid(n, 1.42, 1.77, 1.42, Vector3(0, 9.65, 0), _gold())
			else:
				Kit.sphere(n, 0.75, Vector3(0, 8.54, 0), _gold())
	if row % 2 == 0:
		_firebowl(n, Vector3(-side * 2.6, 0, 0), 1.17)
		if row == 0:
			Kit.omni(n, Vector3(-side * 2.6, 3, 0), Color("#ff9a43"), 2.25, 12.0)
	finish(n)

static func _cobra(n: Node3D) -> void:
	Kit.cyl(n, 0.48, 1.62, Vector3(0, 0.88, 0), _bronze(), 8, 0.95)
	Kit.sphere(n, 1.0, Vector3(0, 2.08, 0.08), _basalt(), Vector3(1.32, 1.08, 0.42))
	Kit.sphere(n, 0.67, Vector3(0, 2.52, 0.58), _gold(), Vector3(1, 0.75, 1.48))
	Kit.sphere(n, 0.45, Vector3(0, 2.26, 1.15), _ink(), Vector3(1, 0.52, 1.0))
	for s: float in SIDES:
		_span(n, Vector3(s * 0.37, 0.22, 0.12), Vector3(s * 1.24, 2.17, 0.31), 0.11, _gold(), 1.31)
		_span(n, Vector3(s * 1.24, 2.17, 0.31), Vector3(s * 0.68, 2.92, 0.22), 0.14, _gold(), 0.57)
		Kit.sphere(n, 0.13, Vector3(s * 0.45, 2.62, 1.2), _ember())
		for i: int in 4:
			_span(n, Vector3(s * 0.22, 1.01 + i * 0.27, 0.53), Vector3(s * (0.73 + i * 0.12), 1.27 + i * 0.26, 0.41), 0.079, _gold(), 0.64)
	for i: int in 6:
		Kit.box(n, Vector3(0.51, 0.16, 0.24), Vector3(0, 0.55 + i * 0.26, 0.51), _gold())

static func roundhouse(n: Node3D, hp: Vector3, r: float, i: int) -> void:
	var g := _pivot(n, hp, rad_to_deg(atan2(-hp.x, -hp.z)))
	var roof := Kit.tmat("gw_shingles", "canvas", Color("#c47a49"), 0.56)
	var slate := Kit.tmat("gw_slate", "canvas", Color("#427575"), 0.71)
	var timber := Kit.tmat("gw_timber", "canvas", Color("#462821"), 1.42)
	var plaster := Kit.tmat("gw_wattle", "concrete_wall", Color("#d6ba99"), 0.42)
	var felt := slate if i % 3 == 0 else roof
	var h := 3.05 + 0.29 * (i % 3)
	Kit.cyl(g, r + 0.15, 0.83, Vector3(0, 0.21, 0), _tiles(), 12, 0.91)
	Kit.cyl(g, r, h - 0.43, Vector3(0, h * 0.5 + 0.21, 0), plaster, 12, 0.9)
	Kit.cyl(g, r * 1.03, 0.25, Vector3(0, h - 0.16, 0), timber, 12)
	for j: int in 8:
		var beam := _pivot(g, Vector3.ZERO, (j + 0.5) * 45)
		_span(beam, Vector3(0, 0.39, r), Vector3(0, h, r * 0.94), 0.133, timber, 0.8, 6)
		if j % 2 == 0 and j != 0:
			var window := _pivot(g, Vector3.ZERO, j * 45)
			Kit.box(window, Vector3(0.95, 0.84, 0.33), Vector3(0, 1.81, r * 0.9), timber)
			Kit.box(window, Vector3(0.71, 0.66, 0.31), Vector3(0, 1.81, r * 0.925), _ember())
			Kit.box(window, Vector3(0.11, 0.78, 0.34), Vector3(0, 1.81, r * 0.931), timber)
	Kit.box(g, Vector3(1.46, 2.11, 0.53), Vector3(0, 1.09, r - 0.12), timber)
	Kit.box(g, Vector3(1.16, 1.96, 0.53), Vector3(0, 1, r - 0.07), _shadow())
	Kit.box(g, Vector3(1.64, 0.22, 0.58), Vector3(0, 2.23, r - 0.05), _wood())
	for j: int in 3:
		var bottom := (r + 0.73) * (1.0 - 0.29 * j)
		var rise := 0.78 + j * 0.17
		var y := h + j * 0.72 + (0.15 if j == 2 else 0.0)
		Kit.cyl(g, bottom, rise, Vector3(0, y + rise * 0.5, 0), felt, 12, (bottom - 0.34 * (r + 0.73)) / bottom)
		Kit.cyl(g, bottom, 0.12, Vector3(0, y, 0), timber, 12)
	Kit.cyl(g, 0.39, 0.35, Vector3(0, h + 2.75, 0), _bronze(), 8, 0.82)
	Kit.cyl(g, 0.24, 1.21, Vector3(0, h + 3.35, 0), _gold(), 6, 0.05)
	# Catch the light along the tent seams, with a woven threshold and
	# either a sheltered workbench or a drying rack in the shade.
	for j: int in 6:
		var seam := _pivot(g, Vector3.ZERO, j * 60)
		var mid := Vector3(0, h + 0.84, (r + 0.73) * 0.69)
		_span(seam, Vector3(0, h + 0.05, r + 0.75), mid, 0.061, _linen(), 0.9, 5)
		_span(seam, mid, Vector3(0, h + 2.76, 0.3), 0.056, _linen(), 0.91, 5)
	_rug(g, Vector3(0, 0.035, r + 0.84))
	if hp.length() > 12:
		_awning(g, Vector3(0, h - 0.18, r * 0.9), 3.89, 2.2, _indigo() if i % 2 else _linen())
		_basket(g, Vector3(1.24, 0, r + 1.17), _clay())
		_basket(g, Vector3(-1.25, 0, r + 1.09), _linen())
		Kit.box(g, Vector3(1.83, 0.115, 0.52), Vector3(2.96, 0.55, r), _wood())
		for s: float in SIDES:
			Kit.box(g, Vector3(0.13, 0.51, 0.45), Vector3(2.96 + s * 0.72, 0.28, r), timber)
	else:
		var rack := _pivot(g, Vector3(r + 0.83, 0, -0.49), 58)
		for s: float in SIDES:
			Kit.cyl(rack, 0.074, 2.37, Vector3(s, 1.15, 0), timber, 6)
		Kit.box(rack, Vector3(2.35, 0.11, 0.11), Vector3(0, 2.13, 0), timber)
		_banner(rack, Vector3(0, 2.09, 0), 1.64, 1.57, true)
	if i % 3 != 1:
		_banner(g, Vector3(1.36, h + 0.02, r * 0.92), 0.99, 2.35, true)
		_jar(g, Vector3(-1.42, 0, r * 0.96), 1.24)
	else:
		for j: int in 5:
			var off := Vector3(-1.71 + j % 3 * 0.32, 0.16 + int(j / 3) * 0.28, r * 1.01)
			Kit.cyl(g, 0.17, 1.23, off, _wood(), 7, 0.91, Vector3(90, 0, 0))

static func hearth(n: Node3D) -> void:
	Kit.cyl(n, 1.24, 0.43, Vector3(0, 0.17, 0), _tiles(), 12)
	Kit.cyl(n, 0.99, 0.28, Vector3(0, 0.39, 0), _shadow(), 12)
	for i: int in 10:
		var g := _pivot(n, Vector3.ZERO, i * 36)
		Kit.box(g, Vector3(0.68, 0.33, 0.42), Vector3(0, 0.46, 1.02), _tiles())
		_span(g, Vector3(0, 0.52, 0.75), Vector3(0.27, 1.49, 0), 0.11, _wood(), 0.85, 6)
	_fire(n, Vector3(0, 0.65, 0), 1.74)
	Kit.omni(n, Vector3(0, 2, 0), Color("#ff9442"), 3.8, 16.0)
	finish(n)



# P3R-636 — a ring of blast furnaces. The broken shafts on the south side
# keep the crucible and the Tel'tak crash visible on the normal approach.
static func furnace(n: Node3D, hp: Vector3, w: float, h: float, tilt: Vector3, i: int) -> void:
	var g := _pivot(n, hp)
	var top := _pivot(g, Vector3.ZERO)
	top.rotation_degrees = tilt * Vector3(0.58, 1, 0.58)
	var broken := hp.z > 1.2
	var height := h * (0.29 if broken else 0.84)
	var dark := _basalt()
	Kit.cyl(g, w * 0.73, 1.12, Vector3(0, 0.37, 0), dark, 8, 0.83)
	Kit.cyl(g, w * 0.59, 0.36, Vector3(0, 1.06, 0), _bronze(), 8)
	Kit.cyl(top, w * 0.54, height, Vector3(0, 0.5 * height + 0.41, 0), dark, 8, 0.57)
	var y := height + 0.41
	Kit.cyl(top, w * 0.4, 0.56, Vector3(0, y, 0), _bronze(), 8, 1.28)
	Kit.cyl(top, w * 0.5, 0.23, Vector3(0, y + 0.39, 0), _gold(), 8)
	Kit.cyl(top, w * 0.397, 0.22, Vector3(0, y + 0.41, 0), _shadow(), 8)
	Kit.cyl(top, w * 0.32, 0.22, Vector3(0, y + 0.42, 0), _ember(), 8)
	for j: int in 4:
		var rib := _pivot(top, Vector3.ZERO, j * 90)
		var start := Vector3(0, 0.51, 0.5 * w)
		var end := Vector3(0, y, 0.3 * w)
		_span(rib, start, end, w * 0.119, _bronze(), 0.48, 6)
		_span(rib, start + Vector3.BACK * 0.35, end + Vector3.BACK * 0.2, 0.092, _ember(), 0.71, 6)
		if broken:
			_span(rib, end, end + Vector3(0, 0.9 + sin(j * 1.7) * 0.72, 0.17 * w), 0.42, dark, 0.28, 5)
		else:
			_span(rib, end, end + Vector3(0, 2.13, w * 0.12), 0.44, _gold(), 0.091, 6)
	if i % 2 == 0:
		_fire(top, Vector3(0, y + 0.71, 0), 1.87)
	if not broken:
		Kit.cyl(top, w * 0.52, 0.28, Vector3(0, y * 0.48, 0), _gold(), 8)
		Kit.cyl(top, w * 0.5, 0.69, Vector3(0, y * 0.51, 0), _ink(), 8)
		var rail := _pivot(n, Vector3.ZERO, rad_to_deg(atan2(hp.x, hp.z)))
		var d := hp.length()
		for s: float in SIDES:
			_span(rail, Vector3(s * 0.38, 0.17, 2.73), Vector3(s * 0.38, 0.17, d), 0.14, _bronze())
		for j: int in range(4, int(d)):
			Kit.box(rail, Vector3(1.21, 0.16, 0.24), Vector3(0, 0.057, j), dark)

static func crucible(n: Node3D) -> void:
	var dark := _basalt()
	Kit.cyl(n, 4.04, 0.41, Vector3(0, 0.06, 0), dark, 16, 0.93)
	Kit.cyl(n, 3.27, 0.16, Vector3(0, 0.29, 0), _gold(), 16)
	Kit.cyl(n, 3.07, 0.12, Vector3(0, 0.34, 0), _shadow(), 16)
	Kit.torus(n, 2.17, 2.36, Vector3(0, 0.39, 0), _ore(), Vector3.ZERO, 24)
	for i: int in 9:
		var g := _pivot(n, Vector3.ZERO, i * 40)
		_span(g, Vector3(0, 0.37, 1.29), Vector3(0, 1.13 + cos(i * 1.9) * 0.49, 1.87), 0.42, _ore(), 0.12, 5)
	for i: int in 3:
		var arm := _pivot(n, Vector3.ZERO, 60 + i * 120)
		var foot := Vector3(0, 0.08, 3.19)
		var joint := Vector3(0, 6.06, 2.78)
		var tip := Vector3(0, 7.71, 1.05)
		_span(arm, foot, joint, 0.86, _ink(), 0.67, 6)
		_span(arm, joint, tip, 0.61, _gold(), 0.41, 6)
		_span(arm, foot + Vector3.BACK * 0.78, joint + Vector3.BACK * 0.41, 0.2, _gold(), 0.63, 5)
		Kit.sphere(arm, 0.68, joint, _bronze())
	Kit.torus(n, 0.94, 1.52, Vector3(0, 7.65, 0), _gold(), Vector3.ZERO, 24)
	Kit.torus(n, 0.78, 1.38, Vector3(0, 7.28, 0), _ink(), Vector3.ZERO, 24)
	Kit.torus(n, 0.76, 1.18, Vector3(0, 7.03, 0), _ore(), Vector3.ZERO, 24)
	Kit.cyl(n, 0.87, 2.48, Vector3(0, 5.29, 0), _ore(), 6, 0.1, Vector3(180, 0, 0))
	Kit.cyl(n, 0.87, 1.07, Vector3(0, 7.06, 0), _ore(), 6, 0.21)
	Kit.cyl(n, 0.083, 3.85, Vector3(0, 2.29, 0), Kit.unshaded("gw_refining", Color("#5afcdc"), 1.61), 6)
	Kit.omni(n, Vector3(0, 2.16, 0.28), Color("#19ecaf"), 3.32, 9.3)
	finish(n)


# Heliopolis — four writing systems surrounding the same atomic model.
static func meeting_hall(n: Node3D) -> void:
	var rock := Kit.tmat("gw_sea_stone", "rock_grey", Color("#b5c4c5"), 0.18, 0.1, 0.74)
	var patina := Kit.tmat("gw_patina", "gold_worn", Color("#468787"), 0.24, 0.38, 0.73)
	var marble := Kit.tmat("gw_lintel", "sandstone_blocks", Color("#c6d2d7"), 0.14)
	var dark := _basalt()
	var light := Kit.mat("gw_hall", Color("#9deaff"), 0.18, 0.22, Color("#4dd2ff"), 2.14)
	var hall := _pivot(n, Vector3(0, 0, -6))
	# A deep apse, with the roof held up by ribs above a recessed entrance.
	Kit.box(hall, Vector3(28, 1.78, 11.7), Vector3(0, 0.52, -5.53), rock)
	Kit.box(hall, Vector3(24.5, 11.6, 6.1), Vector3(0, 5.74, -8.18), marble)
	Kit.box(hall, Vector3(9.45, 9.97, 0.57), Vector3(0, 5.46, -5.14), _shadow())
	Kit.pyramid(hall, 26.1, 3.25, 10.35, Vector3(0, 13.46, -6.2), patina, 0.71)
	Kit.box(hall, Vector3(26.6, 0.53, 10.8), Vector3(0, 11.83, -6.2), rock)
	Kit.box(hall, Vector3(26.74, 0.23, 10.9), Vector3(0, 11.52, -6.2), _bronze())
	Kit.cyl(hall, 5.22, 2.0, Vector3(0, 14.42, -6.8), rock, 16)
	Kit.sphere(hall, 5.06, Vector3(0, 14.98, -6.8), patina, Vector3(1, 0.78, 1))
	for i: int in 12:
		var rib := _pivot(hall, Vector3(0, 14.98, -6.8), 30 * i)
		var start := Vector3(0, 0, 5.09)
		for j: int in range(1, 8):
			var t := j * PI / 14.0
			var end := Vector3(0, 3.98 * sin(t), 5.09 * cos(t))
			_span(rib, start, end, 0.087, _bronze(), 1, 5)
			start = end
	for j: int in 11:
		var x := (j - 5) * 2.43
		_span(hall, Vector3(x, 11.89, -0.93), Vector3(x * 0.71, 15.13, -2.47), 0.11, _bronze(), 0.71, 5)
	Kit.cyl(hall, 0.67, 2.19, Vector3(0, 19.26, -6.8), _bronze(), 8, 0.047)
	for s: float in SIDES:
		Kit.box(hall, Vector3(8.23, 10.61, 6.12), Vector3(s * 8.65, 5.83, -3.89), rock)
		Kit.box(hall, Vector3(8.43, 9.27, 0.64), Vector3(s * 8.67, 6.15, -0.76), dark)
		for j: int in 3:
			var col := _pivot(hall, Vector3(s * (4.65 + j * 4.03), 0, -0.29))
			Kit.cyl(col, 0.82, 10.48, Vector3(0, 6.4, 0), marble, 8, 0.74)
			for y: float in [2.18, 10.92]:
				Kit.cyl(col, 0.93, 0.43, Vector3(0, y, 0), patina, 8)
		for j: int in 2:
			var script := j if s < 0.0 else j + 2
			var plate := _pivot(hall, Vector3(s * (6.63 + j * 4.03), 6.24, -0.16))
			_archive_tablet(plate, script)
		# A split tower stands against the sea. Its companion lost its crown.
		var tower := _pivot(hall, Vector3(13 * s, 0, -5.4))
		var ht := 14.26 if s > 0 else 17.12
		Kit.cyl(tower, 3.53, ht + 1.1, Vector3(0, ht * 0.5 - 0.55, 0), rock, 8, 0.73)
		for y: float in [1.8, 4.3, ht - 1.5, ht - 0.85]:
			Kit.cyl(tower, 3.64 - y * 0.05, 0.36, Vector3(0, y, 0), _bronze(), 8)
		for j: int in 8:
			var rib := _pivot(tower, Vector3.ZERO, j * 45)
			var cap := 0.21 + sin(j * 1.12) * 1.67 if s > 0 else 2.17
			_span(rib, Vector3(0, 0, 3.2), Vector3(0, ht + cap, 2.27), 0.51, marble, 0.68, 5)
			_span(rib, Vector3(0, 4.78, 3.37), Vector3(0, ht - 2.12, 2.91), 0.09, light, 0.72, 5)
		if s < 0:
			Kit.cyl(tower, 2.64, 2.11, Vector3(0, ht + 0.72, 0), patina, 8, 0.53)
			Kit.cyl(tower, 1.61, 4.11, Vector3(0, ht + 3.82, 0), _bronze(), 8, 0.017)
	for i: int in 15:
		var angle := PI * (i + 0.5) / 15
		var arc := _pivot(hall, Vector3(0, 7.1, -2.17))
		arc.rotation.z = angle - PI * 0.5
		Kit.box(arc, Vector3(1.08, 1.19, 4.86), Vector3(0, 4.34, 0), marble)
		Kit.box(arc, Vector3(1.09, 0.18, 0.29), Vector3(0, 4.57, 2.42), patina)
	for j: int in 3:
		Kit.torus(hall, 1.43 + j * 0.43, 1.59 + j * 0.43, Vector3(0, 13.07, -0.29), light if j == 0 else _bronze(), Vector3(90, 0, 0), 40)
	Kit.cyl(hall, 2.27, 2.31, Vector3(0, 13.07, -1.68), patina, 36, 1.0, Vector3(90, 0, 0))
	for j: int in 4:
		var seal := _pivot(hall, Vector3(0, 13.07, -0.21))
		seal.rotation.z = j * PI * 0.5
		Kit.cyl(seal, 0.24, 0.38, Vector3(0, 0.89, 0), light, 8, 0.49, Vector3(90, 0, 0))
		_span(seal, Vector3(0, 0.89, 0), Vector3(0.89, 0, 0), 0.049, light, 1.05, 5)
	Kit.sphere(hall, 0.18, Vector3(0, 13.07, -0.14), light)
	_steps(hall, Vector3(0, 1.44, 0.33), 9.63, 3.18, 7)
	Kit.cyl(n, 11.16, 0.42, Vector3(0, -0.14, 1), _tiles(), 32)
	for radius: float in [3.59, 7.32, 8.96]:
		Kit.torus(n, radius, radius + 0.12, Vector3(0, 0.08, 1), patina)
	for i: int in 10:
		var a := PI * i / 9.0
		var h: float = [6.0, 6.0, 3.0, 6.0, 1.5, 6.0, 4.0, 6.0, 2.2, 6.0][i]
		var g := _pivot(n, Vector3(cos(a) * 12.0, 0, sin(a) * 10.0 + 1.0), -90 - rad_to_deg(a))
		Kit.cyl(g, 1.08, 0.69, Vector3(0, 0.18, 0), dark, 8)
		Kit.cyl(g, 0.78, h, Vector3(0, 0.5 * h, 0), marble, 8, 0.79)
		Kit.cyl(g, 0.91, 0.18, Vector3(0, 0.61, 0), patina, 8)
		if h >= 6:
			Kit.cyl(g, 0.73, 0.62, Vector3(0, h - 0.18, 0), patina, 8, 1.42)
			Kit.box(g, Vector3(1.92, 0.42, 1.84), Vector3(0, h + 0.33, 0), marble)
		else:
			Kit.cyl(g, 0.67, 2.27, Vector3(0.32, 0.5, -1.87), marble, 8, 1.1, Vector3(83, 22, 15))
	# At the centre, the projection is a live shader, visible through its orbits.
	var orb := _pivot(n, Vector3(0, 0, 3))
	Kit.cyl(orb, 2.32, 0.55, Vector3(0, 0.32, 0), rock, 12, 0.82)
	Kit.cyl(orb, 1.58, 0.21, Vector3(0, 0.68, 0), _bronze(), 12)
	Kit.cyl(orb, 0.97, 1.32, Vector3(0, 1.39, 0), patina, 8, 0.46)
	Kit.cyl(orb, 0.91, 0.19, Vector3(0, 2.06, 0), light, 8)
	var projection := ShaderMaterial.new()
	projection.shader = preload("res://shaders/archive_projection.gdshader")
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	var image := MeshInstance3D.new()
	image.mesh = sphere
	image.material_override = projection
	image.position = Vector3(0, 4.27, 0)
	image.scale = Vector3.ONE * 3.42
	image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(image)
	Kit.sphere(orb, 0.32, image.position, light)
	for i: int in 3:
		var orbit := _pivot(orb, image.position, i * 60)
		orbit.rotation_degrees.x = 56
		Kit.torus(orbit, 2.09, 2.126, Vector3.ZERO, light)
		Kit.sphere(orbit, 0.139, Vector3(2.1, 0, 0), light)
	Kit.omni(orb, Vector3(0, 3.51, 0), Color("#5fd3ff"), 3.8, 15.4)
	Kit.omni(hall, Vector3(0, 5.81, -2.76), Color("#5fd3ff"), 4.9, 11.0)
	finish(n)

static func _archive_tablet(n: Node3D, alphabet: int) -> void:
	var hue: Color = [Color("#dca67c"), Color("#71d8ef"), Color("#7deabe"), Color("#c7acf6")][alphabet]
	var rune := Kit.mat("gw_dialect_%d" % alphabet, hue, 0.42, 0.37, hue, 0.83)
	Kit.box(n, Vector3(2.35, 7.52, 0.92), Vector3(0, 0, -0.46), _ink())
	for s: float in SIDES:
		Kit.box(n, Vector3(0.11, 7.62, 0.17), Vector3(s * 1.16, 0, 0), _bronze())
		Kit.box(n, Vector3(2.34, 0.19, 0.17), Vector3(0, s * 3.78, 0), _bronze())
	for i: int in 9:
		for j: int in 3:
			var p := Vector3((j - 1) * 0.68, (4 - i) * 0.79, 0.04)
			var signpost := _pivot(n, p)
			signpost.rotation_degrees.z = ((i + j * j + i * j) % 4) * 90.0
			match alphabet:
				0:
					_span(signpost, Vector3(-0.24, -0.22, 0), Vector3(0, 0.26, 0), 0.038, rune, 0.82, 5)
					_span(signpost, Vector3(0, 0.26, 0), Vector3(0.23, -0.09, 0), 0.038, rune, 0.82, 5)
					Kit.box(signpost, Vector3(0.29, 0.06, 0.08), Vector3(0.1, -0.19, 0), rune)
				1:
					Kit.box(signpost, Vector3(0.065, 0.52, 0.065), Vector3.ZERO, rune)
					Kit.box(signpost, Vector3(0.52, 0.062, 0.065), Vector3(0, -0.12, 0), rune)
					Kit.box(signpost, Vector3(0.33, 0.062, 0.065), Vector3(0.12, 0.13, 0), rune)
				2:
					Kit.cyl(signpost, 0.18, 0.093, Vector3(0.06, 0.08, 0), rune, 6, 0.78, Vector3(90, 0, 0))
					Kit.box(signpost, Vector3(0.43, 0.063, 0.065), Vector3(0, -0.19, 0), rune)
				3:
					for k: int in 3:
						Kit.box(signpost, Vector3(0.068, 0.26 + k * 0.11, 0.065), Vector3((k - 1) * 0.17, 0, 0), rune)
