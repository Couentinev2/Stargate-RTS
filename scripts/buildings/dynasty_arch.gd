class_name DynastyArch
extends RefCounted
## Goa'uld architecture, the Nagada trading post and the Free Jaffa encampment.
## All dimensions are local metres, with the main entrance facing +Z.
## Geometry is purely visual. Building owns interaction, occupancy and tier state.

const SIDES := [-1.0, 1.0]
const SUN := Color("#ff8430")
const StaticDetail := preload("res://scripts/world/static_detail.gd")
static var _cartouche: ShaderMaterial
static var _glyph_plane: QuadMesh
static var _pennants: Dictionary = {}
static var _crop_mesh: Mesh
static var _canvas_meshes: Dictionary = {}
static var _flame: ShaderMaterial

static func build(n: Node3D, type: String, w: float, d: float) -> bool:
	match type:
		"palace": _palace(n)
		"garrison": _bastion(n)
		"slave_quarters": _houses(n)
		"storehouse": _granary(n)
		"slave_fields": _plantation(n)
		"training_grounds": _arena(n)
		"glider_pad": _apron(n)
		"staff_cannon", "sky_cannon": _sentinel(n, type == "sky_cannon")
		"nagada_gate": _nagada(n)
		"goauld_mine": _quarry(n)
		"jaffa_camp": _camp(n)
		_: return false
	StaticDetail.flatten(n)
	return true

# Cached, world-aligned finishes. The gold is only partly metallic so narrow
# accents still pick up sunlight even at the most distant strategy-camera zoom.
static func _stone() -> Material: return Kit.tmat("dy_ivory", "sandstone_blocks", Color("#ecd3ae"), 0.34)
static func _earth() -> Material: return Kit.tmat("dy_plaster", "concrete_wall", Color("#e7b784"), 0.56)
static func _clay() -> Material: return Kit.tmat("dy_clay", "concrete_wall", Color("#c77649"), 0.84)
static func _ink() -> Material: return Kit.tmat("dy_granite", "bunker_concrete", Color("#4a4e5b"), 0.37, 0.15, 0.61)
static func _lapis() -> Material: return Kit.tmat("dy_lapis", "gold_worn", Color("#1c428b"), 0.42, 0.18, 0.7)
static func _gold() -> Material: return Kit.tmat("dy_gold", "gold_worn", Color("#ffbe59"), 0.58, 0.52, 0.52)
static func _bronze() -> Material: return Kit.tmat("dy_bronze", "gold_worn", Color("#7e5336"), 0.48, 0.52, 0.66)
static func _tiles() -> Material: return Kit.tmat("dy_tiles", "temple_tiles", Color("#8c8a89"), 0.56, 0.15)
static func _shadow() -> Material: return Kit.mat("dy_shadow", Color("#130e1d"))
static func _ember() -> Material: return Kit.mat("dy_sun", Color("#ff9e39"), 0.35, 0.1, SUN, 2.16)
static func _ore() -> Material: return Kit.mat("dy_ore", Color("#179276"), 0.21, 0.44, Color("#0da67e"), 1.32)
static func _wood() -> Material: return Kit.tmat("dy_beam", "canvas", Color("#74482c"), 1.0)
static func _linen() -> Material: return Kit.tmat("dy_linen", "canvas", Color("#f6d5a0"), 0.75)
static func _indigo() -> Material: return Kit.tmat("dy_indigo", "canvas", Color("#287275"), 0.8)
static func _red() -> Material: return Kit.tmat("dy_rug", "canvas", Color("#a22220"), 0.75)

static func _pivot(n: Node3D, p: Vector3, yaw: float = 0.0, label: String = "") -> Node3D:
	var g := Node3D.new()
	if not label.is_empty():
		g.name = label
	g.position = p
	g.rotation_degrees.y = yaw
	n.add_child(g)
	return g

static func _span(n: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, end: float = 1.0, sides: int = 8) -> void:
	var part := Kit.cyl(n, radius, a.distance_to(b), (a + b) * 0.5, mat, sides, end)
	part.quaternion = Quaternion(Vector3.UP, a.direction_to(b))

static func _plate(n: Node3D, p: Vector3, w: float, d: float, h: float, mat: Material, taper: float = 1.0) -> void:
	# Eight sides, the flat edges rather than the corner vertices sit at w/2.
	var part := Kit.cyl(n, w * 0.5411961, h, p, mat, 8, taper)
	part.scale.z *= d / w

static func _inscription(n: Node3D, p: Vector3, width: float, height: float, tilt: float = 0.0) -> void:
	if _cartouche == null:
		_cartouche = ShaderMaterial.new()
		_cartouche.shader = preload("res://shaders/dynasty_relief.gdshader")
		_cartouche.set_shader_parameter("weather", Kit.tex("gold_worn", "albedo"))
		_glyph_plane = QuadMesh.new()
	var relief := MeshInstance3D.new()
	relief.mesh = _glyph_plane
	relief.material_override = _cartouche
	relief.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	relief.position = p
	relief.scale = Vector3(width, height, 1.0)
	relief.rotation_degrees.x = tilt
	n.add_child(relief)

static func _banner(n: Node3D, anchor: Vector3, width: float, length: float, free: bool = false) -> void:
	if not _pennants.has(free):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/temple_banner.gdshader")
		mat.set_shader_parameter("cloth", Color("#16626c") if free else Color("#971828"))
		mat.set_shader_parameter("thread", Color("#fff1cd") if free else Color("#f9bd53"))
		_pennants[free] = mat
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width, length)
	mesh.subdivide_width = 8
	mesh.subdivide_depth = 10
	var drape := MeshInstance3D.new()
	drape.mesh = mesh
	drape.material_override = _pennants[free]
	drape.position = anchor + Vector3.DOWN * length * 0.5
	drape.rotation_degrees.x = 90.0
	n.add_child(drape)
	var half_bar := Vector3.RIGHT * (width * 0.5 + 0.09)
	_span(n, anchor - half_bar, anchor + half_bar, 0.052, _wood() if free else _gold())

static func _steps(n: Node3D, top: Vector3, width: float, run: float, steps: int, carpet: bool = false) -> void:
	var depth := run / steps
	for i: int in steps:
		var height := top.y * (1.0 - float(i) / steps)
		var p := Vector3(top.x, height * 0.5, top.z + depth * (i + 0.5))
		Kit.box(n, Vector3(width, height, depth + 0.01), p, _stone())
		if carpet:
			Kit.box(n, Vector3(width * 0.47, height + 0.017, depth + 0.024), p, _red())

static func _torch(n: Node3D, p: Vector3, size: float = 1.0) -> void:
	var foot := _pivot(n, p)
	foot.scale = Vector3.ONE * size
	Kit.cyl(foot, 0.41, 0.33, Vector3(0, 0.16, 0), _ink(), 8, 0.72)
	Kit.cyl(foot, 0.25, 0.71, Vector3(0, 0.62, 0), _bronze(), 8, 0.7)
	Kit.cyl(foot, 0.19, 0.34, Vector3(0, 1.0, 0), _gold(), 10, 2.4)
	Kit.cyl(foot, 0.45, 0.07, Vector3(0, 1.18, 0), _ink(), 10)
	Kit.sphere(foot, 0.27, Vector3(0, 1.37, 0), _ember(), Vector3(1, 1.35, 1))
	for s: float in SIDES:
		_span(foot, Vector3(s * 0.23, 1.13, 0), Vector3(s * 0.40, 1.75, 0), 0.14, _gold(), 0.015, 5)

static func _spire(n: Node3D, p: Vector3, h: float, w: float) -> void:
	var ob := _pivot(n, p)
	Kit.pyramid(ob, w * 1.35, h * 0.16, w * 1.35, Vector3(0, 0.08 * h, 0), _ink(), 0.83)
	Kit.box(ob, Vector3(w * 1.15, h * 0.034, w * 1.15), Vector3(0, h * 0.17, 0), _gold())
	Kit.pyramid(ob, w, h * 0.67, w, Vector3(0, 0.52 * h, 0), _lapis(), 0.55)
	_inscription(ob, Vector3(0, 0.52 * h, w * 0.39 + 0.008), w * 0.45, h * 0.62, -rad_to_deg(atan(w * 0.225 / (h * 0.67))))
	Kit.pyramid(ob, 0.58 * w, 0.16 * h, 0.58 * w, Vector3(0, 0.93 * h, 0), _gold())
	Kit.box(ob, Vector3(0.61 * w, 0.022 * h, 0.61 * w), Vector3(0, 0.855 * h, 0), _ember())

## Winged solar medallion. The engraved wings form a wide chevron from above.
static func _sun(n: Node3D, p: Vector3, size: float) -> void:
	var crest := _pivot(n, p)
	crest.scale = Vector3.ONE * size
	for s: float in SIDES:
		for i: int in 4:
			_span(crest, Vector3(0.61 * s, 0.26 - i * 0.15, 0), Vector3((3.1 - i * 0.44) * s, 0.58 - i * 0.27, 0), 0.138, _gold(), 0.24, 4)
	Kit.cyl(crest, 0.87, 0.2, Vector3.ZERO, _gold(), 24, 0.9, Vector3(90, 0, 0))
	Kit.cyl(crest, 0.69, 0.14, Vector3(0, 0, 0.13), _lapis(), 24, 1.0, Vector3(90, 0, 0))
	Kit.sphere(crest, 0.48, Vector3(0, 0, 0.23), _ember(), Vector3(1, 1, 0.56))

## The palace is a single high dark pyramid. Gold ribs run uninterrupted over
## the sloping faces. A lower ivory forecourt frames the ceremonial entrance.
static func _palace(n: Node3D) -> void:
	Kit.pyramid(n, 15.9, 1.16, 13.8, Vector3(0, 0.5, -1.06), _stone(), 0.962)
	Kit.box(n, Vector3(15.7, 0.17, 13.43), Vector3(0, 1.08, -1.06), _bronze())
	Kit.box(n, Vector3(15.53, 0.19, 13.36), Vector3(0, 1.22, -1.06), _tiles())
	_steps(n, Vector3(0, 1.32, 5.54), 5.5, 2.41, 7, true)
	Kit.box(n, Vector3(2.58, 0.035, 3.8), Vector3(0, 1.331, 3.65), _red())
	var tower := _pivot(n, Vector3(0, 1.31, -1.49))
	Kit.pyramid(tower, 12.28, 2.22, 12.28, Vector3(0, 1.10, 0), _ink(), 0.917)
	Kit.pyramid(tower, 11.48, 0.27, 11.48, Vector3(0, 2.29, 0), _gold(), 0.97)
	Kit.pyramid(tower, 11.0, 10.2, 11.0, Vector3(0, 7.5, 0), _lapis(), 0.223)
	Kit.pyramid(tower, 2.54, 0.23, 2.54, Vector3(0, 12.68, 0), _ember(), 0.95)
	Kit.pyramid(tower, 2.68, 0.43, 2.68, Vector3(0, 12.97, 0), _gold(), 0.86)
	Kit.pyramid(tower, 2.31, 0.17, 2.31, Vector3(0, 13.27, 0), _ink(), 0.94)
	Kit.pyramid(tower, 2.18, 2.37, 2.18, Vector3(0, 14.53, 0), _gold())
	for i: int in 4:
		var face := _pivot(tower, Vector3(0, 2.4, 5.5), 0)
		face.rotation_degrees = Vector3(-22.75, i * 90, 0)
		face.position = Vector3(0, 2.4, 5.5).rotated(Vector3.UP, i * PI * 0.5)
		# Each triangular face has a broad recessed panel flanked by gilt ribs.
		_inscription(face, Vector3(0, 6.07, 0.027), 1.45, 9.15)
		for s: float in SIDES:
			_span(face, Vector3(5.42 * s, 0, 0), Vector3(1.21 * s, 11.08, 0), 0.25, _gold(), 0.4, 6)
			_span(face, Vector3(4.78 * s, 0, 0), Vector3(1.11 * s, 11.10, 0), 0.11, _ink(), 0.5, 5)
			_span(face, Vector3(2.49 * s, 0, 0), Vector3(0.89 * s, 11.10, 0), 0.088, _gold(), 0.54, 6)
			for j: int in 4:
				var y := 2.0 + j * 1.72
				_span(face, Vector3(s * (4.63 - 0.332 * y), y, 0), Vector3(s * (2.31 - 0.145 * y), y + 1.12, 0), 0.072, _bronze(), 1.2, 5)
		_sun(face, Vector3(0, 5.68, 0.095), 0.93)
	# The portal stands proud of the pyramid, with lit seams inside the recess.
	Kit.box(n, Vector3(3.86, 5.14, 0.4), Vector3(0, 3.88, 4.67), _shadow())
	Kit.box(n, Vector3(3.92, 0.58, 1.1), Vector3(0, 6.47, 4.88), _gold())
	Kit.box(n, Vector3(3.7, 0.36, 1.12), Vector3(0, 6.49, 4.88), _lapis())
	for s: float in SIDES:
		Kit.box(n, Vector3(1.23, 4.41, 0.12), Vector3(s * 0.66, 3.53, 4.89), _bronze())
		Kit.box(n, Vector3(0.085, 4.42, 0.12), Vector3(s * 0.046, 3.54, 4.89), _ember())
		Kit.box(n, Vector3(0.25, 4.9, 0.44), Vector3(s * 1.41, 3.76, 5.02), _gold())
		_inscription(n, Vector3(s * 0.64, 3.51, 4.96), 0.63, 3.65)
		# Paired cornices, their pennants hanging clear of the stone.
		var wing := _pivot(n, Vector3(s * 3.23, 1.31, 4.14))
		Kit.pyramid(wing, 3.44, 6.25, 2.72, Vector3(0, 3.12, 0), _stone(), 0.77)
		Kit.pyramid(wing, 2.77, 0.52, 2.15, Vector3(0, 6.48, 0), _lapis(), 1.15)
		Kit.box(wing, Vector3(3.33, 0.18, 2.59), Vector3(0, 6.8, 0), _gold())
		Kit.pyramid(wing, 2.7, 0.67, 2.08, Vector3(0, 7.18, 0), _ink(), 0.51)
		Kit.box(wing, Vector3(1.41, 0.083, 1.07), Vector3(0, 7.52, 0), _gold())
		Kit.box(wing, Vector3(1.1, 0.093, 0.8), Vector3(0, 7.55, 0), _lapis())
		_banner(wing, Vector3(0, 6.42, 1.43), 1.72, 5.18)
		_spire(n, Vector3(s * 6.52, 1.31, 4.44), 5.05, 1.21)
		_torch(n, Vector3(s * 3.54, 0, 6.78), 1.28)
		for j: int in 4:
			var p := Vector3(s * 6.72, 1.31, -6.4 + j * 2.72)
			_plate(n, p + Vector3.UP * 1.13, 1.36, 1.27, 2.27, _stone(), 0.77)
			_plate(n, p + Vector3.UP * 2.29, 1.15, 1.09, 0.18, _gold())
			_span(n, p + Vector3.UP * 2.29, p + Vector3(-s * 2.8, 5.63, 1.1 if j == 0 else 0.0), 0.52, _ink(), 0.29, 4)
	Kit.omni(n, Vector3(0, 13.76, 0.94), SUN, 1.76, 6.0)
	Kit.omni(n, Vector3(0, 3.34, 6.1), SUN, 1.38, 6.2)

## Raised, fortified hall with a stepped watchtower and two forward buttresses.
static func _bastion(n: Node3D) -> void:
	_plate(n, Vector3(0, 0.28, -0.61), 9.92, 8.63, 0.73, _ink(), 0.963)
	_plate(n, Vector3(0, 0.67, -0.61), 9.6, 8.38, 0.13, _tiles())
	_steps(n, Vector3(0, 0.76, 3.55), 3.48, 1.43, 4, true)
	_plate(n, Vector3(0, 2.01, -1.4), 8.81, 6.2, 2.63, _stone(), 0.85)
	_plate(n, Vector3(0, 3.45, -1.4), 7.65, 5.52, 0.33, _bronze(), 1.07)
	_plate(n, Vector3(0, 3.77, -1.4), 8.25, 6.03, 0.34, _ink(), 0.82)
	_plate(n, Vector3(0, 4.17, -1.4), 6.78, 4.99, 0.52, _lapis(), 0.77)
	_plate(n, Vector3(0, 4.46, -1.4), 5.21, 3.9, 0.11, _gold())
	_plate(n, Vector3(0, 4.62, -1.4), 4.84, 3.52, 0.24, _ink(), 0.83)
	# Metal roof ribs follow the angle of the upper cap.
	for x: float in [-1.81, -1.24, 1.24, 1.81]:
		_span(n, Vector3(x, 3.61, 1.62), Vector3(x * 0.84, 4.47, 0.55), 0.14, _gold(), 0.68, 4)
		_span(n, Vector3(x * 0.84, 4.47, 0.55), Vector3(x * 0.58, 4.78, -0.22), 0.094, _gold(), 0.43, 4)
	Kit.box(n, Vector3(3.53, 2.67, 0.85), Vector3(0, 2.05, 1.69), _ink())
	Kit.box(n, Vector3(2.62, 2.44, 0.1), Vector3(0, 1.94, 2.15), _shadow())
	Kit.box(n, Vector3(2.24, 0.045, 1.5), Vector3(0, 0.742, 2.91), _red())
	for s: float in SIDES:
		var tower := _pivot(n, Vector3(2.81 * s, 0.68, 2.65))
		_plate(tower, Vector3(0, 1.22, 0), 3.12, 3.36, 2.92, _ink(), 0.79)
		_plate(tower, Vector3(0, 2.76, 0), 2.62, 2.76, 0.25, _gold())
		_plate(tower, Vector3(0, 3.31, 0), 2.55, 2.69, 0.91, _lapis(), 0.84)
		_plate(tower, Vector3(0, 3.86, 0), 2.22, 2.36, 0.22, _gold(), 1.12)
		_plate(tower, Vector3(0, 4.24, 0), 2.2, 2.37, 0.57, _ink(), 0.51)
		_plate(tower, Vector3(0, 4.51, 0), 1.12, 1.20, 0.12, _gold())
		_plate(tower, Vector3(0, 4.59, 0), 0.72, 0.81, 0.14, _ember(), 0.75)
		_banner(tower, Vector3(0, 2.82, 1.73), 1.19, 2.21)
		for offset: float in SIDES:
			var edge := _pivot(tower, Vector3.ZERO, offset * 44)
			_inscription(edge, Vector3(0, 1.31, 1.473), 0.47, 2.18, -6.7)
		Kit.box(n, Vector3(0.17, 2.56, 0.22), Vector3(s * 1.34, 2.01, 2.23), _gold())
		Kit.box(n, Vector3(0.058, 2.21, 0.22), Vector3(s * 1.19, 1.84, 2.16), _ember())
		Kit.box(n, Vector3(1.03, 2.31, 0.12), Vector3(s * 0.57, 1.92, 2.19), _bronze())
		_inscription(n, Vector3(s * 0.57, 1.89, 2.26), 0.57, 1.86)
		for j: int in 3:
			var z := -3.18 + 1.42 * j
			Kit.pyramid(n, 1.24, 2.93, 0.85, Vector3(s * 3.86, 2.06, z), _ink(), 0.65)
			Kit.box(n, Vector3(0.96, 0.17, 0.76), Vector3(s * 3.86, 3.49, z), _gold())
	_sun(n, Vector3(0, 3.56, 2.19), 0.64)
	_torch(n, Vector3(0, 4.68, -1.47), 0.71)
	_spire(_pivot(n, Vector3.ZERO, 0, "L2"), Vector3(-2.74, 3.96, -2.54), 2.33, 0.58)
	_spire(_pivot(n, Vector3.ZERO, 0, "L3"), Vector3(2.74, 3.96, -2.54), 2.33, 0.58)

## The training sand is ringed by seating, with an opening on the approach.
static func _arena(n: Node3D) -> void:
	Kit.cyl(n, 4.93, 0.39, Vector3(0, 0.11, 0), _ink(), 24, 0.98)
	Kit.cyl(n, 4.61, 0.08, Vector3(0, 0.32, 0), Kit.tmat("dy_sand", "sand_flat", Color("#efc692"), 0.31), 24)
	Kit.torus(n, 2.91, 3.06, Vector3(0, 0.34, 0), _bronze(), Vector3.ZERO, 36)
	Kit.torus(n, 1.04, 1.18, Vector3(0, 0.34, 0), _gold(), Vector3.ZERO, 24)
	Kit.box(n, Vector3(2.58, 0.39, 1.24), Vector3(0, 0.19, 4.36), _stone())
	Kit.box(n, Vector3(1.75, 0.034, 1.24), Vector3(0, 0.4, 4.36), _red())
	for i: int in range(2, 15):
		var section := _pivot(n, Vector3.ZERO, i * 22.5)
		Kit.box(section, Vector3(1.75, 1.48, 0.63), Vector3(0, 0.96, 4.51), _stone())
		Kit.box(section, Vector3(1.83, 0.14, 0.71), Vector3(0, 1.74, 4.51), _gold())
		Kit.box(section, Vector3(1.57, 0.93, 0.54), Vector3(0, 0.79, 3.97), _tiles())
		Kit.box(section, Vector3(1.36, 0.45, 0.44), Vector3(0, 0.55, 3.48), _stone())
		if i % 2 == 0 and i != 4 and i != 12:
			Kit.box(section, Vector3(0.17, 1.51, 0.89), Vector3(0, 1.02, 4.53), _ink())
			_torch(section, Vector3(0, 1.79, 4.51), 0.6)
	for s: float in SIDES:
		_spire(n, Vector3(s * 2.25, 0.27, 3.72), 3.46, 0.94)
		# Padded training forms with a woven waist.
		var figure := _pivot(n, Vector3(s * 1.53, 0.35, s * 0.49), s * 49)
		Kit.cyl(figure, 0.42, 0.19, Vector3(0, 0.087, 0), _bronze(), 8, 0.61)
		Kit.cyl(figure, 0.1, 1.99, Vector3(0, 0.99, 0), _wood(), 7)
		Kit.cyl(figure, 0.22, 0.85, Vector3(0, 1.21, 0), _linen(), 9, 1.36)
		Kit.cyl(figure, 0.28, 0.16, Vector3(0, 1.11, 0), _red(), 9)
		Kit.sphere(figure, 0.21, Vector3(0, 1.84, 0), _linen())
		_span(figure, Vector3(-0.62, 1.41, 0), Vector3(0.62, 1.41, 0), 0.077, _wood())
		# The covered judges' box faces the field.
		var pillar := Vector3(s * 1.75, 1.61, -3.89)
		_plate(n, pillar + Vector3.UP * 1.32, 0.76, 0.8, 2.74, _lapis(), 0.72)
		_banner(n, Vector3(s * 1.75, 4.31, -3.38), 0.93, 2.34)
	Kit.box(n, Vector3(4.31, 0.23, 1.81), Vector3(0, 4.35, -3.87), _gold())
	Kit.pyramid(n, 4.27, 0.72, 1.78, Vector3(0, 4.8, -3.87), _lapis(), 0.58)
	_sun(n, Vector3(0, 4.27, -2.91), 0.48)

## Launch inlays and swept fins form the silhouette of a glider in plan view.
static func _apron(n: Node3D) -> void:
	_plate(n, Vector3(0, 0.42, 0), 9.96, 9.96, 1.08, _ink(), 0.9)
	_plate(n, Vector3(0, 0.97, 0), 9.1, 9.1, 0.15, _gold())
	_plate(n, Vector3(0, 1.14, 0), 9.29, 9.29, 0.28, _lapis(), 0.96)
	Kit.cyl(n, 3.75, 0.1, Vector3(0, 1.31, 0), _tiles(), 32)
	Kit.torus(n, 3.54, 3.77, Vector3(0, 1.35, 0), _gold(), Vector3.ZERO, 36)
	Kit.torus(n, 2.95, 3.08, Vector3(0, 1.35, 0), _ember(), Vector3.ZERO, 36)
	Kit.cyl(n, 0.95, 0.12, Vector3(0, 1.36, 0), _gold(), 20, 0.82)
	Kit.cyl(n, 0.6, 0.11, Vector3(0, 1.42, 0), _ink(), 20)
	for i: int in 16:
		var mark := _pivot(n, Vector3.ZERO, i * 22.5)
		Kit.box(mark, Vector3(0.11, 0.024, 0.28), Vector3(0, 1.37, 3.29), _gold())
		Kit.box(mark, Vector3(0.23, 0.052, 0.4), Vector3(0, 1.3, 4.05), _ember())
	for s: float in SIDES:
		for j: int in 3:
			var p := Vector3(0.41 * s, 1.39, -0.14 + j * 0.31)
			_span(n, p, Vector3(s * (2.45 - j * 0.44), 1.39, -1.17 + j * 0.53), 0.123, _gold(), 0.29, 4)
		for sign_z: float in SIDES:
			var anchor := Vector3(2.88 * s, 0.55, 2.92 * sign_z)
			var tip := Vector3(4.24 * s, 4.24, 3.46 * sign_z)
			_span(n, anchor, tip, 1.06, _bronze(), 0.16, 5)
			_span(n, anchor + Vector3(0.2 * s, 0, 0), tip + Vector3(0.16 * s, 0.27, 0), 0.89, _ink(), 0.074, 5)
			_span(n, anchor + Vector3(-0.71 * s, 0.67, 0), tip, 0.19, _gold(), 0.16, 5)
			Kit.sphere(n, 0.17, tip, _ember())
		var level := _pivot(n, Vector3.ZERO, 0, "L2" if s < 0 else "L3")
		_spire(level, Vector3(4.05 * s, 1.25, 0), 2.65, 0.57)

## Sculpted energy sentinels. Only their two independent, named upper pivots
## rotate with the existing combat animations.
static func _sentinel(n: Node3D, sky: bool) -> void:
	var r := 2.97 if sky else 1.98
	_plate(n, Vector3(0, 0.23, 0), 2 * r, 2 * r, 0.62, _ink(), 0.9)
	_plate(n, Vector3(0, 0.59, 0), 1.82 * r, 1.82 * r, 0.15, _gold(), 0.93)
	_plate(n, Vector3(0, 0.91, 0), 1.68 * r, 1.68 * r, 0.52, _stone(), 0.78)
	var base := 2.27 if sky else 3.33
	var h := base - 1.15
	_plate(n, Vector3(0, 1.15 + h * 0.5, 0), 1.22 * r, 1.22 * r, h, _lapis(), 0.68)
	for i: int in (6 if sky else 4):
		var rib := _pivot(n, Vector3.ZERO, float(i) * (60.0 if sky else 90.0))
		var a := Vector3(0, 0.41, 0.79 * r)
		var b := Vector3(0, base + (0.76 if sky else -0.06), 0.51 * r)
		_span(rib, a, b, 0.4, _bronze(), 0.52, 4)
		_span(rib, a + Vector3(0, 0.19, 0.27), b + Vector3(0, 0.1, 0.11), 0.13, _gold(), 0.49, 4)
		if sky:
			Kit.sphere(rib, 0.15, b, _ember())
	Kit.cyl(n, r * 0.51, 0.18, Vector3(0, base, 0), _gold(), 12)
	Kit.cyl(n, r * 0.43, 0.09, Vector3(0, base + 0.12, 0), _ember(), 12)
	var turret := _pivot(n, Vector3.UP * (base + 0.15), 0, "turret")
	if sky:
		Kit.cyl(turret, 0.79, 0.69, Vector3(0, 0.26, 0), _ink(), 12, 0.84)
		Kit.torus(turret, 0.82, 1.09, Vector3(0, 1.18, 0), _gold(), Vector3(90, 0, 0), 30)
		Kit.torus(turret, 0.77, 0.86, Vector3(0, 1.18, 0), _ember(), Vector3(90, 0, 0), 30)
		Kit.sphere(turret, 0.51, Vector3(0, 1.18, 0), _ember())
		for s: float in SIDES:
			_span(turret, Vector3(0.66 * s, 0.19, 0), Vector3(1.61 * s, 3.0, 0.66), 0.52, _lapis(), 0.021, 5)
			_span(turret, Vector3(1.24 * s, 0.41, 0), Vector3(1.61 * s, 3.0, 0.66), 0.26, _gold(), 0.063, 5)
	else:
		Kit.sphere(turret, 0.72, Vector3(0, 0.39, 0), _ink(), Vector3(1, 0.76, 1.33))
		Kit.sphere(turret, 0.38, Vector3(0, 0.52, 1.19), _ember())
		for s: float in SIDES:
			_span(turret, Vector3(0.38 * s, 0.37, -0.26), Vector3(0.38 * s, 0.65, 1.87), 0.4, _gold(), 0.077, 6)
			_span(turret, Vector3(0.48 * s, 0.42, 0.13), Vector3(0.71 * s, 1.24, -0.91), 0.31, _lapis(), 0.09, 5)

static func _quarry(n: Node3D) -> void:
	_plate(n, Vector3(0, 0.15, 0), 5.97, 5.97, 0.47, _tiles(), 0.94)
	Kit.cyl(n, 1.89, 0.37, Vector3(0, 0.55, -0.37), _bronze(), 12, 0.93)
	Kit.cyl(n, 1.54, 0.07, Vector3(0, 0.75, -0.37), _shadow(), 12)
	Kit.torus(n, 1.19, 1.31, Vector3(0, 0.79, -0.37), _ore(), Vector3.ZERO, 24)
	for i: int in 7:
		var vein := _pivot(n, Vector3(0, 0.74, -0.37), i * 51.43)
		_span(vein, Vector3(0, 0, 0.48), Vector3(0, 0.57 + (i % 3) * 0.21, 0.96), 0.27, _ore(), 0.21, 5)
	# A ring held by a pair of curved horns suspends the central crystal.
	for s: float in SIDES:
		var leg := Vector3(2.23 * s, 0.31, -0.49)
		var wrist := Vector3(1.76 * s, 3.15, -0.49)
		var crown := Vector3(0.71 * s, 4.04, -0.49)
		_span(n, leg, wrist, 0.76, _ink(), 0.61, 6)
		_span(n, wrist, crown, 0.46, _gold(), 0.42, 6)
		_span(n, leg + Vector3(0, 0, 0.64), wrist + Vector3(0, 0, 0.39), 0.19, _gold(), 0.52, 4)
		var lvl := _pivot(n, Vector3.ZERO, 0, "L2" if s < 0 else "L3")
		_spire(lvl, Vector3(1.95 * s, 0.34, -1.78), 2.78, 0.83)
		Kit.sphere(lvl, 0.25, Vector3(1.95 * s, 3.13, -1.78), _ore())
		_basket(n, Vector3(1.39 * s, 0.39, 1.85), _ore())
		_basket(n, Vector3(0.57 * s, 0.39, 2.19), _ore())
	Kit.torus(n, 0.73, 1.01, Vector3(0, 4.04, -0.49), _gold(), Vector3.ZERO, 24)
	Kit.torus(n, 0.55, 0.73, Vector3(0, 3.92, -0.49), _lapis(), Vector3.ZERO, 20)
	Kit.cyl(n, 0.52, 1.42, Vector3(0, 2.81, -0.49), _ore(), 6, 0.17, Vector3(180, 0, 0))
	Kit.cyl(n, 0.52, 0.88, Vector3(0, 3.96, -0.49), _ore(), 6, 0.05)
	Kit.omni(n, Vector3(0, 2.11, 0.15), Color("#17dfa9"), 1.63, 4.3)


# Village construction. Cloth meshes are made from four real anchor points.
# The centre hangs lower than the tie-downs, with softer ripples at the hem.
static func _cloth_point(u: float, v: float, c: Array[Vector3], sag: float) -> Vector3:
	var pos := c[0].lerp(c[1], u).lerp(c[2].lerp(c[3], u), v)
	pos.y -= sag * (0.42 * sin(u * PI) + 0.75 * sin(v * PI))
	pos.y += 0.04 * sin(7.0 * PI * u) * (0.15 + v)
	return pos

static func _cloth(n: Node3D, c: Array[Vector3], sag: float, mat: Material) -> void:
	var key := [c, sag]
	if not _canvas_meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in 16:
			for j: int in 6:
				for offset: Vector2 in [Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(0,0), Vector2(1,1), Vector2(0,1)]:
					var uv := (Vector2(i, j) + offset) / Vector2(16, 6)
					st.set_uv(uv)
					st.add_vertex(_cloth_point(uv.x, uv.y, c, sag))
		st.generate_normals()
		st.index()
		_canvas_meshes[key] = st.commit()
	var cloth := MeshInstance3D.new()
	cloth.mesh = _canvas_meshes[key]
	cloth.material_override = mat
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.add_child(cloth)

static func _awning(n: Node3D, back: Vector3, width: float, depth: float, mat: Material) -> void:
	var x := Vector3.RIGHT * width * 0.5
	var front := back + Vector3(0, -0.26, depth)
	for s: float in SIDES:
		var edge := front + s * x
		_span(n, Vector3(edge.x, 0, edge.z), edge + Vector3.UP * 0.16, 0.063, _wood())
	_span(n, front - x, front + x, 0.054, _wood())
	_cloth(n, [back - x, back + x, front - x, front + x], 0.17, mat)
	for i: int in 11:
		var p := front - x + x * (i + 0.5) * (2.0 / 11)
		p.y -= 0.085 * sin((i + 0.5) * PI / 11.0) + 0.064
		Kit.box(n, Vector3(width / 11.0, 0.21, 0.035), p, _linen() if i % 2 == 0 else mat)

static func _jar(n: Node3D, p: Vector3, size: float = 1.0) -> void:
	var g := _pivot(n, p)
	g.scale = Vector3.ONE * size
	Kit.sphere(g, 0.28, Vector3(0, 0.33, 0), _clay(), Vector3(1, 1.35, 1))
	Kit.cyl(g, 0.13, 0.23, Vector3(0, 0.69, 0), _clay(), 14, 1.32)
	Kit.cyl(g, 0.18, 0.06, Vector3(0, 0.78, 0), _bronze(), 14)
	Kit.cyl(g, 0.12, 0.025, Vector3(0, 0.81, 0), _shadow(), 10)
	Kit.cyl(g, 0.289, 0.061, Vector3(0, 0.39, 0), _linen(), 14)

static func _basket(n: Node3D, p: Vector3, contents: Material) -> void:
	Kit.cyl(n, 0.27, 0.45, p + Vector3.UP * 0.22, _wood(), 10, 1.3)
	Kit.cyl(n, 0.36, 0.078, p + Vector3.UP * 0.42, _linen(), 10)
	for j: int in 4:
		var off := Vector3(0, 0.46 + j * 0.025, 0.151).rotated(Vector3.UP, j * PI * 0.5)
		Kit.sphere(n, 0.139, p + off, contents, Vector3(1.0, 1.29, 0.88))

static func _houses(n: Node3D) -> void:
	var mud := Kit.tmat("dy_mud", "dirt_path", Color("#dcb382"), 0.35)
	Kit.pyramid(n, 5.98, 0.36, 5.95, Vector3(0, -0.07, 0), mud, 0.921)
	for s: float in SIDES:
		var h := 2.31 if s > 0 else 3.24
		var g := _pivot(n, Vector3(s * 1.31, 0, -0.96 if s < 0 else -0.06))
		Kit.pyramid(g, 2.72, h, 3.39, Vector3(0, h * 0.5, 0), _earth() if s < 0 else _stone(), 0.91)
		Kit.box(g, Vector3(2.60, 0.18, 3.16), Vector3(0, h, 0), _wood())
		Kit.box(g, Vector3(2.53, 0.12, 3.09), Vector3(0, h + 0.12, 0), _earth())
		for x: float in SIDES:
			Kit.box(g, Vector3(0.17, 0.38, 3.18), Vector3(x * 1.21, h + 0.25, 0), _earth())
			Kit.box(g, Vector3(2.47, 0.38, 0.17), Vector3(0, h + 0.25, x * 1.46), _earth())
			Kit.box(g, Vector3(0.095, 1.75, 0.18), Vector3(x * 0.49, 0.92, 1.68), _wood())
		for j: int in 5:
			_span(g, Vector3(-1.08 + j * 0.54, h - 0.13, 1.35), Vector3(-1.08 + j * 0.54, h - 0.13, 1.78), 0.084, _wood(), 0.83, 6)
		Kit.box(g, Vector3(0.86, 1.69, 0.18), Vector3(0, 0.93, 1.62), _shadow())
		Kit.box(g, Vector3(1.21, 0.14, 0.22), Vector3(0, 1.83, 1.68), _wood())
		for z: float in [-0.62, 0.62]:
			Kit.box(g, Vector3(0.09, 0.67, 0.68), Vector3(s * 1.29, 1.52, z), _shadow())
			Kit.box(g, Vector3(0.19, 0.11, 0.91), Vector3(s * 1.32, 1.15, z), _wood())
			for j: int in 3:
				Kit.box(g, Vector3(0.07, 0.69, 0.05), Vector3(s * 1.35, 1.51, z - 0.19 + j * 0.19), _wood())
		_jar(g, Vector3(-0.74, h + 0.19, -0.92), 0.84)
		_jar(g, Vector3(-0.23, h + 0.19, -1.0), 0.66)
		Kit.box(g, Vector3(1.04, 0.035, 1.58), Vector3(0.37, h + 0.205, 0.35), _red())
		for end: float in SIDES:
			Kit.box(g, Vector3(1.04, 0.018, 0.12), Vector3(0.37, h + 0.221, 0.35 + end * 0.55), _linen())
	_rug(n, Vector3(-1.29, 0.12, 1.78))
	_awning(n, Vector3(-1.29, 2.39, 0.55), 2.41, 1.93, _red())
	_jar(n, Vector3(2.34, 0.03, 1.98), 1.14)
	_jar(n, Vector3(1.94, 0.03, 2.32))
	_basket(n, Vector3(-2.14, 0.11, 1.45), _linen())

static func _rug(n: Node3D, p: Vector3) -> void:
	Kit.box(n, Vector3(1.77, 0.03, 1.67), p, _indigo())
	for s: float in SIDES:
		for d: float in [0.61, 0.72]:
			Kit.box(n, Vector3(1.77, 0.017, 0.063), p + Vector3(0, 0.019, d * s), _linen())

static func _granary(n: Node3D) -> void:
	_plate(n, Vector3(0, 0.12, 0), 5.99, 5.77, 0.36, _stone(), 0.96)
	for s: float in SIDES:
		var g := _pivot(n, Vector3(1.27 * s, 0.27, -1.03))
		Kit.cyl(g, 1.29, 2.4, Vector3(0, 1.19, 0), _earth(), 14, 0.9)
		Kit.cyl(g, 1.36, 0.32, Vector3(0, 0.17, 0), _ink(), 14, 0.97)
		Kit.cyl(g, 1.24, 0.32, Vector3(0, 2.21, 0), _bronze(), 14)
		Kit.cyl(g, 1.26, 0.11, Vector3(0, 2.39, 0), _gold(), 14)
		Kit.sphere(g, 1.22, Vector3(0, 2.4, 0), _lapis(), Vector3(1, 0.81, 1))
		Kit.cyl(g, 0.54, 0.18, Vector3(0, 3.32, 0), _gold(), 12, 0.91)
		Kit.cyl(g, 0.35, 0.12, Vector3(0, 3.42, 0), _ink(), 12)
		for i: int in 7:
			var dv := Vector3(0, 0, 1).rotated(Vector3.UP, i * TAU / 7)
			_span(g, dv * 1.29 + Vector3.UP * 0.21, dv * 1.17 + Vector3.UP * 2.16, 0.071, _bronze())
		_basket(n, Vector3(1.61 * s, 0.305, 1.76), _linen())
		_basket(n, Vector3(0.86 * s, 0.305, 2.06), _linen())
		_jar(n, Vector3(2.06 * s, 0.31, 1.04), 1.25)
		_jar(n, Vector3(0.46 * s, 0.31, 0.99), 0.96)
	_awning(n, Vector3(0, 2.49, -0.48), 4.19, 2.03, _red())

static func _nagada(n: Node3D) -> void:
	_plate(n, Vector3(0, 0.025, 0), 3.95, 3.91, 0.18, _stone())
	_rug(n, Vector3(0, 0.13, 0.21))
	for s: float in SIDES:
		var post := _pivot(n, Vector3(s * 1.51, 0.08, -0.77))
		Kit.pyramid(post, 0.95, 2.43, 1.45, Vector3(0, 1.22, 0), _earth(), 0.83)
		Kit.box(post, Vector3(0.96, 0.22, 1.37), Vector3(0, 2.43, 0), _stone())
		_banner(post, Vector3(0, 2.27, 0.91), 0.64, 1.27, true)
		_basket(n, Vector3(s * 1.22, 0.13, 0.79), _linen())
		_jar(n, Vector3(s * 0.96, 0.13, 1.41), 0.82)
	Kit.box(n, Vector3(3.77, 0.26, 0.54), Vector3(0, 2.43, -0.68), _wood())
	_awning(n, Vector3(0, 2.87, -0.72), 3.53, 2.02, _indigo())
	Kit.sphere(n, 0.27, Vector3(0, 2.96, -0.73), _gold())

static func _plantation(n: Node3D) -> void:
	var soil := Kit.tmat("dy_soil", "dirt_path", Color("#a77d52"), 0.44)
	var water := Kit.mat("dy_water", Color("#38867f"), 0.14, 0.14)
	Kit.box(n, Vector3(7.85, 0.25, 7.8), Vector3(0, 0.05, 0), soil)
	Kit.box(n, Vector3(0.36, 0.05, 7.55), Vector3(0, 0.17, 0), water)
	for s: float in SIDES:
		Kit.box(n, Vector3(0.14, 0.19, 7.59), Vector3(s * 0.24, 0.19, 0), _stone())
		Kit.box(n, Vector3(0.22, 0.33, 7.71), Vector3(s * 3.76, 0.23, 0), _earth())
		Kit.box(n, Vector3(7.64, 0.34, 0.22), Vector3(0, 0.23, s * 3.71), _earth())
		for i: int in 4:
			Kit.pyramid(n, 0.73, 0.19, 6.98, Vector3((0.76 + i * 0.78) * s, 0.25, 0), soil, 0.81)
		_basket(n, Vector3(s * 0.66, 0.21, 3.12), _linen())
	var crop := MeshInstance3D.new()
	if _crop_mesh == null:
		_crop_mesh = _grain()
	crop.mesh = _crop_mesh
	n.add_child(crop)
	Kit.cyl(n, 0.73, 0.81, Vector3(0, 0.49, -3.13), _stone(), 12)
	Kit.cyl(n, 0.56, 0.05, Vector3(0, 0.89, -3.13), water, 12)
	Kit.torus(n, 0.53, 0.79, Vector3(0, 0.94, -3.13), _clay(), Vector3.ZERO, 20)
	_span(n, Vector3(0, 0.4, -3.18), Vector3(0, 2.31, -3.18), 0.066, _wood())
	_banner(n, Vector3(0, 2.25, -3.01), 0.92, 1.23)

## One deterministic shared wind-animated mesh per field, independent of game RNG.
static func _grain() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14487
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in SIDES:
		for i: int in 4:
			for j: int in 31:
				if i == 0 and (j <= 1 or j > 27):
					continue
				var p := Vector3((0.75 + i * 0.78) * s, 0.27, (j - 15) * 0.21)
				p.x += rng.randf_range(-0.12, 0.12)
				var h := rng.randf_range(0.49, 0.95)
				for k: int in 6:
					var right := Vector3.RIGHT.rotated(Vector3.UP, k * 2.39 + j * 0.44)
					var tip := p + Vector3.UP * h * (0.62 + k * 0.07) + right * (0.4 - k * 0.049)
					var mid := p.lerp(tip, 0.56) + Vector3.UP * 0.13
					var side := right.cross(Vector3.UP) * 0.081
					var leaf := Color("#5d9b34").lerp(Color("#b1b02e"), rng.randf())
					for pt: Vector3 in [p, mid + side, tip, p, tip, mid - side]:
						st.set_uv(Vector2(0, (pt.y - p.y) / h))
						var color := Color("#263812") if pt == p else (Color("#fcb832") if k >= 4 and pt == tip else leaf)
						st.set_color(color.srgb_to_linear())
						st.add_vertex(pt)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/dynasty_reeds.gdshader")
	st.set_material(mat)
	return st.commit()


## Open-front pavilion of the resistance. The palette is independent of the
## System Lord's court, with dyed sailcloth and supplies from Earth.
static func _camp(n: Node3D) -> void:
	_plate(n, Vector3(0, 0.016, 0), 7.85, 7.86, 0.17, Kit.tmat("dy_camp", "dirt_path", Color("#c19d72"), 0.3))
	var tent := _pivot(n, Vector3(-0.64, 0, -1.33), -6)
	for s: float in SIDES:
		var back := Vector3(s * 2.32, 1.87, -1.71)
		var front := Vector3(s * 2.32, 1.98, 1.54)
		var ridge_front := Vector3(0, 3.83, 1.75)
		var ridge_back := Vector3(0, 3.42, -1.93)
		_cloth(tent, [ridge_back, back, ridge_front, front], 0.51, _indigo())
		_cloth(tent, [back, front, Vector3(s * 2.52, 0.12, -1.91), Vector3(2.41 * s, 0.12, 1.46)], 0.31, _linen())
		_cloth(tent, [ridge_front, front, Vector3(s * 1.53, 0.12, 1.57), Vector3(2.41 * s, 0.12, 1.46)], 0.16, _linen())
		_span(tent, Vector3(s * 2.32, 0.07, -1.71), back, 0.075, _wood())
		_span(tent, Vector3(s * 2.32, 0.07, 1.54), front, 0.075, _wood())
		_span(tent, front, Vector3(s * 2.88, 0.11, 2.55), 0.025, _wood())
		_span(tent, front, ridge_front, 0.069, _wood())
	Kit.box(tent, Vector3(4.52, 1.87, 0.12), Vector3(0, 1.08, -1.72), _indigo())
	_span(tent, Vector3(0, 0, -1.91), Vector3(0, 3.81, -1.91), 0.091, _wood())
	_span(tent, Vector3(0, 3.42, -1.93), Vector3(0, 3.83, 1.98), 0.094, _wood())
	_banner(tent, Vector3(0, 3.77, 1.94), 0.9, 1.28, true)
	_rug(tent, Vector3(0, 0.12, 0.32))
	Kit.omni(tent, Vector3(0, 1.34, 0.74), SUN, 1.24, 3.57)
	for i: int in 9:
		var a := deg_to_rad(135.0 + i * 11.25)
		var p := Vector3(sin(a), 0, cos(a)) * 3.44
		Kit.box(n, Vector3(0.69, 0.61, 0.47), p + Vector3.UP * 0.35, _stone(), Vector3(0, rad_to_deg(a), 0))
	var fire := Vector3(0.21, 0.11, 1.96)
	PropLib.instance(n, "stone_fire_pit", fire, 0, 0.89)
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = preload("res://shaders/dynasty_hearth.gdshader")
	for i: int in 6:
		var offset := Vector3(0, 0, 0.228).rotated(Vector3.UP, i * TAU / 6)
		var spark := Kit.cyl(n, 0.155, 0.61 + (i % 3) * 0.159, fire + offset + Vector3.UP * 0.51, _flame, 9, 0.07)
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_span(n, fire + offset * 1.97 + Vector3.UP * 0.22, fire + offset * 0.41 + Vector3.UP * 0.52, 0.102, _wood(), 0.82, 6)
	Kit.omni(n, fire + Vector3.UP * 0.72, SUN, 1.88, 4.8)
	for s: float in SIDES:
		_span(n, Vector3(s * 2.67, 0, 2.26), Vector3(s * 2.67, 3.41, 2.26), 0.07, _wood())
		_banner(n, Vector3(s * 2.67, 3.3, 2.43), 0.87, 1.82, true)
		_jar(n, Vector3(s * 2.21, 0.11, 2.43), 1.17)
	PropLib.instance(n, "old_military_crate", Vector3(2.75, 0.11, -0.43), 1.43, 1.0)
	PropLib.instance(n, "old_military_crate", Vector3(2.75, 0.37, -0.43), 1.64, 0.91)
	_basket(n, Vector3(2.73, 0.11, 1.21), _linen())

## Stage additions are grounded in each model's own sockets. The production
## level children of the mine remain independent of these age decorations.
static func age_dress(n: Node3D, type: String, w: float, d: float, age: int) -> void:
	if age <= 1:
		return
	match type:
		"palace":
			for s: float in SIDES:
				_torch(n, Vector3(s * 3.23, 8.91, 4.14), 0.84)
				if age >= 3:
					_spire(n, Vector3(s * 6.67, 3.58, -6.4), 6.09, 1.11)
				if age >= 4:
					_span(n, Vector3(s * 3.56, 7.95, -1.49), Vector3(0, 14.2, -1.49), 0.19, _gold(), 0.51)
			if age >= 4:
				Kit.torus(n, 2.16, 2.48, Vector3(0, 13.51, -1.49), _gold(), Vector3(90, 0, 0), 32)
				Kit.torus(n, 1.93, 2.11, Vector3(0, 13.51, -1.49), _ember(), Vector3(90, 0, 0), 32)
		"garrison":
			for s: float in SIDES:
				_torch(n, Vector3(2.81 * s, 5.21, 2.65), 0.71)
				if age >= 3:
					_spire(n, Vector3(3.64 * s, 3.52, -1.79), 2.72, 0.74)
			if age >= 4:
				Kit.torus(n, 1.03, 1.24, Vector3(0, 5.42, -1.47), _gold(), Vector3(90, 0, 0), 26)
		"training_grounds":
			for s: float in SIDES:
				_banner(n, Vector3(s * 2.25, 3.11, 4.23), 0.67, 1.84)
				if age >= 3:
					_spire(n, Vector3(s * 4.48, 1.78, 0), 3.22, 0.68)
			if age >= 4:
				_sun(n, Vector3(0, 5.66, -3.71), 0.75)
		"glider_pad":
			for i: int in range(2, age + 1):
				Kit.torus(n, i * 0.37 + 0.53, i * 0.37 + 0.61, Vector3(0, 1.37, 0), _ember(), Vector3.ZERO, 24)
		"goauld_mine":
			for i: int in range(2, age + 1):
				Kit.torus(n, 0.55, 0.65, Vector3(0, 4.1 - i * 0.33, -0.49), _gold(), Vector3.ZERO, 18)
		"jaffa_camp":
			_jar(n, Vector3(-1.54, 0.11, 2.49), 0.89)
			if age >= 3:
				_basket(n, Vector3(1.53, 0.11, 2.64), _linen())
			if age >= 4:
				_jar(n, Vector3(2.68, 0.11, -1.92), 1.36)
		"storehouse":
			for s: float in SIDES:
				_jar(n, Vector3(s * 0.32, 0.31, 2.13), 0.85)
				if age >= 3:
					_torch(n, Vector3(1.27 * s, 3.72, -1.03), 0.58)
			if age >= 4:
				_sun(n, Vector3(0, 2.35, 1.67), 0.4)
		"slave_quarters":
			for i: int in range(2, age + 1):
				_jar(n, Vector3(-2.03, 3.43, -1.9 + (i - 1) * 0.59), 0.77)
		"slave_fields":
			for s: float in SIDES:
				_jar(n, Vector3(3.55 * s, 0.36, 3.52), 0.97)
				if age >= 3:
					_jar(n, Vector3(3.55 * s, 0.36, -3.52), 0.97)
			if age >= 4:
				_span(n, Vector3(-0.28, 0.3, -2.42), Vector3(0.28, 0.3, -2.42), 0.14, _bronze())
	StaticDetail.flatten(n)
	StaticDetail.batch(n)
