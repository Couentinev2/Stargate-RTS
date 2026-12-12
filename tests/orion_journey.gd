extends "res://tests/echoes.gd"
## End-to-end expedition. No teleporting, unit spawning, forced casualties,
## instant travel or direct changes to the campaign after starting the game.
const STEP := 1.0/30.0

func _run() -> void:
	seed(2400)
	var difficulty:=2 if "--hard" in OS.get_cmdline_user_args() else 1
	GameState.reset(difficulty)
	GameState.flags[GalaxyCampaign.FLAG]=true
	w=World.new()
	w.with_ui=false
	w.enable_ai="--ai" in OS.get_cmdline_user_args()
	print("AI director active · ",w.enable_ai)
	add_child(w)
	w.set_process(false)
	w.controller=PlayerController.new()
	w.add_child(w.controller)
	w.controller.setup(w)
	w.controller.set_process(false)
	_journey()
	if errors:
		for u in w.orion.available():
			print(u.type_id," ",u.zone.id," ",u.position," ",u.state," ",u.hp," ",u.in_transit)
		print("Earth gate ",w.zones.earth.gate.state," · Abydos ",w.zones.abydos.gate.state)
	print("Orion Journey · ",checks," checks / ",errors," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if errors else 0)

func _until(when: Callable, limit: float, note: String) -> bool:
	for i in ceili(limit/STEP):
		if GameState.over or when.call(): break
		w.sim_tick(STEP)
	var ok: bool = when.call() and not GameState.over
	check(ok,"%0.1fs · %s" % [GameState.time,note])
	return ok

func _journey() -> void:
	var earth: PlanetZone=w.zones.earth
	var ab: PlanetZone=w.zones.abydos
	check(GalaxyCampaign.prologue_stage()=="watch" and w.orion.available().is_empty(),"normal campaign opening")
	if not _until(func() -> bool: return earth.count_units("goauld")==3,18.,"incursion through the gate"): return
	if not _until(func() -> bool: return GalaxyCampaign.prologue_stage()=="done",75.,"garrison clears the gate"): return
	if not _until(func() -> bool: return w.orion.available(earth).size()==4,4.,"SG-1 reporting for duty"): return
	var squad:=w.orion.available(earth)
	var nadir: Unit=w.orion.get_member("sg_scholar")
	check(GameState.stage("abydos")==GameState.STAGE_KNOWN,"address on file, no survey yet")
	check(w.operations.accept("survey_abydos").is_empty(),"accept the first survey from Valmont")
	check(w.send_malp("earth","abydos").is_empty(),"MALP dispatched")
	if not _until(func() -> bool: return GameState.stage("abydos")>=GameState.STAGE_SCOUTED,60.,"first MALP on Abydos"): return
	check(ab.units.any(func(u: Unit) -> bool: return u.probe and u.alive and u.faction=="tauri" and not u.in_transit),"real probe present")
	for u in squad: u.order_gate("abydos")
	if not _until(func() -> bool: return w.orion.available(ab).size()==4,85.,"all four crossed to Abydos"): return
	w.jump_to("abydos",ab.gate_pos)
	check(GameState.stage("abydos")==GameState.STAGE_EXPLORED and w.active_zone==ab,"human contact")
	check(GameState.stage("edora")>=GameState.STAGE_KNOWN,"Edora appears in Atlas")
	check(w.orion.use("sg_scholar").is_empty(),"Nadir reads the glyphs")
	var site:=w.digs.nearest_study(ab,nadir.position)
	check(not site.is_empty(),"new site charted")
	if site.is_empty(): return
	print("Approach ",w.digs.approach(site)," to ",site.pos)
	w.controller.select(squad)
	w.controller._nearest_dig()
	if not _until(func() -> bool: return site.progress>0.,90.,"crew reaches the site"): return
	check(nadir.flat_dist(site.pos)<=DigSites.STUDY_RADIUS and site.rate==3,"Nadir works alongside his escort")
	if not _until(func() -> bool: return site.done,25.,"Nadir finishes translating"): return
	check(DigSites.translated(site) and w.digs.found()==1 and site.result.contains("Traduction"),"translation reward recorded")
	if not _until(func() -> bool: return w.operations.get_card("survey_abydos").get("state")=="won",2.,"survey mission settled"): return
	w.operations.archive("survey_abydos")
	check(w.operations.get_card("survey_abydos").is_empty(),"finished survey filed")
	for u in squad: u.order_gate("earth")
	if not _until(func() -> bool: return w.orion.available(earth).size()==4,120.,"SG-1 returns through the gate"): return
	check(squad.all(func(u: Unit) -> bool: return is_instance_valid(u) and w.orion.get_member(u.type_id)==u and u.zone==earth and u.alive and not u.in_transit),"same four units back in service")
	check(earth.has_command("tauri") and not GameState.over,"expedition still running")
