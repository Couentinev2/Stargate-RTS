extends Node
## Dev / QA screenshot helper. `--shot=<zone>` grabs one planet; `--screenshot-tour` does the full tour (added in M7).

var main: Node
var single: String = ""

func begin(m: Node, shot: String) -> void:
	main = m
	single = shot
	_run.call_deferred()

func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/screenshots"))
	img.save_png("res://qa/screenshots/%s.png" % name)
	print("saved ", name)

func _run() -> void:
	var w: World = main.world
	await _wait(10)
	var list: Array = DataDB.planet_order if single == "all" else [single]
	for id: String in list:
		for z: PlanetZone in w.zone_list:
			z.reveal_all = true
		w.set_active_zone(id)
		await _wait(70)
		await _save("dev_%s" % id)
		w.cam._t_dist = 26.0
		w.cam._t_focus = w.active_zone.gate_pos + Vector3(0, 0, 6)
		await _wait(50)
		await _save("dev_%s_close" % id)
	get_tree().quit()
