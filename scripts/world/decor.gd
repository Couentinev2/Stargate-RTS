class_name Decor
extends RefCounted
## Hand-built landmark props for each planet (all procedural).

const Landmarks := preload("res://scripts/world/gateworld_landmarks.gd")
static var _pines: Array[Mesh] = []
static var _pine_material: ShaderMaterial

static func _node(z: PlanetZone, p: Vector3, rot_y: float = 0.0) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = p
	n.rotation.y = rot_y
	z.decor.add_child(n)
	return n

static func _sand() -> Material:
	return Kit.tmat("d_sandstone", "sandstone", Color(1.0, 0.86, 0.66), 0.12)

static func pyramid(z: PlanetZone, p: Vector3) -> void:
	if not GameState.headless:
		Landmarks.pyramid_hall(_node(z, p))
	z.set_solid_rect(p, 60.0, 60.0)
	z.set_solid_rect(p + Vector3(0, 0, 31.0), 24.0, 6.0)

static func obelisks(z: PlanetZone, gate: Vector3) -> void:
	for sx: float in [-13.0, 13.0]:
		for dz: float in [6.0, 22.0]:
			var p: Vector3 = z.snap(gate + Vector3(sx, 0, dz))
			if not GameState.headless:
				Landmarks.waystone(_node(z, p), dz == 6.0)
			z.set_solid_rect(p, 2.0, 2.0)

static func nagada(z: PlanetZone, p: Vector3) -> void:
	var rad: float = 27.0
	if not GameState.headless:
		Landmarks.nagada_square(_node(z, p), rad)
	# block the whole walled city
	var c0: Vector2i = z.cell_of(p - Vector3(rad + 2, 0, rad + 2))
	var c1: Vector2i = z.cell_of(p + Vector3(rad + 2, 0, rad + 2))
	for y: int in range(c0.y, c1.y + 1):
		for x: int in range(c0.x, c1.x + 1):
			if z.cell_center(Vector2i(x, y)).distance_to(p) < rad + 2.0:
				z.solid[y * z.n + x] = 1

static func cartouche(z: PlanetZone, p: Vector3) -> void:
	if not GameState.headless:
		Landmarks.addresses(_node(z, p))
	z.set_solid_rect(p + Vector3(0, 0, -4.5), 8.0, 2.0)

static func jaffa_village(z: PlanetZone, p: Vector3) -> void:
	var n: Node3D = _node(z, p)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 991
	for i: int in 9:
		var a: float = TAU * float(i) / 9.0
		var d: float = rng.randf_range(9.0, 18.0)
		var hp: Vector3 = Vector3(cos(a) * d, 0, sin(a) * d)
		var r: float = rng.randf_range(2.4, 3.4)
		if not GameState.headless:
			Landmarks.roundhouse(n, hp, r, i)
		z.set_solid_rect(p + hp, r * 1.6, r * 1.6)
	if not GameState.headless:
		Landmarks.hearth(n)

static func _hang_banner(n: Node3D, p: Vector3) -> void:
	if not GameState.headless:
		DynastyArch._banner(n, p + Vector3.UP * 1.825, 1.55, 3.65)

static func temple_avenue(z: PlanetZone, gate: Vector3) -> void:
	var chulak: bool = z.id == "chulak"
	for i: int in 4:
		for sx: float in [-9.0, 9.0]:
			var p: Vector3 = z.snap(gate + Vector3(sx, 0, 8.0 + float(i) * 9.0))
			if not GameState.headless:
				Landmarks.processional_column(_node(z, p), chulak, i, signf(sx))
			z.set_solid_rect(p, 2.0, 2.0)

## Painted route markers identify the choices visible from each landing zone.
static func expedition_routes(z: PlanetZone) -> void:
	if GameState.headless:
		return
	var cyan := Color("#86d2c3")
	var amber := Color("#e3bf79")
	if z.id == "abydos":
		_route_marker(z, z.poi["cartouche_trail"], z.poi["cartouche"], "CARTOUCHE", cyan)
		_route_marker(z, z.poi["nagada_trail"], z.poi["nagada"], "NAGADA", amber)
		var pad: Vector3 = z.poi["fob"]
		var chalk: Material = Kit.unshaded("expedition_pad_ink", cyan, 0.8)
		for x: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				var row: Vector3 = z.snap(pad + Vector3(x * 4.3, 0, side * 5.1))
				var column: Vector3 = z.snap(pad + Vector3(x * 5.1, 0, side * 4.3))
				_route_paint(z.decor, Vector3(1.75, 0.03, 0.20), row, chalk)
				_route_paint(z.decor, Vector3(0.20, 0.03, 1.75), column, chalk)
		_route_caption(z, pad + Vector3(0, 0, 7.5), "AVANT-POSTE", cyan)
	else:
		_route_marker(z, z.poi["village_trail"], z.poi["village"], "VILLAGE", cyan)
		_route_marker(z, z.poi["palace_trail"], z.poi["palace"], "PALAIS", Color("#ef9e75"))
		_route_marker(z, z.poi["palace_flank"], Vector3(-145, 0, -85), "SENTIER DU PALAIS", cyan)

static func _route_marker(z: PlanetZone, point: Vector3, target: Vector3, caption: String, color: Color) -> void:
	var toward: Vector3 = (target - point) * Vector3(1, 0, 1)
	var p: Vector3 = z.snap(point)
	var mark: Node3D = _node(z, p, atan2(toward.x, toward.z))
	var ink: Material = Kit.unshaded("expedition_route_%s" % color.to_html(false), color, 0.78)
	for x: float in [-1.0, 1.0]:
		_route_paint(mark, Vector3(0.25, 0.04, 1.75), Vector3(x * 0.58, 0, 0.28), ink, -x * 44.0)
	_route_caption(z, p + Vector3(0, 0, 2.8), caption, color)

static func _route_paint(parent: Node3D, size: Vector3, p: Vector3, ink: Material, angle: float = 0.0) -> void:
	var stroke: MeshInstance3D = Kit.box(parent, size, p + Vector3(0, 0.12, 0), ink, Vector3(0, angle, 0))
	stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _route_caption(z: PlanetZone, p: Vector3, text: String, color: Color) -> void:
	var tag: Label3D = Label3D.new()
	tag.text = text
	tag.font = UiTheme.font_stencil()
	tag.font_size = 50
	tag.pixel_size = 0.041
	tag.outline_size = 6
	tag.modulate = color
	tag.outline_modulate = Color(0.07, 0.12, 0.14, 0.9)
	tag.position = z.snap(p) + Vector3(0, 0.36, 0)
	tag.rotation.x = -PI * 0.5
	z.decor.add_child(tag)

## The spruces share three meshes. Per-vertex color gives depth to the whorls in a single surface.
static func pine_mesh(variant: int) -> Mesh:
	if _pines.is_empty():
		for i: int in 3:
			_pines.append(_make_pine(i))
	return _pines[variant]

static func _pine_vertex(st: SurfaceTool, point: Vector3, normal: Vector3, tint: Color, uv: Vector2 = Vector2(-1.0, 0.0)) -> void:
	st.set_normal(normal)
	st.set_color(tint.srgb_to_linear())
	st.set_uv(uv)
	st.add_vertex(point)

static func _make_pine(variant: int) -> Mesh:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 889 + variant
	var greens: Array[Color] = [Color("#2e4738"), Color("#384c38"), Color("#344c45")]
	var pine: Color = greens[variant]
	var bark: Color = Color("#504137")
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 7:
		var a: float = TAU * float(i) / 7.0
		var b: float = TAU * float(i + 1) / 7.0
		var first: Vector3 = Vector3(cos(a), 0, sin(a))
		var next: Vector3 = Vector3(cos(b), 0, sin(b))
		var f0: Vector3 = first * 0.29 - Vector3(0, 0.15, 0)
		var f1: Vector3 = next * 0.29 - Vector3(0, 0.15, 0)
		var t0: Vector3 = first * 0.11 + Vector3(0.12, 5.1, 0)
		var t1: Vector3 = next * 0.11 + Vector3(0.12, 5.1, 0)
		_pine_vertex(st, f0, first, bark.darkened(0.17))
		_pine_vertex(st, f1, next, bark.darkened(0.17))
		_pine_vertex(st, t0, first, bark)
		_pine_vertex(st, f1, next, bark.darkened(0.17))
		_pine_vertex(st, t1, next, bark)
		_pine_vertex(st, t0, first, bark)
	for level: int in 7:
		var height: float = 1.8 + float(level) * 1.03
		var radius: float = (2.42 - float(level) * 0.285) * (1.0 - float(variant) * 0.055)
		var skew: Vector3 = Vector3(sin(height * 0.5) * 0.23, height, cos(height * 0.9) * 0.17)
		var peak: Vector3 = skew + Vector3(0, 2.3 - float(level) * 0.09, 0)
		var spin: float = rng.randf() * TAU
		var ring: PackedVector3Array = PackedVector3Array()
		var tips: PackedColorArray = PackedColorArray()
		var sides: int = 32
		for i: int in sides:
			var angle: float = spin + TAU * float(i) / float(sides)
			var length: float = rng.randf_range(0.76, 1.15) * radius * (0.53 if i % 2 == 0 else 1.0)
			var droop: float = rng.randf_range(-0.36, 0.36) - (0.28 if i % 2 == 0 else 0.0)
			ring.append(skew + Vector3(cos(angle) * length, droop, sin(angle) * length))
			tips.append(pine.lerp(Color("#7c8c54"), rng.randf_range(0.04, 0.24)))
		for i: int in sides:
			var following: int = (i + 1) % sides
			var outward: Vector3 = ((ring[i] + ring[following]) * 0.5 - skew).normalized()
			var normal: Vector3 = (outward + Vector3.UP * 0.8).normalized()
			_pine_vertex(st, ring[i], normal, tips[i], Vector2(0.0, 1.0))
			_pine_vertex(st, ring[following], normal, tips[following], Vector2(1.0, 1.0))
			_pine_vertex(st, peak, normal, pine.darkened(0.17), Vector2(0.5, 0.0))
			_pine_vertex(st, ring[following], Vector3.DOWN, tips[following].darkened(0.26), Vector2(1.0, 1.0))
			_pine_vertex(st, ring[i], Vector3.DOWN, tips[i].darkened(0.26), Vector2(0.0, 1.0))
			_pine_vertex(st, skew - Vector3(0, 0.38, 0), Vector3.DOWN, pine.darkened(0.46), Vector2(0.5, 0.0))
	if _pine_material == null:
		_pine_material = ShaderMaterial.new()
		_pine_material.shader = preload("res://shaders/pine_boughs.gdshader")
	st.set_material(_pine_material)
	return st.commit()

## Plant the edge of the existing no-build gate clearing. Tall silhouettes stay
## at the sides, with a clear approach along the center for units and the camera.
static func chulak_gate_grove(z: PlanetZone) -> void:
	if GameState.headless:
		return
	for side: float in [-1.0, 1.0]:
		for i: int in 2:
			var p: Vector3 = z.snap(z.gate_pos + Vector3(side * (13.7 - float(i) * 0.6), 0, 2.0 + float(i) * 8.9))
			var tree: MeshInstance3D = MeshInstance3D.new()
			tree.mesh = pine_mesh((i + (1 if side > 0.0 else 0)) % 3)
			tree.position = p
			tree.rotation.y = side * (0.4 + float(i) * 1.9)
			tree.scale = Vector3.ONE * (1.25 - float(i) * 0.43)
			z.decor.add_child(tree)
			PropLib.instance(z.decor, "fern_02", z.snap(p + Vector3(side * 1.1, 0, 0.6)), side * 0.8, 1.75, Color("#b6c7ad"), false)
			PropLib.instance(z.decor, "fern_02", z.snap(p + Vector3(-side * 1.15, 0, -0.75)), side * 0.3, 1.3, Color("#9fb4a0"), false)

## Area 51 surface: runway with markings, control tower, three hangars, radar, fences and the SGC transport pad.
static func area51(z: PlanetZone) -> void:
	var conc: Material = Kit.tmat("d_a51_conc", "concrete_floor", Color(0.82, 0.82, 0.8), 0.12)
	var metal: Material = Kit.tmat("d_a51_metal", "metal_plates", Color(0.62, 0.64, 0.62), 0.2, 0.5, 0.8)
	var white: Material = Kit.mat("d_a51_white", Color(0.92, 0.92, 0.88), 0.6)
	var yellow: Material = Kit.mat("d_a51_yellow", Color(0.95, 0.78, 0.15), 0.6)
	var dark: Material = Kit.mat("d_a51_dark", Color(0.08, 0.09, 0.1), 0.5)
	var glass: Material = Kit.mat("d_a51_glass", Color(0.1, 0.16, 0.2), 0.1, 0.4, Color(0.3, 0.6, 0.8), 0.4)
	var red: Material = Kit.mat("d_a51_red", Color(0.9, 0.1, 0.05), 0.4, 0.0, Color(1.0, 0.15, 0.05), 3.0)
	# runway centre-line dashes and threshold bars
	var rw: Vector3 = z.poi["runway"]
	var rn: Node3D = _node(z, z.snap(rw))
	for i: int in 22:
		Kit.box(rn, Vector3(5.0, 0.06, 0.5), Vector3(-131.0 + float(i) * 12.5, 0.05, 0), white)
	for sx: float in [-142.0, 142.0]:
		for j: int in 6:
			Kit.box(rn, Vector3(4.0, 0.06, 0.7), Vector3(sx, 0.05, -6.0 + float(j) * 2.4), white)
	for sz: float in [-8.0, 8.0]:
		for i2: int in 12:
			Kit.sphere(rn, 0.25, Vector3(-138.0 + float(i2) * 25.0, 0.2, sz), red)
	# transport pad: where the SGC transport lands
	var pad: Node3D = _node(z, z.snap(z.poi["pad"]))
	Kit.cyl(pad, 8.0, 0.25, Vector3(0, 0.1, 0), conc, 24)
	Kit.torus(pad, 6.6, 7.2, Vector3(0, 0.25, 0), yellow)
	Kit.box(pad, Vector3(0.8, 0.06, 6.0), Vector3(-1.6, 0.26, 0), yellow)
	Kit.box(pad, Vector3(0.8, 0.06, 6.0), Vector3(1.6, 0.26, 0), yellow)
	Kit.box(pad, Vector3(2.4, 0.06, 0.8), Vector3(0, 0.26, 0), yellow)
	z.set_nobuild_disc(z.poi["pad"], 10.0)
	# control tower
	var tp: Vector3 = z.snap(z.poi["tower"])
	var tw: Node3D = _node(z, tp)
	Kit.box(tw, Vector3(4.0, 14.0, 4.0), Vector3(0, 7.0, 0), conc)
	Kit.cyl(tw, 4.2, 3.0, Vector3(0, 15.5, 0), glass, 8)
	Kit.cyl(tw, 4.6, 0.6, Vector3(0, 17.3, 0), metal, 8)
	Kit.box(tw, Vector3(0.3, 4.0, 0.3), Vector3(0, 19.6, 0), metal)
	Kit.sphere(tw, 0.35, Vector3(0, 21.7, 0), red)
	Kit.box(tw, Vector3(10.0, 3.5, 7.0), Vector3(5.0, 1.75, 4.0), conc)
	z.set_solid_rect(tp + Vector3(3.0, 0, 2.0), 12.0, 9.0)
	# hangars: arched roofs (half cylinders) over concrete aprons
	var hp: Vector3 = z.poi["hangars"]
	for i3: int in 3:
		var hc: Vector3 = z.snap(hp + Vector3(0, 0, -34.0 + float(i3) * 24.0))
		var hn: Node3D = _node(z, hc)
		Kit.box(hn, Vector3(26.0, 0.2, 20.0), Vector3(-6.0, 0.1, 0), conc)
		Kit.cyl(hn, 9.0, 22.0, Vector3(6.0, 0, 0), metal, 16, 1.0, Vector3(0, 0, 90))
		Kit.box(hn, Vector3(0.4, 7.5, 15.0), Vector3(-5.0, 3.7, 0), dark)
		Kit.box(hn, Vector3(0.5, 0.5, 16.0), Vector3(-5.2, 8.0, 0), yellow)
		z.set_solid_rect(hc + Vector3(6.0, 0, 0), 22.0, 18.0)
	# radar dish on a mast
	var rp: Vector3 = z.snap(Vector3(-110, 0, -10))
	var rd: Node3D = _node(z, rp)
	Kit.box(rd, Vector3(1.2, 9.0, 1.2), Vector3(0, 4.5, 0), metal)
	Kit.cyl(rd, 3.6, 0.5, Vector3(0, 9.6, 0), white, 20, 1.0, Vector3(60, 0, 0))
	z.set_solid_rect(rp, 3.0, 3.0)
	# perimeter fence along the south edge, with warning signs
	for i4: int in 34:
		var fp: Vector3 = z.snap(Vector3(-165.0 + float(i4) * 10.0, 0, 160.0))
		var fn: Node3D = _node(z, fp)
		Kit.box(fn, Vector3(0.15, 2.4, 0.15), Vector3(0, 1.2, 0), metal)
		Kit.box(fn, Vector3(10.0, 0.06, 0.06), Vector3(5.0, 2.2, 0), metal)
		Kit.box(fn, Vector3(10.0, 0.06, 0.06), Vector3(5.0, 1.2, 0), metal)
		if i4 % 6 == 0:
			Kit.box(fn, Vector3(1.4, 1.0, 0.06), Vector3(0, 1.6, 0.1), red)

## Ancient beacon spire: a tall ringed stone needle with a glowing crown, seen from across the map.
static func spire(z: PlanetZone, p: Vector3, biome: String) -> void:
	var n: Node3D = _node(z, p)
	var col: Color = {"desert": Color(0.95, 0.82, 0.62), "forest": Color(0.6, 0.62, 0.58), "volcanic": Color(0.32, 0.28, 0.27), "storm": Color(0.55, 0.6, 0.66)}.get(biome, Color(0.7, 0.7, 0.7))
	var glow: Color = Color(1.0, 0.45, 0.15) if biome == "volcanic" else Color(0.45, 0.85, 1.0)
	var stone: Material = Kit.tmat("d_spire_" + biome, "sandstone", col, 0.1)
	var lit: Material = Kit.mat("d_spire_glow_" + biome, glow * 0.4, 0.3, 0.0, glow, 2.2)
	Kit.cyl(n, 7.0, 1.2, Vector3(0, 0.3, 0), stone, 10)
	for i: int in 6:
		var a: float = TAU * float(i) / 6.0
		Kit.box(n, Vector3(1.4, 4.5, 1.4), Vector3(cos(a) * 9.0, 2.0, sin(a) * 9.0), stone, Vector3(0, -rad_to_deg(a), 0))
		z.set_solid_rect(p + Vector3(cos(a) * 9.0, 0, sin(a) * 9.0), 2.0, 2.0)
	Kit.pyramid(n, 4.2, 26.0, 4.2, Vector3(0, 13.5, 0), stone, 0.35)
	for h: float in [7.0, 14.0, 20.0]:
		var r: float = 2.0 - h * 0.06
		Kit.torus(n, r - 0.25, r + 0.25, Vector3(0, h, 0), lit)
	Kit.sphere(n, 0.9, Vector3(0, 27.4, 0), lit)
	Kit.omni(n, Vector3(0, 26.0, 0), glow, 2.5, 30.0)
	z.set_solid_rect(p, 6.0, 6.0)

static func tollan_ruins(z: PlanetZone, p: Vector3) -> void:
	var n: Node3D = _node(z, p)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7763
	for i: int in 8:
		var a: float = TAU * float(i) / 8.0 + rng.randf() * 0.4
		var d: float = rng.randf_range(6.0, 16.0)
		var hp: Vector3 = Vector3(cos(a) * d, 0, sin(a) * d)
		var h: float = rng.randf_range(6.0, 18.0)
		var w: float = rng.randf_range(3.0, 5.0)
		var tilt: Vector3 = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 90), rng.randf_range(-12, 12))
		if not GameState.headless:
			Landmarks.furnace(n, hp, w, h, tilt, i)
		z.set_solid_rect(p + hp, w + 1.0, w + 1.0)
	if not GameState.headless:
		Landmarks.crucible(n)

static func heliopolis_ruins(z: PlanetZone, p: Vector3) -> void:
	if not GameState.headless:
		Landmarks.meeting_hall(_node(z, p))
	z.set_solid_rect(p + Vector3(0, 0, -12.0), 32.0, 14.0)

static func gate_room(z: PlanetZone) -> void:
	z.set_solid_rect(Vector3(0, 0, -23.0), 30.0, 2.0)
	if not GameState.headless:
		preload("res://scripts/world/sgc_interior.gd").new().hall(_node(z,Vector3.ZERO))

# ------------------------------------------------------------------ MultiMesh scatter (non-blocking detail)

static func _tuft_mesh() -> Mesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 6:
		var a: float = float(i) * 1.05
		var lean: Vector3 = Vector3(cos(a * 1.7) * 0.25, 0, sin(a * 1.3) * 0.25)
		var base: Vector3 = Vector3(cos(a) * 0.16, 0, sin(a) * 0.16)
		var side: Vector3 = Vector3(-sin(a), 0, cos(a)) * 0.09
		var h: float = 0.55 + float(i % 3) * 0.2
		st.set_normal(Vector3.UP); st.set_color(Color(0.6, 0.6, 0.6)); st.add_vertex(base - side)
		st.set_normal(Vector3.UP); st.set_color(Color(0.6, 0.6, 0.6)); st.add_vertex(base + side)
		st.set_normal(Vector3.UP); st.set_color(Color(1.2, 1.2, 1.0)); st.add_vertex(base + lean + Vector3(0, h, 0))
	return st.commit()

static func _mm(z: PlanetZone, mesh: Mesh, mat: Material, transforms: Array, vis_range: float) -> void:
	if transforms.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i: int in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_range > 0.0:
		mmi.visibility_range_end = vis_range
		mmi.visibility_range_end_margin = 20.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	z.decor.add_child(mmi)

static func scatter_props(z: PlanetZone, ctx: Dictionary, biome: String) -> void:
	if GameState.headless:
		return
	var rng: RandomNumberGenerator = ctx["rng"]
	var stones: Array = []
	var tufts: Array = []
	var stone_count: int = 900
	var tuft_count: int = 0
	match biome:
		"forest": tuft_count = 9000; stone_count = 300
		"storm": tuft_count = 2500; stone_count = 900
		"desert": tuft_count = 500; stone_count = 900
		"volcanic": stone_count = 1100
	var area: float = (z.size * z.size) / maxf(1.0, pow(float(z.def.get("design_size", z.size)), 2.0))
	stone_count = int(float(stone_count) * area)
	tuft_count = int(float(tuft_count) * area)
	for i: int in stone_count:
		var p: Vector3 = Vector3(rng.randf_range(-z.half, z.half), 0, rng.randf_range(-z.half, z.half))
		p = z.snap(p)
		if p.y < z.water_level + 0.2:
			continue
		var s: float = rng.randf_range(0.12, 0.5)
		var b: Basis = Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)).scaled(Vector3(s * 1.4, s, s * 1.2))
		# Consume the usual random draws even where the bridge deck replaces ground.
		if ctx.has("lanes") and z.nobuild[z.cell_of(p).y * z.n + z.cell_of(p).x]:
			continue
		stones.append(Transform3D(b, p + Vector3(0, s * 0.2, 0)))
	for i: int in tuft_count:
		var p2: Vector3 = Vector3(rng.randf_range(-z.half, z.half), 0, rng.randf_range(-z.half, z.half))
		p2 = z.snap(p2)
		if p2.y < z.water_level + 0.3 or z.nobuild[z.cell_of(p2).y * z.n + z.cell_of(p2).x] != 0:
			continue
		if biome == "forest" and ZoneGen._road_dist(ctx, p2.x, p2.z) < 1.0:
			continue
		if _on_gate_paving(z, p2):
			continue
		var s2: float = rng.randf_range(0.35, 0.75)
		tufts.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(s2, s2, s2)), p2))
	var stone_mat: Material
	match biome:
		"desert": stone_mat = Kit.tmat("rk_sand", "sandstone", Color(1.0, 0.86, 0.7), 0.3)
		"forest": stone_mat = Kit.tmat("rk_grey", "rock_grey", Color(0.9, 0.9, 0.9), 0.3)
		"volcanic": stone_mat = Kit.tmat("rk_basalt", "volcanic_rock", Color(0.75, 0.68, 0.66), 0.3)
		_: stone_mat = Kit.tmat("rk_slate", "rock_wet_dark", Color(1.5, 1.7, 1.9), 0.3)
	_mm(z, Kit.prism_mesh(6, 0.6), stone_mat, stones, 160.0)
	if not tufts.is_empty():
		var gm: ShaderMaterial = ShaderMaterial.new()
		gm.shader = load("res://shaders/grass.gdshader")
		match biome:
			"forest": gm.set_shader_parameter("color", Color("#58784a") if z.id == "chulak" else Color(0.3, 0.5, 0.16))
			"storm": gm.set_shader_parameter("color", Color(0.22, 0.4, 0.34))
			"desert": gm.set_shader_parameter("color", Color(0.62, 0.55, 0.3))
		_mm(z, _tuft_mesh(), gm, tufts, 130.0)
	scatter_scans(z, ctx, biome)

## Scanned rocks, plants and debris per biome. "solid": dresses blocked rock (big boulders and cliffs, so what blocks
## looks like it blocks); "edge": free ground next to rock (trees, bushes cluster there); "open": anywhere off roads.
const SCANS: Dictionary = {
	"desert": [["namaqualand_cliff_01", 26, 0.9, 1.6, "solid", Color(1.05, 0.88, 0.7)], ["namaqualand_boulder_02", 90, 1.2, 2.6, "solid", Color(1.05, 0.88, 0.7)],
		["namaqualand_boulder_05", 70, 0.8, 1.8, "edge", Color(1.05, 0.88, 0.7)], ["quiver_tree_01", 26, 1.4, 2.2, "edge", Color.WHITE],
		["dead_quiver_trunk", 30, 1.2, 2.0, "edge", Color.WHITE], ["dead_tree_trunk", 24, 0.8, 1.3, "open", Color(1.0, 0.92, 0.8)],
		["wild_rooibos_bush", 140, 0.8, 1.5, "edge", Color(1.0, 0.95, 0.8)], ["shrub_04", 160, 1.5, 2.8, "open", Color(1.0, 0.92, 0.7)],
		["namaqualand_rocks_01", 220, 1.0, 2.0, "open", Color(1.05, 0.88, 0.7)], ["stone_fire_pit", 0, 1.0, 1.0, "open", Color.WHITE]],
	"forest": [["rock_moss_set_01", 30, 0.8, 1.4, "solid", Color.WHITE], ["boulder_01", 90, 1.0, 2.4, "solid", Color.WHITE],
		["rock_face_01", 20, 1.0, 1.6, "solid", Color.WHITE], ["fern_02", 420, 0.8, 1.6, "edge", Color.WHITE],
		["shrub_01", 160, 1.0, 1.8, "edge", Color.WHITE], ["shrub_03", 300, 1.4, 2.6, "open", Color.WHITE],
		["tree_stump_01", 40, 0.8, 1.3, "edge", Color.WHITE], ["dead_tree_trunk", 30, 0.9, 1.4, "edge", Color.WHITE]],
	"volcanic": [["rock_face_01", 26, 1.0, 1.8, "solid", Color(0.5, 0.46, 0.45)], ["boulder_01", 110, 1.0, 2.6, "solid", Color(0.45, 0.42, 0.42)],
		["namaqualand_boulder_05", 120, 0.8, 1.8, "edge", Color(0.42, 0.4, 0.4)], ["dead_tree_trunk", 40, 0.8, 1.3, "open", Color(0.35, 0.32, 0.3)],
		["moon_rock_01", 260, 6.0, 12.0, "open", Color(0.5, 0.46, 0.45)]],
	"storm": [["rock_face_01", 26, 1.0, 1.8, "solid", Color(0.8, 0.86, 0.92)], ["boulder_01", 110, 1.0, 2.6, "solid", Color(0.8, 0.86, 0.92)],
		["rock_moss_set_01", 24, 0.8, 1.3, "edge", Color(0.85, 0.9, 0.95)], ["crystalline_iceplant", 200, 1.0, 1.8, "open", Color(0.8, 0.95, 0.9)],
		["fern_02", 120, 0.6, 1.1, "edge", Color(0.75, 0.85, 0.8)], ["tree_stump_01", 30, 0.8, 1.2, "edge", Color(0.8, 0.8, 0.85)]],
	"nevada": [["namaqualand_boulder_02", 40, 1.0, 2.2, "solid", Color(1.0, 0.9, 0.78)], ["wild_rooibos_bush", 120, 0.7, 1.3, "open", Color(0.95, 0.9, 0.75)],
		["shrub_04", 140, 1.4, 2.4, "open", Color(0.95, 0.9, 0.7)], ["namaqualand_rocks_01", 160, 1.0, 1.8, "open", Color(1.0, 0.9, 0.78)]],
}

static func scatter_scans(z: PlanetZone, ctx: Dictionary, biome: String) -> void:
	if not SCANS.has(biome):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = absi(hash(z.id + "scans"))
	var area: float = (z.size * z.size) / maxf(1.0, pow(float(z.def.get("design_size", z.size)), 2.0))
	for e: Array in SCANS[biome]:
		var id: String = e[0]
		if not PropLib.has(id):
			continue
		var want: int = int(float(e[1]) * area)
		var where: String = e[4]
		var big: bool = where == "solid" or PropLib.size(id).y * float(e[3]) > 1.2
		var xs: Array = []
		var tries: int = 0
		while xs.size() < want and tries < want * 30:
			tries += 1
			var p: Vector3 = z.snap(Vector3(rng.randf_range(-z.half, z.half), 0, rng.randf_range(-z.half, z.half)))
			if p.y < z.water_level + 0.25 or _on_gate_paving(z, p):
				continue
			var c: Vector2i = z.cell_of(p)
			if c.x < 0 or c.y < 0 or c.x >= z.n or c.y >= z.n:
				continue
			var i: int = c.y * z.n + c.x
			match where:
				"solid":
					# nobuild marks landmarks (villages, cities): their blocked cells are walls, not rock
					if z.solid[i] == 0 or z.nobuild[i] != 0:
						continue
				"edge":
					if z.solid[i] != 0 or z.nobuild[i] != 0 or not _near_solid(z, c, 3):
						continue
				_:
					if z.solid[i] != 0 or z.nobuild[i] != 0:
						continue
					if ctx.has("roads") and not (ctx["roads"] as Array).is_empty() and ZoneGen._road_dist(ctx, p.x, p.z) < 1.5:
						continue
			var s: float = rng.randf_range(float(e[2]), float(e[3]))
			var tilt: float = 0.12 if where == "solid" else 0.04
			var b: Basis = Basis.from_euler(Vector3(rng.randf_range(-tilt, tilt), rng.randf() * TAU, rng.randf_range(-tilt, tilt))).scaled(Vector3.ONE * s)
			# sink a little so scans never float on slopes
			xs.append(Transform3D(b, p - Vector3(0, 0.08 * s + (0.25 * s if where == "solid" else 0.0), 0)))
		# A solid cell can also be a wall or a house. Cull the decorative
		# scans *after* placement to retain every other seeded transform.
		xs = xs.filter(func(t: Transform3D) -> bool: return not _covers_landmark(z, t.origin))
		if xs.is_empty():
			continue
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = PropLib.get_mesh(id, e[5])
		mm.instance_count = xs.size()
		for k: int in xs.size():
			mm.set_instance_transform(k, xs[k])
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if big else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 260.0 if big else 140.0
		mmi.visibility_range_end_margin = 20.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		z.decor.add_child(mmi)

static func _covers_landmark(z: PlanetZone, p: Vector3) -> bool:
	match z.id:
		"abydos":
			var offset: Vector3 = (p - z.poi["pyramid"]).abs()
			var causeway := p - z.gate_pos
			return ((offset.x < 35 and offset.z < 38)
				or (absf(causeway.x) < 15 and causeway.z < 25 and causeway.z > -46)
				or p.distance_to(z.poi["nagada"]) < 32
				or p.distance_to(z.poi["cartouche"]) < 12)
		"chulak":
			var lane := p - z.gate_pos
			return p.distance_to(z.poi["village"]) < 22 or (absf(lane.x) < 13 and lane.z > -8 and lane.z < 39)
		"heruur":
			var lane := p - z.gate_pos
			return absf(lane.x) < 15 and lane.z > -8 and lane.z < 39
		"tollana":
			return p.distance_to(z.poi["city"]) < 43
		"tollan":
			return p.distance_to(z.poi["city"]) < 20
		"heliopolis":
			return p.distance_to(z.poi["ruins"]) < 22
	return false

static func _on_gate_paving(z: PlanetZone, p: Vector3) -> bool:
	if z.id != "chulak" and z.id != "abydos":
		return false
	var offset: Vector3 = p - z.gate_pos
	var half_width: float = 9.0 if z.id == "chulak" else 13.5
	return absf(offset.x) < half_width and offset.z > -9.0 and offset.z < 38.0

static func _near_solid(z: PlanetZone, c: Vector2i, r: int) -> bool:
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			var x: int = c.x + dx
			var y: int = c.y + dy
			if x >= 0 and y >= 0 and x < z.n and y < z.n and z.solid[y * z.n + x] != 0:
				return true
	return false

# ------------------------------------------------------------------ artifact sites

## Props around a fixed artifact site. Kept outside a 2.5 m ring so the item stays reachable.
static func artifact_site(z: PlanetZone, p: Vector3, kind: String) -> void:
	if GameState.headless:
		return
	var n: Node3D = _node(z, z.ground(p.x, p.z), float(absi(hash(z.id + kind)) % 628) * 0.01)
	var gold: Material = Kit.mat("g_gold", Color(0.95, 0.7, 0.24), 0.26, 1.0)
	var stone: Material = Kit.tmat("site_stone", "sandstone", Color(0.8, 0.72, 0.6), 0.2)
	var dark: Material = Kit.mat("site_dark", Color(0.14, 0.12, 0.1), 0.9)
	match kind:
		"cache":
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0
				Kit.box(n, Vector3(1.1, 0.8, 0.8), Vector3(cos(a) * 3.4, 0.4, sin(a) * 3.4), Kit.mat("site_chest", Color(0.35, 0.28, 0.2), 0.6, 0.3), Vector3(0, rad_to_deg(a), 0))
				Kit.box(n, Vector3(1.15, 0.12, 0.85), Vector3(cos(a) * 3.4, 0.82, sin(a) * 3.4), gold, Vector3(0, rad_to_deg(a), 0))
			Kit.cyl(n, 2.4, 0.12, Vector3(0, 0.05, 0), Kit.tmat("site_floor", "volcanic_rock", Color(0.5, 0.46, 0.42), 0.3), 16)
			Kit.torus(n, 2.3, 2.5, Vector3(0, 0.12, 0), gold, Vector3.ZERO, 32)
		"ruins":
			for i: int in 6:
				var a2: float = TAU * float(i) / 6.0
				var h: float = 1.0 + float((i * 7) % 4) * 0.9
				Kit.cyl(n, 0.45, h, Vector3(cos(a2) * 4.0, h * 0.5, sin(a2) * 4.0), stone, 8)
				if i % 2 == 0:
					Kit.box(n, Vector3(1.4, 0.4, 0.9), Vector3(cos(a2) * 5.0, 0.2, sin(a2) * 5.0 + 0.6), stone, Vector3(0, 30.0 * float(i), 12))
			Kit.box(n, Vector3(2.0, 0.5, 1.2), Vector3(0, 0.25, 0), stone)
		"crash":
			Kit.cyl(n, 4.5, 0.06, Vector3(0, 0.03, 0), Kit.mat("site_scorch", Color(0.06, 0.05, 0.05), 1.0), 18)
			var hull: Material = Kit.mat("glider_hull", Color(0.58, 0.5, 0.36), 0.45, 0.8)
			Kit.box(n, Vector3(5.0, 0.15, 1.4), Vector3(3.4, 0.4, -1.0), hull, Vector3(0, 30, 18))
			Kit.box(n, Vector3(1.8, 0.7, 2.6), Vector3(-3.2, 0.3, 1.4), hull, Vector3(12, -20, -8))
			Kit.sphere(n, 0.6, Vector3(-3.0, 0.6, 2.4), dark, Vector3(1, 0.6, 1))
		"teltak":
			var hull2: Material = Kit.mat("teltak_hull", Color(0.62, 0.54, 0.4), 0.4, 0.85)
			Kit.cyl(n, 0.06, 0.06, Vector3.ZERO, dark, 4)
			Kit.cyl(n, 6.0, 0.06, Vector3(0, 0.03, 0), Kit.mat("site_scorch", Color(0.06, 0.05, 0.05), 1.0), 18)
			Kit.box(n, Vector3(4.0, 2.4, 9.0), Vector3(5.5, 1.0, 0), hull2, Vector3(4, 8, -10))
			Kit.pyramid(n, 4.0, 1.6, 3.0, Vector3(5.6, 1.1, 5.6), hull2, 0.3, 0.2)
			Kit.box(n, Vector3(3.0, 0.3, 5.0), Vector3(-4.6, 0.2, 2.0), hull2, Vector3(0, -30, 10))
			for i: int in 3:
				Kit.box(n, Vector3(0.12, 1.6, 0.12), Vector3(5.0 + float(i) * 0.4, 2.6, -3.0), gold, Vector3(20, 0, 10))
	Kit.no_shadow(n)
