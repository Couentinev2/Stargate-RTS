class_name Kit
extends RefCounted
## Procedural modelling helpers: cached materials and shared primitive meshes.

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}
static var _tex: Dictionary = {}

static func tex(slot: String, map: String) -> Texture2D:
	var path: String = "res://assets/textures/%s/%s.jpg" % [slot, map]
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex[path] = t
	return t

static func icon(name: String) -> Texture2D:
	var path: String = "res://assets/icons/%s.svg" % name
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex[path] = t
	return t

## Plain PBR material (cached by key).
static func mat(key: String, color: Color = Color.WHITE, rough: float = 0.8, metal: float = 0.0, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.5
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	if color.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

## Textured world-triplanar PBR material (cached by key).
static func tmat(key: String, slot: String, tint: Color = Color.WHITE, uv_scale: float = 0.25, metal: float = 0.0, rough_mul: float = 1.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = tint
	var a: Texture2D = tex(slot, "albedo")
	if a != null:
		m.albedo_texture = a
		var n: Texture2D = tex(slot, "normal")
		if n != null:
			m.normal_enabled = true
			m.normal_texture = n
			m.normal_scale = 1.0
		var r: Texture2D = tex(slot, "rough")
		if r != null:
			m.roughness_texture = r
	m.roughness = rough_mul
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m

static func unshaded(key: String, color: Color, energy: float = 1.0, additive: bool = false) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	if additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif color.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

static func _box_mesh() -> Mesh:
	if not _meshes.has("box"):
		_meshes["box"] = BoxMesh.new()
	return _meshes["box"]

static func _sphere_mesh() -> Mesh:
	if not _meshes.has("sphere"):
		var s: SphereMesh = SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 14
		s.rings = 7
		_meshes["sphere"] = s
	return _meshes["sphere"]

## Frustum/prism with radius 0.5 at the bottom, 0.5*top at the top, height 1. Flat shaded if sides < 9.
static func prism_mesh(sides: int, top: float) -> Mesh:
	var key: String = "prism_%d_%.3f" % [sides, top]
	if _meshes.has(key):
		return _meshes[key]
	var mesh: Mesh
	if sides >= 9:
		var c: CylinderMesh = CylinderMesh.new()
		c.bottom_radius = 0.5
		c.top_radius = 0.5 * top
		c.height = 1.0
		c.radial_segments = sides
		c.rings = 1
		mesh = c
	else:
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in sides:
			var a0: float = TAU * (float(i) + 0.5) / float(sides)
			var a1: float = TAU * (float(i) + 1.5) / float(sides)
			var b0: Vector3 = Vector3(cos(a0) * 0.5, -0.5, sin(a0) * 0.5)
			var b1: Vector3 = Vector3(cos(a1) * 0.5, -0.5, sin(a1) * 0.5)
			var t0: Vector3 = Vector3(cos(a0) * 0.5 * top, 0.5, sin(a0) * 0.5 * top)
			var t1: Vector3 = Vector3(cos(a1) * 0.5 * top, 0.5, sin(a1) * 0.5 * top)
			var nrm: Vector3 = (t0 - b0).cross(b1 - b0).normalized()
			st.set_normal(nrm)
			st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(t0)
			if top > 0.001:
				st.set_normal(nrm)
				st.add_vertex(b1); st.add_vertex(t1); st.add_vertex(t0)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(0, 0.5, 0)); st.add_vertex(t0); st.add_vertex(t1)
			st.set_normal(Vector3.DOWN)
			st.add_vertex(Vector3(0, -0.5, 0)); st.add_vertex(b1); st.add_vertex(b0)
		mesh = st.commit()
	_meshes[key] = mesh
	return mesh

static func _mi(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, scl: Vector3, rot_deg: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mn: float = minf(size.x, minf(size.y, size.z))
	if mn < 0.12 or not bevel_enabled:
		return _mi(parent, _box_mesh(), m, pos, size, rot_deg)
	return _mi(parent, bevel_box_mesh(size), m, pos, Vector3.ONE, rot_deg)

## Boxes get chamfered edges so their silhouettes catch the light instead of reading as raw cubes.
static var bevel_enabled: bool = true

## Box of the given size with 45-degree chamfers on every edge (bevel scales with the box, capped at 8 cm).
static func bevel_box_mesh(size: Vector3) -> Mesh:
	var key: String = "bb_%.2f_%.2f_%.2f" % [size.x, size.y, size.z]
	if _meshes.has(key):
		return _meshes[key]
	var b: float = clampf(minf(size.x, minf(size.y, size.z)) * 0.08, 0.012, 0.08)
	var h: Vector3 = size * 0.5
	var i: Vector3 = h - Vector3(b, b, b)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ax: Array = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	# faces
	for a: int in 3:
		var u: int = (a + 1) % 3
		var v: int = (a + 2) % 3
		for sa: float in [-1.0, 1.0]:
			var n: Vector3 = ax[a] * sa
			var q: Array = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p: Vector3 = ax[a] * sa * h[a] + ax[u] * c.x * i[u] + ax[v] * c.y * i[v]
				q.append(p)
			_quad(st, q, n, size)
	# edges
	for a2: int in 3:
		var c2: int = (a2 + 1) % 3
		var d: int = (a2 + 2) % 3
		for sa2: float in [-1.0, 1.0]:
			for sc: float in [-1.0, 1.0]:
				var n2: Vector3 = (ax[a2] * sa2 + ax[c2] * sc).normalized()
				var p1: Vector3 = ax[a2] * sa2 * h[a2] + ax[c2] * sc * i[c2]
				var p2: Vector3 = ax[a2] * sa2 * i[a2] + ax[c2] * sc * h[c2]
				_quad(st, [p1 - ax[d] * i[d], p1 + ax[d] * i[d], p2 + ax[d] * i[d], p2 - ax[d] * i[d]], n2, size)
	# corners
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var n3: Vector3 = Vector3(sx, sy, sz).normalized()
				_tri(st, [Vector3(sx * h.x, sy * i.y, sz * i.z), Vector3(sx * i.x, sy * h.y, sz * i.z), Vector3(sx * i.x, sy * i.y, sz * h.z)], n3, size)
	var mesh: Mesh = st.commit()
	_meshes[key] = mesh
	return mesh

static func _uv(p: Vector3, n: Vector3, size: Vector3) -> Vector2:
	var an: Vector3 = n.abs()
	if an.x >= an.y and an.x >= an.z:
		return Vector2(p.z / size.z + 0.5, 0.5 - p.y / size.y)
	if an.y >= an.z:
		return Vector2(p.x / size.x + 0.5, p.z / size.z + 0.5)
	return Vector2(p.x / size.x + 0.5, 0.5 - p.y / size.y)

## Emit a triangle with Godot's front-face winding for normal n.
static func _tri(st: SurfaceTool, pts: Array, n: Vector3, size: Vector3) -> void:
	var a: Vector3 = pts[0]
	var b: Vector3 = pts[1]
	var c: Vector3 = pts[2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_uv(_uv(p, n, size))
		st.add_vertex(p)

static func _quad(st: SurfaceTool, q: Array, n: Vector3, size: Vector3) -> void:
	_tri(st, [q[0], q[1], q[2]], n, size)
	_tri(st, [q[0], q[2], q[3]], n, size)

static func sphere(parent: Node3D, radius: float, pos: Vector3, m: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return _mi(parent, _sphere_mesh(), m, pos, squash * radius * 2.0, Vector3.ZERO)

## Cylinder / cone / n-sided prism. `top` is the top radius as a fraction of `radius`.
static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, m: Material, sides: int = 12, top: float = 1.0, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _mi(parent, prism_mesh(sides, top), m, pos, Vector3(radius * 2.0, height, radius * 2.0), rot_deg)

## Four-sided pyramid / frustum aligned to the axes, `w` x `d` at the base.
static func pyramid(parent: Node3D, w: float, h: float, d: float, pos: Vector3, m: Material, top: float = 0.0, rot_y: float = 0.0) -> MeshInstance3D:
	# a 4-prism with radius 0.5 has flat sides at 0.5*cos(45deg); scale so the base is exactly w x d
	var k: float = 1.0 / cos(PI / 4.0)
	return _mi(parent, prism_mesh(4, top), m, pos, Vector3(w * k, h, d * k), Vector3(0, rot_y, 0))

static func torus(parent: Node3D, inner: float, outer: float, pos: Vector3, m: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 48) -> MeshInstance3D:
	var t: TorusMesh = TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = segs
	t.ring_segments = 12
	return _mi(parent, t, m, pos, Vector3.ONE, rot_deg)

static func omni(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float, shadows: bool = false) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadows
	l.omni_attenuation = 1.2
	parent.add_child(l)
	return l

static func no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Node in n.get_children():
		no_shadow(c)

static func font(name: String) -> Font:
	var path: String = "res://assets/fonts/%s" % name
	if _tex.has(path):
		return _tex[path]
	var f: Font = null
	if ResourceLoader.exists(path):
		f = load(path)
	_tex[path] = f
	return f
