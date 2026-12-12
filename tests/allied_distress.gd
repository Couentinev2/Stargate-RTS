extends "res://tests/sgc_visit.gd"

func _run() -> void:
	boot()
	if GameState.headless:
		_access()
		boot()
		for id: String in ["abydos","cimmeria","edora","langara"]:
			_raid(id)
		boot()
		_reinforce()
		boot()
		_mobilize()
	else:
		await _view()
	print("Allied distress ",checks," checks / ",fails," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _advance(seconds: float) -> void:
	for frame in roundi(seconds*10.):
		z.tick(.1,GameState.headless)
		w.distress.tick(.1)

func _accord(id: String) -> void:
	z = w.zones[id]
	GameState.discover(id,GameState.STAGE_EXPLORED,"",false)
	if id=="abydos":
		w.ally_abydos("")
	else:
		GameState.flags["accord_"+id] = true

func _access() -> void:
	w.sim_tick(1.)
	check(w.distress.dossier().is_empty() and not w.distress.accept().is_empty(),"no alliance, no defense contract")
	_accord("nox")
	w.sim_tick(1.)
	check(w.distress.dossier().is_empty(),"the sanctuary stays peaceful")
	_accord("cimmeria")
	GameState.planets.cimmeria.owner = "contested"
	w.distress.tick(1.)
	check(w.distress.dossier().is_empty(),"contested world skipped")
	GameState.planets.cimmeria.owner = ""
	w.sim_tick(1.)
	check(w.distress.dossier().get("state")=="offered","integration with simulation")
	GameState.planets.cimmeria.owner = "goauld"
	check(w.distress.accept()!="","invalidated offer cannot be accepted")
	w.distress.tick(1.)
	check(w.distress.dossier().is_empty(),"invalid offer removed")

func _raiders() -> Array[Unit]:
	var found: Array[Unit] = []
	for u: Unit in z.units:
		if u.alive and w.distress.is_raider(u):
			found.append(u)
	return found

func _raid(id: String) -> void:
	_accord(id)
	w.distress.tick(1.)
	var d := w.distress.dossier()
	check(d.get("id","")==id and d.get("state")=="offered",id+" received offer")
	if d.is_empty():
		return
	check(connected(z.nearest_free_pos(z.gate_pos),d.target),id+" rally point reachable from gate")
	w.distress.tick(1000.)
	check(w.distress.dossier()==d and _raiders().is_empty(),id+" no deadline until accepted")
	var key := "defense_"+id
	check(w.operations.accept(key)=="" and w.operations.accept(key)!="",id+" can start once through the mission desk")
	var old_pop: int = GameState.factions.goauld.pop
	_advance(d.left-2.)
	check(_raiders().is_empty(),id+" deployment grace")
	check(z.is_visible_at(d.point) and w.operations.landmarks(id).any(func(m:Dictionary)->bool: return m.target==d.point),id+" marked allied district")
	_advance(3.)
	check(_raiders().size()==d.count and GameState.factions.goauld.pop==old_pop,id+" dedicated attackers outside AI cap")
	var rows := _raiders()
	check(rows.all(func(u: Unit) -> bool: return not z.is_visible_at(u.position)),id+" attackers hidden on approach")
	for u in rows:
		check(u.pop==0 and u.squad==null and u.is_guard and connected(u.position,d.point),id+" valid approach "+str(u.uid))
	var reserve := w.spawn_unit("jaffa","goauld",z,z.gate_pos)
	reserve.is_guard = true
	GameState.factions.tauri.res.naquadah = 12. if id=="edora" else 120.
	var before := GameState.res("tauri","naquadah")
	for t in 90:
		_advance(1.)
		if w.distress.dossier().state!="active":
			break
	check(w.distress.dossier().state=="lost",id+" undefended village falls")
	check(_raiders().is_empty() and reserve.alive and z.units.has(reserve),id+" unrelated guards remain")
	check(GameState.has_accord(id) and GameState.res("tauri","naquadah")==maxf(0.,before-25.),id+" capped cost, treaty intact")
	w.operations.archive(key)
	_advance(2.)
	check(not z.is_visible_at(d.point),id+" allied radio no longer grants vision")
	w.distress.tick(60.)
	check(w.distress.dossier().is_empty(),id+" no immediate repetition")
	w.distress.tick(430.)

func _reload(id: String) -> void:
	var d := w.distress.dossier()
	var data := bytes_to_var(var_to_bytes(SaveGame.capture(w))) as Dictionary
	boot(data)
	z = w.zones[id]
	check(w.distress.dossier()==d,"reload "+d.state)

func _reinforce() -> void:
	_accord("edora")
	w.distress.tick(1.)
	_reload("edora")
	if w.distress.accept()!="":
		check(false,"accept saved offer")
		return
	_advance(30.)
	_reload("edora")
	var point: Vector3 = w.distress.dossier().target
	_advance(36.)
	_reload("edora")
	check(not _raiders().is_empty(),"saved wave restored")
	var before := GameState.res("tauri","naquadah")
	var team: Array[Unit] = []
	for i in 8:
		var soldier := w.spawn_unit("rifleman","tauri",z,point+Vector3((i%4-1.5)*2.,0,floori(i/4.)*2.))
		soldier.stance = Unit.STANCE_DEFENSIVE
		team.append(soldier)
	_advance(70.)
	check(w.distress.dossier().state=="won","real combat can repel attack")
	check(GameState.res("tauri","naquadah")==before+90. and team.any(func(u:Unit) -> bool: return u.alive and u.xp>=40.),"regional reward and unit experience")
	_reload("edora")
	w.distress.tick(1000.)
	check(GameState.res("tauri","naquadah")==before+90.,"save cannot duplicate reward")
	w.distress.close()
	_accord("langara")
	w.distress.tick(430.)
	w.distress.tick(1.)
	check(w.distress.dossier().get("id","")=="langara","other allies take priority")

func _mobilize() -> void:
	# The longest trek is from the SGC to Nagada. Use only the original
	# roster, real gate transit, normal movement and automatic engagement.
	_accord("abydos")
	w.sim_tick(1.)
	check(w.operations.accept("defense_abydos")=="","accept from the SGC")
	var goal: Vector3 = w.distress.dossier().point
	var team := w.orion.available()
	for u: Unit in w.zones.earth.units:
		if u.type_id=="rifleman":
			team.append(u)
	for u: Unit in team:
		u.order_gate("abydos")
	var directed := {}
	var arrived := {}
	for frame in 2700:
		w.sim_tick(.05)
		for u: Unit in team:
			if not is_instance_valid(u) or not u.alive or u.in_transit or u.zone!=z:
				continue
			if not directed.has(u.uid):
				directed[u.uid]=true
				u.order_move(goal)
			if u.flat_dist(goal)<9.:
				arrived[u.uid]=true
		if not _raiders().is_empty() or GameState.over:
			break
	check(directed.size()==8 and arrived.size()>=4,"reinforcements reach Nagada before the wave")
	for frame in 1800:
		w.sim_tick(.05)
		if w.distress.dossier().state!="active":
			break
	check(w.distress.dossier().state=="won","the starting squad can rescue Nagada")

func _view() -> void:
	_accord("cimmeria")
	w.distress.tick(1.)
	if w.distress.accept()!="":
		check(false,"could not open a call")
		return
	var p: Vector3 = w.distress.dossier().point
	w.jump_to(z.id,p)
	w.cam.focus = p
	w.cam.dist = 55.
	w.cam._t_dist = 55.
	_advance(65.)
	z.update_fog(true)
	z._apply_visibility()
	w.hud._refresh()
	await shot("distress")
	_advance(18.)
	z.update_fog(true)
	z._apply_visibility()
	w.hud._refresh()
	w.hud.objectives._refresh()
	check(w.distress.dossier().occupation>0. and w.distress.dossier().state=="active","visible occupation in progress")
	await shot("occupation")
