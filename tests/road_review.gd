extends Node
## Overhead review of inhabited sites on the original eight planets.
const SITES:={"abydos":"nagada","chulak":"village","cimmeria":"village","tollana":"city","heruur":"village","tollan":"city","heliopolis":"ruins","nox":"grove"}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Road review requires a graphical display.")
		get_tree().quit()
		return
	var output := "res://qa/screenshots/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var failures := 0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600,900))
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG]=true
	var w:=World.new()
	w.with_ui=false
	w.enable_ai=false
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true
	for a in w.artifacts:
		if is_instance_valid(a.beam): a.beam.hide()
	var cam:=w.cam.camera
	for id: String in SITES:
		var z: PlanetZone=w.zones[id]
		w.set_active_zone(id)
		z.reveal_all=true
		z.update_fog(true)
		z._apply_visibility()
		print(id," · ",SITES[id])
		for crop: String in ["town","wide"]:
			var center: Vector3=z.poi[SITES[id]] if crop=="town" else Vector3.ZERO
			w.cam.focus=center
			var d: float={"abydos":117.,"tollana":131.}.get(id,89.) if crop=="town" else z.size*.91
			cam.set_orthogonal(d,.5,950.)
			cam.global_position=z.global_position+center+Vector3(0.,82.,.01)
			cam.look_at(z.global_position+center)
			for i in 7: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var suffix: String="_old" if "--before" in OS.get_cmdline_user_args() else ""
			var file := output+"roads_"+id+"_"+crop+suffix+".jpg"
			if get_viewport().get_texture().get_image().save_jpg(file,.96) != OK:
				push_error("Could not save "+file)
				failures += 1
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(int(failures > 0))
