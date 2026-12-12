extends "res://tests/sgc_visit.gd"
## Exercise a real Earth -> Chulak trip, with and without campaign reloads.
func _run() -> void:
	boot()
	await _trip()
	print("Phase ", checks, " checks / ", fails, " failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _trip() -> void:
	w.orion.tick()
	var team := w.orion.available(z)
	check(team.size() == 4, "Field team ready")
	if team.size() != 4: return
	check(not w.phase.blocked(team, "chulak").is_empty(), "MALP reconnaissance required")
	GameState.discover("chulak", GameState.STAGE_SCOUTED)
	GameState.discover("abydos", GameState.STAGE_SCOUTED)
	check(not w.phase.blocked(team, "abydos").is_empty(), "Neutral world excluded")
	var malp := w.spawn_unit("malp", "tauri", z, z.gate_pos + z.gate_dir * 13.0)
	check(not w.phase.dispatch([malp], "chulak").is_empty(), "MALP cannot use phase")
	var engineer := w.spawn_unit("engineer", "tauri", z, z.gate_pos + z.gate_dir * 15.0)
	check(w.phase.blocked([engineer], "chulak").is_empty(), "An engineer can travel alone")
	check(not w.phase.dispatch(team + [engineer], "chulak").is_empty(), "Limit of four")
	check(not w.phase.dispatch([engineer, engineer], "chulak").is_empty(), "A unit cannot count twice")
	check(w.phase.cooldown() == 0, "No charge spent on invalid order")
	var result: String = w.phase.dispatch(team, "chulak")
	check(result.is_empty(), "Order accepted " + result)
	if not result.is_empty(): return
	check(w.phase.cooldown() == 80 and not w.phase.dispatch([team[0]], "chulak").is_empty(), "Shared cooldown")
	check(team[0].state == Unit.S.GATE and not team[0].in_phase(), "Gate walk remains visible")
	var ch: PlanetZone = w.zones.chulak
	for i in 1000:
		w.sim_tick(0.05)
		if not ch.gate.arrivals.is_empty(): break
	check(not ch.gate.arrivals.is_empty(), "Passed through real gate")
	if ch.gate.arrivals.is_empty(): return
	var incoming: Unit = ch.gate.arrivals[0][0]
	var traveler := incoming.type_id
	check(incoming.in_transit and not incoming.in_phase(), "No clock inside vortex")
	var midtrip := SaveGame.capture(w)
	for i in 500:
		w.sim_tick(0.05)
		if w.orion.available(ch).size() == 4: break
	check(w.orion.available(ch).size() == 4, "All four arrived")
	if w.orion.available(ch).size() != 4: return
	for u: Unit in team:
		check(w.phase.active(u) and u.phase_until - GameState.time <= 22.001, "Phase for " + u.type_id)
	if not GameState.headless:
		await _preview(ch, team)
		return
	var enemy := w.spawn_unit("jaffa", "goauld", ch, team[0].position + ch.gate_dir * 4.0)
	ch.rebuild_hash()
	check(not ch.enemies_near(enemy.position, 12.0, "goauld").has(team[0]), "Hostiles ignore phased units")
	enemy.order_attack(team[0])
	check(enemy.target == null, "Cannot lock a phased target")
	team[0].order_move(ch.gate.rally_point(1))
	check(w.phase.active(team[0]) and not team[0]._auto_acquire(0.5), "Quiet walk")
	team[0].order_attack(enemy)
	check(not w.phase.active(team[0]) and ch.enemies_near(enemy.position, 12.0, "goauld").has(team[0]), "Combat breaks phase immediately")
	team[1].order_move(ch.gate.rally_point(2), false, true)
	check(not w.phase.active(team[1]), "Attack move breaks phase")
	team[2].order_hold()
	check(w.phase.active(team[2]), "Hold keeps phase")
	for i in 48: w.sim_tick(0.05)
	var until := team[3].phase_until
	var cd: int = w.phase.cooldown()
	boot(SaveGame.capture(w))
	var scout := w.orion.get_member("sg_scout")
	check(w.phase.active(scout) and is_equal_approx(until, scout.phase_until), "Reload preserves remaining duration")
	check(w.phase.cooldown() == cd and not w.phase.active(w.orion.get_member("sg_lead")), "Reload preserves cooldown and revealed status")
	for i in 450: w.sim_tick(0.05)
	check(not w.phase.active(scout) and scout.phase_until == 0.0, "Effect expires")
	for i in 1000:
		if w.phase.cooldown() == 0: break
		w.sim_tick(0.05)
	check(w.phase.cooldown() == 0, "New trip possible after recharge")
	check(not w.phase.dispatch([scout], "chulak").is_empty(), "Must depart from Earth")
	var workers := z.units.filter(func(u: Unit) -> bool: return u.faction == "tauri" and u.worker)
	check(w.phase.dispatch(workers.slice(0, 2), "chulak").is_empty(), "Two engineers sent")
	var worker: Unit = workers[0]
	var ordinary: Unit = workers[1]
	ordinary.order_stop()
	ordinary.order_gate("chulak")
	for i in 950:
		if worker.zone.id == "chulak" and ordinary.zone.id == "chulak": break
		w.sim_tick(0.05)
	check(ordinary.zone.id == "chulak" and not ordinary.in_phase(), "Cancelling a route discards its charge")
	check(worker.in_phase(), "Engineer concealed on arrival")
	if worker.in_phase():
		var site: Building = w.place_near("fob", "tauri", worker.zone, worker.position, false)
		worker.order_build(site)
		check(site != null and worker.state == Unit.S.BUILD and not worker.in_phase(), "Construction breaks phase")
	boot(midtrip)
	var restored := w.orion.get_member(traveler)
	check(w.phase.active(restored) and restored.zone.id == "chulak", "Mid-transit reload finishes passage")
	var start := restored.phase_until
	w.sim_tick(0.05)
	boot(SaveGame.capture(w))
	check(is_equal_approx(w.orion.get_member(traveler).phase_until, start), "Arrival charge cannot be replayed")

func _preview(ch: PlanetZone, team: Array) -> void:
	for i in 64: w.sim_tick(0.05)
	w.set_active_zone(ch.id)
	w.cam.override_active = true
	w.cam.dist = 34.
	w.cam.focus = ch.gate_pos + ch.gate_dir * 11.
	w.cam._apply()
	ch.update_fog(true)
	ch._apply_visibility()
	w.controller.select(team)
	w.phase.tick(0.05)
	await shot("phase")
