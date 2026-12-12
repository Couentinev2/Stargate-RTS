extends Control
## Ambient people stay out of the RTS unit roster. A conversation never issues
## an order, pauses the match or discloses units in the fog of war.
const Life := preload("res://scripts/world/planet_life.gd")
const LOCALS := {
	"abydos":["Tisserande de Nagada","fear","Cachez les enfants ! … Attendez. Vous ne portez pas le signe de Râ. La piste de droite mène à Nagada. À gauche, vous trouverez les anciennes écritures.","Nagada","nagada","Les ruines","cartouche"],
	"chulak":["Éclaireur jaffa","resistance","Baissez la voix. Les gardes d’Apophis tiennent l’avenue. Prenez le pont de l’ouest pour rejoindre les nôtres.","Le village","village","Le pont ouest","bridge"],
	"cimmeria":["Pêcheuse du fjord","reverence","Par le Marteau ! Des messagers de Thor ? Traversez le pont à l’ouest. Les anciens vous attendent au village.","Le village","village","Le Marteau","hammer"],
	"edora":["Meunier d’Édora","reverence","Les dieux du ciel ont franchi le grand cercle ! … Vous êtes des voyageurs ? Venez au moulin, à l’ouest. Une pierre de feu est tombée à l’est.","Le moulin","village","La météorite","beacon"],
	"langara":["Cheminot de Kelowna","caution","Vos ingénieurs sont là ? Plus un tram ne circule depuis la panne de la centrale. Suivez la rive est. La gare est de l’autre côté du lac.","La centrale","beacon","La gare","village"],
	"tollana":["Déléguée tollane","friendly","Bienvenue. Vous pouvez visiter le Conseil et échanger nos connaissances. Nous n’autorisons aucune base étrangère.","Le Conseil","city","Le viaduc","bridge"]
}
const GREETINGS := {"fear":"Aux abris !","reverence":"Les dieux ?","caution":"Qui êtes-vous ?","resistance":"Par ici…","friendly":"Bienvenue !"}
var h: Hud
var badge: Button
var card: PanelContainer
var speaker: Label
var line: Label
var first: Button
var second: Button
var pin: Button
var _area := ""
var _welcome := .0
var _marker := {}
var _last := ""
var _speaking := false

func setup(hud: Hud) -> void:
	h=hud
	name="Contact"
	h.root.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	badge=_button(self,"Parler",talk)
	badge.add_theme_stylebox_override("normal",UiTheme.box(Color("#0b202df1"),UiTheme.GOLD,1,12,6))
	badge.add_theme_color_override("font_color",UiTheme.YELLOW)
	badge.hide()
	pin=_button(self,"",_clear_pin)
	pin.tooltip_text="Effacer ce repère"
	pin.hide()
	card=PanelContainer.new()
	add_child(card)
	card.add_theme_stylebox_override("panel",UiTheme.panel_box(UiTheme.GOLD))
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.offset_left=-345
	card.offset_right=345
	card.offset_top=-478
	card.offset_bottom=-308
	card.hide()
	var box:=VBoxContainer.new()
	card.add_child(box)
	var title:=HBoxContainer.new()
	box.add_child(title)
	speaker=UiTheme.label("",22,UiTheme.YELLOW,UiTheme.font_bold())
	speaker.size_flags_horizontal=SIZE_EXPAND_FILL
	title.add_child(speaker)
	_button(title,"Fermer",close)
	line=UiTheme.label("",21,UiTheme.TEXT,UiTheme.font_semi())
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_vertical=SIZE_EXPAND_FILL
	box.add_child(line)
	var choices:=HBoxContainer.new()
	choices.add_theme_constant_override("separation",8)
	box.add_child(choices)
	choices.add_child(UiTheme.label("  REPÉRER   ",18,UiTheme.DIM))
	first=_button(choices,"",_mark.bind(3))
	second=_button(choices,"",_mark.bind(5))
	for button: Button in [first,second]:
		button.size_flags_horizontal=SIZE_EXPAND_FILL
		button.tooltip_text="Centrer la vue et marquer la destination. Les unités attendent vos ordres."

func _button(parent: Control, label: String, callback: Callable) -> Button:
	var b:=Button.new()
	b.text=label
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(callback)
	b.add_theme_stylebox_override("normal",UiTheme.box(UiTheme.NAVY_LIGHT,UiTheme.LINE,1,4,5))
	parent.add_child(b)
	return b

func _life() -> Life:
	return h.world.active_zone.decor.get_node_or_null("PlanetLife") as Life

func _occupied() -> bool:
	return GameState.owner_of(_area) in ["goauld","contested"]

func _reaction() -> String:
	if _occupied(): return "resistance" if _area=="chulak" else "caution"
	if GameState.accord_active(_area) or GameState.flags.has("met_"+_area): return "friendly"
	return LOCALS[_area][1]

func _crew() -> bool:
	for u: Unit in h.world.active_zone.units:
		if u.faction=="tauri" and u.alive and not u.probe and not u.flying and not u.in_transit:
			return true
	return false

func _eligible() -> bool:
	return h.world.active_zone.id==_area and LOCALS.has(_area) and is_visible_in_tree() and not h.modal_open() and not h.world.paused and not h.world.cam.in_cinematic() and not GameState.over and h.controller.mode=="normal" and not h.controller.dragging

func _process(delta: float) -> void:
	var z:=h.world.active_zone
	if z==null: return
	if _area!=z.id:
		close()
		_area=z.id
		_welcome=0.
		badge.hide()
		pin.hide()
		if _marker.has(_area):
			pin.text="▼   "+str(_marker[_area].title)+"     ×"
			pin.reset_size()
	visible=LOCALS.has(z.id) and h.world.with_ui
	if not _eligible():
		card.hide()
		badge.hide()
		pin.hide()
		return
	card.visible=_speaking
	var pop:=_life()
	if not pop: return
	var pos:=pop.greeter_position()
	var cam:=h.world.cam
	var seen:=pos.is_finite() and z.is_visible_at(pos) and cam.is_on_screen(pos)
	var marker:=waypoint(z.id)
	pin.visible=not marker.is_empty() and cam.is_on_screen(marker.target)
	if pin.visible:
		pin.position=cam.to_screen(marker.target)-Vector2(pin.size.x*.5,pin.size.y+6.)
	badge.visible=seen and not _speaking
	if not seen: return
	if not h.world.user_paused:
		_welcome=maxf(0.,_welcome-delta)
		# Wait for the commander to look at the scene. A MALP may interview
		# a witness over the radio but does not consume the human greeting.
		if not GameState.flags.has("met_"+z.id) and _crew():
			_last=_reaction()
			GameState.flags["met_"+z.id]=true
			pop.greet(_last)
			_welcome=7.
	var title: String=GREETINGS[_last]+"    ·    Parler" if _welcome>0. else "Parler"
	if badge.text!=title:
		badge.text=title
		badge.reset_size()
	badge.position=cam.to_screen(pos+Vector3.UP*2.85)-Vector2(badge.size.x*.5,badge.size.y+5.)
	badge.tooltip_text=LOCALS[_area][0]+"  ·  Clic gauche pour demander le chemin"

func try_click(screen: Vector2) -> bool:
	if not _eligible(): return false
	var life:=_life()
	if life==null: return false
	var cam:=h.world.cam
	for p: Vector3 in life.civilian_positions():
		var lower:=cam.to_screen(p)
		var upper:=cam.to_screen(p+Vector3.UP*2.5)
		var reach:=clampf(upper.distance_to(lower)*.31,12.,30.)
		if Geometry2D.get_closest_point_to_segment(screen,lower,upper).distance_to(screen)<reach:
			talk()
			return true
	return false

# Campaigns started before the rivers have a different set of landmarks.
func _directions(z: PlanetZone) -> Array:
	var d: Array=LOCALS[z.id].duplicate()
	if not z.poi.has("bridge"):
		if z.id=="chulak":
			d[2]="Baissez la voix. Les gardes d’Apophis tiennent l’avenue. Restez à l’ouest pour rejoindre les nôtres."
			d[5]="Le sentier ouest"
			d[6]="village_trail"
		elif z.id=="tollana":
			d[5]="Le lac"
			d[6]="lake"
		elif z.id=="cimmeria":
			d[2]="Par le Marteau ! Des messagers de Thor ? Les anciens vous attendent au village, à l’ouest."
	return d

func talk() -> void:
	if not _eligible(): return
	var d:=_directions(h.world.active_zone)
	var crew:=_crew()
	var pact:=GameState.accord_active(_area)
	var done:=GameState.flags.has("spoke_"+_area)
	var text:String=d[2]
	if _occupied() and _area!="chulak":
		text="Les Goa’uld surveillent la Porte. Je vais vous indiquer les passages. Ne restez pas ici."
	elif _area=="chulak" and not _occupied():
		text="La voie est libre. Ceux qui ont résisté à Apophis vous accueilleront au village."
	elif _area=="langara" and GameState.flags.has("langara_power"):
		text="Le tram circule de nouveau ! Retrouvez la délégation à la gare, sur la rive ouest."
	elif pact:
		text="Nos portes vous sont ouvertes. Que cherchez-vous aujourd’hui ? Je peux vous l’indiquer sur la carte."
	elif not crew:
		text="Cette machine vous transmet nos voix ? Je peux vous montrer le chemin. Pour discuter, envoyez quelqu’un par le grand cercle."
	elif done:
		text="Je reconnais votre insigne. Vous voulez que je vous montre le chemin ?"
	speaker.text=("%s    /    %s" % [d[0],UiTheme.world_name(_area)])+("   ·   Radio MALP" if not crew else "")
	line.text="« "+text+" »"
	first.text=d[3]
	second.text=d[5]
	_speaking=true
	badge.hide()
	card.show()
	if _welcome<=0.:
		_life().greet(_reaction() if crew else "caution")
	if crew: GameState.flags["spoke_"+_area]=true
	Audio.play_ui("click",.42)

func close() -> void:
	_speaking=false
	card.hide()

func _mark(i: int) -> void:
	if not _eligible(): return
	var z:=h.world.active_zone
	var d:=_directions(z)
	var key: String=d[i+1]
	var p: Vector3=z.poi.get(key,z.gate_pos)
	if key=="nagada": p+=Vector3(-33.,0.,-13.)
	if key=="city": p+=Vector3(0.,0.,12.)
	if key=="lake": p+=Vector3(0.,0.,-35.)
	p=z.nearest_free_pos(p)
	_marker[z.id]={"title":d[i],"target":p,"icon":"guide"}
	pin.text="▼   "+str(d[i])+"     ×"
	pin.reset_size()
	h.world.cam.follow=null
	h.world.cam.focus_on(p)
	EventBus.ping.emit(_area,p,UiTheme.YELLOW)
	close()
	Audio.play_ui("order",.5)

func _clear_pin() -> void:
	_marker.erase(_area)
	pin.hide()

func waypoint(id: String) -> Dictionary:
	return _marker.get(id,{})
