extends Control
## A single real-time camera move in the gate room, followed by personnel files.
## The combat clock and simulation are held while the player reads the roster.
const Crew:=preload("res://scripts/campaign/orion.gd")
const DURATION:=11.5
var hud: Hud
var w: World
var pending:=false
var t:=0.
var faces: Array[Texture2D]=[]
var _last:=-1
var _from: Transform3D
var _skip: Button

func setup(h: Hud) -> void:
	hud=h
	w=h.world
	h.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	hide()
	theme=UiTheme.theme()
	_skip=Button.new()
	add_child(_skip)
	_skip.focus_mode=FOCUS_NONE
	_skip.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	_skip.offset_left=-196
	_skip.offset_right=-26
	_skip.offset_top=-59
	_skip.offset_bottom=-16
	_skip.text="Passer    [Espace]"
	_skip.pressed.connect(finish)
	for id: String in Crew.TEAM+["sg_general"]:
		faces.append(load("res://assets/portraits/"+id+".png"))
	set_process(false)

func enqueue() -> void:
	pending=true
	set_process(true)

func _start() -> void:
	pending=false
	if not Settings.cinematic or w.active_zone.id!="earth":
		_announce()
		return
	w.paused=true
	w.cam.override_active=true
	_from=w.cam.camera.global_transform
	for u: Unit in w.zones.earth.units: u.show_team_tag(false)
	hud.root.hide()
	hud.controller.ui_block=true
	t=0.
	_last=-1
	show()
	Audio.play_ui("gate_shift",.43)

func _announce() -> void:
	set_process(false)
	EventBus.subtitle.emit("Valmont  ·  SG-1 est à vos ordres. Envoyez une sonde sur Abydos.",7.)
	EventBus.alert.emit("Programme réactivé   ·   SG-1 [F9]   ·   Missions [O]","discovery","earth",w.zones.earth.gate_pos)

func finish() -> void:
	if not visible: return
	hide()
	w.cam.override_active=false
	w.cam.camera.global_transform=_from
	w._refresh_team_tags()
	hud.root.show()
	w.paused=false
	hud.controller.ui_block=false
	w.cam.input_enabled=true
	_announce()

func _input(e: InputEvent) -> void:
	if not visible or not e is InputEventKey: return
	if e.pressed and not e.echo and e.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]: finish()
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if pending:
		if w.paused or w.user_paused or w.cam.override_active or w.cam.in_cinematic() or hud.modal_open(): return
		if w.zones.earth.gate.state==Stargate.ST_CLOSING: return
		_start()
	if not visible: return
	t+=minf(dt,.1)
	if t>=DURATION:
		finish()
		return
	var center: Vector3=w.zones.earth.global_position+w.zones.earth.gate_pos
	var fraction:=t/DURATION
	var pos:=center+Vector3(7.-fraction*12.,7.-fraction*3.,20.-fraction*3.)
	var camera:=w.cam.camera
	camera.global_transform=Transform3D(Basis.IDENTITY,pos).looking_at(center+Vector3.UP*3.7,Vector3.UP)
	var blend:=smoothstep(0.,1.45,t)*(1.-smoothstep(DURATION-1.1,DURATION,t))
	camera.global_transform=_from.interpolate_with(camera.global_transform,blend)
	var n:=clampi(floori((t-3.)/.52),-1,3)
	if n>_last:
		Audio.play_ui("chevron",.21)
		_last=n
	queue_redraw()

func _text(p: Vector2, text: String, n: int, c: Color, f: Font=null) -> void:
	draw_string(f if f else UiTheme.font_semi(),p,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func _draw() -> void:
	var s:=minf(size.x/1600.,size.y/900.)
	var dim:=smoothstep(0.,.5,t)*(1.-smoothstep(DURATION-1.,DURATION,t))
	var roll:=smoothstep(2.65,3.4,t)
	var cx:=size.x*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color(.014,.048,.083,(.05+roll*.5)*dim))
	var band:=76.*s*dim
	for y in [0.,size.y-band]: draw_rect(Rect2(0.,y,size.x,band),Color("#020a11"))
	draw_set_transform(Vector2(cx-800.*s,size.y*.5-450.*s),0.,Vector2.ONE*s)
	_text(Vector2(48,48),"CHEYENNE MOUNTAIN     /     NIVEAU 28",22,Color(UiTheme.DIM,dim))
	_text(Vector2(1285,48),"PROGRAMME PORTE DES ÉTOILES",18,Color(UiTheme.GOLD,dim))
	var first:=dim*(1.-roll)
	if first>0.:
		draw_rect(Rect2(292,626,1016,146),Color(.02,.055,.095,.94*first))
		draw_rect(Rect2(292,626,5,146),Color(UiTheme.GOLD,first))
		draw_texture_rect(faces[4],Rect2(312,640,118,118),false,Color(Color.WHITE,first))
		_text(Vector2(458,680),"GÉNÉRALE VALMONT   /   COMMANDEMENT",21,Color(UiTheme.GOLD,first))
		_text(Vector2(458,732),"« Nous réactivons le programme. Formez la première équipe. »",30,Color(UiTheme.TEXT,first))
	if roll<=0.: return
	var a:=roll*dim
	_text(Vector2(156,195),"SG-1",90,Color(UiTheme.TEXT,a),UiTheme.font_stencil())
	draw_rect(Rect2(159,219,77,4),Color(UiTheme.GOLD,a))
	_text(Vector2(255,229),"PREMIÈRE ÉQUIPE D’EXPLORATION",25,Color(UiTheme.GOLD,a))
	for i in 4:
		var k:=smoothstep(3.+i*.52,3.55+i*.52,t)
		if k<=0.: continue
		var p:=Vector2(158+i*326,329.+(1.-k)*38.)
		var alpha:=k*dim
		var col:=Color(Crew.COLORS[i],alpha)
		var id: String=Crew.TEAM[i]
		draw_rect(Rect2(p,Vector2(305,375)),Color(.032,.081,.122,.94*alpha))
		draw_rect(Rect2(p,Vector2(305,4)),col)
		draw_texture_rect(faces[i],Rect2(p+Vector2(51,21),Vector2.ONE*203),false,Color(Color.WHITE,alpha))
		_text(p+Vector2(20,259),DataDB.units[id].name,24,Color(UiTheme.TEXT,alpha))
		_text(p+Vector2(20,290),DataDB.units[id].role.to_upper(),18,col)
		draw_line(p+Vector2(20,307),p+Vector2(285,307),Color(UiTheme.LINE,alpha),1.)
		_text(p+Vector2(20,349),"[ "+Crew.ABILITIES[i][2]+" ]    "+Crew.ABILITIES[i][0],22,Color(UiTheme.TEXT,alpha))
	var tip:=smoothstep(5.,5.6,t)*dim
	draw_rect(Rect2(158,731,1283,60),Color(.02,.055,.095,.92*tip))
	_text(Vector2(182,770),"Préservez vos spécialistes. Après chaque perte, leur retour au SGC prend plus de temps, de 75 à 165 s. Les autres équipes peuvent assurer la relève.",21,Color(UiTheme.YELLOW,tip))
	_text(Vector2(48,870),"[F9]   SÉLECTIONNER SG-1             [O]   MISSIONS             [TAB]   ATLAS",19,Color(UiTheme.DIM,a))
	draw_set_transform(Vector2.ZERO)
