extends RefCounted
## The landing, road surface and inlaid metal all come from the same local quarry.
## Style numbers are also used by terrain.gdshader and atlas_planet.gdshader.
const LANDS := {
	# style, platform stone, paving, inlay, aged stone tint, orbital colour, oceans/clouds/polar ice
	"abydos": [1, "sandstone_blocks", "ae8a65", "438181", "f2d9b8", "dfac69", Vector3(.08,.21,.0)],
	"chulak": [2, "temple_tiles", "697875", "e8b763", "9fb3a4", "83944d", Vector3(.41,.48,.12)],
	"tollan": [3, "volcanic_rock", "4a4342", "eb7028", "be9d87", "845453", Vector3(.16,.32,.0)],
	"heliopolis": [4, "rock_grey", "535f75", "87e4fa", "9aa9bc", "5b7ca1", Vector3(.62,.86,.27)],
	"cimmeria": [5, "rock_grey", "778c9b", "eddca6", "abbac4", "95c6ce", Vector3(.47,.53,.98)],
	"nox": [6, "rock_cave", "507868", "8ce4bd", "88be9a", "29af95", Vector3(.39,.34,.03)],
	"tollana": [7, "concrete_floor", "ced1c7", "22a7dc", "fffefa", "92be82", Vector3(.51,.36,.25)],
	"heruur": [8, "sandstone", "834937", "ffc369", "aa6247", "bd5b40", Vector3(.04,.52,.0)],
	"edora": [9, "sandstone", "9a7950", "ebb750", "dfc59a", "b3a761", Vector3(.36,.27,.14)],
	"kheb": [10, "rock_grey", "426967", "fed591", "a4b3a2", "47ab87", Vector3(.47,.69,.38)],
	"langara": [11, "concrete_floor", "6c737d", "f4b663", "a8b3b7", "839ab6", Vector3(.58,.48,.35)]
}

static func terrain(sm: ShaderMaterial, z: PlanetZone) -> void:
	if not LANDS.has(z.id):
		return
	var data: Array = LANDS[z.id]
	sm.set_shader_parameter("landscape_style", data[0])
	sm.set_shader_parameter("gate_center", Vector2(z.gate_pos.x, z.gate_pos.z))
	sm.set_shader_parameter("weathered_stone", Color(data[2]))
	sm.set_shader_parameter("stone_inlay", Color(data[3]))
	sm.set_shader_parameter("sea", z.water_level)
	match z.id:
		"edora":
			sm.set_shader_parameter("tint0", Color("#dcca70"))
			sm.set_shader_parameter("tint1", Color("#b0824f"))
			sm.set_shader_parameter("tint3", Color("#dfb983"))
		"kheb":
			sm.set_shader_parameter("tint0", Color("#75bb8b"))
			sm.set_shader_parameter("tint1", Color("#638b77"))
			sm.set_shader_parameter("tint3", Color("#b9ab95"))
		"langara":
			sm.set_shader_parameter("tint0", Color("#94a673"))
			sm.set_shader_parameter("tint1", Color("#888481"))
			sm.set_shader_parameter("tint3", Color("#9a958b"))
		"chulak":
			sm.set_shader_parameter("tint0", Color("#92aa80"))
			sm.set_shader_parameter("tint1", Color("#80947d"))
			sm.set_shader_parameter("tint3", Color("#ad9e83"))
		"tollan":
			sm.set_shader_parameter("tint0", Color("#827a83"))
			sm.set_shader_parameter("tint3", Color("#b86f4a"))
		"heliopolis":
			sm.set_shader_parameter("tint0", Color("#747381"))
			sm.set_shader_parameter("rough_base", .36)
		"cimmeria":
			sm.set_shader_parameter("tint2", Color("#edf6fd"))
			sm.set_shader_parameter("tint3", Color("#94a271"))
			sm.set_shader_parameter("rough_base", .84)
		"nox":
			sm.set_shader_parameter("tint0", Color("#62c589"))
			sm.set_shader_parameter("tint1", Color("#77afa5"))
			sm.set_shader_parameter("tint3", Color("#c99a80"))
		"tollana":
			sm.set_shader_parameter("tint0", Color("#b6d486"))
			sm.set_shader_parameter("tint3", Color("#c7cfcc"))
		"heruur":
			sm.set_shader_parameter("tint0", Color("#faaf87"))
			sm.set_shader_parameter("tint1", Color("#fdc799"))
			sm.set_shader_parameter("tint3", Color("#923f2c"))

## Lighting is set before the sky is generated, so shore reflections match the horizon.
static func climate(id: String, e: Environment, sky: ProceduralSkyMaterial, sun: Dictionary) -> void:
	match id:
		"edora":
			_light(sky,e,sun,"3875a0","ffeaba","dfdfef","fce1b6",.0009,.0014,Vector3(-30,44,0),"ffda98",2.18)
		"kheb":
			_light(sky,e,sun,"244c60","a4e7dd","a7c8cd","8cc9bf",.0012,.0028,Vector3(-39,-54,0),"ffe8bf",1.84)
		"langara":
			_light(sky,e,sun,"244580","fae0bd","dadefa","c7c6df",.00084,.0018,Vector3(-33,42,0),"ffdcab",2.14)
		"tollan":
			_light(sky,e,sun, "23172d","c76746","bbc0d9","9d6e66",.0011,.0022,Vector3(-25,112,0),"ffb37e",2.47)
			e.volumetric_fog_emission_energy = .11
		"heliopolis":
			_light(sky,e,sun, "131b35","8097ab","adb6ce","85afc4",.0016,.0024,Vector3(-32,-45,0),"bfdcf2",1.72)
			e.ambient_light_energy = .94
		"cimmeria":
			_light(sky,e,sun, "2b4e67","fed7af","b7cbee","bfd0e3",.001,.0016,Vector3(-22,52,0),"ffddae",2.12)
			e.ambient_light_energy = .89
		"nox":
			_light(sky,e,sun, "23344d","a1ceae","89c7ce","68ae9f",.0011,.0034,Vector3(-35,54,0),"fff2aa",1.72)
			e.volumetric_fog_length = 142.0
			e.adjustment_saturation = 1.05
		"tollana":
			_light(sky,e,sun, "24609d","d4f0f1","bad6f1","b9dade",.00062,.0011,Vector3(-49,-39,0),"fff6dc",1.91)
			e.ambient_light_energy = .85
		"heruur":
			_light(sky,e,sun, "4c3957","f99a67","beb0d5","e08b5c",.00125,.0018,Vector3(-22,-68,0),"ffc389",2.42)
			e.volumetric_fog_length = 180.
			e.adjustment_saturation = .94

static func _light(sky: ProceduralSkyMaterial, e: Environment, sun: Dictionary, zenith: String, horizon: String, fill: String, haze: String, density: float, volume: float, direction: Vector3, key: String, energy: float) -> void:
	sky.sky_top_color = Color(zenith)
	sky.sky_horizon_color = Color(horizon)
	sky.ground_horizon_color = Color(haze).darkened(.23)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(fill)
	e.ambient_light_energy = 1.04
	e.fog_light_color = Color(haze)
	e.fog_density = density
	e.volumetric_fog_density = volume
	e.volumetric_fog_albedo = Color(haze)
	sun.sun_rot = direction
	sun.sun_color = Color(key)
	sun.sun_energy = energy

static func skies(id: String, mat: ShaderMaterial) -> void:
	if not LANDS.has(id):
		return
	mat.set_shader_parameter("world", LANDS[id][0])
	match id:
		"edora": _sky(mat,.27,.62,"a6adca","ffe6ab")
		"kheb": _sky(mat,.58,.64,"538e8c","def8ff")
		"langara": _sky(mat,.42,.65,"8b899d","fff1d6")
		"abydos": _sky(mat,.29,.53,"ac8371","fce2be")
		"cimmeria": _sky(mat,.36,.48,"728995","ffe4c9")
		"tollana": _sky(mat,.41,.76,"93b4bd","feffff")
		"heruur": _sky(mat,.49,.62,"7c3944","ffbb76")
		"nox": _sky(mat,.3,.54,"69a0a2","cae9dd")

static func _sky(mat: ShaderMaterial, cover: float, opacity: float, shade: String, lit: String) -> void:
	mat.set_shader_parameter("cloud_cover", cover)
	mat.set_shader_parameter("cloud_opacity", opacity)
	mat.set_shader_parameter("cloud_shade", Color(shade))
	mat.set_shader_parameter("cloud_light", Color(lit))
