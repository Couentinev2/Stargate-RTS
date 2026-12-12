class_name Arch
extends RefCounted
## Second-generation building models: a small architecture kit per civilization and detailed models for the
## main buildings. Tau'ri: a US expeditionary base (Quonset huts, HESCO walls, containers, camo nets, masts).
## Goa'uld: Egyptian temple architecture (battered pylons, lotus columns, gold cornices, banners, braziers).
## `build` returns false for types it does not model, so BuildingVisuals keeps its own model for them.
## Front of every building is +z. Levels 2/3 dressing goes in the "L2"/"L3" groups; turrets in "turret".



static var _own: Dictionary = {}
const SIGN_FONT: Font = preload("res://assets/fonts/SairaStencilOne-Regular.ttf")
const SERVICE_MOUNTS: Dictionary = {
	"sgc_command": [Vector3(4.1, 0.26, 2.44), Vector3(-3.78, 5.77, -0.76)],
	"fob": [Vector3(2.85, 4.16, 3.12), Vector3(0.64, 3.0, -2.45)],
	"barracks": [Vector3(0.68, 0.22, 2.10), Vector3(-1.72, 2.85, -2.10)],
	"naq_mine": [Vector3(1.53, 0.17, 1.59), Vector3(1.56, 2.48, -1.32)],
}

# ------------------------------------------------------------------ materials

static func _m_sand_fill() -> Material: return Kit.tmat("a_hesco", "canvas", Color(0.78, 0.7, 0.52), 0.9)
static func _m_frame() -> Material: return Kit.mat("a_frame", Color(0.32, 0.33, 0.3), 0.55, 0.7)
static func _m_corr_tan() -> Material: return Kit.tmat("a_corr_tan", "corrugated", Color(0.82, 0.74, 0.58), 0.45, 0.3, 0.9)
static func _m_white() -> Material: return Kit.tmat("a_white", "corrugated", Color(0.9, 0.91, 0.9), 0.4, 0.3, 0.8)
static func _m_mudbrick() -> Material: return Kit.tmat("a_mud", "sandstone_blocks", Color(0.78, 0.62, 0.46), 0.3)
static func _m_sand_floor() -> Material: return Kit.tmat("a_arena", "sand_flat", Color(1.0, 0.9, 0.72), 0.18)
static func _m_beam() -> Material: return Kit.mat("a_beam", Color(0.33, 0.22, 0.13), 0.9)
static func _m_clay() -> Material: return Kit.mat("a_clay", Color(0.62, 0.36, 0.22), 0.85)
static func _m_glow() -> Material: return Kit.mat("a_doorglow", Color(1.0, 0.55, 0.2), 0.4, 0.0, Color(1.0, 0.5, 0.15), 2.2)
static func _m_armor() -> Material: return Kit.tmat("a_armor", "metal_plates", Color(0.55, 0.64, 0.64), 0.4, 0.25, 0.82)
static func _m_panel() -> Material: return Kit.tmat("a_field_panel", "corrugated", Color(0.8, 0.82, 0.73), 0.55, 0.25, 0.85)
static func _m_service() -> Material: return Kit.mat("a_service_orange", Color(0.85, 0.35, 0.13), 0.67, 0.14)
static func _m_work_light() -> Material: return Kit.mat("a_work_light", Color(0.91, 0.66, 0.35), 0.35, 0.0, Color(1.0, 0.65, 0.3), 1.25)
static func _m_control_glass() -> Material: return Kit.mat("a_control_glass", Color(0.10, 0.28, 0.34), 0.22, 0.28, Color(0.10, 0.42, 0.52), 0.52)

static func _camo() -> Material:
	if not _own.has("camo"):
		var m: StandardMaterial3D = (Kit.tmat("a_camo_src", "canvas", Color(0.33, 0.37, 0.24), 0.7) as StandardMaterial3D).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_own["camo"] = m
	return _own["camo"]

static func _cloth() -> Material:
	if not _own.has("cloth"):
		var m: StandardMaterial3D = (BuildingVisuals._cloth_red() as StandardMaterial3D).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_own["cloth"] = m
	return _own["cloth"]

# ------------------------------------------------------------------ shared pieces

static func _grp(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0, name: String = "") -> Node3D:
	var g: Node3D = Node3D.new()
	if name != "":
		g.name = name
	g.position = pos
	g.rotation_degrees.y = rot_y_deg
	parent.add_child(g)
	return g

static func prop(n: Node3D, id: String, pos: Vector3, rot_deg: float = 0.0, s: float = 1.0) -> void:
	PropLib.instance(n, id, pos, deg_to_rad(rot_deg), s)

## Points along a line, `step` apart, centred.
static func _along(a: Vector3, b: Vector3, step: float) -> Array:
	var out: Array = []
	var l: float = a.distance_to(b)
	var c: int = maxi(1, int(round(l / step)))
	for i: int in c:
		out.append(a.lerp(b, (float(i) + 0.5) / float(c)))
	return out

static func _sign(n: Node3D, pos: Vector3, letters: String, height: float, pitch: float = 0.0) -> void:
	var label: Label3D = Label3D.new()
	label.font = SIGN_FONT
	label.font_size = 64
	label.pixel_size = height / float(label.font_size)
	label.outline_size = 0
	label.modulate = Color(0.83, 0.89, 0.84)
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.text = letters
	label.position = pos
	label.rotation_degrees.x = pitch
	n.add_child(label)

static func _rail(n: Node3D, a: Vector3, b: Vector3, paint: Material) -> void:
	var direction: Vector3 = b - a
	var span: float = Vector2(direction.x, direction.z).length()
	var yaw: float = rad_to_deg(atan2(-direction.z, direction.x))
	Kit.box(n, Vector3(span, 0.10, 0.12), (a + b) * 0.5 + Vector3.UP * 0.85, paint, Vector3(0, yaw, 0))
	for p: Vector3 in [a, b]:
		Kit.box(n, Vector3(0.10, 0.85, 0.10), p + Vector3.UP * 0.425, _m_frame())

## The upgraded electronics mount to the corresponding platform, wall or roof of the detailed model.
static func field_age(n: Node3D, type: String, age: int) -> bool:
	if not SERVICE_MOUNTS.has(type):
		return false
	var mounts: Array = SERVICE_MOUNTS[type]
	var service: Vector3 = mounts[0]
	var roof: Vector3 = mounts[1]
	var casing: Material = _m_armor()
	Kit.box(n, Vector3(1.15, 0.67, 0.23), service + Vector3(0, 0.42, 0.17), casing)
	Kit.box(n, Vector3(1.03, 0.11, 0.31), service + Vector3(0, 0.71, 0.17), _m_service())
	if age >= 3:
		Kit.box(n, Vector3(0.83, 0.12, 0.76), roof + Vector3(0, 0.075, 0), casing)
		Kit.cyl(n, 0.09, 0.49, roof + Vector3(0, 0.37, 0), _m_frame(), 8)
		Kit.cyl(n, 0.46, 0.084, roof + Vector3(0, 0.65, 0.12), _m_panel(), 12, 0.45, Vector3(52, 12, 0))
	if age >= 4:
		Kit.box(n, Vector3(0.76, 0.13, 0.05), service + Vector3(0, 0.48, 0.305), BuildingVisuals._naq())
		Kit.sphere(n, 0.29, roof + Vector3(0, 0.6, -0.33), _m_control_glass())
	return true

## Precast blast panels surround prefab field HQs. Lower dark rails ground the wall on light terrain.
static func _blast_wall(n: Node3D, a: Vector3, b: Vector3) -> void:
	var direction: Vector3 = b - a
	var span: float = direction.length()
	var count: int = maxi(1, roundi(span / 1.6))
	var yaw: float = rad_to_deg(atan2(-direction.z, direction.x))
	var rotation: Vector3 = Vector3(0, yaw, 0)
	Kit.box(n, Vector3(span, 0.20, 0.67), (a + b) * 0.5 + Vector3.UP * 0.10, _m_armor(), rotation)
	for i: int in count:
		var p: Vector3 = a.lerp(b, (float(i) + 0.5) / float(count))
		Kit.box(n, Vector3(span / float(count) - 0.08, 1.18, 0.42), p + Vector3.UP * 0.70, _m_sand_fill(), rotation)
		Kit.box(n, Vector3(span / float(count) - 0.06, 0.10, 0.50), p + Vector3.UP * 1.28, _m_armor(), rotation)

# ---- Tau'ri

## Arched corrugated hut lying along local x, `length` long, radius `r` (half buried: the ground cuts the cylinder).
static func quonset(n: Node3D, c: Vector3, length: float, r: float, rot_y: float, mat: Material) -> Node3D:
	var g: Node3D = _grp(n, c, rot_y)
	Kit.cyl(g, r, length, Vector3.ZERO, mat, 18, 1.0, Vector3(0, 0, 90))
	var ribs: int = int(length / 1.4)
	for i: int in ribs + 1:
		var x: float = -length * 0.5 + float(i) * length / float(ribs)
		Kit.torus(g, r - 0.01, r + 0.07, Vector3(x, 0, 0), _m_frame(), Vector3(0, 0, 90), 24)
	for sx: float in [-1.0, 1.0]:
		# end wall: framed door, a window and a lamp
		Kit.box(g, Vector3(0.12, 2.1, 1.3), Vector3(sx * (length * 0.5 + 0.03), 1.05, 0), BuildingVisuals._dark())
		Kit.box(g, Vector3(0.14, 0.12, 1.5), Vector3(sx * (length * 0.5 + 0.04), 2.15, 0), _m_frame())
		Kit.box(g, Vector3(0.1, 0.5, 0.7), Vector3(sx * (length * 0.5 + 0.03), 1.4, r * 0.62), BuildingVisuals._window())
		Kit.sphere(g, 0.1, Vector3(sx * (length * 0.5 + 0.15), 2.4, 0), BuildingVisuals._window())
	# vent stacks on the roof
	Kit.cyl(g, 0.16, 0.7, Vector3(length * 0.25, r + 0.2, 0), _m_frame(), 8)
	Kit.cyl(g, 0.22, 0.08, Vector3(length * 0.25, r + 0.58, 0), _m_frame(), 8)
	return g

## HESCO barrier line: sand-filled wire baskets.
static func hesco(n: Node3D, a: Vector3, b: Vector3, h: float = 1.3) -> void:
	var dir: Vector3 = (b - a).normalized()
	var rot: float = rad_to_deg(atan2(dir.x, dir.z))
	for p: Vector3 in _along(a, b, 1.05):
		var g: Node3D = _grp(n, p, rot)
		Kit.box(g, Vector3(1.0, h, 1.0), Vector3(0, h * 0.5, 0), _m_sand_fill())
		for cx: float in [-0.5, 0.5]:
			for cz: float in [-0.5, 0.5]:
				Kit.box(g, Vector3(0.05, h, 0.05), Vector3(cx, h * 0.5, cz), _m_frame())
		Kit.box(g, Vector3(1.04, 0.05, 1.04), Vector3(0, h, 0), _m_frame())

static func sandbag_line(n: Node3D, a: Vector3, b: Vector3, rows: int = 2) -> void:
	var dir: Vector3 = (b - a).normalized()
	var rot: float = rad_to_deg(atan2(dir.x, dir.z))
	var pts: Array = _along(a, b, 0.62)
	for r: int in rows:
		for i: int in pts.size():
			var p: Vector3 = pts[i] + dir * (0.31 if r % 2 == 1 else 0.0)
			var g: Node3D = _grp(n, p + Vector3(0, 0.2 + float(r) * 0.3, 0), rot)
			Kit.sphere(g, 0.36, Vector3.ZERO, BuildingVisuals._sandbag(), Vector3(0.75, 0.48, 1.0))

static func container(n: Node3D, c: Vector3, rot_y: float, length: float, mat: Material) -> Node3D:
	var g: Node3D = _grp(n, c, rot_y)
	Kit.box(g, Vector3(2.4, 2.5, length), Vector3(0, 1.3, 0), mat)
	Kit.box(g, Vector3(2.46, 0.12, length + 0.06), Vector3(0, 2.58, 0), _m_frame())
	Kit.box(g, Vector3(2.46, 0.12, length + 0.06), Vector3(0, 0.08, 0), _m_frame())
	for sx: float in [-1.0, 1.0]:
		Kit.box(g, Vector3(0.04, 2.3, 0.04), Vector3(sx * 0.3, 1.3, length * 0.5 + 0.03), _m_frame())
	Kit.box(g, Vector3(0.05, 2.2, 0.06), Vector3(0, 1.3, length * 0.5 + 0.03), BuildingVisuals._dark())
	return g

## Sagging camouflage net on four poles.
static func camo_net(n: Node3D, c: Vector3, sx: float, sz: float, h: float) -> void:
	var g: Node3D = _grp(n, c)
	for px: float in [-0.5, 0.5]:
		for pz: float in [-0.5, 0.5]:
			Kit.cyl(g, 0.05, h, Vector3(px * sx, h * 0.5, pz * sz), _m_frame(), 5)
	var key: String = "net_%.1f_%.1f_%.1f" % [sx, sz, h]
	if not _own.has(key):
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx: int = 10
		var nz: int = 10
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.9
		for iz: int in nz:
			for ix: int in nx:
				var quad: Array = []
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u: float = float(ix + q.x) / float(nx)
					var v: float = float(iz + q.y) / float(nz)
					var sag: float = sin(u * PI) * sin(v * PI) * 0.55 + noise.get_noise_2d(u * 6.0, v * 6.0) * 0.18
					quad.append(Vector3((u - 0.5) * sx * 1.08, h - sag, (v - 0.5) * sz * 1.08))
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					var a: Vector3 = quad[t[0]]
					var b: Vector3 = quad[t[1]]
					var cc: Vector3 = quad[t[2]]
					var nrm: Vector3 = (b - a).cross(cc - a).normalized()
					for p: Vector3 in [a, b, cc]:
						st.set_normal(-nrm if nrm.y < 0 else nrm)
						st.add_vertex(p)
		_own[key] = st.commit()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = _own[key]
	mi.material_override = _camo()
	g.add_child(mi)

static func mast(n: Node3D, p: Vector3, h: float, dish: bool = true) -> void:
	var g: Node3D = _grp(n, p)
	var r: float = 0.35
	for i: int in 3:
		var a: float = TAU * float(i) / 3.0
		Kit.cyl(g, 0.04, h, Vector3(cos(a) * r, h * 0.5, sin(a) * r), _m_frame(), 5)
	var y: float = 1.0
	while y < h:
		Kit.cyl(g, r + 0.02, 0.04, Vector3(0, y, 0), _m_frame(), 3)
		y += 1.4
	if dish:
		Kit.cyl(g, 0.7, 0.14, Vector3(0, h * 0.82, 0.45), Kit.mat("a_dish", Color(0.82, 0.84, 0.86), 0.4, 0.4), 16, 0.3, Vector3(65, 0, 0))
	Kit.cyl(g, 0.02, 1.6, Vector3(0, h + 0.8, 0), _m_frame(), 4)
	Kit.sphere(g, 0.09, Vector3(0, h + 1.6, 0), Kit.mat("b_redlight", Color(1, 0.1, 0.1), 0.3, 0.0, Color(1, 0.1, 0.05), 4.0))

static func floodlight(n: Node3D, p: Vector3, h: float, face_deg: float) -> void:
	var g: Node3D = _grp(n, p, face_deg)
	Kit.cyl(g, 0.07, h, Vector3(0, h * 0.5, 0), _m_frame(), 6)
	Kit.box(g, Vector3(1.0, 0.08, 0.08), Vector3(0, h, 0), _m_frame())
	for sx: float in [-0.35, 0.35]:
		Kit.box(g, Vector3(0.34, 0.26, 0.22), Vector3(sx, h + 0.1, 0.12), BuildingVisuals._dark(), Vector3(-25, 0, 0))
		Kit.box(g, Vector3(0.28, 0.2, 0.03), Vector3(sx, h + 0.06, 0.24), BuildingVisuals._window(), Vector3(-25, 0, 0))

## Ridge tent along local z.
static func gable_tent(n: Node3D, c: Vector3, w: float, length: float, wall: float, rise: float, mat: Material, rot_y: float = 0.0) -> Node3D:
	var g: Node3D = _grp(n, c, rot_y)
	var slant: float = sqrt(pow(w * 0.5, 2.0) + rise * rise)
	var ang: float = rad_to_deg(atan2(rise, w * 0.5))
	for sx: float in [-1.0, 1.0]:
		Kit.box(g, Vector3(0.05, wall, length), Vector3(sx * w * 0.5, wall * 0.5, 0), mat)
		Kit.box(g, Vector3(slant + 0.2, 0.05, length + 0.3), Vector3(sx * w * 0.25, wall + rise * 0.5, 0), mat, Vector3(0, 0, -sx * ang))
	for sz: float in [-1.0, 1.0]:
		Kit.box(g, Vector3(w, wall, 0.05), Vector3(0, wall * 0.5, sz * length * 0.5), mat)
		Kit.pyramid(g, w, rise, 0.05, Vector3(0, wall + rise * 0.5, sz * length * 0.5), mat)
		# guy ropes
		for sx2: float in [-1.0, 1.0]:
			Kit.box(g, Vector3(0.02, 0.02, 1.6), Vector3(sx2 * (w * 0.5 + 0.5), wall * 0.5, sz * (length * 0.5 + 0.4)), BuildingVisuals._dark(), Vector3(35, sx2 * 30.0, 0))
	Kit.box(g, Vector3(w * 0.36, wall * 0.9, 0.06), Vector3(0, wall * 0.45, length * 0.5 + 0.03), BuildingVisuals._dark())
	Kit.cyl(g, 0.05, wall + rise + 0.3, Vector3(0, (wall + rise + 0.3) * 0.5, length * 0.5 + 0.06), _m_frame(), 5)
	return g

static func supplies_pile(n: Node3D, p: Vector3, rot: float) -> void:
	var g: Node3D = _grp(n, p, rot)
	prop(g, "wooden_military_crate", Vector3(0, 0, 0), 0.0)
	prop(g, "wooden_military_crate", Vector3(0, 0.46, 0.05), 6.0)
	prop(g, "old_military_crate", Vector3(1.4, 0, 0.2), -12.0, 0.8)
	prop(g, "metal_jerrycan_green", Vector3(-0.9, 0, 0.5), 30.0)
	prop(g, "metal_jerrycan_green", Vector3(-1.2, 0, 0.3), 60.0)

# ---- Goa'uld

## Battered pylon (Egyptian gate tower) with a gold cornice and a banner on its face.
static func pylon(n: Node3D, c: Vector3, w: float, h: float, d: float, banner: bool = true) -> void:
	var top: float = 0.76
	Kit.pyramid(n, w, h, d, c + Vector3(0, h * 0.5, 0), BuildingVisuals._gstone(), top)
	Kit.box(n, Vector3(w * top + 0.3, 0.42, d * top + 0.3), c + Vector3(0, h + 0.21, 0), BuildingVisuals._gstone())
	Kit.box(n, Vector3(w * top + 0.36, 0.14, d * top + 0.36), c + Vector3(0, h + 0.47, 0), BuildingVisuals._gold())
	Kit.box(n, Vector3(w * (top + 0.02), 0.16, d * (top + 0.02)), c + Vector3(0, h - 0.1, 0), BuildingVisuals._gold())
	if banner:
		var lean: float = rad_to_deg(atan2(d * (1.0 - top) * 0.5, h))
		var fz: float = d * 0.5 - d * (1.0 - top) * 0.5 * 0.45 + 0.06
		Kit.box(n, Vector3(w * 0.34, h * 0.62, 0.04), c + Vector3(0, h * 0.5, fz), _cloth(), Vector3(-lean, 0, 0))
		Kit.box(n, Vector3(w * 0.36, 0.1, 0.06), c + Vector3(0, h * 0.81, fz - 0.1), BuildingVisuals._gold(), Vector3(-lean, 0, 0))
		Kit.cyl(n, w * 0.09, 0.05, c + Vector3(0, h * 0.62, fz + 0.04), BuildingVisuals._gold(), 16, 1.0, Vector3(90 - lean, 0, 0))

## Lotus column: base, tapering shaft with gold bands, flared capital and abacus.
static func column(n: Node3D, p: Vector3, h: float, r: float) -> void:
	Kit.cyl(n, r * 1.3, 0.3, p + Vector3(0, 0.15, 0), BuildingVisuals._gstone(), 12)
	Kit.cyl(n, r, h * 0.76, p + Vector3(0, 0.3 + h * 0.38, 0), BuildingVisuals._gstone(), 12, 0.86)
	for y: float in [0.2, 0.62]:
		Kit.cyl(n, r * 1.02, 0.12, p + Vector3(0, 0.3 + h * y, 0), BuildingVisuals._gold(), 12)
	Kit.cyl(n, r * 0.88, h * 0.16, p + Vector3(0, 0.3 + h * 0.84, 0), BuildingVisuals._gstone(), 12, 1.7)
	Kit.box(n, Vector3(r * 3.0, 0.22, r * 3.0), p + Vector3(0, 0.3 + h * 0.93, 0), BuildingVisuals._gold())

static func obelisk(n: Node3D, p: Vector3, h: float) -> void:
	Kit.box(n, Vector3(1.0, 0.35, 1.0), p + Vector3(0, 0.17, 0), BuildingVisuals._gdark())
	Kit.cyl(n, 0.44, h, p + Vector3(0, 0.35 + h * 0.5, 0), BuildingVisuals._gstone(), 4, 0.6, Vector3(0, 45, 0))
	Kit.pyramid(n, 0.55, 0.55, 0.55, p + Vector3(0, 0.35 + h + 0.27, 0), BuildingVisuals._gold())

static func stairs(n: Node3D, c: Vector3, w: float, run: float, rise: float, steps: int, mat: Material) -> void:
	for i: int in steps:
		var hh: float = rise * float(steps - i) / float(steps)
		var dz: float = run * float(i) / float(steps)
		Kit.box(n, Vector3(w, hh, run / float(steps) + 0.01), c + Vector3(0, hh * 0.5, dz + run / float(steps) * 0.5), mat)

static func banner_pole(n: Node3D, p: Vector3, h: float) -> void:
	Kit.cyl(n, 0.06, h, p + Vector3(0, h * 0.5, 0), BuildingVisuals._gold(), 6)
	Kit.box(n, Vector3(0.9, 0.06, 0.06), p + Vector3(0, h - 0.15, 0), BuildingVisuals._gold())
	Kit.box(n, Vector3(0.8, h * 0.45, 0.03), p + Vector3(0, h - 0.2 - h * 0.225, 0), _cloth())
	Kit.sphere(n, 0.14, p + Vector3(0, h + 0.1, 0), BuildingVisuals._gold())

static func jar(n: Node3D, p: Vector3, s: float = 1.0) -> void:
	Kit.sphere(n, 0.28 * s, p + Vector3(0, 0.3 * s, 0), _m_clay(), Vector3(1, 1.25, 1))
	Kit.cyl(n, 0.12 * s, 0.2 * s, p + Vector3(0, 0.66 * s, 0), _m_clay(), 8, 1.3)

# ------------------------------------------------------------------ models

static func build(n: Node3D, type: String, w: float, d: float) -> bool:
	match type:
		"fob": _fob(n, w, d)
		"barracks": _barracks(n, w, d)
		"quarters": _quarters(n, w, d)
		"supply_depot": _depot(n, w, d)
		"armory": _armory(n, w, d)
		"research_lab": _lab(n, w, d)
		"mg_nest": _mg(n, w, d)
		"palace": _palace(n, w, d)
		"garrison": _garrison(n, w, d)
		"training_grounds": _arena(n, w, d)
		"slave_quarters": _huts(n, w, d)
		"storehouse": _store(n, w, d)
		"glider_pad": _pad(n, w, d)
		"staff_cannon": _staff_tower(n, w, d)
		"jaffa_camp": _rebel_camp(n, w, d)
		"naq_mine": _naq_mine(n, w, d)
		"goauld_mine": _goauld_mine(n, w, d)
		"plasma_turret": _plasma_turret(n, w, d)
		"sky_cannon": _sky_cannon(n, w, d)
		"infirmary": _infirmary(n, w, d)
		"sgc_command": _sgc_command(n, w, d)
		"requisitions": _requisitions(n, w, d)
		"fabrication": _fabrication(n, w, d)
		"naq_generator": _naq_generator(n, w, d)
		"research_complex": _research_complex(n, w, d)
		_: return false
	_dress(n, type, w, d)
	return true

## Extra CC0 sci-fi props (crates, ammo cases, barrels, lockers) around the Tau'ri buildings.
static func _dress(n: Node3D, type: String, w: float, d: float) -> void:
	var fx: float = w * 0.5
	var fz: float = d * 0.5
	match type:
		"armory":
			sfe(n, "Prop_Ammo", Vector3(-fx + 1.0, 0.12, fz - 0.6), 15.0, 0.8)
			sfe(n, "Prop_Ammo_Closed", Vector3(-fx + 1.0, 0.45, fz - 0.6), 25.0, 0.8)
			sfe(n, "Prop_Ammo_Closed", Vector3(fx - 1.2, 0.12, fz - 0.7), -30.0, 0.8)
			sfe(n, "Prop_Locker", Vector3(fx - 0.5, 0.12, 0.6), -90.0, 0.75)
		"supply_depot":
			sfe(n, "Prop_Crate_Tarp_Large", Vector3(-fx + 1.4, 0.1, fz - 0.9), 90.0, 0.5)
			sfe(n, "Prop_Barrel1", Vector3(fx - 0.6, 0.1, fz - 0.5), 0.0, 0.7)
			sfe(n, "Prop_Barrel1", Vector3(fx - 1.2, 0.1, fz - 0.45), 40.0, 0.7)
		"fob":
			sfe(n, "Prop_Crate_Tarp", Vector3(-fx + 1.1, 0.12, -fz + 1.0), 20.0, 0.5)
			sfe(n, "Prop_Ammo_Closed", Vector3(fx - 1.0, 0.12, -fz + 0.9), 70.0, 0.8)
			sfe(n, "Prop_Barrel2_Closed", Vector3(fx - 0.8, 0.12, fz - 0.8), 0.0, 0.8)
		"barracks":
			sfe(n, "Prop_Locker", Vector3(fx - 0.5, 0.1, fz - 0.6), 180.0, 0.7)
			sfe(n, "Prop_Ammo_Closed", Vector3(-fx + 0.8, 0.1, fz - 0.6), 10.0, 0.75)
		"quarters":
			sfe(n, "Prop_Crate", Vector3(fx - 0.7, 0.1, fz - 0.6), 25.0, 0.38)
		"research_lab":
			sfe(n, "Prop_Locker", Vector3(-fx + 0.5, 0.1, fz - 0.5), 180.0, 0.7)
			sfe(n, "Prop_Crate", Vector3(fx - 0.6, 0.1, fz - 0.5), -15.0, 0.38)

# ---- Tau'ri

static func _fob(n: Node3D, w: float, d: float) -> void:
	var hw: float = w * 0.5 - 0.52
	var hd: float = d * 0.5 - 0.52
	var hull: Material = _m_armor()
	var deck: Material = BuildingVisuals._plate()
	Kit.box(n, Vector3(w - 0.18, 0.21, d - 0.18), Vector3(0, 0.02, 0), BuildingVisuals._slab())
	_blast_wall(n, Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd))
	for sx: float in [-1.0, 1.0]:
		_blast_wall(n, Vector3(sx * hw, 0, -hd + 0.4), Vector3(sx * hw, 0, hd - 0.42))
		_blast_wall(n, Vector3(sx * 1.7, 0, hd), Vector3(sx * (hw - 0.34), 0, hd))
		Kit.box(n, Vector3(0.34, 0.28, 0.17), Vector3(sx * 1.77, 1.1, hd + 0.22), _m_work_light())
	# Raised operations module with a separate entry and ventilation corridor.
	Kit.box(n, Vector3(5.9, 0.3, 4.2), Vector3(-0.95, 0.29, -1.32), hull)
	Kit.box(n, Vector3(5.48, 2.4, 3.82), Vector3(-0.95, 1.57, -1.32), _m_panel())
	Kit.box(n, Vector3(5.9, 0.22, 4.18), Vector3(-0.95, 2.86, -1.32), hull)
	Kit.box(n, Vector3(3.47, 0.13, 3.7), Vector3(-1.48, 3.03, -1.36), deck)
	Kit.box(n, Vector3(0.17, 0.08, 3.52), Vector3(0.27, 3.08, -1.36), _m_service())
	_window_band(n, Vector3(-2.2, 1.89, 0.6), 2.25, 0.64, 3, _m_control_glass())
	_blast_door(n, Vector3(-0.12, 0.42, 0.60), 1.12, 1.85)
	stairs(n, Vector3(-0.12, 0, 0.86), 1.44, 0.9, 0.45, 3, deck)
	Kit.box(n, Vector3(0.85, 0.08, 1.0), Vector3(-2.7, 3.15, -2.55), _m_frame())
	_hvac(n, Vector3(-2.7, 3.19, -2.55))
	_sign(n, Vector3(-1.51, 3.105, -0.89), "FOB", 0.85, -90.0)
	_rail(n, Vector3(-3.74, 0.4, 0.74), Vector3(-1.48, 0.4, 0.74), _m_service())
	# Enclosed observation tower, recognisable even at strategy-camera height.
	var t: Node3D = _grp(n, Vector3(2.86, 0, 2.18))
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.72, 0.72]:
			Kit.box(t, Vector3(0.17, 4.08, 0.17), Vector3(x, 2.02, z), hull)
	Kit.box(t, Vector3(1.78, 0.14, 0.13), Vector3(0, 1.68, 0.72), hull, Vector3(0, 0, 46))
	Kit.box(t, Vector3(0.13, 0.14, 1.78), Vector3(0.72, 1.68, 0), hull, Vector3(46, 0, 0))
	Kit.box(t, Vector3(2.05, 0.22, 2.05), Vector3(0, 4.03, 0), deck)
	Kit.box(t, Vector3(1.88, 1.7, 1.82), Vector3(0, 4.98, 0), hull)
	_window_band(t, Vector3(0, 5.18, 0.93), 1.54, 0.58, 3, _m_control_glass())
	_window_band(_grp(t, Vector3.ZERO, 90), Vector3(0, 5.18, 0.95), 1.53, 0.58, 3, _m_control_glass())
	Kit.box(t, Vector3(2.14, 0.16, 2.14), Vector3(0, 5.95, 0), hull)
	Kit.box(t, Vector3(0.84, 0.1, 0.13), Vector3(0, 4.42, 0.94), _m_service())
	BuildingVisuals._antenna(n, Vector3(-3.06, 3.03, -2.95), 3.5)
	floodlight(n, Vector3(-3.9, 0, 3.1), 3.4, 0.0)
	Kit.omni(n, Vector3(0, 2.1, 1.9), Color(1.0, 0.77, 0.55), 1.6, 7.0)

static func _barracks(n: Node3D, w: float, d: float) -> void:
	Kit.box(n, Vector3(w - 0.3, 0.18, d - 0.3), Vector3(0, 0.04, 0), BuildingVisuals._slab())
	var center: Vector3 = Vector3(-0.63, 0.15, -0.74)
	var bay_len: float = d - 2.25
	# Two joined prefabricated bays share a continuous ribbed roof.
	for sx: float in [-1.15, 1.15]:
		var bay: Vector3 = center + Vector3(sx, 0, 0)
		Kit.box(n, Vector3(2.29, 2.35, bay_len), bay + Vector3(0, 1.25, 0), _m_panel())
		Kit.box(n, Vector3(2.52, 0.17, bay_len + 0.2), bay + Vector3(0, 2.5, 0), _m_armor())
		Kit.box(n, Vector3(2.4, 0.21, bay_len), bay + Vector3(0, 0.08, 0), _m_frame())
		Kit.box(n, Vector3(0.18, 0.1, bay_len - 0.35), bay + Vector3(0.91, 2.62, 0), _m_service())
		for rz: float in [-2.17, 0.0, 2.17]:
			Kit.box(n, Vector3(2.44, 0.1, 0.08), bay + Vector3(0, 2.62, rz), _m_frame())
	var facade_z: float = center.z + bay_len * 0.5
	_blast_door(n, Vector3(-1.76, 0.19, facade_z), 1.24, 1.82)
	_window_band(n, Vector3(0.56, 1.5, facade_z + 0.02), 1.58, 0.51, 2, _m_control_glass())
	Kit.box(n, Vector3(4.92, 0.12, 0.96), Vector3(-0.62, 2.26, facade_z + 0.43), _m_armor())
	Kit.box(n, Vector3(1.0, 0.09, 0.16), Vector3(-1.78, 2.16, facade_z + 0.69), _m_work_light())
	_sign(n, Vector3(-0.58, 2.825, -0.76), "CASERNE", 0.58, -90.0)
	Kit.box(n, Vector3(0.46, 0.42, 1.98), Vector3(2.72, 0.25, 0.54), BuildingVisuals._dark())
	Kit.box(n, Vector3(0.49, 0.08, 2.0), Vector3(2.72, 0.49, 0.54), _m_armor())
	Kit.box(n, Vector3(1.22, 0.04, 1.12), Vector3(-1.76, 0.16, facade_z + 0.64), BuildingVisuals._plate())
	_hazard_strip(n, Vector3(-0.6, 0.16, d * 0.5 - 0.42), 3.0, true, 0.035)
	BuildingVisuals._flag(n, Vector3(w * 0.5 - 0.85, 0, d * 0.5 - 0.9), 4.4, BuildingVisuals._blue())
	_hvac(n, Vector3(0.45, 2.75, -2.36))
	var l2: Node3D = BuildingVisuals._lv(n, 2)
	floodlight(l2, Vector3(w * 0.5 - 0.5, 0, -2.95), 3.4, -20.0)
	var l3: Node3D = BuildingVisuals._lv(n, 3)
	BuildingVisuals._antenna(l3, Vector3(-2.3, 2.78, -2.85), 2.1)
	supplies_pile(l3, Vector3(-w * 0.5 + 1.1, 0, d * 0.5 - 1.1), 90.0)

static func _quarters(n: Node3D, w: float, d: float) -> void:
	Kit.box(n, Vector3(w - 0.3, 0.1, d - 0.3), Vector3(0, 0.03, 0), BuildingVisuals._slab())
	gable_tent(n, Vector3(-1.4, 0, -0.1), 2.4, d - 1.4, 1.3, 1.0, BuildingVisuals._olive_dk())
	gable_tent(n, Vector3(1.45, 0, 0.3), 2.2, d - 2.0, 1.2, 0.9, Kit.tmat("a_tent2", "canvas", Color(0.46, 0.44, 0.32), 0.5))
	# generator with fuel cans
	Kit.box(n, Vector3(0.9, 0.7, 0.6), Vector3(1.9, 0.4, -d * 0.5 + 0.7), BuildingVisuals._olive())
	Kit.cyl(n, 0.05, 0.6, Vector3(2.2, 1.0, -d * 0.5 + 0.7), BuildingVisuals._dark(), 6)
	prop(n, "metal_jerrycan_green", Vector3(1.1, 0, -d * 0.5 + 0.5), 20.0)
	prop(n, "stone_fire_pit", Vector3(0.0, 0, d * 0.5 - 0.6), 0.0, 0.7)

static func _depot(n: Node3D, w: float, d: float) -> void:
	Kit.box(n, Vector3(w - 0.3, 0.12, d - 0.3), Vector3(0, 0.04, 0), BuildingVisuals._plate())
	var h: float = 3.4
	for sx: float in [-w * 0.5 + 0.4, w * 0.5 - 0.4]:
		for sz: float in [-d * 0.5 + 0.4, d * 0.5 - 0.4]:
			Kit.box(n, Vector3(0.16, h + (0.4 if sz < 0 else 0.0), 0.16), Vector3(sx, (h + (0.4 if sz < 0 else 0.0)) * 0.5, sz), _m_frame())
	Kit.box(n, Vector3(w + 0.3, 0.08, d + 0.4), Vector3(0, h + 0.2, 0), BuildingVisuals._olive(), Vector3(-7, 0, 0))
	Kit.box(n, Vector3(w - 0.6, 2.2, 0.08), Vector3(0, 1.2, -d * 0.5 + 0.42), BuildingVisuals._olive())
	supplies_pile(n, Vector3(-1.0, 0.1, -1.0), 0.0)
	prop(n, "wooden_military_crate", Vector3(1.3, 0.1, 0.3), 90.0)
	prop(n, "wooden_military_crate", Vector3(1.3, 0.56, 0.3), 84.0)
	prop(n, "wooden_barrels_01", Vector3(0.4, 0.1, 1.4), 0.0, 0.42)
	prop(n, "barrel_03", Vector3(-2.0, 0.1, 1.6), 0.0, 0.9)
	var l2: Node3D = BuildingVisuals._lv(n, 2)
	prop(l2, "old_military_crate", Vector3(-1.6, 0.1, 1.1), 20.0, 0.8)
	var l3: Node3D = BuildingVisuals._lv(n, 3)
	container(l3, Vector3(w * 0.5 + 0.6, 0, 0), 0.0, 4.0, BuildingVisuals._olive())

static func _armory(n: Node3D, w: float, d: float) -> void:
	Kit.box(n, Vector3(w - 0.3, 0.14, d - 0.3), Vector3(0, 0.05, 0), BuildingVisuals._slab())
	var bw: float = w - 1.6
	var bd: float = d - 2.4
	Kit.pyramid(n, bw, 3.4, bd, Vector3(0, 1.7, -0.6), BuildingVisuals._conc(), 0.86)
	Kit.box(n, Vector3(bw * 0.9, 0.35, bd * 0.9), Vector3(0, 3.55, -0.6), BuildingVisuals._conc())
	# blast door with hazard stripes
	var fz: float = -0.6 + bd * 0.5 - 0.15
	Kit.box(n, Vector3(2.6, 2.4, 0.2), Vector3(0, 1.2, fz), BuildingVisuals._steel())
	for i: int in 6:
		Kit.box(n, Vector3(0.4, 0.14, 0.22), Vector3(-1.05 + float(i) * 0.42, 2.45, fz), BuildingVisuals._yellow() if i % 2 == 0 else BuildingVisuals._dark(), Vector3(0, 0, 40))
	Kit.box(n, Vector3(0.06, 2.3, 0.24), Vector3(0, 1.2, fz), BuildingVisuals._dark())
	Kit.sphere(n, 0.12, Vector3(1.6, 2.7, fz + 0.1), Kit.mat("a_amber", Color(1.0, 0.6, 0.1), 0.3, 0.0, Color(1.0, 0.55, 0.1), 3.0))
	# vents and pipes
	for sx: float in [-1.0, 1.0]:
		Kit.cyl(n, 0.25, 1.2, Vector3(sx * bw * 0.3, 4.2, -1.4), _m_frame(), 10)
		Kit.cyl(n, 0.34, 0.12, Vector3(sx * bw * 0.3, 4.85, -1.4), _m_frame(), 10)
	sandbag_line(n, Vector3(-w * 0.5 + 0.5, 0, d * 0.5 - 0.5), Vector3(-1.6, 0, d * 0.5 - 0.5))
	sandbag_line(n, Vector3(1.6, 0, d * 0.5 - 0.5), Vector3(w * 0.5 - 0.5, 0, d * 0.5 - 0.5))
	prop(n, "old_military_crate", Vector3(-2.6, 0.1, d * 0.5 - 1.4), 10.0, 0.75)
	prop(n, "wooden_military_crate", Vector3(2.5, 0.1, d * 0.5 - 1.5), -20.0)
	var l2: Node3D = BuildingVisuals._lv(n, 2)
	camo_net(l2, Vector3(0, 0, d * 0.5 - 1.2), 4.0, 1.6, 2.8)
	var l3: Node3D = BuildingVisuals._lv(n, 3)
	mast(l3, Vector3(-bw * 0.35, 3.7, -1.6), 2.6, false)

static func _lab(n: Node3D, w: float, d: float) -> void:
	Kit.box(n, Vector3(w - 0.3, 0.12, d - 0.3), Vector3(0, 0.04, 0), BuildingVisuals._slab())
	container(n, Vector3(-1.4, 0.12, -0.4), 0.0, 6.0, _m_white())
	container(n, Vector3(1.3, 0.12, -0.4), 0.0, 6.0, _m_white())
	container(n, Vector3(-0.1, 2.75, -1.0), 90.0, 5.0, _m_white())
	# windows and a blue stripe
	for sx: float in [-1.4, 1.3]:
		for i: int in 3:
			Kit.box(n, Vector3(0.05, 0.6, 1.0), Vector3(sx + (1.23 if sx > 0 else -1.23), 1.5, -2.4 + float(i) * 1.8), BuildingVisuals._screen())
	Kit.box(n, Vector3(5.1, 0.2, 6.06), Vector3(-0.05, 2.1, -0.4), BuildingVisuals._blue())
	# stairs up to the top module
	for i2: int in 6:
		Kit.box(n, Vector3(0.9, 0.08, 0.3), Vector3(w * 0.5 - 0.9, 0.3 + float(i2) * 0.45, 1.2 - float(i2) * 0.35), BuildingVisuals._plate())
	Kit.cyl(n, 0.9, 0.16, Vector3(1.6, 5.6, -1.0), Kit.mat("a_dish", Color(0.82, 0.84, 0.86), 0.4, 0.4), 18, 0.3, Vector3(60, -30, 0))
	Kit.cyl(n, 0.08, 0.6, Vector3(1.6, 5.3, -1.0), _m_frame(), 6)
	# AC units
	for sx2: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(0.8, 0.6, 0.6), Vector3(sx2 * 2.2, 0.45, d * 0.5 - 0.6), Kit.mat("a_ac", Color(0.75, 0.76, 0.74), 0.6, 0.2))
		Kit.cyl(n, 0.22, 0.04, Vector3(sx2 * 2.2, 0.5, d * 0.5 - 0.29), BuildingVisuals._dark(), 12, 1.0, Vector3(90, 0, 0))
	Kit.omni(n, Vector3(0, 2.5, d * 0.5), Color(0.5, 0.75, 1.0), 1.2, 7.0)

static func _mg(n: Node3D, _w: float, _d: float) -> void:
	for i: int in 12:
		var a: float = TAU * float(i) / 12.0
		if i == 9:
			continue
		for r: int in 2:
			var g: Node3D = _grp(n, Vector3(cos(a) * 1.5, 0.2 + float(r) * 0.3, sin(a) * 1.5), -rad_to_deg(a))
			Kit.sphere(g, 0.36, Vector3.ZERO, BuildingVisuals._sandbag(), Vector3(0.75, 0.48, 1.0))
	var t: Node3D = _grp(n, Vector3(0, 0, 0), 0.0, "turret")
	for i2: int in 3:
		var a2: float = TAU * float(i2) / 3.0
		Kit.box(t, Vector3(0.04, 0.9, 0.04), Vector3(cos(a2) * 0.25, 0.45, sin(a2) * 0.25), BuildingVisuals._dark(), Vector3(sin(a2) * 15.0, 0, -cos(a2) * 15.0))
	Kit.box(t, Vector3(0.18, 0.2, 0.9), Vector3(0, 0.95, 0.2), BuildingVisuals._dark())
	Kit.cyl(t, 0.04, 0.9, Vector3(0, 0.98, 0.9), BuildingVisuals._dark(), 6, 1.0, Vector3(90, 0, 0))
	Kit.box(t, Vector3(0.3, 0.2, 0.14), Vector3(0.18, 0.92, 0.1), BuildingVisuals._olive())
	Kit.box(t, Vector3(0.7, 0.5, 0.04), Vector3(0, 1.15, 0.5), BuildingVisuals._steel())
	camo_net(n, Vector3(0, 0, 0), 3.4, 3.4, 2.1)

# ---- Goa'uld

static func _palace(n: Node3D, w: float, d: float) -> void:
	var st: Material = BuildingVisuals._gstone()
	# platform with front stairs
	Kit.box(n, Vector3(w, 1.2, d - 2.0), Vector3(0, 0.6, -1.0), st)
	Kit.box(n, Vector3(w + 0.1, 0.16, d - 1.9), Vector3(0, 1.22, -1.0), BuildingVisuals._gold())
	stairs(n, Vector3(0, 0, d * 0.5 - 2.0), 6.0, 2.0, 1.2, 5, st)
	Kit.box(n, Vector3(w - 1.0, 0.06, d - 3.0), Vector3(0, 1.26, -1.0), BuildingVisuals._tiles())
	# stepped temple
	var y: float = 1.2
	var tiers: Array = [[w - 3.0, 5.0, d - 6.0], [w - 6.0, 4.0, d - 9.0], [w - 8.6, 3.6, d - 11.6]]
	for t: Array in tiers:
		Kit.pyramid(n, t[0], t[1], t[2], Vector3(0, y + float(t[1]) * 0.5, -2.2), st, 0.86)
		Kit.box(n, Vector3(float(t[0]) * 0.88, 0.3, float(t[2]) * 0.88), Vector3(0, y + float(t[1]) + 0.15, -2.2), BuildingVisuals._gold())
		y += float(t[1]) + 0.3
	Kit.pyramid(n, 3.2, 2.6, 3.2, Vector3(0, y + 1.3, -2.2), BuildingVisuals._gold())
	Kit.omni(n, Vector3(0, y + 3.0, -2.2), Color(1.0, 0.6, 0.2), 2.0, 14.0)
	# pylon gateway in front of the temple
	pylon(n, Vector3(-3.3, 1.2, 1.6), 3.4, 9.0, 2.6)
	pylon(n, Vector3(3.3, 1.2, 1.6), 3.4, 9.0, 2.6)
	Kit.box(n, Vector3(3.6, 1.2, 2.2), Vector3(0, 1.2 + 6.4, 1.6), st)
	Kit.box(n, Vector3(3.7, 0.2, 2.3), Vector3(0, 1.2 + 7.1, 1.6), BuildingVisuals._gold())
	Kit.cyl(n, 0.6, 0.1, Vector3(0, 1.2 + 6.4, 2.72), BuildingVisuals._gold(), 20, 1.0, Vector3(90, 0, 0))
	Kit.box(n, Vector3(2.4, 5.2, 0.2), Vector3(0, 1.2 + 2.6, 1.2), _m_glow())
	# columned approach
	for sx: float in [-1.0, 1.0]:
		for i: int in 4:
			column(n, Vector3(sx * (w * 0.5 - 1.2), 1.2, -d * 0.5 + 2.6 + float(i) * 3.0), 5.5, 0.42)
		obelisk(n, Vector3(sx * (w * 0.5 - 0.8), 0, d * 0.5 - 0.9), 5.0)
		BuildingVisuals._brazier(n, Vector3(sx * 3.6, 0, d * 0.5 - 1.2))
		banner_pole(n, Vector3(sx * 6.0, 1.2, 3.6), 4.5)

static func _garrison(n: Node3D, w: float, d: float) -> void:
	var st: Material = BuildingVisuals._gstone()
	Kit.box(n, Vector3(w - 0.2, 0.1, d - 0.2), Vector3(0, 0.03, 0), BuildingVisuals._tiles())
	var hw: float = w * 0.5 - 0.4
	var hd: float = d * 0.5 - 0.4
	# enclosure walls, battered, with a gold coping
	for seg: Array in [[Vector3(0, 0, -hd), Vector3(w - 0.8, 2.6, 0.8)], [Vector3(-hw, 0, 0), Vector3(0.8, 2.6, d - 0.8)], [Vector3(hw, 0, 0), Vector3(0.8, 2.6, d - 0.8)],
			[Vector3(-hw + 1.4, 0, hd), Vector3(2.6, 2.6, 0.8)], [Vector3(hw - 1.4, 0, hd), Vector3(2.6, 2.6, 0.8)]]:
		var s: Vector3 = seg[1]
		Kit.pyramid(n, s.x, s.y, s.z, seg[0] + Vector3(0, s.y * 0.5, 0), st, 0.85)
		Kit.box(n, Vector3(s.x * 0.85 + 0.1, 0.16, s.z * 0.85 + 0.1), seg[0] + Vector3(0, s.y + 0.08, 0), BuildingVisuals._gold())
	pylon(n, Vector3(-1.9, 0, hd), 1.6, 5.0, 1.4)
	pylon(n, Vector3(1.9, 0, hd), 1.6, 5.0, 1.4)
	Kit.box(n, Vector3(2.4, 0.6, 1.2), Vector3(0, 4.0, hd), st)
	Kit.box(n, Vector3(2.5, 0.12, 1.3), Vector3(0, 4.36, hd), BuildingVisuals._gold())
	# hall with a columned porch
	Kit.box(n, Vector3(5.6, 3.4, 3.6), Vector3(0, 1.7, -1.6), st)
	Kit.box(n, Vector3(6.0, 0.4, 4.0), Vector3(0, 3.6, -1.6), st)
	Kit.box(n, Vector3(6.1, 0.14, 4.1), Vector3(0, 3.86, -1.6), BuildingVisuals._gold())
	Kit.box(n, Vector3(1.4, 2.2, 0.1), Vector3(0, 1.1, 0.22), _m_glow())
	for i: int in 4:
		column(n, Vector3(-2.4 + float(i) * 1.6, 0, 1.0), 3.3, 0.24)
	Kit.box(n, Vector3(5.8, 0.3, 1.6), Vector3(0, 3.55, 0.6), st)
	# staff weapon rack and braziers
	Kit.box(n, Vector3(2.0, 0.1, 0.1), Vector3(-hw + 1.4, 1.3, 1.6), BuildingVisuals._gold())
	for i2: int in 5:
		Kit.cyl(n, 0.035, 2.0, Vector3(-hw + 0.7 + float(i2) * 0.35, 1.0, 1.65), BuildingVisuals._gold(), 5, 1.0, Vector3(10, 0, 0))
	BuildingVisuals._brazier(n, Vector3(-1.2, 0, hd + 1.2))
	BuildingVisuals._brazier(n, Vector3(1.2, 0, hd + 1.2))
	var l2: Node3D = BuildingVisuals._lv(n, 2)
	banner_pole(l2, Vector3(hw - 1.2, 0, 1.4), 4.0)
	var l3: Node3D = BuildingVisuals._lv(n, 3)
	obelisk(l3, Vector3(hw - 1.2, 0, -hd + 1.4), 4.0)

static func _arena(n: Node3D, w: float, d: float) -> void:
	var st: Material = BuildingVisuals._gstone()
	Kit.cyl(n, w * 0.5 - 0.3, 0.3, Vector3(0, 0.15, 0), st, 20)
	Kit.cyl(n, w * 0.5 - 0.9, 0.08, Vector3(0, 0.32, 0), _m_sand_floor(), 20)
	Kit.torus(n, w * 0.5 - 0.95, w * 0.5 - 0.75, Vector3(0, 0.36, 0), BuildingVisuals._gold(), Vector3.ZERO, 40)
	for i: int in 4:
		var a: float = TAU * (float(i) + 0.5) / 4.0
		column(n, Vector3(cos(a) * (w * 0.5 - 0.6), 0.3, sin(a) * (d * 0.5 - 0.6)), 4.2, 0.3)
	# sparring posts and practice staffs
	for p: Vector3 in [Vector3(-1.6, 0, -0.6), Vector3(1.4, 0, 0.8), Vector3(0.2, 0, -2.0)]:
		Kit.cyl(n, 0.16, 1.8, p + Vector3(0, 1.2, 0), _m_beam(), 8)
		Kit.box(n, Vector3(0.9, 0.08, 0.08), p + Vector3(0, 1.7, 0), _m_beam())
	# master's dais with a throne
	Kit.box(n, Vector3(2.6, 0.6, 1.6), Vector3(0, 0.6, -d * 0.5 + 1.4), st)
	Kit.box(n, Vector3(0.9, 1.4, 0.2), Vector3(0, 1.6, -d * 0.5 + 0.8), BuildingVisuals._gold())
	Kit.box(n, Vector3(0.9, 0.4, 0.7), Vector3(0, 1.1, -d * 0.5 + 1.1), BuildingVisuals._gold())
	banner_pole(n, Vector3(-1.6, 0.9, -d * 0.5 + 1.0), 3.4)
	banner_pole(n, Vector3(1.6, 0.9, -d * 0.5 + 1.0), 3.4)
	BuildingVisuals._brazier(n, Vector3(-w * 0.5 + 1.3, 0.3, d * 0.5 - 1.3))
	BuildingVisuals._brazier(n, Vector3(w * 0.5 - 1.3, 0.3, d * 0.5 - 1.3))

static func _huts(n: Node3D, w: float, d: float) -> void:
	var mud: Material = _m_mudbrick()
	for h: Array in [[Vector3(-1.1, 0, -1.0), Vector3(2.6, 2.3, 2.4)], [Vector3(1.4, 0, 0.6), Vector3(2.2, 2.0, 2.4)]]:
		var p: Vector3 = h[0]
		var s: Vector3 = h[1]
		Kit.pyramid(n, s.x, s.y, s.z, p + Vector3(0, s.y * 0.5, 0), mud, 0.92)
		Kit.box(n, Vector3(s.x * 0.95, 0.14, s.z * 0.95), p + Vector3(0, s.y + 0.05, 0), _m_beam())
		for i: int in 4:
			Kit.cyl(n, 0.06, s.x + 0.5, p + Vector3(0, s.y - 0.12, -s.z * 0.35 + float(i) * s.z * 0.23), _m_beam(), 5, 1.0, Vector3(0, 0, 90))
		Kit.box(n, Vector3(0.7, 1.3, 0.08), p + Vector3(0, 0.65, s.z * 0.5 - 0.05), BuildingVisuals._dark())
	# cloth awning on poles
	for sx: float in [-0.4, 1.6]:
		Kit.cyl(n, 0.05, 1.9, Vector3(sx - 1.0, 0.95, 1.5), _m_beam(), 5)
	Kit.box(n, Vector3(2.4, 0.04, 1.4), Vector3(-0.6, 1.8, 0.9), BuildingVisuals._tan(), Vector3(-14, 0, 0))
	jar(n, Vector3(-2.2, 0, 1.6))
	jar(n, Vector3(-1.8, 0, 2.0), 0.8)
	jar(n, Vector3(2.4, 0, -1.4), 0.9)
	prop(n, "stone_fire_pit", Vector3(0.4, 0, 2.2), 0.0, 0.6)

## Rebel Jaffa Camp: a field camp, not a temple. Canvas, a staff-weapon rack, Tau'ri crates and banners
## in the rebels' own colours (no gold, no Apophis red).
static func _rebel_camp(n: Node3D, w: float, d: float) -> void:
	var rebel: Material = Kit.tmat("a_rebel_cloth", "canvas", Color(0.2, 0.36, 0.42), 1.0)
	Kit.cyl(n, minf(w, d) * 0.48, 0.08, Vector3(0, 0.04, 0), _m_sand_floor(), 20)
	gable_tent(n, Vector3(-1.3, 0, -1.4), 3.4, 4.2, 1.3, 1.4, BuildingVisuals._tan(), 90.0)
	gable_tent(n, Vector3(2.2, 0, -2.0), 2.4, 2.8, 1.0, 1.1, rebel, 0.0)
	# low dry-stone ring with a gap facing front
	var st: Material = BuildingVisuals._gstone()
	for i: int in 14:
		var a: float = TAU * float(i) / 18.0 + TAU * 2.0 / 18.0
		Kit.box(n, Vector3(1.3, 0.55, 0.5), Vector3(cos(a) * (w * 0.46), 0.27, -sin(a) * (d * 0.46)) * Vector3(1, 1, 1), st, Vector3(0, rad_to_deg(a) + 90.0, 0))
	# staff-weapon rack
	var rack: Node3D = _grp(n, Vector3(2.4, 0, 1.0), -20.0)
	Kit.box(rack, Vector3(2.0, 0.1, 0.1), Vector3(0, 1.1, 0), _m_beam())
	for sx: float in [-0.95, 0.95]:
		Kit.cyl(rack, 0.06, 1.3, Vector3(sx, 0.65, 0), _m_beam(), 5)
	for i2: int in 5:
		var x: float = -0.7 + float(i2) * 0.35
		Kit.cyl(rack, 0.035, 2.0, Vector3(x, 1.0, 0.08), BuildingVisuals._dark(), 6, 1.0, Vector3(-12, 0, 0))
		Kit.sphere(rack, 0.08, Vector3(x, 1.98, -0.12), BuildingVisuals._gold())
	# camp life
	prop(n, "stone_fire_pit", Vector3(-0.2, 0, 1.6), 0.0, 0.7)
	prop(n, "old_military_crate", Vector3(-2.6, 0, 1.4), 25.0, 0.9)
	prop(n, "wooden_military_crate", Vector3(-2.9, 0, 2.3), -10.0, 0.8)
	jar(n, Vector3(0.9, 0, -0.2), 0.8)
	jar(n, Vector3(1.3, 0, 0.2), 0.7)
	for p: Vector3 in [Vector3(-3.3, 0, 3.0), Vector3(3.3, 0, 3.0)]:
		Kit.cyl(n, 0.07, 4.2, p + Vector3(0, 2.1, 0), _m_beam(), 6)
		Kit.box(n, Vector3(0.9, 0.06, 0.06), p + Vector3(0, 4.0, 0), _m_beam())
		Kit.box(n, Vector3(0.8, 1.9, 0.03), p + Vector3(0, 2.95, 0), rebel)

static func _store(n: Node3D, w: float, d: float) -> void:
	var st: Material = BuildingVisuals._gstone()
	Kit.box(n, Vector3(w - 0.2, 0.2, d - 0.2), Vector3(0, 0.1, 0), st)
	Kit.pyramid(n, w - 1.2, 3.0, d - 2.2, Vector3(0, 1.7, -0.5), st, 0.88)
	Kit.box(n, Vector3((w - 1.2) * 0.9, 0.35, (d - 2.2) * 0.9), Vector3(0, 3.37, -0.5), st)
	Kit.box(n, Vector3((w - 1.2) * 0.92, 0.12, (d - 2.2) * 0.92), Vector3(0, 3.6, -0.5), BuildingVisuals._gold())
	Kit.box(n, Vector3(1.2, 1.9, 0.1), Vector3(0, 1.15, -0.5 + (d - 2.2) * 0.47), BuildingVisuals._gold())
	for sx: float in [-1.0, 1.0]:
		column(n, Vector3(sx * 1.3, 0.2, d * 0.5 - 0.9), 2.9, 0.2)
	Kit.box(n, Vector3(3.4, 0.24, 1.0), Vector3(0, 3.2, d * 0.5 - 0.9), st)
	# goods: baskets, jars, a glowing naquadah coffer
	for p: Vector3 in [Vector3(-2.2, 0.2, 1.8), Vector3(-1.8, 0.2, 2.3), Vector3(2.2, 0.2, 2.0)]:
		Kit.cyl(n, 0.3, 0.45, p + Vector3(0, 0.22, 0), BuildingVisuals._tan(), 10, 1.15)
	jar(n, Vector3(2.4, 0.2, 1.3), 0.8)
	Kit.box(n, Vector3(0.7, 0.4, 0.45), Vector3(-1.6, 0.4, -d * 0.5 + 0.5), BuildingVisuals._gold())
	Kit.box(n, Vector3(0.6, 0.05, 0.35), Vector3(-1.6, 0.62, -d * 0.5 + 0.5), BuildingVisuals._naq())

static func _pad(n: Node3D, w: float, d: float) -> void:
	var st: Material = BuildingVisuals._gstone()
	Kit.box(n, Vector3(w - 0.4, 1.0, d - 0.4), Vector3(0, 0.5, 0), st)
	Kit.box(n, Vector3(w - 0.3, 0.12, d - 0.3), Vector3(0, 1.02, 0), BuildingVisuals._gold())
	Kit.box(n, Vector3(w - 1.0, 0.04, d - 1.0), Vector3(0, 1.09, 0), BuildingVisuals._tiles())
	Kit.torus(n, 2.6, 2.85, Vector3(0, 1.12, 0), BuildingVisuals._gold(), Vector3.ZERO, 40)
	for i: int in 8:
		var a: float = TAU * float(i) / 8.0
		Kit.box(n, Vector3(0.22, 0.05, 0.7), Vector3(cos(a) * 3.4, 1.13, sin(a) * 3.4), Kit.mat("a_padlight", Color(1.0, 0.6, 0.2), 0.3, 0.0, Color(1.0, 0.55, 0.15), 2.5), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	stairs(n, Vector3(0, 0, d * 0.5 - 0.3), 3.0, 1.6, 1.0, 4, st)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pylon(n, Vector3(sx * (w * 0.5 - 0.9), 1.0, sz * (d * 0.5 - 0.9)), 1.0, 2.6, 1.0, false)
			Kit.cyl(n, 0.26, 0.3, Vector3(sx * (w * 0.5 - 0.9), 3.95, sz * (d * 0.5 - 0.9)), BuildingVisuals._gold(), 8, 1.4)
			Kit.cyl(n, 0.2, 0.5, Vector3(sx * (w * 0.5 - 0.9), 4.3, sz * (d * 0.5 - 0.9)), BuildingVisuals._fire(), 6, 0.1)
	var l2: Node3D = BuildingVisuals._lv(n, 2)
	banner_pole(l2, Vector3(-w * 0.5 + 1.0, 1.0, 0), 3.2)
	var l3: Node3D = BuildingVisuals._lv(n, 3)
	banner_pole(l3, Vector3(w * 0.5 - 1.0, 1.0, 0), 3.2)

static func _staff_tower(n: Node3D, w: float, d: float) -> void:
	var st: Material = BuildingVisuals._gstone()
	Kit.pyramid(n, w - 0.3, 3.2, d - 0.3, Vector3(0, 1.6, 0), st, 0.7)
	Kit.box(n, Vector3((w - 0.3) * 0.74, 0.3, (d - 0.3) * 0.74), Vector3(0, 3.35, 0), st)
	Kit.box(n, Vector3((w - 0.3) * 0.76, 0.1, (d - 0.3) * 0.76), Vector3(0, 3.55, 0), BuildingVisuals._gold())
	var t: Node3D = _grp(n, Vector3(0, 3.6, 0), 0.0, "turret")
	Kit.cyl(t, 0.75, 0.6, Vector3(0, 0.3, 0), BuildingVisuals._gold(), 10, 0.8)
	Kit.sphere(t, 0.45, Vector3(0, 0.75, -0.1), BuildingVisuals._gold(), Vector3(1, 0.7, 1.2))
	for sx: float in [-0.22, 0.22]:
		Kit.cyl(t, 0.07, 2.0, Vector3(sx, 0.75, 1.0), BuildingVisuals._gold(), 8, 0.8, Vector3(90, 0, 0))
		Kit.sphere(t, 0.11, Vector3(sx, 0.75, 2.0), BuildingVisuals._plasma())
	Kit.box(t, Vector3(0.5, 0.06, 0.4), Vector3(0, 0.62, -0.75), BuildingVisuals._dark())


# ---- graphics pass 2: the remaining frequently seen buildings

## Tau'ri naquadah mine: an extraction tower, sheltered processing cells and a conveyor to the ore skips.
static func _naq_mine(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	Kit.box(n, Vector3(w - 0.3, 0.2, d - 0.3), Vector3(0, 0.05, 0), BV._slab())
	var hx: float = w * 0.5 - 0.5
	var hz: float = d * 0.5 - 0.5
	_blast_wall(n, Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz))
	var tower: Node3D = _grp(n, Vector3(-0.99, 0.12, -0.54))
	for sx: float in [-0.85, 0.85]:
		for sz: float in [-0.74, 0.74]:
			Kit.box(tower, Vector3(0.22, 5.71, 0.24), Vector3(sx, 2.86, sz), _m_armor())
			Kit.box(tower, Vector3(0.42, 0.23, 0.44), Vector3(sx, 0.13, sz), _m_service())
	# Selected copper bracing, overhead winch motor and its guarded sheave.
	for sy: float in [1.94, 3.91]:
		Kit.box(tower, Vector3(2.83, 0.14, 0.11), Vector3(0, sy, 0.74), _m_service(), Vector3(0, 0, 43.0 if sy < 3 else -43.0))
		Kit.box(tower, Vector3(0.12, 0.16, 2.41), Vector3(-0.85, sy, 0), _m_armor(), Vector3(43, 0, 0))
	Kit.box(tower, Vector3(2.06, 0.24, 1.81), Vector3(0, 5.67, 0), BV._plate())
	Kit.box(tower, Vector3(1.37, 0.87, 1.33), Vector3(0, 6.2, -0.19), _m_armor())
	Kit.box(tower, Vector3(1.5, 0.16, 1.42), Vector3(0, 6.72, -0.19), _m_service())
	Kit.torus(tower, 0.39, 0.54, Vector3(0, 6.22, 0.61), _m_service(), Vector3(90, 0, 0), 16)
	Kit.cyl(tower, 0.19, 0.26, Vector3(0, 6.22, 0.61), _m_frame(), 8, 1.0, Vector3(90, 0, 0))
	for sx: float in [-0.29, 0.29]:
		Kit.cyl(tower, 0.032, 4.98, Vector3(sx, 3.25, 0.63), BV._dark(), 4)
	Kit.box(tower, Vector3(1.71, 0.32, 1.47), Vector3(0, 0.17, 0), _m_frame())
	Kit.box(tower, Vector3(1.29, 0.08, 0.99), Vector3(0, 0.35, 0), BV._naq())
	Kit.box(tower, Vector3(0.97, 0.36, 0.81), Vector3(0, 1.4, 0.5), _m_armor())
	Kit.box(tower, Vector3(0.97, 0.09, 0.84), Vector3(0, 1.63, 0.5), _m_service())
	# The sealed processing shed reads as an industrial machine at map scale.
	Kit.box(n, Vector3(1.9, 2.13, 3.52), Vector3(1.54, 1.2, -0.22), _m_panel())
	Kit.box(n, Vector3(2.03, 0.17, 3.58), Vector3(1.54, 2.37, -0.22), _m_armor())
	_window_band(n, Vector3(1.54, 1.72, 1.57), 1.37, 0.48, 2, _m_control_glass())
	Kit.box(n, Vector3(1.46, 0.1, 0.1), Vector3(1.54, 1.07, 1.6), _m_service())
	_rail(n, Vector3(2.54, 0.13, 0.18), Vector3(2.54, 0.13, 1.47), _m_service())
	_sign(n, Vector3(1.55, 2.485, -0.07), "NAQ", 0.66, -90.0)
	for sx: float in [-0.4, 0.4]:
		Kit.box(n, Vector3(0.09, 0.24, 2.19), Vector3(-0.99 + sx, 0.86, 1.34), _m_service(), Vector3(-17, 0, 0))
	Kit.box(n, Vector3(0.77, 0.13, 2.15), Vector3(-0.99, 0.73, 1.34), BV._dark(), Vector3(-17, 0, 0))
	for i: int in 3:
		Kit.box(n, Vector3(0.72, 0.32, 0.65), Vector3(-2.17 + float(i) * 0.75, 0.3, 2.28), _m_armor())
		var crystal: Vector3 = Vector3(-2.17 + float(i) * 0.75, 0.57, 2.29)
		Kit.pyramid(n, 0.29, 0.37, 0.29, crystal, BV._naq(), 0.08)
	Kit.omni(n, Vector3(-1.0, 1.12, 1.05), Color(0.26, 0.94, 0.72), 1.25, 5.0)

## Goa'uld mine: a sunken sandstone pit behind a small pylon gate, a gold derrick over it, baskets of ore.
static func _goauld_mine(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	var st: Material = BV._gstone()
	Kit.box(n, Vector3(w - 0.2, 0.3, d - 0.2), Vector3(0, 0.1, 0), _m_sand_floor())
	# pit rim
	for i: int in 10:
		var a: float = TAU * float(i) / 10.0
		Kit.box(n, Vector3(1.0, 0.5, 0.45), Vector3(cos(a) * 1.25, 0.35, sin(a) * 1.25 - 0.3), st, Vector3(0, -rad_to_deg(a) + 90.0, 0))
	Kit.cyl(n, 1.05, 0.12, Vector3(0, 0.3, -0.3), BV._dark(), 16)
	Kit.sphere(n, 0.5, Vector3(0, 0.3, -0.3), BV._naq(), Vector3(1.2, 0.35, 1.2))
	# gold derrick
	for k: int in 3:
		var a2: float = TAU * float(k) / 3.0 + 0.5
		var dv: Vector3 = Vector3(cos(a2), 0, sin(a2)) * 1.3
		Kit.cyl(n, 0.1, 4.6, dv + Vector3(0, 2.2, -0.3), BV._gold(), 6, 0.6, Vector3(dv.z * 15.0, 0, -dv.x * 15.0))
	Kit.sphere(n, 0.32, Vector3(0, 4.4, -0.3), BV._gold())
	Kit.cyl(n, 0.02, 3.8, Vector3(0, 2.4, -0.3), BV._dark(), 4)
	# a small pylon gateway at the front
	for sx: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(0.7, 2.6, 0.7), Vector3(sx * (w * 0.5 - 0.7), 1.3, d * 0.5 - 0.6), st)
		Kit.box(n, Vector3(0.9, 0.2, 0.9), Vector3(sx * (w * 0.5 - 0.7), 2.7, d * 0.5 - 0.6), BV._gold())
	Kit.box(n, Vector3(w - 0.6, 0.35, 0.5), Vector3(0, 2.9, d * 0.5 - 0.6), st)
	for i2: int in 3:
		var bp: Vector3 = Vector3(-1.4 + float(i2) * 0.6, 0, d * 0.5 - 1.5)
		Kit.cyl(n, 0.28, 0.45, bp + Vector3(0, 0.25, 0), BV._wood(), 8, 0.8)
		Kit.sphere(n, 0.18, bp + Vector3(0, 0.55, 0), BV._naq())
	jar(n, Vector3(1.3, 0, d * 0.5 - 1.4), 0.8)
	BV._brazier(n, Vector3(-w * 0.4, 0.3, -d * 0.4))
	Kit.omni(n, Vector3(0, 1.0, 0.2), Color(0.3, 1.0, 0.75), 1.0, 5.0)

## Plasma turret: a reverse-engineered staff-cannon head on a Tau'ri pedestal inside a HESCO ring.
static func _plasma_turret(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	Kit.cyl(n, 1.8, 0.25, Vector3(0, 0.1, 0), BV._slab(), 14)
	for i: int in 8:
		var a: float = TAU * float(i) / 8.0
		if i == 2:
			continue
		var g: Node3D = _grp(n, Vector3(cos(a) * 1.55, 0, sin(a) * 1.55), -rad_to_deg(a) + 90.0)
		Kit.box(g, Vector3(1.1, 0.9, 0.7), Vector3(0, 0.45, 0), _m_sand_fill())
		Kit.box(g, Vector3(1.14, 0.04, 0.74), Vector3(0, 0.9, 0), _m_frame())
	Kit.cyl(n, 0.55, 1.7, Vector3(0, 1.0, 0), BV._steel(), 10)
	Kit.box(n, Vector3(0.6, 0.5, 0.4), Vector3(0.6, 0.4, -0.5), BV._olive())
	var t: Node3D = _grp(n, Vector3(0, 2.0, 0), 0.0, "turret")
	Kit.box(t, Vector3(1.3, 0.7, 1.5), Vector3(0, 0.3, 0), BV._olive_dk())
	Kit.box(t, Vector3(1.35, 0.1, 1.0), Vector3(0, 0.7, -0.2), BV._yellow())
	Kit.cyl(t, 0.14, 2.2, Vector3(0, 0.35, 1.3), BV._gold(), 8, 0.7, Vector3(90, 0, 0))
	for k: int in 3:
		Kit.torus(t, 0.15, 0.24, Vector3(0, 0.35, 0.8 + float(k) * 0.5), BV._steel(), Vector3(90, 0, 0), 14)
	Kit.sphere(t, 0.18, Vector3(0, 0.35, 2.42), BV._plasma(), Vector3(1, 1, 1.5))
	Kit.box(t, Vector3(0.45, 0.45, 0.6), Vector3(0.72, 0.2, -0.4), BV._dark())
	Kit.cyl(t, 0.03, 0.9, Vector3(-0.5, 1.0, -0.5), BV._dark(), 4)

## Sky cannon: a battered stone platform with stairs, gold rails, the plasma mortar on a gimbal.
static func _sky_cannon(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	var st: Material = BV._gstone()
	Kit.pyramid(n, w, 1.6, d, Vector3(0, 0.8, 0), st, 0.7)
	stairs(n, Vector3(0, 0, d * 0.5 + 0.2), 1.4, 1.2, 1.6, 5, st)
	for c: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		obelisk(n, Vector3(c.x * (w * 0.5 - 0.6), 1.6, c.z * (d * 0.5 - 0.6)), 1.8)
	Kit.cyl(n, 0.85, 2.0, Vector3(0, 2.6, 0), BV._gdark(), 10)
	Kit.torus(n, 0.85, 1.0, Vector3(0, 3.55, 0), BV._gold(), Vector3.ZERO, 24)
	var t: Node3D = _grp(n, Vector3(0, 3.6, 0), 0.0, "turret")
	Kit.sphere(t, 0.85, Vector3(0, 0.3, 0), BV._gold(), Vector3(1, 0.8, 1))
	Kit.cyl(t, 0.26, 3.6, Vector3(0, 1.6, 0.8), BV._gold(), 8, 0.55, Vector3(-55, 0, 0))
	for k: int in 3:
		Kit.torus(t, 0.24, 0.36, Vector3(0, 0.9 + float(k) * 0.6, 0.35 + float(k) * 0.42), BV._gdark(), Vector3(-55, 0, 0), 14)
	Kit.sphere(t, 0.3, Vector3(0, 3.0, 1.8), BV._plasma())
	BV._brazier(n, Vector3(w * 0.4, 1.6, d * 0.2))

## Infirmary: white quonset with red-cross panels, a triage tent, stretchers and a generator.
static func _infirmary(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	Kit.box(n, Vector3(w - 0.3, 0.2, d - 0.3), Vector3(0, 0.05, 0), BV._slab())
	quonset(n, Vector3(-0.6, 0, -0.5), d - 1.6, 1.6, 90.0, _m_white())
	var red: Material = Kit.mat("a_redcross", Color(0.75, 0.08, 0.08), 0.7)
	Kit.box(n, Vector3(1.0, 0.25, 0.05), Vector3(-0.6, 2.2, d * 0.5 - 0.75), red)
	Kit.box(n, Vector3(0.25, 1.0, 0.05), Vector3(-0.6, 2.2, d * 0.5 - 0.75), red)
	gable_tent(n, Vector3(w * 0.5 - 1.1, 0, 0.6), 1.8, 2.6, 1.0, 0.8, _m_white(), 0.0)
	for i: int in 2:
		var sp: Vector3 = Vector3(w * 0.5 - 1.6 + float(i) * 0.9, 0.35, d * 0.5 - 0.6)
		Kit.box(n, Vector3(0.55, 0.06, 1.6), sp, BV._olive_dk())
		for sz: float in [-0.7, 0.7]:
			Kit.box(n, Vector3(0.5, 0.35, 0.05), sp + Vector3(0, -0.17, sz), BV._dark())
	Kit.box(n, Vector3(0.9, 0.8, 0.6), Vector3(-w * 0.5 + 0.8, 0.4, d * 0.5 - 0.6), BV._olive())
	Kit.omni(n, Vector3(0, 2.2, d * 0.5), Color(1.0, 0.95, 0.85), 1.2, 7.0)


# ---- graphics pass 3: CC0 Quaternius sci-fi props and the remaining Tau'ri buildings

static var _sfe_scenes: Dictionary = {}

## Instance a CC0 Quaternius Sci-Fi Essentials prop (assets/models/sfe), metres, rotated about y.
static func sfe(n: Node3D, id: String, pos: Vector3, rot_deg: float = 0.0, s: float = 1.0) -> Node3D:
	if not _sfe_scenes.has(id):
		_sfe_scenes[id] = load("res://assets/models/sfe/%s.gltf" % id)
	var ps: PackedScene = _sfe_scenes[id]
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_deg
	inst.scale = Vector3.ONE * s
	n.add_child(inst)
	return inst

static func _hazard_strip(n: Node3D, c: Vector3, length: float, along_x: bool, h: float = 0.06) -> void:
	var yel: Material = BuildingVisuals._yellow()
	var blk: Material = BuildingVisuals._dark()
	var k: int = maxi(2, int(length / 0.5))
	for i: int in k:
		var o: float = -length * 0.5 + (float(i) + 0.5) * length / float(k)
		var sz: Vector3 = Vector3(length / float(k), h, 0.18) if along_x else Vector3(0.18, h, length / float(k))
		Kit.box(n, sz, c + (Vector3(o, 0, 0) if along_x else Vector3(0, 0, o)), yel if i % 2 == 0 else blk)

## Window band: dark frame, lit glass panes split by mullions.
static func _window_band(n: Node3D, c: Vector3, width: float, h: float, panes: int, glass: Material) -> void:
	Kit.box(n, Vector3(width + 0.2, h + 0.2, 0.12), c, BuildingVisuals._dark())
	Kit.box(n, Vector3(width, h, 0.06), c + Vector3(0, 0, 0.05), glass)
	for i: int in panes + 1:
		var x: float = -width * 0.5 + float(i) * width / float(panes)
		Kit.box(n, Vector3(0.07, h, 0.1), c + Vector3(x, 0, 0.07), BuildingVisuals._steel())
	Kit.box(n, Vector3(width + 0.3, 0.1, 0.3), c + Vector3(0, -h * 0.5 - 0.1, 0.12), BuildingVisuals._conc())

static func _blast_door(n: Node3D, c: Vector3, w: float, h: float) -> void:
	Kit.box(n, Vector3(w + 0.5, h + 0.35, 0.2), c + Vector3(0, h * 0.5, 0), BuildingVisuals._dark())
	Kit.box(n, Vector3(w * 0.5 - 0.03, h, 0.14), c + Vector3(-w * 0.25, h * 0.5, 0.1), BuildingVisuals._steel())
	Kit.box(n, Vector3(w * 0.5 - 0.03, h, 0.14), c + Vector3(w * 0.25, h * 0.5, 0.1), BuildingVisuals._steel())
	for y: float in [h * 0.3, h * 0.7]:
		Kit.box(n, Vector3(w, 0.08, 0.04), c + Vector3(0, y, 0.18), BuildingVisuals._dark())
	_hazard_strip(n, c + Vector3(0, h + 0.1, 0.12), w + 0.4, true, 0.16)

## HVAC unit with a fan grille.
static func _hvac(n: Node3D, p: Vector3) -> void:
	Kit.box(n, Vector3(1.2, 0.6, 0.9), p + Vector3(0, 0.3, 0), BuildingVisuals._steel())
	Kit.cyl(n, 0.32, 0.04, p + Vector3(0, 0.62, 0), BuildingVisuals._dark(), 16)
	Kit.box(n, Vector3(0.62, 0.02, 0.05), p + Vector3(0, 0.65, 0), BuildingVisuals._steel())

## SGC Command: a concrete operations bunker with a glazed observation gallery and roof services.
static func _sgc_command(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	var conc: Material = BV._conc()
	Kit.box(n, Vector3(w, 0.35, d), Vector3(0, 0.08, 0), BV._slab())
	var fz: float = d * 0.5 - 0.9
	# lower storey
	Kit.box(n, Vector3(w - 0.6, 3.0, d - 1.4), Vector3(0, 1.75, -0.45), conc)
	# pilasters
	for i: int in 5:
		var x: float = -w * 0.5 + 0.5 + float(i) * (w - 1.0) / 4.0
		Kit.box(n, Vector3(0.42, 3.05, 0.31), Vector3(x, 1.78, fz + 0.08), _m_armor())
		Kit.box(n, Vector3(0.19, 2.35, 0.05), Vector3(x, 1.76, fz + 0.25), conc)
	_blast_door(n, Vector3(-w * 0.5 + 1.9, 0.25, fz + 0.1), 1.6, 2.2)
	Kit.box(n, Vector3(2.23, 0.12, 0.24), Vector3(-w * 0.5 + 1.9, 2.85, fz + 0.25), _m_work_light())
	# SGC emblem: blue disc, gold ring, a stylised gate
	var em: Node3D = _grp(n, Vector3(w * 0.12, 2.0, fz + 0.12))
	Kit.cyl(em, 0.55, 0.06, Vector3.ZERO, Kit.mat("a_sgc_blue", Color(0.1, 0.18, 0.4), 0.5), 24, 1.0, Vector3(90, 0, 0))
	Kit.torus(em, 0.48, 0.56, Vector3(0, 0, 0.04), BV._gold(), Vector3(90, 0, 0), 32)
	Kit.torus(em, 0.22, 0.3, Vector3(0, 0, 0.05), Kit.mat("a_sgc_silver", Color(0.8, 0.82, 0.86), 0.3, 0.8), Vector3(90, 0, 0), 24)
	# small windows on the lower storey
	for i: int in 2:
		_window_band(n, Vector3(w * 0.5 - 1.6 - float(i) * 1.7, 1.7, fz + 0.06), 1.1, 0.6, 2, _m_control_glass())
	# upper storey: control room with the long angled window
	var uz: float = fz - 0.4
	Kit.box(n, Vector3(w - 0.33, 0.29, d - 0.58), Vector3(0, 3.4, -0.17), _m_armor())
	Kit.box(n, Vector3(w - 1.7, 0.05, 0.11), Vector3(0, 3.28, fz + 0.66), _m_work_light())
	Kit.box(n, Vector3(w - 0.8, 2.0, d - 2.0), Vector3(0, 4.5, -0.75), conc)
	var cr: Node3D = _grp(n, Vector3(0, 4.45, uz + 0.05))
	cr.rotation_degrees.x = -12.0
	_window_band(cr, Vector3.ZERO, w - 1.55, 1.37, 7, _m_control_glass())
	for i: int in 7:
		var status: Material = _m_work_light() if i in [0, 3, 6] else BV._screen()
		Kit.box(cr, Vector3(0.42, 0.058, 0.045), Vector3(-4.35 + float(i) * 1.45, -0.43, 0.105), status)
	Kit.box(n, Vector3(w - 0.25, 0.26, d - 1.36), Vector3(0, 5.6, -0.55), _m_armor())
	Kit.box(n, Vector3(w - 0.87, 0.05, 0.1), Vector3(0, 5.53, fz - 0.26), _m_service())
	for sx: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(0.53, 0.2, 4.61), Vector3(sx * 4.79, 5.82, -0.42), _m_frame())
		_rail(n, Vector3(sx * 5.32, 5.72, -3.0), Vector3(sx * 5.32, 5.72, 1.83), _m_service())
	Kit.box(n, Vector3(3.74, 0.09, 1.98), Vector3(0, 5.77, 0), _m_frame())
	_sign(n, Vector3(0.0, 5.834, 0.06), "SGC", 1.29, -90.0)
	# roof plant
	_hvac(n, Vector3(-w * 0.25, 5.72, -d * 0.25))
	_hvac(n, Vector3(-w * 0.25 + 1.4, 5.72, -d * 0.25))
	sfe(n, "Prop_SatelliteDish", Vector3(w * 0.3, 5.72, -d * 0.2), 200.0, 0.55)
	Kit.cyl(n, 0.03, 2.2, Vector3(w * 0.42, 6.8, -d * 0.35), BV._dark(), 4)
	Kit.sphere(n, 0.07, Vector3(w * 0.42, 7.9, -d * 0.35), Kit.mat("b_redlight", Color(1, 0.1, 0.1), 0.3, 0.0, Color(1, 0.1, 0.05), 4.0))
	# cable trays and a stair to the upper level
	Kit.box(n, Vector3(0.3, 0.1, d - 1.6), Vector3(w * 0.5 - 0.35, 3.2, -0.6), BV._steel())
	stairs(n, Vector3(w * 0.5 - 0.55, 0.2, fz + 0.5), 0.9, 1.6, 3.2, 8, BV._steel())
	_hazard_strip(n, Vector3(0, 0.27, d * 0.5 - 0.2), w - 0.4, true)
	sfe(n, "Prop_Crate", Vector3(-w * 0.5 + 0.6, 0.25, d * 0.5 - 0.5), 10.0, 0.45)
	sfe(n, "Prop_Ammo_Closed", Vector3(-w * 0.5 + 1.3, 0.25, d * 0.5 - 0.4), -20.0, 0.8)
	Kit.omni(n, Vector3(0, 4.4, fz + 1.4), Color(0.36, 0.78, 1.0), 2.35, 9.0)

## Requisitions: a loading dock with a roll-up door, stacked crates under tarps, a forklift.
static func _requisitions(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	Kit.box(n, Vector3(w - 0.2, 0.3, d - 0.2), Vector3(0, 0.08, 0), BV._slab())
	Kit.box(n, Vector3(w - 0.6, 2.8, d * 0.55), Vector3(0, 1.6, -d * 0.2), _m_corr_tan())
	Kit.box(n, Vector3(w - 0.4, 0.2, d * 0.55 + 0.4), Vector3(0, 3.1, -d * 0.2 + 0.1), BV._steel(), Vector3(-4, 0, 0))
	# roll-up door with ribs
	var fz: float = -d * 0.2 + d * 0.275
	Kit.box(n, Vector3(1.6, 2.0, 0.06), Vector3(-0.3, 1.25, fz + 0.02), BV._steel())
	for k: int in 7:
		Kit.box(n, Vector3(1.6, 0.03, 0.04), Vector3(-0.3, 0.35 + float(k) * 0.28, fz + 0.06), BV._dark())
	_hazard_strip(n, Vector3(-0.3, 2.35, fz + 0.06), 1.8, true, 0.12)
	Kit.box(n, Vector3(0.5, 0.35, 0.06), Vector3(w * 0.5 - 0.9, 2.3, fz + 0.04), Kit.mat("a_sign_req", Color(0.85, 0.85, 0.8), 0.6))
	# dock apron with crates
	sfe(n, "Prop_Crate_Tarp", Vector3(-w * 0.5 + 0.8, 0.23, d * 0.5 - 0.8), 15.0, 0.55)
	sfe(n, "Prop_Crate", Vector3(0.4, 0.23, d * 0.5 - 0.7), -8.0, 0.45)
	sfe(n, "Prop_Crate", Vector3(0.4, 0.9, d * 0.5 - 0.7), 12.0, 0.4)
	sfe(n, "Prop_Barrel1", Vector3(w * 0.5 - 0.5, 0.23, d * 0.5 - 0.5), 0.0, 0.7)
	sfe(n, "Prop_Ammo", Vector3(w * 0.5 - 0.6, 0.23, 0.2), 80.0, 0.8)
	# forklift
	var fk: Node3D = _grp(n, Vector3(1.2, 0.23, 0.6), -30.0)
	Kit.box(fk, Vector3(0.7, 0.5, 1.0), Vector3(0, 0.4, 0), BV._yellow())
	Kit.box(fk, Vector3(0.6, 0.05, 0.6), Vector3(0, 1.1, -0.15), BV._dark())
	for sx: float in [-0.3, 0.3]:
		Kit.box(fk, Vector3(0.05, 1.4, 0.05), Vector3(sx, 0.9, 0.5), BV._dark())
		Kit.box(fk, Vector3(0.08, 0.04, 0.7), Vector3(sx * 0.6, 0.12, 0.85), BV._steel())
		for sz: float in [-0.3, 0.3]:
			Kit.cyl(fk, 0.14, 0.1, Vector3(sx * 1.1, 0.14, sz), BV._dark(), 10, 1.0, Vector3(0, 0, 90))

## Fabrication: machine shop with a saw-tooth roof of skylights, a gantry crane and stock.
static func _fabrication(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	Kit.box(n, Vector3(w - 0.2, 0.3, d - 0.2), Vector3(0, 0.08, 0), BV._slab())
	Kit.box(n, Vector3(w - 0.5, 2.6, d - 1.0), Vector3(0, 1.5, -0.3), BV._olive())
	# saw-tooth roof
	for k: int in 3:
		var z: float = -d * 0.5 + 0.9 + float(k) * (d - 1.4) / 3.0
		Kit.box(n, Vector3(w - 0.4, 0.08, (d - 1.0) / 3.0 + 0.1), Vector3(0, 3.0, z + 0.15), BV._steel(), Vector3(18, 0, 0))
		Kit.box(n, Vector3(w - 0.5, 0.45, 0.05), Vector3(0, 3.05, z - 0.2), BV._screen())
	# big door and a gantry crane in front
	var fz: float = -0.3 + (d - 1.0) * 0.5
	Kit.box(n, Vector3(1.8, 2.0, 0.06), Vector3(0.4, 1.2, fz + 0.02), BV._dark())
	Kit.box(n, Vector3(1.7, 1.9, 0.04), Vector3(0.4, 1.2, fz + 0.05), Kit.mat("a_shop_glow", Color(1.0, 0.7, 0.35), 0.5, 0.0, Color(1.0, 0.6, 0.25), 0.8))
	for sx: float in [-w * 0.5 + 0.35, w * 0.5 - 0.35]:
		Kit.box(n, Vector3(0.15, 3.2, 0.15), Vector3(sx, 1.75, d * 0.5 - 0.35), BV._yellow())
	Kit.box(n, Vector3(w - 0.4, 0.2, 0.2), Vector3(0, 3.35, d * 0.5 - 0.35), BV._yellow())
	Kit.box(n, Vector3(0.3, 0.25, 0.3), Vector3(-0.6, 3.15, d * 0.5 - 0.35), BV._dark())
	Kit.cyl(n, 0.01, 1.2, Vector3(-0.6, 2.4, d * 0.5 - 0.35), BV._dark(), 4)
	Kit.box(n, Vector3(0.5, 0.35, 0.5), Vector3(-0.6, 1.65, d * 0.5 - 0.35), BV._steel())
	# stock: steel beams, a barrel
	for k2: int in 3:
		Kit.box(n, Vector3(1.6, 0.1, 0.12), Vector3(-w * 0.5 + 1.1, 0.3 + float(k2) * 0.11, d * 0.5 - 0.5 + float(k2 % 2) * 0.05), BV._steel())
	sfe(n, "Prop_Barrel2_Closed", Vector3(w * 0.5 - 0.5, 0.23, d * 0.5 - 0.9), 0.0, 0.8)
	Kit.cyl(n, 0.12, 1.4, Vector3(w * 0.5 - 0.6, 3.6, -d * 0.3), BV._dark(), 10)
	Kit.omni(n, Vector3(0.4, 1.5, fz + 0.8), Color(1.0, 0.7, 0.4), 1.2, 6.0)

## Naquadah generator: a reactor drum in a cage with glowing coolant lines, cooling fins and a control hut.
static func _naq_generator(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	Kit.box(n, Vector3(w - 0.2, 0.3, d - 0.2), Vector3(0, 0.08, 0), BV._slab())
	var c: Vector3 = Vector3(-0.3, 0.23, -0.2)
	Kit.cyl(n, 1.0, 0.4, c + Vector3(0, 0.2, 0), BV._dark(), 20)
	Kit.cyl(n, 0.85, 2.4, c + Vector3(0, 1.6, 0), BV._steel(), 20)
	for k: int in 4:
		Kit.torus(n, 0.84, 0.94, c + Vector3(0, 0.7 + float(k) * 0.6, 0), BV._dark(), Vector3.ZERO, 32)
	Kit.cyl(n, 0.55, 0.3, c + Vector3(0, 2.95, 0), BV._dark(), 16)
	Kit.cyl(n, 0.35, 0.12, c + Vector3(0, 3.15, 0), BV._naq(), 16)
	# glowing coolant pipes to the ground
	for a: float in [30.0, 150.0, 270.0]:
		var dv: Vector3 = Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		Kit.cyl(n, 0.07, 1.4, c + dv * 1.1 + Vector3(0, 1.2, 0), BV._naq(), 8, 1.0, Vector3(dv.z * 25.0, 0, -dv.x * 25.0))
	# cooling fins
	for k2: int in 5:
		Kit.box(n, Vector3(0.06, 1.2, 0.9), Vector3(w * 0.5 - 0.5 - float(k2) * 0.16, 0.85, -d * 0.5 + 0.7), BV._steel())
	# cage
	for p: Vector3 in [Vector3(-1.4, 0, -1.3), Vector3(0.8, 0, -1.3), Vector3(-1.4, 0, 0.9), Vector3(0.8, 0, 0.9)]:
		Kit.box(n, Vector3(0.08, 3.0, 0.08), c + p * 0.95 + Vector3(0.3, 1.5, 0.2), BV._yellow())
	# control hut
	Kit.box(n, Vector3(1.0, 1.4, 0.9), Vector3(w * 0.5 - 0.7, 0.93, d * 0.5 - 0.7), BV._olive())
	Kit.box(n, Vector3(0.6, 0.3, 0.04), Vector3(w * 0.5 - 0.7, 1.2, d * 0.5 - 0.23), BV._screen())
	_hazard_strip(n, Vector3(0, 0.25, d * 0.5 - 0.15), w - 0.4, true)
	Kit.omni(n, c + Vector3(0, 2.0, 1.2), Color(0.3, 1.0, 0.75), 1.6, 7.0)

## Research complex: a two-storey lab block with window bands, a clean-room annex, a sensor dome and dishes.
static func _research_complex(n: Node3D, w: float, d: float) -> void:
	var BV := BuildingVisuals
	var conc: Material = BV._conc()
	var white: Material = _m_white()
	Kit.box(n, Vector3(w - 0.2, 0.3, d - 0.2), Vector3(0, 0.08, 0), BV._slab())
	# main block
	Kit.box(n, Vector3(w * 0.62, 4.6, d * 0.55), Vector3(-w * 0.17, 2.5, -d * 0.18), conc)
	var fz: float = -d * 0.18 + d * 0.275
	for fl: int in 2:
		_window_band(n, Vector3(-w * 0.17, 1.4 + float(fl) * 2.0, fz + 0.06), w * 0.55, 0.8, 6, BV._window() if fl == 0 else BV._screen())
	Kit.box(n, Vector3(w * 0.62 + 0.2, 0.25, d * 0.55 + 0.2), Vector3(-w * 0.17, 4.9, -d * 0.18), BV._steel())
	_hvac(n, Vector3(-w * 0.3, 5.02, -d * 0.3))
	_hvac(n, Vector3(-w * 0.05, 5.02, -d * 0.3))
	# clean-room annex with a dome
	Kit.box(n, Vector3(w * 0.3, 2.4, d * 0.4), Vector3(w * 0.3, 1.4, -d * 0.1), white)
	Kit.sphere(n, w * 0.13, Vector3(w * 0.3, 2.6, -d * 0.1), Kit.mat("a_dome", Color(0.88, 0.9, 0.92), 0.35, 0.3), Vector3(1, 0.85, 1))
	Kit.box(n, Vector3(0.8, 1.9, 0.08), Vector3(w * 0.3, 1.2, -d * 0.1 + d * 0.2 + 0.02), BV._steel())
	_hazard_strip(n, Vector3(w * 0.3, 2.25, -d * 0.1 + d * 0.2 + 0.05), 1.0, true, 0.1)
	# entrance canopy with a sign
	Kit.box(n, Vector3(2.4, 0.15, 1.4), Vector3(-w * 0.17, 2.6, fz + 0.7), BV._steel())
	for sx: float in [-1.1, 1.1]:
		Kit.cyl(n, 0.06, 2.4, Vector3(-w * 0.17 + sx, 1.4, fz + 1.3), BV._steel(), 8)
	Kit.box(n, Vector3(1.6, 1.9, 0.08), Vector3(-w * 0.17, 1.2, fz + 0.04), Kit.mat("a_lab_glass", Color(0.4, 0.6, 0.7), 0.1, 0.3, Color(0.4, 0.7, 0.9), 0.6))
	sfe(n, "Prop_SatelliteDish", Vector3(w * 0.36, 0.23, d * 0.32), 160.0, 0.45)
	sfe(n, "Prop_Locker", Vector3(-w * 0.5 + 0.6, 0.23, d * 0.5 - 0.6), 90.0, 0.7)
	sfe(n, "Prop_Crate", Vector3(w * 0.1, 0.23, d * 0.5 - 0.6), -10.0, 0.4)
	Kit.omni(n, Vector3(-w * 0.17, 2.4, fz + 1.6), Color(0.6, 0.8, 1.0), 1.6, 8.0)
