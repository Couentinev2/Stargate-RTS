extends RefCounted
## Contracts are optional. A capture always pays out, even without a contract.
## Only serializable campaign flags are stored, never live unit references.
const KEY := "valmont_contracts"
const TITLES := {"survey":"Les voix du sable","cargo":"La route du naquadah","mine":"Veine noire"}
const REWARD := {"survey":40,"cargo":25,"mine":90}
var w: World
var records: Dictionary
var elapsed:=0.

func setup(world: World) -> void:
	w=world
	records=GameState.flags.get(KEY,{})
	GameState.flags[KEY]=records

func _survey_done() -> bool:
	for site: Dictionary in w.digs.sites_of(w.zones.abydos):
		if site.done: return true
	return false

func _mine(id: String) -> Building:
	if not w.zones.has(id) or GameState.stage(id)<GameState.STAGE_SCOUTED: return null
	return w.freight._mine(w.zones[id])

func _finish(key: String, success: bool) -> void:
	var r: Dictionary=records[key]
	if r.state!="active": return
	r.state="won" if success else "lost"
	var msg: String=TITLES[r.kind]+" · "+UiTheme.world_name(r.id)
	if success:
		GameState.add_res("tauri","naquadah",REWARD[r.kind],false,"Mission · "+TITLES[r.kind])
		EventBus.alert.emit("Valmont · %s. Prime de %d naquadah."%[msg,REWARD[r.kind]],"discovery",r.id,r.point)
	else:
		EventBus.alert.emit("Valmont · %s. Cible disparue, mission levée."%msg,"info",r.id,r.point)

func destroyed(b: Building, attacker: Entity) -> void:
	var key: String="mine_"+b.zone.id
	if records.has(key) and records[key].uid==b.uid:
		_finish(key,is_instance_valid(attacker) and attacker.faction=="tauri")

func tick(dt: float) -> void:
	elapsed+=dt
	if elapsed<.25 or GalaxyCampaign.prologue_stage()!="done": return
	elapsed=0.
	for key: String in records:
		var r: Dictionary=records[key]
		if r.state!="active": continue
		if r.kind=="survey":
			if _survey_done(): _finish(key,true)
		elif r.kind=="cargo" and w.freight.captured(r.id)>r.start:
			_finish(key,true)
		else:
			var b:=_mine(r.id)
			if not b or b.uid!=r.uid:
				_finish(key,false)
			elif r.kind=="mine" and not GameState.headless and not b.has_node("MissionTarget"):
				var tag:=Label3D.new()
				tag.name="MissionTarget"
				tag.text="VEINE NOIRE"
				tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
				tag.font=UiTheme.font_bold()
				tag.font_size=20
				tag.fixed_size=true
				tag.pixel_size=.001
				tag.position=Vector3.UP*8.5
				tag.outline_size=7
				tag.modulate=UiTheme.RED
				b.add_child(tag)
	var notify:=""
	for id: String in w.freight.WORLDS:
		if GameState.flags.has("ops_seen_"+id) or not _mine(id): continue
		GameState.flags["ops_seen_"+id]=true
		notify=id
	if notify!="":
		EventBus.alert.emit("Valmont · %s. Une mine et un convoi repérés. Missions [O]."%UiTheme.world_name(notify),"operation",notify,w.freight.rendezvous(notify))

func _card(kind: String, id: String, p: Vector3, uid:=0) -> Dictionary:
	var key:=kind+"_"+id
	var state: String=records[key].state if records.has(key) else "offered"
	var text:=""
	var note:=""
	match kind:
		"survey":
			text="« Un signal se répète sous le sable. J’aimerais savoir qui a gravé ces symboles. »"
			note="Envoyez un MALP depuis l’Atlas [Tab]. Sur Abydos, terminez une fouille [Y] avec Nadir ou un archéologue du laboratoire."
		"cargo":
			text="« Nos contacts ont identifié une cargaison de naquadah. La caravane civile doit passer sans encombre. »"
			note="Clic droit sur le convoi goa’uld en vue [U]. Éliminez son escorte et gardez un soldat à moins de 10 m pendant 6 s. Chaque prise rapporte 75 naquadah. Les soldats hors SG-1 présents à la saisie gagnent 40 XP."
		"mine":
			text="« Cette mine alimente les convois. Si vous la détruisez, il n’y aura plus de cargaisons à saisir ici. »"
			note="Repérez la mine goa’uld puis donnez l’ordre de l’attaquer par clic droit. Prévoyez des renforts. La saisie du convoi reste facultative."
	if state=="won":
		note="Mission accomplie. La prime a été versée au SGC."
	elif state=="lost":
		note="La ligne est coupée. Cette mission est annulée sans pénalité."
	return {"key":key,"kind":kind,"id":id,"title":TITLES[kind],"state":state,"target":p,"uid":uid,
		"text":text,"note":note,"reward":REWARD[kind]}

func cards() -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if not w or GalaxyCampaign.prologue_stage()!="done": return out
	var d:=w.distress.dossier()
	if not d.is_empty():
		d.key="defense_"+d.id
		d.kind="defense"
		d.note=d.text
		d.text="« Nos alliés nous appellent à l’aide. Les Goa’uld marchent sur leur village. Pouvez-vous envoyer une équipe ? »"
		out.append(d)
	var survey:="survey_abydos"
	if records.has(survey) or not _survey_done():
		var z: PlanetZone=w.zones.abydos
		var site:=w.digs.nearest_study(z,z.gate_pos)
		if not w.digs.sites_of(z).is_empty():
			out.append(_card("survey","abydos",site.get("pos",z.gate_pos)))
	for id: String in w.freight.WORLDS:
		var b:=_mine(id)
		for kind: String in ["cargo","mine"]:
			var key:=kind+"_"+id
			if not b and not records.has(key): continue
			var point: Vector3=b.position if b else records[key].point
			if kind=="cargo": point=w.freight.target(id) if w.freight.visible(id) else w.freight.rendezvous(id)
			out.append(_card(kind,id,point,b.uid if b else 0))
	return out.filter(func(c: Dictionary) -> bool: return c.state!="archived")

func get_card(key: String) -> Dictionary:
	for c: Dictionary in cards():
		if c.key==key: return c
	return {}

func accept(key: String) -> String:
	var c:=get_card(key)
	if c.is_empty() or c.state!="offered" or GameState.over: return "Cette mission n’est plus disponible."
	if c.kind=="defense": return w.distress.accept()
	records[key]={"kind":c.kind,"id":c.id,"uid":c.uid,"point":c.target,"state":"active","start":w.freight.captured(c.id)}
	return ""

func archive(key: String) -> void:
	var c:=get_card(key)
	if c.is_empty() or c.state not in ["won","lost"]: return
	if c.kind=="defense": w.distress.close()
	else: records[key].state="archived"

func hint(id: String) -> String:
	var d:=w.distress.dossier()
	if not d.is_empty() and d.id==id and d.state=="active": return d.text
	if records.get("cargo_"+id,{}).get("state","")=="active": return w.freight.report(id)+" [U]"
	if records.get("mine_"+id,{}).get("state","")=="active": return "Veine noire · Détruisez la mine goa’uld repérée [O]."
	if id=="abydos" and records.get("survey_abydos",{}).get("state","")=="active": return "Terminez une fouille avec Nadir ou un archéologue [Y]."
	return ""

func landmarks(id: String) -> Array[Dictionary]:
	var marks: Array[Dictionary]=[]
	var d:=w.distress.dossier()
	if not d.is_empty() and d.id==id and d.state=="active":
		marks.append({"title":d.title,"target":d.target,"icon":"call"})
	var contract: Dictionary=records.get("mine_"+id,{})
	if contract.get("state")=="active":
		marks.append({"title":"Veine noire · Mine goa’uld","target":contract.point,"icon":"hostile"})
	if w.freight.visible(id):
		marks.append({"title":w.freight.report(id),"target":w.freight.target(id),"icon":"hostile"})
	elif records.get("cargo_"+id,{}).get("state","")=="active":
		marks.append({"title":"Surveiller la route","target":w.freight.rendezvous(id),"icon":"hostile"})
	return marks
