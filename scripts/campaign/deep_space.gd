extends RefCounted
## Two remote operations. No additional PlanetZone or player unit is created.
## The live Earth gate carries a dedicated expedition and its telemetry.
const ROUTES := ["atlantis","destiny"]
const NAMES := ["Atlantis","Destinée"]
const COST := [120,180]
const WAIT := [24.,36.]
var _w: World
var jobs := {}
var _pulse := 0.

func setup(w: World, saved: Dictionary) -> void:
	_w = w
	if not w.living():
		return
	jobs = saved.get("jobs",{}).duplicate(true)
	_pulse = float(saved.get("pulse",0.))
	for id: String in ROUTES:
		if not jobs.has(id):
			jobs[id] = {"state":"ready","left":0.,"choice":""}
		# Saves close outstanding connections. Preserve the prepaid dispatch.
		if jobs[id].state=="dial":
			jobs[id].state="resume"

func save() -> Dictionary:
	return {"jobs":jobs.duplicate(true),"pulse":_pulse}

func available(i: int) -> bool:
	return i>=0 and i<2 and _w.living() and GameState.age("tauri")>=5+i and (i==0 or GameState.flags.has("atlantis_link"))

func blocked(i: int) -> String:
	if not available(i):
		return "Âge V requis." if i==0 else "Terminez Atlantis et atteignez l’âge VI."
	if GameState.over:
		return "Partie terminée."
	var job: Dictionary = jobs[ROUTES[i]]
	if job.state not in ["ready","resume"]:
		return "Une liaison est déjà établie."
	var z: PlanetZone = _w.zones.earth
	if z.gate.is_busy() or not _w.dial_queue.is_empty():
		return "La Porte du SGC doit être libre."
	if z.gate.iris_closed:
		return "Ouvrez l’iris au SGC."
	for u: Unit in z.units:
		if u.alive and not u.flying and u.faction=="tauri" and z.in_kawoosh_zone(u.position):
			return "Éloignez les unités du seuil au SGC."
	if job.state=="ready" and GameState.res("tauri","naquadah")<COST[i]:
		return "Naquadah insuffisant."
	return ""

func launch(i: int) -> bool:
	if not blocked(i).is_empty():
		return false
	var id: String = ROUTES[i]
	var job: Dictionary = jobs[id]
	if job.state=="ready" and not GameState.spend("tauri",{"naquadah":COST[i]}):
		return false
	job.state = "dial"
	_w.zones.earth.gate.begin_dial(id,"tauri")
	EventBus.alert.emit("Composition intergalactique · %s" % NAMES[i],"info","earth",_w.zones.earth.gate_pos)
	return true

func resolve(i: int, first: bool) -> bool:
	if not available(i) or GameState.over:
		return false
	var job: Dictionary = jobs[ROUTES[i]]
	if job.state!="choice":
		return false
	job.state="done"
	if i==0:
		job.choice="docks" if first else "medicine"
		GameState.flags.atlantis_link=true
	else:
		job.choice="relay" if first else "archive"
		GameState.flags.destiny_link=true
		if first:
			for id: String in DataDB.planet_order:
				var z: PlanetZone = _w.zones[id]
				if z.gate!=null and id!="earth":
					GameState.discover(id,GameState.STAGE_SCOUTED,"",false)
					z.add_temp_reveal(z.gate_pos,41.,2.)
		else:
			GameState.add_res("tauri","naquadah",300.,false,"Archives du Destinée")
	Audio.play_ui("fanfare",.73)
	EventBus.alert.emit("Expédition terminée · %s" % NAMES[i],"discovery","earth",_w.zones.earth.gate_pos)
	return true

func _boons() -> void:
	if jobs.atlantis.choice=="docks":
		for ship: Dictionary in _w.orbital.ships:
			if ship.faction=="tauri" and ship.state=="orbit" and ship.hp>0 and _w.orbit_control(ship.loc)=="tauri":
				ship.hp=minf(ship.max_hp,ship.hp+6.)
	elif jobs.atlantis.choice=="medicine":
		for z: PlanetZone in _w.zone_list:
			if not z.has_command("tauri"):
				continue
			for u: Unit in z.units:
				if u.alive and u.faction=="tauri" and not u.in_transit and not u.probe and not u.flying and GameState.time-u.last_hit_time>=8. and u.hp<u.max_hp:
					u.heal(2.)
	if jobs.destiny.choice=="relay":
		for z: PlanetZone in _w.zone_list:
			if z.gate!=null and z.id!="earth":
				z.add_temp_reveal(z.gate_pos,41.,1.6)
	elif jobs.destiny.choice=="archive":
		# Synthesis from the recovered power matrix, independent of territory.
		GameState.add_res("tauri","naquadah",.5,false,"Matrice du Destinée")

func tick(dt: float) -> void:
	if jobs.is_empty() or GameState.over or GameState.age("tauri")<5:
		return
	_pulse+=dt
	if _pulse>=1.:
		_pulse-=1.
		_boons()
	var z: PlanetZone = _w.zones.earth
	var g := z.gate
	for i in ROUTES.size():
		var id: String = ROUTES[i]
		var job: Dictionary = jobs[id]
		if job.state=="dial":
			if g.dest_id!=id or g.state in [Stargate.ST_IDLE,Stargate.ST_CLOSING]:
				job.state="resume"
				EventBus.alert.emit("Liaison interrompue · Reprenez la composition dans l’Atlas sans frais.","info","earth",z.gate_pos)
			elif g.state==Stargate.ST_OPEN_OUT and g.open_t>=1.:
				g.splash_at(z.gate_pos)
				Audio.play("splash","earth",z.gate_pos,.86)
				job.left=WAIT[i]
				job.state="survey"
				g.transits+=1
				g.last_transit_t=g.open_t
				EventBus.subtitle.emit("Équipe sur place. Réception des premières données de %s." % NAMES[i],5.)
		elif job.state=="survey":
			job.left=maxf(0.,job.left-dt)
			if job.left<=0.:
				job.state="choice"
				Audio.play_ui("echo_reply")
				EventBus.alert.emit("Rapport reçu · %s · Atlas [Tab]" % NAMES[i],"discovery","earth",z.gate_pos)
