extends "res://tests/living_tour.gd"
## New expedition trailer. Each scene is staged in a throwaway campaign, never a save slot.
## Godot 4.8, --windowed --resolution 1920x1080 --audio-driver Dummy --fixed-fps 24
## res://tests/rts_trailer.tscn -- --film --lang=fr. Then repeat with --hud-only --lang=en.
## Without --film, writes three verification images per shot.
const SHOT := [
	[0.,"earth","open"],
	[2.5,"earth","intrusion"],
	[5.,"earth","defense"],
	[7.,"earth","hq"],
	[9.,"earth","build"],
	[12.75,"earth","sg1"],
	[15.,"earth","atlas"],
	[17.25,"abydos","arrival"],
	[19.75,"cimmeria","allies"],
	[22.5,"abydos","orders"],
	[26.,"chulak","convoy"],
	[28.,"chulak","capture"],
	[31.,"chulak","sabotage"],
	[33.5,"chulak","collapse"],
	[35.,"cimmeria","sos"],
	[37.,"cimmeria","threat"],
	[38.75,"cimmeria","fight"],
	[41.25,"abydos","troops"],
	[44.,"abydos","battle"],
	[47.,"abydos","front"],
	[49.5,"abydos","orbit"],
	[52.5,"abydos","gate"],
	[55.5,"abydos","endcard"],
	[60.]
]
const HUD_SHOTS := ["open","intrusion","defense","hq","build","sg1","atlas","orders"]
const FOLDER := DIRECTORY+"rts_film/"
const SOUND := ["chevron","chevron_lock","kawoosh","klaxon","echo_call","echo_reply","sgc_return","gate_shift","hyperspace","explosion","splash","smg","staff","boom_small","alert","order","shutdown","fanfare","thunder","rings","mg","missile"]
var film:=false
var only_hud:=false
var frame:=0
var formations: Array[Unit]=[]
var builders: Array[Building]=[]
var heroes: Array[Unit]=[]
var evac: Array[Unit]=[]
var enemy: Array[Unit]=[]
var target_mine: Building
var lens: Camera3D
var cut_filter: Array=[]
var language:="fr"
var director: Control
var faction_fleet: Array[Dictionary]=[]

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	var args:=OS.get_cmdline_user_args()
	film="--film" in args
	only_hud="--hud-only" in args
	language="en" if "--lang=en" in args else "fr"
	for arg in args:
		if arg.begins_with("--shots="):
			cut_filter=Array(arg.trim_prefix("--shots=").split(","))
	for folder in ["", "fr","en","sfx"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER+folder))
	if film and not only_hud:
		for sound:String in SOUND:
			var sample:=Audio._synth(sound)
			check(sample!=null and sample.save_to_wav(FOLDER+"sfx/"+sound+".wav")==OK,"synth "+sound)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	seed(74096)
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG]=true
	GameState.flags[GalaxyCampaign.PROLOGUE]="watch"
	w=World.new()
	w.with_ui=true
	w.enable_ai=false
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true
	w.get_node("Arrival").hide()
	w.with_ui=false
	lens=w.cam.camera
	pc=w.controller
	pc.set_process(false)
	director=w.hud.tour
	w.hud.root.hide()
	w.hud.alerts_box.hide()
	w.hud.subtitle.hide()
	for a in w.artifacts:
		if is_instance_valid(a.beam): a.beam.hide()
	for i in SHOT.size()-1:
		var spec: Array=SHOT[i]
		var key: String=spec[2]
		var n:=roundi((float(SHOT[i+1][0])-float(spec[0]))*24.)
		var take:=not only_hud or key in HUD_SHOTS
		if not cut_filter.is_empty(): take=key in cut_filter
		w.set_active_zone(spec[1])
		view=w.active_zone
		view.reveal_all=true
		view.update_fog(true)
		_setup(key)
		_hide_labels()
		view._apply_visibility()
		_lens(key,0.)
		for j in (6 if take else 1):
			await get_tree().process_frame
		for f in n:
			var u:=float(f)/float(n-1)
			_advance(key,f,u)
			_lens(key,lerpf(u,smoothstep(0.,1.,u),.35))
			var preview:=f in [roundi(n*.18),roundi(n*.5),roundi(n*.85)]
			if take and (film or preview):
				await RenderingServer.frame_post_draw
				var name:=("%04d"%frame) if film else ("test_%02d_%d"%[i,roundi(n*u)])
				var file:=FOLDER+language+"/"+name+".jpg"
				var image:=get_viewport().get_texture().get_image()
				if frame==0: print("Resolution ",image.get_size())
				check(image.save_jpg(file,.973)==OK,file)
			elif f%6==0: await get_tree().process_frame
			frame+=1
		print("RUSH ",i," ",key," ",frame,"/1440 ",Time.get_time_string_from_system())
		if only_hud and i==9: break
		if not cut_filter.is_empty() and cut_filter.back()==key: break
	if not only_hud and cut_filter.is_empty(): check(frame==1440,"frame budget")
	w.queue_free()
	await get_tree().process_frame
	print("Rushes ",checks," checks, ",failures," errors")
	get_tree().quit(1 if failures else 0)

func _hide_labels() -> void:
	for label:Label3D in view.find_children("*","Label3D",true,false):
		if label.billboard!=BaseMaterial3D.BILLBOARD_DISABLED or label.text=="AVANT-POSTE": label.layers=0

func _group(center: Vector3, count: int, columns: int, width:float, foe:=false) -> Array[Unit]:
	var result: Array[Unit]=[]
	var roster:=["jaffa","jaffa","serpent","jaffa","horus_guard"] if foe else ["rifleman","heavy","rifleman","free_jaffa","missile","rifleman","free_jaffa","heavy"]
	for i in count:
		var pos:=center+Vector3((i%columns-(columns-1.)*.5)*width,0.,floori(i/float(columns))*width*(1. if foe else -1.))
		var soldier:=w.spawn_unit(roster[i%roster.size()],"goauld" if foe else "tauri",view,pos)
		soldier.stance=Unit.STANCE_HOLD_FIRE
		soldier.heading=PI if foe else 0.
		result.append(soldier)
	return result

func _setup(key: String) -> void:
	var gate:=view.gate
	match key:
		"open":
			GameState.time=2.
			GalaxyCampaign._tick_prologue(w)
			gate.tick(4.3)
			GameState.time+=4.3
			_track(view.gate_pos+Vector3(0,4.45,1.2),Vector3(-5,3,15.6),Vector3(0,1.6,21.5))
		"intrusion":
			GalaxyCampaign._tick_prologue(w)
			_track(view.gate_pos+Vector3(0,3.8,4.5),Vector3(3.5,5.,20),Vector3(-1.5,1.6,13.7))
		"defense":
			_track(view.gate_pos+Vector3(0,1.,10.),Vector3(-7,23,29),Vector3(2,20,27))
		"hq":
			for u: Unit in view.units.duplicate():
				if u.faction=="goauld": u.die(null)
			GalaxyCampaign._tick_prologue(w)
			director.start()
			director.set_process(false)
			director.hide()
			director.jump("control")
			site=director.feet
		"build":
			GalaxyCampaign._tick_prologue(w)
			director.finish()
			w.cam.override_active=true
			pc.set_process(false)
			w.hud.root.hide()
			w.orion.tick()
			var slots:=["barracks","research_lab","quarters","infirmary","armory","naq_generator"]
			for i in slots.size():
				var p:=Vector3((i%3-1)*24,0,-80+20*floori(i/3.))
				var c:=w.find_site(slots[i],"tauri",view,p,true)
				if c.x<0 or view.cell_center(c).distance_to(p)>9.: continue
				var b:=w.place_building(slots[i],"tauri",view,c,i==2)
				if b.built: continue
				builders.append(b)
				for j in 2:
					var worker:=w.spawn_unit("engineer","tauri",view,b.position+Vector3(j*2.3-1.2,0,b.radius+1.))
					worker.order_build(b)
			check(builders.size()>=3,"worksites")
			_track(Vector3(0,2.,-70.),Vector3(7,47,51),Vector3(-3,35,38))
		"sg1":
			heroes=w.orion.available()
			check(heroes.size()==4,"full SG-1")
			site=view.gate_pos+Vector3(0,0,10)
			gate.begin_dial("abydos","tauri")
			gate.tick(5.55)
			gate.tick(1.1)
			for j in 32: gate.tick(DT)
			for u in view.ent_root.get_children():
				if u is Unit and not u.alive: u.hide()
			for i in heroes.size():
				var hero:=heroes[i]
				hero.position=view.snap(site+Vector3((i-1.5)*1.6,0,1.))
				hero.order_move(site+Vector3((i-1.5)*1.5,0,-8.))
			_track(site+Vector3(0,2.,-2.),Vector3(-8,1.4,4.),Vector3(-2,2.3,11.))
		"atlas":
			for id:String in DataDB.planet_order:
				GameState.discover(id,GameState.STAGE_SCOUTED,"",false)
			w.hud.root.show()
			w.hud.galaxy.open()
			w.hud.galaxy.selected="abydos"
			w.hud.galaxy.flash_planet("abydos")
			w.hud.galaxy._refresh()
		"arrival":
			w.hud.galaxy.scale=Vector2.ONE
			w.hud.galaxy.close()
			w.hud.root.hide()
			gate.begin_incoming("earth","tauri")
			gate.tick(5.55)
			gate.tick(1.1)
			for u in heroes:
				check(u.alive,"SG-1 ready")
				if u.alive: w.zones.earth.gate.enter(u)
			_track(view.gate_pos+Vector3(0,2.7,5.),Vector3(-4,4,23),Vector3(5,1.9,15))
		"allies":
			GameState.flags["accord_cimmeria"]=true
			var r: Dictionary=w.trade.routes.cimmeria
			for j in 2400:
				w.trade.tick(.1)
				if r.paid>=3 and r.pos.distance_to(view.snap(view.poi.bridge))<4.: break
			var a:=view.footprint_center(r.plots[0],Vector2i(2,2))
			var b:=view.footprint_center(r.plots[1],Vector2i(2,2))
			site=a.lerp(b,.5)
			var team:=_group(site+Vector3(8,0,5),3,2,1.7)
			for j in team.size(): team[j].order_move(site+Vector3(.25+j,0,4.-j*.55))
			_track(site+Vector3.UP*1.95,Vector3(10,9,19),Vector3(5,4.2,13.5))
		"orders":
			site=view.snap(view.poi.fob)
			var base:=w.place_near("fob","tauri",view,site,true,true)
			if base: site=base.position
			w.place_near("barracks","tauri",view,site+Vector3(14,0,-6),true,true)
			w.place_near("quarters","tauri",view,site+Vector3(-13,0,-5),true,true)
			w.place_near("naq_mine","tauri",view,view.poi.naq1,true,true)
			formations=_group(site+Vector3(-6.,0,15),24,6,2.4)
			pc.select(formations)
			pc.formation=Formation.Shape.LINE
			GameState.factions.tauri.pop_cap=70
			GameState.factions.tauri.res.naquadah=440.
			w.with_ui=true
			view.gate.begin_close()
			w.hud.root.show()
			w.hud._refresh()
			w.cam.focus=site+Vector3(0,0,6)
			w.cam.yaw=0.
		"convoy":
			w.with_ui=false
			w.hud.root.hide()
			pc.select([])
			pc.marker.hide()
			if pc._slot_markers: pc._slot_markers.hide()
			for j in 750:
				GameState.time+=.1
				view.tick(.1,true)
				w.freight.tick(.1)
				if w.freight.active(view.id) and w.freight.target(view.id).distance_to(w.freight.rendezvous(view.id))<5.5: break
			site=w.freight.target(view.id)
			check(w.freight.active(view.id),"convoy")
			_track(site+Vector3(0,2.8,0),Vector3(9,6.5,15),Vector3(5.5,3.8,12.5))
		"capture":
			site=w.freight.target(view.id)
			var team:=_group(site+Vector3(-1,0,15),7,4,2.55)
			for u in team: u.stance=Unit.STANCE_AGGRESSIVE
			view.rebuild_hash()
			view.update_fog(true)
			check(w.freight.intercept(view.id,team)=="","capture order")
			_track(site+Vector3(0,.9,7),Vector3(9,22,9),Vector3(6,17,3))
		"sabotage":
			target_mine=w.freight._mine(view)
			site=target_mine.position
			var team:=_group(site+Vector3(-1,0,15),7,4,2.45)
			for u in team:
				u.stance=Unit.STANCE_AGGRESSIVE
				u.order_attack(target_mine)
			target_mine.hp=target_mine.max_hp*.57
			pc.select(team)
			_track(site+Vector3(0,1.5,6),Vector3(14,23,28),Vector3(8.,20.,25.))
		"collapse":
			pc.select([])
			_track(site+Vector3(0,2.25,0),Vector3(-13,10.5,18),Vector3(-7,9,15))
		"sos":
			site=view.snap(view.poi.village)
			_track(site+Vector3.UP*3.,Vector3(7,22,31),Vector3(-3,16,25))
		"threat":
			site=view.gate_pos+Vector3(0,4.,5)
			faction_fleet=[w.orbital.spawn_ship("hatak","goauld",view.id),w.orbital.spawn_ship("hatak","goauld",view.id)]
			w.orbital.set_process(false)
			w.cam.dist=68.
			_track(site,Vector3(13,33,49),Vector3(-5,22,39))
		"fight":
			for ship in w.orbital._views.values(): ship.hide()
			site=view.snap(Vector3(-50,0,44))
			enemy=_group(site+Vector3(8,0,1),10,4,2.,true)
			evac=_group(site+Vector3(-8,0,-1),10,4,2.)
			for j in enemy.size():
				evac[j].order_attack(enemy[j])
				enemy[j].order_attack(evac[j])
			_track(site+Vector3(0,1.1,0),Vector3(9,24,25),Vector3(-5,16,21))
		"troops":
			site=view.snap(view.poi.bridge)
			group=_group(site+Vector3(0,0,-3.),28,4,2.35)
			pc.select(group)
			pc.formation=Formation.Shape.COLUMN
			pc._order_move(site+Vector3.BACK*35.,false,false)
			pc.select([])
			pc.marker.hide()
			if pc._slot_markers: pc._slot_markers.hide()
			_track(site,Vector3(11,13,23),Vector3(5,5.4,17))
		"battle":
			enemy=_group(site+Vector3(0,0,13.),22,5,2.15,true)
			for j in enemy.size():
				enemy[j].stance=Unit.STANCE_AGGRESSIVE
				enemy[j].order_attack(group[j])
			for j in group.size():
				var u:=group[j] as Unit
				u.stance=Unit.STANCE_AGGRESSIVE
				u.order_attack(enemy[j%enemy.size()])
			pc.select(group)
			_track(site+Vector3(0,.7,10.),Vector3(24.,36.,25.),Vector3(31.,28.,13.))
		"front":
			pc.select([])
			_track(site+Vector3(0,1.45,11.),Vector3(12.,7.,-15.),Vector3(5.,4.,-15.))
		"orbit":
			w.cam.dist=67.
			w.orbital.spawn_ship("prometheus","tauri","abydos")
			hostile=w.orbital.spawn_ship("hatak","goauld","abydos")
			w.orbital.spawn_ship("prometheus","tauri","abydos")
			_track(view.gate_pos+Vector3(0,4.,4.),Vector3(-6.,36.,35.),Vector3(5.,29.,30.))
		"gate":
			for ship in w.orbital._views.values(): ship.hide()
			gate.begin_incoming("earth","tauri")
			gate.tick(4.32)
			_track(view.gate_pos+Vector3(0,4.45,0),Vector3(-7.,3.,24),Vector3(0.,1.,14))
		"endcard":
			_track(view.gate_pos+Vector3(0,4.45,0),Vector3(0.,1.,14),Vector3(0,.2,8))

func _advance(key:String,f:int,u:float) -> void:
	GameState.time+=DT
	match key:
		"hq":
			view.gate.tick(DT)
			return
		"build":
			for j in builders.size():
				var b:=builders[j]
				if f>=j*7 and not b.built: b.add_work(b.build_time/49.)
		"orders":
			if f==15: pc._order_move(site+Vector3(13,0,14),false,false)
		"collapse":
			if f==5 and is_instance_valid(target_mine) and target_mine.alive:
				target_mine.take_damage(target_mine.max_hp*2.,null)
				FX.explosion(view,site+Vector3.UP*1.65,4.1)
		"orbit":
			if f==40:
				hostile.hp=1.
				FX.explosion(view,w.orbital._views[hostile.uid].position,5.5)
			if f in [4,12,18,24,29,35]: w.orbital._battle_fx()
			w.orbital.tick(DT)
		"threat","fight":
			w.orbital.tick(DT)
		"convoy","capture","sabotage","collapse":
			w.freight.tick(DT)
		"allies":
			w.trade.tick(DT)
	view.tick(DT,false)
	if key=="defense" and f%2==0:
		GameState.time+=DT
		view.tick(DT,false)
	if key=="capture" and f%3==0:
		w.freight.tick(DT)
		view.tick(DT,false)

func _lens(key:String,u:float) -> void:
	match key:
		"hq":
			director.feet=site+Vector3(-2.1+u*2.5,0,.0)
			director.heading=.195-u*.284
			director.pitch=.013+u*.062
			director._sync_camera()
		"atlas":
			# Preserve the entire strategic view, including both the heading and the orders bar.
			w.hud.galaxy.scale=Vector2.ONE
		"orders":
			w.orbital.set_process(false)
			w.cam.dist=68.-u*7.
			w.cam._apply()
		"convoy":
			aim=w.freight.target("chulak")+Vector3(1.,2.95,0)
			_pose(2,u)
		"troops": _pose(5,u)
		"threat","orbit":
			_pose(2,u)
			var index:=0
			for s:Dictionary in w.orbital.ships_over(view.id):
				var model: Node3D=w.orbital._views[s.uid]
				var point:=Vector2.ZERO
				var scale_factor:float
				if key=="threat":
					point=[Vector2(.32-.06*u,.44-.11*u),Vector2(.86-.18*u,.32+.04*u)][index]
					scale_factor=.135 if index==0 else .215
				else:
					if s.faction=="goauld":
						point=Vector2(.78-.06*u,.39+.07*u)
						scale_factor=.215
					elif index==0:
						point=Vector2(.21+.09*u,.63-.14*u)
						scale_factor=.21
					else:
						point=Vector2(.33+.14*u,.23+.04*u)
						scale_factor=.145
				model.global_position=lens.project_position(point*get_viewport().get_visible_rect().size,33.)
				model.scale=Vector3.ONE*scale_factor
				model.rotation=Vector3(0.,(.85+u*.6 if s.faction=="tauri" else -1.95+u*.35),.08)
				index+=1
		_: _pose(2,u)
	if key in ["intrusion","hq","sg1","convoy","front","orbit","gate","endcard"]:
		for u0: Unit in view.units:
			if u0._bar: u0._bar.hide()
