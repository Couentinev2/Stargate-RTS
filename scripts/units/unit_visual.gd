class_name UnitVisual
extends Node3D
## Unit models. Infantry use realistic-proportion CC0 Quaternius characters (see QRig): a modular outfit
## recoloured per faction by the outfit shader, real head and hands, the Universal Animation Library,
## and sculpted, class-specific gear skinned to the same bones.
## Vehicles and gliders are procedural.

const Wardrobe = preload("res://scripts/units/expedition_gear.gd")
const Officers = preload("res://scripts/units/hero_gear.gd")
const Probe = preload("res://scripts/units/expedition_probe.gd")
const GateSite = preload("res://scripts/world/gate_site.gd")
const Interior = preload("res://scripts/world/sgc_interior.gd")

## World scale of the 1.82 m characters: a little over life size so they read at RTS distance.
const Q_SCALE: float = 1.25
## Native ground speed of the walk / jog cycles at scale 1 (m/s), used to sync leg speed with movement.
const WALK_NATIVE: float = 1.35
const RUN_NATIVE: float = 3.1
## Right-hand pose of Pistol_Aim_Neutral in model space: weapons are mounted so they point straight ahead in it.
const AIM_HAND: Basis = Basis(Vector3(-0.998798, -0.038346, 0.030537), Vector3(0.022329, 0.198663, 0.979813), Vector3(-0.043639, 0.979317, -0.197568))

const OLIVE: Dictionary = {"cloth_a": Color(0.34, 0.35, 0.24), "cloth_b": Color(0.25, 0.27, 0.18), "leather": Color(0.08, 0.075, 0.07), "metal": Color(0.26, 0.27, 0.28)}
const PALETTES: Dictionary = {
	"sgc": OLIVE,
	"sgc_lead": {"cloth_a": Color("4d6770"), "cloth_b": Color("2a3843"), "leather": Color("292732"), "metal": Color("a27f4c")},
	"sgc_scholar": {"cloth_a": Color("bda47a"), "cloth_b": Color("715c47"), "leather": Color("653f2a"), "metal": Color("594537")},
	"sgc_medic": {"cloth_a": Color("648d8d"), "cloth_b": Color("3c5555"), "leather": Color("2d3642"), "metal": Color("648893")},
	"sgc_scout": {"cloth_a": Color("596e7d"), "cloth_b": Color("253641"), "leather": Color("162633"), "metal": Color("375265")},
	"sgc_digs": {"cloth_a": Color("867a5d"), "cloth_b": Color("3f4836"), "leather": Color("4a3126"), "metal": Color("715c47")},
	"sg_general": {"cloth_a": Color("313d56"), "cloth_b": Color("1f2b3d"), "leather": Color("212632"), "metal": Color("3a4154")},
	"sgc_vet": {"cloth_a": Color(0.42, 0.4, 0.3), "cloth_b": Color(0.3, 0.31, 0.21), "leather": Color(0.08, 0.075, 0.07), "metal": Color(0.26, 0.27, 0.28)},
	"sgc_sf": {"cloth_a": Color(0.22, 0.23, 0.22), "cloth_b": Color(0.14, 0.15, 0.15), "leather": Color(0.06, 0.06, 0.06), "metal": Color(0.2, 0.21, 0.22)},
	"sgc_eng": {"cloth_a": Color(0.42, 0.44, 0.34), "cloth_b": Color(0.3, 0.33, 0.24), "leather": Color(0.25, 0.2, 0.12), "metal": Color(0.4, 0.4, 0.4)},
	"sgc_heavy": {"cloth_a": Color(0.3, 0.31, 0.21), "cloth_b": Color(0.2, 0.22, 0.15), "leather": Color(0.07, 0.07, 0.06), "metal": Color(0.22, 0.23, 0.24)},
	"jaffa": {"cloth_a": Color(0.24, 0.19, 0.14), "cloth_b": Color(0.14, 0.11, 0.09), "leather": Color(0.3, 0.2, 0.11), "metal": Color(0.58, 0.58, 0.6), "metallic": 0.85},
	"jaffa_vet": {"cloth_a": Color(0.3, 0.24, 0.17), "cloth_b": Color(0.19, 0.15, 0.11), "leather": Color(0.36, 0.25, 0.13), "metal": Color(0.66, 0.6, 0.48), "metallic": 0.85},
	"jaffa_elite": {"cloth_a": Color(0.18, 0.15, 0.13), "cloth_b": Color(0.1, 0.09, 0.08), "leather": Color(0.42, 0.3, 0.12), "metal": Color(0.8, 0.64, 0.3), "metallic": 0.9},
	"serpent": {"cloth_a": Color(0.14, 0.13, 0.13), "cloth_b": Color(0.08, 0.08, 0.08), "leather": Color(0.3, 0.22, 0.1), "metal": Color(0.75, 0.6, 0.28), "metallic": 0.9},
	"abydos": {"cloth_a": Color(0.78, 0.7, 0.55), "cloth_b": Color(0.62, 0.54, 0.4), "leather": Color(0.5, 0.36, 0.2), "metal": Color(0.5, 0.45, 0.35), "leather_as_cloth": 0.6, "metallic": 0.2},
	"robe": {"cloth_a": Color(0.74, 0.64, 0.48), "cloth_b": Color(0.56, 0.46, 0.32), "leather": Color(0.66, 0.56, 0.42), "metal": Color(0.55, 0.45, 0.3), "leather_as_cloth": 1.0, "metallic": 0.2},
	"robe_b": {"cloth_a": Color(0.6, 0.44, 0.3), "cloth_b": Color(0.42, 0.3, 0.2), "leather": Color(0.56, 0.42, 0.28), "metal": Color(0.55, 0.45, 0.3), "leather_as_cloth": 1.0, "metallic": 0.2},
	"slave": {"cloth_a": Color(0.55, 0.48, 0.38), "cloth_b": Color(0.38, 0.32, 0.25), "leather": Color(0.45, 0.38, 0.3), "metal": Color(0.4, 0.36, 0.3), "leather_as_cloth": 1.0, "metallic": 0.1},
	"slave_b": {"cloth_a": Color(0.45, 0.4, 0.33), "cloth_b": Color(0.3, 0.26, 0.21), "leather": Color(0.36, 0.3, 0.24), "metal": Color(0.4, 0.36, 0.3), "leather_as_cloth": 1.0, "metallic": 0.1},
}

## type -> rig config. outfit/hair/beard pick the QRig template, pal the outfit palette, gear = procedural attachments.
const RIG: Dictionary = {
	"sg_lead": {"outfit": "field", "hair": "Hair_Buzzed", "hair_colour": Color("753621"), "pal": "sgc_lead", "tone": "light", "h": 1.015, "gear": ["rifle"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"sg_scholar": {"outfit": "field", "hair": "Hair_SimpleParted", "beard": true, "pal": "sgc_scholar", "tone": "tan", "h": 1.05, "gear": ["pistol"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "work": "Fixing_Kneeling", "idle": "Idle"},
	"sg_medic": {"outfit": "field", "hair": "Hair_Buzzed", "pal": "sgc_medic", "tone": "dark", "h": .99, "gear": ["pistol"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "work": "Fixing_Kneeling", "idle": "Idle"},
	"sg_scout": {"outfit": "field", "hair": "Hair_SimpleParted", "hair_colour": Color("221d1e"), "pal": "sgc_scout", "tone": "light", "h": 1.045, "gear": ["rifle"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"archaeologist": {"outfit": "field", "hair": "Hair_Buzzed", "pal": "sgc_digs", "tone": "tan", "h": .98, "gear": ["pistol"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "work": "Fixing_Kneeling", "idle": "Idle"},
	"sg_general": {"outfit": "field", "hair": "Hair_SimpleParted", "hair_colour": Color("bfb4ac"), "pal": "sg_general", "tone": "light", "h": 1.01, "gear": [], "fire": "", "aim": "", "idle": "Idle"},
	"engineer": {"outfit": "field", "hair": "Hair_Buzzed", "pal": "sgc_eng", "tone": "light", "h": 1.0, "gear": ["pistol"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "work": "Fixing_Kneeling", "idle": "Idle"},
	"rifleman": {"outfit": "field", "hair": "Hair_Buzzed", "pal": "sgc", "tone": "light", "h": 1.0, "gear": ["rifle"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"heavy": {"outfit": "field", "hair": "Hair_Buzzed", "pal": "sgc_heavy", "tone": "dark", "h": 1.06, "gear": ["mg"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"missile": {"outfit": "field", "hair": "Hair_Buzzed", "pal": "sgc", "tone": "light", "h": 1.0, "gear": ["launcher"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"slave": {"outfit": "peasant", "hair": "", "pal": "slave", "tone": "tan", "h": 0.96, "gear": [], "fire": "", "aim": "", "work": "Fixing_Kneeling", "idle": "Idle"},
	"militia": {"outfit": "ranger_hood", "hair": "", "pal": "abydos", "tone": "tan", "h": 0.98, "gear": ["spear"], "fire": "Pistol_Shoot", "aim": "Sword_Idle", "idle": "Sword_Idle"},
	"civilian": {"outfit": "peasant", "hair": "Hair_SimpleParted", "beard": true, "pal": "robe", "tone": "tan", "h": 0.96, "gear": [], "fire": "", "aim": "", "work": "Interact", "idle": "Idle"},
	"jaffa": {"outfit": "field", "hair": "", "pal": "jaffa", "tone": "dark", "h": 1.04, "gear": ["staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"free_jaffa": {"outfit": "field", "hair": "", "beard": true, "pal": "jaffa_vet", "tone": "dark", "h": 1.04, "gear": ["staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"horus_guard": {"outfit": "field", "hair": "", "pal": "jaffa_elite", "tone": "dark", "h": 1.08, "gear": ["staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"serpent": {"outfit": "field", "hair": "", "pal": "serpent", "tone": "dark", "h": 1.1, "gear": ["staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
}

static var _cam_frame: int = -1
static var _cam_pos: Vector3 = Vector3.ZERO

var body: Node3D
var weapon: Node3D
var flash: MeshInstance3D
var carry: MeshInstance3D
var humanoid: bool = true
var wheels: Array = []
var _hit: float = 0.0
var _work: float = 0.0
var _flash_t: float = 0.0
var _combat_t: float = 0.0
var _shot_t: float = 0.0
var _dead: bool = false
var _base_scale: float = 1.35
var _type: String = ""
var _cfg: Dictionary = {}
var _faction: String = ""
var _tier: int = 1
var _model: Node3D
var _sk: Skeleton3D
var _ap: AnimationPlayer
var _cur_anim: String = ""
var _last_gp: Vector3 = Vector3.INF
var _vel: float = 0.0
var _gear_root: Array = []
var _atts: Dictionary = {}
var _anim_acc: float = 0.0
var _impact_clip: Animation
var _impact_bones: Array = []
var _impact_side := false
var _cadence := 1.

func build(type: String, faction: String) -> void:
	_type = type
	_faction = faction
	body = Node3D.new()
	add_child(body)
	match type:
		"glider": _build_glider()
		"x302", "alkesh": _build_craft(type)
		"malp": _build_malp()
		_: _build_rigged(type)
	scale = Vector3.ONE * _base_scale
	set_process(false)

func _pivot(parent: Node3D, p: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = p
	parent.add_child(n)
	return n

# ------------------------------------------------------------------ rigged characters

func _build_rigged(type: String) -> void:
	_cfg = RIG.get(type, RIG["rifleman"])
	_base_scale = Q_SCALE * float(_cfg["h"])
	_model = QRig.instance({"outfit": _cfg["outfit"], "hair": _cfg.get("hair", ""), "beard": _cfg.get("beard", false), "profile": type if type in Officers.ROLES else ""})
	body.add_child(_model)
	# The source animation library's boot soles sit just below y=0 in the ready pose.
	_model.position.y = 0.043
	_sk = _model.get_node("Armature/Skeleton3D")
	_ap = _model.get_node("AnimationPlayer")
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_cadence = .94+.12*float(get_instance_id()%37)/36.
	_impact_side = get_instance_id()%2==0
	_apply_pal(str(_cfg["pal"]))
	_rebuild_gear()
	_play(str(_cfg["idle"]), 0.0)
	_ap.advance(randf() * 1.5)

func _apply_pal(pal: String) -> void:
	var tex: String = "Peasant" if str(_cfg["outfit"]) == "peasant" else "Ranger"
	var hair: Color = Color(0.2, 0.14, 0.09) if str(_cfg.get("tone", "light")) == "light" else Color(0.08, 0.07, 0.06)
	QRig.dress(_model, tex, pal, PALETTES.get(pal, OLIVE), str(_cfg.get("tone", "light")), _cfg.get("hair_colour",hair))

## A gear frame on a bone: its axes are the model's (x right, y up, z forward) when the bone is at rest,
## so gear is modelled in metres in model space, relative to the bone's origin.
func _att(bone: String) -> Node3D:
	if _atts.has(bone):
		return _atts[bone]
	var ba: BoneAttachment3D = BoneAttachment3D.new()
	ba.bone_name = bone
	_sk.add_child(ba)
	var f: Node3D = Node3D.new()
	f.basis = _sk.get_bone_global_rest(_sk.find_bone(bone)).basis.inverse()
	ba.add_child(f)
	_atts[bone] = f
	_gear_root.append(ba)
	return f

## Weapon mount in the right hand: +Z is the muzzle, pointing straight ahead in the aim pose.
func _hand() -> Node3D:
	if _atts.has("_weapon"):
		return _atts["_weapon"]
	var ba: BoneAttachment3D = BoneAttachment3D.new()
	ba.bone_name = "hand_r"
	_sk.add_child(ba)
	var n: Node3D = Node3D.new()
	var inv: Basis = AIM_HAND.orthonormalized().inverse()
	n.transform = Transform3D(inv, inv * Vector3(0.0, -0.02, 0.07))
	ba.add_child(n)
	_atts["_weapon"] = n
	_gear_root.append(ba)
	return n

## Swap the look for a unit-line tier (1-3): new palette and extra gear.
func set_tier(tier: int) -> void:
	if _sk == null or tier == _tier:
		return
	_tier = tier
	var variants: Dictionary = {
		"rifleman": ["sgc", "sgc_vet", "sgc_sf"], "engineer": ["sgc_eng", "sgc_vet", "sgc_sf"],
		"heavy": ["sgc_heavy", "sgc_heavy", "sgc_sf"], "missile": ["sgc", "sgc_vet", "sgc_sf"],
		"slave": ["slave", "slave_b", "slave_b"], "jaffa": ["jaffa", "jaffa_vet", "jaffa_elite"], "horus_guard": ["jaffa_elite", "jaffa_elite", "jaffa_elite"], "free_jaffa": ["jaffa_vet", "jaffa_elite", "jaffa_elite"],
		"serpent": ["serpent", "serpent", "jaffa_elite"]}
	if variants.has(_type):
		_apply_pal(str(variants[_type][clampi(tier - 1, 0, 2)]))
	_rebuild_gear()

## Build the unit's gear on bone frames, then bake every static piece into one skinned mesh.
## Hundreds of bone-attached pieces were the main CPU cost of a big battle; one mesh per unit is cheap.
func _rebuild_gear() -> void:
	for ba: Node in _gear_root:
		ba.free()
	_gear_root.clear()
	_atts.clear()
	if _gear_mi != null:
		_gear_mi.free()
		_gear_mi = null
	weapon = null
	flash = null
	var key := "%s|%d" % [_type, _tier]
	if _gear_cache.has(key):
		# Reuse the complete kit. Building hundreds of temporary meshes per recruit
		# would otherwise stall the simulation while deploying a squad.
		var ms: Array = _gear_cache[key]
		weapon = _hand()
		flash = MeshInstance3D.new()
		flash.mesh = ms[2]
		flash.material_override = ms[3]
		flash.transform = ms[4]
		weapon.add_child(flash)
	else:
		if _type in Officers.ROLES:
			Officers.dress(_att,_type)
		else:
			Wardrobe.outfit(_att, _type, _tier)
		_build_gear(_cfg["gear"])
	if weapon == null:
		weapon = _hand()
	if flash == null:
		flash = Kit.sphere(weapon, 0.08, Vector3(0, 0.03, 0.5), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carry = Kit.box(_att("spine_03"), Vector3(0.34, 0.28, 0.22), Vector3(0, -0.02, -0.39), Kit.mat("u_carry", Color(0.75, 0.6, 0.3), 0.8))
	carry.visible = false
	carry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bake_gear(key)

static var _gear_cache: Dictionary = {}
var _gear_mi: MeshInstance3D
# A single palm attachment switches from a brush or reader to the regular
# combat prop. The models for both poses share the squad's baked mesh cache.
var _palm: MeshInstance3D
var _tool_mesh: Mesh
var _combat_mesh: Mesh

func _bake_gear(key: String) -> void:
	var pieces: Array = []
	var palm: Array = []
	var specialist:=_type in ["sg_scholar","archaeologist","sg_medic"]
	for bone: String in ([] if _gear_cache.has(key) else _atts.keys()):
		var f: Node3D = _atts[bone]
		for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
			if mi != flash and mi != carry:
				if specialist and f==weapon: palm.append([bone,f,mi])
				else: pieces.append([bone, f, mi])
	if not pieces.is_empty():
		_gear_cache[key] = _merge_gear(pieces) + [flash.mesh, flash.material_override, flash.transform]
		if not palm.is_empty():
			_gear_cache[key].append(_merge_gear(palm,false)[0])
			for piece: Array in palm:
				(piece[2] as Node).free()
			palm.clear()
			Officers.instrument(weapon,_type)
			for tool in weapon.find_children("*","MeshInstance3D",true,false):
				if tool!=flash: palm.append(["_weapon",weapon,tool])
			_gear_cache[key].append(_merge_gear(palm,false)[0])
			for piece: Array in palm:
				(piece[2] as Node).free()
	var ms: Array = _gear_cache[key]
	if specialist:
		_palm=MeshInstance3D.new()
		_palm.name="FieldTool"
		weapon.add_child(_palm)
		_combat_mesh=ms[5]
		_tool_mesh=ms[6]
		_palm.mesh=_tool_mesh
		_palm.visible=false
	_gear_mi = MeshInstance3D.new()
	_gear_mi.name = "Gear"
	_gear_mi.mesh = ms[0]
	_gear_mi.skin = ms[1]
	_sk.add_child(_gear_mi)
	_gear_mi.skeleton = NodePath("..")
	for pc: Array in pieces:
		(pc[2] as Node).free()
	# keep only the frames something still hangs from (weapon mount with its flash, the carry crate)
	for bone2: String in _atts.keys():
		var f2: Node3D = _atts[bone2]
		if f2.get_child_count() == 0:
			var ba: Node = f2.get_parent()
			_gear_root.erase(ba)
			_atts.erase(bone2)
			ba.free()

static var _fabric: ShaderMaterial

static func _gear_material() -> ShaderMaterial:
	if _fabric == null:
		_fabric = ShaderMaterial.new()
		_fabric.shader = preload("res://shaders/field_gear.gdshader")
		_fabric.set_shader_parameter("dust", Kit.tex("volcanic_rock", "albedo"))
		_fabric.set_shader_parameter("weave", Kit.tex("canvas", "albedo"))
		_fabric.set_shader_parameter("scuffs", Kit.tex("metal_plates", "albedo"))
	return _fabric

## Typed vertex buffers avoid repeatedly copying packed arrays out of a dictionary while baking.
class GearSurface:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()

	func add_piece(a: Array, t: Transform3D, nb: Basis, col: Color, textured: bool, bind_idx: int) -> void:
		var source: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var base: int = v.size()
		var bind := PackedInt32Array([bind_idx, 0, 0, 0])
		var weight := PackedFloat32Array([1, 0, 0, 0])
		for k: int in source.size():
			var p := t * source[k]
			var normal := (nb * nn[k]).normalized() if k < nn.size() else Vector3.UP
			v.append(p)
			n.append(normal)
			uv.append(Vector2(p.x + p.z * 0.71, p.y - p.z * 0.57))
			uv2.append(Vector2(p.y + p.x * 0.69, p.z - p.x * 0.63))
			var dye := col
			if textured:
				var value := 0.94 + 0.08 * normal.y
				dye = Color(col.r * value, col.g * value, col.b * value, col.a)
			c.append(dye)
			if bind_idx >= 0:
				b.append_array(bind)
				w.append_array(weight)
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if ii.is_empty():
			for k2: int in source.size():
				i.append(base + k2)
		else:
			for x: int in ii:
				i.append(base + x)

## Pieces -> [ArrayMesh with one surface per material, Skin], each vertex rigidly bound to its bone.
func _merge_gear(pieces: Array, skinned := true) -> Array:
	var skin: Skin = Skin.new() if skinned else null
	var bind_of: Dictionary = {}
	var groups: Dictionary = {}
	var primitives: Dictionary = {}
	for pc: Array in pieces:
		var bone: String = "hand_r" if pc[0] == "_weapon" else str(pc[0])
		var f: Node3D = pc[1]
		var mi: MeshInstance3D = pc[2]
		var sections := mi.has_meta(&"sections")
		if not mi.visible or (mi.mesh == null and not sections):
			continue
		var rest := _sk.get_bone_global_rest(_sk.find_bone(bone)) if skinned else Transform3D.IDENTITY
		if skinned and not bind_of.has(bone):
			bind_of[bone] = skin.get_bind_count()
			skin.add_named_bind(bone, rest.affine_inverse())
		var t: Transform3D = Transform3D.IDENTITY
		var n: Node = mi
		while n != f:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		if skinned:
			t = rest * f.transform * t
		var nb: Basis = t.basis.inverse().transposed()
		for si: int in (1 if sections else mi.mesh.get_surface_count()):
			var src: Material = mi.material_override
			if src == null:
				src = mi.get_active_material(si)
			# The alpha channel encodes material type. Luminous details keep their own shader.
			var col: Color = Color(0.5, 0.5, 0.5)
			var mat: Material = src
			if src is BaseMaterial3D and not (src as BaseMaterial3D).emission_enabled and (src as BaseMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				var bm: BaseMaterial3D = src
				col = bm.albedo_color
				col.a = 1.0 if bm.metallic > 0.5 else 0.0
				mat = _gear_material()
			if not groups.has(mat):
				groups[mat] = GearSurface.new()
			var g: GearSurface = groups[mat]
			var arrays: Array
			if sections:
				arrays = mi.get_meta(&"sections")
			else:
				# Kit boxes and prisms share primitives. Read each mesh just once per bake.
				if not primitives.has(mi.mesh):
					var surfaces := []
					for idx: int in mi.mesh.get_surface_count():
						surfaces.append(mi.mesh.surface_get_arrays(idx))
					primitives[mi.mesh] = surfaces
				arrays = primitives[mi.mesh][si]
			g.add_piece(arrays, t, nb, col, mat == _fabric, bind_of[bone] if skinned else -1)
	var am: ArrayMesh = ArrayMesh.new()
	for mat2: Material in groups.keys():
		var g2: GearSurface = groups[mat2]
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g2.v
		arr[Mesh.ARRAY_NORMAL] = g2.n
		arr[Mesh.ARRAY_TEX_UV] = g2.uv
		arr[Mesh.ARRAY_TEX_UV2] = g2.uv2
		arr[Mesh.ARRAY_COLOR] = g2.c
		if skinned:
			arr[Mesh.ARRAY_BONES] = g2.b
			arr[Mesh.ARRAY_WEIGHTS] = g2.w
		arr[Mesh.ARRAY_INDEX] = g2.i
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat2)
	return [am, skin]

func _build_gear(gear: Array) -> void:
	var gun: Material = Kit.mat("u_gun", Color(0.06, 0.06, 0.07), 0.45, 0.6)
	var gun_m: Material = Kit.mat("u_gun_metal", Color(0.16, 0.16, 0.17), 0.35, 0.85)
	for g: String in gear:
		match g:
			"pistol":
				weapon = _hand()
				Kit.box(weapon, Vector3(0.03, 0.045, 0.17), Vector3(0, 0.03, 0.07), gun)
				Kit.box(weapon, Vector3(0.028, 0.09, 0.035), Vector3(0, -0.02, 0.0), gun)
				flash = Kit.sphere(weapon, 0.05, Vector3(0, 0.035, 0.2), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.0))
			"rifle":
				# MP5-style SMG: receiver, curved magazine, barrel shroud, fixed stock, sight
				weapon = _hand()
				Kit.box(weapon, Vector3(0.045, 0.08, 0.36), Vector3(0, 0.04, 0.1), gun)
				Kit.cyl(weapon, 0.022, 0.14, Vector3(0, 0.045, 0.34), gun_m, 8, 1.0, Vector3(90, 0, 0))
				Kit.cyl(weapon, 0.01, 0.06, Vector3(0, 0.045, 0.43), gun, 6, 1.0, Vector3(90, 0, 0))
				Kit.box(weapon, Vector3(0.03, 0.13, 0.035), Vector3(0, -0.04, 0.16), gun, Vector3(-15, 0, 0))
				Kit.box(weapon, Vector3(0.035, 0.06, 0.2), Vector3(0, 0.02, -0.17), gun)
				Kit.box(weapon, Vector3(0.03, 0.09, 0.03), Vector3(0, -0.01, -0.27), gun)
				Kit.box(weapon, Vector3(0.025, 0.025, 0.06), Vector3(0, 0.09, 0.08), gun_m)
				flash = Kit.sphere(weapon, 0.07, Vector3(0, 0.045, 0.5), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
			"mg":
				weapon = _hand()
				Kit.box(weapon, Vector3(0.07, 0.11, 0.55), Vector3(0, 0.04, 0.12), gun)
				Kit.cyl(weapon, 0.018, 0.35, Vector3(0, 0.05, 0.56), gun_m, 8, 1.0, Vector3(90, 0, 0))
				Kit.box(weapon, Vector3(0.1, 0.1, 0.12), Vector3(-0.07, -0.06, 0.1), Kit.mat("u_ammo", Color(0.3, 0.32, 0.18), 0.7))
				Kit.box(weapon, Vector3(0.05, 0.1, 0.18), Vector3(0, 0.0, -0.22), gun)
				for sx3: float in [-0.04, 0.04]:
					Kit.cyl(weapon, 0.006, 0.2, Vector3(sx3, -0.05, 0.6), gun, 4, 1.0, Vector3(30, 0, sx3 * 400.0))
				flash = Kit.sphere(weapon, 0.1, Vector3(0, 0.05, 0.78), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
			"launcher":
				weapon = _hand()
				Kit.cyl(weapon, 0.055, 1.0, Vector3(0, 0.12, 0.1), Kit.mat("u_tube", Color(0.24, 0.3, 0.18), 0.6), 12, 1.0, Vector3(90, 0, 0))
				Kit.cyl(weapon, 0.07, 0.14, Vector3(0, 0.12, 0.6), gun, 12, 1.0, Vector3(90, 0, 0))
				Kit.cyl(weapon, 0.065, 0.1, Vector3(0, 0.12, -0.38), gun, 12, 1.0, Vector3(90, 0, 0))
				Kit.box(weapon, Vector3(0.03, 0.08, 0.05), Vector3(-0.07, 0.15, 0.1), gun)
				Kit.box(weapon, Vector3(0.03, 0.09, 0.04), Vector3(0, 0.02, 0.05), gun)
				flash = Kit.sphere(weapon, 0.12, Vector3(0, 0.12, 0.72), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.0))
			"staff":
				# Goa'uld staff weapon: long dark shaft, bronze sleeves, the split serpent-head emitter
				weapon = _hand()
				var shaft: Material = Kit.mat("u_staff", Color(0.22, 0.18, 0.12), 0.4, 0.7)
				var bz: Material = Kit.mat("u_staff_head", Color(0.66, 0.5, 0.22), 0.3, 0.9)
				Kit.cyl(weapon, 0.018, 1.8, Vector3(0, 0.0, 0.25), shaft, 8, 1.0, Vector3(90, 0, 0))
				for zz: float in [-0.25, 0.3, 0.8]:
					Kit.cyl(weapon, 0.026, 0.08, Vector3(0, 0.0, zz), bz, 8, 1.0, Vector3(90, 0, 0))
				Kit.sphere(weapon, 0.05, Vector3(0, 0.0, 1.17), bz, Vector3(0.9, 0.9, 2.6))
				for sx4: float in [-0.03, 0.03]:
					Kit.box(weapon, Vector3(0.015, 0.04, 0.16), Vector3(sx4, 0.0, 1.27), bz, Vector3(0, sx4 * 300.0, 0))
				Kit.sphere(weapon, 0.035, Vector3(0, 0.0, -0.64), bz, Vector3(1, 1, 1.6))
				flash = Kit.sphere(weapon, 0.1, Vector3(0, 0.0, 1.45), Kit.unshaded("fx_muzzle_staff", Color(1.0, 0.5, 0.1), 3.5), Vector3(1, 1, 2.2))
			"spear":
				weapon = _hand()
				var wd: Material = Kit.mat("u_spear", Color(0.42, 0.3, 0.17), 0.85)
				Kit.cyl(weapon, 0.016, 1.9, Vector3(0, 0.0, 0.3), wd, 6, 1.0, Vector3(90, 0, 0))
				Kit.cyl(weapon, 0.03, 0.2, Vector3(0, 0.0, 1.32), Kit.mat("u_spear_tip", Color(0.6, 0.55, 0.45), 0.4, 0.7), 4, 0.0, Vector3(90, 0, 0))
				flash = Kit.sphere(weapon, 0.06, Vector3(0, 0.0, 1.45), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.0))

func _play(an: String, blend: float = 0.18, spd: float = 1.0) -> void:
	if an == "" or not _ap.has_animation(an):
		return
	_ap.speed_scale = spd
	if an == _cur_anim:
		return
	_cur_anim = an
	_ap.play(an, blend)

func _build_glider() -> void:
	humanoid = false
	_base_scale = 1.0
	body.add_child(ShipModels.build("glider"))
	weapon = _pivot(body, Vector3(0, -0.3, 2.0))
	flash = Kit.sphere(weapon, 0.3, Vector3(0, 0, 0.3), Kit.unshaded("fx_muzzle_staff", Color(1.0, 0.5, 0.1), 3.5), Vector3(1, 1, 2.0))
	flash.visible = false
	Kit.omni(body, Vector3(0, 0, -2.0), Color(1.0, 0.5, 0.15), 1.5, 6.0)

## X-302 and Al'kesh: shared procedural models from ShipModels.
func _build_craft(type: String) -> void:
	humanoid = false
	_base_scale = 1.0
	body.add_child(ShipModels.build(type))
	var tip: float = 2.4 if type == "x302" else 4.8
	weapon = _pivot(body, Vector3(0, -0.3, tip))
	var col: Color = Color(1.0, 0.5, 0.1) if type == "alkesh" else Color(1.0, 0.85, 0.5)
	flash = Kit.sphere(weapon, 0.3, Vector3(0, 0, 0.3), Kit.unshaded("fx_muzzle_%s" % type, col, 3.5), Vector3(1, 1, 2.0))
	flash.visible = false

static var _probe_deck: ArrayMesh
static var _probe_tyre: ArrayMesh

func _probe_mesh(build_parts: Callable) -> ArrayMesh:
	var root := Node3D.new()
	build_parts.call(root)
	var pieces := []
	for mi: Node in root.get_children():
		pieces.append(["", root, mi])
	var mesh: ArrayMesh = _merge_gear(pieces, false)[0]
	root.free()
	return mesh

func _build_malp() -> void:
	humanoid = false
	_base_scale = 1.0
	if _probe_deck == null:
		_probe_deck = _probe_mesh(Probe.chassis)
		_probe_tyre = _probe_mesh(Probe.tyre)
	var deck := MeshInstance3D.new()
	deck.mesh = _probe_deck
	body.add_child(deck)
	for i: int in 3:
		for sx: float in [-0.705, 0.705]:
			var wheel := MeshInstance3D.new()
			wheel.mesh = _probe_tyre
			wheel.rotation_degrees.z = -90
			wheel.position = Vector3(sx, 0.36, 0.79 * float(i - 1))
			body.add_child(wheel)
			wheels.append(wheel)

# ------------------------------------------------------------------ animation

func animate(dt: float, moving: bool, carrying: bool) -> void:
	if _dead:
		return
	# Only the render model rides the grated walkway. Unit position, steering and
	# all interaction distances remain in the flat simulation plane.
	var u := get_parent() as Unit
	if u != null and u.zone != null and not u.flying:
		var local := u.position - u.zone.gate_pos
		if u.zone.id == "earth":
			position.y = Interior.ramp_elevation(local)
		else:
			position.y = GateSite.elevation(local) if u.zone.gate != null else 0.0
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0 and flash != null:
			flash.visible = false
	_hit = maxf(0.0,_hit-dt)
	if not humanoid:
		var s := _base_scale*(1.+_hit*.4)
		scale = Vector3(s,s,s)
		if _type == "glider" or _type == "x302" or _type == "alkesh":
			body.rotation.z = lerpf(body.rotation.z, 0.0, dt * 3.0)
			body.position.y = sin(Time.get_ticks_msec() * 0.003 + float(get_instance_id() % 10)) * 0.25
		elif moving:
			for w: MeshInstance3D in wheels:
				w.rotate_object_local(Vector3.UP, dt * 6.0)
		return
	if carry != null:
		carry.visible = carrying
	# measured ground speed drives the gait so feet do not slide
	var gp: Vector3 = global_position
	if _last_gp != Vector3.INF and dt > 0.0:
		var d: Vector3 = gp - _last_gp
		d.y = 0.0
		_vel = lerpf(_vel, d.length() / dt, minf(1.0, dt * 10.0))
	_last_gp = gp
	_combat_t = maxf(0.0, _combat_t - dt)
	_shot_t = maxf(0.0, _shot_t - dt)
	var ms: float = _base_scale
	if moving and _vel > 0.3:
		# soldiers and Jaffa move with the weapon at the ready; workers and civilians walk normally
		var sfx: String = "_Armed" if str(_cfg["idle"]) == "Pistol_Idle" and not carrying else ""
		if _vel < 2.4:
			_play("Walk" + sfx, 0.2, clampf(_vel / (WALK_NATIVE * ms), 0.6, 1.6))
		else:
			_play("Jog_Fwd" + sfx, 0.2, clampf(_vel / (RUN_NATIVE * ms), 0.7, 1.5))
	elif _shot_t > 0.0:
		pass  # the shot one-shot is playing
	elif _work > 0.0:
		_work -= dt
		_play(str(_cfg.get("work", "Interact")), 0.2, 1.3)
	elif _combat_t > 0.0 and str(_cfg.get("aim", "")) != "":
		var aim := str(_cfg["aim"])
		_play("Pistol_Watch" if aim=="Pistol_Aim_Neutral" else aim,.16,_cadence)
	else:
		_play(str(_cfg["idle"]), .35,_cadence)
	if _palm!=null:
		var working: bool=_cur_anim==_cfg.work
		_palm.visible=working or _combat_t>0.
		if _palm.visible:
			var item:=_tool_mesh if working else _combat_mesh
			if _palm.mesh!=item: _palm.mesh=item
	# animation LOD: near the camera every frame, far away every 2nd-4th frame with the time accumulated
	_anim_acc += dt
	var f: int = Engine.get_process_frames()
	if f != _cam_frame:
		_cam_frame = f
		var c: Camera3D = get_viewport().get_camera_3d()
		_cam_pos = c.global_position if c != null else Vector3.ZERO
	var cd: float = gp.distance_to(_cam_pos)
	var every: int = 1 if cd < 32.0 else (2 if cd < 75.0 else 4)
	if every == 1 or (f + get_instance_id()) % every == 0:
		_ap.advance(_anim_acc)
		if _hit > 0. and _impact_clip!=null:
			_apply_impact()
		_anim_acc = 0.0

# Add the source clip's head and torso reaction on top of this frame's
# animated pose. Feet, arm gestures, locomotion and order timing stay intact.
func _apply_impact() -> void:
	var t := _impact_clip.length-_hit
	var weight := smoothstep(0.,.045,t)*smoothstep(0.,.14,_hit)
	for part: Array in _impact_bones:
		var offset: Quaternion = part[2]*_impact_clip.rotation_track_interpolate(part[1],t)
		var base := _sk.get_bone_pose_rotation(part[0])
		_sk.set_bone_pose_rotation(part[0],base*Quaternion.IDENTITY.slerp(offset,weight*float(part[3])))

func work(_dt: float) -> void:
	_work = 0.25

func fire() -> void:
	_combat_t = 3.0
	if _palm!=null:
		_palm.mesh=_combat_mesh
		_palm.visible=true
	if flash != null:
		flash.visible = true
		_flash_t = 0.07
	if _ap != null and str(_cfg.get("fire", "")) != "":
		_cur_anim = ""
		var action := "Sword_Attack" if _type=="militia" else str(_cfg["fire"])
		var tempo := 1.45
		if _type in ["jaffa","free_jaffa","horus_guard","serpent"]:
			tempo = 1.15
		elif _type=="heavy":
			tempo = 1.68
		elif _type=="militia":
			tempo = 2.05
		tempo *= _cadence
		var onset := .21 if _type=="militia" else .085
		_play(action,.055,tempo)
		_ap.seek(onset,true)
		_shot_t = maxf(.1,(_ap.current_animation_length-onset)/tempo-.045)

func hit() -> void:
	if not humanoid or _ap==null:
		_hit = .2
		return
	if _dead or _hit>.1:
		return
	_impact_side = not _impact_side
	_impact_clip = _ap.get_animation("Hit_Chest" if _impact_side else "Hit_Head")
	_hit = _impact_clip.length
	_impact_bones.clear()
	for name_: String in ["spine_01","spine_02","spine_03","neck_01","Head"]:
		var bone := _sk.find_bone(name_)
		if bone<0:
			continue
		var track := _impact_clip.find_track(NodePath("Armature/Skeleton3D:"+name_),Animation.TYPE_ROTATION_3D)
		if track>=0:
			var origin := _impact_clip.rotation_track_interpolate(track,0.).inverse()
			_impact_bones.append([bone,track,origin,.54 if name_=="Head" else .76])

func bank(amount: float) -> void:
	if body != null:
		body.rotation.z = amount

func die(air: bool) -> void:
	if _dead:
		return
	_dead = true
	set_process(true)
	if flash != null:
		flash.visible = false
	var tw: Tween = create_tween()
	if air:
		tw.set_parallel(true)
		tw.tween_property(self, "position:y", position.y - 9.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(self, "rotation:z", 2.5, 0.9)
		tw.tween_property(self, "scale", Vector3.ONE * 0.3, 0.9)
	elif _ap != null:
		_cur_anim = ""
		_play("Death01", 0.1, 1.0 + randf() * 0.3)
		_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		if carry != null:
			carry.visible = false
		tw.tween_interval(3.2)
		tw.tween_property(self, "position:y", position.y - 1.4, 1.0)
	else:
		var dir: float = -1.0 if randf() < 0.75 else 1.0
		tw.tween_property(self, "rotation:x", dir * PI * 0.5, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(self, "position:y", 0.22, 0.45)
		tw.tween_interval(2.8)
		tw.tween_property(self, "position:y", -1.2, 1.0)


# ------------------------------------------------------------------ veterancy chevrons

static var _chev_tex: Array = []
var _chev: Sprite3D

static func _chevron_texture(n: int) -> Texture2D:
	if _chev_tex.is_empty():
		for k: int in 4:
			var img: Image = Image.create(40, 40, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			for c: int in k:
				var y0: int = 26 - c * 10
				for x: int in range(4, 36):
					var dy: int = 8 - absi(x - 20) * 8 / 16
					for t: int in 6:
						var yy: int = y0 - dy + t
						if yy >= 0 and yy < 40:
							var edge: bool = t == 0 or t == 5 or x == 4 or x == 35
							img.set_pixel(x, yy, Color(0.15, 0.1, 0.02, 1.0) if edge else Color(1.0, 0.8, 0.25, 1.0))
			_chev_tex.append(ImageTexture.create_from_image(img))
	return _chev_tex[clampi(n, 0, 3)]

## 1-3 gold chevrons over the unit for veterancy rank.
func set_rank(r: int) -> void:
	if r <= 0:
		if _chev != null:
			_chev.visible = false
		return
	if _chev == null:
		_chev = Sprite3D.new()
		_chev.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_chev.no_depth_test = true
		_chev.shaded = false
		_chev.pixel_size = 0.0085
		_chev.render_priority = 5
		_chev.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		add_child(_chev)
	_chev.texture = _chevron_texture(r)
	_chev.position = Vector3(0, (2.75 if not (_type in ["glider", "x302", "alkesh"]) else (2.4 if _type == "alkesh" else 1.6)) / maxf(_base_scale, 0.1), 0)
	_chev.pixel_size = 0.0085 / maxf(_base_scale, 0.1)
	_chev.visible = true
