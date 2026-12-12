extends Node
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
	if is_instance_valid(w): w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags[GalaxyCampaign.PROLOGUE] = "done"
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	w.load_data = data
	add_child(w)
	w.set_process(false)

func _test() -> void:
	_new()
	w.freight.tick(.1)
	_check(w.freight.save().is_empty(),"hidden until first reconnaissance")
	var pop := int(GameState.factions.goauld.pop)
	for id: String in w.freight.WORLDS:
		GameState.discover(id,GameState.STAGE_SCOUTED)
	w.freight.tick(.1)
	for id: String in w.freight.WORLDS:
		var z: PlanetZone = w.zones[id]
		_check(w.freight.active(id),id+" convoy started")
		if not w.freight.active(id):
			print(id," owner ",GameState.owner_of(id)," mine ",w.freight._mine(z)," command ",z.has_command("goauld"))
			continue
		var r: Dictionary = w.freight.save()[id]
		print(id," from ",r.path[0]," to ",r.path[-1]," gate ",z.gate_pos," nodes ",r.path.size()," guards ",r.guards)
		_check(r.path[-1].distance_to(w.freight.rendezvous(id))<7.,id+" rendezvous near the gate")
		_check(not w.freight.visible(id) and w.freight.intercept(id,[])!="",id+" no actions through fog")
		var clear := true
		for p: Vector3 in r.path:
			if z.pos_blocked(p): clear = false
		_check(clear,id+" road passable")
	_check(int(GameState.factions.goauld.pop)==pop,"guards do not consume population")
	if GameState.headless:
		_gameplay()
	else:
		await _pictures()
	print("FREIGHT ",checks-failures,"/",checks)
	get_tree().quit(int(failures>0))

# Simulate the real squads, fog and combat without other planetary income.
func _step() -> void:
	GameState.time += .1
	for id: String in w.freight.WORLDS:
		w.zones[id].tick(.1,true)
	w.freight.tick(.1)

func _pictures() -> void:
	var z: PlanetZone = w.zones.chulak
	w.set_active_zone(z.id)
	w.cam.override_active = true
	z.reveal_all = true
	z.update_fog(true)
	for i in 720:
		_step()
		if w.freight.target(z.id).distance_to(w.freight.rendezvous(z.id))<.3: break
	z._apply_visibility()
	var point := w.freight.target(z.id)
	print("Ship located ",point," guards ",w.freight.save()[z.id].guards)
	w.cam.focus = point
	w.cam.camera.global_position = z.global_position+point+Vector3(7.15,6.3,13.5)
	w.cam.camera.look_at(z.global_position+point+Vector3(1.,2.97,0.))
	for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1600,900,Image.INTERPOLATE_LANCZOS)
	img.save_jpg("res://qa/screenshots/freight.jpg",.96)

func _gameplay() -> void:
	var reached := {}
	var worst := 0.
	for i in 1150:
		_step()
		for id: String in w.freight.WORLDS:
			if not w.freight.active(id) or reached.has(id): continue
			var p := w.freight.target(id)
			for u: Unit in w.zones[id].units:
				if w.freight.is_escort(u): worst=maxf(worst,u.flat_dist(p))
			if p.distance_to(w.freight.rendezvous(id))<1.:
				reached[id]=i*.1
	print("Arrivals ",reached," max escort distance ",worst)
	_check(reached.size()==3,"all guards escort convoy to gate")
	_check(worst<12.,"escort stays close")
	_check(not w.freight.active("chulak"),"delivery departs")
	for i in 650: _step()
	_check(w.freight.active("chulak"),"new convoy after cooldown")
	var p := w.freight.target("chulak")
	var ids: Array = w.freight.save().chulak.guards
	_new(bytes_to_var(var_to_bytes(SaveGame.capture(w))))
	_check(p.is_equal_approx(w.freight.target("chulak")),"cargo restores on the road")
	_check(ids==w.freight.save().chulak.guards and ids.size()==2,"same two escorts")
	var z: PlanetZone = w.zones.chulak
	for i in 800:
		_step()
		if w.freight.target("chulak").distance_to(w.freight.rendezvous("chulak"))<1.: break
	p = w.freight.target("chulak")
	var troops: Array[Unit] = []
	for i in 4:
		var u := w.spawn_unit("rifleman","tauri",z,p+Vector3(-2.+1.65*i,0.,13.))
		u.phase_zone = z.id
		u.phase_until = GameState.time+22.
		troops.append(u)
	z.rebuild_hash()
	z.update_fog(false)
	_check(w.freight.visible(z.id),"recon sees wagon")
	_check(w.freight.intercept(z.id,[])!="","cannot order empty selection")
	_check(w.freight.intercept(z.id,troops)=="","interception order")
	_check(not w.phase.active(troops[0]),"interception reveals squad")
	var before := GameState.res("tauri","naquadah")
	for i in 400:
		_step()
		if w.freight.save().chulak.progress>=2.: break
	print("Recovery ",w.freight.save().chulak.progress," guards ",w.freight.save().chulak.guards)
	_check(w.freight.save().chulak.progress>=2.,"squad engages and reaches cargo")
	_check(GameState.res("tauri","naquadah")==before,"capture takes time")
	_new(bytes_to_var(var_to_bytes(SaveGame.capture(w))))
	for i in 50: _step()
	_check(GameState.res("tauri","naquadah")==before+75. and w.freight.captured("chulak")==1,"capture once")
	_new(bytes_to_var(var_to_bytes(SaveGame.capture(w))))
	for i in 50: _step()
	_check(GameState.res("tauri","naquadah")==before+75. and w.freight.captured("chulak")==1,"no second reward after load")

	# A phased team may follow, but cannot freeze or loot the shipment while hidden.
	for i in 85: w.freight.tick(1.)
	var id := "tollan"
	var area: PlanetZone = w.zones[id]
	if not w.freight.active(id):
		for i in 190:
			w.freight.tick(1.)
			if w.freight.active(id): break
	var freight := w.freight.target(id)
	var scout := w.spawn_unit("rifleman","tauri",area,freight)
	scout.phase_zone = id
	scout.phase_until = GameState.time+22.
	w.freight.tick(.6)
	_check(freight.distance_to(w.freight.target(id))>1.,"phased soldier does not halt shipment")
	for u: Unit in area.units.duplicate():
		if w.freight.is_escort(u): u.die(null)
	var engineer := w.spawn_unit("engineer","tauri",area,freight)
	w.freight.tick(7.)
	_check(w.freight.captured(id)==0 and w.freight.active(id),"phased scout and worker cannot seize")
	area.update_fog(false)
	_check(w.freight.intercept(id,[engineer])!="","worker not given combat orders")
	w.phase.break_phase(scout)
	w.freight.tick(5.9)
	_check(w.freight.captured(id)==0 and w.freight.report(id).contains("98"),"six whole seconds needed")
	scout.position += Vector3.RIGHT*15.
	w.freight.tick(.1)
	_check(w.freight.save()[id].progress==0.,"leaving resets capture")
	var mine := w.freight._mine(area)
	mine.die(null)
	w.freight.tick(.1)
	_check(not w.freight.active(id) and w.freight.captured(id)==0,"destroyed mine ends route with no payout")
	GameState.flags["freed_chulak"] = true
	w.freight.tick(.1)
	for i in 100: w.freight.tick(1.)
	_check(not w.freight.active("chulak") and not w.freight.active(id),"no replacement after liberation or mine destruction")
	_check(w.freight.captured("chulak")==1,"captured cargo count survives liberation")
