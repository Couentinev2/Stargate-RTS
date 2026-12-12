extends Node
## GPU regression tour. Run at 24 fps, with -- --film to capture every frame.
## Only the viewed planet is revealed. No save or simulation timers run here.
const Art := preload("res://scripts/world/offworld.gd")
const Site := preload("res://scripts/world/gate_site.gd")
const Life := preload("res://scripts/world/planet_life.gd")
const DIRECTORY := "res://qa/screenshots/"
const FRAMES := 84
const SHOTS := [
	# ID, landmark or gate, target offset, first and last camera offsets, caption
	["abydos","",Vector3(0,4.4,0),Vector3(-9,3.3,21),Vector3(-3,1.1,17),"Abydos","La Porte du désert"],
	["abydos","nagada",Vector3(-1,1.48,0),Vector3(6,14,16),Vector3(3,8,11),"Abydos","Le marché de Nagada"],
	["chulak","",Vector3(0,4,5),Vector3(-6,15,34),Vector3(4,9,28),"Chulak","La voie des Jaffas"],
	["chulak","village",Vector3(0,2,0),Vector3(14,26,23),Vector3(4,19,21),"Chulak","Le village de la résistance"],
	["tollan","city",Vector3(0,6,0),Vector3(26,23,32),Vector3(13,18,31),"P3R-636","Les fonderies de naquadah"],
	["heruur","",Vector3(0,5,17),Vector3(-6,17,34),Vector3(5,11,31),"Domaine de Heru’ur","Les gardiens du seuil"],
	["heliopolis","ruins",Vector3(0,9.,0),Vector3(18,23,43),Vector3(4,12,36),"Héliopolis","Les archives des Quatre"],
	["cimmeria","",Vector3(0,4.25,0),Vector3(7,3.4,23),Vector3(-4,1.2,19),"Cimméria","Au bord du fjord"],
	["cimmeria","village",Vector3(0,2,1),Vector3(18,21,31),Vector3(6,17,25),"Cimméria","Les maisons longues"],
	["tollana","city",Vector3(0,10,0),Vector3(52,38,47),Vector3(31,32,55),"Tollana","La cité du Conseil"],
	["nox","",Vector3(0,4.1,3),Vector3(-6,6,25),Vector3(3,3,21),"Monde des Nox","La clairière"],
	["nox","grove",Vector3(0,4,0),Vector3(-4,21,9),Vector3(2,16,6),"Monde des Nox","Le cœur de la forêt"],
	["edora","village",Vector3(0,3,-3),Vector3(24,24,38),Vector3(8,14,29),"Édora","Le pacte des moissons"],
	["edora","beacon",Vector3(0,3,-3),Vector3(17,20,26),Vector3(5,10,21),"Édora","La pluie de feu"],
	["kheb","village",Vector3(0,6,-6),Vector3(-21,23,35),Vector3(-8,14,27),"Kheb","Le chemin des lanternes"],
	["langara","village",Vector3(0,4,-10),Vector3(18,23,40),Vector3(8,17,31),"Langara","La gare de Kelowna"],
	["langara","beacon",Vector3(0,4,-10),Vector3(16,23,41),Vector3(-6,15,30),"Langara","La centrale"],
]
var w: World
var failures := 0
var checks := 0
var title: Label
var subtitle: Label
var caption: Control

func _ready() -> void:
	_run.call_deferred()

func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		push_error(what)
		failures += 1

func _caption() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	caption = Control.new()
	canvas.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := TextureRect.new()
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0,Color(.005,.017,.031,.84))
	tex.gradient.set_color(1,Color(.005,.017,.031,0))
	tex.fill_from = Vector2(.5,1)
	tex.fill_to = Vector2(.5,.745)
	shade.texture = tex
	caption.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var accent := ColorRect.new()
	accent.position = Vector2(72,caption.size.y-134)
	accent.size = Vector2(5,77)
	accent.color = Color("#edaf61")
	caption.add_child(accent)
	title = Label.new()
	subtitle = Label.new()
	for line: Label in [title,subtitle]:
		caption.add_child(line)
		line.position = Vector2(99,caption.size.y - (151 if line==title else 98))
		line.add_theme_font_override("font", UiTheme.font_semi() if line==title else UiTheme.font_regular())
		line.add_theme_font_size_override("font_size", 45 if line==title else 28)
		line.add_theme_color_override("font_shadow_color",Color(0,0,0,.6))
		line.add_theme_constant_override("shadow_offset_y",2)
		line.add_theme_constant_override("shadow_offset_x",1)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Planet art tests require a rendering device.")
		get_tree().quit(1)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600,900))
	var film := "--film" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY + "voyage_frames"))
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags["langara_power"]=true
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	add_child(w)
	w.set_process(false)
	w.cam.override_active = true
	var camera := w.cam.camera
	_caption()
	# Omit the player-facing locator beams from establishing shots.
	for artifact in w.artifacts:
		if is_instance_valid(artifact.beam):
			artifact.beam.hide()
	var viewed := {}
	var last: Life
	check(w.zones.earth.decor.get_node_or_null("PlanetLife") == null,"No settlers in the SGC")
	check(is_equal_approx(Site.elevation(Vector3.ZERO),1.26),"Landing meets the lower edge of the horizon")
	check(Site.elevation(Vector3(0,0,6)) == 0.,"Staircase ends at ground level")
	for index in SHOTS.size():
		var shot: Array = SHOTS[index]
		var id: String = shot[0]
		var z: PlanetZone = w.zones[id]
		var gate: Stargate = z.gate
		var life := z.decor.get_node("PlanetLife") as Life
		var anchor: Vector3 = z.gate_pos if shot[1] == "" else z.snap(z.poi[shot[1]])
		var point: Vector3 = z.global_position + anchor + shot[2]
		w.set_active_zone(id)
		w.cam.focus = anchor
		var before := [z.units.size(), z.buildings.size(), z.resources.size(), hash(z.occ), hash(z.solid)]
		if not viewed.has(id):
			viewed[id] = true
			check(last == null or not last.is_processing(),"Inactive inhabitants sleep")
			last = life
			check(life.is_processing() and not life._flights.is_empty(),id+" has active aerial life")
			check(gate.rig.has_node("Threshold") and gate.rig.has_node("DHD"),id+" gateway complete")
			check(gate.rig.find_children("*","CollisionObject3D",true,false).is_empty(),id+" no visual colliders")
			check(z.terrain_mi.material_override.get_shader_parameter("landscape_style") == Art.LANDS[id][0],id+" local terrain")
			check(not life._seen(z.gate_pos,camera),id+" respects unseen terrain")
			z.reveal_all = true
			z.update_fog(true)
			w.paused = true
			var old_time := life._time
			await get_tree().process_frame
			await get_tree().process_frame
			check(old_time == life._time,id+" paused")
			w.paused = false
		title.text = str(shot[5]).to_upper()
		subtitle.text = shot[6]
		camera.global_position = point + shot[3]
		camera.look_at(point)
		for i in 6:
			await get_tree().process_frame
		if index == 0:
			gate.begin_incoming("earth","tauri")
			gate.tick(4.47)
			check(gate.marker.visible,"Incoming danger stripe is visible")
		var sample_count := FRAMES if film else 3
		for frame in sample_count:
			var t := float(frame)/(sample_count-1)
			camera.global_position = point + (shot[3] as Vector3).lerp(shot[4],t)
			camera.look_at(point)
			if index == 0:
				if film:
					gate.tick(1./24.)
				elif frame > 0:
					for i in 42:
						gate.tick(1./24.)
			caption.visible = film
			caption.modulate.a = smoothstep(0.,.12,t)*(1.-smoothstep(.87,1.,t))
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var name := "voyage_frames/frame_%04d" % (index*FRAMES+frame) if film else "tour_%02d_%d" % [index,frame]
			check(img.save_jpg(DIRECTORY+name+".jpg",.94) == OK,"Write "+name)
		if index == 0:
			check(gate.horizon.visible and not gate.marker.visible,"Wormhole and danger stripe alternate")
		check(life._time>0.,id+" advancing")
		check(before == [z.units.size(),z.buildings.size(),z.resources.size(),hash(z.occ),hash(z.solid)],id+" visual population independent of entities and navigation")
		print("Checked ",id," ",shot[1])
	check(viewed.size() == Art.LANDS.size(),"Every planetary environment rendered")
	w.queue_free()
	await get_tree().process_frame
	print("Planet art: ",checks," checks / ",failures," failures")
	get_tree().quit(1 if failures else 0)
