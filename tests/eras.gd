extends Node
## Exercise the production queue itself, including a save while age VI is
## pending. The expedition scene has its own checks for the Atlantis trigger.
var w: World
var sgc: Building
var pictures := false
var failures := 0
var checks := 0

func _ready() -> void:
	pictures = "--pictures" in OS.get_cmdline_user_args()
	GameState.headless = DisplayServer.get_name()=="headless"
	_run.call_deferred()

func _check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",label)
		failures += 1

func _new(data: Dictionary = {}) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	w = World.new()
	w.enable_ai = false
	w.with_ui = pictures
	w.load_data = data
	add_child(w)
	w.set_process(false)
	sgc = w.zones.earth.command_building("tauri")

func _advance(n: int) -> void:
	var err := sgc.queue_age()
	_check(err=="","queue %d · %s" % [n,err])
	_check(sgc.queue_age()!="","one at a time")
	sgc.tick(200.)
	_check(GameState.age("tauri")==n,"age %d"%n)

func _jump(ship: Dictionary) -> float:
	_check(w.orbital.hyperspace(ship,"abydos")=="","jump")
	var duration := float(ship.total)
	w.orbital.tick(duration+.1)
	_check(w.orbital.hyperspace(ship,"earth")=="","return")
	w.orbital.tick(duration+.1)
	return duration

func _run() -> void:
	_new()
	_check(GameState.max_age("tauri")==6 and GameState.max_age("goauld")==4,"limits")
	GameState.set_age("goauld",6)
	_check(GameState.age("goauld")==4 and GameState.age_locked("goauld")!="","no age V for AI")
	_check(GameState.age_name("tauri")=="Réactivation","first age")
	GameState.add_res("tauri","naquadah",13000.)
	_check(sgc.queue_age()!="","no immediate age II")
	var ab: PlanetZone = w.zones.abydos
	var base: PlanetZone = w.zones.area51
	w.place_near("fob","tauri",ab,ab.poi.fob,true)
	GameState.artifacts.cartouche_rubbing = 1
	_advance(2)
	GameState.artifacts.naq_sample = 1
	GameState.artifacts.healing_device = 1
	GameState.planets.abydos.owner = "allied"
	GameState.planets.cimmeria.owner = "tauri"
	_advance(3)
	_check(w.area51_open() and GameState.unit_age("prometheus")==3,"first space programme")
	_check(GameState.building_locked("tauri","shipyard")!="","generator prerequisite")
	GameState.flags.research_naq_generator = true
	w.place_near("naq_generator","tauri",w.zones.earth,sgc.position+Vector3(-20,0,10),true)
	_check(GameState.building_locked("tauri","shipyard")=="","yard unlocked")
	w.place_near("research_complex","tauri",base,base.poi.complex,true)
	var yard := w.place_near("shipyard","tauri",base,Vector3(32,0,4),true)
	_check(yard!=null and yard.queue_unit("prometheus")=="","launch at III")
	yard.tick(200.)
	_check(w.orbital.count_type("tauri","prometheus")==1 and yard.queue_unit("prometheus")!="","ship limit at III")
	var ship: Dictionary = w.orbital.ships_of("tauri").front()
	GameState.planets.abydos.stage = GameState.STAGE_KNOWN
	var normal_time := _jump(ship)
	_check(sgc.queue_age()!="","needs fourth artifact")
	GameState.artifacts.zat = 1
	_advance(4)
	ship.hp -= 100.
	w.orbital.tick(1.)
	_check(is_equal_approx(ship.hp,ship.max_hp-100.+Orbital.REPAIR*2.),"Asgard repairs")
	_check(is_equal_approx(_jump(ship),normal_time*.75),"Asgard speed")
	GameState.artifacts.repository_tablet = 1
	_check(sgc.queue_age()!="","needs third ally")
	GameState.planets.chulak.owner = "tauri"
	_advance(5)
	_check(w.orbital.ship_limit("prometheus")==2,"Ancient technology")
	_check(sgc.queue_age()!="" and not GameState.next_age_reqs("tauri")[0].done,"requires Atlantis")
	if pictures:
		w.hud.banner.hide()
		w.hud.age_panel.toggle()
		await _picture("age")
		w.hud.age_panel.hide()
		w.hud.tech.open()
		_check(w.hud.tech.selected_age==5,"F7 opens at current tier")
		await _picture("tech")
		w.hud.tech.selected_age = 6
		w.hud.tech.refresh()
		await _picture("signal")
		w.hud.tech.selected_age = 3
		w.hud.tech.refresh()
		await _picture("space")
		var list := TechPanel.entries("tauri",3)
		_check(list.any(func(row: Dictionary) -> bool: return row.id=="prometheus"),"cruiser in age III tree")
		w.hud.tech.close()
	GameState.flags.atlantis_link = true
	_check(sgc.queue_age()=="","sixth age unlocked")
	sgc.tick(12.)
	if not pictures:
		var data: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(w)))
		_new(data)
		_check(GameState.age("tauri")==5 and GameState.flags.has("aging_tauri") and sgc.queue.size()==1,"age VI queue preserved")
		ship = w.orbital.ships_of("tauri").front()
	sgc.tick(200.)
	_check(GameState.age("tauri")==6 and w.orbital.ship_limit("prometheus")==3,"Destiny tier")
	_check(is_equal_approx(_jump(ship),normal_time*.5),"final drive")
	_check(GameState.next_age_reqs("tauri").is_empty() and sgc.queue_age()!="","final tier")
	if pictures:
		w.hud.banner.hide()
		w.hud.age_panel.toggle()
		await _picture("destiny")
	else:
		_new(SaveGame.capture(w))
		_check(GameState.age("tauri")==6,"save final age")
	GameState.flags.erase("living_galaxy_v1")
	_check(GameState.max_age("tauri")==4 and GameState.unit_age("prometheus")==4 and GameState.building_age("shipyard")==4,"original campaign")
	print("ERAS ",checks-failures,"/",checks)
	get_tree().quit(int(failures>0))

func _picture(label: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1200,675)
	img.save_jpg("res://qa/screenshots/eras_%s.jpg"%label,.95)
