extends "res://tests/living_tour.gd"
## Directed in-engine scenes. --fixed-fps 24 -- --film records exactly 60 s.
## Without --film, just three sample frames per scene are written.
const Visit := preload("res://scripts/ui/sgc_visit.gd")
const OUT := DIRECTORY+"trailer/"
const CUTS := [
	[0., "earth","gate"],
	[5., "earth","control"],
	[7., "earth","briefing"],
	[9.5,"earth","build"],
	[13.5,"earth","atlas"],
	[16.,"abydos","sun"],
	[18.5,"abydos","caravan"],
	[21.,"cimmeria","treaty"],
	[23.5,"cimmeria","market"],
	[26.,"kheb","temple"],
	[28.5,"edora","windmill"],
	[31.,"edora","meteor"],
	[32.5,"langara","station"],
	[35.,"langara","dynamo"],
	[36.5,"abydos","field"],
	[39.,"abydos","convoy"],
	[41.5,"abydos","skirmish"],
	[45.5,"abydos","orbit"],
	[48.5,"abydos","atlantis"],
	[51.,"abydos","destiny"],
	[53.5,"abydos","return"],
	[55.5,"abydos","credits"],
	[60.]
]
const LEGEND := {
	"gate":["MONT CHEYENNE","Niveau 28    /    Garde de nuit"],
	"build":["SOUS LA MONTAGNE","Agrandissez le SGC"],
	"caravan":["ABYDOS","Les caravanes de Nagada"],
	"market":["CIMMÉRIA","De nouveaux alliés"],
	"temple":["KHEB","Le chemin du temple"],
	"windmill":["ÉDORA","Les jours de feu"],
	"station":["LANGARA","La gare de Kelowna"],
	"convoy":["FORCE EXPÉDITIONNAIRE","Tenez le pont"],
}
var eye:Visit
var wing:Array[Building]=[]
var film:=false
var frame:=0
var cut:ColorRect
var wordmark:Control
var emblem:Label
var kicker:Label
var byline:Label

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	film="--film" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if film:
		for sound: String in ["chevron","kawoosh","chevron_lock","echo_call","echo_reply","sgc_return","gate_shift","hyperspace","explosion","splash"]:
			if Audio._synth(sound).save_to_wav(OUT+sound+".wav")!=OK:
				push_error("Missing soundtrack cue "+sound)
				get_tree().quit(1)
				return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600,900))
	GameState.reset(1)
	GameState.flags["langara_power"]=true
	GameState.flags[GalaxyCampaign.FLAG]=true
	GameState.flags[GalaxyCampaign.PROLOGUE]="done"
	w=World.new()
	w.with_ui=true
	w.enable_ai=false
	add_child(w)
	w.set_process(false)
	w.with_ui=false # no arrival splash cards between edits
	w.cam.override_active=true
	pc=w.controller
	pc.set_process(false)
	eye=w.hud.tour
	w.hud.root.hide()
	w.hud.alerts_box.hide()
	for a in w.artifacts:
		if is_instance_valid(a.beam):
			a.beam.hide()
	_caption()
	_design()
	for i in CUTS.size()-1:
		var roll:Array=CUTS[i]
		var key:String=roll[2]
		var n:=roundi((float(CUTS[i+1][0])-float(roll[0]))*24.)
		if not w.zones.has(roll[1]):
			push_error("Zone missing: "+str(roll[1]))
			get_tree().quit(1)
			return
		w.set_active_zone(roll[1])
		view=w.active_zone
		view.reveal_all=true
		view.update_fog(true)
		caption.visible=LEGEND.has(key)
		if caption.visible:
			title.text=LEGEND[key][0]
			subtitle.text=LEGEND[key][1]
		_setup_cut(key)
		if view.id!="earth":
			for label:Label3D in view.find_children("*","Label3D",true,false):
				if label.billboard!=BaseMaterial3D.BILLBOARD_DISABLED:
					label.layers=0
		view._apply_visibility()
		_camera(key,0.)
		# Warm shaders, fog, UI bounds and offscreen viewports before the cut.
		for k in 5:
			await get_tree().process_frame
		for f in n:
			var u:=float(f)/float(n-1)
			_tick_cut(key,f,u)
			_camera(key,lerpf(u,smoothstep(0.,1.,u),.62))
			caption.modulate.a=smoothstep(.02,.19,u)*(1.-smoothstep(.78,.98,u))
			caption.position.x=-22.*(1.-smoothstep(0.,.25,u))
			_fade(key,f,n)
			if film or f in [roundi(n*.16),roundi(n*.54),roundi(n*.88)]:
				await RenderingServer.frame_post_draw
				var file:=OUT+("%04d"%frame if film else "sample_%02d_%d"%[i,roundi(n*u)])+".jpg"
				check(get_viewport().get_texture().get_image().save_jpg(file,.963)==OK,file)
			elif f%8==0:
				await get_tree().process_frame
			frame+=1
		print("TRAILER ",key," · ",frame,"/1440")
	check(frame==1440,"frame count")
	w.queue_free()
	await get_tree().process_frame
	print("Trailer complete · ",frame," frames · ",failures," errors")
	get_tree().quit(1 if failures else 0)

func _setup_cut(key:String) -> void:
	match key:
		"gate","control","briefing":
			if not eye.active:
				eye.start()
				eye.set_process(false)
				eye.hide()
				view.gate.begin_incoming("abydos","tauri")
				view.gate.tick(2.3)
			eye.jump(key)
			site=eye.feet
		"build":
			eye.finish()
			pc.set_process(false)
			view.gate.begin_close()
			w.hud.root.hide()
			var slots:=["barracks","research_lab","quarters","infirmary","armory","naq_generator"]
			for i in slots.size():
				var p:=Vector3((i%3-1)*24,0,-80+20*floori(i/3.))
				var c:=w.find_site(slots[i],"tauri",view,p,true)
				if c.x<0 or view.cell_center(c).distance_to(p)>9.:
					continue
				var b:=w.place_building(slots[i],"tauri",view,c,i==0 or i==2)
				if not b.built:
					wing.append(b)
					var u:=w.spawn_unit("engineer","tauri",view,b.position+Vector3(0,0,b.radius+1.))
					u.order_build(b)
			check(wing.size()>=2,"north wing worksites")
			_track(Vector3(0,1.7,-70.),Vector3(10.,46.,44.),Vector3(-6.,38.,39.))
		"atlas":
			for id:String in DataDB.planet_order:
				GameState.discover(id,GameState.STAGE_SCOUTED,"",false)
			_show_map("abydos")
		"sun":
			_clear_map()
			_track(view.gate_pos+Vector3(0,4.2,0),Vector3(-13,5,22),Vector3(-4,1.45,17))
		"caravan":
			_prepare(1)
		"treaty":
			GameState.flags.erase("accord_cimmeria")
			var u:=w.spawn_unit("engineer","tauri",view,view.poi.village)
			w.on_unit_arrived(u,view,"earth")
			_show_map("cimmeria")
		"market":
			_clear_map()
			_prepare(3)
			end_cam=Vector3(4,8,18)
		"temple":
			_track(view.snap(view.poi.village)+Vector3(0,8.65,-11),Vector3(-17,12,38),Vector3(3,7,33))
		"windmill":
			_track(view.snap(view.poi.village)+Vector3(1,3,3),Vector3(18,22,36),Vector3(3,14,32))
		"meteor":
			_track(view.snap(view.poi.beacon)+Vector3(0,-1.2,-9),Vector3(-10,12,19),Vector3(1,9,17))
		"station","dynamo":
			var p:=view.snap(view.poi.village if key=="station" else view.poi.beacon)
			_track(p+Vector3(0,8.6 if key=="dynamo" else 6.6,-11),Vector3(13,15,39),Vector3(-4,11,36))
		"field":
			site=view.snap(view.poi.fob)
			var post:=w.place_near("fob","tauri",view,site,true,true)
			if post!=null: site=post.position
			w.place_near("barracks","tauri",view,site+Vector3(14,0,-6),true,true)
			w.place_near("quarters","tauri",view,site+Vector3(-13,0,-5),true,true)
			for i in 12:
				var p:=site+Vector3(-8+i%4*2.55,0,13-floori(i/4.)*2.45)
				var u:=w.spawn_unit(["rifleman","heavy","free_jaffa"][i%3],"tauri",view,p)
				u.stance=Unit.STANCE_HOLD_FIRE
				group.append(u)
			pc.select(group)
			w.hud.subtitle.hide()
			pc.formation=Formation.Shape.LINE
			GameState.factions.tauri.pop_cap=60
			w.hud.root.show()
			w.hud._refresh()
			w.cam.focus=site
			w.cam.yaw=.0
		"convoy":
			pc.select([])
			w.hud.root.hide()
			site=view.snap(view.poi.bridge)
			for i in group.size():
				var u:=group[i] as Unit
				u.order_stop()
				u.position=site+Vector3((float(i%3)-1.)*2.4,0,-3.-(i/3)*2.5)
			pc.select(group)
			pc.formation=Formation.Shape.COLUMN
			pc._order_move(site+Vector3.BACK*30.,false,false)
			pc.select([])
			pc.marker.hide()
			if pc._slot_markers!=null: pc._slot_markers.hide()
			_track(site,Vector3(10,11,20),Vector3(5,6,15))
		"skirmish":
			for i in 11:
				var p:=site+Vector3((i%4-1.5)*2.4,0,13.+floori(i/4.)*2.7)
				var foe:=w.spawn_unit("jaffa","goauld",view,p)
				foe.order_attack(group[i])
			for u:Unit in group:
				u.stance=Unit.STANCE_AGGRESSIVE
				u.order_move(site+Vector3.BACK*21.,false,true)
			_track(site+Vector3(0,1.1,9.),Vector3(27,15,8),Vector3(21,9,-4))
		"orbit":
			_prepare(8)
		"atlantis":
			GameState.set_age("tauri",5)
			GameState.factions.tauri.res.naquadah=980.
			_show_map("abydos")
			w.hud.galaxy.mission.present(0)
			check(w.deep.launch(0),"launch Atlantis "+w.deep.blocked(0))
			for i in 345: w.sim_tick(.1)
			w.hud.galaxy._refresh()
		"destiny":
			_prepare(14)
		"return":
			_clear_map()
			view.gate.begin_incoming("earth","tauri")
			view.gate.tick(4.87)
			_track(view.gate_pos+Vector3(0,4.45,0),Vector3(-6.,3.,22),Vector3(0.,1.,16))
		"credits":
			wordmark.show()
			_track(view.gate_pos+Vector3(0,4.45,0),Vector3(0.,1.,16),Vector3(0,.25,12))


func _show_map(id: String) -> void:
	w.hud.root.show()
	w.hud.galaxy.open()
	w.hud.galaxy.selected=id
	w.hud.galaxy._refresh()

func _clear_map() -> void:
	w.hud.galaxy.close()
	w.hud.root.hide()

func _tick_cut(key:String,f:int,u:float) -> void:
	if eye.active:
		view.gate.tick(DT)
		return
	match key:
		"build":
			for i in wing.size():
				var b:=wing[i]
				if f>=i*10 and not b.built:
					b.add_work(b.build_time/54.)
		"treaty":
			if f==23:
				check(w.sign_accord("cimmeria").is_empty(),"treaty signed")
				w.hud.galaxy._refresh()
		"field":
			if f==11: pc._order_move(site+Vector3(8,0,6),false,false)
		"orbit":
			if f==38: hostile.hp=1.
		"credits":
			wordmark.modulate.a=smoothstep(.0,.24,u)
			byline.modulate.a=smoothstep(.22,.42,u)
			kicker.modulate.a=smoothstep(.09,.38,u)
			wordmark.scale=Vector2.ONE*(.966+.057*u)
	w.sim_tick(DT)

func _camera(key:String,u:float) -> void:
	match key:
		"gate","control","briefing":
			if key=="gate":
				eye.feet=site+Vector3(-1.88+u*1.97,0,.36-u*1.9)
				eye.heading=.19-u*.203
				eye.pitch=.095+u*.126
			elif key=="control":
				eye.feet=site+Vector3(-2.1+u*2.5,0,.0)
				eye.heading=.195-u*.284
				eye.pitch=.013+u*.062
			else:
				eye.feet=site+Vector3(1.5-u*1.8,0,.2-u*.58)
				eye.heading=.19-u*.24
				eye.pitch=-.132+u*.087
			eye._sync_camera()
		"atlas","treaty": return
		"field":
			w.cam.dist=57.-7.*u
			w.cam._apply()
		"caravan": _pose(1,u)
		"convoy": _pose(5,u)
		"atlantis","destiny": _pose(13,u)
		_: _pose(2,u)

func _fade(key:String,f:int,n:int) -> void:
	var opacity:=0.
	if frame<17: opacity=1.-smoothstep(0.,16.,frame)
	if frame>1415: opacity=smoothstep(1415.,1439.,frame)
	if key in ["build","atlas","treaty","market","temple","field","convoy","atlantis","return"]:
		opacity=maxf(opacity,.87*(1.-smoothstep(0.,7.,f)))
	if key in ["briefing","build","caravan","treaty","market","dynamo","field","orbit","destiny"]:
		opacity=maxf(opacity,.87*smoothstep(n-8.,n-1.,f))
	cut.modulate.a=opacity

func _textline(text:String,y:float,pt:int,color:Color,spacing:int) -> Label:
	var label:=Label.new()
	var font:=FontVariation.new()
	font.base_font=UiTheme.font_bold() if pt>90 else UiTheme.font_semi()
	font.spacing_glyph=spacing
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color(0,0,.03,.65))
	label.add_theme_constant_override("shadow_offset_y",3)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.text=text
	wordmark.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.position.y=y
	return label

func _design() -> void:
	var layer:=caption.get_parent() as CanvasLayer
	layer.layer=64
	title.add_theme_color_override("font_color",Color("#fff0d8"))
	var gold:=Color("#ffd091")
	wordmark=Control.new()
	layer.add_child(wordmark)
	wordmark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wordmark.pivot_offset=wordmark.size*.5
	var shade:=ColorRect.new()
	wordmark.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left=-130.
	shade.offset_right=130.
	shade.offset_top=-130.
	shade.offset_bottom=130.
	shade.color=Color(.005,.021,.044,.63)
	kicker=_textline("EXPÉDITION",56.,47,gold,14)
	emblem=_textline("STARGATE",-48.,155,Color.WHITE,16)
	byline=_textline("STRATÉGIE EN TEMPS RÉEL    /    ONZE MONDES À EXPLORER",126.,25,Color("#d2e6f2"),3)
	for s:float in [-1.,1.]:
		var accent:=ColorRect.new()
		wordmark.add_child(accent)
		accent.size=Vector2(164,2)
		accent.position=wordmark.pivot_offset+Vector2(s*313.-82.,57.)
		accent.color=gold
	wordmark.hide()
	cut=ColorRect.new()
	layer.add_child(cut)
	cut.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cut.color=Color.BLACK
