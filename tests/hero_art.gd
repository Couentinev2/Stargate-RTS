extends Node3D
## Exercise actual skinned meshes, gear cache and work loops. GPU run also
## records full figures and close-ups for checking the command portraits.
const COSTUMES := ["sg_lead","sg_scholar","sg_medic","sg_scout","sg_general","archaeologist"]
var figures: Array[UnitVisual] = []
var checks:=0
var fails:=0
var cam: Camera3D

func _check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		push_error(label)

func _ready() -> void:
	_run.call_deferred()

func _lamp(rot: Vector3, tint: Color, power: float, shadow: bool=false) -> void:
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=rot
	sun.light_color=tint
	sun.light_energy=power
	sun.shadow_enabled=shadow
	sun.directional_shadow_max_distance=18.
	sun.shadow_bias=.016

func _studio() -> void:
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	var e:=env.environment
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#162030")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#c8d9ed")
	e.ambient_light_energy=.68
	e.tonemap_mode=Environment.TONE_MAPPER_ACES
	add_child(env)
	_lamp(Vector3(-28,-35,0),Color("#ffe6d8"),1.5,true)
	_lamp(Vector3(-12,34,0),Color("#d5edff"),.72)
	_lamp(Vector3(-28,149,0),Color("#7edaff"),2.5)
	Kit.box(self,Vector3(80,.1,10),Vector3(0,-.09,0),Kit.mat("qa_floor",Color("#303f50"),.7))
	cam=Camera3D.new()
	add_child(cam)
	cam.current=true

func _shot(label: String, p: Vector3, eye: Vector3, span: float) -> void:
	cam.set_orthogonal(span,.05,50.)
	cam.position=eye
	cam.look_at(p)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	_check(img.save_jpg("res://qa/screenshots/hero_"+label+".jpg",.96)==OK, "save "+label)

func _run() -> void:
	var gpu:=DisplayServer.get_name()!="headless"
	if gpu: _studio()
	var silhouettes: Array[Mesh]=[]
	for i in COSTUMES.size():
		var id: String=COSTUMES[i]
		var model:=UnitVisual.new()
		add_child(model)
		model.position=Vector3((i-2.5)*.99,0,0)
		model.build(id,"tauri")
		figures.append(model)
		_check(model._cfg!=UnitVisual.RIG.rifleman,id+" distinct profile")
		_check(model._gear_mi.mesh.get_surface_count()>0 and not silhouettes.has(model._gear_mi.mesh),id+" distinct gear")
		_check(model._gear_mi.skin.get_bind_count()>=9,id+" follows rig")
		silhouettes.append(model._gear_mi.mesh)
		var copy:=UnitVisual.new()
		add_child(copy)
		copy.build(id,"tauri")
		_check(copy._gear_mi.mesh==model._gear_mi.mesh,id+" shared gear mesh")
		if id in ["sg_medic","sg_scholar","archaeologist"]:
			_check(copy._palm.mesh==model._palm.mesh and not copy._palm.visible,id+" stows equipment")
			copy._work=1.
			copy.animate(.1,false,false)
			_check(copy._palm.visible and copy._palm.mesh==copy._tool_mesh,id+" working tool")
			copy.fire()
			_check(copy._palm.visible and copy._palm.mesh==copy._combat_mesh,id+" interruption")
		copy.free()
	if gpu:
		await _shot("lineup",Vector3.UP*1.27,Vector3(0,1.64,5),3.42)
		for f in figures: f.rotation_degrees.y=151.
		await _shot("packs",Vector3.UP*1.45,Vector3(0,3.65,5),3.4)
		for f in figures: f.rotation_degrees.y=17.
		for i in 3:
			var x:=(i-1)*1.98
			await _shot("faces_"+str(i),Vector3(x,2.02,0),Vector3(x,2.06,3.5),1.08)
	for f in figures:
		f._work=2.
		for k in 45: f.animate(1./30.,false,false)
		_check(f._ap.current_animation==f._cfg.get("work","Interact"),f._type+" work pose")
	if gpu:
		await _shot("work",Vector3.UP*1.14,Vector3(0,3.42,5),3.44)
		for f in figures:
			f.rotation_degrees.y=30
			for k in 90:
				f.position.z+=.12
				f.animate(1./30.,true,false)
			f.position.z=0.
		await _shot("field",Vector3.UP*1.17,Vector3(0,6.5,5),4.28)
		await _group_shot()
	print("Wardrobe ",checks," checks / ",fails," failures")
	get_tree().quit(1 if fails else 0)

func _group_shot() -> void:
	# Stage the five officers using the production gate, gantries and floor.
	var hall:=Node3D.new()
	add_child(hall)
	var setpiece:=preload("res://scripts/world/sgc_interior.gd").new()
	setpiece.hall(hall)
	var gate:=Node3D.new()
	add_child(gate)
	gate.position.z=-11.1
	setpiece.ramp(gate,[])
	var lights: Array=[]
	var center:=Vector3.UP*Stargate.CENTER_Y
	preload("res://scripts/world/gate_casting.gd").assemble(gate,center,Stargate.CHEVRON_ANGLES,lights,[])
	for n in range(7): lights[n].emission_energy_multiplier=3.4
	var horizon:=MeshInstance3D.new()
	gate.add_child(horizon)
	horizon.position=center
	var field:=QuadMesh.new()
	field.size=Vector2.ONE*(2.*Stargate.R_IN+.1)
	horizon.mesh=field
	var portal:=ShaderMaterial.new()
	portal.shader=preload("res://shaders/event_horizon.gdshader")
	horizon.material_override=portal
	Kit.box(self,Vector3(54,.1,24),Vector3(0,-.08,-9),setpiece.walk)
	_lamp(Vector3(-2,4,0),Color("#fff4ed"),.82)
	for f in figures:
		for part in f.find_children("*","MeshInstance3D",true,false):
			part.layers=2
	for light in find_children("*","DirectionalLight3D",true,false):
		light.light_energy*=.61
		light.light_cull_mask=2
	for lamp in hall.find_children("*","OmniLight3D",true,false):
		lamp.light_energy*=.58
		lamp.light_cull_mask=1
	var env:=find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment
	env.environment.ambient_light_energy=.28
	env.environment.tonemap_exposure=.87
	env.environment.glow_enabled=true
	env.environment.glow_intensity=.6
	Kit.omni(gate,Vector3(0,4.7,1.),Color("#89caff"),4.,10.)
	Kit.omni(hall,Vector3(0,8,-19.),Color("#b7d7ff"),5.,11.)
	figures[-1].hide()
	for n in 5:
		var f:=figures[[3,1,4,0,2][n]]
		f.position=Vector3((n-2)*.945,0,-absf(n-2)*.5)
		if n in [1,3]: f.position.x*=1.034
		f.rotation_degrees.y=[33.,27.,10.,-14.,-18.][n]
		f._play(f._cfg.idle,0.)
		f._ap.seek(.68+.11*n,true)
	var optics:=CameraAttributesPractical.new()
	cam.attributes=optics
	optics.dof_blur_far_enabled=true
	optics.dof_blur_far_distance=9.
	optics.dof_blur_far_transition=6.5
	optics.dof_blur_amount=.09
	cam.set_perspective(21.,.05,80.)
	cam.position=Vector3(0,.80,6.5)
	cam.look_at(Vector3(0,1.93,0))
	for i in 9: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var group:=get_viewport().get_texture().get_image()
	_check(group.save_jpg("res://qa/screenshots/hero_team.jpg",.97)==OK,"Team photo")
