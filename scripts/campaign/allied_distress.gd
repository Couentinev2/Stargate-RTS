extends RefCounted
## Optional allied dispatch. Only an accepted call puts soldiers on the map.
## Staging and combat both run on simulation time, including away from the village.
const APPROACHES := {
	# The rally points are on the open roads at the village entrances. The
	# attackers start beyond the bend / bridge, not inside the civilian props.
	"abydos": ["Les portes de Nagada", "Les sentinelles de Nagada ont repéré des Jaffas au nord du marché.", Vector3(114,0,48), Vector3(110,0,-20)],
	"cimmeria": ["Le pont de Cimméria", "Les guetteurs ont vu des Jaffas près du pont, au sud du village.", Vector3(-50,0,44), Vector3(-2,0,41)],
	"edora": ["Les fermes d’Édora", "Des fermiers fuient les Jaffas sur la route à l’est du village.", Vector3(-46,0,11), Vector3(23,0,23)],
	"langara": ["Le quai de Kelowna", "La gare demande de l’aide. Des Jaffas remontent la rive sud.", Vector3(-66,0,27), Vector3(-24,0,78)]
}
const DEFEND := 90.
const CAPTURE := 15.
const RADIUS := 9.
const REWARD := 90
const AID := 25
const XP := 40
const COOLDOWN := 420.

var _w: World
var _id := ""
var _state := ""
var _last := ""
var _cooldown := 0.
var _point := Vector3.ZERO
var _left := 0.
var _occupation := 0.
var _warned := false
var _wave := 0
var _raiders: Array = []
var _paid := 0
var _clock := 0.
var _marker: Node3D
var _label: Label3D

func setup(w: World, data: Dictionary) -> void:
	_w = w
	_last = data.get("last","")
	_cooldown = data.get("cooldown",0.)
	_id = data.get("id","")
	if not APPROACHES.has(_id) or not w.zones.has(_id):
		_id = ""
		return
	_state = data.state
	_point = data.point
	_left = data.left
	_occupation = data.occupation
	_warned = data.get("warned",false)
	_wave = data.wave
	_raiders = data.raiders.duplicate()
	_paid = data.paid
	_clock = data.get("clock",0.)
	if _state == "active":
		_update_marker()

func save() -> Dictionary:
	return {"last":_last, "cooldown":_cooldown, "id":_id, "state":_state,
		"point":_point, "left":_left, "occupation":_occupation, "wave":_wave,
		"raiders":_raiders.duplicate(), "paid":_paid, "clock":_clock,"warned":_warned}

func is_raider(u: Unit) -> bool:
	return _raiders.has(u.uid)

func _eligible(id: String) -> bool:
	return _w.zones.has(id) and GameState.stage(id) >= GameState.STAGE_SCOUTED \
		and not GameState.is_sanctuary(id) and GameState.accord_active(id)

func _offer() -> void:
	# Prefer a different ally next time, even if Abydos is always available.
	var ids := APPROACHES.keys()
	var last := ids.find(_last)
	for offset in ids.size():
		var id: String = ids[(last+1+offset)%ids.size()]
		if not _eligible(id):
			continue
		var z: PlanetZone = _w.zones[id]
		var p := z.nearest_free_pos(APPROACHES[id][2])
		if z.pos_blocked(p) or not _connected(z,z.nearest_free_pos(z.gate_pos),p):
			continue
		_id = id
		_state = "offered"
		_point = p
		_left = 90. if id=="abydos" else 65.
		_wave = 3 + clampi(GameState.difficulty,0,2) + (2 if id=="abydos" else 0)
		_occupation = 0.
		_warned = false
		_paid = 0
		_alert("%s demande des renforts. Missions [O]." % UiTheme.world_name(id),"operation")
		return

func accept() -> String:
	if _state!="offered" or not _eligible(_id) or GameState.over:
		return "Aucun appel allié disponible."
	var z: PlanetZone = _w.zones[_id]
	if z.pos_blocked(_point) or not _connected(z,z.nearest_free_pos(z.gate_pos),_point):
		return "Libérez le passage entre la Porte et le point de défense."
	_state = "active"
	_clock = 0.
	_reveal(z)
	_update_marker()
	_alert("%s · Ralliez le cercle. Assaut dans %d s." % [UiTheme.world_name(_id),int(_left)],"info")
	return ""

func close() -> void:
	if _state in ["won","lost"]:
		_reset(COOLDOWN)

func _reset(delay: float) -> void:
	_last = _id
	_id = ""
	_state = ""
	_cooldown = delay
	_clock = 0.

func _alert(msg: String, kind: String) -> void:
	EventBus.ping.emit(_id,_point,UiTheme.RED if kind=="danger" else UiTheme.GOLD)
	EventBus.alert.emit("Valmont · "+msg,kind,_id,_point)

func dossier() -> Dictionary:
	if _state=="":
		return {}
	var text := ""
	var t := ceili(_left)
	var count := _wave if _state in ["offered","active"] and _raiders.is_empty() else _raiders.size()
	match _state:
		"offered":
			text = "%s Vous aurez %d s avant l’assaut de %d Jaffas. Victoire +%d naquadah et +%d XP. Défaite jusqu’à −%d naquadah." % [APPROACHES[_id][1],t,_wave,REWARD,XP,AID]
		"active":
			if _raiders.is_empty():
				text = "Assaut dans %d s. Placez vos soldats dans le cercle et repoussez %d Jaffas. Ils prennent la zone après %d s d’occupation sans opposition." % [t,_wave,int(CAPTURE)]
			else:
				text = "Tenez encore %d s ou repoussez les Jaffas (%d). Gardez un soldat dans le cercle. Occupation ennemie %d/%d s." % [t,_raiders.size(),int(_occupation),int(CAPTURE)]
		"won":
			text = "L’assaut est repoussé. Nos alliés envoient %d naquadah. Les défenseurs sur place gagnent %d XP." % [REWARD,XP]
		"lost":
			text = "Les Jaffas ont pillé le village. Le SGC verse %d naquadah pour reconstruire. Notre alliance tient." % _paid
	return {"id":_id,"state":_state,"title":APPROACHES[_id][0],"text":text,
		"target":_point,"point":_point,"left":_left,"occupation":_occupation,"count":count}

func _connected(z: PlanetZone, a: Vector3, b: Vector3) -> bool:
	return not z.astar.get_id_path(z.cell_of(a),z.cell_of(b),false).is_empty()

func _formation(z: PlanetZone) -> Array[Vector3]:
	# Use the grid after construction, not just the original road. Don't
	# teleport directly on top of a player who anticipated the approach.
	var origin: Vector3 = APPROACHES[_id][3]
	var best: Array[Vector3] = []
	for offset: Vector3 in [Vector3.ZERO,Vector3.LEFT*21.,Vector3.RIGHT*21.,Vector3.FORWARD*21.,Vector3.BACK*21.]:
		var p := origin+offset
		if not z.in_bounds(p,6.) or p.distance_to(_point)<44.:
			continue
		var camp := false
		for u: Unit in z.units:
			if u.alive and u.faction=="tauri" and u.flat_dist(p)<16.:
				camp = true
				break
		if camp:
			continue
		var row: Array[Vector3] = []
		for i in _wave:
			var s := z.nearest_free_pos(p+Vector3((i%3-1)*2.4,0,floori(i/3.)*2.4))
			if not z.pos_blocked(s) and _connected(z,s,_point):
				row.append(s)
		if row.size()>best.size():
			best = row
		if best.size()==_wave:
			break
	return best

func _begin(z: PlanetZone) -> void:
	var lineup := _formation(z)
	if lineup.is_empty():
		_alert("L’accès au village est bloqué. Les Jaffas renoncent à l’assaut.","info")
		_retreat(z)
		_reset(COOLDOWN)
		return
	for pos in lineup:
		var u := _w.spawn_unit("jaffa","goauld",z,pos)
		GameState.factions.goauld.pop -= u.pop
		u.pop = 0
		u.is_guard = true
		u.guard_pos = _point
		u.stance = Unit.STANCE_DEFENSIVE
		u.tier_name = "Raid · "+UiTheme.world_name(_id)
		u.order_move(_point,false,true)
		_raiders.append(u.uid)
	_left = DEFEND
	_alert("%s · Les Jaffas approchent ! Tenez %d s ou repoussez l’assaut." % [UiTheme.world_name(_id),int(DEFEND)],"danger")

func _defender(u: Unit) -> bool:
	return u.alive and u.faction=="tauri" and u.is_military() and not u.flying and not u.in_transit

func _fight(z: PlanetZone, dt: float) -> void:
	var alive: Array = []
	var attacking := false
	var defending := false
	for u: Unit in z.units:
		if _defender(u) and u.flat_dist(_point)<=RADIUS:
			defending = true
		if not u.alive or u.faction!="goauld" or not is_raider(u):
			continue
		alive.append(u.uid)
		if u.flat_dist(_point)<=RADIUS:
			attacking = true
		elif u.is_idle():
			u.order_move(_point,false,true)
	_raiders = alive
	if attacking and not defending:
		if not _warned:
			_warned = true
			_alert("%s · Les Jaffas occupent le cercle. Envoyez un soldat !" % UiTheme.world_name(_id),"danger")
		_occupation += dt
	else:
		_occupation = maxf(0.,_occupation-dt*2.)
	if _occupation>=CAPTURE:
		_finish(z,false)
	elif _raiders.is_empty() or _left<=0.:
		_finish(z,true)

func _finish(z: PlanetZone, success: bool) -> void:
	_state = "won" if success else "lost"
	_left = 0.
	_retreat(z)
	if success:
		GameState.add_res("tauri","naquadah",REWARD,false,"Secours allié")
		for u: Unit in z.units:
			if _defender(u) and u.flat_dist(_point)<=RADIUS+15.:
				u.gain_xp(XP)
		_alert("%s · Défense réussie. +%d naquadah, +%d XP aux défenseurs." % [UiTheme.world_name(_id),REWARD,XP],"discovery")
	else:
		_paid = mini(AID,floori(GameState.res("tauri","naquadah")))
		GameState.spend("tauri",{"naquadah":_paid})
		_alert("%s · Village pillé. Reconstruction −%d naquadah. Alliance préservée." % [UiTheme.world_name(_id),_paid],"danger")

func _retreat(z: PlanetZone) -> void:
	# Withdrawal is not a kill: no salvage, false score or bonus income.
	for u: Unit in z.units.duplicate():
		if not is_raider(u) or u.faction!="goauld" or not u.alive:
			continue
		if z.is_visible_at(u.position):
			FX.spark(z,u.position+Vector3.UP,UiTheme.GOLD,1.8)
		u.alive = false
		u.set_selected(false)
		z.units.erase(u)
		u.queue_free()
	_raiders.clear()
	if is_instance_valid(_marker):
		_marker.visible = false
		_marker.queue_free()
		_marker = null
		_label = null

func _reveal(z: PlanetZone) -> void:
	# Only the district around the allied radio is revealed.
	z.add_temp_reveal(_point,RADIUS+3.,1.2)

func _update_marker() -> void:
	if GameState.headless:
		return
	var z: PlanetZone = _w.zones[_id]
	if not is_instance_valid(_marker):
		_marker = Node3D.new()
		z.decor.add_child(_marker)
		_marker.position = _point
		var ring := Orbital.ground_ring(RADIUS,Kit.unshaded("allied_distress",UiTheme.GOLD,1.4))
		_marker.add_child(ring)
		Orbital.fit_ring(ring,z,_point)
		_label = Label3D.new()
		_label.position.y = 5.5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.fixed_size = true
		_label.no_depth_test = true
		_label.render_priority = 6
		_label.pixel_size = .0011
		_label.font = UiTheme.font_stencil()
		_label.font_size = 19
		_label.outline_size = 6
		_marker.add_child(_label)
	_label.modulate = UiTheme.RED if _occupation>0. else UiTheme.GOLD
	if _occupation>0.:
		_label.text = "OCCUPATION  %d/%d s" % [int(_occupation),int(CAPTURE)]
	else:
		_label.text = ("ASSAUT DANS  %d s" if _raiders.is_empty() else "TENIR  %d s") % ceili(_left)

func tick(dt: float) -> void:
	if _state in ["won","lost"] or GameState.over or GalaxyCampaign.prologue_stage()!="done":
		return
	if _cooldown>0.:
		_cooldown -= dt
		return
	_clock += dt
	if _clock<.5:
		return
	var elapsed := _clock
	_clock = 0.
	if _state=="":
		_offer()
		return
	if _state=="offered":
		if not _eligible(_id):
			_reset(10.)
		return
	var z: PlanetZone = _w.zones[_id]
	_left = maxf(0.,_left-elapsed)
	if _raiders.is_empty():
		if _left<=0.:
			_begin(z)
		elif _left<=15. and _left+elapsed>15.:
			_alert("%s · Quinze secondes avant l’assaut." % UiTheme.world_name(_id),"info")
	else:
		_fight(z,elapsed)
	if _state=="active":
		_reveal(z)
		_update_marker()
