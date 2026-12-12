extends Node
## Test the same command card and move orders used during play, including a
## full river crossing. Use -- --pictures for an additional visual tour.
var w: World
var z: PlanetZone
var pc: PlayerController
var group: Array = []
var failures := 0
var checks := 0
var bridge: Vector3

func _ready() -> void:
	GameState.headless = DisplayServer.get_name()=="headless"
	_test.call_deferred()

func _check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",label)

func _sim(seconds: float) -> void:
	for step in roundi(seconds*20):
		z.tick(.05,GameState.headless)

func _size(dests: Array) -> Vector2:
	var rect := Rect2(Vector2(dests[0].x,dests[0].z),Vector2.ZERO)
	for d: Vector3 in dests:
		rect = rect.expand(Vector2(d.x,d.z))
	return rect.size

func _hotkey() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	pc._key(key)

func _test() -> void:
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	add_child(w)
	w.set_process(false)
	w.set_active_zone("abydos")
	w.cam.override_active = true
	z = w.active_zone
	z.reveal_all = true
	z.update_fog(not GameState.headless)
	pc = PlayerController.new()
	w.add_child(pc)
	pc.setup(w)
	pc.set_process(false)
	bridge = z.poi.bridge
	for i in 10:
		var kind := ["heavy","rifleman","free_jaffa","engineer","rifleman"][i%5] as String
		var p := bridge+Vector3((i%5-2)*2,0,-27-2*floori(i/5.))
		var u := w.spawn_unit(kind,"tauri",z,p)
		u.stance = Unit.STANCE_HOLD_FIRE
		group.append(u)
	pc.select([group[0]])
	_check(not pc.get_commands().any(func(c: Dictionary)->bool: return c.id=="formation"),"single unit unchanged")
	pc.select(group)
	pc.set_group(1)
	var buttons := pc.get_commands().filter(func(c: Dictionary)->bool: return c.id=="formation")
	_check(buttons.size()==1 and buttons[0].hotkey=="F","command card")
	(buttons[0].fn as Callable).call()
	_check(pc.formation==Formation.Shape.LINE,"button cycles to line")
	pc.select_group(1)
	_check(pc.own_units().size()==10,"persistent group")
	var open := z.gate_pos+Vector3(0,0,34)
	var slowest := INF
	for u: Unit in group:
		slowest = minf(slowest,u.speed)
	var plans := []
	for mode in Formation.LABELS.size():
		var shape := Formation.plan(group,open,Vector3.BACK,mode)
		plans.append(_size(shape.dests))
		_check(shape.dests.size()==group.size() and shape.speed==slowest,"cohesive speed")
	print("Plan extents ",plans)
	_check(plans[1].x>plans[0].x and plans[1].y<plans[0].y,"line")
	_check(plans[2].x<plans[0].x and plans[2].y>plans[0].y,"column")
	_check(plans[3].length()>plans[0].length(),"loose")
	var on_bridge := Formation.plan(group,bridge,Vector3.BACK,Formation.Shape.LINE)
	var cells := {}
	for p: Vector3 in on_bridge.dests:
		_check(not z.pos_blocked(p) and not cells.has(z.cell_of(p)),"bridge slot free")
		cells[z.cell_of(p)] = true
	_check(_size(on_bridge.dests).x<plans[1].x,"narrow automatically")
	_hotkey()
	_check(pc.formation==Formation.Shape.COLUMN,"F cycles")
	pc._order_move(bridge,false,false)
	var goal := bridge+Vector3(0,0,28)
	_hotkey()
	pc._order_move(goal,true,true)
	_check(group[0].orders.size()==1 and group[0].orders.front().amove,"shift queue and attack move")
	var endpoints := []
	for u: Unit in group:
		endpoints.append(u.orders.front().pos)
	_hotkey()
	_check(pc.formation==Formation.Shape.GROUP and group[0].orders.size()==1,"cycles without replacing orders")
	_sim(6.)
	if "--pictures" in OS.get_cmdline_user_args():
		await _snapshot(bridge,Vector3(10,10,18),"bridge")
	_sim(29.)
	var errors := []
	for i in group.size():
		var u: Unit = group[i]
		errors.append(u.flat_dist(endpoints[i]))
		_check(u.position.z>bridge.z+14 and not z.pos_blocked(u.position),"crossed river")
	print("Arrival errors ",errors)
	_check(errors.max()<3.,"spread after leaving deck")
	_animation_test()
	if "--pictures" in OS.get_cmdline_user_args():
		await _portraits()
		await _command_card()
	print("FORMATIONS ",checks-failures,"/",checks)
	get_tree().quit(int(failures>0))

func _animation_test() -> void:
	var u: Unit = group[1]
	var vis := u.vis
	if not vis:
		vis = UnitVisual.new()
		u.add_child(vis)
		vis.build("rifleman","tauri")
	var hp := u.hp
	var base := vis.scale
	vis.fire()
	_check(vis._shot_t>0 and not vis._cur_anim.is_empty(),"attack begins")
	vis.hit()
	print("Response ",vis._impact_clip.track_get_path(1)," · ",vis._impact_bones.size()," bones")
	var motion := 0.
	for part: Array in vis._impact_bones:
		var q: Quaternion = part[2]*vis._impact_clip.rotation_track_interpolate(part[1],.12)
		motion += q.get_angle()
	print("Impact motion ",motion)
	_check(vis._impact_bones.size()>=3 and motion>.08,"animated torso response")
	for i in 15:
		vis.animate(.05,false,false)
	_check(vis._hit==0. and vis._cur_anim=="Pistol_Watch","recovery")
	for i in 60:
		vis.animate(.05,false,false)
	_check(vis._cur_anim=="Pistol_Idle" and vis.scale.is_equal_approx(base) and u.hp==hp,"idle, no stat or scale changes")

func _snapshot(p: Vector3,offset: Vector3,label: String) -> void:
	w.cam.focus = p
	w.cam.camera.global_position = z.global_position+p+offset
	w.cam.camera.look_at(z.global_position+p+Vector3.UP)
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1200,675)
	img.save_jpg("res://qa/screenshots/formation_%s.jpg"%label,.95)

func _portraits() -> void:
	for i in group.size():
		var u: Unit = group[i]
		u.set_selected(false)
		u.position = z.snap(bridge+Vector3((i%5-2)*2.25,0,2.-floori(i/5.)*3.))
		u.vis.rotation.y = .35
		u.vis.fire()
		if i%3==0:
			u.vis.hit()
		for j in 3+i%5:
			u.vis.animate(.032,false,false)
	await _snapshot(bridge,Vector3(4,4,10),"action")
	for u: Unit in group:
		for j in 16:
			u.vis.animate(.05,false,false)
	await _snapshot(bridge,Vector3(4,4,10),"recovery")

func _command_card() -> void:
	w.controller = pc
	w.hud = Hud.new()
	w.add_child(w.hud)
	w.hud.setup(w,pc)
	pc.select(group)
	_hotkey()
	w.hud._refresh()
	var button := false
	for item in w.hud.cmd_buttons:
		if item.cmd.get("id","")=="formation":
			button = item.icon_rect.texture!=null and item.key_label.text=="F"
	_check(button,"visible hotkey and layout icon")
	pc._order_move(bridge+Vector3(0,0,-8),false,false)
	await _snapshot(bridge,Vector3(2,22,26),"card")
