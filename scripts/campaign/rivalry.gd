extends RefCounted
## Local mining rights. Individual guards use the normal Unit simulation and save
## records, but their banner never counts as a planet's command building.
const Standard := preload("res://scripts/campaign/mine_standard.gd")
const WORLDS := ["abydos", "tollan", "chulak", "heruur"]
const CAPTURE := 12
const RANGE := 10.
const LORDS := {"apophis":"Apophis", "heruur":"Heru’ur", "rebels":"Jaffas libres", "tauri":"Tau’ri", "":"Sans maître"}
const TYPES := {"apophis":"jaffa", "heruur":"horus_guard", "rebels":"free_jaffa"}
const HOMES := {"apophis":"chulak", "heruur":"heruur"}
var _world: World
var _sites := {}
var _standards := {}
var _elapsed := 0.

func setup(world: World, snapshot: Dictionary) -> void:
	_world = world
	if not world.living():
		return
	_elapsed = float(snapshot.get("elapsed",0.))
	var saved: Dictionary = snapshot.get("sites",{})
	for id: String in WORLDS:
		var z: PlanetZone = world.zones[id]
		if not z.poi.has("crossing_mine"):
			continue
		if saved.has(id):
			_sites[id] = saved[id].duplicate(true)
		else:
			var side := "heruur" if id in ["abydos","heruur"] else "apophis"
			var post := _site(z, z.poi.crossing_mine)
			var s := {"post":post,"holder":side,"units":{},"round":0,"up":false,"aided":false,
				"delay":38 + 13*WORLDS.find(id),"claim":"","held":0,"haul":0,"taken":0.,
				"active":false,"engaged":false,"disputed":false,"exhausted":false}
			_sites[id] = s
			_party(z,s,side,2,false)
		var point: Vector3 = _sites[id].post
		z.set_nobuild_disc(point,1.7)
		if not GameState.headless:
			var banner := Standard.new()
			banner.setup(z,point)
			_standards[id] = banner

func save() -> Dictionary:
	if _sites.is_empty():
		return {}
	return {"elapsed":_elapsed,"sites":_sites.duplicate(true)}

func _site(z: PlanetZone, mine: Vector3) -> Vector3:
	# Keep an open approach on the side facing the gate, away from ore cells.
	var heading := mine.direction_to(z.gate_pos)
	heading.y = 0.
	var best := z.nearest_free_pos(mine)
	var score := -1
	for i in 16:
		var d := heading.normalized().rotated(Vector3.UP,i * 2.4)
		var trial := z.snap(mine+d*11.)
		if not z.in_bounds(trial,8.) or z.pos_blocked(trial):
			continue
		var free := 0
		for j in 12:
			if not z.pos_blocked(trial+Vector3.FORWARD.rotated(Vector3.UP,j*TAU/12.)*4.):
				free += 1
		if free > score:
			var route := z.find_path(z.gate_pos+z.gate_dir*10., trial)
			if not route.is_empty() and z.snap(route[-1]).distance_to(trial)<1.:
				score = free
				best = trial
				if free == 12:
					break
	return best

func target(id: String) -> Vector3:
	return _sites[id].post if _sites.has(id) else Vector3.ZERO

# Mine combat never counts as the official raid on Abydos.
func hostile_guards(z: PlanetZone) -> int:
	if not _sites.has(z.id):
		return 0
	var n := 0
	for u: Unit in z.units:
		if u.alive and u.faction == "goauld" and u.is_military() and _sites[z.id].units.has(u.uid):
			n += 1
	return n

func report(id: String) -> String:
	if not _sites.has(id) or GameState.stage(id)<GameState.STAGE_SCOUTED:
		return ""
	var s: Dictionary = _sites[id]
	var prefix := "Filon · %s. " % LORDS[s.holder]
	if s.exhausted:
		return "Filon épuisé. Les convois ont cessé."
	if s.claim == "tauri":
		return prefix+"Prise en cours (%d/12 s). Restez près de la bannière." % s.held
	if s.disputed:
		return prefix+"Combat en cours. Sécurisez la bannière pendant 12 s."
	if s.holder == "tauri":
		if _world.orbit_control(id) == "goauld":
			return prefix+"Livraison suspendue par le blocus orbital."
		if not s.active:
			return prefix+"Laissez une unité au sol à moins de 10 m pour reprendre les livraisons."
		return prefix+"+18 naquadah/min. Gardez une unité au sol à moins de 10 m."
	if s.holder == "rebels":
		return prefix+"Les insurgés vous attendent. Tenez la bannière 12 s pour les rallier."
	if s.holder == "":
		return prefix+"Tenez la bannière 12 s avec une unité au sol (+18 naquadah/min)."
	return prefix+"Écartez la garde et tenez la bannière 12 s avec une unité au sol (+18 naquadah/min)."

func _alert(z: PlanetZone, s: Dictionary, text: String) -> void:
	if GameState.stage(z.id)>=GameState.STAGE_SCOUTED and (s.engaged or z.is_explored_at(s.post)):
		EventBus.alert.emit("%s · %s" % [UiTheme.world_name(z.id),text],"info",z.id,s.post)

func _party(z: PlanetZone, s: Dictionary, side: String, count: int, arriving: bool) -> void:
	var axis := Vector3.LEFT if side == "apophis" else Vector3.RIGHT
	if side == "rebels":
		axis = Vector3.BACK
	for i in count:
		var goal := z.nearest_free_pos(s.post + axis.rotated(Vector3.UP,(i - (count-1)*.5)*.77)*3.4)
		var origin := goal
		if arriving:
			# Only enter via a navigable approach. Do not materialise on a base.
			var found := false
			for j in 10:
				var p := z.snap(goal + axis.rotated(Vector3.UP,j*2.4)*(24.+i))
				if not z.in_bounds(p,4.) or z.pos_blocked(p) or not z.line_clear(p,goal):
					continue
				if _near_outpost(z,p):
					continue
				origin = p
				found = true
				break
			if not found:
				continue
		# Both retinues are neutral to the player until someone enters the perimeter.
		# Explicit orders let these units fight one another without triggering a raid.
		var u := _world.spawn_unit(TYPES[side],"neutral",z,origin)
		GameState.factions.neutral.pop -= u.pop
		u.pop = 0
		u.is_guard = true
		u.guard_pos = goal
		u.tier_name = LORDS[side]
		u.stance = Unit.STANCE_HOLD_FIRE
		u.heading = atan2(-axis.x,-axis.z)
		s.units[u.uid] = side
		if arriving:
			u.order_move(goal)

func _near_outpost(z: PlanetZone, p: Vector3) -> bool:
	for u: Unit in z.units_near(p,14.):
		if u.faction == "tauri":
			return true
	for b: Building in z.buildings:
		if b.alive and b.faction == "tauri" and b.edge_dist(p)<12.:
			return true
	return false

func _roster(z: PlanetZone, s: Dictionary) -> Array[Unit]:
	# Rebind on UID (including after a save), dropping dead and converted guards.
	var troops: Array[Unit] = []
	var live := {}
	for u: Unit in z.units:
		if u.alive and s.units.has(u.uid) and u.is_guard and u.faction != "tauri":
			troops.append(u)
			live[u.uid] = s.units[u.uid]
	s.units = live
	return troops

func _rebellion(z: PlanetZone, s: Dictionary, helped: bool) -> void:
	s.up = true
	s.delay = 138
	var troops := _roster(z,s)
	var count := 0
	for guard in troops:
		if s.units[guard.uid] == "rebels":
			guard.heal(guard.max_hp)
			count += 1
	for guard in troops:
		if s.units[guard.uid] == "rebels" or count >= 2 or guard.carrying != null:
			continue
		s.units.erase(guard.uid)
		var rebel := _world.convert_unit(guard,"free_jaffa","neutral")
		GameState.factions.neutral.pop -= rebel.pop
		rebel.pop = 0
		rebel.is_guard = true
		rebel.guard_pos = z.nearest_free_pos(s.post + Vector3(3.*count-1.5,0,3))
		rebel.stance = Unit.STANCE_HOLD_FIRE
		rebel.tier_name = LORDS.rebels
		s.units[rebel.uid] = "rebels"
		count += 1
	if count < 2:
		_party(z,s,"rebels",2-count,false)
	_alert(z,s,"Les secours renforcent les insurgés au filon." if helped else "Les Jaffas se révoltent au filon. Rejoignez-les !")

func aid_rebels(id: String) -> void:
	if not _sites.has(id):
		return
	var s: Dictionary = _sites[id]
	if s.aided:
		return
	s.aided = true
	s.engaged = true
	var z: PlanetZone = _world.zones[id]
	if s.holder == "tauri" or s.exhausted:
		# The appeal can outlast the fight. A veteran joins the player directly.
		var recruit := _world.spawn_unit("free_jaffa","tauri",z,s.post + Vector3.BACK * 3.)
		_enlist(recruit)
		_alert(z,s,"Un Jaffa libre rejoint vos rangs au filon.")
		return
	_rebellion(z,s,true)

func _enlist(recruit: Unit) -> void:
	recruit.tier_name = "Jaffa insurgé"
	recruit.stance = Unit.STANCE_DEFENSIVE
	var stats: Dictionary = GameState.factions.tauri.stats
	stats.recruited = int(stats.get("recruited",0)) + 1

func _command(s: Dictionary, troops: Array[Unit], visitors: Array[Unit]) -> void:
	for guard in troops:
		var side: String = s.units[guard.uid]
		if guard.carrying != null or guard.in_transit:
			continue
		if side != "rebels":
			guard.faction = "neutral" if visitors.is_empty() else "goauld"
		var foe: Unit = null
		var distance := INF
		for opponent in troops:
			if side != s.units[opponent.uid] and guard.flat_dist(opponent.position)<distance:
				distance = guard.flat_dist(opponent.position)
				foe = opponent
		if foe == null and side != "rebels" and s.engaged:
			for v in visitors:
				if guard.flat_dist(v.position)<distance:
					distance = guard.flat_dist(v.position)
					foe = v
		if foe != null:
			if guard.state != Unit.S.ATTACK or guard.target != foe:
				guard.order_attack(foe)
		elif guard.state == Unit.S.ATTACK:
			guard.order_stop()
		elif guard.state == Unit.S.IDLE and guard.flat_dist(guard.guard_pos)>1.8:
			guard.order_move(guard.guard_pos)

func _approach(z: PlanetZone, s: Dictionary, troops: Array[Unit]) -> void:
	if s.exhausted or s.disputed or s.active:
		return
	if GameState.owner_of(z.id) in ["tauri","allied"] and s.holder == "tauri":
		return
	s.delay -= 1
	if s.delay > 0:
		return
	if not s.up and int(s.round)>=2 and z.id != "abydos":
		_rebellion(z,s,false)
		return
	var challenger := "heruur" if s.holder == "apophis" else "apophis"
	if not _world.zones[HOMES[challenger]].has_command("goauld"):
		challenger = "apophis" if challenger == "heruur" else "heruur"
		if challenger == s.holder or not _world.zones[HOMES[challenger]].has_command("goauld"):
			s.delay = 60
			return
	s.round += 1
	s.delay = 104 + (int(s.round)*13 % 32)
	# Send a force large enough to challenge the garrison.
	var n := clampi(troops.size()+1,2,4)
	_party(z,s,challenger,n,true)
	if s.units.size() > troops.size():
		_alert(z,s,"Une escorte de %s approche du filon." % LORDS[challenger])

func _change_hands(z: PlanetZone, s: Dictionary, troops: Array[Unit]) -> void:
	s.holder = s.claim
	s.held = 0
	s.claim = ""
	s.haul = 0
	s.delay = maxi(74,int(s.delay))
	if s.holder == "tauri":
		s.active = true
		var aided := 0
		for guard in troops:
			if s.units[guard.uid] == "rebels":
				s.units.erase(guard.uid)
				_enlist(_world.convert_unit(guard,"free_jaffa","tauri"))
				aided += 1
		if aided:
			_alert(z,s,"Filon sécurisé. Un Jaffa libre vous rejoint." if aided==1 else "Filon sécurisé. %d Jaffas libres vous rejoignent." % aided)
		else:
			_alert(z,s,"Filon sécurisé. Gardez une unité ici pour recevoir le naquadah.")
	elif s.holder != "":
		_alert(z,s,"Le filon est aux mains des %s." % LORDS.rebels if s.holder=="rebels" else "%s prend le contrôle du filon." % LORDS[s.holder])

func _income(z: PlanetZone, s: Dictionary) -> void:
	if not s.active or s.exhausted or _world.orbit_control(z.id) == "goauld":
		return
	s.haul += 1
	if s.haul < 10:
		return
	s.haul = 0
	for ore: ResourceNode in z.resources:
		if ore.alive and ore.kind=="naquadah" and ore.position.distance_to(z.snap(z.poi.crossing_mine))<=10.:
			var raw := ore.take(3.)
			s.taken += raw
			GameState.add_res("tauri","naquadah",raw,false,"Filon · "+UiTheme.world_name(z.id))
			return

func _update(z: PlanetZone, s: Dictionary) -> void:
	# Engineers and automatic mines can also deplete a deposit independently.
	if not s.exhausted and z.res_amount_near(z.poi.crossing_mine,"naquadah",10.)<=.01:
		s.exhausted = true
		_alert(z,s,"Filon épuisé.")
	var visitors: Array[Unit] = []
	var on_post := false
	var contested := false
	for u: Unit in z.units_near(s.post,17.):
		if not u.alive or u.in_transit or u.probe or u.flying:
			continue
		if u.faction == "tauri":
			visitors.append(u)
			if u.flat_dist(s.post)<=RANGE:
				on_post = true
		elif u.faction == "goauld" and not s.units.has(u.uid) and u.is_military() and u.flat_dist(s.post)<=RANGE:
			contested = true
	if not visitors.is_empty() and not s.engaged:
		s.engaged = true
		_alert(z,s,"Filon disputé. Tenez la bannière 12 s une fois la garde écartée.")
	var troops := _roster(z,s)
	if troops.is_empty() and s.holder != "tauri":
		s.holder = ""
	_command(s,troops,visitors)
	var sides := {}
	var occupied := false
	for guard in troops:
		sides[s.units[guard.uid]] = true
		if guard.flat_dist(s.post)<=RANGE:
			occupied = true
	var hostile := sides.has("apophis") or sides.has("heruur")
	s.disputed = sides.size()>1 or (on_post and (hostile or contested))
	s.active = s.holder=="tauri" and on_post and not s.disputed and not s.exhausted
	var claimant := ""
	if not s.disputed:
		if on_post:
			claimant = "tauri"
		elif occupied:
			claimant = sides.keys()[0]
	if claimant == s.holder or claimant == "":
		s.claim = ""
		s.held = 0
	else:
		if claimant != s.claim:
			s.claim = claimant
			s.held = 0
		s.held += 1
		if s.held >= CAPTURE:
			_change_hands(z,s,troops)
	if not on_post and s.claim == "":
		_approach(z,s,troops)
	_income(z,s)

func tick(dt: float) -> void:
	if _sites.is_empty() or GameState.over:
		return
	_elapsed += dt
	while _elapsed >= 1.:
		_elapsed -= 1.
		for id: String in _sites:
			_update(_world.zones[id],_sites[id])
	if not _world.headless:
		var z := _world.active_zone
		if z != null and _standards.has(z.id):
			var s: Dictionary = _sites[z.id]
			var side: String = s.claim if s.held else s.holder
			var label: String = "FILON  ·  " + str(LORDS[side]).to_upper()
			if s.held:
				label += "  %d/12" % s.held
			elif s.disputed:
				label = "FILON DISPUTÉ"
			elif s.exhausted:
				label = "FILON ÉPUISÉ"
			_standards[z.id].refresh(z,side,label,int(s.held) if s.held else CAPTURE)
