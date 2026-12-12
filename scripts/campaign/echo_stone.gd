extends Node3D
## Two halves of an Ancient astrolabe. Graphical only, driven by simulation time.
const Detail := preload("res://scripts/world/static_detail.gd")
const BLUE := Color("#58ecff")
const GOLD := Color("#ffbd55")
var _sphere := Node3D.new()
var _hoop := Node3D.new()
var _gem := Node3D.new()
var _runes: Array[MeshInstance3D] = []
var _lit := StandardMaterial3D.new()
var _dark: StandardMaterial3D
var _light: OmniLight3D
var _age := 0.
var _opened := 0.
var _guide: Node3D

func setup(z: PlanetZone, p: Vector3) -> void:
	z.decor.add_child(self)
	name = "Astrolabe"
	position = p
	visible = false
	var snow := z.id=="cimmeria"
	var frame := Node3D.new()
	add_child(frame)
	var basalt := Kit.tmat("echo_basalt","rock_grey",Color("#324a58"),.47,.18)
	var patina := Kit.mat("echo_patina",Color("#3a787a"),.42,.57)
	var trim := Kit.mat("echo_brass",Color("#e4b55e"),.31,.86)
	var stone := Kit.tmat("echo_north" if snow else "echo_sand","rock_grey",Color("#a9babc" if snow else "#dfb781"),.38)
	_dark = Kit.mat("echo_dark",Color("#17373d"),.23,.45)
	_lit.emission_enabled = true
	_lit.roughness = .19
	_lit.metallic = .28
	Kit.cyl(frame,2.75,1.1,Vector3.DOWN*.32,stone,12,.9)
	Kit.cyl(frame,2.37,.2,Vector3.UP*.27,basalt,12,.96)
	Kit.torus(frame,1.86,1.95,Vector3.UP*.39,trim)
	Kit.cyl(frame,1.1,1.4,Vector3.UP*.98,basalt,8,.68)
	Kit.cyl(frame,1.12,.23,Vector3.UP*1.68,trim,8)
	Kit.cyl(frame,1.04,.21,Vector3.UP*1.83,patina,8,.85)
	for side: int in [-1,1]:
		var fork := Node3D.new()
		frame.add_child(fork)
		fork.position = Vector3(1.3*side,.37,0)
		fork.rotation_degrees.z = -16.*side
		Kit.pyramid(fork,1.15,4.7,1.1,Vector3.ZERO,basalt,.29)
		Kit.cyl(fork,.38,.92,Vector3.UP*4.77,trim,4,.01)
		for j in 7:
			Kit.box(fork,Vector3(.42-j*.028,.086,.065),Vector3(0,.32+j*.55,.53-j*.047),trim)
	add_child(_sphere)
	_sphere.position = Vector3.UP*3.5
	_sphere.add_child(_hoop)
	Kit.torus(_sphere,1.71,1.93,Vector3.ZERO,patina,Vector3(90,0,0))
	Kit.torus(_sphere,1.65,1.72,Vector3.ZERO,trim,Vector3(90,0,0))
	for i in 18:
		var a := i*TAU/18.
		var v := Vector3(sin(a),cos(a),0)
		Kit.box(_sphere,Vector3(.11,.29,.21),v*1.81,trim,Vector3(0,0,-i*20))
		if i%3==0:
			_runes.append(Kit.box(_sphere,Vector3(.26,.26,.27),v*1.8,_dark,Vector3(0,0,45.)))
	Kit.torus(_hoop,1.17,1.3,Vector3.ZERO,trim,Vector3(60,0,0))
	Kit.torus(_hoop,.87,.96,Vector3.ZERO,patina,Vector3(10,0,0))
	_sphere.add_child(_gem)
	for end: float in [-1.,1.]:
		Kit.cyl(_gem,.49,.89,Vector3.UP*.445*end,_lit,6,.015,Vector3(90.-90.*end,0,0))
	_light = Kit.omni(self,_sphere.position,BLUE,1.8,7.)
	Detail.batch(frame)
	if snow:
		_guide = preload("res://scripts/world/native_resident.gd").new()
		add_child(_guide)
		_guide.prepare("cimmeria",2,.17)
		_guide.position = z.snap(p+Vector3(-2.3,0,2.3))-p
		_guide.rotation.y = 1.12

func step(dt: float, opened: bool, progress: float, warm: bool) -> void:
	_age += dt
	_opened = move_toward(_opened,1. if opened else 0.,dt*1.35)
	var colour := GOLD if warm and _guide!=null else BLUE
	_lit.albedo_color = colour
	_lit.emission = colour
	_lit.emission_energy_multiplier = .47 + _opened*1.5 + sin(_age*3.)*.23
	_light.light_color = colour
	_light.light_energy = .85 + _opened*1.9 + sin(_age*3.)*.4
	_sphere.position.y = 3.55 + _opened*.65 + sin(_age*2.)*.085
	_gem.rotation.y = _age
	_hoop.rotation = Vector3(_age*.56,_age*.8,.41)
	_sphere.rotation.y = .21 + sin(_age*.42)*.25
	for i in _runes.size():
		var on := opened or i < floori(progress*6.) or (progress==0. and i==int(_age*1.8)%6)
		_runes[i].material_override = _lit if on else _dark
	if _guide != null:
		_guide.step(dt,"Idle",.96)
