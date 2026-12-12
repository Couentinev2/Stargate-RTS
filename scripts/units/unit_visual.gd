class_name UnitVisual
extends Node3D
## Unit models. Infantry use realistic-proportion CC0 Quaternius characters (see QRig): a modular outfit
## recoloured per faction by the outfit shader, real head and hands, the Universal Animation Library,
## and procedural Stargate-specific gear (helmets, vests, MP5s, staff weapons, Jaffa armour) on bones.
## Vehicles and gliders are procedural.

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
	"engineer": {"outfit": "ranger", "hair": "Hair_SimpleParted", "pal": "sgc_eng", "tone": "light", "h": 1.0, "gear": ["hardhat", "toolbelt", "pack", "pistol"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "work": "Fixing_Kneeling", "idle": "Idle"},
	"rifleman": {"outfit": "ranger", "hair": "Hair_Buzzed", "pal": "sgc", "tone": "light", "h": 1.0, "gear": ["helmet", "vest", "rifle", "patch", "smallpack"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"heavy": {"outfit": "ranger", "hair": "Hair_Buzzed", "pal": "sgc_heavy", "tone": "dark", "h": 1.06, "gear": ["helmet_dk", "vest_heavy", "mg", "bigpack"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"missile": {"outfit": "ranger", "hair": "Hair_Buzzed", "pal": "sgc", "tone": "light", "h": 1.0, "gear": ["bluecap", "vest", "launcher", "patch"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"slave": {"outfit": "peasant", "hair": "", "pal": "slave", "tone": "tan", "h": 0.96, "gear": ["wrap", "basket"], "fire": "", "aim": "", "work": "Fixing_Kneeling", "idle": "Idle"},
	"militia": {"outfit": "ranger_hood", "hair": "", "pal": "abydos", "tone": "tan", "h": 0.98, "gear": ["spear"], "fire": "Pistol_Shoot", "aim": "Sword_Idle", "idle": "Sword_Idle"},
	"civilian": {"outfit": "peasant", "hair": "Hair_SimpleParted", "beard": true, "pal": "robe", "tone": "tan", "h": 0.96, "gear": [], "fire": "", "aim": "", "work": "Interact", "idle": "Idle"},
	"jaffa": {"outfit": "ranger_armour", "hair": "", "pal": "jaffa", "tone": "dark", "h": 1.04, "gear": ["jaffa_mark", "cuirass", "staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"free_jaffa": {"outfit": "ranger_armour", "hair": "", "beard": true, "pal": "jaffa_vet", "tone": "dark", "h": 1.04, "gear": ["jaffa_mark", "cuirass", "staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"horus_guard": {"outfit": "ranger_armour", "hair": "", "pal": "jaffa_elite", "tone": "dark", "h": 1.08, "gear": ["horus_helm", "cuirass", "staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
	"serpent": {"outfit": "ranger_armour", "hair": "", "pal": "serpent", "tone": "dark", "h": 1.1, "gear": ["serpent_helm", "cuirass", "staff"], "fire": "Pistol_Shoot", "aim": "Pistol_Aim_Neutral", "idle": "Pistol_Idle"},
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
	_model = QRig.instance({"outfit": _cfg["outfit"], "hair": _cfg.get("hair", ""), "beard": _cfg.get("beard", false)})
	body.add_child(_model)
	_sk = _model.get_node("Armature/Skeleton3D")
	_ap = _model.get_node("AnimationPlayer")
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_apply_pal(str(_cfg["pal"]))
	_rebuild_gear()
	_play(str(_cfg["idle"]), 0.0)
	_ap.advance(randf() * 1.5)

func _apply_pal(pal: String) -> void:
	var tex: String = "Peasant" if str(_cfg["outfit"]) == "peasant" else "Ranger"
	var hair: Color = Color(0.2, 0.14, 0.09) if str(_cfg.get("tone", "light")) == "light" else Color(0.08, 0.07, 0.06)
	QRig.dress(_model, tex, pal, PALETTES.get(pal, OLIVE), str(_cfg.get("tone", "light")), hair)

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
		"rifleman": ["sgc", "sgc_vet", "sgc_sf"], "engineer": ["sgc_eng", "sgc_eng", "sgc_vet"],
		"heavy": ["sgc_heavy", "sgc_heavy", "sgc_sf"], "missile": ["sgc", "sgc_vet", "sgc_sf"],
		"slave": ["slave", "slave_b", "slave_b"], "jaffa": ["jaffa", "jaffa_vet", "jaffa_elite"], "horus_guard": ["jaffa_elite", "jaffa_elite", "jaffa_elite"], "free_jaffa": ["jaffa_vet", "jaffa_elite", "jaffa_elite"],
		"serpent": ["serpent", "serpent", "jaffa_elite"]}
	if variants.has(_type):
		_apply_pal(str(variants[_type][clampi(tier - 1, 0, 2)]))
	_rebuild_gear()

## Extra gear for veteran (2) and elite (3) tiers.
func _tier_gear(tier: int) -> void:
	var gold: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
	if tier >= 2:
		var head: Node3D = _att("Head")
		match _type:
			"rifleman", "missile":
				# goggles on the helmet
				Kit.box(head, Vector3(0.2, 0.045, 0.05), Vector3(0, 0.2, 0.13), Kit.mat("u_goggles", Color(0.05, 0.05, 0.06), 0.3, 0.4), Vector3(-30, 0, 0))
			"jaffa":
				Kit.torus(head, 0.105, 0.125, Vector3(0, 0.14, 0.0), Kit.mat("u_bronze", Color(0.62, 0.42, 0.16), 0.35, 0.9), Vector3(8, 0, 0), 24)
			"serpent":
				Kit.sphere(head, 0.03, Vector3(0, 0.38, 0.06), gold)
	if tier >= 3:
		var chest: Node3D = _att("spine_03")
		match _type:
			"rifleman", "engineer", "missile", "heavy":
				Kit.box(chest, Vector3(0.44, 0.36, 0.33), Vector3(0, -0.04, 0.0), Kit.mat("u_plate_carrier", Color(0.1, 0.11, 0.1), 0.7))
			"jaffa", "serpent":
				Kit.box(chest, Vector3(0.13, 0.1, 0.03), Vector3(0, 0.0, 0.2), gold)
				Kit.sphere(chest, 0.04, Vector3(-0.2, 0.14, 0.04), gold)
				Kit.sphere(chest, 0.04, Vector3(0.2, 0.14, 0.04), gold)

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
	_build_gear(_cfg["gear"])
	_tier_gear(_tier)
	if weapon == null:
		weapon = _hand()
	if flash == null:
		flash = Kit.sphere(weapon, 0.08, Vector3(0, 0.03, 0.5), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carry = Kit.box(_att("spine_03"), Vector3(0.34, 0.28, 0.22), Vector3(0, 0.02, -0.27), Kit.mat("u_carry", Color(0.75, 0.6, 0.3), 0.8))
	carry.visible = false
	carry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bake_gear()

static var _gear_cache: Dictionary = {}
var _gear_mi: MeshInstance3D

func _bake_gear() -> void:
	var pieces: Array = []
	for bone: String in _atts.keys():
		var f: Node3D = _atts[bone]
		for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
			if mi != flash and mi != carry:
				pieces.append([bone, f, mi])
	if pieces.is_empty():
		return
	var key: String = "%s|%d" % [_type, _tier]
	if not _gear_cache.has(key):
		_gear_cache[key] = _merge_gear(pieces)
	var ms: Array = _gear_cache[key]
	_gear_mi = MeshInstance3D.new()
	_gear_mi.name = "Gear"
	_gear_mi.mesh = ms[0]
	_gear_mi.skin = ms[1]
	_gear_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

static func _gear_vc(metal: bool) -> Material:
	var key: String = "u_gear_vc_metal" if metal else "u_gear_vc"
	var m: StandardMaterial3D = Kit.mat(key, Color.WHITE, 0.4 if metal else 0.75, 0.85 if metal else 0.05)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	return m

## Pieces -> [ArrayMesh with one surface per material, Skin], each vertex rigidly bound to its bone.
func _merge_gear(pieces: Array) -> Array:
	var skin: Skin = Skin.new()
	var bind_of: Dictionary = {}
	var groups: Dictionary = {}
	for pc: Array in pieces:
		var bone: String = "hand_r" if pc[0] == "_weapon" else str(pc[0])
		var f: Node3D = pc[1]
		var mi: MeshInstance3D = pc[2]
		if mi.mesh == null or not mi.visible:
			continue
		var bi: int = _sk.find_bone(bone)
		var rest: Transform3D = _sk.get_bone_global_rest(bi)
		if not bind_of.has(bone):
			bind_of[bone] = skin.get_bind_count()
			skin.add_named_bind(bone, rest.affine_inverse())
		var t: Transform3D = Transform3D.IDENTITY
		var n: Node = mi
		while n != f:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		t = rest * f.transform * t
		var nb: Basis = t.basis.inverse().transposed()
		for si: int in mi.mesh.get_surface_count():
			var src: Material = mi.material_override
			if src == null:
				src = mi.get_active_material(si)
			# flat colours share one vertex-coloured material (matte or metal); glowing parts keep theirs
			var col: Color = Color(0.5, 0.5, 0.5)
			var mat: Material = src
			if src is BaseMaterial3D and not (src as BaseMaterial3D).emission_enabled and (src as BaseMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				var bm: BaseMaterial3D = src
				col = bm.albedo_color
				if bm.albedo_texture != null:
					col = col * Color(0.62, 0.6, 0.55)
				mat = _gear_vc(bm.metallic > 0.5)
			if not groups.has(mat):
				groups[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
			var g: Dictionary = groups[mat]
			var a: Array = mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var base: int = (g["v"] as PackedVector3Array).size()
			for k: int in v.size():
				g["v"].append(t * v[k])
				g["n"].append((nb * nn[k]).normalized() if k < nn.size() else Vector3.UP)
				g["uv"].append(uv[k] if k < uv.size() else Vector2.ZERO)
				g["c"].append(col)
				g["b"].append_array([bind_of[bone], 0, 0, 0])
				g["w"].append_array([1.0, 0.0, 0.0, 0.0])
			var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if ii.is_empty():
				for k2: int in v.size():
					g["i"].append(base + k2)
			else:
				for x: int in ii:
					g["i"].append(base + x)
	var am: ArrayMesh = ArrayMesh.new()
	for mat2: Material in groups.keys():
		var g2: Dictionary = groups[mat2]
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g2["v"]
		arr[Mesh.ARRAY_NORMAL] = g2["n"]
		arr[Mesh.ARRAY_TEX_UV] = g2["uv"]
		arr[Mesh.ARRAY_COLOR] = g2["c"]
		arr[Mesh.ARRAY_BONES] = g2["b"]
		arr[Mesh.ARRAY_WEIGHTS] = g2["w"]
		arr[Mesh.ARRAY_INDEX] = g2["i"]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat2)
	return [am, skin]

func _build_gear(gear: Array) -> void:
	var gun: Material = Kit.mat("u_gun", Color(0.06, 0.06, 0.07), 0.45, 0.6)
	var gun_m: Material = Kit.mat("u_gun_metal", Color(0.16, 0.16, 0.17), 0.35, 0.85)
	var olive: Material = Kit.tmat("u_helmet_t", "canvas", Color(0.42, 0.45, 0.3), 2.0)
	var olive_dk: Material = Kit.tmat("u_vest_t", "canvas", Color(0.3, 0.33, 0.22), 2.0)
	var webbing: Material = Kit.mat("u_webbing", Color(0.2, 0.21, 0.15), 0.9)
	var gold: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
	var steel: Material = Kit.mat("u_jaffa_steel", Color(0.5, 0.5, 0.52), 0.32, 0.9)
	var eye: Material = Kit.mat("u_eye", Color(1, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.25, 0.05), 4.0)
	for g: String in gear:
		match g:
			"helmet", "helmet_dk":
				# PASGT-style helmet with a fabric cover and a band
				var h: Node3D = _att("Head")
				var m: Material = olive if g == "helmet" else Kit.tmat("u_helmet_blk", "canvas", Color(0.14, 0.15, 0.14), 2.0)
				Kit.sphere(h, 0.165, Vector3(0, 0.14, -0.005), m, Vector3(0.95, 0.68, 1.05))
				Kit.cyl(h, 0.17, 0.03, Vector3(0, 0.1, -0.01), m, 18, 1.0, Vector3(-6, 0, 0))
				Kit.torus(h, 0.15, 0.162, Vector3(0, 0.13, -0.005), webbing, Vector3(-6, 0, 0), 20)
			"hardhat":
				var h2: Node3D = _att("Head")
				var y: Material = Kit.mat("u_hardhat", Color(0.95, 0.72, 0.1), 0.5)
				Kit.sphere(h2, 0.16, Vector3(0, 0.15, 0.0), y, Vector3(0.92, 0.66, 1.02))
				Kit.box(h2, Vector3(0.3, 0.015, 0.36), Vector3(0, 0.1, 0.03), y)
				Kit.box(h2, Vector3(0.03, 0.04, 0.3), Vector3(0, 0.25, 0.0), y)
			"bluecap":
				var h3: Node3D = _att("Head")
				var bl: Material = Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7)
				Kit.cyl(h3, 0.1, 0.07, Vector3(0, 0.19, -0.005), bl, 16, 0.92)
				Kit.box(h3, Vector3(0.17, 0.015, 0.09), Vector3(0, 0.17, 0.13), bl, Vector3(12, 0, 0))
			"wrap":
				Kit.sphere(_att("Head"), 0.14, Vector3(0, 0.15, -0.01), Kit.tmat("u_wrap", "canvas", Color(0.75, 0.68, 0.55), 2.0), Vector3(0.95, 0.8, 1.0))
			"jaffa_mark":
				# the gold serpent mark on the forehead
				var hm: Node3D = _att("Head")
				Kit.sphere(hm, 0.03, Vector3(0, 0.165, 0.1), gold, Vector3(1.3, 1.1, 0.4))
				Kit.box(hm, Vector3(0.012, 0.05, 0.01), Vector3(0, 0.125, 0.105), gold)
			"horus_helm":
				# hawk helmet: crown, hooked beak, swept-back feather plates, glowing eyes
				var hh: Node3D = _att("Head")
				var bronze: Material = Kit.mat("u_horus", Color(0.55, 0.42, 0.22), 0.3, 0.95)
				Kit.sphere(hh, 0.15, Vector3(0, 0.15, -0.01), bronze, Vector3(0.95, 1.08, 1.15))
				Kit.pyramid(hh, 0.06, 0.16, 0.05, Vector3(0, 0.2, 0.19), gold, 0.0, 0.0).rotation_degrees.x = 100.0
				for sx: float in [-0.11, 0.11]:
					Kit.box(hh, Vector3(0.02, 0.2, 0.16), Vector3(sx, 0.16, -0.1), bronze, Vector3(-25, 0, 0))
					Kit.sphere(hh, 0.016, Vector3(sx * 0.45, 0.2, 0.155), eye)
				Kit.box(hh, Vector3(0.03, 0.12, 0.2), Vector3(0, 0.33, -0.04), gold, Vector3(-30, 0, 0))
			"serpent_helm":
				# serpent guard: gold snake head with a flared hood
				var h4: Node3D = _att("Head")
				Kit.sphere(h4, 0.15, Vector3(0, 0.15, 0.0), gold, Vector3(0.95, 1.1, 1.15))
				Kit.box(h4, Vector3(0.06, 0.06, 0.2), Vector3(0, 0.27, 0.1), gold, Vector3(-20, 0, 0))
				Kit.box(h4, Vector3(0.03, 0.14, 0.24), Vector3(0, 0.27, -0.05), gold, Vector3(-15, 0, 0))
				for sx6: float in [-0.1, 0.1]:
					Kit.box(h4, Vector3(0.1, 0.16, 0.02), Vector3(sx6 * 1.3, 0.16, -0.1), Kit.mat("u_steel_dk", Color(0.16, 0.17, 0.2), 0.3, 0.9), Vector3(0, sx6 * -250.0, 0))
				for sx2: float in [-0.04, 0.04]:
					Kit.sphere(h4, 0.014, Vector3(sx2, 0.31, 0.2), eye)
			"vest", "vest_heavy":
				# chest rig: magazine pouches across the front, a radio on the shoulder strap
				var c: Node3D = _att("spine_03")
				var vm: Material = olive_dk if g == "vest" else Kit.tmat("u_vest_hv", "canvas", Color(0.2, 0.22, 0.17), 2.0)
				Kit.box(c, Vector3(0.3, 0.16, 0.05), Vector3(0, -0.1, 0.135), vm, Vector3(-8, 0, 0))
				for i: int in 3:
					Kit.box(c, Vector3(0.07, 0.09, 0.045), Vector3(-0.09 + float(i) * 0.09, -0.11, 0.165), webbing, Vector3(-8, 0, 0))
				for sx5: float in [-0.1, 0.1]:
					Kit.box(c, Vector3(0.05, 0.3, 0.02), Vector3(sx5, 0.06, 0.12), webbing, Vector3(-12, 0, 0))
					Kit.box(c, Vector3(0.05, 0.3, 0.02), Vector3(sx5, 0.06, -0.15), webbing, Vector3(10, 0, 0))
				Kit.box(c, Vector3(0.05, 0.09, 0.035), Vector3(-0.1, 0.1, 0.145), gun)
				Kit.cyl(c, 0.005, 0.16, Vector3(-0.11, 0.22, 0.14), gun, 4)
				if g == "vest_heavy":
					Kit.box(c, Vector3(0.32, 0.3, 0.04), Vector3(0, -0.02, 0.13), vm, Vector3(-6, 0, 0))
			"toolbelt":
				var tb: Node3D = _att("pelvis")
				Kit.box(tb, Vector3(0.1, 0.12, 0.08), Vector3(0.19, 0.06, 0.04), Kit.mat("u_tools", Color(0.35, 0.25, 0.12), 0.8))
				Kit.cyl(tb, 0.012, 0.14, Vector3(0.21, 0.14, 0.06), gun_m, 5)
			"cuirass":
				# Jaffa armour: front and back plates over the tunic, a raised collar ring, segmented skirt plates
				var cj: Node3D = _att("spine_03")
				Kit.box(cj, Vector3(0.3, 0.24, 0.03), Vector3(0, -0.02, 0.14), steel, Vector3(-8, 0, 0))
				Kit.box(cj, Vector3(0.22, 0.04, 0.035), Vector3(0, 0.08, 0.158), gold, Vector3(-8, 0, 0))
				Kit.box(cj, Vector3(0.3, 0.26, 0.03), Vector3(0, -0.01, -0.155), steel, Vector3(8, 0, 0))
				Kit.torus(cj, 0.085, 0.105, Vector3(0, 0.2, -0.01), steel, Vector3(18, 0, 0), 18)
				var pj: Node3D = _att("pelvis")
				for k: int in 5:
					var a: float = -0.9 + float(k) * 0.45
					Kit.box(pj, Vector3(0.09, 0.2, 0.012), Vector3(sin(a) * 0.17, -0.06, cos(a) * 0.14), steel, Vector3(8, rad_to_deg(a), 0))
			"pack", "smallpack", "bigpack":
				var c2: Node3D = _att("spine_03")
				var sz: Vector3 = {"pack": Vector3(0.26, 0.3, 0.12), "smallpack": Vector3(0.2, 0.22, 0.09), "bigpack": Vector3(0.28, 0.36, 0.15)}[g]
				var pm: Material = Kit.tmat("u_pack_t", "canvas", Color(0.4, 0.36, 0.24), 2.0) if g != "bigpack" else olive_dk
				Kit.box(c2, sz, Vector3(0, -0.02, -0.15 - sz.z * 0.5), pm)
				Kit.box(c2, Vector3(sz.x * 0.7, sz.y * 0.35, 0.04), Vector3(0, -0.08, -0.15 - sz.z - 0.02), pm)
				Kit.cyl(c2, 0.04, sz.x * 0.95, Vector3(0, sz.y * 0.5, -0.15 - sz.z * 0.5), webbing, 8, 1.0, Vector3(0, 0, 90))
			"patch":
				var ua: Node3D = _att("upperarm_l")
				Kit.box(ua, Vector3(0.02, 0.06, 0.05), Vector3(0.065, -0.08, 0.0), Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7))
			"basket":
				Kit.cyl(_att("spine_03"), 0.16, 0.24, Vector3(0, -0.02, -0.28), Kit.mat("u_basket", Color(0.5, 0.36, 0.16), 0.95), 10, 1.3)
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
	var hull: Material = Kit.mat("g_hull", Color(0.2, 0.19, 0.2), 0.3, 0.9)
	var gold: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
	var glow: Material = Kit.mat("g_engine", Color(1.0, 0.5, 0.1), 0.3, 0.0, Color(1.0, 0.45, 0.1), 5.0)
	Kit.sphere(body, 0.8, Vector3(0, 0, 0.2), hull, Vector3(0.8, 0.5, 2.4))
	Kit.sphere(body, 0.45, Vector3(0, 0.25, 0.9), Kit.mat("g_canopy", Color(0.5, 0.35, 0.1), 0.1, 0.9, Color(1.0, 0.6, 0.2), 0.4), Vector3(0.8, 0.6, 1.5))
	# crescent wings that sweep forward and droop
	for sx: float in [-1.0, 1.0]:
		var w1: MeshInstance3D = Kit.box(body, Vector3(2.4, 0.16, 1.5), Vector3(sx * 1.5, -0.1, -0.2), hull, Vector3(0, sx * -18.0, sx * -14.0))
		var w2: MeshInstance3D = Kit.box(body, Vector3(1.9, 0.13, 1.0), Vector3(sx * 3.2, -0.85, 0.5), hull, Vector3(0, sx * -42.0, sx * -38.0))
		Kit.box(body, Vector3(2.3, 0.05, 0.3), Vector3(sx * 1.5, 0.0, 0.5), gold, Vector3(0, sx * -18.0, sx * -14.0))
		Kit.cyl(body, 0.09, 1.4, Vector3(sx * 0.7, -0.3, 1.5), gold, 6, 1.0, Vector3(90, 0, 0))
		Kit.sphere(body, 0.28, Vector3(sx * 0.55, 0, -1.6), glow, Vector3(1, 1, 0.8))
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

func _build_malp() -> void:
	humanoid = false
	_base_scale = 1.0
	var grey: Material = Kit.mat("m_grey", Color(0.45, 0.47, 0.44), 0.6, 0.5)
	var dark: Material = Kit.mat("u_boots", Color(0.07, 0.06, 0.05), 0.8)
	Kit.box(body, Vector3(1.3, 0.45, 2.2), Vector3(0, 0.7, 0), grey)
	Kit.box(body, Vector3(1.0, 0.3, 1.2), Vector3(0, 1.05, -0.3), Kit.mat("u_olive", Color(0.3, 0.36, 0.2), 0.85))
	for i: int in 3:
		for sx: float in [-0.75, 0.75]:
			var w: MeshInstance3D = Kit.cyl(body, 0.36, 0.26, Vector3(sx, 0.36, -0.8 + float(i) * 0.8), dark, 10, 1.0, Vector3(0, 0, 90))
			wheels.append(w)
	Kit.cyl(body, 0.05, 1.3, Vector3(0.3, 1.8, 0.5), grey, 6)
	Kit.box(body, Vector3(0.4, 0.26, 0.3), Vector3(0.3, 2.5, 0.55), dark)
	Kit.sphere(body, 0.07, Vector3(0.3, 2.5, 0.72), Kit.mat("m_lens", Color(0.2, 0.5, 1.0), 0.1, 0.0, Color(0.3, 0.6, 1.0), 2.0))
	Kit.cyl(body, 0.4, 0.1, Vector3(-0.35, 1.5, -0.5), grey, 10, 0.3, Vector3(40, 0, 0))
	Kit.sphere(body, 0.09, Vector3(-0.4, 1.3, 0.9), Kit.mat("m_strobe", Color(1, 0.7, 0.1), 0.3, 0.0, Color(1.0, 0.7, 0.1), 3.0))

# ------------------------------------------------------------------ animation

func animate(dt: float, moving: bool, carrying: bool) -> void:
	if _dead:
		return
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0 and flash != null:
			flash.visible = false
	_hit = maxf(0.0, _hit - dt * 5.0)
	var s: float = _base_scale * (1.0 + _hit * 0.08)
	scale = Vector3(s, s, s)
	if not humanoid:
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
		_play(str(_cfg["aim"]), 0.2)
	else:
		_play(str(_cfg["idle"]), 0.3)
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
		_anim_acc = 0.0

func work(_dt: float) -> void:
	_work = 0.25

func fire() -> void:
	_combat_t = 3.0
	if flash != null:
		flash.visible = true
		_flash_t = 0.07
	if _ap != null and str(_cfg.get("fire", "")) != "":
		_cur_anim = ""
		_play(str(_cfg["fire"]), 0.06, 1.8)
		_ap.seek(0.12, true)
		_shot_t = 0.45

func hit() -> void:
	_hit = 1.0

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
