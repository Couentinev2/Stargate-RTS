class_name PropLib
## Scanned CC0 props (Poly Haven, converted by tools/convert_props.gd): mesh + PBR material, cached.
## `get_mesh(id, tint)` returns a Mesh with its surface materials set, ready for MultiMesh or MeshInstance3D.

const DIR: String = "res://assets/models/props/"
const METAL: Array = ["metal_jerrycan_green", "barrel_03", "street_lamp_01"]

static var _cache: Dictionary = {}
static var _meta: Dictionary = {}

static func has(id: String) -> bool:
	return ResourceLoader.exists(DIR + id + "/mesh.res")

static func meta(id: String) -> Dictionary:
	if not _meta.has(id):
		var f: FileAccess = FileAccess.open(DIR + id + "/meta.json", FileAccess.READ)
		_meta[id] = JSON.parse_string(f.get_as_text()) if f != null else {}
	return _meta[id]

## Size of the prop in metres (x, height, z) at scale 1.
static func size(id: String) -> Vector3:
	var s: Array = meta(id).get("size", [1, 1, 1])
	return Vector3(float(s[0]), float(s[1]), float(s[2]))

static func get_mesh(id: String, tint: Color = Color.WHITE) -> Mesh:
	var key: String = id + "|" + tint.to_html()
	if _cache.has(key):
		return _cache[key]
	if not has(id):
		return null
	var src: ArrayMesh = load(DIR + id + "/mesh.res")
	var m: ArrayMesh = src.duplicate() as ArrayMesh
	var surfs: Array = meta(id).get("surfaces", [])
	for i: int in m.get_surface_count():
		var sd: Dictionary = surfs[i] if i < surfs.size() else {}
		m.surface_set_material(i, _material(id, sd, tint))
	_cache[key] = m
	return m

static func _material(id: String, sd: Dictionary, tint: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	if str(sd.get("albedo", "")) != "":
		mat.albedo_texture = load(str(sd["albedo"]))
	if str(sd.get("normal", "")) != "":
		mat.normal_enabled = true
		mat.normal_texture = load(str(sd["normal"]))
	if str(sd.get("arm", "")) != "":
		var arm: Texture2D = load(str(sd["arm"]))
		mat.roughness = 1.0
		mat.roughness_texture = arm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.ao_enabled = true
		mat.ao_texture = arm
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		if id in METAL:
			mat.metallic = 1.0
			mat.metallic_texture = arm
			mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if float(sd.get("cutoff", 0.0)) > 0.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = float(sd["cutoff"])
	if bool(sd.get("double", false)):
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

## A single prop node (for hand-placed dressing around buildings and sites).
static func instance(parent: Node3D, id: String, pos: Vector3, rot_y: float = 0.0, scale: float = 1.0, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mesh: Mesh = get_mesh(id, tint)
	if mesh == null:
		return null
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	mi.scale = Vector3.ONE * scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
