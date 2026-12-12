extends "res://tests/echoes.gd"
## Actual outbound probes, walking objectives, two treaties and older save migration.
const Frontier:=preload("res://scripts/campaign/frontier.gd")

func _run() -> void:
	if not GameState.headless:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1600,900))
	start()
	check(DataDB.planet_order.size()==12,"twelve gate worlds")
	for id: String in Frontier.WORLDS:
		var z: PlanetZone=w.zones[id]
		check(z.gate!=null and not z.resources.is_empty() and GameState.stage(id)==0,id+" fresh map")
		for key: String in ["village","beacon","naq1","naq2","fob"]:
			check(z.poi.has(key) and route(id,z.poi[key]),id+" route to "+key)
	if GameState.headless:
		_campaign()
	else:
		await _atlas()
	print("Frontier ",checks," checks / ",errors," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if errors else 0)

func _probe(id: String) -> Unit:
	var err:=w.send_malp("earth",id)
	check(err.is_empty(),"probe dispatched to "+id+" "+err)
	for i in 480:
		w.sim_tick(.1)
		if GameState.stage(id)>=GameState.STAGE_SCOUTED:
			for u: Unit in w.zones[id].units:
				if u.probe and u.alive and u.faction=="tauri" and not u.in_transit:
					check(true,"probe arrived at "+id)
					return u
	check(false,"probe arrival timeout "+id)
	return null

func _walk(u: Unit,point: String) -> void:
	var p: Vector3=u.zone.poi[point]
	u.order_move(p)
	for i in 1400:
		if u.flat_dist(p)<9.5:
			break
		w.sim_tick(.1)
	run_for(1.3)
	check(u.alive and u.flat_dist(p)<=10.,u.zone.id+" reached "+point+" on foot ("+str(u.flat_dist(p))+")")

func _campaign() -> void:
	check(not w.can_dial("earth","edora","tauri").is_empty(),"Edora initially hidden")
	if _probe("abydos")==null: return
	check(GameState.stage("edora")==GameState.STAGE_KNOWN,"Abydos grants Edora address")
	for i in 200:
		if not w.zones.earth.gate.is_busy(): break
		w.sim_tick(.1)
	var snapshot:=SaveGame.capture(w)
	var probe:=_probe("edora")
	if probe==null: return
	var ed: PlanetZone=w.zones.edora
	var kh: PlanetZone=w.zones.kheb
	var la: PlanetZone=w.zones.langara
	check(Frontier.lead(ed).get("target")==ed.poi.beacon,"crater lead")
	check(not w.sign_accord("edora").is_empty(),"MALP cannot sign")
	_walk(probe,"beacon")
	check(GameState.flags.has(Frontier.METEOR) and GameState.stage("kheb")==1 and GameState.stage("langara")==0,"crater grants Kheb alone")
	var farmer:=visit("edora","engineer",ed.gate_pos+ed.gate_dir*13.)
	_walk(farmer,"village")
	check(w.sign_accord("edora").is_empty() and GameState.accord_active("edora"),"harvest pact")
	check(GameState.stage("langara")==1 and not w.sign_accord("edora").is_empty(),"Langara address and no duplicate reward")
	var before:=GameState.res("tauri","naquadah")
	run_for(60.)
	check(is_equal_approx(GameState.res("tauri","naquadah")-before,12.),"Edora pays 12 naquadah in 60 seconds")
	visit("kheb","malp",kh.poi.beacon)
	var pilgrim:=visit("kheb","engineer",kh.poi.village)
	run_for(1.5)
	check(not GameState.flags.has(Frontier.LIGHT) and not GameState.flags.has(Frontier.TEMPLE),"probe cannot light lantern and temple gated")
	_walk(pilgrim,"beacon")
	check(GameState.flags.has(Frontier.LIGHT) and Frontier.lead(kh).get("target")==kh.poi.village,"lantern points to temple")
	_walk(pilgrim,"village")
	check(GameState.flags.has(Frontier.TEMPLE) and not kh.fog_exp.has(0) and not kh.reveal_all,"archive charts terrain without permanent vision")
	check(kh.is_visible_at(kh.poi.naq1) and kh.is_visible_at(kh.poi.naq2),"two deposits revealed")
	visit("langara","rifleman",la.poi.beacon)
	run_for(1.5)
	check(not GameState.flags.has(Frontier.POWER) and not w.sign_accord("langara").is_empty(),"station closed and soldier cannot restore power")
	var worker:=visit("langara","engineer",la.gate_pos+la.gate_dir*13.)
	_walk(worker,"beacon")
	check(GameState.flags.has(Frontier.POWER) and not w.sign_accord("langara").is_empty(),"engineer restores power, envoy still needed")
	_walk(worker,"village")
	var speed:=GameState.research_speed("tauri")
	check(w.sign_accord("langara").is_empty() and GameState.accord_active("langara"),"station pact")
	check(is_equal_approx(GameState.research_speed("tauri"),speed+.1),"research bonus")
	restore(SaveGame.capture(w))
	check(GameState.has_accord("edora") and GameState.has_accord("langara") and GameState.flags.has(Frontier.POWER),"agreements and power saved")
	check(GameState.flags.has(Frontier.METEOR) and GameState.flags.has(Frontier.TEMPLE) and not w.zones.kheb.fog_exp.has(0),"tablet and chart restored")
	var old:=snapshot.duplicate(true)
	for id: String in Frontier.WORLDS:
		old.gs.planets.erase(id)
		old.zones.erase(id)
		old.ai.p.known.erase(id)
		old.ai.p.fail_mult.erase(id)
	restore(old)
	var migrated:=SaveGame.capture(w)
	for id: String in Frontier.WORLDS:
		check(GameState.planets.has(id) and w.ai.known.has(id) and w.ai.fail_mult.has(id),id+" defaults restored")
		check(not migrated.zones[id].res.is_empty() and migrated.zones[id].res==snapshot.zones[id].res,id+" fresh resources intact")
	check(GameState.stage("abydos")>=2 and GameState.stage("edora")==1 and GameState.stage("kheb")==0 and GameState.stage("langara")==0,"pre-update save unlocks Edora only")

func _atlas() -> void:
	for id: String in DataDB.planet_order:
		GameState.discover(id,GameState.STAGE_SCOUTED,"",false)
	w.hud.toggle_galaxy()
	var atlas: GalaxyMap=w.hud.galaxy
	atlas.selected="edora"
	atlas._refresh()
	await shot("frontier_atlas")
	for id: String in DataDB.planet_order:
		var globe: Control=atlas._body_nodes[id]
		check(globe.is_visible_in_tree() and atlas._chart().encloses(globe.get_rect()) and atlas._planet_at(atlas._pos(id))==id,"visible selectable "+id)
	atlas.close()
	var dial: DialDialog=w.hud.dial
	dial.open("Composer depuis la Terre",Callable())
	await shot("frontier_dial")
	check(dial.list.get_child_count()==11,"11 outbound destinations")
	var expected:=DataDB.planet_order.duplicate()
	expected.erase("earth")
	for b: Button in dial.list.get_children():
		var label: String=b.get_child(0).get_child(0).get_child(0).text
		var glyphs: Array=b.get_child(0).get_child(1).glyphs
		var id: String=DataDB.planet_order[dial.list.get_children().find(b)+1]
		var target: Array=DataDB.planets[id].address.duplicate()
		target.append(1)
		check(not b.disabled and label==UiTheme.world_name(id).to_upper() and glyphs==target,"active glyph row "+id)
		expected.erase(id)
	dial.destinations.scroll_vertical=9999
	await shot("frontier_dial_end")
	var last: Control=dial.list.get_child(-1)
	check(expected.is_empty() and last.get_global_rect().end.y<=dial.destinations.get_global_rect().end.y+1.,"last destination reachable")
