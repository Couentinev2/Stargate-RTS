extends Node3D
## A short 3D pass in zone-local space. Cosmetic fighter escorts don't join
## the unit simulation. Paths are fixed on launch, even if the camera turns.
const Incursion := preload("res://scripts/fx/incursion.gd")
const SEGMENTS := 14
var _zone: PlanetZone
var _camera: RtsCamera
var _age := 0.
var _life := 0.
var _wreck := false
var _tracks: Array = []
var _trails := ImmediateMesh.new()
var _tone: Color
var _width: float
var _flash: MeshInstance3D

func launch(z: PlanetZone, camera: RtsCamera, start: Vector3, alien: bool, falling: bool) -> void:
	_zone = z
	_camera = camera
	_wreck = falling
	name = "Reentry" if falling else "Flyover"
	z.fx_root.add_child(self)
	_life = 2.45 if falling else 2.65
	_tone = Color(4.7,1.15,.17) if alien or falling else Color(.27,2.05,4.85)
	var k := clampf(camera.dist/48.,.31,2.)
	_width = .16 * k
	if falling:
		_flash = MeshInstance3D.new()
		_flash.mesh = QuadMesh.new()
		_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/fx/orbital_flash.gdshader")
		_flash.material_override = mat
		add_child(_flash)
		_flash.position = start
		_flash.basis = camera.camera.global_basis.scaled(Vector3.ONE*21.*k)
	var right := camera.camera.global_basis.x
	var goes_left := camera.camera.unproject_position(start+z.global_position).x > get_viewport().get_visible_rect().size.x*.5
	var d := -1. if goes_left else 1.
	var stream := MeshInstance3D.new()
	add_child(stream)
	stream.mesh = _trails
	var trail_mat := StandardMaterial3D.new()
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	stream.material_override = trail_mat
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var count := 7 if falling else 2
	for i in count:
		var offset := i - 3.0 if falling else float(i)
		var model: Node3D
		var course: PackedVector3Array
		var scale_k: float
		if falling:
			model = Node3D.new()
			var skin := Kit.mat("hot_wreck",Color("#3f231d"),.55,.47,Color("#ff7018"),1.25)
			Kit.box(model,Vector3(.45,.43,1.4),Vector3.ZERO,skin,Vector3(14.,28.,63.))
			Kit.sphere(model,.33,Vector3.BACK*.27,Kit.unshaded("reentry_core",Color("#ffd480"),5.),Vector3(.8,.8,2.6))
			scale_k = (.4+.47*abs(cos(i*1.78)))*k
			var x := .5 + d * (.21+offset*.097)
			var end := _at(x,.64+.21*sin(i*3.8),.87)
			course = PackedVector3Array([start, start+right*(d*9.+offset*2.2)*k + Vector3.UP*cos(i*2.)*4.*k, end+Vector3.UP*7.*k, end])
		else:
			model = ShipModels.build("glider" if alien else "x302")
			scale_k = k*(.52-i*.06)
			# Bank from a carrier into the lower air before climbing out of view.
			course = PackedVector3Array([start,_at(.5-d*.31,.54+offset*.25,.67),_at(.5+d*.22,.78-offset*.26,.61),_at(.5+d*.73,.09+offset*.12,.48)])
		add_child(model)
		Kit.no_shadow(model)
		model.visible = false
		_tracks.append({"model":model,"path":course,"scale":scale_k,"delay":i*(.043 if falling else .17)})
	_process(0.)

func _at(x: float, y: float, depth: float) -> Vector3:
	var c := _camera.camera
	var pixel := c.get_viewport().get_visible_rect().size*Vector2(x,y)
	return c.project_position(pixel,_camera.dist*depth) - _zone.global_position

func _sample(path: PackedVector3Array, t: float) -> Vector3:
	return path[0].bezier_interpolate(path[1],path[2],path[3],clampf(t,0.,1.))

func _process(dt: float) -> void:
	if not Incursion.seen(_zone,_camera.focus):
		queue_free()
		return
	if _camera.world.paused or _camera.world.user_paused:
		return
	_age += dt*_camera.world.speed
	if _age>=_life:
		queue_free()
		return
	if _flash != null:
		_flash.visible = _age < 1.58
		(_flash.material_override as ShaderMaterial).set_shader_parameter("age",minf(1.,_age/1.58))
	_trails.clear_surfaces()
	for track: Dictionary in _tracks:
		var model: Node3D = track.model
		var path: PackedVector3Array = track.path
		var t := (_age - float(track.delay))/(_life-.31)
		model.visible = t>0. and t<1.
		if not model.visible:
			continue
		var intensity := smoothstep(0.,.1,t) * (1.-smoothstep(.73,1.,t) if _wreck else 1.-smoothstep(.93,1.,t))
		var size := float(track.scale) * maxf(.005,intensity)
		var p := _sample(path,t)
		var dir := _sample(path,t-.001).direction_to(_sample(path,t+.001))
		var bank := cos(t*5.45)*.62 if not _wreck else t*17.
		var basis3 := Basis.looking_at(dir,Vector3.UP,true).rotated(dir,bank)
		model.transform = Transform3D(basis3.scaled(Vector3.ONE*size),p)
		# Two narrow ion wakes on each fighter. The fragments burn out in a
		# single widening plume. All strips share one unlit material.
		for side: float in ([0.] if _wreck else [-1.,1.]):
			var jet := basis3.x * side * .73 * size - dir * (0. if _wreck else 2.14*size)
			_ribbon(path,t,jet,intensity)

func _ribbon(path: PackedVector3Array, t: float, jet: Vector3, intensity: float) -> void:
	_trails.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var eye := _camera.camera.global_position-_zone.global_position
	for i in SEGMENTS+1:
		var u := float(i)/SEGMENTS
		var step := t-u*(.26 if _wreck else .177)
		var p := _sample(path,step)+jet*(1.-u)
		var v := _sample(path,step-.004)-p+jet*(1.-u)
		var across := (p-eye).cross(v).normalized()
		var w := _width * (1.37 if _wreck else .64) * (1.-u*.8)
		var color := Color(_tone,.87*(1.-u)*(1.-u)*intensity)
		_trails.surface_set_color(color)
		_trails.surface_add_vertex(p+across*w)
		_trails.surface_set_color(color)
		_trails.surface_add_vertex(p-across*w)
	_trails.surface_end()
