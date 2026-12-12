extends RefCounted
## A separate, capturable cargo. The guards are normal combatants and saved by World.
const Barge := preload("res://scripts/campaign/freight_visual.gd")
const WORLDS := ["chulak", "tollan", "heruur"]
const REWARD := 75
const FIELD_XP := 40
const CAPTURE_TIME := 6.
const RANGE := 10.
const SPEED := 2.85
const RELOAD := 75.
const STOP_TIME := 24.
var _w: World
var _routes := {}
var _models := {}

func setup(w: World, data: Dictionary) -> void:
	_w = w
	_routes = data.duplicate(true)

func save() -> Dictionary:
	return _routes.duplicate(true)

func active(id: String) -> bool:
	return _routes.has(id) and bool(_routes[id].active)

func target(id: String) -> Vector3:
	return _routes[id].pos if active(id) else Vector3.ZERO

func visible(id: String) -> bool:
	return active(id) and _w.zones[id].is_visible_at(target(id))

func captured(id: String) -> int:
	return int(_routes[id].captured) if _routes.has(id) else 0

func is_escort(u: Unit) -> bool:
	return _routes.has(u.zone.id) and _routes[u.zone.id].guards.has(u.uid)

func rendezvous(id: String) -> Vector3:
	if not id in WORLDS or not _w.zones.has(id): return Vector3.ZERO
	var z: PlanetZone = _w.zones[id]
	var fork := z.gate_pos + Vector3({"chulak":0., "tollan":8., "heruur":0.}[id],0.,24.)
	return z.cell_center(z.cell_of(fork))

func report(id: String) -> String:
	if not id in WORLDS or not _w.zones.has(id) or GameState.stage(id)<GameState.STAGE_SCOUTED: return ""
	if _mine(_w.zones[id])==null: return "Ligne de ravitaillement coupée."
	if not visible(id): return "Surveillez la route près de la Porte."
	var r: Dictionary = _routes[id]
	if r.guards.size()>0: return "Convoi repéré  •  escorte jaffa  •  +75 naquadah"
	if r.progress>0.: return "Saisie en cours  •  %d %%" % floori(100.*r.progress/CAPTURE_TIME)
	return "Convoi sans escorte  •  approchez un soldat pendant 6 s"

func _foot(u: Unit) -> bool:
	return u.alive and u.faction=="tauri" and u.is_military() and not u.flying and not u.in_transit and u.carrying==null

func intercept(id: String, troops: Array) -> String:
	if not visible(id): return "Convoi hors de vue."
	var z: PlanetZone = _w.zones[id]
	var r: Dictionary = _routes[id]
	var guards := _escort(z,r)
	var sent := 0
	for u in troops:
		if not is_instance_valid(u) or not u is Unit or u.zone!=z or not _foot(u): continue
		_w.phase.break_phase(u)
		# One visible target, then attack-move to the last sighting.
		# This uses the ordinary order queue, so the player can always redirect a team.
		var enemy: Unit
		for guard: Unit in guards:
			if not z.is_visible_at(guard.position) or not Entity.can_hurt(u.mods,guard): continue
			if enemy==null or u.flat_dist(guard.position)<u.flat_dist(enemy.position): enemy = guard
		if enemy!=null: u.order_attack(enemy)
		u.order_move(z.nearest_free_pos(r.pos+Vector3.RIGHT.rotated(Vector3.UP,sent*2.4)*3.6),enemy!=null,true)
		if u.flat_dist(r.pos)<30.: r.halt = 5.
		sent += 1
	return "" if sent else "Sélectionnez des soldats au sol sur cette planète."

func _mine(z: PlanetZone) -> Building:
	if GameState.is_liberated(z.id) or GameState.owner_of(z.id) in ["tauri","allied"] or not z.has_command("goauld"): return null
	# Each route belongs to one installation. New mines built by the AI
	# cannot silently replace the strategic target or restore the convoy.
	var source:=int(_routes.get(z.id,{}).get("source",0))
	for b: Building in z.buildings:
		if source!=0 and b.uid!=source: continue
		if b.alive and b.built and b.faction=="goauld" and b.type_id=="goauld_mine": return b
	return null

func _escort(z: PlanetZone, r: Dictionary) -> Array[Unit]:
	var found: Array[Unit] = []
	for u: Unit in z.units:
		if u.alive and u.faction=="goauld" and u.uid in r.guards: found.append(u)
	return found

# The barge needs more clearance than infantry. Preserve a two-metre buffer
# around buildings, favour the painted roads and keep the gate apron free.
func _path(z: PlanetZone, from: Vector3, to: Vector3) -> PackedVector3Array:
	var grid := AStarGrid2D.new()
	grid.region = z.astar.region
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for y in z.n:
		for x in z.n:
			var i := y*z.n+x
			if z.occ[i] or z.solid[i]:
				grid.fill_solid_region(Rect2i(x-1,y-1,3,3).intersection(grid.region))
			elif z.nobuild[i]!=PlanetZone.ROAD:
				grid.set_point_weight_scale(Vector2i(x,y),1.65)
	for c: Vector2i in z.kawoosh_cells(): grid.set_point_solid(c)
	var a := z.cell_of(from)
	var b := z.cell_of(to)
	var points := PackedVector3Array()
	for c: Vector2i in grid.get_id_path(_open(grid,a),_open(grid,b)):
		points.append(z.cell_center(c))
	return points

func _open(grid: AStarGrid2D, end: Vector2i) -> Vector2i:
	if not grid.is_point_solid(end): return end
	var best := INF
	var point := end
	for x in range(-9,10):
		for y in range(-9,10):
			var alt := end+Vector2i(x,y)
			if x*x+y*y>=best or not grid.region.has_point(alt) or grid.is_point_solid(alt): continue
			best = x*x+y*y
			point = alt
	return point

func _launch(z: PlanetZone, r: Dictionary, mine: Building) -> void:
	var from := mine.position + mine.position.direction_to(z.gate_pos)*10.
	var path := _path(z,from,rendezvous(z.id))
	if path.size()<2:
		r.wait = 15.
		return
	var heading := path[0].direction_to(path[1])
	r.merge({"active":true,"pos":path[0],"angle":atan2(-heading.x,-heading.z),"path":path,
		"next":1,"structures":z.buildings.size(),"stop":STOP_TIME,"halt":0.,"progress":0.,"follow":0.,"abandoned":90.},true)
	var count := 2 if z.id=="chulak" else 3
	for i in count:
		var p := _slot(z,r,i)
		var u := _w.spawn_unit("jaffa","goauld",z,p)
		GameState.factions.goauld.pop -= u.pop
		u.pop = 0
		u.is_guard = true
		u.guard_pos = p
		u.stance = Unit.STANCE_DEFENSIVE
		u.tier_name = "Escorte du convoi"
		r.guards.append(u.uid)

func _slot(z: PlanetZone, r: Dictionary, i: int) -> Vector3:
	var offset := Vector3(-3.,0.,-1.) if i==0 else (Vector3(3.,0.,1.) if i==1 else Vector3(0.,0.,4.))
	return z.nearest_free_pos(r.pos + offset.rotated(Vector3.UP,r.angle))

func _remove(z: PlanetZone, r: Dictionary, guards: Array[Unit]) -> void:
	if not GameState.headless and z.active and visible(z.id): _w.orbital._ring_fx(z,r.pos)
	r.active = false
	r.wait = RELOAD
	r.guards.clear()
	r.path = PackedVector3Array()
	if _models.has(z.id): _models[z.id].hide()
	for u: Unit in guards:
		u.alive = false
		z.units.erase(u)
		u.queue_free()

func _recover(z: PlanetZone, r: Dictionary, present: bool, dt: float) -> void:
	r.progress = float(r.progress)+dt if present else 0.
	if not present:
		r.abandoned -= dt
		if r.abandoned<=0.: _remove(z,r,[])
		return
	if r.progress+.00001<CAPTURE_TIME: return
	_remove(z,r,[])
	r.captured += 1
	GameState.add_res("tauri","naquadah",REWARD,false,"Convoi · "+UiTheme.world_name(z.id))
	var trainees:=0
	for u: Unit in z.units:
		if not _foot(u) or u.in_phase() or u.flat_dist(r.pos)>RANGE or u.def.get("hero",false): continue
		u.gain_xp(FIELD_XP)
		trainees+=1
	var bonus:="   •   +%d XP aux soldats sur place"%FIELD_XP if trainees>0 else ""
	EventBus.alert.emit("Convoi capturé sur %s  •  +75 naquadah"%UiTheme.world_name(z.id)+bonus,"discovery",z.id,r.pos)
	EventBus.ping.emit(z.id,r.pos,UiTheme.GOLD)

func _advance(z: PlanetZone, r: Dictionary, dt: float) -> void:
	if r.structures!=z.buildings.size() or z.pos_blocked(r.path[r.next]):
		var detour := _path(z,r.pos,rendezvous(z.id))
		# A new building can completely cut the road. Recall by rings instead of crossing it.
		if detour.size()<2 or not z.line_clear(r.pos,detour[0]):
			_remove(z,r,_escort(z,r))
			return
		r.path = detour
		r.structures = z.buildings.size()
		r.next = 0
	var distance := SPEED*dt
	while distance>0. and r.next<r.path.size():
		var waypoint: Vector3 = r.path[r.next]
		var delta: Vector3 = waypoint-r.pos
		r.angle = atan2(-delta.x,-delta.z)
		r.pos = z.snap(r.pos.move_toward(waypoint,distance))
		distance -= delta.length()
		if distance>=0.: r.next += 1

func _trip(z: PlanetZone, r: Dictionary, guards: Array[Unit], dt: float) -> void:
	var present := false
	r.halt = maxf(0.,r.halt-dt)
	for u: Unit in z.units:
		if not _foot(u) or _w.phase.active(u): continue
		var distance := u.flat_dist(r.pos)
		if distance<=RANGE: present = true
		if distance<=16.: r.halt = 2.
	if guards.is_empty():
		_recover(z,r,present,dt)
		return
	for u: Unit in guards:
		if GameState.time-u.last_hit_time<3. or u.state==Unit.S.ATTACK: r.halt = 2.
	if r.halt<=0.:
		if r.next>=r.path.size():
			r.stop -= dt
			if r.stop<=0.:
				_remove(z,r,guards)
				return
		else:
			_advance(z,r,dt)
			if not r.active: return
	r.follow -= dt
	if r.follow>0.: return
	r.follow = .6
	for i in guards.size():
		var u: Unit = guards[i]
		if u.state==Unit.S.ATTACK and u.flat_dist(r.pos)<17.: continue
		u.guard_pos = _slot(z,r,i)
		if u.flat_dist(u.guard_pos)>1.4:
			u.order_move(u.guard_pos,false,true)

func tick(dt: float) -> void:
	for id: String in WORLDS:
		if not _w.zones.has(id) or GameState.stage(id)<GameState.STAGE_SCOUTED: continue
		var z: PlanetZone = _w.zones[id]
		if not _routes.has(id): _routes[id] = {"captured":0,"guards":[],"active":false,"wait":0.}
		var r: Dictionary = _routes[id]
		if not r.active and r.wait>0.:
			r.wait -= dt
			continue
		var mine := _mine(z)
		if not mine:
			if r.active: _remove(z,r,_escort(z,r))
			r.wait = 5.
			continue
		if not r.has("source"): r.source=mine.uid
		if not r.active: _launch(z,r,mine)
		if not r.active: continue
		var guards := _escort(z,r)
		if guards.size()!=r.guards.size():
			r.guards.clear()
			for u: Unit in guards: r.guards.append(u.uid)
		_trip(z,r,guards,dt)
		if GameState.headless or not r.active: continue
		if not z.active or not visible(id):
			if _models.has(id): _models[id].hide()
			continue
		if not _models.has(id):
			_models[id] = Barge.new()
			_models[id].setup(z)
		_models[id].refresh(r.pos,r.angle,guards.size(),r.progress/CAPTURE_TIME,dt)
