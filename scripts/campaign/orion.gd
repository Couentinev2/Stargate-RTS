extends RefCounted
## Individuals are normal units, including during gate, ring and shuttle transit.
## Keep references out of flags. Recovery and ability clocks use campaign time.
const TEAM := ["sg_lead","sg_scholar","sg_medic","sg_scout"]
const NAMES := ["Vasseur","Nadir","Kouri","Park","Valmont"]
const COLORS := [Color("#ffb67b"),Color("#f0d382"),Color("#76e0ba"),Color("#85caff"),Color("#ffc977")]
const ABILITIES := [
	["Marche rapide", "move", "J", "Les troupes à pied à moins de 18 m avancent 35 % plus vite pendant 12 s.",40.],
	["Lire les glyphes","archive","I","Localise des ruines sur ce monde. Y envoie l’équipe sur un site repéré.",45.],
	["Soins d’urgence","infirmary","K","Rend 40 PV aux personnes blessées dans un rayon de 14 m.",50.],
	["Balayage","scan","L","Révèle le terrain et les mouvements dans un rayon de 65 m pendant 12 s.",60.]
]
const ORDERS := {
	"build":["Génie","Construction et réparations accélérées de 50 %."],
	"train":["Renforts","Entraînement des unités accéléré de 50 %."],
	"aid":["Évacuation","Retour des blessés de SG-1 avancé de 40 s."]
}
const DURATION := 40.
const REQUEST_DELAY := 100.
const DISPATCHED := "orion_dispatched"
const RESERVED := "orion_team_reserved"
const FIRST_RECOVERY := 75
const RECOVERY_STEP := 30
const MAX_RECOVERY := 165
const INFIRMARY_DISCOUNT := 30
var world: World
var members := {}

func setup(w: World) -> void:
	world=w
	if not GalaxyCampaign.enabled(): return
	# Old saves may have a regular squad numbered 1. Include passengers
	# aboard ships, which are still children of ent_root but absent from z.units.
	var migrate:=not GameState.flags.has(RESERVED)
	var used: Dictionary={}
	var renumber: Array[Unit]=[]
	for z: PlanetZone in world.zone_list:
		for n in z.ent_root.get_children():
			if not n is Unit or not n.alive or n.faction!="tauri":
				continue
			if TEAM.has(n.type_id):
				members[n.type_id]=n
				if migrate: n.team=1
			elif migrate and n.team==1:
				renumber.append(n)
			elif migrate and n.team>1:
				used[n.team]=true
	if migrate:
		var number:=2
		while used.has(number):
			number+=1
		for u in renumber:
			u.team=number
		GameState.flags[RESERVED]=true
		world._refresh_team_tags()

func get_member(id: String) -> Unit:
	var u: Unit=members.get(id)
	return u if is_instance_valid(u) and u.alive else null

func deployed(u: Unit) -> bool:
	return is_instance_valid(u) and u.alive and not u.in_transit and u.zone.units.has(u)

func available(z: PlanetZone = null) -> Array[Unit]:
	var list: Array[Unit]=[]
	for id: String in TEAM:
		var u:=get_member(id)
		if deployed(u) and (not z or u.zone==z):
			list.append(u)
	return list

func remaining(key: String) -> int:
	return maxi(0,ceili(float(GameState.flags.get(key,0.))-GameState.time))

func recovery(id: String) -> int:
	return remaining("recover_"+id)

func injuries(id: String) -> int:
	# Earlier saves retained veteran data after evacuation but had no counter.
	return int(GameState.flags.get("injuries_"+id,1 if GameState.flags.has("service_"+id) else 0))

func next_recovery(id: String) -> int:
	var seconds:=mini(MAX_RECOVERY,FIRST_RECOVERY+RECOVERY_STEP*injuries(id))
	if world.count_buildings("tauri","infirmary",true)>0:
		seconds-=INFIRMARY_DISCOUNT
	return seconds

func cooldown(id: String) -> int:
	return remaining("ability_"+id)

func _return(id: String) -> Unit:
	var z: PlanetZone=world.zones.earth
	var index:=TEAM.find(id)
	var p:=Vector3(-3.+index*2.,0.,4.5) if z.poi.has("north") else z.gate_pos+Vector3(-3.+index*2.,0.,15.)
	var u:=world.spawn_unit(id,"tauri",z,p)
	u.team=1
	u.stance=Unit.STANCE_DEFENSIVE
	u.heading=PI
	members[id]=u
	if GameState.flags.has("recover_"+id):
		var saved: Array=GameState.flags.get("service_"+id,[0.,0])
		u.rank=int(saved[1])
		u.xp=float(saved[0])
		u.recompute_stats()
		u.hp=u.max_hp
		GameState.flags.erase("recover_"+id)
		EventBus.alert.emit("%s reprend du service au SGC."%NAMES[index],"info","earth",u.position)
	return u

func evacuate(u: Unit) -> void:
	if not TEAM.has(u.type_id) or members.get(u.type_id)!=u: return
	members.erase(u.type_id)
	var t:=next_recovery(u.type_id)
	GameState.flags["injuries_"+u.type_id]=injuries(u.type_id)+1
	GameState.flags["recover_"+u.type_id]=GameState.time+t
	GameState.flags["service_"+u.type_id]=[u.xp,u.rank]
	world.recompute_pop("tauri")
	EventBus.alert.emit("Évacuation de %s · Retour au SGC dans %d s."%[NAMES[TEAM.find(u.type_id)],int(t)],"danger",u.zone.id,u.position)

func tick() -> void:
	if not GalaxyCampaign.enabled() or GalaxyCampaign.prologue_stage()!="done" or GameState.over: return
	var earth: PlanetZone=world.zones.earth
	if not earth.has_command("tauri"): return
	var added:=false
	for id: String in TEAM:
		if not get_member(id) and recovery(id)==0:
			_return(id)
			added=true
	if added:
		world.recompute_pop("tauri")
		world._refresh_team_tags()
	if not GameState.flags.has(DISPATCHED):
		GameState.flags[DISPATCHED]=true
	var medic:=get_member("sg_medic")
	if not deployed(medic) or medic.stun_t>0.: return
	var patient: Unit
	var nearest:=10.
	for u: Unit in medic.zone.units:
		if not _patient(u) or GameState.time-u.last_hit_time<5.: continue
		var d:=medic.flat_dist(u.position)
		if d<=nearest:
			nearest=d
			patient=u
	if patient and not world.phase.active(medic): patient.heal(5.)

func _patient(u: Unit) -> bool:
	return u.alive and not u.in_transit and u.faction=="tauri" and not u.flying and not u.probe and u.hp<u.max_hp

func _signal(z: PlanetZone, p: Vector3, color: Color, message: String) -> void:
	EventBus.ping.emit(z.id,p,color)
	EventBus.alert.emit(message,"info",z.id,p)
	Audio.play_ui("echo_reply",.4)

func use(id: String) -> String:
	var i:=TEAM.find(id)
	var u:=get_member(id)
	if i<0 or not deployed(u) or u.stun_t>0. or u.zone!=world.active_zone or GameState.over or world.paused:
		return "Spécialiste indisponible."
	if cooldown(id)>0: return "Compétence en recharge."
	var z:=u.zone
	var point:=u.position
	var text: String=ABILITIES[i][0]
	match id:
		"sg_lead":
			var count:=0
			for ally: Unit in z.units:
				if World.can_team(ally) and not ally.in_transit and u.flat_dist(ally.position)<=18.:
					ally.march_until=GameState.time+12.
					count+=1
			text="Marche rapide · %d membres accélérés pendant 12 s."%count
		"sg_scholar":
			var site:=world.digs.nearest_study(z,u.position,true)
			# Prefer an uncharted ruin when a closer one is already marked.
			for candidate: Dictionary in world.digs.sites_of(z):
				if not candidate.done and not z.is_explored_at(candidate.pos):
					site=candidate
					break
			if site.is_empty(): return "Aucune fouille en attente sur ce monde."
			point=site.pos
			z.add_temp_reveal(point,9.,4.)
			text="Nadir · Des inscriptions ! Cliquez ici pour voir le site. Y mène à la fouille la plus proche."
		"sg_medic":
			var count:=0
			for ally: Unit in z.units:
				if _patient(ally) and u.flat_dist(ally.position)<=14.:
					ally.heal(40.)
					count+=1
			if not count: return "Aucun blessé à moins de 14 m."
			text="Kouri · %d personnes soignées."%count
		"sg_scout":
			z.add_temp_reveal(point,65.,12.)
			text="Park · Secteur sous surveillance pendant 12 s."
	if id in ["sg_scholar","sg_scout"]:
		z.update_fog(not world.headless)
		if not world.headless: z._apply_visibility()
	world.phase.break_phase(u)
	GameState.flags["ability_"+id]=GameState.time+float(ABILITIES[i][4])
	_signal(z,point,COLORS[i],text)
	return ""

func order_blocked(action: String) -> String:
	if not ORDERS.has(action) or not world.zones.earth.has_command("tauri") or world.paused or GameState.over:
		return "Poste de commandement indisponible."
	if remaining("orion_next")>0: return "Nouvel ordre dans %d s."%remaining("orion_next")
	if action=="aid":
		for id: String in TEAM:
			if recovery(id)>0: return ""
		return "Aucun membre de SG-1 en convalescence."
	if action=="build":
		for u: Unit in world.active_zone.units:
			if u.faction=="tauri" and u.worker and u.alive: return ""
		return "Aucun ingénieur sur ce monde."
	for b: Building in world.active_zone.buildings:
		if b.faction=="tauri" and b.alive and b.built and b.def.has("trains"): return ""
	return "Aucun centre de formation sur ce monde."

func order(action: String) -> String:
	var reason:=order_blocked(action)
	if reason!="": return reason
	var z:=world.active_zone
	GameState.flags["orion_next"]=GameState.time+REQUEST_DELAY
	GameState.flags["orion_zone"]=z.id
	GameState.flags["orion_order"]=action
	GameState.flags["orion_until"]=GameState.time+(0. if action=="aid" else DURATION)
	var text: String=ORDERS[action][0]
	if action=="aid":
		for id: String in TEAM:
			if recovery(id)>0: GameState.flags["recover_"+id]-=40.
		text="Retour des blessés avancé de 40 s."
	else:
		text+=" · "+UiTheme.world_name(z.id)+" · 40 s"
	EventBus.alert.emit("Générale Valmont · "+text,"info","",Vector3.ZERO)
	Audio.play_ui("sgc_return",.45)
	return ""
