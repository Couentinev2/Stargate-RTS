extends Node
## Persistent user settings.

signal changed()

var graphics: int = 2 # 0 low, 1 medium, 2 high, 3 ultra
var master_volume: float = 0.8
var sfx_volume: float = 0.9
var ambient_volume: float = 0.6
var music_volume: float = 0.7
var edge_pan: bool = true
var ui_scale: float = 1.0
var cinematic: bool = true
var iris_auto: bool = true
var worker_flee: bool = true
var difficulty: int = 1 # 0 easy 1 normal 2 hard

const PATH: String = "user://settings.cfg"
const KEYS: Array = ["graphics", "master_volume", "sfx_volume", "ambient_volume", "music_volume", "edge_pan", "ui_scale", "cinematic", "iris_auto", "worker_flee", "difficulty"]

func _ready() -> void:
	var cf: ConfigFile = ConfigFile.new()
	if cf.load(PATH) == OK:
		for k: String in KEYS:
			if cf.has_section_key("s", k):
				set(k, cf.get_value("s", k))
	apply()

func save() -> void:
	var cf: ConfigFile = ConfigFile.new()
	for k: String in KEYS:
		cf.set_value("s", k, get(k))
	cf.save(PATH)
	apply()
	changed.emit()

func apply() -> void:
	var root: Window = get_tree().root
	root.content_scale_factor = clampf(ui_scale, 0.7, 1.6)
	var vp: Viewport = get_viewport()
	match graphics:
		0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.75
		1:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
		2:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
		_:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
