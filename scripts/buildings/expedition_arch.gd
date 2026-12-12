class_name ExpeditionArch
extends RefCounted
## Modular expedition buildings. Local +Z is the public entrance and Y=0 is
## the terrain. Everything here is visual; the game owns placement and level.

const STENCIL: Font = preload("res://assets/fonts/SairaStencilOne-Regular.ttf")
const PAINT: Shader = preload("res://shaders/expedition_alloy.gdshader")
const GLAZING: Shader = preload("res://shaders/expedition_glass.gdshader")
const SIDES := [-1.0, 1.0]
const FORE := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)
static var _profiles: Dictionary = {}
static var _sage: Material
static var _slate: Material
static var _ivory: Material
static var _bronze: Material
static var _trim: Material
static var _black: Material
static var _deck: Material
static var _orange: Material
static var _glass: Material
static var _lit: Material
static var _warm: Material
static var _lamp: Material
static var _alert: Material
static var _power: Material
static var _canvas: Material

static func _paint(color: String, spacing: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.set_shader_parameter("weather", Kit.tex("metal_plates", "rough"))
	m.set_shader_parameter("enamel", Color(color))
	m.set_shader_parameter("panel_size", spacing)
	return m

static func _pane(color: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLAZING
	m.set_shader_parameter("weather", Kit.tex("metal_plates", "rough"))
	m.set_shader_parameter("light_color", Color(color))
	return m

static func _stock() -> void:
	if _sage != null:
		return
	_sage = _paint("#828e79", 1.12)
	_slate = _paint("#4e6170", 0.96)
	_ivory = _paint("#d6d9ca", 1.36)
	_bronze = _paint("#b18a54", 1.45)
	_trim = Kit.mat("ea_trim", Color("#697276"), 0.52, 0.48)
	_black = Kit.mat("ea_black", Color("#21282c"), 0.69, 0.27)
	_deck = Kit.tmat("ea_deck", "concrete_floor", Color("#a4a49d"), 0.23)
	_orange = _paint("#e18a38", 1.54)
	_glass = _pane("#5496b2")
	_lit = _pane("#ffac5e")
	_warm = Kit.mat("ea_warm", Color("#bd753b"), 0.25, 0.16, Color("#ffb96b"), 1.8)
	_lamp = Kit.mat("ea_led", Color("#acd4e1"), 0.21, 0.12, Color("#b6edff"), 2.6)
	_alert = Kit.mat("ea_alert", Color("#b24729"), 0.43, 0.14, Color("#ff4921"), 2.5)
	_power = Kit.mat("ea_power", Color("#31a08a"), 0.22, 0.13, Color("#2af7ab"), 1.38)
	_canvas = Kit.tmat("ea_canvas", "canvas", Color("#b8ad8f"), 0.49)

static func build(n: Node3D, type: String, w: float, d: float) -> bool:
	_stock()
	match type:
		"fob": _outpost(n)
		"quarters": _quarters(n)
		"supply_depot": _depot(n)
		"field_kitchen": _galley(n)
		"barracks": _barracks(n, w, d)
		"armory": _armory(n)
		"research_lab": _lab(n)
		"mg_nest", "plasma_turret", "odb": _defence(n, type)
		"requisitions": _requisitions(n)
		"fabrication": _workshop(n)
		"infirmary": _medical(n)
		"naq_generator": _reactor(n)
		"research_complex": _campus(n)
		"hangar": _hangar(n)
		"shipyard": _dry_dock(n)
		"naq_mine": _mine(n)
		_: return false
	preload("res://scripts/world/static_detail.gd").flatten(n)
	if type == "hangar":
		# The parked craft owns an already-batched PackedScene. Keep that
		# hierarchy intact rather than reparenting its meshes into the roof.
		var craft := ShipModels.build("x302")
		craft.position = Vector3(0, 1.3, 2.13)
		n.add_child(craft)
	return true

static func _group(n: Node3D, p: Vector3, yaw: float = 0.0, label: String = "") -> Node3D:
	var g := Node3D.new()
	if not label.is_empty():
		g.name = label
	g.position = p
	g.rotation_degrees.y = yaw
	n.add_child(g)
	return g

## Extrude a convex cross-section in the XY plane. Keep the side normals
## separate to give folded sheet metal and clipped corners crisp highlights.
static func _extrude(n: Node3D, p: Vector3, points: PackedVector2Array, depth: float, mat: Material) -> MeshInstance3D:
	var key := [points, depth]
	if not _profiles.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var t := Vector3.BACK * depth * 0.5
		var scale := Vector3.ONE
		var start := Vector3(points[0].x, points[0].y, 0)
		for i: int in points.size():
			var j: int = (i + 1) % points.size()
			var a := Vector3(points[i].x, points[i].y, 0)
			var b := Vector3(points[j].x, points[j].y, 0)
			var norm := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
			Kit._quad(st, [a - t, a + t, b + t, b - t], norm, scale)
			if i > 0 and j != 0:
				Kit._tri(st, [start + t, a + t, b + t], Vector3.BACK, scale)
				Kit._tri(st, [start - t, a - t, b - t], Vector3.FORWARD, scale)
		_profiles[key] = st.commit()
	return Kit._mi(n, _profiles[key], mat, p, Vector3.ONE, Vector3.ZERO)

## A bed or enclosure with 45-degree plan corners, centred on p.
static func _case(n: Node3D, p: Vector3, w: float, h: float, d: float, clip: float, mat: Material) -> void:
	var x := w * 0.5
	var z := d * 0.5
	var a := x - clip
	var b := z - clip
	_extrude(n, p, PackedVector2Array([
		Vector2(-a, -z), Vector2(a, -z), Vector2(x, -b), Vector2(x, b),
		Vector2(a, z), Vector2(-a, z), Vector2(-x, b), Vector2(-x, -b)
	]), h, mat).rotation_degrees.x = -90.0

static func _beam(n: Node3D, a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	var bar := Kit.box(n, Vector3(width, (b - a).length(), width), (a + b) * 0.5, mat)
	bar.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled_local(bar.scale)

static func _stencil(n: Node3D, p: Vector3, letters: String, height: float, roof: bool = false, dark: bool = false) -> void:
	var decal := Label3D.new()
	decal.text = letters
	decal.font = STENCIL
	decal.font_size = 80
	decal.pixel_size = height / 80.0
	decal.position = p
	decal.rotation_degrees.x = -90.0 if roof else 0.0
	decal.modulate = Color("#26363c") if dark else Color("#e6e9d7")
	decal.outline_size = 0
	decal.double_sided = false
	decal.shaded = true
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(decal)

static func _base(n: Node3D, w: float, d: float) -> void:
	_case(n, Vector3(0, -0.13, 0), w - 0.25, 0.52, d - 0.25, 0.61, _black)
	_case(n, Vector3(0, 0.12, 0), w - 0.12, 0.16, d - 0.12, 0.65, _deck)
	for s: float in SIDES:
		Kit.box(n, Vector3(0.64, 0.09, 0.16), Vector3(s * (w * 0.5 - 1.2), 0.185, d * 0.5 - 0.15), _orange)

static func _window(n: Node3D, p: Vector3, width: float, height: float, panes: int, yaw: float = 0.0, warm: bool = false) -> void:
	var g := _group(n, p, yaw)
	Kit.box(g, Vector3(width + 0.16, height + 0.22, 0.20), Vector3.ZERO, _black)
	Kit.box(g, Vector3(width, height, 0.06), Vector3(0, 0, 0.11), _lit if warm else _glass)
	for i: int in range(1, panes):
		Kit.box(g, Vector3(0.072, height, 0.1), Vector3(width * (float(i) / panes - 0.5), 0, 0.15), _trim)
	Kit.box(g, Vector3(width + 0.28, 0.09, 0.36), Vector3(0, height * 0.5 + 0.09, 0.07), _slate)
	Kit.box(g, Vector3(width + 0.15, 0.055, 0.25), Vector3(0, -height * 0.5 - 0.07, 0.09), _trim)

static func _hatch(n: Node3D, p: Vector3, width: float = 1.34, height: float = 2.16) -> void:
	var g := _group(n, p)
	Kit.box(g, Vector3(width + 0.33, height + 0.20, 0.26), Vector3(0, height * 0.5 + 0.08, 0), _black)
	for s: float in SIDES:
		Kit.box(g, Vector3(width * 0.5 - 0.045, height, 0.13), Vector3(width * s * 0.25, height * 0.5, 0.13), _slate)
		Kit.box(g, Vector3(width * 0.35, height * 0.18, 0.07), Vector3(width * s * 0.25, height * 0.71, 0.19), _glass)
		Kit.box(g, Vector3(0.085, height * 0.38, 0.10), Vector3(s * (width * 0.5 + 0.10), height * 0.35, 0.13), _orange)
		Kit.box(g, Vector3(width * 0.39, height * 0.26, 0.035), Vector3(width * s * 0.25, height * 0.24, 0.21), _black)
		Kit.box(g, Vector3(width * 0.35, height * 0.23, 0.036), Vector3(width * s * 0.25, height * 0.24, 0.22), _trim)
		Kit.box(g, Vector3(0.056, 0.25, 0.064), Vector3(s * 0.11, height * 0.49, 0.22), _ivory)
	Kit.box(g, Vector3(0.16, 0.24, 0.145), Vector3(width * 0.5 + 0.11, 1.45, 0.16), _trim)
	Kit.box(g, Vector3(0.075, 0.055, 0.04), Vector3(width * 0.5 + 0.11, 1.49, 0.23), _power)
	Kit.box(g, Vector3(width * 0.71, 0.07, 0.08), Vector3(0, height + 0.09, 0.145), _lamp)
	Kit.box(g, Vector3(width + 0.26, 0.13, 0.6), Vector3(0, 0.045, 0.29), _trim)

static func _fan(n: Node3D, p: Vector3, radius: float) -> void:
	Kit.cyl(n, radius, 0.23, p + Vector3.UP * 0.09, _trim, 16)
	Kit.cyl(n, radius * 0.85, 0.06, p + Vector3.UP * 0.21, _black, 16)
	for i: int in 3:
		Kit.box(n, Vector3(radius * 1.6, 0.04, radius * 0.18), p + Vector3.UP * 0.25, _trim, Vector3(0, i * 60.0, 0))
	Kit.cyl(n, radius * 0.27, 0.08, p + Vector3.UP * 0.26, _black, 8)
	for i: int in range(-2, 3):
		Kit.box(n, Vector3(radius * 1.74, 0.025, 0.026), p + Vector3(0, 0.279, radius * i * 0.235), _black)
	Kit.torus(n, radius * 0.82, radius * 0.98, p + Vector3.UP * 0.237, _trim, Vector3.ZERO, 16)

static func _vent(n: Node3D, p: Vector3, w: float, yaw: float = 0.0) -> void:
	var g := _group(n, p, yaw)
	Kit.box(g, Vector3(w, 0.61, 0.24), Vector3.ZERO, _black)
	for i: int in 5:
		Kit.box(g, Vector3(w - 0.10, 0.057, 0.16), Vector3(0, i * 0.10 - 0.2, 0.14), _trim, Vector3(18, 0, 0))

static func _rail(n: Node3D, a: Vector3, b: Vector3) -> void:
	for h: float in [0.43, 0.8]:
		_beam(n, a + Vector3.UP * h, b + Vector3.UP * h, 0.055, _orange if h > 0.5 else _trim)
	var count := ceili(a.distance_to(b) / 1.58)
	for i: int in count + 1:
		Kit.box(n, Vector3(0.065, 0.84, 0.065), a.lerp(b, float(i) / count) + Vector3.UP * 0.39, _trim)

static func _caution(n: Node3D, p: Vector3, width: float) -> void:
	Kit.box(n, Vector3(width, 0.17, 0.11), p, _black)
	var count := roundi(width / 0.32)
	for i: int in count:
		var x := width * ((i + 0.5) / count - 0.5)
		Kit.box(n, Vector3(0.12, 0.18, 0.018), p + Vector3(x, 0, 0.063), _orange, Vector3(0, 0, -31))

static func _cargo(n: Node3D, p: Vector3, w: float, h: float, d: float, tint: Material) -> void:
	_case(n, p + Vector3.UP * (h * 0.5), w, h, d, 0.08, tint)
	for s: float in SIDES:
		Kit.box(n, Vector3(0.08, h + 0.03, d + 0.04), p + Vector3(s * w * 0.32, h * 0.5, 0), _black)
		Kit.box(n, Vector3(0.13, h * 0.19, 0.06), p + Vector3(s * w * 0.32, h * 0.67, d * 0.5 + 0.02), _trim)
	Kit.box(n, Vector3(w - 0.12, 0.042, d + 0.02), p + Vector3(0, h * 0.81, 0), _black)
	Kit.box(n, Vector3(w * 0.29, h * 0.19, 0.04), p + Vector3(0, h * 0.63, d * 0.5), _ivory)

static func _dish(n: Node3D, p: Vector3, r: float, yaw: float) -> void:
	Kit.cyl(n, 0.39 * r, 0.2 * r, p + Vector3.UP * (0.08 * r), _black)
	Kit.cyl(n, 0.24 * r, 0.85 * r, p + Vector3.UP * (0.54 * r), _trim, 8, 0.67)
	var g := _group(n, p + Vector3.UP * (1.05 * r), yaw)
	g.rotation_degrees.x = 42.0
	g.scale = Vector3.ONE * r
	# Concave spun reflector with a rolled lip and three stays.
	Kit.cyl(g, 0.41, 0.13, Vector3(0, -0.03, 0), _trim, 18, 1.24)
	for k: int in 3:
		var a: float = 0.37 + k * 0.21
		var h: float = 0.08 + k * 0.04
		var skin := CylinderMesh.new()
		skin.radial_segments = 24
		skin.rings = 0
		skin.cap_top = false
		skin.cap_bottom = false
		skin.top_radius = a + 0.21
		skin.bottom_radius = a
		skin.height = h
		var y: float = [0.11, 0.21, 0.35][k]
		Kit._mi(g, skin, _ivory, Vector3(0, y, 0), Vector3.ONE, Vector3.ZERO)
		var inner: CylinderMesh = skin.duplicate()
		inner.flip_faces = true
		Kit._mi(g, inner, _ivory, Vector3(0, y, 0), Vector3.ONE, Vector3.ZERO)
	Kit.cyl(g, 0.38, 0.06, Vector3(0, 0.06, 0), _ivory, 24)
	Kit.cyl(g, 0.11, 0.08, Vector3(0, 0.12, 0), _trim, 12)
	Kit.torus(g, 0.96, 1.02, Vector3(0, 0.43, 0), _trim, Vector3.ZERO, 24)
	for i: int in 3:
		var angle := TAU * float(i) / 3.0
		_beam(g, Vector3(sin(angle), 0.43, cos(angle)) * 0.92, Vector3(0, 1.07, 0), 0.04, _black)
	Kit.cyl(g, 0.1, 0.24, Vector3(0, 1.06, 0), _orange, 8)

static func _mast(n: Node3D, p: Vector3, h: float) -> void:
	Kit.cyl(n, 0.16, h, p + Vector3.UP * h * 0.5, _trim, 8, 0.26)
	Kit.cyl(n, 0.23, 0.42, p + Vector3.UP * 0.2, _black, 8)
	Kit.box(n, Vector3(0.84, 0.06, 0.08), p + Vector3.UP * h * 0.61, _trim)
	for s: float in SIDES:
		Kit.box(n, Vector3(0.12, h * 0.29, 0.12), p + Vector3(s * 0.35, h * 0.61, 0), _ivory)
	Kit.cyl(n, 0.078, 0.16, p + Vector3.UP * h, _alert, 8)

# ------------------------------------------------------------------ forward bases

static func _outpost(n: Node3D) -> void:
	_base(n, 10, 10)
	# Two offset prefabs behind a stair, capped by the cantilevered operations bridge.
	_case(n, Vector3(0, 0.43, -0.62), 8.83, 0.51, 6.72, 0.86, _slate)
	_case(n, Vector3(0, 1.97, -0.62), 8.32, 2.66, 6.27, 0.87, _sage)
	_case(n, Vector3(0, 3.34, -0.62), 8.68, 0.30, 6.57, 0.91, _black)
	_case(n, Vector3(0, 3.54, -0.62), 8.75, 0.18, 6.58, 0.91, _sage)
	_hatch(n, Vector3(0, 0.65, 2.54), 1.85)
	_rail(n, Vector3(-4.16, 3.61, -2.81), Vector3(-4.16, 3.61, 1.68))
	_rail(n, Vector3(-3.12, 3.61, -3.74), Vector3(2.38, 3.61, -3.74))
	_vent(n, Vector3(-2.01, 1.76, -3.75), 1.91, 180.0)
	_hatch(_group(n, Vector3(1.53, 0.62, -3.75), 180.0), Vector3.ZERO)
	for i: int in 3:
		Kit.box(n, Vector3(2.67, 0.15, 0.42), Vector3(0, 0.25 + i * 0.16, 3.98 - i * 0.39), _trim)
	for s: float in SIDES:
		_window(n, Vector3(s * 2.35, 2.05, 2.54), 1.62, 0.61, 2, 0, true)
		_window(n, Vector3(s * 4.16, 2.04, -0.7), 3.6, 0.61, 4, s * 90.0)
		_vent(n, Vector3(s * 4.15, 1.12, -1.62), 1.66, 90.0 * s)
		Kit.box(n, Vector3(1.52, 0.08, 0.081), Vector3(s * 2.36, 1.32, 2.53), _slate)
		_beam(n, Vector3(s * 1.22, 1.06, 4.01), Vector3(s * 1.22, 1.58, 2.89), 0.067, _orange)
		for z: float in [2.89, 4.01]:
			Kit.cyl(n, 0.049, 0.81, Vector3(s * 1.22, 1.18 if z < 3 else 0.66, z), _trim, 8)
		# Armoured corner guards painted in sections, with yellow end caps.
		Kit.box(n, Vector3(0.35, 2.92, 0.38), Vector3(s * 3.32, 1.85, 2.47), _slate)
		Kit.box(n, Vector3(0.37, 0.28, 0.40), Vector3(s * 3.32, 2.56, 2.47), _orange)
		_case(n, Vector3(s * 3.45, 0.58, 4.18), 2.24, 0.82, 0.63, 0.15, _slate)
		Kit.box(n, Vector3(1.80, 0.11, 0.55), Vector3(s * 3.45, 1.01, 4.18), _sage)
		Kit.box(n, Vector3(0.46, 0.11, 0.07), Vector3(s * 2.79, 0.78, 4.51), _warm)
	var bridge := _group(n, Vector3(1.20, 3.63, 0.07))
	_case(bridge, Vector3(0, 0.27, 0), 5.19, 0.59, 4.93, 1.0, _slate)
	_case(bridge, Vector3(0, 0.62, 0), 5.43, 0.14, 5.06, 1.0, _orange)
	_case(bridge, Vector3(0, 1.14, 0), 5.19, 0.9, 4.93, 1.0, _glass)
	_case(bridge, Vector3(0, 1.65, 0), 5.64, 0.23, 5.33, 1.07, _black)
	_case(bridge, Vector3(0, 1.83, 0), 5.47, 0.21, 5.22, 1.07, _ivory)
	_case(bridge, Vector3(0, 1.98, 0), 4.92, 0.12, 4.71, 0.91, _slate)
	for s: float in SIDES:
		for v: float in [-1.5, -0.50, 0.50, 1.5]:
			Kit.box(bridge, Vector3(0.095, 1.06, 0.13), Vector3(v, 1.14, s * 2.47), _black)
			Kit.box(bridge, Vector3(0.13, 1.06, 0.095), Vector3(s * 2.61, 1.14, v), _black)
	_stencil(bridge, Vector3(0, 2.065, 0.52), "SGC", 1.37, true)
	_stencil(bridge, Vector3(0, 0.29, 2.49), "S G C    /    01", 0.37)
	_fan(bridge, Vector3(-1.03, 2.04, -1.36), 0.51)
	_case(bridge, Vector3(0.79, 2.14, -1.37), 1.71, 0.24, 0.97, 0.17, _trim)
	for i: int in 8:
		Kit.box(bridge, Vector3(0.10, 0.065, 0.65), Vector3(0.14 + i * 0.185, 2.26, -1.37), _black)
	_dish(n, Vector3(-2.75, 3.62, -0.3), 1.52, -34.0)
	_mast(n, Vector3(3.05, 3.63, -3.19), 3.88)
	_cargo(n, Vector3(-3.05, 0.21, 3.31), 1.36, 0.82, 0.88, _bronze)
	Kit.omni(n, Vector3(0, 2.87, 3.39), Color("#ffbb70"), 1.1, 4.0)

## Stressed skin hut. A single radiused section is repeated as inset skin
## and raised ribs. The shallow radius lets the wall accept full-height doors.
static func _vault(n: Node3D, p: Vector3, w: float, height: float, d: float, mat: Material, ribs: int) -> void:
	var g := _group(n, p)
	var outline := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0)])
	var rise := height * 0.56
	for i: int in 13:
		var a := PI * float(i) / 12.0
		outline.append(Vector2(cos(a) * w * 0.5, height - rise + sin(a) * rise))
	_extrude(g, Vector3.ZERO, outline, d, mat)
	for i: int in ribs:
		var z := (d - 0.04) * (float(i) / (ribs - 1) - 0.5)
		var rib := _extrude(g, Vector3(0, 0, z), outline, 0.095, _slate)
		rib.scale = Vector3(1.035, 1.027, 1)
		# The end caps sit just proud of the framing so they remain readable.
		if i == 0 or i == ribs - 1:
			var cap := _extrude(g, Vector3(0, 0, z + signf(z) * 0.048), outline, 0.03, _sage)
			cap.scale = Vector3(0.92, 0.94, 1)
	Kit.box(g, Vector3(w + 0.12, 0.18, d + 0.04), Vector3(0, 0.07, 0), _slate)

static func _quarters(n: Node3D) -> void:
	_base(n, 6, 6)
	_vault(n, Vector3(0, 0.2, -0.46), 4.93, 3.0, 4.30, _canvas, 5)
	_hatch(n, Vector3(0, 0.2, 1.76), 1.13, 1.96)
	for s: float in SIDES:
		_window(n, Vector3(1.46 * s, 1.49, 1.75), 0.82, 0.53, 1, 0, true)
		_window(n, Vector3(s * 2.48, 1.22, -0.47), 2.8, 0.53, 3, 90.0 * s, true)
		Kit.box(n, Vector3(0.23, 0.06, 1.02), Vector3(s * 0.66, 3.32, 0.55), _ivory)
	Kit.box(n, Vector3(2.25, 0.16, 1.25), Vector3(0, 3.22, 0.55), _slate)
	_stencil(n, Vector3(0, 3.335, 0.6), "10", 0.82, true)
	_cargo(n, Vector3(1.76, 0.2, 2.31), 1.23, 0.57, 0.76, _sage)

static func _barracks(n: Node3D, w: float, d: float) -> void:
	_base(n, w, d)
	for s: float in SIDES:
		_vault(n, Vector3(s * 2.23, 0.2, -0.57), 2.82, 3.1, 5.93, _sage, 5)
		_window(n, Vector3(s * 2.23, 1.76, 2.47), 1.62, 0.67, 2, 0, true)
		_window(n, Vector3(s * 3.64, 1.35, -0.64), 3.37, 0.6, 4, s * 90.0)
		Kit.box(n, Vector3(1.86, 0.12, 0.23), Vector3(s * 2.23, 1.19, 2.57), _orange)
		_cargo(n, Vector3(s * 2.45, 0.2, 3.05), 1.48, 0.64, 0.88, _slate)
	var spine := _group(n, Vector3(0, 0, -0.27))
	_case(spine, Vector3(0, 2.07, 0), 2.73, 3.78, 6.53, 0.49, _slate)
	_case(spine, Vector3(0, 3.99, 0), 2.91, 0.24, 6.69, 0.48, _black)
	_case(spine, Vector3(0, 4.15, 0), 2.69, 0.17, 6.46, 0.50, _sage)
	_hatch(spine, Vector3(0, 0.2, 3.27), 1.54, 2.23)
	_stencil(spine, Vector3(0, 3.26, 3.29), "SG • 02", 0.5)
	_vent(n, Vector3(0, 2.11, -3.53), 1.61, 180.0)
	_caution(spine, Vector3(0, 2.76, 3.31), 1.73)
	# Three crisp chevrons identify training at tactical zoom.
	for i: int in 3:
		for s: float in SIDES:
			Kit.box(spine, Vector3(1.06, 0.052, 0.31), Vector3(s * 0.445, 4.26, 0.43 + i * 0.76), _ivory if i < 2 else _orange, Vector3(0, -s * 29.0, 0))
	_fan(spine, Vector3(0, 4.24, -0.96), 0.52)
	_mast(n, Vector3(-3.1, 0.19, 2.6), 4.76)

static func _armory(n: Node3D) -> void:
	_base(n, 8, 8)
	# A low, heavily recessed bunker with sloping buttresses and blast shutters.
	_case(n, Vector3(0, 1.99, -0.64), 6.49, 3.68, 5.94, 0.66, _slate)
	_case(n, Vector3(0, 3.82, -0.64), 6.95, 0.43, 6.16, 0.75, _black)
	_case(n, Vector3(0, 4.06, -0.64), 6.84, 0.25, 6.10, 0.72, _sage)
	for s: float in SIDES:
		for z: float in [-2.55, -0.53, 1.45]:
			Kit.box(n, Vector3(0.65, 3.63, 0.64), Vector3(s * 3.27, 1.91, z), _trim, Vector3(0, 0, s * 9.0))
		Kit.box(n, Vector3(0.29, 0.08, 4.82), Vector3(s * 2.18, 4.19, -0.6), _orange)
		_cargo(n, Vector3(s * 2.14, 0.2, 3.06), 1.54, 0.95, 1.1, _sage)
		_cargo(n, Vector3(s * 2.14, 1.16, 3.06), 1.3, 0.47, 0.86, _slate)
		_fan(n, Vector3(s * 1.37, 4.18, 1.17), 0.52)
	_hatch(n, Vector3(0, 0.21, 2.36), 2.67, 2.45)
	Kit.box(n, Vector3(4.75, 0.24, 0.79), Vector3(0, 3.23, 2.59), _trim)
	_caution(n, Vector3(0, 3.21, 2.97), 4.18)
	_vent(n, Vector3(0, 2.54, -3.61), 2.68, 180.0)
	for s: float in SIDES:
		_vent(n, Vector3(s * 3.25, 2.41, 0.46), 1.26, 90.0 * s)
	_stencil(n, Vector3(0, 4.22, -0.59), "A  /  3", 1.03, true)

static func _depot(n: Node3D) -> void:
	_base(n, 6, 6)
	# Open-sided cantilever transfer dock with two independent pallet lanes.
	for s: float in SIDES:
		Kit.box(n, Vector3(0.16, 0.07, 5.01), Vector3(1.66 * s, 0.23, 0.15), _orange)
		for z: float in [-2.37, 0.58]:
			Kit.box(n, Vector3(0.25, 3.22, 0.25), Vector3(s * 2.3, 1.79, z), _trim)
			_beam(n, Vector3(s * 2.3, 2.42, z), Vector3(s * 1.46, 3.22, z), 0.13, _orange)
	_case(n, Vector3(0, 3.34, -0.86), 5.43, 0.31, 3.96, 0.38, _black)
	_case(n, Vector3(0, 3.56, -0.86), 5.31, 0.25, 3.81, 0.38, _bronze)
	for x: float in [-2.0, -1.65, 1.65, 2.0]:
		Kit.box(n, Vector3(0.16, 0.07, 3.72), Vector3(x, 3.69, -0.86), _trim)
	_stencil(n, Vector3(0, 3.72, -0.52), "D-01", 0.96, true)
	Kit.box(n, Vector3(2.72, 0.1, 0.09), Vector3(0, 3.35, 1.14), _warm)
	for s: float in SIDES:
		for i: int in 3:
			_cargo(n, Vector3(s * 1.02, 0.21 + i * 0.84, -1.46), 1.88, 0.81, 1.82, _sage if i != 1 else _slate)
	_cargo(n, Vector3(-1.07, 0.21, 0.49), 1.89, 0.95, 1.65, _bronze)
	_cargo(n, Vector3(-1.09, 1.19, 0.49), 1.83, 0.72, 1.54, _sage)
	_cargo(n, Vector3(1.74, 0.21, 1.52), 1.44, 0.86, 1.41, _slate)
	Kit.omni(n, Vector3(0, 2.65, 0.29), Color("#ffcd8d"), 1.6, 4.0)

static func _galley(n: Node3D) -> void:
	_base(n, 6, 6)
	_case(n, Vector3(0, 1.51, -1.09), 5.05, 2.73, 3.08, 0.39, _sage)
	_case(n, Vector3(0, 2.95, -1.09), 5.32, 0.26, 3.28, 0.39, _slate)
	_window(n, Vector3(-0.57, 1.68, 0.48), 2.8, 0.84, 3, 0, true)
	Kit.box(n, Vector3(3.39, 0.2, 0.68), Vector3(-0.57, 1.12, 0.76), _trim)
	Kit.box(n, Vector3(4.99, 0.14, 1.86), Vector3(0, 2.58, 1.32), _canvas, Vector3(10, 0, 0))
	for s: float in SIDES:
		Kit.cyl(n, 0.045, 2.24, Vector3(s * 2.33, 1.29, 2.11), _trim, 8)
		Kit.box(n, Vector3(0.21, 0.15, 1.88), Vector3(s * 1.93, 2.59, 1.32), _bronze, Vector3(10, 0, 0))
		Kit.cyl(n, 0.32, 0.71, Vector3(1.71, 0.58, 1.49 + s * 0.37), _trim, 12)
		Kit.cyl(n, 0.35, 0.09, Vector3(1.71, 0.91, 1.49 + s * 0.37), _orange, 12)
	Kit.cyl(n, 0.21, 1.22, Vector3(1.6, 3.6, -1.82), _trim, 10)
	Kit.cyl(n, 0.34, 0.16, Vector3(1.6, 4.23, -1.82), _black, 10, 0.74)
	_fan(n, Vector3(0.5, 3.08, -1.81), 0.45)
	_stencil(n, Vector3(-0.67, 3.1, -0.48), "MESS", 0.74, true)
	_cargo(n, Vector3(-1.71, 0.21, 1.86), 0.98, 0.59, 0.78, _bronze)

# ------------------------------------------------------------------ SGC departments

static func _lab(n: Node3D) -> void:
	_base(n, 8, 8)
	# Analysis wing and circular clean room. The instrument bay is visible
	# through the ring of blue glass from every direction.
	_case(n, Vector3(0, 1.69, -0.5), 7.38, 3.06, 6.54, 0.74, _ivory)
	_case(n, Vector3(0, 3.14, -0.5), 7.60, 0.24, 6.76, 0.77, _slate)
	_case(n, Vector3(0, 3.32, -0.5), 7.24, 0.17, 6.44, 0.77, _sage)
	_hatch(n, Vector3(-1.7, 0.2, 2.78), 1.5)
	_window(n, Vector3(1.14, 1.84, 2.78), 3.0, 1.11, 4)
	_vent(n, Vector3(-1.62, 1.98, -3.77), 2.5, 180.0)
	_rail(n, Vector3(-3.3, 3.38, -2.89), Vector3(-3.3, 3.38, 1.65))
	for s: float in SIDES:
		_window(n, Vector3(s * 3.7, 1.84, -0.47), 4.09, 1.11, 6, s * 90.0)
		_fan(n, Vector3(-2.48, 3.40, s * 0.69 - 0.26), 0.53)
	var rotunda := _group(n, Vector3(0.93, 3.40, -0.61))
	Kit.cyl(rotunda, 2.15, 0.29, Vector3(0, 0.13, 0), _slate, 16, 0.95)
	Kit.cyl(rotunda, 1.91, 0.90, Vector3(0, 0.69, 0), _glass, 16)
	for i: int in 12:
		var a := TAU * i / 12.0
		Kit.cyl(rotunda, 0.084, 0.95, Vector3(sin(a) * 1.89, 0.69, cos(a) * 1.89), _black, 8)
	Kit.cyl(rotunda, 2.04, 0.38, Vector3(0, 1.28, 0), _ivory, 16, 0.88)
	Kit.cyl(rotunda, 1.61, 0.14, Vector3(0, 1.48, 0), _slate, 16)
	Kit.torus(rotunda, 1.35, 1.43, Vector3(0, 1.56, 0), _lamp, Vector3.ZERO, 24)
	_stencil(rotunda, Vector3(0, 1.59, 0), "LAB", 0.88, true)
	Kit.omni(n, Vector3(1.27, 2.27, 3.26), Color("#69cbff"), 1.25, 4.0)

static func _medical(n: Node3D) -> void:
	_base(n, 6, 6)
	var red := Kit.mat("ea_red", Color("#bd3a36"), 0.6)
	_case(n, Vector3(0, 1.61, -0.51), 5.44, 2.90, 4.39, 0.62, _ivory)
	_case(n, Vector3(0, 2.99, -0.51), 5.62, 0.32, 4.53, 0.64, _slate)
	_case(n, Vector3(0, 3.24, -0.51), 5.45, 0.21, 4.41, 0.64, _ivory)
	_hatch(n, Vector3(0, 0.2, 1.69), 1.7)
	for s: float in SIDES:
		_window(n, Vector3(s * 2.73, 1.95, -0.45), 2.59, 0.65, 3, s * 90.0)
		Kit.box(n, Vector3(0.05, 0.19, 2.98), Vector3(s * 2.73, 1.17, -0.45), red)
		Kit.box(n, Vector3(0.35, 0.37, 0.13), Vector3(1.61 * s, 1.9, 1.74), _lamp)
		Kit.cyl(n, 0.27, 1.53, Vector3(s * 2.13, 0.97, 2.08), _trim)
		Kit.cyl(n, 0.25, 0.21, Vector3(s * 2.13, 1.81, 2.08), _power, 12, 0.4)
	# Star of Life on a white disk and a red triage canopy.
	Kit.cyl(n, 1.56, 0.09, Vector3(0, 3.35, -0.36), _ivory, 24)
	for i: int in 3:
		Kit.box(n, Vector3(2.52, 0.035, 0.5), Vector3(0, 3.41 + 0.004 * i, -0.36), red, Vector3(0, float(i) * 60.0 + 30.0, 0))
	Kit.box(n, Vector3(2.66, 0.15, 1.04), Vector3(0, 2.71, 2.17), red)
	_stencil(n, Vector3(0, 3.00, 1.78), "MED", 0.34)
	Kit.omni(n, Vector3(0, 2.35, 2.62), Color("#a9edff"), 1.2, 4.0)

static func _requisitions(n: Node3D) -> void:
	_base(n, 6, 6)
	# Offset dispatcher's booth with a motorised belt and sorting lane.
	_case(n, Vector3(0, 1.58, -1.06), 5.25, 2.84, 3.25, 0.34, _sage)
	_case(n, Vector3(0, 3.05, -1.06), 5.46, 0.28, 3.47, 0.42, _slate)
	_case(n, Vector3(-1.18, 1.78, 0.84), 2.83, 3.22, 2.41, 0.40, _ivory)
	_case(n, Vector3(-1.18, 3.43, 0.84), 2.97, 0.23, 2.55, 0.40, _slate)
	_window(n, Vector3(-1.18, 2.03, 2.05), 1.73, 0.97, 3, 0, true)
	_window(n, Vector3(-2.61, 2.03, 0.84), 1.30, 0.97, 2, -90.0, true)
	_stencil(n, Vector3(-1.18, 3.58, 0.88), "QG", 0.9, true)
	Kit.box(n, Vector3(1.64, 1.94, 0.11), Vector3(1.37, 1.42, 0.6), _black)
	Kit.box(n, Vector3(1.45, 0.13, 0.16), Vector3(1.37, 2.54, 0.6), _warm)
	for s: float in SIDES:
		Kit.box(n, Vector3(0.11, 0.28, 2.28), Vector3(1.37 + s * 0.74, 0.83, 1.64), _orange)
		Kit.box(n, Vector3(0.12, 0.65, 0.12), Vector3(1.37 + s * 0.74, 0.5, 2.56), _trim)
	for i: int in 9:
		Kit.cyl(n, 0.092, 1.44, Vector3(1.37, 0.84, 0.77 + i * 0.22), _trim, 8, 1.0, ACROSS)
	_cargo(n, Vector3(1.37, 0.93, 1.68), 1.05, 0.76, 1.09, _bronze)
	var l2 := _group(n, Vector3.ZERO, 0, "L2")
	var l3 := _group(n, Vector3.ZERO, 0, "L3")
	_cargo(l2, Vector3(1.14, 3.18, -1.31), 1.74, 0.92, 1.93, _bronze)
	_mast(l3, Vector3(1.14, 4.1, -1.31), 1.92)
	Kit.box(l3, Vector3(1.42, 0.14, 0.15), Vector3(1.14, 3.85, -0.29), _power)

static func _workshop(n: Node3D) -> void:
	_base(n, 6, 6)
	# Open fabrication bay. Heavy crown, orange vertical press and feedstock.
	_case(n, Vector3(0, 1.76, -1.58), 5.19, 3.20, 2.31, 0.36, _slate)
	_window(n, Vector3(0, 1.87, -0.43), 3.56, 1.12, 4, 0, true)
	_case(n, Vector3(0, 3.44, -0.77), 5.47, 0.47, 4.02, 0.44, _sage)
	for s: float in SIDES:
		Kit.box(n, Vector3(0.71, 3.28, 1.44), Vector3(s * 2.08, 1.79, 0.42), _trim)
		Kit.box(n, Vector3(0.41, 2.58, 0.21), Vector3(s * 2.08, 1.84, 1.14), _orange)
		for z: float in [-1.8, -0.65]:
			_fan(n, Vector3(s * 1.81, 3.68, z), 0.49)
	Kit.box(n, Vector3(1.37, 0.42, 1.34), Vector3(0, 3.84, 0.53), _orange)
	_caution(n, Vector3(0, 3.46, 1.25), 2.86)
	Kit.cyl(n, 0.32, 1.15, Vector3(0, 2.72, 0.58), _trim)
	Kit.box(n, Vector3(1.72, 0.43, 1.35), Vector3(0, 2.26, 0.59), _orange)
	Kit.box(n, Vector3(2.02, 0.69, 1.83), Vector3(0, 0.54, 0.78), _slate)
	Kit.box(n, Vector3(1.74, 0.12, 1.44), Vector3(0, 0.91, 0.78), _warm)
	Kit.omni(n, Vector3(0, 1.34, 1.24), Color("#ff913f"), 2.35, 4)
	for i: int in 3:
		Kit.cyl(n, 0.19, 2.15, Vector3(-1.24, 0.39 if i < 2 else 0.72, [1.93, 2.36, 2.14][i]), _trim, 10, 1.0, ACROSS)
	var l2 := _group(n, Vector3.ZERO, 0, "L2")
	var l3 := _group(n, Vector3.ZERO, 0, "L3")
	_cargo(l2, Vector3(1.7, 0.21, 2.08), 1.36, 1.04, 1.08, _slate)
	for s: float in SIDES:
		Kit.cyl(l3, 0.19, 1.56, Vector3(s * 0.56, 4.39, -0.91), _trim, 10)
		Kit.cyl(l3, 0.22, 0.15, Vector3(s * 0.56, 5.14, -0.91), _orange, 10)

static func _reactor(n: Node3D) -> void:
	_base(n, 6, 6)
	Kit.cyl(n, 2.31, 0.61, Vector3(0, 0.48, 0), _slate, 8, 0.82)
	Kit.cyl(n, 1.05, 3.22, Vector3(0, 2.38, 0), _power, 20)
	for k: int in 5:
		Kit.cyl(n, 1.39, 0.32, Vector3(0, 0.94 + 0.74 * k, 0), _black, 16)
		Kit.cyl(n, 1.43, 0.14, Vector3(0, 0.95 + 0.74 * k, 0), _trim, 16)
	for i: int in 6:
		var arm := _group(n, Vector3.ZERO, 30.0 + 60.0 * i)
		_beam(arm, Vector3(0, 0.41, 1.98), Vector3(0, 3.86, 1.49), 0.55, _slate)
		_beam(arm, Vector3(0, 0.91, 2.2), Vector3(0, 3.73, 1.8), 0.16, _orange)
		_beam(arm, Vector3(0, 3.87, 1.47), Vector3(0, 4.26, 1.03), 0.53, _ivory)
	Kit.cyl(n, 1.50, 0.45, Vector3(0, 4.16, 0), _ivory, 16, 0.78)
	Kit.cyl(n, 1.08, 0.15, Vector3(0, 4.43, 0), _black, 16)
	Kit.torus(n, 0.67, 0.86, Vector3(0, 4.53, 0), _power, Vector3.ZERO, 24)
	Kit.cyl(n, 0.51, 0.32, Vector3(0, 4.61, 0), _slate, 12, 0.59)
	for s: float in SIDES:
		Kit.cyl(n, 0.18, 3.04, Vector3(s * 2.29, 0.61, 0), _trim, 10, 1.0, FORE)
		_cargo(n, Vector3(s * 1.96, 0.2, 1.87), 1.07, 1.03, 1.10, _slate)
	Kit.omni(n, Vector3(0, 2.24, 0), Color("#5effce"), 2.33, 5.7)

# ------------------------------------------------------------------ industry and aerospace

static func _mine(n: Node3D) -> void:
	_base(n, 6, 6)
	# A tapered tripod mast with a brightly banded, suspended induction core.
	var rig := _group(n, Vector3(-0.57, 0.2, -0.42))
	Kit.cyl(rig, 1.61, 0.41, Vector3(0, 0.18, 0), _slate, 12, 0.86)
	Kit.cyl(rig, 1.12, 0.1, Vector3(0, 0.42, 0), _power, 16)
	Kit.cyl(rig, 0.47, 5.44, Vector3(0, 3.05, 0), _trim, 12)
	for i: int in 6:
		Kit.cyl(rig, 0.66, 0.28, Vector3(0, 1.06 + i * 0.79, 0), _black, 12)
		Kit.cyl(rig, 0.54, 0.1, Vector3(0, 1.26 + i * 0.79, 0), _power, 12)
	for k: int in 3:
		var g := _group(rig, Vector3.ZERO, 60.0 + k * 120.0)
		_beam(g, Vector3(0, 0, 2.1), Vector3(0, 5.73, 0.89), 0.43, _slate)
		_beam(g, Vector3(0, 0.42, 2.23), Vector3(0, 5.58, 1.14), 0.19, _orange)
		_case(g, Vector3(0, 0.39, 1.99), 0.93, 0.84, 0.85, 0.21, _trim)
		for j: int in 3:
			Kit.box(g, Vector3(0.64, 0.19, 0.69), Vector3(0, 1.52 + j * 1.43, 1.78 - j * 0.3), _black)
	Kit.cyl(rig, 1.23, 0.44, Vector3(0, 5.63, 0), _black, 12, 0.92)
	Kit.cyl(rig, 1.07, 0.82, Vector3(0, 6.25, 0), _orange, 8, 0.88)
	Kit.cyl(rig, 1.02, 0.09, Vector3(0, 6.32, 0), _slate, 8)
	_fan(rig, Vector3(0, 6.66, 0), 0.76)
	_case(n, Vector3(2.05, 1.17, -0.76), 1.43, 1.96, 3.63, 0.23, _sage)
	_window(n, Vector3(2.05, 1.43, 1.06), 0.98, 0.57, 2)
	_caution(n, Vector3(2.05, 0.81, 1.06), 1.04)
	_fan(n, Vector3(2.05, 2.15, -1.63), 0.49)
	var l2 := _group(n, Vector3.ZERO, 0, "L2")
	var l3 := _group(n, Vector3.ZERO, 0, "L3")
	for i: int in 3:
		var tray: Node3D = [n, l2, l3][i]
		var p := Vector3(-1.83 + i * 1.55, 0.2, 2.08)
		_cargo(tray, p, 1.45, 0.59, 1.14, _slate)
		for x: float in [-0.35, 0.0, 0.35]:
			Kit.cyl(tray, 0.24, 0.54 - absf(x) * 0.41, p + Vector3(x, 0.83, 0), _power, 5, 0.18, Vector3(0, 0, -x * 48.0))
	Kit.omni(n, Vector3(-0.59, 1.44, 0.24), Color("#73ffdf"), 1.64, 4.7)

static func _campus(n: Node3D) -> void:
	_base(n, 12, 12)
	# Two asymmetric laboratories linked by a glass atrium under a deep-space array.
	_case(n, Vector3(0, 1.86, -0.68), 10.86, 3.37, 8.86, 1.08, _slate)
	_case(n, Vector3(0, 3.6, -0.68), 11.17, 0.35, 9.23, 1.12, _ivory)
	_hatch(n, Vector3(0, 0.2, 3.76), 2.5, 2.57)
	_case(n, Vector3(0, 4, 3.33), 1.58, 0.47, 0.20, 0.04, _slate)
	_rail(n, Vector3(-3.76, 3.76, 3.73), Vector3(3.76, 3.76, 3.73))
	for s: float in SIDES:
		_window(n, Vector3(s * 3.03, 2.04, 3.76), 2.17, 1.42, 3)
		_window(n, Vector3(s * 5.44, 2.04, -0.57), 5.43, 1.42, 6, s * 90.0)
		_vent(n, Vector3(s * 3.03, 0.82, 3.78), 1.96)
		_vent(n, Vector3(s * 5.44, 0.82, -0.68), 2.6, 90.0 * s)
		_case(n, Vector3(s * 2.96, 4.44, -0.88), 4.33, 1.42, 6.85, 0.66, _ivory)
		_case(n, Vector3(s * 2.96, 5.19, -0.88), 4.44, 0.22, 6.93, 0.65, _slate)
		_window(n, Vector3(s * 2.96, 4.49, 2.54), 2.80, 0.71, 4)
		Kit.box(n, Vector3(0.29, 0.10, 5.26), Vector3(s * 4.71, 5.31, -0.82), _orange)
		_fan(n, Vector3(s * 2.97, 5.29, -3.22), 0.64)
	Kit.box(n, Vector3(1.66, 0.38, 7.58), Vector3(0, 4.35, -0.49), _glass)
	for i: int in 8:
		Kit.box(n, Vector3(1.74, 0.12, 0.12), Vector3(0, 4.54, -3.92 + 0.98 * i), _trim)
	_dish(n, Vector3(2.67, 5.3, -0.29), 2.08, 33.0)
	_stencil(n, Vector3(-2.83, 5.34, 0.18), "51", 1.86, true)
	_mast(n, Vector3(-4.23, 3.76, 3.07), 3.21)
	Kit.omni(n, Vector3(0, 3.12, 4.34), Color("#8bdbff"), 1.55, 7.0)

static func _hangar(n: Node3D) -> void:
	_base(n, 14, 12)
	# Leave the flight line open. A parked airframe on a service stand sits
	# in a deep shadow under a folded steel roof with a luminous lintel.
	Kit.box(n, Vector3(12.23, 4.6, 0.44), Vector3(0, 2.42, -5.12), _slate)
	for s: float in SIDES:
		_case(n, Vector3(s * 5.19, 2.02, -1.16), 2.44, 3.79, 8.52, 0.43, _slate)
		_window(n, Vector3(s * 5.19, 2.84, 3.11), 1.58, 0.7, 2)
		_vent(n, Vector3(s * 5.19, 1.46, 3.12), 1.32)
		_caution(n, Vector3(s * 5.19, 0.72, 3.1), 1.36)
		_window(n, Vector3(s * 6.41, 2.84, -1.07), 6.16, 0.7, 6, s * 90.0)
		Kit.box(n, Vector3(0.21, 3.5, 0.18), Vector3(s * 4.37, 1.96, 3.07), _orange)
		Kit.box(n, Vector3(0.16, 0.045, 7.83), Vector3(s * 2.86, 0.22, 1.82), _ivory)
		for i: int in 6:
			Kit.box(n, Vector3(0.13, 0.07, 0.58), Vector3(s * 3.23, 0.23, -1.78 + i * 1.43), _lamp)
		for z: float in [-4.46, -1.71, 1.04]:
			_beam(n, Vector3(s * 6.61, 0.21, z), Vector3(s * 6.26, 4.02, z), 0.41, _trim)
	var roof := PackedVector2Array([Vector2(-6.5, 3.80), Vector2(6.5, 3.80), Vector2(6.5, 4.1), Vector2(4.82, 5.49), Vector2(3.08, 5.92), Vector2(-3.08, 5.92), Vector2(-4.82, 5.49), Vector2(-6.5, 4.1)])
	_extrude(n, Vector3(0, 0, -1.18), roof, 8.84, _sage)
	for z: float in [-5.51, -3.34, -1.17, 1.0, 3.17]:
		_extrude(n, Vector3(0, 0, z), roof, 0.17, _slate).scale = Vector3(1.012, 1.029, 1.0)
	Kit.box(n, Vector3(7.79, 0.15, 0.28), Vector3(0, 3.78, 3.18), _lamp)
	Kit.box(n, Vector3(4.36, 0.13, 4.29), Vector3(0, 6.10, -1.18), _slate)
	_stencil(n, Vector3(0, 6.2, -1.16), "H 2", 1.86, true)
	_stencil(n, Vector3(0, 4.92, 3.28), "X  •  302", 0.91)
	_case(n, Vector3(0, 0.51, 1.94), 2.67, 0.65, 3.75, 0.32, _trim)
	Kit.omni(n, Vector3(0, 3.06, 1.24), Color("#8edaff"), 2.93, 7.4)

static func _dry_dock(n: Node3D) -> void:
	_base(n, 18, 18)
	# Keel section in a servicing cradle. The end is deliberately open to
	# distinguish this intermediate hull from a fully operational capital ship.
	_case(n, Vector3(0, 0.58, 0), 10.62, 0.79, 16.7, 1.30, _black)
	_case(n, Vector3(0, 1.69, -0.65), 6.28, 1.69, 13.06, 1.78, _slate)
	_case(n, Vector3(0, 2.71, -0.65), 5.43, 0.78, 11.71, 1.39, _sage)
	_case(n, Vector3(0, 1.98, 6.29), 3.54, 1.08, 4.04, 0.98, _slate)
	for s: float in SIDES:
		_case(n, Vector3(s * 6.52, 1.49, 0), 3.32, 2.68, 16.82, 0.67, _slate)
		_case(n, Vector3(s * 6.52, 2.86, 0), 3.56, 0.26, 16.99, 0.72, _sage)
		_window(n, Vector3(s * 6.52, 1.89, 8.42), 1.84, 0.87, 3)
		_vent(n, Vector3(s * 6.52, 0.9, 8.42), 1.64)
		_rail(n, Vector3(s * 5.21, 2.97, -7.48), Vector3(s * 5.21, 2.97, 7.48))
		Kit.box(n, Vector3(0.32, 0.18, 15.92), Vector3(s * 4.96, 2.91, 0), _warm)
		Kit.box(n, Vector3(0.53, 0.17, 8.59), Vector3(s * 1.47, 3.14, -0.59), _trim)
		for z: float in [-5.94, -2.0, 2.0, 5.94]:
			_beam(n, Vector3(s * 4.96, 1.21, z), Vector3(s * 2.65, 2.56, z), 0.62, _orange)
			_fan(n, Vector3(s * 7.10, 2.99, z), 0.67)
		Kit.box(n, Vector3(0.68, 0.61, 16.41), Vector3(s * 6.02, 7.39, 0), _slate)
		for z: float in [-7.45, -2.44, 2.44, 7.45]:
			_beam(n, Vector3(s * 6.42, 2.75, z), Vector3(s * 6.02, 7.29, z), 0.74, _trim)
			Kit.box(n, Vector3(0.98, 0.36, 0.98), Vector3(s * 6.02, 7.11, z), _orange)
			Kit.box(n, Vector3(0.98, 0.49, 0.98), Vector3(s * 6.39, 3.18, z), _slate)
		for z: float in [-7.45, 7.45]:
			Kit.cyl(n, 0.12, 0.22, Vector3(s * 6.02, 7.81, z), _alert, 8)
	for z: float in [-4.73, 3.04]:
		Kit.box(n, Vector3(13.74, 0.90, 1.27), Vector3(0, 8.06, z), _orange)
		Kit.box(n, Vector3(11.43, 0.21, 1.44), Vector3(0, 8.43, z), _trim)
		Kit.box(n, Vector3(3.36, 0.26, 1.57), Vector3(0, 7.51, z), _black)
		Kit.box(n, Vector3(3.73, 0.64, 1.41), Vector3(0, 4.03, z), _orange)
		_caution(n, Vector3(0, 4.04, z + 0.71), 3.19)
		for s: float in SIDES:
			Kit.cyl(n, 0.08, 3.24, Vector3(s * 1.34, 5.86, z), _black, 8)
			Kit.box(n, Vector3(1.53, 0.09, 0.35), Vector3(s * 3.72, 7.59, z), _lamp)
	_stencil(n, Vector3(0, 8.57, 3.04), "DOCK   /   03", 0.86, true)
	Kit.omni(n, Vector3(0, 5.04, -0.8), Color("#8fcaff"), 3.50, 10.0)

# ------------------------------------------------------------------ defensive emplacements

static func _defence(n: Node3D, type: String) -> void:
	var orbital := type == "odb"
	var plasma := type == "plasma_turret"
	var radius := 2.82 if orbital else 1.92
	Kit.cyl(n, radius, 0.54, Vector3(0, 0, 0), _slate, 12, 0.93)
	Kit.cyl(n, radius * 0.86, 0.12, Vector3(0, 0.28, 0), _trim, 12)
	for i: int in 10:
		var a := TAU * i / 10.0
		var g := _group(n, Vector3(sin(a), 0, cos(a)) * radius * 0.76, rad_to_deg(a))
		if orbital or plasma:
			Kit.box(g, Vector3(radius * 0.41, 0.39, 0.38), Vector3(0, 0.49, 0), _sage)
			Kit.box(g, Vector3(0.18, 0.06, 0.29), Vector3(0, 0.71, 0), _power if plasma else _orange)
		elif i != 5:
			for k: int in 3:
				Kit.sphere(g, 0.5, Vector3(0, 0.46 + 0.25 * k, 0), _canvas, Vector3(1.03, 0.39, 0.63))
	var h := 1.91 if orbital or plasma else 1.08
	Kit.cyl(n, 1.09 if orbital else 0.82, h - 0.3, Vector3(0, 0.15 + h * 0.5, 0), _slate, 8, 0.70)
	Kit.cyl(n, 0.78, 0.18, Vector3(0, h, 0), _black)
	Kit.cyl(n, 0.81, 0.07, Vector3(0, h + 0.06, 0), _power if plasma else _orange)
	var t := _group(n, Vector3(0, h, 0), 0, "turret")
	_case(t, Vector3(0, 0.42, -0.05), 1.41, 0.65, 1.34, 0.26, _sage)
	if orbital:
		for s: float in SIDES:
			var pod := _group(t, Vector3(s * 0.83, 0.96, 0))
			pod.rotation_degrees.x = -42.0
			Kit.box(pod, Vector3(1.16, 1.18, 2.77), Vector3.ZERO, _slate)
			for z: float in [-0.91, 0.91]:
				Kit.box(pod, Vector3(1.22, 1.24, 0.18), Vector3(0, 0, z), _orange)
			for x: float in SIDES:
				for y: float in SIDES:
					Kit.cyl(pod, 0.21, 0.13, Vector3(x * 0.26, y * 0.26, 1.42), _black, 10, 1.0, FORE)
		_mast(n, Vector3(-1.59, 0.34, -1.59), 2.92)
	elif plasma:
		Kit.sphere(t, 0.63, Vector3(0, 0.76, -0.12), _bronze, Vector3(1.0, 0.83, 1.29))
		Kit.cyl(t, 0.24, 1.31, Vector3(0, 0.77, 0.77), _power, 10, 0.68, FORE)
		for s: float in SIDES:
			_beam(t, Vector3(s * 0.54, 0.69, 0.14), Vector3(s * 0.33, 0.77, 1.56), 0.24, _bronze)
			Kit.sphere(t, 0.14, Vector3(s * 0.33, 0.77, 1.59), _power)
	else:
		Kit.box(t, Vector3(0.46, 0.44, 1.19), Vector3(0, 0.77, 0.07), _black)
		Kit.cyl(t, 0.10, 1.13, Vector3(0, 0.76, 1.1), _trim, 10, 1.0, FORE)
		for s: float in SIDES:
			Kit.box(t, Vector3(0.48, 0.67, 0.18), Vector3(s * 0.45, 0.77, 0.44), _slate, Vector3(0, s * 24.0, 0))
			Kit.box(t, Vector3(0.26, 0.08, 0.08), Vector3(s * 0.47, 0.83, 0.56), _warm)

# ------------------------------------------------------------------ technology

## Each module has a dedicated socket, clear of level-specific investments.
const SOCKETS := {
	"fob": Vector3(-2.68, 3.62, 1.66),
	"quarters": Vector3(0, 3.21, -1.89),
	"supply_depot": Vector3(0, 3.69, -2.08),
	"field_kitchen": Vector3(-1.6, 3.08, -1.94),
	"barracks": Vector3(0, 4.24, -2.62),
	"armory": Vector3(0, 4.19, -2.62),
	"research_lab": Vector3(-2.39, 3.41, -2.61),
	"requisitions": Vector3(-1.43, 3.19, -1.57),
	"fabrication": Vector3(0, 3.68, -2.02),
	"infirmary": Vector3(1.74, 3.35, -1.93),
	"naq_generator": Vector3(0, 0.20, -2.27),
	"research_complex": Vector3(0, 3.77, -4.49),
	"naq_mine": Vector3(2.05, 2.15, 0.03),
}

static func age_dress(n: Node3D, type: String, w: float, d: float, age: int) -> void:
	if age < 2 or not SOCKETS.has(type):
		return
	_stock()
	var p: Vector3 = SOCKETS[type]
	_case(n, p + Vector3.UP * 0.16, 1.11, 0.4, 0.92, 0.18, _slate)
	Kit.box(n, Vector3(0.85, 0.09, 0.08), p + Vector3(0, 0.22, 0.45), _warm)
	if age < 3:
		return
	if type in ["barracks", "fob", "research_lab", "research_complex"]:
		Kit.cyl(n, 0.34, 0.11, p + Vector3.UP * 0.405, _trim, 12)
		Kit.cyl(n, 0.12, 0.61, p + Vector3.UP * 0.70, _black, 8)
		Kit.cyl(n, 0.42, 0.21, p + Vector3.UP * 1.03, _orange, 12)
		Kit.sphere(n, 0.41, p + Vector3.UP * 1.2, _ivory, Vector3(1, 0.89, 1))
		if age >= 4:
			Kit.cyl(n, 0.45, 0.09, p + Vector3.UP * 1.21, _power, 16)
			for s: float in SIDES:
				Kit.cyl(n, 0.047, 1.14, p + Vector3(s * 0.46, 0.88, 0), _trim, 6)
				Kit.cyl(n, 0.049, 0.11, p + Vector3(s * 0.46, 1.51, 0), _lamp, 6)
	elif type in ["quarters", "field_kitchen", "infirmary", "requisitions"]:
		_case(n, p + Vector3.UP * 0.51, 0.98, 0.33, 0.83, 0.11, _ivory)
		_fan(n, p + Vector3.UP * 0.67, 0.36)
		if age >= 4:
			Kit.box(n, Vector3(0.77, 0.11, 0.09), p + Vector3(0, 0.53, 0.41), _power)
	else:
		for s: float in SIDES:
			var q := p + Vector3(0.24 * s, 0, 0)
			Kit.cyl(n, 0.18, 0.79, q + Vector3.UP * 0.72, _trim, 10)
			Kit.cyl(n, 0.21, 0.14, q + Vector3.UP * 1.08, _black, 10, 0.81)
			if age >= 4:
				Kit.cyl(n, 0.19, 0.31, q + Vector3.UP * 0.78, _power, 10)
