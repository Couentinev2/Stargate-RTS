extends "res://tests/sgc_visit.gd"
## Exercise the production model headlessly and the actual HUD via viewport input.

func _run() -> void:
	boot()
	GameState.factions.tauri.res.naquadah = 900.
	if GameState.headless:
		_model()
	else:
		await _controls()
	print("Production ", checks, " checks / ", fails, " failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _new(kind: String, x: float, depth := -60.) -> Building:
	return w.place_building(kind, "tauri", z, z.cell_of(Vector3(x,0,depth)), true)

func _model() -> void:
	var lab := _new("research_lab", -24.)
	check(lab.queue_unit("archaeologist").is_empty(), "first specialist")
	check(lab.queue_tech("research", "dialing_logs").is_empty(), "unique study")
	check(lab.queue_unit("archaeologist").is_empty(), "second specialist")
	check(not lab.cancel_at(-1) and not lab.cancel_at(3) and not lab.prioritize_at(0), "reject invalid slots")
	var paid := GameState.res("tauri", "naquadah")
	var study: Dictionary = lab.queue[1]
	check(lab.cancel_at(1) and lab.queue.size() == 2 and not GameState.flags.has("researching_dialing_logs"), "cancel middle project and release flag")
	check(is_equal_approx(GameState.res("tauri","naquadah"), paid + study.cost.naquadah), "refund exact paid cost")
	check(lab.queue_tech("research", "dialing_logs").is_empty(), "can restart cancelled project")
	var f: Dictionary = GameState.factions.tauri
	f.pop_cap = f.pop
	lab.tick(.2)
	check(lab.blocked_pop and lab.population_shortfall() == 1 and lab.queue[0].t == 0., "population lock before training")
	check(lab.prioritize_at(2) and not lab.blocked_pop, "research bypasses blocked unit")
	lab.tick(10.)
	check(lab.queue[0].t > 0. and lab.work_seconds_left(lab.queue[0]) == ceili((study.time-lab.queue[0].t)/GameState.research_speed("tauri")), "accurate study time")
	var studied: float = lab.queue[0].t
	f.pop_cap = f.pop + 10
	check(lab.prioritize_at(1) and GameState.flags.has("researching_dialing_logs"), "priority keeps study reservation")
	GameState.flags.merge({"orion_order":"train", "orion_zone":"abydos", "orion_until":GameState.time + 60.}, true)
	var q: Dictionary = lab.queue[0]
	check(lab._queue_speed(q) == 1., "bonus limited to its zone")
	GameState.flags.orion_zone = "earth"
	check(lab._queue_speed(q) == 1.5 and lab._queue_speed(lab.queue[1]) == GameState.research_speed("tauri"), "training bonus applies to recruits only")
	check(lab.work_seconds_left(q) == ceili(q.time / 1.5), "bonus reflected in countdown")
	GameState.flags.orion_until = GameState.time + 4.
	check(lab.work_seconds_left(q) == ceili(q.time - 2.), "bonus timeout reflected in countdown")
	lab.tick(2.)
	check(q.t == 3., "bonus actually advances training")
	GameState.flags.orion_until = GameState.time
	check(lab._queue_speed(q) == 1., "training bonus ends")
	var cell := lab.cell
	var expected := lab.queue.duplicate(true)
	boot(bytes_to_var(var_to_bytes(SaveGame.capture(w))))
	for b: Building in z.buildings:
		if b.cell == cell:
			lab = b
	check(is_instance_valid(lab) and lab.queue == expected, "all partial work restored after reload")
	check(lab.prioritize_at(1) and lab.queue[0].t == studied and lab.queue[1].t == 3., "resumed study preserves recruit progress")
	lab.cancel_last()
	check(lab.queue.size() == 2 and lab.queue[0].kind == "research", "existing Backspace still cancels tail")
	while not lab.queue.is_empty():
		lab.cancel_last()
	check(not lab.blocked_pop and not GameState.flags.has("researching_dialing_logs"), "no stale population or project lock")
	check(is_equal_approx(GameState.res("tauri","naquadah"),900.), "full refund after save and reload")

func _click(panel: SelectionPanel, p: Vector2, button: MouseButton) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = down
		ev.position = panel.global_position + p
		ev.global_position = ev.position
		get_viewport().push_input(ev, true)
	for i in 3:
		await get_tree().process_frame

func _controls() -> void:
	var panel: SelectionPanel = w.hud.sel_panel
	var a := _new("barracks",-24.)
	var b := _new("barracks",0.)
	var c := _new("barracks",24.)
	var d := _new("barracks",24.,-80.)
	var pc := w.controller
	w.cam.focus_sgc(true)
	_new("quarters",-24.,-80.)
	for soldier: String in ["rifleman","heavy","rifleman","heavy","rifleman"]:
		a.queue_unit(soldier)
	a.tick(6.)
	pc.select([a])
	w.hud._refresh()
	await shot("queue_single")
	check(panel._jobs.size() == 5, "five visible jobs")
	if panel._jobs.size() != 5:
		return
	var point: Vector2 = panel._jobs[1].rect.get_center()
	check(panel._get_tooltip(point).contains("Soutien lourd"), "slot-specific tooltip")
	await _click(panel,point,MOUSE_BUTTON_LEFT)
	check(a.queue[0].id == "heavy" and a.queue[1].t == 6., "click promotes with partial work preserved")
	await _click(panel,point,MOUSE_BUTTON_RIGHT)
	check(a.queue.size() == 4 and a.queue[1].t == 0., "right-click cancels a specific duplicate")
	GameState.factions.tauri.pop_cap = GameState.factions.tauri.pop + 1
	a.tick(.1)
	await shot("queue_blocked")
	check(a.blocked_pop, "blocked population shown")
	pc.select([a,b,c,d])
	for i in 6:
		pc.train_in_group("rifleman" if i % 2 else "heavy")
	w.hud._refresh()
	await shot("queue_group")
	check(panel._jobs.size() == 8 and panel._row_count == 4, "three simultaneous rows of four buildings")
	if panel._jobs.size() < 6:
		return
	var group_point: Vector2 = panel._jobs[5].rect.get_center()
	await _click(panel,group_point,MOUSE_BUTTON_RIGHT)
	check(a.queue.size() == 4 and b.queue.size() == 1 and c.queue.size() == 2 and d.queue.size() == 2, "group click affects only the chosen building")
	await _click(panel,point,MOUSE_BUTTON_WHEEL_DOWN)
	check(panel._first_row == 1 and panel._jobs.back().owner == d, "wheel reveals last building")
	# These two identical pending jobs compare equal by value, not by reference.
	d.cancel_at(0)
	d.queue_unit(d.queue[0].id)
	check(panel._job_at(panel._jobs.back().rect.get_center()).is_empty(), "stale job cannot cancel a replacement")
	await _click(panel,panel._slots[0][0].get_center(),MOUSE_BUTTON_LEFT)
	check(pc.selection == [b], "building portrait selects a single queue")
	var overlay: Control = w.hud.root.get_node("RallyOverlay")
	var goal := Vector3(-29., 0., -69.)
	pc._context_order(w.cam.to_screen(goal), false)
	z.update_fog(true)
	await shot("queue_rally")
	check(b.rally_set and overlay.routes.has(b.uid) and overlay.routes[b.uid].path.size() > 1, "selected building has a rally route")
	var previous := z.fog_vis.duplicate()
	z.fog_vis.fill(0)
	check(overlay._preview(b).size() == 1, "no route preview across fog")
	z.fog_vis = previous
	w.orion.tick()
	var team := w.orion.available(z)
	pc.select(team)
	await shot("queue_orion")
	check(overlay.routes.is_empty(), "rally route hidden with units selected")
	check(team.size() == 4 and panel._portraits.size() == 4 and not panel._portraits.values().has(null), "all four portraits")
	check(panel._slots.size() == 4, "four individual hero cards")
	if panel._slots.size() == 4:
		check(panel._get_tooltip(panel._slots[1][0].get_center()).contains(team[1].def.name), "tooltip identifies hero and ability")
		await _click(panel,panel._slots[1][0].get_center(),MOUSE_BUTTON_LEFT)
		check(pc.selection.size() == 1 and pc.selection[0] == team[1], "hero card selects its officer")
		await shot("queue_scholar")
		pc.select([team[0],team[1],z.units[0]])
		await shot("queue_mixed")
		check(panel._slots.size() == 3, "mixed group still selectable")
