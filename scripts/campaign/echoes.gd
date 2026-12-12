extends RefCounted
## Three notes. The player may reach each place before hearing its story.
## Never assume the cartouche, the laboratory or the main alliance is complete.
const VILLAGE := "echo_bell"
const SURVEY := "echo_survey"
const STEPS := ["", "abydos", "cimmeria", "cimmeria", "cimmeria"]
const TITLES := ["", "Trois notes sous le sable", "La sonneuse du fjord", "Le pont du sud", "La dernière cloche", "Une réponse", "Les voix retrouvées"]
const TINT := Color("#79eaf2")
const SCAN_TIME := 5.
var _w: World
var _clock := 0.
var _art := {}
var _sites := {}
var stage := 0
var progress := 0.
var source := ""
var branch := ""

func setup(w: World, data: Dictionary) -> void:
	_w = w
	if not w.living():
		return
	stage = int(data.get("stage",0))
	progress = float(data.get("progress",0.))
	branch = str(data.get("branch",""))
	source = str(data.get("source",""))
	var ab: PlanetZone = w.zones.abydos
	var ci: PlanetZone = w.zones.cimmeria
	# The pedestals stand beside the lanes, never in the walkable throat.
	_sites.abydos = ab.snap(ab.poi.cave + Vector3(5.7,0,9.))
	_sites.cimmeria = ci.ground(-9.,56.)
	for id: String in _sites:
		var z: PlanetZone = w.zones[id]
		z.set_nobuild_disc(_sites[id],3.)
		if not w.headless:
			var stone := preload("res://scripts/campaign/echo_stone.gd").new()
			stone.setup(z,_sites[id])
			_art[id] = stone
	_update_art(0.)

func save() -> Dictionary:
	return {"stage":stage,"progress":progress,"branch":branch,"source":source}

func destination() -> String:
	if stage < 5:
		return STEPS[stage]
	return "nox" if branch==VILLAGE else "heliopolis"

func target() -> Vector3:
	var id := destination()
	if id == "":
		return Vector3.ZERO
	var z: PlanetZone = _w.zones[id]
	match stage:
		2: return z.snap(z.poi.village)
		5,6: return z.snap(z.poi.grove if id=="nox" else z.poi.ruins)
	return _sites[id]

func lead(id: String) -> Dictionary:
	if stage==0 or destination()!=id:
		return {}
	var surveyed := GameState.stage(id) >= GameState.STAGE_SCOUTED
	var d := {"title":TITLES[stage],"text":"","target":target(),"locate":surveyed and stage!=6,"choice":stage==4}
	match stage:
		1:
			d.text = "%s a capté trois notes à intervalles réguliers. Passez le pont de l’ouest et restez 5 s près de la pierre à l’entrée de la galerie." % source
			d.text += "\nRelevé du signal  ·  %d / 5 s" % floori(progress)
		2:
			d.text = "La pierre a livré l’adresse de Cimméria. Une cloche répond depuis le village à l’ouest de la Porte. Amenez-y un membre de l’expédition."
		3:
			d.text = "Eydis, sonneuse du fjord  ·  « Quand ma mère a fui par le grand cercle, j’ai frappé ces trois notes. La pierre me répond encore. »\nAvec une équipe, gagnez le cadran à l’est du pont sud."
		4:
			d.text = "Le cœur de cristal contient un message vieux de vingt ans. Une seule lecture est possible.\nEydis peut traduire le chant. Le laboratoire du SGC peut en extraire le signal."
		5:
			if branch==VILLAGE:
				d.text = "Les habitants ont reconnu le chant des Nox. Accompagnez une équipe au bosquet.\nCimméria  ·  +5 naquadah par livraison alliée."
			else:
				d.text = "Le laboratoire a localisé un relais des Anciens. Envoyez une équipe au hall des Quatre Races.\nMALP  ·  +14 m de visibilité sur tous les mondes."
		6:
			if branch==VILLAGE:
				d.text = "Au bosquet, une femme a repris la mélodie. Pour la première fois depuis vingt ans, la cloche a sonné pour un retour.\nCimméria  ·  +5 naquadah par livraison alliée."
			else:
				d.text = "Dans les archives, Eydis entend la voix de sa mère. Derrière la voix, les cris d’un enfant qui vient de naître. Elle a un frère parmi les étoiles.\nMALP  ·  +14 m de visibilité sur tous les mondes."
			d.text += "\nExpédition terminée  ·  60 naquadah reçus."
	return d

func _advance(next: int, line: String) -> void:
	stage = next
	progress = 0.
	var id := destination()
	var surveyed := GameState.stage(id)>=GameState.STAGE_SCOUTED
	if surveyed:
		EventBus.ping.emit(id,target(),TINT)
	var site := target() if surveyed else Vector3.ZERO
	EventBus.alert.emit("%s · %s · Atlas [Tab]" % [TITLES[stage], UiTheme.world_name(id)],"discovery",id if surveyed else "",site)
	EventBus.subtitle.emit(line,7.)
	Audio.play_ui("echo_reply" if stage==6 else "echo_call",.82)

func choose(to_village: bool) -> bool:
	if stage != 4 or GameState.over:
		return false
	branch = VILLAGE if to_village else SURVEY
	GameState.flags[branch] = true
	var dest := "nox" if to_village else "heliopolis"
	GameState.discover(dest,GameState.STAGE_KNOWN,"",false)
	_advance(5,"Eydis a reconnu un nom dans le chant. « Les Nox. Ma mère est passée chez eux. »" if to_village else "Le laboratoire a isolé une seconde adresse dans le signal. Cap sur Héliopolis.")
	_update_art(0.)
	return true

func _near(id: String, p: Vector3, distance: float, accept_probe: bool) -> Unit:
	for u: Unit in _w.zones[id].units:
		if u.alive and not u.in_transit and u.faction=="tauri" and not u.flying and (accept_probe or not u.probe) and u.flat_dist(p)<=distance:
			return u
	return null

func _update_art(dt: float) -> void:
	for id: String in _art:
		var z: PlanetZone = _w.zones[id]
		var shown := z.active and z.is_explored_at(_sites[id])
		_art[id].visible = shown
		if shown:
			var lit := stage>=2 if id=="abydos" else stage>=4
			var fraction := progress/SCAN_TIME if id=="abydos" else 0.
			_art[id].step(dt,lit,fraction,branch==VILLAGE)

func tick(dt: float) -> void:
	if not _w.living() or GalaxyCampaign.prologue_stage()!="done" or GameState.over:
		return
	_update_art(dt)
	if stage==4 or stage==6:
		return
	_clock += dt
	if _clock < .25:
		return
	var elapsed := _clock
	_clock = 0.
	var id := destination() if stage>0 else "abydos"
	if GameState.stage(id)<GameState.STAGE_SCOUTED:
		return
	match stage:
		0:
			var u := _near(id,_w.zones[id].gate_pos,1000.,true)
			if u != null:
				source = "Le MALP" if u.probe else "La radio de l’équipe"
				_advance(1,"%s capte une suite de trois notes à l’ouest. Un écho remonte de la galerie." % source)
		1:
			if _near(id,target(),16.,true)!=null:
				progress += elapsed
				if progress >= SCAN_TIME:
					GameState.discover("cimmeria",GameState.STAGE_KNOWN,"",false)
					_advance(2,"Sous le sable, un cadran s’allume. Six symboles désignent un monde de glace.")
		2:
			if _near(id,target(),18.,false)!=null:
				_advance(3,"Eydis · « Ces trois notes, c’est moi qui les ai jouées. Il y a vingt ans. »")
		3:
			if _near(id,target(),13.,false)!=null:
				_advance(4,"Le cadran ne tiendra que le temps d’une lecture. Choisissez à qui confier le cristal dans l’Atlas.")
		5:
			if _near(id,target(),27.,false)!=null:
				GameState.add_res("tauri","naquadah",60.,false,"Les voix retrouvées")
				_advance(6,"Eydis · « C’est sa voix. Elle connaît encore la fin de ma chanson. »  +60 naquadah")
