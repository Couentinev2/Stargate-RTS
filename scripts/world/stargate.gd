class_name Stargate
extends Node3D
## The Stargate: procedural model, dialing / kawoosh / wormhole state machine, travel, iris.

const ST_IDLE: int = 0
const ST_DIAL: int = 1
const ST_INCOMING: int = 2
const ST_KAWOOSH: int = 3
const ST_OPEN_OUT: int = 4
const ST_OPEN_IN: int = 5
const ST_CLOSING: int = 6

const CHEVRON_STEP: float = 0.72
const DIAL_TIME: float = 5.5
const KAWOOSH_TIME: float = 1.0
const OPEN_MAX: float = 60.0
const CLOSE_TIME: float = 1.3
const R_OUT: float = 4.3
const R_IN: float = 3.45
const CENTER_Y: float = 4.7
const NUMBER_WORDS: Array = ["one", "two", "three", "four", "five", "six", "seven"]
# angle (degrees clockwise from top) of chevrons in locking order; the last two are never used
const CHEVRON_ANGLES: Array = [40.0, 80.0, 120.0, 240.0, 280.0, 320.0, 0.0, 160.0, 200.0]

var zone: PlanetZone
var state: int = ST_IDLE
var t: float = 0.0
var dest_id: String = ""
var src_id: String = ""
var dial_faction: String = ""
var chevrons_lit: int = 0
var open_t: float = 0.0
var last_transit_t: float = 0.0
var iris_closed: bool = false
var arrivals: Array = []       # [unit, delay]
var transits: int = 0
var _kawoosh_done: bool = false
var _entry_cd: float = 0.0
var _arrive_cd: float = 0.0
var _arrive_n: int = 0

# visuals
var rig: Node3D
var spin: Node3D
var chev_mats: Array = []
var chev_parts: Array = []
var horizon: MeshInstance3D
var horizon_mat: ShaderMaterial
var kawoosh: MeshInstance3D
var kawoosh_mat: ShaderMaterial
var kawoosh_core: MeshInstance3D
var kawoosh_core_mat: ShaderMaterial
var spray: CPUParticles3D
var glow: OmniLight3D
var marker: MeshInstance3D
var iris: MeshInstance3D
var iris_mat: ShaderMaterial
var iris_k: float = 0.0
var dhd_dome: StandardMaterial3D
var dhd_buttons: StandardMaterial3D
var warn_lights: Array = []
var spin_from: float = 0.0
var spin_to: float = 0.0
var _ripples: Array = [Vector3(0, 0, 99), Vector3(0, 0, 99), Vector3(0, 0, 99)]
var _ripple_i: int = 0
var _flash: float = 0.0

func setup(z: PlanetZone) -> void:
	zone = z
	name = "Stargate"
	position = z.gate_pos
	rotation.y = atan2(z.gate_dir.x, z.gate_dir.z)
	if not GameState.headless:
		_build()

func is_dangerous() -> bool:
	return state == ST_DIAL or state == ST_INCOMING or state == ST_KAWOOSH

func is_open() -> bool:
	return state == ST_OPEN_OUT or state == ST_OPEN_IN

func is_busy() -> bool:
	return state != ST_IDLE

func status_text() -> String:
	match state:
		ST_DIAL: return "Dialing %s..." % str(DataDB.planets[dest_id]["name"])
		ST_INCOMING: return "Incoming wormhole!"
		ST_KAWOOSH: return "Wormhole forming"
		ST_OPEN_OUT: return "Wormhole open to %s (%d s)" % [str(DataDB.planets[dest_id]["name"]), int(maxf(0.0, OPEN_MAX - open_t))]
		ST_OPEN_IN: return "Incoming wormhole (one-way)"
		ST_CLOSING: return "Shutting down"
	return "Idle"

## Gathering point beside the gate, just outside the kawoosh zone.
func staging_point(u: Node3D) -> Vector3:
	var right: Vector3 = Vector3(zone.gate_dir.z, 0, -zone.gate_dir.x)
	var col: int = (u.uid % 7) - 3
	var row: int = (u.uid / 7) % 4
	var p: Vector3 = zone.gate_pos + zone.gate_dir * (11.5 + float(row) * 1.7) + right * float(col) * 1.7
	return zone.nearest_free_pos(p)

func rally_point(index: int) -> Vector3:
	var right: Vector3 = Vector3(zone.gate_dir.z, 0, -zone.gate_dir.x)
	var col: int = (index % 8) - 4
	var row: int = (index / 8) % 5
	var p: Vector3 = zone.gate_pos + zone.gate_dir * (15.0 + float(row) * 1.8) + right * (float(col) * 1.8 + 0.9)
	return zone.nearest_free_pos(p)

# ------------------------------------------------------------------ state changes (called by World)

func begin_dial(to_id: String, faction: String) -> void:
	state = ST_DIAL
	t = 0.0
	dest_id = to_id
	src_id = ""
	dial_faction = faction
	chevrons_lit = 0
	_kawoosh_done = false
	transits = 0
	spin_from = spin.rotation.z if spin != null else 0.0
	spin_to = spin_from
	EventBus.gate_state_changed.emit(zone.id)

func begin_incoming(from_id: String, faction: String) -> void:
	state = ST_INCOMING
	t = 0.0
	src_id = from_id
	dest_id = ""
	dial_faction = faction
	chevrons_lit = 0
	_kawoosh_done = false
	_arrive_n = 0
	if zone.id == "earth":
		if faction != "tauri":
			EventBus.alert.emit("Unscheduled off-world activation!", "danger", zone.id, zone.gate_pos)
			Audio.play_ui("klaxon", 0.8)
			if Settings.iris_auto:
				iris_closed = true
				Audio.play("iris", zone.id, zone.gate_pos, 0.9)
		else:
			iris_closed = false
	EventBus.gate_state_changed.emit(zone.id)

func begin_close() -> void:
	if state == ST_IDLE or state == ST_CLOSING:
		return
	_flush_arrivals()
	state = ST_CLOSING
	t = 0.0
	Audio.play("shutdown", zone.id, zone.gate_pos, 0.9)
	EventBus.gate_state_changed.emit(zone.id)

# ------------------------------------------------------------------ travel

func claim_entry_slot(_u: Node3D) -> bool:
	if _entry_cd > 0.0:
		return false
	_entry_cd = 0.28
	return true

## A unit steps into the event horizon of this (outgoing) gate.
func enter(u: Unit) -> void:
	if state != ST_OPEN_OUT:
		return
	var dest: PlanetZone = GameState.world.zones[dest_id]
	u.in_transit = true
	u.set_selected(false)
	zone.units.erase(u)
	u.visible = false
	last_transit_t = open_t
	transits += 1
	splash_at(u.position)
	Audio.play("splash", zone.id, zone.gate_pos, 0.7)
	GameState.world.on_unit_left(u, zone)
	dest.gate.arrivals.append([u, 0.45])

func splash_at(world_local: Vector3) -> void:
	if horizon_mat == null:
		return
	var rel: Vector3 = world_local - zone.gate_pos
	var right: Vector3 = Vector3(zone.gate_dir.z, 0, -zone.gate_dir.x)
	var x: float = clampf(rel.dot(right) / R_IN, -0.6, 0.6)
	_ripples[_ripple_i] = Vector3(x, 0.55, 0.0)
	_ripple_i = (_ripple_i + 1) % 3

func _process_arrivals(dt: float) -> void:
	_arrive_cd -= dt
	if arrivals.is_empty() or _arrive_cd > 0.0:
		return
	var a: Array = arrivals[0]
	a[1] = float(a[1]) - dt
	if float(a[1]) > 0.0:
		return
	arrivals.pop_front()
	_arrive_cd = 0.26
	_deliver(a[0])

func _deliver(u: Unit) -> void:
	if not is_instance_valid(u):
		return
	if zone.id == "earth" and iris_closed and u.faction != "tauri":
		# splat against the iris
		u.in_transit = false
		u.zone = zone
		GameState.world.on_iris_kill(u)
		if not GameState.headless:
			_flash = 1.0
		Audio.play("thud", zone.id, zone.gate_pos, 1.0)
		return
	var old_parent: Node = u.get_parent()
	if old_parent != zone.ent_root:
		old_parent.remove_child(u)
		zone.ent_root.add_child(u)
	u.zone = zone
	u.position = zone.snap(zone.gate_pos + zone.gate_dir * 1.6) + Vector3(0, u.alt, 0)
	u.heading = atan2(zone.gate_dir.x, zone.gate_dir.z)
	zone.units.append(u)
	u.visible = u.faction == "tauri" or zone.is_visible_at(u.position)
	splash_at(u.position)
	Audio.play("splash", zone.id, zone.gate_pos, 0.7)
	var rp: Vector3 = rally_point(_arrive_n)
	_arrive_n += 1
	u.arrived(zone, rp)
	GameState.world.on_unit_arrived(u, zone, src_id)

func _flush_arrivals() -> void:
	while not arrivals.is_empty():
		var a: Array = arrivals.pop_front()
		_deliver(a[0])

func _kill_zone() -> void:
	for u: Node3D in zone.units.duplicate():
		if u.alive and not u.flying and zone.in_kawoosh_zone(u.position):
			if u.faction == "tauri":
				EventBus.alert.emit("%s was vaporised by the unstable vortex!" % str(u.def["name"]), "danger", zone.id, u.position)
			u.die(null)

func _has_pending_travellers() -> bool:
	for u: Node3D in zone.units:
		if u.state == Unit.S.GATE and u.gate_dest == dest_id:
			return true
	return false

# ------------------------------------------------------------------ tick

func tick(dt: float) -> void:
	t += dt
	_entry_cd -= dt
	match state:
		ST_DIAL, ST_INCOMING:
			var n: int = clampi(int(t / CHEVRON_STEP), 0, 7)
			while chevrons_lit < n:
				chevrons_lit += 1
				_on_chevron(chevrons_lit)
			if t >= DIAL_TIME:
				state = ST_KAWOOSH
				t = 0.0
				_kawoosh_done = false
				Audio.play("kawoosh", zone.id, zone.gate_pos, 1.0)
				EventBus.gate_state_changed.emit(zone.id)
		ST_KAWOOSH:
			if not _kawoosh_done and t >= 0.12:
				_kawoosh_done = true
				_kill_zone()
				_flash = 1.0
				if spray != null and zone.active:
					spray.restart()
					spray.emitting = true
			if t >= KAWOOSH_TIME:
				state = ST_OPEN_OUT if dest_id != "" else ST_OPEN_IN
				t = 0.0
				open_t = 0.0
				last_transit_t = 0.0
				EventBus.gate_state_changed.emit(zone.id)
		ST_OPEN_OUT:
			open_t += dt
			var idle_for: float = open_t - last_transit_t
			if open_t >= OPEN_MAX or (open_t > 7.0 and idle_for > 6.0 and not _has_pending_travellers()):
				GameState.world.close_wormhole(zone.id)
		ST_OPEN_IN:
			open_t += dt
			_process_arrivals(dt)
		ST_CLOSING:
			if t >= CLOSE_TIME:
				state = ST_IDLE
				chevrons_lit = 0
				dest_id = ""
				src_id = ""
				if zone.id == "earth":
					iris_closed = false
				EventBus.gate_state_changed.emit(zone.id)
				GameState.world.on_gate_idle(zone.id)
	if rig != null:
		_update_visuals(dt)

func _on_chevron(i: int) -> void:
	var lock: bool = i == 7
	Audio.play("chevron_lock" if lock else "chevron", zone.id, zone.gate_pos, 1.0)
	if state == ST_DIAL:
		spin_from = spin_to
		var dir: float = 1.0 if i % 2 == 1 else -1.0
		spin_to = spin_from + dir * deg_to_rad(float(60 + (hash(dest_id + str(i)) % 120)))
		if zone.active or dial_faction == "tauri":
			if zone.active:
				if lock:
					EventBus.subtitle.emit("Chevron seven... locked!", 1.6)
				else:
					EventBus.subtitle.emit("Chevron %s encoded." % str(NUMBER_WORDS[i - 1]), 0.9)

# ------------------------------------------------------------------ visuals

func _build() -> void:
	rig = Node3D.new()
	add_child(rig)
	var stone: Material = Kit.tmat("gate_stone", "volcanic_rock", Color(0.5, 0.52, 0.58), 0.6, 0.75, 0.55)
	var inner_m: Material = Kit.tmat("gate_inner", "rock_wet_dark", Color(1.6, 1.7, 1.9), 0.9, 0.8, 0.5)
	var glyph_m: Material = Kit.mat("gate_glyph", Color(0.62, 0.66, 0.74), 0.35, 0.9)
	var dark: Material = Kit.mat("gate_dark", Color(0.1, 0.1, 0.12), 0.5, 0.8)
	var c: Vector3 = Vector3(0, CENTER_Y, 0)
	# outer ring
	var outer: MeshInstance3D = Kit.torus(rig, R_IN + 0.32, R_OUT, c, stone, Vector3(90, 0, 0), 64)
	outer.scale = Vector3(1, 1.35, 1)
	# inner glyph ring (spins about the gate axis)
	spin = Node3D.new()
	spin.position = c
	rig.add_child(spin)
	var inner: MeshInstance3D = Kit.torus(spin, R_IN - 0.06, R_IN + 0.5, Vector3.ZERO, inner_m, Vector3(90, 0, 0), 64)
	inner.scale = Vector3(1, 0.9, 1)
	for i: int in 39:
		var a: float = TAU * float(i) / 39.0
		var gp: Vector3 = Vector3(sin(a), cos(a), 0) * (R_IN + 0.22)
		for side: float in [0.27, -0.27]:
			var g: MeshInstance3D = Kit.box(spin, Vector3(0.2, 0.3, 0.05), gp + Vector3(0, 0, side), glyph_m)
			g.rotation.z = -a
			var g2: MeshInstance3D = Kit.box(spin, Vector3(0.3, 0.07, 0.05), gp + Vector3(0, 0, side) + Vector3(sin(a + 0.02), cos(a + 0.02), 0) * (0.06 * float((i * 7) % 3 - 1)), glyph_m)
			g2.rotation.z = -a + float((i * 5) % 4) * 0.5
			Kit.no_shadow(g); Kit.no_shadow(g2)
	# chevrons
	for i: int in 9:
		var a: float = deg_to_rad(float(CHEVRON_ANGLES[i]))
		var holder: Node3D = Node3D.new()
		holder.position = c + Vector3(sin(a), cos(a), 0) * (R_OUT - 0.18)
		holder.rotation.z = -a
		rig.add_child(holder)
		Kit.box(holder, Vector3(0.95, 0.62, 1.05), Vector3(0, 0.02, 0), dark)
		Kit.box(holder, Vector3(1.25, 0.2, 0.9), Vector3(0, 0.34, 0), stone)
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = Color(0.35, 0.1, 0.05)
		m.roughness = 0.3
		m.emission_enabled = true
		m.emission = Color(1.0, 0.36, 0.08)
		m.emission_energy_multiplier = 0.0
		chev_mats.append(m)
		var part: Node3D = Node3D.new()
		holder.add_child(part)
		for side: float in [0.5, -0.5]:
			var v: MeshInstance3D = Kit.cyl(part, 0.36, 0.12, Vector3(0, -0.08, side), m, 3, 1.0, Vector3(90, 0, 0))
			v.rotation_degrees = Vector3(90, 90, 0)
		chev_parts.append(part)
	# event horizon
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(R_IN * 2.0 + 0.1, R_IN * 2.0 + 0.1)
	horizon = MeshInstance3D.new()
	horizon.mesh = qm
	horizon.position = c
	horizon_mat = ShaderMaterial.new()
	horizon_mat.shader = load("res://shaders/event_horizon.gdshader")
	horizon.material_override = horizon_mat
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.visible = false
	rig.add_child(horizon)
	# kawoosh
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 24
	sm.rings = 16
	kawoosh = MeshInstance3D.new()
	kawoosh.mesh = sm
	kawoosh_mat = ShaderMaterial.new()
	kawoosh_mat.shader = load("res://shaders/kawoosh.gdshader")
	kawoosh.material_override = kawoosh_mat
	kawoosh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kawoosh.visible = false
	rig.add_child(kawoosh)
	kawoosh_core = MeshInstance3D.new()
	kawoosh_core.mesh = sm
	kawoosh_core_mat = ShaderMaterial.new()
	kawoosh_core_mat.shader = kawoosh_mat.shader
	kawoosh_core_mat.set_shader_parameter("core", 1.0)
	kawoosh_core.material_override = kawoosh_core_mat
	kawoosh_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kawoosh_core.visible = false
	rig.add_child(kawoosh_core)
	# spray of bright droplets thrown out with the plume
	spray = CPUParticles3D.new()
	spray.emitting = false
	spray.one_shot = true
	spray.amount = 140 if Settings.graphics >= 1 else 60
	spray.lifetime = 1.3
	spray.explosiveness = 0.85
	spray.position = c + Vector3(0, 0, 0.4)
	spray.direction = Vector3(0, 0.15, 1)
	spray.spread = 38.0
	spray.initial_velocity_min = 6.0
	spray.initial_velocity_max = 15.0
	spray.gravity = Vector3(0, -6.0, 0)
	spray.damping_min = 2.0
	spray.damping_max = 4.0
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	spray.emission_sphere_radius = 1.6
	spray.scale_amount_min = 0.5
	spray.scale_amount_max = 1.3
	var dm: SphereMesh = SphereMesh.new()
	dm.radius = 0.09
	dm.height = 0.18
	dm.radial_segments = 6
	dm.rings = 3
	dm.material = Kit.unshaded("fx_gate_spray", Color(0.7, 0.9, 1.0), 4.0)
	spray.mesh = dm
	var sc: Curve = Curve.new()
	sc.add_point(Vector2(0, 1))
	sc.add_point(Vector2(1, 0))
	spray.scale_amount_curve = sc
	rig.add_child(spray)
	glow = Kit.omni(rig, c + Vector3(0, 0, 2.5), Color(0.35, 0.65, 1.0), 0.0, 26.0, true)
	# plinth and steps
	var plinth_m: Material = Kit.tmat("gate_plinth", "concrete_wall" if zone.id == "earth" else "sandstone", Color(0.6, 0.6, 0.62) if zone.id == "earth" else _plinth_tint(), 0.25)
	if zone.id == "earth":
		# gate-room embarkation ramp: steel deck, side rails, bolted cradle under the ring
		var steel: Material = Kit.tmat("gate_ramp", "diamond_plate", Color(0.55, 0.57, 0.6), 0.5, 0.8, 0.7)
		Kit.box(rig, Vector3(9.6, 0.9, 2.8), Vector3(0, 0.2, -0.2), plinth_m)
		Kit.box(rig, Vector3(4.2, 0.12, 7.0), Vector3(0, 0.55, 3.6), steel, Vector3(-6.5, 0, 0))
		for sx: float in [-2.1, 2.1]:
			Kit.box(rig, Vector3(0.08, 1.0, 7.0), Vector3(sx, 1.1, 3.6), dark, Vector3(-6.5, 0, 0))
			for k: int in 4:
				Kit.cyl(rig, 0.04, 1.0, Vector3(sx, 0.9 - float(k) * 0.2, 1.0 + float(k) * 1.8), dark, 6)
		for sx2: float in [-4.3, 4.3]:
			Kit.box(rig, Vector3(1.1, 2.0, 2.2), Vector3(sx2, 1.0, -0.2), steel, Vector3(0, 0, -12.0 if sx2 < 0.0 else 12.0))
	else:
		# a stepped stone dais with stairs to the event horizon and raked buttresses holding the ring
		for t: int in 3:
			var wt: float = 12.0 - float(t) * 1.8
			var dt: float = 5.6 - float(t) * 1.3
			Kit.box(rig, Vector3(wt, 0.42, dt), Vector3(0, 0.05 + float(t) * 0.4, -0.2 + float(t) * 0.1), plinth_m)
		for k2: int in 4:
			Kit.box(rig, Vector3(4.6, 0.3, 0.7), Vector3(0, 0.12 + float(k2) * 0.28, 4.6 - float(k2) * 0.55), plinth_m)
		for sx3: float in [-1.0, 1.0]:
			var bp: Vector3 = Vector3(sx3 * 4.5, 1.6, -0.2)
			Kit.box(rig, Vector3(1.2, 3.2, 2.0), bp, plinth_m, Vector3(0, 0, sx3 * 14.0))
			Kit.box(rig, Vector3(1.5, 0.35, 2.3), bp + Vector3(sx3 * 0.35, 1.6, 0), stone, Vector3(0, 0, sx3 * 14.0))
			# glyph band on each buttress
			Kit.box(rig, Vector3(0.9, 0.18, 0.05), bp + Vector3(0, 0.4, 1.02), glyph_m, Vector3(0, 0, sx3 * 14.0))
	# ground warning marker over the kawoosh zone
	var mq: QuadMesh = QuadMesh.new()
	mq.size = Vector2(6.4, 8.0)
	mq.orientation = PlaneMesh.FACE_Y
	marker = MeshInstance3D.new()
	marker.mesh = mq
	marker.position = Vector3(0, 0.22, 4.2)
	var hm: ShaderMaterial = ShaderMaterial.new()
	hm.shader = load("res://shaders/hazard.gdshader")
	marker.material_override = hm
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	rig.add_child(marker)
	if zone.id == "earth":
		var iq: QuadMesh = QuadMesh.new()
		iq.size = Vector2(R_IN * 2.0 + 0.3, R_IN * 2.0 + 0.3)
		iris = MeshInstance3D.new()
		iris.mesh = iq
		iris.position = c + Vector3(0, 0, 0.12)
		iris_mat = ShaderMaterial.new()
		iris_mat.shader = load("res://shaders/iris.gdshader")
		iris.material_override = iris_mat
		iris.visible = false
		rig.add_child(iris)
		for sx: float in [-6.2, 6.2]:
			var post_m: Material = Kit.mat("warn_post", Color(0.2, 0.22, 0.25), 0.5, 0.7)
			Kit.cyl(rig, 0.18, 5.5, Vector3(sx, 2.75, 0.4), post_m, 8)
			var lamp_m: StandardMaterial3D = StandardMaterial3D.new()
			lamp_m.albedo_color = Color(0.5, 0.05, 0.03)
			lamp_m.emission_enabled = true
			lamp_m.emission = Color(1, 0.1, 0.05)
			lamp_m.emission_energy_multiplier = 0.0
			Kit.cyl(rig, 0.3, 0.45, Vector3(sx, 5.7, 0.4), lamp_m, 10)
			var sl: SpotLight3D = SpotLight3D.new()
			sl.position = Vector3(sx, 5.7, 0.4)
			sl.light_color = Color(1.0, 0.12, 0.06)
			sl.light_energy = 0.0
			sl.spot_range = 30.0
			sl.spot_angle = 38.0
			sl.rotation_degrees = Vector3(-18, 0, 0)
			rig.add_child(sl)
			warn_lights.append([sl, lamp_m])
	else:
		_build_dhd(stone)

func _plinth_tint() -> Color:
	match zone.biome:
		"forest": return Color(0.62, 0.62, 0.58)
		"volcanic": return Color(0.4, 0.36, 0.36)
		"storm": return Color(0.5, 0.56, 0.6)
	return Color(0.95, 0.82, 0.62)

func _build_dhd(stone: Material) -> void:
	var d: Node3D = Node3D.new()
	d.position = Vector3(5.6, 0, 9.5)
	d.rotation_degrees = Vector3(0, 180, 0)
	rig.add_child(d)
	Kit.cyl(d, 0.55, 1.0, Vector3(0, 0.5, 0), stone, 10, 0.75)
	var top: Node3D = Node3D.new()
	top.position = Vector3(0, 1.15, 0)
	top.rotation_degrees = Vector3(-28, 0, 0)
	d.add_child(top)
	Kit.cyl(top, 1.15, 0.3, Vector3.ZERO, stone, 20, 0.92)
	dhd_buttons = StandardMaterial3D.new()
	dhd_buttons.albedo_color = Color(0.3, 0.24, 0.16)
	dhd_buttons.roughness = 0.4
	dhd_buttons.metallic = 0.6
	dhd_buttons.emission_enabled = true
	dhd_buttons.emission = Color(1.0, 0.6, 0.2)
	dhd_buttons.emission_energy_multiplier = 0.0
	for i: int in 19:
		var a: float = TAU * float(i) / 19.0
		Kit.box(top, Vector3(0.22, 0.08, 0.2), Vector3(sin(a) * 0.85, 0.17, cos(a) * 0.85), dhd_buttons, Vector3(0, rad_to_deg(a), 0))
	for i: int in 12:
		var a2: float = TAU * float(i) / 12.0
		Kit.box(top, Vector3(0.18, 0.08, 0.16), Vector3(sin(a2) * 0.55, 0.17, cos(a2) * 0.55), dhd_buttons, Vector3(0, rad_to_deg(a2), 0))
	dhd_dome = StandardMaterial3D.new()
	dhd_dome.albedo_color = Color(0.5, 0.12, 0.05)
	dhd_dome.roughness = 0.15
	dhd_dome.emission_enabled = true
	dhd_dome.emission = Color(1.0, 0.25, 0.05)
	dhd_dome.emission_energy_multiplier = 0.15
	Kit.sphere(top, 0.3, Vector3(0, 0.18, 0), dhd_dome, Vector3(1, 0.6, 1))

func _update_visuals(dt: float) -> void:
	if not zone.active:
		Audio.loop_stop("ring_" + zone.id)
		Audio.loop_stop("hum_" + zone.id)
		return
	var dialing: bool = state == ST_DIAL
	var open_now: bool = is_open()
	if dialing: Audio.loop_start("ring_" + zone.id, "ring", 0.5)
	else: Audio.loop_stop("ring_" + zone.id)
	if open_now or state == ST_KAWOOSH: Audio.loop_start("hum_" + zone.id, "hum", 0.45)
	else: Audio.loop_stop("hum_" + zone.id)
	marker.visible = is_dangerous()
	# chevron lights
	for i: int in 9:
		var want: float = 0.0
		if i < chevrons_lit and state != ST_IDLE:
			want = 3.2
			if state == ST_CLOSING:
				# dim in reverse order
				var k: float = t / CLOSE_TIME
				want = 3.2 if float(chevrons_lit - 1 - i) / 7.0 > k else 0.0
		var m: StandardMaterial3D = chev_mats[i]
		var cur_e: float = m.emission_energy_multiplier
		# flash brighter at the moment of locking
		if want > cur_e + 0.5 and cur_e < 0.1:
			cur_e = 9.0
		m.emission_energy_multiplier = lerpf(cur_e, want, minf(1.0, dt * 5.0))
	# inner ring spin (outgoing only) with ease in/out and a little overshoot
	if dialing:
		var local: float = fmod(t, CHEVRON_STEP) / CHEVRON_STEP
		var e: float = clampf(local / 0.8, 0.0, 1.0)
		var ease_v: float = e * e * (3.0 - 2.0 * e)
		var over: float = sin(clampf((local - 0.8) / 0.2, 0.0, 1.0) * PI) * 0.035
		spin.rotation.z = lerpf(spin_from, spin_to, ease_v) + over * signf(spin_to - spin_from)
		# top chevron clunks down as each symbol is encoded
		var top_part: Node3D = chev_parts[6]
		top_part.position.y = -0.2 * sin(clampf(local / 0.25, 0.0, 1.0) * PI) if t > CHEVRON_STEP * 0.9 else 0.0
	else:
		(chev_parts[6] as Node3D).position.y = 0.0
	# DHD
	if dhd_dome != null:
		var active_dhd: bool = state != ST_IDLE
		dhd_dome.emission_energy_multiplier = (2.0 + sin(GameState.time * 6.0) * 1.2) if active_dhd else 0.15
		dhd_buttons.emission_energy_multiplier = lerpf(dhd_buttons.emission_energy_multiplier, 1.6 if active_dhd else 0.0, minf(1.0, dt * 4.0))
	# horizon / kawoosh
	_flash = maxf(0.0, _flash - dt * 2.5)
	var hz_open: float = 0.0
	var glow_e: float = 0.0
	kawoosh.visible = false
	kawoosh_core.visible = false
	match state:
		ST_KAWOOSH:
			var k: float = clampf(t / KAWOOSH_TIME, 0.0, 1.0)
			hz_open = clampf(k * 6.0, 0.0, 1.0)
			var reach: float = sin(pow(k, 0.55) * PI)
			var length: float = 0.5 + reach * 8.5
			kawoosh.visible = true
			kawoosh.position = Vector3(0, CENTER_Y, length * 0.5 - 0.3)
			kawoosh.scale = Vector3(4.6 - reach * 1.4, 4.6 - reach * 1.4, length)
			kawoosh_mat.set_shader_parameter("k", k)
			kawoosh_core.visible = true
			kawoosh_core.position = Vector3(0, CENTER_Y, length * 0.42 - 0.3)
			kawoosh_core.scale = Vector3(2.4 - reach * 0.6, 2.4 - reach * 0.6, length * 0.86)
			kawoosh_core_mat.set_shader_parameter("k", k)
			glow_e = 10.0 + reach * 22.0
		ST_OPEN_OUT, ST_OPEN_IN:
			hz_open = 1.0
			glow_e = 3.0 + sin(GameState.time * 9.0) * 0.5 + sin(GameState.time * 23.0) * 0.35
		ST_CLOSING:
			var kc: float = clampf(t / (CLOSE_TIME * 0.6), 0.0, 1.0)
			hz_open = 1.0 - kc * kc
			glow_e = 3.0 * (1.0 - kc)
	horizon.visible = hz_open > 0.01
	if horizon.visible:
		horizon_mat.set_shader_parameter("open", hz_open)
		horizon_mat.set_shader_parameter("flash", _flash)
		for i: int in 3:
			var r: Vector3 = _ripples[i]
			r.z += dt
			_ripples[i] = r
			horizon_mat.set_shader_parameter("ripple%d" % i, r)
	glow.light_energy = glow_e + _flash * 8.0
	glow.visible = glow.light_energy > 0.05
	# iris and warning lights on Earth
	if iris != null:
		iris_k = move_toward(iris_k, 1.0 if iris_closed else 0.0, dt * 1.6)
		iris.visible = iris_k > 0.01
		iris_mat.set_shader_parameter("closed", iris_k)
		var alarm: bool = state != ST_IDLE and state != ST_CLOSING and (dial_faction != "tauri" or is_dangerous())
		for wl: Array in warn_lights:
			var sl: SpotLight3D = wl[0]
			var lm: StandardMaterial3D = wl[1]
			sl.light_energy = 14.0 if alarm else 0.0
			sl.visible = alarm
			sl.rotation.y += dt * 5.0
			lm.emission_energy_multiplier = 5.0 if alarm else 0.0
