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

const Interior := preload("res://scripts/world/sgc_interior.gd")
const Expedition := preload("res://scripts/buildings/expedition_arch.gd")
const Dynasty := preload("res://scripts/buildings/dynasty_arch.gd")
const StaticDetail := preload("res://scripts/world/static_detail.gd")

static func build(type: String, faction: String, size: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.name = "Visual"
	var w := float(size.x) * 2.0
	var d := float(size.y) * 2.0
	if type == "sgc_command":
		# New campaigns draw both decks as a cutaway in SGCLayout.
		if not GameState.flags.has("sgc_visit_v1"):
			Interior.new().command(n)
	elif not Expedition.build(n, type, w, d) and not Dynasty.build(n, type, w, d):
		push_warning("Missing building model for " + type)
		Kit.box(n, Vector3(w,1,d), Vector3(0,.5,0), _slab())
	StaticDetail.batch(n)
	for key: String in ["turret", "L2", "L3"]:
		var group := n.get_node_or_null(key) as Node3D
		if group != null:
			StaticDetail.batch(group)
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
	var n := Node3D.new()
	n.name = "Scaffold"
	var x := float(size.x) - .15
	var z := float(size.y) - .15
	var hh := minf(h, 7.0)
	var levels := maxi(1, ceili(hh / 2.32))
	var alloy := Kit.mat("site_alloy", Color("#97a6a8"), .4, .55)
	var hoist := Kit.mat("site_hoist", Color("#f18c28"), .6, .3)
	var light := Kit.mat("site_light", Color("#ffd184"), .44, .1, Color("#ffa234"), 3.5)
	var corners: Array[Vector3] = [Vector3(x,0,z),Vector3(-x,0,z),Vector3(-x,0,-z),Vector3(x,0,-z)]
	for i in 4:
		var a := corners[i]
		var b := corners[(i+1)%4]
		Kit.cyl(n, .087, hh, a + Vector3.UP*hh*.5, alloy, 8)
		Kit.cyl(n, .105, .19, a + Vector3.UP*(hh+.09), light, 10)
		for level in levels:
			var y := hh*(level+1)/levels
			var angle := Quaternion(Vector3.UP,a.direction_to(b))
			Kit.cyl(n,.074,a.distance_to(b),(a+b)*.5+Vector3.UP*y,hoist,8).quaternion = angle
			Kit.cyl(n,.125,.29,a+Vector3.UP*(y-.14),hoist,8)
			for j in 2:
				var p := a.lerp(b,j*.5)+Vector3.UP*(y-hh/levels)
				var q := a.lerp(b,(j+1)*.5)+Vector3.UP*y
				Kit.cyl(n,.043,p.distance_to(q),(p+q)*.5,alloy,6).quaternion = Quaternion(Vector3.UP,p.direction_to(q))
	Kit.box(n,Vector3(x*2,.11,z*2),Vector3(0,.071,0),_slab())
	Kit.no_shadow(n)
	StaticDetail.batch(n)
	return n

static func aim(vis: Node3D, dir: Vector3) -> void:
	var t: Node3D = vis.get_node_or_null("turret")
	if t != null:
		t.rotation.y = atan2(dir.x, dir.z)

# ------------------------------------------------------------------ age tiers

## An age upgrade adds visual parts to the existing model. Production-level groups
## and rotating components never move into the disposable AgeDress node.
static func set_age(vis: Node3D, type: String, faction: String, size: Vector2i, _h: float, age: int) -> void:
	var old := vis.get_node_or_null("AgeDress")
	if old != null:
		vis.remove_child(old)
		old.queue_free()
	if age <= 1 or type in ["mg_nest", "staff_cannon", "plasma_turret", "nagada_gate", "odb", "sky_cannon", "shipyard", "hangar"]:
		return
	var n := Node3D.new()
	n.name = "AgeDress"
	vis.add_child(n)
	var w := float(size.x)*2.
	var d := float(size.y)*2.
	if type == "sgc_command":
		if not GameState.flags.has("sgc_visit_v1"):
			Interior.new().command_age(n,age)
	elif type == "jaffa_camp" or faction != "tauri":
		Dynasty.age_dress(n,type,w,d,age)
	else:
		Expedition.age_dress(n,type,w,d,age)
	Kit.no_shadow(n)
