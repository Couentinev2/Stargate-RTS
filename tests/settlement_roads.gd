extends Node
## The entire painted width must be clear at ground level through each settlement.
## In GPU mode also record the three districts from above, including the roof overhangs.
var failures:=0
var w: World

func _ready() -> void:
	GameState.headless=DisplayServer.get_name()=="headless"
	_run.call_deferred()

func _run() -> void:
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG]=true
	w=World.new()
	w.enable_ai=false
	w.with_ui=false
	add_child(w)
	w.set_process(false)
	w.cam.override_active=true
	for id:String in ["edora","kheb","langara"]:
		var z:PlanetZone=w.zones[id]
		var draft:=PlanetZone.new()
		draft.id=id
		var ctx:={"roads":[]}
		NewWorlds.layout(draft,ctx,id)
		for road:Array in ctx.roads:
			_walk(z,road[0],road[1],road[2])
		draft.free()
		print(id," · ",ctx.roads.size()," sections")
		if not GameState.headless:
			w.set_active_zone(id)
			z.reveal_all=true
			z.update_fog(true)
			z._apply_visibility()
			for label:Label3D in z.find_children("*","Label3D",true,false):
				label.layers=0
			var env:=w.world_env.environment
			env.fog_enabled=false
			env.volumetric_fog_enabled=false
			for key:String in ["village","beacon","gate"]:
				var target:Vector3=z.gate_pos+Vector3.BACK*32. if key=="gate" else z.poi[key]
				w.cam.focus=target
				var camera:=w.cam.camera
				camera.global_position=z.global_position+target+Vector3(0,128,16)
				camera.look_at(z.global_position+target)
				for i in 5: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("res://qa/screenshots/routes_"+id+"_"+key+".jpg",.96)
	w.queue_free()
	await get_tree().process_frame
	print("Settlement roads · ",failures," blocked sections")
	get_tree().quit(1 if failures else 0)

func _walk(z:PlanetZone,a:Vector3,b:Vector3,r:float) -> void:
	var count:=ceili(a.distance_to(b)*2.)
	var side:=a.direction_to(b).cross(Vector3.UP)
	for i in count+1:
		for ratio:float in [0.,-.5,.5,-1.,1.]:
			var pt:=a.lerp(b,float(i)/count)+side*(r-.05)*ratio
			if pt.distance_to(Vector3(z.gate_pos.x,0,z.gate_pos.z))<6.:
				continue
			if z.pos_blocked(pt):
				failures+=1
				print("BLOCKED ",z.id," ",a," -> ",b," at ",pt," d=",r*ratio)
				return
