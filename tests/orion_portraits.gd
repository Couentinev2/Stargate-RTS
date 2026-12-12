extends Node
## Render portraits from the playable rigs, with a small, dedicated studio.
const Orion=preload("res://scripts/campaign/orion.gd")
const DIR="res://assets/portraits/"
func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	seed(712)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var frame:=SubViewport.new()
	frame.size=Vector2i(384,384)
	frame.own_world_3d=true
	frame.transparent_bg=true
	frame.msaa_3d=Viewport.MSAA_8X
	frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(frame)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color("#e0edff")
	sky.environment.ambient_light_energy=.52
	sky.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	frame.add_child(sky)
	var cam:=Camera3D.new()
	frame.add_child(cam)
	cam.fov=23.
	for spec:Array in [[Vector3(-41,-34,0),Color("#ffe8ce"),1.75],[Vector3(-28,138,0),Color("#85e0ff"),4.1],[Vector3(10,50,0),Color("#aad7fc"),.45]]:
		var lamp:=DirectionalLight3D.new()
		frame.add_child(lamp)
		lamp.rotation_degrees=spec[0]
		lamp.light_color=spec[1]
		lamp.light_energy=spec[2]
		lamp.shadow_enabled=true
	for i in 5:
		var id:String=(Orion.TEAM+["sg_general"])[i]
		var actor:=UnitVisual.new()
		frame.add_child(actor)
		actor.build(id,"tauri")
		actor.rotation_degrees.y=[-19.,16.,-14.,15.,-10.][i]
		actor._ap.seek(.39,true)
		var color:Color=Orion.COLORS[i]
		sky.environment.background_color=Color("#203347").lerp(color,.26)
		var height:=float([2.059,2.11,2.07,2.11,2.036][i])
		cam.position=Vector3(0,height-.005,1.96)
		cam.look_at(Vector3(0,height,0))
		for t in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img:=frame.get_texture().get_image()
		img.resize(224,224,Image.INTERPOLATE_LANCZOS)
		if img.save_png(DIR+id+".png")!=OK:
			get_tree().quit(1)
			return
		print("PORTRAIT ",id)
		actor.queue_free()
		await get_tree().process_frame
	get_tree().quit()
