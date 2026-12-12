extends Control
## A separate camera deliberately leaves the tactical camera, control groups,
## minimap and save-game camera untouched. Only the real SGC is shown.
const Plan := preload("res://scripts/world/sgc_layout.gd")
const MAP_BG := Color("#081724ef")
const LINE := Color("#4e8197")
const AQUA := Color("#86e4f3")
const GOLD := Color("#fbcb82")
const EYE := 1.73
const RADIUS := .31
const PLACES := {
	"gate":"Embarquement", "control":"Contrôle", "lab":"Laboratoire",
	"observation":"Observation", "lift":"Ascenseurs", "north":"Aile nord", "briefing":"Briefing", "office":"Bureau du général"
}
var w: World
var z: PlanetZone
var hud: Hud
var entry: Button
var north: Button
var camera: Camera3D
var level := 28
var feet := Vector3.ZERO
var pitch := .0
var heading := .0
var place: Label
var active := false
var _buttons := {}
var _destinations: HBoxContainer
var _walls: Array[Rect2] = []
var _hidden: Array[Node3D] = []
var _nearby: Array[Unit] = []
var officer: UnitVisual
var _stride := 0.
var _pulse := 0.
var _drag := false
var _door_t := 0.
var _saved_override := false
var _saved_input := false
var _saved_cursor := Input.CURSOR_ARROW
var _before: Dictionary = {}
var _fade: ColorRect
var _hint: Label
var _transfer: Button

func setup(h: Hud) -> void:
	hud=h
	w=h.world
	z=w.zones.earth
	officer=z.decor.get_node_or_null("Visite/Briefing27/Valmont") as UnitVisual
	hud.add_child(self)
	name="VisiteSGC"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=hud.root.theme
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()
	entry=_button(hud.root,"VISITER LE SGC    [F11]",start,280.)
	entry.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	entry.offset_left=10.
	entry.offset_right=290.
	entry.offset_top=-351.
	entry.offset_bottom=-302.
	entry.tooltip_text="Visite à pied des niveaux 28 et 27. La partie se met en pause."
	# This is an ordinary button, below every modal panel.
	hud.root.move_child(entry,1)
	north=_button(hud.root,"AILE NORD    [F12]",_north_view,280.)
	north.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	north.offset_left=10.
	north.offset_right=290.
	north.offset_top=-405.
	north.offset_bottom=-356.
	north.add_theme_color_override("font_color",GOLD)
	hud.root.move_child(north,1)
	camera=Camera3D.new()
	z.add_child(camera)
	camera.name="CameraVisite"
	camera.near=.055
	camera.far=235.
	camera.fov=66.
	camera.current=false
	_interface()
	_refresh_entry()
	EventBus.active_zone_changed.connect(_zone_changed)

func _button(parent: Control, label: String, fn: Callable, width: float) -> Button:
	var b:=Button.new()
	b.focus_mode=Control.FOCUS_NONE
	b.text=label
	b.custom_minimum_size=Vector2(width,46.)
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.add_theme_font_override("font",UiTheme.font_semi())
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_stylebox_override("normal",UiTheme.box(Color("#102435f7"),LINE,1,4,9))
	b.add_theme_stylebox_override("hover",UiTheme.box(Color("#264760"),AQUA,1,4,9))
	b.add_theme_stylebox_override("pressed",UiTheme.box(Color("#2d566a"),AQUA,1,4,9))
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _interface() -> void:
	_fade=ColorRect.new()
	_fade.color=Color("#07131e")
	_fade.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header:=PanelContainer.new()
	header.add_theme_stylebox_override("panel",UiTheme.box(MAP_BG,LINE,1,5,12))
	add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_top=20.
	header.offset_left=24.
	header.offset_right=-24.
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	header.add_child(row)
	row.add_child(UiTheme.label("  SGC   /   VISITE",22,AQUA,UiTheme.font_bold()))
	row.add_child(VSeparator.new())
	place=UiTheme.label("",27,UiTheme.TEXT,UiTheme.font_bold())
	place.size_flags_horizontal=SIZE_EXPAND_FILL
	row.add_child(place)
	row.add_child(UiTheme.label("PARTIE EN PAUSE     ",18,GOLD,UiTheme.font_semi()))
	row.add_child(UiTheme.label("Étage  [Tab] ",19,UiTheme.DIM))
	for n: int in [28,27]:
		_buttons[n]=_button(row,"NIVEAU "+str(n),change_floor.bind(n),138.)
	row.add_child(VSeparator.new())
	_button(row,"Retour au jeu   [Échap]",finish,202.)
	_destinations=HBoxContainer.new()
	_destinations.add_theme_constant_override("separation",9)
	add_child(_destinations)
	_destinations.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_destinations.grow_horizontal=GROW_DIRECTION_BOTH
	_destinations.offset_top=-124.
	_destinations.offset_bottom=-76.
	for id: String in PLACES:
		_buttons[id]=_button(_destinations,PLACES[id],jump.bind(id),140.)
	_hint=UiTheme.label("ZQSD ou WASD   ·   Marcher        Clic maintenu   ·   Regarder        Maj   ·   Accélérer        Tab   ·   Changer d’étage",20,UiTheme.TEXT,UiTheme.font_semi())
	_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_hint.add_theme_stylebox_override("normal",UiTheme.box(MAP_BG,Color.TRANSPARENT,0,4,9))
	add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left=-498.
	_hint.offset_right=498.
	_hint.offset_top=-64.
	_hint.offset_bottom=-20.
	_transfer=_button(self,"",_use_link,340.)
	_transfer.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_transfer.offset_left=-170.
	_transfer.offset_right=170.
	_transfer.offset_top=120.
	_transfer.offset_bottom=166.
	_transfer.hide()

func _zone_changed(id: String) -> void:
	if active and id!="earth":
		finish()
	_refresh_entry()

func _refresh_entry() -> void:
	entry.visible = w.active_zone==z and not active and not GameState.over and not hud.modal_open() and not w.paused

	north.visible=entry.visible
	if north.visible:
		var in_hall:=w.cam.focus.z < -48.
		north.text="RETOUR PORTE    [F12]" if in_hall else "AILE NORD    [F12]"
		north.tooltip_text="Revenir à la Porte." if in_hall else "Six parcelles libres. Sélectionne un ingénieur disponible et ouvre le menu de construction."

func _north_view() -> void:
	if not north.visible: return
	var entering:=w.cam.focus.z >= -48.
	w.cam.focus_sgc(entering)
	var pc:=hud.controller
	if entering and pc.mode=="normal":
		if not pc.own_units().any(func(u: Unit) -> bool: return u.worker):
			for u: Unit in z.units:
				if u.faction=="tauri" and u.alive and u.worker and not u.in_transit and u.is_idle():
					pc.select([u])
					break
		if pc.own_units().any(func(u: Unit) -> bool: return u.worker):
			pc.menu="build"
		else:
			EventBus.alert.emit("Aile nord · Sélectionnez un ingénieur pour construire.","info","earth",EarthSectors.NORTH_CENTER)
	elif not entering and pc.menu=="build":
		pc.menu=""
	_refresh_entry()
	hud._refresh()
	Audio.play_ui("click")

func _hide_3d(node: Node3D) -> void:
	if is_instance_valid(node) and node.visible:
		node.hide()
		_hidden.append(node)

func start() -> void:
	if active or w.active_zone!=z or w.paused or hud.modal_open() or GameState.over:
		return
	active=true
	w.paused=true
	_saved_override=w.cam.override_active
	_saved_input=w.cam.input_enabled
	w.cam.override_active=true
	w.cam.input_enabled=false
	w.cam._drag=false
	_saved_cursor=Input.get_current_cursor_shape()
	var pc:=hud.controller
	pc.dragging=false
	pc.cancel_mode()
	pc.ui_block=true
	pc._update_action_cursor()
	pc.set_process(false)
	hud.set_process(false)
	hud.set_process_unhandled_input(false)
	hud.root.hide()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_hide_3d(w.cam.fog_quad)
	_hide_3d(pc.marker)
	_hide_3d(pc._slot_markers)
	for actors: Array in [z.units,z.buildings]:
		for actor: Entity in actors:
			_hide_3d(actor._ring)
			_hide_3d(actor._bar)
			for child in actor.get_children():
				if child is Label3D:
					_hide_3d(child)
	z.decor.get_node("Visite").show()
	camera.make_current()
	_before.clear()
	_stride=0.
	_pulse=0.
	show()
	jump("gate")

func finish() -> void:
	if not active:
		return
	active=false
	_drag=false
	hide()
	z.decor.get_node("Visite").hide()
	for obj in _hidden:
		if is_instance_valid(obj):
			obj.show()
	_hidden.clear()
	for u: Unit in _nearby:
		if is_instance_valid(u): u.show()
	_nearby.clear()
	Audio.listener_pos=w.cam.focus
	w.cam.camera.make_current()
	w.cam.input_enabled=_saved_input
	w.cam.override_active=_saved_override
	hud.root.show()
	hud.set_process(true)
	hud.set_process_unhandled_input(true)
	hud.controller.ui_block=false
	hud.controller.set_process(true)
	Input.set_default_cursor_shape(_saved_cursor)
	w.paused=false
	_refresh_entry()
	Audio.play_ui("click",.54)

func jump(id: String) -> void:
	_before[level]=[feet,heading,pitch]
	level=27 if id in ["office","briefing"] else 28
	heading=0.
	pitch=-.035
	match id:
		"gate":
			feet=Vector3(0,0,-.75)
			pitch=.188
		"control","briefing":
			feet=Plan.Decks.spawn(level)
			pitch=.077 if level==28 else -.058
		"north":
			feet=Vector3(-12.,0.,-51.)
			heading=-.51
			pitch=.046
		"office":
			feet=Vector3(-5.2,5.,20.)
			heading=PI
			pitch=-.127
		_:
			feet=Plan.Wings.landmarks()[id]
			pitch=-.11
	_arrive()

func change_floor(n: int) -> void:
	if n==level:
		return
	if not _before.has(n):
		jump("briefing" if n==27 else "control")
		return
	_before[level]=[feet,heading,pitch]
	level=n
	feet=_before[n][0]
	heading=_before[n][1]
	pitch=_before[n][2]
	_arrive()

# Tab always restores the last position on that floor. The local shortcuts
# instead lead to the matching landing, facing out into the destination.
func _link() -> String:
	var p:=Vector2(feet.x,feet.z)
	if p.distance_to(Vector2(6.08,8.34))<3.75:
		return "Escalier"
	if level==28 and Rect2(25.4,9.6,8.,5.8).has_point(p):
		return "Ascenseur"
	if level==27 and Rect2(1.1,28.8,5.4,3.6).has_point(p):
		return "Ascenseur"
	return ""

func _use_link() -> void:
	var link:=_link()
	if not active or link.is_empty(): return
	_before[level]=[feet,heading,pitch]
	level=27 if level==28 else 28
	pitch=-.055
	if link=="Ascenseur":
		feet=Vector3(3.74,5.,30.1) if level==27 else Vector3(30.,0.,11.9)
		heading=0. if level==27 else PI
	else:
		feet=Vector3(5.3,5. if level==27 else 0.,11.75)
		heading=1.05
	_arrive()

func _arrive() -> void:
	_walls=Plan.barriers(level)
	for n: int in [28,27]:
		var chosen:=n==level
		_buttons[n].add_theme_stylebox_override("normal",UiTheme.box(Color("#275362") if chosen else Color("#0f2232"),AQUA if chosen else LINE,2 if chosen else 1,4,9))
		_buttons[n].add_theme_color_override("font_color",AQUA if chosen else UiTheme.DIM)
	for id: String in PLACES:
		_buttons[id].visible=((id in ["briefing","office"])==(level==27))
	_fade.modulate.a=.84
	_door_t=.32
	Audio.play_ui("sgc_return",.36)
	_sync_camera()

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F12 and north.visible and not active:
			_north_view()
			get_viewport().set_input_as_handled()
			return
		if e.keycode==KEY_F11 and (active or entry.visible):
			if active: finish()
			else: start()
			get_viewport().set_input_as_handled()
			return
		if active:
			if e.keycode==KEY_ESCAPE:
				finish()
			elif e.keycode==KEY_E:
				_use_link()
			elif e.keycode==KEY_TAB:
				change_floor(27 if level==28 else 28)
			get_viewport().set_input_as_handled()
	elif active and e is InputEventMouseButton and not e.pressed:
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			_drag=false

func _unhandled_input(e: InputEvent) -> void:
	if not active:
		return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		_drag=e.pressed
	elif e is InputEventMouseMotion and _drag:
		heading-=e.relative.x*.0041
		pitch=clampf(pitch-e.relative.y*.0037,-1.25,1.24)
		_sync_camera()
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_drag=false

func _process(delta: float) -> void:
	if not active:
		_refresh_entry()
		return
	var dt:=minf(delta,.08)
	if officer and level==27: officer.animate(dt,false,false)
	_door_t=maxf(0.,_door_t-dt)
	_fade.modulate.a=_door_t*2.6
	var move:=Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_UP): move.y-=1.
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y+=1.
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q): move.x-=1.
	if Input.is_physical_key_pressed(KEY_D): move.x+=1.
	if Input.is_key_pressed(KEY_LEFT): heading+=dt*1.88
	if Input.is_key_pressed(KEY_RIGHT): heading-=dt*1.88
	if not move.is_zero_approx():
		walk(move.normalized()*(7.9 if Input.is_key_pressed(KEY_SHIFT) else 4.35)*dt)
	_pulse=move_toward(_pulse,0.,dt*5.)
	_sync_camera()

func clear_at(p: Vector3) -> bool:
	var point:=Vector2(p.x,p.z)
	for rect in _walls:
		var edge:=point.clamp(rect.position,rect.end)
		if edge.distance_squared_to(point)<RADIUS*RADIUS:
			return false
	if level==27:
		return Rect2(-10.,6.,20.,28.).has_point(point)
	if not z.in_bounds(p,1.) or z.in_sealed(p):
		return false
	# Restore full-scale passages, even if nav cells for large units are wider.
	for off: Vector2 in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var probe:=point+off*RADIUS
		if Plan.ROOM.has_point(probe):
			continue
		var pos:=Vector3(probe.x,0.,probe.y)
		var c:=z.cell_of(pos)
		if z.occ[c.y*z.n+c.x] or (not Plan.CORE.has_point(probe) and z.solid[c.y*z.n+c.x]):
			return false
	return true

func walk(displacement: Vector2) -> void:
	var v:=Vector3(displacement.x,0.,displacement.y).rotated(Vector3.UP,heading)
	var steps:=maxi(1,ceili(v.length()/.14))
	var origin:=feet
	v/=steps
	for i in steps:
		var test:=feet+Vector3(v.x,0.,0.)
		if clear_at(test): feet=test
		test=feet+Vector3(0.,0.,v.z)
		if clear_at(test): feet=test
	var length:=feet.distance_to(origin)
	if length<=.001:
		return
	var old:=floori(_stride/1.78)
	_stride+=length
	_pulse=1.
	if old!=floori(_stride/1.78):
		Audio.play_ui("sgc_step",.33)

func _sync_camera() -> void:
	var lift:=Plan.Interior.ramp_elevation(feet-z.gate_pos) if level==28 else 0.
	camera.position=feet+Vector3.UP*(EYE+lift+sin(_stride*3.53)*.027*_pulse)
	camera.rotation=Vector3(pitch,heading,0.)
	# Ranks can completely fill a doorway. Let the visitor pass through
	# friendly units without placing the camera inside a soldier's head.
	for u: Unit in z.units:
		if u.faction!="tauri": continue
		if u.position.distance_squared_to(feet)<.72:
			if u.visible:
				u.hide()
				_nearby.append(u)
		elif u in _nearby:
			u.show()
			_nearby.erase(u)
	Audio.listener_pos=feet
	place.text=_location()
	var link:=_link()
	_transfer.visible=not link.is_empty()
	if _transfer.visible:
		_transfer.text="%s    ·    Niveau %d    [E]" % [link,27 if level==28 else 28]
	queue_redraw()

func _location() -> String:
	if level==27:
		if feet.z<18.: return "Salle de briefing"
		if feet.x<-.5 and feet.z<29.: return "Bureau du général"
		return "Couloir des ascenseurs"
	for id: String in ["B","C","D"]:
		var room: Rect2=EarthSectors.SECTORS[id].region
		if room.has_point(Vector2(feet.x,feet.z)): return "Secteur "+id
	if feet.z < -48.: return "Aile nord"
	if absf(feet.x)<15. and feet.z<6. and feet.z> -24.: return "Salle d’embarquement"
	if absf(feet.x)<8. and feet.z<18.: return "Salle de contrôle"
	if feet.x>=25. and feet.z>7.: return "Ascenseurs"
	if feet.x<-14. and feet.z>12. and feet.z<32.: return "Laboratoire" if feet.x<-21.7 else "Salle d’observation"
	return "Tunnel d’accès"

func _draw() -> void:
	if not active:
		return
	var anchor:=Vector2(150.,size.y-156.)
	var upper:=level==27
	var scale_map:=6. if upper else 2.61
	if not upper and (absf(feet.x)>36. or feet.z>36. or feet.z < -30.):
		scale_map=1.07
	var origin:=anchor-Vector2(0.,20. if upper else 3.)*scale_map
	draw_rect(Rect2(anchor-Vector2(119,110),Vector2(238,230)),MAP_BG)
	draw_rect(Rect2(anchor-Vector2(119,110),Vector2(238,230)),LINE,false,1.)
	var floor_colour:=Color("#1b374c")
	if upper:
		draw_rect(Rect2(origin+Vector2(-10,6)*scale_map,Vector2(20,28)*scale_map),floor_colour)
	else:
		for id: String in EarthSectors.SECTORS:
			var room: Rect2=Plan.CORE if id=="A" else EarthSectors.SECTORS[id].floor
			if id=="A" or scale_map<2.:
				var tint:=floor_colour if EarthSectors.is_open(id) else Color("#4e4540")
				draw_rect(Rect2(origin+room.position*scale_map,room.size*scale_map),tint)
				if id!="A":
					var lane: Rect2=EarthSectors.SECTORS[id].corridor
					draw_rect(Rect2(origin+lane.position*scale_map,lane.size*scale_map),tint)
		if scale_map<2.:
			for area: Rect2 in [EarthSectors.NORTH,EarthSectors.NORTH_ROUTES[0],EarthSectors.NORTH_ROUTES[1]]:
				draw_rect(Rect2(origin+area.position*scale_map,area.size*scale_map),floor_colour)
		draw_arc(origin+Vector2(0.,-16.)*scale_map,4.*scale_map,0.,TAU,25,GOLD,2.,true)
	for r in _walls:
		draw_rect(Rect2(origin+r.position*scale_map,r.size*scale_map),LINE)
	var p:=origin+Vector2(feet.x,feet.z)*scale_map
	var ray:=Vector2.UP.rotated(-heading)
	draw_colored_polygon(PackedVector2Array([p,p+ray.rotated(-.55)*24.,p+ray.rotated(.55)*24.]),Color(AQUA,.37))
	draw_circle(p,5.,AQUA)
	draw_string(UiTheme.font_bold(),anchor+Vector2(-106.,109.),tr("NIVEAU "+str(level)),HORIZONTAL_ALIGNMENT_LEFT,210,16,UiTheme.TEXT)
