extends Node3D
## A local banner, distinct from the planetary command marker.
const Detail := preload("res://scripts/world/static_detail.gd")
const COLOURS := {"apophis":"bd4237", "heruur":"ffaf33", "rebels":"49e9a3", "tauri":"36c1ff", "":"98a6b2"}
var _inscription: Label3D
var _vane := ShaderMaterial.new()
var _light := StandardMaterial3D.new()
var _stones: Array[MeshInstance3D] = []
var _off: Material
var _colour := "-"

func setup(z: PlanetZone, p: Vector3) -> void:
	name = "MiningStandard"
	z.decor.add_child(self)
	position = p
	var frame := Node3D.new()
	add_child(frame)
	var bronze := Kit.mat("frontier_bronze",Color("#ae8851"),.44,.69)
	var dark := Kit.tmat("frontier_foot","rock_grey",Color("#454148"),.32,.23)
	var gilt := Kit.mat("frontier_trim",Color("#efc58d"),.3,.55)
	_off = Kit.mat("frontier_ring",Color("#6c6864"),.55,.27)
	_light.roughness = .32
	_light.metallic = .26
	_light.emission_enabled = true
	_light.emission_energy_multiplier = 1.65
	Kit.cyl(frame,1.19,.57,Vector3.UP*.22,dark,8,.84)
	Kit.cyl(frame,.98,.17,Vector3.UP*.57,bronze,8,.84)
	Kit.cyl(frame,.78,.22,Vector3.UP*.75,_light,8)
	Kit.cyl(frame,.91,.66,Vector3.UP*1.1,dark,8,.51)
	Kit.cyl(frame,.23,5.7,Vector3.UP*3.58,bronze,10,.62)
	for h: float in [1.41,1.68,4.72,5.45,6.15]:
		Kit.cyl(frame,.29,.11,Vector3.UP*h,gilt,10)
	Kit.cyl(frame,.11,3.4,Vector3.UP*5.81,bronze,10,1.,Vector3(0,0,90))
	for s: float in [-1.,1.]:
		Kit.cyl(frame,.142,.56,Vector3(s*1.9,5.81,0),gilt,8,.01,Vector3(0,0,-90.*s))
		Kit.box(frame,Vector3(.13,1.85,.141),Vector3(.782*s,5.31,0),bronze,Vector3(0,0,-57*s))
	Kit.torus(frame,.49,.64,Vector3.UP*6.98,gilt,Vector3(90,0,0),32)
	Kit.sphere(frame,.36,Vector3.UP*6.98,_light)
	for turn in 2:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(2.62,3.08)
		mesh.subdivide_width = 16
		mesh.subdivide_depth = 16
		var cloth := MeshInstance3D.new()
		cloth.mesh = mesh
		cloth.position = Vector3(0,4.25,.284 if turn==0 else -.284)
		cloth.rotation_degrees = Vector3(90,180*turn,0)
		_vane.shader = preload("res://shaders/temple_banner.gdshader")
		cloth.material_override = _vane
		frame.add_child(cloth)
	Detail.batch(frame)
	for i in 12:
		var a := i * TAU / 12.
		var loc := z.snap(p + Vector3(sin(a),0,cos(a))*4.) - p
		var marker := Kit.box(self,Vector3(1.48,.097,.27),loc+Vector3.UP*.083,_off, Vector3(0,rad_to_deg(a),0))
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stones.append(marker)
	_inscription = Label3D.new()
	_inscription.font = UiTheme.font_semi()
	_inscription.font_size = 20
	_inscription.outline_size = 6
	_inscription.outline_modulate = Color("#111a22")
	_inscription.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_inscription.fixed_size = true
	_inscription.pixel_size = .00104
	_inscription.position = Vector3.UP*8.72
	_inscription.visibility_range_end = 140.
	_inscription.visibility_range_end_margin = 5.
	add_child(_inscription)
	hide()

func refresh(z: PlanetZone, side: String, label: String, progress: int) -> void:
	visible = z.reveal_all or z.is_visible_at(position)
	if not visible:
		return
	if side != _colour:
		_colour = side
		var paint := Color(COLOURS[side])
		_vane.set_shader_parameter("cloth",paint.darkened(.33))
		_light.albedo_color = paint
		_light.emission = paint
		_inscription.modulate = paint.lightened(.36)
	_inscription.text = label
	for i in _stones.size():
		_stones[i].material_override = _light if i < progress else _off
