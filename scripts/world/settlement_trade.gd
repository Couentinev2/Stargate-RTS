extends RefCounted
## Local exchanges run even before first contact. An accord redirects the next
## arriving load to the player. No money is accrued while a caravan is moving.
const TOWNS := {
	"abydos": {"name":"Nagada","origin":Vector3(-34,0,-14),"dock":Vector3(7,0,14),
		"plots":[Vector3(-34,0,5),Vector3(-36,0,12)]},
	"cimmeria": {"name":"Cimméria","origin":Vector3(0,0,-9),"dock":Vector3(-6,0,14),
		"plots":[Vector3(10,0,9),Vector3(15,0,3)]},
	"chulak": {"name":"Chulak","origin":Vector3(0,0,-19),"dock":Vector3(-6,0,14),
		"plots":[Vector3(17,0,16),Vector3(-17,0,16)]}
}
const THREAT_SECONDS := 25.0
const DEPOT_TIME := 6.0
const TRAVEL_TIME := 54.0
const START_STOCK := 60
const JAFFA_STOCK := 180
const PLOT := Vector2i(2,2)

var routes := {}
var _models := {}
var _world: World

func setup(world: World, data: Dictionary) -> void:
	_world = world
	if not bool(GameState.flags.get("living_galaxy_v1",false)):
		return
	for id: String in TOWNS:
		var z: PlanetZone = world.zones[id]
		var town := _town(z)
		var state: Dictionary = data.get(id,{}).duplicate(true)
		if state.is_empty():
			var origin := z.nearest_free_pos(town + TOWNS[id].origin)
			var dock := z.nearest_free_pos(z.gate_pos + TOWNS[id].dock)
			state = {
				"origin":origin, "dock":dock, "pos":origin, "path":PackedVector3Array(), "next":0,
				"speed":0., "heading":0., "wait":DEPOT_TIME, "blocked":false, "delay":0., "escort":false,
				"cargo":0, "earned":0, "losses":0, "deliveries":0, "paid":0, "aid":false, "level":0,
				"stock":JAFFA_STOCK if id=="chulak" else START_STOCK, "plots":[], "notice":false,
				"bridge":false, "retry":0., "status":"", "scan":0., "phase":0., "journey":0.
			}
			for offset: Vector3 in TOWNS[id].plots:
				var plot := _find_plot(z,town+offset,state.plots)
				if plot != Vector2i(-1,-1):
					state.plots.append(plot)
		for plot: Vector2i in state.plots:
			z.set_occ(z.footprint(plot,PLOT),true)
		routes[id] = state
		if not world.headless:
			_create_models(z,state)

func save() -> Dictionary:
	return routes.duplicate(true)

func delivers(id: String) -> bool:
	return routes.has(id) and id != "chulak"

func relief(id: String) -> void:
	if not routes.has(id) or routes[id].aid:
		return
	routes[id].aid = true
	_grow(_world.zones[id],routes[id])

func target(id: String) -> Vector3:
	return routes[id].pos if routes.has(id) else Vector3.ZERO

func report(id: String) -> String:
	if not routes.has(id):
		return ""
	var r: Dictionary = routes[id]
	var cargo := _cargo(id,r)
	var place := ["Hameau","Marché","Bourg"][r.level] as String
	var headline := "%s · %s" % [TOWNS[id].name,place]
	var detail := "Convoi local"
	if _partner(id):
		detail = "Chargement" if r.wait > 0. else "Convoi vers la Porte"
		if cargo > 0:
			detail += " · %d naquadah" % cargo
		else:
			detail = "Réserve épuisée · échanges locaux"
		if r.status != "":
			detail = str(r.status)
		elif r.delay > 0.:
			detail = "Envoyez une escorte · pillage dans %d s" % ceili(THREAT_SECONDS-r.delay)
		elif r.blocked:
			detail = "Passage fermé · libérez la route"
		elif r.escort:
			detail += " · escorté"
		elif r.wait<=0 and not r.path.is_empty() and cargo>0:
			detail += " · %d s" % ceili(_remaining(r)/maxf(.1,r.speed))
		detail += "\nLivré · %d naquadah" % r.earned
		if r.losses > 0:
			detail += " · pertes %d" % r.losses
	elif id == "chulak":
		detail += " · rejoignez la résistance au village"
	else:
		detail += " · signez l’accord pour recevoir les livraisons"
	return headline + "\n" + detail

func tick(dt: float) -> void:
	for id: String in routes:
		var z: PlanetZone = _world.zones[id]
		var r: Dictionary = routes[id]
		_advance(z,r,dt)
		if not _world.headless and z.active:
			_update_models(z,r,dt)

func _town(z: PlanetZone) -> Vector3:
	return z.poi.nagada if z.id == "abydos" else z.poi.village

func _partner(id: String) -> bool:
	return GameState.flags.has(GalaxyCampaign.RESISTANCE) if id == "chulak" else GameState.has_accord(id)

func _base_load(id: String) -> int:
	var bell := 5 if id=="cimmeria" and GameState.flags.has("echo_bell") else 0
	return int(DataDB.planets[id].accord.trade) + bell

func _cargo(id: String,r: Dictionary) -> int:
	if not _partner(id):
		return 0
	if id == "chulak":
		return mini(30,r.stock)
	return _base_load(id) + mini(r.stock,5*r.level)

func _find_plot(z: PlanetZone, hint: Vector3, other: Array) -> Vector2i:
	var start := z.cell_of(hint)
	for radius in 6:
		for dy in range(-radius,radius+1):
			for dx in range(-radius,radius+1):
				if maxi(absi(dx),absi(dy)) != radius:
					continue
				var cell := start + Vector2i(dx,dy)
				var p := z.footprint_center(cell,PLOT)
				if not z.in_bounds(p,5.) or p.y < z.water_level+.35:
					continue
				if z.id == "abydos" and p.distance_to(z.snap(_town(z))) < 31.:
					continue
				if other.any(func(c: Vector2i) -> bool: return Vector2(cell-c).length()<3.2):
					continue
				var good := true
				for q: Vector2i in z.footprint(cell,Vector2i(4,4)):
					if z.cell_blocked(q) or absf(z.cell_center(q).y-p.y)>.72:
						good = false
						break
				if good:
					return cell
	return Vector2i(-1,-1)

func _grow(z: PlanetZone,r: Dictionary) -> void:
	# A local market opens independently. A second neighbourhood needs foreign exchange.
	var aid := 1 if r.aid else 0
	var level := 1 if r.deliveries + aid >= 2 else 0
	if r.paid + aid >= 3:
		level = 2
	if level <= r.level:
		return
	r.level = level
	if _models.has(z.id):
		_models[z.id].expand(z,r)
	if GameState.stage(z.id) >= GameState.STAGE_SCOUTED:
		var building := "un marché couvert" if level == 1 else "une maison de commerce"
		EventBus.alert.emit("%s ouvre %s." % [TOWNS[z.id].name,building],"discovery",z.id,_town(z))

func _remaining(r: Dictionary) -> float:
	var d := 0.
	var last: Vector3 = r.pos
	for k in range(r.next,r.path.size()):
		d += last.distance_to(r.path[k])
		last = r.path[k]
	return d

func _leg(z: PlanetZone, a: Vector3, b: Vector3) -> PackedVector3Array:
	# A partial path must never unload at the far bank of a blocked crossing.
	var src := z.cell_of(a)
	var dst := z.cell_of(b)
	var cells := z.astar.get_id_path(src,dst,false)
	var path := PackedVector3Array()
	if cells.is_empty() or cells[-1] != dst:
		return path
	for i in cells.size():
		var p := z.cell_center(cells[i])
		if i > 0 and i < cells.size()-1 and cells[i]-cells[i-1] == cells[i+1]-cells[i]:
			continue
		if a.distance_to(p) > .001:
			path.append(p)
	if path.is_empty() or path[-1].distance_to(b) > .001:
		path.append(b)
	return path

func _plan(z: PlanetZone,r: Dictionary) -> void:
	r.retry = 2.
	r.next = 0
	r.blocked = true
	r.path = PackedVector3Array()
	if z.pos_blocked(r.pos):
		# A building was placed underneath. Step just outside its footprint.
		r.pos = z.nearest_free_pos(r.pos)
		if z.pos_blocked(r.pos):
			return
	if z.pos_blocked(r.dock):
		return
	var stops: Array[Vector3] = []
	if z.poi.has("bridge") and not r.bridge:
		# Enter and leave along the deck. Cutting diagonally across the bank
		# would pass visually through the end of a bridge railing.
		var along := Vector3.RIGHT*14. if z.id=="cimmeria" else Vector3.FORWARD*18.
		for side: int in [-1,0,1]:
			stops.append(z.cell_center(z.cell_of(z.poi.bridge+side*along)))
		if z.id == "abydos":
			stops.append(z.cell_center(z.cell_of(z.ground(81,-54))))
		if z.id == "chulak" and z.poi.has("village_trail"):
			stops.append(z.cell_center(z.cell_of(z.poi.village_trail)))
	stops.append(r.dock)
	var prev: Vector3 = r.pos
	var full := PackedVector3Array()
	for stop: Vector3 in stops:
		var leg := _leg(z,prev,stop)
		if leg.is_empty():
			# If the preferred bridge is lost, try the open route over a ford.
			full = _leg(z,r.pos,r.dock)
			break
		full.append_array(leg)
		prev = stop
	if full.is_empty():
		return
	full.insert(0,r.pos)
	r.path = full
	r.blocked = false
	if r.speed == 0.:
		r.speed = clampf(_remaining(r)/TRAVEL_TIME,.9,5.8)

func _suspension(z: PlanetZone) -> String:
	if _world.orbit_control(z.id) == "goauld":
		return "Blocus orbital · convoi à l’arrêt"
	if z.id != "chulak" and GameState.owner_of(z.id) in ["goauld","contested"]:
		return "Occupation goa’uld · commerce suspendu"
	return ""

func _scan(z: PlanetZone,r: Dictionary) -> void:
	r.scan = .5
	r.status = ""
	r.escort = false
	r.cargo = _cargo(z.id,r)
	if r.cargo == 0:
		r.delay = 0.
		return
	if not r.notice:
		EventBus.alert.emit("%s · Suivez la caravane dans l’Atlas. Le naquadah est versé à son arrivée à la Porte." % TOWNS[z.id].name,"info",z.id,r.pos)
		r.notice = true
	z.add_temp_reveal(r.pos,6.,1.65)
	r.status = _suspension(z)
	if r.status != "" or r.wait > 0.:
		return
	var hostile := false
	for u: Unit in z.units_near(r.pos,13.):
		if u.in_transit or not u.is_military() or _world.phase.active(u) or _world.freight.is_escort(u) or _world.distress.is_raider(u):
			continue
		if u.faction == "tauri":
			r.escort = true
		elif u.faction == "goauld" and u.position.distance_to(r.pos) <= 9.:
			hostile = true
	if not hostile or r.escort:
		r.delay = 0.
	elif r.delay <= 0.:
		r.delay = .001
		EventBus.alert.emit("%s · Caravane en danger ! Envoyez une escorte militaire sous %d s." % [TOWNS[z.id].name,int(THREAT_SECONDS)],"danger",z.id,r.pos)

func _restart(r: Dictionary) -> void:
	r.wait = DEPOT_TIME
	r.speed = 0.
	r.delay = 0.
	r.escort = false
	r.retry = 0.
	r.journey = 0.
	r.bridge = false
	r.blocked = false

func _unload(z: PlanetZone,r: Dictionary) -> void:
	r.pos = r.dock
	var cargo := _cargo(z.id,r)
	if cargo > 0:
		r.status = _suspension(z)
		if r.status != "":
			return
		var bonus := cargo if z.id=="chulak" else cargo-_base_load(z.id)
		r.stock -= bonus
		r.paid += 1
		r.earned += cargo
		GameState.add_res("tauri","naquadah",cargo,false,"Caravane de " + str(TOWNS[z.id].name))
		if r.paid == 1 or (z.id=="chulak" and r.stock == 0):
			var prefix := "Dernier chargement" if r.stock == 0 else "Première livraison"
			EventBus.alert.emit("%s de %s · +%d naquadah" % [prefix,TOWNS[z.id].name,cargo],"discovery",z.id,r.pos)
	r.deliveries += 1
	_grow(z,r)
	_restart(r)

func _advance(z: PlanetZone,r: Dictionary,dt: float) -> void:
	r.scan -= dt
	if r.scan <= 0. or (_partner(z.id) and r.cargo == 0 and not r.notice):
		_scan(z,r)
	if r.status != "":
		return
	if r.wait > 0.:
		r.wait -= dt
		if r.wait > .0001:
			return
		r.wait = 0.
		r.pos = r.origin
		r.path = PackedVector3Array()
		r.next = 0
		r.scan = 0.
		r.delay = 0.
		r.escort = false
	if r.delay > 0.:
		r.delay += dt
		if r.delay >= THREAT_SECONDS:
			r.losses += 1
			if z.id == "chulak":
				r.stock = maxi(0,r.stock-r.cargo)
			EventBus.alert.emit("%s · Cargaison pillée. Sécurisez le passage avant le prochain convoi." % TOWNS[z.id].name,"danger",z.id,r.pos)
			_restart(r)
		return
	r.retry -= dt
	if r.path.is_empty():
		if r.retry > 0.:
			return
		var blocked := bool(r.blocked)
		_plan(z,r)
		if r.blocked:
			if not blocked and r.cargo > 0:
				EventBus.alert.emit("%s · Aucun chemin libre vers la Porte." % TOWNS[z.id].name,"danger",z.id,r.pos)
			return
	var budget: float = dt * r.speed
	while budget > .00001 and r.next < r.path.size():
		var point: Vector3 = r.path[r.next]
		var pos: Vector3 = r.pos
		var next := pos.move_toward(point,budget)
		if z.pos_blocked(next) or not z.line_clear(pos,next):
			r.path = PackedVector3Array()
			r.retry = 0.
			return
		var advanced := pos.distance_to(next)
		budget -= advanced
		r.journey += advanced
		r.phase = fmod(r.phase+advanced*2.84,TAU)
		if advanced > .001:
			r.heading = atan2(next.x-pos.x,next.z-pos.z)
		r.pos = z.snap(next)
		if next.distance_to(point) < .001:
			if z.poi.has("bridge") and point.distance_to(z.snap(z.poi.bridge)) < 2.:
				r.bridge = true
			r.next += 1
		elif advanced < .00001:
			break
	if r.next == r.path.size():
		_unload(z,r)

func _create_models(z: PlanetZone,r: Dictionary) -> void:
	var art := preload("res://scripts/world/trade_visual.gd").new()
	z.decor.add_child(art)
	art.build(z,r)
	_models[z.id] = art

func _update_models(z: PlanetZone,r: Dictionary,dt: float) -> void:
	_models[z.id].update_route(z,r,dt)
