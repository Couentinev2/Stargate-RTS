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
const Scars := preload("res://scripts/buildings/battle_scars.gd")
var scars: Scars

# Earth production (Phase 2)
const STAFF_BONUS: float = 0.15
var level: int = 1
var staff: Array = []          # Engineers assigned (walking there or working)
var produced: float = 0.0
var exhausted: bool = false     # a mine whose deposit ran dry
var _heal_t: float = 0.0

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
	if GameState.world != null:
		GameState.world.debris.clear_site(self)
	z.set_occ(cells, true)
	z.buildings.append(self)
	rally = position + z.gate_dir * (radius + 3.0)
	if not GameState.headless:
		vis = BuildingVisuals.build(type, fac, base_size)
		vis_size = base_size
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
		if vis and zone.active:
			_maintain_scars(0.,true)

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
		refresh_age_look()
	if scaffold != null:
		scaffold.queue_free()
		scaffold = null
	_update_bar()
	if GameState.world != null:
		GameState.world.on_building_changed(self, initial)
	if not initial and faction == "tauri":
		EventBus.alert.emit("%s complete" % str(def["name"]), "info", zone.id, position)
		Audio.play_ui("complete", 0.6)

# ------------------------------------------------------------------ ages

var vis_size: Vector2i = Vector2i.ONE
var age_look: int = 1

## Swap the building's per-age dressing to its faction's current age.
func refresh_age_look() -> void:
	if not built:
		return
	var a: int = GameState.age(faction)
	if a == age_look and (vis == null or a == 1 or vis.get_node_or_null("AgeDress") != null):
		return
	age_look = a
	if vis != null:
		BuildingVisuals.set_age(vis, type_id, faction, vis_size, height, a)

func is_age_building() -> bool:
	return type_id == "sgc_command" or type_id == "palace"

## Start advancing to the next age here. Returns "" or the reason it failed.
func queue_age() -> String:
	if not built:
		return "Still under construction"
	if not is_age_building():
		return "Advance ages at %s" % ("SGC Command" if faction == "tauri" else "the Palace")
	var why: String = GameState.age_locked(faction, false)
	if why != "":
		return why
	if queue.size() >= QUEUE_MAX:
		return "Queue is full"
	var nxt: int = GameState.age(faction) + 1
	var d: Dictionary = GameState.age_def(faction, nxt)
	var cost: Dictionary = GameState.research_cost(faction, d.get("cost", {}))
	if not GameState.spend(faction, cost):
		return "Not enough resources"
	GameState.flags["aging_" + faction] = true
	queue.append({"kind": "age", "id": str(nxt), "time": float(d.get("time", 60)), "t": 0.0, "cost": cost})
	return ""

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
	if GameState.age(faction) < GameState.unit_age(id):
		return "Requires Age %s" % GameState.AGE_ROMAN[GameState.unit_age(id)]
	if ud.get("capital", false):
		var have: int = GameState.world.orbital.count_type(faction, id)
		for b: Building in zone.buildings:
			for q: Dictionary in b.queue:
				if str(q["kind"]) == "unit" and str(q["id"]) == id:
					have += 1
		if have >= GameState.world.orbital.ship_limit(id):
			return "Limit reached (%d)" % GameState.world.orbital.ship_limit(id)
	if not GameState.spend(faction, ud["cost"]):
		return "Not enough resources"
	queue.append({"kind": "unit", "id": id, "time": float(ud["train_time"]) * GameState.train_mult(faction, id), "t": 0.0, "cost": ud["cost"]})
	if queue.size() == 1:
		blocked_pop = population_shortfall() > 0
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
			return str(d.get("requires_text", "Requirement not met"))
		if GameState.age(faction) < int(d.get("age", 1)):
			return "Requires Age %s" % GameState.AGE_ROMAN[int(d.get("age", 1))]
		if d.has("reveals") and GameState.stage(str(d["reveals"])) >= GameState.STAGE_KNOWN:
			return "Address already known"
		for q: Dictionary in queue:
			if str(q["kind"]) == "research":
				return "One project at a time"
	else:
		var ul: String = GameState.upgrade_locked(faction, id)
		if ul != "":
			return ul
	var cost: Dictionary = GameState.research_cost(faction, d["cost"]) if kind == "research" else d["cost"]
	if not GameState.spend(faction, cost):
		return "Not enough resources"
	if kind == "research":
		GameState.flags["researching_" + id] = true
	else:
		GameState.flags["upgrading_%s_%s" % [faction, id]] = true
	queue.append({"kind": kind, "id": id, "time": float(d["time"]), "t": 0.0, "cost": cost})
	return ""

## Queue the next production level. Returns "" or the reason it failed.
func queue_level() -> String:
	if not built:
		return "Still under construction"
	var lv: Array = def.get("levels", [])
	if level >= lv.size():
		return "Already at the highest level"
	for q: Dictionary in queue:
		if str(q["kind"]) == "level":
			return "Already upgrading"
	var nxt: Dictionary = lv[level]
	if GameState.age(faction) < int(nxt.get("age", 1)):
		return "Requires Age %s" % GameState.AGE_ROMAN[int(nxt.get("age", 1))]
	if queue.size() >= QUEUE_MAX:
		return "Queue is full"
	if not GameState.spend(faction, nxt["cost"]):
		return "Not enough resources"
	queue.append({"kind": "level", "id": str(level + 1), "time": float(nxt.get("time", 40)), "t": 0.0, "cost": nxt["cost"]})
	return ""

func level_name(lv: int = -1) -> String:
	return "Level %d" % (level if lv < 0 else lv)

# ------------------------------------------------------------------ staffing / output

func staff_slots() -> int:
	return int(def.get("staff", 0))

func _prune_staff() -> void:
	for i: int in range(staff.size() - 1, -1, -1):
		var u: Node3D = staff[i]
		if not is_instance_valid(u) or not u.alive or u.staff_at != self:
			staff.remove_at(i)

## Reserve a staff slot for a unit. Returns false when every slot is taken.
func add_staff(u: Node3D) -> bool:
	_prune_staff()
	if staff.has(u):
		return true
	if staff.size() >= staff_slots() or not built:
		return false
	staff.append(u)
	return true

func remove_staff(u: Node3D) -> void:
	staff.erase(u)

func staff_pos(u: Node3D) -> Vector3:
	var i: int = maxi(0, staff.find(u))
	var front: Vector3 = Vector3(0, 0, 1).rotated(Vector3.UP, float(rot) * PI * 0.5)
	var right: Vector3 = Vector3(front.z, 0, -front.x)
	return position + front * (radius + 0.9) + right * (float(i) - 1.0) * 1.7

## Engineers actually at their station.
func staff_working() -> int:
	_prune_staff()
	var n: int = 0
	for u: Node3D in staff:
		if u.state == Unit.S.STAFF and u.flat_dist(staff_pos(u)) < 1.8:
			n += 1
	return n

## A mine takes what it produces out of the nearby deposit; it stops when the crystals run dry.
func _drain(want: float) -> float:
	var r: float = float(def["production"]["drain"])
	var kind: String = str(def["production"]["res"])
	var got: float = 0.0
	for rn: ResourceNode in zone.resources.duplicate():
		if got >= want:
			break
		if rn.alive and rn.kind == kind and rn.amount > 0.0 and flat_dist(rn.position) <= r + radius:
			got += rn.take(want - got)
	if got <= 0.0 and not exhausted:
		exhausted = true
		if faction == "tauri":
			EventBus.alert.emit("The %s on %s has run dry. Build a new one by another deposit." % [str(def["name"]), str(zone.def["name"])], "info", zone.id, position)
	return got

func production_rate() -> float:
	if not built or not def.has("production"):
		return 0.0
	var rates: Array = def["production"]["rates"]
	var base: float = float(rates[clampi(level - 1, 0, rates.size() - 1)])
	var mult: float = 1.0 + STAFF_BONUS * float(staff_working())
	if zone.id == "earth" and GameState.world != null:
		mult += GameState.world.earth_boost(faction)
	return base * mult

func _tick_economy(dt: float) -> void:
	if def.has("production"):
		var amt: float = production_rate() / 60.0 * dt
		if def["production"].has("drain"):
			amt = _drain(amt)
		if amt > 0.0:
			produced += amt
			GameState.add_res(faction, str(def["production"]["res"]), amt, false, ("Mine on " + str(zone.def["name"])) if def["production"].has("drain") else ("Production: " + str(def["name"])))
	if def.has("heal"):
		_heal_t -= dt
		if _heal_t <= 0.0:
			_heal_t = 0.5
			var hd: Dictionary = def["heal"]
			var r: float = float(hd["radius"])
			for u: Unit in zone.units:
				if u.faction != faction or not u.alive or u.hp >= u.max_hp or u.flying:
					continue
				var rate: float = float(hd["earth_rate"])
				if u.flat_dist(position) <= r + radius:
					rate += float(hd["rate"])
					if vis != null and zone.active and randf() < 0.15:
						FX.spark(zone, u.center(), Color(0.4, 1.0, 0.55), 0.35)
				u.heal(rate * 0.5)

func cancel_last() -> void:
	cancel_at(queue.size() - 1)

func cancel_at(index: int) -> bool:
	if not alive or index < 0 or index >= queue.size():
		return false
	var q: Dictionary = queue.pop_at(index)
	_clear_flag(q)
	blocked_pop = population_shortfall() > 0
	GameState.refund(faction, q["cost"])
	return true

## A paused job keeps its progress, cost and project reservation in the saved queue.
func prioritize_at(index: int) -> bool:
	if not alive or index <= 0 or index >= queue.size():
		return false
	queue.push_front(queue.pop_at(index))
	blocked_pop = population_shortfall() > 0
	return true

func population_shortfall() -> int:
	if queue.is_empty() or queue[0].kind != "unit":
		return 0
	var ud: Dictionary = DataDB.units[queue[0].id]
	# Capital ships count towards population but never block at the cap.
	if ud.get("capital", false):
		return 0
	var f: Dictionary = GameState.factions[faction]
	return maxi(0, int(f.pop) + int(ud.pop) - int(f.pop_cap))

func _queue_speed(q: Dictionary) -> float:
	if q.kind == "unit" and faction == "tauri" and GameState.flags.get("orion_order", "") == "train" \
			and GameState.time < float(GameState.flags.get("orion_until", 0.0)) and zone.id == GameState.flags.get("orion_zone", ""):
		return 1.5
	return GameState.research_speed(faction) if q.kind in ["research", "age"] else 1.0

func work_seconds_left(q: Dictionary) -> int:
	var left := maxf(0.0, float(q.time) - float(q.t))
	var speed := _queue_speed(q)
	if q.kind == "unit" and speed > 1.0:
		var bonus_time := float(GameState.flags.orion_until) - GameState.time
		if left > speed * bonus_time:
			return ceili(left - (speed - 1.0) * bonus_time)
	return ceili(left / speed)

func _clear_flag(q: Dictionary) -> void:
	if str(q["kind"]) == "research":
		GameState.flags.erase("researching_" + str(q["id"]))
	elif str(q["kind"]) == "upgrade":
		GameState.flags.erase("upgrading_%s_%s" % [faction, str(q["id"])])
	elif str(q["kind"]) == "age":
		GameState.flags.erase("aging_" + faction)

func tick(dt: float) -> void:
	if not built:
		return
	if not queue.is_empty():
		var q: Dictionary = queue[0]
		blocked_pop = population_shortfall() > 0
		if not blocked_pop:
			q["t"] = float(q["t"]) + dt * _queue_speed(q)
			if float(q["t"]) >= float(q["time"]):
				queue.pop_front()
				_complete(q)
				blocked_pop = population_shortfall() > 0
	_tick_economy(dt)
	if not atk.is_empty():
		_tick_turret(dt)
	if vis and zone.active and (scars or hp<max_hp):
		_maintain_scars(dt)

func _maintain_scars(dt: float, repairing := false) -> void:
	var sight := zone.is_visible_at(position)
	if not scars:
		if not sight or (not repairing and Scars.grade(hp/max_hp)==0):
			return
		scars = Scars.new()
		add_child(scars)
	scars.update(self,dt,sight)
	if repairing:
		scars.weld(self)
	elif scars.welding<=0. and scars.stage==0:
		scars.queue_free()
		scars = null

func _complete(q: Dictionary) -> void:
	match str(q["kind"]):
		"unit":
			if DataDB.units[str(q["id"])].get("capital", false):
				GameState.world.orbital.spawn_ship(str(q["id"]), faction, Orbital.orbit_of(zone.id))
				GameState.stat_add(faction, "trained")
				return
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
			if rd.has("reveals"):
				GameState.discover(str(rd["reveals"]), GameState.STAGE_KNOWN, "Research complete.")
				if rd.has("reveals_also"):
					GameState.discover(str(rd["reveals_also"]), GameState.STAGE_KNOWN, "The logs mention another world.")
			else:
				GameState.world.apply_research(str(q["id"]))
			EventBus.research_done.emit(str(q["id"]))
		"upgrade":
			GameState.flags.erase("upgrading_%s_%s" % [faction, str(q["id"])])
			GameState.world.apply_upgrade(faction, str(q["id"]))
		"age":
			GameState.set_age(faction, int(q["id"]))
		"level":
			level = int(q["id"])
			if vis != null:
				BuildingVisuals.set_level(vis, type_id, level)
			if faction == "tauri":
				EventBus.alert.emit("%s upgraded to level %d" % [str(def["name"]), level], "info", zone.id, position)
				Audio.play_ui("complete", 0.6)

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
	if vis and built and zone.active:
		_maintain_scars(0.)

func die(attacker: Entity) -> void:
	if not alive:
		return
	if faction=="goauld" and type_id=="goauld_mine" and GameState.world.living():
		GameState.world.operations.destroyed(self,attacker)
	alive = false
	for q: Dictionary in queue:
		_clear_flag(q)
	queue.clear()
	zone.set_occ(cells, false)
	zone.buildings.erase(self)
	set_selected(false)
	GameState.stat_add(faction, "buildings_lost")
	GameState.world.on_building_changed(self, false)
	GameState.world.debris.destroy(self)
	if vis != null and zone.active and zone.is_visible_at(position):
		Scars.collapse(self)
		Audio.play("collapse", zone.id, position, 1.0)
		# the structure buckles and sinks into its rubble instead of vanishing
		var v: Node3D = vis
		remove_child(v)
		zone.fx_root.add_child(v)
		v.position = position
		var tilt := Vector3(sin(position.x)*8., 0, cos(position.z)*9.)
		var tw: Tween = v.create_tween()
		tw.set_parallel(true)
		tw.tween_property(v, "position:y", position.y - height * 1.05, 1.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(v, "rotation_degrees", v.rotation_degrees + tilt, 1.8)
		tw.chain().tween_callback(v.queue_free)
	queue_free()
