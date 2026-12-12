extends "res://tests/planet_art.gd"
## In-engine showcase. Uses real maps, units and orders in staged encounters.
## A clean test game, no user slots touched. --film records 24 fps.
const SEQUENCE := [
	["earth","Niveau 28","Activation extérieure"],
	["abydos","Abydos","La caravane de Nagada"],
	["abydos","Dans le défilé","Trois notes sous le sable"],
	["cimmeria","Cimméria","Jour de marché au bord du fjord"],
	["cimmeria","Le pont du sud","La dernière cloche"],
	["abydos","Force expéditionnaire","Traversée en colonne"],
	["abydos","La guerre du naquadah","Deux seigneurs se disputent le filon"],
	["abydos","Avant-poste","Des traces après la bataille"],
	["abydos","En orbite","La flotte défend la Porte"],
	["nox","Le monde des Nox","Une adresse au bout de la mélodie"],
	["abydos","Sur le terrain",""],
	["abydos","La galaxie",""],
	["abydos","Programme Stargate",""],
	["abydos","Atlantis",""],
	["abydos","Destinée",""],
	["abydos","Stargate",""]
]
const DT := 1./24.
var site: Vector3
var view: PlanetZone
var camp: Building
var hostile: Dictionary
var group: Array = []
var start_cam := Vector3.ZERO
var end_cam := Vector3.ZERO
var aim := Vector3.ZERO
var pc: PlayerController
var finish: Control

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600,900))
	var film := "--film" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY+"expedition_frames"))
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true
	_caption()
	_titles()
	for sound: String in ["kawoosh","chevron_lock","echo_call","echo_reply","sgc_return","gate_shift","hyperspace","explosion","splash"]:
		Audio._synth(sound).save_to_wav(DIRECTORY+"expedition_frames/"+sound+".wav")
	for a in w.artifacts:
		if is_instance_valid(a.beam):
			a.beam.hide()
	var retake := "--fjord" in OS.get_cmdline_user_args()
	for index in SEQUENCE.size():
		if retake and index>4:
			break
		var segment: Array = SEQUENCE[index]
		caption.visible=index<10
		finish.visible=index==15
		title.text = str(segment[1]).to_upper()
		subtitle.text = segment[2]
		w.set_active_zone(segment[0])
		view = w.active_zone
		view.reveal_all = true
		view.update_fog(true)
		_prepare(index)
		view._apply_visibility()
		_pose(index,0.)
		for i in 6:
			await get_tree().process_frame
		for f in FRAMES:
			_act(index,f)
			w.sim_tick(DT)
			var t := f/float(FRAMES-1)
			_pose(index,t)
			caption.modulate.a = smoothstep(.0,.115,t)*(1.-smoothstep(.84,1.,t))
			if retake and index<4:
				continue
			if not film and f not in [18,48,74]:
				if f%5==0:
					await get_tree().process_frame
				continue
			await RenderingServer.frame_post_draw
			var file := "expedition_frames/%04d" % (index*FRAMES+f) if film else "living_%d_%d" % [index,f]
			check(get_viewport().get_texture().get_image().save_jpg(DIRECTORY+file+".jpg",.96)==OK,file)
		print("Shot ",index," ",title.text)
	w.queue_free()
	await get_tree().process_frame
	print("Living tour ",checks," failures ",failures)
	get_tree().quit(1 if failures else 0)

func _track(focus: Vector3,a: Vector3,b: Vector3) -> void:
	aim = focus
	start_cam=a
	end_cam=b

func _prepare(index: int) -> void:
	match index:
		0:
			GameState.flags[GalaxyCampaign.PROLOGUE]="opening"
			view.gate.iris_closed=false
			view.gate.begin_incoming("","goauld")
			view.gate.tick(4.35)
			_track(view.gate_pos+Vector3(0,3.7,3.),Vector3(-3,11,22),Vector3(1,7,20))
		1:
			w.zones.earth.gate.begin_close()
			GameState.flags[GalaxyCampaign.PROLOGUE]="done"
			GameState.flags["abydos_allied"]=true
			GameState.flags["accord_cimmeria"]=true
			var r: Dictionary = w.trade.routes.abydos
			for i in 1700:
				w.trade.tick(.05)
				if r.pos.distance_to(view.snap(view.poi.bridge))<9.0:
					break
			_track(r.pos,Vector3(9,5,-14),Vector3(11,4,-9))
		2:
			site = w.echoes._sites.abydos
			var u := w.spawn_unit("malp","tauri",view,site+Vector3(-5,0,1))
			w.on_unit_arrived(u,view,"earth")
			for i in 30:
				w.echoes.tick(.1)
			_track(site+Vector3(-1,2.4,-1),Vector3(-6,10,24),Vector3(4,6,16))
		3:
			var r: Dictionary = w.trade.routes.cimmeria
			for i in 2400:
				w.trade.tick(.1)
				if r.paid>=3 and r.pos.distance_to(view.snap(view.poi.bridge))<4.:
					break
			var a := view.footprint_center(r.plots[0],Vector2i(2,2))
			var b := view.footprint_center(r.plots[1],Vector2i(2,2))
			_track(a.lerp(b,.5)+Vector3.UP*1.8,Vector3(9,11,21),Vector3(3,7,15))
			var u := w.spawn_unit("engineer","tauri",view,view.poi.village)
			w.on_unit_arrived(u,view,"earth")
		4:
			site = w.echoes._sites.cimmeria
			var u := w.spawn_unit("rifleman","tauri",view,site+Vector3(6,0,6))
			u.order_move(site+Vector3(2,0,3))
			_track(site+Vector3.UP*2.4,Vector3(17,10,8),Vector3(11,7,12))
		5:
			check(w.echoes.choose(true),"village storyline active")
			pc = PlayerController.new()
			w.add_child(pc)
			pc.setup(w)
			pc.set_process(false)
			site = view.snap(view.poi.bridge)
			for i in 12:
				var p := site+Vector3((float(i%3)-1.)*2.4,0,-5.-(i/3)*2.5)
				var soldier := w.spawn_unit(["rifleman","heavy","free_jaffa"][i%3],"tauri",view,p)
				soldier.stance=Unit.STANCE_HOLD_FIRE
				group.append(soldier)
			pc.select(group)
			pc.formation = Formation.Shape.COLUMN
			pc._order_move(site+Vector3.BACK*30.,false,false)
			pc.select([])
			_track(site,Vector3(9,11,18),Vector3(5,5,12))
		6:
			site = w.rivalry.target("abydos")
			var state: Dictionary = w.rivalry._sites.abydos
			state.delay=1
			for i in 45:
				w.sim_tick(.1)
			_track(site+Vector3.UP*2.0,Vector3(-11,16,27),Vector3(4,10,23))
		7:
			camp = w.place_near("barracks","tauri",view,view.poi.fob,true)
			_track(camp.position+Vector3.UP*2.4,Vector3(18,13,21),Vector3(9,12,23))
		8:
			GameState.discover("abydos",GameState.STAGE_EXPLORED)
			w.orbital.spawn_ship("prometheus","tauri","abydos")
			hostile=w.orbital.spawn_ship("hatak","goauld","abydos")
			_track(view.gate_pos+Vector3(0,5.,5.),Vector3(-3,39,32),Vector3(2,36,31))
		9:
			var u := w.spawn_unit("engineer","tauri",view,view.poi.grove)
			w.on_unit_arrived(u,view,"earth")
			_track(view.snap(view.poi.grove)+Vector3.UP*4.,Vector3(-4,21,9),Vector3(2,16,6))

		10:
			w.controller=pc
			w.hud=Hud.new()
			w.add_child(w.hud)
			w.hud.setup(w,pc)
			site=view.poi.fob
			var base:=w.place_near("fob","tauri",view,site,true,true)
			if base!=null:
				site=base.position
			w.place_near("barracks","tauri",view,site+Vector3(13,0,-6),true,true)
			w.place_near("naq_mine","tauri",view,view.poi.naq1,true,true)
			for i in group.size():
				group[i].position=view.nearest_free_pos(site+Vector3(-7+i%4*2,0,12-floori(i/4.)*2.))
				group[i].order_stop()
			pc.select(group)
			GameState.factions.tauri.pop_cap=60
			pc.formation=Formation.Shape.LINE
			w.cam.dist=53.
			w.cam.yaw=.0
			w.cam.focus=site
			w.cam._apply()
			w.hud._refresh()
		11:
			for id: String in DataDB.planet_order:
				GameState.discover(id,GameState.STAGE_SCOUTED,"",false)
			w.hud.toggle_galaxy()
			w.hud.galaxy.selected="cimmeria"
			w.hud.galaxy._refresh()
		12:
			GameState.set_age("tauri",5)
			GameState.factions.tauri.res.naquadah=980.
			w.hud.toggle_screen("tech")
			w.hud.tech.selected_age=5
			w.hud.tech.refresh()
		13:
			w.hud.toggle_galaxy()
			w.hud.galaxy.expedition_button.pressed.emit()
			check(w.deep.launch(0),"Atlas launch "+w.deep.blocked(0))
			for i in 342:
				w.sim_tick(.1)
			w.hud.galaxy._refresh()
		14:
			check(w.deep.resolve(0,true),"Atlantis feature run")
			GameState.set_age("tauri",6)
			w.hud.galaxy.mission.present(1)
			check(w.deep.launch(1),"ninth chevron")
			for i in 41:
				w.sim_tick(.1)
		15:
			w.hud.galaxy.close()
			w.hud.root.hide()
			view.gate.begin_incoming("earth","tauri")
			view.gate.tick(5.53)
			_track(view.gate_pos+Vector3(0,4.4,0),Vector3(-5,3,21),Vector3(0,1,17))

func _titles() -> void:
	finish=Control.new()
	caption.get_parent().add_child(finish)
	finish.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color=Color(.006,.03,.06,.46)
	finish.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 3:
		var l:=Label.new()
		finish.add_child(l)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.add_theme_font_override("font",UiTheme.font_bold() if i==1 else UiTheme.font_semi())
		l.add_theme_font_size_override("font_size",[30,106,33][i])
		l.add_theme_color_override("font_color",[Color("#ffcb83"),Color.WHITE,Color("#d4ebfa")][i])
		l.add_theme_color_override("font_shadow_color",Color(0,0,0,.6))
		l.add_theme_constant_override("shadow_offset_y",3)
		l.text=["L A   G A L A X I E   V I V A N T E","STARGATE   EXPÉDITION","Une campagne    ·    Huit mondes    ·    Six âges"][i]
		l.position.y=[-81.,0.,87.][i]

func _act(index: int,f: int) -> void:
	if index==10 and f==15:
		pc._order_move(site+Vector3(8,0,6),false,false)
	if index==7 and f in [4,14,23,53]:
		camp.take_damage(camp.max_hp*.26,null)
	if index==8 and f==47:
		hostile.hp = 1.

func _pose(index: int,t: float) -> void:
	if index in [10,11,12,13,14]:
		if index==10:
			w.cam.dist=53.-6.*t
			w.cam._apply()
		elif index in [13,14]:
			w.hud.galaxy.mission._angle=-.39+t*.68
		return
	if index==15:
		finish.modulate.a=smoothstep(.07,.38,t)
	var anchor := aim
	if index==1:
		anchor = w.trade.target("abydos")+Vector3.UP*1.55
	if index==5:
		anchor=Vector3.ZERO
		for u: Unit in group:
			anchor += u.position
		anchor = anchor/group.size()+Vector3.UP
	w.cam.focus=anchor
	var camera := w.cam.camera
	camera.global_position=view.global_position+anchor+start_cam.lerp(end_cam,t)
	camera.look_at(view.global_position+anchor)
