extends Node
## Layout regression and walk-through from the ordinary HUD.
const Plan := preload("res://scripts/world/sgc_layout.gd")
const Tour := preload("res://scripts/ui/sgc_visit.gd")
var w: World
var z: PlanetZone
var checks:=0
var fails:=0

func _ready() -> void:
	GameState.headless=DisplayServer.get_name()=="headless"
	_run.call_deferred()

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		push_error(label)
		fails+=1
	else:
		print("PASS ",label)

func boot(data := {}, legacy := false) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	if not legacy:
		GameState.flags[GalaxyCampaign.FLAG]=true
	GameState.flags[GalaxyCampaign.PROLOGUE]="done"
	w=World.new()
	w.load_data=data
	w.with_ui=not GameState.headless
	w.enable_ai=false
	add_child(w)
	z=w.zones.earth
	w.set_process(false)
	w.cam.override_active=false
	z.update_fog(not GameState.headless)
	z._apply_visibility()

func shot(label: String) -> void:
	for i in 13:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_jpg("res://qa/screenshots/base_"+label+".jpg",.97)==OK,"shot "+label)

func _run() -> void:
	boot()
	if GameState.headless:
		_layout()
	else:
		await _visit()
	print("Base ",checks," checks / ",fails," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func connected(a:Vector3,b: Vector3) -> bool:
	var start:=z.nearest_free_cell(z.cell_of(a))
	var end:=z.nearest_free_cell(z.cell_of(b))
	return z.cell_center(start).distance_to(a)<3. and z.cell_center(end).distance_to(b)<3. and not z.astar.get_id_path(start,end,false).is_empty()

func _layout() -> void:
	var command:=z.command_building("tauri")
	check(command!=null and command.position==Vector3(0.,0.,12.),"headquarters aligned with gate")
	var floor_size:=EarthSectors.buildable_cells(z)
	check(floor_size>190,"floor available for expansion "+str(floor_size))
	for u: Unit in z.units:
		check(not z.pos_blocked(u.position) and connected(u.position,Vector3(0.,0.,-5.)),u.type_id+" can reach gate")
	for key: String in Plan.Wings.landmarks():
		check(connected(Vector3.ZERO,Plan.Wings.landmarks()[key]),key+" connected")
	for id: String in ["research_lab","barracks","quarters","infirmary","armory","requisitions","fabrication","naq_generator"]:
		var cell:=w.find_site(id,"tauri",z,Vector3(18,0,12),true)
		check(cell.x>=0,id+" buildable")
	for id: String in ["B","C","D"]:
		var rect:Rect2=EarthSectors.SECTORS[id].floor
		var p:=Vector3(rect.get_center().x,0.,rect.get_center().y)
		check(not connected(Vector3.ZERO,p),id+" locked")
		GameState.set_age("tauri",3)
		check(EarthSectors.open_sector(w,id,true)=="" and connected(Vector3.ZERO,p),id+" connected")
	var data:=SaveGame.capture(w)
	boot(bytes_to_var(var_to_bytes(data)))
	check(z.command_building("tauri").position==z.poi.command and GameState.flags.has(Plan.FLAG),"new base survives saves")
	check(connected(Vector3.ZERO,Vector3(0,0,71)),"tunnel open on load")
	# A legacy campaign is reconstructed with the original seed space.
	boot({},true)
	GameState.flags[GalaxyCampaign.FLAG]=true
	var original:=z.command_building("tauri").position
	var original_walls:=z.resources.size()
	boot(bytes_to_var(var_to_bytes(SaveGame.capture(w))))
	check(z.poi.command==Vector3(17,0,-17) and z.command_building("tauri").position==original and z.resources.size()==original_walls,"existing map retains headquarters and mineable walls")

func key(k: Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	Input.parse_input_event(e)
	await get_tree().process_frame
	e=InputEventKey.new()
	e.keycode=k
	Input.parse_input_event(e)
	await get_tree().process_frame

func _visit() -> void:
	var t:=w.hud.tour as Tour
	var home:=w.cam.camera.global_transform
	w.controller.select([z.units[0]])
	w.hud._refresh()
	await shot("rts")
	check(t.entry.visible and not t.active,"visit offered only on surface of earth")
	await key(KEY_F11)
	check(w.paused and t.active and t.camera.current and t.level==28,"F11 enters visit")
	await shot("gate")
	t.walk(Vector2(0,-70))
	check(t.feet.z > -15.6 and t.feet.z < -14.,"stop at gate threshold")
	t.jump("gate")
	t.walk(Vector2(11.,0.))
	t.walk(Vector2(0.,12.7))
	t.walk(Vector2(-11.,0.))
	check(t.feet.distance_to(Plan.Decks.spawn(28))<.1,"walk to control via the east passage")
	t.walk(Vector2(-11.,0.))
	t.walk(Vector2(0.,8.85))
	t.walk(Vector2(-7.25,0.))
	t.walk(Vector2(0.,2.2))
	check(t.feet.distance_to(Plan.Wings.landmarks().observation)<.1,"walk from control to observation")
	t.walk(Vector2(0.,3.))
	t.walk(Vector2(-9.75,0.))
	t.walk(Vector2(0.,-4.))
	check(t.feet.distance_to(Plan.Wings.landmarks().lab)<.1,"enter laboratory from observation")
	t.jump("control")
	await shot("control")
	t.walk(Vector2(1.,0))
	var old:=t.feet
	await key(KEY_TAB)
	check(t.level==27 and t.camera.position.y>6.,"Tab enters briefing")
	await shot("briefing")
	t.walk(Vector2(0,-100.))
	check(t.feet.z>15.4,"no walking through the table")
	t.walk(Vector2(-5.2,0.))
	t.walk(Vector2(0.,5.))
	check(t._location()=="Bureau du général","walk through briefing into office")
	t._buttons[28].pressed.emit()
	check(t.level==28 and old.is_equal_approx(t.feet),"one click restores previous floor and position")
	for id: String in t.PLACES:
		t.jump(id)
		check(t.clear_at(t.feet),id+" viewpoint on clear ground")
		if id not in ["gate","control","briefing"]:
			await shot(id)
	t.jump("lift")
	check(t._transfer.visible,"elevator prompt at shortcut")
	t.walk(Vector2(0.,-3.))
	await key(KEY_E)
	check(t.level==27 and t.clear_at(t.feet) and t._link()=="Ascenseur","elevator goes up")
	t._transfer.pressed.emit()
	check(t.level==28 and t.clear_at(t.feet) and t._link()=="Ascenseur","elevator goes down")
	t.jump("control")
	t.walk(Vector2(5.3,0.))
	await key(KEY_E)
	check(t.level==27 and t.clear_at(t.feet) and t._link()=="Escalier","spiral staircase goes up")
	await key(KEY_E)
	check(t.level==28 and t.clear_at(t.feet) and t._link()=="Escalier","spiral staircase goes down")
	t.jump("gate")
	t.walk(Vector2(90.,0.))
	check(t.feet.x<=52. and t.feet.x>48.,"locked B stops the visitor")
	await key(KEY_ESCAPE)
	check(not w.paused and not t.active and w.cam.camera.current and w.cam.camera.global_transform.is_equal_approx(home),"Escape restores the tactical view")
	check(w.controller.own_units().size()==1 and not z.decor.get_node("Visite").visible,"selection retained, ceilings off")
	w.set_active_zone("abydos")
	check(not t.entry.visible,"no visit on Abydos")
	w.set_active_zone("earth")
	w.user_paused=true
	t.entry.pressed.emit()
	check(t.active,"enter with the mouse")
	t.finish()
	check(w.user_paused and not w.paused,"existing tactical pause preserved")
