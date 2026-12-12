extends "res://tests/sgc_visit.gd"
const Crew=preload("res://scripts/campaign/orion.gd")
const Bar=preload("res://scripts/ui/orion_bar.gd")
func _run()->void:
	boot()
	var initial_pop:=int(GameState.factions.tauri.pop)
	var initial_cap:=int(GameState.factions.tauri.pop_cap)
	check(w.orion.members.is_empty(),"prologue guard")
	GameState.flags[GalaxyCampaign.PROLOGUE]="watch"
	w.orion.tick()
	check(w.orion.members.is_empty(),"no spawn in prologue")
	GameState.flags[GalaxyCampaign.PROLOGUE]="done"
	w._second()
	var list:=w.orion.available()
	check(list.size()==4 and list[0].team>0 and list[0].team==list[3].team,"four active members")
	check(w.team_members(1).size()==4 and list.all(func(u:Unit)->bool:return u.team==1),"SG-1 reserved for the four specialists")
	check(int(GameState.factions.tauri.pop)==initial_pop+4 and int(GameState.factions.tauri.pop_cap)==initial_cap+4,"four reserved berths")
	for u: Unit in list: check(not z.pos_blocked(u.position) and u.stance==Unit.STANCE_DEFENSIVE,"arrival "+u.type_id)
	if GameState.headless: _logic(list)
	else: await _ui(list)
	w.queue_free()
	await get_tree().process_frame
	print("Orion ",checks," checks / ",fails," failures")
	get_tree().quit(1 if fails else 0)

func _ui(list:Array[Unit])->void:
	var bar:=w.hud.orion_bar as Bar
	var pc:=w.controller
	var k:=InputEventKey.new()
	k.pressed=true
	k.keycode=KEY_F9
	for i in 6: await get_tree().process_frame
	w.hud._unhandled_input(k)
	check(pc.own_units().size()==4 and bar.visible,"F9 selects four heroes")
	check(bar.title.text.contains("SG-1") and bar.officers[1].tooltip_text.contains("75 s"),"SG-1 roster shows next recovery")
	check(bar.get_global_rect().end.x<w.hud.sel_panel.global_position.x,"team bar fits")
	await shot("orion_earth")
	bar.general.pressed.emit()
	await shot("orion_general")
	check(bar.drawer.visible and not bar.actions.build.disabled,"HQ choices")
	bar.actions.build.pressed.emit()
	check(not bar.drawer.visible and w.orion.remaining("orion_until")==40,"support started")
	var visit:=w.hud.tour as Tour
	visit.start()
	visit.jump("office")
	check(visit.officer!=null and visit.level==27,"general is present")
	await shot("orion_office")
	visit.finish()
	for i in 4: await get_tree().process_frame
	bar.officers[1].pressed.emit()
	check(pc.own_units()==[list[1]],"portrait selects scholar")
	var ab:PlanetZone=w.zones.abydos
	for i in list.size():
		var u:=list[i]
		w.relocate(u,ab,ab.gate_pos+Vector3(-3.+i*2.,0.,14.))
		u.order_stop()
		w.on_unit_arrived(u,ab,"earth")
	ab.update_fog(true)
	ab._apply_visibility()
	for tick in 7: await get_tree().process_frame
	bar.title.pressed.emit()
	check(w.active_zone==ab and pc.own_units().size()==4,"team across worlds")
	for tick in 15: await get_tree().process_frame
	w.cam.override_active=true
	w.cam.dist=29.
	w.cam._apply()
	await shot("orion_abydos")
	var quick:=InputEventMouseButton.new()
	quick.button_index=MOUSE_BUTTON_LEFT
	quick.pressed=true
	quick.position=Vector2(78,136)
	w.hud.sel_panel._gui_input(quick)
	check(w.orion.cooldown("sg_lead")==40 and pc.own_units().size()==4,"ability button keeps group")
	for id: String in Crew.TEAM:
		check(pc.get_commands().any(func(c:Dictionary)->bool:return c.id==id),"ability "+id)
	pc._key(_key(KEY_I))
	check(w.orion.cooldown("sg_scholar")==45,"read inscription")
	var site:=w.digs.nearest_study(ab,list[1].position)
	check(not site.is_empty(),"site found")
	pc._key(_key(KEY_Y))
	check(list[1].state==Unit.S.MOVE and list[1].cur.pos.distance_to(site.pos)<7.,"study shortcut")
	for u: Unit in list: u.order_stop()
	pc._key(_key(KEY_R))
	check(pc.mode=="patrol","patrol command")
	pc._patrol(ab.gate_pos+Vector3(17.,0.,36.))
	check(list[0].cur.has("patrol") and pc.mode=="normal","patrol destination")
	await shot("orion_route")
	pc._key(_key(KEY_S))
	check(list[0].is_idle(),"stop patrol")
	list[1].die(null)
	for tick in 9: await get_tree().process_frame
	await shot("orion_hospital")
	check(w.orion.recovery("sg_scholar")==75,"injured portrait")
	check(bar.labels[1].text=="75 s" and bar.officers[1].tooltip_text.contains("105 s"),"countdown and next injury are distinct")
	w.hud.menus.help_panel.show()
	await shot("orion_help")
	check(w.hud.menus.help_panel.size.y<1080.,"help fits")

func _key(code:Key)->InputEventKey:
	var k:=InputEventKey.new()
	k.keycode=code
	k.pressed=true
	return k

func _logic(list:Array[Unit])->void:
	var doctor:=list[2]
	var lead:=list[0]
	var survey:=list[1]
	var scout:=list[3]
	var team:=w.orion
	check(team.use("sg_medic")!="" and team.cooldown("sg_medic")==0,"no wasted treatments")
	lead.hp=12.
	lead.last_hit_time=-7.
	team.tick()
	check(lead.hp==17.,"nearby patient")
	check(team.use("sg_medic")=="" and lead.hp==57.,"aid")
	check(team.use("sg_medic")!="" and lead.hp==57.,"cooldown")
	check(team.use("sg_lead")=="" and scout.march_until==12.,"quick march")
	check(team.use("sg_scholar")!="" and team.cooldown("sg_scholar")==0,"no search on Earth")
	check(team.use("sg_scout")=="" and z.temp_reveals.size()>0,"scan")
	check(team.order("train")=="" and team.order("build")!="","one HQ boost")
	var hq:=z.command_building("tauri") as Building
	check(hq._queue_speed({"kind":"unit"})==1.5 and hq._queue_speed({"kind":"upgrade"})==1.,"boost limited to units")
	GameState.time+=41.
	check(hq._queue_speed({"kind":"unit"})==1. and team.remaining("orion_next")==59,"boost expires")
	var lab:=w.place_near("research_lab","tauri",z,Vector3(0,0,-60),true,true)
	check(lab!=null and lab.def.trains.has("archaeologist") and lab.queue_unit("archaeologist")=="","lab training")
	lab.tick(20.)
	check(w.all_units("tauri").any(func(u:Unit)->bool:return u.type_id=="archaeologist"),"trainee created")
	GameState.time+=60.
	lead.order_patrol(Vector3(-11,0,1))
	var returned:=false
	var back:=false
	for i in 200:
		lead.tick(.05)
		if lead.cur.has("patrol") and lead.cur.pos.x>-8: returned=true
		if returned and lead.cur.has("patrol") and lead.cur.pos.x<-8: back=true
	check(returned and back,"patrol two legs")
	lead.order_move(Vector3(-4,0,2),true)
	for i in 230: lead.tick(.05)
	check(lead.is_idle() and not lead.cur.has("patrol"),"queued move exits patrol")
	survey.gain_xp(255.)
	survey.die(null)
	check(team.recovery("sg_scholar")==75,"injury")
	check(team.order("aid")=="" and team.recovery("sg_scholar")==35,"priority evacuation")
	# A unit temporarily out of the zone list must survive a load exactly once.
	var carrier:=w.orbital.spawn_ship("prometheus","tauri","earth")
	scout.in_transit=true
	z.units.erase(scout)
	carrier.troops.append(scout)
	var saved:=SaveGame.capture(w)
	boot(saved)
	check(w.orion.members.size()==3 and w.orion.available().size()==2,"no transit duplicates")
	check(w.orbital.ships.back().troops[0]==w.orion.get_member("sg_scout"),"passenger restored aboard")
	check(not z.temp_reveals.is_empty(),"temporary scan restored")
	check(w.orion.recovery("sg_scholar")==35 and w.orion.remaining("orion_next")==100,"timers restored")
	GameState.time+=36.
	w.orion.tick()
	var revived:=w.orion.get_member("sg_scholar")
	check(revived!=null and revived.rank==1 and revived.xp==255. and revived.hp==revived.max_hp,"veteran returns")
	w.orion.tick()
	check(w.orion.members.size()==4 and w.orion.available().size()==3,"no duplicates after recovery")
	check(revived.team==1 and w.orion.next_recovery("sg_scholar")==105 and w.orion.next_recovery("sg_medic")==75,"injury counter is individual and persists")
	GameState.flags["ability_sg_scholar"]=GameState.time+32.
	revived.die(null)
	check(w.orion.recovery("sg_scholar")==105 and w.orion.cooldown("sg_scholar")==32,"second injury preserves ability timer")
	GameState.time+=105.
	w.orion.tick()
	for seconds in [135,165,165]:
		w.orion.get_member("sg_scholar").die(null)
		check(w.orion.recovery("sg_scholar")==seconds,"progressive recovery "+str(seconds))
		GameState.time+=seconds
		w.orion.tick()
	var infirmary:=w.place_near("infirmary","tauri",z,Vector3(8.,0.,-47.),true,true)
	check(infirmary!=null and w.orion.next_recovery("sg_scholar")==135,"infirmary discount after recovery cap")
	var medic:=w.orion.get_member("sg_medic")
	medic.die(null)
	check(w.orion.recovery("sg_medic")==45 and w.orion.order("aid")=="" and w.orion.recovery("sg_medic")==5,"infirmary plus evacuation order")
	# Model an earlier save, including a regular SG-1 and a hero on a ship.
	var regular:=w.spawn_unit("rifleman","tauri",z,Vector3.ZERO)
	var other:=w.spawn_unit("rifleman","tauri",z,Vector3.ZERO)
	regular.team=1
	other.team=2
	var next:=3
	while not w.team_members(next).is_empty():
		next+=1
	for hero: Unit in w.orion.members.values():
		hero.team=11
	GameState.flags.erase(Crew.RESERVED)
	GameState.flags.erase("injuries_sg_medic")
	var unit_id:=regular.uid
	boot(SaveGame.capture(w))
	check(w.team_members(next).any(func(u:Unit)->bool:return u.uid==unit_id),"old team 1 moves to the first free number")
	check(w.orion.members.values().all(func(u:Unit)->bool:return u.team==1),"legacy roster includes orbital passengers")
	check(w.orion.recovery("sg_medic")==5 and w.orion.next_recovery("sg_medic")==75,"legacy evacuation remains intact")
	GameState.time+=5.
	w.orion.tick()
	check(w.orion.get_member("sg_medic").team==1 and w.orion.get_member("sg_scholar").xp==255.,"team and veteran experience after several recoveries")
