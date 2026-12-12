extends Node
## --headless res://tests/relief.tscn  (or run with a GPU for the Atlas checks)
var w: World
var checks := 0
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)
	else:
		print("ok ",what)

func start(data: Dictionary = {}, legacy := false) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	if not legacy:
		GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags[GalaxyCampaign.PROLOGUE] = "done"
	w = World.new()
	w.load_data = data
	w.with_ui = not GameState.headless
	w.enable_ai = false
	add_child(w)
	w.set_process(false)
	w.cam.override_active = true

func travel(zone: String, key: String) -> Unit:
	var z: PlanetZone = w.zones[zone]
	var u := w.spawn_unit("engineer","tauri",z,z.poi[key])
	w.on_unit_arrived(u,z,"earth")
	z.rebuild_hash()
	z.update_fog(not GameState.headless)
	return u

func frames(n: int) -> void:
	for i in n:
		w.sim_tick(.1)

func shot(label: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/screenshots"))
	get_viewport().get_texture().get_image().save_jpg("res://qa/screenshots/living_"+label+".jpg",.95)

func _run() -> void:
	GameState.headless = DisplayServer.get_name() == "headless"
	if not GameState.headless:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1600,900))
	start()
	check(w.living(),"new campaign uses living terrain")
	var ab: PlanetZone = w.zones.abydos
	var probe := w.spawn_unit("malp","tauri",ab,ab.poi.nagada)
	w.on_unit_arrived(probe,ab,"earth")
	frames(15)
	check(not w.relief.pending("abydos"),"a probe alone cannot accept a distress call")
	var worker := travel("abydos","nagada")
	frames(17)
	check(w.relief.pending("abydos"),"Nagada calls on first contact")
	if not GameState.headless:
		w.set_active_zone("abydos")
		w.hud.toggle_galaxy()
		var atlas: GalaxyMap = w.hud.galaxy
		check(atlas.dispatch.visible and atlas.dispatch_primary.visible,"Atlas offers a choice")
		await shot("call")
		atlas.dispatch_primary.pressed.emit()
		frames(60)
		await shot("work")
		atlas.dispatch_reach.pressed.emit()
		check(not atlas.visible and w.active_zone == ab,"call centers the correct planet")
		await shot("nagada")
		print("Atlas checks ", checks, ", failures ", failures)
		w.queue_free()
		await get_tree().process_frame
		get_tree().quit(1 if failures else 0)
		return
	check(w.relief.choose("abydos",false) == "","accept local reconstruction")
	frames(60)
	var progress: float = w.relief.save().jobs.abydos.work
	check(progress > 5.,"engineer working")
	worker.position = ab.gate_pos + Vector3.BACK*13.
	frames(18)
	check(is_equal_approx(w.relief.save().jobs.abydos.work,progress),"work pauses if engineer leaves")
	worker.position = ab.nearest_free_pos(ab.poi.nagada)
	var data := SaveGame.capture(w)
	start(data)
	check(is_equal_approx(w.relief.save().jobs.abydos.work,progress),"progress survives save")
	frames(110)
	check(not w.relief.pending("abydos") and w.trade.routes.abydos.aid,"aid improves local trade once")
	check(w.relief.choose("abydos",true)!="","no duplicate aid")
	travel("cimmeria","village")
	frames(19)
	GameState.factions.tauri.res.naquadah=29.
	check(w.relief.choose("cimmeria",true)!="" and w.relief.pending("cimmeria"),"cannot pay with insufficient balance")
	GameState.factions.tauri.res.naquadah=35.
	check(w.relief.choose("cimmeria",true)=="" and GameState.res("tauri","naquadah")==5.,"aid costs exactly 30")
	travel("chulak","village")
	frames(24)
	check(w.relief.pending("chulak"),"rebels request evacuation")
	var gate: Stargate = w.zones.earth.gate
	gate.iris_closed = true
	check(w.relief.choose("chulak",false)!="" and not gate.is_busy(),"closed iris blocks dispatch")
	gate.iris_closed = false
	GameState.factions.tauri.pop_cap = 10
	check(w.relief.choose("chulak",false)!="" and not gate.is_busy(),"housing checked before contacting refugees")
	w.place_near("fob","tauri",w.zones.abydos,w.zones.abydos.poi.fob,true,true)
	GameState.factions.tauri.pop_cap = 100
	check(w.relief.choose("chulak",false)=="","authorised evacuation starts")
	check(gate.src_id=="chulak" and gate.state == Stargate.ST_INCOMING,"real incoming connection on Earth")
	frames(69)
	check(w.relief.save().jobs.chulak.sent==1,"first traveller uses the wormhole")
	data=SaveGame.capture(w)
	start(data)
	GameState.factions.tauri.pop_cap=100
	check(w.zones.earth.units.filter(func(u: Unit) -> bool: return u.type_id == "slave" and u.faction == "tauri").size()==1,"pending arrival restored once")
	frames(45)
	var retry: String = w.relief.choose("chulak",false)
	check(retry=="","resume interrupted crossing "+retry)
	frames(100)
	check(w.zones.earth.units.filter(func(u: Unit) -> bool: return u.type_id == "slave" and u.faction == "tauri").size()==2 and not w.relief.pending("chulak"),"second traveller joins the first, no duplication")
	check(w.relief.choose("chulak",false)!="","cannot reclaim civilians")
	travel("tollan","city")
	frames(24)
	GameState.factions.tauri.res.naquadah=50.
	check(w.relief.choose("tollan",true)=="" and w.rivalry.save().sites.tollan.aided and GameState.res("tauri","naquadah")==20.,"support the local uprising once")
	start({},true)
	GameState.flags[GalaxyCampaign.FLAG] = true
	data = SaveGame.capture(w)
	start(data)
	check(not w.living() and not w.zones.abydos.poi.has("bridge") and w.trade.routes.is_empty() and w.relief.dossier("abydos").is_empty(),"pre-update save keeps legacy rules")
	print("Relief checks ",checks,", failures ",failures)
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
