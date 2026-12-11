class_name Building
extends Entity
## A structure: construction, production queue, rally point, optional turret, optional infinite resource node.

const QUEUE_MAX: int = 5

var cell: Vector2i
var size: Vector2i
var cells: Array = []
var built: bool = false
var progress: float = 0.0
var build_time: float = 10.0
var queue: Array = []        # [{kind, id, time, t, cost}]
var rally: Vector3 = Vector3.ZERO
var rally_set: bool = false
var rally_gather: Node3D = null
var node_worker: Node3D = null
var blocked_pop: bool = false
var dropoff_allied: bool = false
var vis: Node3D = null
var scaffold: Node3D = null
var rot: int = 0

var atk: Dictionary = {}
var target: Entity = null
var cd_timer: float = 0.0
var _acq_t: float = 0.0
var _smoke_t: float = 0.0

func setup(z: PlanetZone, type: String, fac: String, c: Vector2i, prebuilt: bool) -> void:
	zone = z
	type_id = type
	faction = fac
	def = DataDB.buildings[type]
	is_building = true
	armor = "building"
	max_hp = float(def["hp"])
	sight = float(def.get("sight", 16))
	var base_size: Vector2i = Vector2i(int(def["size"][0]), int(def["size"][1]))
	size = Vector2i(base_size.y, base_size.x) if rot % 2 == 1 else base_size
	cell = c
	cells = z.footprint(c, size)
	position = z.footprint_center(c, size)
	radius = float(maxi(size.x, size.y)) * PlanetZone.CELL * 0.5
	height = 5.0
	build_time = maxf(float(def.get("build_time", 10)), 0.1)
	atk = def.get("attack", {})
	attackable = not bool(def.get("invulnerable", false))
	z.set_occ(cells, true)
	z.buildings.append(self)
	rally = position + z.gate_dir * (radius + 3.0)
	if not GameState.headless:
		vis = BuildingVisuals.build(type, fac, base_size)
		vis.rotation.y = float(rot) * PI * 0.5
		add_child(vis)
		height = BuildingVisuals.height_of(type)
		seen = fac == "tauri"
		visible = seen
	if prebuilt:
		hp = max_hp
		progress = 1.0
		_finish(true)
	else:
		hp = max_hp * 0.1
		progress = 0.0
		if vis != null:
			scaffold = BuildingVisuals.scaffold(size, height)
			add_child(scaffold)
			_update_construction_visual()

func accepts_dropoff(fac: String) -> bool:
	if not def.get("dropoff", false):
		return false
	return fac == faction or (dropoff_allied and fac == "tauri")

func add_work(dt: float) -> void:
	if not built:
		progress += dt / build_time
		hp = minf(max_hp, hp + max_hp * 0.9 * dt / build_time)
		if progress >= 1.0:
			_finish(false)
		else:
			_update_construction_visual()
		if zone.active and randf() < dt * 2.0:
			Audio.play("build", zone.id, position, 0.35)
	elif hp < max_hp:
		heal(max_hp * dt / (build_time * 1.5 + 5.0))

func _update_construction_visual() -> void:
	if vis == null:
		return
	var k: float = clampf(progress, 0.0, 1.0)
	vis.position.y = -height * (1.0 - k) * 0.92
	if scaffold != null:
		scaffold.visible = not built

func _finish(initial: bool) -> void:
	built = true
	progress = 1.0
	if vis != null:
		vis.position.y = 0.0
	if scaffold != null:
		scaffold.queue_free()
		scaffold = null
	_update_bar()
	if GameState.world != null:
		GameState.world.on_building_changed(self, initial)
	if not initial and faction == "tauri":
		EventBus.alert.emit("%s complete" % str(def["name"]), "info", zone.id, position)
		Audio.play_ui("complete", 0.6)

# ------------------------------------------------------------------ production

func queue_len() -> int:
	return queue.size()

## Queue a unit. Returns "" on success or the reason it failed.
func queue_unit(id: String) -> String:
	if not built:
		return "Still under construction"
	if queue.size() >= QUEUE_MAX:
		return "Queue is full"
	var ud: Dictionary = DataDB.units[id]
	if not GameState.spend(faction, ud["cost"]):
		return "Not enough resources"
	queue.append({"kind": "unit", "id": id, "time": float(ud["train_time"]), "t": 0.0, "cost": ud["cost"]})
	return ""

func queue_tech(kind: String, id: String) -> String:
	if not built:
		return "Still under construction"
	if queue.size() >= QUEUE_MAX:
		return "Queue is full"
	var d: Dictionary = DataDB.research[id] if kind == "research" else DataDB.upgrades[id]
	if kind == "research":
		if GameState.flags.has("research_" + id) or GameState.flags.has("researching_" + id):
			return "Already researched"
		var req: String = str(d.get("requires", ""))
		if req != "" and not GameState.flags.has(req):
			return "Requirement not met"
		if GameState.stage(str(d["reveals"])) >= GameState.STAGE_KNOWN:
			return "Address already known"
		for q: Dictionary in queue:
			if str(q["kind"]) == "research":
				return "One project at a time"
	else:
		if GameState.has_upgrade(faction, id) or GameState.flags.has("upgrading_%s_%s" % [faction, id]):
			return "Already developed"
	if not GameState.spend(faction, d["cost"]):
		return "Not enough resources"
	if kind == "research":
		GameState.flags["researching_" + id] = true
	else:
		GameState.flags["upgrading_%s_%s" % [faction, id]] = true
	queue.append({"kind": kind, "id": id, "time": float(d["time"]), "t": 0.0, "cost": d["cost"]})
	return ""

func cancel_last() -> void:
	if queue.is_empty():
		return
	var q: Dictionary = queue.pop_back()
	GameState.refund(faction, q["cost"])
	_clear_flag(q)

func _clear_flag(q: Dictionary) -> void:
	if str(q["kind"]) == "research":
		GameState.flags.erase("researching_" + str(q["id"]))
	elif str(q["kind"]) == "upgrade":
		GameState.flags.erase("upgrading_%s_%s" % [faction, str(q["id"])])

func tick(dt: float) -> void:
	if not built:
		return
	if not queue.is_empty():
		var q: Dictionary = queue[0]
		var kind: String = str(q["kind"])
		blocked_pop = false
		if kind == "unit":
			var ud: Dictionary = DataDB.units[str(q["id"])]
			var f: Dictionary = GameState.factions[faction]
			if int(f["pop"]) + int(ud["pop"]) > int(f["pop_cap"]):
				blocked_pop = true
		if not blocked_pop:
			q["t"] = float(q["t"]) + dt
			if float(q["t"]) >= float(q["time"]):
				queue.pop_front()
				_complete(q)
	if not atk.is_empty():
		_tick_turret(dt)
	if vis != null and zone.active and hp < max_hp * 0.5:
		_smoke_t -= dt
		if _smoke_t <= 0.0:
			_smoke_t = 0.5
			FX.smoke(zone, position + Vector3(randf_range(-1, 1) * radius * 0.4, height * 0.8, randf_range(-1, 1) * radius * 0.4), 1.0)

func _complete(q: Dictionary) -> void:
	match str(q["kind"]):
		"unit":
			var p: Vector3 = spawn_point()
			var u: Unit = GameState.world.spawn_unit(str(q["id"]), faction, zone, p)
			GameState.stat_add(faction, "trained")
			if rally_gather != null and is_instance_valid(rally_gather) and rally_gather.alive and u.worker:
				u.order_gather(rally_gather)
			else:
				u.order_move(rally + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)))
			if faction == "tauri":
				Audio.play_ui("complete", 0.4)
		"research":
			var rd: Dictionary = DataDB.research[str(q["id"])]
			GameState.flags.erase("researching_" + str(q["id"]))
			GameState.flags["research_" + str(q["id"])] = true
			GameState.discover(str(rd["reveals"]), GameState.STAGE_KNOWN, "Research complete.")
			EventBus.research_done.emit(str(q["id"]))
		"upgrade":
			GameState.flags.erase("upgrading_%s_%s" % [faction, str(q["id"])])
			GameState.world.apply_upgrade(faction, str(q["id"]))

func spawn_point() -> Vector3:
	var dir: Vector3 = rally - position
	dir.y = 0
	if dir.length() < 0.5:
		dir = zone.gate_dir
	dir = dir.normalized()
	var p: Vector3 = position + dir * (radius + 1.5)
	return zone.nearest_free_pos(p)

# ------------------------------------------------------------------ turret

func _tick_turret(dt: float) -> void:
	cd_timer -= dt
	_acq_t -= dt
	var rng: float = float(atk["range"])
	if target != null and (not is_instance_valid(target) or not target.alive or target.zone != zone or target.edge_dist(position) > rng + radius):
		target = null
	if target == null and _acq_t <= 0.0:
		_acq_t = 0.35
		var best: Entity = null
		var bd: float = 1e9
		for e: Entity in zone.enemies_near(position, rng + radius, faction, true):
			if not e.attackable or not Entity.can_hurt(atk["mods"], e):
				continue
			var d: float = e.edge_dist(position) + (10.0 if e.is_building else 0.0)
			if d < bd:
				bd = d
				best = e
		target = best
	if target != null and cd_timer <= 0.0:
		cd_timer = float(atk["cooldown"])
		var amount: float = Entity.damage_against(float(atk["damage"]), atk["mods"], target)
		var from: Vector3 = position + Vector3(0, height * 0.8, 0)
		var to: Vector3 = target.center()
		var delay: float = from.distance_to(to) / 48.0 if str(atk["projectile"]) == "bolt" else 0.0
		zone.schedule_hit(delay, self, target, amount, float(atk.get("splash", 0)), atk["mods"], float(atk["damage"]))
		if vis != null and zone.active:
			FX.shot(zone, str(atk["weapon"]), from, to, delay)
			BuildingVisuals.aim(vis, to - position)
		Audio.play("mg" if str(atk["weapon"]) == "mg" else "staff", zone.id, position, 0.45)

# ------------------------------------------------------------------ damage / death

func _on_damaged(_attacker: Entity) -> void:
	pass

func die(attacker: Entity) -> void:
	if not alive:
		return
	alive = false
	for q: Dictionary in queue:
		_clear_flag(q)
	queue.clear()
	zone.set_occ(cells, false)
	zone.buildings.erase(self)
	set_selected(false)
	GameState.stat_add(faction, "buildings_lost")
	GameState.world.on_building_changed(self, false)
	if vis != null and zone.active:
		FX.explosion(zone, position + Vector3(0, height * 0.4, 0), radius * 0.9)
		FX.rubble(zone, position, radius)
		Audio.play("collapse", zone.id, position, 1.0)
	queue_free()
