extends Control
## One operations desk for the campaign. Keep reading the live simulation,
## but never dispatch a unit, unpause the game or start a timer on opening.
const STATES:={"offered":"Disponible","active":"En cours","won":"Accomplie","lost":"Terminée"}
const TYPES:={"defense":"APPEL ALLIÉ","cargo":"INTERCEPTION","mine":"SITE STRATÉGIQUE","survey":"ARCHÉOLOGIE"}
var h: Hud
var w: World
var entry: Button
var rows: VBoxContainer
var globe: ColorRect
var place: Label
var title: Label
var kind: Label
var quote: Label
var detail: Label
var result: Label
var primary: Button
var locate: Button
var phase: Button
var key:=""
var _list_state:=""
var _delay:=0.

func _label(p: Control, s: String, n: int, color: Color, wrap:=false) -> Label:
	var t:=UiTheme.label(s,n,color,UiTheme.font_semi() if n>=21 else UiTheme.font_regular())
	if wrap: t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	p.add_child(t)
	return t

func _button(p: Control, text: String, fn: Callable, accent:=UiTheme.BLUE) -> Button:
	var b:=Button.new()
	p.add_child(b)
	b.focus_mode=FOCUS_NONE
	b.text=text
	b.custom_minimum_size.y=42.
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",UiTheme.box(UiTheme.NAVY_LIGHT,accent.darkened(.4),1,3,5))
	b.add_theme_stylebox_override("hover",UiTheme.box(Color("#254456"),accent,1,3,5))
	b.add_theme_color_override("font_color",accent)
	b.pressed.connect(fn)
	return b

func setup(hud: Hud) -> void:
	h=hud
	w=h.world
	entry=_button(h.root,"MISSIONS    [O]",open,UiTheme.GOLD)
	entry.set_anchors_preset(PRESET_BOTTOM_LEFT)
	entry.offset_left=300.
	entry.offset_right=605.
	entry.offset_top=-256.
	entry.offset_bottom=-214.
	entry.tooltip_text="Ouvrir les missions facultatives de la générale Valmont."
	entry.hide()
	h.root.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	var dim:=ColorRect.new()
	dim.color=Color("#020c16be")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UiTheme.box(Color("#091827fc"),UiTheme.LINE,1,4,24))
	center.add_child(panel)
	var layout:=HBoxContainer.new()
	layout.add_theme_constant_override("separation",24)
	panel.add_child(layout)
	var left:=VBoxContainer.new()
	left.custom_minimum_size=Vector2(348,526)
	left.add_theme_constant_override("separation",12)
	layout.add_child(left)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",14)
	left.add_child(header)
	var portrait:=TextureRect.new()
	portrait.texture=preload("res://assets/portraits/sg_general.png")
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.custom_minimum_size=Vector2.ONE*78
	header.add_child(portrait)
	var office:=VBoxContainer.new()
	header.add_child(office)
	_label(office,"SGC    /    BUREAU DES MISSIONS",16,UiTheme.BLUE)
	_label(office,"Générale Valmont",29,UiTheme.YELLOW)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	left.add_child(scroll)
	rows=VBoxContainer.new()
	rows.size_flags_horizontal=SIZE_EXPAND_FILL
	scroll.add_child(rows)
	_button(left,"Fermer    [Échap]",close)
	layout.add_child(VSeparator.new())
	var right:=VBoxContainer.new()
	right.custom_minimum_size.x=584
	right.add_theme_constant_override("separation",12)
	layout.add_child(right)
	var hero:=HBoxContainer.new()
	right.add_child(hero)
	var info:=VBoxContainer.new()
	info.size_flags_horizontal=SIZE_EXPAND_FILL
	info.alignment=BoxContainer.ALIGNMENT_CENTER
	hero.add_child(info)
	kind=_label(info,"",17,UiTheme.GOLD)
	title=_label(info,"",34,UiTheme.TEXT,true)
	place=_label(info,"",22,UiTheme.BLUE)
	globe=ColorRect.new()
	globe.custom_minimum_size=Vector2.ONE*148
	globe.size_flags_vertical=SIZE_SHRINK_CENTER
	hero.add_child(globe)
	right.add_child(HSeparator.new())
	quote=_label(right,"",22,UiTheme.TEXT,true)
	detail=_label(right,"",20,UiTheme.DIM,true)
	detail.size_flags_vertical=SIZE_EXPAND_FILL
	result=_label(right,"",18,UiTheme.YELLOW,true)
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	right.add_child(actions)
	primary=_button(actions,"Accepter",_act,UiTheme.GOLD)
	locate=_button(actions,"Localiser",_locate)
	phase=_button(actions,"Passage discret",_send)
	for b: Button in [primary,locate,phase]:
		b.size_flags_horizontal=SIZE_EXPAND_FILL
		b.custom_minimum_size.y=49
	hide()

func open(planet:="") -> void:
	if GalaxyCampaign.prologue_stage()!="done" or GameState.over: return
	h.orion_bar.drawer.hide()
	h.controller.cancel_mode()
	h.controller.ui_block=true
	w.cam.input_enabled=false
	var cards:=w.operations.cards()
	if not cards.is_empty() and cards.front().kind=="defense": key=cards.front().key
	if planet!="":
		for c in cards:
			if c.id==planet:
				key=c.key
				break
	_list_state=""
	show()
	entry.hide()
	_refresh()
	Audio.play_ui("click",.45)

func close() -> void:
	hide()
	h.controller.ui_block=h.modal_open()
	w.cam.input_enabled=not h.modal_open()

func _choose(k: String) -> void:
	key=k
	_refresh()
	Audio.play_ui("click",.35)

func _refresh() -> void:
	var cards:=w.operations.cards()
	var selection: Dictionary={}
	var stamp:=""
	for c in cards:
		if c.key==key: selection=c
		stamp+=c.key+c.state
	if selection.is_empty() and not cards.is_empty():
		selection=cards.front()
		key=selection.key
	stamp+=key
	if stamp!=_list_state:
		_list_state=stamp
		for b in rows.get_children():
			rows.remove_child(b)
			b.queue_free()
		for c in cards:
			var text: String="  "+c.title+"\n  "+UiTheme.world_name(c.id)+"   ·   "+STATES[c.state]
			var btn:=_button(rows,text,_choose.bind(c.key),UiTheme.YELLOW if key==c.key else UiTheme.DIM)
			btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size.y=69
			btn.add_theme_font_size_override("font_size",18)
			if key==c.key: btn.add_theme_stylebox_override("normal",UiTheme.box(Color("#263644"),UiTheme.GOLD,1,3,6))
	var s:=selection
	globe.material=h.galaxy._body_nodes[s.get("id","earth")].material
	primary.visible=not s.is_empty() and s.state!="active"
	locate.visible=not s.is_empty()
	phase.visible=not s.is_empty() and s.kind in ["mine","cargo"] and s.state in ["offered","active"] and w.active_zone.id=="earth"
	if s.is_empty():
		kind.text="SGC    /    EN VEILLE"
		title.text="Aucun appel en attente"
		place.text="Terre"
		quote.text="« L’équipe est à votre disposition. À vous de décider où elle sera utile. »"
		detail.text="Reconnaissez un monde occupé avec un MALP pour repérer les convois. Les peuples alliés peuvent vous appeler au secours."
		result.text="Ouvrez l’Atlas avec Tab."
		return
	kind.text=TYPES[s.kind]+"    /    "+STATES[s.state].to_upper()
	title.text=s.title
	place.text=UiTheme.world_name(s.id)
	quote.text=s.text
	detail.text=s.note
	if s.kind=="defense":
		result.text="L’assaut attend votre accord." if s.state=="offered" else ("Renforts bienvenus · temps de jeu en cours" if s.state=="active" else "Rapport d’intervention")
	else:
		result.text="Prime unique   +%d naquadah"%s.reward if s.state!="lost" else "Mission levée"
		if s.kind=="cargo" and s.state=="active": result.text+="   •   "+w.freight.report(s.id)
	primary.text="Accepter" if s.state=="offered" else "Classer"
	locate.text="Localiser" if GameState.stage(s.id)>=GameState.STAGE_SCOUTED else "Ouvrir l’Atlas"
	if phase.visible:
		var why:=w.phase.blocked(h.controller.own_units(),s.id)
		phase.disabled=why!=""
		phase.tooltip_text=why if why!="" else "Envoyer les unités sélectionnées par la Porte. Camouflage de 22 s à l’arrivée."

func _act() -> void:
	var c:=w.operations.get_card(key)
	if c.is_empty(): return
	if c.state=="offered":
		var reason:=w.operations.accept(key)
		if reason!="":
			result.text=reason
			return
		Audio.play_ui("echo_reply",.55)
	else:
		w.operations.archive(key)
	_refresh()

func _locate() -> void:
	var c:=w.operations.get_card(key)
	if c.is_empty(): return
	close()
	if GameState.stage(c.id)<GameState.STAGE_SCOUTED:
		h.galaxy.open()
		h.galaxy.selected=c.id
		h.galaxy._refresh()
		return
	w.cam.follow=null
	w.jump_to(c.id,c.target)
	EventBus.ping.emit(c.id,c.target,UiTheme.GOLD)

func _send() -> void:
	var c:=w.operations.get_card(key)
	if c.is_empty(): return
	var why:=w.phase.dispatch(h.controller.own_units(),c.id)
	if why!="":
		result.text=why
		return
	Audio.play_ui("order",.45)
	close()

func _process(dt: float) -> void:
	entry.visible=h.orion_bar.visible and not h.orion_bar.drawer.visible and not h.modal_open()
	_delay-=dt
	if _delay>0.: return
	_delay=.3
	if visible: _refresh()
	if not entry.visible: return
	var d:=w.distress.dossier()
	if d.is_empty(): entry.text="MISSIONS    [O]"
	elif d.state=="active": entry.text="Défense  ·  %s  ·  %d s   [O]"%[UiTheme.world_name(d.id),ceili(d.left)]
	elif d.state=="offered": entry.text="Appel  ·  %s    [O]"%UiTheme.world_name(d.id)
	else: entry.text="Rapport  ·  %s    [O]"%UiTheme.world_name(d.id)
