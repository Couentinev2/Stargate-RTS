extends Node
## Long-running trade simulation in isolation. Other planetary income must not
## hide a missing payment, so use the same trade tick, without the rest of World.
var w: World
var checks := 0
var failures := 0

func _ready() -> void:
	GameState.headless = DisplayServer.get_name()=="headless"
	_test.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",message)
		failures += 1

func _new(data: Dictionary = {}) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	w.load_data = data
	add_child(w)
	w.set_process(false)
	for z: PlanetZone in w.zone_list:
		# Hold random patrols at the palace so only the scripted threat below
		# can influence the expected trade ledger.
		if z.id=="chulak":
			for u: Unit in z.units:
				if u.faction == "goauld":
					u.position = z.snap(z.poi.palace)
		z.rebuild_hash()

func _sim(seconds: float) -> void:
	for i in roundi(10.*seconds):
		w.trade.tick(.1)

func _agreements() -> void:
	GameState.flags["abydos_allied"] = true
	GameState.flags["accord_cimmeria"] = true
	GameState.flags[GalaxyCampaign.RESISTANCE] = true

func _test() -> void:
	_new()
	if "--pictures" in OS.get_cmdline_user_args():
		await _pictures()
		get_tree().quit()
		return
	_check(w.trade.routes.size()==3 and w.trade.report("earth")=="","new campaign routes")
	var baseline := GameState.res("tauri","naquadah")
	_sim(61)
	for id: String in w.trade.routes:
		var r: Dictionary = w.trade.routes[id]
		print(id," ",r.pos," dock ",r.dock," plots ",r.plots," deliveries ",r.deliveries," speed ",r.speed)
		_check(r.plots.size()==2,id+" building sites")
		_check(r.deliveries==1 and r.paid==0 and r.pos==r.dock,id+" local trade")
	_check(GameState.res("tauri","naquadah")==baseline,"no income before an agreement")
	w.trade.relief("abydos")
	w.trade.relief("abydos")
	_check(w.trade.routes.abydos.level==1 and w.trade.routes.cimmeria.level==0,"aid advances a market")
	_agreements()
	_sim(22.)
	var p := w.trade.target("abydos")
	_check(p != w.trade.routes.abydos.dock and p!=w.trade.routes.abydos.origin,"caravan travelling")
	_check(GameState.res("tauri","naquadah")==baseline,"no payment in transit")
	var data: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(w)))
	_new(data)
	_check(w.trade.target("abydos").is_equal_approx(p),"restore ongoing trip")
	var r: Dictionary = w.trade.routes.abydos
	var z: PlanetZone = w.zones.abydos
	var pirate := w.spawn_unit("jaffa","goauld",z,r.pos)
	z.rebuild_hash()
	_sim(2.)
	var pause_at: Vector3 = r.pos
	_sim(5.)
	_check(r.delay>5 and r.pos==pause_at,"unescorted caravan threatened")
	w.spawn_unit("rifleman","tauri",z,r.pos)
	z.rebuild_hash()
	_sim(2.)
	_check(r.delay==0 and r.pos!=pause_at and r.escort,"escort releases caravan")
	pirate.die(null)
	z.rebuild_hash()
	var ship := w.orbital.spawn_ship("hatak","goauld","cimmeria")
	_sim(1.)
	var held := w.trade.target("cimmeria")
	_sim(41.)
	_check(w.trade.target("cimmeria")==held and w.trade.routes.cimmeria.earned==0,"orbital blockade")
	_check(r.paid==1 and r.earned==50,"one payment on arrival including the market bonus")
	ship.hp = 0.
	_sim(34.)
	_check(w.trade.routes.cimmeria.earned==15,"resumes after blockade")
	var raider := w.spawn_unit("jaffa","goauld",z,r.pos)
	z.rebuild_hash()
	_sim(28.)
	_check(r.losses==1 and r.earned==50,"cargo lost after grace period")
	raider.die(null)
	z.rebuild_hash()
	z.set_occ([z.cell_of(r.dock)],true)
	_sim(65.)
	_check(r.blocked and r.earned==50,"no phantom income at a sealed dock")
	z.set_occ([z.cell_of(r.dock)],false)
	_sim(730.)
	var total := 0
	for id: String in w.trade.routes:
		var route: Dictionary = w.trade.routes[id]
		total += int(route.earned)
		print(id," ",w.trade.report(id)," · ",route.paid," paid")
		_check(route.level==2 and route.stock==0,id+" expanded, finite bonus depleted")
		if id=="chulak":
			_check(route.earned==180 and route.paid==6,"finite resistance stock")
		else:
			_check(route.earned==60+route.paid*int(DataDB.planets[id].accord.trade),id+" no double payment")
	_check(GameState.res("tauri","naquadah")==baseline+total,"account matches deliveries")
	var saved: Dictionary = SaveGame.capture(w)
	_new(saved)
	_check(w.trade.routes.abydos.level==2 and w.trade.routes.chulak.stock==0,"growth and reserve saved")
	_check(GameState.res("tauri","naquadah")==baseline+total,"reload does not pay again")
	GameState.flags.erase("living_galaxy_v1")
	var legacy := preload("res://scripts/world/settlement_trade.gd").new()
	legacy.setup(w,{})
	legacy.tick(60.)
	_check(not legacy.delivers("abydos") and legacy.save().is_empty(),"legacy saves keep passive trade")
	print("TRADE ",checks-failures,"/",checks)
	get_tree().quit(int(failures>0))

func _snapshot(z: PlanetZone,point: Vector3,offset: Vector3,label: String) -> void:
	w.cam.focus = point
	w.cam.camera.global_position = z.global_position+point+offset
	w.cam.camera.look_at(z.global_position+point+Vector3.UP*1.8)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1040,585)
	img.save_jpg("res://qa/screenshots/trade_%s_%s.jpg" % [z.id,label],.95)

func _pictures() -> void:
	w.cam.override_active = true
	_agreements()
	_sim(211.)
	for id: String in w.trade.routes:
		w.set_active_zone(id)
		var z: PlanetZone = w.zones[id]
		z.reveal_all = true
		z.update_fog(true)
		var r: Dictionary = w.trade.routes[id]
		_sim(.8)
		await _snapshot(z,r.pos,Vector3(9,6,11),"convoy")
		var a := z.footprint_center(r.plots[0],Vector2i(2,2))
		var b := z.footprint_center(r.plots[1],Vector2i(2,2))
		if a.distance_to(b)>20.:
			await _snapshot(z,a,Vector3(6,7,11),"market")
			await _snapshot(z,b,Vector3(6,7,11),"house")
		else:
			await _snapshot(z,a.lerp(b,.5),Vector3(5,8,15),"market")
	print("TRADE pictures done")
