extends "res://tests/sgc_visit.gd"
## Six free sites, both corridors and actual HUD-assisted construction.

func _run() -> void:
	boot()
	GameState.flags.erase(GalaxyCampaign.PROLOGUE)
	w.sim_tick(.05)
	check(GalaxyCampaign.prologue_stage()=="watch","north available during first watch")
	var gate:=Vector3.ZERO
	for x: float in [-24.,0.,24.]:
		for depth: float in [-60.,-80.]:
			var p:=Vector3(x,0.,depth)
			var cell:=z.cell_of(p)
			check(connected(gate,p),"route to "+str(p))
			check(z.can_place(DataDB.buildings.barracks,cell,"tauri")=="" and z.area_explored(cell,Vector2i(4,4)),"barracks site "+str(p))
	for x: float in [-24.,24.]:
		check(z.line_clear(Vector3(x,0.,-1.),Vector3(x,0.,-51.)),str(x)+" open access")
		check(z.can_place(DataDB.buildings.quarters,z.cell_of(Vector3(x,0.,-33.)),"tauri")!="","corridor protected")
	check(z.can_place(DataDB.buildings.quarters,z.cell_of(EarthSectors.NORTH_CENTER),"tauri")!="","central aisle protected")
	if GameState.headless:
		for x: float in [-24.,24.]:
			var engineer: Unit=z.units[0 if x<0. else 4]
			var b:=w.place_building("quarters","tauri",z,z.cell_of(Vector3(x,0.,-60.)),false)
			engineer.order_build(b)
			check(_complete(b),str(x)+" quarters completed by a starting engineer")
		boot(bytes_to_var(var_to_bytes(SaveGame.capture(w))))
		check(w.count_buildings("tauri","quarters",true)>=2 and z.poi.has("north"),"new buildings restored")
	else:
		await _tour()
	print("Annex ",checks," checks / ",fails," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _complete(b: Building) -> bool:
	for i in 1000:
		z.tick(.08,GameState.headless)
		if b.built:
			return true
	return false

func _tour() -> void:
	var tour:=w.hud.tour as Tour
	var pc:=w.controller
	tour.north.pressed.emit()
	check(w.cam.focus.z< -48. and pc.menu=="build" and not pc.own_workers().is_empty(),"button opens building with an engineer selected")
	await shot("annex")
	await key(KEY_F12)
	check(w.cam.focus.z> -48.,"F12 returns to gate")
	await key(KEY_F12)
	check(w.cam.focus.z< -48.,"F12 shows north")
	pc.qa_mouse=true
	pc._mouse=w.cam.to_screen(Vector3(-24.,0.,-60.))
	pc.begin_place("barracks")
	check(pc.ghost_ok,"valid HUD placement "+pc.place_issue)
	var count:=z.buildings.size()
	pc._confirm_place(false)
	check(z.buildings.size()==count+1,"placed barracks via HUD")
	if z.buildings.size()>count:
		var b: Building=z.buildings.back()
		check(_complete(b),"engineer reaches north hall and completes barracks")
		await shot("annex_built")
	tour.start()
	tour.walk(Vector2(24.,0.))
	tour.walk(Vector2(0.,-33.))
	tour._sync_camera()
	await shot("annex_passage")
	tour.walk(Vector2(0.,-28.))
	check(tour.feet.z< -60. and tour._location()=="Aile nord","walk from gate to east bay")
	tour.jump("north")
	check(tour.clear_at(tour.feet),"north shortcut reaches an open aisle")
	await shot("annex_visit")
	tour.heading=0.
	tour.walk(Vector2(0.,-24.))
	check(tour.feet.z< -74.,"walk up the reserved cross aisle")
	tour.jump("gate")
	tour.walk(Vector2(-24.,0.))
	tour.walk(Vector2(0.,-51.))
	check(tour.feet.z< -51. and tour._location()=="Aile nord","west passage clear after construction")
	tour.finish()
