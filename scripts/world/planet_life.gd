extends Node3D
## Visual-only world inhabitants. No entities, path requests, simulation RNG or
## saved state. Each zone sleeps with its decor and creates models on sight.

const Fauna := preload("res://scripts/world/native_fauna.gd")
const Resident := preload("res://scripts/world/native_resident.gd")

class Flight:
	var kind: String
	var center: Vector3
	var radius: Vector2
	var speed: float
	var start: float
	var phase: float
	var size: float
	var extra: bool
	var model: MeshInstance3D

class Walk:
	var origin: Vector3
	var end: Vector3
	var pos: Vector3
	var forward: bool
	var stop: float
	var gesture: String
	var facing: float
	var gait: float
	var effort: float
	var pace: float
	var size: float
	var cargo: bool
	var caravan: Walk
	var gate_slot := -1
	var variant: int
	var model: Node3D

var _zone: PlanetZone
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _greeter: Walk
var _greeting := ""
var _arrival := 0.
var _flights: Array[Flight] = []
var _walks: Array[Walk] = []
var _meshes := {}
var _banks := preload("res://scripts/world/shore_gardens.gd").new()
var _habitat: Node3D
var _surface: ShaderMaterial

static func populate(z: PlanetZone, ctx := {}) -> void:
	if GameState.headless or z.id not in ["abydos", "chulak", "tollan", "heliopolis", "cimmeria", "nox", "tollana", "heruur", "edora", "langara", "kheb"]:
		return
	var life := new()
	life.name = "PlanetLife"
	life._zone = z
	life._rng.seed = hash("life/" + z.id)
	z.decor.add_child(life)
	life._places()
	life._gardens(ctx)
	life.visibility_changed.connect(life._visibility)
	life._visibility()

func _gardens(ctx: Dictionary) -> void:
	_habitat = Node3D.new()
	_habitat.name = "Banks"
	add_child(_habitat)
	_banks.populate(_zone,_habitat,ctx)
	if _zone.terrain_mi:
		_surface = _zone.terrain_mi.material_override

func _visibility() -> void:
	set_process(is_visible_in_tree())

func _places() -> void:
	var gate := _zone.gate_pos
	var poi := _zone.poi
	var plaza := gate + _zone.gate_dir * 14.0
	match _zone.id:
		"edora":
			_flock("hawk",plaza,2,20,12,8.)
			_flock("kite",poi.village,3,21,12,8.5)
			_walk(poi.village,Vector2(6,1),Vector2(-5,4),"Interact")
			_converse(poi.village,Vector2(-2,-3))
		"kheb":
			_flock("petrel",poi.lake,4,14,10,7.8)
			_flock("raven",plaza,3,21,13,8.)
		"langara":
			_flock("gull",poi.lake,3,23,13,9.6)
			_flock("gull",plaza,3,22,13,10.)
			_walk(poi.village,Vector2(-9,1),Vector2(11,0),"Idle")
			_converse(poi.village,Vector2(-5,4))
			_walk(poi.beacon,Vector2(6,0),Vector2(-5,1),"Fixing_Kneeling")
		"abydos":
			var town: Vector3 = poi.nagada
			# Traffic keeps to the side of the gate and enters the market
			# along the open west approach, away from the alliance building.
			_walk(gate, Vector2(11, 10), Vector2(24, 17), "", true)
			# Frame the first sighting between the obelisks, below the flock.
			_walks[0].pos = _walks[0].origin.lerp(_walks[0].end, 0.12)
			_walk(town, Vector2(-21, -7), Vector2(-7, -2.5), "", true)
			_walk(town, Vector2(-16, -3.4), Vector2(-2.55, -0.5), "Interact")
			_walk(town, Vector2(-3.6, 4.2), Vector2(3.1, 3.0), "Idle")
			_walk(town, Vector2(4.5, 2), Vector2(3.4, -3.5), "Fixing_Kneeling")
			_converse(town, Vector2(-0.7, -4.9))
			_flock("hawk", plaza, 3, 22, 13, 8.5, 2.03)
			_flock("hawk", town, 2, 20, 15, 7.5)
			_flock("hawk", poi.cartouche, 2, 27, 13, 8.0)
			# A merchant keeps pace on the near side of the pack animal.
			_walk(gate, Vector2(9.5, 11.6), Vector2(22.5, 18.6), "Idle")
			_walks.back().caravan = _walks.front()
		"chulak":
			var village: Vector3 = poi.village
			_walk(village, Vector2(-4.1, 2.9), Vector2(2, 3), "Fixing_Kneeling")
			_walk(village, Vector2(4.6, 2.7), Vector2(3.1, -3.9), "Idle")
			_converse(village, Vector2(-2, -3.4))
			_flock("raven", plaza, 5, 19, 14, 8.6)
			_flock("raven", village, 4, 16, 14, 7.1)
			_flock("gull", poi.lake, 5, 28, 8.4, 8.6)
		"tollan":
			# The old city is deserted. Heat columns carry fork-tailed scavengers.
			_flock("ashwing", plaza, 3, 16, 12, 6.8)
			_flock("ashwing", poi.city, 4, 18, 16, 8.3)
			_flock("ashwing", poi.outpost, 2, 23, 15, 8.6)
		"heliopolis":
			_flock("petrel", plaza, 5, 25, 12, 10.8)
			_flock("petrel", poi.ruins, 3, 19, 16, 10.5)
			_flock("petrel", gate + Vector3(32, 0, -34), 6, 24, 7, 11.3)
		"cimmeria":
			var port: Vector3 = poi.village
			_walk(port, Vector2(-1, -6), Vector2(-1.5, 3.9), "Idle")
			_walk(port, Vector2(5, 3.4), Vector2(8.7, 13), "Fixing_Kneeling")
			_converse(port, Vector2(2.6, -0.8))
			_flock("gull", plaza, 4, 19, 13, 8.9)
			_flock("gull", port, 4, 18, 11.6, 9.4)
			_flock("petrel", gate + Vector3(26, 0, -41), 5, 23, 6.5, 11.4)
		"nox":
			# A family of luminous forest rays descends beneath
			# the old trees, staying inside the twelve-metre clearing.
			_flock("glideray", plaza, 2, 10, 8.5, 3.9)
			_flock("glideray", poi.grove, 3, 7.6, 5.5, 2.7)
			_flock("glideray", poi.lake, 4, 22, 8.2, 4.2)
		"tollana":
			var city: Vector3 = poi.city
			_walk(city, Vector2(2, 11.75), Vector2(2, 23), "Idle")
			_walk(city, Vector2(-3, 21), Vector2(-3, 11.75), "Interact")
			_walk(city, Vector2(-13, -0.6), Vector2(-26, -0.6), "Idle")
			_converse(city, Vector2(15, 0))
			_flock("skiff", plaza, 2, 26, 14, 10.5)
			_flock("skiff", city, 2, 39, 15, 13.5)
			_flock("gull", poi.lake, 4, 19, 7, 9.6)
		"heruur":
			_flock("kite", plaza, 2, 22, 14, 8.2)
			_flock("kite", poi.fortress, 4, 27, 23, 8.8)
			_flock("kite", poi.village, 3, 21, 14, 7.6)

	# Keep this group inside the no-build apron, opposite the DHD and
	# the Abydonian caravan. It never owns cells or blocks a transit.
	if _zone.id in Resident.DYES:
		var positions := [Vector2(-7.4,13.), Vector2(-9.4,10.), Vector2(-9.1,15.)]
		if _zone.id=="chulak":
			# The avenue is lined with columns at z +8 and +17.
			positions[1]=Vector2(-6.15,10.65)
			positions[2]=Vector2(-6.15,15.3)
		for i in positions.size():
			_walk(gate,positions[i],positions[i],"Idle")
			var w: Walk = _walks.back()
			w.gate_slot = i
			w.facing = atan2(-positions[i].x,9.-positions[i].y)
			if i==0:
				_greeter=w
				w.size=1.18

## Positions are local to the zone. Worlds without a reception return no target.
func greeter_position() -> Vector3:
	return _zone.snap(_greeter.pos) if _greeter!=null else Vector3.INF

func civilian_positions() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for w: Walk in _walks:
		if not w.cargo and w.model!=null and w.model.is_visible_in_tree() and _zone.is_visible_at(w.pos):
			found.append(w.model.position)
	return found

func greet(kind: String) -> void:
	if _greeter==null or (_greeting==kind and _time-_arrival<1.25):
		return
	_arrival=_time
	_greeting=kind

## Everyone returns to their original place after the encounter. A late
## start by the spokesperson lets the others react first and keeps the
## spokesperson available instead of running out of the player's sight.
func _respond(w: Walk,dt: float) -> String:
	var i:=w.gate_slot
	var lead:=i==0
	var t:=_time-_arrival-(.74 if lead else .19*(i-1))
	var goal:=w.origin
	var pose:="Idle_Talking" if sin(_time*.88+i*2.)>.68 else "Idle"
	var pace:=1.41
	var focal:=_zone.gate_pos+Vector3.BACK*9.
	if not _greeting.is_empty() and t>=0. and t<8.:
		pose="Idle"
		match _greeting:
			"reverence":
				if t<5.2:
					pose="Fixing_Kneeling"
			"fear":
				if t<4.6:
					var offset: Vector3=[Vector3(-1.56,0,.59),Vector3(-4.7,0,1.84),Vector3(-3.6,0,3.7)][i]
					goal+=offset
					pace=3.76
					pose="Crouch_Idle"
				elif lead:
					pose="Idle_Talking"
			"caution","resistance":
				if t<2.72:
					goal+=Vector3(-1.2 if lead else -2.9,0,-.8 if i==1 else .62)
					if _zone.id=="chulak" and not lead:
						goal.z=_zone.gate_pos.z+(11.6 if i==1 else 14.7)
					pose="Crouch_Idle"
					pace=3.1
				elif t<6.3 and lead:
					goal+=Vector3(2.1,0,-1.1)
					pose="Interact" if _greeting=="resistance" else "Idle_Talking"
			"friendly":
				if t<6.:
					goal+=Vector3(2.9 if lead else 1.54,0,-.77)
					pose="Idle_Talking" if lead else "Interact"
					pace=1.66
	var walking:=w.pos.distance_squared_to(goal)>.007
	var direction:=w.pos.direction_to(goal if walking else focal)
	w.facing=rotate_toward(w.facing,atan2(direction.x,direction.z),dt*6.6)
	if walking:
		var next:=w.pos.move_toward(goal,dt*pace)
		if _open(next,false) and _open(next+direction*.35,false):
			w.pos=next
			w.pace=pace
			return "Jog_Fwd" if pace>2. else "Walk"
	return pose

func _flock(kind: String, p: Vector3, count: int, radius: float, height: float, speed: float, start := -1.0) -> void:
	if start < 0.0:
		start = _rng.randf_range(0.65, 2.55)
	var dir := _rng.randf_range(0.0, 1.0) > 0.5
	var center := _zone.snap(p) + Vector3.UP * height
	for i: int in count:
		var f := Flight.new()
		f.kind = kind
		f.extra = i > 1
		f.center = center + Vector3.UP * (0.38 * i)
		var lane := (1 if i % 2 == 0 else -1) * i * 0.83
		f.radius = Vector2(radius + lane, radius * 0.72 + lane)
		f.speed = (speed / radius) * (1.0 if dir else -1.0)
		f.start = start - i * (0.48 if kind == "skiff" else 3.6 / radius) * signf(f.speed)
		f.size = _rng.randf_range(0.91, 1.16)
		if kind == "glideray":
			f.size *= 1.44 if i == 0 else 0.88
		if kind == "raven":
			f.size *= 0.72
		f.phase = _rng.randf_range(0.0, TAU)
		_flights.append(f)

func _walk(center: Vector3, a: Vector2, b: Vector2, gesture: String, cargo := false) -> void:
	var w := Walk.new()
	w.origin = _zone.snap(center + Vector3(a.x, 0, a.y))
	w.end = _zone.snap(center + Vector3(b.x, 0, b.y))
	w.pos = w.origin.lerp(w.end, _rng.randf_range(0.15, 0.85))
	w.forward = _rng.randf() < 0.5
	w.gesture = gesture
	w.variant = _walks.size()
	w.size = _rng.randf_range(0.98, 1.08) if cargo else _rng.randf_range(1.04, 1.14)
	w.pace = _rng.randf_range(0.9, 1.12) if cargo else _rng.randf_range(1.15, 1.57)
	w.cargo = cargo
	w.gait = _rng.randf_range(0, TAU)
	var dir := (w.end - w.origin) * (1.0 if w.forward else -1.0)
	w.facing = atan2(dir.x, dir.z)
	_walks.append(w)

func _converse(center: Vector3, offset: Vector2) -> void:
	for side: int in [-1, 1]:
		var p := offset + side * Vector2(0.74, 0.27)
		_walk(center, p, p, "Idle_Talking")
		var w := _walks.back() as Walk
		w.facing = atan2(-side * 0.74, -side * 0.27)

func _make_model(kind: String, size: float) -> MeshInstance3D:
	if not _meshes.has(kind):
		_meshes[kind] = Fauna.new().build(kind)
	var model := MeshInstance3D.new()
	model.mesh = _meshes[kind]
	model.scale = Vector3.ONE * size
	model.name = kind
	add_child(model)
	return model

func _process(delta: float) -> void:
	if not _zone.active:
		return
	var world := GameState.world
	if world != null:
		delta = 0.0 if world.paused or world.user_paused or GameState.over else delta * world.speed
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_time += delta
	if _surface:
		_surface.set_shader_parameter("breeze",_time)
		_surface.set_shader_parameter("near_detail",Settings.graphics>0)
	_habitat.visible = Settings.graphics>0
	if _banks.paint and _habitat.visible:
		_banks.paint.set_shader_parameter("breeze",_time)
	for f: Flight in _flights:
		_fly(f, camera)
	for w: Walk in _walks:
		_stroll(w, delta, camera)

func _seen(p: Vector3, camera: Camera3D) -> bool:
	if not _zone.is_visible_at(p):
		return false
	var point := _zone.global_position + p
	var dist := point.distance_squared_to(camera.global_position)
	if dist < 25 or dist > 44000:
		return false
	# Allow several metres beyond the screen edge for wing tips and shadows.
	return camera.is_position_in_frustum(point - camera.global_basis.z * 7.0)

func _fly(f: Flight, cam: Camera3D) -> void:
	if f.extra and Settings.graphics == 0:
		if f.model != null:
			f.model.visible = false
		return
	var ray := f.kind == "glideray"
	var ship := f.kind == "skiff"
	var t := _time * f.speed + f.start
	var pulse := _time * 0.72 + f.phase
	var rz := f.radius.y + (0.0 if ship else sin(pulse) * 0.71)
	var p := f.center + Vector3(f.radius.x * cos(t), sin(pulse) * (0.24 if ship else 0.86), rz * sin(t))
	if not _seen(p, cam):
		if f.model != null:
			f.model.visible = false
		return
	if f.model == null:
		f.model = _make_model(f.kind, f.size)
	f.model.visible = true
	# Clear changing terrain, even at the edge of the coastal cliffs.
	p.y = maxf(p.y, _zone.height_at(p.x, p.z) + 5.0)
	f.model.position = p
	var bank := 0.095 if ship else (0.19 if ray else 0.37)
	var heading := atan2(-f.speed * f.radius.x * sin(t), f.speed * rz * cos(t))
	f.model.rotation = Vector3(-0.063 * cos(pulse), heading, signf(f.speed) * (bank + sin(2 * t) * bank * 0.29))
	if not ship:
		var beat := _time * (2.6 if ray else 14.0 / f.size) + f.phase
		var power := 0.43 if ray else 0.035 + 0.61 * smoothstep(0.08, 0.67, sin(pulse * 1.38))
		f.model.set_instance_shader_parameter(&"motion", Vector3(beat, power, _time))

func _open(p: Vector3, cargo: bool) -> bool:
	# Decor.nagada marks the ENTIRE walled market solid to outside units.
	# These interior aisles are authored with the stalls, well and houses.
	# Keep checking occupancy without making even one cell walkable.
	if _zone.id == "abydos" and p.distance_squared_to(_zone.poi.nagada) < 25.0 * 25.0:
		var cell := _zone.cell_of(p)
		return _zone.occ[cell.y * _zone.n + cell.x] == 0
	if _zone.pos_blocked(p):
		return false
	if cargo:
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			if _zone.pos_blocked(p + d * 0.93):
				return false
	return true

func _stroll(w: Walk, dt: float, camera: Camera3D) -> void:
	var talking := w.origin == w.end
	var walking := false
	if w.caravan != null:
		w.pos = w.caravan.pos + (w.origin - w.caravan.origin)
		w.facing = w.caravan.facing
		w.pace = w.caravan.pace
		walking = w.caravan.stop <= 0 and _open(w.caravan.pos, true)
	if not _open(w.pos, w.cargo):
		# A building can occupy an old path at any time. Never reserve the
		# ground or change the nav grid. Let the resident retire behind it.
		if w.model != null:
			w.model.visible = false
		return
	if not talking and w.caravan == null:
		w.stop -= dt
		var target := w.end if w.forward else w.origin
		var dir := w.pos.direction_to(target)
		if w.stop < (1.65 if w.cargo else 0.87):
			w.facing = rotate_toward(w.facing, atan2(dir.x, dir.z), dt * (2.1 if w.cargo else 4.3))
		if w.stop <= 0.0:
			var next := w.pos.move_toward(target, dt * w.pace)
			if w.pos.distance_to(target) < 0.04 or not _open(next + dir * (1.0 if w.cargo else 0.45), w.cargo):
				w.forward = not w.forward
				w.stop = _rng.randf_range(2.75, 6.5)
			else:
				w.pos = next
				w.gait += dt * w.pace * PI / (0.8 * w.size)
				walking = true
	var reaction := _respond(w,dt) if w.gate_slot>=0 else ""
	if (w.gate_slot<0 and Settings.graphics == 0 and (talking or (w.variant % 2 == 1 and not w.cargo))) or not _seen(w.pos, camera):
		if w.model != null:
			w.model.visible = false
		return
	if w.model == null:
		if w.cargo:
			w.model = _make_model("carrier", w.size)
		else:
			var resident := Resident.new()
			add_child(resident)
			resident.prepare(_zone.id, w.variant, w.gait, w.gate_slot==0)
			resident.scale = Vector3.ONE * w.size
			w.model = resident
	w.model.visible = true
	w.model.position = _zone.snap(w.pos)
	w.model.rotation.y = w.facing
	if w.cargo:
		w.effort = move_toward(w.effort, 1.0 if walking else 0.0, dt * 4.2)
		w.model.position.y += 0.031 * absf(sin(w.gait)) * w.effort
		(w.model as MeshInstance3D).set_instance_shader_parameter(&"motion", Vector3(w.gait, w.effort, _time))
	else:
		if not reaction.is_empty():
			var rate:=.94
			if reaction=="Jog_Fwd": rate=w.pace/(3.1*w.size)
			if reaction=="Walk": rate=w.pace/(1.35*w.size)
			if reaction=="Fixing_Kneeling": rate=.24
			(w.model as Resident).step(dt,reaction,rate)
			return
		var gesture := "Idle"
		if walking:
			gesture = "Walk"
		elif talking and floori(_time / 4.5) % 2 == w.variant % 2:
			gesture = "Idle_Talking"
		elif not talking and not w.forward and w.stop > 0.7:
			gesture = w.gesture
		(w.model as Resident).step(dt, gesture, w.pace / (1.35 * w.size) if walking else 0.94)
