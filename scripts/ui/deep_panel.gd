extends Control
## The Atlas owns the panel. A separate viewport keeps projections out of
## the playable map. When closed it submits no 3D frames.
const Models := preload("res://scripts/world/deep_models.gd")
const TEAL := Color("#76e0e8")
const AMBER := Color("#ffd18b")
var _w: World
var _atlas: Control
var route := 0
var picture: Control
var _canvas: SubViewport
var _camera: Camera3D
var _sky := ShaderMaterial.new()
var _model: Node3D
var _clock := 0.
var _title: Label
var _kicker: Label
var _detail: Label
var _legend: Label
var _status: Label
var _action: Button
var _other: Button
var _swap: Button
var _view: Button
var _stage: Label
var _track: ProgressBar
var _chevrons: HBoxContainer
var _angle := 0.
var _drag := false

func setup(atlas: Control, w: World) -> void:
	_atlas=atlas
	_w=w
	_atlas.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left=49
	offset_right=-42
	offset_top=138
	offset_bottom=-100
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UiTheme.box(Color("#081320"),Color("#36556b"),1,5,7))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	panel.add_child(row)
	picture = Control.new()
	row.add_child(picture)
	picture.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picture.clip_contents=true
	picture.mouse_default_cursor_shape=Control.CURSOR_DRAG
	picture.gui_input.connect(_rotate)
	var backdrop := ColorRect.new()
	_sky.shader=preload("res://shaders/deep_telemetry.gdshader")
	backdrop.material=_sky
	_fill(backdrop)
	_canvas=SubViewport.new()
	_canvas.own_world_3d=true
	_canvas.transparent_bg=true
	_canvas.msaa_3d=Viewport.MSAA_2X
	_canvas.render_target_update_mode=SubViewport.UPDATE_DISABLED
	picture.add_child(_canvas)
	var window:=TextureRect.new()
	window.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	window.texture=_canvas.get_texture()
	_fill(window)
	_camera=Camera3D.new()
	_canvas.add_child(_camera)
	_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect=Camera3D.KEEP_WIDTH
	_camera.current=true
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#badeff")
	env.ambient_light_energy=.68
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.71
	_camera.environment=env
	for side in 2:
		var sun:=DirectionalLight3D.new()
		sun.light_color=Color("#ffe0a7") if side==0 else Color("#64bbff")
		sun.light_energy=2.35 if side==0 else 1.26
		sun.rotation_degrees=Vector3(-39,51,0) if side==0 else Vector3(-18,-141,0)
		sun.shadow_enabled=side==0
		_canvas.add_child(sun)
	_legend=UiTheme.label("",19,TEAL,UiTheme.font_bold())
	_legend.position=Vector2(31,24)
	picture.add_child(_legend)
	_title=UiTheme.label("",58,Color.WHITE,UiTheme.font_bold())
	picture.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_title.position=Vector2(31,picture.size.y-114)
	for label in [_legend,_title]:
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_shadow_color",Color(0,0,0,.76))
		label.add_theme_constant_override("shadow_offset_y",2)
	picture.resized.connect(_resize)
	visibility_changed.connect(_mode)
	var margin:=MarginContainer.new()
	row.add_child(margin)
	margin.add_theme_constant_override("margin_right",16)
	margin.add_theme_constant_override("margin_top",17)
	margin.add_theme_constant_override("margin_bottom",12)
	var scroll:=ScrollContainer.new()
	margin.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x=429
	var col:=VBoxContainer.new()
	scroll.add_child(col)
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",12)
	_kicker=_line(col,17,TEAL)
	_stage=_line(col,34,UiTheme.TEXT)
	_chevrons=HBoxContainer.new()
	col.add_child(_chevrons)
	_chevrons.add_theme_constant_override("separation",7)
	for k in 9:
		var chev:=UiTheme.label(str(k+1),18,UiTheme.TEXT,UiTheme.font_bold())
		chev.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		chev.custom_minimum_size=Vector2(36,34)
		chev.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		_chevrons.add_child(chev)
	_detail=_line(col,21,UiTheme.TEXT)
	_track=ProgressBar.new()
	_track.custom_minimum_size.y=7
	_track.show_percentage=false
	_track.add_theme_stylebox_override("fill",UiTheme.box(TEAL,TEAL,0,2,0))
	col.add_child(_track)
	_status=_line(col,19,AMBER)
	_action=atlas._button(col,"",_accept.bind(true),true)
	_other=atlas._button(col,"",_accept.bind(false))
	_view=atlas._button(col,"Voir la Porte du SGC",_visit)
	var spacer:=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	col.add_child(HSeparator.new())
	_swap=atlas._button(col,"",_change)
	atlas._button(col,"Retour à la Voie lactée",_atlas._open_mission)

func _line(box: Control, font_size: int, color: Color) -> Label:
	var l:=UiTheme.label("",font_size,color,UiTheme.font_bold() if font_size>=30 else UiTheme.font_regular())
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l

func _fill(c: Control) -> void:
	picture.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _mode() -> void:
	_drag=false
	_canvas.render_target_update_mode=SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func _resize() -> void:
	if picture.size.y<1.:
		return
	var ratio:=picture.size.x/picture.size.y
	_canvas.size=Vector2i(picture.size*1.2).max(Vector2i(32,32))
	_title.position=Vector2(31,picture.size.y-112)
	_sky.set_shader_parameter("aspect",ratio)
	_camera.size=maxf(24.,15.*ratio)

func _rotate(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		_drag=e.pressed
	elif e is InputEventMouseMotion and _drag:
		_angle+=e.relative.x*.01

func present(index: int) -> void:
	if not _w.deep.available(index):
		return
	route=index
	_angle=0.
	_clock=0.
	if is_instance_valid(_model):
		_model.queue_free()
	_model=Models.model(route)
	_canvas.add_child(_model)
	_camera.position=Vector3(9,12,23) if route==0 else Vector3(9,10,23)
	_camera.look_at(Vector3.UP*(1.55 if route==0 else 0.))
	_title.text="ATLANTIS" if route==0 else "DESTINÉE"
	_legend.text="PÉGASE   /   RECONSTITUTION   ·   GLISSER POUR PIVOTER" if route==0 else "ESPACE PROFOND   /   RECONSTITUTION   ·   GLISSER POUR PIVOTER"
	_kicker.text="EXPÉDITION   /   HUITIÈME CHEVRON" if route==0 else "EXPÉDITION   /   NEUVIÈME CHEVRON"
	_sky.set_shader_parameter("ship",route==1)
	_swap.text="Revenir à Atlantis" if route else "Suivre le signal du Destinée"
	show()
	_resize()
	refresh()

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(_model):
		return
	_clock+=dt
	_sky.set_shader_parameter("phase",_clock)
	_model.rotation.y=_angle+sin(_clock*.22)*.34
	_model.position.y=.10*sin(_clock*1.1)
	if route==1:
		_model.rotation.z=.08+sin(_clock*.4)*.04

func _accept(primary: bool) -> void:
	var d:=_w.deep
	if d.jobs[d.ROUTES[route]].state=="choice":
		d.resolve(route,primary)
	elif primary:
		d.launch(route)
	refresh()

func _visit() -> void:
	_w.jump_to("earth",_w.zones.earth.gate_pos)
	_atlas.close()

func _change() -> void:
	present(1-route)

func refresh() -> void:
	if not visible:
		return
	var d:=_w.deep
	var job: Dictionary=d.jobs[d.ROUTES[route]]
	var city:=route==0
	var g: Stargate=_w.zones.earth.gate
	var state: String=job.state
	var waiting:=state in ["ready","resume"]
	_action.visible=waiting or state=="choice"
	_action.disabled=GameState.over
	_other.visible=state=="choice"
	_other.disabled=GameState.over
	_view.visible=waiting or state=="dial"
	_swap.visible=d.available(1)
	_track.visible=state in ["dial","survey"]
	var count:=8+route
	var lit:=0 if waiting else (g.chevrons_lit if state=="dial" else count)
	for idx in 9:
		var l:=_chevrons.get_child(idx) as Label
		l.visible=idx<count
		l.add_theme_stylebox_override("normal",UiTheme.box(Color("#245265") if idx<lit else Color("#142535"),TEAL if idx<lit else Color("#345065"),1,4))
		l.add_theme_color_override("font_color",TEAL if idx<lit else UiTheme.DIM)
	match state:
		"ready","resume":
			_stage.text="La cité immergée" if city else "Le signal impossible"
			_detail.text="Le dernier symbole trouvé par les Asgards mène à une cité sous l’océan de Pégase. Ouvrez la Porte du SGC pour envoyer l’équipe scientifique." if city else "Les coordonnées d’Atlantis changent à chaque relevé. La destination se déplace entre les galaxies. Envoyez une mission depuis le SGC."
			_status.text=d.blocked(route)
			_action.disabled=_status.text!=""
			if _status.text=="":
				_status.text="Porte disponible · Relevé de %d s" % d.WAIT[route]
			_action.text="Reprendre la liaison · déjà financée" if state=="resume" else "Envoyer la mission · %d naquadah" % d.COST[route]
		"dial","survey":
			_stage.text="Composition en cours" if state=="dial" else "Transmission reçue"
			_detail.text="Le SGC alimente la Porte. La liaison est réservée à cette expédition." if state=="dial" else ("La cité remonte vers la surface. Nous cherchons la source d’énergie dans la tour centrale." if city else "Des étoiles défilent derrière les hublots. Un rythme régulier se détache du bruit de fond cosmique.")
			_track.value=100.*lit/count if state=="dial" else 100.*(1.-job.left/d.WAIT[route])
			_status.text="Chevrons · %d / %d" % [lit,count] if state=="dial" else "Analyse · %d s restantes" % ceili(job.left)
		"choice":
			_stage.text="Le cœur d’Atlantis" if city else "Avant la première étoile"
			_detail.text="La réserve de la cité peut alimenter un seul programme. Les docks réparent les vaisseaux en orbite sûre. La baie médicale soigne les équipes au repos sur vos mondes équipés d’une base." if city else "Au fond du signal, un motif se répète. La mémoire de bord peut reconstruire la carte des Portes ou isoler une matrice qui synthétise du naquadah."
			_status.text="Ce choix est définitif."
			_action.text="Docks · +6 PV/s aux croiseurs" if city else "Relais · surveiller toutes les Portes"
			_other.text="Baie médicale · +2 PV/s au sol" if city else "Matrice · +300 puis +30 naquadah/min"
		"done":
			_stage.text="La voie de Pégase" if city else "Au-delà de la Voie lactée"
			_detail.text="Le contact est établi. Sous le plancher de la salle de la Porte, une suite de neuf symboles s’allume. L’un d’eux change de position." if city else "Le Destinée poursuit sa course. Entre deux galaxies, l’équipage vient de recevoir la même séquence… en provenance de la Terre."
			_status.text={"medicine":"Soins actifs sur les mondes dotés d’une base.","docks":"Réparations actives dans les orbites sûres.","relay":"Le réseau surveille toutes les Portes.","archive":"La matrice fournit 30 naquadah par minute."}[job.choice]
			if city and not _swap.visible:
				_detail.text+="\n\nAtteignez l’âge VI pour suivre ce signal."
