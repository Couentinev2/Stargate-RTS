class_name Unit
extends Entity
## A mobile unit: lightweight state machine driven by PlanetZone.tick().

enum S { IDLE, MOVE, ATTACK, GATHER, RETURN, BUILD, GATE, DEAD, STAFF, PICKUP, DELIVER, SALVAGE }
const STANCE_AGGRESSIVE: int = 0
const STANCE_DEFENSIVE: int = 1
const STANCE_HOLD_FIRE: int = 2

var state: int = S.IDLE
var orders: Array = []
var cur: Dictionary = {}
var path: PackedVector3Array = PackedVector3Array()
var path_i: int = 0
var speed: float = 4.0
var dmg: float = 0.0
var atk_range: float = 0.0
var cooldown: float = 1.0
var cd_timer: float = 0.0
var splash: float = 0.0
var mods: Dictionary = {}
var weapon: String = "none"
var projectile: String = "none"
var flying: bool = false
var worker: bool = false
var probe: bool = false
var regen: float = 0.0
var pop: int = 1

var target: Entity = null
var forced_target: bool = false
var stance: int = STANCE_AGGRESSIVE
var hold: bool = false
var attack_moving: bool = false
var anchor: Vector3 = Vector3.ZERO
var heading: float = 0.0

var carry_kind: String = ""
var carry_amt: float = 0.0
var gather_node: Node3D = null
var gather_kind: String = ""
var gather_pos: Vector3 = Vector3.ZERO
var gather_t: float = 0.0
var build_target: Node3D = null
var staff_at: Node3D = null    # production building this Engineer works in
var carrying: Node3D = null    # Artifact being carried
var art_target: Node3D = null  # Artifact to pick up or wreck to salvage
var deliver_to: Vector3 = Vector3.ZERO
var stun_t: float = 0.0
var is_guard: bool = false     # Goa'uld artifact-site guard (kept out of AI squads)
var guard_pos: Vector3 = Vector3.ZERO
var resume_order: Dictionary = {}
var flee_t: float = 0.0

var gate_dest: String = ""
var gate_phase: int = 0
var gate_wait_t: float = 0.0
var in_transit: bool = false
var phase_until := 0.0
var phase_zone := ""
var phase_arrival := false

var squad: RefCounted = null
var vis: UnitVisual = null
var moving: bool = false
var idle_time: float = 0.0
var _acq_t: float = 0.0
var _repath_t: float = 0.0
var _sep: Vector3 = Vector3.ZERO
var _sep_t: float = 0.0
var _strafe_t: float = 0.0
var _stuck_t: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var alt: float = 0.0
## steering state
const ACCEL: float = 14.0
const DECEL: float = 10.0
const TURN_RATE: float = 9.0
var _spd: float = 0.0
var face_heading: float = NAN
var _gspd: float = 0.0
var _gpos: Vector3 = Vector3.ZERO
var speed_mult: float = 1.0
static var stuck_events: int = 0
static var prof_anim_us: int = 0

func setup(z: PlanetZone, type: String, fac: String, p: Vector3) -> void:
	zone = z
	type_id = type
	faction = fac
	def = DataDB.units[type]
	armor = str(def["armor"])
	speed = float(def["speed"])
	sight = float(def["sight"])
	weapon = str(def.get("weapon", "none"))
	projectile = str(def.get("projectile", "none"))
	flying = bool(def.get("flying", false))
	worker = bool(def.get("worker", false))
	probe = bool(def.get("probe", false))
	pop = int(def["pop"])
	max_hp = float(def["hp"])
	hp = max_hp
	recompute_stats()
	radius = 1.6 if flying else 0.55
	height = 2.4
	alt = 9.0 if flying else 0.0
	stance = STANCE_DEFENSIVE if worker or type=="archaeologist" else STANCE_AGGRESSIVE
	position = z.snap(p) + Vector3(0, alt, 0)
	anchor = position
	_acq_t = randf() * 0.3
	_sep_t = randf() * 0.15
	heading = randf() * TAU
	z.units.append(self)
	if not GameState.headless:
		vis = UnitVisual.new()
		add_child(vis)
		vis.build(type, fac)
		vis.set_tier(tier)
		vis.rotation.y = heading
		visible = fac == "tauri" or z.is_visible_at(position)

# ------------------------------------------------------------------ lines, techs, veterancy

const XP_RANKS: Array = [200.0, 600.0, 1400.0]   # per pop point
var tier: int = 1
var tier_name: String = ""
var gather_mult: float = 1.0
var march_until := 0.
var build_mult: float = 1.0
var repair_mult: float = 1.0
var xp: float = 0.0
var rank: int = 0
var team: int = 0                 # Tau'ri field team number (0 = none); teams hold up to four soldiers
var _team_tag: Label3D

## Rebuild combat stats from the unit's data, its faction's upgrades and its veterancy. Keeps the HP ratio.
func recompute_stats() -> void:
	var ratio: float = hp / max_hp if max_hp > 0.0 else 1.0
	max_hp = float(def["hp"])
	dmg = float(def["damage"])
	atk_range = float(def["range"])
	cooldown = float(def["cooldown"])
	splash = float(def.get("splash", 0))
	mods = (def.get("mods", {}) as Dictionary).duplicate()
	regen = float(def.get("regen", 0.0))
	gather_mult = 1.0
	build_mult = 1.0
	repair_mult = 1.0
	var old_tier: int = tier
	tier = 1
	tier_name = ""
	if faction == "tauri" and GameState.flags.has("research_field_medicine") and not flying and not probe:
		regen = maxf(regen, 1.5)
	var ups: Dictionary = GameState.factions[faction]["upgrades"] if GameState.factions.has(faction) else {}
	for id: String in ups:
		var d: Dictionary = DataDB.upgrades[id]
		if not GameState.upgrade_applies(d, type_id):
			continue
		if str(d.get("kind", "")) == "line" and int(d["tier"]) > tier:
			tier = int(d["tier"])
			tier_name = str(d["name"])
		for e: Dictionary in d["effects"]:
			var m: float = float(e.get("mult", 1.0))
			var a: float = float(e.get("add", 0.0))
			match str(e["stat"]):
				"hp": max_hp = max_hp * m + a
				"damage": dmg = dmg * m + a
				"range": atk_range = atk_range * m + a
				"splash": splash = splash * m + a
				"cooldown": cooldown = cooldown * m
				"regen": regen = regen * m + a
				"gather": gather_mult *= m
				"build": build_mult *= m
				"repair": repair_mult *= m
				"vs_building": mods["building"] = float(mods.get("building", 1.0)) * m
				"vs_heavy": mods["heavy"] = float(mods.get("heavy", 1.0)) * m
				"vs_air": mods["air"] = float(mods.get("air", 1.0)) * m
	if rank > 0:
		max_hp *= 1.0 + 0.1 * float(rank)
		dmg *= 1.0 + 0.1 * float(rank)
		if rank >= 3:
			cooldown /= 1.1
	hp = clampf(max_hp * ratio, 1.0 if alive else 0.0, max_hp)
	if vis != null and tier != old_tier:
		vis.set_tier(tier)
	if vis != null:
		vis.set_rank(rank)

func display_name() -> String:
	return tier_name if tier_name != "" else str(def["name"])

func team_name() -> String:
	return "SG-%d" % team if team > 0 else ""

## The team leader carries the team's tag above the head.
func show_team_tag(on: bool) -> void:
	if not on or team <= 0:
		if _team_tag != null:
			_team_tag.visible = false
		return
	if _team_tag == null:
		_team_tag = Label3D.new()
		_team_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_team_tag.no_depth_test = true
		_team_tag.fixed_size = true
		_team_tag.pixel_size = 0.0011
		_team_tag.font = UiTheme.font_stencil()
		_team_tag.font_size = 18
		_team_tag.outline_size = 6
		_team_tag.modulate = Color(0.75, 0.88, 1.0)
		_team_tag.outline_modulate = Color(0.02, 0.05, 0.1, 0.9)
		_team_tag.position = Vector3(0, 2.95, 0)
		_team_tag.render_priority = 6
		add_child(_team_tag)
	_team_tag.text = "SG-1" if def.get("hero",false) else team_name()
	_team_tag.modulate=UiTheme.YELLOW if def.get("hero",false) else Color(0.75, 0.88, 1.0)
	_team_tag.visible = true

func gain_xp(amount: float) -> void:
	if not alive or rank >= XP_RANKS.size() or worker and dmg <= 0.0:
		return
	xp += amount
	var need: float = float(XP_RANKS[rank]) * float(maxi(pop, 1))
	if xp >= need:
		rank += 1
		recompute_stats()
		hp = minf(max_hp, hp + max_hp * 0.25)
		if zone.active and vis != null:
			FX.spark(zone, position + Vector3(0, 2.2, 0), Color(1.0, 0.85, 0.3))
			Audio.play("promote", zone.id, position, 0.6)
		EventBus.unit_promoted.emit(self, rank)

func is_military() -> bool:
	return dmg > 0.0 and not worker

func is_idle() -> bool:
	return state == S.IDLE

func in_phase() -> bool:
	return phase_until > GameState.time and alive and not in_transit and zone != null and zone.id == phase_zone

# ------------------------------------------------------------------ orders

func _clear_orders() -> void:
	orders.clear()
	cur = {}
	target = null
	forced_target = false
	attack_moving = false
	hold = false
	_release_node()
	_leave_staff()
	build_target = null
	path = PackedVector3Array()
	path_i = 0

func _leave_staff() -> void:
	if staff_at != null and is_instance_valid(staff_at):
		staff_at.remove_staff(self)
	staff_at = null

func give(o: Dictionary, queue: bool = false) -> void:
	if not alive or in_transit:
		return
	if queue and (state != S.IDLE or not orders.is_empty()):
		orders.append(o)
		return
	_clear_orders()
	_start(o)

func order_move(p: Vector3, queue: bool = false, amove: bool = false) -> void:
	give({"type": "move", "pos": p, "amove": amove}, queue)

func order_patrol(p: Vector3, queue := false) -> void:
	if not World.can_team(self) or worker or carrying!=null: return
	var dest:=zone.nearest_free_pos(zone.clamp_pos(p,3.))
	give({"type":"move","pos":dest,"amove":true,"patrol":true},queue)

func order_attack(t: Entity, queue: bool = false) -> void:
	give({"type": "attack", "target": t}, queue)

## Supplies and Materials are unlimited, so only naquadah is gathered. On Earth, Engineers still dig out
## rock walls and clear caches: that excavates room to expand the base, with no income.
static func can_gather(node: Node3D, z: PlanetZone) -> bool:
	if node is ResourceNode:
		var kind: String = (node as ResourceNode).kind
		return not GameState.is_infinite(kind) or (z != null and z.id == "earth")
	return false

func order_gather(node: Node3D, queue: bool = false) -> void:
	if worker and can_gather(node, zone):
		give({"type": "gather", "node": node}, queue)

func order_build(b: Node3D, queue: bool = false) -> void:
	if worker:
		give({"type": "build", "b": b}, queue)

## Work inside a production building (+15% output each, up to its staff limit).
func order_staff(b: Node3D, queue: bool = false) -> void:
	if worker:
		give({"type": "staff", "b": b}, queue)

func can_carry() -> bool:
	return alive and not flying and not probe and (faction == "tauri" or (faction == "goauld" and not worker))

func order_pickup(a: Node3D, queue: bool = false) -> void:
	give({"type": "pickup", "a": a}, queue)

func order_deliver(queue: bool = false) -> void:
	give({"type": "deliver"}, queue)

## Any foot soldier can cut a wreck free and carry it home; only engineers build.
func order_salvage(a: Node3D, queue: bool = false) -> void:
	if can_carry():
		give({"type": "salvage", "a": a}, queue)

func stun(t: float) -> void:
	if alive and not flying and not is_building:
		stun_t = maxf(stun_t, t)

func order_gate(dest: String, queue: bool = false) -> void:
	if def.get("no_gate", false):
		if faction == "tauri":
			EventBus.alert.emit("%s cannot fit through the Stargate. It travels aboard the Prometheus." % str(def["name"]), "error", zone.id, position)
		return
	give({"type": "gate", "dest": dest}, queue)

func order_stop() -> void:
	_clear_orders()
	state = S.IDLE
	anchor = position

func order_hold() -> void:
	_clear_orders()
	state = S.IDLE
	hold = true
	anchor = position

func _start(o: Dictionary) -> void:
	# Queued work or combat breaks phase when it starts, not while walking to it.
	if phase_until > 0.0 and (o["type"] != "move" or o.get("amove", false)):
		GameState.world.phase.break_phase(self)
	cur = o
	resume_order = {}
	_gspd = 0.0
	if str(o["type"]) != "move":
		face_heading = NAN
	match str(o["type"]):
		"move":
			if o.has("patrol") and not o.has("origin"):
				o.origin=position
			attack_moving = bool(o.get("amove", false))
			target = null
			state = S.MOVE
			anchor = o["pos"]
			_gspd = float(o.get("gspd", 0.0))
			_gpos = o.get("gpos", o["pos"])
			face_heading = float(o.get("face", NAN))
			_set_path(o["pos"])
		"attack":
			var t: Entity = o["target"]
			if t == null or not is_instance_valid(t) or not t.alive or (t is Unit and t.in_phase()) or dmg <= 0.0 or not Entity.can_hurt(mods, t) or carrying != null:
				_next()
				return
			target = t
			forced_target = true
			state = S.ATTACK
			_repath_t = 0.0
		"gather":
			var nd: Node3D = o["node"]
			if nd == null or not is_instance_valid(nd) or not nd.alive:
				_next()
				return
			_release_node()
			gather_node = nd
			if nd.is_resource:
				gather_kind = nd.kind
			else:
				gather_kind = str(nd.def["node"]["type"])
			gather_pos = nd.position
			if carry_amt > 0.0 and carry_kind != gather_kind:
				carry_amt = 0.0
			carry_kind = gather_kind
			state = S.GATHER
			gather_t = 0.0
			_set_path(_approach_point(nd))
		"build":
			var b: Node3D = o["b"]
			if b == null or not is_instance_valid(b) or not b.alive:
				_next()
				return
			build_target = b
			state = S.BUILD
			_set_path(_approach_point(b))
		"pickup":
			var pa: Node3D = o["a"]
			if pa == null or not is_instance_valid(pa) or not pa.can_pick(self):
				_next()
				return
			art_target = pa
			state = S.PICKUP
			_set_path(pa.position)
		"salvage":
			var wa: Node3D = o["a"]
			if wa == null or not is_instance_valid(wa) or not wa.alive:
				_next()
				return
			art_target = wa
			state = S.SALVAGE
			_set_path(_approach_point(wa))
		"deliver":
			if carrying == null or not is_instance_valid(carrying):
				_next()
				return
			if faction != "tauri":
				deliver_to = carrying.home_pos if carrying.home_zone == zone.id else position
				state = S.DELIVER
				_set_path(deliver_to)
			elif zone.id == "area51" and GameState.world.find_delivery_building(position, "area51") == null:
				orders.push_front({"type": "deliver"})
				GameState.world.transport([self], "earth")
			elif zone.id != "earth" and zone.id != "area51":
				orders.push_front({"type": "deliver"})
				_start({"type": "gate", "dest": "earth"})
			else:
				var lab: Node3D = GameState.world.find_delivery_building(position, zone.id)
				if lab == null:
					EventBus.alert.emit("No Research Lab on Earth to take the %s. Build one." % carrying.display_name(), "error", zone.id, position)
					_next()
					return
				build_target = lab
				state = S.DELIVER
				_set_path(_approach_point(lab))
		"staff":
			var sb: Node3D = o["b"]
			if sb == null or not is_instance_valid(sb) or not sb.alive or not sb.add_staff(self):
				if faction == "tauri" and sb != null and is_instance_valid(sb) and sb.alive:
					EventBus.alert.emit("%s is fully staffed" % str(sb.def["name"]), "error", zone.id, sb.position)
				_next()
				return
			staff_at = sb
			state = S.STAFF
			_set_path(sb.staff_pos(self))
		"gate":
			gate_dest = str(o["dest"])
			gate_phase = 0
			gate_wait_t = 0.0
			state = S.GATE
			_set_path(zone.gate.staging_point(self))

func _next() -> void:
	target = null
	forced_target = false
	attack_moving = false
	build_target = null
	path = PackedVector3Array()
	path_i = 0
	if orders.is_empty():
		cur = {}
		state = S.IDLE
		anchor = position
		idle_time = 0.0
	else:
		var o: Dictionary = orders.pop_front()
		_start(o)

func _approach_point(e: Node3D) -> Vector3:
	var dir: Vector3 = position - e.position
	# The level 28 control room's side walls sit outside the HQ's dropoff
	# and repair range. Use the clear lanes in front of and behind it.
	if e is Building and e.type_id == "sgc_command" and GameState.flags.has(World.BasePlan.FLAG):
		return e.position + Vector3(clampf(dir.x, -2., 2.), 0., -7. if dir.z <= 0. else 7.)
	dir.y = 0
	if dir.length() < 0.1:
		dir = Vector3(1, 0, 0)
	dir = dir.normalized()
	var r: float = float(e.radius) + 1.2
	return e.position + dir * r

func _release_node() -> void:
	if gather_node != null and is_instance_valid(gather_node) and not gather_node.is_resource:
		if gather_node.node_worker == self:
			gather_node.node_worker = null
	gather_node = null

# ------------------------------------------------------------------ movement

func _set_path(to: Vector3) -> void:
	if flying:
		path = PackedVector3Array([to])
	else:
		path = zone.find_path(position, to)
	path_i = 0
	_stuck_t = 0.0

## Advance along the path with acceleration, braking on arrival and a turn rate. Returns true when the end
## is reached (or there is no path).
func _follow(dt: float) -> bool:
	if path_i >= path.size():
		moving = false
		_spd = 0.0
		return true
	var wp: Vector3 = path[path_i]
	var dx: float = wp.x - position.x
	var dz: float = wp.z - position.z
	var d: float = sqrt(dx * dx + dz * dz)
	var last: bool = path_i == path.size() - 1
	var reach: float = 0.3 if last else maxf(0.6, _spd * dt * 2.0)
	if d <= reach:
		path_i += 1
		if path_i >= path.size():
			if last and d < 0.6:
				position.x = wp.x
				position.z = wp.z
			moving = false
			_spd = 0.0
			return true
		return false
	var want: float = atan2(dx, dz)
	var top: float = speed * speed_mult
	# a group keeps the pace of its slowest member until it is close to the destination
	if _gspd > 0.0 and state == S.MOVE and flat_dist(_gpos) > 12.0:
		top = minf(top, _gspd)
	if march_until>GameState.time:
		top*=1.35
	if flying:
		heading = rotate_toward(heading, want, 2.4 * dt)
		_spd = move_toward(_spd, top, ACCEL * dt)
		position.x += sin(heading) * _spd * dt
		position.z += cos(heading) * _spd * dt
		moving = true
		return false
	var diff: float = absf(angle_difference(heading, want))
	var target_spd: float = top
	if last:
		target_spd = minf(target_spd, sqrt(2.0 * DECEL * d) + 0.4)
	if diff > 1.6:
		target_spd *= 0.1      # mostly turn in place
	elif diff > 0.7:
		target_spd *= 0.55
	heading = rotate_toward(heading, want, TURN_RATE * dt)
	_spd = move_toward(_spd, target_spd, (ACCEL if target_spd > _spd else DECEL * 1.6) * dt)
	var step: float = minf(_spd * dt, d)
	# move along the facing, but never into a blocked cell (fall back to the straight line to the waypoint)
	var nx: float = position.x + sin(heading) * step
	var nz: float = position.z + cos(heading) * step
	if zone.pos_blocked(Vector3(nx, 0, nz)):
		nx = position.x + dx / d * step
		nz = position.z + dz / d * step
	position.x = nx
	position.z = nz
	moving = true
	return false

func _separate(dt: float) -> void:
	_sep_t -= dt
	if _sep_t <= 0.0:
		_sep_t = 0.12
		_sep = Vector3.ZERO
		var my_r: float = radius + 0.15
		for o: Node3D in zone.units_near(position, my_r + 1.8):
			if o == self or o.flying != flying:
				continue
			var dx: float = position.x - o.position.x
			var dz: float = position.z - o.position.z
			var d: float = sqrt(dx * dx + dz * dz)
			var min_d: float = my_r + o.radius + 0.15
			if d < min_d:
				if d < 0.01:
					var a: float = float(uid % 16) * 0.39
					dx = cos(a); dz = sin(a); d = 1.0
				var push: float = (min_d - d) / min_d
				# idle units yield to moving ones more
				if not moving and o.moving:
					push *= 1.6
				_sep += Vector3(dx / d, 0, dz / d) * push
	if _sep != Vector3.ZERO:
		var np: Vector3 = position + _sep * dt * 3.2
		if flying or not zone.pos_blocked(np):
			position.x = np.x
			position.z = np.z

# ------------------------------------------------------------------ tick

func tick(dt: float) -> void:
	if in_transit:
		return
	cd_timer -= dt
	if stun_t > 0.0:
		stun_t -= dt
		_spd = 0.0
		moving = false
		_separate(dt)
		position.y = zone.height_at(position.x, position.z) + alt
		if vis != null and zone.active:
			vis.animate(dt, false, false)
		return
	if regen > 0.0 and hp < max_hp and GameState.time - last_hit_time > 6.0:
		hp = minf(max_hp, hp + regen * dt)
		if _bar != null and _bar.visible:
			_update_bar()
	moving = false
	match state:
		S.IDLE: _tick_idle(dt)
		S.MOVE: _tick_move(dt)
		S.ATTACK: _tick_attack(dt)
		S.GATHER: _tick_gather(dt)
		S.RETURN: _tick_return(dt)
		S.BUILD: _tick_build(dt)
		S.GATE: _tick_gate(dt)
		S.STAFF: _tick_staff(dt)
		S.PICKUP: _tick_pickup(dt)
		S.DELIVER: _tick_deliver(dt)
		S.SALVAGE: _tick_salvage(dt)
	if not alive or in_transit:
		return
	_separate(dt)
	position.y = zone.height_at(position.x, position.z) + alt
	if vis != null and zone.active:
		var t0: int = Time.get_ticks_usec()
		vis.rotation.y = lerp_angle(vis.rotation.y, heading, minf(1.0, dt * 12.0))
		vis.animate(dt, moving, carry_amt > 0.0)
		prof_anim_us += Time.get_ticks_usec() - t0

func _tick_idle(dt: float) -> void:
	idle_time += dt
	_spd = 0.0
	if not is_nan(face_heading):
		heading = rotate_toward(heading, face_heading, TURN_RATE * 0.6 * dt)
		if absf(angle_difference(heading, face_heading)) < 0.02:
			face_heading = NAN
	if flee_t > 0.0:
		flee_t -= dt
		if flee_t <= 0.0 and not resume_order.is_empty():
			var o: Dictionary = resume_order
			give(o)
			return
	if _auto_acquire(dt):
		return
	# drift back to the anchor after a defensive chase
	if not hold and stance != STANCE_HOLD_FIRE and not worker and flat_dist(anchor) > 6.0 and idle_time > 1.0 and squad == null:
		state = S.MOVE
		cur = {"type": "move", "pos": anchor}
		_set_path(anchor)
	# step out of an activating gate's blast zone
	if not flying and zone.gate != null and zone.gate.is_dangerous() and zone.in_kawoosh_zone(position) and not hold:
		var side: float = 1.0 if (uid % 2 == 0) else -1.0
		var right: Vector3 = Vector3(zone.gate_dir.z, 0, -zone.gate_dir.x)
		order_move(position + right * side * 7.0 + zone.gate_dir * 3.0)

func _tick_move(dt: float) -> void:
	if attack_moving and _auto_acquire(dt):
		return
	if _follow(dt):
		# A queued order exits patrol at the next endpoint. Combat pushes the
		# interrupted leg onto the queue and resumes it with the same origin.
		if cur.has("patrol") and orders.is_empty() and flat_dist(cur.pos)<3. and flat_dist(cur.origin)>3.:
			_start({"type":"move","patrol":true,"pos":cur.origin,"origin":cur.pos,"amove":true})
		else:
			_next()
		return
	_check_stuck(dt)

## No real progress for 2 s while trying to move: nudge sideways and plan a fresh path.
func _check_stuck(dt: float) -> void:
	_stuck_t += dt
	if _stuck_t > 2.0:
		if position.distance_to(_last_pos) < 0.7 and path_i < path.size():
			stuck_events += 1
			var side: Vector3 = Vector3(cos(heading), 0, -sin(heading)) * (1.0 if randf() < 0.5 else -1.0)
			var np: Vector3 = position + side * 1.2
			if not zone.pos_blocked(np):
				position.x = np.x
				position.z = np.z
			_set_path(path[path.size() - 1])
		_last_pos = position
		_stuck_t = 0.0

func _valid_target(t: Variant) -> bool:
	# untyped on purpose: a typed parameter errors when handed a freed object
	if t == null or not is_instance_valid(t):
		return false
	var e: Entity = t
	return e.alive and e.zone == zone and e.attackable and not (e is Unit and e.in_phase())

func _auto_acquire(dt: float) -> bool:
	if carrying != null or in_phase():
		return false
	if dmg <= 0.0 or stance == STANCE_HOLD_FIRE:
		return false
	_acq_t -= dt
	if _acq_t > 0.0:
		return false
	_acq_t = 0.3
	if worker:
		return false
	var r: float = atk_range
	if not hold and stance == STANCE_AGGRESSIVE:
		r = maxf(atk_range + 6.0, sight * 0.85)
	elif not hold and stance == STANCE_DEFENSIVE:
		r = atk_range + 2.0
	var best: Entity = pick_target(r)
	if best == null:
		return false
	target = best
	forced_target = false
	if state == S.MOVE and attack_moving:
		# remember the attack-move so we continue afterwards
		orders.push_front(cur)
	elif state == S.IDLE:
		anchor = position
	state = S.ATTACK
	_repath_t = 0.0
	return true

## Choose the best target within r. Units over buildings, closer is better, finishing wounded is better.
func pick_target(r: float) -> Entity:
	var best: Entity = null
	var best_score: float = 1e9
	var focus: bool = faction == "goauld" and GameState.difficulty >= 1
	for e: Entity in zone.enemies_near(position, r, faction):
		if not e.attackable or not Entity.can_hurt(mods, e):
			continue
		if faction == "tauri" and not zone.is_visible_at(e.position):
			continue
		var sc: float = e.edge_dist(position)
		if e.is_building:
			sc += 14.0 if not e.def.has("attack") else 2.0
		else:
			var u: Unit = e as Unit
			if u.dmg <= 0.0:
				sc += 5.0
			if flying and u.type_id == "missile":
				sc += 4.0
			if focus:
				sc -= (1.0 - u.hp / u.max_hp) * 6.0
				if type_id == "jaffa" and u.type_id == "heavy":
					sc -= 4.0
				if flying and (u.worker or u.type_id == "rifleman"):
					sc -= 3.0
		if sc < best_score:
			best_score = sc
			best = e
	return best

func _tick_attack(dt: float) -> void:
	if not _valid_target(target) or (faction == "tauri" and not forced_target and not zone.is_visible_at(target.position)):
		target = null
		forced_target = false
		# look for the next one right away
		_acq_t = 0.0
		var saved_state: int = S.IDLE
		state = S.IDLE
		if not _auto_acquire(0.0):
			_next_after_attack()
		return
	var d: float = target.edge_dist(position)
	if flying:
		_tick_strafe(dt, d)
		return
	if d <= atk_range:
		var dx: float = target.position.x - position.x
		var dz: float = target.position.z - position.z
		heading = rotate_toward(heading, atan2(dx, dz), 12.0 * dt)
		path = PackedVector3Array()
		if cd_timer <= 0.0:
			_fire(target)
		return
	if hold:
		if not forced_target:
			target = null
			_next_after_attack()
		return
	# leash
	if not forced_target and not attack_moving and squad == null:
		var leash: float = 30.0 if stance == STANCE_AGGRESSIVE else 12.0
		if flat_dist(anchor) > leash:
			target = null
			state = S.MOVE
			cur = {"type": "move", "pos": anchor}
			_set_path(anchor)
			return
	_repath_t -= dt
	if _repath_t <= 0.0 or path_i >= path.size():
		_repath_t = 0.7
		_set_path(target.position)
	_follow(dt)

func _next_after_attack() -> void:
	if not orders.is_empty():
		_next()
	else:
		cur = {}
		state = S.IDLE
		idle_time = 0.0

func _tick_strafe(dt: float, d: float) -> void:
	var dx: float = target.position.x - position.x
	var dz: float = target.position.z - position.z
	var want: float = atan2(dx, dz)
	var step: float = speed * dt
	if _strafe_t > 0.0:
		# overshoot: keep flying straight, then bank around
		_strafe_t -= dt
		heading += 0.5 * dt
	else:
		heading = rotate_toward(heading, want, 2.6 * dt)
		if d < 2.5:
			_strafe_t = 1.5
	position.x += sin(heading) * step
	position.z += cos(heading) * step
	var np: Vector3 = zone.clamp_pos(position, 4.0)
	position.x = np.x
	position.z = np.z
	moving = true
	var facing: float = cos(angle_difference(heading, want))
	if d <= atk_range and facing > 0.5 and cd_timer <= 0.0:
		_fire(target)

func _fire(t: Entity) -> void:
	cd_timer = cooldown
	var amount: float = Entity.damage_against(dmg, mods, t)
	var from: Vector3 = position + Vector3(sin(heading) * 0.8, 1.7 if not flying else -0.3, cos(heading) * 0.8)
	var to: Vector3 = t.center()
	var delay: float = 0.0
	if projectile == "bolt":
		delay = from.distance_to(to) / 48.0
	elif projectile == "missile":
		delay = from.distance_to(to) / 34.0
	var hit_mods: Dictionary = mods
	if faction == "tauri" and (type_id == "rifleman" or type_id == "engineer") and GameState.flags.has("research_zat_sidearms"):
		hit_mods = mods.duplicate()
		hit_mods["stun"] = 0.7
	zone.schedule_hit(delay, self, t, amount, splash, hit_mods, dmg)
	if vis != null and zone.active:
		vis.fire()
		FX.shot(zone, weapon, from, to, delay)
	Audio.play(_weapon_sound(), zone.id, position, 0.5)

func _weapon_sound() -> String:
	if type_id == "x302":
		return "x302"
	match weapon:
		"pistol": return "pistol"
		"smg": return "smg"
		"mg": return "mg"
		"missile": return "missile"
		"staff": return "staff"
		"glider": return "glider"
	return "hit"

# ------------------------------------------------------------------ worker tasks

func _find_dropoff() -> Node3D:
	var best: Node3D = null
	var bd: float = 1e9
	for b: Node3D in zone.buildings:
		if b.alive and b.built and b.accepts_dropoff(faction):
			var d: float = b.edge_dist(position)
			if d < bd:
				bd = d
				best = b
	return best

func _find_similar_node() -> Node3D:
	var best: Node3D = null
	var bd: float = 45.0
	for r: Node3D in zone.resources:
		if r.alive and r.kind == gather_kind:
			var d: float = Vector2(r.position.x - gather_pos.x, r.position.z - gather_pos.z).length()
			if d < bd and (faction != "tauri" or zone.is_explored_at(r.position)):
				bd = d
				best = r
	return best

func _tick_gather(dt: float) -> void:
	if gather_node == null or not is_instance_valid(gather_node) or not gather_node.alive:
		gather_node = null
		if carry_amt >= 10.0:
			state = S.RETURN
			path = PackedVector3Array()
			return
		var nn: Node3D = _find_similar_node()
		if nn != null:
			var keep: float = carry_amt
			_start({"type": "gather", "node": nn})
			carry_amt = keep
		elif carry_amt > 0.0:
			state = S.RETURN
			path = PackedVector3Array()
		else:
			_next()
		return
	var reach: float = float(gather_node.radius) + 1.9
	if flat_dist(gather_node.position) > reach:
		if _follow(dt) and flat_dist(gather_node.position) > reach + 1.5:
			_set_path(_approach_point(gather_node))
			if path.is_empty():
				gather_node = null
		_check_stuck(dt)
		return
	var dxx: float = gather_node.position.x - position.x
	var dzz: float = gather_node.position.z - position.z
	heading = rotate_toward(heading, atan2(dxx, dzz), 10.0 * dt)
	var rate: float = 2.0 * gather_mult
	if not gather_node.is_resource:
		# an infinite building node (Field Kitchen / Slave Fields): one worker at a time
		if gather_node.node_worker != null and gather_node.node_worker != self and is_instance_valid(gather_node.node_worker) and gather_node.node_worker.alive and gather_node.node_worker.gather_node == gather_node:
			gather_node = null
			_next()
			return
		gather_node.node_worker = self
		rate = float(gather_node.def["node"]["rate"]) * gather_mult
		carry_amt += rate * dt
		if carry_amt >= 10.0:
			GameState.add_res(faction, gather_kind, carry_amt, true, "Gathered on " + str(zone.def["name"]))
			carry_amt = 0.0
		if vis != null and zone.active:
			vis.work(dt)
		return
	gather_t += dt
	if vis != null and zone.active:
		vis.work(dt)
	var got: float = gather_node.take(rate * dt)
	carry_amt += got
	if carry_amt >= 10.0:
		state = S.RETURN
		path = PackedVector3Array()

func _tick_return(dt: float) -> void:
	if build_target == null or not is_instance_valid(build_target) or not build_target.alive or not build_target.accepts_dropoff(faction):
		build_target = _find_dropoff()
		if build_target == null:
			state = S.IDLE
			cur = {}
			return
		_set_path(_approach_point(build_target))
	if build_target.edge_dist(position) <= 2.0:
		GameState.add_res(faction, carry_kind, carry_amt, true, "Gathered on " + str(zone.def["name"]))
		carry_amt = 0.0
		build_target = null
		if gather_node != null and is_instance_valid(gather_node) and gather_node.alive:
			state = S.GATHER
			_set_path(_approach_point(gather_node))
		else:
			gather_node = null
			var nn: Node3D = _find_similar_node()
			if nn != null:
				_start({"type": "gather", "node": nn})
			else:
				_next()
		return
	if _follow(dt):
		_set_path(_approach_point(build_target))
	_check_stuck(dt)

func _tick_build(dt: float) -> void:
	if build_target == null or not is_instance_valid(build_target) or not build_target.alive:
		_next()
		return
	if build_target.built and build_target.hp >= build_target.max_hp:
		var b: Node3D = build_target
		# after finishing an infinite node, start working it
		if b.def.has("node") and orders.is_empty() and b.node_worker == null and can_gather(b, zone):
			_start({"type": "gather", "node": b})
		else:
			_next()
		return
	if build_target.edge_dist(position) > 2.4:
		if _follow(dt):
			_set_path(_approach_point(build_target))
		_check_stuck(dt)
		return
	var dxx: float = build_target.position.x - position.x
	var dzz: float = build_target.position.z - position.z
	heading = rotate_toward(heading, atan2(dxx, dzz), 10.0 * dt)
	var logi: float = 1.0 + (GameState.world.logistics(faction, "build") if GameState.world != null else 0.0)
	if faction=="tauri" and GameState.flags.get("orion_order","")=="build" and GameState.time<float(GameState.flags.get("orion_until",0.)) and zone.id==GameState.flags.get("orion_zone",""):
		logi*=1.5
	build_target.add_work(dt * build_mult * logi * (repair_mult if build_target.built else 1.0))
	if vis != null and zone.active:
		vis.work(dt)

func _tick_pickup(dt: float) -> void:
	var a: Node3D = art_target
	if a == null or not is_instance_valid(a) or not a.can_pick(self):
		art_target = null
		_next()
		return
	if flat_dist(a.position) > 1.6:
		if _follow(dt):
			_set_path(a.position)
		_check_stuck(dt)
		return
	art_target = null
	if a.attach(self):
		if orders.is_empty():
			_start({"type": "deliver"})
			return
	_next()

func _tick_deliver(dt: float) -> void:
	if carrying == null or not is_instance_valid(carrying):
		_next()
		return
	if faction != "tauri":
		if flat_dist(deliver_to) > 1.5:
			if _follow(dt):
				if flat_dist(deliver_to) > 3.0:
					_set_path(deliver_to)
				else:
					carrying.drop(deliver_to)
					_next()
			_check_stuck(dt)
			return
		carrying.drop(deliver_to)
		_next()
		return
	if build_target == null or not is_instance_valid(build_target) or not build_target.alive:
		_start({"type": "deliver"})
		return
	if build_target.edge_dist(position) > 2.6:
		# big square buildings: the approach ring can sit past a corner, so accept the end of the path when close
		if _follow(dt):
			if build_target.edge_dist(position) > 4.5:
				_set_path(_approach_point(build_target))
				_check_stuck(dt)
				return
		else:
			_check_stuck(dt)
			return
	GameState.world.deliver_artifact(self)
	_next()

func _tick_salvage(dt: float) -> void:
	var a: Node3D = art_target
	if a == null or not is_instance_valid(a) or not a.alive:
		art_target = null
		_next()
		return
	if not a.wreck:
		_start({"type": "pickup", "a": a})
		return
	if flat_dist(a.position) > a.radius + 2.2:
		if _follow(dt):
			_set_path(_approach_point(a))
		_check_stuck(dt)
		return
	heading = rotate_toward(heading, atan2(a.position.x - position.x, a.position.z - position.z), 8.0 * dt)
	if vis != null and zone.active:
		vis.work(dt)
	if a.add_salvage(dt):
		_start({"type": "pickup", "a": a})

func _tick_staff(dt: float) -> void:
	if staff_at == null or not is_instance_valid(staff_at) or not staff_at.alive:
		staff_at = null
		_next()
		return
	var sp: Vector3 = staff_at.staff_pos(self)
	if flat_dist(sp) > 0.6:
		if _follow(dt):
			if flat_dist(sp) > 1.8:
				_set_path(sp)
		_check_stuck(dt)
		return
	_spd = 0.0
	var dxx: float = staff_at.position.x - position.x
	var dzz: float = staff_at.position.z - position.z
	heading = rotate_toward(heading, atan2(dxx, dzz), 8.0 * dt)
	if vis != null and zone.active:
		vis.work(dt)

# ------------------------------------------------------------------ gate travel

func _tick_gate(dt: float) -> void:
	var g: Stargate = zone.gate
	match gate_phase:
		0:
			if _follow(dt):
				gate_phase = 1
				gate_wait_t = 0.0
			_check_stuck(dt)
		1:
			gate_wait_t -= dt
			if gate_wait_t <= 0.0:
				gate_wait_t = 0.4 + float(uid % 5) * 0.05
				if g.state == Stargate.ST_OPEN_OUT and g.dest_id == gate_dest:
					if g.claim_entry_slot(self):
						gate_phase = 2
						path = PackedVector3Array([zone.gate_pos + zone.gate_dir * 0.3])
						path_i = 0
				elif g.state == Stargate.ST_IDLE:
					var err: String = GameState.world.dial(zone.id, gate_dest, faction)
					if err != "" and err != "busy":
						if faction == "tauri":
							EventBus.alert.emit(err, "error", zone.id, position)
						_next()
		2:
			if not (g.state == Stargate.ST_OPEN_OUT and g.dest_id == gate_dest):
				gate_phase = 1
				_set_path(g.staging_point(self))
				gate_phase = 0
				return
			if _follow(dt) or flat_dist(zone.gate_pos) < 1.2:
				g.enter(self)

## Called by the gate after arriving on another planet.
func arrived(new_zone: PlanetZone, rally: Vector3) -> void:
	phase_arrival = cur.get("phase_route", false) and cur.get("dest", "") == new_zone.id
	in_transit = false
	state = S.IDLE
	cur = {}
	anchor = rally
	target = null
	if orders.is_empty():
		order_move(rally)
	else:
		_next()

# ------------------------------------------------------------------ damage / death

func _on_damaged(attacker: Entity) -> void:
	if in_phase():
		GameState.world.phase.break_phase(self)
	if vis != null and zone.active:
		vis.hit()
	if attacker == null or not is_instance_valid(attacker) or not attacker.alive:
		return
	if worker and (faction == "goauld" or Settings.worker_flee) and state != S.GATE:
		if flee_t <= 0.0:
			var cb: Node3D = zone.command_building(faction)
			var saved: Dictionary = cur.duplicate()
			if cb != null and cb.edge_dist(position) > 6.0:
				_clear_orders()
				state = S.MOVE
				cur = {"type": "move", "pos": cb.position}
				_set_path(_approach_point(cb))
			if str(saved.get("type", "")) == "gather" or str(saved.get("type", "")) == "build":
				resume_order = saved
		flee_t = 8.0
		return
	if dmg <= 0.0 or stance == STANCE_HOLD_FIRE or carrying != null:
		return
	if (state == S.IDLE or (state == S.MOVE and attack_moving) or (state == S.ATTACK and not forced_target and target != null and target.is_building)) and Entity.can_hurt(mods, attacker) and attacker.zone == zone:
		if state == S.MOVE:
			orders.push_front(cur)
		elif state == S.IDLE:
			anchor = position
		target = attacker
		forced_target = false
		state = S.ATTACK
		_repath_t = 0.0

func die(attacker: Entity) -> void:
	if not alive:
		return
	alive = false
	state = S.DEAD
	show_team_tag(false)
	_release_node()
	_leave_staff()
	zone.units.erase(self)
	GameState.world.on_unit_died(self, attacker)
	set_selected(false)
	if _bar != null:
		_bar.visible = false
	if vis != null and zone.active:
		vis.die(flying)
		if flying:
			FX.explosion(zone, position, 2.2)
			Audio.play("explosion", zone.id, position, 0.8)
		else:
			Audio.play("death", zone.id, position, 0.5)
		get_tree().create_timer(4.5).timeout.connect(queue_free)
	else:
		queue_free()
