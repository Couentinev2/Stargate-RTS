class_name ShipModels
extends RefCounted
## Procedural spacecraft: Ha'tak and Prometheus (capital ships seen high above a planet), X-302 and Al'kesh (aircraft).
## Original kitbashed shapes, sized in metres: a Ha'tak spans about 90 m, the Prometheus about 70 m long.

static func _hull_g() -> Material: return Kit.mat("s_hull_g", Color(0.3, 0.24, 0.17), 0.45, 0.8)
static func _hull_g2() -> Material: return Kit.mat("s_hull_g2", Color(0.2, 0.16, 0.12), 0.5, 0.7)
static func _gold() -> Material: return Kit.mat("s_gold", Color(0.95, 0.72, 0.26), 0.25, 1.0)
static func _glow_o() -> Material: return Kit.mat("s_glow_o", Color(1.0, 0.5, 0.15), 0.3, 0.0, Color(1.0, 0.45, 0.12), 5.0)
static func _hull_t() -> Material: return Kit.tmat("s_hull_t", "metal_plates", Color(0.6, 0.63, 0.66), 0.08, 0.6, 0.7)
static func _hull_t2() -> Material: return Kit.mat("s_hull_t2", Color(0.32, 0.34, 0.37), 0.5, 0.6)
static func _glow_b() -> Material: return Kit.mat("s_glow_b", Color(0.6, 0.85, 1.0), 0.3, 0.0, Color(0.55, 0.8, 1.0), 5.0)
static func _dark() -> Material: return Kit.mat("s_dark", Color(0.05, 0.06, 0.07), 0.4, 0.4)

static func build(type: String) -> Node3D:
	var n: Node3D = Node3D.new()
	match type:
		"hatak": _hatak(n)
		"prometheus": _prometheus(n)
		"x302": _x302(n)
		"alkesh": _alkesh(n)
	return n

static func _hatak(n: Node3D) -> void:
	var hull: Material = _hull_g()
	var hull2: Material = _hull_g2()
	var gold: Material = _gold()
	var glow: Material = _glow_o()
	# broad stepped deck: a central platform, two swept wings and three forward prongs
	Kit.box(n, Vector3(44, 5, 50), Vector3(0, 0, 0), hull)
	Kit.box(n, Vector3(36, 3, 42), Vector3(0, -3.5, -2), hull2)
	for sx: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(30, 4, 36), Vector3(sx * 30, -0.5, -10), hull, Vector3(0, sx * 28.0, 0))
		Kit.box(n, Vector3(22, 2.5, 28), Vector3(sx * 30, -3.6, -10), hull2, Vector3(0, sx * 28.0, 0))
		Kit.box(n, Vector3(8, 3.5, 26), Vector3(sx * 17, 0, 34), hull, Vector3(0, sx * -6.0, 0))
		Kit.box(n, Vector3(1.2, 0.6, 22), Vector3(sx * 17, 1.9, 34), gold, Vector3(0, sx * -6.0, 0))
		# outer spires
		Kit.pyramid(n, 4, 12, 4, Vector3(sx * 40, 6, -22), gold, 0.15)
		for j: int in 5:
			Kit.sphere(n, 0.7, Vector3(sx * (12 + j * 6), -4.9, -6 - j * 4), glow)
	Kit.box(n, Vector3(8, 3.5, 30), Vector3(0, 0, 38), hull)
	Kit.box(n, Vector3(1.2, 0.6, 26), Vector3(0, 1.9, 38), gold)
	# the golden pyramid
	Kit.box(n, Vector3(30, 1.5, 30), Vector3(0, 3.2, -4), hull2)
	Kit.pyramid(n, 26, 20, 26, Vector3(0, 13.5, -4), gold, 0.0)
	Kit.pyramid(n, 3.4, 2.6, 3.4, Vector3(0, 24.0, -4), glow, 0.0)
	# gold trim bands on the deck edges
	Kit.box(n, Vector3(44.5, 0.6, 0.8), Vector3(0, 2.6, 25), gold)
	Kit.box(n, Vector3(44.5, 0.6, 0.8), Vector3(0, 2.6, -25), gold)
	# engines along the stern and running lights underneath
	for i: int in 7:
		Kit.sphere(n, 1.6, Vector3(-18 + i * 6, -1, -26), glow, Vector3(1, 0.6, 0.5))
	for i2: int in 6:
		Kit.sphere(n, 0.6, Vector3(-15 + i2 * 6, -5.4, 12), glow)
	Kit.omni(n, Vector3(0, -8, 0), Color(1.0, 0.55, 0.2), 6.0, 40.0)
	Kit.omni(n, Vector3(0, 26, -4), Color(1.0, 0.6, 0.25), 4.0, 22.0)

static func _prometheus(n: Node3D) -> void:
	var hull: Material = _hull_t()
	var hull2: Material = _hull_t2()
	var glow: Material = _glow_b()
	var dark: Material = _dark()
	# long main hull with a tapered bow
	Kit.box(n, Vector3(12, 7, 48), Vector3(0, 0, -4), hull)
	Kit.box(n, Vector3(10, 5.5, 14), Vector3(0, -0.5, 26), hull, Vector3(8, 0, 0))
	Kit.pyramid(n, 9, 12, 5, Vector3(0, -0.8, 37), hull2, 0.3, 0.0).rotation_degrees = Vector3(90, 0, 0)
	Kit.box(n, Vector3(14, 1.4, 40), Vector3(0, -3.8, -2), hull2)
	# bridge tower aft
	Kit.box(n, Vector3(6, 5, 10), Vector3(0, 5.8, -14), hull)
	Kit.box(n, Vector3(5.6, 1.2, 0.3), Vector3(0, 7.0, -8.9), Kit.mat("s_bridge", Color(0.3, 0.6, 0.9), 0.2, 0.0, Color(0.4, 0.75, 1.0), 2.5))
	Kit.box(n, Vector3(0.4, 4, 0.4), Vector3(1.5, 10.0, -15), hull2)
	# flank hangar bays (X-302s launch from here)
	for sx: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(5, 4, 26), Vector3(sx * 8.5, -1.2, -4), hull2)
		Kit.box(n, Vector3(0.3, 2.4, 10), Vector3(sx * 11.1, -1.2, 2), dark)
		# engine nacelles
		Kit.cyl(n, 2.4, 16, Vector3(sx * 9.5, 1.5, -26), hull, 12, 1.0, Vector3(90, 0, 0))
		Kit.sphere(n, 2.1, Vector3(sx * 9.5, 1.5, -34.2), glow, Vector3(1, 1, 0.4))
		# rail gun rows along the spine
		for j: int in 3:
			Kit.box(n, Vector3(0.5, 0.5, 4), Vector3(sx * 3.5, 4.0, 4 + j * 7), hull2)
	Kit.sphere(n, 2.6, Vector3(0, 0, -28.4), glow, Vector3(1.6, 1, 0.4))
	for i: int in 8:
		Kit.sphere(n, 0.35, Vector3(-6.2, -1 + (i % 2) * 2.0, -20 + i * 5), glow)
		Kit.sphere(n, 0.35, Vector3(6.2, -1 + (i % 2) * 2.0, -20 + i * 5), glow)
	Kit.omni(n, Vector3(0, 0, -34), Color(0.55, 0.8, 1.0), 6.0, 30.0)
	Kit.omni(n, Vector3(0, -8, 0), Color(0.7, 0.85, 1.0), 2.5, 30.0)

static func _x302(n: Node3D) -> void:
	var hull: Material = Kit.mat("s_x302", Color(0.46, 0.48, 0.5), 0.45, 0.6)
	var dark: Material = _dark()
	var glow: Material = _glow_b()
	Kit.sphere(n, 0.7, Vector3(0, 0, 0.2), hull, Vector3(0.75, 0.55, 3.2))
	Kit.sphere(n, 0.4, Vector3(0, 0.3, 1.2), Kit.mat("s_canopy", Color(0.05, 0.08, 0.1), 0.05, 0.6, Color(0.2, 0.4, 0.6), 0.4), Vector3(0.8, 0.6, 1.8))
	for sx: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(2.6, 0.12, 1.8), Vector3(sx * 1.6, -0.1, -0.6), hull, Vector3(0, sx * -30.0, sx * -4.0))
		Kit.box(n, Vector3(0.12, 1.1, 1.0), Vector3(sx * 0.8, 0.55, -1.7), hull, Vector3(0, 0, sx * 18.0))
		Kit.cyl(n, 0.28, 1.6, Vector3(sx * 0.55, -0.15, -1.6), dark, 8, 1.0, Vector3(90, 0, 0))
		Kit.sphere(n, 0.26, Vector3(sx * 0.55, -0.15, -2.45), glow, Vector3(1, 1, 0.6))
		Kit.cyl(n, 0.06, 0.8, Vector3(sx * 2.4, -0.15, -0.2), dark, 5, 1.0, Vector3(90, 0, 0))
	Kit.box(n, Vector3(0.7, 0.04, 0.3), Vector3(0, 0.36, -0.6), Kit.mat("b_blue", Color(0.14, 0.3, 0.62), 0.6))

static func _alkesh(n: Node3D) -> void:
	var hull: Material = _hull_g()
	var hull2: Material = _hull_g2()
	var gold: Material = _gold()
	var glow: Material = _glow_o()
	Kit.box(n, Vector3(3.4, 1.6, 6.0), Vector3(0, 0, 0), hull)
	Kit.box(n, Vector3(2.6, 1.2, 2.2), Vector3(0, -0.1, 3.6), hull, Vector3(12, 0, 0))
	Kit.sphere(n, 0.9, Vector3(0, 0.2, 4.3), Kit.mat("g_canopy", Color(0.5, 0.35, 0.1), 0.1, 0.9, Color(1.0, 0.6, 0.2), 0.4), Vector3(1.2, 0.6, 1.0))
	Kit.box(n, Vector3(2.4, 0.9, 4.6), Vector3(0, 1.2, -0.6), hull2)
	for sx: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(3.6, 0.35, 3.4), Vector3(sx * 3.0, -0.2, -0.8), hull, Vector3(0, sx * -12.0, sx * -10.0))
		Kit.box(n, Vector3(3.4, 0.1, 0.3), Vector3(sx * 3.0, 0.0, 0.8), gold, Vector3(0, sx * -12.0, sx * -10.0))
		Kit.sphere(n, 0.45, Vector3(sx * 1.0, 0, -3.1), glow, Vector3(1, 1, 0.6))
		Kit.box(n, Vector3(0.6, 0.6, 1.0), Vector3(sx * 4.4, -0.5, -0.4), hull2)
	Kit.box(n, Vector3(3.5, 0.2, 0.3), Vector3(0, 0.85, 2.9), gold)
	Kit.omni(n, Vector3(0, 0, -3.6), Color(1.0, 0.5, 0.15), 1.8, 7.0)
