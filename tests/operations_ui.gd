extends "res://tests/sgc_visit.gd"

func _key(code: Key) -> void:
	var k:=InputEventKey.new()
	k.pressed=true
	k.keycode=code
	w.hud._unhandled_input(k)

func _run() -> void:
	boot()
	if not GameState.headless:
		await _story()
		await _ops()
	w.queue_free()
	await get_tree().process_frame
	print("Operations UI ",checks," checks / ",fails," failures")
	get_tree().quit(1 if fails else 0)

func _story() -> void:
	Settings.cinematic=true
	GameState.flags[GalaxyCampaign.PROLOGUE]="watch"
	for i in 900:
		w.sim_tick(.05)
		if GalaxyCampaign.prologue_stage()=="defend" and GameState.time>11.: break
	check(z.gate.visitor!=null,"visitor appears in a normal game")
	for i in 14: await get_tree().process_frame
	await shot("ops_intro")
	for i in 700:
		w.sim_tick(.05)
		if GalaxyCampaign.prologue_stage()=="done" and z.gate.state==Stargate.ST_IDLE: break
	check(w.orion.available().size()==4,"garrison clears the gate")
	var b: Control=w.hud.briefing
	await get_tree().process_frame
	await get_tree().process_frame
	check(b.visible and w.paused and not w.hud.root.visible,"briefing automatically holds the simulation")
	b.t=1.45
	await shot("ops_valmont")
	b.t=6.
	await shot("ops_sg1")
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.keycode=KEY_SPACE
	b._input(ev)
	check(not b.visible and not w.paused and w.hud.root.visible and not w.cam.override_active,"skip to live world")
	for i in 6: await get_tree().process_frame
	check(w.hud.missions.entry.visible,"desk available")
	_key(KEY_F9)
	check(w.controller.own_units().size()==4,"F9 selects the four officers")
	await shot("ops_hud")
	w.hud.orion_bar.general.pressed.emit()
	w.hud.orion_bar.drawer.find_child("Missions",true,false).pressed.emit()
	check(w.hud.missions.visible and not w.hud.orion_bar.drawer.visible,"Valmont drawer opens desk")
	_key(KEY_ESCAPE)
	_key(KEY_O)
	check(w.hud.missions.visible and w.hud.missions.key=="survey_abydos","first mission by keyboard")
	w.hud.missions.locate.pressed.emit()
	check(w.hud.galaxy.visible and w.hud.galaxy.selected=="abydos","unscouted mission opens atlas")
	w.hud.galaxy.close()

func _ops() -> void:
	GameState.discover("chulak",GameState.STAGE_SCOUTED)
	w.freight.tick(.1)
	w.operations.tick(.4)
	var board: Control=w.hud.missions
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	w.hud.alerts_box.get_child(-1).gui_input.emit(click)
	check(board.visible and board.key=="cargo_chulak","Valmont alert opens relevant mission")
	board.close()
	var atlas: GalaxyMap=w.hud.galaxy
	atlas.open()
	atlas.selected="chulak"
	atlas._refresh()
	check(atlas.raid_button.visible,"reports entry")
	atlas.raid_button.pressed.emit()
	check(board.visible and not atlas.visible and board.key=="cargo_chulak","open contract via atlas")
	check(not w.freight.visible("chulak") and w.operations.get_card(board.key).target==w.freight.rendezvous("chulak"),"no tracking through fog")
	await shot("ops_board")
	board.primary.pressed.emit()
	check(w.operations.get_card(board.key).state=="active" and w.phase.cooldown()==0,"accepting does not dispatch")
	board._choose("mine_chulak")
	await shot("ops_mine")
	board.primary.pressed.emit()
	w.operations.tick(.3)
	check(w.freight._mine(w.zones.chulak).get_node_or_null("MissionTarget")!=null,"strategic target is labeled")
	_key(KEY_ESCAPE)
	check(not w.hud.modal_open(),"escape closes board")
	var pc:=w.controller
	pc.select(w.orion.available(z))
	for c in pc.get_commands():
		if c.id=="gate": c.fn.call()
	var dial: DialDialog=w.hud.dial
	check(dial.visible and dial.phase_button.visible,"crew gate picker has phase option")
	dial.phase_button.button_pressed=true
	var choice: Button
	for b: Button in dial.list.get_children():
		if b.get_meta("dest","")=="chulak": choice=b
		else: check(b.disabled,"only valid destinations")
	await shot("ops_dial")
	check(choice and not choice.disabled,"can depart for Chulak")
	if choice: choice.pressed.emit()
	check(not dial.visible and w.phase.cooldown()==80,"phase order straight from gate picker")
	for u: Unit in w.orion.available():
		check(u.cur.get("phase_route",false),"correct route "+u.type_id)
	w.hud.open_dial_dialog("Destination du MALP",func(_id:String) -> void: pass)
	check(not dial.phase_button.visible and not dial.phase_button.button_pressed,"no phase on probe")
	dial.close()
	GameState.discover("cimmeria",GameState.STAGE_EXPLORED,"",false)
	GameState.flags["accord_cimmeria"]=true
	w.distress.tick(1.)
	board.open()
	check(board.visible and board.key=="defense_cimmeria","incoming defense has priority")
	await shot("ops_defense")
	board.primary.pressed.emit()
	check(w.distress.dossier().get("state","")=="active","start timer by accepting")
	board.locate.pressed.emit()
	check(w.active_zone.id=="cimmeria" and not board.visible,"camera jumps to village")
	var ch: PlanetZone=w.zones.chulak
	w.set_active_zone("chulak")
	var cargo:=w.freight.target("chulak")
	var soldier:=w.spawn_unit("rifleman","tauri",ch,cargo+Vector3.RIGHT*7.)
	ch.update_fog(true)
	ch._apply_visibility()
	w.cam.focus_on(cargo)
	pc.select([soldier])
	await get_tree().process_frame
	var screen:=w.cam.to_screen(cargo+Vector3.UP*1.35)
	check(pc.action_at(screen).get("icon")=="naquadah","context hint over hostile freight")
	check(pc.get_commands().any(func(c: Dictionary) -> bool: return c.id=="intercept" and c.hotkey=="U"),"U in command card")
	pc._context_order(screen,false)
	check(soldier.state!=Unit.S.IDLE,"context order sent")
