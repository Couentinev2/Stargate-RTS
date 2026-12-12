extends Node
## Run with --headless res://tests/rivalry.tscn or omit --headless to capture the mine.
var w: World
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _expect(ok: bool, note: String) -> void:
	print("PASS " if ok else "FAIL ",note)
	if not ok:
		failures += 1

func _setup(snapshot: Dictionary={}) -> void:
	GameState.headless = DisplayServer.get_name()=="headless"
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags[GalaxyCampaign.PROLOGUE] = "done"
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	w.load_data = snapshot
	add_child(w)
	w.set_process(false)

func _advance(seconds: int) -> void:
	for i in seconds*8:
		w.sim_tick(.125)

func _run() -> void:
	_setup()
	var sites: Dictionary = w.rivalry._sites
	_expect(sites.size()==4,"four contested mining sites")
	for id: String in sites:
		var z: PlanetZone = w.zones[id]
		var post: Vector3 = w.rivalry.target(id)
		print(id," ",post," dist ",z.snap(z.poi.crossing_mine).distance_to(post))
		_expect(sites[id].units.size()==2 and z.snap(z.poi.crossing_mine).distance_to(post)>7.,id+" clearance and guard")
		_expect(w.rivalry.report(id).is_empty(),id+" undiscovered")
		GameState.discover(id,GameState.STAGE_EXPLORED)
		_expect(not w.rivalry.report(id).is_empty(),id+" identified")
	if not w.headless:
		await _screenshot()
	elif sites.size()==4:
		await _verify()
	print("RIVALRY failures ",failures)
	get_tree().quit(1 if failures else 0)

func _screenshot() -> void:
	var id := "abydos"
	w.set_active_zone(id)
	var z: PlanetZone = w.zones[id]
	z.reveal_all = true
	z.update_fog(true)
	z._apply_visibility()
	var p: Vector3 = z.global_position+w.rivalry.target(id)
	w.cam.override_active = true
	var c := w.cam.camera
	c.global_position = p+Vector3(10,14,22)
	c.look_at(p+Vector3.UP*2.3)
	w.rivalry.tick(.01)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://qa/screenshots/rival_mine.jpg",.94)

func _verify() -> void:
	var sites: Dictionary = w.rivalry._sites
	var z: PlanetZone = w.zones.abydos
	var p: Vector3 = w.rivalry.target("abydos")
	var probe := w.spawn_unit("malp","tauri",z,p)
	var before := probe.hp
	# Hold a two-person garrison for the later recruitment test.
	sites.tollan.delay = 300
	_advance(48)
	_expect(sites.abydos.disputed and sites.abydos.units.size()>2,"rivals clash on neutral territory")
	_expect(probe.hp==before and not sites.abydos.engaged and w.rivalry.hostile_guards(z)==0,"no aggression or occupation triggered by a probe")
	_advance(50)
	_expect(sites.abydos.holder=="apophis" and sites.chulak.holder=="heruur","AI occupations appear across planets")
	var scout := w.spawn_unit("rifleman","tauri",z,p)
	_advance(1)
	_expect(sites.abydos.disputed and w.rivalry.hostile_guards(z)>0,"a ground unit provokes defenders")
	scout.die(null)
	_advance(2)
	_expect(w.rivalry.hostile_guards(z)==0,"defenders remain local")
	sites.tollan.delay = 1
	sites.tollan.round = 2
	_advance(1)
	_expect(sites.tollan.up,"spontaneous rebellion after repeated fighting")
	w.rivalry.aid_rebels("chulak")
	var insurgents: Dictionary = sites.chulak.units.duplicate()
	w.rivalry.aid_rebels("chulak")
	_expect(sites.chulak.up and sites.chulak.units==insurgents and insurgents.values().count("rebels")==2,"only one aided uprising")
	z = w.zones.tollan
	p = w.rivalry.target("tollan")
	_advance(19)
	_expect(sites.tollan.holder=="rebels","free Jaffa secure the mine")
	var player := w.spawn_unit("rifleman","tauri",z,p)
	player.stance = Unit.STANCE_HOLD_FIRE
	_advance(6)
	_expect(sites.tollan.held==6 and sites.tollan.holder=="rebels","six seconds is not a capture")
	player.position = z.gate_pos
	_advance(1)
	_expect(sites.tollan.held==0,"retreat resets capture")
	player.position = p
	_advance(6)
	var snapshot := SaveGame.capture(w)
	var state := w.rivalry.save()
	w.queue_free()
	await get_tree().process_frame
	_setup(snapshot)
	sites = w.rivalry._sites
	z = w.zones.tollan
	_expect(w.rivalry.save()==state and sites.tollan.held==6,"save restores progress and unit roster")
	_advance(6)
	_expect(sites.tollan.holder=="tauri" and sites.tollan.units.is_empty(),"rebels join after 12 s")
	var recruits := 0
	for u: Unit in z.units:
		if u.faction=="tauri" and u.type_id=="free_jaffa":
			recruits += 1
	_expect(recruits==2,"two playable recruits")
	var balance := GameState.res("tauri","naquadah")
	var deposit := z.res_amount_near(z.poi.crossing_mine,"naquadah",10.)
	w.rivalry.tick(60.)
	_expect(GameState.res("tauri","naquadah")-balance==18.,"+18 naquadah per minute while held")
	_expect(z.res_amount_near(z.poi.crossing_mine,"naquadah",10.)==deposit-18.,"income consumes ore")
	w.orbital.ships.append({"state":"orbit","loc":Orbital.orbit_of("tollan"),"hp":1.,"faction":"goauld"})
	w.rivalry.tick(30.)
	_expect(sites.tollan.taken==18. and "blocus" in w.rivalry.report("tollan"),"orbital blockade halts deliveries")
	w.orbital.ships.pop_back()
	for u: Unit in z.units:
		if u.faction=="tauri":
			u.position = z.gate_pos
	z.rebuild_hash()
	w.rivalry.tick(10.)
	_expect(not sites.tollan.active and sites.tollan.taken==18.,"no deliveries if abandoned")
	w.rivalry.aid_rebels("tollan")
	w.rivalry.aid_rebels("tollan")
	_expect(GameState.factions.tauri.stats.get("recruited",0)==3,"one late-aid volunteer and two recruits counted")
	for ore: ResourceNode in z.resources.duplicate():
		if ore.kind=="naquadah" and ore.position.distance_to(z.snap(z.poi.crossing_mine))<=10.:
			ore.deplete()
	sites.tollan.delay = 1
	w.rivalry.tick(2.)
	_expect(sites.tollan.exhausted and sites.tollan.units.is_empty(),"ordinary mining also ends the feud")
	snapshot = SaveGame.capture(w)
	snapshot.erase("rivalry")
	snapshot.gs.flags.erase(World.LIVING)
	w.queue_free()
	await get_tree().process_frame
	_setup(snapshot)
	_expect(w.rivalry.save().is_empty(),"campaigns predating the update have no rivalry")
