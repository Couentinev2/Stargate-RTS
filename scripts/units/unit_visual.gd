class_name UnitVisual
extends Node3D
## Unit models. Infantry use rigged, animated CC0 KayKit characters (assets/characters/) recoloured per
## faction and tier, with procedural Stargate-specific gear attached to bones. Vehicles and gliders are procedural.

const HEAD_SCALE: float = 0.5
## Taller, slimmer bodies than the stock toy proportions (applied to the model root, so joints are not sheared).
const BODY_STRETCH: Vector3 = Vector3(0.86, 1.24, 0.86)
const MODEL_SCALE: float = 1.12
## Native ground speed of the walk / run cycles at scale 1 (m/s), used to sync leg speed with movement.
const WALK_NATIVE: float = 0.95
const RUN_NATIVE: float = 2.15
const LOOPS: Array = ["Idle", "Walking_A", "Walking_B", "Walking_C", "Running_A", "Running_B", "2H_Ranged_Aiming", "1H_Ranged_Aiming",
	"2H_Melee_Idle", "1H_Melee_Attack_Chop", "2H_Melee_Attack_Chop", "Interact", "Use_Item", "Unarmed_Idle", "Sit_Floor_Idle", "Cheer"]

## type -> rig config. tex = palette variant in assets/characters/tex, gear = procedural attachments.
const RIG: Dictionary = {
	"engineer": {"model": "Rogue", "tex": "sgc_eng", "h": 1.0, "gear": ["hardhat", "pack", "pistol"], "fire": "1H_Ranged_Shoot", "aim": "1H_Ranged_Aiming", "work": "1H_Melee_Attack_Chop", "idle": "Idle"},
	"rifleman": {"model": "Rogue", "tex": "sgc", "h": 1.0, "gear": ["helmet", "rifle", "patch", "smallpack"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
	"heavy": {"model": "Barbarian", "tex": "sgc_heavy", "h": 1.08, "gear": ["helmet_dk", "mg", "bigpack"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
	"missile": {"model": "Rogue", "tex": "sgc", "h": 1.0, "gear": ["helmet", "launcher", "bluecap"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
	"slave": {"model": "Barbarian", "tex": "slave", "h": 0.94, "gear": ["wrap", "basket"], "fire": "", "aim": "", "work": "2H_Melee_Attack_Chop", "idle": "Unarmed_Idle"},
	"militia": {"model": "Rogue_Hooded", "tex": "abydos", "h": 0.97, "gear": ["staff"], "fire": "2H_Ranged_Shoot", "aim": "2H_Melee_Idle", "idle": "2H_Melee_Idle"},
	"civilian": {"model": "Rogue_Hooded", "tex": "abydos_b", "h": 0.93, "gear": [], "fire": "", "aim": "", "work": "Interact", "idle": "Idle"},
	"jaffa": {"model": "Knight", "tex": "jaffa", "h": 1.04, "gear": ["jaffa_mark", "staff"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
	"free_jaffa": {"model": "Knight", "tex": "jaffa_vet", "h": 1.04, "gear": ["jaffa_mark", "staff"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
	"horus_guard": {"model": "Knight", "tex": "jaffa_elite", "h": 1.08, "gear": ["horus_helm", "staff"], "show": ["Knight_Cape"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
	"serpent": {"model": "Knight", "tex": "serpent", "h": 1.1, "gear": ["serpent_helm", "staff"], "show": ["Knight_Cape"], "fire": "2H_Ranged_Shoot", "aim": "2H_Ranged_Aiming", "idle": "2H_Melee_Idle"},
}

static var _scenes: Dictionary = {}
static var _mats: Dictionary = {}
static var _looped: Dictionary = {}
static var _merged: Dictionary = {}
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
var _head_i: int = -1
var _cur_anim: String = ""
var _last_gp: Vector3 = Vector3.INF
var _vel: float = 0.0
var _gear_root: Array = []
var _meshes: Array = []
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
	if humanoid and _model != null:
		_model.scale = BODY_STRETCH
	set_process(false)

func _pivot(parent: Node3D, p: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = p
	parent.add_child(n)
	return n

# ------------------------------------------------------------------ rigged characters

static func _scene(model: String) -> PackedScene:
	if not _scenes.has(model):
		_scenes[model] = load("res://assets/characters/%s.glb" % model)
	return _scenes[model]

static func char_mat(tex: String) -> StandardMaterial3D:
	if not _mats.has(tex):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/characters/tex/%s.png" % tex)
		m.roughness = 0.62 if tex.begins_with("jaffa") or tex.begins_with("serpent") else 0.85
		m.metallic = 0.3 if tex.begins_with("jaffa") or tex.begins_with("serpent") else 0.0
		m.metallic_specular = 0.45
		_mats[tex] = m
	return _mats[tex]

func _build_rigged(type: String) -> void:
	_cfg = RIG.get(type, RIG["rifleman"])
	var model: String = str(_cfg["model"])
	_base_scale = MODEL_SCALE * float(_cfg["h"])
	_model = _scene(model).instantiate()
	body.add_child(_model)
	_sk = _model.find_children("*", "Skeleton3D", true, false)[0]
	_ap = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if not _looped.has(model):
		_looped[model] = true
		for an: String in LOOPS:
			if _ap.has_animation(an):
				_ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		# IK / control bones do not deform the mesh: drop their tracks so the mixer does less work
		for lib_name: StringName in _ap.get_animation_library_list():
			var lib: AnimationLibrary = _ap.get_animation_library(lib_name)
			for an2: StringName in lib.get_animation_list():
				var anim: Animation = lib.get_animation(an2)
				for ti: int in range(anim.get_track_count() - 1, -1, -1):
					var bn: String = str(anim.track_get_path(ti)).get_slice(":", 1)
					if bn.contains("IK") or bn.begins_with("control-"):
						anim.remove_track(ti)
	_head_i = _sk.find_bone("head")
	var keep: Array = ["ArmLeft", "ArmRight", "Body", "Head", "Head_Hooded", "LegLeft", "LegRight"]
	var show: Array = _cfg.get("show", [])
	var parts: Array = []
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var nm: String = str(mi.name)
		var suffix: String = nm.substr(nm.find("_") + 1) if nm.find("_") >= 0 else nm
		if mi.get_parent() is Skeleton3D and keep.has(suffix):
			parts.append(mi)
		elif show.has(nm):
			_meshes.append(mi)
	# one skinned draw per character instead of six: merge the body parts (cached per model)
	var key: String = model + "|" + ",".join(PackedStringArray(parts.map(func(m: MeshInstance3D) -> String: return str(m.name))))
	if not _merged.has(key):
		_merged[key] = _merge_parts(parts, _sk)
	var merged: MeshInstance3D = MeshInstance3D.new()
	merged.mesh = _merged[key][0]
	merged.skin = _merged[key][1]
	_sk.add_child(merged)
	merged.skeleton = NodePath("..")
	_meshes.append(merged)
	# drop what we do not use (hidden weapon/shield attachments still cost every frame)
	for mi: MeshInstance3D in parts:
		mi.free()
	for ba: Node in _sk.get_children():
		if ba is BoneAttachment3D:
			var used: bool = false
			for c: Node in ba.get_children():
				if _meshes.has(c):
					used = true
			if not used:
				ba.free()
	_apply_tex(str(_cfg["tex"]))
	weapon = null
	_build_gear(_cfg["gear"])
	if weapon == null:
		weapon = _hand()
	if flash == null:
		flash = Kit.sphere(weapon, 0.14, Vector3(0, 0.05, 0.9), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back: Node3D = _att("chest")
	carry = Kit.box(back, Vector3(0.42, 0.36, 0.3), Vector3(0, 0.05, -0.55), Kit.mat("u_carry", Color(0.75, 0.6, 0.3), 0.8))
	carry.visible = false
	# gear is small: it does not need its own shadow pass
	for ba: Node3D in _atts.values():
		Kit.no_shadow(ba)
	_play(str(_cfg["idle"]), 0.0)
	_ap.advance(randf() * 1.0)
	_post_pose()

## Merge skinned parts that share one skeleton into a single surface with a unified skin.
static func _merge_parts(parts: Array, sk: Skeleton3D) -> Array:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var bones: PackedInt32Array = PackedInt32Array()
	var weights: PackedFloat32Array = PackedFloat32Array()
	var idx: PackedInt32Array = PackedInt32Array()
	var bind_pose: Dictionary = {}
	var per: int = 4
	for mi: MeshInstance3D in parts:
		var mesh: Mesh = mi.mesh
		var skin: Skin = mi.skin
		var map: PackedInt32Array = PackedInt32Array()
		for b: int in skin.get_bind_count():
			var bi: int = skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(str(skin.get_bind_name(b)))
			map.append(bi)
			if not bind_pose.has(bi):
				bind_pose[bi] = skin.get_bind_pose(b)
		for si: int in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(si)
			var base: int = verts.size()
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bw: PackedInt32Array = a[Mesh.ARRAY_BONES]
			per = bw.size() / maxi(1, v.size())
			verts.append_array(v)
			norms.append_array(a[Mesh.ARRAY_NORMAL])
			uvs.append_array(a[Mesh.ARRAY_TEX_UV])
			for x: int in bw:
				bones.append(map[x] if x < map.size() else 0)
			weights.append_array(a[Mesh.ARRAY_WEIGHTS])
			var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for x: int in ii:
				idx.append(x + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var uskin: Skin = Skin.new()
	for bi: int in sk.get_bone_count():
		uskin.add_bind(bi, bind_pose.get(bi, sk.get_bone_global_rest(bi).affine_inverse()))
	return [am, uskin]

func _apply_tex(tex: String) -> void:
	var m: StandardMaterial3D = char_mat(tex)
	for mi: MeshInstance3D in _meshes:
		mi.material_override = m

func _att(bone: String) -> Node3D:
	if _atts.has(bone):
		return _atts[bone]
	var ba: BoneAttachment3D = BoneAttachment3D.new()
	_atts[bone] = ba
	ba.bone_name = bone
	_sk.add_child(ba)
	_gear_root.append(ba)
	return ba

## Weapon mount in the right hand. Gear is modelled with +Z as the muzzle direction; the KayKit
## hand slot points its +X along the aim, so the mount is turned 90 degrees.
func _hand() -> Node3D:
	var n: Node3D = Node3D.new()
	n.rotation_degrees = Vector3(0, 90, 0)
	_att("handslot.r").add_child(n)
	return n

## Swap the look for a unit-line tier (1-3): new palette and extra gear.
func set_tier(tier: int) -> void:
	if _sk == null or tier == _tier:
		return
	_tier = tier
	var variants: Dictionary = {
		"rifleman": ["sgc", "sgc_vet", "sgc_sf"], "engineer": ["sgc_eng", "sgc_eng", "sgc_vet"],
		"heavy": ["sgc_heavy", "sgc_heavy_vet", "sgc_heavy_vet"], "missile": ["sgc", "sgc_vet", "sgc_sf"],
		"slave": ["slave", "slave_b", "slave_b"], "jaffa": ["jaffa", "jaffa_vet", "jaffa_elite"], "horus_guard": ["jaffa_elite", "jaffa_elite", "jaffa_elite"], "free_jaffa": ["jaffa_vet", "jaffa_elite", "jaffa_elite"],
		"serpent": ["serpent", "serpent_elite", "serpent_honor"]}
	if variants.has(_type):
		_apply_tex(str(variants[_type][clampi(tier - 1, 0, 2)]))
	if tier >= 2:
		var head: Node3D = _att("head")
		match _type:
			"rifleman", "missile":
				Kit.box(head, Vector3(0.5, 0.12, 0.08), Vector3(0, 0.62, 0.5), Kit.mat("u_goggles", Color(0.05, 0.05, 0.06), 0.3, 0.4))
			"jaffa":
				# bronze headband
				Kit.torus(head, 0.5, 0.58, Vector3(0, 0.55, 0), Kit.mat("u_bronze", Color(0.62, 0.42, 0.16), 0.35, 0.9), Vector3.ZERO, 24)
			"serpent":
				Kit.sphere(head, 0.12, Vector3(0, 1.35, 0.15), Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0))
	if tier >= 3:
		var chest: Node3D = _att("chest")
		match _type:
			"rifleman", "engineer", "missile", "heavy":
				Kit.box(chest, Vector3(0.82, 0.5, 0.74), Vector3(0, 0.0, 0.0), Kit.mat("u_plate_carrier", Color(0.1, 0.11, 0.1), 0.7))
			"jaffa", "serpent":
				# gold breastplate emblem and shoulder studs
				var gm: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
				Kit.box(chest, Vector3(0.42, 0.32, 0.08), Vector3(0, 0.05, 0.36), gm)
				Kit.sphere(chest, 0.1, Vector3(-0.38, 0.28, 0.1), gm)
				Kit.sphere(chest, 0.1, Vector3(0.38, 0.28, 0.1), gm)

func _build_gear(gear: Array) -> void:
	var gun: Material = Kit.mat("u_gun", Color(0.06, 0.06, 0.07), 0.45, 0.6)
	var olive: Material = Kit.mat("u_helmet", Color(0.22, 0.27, 0.15), 0.75)
	var gold: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
	for g: String in gear:
		match g:
			"helmet", "helmet_dk":
				var h: Node3D = _att("head")
				var m: Material = olive if g == "helmet" else Kit.mat("u_helmet_blk", Color(0.1, 0.11, 0.1), 0.6)
				Kit.sphere(h, 0.6, Vector3(0, 0.62, -0.02), m, Vector3(1.0, 0.62, 1.04))
				Kit.box(h, Vector3(1.12, 0.1, 1.12), Vector3(0, 0.4, 0), m)
			"hardhat":
				var h2: Node3D = _att("head")
				var y: Material = Kit.mat("u_hardhat", Color(0.95, 0.72, 0.1), 0.5)
				Kit.sphere(h2, 0.58, Vector3(0, 0.66, 0), y, Vector3(1.0, 0.58, 1.04))
				Kit.box(h2, Vector3(1.0, 0.06, 1.25), Vector3(0, 0.44, 0.08), y)
			"bluecap":
				Kit.cyl(_att("head"), 0.61, 0.13, Vector3(0, 0.5, -0.02), Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7), 16)
			"wrap":
				Kit.sphere(_att("head"), 0.6, Vector3(0, 0.55, -0.04), Kit.mat("u_wrap", Color(0.75, 0.68, 0.55), 0.95), Vector3(1.0, 0.7, 1.02))
			"jaffa_mark":
				var h3: Node3D = _att("head")
				Kit.sphere(h3, 0.13, Vector3(0, 0.66, 0.5), gold, Vector3(1.0, 1.0, 0.35))
			"horus_helm":
				# hawk helmet: rounded crown, long hooked beak, swept-back feather plates
				var hh: Node3D = _att("head")
				var bronze: Material = Kit.mat("u_horus", Color(0.55, 0.42, 0.22), 0.3, 0.95)
				Kit.sphere(hh, 0.64, Vector3(0, 0.6, -0.04), bronze, Vector3(0.92, 1.15, 1.08))
				Kit.pyramid(hh, 0.26, 0.62, 0.22, Vector3(0, 0.92, 0.72), gold, 0.0)
				Kit.box(hh, Vector3(0.2, 0.12, 0.3), Vector3(0, 0.66, 0.8), gold, Vector3(35, 0, 0))
				for sx2: float in [-0.42, 0.42]:
					Kit.box(hh, Vector3(0.08, 0.7, 0.55), Vector3(sx2, 0.55, -0.42), bronze, Vector3(-25, 0, 0))
				var eye2: Material = Kit.mat("u_eye", Color(1, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.25, 0.05), 4.0)
				for sx3: float in [-0.16, 0.16]:
					Kit.sphere(hh, 0.06, Vector3(sx3, 0.95, 0.62), eye2)
			"serpent_helm":
				var h4: Node3D = _att("head")
				Kit.sphere(h4, 0.66, Vector3(0, 0.55, 0.0), gold, Vector3(0.95, 1.2, 1.02))
				Kit.box(h4, Vector3(0.34, 0.4, 0.75), Vector3(0, 1.1, 0.42), gold, Vector3(-30, 0, 0))
				Kit.sphere(h4, 0.5, Vector3(0, 0.9, -0.2), Kit.mat("u_steel_dk", Color(0.16, 0.17, 0.2), 0.3, 0.9), Vector3(1.5, 1.3, 0.4))
				var eye: Material = Kit.mat("u_eye", Color(1, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.25, 0.05), 4.0)
				for sx: float in [-0.13, 0.13]:
					Kit.sphere(h4, 0.06, Vector3(sx, 1.12, 0.74), eye)
			"pack", "smallpack", "bigpack":
				var c: Node3D = _att("chest")
				var sz: Vector3 = {"pack": Vector3(0.6, 0.62, 0.3), "smallpack": Vector3(0.5, 0.45, 0.24), "bigpack": Vector3(0.72, 0.7, 0.36)}[g]
				Kit.box(c, sz, Vector3(0, 0.0, -0.46), Kit.mat("u_pack", Color(0.4, 0.34, 0.2), 0.9) if g != "bigpack" else Kit.mat("u_pack_dk", Color(0.2, 0.22, 0.16), 0.9))
			"patch":
				Kit.box(_att("upperarm.l"), Vector3(0.16, 0.2, 0.04), Vector3(0.0, 0.18, 0.16), Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7))
			"basket":
				Kit.cyl(_att("chest"), 0.3, 0.4, Vector3(0, 0.05, -0.5), Kit.mat("u_basket", Color(0.5, 0.36, 0.16), 0.95), 8, 1.3)
			"pistol":
				weapon = _hand()
				Kit.box(weapon, Vector3(0.1, 0.16, 0.34), Vector3(0, 0.05, 0.14), gun)
				Kit.box(weapon, Vector3(0.08, 0.2, 0.1), Vector3(0, -0.08, 0.02), gun)
				flash = Kit.sphere(weapon, 0.1, Vector3(0, 0.07, 0.4), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.0))
			"rifle":
				weapon = _hand()
				Kit.box(weapon, Vector3(0.12, 0.2, 1.0), Vector3(0, 0.05, 0.3), gun)
				Kit.box(weapon, Vector3(0.09, 0.26, 0.12), Vector3(0, -0.14, 0.1), gun)
				Kit.box(weapon, Vector3(0.1, 0.24, 0.12), Vector3(0, -0.14, 0.42), Kit.mat("u_mag", Color(0.12, 0.12, 0.1), 0.6))
				Kit.cyl(weapon, 0.035, 0.3, Vector3(0, 0.08, 0.92), gun, 6, 1.0, Vector3(90, 0, 0))
				flash = Kit.sphere(weapon, 0.14, Vector3(0, 0.08, 1.15), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
			"mg":
				weapon = _hand()
				Kit.box(weapon, Vector3(0.18, 0.26, 1.4), Vector3(0, 0.05, 0.4), gun)
				Kit.cyl(weapon, 0.05, 0.5, Vector3(0, 0.08, 1.3), gun, 6, 1.0, Vector3(90, 0, 0))
				Kit.box(weapon, Vector3(0.28, 0.28, 0.24), Vector3(-0.2, -0.16, 0.3), Kit.mat("u_ammo", Color(0.3, 0.32, 0.18), 0.7))
				flash = Kit.sphere(weapon, 0.18, Vector3(0, 0.08, 1.65), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
			"launcher":
				weapon = _hand()
				Kit.cyl(weapon, 0.14, 1.7, Vector3(0, 0.2, 0.35), Kit.mat("u_tube", Color(0.24, 0.3, 0.18), 0.6), 10, 1.0, Vector3(90, 0, 0))
				Kit.cyl(weapon, 0.18, 0.3, Vector3(0, 0.2, 1.15), gun, 10, 1.0, Vector3(90, 0, 0))
				Kit.box(weapon, Vector3(0.1, 0.22, 0.14), Vector3(0, -0.05, 0.25), gun)
				flash = Kit.sphere(weapon, 0.2, Vector3(0, 0.2, 1.4), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.0))
			"staff":
				weapon = _hand()
				var shaft: Material = Kit.mat("u_staff", Color(0.3, 0.24, 0.14), 0.4, 0.7)
				var head: Material = Kit.mat("u_staff_head", Color(0.62, 0.46, 0.2), 0.3, 0.9)
				Kit.cyl(weapon, 0.045, 2.5, Vector3(0, 0.02, 0.25), shaft, 6, 1.0, Vector3(90, 0, 0))
				Kit.sphere(weapon, 0.12, Vector3(0, 0.02, 1.45), head, Vector3(1, 1, 2.6))
				Kit.sphere(weapon, 0.09, Vector3(0, 0.02, -0.95), head, Vector3(1, 1, 1.6))
				flash = Kit.sphere(weapon, 0.18, Vector3(0, 0.02, 1.85), Kit.unshaded("fx_muzzle_staff", Color(1.0, 0.5, 0.1), 3.5), Vector3(1, 1, 2.2))

func _play(an: String, blend: float = 0.18, spd: float = 1.0) -> void:
	if an == "" or not _ap.has_animation(an):
		return
	_ap.speed_scale = spd
	if an == _cur_anim:
		return
	_cur_anim = an
	_ap.play(an, blend)

func _post_pose() -> void:
	if _head_i >= 0:
		_sk.set_bone_pose_scale(_head_i, Vector3.ONE * HEAD_SCALE)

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
		if _vel < 2.4:
			_play("Walking_A", 0.2, clampf(_vel / (WALK_NATIVE * ms), 0.5, 2.6))
		else:
			_play("Running_A" if not carrying else "Running_B", 0.2, clampf(_vel / (RUN_NATIVE * ms), 0.6, 2.4))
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
		_post_pose()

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
		_play("Death_A" if randf() < 0.5 else "Death_B", 0.1, 1.0)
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

func _process(_dt: float) -> void:
	if _dead and _sk != null:
		_post_pose()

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
