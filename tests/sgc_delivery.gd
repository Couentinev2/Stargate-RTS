extends Node
## Exercise actual worker movement, not just the pathfinder's nearest free tile.

var failures := 0

func _ready() -> void:
	GameState.headless = true
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	var w := World.new()
	w.with_ui = false
	w.enable_ai = false
	add_child(w)
	w.set_process(false)
	var earth: PlanetZone = w.zones.earth
	var hq: Building = earth.command_building("tauri")
	var engineer: Unit = earth.units[0]
	for p: Vector3 in [Vector3(25, 0, 12), Vector3(-11, 0, 11), Vector3(24, 0, 16), Vector3(0, 0, 33)]:
		engineer._clear_orders()
		engineer.position = p
		engineer.carry_kind = "materials"
		engineer.carry_amt = 10.
		engineer.state = Unit.S.RETURN
		for i in 300:
			earth.tick(.05, true)
			if engineer.carry_amt == 0.:
				break
		_check(engineer.carry_amt == 0. and hq.edge_dist(engineer.position) <= 2.1, "dropoff from %s" % p)
		engineer.position = p
		hq.hp = hq.max_hp - 100.
		engineer.order_build(hq)
		for i in 300:
			earth.tick(.05, true)
			if hq.hp >= hq.max_hp:
				break
		_check(hq.hp >= hq.max_hp, "repair from %s" % p)
	w.queue_free()
	await get_tree().process_frame
	print("SGC delivery failures ", failures)
	get_tree().quit(int(failures > 0))

func _check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1
