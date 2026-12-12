extends Node
## Run with --headless res://tests/incursion.tscn or omit --headless to verify the rendered sequence.
var w: World
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _expect(ok: bool, note: String) -> void:
	print("PASS " if ok else "FAIL ",note)
	if not ok:
		failures += 1

func _shot(title: String) -> void:
	if w.headless:
		return
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var result := frame.save_jpg("res://qa/screenshots/incursion_"+title+".jpg",.935)
	_expect(result==OK,title+" capture")

func _camera(z: PlanetZone, focus: Vector3, dist: float) -> void:
	w.set_active_zone(z.id)
	w.cam.override_active = true
	w.cam.dist = dist
	w.cam.focus = focus
	w.cam.yaw = 0.
	w.cam._apply()
	z.reveal_all = true
	z.update_fog(not w.headless)
	z._apply_visibility()

func _run() -> void:
	GameState.headless = DisplayServer.get_name()=="headless"
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	add_child(w)
	w.set_process(false)
	var z: PlanetZone = w.zones.earth
	_camera(z,z.gate_pos+Vector3.BACK*4.,31.)
	var gate: Stargate = z.gate
	GameState.time = 2.
	GalaxyCampaign._tick_prologue(w)
	for i in 123:
		GameState.time += .04
		gate.tick(.04)
	_expect((gate._inbound == null)==w.headless,"hostile gate warning only on screen")
	await _shot("warning")
	for i in 42:
		GameState.time += .04
		gate.tick(.04)
	_expect(gate.state==Stargate.ST_OPEN_IN,"incoming timing unchanged")
	if w.headless:
		gate = _reload()
		z = w.zones.earth
		_expect(gate.state == Stargate.ST_OPEN_IN and gate.visitor == null, "reloaded opening preserves vortex")
	GalaxyCampaign._tick_prologue(w)
	_expect(z.count_units("goauld")==3,"prologue intruders arrive")
	for i in 72:
		GameState.time += 1./30.
		z.tick(1./30.,w.headless)
		if not w.headless:
			await get_tree().process_frame
	await _shot("opening")
	_expect(gate.visitor != null and not gate.visitor is Entity and gate.visitor.position.z > 5.0, "shielded lord walks down ramp and cannot be targeted")
	if w.headless:
		gate = _reload()
		z = w.zones.earth
		_expect(gate.visitor != null and z.count_units("goauld")==3, "reloading does not duplicate escorts")
	var escorts := z.units.filter(func(u: Unit) -> bool: return u.faction=="goauld" and u.alive)
	for u: Unit in escorts:
		GalaxyCampaign._tick_prologue(w)
		_expect(GalaxyCampaign.prologue_stage()=="defend" and gate.is_open(), "lord waits while guarded")
		u.die(null)
	GalaxyCampaign._tick_prologue(w)
	_expect(GalaxyCampaign.prologue_stage()=="escape" and gate.is_open(), "escape begins")
	for i in 30:
		GameState.time += 1./30.
		gate.tick(1./30.)
	var during: float = gate.visitor.position.z
	_expect(during < 4. and during > 2. and gate.visitor.visible, "visible return to the vortex")
	await _shot("escape")
	if w.headless:
		gate = _reload()
		z = w.zones.earth
		_expect(is_equal_approx(during, gate.visitor.position.z), "return continues after reload")
	for i in 32:
		GameState.time += 1./30.
		gate.tick(1./30.)
	_expect(not gate.visitor.visible and gate.is_open(), "lord vanishes through the horizon")
	GalaxyCampaign._tick_prologue(w)
	_expect(gate.visitor == null and GalaxyCampaign.prologue_stage()=="done", "campaign resumes")
	gate.tick(1.45)
	_expect(gate._inbound==null,"warning removed after closing")
	gate.begin_incoming("abydos","tauri")
	gate.tick(.1)
	_expect(gate._inbound==null,"no hostile signal on returning expeditions")
	await _orbit()
	print("INCURSION failures ",failures)
	get_tree().quit(1 if failures else 0)

func _reload() -> Stargate:
	var saved := SaveGame.capture(w)
	w.free()
	GameState.reset(1)
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	w.load_data = saved
	add_child(w)
	w.set_process(false)
	return w.zones.earth.gate

func _orbit() -> void:
	var z: PlanetZone = w.zones.abydos
	GameState.discover("abydos",GameState.STAGE_EXPLORED)
	var o := w.orbital
	var p := o.spawn_ship("prometheus","tauri","abydos")
	var h := o.spawn_ship("hatak","goauld","chulak")
	_expect(o.hyperspace(h,"abydos")=="","real interplanetary arrival")
	o.tick(float(h.eta)+.01)
	_expect(h.loc=="abydos" and o._pass==0,"inactive planet has no passes")
	_camera(z,z.gate_pos+Vector3.BACK*6.,50.)
	z.reveal_all = false
	z.update_fog(not w.headless)
	o.tick(.3)
	_expect(o._pass==0,"fog suppresses passes")
	z.reveal_all = true
	z.update_fog(not w.headless)
	z._apply_visibility()
	for i in 34:
		GameState.time += 1./30.
		o.tick(1./30.)
		if not w.headless:
			await get_tree().process_frame
	_expect(o._pass==(0 if w.headless else 1),"one visible flyover for the battle")
	_expect(h.hp<h.max_hp and p.hp<p.max_hp,"capital combat remains active")
	if not w.headless:
		o._shield(o._views[p.uid],false)
		_expect(o._views[p.uid].has_node("ShieldPulse"),"impact pulse on hull")
	await _shot("battle")
	h.hp = 1.
	o.tick(.25)
	_expect(o.ships.size()==1 and not o.ships.has(h),"destruction preserves combat outcome")
	_expect(z.fx_root.has_node("Reentry")!=w.headless,"visible atmospheric re-entry only")
	if not w.headless:
		for i in 25:
			await get_tree().process_frame
	await _shot("reentry")
	w.set_active_zone("earth")
	for i in 3:
		await get_tree().process_frame
	_expect(not z.fx_root.has_node("Reentry") and not z.fx_root.has_node("Flyover"),"passes cleaned when leaving planet")
	GameState.discover("chulak",GameState.STAGE_EXPLORED)
	_expect(o.hyperspace(p,"chulak")=="","jump away")
	o.tick(61.)
	_camera(z,z.gate_pos+Vector3.BACK*6.,50.)
	_expect(o.hyperspace(p,"abydos")=="","return journey")
	o.tick(61.)
	_expect(z.fx_root.has_node("Hyperspace")!=w.headless,"visible arrival opens a window")
	if not w.headless:
		for i in 14:
			await get_tree().process_frame
		await _shot("hyperspace")
		for i in 40:
			await get_tree().process_frame
		_expect(not z.fx_root.has_node("Hyperspace"),"window closes")
