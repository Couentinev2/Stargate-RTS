extends Node
## Door state, covered storage and an in-flight unlock at save time.
var w: World
var failures:=0

func _ready() -> void:
	GameState.headless=DisplayServer.get_name()=="headless"
	_test.call_deferred()

func _check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ",what)
	failures+=0 if ok else 1

func _begin(data: Dictionary={}) -> void:
	if is_instance_valid(w):
		w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG]=true
	GameState.flags["sgc_visit_v1"]=true
	w=World.new()
	w.with_ui=false
	w.enable_ai=false
	w.load_data=data
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true
	w.zones.earth.update_fog(not w.headless)
	w.zones.earth._apply_visibility()

func _shot(name_id: String,p: Vector3,off: Vector3) -> void:
	var z: PlanetZone=w.zones.earth
	w.cam.focus=p
	w.cam.camera.global_position=z.global_position+p+off
	w.cam.camera.look_at(z.global_position+p)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame:=get_viewport().get_texture().get_image()
	frame.save_jpg("res://qa/screenshots/covers_"+name_id+".jpg",.96)

func _test() -> void:
	_begin()
	GameState.set_age("tauri",3)
	var z: PlanetZone=w.zones.earth
	var d: Dictionary=EarthSectors.SECTORS.D
	var f: Rect2=d.floor
	var center:=Vector3(f.get_center().x,0.,f.get_center().y)
	var sight:=hash(z.fog_exp)
	var floor_cells:=EarthSectors.buildable_cells(z)
	for id: String in ["B","C","D"]:
		var s: Dictionary=EarthSectors.SECTORS[id]
		_check(z.decor.has_node("Canvas_"+id)==(not w.headless) and z.pos_blocked(s.door),id+" drape on sealed floor")
		if not w.headless:
			var point:=Vector3(s.floor.get_center().x,1.,s.floor.get_center().y)
			await _shot(id,point,Vector3(5.,49.,32.))
	if not w.headless:
		await _shot("oblique",Vector3(76,2,0),Vector3(-26,22,32))
		await _shot("front",Vector3(0,1,67),Vector3(-7,11,20))
	_check(hash(z.fog_exp)==sight,"canvas reveals no terrain")
	var before:=GameState.res("tauri","naquadah")
	_check(EarthSectors.open_sector(w,"D")=="","sector D started")
	if w.headless:
		GameState.flags.erase("sector_D")
		GameState.flags["sector_opening_D"]=true
	else:
		await get_tree().create_timer(2.85).timeout
		await _shot("lift",center,Vector3(5,49,32))
		var cover:=z.decor.get_node("Canvas_D") as MeshInstance3D
		var shader:=cover.material_override as ShaderMaterial
		var lifted: float=shader.get_shader_parameter("opening")
		_check(lifted>0. and lifted<1.,"fold animation in progress")
		_check(z.in_sealed(center) and z.pos_blocked(d.door),"door blocks while canvas retracts")
	var data: Dictionary=bytes_to_var(var_to_bytes(SaveGame.capture(w)))
	if not w.headless:
		await get_tree().create_timer(3.).timeout
		_check(not z.decor.has_node("Canvas_D") and not z.in_sealed(center),"cloth removed after reveal")
		z.update_fog(true)
		z._apply_visibility()
		await _shot("open",center,Vector3(5,49,32))
		EarthSectors.open_sector(w,"C")
	_begin(data)
	z=w.zones.earth
	_check(GameState.res("tauri","naquadah")==before-50.,"paid once")
	_check(not GameState.flags.has("sector_opening_D") and EarthSectors.is_open("D"),"pending opening completes on load")
	_check(not z.decor.has_node("Canvas_D") and not z.in_sealed(center) and not z.pos_blocked(d.door),"floor unsealed after load")
	_check(EarthSectors.buildable_cells(z)>floor_cells,"restored floor buildable")
	_check(EarthSectors.open_sector(w,"D")!="" and EarthSectors.locked_reason("C")=="","no duplicate purchase")
	if not w.headless:
		await get_tree().create_timer(5.95).timeout
		_check(not EarthSectors.is_open("C") and z.decor.has_node("Canvas_C"),"abandoned tween isolated from new save")
	w.queue_free()
	await get_tree().process_frame
	print("COVERS failures ",failures)
	get_tree().quit(int(failures>0))
