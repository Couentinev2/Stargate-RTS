extends "res://tests/sgc_visit.gd"
## Filmed at 24 fps on a dedicated test map. Music and sounds mixed after capture.
const DIR := "res://qa/screenshots/sgc_frames/"
const DT := 1./24.
var visit: Tour
var frame:=0

func _run() -> void:
	if GameState.headless:
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600,900))
	boot()
	visit=w.hud.tour
	for id: String in ["sgc_return","kawoosh","chevron_lock","chevron","sgc_step"]:
		Audio._synth(id).save_to_wav(DIR+id+".wav")
	w.cam.override_active=true
	w.cam.input_enabled=false
	w.hud._refresh()
	for i in 18:
		await get_tree().process_frame
	# Establish the cutaway view with the actual HUD and entry point.
	for i in 72:
		_overview(Vector3(0.,0.,3.),Vector3(10.-i*.135,57.-i*.14,49.-i*.1))
		await _frame()
	visit.start()
	visit.set_process(false)
	z.gate.begin_incoming("abydos","tauri")
	z.gate.tick(2.4)
	await _sweep("gate",132,Vector3(-1.,0.,0.),Vector3(.15,0.,-1.5),.133,-.02,.14,.214)
	await _sweep("control",84,Vector3(-2.,0.,0.),Vector3(.27,0.,0.),.22,-.07,-.015,.08)
	visit.change_floor(27)
	await _sweep("briefing",96,Vector3(1.55,0.,.2),Vector3(-.3,0.,-.3),.22,-.046,-.156,-.046)
	await _sweep("office",66,Vector3(.85,0.,-.5),Vector3(-.4,0.,.55),-.27,.14,-.055,-.13)
	visit.change_floor(28)
	await _sweep("lab",60,Vector3(-.95,0.,.5),Vector3(.7,0.,-.55),-.35,.12,-.135,-.1)
	await _sweep("observation",60,Vector3(.75,0.,.35),Vector3(-.7,0.,-.44),.34,-.21,-.143,-.07)
	await _sweep("lift",54,Vector3(-2.,0.,1.),Vector3(-.3,0.,-.44),-.41,.018,-.09,.032)
	visit.finish()
	GameState.set_age("tauri",3)
	w.hud.root.hide()
	check(EarthSectors.open_sector(w,"D",true)=="","door opening")
	for i in 174:
		var u:=i/173.
		if i%3==0: z.update_fog(true)
		_overview(Vector3(0.,1.,76.),Vector3(6.-u*10.,46.-u*7.,29.-u*4.))
		await _frame()
	check(EarthSectors.is_open("D"),"D revealed")
	visit.start()
	visit.hide()
	await _sweep("gate",90,Vector3(0.,0.,-1.5),Vector3(0.,0.,-7.),0.,0.,.20,.33)
	print("SGC film ",frame," frames")
	get_tree().quit(1 if fails else 0)

func _overview(at: Vector3,off: Vector3) -> void:
	w.cam.focus=at
	w.cam.camera.global_position=z.global_position+at+off
	w.cam.camera.look_at(z.global_position+at)

func _sweep(id:String,n: int,offset1:Vector3,offset2:Vector3,from: float,to: float,p: float,q: float) -> void:
	visit.jump(id)
	var origin:=visit.feet
	var dir:=visit.heading
	for i in n:
		var u:=smoothstep(.0,1.,float(i)/(n-1))
		visit.heading=dir+lerpf(from,to,u)
		visit.pitch=lerpf(p,q,u)
		visit.feet=origin+offset1.lerp(offset2,u)
		visit._fade.modulate.a=maxf(0.,.65-i*.095)
		visit._sync_camera()
		# Advance the gate independently for the staged activation.
		z.gate.tick(DT)
		await _frame()

func _frame() -> void:
	await RenderingServer.frame_post_draw
	var path:=DIR+"%04d.jpg"%frame
	if get_viewport().get_texture().get_image().save_jpg(path,.965)!=OK:
		push_error("Unable to record "+path)
		get_tree().quit(1)
	frame+=1
	if frame%120==0: print("Recorded ",frame)
