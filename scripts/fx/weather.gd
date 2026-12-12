class_name Weather
extends Node3D
## Per-planet weather around the camera (visual only). Density scales with the graphics preset.
## Abydos: blowing sand and heat shimmer dust. Chulak: low mist and drifting pollen.
## P3R-636: rising embers and falling ash. Heliopolis: rain, splashes and lightning.
## Area 51: thin dust devils of heat shimmer. SGC: dust motes in the light.

var world: World
var biome: String = ""
var systems: Array = []        # CPUParticles3D that follow the camera
var _lightning_t: float = 4.0
var _flash: float = 0.0
var _base_sun: float = 1.0
var _bolt: Node3D = null

func setup(w: World) -> void:
	world = w
	EventBus.active_zone_changed.connect(func(_id: String) -> void: rebuild())

func _density() -> float:
	return [0.25, 0.55, 1.0, 1.4][clampi(Settings.graphics, 0, 3)]

func rebuild() -> void:
	for s: Node in systems:
		if is_instance_valid(s):
			s.queue_free()
	systems.clear()
	if GameState.headless or world.active_zone == null:
		return
	var z: PlanetZone = world.active_zone
	biome = str(z.def.get("biome", ""))
	_base_sun = world.sun.light_energy
	_flash = 0.0
	var d: float = _density()
	match z.id:
		"edora":
			_add(_motes(int(180*d),Color("#ffe298"),Vector3(45,6,45),1.2,.091,.55,6.,Vector3(.6,-.24,.24)))
			return
		"kheb":
			_add(_puffs(int(34*d),Color(.48,.77,.72,.22),Vector3(65,1.6,65),Vector3(.3,.03,1),.65,1.,9.,13.))
			_add(_motes(int(165*d),Color("#ffdaad"),Vector3(40,6,40),.72,.089,1.24,6.,Vector3(0,.28,.17)))
			return
		"langara":
			_add(_puffs(int(14*d),Color(.62,.67,.78,.19),Vector3(55,5,55),Vector3(1,.02,.11),1.1,1.7,8.,9.))
			return
		"cimmeria":
			# Snow settles on the high coast. No storm flashes or thunder here.
			_add(_motes(int(1480*d), Color("#ebf5ff"), Vector3(50,18,50), 2.7, .092, .46, 8., Vector3(.57,-1.3,.4)))
			_add(_puffs(int(27*d),Color(.69,.81,.87,.18),Vector3(70,2,70), Vector3(1,0,.1), 2.3,3.5,9.,6.))
			return
		"nox":
			_add(_puffs(int(42*d),Color(.47,.82,.72,.17),Vector3(58,1.45,58),Vector3(.6,.02,1),.42,.8,12.,15.))
			_add(_motes(int(395*d),Color("#81ffdb"),Vector3(43,6.5,43),.68,.132,2.25,6.,Vector3(.12,.32,-.22)))
			_add(_motes(int(160*d),Color("#ffbf6e"),Vector3(38,3.3,38),.46,.085,1.85,7.))
			return
		"tollana":
			_add(_motes(int(195*d),Color("#ffd7ce"),Vector3(45,9,45),1.05,.16,.24,8.,Vector3(.48,-.55,.15)))
			return
		"heruur":
			_add(_streaks(int(220*d),Color(.87,.49,.3,.27),Vector3(65,7,65), Vector3(1,.01,.4),18.,23.,Vector2(.06,1.2),2.2))
			_add(_puffs(int(47*d),Color(.85,.46,.23,.21),Vector3(64,1.4,64),Vector3(1,.04,.2),4.3,7.3,8.,6.))
			return
	match biome:
		"desert":
			_add(_streaks(int(260 * d), Color(0.92, 0.78, 0.55, 0.38), Vector3(70, 10, 70), Vector3(1, 0.02, 0.35), 14.0, 22.0, Vector2(0.09, 1.6), 2.2))
			_add(_puffs(int(26 * d), Color(0.86, 0.72, 0.5, 0.16), Vector3(80, 3, 80), Vector3(1, 0.05, 0.3), 4.0, 7.0, 6.0, 7.0))
		"forest":
			_add(_puffs(int(60 * d), Color(0.86, 0.93, 0.9, 0.24), Vector3(80, 2.0, 80), Vector3(1, 0, 0.4), 0.6, 1.4, 12.0, 14.0))
			_add(_motes(int(320 * d), Color(1.0, 0.92, 0.45), Vector3(55, 10, 55), 0.6, 0.16, 2.5, 9.0))
		"volcanic":
			_add(_motes(int(380 * d), Color(1.0, 0.45, 0.1), Vector3(60, 4, 60), 2.8, 0.2, 6.0, 4.5, Vector3(0, 1.6, 0)))
			_add(_motes(int(420 * d), Color(0.5, 0.48, 0.46), Vector3(60, 25, 60), 1.2, 0.18, 0.0, 9.0, Vector3(0.3, -0.9, 0.1)))
			_add(_puffs(int(20 * d), Color(0.35, 0.3, 0.28, 0.2), Vector3(80, 3, 80), Vector3(1, 0.1, 0.2), 1.0, 2.0, 14.0, 12.0))
		"storm":
			_add(_streaks(int(2600 * d), Color(0.72, 0.8, 0.92, 0.3), Vector3(60, 60, 25), Vector3(0.12, -1, 0.05), 30.0, 36.0, Vector2(0.025, 1.1), 1.0))
			_add(_splashes(int(240 * d)))
		"nevada":
			_add(_puffs(int(14 * d), Color(0.95, 0.88, 0.75, 0.1), Vector3(90, 2, 90), Vector3(1, 0.1, 0), 2.5, 4.0, 5.0, 8.0))
			_add(_streaks(int(90 * d), Color(0.95, 0.85, 0.7, 0.22), Vector3(80, 6, 80), Vector3(1, 0.02, 0.1), 8.0, 12.0, Vector2(0.06, 1.0), 3.0))
		"bunker":
			_add(_motes(int(220 * d), Color(1.0, 0.95, 0.85), Vector3(40, 7, 40), 0.15, 0.08, 1.2, 14.0))

func _add(p: CPUParticles3D) -> void:
	add_child(p)
	p.emitting = true
	systems.append(p)

func _base(n: int, box: Vector3, life: float) -> CPUParticles3D:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.amount = maxi(4, n)
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.gravity = Vector3.ZERO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.set_meta("box", box)
	return p

func _mat(key: String, col: Color, emit: float, billboard: bool, soft: bool = false) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = Color(col.r, col.g, col.b)
		m.emission_energy_multiplier = emit
	if soft:
		m.albedo_texture = _soft_tex()
	m.resource_name = key
	return m

static var _soft: Texture2D = null
static func _soft_tex() -> Texture2D:
	if _soft != null:
		return _soft
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	_soft = t
	return t

## Thin stretched streaks moving along `dir` (sand, rain).
func _streaks(n: int, col: Color, box: Vector3, dir: Vector3, v0: float, v1: float, size: Vector2, life: float) -> CPUParticles3D:
	var p: CPUParticles3D = _base(n, box, life)
	var q: BoxMesh = BoxMesh.new()
	q.size = Vector3(size.x, size.x, size.y)
	q.material = _mat("wx_streak", col, 0.6 if biome == "storm" else 0.0, false)
	p.mesh = q
	p.direction = dir.normalized()
	p.spread = 4.0
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.particle_flag_align_y = false
	p.set_meta("align", dir.normalized())
	p.rotation = Vector3.ZERO
	# streaks point along their motion: rotate the whole emitter so local +z follows dir
	p.particle_flag_rotate_y = false
	p.set_meta("stretch", true)
	return p

## Big soft translucent billboards (mist, dust clouds).
func _puffs(n: int, col: Color, box: Vector3, dir: Vector3, v0: float, v1: float, size: float, life: float) -> CPUParticles3D:
	var p: CPUParticles3D = _base(n, box, life)
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(size, size * 0.6)
	q.material = _mat("wx_puff", col, 0.0, true, true)
	p.mesh = q
	p.direction = dir.normalized()
	p.spread = 25.0
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	var c: Gradient = Gradient.new()
	c.set_color(0, Color(1, 1, 1, 0))
	c.add_point(0.3, Color(1, 1, 1, 1))
	c.add_point(0.7, Color(1, 1, 1, 1))
	c.set_color(c.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = c
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	return p

## Small glowing specks drifting with some turbulence (pollen, embers, ash, dust motes).
func _motes(n: int, col: Color, box: Vector3, speed: float, size: float, emit: float, life: float, drift: Vector3 = Vector3.ZERO) -> CPUParticles3D:
	var p: CPUParticles3D = _base(n, box, life)
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(size, size) * 2.0
	q.material = _mat("wx_mote_%s" % col.to_html(false), Color(col.r, col.g, col.b, 0.85), emit, true, true)
	p.mesh = q
	p.direction = drift.normalized() if drift != Vector3.ZERO else Vector3.UP
	p.spread = 70.0 if drift == Vector3.ZERO else 25.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = drift * 0.3
	p.damping_min = 0.0
	p.damping_max = 0.2
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var c: Gradient = Gradient.new()
	c.set_color(0, Color(1, 1, 1, 0))
	c.add_point(0.15, Color(1, 1, 1, 1))
	c.add_point(0.8, Color(1, 1, 1, 0.8))
	c.set_color(c.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = c
	return p

## Rain splashes on the ground.
func _splashes(n: int) -> CPUParticles3D:
	var p: CPUParticles3D = _base(n, Vector3(55, 0.1, 55), 0.35)
	p.preprocess = 0.0
	var q: TorusMesh = TorusMesh.new()
	q.inner_radius = 0.1
	q.outer_radius = 0.14
	q.rings = 10
	q.ring_segments = 3
	q.material = _mat("wx_splash", Color(0.8, 0.88, 1.0, 0.5), 0.3, false)
	p.mesh = q
	p.direction = Vector3.UP
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	var sc: Curve = Curve.new()
	sc.add_point(Vector2(0, 0.3))
	sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var c: Gradient = Gradient.new()
	c.set_color(0, Color(1, 1, 1, 1))
	c.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = c
	p.set_meta("ground", true)
	return p

func _process(delta: float) -> void:
	if world == null or world.active_zone == null or systems.is_empty() and biome != "storm":
		return
	var z: PlanetZone = world.active_zone
	var c: RtsCamera = world.cam
	var f: Vector3 = c.focus
	var gy: float = z.height_at(f.x, f.z)
	for s: CPUParticles3D in systems:
		if not is_instance_valid(s):
			continue
		var box: Vector3 = s.get_meta("box")
		var y: float = gy + (0.2 if s.has_meta("ground") else box.y * 0.8 + 0.5)
		s.global_position = z.global_position + Vector3(f.x, y, f.z)
		if s.has_meta("stretch"):
			var dir: Vector3 = s.get_meta("align")
			s.global_basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
			s.direction = Vector3(0, 0, -1)
	if biome == "storm" and z.id != "cimmeria":
		_storm(delta, z)

func _storm(delta: float, z: PlanetZone) -> void:
	_lightning_t -= delta
	_flash = maxf(0.0, _flash - delta * 3.5)
	if _lightning_t <= 0.0:
		_lightning_t = randf_range(5.0, 14.0)
		_flash = 1.0
		_strike(z)
		var dly: float = randf_range(0.6, 2.2)
		get_tree().create_timer(dly).timeout.connect(func() -> void:
			if is_instance_valid(self) and world.active_zone == z:
				Audio.play_ui("thunder", 0.5))
	var flick: float = _flash * (0.6 + 0.4 * sin(_flash * 40.0))
	world.sun.light_energy = _base_sun + flick * 5.0

## A jagged bolt somewhere off in the distance.
func _strike(z: PlanetZone) -> void:
	if _bolt != null and is_instance_valid(_bolt):
		_bolt.queue_free()
	var c: RtsCamera = world.cam
	var a: float = randf() * TAU
	var base: Vector3 = c.focus + Vector3(cos(a), 0, sin(a)) * randf_range(60.0, 140.0)
	_bolt = Node3D.new()
	z.fx_root.add_child(_bolt)
	var m: Material = Kit.unshaded("wx_bolt", Color(0.85, 0.9, 1.0), 6.0)
	var p: Vector3 = base + Vector3(0, 90, 0)
	var ground: float = z.height_at(base.x, base.z)
	while p.y > ground + 1.0:
		var nxt: Vector3 = p + Vector3(randf_range(-6, 6), -randf_range(7, 13), randf_range(-6, 6))
		nxt.y = maxf(nxt.y, ground)
		var seg: MeshInstance3D = Kit.box(_bolt, Vector3(0.35, 0.35, p.distance_to(nxt)), (p + nxt) * 0.5, m)
		seg.look_at_from_position((p + nxt) * 0.5, nxt, Vector3.UP if absf((nxt - p).normalized().y) < 0.95 else Vector3.RIGHT)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p = nxt
	var l: OmniLight3D = Kit.omni(_bolt, base + Vector3(0, 30, 0), Color(0.8, 0.85, 1.0), 12.0, 160.0)
	l.shadow_enabled = false
	var tw: Tween = _bolt.create_tween()
	tw.tween_interval(0.18)
	tw.tween_property(_bolt, "visible", false, 0.0)
	tw.tween_interval(0.06)
	tw.tween_property(_bolt, "visible", true, 0.0)
	tw.tween_interval(0.12)
	tw.tween_callback(_bolt.queue_free)
