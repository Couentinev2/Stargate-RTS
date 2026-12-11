extends Node
## 200 v 200 battle on Abydos with rendering on. Logs avg / min FPS to qa/logs/stress.txt and quits.
## Run:  godot --path . res://tests/stress_battle.tscn

var world: World
var t: float = 0.0
var frames: int = 0
var worst: float = 0.0
var samples: Array = []
const WARMUP: float = 3.0
const DURATION: float = 20.0

func _ready() -> void:
	GameState.reset(1)
	world = World.new()
	world.enable_ai = false
	world.with_ui = false
	add_child(world)
	for z: PlanetZone in world.zone_list:
		z.reveal_all = true
	world.set_active_zone("abydos")
	var ab: PlanetZone = world.active_zone
	var c: Vector3 = Vector3(20, 0, 20)
	for i: int in 200:
		var type: String = ["rifleman", "rifleman", "heavy", "missile"][i % 4]
		world.spawn_unit(type, "tauri", ab, c + Vector3(float(i % 25) * 2.0 - 25.0, 0, -14.0 - float(i / 25) * 2.0))
	for i: int in 200:
		var type2: String = ["jaffa", "jaffa", "serpent", "jaffa", "glider"][i % 5]
		world.spawn_unit(type2, "goauld", ab, c + Vector3(float(i % 25) * 2.0 - 25.0, 0, 14.0 + float(i / 25) * 2.0))
	world.cam.focus_on(c)
	world.cam._t_dist = 60.0

func _process(delta: float) -> void:
	t += delta
	if t < WARMUP:
		return
	frames += 1
	worst = maxf(worst, delta)
	samples.append(delta)
	if t >= WARMUP + DURATION:
		samples.sort()
		var avg: float = float(frames) / (t - WARMUP)
		var p99: float = float(samples[int(float(samples.size()) * 0.99) - 1])
		var alive: int = world.all_units("tauri").size() + world.all_units("goauld").size()
		var line: String = "stress 200v200: avg %.1f FPS, 1%% low %.1f FPS, min %.1f FPS over %d s (%d units still alive, %dx%d, graphics preset %d)" % [avg, 1.0 / p99, 1.0 / worst, int(DURATION), alive, get_window().size.x, get_window().size.y, Settings.graphics]
		print(line)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/logs"))
		var f: FileAccess = FileAccess.open("res://qa/logs/stress.txt", FileAccess.WRITE)
		f.store_string(line + "\n")
		f.close()
		get_tree().quit()
