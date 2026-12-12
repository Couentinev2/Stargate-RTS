extends Node
## Run headless for two full branches, with a renderer for the journal and the ruins.
var checks := 0
var errors := 0
var w: World

func _ready() -> void:
	GameState.headless = DisplayServer.get_name()=="headless"
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		errors += 1
	else:
		print("PASS ",label)

func start(data: Dictionary = {}) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG]=true
	GameState.flags[GalaxyCampaign.PROLOGUE]="done"
	w = World.new()
	w.enable_ai = false
	w.with_ui = not GameState.headless
	w.load_data = data
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true

func run_for(t: float) -> void:
	for i in roundi(t*10.):
		w.sim_tick(.1)

func restore(data: Dictionary) -> void:
	start(bytes_to_var(var_to_bytes(data)))

func visit(id: String, kind: String, p: Vector3) -> Unit:
	var z: PlanetZone = w.zones[id]
	var u := w.spawn_unit(kind,"tauri",z,p)
	w.on_unit_arrived(u,z,"earth")
	z.rebuild_hash()
	z.update_fog(not GameState.headless)
	return u

func route(id: String, p: Vector3) -> bool:
	var z: PlanetZone = w.zones[id]
	var a := z.nearest_free_cell(z.cell_of(z.gate_pos+z.gate_dir*11.))
	var b := z.nearest_free_cell(z.cell_of(p))
	return z.cell_center(b).distance_to(p)<13. and not z.astar.get_id_path(a,b,false).is_empty()

func _run() -> void:
	start()
	if not GameState.headless:
		await _gpu()
	else:
		_both()
	print("Echoes ",checks," checks / ",errors," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if errors else 0)

func _both() -> void:
	run_for(.7)
	check(w.echoes.stage==0 and not w.echoes.choose(true),"no early choice")
	check(w.send_malp("earth","abydos")=="","MALP deployed via real gate")
	for i in 600:
		w.sim_tick(.1)
		if w.echoes.stage==1:
			break
	print("At ",GameState.time," s, signal ",w.echoes.stage," ",w.echoes.source," status ",GameState.stage("abydos")," gate ",w.zones.earth.gate.state)
	var ab: PlanetZone = w.zones.abydos
	check(w.echoes.stage==1 and w.echoes.source=="Le MALP" and GameState.stage("abydos")==GameState.STAGE_SCOUTED,"MALP picks up the echo")
	if w.echoes.stage!=1:
		return
	var probe: Unit
	for u: Unit in ab.units:
		if u.probe:
			probe = u
	if probe==null:
		check(false,"expected probe")
		return
	check(route("abydos",w.echoes.target()),"western route is open")
	probe.order_move(w.echoes.target())
	for i in 1450:
		w.sim_tick(.1)
		if w.echoes.progress>.2:
			break
	check(w.echoes.progress>0. and probe.alive,"probe reaches the gallery unassisted")
	run_for(1.)
	var mark := w.echoes.progress
	probe.position = ab.gate_pos
	probe.order_stop()
	run_for(1.)
	check(w.echoes.progress==mark and mark>0.,"leaving the site pauses the scan")
	probe.position = ab.nearest_free_pos(w.echoes.target())
	restore(SaveGame.capture(w))
	check(is_equal_approx(mark,w.echoes.progress),"partial scan persists")
	run_for(5.)
	check(w.echoes.stage==2 and GameState.stage("cimmeria")==GameState.STAGE_KNOWN,"address decoded without visiting the lab")
	var ci: PlanetZone = w.zones.cimmeria
	visit("cimmeria","malp",ci.poi.village)
	run_for(.9)
	check(w.echoes.stage==2,"the village needs a real visitor")
	var contact := visit("cimmeria","engineer",ci.poi.village)
	run_for(1.5)
	check(w.echoes.stage==3 and w.relief.pending("cimmeria"),"civilian work and the story coexist")
	check(route("cimmeria",w.echoes.target()),"the dial has a navigable approach")
	contact.order_move(w.echoes.target())
	for i in 720:
		w.sim_tick(.1)
		if w.echoes.stage==4:
			break
	check(w.echoes.stage==4,"engineer reaches the dial by road")
	var before := SaveGame.capture(w)
	GameState.flags["accord_cimmeria"] = true
	var route_ci: Dictionary = w.trade.routes.cimmeria
	var load1 := w.trade._cargo("cimmeria",route_ci)
	check(w.echoes.choose(true) and not w.echoes.choose(false),"only one reading")
	check(w.trade._cargo("cimmeria",route_ci)==load1+5 and GameState.stage("nox")>=GameState.STAGE_KNOWN,"village benefit and new address")
	var stock: int = route_ci.stock
	w.trade._unload(ci,route_ci)
	check(route_ci.stock>=stock-10,"local bonus does not consume village stock")
	visit("nox","rifleman",w.zones.nox.poi.grove)
	finish("nox")
	restore(before)
	check(w.echoes.stage==4 and not GameState.flags.has("echo_bell"),"reload choice independently")
	GameState.discover("heliopolis",GameState.STAGE_KNOWN)
	var malp := visit("tollan","malp",w.zones.tollan.gate_pos)
	var test_pos := malp.position+Vector3.RIGHT*(malp.sight+8.)
	check(not malp.zone.is_visible_at(test_pos),"initial sensor range")
	check(w.echoes.choose(false) and w.echoes.destination()=="heliopolis","known address still advances the story")
	malp.zone.update_fog(false)
	check(malp.zone.is_visible_at(test_pos) and not GameState.flags.has("echo_bell"),"expanded sensor range and distinct reward")
	visit("heliopolis","engineer",w.zones.heliopolis.poi.ruins)
	finish("heliopolis")
	start()
	visit("abydos","engineer",w.zones.abydos.poi.cave)
	run_for(6.)
	check(w.echoes.stage==2 and w.echoes.source!="Le MALP","fallback route for players travelling without a MALP")

func finish(id: String) -> void:
	var money := GameState.res("tauri","naquadah")
	w.echoes.tick(.4)
	check(w.echoes.stage==6 and w.echoes.destination()==id and GameState.res("tauri","naquadah")==money+60.,id+" ending pays once")
	restore(SaveGame.capture(w))
	w.echoes.tick(2.)
	check(w.echoes.stage==6 and GameState.res("tauri","naquadah")==money+60. and not w.echoes.choose(true),id+" ending persists")

func shot(label: String) -> void:
	for i in 7:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_jpg("res://qa/screenshots/echo_"+label+".jpg",.95)==OK,"write "+label)

func focus_site(id: String,offset: Vector3) -> void:
	w.set_active_zone(id)
	var z: PlanetZone = w.zones[id]
	var p: Vector3 = w.echoes._sites[id]
	w.cam.focus=p
	w.cam.camera.global_position = z.global_position + p + offset
	w.cam.camera.look_at(z.global_position+p+Vector3.UP*2.35)
	z.update_fog(true)
	z._apply_visibility()

func _gpu() -> void:
	var atlas: GalaxyMap = w.hud.galaxy
	visit("abydos","malp",w.zones.abydos.poi.cave)
	focus_site("abydos",Vector3(7,11,19))
	run_for(2.)
	w.hud.toggle_galaxy()
	check(atlas.quest_site.visible and atlas.signal_btn.visible,"lead in Atlas after MALP scan")
	await shot("scan")
	atlas.quest_site.pressed.emit()
	run_for(5.)
	await shot("cave")
	visit("cimmeria","engineer",w.zones.cimmeria.poi.village)
	run_for(1.)
	visit("cimmeria","rifleman",w.echoes.target()+Vector3(3,0,2))
	focus_site("cimmeria",Vector3(12,9,17))
	run_for(3.)
	await shot("stone")
	w.hud.toggle_galaxy()
	check(atlas.quest_bell.visible and atlas.dispatch.visible,"decision in Atlas alongside the request")
	await shot("choice")
	atlas.quest_bell.pressed.emit()
	check(atlas.selected=="nox" and atlas.probe_btn.visible and not atlas.probe_btn.disabled and atlas._probe_origin=="earth","choice selects newly unlocked address")
	await shot("route")
