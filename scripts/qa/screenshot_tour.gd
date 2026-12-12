extends Node
## QA screenshot helper. `-- --screenshot-tour` runs the full tour into qa/screenshots/, `-- --shot=<zone|all>` grabs dev shots.

var main: Node
var single: String = ""
var w: World

func begin(m: Node, shot: String) -> void:
	main = m
	single = shot
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame

func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/screenshots"))
	img.save_jpg("res://qa/screenshots/%s.jpg" % name, 0.85)
	print("saved ", name)

func _cam(focus: Vector3, dist: float, yaw_deg: float = 0.0) -> void:
	var c: RtsCamera = w.cam
	c._t_focus = Vector3(focus.x, 0, focus.z)
	c._t_dist = dist
	c._t_yaw = deg_to_rad(yaw_deg)
	c.focus = c._t_focus
	c.dist = dist
	c.yaw = c._t_yaw

func _run() -> void:
	if single == "input":
		await _input_test()
	elif single == "units":
		await _units_test()
	elif single == "economy":
		await _economy_test()
	elif single == "artifacts":
		await _artifact_test()
	elif single == "ages":
		await _ages_test()
	elif single == "lines":
		await _lines_test()
	elif single == "edges":
		await _edges_test()
	elif single == "area51":
		await _area51_test()
	elif single == "ships":
		await _ships_test()
	elif single == "weather":
		await _weather_test()
	elif single == "ux":
		await _ux_test()
	elif single == "gallery":
		await _gallery()
	elif single == "worlds":
		await _worlds_shots()
	elif single == "tutorial":
		await _tutorial_shots()
	elif single == "mines":
		await _mines_test()
	elif single == "digs":
		await _digs_test()
	elif single == "video":
		await _video()
	elif single != "":
		await _dev()
	else:
		await _tour()
	get_tree().quit()

func _dev() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var list: Array = DataDB.planet_order if single == "all" else [single]
	for id: String in list:
		for z: PlanetZone in w.zone_list:
			z.reveal_all = true
		w.set_active_zone(id)
		await _wait(70)
		await _save("dev_%s" % id)
		_cam(w.active_zone.gate_pos + Vector3(0, 0, 6), 26.0)
		await _wait(50)
		await _save("dev_%s_close" % id)

## Close-up line-up of every infantry type: idle, walking, firing. `-- --shot=units`
func _units_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	for z: PlanetZone in w.zone_list:
		z.reveal_all = true
	w.set_active_zone("abydos")
	var z: PlanetZone = w.zones["abydos"]
	var c: Vector3 = z.gate_pos + z.gate_dir * 26.0
	var types: Array = ["engineer", "rifleman", "heavy", "missile", "militia", "slave", "jaffa", "serpent"]
	var us: Array = []
	for i: int in types.size():
		var t: String = types[i]
		var fac: String = "goauld" if t in ["slave", "jaffa", "serpent"] else "tauri"
		var u: Unit = w.spawn_unit(t, fac, z, c + Vector3(float(i) * 2.6 - 9.0, 0, 0))
		u.heading = 0.0
		u.stance = Unit.STANCE_HOLD_FIRE
		us.append(u)
	await _wait(30)
	_cam(c + Vector3(0, 0, 1.5), 15.0, 0.0)
	await _wait(40)
	await _save("dev_units_idle")
	_cam(c + Vector3(0, 0, 1.5), 15.0, 35.0)
	for u: Unit in us:
		if u.vis != null:
			u.vis.fire()
	await _wait(9)
	await _save("dev_units_fire")
	for u: Unit in us:
		u.order_move(u.position + Vector3(0, 0, 14))
	await _wait(25)
	var mid0: Vector3 = Vector3.ZERO
	for u: Unit in us:
		mid0 += u.position / float(us.size())
	_cam(mid0, 15.0, 90.0)
	await _wait(5)
	await _save("dev_units_run")
	for u: Unit in us:
		if u.vis != null:
			u.vis.set_tier(3)
	await _wait(40)
	var mid: Vector3 = Vector3.ZERO
	for u: Unit in us:
		mid += u.position / float(us.size())
	_cam(mid, 15.0, 180.0)
	await _wait(25)
	await _save("dev_units_tier3")

func _economy_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var e: PlanetZone = w.zones["earth"]
	e.reveal_all = true
	GameState.factions["tauri"]["res"] = {"supplies": 9000.0, "materials": 9000.0, "naquadah": 9000.0}
	GameState.factions["tauri"]["age"] = 3
	GameState.flags["research_naq_generator"] = true
	var spots: Dictionary = {"requisitions": Vector3(-14, 0, 14), "fabrication": Vector3(-14, 0, 4), "infirmary": Vector3(-6, 0, 18), "naq_generator": Vector3(6, 0, 18)}
	var bs: Array = []
	for t: String in spots:
		bs.append(w.place_near(t, "tauri", e, spots[t], true))
	(bs[0] as Building).level = 3
	BuildingVisuals.set_level((bs[0] as Building).vis, "requisitions", 3)
	(bs[1] as Building).level = 2
	BuildingVisuals.set_level((bs[1] as Building).vis, "fabrication", 2)
	for i: int in 3:
		var u: Unit = w.spawn_unit("engineer", "tauri", e, (bs[0] as Building).position + Vector3(3, 0, 4 + i))
		u.order_staff(bs[0])
	await _wait(120)
	_cam(Vector3(-8, 0, 12), 30.0, 20.0)
	await _wait(30)
	await _save("dev_econ_buildings")
	_cam(Vector3(0, 0, 0), 105.0, 0.0)
	await _wait(30)
	await _save("dev_econ_overview")
	EarthSectors.open_sector(w, "B")
	_cam(Vector3(44, 0, 0), 26.0, 90.0)
	await _secs(3.0)
	await _save("dev_econ_door_opening")
	await _secs(4.5)
	_cam(Vector3(64, 0, 0), 60.0, 90.0)
	await _wait(20)
	await _save("dev_econ_sector_b")

## Area 51 with every Tau'ri Age IV building. `-- --shot=area51`
func _area51_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	GameState.set_age("tauri", 4)
	var a: PlanetZone = w.zones["area51"]
	a.reveal_all = true
	w.place_near("naq_generator", "tauri", w.zones["earth"], w.zones["earth"].poi["command"] + Vector3(-20, 0, 10), true)
	w.place_near("research_complex", "tauri", a, a.poi["complex"], true)
	w.place_near("hangar", "tauri", a, Vector3(-20, 0, 40), true)
	w.place_near("shipyard", "tauri", a, a.poi["yard"], true)
	w.place_near("odb", "tauri", a, Vector3(-30, 0, -10), true)
	w.place_near("odb", "tauri", a, Vector3(10, 0, 20), true)
	for i: int in 6:
		w.spawn_unit("rifleman", "tauri", a, a.poi["pad"] + Vector3(float(i) * 2.0 - 5.0, 0, 8.0))
	w.set_active_zone("area51")
	await _wait(20)
	_cam(Vector3(-20, 0, 0), 95.0, 0.0)
	await _wait(60)
	await _save("dev_area51")
	_cam(a.poi["yard"] + Vector3(-10, 0, 0), 45.0, 30.0)
	await _wait(40)
	await _save("dev_area51_close")

## Weather on every location, plus the kawoosh at Abydos. `-- --shot=weather`
func _weather_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	for id: String in DataDB.zone_ids:
		var z: PlanetZone = w.zones[id]
		z.reveal_all = true
		w.set_active_zone(id)
		var f: Vector3 = z.gate_pos + Vector3(0, 0, 22) if z.gate != null else z.poi["pad"] + Vector3(0, 0, 10)
		_cam(f, 40.0, 20.0)
		await _secs(3.0)
		await _save("dev_weather_%s" % id)
	w.set_active_zone("abydos")
	var g: Stargate = w.zones["abydos"].gate
	_cam(g.position + Vector3(4, 0, 12), 30.0, 35.0)
	w.dial("abydos", "earth", "tauri")
	while g.state != Stargate.ST_KAWOOSH:
		await _wait(1)
	await _secs(0.35)
	await _save("dev_kawoosh_a")
	await _secs(0.45)
	await _save("dev_kawoosh_b")
	await _secs(2.5)
	await _save("dev_horizon")

## Ships: Prometheus and Ha'tak in orbit, X-302 / Al'kesh / gliders, bombardment, rings. `-- --shot=ships`
func _ships_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var z: PlanetZone = w.zones["abydos"]
	z.reveal_all = true
	GameState.discover("abydos", GameState.STAGE_KNOWN)
	w.set_active_zone("abydos")
	var p: Dictionary = w.orbital.spawn_ship("prometheus", "tauri", "abydos")
	var h: Dictionary = w.orbital.spawn_ship("hatak", "goauld", "abydos")
	var base: Vector3 = z.gate_pos + Vector3(0, 0, 50)
	for i: int in 3:
		w.spawn_unit("x302", "tauri", z, base + Vector3(float(i) * 5.0, 0, 0))
		w.spawn_unit("alkesh", "goauld", z, base + Vector3(float(i) * 7.0 - 20.0, 0, -22))
	for i2: int in 6:
		w.spawn_unit("rifleman", "tauri", z, base + Vector3(float(i2 % 3) * 1.6 - 30.0, 0, 10.0 + float(i2 / 3) * 1.6))
	await _wait(30)
	_cam(base + Vector3(0, 0, -6), 60.0, 0.0)
	await _wait(40)
	await _save("dev_ships_air")
	# look up at the capital ships
	var c: RtsCamera = w.cam
	_cam(base + Vector3(0, 0, -40), 95.0, 180.0)
	await _wait(40)
	await _save("dev_ships_orbit")
	h["troops"] = []
	w.orbital.bombard(h, base + Vector3(-10, 0, 18))
	await _wait(100)
	_cam(base + Vector3(-10, 0, 10), 70.0, 0.0)
	await _wait(30)
	await _save("dev_ships_bombard")
	_cam(base + Vector3(-28, 0, 6), 34.0, 0.0)
	await _wait(10)
	w.orbital.ring_up(p, base + Vector3(-28, 0, 11))
	await _secs(0.55)
	await _save("dev_ships_rings")
	# hyperspace window as the Prometheus leaves, then the Ha'tak over Chulak
	_cam(base, 80.0, 0.0)
	await _wait(10)
	w.orbital.ships.erase(h)
	w.orbital.refresh_views()
	await _wait(5)
	w.orbital.hyperspace(p, "earth")
	await _secs(0.7)
	await _save("dev_ships_hyperspace")
	var hk: Dictionary = w.orbital.spawn_ship("hatak", "goauld", "chulak")
	var ch: PlanetZone = w.zones["chulak"]
	ch.reveal_all = true
	w.set_active_zone("chulak")
	_cam(ch.gate_pos + Vector3(0, 0, 30), 85.0, 0.0)
	await _secs(1.5)
	await _save("dev_ships_hatak_chulak")
	hk = hk
	c = c

## Map edges from inside the map looking out, at max zoom. `-- --shot=edges`
func _edges_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	for id: String in ["abydos", "chulak", "tollan", "heliopolis"]:
		var z: PlanetZone = w.zones[id]
		z.reveal_all = true
		w.set_active_zone(id)
		await _wait(20)
		_cam(Vector3(z.half - 12.0, 0, z.half - 12.0), 32.0, 225.0)
		await _wait(40)
		await _save("dev_edge_%s" % id)
	for id2: String in ["abydos", "chulak", "tollan", "heliopolis"]:
		var z2: PlanetZone = w.zones[id2]
		w.set_active_zone(id2)
		_cam(z2.poi["spire"] + Vector3(0, 0, 18), 60.0, 20.0)
		await _wait(40)
		await _save("dev_spire_%s" % id2)

func _lines_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var ab: PlanetZone = w.zones["abydos"]
	ab.reveal_all = true
	w.set_active_zone("abydos")
	var c: Vector3 = ab.gate_pos + ab.gate_dir * 40.0
	for id: String in ["rifle_2", "rifle_3", "heavy_2", "jaffa_2", "jaffa_3", "serpent_2", "serpent_3"]:
		GameState.factions[str(DataDB.upgrades[id]["faction"])]["upgrades"][id] = true
	var i: int = 0
	for t: String in ["rifleman", "rifleman", "heavy", "engineer"]:
		var u: Unit = w.spawn_unit(t, "tauri", ab, c + Vector3(float(i) * 2.2 - 3.0, 0, 0))
		u.rank = i % 4
		u.recompute_stats()
		u.heading = 0.0
		i += 1
	i = 0
	for t: String in ["jaffa", "jaffa", "serpent", "serpent"]:
		var g: Unit = w.spawn_unit(t, "goauld", ab, c + Vector3(float(i) * 2.2 - 3.0, 0, 6))
		g.rank = (i + 1) % 4
		g.recompute_stats()
		g.stance = Unit.STANCE_HOLD_FIRE
		i += 1
	for u2: Unit in ab.units:
		if u2.faction == "tauri":
			u2.stance = Unit.STANCE_HOLD_FIRE
	_cam(c + Vector3(0, 0, 3), 14.0, 20.0)
	await _secs(1.0)
	await _save("dev_lines_ranks")

func _ages_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var e: PlanetZone = w.zones["earth"]
	e.reveal_all = true
	var sgc: Building = e.command_building("tauri")
	w.place_near("barracks", "tauri", e, sgc.position + Vector3(-14, 0, 10), true)
	w.place_near("research_lab", "tauri", e, sgc.position + Vector3(12, 0, 10), true)
	w.set_active_zone("earth")
	GameState.artifacts["naq_sample"] = 1
	main.world.hud.age_btn.pressed.emit()
	_cam(sgc.position + Vector3(0, 0, 8), 34.0, 25.0)
	await _wait(10)
	await _save("dev_age_panel")
	main.world.hud.age_panel.toggle()
	for n: int in [1, 2, 3, 4]:
		if n > 1:
			GameState.set_age("tauri", n)
		_cam(sgc.position + Vector3(0, 0, 8), 34.0, 25.0)
		await _secs(1.6 if n > 1 else 0.2)
		await _save("dev_age_sgc_%d" % n)
	var ch: PlanetZone = w.zones["chulak"]
	ch.reveal_all = true
	w.set_active_zone("chulak")
	var pal: Building = ch.command_building("goauld")
	GameState.set_age("goauld", 4)
	_cam(pal.position + Vector3(0, 0, 4), 60.0, 0.0)
	await _secs(1.5)
	await _save("dev_age_palace_4")

func _artifact_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	for z: PlanetZone in w.zone_list:
		z.reveal_all = true
	var tl: PlanetZone = w.zones["tollan"]
	var core: Artifact = null
	for a: Artifact in w.artifacts:
		if a.type == "hyperdrive_core":
			core = a
	w.set_active_zone("tollan")
	_cam(core.position, 26.0, 30.0)
	await _wait(40)
	await _save("dev_art_teltak_site")
	var ab: PlanetZone = w.zones["abydos"]
	var rub: Artifact = null
	for a: Artifact in w.artifacts:
		if a.type == "cartouche_rubbing":
			rub = a
	w.set_active_zone("abydos")
	_cam(rub.position, 60.0, 0.0)
	await _wait(40)
	await _save("dev_art_beam_far")
	var team: Array = []
	for i: int in 4:
		team.append(w.spawn_unit("rifleman", "tauri", ab, rub.position + Vector3(4.0 + float(i) * 1.5, 0, 3.0)))
	(team[0] as Unit).order_pickup(rub)
	await _secs(3.0)
	for u: Unit in team:
		u.order_stop()
	_cam(rub.position, 16.0, 20.0)
	await _wait(20)
	await _save("dev_art_carried")
	GameState.artifacts["cartouche_rubbing"] = 1
	GameState.artifacts["staff_weapon"] = 2
	GameState.flags["artifact_staff_weapon"] = true
	main.world.hud.toggle_archive()
	await _wait(20)
	await _save("dev_art_archive")
	main.world.hud.toggle_archive()

func _tour() -> void:
	# 1. main menu
	main.call("show_main_menu")
	await _secs(2.5)
	await _save("01_main_menu")
	main.call("start_game", 1, true)
	await _wait(5)
	w = main.world
	w.enable_ai = false
	Settings.cinematic = false
	for id: String in ["chulak", "tollan", "heliopolis"]:
		GameState.discover(id, GameState.STAGE_EXPLORED)
	GameState.discover("abydos", GameState.STAGE_EXPLORED)
	GameState.factions["tauri"]["res"] = {"supplies": 1450.0, "materials": 1220.0, "naquadah": 340.0}
	await _wait(20)
	# 2. HUD with a selection on Earth
	var c: PlayerController = w.controller
	var e: PlanetZone = w.zones["earth"]
	var team: Array = []
	for u: Unit in e.units:
		team.append(u)
	c.select(team)
	await _secs(1.2)
	await _save("02_hud_selection_earth")
	var engs: Array = []
	for u: Unit in e.units:
		if u.worker:
			engs.append(u)
	c.select([engs[0]])
	c.menu = "build"
	await _secs(0.6)
	await _save("03_hud_build_menu")
	c.menu = ""
	c.clear_selection()
	c.selected_gate = true
	w.dial("earth", "abydos", "tauri")
	await _secs(3.6)
	_cam(e.gate_pos + Vector3(0, 0, 5), 24.0)
	await _secs(0.5)
	await _save("04_earth_gate_dialing")
	c.selected_gate = false
	await _secs(2.0)
	# kawoosh: grab a few frames across the burst and keep them all
	var eg: Stargate = e.gate
	while eg.state != Stargate.ST_KAWOOSH and eg.state != Stargate.ST_OPEN_OUT:
		await _wait(1)
	await _secs(0.3)
	await _save("05_kawoosh")
	await _secs(1.6)
	for u: Unit in team:
		if not u.worker:
			u.order_gate("abydos")
	await _secs(2.2)
	await _save("06_event_horizon_earth")
	await _secs(6.0)
	w.close_wormhole("earth")
	# 3. planets, two angles each
	var n: int = 7
	for id: String in DataDB.planet_order:
		for z: PlanetZone in w.zone_list:
			z.reveal_all = true
		w.set_active_zone(id)
		var z: PlanetZone = w.active_zone
		_cam(z.gate_pos + z.gate_dir * 12.0, 46.0 if id != "earth" else 40.0)
		await _secs(1.6)
		await _save("%02d_%s_gate" % [n, id])
		n += 1
		var poi: Vector3 = z.gate_pos
		var dist: float = 70.0
		var yaw: float = 35.0
		match id:
			"earth": poi = z.poi["command"] + Vector3(-8, 0, 6); dist = 34.0; yaw = -30.0
			"abydos": poi = z.poi["nagada"]; dist = 80.0
			"chulak": poi = z.poi["palace"] + Vector3(0, 0, 10); dist = 70.0; yaw = 25.0
			"tollan": poi = z.poi["outpost"]; dist = 66.0; yaw = -40.0
			"heliopolis": poi = z.poi["ruins"]; dist = 60.0; yaw = 140.0
		_cam(poi, dist, yaw)
		await _secs(1.6)
		await _save("%02d_%s_landmark" % [n, id])
		n += 1
	# 4. a big battle on Abydos
	w.set_active_zone("abydos")
	var ab: PlanetZone = w.active_zone
	var bc: Vector3 = ab.gate_pos + ab.gate_dir * 46.0
	world_battle(ab, bc)
	_cam(bc, 44.0, 20.0)
	await _secs(3.2)
	await _save("17_battle_abydos")
	_cam(bc, 26.0, -25.0)
	await _secs(2.0)
	await _save("18_battle_close")
	# 5. a base with an open gate on Abydos
	w.place_near("fob", "tauri", ab, ab.gate_pos + ab.gate_dir * 26.0 + Vector3(-22, 0, 0), true)
	w.place_near("barracks", "tauri", ab, ab.gate_pos + ab.gate_dir * 30.0 + Vector3(22, 0, 0), true)
	w.place_near("mg_nest", "tauri", ab, ab.gate_pos + ab.gate_dir * 16.0 + Vector3(-10, 0, 0), true)
	w.place_near("mg_nest", "tauri", ab, ab.gate_pos + ab.gate_dir * 16.0 + Vector3(10, 0, 0), true)
	w.dial("abydos", "earth", "tauri")
	await _secs(11.0)
	_cam(ab.gate_pos + ab.gate_dir * 10.0, 30.0, 0.0)
	await _secs(1.0)
	await _save("19_abydos_wormhole_open")
	# 6. dial dialog and galaxy map
	w.hud.open_dial_dialog("Dial the Stargate to...", func(_d: String) -> void: pass)
	await _secs(0.8)
	await _save("20_dial_dialog")
	w.hud.dial.close()
	w.hud.toggle_galaxy()
	await _secs(1.5)
	await _save("21_galaxy_map")
	w.hud.toggle_galaxy()
	w.hud.menus.toggle_pause()
	await _secs(0.6)
	await _save("22_pause_menu")
	w.hud.menus.toggle_pause()
	GameState.end_game(true, "The Palace of Apophis lies in ruins and his garrisons are broken.")
	await _secs(0.8)
	await _save("23_victory_screen")

func world_battle(z: PlanetZone, c: Vector3) -> void:
	for i: int in 16:
		w.spawn_unit("rifleman", "tauri", z, c + Vector3(float(i % 8) * 2.2 - 8.0, 0, -9.0 - float(i / 8) * 2.2))
	for i: int in 5:
		w.spawn_unit("heavy", "tauri", z, c + Vector3(float(i) * 3.0 - 6.0, 0, -14.0))
	for i: int in 4:
		w.spawn_unit("missile", "tauri", z, c + Vector3(float(i) * 3.0 - 4.5, 0, -17.0))
	for i: int in 16:
		w.spawn_unit("jaffa", "goauld", z, c + Vector3(float(i % 8) * 2.2 - 8.0, 0, 9.0 + float(i / 8) * 2.2))
	for i: int in 5:
		w.spawn_unit("serpent", "goauld", z, c + Vector3(float(i) * 3.0 - 6.0, 0, 6.5))
	for i: int in 3:
		w.spawn_unit("glider", "goauld", z, c + Vector3(float(i) * 8.0 - 8.0, 0, 26.0))

# ------------------------------------------------------------------ simulated mouse / keyboard smoke test

func _click(pos: Vector2, button: int, pressed: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)

func _move(pos: Vector2) -> void:
	get_viewport().warp_mouse(pos)
	var ev: InputEventMouseMotion = InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)

func _keytap(code: int, ctrl: bool = false) -> void:
	for down: bool in [true, false]:
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.ctrl_pressed = ctrl
		ev.pressed = down
		get_viewport().push_input(ev, true)
		await _wait(2)

func _report(ok: bool, what: String) -> void:
	print("INPUT %s  %s" % ["ok  " if ok else "FAIL", what])

func _input_test() -> void:
	w = main.world
	w.enable_ai = false
	Settings.cinematic = false
	await _wait(30)
	var c: PlayerController = w.controller
	c.qa_mouse = true
	EventBus.alert.connect(func(t: String, k: String, _z: String, _p: Vector3) -> void: print("  alert[%s]: %s" % [k, t]))
	var e: PlanetZone = w.zones["earth"]
	var eng: Unit = null
	var rifle: Unit = null
	for u: Unit in e.units:
		if u.worker and eng == null:
			eng = u
		if not u.worker and rifle == null:
			rifle = u
	_cam(eng.position, 30.0)
	await _wait(20)
	# click-select
	var sp: Vector2 = w.cam.to_screen(eng.position + Vector3(0, 1.0, 0))
	_move(sp)
	_click(sp, MOUSE_BUTTON_LEFT, true)
	await _wait(2)
	_click(sp, MOUSE_BUTTON_LEFT, false)
	await _wait(5)
	_report(c.selection.size() == 1 and c.selection[0] == eng, "left-click selects a unit (%d selected)" % c.selection.size())
	# right-click move
	var dest: Vector3 = eng.position + Vector3(-6, 0, 3)
	var dp: Vector2 = w.cam.to_screen(e.snap(dest))
	_move(dp)
	_click(dp, MOUSE_BUTTON_RIGHT, true)
	await _wait(3)
	_click(dp, MOUSE_BUTTON_RIGHT, false)
	await _wait(10)
	_report(eng.state == Unit.S.MOVE, "right-click issues a move order")
	await _secs(2.5)
	_report(eng.flat_dist(dest) < 3.0, "unit walks to the clicked point (%.1f m away)" % eng.flat_dist(dest))
	# hotkey build menu + placement
	await _keytap(KEY_B)
	await _wait(5)
	_report(c.menu == "build", "B opens the build menu")
	await _keytap(KEY_Q)
	await _wait(5)
	var placing: bool = c.mode == "place"
	if not placing:
		c.begin_place("quarters")
		await _wait(3)
	_report(placing, "build-menu hotkey starts placement (%s)" % c.place_type)
	var site: Vector2i = w.find_site(c.place_type, "tauri", e, Vector3(-10, 0, 16), true)
	_cam(e.footprint_center(site, c._place_size()) + Vector3(0, 0, 6), 30.0)
	await _wait(12)
	var pp: Vector2 = w.cam.to_screen(e.footprint_center(site, c._place_size()))
	_move(pp)
	await _wait(6)
	var before: int = e.buildings.size()
	await _save("input_placement_ghost")
	_click(pp, MOUSE_BUTTON_LEFT, true)
	await _wait(2)
	_click(pp, MOUSE_BUTTON_LEFT, false)
	await _wait(6)
	print("  mode=%s ghost_ok=%s buildings %d -> %d" % [c.mode, str(c.ghost_ok), before, e.buildings.size()])
	_report(e.buildings.size() == before + 1, "left-click places the building site")
	_report(eng.state == Unit.S.BUILD, "selected Engineer goes to build it")
	# box select
	c.clear_selection()
	_cam(rifle.position, 34.0)
	await _wait(20)
	var a: Vector2 = Vector2(200, 160)
	var b: Vector2 = get_viewport().get_visible_rect().size - Vector2(200, 260)
	_move(a)
	_click(a, MOUSE_BUTTON_LEFT, true)
	await _wait(2)
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = b
	mm.global_position = b
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(mm, true)
	await _wait(3)
	await _save("input_box_select")
	_click(b, MOUSE_BUTTON_LEFT, false)
	await _wait(5)
	_report(c.selection.size() >= 4, "drag-box selects several units (%d)" % c.selection.size())
	# gate travel through the dial dialog
	await _keytap(KEY_G)
	await _wait(8)
	_report(w.hud.dial.visible, "G opens the dial dialog")
	await _save("input_dial_dialog")
	w.hud.dial._choose("abydos")
	await _secs(1.0)
	var going: int = 0
	for u: Variant in c.selection:
		if is_instance_valid(u) and (u as Unit).state == Unit.S.GATE:
			going += 1
	_report(going >= 1, "choosing a destination sends the selection to the gate (%d)" % going)
	await _keytap(KEY_TAB)
	await _wait(8)
	_report(w.hud.galaxy.visible, "Tab opens the galaxy map")
	await _keytap(KEY_TAB)
	await _wait(5)
	await _keytap(KEY_ESCAPE)
	await _wait(5)
	await _keytap(KEY_ESCAPE)
	await _wait(5)
	_report(w.hud.menus.pause_panel.visible and w.paused, "Esc (with nothing selected) opens the pause menu")
	# Phase 2 screens and time controls, by real key presses
	await _keytap(KEY_ESCAPE)
	await _wait(5)
	_report(not w.paused, "Esc again closes the pause menu")
	var h: Hud = w.hud
	for spec: Array in [[KEY_F6, "archive"], [KEY_F7, "tech"], [KEY_F8, "economy"]]:
		await _keytap(spec[0])
		await _wait(6)
		var panel: Control = h.get(str(spec[1]))
		_report(panel.visible, "%s opens the %s screen" % [OS.get_keycode_string(spec[0]), str(spec[1])])
		await _keytap(KEY_ESCAPE)
		await _wait(5)
		_report(not panel.visible, "Esc closes the %s screen" % str(spec[1]))
	h.age_btn.emit_signal("pressed")
	await _wait(5)
	_report(h.age_panel.visible, "Age button opens the age panel")
	await _keytap(KEY_ESCAPE)
	await _wait(5)
	await _keytap(KEY_P)
	await _wait(3)
	var t0: float = GameState.time
	await _secs(0.5)
	_report(w.user_paused and GameState.time == t0, "P pauses the game")
	await _keytap(KEY_P)
	await _wait(3)
	_report(not w.user_paused, "P again resumes")
	await _keytap(KEY_EQUAL)
	await _wait(3)
	_report(w.speed == 1.5, "+ speeds the game up (x%s)" % str(w.speed))
	await _keytap(KEY_MINUS)
	await _keytap(KEY_MINUS)
	await _wait(3)
	_report(w.speed == 0.5, "- slows it down (x%s)" % str(w.speed))
	w.speed = 1.0
	h.menus.toggle_pause()
	h.menus._open_slots(true)
	await _wait(4)
	var vb: VBoxContainer = h.menus.slots_panel.get_child(0)
	(vb.get_child(3) as Button).emit_signal("pressed")
	await _wait(4)
	_report(SaveGame.exists("slot3"), "Save Game > Slot 3 writes a save")
	h.menus.toggle_pause()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("slot3")))
	# groups by mouse: ARMY, + GROUP, then click the group's number
	w.set_active_zone("earth")
	for i7: int in 5:
		w.spawn_unit("heavy" if i7 % 2 == 1 else "rifleman", "tauri", e, e.poi["command"] + Vector3(float(i7) * 2.0 - 4.0, 0, 12))
	_cam(e.poi["command"] + Vector3(0, 0, 12), 34.0)
	await _wait(5)
	c.clear_selection()
	await _keytap(KEY_A, true)
	await _wait(4)
	var army_n: int = c.selection.size()
	var mixed: Dictionary = {}
	for u5: Variant in c.selection:
		mixed[(u5 as Unit).type_id] = true
	_report(army_n >= 2 and not (c.selection[0] as Unit).worker, "Ctrl+A selects the army on this planet (%d units, %d types)" % [army_n, mixed.size()])
	await _wait(4)
	var plus: Button = null
	var army_b: Button = null
	for b7: Node in h.group_bar.get_children():
		if b7 is Button and (b7 as Button).text == "+ GROUP":
			plus = b7
		if b7 is Button and (b7 as Button).text == "ARMY":
			army_b = b7
	_report(plus != null and army_b != null, "group bar shows ARMY and + GROUP")
	if plus != null:
		var pc: Vector2 = plus.get_global_rect().get_center()
		_move(pc)
		_click(pc, MOUSE_BUTTON_LEFT, true)
		await _wait(2)
		_click(pc, MOUSE_BUTTON_LEFT, false)
		await _wait(4)
	_report(c.group_alive(1).size() == army_n, "clicking + GROUP saves the selection as group 1 (%d)" % c.group_alive(1).size())
	c.clear_selection()
	EventBus.selection_changed.emit()
	await _wait(4)
	var g1: Button = null
	for b8: Node in h.group_bar.get_children():
		if b8 is Button and (b8 as Button).text.begins_with("1 ") and not b8.is_queued_for_deletion():
			g1 = b8
	var found_g1: bool = g1 != null
	if found_g1:
		var gc: Vector2 = g1.get_global_rect().get_center()
		_move(gc)
		_click(gc, MOUSE_BUTTON_LEFT, true)
		await _wait(2)
		_click(gc, MOUSE_BUTTON_LEFT, false)
		await _wait(4)
	_report(found_g1 and c.selection.size() == army_n, "clicking the group's number selects it again (%d)" % c.selection.size())
	await _save("input_group_bar")
	# context action cursor: an engineer over a resource shows "Gather", over an enemy "Attack"
	var ez: PlanetZone = w.active_zone
	var wk: Unit = null
	for u9: Unit in ez.units:
		if u9.alive and u9.faction == "tauri" and u9.worker:
			wk = u9
	var rn: ResourceNode = null
	for r9: ResourceNode in ez.resources:
		if r9.alive and (rn == null or r9.position.distance_to(wk.position) < rn.position.distance_to(wk.position)):
			rn = r9
	if wk != null and rn != null:
		c.select([wk])
		w.cam.focus_on(rn.position)
		await _wait(6)
		var rp: Vector2 = w.cam.to_screen(rn.position)
		_move(rp)
		await _wait(8)
		_report(str(c.hover_action.get("text", "")).begins_with("Gather"), "an engineer over a resource shows the gather action (%s)" % str(c.hover_action))
		await _save("input_action_cursor")
		# away from the rock the engineer is mining, so the cursor ray meets the Jaffa and not the rock
		var away: Vector3 = Vector3(wk.position.x - rn.position.x, 0, wk.position.z - rn.position.z).normalized()
		var foe: Unit = w.spawn_unit("jaffa", "goauld", ez, wk.position + away * 7.0)
		foe.stance = Unit.STANCE_HOLD_FIRE
		foe.order_stop()
		w.cam.focus_on(foe.position)
		# the camera eases to the target: keep the cursor on the Jaffa until it settles
		for _i: int in 40:
			_move(w.cam.to_screen(foe.position + Vector3(0, 1.2, 0)))
			await _wait(1)
			if str(c.hover_action.get("icon", "")) == "attack":
				break
		_report(str(c.hover_action.get("icon", "")) == "attack", "over an enemy the cursor shows the attack action (%s)" % str(c.hover_action))
		foe.queue_free()
		ez.units.erase(foe)
	# double-click on a building selects every building of that type on screen, and training spreads over them
	var bars: Array = []
	var abz: PlanetZone = w.zones["abydos"]
	w.set_active_zone("abydos")
	await _wait(6)
	for k7: int in 2:
		var nb: Building = w.place_near("barracks", "tauri", abz, abz.gate_pos + abz.gate_dir * 26.0 + Vector3(float(k7) * 12.0 - 6.0, 0, 0), true)
		if nb != null:
			bars.append(nb)
	c.clear_selection()
	w.cam.focus_on(((bars[0] as Building).position + (bars[-1] as Building).position) * 0.5)
	await _wait(8)
	var bp: Vector2 = w.cam.to_screen((bars[0] as Building).position)
	_move(bp)
	for k9: int in 2:
		_click(bp, MOUSE_BUTTON_LEFT, true)
		await _wait(1)
		_click(bp, MOUSE_BUTTON_LEFT, false)
		await _wait(2)
	_report(c.building_group().size() >= 2, "double-clicking a barracks selects every barracks on screen (%d)" % c.building_group().size())
	GameState.factions["tauri"]["res"] = {"supplies": 9999.0, "materials": 9999.0, "naquadah": 999.0}
	for k8: int in 4:
		c.train_in_group("rifleman")
	var q0: int = (bars[0] as Building).queue_len()
	var q1: int = (bars[1] as Building).queue_len()
	_report(q0 >= 1 and q1 >= 1, "training with several barracks selected spreads the queue (%d / %d)" % [q0, q1])

## M9 screens: objectives box, tech tree (both sides), economy overview, save menu, game speed, then a save/load round trip in the real game.
func _ux_test() -> void:
	w = main.world
	w.enable_ai = true
	await _wait(10)
	var h: Hud = w.hud
	GameState.add_res("tauri", "materials", 800, false)
	w.paused = false
	w.speed = 2.0
	await _secs(6.0)
	await _save("dev_ux_hud")
	h.toggle_screen("tech")
	await _wait(4)
	await _save("dev_ux_tech")
	h.tech.faction = "goauld"
	h.tech.refresh()
	await _wait(4)
	await _save("dev_ux_tech_goauld")
	h.toggle_screen("economy")
	await _wait(40)
	await _save("dev_ux_economy")
	h.toggle_screen("economy")
	h.menus.toggle_pause()
	h.menus._open_slots(true)
	await _wait(4)
	await _save("dev_ux_save_menu")
	h.menus.toggle_pause()
	w.speed = 1.0
	var ok: bool = SaveGame.write(w, "slot3")
	print("ux save ", ok)
	main.load_game("slot3")
	await _wait(30)
	w = main.world
	print("ux loaded: time %.1f, units %d" % [GameState.time, w.zones["earth"].units.size()])
	await _save("dev_ux_loaded")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("slot3")))


# ------------------------------------------------------------------ gameplay video (run with --write-movie)

## Smooth camera move over `secs`; `each` runs every frame with the frame delta (used to speed up construction).
func _glide(focus: Vector3, dist: float, yaw_deg: float, secs: float, each: Callable = Callable()) -> void:
	var c: RtsCamera = w.cam
	var f0: Vector3 = c.focus
	var d0: float = c.dist
	var y0: float = c.yaw
	var y1: float = deg_to_rad(yaw_deg)
	var t: float = 0.0
	while t < secs:
		var dt: float = get_process_delta_time()
		t += dt
		var k: float = smoothstep(0.0, 1.0, clampf(t / secs, 0.0, 1.0))
		c.focus = f0.lerp(Vector3(focus.x, 0, focus.z), k)
		c.dist = lerpf(d0, dist, k)
		c.yaw = lerp_angle(y0, y1, k)
		c._t_focus = c.focus
		c._t_dist = c.dist
		c._t_yaw = c.yaw
		if each.is_valid():
			each.call(dt)
		await get_tree().process_frame

func _video() -> void:
	# 1. title screen
	main.call("show_main_menu")
	await _secs(4.0)
	main.call("start_game", 1, true)
	await _wait(5)
	w = main.world
	w.enable_ai = false
	Settings.cinematic = false
	w.hud.objectives.modulate.a = 0.0   # keep the frame clean for the video
	for z: PlanetZone in w.zone_list:
		z.reveal_all = true
	for id: String in ["abydos", "chulak", "tollan", "heliopolis", "cimmeria", "nox", "tollana", "heruur"]:
		GameState.discover(id, GameState.STAGE_EXPLORED)
	GameState.factions["tauri"]["res"] = {"supplies": GameState.INF_AMOUNT, "materials": GameState.INF_AMOUNT, "naquadah": 1200.0}
	var e: PlanetZone = w.zones["earth"]
	var sgc: Building = e.command_building("tauri")
	# 2. build a base under the mountain
	var engs: Array = []
	for u: Unit in e.units:
		if u.worker:
			engs.append(u)
	var sites: Array = []
	for spec: Array in [["barracks", Vector3(-14, 0, 10)], ["research_lab", Vector3(12, 0, 10)], ["quarters", Vector3(-2, 0, 20)]]:
		var b: Building = w.place_near(str(spec[0]), "tauri", e, sgc.position + (spec[1] as Vector3), false)
		if b != null:
			sites.append(b)
	for i: int in engs.size():
		if not sites.is_empty():
			(engs[i] as Unit).order_build(sites[i % sites.size()])
	var hurry: Callable = func(dt: float) -> void:
		for b2: Building in sites:
			if is_instance_valid(b2) and not b2.built:
				b2.add_work(dt * 2.5)
	w.controller.select(engs)
	_cam(sgc.position + Vector3(-4, 0, 14), 58.0, -25.0)
	await _glide(sgc.position + Vector3(-2, 0, 12), 34.0, 10.0, 7.0, hurry)
	await _glide(sgc.position + Vector3(4, 0, 12), 30.0, 30.0, 5.0, hurry)
	for b3: Building in sites:
		if is_instance_valid(b3) and not b3.built:
			b3.add_work(9999.0)
	w.controller.clear_selection()
	# 3. the four ages of Stargate Command
	for n: int in [2, 3, 4]:
		GameState.set_age("tauri", n)
		_cam(sgc.position + Vector3(0, 0, 8), 40.0 - float(n) * 2.0, 10.0 + float(n) * 12.0)
		await _glide(sgc.position + Vector3(0, 0, 10), 34.0 - float(n) * 2.0, 25.0 + float(n) * 12.0, 4.5)
	# 4. dial Abydos and send a team through
	var team: Array = []
	var gp: Vector3 = e.gate_pos + e.gate_dir * 10.0
	var right: Vector3 = Vector3(e.gate_dir.z, 0, -e.gate_dir.x)
	for i: int in 12:
		var t: String = "heavy" if i % 4 == 3 else "rifleman"
		team.append(w.spawn_unit(t, "tauri", e, gp + right * (float(i % 4) - 1.5) * 1.8 + e.gate_dir * float(i / 4) * 1.8))
	for i: int in 3:
		team.append(w.spawn_unit("engineer", "tauri", e, gp + right * (float(i) - 1.0) * 1.8 + e.gate_dir * 7.0))
	_cam(e.gate_pos + e.gate_dir * 22.0, 40.0, 20.0)
	await _wait(2)
	w.dial("earth", "abydos", "tauri")
	var eg: Stargate = e.gate
	var tg: float = 0.0
	var watch: Callable = func(dt: float) -> void:
		tg += dt
	await _glide(e.gate_pos + e.gate_dir * 8.0, 22.0, -10.0, 4.0, watch)
	while eg.state != Stargate.ST_KAWOOSH and eg.state != Stargate.ST_OPEN_OUT:
		await _wait(1)
	await _secs(3.0)
	for u2: Unit in team:
		u2.order_gate("abydos")
	await _glide(e.gate_pos + e.gate_dir * 12.0, 30.0, 15.0, 4.5)
	# 5. arrive on Abydos
	var ab: PlanetZone = w.zones["abydos"]
	w.set_active_zone("abydos")
	_cam(ab.gate_pos + ab.gate_dir * 10.0, 34.0, 0.0)
	await _glide(ab.gate_pos + ab.gate_dir * 16.0, 46.0, 25.0, 5.0)
	# 6. build a forward base
	var ab_engs: Array = []
	for u3: Unit in ab.units:
		if u3.faction == "tauri" and u3.worker:
			ab_engs.append(u3)
	var fob_sites: Array = []
	for spec2: Array in [["fob", ab.gate_pos + ab.gate_dir * 24.0 + Vector3(-18, 0, 0)], ["barracks", ab.gate_pos + ab.gate_dir * 28.0 + Vector3(18, 0, 0)], ["mg_nest", ab.gate_pos + ab.gate_dir * 15.0 + Vector3(-9, 0, 0)], ["mg_nest", ab.gate_pos + ab.gate_dir * 15.0 + Vector3(9, 0, 0)]]:
		var b4: Building = w.place_near(str(spec2[0]), "tauri", ab, spec2[1], false)
		if b4 != null:
			fob_sites.append(b4)
	for i: int in ab_engs.size():
		(ab_engs[i] as Unit).order_build(fob_sites[i % fob_sites.size()])
	for u4: Unit in ab.units:
		if u4.faction == "tauri" and not u4.worker:
			u4.order_move(ab.gate_pos + ab.gate_dir * 20.0 + Vector3(randf_range(-6, 6), 0, randf_range(-3, 3)))
	var hurry2: Callable = func(dt: float) -> void:
		for b5: Building in fob_sites:
			if is_instance_valid(b5) and not b5.built:
				b5.add_work(dt * 3.0)
	await _glide(ab.gate_pos + ab.gate_dir * 22.0, 42.0, -20.0, 7.0, hurry2)
	await _glide(ab.gate_pos + ab.gate_dir * 20.0, 56.0, 10.0, 5.0, hurry2)
	for b6: Building in fob_sites:
		if is_instance_valid(b6) and not b6.built:
			b6.add_work(9999.0)
	# 7. battle in the dunes
	var bc: Vector3 = ab.gate_pos + ab.gate_dir * 70.0
	world_battle(ab, bc)
	_cam(bc + Vector3(0, 0, -4), 52.0, 30.0)
	await _glide(bc, 40.0, 5.0, 6.0)
	await _glide(bc + Vector3(2, 0, 0), 24.0, -30.0, 6.0)
	await _glide(bc, 34.0, -60.0, 4.0)
	# 8. the Goa'uld answer from orbit
	var base: Vector3 = ab.gate_pos + Vector3(0, 0, 50)
	for i5: int in 8:
		w.spawn_unit("jaffa", "goauld", ab, base + Vector3(-10.0 + float(i5 % 4) * 2.0, 0, 16.0 + float(i5 / 4) * 2.0))
	for i6: int in 6:
		w.spawn_unit("rifleman", "tauri", ab, base + Vector3(float(i6 % 3) * 1.6 - 30.0, 0, 10.0 + float(i6 / 3) * 1.6))
	var p: Dictionary = w.orbital.spawn_ship("prometheus", "tauri", "abydos")
	var h: Dictionary = w.orbital.spawn_ship("hatak", "goauld", "abydos")
	for i: int in 3:
		w.spawn_unit("x302", "tauri", ab, base + Vector3(float(i) * 5.0, 0, 0))
		w.spawn_unit("alkesh", "goauld", ab, base + Vector3(float(i) * 7.0 - 20.0, 0, -22))
	_cam(base + Vector3(0, 0, -6), 70.0, 0.0)
	await _glide(base + Vector3(0, 0, -30), 95.0, 180.0, 6.0)
	h["troops"] = []
	_cam(base + Vector3(-10, 0, 10), 70.0, 0.0)
	w.orbital.bombard(h, base + Vector3(-10, 0, 18))
	await _glide(base + Vector3(-10, 0, 12), 60.0, 20.0, 5.0)
	_cam(base + Vector3(-28, 0, 6), 34.0, 0.0)
	w.orbital.ring_up(p, base + Vector3(-28, 0, 11))
	await _glide(base + Vector3(-28, 0, 8), 30.0, 25.0, 3.5)
	_cam(base, 80.0, 0.0)
	w.orbital.ships.erase(h)
	w.orbital.refresh_views()
	await _wait(3)
	w.orbital.hyperspace(p, "earth")
	await _glide(base + Vector3(0, 0, 6), 86.0, 10.0, 3.5)
	# 9. Chulak, Apophis's palace and his mothership
	var ch: PlanetZone = w.zones["chulak"]
	GameState.set_age("goauld", 4)
	w.orbital.spawn_ship("hatak", "goauld", "chulak")
	w.set_active_zone("chulak")
	var pal: Building = ch.command_building("goauld")
	_cam(pal.position + Vector3(0, 0, 10), 80.0, -20.0)
	await _glide(pal.position + Vector3(0, 0, 4), 58.0, 25.0, 6.0)
	# 10. Area 51
	var a51: PlanetZone = w.zones["area51"]
	w.place_near("research_complex", "tauri", a51, a51.poi["complex"], true)
	w.place_near("hangar", "tauri", a51, Vector3(-20, 0, 40), true)
	w.place_near("shipyard", "tauri", a51, a51.poi["yard"], true)
	w.set_active_zone("area51")
	_cam(Vector3(-20, 0, 0), 100.0, -10.0)
	await _glide(a51.poi["yard"] + Vector3(-10, 0, 0), 55.0, 30.0, 5.0)
	# 11. Free Jaffa: a Rebel camp on a liberated world
	var tl: PlanetZone = w.zones["tollan"]
	GameState.flags["freed_tollan"] = true
	var camp: Building = w.place_near("jaffa_camp", "tauri", tl, tl.gate_pos + tl.gate_dir * 30.0, true)
	if camp != null:
		for i5: int in 6:
			w.spawn_unit("free_jaffa", "tauri", tl, camp.position + Vector3(-5.0 + float(i5) * 2.0, 0, 6.0))
		w.set_active_zone("tollan")
		_cam(camp.position + Vector3(0, 0, 4), 30.0, -20.0)
		await _glide(camp.position + Vector3(0, 0, 3), 24.0, 15.0, 4.0)
	# 12. new worlds: Thor's Hammer, the Nox, the Tollan, Heru'ur
	var cz: PlanetZone = w.zones["cimmeria"]
	w.set_active_zone("cimmeria")
	_cam(cz.poi["village"], 44.0, 30.0)
	await _glide(cz.poi["hammer"] + Vector3(0, 0, 6), 30.0, 160.0, 4.0)
	for i6: int in 3:
		w.spawn_unit("jaffa", "goauld", cz, cz.poi["hammer"] + Vector3(-3.0 + float(i6) * 3.0, 0, 12.0))
	await _secs(2.5)
	for spec3: Array in [["nox", "grove", 46.0, 20.0], ["tollana", "city", 64.0, 25.0], ["heruur", "fortress", 50.0, 10.0]]:
		var zz: PlanetZone = w.zones[str(spec3[0])]
		w.set_active_zone(zz.id)
		_cam(zz.poi[str(spec3[1])] + Vector3(0, 0, 14), float(spec3[2]) + 10.0, float(spec3[3]) - 20.0)
		await _glide(zz.poi[str(spec3[1])] + Vector3(0, 0, 8), float(spec3[2]), float(spec3[3]) + 10.0, 3.6)
	# 13. screens
	w.set_active_zone("earth")
	_cam(sgc.position + Vector3(0, 0, 8), 34.0, 25.0)
	w.hud.toggle_screen("tech")
	await _secs(3.0)
	w.hud.toggle_screen("tech")
	w.hud.toggle_galaxy()
	await _secs(3.0)
	w.hud.toggle_galaxy()
	# 14. victory
	GameState.end_game(true, "The Palace of Apophis lies in ruins and his garrisons are broken.")
	await _secs(4.5)


## M11 economy: Tau'ri mine with staff on Abydos, a Goa'uld mine on Chulak, the ∞ HUD and the economy screen. `-- --shot=mines`
## A mixed team (soldiers, a Free Jaffa, engineers) walks to a dig site and studies it.
func _digs_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var ab: PlanetZone = w.zones["abydos"]
	ab.reveal_all = true
	w.set_active_zone("abydos")
	var s: Dictionary = w.digs.sites_of(ab)[0]
	var from: Vector3 = s["pos"] + Vector3(0, 0, 16)
	var team: Array = []
	for t: String in ["rifleman", "rifleman", "heavy", "free_jaffa", "engineer", "engineer"]:
		team.append(w.spawn_unit(t, "tauri", ab, from + Vector3(float(team.size()) * 1.8 - 4.5, 0, 0)))
	w.form_team(team)
	await _wait(10)
	for u: Unit in team:
		u.order_move(s["pos"] + Vector3((float(team.find(u)) - 2.5) * 1.6, 0, 3.0 if not u.worker else 1.0))
	await _wait(45)
	var mid: Vector3 = Vector3.ZERO
	for u: Unit in team:
		mid += u.position / float(team.size())
	_cam(mid + Vector3(0, 0, -3), 13.0, 150.0)
	await _wait(12)
	await _save("dig_walk")
	await _wait(150)
	_cam(s["pos"], 15.0, 30.0)
	await _wait(120)
	await _save("dig_study")

func _mines_test() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var ab: PlanetZone = w.zones["abydos"]
	ab.reveal_all = true
	var mine: Building = w.place_near("naq_mine", "tauri", ab, ab.poi["naq1"], true)
	w.place_near("fob", "tauri", ab, ab.poi["naq1"] + Vector3(22, 0, 8), true)
	for i: int in 2:
		var u: Unit = w.spawn_unit("engineer", "tauri", ab, mine.position + Vector3(4.0 + float(i) * 1.5, 0, 4.0))
		u.order_staff(mine)
	for i2: int in 4:
		w.spawn_unit("rifleman", "tauri", ab, mine.position + Vector3(-6.0 + float(i2) * 1.8, 0, 7.0))
	w.set_active_zone("abydos")
	_cam(mine.position + Vector3(0, 0, 3), 22.0, 25.0)
	await _secs(4.0)
	w.controller.select([mine])
	await _wait(5)
	await _save("dev_mine_tauri")
	_cam(mine.position + Vector3(0, 0, 6), 55.0, 0.0)
	await _wait(20)
	await _save("dev_mine_tauri_far")
	w.controller.clear_selection()
	var ch: PlanetZone = w.zones["chulak"]
	ch.reveal_all = true
	var gm: Building = null
	for b: Building in ch.buildings:
		if b.type_id == "goauld_mine":
			gm = b
	w.set_active_zone("chulak")
	_cam(gm.position + Vector3(0, 0, 3), 22.0, -20.0)
	await _secs(2.0)
	await _save("dev_mine_goauld")
	w.set_active_zone("earth")
	await _secs(62.0)
	w.hud.toggle_screen("economy")
	await _wait(10)
	await _save("dev_mine_economy")
	w.hud.toggle_screen("economy")


## Every building of each faction side by side, for judging the models. `-- --shot=gallery`
func _gallery() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var sets: Array = [["abydos", "tauri", ["fob", "barracks", "quarters", "supply_depot", "armory", "research_lab", "mg_nest", "naq_mine", "plasma_turret"]],
		["chulak", "goauld", ["garrison", "training_grounds", "slave_quarters", "storehouse", "glider_pad", "staff_cannon", "goauld_mine", "sky_cannon"]],
		["tollan", "tauri", ["jaffa_camp", "infirmary", "naq_mine"]],
		["heliopolis", "tauri", ["requisitions", "fabrication", "naq_generator", "research_complex", "barracks", "armory"]]]
	GameState.flags["freed_tollan"] = true
	var seen_fac: Dictionary = {}
	for st: Array in sets:
		var z: PlanetZone = w.zones[st[0]]
		z.reveal_all = true
		var base: Vector3 = z.gate_pos + z.gate_dir * 40.0
		var placed: Array = []
		var x: float = -40.0
		for t: String in st[2]:
			var sz: Array = DataDB.buildings[t].get("size", [3, 3])
			x += float(sz[0]) + 3.0
			var b: Building = w.place_near(t, st[1], z, base + Vector3(x, 0, 0), true)
			if b != null:
				placed.append(b)
			x += float(sz[0]) + 3.0
		w.set_active_zone(st[0])
		await _wait(20)
		var k: int = int(seen_fac.get(st[1], 0))
		for i: int in range(0, placed.size(), 3):
			var c: Vector3 = Vector3.ZERO
			var cnt: int = 0
			for j: int in range(i, mini(i + 3, placed.size())):
				c += (placed[j] as Building).position
				cnt += 1
			_cam(c / float(cnt), 30.0, 20.0)
			await _wait(30)
			await _save("gal_%s_%d" % [st[1], k])
			k += 1
		seen_fac[st[1]] = k
	var pal: Building = w.zones["chulak"].command_building("goauld")
	w.set_active_zone("chulak")
	await _wait(10)
	_cam(pal.position + Vector3(0, 0, 4), 42.0, -25.0)
	await _wait(30)
	await _save("gal_goauld_palace")
	w.set_active_zone("earth")
	await _wait(30)
	var cmd: Building = w.zones["earth"].command_building("tauri")
	_cam(cmd.position + Vector3(0, 0, 4), 32.0, 15.0)
	await _wait(30)
	await _save("gal_tauri_sgc")


## Episode 1: restart in tutorial mode, then shoot the gate-room attack and the Chulak holding pen.
func _tutorial_shots() -> void:
	main.set("tutorial_mode", true)
	main.call("start_game", 0, true)
	await _wait(10)
	w = main.world
	var tu: Tutorial = w.tutorial
	var e: PlanetZone = w.zones["earth"]
	_cam(e.gate_pos + e.gate_dir * 14.0, 34.0, 15.0)
	await _wait(60)
	await _save("tut_0_start")
	tu.t_step = 50.0
	while tu.id() == "camera":
		await _wait(5)
	await _wait(150)
	await _save("tut_1_incoming")
	var ch: PlanetZone = w.zones["chulak"]
	ch.reveal_all = true
	w.set_active_zone("chulak")
	await _wait(20)
	_cam(tu.pen_pos, 26.0, 25.0)
	await _wait(40)
	await _save("tut_2_pen")


## The post-M11 worlds: one close view per landmark.
func _worlds_shots() -> void:
	w = main.world
	w.enable_ai = false
	await _wait(10)
	var views: Array = [["cimmeria", "village", 40.0, 30.0], ["cimmeria", "hammer", 26.0, 160.0], ["nox", "grove", 44.0, 20.0], ["tollana", "city", 60.0, 25.0], ["heruur", "fortress", 48.0, 15.0]]
	for v: Array in views:
		var zz: PlanetZone = w.zones[v[0]]
		zz.reveal_all = true
		w.set_active_zone(v[0])
		await _wait(20)
		_cam(zz.poi[v[1]], float(v[2]), float(v[3]))
		await _wait(40)
		await _save("world_%s_%s" % [v[0], v[1]])
