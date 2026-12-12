extends RefCounted
## Voluntary civilian calls. No timers run while a call is waiting for an answer.
## Evacuees use Stargate.enter and the ordinary arrival queue, including on save.
const REPAIR_TIME := 15.
const RELIEF_COST := 30
const CALLS := {
	"abydos": ["L’eau de Nagada","Le puits du marché s’ensable. « Si vos gens réparent la pompe, nos familles pourront rouvrir les échoppes. »","nagada",38.],
	"cimmeria": ["Avant les premières gelées","La toiture du grenier a cédé. Les villageois demandent de l’aide pour protéger leurs réserves.","village",18.],
	"chulak": ["Passage vers la Terre","Deux artisans du village ont caché des rebelles. La résistance demande leur évacuation vers le SGC.","village",24.],
	"tollan": ["Les galeries du feu","Deux mineurs se sont échappés des fonderies. Leur groupe cherche un refuge sur Terre.","city",21.]
}
var _w: World
var _jobs: Dictionary = {}
var _scan := 0.

func setup(w: World, data: Dictionary) -> void:
	_w = w
	_jobs = data.get("jobs",{}).duplicate(true)
	_scan = float(data.get("scan",0.))
	# The base save format delivers queued travellers immediately and resets both gates.
	# Only the passengers who haven't entered yet need a new connection.
	for id: String in _jobs:
		var job: Dictionary = _jobs[id]
		if job.state == "crossing":
			job.state = "resume" if int(job.sent) > 0 else "offered"

func save() -> Dictionary:
	return {"jobs":_jobs.duplicate(true),"scan":_scan}

func _repair(id: String) -> bool:
	return id in ["abydos","cimmeria"]

func target(id: String) -> Vector3:
	var z: PlanetZone = _w.zones[id]
	if not _repair(id) and _jobs.get(id,{}).get("state","") in ["crossing","resume"]:
		return z.gate_pos
	return z.snap(z.poi[CALLS[id][2]])

func _nearby(id: String, engineer: bool) -> bool:
	var z: PlanetZone = _w.zones[id]
	var site := target(id)
	var radius: float = CALLS[id][3]
	# Do not rely on the cached spatial hash when a player has just changed zones.
	for u: Unit in z.units:
		if not u.alive or u.in_transit or u.faction != "tauri" or u.flying or u.probe or u.flat_dist(site) > radius:
			continue
		if engineer and (not u.worker or u.state != Unit.S.IDLE):
			continue
		return true
	return false

func _call(id: String) -> void:
	_jobs[id] = {"state":"offered","work":0.,"sent":0,"delay":0.,"result":""}
	EventBus.alert.emit("Appel de %s · %s · Atlas [Tab]" % [UiTheme.world_name(id),CALLS[id][0]],"discovery",id,target(id))
	EventBus.ping.emit(id,target(id),Color("#f7bd64"))
	Audio.play_ui("discovery")

func pending(id: String) -> bool:
	return _jobs.has(id) and _jobs[id].state != "done"

func _blocked(id: String) -> String:
	var src: PlanetZone = _w.zones[id]
	var earth: PlanetZone = _w.zones.earth
	if src.gate.is_busy() or earth.gate.is_busy():
		return "Attendez que les deux Portes soient libres."
	if earth.gate.iris_closed:
		return "Ouvrez d’abord l’iris au SGC."
	if _w.blockaded_faction(id) == "tauri":
		return "Le blocus empêche les familles de rejoindre la Porte."
	var f: Dictionary = GameState.factions.tauri
	if int(f.pop_cap) - int(f.pop) < 2 - int(_jobs[id].sent):
		return "Il faut deux places libres pour accueillir les familles." if _jobs[id].sent == 0 else "Il faut une place libre pour le dernier voyageur."
	for z: PlanetZone in [src,earth]:
		for u: Unit in z.units:
			if u.alive and not u.flying and u.faction == "tauri" and z.in_kawoosh_zone(u.position):
				return "Dégagez le seuil de la Porte sur %s." % UiTheme.world_name(z.id)
	return ""

func dossier(id: String) -> Dictionary:
	if not _jobs.has(id):
		return {}
	var job: Dictionary = _jobs[id]
	var card := {"title":str(CALLS[id][0]),"text":str(CALLS[id][1]),"primary":"","alternate":"","blocked":"","target":target(id)}
	match job.state:
		"offered","resume":
			if _repair(id):
				card.text += "\nVotre aide compte pour une livraison au village."
				card.primary = "Réparer sur place · ingénieur, 15 s"
				card.alternate = "Fournir le matériel · 30 naquadah"
			else:
				card.text += "\nAccueillez deux ouvriers sur Terre ou financez le soulèvement jaffa au filon." if job.state == "offered" else "\nLe premier voyageur est à l’abri. Le second attend le prochain vortex."
				card.primary = "Évacuer vers le SGC" if job.state == "offered" else "Reprendre l’évacuation"
				card.blocked = _blocked(id)
				if job.state == "offered":
					card.alternate = "Soutenir la résistance · 30 naquadah"
		"work":
			card.text = "Laissez un ingénieur au repos à moins de %d m du site. Travaux · %d / 15 s" % [int(CALLS[id][3]),floori(job.work)]
			card.alternate = "Fournir le matériel · 30 naquadah"
		"crossing":
			card.text = "Vortex vers le SGC · %d / 2 voyageurs engagés. Gardez les deux Portes libres." % job.sent
		"done":
			card.text = job.result
	return card

func choose(id: String, alternate: bool) -> String:
	if not _w.living() or GameState.over or not pending(id):
		return "Cet appel n’est plus actif."
	var job: Dictionary = _jobs[id]
	var card := dossier(id)
	if str(card.alternate if alternate else card.primary).is_empty():
		return "Réponse déjà transmise."
	if alternate:
		if not GameState.spend("tauri",{"naquadah":RELIEF_COST}):
			return "Il faut 30 unités de naquadah."
		if _repair(id):
			_complete_repair(id)
		else:
			_w.rivalry.aid_rebels(id)
			_finish(id,"Les familles sont à l’abri auprès des Jaffas libres.")
	elif _repair(id):
		job.state = "work"
		EventBus.alert.emit("Envoyez un ingénieur au village et laissez-le au repos 15 s.","info",id,target(id))
	else:
		if card.blocked != "":
			return card.blocked
		# Only explicitly authorised calls dial. No automatic retry on busy gates.
		var gate: Stargate = _w.zones[id].gate
		gate.begin_dial("earth","tauri")
		_w.zones.earth.gate.begin_incoming(id,"tauri")
		job.state = "crossing"
		job.delay = 0.
		EventBus.alert.emit("Évacuation autorisée · Réception au niveau 28 du SGC.","info","earth",_w.zones.earth.gate_pos)
	return ""

func _finish(id: String, message: String) -> void:
	var job: Dictionary = _jobs[id]
	job.state = "done"
	job.result = message
	EventBus.alert.emit(message,"discovery",id,target(id))

func _complete_repair(id: String) -> void:
	_w.trade.relief(id)
	_finish(id,"La pompe fonctionne. Le marché de Nagada reprend vie." if id=="abydos" else "Le grenier est réparé. Les réserves sont à l’abri.")

func _cross(id: String, job: Dictionary, dt: float) -> void:
	var z: PlanetZone = _w.zones[id]
	var gate: Stargate = z.gate
	var dest: Stargate = _w.zones.earth.gate
	if gate.dest_id != "earth" or dest.src_id != id or gate.state in [Stargate.ST_CLOSING, Stargate.ST_IDLE]:
		job.state = "resume" if job.sent else "offered"
		return
	if gate.state != Stargate.ST_OPEN_OUT or dest.state != Stargate.ST_OPEN_IN or dest.iris_closed:
		return
	job.delay -= dt
	if job.delay > 0. or not dest.arrivals.is_empty():
		return
	var f: Dictionary = GameState.factions.tauri
	if int(f.pop) >= int(f.pop_cap):
		return
	var person := _w.spawn_unit("slave","tauri",z,z.gate_pos+z.gate_dir*1.7)
	person.tier_name = "Artisan de Chulak" if id=="chulak" else "Mineur de P3R-636"
	gate.enter(person)
	job.sent += 1
	job.delay = 1.4
	if job.sent == 2:
		_finish(id,"Les deux réfugiés ont franchi la Porte. Ils rejoignent les ouvriers du SGC.")

func tick(dt: float) -> void:
	if not _w.living() or GalaxyCampaign.prologue_stage() != "done":
		return
	_scan -= dt
	if _scan <= 0.:
		_scan = 1.
		for id: String in CALLS:
			if _jobs.has(id) or GameState.stage(id) < GameState.STAGE_EXPLORED:
				continue
			if id == "chulak" and not GameState.flags.has(GalaxyCampaign.RESISTANCE):
				continue
			if _nearby(id,false):
				_call(id)
	for id: String in _jobs:
		var job: Dictionary = _jobs[id]
		if job.state == "work" and _nearby(id,true):
			job.work += dt
			if float(job.work) >= REPAIR_TIME:
				_complete_repair(id)
		elif job.state == "crossing":
			_cross(id,job,dt)
