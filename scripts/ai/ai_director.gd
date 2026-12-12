class_name AIDirector
extends RefCounted
## Goa'uld opponent. Three layers: strategic (economy, build order, production, target choice),
## tactical (per-squad muster / travel / attack / retreat) and unit micro (in Unit itself).

const FACTION: String = "goauld"
const ENEMY: String = "tauri"
const DIFF: Array = [
	{"name": "Easy", "ages": [13.0, 30.0, 55.0], "first_raid": 480.0, "decide": 3.0, "raid_gap": 240.0, "retreat": 0.3, "counter": false, "slaves": 8, "army_cap": 26, "pad_t": 480.0, "expand_t": 1080.0, "expand_gap": 420.0, "guard": 4, "two_fronts": false, "earth_gap": 600.0},
	{"name": "Normal", "ages": [10.5, 22.0, 39.0], "first_raid": 360.0, "decide": 1.0, "raid_gap": 170.0, "retreat": 0.6, "counter": true, "slaves": 11, "army_cap": 55, "pad_t": 300.0, "expand_t": 1200.0, "expand_gap": 360.0, "guard": 4, "two_fronts": false, "earth_gap": 480.0},
	{"name": "Hard", "ages": [8.0, 19.0, 36.0], "first_raid": 240.0, "decide": 0.5, "raid_gap": 120.0, "retreat": 0.6, "counter": true, "slaves": 14, "army_cap": 90, "pad_t": 200.0, "expand_t": 540.0, "expand_gap": 300.0, "guard": 5, "two_fronts": true, "earth_gap": 360.0},
]
const VALUE: Dictionary = {"engineer": 0.2, "rifleman": 1.0, "heavy": 1.8, "missile": 1.2, "militia": 0.6, "free_jaffa": 1.4, "malp": 0.0,
	"slave": 0.0, "jaffa": 1.3, "horus_guard": 1.8, "serpent": 2.4, "glider": 3.0, "mg_nest": 3.0, "staff_cannon": 3.0}

var world: World
var cfg: Dictionary = DIFF[1]
var home_id: String = "chulak"
var squads: Array = []
var known: Dictionary = {}          # zone_id -> {str, t, nests, buildings, workers, command, comp, pos}
var fail_mult: Dictionary = {}
var weights: Dictionary = {"jaffa": 0.65, "serpent": 0.35, "glider": 0.0}
var goal: String = "Building up"
var last_target: String = ""
var next_raid_t: float = 360.0
var next_scout_t: float = 150.0
var next_earth_t: float = 0.0
var next_expand_t: float = 600.0
var assault_need: float = 12.0
var raids_done: int = 0
var assaults_done: int = 0
var earth_open: bool = false
var recalling: bool = false
var idle_t: float = 0.0
var max_idle: float = 0.0
var _acted: bool = false
var _strat_t: float = 2.0
var _tac_t: float = 0.0
var _sq_id: int = 0
var _defend_t: float = 0.0
var saving_age: bool = false
var fleet: AIFleet = null

static func value_of(e: Entity) -> float:
	if e == null or not is_instance_valid(e) or not e.alive:
		return 0.0
	var v: float = float(VALUE.get(e.type_id, 0.0))
	if e.is_building and not (e as Building).built:
		return 0.0
	return v * (0.35 + 0.65 * e.hp / maxf(1.0, e.max_hp))

func setup(w: World) -> void:
	world = w
	cfg = DIFF[clampi(GameState.difficulty, 0, 2)]
	next_raid_t = float(cfg["first_raid"])
	next_expand_t = float(cfg["expand_t"])
	next_earth_t = float(cfg["first_raid"])
	for id: String in DataDB.planet_order:
		known[id] = {"str": 0.0, "t": -9999.0, "nests": 0, "mines": 0, "buildings": 0, "workers": 0, "command": false, "comp": {}, "pos": Vector3.ZERO}
		fail_mult[id] = 1.0
	fleet = AIFleet.new(self)

func home() -> PlanetZone:
	return world.zones[home_id]

func res(kind: String) -> float:
	return GameState.res(FACTION, kind)

func can_afford(cost: Dictionary, reserve: float = 0.0) -> bool:
	for k: String in cost:
		if float(cost[k]) > 0.0 and res(k) < float(cost[k]) + (reserve if k == "materials" else 0.0):
			return false
	return true

# ------------------------------------------------------------------ main tick

func tick(dt: float) -> void:
	if GameState.over:
		return
	_tac_t -= dt
	if _tac_t <= 0.0:
		_tac_t = minf(1.0, float(cfg["decide"]))
		_update_knowledge()
		_tactical(_tac_t)
		fleet.tactical()
		_defend(_tac_t)
	_strat_t -= dt
	if _strat_t <= 0.0:
		var step: float = 4.0 + float(cfg["decide"]) * 2.0
		_strat_t = step
		_acted = false
		_pick_home()
		_economy(step)
		_construction(step)
		_aging()
		_production()
		fleet.tick(step)
		_strategy()
		if _acted or not squads.is_empty() or not can_afford(DataDB.units["jaffa"]["cost"]):
			idle_t = 0.0
		else:
			idle_t += step
			max_idle = maxf(max_idle, idle_t)

func on_unit_lost(u: Unit) -> void:
	if u.faction != FACTION or u.squad == null:
		return
	var s: AISquad = u.squad
	s.units.erase(u)
	u.squad = null

func _pick_home() -> void:
	if home().has_command(FACTION):
		return
	for z: PlanetZone in world.zone_list:
		if z.has_command(FACTION):
			home_id = z.id
			return

# ------------------------------------------------------------------ knowledge (no map hack below Hard)

func _update_knowledge() -> void:
	var full: bool = GameState.difficulty >= 2
	for z: PlanetZone in world.zone_list:
		if not known.has(z.id):
			continue   # Area 51 has no gate: the ground AI never plans there
		var seen: Dictionary = {}
		var observers: int = 0
		if full and z.id != "earth":
			for u: Unit in z.units:
				if u.faction == ENEMY and u.alive and not u.in_phase():
					seen[u.uid] = u
			for b: Building in z.buildings:
				if b.faction == ENEMY and b.alive:
					seen[b.uid] = b
			observers = 1
		else:
			for u: Unit in z.units:
				if u.faction == FACTION and u.alive and not u.in_transit and not u.is_guard:
					observers += 1
					if observers <= 14:
						for e: Entity in z.enemies_near(u.position, u.sight + 6.0, FACTION):
							seen[e.uid] = e
			for b: Building in z.buildings:
				if b.faction == FACTION and b.alive:
					observers += 1
					if observers <= 20:
						for e: Entity in z.enemies_near(b.position, b.sight + 6.0, FACTION):
							seen[e.uid] = e
		if observers == 0:
			continue
		var k: Dictionary = known[z.id]
		var s: float = 0.0
		var nests: int = 0
		var blds: int = 0
		var workers: int = 0
		var cmd: bool = false
		var comp: Dictionary = {"rifleman": 0, "heavy": 0, "missile": 0}
		var pos: Vector3 = Vector3.ZERO
		var n: int = 0
		var mines_seen: int = 0
		for e: Entity in seen.values():
			if e.faction != ENEMY:
				continue
			s += value_of(e)
			if e.is_building:
				blds += 1
				if e.type_id == "mg_nest":
					nests += 1
				if e.type_id == "naq_mine":
					mines_seen += 1
				if e.def.get("command", false):
					cmd = true
				pos += e.position
				n += 1
			else:
				if (e as Unit).worker:
					workers += 1
				if comp.has(e.type_id):
					comp[e.type_id] = int(comp[e.type_id]) + 1
		# a zone we can see into and find nothing in is known to be empty; partial sight keeps the larger old estimate briefly
		if s >= float(k["str"]) or GameState.time - float(k["t"]) > 45.0 or full:
			k["str"] = s
			k["comp"] = comp
		k["nests"] = nests
		k["mines"] = mines_seen
		k["buildings"] = blds
		k["workers"] = workers
		k["command"] = cmd
		if n > 0:
			k["pos"] = pos / float(n)
		k["t"] = GameState.time

func known_str(zone_id: String) -> float:
	return float(known[zone_id]["str"])

func presence_known(zone_id: String) -> bool:
	var k: Dictionary = known[zone_id]
	return GameState.time - float(k["t"]) < 900.0 and (int(k["buildings"]) > 0 or float(k["str"]) > 0.0 or int(k["workers"]) > 0)

func seen_comp() -> Dictionary:
	var c: Dictionary = {"rifleman": 0, "heavy": 0, "missile": 0}
	for id: String in known:
		var k: Dictionary = known[id]
		if GameState.time - float(k["t"]) < 600.0:
			for key: String in c:
				c[key] = int(c[key]) + int((k["comp"] as Dictionary).get(key, 0))
	return c

# ------------------------------------------------------------------ economy

func _slaves(z: PlanetZone) -> Array:
	var out: Array = []
	for u: Unit in z.units:
		if u.faction == FACTION and u.worker and u.alive and not u.in_transit:
			out.append(u)
	return out

func _economy(_step: float) -> void:
	for z: PlanetZone in world.zone_list:
		var cmd: Building = z.command_building(FACTION) as Building
		if cmd == null or not cmd.built:
			continue
		var slaves: Array = _slaves(z)
		var want: int = int(cfg["slaves"]) if z.id == home_id else 5
		if slaves.size() + cmd.queue_len() < want and cmd.queue_len() < 2 and can_afford(DataDB.units["slave"]["cost"]):
			if cmd.queue_unit("slave") == "":
				_acted = true
		var counts: Dictionary = {"supplies": 0, "materials": 0, "naquadah": 0}
		var idle: Array = []
		for u: Unit in slaves:
			if u.state == Unit.S.GATHER or u.state == Unit.S.RETURN:
				counts[u.gather_kind if u.gather_kind != "" else "materials"] = int(counts.get(u.gather_kind, 0)) + 1
			elif u.state == Unit.S.IDLE and u.orders.is_empty():
				idle.append(u)
		var share: Dictionary = {"supplies": 0.34, "materials": 0.4, "naquadah": 0.26}
		for u: Unit in idle:
			var order: Array = ["naquadah"]   # supplies and materials are unlimited
			order.sort_custom(func(a: String, b: String) -> bool:
				return float(counts[a]) / float(share[a]) < float(counts[b]) / float(share[b]))
			for kind: String in order:
				var node: Node3D = _find_node(z, u, kind)
				if node != null:
					u.order_gather(node)
					counts[kind] = int(counts[kind]) + 1
					break

func _find_node(z: PlanetZone, u: Unit, kind: String) -> Node3D:
	if kind == "supplies":
		for b: Building in z.buildings:
			if b.faction == FACTION and b.built and b.alive and b.def.has("node"):
				var w: Node3D = b.node_worker
				if w == null or not is_instance_valid(w) or not w.alive or w.gather_node != b:
					return b
	var best: Node3D = null
	var bd: float = 130.0
	for r: ResourceNode in z.resources:
		if r.alive and r.kind == kind and r.amount > 0.0:
			var d: float = u.flat_dist(r.position)
			if d < bd:
				bd = d
				best = r
	return best

# ------------------------------------------------------------------ construction

func _count(z: PlanetZone, type: String, include_sites: bool = true) -> int:
	var n: int = 0
	for b: Building in z.buildings:
		if b.faction == FACTION and b.alive and b.type_id == type and (b.built or include_sites):
			n += 1
	return n

func _build(type: String, z: PlanetZone, near: Vector3) -> Building:
	var cost: Dictionary = DataDB.buildings[type]["cost"]
	if not can_afford(cost):
		return null
	var jitter: Vector3 = Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
	var b: Building = world.place_near(type, FACTION, z, near + jitter, false, true)
	if b == null:
		b = world.place_near(type, FACTION, z, near + jitter, false, false)
	if b == null:
		return null
	GameState.spend(FACTION, cost)
	_acted = true
	_assign_builders(b, 2)
	return b

## Keep up to `want` working naquadah mines on a planet, one per deposit with crystals left. True if one was started.
func _build_mine(z: PlanetZone, want: int) -> bool:
	var have: int = 0
	for b: Building in z.buildings:
		if b.alive and b.faction == FACTION and b.type_id == "goauld_mine" and not b.exhausted:
			have += 1
	if have >= want:
		return false
	# only where slaves can build it: a remote site nobody works stalls all other construction
	if _slaves(z).size() < 2:
		return false
	for k: String in ["naq1", "naq2", "naq3", "naq4", "naq5"]:
		if not z.poi.has(k):
			continue
		var p: Vector3 = z.poi[k]
		if z.res_amount_near(p, "naquadah", 12.0) < 300.0:
			continue
		var taken: bool = false
		for b2: Building in z.buildings:
			if b2.alive and b2.def.has("near_res") and b2.flat_dist(p) < 22.0:
				taken = true
				break
		if taken:
			continue
		if _build("goauld_mine", z, p) != null:
			return true
	return false

func _assign_builders(b: Building, n: int) -> void:
	var slaves: Array = _slaves(b.zone)
	slaves.sort_custom(func(x: Unit, y: Unit) -> bool: return x.flat_dist(b.position) < y.flat_dist(b.position))
	var k: int = 0
	for u: Unit in slaves:
		if u.state != Unit.S.BUILD:
			u.order_build(b)
			k += 1
			if k >= n:
				return

func _construction(step: float) -> void:
	# keep building sites moving: assign slaves, and let Jaffa labour finish them slowly if none can
	var site_count: int = 0
	for z: PlanetZone in world.zone_list:
		for b: Building in z.buildings:
			if b.faction == FACTION and b.alive and not b.built:
				site_count += 1
				var has_builder: bool = false
				for u: Unit in z.units:
					if u.faction == FACTION and u.state == Unit.S.BUILD and u.build_target == b:
						has_builder = true
						break
				# a builder that is assigned but never gets there (blocked path) stalls the site: notice and work around it
				var last_p: float = float(b.get_meta("ai_last_p", -1.0))
				var stall: float = float(b.get_meta("ai_stall", 0.0))
				stall = stall + step if absf(b.progress - last_p) < 0.0001 else 0.0
				b.set_meta("ai_last_p", b.progress)
				b.set_meta("ai_stall", stall)
				if stall >= 45.0:
					for u2: Unit in z.units:
						if u2.faction == FACTION and u2.build_target == b:
							u2.order_stop()
					has_builder = false
				if not has_builder:
					if stall < 45.0:
						_assign_builders(b, 2)
					b.add_work(step * 0.3)
	if site_count >= 2:
		return
	var h: PlanetZone = home()
	var f: Dictionary = GameState.factions[FACTION]
	var t: float = GameState.time
	var cmd: Building = h.command_building(FACTION) as Building
	if cmd == null:
		return
	var base: Vector3 = cmd.position
	var spots: Array = []
	for key: String in ["base1", "base2", "base3", "base4"]:
		if h.poi.has(key):
			spots.append(h.poi[key])
	if spots.is_empty():
		spots.append(base + h.gate_dir * -20.0)
	var spot: Vector3 = spots[randi() % spots.size()]
	var late: float = 1.0 if GameState.difficulty < 2 else 0.6
	if int(f["pop_cap"]) - int(f["pop"]) <= 4 and int(f["pop_cap"]) < GameState.POP_MAX:
		if _count(h, "slave_quarters") == _count(h, "slave_quarters", false):
			if _build("slave_quarters", h, spot) != null:
				return
		else:
			# a quarters site is waiting: make sure someone is building it
			for b: Building in h.buildings:
				if b.alive and not b.built and b.faction == FACTION and b.type_id == "slave_quarters":
					var busy: bool = false
					for u: Unit in _slaves(h):
						if u.build_target == b:
							busy = true
					if not busy:
						_assign_builders(b, 2)
	if _count(h, "training_grounds") < 1:
		if _build("training_grounds", h, spot) != null:
			return
	if _build_mine(h, 2):
		return
	if _count(h, "storehouse") < 1:
		if _build("storehouse", h, spot) != null:
			return
	if _count(h, "staff_cannon") < 2:
		if _build("staff_cannon", h, h.gate_pos + h.gate_dir * 14.0 + Vector3(randf_range(-18, 18), 0, 0)) != null:
			return
	if t > float(cfg["pad_t"]) and _count(h, "glider_pad") < 1:
		if _build("glider_pad", h, spot) != null:
			return
	if t > 480.0 * late and _count(h, "training_grounds") < 2:
		if _build("training_grounds", h, spot) != null:
			return
	if t > 540.0 * late and _count(h, "staff_cannon") < 4:
		if _build("staff_cannon", h, base + Vector3(randf_range(-22, 22), 0, randf_range(8, 24))) != null:
			return
	if t > 600.0 * late and _build_mine(h, 3):
		return
	# outposts
	for z: PlanetZone in world.zone_list:
		if z.id == home_id:
			continue
		var oc: Building = z.command_building(FACTION) as Building
		if oc == null or not oc.built:
			continue
		if _count(z, "storehouse") < 1 and z.poi.has("naq1"):
			if _build("storehouse", z, (z.poi["naq1"] as Vector3).lerp(oc.position, 0.25)) != null:
				return
		if _build_mine(z, 2):
			return
		if _count(z, "staff_cannon") < 2 and t > 300.0:
			if _build("staff_cannon", z, oc.position.lerp(z.gate_pos, 0.4)) != null:
				return
	# upgrades with surplus (not while saving to advance an age)
	if t > 420.0 * late and not saving_age:
		for z: PlanetZone in world.zone_list:
			for b: Building in z.buildings:
				if b.faction == FACTION and b.built and b.alive and b.queue_len() == 0:
					for id: String in b.def.get("upgrades", []):
						if GameState.upgrade_locked(FACTION, id) != "":
							continue
						var ud: Dictionary = DataDB.upgrades[id]
						# lines only for units the AI actually fields
						if str(ud.get("kind", "")) == "line" and str(ud["line"]) != "slave" and _count_type(str(ud["line"])) < 3:
							continue
						if can_afford(DataDB.upgrades[id]["cost"], 250.0) and res("supplies") > float(DataDB.upgrades[id]["cost"]["supplies"]) + 150.0:
							if b.queue_tech("upgrade", id) == "":
								_acted = true
								return

# ------------------------------------------------------------------ production

func _count_type(type: String) -> int:
	var n: int = 0
	for u: Unit in military():
		if u.type_id == type:
			n += 1
	return n

func military() -> Array:
	var out: Array = []
	for z: PlanetZone in world.zone_list:
		for u: Unit in z.units:
			if u.faction == FACTION and u.alive and not u.worker and not u.is_guard and u.type_id != "alkesh":
				out.append(u)
	return out

func _update_weights(has_pad: bool) -> void:
	var w: Dictionary = {"jaffa": 0.6, "serpent": 0.25, "glider": 0.15}
	if bool(cfg["counter"]):
		var c: Dictionary = seen_comp()
		var m: int = int(c["missile"])
		var r: int = int(c["rifleman"])
		var h: int = int(c["heavy"])
		var tot: int = m + r + h
		if m >= 4 and float(m) >= 0.3 * float(tot):
			w["glider"] = 0.03
			w["serpent"] = 0.4
			w["jaffa"] = 0.57
		elif h >= 4 and float(h) > float(r) * 0.6:
			w["glider"] = 0.4
			w["jaffa"] = 0.5
			w["serpent"] = 0.1
		elif r >= 6 and r > h * 2 and r > m * 2:
			w["serpent"] = 0.42
			w["glider"] = 0.28
			w["jaffa"] = 0.3
	if not has_pad:
		w["jaffa"] = float(w["jaffa"]) + float(w["glider"]) * 0.6
		w["serpent"] = float(w["serpent"]) + float(w["glider"]) * 0.4
		w["glider"] = 0.0
	weights = w

func _production() -> void:
	var trainers: Dictionary = {"jaffa": [], "serpent": [], "glider": []}
	for z: PlanetZone in world.zone_list:
		for b: Building in z.buildings:
			if b.faction == FACTION and b.built and b.alive:
				for id: String in b.def.get("trains", []):
					if trainers.has(id):
						(trainers[id] as Array).append(b)
	_update_weights(not (trainers["glider"] as Array).is_empty() and GameState.age(FACTION) >= int(DataDB.units["glider"].get("age", 1)))
	var counts: Dictionary = {"jaffa": 0, "serpent": 0, "glider": 0}
	var total: int = 0
	for u: Unit in military():
		if counts.has(u.type_id):
			counts[u.type_id] = int(counts[u.type_id]) + 1
			total += 1
	for id: String in trainers:
		for b: Building in trainers[id]:
			for q: Dictionary in b.queue:
				if str(q["kind"]) == "unit" and counts.has(str(q["id"])):
					counts[str(q["id"])] = int(counts[str(q["id"])]) + 1
					total += 1
	# the war machine ramps up over time instead of flooding the map in the first minutes
	var ramp: float = [10.0, 13.0, 15.0][clampi(GameState.difficulty, 0, 2)] + GameState.time / 60.0 * [1.0, 1.8, 2.8][clampi(GameState.difficulty, 0, 2)]
	if total >= mini(int(cfg["army_cap"]), int(ramp)):
		_acted = true      # at the planned army size: holding resources back is deliberate
		return
	# hold production back while saving for the next age, once a core army exists
	if saving_age and total >= 8:
		_acted = true
		return
	var f: Dictionary = GameState.factions[FACTION]
	var reserve: float = 80.0 if int(f["pop_cap"]) - int(f["pop"]) <= 4 else 0.0
	for i: int in 3:
		var best: String = ""
		var best_def: float = -1e9
		for id: String in ["jaffa", "serpent", "glider"]:
			if float(weights[id]) <= 0.0 or (trainers[id] as Array).is_empty():
				continue
			var deficit: float = float(weights[id]) * float(total + 1) - float(counts[id])
			if deficit > best_def and can_afford(DataDB.units[id]["cost"], reserve):
				best_def = deficit
				best = id
		if best == "":
			return
		var done: bool = false
		for b: Building in trainers[best]:
			if b.queue_len() < 2 and b.queue_unit(best) == "":
				counts[best] = int(counts[best]) + 1
				total += 1
				_acted = true
				done = true
				break
		if not done:
			return

## Vassal worlds pay tribute in kind: from Age II, a resource the AI has piled up (over 2000) is
## slowly traded for one that is short (under 1500), so the late game does not stall on a single
## resource. AI only; the trade is 1:1 at 9 per second of strategy time.
func _tribute(step: float) -> void:
	if GameState.age(FACTION) < 2:
		return
	var rate: float = 9.0 * step
	for low: String in GameState.RES:
		if GameState.res(FACTION, low) >= 1500.0:
			continue
		var best: String = ""
		for high: String in GameState.RES:
			if high != low and GameState.res(FACTION, high) > 2000.0 and (best == "" or GameState.res(FACTION, high) > GameState.res(FACTION, best)):
				best = high
		if best == "":
			continue
		var amt: float = minf(rate, GameState.res(FACTION, best) - 2000.0)
		GameState.factions[FACTION]["res"][best] = GameState.res(FACTION, best) - amt
		GameState.add_res(FACTION, low, amt, false, "Tribute")

## Advance ages on a per-difficulty schedule once the requirements are met.
func _aging() -> void:
	saving_age = false
	var a: int = GameState.age(FACTION)
	if a >= GameState.MAX_AGE or GameState.flags.has("aging_" + FACTION):
		return
	var target: float = float(cfg["ages"][a - 1]) * 60.0
	if GameState.time < target - 120.0 or GameState.age_locked(FACTION, false) != "":
		return
	var palace: Building = null
	for z: PlanetZone in world.zone_list:
		for b: Building in z.buildings:
			if b.faction == FACTION and b.alive and b.built and b.type_id == "palace":
				palace = b
	if palace == null:
		return
	saving_age = true
	if GameState.time >= target and palace.queue_age() == "":
		goal = "Advancing to Age %s" % GameState.AGE_ROMAN[a + 1]
		_acted = true
		saving_age = false

# ------------------------------------------------------------------ strategy

func _pool() -> Array:
	var out: Array = []
	for u: Unit in home().units:
		if u.faction == FACTION and u.alive and not u.worker and u.squad == null and not u.in_transit and u.state != Unit.S.GATE and not u.is_guard and u.carrying == null and u.type_id != "alkesh":
			out.append(u)
	return out

func _str(list: Array) -> float:
	var s: float = 0.0
	for u: Unit in list:
		s += value_of(u)
	return s

func _make_squad(role: String, target: String, list: Array) -> AISquad:
	var s: AISquad = AISquad.new()
	_sq_id += 1
	s.id = _sq_id
	s.role = role
	s.target = target
	for u: Unit in list:
		u.squad = s
		s.units.append(u)
	s.start_count = list.size()
	s.start_strength = s.strength()
	squads.append(s)
	last_target = target
	_acted = true
	return s

func _active(role: String) -> int:
	var n: int = 0
	for s: AISquad in squads:
		if s.role == role:
			n += 1
	return n

func _strategy() -> void:
	var t: float = GameState.time
	if recalling:
		goal = "Defending %s" % home_id.capitalize()
		return
	var pool: Array = _pool()
	pool.sort_custom(func(a: Unit, b: Unit) -> bool: return value_of(a) > value_of(b))
	var guard: int = int(cfg["guard"])
	var avail: Array = pool.slice(0, maxi(0, pool.size() - guard))
	var avail_str: float = _str(avail)
	# scouting: one Jaffa through the gate to look at a world we know little about
	if t >= next_scout_t and _active("scout") == 0 and avail.size() >= 1:
		next_scout_t = t + (200.0 if GameState.difficulty < 2 else 140.0)
		var stale: String = ""
		var oldest: float = 1e18
		for id: String in ["abydos", "heliopolis", "tollan"]:
			if id == home_id or (world.zones[id] as PlanetZone).has_command(FACTION):
				continue
			if float(known[id]["t"]) < oldest:
				oldest = float(known[id]["t"])
				stale = id
		if stale != "" and t - oldest > 150.0:
			var scout: Unit = null
			for u: Unit in avail:
				if u.type_id == "jaffa":
					scout = u
					break
			if scout != null:
				_make_squad("scout", stale, [scout])
				avail.erase(scout)
				avail_str = _str(avail)
	if t < next_raid_t:
		goal = "Building up (next operation in %d s)" % int(next_raid_t - t)
		return
	if _active("assault") + _active("raid") + _active("expand") >= (2 if bool(cfg["two_fronts"]) else 1):
		goal = "Operation under way against %s" % last_target.capitalize()
		return
	# candidate targets where the Tau'ri are known to be
	var best: String = ""
	var best_score: float = 0.0
	var second: String = ""
	for id: String in DataDB.planet_order:
		if id == home_id or (id == "earth" and not earth_open) or GameState.is_sanctuary(id):
			continue
		var k: Dictionary = known[id]
		if not presence_known(id):
			continue
		var value: float = 4.0 * float(k.get("mines", 0)) + 2.0 * float(k["buildings"]) + float(k["workers"]) + (4.0 if bool(k["command"]) else 0.0) + (2.0 if id == "abydos" else 0.0) + (3.0 if (world.zones[id] as PlanetZone).has_command(FACTION) else 0.0)
		var score: float = (value + 1.0) / (1.0 + float(k["str"]) * float(fail_mult[id]))
		if score > best_score:
			second = best
			best_score = score
			best = id
	if best != "":
		var def: float = known_str(best) * float(fail_mult[best])
		if avail_str >= maxf(assault_need, 1.3 * def) and avail.size() >= 6 and raids_done >= 1 and t > float(cfg["first_raid"]) + 150.0:
			goal = "Main assault on %s" % best.capitalize()
			var main: Array = avail
			if bool(cfg["two_fronts"]) and second != "" and avail.size() >= 12:
				var split: int = avail.size() / 3
				_make_squad("raid", second, avail.slice(avail.size() - split))
				main = avail.slice(0, avail.size() - split)
			_make_squad("assault", best, main)
			assaults_done += 1
			assault_need += 3.0
			next_raid_t = t + float(cfg["raid_gap"])
			return
		var n: int = mini(avail.size(), 4 + raids_done / 2)
		if n >= 3:
			var party: Array = avail.slice(0, n)
			if _str(party) >= def * 0.5 or def <= 2.0:
				goal = "Harassing %s" % best.capitalize()
				_make_squad("raid", best, party)
				raids_done += 1
				next_raid_t = t + float(cfg["raid_gap"]) * 0.7
				return
		goal = "Massing for %s (%.0f / %.0f)" % [best.capitalize(), avail_str, maxf(assault_need, 1.3 * def)]
		next_raid_t = t + 20.0
		return
	# nobody to hit: claim empty worlds, and occasionally test Earth's defences
	if t >= next_expand_t and _active("expand") == 0 and avail.size() >= 4 and can_afford(DataDB.buildings["garrison"]["cost"]):
		for id: String in ["abydos", "heliopolis", "tollan"]:
			var z: PlanetZone = world.zones[id]
			if id != home_id and not z.has_command(FACTION):
				goal = "Claiming %s" % id.capitalize()
				_make_squad("expand", id, avail.slice(0, mini(avail.size(), 6)))
				next_expand_t = t + float(cfg.get("expand_gap", 300.0))
				next_raid_t = t + 60.0
				return
	if t >= next_earth_t and _active("earth") == 0 and avail.size() >= 2:
		goal = "Probing the Tau'ri homeworld"
		var probe: Array = []
		for u: Unit in avail:
			if u.type_id == "jaffa" and probe.size() < 2:
				probe.append(u)
		if probe.size() >= 1:
			_make_squad("earth", "earth", probe)
			next_earth_t = t + float(cfg["earth_gap"])
			next_raid_t = t + 45.0
			return
	goal = "Seeking the Tau'ri"
	next_raid_t = t + 20.0

# ------------------------------------------------------------------ tactical layer

func _muster_point(i: int) -> Vector3:
	var h: PlanetZone = home()
	var right: Vector3 = Vector3(h.gate_dir.z, 0, -h.gate_dir.x)
	return h.gate_pos + h.gate_dir * (17.0 + float(i / 6) * 2.2) + right * (float(i % 6) - 2.5) * 2.2

func _tactical(dt: float) -> void:
	var i: int = squads.size() - 1
	while i >= 0:
		var s: AISquad = squads[i]
		s.t += dt
		s.order_t -= dt
		var alive: Array = s.alive_units()
		if alive.is_empty() or s.state == "done":
			_finish_squad(s, alive.is_empty())
			squads.remove_at(i)
		else:
			match s.state:
				"muster": _sq_muster(s, alive)
				"travel": _sq_travel(s, alive)
				"attack": _sq_attack(s, dt)
				"hold": _sq_hold(s)
				"retreat": _sq_retreat(s, alive)
		i -= 1

func _finish_squad(s: AISquad, wiped: bool) -> void:
	if wiped or s.failed:
		if s.role == "earth":
			earth_open = false
		elif s.role != "scout":
			fail_mult[s.target] = minf(3.0, float(fail_mult[s.target]) + 0.3)
			# remember that the place was at least this dangerous
			known[s.target]["str"] = maxf(float(known[s.target]["str"]), s.start_strength * 0.8)
			known[s.target]["t"] = GameState.time
	s.release()

func _sq_muster(s: AISquad, alive: Array) -> void:
	if s.target == home_id:
		s.set_state("attack")
		return
	var near: int = 0
	var idx: int = 0
	for u: Unit in alive:
		var p: Vector3 = _muster_point(idx)
		idx += 1
		if u.zone.id != home_id:
			continue
		if u.flat_dist(p) < 9.0:
			near += 1
		elif s.order_t <= 0.0 and u.target == null:
			u.order_move(p)
	if s.order_t <= 0.0:
		s.order_t = 4.0
	if float(near) >= float(alive.size()) * 0.8 or s.t > 35.0:
		for u: Unit in alive:
			u.order_gate(s.target)
		s.set_state("travel")

func _sq_travel(s: AISquad, alive: Array) -> void:
	var there: Array = s.units_in(s.target)
	if float(there.size()) >= float(alive.size()) * 0.7 or (s.t > 70.0 and not there.is_empty()):
		s.set_state("attack")
		return
	if s.order_t <= 0.0:
		s.order_t = 6.0
		for u: Unit in alive:
			if u.zone.id != s.target and not u.in_transit and u.state != Unit.S.GATE and u.target == null:
				u.order_gate(s.target)
	if s.t > 150.0:
		s.failed = false
		s.set_state("retreat")

func _nests_near(z: PlanetZone, p: Vector3) -> int:
	var n: int = 0
	for b: Building in z.buildings:
		if b.faction == ENEMY and b.alive and b.built and b.type_id == "mg_nest" and b.flat_dist(p) < 22.0:
			n += 1
	return n

func _pick_objective(s: AISquad, z: PlanetZone, c: Vector3, own: float) -> Node3D:
	var best: Node3D = null
	var best_score: float = -1e9
	var sight: float = 70.0 if GameState.difficulty >= 2 else 48.0
	for e: Entity in z.enemies_near(c, sight, FACTION):
		if e.faction != ENEMY or not e.alive or not e.attackable:
			continue
		var d: float = e.flat_dist(c)
		var score: float = -d * 0.05
		if e.is_building:
			score += 2.0
			if e.def.get("command", false):
				score += 3.0 if s.role != "raid" else 0.5
			if e.type_id == "naq_mine":
				score += 5.0     # Tau'ri naquadah is what Apophis wants most
			if e.type_id == "mg_nest":
				score += 1.5 if own > 8.0 else -2.0
			elif own < float(_nests_near(z, e.position)) * 4.0:
				score -= 6.0     # do not chase into MG nests without force
		else:
			var u: Unit = e
			if u.flying:
				continue
			if u.worker:
				score += 4.0 if s.role == "raid" else 1.0
			else:
				score += 3.0 + (1.0 - u.hp / u.max_hp) * 2.0
		if score > best_score:
			best_score = score
			best = e
	return best

func _sq_attack(s: AISquad, _dt: float) -> void:
	var z: PlanetZone = world.zones[s.target]
	var here: Array = s.units_in(s.target)
	if here.is_empty():
		if s.t > 30.0:
			s.set_state("retreat")
		return
	var c: Vector3 = s.center(here)
	var own: float = _str(here)
	var enemy: float = 0.0
	for e: Entity in z.enemies_near(c, 42.0, FACTION):
		if e.faction == ENEMY:
			enemy += value_of(e)
	# retreat when badly outmatched
	if enemy > 0.0 and own / enemy < float(cfg["retreat"]) and s.role != "earth" and s.target != home_id:
		s.failed = true
		s.set_state("retreat")
		return
	if s.role == "scout":
		if s.t > 40.0 or enemy > 0.0:
			s.set_state("retreat")
			return
	# rest badly hurt warriors away from the fight (not on Easy)
	if GameState.difficulty >= 1 and s.role != "earth":
		for u: Unit in here:
			if u.flying:
				continue
			if not s.resting.has(u.uid) and u.hp < u.max_hp * 0.3 and here.size() > 2:
				s.resting[u.uid] = true
				u.stance = Unit.STANCE_HOLD_FIRE
				u.order_move(z.gate_pos + z.gate_dir * 16.0)
			elif s.resting.has(u.uid) and (u.hp > u.max_hp * 0.7 or enemy <= 0.0):
				s.resting.erase(u.uid)
				u.stance = Unit.STANCE_AGGRESSIVE
	if s.order_t > 0.0:
		return
	s.order_t = 2.5
	if s.objective == null or not is_instance_valid(s.objective) or not (s.objective as Entity).alive or (s.objective is Unit and s.objective.in_phase()):
		s.objective = _pick_objective(s, z, c, own)
	if s.objective != null:
		s.clear_t = 0.0
		var obj: Entity = s.objective
		var dir: Vector3 = (obj.position - c)
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.5 else Vector3.ZERO
		for u: Unit in here:
			if s.resting.has(u.uid):
				continue
			if u.target != null and is_instance_valid(u.target) and u.target.alive and not u.target.is_building:
				continue
			if obj.is_building and u.flat_dist(obj.position) < u.atk_range + obj.radius + 6.0:
				u.order_attack(obj)
			else:
				# Serpent Guards lead, Jaffa a few paces behind, gliders straight in
				var back: float = 0.0 if (u.type_id == "serpent" or u.flying) else 4.0
				u.order_move(z.clamp_pos(obj.position - dir * back), false, true)
		return
	# nothing in sight: sweep the map's points of interest, starting near the gate
	s.clear_t += 2.5
	var pts: Array = [z.gate_pos + z.gate_dir * 30.0]
	if float(known[z.id]["t"]) > 0.0 and (known[z.id]["pos"] as Vector3) != Vector3.ZERO:
		pts.append(known[z.id]["pos"])
	for key: String in z.poi:
		if z.poi[key] is Vector3:
			pts.append(z.poi[key])
	if c.distance_to(s.obj_pos) < 12.0 or s.obj_pos == Vector3.ZERO or s.clear_t > 40.0 * float(s.poi_i + 1):
		s.obj_pos = pts[s.poi_i % pts.size()]
		s.poi_i += 1
	for u: Unit in here:
		if u.target == null or not is_instance_valid(u.target):
			u.order_move(z.clamp_pos(s.obj_pos + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))), false, true)
	var sweep_done: bool = s.poi_i >= mini(pts.size(), 4) or s.clear_t > 90.0
	if s.role == "expand" and s.clear_t >= 10.0:
		_claim(s, z)
	elif s.role == "scout":
		pass
	elif sweep_done:
		if not z.has_command(FACTION) and z.id != "earth" and can_afford(DataDB.buildings["garrison"]["cost"]) and GameState.time > float(cfg["expand_t"]) * 0.6:
			_claim(s, z)
		else:
			known[z.id]["str"] = 0.0
			s.set_state("retreat")

func _claim(s: AISquad, z: PlanetZone) -> void:
	if z.has_command(FACTION):
		s.set_state("hold")
		return
	var b: Building = _build("garrison", z, z.gate_pos + z.gate_dir * 30.0)
	if b == null:
		s.set_state("retreat")
		return
	goal = "Raising a garrison on %s" % z.id.capitalize()
	s.objective = b
	s.set_state("hold")
	for u: Unit in s.units_in(z.id):
		u.order_move(z.clamp_pos(b.position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))), false, true)

## Guard a garrison under construction; stay on as its defenders once it stands.
func _sq_hold(s: AISquad) -> void:
	var z: PlanetZone = world.zones[s.target]
	var here: Array = s.units_in(s.target)
	var cmd: Building = z.command_building(FACTION) as Building
	if cmd == null:
		s.failed = true
		s.set_state("retreat")
		return
	if not cmd.built:
		cmd.add_work(minf(1.0, float(cfg["decide"])) * 0.5)
		var own: float = _str(here)
		var enemy: float = 0.0
		for e: Entity in z.enemies_near(cmd.position, 45.0, FACTION):
			if e.faction == ENEMY:
				enemy += value_of(e)
		if enemy > 0.0 and own / enemy < float(cfg["retreat"]):
			s.failed = true
			s.set_state("retreat")
		return
	s.release()

func _sq_retreat(s: AISquad, alive: Array) -> void:
	var all_home: bool = true
	for u: Unit in alive:
		if u.zone.id != home_id or u.in_transit:
			all_home = false
			if not u.in_transit and u.state != Unit.S.GATE:
				u.stance = Unit.STANCE_AGGRESSIVE
				u.order_gate(home_id)
	if all_home or s.t > 150.0:
		s.set_state("done")

# ------------------------------------------------------------------ home defence

func _defend(dt: float) -> void:
	_defend_t -= dt
	if _defend_t > 0.0:
		return
	_defend_t = 2.0
	var home_threat: float = 0.0
	for z: PlanetZone in world.zone_list:
		if not z.has_command(FACTION) and _count(z, "training_grounds") == 0:
			continue
		var threat: float = 0.0
		var tp: Vector3 = Vector3.ZERO
		var n: int = 0
		var seen: Dictionary = {}
		for b: Building in z.buildings:
			if b.faction == FACTION and b.alive:
				for e: Entity in z.enemies_near(b.position, 34.0, FACTION, false):
					if e.faction == ENEMY and not seen.has(e.uid):
						seen[e.uid] = true
						threat += maxf(0.3, value_of(e))
						tp += e.position
						n += 1
		if n == 0:
			continue
		tp /= float(n)
		var defenders: Array = []
		for u: Unit in z.units:
			if u.faction == FACTION and u.alive and not u.worker and not u.in_transit and (u.squad == null or (u.squad as AISquad).state == "muster"):
				defenders.append(u)
		for u: Unit in defenders:
			if u.target == null or not is_instance_valid(u.target) or not u.target.alive:
				u.order_move(z.clamp_pos(tp + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))), false, true)
		if z.id == home_id:
			home_threat = threat
			if threat > _str(defenders) * 0.8 and threat >= 3.0:
				_recall()
	if recalling and home_threat <= 0.0:
		recalling = false

## The home world is under serious attack: bring every expedition back.
func _recall() -> void:
	if not recalling:
		recalling = true
		goal = "Recalling all forces to defend %s" % home_id.capitalize()
	for s: AISquad in squads:
		if s.role == "earth" or s.state == "retreat" or s.state == "done":
			continue
		if s.state == "muster":
			s.release()
		else:
			s.set_state("retreat")

# ------------------------------------------------------------------ debug overlay

func debug_text() -> String:
	var f: Dictionary = GameState.factions[FACTION]
	var counts: Dictionary = {}
	for u: Unit in military():
		counts[u.type_id] = int(counts.get(u.type_id, 0)) + 1
	var s: String = "GOA'ULD AI  [%s]   t=%d s\n" % [str(cfg["name"]), int(GameState.time)]
	s += "Goal: %s\nTarget: %s    Recall: %s\n" % [goal, last_target, str(recalling)]
	s += "Age %s%s\n" % [GameState.AGE_ROMAN[GameState.age(FACTION)], "  (saving to advance)" if saving_age else ""]
	s += "Res: %d S / %d M / %d N    Pop %d/%d\n" % [int(res("supplies")), int(res("materials")), int(res("naquadah")), int(f["pop"]), int(f["pop_cap"])]
	s += "Army: %s    pool %.1f    need %.1f\n" % [str(counts), _str(_pool()), assault_need]
	s += "Weights: J %.2f  S %.2f  G %.2f    seen %s\n" % [float(weights["jaffa"]), float(weights["serpent"]), float(weights["glider"]), str(seen_comp())]
	s += "Next op %d s   scout %d s   idle %.0f s (max %.0f)\n" % [int(maxf(0.0, next_raid_t - GameState.time)), int(maxf(0.0, next_scout_t - GameState.time)), idle_t, max_idle]
	for id: String in DataDB.planet_order:
		var k: Dictionary = known[id]
		if float(k["t"]) > 0.0:
			s += "  %s: str %.1f  bld %d  nests %d  (%d s ago) x%.1f\n" % [id, float(k["str"]), int(k["buildings"]), int(k["nests"]), int(GameState.time - float(k["t"])), float(fail_mult[id])]
	for sq: AISquad in squads:
		s += "  " + sq.describe() + "\n"
	return s
