class_name RtsCamera
extends Node3D
## AoE-style camera rig bound to the active planet. Also owns the fog-of-war overlay quad.

const PITCH_CLOSE: float = 24.0
const PITCH_FAR: float = 50.0
const DIST_MIN: float = 9.0
const DIST_MAX: float = 110.0
const PAN_ACCEL: float = 9.0

var world: World
var zone: PlanetZone
var camera: Camera3D
var focus: Vector3 = Vector3.ZERO      # zone-local
var yaw: float = 0.0
var dist: float = 40.0
var _t_focus: Vector3 = Vector3.ZERO
var _t_yaw: float = 0.0
var _t_dist: float = 40.0
var _saved: Dictionary = {}
var fog_quad: MeshInstance3D
var fog_mat: ShaderMaterial
var blocked_keys: Dictionary = {}
var input_enabled: bool = true
var _drag: bool = false
var _pan_v: Vector3 = Vector3.ZERO
var _rotating: bool = false
## Unit the camera follows (Ctrl+F); any manual pan cancels it.
var follow: Node3D = null
# cinematic
var cine_t: float = -1.0
var shake_t: float = 0.0
var shake_amp: float = 0.0
var cine_gate: Vector3 = Vector3.ZERO
var _cine_from_focus: Vector3
var _cine_from_dist: float
var _cine_from_yaw: float
var override_active: bool = false
var _opening_cancelled:=false
var _opening_blend:=0.

func setup(w: World) -> void:
	world = w
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.near = 0.5
	camera.far = 900.0
	add_child(camera)
	camera.current = true
	if not GameState.headless:
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(2, 2)
		fog_quad = MeshInstance3D.new()
		fog_quad.mesh = qm
		fog_mat = ShaderMaterial.new()
		fog_mat.shader = load("res://shaders/fog_overlay.gdshader")
		fog_mat.render_priority = 100
		fog_quad.material_override = fog_mat
		fog_quad.extra_cull_margin = 16000.0
		fog_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(fog_quad)
		fog_quad.position = Vector3(0, 0, -2.0)

func store_focus() -> void:
	if zone != null:
		_saved[zone.id] = [_t_focus, _t_yaw, _t_dist]

func set_zone(z: PlanetZone) -> void:
	zone = z
	if _saved.has(z.id):
		var s: Array = _saved[z.id]
		_t_focus = s[0]; _t_yaw = float(s[1]); _t_dist = float(s[2])
	else:
		_t_focus = z.gate_pos + z.gate_dir * 14.0
		_t_yaw = 0.0
		_t_dist = 46.0 if z.id != "earth" else 61.0
		if z.id == "earth":
			# Both the upper chevron and the starting squad must fit between the HUD panels.
			_t_focus.z = 3.4
	focus = _t_focus
	yaw = _t_yaw
	dist = _t_dist
	cine_t = -1.0
	follow = null
	_pan_v = Vector3.ZERO
	if fog_mat != null:
		fog_mat.set_shader_parameter("fog_tex", z.fog_tex)
		fog_mat.set_shader_parameter("zone_origin", z.global_position)
		fog_mat.set_shader_parameter("zone_size", z.size)
		fog_mat.set_shader_parameter("silo", z.id == "earth")
	_apply()

func focus_on(p: Vector3) -> void:
	_t_focus = Vector3(p.x, 0, p.z)
	focus = _t_focus
	_apply()

func focus_sgc(north: bool) -> void:
	follow=null
	_pan_v=Vector3.ZERO
	yaw=0.
	_t_yaw=0.
	# Keep both rows above the command card in the standard 16:9 view.
	dist=83. if north else 61.
	_t_dist=dist
	focus_on(EarthSectors.NORTH_CENTER+Vector3(0.,0.,7.) if north else Vector3(0.,0.,3.4))

func reset_view() -> void:
	_t_yaw = 0.0
	_t_dist = 46.0

func start_cinematic(gate: Vector3) -> void:
	cine_t = 0.0
	cine_gate = gate
	_cine_from_focus = _t_focus
	_cine_from_dist = _t_dist
	_cine_from_yaw = _t_yaw

func skip_cinematic() -> void:
	if cine_t >= 0.0:
		cine_t = -1.0

func in_cinematic() -> bool:
	return cine_t >= 0.0

func _unhandled_input(ev: InputEvent) -> void:
	if not input_enabled or zone == null:
		return
	if (ev is InputEventKey or ev is InputEventMouseButton) and ev.pressed:
		_opening_cancelled=true
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if cine_t >= 0.0 and mb.pressed:
			skip_cinematic()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_t_dist = maxf(DIST_MIN, _t_dist * 0.88)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_t_dist = minf(DIST_MAX, _t_dist * 1.13)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_drag = mb.pressed
	elif ev is InputEventMouseMotion and _drag:
		var mm: InputEventMouseMotion = ev
		var k: float = dist * 0.0016
		var right: Vector3 = Vector3(cos(yaw), 0, -sin(yaw))
		var fwd: Vector3 = Vector3(sin(yaw), 0, cos(yaw))
		_t_focus -= right * mm.relative.x * k
		_t_focus -= fwd * mm.relative.y * k * 1.3
		follow = null
	elif ev is InputEventKey:
		var ke: InputEventKey = ev
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_HOME:
				reset_view()
			elif ke.keycode == KEY_ESCAPE and cine_t >= 0.0:
				skip_cinematic()
				get_viewport().set_input_as_handled()

func _key(k: int) -> bool:
	return Input.is_key_pressed(k) and not blocked_keys.has(k)

func _process(delta: float) -> void:
	if zone == null:
		return
	var dt: float = minf(delta, 0.1)
	if override_active:
		return
	if cine_t >= 0.0:
		_cinematic(dt)
		return
	if input_enabled and not Input.is_key_pressed(KEY_CTRL):
		var mv: Vector2 = Vector2.ZERO
		if Input.is_key_pressed(KEY_LEFT) or _key(KEY_A): mv.x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or _key(KEY_D): mv.x += 1.0
		if Input.is_key_pressed(KEY_UP) or _key(KEY_W): mv.y -= 1.0
		if Input.is_key_pressed(KEY_DOWN) or _key(KEY_S): mv.y += 1.0
		if Settings.edge_pan and get_window().has_focus() and not _drag:
			var m: Vector2 = get_viewport().get_mouse_position()
			var vs: Vector2 = get_viewport().get_visible_rect().size
			if m.x >= 0 and m.y >= 0 and m.x <= vs.x and m.y <= vs.y:
				if m.x < 6.0: mv.x -= 1.0
				if m.x > vs.x - 6.0: mv.x += 1.0
				if m.y < 6.0: mv.y -= 1.0
				if m.y > vs.y - 6.0: mv.y += 1.0
		# eased panning: velocity ramps toward the input instead of jumping
		var want_v: Vector3 = Vector3.ZERO
		if mv != Vector2.ZERO:
			mv = mv.normalized()
			follow = null
			var right: Vector3 = Vector3(cos(yaw), 0, -sin(yaw))
			var fwd: Vector3 = Vector3(sin(yaw), 0, cos(yaw))
			want_v = (right * mv.x + fwd * mv.y) * dist * 1.2
		_pan_v = _pan_v.lerp(want_v, minf(1.0, dt * PAN_ACCEL))
		_t_focus += _pan_v * dt
		# Q/E rotate while held; on release the view snaps to the nearest 45 degrees
		var rot: float = 0.0
		if _key(KEY_Q): rot += 1.0
		if _key(KEY_E): rot -= 1.0
		if rot != 0.0:
			_t_yaw += 1.8 * rot * dt
			_rotating = true
		elif _rotating:
			_rotating = false
			_t_yaw = snappedf(_t_yaw, PI / 4.0)
	if follow != null:
		if not is_instance_valid(follow) or not bool(follow.get("alive")) or follow.get("zone") != zone:
			follow = null
		else:
			_t_focus = Vector3(follow.position.x, 0, follow.position.z)
	var lim: float = zone.half - 4.0
	_t_focus.x = clampf(_t_focus.x, -lim, lim)
	_t_focus.z = clampf(_t_focus.z, -lim, lim)
	var k: float = minf(1.0, dt * 12.0)
	focus = focus.lerp(_t_focus, k)
	yaw = lerp_angle(yaw, _t_yaw, k)
	dist = lerpf(dist, _t_dist, k)
	_apply()
	if world.with_ui and not world.headless and Settings.cinematic and world.living():
		_opening_view(dt)

## A closer look as the first visitors emerge. Preserve the tactical camera
## targets underneath so panning or ordering troops always gives control back.
func _opening_view(dt: float) -> void:
	if zone.id!="earth" or GalaxyCampaign.prologue_stage()=="done":
		_opening_blend=0.
		return
	if _drag or _rotating or _pan_v.length()>1. or follow or absf(_t_focus.z-3.4)>.1 or absf(_t_focus.x)>.1:
		_opening_cancelled=true
	var aim:=0.
	var t:=GameState.time-float(GameState.flags.get(GalaxyCampaign.SIGNAL,GameState.time))
	if not _opening_cancelled and input_enabled:
		aim=smoothstep(.2,4.8,t)*(1.-smoothstep(9.4,11.25,t))
	_opening_blend=move_toward(_opening_blend,aim,dt*2.5)
	if _opening_blend<=0.: return
	var base:=zone.global_position+zone.gate_pos
	var emerge:=smoothstep(6.7,9.3,t)
	var eye:=base+Vector3(5.5-minf(t,12.)*.42,10.5+2.*emerge,24.+5.5*emerge)
	var aim_point:=base+Vector3(0,3.35-1.35*emerge,3.4+emerge)
	var shot:=Transform3D(Basis.IDENTITY,eye).looking_at(aim_point,Vector3.UP)
	camera.global_transform=camera.global_transform.interpolate_with(shot,_opening_blend)

func _apply() -> void:
	if zone == null:
		return
	var gy: float = zone.height_at(focus.x, focus.z)
	var pitch: float = pitch_for(dist)
	var base: Vector3 = zone.global_position + Vector3(focus.x, gy, focus.z)
	var off: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	camera.global_position = base + off
	var lift := 1.0
	if zone.gate != null and zone.id != "earth":
		# At the last turns of the wheel, see the skyline without losing the unit's feet.
		lift += (1. - smoothstep(16.,29.,dist)) * smoothstep(9.,16.,dist) * 1.47
		# Keep the upper chevron in view when centred on the ring.
		var offset := Vector2(focus.x-zone.gate_pos.x,focus.z-zone.gate_pos.z)
		lift += (1. - smoothstep(2.,10.,offset.length())) * (1. - smoothstep(17.,27.,dist)) * 1.53
	camera.look_at(base + Vector3(0, lift, 0), Vector3.UP)
	if shake_t > 0.0:
		shake_t -= get_process_delta_time()
		var a: float = shake_amp * clampf(shake_t, 0.0, 1.0) * dist * 0.01
		camera.global_position += Vector3(randf_range(-a, a), randf_range(-a, a), randf_range(-a, a))

## Rumble the view (amp ~1 = strong) for `t` seconds.
func shake(amp: float, t: float) -> void:
	shake_amp = amp
	shake_t = maxf(shake_t, t)

## Zoom curve: low and close shows character detail, high and far shows the battlefield.
func pitch_for(d: float) -> float:
	var k: float = clampf((d - DIST_MIN) / (60.0 - DIST_MIN), 0.0, 1.0)
	var angle := lerpf(PITCH_CLOSE, PITCH_FAR, sqrt(k))
	if zone != null and zone.gate != null and zone.id != "earth":
		angle = lerpf(16.,angle,smoothstep(12.,33.,d))
	return deg_to_rad(angle)

func toggle_follow(n: Node3D) -> void:
	follow = null if follow == n or n == null else n

func _cinematic(dt: float) -> void:
	cine_t += dt
	var total: float = 8.2
	if cine_t >= total:
		cine_t = -1.0
		_apply()
		return
	# push in on the gate, slow drift, then pull back
	var k_in: float = smoothstep(0.0, 2.0, cine_t)
	var k_out: float = smoothstep(total - 1.4, total, cine_t)
	var k: float = k_in * (1.0 - k_out)
	var gate_base: Vector3 = zone.global_position + cine_gate + Vector3(0, 4.2, 0)
	var normal_base: Vector3 = zone.global_position + Vector3(focus.x, zone.height_at(focus.x, focus.z), focus.z)
	var pitch: float = pitch_for(dist)
	var normal_pos: Vector3 = normal_base + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	var drift: float = (cine_t - 3.0) * 0.06
	var close_pos: Vector3 = gate_base + Vector3(sin(0.5 + drift) * 15.0, 2.2, cos(0.5 + drift) * 15.0)
	camera.global_position = normal_pos.lerp(close_pos, k)
	var look: Vector3 = normal_base.lerp(gate_base, k)
	camera.look_at(look, Vector3.UP)

# ------------------------------------------------------------------ picking helpers

func to_screen(local: Vector3) -> Vector2:
	return camera.unproject_position(zone.global_position + local)

func is_behind(local: Vector3) -> bool:
	return camera.is_position_behind(zone.global_position + local)

func is_on_screen(local: Vector3) -> bool:
	if is_behind(local):
		return false
	var s: Vector2 = to_screen(local)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	return s.x >= 0 and s.y >= 0 and s.x <= vs.x and s.y <= vs.y

## Intersect the mouse ray with the terrain; returns a zone-local point.
func ground_at(screen: Vector2) -> Vector3:
	var o: Vector3 = camera.project_ray_origin(screen) - zone.global_position
	var d: Vector3 = camera.project_ray_normal(screen)
	var t: float = 0.0
	var prev: Vector3 = o
	for i: int in 400:
		t += 1.5
		var p: Vector3 = o + d * t
		var h: float = zone.height_at(p.x, p.z)
		if p.y <= h:
			# refine between prev and p
			var a: Vector3 = prev
			var b: Vector3 = p
			for j: int in 8:
				var m: Vector3 = (a + b) * 0.5
				if m.y <= zone.height_at(m.x, m.z):
					b = m
				else:
					a = m
			return zone.snap(b)
		prev = p
	if absf(d.y) > 0.001:
		var tt: float = -o.y / d.y
		return zone.snap(o + d * tt)
	return focus
