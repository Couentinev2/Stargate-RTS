class_name QRig
## Realistic-proportion infantry built from CC0 Quaternius assets (assets/characters/q):
## a modular outfit (Ranger / Peasant) + head and hands cut from the Universal Base Character body
## + eyes, brows, hair, all merged into one skinned mesh on the shared 65-bone skeleton, animated by
## the Universal Animation Library. Templates are built once per look and duplicated per unit.

const DIR: String = "res://assets/characters/q/"
const BODY_KEEP: Array = ["Head", "neck_01"]

static var _templates: Dictionary = {}
const LOW_READY: float = 0.3   # 0 = weapon level, 1 = pointed at the ground
static var _anim_lib: AnimationLibrary
static var _outfit_mats: Dictionary = {}
static var _flat_mats: Dictionary = {}
static var _scenes: Dictionary = {}
static var weapon_fix: Dictionary = {}

## Outfit specs: which parts of the source outfit to keep.
const OUTFITS: Dictionary = {
	"ranger": {"file": "Male_Ranger", "tex": "Ranger", "parts": ["Arms", "Body", "Body_Belts", "Feet_Boots", "Feet_KneePads", "Legs"]},
	"ranger_armour": {"file": "Male_Ranger", "tex": "Ranger", "parts": ["Arms", "Arms_Bracer", "Body", "Body_Belts", "Feet_Boots", "Feet_KneePads", "Legs", "Acc_Pauldron"]},
	"ranger_hood": {"file": "Male_Ranger", "tex": "Ranger", "parts": ["Arms", "Body", "Body_Belts", "Feet_Boots", "Legs", "Head_Hood"]},
	"peasant": {"file": "Male_Peasant", "tex": "Peasant", "parts": ["Arms", "Body", "Feet", "Legs"]},
}

static func _scene(file: String) -> PackedScene:
	if not _scenes.has(file):
		_scenes[file] = load(DIR + file + (".glb" if file.begins_with("UAL") else ".gltf"))
	return _scenes[file]

static func anim_library() -> AnimationLibrary:
	if _anim_lib == null:
		var u: Node = _scene("UAL1_Standard").instantiate()
		var ap: AnimationPlayer = u.find_children("*", "AnimationPlayer", true, false)[0]
		_anim_lib = ap.get_animation_library(&"").duplicate(true)
		for an: String in ["Idle", "Walk", "Jog_Fwd", "Sprint", "Pistol_Idle", "Pistol_Aim_Neutral", "Sword_Idle", "Spell_Simple_Idle",
				"Fixing_Kneeling", "Interact", "Crouch_Idle", "Idle_Talking", "Sitting_Idle", "Idle_Torch", "Walk_Formal", "PickUp_Table"]:
			if _anim_lib.has_animation(an):
				_anim_lib.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		# armed gaits: legs and hips from the walk or jog, upper body held in the weapon-ready stance,
		# so soldiers advance with the weapon up instead of swinging it like a bag
		var upper: Array = ["spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
		# low ready: between aiming straight ahead and aiming down, as on patrol
		var pose: Animation = _anim_lib.get_animation("Pistol_Aim_Neutral") if _anim_lib.has_animation("Pistol_Aim_Neutral") else null
		var pose_dn: Animation = _anim_lib.get_animation("Pistol_Aim_Down") if _anim_lib.has_animation("Pistol_Aim_Down") else null
		for base: String in ["Walk", "Jog_Fwd"]:
			if pose == null or not _anim_lib.has_animation(base):
				continue
			var armed: Animation = _anim_lib.get_animation(base).duplicate(true)
			for ti0: int in armed.get_track_count():
				var bn0: String = str(armed.track_get_path(ti0)).get_slice(":", 1)
				if armed.track_get_type(ti0) != Animation.TYPE_ROTATION_3D or not upper.has(bn0):
					continue
				var pi: int = pose.find_track(armed.track_get_path(ti0), Animation.TYPE_ROTATION_3D)
				if pi < 0:
					continue
				var q: Quaternion = pose.rotation_track_interpolate(pi, 0.0)
				var pd: int = pose_dn.find_track(armed.track_get_path(ti0), Animation.TYPE_ROTATION_3D) if pose_dn != null else -1
				if pd >= 0:
					q = q.slerp(pose_dn.rotation_track_interpolate(pd, 0.0), LOW_READY)
				# keep a little of the gait's own motion in the spine so the torso is not rigid
				var keep: float = 0.35 if bn0.begins_with("spine") else 0.0
				for ki: int in armed.track_get_key_count(ti0):
					var orig: Quaternion = armed.track_get_key_value(ti0, ki)
					armed.track_set_key_value(ti0, ki, q.slerp(orig, keep) if keep > 0.0 else q)
			armed.loop_mode = Animation.LOOP_LINEAR
			_anim_lib.add_animation(base + "_Armed", armed)
		# fingers and leaf bones are invisible at RTS distance: drop their tracks so the mixer does far less work
		for an2: StringName in _anim_lib.get_animation_list():
			var anim: Animation = _anim_lib.get_animation(an2)
			for ti: int in range(anim.get_track_count() - 1, -1, -1):
				var bn: String = str(anim.track_get_path(ti)).get_slice(":", 1)
				if _is_hand(bn) and not bn.begins_with("hand_") or bn.contains("leaf") or bn.begins_with("ball"):
					anim.remove_track(ti)
		u.free()
	return _anim_lib

## A ready rig: root Node3D with Armature/Skeleton3D (merged mesh) and an AnimationPlayer.
## look = {"outfit": key, "hair": "Hair_Buzzed" or "", "beard": bool}
static func instance(look: Dictionary) -> Node3D:
	var key: String = "%s|%s|%s" % [look.get("outfit", "ranger"), look.get("hair", ""), str(look.get("beard", false))]
	if not _templates.has(key):
		_templates[key] = _build_template(look)
	return (_templates[key] as Node3D).duplicate()

static func _bone_name(skin: Skin, b: int, src: Skeleton3D) -> String:
	var bn: String = str(skin.get_bind_name(b))
	if bn == "":
		bn = src.get_bone_name(skin.get_bind_bone(b))
	return bn

## Append one source mesh (optionally filtered to triangles of the given bones) to a surface group.
static func _add(group: Dictionary, mi: MeshInstance3D, src: Skeleton3D, dst: Skeleton3D, keep_bones: Array = []) -> void:
	var skin: Skin = mi.skin
	var map: PackedInt32Array = PackedInt32Array()
	var keep_idx: Dictionary = {}
	for b: int in skin.get_bind_count():
		var bn: String = _bone_name(skin, b, src)
		var di: int = dst.find_bone(bn)
		map.append(maxi(di, 0))
		if keep_bones.is_empty() or keep_bones.has(bn) or _is_hand(bn):
			keep_idx[b] = true
		if not group["bind"].has(di) and di >= 0:
			group["bind"][di] = skin.get_bind_pose(b)
	var a: Array = mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bw: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ww: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per: int = bw.size() / maxi(1, v.size())
	var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# which vertices belong to kept bones (dominant weight)
	var vkeep: PackedByteArray = PackedByteArray()
	vkeep.resize(v.size())
	for vi: int in v.size():
		var best: int = 0
		var bwt: float = -1.0
		for k: int in per:
			if ww[vi * per + k] > bwt:
				bwt = ww[vi * per + k]
				best = bw[vi * per + k]
		vkeep[vi] = 1 if (keep_bones.is_empty() or keep_idx.has(best)) else 0
	var remap: PackedInt32Array = PackedInt32Array()
	remap.resize(v.size())
	remap.fill(-1)
	var out_v: PackedVector3Array = group["v"]
	for t: int in range(0, ii.size(), 3):
		var ok: bool = vkeep[ii[t]] == 1 and vkeep[ii[t + 1]] == 1 and vkeep[ii[t + 2]] == 1
		if not ok:
			continue
		for k2: int in 3:
			var vi2: int = ii[t + k2]
			if remap[vi2] < 0:
				remap[vi2] = out_v.size()
				out_v.append(v[vi2])
				group["n"].append(nrm[vi2])
				if tan.size() >= (vi2 + 1) * 4:
					for q: int in 4:
						group["t"].append(tan[vi2 * 4 + q])
				else:
					group["t"].append_array(PackedFloat32Array([1, 0, 0, 1]))
				group["uv"].append(uv[vi2])
				for k3: int in 4:
					if k3 < per:
						group["b"].append(map[bw[vi2 * per + k3]])
						group["w"].append(ww[vi2 * per + k3])
					else:
						group["b"].append(0)
						group["w"].append(0.0)
			group["i"].append(remap[vi2])
	group["v"] = out_v

static func _is_hand(bn: String) -> bool:
	for f: String in ["hand_", "index_", "middle_", "pinky_", "ring_", "thumb_"]:
		if bn.begins_with(f):
			return true
	return false

static func _new_group() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(),
		"b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array(), "bind": {}}

static func _build_template(look: Dictionary) -> Node3D:
	var spec: Dictionary = OUTFITS[str(look.get("outfit", "ranger"))]
	var src_root: Node = _scene(str(spec["file"])).instantiate()
	var src_sk: Skeleton3D = src_root.find_children("*", "Skeleton3D", true, false)[0]
	var root: Node3D = Node3D.new()
	root.name = "Q"
	var arm: Node3D = Node3D.new()
	arm.name = "Armature"
	root.add_child(arm)
	var sk: Skeleton3D = Skeleton3D.new()
	sk.name = "Skeleton3D"
	for bi: int in src_sk.get_bone_count():
		sk.add_bone(src_sk.get_bone_name(bi))
	for bi2: int in src_sk.get_bone_count():
		sk.set_bone_parent(bi2, src_sk.get_bone_parent(bi2))
		sk.set_bone_rest(bi2, src_sk.get_bone_rest(bi2))
	sk.reset_bone_poses()
	arm.add_child(sk)
	sk.owner = root
	arm.owner = root
	var groups: Dictionary = {"outfit": _new_group(), "skin": _new_group(), "eyes": _new_group(), "hair": _new_group()}
	for mi: MeshInstance3D in src_sk.find_children("*", "MeshInstance3D", false, false):
		var nm: String = str(mi.name)
		for p: String in spec["parts"]:
			if nm.ends_with("_" + p) or nm.contains("_" + p + ".") or nm == str(spec["file"]) + "_" + p:
				_add(groups["outfit"], mi, src_sk, sk)
				break
	var body_root: Node = _scene("Superhero_Male_FullBody").instantiate()
	var bsk: Skeleton3D = body_root.find_children("*", "Skeleton3D", true, false)[0]
	for mi2: MeshInstance3D in bsk.find_children("*", "MeshInstance3D", false, false):
		match str(mi2.name):
			"SuperHero_Male": _add(groups["skin"], mi2, bsk, sk, BODY_KEEP)
			"Eyes": _add(groups["eyes"], mi2, bsk, sk)
			"Eyebrows": _add(groups["hair"], mi2, bsk, sk)
	var hairs: Array = []
	if str(look.get("hair", "")) != "":
		hairs.append(str(look["hair"]))
	if bool(look.get("beard", false)):
		hairs.append("Hair_Beard")
	for h: String in hairs:
		var hr: Node = _scene(h).instantiate()
		var hsk: Skeleton3D = hr.find_children("*", "Skeleton3D", true, false)[0]
		for mi3: MeshInstance3D in hsk.find_children("*", "MeshInstance3D", false, false):
			_add(groups["hair"], mi3, hsk, sk)
		hr.free()
	var bind: Dictionary = {}
	for gk0: String in groups:
		for bk: int in (groups[gk0]["bind"] as Dictionary):
			if not bind.has(bk):
				bind[bk] = groups[gk0]["bind"][bk]
	var skin: Skin = Skin.new()
	for bi3: int in sk.get_bone_count():
		skin.add_bind(bi3, bind.get(bi3, sk.get_bone_global_rest(bi3).affine_inverse()))
	# Body (outfit, skin) casts shadows; Face (eyes, brows, hair) is too small to need a shadow pass
	for part: Array in [["Body", ["outfit", "skin"]], ["Face", ["eyes", "hair"]]]:
		var am: ArrayMesh = ArrayMesh.new()
		var order: Array = []
		for gk: String in part[1]:
			var g: Dictionary = groups[gk]
			if (g["i"] as PackedInt32Array).is_empty():
				continue
			var arr: Array = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = g["v"]
			arr[Mesh.ARRAY_NORMAL] = g["n"]
			arr[Mesh.ARRAY_TANGENT] = g["t"]
			arr[Mesh.ARRAY_TEX_UV] = g["uv"]
			arr[Mesh.ARRAY_BONES] = g["b"]
			arr[Mesh.ARRAY_WEIGHTS] = g["w"]
			arr[Mesh.ARRAY_INDEX] = g["i"]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			order.append(gk)
		if order.is_empty():
			continue
		am.set_meta("groups", order)
		var mesh_i: MeshInstance3D = MeshInstance3D.new()
		mesh_i.name = str(part[0])
		mesh_i.mesh = am
		mesh_i.skin = skin
		if part[0] == "Face":
			mesh_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sk.add_child(mesh_i)
		mesh_i.skeleton = NodePath("..")
		mesh_i.owner = root
	var ap: AnimationPlayer = AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.add_animation_library(&"", anim_library())
	ap.owner = root
	src_root.free()
	body_root.free()
	return root

## Outfit material for a palette: {"cloth_a","cloth_b","leather","metal","leather_as_cloth"}.
static func outfit_mat(tex: String, pal_key: String, pal: Dictionary) -> ShaderMaterial:
	var key: String = tex + "|" + pal_key
	if not _outfit_mats.has(key):
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://shaders/outfit.gdshader")
		m.set_shader_parameter("albedo_tex", load(DIR + "T_%s_BaseColor.png" % tex))
		m.set_shader_parameter("normal_tex", load(DIR + "T_%s_Normal.png" % tex))
		m.set_shader_parameter("orm_tex", load(DIR + "T_%s_ORM.png" % tex))
		for p: String in ["cloth_a", "cloth_b", "leather", "metal"]:
			if pal.has(p):
				m.set_shader_parameter(p, pal[p])
		m.set_shader_parameter("leather_as_cloth", float(pal.get("leather_as_cloth", 0.0)))
		m.set_shader_parameter("metal_metallic", float(pal.get("metallic", 0.6)))
		_outfit_mats[key] = m
	return _outfit_mats[key]

static func skin_mat(tone: String) -> StandardMaterial3D:
	var key: String = "skin_" + tone
	if not _flat_mats.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load(DIR + ("T_Superhero_Male_Dark.png" if tone == "dark" else "T_Superhero_Male_Ligh.png"))
		if tone == "tan":
			m.albedo_color = Color(0.82, 0.68, 0.55)
		elif tone == "brown":
			m.albedo_color = Color(0.72, 0.56, 0.44)
		m.normal_enabled = true
		m.normal_texture = load(DIR + "T_Superhero_Male_Normal.png")
		m.roughness_texture = load(DIR + "T_Superhero_Male_Roughness.png")
		m.roughness = 1.0
		_flat_mats[key] = m
	return _flat_mats[key]

static func eye_mat() -> StandardMaterial3D:
	if not _flat_mats.has("eyes"):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "T_Eye_Brown.png")
		m.roughness = 0.2
		_flat_mats["eyes"] = m
	return _flat_mats["eyes"]

static func hair_mat(col: Color) -> StandardMaterial3D:
	var key: String = "hair_" + col.to_html()
	if not _flat_mats.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "T_Hair_1_BaseColor.png")
		m.albedo_color = col
		m.normal_enabled = true
		m.normal_texture = load(DIR + "T_Hair_1_Normal.png")
		m.roughness = 0.7
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flat_mats[key] = m
	return _flat_mats[key]

## Apply per-surface materials to a rig instance.
static func dress(rig: Node3D, tex: String, pal_key: String, pal: Dictionary, tone: String, hair_col: Color) -> void:
	for nm: String in ["Body", "Face"]:
		var mi: MeshInstance3D = rig.get_node_or_null("Armature/Skeleton3D/" + nm)
		if mi == null:
			continue
		var order: Array = mi.mesh.get_meta("groups")
		for si: int in order.size():
			var m: Material
			match str(order[si]):
				"outfit": m = outfit_mat(tex, pal_key, pal)
				"skin": m = skin_mat(tone)
				"eyes": m = eye_mat()
				"hair": m = hair_mat(hair_col)
			mi.set_surface_override_material(si, m)
