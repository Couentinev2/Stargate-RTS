extends Node
var w: World
var checks:=0
var fails:=0

func _ready() -> void:
	GameState.headless=DisplayServer.get_name()=="headless"
	_run.call_deferred()

func start(data := {}) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags[GalaxyCampaign.PROLOGUE]="done"
	w=World.new()
	w.enable_ai=false
	w.with_ui=not GameState.headless
	w.load_data=data
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true

func save() -> Dictionary:
	return bytes_to_var(var_to_bytes(SaveGame.capture(w)))

func check(ok: bool, note: String) -> void:
	checks+=1
	if not ok:
		push_error(note)
		fails+=1
	else:
		print("PASS ",note)

func run_for(t: float) -> void:
	for i in roundi(t*10.):
		w.sim_tick(.1)

func _run() -> void:
	start()
	if GameState.headless:
		_check_logic()
	else:
		await _gpu()
	print("Deep space ",checks," checks, ",fails," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _check_logic() -> void:
	check(not w.deep.launch(0) and not w.deep.launch(1),"no early dispatch")
	GameState.set_age("tauri",5)
	GameState.factions.tauri.res.naquadah=999.
	var g: Stargate=w.zones.earth.gate
	g.iris_closed=true
	check(not w.deep.launch(0) and not w.deep.launch(1),"iris protects the operation")
	g.iris_closed=false
	var intruder:=w.spawn_unit("engineer","tauri",w.zones.earth,g.zone.gate_pos+Vector3.BACK*3.)
	check(not w.deep.launch(0),"no firing a vortex into a friendly team")
	intruder.position=g.zone.gate_pos+Vector3.BACK*15.
	check(w.deep.launch(0) and g.address_length()==8,"eight-chevron sequence")
	check(not w.deep.launch(0) and is_equal_approx(GameState.res("tauri","naquadah"),879.),"one payment")
	run_for(3.)
	start(save())
	check(w.deep.jobs.atlantis.state=="resume" and w.deep.launch(0),"prepaid dispatch survives a save")
	g=w.zones.earth.gate
	check(is_equal_approx(GameState.res("tauri","naquadah"),879.),"no extra payment")
	run_for(6.1)
	check(g.chevrons_lit==8 and g.state==Stargate.ST_DIAL,"eighth chevron locks")
	run_for(5.)
	check(w.deep.jobs.atlantis.state=="survey" and g.transits==1,"telemetry through the SGC")
	var left: float=w.deep.jobs.atlantis.left
	start(save())
	check(is_equal_approx(w.deep.jobs.atlantis.left,left),"survey progress restored")
	run_for(24.)
	var ready:=save()
	check(w.deep.resolve(0,true) and not w.deep.resolve(0,false) and GameState.flags.atlantis_link,"one Atlantis program")
	var ship:=w.orbital.spawn_ship("prometheus","tauri","earth")
	ship.hp=100.
	w.deep.tick(1.)
	check(ship.hp==106.,"dock repairs actual ship")
	GameState.set_age("tauri",6)
	check(w.deep.launch(1),"Destiny dispatch")
	run_for(6.8)
	check(w.zones.earth.gate.chevrons_lit==9,"ninth chevron")
	run_for(40.)
	var contact:=save()
	check(w.deep.resolve(1,false),"archive choice")
	var naq:=GameState.res("tauri","naquadah")
	w.deep.tick(1.)
	check(GameState.res("tauri","naquadah")==naq+.5,"matrix income")
	start(contact)
	check(w.deep.resolve(1,true) and GameState.stage("nox")>=GameState.STAGE_SCOUTED,"gate network visibility")
	run_for(3.)
	check(w.zones.nox.is_visible_at(w.zones.nox.gate_pos),"gate relay persistent")
	start(ready)
	check(w.deep.resolve(0,false),"medical branch")
	var helper:=w.spawn_unit("engineer","tauri",w.zones.earth,w.zones.earth.gate_pos+Vector3.LEFT*12.)
	helper.hp=12.
	helper.last_hit_time=-50.
	w.deep.tick(1.)
	check(helper.hp==14.,"remote medical support")
	GameState.end_game(true,"network")
	GalaxyCampaign.continue_after_victory(w)
	check(not GameState.over and GameState.flags.network_secured,"continue after victory")
	start(save())
	run_for(2.)
	check(not GameState.over and GameState.flags.network_secured and GameState.flags.atlantis_link,"extended campaign can be saved and played")

func shot(label: String) -> void:
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_jpg("res://qa/screenshots/deep_"+label+".jpg",.96)==OK,"shot "+label)

func _gpu() -> void:
	var atlas: GalaxyMap=w.hud.galaxy
	GameState.set_age("tauri",5)
	GameState.factions.tauri.res.naquadah=999.
	w.hud.toggle_galaxy()
	check(atlas.expedition_button.visible,"operation available in Atlas")
	atlas.expedition_button.pressed.emit()
	var m:=atlas.mission
	await shot("atlantis")
	m._action.pressed.emit()
	run_for(6.)
	await shot("chevrons")
	run_for(28.)
	atlas._refresh()
	check(m._other.visible,"Atlantis dilemma visible")
	await shot("dilemma")
	m._action.pressed.emit()
	GameState.set_age("tauri",6)
	atlas._refresh()
	m._swap.pressed.emit()
	check(m.route==1,"Destiny tab")
	await shot("destiny")
	m._action.pressed.emit()
	run_for(6.7)
	await shot("nine")
	run_for(41.)
	atlas._refresh()
	m._other.pressed.emit()
	await shot("done")
	check(GameState.flags.has("destiny_link"),"Destiny mission resolved")
	atlas.close()
	check(m._canvas.render_target_update_mode==SubViewport.UPDATE_DISABLED,"remote renderer suspended")
