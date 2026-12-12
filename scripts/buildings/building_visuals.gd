class_name BuildingVisuals
extends RefCounted
## Procedural building models for both factions.

const HEIGHTS: Dictionary = {
	"sgc_command": 6.5, "fob": 7.0, "quarters": 3.6, "supply_depot": 4.2, "field_kitchen": 3.6, "barracks": 5.0, "armory": 5.0,
	"research_lab": 5.5, "mg_nest": 2.4, "palace": 17.0, "garrison": 5.6, "slave_quarters": 4.0, "storehouse": 4.0,
	"slave_fields": 1.6, "training_grounds": 5.0, "glider_pad": 4.5, "staff_cannon": 5.0, "nagada_gate": 1.0,
	"plasma_turret": 3.6, "requisitions": 4.0, "fabrication": 4.6, "infirmary": 4.0, "naq_generator": 5.0,
	"naq_mine": 7.5, "goauld_mine": 4.5, "jaffa_camp": 4.2,
}

static func height_of(type: String) -> float:
	return float(HEIGHTS.get(type, 4.0))

static func _olive() -> Material: return Kit.tmat("b_olive", "corrugated", Color(0.5, 0.56, 0.36), 0.45, 0.35, 0.9)
static func _olive_dk() -> Material: return Kit.tmat("b_olive_dk", "canvas", Color(0.36, 0.4, 0.26), 0.5)
static func _tan() -> Material: return Kit.tmat("b_tan", "canvas", Color(0.78, 0.68, 0.5), 0.5)
static func _conc() -> Material: return Kit.tmat("b_conc", "bunker_concrete", Color(0.86, 0.86, 0.84), 0.2)
static func _slab() -> Material: return Kit.tmat("b_slab", "concrete_floor", Color(0.6, 0.62, 0.64), 0.2)
static func _steel() -> Material: return Kit.tmat("b_steel", "metal_plates", Color(0.55, 0.6, 0.66), 0.25, 0.6, 0.6)
static func _dark() -> Material: return Kit.mat("b_dark", Color(0.07, 0.08, 0.09), 0.6, 0.5)
static func _blue() -> Material: return Kit.mat("b_blue", Color(0.14, 0.3, 0.62), 0.6)
static func _window() -> Material: return Kit.mat("b_window", Color(0.9, 0.8, 0.5), 0.2, 0.0, Color(1.0, 0.85, 0.5), 2.2)
static func _screen() -> Material: return Kit.mat("b_screen", Color(0.3, 0.6, 0.9), 0.2, 0.0, Color(0.3, 0.7, 1.0), 2.5)
static func _sandbag() -> Material: return Kit.tmat("b_sandbag", "canvas", Color(0.74, 0.64, 0.45), 1.4)
static func _wood() -> Material: return Kit.mat("b_wood", Color(0.4, 0.28, 0.15), 0.9)
static func _crate() -> Material: return Kit.tmat("b_crate", "corrugated", Color(0.42, 0.47, 0.3), 0.8, 0.2)
static func _yellow() -> Material: return Kit.mat("b_yellow", Color(0.95, 0.75, 0.1), 0.6)
static func _gstone() -> Material: return Kit.tmat("g_stone", "sandstone_blocks", Color(1.0, 0.9, 0.76), 0.22)
static func _tiles() -> Material: return Kit.tmat("g_tiles", "temple_tiles", Color(0.75, 0.7, 0.66), 0.3)
static func _plate() -> Material: return Kit.tmat("b_plate", "diamond_plate", Color(0.7, 0.72, 0.74), 0.5, 0.8, 0.8)
static func _cloth_red() -> Material: return Kit.tmat("g_cloth", "canvas", Color(0.55, 0.07, 0.05), 0.6)
static func _gdark() -> Material: return Kit.tmat("g_dark", "volcanic_rock", Color(0.42, 0.4, 0.44), 0.2, 0.3, 0.6)
static func _gold() -> Material: return Kit.tmat("g_gold", "gold_worn", Color(1.0, 0.68, 0.22), 0.6, 1.0, 0.42)
static func _plasma() -> Material: return Kit.mat("g_plasma", Color(1.0, 0.5, 0.1), 0.3, 0.0, Color(1.0, 0.45, 0.08), 3.5)
static func _naq() -> Material: return Kit.mat("b_naq", Color(0.3, 0.95, 0.75), 0.25, 0.0, Color(0.25, 1.0, 0.7), 3.0)
static func _fire() -> Material: return Kit.mat("d_fire", Color(1.0, 0.5, 0.1), 0.5, 0.0, Color(1.0, 0.45, 0.1), 4.0)

static func _sandbags(n: Node3D, w: float, d: float, y: float = 0.25) -> void:
	var count_x: int = int(w / 0.9)
	var count_z: int = int(d / 0.9)
	for i: int in count_x:
		var x: float = -w * 0.5 + (float(i) + 0.5) * w / float(count_x)
		for z: float in [-d * 0.5, d * 0.5]:
			if z > 0 and absf(x) < 0.9:
				continue
			Kit.sphere(n, 0.42, Vector3(x, y, z), _sandbag(), Vector3(1.1, 0.55, 0.7))
			Kit.sphere(n, 0.42, Vector3(x + 0.3, y + 0.38, z), _sandbag(), Vector3(1.1, 0.55, 0.7))
	for i: int in count_z:
		var z2: float = -d * 0.5 + (float(i) + 0.5) * d / float(count_z)
		for x2: float in [-w * 0.5, w * 0.5]:
			Kit.sphere(n, 0.42, Vector3(x2, y, z2), _sandbag(), Vector3(0.7, 0.55, 1.1))
			Kit.sphere(n, 0.42, Vector3(x2, y + 0.38, z2 + 0.3), _sandbag(), Vector3(0.7, 0.55, 1.1))

static func _flag(n: Node3D, p: Vector3, h: float, col: Material) -> void:
	Kit.cyl(n, 0.06, h, p + Vector3(0, h * 0.5, 0), _dark(), 6)
	Kit.box(n, Vector3(1.3, 0.75, 0.04), p + Vector3(0.68, h - 0.45, 0), col)

static func _antenna(n: Node3D, p: Vector3, h: float) -> void:
	Kit.cyl(n, 0.05, h, p + Vector3(0, h * 0.5, 0), _dark(), 5)
	Kit.cyl(n, 0.5, 0.12, p + Vector3(0, h * 0.8, 0.2), Kit.mat("b_dish", Color(0.8, 0.82, 0.84), 0.4, 0.6), 12, 0.3, Vector3(60, 0, 0))
	Kit.sphere(n, 0.08, p + Vector3(0, h, 0), Kit.mat("b_redlight", Color(1, 0.1, 0.1), 0.3, 0.0, Color(1, 0.1, 0.05), 4.0))

static func _crates(n: Node3D, p: Vector3) -> void:
	Kit.box(n, Vector3(1.0, 0.8, 0.8), p + Vector3(0, 0.4, 0), _crate())
	Kit.box(n, Vector3(0.8, 0.7, 0.8), p + Vector3(0.95, 0.35, 0.1), _wood(), Vector3(0, 12, 0))
	Kit.box(n, Vector3(0.8, 0.6, 0.7), p + Vector3(0.3, 1.1, 0.0), _wood(), Vector3(0, -20, 0))

static func _tent(n: Node3D, p: Vector3, w: float, len: float, m: Material) -> void:
	var t: MeshInstance3D = Kit.cyl(n, w * 0.5, len, p + Vector3(0, 0.1, 0), m, 12, 1.0, Vector3(90, 0, 0))
	t.scale.y = len
	t.scale.z = w * 1.15
	Kit.box(n, Vector3(w * 0.34, w * 0.42, 0.06), p + Vector3(0, w * 0.2, len * 0.5 + 0.01), _dark())

static func _brazier(n: Node3D, p: Vector3) -> void:
	Kit.cyl(n, 0.14, 1.5, p + Vector3(0, 0.75, 0), _gold(), 6)
	Kit.cyl(n, 0.5, 0.36, p + Vector3(0, 1.65, 0), _gold(), 8, 1.5)
	Kit.cyl(n, 0.36, 0.75, p + Vector3(0, 2.15, 0), _fire(), 6, 0.1)

static func build(type: String, faction: String, size: Vector2i) -> Node3D:
	var n: Node3D = Node3D.new()
	n.name = "Visual"
	var w: float = float(size.x) * 2.0
	var d: float = float(size.y) * 2.0
	if Arch.build(n, type, w, d):
		set_level(n, type, 1)
		return n
	match type:
		"sgc_command":
			Kit.box(n, Vector3(w, 0.4, d), Vector3(0, 0.1, 0), _slab())
			Kit.box(n, Vector3(w - 0.6, 5.2, d - 1.2), Vector3(0, 2.8, -0.4), _conc())
			Kit.box(n, Vector3(w - 0.2, 0.6, d - 0.6), Vector3(0, 5.6, -0.3), _olive_dk())
			# big observation window facing the gate room
			Kit.box(n, Vector3(w - 2.4, 1.7, 0.3), Vector3(0, 3.7, d * 0.5 - 0.95), _screen())
			Kit.box(n, Vector3(w - 2.0, 0.3, 0.5), Vector3(0, 2.7, d * 0.5 - 0.9), _steel())
			Kit.box(n, Vector3(w - 2.0, 0.3, 0.5), Vector3(0, 4.7, d * 0.5 - 0.9), _steel())
			for i: int in 5:
				Kit.box(n, Vector3(1.2, 0.7, 0.2), Vector3(-w * 0.5 + 2.2 + float(i) * 1.9, 1.5, d * 0.5 - 0.95), _window() if i % 2 == 0 else _screen())
			Kit.box(n, Vector3(1.8, 3.0, 0.3), Vector3(-w * 0.5 + 1.6, 1.6, d * 0.5 - 0.95), _steel())
			Kit.box(n, Vector3(w, 0.25, 0.25), Vector3(0, 0.4, d * 0.5 - 0.3), _yellow())
			_antenna(n, Vector3(w * 0.3, 5.8, -d * 0.2), 3.2)
			Kit.box(n, Vector3(2.2, 0.9, 1.4), Vector3(w * 0.5 - 1.6, 6.2, -d * 0.2), _olive_dk())
			Kit.omni(n, Vector3(0, 3.5, d * 0.5 + 1.5), Color(0.45, 0.7, 1.0), 2.5, 10.0)
		"fob":
			Kit.box(n, Vector3(w - 0.4, 0.3, d - 0.4), Vector3(0, 0.05, 0), _slab())
			Kit.box(n, Vector3(5.6, 3.2, 4.6), Vector3(-0.8, 1.8, -1.2), _olive())
			var roof: MeshInstance3D = Kit.cyl(n, 3.4, 5.9, Vector3(-0.8, 3.4, -1.2), _olive_dk(), 3, 1.0, Vector3(0, 0, 90))
			roof.rotation_degrees = Vector3(90, 90, 0)
			roof.scale = Vector3(5.3, 6.2, 2.4)
			Kit.box(n, Vector3(1.3, 2.2, 0.1), Vector3(-0.8, 1.3, 1.12), _dark())
			Kit.box(n, Vector3(1.0, 0.6, 0.1), Vector3(-2.6, 2.2, 1.12), _window())
			Kit.box(n, Vector3(1.0, 0.6, 0.1), Vector3(1.0, 2.2, 1.12), _window())
			# watchtower
			for sx: float in [-0.8, 0.8]:
				for sz: float in [-0.8, 0.8]:
					Kit.cyl(n, 0.09, 5.2, Vector3(3.4 + sx, 2.6, 2.6 + sz), _wood(), 5)
			Kit.box(n, Vector3(2.4, 0.2, 2.4), Vector3(3.4, 5.2, 2.6), _wood())
			Kit.box(n, Vector3(2.5, 0.9, 2.5), Vector3(3.4, 5.75, 2.6), _olive_dk())
			Kit.box(n, Vector3(2.8, 0.15, 2.8), Vector3(3.4, 7.0, 2.6), _olive())
			Kit.sphere(n, 0.18, Vector3(3.4, 6.5, 3.9), _window())
			_sandbags(n, w - 0.8, d - 0.8)
			_antenna(n, Vector3(-3.6, 0, 3.2), 6.5)
			_flag(n, Vector3(-3.8, 0, -3.6), 6.0, _blue())
			_crates(n, Vector3(1.2, 0.2, 3.2))
			Kit.omni(n, Vector3(0, 3.5, 3.0), Color(1.0, 0.85, 0.6), 2.0, 12.0)
		"quarters":
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), _slab())
			_tent(n, Vector3(-1.35, 0.1, 0), 2.5, d - 1.0, _olive())
			_tent(n, Vector3(1.35, 0.1, 0), 2.5, d - 1.0, _olive_dk())
			Kit.box(n, Vector3(0.5, 0.5, 0.5), Vector3(0, 0.4, d * 0.5 - 0.6), _crate())
			Kit.sphere(n, 0.12, Vector3(0, 2.6, d * 0.5 - 0.4), _window())
		"supply_depot":
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), _slab())
			for sx: float in [-w * 0.5 + 0.5, w * 0.5 - 0.5]:
				for sz: float in [-d * 0.5 + 0.5, d * 0.5 - 0.5]:
					Kit.cyl(n, 0.12, 3.6, Vector3(sx, 1.8, sz), _steel(), 6)
			Kit.box(n, Vector3(w, 0.2, d), Vector3(0, 3.7, 0), _steel(), Vector3(6, 0, 0))
			Kit.box(n, Vector3(w - 0.6, 2.4, 0.15), Vector3(0, 1.4, -d * 0.5 + 0.5), _olive())
			_crates(n, Vector3(-1.4, 0.2, -0.8))
			_crates(n, Vector3(0.6, 0.2, 0.8))
			Kit.cyl(n, 0.4, 1.0, Vector3(1.8, 0.7, -1.4), _blue(), 10)
			Kit.cyl(n, 0.4, 1.0, Vector3(1.0, 0.7, -1.7), _olive_dk(), 10)
			Kit.box(n, Vector3(1.0, 0.2, 0.06), Vector3(0, 3.3, d * 0.5 - 0.3), _yellow())
		"field_kitchen":
			Kit.box(n, Vector3(w - 0.3, 0.2, d - 0.3), Vector3(0, 0.03, 0), _tan())
			for sx: float in [-w * 0.5 + 0.6, w * 0.5 - 0.6]:
				for sz: float in [-d * 0.5 + 0.6, d * 0.5 - 0.6]:
					Kit.cyl(n, 0.08, 3.0, Vector3(sx, 1.5, sz), _wood(), 5)
			Kit.pyramid(n, w - 0.4, 1.2, d - 0.4, Vector3(0, 3.5, 0), _olive(), 0.35)
			Kit.box(n, Vector3(2.6, 0.9, 1.0), Vector3(0, 0.6, -1.2), _steel())
			Kit.cyl(n, 0.4, 0.5, Vector3(-0.6, 1.3, -1.2), Kit.mat("b_pot", Color(0.2, 0.2, 0.22), 0.4, 0.8), 10)
			Kit.cyl(n, 0.3, 0.4, Vector3(0.6, 1.25, -1.2), Kit.mat("b_pot", Color(0.2, 0.2, 0.22), 0.4, 0.8), 10)
			Kit.box(n, Vector3(2.4, 0.1, 0.9), Vector3(0, 0.85, 1.2), _wood())
			Kit.box(n, Vector3(0.1, 0.8, 0.8), Vector3(-1.0, 0.45, 1.2), _wood())
			Kit.box(n, Vector3(0.1, 0.8, 0.8), Vector3(1.0, 0.45, 1.2), _wood())
			Kit.sphere(n, 0.14, Vector3(0, 1.15, -1.2), _fire())
			Kit.omni(n, Vector3(0, 2.2, 0), Color(1.0, 0.75, 0.45), 1.5, 8.0)
		"barracks":
			Kit.box(n, Vector3(w - 0.3, 0.3, d - 0.3), Vector3(0, 0.05, 0), _slab())
			Kit.box(n, Vector3(w - 1.4, 3.0, d - 2.6), Vector3(0, 1.7, -0.8), _olive())
			var r: MeshInstance3D = Kit.cyl(n, 1.0, 1.0, Vector3(0, 3.2, -0.8), _steel(), 3)
			r.rotation_degrees = Vector3(90, 90, 0)
			r.scale = Vector3(d - 2.0, w - 0.9, 3.4)
			Kit.box(n, Vector3(1.4, 2.3, 0.12), Vector3(0, 1.35, d * 0.5 - 2.05), _dark())
			for sx: float in [-2.2, 2.2]:
				Kit.box(n, Vector3(1.0, 0.7, 0.12), Vector3(sx, 2.2, d * 0.5 - 2.05), _window())
			Kit.box(n, Vector3(w - 1.2, 0.3, 0.2), Vector3(0, 3.2, d * 0.5 - 2.0), _blue())
			# drill yard
			_sandbags(n, w - 1.0, 2.2, 0.25)
			Kit.cyl(n, 0.1, 1.6, Vector3(-2.4, 0.9, d * 0.5 - 1.0), _wood(), 5)
			Kit.box(n, Vector3(0.6, 0.6, 0.1), Vector3(-2.4, 1.6, d * 0.5 - 1.0), Kit.mat("b_target", Color(0.85, 0.2, 0.15), 0.7))
			_flag(n, Vector3(w * 0.5 - 0.8, 0, d * 0.5 - 0.8), 5.0, _blue())
		"armory":
			Kit.box(n, Vector3(w - 0.3, 0.3, d - 0.3), Vector3(0, 0.05, 0), _slab())
			Kit.pyramid(n, w - 1.0, 3.6, d - 1.6, Vector3(0, 2.0, -0.3), _conc(), 0.82)
			Kit.box(n, Vector3(w - 1.6, 0.5, d - 2.2), Vector3(0, 4.0, -0.3), _steel())
			Kit.box(n, Vector3(2.4, 2.6, 0.2), Vector3(0, 1.5, d * 0.5 - 1.15), _steel())
			Kit.box(n, Vector3(2.8, 0.3, 0.25), Vector3(0, 2.95, d * 0.5 - 1.1), _yellow())
			Kit.box(n, Vector3(0.12, 2.6, 0.22), Vector3(0, 1.5, d * 0.5 - 1.12), _dark())
			_crates(n, Vector3(-2.6, 0.2, d * 0.5 - 0.9))
			Kit.cyl(n, 0.16, 1.4, Vector3(2.4, 0.8, d * 0.5 - 0.8), _olive_dk(), 8, 0.6)
			Kit.cyl(n, 0.16, 1.4, Vector3(2.9, 0.8, d * 0.5 - 0.9), _olive_dk(), 8, 0.6)
			Kit.sphere(n, 0.14, Vector3(0, 3.4, d * 0.5 - 1.0), Kit.mat("b_redlight", Color(1, 0.1, 0.1), 0.3, 0.0, Color(1, 0.1, 0.05), 4.0))
		"research_lab":
			Kit.box(n, Vector3(w - 0.3, 0.3, d - 0.3), Vector3(0, 0.05, 0), _slab())
			var white: Material = Kit.mat("b_white", Color(0.8, 0.82, 0.84), 0.5, 0.2)
			Kit.box(n, Vector3(w - 1.2, 3.4, d - 2.0), Vector3(0, 1.9, -0.5), white)
			Kit.box(n, Vector3(w - 0.8, 0.4, d - 1.6), Vector3(0, 3.8, -0.5), _steel())
			Kit.box(n, Vector3(w - 2.4, 1.1, 0.15), Vector3(0, 2.4, d * 0.5 - 1.45), _screen())
			Kit.box(n, Vector3(1.3, 2.2, 0.15), Vector3(-2.2, 1.3, d * 0.5 - 1.45), _steel())
			Kit.box(n, Vector3(w - 1.2, 0.25, 0.2), Vector3(0, 0.6, d * 0.5 - 1.45), _blue())
			Kit.cyl(n, 0.7, 3.0, Vector3(w * 0.5 - 1.3, 1.7, d * 0.5 - 1.0), Kit.mat("b_tank", Color(0.75, 0.78, 0.8), 0.3, 0.8), 12)
			Kit.cyl(n, 1.5, 0.4, Vector3(-1.4, 5.0, -1.0), Kit.mat("b_dish", Color(0.8, 0.82, 0.84), 0.4, 0.6), 14, 0.25, Vector3(35, 30, 0))
			Kit.cyl(n, 0.1, 1.2, Vector3(-1.4, 4.4, -1.0), _dark(), 6)
			_antenna(n, Vector3(2.4, 4.0, -1.6), 2.6)
			Kit.omni(n, Vector3(0, 2.5, d * 0.5), Color(0.4, 0.7, 1.0), 1.8, 8.0)
		"mg_nest":
			Kit.cyl(n, 1.7, 0.2, Vector3(0, 0.05, 0), _tan(), 10)
			for i: int in 10:
				var a: float = TAU * float(i) / 10.0
				if i == 5:
					continue
				Kit.sphere(n, 0.5, Vector3(sin(a) * 1.5, 0.3, cos(a) * 1.5), _sandbag(), Vector3(1.1, 0.6, 0.75)).rotation.y = a
				Kit.sphere(n, 0.5, Vector3(sin(a + 0.3) * 1.5, 0.75, cos(a + 0.3) * 1.5), _sandbag(), Vector3(1.1, 0.6, 0.75)).rotation.y = a + 0.3
			var t: Node3D = Node3D.new()
			t.name = "turret"
			t.position = Vector3(0, 1.1, 0)
			n.add_child(t)
			Kit.cyl(n, 0.07, 1.0, Vector3(0, 0.6, 0), _dark(), 5)
			Kit.box(t, Vector3(0.22, 0.24, 1.0), Vector3(0, 0.1, 0.1), _dark())
			Kit.cyl(t, 0.05, 0.9, Vector3(0, 0.12, 0.95), _dark(), 6, 1.0, Vector3(90, 0, 0))
			Kit.box(t, Vector3(0.3, 0.26, 0.3), Vector3(-0.26, 0.05, 0.1), _crate())
			Kit.box(t, Vector3(0.7, 0.6, 0.06), Vector3(0, 0.2, 0.45), _steel())
		"palace":
			var st: Material = _gstone()
			Kit.pyramid(n, w, 5.0, d, Vector3(0, 2.5, 0), st, 0.8)
			Kit.pyramid(n, w * 0.78, 5.0, d * 0.78, Vector3(0, 7.5, 0), st, 0.78)
			Kit.pyramid(n, w * 0.58, 4.5, d * 0.58, Vector3(0, 12.2, 0), st, 0.72)
			Kit.pyramid(n, w * 0.4, 4.5, d * 0.4, Vector3(0, 16.7, 0), _gold(), 0.0)
			for lvl: int in 3:
				var ww: float = w * [1.0, 0.78, 0.58][lvl] * 0.83
				Kit.box(n, Vector3(ww, 0.35, ww), Vector3(0, [5.0, 10.0, 14.5][lvl], 0), _gold())
			# grand stair and portal on the gate side
			Kit.box(n, Vector3(5.0, 2.6, 5.0), Vector3(0, 1.2, d * 0.5 - 1.6), st, Vector3(-28, 0, 0))
			Kit.box(n, Vector3(4.0, 5.0, 0.8), Vector3(0, 7.4, d * 0.39), Kit.mat("b_portal", Color(0.1, 0.04, 0.02), 0.5, 0.0, Color(1.0, 0.4, 0.08), 1.6))
			Kit.box(n, Vector3(5.2, 0.6, 1.0), Vector3(0, 10.2, d * 0.39), _gold())
			for sx: float in [-1.0, 1.0]:
				Kit.pyramid(n, 2.2, 11.0, 2.2, Vector3(sx * 4.6, 5.5, d * 0.5 - 0.2), st, 0.6)
				Kit.pyramid(n, 1.4, 1.8, 1.4, Vector3(sx * 4.6, 11.9, d * 0.5 - 0.2), _gold())
				_brazier(n, Vector3(sx * 2.9, 0, d * 0.5 + 1.2))
				# serpent statues
				Kit.cyl(n, 0.5, 3.0, Vector3(sx * 6.8, 1.5, d * 0.5 + 0.6), _gdark(), 8, 0.7)
				Kit.sphere(n, 0.6, Vector3(sx * 6.8, 3.4, d * 0.5 + 0.9), _gold(), Vector3(1.4, 1.0, 0.5))
			Kit.omni(n, Vector3(0, 5.0, d * 0.5 + 3.0), Color(1.0, 0.55, 0.2), 4.0, 22.0)
			Kit.omni(n, Vector3(0, 19.0, 0), Color(1.0, 0.7, 0.3), 3.0, 20.0)
		"garrison":
			Kit.pyramid(n, w - 0.4, 6.0, d - 0.4, Vector3(0, 3.0, 0), _gstone(), 0.7)
			Kit.box(n, Vector3(w * 0.66, 0.4, d * 0.66), Vector3(0, 6.1, 0), _gold())
			Kit.pyramid(n, w * 0.45, 2.6, d * 0.45, Vector3(0, 7.5, 0), _gdark(), 0.3)
			Kit.sphere(n, 0.6, Vector3(0, 9.0, 0), _plasma())
			Kit.box(n, Vector3(2.2, 3.2, 0.5), Vector3(0, 1.7, d * 0.5 - 1.05), Kit.mat("b_portal", Color(0.1, 0.04, 0.02), 0.5, 0.0, Color(1.0, 0.4, 0.08), 1.6), Vector3(-10, 0, 0))
			for sx: float in [-1.0, 1.0]:
				Kit.cyl(n, 0.1, 7.0, Vector3(sx * (w * 0.5 - 0.6), 3.5, d * 0.5 - 0.5), _gold(), 6)
				Kit.box(n, Vector3(0.9, 2.4, 0.05), Vector3(sx * (w * 0.5 - 0.6), 5.4, d * 0.5 - 0.42), Kit.mat("b_banner", Color(0.5, 0.08, 0.05), 0.9))
			Kit.omni(n, Vector3(0, 9.5, 0), Color(1.0, 0.5, 0.15), 3.0, 16.0)
		"slave_quarters":
			var mud: Material = Kit.tmat("g_mud", "sand_flat", Color(0.82, 0.68, 0.5), 0.25)
			Kit.box(n, Vector3(3.2, 2.6, 3.0), Vector3(-1.1, 1.3, -1.0), mud)
			Kit.box(n, Vector3(3.5, 0.3, 3.3), Vector3(-1.1, 2.7, -1.0), _gstone())
			Kit.box(n, Vector3(2.6, 2.0, 2.6), Vector3(1.3, 1.0, 1.1), mud)
			Kit.box(n, Vector3(2.9, 0.3, 2.9), Vector3(1.3, 2.1, 1.1), _gstone())
			Kit.box(n, Vector3(0.8, 1.5, 0.1), Vector3(-1.1, 0.8, 0.52), _dark())
			Kit.box(n, Vector3(0.7, 1.3, 0.1), Vector3(1.3, 0.7, 2.42), _dark())
			Kit.cyl(n, 0.3, 0.7, Vector3(-2.2, 0.35, 1.8), Kit.mat("b_jar", Color(0.6, 0.35, 0.2), 0.7), 8, 0.6)
			Kit.cyl(n, 0.25, 0.6, Vector3(-1.6, 0.3, 2.2), Kit.mat("b_jar", Color(0.6, 0.35, 0.2), 0.7), 8, 0.6)
		"storehouse":
			Kit.pyramid(n, w - 0.6, 3.6, d - 0.6, Vector3(0, 1.8, 0), _gstone(), 0.75)
			Kit.box(n, Vector3(w * 0.72, 0.35, d * 0.72), Vector3(0, 3.7, 0), _gold())
			Kit.box(n, Vector3(1.8, 2.4, 0.4), Vector3(0, 1.3, d * 0.5 - 0.75), _dark(), Vector3(-8, 0, 0))
			for i: int in 3:
				Kit.cyl(n, 0.32, 0.8, Vector3(-1.9 + float(i) * 0.7, 0.4, d * 0.5 - 0.2), Kit.mat("b_jar", Color(0.6, 0.35, 0.2), 0.7), 8, 0.6)
		"slave_fields":
			var soil: Material = Kit.tmat("g_soil", "dirt_path", Color(0.6, 0.48, 0.36), 0.25)
			var crop: Material = Kit.mat("g_crop", Color(0.5, 0.62, 0.2), 0.9)
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), soil)
			for i: int in 7:
				Kit.box(n, Vector3(w - 1.0, 0.5, 0.45), Vector3(0, 0.4, -d * 0.5 + 0.9 + float(i) * (d - 1.8) / 6.0), crop)
			for sx: float in [-w * 0.5 + 0.2, w * 0.5 - 0.2]:
				for sz: float in [-d * 0.5 + 0.2, d * 0.5 - 0.2]:
					Kit.cyl(n, 0.1, 1.5, Vector3(sx, 0.75, sz), _wood(), 5)
			Kit.cyl(n, 0.06, 2.4, Vector3(0, 1.2, 0), _wood(), 5)
			Kit.box(n, Vector3(1.4, 0.08, 0.08), Vector3(0, 1.9, 0), _wood())
			Kit.box(n, Vector3(0.7, 0.8, 0.1), Vector3(0, 1.6, 0), Kit.mat("b_banner", Color(0.5, 0.08, 0.05), 0.9))
		"training_grounds":
			Kit.box(n, Vector3(w - 0.3, 0.3, d - 0.3), Vector3(0, 0.05, 0), _gstone())
			Kit.box(n, Vector3(w - 0.6, 2.2, 0.8), Vector3(0, 1.2, -d * 0.5 + 0.7), _gstone())
			Kit.box(n, Vector3(0.8, 2.2, d - 0.6), Vector3(-w * 0.5 + 0.7, 1.2, 0), _gstone())
			Kit.box(n, Vector3(0.8, 2.2, d - 0.6), Vector3(w * 0.5 - 0.7, 1.2, 0), _gstone())
			Kit.cyl(n, 2.6, 0.5, Vector3(0, 0.4, 0), _gdark(), 12)
			Kit.cyl(n, 2.0, 0.1, Vector3(0, 0.67, 0), _gold(), 12)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var pp: Vector3 = Vector3(sx * (w * 0.5 - 0.8), 0, sz * (d * 0.5 - 0.8))
					Kit.pyramid(n, 1.4, 6.0, 1.4, pp + Vector3(0, 3.0, 0), _gstone(), 0.6)
					Kit.pyramid(n, 0.9, 1.1, 0.9, pp + Vector3(0, 6.5, 0), _gold())
			for i: int in 4:
				Kit.cyl(n, 0.04, 2.4, Vector3(-2.4 + float(i) * 0.5, 1.4, -d * 0.5 + 1.25), Kit.mat("u_staff", Color(0.3, 0.24, 0.14), 0.4, 0.7), 5, 1.0, Vector3(-12, 0, 0))
			_brazier(n, Vector3(2.8, 0.3, -2.8))
			Kit.omni(n, Vector3(2.8, 3.0, -2.8), Color(1.0, 0.55, 0.2), 2.0, 10.0)
		"glider_pad":
			Kit.cyl(n, w * 0.5 - 0.2, 1.2, Vector3(0, 0.5, 0), _gdark(), 8)
			Kit.cyl(n, w * 0.5 - 0.9, 0.12, Vector3(0, 1.14, 0), _gold(), 8)
			Kit.cyl(n, w * 0.5 - 1.3, 0.14, Vector3(0, 1.15, 0), _gdark(), 8)
			Kit.cyl(n, 1.3, 0.16, Vector3(0, 1.17, 0), _plasma(), 12)
			for i: int in 4:
				var a2: float = TAU * (float(i) + 0.5) / 4.0
				var pp2: Vector3 = Vector3(sin(a2), 0, cos(a2)) * (w * 0.5 - 0.8)
				Kit.pyramid(n, 1.0, 4.2, 1.0, pp2 + Vector3(0, 2.3, 0), _gstone(), 0.5)
				Kit.sphere(n, 0.3, pp2 + Vector3(0, 4.6, 0), _plasma())
			Kit.omni(n, Vector3(0, 2.5, 0), Color(1.0, 0.5, 0.15), 2.5, 12.0)
		"staff_cannon":
			Kit.pyramid(n, 3.4, 2.6, 3.4, Vector3(0, 1.3, 0), _gstone(), 0.6)
			Kit.box(n, Vector3(2.3, 0.3, 2.3), Vector3(0, 2.7, 0), _gold())
			var t2: Node3D = Node3D.new()
			t2.name = "turret"
			t2.position = Vector3(0, 3.3, 0)
			n.add_child(t2)
			for i: int in 3:
				var a3: float = TAU * float(i) / 3.0
				Kit.cyl(n, 0.06, 1.1, Vector3(sin(a3) * 0.5, 3.1, cos(a3) * 0.5), _gdark(), 5, 1.0, Vector3(cos(a3) * 28.0, 0, -sin(a3) * 28.0))
			Kit.sphere(t2, 0.4, Vector3(0, 0.4, 0), _gdark(), Vector3(1, 1, 1.4))
			Kit.cyl(t2, 0.14, 2.0, Vector3(0, 0.45, 1.1), _gold(), 8, 0.7, Vector3(90, 0, 0))
			Kit.sphere(t2, 0.22, Vector3(0, 0.45, 2.15), _plasma(), Vector3(1, 1, 1.6))
		"plasma_turret":
			Kit.cyl(n, 1.8, 0.3, Vector3(0, 0.1, 0), _conc(), 12)
			_sandbags(n, 3.4, 3.4, 0.55)
			Kit.cyl(n, 0.7, 1.9, Vector3(0, 1.2, 0), _steel(), 10)
			var pt: Node3D = Node3D.new()
			pt.name = "turret"
			pt.position = Vector3(0, 2.3, 0)
			n.add_child(pt)
			Kit.box(pt, Vector3(1.4, 0.8, 1.6), Vector3(0, 0.3, 0), _olive_dk())
			Kit.box(pt, Vector3(1.5, 0.12, 1.2), Vector3(0, 0.75, -0.2), _yellow())
			Kit.cyl(pt, 0.16, 2.2, Vector3(0, 0.35, 1.3), _gold(), 8, 0.75, Vector3(90, 0, 0))
			Kit.torus(pt, 0.16, 0.26, Vector3(0, 0.35, 0.9), _steel(), Vector3(90, 0, 0), 16)
			Kit.sphere(pt, 0.2, Vector3(0, 0.35, 2.45), _plasma(), Vector3(1, 1, 1.5))
			Kit.box(pt, Vector3(0.5, 0.5, 0.6), Vector3(0.75, 0.2, -0.4), _dark())
		"requisitions":
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), _slab())
			Kit.box(n, Vector3(w - 0.8, 3.0, d - 2.2), Vector3(0, 1.6, -0.8), _conc())
			Kit.box(n, Vector3(w - 0.6, 0.3, d - 1.8), Vector3(0, 3.2, -0.8), _steel())
			Kit.box(n, Vector3(w - 1.6, 0.9, 0.12), Vector3(0, 2.0, d * 0.5 - 1.85), _window())
			Kit.box(n, Vector3(1.2, 2.2, 0.12), Vector3(-1.6, 1.25, d * 0.5 - 1.85), _blue())
			Kit.box(n, Vector3(2.2, 0.9, 0.7), Vector3(0.9, 0.55, d * 0.5 - 0.8), _wood())
			for i: int in 3:
				Kit.box(n, Vector3(0.4, 0.04, 0.3), Vector3(0.3 + float(i) * 0.5, 1.02, d * 0.5 - 0.8), Kit.mat("b_paper", Color(0.92, 0.92, 0.88), 0.9))
			_crates(n, Vector3(-2.2, 0.2, d * 0.5 - 0.9))
			_flag(n, Vector3(w * 0.5 - 0.5, 0.2, -d * 0.5 + 0.5), 4.5, _blue())
			var l2: Node3D = _lv(n, 2)
			Kit.box(l2, Vector3(w - 2.4, 1.6, d - 3.2), Vector3(-0.4, 4.1, -1.0), _conc())
			Kit.box(l2, Vector3(w - 3.0, 0.5, 0.1), Vector3(-0.4, 4.2, d * 0.5 - 2.55), _window())
			_crates(l2, Vector3(2.0, 0.2, 1.6))
			var l3: Node3D = _lv(n, 3)
			_antenna(l3, Vector3(1.6, 4.9, -1.6), 2.6)
			Kit.cyl(l3, 0.9, 0.3, Vector3(-1.2, 5.2, -1.2), Kit.mat("b_dish", Color(0.8, 0.82, 0.84), 0.4, 0.6), 14, 0.25, Vector3(35, 30, 0))
			Kit.omni(l3, Vector3(0, 2.4, d * 0.5), Color(1.0, 0.86, 0.6), 1.6, 8.0)
		"fabrication":
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), _slab())
			for sx: float in [-w * 0.5 + 0.4, w * 0.5 - 0.4]:
				for sz: float in [-d * 0.5 + 0.4, d * 0.5 - 0.4]:
					Kit.box(n, Vector3(0.3, 4.2, 0.3), Vector3(sx, 2.1, sz), _yellow())
			Kit.box(n, Vector3(w, 0.35, d), Vector3(0, 4.3, 0), _steel())
			Kit.box(n, Vector3(w - 0.4, 0.2, 0.4), Vector3(0, 3.9, 0), _yellow())
			Kit.box(n, Vector3(0.6, 0.6, 0.8), Vector3(0.6, 3.5, 0), _dark())
			Kit.box(n, Vector3(2.4, 1.0, 1.2), Vector3(-1.2, 0.6, -1.2), _steel())
			Kit.cyl(n, 0.45, 0.9, Vector3(-1.2, 1.5, -1.2), _dark(), 10)
			Kit.box(n, Vector3(1.6, 0.9, 1.0), Vector3(1.3, 0.55, 1.2), _olive())
			Kit.box(n, Vector3(2.0, 0.12, 0.8), Vector3(1.3, 1.05, 1.2), _steel())
			for i: int in 4:
				Kit.box(n, Vector3(0.8, 0.5, 0.8), Vector3(-1.8 + float(i % 2) * 0.85, 0.45 + float(i / 2) * 0.5, 1.6), _conc())
			Kit.omni(n, Vector3(-1.2, 2.0, -1.2), Color(1.0, 0.6, 0.25), 1.2, 6.0)
			var f2: Node3D = _lv(n, 2)
			Kit.box(f2, Vector3(1.4, 1.6, 1.4), Vector3(2.0, 0.95, -1.6), _steel())
			Kit.cyl(f2, 0.18, 2.4, Vector3(2.0, 2.9, -1.6), _dark(), 8)
			var f3: Node3D = _lv(n, 3)
			Kit.box(f3, Vector3(w - 0.6, 0.12, 0.6), Vector3(0, 4.55, -d * 0.5 + 0.6), _blue())
			Kit.sphere(f3, 0.16, Vector3(w * 0.5 - 0.4, 4.6, d * 0.5 - 0.4), Kit.mat("b_redlight", Color(1, 0.1, 0.1), 0.3, 0.0, Color(1, 0.1, 0.05), 4.0))
			Kit.box(f3, Vector3(1.0, 1.4, 1.0), Vector3(-0.2, 0.8, 0.2), Kit.mat("b_white", Color(0.8, 0.82, 0.84), 0.5, 0.2))
		"infirmary":
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), _slab())
			var white2: Material = Kit.mat("b_white", Color(0.8, 0.82, 0.84), 0.5, 0.2)
			var red: Material = Kit.mat("b_redcross", Color(0.75, 0.08, 0.08), 0.6)
			Kit.box(n, Vector3(w - 0.8, 3.2, d - 1.4), Vector3(0, 1.75, -0.4), white2)
			Kit.box(n, Vector3(w - 0.5, 0.3, d - 1.1), Vector3(0, 3.45, -0.4), _steel())
			Kit.box(n, Vector3(1.6, 0.45, 0.06), Vector3(0, 2.6, d * 0.5 - 1.08), red)
			Kit.box(n, Vector3(0.45, 1.6, 0.06), Vector3(0, 2.6, d * 0.5 - 1.08), red)
			Kit.box(n, Vector3(1.4, 2.0, 0.08), Vector3(-1.5, 1.15, d * 0.5 - 1.08), _screen())
			for i: int in 2:
				Kit.box(n, Vector3(0.9, 0.5, 2.0), Vector3(1.2 + float(i) * 1.1 - 1.1, 0.45, d * 0.5 - 0.2), white2)
			Kit.omni(n, Vector3(0, 2.2, d * 0.5), Color(0.75, 0.95, 1.0), 2.0, 9.0)
		"naq_generator":
			Kit.box(n, Vector3(w - 0.3, 0.3, d - 0.3), Vector3(0, 0.08, 0), _steel())
			var glass: Material = Kit.mat("b_naq_glow", Color(0.35, 1.0, 0.65), 0.2, 0.0, Color(0.3, 1.0, 0.6), 3.5)
			for sx2: float in [-1.0, 1.0]:
				Kit.box(n, Vector3(0.8, 4.0, d - 1.2), Vector3(sx2 * (w * 0.5 - 0.6), 2.1, 0), _conc())
			Kit.cyl(n, 1.3, 0.5, Vector3(0, 0.5, 0), _dark(), 16)
			Kit.cyl(n, 0.85, 2.6, Vector3(0, 2.0, 0), Kit.mat("b_tank", Color(0.75, 0.78, 0.8), 0.3, 0.8), 16)
			Kit.cyl(n, 0.55, 2.0, Vector3(0, 2.0, 0), glass, 12)
			for i: int in 3:
				Kit.torus(n, 0.85, 1.05, Vector3(0, 1.1 + float(i) * 0.9, 0), _yellow())
			Kit.cyl(n, 1.1, 0.4, Vector3(0, 3.5, 0), _dark(), 16)
			for i: int in 4:
				var a4: float = TAU * float(i) / 4.0 + 0.6
				Kit.cyl(n, 0.12, 2.6, Vector3(sin(a4) * 1.9, 1.4, cos(a4) * 1.9), _blue(), 6, 1.0, Vector3(0, 0, 0))
			Kit.omni(n, Vector3(0, 2.2, 0), Color(0.35, 1.0, 0.6), 3.0, 10.0)
		"research_complex":
			Kit.box(n, Vector3(w, 0.4, d), Vector3(0, 0.1, 0), _slab())
			Kit.box(n, Vector3(w - 1.0, 4.6, d - 3.0), Vector3(0, 2.5, -0.8), _conc())
			Kit.box(n, Vector3(w - 4.0, 2.4, d - 6.0), Vector3(-1.0, 6.0, -1.6), _conc())
			Kit.box(n, Vector3(w - 1.4, 1.0, 0.25), Vector3(0, 3.2, d * 0.5 - 2.25), _screen())
			for i: int in 4:
				Kit.box(n, Vector3(1.6, 0.9, 0.2), Vector3(-w * 0.5 + 2.0 + float(i) * 2.4, 1.4, d * 0.5 - 2.25), _window())
			Kit.box(n, Vector3(3.0, 2.6, 0.3), Vector3(w * 0.5 - 2.4, 1.4, d * 0.5 - 2.25), _steel())
			Kit.box(n, Vector3(w, 0.25, 0.25), Vector3(0, 0.4, d * 0.5 - 0.3), _yellow())
			Kit.cyl(n, 0.25, 3.0, Vector3(w * 0.3, 8.6, -d * 0.2), _steel(), 8)
			Kit.cyl(n, 2.2, 0.3, Vector3(w * 0.3, 10.2, -d * 0.2), Kit.mat("b_dish_age", Color(0.62, 0.64, 0.66), 0.5, 0.3), 18, 1.0, Vector3(55, 0, 0))
			_antenna(n, Vector3(-w * 0.35, 7.2, -d * 0.3), 3.5)
			Kit.omni(n, Vector3(0, 3.0, d * 0.5), Color(0.45, 0.7, 1.0), 2.5, 12.0)
		"hangar":
			Kit.box(n, Vector3(w, 0.3, d), Vector3(0, 0.08, 0), _slab())
			var arch: MeshInstance3D = Kit.cyl(n, d * 0.48, w - 1.0, Vector3(0, 0, -0.3), _steel(), 18, 1.0, Vector3(0, 0, 90))
			arch.scale = Vector3(1.0, 1.0, 0.85)
			Kit.box(n, Vector3(w - 1.0, d * 0.4, 0.3), Vector3(0, d * 0.2, d * 0.5 - 0.5), _dark())
			Kit.box(n, Vector3(w - 0.8, 0.4, 0.4), Vector3(0, d * 0.42, d * 0.5 - 0.4), _yellow())
			Kit.box(n, Vector3(1.0, 0.06, d * 0.5), Vector3(0, 0.25, d * 0.75), _yellow())
			_flag(n, Vector3(w * 0.5 - 0.6, 0, d * 0.5 - 0.6), 6.0, _blue())
			Kit.omni(n, Vector3(0, 2.5, d * 0.5 + 1.0), Color(1.0, 0.9, 0.7), 2.0, 10.0)
		"shipyard":
			Kit.box(n, Vector3(w, 0.4, d), Vector3(0, 0.1, 0), _slab())
			Kit.box(n, Vector3(w - 4.0, 1.4, d - 2.0), Vector3(0, -0.2, 0), _dark())
			for sx: float in [-1.0, 1.0]:
				for i: int in 4:
					var gz: float = -d * 0.5 + 2.0 + float(i) * (d - 4.0) / 3.0
					Kit.box(n, Vector3(0.6, 9.0, 0.6), Vector3(sx * (w * 0.5 - 1.2), 4.5, gz), _steel())
				Kit.box(n, Vector3(0.7, 0.7, d - 2.0), Vector3(sx * (w * 0.5 - 1.2), 9.0, 0), _yellow())
			for i: int in 4:
				var gz2: float = -d * 0.5 + 2.0 + float(i) * (d - 4.0) / 3.0
				Kit.box(n, Vector3(w - 2.0, 0.5, 0.5), Vector3(0, 9.2, gz2), _steel())
			Kit.box(n, Vector3(1.2, 1.2, 1.2), Vector3(-w * 0.2, 8.0, 0.5), _yellow())
			Kit.cyl(n, 0.05, 6.0, Vector3(-w * 0.2, 5.0, 0.5), _dark(), 4)
			Kit.omni(n, Vector3(0, 6.0, 0), Color(0.55, 0.8, 1.0), 3.0, 16.0)
		"odb":
			Kit.cyl(n, 2.6, 0.4, Vector3(0, 0.15, 0), _conc(), 12)
			Kit.box(n, Vector3(3.2, 1.6, 3.2), Vector3(0, 1.0, 0), _olive_dk())
			var ot: Node3D = Node3D.new()
			ot.name = "turret"
			ot.position = Vector3(0, 2.0, 0)
			n.add_child(ot)
			Kit.box(ot, Vector3(2.0, 1.0, 2.2), Vector3(0, 0.4, 0), _olive())
			for sx2: float in [-0.55, 0.55]:
				Kit.box(ot, Vector3(0.7, 0.7, 3.2), Vector3(sx2, 1.4, 0.4), _steel(), Vector3(-55, 0, 0))
				Kit.sphere(ot, 0.22, Vector3(sx2, 2.7, 1.3), _screen())
			_antenna(n, Vector3(1.6, 1.8, -1.6), 2.5)
		"sky_cannon":
			Kit.pyramid(n, w, 1.8, d, Vector3(0, 0.9, 0), _gstone(), 0.55)
			Kit.cyl(n, 0.9, 2.2, Vector3(0, 2.6, 0), _gdark(), 10)
			var st: Node3D = Node3D.new()
			st.name = "turret"
			st.position = Vector3(0, 3.6, 0)
			n.add_child(st)
			Kit.sphere(st, 0.9, Vector3(0, 0.3, 0), _gold(), Vector3(1, 0.8, 1))
			Kit.cyl(st, 0.28, 3.6, Vector3(0, 1.6, 0.8), _gold(), 8, 0.6, Vector3(-55, 0, 0))
			Kit.sphere(st, 0.32, Vector3(0, 3.0, 1.8), _plasma())
			_brazier(n, Vector3(w * 0.4, 0.9, d * 0.4))
		"naq_mine":
			# steel headframe over a shaft, ore carts of glowing crystal, a conveyor and a generator
			Kit.box(n, Vector3(w - 0.3, 0.25, d - 0.3), Vector3(0, 0.05, 0), _slab())
			Kit.box(n, Vector3(1.6, 0.2, 1.6), Vector3(-0.5, 0.25, -0.4), _dark())
			for sx: float in [-1.2, 0.2]:
				for sz: float in [-1.1, 0.3]:
					Kit.cyl(n, 0.1, 6.6, Vector3(sx, 3.3, sz), _steel(), 6, 1.0, Vector3(sz * 3.0, 0, -sx * 3.0))
			Kit.box(n, Vector3(1.8, 0.25, 1.8), Vector3(-0.5, 6.6, -0.4), _steel())
			Kit.cyl(n, 0.55, 0.3, Vector3(-0.5, 7.0, -0.4), _yellow(), 12, 1.0, Vector3(90, 0, 0))
			Kit.box(n, Vector3(0.5, 0.25, 2.6), Vector3(0.9, 1.1, 0.6), _steel(), Vector3(-22, 0, 0))
			for i: int in 2:
				var cx: float = 0.6 + float(i) * 0.9
				Kit.box(n, Vector3(0.7, 0.45, 0.9), Vector3(cx, 0.5, 1.3), _olive_dk())
				Kit.sphere(n, 0.28, Vector3(cx, 0.85, 1.3), _naq(), Vector3(1.0, 0.7, 1.0))
			Kit.box(n, Vector3(0.9, 1.0, 0.8), Vector3(1.0, 0.6, -1.0), _olive())
			Kit.omni(n, Vector3(0.8, 1.4, 1.2), Color(0.3, 1.0, 0.75), 1.2, 6.0)
			_flag(n, Vector3(-1.3, 0, 1.3), 3.2, _blue())
		"goauld_mine":
			# stone pit with a gold derrick and crystal baskets
			Kit.box(n, Vector3(w - 0.3, 0.3, d - 0.3), Vector3(0, 0.05, 0), _gdark())
			Kit.box(n, Vector3(1.6, 0.4, 1.6), Vector3(0, 0.25, 0), _dark())
			for a: float in [0.0, 120.0, 240.0]:
				var dv: Vector3 = Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * 1.1
				Kit.cyl(n, 0.12, 4.4, dv + Vector3(0, 2.0, 0), _gold(), 6, 0.6, Vector3(dv.z * 14.0, 0, -dv.x * 14.0))
			Kit.sphere(n, 0.35, Vector3(0, 4.2, 0), _gold())
			for i: int in 3:
				var bp: Vector3 = Vector3(-1.2 + float(i) * 1.2, 0.5, d * 0.5 - 0.7)
				Kit.cyl(n, 0.35, 0.5, bp, _wood(), 8, 0.8)
				Kit.sphere(n, 0.22, bp + Vector3(0, 0.35, 0), _naq())
			_brazier(n, Vector3(-w * 0.4, 0.9, -d * 0.4))
			Kit.omni(n, Vector3(0, 1.2, 1.0), Color(0.3, 1.0, 0.75), 1.0, 5.0)
		_:
			Kit.box(n, Vector3(w - 0.4, 3.0, d - 0.4), Vector3(0, 1.5, 0), _conc())
	set_level(n, type, 1)
	return n

static func _lv(n: Node3D, lv: int) -> Node3D:
	var g: Node3D = Node3D.new()
	g.name = "L%d" % lv
	n.add_child(g)
	return g

## Show the extra props of production levels 2 and 3.
static func set_level(vis: Node3D, _type: String, level: int) -> void:
	for lv: int in [2, 3]:
		var g: Node3D = vis.get_node_or_null("L%d" % lv)
		if g != null:
			g.visible = level >= lv

static func scaffold(size: Vector2i, h: float) -> Node3D:
	var n: Node3D = Node3D.new()
	n.name = "Scaffold"
	var w: float = float(size.x) * 2.0
	var d: float = float(size.y) * 2.0
	var hh: float = minf(h, 7.0)
	var m: Material = _wood()
	for sx: float in [-w * 0.5 + 0.15, w * 0.5 - 0.15]:
		for sz: float in [-d * 0.5 + 0.15, d * 0.5 - 0.15]:
			Kit.cyl(n, 0.09, hh, Vector3(sx, hh * 0.5, sz), m, 5)
	var levels: int = maxi(1, int(hh / 2.2))
	for l: int in levels:
		var y: float = (float(l) + 1.0) * hh / float(levels)
		Kit.box(n, Vector3(w, 0.1, 0.12), Vector3(0, y, -d * 0.5 + 0.15), m)
		Kit.box(n, Vector3(w, 0.1, 0.12), Vector3(0, y, d * 0.5 - 0.15), m)
		Kit.box(n, Vector3(0.12, 0.1, d), Vector3(-w * 0.5 + 0.15, y, 0), m)
		Kit.box(n, Vector3(0.12, 0.1, d), Vector3(w * 0.5 - 0.15, y, 0), m)
	Kit.box(n, Vector3(w - 0.2, 0.12, d - 0.2), Vector3(0, 0.08, 0), Kit.mat("b_foundation", Color(0.45, 0.42, 0.38), 0.95))
	Kit.no_shadow(n)
	return n

static func aim(vis: Node3D, dir: Vector3) -> void:
	var t: Node3D = vis.get_node_or_null("turret")
	if t != null:
		t.rotation.y = atan2(dir.x, dir.z)

# ------------------------------------------------------------------ age tiers

## Per-age dressing on top of the base model: Tau'ri gain antennas, armour plating, dishes and
## naquadah lighting; Goa'uld gain gold bands, obelisks and a burning capstone. Rebuilt on age change.
static func set_age(vis: Node3D, type: String, faction: String, size: Vector2i, h: float, age: int) -> void:
	var old: Node = vis.get_node_or_null("AgeDress")
	if old != null:
		vis.remove_child(old)
		old.queue_free()
	if age <= 1 or type in ["mg_nest", "staff_cannon", "plasma_turret", "nagada_gate", "odb", "sky_cannon", "shipyard", "hangar"]:
		return
	var n: Node3D = Node3D.new()
	n.name = "AgeDress"
	vis.add_child(n)
	var w: float = float(size.x) * 2.0
	var d: float = float(size.y) * 2.0
	var top: float = maxf(h - 0.2, 2.0)
	var big: bool = type == "sgc_command" or type == "palace"
	if faction == "tauri":
		# II: comms mast and a floodlight
		_antenna(n, Vector3(-w * 0.5 + 0.8, 0.0, -d * 0.5 + 0.8), top + 2.6)
		Kit.box(n, Vector3(0.5, 0.3, 0.3), Vector3(w * 0.5 - 0.7, top * 0.75, d * 0.5 - 0.1), _dark(), Vector3(-25, 0, 0))
		Kit.box(n, Vector3(0.4, 0.2, 0.05), Vector3(w * 0.5 - 0.7, top * 0.75 - 0.05, d * 0.5 + 0.06), _window(), Vector3(-25, 0, 0))
		if big:
			_antenna(n, Vector3(w * 0.5 - 0.8, top, d * 0.5 - 1.2), 2.4)
		if age >= 3:
			# III: armour plates along the flanks and a rooftop dish
			for sx: float in [-1.0, 1.0]:
				Kit.box(n, Vector3(0.18, top * 0.45, d * 0.8), Vector3(sx * (w * 0.5 - 0.15), top * 0.25, 0), _steel())
				Kit.box(n, Vector3(0.22, 0.12, d * 0.82), Vector3(sx * (w * 0.5 - 0.13), top * 0.48, 0), _yellow())
			var dish: Material = Kit.mat("b_dish_age", Color(0.5, 0.53, 0.56), 0.55, 0.5)
			Kit.cyl(n, 0.12, 0.8, Vector3(w * 0.15, top + 0.4, -d * 0.2), _dark(), 6)
			Kit.cyl(n, 0.9 if big else 0.65, 0.12, Vector3(w * 0.15, top + 0.95, -d * 0.2), dish, 16, 0.35, Vector3(55, 30, 0))
		if age >= 4:
			# IV: naquadah power, blue light strips and a radar dome
			var naq: Material = Kit.mat("b_naqlight", Color(0.3, 0.9, 1.0), 0.3, 0.0, Color(0.3, 0.85, 1.0), 1.6)
			Kit.box(n, Vector3(w * 0.7, 0.08, 0.08), Vector3(0, 0.35, d * 0.5 + 0.02), naq)
			Kit.box(n, Vector3(0.08, 0.08, d * 0.7), Vector3(-w * 0.5 - 0.02, 0.35, 0), naq)
			Kit.sphere(n, 1.1 if big else 0.6, Vector3(-w * 0.2, top + 0.3, d * 0.1), Kit.mat("b_dome", Color(0.62, 0.64, 0.66), 0.6, 0.1), Vector3(1, 0.7, 1))
			Kit.omni(n, Vector3(0, top + 0.6, d * 0.5 + 0.6), Color(0.35, 0.85, 1.0), 1.2, 7.0)
	else:
		# II: gold band under the roof line
		# (a base trim: many Goa'uld buildings are sloped, so anything higher would float)
		var gold: Material = _gold()
		Kit.box(n, Vector3(w * 0.98, 0.25, 0.14), Vector3(0, 0.3, d * 0.49), gold)
		Kit.box(n, Vector3(w * 0.98, 0.25, 0.14), Vector3(0, 0.3, -d * 0.49), gold)
		Kit.box(n, Vector3(0.14, 0.25, d * 0.98), Vector3(w * 0.49, 0.3, 0), gold)
		Kit.box(n, Vector3(0.14, 0.25, d * 0.98), Vector3(-w * 0.49, 0.3, 0), gold)
		if age >= 3:
			# III: obelisks flank the entrance
			var oh: float = 4.5 if big else 3.0
			for sx2: float in [-1.0, 1.0]:
				var p: Vector3 = Vector3(sx2 * (w * 0.5 + 0.2), 0, d * 0.5 + 0.4)
				Kit.box(n, Vector3(0.9, 0.3, 0.9), p + Vector3(0, 0.15, 0), _gdark())
				Kit.cyl(n, 0.42, oh, p + Vector3(0, 0.3 + oh * 0.5, 0), _gstone(), 4, 0.55, Vector3(0, 45, 0))
				Kit.pyramid(n, 0.5, 0.6, 0.5, p + Vector3(0, 0.3 + oh, 0), gold)
		if age >= 4:
			# IV: a gold capstone with a brazier glow
			Kit.pyramid(n, w * 0.35, w * 0.25, d * 0.35, Vector3(0, top, 0), gold)
			Kit.sphere(n, 0.35, Vector3(0, top + w * 0.25 + 0.35, 0), _plasma())
			Kit.omni(n, Vector3(0, top + w * 0.25 + 0.6, 0), Color(1.0, 0.6, 0.2), 1.6, 9.0)
	Kit.no_shadow(n)
