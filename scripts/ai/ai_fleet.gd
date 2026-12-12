class_name AIFleet
extends RefCounted
## Goa'uld air and space power: Al'kesh hyperdrive raids, the Ha'tak (troops by rings, gliders, bombardment,
## retreat to Chulak when badly hurt) and a Planetary Cannon at home. Driven by AIDirector's strategy tick.

const HATAK_STAY: float = 150.0

var ai: AIDirector
var world: World
var next_alkesh_t: float = 0.0
var next_hatak_t: float = 0.0
var hatak_goal: String = ""
var hatak_t: float = 0.0
var raids: int = 0
var strikes: int = 0

func _init(director: AIDirector) -> void:
	ai = director
	world = director.world
	next_alkesh_t = [1500.0, 1150.0, 900.0][clampi(GameState.difficulty, 0, 2)]
	next_hatak_t = [2400.0, 1900.0, 1500.0][clampi(GameState.difficulty, 0, 2)]

func alkesh_units() -> Array:
	var out: Array = []
	for z: PlanetZone in world.zone_list:
		for u: Unit in z.units:
			if u.faction == AIDirector.FACTION and u.alive and u.type_id == "alkesh":
				out.append(u)
	return out

func tick(step: float) -> void:
	var age: int = GameState.age(AIDirector.FACTION)
	if age >= 3:
		_alkesh(step)
	if age >= 4:
		_cannon()
		_hatak(step)

# ------------------------------------------------------------------ Al'kesh

func _alkesh(_step: float) -> void:
	var want: int = [2, 3, 4][clampi(GameState.difficulty, 0, 2)]
	var have: Array = alkesh_units()
	var queued: int = 0
	var pad: Building = null
	for b: Building in ai.home().buildings:
		if b.faction == AIDirector.FACTION and b.built and b.alive and "alkesh" in b.def.get("trains", []):
			pad = b
			for q: Dictionary in b.queue:
				if str(q["id"]) == "alkesh":
					queued += 1
	# keep a first pair of bombers even while saving for the next age
	var first: bool = have.size() + queued < 2
	if pad != null and have.size() + queued < want and (first or not ai.saving_age) and ai.can_afford(DataDB.units["alkesh"]["cost"], 50.0 if first else 200.0):
		if pad.queue_len() < 2 and pad.queue_unit("alkesh") == "":
			ai._acted = true
	for u: Unit in have:
		u.set_meta("fleet", true)
	if GameState.time < next_alkesh_t:
		return
	# a raid: the bombers at home jump together to a Tau'ri world and hit its buildings
	# bombers count as ready on any Goa'uld-held world: _pick_home can move the home after they were built
	var ready: Array = have.filter(func(u: Unit) -> bool: return (u.zone == ai.home() or (GameState.planets.has(u.zone.id) and GameState.owner_of(u.zone.id) == AIDirector.FACTION)) and not u.in_transit and u.hp > u.max_hp * 0.6)
	if ready.size() < mini(2, want):
		return
	var target: String = pick_target(false)
	if target == "":
		return
	for u: Unit in ready:
		world.hyper_unit(u, target)
	raids += 1
	next_alkesh_t = GameState.time + [420.0, 330.0, 260.0][clampi(GameState.difficulty, 0, 2)]
	ai._acted = true

## Called every tactical tick: Al'kesh that have arrived somewhere hostile attack-move to the nearest Tau'ri building.
func tactical() -> void:
	for u: Unit in alkesh_units():
		if u.in_transit or u.zone == ai.home():
			continue
		if not u.is_idle():
			continue
		var best: Node3D = null
		var bd: float = 1e9
		for b: Building in u.zone.buildings:
			if b.alive and b.faction == AIDirector.ENEMY:
				var d: float = b.position.distance_to(u.position)
				if d < bd:
					bd = d
					best = b
		if best != null:
			u.order_attack(best)
		else:
			world.hyper_unit(u, ai.home_id)

## Best world to hit: a Tau'ri-held planet with buildings, or Earth (Area 51) once the Tau'ri reach Age III.
func pick_target(capital: bool) -> String:
	var best: String = ""
	var bs: float = -1.0
	for id: String in DataDB.planet_order:
		if id == ai.home_id or GameState.is_sanctuary(id):
			continue
		var zid: String = Orbital.orbit_zone_id_static(id)
		if not world.zones.has(zid):
			continue
		if id == "earth" and not world.area51_open():
			continue
		var z: PlanetZone = world.zones[zid]
		var n: int = 0
		for b: Building in z.buildings:
			if b.alive and b.faction == AIDirector.ENEMY:
				n += -4 if (b.def.has("anti_orbit") and capital) else 1
		if n <= 0:
			continue
		var sc: float = float(n) + (6.0 if id == "earth" else 0.0) + randf() * 2.0
		if sc > bs:
			bs = sc
			best = id
	return best

# ------------------------------------------------------------------ Planetary Cannon

func _cannon() -> void:
	var h: PlanetZone = ai.home()
	if ai._count(h, "sky_cannon") >= 1 or ai.saving_age:
		return
	if not ai.can_afford(DataDB.buildings["sky_cannon"]["cost"], 150.0):
		return
	var c: Node3D = h.command_building(AIDirector.FACTION)
	if c == null:
		return
	if ai._build("sky_cannon", h, c.position + Vector3(randf_range(-20, 20), 0, randf_range(-24, -10))) != null:
		ai._acted = true

# ------------------------------------------------------------------ Ha'tak

func _hatak(step: float) -> void:
	var orb: Orbital = world.orbital
	var mine: Array = orb.ships_of(AIDirector.FACTION)
	if mine.size() < orb.ship_limit("hatak") and GameState.time >= next_hatak_t and not ai.saving_age:
		var queued: bool = false
		var palace: Building = null
		for b: Building in ai.home().buildings:
			if b.faction == AIDirector.FACTION and b.built and b.alive and "hatak" in b.def.get("trains", []):
				palace = b
				for q: Dictionary in b.queue:
					if str(q["id"]) == "hatak":
						queued = true
		if palace != null and not queued and ai.can_afford(DataDB.units["hatak"]["cost"], 100.0):
			if palace.queue_unit("hatak") == "":
				ai._acted = true
				next_hatak_t = GameState.time + 600.0
	for s: Dictionary in mine:
		_drive(s, step)

func _drive(s: Dictionary, step: float) -> void:
	var orb: Orbital = world.orbital
	if str(s["state"]) != "orbit":
		return
	ai._acted = true
	var loc: String = str(s["loc"])
	var frac: float = float(s["hp"]) / float(s["max_hp"])
	# badly hurt: run home to Chulak and repair
	if frac < 0.25 and loc != ai.home_id:
		orb.hyperspace(s, ai.home_id)
		hatak_goal = ""
		return
	if loc == ai.home_id:
		if frac < 0.85:
			return
		# take Jaffa aboard by rings (up to a minute of gathering), then strike
		s["gather"] = float(s.get("gather", 0.0)) + step
		if orb.troop_pop(s) < 8:
			var c: Node3D = ai.home().command_building(AIDirector.FACTION)
			if c != null:
				var pool: Array = ai._pool().filter(func(u: Unit) -> bool: return u.type_id == "jaffa")
				var spot: Vector3 = c.position + Vector3(0, 0, 14)
				for i: int in mini(6, pool.size()):
					(pool[i] as Unit).order_move(spot + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
				if float(s["ring_cd"]) <= 0.0:
					orb.ring_up(s, spot)
		var target: String = pick_target(true)
		if target != "" and (orb.troop_pop(s) >= 6 or float(s["gather"]) > 60.0):
			if orb.hyperspace(s, target) == "":
				s["gather"] = 0.0
				hatak_goal = target
				hatak_t = 0.0
				strikes += 1
		return
	# over a target world
	hatak_t += step
	var z: PlanetZone = orb.view_zone(loc)
	if int(s["fighters"]) > 0:
		orb.launch_fighters(s)
	if float(s["bomb_cd"]) <= 0.0:
		var p: Vector3 = _best_bomb_spot(z)
		if p != Vector3.INF:
			orb.bombard(s, p)
	if not (s["troops"] as Array).is_empty() and float(s["ring_cd"]) <= 0.0 and hatak_t > 8.0:
		var p2: Vector3 = _best_bomb_spot(z)
		if p2 != Vector3.INF:
			orb.ring_down(s, z.nearest_free_pos(p2 + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))))
	if hatak_t > HATAK_STAY or _best_bomb_spot(z) == Vector3.INF:
		orb.hyperspace(s, ai.home_id)
		hatak_goal = ""

## The enemy building with the most enemy stuff around it (Ha'tak never fires into the SGC: z is Area 51 for Earth).
func _best_bomb_spot(z: PlanetZone) -> Vector3:
	var best: Vector3 = Vector3.INF
	var bs: float = 0.0
	for b: Building in z.buildings:
		if not b.alive or b.faction != AIDirector.ENEMY:
			continue
		var sc: float = 1.0
		for o: Building in z.buildings:
			if o != b and o.alive and o.faction == AIDirector.ENEMY and o.position.distance_to(b.position) < Orbital.BOMB_RADIUS:
				sc += 1.0
		sc += 0.3 * float(z.units_near(b.position, Orbital.BOMB_RADIUS).filter(func(u: Unit) -> bool: return u.faction == AIDirector.ENEMY).size())
		if sc > bs:
			bs = sc
			best = b.position
	return best
