extends "res://tests/sgc_visit.gd"
## Mission accounting across real campaign systems and save snapshots. The longer
## battle simulations live in freight.gd and allied_distress.gd. Here we isolate
## handoffs to the board so trade, mining and planetary income cannot mask a bug.
const SURVEY := "survey_abydos"
const CARGO := "cargo_chulak"
const CALL := "defense_abydos"

func _run() -> void:
	boot()
	_orders()
	_study()
	_prepare()
	_reload()
	_settle()
	_demolitions()
	_defend()
	_archive()
	w.queue_free()
	await get_tree().process_frame
	print("OPERATIONS ",checks-fails,"/",checks)
	get_tree().quit(int(fails>0))

func _ore() -> float:
	return GameState.res("tauri","naquadah")

func _state(key: String) -> String:
	return w.operations.get_card(key).get("state","")

func _accept(key: String) -> void:
	check(_state(key)=="offered" and w.operations.accept(key)=="",key+" accepted")
	check(_state(key)=="active" and w.operations.accept(key)!="",key+" cannot accept twice")

func _reload() -> void:
	var original := _ore()
	var data: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(w)))
	boot(data)
	check(_ore()==original,"snapshot does not mint ore")

func _orders() -> void:
	GameState.flags[GalaxyCampaign.PROLOGUE] = "watch"
	check(w.operations.cards().is_empty() and w.operations.accept(SURVEY)!="","no contracts during prologue")
	GameState.flags[GalaxyCampaign.PROLOGUE] = "done"
	w.sim_tick(1.)
	check(w.operations.cards().size()==1 and _state(SURVEY)=="offered","survey available first")
	check(w.operations.accept(CARGO)!="" and w.operations.accept(CALL)!="","no reconnaissance or alliance yet")
	_accept(SURVEY)
	w.operations.archive(SURVEY)
	check(_state(SURVEY)=="active" and "[Y]" in w.operations.hint("abydos"),"active survey cannot be archived")
	for id: String in w.freight.WORLDS:
		GameState.discover(id,GameState.STAGE_SCOUTED,"",false)
	w.sim_tick(.3)
	check(w.operations.cards().size()==7,"one survey and two contracts per scouted hostile world")
	for id: String in w.freight.WORLDS:
		var cargo := w.operations.get_card("cargo_"+id)
		var mine := w.operations.get_card("mine_"+id)
		check(cargo.get("reward")==25 and mine.get("reward")==90 and cargo.uid==mine.uid,id+" offers bound to same mine")
		check(cargo.target==w.freight.rendezvous(id) and cargo.target!=w.freight.target(id),id+" fogged freight only shows the road")
		check(w.operations.landmarks(id).is_empty(),id+" no unsolicited markers")

func _study() -> void:
	z = w.zones.abydos
	GameState.discover(z.id,GameState.STAGE_EXPLORED,"",false)
	var site: Dictionary = w.digs.sites_of(z)[0]
	var nadir := w.orion.get_member("sg_scholar")
	w.relocate(nadir,z,w.digs.approach(site))
	nadir.order_stop()
	z.rebuild_hash()
	z.update_fog(false)
	check(w.operations.get_card(SURVEY).target==site.pos,"known site becomes survey target")
	for i in 9: w.digs.tick()
	w.operations.tick(1.)
	check(not site.done and _state(SURVEY)=="active","unfinished work does not complete survey")
	w.digs.tick()
	var before := _ore()
	w.operations.tick(1.)
	check(site.done and _state(SURVEY)=="won" and _ore()==before+40.,"Nadir's dig and Valmont's survey pay separately")
	w.operations.tick(1.)
	check(_ore()==before+40. and w.operations.accept(SURVEY)!="","survey reward once")

func _capture() -> void:
	z = w.zones.chulak
	var p := w.freight.target(z.id)
	var soldier := w.spawn_unit("rifleman","tauri",z,p)
	z.rebuild_hash()
	z.update_fog(false)
	check(w.operations.get_card(CARGO).target==p,"visible cargo can be located")
	for u: Unit in z.units.duplicate():
		if w.freight.is_escort(u): u.die(soldier)
	var before := _ore()
	var xp:=soldier.xp
	w.freight.tick(5.9)
	w.operations.tick(.3)
	check(_ore()==before,"no early payout")
	w.freight.tick(.1)
	check(_ore()==before+75.,"base payout independent of contract")
	check(soldier.xp==xp+40.,"ordinary infantry receive field experience")

func _prepare() -> void:
	_capture()
	_accept(CARGO)
	w.operations.tick(.3)
	check(_state(CARGO)=="active" and "[U]" in w.operations.hint("chulak"),"prior cargo not credited retroactively")
	for key: String in ["mine_chulak","mine_heruur","cargo_heruur","mine_tollan","cargo_tollan"]:
		_accept(key)
	check(w.operations.landmarks("tollan").size()==2,"accepted pair marks mine and rendezvous")
	w.ally_abydos("")
	w.distress.tick(1.)
	check(w.operations.cards().front().key==CALL,"ally call receives priority")
	_accept(CALL)
	check(w.operations.hint("abydos")==w.distress.dossier().text,"defense hint and mission refer to one call")
	w.freight.tick(76.)
	w.freight.tick(.1)
	_capture()
	check(w.freight.captured("chulak")==2 and _state(CARGO)=="active","save in interval between loot and bonus")

func _settle() -> void:
	var before := _ore()
	check(_state(SURVEY)=="won" and _state(CALL)=="active","survey and ally call restored")
	check(w.freight.captured("chulak")==2 and _state(CARGO)=="active","cargo baseline and capture count restored")
	w.operations.tick(.3)
	check(_state(CARGO)=="won" and _ore()==before+25.,"pending bonus paid on restore")
	w.operations.tick(1.)
	check(_ore()==before+25. and w.operations.accept(CARGO)!="","no duplicate cargo bonus")
	check(_state("mine_chulak")=="active" and "Veine noire" in w.operations.hint("chulak"),"mine still available after capture")

func _demolitions() -> void:
	var before := _ore()
	for id: String in ["chulak","heruur","tollan"]:
		var area: PlanetZone = w.zones[id]
		var mine := w.freight._mine(area)
		var player := id!="tollan"
		var attacker := w.spawn_unit("rifleman" if player else "jaffa","tauri" if player else "goauld",area,mine.position)
		var backup:=w.place_near("goauld_mine","goauld",area,area.gate_pos+Vector3.RIGHT*42.,true)
		mine.die(attacker)
		check(backup and w.freight._mine(area)==null,"another mine cannot take over "+id)
		w.freight.tick(.1)
		w.operations.tick(.3)
		if player: before += 90.
		check(_ore()==before and _state("mine_"+id)==("won" if player else "lost"),id+" mine credit belongs to attacker")
		check(_state("cargo_"+id)==("won" if id=="chulak" else "lost"),id+" queues cancelled only while incomplete")
		check(not w.freight.active(id) and w.operations.landmarks(id).is_empty(),id+" route and markers withdrawn")
		w.operations.tick(.3)
		check(_ore()==before,id+" no duplicate payout or cancellation penalty")

func _defend() -> void:
	z = w.zones.abydos
	var call := w.operations.get_card(CALL)
	check(call.state=="active" and w.operations.landmarks(z.id).front().target==call.target,"saved defense rally restored")
	w.distress.tick(call.left+1.)
	var defender := w.spawn_unit("rifleman","tauri",z,call.target)
	var count := 0
	for u: Unit in z.units.duplicate():
		if w.distress.is_raider(u):
			u.die(defender)
			count += 1
	var before := _ore()
	w.distress.tick(1.)
	w.operations.tick(1.)
	check(count>0 and _state(CALL)=="won" and _ore()==before+90.,"board reflects one successful defense payment")

func _archive() -> void:
	var before := _ore()
	for card in w.operations.cards():
		check(card.state in ["lost","won"],card.key+" terminal state")
		w.operations.archive(card.key)
		check(_state(card.key)=="" and w.operations.accept(card.key)!="",card.key+" filed and unavailable")
	check(w.operations.cards().is_empty() and w.distress.dossier().is_empty(),"board cleared and defense call closed")
	_reload()
	w.distress.tick(1.)
	w.operations.tick(1.)
	check(w.operations.cards().is_empty() and w.operations.hint("abydos")=="","archive survives reload")
	check(_ore()==before,"no new payment after filing")
