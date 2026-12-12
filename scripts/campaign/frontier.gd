extends RefCounted
## The two leads on Edora can be followed independently, in either order.
## Flags are part of the normal save. A returning patrol cannot earn a second reward.
const WORLDS := ["edora","kheb","langara"]
const METEOR := "edora_meteor"
const LIGHT := "kheb_lantern"
const TEMPLE := "kheb_archive"
const POWER := "langara_power"
const MARK := Color("#faad56")

static func _address(id: String, text: String) -> void:
	if GameState.discover(id, GameState.STAGE_KNOWN,"",false):
		EventBus.alert.emit("%s · Adresse ajoutée à l’Atlas [Tab]"%UiTheme.world_name(id),"discovery","",Vector3.ZERO)
		EventBus.subtitle.emit(text,6.)
		Audio.play_ui("discovery")

static func addresses() -> void:
	if not GalaxyCampaign.enabled(): return
	if GameState.stage("abydos")>=GameState.STAGE_SCOUTED:
		_address("edora","La sonde a isolé une seconde adresse parmi les symboles d’Abydos. Destination Édora.")
	if GameState.has_accord("edora"):
		_address("langara","Les fermiers d’Édora vous confient les coordonnées de leurs anciens partenaires de Kelowna.")
	if GameState.flags.has(METEOR):
		_address("kheb","Sous la pierre, une tablette intacte porte les six symboles de Kheb.")

static func lead(z: PlanetZone) -> Dictionary:
	if GameState.stage(z.id)<GameState.STAGE_SCOUTED: return {}
	match z.id:
		"edora":
			if not GameState.flags.has(METEOR):
				return {"title":"La pluie de feu","text":"Inspectez le cratère à l’est avec le MALP ou une équipe. Une tablette y émet un signal. À l’ouest, les fermiers connaissent une autre adresse.","target":z.poi.beacon}
			if not GameState.has_accord("edora"):
				return {"title":"Les marchands disparus","text":"Kheb est dans l’Atlas. Rejoignez le hameau de l’ouest à pied pour négocier l’accès à Langara.","target":z.poi.village}
			return {"title":"Les deux adresses","text":"Kheb et Langara sont accessibles depuis la Porte."}
		"kheb":
			if GameState.flags.has(TEMPLE):
				return {"title":"Le chemin des lanternes","text":"La vallée est cartographiée. Les deux gisements figurent sur votre minicarte."}
			if not GameState.flags.has(LIGHT):
				return {"title":"Une flamme sur le lac","text":"Menez une équipe à pied à la lanterne de la rive ouest. La lueur semble répondre à votre présence.","target":z.poi.beacon}
			return {"title":"L’autre rive","text":"Rejoignez à pied le temple de la rive est pour révéler la carte de la vallée.","target":z.poi.village}
		"langara":
			if not GameState.flags.has(POWER):
				return {"title":"La panne de Kelowna","text":"Envoyez un ingénieur du SGC à la centrale de la rive est pour rétablir le courant.","target":z.poi.beacon}
			if not GameState.has_accord("langara"):
				return {"title":"Le dernier train","text":"Les délégués de Kelowna sont à la gare, à l’ouest. Envoyez une équipe puis concluez l’accord dans l’Atlas.","target":z.poi.village}
			return {"title":"Le dernier train","text":"Les chercheurs de Kelowna collaborent avec le SGC."}
	return {}

static func _reached(z: PlanetZone, point: String, allow_probe:=false, engineer:=false) -> bool:
	var p: Vector3=z.poi[point]
	for u: Unit in z.units:
		if not u.alive or u.faction!="tauri" or u.flying or u.in_transit: continue
		if u.probe and not allow_probe: continue
		if engineer and u.type_id!="engineer": continue
		if u.flat_dist(p)<=10.: return true
	return false

static func tick(w: World) -> void:
	addresses()
	for id: String in WORLDS:
		if GameState.stage(id)<GameState.STAGE_SCOUTED: continue
		var z: PlanetZone=w.zones[id]
		if id=="edora" and not GameState.flags.has(METEOR) and _reached(z,"beacon",true):
			GameState.flags[METEOR]=true
			addresses()
		elif id=="kheb" and not GameState.flags.has(TEMPLE):
			if not GameState.flags.has(LIGHT):
				if _reached(z,"beacon"):
					GameState.flags[LIGHT]=true
					EventBus.ping.emit(id,z.poi.village,MARK)
					EventBus.alert.emit("Kheb · La flamme se reflète sur le fronton du temple, à l’est.","discovery",id,z.poi.village)
					Audio.play_ui("echo_call")
			elif _reached(z,"village"):
				GameState.flags[TEMPLE]=true
				# Chart the terrain once. Subsequent enemy movement still obeys fog of war.
				z.fog_exp.fill(1)
				for key: String in ["naq1","naq2"]:
					z.add_temp_reveal(z.poi[key],17.,25.)
				z.update_fog(z.active and not w.headless)
				if not w.headless: z._apply_visibility()
				EventBus.alert.emit("Kheb · Les archives du temple révèlent la vallée et ses deux gisements.","discovery",id,z.poi.village)
				Audio.play_ui("echo_reply")
		elif id=="langara" and not GameState.flags.has(POWER) and _reached(z,"beacon",false,true):
			GameState.flags[POWER]=true
			if not w.headless: preload("res://scripts/world/langara.gd").set_power(z,true)
			EventBus.ping.emit(id,z.poi.village,MARK)
			EventBus.alert.emit("Kelowna · Le courant est rétabli. La délégation vous attend à la gare.","discovery",id,z.poi.village)
			Audio.play_ui("sgc_return")
