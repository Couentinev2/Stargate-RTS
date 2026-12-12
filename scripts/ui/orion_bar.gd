extends PanelContainer
## The team and HQ sit between the minimap and the normal selection card.
## Changing selection never recalls an officer from a different planet.
const Crew:=preload("res://scripts/campaign/orion.gd")
var h: Hud
var team: Crew
var officers: Array[Button]=[]
var gauge: Array[ColorRect]=[]
var faces: Array[TextureRect]=[]
var labels: Array[Label]=[]
var borders: Array[StyleBoxFlat]=[]
var general: Button
var status: Label
var title: Button
var drawer: PanelContainer
var location: Label
var actions: Dictionary={}
var _timer:=0.

func _button(parent: Control, text: String, fn: Callable) -> Button:
	var b:=Button.new()
	parent.add_child(b)
	b.focus_mode=Control.FOCUS_NONE
	b.text=text
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(fn)
	b.add_theme_stylebox_override("normal",UiTheme.box(UiTheme.NAVY_LIGHT,UiTheme.LINE,1,2,2))
	b.add_theme_stylebox_override("hover",UiTheme.box(Color("#254053"),UiTheme.BLUE,1,2,2))
	b.add_theme_stylebox_override("pressed",UiTheme.box(Color("#24475a"),UiTheme.GOLD,1,2,2))
	return b

func _portrait(parent: Control, id: String, p: Vector2, side: float) -> TextureRect:
	var t:=TextureRect.new()
	parent.add_child(t)
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.position=p
	t.size=Vector2.ONE*side
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.texture=load("res://assets/portraits/"+id+".png")
	return t

func _label(parent: Control, txt: String, at: Vector2, sz: int, color: Color) -> Label:
	var l:=UiTheme.label(txt,sz,color,UiTheme.font_semi())
	parent.add_child(l)
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.position=at
	return l

func setup(hud: Hud) -> void:
	h=hud
	team=h.world.orion
	h.root.add_child(self)
	name="Orion"
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_left=300.
	offset_right=605.
	offset_top=-208.
	offset_bottom=-10.
	add_theme_stylebox_override("panel",UiTheme.box(UiTheme.NAVY,UiTheme.LINE,1,3,6))
	var column:=VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation",4)
	title=_button(column,"ÉQUIPE SG-1    [F9]",focus_team)
	title.custom_minimum_size.y=31.
	title.add_theme_color_override("font_color",UiTheme.YELLOW)
	title.tooltip_text="Sélectionner SG-1 sur ce monde ou retrouver l’équipe déployée ailleurs.\nConvalescence de 75 s, puis 30 s de plus par blessure, jusqu’à 165 s.\nUne infirmerie réduit ce délai de 30 s."
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",5)
	column.add_child(row)
	for i in 4:
		var b:=_button(row,"",focus_member.bind(i))
		b.custom_minimum_size=Vector2(69,96)
		var edge:=UiTheme.box(Color("#192937"),UiTheme.LINE,2,2,0)
		b.add_theme_stylebox_override("normal",edge)
		borders.append(edge)
		faces.append(_portrait(b,Crew.TEAM[i],Vector2(3,3),63.))
		var label:=_label(b,Crew.NAMES[i],Vector2(0,67),16,Crew.COLORS[i])
		label.size.x=69.
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		labels.append(label)
		var strip:=ColorRect.new()
		b.add_child(strip)
		strip.position=Vector2(3,65)
		strip.size=Vector2(63,4)
		strip.mouse_filter=MOUSE_FILTER_IGNORE
		strip.color=UiTheme.GREEN
		gauge.append(strip)
		officers.append(b)
	general=_button(column,"",toggle)
	general.custom_minimum_size.y=49.
	_portrait(general,"sg_general",Vector2(3,3),43.)
	_label(general,"Générale Valmont",Vector2(54,1),18,UiTheme.TEXT)
	status=_label(general,"Appui disponible",Vector2(54,23),16,UiTheme.GOLD)
	_label(general,"›",Vector2(268,3),28,UiTheme.GOLD)
	general.tooltip_text="Demander l’appui du commandement sur le monde à l’écran."
	_drawer()
	hide()

func _drawer() -> void:
	drawer=PanelContainer.new()
	h.root.add_child(drawer)
	drawer.add_theme_stylebox_override("panel",UiTheme.panel_box(UiTheme.GOLD))
	drawer.set_anchors_preset(PRESET_BOTTOM_LEFT)
	drawer.offset_left=300.
	drawer.offset_right=664.
	drawer.offset_top=-569. if h.world.living() else -518.
	drawer.offset_bottom=-215.
	var col:=VBoxContainer.new()
	drawer.add_child(col)
	var header:=HBoxContainer.new()
	col.add_child(header)
	location=UiTheme.label("",20,UiTheme.GOLD,UiTheme.font_bold())
	location.size_flags_horizontal=SIZE_EXPAND_FILL
	header.add_child(location)
	_button(header,"  ×  ",drawer.hide)
	if h.world.living():
		var desk:=_button(col,"Voir les missions    [O]",func() -> void: h.missions.open())
		desk.name="Missions"
		desk.custom_minimum_size.y=43
		desk.add_theme_color_override("font_color",UiTheme.GOLD)
	col.add_child(UiTheme.label("Un ordre toutes les 100 s · Effet local de 40 s",17,UiTheme.DIM))
	for id: String in Crew.ORDERS:
		var b:=_button(col,"",_order.bind(id))
		b.custom_minimum_size.y=68
		b.add_theme_font_size_override("font_size",17)
		var d: Array=Crew.ORDERS[id]
		b.text=d[0]+"\n"+d[1]
		actions[id]=b
	drawer.hide()

func toggle() -> void:
	if not visible: return
	drawer.visible=not drawer.visible
	_refresh()
	Audio.play_ui("click",.4)

func _order(id: String) -> void:
	var why:=team.order(id)
	if why.is_empty():
		drawer.hide()
	else:
		EventBus.alert.emit(why,"error","",Vector3.ZERO)
	_refresh()

func _focus(list: Array[Unit]) -> void:
	if list.is_empty(): return
	drawer.hide()
	h.controller.cancel_mode()
	var u:=list.front() as Unit
	var same:=h.world.active_zone==u.zone
	h.world.cam.follow=null
	h.world.jump_to(u.zone.id,u.position)
	h.controller.select(list,same and Input.is_key_pressed(KEY_SHIFT))
	h._refresh()
	_refresh()
	Audio.play_ui("click",.4)

func focus_member(i: int) -> void:
	var u:=team.get_member(Crew.TEAM[i])
	if team.deployed(u): _focus([u])

func focus_team() -> void:
	if not is_visible_in_tree(): return
	var local:=team.available(h.world.active_zone)
	if local.is_empty():
		var all:=team.available()
		if all.is_empty():
			EventBus.alert.emit("Aucun membre de SG-1 au sol pour le moment.","info","",Vector3.ZERO)
			return
		local=team.available(all[0].zone)
	_focus(local)

func _process(dt: float) -> void:
	_timer-=dt
	var show_bar:=h.world.with_ui and GameState.flags.has(Crew.DISPATCHED) and not h.modal_open() and not h.world.paused and not GameState.over and not h.world.cam.in_cinematic()
	if visible!=show_bar: _timer=0.
	visible=show_bar
	if not visible:
		drawer.hide()
		return
	if _timer<=0.:
		_timer=.13
		_refresh()

func _refresh() -> void:
	var z:=h.world.active_zone
	if z==null: return
	var active:=team.remaining("orion_until")
	var cd:=team.remaining("orion_next")
	if active>0:
		status.text="%s · %s · %d s"%[Crew.ORDERS[GameState.flags.orion_order][0],UiTheme.world_name(GameState.flags.orion_zone),active]
	elif cd>0:
		status.text="Nouvel ordre dans %d s"%cd
	else:
		status.text="Appui disponible"
	location.text="COMMANDEMENT  /  "+UiTheme.world_name(z.id)
	if drawer.visible:
		for id: String in actions:
			var b: Button=actions[id]
			var why:=team.order_blocked(id)
			b.disabled=why!=""
			b.tooltip_text=why if why!="" else Crew.ORDERS[id][1]
	for i in 4:
		var id:String=Crew.TEAM[i]
		var u:=team.get_member(id)
		var ground:=team.deployed(u)
		var here:=ground and u.zone==z
		var health:=u.hp/u.max_hp if u else 0.
		var state: String=UiTheme.world_name(u.zone.id) if ground else ("En transit" if u else "Retour au SGC dans %d s"%team.recovery(id))
		var spec:Array=Crew.ABILITIES[i]
		var heading: String=DataDB.units[id].name+" · "+DataDB.units[id].role
		var risk: String="Prochaine évacuation · %d s de convalescence"%team.next_recovery(id)
		var help: String=heading+"\n"+state+"\n"+risk+"\n"+spec[0]+"  ["+spec[2]+"]  ·  "+spec[3]
		if ground:
			help+="\nCliquez pour localiser. Maj ajoute à la sélection."
		officers[i].tooltip_text=help
		borders[i].border_color=Crew.COLORS[i] if here and u.selected else UiTheme.LINE
		faces[i].modulate=Color.WHITE if here else (Color(.75,.83,.94) if ground else Color(.46,.5,.58))
		labels[i].text=Crew.NAMES[i] if ground else ("Transit" if u else "%d s"%team.recovery(id))
		gauge[i].size.x=63.*health
		gauge[i].color=UiTheme.GREEN if health>.5 else (UiTheme.YELLOW if health>.25 else UiTheme.RED)
