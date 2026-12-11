extends Node
## 200 v 200 battle on Abydos with rendering on. Logs avg / min FPS to qa/logs/stress.txt and quits.
## Run:  godot --path . res://tests/stress_battle.tscn

var world: World
var t: float = 0.0
var frames: int = 0
var worst: float = 0.0
var samples: Array = []
var cpu_ms: float = 0.0
var gpu_ms: float = 0.0
var draws: float = 0.0
const WARMUP: float = 3.0
const DURATION: float = 20.0

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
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
	# two capital ships fighting overhead (weather is on by default for the active planet)
	world.orbital.spawn_ship("prometheus", "tauri", "abydos")
	world.orbital.spawn_ship("hatak", "goauld", "abydos")
	world.cam.focus_on(c)
	world.cam._t_dist = 60.0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(delta: float) -> void:
	t += delta
	if t < WARMUP:
		world.prof_sim_us = 0
		Unit.prof_anim_us = 0
		return
	frames += 1
	cpu_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	worst = maxf(worst, delta)
	samples.append(delta)
	if t >= WARMUP + DURATION:
		samples.sort()
		var avg: float = float(frames) / (t - WARMUP)
		var p99: float = float(samples[int(float(samples.size()) * 0.99) - 1])
		var alive: int = world.all_units("tauri").size() + world.all_units("goauld").size()
		var line: String = "stress 200v200 + 2 capital ships + weather: avg %.1f FPS, 1%% low %.1f FPS, min %.1f FPS over %d s (%d units still alive, %dx%d, graphics preset %d)" % [avg, 1.0 / p99, 1.0 / worst, int(DURATION), alive, get_window().size.x, get_window().size.y, Settings.graphics]
		line += "\n  per frame: process %.1f ms, GPU %.1f ms, %.0f draw calls" % [cpu_ms / frames, gpu_ms / frames, draws / frames]
		line += "\n  sim tick %.1f ms (of which unit visuals %.1f ms)" % [float(world.prof_sim_us) / 1000.0 / frames, float(Unit.prof_anim_us) / 1000.0 / frames]
		print(line)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/logs"))
		var f: FileAccess = FileAccess.open("res://qa/logs/stress.txt", FileAccess.WRITE)
		f.store_string(line + "\n")
		f.close()
		get_tree().quit()
